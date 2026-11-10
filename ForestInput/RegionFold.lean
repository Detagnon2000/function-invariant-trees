/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Tree
import Mathlib.Algebra.BigOperators.Group.Finset.Basic
import Mathlib.Data.Set.Lattice

/-!
# Region-conditioned folds compute integrals and are invariant (docs/notes/phase2.md, Thm RC)

Carrier: functions `Set X → Z` (a region-indexed family, infinite-dimensional in general).
Leaf rule: `y ↦ (R ↦ κ y R)`. Node rule: `node a l r ↦ (R ↦ l (R ∩ H_a) + r (R ∩ H_aᶜ))`.
If every `κ y` is finitely additive (`κ y ∅ = 0`, additive on disjoint unions), then

  `rfold κ t R = ∑_{y ∈ S} κ y (R ∩ {x | eval t x = y})`   for every finset `S ⊇ leafVals t`,

i.e. the fold is "the integral of `eval t` over `R` against the set-function `κ`", and hence
it is invariant under functional equivalence (`rfold_invariant`).
-/

namespace ForestInput

open DTree Finset

variable {A Y X Z : Type*} [DecidableEq Y] [AddCommMonoid Z] (test : A → X → Bool)

/-- Leaf values occurring in a tree. -/
def leafVals : DTree A Y → Finset Y
  | leaf y => {y}
  | node _ l r => leafVals l ∪ leafVals r

/-- The region-conditioned fold. -/
def rfold (κ : Y → Set X → Z) : DTree A Y → Set X → Z :=
  fold (fun y R => κ y R)
    (fun a l r R => l (R ∩ {x | test a x = true}) + r (R ∩ {x | test a x = false}))

variable {test}

theorem rfold_eq_sum (κ : Y → Set X → Z) (hempty : ∀ y, κ y ∅ = 0)
    (hadd : ∀ y R R', Disjoint R R' → κ y (R ∪ R') = κ y R + κ y R')
    (t : DTree A Y) : ∀ (S : Finset Y), leafVals t ⊆ S → ∀ R : Set X,
      rfold test κ t R = ∑ y ∈ S, κ y (R ∩ {x | eval test t x = y}) := by
  induction t with
  | leaf y₀ =>
    intro S hS R
    have hy₀ : y₀ ∈ S := hS (by simp [leafVals])
    rw [← add_sum_erase S _ hy₀]
    have hrest : ∑ y ∈ S.erase y₀, κ y (R ∩ {x | eval test (leaf y₀ : DTree A Y) x = y}) = 0 := by
      refine sum_eq_zero (fun y hy => ?_)
      have hne : y ≠ y₀ := ne_of_mem_erase hy
      have : R ∩ {x | eval test (leaf y₀ : DTree A Y) x = y} = ∅ := by
        ext x; simp [eval, evalPat, Ne.symm hne]
      rw [this, hempty]
    rw [hrest, add_zero]
    simp [rfold, DTree.fold, eval, evalPat]
  | node a l r ihl ihr =>
    intro S hS R
    have hSl : leafVals l ⊆ S := fun y hy => hS (by simp [leafVals, hy])
    have hSr : leafVals r ⊆ S := fun y hy => hS (by simp [leafVals, hy])
    have e : rfold test κ (node a l r) R
        = rfold test κ l (R ∩ {x | test a x = true}) + rfold test κ r (R ∩ {x | test a x = false}) :=
      rfl
    rw [e, ihl S hSl, ihr S hSr, ← sum_add_distrib]
    refine sum_congr rfl (fun y _ => ?_)
    rw [← hadd]
    · congr 1
      ext x
      cases h : test a x <;> simp [eval, evalPat, h]
    · rw [Set.disjoint_left]
      intro x hx hx'
      simp only [Set.mem_inter_iff, Set.mem_setOf_eq] at hx hx'
      rw [hx.1.2] at hx'
      exact Bool.noConfusion hx'.1.2

/-- **Invariance.** Functionally equivalent trees have equal region-conditioned folds. -/
theorem rfold_invariant (κ : Y → Set X → Z) (hempty : ∀ y, κ y ∅ = 0)
    (hadd : ∀ y R R', Disjoint R R' → κ y (R ∪ R') = κ y R + κ y R')
    (t t' : DTree A Y) (h : FunEquiv test t t') : rfold test κ t = rfold test κ t' := by
  funext R
  rw [rfold_eq_sum κ hempty hadd t (leafVals t ∪ leafVals t') subset_union_left,
    rfold_eq_sum κ hempty hadd t' (leafVals t ∪ leafVals t') subset_union_right]
  unfold FunEquiv at h
  rw [h]

end ForestInput
