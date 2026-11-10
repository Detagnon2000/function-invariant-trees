"""Phase 3d runner (notes/phase3d_prereg.md). Resumable; every stage skips work already written.

  python p3d.py pilot                      M2L pilot (diabetes, spambase; fold 0, seed 0) → results/p3d_pilot.json
  python p3d.py stab  --datasets a,b       §1 deterministic re-run of M1/M1h (seed 0, folds 0-4) with capture
  python p3d.py m2l   --datasets a,b       §2 M2L, 5 folds × 5 seeds, original + distilled (R3) test forests
  python p3d.py ctrl  --datasets a,b       §3 M4/M5 trained with 30% distilled training forests
  python p3d.py l1    --datasets a,b       §1 L1 of class-1 probabilities under each learned measure

Outputs: results/p3d_stab_rows.jsonl, results/p3d_stab/<ds>_<model>_f<k>.npz, results/p3d_runs.jsonl,
results/p3d_l1.jsonl, results/p3d_pilot.json.
"""
import argparse, json, os, pickle, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np, torch
import data, forests as fo, models as mo, refine
import run_scaled as rs

HERE = rs.HERE; RES = os.path.join(HERE, "results"); STAB = os.path.join(RES, "p3d_stab")
R3 = "R3_bornagain"; P_PROBES = 32; S_REL = (0.1, 0.3); REPLACE_FRAC = 0.3
CELL_CAP = 100_000; MC_N = 2048
PILOT_DS = ("diabetes", "spambase")


def append(path, row):
    with open(path, "a") as fh:
        fh.write(json.dumps(row) + "\n")


def done_keys(path, keys):
    out = set()
    if os.path.exists(path):
        for l in open(path):
            try:
                r = json.loads(l); out.add(tuple(r[k] for k in keys))
            except (json.JSONDecodeError, KeyError):
                pass
    return out


def load_r3(ds):
    P = pickle.load(open(os.path.join(HERE, "restructure", f"{ds}.pkl"), "rb"))
    return P["forests"][R3], P["targets"][R3]


def chosen_s_rel():
    p = os.path.join(RES, "p3d_pilot.json")
    if not os.path.exists(p):
        raise SystemExit("pilot not done: run `python p3d.py pilot` first")
    return json.load(open(p))["s_rel"]


# ------------------------------------------------------------------ §1 stability (deterministic re-run of H9 M1/M1h)
def stab(datasets):
    os.makedirs(STAB, exist_ok=True)
    out = os.path.join(RES, "p3d_stab_rows.jsonl")
    for ds in datasets:
        ex, tg = load_r3(ds)
        allP = pickle.load(open(os.path.join(HERE, "restructure", f"{ds}.pkl"), "rb"))
        bd = None
        for model in ("M1", "M1h"):
            for k in range(5):
                npz = os.path.join(STAB, f"{ds}_{model}_f{k}.npz")
                if os.path.exists(npz):
                    continue
                bd = bd or rs.Bundle(ds)
                cap = {}

                def hook(name, pred_fn, featurize, f):  # identical to run_h9's hook
                    te = f["te"]; yte = bd.y[te]; res = {}
                    for E in ("R1_prune", "R2_merge", R3):
                        ids = [bd.meta[i]["id"] for i in te]
                        p = pred_fn([featurize(allP["forests"][E][j]) for j in ids])
                        res[f"mae_{E}"] = rs.mae(p, np.array([allP["targets"][E][j] for j in ids]))
                        res[f"mae_{E}_origtgt"] = rs.mae(p, yte)
                    return res

                def capture(nm, net, pred_fn, gpred, zf, lf, f):
                    te = f["te"]; ids = [bd.meta[i]["id"] for i in te]
                    XF = [lf(bd.F[i]) for i in te]; XG = [lf(ex[j]) for j in ids]
                    cap.update(ids=np.array(ids), zF=zf(XF), zG=zf(XG), yF_mlp=pred_fn(XF), yG_mlp=pred_fn(XG),
                               yF_gb=gpred(XF), yG_gb=gpred(XG), tF=bd.y[te], tG=np.array([tg[j] for j in ids]),
                               alpha=net.meas.alpha.detach().numpy().astype(np.float64),
                               loc=net.meas.loc.detach().numpy().astype(np.float64),
                               beta=net.meas.beta.detach().numpy().astype(np.float64))

                t0 = time.time()
                rows = rs.run_fold_seed(bd, k, 0, model, "h9", hook=hook, do_shift=False, capture=capture)
                for n, r in rows.items():
                    r.update(task="p3d_stab", dataset=ds, model=n, fold=k, seed=0, wall_s=time.time() - t0)
                    append(out, r)
                cap["val_mlp"] = rows[f"{model}-MLP"]["val_mae"]; cap["val_gb"] = rows[f"{model}-GB"]["val_mae"]
                np.savez(npz + ".tmp.npz", **cap); os.replace(npz + ".tmp.npz", npz)
                print(f"stab {ds} {model} f={k} mae={rows[model + '-MLP']['mae']:.5f} wall={time.time() - t0:.0f}s", flush=True)


