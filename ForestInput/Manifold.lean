/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import Mathlib.Topology.Connected.LocallyPathConnected
import Mathlib.Analysis.Convex.PathConnected
import Mathlib.Analysis.Normed.Module.Convex
import Mathlib.Analysis.Normed.Group.Basic
import Mathlib.Topology.Instances.Real.Lemmas

/-!
# Topological manifolds and the two classical theorems used by paper Theorem 4.9

* `InvarianceOfDomain`: Brouwer's invariance of domain, as a **proposition** (not an axiom). For an
  open `U ⊆ ℝ^N`, an injective continuous map `U → ℝ^N` has open image.
* `ArcTheorem`: as a **proposition**. In a path-connected Hausdorff space, any two distinct points
  are joined by an injective path (an arc).
* `IsTopManifold k M`: `M` is a topological manifold of dimension `k`, possibly with boundary.
  - It is Hausdorff and second countable.
  - Every point has an open neighbourhood homeomorphic either to an open subset of `ℝ^k`, or to a
    relatively open subset `O ∩ ℍ^k` of the half-space `ℍ^k = ℝ^{k−1} × [0,∞)`.
* `IsTopManifold.locallyPathConnectedSpace`: such an `M` is locally path-connected (proved, not
  assumed). Hence a connected one is path-connected (paper App. A, K-PC).

Mathlib does not contain invariance of domain or the arc theorem (see `docs/LEAN_MAP.md`).
Theorem 4.9 is therefore proved **conditionally** on them, in `ManifoldCarrier.lean`.
-/

noncomputable section

namespace ForestInput

open Classical

universe u

/-- **Invariance of domain** (Brouwer), stated as a proposition. -/
def InvarianceOfDomain : Prop :=
  ∀ (N : ℕ) (U : Set (Fin N → ℝ)), IsOpen U → ∀ f : U → (Fin N → ℝ), Continuous f →
    Function.Injective f → IsOpen (Set.range f)

/-- **The arc theorem**, stated as a proposition: a path-connected Hausdorff space is arcwise
connected. -/
def ArcTheorem : Prop :=
  ∀ (X : Type u) [TopologicalSpace X] [T2Space X] [PathConnectedSpace X] (x y : X), x ≠ y →
    ∃ γ : Path x y, Function.Injective γ

/-- The closed half-space `ℍ^k = ℝ^{k−1} × [0, ∞)` (all of `ℝ^0` when `k = 0`). -/
def halfSpaceK (k : ℕ) : Set (Fin k → ℝ) := {v | ∀ j : Fin k, j.val + 1 = k → 0 ≤ v j}

theorem convex_halfSpaceK (k : ℕ) : Convex ℝ (halfSpaceK k) := by
  intro v hv w hw s t hs ht _ j hj
  have := hv j hj
  have := hw j hj
  simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul]
  positivity

/-- A topological manifold of dimension `k`, possibly with boundary. -/
structure IsTopManifold (k : ℕ) (M : Type*) [TopologicalSpace M] : Prop where
  t2 : T2Space M
  secondCountable : SecondCountableTopology M
  chart : ∀ x : M, ∃ U : Set M, IsOpen U ∧ x ∈ U ∧ ∃ V : Set (Fin k → ℝ),
    (IsOpen V ∨ ∃ O : Set (Fin k → ℝ), IsOpen O ∧ V = O ∩ halfSpaceK k) ∧ Nonempty (U ≃ₜ V)

variable {k : ℕ} {M : Type*} [TopologicalSpace M]

