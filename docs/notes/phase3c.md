# Phase 3c — H4″ learning curve and H9 genuine restructuring (results)

Date 2026-10-14. Pre-registration: preregistration/phase3c_prereg.md (commit c2926ef, before any run). Evaluation script:
experiments/report_phase3c.py (commit b5d9b8c, before any result), run unchanged → experiments/results/phase3c_report.md.
Earlier verdicts (H1–H8, H4′, H2′) are not changed by anything here. "M1h" = hard-vote leaf map with the tie rule.

Runs: 50/50 learning-curve rows (results/lc_h4.jsonl), 3,000/3,000 H9 rows (results/h9_within.jsonl; 15 datasets ×
5 folds × 5 seeds × 8 model rows). All steps exited rc=0; no tracebacks in the logs. Environment unchanged from Phase 3b
(conda env `forest`: Python 3.11.17, torch 2.14.1+cpu, scikit-learn 1.9.1, numpy 2.4.6); seeds as pre-registered.

## 1. Definitions used (from the pre-registration)
- **Reaches criterion** (H4″, per law): mean R²(M1h*) over 5 seeds at n = 2000 exceeds 0.95.
- **ΔMAE_R** (H9): MAE on pipeline-R restructured test forests (targets: their own accuracy) − MAE on the original
  test forests, models trained on original forests only; fold-level means.
- **Invariant advantage** (H9, per dataset): D_base − D_inv > 0, one-sided paired t over 5 fold means, α = 0.05, with
  D_inv = ΔMAE(M1*) and D_base = min(ΔMAE(M4*), ΔMAE(M5)).

## 2. H4″ — learning curve (pre-registered): **PARTIAL**

R² on 500 fixed test trees, mean ± sd [95% t-CI] over 5 seeds.

| law | n | M1h* | M1h-MLP | M1h-GB |
|---|---|---|---|---|
| syn_gmm5 | 120 | 0.483 ± 0.080 [0.383, 0.583] | 0.483 ± 0.080 | 0.569 ± 0.101 |
| syn_gmm5 | 250 | 0.670 ± 0.126 [0.514, 0.826] | 0.632 ± 0.111 | 0.765 ± 0.029 |
| syn_gmm5 | 500 | 0.767 ± 0.028 [0.732, 0.801] | 0.740 ± 0.036 | 0.826 ± 0.020 |
| syn_gmm5 | 1000 | 0.885 ± 0.037 [0.839, 0.931] | 0.835 ± 0.021 | 0.895 ± 0.017 |
| syn_gmm5 | 2000 | **0.909** ± 0.031 [0.871, 0.947] | 0.886 ± 0.008 | 0.940 ± 0.005 |
| syn_checker2 | 120 | 0.307 ± 0.265 [−0.023, 0.636] | 0.307 ± 0.265 | 0.254 ± 0.225 |
| syn_checker2 | 250 | 0.718 ± 0.053 [0.653, 0.784] | 0.718 ± 0.053 | 0.560 ± 0.061 |
| syn_checker2 | 500 | 0.833 ± 0.013 [0.817, 0.849] | 0.833 ± 0.013 | 0.724 ± 0.058 |
| syn_checker2 | 1000 | 0.911 ± 0.014 [0.893, 0.928] | 0.911 ± 0.014 | 0.861 ± 0.014 |
| syn_checker2 | 2000 | **0.962** ± 0.013 [0.945, 0.978] | 0.962 ± 0.013 | 0.907 ± 0.019 |

Oracle ceiling (true measures, tie rule): 0.986 / 0.996.

- **Verdict:** syn_checker2 reaches the criterion (0.962); syn_gmm5 does not (0.909). → **H4″ PARTIAL**.
- **Descriptive (pre-registered):** mean R² increases monotonically with n for both laws and every readout.
- **Readout selection:** validation picked MLP in 25/25 checker runs. On gmm5 it picked GB 2/5 times at n = 2000. The
  GB readout alone reaches 0.940 ± 0.005, still below 0.95. Not used to change the verdict (post-hoc).