# ------------------------------------------------------------------ §2 M2L
def m2l_run(bd, k, seed, ex, tg, s_rel, P=P_PROBES):
    f = bd.fold(k); d = bd.d; tr, va, te = f["tr"], f["va"], f["te"]
    ytr, yva, yte = bd.y[tr], bd.y[va], bd.y[te]
    torch.manual_seed(seed)
    net = mo.M2L(d, P, mo.m2l_width(d, P=P), f["med"], f["iqr"], s_rel)
    Xtr = [bd.leaf(i) for i in tr]; Xva = [bd.leaf(i) for i in va]; Xte = [bd.leaf(i) for i in te]
    ids = [bd.meta[i]["id"] for i in te]; XG = [mo.leaf_feats(ex[j], d) for j in ids]; tG = np.array([tg[j] for j in ids])
    p0 = net.probes().detach().numpy().copy()
    t0 = time.time()
    pred_fn, ep, vbest = rs.train_torch(net, mo.collate_leaves, Xtr, ytr, Xva, yva, seed, rs.PAIR_BUDGET)
    moved = float(np.abs(net.probes().detach().numpy() - p0).mean())
    npar = sum(p.numel() for p in net.parameters())
    base = dict(s_rel=s_rel, n_params=npar, probe_move=moved, n_train=len(tr), n_val=len(va), n_test=len(te))
    rows = {}
    pF, pG = pred_fn(Xte), pred_fn(XG)
    rows["M2L-MLP"] = dict(base, mae=rs.mae(pF, yte), mae_R3=rs.mae(pG, tG), mae_R3_origtgt=rs.mae(pG, yte),
                           val_mae=float(vbest), epochs=ep, mae_const=rs.mae(np.full(len(yte), ytr.mean()), yte),
                           val_mae_const=rs.mae(np.full(len(yva), ytr.mean()), yva), train_time_s=time.time() - t0)
    net.eval()

    def zf(items):
        with torch.no_grad():
            return np.concatenate([net.embed(mo.collate_leaves([items[i] for i in bi])).numpy()
                                   for bi in rs.batches(range(len(items)), items, rs.PAIR_BUDGET)])
    gb = rs.fit_gb(list(zf(Xtr)), ytr, seed)
    gF, gG = gb.predict(zf(Xte)), gb.predict(zf(XG))
    rows["M2L-GB"] = dict(base, mae=rs.mae(gF, yte), mae_R3=rs.mae(gG, tG), mae_R3_origtgt=rs.mae(gG, yte),
                          val_mae=rs.mae(gb.predict(zf(Xva)), yva))
    return rows


