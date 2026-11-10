# Final details for the paper (from existing code and artifacts only; no new runs)

Written 2026-10-15. Sources: `experiments/zoo.py`, `data.py`, `run_scaled.py`, `run_h8.py`, `run_h9.py`, `p3d.py`,
`models.py`, the stored `meta.jsonl` files of `experiments/zoo_scaled/`, and the result files named below.

## 1. Forest generation (the model zoo)

### 1.1 Hyperparameter grid (`zoo.GRID`, scaled study)

| hyperparameter | values | notes |
|---|---|---|
| `kind` | `dt` (DecisionTreeClassifier), `rf` (RandomForestClassifier), `et` (ExtraTreesClassifier) | synthetic laws: `dt` only |
| `n_estimators` | 3, 10, 30 | forced to 1 for `dt` |
| `max_depth` | 1, 2, 3, 4, 6, 8, None | stored as −1 for None |
| `min_samples_leaf` | 1, 5, 20 | |
| `max_features` | `"sqrt"`, 0.5, 1.0 | also applied to `dt` (random feature subset at each split) |
| `subsample` (training rows) | 50, 100, 200, 500 | set by `--subsample 50,100,200,500`; capped at the pool size |
| `label_noise` | 0.0, 0.1, 0.3 | fraction of training labels flipped |

