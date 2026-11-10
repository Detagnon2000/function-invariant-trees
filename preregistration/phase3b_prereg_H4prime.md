# Pre-registration H4′ (corrected leaf map) — committed BEFORE running

Date 2026-10-09. Context: H4 FAILED (notes/phase3.md); post-hoc diagnosis D2 traced the failure to M1's leaf map being
linear in leaf class-probabilities, whereas exact single-tree accuracy (phase2 Prop A) is
`acc_P(t) = Σ_ℓ P(X ∈ box_ℓ, Y = argmax y_ℓ)`, i.e. needs the hard-vote leaf map. The original H4 verdict is NOT
changed or replaced; H4′ is a new, separate test of the corrected architecture.

## Corrected architecture M1h
Identical to M1 (architecture.md a.2–a.5) except the leaf map: `y_ℓ ↦ onehot(argmax_k y_ℓk)` (ties → lowest class index,
matching sklearn's `predict`). This is a parameter-free preprocessing of leaf values. Tree-level invariance is preserved
(RC1 holds for any κ(y,·) finitely additive in the region). Forest-level (averaging) invariance is NOT preserved in general
(per-tree argmax is not additive across trees); irrelevant for H4′ (single trees).

## Setup (identical to H4)
Synthetic zoo `zoo_scaled/syn_gmm5`, `zoo_scaled/syn_checker2` (200 single trees each, exact oracle accuracies),
same 5 group-folds × 5 seeds, J ∈ {16, 64}, M = 4, readouts MLP (end-to-end) and GB (on trained z), same training
protocol and code path (`run_scaled.py --task synth`), models named M1h-*/M1hJ64-*.

## Criterion (identical to H4)
R² per run → mean over seeds per fold → mean over 5 folds. **H4′ HOLDS** iff the best such mean R² over the four
M1h variants exceeds 0.95 on **both** synthetic datasets; otherwise **H4′ FAILS**.
Reported alongside (not a criterion): oracle ceiling of the hard-vote leaf map with TRUE measures (should be R² = 1 by Prop A).
