# Pre-registration Phase 3d: stability, learned probes, matched controls — committed BEFORE any run

Date 2026-10-14. This is the final experiment phase (human decision). Earlier verdicts (H1–H9, H4′, H4″, H2′, K1–K9)
are not changed by anything here. Code: `experiments/p3d.py` (runner), `experiments/report_phase3d.py` (evaluation),
`models.M2L`, `refine.py`. Both scripts are committed together with this file.

**Disclosed before running (implementation checks, no learner results seen):**
- **Unit checks:**
  - M2L's hard probe values equal exact forest evaluation (max diff 1.4e-8, float32);
  - gradients reach the probe latents;
  - M2L/M1 parameter count 7,940/7,937 on diabetes;
  - NumPy mixture-CDF equals `models.Measures.cdf` (4e-8);
  - exact cell masses sum to 1 (±2e-15);
  - exact L1 equals Monte Carlo within sampling error (3e-4 at n = 20,000).

  These checks used randomly initialised measures, not trained ones.
- **Refinement cost (motivates §1.3):** exact L1 needs the common refinement of all trees of F and of G.
  - The median magic_telescope forest (21 leaves) has 6,075 cells.
  - The 90th-percentile forest (258 leaves) exceeds 3 × 10⁶ cells.
  - On diabetes, 40 of the first 61 forests fit under a 10⁵-cell cap.
- **Code change to shared code:** a read-only `capture` callback in `run_scaled.run_fold_seed`. It consumes no
  randomness and changes no computation.

## 0. Common definitions and statistics (fixed)
- **Datasets and folds:** the same 15 datasets and group folds as the scaled study and H9 (fold k: test group k,
  validation group k+1, training the other three; 198/66/66 forests). Seeds 0–4 unless stated.
- **Distillation pipeline R3:** as in Phase 3c, using the stored distilled trees (`experiments/restructure/`).
  `ΔMAE = MAE(distilled test forests, targets = their own accuracy) − MAE(original test forests)`.
- **Invariant model:** M1* = M1 with the readout (MLP or GB) chosen per (dataset, fold, seed) by validation MAE.
  Its ΔMAE values are the stored H9 rows; they are not re-run, except in §1. Secondary: M1h*.
- **Readout selection:** always on validation forests (original forests) only, by lower validation MAE, with ties
  going to MLP. This applies to M1*, M1h*, M2L*, M4D*.
- **Per-dataset test:** Nadeau & Bengio corrected resampled t-test on the J = 5 fold-level means (each the mean over
  seeds). Variance factor `(1/J + n_test/n_train)`, `n_test/n_train = 66/198`, df = 4.
  - Nadeau, C. & Bengio, Y., "Inference for the Generalization Error", *Machine Learning* 52, 239–281 (2003)
    [verified: title, authors, venue].
  - One-sided for H11/H12, two-sided for the secondary accuracy comparison.
  - Holm–Bonferroni across the 15 datasets, α = 0.05.
- **Across-dataset test:** one-sided sign test on the sign of each dataset's mean fold-level difference. Under
  Binomial(15, ½), p < 0.05 ⇔ at least 12 of 15 datasets in the hypothesised direction.
- **Verdict rule for H11, H12:**
  - **SUPPORTED** iff the sign test is significant (≥ 12/15 positive);
  - **KILLED** iff ≤ 7/15 positive (no majority);
  - **INCONCLUSIVE** otherwise (8–11).

  The number of Holm-significant datasets (N&B) is reported alongside, as per-dataset evidence. It is not part of
  the verdict rule, because with J = 5 and the N&B variance inflation the per-dataset test has very low power.

## 1. Stability measurements (deterministic re-run) and H10

### 1.1 Re-run
- M1 and M1h, seed 0, folds 0–4, all 15 datasets, run with exactly the H9 code path (`run_fold_seed` with the H9
  hook) and `TORCH_THREADS=1`.
- **Reproduction check (R0):** compare every stored H9 column (`mae`, `mae_R1_prune`, `mae_R2_merge`,
  `mae_R3_bornagain` and their `_origtgt` variants) for the matching (dataset, model, fold, seed 0) rows.
  - **EXACT** iff max |Δ| ≤ 1e-9.
  - **APPROXIMATE** iff ≤ 1e-6.
  - Otherwise **NOT REPRODUCED**: all §1 results are then labelled as coming from non-reproduced models.
- **Saved per test forest:** the learned measures of each trained model (alpha, loc, beta); the embeddings
  `z = embed(·)` (pre-LayerNorm, 32-dim) of the original forest F and of its distilled tree G; and the final
  predictions of both readouts on F and G.

### 1.2 H10 (stability)
Per dataset, fold and model, with the readout chosen on validation:
- `ρ_z := median_F ‖z(G) − z(F)‖ / median_{F≠F'} ‖z(F) − z(F')‖`, over the fold's 66 test forests (all pairs);
- `ρ_ŷ := mean_F |ŷ(G) − ŷ(F)| / sd_F ŷ(F)`.

Each is averaged over the 5 folds. A dataset is **stable** iff `ρ_z < 0.25` and `ρ_ŷ < 0.25`.

- **H10[M1*] (primary):**
  - **SUPPORTED** iff stable on ≥ 12/15 datasets;
  - **KILLED** iff stable on ≤ 7/15;
  - **PARTIAL** otherwise.
- **H10[M1h*]:** same rule, secondary.

Reported descriptively: mean ‖Δz‖, mean |Δŷ|, the target's own change `mean|Δt| / sd t`, and the tracking error
`mean |Δŷ − Δt|`. A predictor that tracks a real change in accuracy is not "unstable"; this is reported, not judged.

