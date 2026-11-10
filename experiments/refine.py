"""Exact common refinement of several trees' leaf partitions (joint traversal), restricted to non-empty cells.
cells(trees, d, cap) -> (lo, hi, idx) with idx[c, k] = leaf node of tree k containing cell c; or None if > cap cells.
Cells are boxes (lo, hi] per feature; only cells that are non-empty as subsets of R^d are produced."""
import numpy as np


def cells(trees, d, cap=2_000_000):
    T = len(trees)
    out_lo, out_hi, out_idx = [], [], []
    stack = [(np.full(d, -np.inf), np.full(d, np.inf), np.zeros(T, dtype=np.int64))]
    n = 0
    while stack:
        lo, hi, ptr = stack.pop()
        split = None
        for k in range(T):  # advance every pointer whose test is decided by the box
            t = trees[k]; u = ptr[k]
            while t["left"][u] != -1:
                f = t["feat"][u]; th = t["thr"][u]
                if hi[f] <= th:      # whole box in x_f <= th
                    u = t["left"][u]
                elif lo[f] >= th:    # whole box in x_f > th  (box is (lo, hi])
                    u = t["right"][u]
                else:
                    if split is None:
                        split = (f, th)
                    break
            ptr[k] = u
        if split is None:
            out_lo.append(lo); out_hi.append(hi); out_idx.append(ptr); n += 1
            if n > cap:
                return None
            continue
        f, th = split
        h1 = hi.copy(); h1[f] = th
        l2 = lo.copy(); l2[f] = th
        stack.append((lo, h1, ptr.copy()))
        stack.append((l2, hi, ptr.copy()))
    return np.array(out_lo), np.array(out_hi), np.array(out_idx)
