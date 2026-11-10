# Phase 2 — Region-conditioned folds, universality, comparison of options, dataset-relative equivalence

Status: working notes, 2026-10-08.
Labels: PROVED (Lean) / PROVED (paper) / KNOWN (cite) / CONJECTURE / UNSURE.
Lean (all build, no `sorry`, axioms ⊆ {propext, Classical.choice, Quot.sound}):
`Tree, LinearFold, Additive, Points` (Phase 1) + `Grid, Idempotent, RegionFold` (Phase 2).
Notation as in phase1.md: `B` = threshold algebra, `S(B)` its Stone space, `Y[B]` = step functions, `~` exact
functional equivalence, `~_F` forest equivalence, `~_D` dataset-relative equivalence, `G` monotone group.

---------------------------------------------------------------------------------------------------

## 1. Definitions

**D12 (region family).** `𝓡 ⊆ B` closed under `R ↦ R ∩ H_a` and `R ↦ R ∩ H_a^c` (e.g. `𝓡 = B`, or the half-open
boxes `Π_f (α_f, β_f]`, `α_f ∈ [−∞,∞)`, `β_f ∈ (−∞,∞]`, together with ∅).

**D13 (region-conditioned fold, RCF).** Carrier `Z^𝓡` (functions from regions to a vector space `Z`).
Leaf rule `c(y) := (R ↦ κ(y, R))` with `κ : Y × 𝓡 → Z`. Node rule with combiner `γ`:
`α_a(l, r) := (R ↦ γ(l(R ∩ H_a), r(R ∩ H_a^c)))`. The *additive RCF* has `γ = +`. The *output* of an RCF on `t` is
`⦇c,α⦈(t)(ℝ^d)`. It is computed top-down: the root receives `ℝ^d`, each node passes `R ∩ H_a` and `R ∩ H_a^c` to
its children, and the leaves return `κ(y_ℓ, box_ℓ)`. So `output(t) = Σ_{leaves ℓ} κ(y_ℓ, box_ℓ)`.
(Lean: `rfold`, with `𝓡 = Set X`.)

**D14 (learned measures).** For `Y = ℝ^k` (leaf score vectors) and `j = 1..J`:
`μ_j(Π_f (α_f, β_f]) := w_j Π_f (F_{jf}(β_f) − F_{jf}(α_f))`, with learnable CDFs `F_{jf}` (e.g. mixtures of
logistics), and `κ(y, R) := Σ_j μ_j(R) M_j y` (`M_j` learnable matrices). Special cases:
- an atom at a real point `c`: `F(θ) = 1[θ ≥ c]`;
- an atom at `c⁺`: `F(θ) = 1[θ > c]`;
- atoms at `±∞`: limits.
So Stone-space probes are the atomic special case.

## 2. Region-conditioned folds compute integrals

**Theorem RC1. PROVED (Lean: `rfold_eq_sum`, `rfold_invariant`).** Let `X` be any set, `test` any interpretation,
`κ(y, ·)` finitely additive on `Set X` (`κ(y,∅) = 0`, additive on disjoint unions). Then for every finite
`S ⊇ leafVals(t)` and every `R`:
  `rfold(t)(R) = Σ_{y ∈ S} κ(y, R ∩ {x : eval(t)(x) = y})`,
and `t ~ t' ⇒ rfold(t) = rfold(t')`, as whole functions of `R`.
For `κ(y,R) = μ(R) y` with `μ` a finitely additive `ℝ^{m×k}`-valued measure, this reads
`rfold(t)(R) = ∫_R eval(t) dμ`.

**Theorem RC2 (converse). PROVED (paper).** Let `𝓡 = B` and `γ = +`. The additive RCF is `~`-invariant as a carrier
element (`rfold t = rfold t'` whenever `t ~ t'`) iff every `κ(y, ·)` is finitely additive on `B`.
*Proof.* (⇐) RC1. (⇒) The equivalence `node(a, leaf y, leaf y) ~ leaf y` gives
`κ(y, R ∩ H_a) + κ(y, R ∩ H_a^c) = κ(y, R)` for all `R ∈ B` and all `a` ("split additivity"). Taking
`R = H_a` gives `κ(y, ∅) = 0`. For disjoint `b, b' ∈ B`, let `T` be the finitely many thresholds used by
`b, b'`. Iterating split additivity over `T` gives `κ(y, R) = Σ_{cells C of T} κ(y, R ∩ C)` for every `R ∈ B`.
Each cell lies in `b`, in `b'`, or misses both, so `κ(y, b ⊔ b') = κ(y, b) + κ(y, b')`. ∎

