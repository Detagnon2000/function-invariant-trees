"""Models for Phase 3. See docs/notes/architecture.md (M1) and preregistration/phase3_plan.md.

Featurisation is done once per forest in numpy (parameter-free); torch modules consume batches.
"""
import numpy as np
import torch
import torch.nn as nn
import forests as fo


# ============================================================ featurisation (numpy, parameter-free)

def leaf_feats(F, d, thr_norm=None, hard=False):
    """Leaves of a forest as sparse constrained pairs. thr_norm: optional (center, scale) arrays of length d
    applied to box bounds (used by cross-dataset variants). Returns dict."""
    lo, hi, y, w = fo.forest_leaves(F, d)
    if hard:  # M1h: hard-vote leaf map onehot(argmax y)
        tie = y[:, 0] == y[:, 1]          # tie rule (2026-10-13): an EXACT 0.5/0.5 tie counts half a vote per class
        y = np.eye(y.shape[1])[np.argmax(y, 1)]
        y[tie] = 0.5
    tree_id = np.concatenate([np.full(len(fo.leaf_boxes(t, d)[2]), k) for k, t in enumerate(F)])
    if thr_norm is not None:
        c, s = thr_norm
        lo = (lo - c) / s; hi = (hi - c) / s
    empty = (hi <= lo).any(1)
    li, fi = np.where(np.isfinite(lo) | np.isfinite(hi))
    return dict(y=y.astype(np.float64), w=w.astype(np.float64), empty=empty, tree=tree_id,
                n_trees=len(F), pl=li, pf=fi, plo=lo[li, fi].astype(np.float64), phi=hi[li, fi].astype(np.float64))


def forest_intrinsic_norm(F, d):
    """Per-feature (median, IQR) of the forest's own thresholds (data-free; approximate invariance only)."""
    pool = fo.threshold_pool([F], d)
    c = np.array([np.median(p) for p in pool])
    s = np.array([np.subtract(*np.percentile(p, [75, 25])) if len(p) > 1 else 1.0 for p in pool])
    s = np.where(s > 1e-8, s, np.maximum(np.abs(c), 1.0))
    return c, s


def collate_leaves(items, exchangeable=False, dtype=torch.float32):
    """Batch of leaf_feats dicts → torch tensors with forest / tree / leaf indexing."""
    y, w, empty, fidx, tglob, pl, pf, plo, phi = [], [], [], [], [], [], [], [], []
    off = 0; toff = 0; tree_forest = []
    for b, it in enumerate(items):
        n = len(it["y"])
        y.append(it["y"]); w.append(it["w"]); empty.append(it["empty"])
        fidx.append(np.full(n, b)); tglob.append(it["tree"] + toff)
        tree_forest.append(np.full(it["n_trees"], b))
        pl.append(it["pl"] + off); pf.append(np.zeros_like(it["pf"]) if exchangeable else it["pf"])
        plo.append(it["plo"]); phi.append(it["phi"])
        off += n; toff += it["n_trees"]
    cat = lambda xs, dt: torch.as_tensor(np.concatenate(xs), dtype=dt)
    return dict(y=cat(y, dtype), w=cat(w, dtype), empty=cat(empty, torch.bool),
                forest=cat(fidx, torch.long), tree=cat(tglob, torch.long), tree_forest=cat(tree_forest, torch.long),
                pl=cat(pl, torch.long), pf=cat(pf, torch.long), plo=cat(plo, dtype),
                phi=cat(phi, dtype), B=len(items), n_leaves=off, n_trees=toff)


# ============================================================ M1: region-conditioned fold with learned measures

