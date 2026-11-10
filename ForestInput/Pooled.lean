/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Semantic
import Mathlib.Topology.Instances.RealVectorSpace
import Mathlib.Algebra.BigOperators.Group.Multiset.Basic
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.Module
import Mathlib.Data.List.GetD

/-!
# Forest-invariant pooled encoders (paper Proposition 3.2, `prop:P3mean`)

Leaf values `Y = ℝ^k` (`Fin k → ℝ`), encoder values `ℝ^m`. A forest is a non-empty finite
multiset of trees with mean semantics `Ev B = |B|⁻¹ Σ_{t ∈ B} ev t`; `B ~_F B'` iff
`Ev B = Ev B'` (paper Def. 2.2(ii)).
The pooled encoder of `φ : Tree → ℝ^m` is `Φ(B) = |B|⁻¹ Σ_{t ∈ B} φ t`.

* `forestInvariant_iff`: `Φ` is `~_F`-invariant iff `φ = ψ ∘ ev + c` for a constant `c` and an
  additive map `ψ` on the step functions `Y[B]`.
* `map_real_smul_of_leafContinuous`: if moreover `φ` is continuous in the leaf values (for every
  tree shape with tests, the map from the tuple of leaf values to `ℝ^m` is continuous), then that
  `ψ` is `ℝ`-linear; `exists_linear_of_leafContinuous`: `φ` is real-affine in the tree's function.

A tree shape with tests and `n` leaves is a tree `s : DTree (Fin d × ℝ) (Fin n)` whose leaves
carry the positions `0, …, n-1` from left to right (`leaves s = List.finRange n`); filling it with
the tuple of leaf values `v : Fin n → ℝ^k` gives `map v s`. Every tree arises this way
(`DTree.exists_shape`).
-/

noncomputable section

namespace ForestInput

namespace DTree