/-- A topological manifold (possibly with boundary) is locally path-connected. -/
theorem IsTopManifold.locallyPathConnectedSpace (h : IsTopManifold k M) :
    LocallyPathConnectedSpace M := by
  rw [locallyPathConnectedSpace_iff_pathComponentIn_mem_nhds]
  intro x W hW hxW
  obtain ⟨U, hU, hxU, V, hV, ⟨e⟩⟩ := h.chart x
  set z₀ : Fin k → ℝ := (e ⟨x, hxU⟩ : Fin k → ℝ) with hz₀
  have hz₀V : z₀ ∈ V := (e ⟨x, hxU⟩).2
  let f : (Fin k → ℝ) → M := fun z => if hz : z ∈ V then (e.symm ⟨z, hz⟩ : M) else x
  have hfV : ∀ z (hz : z ∈ V), f z = (e.symm ⟨z, hz⟩ : M) := fun z hz => by simp [f, hz]
  have hfz₀ : f z₀ = x := by
    rw [hfV z₀ hz₀V]
    simp [z₀]
  have hf : ContinuousOn f V := by
    rw [continuousOn_iff_continuous_domRestrict]
    have : V.domRestrict f = fun z : V => (e.symm z : M) := by
      funext z; exact hfV z.1 z.2
    rw [this]
    exact continuous_subtype_val.comp e.symm.continuous
  -- a relatively open neighbourhood of `z₀` in `V` mapped into `W`
  obtain ⟨u, hu, hue⟩ := (continuousOn_iff'.1 hf) W hW
  have hz₀u : z₀ ∈ u := by
    have : z₀ ∈ f ⁻¹' W ∩ V := ⟨by simpa [hfz₀] using hxW, hz₀V⟩
    rw [hue] at this
    exact this.1
  obtain ⟨r₁, hr₁, hr₁u⟩ := Metric.isOpen_iff.1 hu z₀ hz₀u
  -- a convex neighbourhood `C = ball ∩ V`
  obtain ⟨r, hr, hrr₁, hC⟩ : ∃ r > 0, r ≤ r₁ ∧ Convex ℝ (Metric.ball z₀ r ∩ V) := by
    rcases hV with hV | ⟨O, hO, rfl⟩
    · obtain ⟨r₂, hr₂, hr₂V⟩ := Metric.isOpen_iff.1 hV z₀ hz₀V
      refine ⟨min r₁ r₂, lt_min hr₁ hr₂, min_le_left _ _, ?_⟩
      have : Metric.ball z₀ (min r₁ r₂) ∩ V = Metric.ball z₀ (min r₁ r₂) :=
        Set.inter_eq_left.2 ((Metric.ball_subset_ball (min_le_right _ _)).trans hr₂V)
      rw [this]; exact convex_ball _ _
    · obtain ⟨r₂, hr₂, hr₂O⟩ := Metric.isOpen_iff.1 hO z₀ hz₀V.1
      refine ⟨min r₁ r₂, lt_min hr₁ hr₂, min_le_left _ _, ?_⟩
      have : Metric.ball z₀ (min r₁ r₂) ∩ (O ∩ halfSpaceK k)
          = Metric.ball z₀ (min r₁ r₂) ∩ halfSpaceK k := by
        ext z
        simp only [Set.mem_inter_iff]
        constructor
        · rintro ⟨hb, -, hH⟩; exact ⟨hb, hH⟩
        · rintro ⟨hb, hH⟩
          exact ⟨hb, hr₂O (Metric.ball_subset_ball (min_le_right _ _) hb), hH⟩
      rw [this]; exact (convex_ball _ _).inter (convex_halfSpaceK k)
  set C := Metric.ball z₀ r ∩ V
  have hCW : f '' C ⊆ W := by
    rintro _ ⟨z, ⟨hzb, hzV⟩, rfl⟩
    have : z ∈ u ∩ V := ⟨hr₁u (Metric.ball_subset_ball hrr₁ hzb), hzV⟩
    rw [← hue] at this
    exact this.1
  have hsub : f '' C ⊆ pathComponentIn W x := by
    rintro _ ⟨z, hz, rfl⟩
    have hz₀C : z₀ ∈ C := ⟨Metric.mem_ball_self hr, hz₀V⟩
    have hj := (hC.isPathConnected ⟨z₀, hz₀C⟩).joinedIn z₀ hz₀C z hz
    have := (hj.map (hf.mono Set.inter_subset_right)).mono hCW
    rw [hfz₀] at this
    exact this
  -- `f '' C` contains an open neighbourhood of `x`
  let O' : Set M := Subtype.val '' (e ⁻¹' {v : V | (v : Fin k → ℝ) ∈ Metric.ball z₀ r})
  have hO' : IsOpen O' := by
    apply hU.isOpenMap_subtype_val
    exact (Metric.isOpen_ball.preimage continuous_subtype_val).preimage e.continuous
  have hxO' : x ∈ O' := ⟨⟨x, hxU⟩, by simp [z₀, hr], rfl⟩
  have hO'C : O' ⊆ f '' C := by
    rintro _ ⟨w, hw, rfl⟩
    refine ⟨(e w : Fin k → ℝ), ⟨hw, (e w).2⟩, ?_⟩
    rw [hfV _ (e w).2]
    simp
  exact Filter.mem_of_superset (hO'.mem_nhds hxO') (hO'C.trans hsub)

/-- **K-PC.** A connected topological manifold is path-connected. -/
theorem IsTopManifold.pathConnectedSpace (h : IsTopManifold k M) [ConnectedSpace M] :
    PathConnectedSpace M := by
  have := h.locallyPathConnectedSpace
  exact PathConnectedSpace.of_locallyPathConnectedSpace

end ForestInput

end
