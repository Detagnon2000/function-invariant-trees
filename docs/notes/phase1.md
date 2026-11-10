# Phase 1 — Symmetry structure of tree space: B-sets, Stone points, and the conjectures C1, C2

Status: working notes, 2026-10-08.
Labels: PROVED (Lean) / PROVED (paper) / KNOWN (cite) / CONJECTURE / UNSURE.
Lean files: `ForestInput/{Tree,LinearFold,Additive,Points}.lean` — build clean, no `sorry`, axioms only
`propext, Classical.choice, Quot.sound` (checked with `#print axioms`). Reading notes: literature-search notes, not included in this release.
Phase-0 decisions in force: K1, K2; the relations `~` (exact functional), `~_D` (dataset-relative) and
`G`-orbits (monotone reparametrisation) are kept separate. **Everything below concerns `~` only**, except
where `G` is mentioned explicitly.

---------------------------------------------------------------------------------------------------

## 1. Step 1 — what the sources prove (precise)

**1.1 Bergman, "Actions of Boolean rings on sets", Algebra Universalis 28 (1991) 153–187.**
Full text NOT obtained (no copy at math.berkeley.edu/~gbergman/papers/; paywalled). Statements below come from
the zbMATH review written by Bergman himself and from quotations with numbering in Garner and De Faveri.
- Def 7 (B-set): a set `X` with `B × X × X → X`, `(b,x,y) ↦ b(x,y)`, satisfying
  B1 `b(x,x)=x`; B2 `b(b(x,y),z) = b(x,z) = b(x,b(y,z))`; B3 `(1−b)(x,y) = b(y,x)`; B4 `0(x,y)=y`;
  B5 `b(c(x,y),y) = (bc)(x,y)`. Intended model: global sections of a sheaf on Spec B, `b(s,t)` = `s` on
  supp(b), `t` elsewhere.
- Prop 11: B1–B5 imply the commutation law `a(b(r,s),b(t,u)) = b(a(r,t),a(s,u))`.
- Thm 12: global sections give an equivalence between sheaves of sets on Spec B **with non-empty set of global
  sections** and **non-empty** B-sets. Variant: B-actions on algebras of a variety V ↔ V-valued sheaves.
