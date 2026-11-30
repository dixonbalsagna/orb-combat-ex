#!/bin/bash
# GW1c merge job: the collapse clip at small (scratch size word), worst of 4 (960x540 and 1024x768, two scales each), one clip at a time through
# Tools' run-pixels (capture-web's guarded launcher, below-normal), frames kept. usage: gc_cap.sh <name> <site dir> <clip ids, comma list> [page words]
SP="${SP:?}"
R="${R:?}"
name=$1; dir="$SP/$2"; clips=$3; words=${4:-size=small}; extra="${@:5}"
export MERIDIAN_SESSION="${MERIDIAN_SESSION:-meridian-camera}"   # the capture carries its owner (rule of 2026-10-12)
cd "$R"
for c in ${clips//,/ }; do
  out="$SP/gcc_${name}_$c"; rm -rf "${out:?}"
  echo "START $name $c $(date +%H:%M:%S)"
  MSYS_NO_PATHCONV=1 node tools/flash/run-pixels.mjs --dir "$dir" --path "/index.html?flashcap=1&$words" --out "$out" --jobs 1 --keep --clip-timeout 2400 --clip "$c" $extra > "$SP/gcc_${name}_$c.log" 2>&1
  echo "END $name $c rc=$? $(date +%H:%M:%S)"
  grep -a -E "^collapse-(normal|reduced): " "$SP/gcc_${name}_$c.log" | cut -c1-220 | sed 's/^/  /'
  if grep -a -q -i -E 'starved|void|CAPTURE FAILED' "$SP/gcc_${name}_$c.log"; then echo "STOPPED ($name $c)"; break; fi
done
echo caps-done
