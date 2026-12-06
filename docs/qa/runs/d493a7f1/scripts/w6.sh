#!/bin/bash
# The window 6 read (QA, 2026-12-05). Run from the repo root, after docs/qa/pending/w4-read/run.sh <commit> <work> setup and smoke.
#   bash docs/qa/pending/w6-read/w6.sh <work folder> [wave|fivec|runner]     with no step: all three
set -u
W=${1:?work folder}; STEP=${2:-all}
REPO=$(pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
export CHUNKS=3
win() { cygpath -m "$1"; }
die() { echo "STOP: $*" >&2; exit 1; }

wave() {
  nice -n 10 bash docs/qa/pending/w4-read/run.sh d493a7f1 "$W" wave || die wave
  nice -n 10 bash docs/qa/pending/w4-read/run.sh d493a7f1 "$W" tables || die tables
  echo "wave done $(date +%H:%M)"
}
fivec() { # the §5c batch at Easy on the tree as shipped, 60 matches, 3 jobs
  mkdir -p "$W/5c"
  (cd "$W/off" && ORB_RUN_DATA="$(win "$W/orb-run-data-off")" QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=easy" \
    nice -n 10 node qa/godot/run-arm.js --count=60 --jobs=3 --out="$(win "$W/5c/records.json")" --md="$(win "$W/5c/rows.md")") > "$W/5c/run.log" 2>&1 || die 5c
  echo "5c done $(date +%H:%M)"
}
runner_one() { # <level> <seating>
  ORB_RUN_DATA="$(win "$W/orb-run-data-on")" nice -n 10 timeout 5400 bash "$REPO/tools/godot-run.sh" --path "$(win "$W/on")" --script res://qa/godot/wave_runner.gd -- 16 5001 --level="$1" --arm="$2" --script=runner > "$W/runner/$1_$2.out" 2>&1
  echo "runner $1 $2 exit $? errors $(grep -c 'SCRIPT ERROR' "$W/runner/$1_$2.out") matches $(grep -c '^WAVE ' "$W/runner/$1_$2.out")"
}
runner() { # 96 matches: three levels, both seatings, 16 each, switches on (the flee rules are one)
  mkdir -p "$W/runner"
  node docs/qa/pending/w6-read/runner_make.js "$(win "$W/on/qa/godot/wave_read.gd")" "$(win "$W/on/qa/godot/wave_runner.gd")" || die "runner probe"
  runner_one medium default & runner_one medium swap & runner_one easy default & wait
  runner_one easy swap & runner_one hard default & runner_one hard swap & wait
  echo "runner done $(date +%H:%M)"
}
case "$STEP" in
  wave) wave;; fivec) fivec;; runner) runner;;
  all) wave; fivec; runner;;
  *) die "step is wave, fivec or runner";;
esac
