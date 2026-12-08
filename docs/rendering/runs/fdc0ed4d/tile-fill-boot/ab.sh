#!/bin/bash
# ab.sh <out tag> <base|fix> <steady slice us> <probe|check> -- <args>: one run on bl/park with tile_field.gd swapped in (bl/base's or bl/fix's) and
# look.gd's TILE_FILL_STEADY_US set (5000 as shipped; 750 = play's slice on a slow frame); the tree is put back (fix, 5000) after. One Godot job, below-normal, fresh data.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
T="$P/bl/park"; O="$P/bl/out"; tag="$1"; code="$2"; us="$3"; what="$4"; shift 5
cp "$P/bl/$code/render/core/tile_field.gd" "$T/render/core/tile_field.gd" 2>/dev/null || cp "$P/bl/$code/tile_field.gd" "$T/render/core/tile_field.gd"
sed -i -E "s/^const TILE_FILL_STEADY_US: int = [0-9]+ /const TILE_FILL_STEADY_US: int = $us /" "$T/render/core/look.gd"
[ -n "$SLOW" ] && sed -i 's/field.frame_room = RenderTileField.steady_fill or _fill_dt < float(RenderLook.TILE_FILL_TARGET_US)/field.frame_room = false   # probe: a slow machine/' "$T/render/core/tile_ground.gd"
cd "$T" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
script=res://render/tools/feet_probe3.gd; [ "$what" = check ] && script=res://render/tools/feet_check.gd
s=$(date +%s); bash "$G" --headless --path . --script "$script" -- "$@" > "$O/$tag.log" 2>&1; e=$?
echo "$tag ($code, slice $us${SLOW:+, frame_room false}, $what $*) exit $e ($(( $(date +%s) - s )) s): $(grep -E '^(ok|FAIL)' "$O/$tag.log" | tail -1)" >> "$O/results.txt"
cp "$P/bl/fix/tile_field.gd" "$T/render/core/tile_field.gd"
cp "$P/bl/base/render/core/tile_ground.gd" "$T/render/core/tile_ground.gd"
sed -i -E "s/^const TILE_FILL_STEADY_US: int = [0-9]+ /const TILE_FILL_STEADY_US: int = 5000 /" "$T/render/core/look.gd"
