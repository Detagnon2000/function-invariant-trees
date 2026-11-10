# Phase 3 — Pre-registration for the scaled study (fixed before running)

Committed 2026-10-08, before any scaled run. Hypotheses H1–H6 are taken verbatim from `phase3_plan.md` §5. This file
adds only (a) operational definitions where the plan was silent, as decided by the human after the pilot, and (b) the
new hypothesis H7. Any deviation during the run will be logged in LOG.md and reported; nothing here is to be
edited after results are seen.

## 1. Datasets (fixed)

**Real, binary, 15.** All loaded from OpenML (id, version 1) except WDBC, which uses sklearn's copy (same data as
OpenML 1510, kept from the pilot).
Biomedical (8):
| Dataset | Source | n | Note |
|---|---|---|---|
| breast_cancer (WDBC) | sklearn | 569 | |
| diabetes (Pima) | OpenML 37 | 768 | |
| heart_statlog | OpenML 53 | 270 | kept on request; high noise floor, reported |
| ilpd (liver) | OpenML 1480 | 583 | |
| blood_transfusion | OpenML 1464 | 748 | |
| mammography | OpenML 310 | 11183 | 2.3% minority |
| eeg_eye_state | OpenML 1471 | 14980 | |
| sick (thyroid) | OpenML 38 | 3772 | categorical + missing |

Other, ≥ 1000 rows (7):
| Dataset | Source | n |
|---|---|---|
| spambase | OpenML 44 | 4601 |
| banknote | OpenML 1462 | 1372 |
| credit_g | OpenML 31 | 1000 |
| magic_telescope | OpenML 1120 | 19020 |
| phoneme | OpenML 1489 | 5404 |
| kc1 | OpenML 1067 | 2109 |
| ozone_8hr | OpenML 1487 | 2534 |

Preprocessing:
- Categorical features are ordinal-encoded (category codes).
- Missing values are imputed with the pool median.
- Test split: 40% of rows, capped at 5000 rows (seed 0); the rest is the pool.

**Synthetic (T3/H4 only), 2.** Both have exact accuracies available via the true law (phase2 Prop A).
- `syn_gmm5`: d = 5, two classes, each a mixture of 2 diagonal Gaussians.
- `syn_checker2`: d = 2, uniform X on [0,1]², 4×4 checkerboard, 10% label flips.

## 2. Zoo
- **Real datasets:** 330 forests each (≈ 4950 in total). Same grid as the pilot, except
  subsample ∈ {50, 100, 200, 500}, to bound tree size on large datasets.
- **Synthetic:** 200 single trees (DT) each.
- Forest-only inputs as in the pilot (structure + leaf class-probability vectors; no n_node_samples).

## 3. Models
- **Feature-set × readout 2×2 (decision 1):**
  - {M1 features `z(F)` (learned measures), M4 hand-crafted features} × {gradient boosting (GB), MLP}.
  - M1-MLP is trained end-to-end. M1-GB fits GB on the `z` of the trained M1 (same fold/seed).
  - M4-MLP uses the same torch MLP readout and training protocol as M1 (LayerNorm + 2×64 GELU, AdamW, early
    stopping on validation).
  - All GB fits use training forests only; validation forests are used for early stopping (MLP) and for readout
    selection.
- **Other models:**
  - M1nl, the non-linear ablation (MLP readout);
  - M5 Tree-RNN and **M5aug**, the same model trained on random exact rewrites: each epoch, each training forest is
    replaced by one of 2 pre-generated rewritten copies with probability 2/3;
  - M2a, 64 data-free random probes in the training-threshold range, GB readout;
  - **M2c**, 64 probes of which 32 are generalised points: coordinates set to observed thresholds `c`, to
    `nextafter(c, +∞)` (the `c⁺` point in floating point), or to `±∞`; GB readout;
  - M2b (data track), 64 unlabelled pool points, GB readout.
- **Cross-dataset (forest-only):**
  - models: M1x, M5x, M4x-GB, M4x-MLP;
  - training forests per held-out fold: 100 per training dataset;
  - targets: accuracy minus the training dataset's mean.

## 4. Protocol and statistics (decisions 2–3 and approvals)
- Within-dataset: 5 group-folds × 5 seeds. **The unit of inference is the fold-level mean over seeds (n = 5 per
  dataset).**
- Per-dataset comparison of A vs B: paired t-test on the 5 fold-level mean MAEs (two-sided, α = 0.05) and its 95%
  t-interval. "Within error bars" means that interval contains 0.
