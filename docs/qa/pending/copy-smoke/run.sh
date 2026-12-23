#!/bin/bash
# Smoke of Orb's next copy, ready to go (EP, 2026-12-22). From the repository root:
#   bash docs/qa/pending/copy-smoke/run.sh <commit> <work folder outside the repo> [built zip] [cases]
#     built zip: the copy's Windows zip; "-" or nothing = rehearse every case on a scratch tree of the commit (no build needed)
#     cases: default "crash2 crash crashn endcard two beam mound"; also "mapmed", "smash"
# beam    a stick beam held while an exchange ends under it: does it fire as a beam.
# mound   houses brought down by the probe (it writes the match): does each leave a heap.
# mapmed  the two-player opening with the Planet map row on Medium: is the map ever off the screen.
# Then: node docs/qa/pending/copy-smoke/page.mjs <work>/copysmoke-<commit>   (more than one folder is read together)
# crash2  two players join a Pile-On (Normal), past 4:00: how Orb plays it. Building hits by kind, and how many were a PLAYER's body.
# crash   Pile-On alone, Medium, Enemy attacks Slower, past 4:00 of the match's clock: building hits by kind (none is a FAIL),
#         building smashes planned and arrived, player one's health lost.
# crashn  the same with Normal, the comparison for health lost.
# endcard GB-033: a Pile-On end card, script errors counted. Always on the tree: the released program swallows them.
# two     two players join a Pile-On (the earlier smoke's case).
# A named seed (QSEED) gives the run its own pilot dice and its own planet and landing place; QOLD=1 runs it as before 22 December.
# The verdict lines go to <work>/copysmoke-<commit>/verdict.txt. One Godot job at a time.
set -u
repo="$(cd "$(dirname "$0")/../../../.." && pwd)"
here="$repo/docs/qa/pending/copy-smoke"
sha="${1:?commit}"
work="${2:?work folder}"
zip="${3:--}"
cases="${4:-crash2 crash crashn endcard two beam mound}"
cd "$repo" || exit 2
sha="$(git rev-parse --short=9 "$sha")" || exit 2
mkdir -p "$work/copysmoke-$sha" || exit 2
S="$(cd "$work/copysmoke-$sha" && pwd)"
case "$S/" in "$repo"/*) echo "the work folder must be outside the repo"; exit 2;; esac
mkdir -p "$S/logs" "$S/probe" "$S/data"
W() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
V="$S/verdict.txt"
say() { echo "$*" | tee -a "$V"; }
say "# copy smoke, commit $sha, $(date '+%Y-%m-%d %H:%M'), $([ "$zip" = - ] && echo "REHEARSAL on a tree, not the built copy" || echo "built copy $(basename "$zip")")"

# the tree: always made (endcard needs it; a rehearsal runs everything on it)
tree="$S/tree"
if [ ! -f "$tree/.ready" ]; then
  mkdir -p "$tree"
  git archive "$sha" project.godot export_presets.cfg data render sim ui net audio localization tools art qa | tar -x -C "$tree" || { say "FAIL tree"; exit 1; }
  node tools/orb-state.mjs "$tree" > "$S/logs/orb-state.log" 2>&1 || { say "FAIL orb-state (logs/orb-state.log)"; exit 1; }
  bash tools/godot-run.sh --class short --time-limit 900 --path "$tree" --import > "$S/logs/import.log" 2>&1 || { say "FAIL import (logs/import.log)"; exit 1; }
  touch "$tree/.ready"
fi
# the probe is copied, so an edit while a run is on does not change it, and it is parsed on this commit before anything is run
cp "$here/q_probe.gd" "$S/probe/q_probe.gd" || exit 1
printf '[autoload]\n\nQProbe="*%s"\n' "$(W "$S/probe/q_probe.gd")" > "$tree/override.cfg"
ORB_RUN_DATA="$S/data/check" bash tools/godot-run.sh --class "${QCLASS:-short}" --time-limit 300 --path "$tree" --headless --check-only --script "$(W "$S/probe/q_probe.gd")" > "$S/logs/check-probe.log" 2>&1 || { say "FAIL the probe does not load on this commit, nothing run (logs/check-probe.log)"; exit 1; }

game=""
if [ "$zip" != - ]; then
  if [ -f "$zip.sha256.txt" ]; then
    want="$(cut -c1-64 "$zip.sha256.txt")"; have="$(sha256sum "$zip" | cut -c1-64)"
    [ "$want" = "$have" ] && say "zip sha256 matches" || say "FAIL zip sha256 does not match"
  fi
  if [ ! -f "$S/pkg/.ready" ]; then
    mkdir -p "$S/pkg" && unzip -q "$zip" -d "$S/pkg" || { say "FAIL unzip"; exit 1; }
    touch "$S/pkg/.ready"
  fi
  game="$(find "$S/pkg" -name 'orb-combat-ex.exe' | head -1)"
  [ -n "$game" ] || { say "FAIL no program in the zip"; exit 1; }
  cp "$tree/override.cfg" "$(dirname "$game")/override.cfg"
fi
node "$here/keys.mjs" "$repo" "$(W "$S/probe/keys.json")" > "$S/logs/keys.log" 2>&1 || say "note: the switch list could not be made (logs/keys.log)"

one() {   # $1 = case
  local c="$1" log="$S/logs/$1.log"
  export ORB_RUN_DATA="$S/data/$c"
  if [ -n "$game" ] && [ "$c" != endcard ]; then
    bash tools/godot-run.sh --class "${QCLASS:-short}" --time-limit "${QLIMIT:-900}" --program "$game" --max-fps 60 -- --q-case="$c" --q-token="copysmoke" --q-keys="$(W "$S/probe/keys.json")" > "$log" 2>&1
  else
    bash tools/godot-run.sh --class "${QCLASS:-short}" --time-limit "${QLIMIT:-900}" --path "$tree" ${QFIXED:+--fixed-fps 60} --max-fps 60 -- ${QSEED:+--q-seed=$QSEED} ${QOLD:+--q-old=1} ${QELIG:+--q-elig=$QELIG} ${QCAP:+--q-cap=$QCAP} --q-case="$c" --q-token="copysmoke" --q-keys="$(W "$S/probe/keys.json")" > "$log" 2>&1
  fi
  local code=$? errs
  if grep -qE "Failed to load script|Failed to instantiate an autoload" "$log"; then say "FAIL $c: the probe did not load; stopping (logs/$c.log)"; exit 1; fi
  errs=$(grep -cE "SCRIPT ERROR|Parse Error" "$log")
  say "== $c exit=$code script_errors=$errs $(date +%H:%M)"
  grep -E "^Q (page|beam|send|release|hit|saved|join |SMOKE|FAIL|switch|setup pace|crash [a-z]+ sim_pace|refused|result|partner)" "$log" | tee -a "$V"
}

for c in $cases; do
  if [ -f "$S/STOP" ]; then say "stopped before $c (STOP file)"; break; fi
  one "$c"
done

# the verdicts
L="$S/logs"
# One body can be counted tick after tick against one face, so the events are also grouped: the same body on the same building within half a second is one meeting.
meetings() {   # $1 = log: prints "<meetings> <most events in one meeting>"
  grep '^Q hit ' "$1" | awk '{for(i=1;i<=NF;i++){split($i,kv,"=");v[kv[1]]=kv[2]} k=v["body"] ":" v["building"]; if(!(k in last) || v["tick"]-last[k]>30){n++; run[k]=0} run[k]++; if(run[k]>m) m=run[k]; last[k]=v["tick"]} END{print n+0, m+0}'
}
for c in crash2 smash crash crashn; do
  [ -f "$L/$c.log" ] || continue
  set -- $(meetings "$L/$c.log")
  say "meetings $c: $1 (the most events in one meeting: $2)$([ "$2" -ge 10 ] && echo '  <- a body stuck on a face: look at it')"
done
two="$(grep -E '^Q SMOKE two ' "$L/crash2.log" 2>/dev/null | tail -1)"
if [ ! -f "$L/crash2.log" ]; then say "(crash2 was not run)"
elif [ -z "$two" ]; then say "VERDICT two players: INVALID (no result line)"
else
  secs=$(echo "$two" | sed -E 's/.* match_s=([0-9]+).*/\1/'); hits=$(echo "$two" | sed -E 's/.* building_hits=([0-9]+).*/\1/'); ph=$(echo "$two" | sed -E 's/.* player_hits=([0-9]+).*/\1/')
  if [ "$secs" -lt 240 ]; then say "VERDICT two players: INVALID (the run ended at ${secs}s of match, short of 4:00)"
  elif [ "$hits" -eq 0 ]; then say "VERDICT two players: FAIL (no body hit a building in ${secs}s)"
  else say "VERDICT two players: PASS ($hits building hits in ${secs}s, $ph of them a player's body)"; fi
