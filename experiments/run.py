"""Phase 3 pilot runner (resumable). Tasks:
  within : T1 within-dataset, FOREST-ONLY (primary). 5 group-folds × seeds.
  data   : T1 within-dataset, with unlabelled training inputs (M2b prediction-vector probes). Secondary track.
  cross  : T1 cross-dataset, FOREST-ONLY, leave-one-dataset-out. × seeds.
H1/T2 invariance diagnostics are computed inside each torch/fixed-feature run on the test forests.
Results appended to results/<tag>.jsonl; finished (task, ds, model, fold, seed) keys are skipped.
"""
import argparse, json, os, time
import numpy as np
import torch
from scipy.stats import spearmanr
from sklearn.ensemble import GradientBoostingRegressor
from sklearn.metrics import roc_auc_score
import data, forests as fo, models as mo

HERE = os.path.dirname(os.path.abspath(__file__))
torch.set_num_threads(2)
J, M, K = 16, 4, 2
P_PROBES = 64


def metrics(pred, y, ytr):
    pred = np.asarray(pred); y = np.asarray(y)
    mae = float(np.mean(np.abs(pred - y)))
    mae_const = float(np.mean(np.abs(np.mean(ytr) - y)))
    rho = float(spearmanr(pred, y).statistic) if np.std(pred) > 0 else 0.0
    r2 = float(1 - np.sum((pred - y) ** 2) / np.sum((y - np.mean(y)) ** 2))
    return dict(mae=mae, mae_const=mae_const, spearman=rho, r2=r2)


# ------------------------------------------------------------------ generic training for torch models

def train_torch(model, collate, Xtr, ytr, Xva, yva, seed, bs=16, epochs=150, patience=20, lr=3e-3):
    g = torch.Generator().manual_seed(seed)
    mu, sd = float(np.mean(ytr)), float(np.std(ytr) + 1e-8)
    ytr_t = torch.tensor((np.asarray(ytr) - mu) / sd, dtype=torch.float32)
    opt = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=1e-4)
    vb = collate(Xva)
    best, best_state, bad = np.inf, None, 0
    for ep in range(epochs):
        model.train()
        perm = torch.randperm(len(Xtr), generator=g).tolist()
        for i in range(0, len(perm), bs):
            idx = perm[i:i + bs]
            b = collate([Xtr[j] for j in idx])
            loss = ((model(b) - ytr_t[idx]) ** 2).mean()
            opt.zero_grad(); loss.backward(); opt.step()
        model.eval()
        with torch.no_grad():
            v = float(np.mean(np.abs(model(vb).numpy() * sd + mu - np.asarray(yva))))
        if v < best - 1e-5:
            best, bad = v, 0
            best_state = {k: t.clone() for k, t in model.state_dict().items()}
        else:
            bad += 1
            if bad >= patience:
                break
    model.load_state_dict(best_state)
    model.eval()

    def predict(items):
        out = []
        with torch.no_grad():
            for i in range(0, len(items), 32):
                out.append(model(collate(items[i:i + 32])).numpy())
        return np.concatenate(out) * sd + mu
    return predict, ep + 1


# ------------------------------------------------------------------ invariance diagnostics (H1 / T2)

def invariance(pred_fn, featurize, test_forests, d, pool, scale, rng, sd_y):
    """H1/T2 diagnostics. Positives: (a) tree-wise exact rewrites; (b) cross-tree transfer (forest-level only).
    Negatives: leaf-value change, threshold move. All deltas relative to sd of training targets."""
    base = pred_fn([featurize(F) for F in test_forests])
    P = pred_fn([featurize(fo.rewrite_forest(F, rng, d, pool, n_steps=4, transfer=False)) for F in test_forests])
    pos = np.abs(P - base) / sd_y
    tr = [(i, fo.rw_transfer(F, rng, pool)) for i, F in enumerate(test_forests)]
    tr = [(i, G) for i, G in tr if G is not None]
    if tr:
        PT = pred_fn([featurize(G) for _, G in tr])
        post = np.abs(PT - base[[i for i, _ in tr]]) / sd_y
    else:
        post = np.array([np.nan])
    N1 = pred_fn([featurize(fo.neg_leaf_value(F, rng)) for F in test_forests])
    negs2 = [fo.neg_threshold_move(F, rng, scale) for F in test_forests]
    keep = [i for i, n in enumerate(negs2) if n is not None]
    N2 = pred_fn([featurize(negs2[i]) for i in keep])
    neg = np.concatenate([np.abs(N1 - base), np.abs(N2 - base[keep])]) / sd_y
    allpos = np.r_[pos, post[np.isfinite(post)]]
    lab = np.r_[np.zeros(len(allpos)), np.ones(len(neg))]
    sc = np.r_[allpos, neg]
    au = float(roc_auc_score(lab, sc)) if sc.std() > 0 else 0.5
    return dict(inv_err_rel_mean=float(pos.mean()), inv_err_rel_max=float(pos.max()),
                inv_transfer_rel_mean=float(np.nanmean(post)), inv_transfer_rel_max=float(np.nanmax(post)),
                n_transfer=len(tr), neg_delta_rel_mean=float(neg.mean()), auroc_pos_vs_neg=au)


