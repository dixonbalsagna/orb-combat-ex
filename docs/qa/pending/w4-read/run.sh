#!/bin/bash
# The W4 combined read (QA, prepared 2026-12-02; run on 913f3587). Rows: README.md beside this file.
#   bash docs/qa/pending/w4-read/run.sh <commit after the s472 landing> <empty folder outside the repo> [step]
# Steps, in order: setup, smoke, wave, fivec, tables. With no step it does all five and stops at the first failure.
# Run from the repo root. CHUNKS (default 3) is the most game jobs at once; lower it while a gate runs.
set -u
C=${1:?commit}
W=${2:?empty work folder outside the repo}
STEP=${3:-all}
CHUNKS=${CHUNKS:-3}
REPO=$(pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
SWITCHES="landmark_swing,beam_trial,grab_charge,ballistic_shots,flee_rules,beam_segments"
O="$W/out"
win() { cygpath -m "$1"; }
die() { echo "STOP: $*" >&2; exit 1; }
[ -f "$REPO/project.godot" ] || die "run from the repo root"
case "$(win "$W")/" in "$(win "$REPO")"/*) die "the work folder is inside the repo";; esac

tree() { # tree <name>: a clean copy of the commit, imported, with its own data folder
  mkdir -p "$W/$1" "$W/orb-run-data-$1" || die "mkdir $1"
  git -c core.autocrlf=false archive "$C" -- . ':(exclude)docs' ':(exclude)art' ':(exclude)research' | tar -x -C "$W/$1" || die "archive $1"
}
import() {
  ORB_RUN_DATA="$(win "$W/orb-run-data-$1")" timeout 600 bash "$REPO/tools/godot-run.sh" --path "$(win "$W/$1")" --import > "$W/import-$1.log" 2>&1 || die "import $1 (see import-$1.log)"
}

setup() {
  [ -e "$W/off" ] && die "$W/off exists: give an empty work folder"
  mkdir -p "$O"
  tree off; tree on
  # the six switches, in the "on" copy only; a row Simulation has since folded into another is reported and skipped
  node --input-type=module -e "
    import { loadList, choose, applyRows } from 'file:///$(win "$REPO")/tools/trial-switches.mjs';
    import { readFileSync } from 'node:fs';
    const root = '$(win "$W/on")';
    const { rows, problems } = loadList(readFileSync(root + '/tools/trial-switches.json', 'utf8'));
    if (problems.length) throw new Error(problems.join('; '));
    const ids = rows.map((r) => r.id);
    const want = '$SWITCHES'.split(',');
    const gone = want.filter((w) => !ids.includes(w));
    if (gone.length) console.log('NOT IN THE LIST (the collector must still read them on): ' + gone.join(', '));
    for (const l of applyRows(root, choose(rows, want.filter((w) => ids.includes(w)).join(',')))) console.log(l);
  " > "$W/switches.txt" || die "switches"
  cat "$W/switches.txt"
  # Simulation's probe: QA's wave read plus the flee-spell fade ledgers, and nothing else
  # (taken from the commit; from the repo's folder when it is not committed, and either way its checksum goes in the record)
  G=docs/sim/runs/578e0997/spell-fade/scripts/onarm_probe2_make.py
  git show "$C:$G" > "$W/probe_make.py" 2>/dev/null || cp "$REPO/$G" "$W/probe_make.py" || die "no probe generator"
  sha1sum "$W/probe_make.py" | cut -d' ' -f1 > "$W/probe-sha1.txt"
  for t in off on; do
    python -I "$(win "$W/probe_make.py")" "$(win "$W/$t/qa/godot/wave_read.gd")" "$(win "$W/$t/qa/godot/wave_probe.gd")" || die "probe $t: an anchor moved in wave_read.gd"
  done
  # what is in the tree (written into the record, so a missing piece is seen)
  { echo "commit $C"; echo "probe generator sha1 $(cat "$W/probe-sha1.txt")"
    git log --oneline -15 "$C"
    echo "--- keys"
    (cd "$W/off" && grep -rhn "wearPerDamage\|fadeInSpell\|\"dmgMul\"" data/fight data/fighters/PROTAGONIST/fighter.json data/fighters/RIVAL/fighter.json)
    (cd "$W/off" && grep -c '"close"' data/director/ai.json)
  } > "$W/in-the-tree.txt"
  cat "$W/in-the-tree.txt"
  import off; import on
}

smoke() { # one Hard match an arm: no script error, the probe's ledgers present, the six read the right way
  for t in off on; do
    ORB_RUN_DATA="$(win "$W/orb-run-data-$t")" timeout 900 bash "$REPO/tools/godot-run.sh" --path "$(win "$W/$t")" --script res://qa/godot/wave_probe.gd -- 1 1001 --level=hard > "$W/smoke-$t.log" 2>&1 || die "smoke $t"
    grep -q "SCRIPT ERROR" "$W/smoke-$t.log" && die "smoke $t: script error"
    grep -q '"split":' "$W/smoke-$t.log" || die "smoke $t: no fade ledgers"
    grep "^WAVE_RUN" "$W/smoke-$t.log"
  done
  grep "^WAVE_RUN" "$W/smoke-on.log" | grep -q ':false' && die "smoke on: a switch reads off"
  grep "^WAVE_RUN" "$W/smoke-off.log" | sed 's/.*"on"://' | grep -q ':true' && die "smoke off: a switch reads on"
  echo smoke ok
}

wave() { # 576 matches: 3 levels x off/on x 96 (seeds 1001-1012 .. 4001-4012, each in both seatings)
  for b in 1 2 3 4; do for lvl in medium hard easy; do for sw in off on; do for arm in default swap; do
    n="b${b}_${lvl}_${sw}_${arm}"
    [ -f "$O/$n.done" ] && continue
    ORB_RUN_DATA="$(win "$W/orb-run-data-$sw")" node qa/godot/run-chunks.js --root="$(win "$W/$sw")" --script=res://qa/godot/wave_probe.gd \
      --total=12 --chunks="$CHUNKS" --base="${b}001" --out="$(win "$O/$n")" -- --level="$lvl" --arm="$arm" || die "$n"
    grep -l "SCRIPT ERROR" "$O/$n"_*.out && die "$n: script error"
    grep -L "^EXIT 0 " "$O/$n"_*.out | grep . && die "$n: a chunk did not exit 0"
    : > "$O/$n.done"
    echo "$n done $(date +%H:%M)"
  done; done; done; done
}

fivec() { # the §5c batch on the off copy (60 matches, one at a time, about 40 minutes when last run)
  mkdir -p "$W/5c"
  # level=easy is the batch's level (docs/qa/readings/a-code-02-shipped-batch.md); without it the data's own level, Medium, is played
  (cd "$W/off" && ORB_RUN_DATA="$(win "$W/orb-run-data-off")" QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=easy" \
    node qa/godot/run-arm.js --count=60 --jobs=1 --out="$(win "$W/5c/records.json")" --md="$(win "$W/5c/rows.md")") || die "5c"
}

tables() {
  node qa/wave-read.js "$(win "$O")" > "$W/table.md" || die "wave-read (a run read a switch the other way, or no files)"
  node docs/qa/pending/w4-read/fade.js "$(win "$O")" > "$W/fade.md" || die "fade"
  echo "tables: $W/table.md $W/fade.md $W/5c/rows.md $W/in-the-tree.txt"
}

case "$STEP" in
  setup) setup;; smoke) smoke;; wave) wave;; fivec) fivec;; tables) tables;;
  all) setup; smoke; wave; fivec; tables;;
  *) die "step is setup, smoke, wave, fivec or tables";;
esac