fi
line="$(grep -E '^Q SMOKE slower ' "$L/crash.log" 2>/dev/null | tail -1)"
if [ ! -f "$L/crash.log" ]; then say "(crash was not run)"
elif [ -z "$line" ]; then say "VERDICT crashes: INVALID (no result line)"; say "VERDICT health: INVALID"; say "VERDICT smash: INVALID"
else
  secs=$(echo "$line" | sed -E 's/.* match_s=([0-9]+).*/\1/'); hits=$(echo "$line" | sed -E 's/.* building_hits=([0-9]+).*/\1/')
  if [ "$secs" -lt 240 ]; then say "VERDICT crashes: INVALID (the run ended at ${secs}s of match, short of 4:00)"
  elif [ "$hits" -eq 0 ]; then say "VERDICT crashes: FAIL (no body hit a building in ${secs}s)"
  else say "VERDICT crashes: PASS ($hits building hits in ${secs}s; kinds on the SMOKE line)"; fi
  say "VERDICT health (Medium, Slower, alone): $(echo "$line" | sed -E 's/.* (health_lost=.*)/\1/') (a reading, no pass line; compare the normal line)"
  arr=$(echo "$line" | grep -oE '"arrived":[0-9]+' | cut -d: -f2); pl=$(echo "$line" | grep -oE '"planned":[0-9]+' | cut -d: -f2)
  if [ "${arr:-0}" -ge 1 ]; then say "VERDICT smash: PASS ($arr of $pl planned building smashes arrived at their building)"
  elif [ "${pl:-0}" -eq 0 ]; then say "VERDICT smash: NOT SEEN (none planned in this run: run crash again)"
  else say "VERDICT smash: FAIL ($pl planned, none arrived)"; fi
