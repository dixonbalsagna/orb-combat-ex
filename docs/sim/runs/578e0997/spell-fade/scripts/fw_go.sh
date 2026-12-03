#!/bin/sh
# fw_go.sh <scratchpad>: F7 (a)'s read on $NS/fw (a copy of the window-4 target tree: main + the eight pieces, L4 300 among them), QA's six
# trial rows on. Hard, seeds 1001-1024, default and swap: first without the lever ("base"), then with spell-fade.patch applied ("lever").
# The probe is onarm_probe2.gd (the split's ledgers plus the fade in flee spells and by bucket). One Godot job at a time (2 processes), below
# normal, a fresh data folder each.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/fwo"; mkdir -p "$O"
cd "$NS/fw" || exit 1
case "$(pwd -P)" in */scratchpad/fw) ;; *) echo refusing; exit 1 ;; esac
cp "$NS/kick/onarm_probe2.gd" qa/godot/onarm_probe2.gd || exit 1
run() {   # tag args...
  n="$1"; shift
  rm -rf "${NS:?}/fwdata_$n"
  s=$(date +%s); ORB_RUN_DATA="$NS/fwdata_$n" timeout 7200 bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.out" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.out"); WAVE lines $(grep -c '^WAVE {' "$O/$n.out")"
}
node "$NS/kick/apply_six.mjs" "$NS/fw" > "$O/apply_six.txt" 2>&1; echo "six rows on: $(tr '\n' ';' < "$O/apply_six.txt" | cut -c1-500)"
run import --import
run smoke --script res://qa/godot/onarm_probe2.gd -- --level=hard --arm=default 1 999
if [ "$(grep -c 'SCRIPT ERROR' "$O/smoke.out")" != "0" ] || [ "$(grep -c '^WAVE {' "$O/smoke.out")" != "1" ]; then grep -n "SCRIPT ERROR" -A3 "$O/smoke.out" | head -12; echo "smoke failed: stop"; exit 1; fi
for arm in default swap; do run "hard_base_$arm" --script res://qa/godot/onarm_probe2.gd -- --level=hard --arm=$arm 24 1001; done
git -c core.autocrlf=false -c core.eol=lf apply "$NS/spell-fade.patch" && echo "spell-fade applied" || { echo "spell-fade did not apply: stop"; exit 1; }
run import2 --import
for arm in default swap; do run "hard_lever_$arm" --script res://qa/godot/onarm_probe2.gd -- --level=hard --arm=$arm 24 1001; done
grep -h '^WAVE_RUN' "$O"/hard_*.out | cut -c1-400
echo "fw go done"
