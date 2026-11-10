"""Per-dataset result tables for release (reads stored results only; trains nothing).
Usage: python release_tables.py OUT_DIR   → CSV files, one row per (dataset, model[, condition])."""
import json, os, sys
import numpy as np, pandas as pd
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("FOREST_ZOO", os.path.join(HERE, "zoo_scaled"))
import report_scaled as RS
from report_h8 import load, select

R = os.path.join(HERE, "results")


def per_dataset(df, cols, by=("dataset", "model")):
    """mean and sd over the 5 fold-level means (each fold mean averages the seeds)."""
    fm = df.groupby(list(by) + ["fold"])[cols].mean()
    g = fm.groupby(level=list(range(len(by))))
    out = g.mean().add_suffix("_mean").join(g.std(ddof=1).add_suffix("_sd_over_folds"))
    out["n_folds"] = g.size()
    return out.reset_index()


def main(out):
    os.makedirs(out, exist_ok=True)
    # Phase 3 within-dataset (T1), with M1*/M4* selected on validation; data track M2b included
    W = RS.add_selected(RS.load("within")); D = RS.load("data")
    W = pd.concat([W, D], ignore_index=True) if not D.empty else W
    per_dataset(W, ["mae", "spearman"]).to_csv(os.path.join(out, "phase3_T1_within_mae.csv"), index=False)
    W["dMAE_S1"] = W.mae_S1 - W.mae; W["dMAE_S2"] = W.mae_S2 - W.mae
    per_dataset(W.dropna(subset=["dMAE_S1"]), ["dMAE_S1", "dMAE_S2"]).to_csv(os.path.join(out, "phase3_H7_syntactic_shift.csv"), index=False)
    S = RS.load("synth")
    per_dataset(S, ["r2"]).to_csv(os.path.join(out, "phase3_H4_H4prime_synthetic_r2.csv"), index=False)
    C = RS.load("cross")
    if not C.empty:
        C.groupby(["dataset", "model"])[["mae_centered", "mae_raw_rel", "spearman"]].agg(["mean", "std"]).reset_index().to_csv(
            os.path.join(out, "phase3_cross_dataset.csv"), index=False)
    # Phase 3b H8 exports
    H8 = select(load(os.path.join(R, "h8_within.jsonl")))
    ex = [c for c in H8.columns if c.startswith("mae_E")]
    for c in ex:
        H8["d" + c] = H8[c] - H8.mae
    per_dataset(H8, ["mae"] + ["d" + c for c in ex]).to_csv(os.path.join(out, "phase3b_H8_exports.csv"), index=False)
    # Phase 3c H9 restructuring and H4'' learning curve
    H9 = select(load(os.path.join(R, "h9_within.jsonl")))
    cols = []
    for P in ("R1_prune", "R2_merge", "R3_bornagain"):
        H9[f"dMAE_{P}"] = H9[f"mae_{P}"] - H9.mae; H9[f"dMAE_{P}_origtgt"] = H9[f"mae_{P}_origtgt"] - H9.mae
        cols += [f"dMAE_{P}", f"dMAE_{P}_origtgt"]
    per_dataset(H9, ["mae"] + cols).to_csv(os.path.join(out, "phase3c_H9_restructuring.csv"), index=False)
    LC = pd.DataFrame([json.loads(l) for l in open(os.path.join(R, "lc_h4.jsonl"))])
    LC.groupby(["law", "n"])[["r2_star", "r2_mlp", "r2_gb"]].agg(["mean", "std", "count"]).reset_index().to_csv(
        os.path.join(out, "phase3c_H4pp_learning_curve.csv"), index=False)
    # Phase 3d: M2L, matched controls (M1*, M4*, M5 from H9 for reference)
    Pd = load(os.path.join(R, "p3d_runs.jsonl"))
    pil = json.load(open(os.path.join(R, "p3d_pilot.json")))
    Pd = Pd[~Pd.model.str.startswith("M2L") | (Pd.s_rel == pil["s_rel"])]
    sel = [Pd]
    for star, a, b in (("M2L*", "M2L-MLP", "M2L-GB"), ("M4D*", "M4D-MLP", "M4D-GB")):
        x = Pd[Pd.model.isin([a, b])]
        s = x.loc[x.groupby(["dataset", "fold", "seed"]).val_mae.idxmin()].copy(); s["model"] = star; sel.append(s)
    Pd = pd.concat(sel, ignore_index=True); Pd["dMAE_R3"] = Pd.mae_R3 - Pd.mae
    ref = H9[H9.model.isin(["M1*", "M1h*", "M4*", "M5"])].copy(); ref["dMAE_R3"] = ref.dMAE_R3_bornagain
    per_dataset(pd.concat([Pd[["dataset", "model", "fold", "seed", "mae", "dMAE_R3"]], ref[["dataset", "model", "fold", "seed", "mae", "dMAE_R3"]]]),
                ["mae", "dMAE_R3"]).to_csv(os.path.join(out, "phase3d_distillation_models.csv"), index=False)
    L1 = pd.DataFrame([json.loads(l) for l in open(os.path.join(R, "p3d_l1.jsonl"))])
    L1["L1_M1_mean_over_measures"] = L1.L1_M1.apply(np.mean); L1["L1_M1h_mean_over_measures"] = L1.L1_M1h.apply(np.mean)
    L1[["dataset", "fold", "id", "method", "n_cells", "L1_M1_mean_over_measures", "L1_M1h_mean_over_measures"]].to_csv(
        os.path.join(out, "phase3d_L1_per_forest.csv"), index=False)
    print("wrote", sorted(os.listdir(out)))


if __name__ == "__main__":
    main(sys.argv[1])