variable {A Y Y' Y'' : Type*}

/-- Relabel the leaves of a tree. -/
def map (g : Y → Y') : DTree A Y → DTree A Y'
  | leaf y => leaf (g y)
  | node a l r => node a (map g l) (map g r)

/-- Leaf values in left-to-right order. -/
def leaves : DTree A Y → List Y
  | leaf y => [y]
  | node _ l r => leaves l ++ leaves r

theorem evalPat_map (s : A → Bool) (g : Y → Y') (t : DTree A Y) :
    evalPat s (map g t) = g (evalPat s t) := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr => cases h : s a <;> simp [map, evalPat, h, ihl, ihr]

theorem map_map (g : Y → Y') (g' : Y' → Y'') (t : DTree A Y) :
    map g' (map g t) = map (g' ∘ g) t := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr => simp [map, ihl, ihr]

theorem leaves_map (g : Y → Y') (t : DTree A Y) : leaves (map g t) = (leaves t).map g := by
  induction t with
  | leaf y => rfl
  | node a l r ihl ihr => simp [map, leaves, ihl, ihr]

theorem length_leaves_pos (t : DTree A Y) : 0 < (leaves t).length := by
  induction t with
  | leaf y => simp [leaves]
  | node a l r ihl _ => simp only [leaves, List.length_append]; omega

/-- Number the leaves left to right, starting at `o`. -/
def enum : DTree A Y → ℕ → DTree A ℕ
  | leaf _, o => leaf o
  | node a l r, o => node a (enum l o) (enum r (o + (leaves l).length))

theorem leaves_enum (t : DTree A Y) (o : ℕ) :
    leaves (enum t o) = List.range' o (leaves t).length := by
  induction t generalizing o with
  | leaf y => rfl
  | node a l r ihl ihr => simp [enum, leaves, ihl, ihr]

theorem map_enum (t : DTree A Y) (o : ℕ) (y₀ : Y) (F : ℕ → Y)
    (hF : ∀ i < (leaves t).length, F (o + i) = (leaves t).getD i y₀) : map F (enum t o) = t := by
  induction t generalizing o F with
  | leaf y => simpa [enum, map, leaves] using hF 0 (by simp [leaves])
  | node a l r ihl ihr =>
    simp only [enum, map]
    congr 1
    · refine ihl o F fun i hi => ?_
      rw [hF i (by simp [leaves]; omega), leaves, List.getD_append _ _ _ _ hi]
    · refine ihr _ F fun i hi => ?_
      rw [add_assoc, hF _ (by simp [leaves]; omega), leaves,
        List.getD_append_right _ _ _ _ (by omega), Nat.add_sub_cancel_left]

/-- Every tree is a shape with tests whose `n` leaves carry the positions `0, …, n-1` from left to
right, filled with a tuple of leaf values. -/
theorem exists_shape (t : DTree A Y) :
    ∃ (n : ℕ) (s : DTree A (Fin n)) (w : Fin n → Y),
      leaves s = List.finRange n ∧ map w s = t := by
  let L := leaves t
  let n := L.length
  let y₀ : Y := evalPat (fun _ => true) t
  have hn : 0 < n := length_leaves_pos t
  let g : ℕ → Fin n := fun i => if h : i < n then ⟨i, h⟩ else ⟨0, hn⟩
  let w : Fin n → Y := fun i => L.getD i y₀
  refine ⟨n, map g (enum t 0), w, ?_, ?_⟩
  · rw [leaves_map, leaves_enum, ← List.range_eq_range']
    apply List.ext_getElem (by simp [n, L])
    intro i h₁ h₂
    have hi : i < n := by simpa using h₂
    simp [g, hi]
  · rw [map_map]
    refine map_enum t 0 y₀ _ fun i hi => ?_
    have hi' : i < n := hi
    simp [w, g, hi', L]

end DTree

open DTree

variable {d k m : ℕ}

variable (d k) in
/-- Step functions `ℝ^d → ℝ^k` as a real vector space (closed under pointwise `+` and `•`,
contain `0`). -/
def stepSub : Submodule ℝ ((Fin d → ℝ) → (Fin k → ℝ)) where
  carrier := stepFns d (Fin k → ℝ)
  add_mem' hf hg := stepFns_map₂ (· + ·) hf hg
  zero_mem' := const_mem_stepFns 0
  smul_mem' a _ hf := stepFns_map (a • ·) hf

/-- The semantics of a tree, as an element of `Y[B]`. -/
def evS (t : DTree (Fin d × ℝ) (Fin k → ℝ)) : stepSub d k := ⟨tev t, tev_mem_stepFns t⟩

@[simp] theorem coe_evS (t : DTree (Fin d × ℝ) (Fin k → ℝ)) :
    ((evS t : stepSub d k) : (Fin d → ℝ) → (Fin k → ℝ)) = tev t := rfl

/-- Every step function is the semantics of a tree (paper Lemma 4.5(d)). -/
theorem exists_evS (f : stepSub d k) : ∃ t, evS t = f := by
  have hf : (f : (Fin d → ℝ) → (Fin k → ℝ)) ∈ stepFns d (Fin k → ℝ) := f.2
  rw [← range_tev] at hf
  obtain ⟨t, ht⟩ := hf
  exact ⟨t, Subtype.ext ht⟩

/-- Mean semantics of a forest (paper Def. 2.2(ii)). -/
def Ev (B : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ))) : (Fin d → ℝ) → (Fin k → ℝ) :=
  (B.card : ℝ)⁻¹ • (B.map tev).sum

/-- The mean-pooled encoder `Φ(B) = |B|⁻¹ Σ_{t∈B} φ t`. -/
def pool (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ))
    (B : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ))) : Fin m → ℝ :=
  (B.card : ℝ)⁻¹ • (B.map φ).sum

/-- `Φ` is `~_F`-invariant: forests (non-empty multisets) with equal mean semantics get equal
values. -/
def ForestInvariant (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ)) : Prop :=
  ∀ B B' : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ)), B ≠ 0 → B' ≠ 0 → Ev B = Ev B' →
    pool φ B = pool φ B'

/-- Continuity in the leaf values: for every tree shape with tests, whose `n` leaves carry the
positions `0, …, n-1` from left to right, the map from the tuple of leaf values to `ℝ^m` is
continuous. -/
def LeafContinuous (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ)) : Prop :=
  ∀ (n : ℕ) (s : DTree (Fin d × ℝ) (Fin n)), leaves s = List.finRange n →
    Continuous fun v : Fin n → (Fin k → ℝ) => φ (map v s)