def m2l(datasets, seeds=(0, 1, 2, 3, 4), folds=(0, 1, 2, 3, 4), s_rel=None):
    s_rel = chosen_s_rel() if s_rel is None else s_rel
    out = os.path.join(RES, "p3d_runs.jsonl")
    done = done_keys(out, ("dataset", "model", "fold", "seed", "s_rel"))
    for ds in datasets:
        ex, tg = load_r3(ds); bd = None
        for k in folds:
            for seed in seeds:
                if all((ds, n, k, seed, s_rel) in done for n in ("M2L-MLP", "M2L-GB")):
                    continue
                bd = bd or rs.Bundle(ds); t0 = time.time()
                rows = m2l_run(bd, k, seed, ex, tg, s_rel)
                for n, r in rows.items():
                    r.update(task="p3d_m2l", dataset=ds, model=n, fold=k, seed=seed, wall_s=time.time() - t0)
                    append(out, r)
                print(f"m2l {ds} f={k} s={seed} mae={rows['M2L-MLP']['mae']:.4f} dR3={rows['M2L-MLP']['mae_R3'] - rows['M2L-MLP']['mae']:+.4f} "
                      f"val={rows['M2L-MLP']['val_mae']:.4f} (const {rows['M2L-MLP']['val_mae_const']:.4f}) wall={time.time() - t0:.0f}s", flush=True)


def pilot():
    """Pre-registered rule (prereg §2.4): M2L trains iff, on BOTH pilot datasets (fold 0, seed 0), M2L-MLP validation
    MAE < validation MAE of the constant predictor AND the probes moved. Try s_rel = 0.1; if it fails, 0.3; the first
    passing value is used for all runs. If neither passes, 0.3 is used and the failure is reported."""
    res = {}
    for s in S_REL:
        m2l(list(PILOT_DS), seeds=(0,), folds=(0,), s_rel=s)
        ok = True
        for l in open(os.path.join(RES, "p3d_runs.jsonl")):
            r = json.loads(l)
            if r["model"] == "M2L-MLP" and r["fold"] == 0 and r["seed"] == 0 and r["s_rel"] == s and r["dataset"] in PILOT_DS:
                passed = r["val_mae"] < r["val_mae_const"] and r["probe_move"] > 0
                res[f"{r['dataset']}@{s}"] = dict(val_mae=r["val_mae"], val_mae_const=r["val_mae_const"], probe_move=r["probe_move"], passed=passed)
                ok &= passed
        if ok:
            json.dump(dict(s_rel=s, passed=True, details=res), open(os.path.join(RES, "p3d_pilot.json"), "w"), indent=1)
            print("pilot passed with s_rel", s); return
    json.dump(dict(s_rel=S_REL[-1], passed=False, details=res), open(os.path.join(RES, "p3d_pilot.json"), "w"), indent=1)
    print("pilot FAILED for both s_rel values; using", S_REL[-1])


