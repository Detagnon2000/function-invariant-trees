# Post-hoc capacity-matched comparison: plan, written before running (2026-10-15)

**Status: POST-HOC.** It was requested after the Phase 3d results were seen, in particular after M2L* (32 probes)
beat M1* (16 measures) on original-forest MAE on 15/15 datasets in point estimates. It changes no earlier verdict
and has no verdict rule. The code (`experiments/p3e.py`, `experiments/report_p3e.py`) is committed with this file,
before any run.

**Question.** Is M2L's advantage on original forests a capacity effect? Capacity here counts informative embedding
dimensions:
- M1 with J measures has J of them, because each forest's leaf vectors sum to 1 and each measure has mass 1, so
  `z_(j,0) = 1 − z_(j,1)`;
- M2L with P probes has P.

So M1 (J = 16) matches M2L (P = 16), and M1 (J = 32) matches M2L (P = 32).

**New runs.** 15 datasets × 5 folds × 5 seeds, existing folds, tmux session `p3e`, 2 workers:
- **M1 with J = 32 measures.** Otherwise identical to M1 (M = 4, K = 2, same training, MLP and GB readouts), run by
  the H9 code path with `run_scaled.J = 32`. The readout input is 64 (= J·K) instead of 32.
- **M2L with P = 16 probes.** Otherwise identical to the Phase 3d M2L (s_rel = 0.1 from the Phase 3d pilot; the
  generator width uses the same formula with P = 16; the readout input is 16).
- Both are evaluated on original test forests and on the R3 distilled test forests (forward passes only, so cheap),
  with targets = each forest's own accuracy.

**Existing runs reused:**
- M1 (J = 16): H9 rows;
- M2L (P = 32): Phase 3d rows, s_rel = 0.1.

**Analysis** (`report_p3e.py`):
- Readouts are chosen on validation, as always.
- Per dataset: mean MAE (original forests) and ΔMAE (distilled) for the four models.
- Comparisons, for MAE and for ΔMAE:
  - M2L-16 vs M1-16;
  - M2L-32 vs M1-32;
  - M1-32 vs M1-16;
  - M2L-32 vs M2L-16;
  - M2L-32 vs M1-16 (reference).
- Statistics: Nadeau–Bengio corrected t on the 5 fold means (two-sided), Holm across 15 datasets, and a sign count
  with two-sided sign-test p. All results are labelled post-hoc and descriptive.

**Caveats fixed in advance.** Parameter counts are not matched exactly in the new configurations; they are reported.
- M1-32 has about 2× M1-16's measure parameters.
- M2L-16 has a smaller readout input than M1-16 (16 vs 32 inputs, of which M1's carry 16 informative dimensions).