- Cross-dataset:
  - per held-out dataset: MAE after centring predictions and targets by their own means within that dataset, and
    Spearman ρ within that dataset;
  - mean ± sd over 5 seeds per held-out dataset;
  - aggregate across the 15 datasets: Wilcoxon over the per-dataset seed-means.
- Noise floor reported per dataset: the expected MAE from test-set sampling alone.
- Rewrite coverage reported: the fraction of test forests to which each rewrite type applied.

## 5. Hypotheses (H1–H6 verbatim from the plan; operationalisation in brackets)

- **H1 (sanity).** M1/M2 have exactly zero invariance error on T2 positives; M5 does not, and M5+aug reduces it.
  Failure means a bug.
  [Decision 2: "zero" means max relative invariance error ≤ 1e-4 for M1 and ≤ 1e-12 for M2 (numpy float64). In
  addition, M1 is re-evaluated in float64 on fold 0, seed 0 of every dataset; there the error must be ≤ 1e-9.
  "M5+aug reduces it": mean tree-wise invariance error of M5aug < M5, on ≥ 2/3 of datasets.]
- **H2.** T1 within-dataset: M1 beats M4 and M5 on MAE on ≥ 2/3 of datasets.
  **Kill:** if M4 (hand-crafted) is within error bars of or better than M1 on ≥ 2/3 of datasets, record in
  KILLED.md: "functional invariance does not help accuracy prediction at this scale".
  [With the 2×2: the **primary** comparison is M1* vs M4*. Each feature set uses the readout (GB or MLP) chosen
  per (dataset, fold, seed) by **validation** MAE. "≥ 2/3 of datasets" = ≥ 10 of 15. All four cells and the
  matched-readout comparisons (M1-GB vs M4-GB, M1-MLP vs M4-MLP) are reported as secondary.]
- **H3.** M2b, the prediction vector on training inputs, is the strongest baseline in the "with training info"
  track. Any M1 advantage must be shown against it; if M2b ≥ M1, record it.
  [Compare M2b vs M1* per dataset, as in H2.]
- **H4 (T3).** M1 reaches R² > 0.95 on single-tree accuracy for synthetic P with J ≥ the number of mixture
  components. If not, the measure family is inadequate; investigate before real data.
  [Targets are exact accuracies from the true law. J ∈ {16, 64}; R² is the mean over fold-level means.]
- **H5.** M1 beats M1nl on forests with T ≥ 3. This tests whether forest-level linearity (P3) matters empirically;
  if not, record it.
  [MAE restricted to test forests with ≥ 3 trees; paired fold-level test; "beats" = significantly better on
  ≥ 2/3 of datasets.]
- **H6.** c⁺/±∞ probes (M2c) give no measurable gain. Expected; a gain would be surprising and worth investigating.
  [M2c vs M2a; "gain" = M2c significantly better on ≥ 1/3 of datasets.]

### H7 (new; syntactic shift)
**Setup.** All within-dataset models are trained on the standard (unaltered) training forests. They are tested on
the same test forests (original) and on two functionally equivalent shifted versions, generated once per
(dataset, fold) with a fixed seed and shared by all models:
- **S1 (rewritten):** a chain of 8 exact tree-wise rewrites (idempotent splits; implied splits with unreachable
  junk subtrees), one cross-tree transfer where applicable, tree reordering, and with probability 0.3 duplication
  of all trees;
- **S2 (compressed):** repeated merging of sibling leaves with identical values, `node(a, ℓ, ℓ) → ℓ`.
  "Other libraries" was judged infeasible within scope and is not included.

Function preservation is checked numerically (max |ΔEval| on test inputs ≤ 1e-12). Coverage is reported.
**Metric:** ΔMAE = MAE(shifted) − MAE(original), per run, aggregated to fold-level means.
**Prediction:** invariant models (M1-MLP, M1-GB, M2a, M2c, M2b) are unaffected; M4-GB, M4-MLP and M5 degrade under
S1. M5aug degrades less than M5.
**Kill criterion (fixed now):** H7 is **killed** if on ≥ 10 of 15 datasets **neither** M4* nor M5 shows ΔMAE under
S1 significantly > 0 (one-sided paired t over the 5 fold-level means, α = 0.05). Meaning: realistic syntactic
variation does not hurt the baselines, so invariance buys no practical robustness here.
**Bug condition (not a kill):** any invariant model with |ΔMAE| > 1e-3 on any dataset means a bug, to be fixed
before reporting.
S2 is reported descriptively. Its effect on M4 is expected to be small, because compression changes few nodes.
