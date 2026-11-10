/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.BSet
import ForestInput.RegionConverse

/-!
# Stone-space factorization (paper Theorem 4.6, `thm:germs`)

*Let `⦇c,α⦈` be `~`-invariant with image `W`. Then:
(i) `W` is closed under the `α_a` and carries a unique `B`-set structure with
`H_a(−,−) = α_a|_W`;
(ii) the map `W → Π_{p ∈ S(B)} W_p` is injective;
(iii) `[⦇c,α⦈ t]_p = [c(ev_p t)]_p` for all `t` and `p`.
Hence `⦇c,α⦈ t` is the unique `w ∈ W` with `[w]_p = [c(ev_p t)]_p` for every `p`. Conversely, any
`B`-set with any leaf map gives an invariant fold; and for `|Y| ≥ 2`, an algebra satisfies every
node identity of the semantic algebra iff its node maps extend to a (unique) `B`-set structure.*

**Node terms** in variables `V` are trees `DTree (Fin d × ℝ) V` whose leaves are variables.
- Evaluation in an algebra `(M, α)` under an assignment `env : V → M` is `fold env α`.
- Evaluation in the semantic algebra `Y[B]` is `semEval`. Its node map is `H_a(f,g)` (`f` on `H_a`,
  `g` off `H_a`), and assignments take values in step functions.
- An identity is a pair of terms in the variables `ℕ` (`HoldsIn`, `HoldsSem`).

**Boolean operations as contexts** (paper Lemma A.3). For `b ∈ B`, the context is the Boolean tree
`indTree b`, which computes `1_b` (from `RegionConverse.lean`).
- `bterm b T₁ T₂` substitutes `T₁` for `true` and `T₂` for `false`.
- Its semantics is `b(ev T₁, ev T₂)` (`tev_bterm`).
- In `(M, α)` this gives `opOf α b x y`.

The operation of `B` on `W` is `opOf α` restricted to `W`. Invariance of the fold makes every
`B`-set axiom hold on `W`, because both sides are folds of functionally equivalent trees.
-/

noncomputable section

namespace ForestInput

open DTree
open Classical

variable {d : ℕ}

/-! ### Substitution and node terms -/

namespace DTree

variable {A V Y B : Type*}

/-- Substitution of trees for the leaves (variables) of a term. -/
def bind : DTree A V → (V → DTree A Y) → DTree A Y
  | leaf v, σ => σ v
  | node a l r, σ => node a (bind l σ) (bind r σ)

theorem fold_bind (c : Y → B) (α : A → B → B → B) (t : DTree A V) (σ : V → DTree A Y) :
    fold c α (bind t σ) = fold (fun v => fold c α (σ v)) α t := by
  induction t with
  | leaf v => rfl
  | node a l r ihl ihr => simp only [bind, fold, ihl, ihr]

theorem evalPat_bind (s : A → Bool) (t : DTree A V) (σ : V → DTree A Y) :
    evalPat s (bind t σ) = evalPat s (σ (evalPat s t)) := by
  induction t with
  | leaf v => rfl
  | node a l r ihl ihr => cases h : s a <;> simp [bind, evalPat, h, ihl, ihr]

end DTree

variable {Y M : Type*}

theorem funEquiv_of {t t' : DTree (Fin d × ℝ) Y} (h : ∀ x, tev t x = tev t' x) :
    FunEquiv thresholdTest t t' := funext h

theorem tev_bind {V : Type*} (t : DTree (Fin d × ℝ) V) (σ : V → DTree (Fin d × ℝ) Y)
    (x : Fin d → ℝ) : tev (DTree.bind t σ) x = tev (σ (tev t x)) x :=
  DTree.evalPat_bind _ t σ

/-- The context for `b ∈ B` applied to two trees: `b(T₁, T₂)`. -/
def bterm (b : threshAlg d) (T₁ T₂ : DTree (Fin d × ℝ) Y) : DTree (Fin d × ℝ) Y :=
  DTree.bind (indTree b) fun β => if β then T₁ else T₂

