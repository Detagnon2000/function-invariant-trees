# Lean declarations → paper statements (paper/paper.tex)

Labels are the paper's (`paper/paper.tex`, theorem counter shared within each section; appendix lemmas A.1–A.7;
no remarks/examples).

- **Toolchain:** Lean `leanprover/lean4:v4.34.1` (`lean-toolchain`) and Mathlib tag `v4.34.1` (`lakefile.toml`),
  pinned in `lake-manifest.json` to commit `d13f23b723b8a846827a245b89c10fc7d3f11612`.
- **Build:** `lake exe cache get && lake build` (see the top-level README).
- **Axioms:** "std" = {`propext`, `Classical.choice`, `Quot.sound`}. Every theorem below was checked with
  `#print axioms` and is ⊆ std. No `sorry` anywhere, and no `axiom` declarations.
- **One conditional result.** Theorem 4.9 (and Lemma A.7) is proved **assuming** invariance of domain and the arc
  theorem, passed as explicit hypotheses of type `Prop` (`InvarianceOfDomain`, `ArcTheorem` in
  `ForestInput/Manifold.lean`), not as axioms. Neither is in Mathlib. See the Theorem 4.9 section at the end.
- **G3** (used in the audits below) is the criterion that a result counts as a contribution of the categorical
  viewpoint only if the categorical structure (universal property, algebra, action, functor) does essential work,
  i.e. yields a construction or theorem that would be hard to state or prove without it.

**Files** (`ForestInput/`):

| file | content |
|---|---|
| `Tree` | trees, folds, evaluation, monotone equivariance |
| `LinearFold` | finite pattern formula |
| `Additive` | finite-cell encoders |
| `Points` | finite patterns realised |
| `Grid` | grid trees |
| `Idempotent` | invariance ⇒ commuting idempotents |
| `RegionFold` | Thm 5.2 |
| `Semantic` | `B`, `Y[B]`, Lemma 4.5(d) |
| `Pooled` | Prop 3.2 |
| `Commuting` | Lemma 4.7 |
| `StonePoints` | `S(B)`, `ev_p`, Lemma 4.5(b),(c) |
| `AffineProbe` | Thm 4.8 |
| `RegionConverse` | Thm 5.3 |
| `Probes` | Prop 5.6, Lemma A.4 |
| `BSet` | `B`-sets, Lemma A.1 |
| `StoneFactor` | Thm 4.6 |
| `Manifold` | manifolds, K-PC, the two classical hypotheses |
| `ManifoldCarrier` | Thm 4.9, Lemmas A.5–A.7 |
| `Basic` | Lake template, no content |

- **Scope:** *full* = the Lean statement is the paper statement (possibly more general); *partial* = Lean proves
  a stated ingredient; *finite case* = only for finitely many tests/cells.

## Status by paper result (2026-10-25)

"full" = the Lean statement is the paper's statement (possibly more general); "conditional" = proved assuming the named
classical theorems as hypotheses; "partial" = an ingredient or special case.

| paper result | Lean status | main declarations |
|---|---|---|
| Prop 2.3 (`prop:P4`) | full | `DTree.eval_relabel` |
| Prop 3.1 (`prop:P1`) | not formalised as stated (not needed by the Lean proofs) | — |
| Prop 3.2 (`prop:P3mean`) | full | `forestInvariant_iff`, `map_real_smul_of_leafContinuous`, `exists_linear_of_leafContinuous` |
| Prop 3.3 (`prop:P2`) | not formalised | — |
| Lemma 4.3 (`lem:realized`) | full | `consistent_realized` |
| Lemma 4.4 (`lem:points`) | partial: each consistent pattern defines a point (`H_a ∈ p ⇔ s a`); the bijection with `L^d` and the topology are not formalised | `ofPattern`, `halfSpace_mem_ofPattern` |
| Lemma 4.5 (`lem:semantic`) | (b), (c), (d) full; the paper's definition of `ev_p` checked; (a) not stated as a `B`-set instance on `Y[B]` (used via `tev_bterm`, `semEval_apply`) | `evAt_node`, `evAt_congr`, `range_tev`, `fibre_mem_iff` |
| Thm 4.6 (`thm:germs`) | **full**, incl. converse and identities clause | `thm_4_6_i`, `_ii`, `_iii`, `_unique`, `_converse`, `_identities` |
| Lemma 4.7 (`lem:idem`) | full (any field) | `exists_basis_diag`, `commuting_idempotents_finite`, `commuting_idempotents_ncard_le` |
| Thm 4.8 (`thm:affine`) | **full**, incl. converse (converse assumes `c(y) − w₀ ∈ U`) | `affine_invariant_fold_is_probe`, `probe_is_invariant_affine_fold` |
| Thm 4.9 (`thm:manifold`) | **conditional** on invariance of domain and the arc theorem (hypotheses, not axioms); otherwise full | `thm_4_9`, `thm_4_9_of_dense`, `thm_4_9_of_dense_image` |
| Prop 4.10 (`prop:patho`) | not formalised | — |
| Cor 4.11 (`cor:integral`) | not formalised | — |
| Thm 4.12 (`thm:C2`) | partial: (a), (b) for finitely many cells | `additive_eq_sum_cells`, `linear_eq_sum_cells` |
| Thm 5.2 (`thm:RC1`) | full (regions = all sets; and `𝓡 = B` with `κ = μ(·)y`) | `rfold_eq_sum`, `rfold_invariant`, `rcfB_eq_sum` |
| Thm 5.3 (`thm:RC2out`) | **full** (`d ≥ 1`, as in the paper) | `output_invariant_iff`, `splitAdd_iff_existsUnique_ext` |
| Cor 5.4 (`cor:RC3`), Prop 5.5 (`prop:stability`) | not formalised | — |
| Prop 5.6 (`prop:RC4`) | **full** | `prop_5_6` |
| Prop 5.7 (`prop:accuracy`) | not formalised | — |
| Lemma A.1 (`lem:germ`) | full | `BSet.germ_equivalence`, `germ_op_of_mem`, `germ_op_of_not_mem`, `eq_of_forall_germ` |
| Lemma A.2 (`lem:pointwise`) | (b) full; (a) for node terms (operations `H_a`), which is the form used | `evAt_eq_of_holdsSem`; `BSet.germ_fold` + `eq_of_forall_germ` |
| Lemma A.3 (`lem:contexts`) | full in substance; contexts are indicator trees instead of the `τ_e` recursion | `bterm`, `tev_bterm`, `opOf` |
| Lemma A.4 (`lem:sep`) | full | `exists_disjoint_mem` |
| Lemma A.5 (`lem:prod`) | the identities it rests on (`e_i(g(z),x₀) = z_i`, `g(φ(x)) = x`) and the homeomorphism inside the proof of Thm 4.9 | `BSet.retr_gather`, `thm_4_9` |
| Lemma A.6 (`lem:ideal`) | full | `BSet.exists_ne_of_not_triv`, `BSet.trivIdeal` |
| Lemma A.7 (`lem:dim`) | conditional (as Thm 4.9) | `card_le_of_disjoint_nontrivial` |

## Definitions

