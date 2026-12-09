#!/bin/bash
# each fill's wall time on the slow emulation (big split slow), main and the fix one seed at a time back to back, with the nodes read, the marks' ask time
# (both) and the new order's own time (the fix): the probe tree w10/pr2, one job at a time, each under a limit
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
echo "== q-wall3 $(date '+%a %H:%M') load before: $(tasklist //FI "IMAGENAME eq Godot*" | grep -c Godot) Godot processes on the machine" >> "$W/out/results.txt"
for s in 1 2 3 4 5 6 7 8 9 10; do
  for v in baseT fixT; do
    cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
    TL=600 bash "$W/run.sh" pr2 "w3-$v-s$s" feet_check -- --size=big --split --slow --seeds=$s
  done
done
for s in 2 5 8; do
  for v in baseT fixT; do
    cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
    TL=600 bash "$W/run.sh" pr2 "w3d-$v-s$s" feet_check -- --slow --seeds=$s
    cp "$W/var/tf-$v.gd" "$W/pr2/render/core/tile_field.gd" || exit 1
    TL=600 bash "$W/run.sh" pr2 "w3s-$v-s$s" feet_check -- --size=small --split --slow --seeds=$s
  done
done
echo "QWALL3DONE $(date '+%H:%M')" >> "$W/out/results.txt"
