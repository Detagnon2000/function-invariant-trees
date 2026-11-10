"""Datasets (fixed in preregistration/phase3_prereg.md), the fixed held-out test split, and synthetic laws with exact oracles."""
import os
import numpy as np
from scipy.stats import norm

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "data_cache")

# name: (openml id or None, positive label or None (→ minority/second class))
OPENML = {
    "diabetes": (37, "tested_positive"), "heart_statlog": (53, "present"), "ilpd": (1480, None),
    "blood_transfusion": (1464, None), "mammography": (310, None), "eeg_eye_state": (1471, None),
    "sick": (38, None), "spambase": (44, None), "banknote": (1462, None), "credit_g": (31, None),
    "magic_telescope": (1120, None), "phoneme": (1489, None), "kc1": (1067, None), "ozone_8hr": (1487, None),
}
PILOT = ["breast_cancer", "diabetes", "heart_statlog"]
REAL = ["breast_cancer", "diabetes", "heart_statlog", "ilpd", "blood_transfusion", "mammography", "eeg_eye_state",
        "sick", "spambase", "banknote", "credit_g", "magic_telescope", "phoneme", "kc1", "ozone_8hr"]
SYNTH = ["syn_gmm5", "syn_checker2"]
DATASETS = PILOT  # backwards compatibility for pilot scripts
TEST_FRACTION, TEST_CAP, SPLIT_SEED = 0.4, 5000, 0


def _openml(name):
    from sklearn.datasets import fetch_openml
    oid, pos = OPENML[name]
    d = fetch_openml(data_id=oid, as_frame=True, data_home=CACHE, parser="auto")
    X = d.data.copy()
    for c in X.columns:
        if str(X[c].dtype) in ("category", "object", "bool", "str", "string"):
            X[c] = X[c].astype("category").cat.codes.astype(float).replace(-1.0, np.nan)
    X = X.astype(np.float64).to_numpy()
    t = d.target.astype(str).to_numpy()
    if pos is None:
        vals, cnt = np.unique(t, return_counts=True)
        pos = vals[np.argmin(cnt)] if cnt.min() != cnt.max() else vals[1]
    return X, (t == pos).astype(np.int64)


# ------------------------------------------------------------------ synthetic laws (exact oracles)

_G = np.random.default_rng(7)
GMM_MEANS = _G.normal(0, 1.5, size=(2, 2, 5))   # class × component × d
GMM_SD = 1.0


def _sample_synth(name, n, rng):
    if name == "syn_gmm5":
        y = rng.integers(0, 2, n); c = rng.integers(0, 2, n)
        X = GMM_MEANS[y, c] + GMM_SD * rng.normal(size=(n, 5))
        return X, y
    X = rng.random((n, 2))
    y = ((np.floor(4 * X[:, 0]) + np.floor(4 * X[:, 1])) % 2).astype(np.int64)
    flip = rng.random(n) < 0.1
    y[flip] = 1 - y[flip]
    return X, y


def oracle_box_prob(name, lo, hi):
    """P(X ∈ box, Y = y) for boxes Π(lo, hi]; returns (L × 2)."""
    if name == "syn_gmm5":
        out = np.zeros((len(lo), 2))
        for y in range(2):
            for c in range(2):
                m = GMM_MEANS[y, c]
                p = np.prod(np.clip(norm.cdf((hi - m) / GMM_SD) - norm.cdf((lo - m) / GMM_SD), 0, None), 1)
                out[:, y] += 0.25 * p
        return out
    lo_ = np.clip(lo, 0, 1); hi_ = np.clip(hi, 0, 1)
    out = np.zeros((len(lo), 2))
    for i in range(4):
        for j in range(4):
            a = np.clip(np.minimum(hi_[:, 0], (i + 1) / 4) - np.maximum(lo_[:, 0], i / 4), 0, None)
            b = np.clip(np.minimum(hi_[:, 1], (j + 1) / 4) - np.maximum(lo_[:, 1], j / 4), 0, None)
            lab = (i + j) % 2
            out[:, lab] += 0.9 * a * b; out[:, 1 - lab] += 0.1 * a * b
    return out


def load(name):
    if name == "breast_cancer":
        from sklearn.datasets import load_breast_cancer
        d = load_breast_cancer()
        return d.data.astype(np.float64), d.target.astype(np.int64)
    if name in SYNTH:
        return _sample_synth(name, 2000 + TEST_CAP, np.random.default_rng(11))
    return _openml(name)


def split(name):
    """Fixed split: (X_pool, y_pool, X_test, y_test). Missing values imputed with pool medians."""
    X, y = load(name)
    rng = np.random.default_rng(SPLIT_SEED)
    idx = rng.permutation(len(y))
    n_test = min(int(round(TEST_FRACTION * len(y))), TEST_CAP)
    te, po = idx[:n_test], idx[n_test:]
    Xp, Xt = X[po].copy(), X[te].copy()
    med = np.nanmedian(Xp, 0); med = np.where(np.isfinite(med), med, 0.0)
    for A in (Xp, Xt):
        r, c = np.where(np.isnan(A)); A[r, c] = med[c]
    return Xp, y[po], Xt, y[te]
