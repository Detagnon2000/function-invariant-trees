/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Tree
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Algebra.Module.Basic
import Mathlib.Data.Fintype.Pi
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Algebra.Module.BigOperators

/-!
# Linear folds with idempotent node rules are probes at generalised points

Setting (finite case): finitely many tests `A` (`[Fintype A]`). Node rule
`α a l r = p a • l + (1 - p a) • r`, where `p a` are idempotents of a commutative ring `R`
acting on a module `V` (for matrices: a commuting family of projections, viewed inside the
commutative subalgebra they generate).

**Theorem (`fold_eq_sum_patterns`).** For every tree `t`,
`fold c α t = ∑ s : A → Bool, E s • c (evalPat s t)` where
`E s = ∏ a, (if s a then p a else 1 - p a)`.

So the fold depends on `t` only through the leaf values `evalPat s t` at the patterns `s`
with `E s ≠ 0` (generalised points). `E_inconsistent` shows that patterns violating an
implication `a ⇒ b` that the `p`'s respect (`p a * (1 - p b) = 0`) carry `E s = 0`.
-/

namespace ForestInput

open Finset

variable {A Y R V : Type*} [Fintype A] [DecidableEq A] [CommRing R] [AddCommGroup V] [Module R V]

/-- The orthogonal idempotent attached to a pattern `s : A → Bool`. -/
def patE (p : A → R) (s : A → Bool) : R := ∏ a, (if s a then p a else 1 - p a)

theorem sum_patE (p : A → R) : ∑ s : A → Bool, patE p s = 1 := by
  calc ∑ s : A → Bool, patE p s
      = ∏ a, ∑ b : Bool, (if b then p a else 1 - p a) := by
        rw [prod_univ_sum, Fintype.piFinset_univ]; rfl
    _ = 1 := by simp

omit [DecidableEq A] in
theorem p_mul_patE (p : A → R) (hp : ∀ a, p a * p a = p a) (a : A) (s : A → Bool) :
    p a * patE p s = if s a then patE p s else 0 := by
  classical
  unfold patE
  rw [← mul_prod_erase univ _ (mem_univ a)]
  rw [← mul_assoc]
  by_cases hs : s a
  · simp only [hs, ite_true]
    rw [hp a]
  · simp only [hs, Bool.false_eq_true, ite_false]
    rw [mul_sub, mul_one, hp a, sub_self, zero_mul]

omit [DecidableEq A] in
theorem one_sub_p_mul_patE (p : A → R) (hp : ∀ a, p a * p a = p a) (a : A)
    (s : A → Bool) : (1 - p a) * patE p s = if s a then 0 else patE p s := by
  rw [sub_mul, one_mul, p_mul_patE p hp]
  by_cases hs : s a <;> simp [hs]

/-- **Representation theorem for linear idempotent folds (finite case).** -/
theorem fold_eq_sum_patterns (p : A → R) (hp : ∀ a, p a * p a = p a) (c : Y → V)
    (t : DTree A Y) :
    DTree.fold c (fun a l r => p a • l + (1 - p a) • r) t
      = ∑ s : A → Bool, patE p s • c (DTree.evalPat s t) := by
  induction t with
  | leaf y =>
    simp only [DTree.fold, DTree.evalPat]
    rw [← Finset.sum_smul, sum_patE, one_smul]
  | node a l r ihl ihr =>
    simp only [DTree.fold] at *
    rw [ihl, ihr, Finset.smul_sum, Finset.smul_sum, ← sum_add_distrib]
    refine sum_congr rfl (fun s _ => ?_)
    rw [smul_smul, smul_smul, p_mul_patE p hp, one_sub_p_mul_patE p hp]
    by_cases hs : s a <;> simp [hs, DTree.evalPat]

omit [DecidableEq A] in
/-- Patterns violating an implication respected by the idempotents vanish. -/
theorem patE_inconsistent (p : A → R) (a b : A) (hab : p a * (1 - p b) = 0)
    (s : A → Bool) (hsa : s a = true) (hsb : s b = false) (hne : a ≠ b) :
    patE p s = 0 := by
  classical
  unfold patE
  rw [← mul_prod_erase univ _ (mem_univ a),
    ← mul_prod_erase (univ.erase a) _ (mem_erase.2 ⟨hne.symm, mem_univ b⟩)]
  simp only [hsa, hsb, ite_true, Bool.false_eq_true, ite_false]
  rw [← mul_assoc, hab, zero_mul]

end ForestInput