### 1.3 L1 change of class-1 probabilities under each learned measure
For every test forest F (each forest is a test forest in exactly one fold), let G be its distilled tree. For each of
the 16 measures `μ_j` of that fold's M1 model and of its M1h model, compute `L1_j := ∫ |p_G − p_F| dμ_j`.
- **Exact** when the common refinement of F's trees and G has at most 10⁵ non-empty cells. Then
  `L1_j = Σ_cells |p_G − p_F| · μ_j(cell)`, with `μ_j(cell)` the product of mixture-CDF differences.
- **Otherwise Monte Carlo:** 2,048 samples from `μ_j`, with the standard error recorded.
- Every 10th exact forest also gets an MC estimate (validation of MC against exact).

Reported per dataset:
- the fraction computed exactly;
- mean over forests and measures, and the maximum over measures;
- the stored change under the empirical test-input distribution (`mean_abs_dp`, Phase 3c);
- the check `|Δz_(j,1)| ≤ L1_j` (an identity for M1, since `z_(j,1) = ∫ p_1 dμ_j`).

**EXPLORATORY:** Spearman correlations of ‖Δz‖ with |Δŷ| and with mean_j L1_j.

Deviation from the request, disclosed here: "exact for every forest" is infeasible (see above), hence the
exact/MC rule.

## 2. Learned-probe baseline M2L and H11

### 2.1 Model (`models.M2L`)
- **Probes:** P = 32 probe inputs `x_p = med + iqr ⊙ G(u_p)`.
  - `u_p ∈ ℝ⁸` are learned latent codes; `G` is a deep linear generator `Linear(8,h) → Linear(h,d)` without
    activation (the style of ProbeGen: Kahana, Horwitz, Shuval, Hoshen, "Deep Linear Probe Generators for Weight
    Space Learning", ICLR 2025 [verified: title, authors, venue]).
  - `med`, `iqr` are the training-forest threshold statistics per feature, as for M5.
- **Feature p:** the forest's class-1 probability at `x_p`, evaluated exactly (hard) in the forward pass. Gradients
  come from a logistic-smoothed surrogate (straight-through), with per-feature scale `s_rel · iqr`. The surrogate is
  the box mass under a logistic product law centred at `x_p`, so it is also a function of Eval(F) only.
- **Readout:** identical to M1's (LayerNorm(32) + MLP(32, 64, 1)).
- **Parameter budget:** `h = round((191·d − 256)/(d + 9))` (`models.m2l_width`), so that M2L's parameter count equals
  M1's to within rounding. The number of probes (32) equals M1's embedding width.
- **Training budget:** identical to M1 (`train_torch`: AdamW lr 3e-3, wd 1e-4, ≤ 150 epochs, early stopping on
  validation MAE with patience 20, same batch budget).
- **Readouts:** M2L-MLP (end-to-end) and M2L-GB (GB on the hard probe features of the trained probes, same GB
  hyperparameters). M2L* is chosen on validation.

### 2.2 Runs
15 datasets × 5 folds × 5 seeds, evaluated on original and distilled (R3) test forests.

### 2.3 H11 (vs learned probes)
- Per fold, `diff = ΔMAE(M2L*) − ΔMAE(M1*)` (fold means over seeds). Positive means the invariant model degrades
  less.
- Test, statistics and verdict as in §0.

### 2.4 Pilot (fixed rule, automatic)
- Datasets diabetes and spambase, fold 0, seed 0. First try `s_rel = 0.1`.
- **M2L "trains"** iff on both datasets M2L-MLP's validation MAE is below the constant predictor's validation MAE,
  and the probes moved.
- If not, `s_rel = 0.3` is tried. The first passing value is used for all runs.
- If neither passes, 0.3 is used and the failure is reported. H11 is then labelled "baseline did not train".
- The pilot runs are part of the main grid (fold 0, seed 0). Pilot outcomes may change nothing else.

### 2.5 Accuracy on original forests (secondary, no verdict)
MAE of M2L* vs M1* and vs M4* on original test forests: N&B two-sided per dataset, Holm, and sign counts.

## 3. Matched controls and H12
- **Training sets:** in each (dataset, fold, seed), 30% of the training forests (59 of 198) are drawn uniformly
  without replacement (seed `[dataset index, fold, seed, 303]`). Each is replaced by its own distilled tree, with
  target = that tree's own accuracy.
- **Untouched:** validation and test forests are never replaced; validation stays original.
- **Models:** M4D (GB and MLP readouts → M4D* on validation) and M5D, with the same architecture, features,
  standardisation and training as M4 and M5. M5's node-feature standardisation uses the fold's original
  training-forest statistics.
- **Evaluation:** on original and distilled test forests.
- **H12:** per fold, `diff = min(ΔMAE(M4D*), ΔMAE(M5D)) − ΔMAE(M1*)`. As in H9, the less-degrading control is used,
  which is conservative. Test, statistics and verdict as in §0.
- **Descriptive:** ΔMAE of M4D*/M5D vs the H9 values of M4*/M5, and MAE on original forests (the cost of
  augmentation).

## 4. Running
- tmux session `p3d`, at most 2 workers, resumable, CPU-only, `TORCH_THREADS=1`.
- Order: pilot → stab → m2l → ctrl → l1 per worker, over the same dataset split as Phase 3c.
- Incidents are logged in notes/LOG.md.
- The evaluation script runs unchanged after completion. Bugs in the evaluation script found during smoke tests are
  fixed only if they do not change a rule, and each fix is logged as a deviation.
