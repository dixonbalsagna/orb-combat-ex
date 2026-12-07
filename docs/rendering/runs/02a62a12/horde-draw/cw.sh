#!/bin/bash
# cw.sh <site> <out name> <seed> <skip> <ticks> [normal]: the mash scene with the scratch page word horde=1 through Tools' capture-web at 960x540, vfxq=2;
# Reduce flashing on unless "normal". One capture at a time.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
mkdir -p "$P/w9/cap"
A=(--dir "$P/w9/$1/site" --path "/play/index.html?flashcap=1&vfxq=2&horde=1" --scenario mash --seed "$3" --skip "$4" --ticks "$5" --out "$P/w9/cap/$2" --width 960 --height 540 --session rendering-horde3)
[ "$6" != "normal" ] && A+=(--reduced)
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/capture-web.mjs "${A[@]}" > "$P/w9/cap/$2.log" 2>&1
echo "$2 exit $? frames $(ls "$P/w9/cap/$2" 2>/dev/null | grep -c '^frame-')"
