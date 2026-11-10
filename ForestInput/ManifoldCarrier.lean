/-
Copyright (c) 2026 ForestInput project. All rights reserved.
Released under Apache 2.0 license.
-/
import ForestInput.Manifold
import ForestInput.StoneFactor
import ForestInput.Probes
import Mathlib.Topology.UnitInterval
import Mathlib.Topology.Order.ProjIcc

/-!
# Connected manifold carriers (paper Theorem 4.9, `thm:manifold`) — CONDITIONAL

*Let `M` be a connected topological manifold of dimension `k`, possibly with boundary, with
continuous node maps, and suppose every node identity of the semantic algebra holds on all of `M`;
this holds in particular if it holds on a dense subset, for instance if the fold is invariant with
dense image.
Then there are `m ≤ k` distinct points `p_i ∈ S(B)`, spaces `M_i` with at least two points, a
homeomorphism `φ : M → Π_{i≤m} M_i` and maps `c_i : Y → M_i` with
`φ(⦇c,α⦈t) = (c_i(ev_{p_i}t))_i` for every tree `t`.*

**Conditional.** `thm_4_9` takes the two classical theorems the paper cites as **hypotheses**
`hIoD : InvarianceOfDomain` and `hArc : ArcTheorem` (propositions defined in `Manifold.lean`).
They are not axioms: `#print axioms thm_4_9` shows only `propext`, `Classical.choice` and
`Quot.sound`. Mathlib does not contain either theorem. Everything else is proved, including the
fact that a connected manifold is path-connected (`IsTopManifold.pathConnectedSpace`).

The proof follows App. A (§ Proof of Theorem 4.9).
- Compactness of `S(B)` is replaced by the prime ideal theorem (`exists_stonePt_avoiding`).
- Lemma A.5 (Products) is used in the form of `gather` and `r_gather`.
- Lemma A.6 (Trivially acting elements form an ideal) follows from the Garner facts in `BSet.lean`.
- Lemma A.7 (Dimension bound) is `card_le_of_disjoint_nontrivial`.
-/

noncomputable section

namespace ForestInput

open DTree
open Classical

universe u v

variable {d : ℕ}

/-! ### Continuity of term maps -/

section Continuity

variable {M : Type u} [TopologicalSpace M] {α : Fin d × ℝ → M → M → M}

theorem continuous_fold_env (hα : ∀ a, Continuous fun q : M × M => α a q.1 q.2) {V : Type*}
    (T : DTree (Fin d × ℝ) V) : Continuous fun env : V → M => fold env α T := by
  induction T with
  | leaf w => exact continuous_apply w
  | node a l r ihl ihr => exact (hα a).comp (ihl.prodMk ihr)

theorem continuous_opOf (hα : ∀ a, Continuous fun q : M × M => α a q.1 q.2) (b : threshAlg d) :
    Continuous fun q : M × M => opOf α b q.1 q.2 := by
  have h2 : Continuous fun q : M × M => (fun β : Bool => if β then q.1 else q.2) :=
    continuous_pi fun β => by cases β <;> simp [continuous_fst, continuous_snd]
  exact (continuous_fold_env hα (indTree b)).comp h2

end Continuity

/-! ### Density (the "in particular" clauses) -/

section Density

variable {Y : Type v} {M : Type u} [TopologicalSpace M] [T2Space M] {α : Fin d × ℝ → M → M → M}

