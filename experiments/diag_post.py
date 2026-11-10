"""Post-hoc diagnostics (EXPLORATORY; do not change any pre-registered verdict).

D1  H1 failure: is M1-GB's invariance error caused by float32 noise in z crossing GB split thresholds?
    Re-run M1 on the (dataset, fold, seed) with the largest M1-GB error; fit GB on float32 z and on float64 z of the
    same trained network; compare invariance errors.
D2  H4 failure: representability ceiling of M1's leaf map. With the TRUE measures P(X∈·, Y=k) (oracle), compare
    exact single-tree accuracy with (a) the argmax/one-hot leaf map (Prop A: exact) and (b) M1's leaf map, linear in
    the leaf class-probability vector, plus the best linear readout over z_k = Σ_ℓ P(box_ℓ, Y=k)·y_ℓk.
"""
import json, os, sys
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np, torch
from sklearn.linear_model import LinearRegression
import data, forests as fo, models as mo
import run_scaled as rs

out = {}
# ---------------- D2 (cheap)
for ds in data.SYNTH:
    meta = fo.load_meta(ds); d = 5 if ds == "syn_gmm5" else 2
    exact, lin = [], []
    for m in meta:
        t = fo.load_forest(ds, m["id"])[0]
        lo, hi, y = fo.leaf_boxes(t, d)
        pb = data.oracle_box_prob(ds, lo, hi)                      # L × 2
        exact.append(pb[np.arange(len(y)), np.argmax(y, 1)].sum())
        lin.append([(pb[:, 0] * y[:, 0]).sum(), (pb[:, 1] * y[:, 1]).sum()])
    exact = np.array(exact); lin = np.array(lin)
    r2_sum = 1 - np.sum((lin.sum(1) - exact) ** 2) / np.sum((exact - exact.mean()) ** 2)
    lr = LinearRegression().fit(lin, exact); r2_lin = lr.score(lin, exact)
    frac_impure = np.mean([((fo.load_forest(ds, m["id"])[0]["val"].max(1) < 1 - 1e-9)
                            & (fo.load_forest(ds, m["id"])[0]["left"] == -1)).sum()
                           / (fo.load_forest(ds, m["id"])[0]["left"] == -1).sum() for m in meta])
    out[f"D2_{ds}"] = dict(meta_exact_sd=float(exact.std()), r2_prob_leafmap_true_measures=float(r2_sum),
                           r2_best_linear_readout_true_measures=float(r2_lin), mean_frac_impure_leaves=float(frac_impure))
    print(ds, out[f"D2_{ds}"], flush=True)

# ---------------- D1
rows = [json.loads(l) for l in open(os.path.join(rs.HERE, "results", "scaled_within.jsonl"))]
gb = [r for r in rows if r["model"] == "M1-GB"]
worst = max(gb, key=lambda r: max(r["inv_err_rel_max"], r["inv_transfer_rel_max"]))
ds, k, seed = worst["dataset"], worst["fold"], worst["seed"]
print("D1 worst M1-GB run:", ds, k, seed, worst["inv_err_rel_max"], worst["inv_transfer_rel_max"], flush=True)
bd = rs.Bundle(ds); f = bd.fold(k); d = bd.d
tr, va, te = f["tr"], f["va"], f["te"]; ytr = bd.y[tr]; sd_y = float(np.std(ytr))
torch.manual_seed(seed)
net = mo.M1(rs.J, d, rs.M, rs.K, f["loc"], f["iqr"] / rs.M)
Xtr = [bd.leaf(i) for i in tr]; Xva = [bd.leaf(i) for i in va]
rs.train_torch(net, mo.collate_leaves, Xtr, ytr, Xva, bd.y[va], seed, rs.PAIR_BUDGET)
net.eval()


def zf(items, dt):
    with torch.no_grad():
        return np.concatenate([net.embed(mo.collate_leaves([items[i] for i in bi], dtype=dt)).numpy()
                               for bi in rs.batches(range(len(items)), items, rs.PAIR_BUDGET)])


lf = lambda F: mo.leaf_feats(F, d)
res = {}
for name, dt in (("float32", torch.float32), ("float64", torch.float64)):
    if dt == torch.float64:
        torch.set_default_dtype(torch.float64); net.double()
    g = rs.fit_gb(list(zf(Xtr, dt)), ytr, seed)
    pred = lambda items: g.predict(zf(items, dt))
    base = pred([lf(bd.F[i]) for i in te]); p1 = pred([lf(G) for G in f["P1"]])
    pt = pred([lf(G) for _, G in f["PT"]]); bt = base[[j for j, _ in f["PT"]]]
    zb = zf([lf(bd.F[i]) for i in te], dt); z1 = zf([lf(G) for G in f["P1"]], dt)
    res[name] = dict(inv_err_rel_max=float(np.abs(p1 - base).max() / sd_y),
                     inv_transfer_rel_max=float(np.abs(pt - bt).max() / sd_y),
                     max_abs_dz=float(np.abs(z1 - zb).max()), n_changed_preds=int((np.abs(p1 - base) > 0).sum()))
    print("D1", name, res[name], flush=True)
torch.set_default_dtype(torch.float32)
out["D1"] = dict(run=dict(dataset=ds, fold=k, seed=seed, logged_inv=worst["inv_err_rel_max"],
                          logged_invT=worst["inv_transfer_rel_max"]), **res)
json.dump(out, open(os.path.join(rs.HERE, "results", "diag_post.json"), "w"), indent=1)
