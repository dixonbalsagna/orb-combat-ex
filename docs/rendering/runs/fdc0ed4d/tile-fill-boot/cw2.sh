#!/bin/bash
# cw2.sh <site> <out name> <skip> <ticks> [normal]: the scratch scene plainai (AI against AI, no drive), match seed 8, the scratch page word bigplanet
# (feet_check --size=big's match), through Tools' capture-web at 1280x720, vfxq=2; Reduce flashing on unless "normal". One capture at a time.
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
mkdir -p "$P/bl/cap"
A=(--dir "$P/bl/web/$1/site" --path "/play/index.html?flashcap=1&vfxq=2&bigplanet=1" --scenario plainai --seed 8 --skip "$3" --ticks "$4" --out "$P/bl/cap/$2" --width 1280 --height 720 --session rendering-tilefill)
[ "$5" != "normal" ] && A+=(--reduced)
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/capture-web.mjs "${A[@]}" > "$P/bl/cap/$2.log" 2>&1
echo "$2 exit $? frames $(ls "$P/bl/cap/$2" 2>/dev/null | grep -c '^frame-')"
