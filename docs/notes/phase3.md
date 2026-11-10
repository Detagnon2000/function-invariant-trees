# Phase 3 — Scaled study: full report

Dates: run 2026-10-08 21:16 → 2026-10-09 09:53 (3 detached workers, 1 thread each).
Pre-registration: `preregistration/phase3_prereg.md`, committed before running (b57242e); the evaluation script
`experiments/report_scaled.py` was committed before any scaled result existed. Verdicts below are produced by that
script **unchanged**. Raw rows: `experiments/results/scaled_*.jsonl`; full tables: `experiments/results/scaled_report.md`;
post-hoc diagnostics: `experiments/results/diag_post.json` (script `diag_post.py`, labelled EXPLORATORY).

## 1. What was run
- **Zoo.** 4,950 sklearn forests: 15 real binary datasets × 330, 8 of them biomedical. Plus 2 synthetic laws × 200
  single trees with exact accuracies (oracle validated against Monte Carlo: max difference 0.022 ≈ 2 SE).
- **Within-dataset, forest-only (primary).**
  - Models: M1-MLP, M1-GB, M4-GB, M4-MLP, M1nl, M5, M5aug, M2a, M2c.
  - Protocol: 5 group-folds × 5 seeds × 15 datasets = 3,375 rows.
  - Derived models: M1*/M4*, i.e. the readout chosen on validation.
- **Data track (M2b):** 375 rows. **Synthetic (H4):** 200 rows. **Cross-dataset, forest-only:** 15 held-out
  datasets × 4 models × 5 seeds = 300 rows.
- **No failures and no missing runs.** Every step exited with rc = 0, and every expected row is present.
- **Function preservation of all shifted/rewritten test forests:** max |ΔEval| ≤ 1.4e-15.
- **Coverage:** cross-tree transfer applied to 30–48% of test forests; compression (S2) to 3–15%.

## 2. Pre-registered verdicts

| Hypothesis | Verdict (as pre-registered) | Key numbers |
|---|---|---|
| H1 sanity | **FAILS** | M1 max relative invariance error 1.09e-2 > 1e-4. The culprit is **M1-GB**; M1-MLP max is 7.8e-5. M2 exactly 0. M1 float64 check: max 6.2e-13 on all 15 datasets (≤ 1e-9 ✓). M5aug < M5 invariance error on 12/15 (≥ 10 ✓). |
| H2 primary | **KILLED** | M4* within error bars of, or better than, M1* on **13/15** (kill if ≥ 10). M1* significantly better on 2/15 (magic_telescope, phoneme); point estimate better on 10/15. M1* beats both M4* and M5 on 0/15. |
| H3 data track | **Recorded: M2b ≥ M1* on 15/15** | M2b better by 0.010–0.027 MAE, p ≤ 0.008 everywhere |
| H4 synthetic | **FAILS** | Best mean R²: syn_gmm5 0.245, syn_checker2 −0.051 (need > 0.95) |
| H5 | **NOT SUPPORTED — recorded** | M1-MLP better than M1nl on T ≥ 3 forests: 3/15. M1nl significantly better on kc1 and ozone. |
| H6 | **HOLDS (no gain)** | M2c better than M2a on 2/15 (gain threshold ≥ 5) |
| H7 | **NOT KILLED** | M4* or M5 degrade significantly under S1 on **13/15** (kill if ≤ 5). Invariant models: \|ΔMAE\| ≤ 1e-6 (no bug). Mean relative degradation: M4* +17.6%, M5 +14.2%, M5aug +7.5%, M1* 0.0%. |

### Notes on each verdict
**H1.** The pre-registered criterion is not met, and the verdict stands. Diagnosis (D1, exploratory): the worst case was
re-run (heart_statlog, fold 0, seed 2). A float32 change of 7.7e-7 in the embedding `z` flips one gradient-boosting
prediction across a split threshold (error 0.011). With float64 features, `z` changes by 1e-15 and the error is exactly
0. So the mathematical invariance is intact. The failure is "float32 features + discontinuous readout". Recording it
as a fail is correct under the pre-registration; it is **not** evidence of a bug in RC1/RC3. Any future use of a
GB readout on M1 features needs float64 features.

**H2.** Killed, and recorded in KILLED.md K5 with the pre-registered wording. Secondary, matched-readout comparisons:
- **MLP readout:** M1-MLP is significantly better than M4-MLP on 5/15 (diabetes, sick, banknote, magic, phoneme) and
  worse on 1/15.
- **GB readout:** M1-GB is better on 1/15 and worse on 2/15.

So M1's features help only when the readout is a small MLP. With the stronger readout (GB on hand-crafted features)
there is no reliable advantage.

**H3.** As expected: forest predictions on 64 unlabelled training inputs beat every forest-only model, everywhere.
The data-free invariant models (M1, M2a) close only part of that gap.

**H4.** Diagnosis (D2, exploratory). Even with the **true** measures `P(X ∈ ·, Y = k)`, M1's leaf map caps R² at:
- syn_gmm5: −0.18 when summed as specified, 0.56 with the best linear readout;
- syn_checker2: 0.91 summed, 0.94 best linear.

