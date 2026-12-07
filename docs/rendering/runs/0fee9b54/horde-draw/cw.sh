#!/bin/bash
# cw.sh <tree> <out name> <skip> <ticks> <page words> [normal]: the mash scene through Tools' capture-web at 960x540, seed 12345, vfxq=2; Reduce flashing on unless "normal"
H="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad/h2"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
mkdir -p "$H/cap"
A=(--dir "$H/$1/build/site" --path "/play/index.html?flashcap=1&vfxq=2$5" --scenario mash --seed 12345 --skip "$3" --ticks "$4" --out "$H/cap/$2" --width 960 --height 540 --session rendering-horde2)
[ "$6" != "normal" ] && A+=(--reduced)
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/capture-web.mjs "${A[@]}" > "$H/cap/$2.log" 2>&1
echo "$2 exit $? frames $(ls "$H/cap/$2" 2>/dev/null | grep -c '^frame-')"
