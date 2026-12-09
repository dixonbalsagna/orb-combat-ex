#!/bin/bash
# cw.sh <web tree> <out name> <skip> <ticks> <page words, & joined> [normal]: main's film scene plain (AI against AI, nothing staged), match seed 8,
# through Tools' capture-web at 1280x720, vfxq=2; Reduce flashing on unless "normal". One capture at a time.
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
mkdir -p "$W/cap"
A=(--dir "$W/web/$1/site" --path "/play/index.html?flashcap=1&vfxq=2&$5" --scenario plain --seed 8 --skip "$3" --ticks "$4" --out "$W/cap/$2" --width 1280 --height 720 --session rendering-fairrebake)
[ "$6" != "normal" ] && A+=(--reduced)
s=$(date +%s); MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" node tools/flash/capture-web.mjs "${A[@]}" > "$W/cap/$2.log" 2>&1; e=$?
echo "cap $2 exit $e ($(( $(date +%s) - s )) s) frames $(ls "$W/cap/$2" 2>/dev/null | grep -c '^frame-')" >> "$W/out/results.txt"
