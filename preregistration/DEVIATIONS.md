# Deviations, fixes and incidents

The pre-registration documents say that deviations during the runs are logged. In the development repository they
were logged in a running log (`LOG.md`), which is not part of this release. This file lists every deviation, fix and
incident from that log in the order they happened. The phase reports in `docs/notes/phase3*.md` describe them in
more detail. Nothing below changed a pre-registered hypothesis, kill criterion or evaluation rule.

## Phase 3 pilot (2026-10-08; not pre-registered)
- Pipeline smoke test: a NaN from `inf · 0` in the backward pass at infinite box bounds was fixed; a clamp for empty
  boxes was added; the cross-tree transfer rewrite was added.
- The first pilot launch failed silently (exit code 2, probably a `/usr/bin/time` wrapper in a background job). It
  was relaunched without the wrapper.

## Phase 3 scaled study (H1–H7)
- **Fixes before any scaled result** (found in a smoke test):
  - features were stored in float32, which made the float64 H1 check fail at 4.8e-7; they are now kept in float64
    until collation (after the fix: 1.4e-13);
  - `size_of` bug for vector items;
  - the cross-dataset runner used `--datasets` as both the held-out set and the training pool; fixed so that
    training always uses all other 14 datasets.
- Synthetic oracles validated against Monte Carlo before the run (max difference 0.022 ≈ 2 SE at n = 2800). The
  coverage of the S2 compression rewrite was low (≈ 2–6% in the smoke test).
- The run was restarted once, detached (`setsid nohup` worker scripts), so that it would survive the terminal being
  closed. The 60 finished rows were kept (the runner is resumable). At the same time the evaluation script's loader
  was made robust to half-written lines and duplicate rows (commit de98483, before any result; no rule change). No
  half-written lines occurred.
- Completed 2026-10-09 09:53, 4,250 rows, no failures.

## Phase 3b (H4′, H8, H2′)
- **E3 converter (own XGBoost-JSON converter) fixed twice before any H8 learner ran:**
  1. XGBoost's predictor assumes right child = left child + 1; sklearn's depth-first numbering violated this, so
     XGBoost walked the wrong subtrees (up to 53% test disagreement). Nodes are now renumbered breadth-first with
     consecutive siblings.
  2. The parser read XGBoost's float32 shortest-representation JSON thresholds (e.g. `'0.45'`) as float64; they
     are now re-read as float32. After both fixes, parse-vs-XGBoost agreement on float32 inputs is ≤ 3.7e-7.

  The exports were re-run, the first-pass export statistics discarded, and the case rule left unchanged.
- The exploratory (post-hoc) H4′ learning curve was cut short by the run's 3000 s timeout after 5 of 9 runs.
- Launch: worker 4 started late because of a process-matching bug in the wait loop that should have started it; it
  was launched by hand.
- **2026-10-09 ~15:30: H8 worker 1 crashed** with a NaN in the hand-crafted entropy feature. On exported forests a
  leaf probability `p1 = T · float32(p1/T)` can exceed 1 slightly. Fix: clip `p1` to [0, 1] inside the entropy feature
  only (a no-op on original forests). All four workers were stopped and relaunched (resumable).
- At the same time a bug in the worker status lines was found: `END rc=$?` came after `$(date)` and therefore
  reported `date`'s exit code. The same bug affected the scaled-study workers, so their `rc=0` lines are not
  meaningful; completeness of the scaled study was verified by row counts instead. Fixed for all later workers.
- H8 run complete (3,000/3,000 rows, finished 2026-10-09 22:09).

## Phase 3c (H4″, H9)
- Before the pre-registration, an exact-tie rule was added to the hard-vote leaf map (exact ties → half a vote
  each). It is part of the pre-registered M1h. It does not fix float32 tie drift.
- **2026-10-13 incident: the first launch did not run.** All four workers logged START at 13:34:17 and none logged
  END; their output files were empty (no Python error). Only the `breast_cancer` and `spambase` restructuring outputs
  had been written (13:35). Likely cause: the workers were killed about two minutes after launch together with the
  parent shell, despite `setsid`/`nohup`. Alternative: out-of-memory with four workers; no OOM trace was found in
  `dmesg`.
  - Kept after verification: `restructure/breast_cancer.pkl`, `restructure/spambase.pkl` (330 forests × 3
    pipelines, targets complete, original-accuracy reproduction exact) and the learning-curve tree pools (3,000 trees
    per law). No learning-curve or H9 rows existed.
  - Relaunched in a `tmux` session with at most two workers, resuming only missing work. The pre-registration and
    evaluation script were unchanged.
- An interim H4″-only run of the unchanged evaluation code (2026-10-13 ~23:30, written to a scratch location) gave a
  table identical to the final one.
- Complete 2026-10-14: 50/50 learning-curve rows, 3,000/3,000 H9 rows, all steps exit code 0, no tracebacks.

## Phase 3d (H10–H12)
- After the pre-registration commit and before the runs, one smoke test of the control code was run to catch
  crashes (banknote, fold 0, seed 0; 25 s; not recorded).
- L1 distances were exact for 70.3% of forests and Monte Carlo for the rest, by the rule disclosed in the
  pre-registration (exact computation for every forest is infeasible: the 90th-percentile forest exceeds 3·10⁶
  cells).
- All steps exit code 0 (finished 2026-10-15 00:27). No incidents.

## After the experiments
- 2026-10-15: training-row overlap across groups. Groups draw subsamples with different seeds from the same pool,
  so training rows overlap (≈ n/pool), and capped-size forests use the full pool in every group. An earlier
  statement that forests in different folds never share a training subsample was corrected in
  `docs/notes/final_details.md` and `docs/notes/methods_details.md` (table: `experiments/results/subsample_overlap.csv`).
  No verdict changes. The pre-registration texts and `zoo.py`'s comment ("leakage-free splits") were left unchanged;
  they refer to separated draws only.
- 2026-10-15: `p3d.m2l_run` gained a backward-compatible argument `P` for the post-hoc runner (see `HISTORY.md`).
- Post-hoc capacity-matched runs (2026-10-15 14:21–23:56): all exit code 0, no tracebacks.
