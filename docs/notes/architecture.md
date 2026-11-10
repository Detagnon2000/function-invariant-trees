# The derived architecture: layer specification and CDL formulation

Status: specification, 2026-10-08. Labels as elsewhere. Theorems referenced: phase1.md (Thms 4–8),
phase2.md (RC1–RC4, U, Prop A). Lean: `RegionFold.lean` (RC1).

---------------------------------------------------------------------------------------------------

## Part (a) — Layer specification of M1 ("RCF-LM", region-conditioned fold with learned measures)

### a.1 Input
A forest `F = {t_1, …, t_T}` of binary axis-aligned trees on `ℝ^d` (sklearn convention: go left iff `x_f ≤ θ`).
Each leaf `ℓ` of each tree carries a value `y_ℓ ∈ ℝ^K`: the class-probability vector for classifiers, or a score
for boosting. Forest semantics: `Eval(F) = (1/T) Σ_t eval(t_t)` (sklearn averaging; the averaging constant does
not affect invariance, see a.6).

### a.2 Layer 0 — leaf-box extraction (parameter-free, deterministic)
One top-down pass per tree. The root receives the box `(−∞, +∞]^d`. A node `(f, θ)` passes `hi_f ← min(hi_f, θ)`
to its left child and `lo_f ← max(lo_f, θ)` to its right child. Output per leaf: `(lo_ℓ, hi_ℓ) ∈ [−∞,∞]^{2d}`
(box `Π_f (lo_f, hi_f]`) and `y_ℓ`. This is the region-conditioned fold evaluated at the root region `ℝ^d`
(phase2 D13) with the node rule "restrict the region".
Cost: `O(#nodes · d)` time, `O(T · L · d)` memory (`L` = leaves per tree).

### a.3 Layer 1 — learned measures `μ_θ` (finitely additive by construction)
`J` measures. Each is a weighted product of one-dimensional Lebesgue–Stieltjes measures:
  `μ_j(Π_f (lo_f, hi_f]) = w_j · Π_{f=1}^d max(F_{jf}(hi_f) − F_{jf}(lo_f), 0)`,
  `F_{jf}(θ) = Σ_{m=1}^{M} π_{jfm} · σ((θ − m_{jfm}) / s_{jfm})`, with `F(−∞) = 0`, `F(+∞) = 1`.
- `σ` is the logistic function; `π_{jf·} = softmax(α_{jf·})`; `s_{jfm} = softplus(β_{jfm}) + 10⁻³`;
  `w_j ∈ ℝ` (signed).
- Parameters: `θ_μ = {α, m, β, w}`, i.e. `J·d·M·3 + J` scalars.
- Initialisation (forest-only, no data): the means `m_{jf·}` are placed at quantiles of the thresholds on
  feature `f` in the *training forests*, and the scales at the inter-quantile spacing.

**Lemma (finite additivity by construction). PROVED (paper).** For every parameter value, `R ↦ μ_j(R)` extends
from boxes to a countably additive signed measure on the Borel sets, hence to a finitely additive measure on `B`.
*Proof.* Each `F_{jf}` is a continuous CDF of a probability measure `ν_{jf}` on ℝ, so
`max(F(hi) − F(lo), 0) = ν_{jf}((lo, hi])`. The clamp matters: when `lo ≥ hi` the box is empty and must get mass 0,
but `F(hi) − F(lo) ≤ 0` would otherwise give a negative mass. Empty boxes do arise, e.g. under the rewrite
"insert a split implied by the ancestors", whose unreachable child gets an empty box; without the clamp, exact
invariance would fail. (This was found while designing the H1 test.) Then `μ_j = w_j · ⊗_f ν_{jf}` is a product measure, and its value on a box
is the product of the marginals. Restriction to `B` (finite disjoint unions of boxes) is finitely additive. ∎

Consequences:
- By RC1 (Lean) the per-tree output is exactly `∫ eval(t) dμ_j` and is `~`-invariant.
- By RC3 the forest output is `~_F`-invariant.
- Point masses (Stone-space probes at `c`, `c⁺`, `±∞`) arise only as limits `s → 0`. They are not needed:
  products of logistic-mixture densities separate points of `L¹(ν)` (they approximate box indicators
  boundedly a.e.), so the classical universality argument (phase2 §3) applies to this family.