| declaration (file) | meaning | paper |
|---|---|---|
| `DTree A Y` (Tree) | binary trees, tests `A`, leaves `Y` | Def 2.1 (`Tree_Y`) |
| `DTree.fold`, `DTree.eval`, `DTree.evalPat` (Tree) | fold; semantics under `test`; evaluation at a pattern | §3, Def 2.1 |
| `thresholdTest`, `FunEquiv` (Tree) | `x_f ≤ θ`; `t ~ t'` | Def 2.1, Def 2.2(i) |
| `halfSpace a` (Semantic) | `H_a = {x : x_f ≤ θ}` ⊆ `Fin d → ℝ` | Def 2.1 |
| `threshAlg d` (Semantic) | `B` = `BooleanSubalgebra.closure (range halfSpace)` in `Set (Fin d → ℝ)` | Def 4.1 |
| `stepFns d Y` (Semantic) | `Y[B]`: finite range and every fibre in `B` | Def 4.1 |
| `tev t` (Semantic) | `ev t : ℝ^d → Y` for threshold trees | Def 2.1 |
| `DetBy l f` (Semantic) | `f` is determined by the tests in the list `l` | (auxiliary) |
| `DTree.map`, `DTree.leaves`, `DTree.enum` (Pooled) | relabel leaves; leaf list; left-to-right numbering | (auxiliary) |
| `stepSub d k` (Pooled) | `Y[B]` for `Y = ℝ^k` as a real subspace of `ℝ^d → ℝ^k` | Prop 3.2 ("step functions are closed under addition and contain 0") |
| `evS t` (Pooled) | `ev t` as an element of `stepSub` | |
| `Ev B`, `pool φ B` (Pooled) | `Ev(B) = |B|⁻¹ Σ ev t`; `Φ(B) = |B|⁻¹ Σ φ t`, forests = `Multiset` | Def 2.2(ii), Prop 3.2 |
| `ForestInvariant φ` (Pooled) | `∀ B B' ≠ 0, Ev B = Ev B' → Φ B = Φ B'` | Prop 3.2 ("`Φ` is `~_F`-invariant") |
| `LeafContinuous φ` (Pooled) | for every shape `s : DTree A (Fin n)` with `leaves s = finRange n`, `v ↦ φ (map v s)` is continuous on `Fin n → ℝ^k` | Prop 3.2 ("continuous in the leaf values") |
| `Atoms.atom S hc σ` (Commuting) | for a finite pairwise-commuting set `S` of idempotents and `σ : S → Bool`: `E_σ = ∏_{P∈S} (σ P ? P : 1 − P)`, computed in the commutative subalgebra `Algebra.adjoin K S` | Lemma 4.7 proof; atoms `E_i` of Thm 4.8 |
| `StonePt d` (StonePoints) | ultrafilter of `B`: `p ⊆ B`, `univ ∈ p`, `∅ ∉ p`, closed under `∩` and under `B`-supersets, contains `b` or `bᶜ` for each `b ∈ B` | Def 4.1 (`S(B)`, points) |
| `evAt p t` (StonePoints) | `ev_p t`, by the recursion of Lemma 4.5(b) | Def 4.1 (`ev_p`); equals the paper's definition by `fibre_mem_iff` |
| `PatConsistent s`, `ofPattern s hs` (StonePoints) | consistent pattern of all tests; its ultrafilter `{b ∈ B : b ⊇ some cell of s}` | Lemma 4.4 (surjectivity half) |
| `afold c P Q v` (AffineProbe) | fold with `α_a(l,r) = P_a l + Q_a r + v_a` | Thm 4.8 |
| `box lo hi`, `boxes d` (RegionConverse) | `Π_f (lo f, hi f]` with `lo : Fin d → WithBot ℝ` (`α_f ∈ [−∞,∞)`), `hi : Fin d → WithTop ℝ` (`β_f ∈ (−∞,∞]`); `𝓚 = {∅} ∪ {boxes}` | Def 5.1 (`𝓚`) |
| `rcf κ` (RegionConverse) | RCF of Def 5.1 on all regions: leaf `R ↦ κ(y,R)`, node `R ↦ l(R ∩ H_a) + r(R ∩ H_aᶜ)`; equals `rfold thresholdTest κ` (`rcf_eq_rfold`) | Def 5.1 |
| `extK κ₀`, `output κ₀ t` (RegionConverse) | leaf map `κ₀ : Y → 𝓚 → Z` extended by `0` off `𝓚`; output `= rcf (extK κ₀) t ℝ^d` | Def 5.1 with `𝓡 = 𝓚`, "output" |
| `SplitAdd κ₀` (RegionConverse) | `∀ y, ∀ R ∈ 𝓚, ∀ a, κ₀(y,R) = κ₀(y, R ∩ H_a) + κ₀(y, R ∩ H_aᶜ)` | Thm 5.3 (split additivity) |
| `FinAddB μ` (RegionConverse) | `μ : B → Z`, `μ(b ∪ c) = μ b + μ c` for disjoint `b, c ∈ B` | Thm 5.3 ("finitely additive function on `B`") |
| `SplitAddK`, `Decided`, `splitSum`, `Reach`, `kBool`, `indTree`, `extMeasure`, `kMeas` (RegionConverse) | auxiliary: split additivity of a total leaf map on `𝓚`; regions on which a test is constant; splitting along a test list; tree contexts whose hole has region `R`; Boolean-leaf maps; a tree computing `1_b`; candidate extension `μ_y(b)` = RCF output of `indTree b` with leaf map `κ(y,·)` on `true`; leaf map of a given `μ` | Thm 5.3 proof |
| `rcfB μ` (Probes) | RCF with `𝓡 = B`: carrier `B → ℝ^m` (= `Z^B`), leaf `R ↦ μ(R) *ᵥ y` for `y ∈ ℝ^k`, node `R ↦ l(R ∩ H_a) + r(R ∩ H_aᶜ)` | Def 5.1 with `𝓡 = B`, `κ(y,R) = μ(R)y` (Prop 5.6) |
| `spanV μ` (Probes) | `V = span_ℝ {rcfB μ t : t a tree with leaves in ℝ^k}` ⊆ `B → ℝ^m` | Prop 5.6 (`V`) |
| `IsAtomic μ n p M` (Probes) | `p : Fin n → S(B)` injective, `M i ≠ 0`, `∀ b ∈ B, μ b = Σ_i 1[b ∈ p_i] M_i` | Prop 5.6 (`μ = Σ M_i δ_{p_i}`, distinct `p_i`, non-zero `M_i`) |
| `onSets μ`, `Null μ b`, `ChargedFamily μ r`, `probeGen p M` (Probes) | `μ` read on all sets (0 off `B`); `b` null (`μ` vanishes below `b`); a pairwise disjoint charged family of size `r`; the `nk` functions `R ↦ 1[R ∈ p_i] M_i e_j` | Prop 5.6 proof (App. A) |
| `BSet d X` (BSet) | `B`-set: `op : B → X → X → X` with axioms (1)–(6) (`ax1`–`ax6`); `B = threshAlg d` as a Boolean algebra | **Def 4.2** |
| `hB a` (BSet) | `H_a` as an element of `B` | Def 2.1 |
| `BSet.germ S p`, `BSet.setoid`, `BSet.Stalk`, `BSet.germOf` (BSet) | `x ≡_p y` (`∃ b ∈ p, b(x,y) = y`); stalk `X_p = X/≡_p`; germ `[x]_p` | **Def 4.2** (`≡_b`, `≡_p`, stalk) |
| `DTree.bind` (StoneFactor) | substitution of trees for the variables (leaves) of a term | (auxiliary) |
| node terms (StoneFactor) | a node term in variables `V` is a tree `DTree (Fin d × ℝ) V`; its value in `(M, α)` under `env : V → M` is `fold env α` | App. A ("terms built from variables and operations") |
| `semEval env s` (StoneFactor) | value of a term in the semantic algebra `Y[B]`: node map `H_a(f,g)` (`f` on `H_a`, `g` off) | Def 4.2 / Lemma 4.5 (semantic algebra) |
| `HoldsIn α s s'`, `HoldsSem Y s s'` (StoneFactor) | identity `s = s'` (variables `ℕ`) holds in `(M, α)` for all assignments; holds in `Y[B]` for all assignments in step functions | Thm 4.6 ("node identity", "holds in") |
| `bterm b T₁ T₂`, `opOf α b` (StoneFactor) | the context of `b` (the Boolean tree `indTree b` computing `1_b`) applied to `T₁, T₂`; the induced operation `b(−,−)` on an algebra | **Lemma A.3** (Boolean operations as tree contexts) |
| `Img c α`, `mkW c α t`, `bsetW hinv` (StoneFactor) | image `W`; `⦇c,α⦈ t ∈ W`; the `B`-set structure on `W` | Thm 4.6(i) |
| `InvarianceOfDomain` (Manifold) | **proposition** (not an axiom): for every `N`, open `U ⊆ ℝ^N` (`Fin N → ℝ`), continuous injective `f : U → ℝ^N`, `range f` is open | App. A K-IoD (Brouwer; cited in Lemma A.7) |
| `ArcTheorem` (Manifold) | **proposition** (not an axiom): in a path-connected Hausdorff space `X : Type u`, distinct points are joined by an injective path | App. A K-Arc (Willard; cited in Lemma A.7) |
| `halfSpaceK k`, `IsTopManifold k M` (Manifold) | `ℍ^k = ℝ^{k−1}×[0,∞)`; topological `k`-manifold possibly with boundary: Hausdorff, second countable, each point has an open neighbourhood homeomorphic to an open subset of `ℝ^k` or to `O ∩ ℍ^k` with `O` open | Thm 4.9 ("connected topological manifold of dimension `k`, possibly with boundary") |
| `BSet.Triv`, `BSet.retr`, `BSet.Mb`, `BSet.trivIdeal`, `BSet.gather` (ManifoldCarrier) | `b` acts trivially; `r_b(x) = b(x,x₀)`; `M_b = r_b(M)`; the ideal of trivially acting elements; `G(z) = e_1(z_1, e_2(z_2, …, x₀))` | App. A, proof of Thm 4.9 (`r_b`, `M_b`, `I`, inverse `g` of Lemma A.5) |
| `patE`, `Consistent`, `gridTree`, `lfold`, `dirSpace`, `leafVals`, `rfold` | as in earlier phases | see rows below |

## Theorems

