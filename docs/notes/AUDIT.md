# AUDIT

## Phase 0 (2026-10-08)
- No Lean theorems yet. Paper-proved statements P1–P4 in docs/notes/phase0.md are candidates for Lean in Phase 1/2
  (P1: invariant folds factor through the semantic algebra; P2: forest equivalence not tree-wise (explicit witness);
  P3: forest-invariant sum encoders = additive maps of semantics; P4: monotone equivariance of eval).
- Citation audit: all items in the Phase 0 reading notes (not included) carry VERIFIED / [UNVERIFIED] / UNSURE tags. Known gaps:
  Cockett 1987 full text (content via abstract only); Bensusan et al. 2000 content; Breiman & Shang report number;
  DDD LNCS volume; Friedman 2001 PD section number; CDL paper Apps I–J; Tai et al. variant details (not checked against the source).
- Corrections made vs the initial reference list: Set-Tree authors = Hirsch & Gilad-Bachrach; Hammer universality = ESANN 1999;
  GKAT POPL 2020 title says "Uninterpreted"; Zhu et al. 2015 second author spelled "Sobihani" in PMLR.

## Phase 1 (2026-10-08) — Lean theorems restated in plain math vs docs/notes/phase1.md
All build with no `sorry`; `#print axioms` ⊆ {propext, Classical.choice, Quot.sound}.

| Lean | Plain-math statement of what is ACTUALLY proved | Notes claim | Match? |
|---|---|---|---|
| `DTree.eval_eq_fold` | For any test interpretation `test : A → X → Bool`, `eval test t` equals the fold into `X → Y` with pointwise if-then-else. | D2 (phase0) | Yes. |
| `DTree.eval_relabel` | For any linear order `R`, index type `ι`, coordinatewise strictly monotone `g`: `eval(relabel g t)(g∘x) = eval t x` for threshold tests `x_f ≤ θ`. | P4 (phase0) | Yes (more general: any linear order). |
| `fold_eq_sum_patterns` | `A` finite, `R` commutative ring, `V` an `R`-module, `p : A → R` with `p_a² = p_a`, `c : Y → V`: the fold with node rule `p_a•l + (1−p_a)•r` equals `Σ_{s:A→Bool} (Π_a (s a ? p_a : 1−p_a)) • c(evalPat s t)`. | Thm 5 core formula (★) | PARTIAL: Lean proves (★) for a GIVEN commuting-idempotent linear rule (commutativity built in via commutative `R`). It does NOT prove (a) that invariance forces this form, (b) the bound `m ≤ dim`, (c) the affine/centred version. Recorded in phase1.md as "NOT yet in Lean". |
| `patE_inconsistent` | If `p_a(1−p_b) = 0`, `a ≠ b`, `s a = true`, `s b = false`, then `E_s = 0`. | Thm 5 remark | Yes. |
| `consistent_realized` | `R` linear order, no max, nonempty; `T` finite set of tests; `s` monotone in threshold on `T` ⇒ `∃ x, ∀ a ∈ T, [x_{a.1} ≤ a.2] = s a`. | Lemma 1 | Yes. |
| `additive_eq_sum_cells` | `C` finite; `ψ : (C → Y) →+ Z` ⇒ `ψ f = Σ_c ψ(single c (f c))`. | Thm 8(a), finite case | Yes. |
| `cellMeasure_union` | `μ_ψ(b)(y) := ψ(y·1_b)` is additive on disjoint finite sets `b, b'`. | Thm 8(a) | Yes. |
| `additive_eq_sum_cellMeasure` | `ψ f = Σ_c μ_ψ({c})(f c)`. | Thm 8(a) | Yes. |
| `linear_eq_sum_cells` | `ψ` K-linear ⇒ `ψ f = Σ_c (ψ ∘ single c)(f c)` with each summand K-linear. | Thm 8(b), finite case | Yes. |

Mismatches / gaps recorded:
- M1: Lean's linear-fold theorem is the "converse/representation" direction only; the "invariance ⇒ commuting idempotents"
  direction and the dimension bound are paper-only.
