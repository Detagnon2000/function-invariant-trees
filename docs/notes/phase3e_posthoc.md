# Post-hoc capacity-matched comparison (results)

**POST-HOC; no verdicts.** Plan and analysis script committed before running (cb006c0). Report:
`experiments/results/p3e_report.md`, from `report_p3e.py` run unchanged.
- **Runs:** 2026-10-15 14:21–23:56 in tmux `p3e`, 2 workers, all rc=0:
  - M2L with 16 probes: 375 runs;
  - M1 with 32 measures: 375 runs.
- **Reused:** M1 with 16 measures (H9 rows) and M2L with 32 probes (Phase 3d rows).
- **Statistics:** Nadeau–Bengio corrected t on 5 fold means (two-sided), Holm across 15 datasets, two-sided sign
  test.
- **Capacity measure:** M1 with J measures carries J informative embedding dimensions (`z_(j,0) = 1 − z_(j,1)`);
  M2L with P probes carries P.

## Mean over 15 datasets (per-dataset table in the report)

| | M1-16* | M2L-16* | M1-32* | M2L-32* |
|---|---|---|---|---|
| MAE, original forests | 0.0397 | 0.0349 | 0.0393 | 0.0335 |
| ΔMAE, distilled (R3) | −0.0005 | −0.0002 | −0.0004 | −0.0003 |
| parameters (median) | 8,897 | 7,840 | 12,353 | 8,892 |

## Accuracy on original forests
- **Matched at 16:** M2L-16* has lower MAE than M1-16* on **14/15** datasets (sign p = 0.001); Holm-significant 0/15.
- **Matched at 32:** M2L-32* has lower MAE than M1-32* on **15/15** (sign p = 6·10⁻⁵); Holm-significant 0/15.
- **Doubling capacity:**
  - M1: 16 → 32 measures is lower on 11/15 (p = 0.12), mean 0.0397 → 0.0393;
  - M2L: 16 → 32 probes is lower on 12/15 (p = 0.035), mean 0.0349 → 0.0335.
- M2L-16* (fewer parameters than M1-16*) beats M1-32* (more parameters) in the mean: 0.0349 vs 0.0393.

**Reading:** the Phase 3d secondary result (M2L more accurate than M1 on original forests) is **not a capacity
effect**.
- At matched informative dimension, the probe model is lower in point estimates on 14/15 and 15/15 datasets.
- Doubling M1's capacity barely helps.
- The per-dataset differences are small (typically 0.002–0.01 MAE) and none survives Holm under the corrected test.
  The evidence is the consistency across datasets, not any single dataset.

## Robustness under distillation
- No pair differs: M2L-16 vs M1-16 6/15; M2L-32 vs M1-32 7/15; capacity effects 7/15 and 8/15. All sign p ≥ 0.6;
  Holm 0/15.
- All four models are essentially unaffected by distillation (mean ΔMAE −0.0005 to −0.0002).
- This agrees with H11: robustness is shared by functional models, at either capacity.

## Interpretation (post-hoc)
- Among exactly invariant (functional) models, **point probes of the class-1 probability at learned inputs predict
  forest accuracy better than learned integrals (M1)**, at equal informative dimension and with fewer parameters.
- Both are equally robust.
- UNSURE why. Possible reasons, untested:
  - a probe sees the forest's value at a point directly, while an integral averages it against a smooth measure;
  - M2L's probes are placed by a generator through a straight-through gradient, which may optimise more easily than
    M1's mixture parameters.
- This weakens any claim that M1's measure construction, the one directly suggested by the categorical analysis
  (RCF / finitely additive measures), is the preferred architecture.
- Both models sit inside the class the theory characterises (probes at points of S(B) are the atomic special case
  of measures, phase2 D14).
- **G3:** not a categorical result.
