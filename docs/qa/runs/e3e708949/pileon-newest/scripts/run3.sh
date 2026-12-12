#!/bin/bash
# QA's Pile-On read of Orb's newest build (EP, 2026-12-13). From the repo root: bash docs/qa/pending/pileon-read/run3.sh <empty folder outside the repo> <commit> [setup|smoke|cells]
# Two trees of <commit>, both with Orb's two-PC build's data (every row of tools/trial-switches.json, the planet dials and the horde switch on):
#   ship = as shipped (horde.json flight.enabled false), fl = the same with flight.enabled true (GB-019's refill at the fall).
# J=<jobs> Godot jobs at once (default 3), each below normal with its own ORB_RUN_DATA. A cell that has finished (.done) is skipped.
set -u
W=${1:?work folder}; C=${2:?commit}; STEP=${3:-cells}
REPO=$(pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
win() { cygpath -m "$1"; }
die() { echo "STOP: $*" >&2; exit 1; }
tree() { # <name> <flight on?>
  [ -e "$W/$1" ] && die "$W/$1 exists"
  mkdir -p "$W/$1" "$W/data-$1" || die mkdir
  git -c core.autocrlf=false archive "$C" -- . ':(exclude)docs' ':(exclude)art' ':(exclude)research' | tar -x -C "$W/$1" || die archive
  cp docs/qa/pending/pileon-read/pileon_read3.gd "$W/$1/qa/godot/pileon_read3.gd" || die probe
  node --input-type=module -e "
    import { loadList, choose, applyRows } from 'file:///$(win "$REPO")/tools/trial-switches.mjs';
    import { readFileSync, writeFileSync } from 'node:fs';
    const root = '$(win "$W/$1")';
    const { rows, problems } = loadList(readFileSync(root + '/tools/trial-switches.json', 'utf8'));
    if (problems.length) throw new Error(problems.join('; '));
    for (const l of applyRows(root, choose(rows, rows.map((r) => r.id).join(',')))) console.log(l);
    const on = (f, re, label) => { const s = readFileSync(root + '/' + f, 'utf8'), t = s.replace(re, '\$1true'); if (t === s) throw new Error(f + ': ' + label + ' not switched on'); writeFileSync(root + '/' + f, t); console.log(f + ' ' + label + ' on'); };
    on('data/biomes/dials.json', /(\n\s*\"enabled\": )false/, 'enabled');
    on('data/fight/horde.json', /(\n\s*\"enabled\": )false/, 'enabled');
    if ('$2' === 'on') on('data/fight/horde.json', /(\"flight\": \{\"enabled\": )false/, 'flight.enabled');
  " > "$W/switches-$1.txt" || die switches
  ORB_RUN_DATA="$(win "$W/data-$1")" timeout 900 bash "$REPO/tools/godot-run.sh" --headless --path "$(win "$W/$1")" --import > "$W/import-$1.log" 2>&1 || die "import $1"
}
cell() { # <tree> <level> <pad> <one|two> <seeds>
  local n="$1_$2_$3_$4" two=""
  [ -f "$W/out/$n.done" ] && return 0
  [ "$4" = two ] && two="--two"
  mkdir -p "$W/data-cells/$n"
  ORB_RUN_DATA="$(win "$W/data-cells/$n")" timeout 3600 nice -n 10 bash "$REPO/tools/godot-run.sh" --headless --path "$(win "$W/$1")" --script res://qa/godot/pileon_read3.gd -- --level="$2" --pad="$3" $two --seeds="$5" > "$W/out/$n.out" 2>&1
  local rc=$?
  if [ $rc = 0 ] && grep -q "^PILE_DONE" "$W/out/$n.out"; then : > "$W/out/$n.done"; echo "$n done $(date +%H:%M), script errors $(grep -a -c 'SCRIPT ERROR' "$W/out/$n.out")"; else echo "STOP: $n exit $rc"; fi
}
export -f cell win; export W REPO
case "$STEP" in
  setup) tree ship off; tree fl on; echo setup done;;
  smoke) mkdir -p "$W/out"; cell fl medium heavy two 1; grep -a "^PILE {" "$W/out/fl_medium_heavy_two.out" | head -c 3000; rm -f "$W/out/fl_medium_heavy_two.done";;
  cells)
    mkdir -p "$W/out"
    {
      for tr in ship fl; do
        echo "$tr medium mixed one 10"; echo "$tr medium mixed two 10"
        echo "$tr medium heavy one 10"; echo "$tr medium heavy two 10"
        echo "$tr medium mash one 10"; echo "$tr medium mash two 6"
        echo "$tr medium medium one 6"; echo "$tr medium medium two 6"
        echo "$tr easy mixed one 10"; echo "$tr easy heavy one 10"
        echo "$tr easy mash one 6"; echo "$tr easy medium one 6"
      done
    } | xargs -P "${J:-3}" -n 5 bash -c 'cell "$@"' _
    echo ALL DONE;;
  *) die "step is setup, smoke or cells";;
esac
