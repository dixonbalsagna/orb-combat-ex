#!/bin/bash
# main 23aa0098 (a3-struggle-view, knot-slide, Rendering beam-carry landed): ONE capture of signaturedummy-RIVAL-REFERENCE-normal
SP="${SP:?}"
cd "$SP"
rm -rf "${SP:?}/orbrun_s23"; mkdir -p orbrun_s23
export ORB_RUN_DATA="$SP/orbrun_s23"
GR="${R:?}/tools/godot-run.sh"
(cd s23 && timeout 1800 bash "$GR" --path . --import > "$SP/s23_imp.log" 2>&1)
rm -rf "${SP:?}/kweb_s23"; mkdir -p kweb_s23
(cd s23 && timeout 3600 bash "$GR" --path . --export-release Web "$SP/kweb_s23/index.html" > "$SP/s23_exp.log" 2>&1)
echo "export: $(ls kweb_s23 | wc -l) files, $(grep -c 'SCRIPT ERROR\|Parse Error' s23_exp.log) errors"
./gc_cap.sh sd23 kweb_s23 signaturedummy-RIVAL-REFERENCE-normal "flashcap=1"
grep -a "^signaturedummy" gcc_sd23_signaturedummy-RIVAL-REFERENCE-normal.log | tail -1
echo s23-done
