"""H8: export trained forests through other formats/libraries, parse the exports back into our forest representation,
and measure functional agreement with the original sklearn model (using each library's OWN predictor).

E1 treelite  : official sklearn importer (treelite.sklearn.import_model); predictions via treelite.gtil.
E2 onnx      : official converter skl2onnx (float32 input type, the standard usage); predictions via onnxruntime.
E3 xgboost   : our converter writing an XGBoost JSON model (XGBoost convention: go left iff x < split_condition,
               float32 split conditions; naive copy of float32(θ)); loaded and predicted by xgboost itself.
               Labelled as a simulated conversion (no official sklearn-RF → XGBoost exporter exists).

Usage: python exporters.py --datasets a,b   → writes exports/<ds>.pkl (resumable per dataset).
Parsed exports contain only forest-only information (structure, thresholds, leaf class-probability vectors); training
counts present in some formats (treelite data_count/sum_hess) are ignored.
"""
import argparse, json, os, pickle, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np
import data, forests as fo, zoo

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "exports")


def config_of(m):
    c = {k: m[k] for k in ["kind", "n_estimators", "max_depth", "min_samples_leaf", "max_features", "subsample",
                           "label_noise", "group", "model_seed"]}
    c["max_depth"] = None if c["max_depth"] == -1 else c["max_depth"]
    c["max_features"] = c["max_features"] if c["max_features"] == "sqrt" else float(c["max_features"])
    return c


def _tree_from_children(n_nodes, root, left_of, right_of, feat_of, thr_of, val_of):
    """Renumber nodes in DFS (pre-order) from root into our array format."""
    order, idx = [], {}
    st = [root]
    while st:
        u = st.pop(); idx[u] = len(order); order.append(u)
        if left_of(u) is not None:
            st.append(right_of(u)); st.append(left_of(u))
    L, R, Fe, Th, V = [], [], [], [], []
    for u in order:
        if left_of(u) is None:
            L.append(-1); R.append(-1); Fe.append(-2); Th.append(-2.0); V.append(val_of(u))
        else:
            L.append(idx[left_of(u)]); R.append(idx[right_of(u)]); Fe.append(feat_of(u)); Th.append(thr_of(u))
            V.append(np.array([0.5, 0.5]))
    return dict(left=np.array(L, np.int32), right=np.array(R, np.int32), feat=np.array(Fe, np.int32),
                thr=np.array(Th, np.float64), val=np.vstack(V))


# ------------------------------------------------------------------ E1 treelite

def export_treelite(clf):
    import treelite
    from sklearn.tree import DecisionTreeClassifier
    from sklearn.ensemble import RandomForestClassifier
    if isinstance(clf, DecisionTreeClassifier):  # treelite imports ensembles only: wrap the tree in a 1-tree RF shell
        rf = RandomForestClassifier(n_estimators=1)
        rf.estimators_ = [clf]; rf.classes_ = clf.classes_; rf.n_classes_ = clf.n_classes_
        rf.n_outputs_ = 1; rf.n_features_in_ = clf.n_features_in_; rf.estimator_ = clf
        clf = rf
    tl = treelite.sklearn.import_model(clf)
    js = json.loads(tl.dump_as_json(pretty_print=False))
    F = []
    for t in js["trees"]:
        nodes = {n["node_id"]: n for n in t["nodes"]}
        for n in nodes.values():
            if "comparison_op" in n and n["comparison_op"] != "<=":
                raise ValueError("unexpected op " + n["comparison_op"])
        lv = lambda u: (np.array(nodes[u]["leaf_value"], float) / max(np.sum(nodes[u]["leaf_value"]), 1e-300))
        F.append(_tree_from_children(len(nodes), 0,
                                     lambda u: nodes[u].get("left_child"), lambda u: nodes[u].get("right_child"),
                                     lambda u: nodes[u]["split_feature_id"], lambda u: nodes[u]["threshold"], lv))
    pred = lambda X: treelite.gtil.predict(tl, np.asarray(X, np.float64))[:, 0, 1].astype(np.float64)
    return F, pred, dict(threshold_type=js["threshold_type"], leaf_output_type=js["leaf_output_type"])


# ------------------------------------------------------------------ E2 onnx

