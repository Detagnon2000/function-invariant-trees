"""Evaluate the scaled study exactly as pre-registered (notes/phase3_prereg.md). Writes results/scaled_report.md."""
import json, os
import numpy as np
import pandas as pd
from scipy import stats

HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("FOREST_ZOO", os.path.join(HERE, "zoo_scaled"))
import data, forests as fo

R = os.path.join(HERE, "results")
ALPHA = 0.05


def load(task):
    f = os.path.join(R, f"scaled_{task}.jsonl")
    if not os.path.exists(f):
        return pd.DataFrame()
    rows = []
    for l in open(f):
        try:
            rows.append(json.loads(l))
        except json.JSONDecodeError:
            pass
    return pd.DataFrame(rows).drop_duplicates(subset=["dataset", "model", "fold", "seed"], keep="last")


def add_selected(df):
    """M1* / M4*: readout chosen per (dataset, fold, seed) by validation MAE."""
    out = [df]
    for star, a, b in (("M1*", "M1-MLP", "M1-GB"), ("M4*", "M4-MLP", "M4-GB")):
        x = df[df.model.isin([a, b])]
        sel = x.loc[x.groupby(["dataset", "fold", "seed"]).val_mae.idxmin()].copy()
        sel["chosen"] = sel.model; sel["model"] = star
        out.append(sel)
    return pd.concat(out, ignore_index=True)


def fold_means(df, col):
    return df.groupby(["dataset", "model", "fold"])[col].mean().unstack("fold")


def paired(fm, a, b, ds):
    """Paired t over fold-level means: diff = a − b. Returns mean, CI low/high, p two-sided, p one-sided (diff > 0)."""
    x = fm.loc[(ds, a)].values - fm.loc[(ds, b)].values
    x = x[np.isfinite(x)]
    n = len(x); m = x.mean(); se = x.std(ddof=1) / np.sqrt(n) if n > 1 else np.nan
    if not se > 0:
        return m, m, m, 1.0 if m == 0 else 0.0, 1.0 if m <= 0 else 0.0
    t = stats.t.ppf(0.975, n - 1)
    T = m / se
    return m, m - t * se, m + t * se, 2 * stats.t.sf(abs(T), n - 1), stats.t.sf(T, n - 1)


def noise_floor(ds):
    m = pd.DataFrame(fo.load_meta(ds))
    p = m.test_acc.values; n = m.n_test.iloc[0]
    return float(np.mean(np.sqrt(2 / np.pi) * np.sqrt(p * (1 - p) / n))), float(p.std())


