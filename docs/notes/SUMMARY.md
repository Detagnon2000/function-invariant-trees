# SUMMARY — Forests as inputs: a CDL-derived theory of learning on tree ensembles

Status 2026-10-16: Phases 0–3, 3b, 3c, 3d and a post-hoc capacity-matched check complete; experiments closed. Per-dataset tests are uncorrected paired t-tests over 5 folds; a post-hoc Holm correction is in experiments/results/stats_corrected.md (it changes H9[R3]). Experiments closed. Labels: PROVED (Lean) / PROVED (paper) / KNOWN / CONJECTURE.
Lean: `ForestInput/*.lean` (Tree, LinearFold, Additive, Points, Grid, Idempotent, RegionFold). All files build with no
`sorry`; axioms ⊆ {propext, Classical.choice, Quot.sound}. Audit: docs/notes/AUDIT.md.

## 1. Results

| # | Result | Label | G3 | New vs known |
|---|---|---|---|---|
| 1 | Local rewrites (idempotence, transposition, contraction) are complete for functional equivalence of trees with abstract tests | KNOWN (Cockett 1987 [full text unread]; Bergman–Ponse 2011) | — | Known; killed as a novelty claim (K1) |
| 2 | Fold + Bag architecture = recursive net + Deep Sets | KNOWN | FAIL | Killed as a contribution (K2) |
| 3 | P1: a fold is invariant ⇔ its algebra receives a hom from the semantic algebra | PROVED (paper) | FAIL (homomorphism theorem) | Folklore |
| 4 | P2: forest equivalence is coarser than tree-wise equivalence; P3: forest-invariant sum encoders = additive maps of the forest function | PROVED (paper); mechanism confirmed empirically (Phase 3 transfer test) | FAIL (elementary) | Not found in prior work; elementary |
| 5 | P4: monotone reparametrisation is equivariant (joint), not a functional symmetry | PROVED (Lean `eval_relabel`) | FAIL | Elementary |
| 6 | Points of the threshold algebra's Stone space = consistent patterns (incl. `c⁺`, `±∞`); finite case: all realised by real points | PROVED (paper); finite case PROVED (Lean `consistent_realized`) | partial | Known in general for interval algebras |
| 7 | Thm 4: every invariant fold factors through germs at points of `S(B)` (B-set / sheaf structure) | PROVED (paper), from KNOWN Bergman/Garner | PARTIAL PASS | Application to folds not found in sources |
| 8 | Thm 5: finite-dimensional affine invariant folds = probes at ≤ dim points of `S(B)` | PROVED (paper); pieces PROVED (Lean: `fold_eq_sum_patterns`, `invariant_*`, `card_le_finrank_of_orthogonal`) | WEAK PASS | Not found (CONJECTURE: new, elementary) |
| 9 | Thm 6: same bound for continuous folds on connected manifold carriers satisfying the identities; Prop 7: false without connectedness | PROVED (paper, modulo classical topology) | MODERATE PASS / FAIL | Not found |
| 10 | C2: forest-invariant ℝ-linear encoders = integrals against finitely additive matrix measures on B; false for merely additive ones (Hamel) | PROVED (paper); finite case PROVED (Lean `Additive.lean`) | FAIL | KNOWN up to packaging (K3) |
| 11 | RC1–RC4: region-conditioned folds compute integrals, characterised exactly, and escape Thms 5–6 only through an infinite-dimensional carrier | RC1 PROVED (Lean `rfold_eq_sum`, `rfold_invariant`); RC2–RC4 PROVED (paper) | WEAK PASS | Computation known (partial dependence, TreeSHAP); characterisation new here |
| 12 | Universality of `ρ(∫Eval dμ_1..N)` | KNOWN (Stinchcombe 1999; Chen & Chen 1995; Leshno et al. 1993) | FAIL | Classical |
| 13 | CDL formulation: semantic monad = Boolean-power monad `T_B`; invariant layers = `T_B`-algebra homs = finitely additive κ; parameters only at generators | PROVED (paper), on KNOWN monad theory (Garner) | PASS (the one place CDL machinery does real work) | Formulation new here; ingredients known |
| 14 | Empirical: invariance gives robustness to syntactic shift (H7 not killed, 13/15) | Empirical, pre-registered | n/a | New (no prior learner on forest zoos found) |
| 15 | Empirical: invariant learned-measure features do NOT beat hand-crafted statistics (H2 KILLED, 13/15); forest-level linearity does not help (H5); cross-dataset variant fails | Empirical, pre-registered | n/a | Negative results (K5–K7) |
| 16 | Empirical: generalised Stone points do not matter in practice (H6) | Empirical, pre-registered | n/a | — |
| 17 | Empirical: the hard-vote RCF learns exact single-tree accuracy given enough trees. R² 0.962 (checker2) / 0.909 (gmm5) at n = 2000 (H4″ PARTIAL) | Empirical, pre-registered | n/a | — |
| 18 | Empirical: invariance gives robustness to a REAL model-replacing pipeline, born-again distillation (H9[R3] SUPPORTED, 13/15 uncorrected; 4/15 after post-hoc Holm), but not to pruning or leaf merging (K9) | Empirical, pre-registered | FAIL (equally easy without CT) | UNSURE (no prior learner on forest zoos found in the Phase 0 search) |
| 19 | Empirical: M1*'s robustness under distillation goes with embedding stability (H10 14/15) and survives baselines trained with distilled trees (H12 14/15 by sign test; 1/15 per-dataset after Holm). A learned-probe functional model (M2L) is equally robust (H11 inconclusive) and predicts accuracy better on original forests (15/15 in point estimates vs M1*; secondary, none Holm-significant) | Empirical, pre-registered (Phase 3d) | FAIL (equally easy without CT) | — |

