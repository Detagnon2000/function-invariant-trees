/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Pooled
import ForestInput.RegionFold
import ForestInput.StonePoints

/-!
# Output-level converse for region-conditioned folds (paper Theorem 5.3, `thm:RC2out`)

*With `𝓡 = 𝓚`, the output is `~`-invariant for all trees iff
`κ(y,R) = κ(y,R ∩ H_a) + κ(y,R ∩ H_aᶜ)` for all `y`, `R ∈ 𝓚` and `a ∈ A`; equivalently, iff each
`κ(y,·)` extends uniquely to a finitely additive function on `B`.*

Here `𝓚` is the set of half-open boxes `Π_f (α_f, β_f]` (`α_f ∈ [−∞, ∞)`, `β_f ∈ (−∞, ∞]`) together
with `∅` (paper Def. 5.1); `box lo hi` with `lo : Fin d → WithBot ℝ`, `hi : Fin d → WithTop ℝ`.

* `rcf κ`: the region-conditioned fold of Def. 5.1 (leaf rule `R ↦ κ(y,R)`, node rule
  `R ↦ l(R ∩ H_a) + r(R ∩ H_aᶜ)`), on all regions; `rcf_eq_rfold` identifies it with `rfold`.
* The leaf map has domain `Y × 𝓚` (`κ₀ : Y → boxes d → Z`), as in the paper. The fold is run with
  `extK κ₀` (any extension; `rcf_congr_on_boxes` shows that values on `𝓚` do not depend on it), and
  the output is `rcf (extK κ₀) t ℝ^d`.
* `output_invariant_iff`: first equivalence. `splitAdd_iff_existsUnique_ext`: second equivalence.
  Both assume `0 < d` (the paper's `d ≥ 1`); `not_ext_of_dim_zero` shows the second fails for
  `d = 0`.

Proof of `⇐` (split-additivity ⇒ invariance), different in detail from the paper's (which goes
through the extension and Theorem 5.2): every `rcf t` is split-additive on `𝓚`; splitting
along all tests of `t` and `t'` reduces both to regions on which the trees are constant.
The extension is defined through trees: `μ_y(b) = ` the RCF output of any tree computing the
indicator of `b`, with leaf map `κ(y,·)` on `true`-leaves and `0` on `false`-leaves.
-/

noncomputable section

namespace ForestInput

open DTree
open Classical

variable {d : ℕ} {Y Z : Type*} [AddCommGroup Z]

/-! ### Boxes -/

/-- The half-open box `Π_f (lo f, hi f]`. -/
def box (lo : Fin d → WithBot ℝ) (hi : Fin d → WithTop ℝ) : Set (Fin d → ℝ) :=
  {x | ∀ f, lo f < (x f : WithBot ℝ) ∧ (x f : WithTop ℝ) ≤ hi f}

variable (d) in
/-- `𝓚`: the half-open boxes together with `∅`. -/
def boxes : Set (Set (Fin d → ℝ)) :=
  insert ∅ (Set.range fun p : (Fin d → WithBot ℝ) × (Fin d → WithTop ℝ) => box p.1 p.2)

theorem univ_mem_boxes : (Set.univ : Set (Fin d → ℝ)) ∈ boxes d :=
  Or.inr ⟨(fun _ => ⊥, fun _ => ⊤), by ext x; simp [box]⟩

theorem empty_mem_boxes : (∅ : Set (Fin d → ℝ)) ∈ boxes d := Or.inl rfl

theorem box_inter_halfSpace (lo : Fin d → WithBot ℝ) (hi : Fin d → WithTop ℝ) (a : Fin d × ℝ) :
    box lo hi ∩ halfSpace a = box lo (Function.update hi a.1 (min (hi a.1) a.2)) := by
  ext x
  simp only [box, halfSpace, Set.mem_inter_iff, Set.mem_ofPred_eq]
  constructor
  · rintro ⟨h, ha⟩ f
    by_cases hf : f = a.1
    · subst hf
      simp only [Function.update_self, le_min_iff]
      exact ⟨(h _).1, (h _).2, WithTop.coe_le_coe.2 ha⟩
    · simp only [Function.update_of_ne hf]; exact h f
  · intro h
    refine ⟨fun f => ?_, ?_⟩
    · by_cases hf : f = a.1
      · subst hf
        have := h a.1
        simp only [Function.update_self, le_min_iff] at this
        exact ⟨this.1, this.2.1⟩
      · have := h f; simp only [Function.update_of_ne hf] at this; exact this
    · have := (h a.1).2
      simp only [Function.update_self, le_min_iff] at this
      exact WithTop.coe_le_coe.1 this.2

theorem box_inter_compl_halfSpace (lo : Fin d → WithBot ℝ) (hi : Fin d → WithTop ℝ)
    (a : Fin d × ℝ) :
    box lo hi ∩ (halfSpace a)ᶜ = box (Function.update lo a.1 (max (lo a.1) a.2)) hi := by
  ext x
  simp only [box, halfSpace, Set.mem_inter_iff, Set.mem_ofPred_eq, Set.mem_compl_iff, not_le]
  constructor
  · rintro ⟨h, ha⟩ f
    by_cases hf : f = a.1
    · subst hf
      simp only [Function.update_self, max_lt_iff]
      exact ⟨⟨(h _).1, WithBot.coe_lt_coe.2 ha⟩, (h _).2⟩
    · simp only [Function.update_of_ne hf]; exact h f
  · intro h
    refine ⟨fun f => ?_, ?_⟩
    · by_cases hf : f = a.1
      · subst hf
        have := h a.1
        simp only [Function.update_self, max_lt_iff] at this
        exact ⟨this.1.1, this.2⟩
      · have := h f; simp only [Function.update_of_ne hf] at this; exact this
    · have := (h a.1).1
      simp only [Function.update_self, max_lt_iff] at this
      exact WithBot.coe_lt_coe.1 this.2

