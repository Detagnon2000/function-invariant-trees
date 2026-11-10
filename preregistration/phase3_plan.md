# Phase 3 — Experimental plan (for review; nothing run yet)

All CPU, small. Python venv with pinned versions recorded in `experiments/ENV.md`. Note: Python 3.14 may lack CPU
torch wheels, so plan for a conda env with Python 3.11/3.12. Seeds are fixed and logged for zoo generation, splits
and model init.

## 1. Model zoo

**Datasets (binary classification, to keep labels simple).**
- *Synthetic, with known law `P`* (exact accuracies and integrals available):
  - Gaussian mixtures (d ∈ {2, 5, 10});
  - axis-aligned checkerboards;
  - one rotated-boundary task (hard for axis-aligned trees).
  - Test accuracy is computed from `P` exactly or by Monte Carlo with 10⁶ samples.
- *Real*: ~12 small OpenML/sklearn tabular datasets with d ≤ 20 and n ≤ 5000 (e.g. breast-cancer, banknote,
  diabetes, spambase subset, credit-g, phoneme, …). Exact list fixed before running, with versions/IDs.

**Forests.** sklearn `DecisionTreeClassifier` (T = 1), `RandomForestClassifier`, `ExtraTreesClassifier`; optionally
`GradientBoostingClassifier` (score sums). Hyperparameter grid:
- n_estimators ∈ {1, 3, 10, 30};
- max_depth ∈ {1, 2, 3, 4, 6, 8, None};
- min_samples_leaf ∈ {1, 5, 20};
- max_features ∈ {sqrt, 0.5, 1.0};
- training-subsample size ∈ {50, 200, 1000};
- label-noise rate ∈ {0, 0.1, 0.3};
- 5 seeds.

Subsample ~150–300 configurations per dataset, giving ≈ 4–6k forests in total (minutes on CPU).
Stored per forest:
- the structure (per tree: node arrays; per leaf: box bounds and class-probability vector);
- training accuracy and OOB score where defined;
- test accuracy on a large held-out set never shown to models;
- hyperparameters and seed.

## 2. Tasks

- **T1 (within-dataset accuracy prediction).** Input: the forest only. Target: test accuracy. Split forests by
  training-subsample seed group (no shared training subsamples across splits).
  Metrics: MAE, Spearman ρ, R².
- **T1b (cross-dataset).** Leave-one-dataset-out. Input: the forest plus *unlabelled* training inputs (for rank
  encoding of thresholds, phase2 D2, and for data-conditioned measures). No test data. Same metrics.
- **T2 (functional-equivalence detection).** Pairs `(F, F')`:
  - *Positives*: random chains of exact rewrites:
    - idempotent split insertion `node(a,t,t)`;
    - contraction/expansion;
    - commutation of tests;
    - splits implied by ancestors;
    - tree reordering;
    - for score forests, adding the cancelling stump pair of phase0 P2.
  - *Hard negatives*:
    - one threshold moved across ≥ 1 data point;
    - one leaf value changed;
    - one rewrite that alters the function on a small box.
  - *`~_D` negatives*: threshold moved within a data gap (equal on `D`, different on `ℝ^d`). This is reported
    separately, to show which models implement `~` versus `~_D`.
  - Metrics: AUROC, TPR at 1% FPR, and invariance error `‖φ(F) − φ(F')‖` on positives (must be exactly 0 for
    invariant models; this is the sanity check).
- **T3 (synthetic exactness check, phase2 Prop A).** Single trees on synthetic `P`. Does the RCF with learned
  product-mixture measures recover test accuracy (R² → 1 as `J` grows)? Also compare the learned `μ_y` with the true
  `P(X ∈ ·, Y = y)` on random boxes.

## 3. Models

