#!/bin/bash
# QA's follow-up to the newest-build Pile-On read (EP, 2026-12-11): (1) the house count's positive control and every structure that falls; (2) gapTicks medium 113 to 125 with flight on.
# From the repo root: bash docs/qa/pending/pileon-read/run4.sh <work folder holding the trees ship, fl of run3.sh> <setup|cells>
# Trees: fl (flight on, gap 113) from run3.sh; g125 = a copy of fl with data/fight/horde.json gapTicks.medium 125. Collector pileon_read4.gd.
# J=<jobs> Godot jobs at once (default 2), each below normal with its own ORB_RUN_DATA. A finished cell (.done) is skipped.
set -u
W=${1:?work folder}; STEP=${2:-cells}
REPO=$(pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
win() { cygpath -m "$1"; }
die() { echo "STOP: $*" >&2; exit 1; }
cell() { # <tree> <tag> <level> <pad> <one|two> <seeds> <extra flags...>
  local tr="$1" tag="$2" lv="$3" pad="$4" pl="$5" sd="$6"; shift 6
  local n="${tr}_${tag}_${lv}_${pad}_${pl}" two=""
  [ -f "$W/out4/$n.done" ] && return 0
  [ "$pl" = two ] && two="--two"
  mkdir -p "$W/data-cells4/$n"
  ORB_RUN_DATA="$(win "$W/data-cells4/$n")" timeout 3600 nice -n 10 bash "$REPO/tools/godot-run.sh" --headless --path "$(win "$W/$tr")" --script res://qa/godot/pileon_read4.gd -- --level="$lv" --pad="$pad" $two --seeds="$sd" "$@" > "$W/out4/$n.out" 2>&1
  local rc=$?
  if [ $rc = 0 ] && grep -q "^PILE_DONE" "$W/out4/$n.out"; then : > "$W/out4/$n.done"; echo "$n done $(date +%H:%M), script errors $(grep -a -c 'SCRIPT ERROR' "$W/out4/$n.out")"; else echo "STOP: $n exit $rc"; fi
}
export -f cell win; export W REPO
case "$STEP" in
  setup)
    [ -e "$W/g125" ] && die "$W/g125 exists"
    cp -r "$W/fl" "$W/g125" || die copy
    [ -d "$W/g125/fl" ] && die nested
    node -e "
      const fs=require('fs');const f='$(win "$W")/g125/data/fight/horde.json';let s=fs.readFileSync(f,'utf8');
      const t=s.replace('\"medium\": 113','\"medium\": 125'); if(t===s) throw new Error('gap not found'); fs.writeFileSync(f,t); console.log('gapTicks medium 125');" > "$W/switches-g125.txt" || die gap
    mkdir -p "$W/data-g125"
    for t in fl g125; do cp docs/qa/pending/pileon-read/pileon_read4.gd "$W/$t/qa/godot/pileon_read4.gd" || die probe; done
    ORB_RUN_DATA="$(win "$W/data-g125")" timeout 900 bash "$REPO/tools/godot-run.sh" --headless --path "$(win "$W/g125")" --import > "$W/import-g125.log" 2>&1 || die import
    echo setup done;;
  cells)
    mkdir -p "$W/out4"
    {
      echo "g125 gap medium mixed one 10"; echo "g125 gap medium mixed two 10"; echo "g125 gap medium mash one 10"; echo "g125 gap medium mash two 6"
      echo "fl def medium mixed one 10"; echo "fl def medium mixed two 10"; echo "fl def medium heavy one 6"; echo "fl def medium heavy two 6"
      echo "fl ctl medium mixed one 1 --control"
      echo "fl lan medium mixed one 10 --lan"; echo "fl lan medium mixed two 10 --lan"; echo "fl lan medium heavy one 6 --lan"; echo "fl lan medium heavy two 6 --lan"
      echo "fl lanctl medium mixed one 1 --lan --control"
    } | xargs -P "${J:-2}" -L 1 bash -c 'cell "$@"' _
    echo ALL DONE;;
  reach)
    # the start town counted as the houses in roof reach of the start spot (rulings 2026-12-11 section 1c (4)); the first cells counted the start spot's whole place
    mkdir -p "$W/out4"
    for t in ship fl; do cp docs/qa/pending/pileon-read/pileon_read4.gd "$W/$t/qa/godot/pileon_read4.gd" || die probe; done
    {
      for tr in fl ship; do
        echo "$tr rc medium mixed one 10"; echo "$tr rc medium mixed two 10"; echo "$tr rc medium heavy one 6"; echo "$tr rc medium heavy two 6"
        echo "$tr rc easy mixed one 6"
      done
      echo "fl rc medium medium one 4"; echo "fl rc medium mash one 4"; echo "fl rc easy heavy one 6"
    } | xargs -P "${J:-2}" -L 1 bash -c 'cell "$@"' _
    echo ALL DONE;;
  *) die "step is setup, cells or reach";;
esac
