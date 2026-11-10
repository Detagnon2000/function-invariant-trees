# Pre-registration H8 (real cross-format shift) and H2′ (post-hoc) — committed BEFORE running exports at scale and learners

Date 2026-10-09. Original verdicts (H1–H7, H4) are NOT changed by anything here.

## 1. Exports (fixed)
The same 4,950 trained forests (15 real datasets × 330) are re-fitted deterministically from their stored configs.
Each refit is asserted identical to the stored arrays. Each forest is then exported three ways:
- **E1 Treelite**: official importer `treelite.sklearn.import_model` (treelite 4.7.2). Single trees are wrapped in a
  1-tree RandomForest shell, because the importer accepts ensembles only. Library predictions come from
  `treelite.gtil.predict`.
- **E2 ONNX**: official converter skl2onnx 1.20.0, `FloatTensorType` input (standard usage), ai.onnx.ml opset 3,
  `TreeEnsembleClassifier`. Library predictions come from onnxruntime 1.31.0.
- **E3 XGBoost format**: *our* converter writes an XGBoost 3.2 JSON model in XGBoost's convention (left iff
  `x < split_condition`, float32 conditions, naive `float32(θ)` copy, leaves = p₁/T, sum of trees). It is loaded and
  predicted by xgboost 3.2.0 itself. **Labelled simulated**: no official sklearn-RF → XGBoost exporter exists.

**What the learners see.** Each export is parsed back from the library's own serialisation (Treelite JSON dump, ONNX
node attributes, XGBoost `save_raw('json')` after loading) into our forest arrays:
- structure, thresholds as stored in the file (E3: `x < c` represented as `x ≤ nextafter(c, −∞)`);
- leaf class-probability vectors recovered from the stored leaf values.

Training-count fields present in some formats are ignored.

## 2. Functional agreement (measured, descriptive) and case assignment rule
For every forest and export:
- **Runtime agreement** with sklearn's own `predict_proba` on (i) up to 2,000 test inputs and (ii) 400
  threshold-hitting probes. A probe is a random test row with one coordinate set to a split threshold θ,
  `nextafter(θ, ±∞)`, or `float32(θ)`. Reported: fraction of differing class predictions and max |Δp₁|.
- **Parse fidelity**: our evaluator on the parsed export vs the library's predictions, on float64 inputs and on
  float32-cast inputs.

**Case rule (fixed now).** An export is **case (a), exactly functionally equivalent at runtime**, iff, pooled over all
forests of all 15 datasets:
- 0 differing class predictions on test inputs **and** on probes; and
- max |Δp₁| ≤ 1e-6 (allowing float32 storage of outputs).

Otherwise it is **case (b), slightly different**, and the measured fractions are reported. If no export falls into
a case, that case is reported as "not realised" (no verdict).

Known before running (from a 13-forest smoke test, disclosed here): sklearn's runtime casts inputs to float32, so even
Treelite (float64 comparisons) can disagree with sklearn on threshold-hitting probes. The rule above is applied as
written regardless.

## 3. Learners and protocol (same as the scaled study)
- Same 15 datasets, 5 group-folds × 5 seeds, same training code.
- Models trained on the ORIGINAL training forests:
  - M1 (MLP, GB; M1*);
  - **M1h** (hard-vote leaf map; MLP, GB; M1h*);
  - M4 (GB, MLP; M4*);
  - M5;
  - M2a.
- Each is evaluated on the original test forests and on each export's parsed test forests.
- Metric: ΔMAE_E = MAE(export E) − MAE(original), aggregated to fold-level means (n = 5 per dataset).
- Reproduction check (reported, not a criterion): MAE on the original test forests vs the scaled study, for the same
  (model, dataset, fold, seed).

## 4. H8 — prediction and kill criterion (fixed now)
**Prediction.** Invariant models (M1*, M1h*, M2a) stay stable under exports, while hand-crafted (M4*) and
unconstrained (M5) baselines drift.

Per export E and dataset, define:
- **baseline drift** = M4* or M5 has ΔMAE_E significantly > 0 (one-sided paired t over 5 fold-level means,
  α = 0.05);
- **invariant stability** = none of M1*, M1h*, M2a has ΔMAE_E significantly > 0 (same test).

Per export E:
- **KILLED** if baseline drift occurs on ≤ 5 of 15 datasets, i.e. neither baseline drifts on ≥ 10 of 15;
- **SUPPORTED** if baseline drift occurs on ≥ 10/15 **and** invariant stability holds on ≥ 10/15;
- **INCONCLUSIVE** otherwise.

Per case (a)/(b): the verdicts of the exports in that case, reported separately (not pooled).

**Bug condition** (case (a) exports only): any invariant model with |ΔMAE| > 1e-4 on any dataset is a bug, to be
fixed before reporting.

## 5. H2′ (POST-HOC; clearly labelled; original H2 verdict "KILLED" stands)
Same rule as H2, using the rows of this run: M1h* vs M4*.
- **"H2′ KILLED"** if M4* is within error bars of, or better than, M1h* on ≥ 10/15 datasets.
- **"H2′ SUPPORTED"** if M1h* beats both M4* and M5 (95% CI of the paired difference < 0) on ≥ 10/15.
- Otherwise not supported.

This is a post-hoc test of a corrected architecture designed after seeing H2/H4. It is exploratory evidence only and
cannot rescue H2.
