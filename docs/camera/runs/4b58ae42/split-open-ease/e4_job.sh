#!/bin/bash
# split-open-ease: gates on e1 (HEAD 4b58ae42 + park), then clip_digest e0 (main) v e1, both modes, + signaturedummy
SP="${SP:?}"
GR="${R:?}/tools/godot-run.sh"
cd "$SP"
export ORB_RUN_DATA="$SP/orbrun_e4g"; rm -rf "${SP:?}/orbrun_e1g"; mkdir -p "$ORB_RUN_DATA"
(cd e4 && timeout 1800 bash "$GR" --path . --import > "$SP/e4_imp.log" 2>&1)
(cd e0 && timeout 1800 bash "$GR" --path . --import > "$SP/e0_imp.log" 2>&1)
rm -f k_gates_e4.out; ./gates_iso.sh e4
CL="ai:1,ai:4,ai:5,ai:38,ai:106,collapse,mashcity,signaturecity,rushcity,signaturedummy:12345:RIVAL+REFERENCE"
(export ORB_RUN_DATA="$SP/orbrun_e0d"; rm -rf "${SP:?}/orbrun_e0d"; mkdir -p "$ORB_RUN_DATA"; ./run_gd_iso.sh e0 cde0.log res://render/camera/tests/clip_digest.gd --clips=$CL --out="$SP/cde0.txt") &
(export ORB_RUN_DATA="$SP/orbrun_e4d"; rm -rf "${SP:?}/orbrun_e4d"; mkdir -p "$ORB_RUN_DATA"; ./run_gd_iso.sh e4 cde4.log res://render/camera/tests/clip_digest.gd --clips=$CL --out="$SP/cde4.txt") &
wait
python -I "${R:?}/render/camera/tests/clip_digest_diff.py" cde0.txt cde4.txt > cd_e0_e4.out
grep -a "^STATS" cde0.log > stats_e0.txt; grep -a "^STATS" cde4.log > stats_e4.txt
echo e4-job-done
