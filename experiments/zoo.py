"""Model-zoo generator (resumable). One .npz per forest + meta.jsonl per dataset.

Usage: python zoo.py --per-dataset 167 [--datasets a,b,c]
Forest-only information stored: per tree node arrays (left, right, feature, threshold) and leaf class-probability
vectors. n_node_samples is NOT stored (it is training information, excluded from forest-only tracks).
"""
import argparse, json, os, time
import numpy as np
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import RandomForestClassifier, ExtraTreesClassifier
import data

HERE = os.path.dirname(os.path.abspath(__file__))
ZOO = os.environ.get("FOREST_ZOO", os.path.join(HERE, "zoo"))

GRID = dict(
    kind=["dt", "rf", "et"],
    n_estimators=[3, 10, 30],
    max_depth=[1, 2, 3, 4, 6, 8, None],
    min_samples_leaf=[1, 5, 20],
    max_features=["sqrt", 0.5, 1.0],
    subsample=[50, 100, 200, 10**9],  # pilot grid; scaled run overrides via --subsample
    label_noise=[0.0, 0.1, 0.3],
)
N_GROUPS = 5  # training-subsample seed groups (used for leakage-free splits)


def sample_config(rng, i, synth=False):
    c = {k: v[rng.integers(len(v))] for k, v in GRID.items()}
    if synth:
        c["kind"] = "dt"
    if c["kind"] == "dt":
        c["n_estimators"] = 1
    c["group"] = int(i % N_GROUPS)
    c["model_seed"] = int(rng.integers(2**31 - 1))
    return c


def train_forest(c, Xp, yp, Xt, yt, return_model=False):
    rng = np.random.default_rng(1000 * c["group"] + 7)  # subsample shared within group, not across
    n = min(c["subsample"], len(yp))
    idx = rng.choice(len(yp), size=n, replace=False)
    Xs, ys = Xp[idx], yp[idx].copy()
    nrng = np.random.default_rng(c["model_seed"])
    flip = nrng.random(n) < c["label_noise"]
    ys[flip] = 1 - ys[flip]
    if len(np.unique(ys)) < 2:
        ys[0] = 1 - ys[0]
    kw = dict(max_depth=c["max_depth"], min_samples_leaf=c["min_samples_leaf"], random_state=c["model_seed"],
              ccp_alpha=c.get("ccp_alpha", 0.0))  # ccp_alpha only used by the H9 pruning pipeline
    if c["kind"] == "dt":
        m = DecisionTreeClassifier(max_features=c["max_features"], **kw)
    elif c["kind"] == "rf":
        m = RandomForestClassifier(n_estimators=c["n_estimators"], max_features=c["max_features"], n_jobs=1, **kw)
    else:
        m = ExtraTreesClassifier(n_estimators=c["n_estimators"], max_features=c["max_features"], n_jobs=1, **kw)
    m.fit(Xs, ys)
    trees = [m] if c["kind"] == "dt" else list(m.estimators_)
    out = {}
    for k, t in enumerate(trees):
        tr = t.tree_
        val = tr.value[:, 0, :].astype(np.float64)
        val = val / np.clip(val.sum(1, keepdims=True), 1e-12, None)
        if val.shape[1] == 1:  # single class seen (should not happen)
            val = np.concatenate([val, 1 - val], 1)
        # map to global class order [0, 1]
        cls = list(t.classes_) if hasattr(t, "classes_") else [0, 1]
        full = np.zeros((val.shape[0], 2))
        for j, cl in enumerate(cls):
            full[:, int(cl)] = val[:, j]
        out[f"t{k}_left"] = tr.children_left.astype(np.int32)
        out[f"t{k}_right"] = tr.children_right.astype(np.int32)
        out[f"t{k}_feat"] = tr.feature.astype(np.int32)
        out[f"t{k}_thr"] = tr.threshold.astype(np.float64)
        out[f"t{k}_val"] = full
    out["n_trees"] = np.array(len(trees))
    meta = dict(c)
    meta["train_acc"] = float((m.predict(Xs) == ys).mean())
    meta["test_acc"] = float((m.predict(Xt) == yt).mean())
    if c.get("synth"):
        import forests as fo
        lo, hi, yv = fo.leaf_boxes(dict(left=trees[0].tree_.children_left, right=trees[0].tree_.children_right,
                                        feat=trees[0].tree_.feature, thr=trees[0].tree_.threshold,
                                        val=out["t0_val"]), Xt.shape[1])
        pb = data.oracle_box_prob(c["synth"], lo, hi)
        pred = np.argmax(yv, 1)
        meta["test_acc_mc"] = meta["test_acc"]
        meta["test_acc"] = float(pb[np.arange(len(pred)), pred].sum())  # exact (phase2 Prop A)
    meta["n_test"] = int(len(yt))
    meta["n_trees"] = len(trees)
    meta["n_leaves_mean"] = float(np.mean([t.tree_.n_leaves for t in trees]))
    meta["depth_mean"] = float(np.mean([t.tree_.max_depth for t in trees]))
    if return_model:
        return out, meta, m
    return out, meta


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--per-dataset", type=int, default=167)
    ap.add_argument("--datasets", default=",".join(data.DATASETS))
    ap.add_argument("--seed", type=int, default=12345)
    ap.add_argument("--subsample", default="")
    a = ap.parse_args()
    if a.subsample:
        GRID["subsample"] = [int(x) for x in a.subsample.split(",")]
    for ds in a.datasets.split(","):
        d = os.path.join(ZOO, ds)
        os.makedirs(d, exist_ok=True)
        Xp, yp, Xt, yt = data.split(ds)
        allds = data.REAL + data.SYNTH
        rng = np.random.default_rng([a.seed, allds.index(ds)])
        configs = [sample_config(rng, i, ds in data.SYNTH) for i in range(a.per_dataset)]
        for c in configs:
            if ds in data.SYNTH:
                c["synth"] = ds
        metaf = os.path.join(d, "meta.jsonl")
        done = set()
        if os.path.exists(metaf):
            done = {json.loads(l)["id"] for l in open(metaf)}
        t0 = time.time(); n_new = 0
        for i, c in enumerate(configs):
            fid = f"{ds}_{i:04d}"
            if fid in done:
                continue
            arrs, meta = train_forest(c, Xp, yp, Xt, yt)
            np.savez_compressed(os.path.join(d, fid + ".npz"), **arrs)
            meta["id"] = fid; meta["dataset"] = ds
            meta["max_depth"] = -1 if meta["max_depth"] is None else meta["max_depth"]
            meta["max_features"] = str(meta["max_features"])
            meta["subsample"] = int(min(meta["subsample"], len(yp)))
            with open(metaf, "a") as f:
                f.write(json.dumps(meta) + "\n")
            n_new += 1
        print(f"{ds}: {n_new} new forests in {time.time() - t0:.1f}s (pool {len(yp)}, test {len(yt)}, d {Xp.shape[1]})")


if __name__ == "__main__":
    main()