**Corollary RC3 (forests). PROVED (paper).** If moreover `κ(y, R)` is additive in `y` (ℝ-linear, for continuous
learners), then `Φ(F) := Σ_{t∈F} rfold(t)(ℝ^d) = ∫ Eval(F) dμ` is `~_F`-invariant.
Combined with phase1 Thm 8(b): additive RCFs with `κ` linear in `y` realise **exactly** the ℝ-linear
forest-invariant additive encoders. Every finitely additive matrix measure on `B` occurs, and boxes suffice as
regions because every `b ∈ B` is a finite disjoint union of boxes.
If instead `κ(y,R) = Σ_j μ_j(R) g_j(y)` with `g_j` non-linear, the per-tree RCF is still `~`-invariant (RC1), but
summing over trees is **not** `~_F`-invariant (phase0 P2 witness with `g` non-additive). Tree-level and
forest-level invariance therefore impose different constraints on the leaf map.

**Proposition RC4 (how RCFs escape phase1 Thms 5–6). PROVED (paper).**
(a) The additive RCF is a *linear* fold: `α_a(l,r) = P_a l + Q_a r` with `(P_a l)(R) = l(R ∩ H_a)` and
    `(Q_a r)(R) = r(R ∩ H_a^c)`. On finitely additive set functions, `P_a + Q_a = id`, `P_a² = P_a`, and the
    `P_a` commute. More generally `β(b) l := l(· ∩ b)` is a Boolean hom from `B` to idempotent endomorphisms.
    This is exactly the commuting-idempotent structure of Thm 5, which Lean derives from invariance for any
    linear fold (`invariant_sum`, `invariant_idem`, `invariant_comm`, on the direction space).
(b) Thm 5's conclusion fails only because the carrier is infinite-dimensional. In finite dimension, `β(B)` would
    be a finite Boolean algebra of projections with at most `dim` atoms (Lean: `card_le_finrank_of_orthogonal`,
    `patE_mul_patE_of_ne`). Here `β` is injective whenever `μ` charges every non-empty `b`.
    Precisely: the image of the RCF spans a finite-dimensional space iff `μ` is purely atomic with finitely many
    atoms `p_1..p_m ∈ S(B)`. Then `rfold(t)(R) = Σ_i M_i 1[p_i ∈ R] eval_{p_i}(t)`, which is exactly the probe
    form (★).
    (⇐ is immediate. ⇒: if for every `n` there are disjoint `b_1..b_n` with `μ(· ∩ b_i) ≢ 0`, the images of
    the trees `1_{b_i}·y` are linearly independent: evaluate at regions `R ⊆ b_j`. Otherwise there is a maximal
    disjoint family of such `b_i`. Each `b_i` is then "minimal": for every `b' ⊆ b_i`, one of `b'`, `b_i ∖ b'` is
    `μ`-null. So `{b' : μ(· ∩ b_i ∩ b') ≢ 0}` is an ultrafilter `p_i`, and `μ = Σ_i μ(b_i) δ_{p_i}`.)
(c) Thm 6 does not apply: the carrier is not a finite-dimensional manifold.
(d) phase1 Thm 4 still applies (RCFs are invariant). They factor through germs at all points of `S(B)`, and
    integrals need all points, which is consistent.
(e) Computation is finite: only `rfold(t)(ℝ^d)` is needed, obtained in one top-down pass, so cost is finite
    although the carrier dimension is infinite.

**G3 for RC1–RC4: WEAK PASS.** The categorical analysis (phase1 Thms 4–6) predicted that an expressive invariant
fold needs an infinite-dimensional carrier, and pointed to the exponential `Z^𝓡` (an algebra on a function space,
i.e. a fold with an accumulating "region" parameter). The theorems themselves are elementary measure theory, and
computing tree integrals by top-down traversal is KNOWN in practice (Friedman 2001 partial dependence; TreeSHAP,
Lundberg et al. 2020). New here: the characterisation RC2/RC4 of invariant additive RCFs and their placement
relative to the finite-dimensional no-go theorems.

## 3. Universality — classical

**Conjecture U.** Fix bounds: at most `T` trees, depth at most `D`, thresholds in `[−M, M]`, leaf
values in a compact `Y₀ ⊂ ℝ^k`. Let `𝒦 := {Eval(F)}` for such forests, and `ν` a probability measure on `ℝ^d` with
an everywhere-positive density. For every `G : 𝒦 → ℝ` continuous in the `L¹(ν)` topology and every `ε > 0` there
are `N`, box indicators `h_1..h_N` (i.e. learned measures `dμ_j = h_j dν`, a special case of D14) and an MLP `ρ`
with `sup_F |G(F) − ρ(∫ Eval F dμ_1, …, ∫ Eval F dμ_N)| < ε`.

