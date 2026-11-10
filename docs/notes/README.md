# Research notes

Working notes written during the study, in chronological order of the study's parts. The paper
(`paper/paper.tex`) is the authoritative statement of the results. The notes use their own theorem numbering,
which differs from the paper's. `docs/LEAN_MAP.md` maps Lean declarations to the paper's numbering.

| file | content |
|---|---|
| `phase0.md` | literature survey; definitions D1–D6; elementary statements P1–P4 |
| `phase1.md` | symmetry structure of tree space: `B`-sets, Stone points, conjectures C1, C2 |
| `phase2.md` | region-conditioned folds, universality, comparison of architectures, dataset-relative equivalence |
| `architecture.md` | layer specification of the derived encoder M1 and its categorical formulation |
| `proofs_appendix.md` | full proofs: Stone-space factorisation, manifold carriers (with density version), RC4 |
| `phase3_pilot.md` | Phase 3 pilot report (before the scaled study was pre-registered) |
| `phase3.md`, `phase3b.md`, `phase3c.md`, `phase3d.md` | experiment reports: pre-registered verdicts, diagnostics, deviations |
| `phase3e_posthoc.md` | post-hoc capacity-matched comparison |
| `final_details.md`, `methods_details.md` | forest grid and sampling, folds, model selection, tie convention, targets |
| `KILLED.md` | refuted ideas and hypotheses (K1–K10), with reasons |
| `AUDIT.md` | statement audits (Lean vs notes), citation audit, provenance, proof audit, corrections |
| `SUMMARY.md` | overview of all results with labels |

**Conventions.**
- Claim labels: PROVED (Lean), PROVED (paper), KNOWN (with citation), CONJECTURE, UNSURE.
- **G3** is the criterion that a result counts as a contribution of the categorical viewpoint only if the
  categorical structure (universal property, algebra, group or groupoid action, functor) does essential work, i.e.
  yields a construction or theorem that would be hard to state or prove without it. Results that pass or fail it
  are marked as such.
- Commit hashes cited in the notes refer to the private development repository (see `preregistration/HISTORY.md`).
- Literature-search notes with per-item verification status were kept separately and are not included. The
  paper's bibliography is authoritative.
