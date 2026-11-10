"""Scaled Phase-3 runner (resumable). Implements preregistration/phase3_prereg.md.

Tasks: within (forest-only, primary), data (M2b), cross (forest-only, leave-one-dataset-out, relative targets),
synth (T3/H4). Results: results/scaled_<task>.jsonl, one row per (dataset, model, fold, seed).
"""
import argparse, json, os, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np
import torch
import torch.nn as nn
from scipy.stats import spearmanr
from sklearn.ensemble import GradientBoostingRegressor
from sklearn.metrics import roc_auc_score
import data, forests as fo, models as mo

HERE = os.path.dirname(os.path.abspath(__file__))
torch.set_num_threads(int(os.environ.get("TORCH_THREADS", "1")))
J, M, K, P_PROBES = 16, 4, 2, 64
PAIR_BUDGET, NODE_BUDGET, MAX_B = 200_000, 120_000, 32
N_FOLDS = 5


# ================================================================== utilities

def mae(p, y):
    return float(np.mean(np.abs(np.asarray(p) - np.asarray(y))))


def metrics(pred, y, ytr):
    pred = np.asarray(pred); y = np.asarray(y)
    rho = float(spearmanr(pred, y).statistic) if np.std(pred) > 0 and np.std(y) > 0 else 0.0
    r2 = float(1 - np.sum((pred - y) ** 2) / max(np.sum((y - np.mean(y)) ** 2), 1e-12))
    return dict(mae=mae(pred, y), mae_const=mae(np.full(len(y), np.mean(ytr)), y), spearman=rho, r2=r2)


def size_of(it):
    if isinstance(it, np.ndarray):
        return 1
    return len(it["pl"]) if "pl" in it else it["n"]


def batches(idx, items, budget):
    b, s = [], 0
    for i in idx:
        z = size_of(items[i])
        if b and (s + z > budget or len(b) >= MAX_B):
            yield b; b, s = [], 0
        b.append(i); s += z
    if b:
        yield b


class FeatMLP(nn.Module):
    """Readout used for fixed feature vectors (same architecture as M1's readout)."""
    def __init__(self, n_in):
        super().__init__()
        self.norm = nn.LayerNorm(n_in); self.head = mo.mlp(n_in, 64, 1)

    def forward(self, b):
        return self.head(self.norm(b)).squeeze(-1)


def collate_vec(items):
    return torch.as_tensor(np.stack(items), dtype=torch.float32)


def train_torch(model, collate, Xtr, ytr, Xva, yva, seed, budget, epochs=150, patience=20, lr=3e-3, variants=None):
    """Xtr: list of featurised items; variants: optional list (per item) of alternative featurisations (M5aug)."""
    g = np.random.default_rng(seed)
    mu, sd = float(np.mean(ytr)), float(np.std(ytr) + 1e-8)
    yt = torch.tensor((np.asarray(ytr) - mu) / sd, dtype=torch.float32)
    opt = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=1e-4)
    best, best_state, bad, ep = np.inf, None, 0, 0

    def predict(items):
        model.eval(); out = []
        with torch.no_grad():
            for bi in batches(range(len(items)), items, budget):
                out.append(model(collate([items[i] for i in bi])).numpy())
        return np.concatenate(out) * sd + mu

    for ep in range(1, epochs + 1):
        model.train()
        cur = Xtr if variants is None else [v[g.integers(len(v))] if g.random() < 2 / 3 else x
                                            for x, v in zip(Xtr, variants)]
        perm = g.permutation(len(cur))
        for bi in batches(perm, cur, budget):
            loss = ((model(collate([cur[i] for i in bi])) - yt[bi]) ** 2).mean()
            opt.zero_grad(); loss.backward(); opt.step()
        v = mae(predict(Xva), yva)
        if v < best - 1e-6:
            best, bad = v, 0
            best_state = {k: t.clone() for k, t in model.state_dict().items()}
        else:
            bad += 1
            if bad >= patience:
                break
    model.load_state_dict(best_state)
    return predict, ep, best


