#!/bin/bash
# cut.sh: the horde-draw patch, base -> park, owned files only, LF, a/ b/ headers
S="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad/h2"
cd "$S" || exit 1
out="$S/horde-draw.patch"; : > "$out"
for f in render/core/look.gd render/core/sim_host.gd render/core/fighter_view.gd render/core/pane_world.gd render/core/tile_field.gd render/core/sky_drive.gd render/core/tile_ground.gd; do
  git -c core.autocrlf=false diff --no-index "base/$f" "park/$f" >> "$out"
done
for f in render/tools/horde_draw_check.gd render/tools/horde_draw_check.gd.uid; do
  git -c core.autocrlf=false diff --no-index /dev/null "park/$f" >> "$out"
done
sed -i -e 's#a/base/#a/#g' -e 's#b/park/#b/#g' -e 's#a/park/#a/#g' "$out"
echo "lines $(wc -l < "$out") crlf $(tr -cd "\r" < "$out" | wc -c) sha1 $(sha1sum "$out" | cut -c1-8)"