### a.4 Layer 2 — forest embedding (linear in leaf values)
  `z_{j,k}(F) := (1/T) Σ_{t∈F} Σ_{ℓ ∈ leaves(t)} μ_j(box_ℓ) · y_{ℓ,k}  = ∫ Eval(F)_k dμ_j`,  `z ∈ ℝ^{J×K}`.
Here `κ_θ(y, R) = μ(R) ⊗ y` is linear in `y`. Any further linear mixing `M_j` is absorbed into the readout.
Cost: `O(T · L · d · J · M)` flops.
(For `T=30`, `L=64`, `d=30`, `J=16`, `M=4`: about 3.7 Mflop per forest.)

### a.5 Layer 3 — readout
`ρ_θ : ℝ^{JK} → ℝ`. Fixed standardisation of `z` (mean/std from training forests, not learned), then an MLP
`JK → 64 → 64 → 1` (GELU). Output: predicted test accuracy. Parameters `θ_ρ ≈ 64·(JK + 65) + 65`.

### a.6 Invariance guarantees (exact, independent of θ)
- **Tree level.** `t ~ t'` ⇒ equal per-tree outputs (RC1).
- **Forest level.** `Eval F = Eval F'` ⇒ `z(F) = z(F')`, because `z` is a linear functional of `Eval F` (RC3).
  This covers rewrites inside trees, reordering of trees, splitting a tree into equivalent pieces, and
  duplicating every tree (averaging semantics).
- **Not guaranteed.** Invariance under `G` (monotone reparametrisation): it is not a functional symmetry on
  `ℝ^d` (phase0 P4).
- **Numerical caveat.** In float32, "equal" means equal up to rounding; H1 measures this.

### a.7 Cross-dataset forest-only variant M1-x (approximate invariance; honest label)
Across datasets, feature identities and scales differ, and the model sees no data.
- Exchangeable measures: `F_{jf} = F_j` for every feature.
- A forest-intrinsic per-feature standardisation of thresholds: median and IQR of the forest's own thresholds
  on that feature, after removing trivially redundant splits.
This standardisation is a function of the forest's *syntax*, so M1-x is only approximately `~`-invariant
(inserting a redundant split can shift the statistics). Exact `~`-invariance plus data-free scale normalisation
would need statistics of `Eval F` itself (e.g. its set of essential thresholds), which costs a common refinement
of all trees. Deferred; recorded as a known gap.

### a.8 Cost summary
| Stage | Time per forest | Params |
|---|---|---|
| leaf boxes | `O(#nodes·d)` | 0 |
| measures on boxes | `O(T·L·d·J·M)` | `3JdM + J` |
| readout | `O(JK·64 + 64²)` | ≈ 10⁴ |
| training | Adam, MSE, early stopping on validation forests | — |

---------------------------------------------------------------------------------------------------

## Part (b) — CDL-style formulation

### b.1 The syntax monad (KNOWN, standard)
For the signature `Σ(Z) = A × Z × Z` (one binary operation `node_a` per test), the free monad `T_A` has
`T_A(Y) = DTree A Y` (Lean `DTree`). Its unit is `leaf`; its multiplication grafts trees onto leaves. A tree with
leaf values in `Y` is an element of `T_A(Y)`. `μ(Y + A × − × −) ≅ T_A(Y)` is the CDL "initial algebra" view
(Gavranović et al. 2024, Ex 2.12/2.14).

### b.2 The semantic monad: free models of the equational theory (KNOWN + phase1)
Let `E` be the equational theory of threshold trees: all identities valid in the semantic algebra.
- By phase1 Thm 4 (for `|Y| ≥ 2`), the `T_A`-algebras satisfying `E` are exactly the B-sets.
- The quotient monad `T_E := T_A / E` is the monad of the hyperaffine Lawvere theory `T_B` (Garner 2023,
  Def 3.15 / Prop 3.16).
