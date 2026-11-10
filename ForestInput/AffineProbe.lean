/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Commuting
import ForestInput.StonePoints
import Mathlib.LinearAlgebra.AffineSpace.AffineSubspace.Basic
import Mathlib.LinearAlgebra.Projection

/-!
# Affine invariant folds are probes (paper Theorem 4.8, `thm:affine`)

*Let `V = ℝ^k`, `c : Y → V` arbitrary and `α_a(l,r) = P_a l + Q_a r + v_a`. If the fold is
`~`-invariant with image `W`, `w₀ ∈ W` and `U = aff(W) − w₀` has dimension `n`, there are `m ≤ n`
distinct points `p_i ∈ S(B)` and non-zero idempotents `E_i` on `U` with `E_iE_j = 0` (`i ≠ j`) and
`Σ_i E_i = I_U` such that `⦇c,α⦈ t = w₀ + Σ_{i=1}^m E_i (c(ev_{p_i} t) − w₀)` (eq:probe).
Conversely, every formula (eq:probe) is an invariant affine fold.*

* `affine_invariant_fold_is_probe`: the forward direction, for any finite-dimensional real
  vector space `V`. Here `U = vectorSpan ℝ W`; `image_sub_affineSpan` checks that this is the set
  `aff(W) − w₀`.
* `probe_is_invariant_affine_fold`: the converse.