**Status: KNOWN (classical). Not re-proved.** It follows from:
1. `𝒦` is compact in `L¹(ν)`. It is the continuous image of the compact parameter space (finitely many tree
   shapes × thresholds × leaf values): moving a threshold changes `Eval F` only on a slab of vanishing `ν`-measure.
2. The functionals `f ↦ ∫ f h dν`, `h` a box indicator, are continuous and separate points of `L¹(ν)` (π-λ).
   On `Y[B]` the `L¹(ν)` topology is Hausdorff and identifies exactly the `~_F` classes, because non-empty
   elements of `B` have positive Lebesgue measure.
3. Stone–Weierstrass: polynomials in finitely many such functionals are dense in `C(𝒦)`, so `G ≈ ρ₀` composed
   with finitely many integrals, for some continuous `ρ₀`.
4. MLPs approximate `ρ₀` uniformly on compacts: Leshno, Lin, Pinkus, Schocken, *Neural Networks* 6 (1993)
   861–867 (VERIFIED).
Steps 2–4 are exactly the universality theorems for neural functionals on compact subsets of normed/locally
convex spaces: Stinchcombe, "Neural network approximation of continuous functionals and continuous functions on
compactifications", *Neural Networks* 12(3) (1999) 467–477, doi:10.1016/S0893-6080(98)00108-7 (VERIFIED via
Crossref); Chen & Chen, "Universal approximation to nonlinear operators by neural networks with arbitrary
activation functions and its application to dynamical systems", *IEEE TNN* 6(4) (1995) 911–917,
doi:10.1109/72.392253 (VERIFIED; issue/last page from secondary record).
**G3: FAIL.** Classical functional analysis; no categorical content.

**Caveats (what U does not give).**
- The choice of topology is a modelling assumption. Targets discontinuous in `L¹(ν)` are excluded: values at a
  specific point, anything sensitive to `c⁺` versus `c`, hard-threshold accuracies at ties.
- There are no rates: `N` may be astronomically large.
- Compactness needs a bounded forest size.

**Proposition A (single-tree accuracy is an RCF). PROVED (paper).** For a classification tree `t` (leaf labels in
`[K]`) and a data distribution `P` on `ℝ^d × [K]`:
`acc_P(t) = Σ_{leaves ℓ} P(X ∈ box_ℓ, Y = y_ℓ) = rfold(t)(ℝ^d)` with `κ(y, R) := P(X ∈ R, Y = y)`, which is
finitely additive (RC1).
For a forest, `acc_P(F) = ∫ ⟨onehot(argmax Eval F(x)), P(Y = · | x)⟩ dP_X`. This is linear in the hard classifier
`h_F` but not in `Eval F`, and computing it exactly needs the common refinement of all trees (exponential in `T`).
Consequence for Phase 3: on a fixed dataset, single-tree accuracy is computed *exactly* by an RCF whose learned
measures equal the joint law of `(X, Y)`. Learning RCF measures from (tree, accuracy) pairs is learning `P`.

## 4. Comparison of the four options

Notation: a forest has `T` trees, `L` leaves per tree, depth `D`; `d` features; `J` learned measures; `P` probes.

| Option | Invariance | Expressivity | Cost per forest |
|---|---|---|---|
| **(A) RCF / learned measures** | Exact `~` per tree (RC1); exact `~_F` if `κ` is linear in leaf values (RC3) | Exactly the ℝ-linear forest-invariant encoders (RC3 + Thm 8); with an MLP readout, universal for `L¹(ν)`-continuous targets on bounded forests (U, classical). No rates. | `O(T·L·(D + d·J))`: leaf boxes in one top-down pass, product-measure box masses in `O(d)` each. Differentiable in thresholds, leaf values and measure parameters. |
| **(B) Stone-space probes** (`P` points incl. `c⁺`, `±∞`) | Exact `~`, `~_F` | The atomic case of (A): depends only on `P` values. With fixed `P`, not separating and not universal. Integrals are approximated by grid probes with error `O(T·L·δ)`, needing `P ~ δ^{-d}` (curse of dimension). Probe *locations* get zero gradient almost everywhere (piecewise constant), so they are not trainable by SGD. `c⁺`/`±∞` points matter only at exact ties. | `O(P·T·D)` |
| **(C) Canonicalisation + arbitrary learner** | Exact (canonical form injective on classes) | Complete in principle (any function of the class; universal syntax learners, Hammer 1999). Inductive bias is poor: the canonical form jumps discontinuously when thresholds cross. | Canonical tree over all thresholds: up to `Π_f (n_f + 1)` cells, exponential in `d`. DAG forms (ROBDD/ADD) depend on the variable order. Forest level must canonicalise `Eval F` (P2): exponential in `T`, and a minimal tree is NP-hard (Vidal & Schiffer 2020; Zantema & Bodlaender 2000). Feasible only for toy forests. |
| **(D) Non-invariant baselines** (hand-crafted statistics; Tree-LSTM/GNN on syntax + DeepSets; rewrite augmentation) | Only tree permutation (for set models); none for `~` | Universal on syntax (Hammer, in probability); can learn approximate invariance from rewrite augmentation | `O(T·nodes)`; cheapest |