theorem inter_halfSpace_mem {R : Set (Fin d → ℝ)} (hR : R ∈ boxes d) (a : Fin d × ℝ) :
    R ∩ halfSpace a ∈ boxes d := by
  rcases hR with rfl | ⟨⟨lo, hi⟩, rfl⟩
  · simp [empty_mem_boxes]
  · exact Or.inr ⟨(lo, Function.update hi a.1 (min (hi a.1) a.2)),
      (box_inter_halfSpace lo hi a).symm⟩

theorem inter_compl_halfSpace_mem {R : Set (Fin d → ℝ)} (hR : R ∈ boxes d) (a : Fin d × ℝ) :
    R ∩ (halfSpace a)ᶜ ∈ boxes d := by
  rcases hR with rfl | ⟨⟨lo, hi⟩, rfl⟩
  · simp [empty_mem_boxes]
  · exact Or.inr ⟨(Function.update lo a.1 (max (lo a.1) a.2), hi),
      (box_inter_compl_halfSpace lo hi a).symm⟩

/-! ### The region-conditioned fold -/

/-- The region-conditioned fold of paper Def. 5.1, on all regions. -/
def rcf (κ : Y → Set (Fin d → ℝ) → Z) : DTree (Fin d × ℝ) Y → Set (Fin d → ℝ) → Z :=
  fold (fun y R => κ y R) (fun a l r R => l (R ∩ halfSpace a) + r (R ∩ (halfSpace a)ᶜ))

@[simp] theorem rcf_leaf (κ : Y → Set (Fin d → ℝ) → Z) (y : Y) (R : Set (Fin d → ℝ)) :
    rcf κ (leaf y) R = κ y R := rfl

@[simp] theorem rcf_node (κ : Y → Set (Fin d → ℝ) → Z) (a : Fin d × ℝ)
    (l r : DTree (Fin d × ℝ) Y) (R : Set (Fin d → ℝ)) :
    rcf κ (node a l r) R = rcf κ l (R ∩ halfSpace a) + rcf κ r (R ∩ (halfSpace a)ᶜ) := rfl

theorem setOf_thresholdTest_true (a : Fin d × ℝ) :
    {x : Fin d → ℝ | thresholdTest a x = true} = halfSpace a := by
  ext x; exact thresholdTest_eq_true_iff a x

theorem setOf_thresholdTest_false (a : Fin d × ℝ) :
    {x : Fin d → ℝ | thresholdTest a x = false} = (halfSpace a)ᶜ := by
  ext x; simp [← thresholdTest_eq_true_iff]

/-- `rcf` is the `rfold` of `RegionFold.lean` (paper Theorem 5.2) for threshold tests. -/
theorem rcf_eq_rfold (κ : Y → Set (Fin d → ℝ) → Z) (t : DTree (Fin d × ℝ) Y) :
    rcf κ t = rfold thresholdTest κ t := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr =>
    funext R
    change rcf κ l _ + rcf κ r _ = rfold thresholdTest κ l _ + rfold thresholdTest κ r _
    rw [ihl, ihr, setOf_thresholdTest_true, setOf_thresholdTest_false]