## 1b. All empirical verdicts (original and new, clearly distinguished)

| Hypothesis | Type | Verdict | Key numbers | Report |
|---|---|---|---|---|
| H1 sanity (invariance exact) | Pre-registered (Phase 3) | **FAILS** | M1-GB float32 + GB discontinuity: 1.1e-2 > 1e-4. M1-MLP 7.8e-5. Float64 6e-13. Diagnosed as numerical, not a bug. | phase3.md |
| H2 invariant features beat hand-crafted | Pre-registered (Phase 3) | **KILLED** (K5) | M4* within EB or better on 13/15 | phase3.md |
| H3 data-track prediction vector strongest | Pre-registered (Phase 3) | Recorded | M2b ≥ M1* on 15/15 | phase3.md |
| H4 exact single-tree accuracy (synthetic) | Pre-registered (Phase 3) | **FAILS** | best R² 0.245 / −0.051. Cause: leaf-map design error (probability vs hard vote). | phase3.md |
| H5 forest-level linearity helps | Pre-registered (Phase 3) | Not supported (K6) | 3/15 | phase3.md |
| H6 c⁺/±∞ probes give no gain | Pre-registered (Phase 3) | Holds | gain on 2/15 | phase3.md |
| H7 invariance → robustness to synthetic syntactic shift | Pre-registered (Phase 3) | **Not killed** (post-hoc Holm: 6/15, still not killed) | baselines degrade on 13/15 (M4* +17.6%, M5 +14.2%); invariant models 0 | phase3.md |
| H4′ hard-vote leaf map, same synthetic setup | Pre-registered (Phase 3b) | **FAILS** | best R² 0.409 / −0.015. Oracle ceiling 1.0. | phase3b.md |
| H8 robustness to REAL exports (Treelite, ONNX, XGBoost-format) | Pre-registered (Phase 3b) | **KILLED** for all three (K8) | baseline drift 0/15, 1/15, 3/15; case (a) not realised | phase3b.md |
| H2′ M1h* beats hand-crafted | **Post-hoc** (Phase 3b) | Not supported | M4* within EB or better 8/15; M1h* significantly better on 7/15 (vs 2/15 for H2) | phase3b.md |
| Cross-dataset forest-only (M1x) | Descriptive (Phase 3) | Fails (K7) | Spearman 0.08 vs 0.37 (M4x-GB) | phase3.md |
| H4′ learning curve | **Exploratory** (superseded by H4″) | — | R² ≈ 0.3 at 120 trees → 0.81 at 500 (partial) | phase3b.md |
| H4″ learning curve, n ∈ {120…2000} | Pre-registered (Phase 3c) | **PARTIAL** | M1h* R² at n=2000: checker2 0.962 (> 0.95), gmm5 0.909; monotone in n; ceiling 0.986 / 0.996 | phase3c.md |
| H9[R1] robustness to cost-complexity pruning | Pre-registered (Phase 3c) | **KILLED** (K9) | advantage 1/15; baselines do not degrade | phase3c.md |
| H9[R2] robustness to leaf-merging compression | Pre-registered (Phase 3c) | **KILLED** (K9) | advantage 0/15 | phase3c.md |
| H9[R3] robustness to born-again distillation (approximate, sample-based; not Vidal–Schiffer exact) | Pre-registered (Phase 3c) | **SUPPORTED** (uncorrected); post-hoc Holm: 4/15 → would be KILLED | advantage 13/15; rel. ΔMAE M4* +47%, M5 +69%, M1* −0.8%, M1h* −2.9%; sign positive 15/15 | phase3c.md §3, §6 |
| Absolute MAE after born-again (M1* < both baselines on 14/15) | **Post-hoc** descriptive (Phase 3c) | — | M1* 0.039, M1h* 0.036, M4* 0.061, M5 0.068 | phase3c.md |
| R0 deterministic re-run of H9 M1/M1h (seed 0) | Pre-registered check (Phase 3d) | **EXACT** | 300/300 rows, max \|Δ\| = 0 | phase3d.md |
| H10[M1*] stability under distillation | Pre-registered (Phase 3d) | **SUPPORTED** | stable 14/15 (ρ_z ≤ 0.12, ρ_ŷ ≤ 0.25) | phase3d.md |
| H10[M1h*] stability (secondary) | Pre-registered (Phase 3d) | **KILLED** | stable 7/15 | phase3d.md |
| H11 M1* degrades less than learned probes M2L* | Pre-registered (Phase 3d) | **INCONCLUSIVE** | 8/15 positive, 0/15 Holm; both ≈ 0% degradation | phase3d.md |
| H12 M1* degrades less than controls trained with 30% distilled trees | Pre-registered (Phase 3d) | **SUPPORTED** (sign test) | 14/15 positive (p = 5e-4), 1/15 Holm (N&B); controls +12% / +16% vs H9's +47% / +69% | phase3d.md |
| M2L* accuracy on original forests | Pre-registered secondary (no verdict) | — | lower MAE than M1* 15/15, than M4* 13/15 (point estimates); 0/15 Holm | phase3d.md |
| Embedding change ↔ prediction change ↔ L1 under learned measures | **Exploratory** (Phase 3d) | — | Spearman 0.77 and 0.90 | phase3d.md |
| Capacity-matched M2L vs M1 (16 and 32 informative dims) | **Post-hoc** (2026-10-15) | — | original-forest MAE: M2L lower 14/15 (16) and 15/15 (32), 0/15 Holm; M1 16→32 barely helps (11/15); distillation ΔMAE: no difference (6–8/15) | phase3e_posthoc.md |
| Hard-vote fragility under float32 export | **Exploratory** diagnosis | — | 2.5% of leaves are exact ties; 11,384 flip under ONNX/XGBoost | phase3b.md |
| Random probes + GB (M2a) | **Exploratory** | — | beat M4* on 7/15, lose on 3/15 | phase3.md |

