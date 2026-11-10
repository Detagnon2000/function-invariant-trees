"""Evaluate H8 and H2′ exactly as pre-registered (notes/phase3b_prereg_H8.md). Writes results/h8_report.md."""
import json, os
import numpy as np, pandas as pd
from scipy import stats
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("FOREST_ZOO", os.path.join(HERE, "zoo_scaled"))
import data
import report_scaled as RS

EXPORTS = ["E1_treelite", "E2_onnx", "E3_xgboost"]
ALPHA = 0.05


def load(f):
    rows = []
    for l in open(f):
        try:
            rows.append(json.loads(l))
        except json.JSONDecodeError:
            pass
    return pd.DataFrame(rows).drop_duplicates(subset=["dataset", "model", "fold", "seed"], keep="last")


def select(df):
    out = [df]
    for star, a, b in (("M1*", "M1-MLP", "M1-GB"), ("M1h*", "M1h-MLP", "M1h-GB"), ("M4*", "M4-MLP", "M4-GB")):
        x = df[df.model.isin([a, b])]
        s = x.loc[x.groupby(["dataset", "fold", "seed"]).val_mae.idxmin()].copy(); s["chosen"] = s.model; s["model"] = star
        out.append(s)
    return pd.concat(out, ignore_index=True)


def onesided(fm, m, ds):
    x = fm.loc[(ds, m)].values; x = x[np.isfinite(x)]
    se = x.std(ddof=1) / np.sqrt(len(x))
    p = stats.t.sf(x.mean() / se, len(x) - 1) if se > 0 else (0.0 if x.mean() > 0 else 1.0)
    return x.mean(), p


def main():
    H = select(load(os.path.join(HERE, "results", "h8_within.jsonl")))
    cases = json.load(open(os.path.join(HERE, "results", "h8_cases.json")))
    agree = pd.read_csv(os.path.join(HERE, "results", "h8_export_agreement.csv"), index_col=0)
    dsets = [d for d in data.REAL if d in set(H.dataset)]
    L = ["# H8 (cross-format shift) and H2′ (post-hoc) — pre-registered evaluation\n",
         f"Datasets: {len(dsets)}; rows: {len(H)}\n", "## Export agreement (runtime vs sklearn; parse fidelity)\n", agree.T.to_string(),
         f"\nCase assignment (pre-registered rule): {cases}. Case (a) realised by: "
         f"{[e for e, c in cases.items() if c == 'a'] or 'NONE — case (a) not realised'}\n"]
    # reproduction check vs scaled study
    W = RS.load("within")
    m = H.merge(W[["dataset", "model", "fold", "seed", "mae"]], on=["dataset", "model", "fold", "seed"], suffixes=("", "_scaled"))
    L.append(f"Reproduction check (same model/dataset/fold/seed vs scaled study): n={len(m)}, max |ΔMAE| = {np.abs(m.mae - m.mae_scaled).max():.2e}, "
             f"mean |ΔMAE| = {np.abs(m.mae - m.mae_scaled).mean():.2e}\n")
    verdicts = {}
    for E in EXPORTS:
        H[f"d_{E}"] = H[f"mae_{E}"] - H.mae
        fm = H.groupby(["dataset", "model", "fold"])[f"d_{E}"].mean().unstack("fold")
        L.append(f"\n## H8 — export {E} (case {cases[E]})\n| dataset | " + " | ".join(f"ΔMAE {x}" for x in ["M1*", "M1h*", "M2a", "M4*", "M5"]) + " | baseline drift | invariant stable |")
        L.append("|---" * 8 + "|")
        nd = ns = 0; bug = []
        for ds in dsets:
            cells = []; pv = {}
            for x in ["M1*", "M1h*", "M2a", "M4*", "M5"]:
                mm, p = onesided(fm, x, ds); pv[x] = p; cells.append(f"{mm:+.5f} (p={p:.2g})")
                if cases[E] == "a" and x in ("M1*", "M1h*", "M2a") and np.nanmax(np.abs(fm.loc[(ds, x)].values)) > 1e-4:
                    bug.append((ds, x))
            drift = pv["M4*"] < ALPHA or pv["M5"] < ALPHA
            stable = all(pv[x] >= ALPHA for x in ("M1*", "M1h*", "M2a"))
            nd += drift; ns += stable
            L.append(f"| {ds} | " + " | ".join(cells) + f" | {drift} | {stable} |")
        v = "KILLED" if nd <= 5 else ("SUPPORTED" if (nd >= 10 and ns >= 10) else "INCONCLUSIVE")
        verdicts[E] = v
        L.append(f"\nbaseline drift on {nd}/{len(dsets)}; invariant stability on {ns}/{len(dsets)} → **H8[{E}] {v}**"
                 + (f"; BUG CONDITION: {bug}" if bug else ""))
        rel = H.groupby("model").apply(lambda h: (h[f'd_{E}'] / h.mae).mean())
        L.append("mean relative ΔMAE by model: " + json.dumps({k: round(float(v_), 5) for k, v_ in rel.items()}))
    for c in ("a", "b"):
        ex = [e for e in EXPORTS if cases[e] == c]
        L.append(f"\n**Case ({c})**: " + ("not realised" if not ex else "; ".join(f"{e}: {verdicts[e]}" for e in ex)))
    # H2′ (post-hoc)
    fmm = H.groupby(["dataset", "model", "fold"]).mae.mean().unstack("fold")
    L.append("\n## H2′ (POST-HOC; original H2 verdict KILLED stands): M1h* vs M4*, M5\n| dataset | M1h*−M4* | 95% CI | M4* within EB or better | M1h*−M5 CI hi<0 |\n|---|---|---|---|---|")
    keb = both = 0
    for ds in dsets:
        a = RS.paired(fmm, "M1h*", "M4*", ds); b = RS.paired(fmm, "M1h*", "M5", ds)
        eb = not a[2] < 0; keb += eb; both += (a[2] < 0 and b[2] < 0)
        L.append(f"| {ds} | {a[0]:+.4f} | [{a[1]:+.4f}, {a[2]:+.4f}] | {eb} | {b[2] < 0} |")
    v2 = "KILLED" if keb >= 10 else ("SUPPORTED" if both >= 10 else "NOT SUPPORTED")
    L.append(f"\nM4* within EB or better on {keb}/{len(dsets)}; M1h* beats both on {both}/{len(dsets)} → **H2′ (post-hoc) {v2}**")
    # also M1h* vs M1* (descriptive)
    w = sum(RS.paired(fmm, "M1h*", "M1*", ds)[2] < 0 for ds in dsets); l_ = sum(RS.paired(fmm, "M1h*", "M1*", ds)[1] > 0 for ds in dsets)
    L.append(f"Descriptive: M1h* significantly better than M1* on {w}/{len(dsets)}, worse on {l_}/{len(dsets)}")
    txt = "\n".join(L); open(os.path.join(HERE, "results", "h8_report.md"), "w").write(txt + "\n"); print(txt)


if __name__ == "__main__":
    main()
