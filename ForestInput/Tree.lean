/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import Mathlib.Order.Basic
import Mathlib.Order.Monotone.Basic

/-!
# Decision trees as an inductive type

`DTree A Y` is the initial algebra of `F(Z) = Y + A × Z × Z`: leaves carry values in `Y`,
internal nodes carry a test label `a : A` and two subtrees (left = test true).

Semantics is parametrised by an interpretation `test : A → X → Bool`; for threshold trees
`A = Fin d × ℝ`, `X = Fin d → ℝ` and `test (f, θ) x = decide (x f ≤ θ)` (see `thresholdTest`).
-/

namespace ForestInput

/-- Binary decision trees with test labels in `A` and leaf values in `Y`. -/
inductive DTree (A Y : Type*) where
  | leaf : Y → DTree A Y
  | node : A → DTree A Y → DTree A Y → DTree A Y
  deriving DecidableEq

namespace DTree

variable {A Y B X : Type*}

/-- The fold (catamorphism) of an `F`-algebra `(B, c, α)` with `c : Y → B`, `α : A → B → B → B`. -/
def fold (c : Y → B) (α : A → B → B → B) : DTree A Y → B
  | leaf y => c y
  | node a l r => α a (fold c α l) (fold c α r)

/-- Evaluation along a truth assignment `s : A → Bool` of the tests (a "pattern"). For a point
`x`, `evalPat (fun a => test a x)` is ordinary evaluation; for an arbitrary `s` (e.g. an
ultrafilter of the test algebra) it is evaluation at a generalised point. -/
def evalPat (s : A → Bool) : DTree A Y → Y
  | leaf y => y
  | node a l r => if s a then evalPat s l else evalPat s r

/-- Semantics of a tree as a function `X → Y`, given an interpretation of tests. -/
def eval (test : A → X → Bool) (t : DTree A Y) (x : X) : Y :=
  evalPat (fun a => test a x) t

/-- `eval` is itself a fold, into the algebra of functions `X → Y` (pointwise if-then-else). -/
theorem eval_eq_fold (test : A → X → Bool) (t : DTree A Y) :
    eval test t = fold (fun y _ => y) (fun a l r x => if test a x then l x else r x) t := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr =>
    funext x
    simp only [eval, evalPat, fold] at *
    rw [← ihl, ← ihr]
    rfl

/-- Functional equivalence of trees under an interpretation of tests. -/
def FunEquiv (test : A → X → Bool) (t t' : DTree A Y) : Prop := eval test t = eval test t'

/-! ### Threshold trees and monotone equivariance (P4 of `docs/notes/phase0.md`) -/

/-- Threshold test `x_f ≤ θ` on `X = ι → ℝ`-like spaces with a linear order on coordinates. -/
def thresholdTest {ι R : Type*} [LinearOrder R] : ι × R → (ι → R) → Bool :=
  fun a x => decide (x a.1 ≤ a.2)

/-- Action of a coordinatewise map `g` on threshold labels. -/
def relabel {ι R : Type*} (g : ι → R → R) : DTree (ι × R) Y → DTree (ι × R) Y
  | leaf y => leaf y
  | node a l r => node (a.1, g a.1 a.2) (relabel g l) (relabel g r)

/-- **P4 (monotone equivariance).** If each `g f` is strictly monotone, then
`eval (g · t) (g · x) = eval t x`. -/
theorem eval_relabel {ι R : Type*} [LinearOrder R] (g : ι → R → R)
    (hg : ∀ f, StrictMono (g f)) (t : DTree (ι × R) Y) (x : ι → R) :
    eval thresholdTest (relabel g t) (fun f => g f (x f)) = eval thresholdTest t x := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr =>
    simp only [eval, evalPat, relabel, thresholdTest] at *
    by_cases h : x a.1 ≤ a.2 <;> simp [h, (hg a.1).le_iff_le, ihl, ihr]

end DTree

end ForestInput
