# Phase 3b — Hard-vote fix (H4′, H2′) and real cross-format shift (H8): report

Dates: 2026-10-09 (runs finished 22:09), report 2026-10-13.
Pre-registrations, each committed before its run:
- `preregistration/phase3b_prereg_H4prime.md` (2cdf3a0);
- `preregistration/phase3b_prereg_H8.md` (c72b617), which also covers H2′ (post-hoc).

The evaluation script `experiments/report_h8.py` was committed before any H8 results existed. Original verdicts H1–H7
are unchanged. Raw results:
- `results/scaled_synth.jsonl` (M1h rows);
- `results/h8_within.jsonl`;
- `results/h8_report.md`;
- `results/h8_export_agreement.csv`;
- `results/h8_cases.json`;
- `results/h8_m1h_tie_diag.json`;
- `results/exp_h4_size.json`.

## 1. Correctness fix: hard-vote leaf map (M1h)
M1h replaces M1's leaf map `y ↦ y` (class-probability vector) by `y ↦ onehot(argmax y)` (ties → class 0, as in
sklearn's `predict`), as phase2 Prop A requires for exact accuracy.
- With the TRUE measures `P(X ∈ ·, Y = k)`, the hard-vote leaf map reproduces exact single-tree accuracy: R² = 1.000
  on both synthetic laws. M1's probability map reached 0.56 / 0.94 (Phase 3 diagnostic D2).
- Tree-level invariance is preserved (RC1). Forest-level (averaging) invariance is not, since per-tree argmax is not
  additive across trees.

## 2. H4′ (pre-registered) — **FAILS**
Best mean R² over the four M1h variants: **syn_gmm5 0.409, syn_checker2 −0.015** (criterion > 0.95 on both).
Original H4 was 0.245 / −0.051.

**Exploratory learning curve** (post-hoc, not pre-registered; partial — a 3000 s timeout set on the run stopped it after 5 of
9 runs; syn_gmm5, M1h, J=16, fresh trees):

| n_train | R² |
|---|---|
| 120 | 0.44, 0.11, 0.31 |
| 500 | 0.80, 0.82 |

**Reading.** The corrected architecture *can* represent single-tree accuracy exactly (oracle R² = 1), and it learns
it much better with more trees. H4′'s failure under the pre-registered setup (≈ 120 training trees) is mainly sample
size / optimisation, no longer representability. The checkerboard law (16 uniform cells; logistic CDFs approximate
uniform boxes poorly) was not tested at larger n.

## 3. H8 (pre-registered) — real cross-format shift — **KILLED for all three exports**
**Exports** of the same 4,950 forests (refit deterministically; every refit identical to the stored arrays):
- **E1 Treelite** 4.7.2: official importer; GTIL predictor.
- **E2 ONNX**: skl2onnx 1.20.0 + onnxruntime 1.31.0, float32 inputs.
- **E3 XGBoost-format JSON**: *a self-written* converter in XGBoost's `x < c` / float32 convention; xgboost 3.2.0 predictor.
  Labelled simulated.

**Functional agreement with sklearn's own runtime:**

| | E1 Treelite | E2 ONNX | E3 XGBoost-style |
|---|---|---|---|
| test inputs with a different class (mean / max per forest) | 0.010% / 2.8% | 0.0001% / 0.65% | 0.14% / 6.2% |
| forests with any test-input class change | 4.0% | 0.02% | 17.8% |
| threshold-hitting probes with a different class (mean) | 3.6% | 0.0002% | 11.4% |
| max \|Δp₁\| | 1.0 | 1.5e-7 | 1.0 |
| parse fidelity vs library (float32-cast inputs) | 0 | 1.6e-7 | 4.0e-7 |
| thresholds & sizes identical to original | 100% | 19% | 2.8% |

**Case assignment (pre-registered rule): all three are case (b); case (a) is NOT REALISED.** Notes:
- sklearn's own runtime casts inputs to float32. So Treelite, which keeps every tree syntactically identical but
  compares in float64, still disagrees with sklearn on some inputs.
- ONNX is closest to sklearn at runtime.