- **Interpretation:**
  - H4′'s failure (best R² 0.409 / −0.015 at the Phase 3 training size) was mainly a sample-size effect, not a
    representational limit. With ~2000 training trees the hard-vote RCF predicts exact single-tree accuracy with
    R² 0.91–0.96, against an oracle ceiling of 0.99–1.0.
  - Whether gmm5 (d = 5) would cross 0.95 with more data is UNSURE. The curve flattens: +0.024 from n = 1000 to 2000.
  - Label: empirical, pre-registered.

## 3. H9 — genuine restructuring (pre-registered)

### 3.1 Functional agreement of the pipelines
Per forest, on the dataset's test inputs (float32-cast), pooled over 4,950 forests.

| | R1 prune (ccp 0.005) | R2 leaf-merge (\|Δp₁\| ≤ 0.1) | R3 born-again tree |
|---|---|---|---|
| forests changed | 64.1% | 38.5% | 95.8% |
| class predictions changed (mean / max) | 1.34% / 58.0% | 0.11% / 58.0% | 2.25% / 34.6% |
| mean \|Δp₁\| | 0.0158 | 0.0017 | 0.0162 |
| test accuracy change (mean / mean \|·\|) | +0.0013 / 0.0044 | −0.00003 / 0.0005 | −0.0013 / 0.0043 |
| total nodes, new / original | 0.56 | 0.97 | 2.27 (and T → 1) |

All three pipelines nearly preserve the function. R1 and R2 also nearly preserve the syntax (same trees, fewer
nodes). R3 replaces the whole forest by one deep regression tree: a large syntactic change with a small functional one.

Note: on magic_telescope, the evaluator reproduces the stored original accuracies to within 0.0004 (0 elsewhere).
Cause resolved 2026-10-14 (methods_details.md §3): one forest (magic_telescope_0080) has 2 test points where sklearn's separately averaged p₀ = 0.49999999999999994 < p₁ = 0.5 gives class 1, while the evaluator's p₁ > 0.5 rule gives class 0. Correction
(2026-10-14): the earlier sentence here claimed both target sets come from the same evaluator. That is wrong. In
H9, original targets are the stored sklearn accuracies, while restructured targets come from the `p₁ > 0.5`
evaluator. The two conventions differ only for that one forest, by 0.0004 on its target, which is negligible
against fold-level ΔMAEs of order 10⁻³–10⁻².

### 3.2 Verdicts

| pipeline | invariant advantage (M1*) | verdict | secondary: M1h* / M2a |
|---|---|---|---|
| R1 cost-complexity pruning | 1/15 | **KILLED** | 0/15, 1/15 |
| R2 leaf-merging compression | 0/15 | **KILLED** | 0/15, 0/15 |
| R3 born-again single tree | 13/15 (not: blood_transfusion p = 0.29, phoneme p = 0.12) | **SUPPORTED** | 12/15, 12/15 |

Mean relative ΔMAE (ΔMAE / MAE, all runs):

| model | R1 | R2 | R3 |
|---|---|---|---|
| M1* | −3.0% | +0.2% | −0.8% |
| M1h* | −2.8% | +0.5% | −2.9% |
| M2a | −4.9% | +0.2% | −1.4% |
| M4* | −0.9% | +0.2% | **+46.8%** |
| M5 | −4.6% | −0.4% | **+69.1%** |

Per-dataset tables with p-values: results/phase3c_report.md.

