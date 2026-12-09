#!/bin/bash
# where the fix's extra fill time goes: seeds 2 and 5 (big split slow), main and the fix back to back, with the node loops' real time and the reseat walks counted
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-cost2 $(date '+%a %H:%M') load before: $(tasklist //FI "IMAGENAME eq Godot*" | grep -c Godot) Godot processes" >> "$W/out/results.txt"
for s in 2 5; do
  for v in baseT2 fixT2; do
    cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
    TL=600 bash "$W/run.sh" pr2 "c2-$v-s$s" feet_check -- --size=big --split --slow --seeds=$s
  done
done
for v in baseT2 fixT2; do
  cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
  TL=600 bash "$W/run.sh" pr2 "c2s-$v-s5" feet_check -- --size=small --split --slow --seeds=5
done
echo "QCOST2DONE $(date '+%H:%M')" >> "$W/out/results.txt"
