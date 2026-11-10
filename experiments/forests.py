"""Forest representation: loading, leaf boxes, exact rewrites (for H1 / T2), evaluation.

A tree is a dict of numpy arrays: left, right, feat, thr, val (n_nodes × K). Leaves have left == -1.
"""
import json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ZOO = os.environ.get("FOREST_ZOO", os.path.join(HERE, "zoo"))


def load_meta(ds):
    return [json.loads(l) for l in open(os.path.join(ZOO, ds, "meta.jsonl"))]


def load_forest(ds, fid):
    z = np.load(os.path.join(ZOO, ds, fid + ".npz"))
    T = int(z["n_trees"])
    return [dict(left=z[f"t{k}_left"], right=z[f"t{k}_right"], feat=z[f"t{k}_feat"],
                 thr=z[f"t{k}_thr"], val=z[f"t{k}_val"]) for k in range(T)]


def leaf_boxes(tree, d):
    """Top-down pass. Returns lo, hi (L×d, ±inf allowed), y (L×K). Box = prod (lo_f, hi_f]."""
    lo0 = np.full(d, -np.inf); hi0 = np.full(d, np.inf)
    los, his, ys = [], [], []
    stack = [(0, lo0, hi0)]
    while stack:
        n, lo, hi = stack.pop()
        if tree["left"][n] == -1:
            los.append(lo); his.append(hi); ys.append(tree["val"][n]); continue
        f, th = tree["feat"][n], tree["thr"][n]
        hl = hi.copy(); hl[f] = min(hi[f], th)
        lr = lo.copy(); lr[f] = max(lo[f], th)
        stack.append((tree["left"][n], lo, hl))
        stack.append((tree["right"][n], lr, hi))
    return np.array(los), np.array(his), np.array(ys)


def forest_leaves(forest, d):
    """Concatenate leaves of all trees; weight 1/T per tree (averaging semantics)."""
    L, H, Yv, W = [], [], [], []
    T = len(forest)
    for t in forest:
        lo, hi, y = leaf_boxes(t, d)
        L.append(lo); H.append(hi); Yv.append(y); W.append(np.full(len(y), 1.0 / T))
    return np.concatenate(L), np.concatenate(H), np.concatenate(Yv), np.concatenate(W)


def eval_tree(tree, X):
    n = np.zeros(len(X), dtype=np.int64)
    while True:
        leaf = tree["left"][n] == -1
        if leaf.all():
            return tree["val"][n]
        f = tree["feat"][n]; th = tree["thr"][n]
        go_left = X[np.arange(len(X)), np.where(leaf, 0, f)] <= th
        nxt = np.where(go_left, tree["left"][n], tree["right"][n])
        n = np.where(leaf, n, nxt)


def eval_forest(forest, X):
    return np.mean([eval_tree(t, X) for t in forest], axis=0)


# ---------------------------------------------------------------- exact rewrites (preserve Eval exactly)

def _copy(t):
    return {k: v.copy() for k, v in t.items()}


def _append_node(t, left, right, feat, thr, val):
    for k, v in (("left", left), ("right", right), ("feat", feat), ("thr", thr)):
        t[k] = np.append(t[k], np.array(v, dtype=t[k].dtype))
    t["val"] = np.vstack([t["val"], val[None]])
    return len(t["left"]) - 1


def rw_idempotent_split(t, rng, thr_pool):
    """leaf ℓ  ↦  node(a, ℓ, ℓ) with a random test (a = (f, θ))."""
    t = _copy(t)
    leaves = np.where(t["left"] == -1)[0]
    n = rng.choice(leaves)
    f = rng.integers(len(thr_pool)); th = rng.choice(thr_pool[f])
    v = t["val"][n].copy()
    a = _append_node(t, -1, -1, -2, -2.0, v)
    b = _append_node(t, -1, -1, -2, -2.0, v)
    t["left"][n], t["right"][n], t["feat"][n], t["thr"][n] = a, b, f, th
    return t


def rw_implied_split(t, rng, d, junk_val):
    """At a leaf whose box has finite hi_f, insert node((f, θ'), ℓ, junk) with θ' ≥ hi_f:
    the right child is unreachable (empty box)."""
    t = _copy(t)
    lo, hi, _ = leaf_boxes(t, d)
    # recover leaf node ids in the same DFS order as leaf_boxes
    order = []
    stack = [0]
    while stack:
        n = stack.pop()
        if t["left"][n] == -1:
            order.append(n); continue
        stack.append(t["left"][n]); stack.append(t["right"][n])
    cand = [(i, f) for i in range(len(order)) for f in range(d) if np.isfinite(hi[i, f])]
    if not cand:
        return None
    i, f = cand[rng.integers(len(cand))]
    n = order[i]
    v = t["val"][n].copy()
    a = _append_node(t, -1, -1, -2, -2.0, v)
    b = _append_node(t, -1, -1, -2, -2.0, junk_val)
    t["left"][n], t["right"][n], t["feat"][n], t["thr"][n] = a, b, f, hi[i, f] + abs(rng.normal())
    return t