- The free B-set on a set A is the bounded Boolean power `A[B]*`.
- B-set varieties (+ trivial) form the least non-trivial hypervariety (Taylor's sense).
- NOT confirmed (needs full text): an explicit statement that a B-set embeds in the product of its stalks;
  presentations by generators of B. (Both follow from Thm 12 by standard sheaf theory / are proved directly
  below.)

**1.2 Garner, "Cartesian closed varieties I: the classification theorem", arXiv:2302.04402 v2, §3 (read in full).**
- Def 3.1: B-set axioms (equivalent form): `b(x,x)=x`, `b(b(x,y),z)=b(x,z)`, `b(x,b(y,z))=b(x,z)`, `1(x,y)=x`,
  `b′(x,y)=b(y,x)`, `(b∧c)(x,y)=b(c(x,y),y)`.
- Prop 3.2: with `x ≡_b y :⇔ b(x,y)=y`: (i) `≡_b` ⊆ `≡_c` for `c ≤ b`; (ii) `≡_1` is equality, `≡_0` total;
  (iii) `≡_b ∩ ≡_c ⊆ ≡_{b∨c}`; (iv) ∀x,y,b ∃z: `z ≡_b x`, `z ≡_{b′} y`. Conversely any such family comes from a
  unique B-set; homomorphisms = maps preserving every `≡_b`.
- Remark 3.3: `⟦x=y⟧ = {b : x ≡_b y}` is an ideal; a B-set is an Idl(B)-valued set with *total* equality —
  the paper's only sheaf content. **No Stone space, stalks, or product-of-stalks embedding in this paper.**
- §3.2: for finite `B = P(n)`, B-sets = n-fold products of sets (citing Johnstone).
- Prop 3.16 / Remark 3.17: B-Set is the variety of the theory `T_B` (`T_B(I)` = maps `I → B` whose support is a
  finite partition); the free B-set on `X` is the set of finite-partition-valued distributions `X → B`
  (equivalently — our inference, not stated there — locally constant maps `Spec B → X` with finitely many
  values, i.e. the Boolean power).
- §4: hyperaffine theories (Def 4.1); finitary hyperaffine ⇔ `≅ T_B` (Prop 4.2); `BAlg ≃ HAff^ω ≃ (B-Var)^op`
  (Thm 4.9).

**1.3 De Faveri, "Rings and Boolean algebras as algebraic theories", arXiv:2503.04430 v3, §5 (read in full; preprint).**
- Hyperaffine (Def 2.7) = idempotent, commutative theory in which every operation splits.
- Lemma 3.3 (= Garner Prop 4.4): `T(2)` of a hyperaffine theory is a Boolean algebra.
- Lemma 5.4: B1–B5 ⇔ R1–R5, where R2 is mediality `b(c(x,y),c(z,w)) = c(b(x,z),b(y,w))` and R5 the
  rectangular-band law `b(b(x,y),b(z,w)) = b(x,w)`.
- Cor 5.5: models of a hyperaffine theory `T` are exactly the `T(2)`-sets.
- §5.1, Thm 5.8 (= Bergman Thm 12): for `X ≠ ∅`, B-set structures on `X` ↔ sheaves `S : B^op → Set` on the
  **poset** `B` (`S(b) ≅ S(c) × S(d)` for `b = c ∨ d`, `cd = 0`) with `X ≅ S(1)`. No topological space used.

**1.4 Bezhanishvili, Marra, Morandi, Olberding, "Idempotent generated algebras and Boolean powers of commutative
rings", arXiv:1306.3141; Algebra Universalis 73(2) (2015) 183–204 (read in full, arXiv v1).**
- Def 2.4 / Lemma 2.5: `R[B]` = free commutative R-algebra on idempotents indexed by B, modulo Boolean
  relations; universal for Boolean homs `B → Id(S)`.
- Thm 2.7: Specker R-algebra ⇔ `≅ R[B]` ⇔ `≅` Boolean power `C(X, R_disc)`, `X` the Stone space of `B`
  (isomorphism `y_e ↦ χ_e`).
- Lemma 3.2: `Id(R[B]) ≅ Id(R)[B]`; `= B` iff R indecomposable. Thm 3.8 / Cor 3.9: for R indecomposable,
  Specker R-algebras ≃ BA ≃ Stone^op. Prop 3.11: R-algebra homs `R[B] → R` ↔ points of the Stone space.
- Cites Bergman 1972: a Boolean power is a free R-module with a basis of idempotents.
- **Nothing on linear functionals or finitely additive measures.**

## 2. Definitions

Fix `d ≥ 1`, tests `A = [d] × ℝ`, `H_{(f,θ)} = {x ∈ ℝ^d : x_f ≤ θ}`, leaf set `Y`.

**D7.** `B` := the Boolean subalgebra of `P(ℝ^d)` generated by `{H_a : a ∈ A}` (finite unions of boxes with
half-open sides `(α, β]`, `α ∈ [−∞,∞)`, `β ∈ (−∞, ∞]`). `S(B) := Hom_BA(B, 2)` (ultrafilters), with the
Stone topology (basic clopens `[b] = {p : b ∈ p}`).

**D8.** A *pattern* is `s : A → Bool`. It is *consistent* if for every `f` and `θ ≤ θ'`,
`s(f,θ) = 1 ⇒ s(f,θ') = 1`. For `p ∈ S(B)`, `s_p(a) := [H_a ∈ p]`. `eval_p(t) := evalPat s_p t` (Lean:
`DTree.evalPat`). For `x ∈ ℝ^d`, `p_x := {b : x ∈ b}` and `eval_{p_x}(t) = eval(t)(x)`.

**D9.** `Y[B]` := step functions `ℝ^d → Y` over `B` (finitely many values, each fibre in `B`) — equivalently,
locally constant maps `S(B) → Y` with finite image (Boolean power). B-action: `b(f,g) := f` on `b`, `g` off `b`.

**D10.** For a B-set `W` and `p ∈ S(B)`: `m ≡_p m'` iff `∃ b ∈ p: b(m,m') = m'` (i.e. `m ≡_b m'`);
stalk `W_p := W/≡_p`.

**D11.** An `F`-algebra `(M, c, α)` is `c : Y → M`, `α_a : M × M → M` (`a ∈ A`); its fold is `⦇c,α⦈ : Tree → M`.
It is *~-invariant* if `t ~ t' ⇒ ⦇c,α⦈ t = ⦇c,α⦈ t'`. Its *image algebra* is `W := ⦇c,α⦈(Tree)`.

## 3. Results

### Lemma 1 (finite case: every consistent pattern is a real point). PROVED (Lean: `consistent_realized`).
For a finite set `T` of tests and a pattern consistent on `T`, there is `x ∈ ℝ^d` with
`[x_f ≤ θ] = s(f,θ)` for all `(f,θ) ∈ T`. (Lean proves it for any linearly ordered `R` with no maximum.)

### Lemma 2 (points of S(B)). PROVED (paper).
`p ↦ s_p` is a bijection from `S(B)` onto the consistent patterns. Consequently `S(B) ≅ Π_{f≤d} L`, where `L`
is the set of up-sets of `ℝ`: `∅` ("+∞"), `ℝ` ("−∞"), `[c,∞)` (the real point `c`) and `(c,∞)` (the point
`c⁺`, "just right of `c`"); i.e. `L = {−∞} ∪ {c, c⁺ : c ∈ ℝ} ∪ {+∞}` ordered by `c < c⁺ < c'` for `c < c'`.
*Proof.* `s_p` is consistent because `H_{f,θ} ⊆ H_{f,θ'}` for `θ ≤ θ'` and ultrafilters are up-closed.
Injective: `B` is generated by the `H_a`, and an ultrafilter is determined by which generators it contains.
Surjective: given consistent `s`, let `p := {b ∈ B : b ⊇ λ_F}` for some finite `F ⊆ A`, where
`λ_F := ⋂_{a∈F, s(a)=1} H_a ∩ ⋂_{a∈F, s(a)=0} H_a^c`. By Lemma 1 every `λ_F` is non-empty, and
`λ_F ∩ λ_G = λ_{F∪G}`, so `p` is a proper filter. It is an ultrafilter: each `b ∈ B` is a Boolean combination of
finitely many generators `F`, and `λ_F` is an atom of the finite algebra they generate, so `λ_F ⊆ b` or
`λ_F ⊆ b^c`. Also `s_p = s`. Up-sets: `U_f := {θ : s(f,θ) = 1}` is an up-set of `ℝ`, and every up-set is one of
the four listed kinds; independence across features is immediate. No choice principle used. ∎
(The description of the Stone space of an interval algebra as a compact linearly ordered space is KNOWN in
general — Koppelberg, *Handbook of Boolean Algebras* vol. 1, §15 [UNVERIFIED section]; the above is
self-contained.)

### Lemma 3 (semantic algebra = Boolean power = free B-set). PROVED (paper) + KNOWN.
(a) For every `t`, every `y`, `eval_p(t) = y ⇔ R_y(t) ∈ p`, where `R_y(t) := eval(t)^{-1}(y) ∈ B`.
(b) `eval(Tree) = Y[B]`.
(c) `t ~ t' ⇒ eval_p t = eval_p t'` for every `p ∈ S(B)`.
(d) `Y[B]` with the action of D9 is the free B-set on `Y` (via constants) — KNOWN (Bergman 1991, via review;
Garner Remark 3.17). Under it, `node_a = H_a(−,−)`.
*Proof.* (a) Induction: `R_y(node(a,l,r)) = (H_a ∩ R_y(l)) ∪ (H_a^c ∩ R_y(r))`, and ultrafilters respect
`∩, ∪, ^c`. (b) "⊆": `R_y(t) ∈ B` by the same recursion. "⊇": a step function `f = Σ y_i 1_{b_i}` uses finitely
many thresholds `T`; the complete tree testing all of `T` in a fixed order has one leaf per pattern on `T`;
label it by `f` on the corresponding cell (arbitrary if the cell is empty). (c) `t ~ t'` gives
`R_y(t) = R_y(t')` as sets, hence as elements of `B`; apply (a). ∎

### Theorem 4 (C1, general form). PROVED (paper), from KNOWN ingredients.
Let `(M,c,α)` be an `F`-algebra whose fold is `~`-invariant, `W` its image algebra. Then:
(i) `W` carries a unique B-set structure with `H_a(−,−) = α_a|_W` for all `a`;
(ii) `W → Π_{p∈S(B)} W_p` is injective;
(iii) for every tree `t` and `p ∈ S(B)`: `[⦇c,α⦈ t]_p = [c(eval_p t)]_p`.
Hence **every invariant fold factors through evaluation at the points of `S(B)`**:
`⦇c,α⦈ t` is the unique `w ∈ W` whose germ at each `p` is the germ of `c(eval_p t)`.
Conversely, any B-set `M` with any `c : Y → M` gives an invariant fold (by (iii) and Lemma 3(c)).
Moreover (for `|Y| ≥ 2`) the algebras `(M,c,α)` satisfying **all identities** (with variables) valid in the
semantic algebra are exactly those for which `α` extends to a B-action on `M`.
*Proof.* (i) By P1 (phase0.md), `⦇c,α⦈ = h ∘ eval` with `h : Y[B] → W` a surjective `F`-algebra hom. Each
`b ∈ B` is `b(f,g) = τ_b(f,g)` for a tree context `τ_b` built from node operations (e.g.
`(H_a ∧ H_{a'})(f,g) = node_a(node_{a'}(f,g), g)`, `H_a^c(f,g) = node_a(g,f)`). Define `b(w,w') := τ_b^M(w,w')`
on `W`. It is independent of the choice of `τ_b`, and the B-set axioms hold, because
`τ_b^M(h f, h g) = h(τ_b(f,g))` and both facts hold in `Y[B]`. Uniqueness: `b` is forced by the `H_a`.
(ii) If `[m]_p = [m']_p` for all `p`, pick `b_p ∈ p` with `m ≡_{b_p} m'`. By compactness of `S(B)`, finitely
many `[b_{p_j}]` cover it, so `⋁_j b_{p_j} = 1`. Garner Prop 3.2(iii),(ii) give `m ≡_1 m'`, i.e. `m = m'`.
(iii) Induction on `t`. If `H_a ∈ p`: `H_a(m, H_a(m,n)) = H_a(m,n)` (axiom 3), so `α_a(m,n) ≡_{H_a} m`, so
`[α_a(m,n)]_p = [m]_p`. If `H_a ∉ p`: `H_a^c ∈ p` and `H_a^c(n, H_a(m,n)) = H_a(H_a(m,n), n) = H_a(m,n)`, so
`[α_a(m,n)]_p = [n]_p`. Combine with `eval_p(node(a,l,r)) = eval_p(l)` or `eval_p(r)`.
Converse: in a B-set, (ii)–(iii) hold for the fold, and `eval_p` is `~`-invariant.
"Moreover": `Y[B]` is the free B-set on `Y` and, for `|Y| ≥ 2`, satisfies exactly the B-set identities. Proof:
every B-set is a subdirect product of its stalks (ii), and in a stalk at `p` each term evaluates to the variable
selected by `p`. An identity failing at `p` (selected variables `i ≠ j`) is refuted in `Y[B]` by
`x_i ↦ const y`, other variables `↦ const y'`, `y ≠ y'`. ∎
**Answer to C1: TRUE, in the corrected form "factors through germs at points of `S(B)`" (Theorem 4).** The
factorisation is through the *stalks* `W_p`, not through `Y`: `c_p := [c(−)]_p : Y → W_p` may identify leaf
values differently at different points.
Status: the general B-set theory is KNOWN (Bergman 1991 Thm 12; Garner Prop 3.2, Rem 3.17). Its application to
threshold-tree folds — Lemma 2's description of the points and the identification of invariant folds with
B-set quotients of `Y[B]` — is routine. I found it in none of the four sources (CONJECTURE: not in the
literature in this form).

### Theorem 5 (C1 for finite-dimensional affine folds). PROVED (paper); core formula PROVED (Lean, finite tests).
Let `V = ℝ^k`, `c : Y → V` arbitrary, `α_a(l,r) = P_a l + Q_a r + v_a` affine. Suppose the fold is
`~`-invariant, with image `W`. Let `w₀ ∈ W` and `U := aff(W) − w₀`, a subspace with `n := dim U ≤ k`. Then there
are `m ≤ n` **distinct** points `p_1, …, p_m ∈ S(B)` and non-zero commuting idempotents `E_1, …, E_m` on `U` with
`Σ E_i = I_U` and `E_iE_j = 0` (`i ≠ j`), such that for every tree `t`
  `⦇c,α⦈ t = w₀ + Σ_{i=1}^m E_i (c(eval_{p_i} t) − w₀).`                                     (★)
Conversely, every formula (★) is an invariant affine fold. **So finite-dimensional affine invariant folds are
exactly probes at ≤ k generalised points of `S(B)`, with arbitrary (non-linear) leaf embeddings `c`.**
*Proof.* By Theorem 4(i), `W` is a B-set and each `b(−,−)` is an affine map `W² → W` (composites of the
`α_a`). An identity is an equality of two affine maps `V^r → V` on `W^r`, so it holds on
`aff(W^r) = aff(W)^r`. On `aff(W)`, in coordinates centred at `w₀`, idempotence at `(w₀,w₀)` kills the
translation and gives `b(x,y) = w₀ + β(b)(x−w₀) + (I − β(b))(y−w₀)` with `β(b) ∈ End(U)`. The axioms then give:
`β(b)² = β(b)` (from `b(b(x,y),z) = b(x,z)`); `β(b∧c) = β(b)β(c)` (axiom 6, hence `β(b)β(c) = β(c)β(b)`);
`β(b′) = I − β(b)`; `β(1) = I`. So `β : B → End(U)` is a Boolean hom into a Boolean algebra of commuting
idempotents. Commuting diagonalisable operators are simultaneously diagonalisable, so `β(B)` is finite. Its
atoms `E_1..E_m` are non-zero orthogonal idempotents with `Σ E_i = I`, so `m ≤ Σ rank E_i = n`. For each atom,
`β(b)E_i ∈ {0, E_i}`, and `p_i := {b : β(b)E_i = E_i}` is an ultrafilter; atoms are separated by some `β(b)`, so
the `p_i` are distinct. Then `E_i(b(x,y) − w₀) = E_i(x − w₀)` if `b ∈ p_i`, else `E_i(y − w₀)`, and induction on
`t` gives (★). Converse: (★) depends on `t` only through the `eval_{p_i} t` (Lemma 3(c)), and it is the fold of
`α_a(x,y) = w₀ + β(H_a)(x−w₀) + (I−β(H_a))(y−w₀)` with `β(H_a) := Σ_{i: H_a ∈ p_i} E_i` (extended affinely to
`V`). ∎
Lean: `fold_eq_sum_patterns` proves (★) in the linear form `fold t = Σ_{s:A→Bool} E_s · c(evalPat s t)`, with
`E_s = Π_a (s a ? p_a : 1 − p_a)`, for finitely many tests and idempotents `p_a` in any commutative ring acting on
a module. `patE_inconsistent` shows patterns violating a respected implication `p_a(1 − p_b) = 0` get `E_s = 0`.
Together with Lemma 1 (Lean) this gives: in the finite case the surviving patterns are realised by real points.
NOT yet in Lean: the derivation of "commuting idempotents" from invariance, and the bound `m ≤ dim`.
Generator-level axioms (resolves Phase-0 O1 *for affine carriers*): `β` is determined by the `P_a := β(H_a)`, and
any commuting idempotents with `P_{(f,θ)} P_{(f,θ')} = P_{(f,θ)}` for `θ ≤ θ'` extend to a Boolean hom
`B → End(U)`. Reason: `B` is presented by the generators `H_a` and the relations `H_{(f,θ)} ≤ H_{(f,θ')}`. The
presented algebra maps onto `B`, and by Lemma 2 both have the consistent patterns as Stone space, so by Stone
duality the map is an isomorphism. PROVED (paper).

### Theorem 6 (C1 for continuous folds on connected carriers). PROVED (paper, modulo classical topology).
Let `M` be a connected topological manifold of dimension `k` with continuous `α_a`, such that the B-set identities
hold **on all of `M`**, so the `α_a` extend to a B-action. Then there are `m ≤ k` points `p_i ∈ S(B)`, a
homeomorphism `M ≅ Π_{i≤m} M_i` and maps `c_i : Y → M_i` with `⦇c,α⦈ t = (c_i(eval_{p_i} t))_i`.
*Proof.*
1. For a finite subalgebra `B₀ ⊆ B` with atoms `e`, `M ≅ Π_e M_e` as B₀-sets (Garner §3.2, citing Johnstone),
   with `M_e := r_e(M)`, `r_e(x) := e(x, x₀)`. Both the map and its inverse (nested gluing) are composites of the
   continuous operations, so this is a homeomorphism.
2. Each `M_e` is a retract of a manifold, hence an ANR (KNOWN: Borsuk/Hanner), so it is locally path-connected
   and connected. If it is non-trivial it is arc-connected and contains an arc (KNOWN).
3. So `M` contains `[0,1]^{N(B₀)}`, where `N(B₀)` = number of non-trivial factors. Hence `N(B₀) ≤ dim M = k`
   (monotonicity of covering dimension, `dim [0,1]^N = N`; KNOWN, Hurewicz–Wallman).
4. Let `Σ := {p : M_b non-trivial ∀ b ∈ p}`. Then `|Σ| ≤ k`: separate `k+1` points of `Σ` by a finite `B₀`.
5. If `[b] ∩ Σ = ∅`, compactness and step 1 make `M_b` trivial.
6. Choose `B₀` whose atoms `e_i` isolate the points of `Σ`. On `M_{e_i}`, each `b` acts as the first projection iff
   `b ∈ p_i` (the other piece is trivial).
7. Induction on `t` gives the formula. ∎

### Proposition 7 (continuity alone gives no bound). PROVED (paper).
For finite `Y`, `|Y| ≥ 2`, there is an `F`-algebra on `M = ℝ` (`k = 1`) with **continuous** `α_a : ℝ² → ℝ` whose
fold is `~`-invariant and **injective on `~`-classes**.
*Construction.* Enumerate `ℚ^d = {q_1, q_2, …}`. `K := Y^ℕ` is a Cantor space; fix an embedding `ι : K ↪ ℝ`. On
`K`, `α_a(u,v)_j := u_j` if `q_j ∈ H_a`, else `v_j` (continuous). Extend each `α_a ∘ (ι^{-1} × ι^{-1})` from
the closed set `ι(K)²` to `ℝ²` by Tietze, and put `c(y) := ι(const y)`. By induction the fold is
`t ↦ ι((eval t (q_j))_j)`. Every non-empty `b ∈ B` contains a rational point, so two step functions agreeing on
`ℚ^d` are equal; hence the fold is injective on `~`-classes. ∎
The identities hold only on `ι(K)`, a totally disconnected set, consistent with Theorem 6. The construction is
pathological (Tietze extensions) and says nothing about trainability.

### Theorem 8 (C2, corrected). PROVED (paper); finite case PROVED (Lean). Known up to packaging.
Let `Y = ℝ^k`. By P3 (phase0.md) and Lemma 3(b), `⟨eval(Tree)⟩_ℤ = Y[B]`, and forest-invariant additive encoders
`Φ : Bag(Tree) → ℝ^m` are exactly `Φ(F) = ψ(Σ_{t∈F} eval t)` with `ψ : Y[B] → ℝ^m` additive. Then:
(a) Additive `ψ` ↔ finitely additive `μ : B → Hom_ℤ(ℝ^k, ℝ^m)`, via `ψ(Σ_i y_i 1_{b_i}) = Σ_i μ(b_i)(y_i)`
    (`μ(b)(y) := ψ(y·1_b)`).
(b) `ψ` is ℝ-linear ⇔ every `μ(b)` is ℝ-linear. Then `ψ(f) = ∫ f dμ` for a finitely additive
    `ℝ^{m×k}`-valued measure on `B` (= on the clopens of `S(B)`). **This is C2 as stated; it holds exactly
    under ℝ-linearity.**
(c) **C2 as stated is FALSE for merely additive encoders** (ZFC). Take `h : ℝ → ℝ` additive and not linear
    (from a Hamel basis), and `ψ(f) := h(f(0))`. It is additive and forest-invariant. If `ψ = ∫ · dμ` with
    real-valued `μ`, then `ψ(r·1) = r μ(1)` would be linear in `r`. Any regularity of `ψ` in the leaf values
    (continuity, measurability, boundedness on an interval) forces ℝ-linearity (Cauchy). So C2 holds for all
    encoders that are continuous in the leaf values, which includes every neural encoder.
(d) If moreover `|ψ(f)| ≤ C‖f‖_∞`, then `μ` has bounded variation and extends uniquely to a regular, countably
    additive Borel measure on `S(B)` — KNOWN (Riesz–Markov on `C(S(B))`, in which locally constant functions are
    dense by Stone–Weierstrass; and the ba-space duality, Dunford–Schwartz [UNVERIFIED chapter]). On `ℝ^d` it is in
    general only finitely additive. Example: `ψ(f) = lim_{x↓c} f(x)` is the Dirac mass at `c⁺ ∈ S(B)`;
    `μ((c, c+1/n]) = 1` for all `n` although `⋂_n (c, c+1/n] = ∅`.
*Proof of (a),(b).* Standard. On a common refinement, `ψ` is additive cell by cell. Lean (finite cells `C`):
`additive_eq_sum_cells`, `additive_eq_sum_cellMeasure`, `cellMeasure_union`, `linear_eq_sum_cells`. ∎

### Corollary 9 (what finite-dimensional invariant folds cannot do). PROVED (paper).
Let `Y = ℝ` and `ψ(t) := ∫_{[0,1]^d} eval(t) dλ`, an ℝ-linear, forest-invariant encoder (Theorem 8(b), with `μ`
= restricted Lebesgue measure). No affine invariant fold into `ℝ^k` (Theorem 5) and no continuous fold on a
connected `k`-manifold satisfying the identities (Theorem 6) admits a readout `r` with `r ∘ ⦇c,α⦈ = ψ`.
*Proof.* Such a fold depends on `t` only through `eval_{p_i}(t)`, `i ≤ m`. Choose an interval
`(α, β] ⊂ (0,1)` on feature 1 such that `[α, β]` contains none of the finitely many first coordinates of the
`p_i` (including their `c⁺` versions). The trees `leaf 0` and `node((1,β), node((1,α), leaf 0, leaf 1), leaf 0)`
agree at every `p_i` but have integrals `0` and `β − α > 0`. ∎
`ψ` **is** computed by an invariant fold with carrier `ℝ^{Box}` (functions of a region `R`):
`leaf y ↦ (R ↦ y·λ(R ∩ [0,1]^d))`, `node(a,l,r) ↦ (R ↦ l(R ∩ H_a) + r(R ∩ H_a^c))`, evaluated at `R = ℝ^d`.
This is a fold into an exponential (top-down context passing). So expressive invariant folds need
infinite-dimensional carriers, or region-conditioned node rules.

## 4. Known / partly known / open

| Item | Status |
|---|---|
| B-sets, Bergman's sheaf equivalence, free B-set = Boolean power | KNOWN (Bergman 1991 [full text unread]; Garner 2023; De Faveri 2025) |
| Lemma 2 (points of `S(B)` = consistent patterns; `c⁺`, `±∞`) | KNOWN in general for interval algebras; self-contained proof here |
| Theorem 4 (C1 general) | PARTLY KNOWN: a direct application of Bergman/Garner; application to folds not found |
| Theorem 5 (affine finite-dim) | Not found in sources (CONJECTURE: new, elementary) |
| Theorem 6 (connected continuous) | Not found (CONJECTURE: new) |
| Proposition 7 (continuous injective counterexample) | Not found (elementary) |
| Theorem 8 (C2) | KNOWN (step functions / ba-space duality) up to the Hamel caveat; packaging for forests new and trivial |
| Phase-0 O1 for arbitrary set carriers: do generator-level axioms (rectangular bands + commutation + order relations) force a B-action? | OPEN here; likely in Bergman 1972 "Boolean rings of projection maps" [content UNVERIFIED]. Resolved for affine carriers (Thm 5) |

## 5. G3 assessment

- **Theorem 4 (C1 general): PARTIAL PASS.** The B-set / sheaf structure does real work: invariance becomes "W is
  a B-set quotient of the free B-set `Y[B]`", and the stalk decomposition over `S(B)` is the factorisation. It is
  hard to state precisely without `S(B)`. But it is a direct application of Bergman's theorem, so the
  categorical content is borrowed rather than new.
- **Theorem 5 (affine): WEAK PASS.** The proof is linear algebra (commuting projections). The categorical and
  duality view does two things: (i) it names the correct points (`c⁺`, `±∞`), and the naive version "probes at
  real points" is false (Illustration 2); (ii) it gives the generator-level presentation via Stone duality.
  Without the Stone space the statement would be wrong; without category theory the proof is the same.
- **Theorem 6 (connected continuous): PASS (moderate).** It combines the B-set product decomposition (Garner §3.2),
  compactness of `S(B)` and dimension theory. It is the theorem most clearly organised by the structure. Its
  architectural message, "equational invariance on a connected finite-dimensional carrier = at most k probes",
  is hard to see otherwise.
- **Proposition 7: FAIL** (elementary topology; a necessary caveat).
- **Theorem 8 (C2): FAIL.** Classical functional analysis; the Stone-space packaging only names point masses
  like `δ_{c⁺}`.
- **Corollary 9: PASS as a consequence of Thms 5–6.** The conclusion "integration needs an exponential carrier"
  is an architectural statement phrased in algebra terms (fold into `ℝ^{Box}`).

## 6. Illustrations (separate from the formal content)

1. `d = 1`, `S(B)` as a line: `−∞ < … < 0 < 0⁺ < … < 1 < 1⁺ < … < +∞`. The test `x ≤ 0` is true at `0` and false
   at `0⁺`.
2. A probe at `0⁺` that no real point reproduces: `k = 1`, `α_{(1,θ)}(l,r) := l` if `θ > 0`, else `r`, so
   `⦇c,α⦈ t = c(eval_{0⁺} t) = c(lim_{x↓0} eval(t)(x))`. For any real `x₀`, some threshold separates `x₀` from `0⁺`
   (`θ ∈ (0,x₀)` if `x₀ > 0`; `θ = x₀` if `x₀ ≤ 0`).
3. Convex-combination node rules `α_a(l,r) = σ_a l + (1−σ_a) r` with `σ_a ∈ (0,1)` (Phase 0, O2) fail contraction.
   By Theorem 5 they are invariant only when every `σ_a ∈ {0,1}` on the relevant span.

## 7. Consequences for Phase 2

- Invariance "by equations" on finite-dimensional connected carriers limits a model to ≤ k probes (Thms 5–6,
  Cor 9). An invariant **and** expressive architecture therefore needs one of:
  (a) region-conditioned / top-down node rules: folds into `V^{Box}`, approximated by finitely many learned
      measures, i.e. integrals `∫_R e(eval t) dμ_j`;
  (b) probing at many learned generalised points;
  (c) canonicalisation (Phase-0 route).
- Forest level (P3 + Thm 8): every continuous additive invariant encoder is `F ↦ ∫ Eval(F) dμ` with `μ` a
  finitely additive matrix measure on `B`. Learnable families: finitely many atoms (probes) + box-integrals of
  learned densities.
- Candidate Phase-2 theorem: density / universality of `ρ(∫ Eval(F) dμ_1, …, ∫ Eval(F) dμ_N)` among continuous
  forest-invariant functions (for a suitable topology on `Y[B]`). CONJECTURE.