def fit_gb(Ztr, ytr, seed):
    return GradientBoostingRegressor(n_estimators=200, max_depth=3, learning_rate=0.05, subsample=0.8,
                                     random_state=seed).fit(np.stack(Ztr), ytr)


# ================================================================== per-dataset / per-fold caches

class Bundle:
    def __init__(self, ds):
        self.ds = ds
        self.meta = fo.load_meta(ds)
        self.F = [fo.load_forest(ds, m["id"]) for m in self.meta]
        Xp, yp, Xt, yt = data.split(ds)
        self.d, self.Xpool, self.Xtest = Xp.shape[1], Xp, Xt
        self.y = np.array([m["test_acc"] for m in self.meta])
        self.grp = np.array([m["group"] for m in self.meta])
        self.ntrees = np.array([m["n_trees"] for m in self.meta])
        self._leaf, self._hand, self.folds = {}, {}, {}

    def leaf(self, i, hard=False):
        if (i, hard) not in self._leaf:
            self._leaf[(i, hard)] = mo.leaf_feats(self.F[i], self.d, hard=hard)
        return self._leaf[(i, hard)]

    def hand(self, i):
        if i not in self._hand:
            self._hand[i] = mo.handcrafted(self.F[i], self.d, True)
        return self._hand[i]

    def fold(self, k):
        if k in self.folds:
            return self.folds[k]
        te_g, va_g = k, (k + 1) % N_FOLDS
        tr = np.where((self.grp != te_g) & (self.grp != va_g))[0]
        va = np.where(self.grp == va_g)[0]; te = np.where(self.grp == te_g)[0]
        pool = fo.threshold_pool([self.F[i] for i in tr], self.d)
        q = (np.arange(M) + 0.5) / M
        loc = np.stack([np.quantile(p, q) for p in pool])
        iqr = np.array([max(np.subtract(*np.percentile(p, [75, 25])), 1e-3) for p in pool])
        med = np.array([np.median(p) for p in pool])
        rng = np.random.default_rng([data.REAL.index(self.ds) if self.ds in data.REAL else 99, k, 777])
        Ft = [self.F[i] for i in te]
        # H7 shifted test sets (shared by all models and seeds)
        S1, cov_tr = [], 0
        for F in Ft:
            G = fo.rewrite_forest(F, rng, self.d, pool, n_steps=8, transfer=True)
            S1.append(G)
        S2 = [fo.compress_forest(F) for F in Ft]
        cov_s2 = float(np.mean([sum(len(a["left"]) != len(b["left"]) for a, b in zip(F, G)) > 0 for F, G in zip(Ft, S2)]))
        # H1/T2 invariance sets
        P1 = [fo.rewrite_forest(F, rng, self.d, pool, n_steps=4, transfer=False) for F in Ft]
        PT = [(j, fo.rw_transfer(F, rng, pool)) for j, F in enumerate(Ft)]
        PT = [(j, G) for j, G in PT if G is not None]
        N1 = [fo.neg_leaf_value(F, rng) for F in Ft]
        N2 = [(j, fo.neg_threshold_move(F, rng, iqr)) for j, F in enumerate(Ft)]
        N2 = [(j, G) for j, G in N2 if G is not None]
        # numerical check of function preservation (prereg: ≤ 1e-12)
        X = self.Xtest[:2000]
        maxdev = max(max(np.abs(fo.eval_forest(F, X) - fo.eval_forest(G, X)).max() for F, G in zip(Ft, S1)),
                     max(np.abs(fo.eval_forest(Ft[j], X) - fo.eval_forest(G, X)).max() for j, G in PT) if PT else 0.0)
        # M5aug training variants
        aug = {i: [fo.rewrite_forest(self.F[i], rng, self.d, pool, n_steps=4, transfer=True) for _ in range(2)] for i in tr}
        f = dict(tr=tr, va=va, te=te, pool=pool, loc=loc, iqr=iqr, med=med, S1=S1, S2=S2, P1=P1, PT=PT, N1=N1, N2=N2,
                 aug=aug, cov_transfer=len(PT) / len(Ft), cov_s2=cov_s2, shift_maxdev=float(maxdev),
                 te3=np.where(self.ntrees[te] >= 3)[0])
        self.folds[k] = f
        return f