class Measures(nn.Module):
    """J product measures; per feature a mixture of M logistic CDFs. Box mass finitely additive by construction:
    mass = Π_f max(F(hi)-F(lo), 0); unconstrained features contribute exactly 1; empty boxes exactly 0."""

    def __init__(self, J, d, M, init_loc, init_scale):
        super().__init__()
        self.alpha = nn.Parameter(torch.zeros(J, d, M))
        loc = torch.as_tensor(init_loc, dtype=torch.float32)  # d × M
        self.loc = nn.Parameter(loc[None].repeat(J, 1, 1) + 0.1 * torch.randn(J, d, M) * torch.as_tensor(init_scale, dtype=torch.float32)[None, :, None])
        sc = torch.as_tensor(init_scale, dtype=torch.float32)[None, :, None].repeat(J, 1, M)
        self.beta = nn.Parameter(torch.log(torch.expm1(sc.clamp_min(1e-3))))

    def cdf(self, x, f):  # x: P, f: P  → P × J
        pi = torch.softmax(self.alpha[:, f, :], -1)          # J × P × M
        s = nn.functional.softplus(self.beta[:, f, :]) + 1e-3
        fin = torch.isfinite(x)
        xs = torch.where(fin, x, torch.zeros_like(x))          # safe value: avoids inf·0 = NaN in backward
        z = (xs[None, :, None] - self.loc[:, f, :]) / s
        c = (pi * torch.sigmoid(z)).sum(-1).T                  # P × J
        exact = (x > 0).float()[:, None].expand_as(c)          # F(+inf) = 1, F(-inf) = 0 exactly
        return torch.where(fin[:, None], c, exact)

    def leaf_mass(self, b):
        m = (self.cdf(b["phi"], b["pf"]) - self.cdf(b["plo"], b["pf"])).clamp_min(0)   # P × J
        logm = torch.log(m.clamp_min(1e-30))
        J = logm.shape[1]
        acc = torch.zeros(b["n_leaves"], J).index_add_(0, b["pl"], logm)
        mass = torch.exp(acc)
        return mass * (~b["empty"]).float()[:, None]           # n_leaves × J


def mlp(i, h, o):
    return nn.Sequential(nn.Linear(i, h), nn.GELU(), nn.Linear(h, h), nn.GELU(), nn.Linear(h, o))


class M1(nn.Module):
    """z_{jk}(F) = Σ_leaves w_ℓ μ_j(box_ℓ) y_{ℓk} = ∫ Eval(F)_k dμ_j ; readout MLP. Exactly ~_F-invariant."""

    def __init__(self, J, d, M, K, init_loc, init_scale, exchangeable=False):
        super().__init__()
        dd = 1 if exchangeable else d
        if exchangeable:
            init_loc = np.linspace(-2, 2, M)[None]; init_scale = np.ones(1)
        self.meas = Measures(J, dd, M, init_loc, init_scale)
        self.norm = nn.LayerNorm(J * K)
        self.head = mlp(J * K, 64, 1)
        self.J, self.K = J, K

    def embed(self, b):
        mass = self.meas.leaf_mass(b)                                 # L × J
        contrib = (b["w"][:, None, None] * mass[:, :, None] * b["y"][:, None, :])  # L × J × K
        z = torch.zeros(b["B"], self.J, self.K).index_add_(0, b["forest"], contrib)
        return z.reshape(b["B"], -1)

    def forward(self, b):
        return self.head(self.norm(self.embed(b))).squeeze(-1)


class M1nl(nn.Module):
    """Ablation: nonlinear leaf map g(y), per-tree integral, DeepSets over trees. Tree-invariant only."""

    def __init__(self, J, d, M, K, init_loc, init_scale, H=8):
        super().__init__()
        self.meas = Measures(J, d, M, init_loc, init_scale)
        self.g = mlp(K, 16, H)
        self.psi = mlp(J * H, 64, 64)
        self.head = mlp(64, 64, 1)
        self.norm = nn.LayerNorm(J * H)
        self.J, self.H = J, H

    def forward(self, b):
        mass = self.meas.leaf_mass(b)
        contrib = mass[:, :, None] * self.g(b["y"])[:, None, :]
        e = torch.zeros(b["n_trees"], self.J, self.H).index_add_(0, b["tree"], contrib).reshape(b["n_trees"], -1)
        h = self.psi(self.norm(e))
        cnt = torch.zeros(b["B"]).index_add_(0, b["tree_forest"], torch.ones(b["n_trees"]))
        f = torch.zeros(b["B"], h.shape[1]).index_add_(0, b["tree_forest"], h) / cnt[:, None]
        return self.head(f).squeeze(-1)


# ============================================================ M5: unconstrained recursive (Tree-RNN) baseline