- **M1 RCF-LM (derived architecture).** `J ∈ {4, 16, 64}` product-mixture measures with logistic-mixture CDFs per
  feature; `κ(y,R) = Σ_j μ_j(R) M_j y` (linear in leaf probability vectors). Forest embedding
  `= mean_t rfold(t)(ℝ^d) ∈ ℝ^J`, then MLP readout. Exactly `~_F`-invariant.
  - **M1-nl ablation**: non-linear `g_j(y)` per leaf plus DeepSets over trees (tree-invariant, not
    forest-invariant). Tests the phase0 P2/P3 prediction.
  - **M1-data variant (T1b)**: measures conditioned on a DeepSets embedding of unlabelled training inputs
    (hypernetwork).
- **M2 Probes.**
  - (a) fixed random/grid probes;
  - (b) probes = training inputs, i.e. the prediction vector (`~_D`-exact; a strong baseline);
  - (c) probes including `c⁺`/`±∞` points placed at observed thresholds (to test whether generalised points ever
    matter in practice; expected: no).
  - Readout: MLP over mean predictions, or DeepSets over (probe, prediction) pairs.
- **M3 Canonicalisation.** Only for toy forests (T ≤ 3, depth ≤ 3, d ≤ 3): exact cell table over the union of
  thresholds, rank-encoded, with an MLP on padded tables. Reported as feasibility/cost evidence, not as a
  competitor at scale.
- **M4 Hand-crafted features.** Depth, #leaves, #nodes, per-feature split counts, threshold quantile statistics,
  leaf purity/entropy statistics, n_estimators and hyperparameters (when allowed), training accuracy/OOB (in a
  separate "with training info" track). Learners: gradient boosting and MLP.
- **M5 Unconstrained syntax model.** Per-tree GNN/Tree-LSTM over nodes (features: feature id one-hot, threshold
  rank, leaf probabilities), then DeepSets over trees. **M5+aug**: trained with random exact-rewrite augmentation.

Parameter budgets matched (≤ 100k parameters); identical training budgets (epochs, early stopping on a validation
split of forests).

## 4. Protocol, statistics, diagnostics

- 5 seeds × (for T1) 5 forest-level splits. Report mean ± std and 95% bootstrap CIs. Paired Wilcoxon tests between
  M1 and each baseline across seed×split.
- Diagnostics:
  - invariance error on T2 positives (exact zero for M1/M2; measured for M4/M5);
  - learning curves vs number of training forests;
  - ablations on `J` and `P`;
  - sensitivity to the measure family;
  - wall-clock per forest;
  - learned measures visualised against data density (synthetic).
- Leakage controls: the test set is never an input. In T1b the held-out dataset contributes only unlabelled
  training inputs.

## 5. Hypotheses and kill criteria (decided before running)

- **H1 (sanity).** M1/M2 have exactly zero invariance error on T2 positives; M5 does not, M5+aug reduces it.
  Failure means a bug.
- **H2.** T1 within-dataset: M1 beats M4 and M5 on MAE on ≥ 2/3 of datasets.
  **Kill:** if M4 (hand-crafted) is within error bars of or better than M1 on ≥ 2/3 of datasets, record in
  KILLED.md: "functional invariance does not help accuracy prediction at this scale".
- **H3.** M2(b), the prediction vector on training inputs, is the strongest baseline in the "with training info"
  track. Any M1 advantage must be shown against it; if M2(b) ≥ M1, record it.
- **H4 (T3).** M1 reaches R² > 0.95 on single-tree accuracy for synthetic `P` with `J ≥` the number of mixture
  components. If not, the measure family is inadequate; investigate before real data.
- **H5.** M1 beats M1-nl on forests with T ≥ 3. This tests whether forest-level linearity (P3) matters
  empirically; if not, record it.
- **H6.** `c⁺`/`±∞` probes (M2c) give no measurable gain. Expected; a gain would be surprising and worth
  investigating.

## 6. Deliverables

`experiments/` (zoo generator, models, configs, seeds), `experiments/ENV.md` (versions), result tables with CIs,
`notes/phase3.md` (results, labelled), updates to KILLED.md and SUMMARY.md.
