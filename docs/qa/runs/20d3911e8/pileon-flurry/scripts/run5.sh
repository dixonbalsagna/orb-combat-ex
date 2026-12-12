#!/bin/bash
# QA's Pile-On re-read with the flurry rule counting between presses (EP, 2026-12-12). From the repo root:
#   bash docs/qa/pending/pileon-read/run5.sh <empty work folder outside the repo> <commit> <setup|cells>
# One tree `orb` of <commit> in Orb's full build state: tools/orb-state.mjs (every trial row plus --lan's three); the gap 125 is in the commit's own data.
# Collector pileon_read4.gd (unchanged from the earlier read, so numbers compare). J=<jobs> Godot jobs at once (default 2), each below normal with its own ORB_RUN_DATA.
# A finished cell (.done) is skipped. Seeds are --base=1001 up (the collector's default), so the next read repeats exactly.
set -u
W=${1:?work folder}; C=${2:?commit}; STEP=${3:-cells}
REPO=$(pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
win() { cygpath -m "$1"; }
die() { echo "STOP: $*" >&2; exit 1; }
cell() { # <pad> <one|two> <seeds> [extra flags]
  local pad="$1" pl="$2" sd="$3"; shift 3
  local n="orb_medium_${pad}_${pl}" two=""
  [ -f "$W/out/$n.done" ] && return 0
  [ "$pl" = two ] && two="--two"
  mkdir -p "$W/data-cells/$n"
  ORB_RUN_DATA="$(win "$W/data-cells/$n")" timeout 3600 nice -n 10 bash "$REPO/tools/godot-run.sh" --headless --path "$(win "$W/orb")" --script res://qa/godot/pileon_read4.gd -- --level=medium --pad="$pad" $two --seeds="$sd" --lan "$@" > "$W/out/$n.out" 2>&1
  local rc=$?
  if [ $rc = 0 ] && grep -q "^PILE_DONE" "$W/out/$n.out"; then : > "$W/out/$n.done"; echo "$n done $(date +%H:%M), script errors $(grep -a -c 'SCRIPT ERROR' "$W/out/$n.out")"; else echo "STOP: $n exit $rc"; fi
}
export -f cell win; export W REPO
case "$STEP" in
  setup)
    [ -e "$W/orb" ] && die "$W/orb exists"
    mkdir -p "$W/orb" "$W/data-orb" "$W/out" || die mkdir
    git -c core.autocrlf=false archive "$C" -- . ':(exclude)docs' ':(exclude)art' ':(exclude)research' | tar -x -C "$W/orb" || die archive
    cp docs/qa/pending/pileon-read/pileon_read4.gd "$W/orb/qa/godot/pileon_read4.gd" || die probe
    node tools/orb-state.mjs "$(win "$W/orb")" > "$W/switches-orb.txt" 2>&1 || { cat "$W/switches-orb.txt"; die "orb-state"; }
    node tools/orb-state.mjs "$(win "$W/orb")" --check >> "$W/switches-orb.txt" 2>&1 || die "orb-state check"
    ORB_RUN_DATA="$(win "$W/data-orb")" timeout 900 bash "$REPO/tools/godot-run.sh" --headless --path "$(win "$W/orb")" --import > "$W/import-orb.log" 2>&1 || die import
    echo setup done;;
  cells)
    mkdir -p "$W/out"
    {
      echo "mixed one 10"; echo "mixed two 6"; echo "medium one 6"; echo "mash one 6"; echo "mash two 6"; echo "heavy one 6"
    } | xargs -P "${J:-2}" -L 1 bash -c 'cell "$@"' _
    echo ALL DONE;;
  *) die "step is setup or cells";;
esac
