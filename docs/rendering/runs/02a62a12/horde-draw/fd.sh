#!/bin/bash
# fd.sh <a> <b>: frames of two captures compared by file hash: how many differ, and the first that differs
P="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad/w9/cap"
n=0; d=0; first=""
for f in "$P/$1"/frame-*.png; do
  b="$P/$2/$(basename "$f")"; n=$((n+1))
  if ! cmp -s "$f" "$b"; then d=$((d+1)); [ -z "$first" ] && first=$(basename "$f"); fi
done
echo "$1 vs $2: $d of $n frames differ; the first: ${first:-none}"
