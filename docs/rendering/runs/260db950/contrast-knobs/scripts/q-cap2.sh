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
echo "== q-cap2 $(date '+%a %H:%M') A alone on the two windows that read worse with a second knob, and a repeated control" >> "$R"
A="&calmstep=1"
win A-pi633 plumeice-reduced 502 193 "$A"
win A-r100 ai-RIVAL-REFERENCE-100-reduced 3230 183 "$A"
win ctl2-r100 ai-RIVAL-REFERENCE-100-reduced 3230 183 ""
echo "QCAP2BDONE $(date '+%H:%M')" >> "$R"
