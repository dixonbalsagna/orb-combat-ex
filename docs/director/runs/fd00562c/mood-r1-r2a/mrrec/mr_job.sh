#!/bin/bash
# mr_job.sh <tree> <arm> <count> <base seed> <out name> [QA_HUMAN mode]: Medium records with the chain probe (zz_ch.gd), QA's planet ring.
N="<scratch>"
R="<user>/Documents/Claude Proj/Breakers-Like"
T="$1"; A="$2"; K="$3"; B="$4"; O="$5"; H="${6:-}"
export ORB_RUN_DATA="$N/orb-run-data/mr-$O"; rm -rf "${ORB_RUN_DATA:?}"; mkdir -p "$ORB_RUN_DATA"
t0=$(date +%s)
QA_HUMAN="$H" QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=medium" timeout 3600 nice -n 10 bash "$R/tools/godot-run.sh" --headless --path "$N/$T" --script res://qa/godot/zz_ch.gd -- $K $B --arm=$A --out="$N/g/mr/$O.json" > "$N/g/mr/$O.log" 2>&1
echo "$(date +%H:%M:%S) $O exit $? in $(( $(date +%s) - t0 )) s, $(grep -a -c 'SCRIPT ERROR' "$N/g/mr/$O.log") script errors" >> "$N/g/mr/jobs.txt"