def node_feats(F, d, thr_norm):
    """Per-node arrays for a forest; heights for bottom-up batching."""
    c, s = thr_norm
    out = dict(left=[], right=[], feat=[], thr=[], y=[], height=[], root=[], tree_forest=None)
    off = 0
    for t in F:
        n = len(t["left"])
        h = np.zeros(n, dtype=np.int64)
        order = []; st = [0]
        while st:
            u = st.pop(); order.append(u)
            if t["left"][u] != -1:
                st += [t["left"][u], t["right"][u]]
        for u in reversed(order):
            if t["left"][u] != -1:
                h[u] = 1 + max(h[t["left"][u]], h[t["right"][u]])
        leaf = t["left"] == -1
        f = np.where(leaf, 0, t["feat"])
        out["left"].append(np.where(leaf, -1, t["left"] + off)); out["right"].append(np.where(leaf, -1, t["right"] + off))
        out["feat"].append(f); out["thr"].append(np.where(leaf, 0.0, (t["thr"] - c[f]) / s[f]))
        out["y"].append(t["val"]); out["height"].append(h); out["root"].append(off)
        off += n
    r = {k: np.concatenate(v) if k != "root" else np.array(v) for k, v in out.items() if v is not None}
    r["n"] = off; r["n_trees"] = len(F)
    return r


def collate_nodes(items):
    keys = ["left", "right", "feat", "thr", "y", "height"]
    acc = {k: [] for k in keys}; roots = []; tf = []; off = 0
    for b, it in enumerate(items):
        for k in keys:
            v = it[k]
            if k in ("left", "right"):
                v = np.where(v >= 0, v + off, -1)
            acc[k].append(v)
        roots.append(it["root"] + off); tf.append(np.full(it["n_trees"], b)); off += it["n"]
    t = {k: torch.as_tensor(np.concatenate(v)) for k, v in acc.items()}
    t["thr"] = t["thr"].float(); t["y"] = t["y"].float()
    t["root"] = torch.as_tensor(np.concatenate(roots)); t["tree_forest"] = torch.as_tensor(np.concatenate(tf))
    t["B"] = len(items); t["n"] = off
    return t


class M5(nn.Module):
    def __init__(self, d, K, H=32, use_feat=True):
        super().__init__()
        self.use_feat = use_feat
        self.emb = nn.Embedding(max(d, 1), 8)
        self.leaf = mlp(K, H, H)
        self.node = mlp(2 * H + 8 + 1, H, H)
        self.head = mlp(H, 64, 1)
        self.H = H

    def forward(self, b):
        h = torch.zeros(b["n"], self.H)
        lv = b["height"] == 0
        h = h.index_copy(0, torch.where(lv)[0], self.leaf(b["y"][lv]))
        for lev in range(1, int(b["height"].max()) + 1):
            idx = torch.where(b["height"] == lev)[0]
            fe = self.emb(b["feat"][idx]) if self.use_feat else torch.zeros(len(idx), 8)
            inp = torch.cat([h[b["left"][idx]], h[b["right"][idx]], fe, b["thr"][idx, None]], 1)
            h = h.index_copy(0, idx, self.node(inp))
        r = h[b["root"]]
        cnt = torch.zeros(b["B"]).index_add_(0, b["tree_forest"], torch.ones(len(r)))
        f = torch.zeros(b["B"], self.H).index_add_(0, b["tree_forest"], r) / cnt[:, None]
        return self.head(f).squeeze(-1)


# ============================================================ M2L: learned probes (Phase 3d; ProbeGen-style)

def m2l_width(d, P=32, lat=8, J=16, M=4):
    """Hidden width h of the deep-linear generator so that M2L's parameter count matches M1's (Phase 3d prereg):
    probes P·lat + gen (lat·h + h + h·d + d) ≈ M1 measures 3·J·M·d (LayerNorm and readout are identical)."""
    return max(1, int(round((3 * J * M * d - P * lat - d) / (lat + 1 + d))))


