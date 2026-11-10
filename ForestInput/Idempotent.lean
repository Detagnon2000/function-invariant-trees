/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.LinearFold
import Mathlib.LinearAlgebra.Span.Basic
import Mathlib.LinearAlgebra.FiniteDimensional.Defs
import Mathlib.LinearAlgebra.LinearIndependent.Basic
import Mathlib.LinearAlgebra.Dimension.Finite
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.Module

/-!
# Invariance forces commuting idempotents; the dimension bound (Theorem 5, docs/notes/phase1.md)

Linear node rule `α_a(l, r) = P_a l + Q_a r` (`P_a, Q_a` linear endomorphisms of `V`).
Let `U := span {fold t − fold t₀}` (the direction space of the image, centred at `fold t₀`).

* `invariant_sum`, `invariant_idem`, `invariant_comm`: if the fold is invariant under
  functional equivalence (for ANY interpretation of tests), then on `U`:
  `P_a + Q_a = id`, `P_a² = P_a`, `P_a P_b = P_b P_a`.
  Only three universally valid tree equivalences are used: idempotence, left contraction,
  and commutation of tests.
* `card_le_finrank_of_orthogonal`: finitely many non-zero, pairwise orthogonal idempotent
  endomorphisms of a finite-dimensional space number at most its dimension.
* `patE_mul_patE_of_ne`: pattern idempotents are pairwise orthogonal.
-/

namespace ForestInput

open DTree

section Equivalences

variable {A Y X : Type*} (test : A → X → Bool)

theorem funEquiv_idem (a : A) (t : DTree A Y) : FunEquiv test (node a t t) t := by
  funext x; simp [eval, evalPat]

theorem funEquiv_contract_left (a : A) (t₁ t₂ t₃ : DTree A Y) :
    FunEquiv test (node a (node a t₁ t₂) t₃) (node a t₁ t₃) := by
  funext x; by_cases h : test a x <;> simp [eval, evalPat, h]

theorem funEquiv_comm (a b : A) (t₁ t₂ t₃ t₄ : DTree A Y) :
    FunEquiv test (node a (node b t₁ t₂) (node b t₃ t₄))
      (node b (node a t₁ t₃) (node a t₂ t₄)) := by
  funext x; by_cases ha : test a x <;> by_cases hb : test b x <;> simp [eval, evalPat, ha, hb]

end Equivalences

section Invariance

variable {A Y X K V : Type*} [Ring K] [AddCommGroup V] [Module K V]
  (test : A → X → Bool) (c : Y → V) (P Q : A → V →ₗ[K] V)

/-- The linear fold. -/
abbrev lfold : DTree A Y → V := fold c (fun a l r => P a l + Q a r)

/-- Direction space of the image, centred at `lfold t₀`. -/
def dirSpace (t₀ : DTree A Y) : Submodule K V :=
  Submodule.span K (Set.range fun t => lfold c P Q t - lfold c P Q t₀)

variable {test c P Q}

