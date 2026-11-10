"""H9 restructuring pipelines (preregistration/phase3c_prereg.md §B). Writes restructure/<ds>.pkl (resumable per dataset).
R1 cost-complexity pruning (ccp_alpha=0.005, same config/seed); R2 sibling-leaf merging (|Δp1| ≤ 0.1, count-weighted);
R3 born-again single regression tree distilled on pool rows + per-feature-resampled rows."""
import argparse, os, pickle, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np
from sklearn.tree import DecisionTreeRegressor
import data, forests as fo, zoo
from exporters import config_of

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "restructure")
CCP_ALPHA, MERGE_EPS = 0.005, 0.1


def arrays_of(model_trees, regressor=False):
    F = []
    for t in model_trees:
        tr = t.tree_
        if regressor:
            v = tr.value[:, 0, 0].astype(np.float64); val = np.stack([1 - v, v], 1)
        else:
            val = tr.value[:, 0, :].astype(np.float64); val = val / np.clip(val.sum(1, keepdims=True), 1e-12, None)
            full = np.zeros((val.shape[0], 2))
            for j, cl in enumerate(t.classes_):
                full[:, int(cl)] = val[:, j]
            val = full
        F.append(dict(left=tr.children_left.astype(np.int32), right=tr.children_right.astype(np.int32),
                      feat=tr.feature.astype(np.int32), thr=tr.threshold.astype(np.float64), val=val))
    return F


def merge_tree(t, w):
    """R2: bottom-up merge of sibling leaves with |Δp1| ≤ MERGE_EPS (weighted by training counts w)."""
    L, R, Fe, Th, V = [], [], [], [], []

    def rec(n):
        if t["left"][n] == -1:
            return ("leaf", t["val"][n], w[n])
        a = rec(t["left"][n]); b = rec(t["right"][n])
        if a[0] == "leaf" and b[0] == "leaf" and abs(a[1][1] - b[1][1]) <= MERGE_EPS:
            ww = a[2] + b[2]; return ("leaf", (a[1] * a[2] + b[1] * b[2]) / ww, ww)
        return ("node", n, a, b)

    def build(x):
        i = len(L); L.append(-1); R.append(-1)
        if x[0] == "leaf":
            Fe.append(-2); Th.append(-2.0); V.append(x[1]); return i
        Fe.append(int(t["feat"][x[1]])); Th.append(float(t["thr"][x[1]])); V.append(np.array([0.5, 0.5]))
        L[i] = build(x[2]); R[i] = build(x[3]); return i
    build(rec(0))
    return dict(left=np.array(L, np.int32), right=np.array(R, np.int32), feat=np.array(Fe, np.int32),
                thr=np.array(Th, np.float64), val=np.vstack(V))


def acc_of(F, X32, y):
    return float(((fo.eval_forest(F, X32)[:, 1] > 0.5).astype(int) == y).mean())


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--datasets", default=",".join(data.REAL)); a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    for ds in a.datasets.split(","):
        path = os.path.join(OUT, f"{ds}.pkl")
        if os.path.exists(path):
            continue
        t0 = time.time()
        meta = fo.load_meta(ds); Xp, yp, Xt, yt = data.split(ds); d = Xp.shape[1]
        Xt32 = Xt.astype(np.float32).astype(np.float64)
        rng = np.random.default_rng(0)
        base = Xp[rng.permutation(len(Xp))[:2000]]
        smear = np.stack([rng.choice(Xp[:, f], 2000) for f in range(d)], 1)
        Xs = np.vstack([base, smear])
        res = {k: {} for k in ("R1_prune", "R2_merge", "R3_bornagain")}; tgt = {k: {} for k in res}; stats = []; orig_acc_check = []
        for m in meta:
            c = config_of(m)
            arrs, _, clf = zoo.train_forest(c, Xp, yp, Xt, yt, return_model=True)
            Fsk = fo.load_forest(ds, m["id"])
            assert all(np.array_equal(arrs[f"t{k}_thr"], Fsk[k]["thr"]) for k in range(len(Fsk))), "refit mismatch"
            trees = [clf] if m["kind"] == "dt" else list(clf.estimators_)
            orig_acc_check.append(abs(acc_of(Fsk, Xt32, yt) - m["test_acc"]))
            # R1
            c1 = dict(c); c1["ccp_alpha"] = CCP_ALPHA
            _, _, clf1 = zoo.train_forest(c1, Xp, yp, Xt, yt, return_model=True)
            G1 = arrays_of([clf1] if m["kind"] == "dt" else list(clf1.estimators_))
            # R2 (training counts used by the pipeline only)
            G2 = [merge_tree(t, est.tree_.weighted_n_node_samples) for t, est in zip(Fsk, trees)]
            # R3
            p_forest = clf.predict_proba(Xs)[:, 1]
            reg = DecisionTreeRegressor(min_samples_leaf=5, random_state=0).fit(Xs, p_forest)
            G3 = arrays_of([reg], regressor=True)
            p0 = fo.eval_forest(Fsk, Xt32)[:, 1]
            for name, G in (("R1_prune", G1), ("R2_merge", G2), ("R3_bornagain", G3)):
                p = fo.eval_forest(G, Xt32)[:, 1]; acc = acc_of(G, Xt32, yt)
                res[name][m["id"]] = G; tgt[name][m["id"]] = acc
                stats.append(dict(id=m["id"], pipeline=name, frac_class_changed=float(np.mean((p > 0.5) != (p0 > 0.5))),
                                  mean_abs_dp=float(np.mean(np.abs(p - p0))), max_abs_dp=float(np.max(np.abs(p - p0))),
                                  acc_orig=m["test_acc"], acc_new=acc, nodes_orig=int(sum(len(t["left"]) for t in Fsk)),
                                  nodes_new=int(sum(len(t["left"]) for t in G)), trees_orig=len(Fsk), trees_new=len(G)))
        pickle.dump(dict(forests=res, targets=tgt, stats=stats, orig_acc_maxdiff=float(max(orig_acc_check))), open(path + ".tmp", "wb"))
        os.replace(path + ".tmp", path)
        print(f"{ds}: restructured {len(meta)} forests × 3 in {time.time() - t0:.0f}s; original-accuracy reproduction max diff {max(orig_acc_check):.4f}", flush=True)


if __name__ == "__main__":
    main()
