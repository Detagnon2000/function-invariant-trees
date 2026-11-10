#!/usr/bin/env bash
# Quick reproduction check: re-run the evaluation scripts on the stored results and compare their outputs with the
# stored reports and per-dataset tables. Trains nothing; takes well under a minute on a laptop CPU.
# The scripts run in a temporary copy of experiments/, so nothing in the repository is overwritten.
#
# Usage (from anywhere):  bash experiments/check_reproduction.sh [PYTHON]
# If experiments/restructure/*.pkl exist (regenerate with zoo.py + restructure.py, see README), the Phase 3c and
# Phase 3d reports and results/r3_prob_change.csv are checked too; otherwise they are skipped.
set -u
PY=${1:-python}
# The checks run from a temporary directory, so make a relative interpreter path (e.g. .venv/bin/python) absolute.
case "$PY" in /*) ;; */*) PY="$(cd "$(dirname "$PY")" && pwd)/$(basename "$PY")" ;; esac
HERE=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cp -r "$HERE" "$TMP/experiments"
cd "$TMP/experiments" || exit 2
export TORCH_THREADS=1 FOREST_ZOO="$TMP/experiments/zoo_scaled"
fail=0

run() {  # run SCRIPT [ARGS...]
  if ! "$PY" "$@" > "$TMP/$1.out" 2>&1; then
    echo "FAIL  $1 exited with an error:"; tail -5 "$TMP/$1.out"; fail=1; return 1
  fi
}
same() {  # same STORED_FILE NEW_FILE
  if cmp -s "$1" "$2"; then echo "OK    $(basename "$2") identical"; else echo "FAIL  $(basename "$2") differs"; fail=1; fi
}

for s in report_h8.py stats_corrected.py report_p3e.py; do
  run "$s" || continue
done
same "$HERE/results/h8_report.md"       results/h8_report.md
same "$HERE/results/stats_corrected.md" results/stats_corrected.md
same "$HERE/results/p3e_report.md"      results/p3e_report.md

# scaled_report.md was written before Phase 3b appended M1h rows to results/scaled_synth.jsonl. Re-running the script
# therefore adds those rows to two tables (and widens a column). Compare with M1h lines removed and spacing normalised.
if run report_scaled.py; then
  norm() { grep -v 'M1h' "$1" | tr -s ' '; }
  if diff <(norm "$HERE/results/scaled_report.md") <(norm results/scaled_report.md) > /dev/null; then
    echo "OK    scaled_report.md identical apart from the M1h rows added in Phase 3b"
  else
    echo "FAIL  scaled_report.md differs"; fail=1
  fi
fi

if run release_tables.py "$TMP/per_dataset"; then
  if diff -r "$HERE/results/per_dataset" "$TMP/per_dataset" > /dev/null; then
    echo "OK    results/per_dataset/*.csv identical (9 tables)"
  else
    echo "FAIL  results/per_dataset differs"; fail=1
  fi
fi

if ls "$HERE"/restructure/*.pkl > /dev/null 2>&1; then
  for s in report_phase3c.py report_phase3d.py; do run "$s"; done
  same "$HERE/results/phase3c_report.md" results/phase3c_report.md
  same "$HERE/results/phase3d_report.md" results/phase3d_report.md
  run r3_prob_change.py "$TMP/r3_prob_change.csv" && same "$HERE/results/r3_prob_change.csv" "$TMP/r3_prob_change.csv"
else
  echo "SKIP  phase3c_report.md, phase3d_report.md, r3_prob_change.csv (need experiments/restructure/*.pkl)"
fi

if [ $fail -eq 0 ]; then echo "PASS"; else echo "FAILED"; fi
exit $fail
