/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Tree
import Mathlib.Data.Finset.Max

/-!
# Points of the threshold algebra in the finite case

A *pattern* `s : ι × R → Bool` assigns truth values to threshold tests `x_f ≤ θ`. It is
*consistent* on a finite set `T` of tests if it is monotone in the threshold for each feature
(`x_f ≤ θ` and `θ ≤ θ'` force `x_f ≤ θ'`). Consistent patterns on all tests are exactly the points
of the Stone space `S(B)` (docs/notes/phase1.md, Lemma 2). In the finite case every consistent
pattern is realised by an actual point `x` (`consistent_realized`); in the infinite case this
fails (points `c⁺`, `±∞`).
-/

namespace ForestInput

variable {ι R : Type*} [LinearOrder R] [NoMaxOrder R] [Nonempty R]

/-- Monotonicity of a pattern in the threshold, on a set of tests `T`. -/
def Consistent (T : Finset (ι × R)) (s : ι × R → Bool) : Prop :=
  ∀ f θ θ', (f, θ) ∈ T → (f, θ') ∈ T → θ ≤ θ' → s (f, θ) = true → s (f, θ') = true

open Classical in
/-- **Finite case.** Every consistent pattern on a finite set of tests is realised by a point. -/
theorem consistent_realized (T : Finset (ι × R)) (s : ι × R → Bool) (hs : Consistent T s) :
    ∃ x : ι → R, ∀ a ∈ T, decide (x a.1 ≤ a.2) = s a := by
  -- thresholds of feature `f` that are true / false under `s`
  let T1 : ι → Finset R := fun f => (T.filter (fun a => a.1 = f ∧ s a = true)).image Prod.snd
  let T0 : ι → Finset R := fun f => (T.filter (fun a => a.1 = f ∧ s a = false)).image Prod.snd
  let x : ι → R := fun f =>
    if h1 : (T1 f).Nonempty then (T1 f).min' h1
    else if h0 : (T0 f).Nonempty then Classical.choose (exists_gt ((T0 f).max' h0))
    else Classical.arbitrary R
  refine ⟨x, fun a ha => ?_⟩
  obtain ⟨f, θ⟩ := a
  have mem1 : s (f, θ) = true → θ ∈ T1 f := fun h =>
    Finset.mem_image.2 ⟨(f, θ), Finset.mem_filter.2 ⟨ha, rfl, h⟩, rfl⟩
  have mem0 : s (f, θ) = false → θ ∈ T0 f := fun h =>
    Finset.mem_image.2 ⟨(f, θ), Finset.mem_filter.2 ⟨ha, rfl, h⟩, rfl⟩
  -- every element of `T1 f` is a true test of feature `f`
  have true_of_mem1 : ∀ θ', θ' ∈ T1 f → (f, θ') ∈ T ∧ s (f, θ') = true := by
    intro θ' h
    obtain ⟨⟨f', θ''⟩, hm, he⟩ := Finset.mem_image.1 h
    obtain ⟨hT, hf, hsa⟩ := Finset.mem_filter.1 hm
    simp only at hf he
    subst hf he
    exact ⟨hT, hsa⟩
  cases hsv : s (f, θ) with
  | true =>
    have h1 : (T1 f).Nonempty := ⟨θ, mem1 hsv⟩
    have hx : x f = (T1 f).min' h1 := by simp only [x, dif_pos h1]
    simp only [hx, decide_eq_true_eq]
    exact Finset.min'_le _ _ (mem1 hsv)
  | false =>
    have h0 : (T0 f).Nonempty := ⟨θ, mem0 hsv⟩
    simp only [decide_eq_false_iff_not, not_le]
    by_cases h1 : (T1 f).Nonempty
    · have hx : x f = (T1 f).min' h1 := by simp only [x, dif_pos h1]
      rw [hx]
      by_contra hle
      rw [not_lt] at hle
      obtain ⟨hT1, hs1⟩ := true_of_mem1 _ (Finset.min'_mem _ h1)
      have := hs f _ θ hT1 ha hle hs1
      rw [hsv] at this
      exact Bool.false_ne_true this
    · have hx : x f = Classical.choose (exists_gt ((T0 f).max' h0)) := by
        simp only [x, dif_neg h1, dif_pos h0]
      rw [hx]
      exact lt_of_le_of_lt (Finset.le_max' _ _ (mem0 hsv))
        (Classical.choose_spec (exists_gt ((T0 f).max' h0)))

end ForestInput
