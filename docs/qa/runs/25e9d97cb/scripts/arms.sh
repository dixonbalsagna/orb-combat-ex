#!/bin/bash
# Window 8 on Medium (switches off) with one dial put back, 48 matches each (seeds 1001-2012, both seatings), against the same seeds in out-new.
# From the repo root, after run.sh's setup: bash docs/qa/pending/w8-read/arms.sh <work folder>   (J=<jobs>, default 2)
# pace8 = Medium's computer-only pace back to 8 ticks; open = the clear opening's three planet.json keys removed. Edits the new-off scratch tree and restores it.
set -u
W=${1:?work folder}
export GODOT="${GODOT:-$LOCALAPPDATA/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe}"
T="$W/new-off"
die() { echo "STOP: $*" >&2; exit 1; }
cp "$T/data/director/ai.json" "$W/ai.json.keep" && cp "$T/data/biomes/planet.json" "$W/planet.json.keep" || die keep
restore() { cp "$W/ai.json.keep" "$T/data/director/ai.json"; cp "$W/planet.json.keep" "$T/data/biomes/planet.json"; }
trap restore EXIT
for a in pace8 open; do
  restore
  if [ "$a" = pace8 ]; then
    node -e "const fs=require('fs'),p=process.argv[1];let s=fs.readFileSync(p,'utf8');const re=/(\"noHuman\"\s*:\s*)12(,\s*\"_note\"\s*:\s*\"Window 8)/;if(!re.test(s))throw new Error('no anchor');fs.writeFileSync(p,s.replace(re,'\$18\$2'))" "$T/data/director/ai.json" || die pace8
  else
    node -e "const fs=require('fs'),p=process.argv[1];const s=fs.readFileSync(p,'utf8');const t=s.replace(/^\s*\"touch(Clear|Scan|Reach)\"\s*:[^\n]*\n/gm,'');if(s.split('\n').length-t.split('\n').length!==3)throw new Error('not three lines');JSON.parse(t);fs.writeFileSync(p,t)" "$T/data/biomes/planet.json" || die open
  fi
  mkdir -p "$W/out-$a" "$W/data-$a"
  for b in 1 2; do for arm in default swap; do
    n="b${b}_medium_off_${arm}"
    [ -f "$W/out-$a/$n.done" ] && continue
    ORB_RUN_DATA="$(cygpath -m "$W/data-$a")" nice -n 10 node qa/godot/run-chunks.js --root="$(cygpath -m "$T")" --script=res://qa/godot/wave_w8.gd \
      --total=12 --chunks="${J:-2}" --base="${b}001" --out="$(cygpath -m "$W/out-$a/$n")" -- --level=medium --arm="$arm" || die "$a $n"
    grep -l "SCRIPT ERROR" "$W/out-$a/$n"_*.out && die "$a $n: script error"
    : > "$W/out-$a/$n.done"; echo "$a $n done $(date +%H:%M)"
  done; done
done
echo ARMS DONE
