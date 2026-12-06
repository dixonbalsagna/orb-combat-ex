#!/bin/bash
set -u
cd <repo root>
W="$1"; export GODOT=<path to the Godot 4.7.2 console exe>
win() { cygpath -m "$1"; }
mkdir -p "$W/5c-pc" "$W/out-pc"
(cd "$W/off" && ORB_RUN_DATA="$(win "$W/orb-run-data-off")" QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=easy" \
  nice -n 10 node qa/godot/run-arm.js --count=60 --jobs=3 --out="$(win "$W/5c-pc/records.json")" --md="$(win "$W/5c-pc/rows.md")") > "$W/5c-pc/run.log" 2>&1
echo "5c done $? $(date +%H:%M)"
for b in 1 2 3 4; do for sw in off on; do for arm in default swap; do
  n="b${b}_medium_${sw}_${arm}"
  [ -f "$W/out-pc/$n.done" ] && continue
  ORB_RUN_DATA="$(win "$W/orb-run-data-$sw")" nice -n 10 node qa/godot/run-chunks.js --root="$(win "$W/$sw")" --script=res://qa/godot/wave_read.gd \
    --total=12 --chunks=3 --base="${b}001" --out="$(win "$W/out-pc/$n")" -- --level=medium --arm="$arm" || { echo "STOP $n"; exit 1; }
  grep -l "SCRIPT ERROR" "$W/out-pc/$n"_*.out && { echo "script error $n"; exit 1; }
  : > "$W/out-pc/$n.done"; echo "$n done $(date +%H:%M)"
done; done; done
echo "ALL DONE"
