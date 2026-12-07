#!/bin/bash
# build.sh <tree>: import, a short headless parse run, then a Web export into <tree>/build/site/play; fresh data folder; one Godot at a time
H="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad/h2"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
export ORB_RUN_DATA="$(bash tools/godot-run.sh --fresh --where)"
T="$H/$1"
bash tools/godot-run.sh --headless --path "$T" --import > "$H/$1-import.log" 2>&1
echo "$1 import exit $?"
bash tools/godot-run.sh --headless --path "$T" --quit-after 20 > "$H/$1-parse.log" 2>&1
echo "$1 parse exit $? ; errors: $(grep -ci 'parse error\|SCRIPT ERROR' "$H/$1-parse.log")"
mkdir -p "$T/build/site/play"
bash tools/godot-run.sh --headless --path "$T" --export-release Web "$T/build/site/play/index.html" > "$H/$1-export.log" 2>&1
echo "$1 export exit $? $(ls "$T/build/site/play" | wc -l) files"