fi
# the house-sending player: how many of the planned smashes reached their building (a reading beside the pass line of one)
aim="$(grep -E '^Q SMOKE aim ' "$L/smash.log" 2>/dev/null | tail -1)"
if [ -f "$L/smash.log" ]; then
  if [ -z "$aim" ]; then say "VERDICT house-sending: INVALID (no result line)"
  else
    n() { echo "$aim" | grep -oE "\"$1\":[0-9]+" | tail -1 | cut -d: -f2; }
    rel=$(n released); ss=$(n smash_sends); pl=$(n planned); arr=$(n arrived)
    said="$(n holds) holds, ${rel:-0} released, ${ss:-0} of those sends planned a building smash; ${arr:-0} of ${pl:-0} planned smashes arrived"
    if [ "${rel:-0}" -lt 10 ]; then say "VERDICT house-sending: INVALID (under 10 releases: $said)"
    elif [ "${pl:-0}" -eq 0 ]; then say "VERDICT house-sending: NOT SEEN (none planned: $said)"
    elif [ "${arr:-0}" -eq 0 ]; then say "VERDICT house-sending: FAIL ($said)"
    else say "VERDICT house-sending: PASS ($said)"; fi
  fi
fi
# one contact is one meeting (EP, 22 December; GB-034): no body meets the same face of a building on two ticks in a row
for c in crash2 smash crash crashn; do
  [ -f "$L/$c.log" ] || continue
  t=$(grep -E '^Q SMOKE ' "$L/$c.log" | tail -1 | grep -oE 'same_face_twice=[0-9]+' | cut -d= -f2)
  if [ -z "$t" ]; then say "VERDICT one contact one meeting ($c): INVALID (no result line)"
  elif [ "$t" -eq 0 ]; then say "VERDICT one contact one meeting ($c): PASS"
  else say "VERDICT one contact one meeting ($c): FAIL ($t times a body met the same face on the next tick)"; fi
done
if [ -f "$L/endcard.log" ]; then
  if grep -qE '^Q SMOKE endcard card=true' "$L/endcard.log" && ! grep -qE "SCRIPT ERROR|split_frame" "$L/endcard.log"; then say "VERDICT GB-033: PASS (end card up 600 frames, no script errors)"
  elif grep -qE '^Q SMOKE endcard card=true' "$L/endcard.log"; then say "VERDICT GB-033: FAIL ($(grep -cE 'SCRIPT ERROR' "$L/endcard.log") script errors with the end card up)"
  else say "VERDICT GB-033: INVALID (the end card never came up)"; fi
fi
say "# ended $(date +%H:%M)"