# ------------------------------------------------------------------ §3 matched controls
def ctrl_run(bd, k, seed, ex, tg, ds):
    f = bd.fold(k); d = bd.d; tr, va, te = f["tr"], f["va"], f["te"]
    yva, yte = bd.y[va], bd.y[te]
    rng = np.random.default_rng([data.REAL.index(ds), k, seed, 303])
    rep = set(rng.choice(tr, int(round(REPLACE_FRAC * len(tr))), replace=False).tolist())
    trF = [ex[bd.meta[i]["id"]] if i in rep else bd.F[i] for i in tr]
    ytr = np.array([tg[bd.meta[i]["id"]] if i in rep else bd.y[i] for i in tr])
    ids = [bd.meta[i]["id"] for i in te]; GF = [ex[j] for j in ids]; tG = np.array([tg[j] for j in ids])
    base = dict(n_replaced=len(rep), n_train=len(tr), n_val=len(va), n_test=len(te))
    rows = {}
    # M4 (same order and seeding as run_scaled: GB, then MLP)
    torch.manual_seed(seed); t0 = time.time()
    hf = lambda F: mo.handcrafted(F, d, True)
    Ztr = [hf(F) for F in trF]; Zva = [bd.hand(i) for i in va]; Zte = [bd.hand(i) for i in te]; ZG = [hf(G) for G in GF]
    gb = rs.fit_gb(Ztr, ytr, seed)
    rows["M4D-GB"] = dict(base, mae=rs.mae(gb.predict(np.stack(Zte)), yte), mae_R3=rs.mae(gb.predict(np.stack(ZG)), tG),
                          val_mae=rs.mae(gb.predict(np.stack(Zva)), yva))
    net = rs.FeatMLP(len(Ztr[0]))
    pred_fn, ep, vbest = rs.train_torch(net, rs.collate_vec, Ztr, ytr, Zva, yva, seed, 10**9)
    rows["M4D-MLP"] = dict(base, mae=rs.mae(pred_fn(Zte), yte), mae_R3=rs.mae(pred_fn(ZG), tG), val_mae=float(vbest), epochs=ep)
    # M5 (node features standardised with the fold's original-training-forest statistics, as in run_scaled)
    torch.manual_seed(seed)
    nf = lambda F: mo.node_feats(F, d, (f["med"], f["iqr"]))
    Ntr = [nf(F) for F in trF]; Nva = [nf(bd.F[i]) for i in va]; Nte = [nf(bd.F[i]) for i in te]; NG = [nf(G) for G in GF]
    net = mo.M5(d, rs.K)
    pred_fn, ep, vbest = rs.train_torch(net, mo.collate_nodes, Ntr, ytr, Nva, yva, seed, rs.NODE_BUDGET)
    rows["M5D"] = dict(base, mae=rs.mae(pred_fn(Nte), yte), mae_R3=rs.mae(pred_fn(NG), tG), val_mae=float(vbest), epochs=ep,
                       train_time_s=time.time() - t0)
    return rows


def ctrl(datasets, seeds=(0, 1, 2, 3, 4), folds=(0, 1, 2, 3, 4)):
    out = os.path.join(RES, "p3d_runs.jsonl")
    done = done_keys(out, ("dataset", "model", "fold", "seed"))
    for ds in datasets:
        ex, tg = load_r3(ds); bd = None
        for k in folds:
            for seed in seeds:
                if all((ds, n, k, seed) in done for n in ("M4D-GB", "M4D-MLP", "M5D")):
                    continue
                bd = bd or rs.Bundle(ds); t0 = time.time()
                rows = ctrl_run(bd, k, seed, ex, tg, ds)
                for n, r in rows.items():
                    r.update(task="p3d_ctrl", dataset=ds, model=n, fold=k, seed=seed, wall_s=time.time() - t0)
                    append(out, r)
                print(f"ctrl {ds} f={k} s={seed} " + " ".join(f"{n} d={r['mae_R3'] - r['mae']:+.4f}" for n, r in rows.items())
                      + f" wall={time.time() - t0:.0f}s", flush=True)


# ------------------------------------------------------------------ §1 L1 under learned measures
def mix_cdf(x, alpha, loc, beta, f):
    """CDF of feature f under all J measures, matching models.Measures.cdf in float64. x: (n,) → (n, J)."""
    a = alpha[:, f, :]; pi = np.exp(a - a.max(-1, keepdims=True)); pi /= pi.sum(-1, keepdims=True)
    s = np.logaddexp(0, beta[:, f, :]) + 1e-3
    fin = np.isfinite(x); xs = np.where(fin, x, 0.0)
    z = (xs[:, None, None] - loc[None, :, f, :]) / s[None]
    c = (pi[None] / (1 + np.exp(-z))).sum(-1)
    return np.where(fin[:, None], c, (x > 0).astype(float)[:, None])


