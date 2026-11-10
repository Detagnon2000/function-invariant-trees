/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.StonePoints
import Mathlib.Order.PrimeSeparator

/-!
# `B`-sets, germs and stalks (paper Def. 4.2, Lemma A.1)

* `BSet d X`: a `B`-set structure on `X` (paper Def. 4.2, after Bergman and Garner), with operations
  `b(−,−)` indexed by `b ∈ B` (the Boolean algebra `threshAlg d`, used as a type) and axioms
  (1)–(6).
* The facts cited from Garner Prop. 3.2 in App. A are proved here from the axioms. Each `≡_b` is an
  equivalence relation (`equiv_symm`, `equiv_trans`). `x ≡_b y`, `c ≤ b` give `x ≡_c y`
  (`equiv_mono`). `≡_1` is equality (`ax4`). `x ≡_b y`, `x ≡_c y` give `x ≡_{b∨c} y`
  (`equiv_sup`).
* `germ p`: `x ≡_p y`; `Stalk p` is `X/≡_p`. Lemma A.1(a): `germ_equivalence`. Lemma A.1(b):
  `germ_op_of_mem`, `germ_op_of_not_mem`. Lemma A.1(c): `eq_of_forall_germ`. Compactness of
  `S(B)` is replaced by the prime ideal theorem for distributive lattices
  (`DistribLattice.prime_ideal_of_disjoint_filter_ideal`, Mathlib; it uses Zorn's lemma).
* `germ_fold`: in a `B`-set, the fold with node maps `H_a(−,−)` has germ `[env(ev_p t)]_p` at `p`
  (the induction of Theorem 4.6(iii)). `fold_invariant`: such folds are `~`-invariant (the converse
  of Theorem 4.6).
* `ext_of_halfSpace`: a `B`-set structure is determined by the operations `H_a(−,−)`.
-/

noncomputable section

namespace ForestInput

open DTree

variable {d : ℕ}

/-- A `B`-set (paper Def. 4.2). -/
@[ext]
structure BSet (d : ℕ) (X : Type*) where
  /-- The operation `b(−,−)`. -/
  op : threshAlg d → X → X → X
  ax1 : ∀ b x, op b x x = x
  ax2 : ∀ b x y z, op b (op b x y) z = op b x z
  ax3 : ∀ b x y z, op b x (op b y z) = op b x z
  ax4 : ∀ x y, op ⊤ x y = x
  ax5 : ∀ b x y, op bᶜ x y = op b y x
  ax6 : ∀ b c x y, op (b ⊓ c) x y = op b (op c x y) y

/-- The half-space `H_a` as an element of `B`. -/
def hB (a : Fin d × ℝ) : threshAlg d := ⟨halfSpace a, halfSpace_mem a⟩

namespace BSet

variable {X : Type*} (S : BSet d X)

/-! ### Garner, Prop. 3.2 -/

theorem op_bot (x y : X) : S.op ⊥ x y = y := by
  rw [← compl_top, S.ax5, S.ax4]

theorem op_sup (b c : threshAlg d) (x y : X) : S.op (b ⊔ c) x y = S.op b x (S.op c x y) := by
  rw [show b ⊔ c = (bᶜ ⊓ cᶜ)ᶜ by simp, S.ax5, S.ax6, S.ax5, S.ax5]

variable {S}

theorem equiv_symm {b : threshAlg d} {x y : X} (h : S.op b x y = y) : S.op b y x = x := by
  calc S.op b y x = S.op b (S.op b x y) x := by rw [h]
    _ = x := by rw [S.ax2, S.ax1]

theorem equiv_trans {b : threshAlg d} {x y z : X} (h₁ : S.op b x y = y) (h₂ : S.op b y z = z) :
    S.op b x z = z := by
  calc S.op b x z = S.op b (S.op b x y) z := by rw [S.ax2]
    _ = S.op b y z := by rw [h₁]
    _ = z := h₂

theorem equiv_mono {b c : threshAlg d} (hcb : c ≤ b) {x y : X} (h : S.op b x y = y) :
    S.op c x y = y := by
  rw [← inf_eq_left.2 hcb, S.ax6, h, S.ax1]

theorem equiv_sup {b c : threshAlg d} {x y : X} (hb : S.op b x y = y) (hc : S.op c x y = y) :
    S.op (b ⊔ c) x y = y := by
  rw [S.op_sup, hc, hb]

/-! ### Germs and stalks (Lemma A.1) -/

variable (S)

/-- `x ≡_p y`: `x ≡_b y` for some `b ∈ p`. -/
def germ (p : StonePt d) (x y : X) : Prop :=
  ∃ b : threshAlg d, b.1 ∈ p.carrier ∧ S.op b x y = y

/-- **Lemma A.1(a).** -/
theorem germ_equivalence (p : StonePt d) : Equivalence (S.germ p) where
  refl x := ⟨⊤, p.univ_mem, S.ax1 ⊤ x⟩
  symm := fun ⟨b, hb, h⟩ => ⟨b, hb, equiv_symm h⟩
  trans := fun ⟨b, hb, h⟩ ⟨c, hc, h'⟩ =>
    ⟨b ⊓ c, p.inter_mem _ _ hb hc,
      equiv_trans (equiv_mono inf_le_left h) (equiv_mono inf_le_right h')⟩

/-- The setoid `≡_p`. -/
def setoid (p : StonePt d) : Setoid X := ⟨S.germ p, S.germ_equivalence p⟩

/-- The stalk `X_p = X/≡_p`. -/
abbrev Stalk (p : StonePt d) := Quotient (S.setoid p)

/-- The germ `[x]_p`. -/
def germOf (p : StonePt d) (x : X) : S.Stalk p := Quotient.mk (S.setoid p) x

theorem germOf_eq_iff (p : StonePt d) (x y : X) : S.germOf p x = S.germOf p y ↔ S.germ p x y :=
  Quotient.eq (r := S.setoid p)

theorem compl_mem_iff' (p : StonePt d) (b : threshAlg d) :
    (bᶜ : threshAlg d).1 ∈ p.carrier ↔ b.1 ∉ p.carrier :=
  p.compl_mem_iff b.2

/-- **Lemma A.1(b)**, `b ∈ p`: `[b(u,v)]_p = [u]_p`. -/
theorem germ_op_of_mem {p : StonePt d} {b : threshAlg d} (hb : b.1 ∈ p.carrier) (u v : X) :
    S.germ p (S.op b u v) u :=
  ⟨b, hb, by rw [S.ax2, S.ax1]⟩

/-- **Lemma A.1(b)**, `b ∉ p`: `[b(u,v)]_p = [v]_p`. -/
theorem germ_op_of_not_mem {p : StonePt d} {b : threshAlg d} (hb : b.1 ∉ p.carrier) (u v : X) :
    S.germ p (S.op b u v) v :=
  ⟨bᶜ, (compl_mem_iff' p b).2 hb, by rw [S.ax5, S.ax3, S.ax1]⟩

/-- **Lemma A.1(c)** (separation). If `x ≡_p y` at every point, then `x = y`. -/
theorem eq_of_forall_germ {x y : X} (h : ∀ p : StonePt d, S.germ p x y) : x = y := by
  by_contra hxy
  -- the ideal `{b | x ≡_b y}`
  let I : Order.Ideal (threshAlg d) :=
    { carrier := {b | S.op b x y = y}
      lower' := fun _ _ hcb hb => equiv_mono hcb hb
      nonempty' := ⟨⊥, S.op_bot x y⟩
      directed' := fun b hb c hc => ⟨b ⊔ c, equiv_sup hb hc, le_sup_left, le_sup_right⟩ }
  have htopI : (⊤ : threshAlg d) ∉ I := fun h' => hxy (by
    have : S.op ⊤ x y = y := h'
    rwa [S.ax4] at this)
  let F : Order.PFilter (threshAlg d) := Order.PFilter.principal ⊤
  have hFI : Disjoint (F : Set (threshAlg d)) (I : Set (threshAlg d)) := by
    rw [Set.disjoint_left]
    intro b hbF hbI
    have : b = ⊤ := top_le_iff.1 (Order.PFilter.mem_principal.1 hbF)
    exact htopI (this ▸ hbI)
  obtain ⟨J, hJ, hIJ, hFJ⟩ := DistribLattice.prime_ideal_of_disjoint_filter_ideal hFI
  have htopJ : (⊤ : threshAlg d) ∉ J := fun h' =>
    Set.disjoint_left.1 hFJ (Order.PFilter.mem_principal.2 le_rfl) h'
  -- the ultrafilter `B ∖ J`
  let p : StonePt d :=
    { carrier := {s | ∃ hs : s ∈ threshAlg d, (⟨s, hs⟩ : threshAlg d) ∉ J}
      subset := fun _ ⟨hs, _⟩ => hs
      univ_mem := ⟨(threshAlg d).top_mem, htopJ⟩
      empty_not_mem := fun ⟨_, h'⟩ => h' (J.bot_mem)
      inter_mem := fun s t ⟨hs, hsJ⟩ ⟨ht, htJ⟩ =>
        ⟨(threshAlg d).infClosed hs ht, fun h' => (hJ.mem_or_mem (x := ⟨s, hs⟩) (y := ⟨t, ht⟩)
          h').elim hsJ htJ⟩
      mono := fun s t ⟨hs, hsJ⟩ ht hst =>
        ⟨ht, fun h' => hsJ (J.lower (show (⟨s, hs⟩ : threshAlg d) ≤ ⟨t, ht⟩ from hst) h')⟩
      mem_or_compl_mem := fun s hs => by
        by_contra hno
        simp only [Set.mem_ofPred_eq, not_or, not_exists, not_not] at hno
        have h1 := hno.1 hs
        have h2 := hno.2 ((threshAlg d).compl_mem hs)
        apply htopJ
        have : (⟨s, hs⟩ : threshAlg d) ⊔ (⟨s, hs⟩ : threshAlg d)ᶜ ∈ J := J.sup_mem h1 h2
        rwa [sup_compl_eq_top] at this }
  obtain ⟨b, hbp, hb⟩ := h p
  obtain ⟨_, hbJ⟩ := hbp
  exact hbJ (hIJ hb)

/-! ### Folds in a `B`-set -/

/-- **Theorem 4.6(iii), generic.** In a `B`-set, the fold with leaf map `env` and node maps
`H_a(−,−)` has germ `[env(ev_p t)]_p` at every point `p`. -/
theorem germ_fold {V : Type*} (env : V → X) (p : StonePt d) (t : DTree (Fin d × ℝ) V) :
    S.germ p (fold env (fun a => S.op (hB a)) t) (env (evAt p t)) := by
  induction t with
  | leaf v => exact (S.germ_equivalence p).refl _
  | node a l r ihl ihr =>
    rw [evAt_node]
    change S.germ p (S.op (hB a) (fold env _ l) (fold env _ r)) _
    by_cases h : halfSpace a ∈ p.carrier
    · rw [ite_eq_left h]
      exact (S.germ_equivalence p).trans (S.germ_op_of_mem h _ _) ihl
    · rw [ite_eq_right h]
      exact (S.germ_equivalence p).trans (S.germ_op_of_not_mem h _ _) ihr

/-- **Converse of Theorem 4.6.** Any `B`-set with any leaf map gives a `~`-invariant fold. -/
theorem fold_invariant {Y : Type*} (c : Y → X) {t t' : DTree (Fin d × ℝ) Y}
    (h : FunEquiv thresholdTest t t') :
    fold c (fun a => S.op (hB a)) t = fold c (fun a => S.op (hB a)) t' := by
  apply S.eq_of_forall_germ
  intro p
  have h1 := S.germ_fold c p t
  have h2 := S.germ_fold c p t'
  rw [evAt_congr p (t := t) (t' := t') h] at h1
  exact (S.germ_equivalence p).trans h1 ((S.germ_equivalence p).symm h2)

/-- A `B`-set structure is determined by its operations `H_a(−,−)`. -/
theorem ext_of_halfSpace {S T : BSet d X} (h : ∀ a, S.op (hB a) = T.op (hB a)) : S = T := by
  have key : ∀ s (hs : s ∈ threshAlg d), S.op ⟨s, hs⟩ = T.op ⟨s, hs⟩ := by
    intro s hs
    induction hs using BooleanSubalgebra.closure_bot_sup_induction with
    | mem s hs =>
      obtain ⟨a, rfl⟩ := hs
      exact h a
    | bot =>
      funext x y
      exact (S.op_bot x y).trans (T.op_bot x y).symm
    | sup s hs t ht ihs iht =>
      have e : (⟨s ⊔ t, (threshAlg d).supClosed hs ht⟩ : threshAlg d) = ⟨s, hs⟩ ⊔ ⟨t, ht⟩ := rfl
      funext x y
      rw [e, S.op_sup, T.op_sup, ihs, iht]
    | compl s hs ih =>
      have e : (⟨sᶜ, (threshAlg d).compl_mem hs⟩ : threshAlg d) = (⟨s, hs⟩ : threshAlg d)ᶜ := rfl
      funext x y
      rw [e, S.ax5, T.ax5, ih]
  ext b x y
  rw [key b.1 b.2]

end BSet

end ForestInput

end
