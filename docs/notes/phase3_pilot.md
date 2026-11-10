# Phase 3 — Pilot report (before scaling)

Date 2026-10-08. Full tables: `experiments/results/pilot_report.md`; raw runs: `experiments/results/pilot_*.jsonl`.
Environment: `experiments/ENV.md`. The pilot **does not** apply the kill criteria H1–H6. They stay fixed and are to be
evaluated on the scaled run. Readings below are preliminary and labelled as such.

## 1. What was run
- **Zoo:** 501 forests (167 per dataset). Datasets: breast cancer (d=30, test n=228), Pima diabetes (d=8,
  n=307), heart-statlog (d=13, n=108). Forest types: DT/RF/ET with the plan's hyperparameter grid, subsample sizes,
  and label noise up to 0.3. A fixed 40% test split per dataset is never shown to models. Generation took 11 s
  wall and 180 MB.
- **Primary task, forest-only, within-dataset (T1):** 5 models × 3 datasets × 5 group-folds × 5 seeds
  = 375 runs. Folds split by training-subsample group (no shared subsamples across train/val/test).
- **Forest-only, cross-dataset (T1b):** leave-one-dataset-out × 5 seeds × 3 models = 45 runs.
- **Data track (secondary):** M2b, i.e. forest predictions on 64 unlabelled pool points, 75 runs.
- **H1/T2 diagnostics inside every within-run, on the test forests:**
  - tree-wise exact rewrites (idempotent splits, implied splits with unreachable junk subtrees, tree reordering,
    forest duplication);
  - a *cross-tree transfer* rewrite (+δ on one tree, −δ on another over a region; preserves the forest function
    but not the trees);
  - negatives: leaf-value change, threshold move.
  - Function preservation of all positive rewrites was checked numerically: max |ΔEval| ≤ 6e-16.

## 2. Run times (4-core laptop, 2 torch threads per process, 2 processes)
| Model | s/run (mean) | total |
|---|---|---|
| M1 (RCF-LM, J=16, M=4) | 21.4 | 27 min |
| M1nl | 21.5 | 27 min |
| M5 (Tree-RNN) | 5.7 | 7 min |
| M2a / M4 (GBR on fixed features) | 0.5–0.6 | < 1 min |
| M1x (cross) | 83.7 | 21 min |
| M5x (cross) | 18.4 | 5 min |
| M2b (data track) | 1.0 | 1 min |
Total wall ≈ 60 min (within job) in parallel with ≈ 25 min (cross + data). Peak RSS ≈ 0.7 GB per process.

## 3. Results (pilot; mean ± sd over 25 runs, 95% bootstrap CI of the mean in the report file)

**Within-dataset, forest-only, test MAE** (constant baseline in parentheses; noise floor = expected MAE from
test-set sampling noise alone):

| Dataset (floor) | const | M1 | M1nl | M2a probes | M4 hand-crafted | M5 Tree-RNN |
|---|---|---|---|---|---|---|
| breast cancer (0.018) | 0.080 | 0.060 ± 0.008 | 0.062 ± 0.007 | **0.050 ± 0.009** | 0.052 ± 0.005 | 0.058 ± 0.015 |
| diabetes (0.021) | 0.047 | 0.036 ± 0.005 | 0.044 ± 0.007 | **0.034 ± 0.007** | 0.042 ± 0.006 | 0.044 ± 0.006 |
| heart (0.034) | 0.068 | 0.062 ± 0.009 | 0.063 ± 0.008 | 0.048 ± 0.004 | **0.045 ± 0.005** | 0.060 ± 0.006 |

- **Data track M2b:** 0.036 / 0.024 / 0.038, close to the noise floors.
- **Cross-dataset (forest-only):** with only two training datasets, every model is *worse than the constant
  baseline* on the breast-cancer fold. M1x is far worse, with negative Spearman. On diabetes and heart, M1x beats
  M4x and M5x. With 3 datasets this task carries essentially no information yet.

**Invariance diagnostics (H1/T2)**, max relative output change over all runs:

