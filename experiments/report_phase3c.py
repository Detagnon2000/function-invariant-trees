"""Evaluate H4″ and H9 exactly as pre-registered (notes/phase3c_prereg.md). Writes results/phase3c_report.md."""
import json, os, pickle, glob
import numpy as np, pandas as pd
from scipy import stats
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("FOREST_ZOO", os.path.join(HERE, "zoo_scaled"))
import data
from report_h8 import load, select

PIPES = ["R1_prune", "R2_merge", "R3_bornagain"]; ALPHA = 0.05


def ci(x):
    x = np.asarray(x, float); m = x.mean(); s = x.std(ddof=1); h = stats.t.ppf(.975, len(x) - 1) * s / np.sqrt(len(x))
    return m, s, m - h, m + h


def main():
    L = ["# Phase 3c — pre-registered evaluation\n"]
    # ---------------- H4″
    f = os.path.join(HERE, "results", "lc_h4.jsonl")
    if os.path.exists(f):
        C = pd.DataFrame([json.loads(l) for l in open(f)])
        L.append("## H4″ learning curve (R² on 500 test trees; mean ± sd [95% CI] over seeds)\n")
        L.append("| law | n | seeds | M1h* | M1h-MLP | M1h-GB |\n|---|---|---|---|---|---|")
        reach = {}
        for law in ["syn_gmm5", "syn_checker2"]:
            for n in sorted(C.n.unique()):
                g = C[(C.law == law) & (C.n == n)]
                if len(g) < 2:
                    continue
                cells = []
                for col in ("r2_star", "r2_mlp", "r2_gb"):
                    m, s, lo, hi = ci(g[col]); cells.append(f"{m:.3f} ± {s:.3f} [{lo:.3f}, {hi:.3f}]")
                L.append(f"| {law} | {n} | {len(g)} | " + " | ".join(cells) + " |")
            g = C[(C.law == law) & (C.n == 2000)]
            reach[law] = bool(len(g) and g.r2_star.mean() > 0.95)
        v = "SUPPORTED" if all(reach.values()) else ("KILLED" if not any(reach.values()) else "PARTIAL")
        L.append(f"\nReaches criterion (mean R²(M1h*) at n=2000 > 0.95): {reach} → **H4″ {v}**. Oracle ceiling with tie rule: 0.986 / 0.996.\n")
    # ---------------- H9
    f = os.path.join(HERE, "results", "h9_within.jsonl")
    if os.path.exists(f):
        H = select(load(f)); dsets = [d for d in data.REAL if d in set(H.dataset)]
        St = pd.DataFrame([s for p in sorted(glob.glob(os.path.join(HERE, "restructure", "*.pkl"))) for s in pickle.load(open(p, "rb"))["stats"]])
        L.append("## H9 functional agreement of restructuring pipelines (on test inputs; per forest, pooled)\n")
        agg = St.groupby("pipeline").agg(frac_class_changed_mean=("frac_class_changed", "mean"), frac_class_changed_max=("frac_class_changed", "max"),
                                         mean_abs_dp=("mean_abs_dp", "mean"), acc_change_mean=("acc_new", "mean"),
                                         nodes_ratio=("nodes_new", "sum"), forests_changed=("nodes_new", "count"))
        agg["acc_change_mean"] = St.groupby("pipeline").apply(lambda g: (g.acc_new - g.acc_orig).mean())
        agg["acc_change_abs_mean"] = St.groupby("pipeline").apply(lambda g: (g.acc_new - g.acc_orig).abs().mean())
        agg["nodes_ratio"] = St.groupby("pipeline").apply(lambda g: g.nodes_new.sum() / g.nodes_orig.sum())
        agg["forests_changed"] = St.groupby("pipeline").apply(lambda g: float(((g.nodes_new != g.nodes_orig) | (g.trees_new != g.trees_orig)).mean()))
        L.append(agg.T.to_string())
        verdicts = {}
        for R in PIPES:
            H[f"d_{R}"] = H[f"mae_{R}"] - H.mae
            fm = H.groupby(["dataset", "model", "fold"])[f"d_{R}"].mean().unstack("fold")
            L.append(f"\n## H9 — {R} (primary targets: restructured forest's own accuracy)\n| dataset | ΔMAE M1* | ΔMAE M1h* | ΔMAE M2a | ΔMAE M4* | ΔMAE M5 | D_base − D_inv | p | advantage |")
            L.append("|---" * 9 + "|")
            k = 0; sec = {"M1h*": 0, "M2a": 0}
            for ds in dsets:
                dm = {x: fm.loc[(ds, x)].values for x in ["M1*", "M1h*", "M2a", "M4*", "M5"]}
                dbase = np.minimum(dm["M4*"], dm["M5"])

                def test(inv):
                    diff = dbase - dm[inv]; se = diff.std(ddof=1) / np.sqrt(len(diff))
                    return diff.mean(), (stats.t.sf(diff.mean() / se, len(diff) - 1) if se > 0 else (0.0 if diff.mean() > 0 else 1.0))
                dmean, p = test("M1*"); adv = p < ALPHA; k += adv
                for x in sec:
                    sec[x] += test(x)[1] < ALPHA
                L.append(f"| {ds} | " + " | ".join(f"{dm[x].mean():+.4f}" for x in ["M1*", "M1h*", "M2a", "M4*", "M5"]) + f" | {dmean:+.4f} | {p:.2g} | {adv} |")
            v = "SUPPORTED" if k >= 10 else ("KILLED" if k <= 5 else "INCONCLUSIVE")
            verdicts[R] = v
            L.append(f"\nInvariant advantage (M1*) on {k}/{len(dsets)} → **H9[{R}] {v}**. Secondary (same test): M1h* {sec['M1h*']}/{len(dsets)}, M2a {sec['M2a']}/{len(dsets)}")
            rel = H.groupby("model").apply(lambda h: (h[f"d_{R}"] / h.mae).mean())
            L.append("mean relative ΔMAE by model: " + json.dumps({a: round(float(b), 4) for a, b in rel.items()}))
            H[f"ds_{R}"] = H[f"mae_{R}_origtgt"] - H.mae
            L.append("secondary target (original accuracy) mean ΔMAE by model: " + json.dumps({a: round(float(b), 5) for a, b in H.groupby('model')[f'ds_{R}'].mean().items()}))
        L.append(f"\nH9 verdicts: {verdicts}")
    txt = "\n".join(L); open(os.path.join(HERE, "results", "phase3c_report.md"), "w").write(txt + "\n"); print(txt)


if __name__ == "__main__":
    main()