# ------------------------------------------------------------------ data access

_CACHE = {}


def dataset_bundle(ds):
    if ds not in _CACHE:
        meta = fo.load_meta(ds)
        Fs = [fo.load_forest(ds, m["id"]) for m in meta]
        Xp, yp, Xt, yt = data.split(ds)
        _CACHE[ds] = dict(meta=meta, F=Fs, d=Xp.shape[1], Xpool=Xp)
    return _CACHE[ds]


def pool_stats(Fs, d):
    pool = fo.threshold_pool(Fs, d)
    q = (np.arange(M) + 0.5) / M
    loc = np.stack([np.quantile(p, q) for p in pool])
    iqr = np.array([max(np.subtract(*np.percentile(p, [75, 25])), 1e-3) for p in pool])
    med = np.array([np.median(p) for p in pool])
    rng_ = np.array([max(p.max() - p.min(), 1e-3) for p in pool])
    return pool, loc, iqr, med, rng_


# ------------------------------------------------------------------ one run

def run_within(ds, model, fold, seed, track):
    bd = dataset_bundle(ds); d = bd["d"]; meta = bd["meta"]
    grp = np.array([m["group"] for m in meta]); y = np.array([m["test_acc"] for m in meta])
    te_g, va_g = fold, (fold + 1) % 5
    tr = np.where((grp != te_g) & (grp != va_g))[0]; va = np.where(grp == va_g)[0]; te = np.where(grp == te_g)[0]
    Ftr = [bd["F"][i] for i in tr]
    pool, loc, iqr, med, rng_ = pool_stats(Ftr, d)
    torch.manual_seed(seed); rng = np.random.default_rng(seed)
    lo_ = np.array([p.min() for p in pool]); hi_ = np.array([p.max() for p in pool])
    t0 = time.time(); extra = {}

    if model in ("M1", "M1nl", "M5"):
        if model == "M5":
            feat = lambda F: mo.node_feats(F, d, (med, iqr)); col = mo.collate_nodes
            net = mo.M5(d, K)
        else:
            feat = lambda F: mo.leaf_feats(F, d); col = mo.collate_leaves
            net = (mo.M1 if model == "M1" else mo.M1nl)(J, d, M, K, loc, iqr / M)
        Xtr = [feat(bd["F"][i]) for i in tr]; Xva = [feat(bd["F"][i]) for i in va]; Xte = [feat(bd["F"][i]) for i in te]
        pred_fn, ep = train_torch(net, col, Xtr, y[tr], Xva, y[va], seed)
        pred = pred_fn(Xte); extra["epochs"] = ep
        extra["n_params"] = int(sum(p.numel() for p in net.parameters()))
    else:
        if model == "M2a":
            probes = lo_ + (hi_ - lo_) * rng.random((P_PROBES, d))
            feat = lambda F: mo.probe_feats(F, probes)
        elif model == "M2b":
            probes = bd["Xpool"][rng.choice(len(bd["Xpool"]), P_PROBES, replace=False)]
            feat = lambda F: mo.probe_feats(F, probes)
        elif model == "M4":
            feat = lambda F: mo.handcrafted(F, d, True)
        Ztr = np.stack([feat(bd["F"][i]) for i in np.r_[tr, va]])
        gbr = GradientBoostingRegressor(n_estimators=200, max_depth=3, learning_rate=0.05, subsample=0.8,
                                        random_state=seed).fit(Ztr, y[np.r_[tr, va]])
        pred_fn = lambda items: gbr.predict(np.stack(items))
        pred = pred_fn([feat(bd["F"][i]) for i in te])
    res = metrics(pred, y[te], y[tr])
    res["train_time_s"] = time.time() - t0
    t1 = time.time()
    res.update(invariance(pred_fn, feat, [bd["F"][i] for i in te], d, pool, iqr, rng, float(np.std(y[tr]))))
    res["inv_time_s"] = time.time() - t1
    res.update(extra); res.update(n_train=len(tr), n_val=len(va), n_test=len(te))
    return res


