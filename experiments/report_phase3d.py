"""Evaluate Phase 3d exactly as pre-registered (notes/phase3d_prereg.md). Writes results/phase3d_report.md."""
import glob, json, os, pickle
import numpy as np, pandas as pd
from scipy import stats
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("FOREST_ZOO", os.path.join(HERE, "zoo_scaled"))
import data
from report_h8 import load, select

RES = os.path.join(HERE, "results"); ALPHA = 0.05; RHO_MAX = 0.25; NDS = 15
SUP_MIN, KILL_MAX = 12, 7          # sign-test region: ≥12/15 positive ⇔ one-sided binomial p < 0.05
REPRO_EXACT, REPRO_FLAG = 1e-9, 1e-6


# ------------------------------------------------------------------ statistics (fixed)
def nb(x, ratio, sided):
    """Nadeau & Bengio (2003) corrected resampled t-test on J fold-level paired differences x.
    var correction (1/J + n_test/n_train); df = J − 1. sided: 'greater' (H1: mean > 0) or 'two'."""
    x = np.asarray(x, float); J = len(x); m = x.mean(); v = x.var(ddof=1)
    se = np.sqrt((1 / J + ratio) * v)
    if not se > 0:
        p = (0.0 if m > 0 else 1.0) if sided == "greater" else (1.0 if m == 0 else 0.0)
        return m, m, m, p
    T = m / se; q = stats.t.ppf(0.975, J - 1)
    p = stats.t.sf(T, J - 1) if sided == "greater" else 2 * stats.t.sf(abs(T), J - 1)
    return m, m - q * se, m + q * se, p


def holm(p):
    p = np.asarray(p, float); o = np.argsort(p); adj = np.empty(len(p)); run = 0.0
    for r, i in enumerate(o):
        run = max(run, (len(p) - r) * p[i]); adj[i] = min(run, 1.0)
    return adj


def sign_p(k, n):
    return float(stats.binom.sf(k - 1, n, 0.5))


def verdict_sign(k):
    return "SUPPORTED" if k >= SUP_MIN else ("KILLED" if k <= KILL_MAX else "INCONCLUSIVE")


def fold_means(df, col):
    return df.groupby(["dataset", "model", "fold"])[col].mean().unstack("fold")


def comparison(L, title, diff_by_ds, ratio, sided, dsets):
    """diff_by_ds: {ds: 5 fold-level differences}. Positive = hypothesis direction (for 'greater')."""
    R = {ds: nb(diff_by_ds[ds], ratio, sided) for ds in dsets}
    padj = holm([R[ds][3] for ds in dsets])
    L.append(f"\n### {title}\n| dataset | mean diff | 95% CI (N&B) | p (N&B) | p Holm | positive | Holm-significant |\n|---|---|---|---|---|---|---|")
    kpos = ksig = 0
    for ds, pa in zip(dsets, padj):
        m, lo, hi, p = R[ds]; pos = m > 0; sig = pa < ALPHA and (m > 0 if sided == "greater" else True)
        kpos += pos; ksig += sig
        L.append(f"| {ds} | {m:+.5f} | [{lo:+.5f}, {hi:+.5f}] | {p:.3g} | {pa:.3g} | {pos} | {sig} |")
    L.append(f"\npositive on {kpos}/{len(dsets)} (one-sided sign test p = {sign_p(kpos, len(dsets)):.3g}); "
             f"Holm-significant (N&B) on {ksig}/{len(dsets)}")
    return kpos, ksig, R