def export_onnx(clf, d):
    from skl2onnx import convert_sklearn
    from skl2onnx.common.data_types import FloatTensorType
    import onnxruntime as rt
    onx = convert_sklearn(clf, initial_types=[("X", FloatTensorType([None, d]))],
                          target_opset={"": 17, "ai.onnx.ml": 3}, options={id(clf): {"zipmap": False}})
    node = [n for n in onx.graph.node if n.op_type == "TreeEnsembleClassifier"][0]
    A = {}
    for a in node.attribute:
        A[a.name] = (list(a.ints) or list(a.floats) or [s.decode() for s in a.strings] or a.s.decode())
    trees = sorted(set(A["nodes_treeids"]))
    F = []
    for tid in trees:
        ii = [i for i, t in enumerate(A["nodes_treeids"]) if t == tid]
        info = {A["nodes_nodeids"][i]: i for i in ii}
        w = {}
        for j, t in enumerate(A["class_treeids"]):
            if t == tid:
                w.setdefault(A["class_nodeids"][j], np.zeros(2))[A["class_ids"][j]] += A["class_weights"][j]
        children = {A["nodes_truenodeids"][i] for i in ii if A["nodes_modes"][i] != "LEAF"} | \
                   {A["nodes_falsenodeids"][i] for i in ii if A["nodes_modes"][i] != "LEAF"}
        root = [n for n in info if n not in children][0]
        isleaf = lambda u: A["nodes_modes"][info[u]] == "LEAF"
        for u in info:
            if not isleaf(u) and A["nodes_modes"][info[u]] != "BRANCH_LEQ":
                raise ValueError("unexpected mode " + A["nodes_modes"][info[u]])

        binary_single = set(A["class_ids"]) == {0} and len(A.get("classlabels_int64s", [0, 1])) == 2

        def lv(u):
            v = w.get(u, np.zeros(2))
            if binary_single:  # skl2onnx binary encoding: one weight per leaf (id 0) = p(class 1) / T
                p1 = v[0] * len(trees)
                return np.array([1 - p1, p1])
            return v / v.sum() if v.sum() > 0 else np.array([0.5, 0.5])
        F.append(_tree_from_children(len(info), root,
                                     lambda u: None if isleaf(u) else A["nodes_truenodeids"][info[u]],
                                     lambda u: None if isleaf(u) else A["nodes_falsenodeids"][info[u]],
                                     lambda u: A["nodes_featureids"][info[u]],
                                     lambda u: float(A["nodes_values"][info[u]]), lv))
    sess = rt.InferenceSession(onx.SerializeToString(), providers=["CPUExecutionProvider"])
    outs = [o.name for o in sess.get_outputs()]
    pred = lambda X: sess.run([outs[1]], {"X": np.asarray(X, np.float32)})[0][:, 1].astype(np.float64)
    return F, pred, dict(post_transform=A.get("post_transform"))


# ------------------------------------------------------------------ E3 xgboost-format (our converter)

def export_xgb(Fsk, d):
    import xgboost as xgb
    T = len(Fsk); trees = []
    for k, t0 in enumerate(Fsk):
        # XGBoost's predictor assumes right child id = left child id + 1: renumber BFS with consecutive siblings
        order = [0]; newid = {0: 0}; q = [0]
        while q:
            u = q.pop(0)
            if t0["left"][u] != -1:
                for c in (t0["left"][u], t0["right"][u]):
                    newid[c] = len(order); order.append(c); q.append(c)
        rn = lambda v: -1 if v == -1 else newid[v]
        t = dict(left=np.array([rn(t0["left"][u]) for u in order]), right=np.array([rn(t0["right"][u]) for u in order]),
                 feat=t0["feat"][order], thr=t0["thr"][order], val=t0["val"][order])
        n = len(t["left"]); parents = np.full(n, 2147483647)
        for u in range(n):
            if t["left"][u] != -1:
                parents[t["left"][u]] = u; parents[t["right"][u]] = u
        leaf = t["left"] == -1
        cond = np.where(leaf, t["val"][:, 1] / T, t["thr"]).astype(np.float32)  # naive float32(θ), XGBoost uses x < c
        trees.append({"base_weights": [0.0] * n, "categories": [], "categories_nodes": [], "categories_segments": [],
                      "categories_sizes": [], "default_left": [0] * n, "id": k,
                      "left_children": [int(x) for x in t["left"]], "loss_changes": [0.0] * n,
                      "parents": [int(x) for x in parents], "right_children": [int(x) for x in t["right"]],
                      "split_conditions": [float(x) for x in cond],
                      "split_indices": [int(x) if x >= 0 else 0 for x in t["feat"]], "split_type": [0] * n,
                      "sum_hessian": [1.0] * n,
                      "tree_param": {"num_deleted": "0", "num_feature": str(d), "num_nodes": str(n), "size_leaf_vector": "1"}})
    js = {"learner": {"attributes": {}, "feature_names": [], "feature_types": [],
                      "gradient_booster": {"model": {"cats": {"enc": [], "feature_segments": [], "sorted_idx": []},
                                                     "gbtree_model_param": {"num_parallel_tree": "1", "num_trees": str(T)},
                                                     "iteration_indptr": list(range(T + 1)), "tree_info": [0] * T,
                                                     "trees": trees}, "name": "gbtree"},
                      "learner_model_param": {"base_score": "[0E0]", "boost_from_average": "0", "num_class": "0",
                                              "num_feature": str(d), "num_target": "1"},
                      "objective": {"name": "reg:squarederror", "reg_loss_param": {"scale_pos_weight": "1"}}},
          "version": [3, 2, 0]}
    bst = xgb.Booster(); bst.load_model(bytearray(json.dumps(js).encode()))
    # parse back from the LIBRARY's own serialisation (round trip)
    rj = json.loads(bst.save_raw("json"))
    F = []
    for tj in rj["learner"]["gradient_booster"]["model"]["trees"]:
        lc, rc = tj["left_children"], tj["right_children"]; sc = tj["split_conditions"]; si = tj["split_indices"]
        F.append(_tree_from_children(len(lc), 0, lambda u: None if lc[u] == -1 else lc[u],
                                     lambda u: None if lc[u] == -1 else rc[u], lambda u: si[u],
                                     # JSON prints float32 shortest-repr: re-read as float32 to get the stored value
                                     lambda u: float(np.nextafter(np.float64(np.float32(sc[u])), -np.inf)),  # x < c ⇔ x ≤ prev(c)
                                     lambda u: np.array([1 - T * float(np.float32(sc[u])), T * float(np.float32(sc[u]))])))
    pred = lambda X: bst.predict(xgb.DMatrix(np.asarray(X, np.float64))).astype(np.float64)
    return F, pred, dict(note="our converter; xgboost evaluates on float32-cast inputs")