class M2L(nn.Module):
    """Learned probe inputs x_1..x_P = loc + scale ⊙ G(u_p), G a deep linear generator (no activations), u_p learned
    latent codes (style of Kahana et al., ICLR 2025, "ProbeGen"). Feature p = forest's class-1 probability at x_p,
    evaluated EXACTLY (hard leaf membership) in the forward pass; gradients w.r.t. the probes come from a
    logistic-smoothed surrogate (straight-through): soft membership of a leaf box = Π_f [σ((hi−x)/s_f) − σ((lo−x)/s_f)],
    i.e. the box mass under a logistic product law centred at x (itself a function of Eval(F) only).
    Readout identical to M1's (LayerNorm + MLP(P, 64, 1)). The hard features are ~_F-invariant exactly."""

    def __init__(self, d, P, h, loc, scale, s_rel, lat=8):
        super().__init__()
        self.lat = nn.Parameter(torch.randn(P, lat))
        self.gen = nn.Sequential(nn.Linear(lat, h), nn.Linear(h, d))
        self.register_buffer("c", torch.as_tensor(loc, dtype=torch.float32))
        self.register_buffer("sc", torch.as_tensor(scale, dtype=torch.float32))
        self.register_buffer("s", torch.as_tensor(np.maximum(s_rel * np.asarray(scale), 1e-6), dtype=torch.float32))
        self.norm = nn.LayerNorm(P)
        self.head = mlp(P, 64, 1)
        self.P = P

    def probes(self):
        return self.c + self.sc * self.gen(self.lat)                  # P × d

    def embed(self, b):
        X = self.probes()
        x = X[:, b["pf"]]                                             # P × pairs
        lo, hi = b["plo"][None, :], b["phi"][None, :]
        hard = ((x > lo) & (x <= hi)).float()
        s = self.s[b["pf"]][None, :]
        fl, fh = torch.isfinite(lo), torch.isfinite(hi)
        up = torch.where(fh, torch.sigmoid((torch.where(fh, hi, torch.zeros_like(hi)) - x) / s), torch.ones_like(x))
        dn = torch.where(fl, torch.sigmoid((torch.where(fl, lo, torch.zeros_like(lo)) - x) / s), torch.zeros_like(x))
        logsoft = torch.log((up - dn).clamp_min(1e-30))
        L = b["n_leaves"]
        soft_leaf = torch.exp(torch.zeros(L, self.P).index_add_(0, b["pl"], logsoft.T))
        viol = torch.zeros(L, self.P).index_add_(0, b["pl"], (1.0 - hard).T)
        mem = (viol == 0).float() + soft_leaf - soft_leaf.detach()    # value hard, gradient soft
        mem = mem * (~b["empty"]).float()[:, None]
        contrib = (b["w"] * b["y"][:, 1])[:, None] * mem              # L × P
        return torch.zeros(b["B"], self.P).index_add_(0, b["forest"], contrib)

    def forward(self, b):
        return self.head(self.norm(self.embed(b))).squeeze(-1)


# ============================================================ M2 probes, M4 hand-crafted (fixed features)

def probe_feats(F, probes):
    return fo.eval_forest(F, probes)[:, 1].astype(np.float32)


def handcrafted(F, d, per_feature=True):
    depths, leaves, nodes, p1, ent, pure = [], [], [], [], [], []
    use = np.zeros(d)
    for t in F:
        leaf = t["left"] == -1
        nodes.append(len(leaf)); leaves.append(leaf.sum())
        # depth via BFS
        dep = np.zeros(len(leaf), dtype=int); st = [0]
        while st:
            u = st.pop()
            if not leaf[u]:
                for v in (t["left"][u], t["right"][u]):
                    dep[v] = dep[u] + 1; st.append(v)
        depths.append(dep[leaf].max())
        v = t["val"][leaf][:, 1]
        vc = np.clip(v, 0.0, 1.0)  # exported formats can store p1 = T·float32(p1/T) slightly outside [0,1]; no-op on originals
        p1 += list(v); e = -(vc * np.log(vc + 1e-12) + (1 - vc) * np.log(1 - vc + 1e-12)); ent += list(e)
        pure.append(np.mean((v < 1e-9) | (v > 1 - 1e-9)))
        for f in t["feat"][~leaf]:
            use[f] += 1
    feats = [len(F), np.mean(depths), np.max(depths), np.std(depths), np.mean(leaves), np.std(leaves), np.mean(nodes),
             np.mean(p1), np.std(p1), np.mean(ent), np.mean(pure), (use > 0).sum() / d]
    if per_feature:
        feats += list(use / max(use.sum(), 1))
    return np.array(feats, dtype=np.float32)