/-- Identities holding for all assignments in a dense set hold on all of `M`. -/
theorem holdsIn_of_dense (hα : ∀ a, Continuous fun q : M × M => α a q.1 q.2) {D : Set M}
    (hD : Dense D) {s s' : DTree (Fin d × ℝ) ℕ}
    (h : ∀ env : ℕ → M, (∀ n, env n ∈ D) → fold env α s = fold env α s') : HoldsIn α s s' := by
  intro env
  have hclosed : IsClosed {env : ℕ → M | fold env α s = fold env α s'} :=
    isClosed_eq (continuous_fold_env hα s) (continuous_fold_env hα s')
  have hdense : Dense (Set.univ.pi fun _ : ℕ => D) := dense_pi Set.univ fun _ _ => hD
  have hsub : Set.univ.pi (fun _ : ℕ => D) ⊆ {env : ℕ → M | fold env α s = fold env α s'} :=
    fun env' henv => h env' fun n => henv n (Set.mem_univ n)
  have := closure_minimal hsub hclosed
  rw [hdense.closure_eq] at this
  exact this (Set.mem_univ env)

omit [TopologicalSpace M] [T2Space M] in
/-- An invariant fold satisfies the identities of `Y[B]` for assignments in its image. -/
theorem holdsOn_image {c : Y → M}
    (hinv : ∀ t t', FunEquiv thresholdTest t t' → fold c α t = fold c α t')
    {s s' : DTree (Fin d × ℝ) ℕ} (h : HoldsSem Y s s') (env : ℕ → M)
    (henv : ∀ n, env n ∈ Set.range (fold c α)) : fold env α s = fold env α s' := by
  choose σ hσ using henv
  have e : env = fun n => fold c α (σ n) := funext fun n => (hσ n).symm
  subst e
  rw [← DTree.fold_bind, ← DTree.fold_bind]
  apply hinv
  funext x
  change tev (DTree.bind s σ) x = tev (DTree.bind s' σ) x
  rw [tev_bind, tev_bind]
  have := congrFun (h (fun n => tev (σ n)) fun n => tev_mem_stepFns (σ n)) x
  rwa [semEval_apply, semEval_apply] at this

end Density

/-! ### Ultrafilters avoiding an ideal (replaces compactness of `S(B)`) -/

theorem exists_stonePt_avoiding (I : Order.Ideal (threshAlg d)) (b : threshAlg d)
    (hb : ∀ c, b ≤ c → c ∉ I) :
    ∃ p : StonePt d, b.1 ∈ p.carrier ∧ ∀ c ∈ I, c.1 ∉ p.carrier := by
  let F : Order.PFilter (threshAlg d) := Order.PFilter.principal b
  have hFI : Disjoint (F : Set (threshAlg d)) (I : Set (threshAlg d)) := by
    rw [Set.disjoint_left]
    intro c hcF hcI
    exact hb c (Order.PFilter.mem_principal.1 hcF) hcI
  obtain ⟨J, hJ, hIJ, hFJ⟩ := DistribLattice.prime_ideal_of_disjoint_filter_ideal hFI
  have hbJ : b ∉ J := fun h' => Set.disjoint_left.1 hFJ (Order.PFilter.mem_principal.2 le_rfl) h'
  have htopJ : (⊤ : threshAlg d) ∉ J := fun h' => hbJ (J.lower le_top h')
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
        apply htopJ
        have : (⟨s, hs⟩ : threshAlg d) ⊔ (⟨s, hs⟩ : threshAlg d)ᶜ ∈ J :=
          J.sup_mem (hno.1 hs) (hno.2 ((threshAlg d).compl_mem hs))
        rwa [sup_compl_eq_top] at this }
  refine ⟨p, ⟨b.2, hbJ⟩, fun c hc ⟨_, hcJ⟩ => hcJ (hIJ hc)⟩

/-! ### `B`-set lemmas: trivially acting elements, retractions, gathering -/

namespace BSet

variable {M : Type u} (S : BSet d M) (x₀ : M)

/-- `b` acts trivially: `b(x,y) = y` for all `x, y` (paper Lemma A.6: `M_b` is a singleton). -/
def Triv (b : threshAlg d) : Prop := ∀ x y, S.op b x y = y

/-- The retraction `r_b(x) = b(x, x₀)`. -/
def retr (b : threshAlg d) (x : M) : M := S.op b x x₀

/-- `M_b = r_b(M)`. -/
def Mb (b : threshAlg d) : Set M := Set.range (S.retr x₀ b)

theorem base_mem_Mb (b : threshAlg d) : x₀ ∈ S.Mb x₀ b := ⟨x₀, S.ax1 b x₀⟩

/-- **Lemma A.6.** `M_b` has a point other than `x₀` iff `b` does not act trivially. -/
theorem exists_ne_of_not_triv {b : threshAlg d} (h : ¬ S.Triv b) :
    ∃ u ∈ S.Mb x₀ b, u ≠ x₀ := by
  by_contra hno
  push Not at hno
  apply h
  have hall : ∀ x, S.op b x x₀ = x₀ := fun x => hno _ ⟨x, rfl⟩
  intro x y
  calc S.op b x y = S.op b (S.op b x x₀) y := by rw [S.ax2]
    _ = S.op b x₀ y := by rw [hall]
    _ = y := equiv_symm (hall y)

/-- **Lemma A.6.** Trivially acting elements form an ideal. -/
def trivIdeal : Order.Ideal (threshAlg d) where
  carrier := {b | S.Triv b}
  lower' := fun _ _ hcb hb x y => equiv_mono hcb (hb x y)
  nonempty' := ⟨⊥, fun x y => S.op_bot x y⟩
  directed' := fun b hb c hc => ⟨b ⊔ c, fun x y => equiv_sup (hb x y) (hc x y), le_sup_left,
    le_sup_right⟩

theorem germ_of_triv {b : threshAlg d} (hb : S.Triv b) {p : StonePt d} (hbp : b.1 ∈ p.carrier)
    (x y : M) : S.germ p x y := ⟨b, hbp, hb x y⟩

/-- `G(z) = e_1(z_1, e_2(z_2, …, x₀))` (the inverse map of Lemma A.5). -/
def gather {n : ℕ} (e : Fin n → threshAlg d) (z : Fin n → M) : M :=
  (List.finRange n).foldr (fun i acc => S.op (e i) (z i) acc) x₀

variable {S x₀}

theorem germ_foldr_none {n : ℕ} (e : Fin n → threshAlg d) (z : Fin n → M) (p : StonePt d)
    (l : List (Fin n)) (hl : ∀ i ∈ l, (e i).1 ∉ p.carrier) :
    S.germ p (l.foldr (fun i acc => S.op (e i) (z i) acc) x₀) x₀ := by
  induction l with
  | nil => exact (S.germ_equivalence p).refl _
  | cons i l ih =>
    exact (S.germ_equivalence p).trans (S.germ_op_of_not_mem (hl i (List.mem_cons_self)) _ _)
      (ih fun j hj => hl j (List.mem_cons_of_mem _ hj))

theorem germ_foldr_of_mem {n : ℕ} (e : Fin n → threshAlg d) (z : Fin n → M) (p : StonePt d)
    (j : Fin n) (hj : (e j).1 ∈ p.carrier) (hother : ∀ i, i ≠ j → (e i).1 ∉ p.carrier)
    (l : List (Fin n)) (hjl : j ∈ l) :
    S.germ p (l.foldr (fun i acc => S.op (e i) (z i) acc) x₀) (z j) := by
  induction l with
  | nil => exact absurd hjl List.not_mem_nil
  | cons i l ih =>
    simp only [List.foldr_cons]
    by_cases hij : i = j
    · subst hij; exact S.germ_op_of_mem hj _ _
    · have hjl' : j ∈ l := (List.mem_cons.1 hjl).resolve_left (Ne.symm hij)
      exact (S.germ_equivalence p).trans (S.germ_op_of_not_mem (hother i hij) _ _) (ih hjl')

theorem not_both_mem {n : ℕ} {e : Fin n → threshAlg d}
    (hdisj : ∀ i j, i ≠ j → Disjoint (e i).1 (e j).1) {p : StonePt d} {i j : Fin n} (hij : i ≠ j)
    (hi : (e i).1 ∈ p.carrier) : (e j).1 ∉ p.carrier := fun hj => by
  have := p.inter_mem _ _ hi hj
  rw [Set.disjoint_iff_inter_eq_empty.1 (hdisj i j hij)] at this
  exact p.empty_not_mem this

theorem germ_gather_of_mem {n : ℕ} {e : Fin n → threshAlg d}
    (hdisj : ∀ i j, i ≠ j → Disjoint (e i).1 (e j).1) (z : Fin n → M) {p : StonePt d} {j : Fin n}
    (hj : (e j).1 ∈ p.carrier) : S.germ p (S.gather x₀ e z) (z j) :=
  germ_foldr_of_mem e z p j hj (fun _ hij => not_both_mem hdisj (Ne.symm hij) hj) _
    (List.mem_finRange j)

theorem germ_gather_none {n : ℕ} (e : Fin n → threshAlg d) (z : Fin n → M) {p : StonePt d}
    (h : ∀ i, (e i).1 ∉ p.carrier) : S.germ p (S.gather x₀ e z) x₀ :=
  germ_foldr_none e z p _ fun i _ => h i

/-- **Lemma A.5**, one half: `r_{e_i}(G(z)) = z_i` for `z_i ∈ M_{e_i}`. -/
theorem retr_gather {n : ℕ} {e : Fin n → threshAlg d}
    (hdisj : ∀ i j, i ≠ j → Disjoint (e i).1 (e j).1) (z : Fin n → M)
    (hz : ∀ i, z i ∈ S.Mb x₀ (e i)) (i : Fin n) : S.retr x₀ (e i) (S.gather x₀ e z) = z i := by
  apply S.eq_of_forall_germ
  intro p
  obtain ⟨y, hy⟩ := hz i
  by_cases hi : (e i).1 ∈ p.carrier
  · exact (S.germ_equivalence p).trans (S.germ_op_of_mem hi _ _) (germ_gather_of_mem hdisj z hi)
  · have h1 := S.germ_op_of_not_mem hi (S.gather x₀ e z) x₀
    have h2 : S.germ p (z i) x₀ := by rw [← hy]; exact S.germ_op_of_not_mem hi _ _
    exact (S.germ_equivalence p).trans h1 ((S.germ_equivalence p).symm h2)

variable [TopologicalSpace M]

theorem continuous_gather (hS : ∀ b, Continuous fun q : M × M => S.op b q.1 q.2) {n : ℕ}
    (e : Fin n → threshAlg d) : Continuous fun z : Fin n → M => S.gather x₀ e z := by
  unfold gather
  induction (List.finRange n) with
  | nil => exact continuous_const
  | cons i l ih => exact (hS (e i)).comp ((continuous_apply i).prodMk ih)

theorem continuous_retr (hS : ∀ b, Continuous fun q : M × M => S.op b q.1 q.2) (b : threshAlg d) :
    Continuous (S.retr x₀ b) :=
  (hS b).comp (continuous_id.prodMk continuous_const)

end BSet

/-! ### Lemma A.7: the dimension bound -/

open BSet

/-- **Lemma A.7 (Dimension bound)**, conditional on invariance of domain and the arc theorem.
Pairwise disjoint, non-trivially acting `e_1, …, e_N` satisfy `N ≤ k`. -/
theorem card_le_of_disjoint_nontrivial (hIoD : InvarianceOfDomain) (hArc : ArcTheorem.{u})
    {k : ℕ} {M : Type u} [TopologicalSpace M] (hman : IsTopManifold k M) [ConnectedSpace M]
    (S : BSet d M) (hS : ∀ b, Continuous fun q : M × M => S.op b q.1 q.2) (x₀ : M) {N : ℕ}
    (e : Fin N → threshAlg d) (hdisj : ∀ i j, i ≠ j → Disjoint (e i).1 (e j).1)
    (hne : ∀ i, ¬ S.Triv (e i)) : N ≤ k := by
  have := hman.t2
  have hpc := hman.pathConnectedSpace
  by_contra hNk
  push Not at hNk
  -- arcs in the factors
  have harc : ∀ i, ∃ (a b : S.Mb x₀ (e i)) (γ : Path a b), Function.Injective γ := by
    intro i
    obtain ⟨u, hu, hux⟩ := S.exists_ne_of_not_triv x₀ (hne i)
    have hpc' : PathConnectedSpace (S.Mb x₀ (e i)) :=
      isPathConnected_iff_pathConnectedSpace.1 (isPathConnected_range (continuous_retr hS (e i)))
    exact ⟨⟨x₀, S.base_mem_Mb x₀ (e i)⟩, ⟨u, hu⟩,
      hArc _ _ _ fun h => hux (congrArg Subtype.val h).symm⟩
  choose a b γ hγ using harc
  -- the embedded cube `ε : [0,1]^N → M`
  let ε : (Fin N → unitInterval) → M := fun s => S.gather x₀ e fun i => ((γ i) (s i) : M)
  have hεc : Continuous ε :=
    (continuous_gather hS e).comp (continuous_pi fun i =>
      continuous_subtype_val.comp ((γ i).continuous.comp (continuous_apply i)))
  have hεi : Function.Injective ε := by
    intro s s' hss'
    funext i
    have h1 := retr_gather hdisj (fun i => ((γ i) (s i) : M)) (fun i => ((γ i) (s i)).2) i
    have h2 := retr_gather hdisj (fun i => ((γ i) (s' i) : M)) (fun i => ((γ i) (s' i)).2) i
    have : ((γ i) (s i) : M) = (γ i) (s' i) := by
      rw [← h1, ← h2]; exact congrArg _ hss'
    exact hγ i (Subtype.ext this)
  -- extend to `ℝ^N` by clamping
  let proj : (Fin N → ℝ) → (Fin N → unitInterval) := fun v i => Set.projIcc 0 1 zero_le_one (v i)
  have hproj : Continuous proj :=
    continuous_pi fun i => continuous_projIcc.comp (continuous_apply i)
  let E : (Fin N → ℝ) → M := ε ∘ proj
  have hEc : Continuous E := hεc.comp hproj
  let c₀ : Fin N → ℝ := fun _ => 1 / 2
  obtain ⟨U, hU, hxU, V, -, ⟨φc⟩⟩ := hman.chart (E c₀)
  let cube : Set (Fin N → ℝ) := Set.univ.pi fun _ => Set.Ioo (0 : ℝ) 1
  let O : Set (Fin N → ℝ) := cube ∩ E ⁻¹' U
  have hO : IsOpen O :=
    (isOpen_set_pi Set.finite_univ fun _ _ => isOpen_Ioo).inter (hU.preimage hEc)
  have hc₀O : c₀ ∈ O := ⟨fun _ _ => ⟨by norm_num, by norm_num⟩, hxU⟩
  -- zero extension `ℝ^k → ℝ^N`
  let ι : (Fin k → ℝ) → (Fin N → ℝ) := fun w j => if h : (j : ℕ) < k then w ⟨j, h⟩ else 0
  have hιc : Continuous ι := continuous_pi fun j => by
    by_cases h : (j : ℕ) < k
    · simp only [ι, h, dite_true]; exact continuous_apply _
    · simp only [ι, h, dite_false]; exact continuous_const
  have hιi : Function.Injective ι := by
    intro w w' hww'
    funext j
    have := congrFun hww' ⟨j, j.2.trans hNk⟩
    simpa [ι, j.2] using this
  let g : O → (Fin N → ℝ) := fun v => ι (φc ⟨E v, v.2.2⟩ : Fin k → ℝ)
  have hgc : Continuous g :=
    hιc.comp (continuous_subtype_val.comp (φc.continuous.comp
      (Continuous.subtype_mk (hEc.comp continuous_subtype_val) _)))
  have hgi : Function.Injective g := by
    intro v v' hvv'
    have h1 := Subtype.ext_iff.1 (φc.injective (Subtype.ext (hιi hvv')))
    have h2 := hεi h1
    apply Subtype.ext
    funext i
    have := congrFun h2 i
    have hv : (v : Fin N → ℝ) i ∈ Set.Icc (0 : ℝ) 1 :=
      Set.Ioo_subset_Icc_self (v.2.1 i (Set.mem_univ i))
    have hv' : (v' : Fin N → ℝ) i ∈ Set.Icc (0 : ℝ) 1 :=
      Set.Ioo_subset_Icc_self (v'.2.1 i (Set.mem_univ i))
    simp only [proj, Set.projIcc_of_mem _ hv, Set.projIcc_of_mem _ hv', Subtype.mk.injEq] at this
    exact this
  -- invariance of domain: the image is open, but lies in a hyperplane
  have hopen := hIoD N O hO g hgc hgi
  set w := g ⟨c₀, hc₀O⟩
  have hw : w ∈ Set.range g := ⟨_, rfl⟩
  obtain ⟨δ, hδ, hball⟩ := Metric.isOpen_iff.1 hopen w hw
  let jk : Fin N := ⟨k, hNk⟩
  have hzero : ∀ v ∈ Set.range g, v jk = 0 := by
    rintro _ ⟨v, rfl⟩
    simp [g, ι, jk]
  let w' : Fin N → ℝ := w + Pi.single jk (δ / 2)
  have hw' : w' ∈ Metric.ball w δ := by
    rw [Metric.mem_ball, dist_eq_norm]
    simp only [w', add_sub_cancel_left, Pi.norm_single, Real.norm_eq_abs]
    rw [abs_of_pos (half_pos hδ)]
    exact half_lt_self hδ
  have := hzero w' (hball hw')
  simp only [w', Pi.add_apply, Pi.single_eq_same, hzero w hw, zero_add] at this
  exact (half_pos hδ).ne' this

/-! ### Theorem 4.9 -/

/-- **Paper Theorem 4.9, conditional on invariance of domain and the arc theorem.** -/
theorem thm_4_9 (hIoD : InvarianceOfDomain) (hArc : ArcTheorem.{u})
    {Y : Type v} {k : ℕ} {M : Type u} [TopologicalSpace M] (hman : IsTopManifold k M)
    [ConnectedSpace M] (c : Y → M) (α : Fin d × ℝ → M → M → M)
    (hα : ∀ a, Continuous fun q : M × M => α a q.1 q.2)
    (hid : ∀ s s', HoldsSem Y s s' → HoldsIn α s s') :
    ∃ (m : ℕ) (p : Fin m → StonePt d) (Mi : Fin m → Set M) (φ : M ≃ₜ ((i : Fin m) → Mi i))
      (ci : (i : Fin m) → Y → Mi i),
      m ≤ k ∧ Function.Injective p ∧ (∀ i, ∃ u ∈ Mi i, ∃ w ∈ Mi i, u ≠ w) ∧
      ∀ t i, φ (fold c α t) i = ci i (evAt (p i) t) := by
  have := hman.t2
  -- Setup: `M` is a `B`-set with continuous operations (Theorem 4.6, identities clause)
  let S : BSet d M := bsetOfIdentities hid
  have hS : ∀ b, Continuous fun q : M × M => S.op b q.1 q.2 := continuous_opOf hα
  have hSα : ∀ a, S.op (hB a) = α a := bsetOfIdentities_halfSpace hid
  obtain ⟨x₀⟩ : Nonempty M := inferInstance
  -- the support `Σ`
  let Sig : Set (StonePt d) := {p | ∀ b : threshAlg d, b.1 ∈ p.carrier → ¬ S.Triv b}
  have hbound : ∀ (n : ℕ) (p : Fin n → StonePt d), Function.Injective p → (∀ i, p i ∈ Sig) →
      n ≤ k := by
    intro n p hp hpS
    obtain ⟨bs, hbs, hbd⟩ := exists_disjoint_mem hp
    exact card_le_of_disjoint_nontrivial hIoD hArc hman S hS x₀
      (fun i => ⟨bs i, (p i).subset _ (hbs i)⟩) hbd fun i => hpS i _ (hbs i)
  have hfin : Sig.Finite := by
    by_contra hinf
    obtain ⟨s, hs, hcard⟩ := Set.Infinite.exists_subset_card_eq hinf (k + 1)
    have := hbound (k + 1) (fun i => (s.equivFin.symm (Fin.cast hcard.symm i)).1)
      (fun i j h => by
        have := Subtype.ext h
        simpa using this)
      (fun i => hs (s.equivFin.symm (Fin.cast hcard.symm i)).2)
    omega
  -- "clopens disjoint from `Σ` act trivially"
  have htriv : ∀ b : threshAlg d, (∀ q ∈ Sig, b.1 ∉ q.carrier) → S.Triv b := by
    intro b hb
    by_contra hT
    obtain ⟨q, hbq, hqI⟩ := exists_stonePt_avoiding (S.trivIdeal) b
      (fun c hbc hc => hT fun x y => equiv_mono hbc (hc x y))
    exact hb q (fun c hcq hc => hqI c hc hcq) hbq
  -- enumerate `Σ`
  let F := hfin.toFinset
  let m := F.card
  let p : Fin m → StonePt d := fun i => (F.equivFin.symm i).1
  have hpinj : Function.Injective p := fun i j h => F.equivFin.symm.injective (Subtype.ext h)
  have hpS : ∀ i, p i ∈ Sig := fun i => hfin.mem_toFinset.1 (F.equivFin.symm i).2
  have hpsurj : ∀ q ∈ Sig, ∃ i, p i = q := fun q hq =>
    ⟨F.equivFin ⟨q, hfin.mem_toFinset.2 hq⟩, by simp [p]⟩
  have hm : m ≤ k := hbound m p hpinj hpS
  -- disjoint `b_i ∈ p_i`
  obtain ⟨bs, hbs, hbd⟩ := exists_disjoint_mem hpinj
  let bB : Fin m → threshAlg d := fun i => ⟨bs i, (p i).subset _ (hbs i)⟩
  have hbBp : ∀ i, (bB i).1 ∈ (p i).carrier := hbs
  have hbBeq : ∀ i j, (bB i).1 ∈ (p j).carrier → i = j := by
    intro i j hij
    by_contra hne
    exact not_both_mem (e := bB) hbd hne hij (hbBp j)
  -- if no `b_i ∈ q`, all germs at `q` agree
  have hnone : ∀ q : StonePt d, (∀ i, (bB i).1 ∉ q.carrier) → ∀ x y, S.germ q x y := by
    intro q hq x y
    let b₀ : threshAlg d := (Finset.univ.sup bB)ᶜ
    have hsup : ∀ q' : StonePt d, (Finset.univ.sup bB).1 ∈ q'.carrier →
        ∃ i, (bB i).1 ∈ q'.carrier := by
      intro q' h'
      have key : ∀ s : Finset (Fin m), (s.sup bB).1 ∈ q'.carrier →
          ∃ i ∈ s, (bB i).1 ∈ q'.carrier := by
        intro s
        induction s using Finset.induction_on with
        | empty => intro h; exact absurd h (by simpa using q'.empty_not_mem)
        | insert i s _ ih =>
          intro h
          rw [Finset.sup_insert] at h
          rcases (q'.union_mem_iff (bB i).2 (s.sup bB).2).1 h with h | h
          · exact ⟨i, Finset.mem_insert_self i s, h⟩
          · obtain ⟨j, hj, hj'⟩ := ih h
            exact ⟨j, Finset.mem_insert_of_mem hj, hj'⟩
      obtain ⟨i, -, hi⟩ := key _ h'
      exact ⟨i, hi⟩
    have hT : S.Triv b₀ := htriv b₀ fun q' hq' hb₀ => by
      obtain ⟨j, rfl⟩ := hpsurj q' hq'
      have hsupj : (Finset.univ.sup bB).1 ∈ (p j).carrier :=
        (p j).mono _ _ (hbBp j) (Finset.univ.sup bB).2
          (Finset.le_sup (f := bB) (Finset.mem_univ j))
      exact (p j).compl_not_mem hsupj hb₀
    have hb₀q : b₀.1 ∈ q.carrier := (q.compl_mem_iff (Finset.univ.sup bB).2).2 fun h => by
      obtain ⟨i, hi⟩ := hsup q h
      exact hq i hi
    exact S.germ_of_triv hT hb₀q x y
  -- the homeomorphism (Lemma A.5)
  let Mi : Fin m → Set M := fun i => S.Mb x₀ (bB i)
  let φf : M → ((i : Fin m) → Mi i) := fun x i => ⟨S.retr x₀ (bB i) x, x, rfl⟩
  let ψf : ((i : Fin m) → Mi i) → M := fun z => S.gather x₀ bB fun i => (z i : M)
  have hleft : ∀ x, ψf (φf x) = x := by
    intro x
    apply S.eq_of_forall_germ
    intro q
    by_cases h : ∃ j, (bB j).1 ∈ q.carrier
    · obtain ⟨j, hj⟩ := h
      exact (S.germ_equivalence q).trans (germ_gather_of_mem hbd _ hj) (S.germ_op_of_mem hj x x₀)
    · push Not at h
      exact hnone q h _ _
  have hright : ∀ z, φf (ψf z) = z := by
    intro z
    funext i
    apply Subtype.ext
    exact retr_gather hbd (fun i => (z i : M)) (fun i => (z i).2) i
  let φ : M ≃ₜ ((i : Fin m) → Mi i) :=
    { toFun := φf
      invFun := ψf
      left_inv := hleft
      right_inv := hright
      continuous_toFun := continuous_pi fun i =>
        Continuous.subtype_mk (continuous_retr hS (bB i)) _
      continuous_invFun := (continuous_gather hS bB).comp
        (continuous_pi fun i => continuous_subtype_val.comp (continuous_apply i)) }
  -- action of `b` on the factors
  have haction : ∀ i (b : threshAlg d), b.1 ∈ (p i).carrier → ∀ x y,
      S.retr x₀ (bB i) (S.op b x y) = S.retr x₀ (bB i) x := by
    intro i b hb x y
    apply S.eq_of_forall_germ
    intro q
    by_cases hiq : (bB i).1 ∈ q.carrier
    · refine (S.germ_equivalence q).trans (S.germ_op_of_mem hiq _ _) ?_
      refine (S.germ_equivalence q).trans ?_ ((S.germ_equivalence q).symm
        (S.germ_op_of_mem hiq x x₀))
      by_cases hbq : b.1 ∈ q.carrier
      · exact S.germ_op_of_mem hbq x y
      · -- `e = bᶜ ⊓ b_i` acts trivially
        have hT : S.Triv (bᶜ ⊓ bB i) := htriv _ fun q' hq' he => by
          obtain ⟨j, rfl⟩ := hpsurj q' hq'
          have hij : i = j := hbBeq i j ((p j).mono _ _ he (bB i).2 Set.inter_subset_right)
          subst hij
          exact (p i).compl_not_mem hb ((p i).mono _ _ he ((threshAlg d).compl_mem b.2)
            Set.inter_subset_left)
        have hmem : (bᶜ ⊓ bB i).1 ∈ q.carrier :=
          q.inter_mem _ _ ((q.compl_mem_iff b.2).2 hbq) hiq
        exact S.germ_of_triv hT hmem _ _
    · exact (S.germ_equivalence q).trans (S.germ_op_of_not_mem hiq _ _)
        ((S.germ_equivalence q).symm (S.germ_op_of_not_mem hiq _ _))
  have haction' : ∀ i (b : threshAlg d), b.1 ∉ (p i).carrier → ∀ x y,
      S.retr x₀ (bB i) (S.op b x y) = S.retr x₀ (bB i) y := by
    intro i b hb x y
    rw [← S.ax5 b y x]
    exact haction i bᶜ (((p i).compl_mem_iff b.2).2 hb) y x
  -- the formula
  let ci : (i : Fin m) → Y → Mi i := fun i y => ⟨S.retr x₀ (bB i) (c y), c y, rfl⟩
  have hformula : ∀ t i, S.retr x₀ (bB i) (fold c α t) = S.retr x₀ (bB i) (c (evAt (p i) t)) := by
    intro t i
    induction t with
    | leaf y => rfl
    | node a l r ihl ihr =>
      change S.retr x₀ (bB i) (α a (fold c α l) (fold c α r)) = _
      rw [← hSα a, evAt_node]
      by_cases h : halfSpace a ∈ (p i).carrier
      · rw [haction i (hB a) h, ihl, ite_eq_left h]
      · rw [haction' i (hB a) h, ihr, ite_eq_right h]
  refine ⟨m, p, Mi, φ, ci, hm, hpinj, fun i => ?_, fun t i => Subtype.ext (hformula t i)⟩
  obtain ⟨u, hu, hux⟩ := S.exists_ne_of_not_triv x₀ (hpS i _ (hbBp i))
  exact ⟨u, hu, x₀, S.base_mem_Mb x₀ (bB i), hux⟩

/-- **Paper Theorem 4.9, "in particular" (dense subset).** The conclusion holds if the identities of
`Y[B]` hold for all assignments in a dense subset of `M`. -/
theorem thm_4_9_of_dense (hIoD : InvarianceOfDomain) (hArc : ArcTheorem.{u})
    {Y : Type v} {k : ℕ} {M : Type u} [TopologicalSpace M] (hman : IsTopManifold k M)
    [ConnectedSpace M] (c : Y → M) (α : Fin d × ℝ → M → M → M)
    (hα : ∀ a, Continuous fun q : M × M => α a q.1 q.2) {D : Set M} (hD : Dense D)
    (hidD : ∀ s s', HoldsSem Y s s' → ∀ env : ℕ → M, (∀ n, env n ∈ D) →
      fold env α s = fold env α s') :
    ∃ (m : ℕ) (p : Fin m → StonePt d) (Mi : Fin m → Set M) (φ : M ≃ₜ ((i : Fin m) → Mi i))
      (ci : (i : Fin m) → Y → Mi i),
      m ≤ k ∧ Function.Injective p ∧ (∀ i, ∃ u ∈ Mi i, ∃ w ∈ Mi i, u ≠ w) ∧
      ∀ t i, φ (fold c α t) i = ci i (evAt (p i) t) := by
  have := hman.t2
  exact thm_4_9 hIoD hArc hman c α hα fun s s' h => holdsIn_of_dense hα hD (hidD s s' h)

/-- **Paper Theorem 4.9, "for instance" (invariant fold with dense image).** -/
theorem thm_4_9_of_dense_image (hIoD : InvarianceOfDomain) (hArc : ArcTheorem.{u})
    {Y : Type v} {k : ℕ} {M : Type u} [TopologicalSpace M] (hman : IsTopManifold k M)
    [ConnectedSpace M] (c : Y → M) (α : Fin d × ℝ → M → M → M)
    (hα : ∀ a, Continuous fun q : M × M => α a q.1 q.2)
    (hinv : ∀ t t', FunEquiv thresholdTest t t' → fold c α t = fold c α t')
    (hdense : Dense (Set.range (fold c α))) :
    ∃ (m : ℕ) (p : Fin m → StonePt d) (Mi : Fin m → Set M) (φ : M ≃ₜ ((i : Fin m) → Mi i))
      (ci : (i : Fin m) → Y → Mi i),
      m ≤ k ∧ Function.Injective p ∧ (∀ i, ∃ u ∈ Mi i, ∃ w ∈ Mi i, u ≠ w) ∧
      ∀ t i, φ (fold c α t) i = ci i (evAt (p i) t) := by
  have := hman.t2
  exact thm_4_9_of_dense hIoD hArc hman c α hα hdense fun s s' h env henv =>
    holdsOn_image hinv h env henv

end ForestInput

end
