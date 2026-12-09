#!/bin/bash
# prrun.sh <variant: base|fix|ver> <tag> [-- feet_check args]: the probe tree w10/pr with var/tf-<variant>.gd as its tile_field.gd, one feet_check run (run.sh)
W="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10"
v="$1"; tag="$2"; shift 2
cp "$W/var/tf-$v.gd" "$W/pr/render/core/tile_field.gd" || exit 1
echo "$tag: pr with tf-$v.gd" >> "$W/out/results.txt"
bash "$W/run.sh" pr "$tag" feet_check "$@"
