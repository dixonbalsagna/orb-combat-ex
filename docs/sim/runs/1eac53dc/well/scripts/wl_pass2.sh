#!/bin/sh
# wl_pass2.sh <scratchpad>: the well's second pass on $NS/wl (the snap keys, the trial row re-based on HEAD, desync coverage), then its gate
# again where those touch: data checks, well_check, parity (golden, switch off), Netcode's trial rollback and desync. Rendering's 15 read none
# of the changed files and stand from the first pass. One Godot job at a time, below normal, one fresh data folder.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; R="/c/Users/<user>/Documents/Claude Proj/Breakers-Like"; O="$NS/wlg2"
rm -rf "${NS:?}/wlg2"; mkdir -p "$O"
cd "$NS/wl" || exit 1
case "$(pwd -P)" in */scratchpad/wl) ;; *) echo refusing; exit 1 ;; esac
python -I "$NS/kick/well_pass2.py" "$NS/wl" "$R" || exit 1
export ORB_RUN_DATA="$NS/wlg2data"
rm -rf "${NS:?}/wlg2data"
node tools/validate.js > "$O/validate.txt" 2>&1; echo "validate: exit $?; $(tail -1 "$O/validate.txt")"
node tools/validate.js --self-test > "$O/selftest.txt" 2>&1; echo "self-test: exit $?; $(grep 'self-test:' "$O/selftest.txt")"
node tools/trial-switches.mjs --check > "$O/trial.txt" 2>&1; echo "trial switches: exit $?; $(tail -1 "$O/trial.txt")"
node tools/trial-switches-selftest.mjs > "$O/trialself.txt" 2>&1; echo "trial self-test: exit $?; $(tail -1 "$O/trialself.txt")"
node tools/lint-determinism.mjs > "$O/lint.txt" 2>&1; echo "determinism lint: exit $?"
node tools/ratchet-two-fighter.mjs > "$O/r2.txt" 2>&1; echo "two-fighter ratchet: exit $?; $(tail -1 "$O/r2.txt" | cut -c1-100)"
s=$(date +%s); timeout 1800 bash tools/godot-run.sh --headless --path . --script res://sim/core/tools/well_check.gd > "$O/well_check.txt" 2>&1
echo "well_check: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/well_check.txt")"; grep -E "^(FAIL|well:|WELL:)" "$O/well_check.txt"
s=$(date +%s); node tools/gate.mjs -- bash tools/godot-run.sh --path . --script res://sim/core/tools/parity.gd > "$O/parity.txt" 2>&1; echo "parity: exit $? in $(( $(date +%s) - s )) s; $(grep 'golden check\|SCRIPT ERROR lines' "$O/parity.txt" | tail -2 | tr '\n' ' ' | cut -c1-200)"
grep -n "^FAIL" "$O/parity.txt" | head -8 | cut -c1-240
echo "rows ok $(grep -c '^ok' "$O/parity.txt"), FAIL $(grep -c '^FAIL' "$O/parity.txt")"
s=$(date +%s); timeout 2400 bash tools/godot-run.sh --headless --path . --script res://net/tools/rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120 > "$O/rollback_trial.txt" 2>&1
echo "rollback --setup=trial (seed 2, 900 ticks, lan,p120): exit $? in $(( $(date +%s) - s )) s; $(grep -v '^$\|^WARNING\|^   at' "$O/rollback_trial.txt" | tail -2 | tr '\n' ' ' | cut -c1-300)"
s=$(date +%s); timeout 3600 bash tools/godot-run.sh --headless --path . --script res://net/tools/desync_check.gd -- --setup=trial --seeds=2 --ticks=900 --profiles=lan,p120 --out="$NS/wlg2/desync" > "$O/desync_trial.txt" 2>&1
echo "desync --setup=trial (seed 2, 900 ticks, lan,p120): exit $? in $(( $(date +%s) - s )) s; $(grep -v '^$\|^WARNING\|^   at' "$O/desync_trial.txt" | tail -2 | tr '\n' ' ' | cut -c1-300)"
grep -i "coverage\|still\|wel\." "$O/desync_trial.txt" | head -6 | cut -c1-300
echo wl pass2 done
