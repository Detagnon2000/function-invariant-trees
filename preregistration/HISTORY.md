# Pre-registration and evaluation-script provenance

The study was developed in a private git repository. This public repository starts with a fresh history, so the
**commit** hashes below (the ones cited in the paper's Appendix C) cannot be checked here. What *can* be checked here
is file content: a git blob id depends only on the bytes of a file, not on its path or on the history. Each blob id
below was read from the private repository at the cited commit (`git rev-parse <commit>:<path>`) and equals
`git hash-object <file>` for the file as published here. SHA-256 is given as a second, git-independent fingerprint.

All files listed are published **unchanged**, byte for byte, including references inside them to the original
paths (`notes/<name>.md`, now `preregistration/<name>.md`) and to development notes that are not part of this
release (`LOG.md`, `STATE.md`; the deviations they recorded are in `DEVIATIONS.md`).

Times are local (+0200).

| file (this repository) | role | commit, date | blob id at that commit = blob id here | SHA-256 |
|---|---|---|---|---|
| `preregistration/phase3_plan.md` | Phase 3 plan, hypotheses H1–H6 (before the pilot) | 4a4f4b2, 2026-10-08 19:13 | `86e05f70bf712431705c2751c2156ecfc9a36dca` | `6647ec98a048d27d36e4c421c854ca0b65af873d1a9351e4e2a6ae0dc4470808` |
| `preregistration/phase3_prereg.md` | Phase 3 pre-registration (H1–H7) | b57242e, 2026-10-08 20:57 | `ddccdd95fae6ad98b1d3171f13de3f13f6c2acd0` | `ccf8a007c6f6f85419bd69b7d2f167cf247ba3ca3fc99333c0baccc033eee6fe` |
| `experiments/report_scaled.py` | Phase 3 evaluation script | ed88d6e, 2026-10-08 21:08 (first version, blob `bdcf8eb94d59d32e439c39a9f12f2d4c738ea21a`); amended de98483, 2026-10-08 21:16, before any result | `6f528d5c12639367ec43323e2d4ffef93d13fb61` (= de98483) | `824746d95b2b25d6702a775d8f1a9824bd7ee6579566ed40777b69ebda51ca90` |
| `preregistration/phase3b_prereg_H4prime.md` | Phase 3b pre-registration H4′ | 2cdf3a0, 2026-10-09 13:35 | `acda129342a47d8efa07348b3472db30bfd622cf` | `e997855dd33e4b7feb52186f42f46668e84e89279086c2dc469092fd5ddaf244` |
| `preregistration/phase3b_prereg_H8.md` | Phase 3b pre-registration H8, H2′ (post-hoc) | c72b617, 2026-10-09 13:42 | `f09781a66a8b60107be802d3dbbf21e76cb3d919` | `36ceb66d3559dd4b600fde4e1a1c43255827dae78c1de4b995bceb70e91c2274` |
| `experiments/report_h8.py` | Phase 3b evaluation script (H8, H2′) | 1dca4bf, 2026-10-09 14:19 | `ced7fdf83c23f00bec32de8e8953f70f91c33efe` | `a7e3632dd5e9092e647b9bd6a6bbe317cacc68c2e45fcc0dd648176c56ffa6ea` |
| `preregistration/phase3c_prereg.md` | Phase 3c pre-registration (H4″, H9) | c2926ef, 2026-10-13 13:31 | `87ce23975290cbfe68fecc433686af851bcba598` | `2b3058f2557292edfaba2a7638755882d87fc39dc7cab9b1a719ffa63801468e` |
| `experiments/report_phase3c.py` | Phase 3c evaluation script | b5d9b8c, 2026-10-13 13:33 | `f94bd1c35ee03a48258016e19fac71a1d4d10292` | `290680a66d110a4c73eb5396079f838058d0b5d2875c21b1855f93beb13fca07` |
| `preregistration/phase3d_prereg.md` | Phase 3d pre-registration (H10–H12) | 3b3a6d5, 2026-10-14 19:27 | `cf049480ae1fa049eb9cb99af51ca89491a84f16` | `2aa84d9b725fd674f46e32cffaf59534b7a76530a535a9e8bbd634a86b7d78f4` |
| `experiments/report_phase3d.py` | Phase 3d evaluation script | 3b3a6d5, 2026-10-14 19:27 | `9172814ff957d3d9ee801ab5728acfc602682da5` | `f9b4953ae6d4e61421ed68d9307a2b9557aa11acff40440de8586d97ce04516a` |
| `experiments/p3d.py` | Phase 3d runner | 3b3a6d5, 2026-10-14 19:27 (blob `6388cc44faf38f19856d323248e0096686adada2`); changed in cb006c0, 2026-10-15 14:21, after all Phase 3d runs (see below) | `e91b67b6c5f8c350031312b2a9a7f40026c1f469` (= cb006c0) | `4510603081200a3bb1612768064b36d6b049690e0203e535b052e64de65f4237` |
| `preregistration/phase3e_posthoc_plan.md` | post-hoc capacity-matched comparison: plan (no verdict rule) | cb006c0, 2026-10-15 14:21 | `9579e0e2f1e69a0462d571c056ad3dcb149ecb2b` | `75830b47589048f64ea1b94cf726656eef2756e784443c2361a9c72754ccb731` |
| `experiments/p3e.py` | post-hoc runner | cb006c0, 2026-10-15 14:21 | `bbc0795d872a8ad313b477154b9e38700bd24d35` | `7fda2784127fdf42442deac393d1638b7bb0c7aade8de0c512eafb66bd8d2f13` |
| `experiments/report_p3e.py` | post-hoc analysis script | cb006c0, 2026-10-15 14:21 | `61dbee04298c9c432d1232ad38500a73689f90d6` | `2a856271315a34b87beec0b9f5498b05bebdec022d5e87aa038dab484fb7bfb6` |
| `experiments/stats_corrected.py` | POST-HOC Holm / effect-size analysis (not pre-registered) | eb9ed49, 2026-10-14 05:20 | `746585736a4ad44dbf21265e2a99897c5e56d8bd` | `d615a3855483a6e71c107d3b0713e82349904b8fb5c171380bb2490472609951` |

Notes:
- `experiments/report_scaled.py` was amended once, before any scaled result existed (de98483: a loader that skips
  half-written lines and drops duplicate rows; no rule change).
- `experiments/report_phase3d.py`: one loader fix was made before its commit (the L1 file has no model/seed
  columns); none after.
- `experiments/p3d.py`: after all Phase 3d runs had finished, `m2l_run` gained an optional argument `P` (number of
  probes, default `P_PROBES` = 32) so that the post-hoc runner `p3e.py` could reuse it. With the default the
  behaviour is unchanged; Phase 3d results were produced by the earlier blob.
- H4′ had no dedicated evaluation script; its rule was applied to the per-model R² table printed by
  `report_scaled.py`.
- Verify a file with `git hash-object <file>` or `sha256sum <file>`.