/-! Forests are non-empty multisets (paper Def. 2.2(ii)). `Ev` and `pool` are total, with value `0` on
the empty multiset (Lean's `0⁻¹ = 0`), but `ForestInvariant` only compares non-empty forests. The
restriction matters: allowing the empty forest would force `φ (leaf 0) = 0`, i.e. `c = 0`. -/

@[simp] theorem Ev_zero : Ev (0 : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ))) = 0 := by simp [Ev]

@[simp] theorem pool_zero (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ)) : pool φ 0 = 0 := by
  simp [pool]

/-- If invariance were required for all multisets, including the empty one, the constant would be
forced to vanish. -/
theorem leaf_zero_eq_zero_of_invariant_with_empty (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ))
    (h : ∀ B B' : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ)), Ev B = Ev B' → pool φ B = pool φ B') :
    φ (leaf 0) = 0 := by
  have := h 0 {leaf 0} (by funext x; simp [Ev, eval, evalPat])
  simpa [pool] using this.symm

theorem coe_multiset_sum_evS (B : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ))) :
    (((B.map evS).sum : stepSub d k) : (Fin d → ℝ) → (Fin k → ℝ)) = (B.map tev).sum := by
  induction B using Multiset.induction_on with
  | empty => simp
  | cons t B ih => simp [ih, evS]

