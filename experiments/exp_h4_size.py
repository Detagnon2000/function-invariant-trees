"""EXPLORATORY (post-hoc, not pre-registered): H4′ learning curve. Does M1h (hard-vote leaf map) approach the oracle
ceiling (R² = 1) on syn_gmm5 when given more training trees than the 120 available in the pre-registered setup?"""
import os, json, numpy as np, torch
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import data, zoo, forests as fo, models as mo, run_scaled as rs
torch.set_num_threads(2)
ds = "syn_gmm5"; Xp, yp, Xt, yt = data.split(ds); d = 5
rng = np.random.default_rng(2026)
F, y = [], []
for i in range(2400):
    c = zoo.sample_config(rng, i, synth=True); c["synth"] = ds
    arrs, meta = zoo.train_forest(c, Xp, yp, Xt, yt)
    F.append([dict(left=arrs["t0_left"], right=arrs["t0_right"], feat=arrs["t0_feat"], thr=arrs["t0_thr"], val=arrs["t0_val"])])
    y.append(meta["test_acc"])
y = np.array(y); X = [mo.leaf_feats(f, d, hard=True) for f in F]
te, va = np.arange(0, 300), np.arange(300, 500); pool = np.arange(500, 2400)
out = []
for n in (120, 500, 1900):
    for seed in range(3):
        tr = pool[:n]
        thr = fo.threshold_pool([F[i] for i in tr], d); q = (np.arange(4) + .5) / 4
        loc = np.stack([np.quantile(p, q) for p in thr]); iqr = np.array([max(np.subtract(*np.percentile(p, [75, 25])), 1e-3) for p in thr])
        torch.manual_seed(seed)
        net = mo.M1(16, d, 4, 2, loc, iqr / 4)
        pred, ep, _ = rs.train_torch(net, mo.collate_leaves, [X[i] for i in tr], y[tr], [X[i] for i in va], y[va], seed, rs.PAIR_BUDGET, epochs=300, patience=30)
        p = pred([X[i] for i in te]); r2 = 1 - np.sum((p - y[te]) ** 2) / np.sum((y[te] - y[te].mean()) ** 2)
        out.append(dict(n_train=n, seed=seed, r2=float(r2), epochs=ep)); print(out[-1], flush=True)
json.dump(out, open(os.path.join(rs.HERE, "results", "exp_h4_size.json"), "w"), indent=1)