theorem invariant_sum (hinv : ∀ t t', FunEquiv test t t' → lfold c P Q t = lfold c P Q t')
    (t₀ : DTree A Y) (a : A) : ∀ u ∈ dirSpace c P Q t₀, P a u + Q a u = u := by
  have h : ∀ t, P a (lfold c P Q t) + Q a (lfold c P Q t) = lfold c P Q t := fun t =>
    hinv _ _ (funEquiv_idem test a t)
  have gen : Set.EqOn (P a + Q a) (LinearMap.id : V →ₗ[K] V)
      (Set.range fun t => lfold c P Q t - lfold c P Q t₀) := by
    rintro _ ⟨t, rfl⟩
    simp only [LinearMap.add_apply, LinearMap.id_apply, map_sub]
    linear_combination (norm := module) h t - h t₀
  intro u hu
  have := LinearMap.eqOn_span gen hu
  simpa using this

theorem invariant_idem (hinv : ∀ t t', FunEquiv test t t' → lfold c P Q t = lfold c P Q t')
    (t₀ : DTree A Y) (a : A) : ∀ u ∈ dirSpace c P Q t₀, P a (P a u) = P a u := by
  have h : ∀ t, P a (P a (lfold c P Q t) + Q a (lfold c P Q t₀)) + Q a (lfold c P Q t₀)
      = P a (lfold c P Q t) + Q a (lfold c P Q t₀) := fun t =>
    hinv _ _ (funEquiv_contract_left test a t t₀ t₀)
  have gen : Set.EqOn (P a ∘ₗ P a) (P a)
      (Set.range fun t => lfold c P Q t - lfold c P Q t₀) := by
    rintro _ ⟨t, rfl⟩
    have h1 := h t
    have h0 := h t₀
    simp only [map_add] at h1 h0
    simp only [LinearMap.comp_apply, map_sub]
    have e1 : P a (P a (lfold c P Q t)) = P a (lfold c P Q t) - P a (Q a (lfold c P Q t₀)) := by
      rw [eq_sub_iff_add_eq]; exact add_right_cancel h1
    have e0 : P a (P a (lfold c P Q t₀)) = P a (lfold c P Q t₀) - P a (Q a (lfold c P Q t₀)) := by
      rw [eq_sub_iff_add_eq]; exact add_right_cancel h0
    rw [e1, e0]; abel
  intro u hu
  exact LinearMap.eqOn_span gen hu

theorem invariant_comm (hinv : ∀ t t', FunEquiv test t t' → lfold c P Q t = lfold c P Q t')
    (t₀ : DTree A Y) (a b : A) : ∀ u ∈ dirSpace c P Q t₀, P a (P b u) = P b (P a u) := by
  have h : ∀ t, lfold c P Q (node a (node b t t₀) (node b t₀ t₀))
      = lfold c P Q (node b (node a t t₀) (node a t₀ t₀)) := fun t =>
    hinv _ _ (funEquiv_comm test a b t t₀ t₀ t₀)
  have gen : Set.EqOn (P a ∘ₗ P b) (P b ∘ₗ P a)
      (Set.range fun t => lfold c P Q t - lfold c P Q t₀) := by
    rintro _ ⟨t, rfl⟩
    have h1 := h t
    have h0 := h t₀
    simp only [lfold, fold, map_add] at h1 h0
    simp only [LinearMap.comp_apply, map_sub]
    have := congrArg₂ (· - ·) h1 h0
    -- the terms not involving `t` cancel
    linear_combination (norm := module) this
  intro u hu
  exact LinearMap.eqOn_span gen hu

end Invariance

section Bound

variable {K V : Type*} [Field K] [AddCommGroup V] [Module K V] [FiniteDimensional K V]

/-- Non-zero pairwise orthogonal idempotents in `End V` number at most `dim V`. -/
theorem card_le_finrank_of_orthogonal {ι : Type*} [Fintype ι] (E : ι → V →ₗ[K] V)
    (hidem : ∀ i, E i ∘ₗ E i = E i) (horth : ∀ i j, i ≠ j → E i ∘ₗ E j = 0)
    (hne : ∀ i, E i ≠ 0) : Fintype.card ι ≤ Module.finrank K V := by
  classical
  -- pick a vector in the range of each `E i` with `E i v ≠ 0`
  have hv : ∀ i, ∃ v, E i v ≠ 0 := fun i => by
    by_contra h
    exact hne i (LinearMap.ext fun x => by_contra fun hx => h ⟨x, hx⟩)
  choose v hv using hv
  let w : ι → V := fun i => E i (v i)
  have hEw : ∀ i j, E j (w i) = if i = j then w i else 0 := by
    intro i j
    by_cases hij : i = j
    · subst hij; simp only [if_true, w]
      exact congrArg (fun f : V →ₗ[K] V => f (v i)) (hidem i)
    · simp only [hij, if_false, w]
      exact congrArg (fun f : V →ₗ[K] V => f (v i)) (horth j i (Ne.symm hij))
  have hli : LinearIndependent K w := by
    rw [Fintype.linearIndependent_iff]
    intro g hg j
    have := congrArg (E j) hg
    simp only [map_sum, map_smul, hEw, smul_ite, smul_zero, Finset.sum_ite_eq',
      Finset.mem_univ, if_true, map_zero] at this
    exact (smul_eq_zero.1 this).resolve_right (hv j)
  exact hli.fintype_card_le_finrank

end Bound

section Orthogonal

variable {A R : Type*} [Fintype A] [CommRing R]

/-- Distinct patterns give orthogonal idempotents. -/
theorem patE_mul_patE_of_ne (p : A → R) (hp : ∀ a, p a * p a = p a) (s s' : A → Bool)
    (h : s ≠ s') : patE p s * patE p s' = 0 := by
  classical
  obtain ⟨a, ha⟩ := Function.ne_iff.1 h
  unfold patE
  rw [← Finset.prod_mul_distrib, ← Finset.mul_prod_erase _ _ (Finset.mem_univ a)]
  have : (if s a = true then p a else 1 - p a) * (if s' a = true then p a else 1 - p a) = 0 := by
    cases hs : s a <;> cases hs' : s' a <;> simp_all [mul_sub, sub_mul, hp a]
  rw [this, zero_mul]

theorem patE_idem (p : A → R) (hp : ∀ a, p a * p a = p a) (s : A → Bool) :
    patE p s * patE p s = patE p s := by
  unfold patE
  rw [← Finset.prod_mul_distrib]
  refine Finset.prod_congr rfl (fun a _ => ?_)
  cases s a <;> simp [mul_sub, sub_mul, hp a]

end Orthogonal

end ForestInput
