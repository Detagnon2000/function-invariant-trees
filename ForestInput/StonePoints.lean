/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Semantic
import ForestInput.Points

/-!
# Points of the Stone space and evaluation at them (paper Def. 4.1, Lemmas 4.4, 4.5)

* `StonePt d`: an ultrafilter of the threshold algebra `B` (a point of `S(B)`, paper Def. 4.1), as a
  set `p ⊆ B` that is a proper filter of `B` containing `b` or `bᶜ` for every `b ∈ B`.
* `evAt p t`: evaluation at `p`, defined by the recursion of paper Lemma 4.5(b).
  `fibre_mem_iff` shows it is the paper's definition: `ev_p t` is the unique `y` with
  `ev(t)⁻¹(y) ∈ p`. `evAt_congr` is paper Lemma 4.5(c).
* `ofPattern s hs`: the ultrafilter of a consistent pattern of all tests (the surjectivity half of
  paper Lemma 4.4), with `H_a ∈ ofPattern s hs ↔ s a` (`halfSpace_mem_ofPattern`).
-/

noncomputable section

namespace ForestInput

open DTree

variable {d : ℕ} {Y : Type*}

/-- A point of the Stone space `S(B)`: an ultrafilter of the threshold algebra `B`. -/
@[ext]
structure StonePt (d : ℕ) where
  /-- The members of the ultrafilter. -/
  carrier : Set (Set (Fin d → ℝ))
  subset : ∀ b ∈ carrier, b ∈ threshAlg d
  univ_mem : Set.univ ∈ carrier
  empty_not_mem : ∅ ∉ carrier
  inter_mem : ∀ b c, b ∈ carrier → c ∈ carrier → b ∩ c ∈ carrier
  mono : ∀ b c, b ∈ carrier → c ∈ threshAlg d → b ⊆ c → c ∈ carrier
  mem_or_compl_mem : ∀ b ∈ threshAlg d, b ∈ carrier ∨ bᶜ ∈ carrier

namespace StonePt

variable (p : StonePt d)

theorem compl_not_mem {b : Set (Fin d → ℝ)} (hb : b ∈ p.carrier) : bᶜ ∉ p.carrier := fun h =>
  p.empty_not_mem (by simpa using p.inter_mem _ _ hb h)

theorem compl_mem_iff {b : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d) :
    bᶜ ∈ p.carrier ↔ b ∉ p.carrier :=
  ⟨fun h h' => p.compl_not_mem h' h, fun h => (p.mem_or_compl_mem b hb).resolve_left h⟩

theorem inter_mem_iff {b c : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d) (hc : c ∈ threshAlg d) :
    b ∩ c ∈ p.carrier ↔ b ∈ p.carrier ∧ c ∈ p.carrier :=
  ⟨fun h => ⟨p.mono _ _ h hb Set.inter_subset_left, p.mono _ _ h hc Set.inter_subset_right⟩,
    fun h => p.inter_mem _ _ h.1 h.2⟩

theorem union_mem_iff {b c : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d) (hc : c ∈ threshAlg d) :
    b ∪ c ∈ p.carrier ↔ b ∈ p.carrier ∨ c ∈ p.carrier := by
  have hbc : b ∪ c ∈ threshAlg d := (threshAlg d).supClosed hb hc
  constructor
  · intro h
    by_contra hn
    rw [not_or] at hn
    have := p.inter_mem _ _ ((p.compl_mem_iff hb).2 hn.1) ((p.compl_mem_iff hc).2 hn.2)
    rw [← Set.compl_union] at this
    exact p.compl_not_mem h this
  · rintro (h | h)
    · exact p.mono _ _ h hbc Set.subset_union_left
    · exact p.mono _ _ h hbc Set.subset_union_right

end StonePt

open Classical in
/-- Evaluation at a point of `S(B)`, by the recursion of paper Lemma 4.5(b). -/
def evAt (p : StonePt d) (t : DTree (Fin d × ℝ) Y) : Y :=
  evalPat (fun a => decide (halfSpace a ∈ p.carrier)) t

open Classical in
/-- **Paper Lemma 4.5(b).** -/
theorem evAt_node (p : StonePt d) (a : Fin d × ℝ) (l r : DTree (Fin d × ℝ) Y) :
    evAt p (node a l r) = if halfSpace a ∈ p.carrier then evAt p l else evAt p r := by
  by_cases h : halfSpace a ∈ p.carrier <;> simp [evAt, evalPat, h]

theorem tev_preimage_node (a : Fin d × ℝ) (l r : DTree (Fin d × ℝ) Y) (y : Y) :
    tev (node a l r) ⁻¹' {y}
      = (halfSpace a ∩ tev l ⁻¹' {y}) ∪ ((halfSpace a)ᶜ ∩ tev r ⁻¹' {y}) := by
  ext x
  by_cases h : thresholdTest a x = true
  · have hx : x ∈ halfSpace a := (thresholdTest_eq_true_iff a x).1 h
    simp [eval, evalPat, h, hx]
  · have hx : x ∉ halfSpace a := fun hx => h ((thresholdTest_eq_true_iff a x).2 hx)
    simp [eval, evalPat, h, hx]

