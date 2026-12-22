#!/bin/bash
# Smoke of Orb's next copy, ready to go (EP, 2026-12-22). From the repository root:
#   bash docs/qa/pending/copy-smoke/run.sh <commit> <work folder outside the repo> [built zip] [cases]
#     built zip: the copy's Windows zip; "-" or nothing = rehearse every case on a scratch tree of the commit (no build needed)
#     cases: default "crash crashn endcard two"
# crash   Pile-On alone, Medium, Enemy attacks Slower, past 4:00 of the match's clock: building hits by kind (none is a FAIL),
#         building smashes planned and arrived, player one's health lost.
# crashn  the same with Normal, the comparison for health lost.
# endcard GB-033: a Pile-On end card, script errors counted. Always on the tree: the released program swallows them.
# two     two players join a Pile-On (the earlier smoke's case).
# The verdict lines go to <work>/copysmoke-<commit>/verdict.txt. One Godot job at a time.
set -u
repo="$(cd "$(dirname "$0")/../../../.." && pwd)"
here="$repo/docs/qa/pending/copy-smoke"
sha="${1:?commit}"
work="${2:?work folder}"
zip="${3:--}"
cases="${4:-crash crashn endcard two}"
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
printf '[autoload]\n\nQProbe="*%s"\n' "$(W "$here/q_probe.gd")" > "$tree/override.cfg"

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
    bash tools/godot-run.sh --class short --time-limit 900 --program "$game" --max-fps 60 -- --q-case="$c" --q-token="copysmoke" --q-keys="$(W "$S/probe/keys.json")" > "$log" 2>&1
  else
    bash tools/godot-run.sh --class short --time-limit 900 --path "$tree" --max-fps 60 -- --q-case="$c" --q-token="copysmoke" --q-keys="$(W "$S/probe/keys.json")" > "$log" 2>&1
  fi
  local code=$? errs
  errs=$(grep -cE "SCRIPT ERROR|Parse Error" "$log")
  say "== $c exit=$code script_errors=$errs $(date +%H:%M)"
  grep -E "^Q (SMOKE|FAIL|switch|setup pace|crash [a-z]+ sim_pace|refused|result|partner)" "$log" | tee -a "$V"
}

for c in $cases; do
  if [ -f "$S/STOP" ]; then say "stopped before $c (STOP file)"; break; fi
  one "$c"
done

# the four verdicts
L="$S/logs"
line="$(grep -E '^Q SMOKE slower ' "$L/crash.log" 2>/dev/null | tail -1)"
if [ -z "$line" ]; then say "VERDICT crashes: INVALID (no result line)"; say "VERDICT health: INVALID"; say "VERDICT smash: INVALID"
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
if [ -f "$L/endcard.log" ]; then
  if grep -qE '^Q SMOKE endcard card=true' "$L/endcard.log" && ! grep -qE "SCRIPT ERROR|split_frame" "$L/endcard.log"; then say "VERDICT GB-033: PASS (end card up 600 frames, no script errors)"
  elif grep -qE '^Q SMOKE endcard card=true' "$L/endcard.log"; then say "VERDICT GB-033: FAIL ($(grep -cE 'SCRIPT ERROR' "$L/endcard.log") script errors with the end card up)"
  else say "VERDICT GB-033: INVALID (the end card never came up)"; fi
fi
say "# ended $(date +%H:%M)"
