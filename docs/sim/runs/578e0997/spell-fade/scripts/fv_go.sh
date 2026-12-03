#!/bin/sh
# fv_go.sh <scratchpad>: F7 (a) on $NS/fv (HEAD + spell-fade + its Tools grant): data checks, import, flee_check in both shot modes, parity
# (golden, flee off on main). One Godot job at a time, below normal, one fresh data folder. Exit 0 only when flee_check passes both ways.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/fvg"
echo "== first: the well's net checks as CI runs them (wl_net.sh)"
sh "$NS/wl_net.sh" "$NS" > "$NS/wl_net.log" 2>&1; cat "$NS/wl_net.log"
echo "== F7 (a)"
rm -rf "${NS:?}/fvg"; mkdir -p "$O"
cd "$NS/fv" || exit 1
case "$(pwd -P)" in */scratchpad/fv) ;; *) echo refusing; exit 1 ;; esac
export ORB_RUN_DATA="$NS/fvgdata"
rm -rf "${NS:?}/fvgdata"
node tools/validate.js > "$O/validate.txt" 2>&1; echo "validate: exit $?; $(tail -1 "$O/validate.txt")"
node tools/validate.js --self-test > "$O/selftest.txt" 2>&1; echo "self-test: exit $?; $(grep 'self-test:' "$O/selftest.txt")"
node tools/lint-determinism.mjs > "$O/lint.txt" 2>&1; echo "determinism lint: exit $?"
node tools/ratchet-two-fighter.mjs > "$O/r2.txt" 2>&1; echo "two-fighter ratchet: exit $?; $(tail -1 "$O/r2.txt" | cut -c1-100)"
timeout 900 bash tools/godot-run.sh --headless --path . --import > "$O/import.txt" 2>&1; echo "import $?; parse errors $(grep -c 'Parse Error' "$O/import.txt"); script errors $(grep -c 'SCRIPT ERROR' "$O/import.txt")"
good=0
for mode in plain ballistic; do
  a=""; [ "$mode" = ballistic ] && a="-- --ballistic"
  s=$(date +%s); timeout 1800 bash tools/godot-run.sh --headless --path . --script res://sim/core/tools/flee_check.gd $a > "$O/flee_$mode.txt" 2>&1
  echo "flee_check ($mode): exit $? in $(( $(date +%s) - s )) s; $(grep '^FLEE:' "$O/flee_$mode.txt"); script errors $(grep -c 'SCRIPT ERROR' "$O/flee_$mode.txt")"
  grep -E "^FAIL|F7" "$O/flee_$mode.txt" | cut -c1-260
  grep -q "^FLEE: 0 check(s) failed" "$O/flee_$mode.txt" && good=$((good + 1))
done
s=$(date +%s); node tools/gate.mjs -- bash tools/godot-run.sh --path . --script res://sim/core/tools/parity.gd > "$O/parity.txt" 2>&1; echo "parity: exit $? in $(( $(date +%s) - s )) s; $(grep 'golden check\|SCRIPT ERROR lines' "$O/parity.txt" | tail -2 | tr '\n' ' ' | cut -c1-200)"
grep -n "^FAIL" "$O/parity.txt" | head -8 | cut -c1-240
echo "rows ok $(grep -c '^ok' "$O/parity.txt"), FAIL $(grep -c '^FAIL' "$O/parity.txt")"
echo "fv go done (flee_check passed $good of 2)"
[ $good = 2 ]
