# Methods details: R3 probability changes, model selection, folds, tie convention

Written 2026-10-14 from existing code and artifacts only. No training was run, and nothing pre-registered changes.

## 1. Distillation pipeline R3: forest vs distilled tree

### 1.1 What the existing artifacts contain
- **Stored per forest** in `experiments/restructure/<ds>.pkl` (`stats`), on the dataset's test inputs cast to
  float32, as in sklearn: `mean_abs_dp`, `max_abs_dp` and `frac_class_changed`.
  - `Δp` is the change in the class-1 probability, distilled tree minus forest.
  - `mean_abs_dp` is the L1 distance under the **empirical test-input distribution**.
- **Not stored:**
  - the trained M1 models (no checkpoints were saved);
  - their learned measures `μ_j`;
  - their embeddings `z`;
  - their per-forest test predictions. `results/h9_within.jsonl` keeps only per-run aggregate MAEs.

  So **the L1 change under each learned measure, the change in M1's embedding, and the per-forest change in M1's
  prediction cannot be reported from existing artifacts.**
- **Recoverable, but not run.** Every H9 run is deterministic: fixed seeds, `TORCH_THREADS=1`. Retraining the M1
  models for a subset of folds and seeds would reproduce them exactly. The three quantities could then be computed:
  - `∫|p_F − p_G| dμ_j` per learned measure (box masses of the leaf-intersection partition);
  - `‖z(F) − z(G)‖`;
  - `|ŷ(F) − ŷ(G)|`.

  That is new computation, so it was not done (experiments are closed).
- **The closest stored quantities about M1** are aggregate, per run (phase3c.md §3):
  - mean relative ΔMAE: M1* −0.8%, M1h* −2.9%, M4* +46.8%, M5 +69.1%;
  - against the original-accuracy targets, mean ΔMAE: M1* −0.0001, M4* +0.0200.

### 1.2 Class-1 probability change, forest → distilled tree (stored stats; 330 forests per dataset)

| dataset | mean \|Δp\|: mean over forests | median | max | max \|Δp\|: median over forests | max | class changed (mean) | \|Δ accuracy\| (mean) |
|---|---|---|---|---|---|---|---|
| breast_cancer | 0.0306 | 0.0143 | 0.3015 | 0.2245 | 1.0 | 0.0365 | 0.0110 |
| diabetes | 0.0235 | 0.0065 | 0.2178 | 0.1208 | 1.0 | 0.0357 | 0.0057 |
| heart_statlog | 0.0168 | 0.0021 | 0.1970 | 0.0438 | 1.0 | 0.0256 | 0.0078 |
| ilpd | 0.0214 | 0.0076 | 0.2755 | 0.0876 | 1.0 | 0.0315 | 0.0060 |
| blood_transfusion | 0.0084 | 0.0007 | 0.1476 | 0.0331 | 1.0 | 0.0103 | 0.0024 |
| mammography | 0.0041 | 0.0005 | 0.1154 | 0.1192 | 1.0 | 0.0038 | 0.0007 |
| eeg_eye_state | 0.0214 | 0.0032 | 0.2548 | 0.1889 | 1.0 | 0.0458 | 0.0047 |
| sick | 0.0106 | 0.0009 | 0.2169 | 0.0611 | 1.0 | 0.0113 | 0.0020 |
| spambase | 0.0173 | 0.0062 | 0.1983 | 0.2428 | 1.0 | 0.0255 | 0.0050 |
| banknote | 0.0105 | 0.0027 | 0.1772 | 0.1874 | 1.0 | 0.0120 | 0.0036 |
| credit_g | 0.0213 | 0.0045 | 0.2532 | 0.0931 | 1.0 | 0.0309 | 0.0050 |
| magic_telescope | 0.0169 | 0.0039 | 0.1756 | 0.3243 | 1.0 | 0.0249 | 0.0029 |
| phoneme | 0.0141 | 0.0020 | 0.2194 | 0.1959 | 1.0 | 0.0191 | 0.0023 |
| kc1 | 0.0096 | 0.0023 | 0.0946 | 0.1077 | 1.0 | 0.0123 | 0.0023 |
| ozone_8hr | 0.0165 | 0.0046 | 0.2154 | 0.1562 | 1.0 | 0.0125 | 0.0026 |

CSV: `experiments/results/r3_prob_change.csv`.

- The distilled trees are close **on average**: mean |Δp| is typically 0.002–0.015 (median over forests). They are
  far apart **somewhere**: on every dataset, at least one forest has a test point where |Δp| = 1.0, i.e. pure
  leaves of opposite classes.
- Because the M1 learned measures were not saved, nothing here measures how much of this change the measures
  actually weight.

## 2. How models and baselines were selected, and how folds were built

### 2.1 Folds (all within-dataset studies: Phase 3, H8, H9)
- **Groups.** Each forest in the zoo has `group = (config index) mod 5` (`zoo.py`). The training subsample of
  dataset rows is drawn with seed `1000·group + 7`, so it is shared within a group and differs across groups.
  Each dataset has 330 forests, 66 per group.
- **Fold k.** Test = group `k`; validation = group `(k+1) mod 5`; training = the other 3 groups
  (`run_scaled.Bundle.fold`). So n_train / n_val / n_test = 198 / 66 / 66. Train, validation and test forests never
  share a subsample *draw*. **Correction 2026-10-15:** they can share individual training rows, and on the five
  small datasets the capped-size forests use the full pool in every group. See final_details.md §1.3.