**Proof route (differs from the paper's).** The paper derives the `B`-set structure on `W` from
Theorem 4.6(i). Here only four tree equivalences are used: idempotence, left contraction,
commutation (`Idempotent.lean`), and monotonicity in the threshold (`funEquiv_mono`). On `U` they
make the `P_a` commuting idempotents with `P_(f,θ) ≤ P_(f,θ')` for `θ ≤ θ'`. By Lemma 4.7
(`Commuting.lean`) the `P_a|_U` form a finite set. The non-zero atoms `E_σ` of that set are the
`E_i`, and each atom defines a consistent pattern of the tests, hence a point
`p_i = ofPattern …` of `S(B)` (`StonePoints.lean`).
-/

noncomputable section

namespace ForestInput

open DTree Finset Module
open scoped Classical

variable {d : ℕ} {Y V : Type*} [AddCommGroup V] [Module ℝ V]

/-- The affine fold with node maps `α_a(l, r) = P_a l + Q_a r + v_a`. -/
def afold (c : Y → V) (P Q : Fin d × ℝ → V →ₗ[ℝ] V) (v : Fin d × ℝ → V) :
    DTree (Fin d × ℝ) Y → V :=
  fold c (fun a l r => P a l + Q a r + v a)

/-- `aff(W) − w₀` is the vector span of `W` (for `w₀ ∈ W`). -/
theorem image_sub_affineSpan {s : Set V} {w₀ : V} (hw₀ : w₀ ∈ s) :
    (fun x => x - w₀) '' (affineSpan ℝ s : Set V) = vectorSpan ℝ s := by
  ext u
  constructor
  · rintro ⟨x, hx, rfl⟩
    rw [← direction_affineSpan]
    exact AffineSubspace.vsub_mem_direction hx (subset_affineSpan ℝ s hw₀)
  · intro hu
    refine ⟨u + w₀, ?_, by simp⟩
    rw [← direction_affineSpan] at hu
    exact AffineSubspace.vadd_mem_of_mem_direction hu (subset_affineSpan ℝ s hw₀)

theorem leaf_sub_mem {c : Y → V} {P Q : Fin d × ℝ → V →ₗ[ℝ] V} {v : Fin d × ℝ → V} {w₀ : V}
    (hw₀ : w₀ ∈ Set.range (afold c P Q v)) (y : Y) :
    c y - w₀ ∈ vectorSpan ℝ (Set.range (afold c P Q v)) :=
  vsub_mem_vectorSpan ℝ (⟨leaf y, rfl⟩ : c y ∈ Set.range (afold c P Q v)) hw₀

/-- Monotonicity of tests in the threshold: for `θ ≤ θ'`,
`node (f,θ') (node (f,θ) t₁ t₂) t₂ ~ node (f,θ) t₁ t₂`. -/
theorem funEquiv_mono (f : Fin d) {θ θ' : ℝ} (h : θ ≤ θ') (t₁ t₂ : DTree (Fin d × ℝ) Y) :
    FunEquiv thresholdTest (node (f, θ') (node (f, θ) t₁ t₂) t₂) (node (f, θ) t₁ t₂) := by
  funext x
  by_cases hx : x f ≤ θ
  · have hx' : x f ≤ θ' := hx.trans h
    simp [eval, evalPat, thresholdTest, hx, hx']
  · by_cases hx' : x f ≤ θ' <;> simp [eval, evalPat, thresholdTest, hx, hx']

section LinearLemmas

variable {c : Y → V} {P Q : Fin d × ℝ → V →ₗ[ℝ] V}

/-- The direction space of a linear fold is mapped into itself by every `P_a`. -/
theorem dirSpace_mapsTo (t₀ : DTree (Fin d × ℝ) Y) (a : Fin d × ℝ) :
    ∀ u ∈ dirSpace c P Q t₀, P a u ∈ dirSpace c P Q t₀ := by
  intro u hu
  have hle : dirSpace c P Q t₀ ≤ (dirSpace c P Q t₀).comap (P a) := by
    refine Submodule.span_le.2 ?_
    rintro _ ⟨t, rfl⟩
    have e : P a (lfold c P Q t - lfold c P Q t₀)
        = (lfold c P Q (node a t t₀) - lfold c P Q t₀)
          - (lfold c P Q (node a t₀ t₀) - lfold c P Q t₀) := by
      simp only [lfold, DTree.fold, map_sub]; abel
    simp only [SetLike.mem_coe, Submodule.mem_comap, e]
    exact Submodule.sub_mem _ (Submodule.subset_span ⟨_, rfl⟩) (Submodule.subset_span ⟨_, rfl⟩)
  exact hle hu

theorem invariant_mono
    (hinv : ∀ t t', FunEquiv thresholdTest t t' → lfold c P Q t = lfold c P Q t')
    (t₀ : DTree (Fin d × ℝ) Y) (f : Fin d) {θ θ' : ℝ} (hθ : θ ≤ θ') :
    ∀ u ∈ dirSpace c P Q t₀, P (f, θ') (P (f, θ) u) = P (f, θ) u := by
  have h : ∀ t, lfold c P Q (node (f, θ') (node (f, θ) t t₀) t₀)
      = lfold c P Q (node (f, θ) t t₀) := fun t => hinv _ _ (funEquiv_mono f hθ t t₀)
  have gen : Set.EqOn (P (f, θ') ∘ₗ P (f, θ)) (P (f, θ))
      (Set.range fun t => lfold c P Q t - lfold c P Q t₀) := by
    rintro _ ⟨t, rfl⟩
    have h1 := h t
    have h0 := h t₀
    simp only [lfold, DTree.fold, map_add] at h1 h0
    simp only [LinearMap.comp_apply, map_sub]
    have := congrArg₂ (· - ·) h1 h0
    linear_combination (norm := module) this
  intro u hu
  exact LinearMap.eqOn_span gen hu

end LinearLemmas

section Forward

variable [FiniteDimensional ℝ V] {c : Y → V} {P Q : Fin d × ℝ → V →ₗ[ℝ] V} {v : Fin d × ℝ → V}

omit [FiniteDimensional ℝ V] in
/-- Centring: the affine fold minus `w₀ = afold t₀` is the linear fold with leaves `c − w₀`. -/
theorem afold_sub_eq_lfold
    (hinv : ∀ t t', FunEquiv thresholdTest t t' → afold c P Q v t = afold c P Q v t')
    (t₀ : DTree (Fin d × ℝ) Y) (t : DTree (Fin d × ℝ) Y) :
    afold c P Q v t - afold c P Q v t₀ = lfold (fun y => c y - afold c P Q v t₀) P Q t := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr =>
    have hv : P a (afold c P Q v t₀) + Q a (afold c P Q v t₀) + v a = afold c P Q v t₀ :=
      hinv _ _ (funEquiv_idem thresholdTest a t₀)
    change P a (afold c P Q v l) + Q a (afold c P Q v r) + v a - afold c P Q v t₀
      = P a (lfold _ P Q l) + Q a (lfold _ P Q r)
    rw [← ihl, ← ihr, map_sub, map_sub]
    linear_combination (norm := module) hv

/-- **Paper Theorem 4.8, forward direction.** -/
theorem affine_invariant_fold_is_probe
    (hinv : ∀ t t', FunEquiv thresholdTest t t' → afold c P Q v t = afold c P Q v t')
    {w₀ : V} (hw₀ : w₀ ∈ Set.range (afold c P Q v)) :
    ∃ (m : ℕ) (p : Fin m → StonePt d)
      (E : Fin m → Module.End ℝ (vectorSpan ℝ (Set.range (afold c P Q v)))),
      m ≤ finrank ℝ (vectorSpan ℝ (Set.range (afold c P Q v))) ∧
      Function.Injective p ∧
      (∀ i, E i ≠ 0) ∧ (∀ i, E i * E i = E i) ∧ (∀ i j, i ≠ j → E i * E j = 0) ∧
      ∑ i, E i = 1 ∧
      ∀ t, afold c P Q v t
        = w₀ + ∑ i, ((E i ⟨c (evAt (p i) t) - w₀, leaf_sub_mem hw₀ _⟩ :
            vectorSpan ℝ (Set.range (afold c P Q v))) : V) := by
  obtain ⟨t₀, rfl⟩ := hw₀
  set W := Set.range (afold c P Q v)
  set U := vectorSpan ℝ W
  set w₀ := afold c P Q v t₀
  let c' : Y → V := fun y => c y - w₀
  -- the centred fold is linear and invariant
  have hlin := afold_sub_eq_lfold hinv t₀
  have hlinv : ∀ t t', FunEquiv thresholdTest t t' → lfold c' P Q t = lfold c' P Q t' := by
    intro t t' h
    rw [← hlin, ← hlin, hinv t t' h]
  have hl0 : lfold c' P Q t₀ = 0 := by rw [← hlin, sub_self]
  -- `U` is the direction space of the centred linear fold
  have hU : U = dirSpace c' P Q t₀ := by
    rw [show U = vectorSpan ℝ W from rfl,
      vectorSpan_eq_span_vsub_set_right (k := ℝ) (Set.mem_range_self t₀)]
    unfold dirSpace
    congr 1
    ext u
    simp only [Set.mem_image, Set.mem_range, vsub_eq_sub]
    constructor
    · rintro ⟨_, ⟨t, rfl⟩, rfl⟩; exact ⟨t, by rw [hl0, sub_zero, ← hlin]⟩
    · rintro ⟨t, rfl⟩; exact ⟨_, ⟨t, rfl⟩, by rw [hl0, sub_zero, ← hlin]⟩
  have hmaps : ∀ a, ∀ u ∈ U, P a u ∈ U := fun a u hu => by
    rw [hU] at hu ⊢; exact dirSpace_mapsTo t₀ a u hu
  -- the restricted operators
  let π : Fin d × ℝ → Module.End ℝ U := fun a => (P a).restrict (hmaps a)
  have hπ : ∀ a (u : U), ((π a u : U) : V) = P a u := fun _ _ => rfl
  have hidem : ∀ a, π a * π a = π a := fun a => by
    ext u
    simp only [Module.End.mul_apply, hπ]
    exact invariant_idem hlinv t₀ a u (hU ▸ u.2)
  have hcomm : ∀ a b, π a * π b = π b * π a := fun a b => by
    ext u
    simp only [Module.End.mul_apply, hπ]
    exact invariant_comm hlinv t₀ a b u (hU ▸ u.2)
  have hmono : ∀ (f : Fin d) {θ θ' : ℝ}, θ ≤ θ' → π (f, θ') * π (f, θ) = π (f, θ) :=
    fun f θ θ' h => by
      ext u
      simp only [Module.End.mul_apply, hπ]
      exact invariant_mono hlinv t₀ f h u (hU ▸ u.2)
  have hsumPQ : ∀ a (u : U), Q a u = (u : V) - π a u := fun a u => by
    rw [hπ, eq_sub_iff_add_eq', invariant_sum hlinv t₀ a u (hU ▸ u.2)]
  -- Lemma 4.7: the family is finite
  let F : Set (Module.End ℝ U) := Set.range π
  have hcF : F.Pairwise Commute := by
    rintro _ ⟨a, rfl⟩ _ ⟨b, rfl⟩ _; exact hcomm a b
  have hidF : ∀ R ∈ F, IsIdempotentElem R := by
    rintro _ ⟨a, rfl⟩; exact hidem a
  have hfin := commuting_idempotents_finite hcF hidF
  let S := hfin.toFinset
  have hcS : (S : Set (Module.End ℝ U)).Pairwise Commute := by simpa [S] using hcF
  have hidS : ∀ R ∈ S, IsIdempotentElem R := fun R hR => hidF R (by simpa [S] using hR)
  have memS : ∀ a, π a ∈ S := fun a => by simp [S, F]
  let πS : Fin d × ℝ → S := fun a => ⟨π a, memS a⟩
  -- the non-zero atoms
  let N := univ.filter fun σ : S → Bool => Atoms.atom S hcS σ ≠ 0
  let m := N.card
  let e : Fin m ≃ N := N.equivFin.symm
  let σ : Fin m → S → Bool := fun i => (e i).1
  have hσne : ∀ i, Atoms.atom S hcS (σ i) ≠ 0 := fun i => (mem_filter.1 (e i).2).2
  have hσinj : Function.Injective σ := fun i j h => e.injective (Subtype.ext h)
  let E : Fin m → Module.End ℝ U := fun i => Atoms.atom S hcS (σ i)
  -- each atom is a consistent pattern of the tests
  let s : Fin m → Fin d × ℝ → Bool := fun i a => σ i (πS a)
  have hEπ : ∀ i a, E i * π a = if s i a then E i else 0 := fun i a =>
    Atoms.atom_mul hidS (πS a) (σ i)
  have hπE : ∀ i a, π a * E i = if s i a then E i else 0 := fun i a =>
    Atoms.mul_atom hidS (πS a) (σ i)
  have hcons : ∀ i, PatConsistent (s i) := by
    intro i f θ θ' hθ hs
    have h1 : E i * π (f, θ) = E i := by rw [hEπ, ite_eq_left_iff.2 (fun h => absurd hs h)]
    have h2 : E i * π (f, θ') = E i := by
      calc E i * π (f, θ') = E i * π (f, θ) * π (f, θ') := by rw [h1]
        _ = E i * (π (f, θ') * π (f, θ)) := by rw [mul_assoc, hcomm]
        _ = E i := by rw [hmono f hθ, h1]
    by_contra hn
    rw [hEπ, ite_eq_right_iff.2 (fun h => absurd h hn)] at h2
    exact hσne i h2.symm
  let p : Fin m → StonePt d := fun i => ofPattern (s i) (hcons i)
  have hp : ∀ i a, halfSpace a ∈ (p i).carrier ↔ s i a = true := fun i a =>
    halfSpace_mem_ofPattern _ _ a
  refine ⟨m, p, E, ?_, ?_, hσne, ?_, ?_, ?_, ?_⟩
  · -- `m ≤ n`
    exact Atoms.card_nonzero_atoms_le hidS
  · -- the points are distinct
    intro i j hij
    apply hσinj
    funext R
    obtain ⟨a, ha⟩ : ∃ a, πS a = R := by
      have hR : R.1 ∈ F := by
        have := R.2
        simp only [S, Set.Finite.mem_toFinset] at this
        exact this
      obtain ⟨a, ha⟩ := hR
      exact ⟨a, Subtype.ext ha⟩
    rw [← ha]
    have := hp i a
    rw [show p i = p j from hij, hp j a] at this
    change s i a = s j a
    cases h : s j a <;> simp_all
  · exact fun i => Atoms.atom_mul_self hidS (σ i)
  · exact fun i j hij => Atoms.atom_mul_atom_of_ne hidS fun h => hij (hσinj h)
  · -- `Σ E_i = I`
    calc ∑ i, E i = ∑ τ ∈ N, Atoms.atom S hcS τ := by
          rw [← Finset.sum_coe_sort N]
          exact Fintype.sum_equiv e _ _ fun i => rfl
      _ = ∑ τ, Atoms.atom S hcS τ := by
          rw [Finset.sum_filter_ne_zero]
      _ = 1 := Atoms.sum_atom
  · -- the probe formula
    let x : DTree (Fin d × ℝ) Y → Fin m → U := fun t i =>
      ⟨c (evAt (p i) t) - w₀, leaf_sub_mem ⟨t₀, rfl⟩ _⟩
    let G : DTree (Fin d × ℝ) Y → U := fun t =>
      ⟨afold c P Q v t - w₀, vsub_mem_vectorSpan ℝ ⟨t, rfl⟩ ⟨t₀, rfl⟩⟩
    have key : ∀ t, G t = ∑ i, E i (x t i) := by
      intro t
      induction t with
      | leaf y =>
        have : ∑ i, E i (x (leaf y) i) = (∑ i, E i) (⟨c y - w₀, leaf_sub_mem ⟨t₀, rfl⟩ y⟩ : U) := by
          rw [LinearMap.sum_apply]; rfl
        rw [this]
        have h1 : ∑ i, E i = 1 := by
          calc ∑ i, E i = ∑ τ ∈ N, Atoms.atom S hcS τ := by
                rw [← Finset.sum_coe_sort N]
                exact Fintype.sum_equiv e _ _ fun i => rfl
            _ = 1 := by rw [Finset.sum_filter_ne_zero]; exact Atoms.sum_atom
        rw [h1]; rfl
      | node a l r ihl ihr =>
        have hnode : G (node a l r) = π a (G l) + (G r - π a (G r)) := by
          apply Subtype.ext
          have h := hlin (node a l r)
          have hl := hlin l
          have hr := hlin r
          change afold c P Q v (node a l r) - w₀ = P a (afold c P Q v l - w₀)
            + ((afold c P Q v r - w₀) - P a (afold c P Q v r - w₀))
          have hmemr : lfold c' P Q r ∈ dirSpace c' P Q t₀ := by
            rw [← hU, ← hlin]; exact (G r).2
          have hQ : Q a (lfold c' P Q r) = lfold c' P Q r - P a (lfold c' P Q r) := by
            rw [eq_sub_iff_add_eq']; exact invariant_sum hlinv t₀ a _ hmemr
          rw [h, hl, hr, ← hQ]
          rfl
        rw [hnode, ihl, ihr, map_sum, map_sum, ← Finset.sum_sub_distrib, ← Finset.sum_add_distrib]
        refine Finset.sum_congr rfl fun i _ => ?_
        have el := congrArg (fun T : Module.End ℝ U => T (x l i)) (hπE i a)
        have er := congrArg (fun T : Module.End ℝ U => T (x r i)) (hπE i a)
        simp only [Module.End.mul_apply] at el er
        rw [el, er]
        have hx : x (node a l r) i = if s i a then x l i else x r i := by
          simp only [x, evAt_node, hp]
          split_ifs <;> rfl
        rw [hx]
        split_ifs <;> simp
    intro t
    have := congrArg Subtype.val (key t)
    simp only [G, Submodule.coe_sum] at this
    rw [← this]
    abel

end Forward

section Converse

/-- **Paper Theorem 4.8, converse.** Every probe formula is an invariant affine fold. -/
theorem probe_is_invariant_affine_fold (U : Submodule ℝ V) (w₀ : V) {m : ℕ}
    (p : Fin m → StonePt d) (E : Fin m → Module.End ℝ U)
    (hidem : ∀ i, E i * E i = E i) (horth : ∀ i j, i ≠ j → E i * E j = 0) (hsum : ∑ i, E i = 1)
    (c : Y → V) (hc : ∀ y, c y - w₀ ∈ U) :
    ∃ (P Q : Fin d × ℝ → V →ₗ[ℝ] V) (v : Fin d × ℝ → V),
      (∀ t, afold c P Q v t = w₀ + ∑ i, (E i ⟨c (evAt (p i) t) - w₀, hc _⟩ : V)) ∧
      ∀ t t', FunEquiv thresholdTest t t' → afold c P Q v t = afold c P Q v t' := by
  obtain ⟨C, hC⟩ := Submodule.exists_isCompl U
  let π : V →ₗ[ℝ] U := Submodule.projectionOnto U C hC
  let β : Fin d × ℝ → Module.End ℝ U := fun a =>
    ∑ i ∈ univ.filter (fun i => halfSpace a ∈ (p i).carrier), E i
  let P : Fin d × ℝ → V →ₗ[ℝ] V := fun a => U.subtype ∘ₗ β a ∘ₗ π
  let Q : Fin d × ℝ → V →ₗ[ℝ] V := fun a => U.subtype ∘ₗ (1 - β a) ∘ₗ π
  let v : Fin d × ℝ → V := fun a => w₀ - P a w₀ - Q a w₀
  -- `E_i E_j x = δ_ij E_i x`
  have hEE : ∀ i j (u : U), E i (E j u) = if i = j then E i u else 0 := by
    intro i j u
    split_ifs with h
    · subst h; exact congrArg (fun T : Module.End ℝ U => T u) (hidem i)
    · exact congrArg (fun T : Module.End ℝ U => T u) (horth i j h)
  have hβ : ∀ a (u : Fin m → U), β a (∑ j, E j (u j))
      = ∑ j, if halfSpace a ∈ (p j).carrier then E j (u j) else 0 := by
    intro a u
    simp only [β, map_sum, LinearMap.sum_apply, hEE]
    refine Finset.sum_congr rfl fun j _ => ?_
    rw [Finset.sum_ite_eq']
    simp [Finset.mem_filter]
  let x : DTree (Fin d × ℝ) Y → Fin m → U := fun t i => ⟨c (evAt (p i) t) - w₀, hc _⟩
  have hform : ∀ t, afold c P Q v t = w₀ + ((∑ i, E i (x t i) : U) : V) := by
    intro t
    induction t with
    | leaf y =>
      have : ∑ i, E i (x (leaf y) i) = (∑ i, E i) ⟨c y - w₀, hc y⟩ := by
        rw [LinearMap.sum_apply]; rfl
      rw [this, hsum]
      change c y = w₀ + (c y - w₀)
      abel
    | node a l r ihl ihr =>
      change P a (afold c P Q v l) + Q a (afold c P Q v r) + v a = _
      have hπl : π (afold c P Q v l - w₀) = ∑ i, E i (x l i) := by
        rw [ihl, add_sub_cancel_left]; exact Submodule.projectionOnto_apply_left hC _
      have hπr : π (afold c P Q v r - w₀) = ∑ i, E i (x r i) := by
        rw [ihr, add_sub_cancel_left]; exact Submodule.projectionOnto_apply_left hC _
      have e1 : P a (afold c P Q v l) + Q a (afold c P Q v r) + v a
          = w₀ + (P a (afold c P Q v l - w₀) + Q a (afold c P Q v r - w₀)) := by
        simp only [v, map_sub]; abel
      rw [e1]
      congr 1
      simp only [P, Q, LinearMap.comp_apply, Submodule.subtype_apply, hπl, hπr,
        LinearMap.sub_apply, Module.End.one_apply, hβ]
      rw [← Submodule.coe_add, ← Finset.sum_sub_distrib, ← Finset.sum_add_distrib]
      congr 1
      refine Finset.sum_congr rfl fun i _ => ?_
      have hx : x (node a l r) i
          = if halfSpace a ∈ (p i).carrier then x l i else x r i := by
        simp only [x, evAt_node]
        split_ifs <;> rfl
      rw [hx]
      split_ifs <;> simp
  refine ⟨P, Q, v, fun t => ?_, fun t t' h => ?_⟩
  · rw [hform t, Submodule.coe_sum]
  · rw [hform t, hform t']
    congr 4
    funext i
    simp only [x, evAt_congr (p i) h]

end Converse

end ForestInput

end