- **Free algebras:** `T_B(Y) = Y[B]` — finite-partition-valued distributions (Garner Def 3.15, Rem 3.17), equivalently
  locally constant finite-image functions `S(B) → Y` (Boolean power; this equivalence is Stone duality / Bergman 1991,
  NOT stated in Garner — attribution corrected 2026-10-14, see AUDIT.md).
- **Monad structure:** the unit sends `y` to the constant function. Multiplication is the diagonal
  `Y[B][B] → Y[B]`, `Φ ↦ (p ↦ Φ(p)(p))`. So `T_B` is a submonad of the reader monad `(−)^{S(B)}`.
- **Eilenberg–Moore algebras** = B-sets (Garner Prop 3.16).
- **Semantics map:** `eval : T_A ⇒ T_B` is the quotient monad morphism. Phase1 Lemma 3(b) and Lean
  `exists_tree_of_cellFun` show it is surjective on each `Y`.

### b.3 Forests: combining with the bag monad
`Bag` = free commutative monoid monad; its algebras are commutative monoids. A forest is an element of
`Bag(T_A(Y))`. When `Y = ℝ^K`, forest semantics is
  `Bag(T_A Y) --Bag(eval)--> Bag(Y[B]) --Σ--> Y[B]`,
where `Σ` is the `Bag`-algebra structure of `Y[B]` (pointwise sum; `Y[B]` is a commutative monoid because `Y` is).
- There is a natural map `Bag ∘ T_B ⇒ T_B ∘ Bag`, `{f_i} ↦ (p ↦ {f_i(p)})`. Pointwise, it is the canonical
  transformation of a reader-type monad over `Bag`.
- The structure that classifies "B-actions on commutative monoids by monoid homomorphisms" is the tensor
  product `CMon ⊗ T_B` (models = commutative monoids with a commuting B-action; Bergman 1991 via De Faveri
  Rem 5.3 / Thm 5.8: V-valued sheaves).
- UNSURE: whether `Bag ∘ T_B ⇒ T_B ∘ Bag` satisfies all distributive-law axioms. Plausible since `T_B` is
  commutative (hyperaffine theories are commutative, Garner Lemma 4.3), but **not checked**. Nothing below
  depends on it: forest invariance (RC3) is proved directly.

### b.4 Algebra homomorphisms = finitely additive `κ` (RC1–RC2 as a universal property)
Let `Z` be a real vector space and `Meas(B, Z)` the finitely additive `Z`-valued set functions on `B`.
**B-set structure on `Meas(B,Z)`:** `b(l, r)(R) := l(R ∩ b) + r(R ∖ b)`. On *finitely additive* `l, r` the B-set
axioms hold (e.g. `b(l,l)(R) = l(R∩b) + l(R∖b) = l(R)`). On all of `Z^B` they do not, which is why the carrier
must be `Meas`. So `Meas(B, Z)` is a `T_B`-algebra, and in fact a `CMon ⊗ T_B`-model.

**Proposition (classification). PROVED (paper)**, as a reformulation of RC1–RC2:
(i) Since `Y[B]` is the free `T_B`-algebra on `Y`, `T_B`-algebra homs `Y[B] → Meas(B,Z)` correspond bijectively
    to arbitrary maps `κ : Y → Meas(B,Z)`, i.e. to kernels `κ(y, ·)` that are finitely additive for each `y`.
    The hom is `κ^#(f)(R) = Σ_y κ(y, R ∩ f^{-1}(y))` — exactly RC1's formula (Lean `rfold_eq_sum`).
(ii) The region-conditioned fold `T_A(Y) → Meas(B,Z)` is `κ^# ∘ eval`. Its node rule is the B-action of the
    generator `H_a` on `Meas`, i.e. it is the `T_A`-algebra structure on `Meas` induced by the B-action.
(iii) Forest invariance: `κ^#` is moreover a homomorphism of commutative monoids iff `κ` is additive in `y`.
    Then `Σ_t κ^#(eval t) = κ^#(Σ_t eval t)` (RC3).
(iv) RC2 (converse) says: if a fold into `Z^B` with the restriction node rule is `~`-invariant, its image lies in
    `Meas(B,Z)`, so it is one of the homs in (i).
*Proof of (i).* Freeness: Garner Prop 3.16 / Rem 3.17. The formula: both sides are `T_B`-homs agreeing on
generators (constant functions `y ↦ κ(y,·)`). ∎

