"""Forest → distilled tree (pipeline R3) change on test inputs, per dataset (paper Table tab:distill).
Reads the per-forest statistics stored in restructure/<ds>.pkl by restructure.py; trains nothing.
Usage: python r3_prob_change.py [OUT_CSV]   (default results/r3_prob_change.csv)"""
import glob, os, pickle, sys
import pandas as pd
import data

HERE = os.path.dirname(os.path.abspath(__file__))


def main(out):
    rows = []
    for p in sorted(glob.glob(os.path.join(HERE, "restructure", "*.pkl"))):
        ds = os.path.basename(p)[:-4]
        S = pd.DataFrame([s for s in pickle.load(open(p, "rb"))["stats"] if s["pipeline"] == "R3_bornagain"])
        rows.append(dict(dataset=ds, n=len(S),
                         mean_abs_dp_mean=S.mean_abs_dp.mean(), mean_abs_dp_median=S.mean_abs_dp.median(),
                         mean_abs_dp_max=S.mean_abs_dp.max(), max_abs_dp_median=S.max_abs_dp.median(),
                         max_abs_dp_max=S.max_abs_dp.max(), class_changed_mean=S.frac_class_changed.mean(),
                         acc_change_abs_mean=(S.acc_new - S.acc_orig).abs().mean()))
    T = pd.DataFrame(rows)
    T["order"] = T.dataset.map({d: i for i, d in enumerate(data.REAL)})
    T.sort_values("order").drop(columns="order").to_csv(out, index=False)
    print("wrote", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "results", "r3_prob_change.csv"))