- **Secondary target** (original forest's accuracy), mean ΔMAE:
  - R1 and R2: |ΔMAE| ≤ 0.0011 for all models.
  - R3: M1* −0.0001 and M1h* −0.0007; M4* +0.0200 and M5 +0.0259.

### 3.3 Interpretation
- **R1, R2 killed.** Pruning and leaf merging leave the forests syntactically close to the originals. Neither
  baseline degrades (all models' fold-mean ΔMAE are within ±0.006; several improve slightly — UNSURE why, perhaps pruned targets are easier to
  predict). So there is nothing for invariance to protect against. This is the same mechanism as K8: realistic
  structure-preserving transformations do not move the hand-crafted or unconstrained baselines.
- **R3 supported.** Born-again distillation changes exactly what M4 reads (number of trees, depth, leaf counts, leaf
  purity) and what M5 reads (the tree syntax). It changes the function only by ~2% of class predictions. The baselines
  degrade by +47% / +69% relative MAE; the invariant models do not degrade.
  - Post-hoc descriptive, no test: mean MAE on born-again forests is M1* 0.039, M1h* 0.036, M4* 0.061, M5 0.068.
    M1* has lower absolute MAE than both baselines on 14/15 datasets after restructuring, against 10/15 (point
    estimates) on the original forests.
- **Scope of the positive result.** H9[R3] is the first *real* pipeline in this project where invariance matters
  (H7 was synthetic; H8 and R1/R2 were not). It needs a model-replacing transformation that alters ensemble-level
  syntax: the number of trees, regression vs classification leaves, depth. The prediction "a learner that reads only
  the function is unaffected by function-preserving changes of syntax" follows directly from invariance (PROVED
  (paper), Phase 2 RC1–RC3; Lean RC1). The experiment confirms it holds approximately when the function changes
  slightly, and that the baselines do not have it.
- **G3.** H9[R3] is equally easy to state and predict without category theory: "features computed from the
  input–output function are robust to re-encodings of that function". It is not a categorical contribution. The
  categorical part (Phase 2: invariant layers = T_B-algebra homs = finitely additive measures) determined the
  architecture, but not this experiment's logic.

## 4. Summary of Phase 3c verdicts
- **H4″:** PARTIAL (checker2 0.962 > 0.95; gmm5 0.909).
- **H9:**
  - R1 pruning: KILLED (1/15), recorded in K9.
  - R2 leaf-merge: KILLED (0/15), recorded in K9.
  - R3 born-again: SUPPORTED (13/15).
- **Tie rule:** folded in, documented (architecture.md); no separate study.

## 5. Incident log
- 2026-10-13 13:34: the first launch (4 detached workers, setsid/nohup) died ~2 min after start with no Python
  error. The likely cause is that the workers were killed together with the parent shell (details in preregistration/DEVIATIONS.md). Completed
  restructure outputs (breast_cancer, spambase) were verified intact and kept.
- 2026-10-13 16:32: relaunched inside tmux session `p3c` with 2 resumable workers.
  - Restructure finished 16:41; learning curve 17:48.
  - H9 finished 2026-10-14 03:22 (worker B) and 04:00 (worker A).
  - All rc=0; peak RSS ~0.8 GB per worker.

Phase 3c complete. No new experiments follow; the next step is writing.

## 6. Post-hoc clarifications (2026-10-14, from existing code and results; no new experiments)

### 6.1 What pipeline R3 actually is
- **Construction** (experiments/restructure.py, as pre-registered):
  - **Distillation inputs** X_s: up to 2,000 pool rows (random permutation, seed 0), plus 2,000 synthetic rows, each
    feature drawn independently from that feature's pool values (seed 0). The synthetic rows are "100% smearing" in
    Breiman–Shang's terms; they break all dependence between features.
  - **Labels:** the original forest's soft prediction p₁(x) = `predict_proba(X_s)[:, 1]`, i.e. the average over trees
    of the leaf class frequencies.
  - **Fit:** `DecisionTreeRegressor(min_samples_leaf=5, random_state=0)`, squared-error criterion, no depth limit,
    no pruning. Median 109 leaves, max 654.
  - **Leaves:** regression values v = the mean of p₁ over the distillation rows in the leaf, stored as (1 − v, v).
    They are averaged soft probabilities, not class labels and not the forest's probability vector at any one point.
    The class is p₁ > 0.5.
- **Not Vidal & Schiffer's exact born-again tree.** Vidal & Schiffer, "Born-Again Tree Ensembles", ICML 2020, PMLR
  119:9743–9753 [verified on proceedings.mlr.press] build, by dynamic programming, a minimum-size tree that reproduces
  the ensemble's decision on the entire feature space. R3 is an approximate, sample-based distillation, and its
  regression leaves differ from that setting.