- **Seeds and splits.** Seeds 0–4 vary only model initialisation, batching and the GB `random_state`. Folds are
  identical across models and seeds. The 5 seeds are averaged within a fold, giving the 5 fold-level means used in
  every per-dataset test.
- **Targets.** The accuracy of each forest on the dataset's fixed held-out test rows (`data.split`, seed
  `SPLIT_SEED`). No learner ever receives these rows. The M2b data-track probes are drawn from the pool (training)
  rows.
- **Preprocessing fitted on training forests only** (`Bundle.fold`):
  - M1's threshold-quantile initialisation (`loc`, `iqr`);
  - M5's node-feature standardisation (`med`, `iqr`);
  - M2a/M2c probe ranges;
  - target standardisation (mean and sd of `y_train`, `train_torch`).
- **Cross-dataset (M1x):** split by held-out dataset.
- **H4″ learning curve:** fixed test (500 trees) and validation (200 trees) sets. Training subsets are drawn from the
  remaining 2,300.

### 2.2 Early stopping and readout selection
- **Early stopping.** Every torch model (M1-MLP, M1h-MLP, M4-MLP, M5, M1nl) is trained for ≤ 150 epochs. It stops
  after 20 epochs without improvement in **validation** MAE, and the best-validation weights are restored.
- **GB readouts.** Fitted on training forests only, with fixed hyperparameters: 200 trees, depth 3, lr 0.05,
  subsample 0.8. No tuning.
- **Starred models.** M1*, M1h* and M4* are chosen per (dataset, fold, seed) between the MLP and GB readouts by the
  lower **validation** MAE (`report_scaled.add_selected`, `report_h8.select`).
  - For the MLP, the validation MAE is the best early-stopping value.
  - For GB, it is the MAE on the validation forests.
- **Under shifts.** In H7, H8 and H9 the same choice is reused on the shifted, exported or restructured *test*
  forests. Validation forests are always original forests.
- **H4″.** M1h* is chosen on the 200 validation trees.
- **No test information enters these selections.**

### 2.3 Where test results enter a rule (disclosure)
- **H9 "best baseline".** `D_base = min(ΔMAE(M4*), ΔMAE(M5))` is computed **per fold from test ΔMAEs**. This uses
  test information, but in the conservative direction: it picks the baseline that degrades least, which makes an
  invariant advantage harder to show. Pre-registered (phase3c_prereg.md §B).
- **H7 and H8 "baseline drift".** The rule is "M4* **or** M5 degrades significantly": a union of two tests at
  α = 0.05 each, without correction. This favours finding drift, i.e. it favours H7 and H8.
  - H8 was killed anyway.
  - H7 under a post-hoc Holm correction falls from 13/15 to 6/15 and stays not killed (`results/stats_corrected.md`).
- **H2 and H2′.** No "best baseline". M4* and M5 are compared separately. The kill rule uses M4*; the support rule
  requires beating both.
- **H4 and H4′ (synthetic).** The verdict uses the **best test R²** over the four M1 / M1h readout variants. This
  is an optimistic selection on test, pre-registered. Both hypotheses failed even so.

## 3. Tie convention for ground-truth accuracies
- **Real datasets (all studies).** `test_acc = mean(m.predict(X_test) == y_test)` (`zoo.train_forest`).
  - sklearn trees cast inputs to float32 internally.
  - A random forest predicts `classes_[argmax(predict_proba)]`, where `predict_proba` averages the per-tree class
    frequency vectors (soft voting). `argmax` returns the first maximum.
  - So an **exact** tie `p₀ = p₁` goes to **class 0**.
  - A mathematical tie that is not exact in floating point is decided by rounding. Example, 3-tree RF on
    magic_telescope: per-tree vectors (½,½), (⅔,⅓), (⅓,⅔) average to `p₀ = 0.49999999999999994`, `p₁ = 0.5`, so
    sklearn returns **class 1**.
- **Synthetic laws (H4, H4′, H4″).** `test_acc = Σ_leaves P_law(leaf box, argmax leaf vector)`, computed exactly
  (`zoo.train_forest`, `data.oracle_box_prob`). `np.argmax` sends exact ties to class 0. These are single trees with
  leaf vectors from counts, so ties are exact.
- **H9 restructured forests.** The targets use `restructure.acc_of`: class 1 iff `mean_trees(p₁) > 0.5`, on
  float32-cast inputs. Exact ties go to class 0, the same as sklearn. But the mean of `p₁` alone can read 0.5 where
  sklearn's separately averaged `p₀` reads 0.49999999999999994.
  - This explains the **magic_telescope 0.0004** reproduction difference (phase3c.md §3.1; previously UNSURE).
  - It occurs in exactly one forest, `magic_telescope_0080` (rf, 3 trees), at 2 of 5,000 test points:
    2/5000 = 0.0004.
  - On all other datasets the evaluator reproduces the stored accuracies exactly.
- **Not a ground-truth convention.** The M1h tie rule (an exact 0.5/0.5 leaf counts half a vote per class) is a
  *feature* convention of the hard-vote leaf map (architecture.md addendum). It differs from the ground-truth
  convention (ties → class 0), which is why the oracle ceiling with the tie rule is 0.986 / 0.996 rather than 1.