- **Fixed for every estimator:**
  - criterion `gini` (sklearn default);
  - bootstrap = sklearn default (RF yes, ET no);
  - `ccp_alpha = 0` (H9's pruning pipeline R1 uses 0.005);
  - `n_jobs = 1`;
  - `random_state = model_seed`.
- **Commands** (as run):
  - real datasets: `python zoo.py --per-dataset 330 --datasets <15 datasets> --subsample 50,100,200,500`;
  - synthetic laws: `python zoo.py --per-dataset 200 --datasets syn_gmm5,syn_checker2 --subsample 50,100,200,500`;
  - both with `FOREST_ZOO=zoo_scaled` and the default `--seed 12345`.
- **The pilot zoo is different** (`experiments/zoo/`, Phase 3 pilot only): 167 forests on 3 datasets,
  `subsample ∈ {50, 100, 200, all}`. It is not used in any reported verdict.

**Realised marginals (15 real datasets, 4,950 forests):**
- `kind`: dt 1,678 / et 1,711 / rf 1,561;
- `max_depth`: 693–736 per value;
- `min_samples_leaf`: 1,637–1,675 per value;
- `max_features`: 1,638–1,670 per value;
- `label_noise`: 0.0 1,689 / 0.1 1,693 / 0.3 1,568;
- effective `subsample`: 50 (1,239), 100 (1,255), 200 (1,094), 500 (876), plus pool-capped sizes 162, 341, 350,
  449, 461 on the smaller datasets.

### 1.2 How the 330 configurations per dataset were sampled (`zoo.sample_config`)
- **Generator:** one `numpy.random.default_rng([12345, index of dataset in REAL + SYNTH])` per dataset.
- **Configurations:** 330 configurations `i = 0..329` drawn sequentially. Each hyperparameter is drawn
  **independently and uniformly** from its value list, so this is random sampling from the grid of
  3·3·7·3·3·4·3 = 6,804 combinations, not a full factorial design. For `dt` the drawn `n_estimators` is discarded
  (the draw is still consumed).
- **Model seed:** `model_seed` is drawn from the same generator, one per configuration. All 5,350 forests (real and
  synthetic) have distinct model seeds.
- **Group:** `group = i mod 5`, deterministic round-robin, giving 66 forests per group per dataset. Groups define the
  folds (test group k, validation group k+1, training the other three).
- **H4″ learning-curve pool** (Phase 3c): 3,000 single trees per synthetic law from the same sampler with generator
  `[4242, law index]`.

### 1.3 What groups share, and what they do not

| item | shared? | mechanism |
|---|---|---|
| Training-row subsample | **shared within a group, not across groups** | rows drawn with `default_rng(1000·group + 7)`, `choice(pool size, n, replace=False)`. Forests of the same group with the same effective size `n` use **identical** rows; other sizes come from the same seed but are not nested. The seed does not depend on the dataset. |
| Label-noise realisation | **not shared** | flips drawn with `default_rng(model_seed)` on the subsample, distinct per forest. If a sample ends up single-class, the first label is flipped. |
| Model randomness (bootstrap, feature subsets, ET thresholds) | **not shared** | `random_state = model_seed`, per forest |
| Preprocessing | **shared by all forests of a dataset** (not group-specific) | fixed split `data.split`: permutation with seed 0, 40% test capped at 5,000 rows, the rest is the pool. Missing values imputed with pool medians. Categorical columns are ordinal category codes. No scaling. Positive class as listed in `data.OPENML` (the minority class where unlisted). breast_cancer: sklearn's labels. |
| Test inputs for the targets | shared by all forests of a dataset | each forest's target is its accuracy on the same held-out test rows |

**Correction (2026-10-15): different groups CAN share individual training rows.** Each group draws its subsample
with its own seed (`default_rng(1000·group + 7).choice(pool, n, replace=False)`) from the **same** pool. Draws are
independent across groups, so two groups share about `n / pool` of their rows. When `n` is capped at the pool size,
**every group trains on the full pool**. Groups therefore separate the *draws*, not the *rows*.
Measured by reproducing the draws (`experiments/results/subsample_overlap.csv`), as the mean pairwise overlap
`|S_g ∩ S_h| / n` between groups:

| dataset | pool | realised sizes (forest count) | overlap at n = 50 / 100 / 200 / largest |
|---|---|---|---|
| breast_cancer | 341 | 50 (75), 100 (101), 200 (75), 341 (79) | 0.14 / 0.29 / 0.59 / 1.00 |
| diabetes | 461 | 50 (95), 100 (76), 200 (72), 461 (87) | 0.11 / 0.22 / 0.44 / 1.00 |
| heart_statlog | 162 | 50 (93), 100 (78), 162 (159) | 0.28 / 0.62 / — / 1.00 |
| ilpd | 350 | 50 (82), 100 (88), 200 (78), 350 (82) | 0.14 / 0.30 / 0.58 / 1.00 |
| blood_transfusion | 449 | 50 (86), 100 (84), 200 (81), 449 (79) | 0.09 / 0.23 / 0.44 / 1.00 |
| mammography | 6,710 | 50 (75), 100 (90), 200 (77), 500 (88) | 0.00 / 0.01 / 0.03 / 0.07 |
| eeg_eye_state | 9,980 | 50 (97), 100 (80), 200 (69), 500 (84) | 0.01 / 0.01 / 0.02 / 0.05 |
| sick | 2,263 | 50 (91), 100 (70), 200 (82), 500 (87) | 0.02 / 0.04 / 0.09 / 0.21 |
| spambase | 2,761 | 50 (92), 100 (83), 200 (71), 500 (84) | 0.01 / 0.03 / 0.07 / 0.19 |
| banknote | 823 | 50 (74), 100 (80), 200 (90), 500 (86) | 0.04 / 0.12 / 0.23 / 0.60 |
| credit_g | 600 | 50 (70), 100 (91), 200 (76), 500 (93) | 0.07 / 0.17 / 0.33 / 0.83 |
| magic_telescope | 14,020 | 50 (62), 100 (94), 200 (92), 500 (82) | 0.01 / 0.01 / 0.01 / 0.04 |
| phoneme | 3,242 | 50 (77), 100 (88), 200 (73), 500 (92) | 0.01 / 0.03 / 0.06 / 0.15 |
| kc1 | 1,265 | 50 (81), 100 (77), 200 (81), 500 (91) | 0.04 / 0.08 / 0.16 / 0.39 |
| ozone_8hr | 1,520 | 50 (89), 100 (75), 200 (77), 500 (89) | 0.03 / 0.06 / 0.14 / 0.34 |

- **Within a group:** forests of the same size use identical rows (same seed, fresh generator).
- **Never shared:** label-noise flips and model seeds are per forest, so even forests trained on the same rows differ.
- **Consequence.** The group folds are **not** leakage-free with respect to training data. On the five small
  datasets, the forests at the capped size were trained on exactly the same rows in *every* fold: about a quarter
  of each dataset's forests, and about half on heart_statlog (159 of 330).
  - This shared training data is common to all learners, so it does not by itself favour one model over another in
    the paired comparisons.
  - But it can make within-dataset accuracy prediction easier, and it makes fold-level results positively
    correlated. That correlation is one reason the Nadeau–Bengio correction (Phase 3d) is appropriate; the earlier
    uncorrected paired t-tests understate the variance.
- The phrase "leakage-free splits" in `zoo.py`'s comment and in the pre-registration texts (left unchanged) refers to
  separated draws only.

## 2. M2L (learned probes; Phase 3d)
- **Probes:** **P = 32**, equal to M1's embedding width (J·K = 16·2).
  - Probe p is `x_p = med + iqr ⊙ G(u_p)`, with latent `u_p ∈ ℝ⁸` initialised N(0, 1).
  - `G = Linear(8, h) ∘ Linear(h, d)`, a deep linear generator with no activation and PyTorch default
    initialisation.
  - `med` and `iqr` are per-feature statistics of the fold's training-forest thresholds.
  - `h = round((191·d − 256)/(d + 9))` matches the parameter count to M1. Realised M2L/M1 ratio: 0.999–1.002.
- **Feature:** the forest's class-1 probability at `x_p`.
  - **Forward pass:** exact (hard) leaf membership, `lo < x ≤ hi` on every constrained feature.
  - **Backward pass:** a logistic surrogate (straight-through). Soft membership is
    `Π_f [σ((hi_f − x_f)/s_f) − σ((lo_f − x_f)/s_f)]`.
- **Soft-split temperature:** **no schedule; constant** `s_f = s_rel · iqr_f` with **s_rel = 0.1**.
  - Chosen by the pre-registered pilot rule: diabetes and spambase, fold 0, seed 0. 0.1 passed on both; the fallback
    0.3 was not needed.
  - Validation and test always use the hard (exact) values.
- **Readout:** identical to M1's, LayerNorm(32) + MLP 32→64→64→1 (GELU).
  - GB alternative: 200 trees, depth 3, lr 0.05, subsample 0.8, on the trained hard probe features.
  - M2L* = the readout with the lower validation MAE.
- **Optimisation budget:** identical to M1.
  - AdamW, lr 3·10⁻³, weight decay 10⁻⁴, ≤ 150 epochs.
  - Early stopping on validation MAE with patience 20; best weights restored.
  - Batches up to 200,000 leaf–feature pairs and ≤ 32 forests. Targets standardised with the training mean and sd.
  - Realised epochs (MLP readout): median 38 for M2L vs 41 for M1.
- **Measured compute** (training only, CPU). Hardware: Intel i5-8250U, 4 cores, WSL2, one torch thread per worker,
  two workers running concurrently. Units: median ms per forest per epoch, computed as
  `train_time_s / (epochs · (n_train + n_val))`, i.e. one forward+backward pass on each training forest plus one
  forward pass on each validation forest.

  | | median wall time per run | median epochs | ms per forest-epoch: median | range over datasets |
  |---|---|---|---|---|
  | M1 (MLP readout; H9 rows) | 64.6 s | 41 | 6.0 | 2.4 (mammography) – 13.2 (spambase) |
  | M2L (MLP readout; Phase 3d rows) | 10.5 s | 38 | 1.2 | 0.5 (mammography) – 2.3 (spambase) |

  - **Caveat:** M1's `train_time_s` also includes evaluating the trained model on the original test forests and on
    three restructured test sets (the H9 hook, 4 × 66 forests). M2L's covers training only. M1's number is therefore
    an upper bound. The evaluation part is small next to ~41 epochs over 264 forests, but it was not separated.
  - Per-forest **inference** time was not recorded for either model.

## 3. Target used in each shifted evaluation

| evaluation | shifted forests | target used for MAE on shifted forests | function preserved? |
|---|---|---|---|
| **H7** (Phase 3; S1 rewrites, S2 compression) | exact rewrites of the test forests | **original forest's accuracy** (`yte`, `run_scaled.shift_and_invariance`) | yes, exactly: max \|ΔEval\| on the check inputs 1.4·10⁻¹⁵ (`shift_maxdev`), so own accuracy = original accuracy |
| **H8** (Phase 3b; Treelite, ONNX, XGBoost-format exports) | parsed exported forests | **original forest's accuracy** (`yte`, `run_h8.py`) | not exactly. Runtime vs sklearn on test inputs, mean fraction of test points with a different class: E1 9.6·10⁻⁵, E2 1.3·10⁻⁶, E3 1.4·10⁻³; forests with any difference: E1 4.0%, E2 0.02%, E3 17.8%; max per forest: 2.8%, 0.65%, 6.2% (`results/h8_export_agreement.csv`). The pre-registration does not name the target explicitly; the code uses the original accuracy. |
| **H9** (Phase 3c; R1 pruning, R2 leaf merge, R3 distillation) | restructured forests | **primary: the restructured forest's own accuracy** (`restructure.acc_of`, class = p₁ > 0.5 on float32-cast test inputs). **Secondary: the original accuracy** (`mae_<R>_origtgt`). Both reported. | no (R3 changes 2.25% of class predictions on average) |
| **Phase 3d** (H10–H12, secondary analyses) | R3 distilled trees | **the distilled tree's own accuracy** (stored R3 targets) for every ΔMAE: M1* (stored H9 primary), M2L*, M4D*, M5D. M2L rows also store the original-target MAE (`mae_R3_origtgt`, unused in verdicts). The controls' 30% distilled training forests are trained on their own accuracies too. | no |

- **Tie convention:** a single difference between the two target sources affects one forest, by 0.0004
  (docs/notes/methods_details.md §3).
- **Ground-truth convention** for the original forests: sklearn `predict`.
- **H4/H4′/H4″ and H1–H6:** no shifted evaluation. Targets are each forest's own (exact or test-set) accuracy.