## 2. Overall G3 assessment
Category theory did essential work in one place: identifying the space of invariant layers as algebra homomorphisms
out of the free model of the threshold-tree theory (the Boolean-power monad). From this followed:
- the no-go for finite-dimensional / connected carriers (Thms 5–6);
- the escape via an exponential carrier (RC4).

That machinery comes from Bergman (1991) and Garner (2023); the contribution here is applying it to learning on
trees. Everything else — universality, measure representation, dataset-relative equivalence, the experiments —
is classical, or not categorical at all.

## 3. Honest bottom line
The theory correctly predicts *what invariant architectures can and cannot express*:
- the finite-dimensional no-go and the escape via region-conditioned folds;
- exact invariance, confirmed mechanistically and in float64.

It also predicts invariance's robustness to *synthetic* syntactic variation (H7). It does **not** give better accuracy
prediction than hand-crafted statistics (H2 killed). The corrected hard-vote architecture narrows the gap (post-hoc
H2′: 7/15 significant wins) but does not close it.

The practical robustness argument also fails for *real* format conversions (H8 killed): Treelite, ONNX and
XGBoost-style exports perturb only float32-level details, which the baselines ignore. The only model hurt by real
exports was the hard-vote variant, through tie flips.

Phase 3c adds two qualified positives.
- **H4″ PARTIAL.** With ~2000 training trees, the hard-vote RCF predicts exact single-tree accuracy with R² 0.91–0.96,
  against a ceiling of 0.99–1.0. The H4/H4′ failures were mostly data size and a leaf-map design error, not a limit
  of the representation.
- **H9: one real pipeline where invariance matters** (with a caveat: the per-dataset evidence does not survive a post-hoc Holm correction, 4/15; the effect is consistent in sign on 15/15). Born-again distillation replaces a forest by a single deep
  tree. This leaves the function nearly unchanged (~2% of class predictions), but breaks hand-crafted and
  unconstrained predictors (+47% / +69% relative MAE). Invariant ones are unaffected.
- **Limits.** Pruning and leaf merging, like format exports, do not move the baselines (K8, K9). This robustness
  claim follows from invariance directly and does not pass G3.

Net: the categorical analysis gave a correct map of the design space. Practical advantage appears only when a
pipeline changes ensemble-level syntax while preserving the function; it does not show in accuracy prediction on
naturally trained forests.

Phase 3d (final) qualifies this.
- **What holds:** the invariant model's robustness under distillation is real (exact reproduction; embedding and
  prediction stable on 14/15 datasets). It persists against baselines retrained with distilled trees (sign test
  14/15), though most of the baselines' original degradation was unfamiliarity, and per-dataset margins are small.
- **What it is due to:** the robustness belongs to reading the function, not to M1's measure construction. A
  learned-probe model (M2L), also exactly invariant, is equally robust and is the best accuracy predictor in the
  project in point estimates (secondary result, not significant per dataset).

## 4. Open directions (CONJECTURE; none will be run — experiments are closed)
1. Whether gmm5-type laws (higher d) reach the H4″ criterion with more data, or need larger J/M.
2. Tie-robust hard votes. A leaf map that is exact away from ties and continuous at them; the tie rule fixes exact
   0.5/0.5 ties but not float32 tie drift.
3. Other model-replacing pipelines (distillation into oblique or boosted forms; forest → rule-list conversion), where
   R3 suggests the baselines would break.
4. Learnable probes (not run).
