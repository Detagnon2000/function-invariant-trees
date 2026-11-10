# Phase 3d — stability, learned probes, matched controls (results)

Date 2026-10-15. Final experiment phase.
- **Pre-registration:** preregistration/phase3d_prereg.md. The runner and evaluation script were committed together with it
  (3b3a6d5), before any run.
- **Evaluation:** `experiments/report_phase3d.py`, run unchanged → `experiments/results/phase3d_report.md`.
- **Earlier verdicts:** unchanged.
- **Runs:**
  - stability re-run: 150 models (300 result rows);
  - M2L: 375 runs;
  - matched controls: 375 runs (M4D GB + MLP, M5D);
  - L1: 4,950 forests.
  - All steps rc=0, no tracebacks.
- **Timeline:** launched 2026-10-14 19:28:38 in tmux `p3d` (2 workers); finished 2026-10-15 00:27.
- **Environment:** conda env `forest` (experiments/requirements-freeze.txt), `TORCH_THREADS=1`.

Labels: **[PRE]** pre-registered verdict, **[PRE-sec]** pre-registered secondary (no verdict), **[POST]** post-hoc,
**[EXPL]** exploratory.

## 1. Definitions (from the pre-registration)
- **ΔMAE:** MAE on distilled (R3) test forests against their own accuracy, minus MAE on the original test forests.
- **Per-dataset test:** Nadeau–Bengio corrected resampled t on 5 fold means; variance factor `1/5 + 66/198`, df 4.
  Holm across the 15 datasets.
- **Across-dataset test:** one-sided sign test.
  - **SUPPORTED:** ≥ 12/15 in the hypothesised direction (p < 0.05).
  - **KILLED:** ≤ 7/15.
  - **INCONCLUSIVE** (H10: PARTIAL) otherwise.
- **H10 stability ratios:**
  - `ρ_z` = median ‖z(G) − z(F)‖ / median pairwise ‖z(F) − z(F′)‖;
  - `ρ_ŷ` = mean |ŷ(G) − ŷ(F)| / sd ŷ(F).
  - A dataset is stable iff both are < 0.25.

## 2. Reproduction (R0) — **EXACT**
All 300 re-run rows (M1, M1h × MLP, GB; seed 0; 5 folds; 15 datasets) match the stored H9 values exactly in every
column (max |Δ| = 0.0). The saved measures, embeddings and predictions therefore belong to the same models whose
ΔMAE was reported in H9.

## 3. H10 — stability
**[PRE] H10[M1*] SUPPORTED: stable on 14/15 datasets.**
- Spambase fails narrowly (ρ_ŷ = 0.252).
- ρ_z ranges over 0.008–0.122 and ρ_ŷ over 0.026–0.252.
- Mean |Δŷ| is 0.0013–0.018 (accuracy units).

**[PRE] H10[M1h*] (secondary) KILLED: stable on 7/15.**
- ρ_z ranges over 0.025–0.458 and ρ_ŷ over 0.143–0.375.
- The hard-vote leaf map turns small probability changes into vote flips. This matches the float32 tie-flip fragility
  seen in Phase 3b.

L1 change of the class-1 probability (distilled tree vs forest), mean over forests:

| | M1 measures, mean over j | max over j | empirical test inputs (stored) |
|---|---|---|---|
| range over datasets | 0.015–0.061 | 0.015–0.066 | 0.004–0.031 |

- **Coverage:** 70.3% of forests were computed exactly (cap 10⁵ cells); the rest by Monte Carlo (n = 2,048).
- **Checks** (all pass):
  - exact masses sum to 1.000000;
  - MC vs exact on 364 forests: mean |diff| 7.6e-4, max 1.8e-2;
  - `|Δz_(j,1)| ≤ L1_j` holds with max excess 2.4e-6 (float32).
- **Measures vs data.** The learned measures weight the region where forest and tree disagree 1.2–4.5× more than the
  test inputs do. The measures are spread out, while the forests and distilled trees agree best where the data lie.
  Why the embedding nevertheless changes little relative to the spread between forests is not established here
  (UNSURE). A plausible cause is cancellation inside the signed integral `z_(j,1) = ∫ p₁ dμ_j`, which is bounded
  by `L1_j` but not equal to it. This was not measured.