| declaration (file) | plain-math statement | paper | scope | axioms |
|---|---|---|---|---|
| `DTree.eval_eq_fold` (Tree) | `ev` is the fold into `X → Y` | §3 ("prediction is a fold") | full | std |
| `DTree.eval_relabel` (Tree) | `ev(g·t)(g·x) = ev(t)(x)` for coordinatewise strictly monotone `g` | Prop 2.3 | full, more general (any `g_f` strictly monotone, any linear order) | std |
| `consistent_realized` (Points) | finitely many consistent tests are realised by a point | Lemma 4.3 | full (any linear order without max) | std |
| `DTree.evalPat_gridTree`, `DTree.exists_tree_of_cellFun` (Grid) | complete grid tree computes any function of the pattern on a finite list | Lemma 4.5(d), pattern version | partial | std |
| **`range_tev`** (Semantic) | `Set.range ev = Y[B]` | **Lemma 4.5(d)** | **full** (any `d`, any `Y`) | std |
| `mem_stepFns_iff_detBy` (Semantic) | `f ∈ Y[B]` ⇔ `f` determined by finitely many tests | used in Lemma 4.5(d), Prop 3.2 | full | std |
| `stepFns_map₂`, `stepFns_map`, `const_mem_stepFns` (Semantic) | `Y[B]` closed under pointwise operations; constants | Prop 3.2 preamble | full | std |
| `DTree.exists_shape` (Pooled) | every tree is `map w s` with `leaves s = [0,…,n−1]` | Prop 3.2 (shapes) | full | std |
| `exists_evS` (Pooled) | every `f ∈ stepSub` is `ev t` for some `t` | Lemma 4.5(d) | full | std |
| `Ev_zero`, `pool_zero`, `leaf_zero_eq_zero_of_invariant_with_empty` (Pooled) | conventions on the empty multiset; invariance including ∅ would force `φ(leaf 0) = 0` | Def 2.2(ii) (why forests are non-empty) | full | std |
| `pool_eq` (Pooled) | if `φ = ψ∘ev + c`, `ψ` additive, `B ≠ 0`: `Φ(B) = ψ(Ev B) + c` | Prop 3.2 proof (⇐) | full | std |
| **`forestInvariant_iff`** (Pooled) | `Φ` is `~_F`-invariant ⇔ `∃ ψ : Y[B] →+ ℝ^m, ∃ c, ∀ t, φ t = ψ(ev t) + c` | **Prop 3.2, first sentence** | **full** | std |
| **`map_real_smul_of_leafContinuous`** (Pooled) | if `φ` is continuous in the leaf values and `φ = ψ∘ev + c` with `ψ` additive, then `ψ(a•f) = a•ψ(f)` | **Prop 3.2, "then ψ is ℝ-linear"** | **full** | std |
| **`exists_linear_of_leafContinuous`** (Pooled) | `~_F`-invariant + continuous in leaf values ⇒ `φ = ψ∘ev + c` with `ψ : Y[B] →ₗ[ℝ] ℝ^m` | **Prop 3.2, "φ is real-affine in the tree's function"** | **full** | std |
| `funEquiv_idem`, `funEquiv_contract_left`, `funEquiv_comm` (Idempotent) | three tree equivalences | used in Thm 4.8 | full | std |
| `invariant_sum`, `invariant_idem`, `invariant_comm` (Idempotent) | invariant linear fold: on `span{fold t − fold t₀}`, `P_a+Q_a = id`, `P_a² = P_a`, `P_aP_b = P_bP_a` | Thm 4.8 (ingredient; now used in the full proof) | full (lemmas) | std |
| `card_le_finrank_of_orthogonal` (Idempotent) | #non-zero orthogonal idempotents ≤ dim | Thm 4.8 (`m ≤ n`), Lemma 4.7 | full (lemma) | std |
| `Atoms.atom_mul_self`, `Atoms.atom_mul_atom_of_ne`, `Atoms.sum_atom`, `Atoms.mul_atom`, `Atoms.atom_mul`, `Atoms.eq_sum_atoms` (Commuting) | atoms are orthogonal idempotents summing to `1`; `P E_σ = E_σ P = (σ P ? E_σ : 0)`; `P = Σ_{σ P} E_σ` | Lemma 4.7 proof | full (lemmas) | std |
| `Atoms.isInternal_range_atom` (Commuting) | `U = ⨁_σ range E_σ` (internal direct sum) | Lemma 4.7 proof | full | std |
| `Atoms.card_nonzero_atoms_le`, `Atoms.card_le_two_pow` (Commuting) | ≤ `dim U` non-zero atoms; a finite commuting set of idempotents has ≤ `2^dim U` elements | Lemma 4.7 | full (finite families) | std |
| **`commuting_idempotents_finite`**, **`commuting_idempotents_ncard_le`** (Commuting) | `𝓕 ⊆ End U` pairwise commuting idempotents, `dim U = n < ∞` ⇒ `𝓕` finite and `|𝓕| ≤ 2^n` | **Lemma 4.7, "in particular `|𝓕| ≤ 2^n`"** | **full**, any field | std |
| **`exists_basis_diag`** (Commuting) | same hypotheses ⇒ ∃ basis `b : Fin n → U` with `P (b i) ∈ {b i, 0}` for all `P ∈ 𝓕`, `i` | **Lemma 4.7, simultaneous diagonalisability with 0/1 entries** | **full**, any field | std |
| `StonePt.compl_mem_iff`, `inter_mem_iff`, `union_mem_iff` (StonePoints) | ultrafilter calculus on `B` | Lemma 4.5 proof | full | std |
| `evAt_node` (StonePoints) | `ev_p(node(a,l,r)) = ev_p l` if `H_a ∈ p`, else `ev_p r` | **Lemma 4.5(b)** | full | std |
| `fibre_mem_iff` (StonePoints) | `ev(t)⁻¹(y) ∈ p ⇔ ev_p t = y` | Def 4.1 (`ev_p` = unique `y` with fibre in `p`); Lemma 4.5(a) for tree semantics | full | std |
| `evAt_congr` (StonePoints) | `ev t = ev t' ⇒ ev_p t = ev_p t'` | **Lemma 4.5(c)** | full | std |
| `halfSpace_mem_ofPattern` (StonePoints) | `H_a ∈ ofPattern s ⇔ s a` | Lemma 4.4 (each consistent pattern is a point) | partial (Lemma 4.4's bijection and topology not formalised) | std |
| `funEquiv_mono`, `invariant_mono` (AffineProbe) | `θ ≤ θ'`: `node_{(f,θ')}(node_{(f,θ)}(t₁,t₂),t₂) ~ node_{(f,θ)}(t₁,t₂)`; hence `P_{(f,θ')} P_{(f,θ)} = P_{(f,θ)}` on `U` | Thm 4.8 proof (consistency of the `p_i`) | full | std |
| `dirSpace_mapsTo` (AffineProbe) | `P_a U ⊆ U` | Thm 4.8 proof | full | std |
| `afold_sub_eq_lfold` (AffineProbe) | invariant affine fold minus `w₀` = linear fold with leaves `c − w₀` | Thm 4.8 proof ("idempotence removes the translation") | full | std |
| `image_sub_affineSpan` (AffineProbe) | `aff(W) − w₀ = vectorSpan W` for `w₀ ∈ W` | Thm 4.8 (`U`) | full | std |
| **`affine_invariant_fold_is_probe`** (AffineProbe) | `V` finite-dim real; `~`-invariant `afold`, `w₀ ∈ W`, `U = vectorSpan W`: ∃ `m ≤ dim U`, injective `p : Fin m → S(B)`, `E : Fin m → End U` non-zero, idempotent, pairwise orthogonal, `Σ E_i = 1`, with `fold t = w₀ + Σ_i E_i(c(ev_{p_i} t) − w₀)` for all `t` | **Thm 4.8, main statement** | **full** (any finite-dim `V`) | std |
| **`probe_is_invariant_affine_fold`** (AffineProbe) | `U ≤ V`, `w₀`, any `p_i`, any idempotent, orthogonal `E_i` on `U` with `Σ E_i = 1`, `c` with `c y − w₀ ∈ U` ⇒ ∃ `P, Q, v` with `afold = ` (eq:probe) for all `t`, and that fold is `~`-invariant | **Thm 4.8, converse** | **full**, more general | std |
| `patE_mul_patE_of_ne`, `patE_idem` (Idempotent) | pattern products are orthogonal idempotents | Thm 4.8 (ingredient) | full (lemmas) | std |
| `fold_eq_sum_patterns`, `patE_inconsistent` (LinearFold) | (eq:probe) in linear form for a given commuting-idempotent rule, finite tests | Thm 4.8, finite-tests variant (superseded by `probe_is_invariant_affine_fold`) | partial | std |
| `additive_eq_sum_cells`, `cellMeasure_union`, `additive_eq_sum_cellMeasure`, `linear_eq_sum_cells` (Additive) | additive/linear maps on `C → Y` are sums over cells | Thm 4.12(a),(b) | finite case | std |
| `rfold_eq_sum`, `rfold_invariant` (RegionFold) | RCF = `Σ_y κ(y, R ∩ {ev t = y})`; invariance | Thm 5.2 | full (regions = all subsets of any `X`) | std |
| `box_inter_halfSpace`, `box_inter_compl_halfSpace`, `inter_halfSpace_mem`, `inter_compl_halfSpace_mem`, `univ_mem_boxes`, `empty_mem_boxes` (RegionConverse) | `𝓚` contains `ℝ^d`, `∅`, and is closed under `∩ H_a`, `∩ H_aᶜ` | Def 5.1 ("closed under intersection with `H_a` and `H_aᶜ`") | full | std |
| `boxes_subset` (RegionConverse) | `𝓚 ⊆ B` | Def 5.1 / Thm 5.3 | full | std |
| `rcf_eq_rfold`, `rcf_congr_on_boxes`, `rcf_map`, `rcf_add` (RegionConverse) | `rcf = rfold`; values on `𝓚` depend only on the leaf map on `𝓚`; naturality in leaves; additivity in the leaf map | Def 5.1 | full | std |
| `rcf_split`, `rcf_of_decided`, `rcf_eq_splitSum`, `rcf_congr_of_tev` (RegionConverse) | split additivity on `𝓚` ⇒ every `rcf t` split-additive ⇒ `ev t = ev t'` implies `rcf t R = rcf t' R` for all `R ∈ 𝓚` | Thm 5.3 (⇐) | full (`d ≥ 1`) | std |
| `reach_univ`, `Reach.inter`, `Reach.inter_compl`, `reach_box`, `reach_of_mem_boxes` (RegionConverse) | every `R ∈ 𝓚` is the region of the hole of a tree context (other leaves `y₀`); `∅` via contradictory tests | Thm 5.3 proof (⇒: "every `R ∈ 𝓚` is the region of some leaf") | full (`d ≥ 1` for `∅`) | std |
| `extMeasure_box`, `extMeasure_add` (RegionConverse) | `μ_y` extends `κ(y,·)` and is finitely additive on `B` | Thm 5.3 (existence of the extension) | full (`d ≥ 1`) | std |
| `FinAddB.empty`, `rcf_kMeas`, `finAddB_ext` (RegionConverse) | finitely additive `μ` has `μ ∅ = 0`; RCF of a Boolean tree with leaf map `μ` is `μ(R ∩ {ev t = true})`; two finitely additive functions agreeing on `𝓚` agree on `B` | Thm 5.3 (uniqueness) | full | std |
| **`output_invariant_iff`** (RegionConverse) | `0 < d`: (`∀ t t', t ~ t' → output κ₀ t = output κ₀ t'`) ⇔ `SplitAdd κ₀` | **Thm 5.3, first equivalence** | **full** (`Z` any additive group) | std |
| **`splitAdd_iff_existsUnique_ext`** (RegionConverse) | `0 < d`: `SplitAdd κ₀` ⇔ `∀ y, ∃! μ : B → Z, FinAddB μ ∧ μ|_𝓚 = κ₀(y,·)` | **Thm 5.3, "equivalently, iff each κ(y,·) extends uniquely to a finitely additive function on B"** | **full** | std |
| `onSets_union`, `onSets_empty`, `onSets_biUnion` (Probes) | finite additivity of `μ` on `B`, `μ ∅ = 0`, additivity over finite disjoint families | Prop 5.6 proof | full | std |
| `rcfB_eq_sum` (Probes) | `rcfB μ t R = Σ_{y ∈ S} μ(R ∩ ev(t)⁻¹(y)) y` for `S ⊇ leafVals t` | Thm 5.2 for `𝓡 = B`, `κ = μ(·)y` ("this is `∫_R ev(t) dμ`") | full | std |
| `exists_tree_indicator` (Probes) | for `b ∈ B`, `v ≠ 0`: a tree computing `v·1_b`, with `rcfB μ t R = μ(R ∩ b) v` | Prop 5.6 proof, step (A) (uses Lemma 4.5(d), `Y = ℝ^k`) | full | std |
| `rcfB_atomic` (Probes) | `μ = Σ 1[· ∈ p_i] M_i` ⇒ `rcfB μ t R = Σ_i 1[R ∈ p_i] M_i ev_{p_i}(t)` | **Prop 5.6, probe formula** | full (any representation; distinctness and `M_i ≠ 0` not needed) | std |
| `spanV_le`, `finiteDimensional_spanV`, `finrank_spanV_le` (Probes) | atomic ⇒ `V ⊆ span{R ↦ 1[R∈p_i] M_i e_j}`, so `dim V < ∞` and `dim V ≤ nk` | **Prop 5.6, `⇐` and `dim V ≤ nk`** | full | std |
| `exists_disjoint_mem` (Probes) | distinct `p_1..p_n ∈ S(B)` have pairwise disjoint `b_i ∈ p_i` | **Lemma A.4 (Separation)** | full | std |
| `exists_tev_eq_evAt` (Probes) | `ev_p t` is attained at a real point | auxiliary | full | std |
| `le_finrank_spanV` (Probes) | atomic with distinct `p_i`, `M_i ≠ 0` ⇒ `n ≤ dim V` | **Prop 5.6, `n ≤ dim V`** | full | std |
| `Null.mono`, `null_empty`, `Null.union` (Probes) | null elements form an ideal | App. A proof of Prop 5.6, "null elements form an ideal" | full | std |
| `chargedFamily_le` (Probes) | `dim V < ∞` ⇒ every disjoint charged family has `≤ dim V` members | App. A step (A) | full | std |
| `ChargedFamily.snoc` (Probes) | appending a disjoint charged element | App. A step (B) | full | std |
| `isAtomic_of_finiteDimensional` (Probes) | `dim V < ∞` ⇒ `∃ n p M, IsAtomic μ n p M` | **Prop 5.6, `⇒`** (App. A step (B): family of maximal cardinality, via `Nat.findGreatest`) | full | std |
| **`prop_5_6`** (Probes) | `μ : B → ℝ^{m×k}` finitely additive: (`dim V < ∞` ⇔ `∃ n p M, IsAtomic μ n p M`) ∧ for **every** atomic representation: probe formula ∧ `n ≤ dim V ≤ nk` | **Prop 5.6** | **full** (any `d`, including `0`) | std |
| `BSet.op_bot`, `BSet.op_sup`, `equiv_symm`, `equiv_trans`, `equiv_mono`, `equiv_sup` (BSet) | `0(x,y) = y`; `(b∨c)(x,y) = b(x, c(x,y))`; each `≡_b` is an equivalence; `≡_b ⊆ ≡_c` for `c ≤ b`; `≡_b ∩ ≡_c ⊆ ≡_{b∨c}`; `≡_1` is equality (`ax4`) | App. A preliminaries (cited there from Garner Prop 3.2) | full (**proved** from the axioms, not cited) | std |
| `BSet.germ_equivalence` (BSet) | `≡_p` is an equivalence relation | **Lemma A.1(a)** | full | std |
| `BSet.germ_op_of_mem`, `BSet.germ_op_of_not_mem` (BSet) | `[b(u,v)]_p = [u]_p` if `b ∈ p`, `= [v]_p` otherwise | **Lemma A.1(b)** | full | std |
| `BSet.eq_of_forall_germ` (BSet) | `x ≡_p y` for all `p ∈ S(B)` ⇒ `x = y` | **Lemma A.1(c)** | full (compactness replaced by the prime ideal theorem, Mathlib `DistribLattice.prime_ideal_of_disjoint_filter_ideal`) | std |
| `BSet.germ_fold` (BSet) | in a `B`-set, `[fold env (H_a(−,−)) t]_p = [env(ev_p t)]_p` | Thm 4.6(iii) induction / **Lemma A.2(a)** core | full | std |
| `BSet.fold_invariant` (BSet) | `B`-set with node maps `H_a(−,−)`, any leaf map ⇒ `~`-invariant fold | Thm 4.6 converse | full | std |
| `BSet.ext_of_halfSpace` (BSet) | two `B`-set structures with the same `H_a(−,−)` are equal | Thm 4.6(i) uniqueness | full | std |
| `DTree.fold_bind`, `tev_bind`, `tev_bterm`, `fold_bterm` (StoneFactor) | fold and semantics commute with substitution; `ev(bterm b T₁ T₂) = b(ev T₁, ev T₂)` | Lemma A.3 | full | std |
| `semEval_apply` (StoneFactor) | in `Y[B]`, a term selects at each point `x` the variable `ev(s)(x)` | Lemma A.2 (selection) | full | std |
| `opOf_mem`, `bsetW_halfSpace`, `fold_eq_mkW` (StoneFactor) | `b(W, W) ⊆ W`; `H_a^W = α_a|_W`; the fold is the fold of the `B`-set `W` | Thm 4.6(i) proof | full | std |
| **`thm_4_6_i`** (StoneFactor) | invariant fold ⇒ `α_a(W,W) ⊆ W` and `∃! S : BSet d W, ∀ a w w', S.op (H_a) w w' = α_a w w'` | **Thm 4.6(i)** | **full** | std |
| **`thm_4_6_ii`** (StoneFactor) | `w ↦ ([w]_p)_{p ∈ S(B)}` is injective on `W` | **Thm 4.6(ii)** | **full** | std |
| **`thm_4_6_iii`** (StoneFactor) | `[⦇c,α⦈ t]_p = [c(ev_p t)]_p` in `W_p` | **Thm 4.6(iii)** | **full** | std |
| **`thm_4_6_unique`** (StoneFactor) | `(∀ p, [w]_p = [c(ev_p t)]_p) ⇔ w = ⦇c,α⦈ t` | **Thm 4.6, "Hence"** | **full** | std |
| **`thm_4_6_converse`** (StoneFactor) | any `B`-set `M`, any `c` ⇒ the fold with `α_a = H_a(−,−)` is `~`-invariant | **Thm 4.6, converse** | **full** | std |
| `bsetOfIdentities`, `bsetOfIdentities_halfSpace` (StoneFactor) | identities of `Y[B]` hold in `(M, α)` ⇒ `opOf α` is a `B`-set structure with `H_a = α_a` | Thm 4.6 identities (⇒), App. A "Identities" | full | std |
| `evAt_eq_of_holdsSem` (StoneFactor) | `|Y| ≥ 2`, `s = s'` holds in `Y[B]` ⇒ `ev_p s = ev_p s'` (`sel_p(s) = sel_p(s')`) for all `p` | **Lemma A.2(b)** | full | std |
| **`thm_4_6_identities`** (StoneFactor) | `|Y| ≥ 2`: (every node identity of `Y[B]` holds in `(M, α)`) ⇔ `∃! S : BSet d M, ∀ a, S.op (H_a) = α_a` | **Thm 4.6, identities clause** | **full** | std |
| `convex_halfSpaceK`, `IsTopManifold.locallyPathConnectedSpace`, `IsTopManifold.pathConnectedSpace` (Manifold) | `ℍ^k` is convex; a topological manifold (possibly with boundary) is locally path-connected; a connected one is path-connected | App. A K-PC (cited in the paper; **proved** here) | full | std |
| `continuous_fold_env`, `continuous_opOf` (ManifoldCarrier) | term maps `M^V → M` and the induced operations `b(−,−)` are continuous when the node maps are | App. A, Thm 4.9 setup / density | full | std |
| `holdsIn_of_dense` (ManifoldCarrier) | identities holding for assignments in a dense `D` hold on `M` (`M` Hausdorff, node maps continuous) | **Thm 4.9, "holds in particular if it holds on a dense subset"** | full | std |
| `holdsOn_image` (ManifoldCarrier) | an invariant fold satisfies the identities of `Y[B]` for assignments in its image | **Thm 4.9, "for instance if the fold is invariant with dense image"** | full | std |
| `exists_stonePt_avoiding` (ManifoldCarrier) | ideal `I`, `b` with no element above `b` in `I` ⇒ ∃ `p ∈ S(B)`, `b ∈ p`, `p ∩ I = ∅` | App. A Thm 4.9 proof (replaces compactness of `S(B)`, "Support" step) | full | std |
| `BSet.exists_ne_of_not_triv`, `BSet.trivIdeal` (ManifoldCarrier) | `M_b` non-singleton ⇔ `b` acts non-trivially; trivially acting elements form an ideal | **Lemma A.6** | full | std |
| `BSet.germ_gather_of_mem`, `BSet.germ_gather_none`, `BSet.retr_gather`, `BSet.continuous_gather`, `BSet.continuous_retr` (ManifoldCarrier) | germs of `G(z)`; `r_{e_i}(G(z)) = z_i` for disjoint `e_i`; continuity | **Lemma A.5** (Products), the identities `e_i(g(z), x₀) = z_i`, `g(φ(x)) = x` | full | std |
| `card_le_of_disjoint_nontrivial` (ManifoldCarrier) | **assuming `InvarianceOfDomain` and `ArcTheorem`**: pairwise disjoint, non-trivially acting `e_1..e_N` on a connected `k`-manifold with continuous `B`-operations satisfy `N ≤ k` | **Lemma A.7** | **conditional** | std |
| **`thm_4_9`** (ManifoldCarrier) | **assuming `InvarianceOfDomain` and `ArcTheorem`**: `M` connected `IsTopManifold k M`, continuous `α_a`, all node identities of `Y[B]` hold in `(M, α)` ⇒ ∃ `m ≤ k`, injective `p : Fin m → S(B)`, subspaces `M_i ⊆ M` with ≥ 2 points, `φ : M ≃ₜ Π_i M_i`, `c_i : Y → M_i` with `φ(⦇c,α⦈t)_i = c_i(ev_{p_i} t)` | **Thm 4.9** | **conditional; otherwise full** | std |
| **`thm_4_9_of_dense`**, **`thm_4_9_of_dense_image`** (ManifoldCarrier) | same conclusion if the identities hold for assignments in a dense set / if the fold is invariant with dense image | **Thm 4.9, "in particular … for instance …"** | **conditional** | std |
| `not_ext_of_dim_zero` (RegionConverse) | for `d = 0` the second equivalence fails (`κ ≡ 1`, `Y = Unit`, `Z = ℤ`) | why `d ≥ 1` is needed | full | std |

## Prop 3.2 (`prop:P3mean`) — faithfulness audit (2026-10-24)

Paper: *Let `Y = ℝ^k` … Let `φ : Tree → ℝ^m` and `Φ(B) = |B|⁻¹ Σ_{t∈B} φ(t)`. Then `Φ` is `~_F`-invariant iff
`φ = ψ∘ev + c` for a constant `c` and an additive map `ψ` on step functions. If moreover `φ` is continuous in the
leaf values …, then `ψ` is ℝ-linear and `φ` is real-affine in the tree's function.*

| aspect | paper | Lean | match |
|---|---|---|---|
| features | `d ≥ 1` | any `d : ℕ` | more general |
| leaves / codomain | `ℝ^k`, `ℝ^m` | `Fin k → ℝ`, `Fin m → ℝ` | same |
| forests | non-empty finite multisets, mean semantics | `Multiset`, `B ≠ 0`, `Ev`, `pool` (see *Forest representation* below) | same |
| step functions | Def 4.1: finite image, fibres in `B` = Boolean algebra generated by the `H_a` | `stepFns`, `threshAlg` = `BooleanSubalgebra.closure` | same |
| "additive map on step functions" | `ψ : Y[B] → ℝ^m` additive | `ψ : stepSub d k →+ (Fin m → ℝ)` | same |
| continuity in leaf values | for each fixed shape and tests, tuple of leaf values ↦ `φ` continuous | `LeafContinuous`: shapes `s : DTree A (Fin n)`, one position per leaf, left to right (`leaves s = finRange n`); product topology on `Fin n → ℝ^k` | same |
| "then ψ is ℝ-linear" | ψ from the first part | stated for **every** additive `ψ` and `c` with `φ = ψ∘ev + c` | same (ψ is unique anyway; uniqueness not claimed by paper and not formalised) |
| "φ real-affine in the tree's function" | — | `∃ ψ : stepSub →ₗ[ℝ] ℝ^m, ∃ c, φ = ψ∘ev + c` | same |

**Forest representation (checked 2026-10-24).**
- Lean type: `Multiset (DTree (Fin d × ℝ) (Fin k → ℝ))`. Finite by construction. Multiplicities are kept, so
  `{t, t}` ≠ `{t}`, as in the paper's remark that sum and mean equivalence are incomparable.
- `Ev B = (card B)⁻¹ • Σ ev t` and `pool φ B = (card B)⁻¹ • Σ φ t` are total functions. On the empty multiset
  both are `0`, because Lean has `0⁻¹ = 0` (`Ev_zero`, `pool_zero`). These values carry no meaning and are never
  used.
- `ForestInvariant φ` quantifies only over `B ≠ 0` and `B' ≠ 0`, which is exactly the paper's "forests are
  non-empty finite multisets".
  - Direction ⇒ uses only the non-empty forests `{t}`, `{t₁, t₂}` and `{t₃, leaf 0}`.
  - Direction ⇐ proves `Φ B = Φ B'` only for non-empty `B`, `B'` (`pool_eq` takes `hB : B ≠ 0`).
- Excluding the empty forest is essential, and Lean checks this (`leaf_zero_eq_zero_of_invariant_with_empty`).
  If invariance also held with the empty forest, then `Ev 0 = 0 = Ev {leaf 0}` would force `φ (leaf 0) = 0`, so
  `c = 0`, a strictly stronger conclusion than the paper's "up to a constant". The Lean statement therefore does
  not silently strengthen or weaken Prop 3.2.

No mismatch. Proof follows the paper (singletons; forests `{t₁,t₂}` vs `{t₃, leaf 0}`; ℚ-linearity of additive
maps via `map_inv_natCast_smul`; Cauchy via Mathlib `map_real_smul`). Along the way Lemma 4.5(d) is proved in
full (`range_tev`). (The verification table in App. B of `paper/paper.tex` predates this formalisation and lists
"finite case of (d)" and "no" for Prop 3.2; the status table above is current.)
G3: Prop 3.2 does not pass (elementary; recorded already in docs/notes/phase0.md P3).

## Lemma 4.7 (`lem:idem`) — faithfulness audit (2026-10-24)

Paper: *A commuting family `𝓕` of idempotent operators on a real vector space `U` of dimension `n` is simultaneously
diagonalizable with 0/1 diagonal entries; in particular `|𝓕| ≤ 2^n`.*

| aspect | paper | Lean | match |
|---|---|---|---|
| scalars | ℝ | any field `K` | more general |
| `U` | dimension `n` | `[FiniteDimensional K U]`, `n = finrank K U` | same |
| family | commuting family of idempotents, arbitrary (possibly infinite) | `F : Set (Module.End K U)`, `F.Pairwise Commute`, `∀ P ∈ F, IsIdempotentElem P` | same |
| diagonalisable with 0/1 entries | one basis diagonalising all of `𝓕`, entries in {0,1} | `∃ b : Basis (Fin n) K U, ∀ P ∈ F, ∀ i, P (b i) = b i ∨ P (b i) = 0` | same |
| `|𝓕| ≤ 2^n` | cardinality | `F.Finite` and `F.ncard ≤ 2^n` | same (finiteness stated separately, since `ncard` is 0 for infinite sets) |

No mismatch. **Different proof:** the paper inducts on `n`, splitting `U = im P ⊕ ker P`. Lean instead uses the atoms
`E_σ` of a finite subfamily, computed in the commutative subalgebra it generates:
- `U = ⨁ range E_σ`, which gives the basis;
- each `P` is the sum of the non-zero atoms below it, and there are at most `n` of those, which gives `≤ 2^n`;
- an infinite family would contain a finite subfamily of size `2^n + 1`, so the family is finite.

## Theorem 4.8 (`thm:affine`) — faithfulness audit (2026-10-24)

Paper: *Let `V = ℝ^k`, `c : Y → V` arbitrary and `α_a(l,r) = P_a l + Q_a r + v_a`. If the fold is `~`-invariant with
image `W`, `w₀ ∈ W` and `U = aff(W) − w₀` has dimension `n`, there are `m ≤ n` distinct points `p_i ∈ S(B)` and
non-zero idempotents `E_i` on `U` with `E_iE_j = 0` (`i ≠ j`) and `Σ_i E_i = I_U` such that (eq:probe)
`fold t = w₀ + Σ_{i=1}^m E_i(c(ev_{p_i} t) − w₀)` (for `n = 0`: `m = 0`, the sum is empty and the fold is constant).
Conversely, every formula (eq:probe) is an invariant affine fold.*

| aspect | paper | Lean | match |
|---|---|---|---|
| `V` | `ℝ^k` | any finite-dimensional real vector space | more general |
| `Y`, `c` | arbitrary | arbitrary type `Y`, any `c : Y → V` | same |
| node maps | `P_a l + Q_a r + v_a`, `P_a, Q_a` linear | `afold c P Q v`, `P Q : A → V →ₗ[ℝ] V`, `v : A → V` | same |
| invariance | `t ~ t' ⇒ fold t = fold t'` | `FunEquiv thresholdTest t t' → afold … t = afold … t'` | same |
| `U` | `aff(W) − w₀` | `vectorSpan ℝ W`; equal as sets to `aff(W) − w₀` by `image_sub_affineSpan` | same |
| `n` | `dim U` | `finrank ℝ U` | same |
| points | `m ≤ n` distinct `p_i ∈ S(B)` | `p : Fin m → StonePt d`, `Function.Injective p`, `m ≤ finrank` | same |
| `ev_p` | Def 4.1: `f(p)` = unique `y` with `f⁻¹(y) ∈ p` | `evAt`; `fibre_mem_iff` proves it is that `y` | same |
| `E_i` | non-zero idempotents on `U`, `E_iE_j = 0`, `Σ E_i = I_U` | `E : Fin m → End ℝ U` with `E i ≠ 0`, `E i * E i = E i`, `i ≠ j → E i * E j = 0`, `Σ E i = 1` | same |
| formula | (eq:probe) | `afold c P Q v t = w₀ + Σ_i ↑(E i ⟨c(evAt (p i) t) − w₀, _⟩)` (the membership proof `c y − w₀ ∈ U` is `leaf_sub_mem`) | same |
| `n = 0` clause | `m = 0`, fold constant | follows from `m ≤ n` (empty sum gives `fold t = w₀`) | same (not stated separately) |
| converse | "every formula (eq:probe) is an invariant affine fold" | `probe_is_invariant_affine_fold`: for any subspace `U`, `w₀`, points, idempotent orthogonal `E_i` summing to `1` and `c` with `c y − w₀ ∈ U` there are linear `P_a, Q_a` and `v_a` whose fold equals (eq:probe) and is invariant | same; more general (no `E_i ≠ 0`, no distinctness, `V` any real vector space); `c y − w₀ ∈ U` is needed for (eq:probe) to typecheck and is implicit in the paper |

No mismatch.

**Different proof.** The paper gets the `B`-set structure on `W` from **Theorem 4.6(i)**. The Lean proof does not use
Theorem 4.6 or `B`-sets at all. It uses:
- **four** universally valid tree equivalences: idempotence, left contraction, commutation, and monotonicity in
  `θ` (`funEquiv_mono`). Together they give, on `U`, that `P_a|_U` are commuting idempotents, `Q_a = I − P_a`, and
  `P_{(f,θ')} P_{(f,θ)} = P_{(f,θ)}` for `θ ≤ θ'`;
- Lemma 4.7: the `P_a|_U` form a finite set, whose `m ≤ n` non-zero atoms are the `E_i`;
- for each atom, the pattern `a ↦ [E_i P_a = E_i]`, which is consistent by monotonicity, so `ofPattern` turns it
  into a point `p_i ∈ S(B)` (the surjectivity half of Lemma 4.4, using Lemma 4.3);
- induction on `t`.

The `p_i` are constructed differently from the paper's `{b : β(b)E_i = E_i}`. The statement is existential, so this
does not matter.

**The four tree identities used by the direct proof (exact statements).**
Notation: `node_a(x, y)` for `node(a, x, y)`; `~` is functional equivalence; `a, b ∈ A` are arbitrary tests.

| # | identity (holds for all trees `x, y, z, w`) | Lean | instances actually used in the proof of Thm 4.8 | what it yields on `U` |
|---|---|---|---|---|
| (I1) idempotence | `node_a(x, x) ~ x` | `funEquiv_idem` (Idempotent.lean) | `x = t₀` (removes the translation: `P_a w₀ + Q_a w₀ + v_a = w₀`, in `afold_sub_eq_lfold`); `x = t` arbitrary (in `invariant_sum`) | `P_a + Q_a = I` |
| (I2) left contraction | `node_a(node_a(x, y), z) ~ node_a(x, z)` | `funEquiv_contract_left` (Idempotent.lean) | `x = t`, `y = z = t₀` (`invariant_idem`) | `P_a² = P_a` |
| (I3) commutation | `node_a(node_b(x, y), node_b(z, w)) ~ node_b(node_a(x, z), node_a(y, w))` | `funEquiv_comm` (Idempotent.lean) | `x = t`, `y = z = w = t₀` (`invariant_comm`) | `P_a P_b = P_b P_a` |
| (I4) monotonicity | for a feature `f` and `θ ≤ θ'`: `node_{(f,θ')}(node_{(f,θ)}(x, y), y) ~ node_{(f,θ)}(x, y)` | `funEquiv_mono` (AffineProbe.lean) | `x = t`, `y = t₀` (`invariant_mono`) | `P_{(f,θ')} P_{(f,θ)} = P_{(f,θ)}` |

- In every use, `t` is an arbitrary tree and `t₀` is a fixed tree with `fold t₀ = w₀`.
- The identities are used only through invariance of the fold, `fold t = fold t'` whenever `t ~ t'`.
- (I1)–(I3) hold for **any** interpretation of the tests (Lean: generic `test : A → X → Bool`).
- (I4) is the only one specific to threshold tests: it uses `H_{(f,θ)} ⊆ H_{(f,θ')}`.
- (I4) is used only to make the pattern `a ↦ [E_i P_a = E_i]` consistent, so that it defines a point of `S(B)` via
  Lemma 4.4.
- (I1) and (I2) are exactly B-set axioms (1) and (2) for `b = H_a`. (I3) and (I4) are consequences of the axioms,
  by the pointwise principle (Lemma A.2(a)): both sides select the same variable at every point of `S(B)`.

**Converse: the assumption `c(y) − w₀ ∈ U`** (left implicit in the paper's statement). In
`probe_is_invariant_affine_fold` the leaf map must satisfy `∀ y, c(y) − w₀ ∈ U` (hypothesis `hc`).
- It is needed for (eq:probe) to be well-typed, since each `E_i` is an operator on `U` and is applied to
  `c(ev_{p_i} t) − w₀`.
- It is automatic in the forward direction: there `U = aff(W) − w₀` and `c(y) = fold(leaf y) ∈ W`
  (`leaf_sub_mem`).
- Without it, a natural reading would extend each `E_i` to `V`. That is not what the paper writes, and Lean does not
  formalise it.
- The other hypotheses of the converse are only `E_i² = E_i`, `E_iE_j = 0` (`i ≠ j`) and `Σ E_i = I_U`. Non-zero
  `E_i`, distinct `p_i` and `m ≤ dim U` are **not** needed.

**G3 consequence (honest note).** The Lean proof shows that Theorem 4.8 can be proved without the `B`-set /
Stone-factorisation machinery, from finitely many identities plus linear algebra. The categorical structure is
therefore *not* essential to Theorem 4.8; its role is in Theorem 4.6, and in the manifold case (Theorem 4.9), whose
proof needs the full `B`-action.

**Also now in Lean:** Lemma 4.5(b), (c) (`evAt_node`, `evAt_congr`); the paper's definition of `ev_p`
(`fibre_mem_iff`); the surjectivity half of Lemma 4.4 (`ofPattern`).

## Theorem 5.3 (`thm:RC2out`) — faithfulness audit (2026-10-24)

Paper: *With `𝓡 = 𝓚`, the output is `~`-invariant for all trees iff `κ(y,R) = κ(y,R∩H_a) + κ(y,R∩H_aᶜ)` for all `y`,
`R ∈ 𝓚` and `a ∈ A`; equivalently, iff each `κ(y,·)` extends uniquely to a finitely additive function on `B`.*
(Context, §5: `Z` is a real vector space; Def 5.1: `𝓚` = half-open boxes together with `∅`; `κ : Y × 𝓡 → Z`;
carrier `Z^𝓡`; output = value at `ℝ^d`.)

| aspect | paper | Lean | match |
|---|---|---|---|
| `d` | `d ≥ 1` (Def 2.1) | hypothesis `0 < d` in both equivalences | same. The second equivalence is **false** for `d = 0` (`not_ext_of_dim_zero`). The first holds for `d = 0` too, but Lean states it only for `d ≥ 1`, which is the paper's setting. |
| `Z` | real vector space | any `AddCommGroup Z` | more general |
| `𝓚` | half-open boxes `Π_f(α_f, β_f]`, `α_f ∈ [−∞,∞)`, `β_f ∈ (−∞,∞]`, and `∅` | `boxes d = insert ∅ (range box)`, `lo : WithBot ℝ`, `hi : WithTop ℝ` | same (boxes with `lo_f ≥ hi_f` are empty, hence already in `𝓚`) |
| leaf map | `κ : Y × 𝓚 → Z` | `κ₀ : Y → boxes d → Z` (curried, domain exactly `𝓚`) | same |
| RCF with `𝓡 = 𝓚` | carrier `Z^𝓚`, leaf `R ↦ κ(y,R)`, node `R ↦ l(R∩H_a) + r(R∩H_aᶜ)` | `rcf (extK κ₀)` on carrier `Z^{Set ℝ^d}`, with `κ₀` extended by `0` off `𝓚` | same on `𝓚`: `𝓚` is closed under both intersections, so restricting to `𝓚` gives the paper's fold. `rcf_congr_on_boxes` shows that values on `𝓚` do not depend on the extension. |
| output | `fold(t)(ℝ^d)` | `output κ₀ t = rcf (extK κ₀) t univ` (`univ ∈ 𝓚`) | same |
| "`~`-invariant for all trees" | `t ~ t' ⇒ output t = output t'` | `∀ t t', FunEquiv thresholdTest t t' → output κ₀ t = output κ₀ t'` | same |
| split additivity | for all `y`, `R ∈ 𝓚`, `a ∈ A` | `SplitAdd κ₀` | same |
| "extends uniquely to a finitely additive function on `B`" | for each `y`: exactly one finitely additive `μ : B → Z` with `μ|_𝓚 = κ(y,·)` | `∀ y, ∃! μ : threshAlg d → Z, FinAddB μ ∧ ∀ R : 𝓚, μ R = κ₀ y R` (`𝓚 ⊆ B` is `boxes_subset`) | same. "Finitely additive" = additive on disjoint pairs; `μ ∅ = 0` follows (`FinAddB.empty`). |
| logical form | "A iff B; equivalently, iff C" | `A ↔ B` and `B ↔ C` | same |

No mismatch, apart from the explicit `d ≥ 1`, which the paper assumes throughout.

**Proof differences.**
- **⇐ (split additivity ⇒ invariance).** The paper goes through the extension and Theorem 5.2. Lean argues directly:
  - every `rcf t` is split-additive on `𝓚` (`rcf_split`);
  - splitting `R` along all tests of `t` and `t'` (`splitSum`) leaves regions on which both trees are constant
    (`rcf_of_decided`), and there they agree because `ev t = ev t'`.
  - This gives invariance on every `R ∈ 𝓚`, not only at `ℝ^d`.
- **⇒.** As in the paper. Every `R ∈ 𝓚` is the region of a hole in a tree context (`Reach`), with `∅` obtained from
  `H_a ∩ H_aᶜ`. Replacing `leaf y` by `node(a, leaf y, leaf y)` in the hole gives split additivity.
- **Extension.**
  - The paper sums over grid cells. Lean instead defines `μ_y(b)` as the RCF output of any tree computing the
    indicator `1_b`, with leaf map `κ(y,·)` on `true` leaves and `0` on `false` leaves. This is well defined by
    the ⇐ direction.
  - Finite additivity: Lean uses a tree computing the pair `(1_b, 1_c)`, together with naturality (`rcf_map`) and
    additivity (`rcf_add`) in the leaf map.
  - Uniqueness: for a finitely additive `μ`, the same RCF computes `μ(b)` (`rcf_kMeas`), and it depends only on the
    values on `𝓚` (`rcf_congr_on_boxes`).

**G3.** Theorem 5.3 does not pass: its proof is elementary and measure-theoretic, consistent with the phase 2 "WEAK
PASS" assessment of RC1–RC4. The Lean proof uses no categorical structure.

## Proposition 5.6 (`prop:RC4`) — faithfulness audit (2026-10-25)

Paper: *Let `Y = ℝ^k`, `𝓡 = B`, `μ : B → ℝ^{m×k}` finitely additive, `κ(y,R) = μ(R)y`, and let `V` be the span of
the RCF values `⦇c,α⦈(t) ∈ Z^B` over all trees with leaves in `ℝ^k`. Then `dim V < ∞` iff
`μ = Σ_{i=1}^n M_i δ_{p_i}` for finitely many distinct `p_i ∈ S(B)` and non-zero `M_i`; in that case
`⦇c,α⦈(t)(R) = Σ_i 1[R ∈ p_i] M_i ev_{p_i}(t)` and `n ≤ dim V ≤ nk`.*

| aspect | paper | Lean | match |
|---|---|---|---|
| leaves | `Y = ℝ^k`, all trees with leaves in `ℝ^k` | `DTree (Fin d × ℝ) (Fin k → ℝ)`; `V` spans over **all** such trees | same |
| regions | `𝓡 = B`, the whole Boolean algebra | carrier `threshAlg d → (Fin m → ℝ)`, i.e. functions on all of `B`. The node rule uses `R ∩ H_a, R ∩ H_aᶜ ∈ B`. No extension off `B` is used. | same |
| `μ` | `B → ℝ^{m×k}`, finitely additive | `μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ`, `FinAddB μ` (additive on disjoint pairs; `μ ∅ = 0` follows) | same |
| `κ` | `κ(y,R) = μ(R) y` | leaf rule `R ↦ μ R *ᵥ y` | same |
| `Z^B`, `V` | span of `⦇c,α⦈(t) ∈ Z^B` | `spanV μ = span ℝ (range (rcfB μ))` in `B → ℝ^m` | same (`Z = ℝ^m`, forced by `μ(R) ∈ ℝ^{m×k}`) |
| `dim V < ∞` | | `FiniteDimensional ℝ (spanV μ)` | same |
| atomic form | `μ = Σ_{i=1}^n M_i δ_{p_i}`, distinct `p_i ∈ S(B)`, `M_i ≠ 0`, `δ_p(b) = 1[b ∈ p]` | `IsAtomic μ n p M`: `p : Fin n → StonePt d` injective, `M i ≠ 0`, `μ b = Σ_i (if b ∈ p_i then M_i else 0)` | same (`n = 0` allowed: `μ = 0`) |
| "in that case" | the formula and `n ≤ dim V ≤ nk` | proved for **every** `(n, p, M)` with `IsAtomic μ n p M` | same; the paper's "in that case" refers to the representation, and Lean covers all of them |
| probe formula | `⦇c,α⦈(t)(R) = Σ_i 1[R ∈ p_i] M_i ev_{p_i}(t)` | `rcfB μ t R = Σ_i (if R ∈ p_i then M_i *ᵥ evAt (p_i) t else 0)` | same |
| `n ≤ dim V ≤ nk` | | `n ≤ finrank ℝ (spanV μ) ∧ finrank ℝ (spanV μ) ≤ n * k` | same |
| `d` | `d ≥ 1` | any `d` | more general (unlike Thm 5.3, nothing here needs a test) |

No mismatch.

**Proof.**
- `⇒` follows App. A (§ Proof of Proposition 5.6) step by step:
  - null and charged elements; null elements form an ideal;
  - (A): disjoint charged families have at most `dim V` members, via trees computing `v_i 1_{b''_i}` and evaluation
    at `R = b''_j`;
  - (B): a family of **maximal cardinality** (`Nat.findGreatest`);
  - `b₀` is null, each `b_i` is indivisible, `p_i = {c : b_i ∩ c charged}` is an ultrafilter, the representation
    holds, and `M_i ≠ 0`.
- `⇐` and the formula: Lean proves the formula by direct induction on `t` with the ultrafilter calculus. The paper
  instead derives it from Theorem 5.2. `dim V ≤ nk` comes from the `nk` generators.
- `n ≤ dim V` in the "in that case" clause: the paper gets it from (A). Lean proves it directly, for any
  representation:
  - Separation (Lemma A.4, `exists_disjoint_mem`) gives disjoint `b_i ∈ p_i`;
  - the trees computing `v_i 1_{b_i}` give `n` linearly independent elements of `V`.

**Also new in Lean:**
- Theorem 5.2 for `𝓡 = B` with linear leaf map (`rcfB_eq_sum`);
- Lemma A.4 (Separation, `exists_disjoint_mem`).

**G3.** Prop 5.6 does not pass: it is elementary measure theory, as the phase 2 WEAK PASS note says, and the Lean
proof uses no categorical structure.

## Theorem 4.6 (`thm:germs`) — faithfulness audit (2026-10-25)

Paper: *Let `⦇c,α⦈` be `~`-invariant with image `W`. Then: (i) `W` is closed under the `α_a` and carries a unique
`B`-set structure with `H_a(−,−) = α_a|_W`; (ii) the map `W → Π_{p∈S(B)} W_p` is injective; (iii)
`[⦇c,α⦈t]_p = [c(ev_p t)]_p` for all `t` and `p`. Hence `⦇c,α⦈t` is the unique `w ∈ W` with
`[w]_p = [c(ev_p t)]_p` for every `p`. Conversely, any `B`-set with any leaf map gives an invariant fold; and for
`|Y| ≥ 2`, an algebra satisfies every node identity of the semantic algebra iff its node maps extend to a (unique)
`B`-set structure.*

| aspect | paper | Lean | match |
|---|---|---|---|
| algebra | `(M, c, α)`, `c : Y → M`, `α_a : M² → M`, arbitrary sets | arbitrary types `Y`, `M`; `c : Y → M`; `α : Fin d × ℝ → M → M → M` | same |
| invariance | `t ~ t' ⇒ ⦇c,α⦈t = ⦇c,α⦈t'` | hypothesis `hinv` | same |
| `B`-set | Def 4.2, axioms (1)–(6), operations indexed by `b ∈ B` | `BSet d X`; `B = threshAlg d` with its Boolean algebra structure (`⊤`, `ᶜ`, `⊓`) | same |
| (i) | closure; unique `B`-set structure on `W` with `H_a^W = α_a|_W` | `thm_4_6_i`: closure, and `∃!` structure on the subtype `W` with `S.op (hB a) = α_a` on `W` | same |
| `≡_p`, `W_p`, `[w]_p` | Def 4.2 | `germ`, `Stalk` (quotient by the setoid of Lemma A.1(a)), `germOf` | same |
| (ii) | `W → Π_p W_p` injective | `thm_4_6_ii` (for the structure of (i), which is unique) | same |
| (iii) | `[⦇c,α⦈t]_p = [c(ev_p t)]_p` | `thm_4_6_iii`; `c(ev_p t)` is `mkW c α (leaf (ev_p t))`, the element `c(ev_p t) ∈ W` | same |
| `ev_p` | Def 4.1 | `evAt`, equal to the paper's definition by `fibre_mem_iff` | same |
| "Hence" | uniqueness of `w` | `thm_4_6_unique` (an iff) | same |
| converse | any `B`-set, any leaf map ⇒ invariant fold (node maps `H_a(−,−)`) | `thm_4_6_converse` | same |
| node identities | pairs of node terms; holds in `Y[B]` for all assignments in `Y[B]`, in `M` for all assignments in `M` | `HoldsSem Y s s'`, `HoldsIn α s s'`; terms are trees with variable leaves in `ℕ` | same: any identity in finitely many variables is an identity in `ℕ`-variables after renaming, and conversely each `ℕ`-term uses finitely many variables |
| `|Y| ≥ 2` | hypothesis of the identities clause | `∃ y₁ y₂ : Y, y₁ ≠ y₂` | same. Lean, like the paper, assumes it for the whole iff. Only ⇐ uses it. |
| "extend to a (unique) `B`-set structure" | existence, and uniqueness | `∃! S : BSet d M, ∀ a, S.op (hB a) = α_a` | same |

No mismatch.

**Proof notes and differences from App. A (§ Proof of Theorem 4.6).**
- **Garner Prop 3.2.** The paper cites these facts; Lean **proves** them from axioms (1)–(6): `op_bot`, `op_sup`,
  `equiv_symm`, `equiv_trans`, `equiv_mono`, `equiv_sup`.
- **Lemma A.1(c).** The paper uses compactness of `S(B)` (Stone). Lean uses the prime ideal theorem (Mathlib, via
  Zorn):
  - `{b : x ≡_b y}` is an ideal of `B`;
  - if it misses `⊤`, a prime ideal containing it gives a point `p ∈ S(B)` at which `x ≢_p y`.
  - The choice principle is the same, and only `Classical.choice` is used.
- **Lemma A.3.** The paper's contexts `τ_e` are defined by recursion on a Boolean expression `e` for `b`. Lean's
  context for `b` is a Boolean tree computing `1_b` (`indTree b`, from Lemma 4.5(d)). The role is the same: a node
  term whose semantics is `b(−,−)` (`tev_bterm`). The paper chooses an expression `e`; Lean chooses a tree. Either
  way the operation on `W` is independent of the choice, by invariance.
- **(i), existence.** As in the paper: `b^W(w, w') := τ_b^M(w, w')`.
  - Each axiom holds on `W` because both sides are folds of functionally equivalent trees.
  - Closure: `opOf_mem`.
  - Uniqueness: as in the paper, axioms (4)–(6) force the recursion. In Lean this is an induction over the
    generation of `B` (`ext_of_halfSpace`), using `0(x,y) = y` and `(b∨c)(x,y) = b(x, c(x,y))`.
- **(iii).** By induction, via `germ_fold` (the paper's induction, done once for any `B`-set).
- **Identities.**
  - ⇒: every `B`-set axiom, written with contexts, is an identity of `Y[B]`, because both sides select the same
    variable at every point (`holdsSem_of_tev`).
  - ⇐: Lemma A.2(b) (`evAt_eq_of_holdsSem`) uses `|Y| ≥ 2`. Lemma A.2(a) is `germ_fold` followed by separation.
- **Prop 3.1 (`prop:P1`)** is not formalised as a separate statement. The paper's proof of (i) uses it. The Lean
  proof works directly with trees representing elements of `W` and does not need the homomorphism `h`.

**G3.** Theorem 4.6 is the result where the algebraic structure does essential work: the identities clause
characterises the models of the equational theory of tree semantics as `B`-sets, and the Lean proof uses that
structure throughout (germs, stalks, separation). Contrast with Theorem 4.8, whose Lean proof avoids it.
Assessment otherwise unchanged from docs/notes/phase1.md: the ingredients are known `B`-set theory (Bergman; Garner); the
assembly for threshold-tree folds is new here.

## Theorem 4.9 (`thm:manifold`) — CONDITIONAL formalisation (2026-10-25)

> **Conditional result.** `thm_4_9`, `thm_4_9_of_dense`, `thm_4_9_of_dense_image` and `card_le_of_disjoint_nontrivial`
> are proved **assuming two classical theorems of topology**, passed as explicit hypotheses:
> - `hIoD : InvarianceOfDomain` (Brouwer's invariance of domain);
> - `hArc : ArcTheorem` (a path-connected Hausdorff space is arcwise connected).
>
> Both are Lean **propositions** (`def … : Prop` in `Manifold.lean`), not axioms. `#print axioms thm_4_9` gives
> `[propext, Classical.choice, Quot.sound]`. Neither theorem is in Mathlib (`v4.34.1`, see below), so the Lean result
> is: (invariance of domain ∧ arc theorem) ⇒ Theorem 4.9. The paper cites both as KNOWN (App. A: K-IoD, K-Arc).
> Everything else used by the paper's proof is proved in Lean, including K-PC (a connected manifold is
> path-connected) and the replacement of compactness of `S(B)`.

Paper: *Let `M` be a connected topological manifold of dimension `k`, possibly with boundary, with continuous node
maps, and suppose every node identity of the semantic algebra holds on all of `M`; this holds in particular if it
holds on a dense subset, for instance if the fold is invariant with dense image. Then there are `m ≤ k` distinct
points `p_i ∈ S(B)`, spaces `M_i` with at least two points, a homeomorphism `φ : M → Π_{i≤m} M_i` and maps
`c_i : Y → M_i` with `φ(⦇c,α⦈t) = (c_i(ev_{p_i}t))_i` for every tree `t`.*

**The two hypotheses, exactly as stated in Lean:**
- `InvarianceOfDomain := ∀ (N : ℕ) (U : Set (Fin N → ℝ)), IsOpen U → ∀ f : U → (Fin N → ℝ), Continuous f →
  Function.Injective f → IsOpen (Set.range f)`.
  - This is the standard statement for `ℝ^N`: `Fin N → ℝ` with the product topology, which is the Euclidean topology.
- `ArcTheorem.{u} := ∀ (X : Type u) [TopologicalSpace X] [T2Space X] [PathConnectedSpace X] (x y : X), x ≠ y →
  ∃ γ : Path x y, Function.Injective γ`.
  - It is required only in the universe of `M`.
  - The paper's K-Arc uses only "contains an arc if it has ≥ 2 points", which follows from this.

| aspect | paper | Lean | match |
|---|---|---|---|
| `M` | connected topological manifold of dimension `k`, possibly with boundary | `IsTopManifold k M`: Hausdorff, second countable, locally homeomorphic to open subsets of `ℝ^k` or relatively open subsets of `ℍ^k`; `[ConnectedSpace M]`. `k = 0` allowed. | same. Second countability is in the definition but unused. |
| node maps | continuous | `∀ a, Continuous (fun q : M × M => α a q.1 q.2)` | same |
| identities | every node identity of the semantic algebra holds on all of `M` | `∀ s s', HoldsSem Y s s' → HoldsIn α s s'` (as in Thm 4.6) | same |
| "in particular … dense subset" | | `thm_4_9_of_dense` (identities for assignments in a dense `D`) | same |
| "for instance … invariant with dense image" | | `thm_4_9_of_dense_image` | same |
| `m ≤ k` distinct `p_i ∈ S(B)` | | `m ≤ k`, `p : Fin m → StonePt d` injective | same |
| spaces `M_i` with ≥ 2 points | spaces | subspaces `Mi i : Set M` (the retracts `r_{b_i}(M)`, as in the proof), each with two distinct points | same. The Lean version is more specific: the `M_i` are subspaces of `M`. |
| homeomorphism | `φ : M → Π_i M_i` | `φ : M ≃ₜ ((i : Fin m) → Mi i)` | same |
| `c_i`, formula | `φ(⦇c,α⦈t) = (c_i(ev_{p_i}t))_i` | `∀ t i, φ (fold c α t) i = ci i (evAt (p i) t)` | same |
| classical inputs | K-IoD, K-Arc, K-PC, compactness of `S(B)` (cited) | K-IoD, K-Arc are **hypotheses**; K-PC **proved** (`IsTopManifold.pathConnectedSpace`); compactness replaced by the prime ideal theorem (`exists_stonePt_avoiding`) | see note |

No mismatch other than the stated conditionality.

**Proof.** The proof follows App. A step by step:
- **Density:** `holdsIn_of_dense`, `holdsOn_image`.
- **Setup:** `M` is a `B`-set with continuous operations, via `bsetOfIdentities` from Thm 4.6 and `continuous_opOf`.
  The paper's `|Y| = 1` case split is unnecessary, because the ⇒ direction of the identities clause does not need
  `|Y| ≥ 2`.
- **Lemma A.5:** `retr_gather`; and `g(φ(x)) = x` via germs.
- **Lemma A.6:** `exists_ne_of_not_triv`, `trivIdeal`.
- **Lemma A.7:** `card_le_of_disjoint_nontrivial`.
  - It builds arcs in the factors (`hArc`), and from them the embedded cube `ε : [0,1]^N → M`.
  - It then clamps to `ℝ^N`, restricts to the open set `(0,1)^N ∩ E⁻¹(chart domain)`, composes with the chart and
    the zero extension `ℝ^k → ℝ^N`, and applies `hIoD`.
  - The resulting open set lies in the hyperplane `{x_k = 0}`. That is impossible, as shown by an explicit
    perturbation `w + (δ/2) e_k`.
  - The paper uses Lemma A.7 for the atoms of a finite subalgebra. Lean states it for any pairwise disjoint family,
    which is what the Support step needs.
- **Support `Σ`:**
  - `|Σ| ≤ k` via Separation (`exists_disjoint_mem`) and Lemma A.7.
  - "`[b] ∩ Σ = ∅` ⇒ `b` acts trivially" via the prime ideal theorem instead of compactness.
- **Decomposition, action, formula:** as in the paper, with every `B`-identity checked by germs and separation
  (Lemma A.1).

**What would remove the conditionality.** Proving `InvarianceOfDomain` and `ArcTheorem` in Lean.
- Invariance of domain needs the homology of spheres or Brouwer's fixed-point theorem; Mathlib has neither.
- The arc theorem needs some continuum theory.

**Mathlib availability (checked 2026-10-25, tag `v4.34.1`):**
- **Invariance of domain: absent.**
  - No Brouwer fixed-point theorem and no no-retraction theorem.
  - Singular homology has only `H_0` and homotopy invariance. `EilenbergSteenrod.lean` contains axioms only.
  - Mathlib's own TODO in `Geometry/Manifold/IsManifold/InteriorBoundary.lean` says that topological manifolds
    "will require e.g. the homology of spheres".
  - Small inductive dimension exists (`Topology/SmallInductiveDimension.lean`), but `ind [0,1]^N = N` does not.
- **Arc theorem: absent.**
- **Available and used:** `isClosed_eq`, `dense_pi`, `PathConnectedSpace.of_locallyPathConnectedSpace`,
  `locallyPathConnectedSpace_iff_pathComponentIn_mem_nhds`, `Convex.isPathConnected`, `JoinedIn.map`,
  `continuous_projIcc`, and Mathlib's prime ideal theorem.
