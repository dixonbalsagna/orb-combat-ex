#!/bin/sh
# pp_go.sh <scratchpad>: the on-arm pre-brink split probe (docs/sim/onarm-prebrink-split-plan.md) on main. Tree $NS/pp = a clean export of main.
# One Godot job at a time (2 processes), below normal, a fresh data folder each. A one-match smoke test first (stops on any script error); then
# Hard off, seeds 1001-1024, default and swap arms; then QA's five trial rows on (Tools' applyRows, scratch tree only); then Hard on, the same.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/ppo"; mkdir -p "$O"
cd "$NS/pp" || exit 1
case "$(pwd -P)" in */scratchpad/pp) ;; *) echo refusing; exit 1 ;; esac
cp "$NS/kick/onarm_probe.gd" qa/godot/onarm_probe.gd || exit 1
run() {   # tag args...
  n="$1"; shift
  rm -rf "${NS:?}/ppdata_$n"
  s=$(date +%s); ORB_RUN_DATA="$NS/ppdata_$n" timeout 7200 bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.out" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.out"); WAVE lines $(grep -c '^WAVE {' "$O/$n.out")"
}
run import --import
run smoke --script res://qa/godot/onarm_probe.gd -- --level=hard --arm=default 1 999
if [ "$(grep -c 'SCRIPT ERROR' "$O/smoke.out")" != "0" ] || [ "$(grep -c '^WAVE {' "$O/smoke.out")" != "1" ]; then grep -n "SCRIPT ERROR" -A3 "$O/smoke.out" | head -12; echo "smoke failed: stop"; exit 1; fi
grep '^WAVE {' "$O/smoke.out" | python -I -c "import sys,json; w=json.loads(sys.stdin.read()[5:]); print('smoke split:', json.dumps(w['split'])[:600])"
for arm in default swap; do run "hard_off_$arm" --script res://qa/godot/onarm_probe.gd -- --level=hard --arm=$arm 24 1001; done
node "$NS/kick/apply_five.mjs" "$NS/pp" > "$O/apply_five.txt" 2>&1; echo "five rows on: $(cat "$O/apply_five.txt" | tr '\n' ';' | cut -c1-400)"
for arm in default swap; do run "hard_on_$arm" --script res://qa/godot/onarm_probe.gd -- --level=hard --arm=$arm 24 1001; done
grep -h '^WAVE_RUN' "$O"/hard_*.out | cut -c1-400
echo "pp go done"
