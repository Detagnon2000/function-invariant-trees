/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.RegionConverse
import Mathlib.LinearAlgebra.Dimension.Constructions
import Mathlib.LinearAlgebra.FiniteDimensional.Lemmas
import Mathlib.Data.Matrix.Mul
import Mathlib.Data.Nat.Find

/-!
# When region-conditioned folds are probes (paper Proposition 5.6, `prop:RC4`)

*Let `Y = ℝ^k`, `𝓡 = B`, `μ : B → ℝ^{m×k}` finitely additive, `κ(y,R) = μ(R)y`, and let `V` be the
span of the RCF values `⦇c,α⦈(t) ∈ Z^B` over all trees with leaves in `ℝ^k`. Then `dim V < ∞` iff
`μ = Σ_{i=1}^n M_i δ_{p_i}` for finitely many distinct `p_i ∈ S(B)` and non-zero `M_i`; in that case
`⦇c,α⦈(t)(R) = Σ_i 1[R ∈ p_i] M_i ev_{p_i}(t)` and `n ≤ dim V ≤ nk`.*

* `rcfB μ`: the RCF of Def. 5.1 with regions `𝓡 = B`, carrier `Z^B = (B → ℝ^m)`, leaf rule
  `R ↦ μ(R) y`, node rule `R ↦ l(R ∩ H_a) + r(R ∩ H_aᶜ)`. `spanV μ` is `V`.
* `rcfB_eq_sum`: the integral formula (Theorem 5.2 on `B`).
* `prop_5_6`: the proposition. Its "in that case" part is proved for **every** atomic
  representation of `μ`.

The proof of `⇒` follows the paper's appendix proof: null/charged elements, a bound on disjoint
charged families, and a family of maximal cardinality.
-/

noncomputable section

namespace ForestInput

open DTree Matrix Module
open Classical

variable {d k m : ℕ}

/-! ### Definitions -/

/-- The RCF with regions in `B` and leaf map `κ(y,R) = μ(R) y`; carrier `B → ℝ^m`. -/
def rcfB (μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ) :
    DTree (Fin d × ℝ) (Fin k → ℝ) → threshAlg d → (Fin m → ℝ) :=
  fold (fun y R => μ R *ᵥ y)
    (fun a l r R => l ⟨R.1 ∩ halfSpace a, (threshAlg d).infClosed R.2 (halfSpace_mem a)⟩
      + r ⟨R.1 ∩ (halfSpace a)ᶜ,
          (threshAlg d).infClosed R.2 ((threshAlg d).compl_mem (halfSpace_mem a))⟩)

/-- `V`: the span of the RCF values over all trees with leaves in `ℝ^k`. -/
def spanV (μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ) : Submodule ℝ (threshAlg d → (Fin m → ℝ)) :=
  Submodule.span ℝ (Set.range (rcfB μ))

/-- `μ = Σ_{i<n} M_i δ_{p_i}` with distinct `p_i` and non-zero `M_i`. -/
def IsAtomic (μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ) (n : ℕ) (p : Fin n → StonePt d)
    (M : Fin n → Matrix (Fin m) (Fin k) ℝ) : Prop :=
  Function.Injective p ∧ (∀ i, M i ≠ 0) ∧
    ∀ b : threshAlg d, μ b = ∑ i, if b.1 ∈ (p i).carrier then M i else 0

section Basic

variable {Z : Type*} [AddCommGroup Z]

/-- A function on `B`, read on all sets (`0` off `B`). -/
def onSets (μ : threshAlg d → Z) (s : Set (Fin d → ℝ)) : Z :=
  if h : s ∈ threshAlg d then μ ⟨s, h⟩ else 0

theorem onSets_coe (μ : threshAlg d → Z) (b : threshAlg d) : onSets μ b.1 = μ b := by
  simp [onSets, b.2]

variable {μ : threshAlg d → Z}

theorem onSets_union (hμ : FinAddB μ) {b c : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d)
    (hc : c ∈ threshAlg d) (h : Disjoint b c) : onSets μ (b ∪ c) = onSets μ b + onSets μ c := by
  have hbc : b ∪ c ∈ threshAlg d := (threshAlg d).supClosed hb hc
  have := hμ ⟨b, hb⟩ ⟨c, hc⟩ h
  rw [onSets, onSets, onSets, dite_eq_left hbc, dite_eq_left hb, dite_eq_left hc]
  exact this

theorem onSets_empty (hμ : FinAddB μ) : onSets μ (∅ : Set (Fin d → ℝ)) = 0 := by
  have h0 : (∅ : Set (Fin d → ℝ)) ∈ threshAlg d := (threshAlg d).bot_mem
  rw [onSets, dite_eq_left h0]
  exact hμ.empty

