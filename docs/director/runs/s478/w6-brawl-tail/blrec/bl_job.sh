#!/bin/bash
# bl_job.sh <tree> <arm>...: Medium computer-against-computer records with the brawl probe, seeds 1-30, one arm after another.
N="<scratch>"
R="<user>/Documents/Claude Proj/Breakers-Like"
while [ $# -ge 2 ]; do
  T="$1"; A="$2"; shift 2
  export ORB_RUN_DATA="$N/orb-run-data/bl-$T-$A"; rm -rf "${ORB_RUN_DATA:?}"; mkdir -p "$ORB_RUN_DATA"
  t0=$(date +%s)
  QA_PLANET="gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800;level=medium" timeout 3600 nice -n 10 bash "$R/tools/godot-run.sh" --headless --path "$N/$T" --script res://qa/godot/zz_bl.gd -- 30 1 --arm=$A --out="$N/g/bl/${T}_$A.json" > "$N/g/bl/${T}_$A.log" 2>&1
  echo "$(date +%H:%M:%S) $T $A exit $? in $(( $(date +%s) - t0 )) s, $(grep -a -c 'SCRIPT ERROR' "$N/g/bl/${T}_$A.log") script errors" >> "$N/g/bl/jobs.txt"
done
