#!/bin/bash
# render-old-opening: Rendering's gates on two copies of the EP's s480 tree, one Godot job at a time, below-normal priority, a fresh data folder per tree.
#   n: s480 as the gate has it (planet.json touchClear 4876) + this park's pin in sweep_check
#   o: s480 with planet.json touchClear 0 (the old opening), no other change: the reference for what each check saw before the clear opening
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad"
R="C:/Users/<user>/Documents/Claude Proj/Breakers-Like"
G="$R/tools/godot-run.sh"
O="$P/ro/out"; mkdir -p "$O/n" "$O/o"
WP=$(cat /proc/$$/winpid)
powershell -NoProfile -Command "(Get-Process -Id $WP).PriorityClass = 'BelowNormal'" > /dev/null 2>&1
DN="$(bash "$G" --fresh --where)"; DO="$(bash "$G" --fresh --where)"
: > "$O/results.txt"
imp(){ ( export ORB_RUN_DATA="$2"; cd "$P/ro/$1" && bash "$G" --headless --path . --import > "$O/$1/import.log" 2>&1; echo "$1 import exit $?" >> "$O/results.txt" ); }
one(){ t=$1; d=$2; tag=$3; n=$4; shift 4
	( export ORB_RUN_DATA="$d"; cd "$P/ro/$t" && s=$(date +%s) && bash "$G" --headless --path . --script res://render/tools/$n.gd "$@" > "$O/$t/$n$tag.log" 2>&1; e=$?; echo "$t $n$tag exit $e ($(grep -c '^FAIL' "$O/$t/$n$tag.log") FAIL lines, $(( $(date +%s) - s )) s)" >> "$O/results.txt" ); }
both(){ one n "$DN" "$@"; one o "$DO" "$@"; }
imp n "$DN"; imp o "$DO"
both "" sweep_check
echo SWEEPDONE >> "$O/results.txt"
both "" props_check
both "" cover_water_check
both "" lake_water_check
both "" match_recorder_check
both "" seam_sweep -- --size=1280x720
both "" ground_check
both "" flight_check
both "" flash_check
both "" pane_check
both "" lane_check
both "" drawn_check -- --tiles
both "" ground_link_check
both "" feet_check
both _small feet_check -- --size=small --split
both _big feet_check -- --size=big --split
both "" determinism
both _intro determinism -- --intro --seeds=2 --ticks=900
both "" cue_check -- --profile=spaced
both "" patch_check
both "" shape_check
both "" sky_check
both "" flash_reg_check
both "" depth_check
both "" open_check
both "" after_check
both "" hud_words_check
both "" stage_check
both "" dev_keys_check
echo DONE >> "$O/results.txt"
