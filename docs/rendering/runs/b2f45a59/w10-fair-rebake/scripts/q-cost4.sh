#!/bin/bash
# play's case: the fill on the wall clock (no work clock: a slow headless frame gives play's least slice and no frame room), main and the fix back to back
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-cost4 $(date '+%a %H:%M') load before: $(tasklist //FI "IMAGENAME eq Godot*" | grep -c Godot) Godot processes" >> "$W/out/results.txt"
one(){ for v in baseT3 fixT3; do cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1; TL=600 bash "$W/run.sh" pr2 "c4$1-$v-s$2" feet_check -- $3 --wallclock --seeds=$2; done; }
one b 2 "--size=big --split"
one b 5 "--size=big --split"
one b 10 "--size=big --split"
one s 5 "--size=small --split"
one s 8 "--size=small --split"
one d 2 ""
echo "QCOST4DONE $(date '+%H:%M')" >> "$W/out/results.txt"
