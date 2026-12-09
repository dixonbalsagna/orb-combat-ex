#!/bin/bash
# node time by job kind (rebakes, new tiles), main and the fix back to back: big seed 5, small seed 5 (the two widest gaps)
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-cost3 $(date '+%a %H:%M') load before: $(tasklist //FI "IMAGENAME eq Godot*" | grep -c Godot) Godot processes" >> "$W/out/results.txt"
for v in baseT3 fixT3; do
  cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
  TL=600 bash "$W/run.sh" pr2 "c3s-$v-s5" feet_check -- --size=small --split --slow --seeds=5
done
for v in baseT3 fixT3; do
  cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
  TL=600 bash "$W/run.sh" pr2 "c3-$v-s5" feet_check -- --size=big --split --slow --seeds=5
done
echo "QCOST3DONE $(date '+%H:%M')" >> "$W/out/results.txt"