**Learner results** (same datasets, folds and seeds; models trained on original forests):
- **Reproduction check:** the 2,250 overlapping (model, dataset, fold, seed) results reproduce the scaled study
  exactly (max |ΔMAE| = 0).

| Export | Baseline drift (M4* or M5, one-sided p < 0.05) | Invariant stability (M1*, M1h*, M2a) | Verdict |
|---|---|---|---|
| E1 Treelite | 0/15 | 15/15 | **KILLED** |
| E2 ONNX | 1/15 | 11/15 | **KILLED** |
| E3 XGBoost-style | 3/15 | 11/15 | **KILLED** |

Magnitudes are tiny. M4* and M5 have mean relative ΔMAE ≈ 0, and |ΔMAE| < 1e-5 on almost every dataset. Real
exports preserve tree structure (depths, leaf counts) and move thresholds and leaf values only at float32 precision.
The hand-crafted statistics and the unconstrained Tree-RNN are therefore essentially unaffected, and invariance has
nothing to protect against.

**Unexpected: the "invariant" M1h* drifts under E2/E3** (+0.0005 to +0.0016 MAE; mean relative +1.9%; significant on
4/15 datasets). Diagnosis (results/h8_m1h_tie_diag.json):
- 2.5% of all leaves (11,795) are exact 0.5/0.5 ties.
- After float32 storage in ONNX/XGBoost, the recovered `p₁` drifts above 0.5, and 11,384 of those leaves flip their
  hard vote. Under Treelite (float64), none flip.
- So the hard-vote leaf map that Prop A requires is **discontinuous at ties and fragile under float32 export**, while
  M1's linear leaf map stays exactly stable (ΔMAE = 0 under all three exports).

This is a genuine trade-off between exactness for accuracy (hard votes) and numerical robustness (soft map). It is
not a bug.

## 4. H2′ (POST-HOC; the original H2 verdict "KILLED" stands) — **NOT SUPPORTED**
M1h* vs M4*:
- M4* is within error bars of, or better than, M1h* on **8/15** (the kill threshold, ≥ 10, is not met);
- M1h* beats both M4* and M5 on **6/15** (support needs ≥ 10);
- M1h* is significantly better than M4* on **7/15** (diabetes, mammography, sick, credit-g, magic telescope,
  phoneme, ozone) and worse on 1/15 (spambase). The original H2 had 2/15.
- Descriptive: M1h* is significantly better than M1* on 4/15, worse on 0/15.

The corrected architecture clearly improves accuracy prediction. It is still not a robust win over hand-crafted
statistics, and this is post-hoc evidence about an architecture designed after seeing H2/H4.

## 5. Incidents and deviations (also listed in preregistration/DEVIATIONS.md)
1. **E3 converter fixed twice before any learner ran:**
   - XGBoost requires right child = left + 1, and the converter's depth-first numbering broke this;
   - the parser read XGBoost's float32 shortest-repr JSON numbers as float64.

   Exports were re-run; the first-pass statistics were discarded.
2. **H8 worker crash** from a NaN in the hand-crafted entropy, caused by exported `p₁` slightly > 1. Fixed by clipping
   inside the entropy only (a no-op on original forests). All workers were restarted; runs are resumable and none
   were lost.
3. **Script bugs:**
   - `END rc=$?` after `$(date)` reported date's exit code. This also affected the scaled-study status lines; that
     run's completeness was verified by row counts. Fixed.
   - Two self-matching `pgrep`/`pkill` patterns: one waiter never fired, and one `pkill` killed its own shell. No data
     was lost.
4. **The exploratory learning curve was truncated** by a timeout set on the run (5 of 9 runs).

## 6. Bottom line of Phase 3b
- **The fix is real.** Hard votes make exact single-tree accuracy representable (oracle R² = 1) and improve
  accuracy prediction (H2′ 7/15 vs H2 2/15).
- **But H4′ still fails** at the pre-registered sample size, and **H2′ is not supported**.
- **Real format conversions (H8) do not hurt the baselines**, so the robustness value of invariance seen under
  synthetic rewrites (H7) does not show up for realistic exports. The one model hurt by exports was the hard-vote
  variant, through float32 tie flips.