def main():
    L = ["# Phase 3d — pre-registered evaluation\n"]
    H9 = select(load(os.path.join(RES, "h9_within.jsonl")))
    dsets = [d for d in data.REAL if d in set(H9.dataset)]
    ratio = float((H9.n_test / H9.n_train).mean())
    L.append(f"N&B ratio n_test/n_train = {ratio:.4f} (J = 5 fold-level means per dataset)\n")
    summary = {}

    # ---------------- R0 reproduction
    S = load(os.path.join(RES, "p3d_stab_rows.jsonl"))
    cols = [c for c in S.columns if c.startswith("mae")]
    m = S.merge(H9[H9.seed == 0], on=["dataset", "model", "fold", "seed"], suffixes=("", "_h9"))
    diffs = {c: float(np.abs(m[c] - m[c + "_h9"]).max()) for c in cols if c + "_h9" in m}
    worst = max(diffs.values()) if diffs else float("nan")
    repro = "EXACT" if worst <= REPRO_EXACT else ("APPROXIMATE" if worst <= REPRO_FLAG else "NOT REPRODUCED")
    L.append(f"## R0 reproduction of stored H9 runs (seed 0, M1/M1h MLP+GB, {len(m)} rows matched of {len(S)})\n"
             f"max |Δ| per column: {json.dumps({k: float(f'{v:.3g}') for k, v in diffs.items()})} → **{repro}**\n")
    summary["R0"] = repro

    # ---------------- H10 stability
    St = pd.DataFrame([s for p in sorted(glob.glob(os.path.join(HERE, "restructure", "*.pkl")))
                       for s in pickle.load(open(p, "rb"))["stats"] if s["pipeline"] == "R3_bornagain"])
    St["dataset"] = St.id.str.rsplit("_", n=1).str[0]
    fl1 = os.path.join(RES, "p3d_l1.jsonl"); rows = []
    for l in (open(fl1) if os.path.exists(fl1) else []):
        try:
            rows.append(json.loads(l))
        except json.JSONDecodeError:
            pass
    L1 = pd.DataFrame(rows).drop_duplicates(subset=["dataset", "id"], keep="last") if rows else pd.DataFrame()
    stab = {}
    explo = []
    for model in ("M1", "M1h"):
        L.append(f"\n## H10 stability — {model}* (seed 0, folds 0–4; readout chosen on validation)\n"
                 "| dataset | ρ_z (median ‖Δz‖ / median pairwise ‖z−z′‖) | ρ_ŷ (mean \\|Δŷ\\| / sd ŷ) | stable | mean ‖Δz‖ | mean \\|Δŷ\\| | target change mean \\|Δt\\| / sd t | tracking mean \\|Δŷ − Δt\\| |\n|---|---|---|---|---|---|---|---|")
        k = 0
        for ds in dsets:
            rz, ry, nz, ny, rt, tr = [], [], [], [], [], []
            for f in range(5):
                p = os.path.join(RES, "p3d_stab", f"{ds}_{model}_f{f}.npz")
                if not os.path.exists(p):
                    continue
                Z = np.load(p); star = "mlp" if Z["val_mlp"] <= Z["val_gb"] else "gb"
                yF, yG = Z[f"yF_{star}"], Z[f"yG_{star}"]; zF, zG = Z["zF"], Z["zG"]
                dz = np.linalg.norm(zG - zF, axis=1)
                iu = np.triu_indices(len(zF), 1); pair = np.linalg.norm(zF[:, None] - zF[None], axis=-1)[iu]
                rz.append(np.median(dz) / max(np.median(pair), 1e-12)); ry.append(np.mean(np.abs(yG - yF)) / max(np.std(yF, ddof=1), 1e-12))
                nz.append(dz.mean()); ny.append(np.abs(yG - yF).mean())
                rt.append(np.mean(np.abs(Z["tG"] - Z["tF"])) / max(np.std(Z["tF"], ddof=1), 1e-12))
                tr.append(np.mean(np.abs((yG - yF) - (Z["tG"] - Z["tF"]))))
                if model == "M1":
                    explo.append(pd.DataFrame(dict(dataset=ds, fold=f, id=Z["ids"], dz=dz, dy=np.abs(yG - yF))))
            if len(rz) < 5:
                L.append(f"| {ds} | missing folds ({len(rz)}/5) | | | | | | |"); continue
            ok = np.mean(rz) < RHO_MAX and np.mean(ry) < RHO_MAX; k += ok
            stab[(model, ds)] = (np.mean(rz), np.mean(ry))
            L.append(f"| {ds} | {np.mean(rz):.3f} | {np.mean(ry):.3f} | {ok} | {np.mean(nz):.4f} | {np.mean(ny):.5f} | {np.mean(rt):.3f} | {np.mean(tr):.5f} |")
        v = verdict_sign(k).replace("INCONCLUSIVE", "PARTIAL")
        L.append(f"\nstable (ρ_z < {RHO_MAX} and ρ_ŷ < {RHO_MAX}) on {k}/{len(dsets)} → **H10[{model}*] {v}**"
                 + (" (primary)" if model == "M1" else " (secondary)"))
        summary[f"H10[{model}*]"] = f"{v} ({k}/{len(dsets)})"

    # L1 table
    if not L1.empty:
        L.append("\n### L1 change of class-1 probability, distilled tree vs forest (per forest, then mean over forests)\n"
                 "| dataset | forests | exact | under M1 measures: mean over j | max over j | under M1h measures: mean over j | empirical test inputs (stored) | mean ‖Δz‖ (M1) |\n|---|---|---|---|---|---|---|---|")
        for ds in dsets:
            g = L1[L1.dataset == ds]
            if g.empty:
                continue
            a1 = np.stack(g.L1_M1.values); ah = np.stack(g.L1_M1h.values)
            emp = St[St.dataset == ds].mean_abs_dp.mean()
            dzm = np.mean([np.linalg.norm(np.load(p)["zG"] - np.load(p)["zF"], axis=1).mean()
                           for p in glob.glob(os.path.join(RES, "p3d_stab", f"{ds}_M1_f*.npz"))])
            L.append(f"| {ds} | {len(g)} | {(g.method == 'exact').mean():.2f} | {a1.mean():.4f} | {a1.mean(0).max():.4f} | {ah.mean():.4f} | {emp:.4f} | {dzm:.4f} |")
        ex = L1[L1.method == "exact"]
        if "mass_M1" in ex and len(ex):
            ms = np.stack(ex.mass_M1.values)
            L.append(f"\nExact rows: total mass per measure in [{ms.min():.6f}, {ms.max():.6f}] (should be 1).")
        if "mc_check_M1" in L1:
            c = L1.dropna(subset=["mc_check_M1"]) if L1.mc_check_M1.isna().any() else L1
            c = c[c.mc_check_M1.apply(lambda v: isinstance(v, list))]
            if len(c):
                dd = np.abs(np.stack(c.mc_check_M1.values) - np.stack(c.L1_M1.values))
                L.append(f"MC-vs-exact validation on {len(c)} forests × 16 measures: mean |diff| {dd.mean():.2e}, max {dd.max():.2e} (MC n = 2048).")
        # inequality |Δz_{j,1}| ≤ L1_j for M1 (exact rows)
        viol = []; nchk = 0
        for (ds, f), g in ex.groupby(["dataset", "fold"]):
            p = os.path.join(RES, "p3d_stab", f"{ds}_M1_f{f}.npz")
            if not os.path.exists(p):
                continue
            Z = np.load(p); pos = {fid: i for i, fid in enumerate(Z["ids"])}
            for _, r in g.iterrows():
                i = pos[r.id]; dz1 = np.abs(Z["zG"][i] - Z["zF"][i]).reshape(16, 2)[:, 1]
                viol.append(float((dz1 - np.array(r.L1_M1)).max())); nchk += 1
        if nchk:
            L.append(f"Check |Δz_(j,1)| ≤ L1_j (M1, exact rows, {nchk} forests): max excess {max(viol):.2e} (float32 z; tolerance 1e-5).")
        # exploratory correlations
        if explo:
            E = pd.concat(explo).merge(L1[["dataset", "id", "L1_M1"]], on=["dataset", "id"], how="left")
            E["l1m"] = E.L1_M1.apply(lambda v: float(np.mean(v)) if isinstance(v, list) else np.nan)
            r1 = stats.spearmanr(E.dz, E.dy).statistic; r2 = stats.spearmanr(E.l1m, E.dz, nan_policy="omit").statistic
            L.append(f"\nEXPLORATORY (pooled over forests): Spearman(‖Δz‖, |Δŷ|) = {r1:.3f}; Spearman(mean_j L1_j, ‖Δz‖) = {r2:.3f}.")

    # ---------------- H11, H12 and accuracy on originals
    P = load(os.path.join(RES, "p3d_runs.jsonl"))
    pil = json.load(open(os.path.join(RES, "p3d_pilot.json")))
    M2 = P[P.model.str.startswith("M2L") & (P.s_rel == pil["s_rel"])].copy()
    CT = P[P.model.str.startswith(("M4D", "M5D"))].copy()
    out = []
    for star, a, b, D in (("M2L*", "M2L-MLP", "M2L-GB", M2), ("M4D*", "M4D-MLP", "M4D-GB", CT)):
        x = D[D.model.isin([a, b])]
        s = x.loc[x.groupby(["dataset", "fold", "seed"]).val_mae.idxmin()].copy(); s["model"] = star; out.append(s)
    out.append(CT[CT.model == "M5D"])
    N = pd.concat(out, ignore_index=True)
    L.append(f"\n## M2L training check (pilot s_rel = {pil['s_rel']}, pilot passed = {pil['passed']})\n"
             f"runs: {len(M2) // 2}; M2L-MLP val MAE < constant on {(M2[M2.model == 'M2L-MLP'].val_mae < M2[M2.model == 'M2L-MLP'].val_mae_const).mean():.2f} of runs; "
             f"mean probe movement {M2.probe_move.mean():.3g}; params M2L/M1 = "
             f"{M2.groupby('dataset').n_params.first().div(H9[H9.model == 'M1-MLP'].groupby('dataset').n_params.first()).round(3).to_dict()}")
    A = pd.concat([H9[H9.model.isin(["M1*", "M4*", "M5"])][["dataset", "model", "fold", "seed", "mae", "mae_R3_bornagain"]]
                   .rename(columns={"mae_R3_bornagain": "mae_R3"}), N[["dataset", "model", "fold", "seed", "mae", "mae_R3"]]])
    A["dR3"] = A.mae_R3 - A.mae
    fd = fold_means(A, "dR3"); fm = fold_means(A, "mae")
    get = lambda F, ds, mdl: F.loc[(ds, mdl)].values

    L.append("\n## H11: invariant model (M1*) vs learned probes (M2L*) under distillation; diff = ΔMAE(M2L*) − ΔMAE(M1*)")
    k11, s11, _ = comparison(L, "H11", {ds: get(fd, ds, "M2L*") - get(fd, ds, "M1*") for ds in dsets}, ratio, "greater", dsets)
    summary["H11"] = f"{verdict_sign(k11)} (positive {k11}/15, Holm-significant {s11}/15)"
    L.append(f"**H11 {summary['H11']}**")

    L.append("\n## H12: invariant model (M1*) vs matched controls; diff = min(ΔMAE(M4D*), ΔMAE(M5D)) − ΔMAE(M1*)")
    k12, s12, _ = comparison(L, "H12", {ds: np.minimum(get(fd, ds, "M4D*"), get(fd, ds, "M5D")) - get(fd, ds, "M1*") for ds in dsets}, ratio, "greater", dsets)
    summary["H12"] = f"{verdict_sign(k12)} (positive {k12}/15, Holm-significant {s12}/15)"
    L.append(f"**H12 {summary['H12']}**")
    L.append("\nDescriptive: mean relative ΔMAE_R3 (ΔMAE / MAE) by model: " +
             json.dumps({mm: round(float((g.dR3 / g.mae).mean()), 4) for mm, g in A.groupby("model")}))
    L.append("Descriptive: mean MAE on original forests by model: " + json.dumps({mm: round(float(g.mae.mean()), 5) for mm, g in A.groupby("model")}))

    L.append("\n## Accuracy prediction on ORIGINAL forests (pre-registered as secondary; no verdict); diff = MAE(M2L*) − MAE(other), negative = M2L* better")
    for other in ("M1*", "M4*"):
        _, ks, R = comparison(L, f"M2L* − {other}", {ds: get(fm, ds, "M2L*") - get(fm, ds, other) for ds in dsets}, ratio, "two", dsets)
        better = sum(R[ds][0] < 0 for ds in dsets)
        L.append(f"M2L* lower MAE than {other} on {better}/15 (sign); two-sided Holm-significant differences {ks}/15")

    L.append("\n## Summary\n" + "\n".join(f"- {k}: {v}" for k, v in summary.items()))
    txt = "\n".join(L); open(os.path.join(RES, "phase3d_report.md"), "w").write(txt + "\n"); print(txt)


if __name__ == "__main__":
    main()
