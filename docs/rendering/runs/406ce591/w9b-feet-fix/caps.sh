#!/bin/bash
# caps.sh: the 9b opening, feet_check's default match (scratch scene plainai: AI against AI, no drive; match seed 1), ticks 1-40, 1280x720, vfxq=2,
# from w9b/web/base and w9b/web/fix, Reduce flashing then normal; one capture at a time; then frames compared by file.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
O="$P/w9b/cap"; mkdir -p "$O"; R="$O/list.txt"; : > "$R"
cap(){ A=(--dir "$P/w9b/web/$1/site" --path "/play/index.html?flashcap=1&vfxq=2" --scenario plainai --seed 1 --ticks 40 --out "$O/$2" --width 1280 --height 720 --session rendering-w9bfeet); [ "$3" != normal ] && A+=(--reduced); MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/capture-web.mjs "${A[@]}" > "$O/$2.log" 2>&1; echo "$2 exit $? frames $(ls "$O/$2" 2>/dev/null | grep -c '^frame-')" >> "$R"; }
cmpd(){ n=0; d=0; first=""; for f in "$O/$1"/frame-*.png; do b="$O/$2/$(basename "$f")"; n=$((n+1)); cmp -s "$f" "$b" || { d=$((d+1)); [ -z "$first" ] && first=$(basename "$f"); }; done; echo "$1 vs $2: $d of $n differ, first ${first:-none}" >> "$R"; }
cap base base-r; cap fix fix-r; cmpd base-r fix-r
cap base base-n normal; cap fix fix-n normal; cmpd base-n fix-n
echo CAPSDONE >> "$R"
