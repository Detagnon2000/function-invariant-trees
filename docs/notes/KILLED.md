# KILLED ideas (with reasons)

## K1 (2026-10-08, Phase 0): "Completeness of local rewrites for functional equivalence of decision trees" as a NEW result
- Killed as a novelty claim. For abstract (independent) tests it is KNOWN:
  Cockett, "Discrete decision theory: manipulations", TCS 54 (1987) — abstract states the manipulation identities are
  complete under a coalgebraic interpretation (full text not yet read; details UNSURE);
  Bergstra & Ponse, "Proposition algebra", ACM TOCL 12(3) 2011 — static valuation congruence axiomatised by
  CP + contraction + CPstat (= our redundancy + commutation; idempotence derivable), T/F leaves.
- What survives: the threshold-atom extension with arbitrary leaf set (expected routine), a Lean formalisation, and
  careful separation of ~, ~_D, and monotone-group orbits. None of these passes G3 on its own.

## K2 (2026-10-08, Phase 0): "Fold + Bag = CDL-derived architecture on forests" as a categorical contribution
- Fails G3: a fold with a tied node rule is a recursive neural network (Frasconi, Gori & Sperduti 1998; Goller & Küchler
  1996), with universality already in Hammer (ESANN 1999); Bag + sum is Deep Sets (Zaheer et al. 2017).
- Moreover Deep Sets over tree-wise invariant encoders is NOT forest-invariant (phase0.md P2); the correct constraint
  is linearity in semantics (P3), which is elementary.

## K3 (2026-10-08, Phase 1): C2 as literally stated ("every forest-invariant ADDITIVE encoder is integration against a
## finitely additive vector measure")
- False in ZFC: ψ(f) = h(f(0)) with h a non-linear additive (Hamel) map ℝ→ℝ is additive and forest-invariant but not
  integration against any real-valued finitely additive measure. Correct statement (phase1.md Thm 8): additive ↔
  Hom_ℤ-valued finitely additive measures; ℝ-linear (⇐ any continuity in leaf values) ↔ matrix-valued measures.

## K4 (2026-10-08, Phase 1): "finite-dimensional continuous invariant folds are probes at ≤ k points" WITHOUT a
## connectedness/equational-carrier hypothesis
- False: phase1.md Prop 7 (Cantor-set + Tietze construction gives a continuous, invariant, injective fold into ℝ).
  True versions: affine carriers (Thm 5), connected manifold carriers satisfying the identities everywhere (Thm 6).

## K5 (2026-10-09, Phase 3, pre-registered H2): "functional invariance does not help accuracy prediction at this scale"
- Pre-registered kill criterion met: M4* (hand-crafted, readout selected on validation) within error bars of or better than
  M1* (invariant learned-measure features) on 13/15 datasets (threshold ≥ 10). M1* significantly better on 2/15 only.
  Details: docs/notes/phase3.md §2.

## K6 (2026-10-09, Phase 3, recorded per pre-registration): forest-level linearity (P3) does not improve accuracy prediction
- H5 not supported: M1 (forest-invariant) beats M1nl (tree-invariant only) on 3/15 datasets for forests with ≥ 3 trees.
  The invariance difference is real mechanistically (cross-tree transfers move M1nl by up to 2.9 sd, M1 by ≤ 4e-5) but
  irrelevant on naturally trained forests.

## K7 (2026-10-09, Phase 3): the data-free cross-dataset variant M1x (exchangeable measures + forest-intrinsic threshold
## standardisation)
- Within-dataset Spearman 0.08 on held-out datasets vs 0.37 for hand-crafted statistics (M4x-GB); worse than M4x-GB on
  15/15. Not worth pursuing in this form.

## Note (not a kill): H4 failure traced to a design error
- M1's leaf map is linear in leaf probabilities; exact single-tree accuracy (phase2 Prop A) needs the argmax leaf map.
  With TRUE measures the probability leaf map caps R² at 0.56 (gmm5) / 0.94 (checker). The architecture spec
  (architecture.md a.4), not the measure family, is the main cause. Fix candidate: leaf map onehot(argmax y) (tree-level
  invariance preserved by RC1; forest-level requires a different treatment of hard votes).

## K8 (2026-10-13, Phase 3b, pre-registered H8): "invariance protects against real cross-format exports"
- KILLED for all three exports (Treelite official, ONNX official, XGBoost-format via own converter): baseline drift on
  0/15, 1/15, 3/15 datasets (kill if ≤ 5). Real exports preserve tree structure and perturb thresholds/leaf values only at
  float32 precision; hand-crafted and unconstrained baselines are essentially unaffected (|ΔMAE| < 1e-5). Case (a)
  (exactly equivalent exports) not realised: sklearn's runtime casts inputs to float32. Details: docs/notes/phase3b.md §3.
- Side finding: the hard-vote leaf map (M1h) is fragile under float32 exports (11,384 tie-leaf vote flips) — a
  trade-off between exactness for accuracy (Prop A) and numerical robustness.

## Note (not a kill): H4′ FAILS as pre-registered (gmm5 0.409, checker −0.015) but exploratory evidence points to sample
size (R² 0.80–0.82 at 500 training trees vs ~0.3 at 120); oracle ceiling with hard votes is 1.0.
## Note: H2′ (post-hoc) NOT SUPPORTED (M4* within EB or better on 8/15; M1h* beats both on 6/15) — original H2 KILLED stands.

## K9 (2026-10-14, Phase 3c, pre-registered H9): "invariance protects against pruning and leaf-merging compression"
- KILLED for R1 (cost-complexity pruning, ccp_alpha 0.005): invariant advantage on 1/15 datasets (kill if ≤ 5).
- KILLED for R2 (bottom-up sibling-leaf merge, |Δp₁| ≤ 0.1): 0/15.
- Reason: both pipelines keep the ensemble's syntax close to the original (same trees, fewer nodes). Hand-crafted (M4*)
  and unconstrained (M5) baselines do not degrade (all fold-mean |ΔMAE| ≤ 0.006), so there is nothing to protect
  against. Same mechanism as K8.
- NOT killed: R3 born-again single tree, SUPPORTED 13/15. Baselines degrade +47% (M4*) and +69% (M5) relative MAE;
  invariant models do not. Details: docs/notes/phase3c.md §3.

## Note (not a kill): H4″ (pre-registered learning curve) PARTIAL
- syn_checker2 reaches the criterion (R² 0.962 at n = 2000 > 0.95); syn_gmm5 does not (0.909).
- R² rises monotonically with n on both laws, so H4′'s failure was mainly sample size. UNSURE whether gmm5 crosses
  0.95 with more data.

## K10 (2026-10-15, Phase 3d, pre-registered secondary H10[M1h*]): "the hard-vote invariant model is stable under distillation"
- KILLED: stable on 7/15 datasets (rule: killed if ≤ 7). Hard votes turn small probability changes into vote flips.
  The primary H10[M1*] (soft leaf map) is SUPPORTED, 14/15.

## Note (not a kill): H11 INCONCLUSIVE (8/15)
- "The invariant measure model degrades less than a learned-probe functional model" is not shown. Both are exactly
  invariant and neither degrades. The claimed advantage of M1's specific construction over other functional models
  is unsupported. In point estimates, M2L is the better accuracy predictor on original forests (secondary, 15/15
  sign, 0/15 Holm).