theorem tev_bterm (b : threshAlg d) (T₁ T₂ : DTree (Fin d × ℝ) Y) (x : Fin d → ℝ) :
    tev (bterm b T₁ T₂) x = if x ∈ b.1 then tev T₁ x else tev T₂ x := by
  rw [bterm, tev_bind, tev_indTree]
  by_cases hx : x ∈ b.1 <;> simp [hx]

/-- The operation `b(−,−)` induced on an algebra by the context of `b`. -/
def opOf (α : Fin d × ℝ → M → M → M) (b : threshAlg d) (x y : M) : M :=
  fold (fun β : Bool => if β then x else y) α (indTree b)

theorem fold_bterm {V : Type*} (env : V → M) (α : Fin d × ℝ → M → M → M) (b : threshAlg d)
    (T₁ T₂ : DTree (Fin d × ℝ) V) :
    fold env α (bterm b T₁ T₂) = opOf α b (fold env α T₁) (fold env α T₂) := by
  rw [bterm, DTree.fold_bind, opOf]
  congr 1
  funext β
  cases β <;> rfl

/-- Evaluation of a term in the semantic algebra: node map `H_a(f,g)`. -/
def semEval {V : Type*} (env : V → (Fin d → ℝ) → Y) (s : DTree (Fin d × ℝ) V) :
    (Fin d → ℝ) → Y :=
  fold env (fun a f g x => if thresholdTest a x then f x else g x) s

/-- In the semantic algebra a term selects, at each point, the variable its tree evaluates to. -/
theorem semEval_apply {V : Type*} (env : V → (Fin d → ℝ) → Y) (s : DTree (Fin d × ℝ) V)
    (x : Fin d → ℝ) : semEval env s x = env (tev s x) x := by
  induction s with
  | leaf v => rfl
  | node a l r ihl ihr =>
    change (if thresholdTest a x then semEval env l x else semEval env r x) = _
    rw [ihl, ihr]
    cases h : thresholdTest a x <;> simp [eval, evalPat, h]