def main():
    W = load("within"); D = load("data"); S = load("synth"); C = load("cross")
    lines = ["# Scaled study — pre-registered evaluation\n"]
    if W.empty:
        print("no within results"); return
    W = add_selected(W)
    if not D.empty:
        W = pd.concat([W, D], ignore_index=True)
    dsets = [d for d in data.REAL if d in set(W.dataset)]
    fm = fold_means(W, "mae")
    lines.append(f"Datasets with results: {len(dsets)}; runs: {len(W)}\n")

    # ---------------- main table
    models = ["M1*", "M1-MLP", "M1-GB", "M4*", "M4-GB", "M4-MLP", "M1nl", "M5", "M5aug", "M2a", "M2c", "M2b"]
    lines.append("## T1 within-dataset MAE (mean ± sd over 5 fold-level means)\n")
    lines.append("| dataset | floor | const | " + " | ".join(models) + " |")
    lines.append("|---" * (len(models) + 3) + "|")
    for ds in dsets:
        fl, _ = noise_floor(ds)
        const = W[(W.dataset == ds)].mae_const.mean()
        cells = []
        for m in models:
            try:
                v = fm.loc[(ds, m)].values; cells.append(f"{np.nanmean(v):.4f}±{np.nanstd(v, ddof=1):.4f}")
            except KeyError:
                cells.append("–")
        lines.append(f"| {ds} | {fl:.4f} | {const:.4f} | " + " | ".join(cells) + " |")

    def count(a, b, rule):
        res = []
        for ds in dsets:
            try:
                m, lo, hi, p2, p1 = paired(fm, a, b, ds)
            except KeyError:
                continue
            res.append((ds, m, lo, hi, p2, rule(m, lo, hi)))
        return res

    def table(title, res, label):
        lines.append(f"\n### {title}\n| dataset | mean diff | 95% CI | p | {label} |\n|---|---|---|---|---|")
        for ds, m, lo, hi, p, ok in res:
            lines.append(f"| {ds} | {m:+.4f} | [{lo:+.4f}, {hi:+.4f}] | {p:.3g} | {ok} |")
        k = sum(r[-1] for r in res)
        lines.append(f"\n**count {label} = {k} / {len(res)}**")
        return k, len(res)

    # ---------------- H1
    lines.append("\n## H1 (sanity)")
    inv = W.groupby("model")[["inv_err_rel_max", "inv_transfer_rel_max"]].max()
    lines.append(inv.to_string())
    m1max = W[W.model.isin(["M1-MLP", "M1-GB"])][["inv_err_rel_max", "inv_transfer_rel_max"]].max().max()
    m2max = W[W.model.isin(["M2a", "M2c", "M2b"])][["inv_err_rel_max", "inv_transfer_rel_max"]].max().max()
    inv64 = W[W.model == "M1-MLP"].inv64_rel_max.dropna() if "inv64_rel_max" in W else pd.Series(dtype=float)
    a5 = W[W.model == "M5"].groupby("dataset").inv_err_rel_mean.mean()
    a5a = W[W.model == "M5aug"].groupby("dataset").inv_err_rel_mean.mean()
    red = int((a5a < a5).sum())
    h1 = (m1max <= 1e-4) and (m2max <= 1e-12) and (len(inv64) > 0 and inv64.max() <= 1e-9) and red >= 10
    lines.append(f"\nM1 max relative invariance error = {m1max:.2e} (tol 1e-4); M2 max = {m2max:.2e} (tol 1e-12); "
                 f"M1 float64 max = {inv64.max() if len(inv64) else float('nan'):.2e} over {len(inv64)} datasets (tol 1e-9); "
                 f"M5aug < M5 mean invariance error on {red}/{len(a5)} datasets (need ≥ 10).  **H1 {'HOLDS' if h1 else 'FAILS'}**")

    # ---------------- H2
    lines.append("\n## H2 (primary: M1* vs M4*, readouts selected on validation)")
    k_beat4, n = table("M1* − M4* (negative = M1* better)", count("M1*", "M4*", lambda m, lo, hi: hi < 0), "M1* significantly better")
    k_eb, _ = table("M4* within error bars of or better than M1*", count("M1*", "M4*", lambda m, lo, hi: not hi < 0), "M4* within EB or better")
    k_beat5, _ = table("M1* − M5", count("M1*", "M5", lambda m, lo, hi: hi < 0), "M1* significantly better than M5")
    both = sum(1 for ds in dsets if paired(fm, "M1*", "M4*", ds)[3] < 0 and paired(fm, "M1*", "M5", ds)[3] < 0)
    killed = k_eb >= 10
    lines.append(f"\nM1* beats both M4* and M5 on {both}/{n} datasets (support needs ≥ 10). "
                 f"M4* within EB or better on {k_eb}/{n} (kill if ≥ 10). **H2 {'KILLED' if killed else ('SUPPORTED' if both >= 10 else 'NOT SUPPORTED (not killed)')}**")
    for a, b in (("M1-GB", "M4-GB"), ("M1-MLP", "M4-MLP")):
        table(f"secondary, matched readout: {a} − {b}", count(a, b, lambda m, lo, hi: hi < 0), f"{a} significantly better")
        table(f"secondary, matched readout: {b} better than {a}", count(a, b, lambda m, lo, hi: lo > 0), f"{b} significantly better")
    sel = W[W.model.isin(["M1*", "M4*"])].groupby(["model", "chosen"]).size()
    lines.append("\nReadout chosen by validation:\n" + sel.to_string())

    # ---------------- H3
    if "M2b" in set(W.model):
        lines.append("\n## H3 (data track)")
        k3, n3 = table("M2b − M1* (negative = M2b better)", count("M2b", "M1*", lambda m, lo, hi: not lo > 0), "M2b ≥ M1* (better or within EB)")
        lines.append(f"\n**H3: M2b ≥ M1* on {k3}/{n3} datasets — recorded.**")

    # ---------------- H5
    fm3 = fold_means(W, "mae_T3")
    lines.append("\n## H5 (forests with ≥ 3 trees; M1-MLP vs M1nl, matched readout)")
    res = []
    for ds in dsets:
        try:
            m, lo, hi, p2, p1 = paired(fm3, "M1-MLP", "M1nl", ds); res.append((ds, m, lo, hi, p2, hi < 0))
        except KeyError:
            pass
    k5, n5 = table("M1-MLP − M1nl on T≥3 forests", res, "M1 significantly better")
    lines.append(f"\n**H5 {'SUPPORTED' if k5 >= 10 else 'NOT SUPPORTED — recorded'}** ({k5}/{n5}; need ≥ 10)")

    # ---------------- H6
    lines.append("\n## H6 (generalised Stone-space probes)")
    k6, n6 = table("M2c − M2a", count("M2c", "M2a", lambda m, lo, hi: hi < 0), "M2c significantly better")
    lines.append(f"\n**H6 {'HOLDS (no gain)' if k6 < 5 else 'VIOLATED — gain on ≥ 1/3 of datasets, investigate'}** ({k6}/{n6}; gain if ≥ 5)")

    # ---------------- H7
    lines.append("\n## H7 (syntactic shift S1)")
    W["dS1"] = W.mae_S1 - W.mae; W["dS2"] = W.mae_S2 - W.mae
    fd = fold_means(W, "dS1"); fd2 = fold_means(W, "dS2")
    def onesided(fmx, m, ds):
        x = fmx.loc[(ds, m)].values; x = x[np.isfinite(x)]
        se = x.std(ddof=1) / np.sqrt(len(x))
        p = stats.t.sf(x.mean() / se, len(x) - 1) if se > 0 else (0.0 if x.mean() > 0 else 1.0)
        return x.mean(), p
    rows = ["| dataset | " + " | ".join(f"ΔMAE_S1 {m}" for m in ["M1*", "M2a", "M4*", "M5", "M5aug"]) + " | M4* sig | M5 sig |", "|---" * 8 + "|"]
    nsig = 0; bug = []
    for ds in dsets:
        cells = []
        for m in ["M1*", "M2a", "M4*", "M5", "M5aug"]:
            try:
                mm, p = onesided(fd, m, ds); cells.append(f"{mm:+.4f} (p={p:.2g})")
            except KeyError:
                cells.append("–")
        s4 = onesided(fd, "M4*", ds)[1] < ALPHA; s5 = onesided(fd, "M5", ds)[1] < ALPHA
        nsig += (s4 or s5)
        for m in ["M1-MLP", "M1-GB", "M2a", "M2c", "M2b"]:
            try:
                if np.nanmax(np.abs(fd.loc[(ds, m)].values)) > 1e-3:
                    bug.append((ds, m))
            except KeyError:
                pass
        rows.append(f"| {ds} | " + " | ".join(cells) + f" | {s4} | {s5} |")
    lines += rows
    h7killed = (len(dsets) - nsig) >= 10
    lines.append(f"\nDatasets where M4* or M5 degrade significantly under S1: {nsig}/{len(dsets)}. "
                 f"Kill if neither degrades on ≥ 10. **H7 {'KILLED' if h7killed else 'NOT KILLED'}**. "
                 f"Bug condition (invariant |ΔMAE| > 1e-3): {'NONE' if not bug else bug}")
    lines.append("\nS2 (compression) mean ΔMAE per model (descriptive):\n" + W.groupby("model").dS2.mean().round(5).to_string())
    cov = W.groupby("dataset")[["cov_transfer", "cov_s2", "shift_maxdev"]].max()
    lines.append("\nRewrite coverage and function-preservation check (max |ΔEval|):\n" + cov.to_string())

    # ---------------- H4
    if not S.empty:
        lines.append("\n## H4 (synthetic, exact targets)")
        S2_ = S.groupby(["dataset", "model", "fold"]).r2.mean().groupby(["dataset", "model"]).agg(["mean", "std"])
        lines.append(S2_.round(4).to_string())
        ok = S2_.loc[[(d, m) for d in data.SYNTH for m in ("M1-MLP", "M1J64-MLP", "M1-GB", "M1J64-GB") if (d, m) in S2_.index]]
        best = ok.groupby(level=0)["mean"].max()
        lines.append(f"\nBest mean R² per synthetic dataset: {best.round(4).to_dict()}. **H4 {'HOLDS' if (best > 0.95).all() else 'FAILS — measure family inadequate; investigate'}**")

    # ---------------- cross
    if not C.empty:
        lines.append("\n## T1b cross-dataset (forest-only; centred MAE and within-dataset Spearman; mean ± sd over 5 seeds)")
        g = C.groupby(["dataset", "model"])[["mae_centered", "spearman", "mae_const_centered"]].agg(["mean", "std"]).round(4)
        lines.append(g.to_string())
        piv = C.groupby(["dataset", "model"]).mae_centered.mean().unstack()
        for b in [c for c in piv.columns if c != "M1x"]:
            x = (piv["M1x"] - piv[b]).dropna()
            if len(x) >= 5:
                lines.append(f"- M1x − {b}: mean {x.mean():+.4f}, M1x better on {(x < 0).sum()}/{len(x)}, Wilcoxon p={stats.wilcoxon(x).pvalue:.3g}")
        sp = C.groupby(["dataset", "model"]).spearman.mean().unstack()
        lines.append("Mean within-dataset Spearman across datasets:\n" + sp.mean().round(3).to_string())

    # ---------------- times
    allr = pd.concat([x for x in (W, S, C) if not x.empty])
    lines.append("\n## Run times (s per run)\n" + allr.groupby(["task", "model"]).wall_s.agg(["mean", "sum", "count"]).round(1).to_string())
    txt = "\n".join(lines)
    open(os.path.join(R, "scaled_report.md"), "w").write(txt + "\n")
    print(txt)


if __name__ == "__main__":
    main()