/-- Values on `𝓚` depend only on the leaf map on `𝓚`. -/
theorem rcf_congr_on_boxes {κ κ' : Y → Set (Fin d → ℝ) → Z}
    (h : ∀ y, ∀ R ∈ boxes d, κ y R = κ' y R) (t : DTree (Fin d × ℝ) Y) :
    ∀ R ∈ boxes d, rcf κ t R = rcf κ' t R := by
  induction t with
  | leaf y => exact fun R hR => h y R hR
  | node a l r ihl ihr =>
    intro R hR
    rw [rcf_node, rcf_node, ihl _ (inter_halfSpace_mem hR a),
      ihr _ (inter_compl_halfSpace_mem hR a)]

theorem rcf_map {Y' : Type*} (κ : Y' → Set (Fin d → ℝ) → Z) (g : Y → Y')
    (t : DTree (Fin d × ℝ) Y) (R : Set (Fin d → ℝ)) :
    rcf κ (DTree.map g t) R = rcf (fun y => κ (g y)) t R := by
  induction t generalizing R with
  | leaf y => rfl
  | node a l r ihl ihr => simp only [DTree.map, rcf_node, ihl, ihr]

theorem rcf_add (κ₁ κ₂ : Y → Set (Fin d → ℝ) → Z) (t : DTree (Fin d × ℝ) Y)
    (R : Set (Fin d → ℝ)) : rcf (κ₁ + κ₂) t R = rcf κ₁ t R + rcf κ₂ t R := by
  induction t generalizing R with
  | leaf y => rfl
  | node a l r ihl ihr => simp only [rcf_node, ihl, ihr]; abel

/-! ### Split additivity on boxes implies invariance -/

/-- Split additivity of a (total) leaf map on `𝓚`. -/
def SplitAddK (κ : Y → Set (Fin d → ℝ) → Z) : Prop :=
  ∀ y, ∀ R ∈ boxes d, ∀ a : Fin d × ℝ, κ y R = κ y (R ∩ halfSpace a) + κ y (R ∩ (halfSpace a)ᶜ)

section Core

variable {κ : Y → Set (Fin d → ℝ) → Z}

theorem SplitAddK.empty (hd : 0 < d) (hκ : SplitAddK κ) (y : Y) : κ y ∅ = 0 := by
  have := hκ y ∅ empty_mem_boxes (⟨0, hd⟩, 0)
  simpa using this

theorem rcf_empty (h0 : ∀ y, κ y ∅ = 0) (t : DTree (Fin d × ℝ) Y) : rcf κ t ∅ = 0 := by
  induction t with
  | leaf y => exact h0 y
  | node a l r ihl ihr => simp [ihl, ihr]

/-- Every `rcf t` is split-additive on `𝓚`. -/
theorem rcf_split (hκ : SplitAddK κ) (t : DTree (Fin d × ℝ) Y) :
    ∀ R ∈ boxes d, ∀ a : Fin d × ℝ,
      rcf κ t R = rcf κ t (R ∩ halfSpace a) + rcf κ t (R ∩ (halfSpace a)ᶜ) := by
  induction t with
  | leaf y => exact hκ y
  | node b l r ihl ihr =>
    intro R hR a
    simp only [rcf_node]
    rw [ihl _ (inter_halfSpace_mem hR b) a, ihr _ (inter_compl_halfSpace_mem hR b) a]
    rw [Set.inter_right_comm R (halfSpace b) (halfSpace a),
      Set.inter_right_comm R (halfSpace b) (halfSpace a)ᶜ,
      Set.inter_right_comm R (halfSpace b)ᶜ (halfSpace a),
      Set.inter_right_comm R (halfSpace b)ᶜ (halfSpace a)ᶜ]
    abel

/-- All points of `R` agree on test `a`. -/
def Decided (R : Set (Fin d → ℝ)) (a : Fin d × ℝ) : Prop :=
  ∀ x ∈ R, ∀ x' ∈ R, thresholdTest a x = thresholdTest a x'

/-- On a region where all its tests are decided, a tree is a single leaf. -/
theorem rcf_of_decided (h0 : ∀ y, κ y ∅ = 0) (t : DTree (Fin d × ℝ) Y) :
    ∀ R : Set (Fin d → ℝ), (∀ a ∈ tests t, Decided R a) → ∀ x ∈ R, rcf κ t R = κ (tev t x) R := by
  induction t with
  | leaf y => intro R _ x _; rfl
  | node a l r ihl ihr =>
    intro R hdec x hx
    have ha := hdec a (List.mem_cons_self)
    have hdl : ∀ b ∈ tests l, Decided R b := fun b hb =>
      hdec b (List.mem_cons_of_mem _ (List.mem_append_left _ hb))
    have hdr : ∀ b ∈ tests r, Decided R b := fun b hb =>
      hdec b (List.mem_cons_of_mem _ (List.mem_append_right _ hb))
    rw [rcf_node]
    by_cases htx : thresholdTest a x = true
    · have e1 : R ∩ halfSpace a = R := Set.inter_eq_left.2 fun x' hx' =>
        (thresholdTest_eq_true_iff a x').1 ((ha x' hx' x hx).trans htx)
      have e2 : R ∩ (halfSpace a)ᶜ = ∅ := by
        rw [← Set.sdiff_eq, Set.sdiff_eq_empty]; exact e1 ▸ Set.inter_subset_right
      rw [e1, e2, rcf_empty h0, add_zero, ihl R hdl x hx]
      simp [eval, evalPat, htx]
    · have e1 : R ∩ (halfSpace a)ᶜ = R := Set.inter_eq_left.2 fun x' hx' hH =>
        htx ((ha x' hx' x hx).symm.trans ((thresholdTest_eq_true_iff a x').2 hH))
      have e2 : R ∩ halfSpace a = ∅ := by
        ext x'
        simp only [Set.mem_inter_iff, Set.mem_empty_iff_false, iff_false, not_and]
        intro hx' hH
        have : x' ∈ R ∩ (halfSpace a)ᶜ := e1.symm ▸ hx'
        exact this.2 hH
      rw [e1, e2, rcf_empty h0, zero_add, ihr R hdr x hx]
      simp [eval, evalPat, htx]

/-- Splitting a region along a list of tests. -/
def splitSum (κ : Y → Set (Fin d → ℝ) → Z) (t : DTree (Fin d × ℝ) Y) :
    List (Fin d × ℝ) → Set (Fin d → ℝ) → Z
  | [], R => rcf κ t R
  | a :: l, R => splitSum κ t l (R ∩ halfSpace a) + splitSum κ t l (R ∩ (halfSpace a)ᶜ)

theorem rcf_eq_splitSum (hκ : SplitAddK κ) (t : DTree (Fin d × ℝ) Y) (l : List (Fin d × ℝ)) :
    ∀ R ∈ boxes d, rcf κ t R = splitSum κ t l R := by
  induction l with
  | nil => intro R _; rfl
  | cons a l ih =>
    intro R hR
    rw [splitSum, ← ih _ (inter_halfSpace_mem hR a), ← ih _ (inter_compl_halfSpace_mem hR a)]
    exact rcf_split hκ t R hR a

/-- **Split additivity on `𝓚` ⇒ invariance**, on every region of `𝓚`. -/
theorem rcf_congr_of_tev (hd : 0 < d) (hκ : SplitAddK κ) {t t' : DTree (Fin d × ℝ) Y}
    (h : tev t = tev t') : ∀ R ∈ boxes d, rcf κ t R = rcf κ t' R := by
  have h0 := hκ.empty hd
  have key : ∀ l : List (Fin d × ℝ), ∀ R ∈ boxes d,
      (∀ b ∈ tests t ++ tests t', b ∉ l → Decided R b) → splitSum κ t l R = splitSum κ t' l R := by
    intro l
    induction l with
    | nil =>
      intro R _ hdec
      by_cases hne : ∃ x, x ∈ R
      · obtain ⟨x, hx⟩ := hne
        change rcf κ t R = rcf κ t' R
        rw [rcf_of_decided h0 t R (fun b hb => hdec b (List.mem_append_left _ hb)
            List.not_mem_nil) x hx,
          rcf_of_decided h0 t' R (fun b hb => hdec b (List.mem_append_right _ hb)
            List.not_mem_nil) x hx, h]
      · have : R = ∅ := Set.eq_empty_iff_forall_notMem.2 fun x hx => hne ⟨x, hx⟩
        subst this
        change rcf κ t ∅ = rcf κ t' ∅
        rw [rcf_empty h0, rcf_empty h0]
    | cons a l ih =>
      intro R hR hdec
      simp only [splitSum]
      congr 1
      · refine ih _ (inter_halfSpace_mem hR a) fun b hb hbl => ?_
        by_cases hba : b = a
        · subst hba
          intro x hx x' hx'
          rw [(thresholdTest_eq_true_iff b x).2 hx.2, (thresholdTest_eq_true_iff b x').2 hx'.2]
        · intro x hx x' hx'
          exact hdec b hb (by simp [hba, hbl]) x hx.1 x' hx'.1
      · refine ih _ (inter_compl_halfSpace_mem hR a) fun b hb hbl => ?_
        by_cases hba : b = a
        · subst hba
          intro x hx x' hx'
          have e : ∀ z, z ∉ halfSpace b → thresholdTest b z = false := fun z hz => by
            cases hzt : thresholdTest b z
            · rfl
            · exact absurd ((thresholdTest_eq_true_iff b z).1 hzt) hz
          rw [e x hx.2, e x' hx'.2]
        · intro x hx x' hx'
          exact hdec b hb (by simp [hba, hbl]) x hx.1 x' hx'.1
  intro R hR
  rw [rcf_eq_splitSum hκ t (tests t ++ tests t') R hR,
    rcf_eq_splitSum hκ t' (tests t ++ tests t') R hR]
  exact key _ R hR fun b hb hbl => absurd hb hbl

end Core

/-! ### Every box is the region of a leaf -/

variable (Z) in
/-- `R` is the region of a hole in a tree context `C`, with every other leaf equal to `y₀`. -/
def Reach (y₀ : Y) (R : Set (Fin d → ℝ)) : Prop :=
  ∃ C : DTree (Fin d × ℝ) Y → DTree (Fin d × ℝ) Y,
    (∀ s x, tev (C s) x = if x ∈ R then tev s x else y₀) ∧
    ∀ κ : Y → Set (Fin d → ℝ) → Z, ∃ z : Z,
      (∀ s, rcf κ (C s) Set.univ = rcf κ s R + z) ∧ ((∀ R', κ y₀ R' = 0) → z = 0)

theorem reach_univ (y₀ : Y) : Reach Z y₀ (Set.univ : Set (Fin d → ℝ)) :=
  ⟨id, fun s x => by simp, fun κ => ⟨0, fun s => by simp, fun _ => rfl⟩⟩

theorem Reach.inter {y₀ : Y} {R : Set (Fin d → ℝ)} (h : Reach Z y₀ R) (a : Fin d × ℝ) :
    Reach Z y₀ (R ∩ halfSpace a) := by
  obtain ⟨C, hsem, hrcf⟩ := h
  refine ⟨fun s => C (node a s (leaf y₀)), fun s x => ?_, fun κ => ?_⟩
  · rw [hsem]
    by_cases hx : x ∈ R <;> by_cases hH : thresholdTest a x = true
    · simp [hx, hH, eval, evalPat, (thresholdTest_eq_true_iff a x).1 hH]
    · have : x ∉ halfSpace a := fun h' => hH ((thresholdTest_eq_true_iff a x).2 h')
      simp [hx, hH, eval, evalPat, this]
    · simp [hx]
    · simp [hx]
  · obtain ⟨z, hz, hz0⟩ := hrcf κ
    refine ⟨κ y₀ (R ∩ (halfSpace a)ᶜ) + z, fun s => ?_, fun h0 => by rw [h0, hz0 h0, add_zero]⟩
    rw [hz, rcf_node, rcf_leaf, add_assoc]

theorem Reach.inter_compl {y₀ : Y} {R : Set (Fin d → ℝ)} (h : Reach Z y₀ R) (a : Fin d × ℝ) :
    Reach Z y₀ (R ∩ (halfSpace a)ᶜ) := by
  obtain ⟨C, hsem, hrcf⟩ := h
  refine ⟨fun s => C (node a (leaf y₀) s), fun s x => ?_, fun κ => ?_⟩
  · rw [hsem]
    by_cases hx : x ∈ R <;> by_cases hH : thresholdTest a x = true
    · simp [hx, hH, eval, evalPat, (thresholdTest_eq_true_iff a x).1 hH]
    · have : x ∉ halfSpace a := fun h' => hH ((thresholdTest_eq_true_iff a x).2 h')
      simp [hx, hH, eval, evalPat, this]
    · simp [hx]
    · simp [hx]
  · obtain ⟨z, hz, hz0⟩ := hrcf κ
    refine ⟨κ y₀ (R ∩ halfSpace a) + z, fun s => ?_, fun h0 => by rw [h0, hz0 h0, add_zero]⟩
    rw [hz, rcf_node, rcf_leaf]
    abel

theorem Reach.upper {y₀ : Y} {R : Set (Fin d → ℝ)} (h : Reach Z y₀ R) (f : Fin d)
    (hi : WithTop ℝ) : Reach Z y₀ {x | x ∈ R ∧ (x f : WithTop ℝ) ≤ hi} := by
  induction hi using WithTop.recTopCoe with
  | top => simpa using h
  | coe θ =>
    have e : {x | x ∈ R ∧ (x f : WithTop ℝ) ≤ θ} = R ∩ halfSpace (f, θ) := by
      ext x; simp [halfSpace]
    rw [e]; exact h.inter _

theorem Reach.lower {y₀ : Y} {R : Set (Fin d → ℝ)} (h : Reach Z y₀ R) (f : Fin d)
    (lo : WithBot ℝ) : Reach Z y₀ {x | x ∈ R ∧ lo < (x f : WithBot ℝ)} := by
  induction lo using WithBot.recBotCoe with
  | bot => simpa using h
  | coe θ =>
    have e : {x | x ∈ R ∧ (θ : WithBot ℝ) < x f} = R ∩ (halfSpace (f, θ))ᶜ := by
      ext x; simp [halfSpace]
    rw [e]; exact h.inter_compl _

theorem reach_box (y₀ : Y) (lo : Fin d → WithBot ℝ) (hi : Fin d → WithTop ℝ) :
    Reach Z y₀ (box lo hi) := by
  have : ∀ s : Finset (Fin d),
      Reach Z y₀
        {x : Fin d → ℝ | ∀ f ∈ s, lo f < (x f : WithBot ℝ) ∧ (x f : WithTop ℝ) ≤ hi f} := by
    intro s
    induction s using Finset.induction_on with
    | empty => simpa using reach_univ (Z := Z) y₀
    | insert f s _ ih =>
      have e : {x : Fin d → ℝ |
            ∀ g ∈ insert f s, lo g < (x g : WithBot ℝ) ∧ (x g : WithTop ℝ) ≤ hi g}
          = {x | x ∈ {x | x ∈ {x : Fin d → ℝ | ∀ g ∈ s, lo g < (x g : WithBot ℝ) ∧
              (x g : WithTop ℝ) ≤ hi g} ∧ (x f : WithTop ℝ) ≤ hi f} ∧
            lo f < (x f : WithBot ℝ)} := by
        ext x; simp only [Finset.forall_mem_insert, Set.mem_ofPred_eq]; tauto
      rw [e]
      exact (ih.upper f (hi f)).lower f (lo f)
  simpa [box] using this Finset.univ

theorem reach_of_mem_boxes (hd : 0 < d) (y₀ : Y) {R : Set (Fin d → ℝ)} (hR : R ∈ boxes d) :
    Reach Z y₀ R := by
  rcases hR with rfl | ⟨⟨lo, hi⟩, rfl⟩
  · have e : (∅ : Set (Fin d → ℝ))
        = Set.univ ∩ halfSpace (⟨0, hd⟩, 0) ∩ (halfSpace (⟨0, hd⟩, 0))ᶜ := by
      simp
    rw [e]
    exact ((reach_univ y₀).inter _).inter_compl _
  · exact reach_box y₀ lo hi

/-- Boxes are elements of `B`. -/
theorem boxes_subset {R : Set (Fin d → ℝ)} (hR : R ∈ boxes d) : R ∈ threshAlg d := by
  rcases hR with rfl | ⟨⟨lo, hi⟩, rfl⟩
  · exact (threshAlg d).bot_mem
  · obtain ⟨C, hsem, -⟩ := reach_box (Z := ℤ) false lo hi
    have hfib := (tev_mem_stepFns (C (leaf true))).2 true
    convert hfib using 1
    ext x
    rw [Set.mem_preimage, hsem]
    by_cases hx : x ∈ box lo hi <;> simp [hx, eval, evalPat]

/-! ### The statement -/

/-- Any extension of a leaf map on `Y × 𝓚` to all regions (by `0`); only values on `𝓚` matter
(`rcf_congr_on_boxes`). -/
def extK (κ₀ : Y → boxes d → Z) : Y → Set (Fin d → ℝ) → Z :=
  fun y R => if h : R ∈ boxes d then κ₀ y ⟨R, h⟩ else 0

/-- The output of the RCF with `𝓡 = 𝓚` and leaf map `κ₀ : Y × 𝓚 → Z`: its value at `ℝ^d`. -/
def output (κ₀ : Y → boxes d → Z) (t : DTree (Fin d × ℝ) Y) : Z :=
  rcf (extK κ₀) t Set.univ

/-- Split additivity of `κ₀` on `𝓚` (paper Theorem 5.3). -/
def SplitAdd (κ₀ : Y → boxes d → Z) : Prop :=
  ∀ (y : Y) (R : boxes d) (a : Fin d × ℝ),
    κ₀ y R = κ₀ y ⟨R.1 ∩ halfSpace a, inter_halfSpace_mem R.2 a⟩
      + κ₀ y ⟨R.1 ∩ (halfSpace a)ᶜ, inter_compl_halfSpace_mem R.2 a⟩

/-- Finitely additive functions on `B`. -/
def FinAddB (μ : threshAlg d → Z) : Prop :=
  ∀ b c : threshAlg d, Disjoint b.1 c.1 → μ ⟨b.1 ∪ c.1, (threshAlg d).supClosed b.2 c.2⟩ = μ b + μ c

theorem splitAddK_extK {κ₀ : Y → boxes d → Z} (h : SplitAdd κ₀) : SplitAddK (extK κ₀) := by
  intro y R hR a
  simp only [extK, dite_eq_left hR, dite_eq_left (inter_halfSpace_mem hR a),
    dite_eq_left (inter_compl_halfSpace_mem hR a)]
  exact h y ⟨R, hR⟩ a

/-- **Paper Theorem 5.3, first equivalence.** The output is `~`-invariant for all trees iff the leaf
map is split-additive on `𝓚`. -/
theorem output_invariant_iff (hd : 0 < d) (κ₀ : Y → boxes d → Z) :
    (∀ t t' : DTree (Fin d × ℝ) Y, FunEquiv thresholdTest t t' → output κ₀ t = output κ₀ t') ↔
      SplitAdd κ₀ := by
  constructor
  · intro hinv y R a
    obtain ⟨C, hsem, hrcf⟩ := reach_of_mem_boxes (Z := Z) hd y R.2
    obtain ⟨z, hz, -⟩ := hrcf (extK κ₀)
    have hequiv : FunEquiv thresholdTest (C (node a (leaf y) (leaf y))) (C (leaf y)) := by
      funext x
      change tev _ x = tev _ x
      rw [hsem, hsem]
      have : tev (node a (leaf y) (leaf y)) x = tev (leaf y) x := by
        simp [eval, evalPat]
      rw [this]
    have := hinv _ _ hequiv
    simp only [output, hz, rcf_node, rcf_leaf, add_left_inj] at this
    simp only [extK, dite_eq_left R.2, dite_eq_left (inter_halfSpace_mem R.2 a),
      dite_eq_left (inter_compl_halfSpace_mem R.2 a)] at this
    exact this.symm
  · intro h t t' ht
    exact rcf_congr_of_tev hd (splitAddK_extK h) ht _ univ_mem_boxes

/-! ### Extension to `B` -/

section Extension

/-- Leaf map on Boolean leaves: `κ(y, ·)` on `true`, `0` on `false`. -/
def kBool (κ : Y → Set (Fin d → ℝ) → Z) (y : Y) : Bool → Set (Fin d → ℝ) → Z :=
  fun β R => if β then κ y R else 0

theorem splitAddK_kBool {κ : Y → Set (Fin d → ℝ) → Z} (h : SplitAddK κ) (y : Y) :
    SplitAddK (kBool κ y) := by
  intro β R hR a
  cases β
  · simp [kBool]
  · simpa [kBool] using h y R hR a

/-- The indicator of `b ∈ B` is a step function. -/
theorem indicator_mem_stepFns {b : Set (Fin d → ℝ)} (hb : b ∈ threshAlg d) :
    (fun x => decide (x ∈ b)) ∈ stepFns d Bool := by
  obtain ⟨l, hl⟩ := exists_list_of_mem_threshAlg hb
  exact mem_stepFns_iff_detBy.2 ⟨l, fun x x' h => by simp [hl x x' h]⟩

/-- A tree computing the indicator of `b`. -/
def indTree (b : threshAlg d) : DTree (Fin d × ℝ) Bool :=
  ((range_tev (d := d) (Y := Bool)).symm ▸ indicator_mem_stepFns b.2 :
    (fun x => decide (x ∈ b.1)) ∈ Set.range tev).choose

theorem tev_indTree (b : threshAlg d) : tev (indTree b) = fun x => decide (x ∈ b.1) :=
  ((range_tev (d := d) (Y := Bool)).symm ▸ indicator_mem_stepFns b.2 :
    (fun x => decide (x ∈ b.1)) ∈ Set.range tev).choose_spec

/-- The candidate extension `μ_y(b)`. -/
def extMeasure (κ : Y → Set (Fin d → ℝ) → Z) (y : Y) (b : threshAlg d) : Z :=
  rcf (kBool κ y) (indTree b) Set.univ

variable {κ : Y → Set (Fin d → ℝ) → Z}

theorem extMeasure_eq (hd : 0 < d) (hκ : SplitAddK κ) (y : Y) (b : threshAlg d)
    (t : DTree (Fin d × ℝ) Bool) (ht : tev t = fun x => decide (x ∈ b.1)) :
    extMeasure κ y b = rcf (kBool κ y) t Set.univ :=
  rcf_congr_of_tev hd (splitAddK_kBool hκ y) ((tev_indTree b).trans ht.symm) _ univ_mem_boxes

theorem extMeasure_box (hd : 0 < d) (hκ : SplitAddK κ) (y : Y) {R : Set (Fin d → ℝ)}
    (hR : R ∈ boxes d) : extMeasure κ y ⟨R, boxes_subset hR⟩ = κ y R := by
  obtain ⟨C, hsem, hrcf⟩ := reach_of_mem_boxes (Z := Z) hd false hR
  obtain ⟨z, hz, hz0⟩ := hrcf (kBool κ y)
  have hz0' : z = 0 := hz0 fun R' => by simp [kBool]
  rw [extMeasure_eq hd hκ y _ (C (leaf true)) (by
      funext x; rw [hsem]; by_cases hx : x ∈ R <;> simp [hx, eval, evalPat]),
    hz, hz0', add_zero]
  simp [kBool]

theorem extMeasure_add (hd : 0 < d) (hκ : SplitAddK κ) (y : Y) : FinAddB (extMeasure κ y) := by
  intro b c hbc
  have h0 := hκ.empty hd
  -- a tree computing both indicators
  obtain ⟨lb, hlb⟩ := exists_list_of_mem_threshAlg b.2
  obtain ⟨lc, hlc⟩ := exists_list_of_mem_threshAlg c.2
  obtain ⟨P, hP⟩ := exists_tree_of_detBy (f := fun x => (decide (x ∈ b.1), decide (x ∈ c.1)))
    (l := lb ++ lc) (fun x x' h => by
      simp only [Prod.mk.injEq, decide_eq_decide]
      exact ⟨hlb x x' fun a ha => h a (List.mem_append_left _ ha),
        hlc x x' fun a ha => h a (List.mem_append_right _ ha)⟩)
  have hPx : ∀ x, tev P x = (decide (x ∈ b.1), decide (x ∈ c.1)) := fun x => congrFun hP x
  have hmap : ∀ g : Bool × Bool → Bool, tev (DTree.map g P) = fun x => g (tev P x) :=
    fun g => funext fun x => evalPat_map _ g P
  -- the pair leaf map agrees with the `or` leaf map off `b ∩ c`
  have hpair : ∀ R : Set (Fin d → ℝ), (∀ x ∈ R, ¬ (x ∈ b.1 ∧ x ∈ c.1)) →
      ∀ T : DTree (Fin d × ℝ) (Bool × Bool), (∀ x ∈ R, tev T x = tev P x) →
      rcf (fun p R => kBool κ y p.1 R + kBool κ y p.2 R) T R
        = rcf (fun p R => kBool κ y (p.1 || p.2) R) T R := by
    intro R hR T
    induction T generalizing R with
    | leaf p =>
      intro hT
      obtain ⟨β₁, β₂⟩ := p
      cases β₁ <;> cases β₂
      · simp [kBool]
      · simp [kBool]
      · simp [kBool]
      · -- both true: the region is empty
        have hemp : R = ∅ := Set.eq_empty_iff_forall_notMem.2 fun x hx => by
          have := (hT x hx).symm.trans (rfl : tev (leaf (true, true)) x = (true, true))
          rw [hPx] at this
          exact hR x hx (by simpa [eval, evalPat] using this)
        subst hemp
        simp [kBool, h0]
    | node a l r ihl ihr =>
      intro hT
      simp only [rcf_node]
      congr 1
      · refine ihl _ (fun x hx => hR x hx.1) fun x hx => ?_
        rw [← hT x hx.1]
        simp [eval, evalPat, (thresholdTest_eq_true_iff a x).2 hx.2]
      · refine ihr _ (fun x hx => hR x hx.1) fun x hx => ?_
        rw [← hT x hx.1]
        have : thresholdTest a x = false := by
          cases h' : thresholdTest a x
          · rfl
          · exact absurd ((thresholdTest_eq_true_iff a x).1 h') hx.2
        simp [eval, evalPat, this]
  have hdisj : ∀ x, ¬ (x ∈ b.1 ∧ x ∈ c.1) := fun x hx =>
    Set.disjoint_left.1 hbc hx.1 hx.2
  calc extMeasure κ y ⟨b.1 ∪ c.1, _⟩
      = rcf (kBool κ y) (DTree.map (fun p => p.1 || p.2) P) Set.univ :=
        extMeasure_eq hd hκ y _ _ (by rw [hmap]; funext x; simp [hPx])
    _ = rcf (fun p R => kBool κ y (p.1 || p.2) R) P Set.univ := rcf_map _ _ _ _
    _ = rcf (fun p R => kBool κ y p.1 R + kBool κ y p.2 R) P Set.univ :=
        (hpair _ (fun x _ => hdisj x) P (fun _ _ => rfl)).symm
    _ = rcf (fun p R => kBool κ y p.1 R) P Set.univ + rcf (fun p R => kBool κ y p.2 R) P Set.univ :=
        rcf_add (fun p R => kBool κ y p.1 R) (fun p R => kBool κ y p.2 R) P Set.univ
    _ = rcf (kBool κ y) (DTree.map Prod.fst P) Set.univ
          + rcf (kBool κ y) (DTree.map Prod.snd P) Set.univ := by
        rw [rcf_map, rcf_map]
    _ = extMeasure κ y b + extMeasure κ y c := by
        rw [← extMeasure_eq hd hκ y b _ (by rw [hmap]; funext x; simp [hPx]),
          ← extMeasure_eq hd hκ y c _ (by rw [hmap]; funext x; simp [hPx])]

end Extension

section Uniqueness

theorem FinAddB.empty {μ : threshAlg d → Z} (hμ : FinAddB μ) :
    μ ⟨∅, (threshAlg d).bot_mem⟩ = 0 := by
  have := hμ ⟨∅, (threshAlg d).bot_mem⟩ ⟨∅, (threshAlg d).bot_mem⟩ (by simp)
  simp only [Set.union_self] at this
  exact left_eq_add.1 this

/-- Leaf map of `μ` on Boolean leaves. -/
def kMeas (μ : threshAlg d → Z) : Bool → Set (Fin d → ℝ) → Z :=
  fun β R => if β then (if h : R ∈ threshAlg d then μ ⟨R, h⟩ else 0) else 0

/-- For finitely additive `μ`, the RCF of a Boolean tree integrates its indicator. -/
theorem rcf_kMeas {μ : threshAlg d → Z} (hμ : FinAddB μ) (t : DTree (Fin d × ℝ) Bool) :
    ∀ (R : Set (Fin d → ℝ)) (hR : R ∈ threshAlg d),
      rcf (kMeas μ) t R = μ ⟨R ∩ tev t ⁻¹' {true},
        (threshAlg d).infClosed hR ((tev_mem_stepFns t).2 true)⟩ := by
  induction t with
  | leaf β =>
    intro R hR
    cases β
    · simp only [rcf_leaf, kMeas, Bool.false_eq_true, ↓reduceIte]
      rw [← hμ.empty]
      congr 1
      apply Subtype.ext
      ext x; simp [eval, evalPat]
    · simp only [rcf_leaf, kMeas, ↓reduceIte]
      rw [dite_eq_left hR]
      congr 1
      apply Subtype.ext
      ext x; simp [eval, evalPat]
  | node a l r ihl ihr =>
    intro R hR
    have hH := halfSpace_mem (d := d) a
    have h1 : R ∩ halfSpace a ∈ threshAlg d := (threshAlg d).infClosed hR hH
    have h2 : R ∩ (halfSpace a)ᶜ ∈ threshAlg d :=
      (threshAlg d).infClosed hR ((threshAlg d).compl_mem hH)
    rw [rcf_node, ihl _ h1, ihr _ h2]
    rw [← hμ _ _ (by
      rw [Set.disjoint_left]
      rintro x ⟨⟨_, hx⟩, _⟩ ⟨⟨_, hx'⟩, _⟩
      exact hx' hx)]
    congr 1
    apply Subtype.ext
    simp only
    rw [tev_preimage_node]
    ext x
    simp only [Set.mem_union, Set.mem_inter_iff, Set.mem_compl_iff]
    tauto

/-- Two finitely additive functions on `B` agreeing on `𝓚` are equal. -/
theorem finAddB_ext {μ μ' : threshAlg d → Z} (hμ : FinAddB μ) (hμ' : FinAddB μ')
    (h : ∀ R (hR : R ∈ boxes d), μ ⟨R, boxes_subset hR⟩ = μ' ⟨R, boxes_subset hR⟩) : μ = μ' := by
  funext b
  have hk : ∀ β, ∀ R ∈ boxes d, kMeas μ β R = kMeas μ' β R := by
    intro β R hR
    cases β
    · rfl
    · simp only [kMeas, ite_true, dite_eq_left (boxes_subset hR)]
      exact h R hR
  have := rcf_congr_on_boxes hk (indTree b) Set.univ univ_mem_boxes
  rw [rcf_kMeas hμ _ Set.univ (threshAlg d).top_mem,
    rcf_kMeas hμ' _ Set.univ (threshAlg d).top_mem] at this
  have e : (⟨Set.univ ∩ tev (indTree b) ⁻¹' {true}, (threshAlg d).infClosed (threshAlg d).top_mem
      ((tev_mem_stepFns (indTree b)).2 true)⟩ : threshAlg d) = b := by
    apply Subtype.ext
    ext x
    simp [tev_indTree]
  rwa [e] at this

end Uniqueness

/-- **Paper Theorem 5.3, second equivalence.** Split additivity on `𝓚` holds iff each `κ(y,·)`
extends uniquely to a finitely additive function on `B`. -/
theorem splitAdd_iff_existsUnique_ext (hd : 0 < d) (κ₀ : Y → boxes d → Z) :
    SplitAdd κ₀ ↔ ∀ y, ∃! μ : threshAlg d → Z,
      FinAddB μ ∧ ∀ R : boxes d, μ ⟨R.1, boxes_subset R.2⟩ = κ₀ y R := by
  constructor
  · intro h y
    have hK := splitAddK_extK h
    refine ⟨extMeasure (extK κ₀) y, ⟨extMeasure_add hd hK y, fun R => ?_⟩, ?_⟩
    · rw [extMeasure_box hd hK y R.2]
      simp [extK, R.2]
    · rintro μ ⟨hμ, hμR⟩
      exact finAddB_ext hμ (extMeasure_add hd hK y) fun R hR => by
        rw [hμR ⟨R, hR⟩, extMeasure_box hd hK y hR]
        simp [extK, hR]
  · intro h y R a
    obtain ⟨μ, ⟨hμ, hμR⟩, -⟩ := h y
    rw [← hμR R, ← hμR ⟨_, inter_halfSpace_mem R.2 a⟩, ← hμR ⟨_, inter_compl_halfSpace_mem R.2 a⟩,
      ← hμ]
    · congr 1
      apply Subtype.ext
      simp [Set.inter_union_compl]
    · rw [Set.disjoint_left]
      rintro x ⟨_, hx⟩ ⟨_, hx'⟩
      exact hx' hx

/-- For `d = 0` the second equivalence fails: there are no tests, so split additivity is vacuous,
but `∅ ∈ 𝓚` and a non-zero value on `∅` has no finitely additive extension. The paper assumes
`d ≥ 1`. -/
theorem not_ext_of_dim_zero :
    SplitAdd (fun (_ : Unit) (_ : boxes 0) => (1 : ℤ)) ∧
      ¬ ∃ μ : threshAlg 0 → ℤ, FinAddB μ ∧
        ∀ R : boxes 0, μ ⟨R.1, boxes_subset R.2⟩ = 1 := by
  refine ⟨fun _ _ a => a.1.elim0, ?_⟩
  rintro ⟨μ, hμ, hμR⟩
  have h1 := hμR ⟨∅, empty_mem_boxes⟩
  rw [hμ.empty] at h1
  exact absurd h1 (by norm_num)

end ForestInput

end
