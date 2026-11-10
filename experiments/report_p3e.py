"""POST-HOC capacity-matched comparison (notes/phase3e_posthoc_plan.md). Writes results/p3e_report.md.
Models (readout chosen on validation, as before): M1(J=16)* from H9 rows; M1(J=32)* from p3e; M2L(P=32)* from Phase 3d;
M2L(P=16)* from p3e. Tests: Nadeau–Bengio corrected t on 5 fold means (two-sided), Holm across 15 datasets, sign counts."""
import json, os
import numpy as np, pandas as pd
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("FOREST_ZOO", os.path.join(HERE, "zoo_scaled"))
import data
from report_h8 import load
from report_phase3d import nb, holm, sign_p

R = os.path.join(HERE, "results")


def star(df, name, a, b):
    x = df[df.model.isin([a, b])]
    s = x.loc[x.groupby(["dataset", "fold", "seed"]).val_mae.idxmin()].copy(); s["model"] = name
    return s[["dataset", "model", "fold", "seed", "mae", "mae_R3", "n_params", "n_train", "n_test"]]


def main():
    H9 = load(os.path.join(R, "h9_within.jsonl")).rename(columns={"mae_R3_bornagain": "mae_R3"})
    P3 = load(os.path.join(R, "p3d_runs.jsonl")); pil = json.load(open(os.path.join(R, "p3d_pilot.json")))
    P3 = P3[~P3.model.str.startswith("M2L") | (P3.s_rel == pil["s_rel"])]
    E = load(os.path.join(R, "p3e_runs.jsonl"))
    A = pd.concat([star(H9, "M1-16*", "M1-MLP", "M1-GB"), star(E, "M1-32*", "M1J32-MLP", "M1J32-GB"),
                   star(P3, "M2L-32*", "M2L-MLP", "M2L-GB"), star(E, "M2L-16*", "M2L16-MLP", "M2L16-GB")], ignore_index=True)
    A["dR3"] = A.mae_R3 - A.mae
    dsets = [d for d in data.REAL if d in set(A.dataset)]
    ratio = float((A.n_test / A.n_train).mean())
    fm = A.groupby(["dataset", "model", "fold"])[["mae", "dR3"]].mean()
    models = ["M1-16*", "M2L-16*", "M1-32*", "M2L-32*"]
    L = ["# POST-HOC capacity-matched comparison (not pre-registered; no verdicts)\n",
         f"N&B ratio n_test/n_train = {ratio:.4f}; J = 5 fold means (each the mean over 5 seeds); two-sided; Holm over 15 datasets.",
         "Informative embedding dimensions: M1 with J measures has J (z_(j,0) = 1 − z_(j,1)); M2L with P probes has P.\n",
         "Parameters (median per model): " + json.dumps({m: int(A[A.model == m].n_params.median()) for m in models}) + "\n",
         "## Mean MAE on original forests and ΔMAE under distillation (R3), per dataset (mean over fold means)\n",
         "| dataset | " + " | ".join(f"MAE {m}" for m in models) + " | " + " | ".join(f"ΔMAE {m}" for m in models) + " |",
         "|---" * 9 + "|"]
    for ds in dsets:
        L.append(f"| {ds} | " + " | ".join(f"{fm.loc[(ds, m)].mae.mean():.4f}" for m in models) + " | "
                 + " | ".join(f"{fm.loc[(ds, m)].dR3.mean():+.4f}" for m in models) + " |")
    L.append("| **mean** | " + " | ".join(f"{fm.xs(m, level='model').mae.mean():.4f}" for m in models) + " | "
             + " | ".join(f"{fm.xs(m, level='model').dR3.mean():+.4f}" for m in models) + " |")
    comps = [("M2L-16*", "M1-16*", "matched at 16 informative dimensions"), ("M2L-32*", "M1-32*", "matched at 32"),
             ("M1-32*", "M1-16*", "M1 capacity effect"), ("M2L-32*", "M2L-16*", "M2L capacity effect"),
             ("M2L-32*", "M1-16*", "original Phase 3d comparison (reference)")]
    summ = []
    for col, lab in (("mae", "MAE on original forests"), ("dR3", "ΔMAE under distillation")):
        for a, b, why in comps:
            res = {ds: nb(fm.loc[(ds, a)][col].values - fm.loc[(ds, b)][col].values, ratio, "two") for ds in dsets}
            padj = holm([res[ds][3] for ds in dsets])
            neg = sum(res[ds][0] < 0 for ds in dsets); sig = [(ds, res[ds][0]) for ds, p in zip(dsets, padj) if p < 0.05]
            L.append(f"\n### {lab}: {a} − {b} ({why}); negative = {a} lower\n| dataset | mean diff | 95% CI (N&B) | p | p Holm |\n|---|---|---|---|---|")
            for ds, p in zip(dsets, padj):
                m, lo, hi, pp = res[ds]; L.append(f"| {ds} | {m:+.5f} | [{lo:+.5f}, {hi:+.5f}] | {pp:.3g} | {p:.3g} |")
            line = (f"{a} lower on {neg}/15 (sign test, two-sided p = {min(1.0, 2 * min(sign_p(neg, 15), sign_p(15 - neg, 15))):.3g}); "
                    f"Holm-significant: {len(sig)}/15" + (f" ({', '.join(f'{d} {v:+.4f}' for d, v in sig)})" if sig else ""))
            L.append("\n" + line); summ.append(f"- {lab}, {a} − {b}: {line}")
    L.append("\n## Summary (post-hoc)\n" + "\n".join(summ))
    txt = "\n".join(L); open(os.path.join(R, "p3e_report.md"), "w").write(txt + "\n"); print(txt)


if __name__ == "__main__":
    main()