The reason is that M1's leaf map is linear in the leaf *probability vector*, whereas exact accuracy (phase2 Prop A)
needs the *argmax* (hard-vote) leaf map. 72–76% of the synthetic leaves are impure. So H4 tested an architecture
that cannot represent the target exactly. The pre-registered note says "measure family inadequate", but the diagnosis
says the measures are not the main problem; the leaf map is. This is a design error in the leaf map of the architecture
specification (architecture.md a.4) relative to phase2 Prop A. It went unnoticed until now.

**H5.** Forest-level linearity (phase0 P3), which the cross-tree transfer test confirms *mechanistically*
(M1nl moves by up to 2.9 sd under transfers, M1 by ≤ 4e-5), does **not** translate into better accuracy prediction.
Transfers do not occur in naturally trained forests, so the extra invariance has no measurable value on this task.

**H6.** Generalised Stone-space points (`c⁺`, `±∞`) add nothing measurable, as predicted.

**H7.** Supported. Under the S1 syntactic shift, the hand-crafted and unconstrained baselines degrade on 13/15
datasets (up to +74% MAE: M4*, mammography), while invariant models are unchanged by construction. Rewrite
augmentation (M5aug) halves M5's degradation but does not remove it.
**Caveat on realism:** S1 is synthetic. It combines idempotent splits, implied splits with unreachable junk subtrees,
transfers and duplication, and natural pipelines rarely produce such syntax. The realistic shift S2 (compression)
applied to only 3–15% of forests and had negligible effect on every model (|mean ΔMAE| ≤ 1e-5). Exporting through
other libraries was not tested.

## 3. Cross-dataset, forest-only (T1b; descriptive)
- **Within-dataset Spearman, mean over 15 held-out datasets:** M4x-GB 0.37, M4x-MLP 0.28, M5x 0.23, **M1x 0.08**.
- **Centred MAE:** M1x worse than M4x-GB on 15/15 (Wilcoxon p = 6e-5) and worse than M5x on 13/15.
- On several datasets M1x is at or below the constant baseline.
- The data-free cross-dataset variant (exchangeable measures + forest-intrinsic threshold standardisation;
  architecture.md a.7, only approximately invariant) **does not work**. Hand-crafted structural statistics transfer
  across datasets far better.

## 4. Exploratory observations (not pre-registered; for hypothesis generation only)
- **Probes.** The data-free random probes with a GB readout (M2a), i.e. the *atomic* special case of the derived
  measure family, beat M4* on 7/15 and lose on 3/15. M2c beats M4* on 9/15 and loses on 3/15. Among exactly
  invariant forest-only models, simple probing with a strong readout was the most effective; learned smooth measures
  (M1) were not better than probing (M2a vs M1*: 4 wins, 3 losses).
- **Readout selection.** Validation picked the MLP readout for M1 in 272/375 runs, and GB for M4 in 235/375.
- **Noise floors.** Noise floors (0.002–0.034) are well below every forest-only model's MAE except on heart_statlog,
  so the task is not floor-limited at this scale, except for heart.

## 5. Run times (4-core laptop; 1 torch thread per worker)
| Component | per run | total CPU |
|---|---|---|
| M1 (MLP + GB readouts) | 91 s | 9.5 h |
| M1nl | 106 s | 11.0 h |
| M5 / M5aug | 18 / 23 s | 4.3 h |
| M4, M2a, M2c (GB/MLP on fixed features) | 1.5–2.6 s | 0.7 h |
| M2b data track | 1.9 s | 0.2 h |
| synthetic | 5–18 s | 0.7 h |
| cross: M1x / M5x / M4x | 432 / 91 / 3–6 s | 9.0 / 1.9 / 0.2 h |
Total ≈ 38 CPU-h; wall 12.6 h. Peak RSS ≈ 0.6 GB per worker.

## 6. Deviations and incidents (also listed in preregistration/DEVIATIONS.md)
1. Pre-run, found in the smoke test before any scaled result:
   - features were stored in float32, which made the float64 H1 check fail at 4.8e-7; they are now kept in float64
     until collate;
   - `size_of` bug for vector items.
2. The cross-dataset runner initially used `--datasets` as both the held-out set *and* the training pool. It was
   fixed before any cross run, so that training always uses all other 14 datasets.
3. The run was restarted once, detached (`setsid nohup`), so it would survive the terminal being closed. The 60 finished
   rows were kept, and the loaders skip half-written lines (none occurred).
4. Prereg said "M5+aug" uses 2 pre-generated rewritten copies; implemented as specified.
5. "Other libraries / compressed forests" in H7: only compression (S2) was feasible, as pre-registered.

## 7. Bottom line
- **What held up:**
  - the theory's *invariance* predictions (H7; the mechanistic transfer test; float64 exactness of M1);
  - the expectation that generalised Stone points don't matter in practice (H6).
- **What failed:**
  - the claim that invariant learned-measure features predict accuracy better than hand-crafted statistics (H2,
    killed);
  - the claim that forest-level linearity helps (H5);
  - exact recovery of single-tree accuracy (H4), traced to a design error in the leaf map of the architecture specification;
  - cross-dataset transfer of the derived model.
- **Practical reading.** Invariance buys **robustness to syntactic variation**, not accuracy on the standard
  distribution. On standard forests, hand-crafted statistics or simple probing are as good or better.
