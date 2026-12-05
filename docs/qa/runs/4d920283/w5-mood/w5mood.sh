#!/bin/bash
# The window 5 mood read. Run from the repo root.   bash w5mood.sh <scratch folder> <setup|smoke|records|ledger>
set -u
W=${1:?folder}; STEP=${2:?step}
REPO=$(pwd)
HERE=$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd)
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
C=4d920283
P="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800"
win() { cygpath -m "$1"; }
G() { ORB_RUN_DATA="$(win "$W/data-$1")" nice -n 10 bash "$REPO/tools/godot-run.sh" "${@:2}"; }

setup() {
  mkdir -p "$W/tree" "$W/data-a" "$W/data-b" "$W/data-c" "$W/out" || return 1
  git -c core.autocrlf=false archive "$C" -- . ':(exclude)docs' ':(exclude)art' ':(exclude)research' | tar -x -C "$W/tree" || return 1
  node "$HERE/ledger_make.js" "$REPO/docs/sim/runs/913f3587/mood-ledger/scripts/mood_ledger.gd.txt" "$(win "$W/tree/qa/godot/records.gd")" "$(win "$W/tree/qa/godot/mood_ledger_qa.gd")" || return 1
  G a --path "$(win "$W/tree")" --import > "$W/out/import.log" 2>&1 || { echo "import failed"; return 1; }
  echo setup ok
}
ledger_one() { # <name> <data slot> <level> <mash or ""> <first seed> <count>
  G "$2" --path "$(win "$W/tree")" --script res://qa/godot/mood_ledger_qa.gd -- "$5" "$6" "$3" $4 > "$W/out/led_$1_$5.txt" 2>&1
}
smoke() {
  ledger_one smoke a easy mash 1 1; echo "exit $?"; grep -c "SCRIPT ERROR\|Parse Error" "$W/out/led_smoke_1.txt"; grep "^LEDGER" "$W/out/led_smoke_1.txt" | cut -c1-300
}
records() { # Medium, computer against computer, 60; then Easy with the scripted masher, 24
  for b in 1 21 41; do
    QA_PLANET="$P;level=medium" G "$([ $b = 1 ] && echo a || { [ $b = 21 ] && echo b || echo c; })" --path "$(win "$W/tree")" --script res://qa/godot/records.gd -- 20 $b --arm=default --out="$(win "$W/out/med_$b.json")" > "$W/out/med_$b.log" 2>&1 &
  done
  wait; echo "medium done $(date +%H:%M)"
  for b in 1 9 17; do
    QA_HUMAN=mash QA_PLANET="$P;level=easy" G "$([ $b = 1 ] && echo a || { [ $b = 9 ] && echo b || echo c; })" --path "$(win "$W/tree")" --script res://qa/godot/records.gd -- 8 $b --arm=default --out="$(win "$W/out/mash_$b.json")" > "$W/out/mash_$b.log" 2>&1 &
  done
  wait; echo "masher done $(date +%H:%M)"
}
ledger() { # the impulse ledger, seeds 1 to 12: Easy computers (the last ledger's own setup), Easy with the masher, Medium computers
  ledger_one easycpu a easy "" 1 12 &
  ledger_one mash b easy mash 1 12 &
  ledger_one medcpu c medium "" 1 12 &
  wait; echo "ledger done $(date +%H:%M)"
}
"$STEP"
