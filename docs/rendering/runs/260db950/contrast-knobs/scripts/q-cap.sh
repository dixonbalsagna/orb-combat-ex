#!/bin/bash
# The contrast knobs' captures (Rendering, 2026-12-09): Tools' run-pixels on windows of the 42-clip read's stretches, on a web export of 86d0af0cb + the
# knob patch (ck/web/b86), so the fights are Tools' read's. Reduce flashing (the -reduced clips), four readings (960x540 and 1024x768, two scales each).
# One capture at a time, through Tools' guarded launcher (run-pixels -> capture-web), below-normal; never while another capture browser is running
# (Camera's); none begun that can't end by 15:30. A window starts 130 ticks before its stretch (the analyser's warm-up: 60 frames, 120 for the 2 s memory).
S="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/ck"
R="$S/out/results.txt"
BASE="/play/index.html?flashcap=1&planet=7&meteor=loud&tiles=1"
cd "C:/Users/<user>/Documents/Claude Proj/Breakers-Like" || exit 2
STOP=$(date -d "today 15:30" +%s)
win() {   # win <tag> <clip id> <skip> <ticks> <extra page words, & first, or ''>
  local tag="$1" clip="$2" skip="$3" ticks="$4" words="$5"
  if [ -s "$S/clips/$tag/summary.json" ]; then echo "$tag: already read" >> "$R"; return; fi
  while true; do
    now=$(date +%s)
    if [ $(( now + 900 )) -gt "$STOP" ]; then echo "STOPPED before $tag at $(date '+%H:%M'): it might not end by 15:30" >> "$R"; exit 0; fi
    n=$(node tools/machine/captures.mjs 2>/dev/null | grep -oE "^[0-9]+ capture browser" | grep -oE "^[0-9]+")
    [ "${n:-1}" = 0 ] && break
    sleep 30
  done
  s=$(date +%s)
  node tools/flash/run-pixels.mjs --dir "$S/web/b86/site" --path "$BASE$words" --out "$S/clips/$tag" --clip "$clip" --skip "$skip" --ticks "$ticks" --jobs 1 --clip-timeout 1200 --keep > "$S/out/cap-$tag.log" 2>&1
  e=$?
  # the starvation marker (RL-131): the slowest capture's frames a second, and the machine's load before and after; under 1 frame a second is VOID
  st=$(python -c "
import json, sys, re
t = open(sys.argv[1], encoding='utf-8').read()
f = [float(x) for x in re.findall(r'\"framesPerSecond\": ([0-9.]+)', t)]
lb = re.findall(r'\"loadBefore\": ([0-9.]+)', t); la = re.findall(r'\"loadAfter\": ([0-9.]+)', t)
m = min(f) if f else -1
print('fps %.2f, load %s/%s%s' % (m, lb[0] if lb else '?', la[0] if la else '?', ' VOID: starved' if 0 <= m < 1 else (' (no fps)' if m < 0 else '')))
" "$S/clips/$tag/summary.json" 2>/dev/null)
  echo "$tag ($clip skip $skip ticks $ticks${words:+ words $words}) exit $e ($(( $(date +%s) - s )) s) [${st:-no summary}]: $(grep -E "^$clip: " "$S/out/cap-$tag.log" | tail -1 | cut -c1-260)" >> "$R"
}
echo "== q-cap $(date '+%a %H:%M')" >> "$R"
A="&calmstep=1"; B="&calmsnow=1"; C="&calmcrater=1"
# 1. the controls and A's 12, back to back per window
for w in "clash-627 clash-reduced 496 195" "clash-792 clash-reduced 661 195" "r15 ai-RIVAL-REFERENCE-15-reduced 2433 268" "p98 ai-PROTAGONIST-REFERENCE-98-reduced 1306 216" \
         "p8 ai-PROTAGONIST-REFERENCE-8-reduced 366 196" "p100 ai-PROTAGONIST-REFERENCE-100-reduced 1500 215" "r29 ai-RIVAL-REFERENCE-29-reduced 1509 160" \
         "a104-723 ai-104-reduced 592 237" "a104-3180 ai-104-reduced 3049 386" "bdp blastdummy-PROTAGONIST-REFERENCE-reduced 1076 183" \
         "ring4 ring-PROTAGONIST-RIVAL-RIVAL-RIVAL-RIVAL-reduced 2597 206" "p4 ai-PROTAGONIST-REFERENCE-4-reduced 611 200"; do
  set -- $w
  win "ctl-$1" "$2" "$3" "$4" ""
  win "A-$1" "$2" "$3" "$4" "$A"
done
echo "QCAP1DONE $(date '+%H:%M')" >> "$R"
# 2. B's three and C's two: control, then A with the knob
win ctl-bdr blastdummy-RIVAL-REFERENCE-reduced 0 202 ""
win AB-bdr blastdummy-RIVAL-REFERENCE-reduced 0 202 "$A$B"
win ctl-pi201 plumeice-reduced 70 198 ""
win AB-pi201 plumeice-reduced 70 198 "$A$B"
win ctl-pi633 plumeice-reduced 502 193 ""
win AB-pi633 plumeice-reduced 502 193 "$A$B"
win AC-pi633 plumeice-reduced 502 193 "$A$C"
win ctl-r100 ai-RIVAL-REFERENCE-100-reduced 3230 183 ""
win AC-r100 ai-RIVAL-REFERENCE-100-reduced 3230 183 "$A$C"
echo "QCAP2DONE $(date '+%H:%M')" >> "$R"
# 3. normal mode, every knob on, must be the same frames as without
win ctln-clash-627 clash-normal 496 195 ""
win ABCn-clash-627 clash-normal 496 195 "$A$B$C"
echo "QCAP3DONE $(date '+%H:%M')" >> "$R"
# 4. all three on the rest, as time allows
for w in "pi201 plumeice-reduced 70 198" "bdr blastdummy-RIVAL-REFERENCE-reduced 0 202" "r100 ai-RIVAL-REFERENCE-100-reduced 3230 183" "clash-627 clash-reduced 496 195" \
         "p98 ai-PROTAGONIST-REFERENCE-98-reduced 1306 216" "r15 ai-RIVAL-REFERENCE-15-reduced 2433 268"; do
  set -- $w
  win "ABC-$1" "$2" "$3" "$4" "$A$B$C"
done
echo "QCAPDONE $(date '+%H:%M')" >> "$R"