/-- A node identity `s = s'` (variables `ℕ`) holds in the algebra `(M, α)`. -/
def HoldsIn (α : Fin d × ℝ → M → M → M) (s s' : DTree (Fin d × ℝ) ℕ) : Prop :=
  ∀ env : ℕ → M, fold env α s = fold env α s'

variable (Y) in
/-- A node identity holds in the semantic algebra `Y[B]` (assignments in step functions). -/
def HoldsSem (s s' : DTree (Fin d × ℝ) ℕ) : Prop :=
  ∀ env : ℕ → (Fin d → ℝ) → Y, (∀ v, env v ∈ stepFns d Y) → semEval env s = semEval env s'

theorem holdsSem_of_tev {s s' : DTree (Fin d × ℝ) ℕ} (h : tev s = tev s') : HoldsSem Y s s' :=
  fun env _ => funext fun x => by rw [semEval_apply, semEval_apply, h]

/-! ### The `B`-set structure on the image -/

section Image

variable {c : Y → M} {α : Fin d × ℝ → M → M → M}

/-- The image `W` of the fold. -/
abbrev Img (c : Y → M) (α : Fin d × ℝ → M → M → M) : Set M := Set.range (fold c α)

/-- The image of a tree, as an element of `W`. -/
def mkW (c : Y → M) (α : Fin d × ℝ → M → M → M) (t : DTree (Fin d × ℝ) Y) : Img c α :=
  ⟨fold c α t, t, rfl⟩

theorem opOf_mkW (b : threshAlg d) (t t' : DTree (Fin d × ℝ) Y) :
    opOf α b (fold c α t) (fold c α t') = fold c α (bterm b t t') := by
  rw [bterm, DTree.fold_bind, opOf]
  congr 1
  funext β
  cases β <;> rfl

theorem opOf_mem (b : threshAlg d) (w w' : Img c α) : opOf α b w.1 w'.1 ∈ Img c α := by
  obtain ⟨_, t, rfl⟩ := w
  obtain ⟨_, t', rfl⟩ := w'
  exact ⟨bterm b t t', (opOf_mkW b t t').symm⟩

variable (hinv : ∀ t t', FunEquiv thresholdTest t t' → fold c α t = fold c α t')
include hinv

theorem mkW_eq {t t' : DTree (Fin d × ℝ) Y} (h : tev t = tev t') : mkW c α t = mkW c α t' :=
  Subtype.ext (hinv t t' h)

/-- The `B`-set structure on `W` (paper Theorem 4.6(i), existence). -/
def bsetW : BSet d (Img c α) where
  op b w w' := ⟨opOf α b w.1 w'.1, opOf_mem b w w'⟩
  ax1 := by
    rintro b ⟨_, t, rfl⟩
    apply Subtype.ext
    change opOf α b (fold c α t) (fold c α t) = fold c α t
    rw [opOf_mkW]
    exact hinv _ _ (funEquiv_of fun x => by rw [tev_bterm]; (try split_ifs) <;> (try rfl))
  ax2 := by
    rintro b ⟨_, t₁, rfl⟩ ⟨_, t₂, rfl⟩ ⟨_, t₃, rfl⟩
    apply Subtype.ext
    change opOf α b (opOf α b (fold c α t₁) (fold c α t₂)) (fold c α t₃)
      = opOf α b (fold c α t₁) (fold c α t₃)
    rw [opOf_mkW, opOf_mkW, opOf_mkW]
    exact hinv _ _ (funEquiv_of fun x => by simp only [tev_bterm]; (try split_ifs) <;> (try rfl))
  ax3 := by
    rintro b ⟨_, t₁, rfl⟩ ⟨_, t₂, rfl⟩ ⟨_, t₃, rfl⟩
    apply Subtype.ext
    change opOf α b (fold c α t₁) (opOf α b (fold c α t₂) (fold c α t₃))
      = opOf α b (fold c α t₁) (fold c α t₃)
    rw [opOf_mkW, opOf_mkW, opOf_mkW]
    exact hinv _ _ (funEquiv_of fun x => by simp only [tev_bterm]; (try split_ifs) <;> (try rfl))
  ax4 := by
    rintro ⟨_, t₁, rfl⟩ ⟨_, t₂, rfl⟩
    apply Subtype.ext
    change opOf α ⊤ (fold c α t₁) (fold c α t₂) = fold c α t₁
    rw [opOf_mkW]
    exact hinv _ _ (funEquiv_of fun x => by
      rw [tev_bterm, ite_eq_left (show x ∈ (⊤ : threshAlg d).1 from Set.mem_univ x)])
  ax5 := by
    rintro b ⟨_, t₁, rfl⟩ ⟨_, t₂, rfl⟩
    apply Subtype.ext
    change opOf α bᶜ (fold c α t₁) (fold c α t₂) = opOf α b (fold c α t₂) (fold c α t₁)
    rw [opOf_mkW, opOf_mkW]
    exact hinv _ _ (funEquiv_of fun x => by
      simp only [tev_bterm, BooleanSubalgebra.val_compl, Set.mem_compl_iff]
      (try split_ifs) <;> (try rfl))
  ax6 := by
    rintro b b' ⟨_, t₁, rfl⟩ ⟨_, t₂, rfl⟩
    apply Subtype.ext
    change opOf α (b ⊓ b') (fold c α t₁) (fold c α t₂)
      = opOf α b (opOf α b' (fold c α t₁) (fold c α t₂)) (fold c α t₂)
    rw [opOf_mkW, opOf_mkW, opOf_mkW]
    exact hinv _ _ (funEquiv_of fun x => by
      simp only [tev_bterm]
      by_cases h1 : x ∈ b.1 <;> by_cases h2 : x ∈ b'.1 <;> simp [h1, h2])

theorem bsetW_op (b : threshAlg d) (w w' : Img c α) :
    ((bsetW hinv).op b w w' : M) = opOf α b w.1 w'.1 := rfl

/-- `H_a(−,−) = α_a|_W`. -/
theorem bsetW_halfSpace (a : Fin d × ℝ) (w w' : Img c α) :
    ((bsetW hinv).op (hB a) w w' : M) = α a w.1 w'.1 := by
  obtain ⟨_, t, rfl⟩ := w
  obtain ⟨_, t', rfl⟩ := w'
  rw [bsetW_op]
  change opOf α (hB a) (fold c α t) (fold c α t') = fold c α (node a t t')
  rw [opOf_mkW]
  refine hinv _ _ (funEquiv_of fun x => ?_)
  rw [tev_bterm]
  change _ = (if thresholdTest a x then tev t x else tev t' x)
  have hm : x ∈ (hB a).1 ↔ thresholdTest a x = true := (thresholdTest_eq_true_iff a x).symm
  by_cases h : thresholdTest a x = true
  · rw [ite_eq_left (hm.2 h), ite_eq_left h]
  · rw [ite_eq_right (fun hx => h (hm.1 hx)), ite_eq_right h]

theorem fold_eq_mkW (t : DTree (Fin d × ℝ) Y) :
    fold (fun y => mkW c α (leaf y)) (fun a => (bsetW hinv).op (hB a)) t = mkW c α t := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr =>
    change (bsetW hinv).op (hB a) (fold _ _ l) (fold _ _ r) = _
    rw [ihl, ihr]
    apply Subtype.ext
    rw [bsetW_halfSpace]
    rfl

/-- **Paper Theorem 4.6(i).** `W` is closed under the `α_a`, and carries a unique `B`-set structure
with `H_a(−,−) = α_a|_W`. -/
theorem thm_4_6_i :
    (∀ a, ∀ w ∈ Img c α, ∀ w' ∈ Img c α, α a w w' ∈ Img c α) ∧
    ∃! S : BSet d (Img c α), ∀ a (w w' : Img c α), (S.op (hB a) w w' : M) = α a w.1 w'.1 := by
  refine ⟨?_, bsetW hinv, bsetW_halfSpace hinv, fun S hS => ?_⟩
  · rintro a _ ⟨t, rfl⟩ _ ⟨t', rfl⟩
    exact ⟨node a t t', rfl⟩
  · apply BSet.ext_of_halfSpace
    intro a
    funext w w'
    apply Subtype.ext
    rw [hS, bsetW_halfSpace]

/-- **Paper Theorem 4.6(ii).** `W → Π_p W_p` is injective. -/
theorem thm_4_6_ii :
    Function.Injective fun w : Img c α => fun p : StonePt d => (bsetW hinv).germOf p w := by
  intro w w' h
  apply (bsetW hinv).eq_of_forall_germ
  intro p
  exact ((bsetW hinv).germOf_eq_iff p w w').1 (congrFun h p)

/-- **Paper Theorem 4.6(iii).** `[⦇c,α⦈ t]_p = [c(ev_p t)]_p` in `W_p`. -/
theorem thm_4_6_iii (t : DTree (Fin d × ℝ) Y) (p : StonePt d) :
    (bsetW hinv).germOf p (mkW c α t) = (bsetW hinv).germOf p (mkW c α (leaf (evAt p t))) := by
  rw [BSet.germOf_eq_iff]
  have := (bsetW hinv).germ_fold (fun y => mkW c α (leaf y)) p t
  rwa [fold_eq_mkW] at this

/-- **Paper Theorem 4.6, "Hence".** `⦇c,α⦈ t` is the unique `w ∈ W` with `[w]_p = [c(ev_p t)]_p`
for every `p`. -/
theorem thm_4_6_unique (t : DTree (Fin d × ℝ) Y) (w : Img c α) :
    (∀ p, (bsetW hinv).germOf p w = (bsetW hinv).germOf p (mkW c α (leaf (evAt p t)))) ↔
      w.1 = fold c α t := by
  constructor
  · intro h
    have : w = mkW c α t :=
      thm_4_6_ii hinv (funext fun p => (h p).trans (thm_4_6_iii hinv t p).symm)
    rw [this]; rfl
  · intro h p
    have : w = mkW c α t := Subtype.ext h
    rw [this]
    exact thm_4_6_iii hinv t p

end Image

/-- **Paper Theorem 4.6, converse.** Any `B`-set with any leaf map gives an invariant fold. -/
theorem thm_4_6_converse (S : BSet d M) (c : Y → M) (t t' : DTree (Fin d × ℝ) Y)
    (h : FunEquiv thresholdTest t t') :
    fold c (fun a => S.op (hB a)) t = fold c (fun a => S.op (hB a)) t' :=
  S.fold_invariant c h

/-! ### Identities -/

section Identities

variable {α : Fin d × ℝ → M → M → M}

/-- Terms in the variables `ℕ` used to state the `B`-set axioms. -/
abbrev var (n : ℕ) : DTree (Fin d × ℝ) ℕ := leaf n

/-- An assignment of three values. -/
def env3 (x y z : M) : ℕ → M := fun n => if n = 0 then x else if n = 1 then y else z

/-- If `(M, α)` satisfies every node identity of `Y[B]`, then `opOf α` is a `B`-set structure
extending `α`. -/
def bsetOfIdentities (hid : ∀ s s', HoldsSem Y s s' → HoldsIn α s s') : BSet d M where
  op := opOf α
  ax1 b x := by
    have := hid (bterm b (var 0) (var 0)) (var 0) (holdsSem_of_tev (funext fun x' => by
      rw [tev_bterm]; (try split_ifs) <;> (try rfl))) (env3 x x x)
    simpa [fold_bterm, env3, DTree.fold] using this
  ax2 b x y z := by
    have := hid (bterm b (bterm b (var 0) (var 1)) (var 2)) (bterm b (var 0) (var 2))
      (holdsSem_of_tev (funext fun x' => by simp only [tev_bterm]; (try split_ifs) <;> (try rfl)))
      (env3 x y z)
    simpa [fold_bterm, env3, DTree.fold] using this
  ax3 b x y z := by
    have := hid (bterm b (var 0) (bterm b (var 1) (var 2))) (bterm b (var 0) (var 2))
      (holdsSem_of_tev (funext fun x' => by simp only [tev_bterm]; (try split_ifs) <;> (try rfl)))
      (env3 x y z)
    simpa [fold_bterm, env3, DTree.fold] using this
  ax4 x y := by
    have := hid (bterm ⊤ (var 0) (var 1)) (var 0)
      (holdsSem_of_tev (funext fun x' => by
        rw [tev_bterm, ite_eq_left (show x' ∈ (⊤ : threshAlg d).1 from Set.mem_univ x')]))
      (env3 x y x)
    simpa [fold_bterm, env3, DTree.fold] using this
  ax5 b x y := by
    have := hid (bterm bᶜ (var 0) (var 1)) (bterm b (var 1) (var 0))
      (holdsSem_of_tev (funext fun x' => by
        simp only [tev_bterm, BooleanSubalgebra.val_compl, Set.mem_compl_iff]
        (try split_ifs) <;> (try rfl)))
      (env3 x y x)
    simpa [fold_bterm, env3, DTree.fold] using this
  ax6 b b' x y := by
    have := hid (bterm (b ⊓ b') (var 0) (var 1)) (bterm b (bterm b' (var 0) (var 1)) (var 1))
      (holdsSem_of_tev (funext fun x' => by
        simp only [tev_bterm]
        by_cases h1 : x' ∈ b.1 <;> by_cases h2 : x' ∈ b'.1 <;> simp [h1, h2]))
      (env3 x y x)
    simpa [fold_bterm, env3, DTree.fold] using this

theorem bsetOfIdentities_halfSpace (hid : ∀ s s', HoldsSem Y s s' → HoldsIn α s s')
    (a : Fin d × ℝ) : (bsetOfIdentities hid).op (hB a) = α a := by
  funext x y
  have := hid (bterm (hB a) (var 0) (var 1)) (node a (var 0) (var 1))
    (holdsSem_of_tev (funext fun x' => by
      rw [tev_bterm]
      change _ = (if thresholdTest a x' then _ else _)
      have hm : x' ∈ (hB a).1 ↔ thresholdTest a x' = true := (thresholdTest_eq_true_iff a x').symm
      by_cases h : thresholdTest a x' = true
      · rw [ite_eq_left (hm.2 h), ite_eq_left h]; rfl
      · rw [ite_eq_right (fun hx => h (hm.1 hx)), ite_eq_right h]; rfl))
    (env3 x y x)
  have h2 : opOf α (hB a) x y = α a x y := by simpa [fold_bterm, env3, DTree.fold] using this
  exact h2

/-- **Lemma A.2(b).** For `|Y| ≥ 2`, an identity of `Y[B]` selects the same variable at every
point of `S(B)`. -/
theorem evAt_eq_of_holdsSem (hY : ∃ y₁ y₂ : Y, y₁ ≠ y₂) {s s' : DTree (Fin d × ℝ) ℕ}
    (h : HoldsSem Y s s') (p : StonePt d) : evAt p s = evAt p s' := by
  obtain ⟨y₁, y₂, hy⟩ := hY
  set i := evAt p s
  let env : ℕ → (Fin d → ℝ) → Y := fun v _ => if v = i then y₁ else y₂
  have hfib : tev s ⁻¹' {i} = tev s' ⁻¹' {i} := by
    ext x
    have := congrFun (h env fun v => const_mem_stepFns _) x
    rw [semEval_apply, semEval_apply] at this
    simp only [env] at this
    simp only [Set.mem_preimage, Set.mem_singleton_iff]
    by_cases h1 : tev s x = i <;> by_cases h2 : tev s' x = i <;> simp_all
  have := (fibre_mem_iff p s i).2 rfl
  rw [hfib, fibre_mem_iff] at this
  exact this.symm

/-- **Paper Theorem 4.6, identities clause.** For `|Y| ≥ 2`, `(M, α)` satisfies every node identity
of the semantic algebra `Y[B]` iff its node maps extend to a `B`-set structure, which is then
unique. -/
theorem thm_4_6_identities (hY : ∃ y₁ y₂ : Y, y₁ ≠ y₂) (α : Fin d × ℝ → M → M → M) :
    (∀ s s', HoldsSem Y s s' → HoldsIn α s s') ↔ ∃! S : BSet d M, ∀ a, S.op (hB a) = α a := by
  constructor
  · intro hid
    refine ⟨bsetOfIdentities hid, bsetOfIdentities_halfSpace hid, fun S hS => ?_⟩
    exact BSet.ext_of_halfSpace fun a => (hS a).trans (bsetOfIdentities_halfSpace hid a).symm
  · rintro ⟨S, hS, -⟩ s s' hsem env
    have hα : α = fun a => S.op (hB a) := funext fun a => (hS a).symm
    subst hα
    apply S.eq_of_forall_germ
    intro p
    have h1 := S.germ_fold env p s
    have h2 := S.germ_fold env p s'
    rw [evAt_eq_of_holdsSem hY hsem p] at h1
    exact (S.germ_equivalence p).trans h1 ((S.germ_equivalence p).symm h2)

end Identities

end ForestInput

end