/-- Finite additivity over a finite pairwise disjoint family. -/
theorem onSets_biUnion (hμ : FinAddB μ) {ι : Type*} (s : Finset ι) (a : ι → Set (Fin d → ℝ))
    (ha : ∀ i, a i ∈ threshAlg d) (hd : ∀ i j, i ≠ j → Disjoint (a i) (a j)) :
    (⋃ i ∈ s, a i) ∈ threshAlg d ∧ onSets μ (⋃ i ∈ s, a i) = ∑ i ∈ s, onSets μ (a i) := by
  induction s using Finset.induction_on with
  | empty => simpa using ⟨(threshAlg d).bot_mem, onSets_empty hμ⟩
  | insert j s hj ih =>
    rw [Finset.set_biUnion_insert, Finset.sum_insert hj]
    refine ⟨(threshAlg d).supClosed (ha j) ih.1, ?_⟩
    rw [onSets_union hμ (ha j) ih.1, ih.2]
    rw [Set.disjoint_iUnion₂_right]
    exact fun i hi => hd j i (fun h => hj (h ▸ hi))

end Basic

/-! ### The integral formula on `B` (Theorem 5.2 for `𝓡 = B`) -/

section Integral

variable {μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ}

@[simp] theorem rcfB_leaf (y : Fin k → ℝ) (R : threshAlg d) : rcfB μ (leaf y) R = μ R *ᵥ y := rfl

theorem tev_preimage_mem (t : DTree (Fin d × ℝ) (Fin k → ℝ)) (y : Fin k → ℝ) :
    tev t ⁻¹' {y} ∈ threshAlg d := (tev_mem_stepFns t).2 y