| Model | Tree-wise rewrites | Cross-tree transfer | AUROC pos vs neg |
|---|---|---|---|
| M1 | ≤ 4.1e-5 (float32) | ≤ 5.6e-6 | 0.99–1.00 |
| M2a | exactly 0 | exactly 0 | 0.84–0.85 |
| M1nl | ≤ 1.5e-6 | **up to 0.81** | 0.84–0.91 |
| M4 | up to 4.3 | up to 4.7 | 0.09–0.16 |
| M5 | up to 12.5 | up to 2.5 | 0.19–0.23 |

The cross-tree transfer separates M1 (forest-invariant) from M1nl (tree-invariant only), exactly as phase0 P2/P3
predict.

**Preliminary readings (not decisions):**
- H1: holds up to float32 rounding for M1 and exactly for M2a.
- H2: M1 beats M4 only on diabetes; M4 is better on breast cancer and heart (paired p < 1e-4). As it stands, the
  scaled run could trigger the H2 kill criterion.
- H3: M2b is the strongest model, as expected.
- H5: M1 beats M1nl on diabetes (p = 3e-5); no difference on the other two.

## 4. Pipeline issues found (to be resolved before scaling)
1. **Readout-learner confound (affects H2's fairness).** M2a and M4 use gradient-boosted trees on fixed features
   trained on all ~130 train+val forests. M1, M1nl and M5 train an MLP end-to-end by SGD on ~100 forests with early
   stopping on ~33. The pilot comparison therefore mixes "invariant features" with "GBR vs small-data MLP". A
   clean H2 test needs matched readouts. Proposal: add (i) M1 with frozen random/initial measures + GBR readout, and
   (ii) M2a/M4 with an MLP readout. **This changes the baselines, not the kill criteria.**
2. **H1 wording vs float32.** H1 says "exactly zero invariance error". M1 achieves ≤ 4e-5 relative in float32
   (exact in exact arithmetic, by RC1/RC3). Proposal: evaluate H1 with tolerance 1e-4 relative, or switch the M1
   embedding to float64 (about 2× cost).
3. **Label-noise floor.** Targets are accuracies on 108–307 test points, so test-set sampling noise alone gives an
   expected MAE of 0.018–0.034, and the maximum attainable R² is 0.74–0.95. On heart, the best models are within
   0.011 of the floor. For scaling: prefer datasets with ≥ 1000 rows (larger test sets), or report MAE above the
   floor.
4. **Statistics.** The 25 runs per cell are 5 folds × 5 seeds. Seeds within a fold share the test forests, so
   Wilcoxon over 25 pairs overstates significance. Proposal: test over fold-level means (n = 5), with more folds or
   repeated group splits when scaling.
5. **Cross-dataset design.** With 3 datasets, leave-one-out trains on 2. The breast-cancer fold fails because its
   accuracy distribution (mean 0.84) differs from the others (≈ 0.70). That is target shift, not a model property.
   This needs many datasets (≥ 12) and a shift-robust metric (Spearman within the held-out dataset; MAE after
   per-dataset mean centring). M1x's forest-intrinsic threshold standardisation is also only approximately
   invariant (architecture.md a.7).
6. **Cost hot-spots.**
   - Featurisation is recomputed for every run (fold × seed); caching per dataset would save most of M5/M1x time.
   - M1x is slow (84 s/run) because it trains on all forests of two datasets.
   - Projected naive scaled cost (~15 datasets, ~330 forests each, same protocol): M1 + M1nl ≈ 9–10 h; cross-dataset
     M1x ≈ 25 h. With caching and larger batches the expected cost is roughly 3–5× less (not yet measured).
7. **Transfer rewrite coverage.** It applies only to forests with leaf probabilities strictly inside (0,1), about
   30–40%. Pure-leaf forests (deep trees) never get forest-level positives. Proposal: also generate positives by
   splitting one tree into two complementary-valued copies under averaging, or with a wider δ scheme.
8. **Operational.** The first background launch exited with code 2 and no log, most likely the `/usr/bin/time -v`
   wrapper in background mode. It was relaunched without the wrapper, and the runner's resumability was confirmed
   (finished keys are skipped).

## 5. Proposed changes for the scaled run

The operational definitions finally adopted are those of `preregistration/phase3_prereg.md`.
- Datasets: ~12–15 binary tabular datasets, biomedical first, preferring ≥ 1000 rows; exact list to be fixed
  before running.
- Fix issues 1–7 as proposed.
- Keep H1–H6 exactly as written. For H1, apply the float tolerance chosen in issue 2.
