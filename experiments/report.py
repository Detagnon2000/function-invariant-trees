"""Aggregate results: mean ± std, 95% bootstrap CI of the mean, paired Wilcoxon tests, timings."""
import argparse, json, os
import numpy as np
import pandas as pd
from scipy.stats import wilcoxon

HERE = os.path.dirname(os.path.abspath(__file__))


def boot_ci(x, n=2000, seed=0):
    x = np.asarray(x, float); x = x[np.isfinite(x)]
    if len(x) < 2:
        return (np.nan, np.nan)
    rng = np.random.default_rng(seed)
    m = rng.choice(x, (n, len(x))).mean(1)
    return tuple(np.percentile(m, [2.5, 97.5]))


def fmt(x):
    return f"{np.mean(x):.4f} ± {np.std(x):.4f} [{boot_ci(x)[0]:.4f}, {boot_ci(x)[1]:.4f}]"


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--tag", default="pilot"); a = ap.parse_args()
    rows = []
    for t in ("within", "data", "cross"):
        f = os.path.join(HERE, "results", f"{a.tag}_{t}.jsonl")
        if os.path.exists(f):
            rows += [json.loads(l) for l in open(f)]
    df = pd.DataFrame(rows)
    out = []
    for (task, ds), g in df.groupby(["task", "dataset"]):
        out.append(f"\n### task={task} dataset={ds}  (n runs per model: {g.groupby('model').size().to_dict()})")
        out.append("| model | MAE mean ± sd [95% CI] | const-MAE | Spearman mean ± sd | R² mean | inv (tree-wise) max | inv (transfer) max | AUROC pos/neg | wall s/run |")
        out.append("|---|---|---|---|---|---|---|---|---|")
        for m, h in g.groupby("model"):
            inv = h["inv_err_rel_max"].max() if "inv_err_rel_max" in h else np.nan
            invt = h["inv_transfer_rel_max"].max() if "inv_transfer_rel_max" in h else np.nan
            au = h["auroc_pos_vs_neg"].mean() if "auroc_pos_vs_neg" in h else np.nan
            out.append(f"| {m} | {fmt(h.mae)} | {h.mae_const.mean():.4f} | {h.spearman.mean():.3f} ± {h.spearman.std():.3f} | "
                       f"{h.r2.mean():.3f} | {inv:.2e} | {invt:.2e} | {au:.3f} | {h.wall_s.mean():.1f} |")
        # paired comparisons vs M1 (or M1x)
        ref = "M1" if task != "cross" else "M1x"
        if ref in set(g.model):
            r = g[g.model == ref].set_index(["fold", "seed"]).mae
            for m in sorted(set(g.model) - {ref}):
                o = g[g.model == m].set_index(["fold", "seed"]).mae
                k = r.index.intersection(o.index)
                if len(k) >= 5:
                    diff = (r[k] - o[k]).values
                    p = wilcoxon(diff).pvalue if np.any(diff != 0) else 1.0
                    out.append(f"- paired MAE({ref}) − MAE({m}) = {diff.mean():+.4f} (sd {diff.std():.4f}, n={len(k)}), Wilcoxon p={p:.3g}")
    tim = df.groupby(["task", "model"]).wall_s.agg(["mean", "sum", "count"]).round(1)
    out.append("\n### Run times (s)\n" + tim.to_string())
    txt = "\n".join(out)
    print(txt)
    open(os.path.join(HERE, "results", f"{a.tag}_report.md"), "w").write(txt + "\n")


if __name__ == "__main__":
    main()