def run_cross(test_ds, model, seed):
    torch.manual_seed(seed); rng = np.random.default_rng(seed)
    tr_ds = [x for x in data.DATASETS if x != test_ds]
    items = {}
    t0 = time.time()

    def feat_fn(dname):
        d = dataset_bundle(dname)["d"]
        if model == "M1x":
            return lambda F: mo.leaf_feats(F, d, mo.forest_intrinsic_norm(F, d))
        if model == "M5x":
            return lambda F: mo.node_feats(F, d, mo.forest_intrinsic_norm(F, d))
        if model == "M4x":
            return lambda F: mo.handcrafted(F, d, False)

    Xall, yall = [], []
    for dn in tr_ds:
        bd = dataset_bundle(dn); f = feat_fn(dn)
        Xall += [f(F) for F in bd["F"]]; yall += [m["test_acc"] for m in bd["meta"]]
    yall = np.array(yall)
    perm = rng.permutation(len(yall)); nva = len(yall) // 5
    va, tr = perm[:nva], perm[nva:]
    bt = dataset_bundle(test_ds); ft = feat_fn(test_ds)
    Xte = [ft(F) for F in bt["F"]]; yte = np.array([m["test_acc"] for m in bt["meta"]])
    extra = {}
    if model in ("M1x", "M5x"):
        if model == "M1x":
            net = mo.M1(J, 1, M, K, None, None, exchangeable=True)
            col = lambda its: mo.collate_leaves(its, exchangeable=True)
        else:
            net = mo.M5(1, K, use_feat=False); col = mo.collate_nodes
        pred_fn, ep = train_torch(net, col, [Xall[i] for i in tr], yall[tr], [Xall[i] for i in va], yall[va], seed)
        extra["epochs"] = ep
    else:
        gbr = GradientBoostingRegressor(n_estimators=200, max_depth=3, learning_rate=0.05, subsample=0.8,
                                        random_state=seed).fit(np.stack(Xall), yall)
        pred_fn = lambda its: gbr.predict(np.stack(its))
    pred = pred_fn(Xte)
    res = metrics(pred, yte, yall)
    res["train_time_s"] = time.time() - t0
    res.update(extra); res.update(n_train=len(tr), n_test=len(yte))
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--task", required=True, choices=["within", "data", "cross"])
    ap.add_argument("--models", default="")
    ap.add_argument("--datasets", default=",".join(data.DATASETS))
    ap.add_argument("--seeds", default="0,1,2,3,4")
    ap.add_argument("--folds", default="0,1,2,3,4")
    ap.add_argument("--tag", default="pilot")
    a = ap.parse_args()
    os.makedirs(os.path.join(HERE, "results"), exist_ok=True)
    out = os.path.join(HERE, "results", f"{a.tag}_{a.task}.jsonl")
    done = set()
    if os.path.exists(out):
        for l in open(out):
            r = json.loads(l); done.add((r["dataset"], r["model"], r["fold"], r["seed"]))
    default = {"within": "M1,M1nl,M5,M2a,M4", "data": "M2b", "cross": "M1x,M5x,M4x"}[a.task]
    models = (a.models or default).split(",")
    seeds = [int(s) for s in a.seeds.split(",")]
    folds = [int(f) for f in a.folds.split(",")]
    for ds in a.datasets.split(","):
        for model in models:
            for fold in (folds if a.task != "cross" else [-1]):
                for seed in seeds:
                    key = (ds, model, fold, seed)
                    if key in done:
                        continue
                    t0 = time.time()
                    r = run_within(ds, model, fold, seed, a.task) if a.task != "cross" else run_cross(ds, model, seed)
                    r.update(task=a.task, dataset=ds, model=model, fold=fold, seed=seed, wall_s=time.time() - t0)
                    with open(out, "a") as f:
                        f.write(json.dumps(r) + "\n")
                    print(f"{a.task} {ds} {model} fold={fold} seed={seed} mae={r['mae']:.4f} "
                          f"(const {r['mae_const']:.4f}) rho={r['spearman']:.3f} "
                          f"inv={r.get('inv_err_rel_mean', float('nan')):.2e} invT={r.get('inv_transfer_rel_mean', float('nan')):.2e} wall={r['wall_s']:.1f}s", flush=True)


if __name__ == "__main__":
    main()
