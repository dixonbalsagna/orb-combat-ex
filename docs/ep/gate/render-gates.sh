#!/bin/bash
# Rendering's gates, for run-gate.sh. Usage: render-gates.sh <tree> <out>. Needs GODOT in the environment.
: "${GODOT:?set GODOT to the Godot console exe}"
# every run through tools/godot-run.sh, so none touches a person's game data
G="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/godot-run.sh"
export ORB_GODOT_EXE="${ORB_GODOT_EXE:-$GODOT}" ORB_FRESH=
# run alone, a new data folder each time (the caches are keyed by data, not code); inside run-gate.sh, its folder
export ORB_RUN_DATA="${ORB_RUN_DATA:-$(ORB_RUN_DATA="$2-userdata" bash "$G" --fresh --where)}"
cd "$1" || exit 1
O="$2"; mkdir -p "$O"
"$G" --headless --path . --import > "$O/import.log" 2>&1
run(){ n=$1; shift; "$G" --headless --path . --script res://render/tools/$n.gd "$@" > "$O/$n$TAG.log" 2>&1; echo "$n$TAG exit $?" >> "$O/results.txt"; }
# a run with its own time limit in seconds (the launcher stops it, exit 124): tl <seconds> <check> [args]
tl(){ s=$1; n=$2; shift 2; "$G" --time-limit "$s" --headless --path . --script res://render/tools/$n.gd "$@" > "$O/$n$TAG.log" 2>&1; echo "$n$TAG exit $?" >> "$O/results.txt"; }
: > "$O/results.txt"
( run seam_sweep -- --size=1280x720; run ground_check; run flight_check; run flash_check; run pane_check; run lane_check; run drawn_check -- --tiles; run ground_link_check ) &
( run feet_check; TAG=_small run feet_check -- --size=small --split; TAG=_big run feet_check -- --size=big --split; TAG=_slow tl 600 feet_check -- --slow; TAG=_slow_small tl 600 feet_check -- --size=small --split --slow; TAG=_slow_big tl 900 feet_check -- --size=big --split --slow ) &
( run determinism; TAG=_intro run determinism -- --intro --seeds=2 --ticks=900; run cue_check -- --profile=spaced; run patch_check; run shape_check; run back_check ) &
( run sky_check; run flash_reg_check; run depth_check; run open_check; run after_check; run hud_words_check; run stage_check; run dev_keys_check; run horde_draw_check; run fore_line_check; run rebake_reach_check; run shadow_share_check ) &
wait
(cd "$1" && node tools/validate.js > "$O/validate.log" 2>&1; echo "validate exit $?" >> "$O/results.txt")
echo DONE >> "$O/results.txt"