### b.5 The implementation as a morphism of Para
Para(Smooth) (Gavranović et al. 2024 §3.1; Cruttwell et al. 2022): a 1-cell `X → Out` is a pair
`(Θ, f : Θ × X → Out)`. M1 is the composite of three 1-cells:
1. `eval_boxes : Bag(T_A ℝ^K) → Bag(List(Box × ℝ^K))` — parameter object `1` (no parameters).
2. `κ^#_θμ` evaluated at the root region — parameter object `Θ_μ`. It sends a list of `(box, y)` to
   `Σ μ_θ(box) ⊗ y`, which by (i)–(iii) equals `κ_θ^#(Eval F)(ℝ^d)`.
3. `ρ_θρ` — parameter object `Θ_ρ`.
Total parameters `Θ_μ × Θ_ρ`. Gradients flow through `μ_θ` to the measure parameters and, if desired, to the leaf
values and thresholds.

**Weight tying, in its extreme form.** By the universal property in b.4(i), a homomorphism out of a free algebra is
determined by its values on generators. So all learnable parameters sit in the *leaf map* `κ_θ` (on generators
`Y`). The node rule is **fixed by the theory** (the B-action on `Meas`) and has no parameters at all. In CDL
terms, the equations of the theory leave no freedom at internal nodes.

### b.6 What uses CDL machinery and what does not (G3, explicit)

| Ingredient | Uses CDL / categorical machinery? | Comment |
|---|---|---|
| Trees as `T_A(Y)`, models as folds | Yes (vocabulary) | Decorative alone (K2: = recursive nets) |
| Quotient monad `T_B`, free algebra `Y[B]`, algebras = B-sets | **Yes, essentially** | Taken from Garner/Bergman; identifies the space of invariant layers |
| Classification of invariant RCF layers as finitely additive `κ` (b.4) | **Yes** | Free-algebra universal property, applied to `Meas(B,Z)`; RC2 is the converse |
| "Parameters only at generators; node rule fixed" | **Yes** | Direct consequence of freeness; the sharpest CDL-style design statement here |
| No-go for finite-dimensional carriers (phase1 Thms 5–6) | Partly | Stone duality and topology / linear algebra; the B-set structure organises the proof |
| Para formulation (b.5) | Bookkeeping only | Decorative: any ML framework expresses the same composite |
| 2-categorical / lax-algebra machinery of Gavranović et al. | **No** | Not used |
| Bag/T_B combination (b.3) | Partly; distributive-law axioms UNSURE | Forest invariance proved directly |
| Finite additivity by construction (a.3) | **No** | Measure theory (product of Lebesgue–Stieltjes measures) |
| Universality (phase2 U) | **No** | Classical functional analysis |
| `~_D` variants | **No** | Collapse to prediction vectors |

---------------------------------------------------------------------------------------------------

## Addendum (2026-10-13) — hard-vote leaf map with tie rule (M1h, canonical from now on)
Leaf map: `y ↦ onehot(argmax y)`. **Tie rule:** if `y_0 = y_1` exactly (a 0.5/0.5 leaf), the leaf contributes half a vote
to each class: `y ↦ (0.5, 0.5)`.
- Rationale: makes the map symmetric in the classes at ties instead of inheriting sklearn's arbitrary "class 0 wins".
- Cost (documented, not a study): sklearn's `predict` sends ties to class 0, so with TRUE measures the tie-rule map no
  longer reproduces exact accuracy at tie leaves. Oracle R² on the synthetic laws: 0.986 (gmm5; 67/2623 tie leaves,
  max |Δacc| 0.057) and 0.996 (checker2; 55/2766, max 0.020), down from exactly 1.0.
- Scope: the rule applies to EXACT ties only. It does **not** remove the float32-export fragility found in H8: exported
  ties drift to e.g. 0.50000001, are no longer exact, and still flip. A tolerance-based tie rule would address that, but
  it is not used.
- Invariance: tree-level invariance is unaffected (RC1 holds for any leaf map). Forest-level invariance is still not
  guaranteed (per-tree votes are not additive across trees).