theorem rcfB_eq_sum (hμ : FinAddB μ) (t : DTree (Fin d × ℝ) (Fin k → ℝ)) :
    ∀ S : Finset (Fin k → ℝ), leafVals t ⊆ S → ∀ R : threshAlg d,
      rcfB μ t R = ∑ y ∈ S, onSets μ (R.1 ∩ tev t ⁻¹' {y}) *ᵥ y := by
  induction t with
  | leaf y₀ =>
    intro S hS R
    have hy₀ : y₀ ∈ S := hS (by simp [leafVals])
    rw [Finset.sum_eq_single y₀]
    · have : R.1 ∩ tev (leaf y₀ : DTree (Fin d × ℝ) (Fin k → ℝ)) ⁻¹' {y₀} = R.1 := by
        ext x; simp [eval, evalPat]
      rw [this, onSets_coe]; rfl
    · intro y _ hy
      have : R.1 ∩ tev (leaf y₀ : DTree (Fin d × ℝ) (Fin k → ℝ)) ⁻¹' {y} = ∅ := by
        ext x; simp [eval, evalPat, Ne.symm hy]
      rw [this, onSets_empty hμ, zero_mulVec]
    · exact fun h => absurd hy₀ h
  | node a l r ihl ihr =>
    intro S hS R
    have hSl : leafVals l ⊆ S := fun y hy => hS (by simp [leafVals, hy])
    have hSr : leafVals r ⊆ S := fun y hy => hS (by simp [leafVals, hy])
    change rcfB μ l _ + rcfB μ r _ = _
    rw [ihl S hSl, ihr S hSr, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun y _ => ?_
    have hH := halfSpace_mem (d := d) a
    have h1 : R.1 ∩ halfSpace a ∩ tev l ⁻¹' {y} ∈ threshAlg d :=
      (threshAlg d).infClosed ((threshAlg d).infClosed R.2 hH) (tev_preimage_mem l y)
    have h2 : R.1 ∩ (halfSpace a)ᶜ ∩ tev r ⁻¹' {y} ∈ threshAlg d :=
      (threshAlg d).infClosed ((threshAlg d).infClosed R.2 ((threshAlg d).compl_mem hH))
        (tev_preimage_mem r y)
    rw [← add_mulVec, ← onSets_union hμ h1 h2]
    · congr 2
      rw [tev_preimage_node]
      ext x
      simp only [Set.mem_inter_iff, Set.mem_union, Set.mem_compl_iff]
      tauto
    · rw [Set.disjoint_left]
      rintro x ⟨⟨_, hx⟩, _⟩ ⟨⟨_, hx'⟩, _⟩
      exact hx' hx

/-- A tree computing `v · 1_b`, and its RCF values. -/
theorem exists_tree_indicator (hμ : FinAddB μ) {b : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d)
    {v : Fin k → ℝ} (hv : v ≠ 0) :
    ∃ t : DTree (Fin d × ℝ) (Fin k → ℝ), tev t = (fun x => if x ∈ b then v else 0) ∧
      ∀ R : threshAlg d, rcfB μ t R = onSets μ (R.1 ∩ b) *ᵥ v := by
  have hstep : (fun x => if x ∈ b then v else 0) ∈ stepFns d (Fin k → ℝ) := by
    have := stepFns_map (fun β : Bool => if β then v else 0) (indicator_mem_stepFns hb)
    simpa using this
  rw [← range_tev] at hstep
  obtain ⟨t, ht⟩ := hstep
  refine ⟨t, ht, fun R => ?_⟩
  rw [rcfB_eq_sum hμ t (leafVals t ∪ {v}) Finset.subset_union_left R,
    Finset.sum_eq_single v]
  · congr 2
    ext x
    by_cases hx : x ∈ b <;> simp [ht, hx, Ne.symm hv]
  · intro y _ hyv
    by_cases hy0 : y = 0
    · rw [hy0, mulVec_zero]
    · have : R.1 ∩ tev t ⁻¹' {y} = ∅ := by
        ext x
        simp only [Set.mem_inter_iff, Set.mem_preimage, ht, Set.mem_singleton_iff,
          Set.mem_empty_iff_false, iff_false, not_and]
        intro _
        split_ifs
        · exact Ne.symm hyv
        · exact Ne.symm hy0
      rw [this, onSets_empty hμ, zero_mulVec]
  · intro h; exact absurd (Finset.mem_union_right _ (Finset.mem_singleton_self v)) h

end Integral

/-! ### Atomic measures give probes -/

section Atomic

variable {μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ} {n : ℕ} {p : Fin n → StonePt d}
  {M : Fin n → Matrix (Fin m) (Fin k) ℝ}

/-- **The probe formula.** -/
theorem rcfB_atomic (hrep : ∀ b : threshAlg d, μ b = ∑ i, if b.1 ∈ (p i).carrier then M i else 0)
    (t : DTree (Fin d × ℝ) (Fin k → ℝ)) (R : threshAlg d) :
    rcfB μ t R = ∑ i, if R.1 ∈ (p i).carrier then M i *ᵥ evAt (p i) t else 0 := by
  induction t generalizing R with
  | leaf y =>
    rw [rcfB_leaf, hrep, sum_mulVec]
    refine Finset.sum_congr rfl fun i _ => ?_
    split_ifs
    · rfl
    · exact zero_mulVec y
  | node a l r ihl ihr =>
    change rcfB μ l _ + rcfB μ r _ = _
    rw [ihl, ihr, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun i _ => ?_
    have hH := halfSpace_mem (d := d) a
    simp only
    rw [(p i).inter_mem_iff R.2 hH, (p i).inter_mem_iff R.2 ((threshAlg d).compl_mem hH),
      (p i).compl_mem_iff hH, evAt_node]
    by_cases hR : R.1 ∈ (p i).carrier <;> by_cases hHp : halfSpace a ∈ (p i).carrier <;>
      simp [hR, hHp]

/-- The generators of a space containing `V`. -/
def probeGen (p : Fin n → StonePt d) (M : Fin n → Matrix (Fin m) (Fin k) ℝ) :
    Fin n × Fin k → threshAlg d → (Fin m → ℝ) :=
  fun ij R => if R.1 ∈ (p ij.1).carrier then M ij.1 *ᵥ Pi.single ij.2 1 else 0

theorem spanV_le (hrep : ∀ b : threshAlg d, μ b = ∑ i, if b.1 ∈ (p i).carrier then M i else 0) :
    spanV μ ≤ Submodule.span ℝ (Set.range (probeGen p M)) := by
  refine Submodule.span_le.2 ?_
  rintro _ ⟨t, rfl⟩
  have e : rcfB μ t = ∑ ij : Fin n × Fin k, evAt (p ij.1) t ij.2 • probeGen p M ij := by
    funext R
    rw [rcfB_atomic hrep, Finset.sum_apply, Fintype.sum_prod_type]
    refine Finset.sum_congr rfl fun i _ => ?_
    simp only [Pi.smul_apply, probeGen]
    split_ifs
    · conv_lhs => rw [← Finset.univ_sum_single (evAt (p i) t)]
      rw [mulVec_sum]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [← mulVec_smul, ← Pi.single_smul', smul_eq_mul, mul_one]
    · simp
  rw [SetLike.mem_coe, e]
  exact Submodule.sum_mem _ fun ij _ => Submodule.smul_mem _ _ (Submodule.subset_span ⟨ij, rfl⟩)

theorem finiteDimensional_spanV
    (hrep : ∀ b : threshAlg d, μ b = ∑ i, if b.1 ∈ (p i).carrier then M i else 0) :
    FiniteDimensional ℝ (spanV μ) := by
  have : FiniteDimensional ℝ (Submodule.span ℝ (Set.range (probeGen p M))) :=
    FiniteDimensional.span_of_finite ℝ (Set.finite_range _)
  exact Submodule.finiteDimensional_of_le (spanV_le hrep)

theorem finrank_spanV_le
    (hrep : ∀ b : threshAlg d, μ b = ∑ i, if b.1 ∈ (p i).carrier then M i else 0) :
    finrank ℝ (spanV μ) ≤ n * k := by
  have : FiniteDimensional ℝ (Submodule.span ℝ (Set.range (probeGen p M))) :=
    FiniteDimensional.span_of_finite ℝ (Set.finite_range _)
  calc finrank ℝ (spanV μ) ≤ finrank ℝ (Submodule.span ℝ (Set.range (probeGen p M))) :=
        Submodule.finrank_mono (spanV_le hrep)
    _ ≤ Fintype.card (Fin n × Fin k) := finrank_range_le_card _
    _ = n * k := by simp

/-- **Separation** (paper Lemma A.4): distinct points have pairwise disjoint neighbourhoods. -/
theorem exists_disjoint_mem (hp : Function.Injective p) :
    ∃ b : Fin n → Set (Fin d → ℝ), (∀ i, b i ∈ (p i).carrier) ∧
      ∀ i j, i ≠ j → Disjoint (b i) (b j) := by
  have hsep : ∀ i j, i ≠ j → ∃ c, c ∈ (p i).carrier ∧ cᶜ ∈ (p j).carrier := by
    intro i j hij
    by_contra hno
    push Not at hno
    apply hij; apply hp
    ext c
    constructor
    · intro hc
      have hcB := (p i).subset c hc
      exact ((p j).mem_or_compl_mem c hcB).resolve_right (hno c hc)
    · intro hc
      have hcB := (p j).subset c hc
      by_contra hci
      have hcc : cᶜ ∈ (p i).carrier := ((p i).compl_mem_iff hcB).2 hci
      have := hno cᶜ hcc
      rw [compl_compl] at this
      exact this hc
  choose sep hsep₁ hsep₂ using hsep
  let c : Fin n → Fin n → Set (Fin d → ℝ) := fun i j =>
    if h : i < j then sep i j h.ne else if h' : j < i then (sep j i h'.ne)ᶜ else Set.univ
  have hc : ∀ i j, c i j ∈ (p i).carrier := by
    intro i j
    simp only [c]
    split_ifs with h h'
    · exact hsep₁ _ _ _
    · exact hsep₂ _ _ _
    · exact (p i).univ_mem
  have hinter : ∀ (i : Fin n) (s : Finset (Fin n)), (⋂ j ∈ s, c i j) ∈ (p i).carrier := by
    intro i s
    induction s using Finset.induction_on with
    | empty => simpa using (p i).univ_mem
    | insert j s _ ih =>
      rw [Finset.set_biInter_insert]
      exact (p i).inter_mem _ _ (hc i j) ih
  refine ⟨fun i => ⋂ j ∈ Finset.univ, c i j, fun i => hinter i _, fun i j hij => ?_⟩
  have hi : (⋂ l ∈ Finset.univ, c i l) ⊆ c i j :=
    Set.biInter_subset_of_mem (Finset.mem_coe.2 (Finset.mem_univ j))
  have hj : (⋂ l ∈ Finset.univ, c j l) ⊆ c j i :=
    Set.biInter_subset_of_mem (Finset.mem_coe.2 (Finset.mem_univ i))
  refine Set.disjoint_of_subset hi hj ?_
  rcases lt_or_gt_of_ne hij with h | h
  · simp only [c, dite_eq_left h, dite_eq_right (not_lt.2 h.le)]
    exact disjoint_compl_right
  · simp only [c, dite_eq_left h, dite_eq_right (not_lt.2 h.le)]
    exact disjoint_compl_left

/-- The value at a point is attained at some real point. -/
theorem exists_tev_eq_evAt (q : StonePt d) (t : DTree (Fin d × ℝ) (Fin k → ℝ)) :
    ∃ x, tev t x = evAt q t := by
  have h := (fibre_mem_iff q t (evAt q t)).2 rfl
  by_contra hno
  push Not at hno
  apply q.empty_not_mem
  convert h using 1
  ext x; simp [hno x]

theorem le_finrank_spanV (hμ : FinAddB μ) (hat : IsAtomic μ n p M) :
    n ≤ finrank ℝ (spanV μ) := by
  obtain ⟨hp, hM, hrep⟩ := hat
  have hfd := finiteDimensional_spanV hrep
  obtain ⟨b, hbp, hbd⟩ := exists_disjoint_mem hp
  have hbB : ∀ i, b i ∈ threshAlg d := fun i => (p i).subset _ (hbp i)
  -- `b_l ∈ p_j ↔ l = j`
  have hmem : ∀ l j, b l ∈ (p j).carrier ↔ l = j := by
    intro l j
    constructor
    · intro h
      by_contra hlj
      have := (p j).inter_mem _ _ h (hbp j)
      rw [Set.disjoint_iff_inter_eq_empty.1 (hbd l j hlj)] at this
      exact (p j).empty_not_mem this
    · rintro rfl; exact hbp l
  -- vectors with `M_i v_i ≠ 0`
  have hv : ∀ i, ∃ v : Fin k → ℝ, M i *ᵥ v ≠ 0 := by
    intro i
    by_contra h
    push Not at h
    apply hM i
    ext a j
    have := congrFun (h (Pi.single j 1)) a
    simpa [mulVec_single_one] using this
  choose v hv using hv
  have hv0 : ∀ i, v i ≠ 0 := fun i h => hv i (by rw [h, mulVec_zero])
  choose t ht _ using fun i => exists_tree_indicator hμ (hbB i) (hv0 i)
  -- values at points
  have hev : ∀ i j, evAt (p j) (t i) = if b i ∈ (p j).carrier then v i else 0 := by
    intro i j
    split_ifs with h
    · apply (fibre_mem_iff (p j) (t i) (v i)).1
      convert h using 1
      ext x; by_cases hx : x ∈ b i <;> simp [ht, hx, Ne.symm (hv0 i)]
    · obtain ⟨x, hx⟩ := exists_tev_eq_evAt (p j) (t i)
      rw [← hx, ht]
      by_cases hxb : x ∈ b i
      · exfalso
        have hfib : tev (t i) ⁻¹' {v i} = b i := by
          ext x'; by_cases hx' : x' ∈ b i <;> simp [ht, hx', Ne.symm (hv0 i)]
        have := (fibre_mem_iff (p j) (t i) (v i)).2 (by rw [← hx, ht]; simp [hxb])
        rw [hfib] at this
        exact h this
      · simp [hxb]
  let f : Fin n → threshAlg d → (Fin m → ℝ) := fun i => rcfB μ (t i)
  have hf : ∀ i l, f i ⟨b l, hbB l⟩ = if i = l then M i *ᵥ v i else 0 := by
    intro i l
    simp only [f, rcfB_atomic hrep, hev, hmem]
    rw [Finset.sum_eq_single l]
    · by_cases hil : i = l
      · subst hil; simp
      · simp [hil]
    · intro j _ hjl; simp [Ne.symm hjl]
    · simp
  have hli : LinearIndependent ℝ f := by
    rw [Fintype.linearIndependent_iff]
    intro g hg i
    have := congrFun hg ⟨b i, hbB i⟩
    simp only [Finset.sum_apply, Pi.smul_apply, hf, smul_ite, smul_zero,
      Finset.sum_ite_eq', Finset.mem_univ, ite_true, Pi.zero_apply] at this
    exact (smul_eq_zero.1 this).resolve_right (hv i)
  have hle : Submodule.span ℝ (Set.range f) ≤ spanV μ :=
    Submodule.span_mono (Set.range_subset_iff.2 fun i => ⟨t i, rfl⟩)
  calc n = finrank ℝ (Submodule.span ℝ (Set.range f)) := by
        rw [finrank_span_eq_card hli, Fintype.card_fin]
    _ ≤ finrank ℝ (spanV μ) := Submodule.finrank_mono hle

end Atomic

/-! ### Finite dimension forces an atomic measure -/

section Converse

variable {μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ}

/-- `b` is null: `μ` vanishes on every element of `B` below `b`. -/
def Null (μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ) (b : Set (Fin d → ℝ)) : Prop :=
  ∀ b'' ∈ threshAlg d, b'' ⊆ b → onSets μ b'' = 0

theorem Null.mono {b c : Set (Fin d → ℝ)} (h : Null μ c) (hbc : b ⊆ c) : Null μ b :=
  fun b'' hb'' hsub => h b'' hb'' (hsub.trans hbc)

theorem null_empty (hμ : FinAddB μ) : Null μ (∅ : Set (Fin d → ℝ)) := by
  intro b'' _ hsub
  rw [Set.subset_empty_iff.1 hsub, onSets_empty hμ]

theorem Null.union (hμ : FinAddB μ) {b c : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d)
    (hnb : Null μ b) (hnc : Null μ c) : Null μ (b ∪ c) := by
  intro b'' hb'' hsub
  have h1 : b'' ∩ b ∈ threshAlg d := (threshAlg d).infClosed hb'' hb
  have h2 : b'' ∩ bᶜ ∈ threshAlg d := (threshAlg d).infClosed hb'' ((threshAlg d).compl_mem hb)
  have e : b'' = (b'' ∩ b) ∪ (b'' ∩ bᶜ) := by rw [Set.inter_union_compl]
  rw [e, onSets_union hμ h1 h2 (Set.disjoint_of_subset Set.inter_subset_right
      Set.inter_subset_right disjoint_compl_right),
    hnb _ h1 Set.inter_subset_right, hnc _ h2 (fun x hx => ?_), add_zero]
  rcases hsub hx.1 with h | h
  · exact absurd h hx.2
  · exact h

/-- A pairwise disjoint family of charged elements of `B` of size `r`. -/
def ChargedFamily (μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ) (r : ℕ) : Prop :=
  ∃ b : Fin r → Set (Fin d → ℝ), (∀ i, b i ∈ threshAlg d) ∧
    (∀ i j, i ≠ j → Disjoint (b i) (b j)) ∧ ∀ i, ¬ Null μ (b i)

/-- **Step (A).** Disjoint charged families have at most `dim V` members. -/
theorem chargedFamily_le (hμ : FinAddB μ) [FiniteDimensional ℝ (spanV μ)] {r : ℕ}
    (h : ChargedFamily μ r) : r ≤ finrank ℝ (spanV μ) := by
  obtain ⟨b, hbB, hbd, hch⟩ := h
  have hpick : ∀ i, ∃ b'' ∈ threshAlg d, b'' ⊆ b i ∧ onSets μ b'' ≠ 0 := by
    intro i
    have := hch i
    simp only [Null, not_forall] at this
    obtain ⟨b'', hb'', hsub, hne⟩ := this
    exact ⟨b'', hb'', hsub, hne⟩
  choose b'' hb''B hb''sub hb''ne using hpick
  have hv : ∀ i, ∃ v : Fin k → ℝ, onSets μ (b'' i) *ᵥ v ≠ 0 := by
    intro i
    by_contra h
    push Not at h
    apply hb''ne i
    ext a j
    have := congrFun (h (Pi.single j 1)) a
    simpa [mulVec_single_one] using this
  choose v hv using hv
  have hv0 : ∀ i, v i ≠ 0 := fun i h => hv i (by rw [h, mulVec_zero])
  choose t _ htR using fun i => exists_tree_indicator hμ (hb''B i) (hv0 i)
  let f : Fin r → threshAlg d → (Fin m → ℝ) := fun i => rcfB μ (t i)
  have hf : ∀ i l, f i ⟨b'' l, hb''B l⟩ = if i = l then onSets μ (b'' i) *ᵥ v i else 0 := by
    intro i l
    simp only [f, htR]
    split_ifs with hil
    · subst hil; rw [Set.inter_self]
    · have : b'' l ∩ b'' i = ∅ :=
        Set.disjoint_iff_inter_eq_empty.1
          (Set.disjoint_of_subset (hb''sub l) (hb''sub i) (hbd l i (Ne.symm hil)))
      rw [this, onSets_empty hμ, zero_mulVec]
  have hli : LinearIndependent ℝ f := by
    rw [Fintype.linearIndependent_iff]
    intro g hg i
    have := congrFun hg ⟨b'' i, hb''B i⟩
    simp only [Finset.sum_apply, Pi.smul_apply, hf, smul_ite, smul_zero,
      Finset.sum_ite_eq', Finset.mem_univ, ite_true, Pi.zero_apply] at this
    exact (smul_eq_zero.1 this).resolve_right (hv i)
  have hle : Submodule.span ℝ (Set.range f) ≤ spanV μ :=
    Submodule.span_mono (Set.range_subset_iff.2 fun i => ⟨t i, rfl⟩)
  calc r = finrank ℝ (Submodule.span ℝ (Set.range f)) := by
        rw [finrank_span_eq_card hli, Fintype.card_fin]
    _ ≤ finrank ℝ (spanV μ) := Submodule.finrank_mono hle

/-- Appending a disjoint charged element to a charged family. -/
theorem ChargedFamily.snoc {r : ℕ} (b : Fin r → Set (Fin d → ℝ)) (hbB : ∀ i, b i ∈ threshAlg d)
    (hbd : ∀ i j, i ≠ j → Disjoint (b i) (b j)) (hch : ∀ i, ¬ Null μ (b i))
    {e : Set (Fin d → ℝ)} (he : e ∈ threshAlg d) (hed : ∀ i, Disjoint (b i) e)
    (hech : ¬ Null μ e) : ChargedFamily μ (r + 1) := by
  refine ⟨Fin.snoc (α := fun _ => Set (Fin d → ℝ)) b e, fun i => ?_, fun i j hij => ?_,
    fun i => ?_⟩
  · induction i using Fin.lastCases with
    | last => simpa using he
    | cast i => simpa using hbB i
  · induction i using Fin.lastCases with
    | last =>
      induction j using Fin.lastCases with
      | last => exact absurd rfl hij
      | cast j => simpa using (hed j).symm
    | cast i =>
      induction j using Fin.lastCases with
      | last => simpa using hed i
      | cast j =>
        simp only [Fin.snoc_castSucc]
        exact hbd i j fun h => hij (h ▸ rfl)
  · induction i using Fin.lastCases with
    | last => simpa using hech
    | cast i => simpa using hch i

/-- **Paper Proposition 5.6, `⇒`.** If `dim V < ∞`, `μ` is atomic. -/
theorem isAtomic_of_finiteDimensional (hμ : FinAddB μ) [FiniteDimensional ℝ (spanV μ)] :
    ∃ (n : ℕ) (p : Fin n → StonePt d) (M : Fin n → Matrix (Fin m) (Fin k) ℝ),
      IsAtomic μ n p M := by
  set D := finrank ℝ (spanV μ)
  have h0 : ChargedFamily μ 0 :=
    ⟨Fin.elim0, fun i => i.elim0, fun i => i.elim0, fun i => i.elim0⟩
  set n := Nat.findGreatest (ChargedFamily μ) D
  have hn : ChargedFamily μ n := Nat.findGreatest_spec (Nat.zero_le D) h0
  have hmax : ¬ ChargedFamily μ (n + 1) := by
    intro h
    have h1 : n + 1 ≤ D := chargedFamily_le hμ h
    have : n + 1 ≤ n := Nat.le_findGreatest h1 h
    omega
  obtain ⟨b, hbB, hbd, hch⟩ := hn
  -- (B1) the rest is null
  have hU := onSets_biUnion (μ := μ) hμ Finset.univ b hbB hbd
  set U := ⋃ i ∈ (Finset.univ : Finset (Fin n)), b i
  have hb0B : Uᶜ ∈ threshAlg d := (threshAlg d).compl_mem hU.1
  have hb0 : Null μ Uᶜ := by
    by_contra h
    exact hmax (ChargedFamily.snoc b hbB hbd hch hb0B (fun i =>
      Set.disjoint_of_subset_left (Set.subset_biUnion_of_mem (Finset.mem_coe.2
        (Finset.mem_univ i))) disjoint_compl_right) h)
  -- (B2) each `b_i` is indivisible
  have hnot2 : ∀ i, ∀ c ∈ threshAlg d, ¬ (¬ Null μ (b i ∩ c) ∧ ¬ Null μ (b i ∩ cᶜ)) := by
    rintro i c hc ⟨h1, h2⟩
    apply hmax
    refine ChargedFamily.snoc (Function.update b i (b i ∩ c)) (fun j => ?_) (fun j l hjl => ?_)
      (fun j => ?_) ((threshAlg d).infClosed (hbB i) ((threshAlg d).compl_mem hc))
      (fun j => ?_) h2
    · by_cases hj : j = i
      · subst hj; simpa using (threshAlg d).infClosed (hbB j) hc
      · simpa [hj] using hbB j
    · by_cases hj : j = i
      · subst hj
        have hl : l ≠ j := Ne.symm hjl
        simp only [Function.update_self, Function.update_of_ne hl]
        exact Set.disjoint_of_subset_left Set.inter_subset_left (hbd j l hjl)
      · by_cases hl : l = i
        · subst hl
          simp only [Function.update_self, Function.update_of_ne hj]
          exact Set.disjoint_of_subset_right Set.inter_subset_left (hbd j l hjl)
        · simp only [Function.update_of_ne hj, Function.update_of_ne hl]
          exact hbd j l hjl
    · by_cases hj : j = i
      · subst hj; simpa using h1
      · simpa [hj] using hch j
    · by_cases hj : j = i
      · subst hj
        simp only [Function.update_self]
        exact Set.disjoint_of_subset Set.inter_subset_right Set.inter_subset_right
          disjoint_compl_right
      · simp only [Function.update_of_ne hj]
        exact Set.disjoint_of_subset_right Set.inter_subset_left (hbd j i hj)
  have hone : ∀ i, ∀ c ∈ threshAlg d, ¬ Null μ (b i ∩ c) ∨ ¬ Null μ (b i ∩ cᶜ) := by
    intro i c hc
    by_contra h
    push Not at h
    apply hch i
    have hbc : b i ∩ c ∈ threshAlg d := (threshAlg d).infClosed (hbB i) hc
    have := Null.union hμ hbc h.1 h.2
    rwa [← Set.inter_union_distrib_left, Set.union_compl_self, Set.inter_univ] at this
  -- (B3) the ultrafilters
  let p : Fin n → StonePt d := fun i =>
    { carrier := {c | c ∈ threshAlg d ∧ ¬ Null μ (b i ∩ c)}
      subset := fun c hc => hc.1
      univ_mem := ⟨(threshAlg d).top_mem, by simpa using hch i⟩
      empty_not_mem := fun h => h.2 (by simpa using null_empty hμ)
      inter_mem := by
        rintro c e ⟨hc, hcn⟩ ⟨he, hen⟩
        refine ⟨(threshAlg d).infClosed hc he, fun hnull => ?_⟩
        have hce' : ¬ Null μ (b i ∩ c ∩ eᶜ) := by
          intro h'
          apply hcn
          have hbce : b i ∩ c ∩ e ∈ threshAlg d :=
            (threshAlg d).infClosed ((threshAlg d).infClosed (hbB i) hc) he
          have := Null.union hμ hbce (by rwa [Set.inter_assoc]) h'
          rwa [← Set.inter_union_distrib_left, Set.union_compl_self, Set.inter_univ] at this
        have hecomp : ¬ Null μ (b i ∩ eᶜ) := fun h' =>
          hce' (h'.mono fun x hx => ⟨hx.1.1, hx.2⟩)
        exact hnot2 i e he ⟨hen, hecomp⟩
      mono := by
        rintro c e ⟨_, hcn⟩ he hce
        exact ⟨he, fun h' => hcn (h'.mono fun x hx => ⟨hx.1, hce hx.2⟩)⟩
      mem_or_compl_mem := by
        intro c hc
        rcases hone i c hc with h | h
        · exact Or.inl ⟨hc, h⟩
        · exact Or.inr ⟨(threshAlg d).compl_mem hc, h⟩ }
  have hpmem : ∀ i c, c ∈ (p i).carrier ↔ c ∈ threshAlg d ∧ ¬ Null μ (b i ∩ c) :=
    fun _ _ => Iff.rfl
  have hbi : ∀ i j, b i ∈ (p j).carrier ↔ i = j := by
    intro i j
    rw [hpmem]
    constructor
    · rintro ⟨_, h⟩
      by_contra hij
      apply h
      rw [Set.inter_comm, Set.disjoint_iff_inter_eq_empty.1 (hbd i j hij)]
      exact null_empty hμ
    · rintro rfl
      exact ⟨hbB i, by simpa using hch i⟩
  have hpinj : Function.Injective p := by
    intro i j hij
    have := (hbi i i).2 rfl
    rw [hij] at this
    exact (hbi i j).1 this
  -- (B4) the atomic representation
  have hrepS : ∀ c ∈ threshAlg d, onSets μ c
      = ∑ i, if c ∈ (p i).carrier then onSets μ (b i) else 0 := by
    intro c hc
    have hcb : ∀ i, c ∩ b i ∈ threshAlg d := fun i => (threshAlg d).infClosed hc (hbB i)
    have hcbd : ∀ i j, i ≠ j → Disjoint (c ∩ b i) (c ∩ b j) := fun i j hij =>
      Set.disjoint_of_subset Set.inter_subset_right Set.inter_subset_right (hbd i j hij)
    have hsum := onSets_biUnion hμ Finset.univ (fun i => c ∩ b i) hcb hcbd
    have hcU : c = (⋃ i ∈ (Finset.univ : Finset (Fin n)), c ∩ b i) ∪ (c ∩ Uᶜ) := by
      ext x
      simp only [Set.mem_union, Set.mem_iUnion, Set.mem_inter_iff, Set.mem_compl_iff, U,
        Finset.mem_univ, exists_true_left]
      constructor
      · intro hx
        by_cases hxU : ∃ i, x ∈ b i
        · obtain ⟨i, hi⟩ := hxU; exact Or.inl ⟨i, hx, hi⟩
        · push Not at hxU
          exact Or.inr ⟨hx, fun ⟨i, hi⟩ => hxU i hi⟩
      · rintro (⟨i, hx, _⟩ | ⟨hx, _⟩) <;> exact hx
    have hc0 : onSets μ (c ∩ Uᶜ) = 0 := hb0 _ ((threshAlg d).infClosed hc hb0B)
      Set.inter_subset_right
    have hdisj : Disjoint (⋃ i ∈ (Finset.univ : Finset (Fin n)), c ∩ b i) (c ∩ Uᶜ) := by
      rw [Set.disjoint_iUnion₂_left]
      intro i _
      refine Set.disjoint_of_subset Set.inter_subset_right Set.inter_subset_right ?_
      exact Set.disjoint_compl_right_iff_subset.2
        (Set.subset_biUnion_of_mem (Finset.mem_coe.2 (Finset.mem_univ i)))
    conv_lhs => rw [hcU]
    have hcU0 : c ∩ Uᶜ ∈ threshAlg d := (threshAlg d).infClosed hc hb0B
    rw [onSets_union hμ hsum.1 hcU0 hdisj, hc0, add_zero, hsum.2]
    refine Finset.sum_congr rfl fun i _ => ?_
    split_ifs with hmem
    · have hci : ¬ Null μ (b i ∩ c) := ((hpmem i c).1 hmem).2
      have hnull : Null μ (b i ∩ cᶜ) := by
        by_contra h; exact hnot2 i c hc ⟨hci, h⟩
      have hbic : b i = (c ∩ b i) ∪ (b i ∩ cᶜ) := by
        ext x; simp only [Set.mem_union, Set.mem_inter_iff, Set.mem_compl_iff]; tauto
      have hbicB : b i ∩ cᶜ ∈ threshAlg d :=
        (threshAlg d).infClosed (hbB i) ((threshAlg d).compl_mem hc)
      conv_rhs => rw [hbic]
      rw [onSets_union hμ (hcb i) hbicB
        (Set.disjoint_of_subset Set.inter_subset_left Set.inter_subset_right
          disjoint_compl_right),
        hnull _ hbicB le_rfl, add_zero]
    · have hci : Null μ (b i ∩ c) := by
        by_contra h; exact hmem ((hpmem i c).2 ⟨hc, h⟩)
      exact hci _ (hcb i) (fun x hx => ⟨hx.2, hx.1⟩)
  refine ⟨n, p, fun i => onSets μ (b i), hpinj, fun i => ?_, fun c => ?_⟩
  · -- (B5) non-zero weights
    intro h0i
    apply hch i
    intro b'' hb'' hsub
    have hrep := hrepS b'' hb''
    by_cases hch'' : Null μ b''
    · exact hch'' b'' hb'' le_rfl
    · rw [hrep, Finset.sum_eq_single i]
      · simp [h0i]
      · intro j _ hji
        have : b'' ∉ (p j).carrier := by
          rw [hpmem]
          rintro ⟨_, h⟩
          apply h
          have hbij : b j ∩ b'' ⊆ ∅ := fun x hx =>
            Set.disjoint_left.1 (hbd j i hji) hx.1 (hsub hx.2)
          exact (null_empty hμ).mono hbij
        simp [this]
      · simp
  · rw [← onSets_coe μ c, hrepS c.1 c.2]
    exact Finset.sum_congr rfl fun i _ => by split_ifs <;> rfl

/-- **Paper Proposition 5.6.** -/
theorem prop_5_6 (μ : threshAlg d → Matrix (Fin m) (Fin k) ℝ) (hμ : FinAddB μ) :
    (FiniteDimensional ℝ (spanV μ) ↔
      ∃ (n : ℕ) (p : Fin n → StonePt d) (M : Fin n → Matrix (Fin m) (Fin k) ℝ),
        IsAtomic μ n p M) ∧
    ∀ (n : ℕ) (p : Fin n → StonePt d) (M : Fin n → Matrix (Fin m) (Fin k) ℝ),
      IsAtomic μ n p M →
        (∀ t R, rcfB μ t R = ∑ i, if R.1 ∈ (p i).carrier then M i *ᵥ evAt (p i) t else 0) ∧
        n ≤ finrank ℝ (spanV μ) ∧ finrank ℝ (spanV μ) ≤ n * k := by
  refine ⟨⟨fun h => isAtomic_of_finiteDimensional hμ, ?_⟩, ?_⟩
  · rintro ⟨n, p, M, _, _, hrep⟩
    exact finiteDimensional_spanV hrep
  · intro n p M hat
    exact ⟨rcfB_atomic hat.2.2, le_finrank_spanV hμ hat, finrank_spanV_le hat.2.2⟩

end Converse

end ForestInput

end
