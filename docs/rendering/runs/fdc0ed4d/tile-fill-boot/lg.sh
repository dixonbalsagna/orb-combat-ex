#!/bin/bash
# lg.sh: the tile fill's look-gate builds: bl/bb (base) and bl/park (fix), each with the scratch hook (hook.diff: page word bigplanet, scenario plainai),
# exported as is ("norm") and on an emulated slow machine ("slow": tile_ground.gd frame_room false, TILE_FILL_STEADY_US 750); the trees are put back after.
# One Godot at a time, below-normal, fresh data.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
O="$P/bl/out"; R="$O/lg.txt"; : > "$R"
for t in bb park; do
  T="$P/bl/$t"; cd "$T" || exit 1
  git -c core.autocrlf=false apply "$P/bl/hook.diff" && echo "$t hooked" >> "$R"
  export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
  bash "$G" --headless --path . --import > "$O/lg-$t-import.log" 2>&1
  for v in norm slow; do
    if [ "$v" = slow ]; then
      sed -i 's/field.frame_room = RenderTileField.steady_fill or _fill_dt < float(RenderLook.TILE_FILL_TARGET_US)/field.frame_room = false   # scratch: a slow machine/' render/core/tile_ground.gd
      sed -i -E "s/^const TILE_FILL_STEADY_US: int = [0-9]+ /const TILE_FILL_STEADY_US: int = 750 /" render/core/look.gd
    fi
    mkdir -p "$P/bl/web/$t-$v/site/play"
    bash "$G" --headless --path . --export-release Web "$P/bl/web/$t-$v/site/play/index.html" > "$O/lg-$t-$v-export.log" 2>&1
    echo "$t-$v export exit $? ($(ls "$P/bl/web/$t-$v/site/play" | wc -l) files; slow line $(grep -c 'scratch: a slow machine' render/core/tile_ground.gd), slice $(grep -o 'TILE_FILL_STEADY_US: int = [0-9]*' render/core/look.gd))" >> "$R"
  done
  git -c core.autocrlf=false apply -R "$P/bl/hook.diff" && echo "$t unhooked" >> "$R"
  cp "$P/bl/base/render/core/tile_ground.gd" render/core/tile_ground.gd
  cp "$P/bl/base/render/core/look.gd" render/core/look.gd
  cmp -s render/tools/flash_capture.gd "$P/bl/base/render/tools/flash_capture.gd" && echo "$t flash_capture back" >> "$R"
done
echo LGDONE >> "$R"