- M2: Lean's C2 statements are over an abstract finite cell type `C`; the link "trees over finitely many thresholds ↔
  functions on cells" (Lemma 3(b) finite case) is paper-only.
- M3: Lemma 2, Theorems 4, 6, Prop 7, Cor 9 are paper-only.
- Source caveat: Bergman 1991 full text unread; statements used (Thm 12, free B-set) are from the author's zbMATH review
  and secondary quotations.

## Phase 2 (2026-10-08) — Lean theorems restated vs docs/notes/phase2.md
| Lean | Plain math actually proved | Notes claim | Match? |
|---|---|---|---|
| `DTree.evalPat_congr` | value at a pattern depends only on the pattern on tests occurring in `t` | trees→cells | Yes |
| `DTree.evalPat_gridTree`, `exists_tree_of_cellFun` | for any list `l` of tests and `g` depending only on the pattern on `l`, some tree computes `g` at every pattern | phase1 Lemma 3(b), finite case (cells→trees) | Yes, stated for PATTERNS; the step to real points uses `consistent_realized` (Lean) + paper glue (patterns of real points are consistent). Mismatch M2 now essentially closed except that glue. |
| `invariant_sum/idem/comm` | linear fold `P_a l + Q_a r` on a K-module, invariant under FunEquiv for some test interpretation ⇒ on `U = span{fold t − fold t₀}`: `P_a+Q_a = id`, `P_a² = P_a`, `P_aP_b = P_bP_a` | phase1 Thm 5 "invariance ⇒ commuting idempotents" (M1) | Yes for LINEAR rules (affine case = paper, by centring). `P_a` mapping `U` into `U` is paper-only. |
| `card_le_finrank_of_orthogonal` | non-zero pairwise orthogonal idempotents in End(V), V finite-dim over a field: number ≤ finrank | phase1 Thm 5 `m ≤ dim` (M1) | Yes, as an abstract bound; gluing to the atoms of `β(B)` (finite Boolean algebra of projections) is paper-only. |
| `patE_mul_patE_of_ne`, `patE_idem` | pattern products are orthogonal idempotents | Thm 5 / RC4(b) | Yes |
| `rfold_eq_sum`, `rfold_invariant` | additive RCF with finitely additive `κ(y,·)` on `Set X` equals `Σ_{y∈S} κ(y, R ∩ eval⁻¹(y))`; invariant under FunEquiv | phase2 RC1 | Yes (arbitrary `X`, arbitrary tests; regions = all subsets) |
Remaining paper-only: RC2 converse, RC3, RC4, Prop A, D1, D2, universality (classical, cited), the glue in M1/M2 above.

