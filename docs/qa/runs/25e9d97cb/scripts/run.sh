#!/bin/bash
# The window 8 read (QA, 2026-12-07). From the repo root: bash docs/qa/pending/w8-read/run.sh <empty folder outside the repo> [setup|w8|base|fivec]   (J=<jobs> caps the Godot jobs; default 3)
# w8 = 25e9d97cb (window 8), base = 4feb453de (window 7's game: the last commit before window 8's first patch). The collector is w8's on both trees, with probe_make.js's measures.
set -u
W=${1:?work folder}; STEP=${2:-all}
REPO=$(pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
NEW=25e9d97cb; OLD=4feb453de
SWITCHES="landmark_swing,beam_trial,grab_charge,ballistic_shots,flee_rules,beam_segments"
win() { cygpath -m "$1"; }
die() { echo "STOP: $*" >&2; exit 1; }
tree() { # <name> <commit> <switches on?>
  [ -e "$W/$1" ] && die "$W/$1 exists"
  mkdir -p "$W/$1" "$W/data-$1" || die mkdir
  git -c core.autocrlf=false archive "$2" -- . ':(exclude)docs' ':(exclude)art' ':(exclude)research' | tar -x -C "$W/$1" || die archive
  git show "$NEW:qa/godot/wave_read.gd" > "$W/$1/qa/godot/wave_read.gd" || die collector
  if [ "$3" = on ]; then
    node --input-type=module -e "
      import { loadList, choose, applyRows } from 'file:///$(win "$REPO")/tools/trial-switches.mjs';
      import { readFileSync } from 'node:fs';
      const root = '$(win "$W/$1")';
      const { rows, problems } = loadList(readFileSync(root + '/tools/trial-switches.json', 'utf8'));
      if (problems.length) throw new Error(problems.join('; '));
      const ids = rows.map((r) => r.id), want = '$SWITCHES'.split(',');
      const gone = want.filter((w) => !ids.includes(w));
      if (gone.length) console.log('NOT IN THE LIST: ' + gone.join(', '));
      for (const l of applyRows(root, choose(rows, want.filter((w) => ids.includes(w)).join(',')))) console.log(l);
    " > "$W/switches-$1.txt" || die switches
  fi
  node docs/qa/pending/w8-read/probe_make.js "$(win "$W/$1/qa/godot/wave_read.gd")" "$(win "$W/$1/qa/godot/wave_w8.gd")" || die probe
  ORB_RUN_DATA="$(win "$W/data-$1")" timeout 900 bash "$REPO/tools/godot-run.sh" --path "$(win "$W/$1")" --import > "$W/import-$1.log" 2>&1 || die "import $1"
}
setup() { tree new-off $NEW off; tree new-on $NEW on; tree old-off $OLD off; tree old-on $OLD on; echo setup done; }
cells() { # <tree prefix> <levels...>: 96 a cell (seeds 1001-4012 in four blocks, both seatings)
  p=$1; shift; mkdir -p "$W/out-$p"
  for b in 1 2 3 4; do for lvl in "$@"; do for sw in off on; do for arm in default swap; do
    n="b${b}_${lvl}_${sw}_${arm}"
    [ -f "$W/out-$p/$n.done" ] && continue
    ORB_RUN_DATA="$(win "$W/data-$p-$sw")" nice -n 10 node qa/godot/run-chunks.js --root="$(win "$W/$p-$sw")" --script=res://qa/godot/wave_w8.gd \
      --total=12 --chunks="${J:-3}" --base="${b}001" --out="$(win "$W/out-$p/$n")" -- --level="$lvl" --arm="$arm" || die "$p $n"
    grep -l "SCRIPT ERROR" "$W/out-$p/$n"_*.out && die "$p $n: script error"
    : > "$W/out-$p/$n.done"; echo "$p $n done $(date +%H:%M)"
  done; done; done; done
}
fivec() { # the §5c batch at Easy, 60 matches, on both trees (switches off)
  for p in new old; do
    mkdir -p "$W/5c-$p"
    (cd "$W/$p-off" && ORB_RUN_DATA="$(win "$W/data-$p-off")" QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=easy" \
      nice -n 10 node qa/godot/run-arm.js --count=60 --jobs="${J:-3}" --out="$(win "$W/5c-$p/records.json")" --md="$(win "$W/5c-$p/rows.md")") > "$W/5c-$p/run.log" 2>&1 || die "5c $p"
    echo "5c $p done $(date +%H:%M)"
  done
}
case "$STEP" in
  setup) setup;; w8) cells new medium hard;; base) cells old medium;; fivec) fivec;;
  all) setup; cells new medium hard; fivec; cells old medium; echo ALL DONE;;
  *) die "step is setup, w8, base or fivec";;
esac
