#!/bin/bash
# bpweb.sh: bl/bp (fdc0ed4dc + boot-by-path alone) exported for the web; then Tools' mash scene, seed 12345, 240 ticks at 960x540, from it and from bl/web/bb-norm
# (fdc0ed4dc + the scratch hook, which changes nothing without its page words), Reduce flashing then normal. One Godot, then one capture at a time, below-normal.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
G="C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/godot-run.sh"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
O="$P/bl/out"; R="$O/bp.txt"; : > "$R"
cd "$P/bl/bp" || exit 1
export ORB_RUN_DATA="$(bash "$G" --fresh --where)"
bash "$G" --headless --path . --import > "$O/bp-import.log" 2>&1; echo "bp import exit $?" >> "$R"
mkdir -p "$P/bl/web/bp-norm/site/play"
bash "$G" --headless --path . --export-release Web "$P/bl/web/bp-norm/site/play/index.html" > "$O/bp-export.log" 2>&1; echo "bp export exit $?" >> "$R"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
cap(){ A=(--dir "$P/bl/web/$1/site" --path "/play/index.html?flashcap=1&vfxq=2" --scenario mash --seed 12345 --ticks 240 --out "$P/bl/cap/$2" --width 960 --height 540 --session rendering-bootpath); [ "$3" != normal ] && A+=(--reduced); MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/capture-web.mjs "${A[@]}" > "$P/bl/cap/$2.log" 2>&1; echo "$2 exit $? frames $(ls "$P/bl/cap/$2" 2>/dev/null | grep -c '^frame-')" >> "$R"; }
cmpd(){ n=0; d=0; first=""; for f in "$P/bl/cap/$1"/frame-*.png; do b="$P/bl/cap/$2/$(basename "$f")"; n=$((n+1)); cmp -s "$f" "$b" || { d=$((d+1)); [ -z "$first" ] && first=$(basename "$f"); }; done; echo "$1 vs $2: $d of $n differ, first ${first:-none}" >> "$R"; }
cap bb-norm mash-base-r; cap bp-norm mash-bp-r; cmpd mash-base-r mash-bp-r
cap bb-norm mash-base-n normal; cap bp-norm mash-bp-n normal; cmpd mash-base-n mash-bp-n
echo BPDONE >> "$R"
