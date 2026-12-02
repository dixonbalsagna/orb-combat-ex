#!/bin/sh
# wl_gate.sh <scratchpad>: the gate on $NS/wl (main 1eac53dc + the well + its grants): data checks, lint, ratchets, parity (the golden with the
# switch off), Netcode's rollback and desync with the trial setup (the well on), and Rendering's 15. One Godot job at a time, below normal,
# one fresh data folder for the run.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/wlg"
rm -rf "${NS:?}/wlg"; mkdir -p "$O"
cd "$NS/wl" || exit 1
case "$(pwd -P)" in */scratchpad/wl) ;; *) echo refusing; exit 1 ;; esac
export ORB_RUN_DATA="$NS/wlgdata"
rm -rf "${NS:?}/wlgdata"
node tools/validate.js > "$O/validate.txt" 2>&1; echo "validate: exit $?; $(tail -1 "$O/validate.txt")"
node tools/trial-switches.mjs --check > "$O/trial.txt" 2>&1; echo "trial switches: exit $?; $(tail -1 "$O/trial.txt")"
node tools/lint-determinism.mjs > "$O/lint.txt" 2>&1; echo "determinism lint: exit $?; $(tail -1 "$O/lint.txt" | cut -c1-120)"
node tools/lint-godot-launch.mjs > "$O/launch.txt" 2>&1; echo "launch ratchet: exit $?; $(tail -1 "$O/launch.txt" | cut -c1-120)"
node tools/ratchet-two-fighter.mjs > "$O/r2.txt" 2>&1; echo "two-fighter ratchet: exit $?; $(tail -1 "$O/r2.txt" | cut -c1-100)"
node tools/ratchet-fighter-specific.mjs > "$O/rf.txt" 2>&1; echo "fighter-specific ratchet: exit $?; $(tail -1 "$O/rf.txt" | cut -c1-100)"
s=$(date +%s); node tools/gate.mjs -- bash tools/godot-run.sh --path . --script res://sim/core/tools/parity.gd > "$O/parity.txt" 2>&1; echo "parity: exit $? in $(( $(date +%s) - s )) s; $(grep 'golden check\|SCRIPT ERROR lines' "$O/parity.txt" | tail -2 | tr '\n' ' ' | cut -c1-200)"
grep -n "^FAIL" "$O/parity.txt" | head -8 | cut -c1-240
echo "rows ok $(grep -c '^ok' "$O/parity.txt"), FAIL $(grep -c '^FAIL' "$O/parity.txt")"
s=$(date +%s); timeout 2400 bash tools/godot-run.sh --headless --path . --script res://net/tools/rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120 > "$O/rollback_trial.txt" 2>&1
echo "rollback --setup=trial (seed 2, 900 ticks, lan,p120): exit $? in $(( $(date +%s) - s )) s; $(grep -v '^$\|^WARNING\|^   at' "$O/rollback_trial.txt" | tail -2 | tr '\n' ' ' | cut -c1-300)"
s=$(date +%s); timeout 3600 bash tools/godot-run.sh --headless --path . --script res://net/tools/desync_check.gd -- --setup=trial --seeds=2 --ticks=900 --profiles=lan,p120 --out="$NS/wlg/desync" > "$O/desync_trial.txt" 2>&1
echo "desync --setup=trial (seed 2, 900 ticks, lan,p120): exit $? in $(( $(date +%s) - s )) s; $(grep -v '^$\|^WARNING\|^   at' "$O/desync_trial.txt" | tail -2 | tr '\n' ' ' | cut -c1-300)"
echo "== Rendering's 15"
sh "$NS/rgates2.sh" "$NS/wl" "$O/rg"
echo wl gate done