- **Only loosely Breiman–Shang-style.** Breiman & Shang, "Born again trees", University of California, Berkeley
  (Statistics Dept. / School of Public Health) technical report [title, authors, affiliation verified from the PDF;
  year 1996 and report number UNVERIFIED]. They generate data by partial smearing of training points (25–50%), label
  it with the ensemble's prediction, then grow and prune a tree. R3 differs: it uses full independent smearing plus
  raw pool rows, regresses on p₁, and does not prune. "Born-again" in Phase 3c means this specific approximate
  distillation.

### 6.2 Why 2.25% of class predictions change
Diagnostic: stored forests evaluated on the float32-cast test inputs of all 15 datasets; 7.9 M (forest, point) pairs;
pooled change rate 2.30% (the 2.25% in §3.1 is the mean of per-forest rates).
- **Changes concentrate at the decision boundary.**

  | \|p₁ − 0.5\| | share of points | change rate | share of all changes |
  |---|---|---|---|
  | < 0.02 | 4.5% | 14.2% | 28% |
  | 0.02–0.05 | 6.7% | 7.1% | 21% |
  | 0.05–0.10 | 12.0% | 3.9% | 20% |
  | 0.10–0.20 | 20.9% | 2.0% | 19% |
  | ≥ 0.20 | 55.9% | 0.5% | 12% |

  Mechanism: each leaf averages p₁ over at least 5 distillation rows, which pulls values near 0.5 across the threshold.
- **Approximation away from the sample.** The tree is fitted on 4,000 points, not the whole space, and half of them
  ignore feature dependence. Test points falling in cells the sample covers poorly inherit the leaf average of
  dissimilar points: this is the 12% of changes at points where the forest is confident.
- **Exact forest ties** (p₁ = 0.5, class 0 under p₁ > 0.5): 0.7% of points, 3.9% of changes.
- The R3 tree is never claimed to be functionally equivalent. H9 measures robustness when the function changes
  slightly. The targets are the restructured forest's own accuracy, so the class changes are counted correctly in
  the targets.

### 6.3 Multiplicity correction (results/stats_corrected.md; POST-HOC)
- **Test used throughout:** paired Student t-test on the 5 fold-level means (each the mean of 5 seeds, df = 4).
  - H2 and H2′: two-sided, read through the 95% t-interval.
  - H7, H8 and H9: one-sided.
- **Correction:** none was pre-registered. Holm–Bonferroni across the 15 datasets, per comparison:

  | comparison | recorded | after Holm | pre-registered rule applied to Holm counts |
  |---|---|---|---|
  | H2 | KILLED (13/15 within EB) | 15/15 within EB | KILLED |
  | H2′ (post-hoc) | NOT SUPPORTED (8/15) | 12/15 | KILLED |
  | H7 | NOT KILLED (13/15 drift) | 6/15 | NOT KILLED |
  | H9[R1] | KILLED (1/15) | 0/15 | KILLED |
  | H9[R2] | KILLED (0/15) | 0/15 | KILLED |
  | H9[R3] | SUPPORTED (13/15) | **4/15** | **KILLED** |

- **Effect sizes for H9[R3].** D_base − D_inv point estimates are positive on 15/15 datasets.
  - Mean differences range from +0.0015 to +0.0227 MAE, i.e. +5% to +79% of the best baseline's MAE.
  - d_z ranges from 0.27 to 5.2.
  - Only 3 Bonferroni-simultaneous CIs exclude 0 (mammography, banknote, kc1).
- **Reading.** The negative verdicts (H2, H2′, H9[R1], H9[R2]) only get stronger. H7 survives. The H9[R3] SUPPORTED
  verdict does not survive a per-dataset Holm correction. With 5 folds (df = 4), a dataset needs p < 0.0033 to
  survive, and the per-dataset test has little power. The effect is consistent in sign and large, but at the
  per-dataset level the evidence is weaker than "13/15" suggests.
- The pre-registered verdict is recorded as SUPPORTED and is not changed. Every summary of H9[R3] must carry this
  qualification.