Ranking (CONJECTURE, to be tested in Phase 3): (A) ≥ (B) in sample efficiency, because measures are smooth and
trainable. (C) is impractical beyond toys. (D) is a strong baseline when the target correlates with simple
statistics, as Unterthiner et al. 2020 found for CNN zoos.

## 5. Dataset-relative equivalence `~_D`

**Setting.** `D ⊂ ℝ^d` finite (e.g. training inputs) with pairwise distinct points; `t ~_D t'` iff
`eval t|_D = eval t'|_D`.

**Prop D1. PROVED (paper).** `B_D := {b ∩ D : b ∈ B} = P(D)`, since distinct points are separated by a threshold
and each point is isolated by a box. So `S(B_D) ≅ D`, discrete and finite. Consequences, by the same proofs as in
phase1 and §2:
- `~_D`-invariant folds factor through the prediction vector `(eval t(x))_{x∈D}`, which is trivial.
- Affine `~_D`-invariant folds into `ℝ^k` probe at most `k` points of `D`.
- `~_D`-invariant additive RCFs are weighted sums `Σ_{x∈D∩R} w_x(eval t(x))`.
- The canonical form is the prediction vector itself: `|D|·k` numbers, cost `O(|D|·D·T)`, injective on
  `~_D`-classes.

**All four options collapse to "functions of the prediction vector on `D`".** The structure theory becomes
trivial. **G3: FAIL.** Category theory adds nothing under `~_D`.

**Prop D2 (monotone symmetries become exact). PROVED (paper, from Lean `eval_relabel`).** Let
`G_D := {g ∈ G : g_f(x_f) = x_f for all x ∈ D and all f}`. Then `g·t ~_D t` for `g ∈ G_D`: thresholds can move
freely within gaps of the projected data coordinates. The full group `G` acts jointly on pairs
`(tree, dataset)`, with `eval(g·t)(g·x) = eval(t)(x)`. A maximal invariant for that joint action on thresholds is
the **rank encoding** `θ ↦ #{x ∈ D : x_f ≤ θ}`, a canonical form for the monotone part. This makes forests trained
on different datasets comparable, and it is the right input normalisation for cross-dataset tasks. The informal
"monotone reparametrisation" is an exact symmetry of `~_D` (and of the joint action), **not** of `~` (phase0 P4).

**Continuous region `Ω`** (e.g. the data support): `B_Ω := {b ∩ Ω}`, whose Stone space is the closed subspace of
`S(B)` of points adherent to `Ω`. Everything in §2–4 carries over with measures and probes supported in `Ω̄`.

**What changes for the tasks (honesty constraint).** If the model may see *labelled* held-out points, test
accuracy is computable exactly from the prediction vector, and the task is trivial. Phase 3 must restrict inputs to
the forest, optionally with *unlabelled* training inputs or training labels, and keep test data hidden.

## 6. G3 summary (Phase 2)

| Result | G3 |
|---|---|
| RC1–RC4 (RCF = integrals; exact characterisation; escape via infinite-dimensional exponential carrier) | WEAK PASS: the categorical no-go (Thms 5–6) dictated the exponential carrier; the proofs are elementary |
| Conjecture U | FAIL: classical (Stinchcombe 1999; Chen & Chen 1995; Leshno et al. 1993) |
| Prop A | FAIL: elementary, but a useful exactness statement |
| Option comparison | no categorical content |
| `~_D` (D1, D2) | FAIL: the structure collapses to prediction vectors and rank encoding |

Overall honest assessment (CONJECTURE): the categorical analysis contributed a correct *map* of the design space.
The one non-trivial structural statement is the no-go "finite-dimensional or connected equational invariance =
finitely many probes", and its escape route. The architecture that comes out of it, integrals of forest functions
against learned box measures, is simple and partly known in other guises.

## 7. Phase 3 plan

See `preregistration/phase3_plan.md`.
