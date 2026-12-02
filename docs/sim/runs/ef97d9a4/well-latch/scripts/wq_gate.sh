#!/bin/sh
# wq_gate.sh <scratchpad>: the well-latch add-on on $NS/wq (main ef97d9a4 + well x3 + snap + kick/well_latch.py): the row, well_check,
# Encounter's snap_rules_check, the row's negative control (the line taken out), the determinism lint and parity (the well off).
# One Godot job at a time (2 processes), below normal, a fresh data folder each.
set -u
powershell -NoProfile -Command "(Get-Process -Id $(cat /proc/$$/winpid)).PriorityClass = 'BelowNormal'"
NS="${1:?scratchpad}"; O="$NS/wqg"; mkdir -p "$O"
cd "$NS/wq" || exit 1
case "$(pwd -P)" in */scratchpad/wq) ;; *) echo refusing; exit 1 ;; esac
LINE="tgt == null and not SimDir.approaching(f))"
grep -q "$LINE" sim/core/well.gd || { echo "the line isn't in: stop"; exit 1; }
grep -q "_latchSnap" sim/core/tools/well_check.gd || python -I "$NS/kick/well_latch_check.py" . || exit 1
rm -f sim/core/tools/latch_probe.gd sim/core/tools/latch_probe.gd.uid
run() {   # tag args...
  n="$1"; shift
  rm -rf "${NS:?}/wqdata_$n"
  s=$(date +%s); ORB_RUN_DATA="$NS/wqdata_$n" timeout 2400 bash tools/godot-run.sh --headless --path . "$@" > "$O/$n.txt" 2>&1
  echo "$n: exit $? in $(( $(date +%s) - s )) s; script errors $(grep -c 'SCRIPT ERROR' "$O/$n.txt")"
}
run well_check --script res://sim/core/tools/well_check.gd
grep -h "^FAIL\|snap latch\|^WELL:" "$O/well_check.txt" | cut -c1-260
run snap_rules_check --script res://sim/director/tools/snap_rules_check.gd
grep -h "^FAIL\|^SNAP RULES:" "$O/snap_rules_check.txt" | cut -c1-200
cp sim/core/well.gd "$NS/wq_well_fixed.gd"
python -I - <<'PY'
p = "sim/core/well.gd"; s = open(p, encoding="utf-8", newline="").read()
s = s.replace("tgt == null and not SimDir.approaching(f))", "tgt == null)"); open(p, "w", encoding="utf-8", newline="").write(s)
PY
run well_check_neg --script res://sim/core/tools/well_check.gd
grep -h "^FAIL\|^WELL:" "$O/well_check_neg.txt" | cut -c1-260
cp "$NS/wq_well_fixed.gd" sim/core/well.gd
grep -q "$LINE" sim/core/well.gd && echo "line restored" || { echo "the line did not come back: stop"; exit 1; }
node tools/lint-determinism.mjs > "$O/lint.txt" 2>&1; echo "determinism lint: exit $?; $(tail -1 "$O/lint.txt" | cut -c1-120)"
s=$(date +%s); ORB_RUN_DATA="$NS/wqdata_parity" node tools/gate.mjs -- bash tools/godot-run.sh --path . --script res://sim/core/tools/parity.gd > "$O/parity.txt" 2>&1; echo "parity: exit $? in $(( $(date +%s) - s )) s; $(grep 'golden check\|SCRIPT ERROR lines' "$O/parity.txt" | tail -2 | tr '\n' ' ' | cut -c1-200)"
echo "rows ok $(grep -c '^ok' "$O/parity.txt"), FAIL $(grep -c '^FAIL' "$O/parity.txt")"
echo "wq gate done"