- **[EXPL]** Pooled over forests:
  - Spearman(‖Δz‖, |Δŷ|) = 0.77;
  - Spearman(mean_j L1_j, ‖Δz‖) = 0.90.

  The prediction change follows the embedding change, and the embedding change follows the probability change
  under the learned measures. This is consistent with "robustness explained by embedding stability", which the
  invariance argument implies (z is a function of the forest's function only). It is a correlation, not a causal
  test.
- **Context, not judged:**
  - the target itself changes by mean |Δt| / sd t = 0.011–0.110;
  - M1*'s tracking error mean |Δŷ − Δt| is 0.0029–0.020, of the same order as its prediction change;
  - on most datasets ρ_ŷ exceeds the target's own relative change. So M1*'s residual prediction change is mostly
    noise around a nearly unchanged target, not tracking of a real accuracy change.

## 4. H11 — invariant model vs learned probes (M2L)
**[PRE] H11 INCONCLUSIVE.** M2L* degrades more than M1* on 8/15 datasets (sign p = 0.5), and on 0/15 after Holm.
- Mean differences are within ±0.003 MAE on all datasets.
- Mean relative ΔMAE under distillation: M1* −0.8%, M2L* −0.6%. Neither degrades.
- **M2L trained properly:**
  - validation MAE below the constant predictor in 375/375 runs;
  - parameters matched to M1 within 0.2%;
  - epochs similar to M1 (median 38 vs 41).
- **Reading.** M2L is itself a functional model: its features are the forest's exact probabilities at learned
  points, so it is exactly invariant under `~` too. The robustness under distillation is therefore a property of
  **reading the function rather than the syntax**, shared by any functional model. It is not specific to M1's
  integral/measure construction. The pre-registered comparison cannot separate the two.

**[PRE-sec] Accuracy on original forests (no verdict pre-registered).**
- M2L* has lower MAE than M1* on **15/15** datasets (mean MAE 0.0335 vs 0.0397), and lower than M4* on 13/15
  (M4* 0.0416).
- None of these per-dataset differences is Holm-significant under the N&B test.
- **[POST]** The sign count 15/15 would itself be significant (one-sided sign test p = 3·10⁻⁵). This is noted, not
  promoted to a verdict.
- This is the first model in the project that beats the hand-crafted baseline M4* on most datasets in point
  estimates. It is a probe model, not the measure-based M1.

## 5. H12 — invariant model vs matched controls
**[PRE] H12 SUPPORTED by the pre-registered across-dataset rule:** M1* degrades less than the less-degrading
control on 14/15 datasets (sign p = 4.9·10⁻⁴).
- Per-dataset evidence is weak. Only magic_telescope is Holm-significant (1/15). Mean differences are +0.0001 to
  +0.0076 MAE (phoneme −0.0001).
- **[PRE-sec] Descriptive:** mean relative ΔMAE under distillation.

  | model | trained on original forests only (H9) | trained with 30% distilled trees (Phase 3d) |
  |---|---|---|
  | M4* | +47% | +12% |
  | M5 | +69% | +16% |
  | M1* | −0.8% | — |

  The cost on original forests is small: mean MAE M4D* 0.0423 vs M4* 0.0416, M5D 0.0437 vs M5 0.0420.
- **Reading.** Most of the baselines' degradation under distillation (roughly three quarters) was unfamiliarity
  with distilled structure, and showing them such trees in training removes it. A residual degradation of
  +12–16% remains, consistently in sign but small per dataset. The invariant model needs no such augmentation.

## 6. Overall assessment of Phase 3d
- **Supported:**
  - The invariant model's robustness under distillation is real: R0 exact, H10[M1*] 14/15.
  - It goes together with embedding stability, and the embedding change tracks the probability change under its
    own measures [EXPL].
  - It survives against baselines trained with distilled trees, by the pre-registered sign test (H12), though with
    small and mostly non-significant per-dataset margins.
- **Not shown:**
  - That M1's specific construction matters. A learned-probe functional model (M2L) is just as robust (H11
    INCONCLUSIVE). It is also a better accuracy predictor on original forests in point estimates on every dataset
    [PRE-sec].
  - The hard-vote variant is not stable (H10[M1h*] KILLED).
- **G3:** none of these results needs category theory. "A function-reading model is robust to function-preserving
  re-encodings" is equally easy to state without it. The categorical analysis (Phases 1–2) predicted the class of
  invariant models, which includes M2L (probes at points of `S(B)`, Thm 5), but not which member of that class
  works best.
- **Deviation from the specification** (pre-registered): L1 was exact for 70% of forests and Monte Carlo for the rest. Exact
  computation for every forest is infeasible (refinements beyond 3·10⁶ cells).

No further experiments. Next step: writing.