def shift_and_invariance(pred_fn, featurize, bd, f, sd_y):
    """Returns MAE on S1/S2 and invariance diagnostics; pred_fn maps a list of featurised items to predictions."""
    yte = bd.y[f["te"]]
    base = pred_fn([featurize(F) for F in [bd.F[i] for i in f["te"]]])
    s1 = pred_fn([featurize(G) for G in f["S1"]]); s2 = pred_fn([featurize(G) for G in f["S2"]])
    p1 = pred_fn([featurize(G) for G in f["P1"]])
    pt = pred_fn([featurize(G) for _, G in f["PT"]]) if f["PT"] else np.array([])
    n1 = pred_fn([featurize(G) for G in f["N1"]])
    n2 = pred_fn([featurize(G) for _, G in f["N2"]]) if f["N2"] else np.array([])
    pos = np.abs(p1 - base) / sd_y
    post = np.abs(pt - base[[j for j, _ in f["PT"]]]) / sd_y if f["PT"] else np.array([np.nan])
    neg = np.r_[np.abs(n1 - base), np.abs(n2 - base[[j for j, _ in f["N2"]]]) if f["N2"] else []] / sd_y
    allpos = np.r_[pos, post[np.isfinite(post)]]
    sc = np.r_[allpos, neg]; lab = np.r_[np.zeros(len(allpos)), np.ones(len(neg))]
    return dict(mae_S1=mae(s1, yte), mae_S2=mae(s2, yte),
                inv_err_rel_mean=float(pos.mean()), inv_err_rel_max=float(pos.max()),
                inv_transfer_rel_mean=float(np.nanmean(post)), inv_transfer_rel_max=float(np.nanmax(post)),
                auroc_pos_vs_neg=float(roc_auc_score(lab, sc)) if sc.std() > 0 else 0.5,
                cov_transfer=f["cov_transfer"], cov_s2=f["cov_s2"], shift_maxdev=f["shift_maxdev"])


def to64(b):
    return {k: (v.double() if torch.is_tensor(v) and v.is_floating_point() else v) for k, v in b.items()}


# ================================================================== within-dataset runs