# ------------------------------------------------------------------ agreement

def threshold_probes(F, Xt, rng, n=400):
    splits = [(t["feat"][u], t["thr"][u]) for t in F for u in np.where(t["left"] != -1)[0]]
    if not splits:
        return Xt[:0]
    P = []
    for _ in range(n):
        f, th = splits[rng.integers(len(splits))]
        x = Xt[rng.integers(len(Xt))].copy()
        x[f] = [th, np.nextafter(th, np.inf), np.nextafter(th, -np.inf), float(np.float32(th))][rng.integers(4)]
        P.append(x)
    return np.array(P)


def agreement(p_ref, p_lib):
    c_ref = p_ref > 0.5; c_lib = p_lib > 0.5
    return dict(frac_class_diff=float(np.mean(c_ref != c_lib)), max_abs_dp=float(np.max(np.abs(p_ref - p_lib))) if len(p_ref) else 0.0)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--datasets", default=",".join(data.REAL)); a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    for ds in a.datasets.split(","):
        path = os.path.join(OUT, f"{ds}.pkl")
        if os.path.exists(path):
            continue
        t0 = time.time()
        meta = fo.load_meta(ds); Xp, yp, Xt, yt = data.split(ds); d = Xp.shape[1]
        rng = np.random.default_rng([data.REAL.index(ds), 88])
        Xe = Xt[:2000]
        res = {"E1_treelite": {}, "E2_onnx": {}, "E3_xgboost": {}}; stats = []
        for m in meta:
            arrs, _, clf = zoo.train_forest(config_of(m), Xp, yp, Xt, yt, return_model=True)
            Fsk = fo.load_forest(ds, m["id"])
            assert all(np.array_equal(arrs[f"t{k}_thr"], Fsk[k]["thr"]) for k in range(len(Fsk))), "refit mismatch"
            p_sk = clf.predict_proba(Xe)[:, 1]
            Pr = threshold_probes(Fsk, Xt, rng)
            p_skP = clf.predict_proba(Pr)[:, 1] if len(Pr) else np.array([])
            for name, fn in (("E1_treelite", lambda: export_treelite(clf)), ("E2_onnx", lambda: export_onnx(clf, d)),
                             ("E3_xgboost", lambda: export_xgb(Fsk, d))):
                Fe, pred, info = fn()
                ag_t = agreement(p_sk, pred(Xe)); ag_p = agreement(p_skP, pred(Pr)) if len(Pr) else dict(frac_class_diff=0.0, max_abs_dp=0.0)
                parse_dev = float(np.max(np.abs(fo.eval_forest(Fe, Xe)[:, 1] - pred(Xe))))
                Xe32 = Xe.astype(np.float32).astype(np.float64)   # libraries that cast inputs to float32 (onnx, xgboost)
                parse_dev32 = float(np.max(np.abs(fo.eval_forest(Fe, Xe32)[:, 1] - pred(Xe32))))
                same_syntax = len(Fe) == len(Fsk) and all(len(a_["left"]) == len(b_["left"]) and np.array_equal(a_["thr"][a_["left"] != -1], b_["thr"][b_["left"] != -1]) for a_, b_ in zip(Fe, Fsk))
                res[name][m["id"]] = Fe
                stats.append(dict(id=m["id"], export=name, test_frac_diff=ag_t["frac_class_diff"], test_max_dp=ag_t["max_abs_dp"],
                                  probe_frac_diff=ag_p["frac_class_diff"], probe_max_dp=ag_p["max_abs_dp"],
                                  parse_vs_lib_max_dp=parse_dev, parse_vs_lib_f32inputs_max_dp=parse_dev32, identical_thresholds_and_sizes=bool(same_syntax), **{k: str(v) for k, v in info.items()}))
        pickle.dump(dict(forests=res, stats=stats), open(path, "wb"))
        print(f"{ds}: exported {len(meta)} forests × 3 in {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
