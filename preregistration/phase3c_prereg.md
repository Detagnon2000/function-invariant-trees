# Pre-registration Phase 3c: H4″ learning curve and H9 genuine restructuring — committed BEFORE running

Date 2026-10-13. Earlier verdicts (H1–H8, H4′, H2′) are not changed by anything here. Model "M1h" now means the
hard-vote leaf map **with the tie rule** (architecture.md addendum). After Phase 3c: no new experiments (human decision).

## A. H4″ — learning curve for exact single-tree accuracy

**Setup**
- Laws: `syn_gmm5`, `syn_checker2` (same generators, same exact oracle).
- Fresh pool of 3,000 single trees per law, from the same configuration sampler as the synthetic zoo (DT,
  hyperparameter grid, subsample ∈ {50,100,200,500}), generator seed 4242.
- Fixed test set: 500 trees. Fixed validation set: 200 trees. Training pool: the other 2,300.
- Training sizes **n ∈ {120, 250, 500, 1000, 2000}** (fixed). For each n and seed ∈ {0..4}, an independent random
  subset of size n is drawn from the training pool.
- Model: M1h with J = 16, M = 4, and the same training protocol as H4/H4′ (AdamW, ≤ 150 epochs, patience 20 on
  validation MAE, batch budget as before). Readouts: MLP (end-to-end) and GB (on the trained z). **M1h\*** = readout
  chosen by validation MAE.
- Targets are exact accuracies (oracle). Metric: R² on the 500 test trees.

**Report.** R² vs n per law: mean ± sd and 95% t-interval over the 5 seeds, for M1h*, M1h-MLP and M1h-GB. Oracle
ceiling with the tie rule: 0.986 / 0.996.

**Criterion (fixed).** Per law: "reaches criterion" iff mean R²(M1h*) at n = 2000 > 0.95.
- **H4″ SUPPORTED** (H4′'s failure is explained by sample size) iff both laws reach the criterion.
- **KILLED** iff neither does.
- **PARTIAL** otherwise.

Also reported: whether mean R² increases with n (descriptive, no test).

## B. H9 — genuine restructuring

**Pipelines** (fixed parameters). Each is applied to every one of the 4,950 forests (15 real datasets × 330).
Forests are refit deterministically from stored configs; refit identity is asserted.
- **R1 cost-complexity pruning:** refit with the same configuration and seed plus `ccp_alpha = 0.005`. sklearn grows
  the same tree and then applies minimal cost-complexity pruning.
- **R2 leaf-merging compression:** bottom-up, merge two sibling leaves into one leaf when |p₁(left) − p₁(right)| ≤ 0.1.
  The merged value is the weighted average by training-sample counts (training counts are used by the pipeline only,
  never shown to learners). Repeat until no merge applies.
- **R3 born-again single tree** (Breiman–Shang style distillation):
  - Synthetic inputs: all pool rows (capped at 2,000), plus 2,000 rows drawn by independent per-feature resampling
    of pool values (seed 0).
  - Labels: the forest's soft prediction p₁.
  - Fit: `DecisionTreeRegressor(min_samples_leaf=5, random_state=0)`.
  - Result: a single tree with leaves (1 − p, p) replaces the whole forest (T → 1).

**Functional agreement** (descriptive), per pipeline, on the dataset's test inputs (float32-cast, as sklearn):
- fraction of class predictions changed;
- mean and max |Δp₁|;
- change in true test accuracy;
- change in size (nodes, trees).

**Targets.**
- **Primary:** the restructured forest's own true test accuracy (class = p₁ > 0.5; inputs cast to float32 as in
  sklearn; checked to reproduce stored accuracies on the original forests).
- **Secondary:** the original forest's accuracy.

**Learners and protocol** (same as the scaled study)
- Same 15 datasets, 5 group-folds × 5 seeds.
- Models trained on ORIGINAL training forests: M1 (MLP, GB → M1*), M1h (tie rule; MLP, GB → M1h*), M4 (GB, MLP →
  M4*), M5, M2a.
- Evaluated on original test forests and on each pipeline's restructured test forests.
- Per run: ΔMAE_R = MAE(restructured test forests, primary targets) − MAE(original test forests); aggregated to
  fold-level means.

**Prediction.** Invariant models degrade less than hand-crafted and unconstrained baselines.

**Test per pipeline and dataset (fixed).** Let D_inv = ΔMAE of **M1\*** (primary invariant model) and
D_base = min(ΔMAE of M4*, ΔMAE of M5), the least-degrading baseline, per fold-level mean. "Invariant advantage" on a
dataset iff D_base − D_inv > 0 significantly: one-sided paired t over the 5 fold-level means, α = 0.05.

**Verdict per pipeline.**
- **SUPPORTED** iff advantage on ≥ 10/15 datasets;
- **KILLED** iff advantage on ≤ 5/15;
- **INCONCLUSIVE** otherwise.

M1h* and M2a are reported with the same test (secondary). The secondary-target analysis is reported descriptively.