def run_fold_seed(bd, k, seed, model, track, hook=None, do_shift=True, capture=None):
    # capture (Phase 3d): optional read-only callback receiving the trained M1/M1h objects; consumes no randomness
    f = bd.fold(k); d = bd.d
    tr, va, te = f["tr"], f["va"], f["te"]
    ytr, yva, yte = bd.y[tr], bd.y[va], bd.y[te]
    sd_y = float(np.std(ytr)); torch.manual_seed(seed); rng = np.random.default_rng(seed)
    rows = {}; t0 = time.time()

    def finish(name, pred_te, pred_fn, featurize, val_mae, extra=None):
        r = metrics(pred_te, yte, ytr)
        r["val_mae"] = float(val_mae)
        r["mae_T3"] = mae(pred_te[f["te3"]], yte[f["te3"]]) if len(f["te3"]) else float("nan")
        if do_shift:
            r.update(shift_and_invariance(pred_fn, featurize, bd, f, sd_y))
        if hook is not None:
            r.update(hook(name, pred_fn, featurize, f))
        if extra:
            r.update(extra)
        rows[name] = r

    if model in ("M1", "M1h"):
        hard = model == "M1h"
        net = mo.M1(J, d, M, K, f["loc"], f["iqr"] / M)
        lf = lambda F: mo.leaf_feats(F, d, hard=hard)
        Xtr = [bd.leaf(i, hard) for i in tr]; Xva = [bd.leaf(i, hard) for i in va]; Xte = [bd.leaf(i, hard) for i in te]
        pred_fn, ep, vbest = train_torch(net, mo.collate_leaves, Xtr, ytr, Xva, yva, seed, PAIR_BUDGET)
        nm = "M1h" if hard else "M1"
        finish(nm + "-MLP", pred_fn(Xte), pred_fn, lf, vbest, dict(epochs=ep, n_params=sum(p.numel() for p in net.parameters())))
        rows[nm + "-MLP"]["train_time_s"] = time.time() - t0
        # float64 check (prereg H1) on fold 0, seed 0
        if k == 0 and seed == 0 and do_shift:
            torch.set_default_dtype(torch.float64); net.double()
            def pred64(items):
                with torch.no_grad():
                    return np.concatenate([net(mo.collate_leaves([items[i] for i in bi], dtype=torch.float64)).numpy()
                                           for bi in batches(range(len(items)), items, PAIR_BUDGET)])
            Ft = [bd.F[i] for i in te]
            b0 = pred64([lf(F) for F in Ft]); b1 = pred64([lf(G) for G in f["P1"]])
            bt = pred64([lf(G) for _, G in f["PT"]]) if f["PT"] else np.array([0.0])
            scale = float(np.std(b0) + 1e-12)
            rows[nm + "-MLP"]["inv64_rel_max"] = float(max(np.abs(b1 - b0).max(),
                np.abs(bt - b0[[j for j, _ in f["PT"]]]).max() if f["PT"] else 0.0) / max(sd_y, 1e-12))
            torch.set_default_dtype(torch.float32); net.float()
        # M1-GB: GB on z of the trained M1 (fit on training forests; validation for selection)
        net.eval()
        def zf(items):
            with torch.no_grad():
                return np.concatenate([net.embed(mo.collate_leaves([items[i] for i in bi])).numpy()
                                       for bi in batches(range(len(items)), items, PAIR_BUDGET)])
        gb = fit_gb(list(zf(Xtr)), ytr, seed)
        gpred = lambda items: gb.predict(zf(items))
        finish(nm + "-GB", gpred(Xte), gpred, lf, mae(gpred(Xva), yva))
        if capture is not None:
            capture(nm, net, pred_fn, gpred, zf, lf, f)
    elif model == "M4":
        hf = lambda F: mo.handcrafted(F, d, True)
        Ztr = [bd.hand(i) for i in tr]; Zva = [bd.hand(i) for i in va]; Zte = [bd.hand(i) for i in te]
        gb = fit_gb(Ztr, ytr, seed); gpred = lambda items: gb.predict(np.stack(items))
        finish("M4-GB", gpred(Zte), gpred, hf, mae(gpred(Zva), yva))
        net = FeatMLP(len(Ztr[0]))
        pred_fn, ep, vbest = train_torch(net, collate_vec, Ztr, ytr, Zva, yva, seed, 10**9)
        finish("M4-MLP", pred_fn(Zte), pred_fn, hf, vbest, dict(epochs=ep))
    elif model == "M1nl":
        net = mo.M1nl(J, d, M, K, f["loc"], f["iqr"] / M)
        lf = lambda F: mo.leaf_feats(F, d)
        pred_fn, ep, vbest = train_torch(net, mo.collate_leaves, [bd.leaf(i) for i in tr], ytr,
                                         [bd.leaf(i) for i in va], yva, seed, PAIR_BUDGET)
        finish("M1nl", pred_fn([bd.leaf(i) for i in te]), pred_fn, lf, vbest, dict(epochs=ep))
    elif model in ("M5", "M5aug"):
        nf = lambda F: mo.node_feats(F, d, (f["med"], f["iqr"]))
        key = "_nodes"
        if key not in f:
            f[key] = {i: nf(bd.F[i]) for i in np.r_[tr, va, te]}
        variants = None
        if model == "M5aug":
            if "_augnodes" not in f:
                f["_augnodes"] = {i: [nf(G) for G in f["aug"][i]] for i in tr}
            variants = [f["_augnodes"][i] for i in tr]
        net = mo.M5(d, K)
        pred_fn, ep, vbest = train_torch(net, mo.collate_nodes, [f[key][i] for i in tr], ytr,
                                         [f[key][i] for i in va], yva, seed, NODE_BUDGET, variants=variants)
        finish(model, pred_fn([f[key][i] for i in te]), pred_fn, nf, vbest, dict(epochs=ep))
    elif model in ("M2a", "M2c", "M2b"):
        lo_ = np.array([p.min() for p in f["pool"]]); hi_ = np.array([p.max() for p in f["pool"]])
        if model == "M2b":
            probes = bd.Xpool[rng.choice(len(bd.Xpool), P_PROBES, replace=False)]
        else:
            probes = lo_ + (hi_ - lo_) * rng.random((P_PROBES, d))
            if model == "M2c":  # 32 generalised points: c, c⁺ (nextafter), ±∞ on 2 coordinates each
                for r in range(P_PROBES // 2, P_PROBES):
                    for c in rng.choice(d, min(2, d), replace=False):
                        th = rng.choice(f["pool"][c]); o = rng.integers(4)
                        probes[r, c] = [th, np.nextafter(th, np.inf), np.inf, -np.inf][o]
        pf = lambda F: mo.probe_feats(F, probes)
        Ztr = [pf(bd.F[i]) for i in tr]
        gb = fit_gb(Ztr, ytr, seed); gpred = lambda items: gb.predict(np.stack(items))
        finish(model, gpred([pf(bd.F[i]) for i in te]), gpred, pf, mae(gpred([pf(bd.F[i]) for i in va]), yva))
    for r in rows.values():
        r.setdefault("train_time_s", time.time() - t0)
        r.update(n_train=len(tr), n_val=len(va), n_test=len(te))
    return rows


ROWS_OF = {"M1": ["M1-MLP", "M1-GB"], "M1h": ["M1h-MLP", "M1h-GB"], "M4": ["M4-GB", "M4-MLP"]}


# ================================================================== cross-dataset (forest-only, relative targets)

def run_cross(test_ds, model, seed, datasets, bundles):
    torch.manual_seed(seed); rng = np.random.default_rng([seed, 31])
    t0 = time.time()

    def feat(ds):
        d = bundles[ds].d
        if model == "M1x":
            return lambda F: mo.leaf_feats(F, d, mo.forest_intrinsic_norm(F, d))
        if model == "M5x":
            return lambda F: mo.node_feats(F, d, mo.forest_intrinsic_norm(F, d))
        return lambda F: mo.handcrafted(F, d, False)

    X, y = [], []
    for ds in datasets:
        if ds == test_ds:
            continue
        bd = bundles[ds]; ft = feat(ds)
        sel = rng.choice(len(bd.F), 100, replace=False)
        X += [ft(bd.F[i]) for i in sel]; y += list(bd.y[sel] - bd.y.mean())
    y = np.array(y); perm = rng.permutation(len(y)); nva = len(y) // 5
    va, tr = perm[:nva], perm[nva:]
    bt = bundles[test_ds]; ft = feat(test_ds)
    Xte = [ft(F) for F in bt.F]; yte = bt.y
    if model == "M1x":
        net = mo.M1(J, 1, M, K, None, None, exchangeable=True)
        col = lambda its: mo.collate_leaves(its, exchangeable=True)
        pred_fn, ep, _ = train_torch(net, col, [X[i] for i in tr], y[tr], [X[i] for i in va], y[va], seed, PAIR_BUDGET, epochs=100)
    elif model == "M5x":
        net = mo.M5(1, K, use_feat=False)
        pred_fn, ep, _ = train_torch(net, mo.collate_nodes, [X[i] for i in tr], y[tr], [X[i] for i in va], y[va], seed, NODE_BUDGET, epochs=100)
    elif model == "M4x-MLP":
        net = FeatMLP(len(X[0]))
        pred_fn, ep, _ = train_torch(net, collate_vec, [X[i] for i in tr], y[tr], [X[i] for i in va], y[va], seed, 10**9)
    else:
        gb = fit_gb([X[i] for i in tr], y[tr], seed); pred_fn = lambda its: gb.predict(np.stack(its)); ep = 0
    p = pred_fn(Xte)
    pc, yc = p - p.mean(), yte - yte.mean()
    return dict(mae_centered=mae(pc, yc), mae_const_centered=mae(np.zeros_like(yc), yc),
                spearman=float(spearmanr(p, yte).statistic) if np.std(p) > 0 else 0.0,
                mae_raw_rel=mae(p, yte - yte.mean()), epochs=ep, train_time_s=time.time() - t0)


# ================================================================== main

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--task", required=True, choices=["within", "data", "cross", "synth"])
    ap.add_argument("--datasets", default=",".join(data.REAL))
    ap.add_argument("--models", default="")
    ap.add_argument("--seeds", default="0,1,2,3,4")
    ap.add_argument("--folds", default="0,1,2,3,4")
    a = ap.parse_args()
    os.makedirs(os.path.join(HERE, "results"), exist_ok=True)
    out = os.path.join(HERE, "results", f"{os.environ.get('RUN_TAG', 'scaled')}_{a.task}.jsonl")
    done = set()
    if os.path.exists(out):
        for l in open(out):
            try:
                r = json.loads(l)
            except json.JSONDecodeError:  # half-written line after a kill: ignore (run will be redone)
                continue
            done.add((r["dataset"], r["model"], r["fold"], r["seed"]))
    default = {"within": "M1,M4,M1nl,M5,M5aug,M2a,M2c", "data": "M2b", "cross": "M1x,M5x,M4x-GB,M4x-MLP",
               "synth": "M1,M1J64"}[a.task]
    models = (a.models or default).split(",")
    seeds = [int(s) for s in a.seeds.split(",")]; folds = [int(x) for x in a.folds.split(",")]
    dsets = a.datasets.split(",") if a.task != "synth" else data.SYNTH

    def emit(r):
        with open(out, "a") as fh:
            fh.write(json.dumps(r) + "\n")
        print(f"{r['task']} {r['dataset']} {r['model']} f={r['fold']} s={r['seed']} "
              f"mae={r.get('mae', r.get('mae_centered', float('nan'))):.4f} rho={r.get('spearman', float('nan')):.3f} "
              f"S1={r.get('mae_S1', float('nan')):.4f} inv={r.get('inv_err_rel_max', float('nan')):.1e} wall={r['wall_s']:.1f}s", flush=True)

    if a.task == "cross":
        # --datasets selects the HELD-OUT datasets only; training always uses all other real datasets.
        bundles = {ds: Bundle(ds) for ds in data.REAL}
        for ds in dsets:
            for model in models:
                for seed in seeds:
                    if (ds, model, -1, seed) in done:
                        continue
                    t0 = time.time(); r = run_cross(ds, model, seed, data.REAL, bundles)
                    r.update(task="cross", dataset=ds, model=model, fold=-1, seed=seed, wall_s=time.time() - t0)
                    emit(r)
        return

    global J
    for ds in dsets:
        bd = None
        for model in models:
            names = ROWS_OF.get(model, [model])
            if model in ("M1J64", "M1hJ64"):
                names = [model + "-MLP", model + "-GB"]
            for k in folds:
                for seed in seeds:
                    if all((ds, n, k, seed) in done for n in names):
                        continue
                    bd = bd or Bundle(ds)
                    t0 = time.time()
                    if model in ("M1J64", "M1hJ64"):
                        base = model.replace("J64", "")
                        J = 64; rows = run_fold_seed(bd, k, seed, base, a.task); J = 16
                        rows = {n.replace(base, model, 1): v for n, v in rows.items()}
                    else:
                        rows = run_fold_seed(bd, k, seed, model, a.task)
                    for n, r in rows.items():
                        r.update(task=a.task, dataset=ds, model=n, fold=k, seed=seed, wall_s=time.time() - t0)
                        emit(r)


if __name__ == "__main__":
    main()