## Citation audit: Garner, "Cartesian closed varieties I: the classification theorem" (2026-10-14)
Version used: arXiv:2302.04402 **v2** (10 Feb 2023; the current version — arXiv lists v1 9 Feb 2023 and v2 10 Feb 2023,
no journal reference on the abs page). Checked against the v2 PDF text (32 pp). The published version (Algebra Universalis
85, art. 38, 2024, per De Faveri's bibliography) was NOT checked; its numbering may differ [UNVERIFIED].

| Where cited | Our citation | v2 says | Status |
|---|---|---|---|
| reading notes (not included), phase1 | Def 3.1 (B-set axioms (3.1), ≡_b) | Def 3.1 "Variety of B-sets", six axioms as recorded; ≡_b is eq. (3.2) | ✓ |
| phase1.md:138, :150 | Prop 3.2 (ii), (iii) | Prop 3.2 (ii) "x ≡₁ y iff x = y, x ≡₀ y always"; (iii) "≡_b ∧ ≡_c ⇒ ≡_{b∨c}" | ✓ |
| reading notes (not included) | Remark 3.3 (Idl(B)-valued set, sheaf link) | Remark 3.3, as recorded | ✓ |
| reading notes (not included) | Prop 3.4 (B-Set cartesian closed) | Prop 3.4 | ✓ |
| phase1.md:192 | "Garner §3.2, citing Johnstone": finite product decomposition | §3.2 (Varieties of B_J-sets), first paragraph: P(n)-sets ↔ n-fold products, citing [10, Prop 4.3] = Johnstone, "Collapsed toposes and Cartesian closed varieties", J. Algebra 129 (1990). Stated for P(n); our use for a finite subalgebra B₀ ≅ P(atoms) restricts the action to B₀ (immediate) | ✓ (now cite precisely as Garner §3.2 / Johnstone 1990 Prop 4.3) |
| reading notes (not included) | "Defs 3.5–3.8, Props 3.9–3.14" | 3.5–3.8 are Definitions ✓; 3.9–3.11 Props, **3.12 is a Lemma, 3.13 a Remark**, 3.14 Prop | minor imprecision in reading notes only |
| architecture.md b.2 | Def 3.15 / Prop 3.16: T_B, realises B-Set | Def 3.15 (B_J-valued distributions; T_B for finite partitions); Prop 3.16 "the theory of B-sets realises the variety of B-sets" | ✓ ("EM algebras = B-sets" uses the standard identification of models of an algebraic theory with algebras of its monad — not stated in Garner) |
| phase1 Lemma 3(d), architecture.md (i) | Rem 3.17: free B-set | Rem 3.17: free B_J-set on X is T_{B_J}(X) with ω ≡_b γ iff b∧ω(x) = b∧γ(x); free on 2 generators = B | ✓ for the distribution form. **Mismatch (fixed):** architecture.md attributed the equivalence with locally constant finite-image functions S(B) → Y to Rem 3.17; Garner does not state it (it is Stone duality / Bergman 1991). Also "node_a = H_a(−,−)" in phase1 Lemma 3(d) is our statement under our identification, not Garner's |
| reading notes (not included) | Def 4.1, Prop 4.2 | Def 4.1 (affine/hyperaffine); Prop 4.2 (hyperaffine ⇔ T_{B_J}; finitary hyperaffine ⇔ T_B) | ✓ |
| architecture.md b.2 | Lemma 4.3: hyperaffine theories commutative | Lemma 4.3 "every pair of operations commute" | ✓ |
| phase1.md:49, reading notes (not included) | Prop 4.4: T(2) Boolean algebra | Prop 4.4, for non-degenerate hyperaffine T; via Dicker's if-then-else axioms ([3, Thm 1]) | ✓ |
| reading notes (not included) | Thm 4.9: BAlg ≃ HAff^ω ≃ (B-Var)^op | Thm 4.9, right-hand triangle of (4.5) | ✓ |
| reading notes (not included) | Thm 5.5; Thms 6.9, 7.10 (main results) | present with these numbers; not used in our proofs | ✓ (labels only) |

Net: all cited numbers match v2. One attribution mismatch (Stone-space form of the free B-set) corrected in architecture.md;
phase1 Lemma 3(d)'s "Garner Remark 3.17" is correct for freeness but the Y[B] identification is ours (trivial).

## Provenance: pre-registrations and evaluation scripts (git, 2026-10-14)
| Item | File | Commit | Date (+0200) | Committed before results? |
|---|---|---|---|---|
| Phase 3 pre-registration (H1–H7) | preregistration/phase3_prereg.md | b57242e | 2026-10-08 20:57:20 | yes (scaled run launched after) |
| Phase 3 evaluation script | experiments/report_scaled.py | ed88d6e | 2026-10-08 21:08:07 | yes |
| … amendment (robust loader: skip half-written lines, drop duplicates) | experiments/report_scaled.py | de98483 | 2026-10-08 21:16:06 | yes (before results; no rule changes) |
| Pilot report script (not a pre-registered evaluation) | experiments/report.py | 9afb390 | 2026-10-08 19:40:15 | n/a |
| Phase 3b pre-registration H4′ | preregistration/phase3b_prereg_H4prime.md | 2cdf3a0 | 2026-10-09 13:35:25 | yes. **No dedicated committed evaluation script for H4′:** report_scaled.py prints the per-model R² table (its H4 verdict line covers only the M1 variants), and the pre-registered rule "best of the four M1h variants" was applied by reading that table. Re-checked 2026-10-14 from results/scaled_synth.jsonl: gmm5 0.409, checker2 −0.0145 (recorded −0.015) |
| Phase 3b pre-registration H8 + H2′ (post-hoc) | preregistration/phase3b_prereg_H8.md | c72b617 | 2026-10-09 13:42:11 | yes; E3 converter deviations recorded in preregistration/DEVIATIONS.md before learners ran |
| Phase 3b evaluation script H8/H2′ | experiments/report_h8.py | 1dca4bf | 2026-10-09 14:19:14 | yes |
| Phase 3c pre-registration H4″ + H9 | preregistration/phase3c_prereg.md | c2926ef | 2026-10-13 13:31:24 | yes |
| Phase 3c evaluation script | experiments/report_phase3c.py | b5d9b8c | 2026-10-13 13:33:57 | yes (unchanged since) |
| Post-hoc Holm/effect-size analysis (not pre-registered) | experiments/stats_corrected.py | eb9ed49 | 2026-10-14 | no — post-hoc by design |

## Proof audit (2026-10-14, docs/notes/proofs_appendix.md)
- phase1 Thm 4: full proof written; no mismatch.
- phase1 Thm 6: full proof written; statement unchanged. Changed: step 2 (ANR → path-connected image + arc theorem),
  step 3 (covering dimension → invariance of domain), Σ via the ideal of trivially acting elements. Added: density
  version (b).
- phase2 RC4(b): **gap in the sketch.** It used an inclusion-maximal disjoint family, for which indivisibility fails
  (counterexample: μ = Mδ_p + Mδ_q, family {1}). Repaired with a family of maximal cardinality; the conclusion is
  unchanged.
- phase3c.md §3.1: the sentence "targets computed by the same evaluator" was wrong (original targets are sklearn's);
  corrected. The effect is 0.0004 on one forest.

## Correction (2026-10-15): training-row overlap across groups
- methods_details.md §2.1 and final_details.md §1.3 claimed that forests in different folds never share a training
  subsample. **Misleading.** Groups use different seeds but draw from the same pool, so rows overlap (≈ n/pool).
  Capped-size forests use the full pool in every group: ~24–26% of forests on breast_cancer, diabetes, ilpd and
  blood_transfusion, 48% on heart_statlog.
- Corrected in both notes, with a per-dataset table (results/subsample_overlap.csv). Pre-registration texts and
  zoo.py's comment ("leakage-free splits") are left unchanged; they refer to separated draws only.
- No verdict changes. The overlap affects all learners alike in paired comparisons. It positively correlates folds,
  which the paired t-tests of Phases 3–3c do not account for. Phase 3d uses the Nadeau–Bengio correction;
  stats_corrected.py applies Holm only, not N&B.

## Lean audit, paper Prop 3.2 (2026-10-24)
- `forestInvariant_iff`: for `φ : Tree → ℝ^m`, mean pooling over non-empty multisets is `~_F`-invariant iff
  `φ = ψ∘ev + c` with `ψ : Y[B] → ℝ^m` additive. Matches Prop 3.2 sentence 2.
- `map_real_smul_of_leafContinuous` / `exists_linear_of_leafContinuous`: continuity in the leaf values (per shape,
  one coordinate per leaf) ⇒ `ψ` ℝ-linear, `φ` real-affine in `ev t`. Matches Prop 3.2 sentence 3.
- `range_tev`: `ev(Tree) = Y[B]` with `Y[B]` exactly as in Def 4.1. Matches Lemma 4.5(d) (previously finite case only).
- Mismatches: none. Only generalisation: `d` arbitrary (paper `d ≥ 1`).
- Not changed: the paper's verification table (App. B) is now out of date for Prop 3.2 and Lemma 4.5(d).

## Lean audit, paper Lemma 4.7 and Theorem 4.8 (2026-10-24)
- `exists_basis_diag` + `commuting_idempotents_finite` / `_ncard_le`: Lemma 4.7 over any field. No mismatch.
- `affine_invariant_fold_is_probe`: Theorem 4.8 forward, `V` any finite-dimensional real space, `U = vectorSpan W`
  (= `aff(W) − w₀`, `image_sub_affineSpan`), points = ultrafilters of `B`, `ev_p` = paper's definition
  (`fibre_mem_iff`). No mismatch.
- `probe_is_invariant_affine_fold`: converse, more general. It needs `c(y) − w₀ ∈ U`, which the paper leaves implicit
  because (eq:probe) applies `E_i` on `U`.
- **Proof differs from the paper:** Theorem 4.6 is not used. Consequence for G3: the categorical (`B`-set) machinery
  is not essential to Theorem 4.8.
- Not changed: paper App. B table (Lemma 4.7 "dimension bound only", Thm 4.8 "partial", Lemma 4.5 entries) is out of
  date.

## Lean audit, paper Theorem 5.3 (2026-10-24)
- `output_invariant_iff`, `splitAdd_iff_existsUnique_ext`: both equivalences of Thm 5.3, with `𝓚` and the leaf
  domain `Y × 𝓚` exactly as in Def 5.1, and `Z` any additive group. No mismatch.
- `d ≥ 1` is used explicitly. The paper assumes it in Def 2.1. It is necessary for the extension clause: for `d = 0`,
  split additivity is vacuous but `∅ ∈ 𝓚` (`not_ext_of_dim_zero`).
- The paper's proof of ⇐ cites Theorem 5.2 via the extension. The Lean proof is direct; the statement is unchanged.
- Not changed: paper App. B table (Thm 5.3 "no") is out of date.

## Lean audit, paper Proposition 5.6 (2026-10-25)
- `prop_5_6`: hypotheses as in the paper:
  - leaves in `ℝ^k`;
  - regions = all of `B` (carrier `B → ℝ^m`);
  - `μ : B → ℝ^{m×k}` finitely additive;
  - `κ(y,R) = μ(R)y`;
  - `V` = span over all trees.

  Conclusion as in the paper, with "in that case" proved for every atomic representation. No mismatch. Valid for all
  `d`.
- Not changed: paper App. B table (Prop 5.6 "no") is out of date.

## Lean audit, paper Theorem 4.6, and Theorem 4.9 check (2026-10-25)
- Theorem 4.6, all clauses, is in Lean (`thm_4_6_i`, `_ii`, `_iii`, `_unique`, `_converse`, `_identities`). No
  mismatch. Identities use variables `ℕ`, which is equivalent to "finitely many variables" by renaming.
- Proof differences:
  - Garner Prop 3.2 is proved, not cited.
  - Lemma A.1(c) uses the prime ideal theorem instead of compactness of `S(B)`.
  - Lemma A.3 contexts are indicator trees instead of `τ_e` recursion.
  - Prop 3.1 is not used.
- Theorem 4.9 is not formalisable on current Mathlib without new topology: invariance of domain and the arc theorem
  are missing. Details in docs/LEAN_MAP.md.
- Not changed: paper App. B table (Thm 4.6 "no") is out of date.

## Lean audit, paper Theorem 4.9, conditional (2026-10-25)
- `thm_4_9` matches the statement of Theorem 4.9, under two hypotheses passed as `Prop`s: `InvarianceOfDomain` and
  `ArcTheorem` (classical; cited in App. A as K-IoD and K-Arc; absent from Mathlib).
  - K-PC (a connected manifold is path-connected) is proved.
  - Compactness of `S(B)` is replaced by the prime ideal theorem.
  - The dense-subset and dense-image clauses are `thm_4_9_of_dense` and `thm_4_9_of_dense_image`.
- The `M_i` are produced as subspaces of `M`. This is more specific than "spaces", and consistent with the proof.
- No other mismatch.
- The paper's Verification paragraph and Appendix B table have not been updated to this status; docs/LEAN_MAP.md is current.