/-- **`evAt` is the paper's `ev_p` (Def. 4.1):** `ev_p t` is the unique `y` with
`ev(t)⁻¹(y) ∈ p`. -/
theorem fibre_mem_iff (p : StonePt d) (t : DTree (Fin d × ℝ) Y) (y : Y) :
    tev t ⁻¹' {y} ∈ p.carrier ↔ evAt p t = y := by
  induction t generalizing y with
  | leaf y₀ =>
    by_cases h : y₀ = y
    · subst h
      have : tev (leaf y₀ : DTree (Fin d × ℝ) Y) ⁻¹' {y₀} = Set.univ := by
        ext x; simp [eval, evalPat]
      simp only [this, p.univ_mem, true_iff]; rfl
    · have : tev (leaf y₀ : DTree (Fin d × ℝ) Y) ⁻¹' {y} = ∅ := by
        ext x; simp [eval, evalPat, h]
      simp only [this, p.empty_not_mem, false_iff]
      exact h
  | node a l r ihl ihr =>
    have hH := halfSpace_mem (d := d) a
    have hHc := (threshAlg d).compl_mem hH
    have hl := (tev_mem_stepFns l).2 y
    have hr := (tev_mem_stepFns r).2 y
    have h1 : halfSpace a ∩ tev l ⁻¹' {y} ∈ threshAlg d := (threshAlg d).infClosed hH hl
    have h2 : (halfSpace a)ᶜ ∩ tev r ⁻¹' {y} ∈ threshAlg d := (threshAlg d).infClosed hHc hr
    rw [tev_preimage_node, p.union_mem_iff h1 h2, p.inter_mem_iff hH hl, p.inter_mem_iff hHc hr,
      evAt_node, ihl, ihr]
    by_cases h : halfSpace a ∈ p.carrier
    · simp [h, p.compl_not_mem h]
    · simp [h, (p.compl_mem_iff hH).2 h]

/-- **Paper Lemma 4.5(c).** Functionally equivalent trees have the same value at every point. -/
theorem evAt_congr (p : StonePt d) {t t' : DTree (Fin d × ℝ) Y} (h : tev t = tev t') :
    evAt p t = evAt p t' := by
  have := (fibre_mem_iff p t (evAt p t)).2 rfl
  rw [h] at this
  exact ((fibre_mem_iff p t' _).1 this).symm

/-! ### The point of a consistent pattern -/

/-- A pattern of all tests is consistent if it is monotone in the threshold, feature by feature. -/
def PatConsistent (s : Fin d × ℝ → Bool) : Prop :=
  ∀ f θ θ', θ ≤ θ' → s (f, θ) = true → s (f, θ') = true

theorem exists_realize (s : Fin d × ℝ → Bool) (hs : PatConsistent s) (l : List (Fin d × ℝ)) :
    ∃ x : Fin d → ℝ, ∀ a ∈ l, thresholdTest a x = s a := by
  classical
  obtain ⟨x, hx⟩ := consistent_realized l.toFinset s
    (fun f θ θ' _ _ hle h => hs f θ θ' hle h)
  exact ⟨x, fun a ha => hx a (List.mem_toFinset.2 ha)⟩

/-- The ultrafilter of a consistent pattern: the `b ∈ B` containing a cell of the pattern. -/
def ofPattern (s : Fin d × ℝ → Bool) (hs : PatConsistent s) : StonePt d where
  carrier := {b | b ∈ threshAlg d ∧
    ∃ l : List (Fin d × ℝ), ∀ x, (∀ a ∈ l, thresholdTest a x = s a) → x ∈ b}
  subset _ hb := hb.1
  univ_mem := ⟨(threshAlg d).top_mem, [], fun _ _ => trivial⟩
  empty_not_mem := by
    rintro ⟨_, l, hl⟩
    obtain ⟨x, hx⟩ := exists_realize s hs l
    exact hl x hx
  inter_mem b c hb hc := by
    obtain ⟨hb, l, hl⟩ := hb
    obtain ⟨hc, l', hl'⟩ := hc
    exact ⟨(threshAlg d).infClosed hb hc, l ++ l', fun x hx =>
      ⟨hl x fun a ha => hx a (List.mem_append_left _ ha),
        hl' x fun a ha => hx a (List.mem_append_right _ ha)⟩⟩
  mono b c hb hc hbc := by
    obtain ⟨_, l, hl⟩ := hb
    exact ⟨hc, l, fun x hx => hbc (hl x hx)⟩
  mem_or_compl_mem b hb := by
    obtain ⟨l, hl⟩ := exists_list_of_mem_threshAlg hb
    obtain ⟨x₀, hx₀⟩ := exists_realize s hs l
    by_cases h : x₀ ∈ b
    · exact Or.inl ⟨hb, l, fun x hx => (hl x₀ x fun a ha => (hx₀ a ha).trans (hx a ha).symm).1 h⟩
    · exact Or.inr ⟨(threshAlg d).compl_mem hb, l, fun x hx hxb =>
        h ((hl x₀ x fun a ha => (hx₀ a ha).trans (hx a ha).symm).2 hxb)⟩

theorem halfSpace_mem_ofPattern (s : Fin d × ℝ → Bool) (hs : PatConsistent s) (a : Fin d × ℝ) :
    halfSpace a ∈ (ofPattern s hs).carrier ↔ s a = true := by
  constructor
  · rintro ⟨_, l, hl⟩
    obtain ⟨x, hx⟩ := exists_realize s hs (a :: l)
    have := hl x fun b hb => hx b (List.mem_cons_of_mem a hb)
    rw [← hx a (List.mem_cons_self)]
    exact (thresholdTest_eq_true_iff a x).2 this
  · intro h
    exact ⟨halfSpace_mem a, [a], fun x hx =>
      (thresholdTest_eq_true_iff a x).1 ((hx a (List.mem_singleton_self a)).trans h)⟩

end ForestInput

end