def sample(alpha, loc, beta, j, n, rng):
    d = alpha.shape[1]; X = np.empty((n, d))
    for f in range(d):
        a = alpha[j, f]; pi = np.exp(a - a.max()); pi /= pi.sum()
        comp = rng.choice(len(pi), n, p=pi); s = np.logaddexp(0, beta[j, f, comp]) + 1e-3
        u = rng.random(n).clip(1e-12, 1 - 1e-12)
        X[:, f] = loc[j, f, comp] + s * np.log(u / (1 - u))
    return X


def l1(datasets):
    out = os.path.join(RES, "p3d_l1.jsonl")
    done = done_keys(out, ("dataset", "id"))
    for ds in datasets:
        ex, _ = load_r3(ds); d = data.split(ds)[0].shape[1]
        for k in range(5):
            Z = {m: np.load(os.path.join(STAB, f"{ds}_{m}_f{k}.npz")) for m in ("M1", "M1h")}
            ids = list(Z["M1"]["ids"]); t0 = time.time(); n_ex = 0
            for i, fid in enumerate(ids):
                if (ds, fid) in done:
                    continue
                F = fo.load_forest(ds, fid); G = ex[fid]
                row = dict(dataset=ds, fold=k, id=fid)
                cl = refine.cells(F + G, d, cap=CELL_CAP)
                if cl is not None:
                    lo, hi, idx = cl
                    pF = np.mean([F[t]["val"][idx[:, t], 1] for t in range(len(F))], 0)
                    pG = G[0]["val"][idx[:, len(F)], 1]
                    dp = np.abs(pG - pF)
                    for m in ("M1", "M1h"):
                        al, lc, be = Z[m]["alpha"], Z[m]["loc"], Z[m]["beta"]
                        mass = np.ones((len(lo), al.shape[0]))
                        for f in range(d):
                            mass *= np.clip(mix_cdf(hi[:, f], al, lc, be, f) - mix_cdf(lo[:, f], al, lc, be, f), 0, None)
                        row[f"L1_{m}"] = (dp[:, None] * mass).sum(0).tolist()
                        row[f"mass_{m}"] = mass.sum(0).tolist()
                    row.update(method="exact", n_cells=len(lo)); n_ex += 1
                    if i % 10 == 0:  # MC-vs-exact validation on every 10th exact forest (M1 measures)
                        rng = np.random.default_rng([data.REAL.index(ds), k, i, 56])
                        al, lc, be = Z["M1"]["alpha"], Z["M1"]["loc"], Z["M1"]["beta"]
                        row["mc_check_M1"] = [float(np.abs(fo.eval_forest(G, X)[:, 1] - fo.eval_forest(F, X)[:, 1]).mean())
                                              for X in (sample(al, lc, be, j, MC_N, rng) for j in range(al.shape[0]))]
                else:
                    rng = np.random.default_rng([data.REAL.index(ds), k, i, 55])
                    for m in ("M1", "M1h"):
                        al, lc, be = Z[m]["alpha"], Z[m]["loc"], Z[m]["beta"]
                        L, S = [], []
                        for j in range(al.shape[0]):
                            X = sample(al, lc, be, j, MC_N, rng)
                            v = np.abs(fo.eval_forest(G, X)[:, 1] - fo.eval_forest(F, X)[:, 1])
                            L.append(float(v.mean())); S.append(float(v.std(ddof=1) / np.sqrt(MC_N)))
                        row[f"L1_{m}"] = L; row[f"se_{m}"] = S
                    row.update(method="mc", n_cells=None, mc_n=MC_N)
                append(out, row)
            print(f"l1 {ds} f={k}: {len(ids)} forests ({n_ex} exact) in {time.time() - t0:.0f}s", flush=True)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("stage"); ap.add_argument("--datasets", default=",".join(data.REAL))
    a = ap.parse_args(); ds = a.datasets.split(",")
    {"pilot": lambda: pilot(), "stab": lambda: stab(ds), "m2l": lambda: m2l(ds), "ctrl": lambda: ctrl(ds), "l1": lambda: l1(ds)}[a.stage]()


if __name__ == "__main__":
    main()
