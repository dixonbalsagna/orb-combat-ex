#!/bin/bash
# nh_job.sh <tree> <human mode or cpu> <count> <base seed> <out name>: Medium records, QA's planet ring.
N="<scratch>"
R="<user>/Documents/Claude Proj/Breakers-Like"
T="$1"; M="$2"; K="$3"; B="$4"; O="$5"
export ORB_RUN_DATA="$N/orb-run-data/nh-$O"; rm -rf "${ORB_RUN_DATA:?}"; mkdir -p "$ORB_RUN_DATA"
t0=$(date +%s); if [ "$M" = cpu ]; then H=""; else H="$M"; fi
QA_HUMAN="$H" QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=medium" timeout 3000 nice -n 10 bash "$R/tools/godot-run.sh" --headless --path "$N/$T" --script res://qa/godot/records.gd -- $K $B --arm=default --out="$N/g/nh/$O.json" > "$N/g/nh/$O.log" 2>&1
echo "$(date +%H:%M:%S) $O exit $? in $(( $(date +%s) - t0 )) s, $(grep -a -c 'SCRIPT ERROR' "$N/g/nh/$O.log") script errors" >> "$N/g/nh/jobs.txt"