/-- Under the decomposition, the pooled value is `ψ` of the mean semantics plus `c`. -/
theorem pool_eq (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ)) (ψ : stepSub d k →+ (Fin m → ℝ))
    (c : Fin m → ℝ) (hφ : ∀ t, φ t = ψ (evS t) + c)
    (B : Multiset (DTree (Fin d × ℝ) (Fin k → ℝ))) (hB : B ≠ 0) :
    pool φ B = ψ (((B.card : ℝ)⁻¹ : ℝ) • (B.map evS).sum) + c := by
  have hn : (B.card : ℝ) ≠ 0 := Nat.cast_ne_zero.2 (mt Multiset.card_eq_zero.1 hB)
  have hsum : (B.map φ).sum = ψ (B.map evS).sum + (B.card : ℝ) • c := by
    rw [Multiset.map_congr rfl (fun t _ => hφ t), Multiset.sum_map_add, map_multiset_sum,
      Multiset.map_map, Multiset.map_const', Multiset.sum_replicate, Nat.cast_smul_eq_nsmul]
    rfl
  rw [pool, hsum, smul_add, smul_smul, inv_mul_cancel₀ hn, one_smul,
    map_inv_natCast_smul ψ ℝ ℝ B.card]

/-- **Paper Proposition 3.2, first part.** The mean-pooled encoder of `φ` is `~_F`-invariant iff
`φ = ψ ∘ ev + c` for a constant `c` and an additive map `ψ` on the step functions. -/
theorem forestInvariant_iff (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ)) :
    ForestInvariant φ ↔
      ∃ (ψ : stepSub d k →+ (Fin m → ℝ)) (c : Fin m → ℝ), ∀ t, φ t = ψ (evS t) + c := by
  constructor
  · intro hF
    -- singleton forests: `φ` is constant on `~`-classes
    have sing : ∀ t t', tev t = tev t' → φ t = φ t' := by
      intro t t' h
      have := hF {t} {t'} (by simp) (by simp) (by simp [Ev, h])
      simpa [pool] using this
    choose T hT using exists_evS (d := d) (k := k)
    have hTv : ∀ f, tev (T f) = (f : (Fin d → ℝ) → (Fin k → ℝ)) := fun f =>
      congrArg Subtype.val (hT f)
    let z : DTree (Fin d × ℝ) (Fin k → ℝ) := leaf 0
    have hz : tev z = 0 := rfl
    let c := φ z
    have hadd : ∀ f₁ f₂ : stepSub d k,
        φ (T (f₁ + f₂)) - c = (φ (T f₁) - c) + (φ (T f₂) - c) := by
      intro f₁ f₂
      have h := hF {T f₁, T f₂} {T (f₁ + f₂), z} (by simp) (by simp)
        (by simp [Ev, hTv, hz])
      simp only [pool, Multiset.insert_eq_cons, Multiset.card_cons, Multiset.card_singleton,
        Multiset.map_cons, Multiset.map_singleton, Multiset.sum_cons, Multiset.sum_singleton] at h
      have h2 : φ (T f₁) + φ (T f₂) = φ (T (f₁ + f₂)) + c :=
        smul_right_injective _ (by norm_num) h
      linear_combination (norm := module) -h2
    refine ⟨AddMonoidHom.mk' (fun f => φ (T f) - c) hadd, c, fun t => ?_⟩
    simp only [AddMonoidHom.mk'_apply, sub_add_cancel]
    exact sing _ _ (by rw [hTv]; rfl)
  · rintro ⟨ψ, c, hφ⟩ B B' hB hB' hE
    rw [pool_eq φ ψ c hφ B hB, pool_eq φ ψ c hφ B' hB']
    congr 2
    apply Subtype.ext
    rw [Submodule.coe_smul, Submodule.coe_smul, coe_multiset_sum_evS, coe_multiset_sum_evS]
    exact hE

theorem tev_map (g : (Fin k → ℝ) → (Fin k → ℝ)) (t : DTree (Fin d × ℝ) (Fin k → ℝ)) :
    tev (map g t) = fun x => g (tev t x) :=
  funext fun _ => evalPat_map _ g t

/-- **Paper Proposition 3.2, second part.** If `φ = ψ ∘ ev + c` with `ψ` additive and `φ` is
continuous in the leaf values, then `ψ` is `ℝ`-linear. -/
theorem map_real_smul_of_leafContinuous (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ))
    (hc : LeafContinuous φ) (ψ : stepSub d k →+ (Fin m → ℝ)) (c : Fin m → ℝ)
    (hφ : ∀ t, φ t = ψ (evS t) + c) (a : ℝ) (f : stepSub d k) : ψ (a • f) = a • ψ f := by
  obtain ⟨t, rfl⟩ := exists_evS f
  obtain ⟨n, s, w, hs, rfl⟩ := exists_shape t
  let h : ℝ →+ (Fin m → ℝ) :=
    ψ.comp (LinearMap.toSpanSingleton ℝ (stepSub d k) (evS (map w s))).toAddMonoidHom
  have hh : ∀ b : ℝ, h b = φ (map (b • w) s) - c := by
    intro b
    have e : (b • evS (map w s) : stepSub d k) = evS (map (b • w) s) := by
      apply Subtype.ext
      rw [Submodule.coe_smul, coe_evS, coe_evS,
        show b • w = (fun y => b • y) ∘ w from rfl, ← map_map, tev_map]
      rfl
    rw [hφ, add_sub_cancel_right, ← e]
    rfl
  have hcont : Continuous h := by
    rw [show (h : ℝ → Fin m → ℝ) = fun b => φ (map (b • w) s) - c from funext hh]
    exact ((hc n s hs).comp (continuous_id.smul continuous_const)).sub continuous_const
  have := map_real_smul h hcont a 1
  simpa [h] using this

/-- **Paper Proposition 3.2, conclusion.** A forest-invariant pooled encoder that is continuous in
the leaf values is real-affine in the tree's function: `φ = ψ ∘ ev + c` with `ψ` `ℝ`-linear. -/
theorem exists_linear_of_leafContinuous (φ : DTree (Fin d × ℝ) (Fin k → ℝ) → (Fin m → ℝ))
    (hF : ForestInvariant φ) (hc : LeafContinuous φ) :
    ∃ (ψ : stepSub d k →ₗ[ℝ] (Fin m → ℝ)) (c : Fin m → ℝ), ∀ t, φ t = ψ (evS t) + c := by
  obtain ⟨ψ, c, hφ⟩ := (forestInvariant_iff φ).1 hF
  let L : stepSub d k →ₗ[ℝ] (Fin m → ℝ) :=
    { toFun := ψ
      map_add' := ψ.map_add
      map_smul' := map_real_smul_of_leafContinuous φ hc ψ c hφ }
  exact ⟨L, c, hφ⟩

end ForestInput

end