def join(f, th, A, B):
    """node((f, th), A, B) as a new tree."""
    nA = len(A["left"])
    sh = lambda arr, o: np.where(arr >= 0, arr + o, -1)
    t = dict(left=np.r_[np.int32(1), sh(A["left"], 1), sh(B["left"], 1 + nA)].astype(np.int32),
             right=np.r_[np.int32(1 + nA), sh(A["right"], 1), sh(B["right"], 1 + nA)].astype(np.int32),
             feat=np.r_[np.int32(f), A["feat"], B["feat"]].astype(np.int32),
             thr=np.r_[th, A["thr"], B["thr"]], val=np.vstack([A["val"][:1] * 0 + 0.5, A["val"], B["val"]]))
    return t


def rw_transfer(F, rng, thr_pool):
    """Cross-tree transfer (phase0 P2 type): t_i ↦ node(a, t_i + δ, t_i), t_j ↦ node(a, t_j − δ, t_j).
    Preserves the averaged forest function, but NOT each tree's function."""
    if len(F) < 2:
        return None
    i, j = rng.choice(len(F), 2, replace=False)
    li = F[i]["left"] == -1; lj = F[j]["left"] == -1
    delta = 0.5 * min((1 - F[i]["val"][li, 1]).min(), F[j]["val"][lj, 1].min())
    if delta < 1e-3:
        i, j = j, i
        li, lj = lj, li
        delta = 0.5 * min((1 - F[i]["val"][li, 1]).min(), F[j]["val"][lj, 1].min())
        if delta < 1e-3:
            return None
    f = rng.integers(len(thr_pool)); th = rng.choice(thr_pool[f])
    Ai = _copy(F[i]); Ai["val"] = Ai["val"] + np.array([-delta, delta])
    Aj = _copy(F[j]); Aj["val"] = Aj["val"] + np.array([delta, -delta])
    G = [_copy(t) for t in F]
    G[i] = join(f, th, Ai, _copy(F[i])); G[j] = join(f, th, Aj, _copy(F[j]))
    return G


def rewrite_forest(forest, rng, d, thr_pool, n_steps=3, transfer=True):
    """Random chain of exact rewrites; also reorders trees and may duplicate the whole forest."""
    F = [_copy(t) for t in forest]
    for _ in range(n_steps):
        k = rng.integers(len(F))
        if rng.random() < 0.5:
            F[k] = rw_idempotent_split(F[k], rng, thr_pool)
        else:
            r = rw_implied_split(F[k], rng, d, junk_val=rng.dirichlet([1, 1]))
            if r is not None:
                F[k] = r
    if transfer:
        G = rw_transfer(F, rng, thr_pool)
        if G is not None:
            F = G
    F = [F[i] for i in rng.permutation(len(F))]
    if rng.random() < 0.3:
        F = F + [_copy(t) for t in F]  # duplicate all trees: same averaged function
    return F


# ---------------------------------------------------------------- hard negatives (change Eval)

def neg_leaf_value(forest, rng):
    F = [_copy(t) for t in forest]
    k = rng.integers(len(F)); t = F[k]
    n = rng.choice(np.where(t["left"] == -1)[0])
    p = np.clip(t["val"][n][1] + rng.choice([-0.3, 0.3]), 0, 1)
    if abs(p - t["val"][n][1]) < 1e-9:
        p = 1 - t["val"][n][1]
    t["val"][n] = np.array([1 - p, p])
    return F


def neg_threshold_move(forest, rng, scale):
    F = [_copy(t) for t in forest]
    cands = [(k, n) for k, t in enumerate(F) for n in np.where(t["left"] != -1)[0]]
    if not cands:
        return None
    k, n = cands[rng.integers(len(cands))]
    f = F[k]["feat"][n]
    F[k]["thr"][n] += rng.choice([-1, 1]) * scale[f] * (0.25 + rng.random())
    return F


def threshold_pool(forests, d):
    """Per-feature list of thresholds seen in a set of forests (data-free)."""
    pool = [[] for _ in range(d)]
    for F in forests:
        for t in F:
            m = t["left"] != -1
            for f, th in zip(t["feat"][m], t["thr"][m]):
                pool[f].append(th)
    return [np.array(p) if len(p) else np.array([0.0]) for p in pool]


# ---------------------------------------------------------------- S2: compression (merge identical sibling leaves)

def compress_tree(t):
    """Repeatedly apply node(a, ℓ, ℓ) → ℓ for sibling leaves with identical values. Exact."""
    L, R, Fe, Th, V = [], [], [], [], []

    def new(left, right, f, th, v):
        L.append(left); R.append(right); Fe.append(f); Th.append(th); V.append(v)
        return len(L) - 1

    def rec(n):
        if t["left"][n] == -1:
            return ("leaf", t["val"][n])
        a = rec(t["left"][n]); b = rec(t["right"][n])
        if a[0] == "leaf" and b[0] == "leaf" and np.array_equal(a[1], b[1]):
            return a
        return ("node", n, a, b)

    def build(x):
        if x[0] == "leaf":
            return new(-1, -1, -2, -2.0, x[1])
        i = new(-1, -1, int(t["feat"][x[1]]), float(t["thr"][x[1]]), t["val"][x[1]])
        L[i] = build(x[2]); R[i] = build(x[3])
        return i

    build(rec(0))
    return dict(left=np.array(L, np.int32), right=np.array(R, np.int32), feat=np.array(Fe, np.int32),
                thr=np.array(Th, np.float64), val=np.vstack(V))


def compress_forest(F):
    return [compress_tree(t) for t in F]
