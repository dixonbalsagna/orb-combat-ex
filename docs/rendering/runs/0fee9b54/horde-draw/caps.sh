#!/bin/bash
# after run2: the look gate's captures, one at a time (Tools' capture-web): switch off base vs park, switch on old park vs new park, both flash modes
H="C:/Users/<user>/AppData/Local/Temp/claude/bb5aa63790efa20b/60bff52c-aca9-42c4-84d7-962a03e56ad3/scratchpad/h2"
until grep -q DONE2 "$H/out/results.txt" 2>/dev/null; do sleep 10; done
L="$H/cap/list.txt"; mkdir -p "$H/cap"; : > "$L"
bash "$H/cw.sh" webb off-b-r 0 240 "" >> "$L"
bash "$H/cw.sh" webp off-p-r 0 240 "" >> "$L"
bash "$H/cw.sh" webb off-b-n 0 240 "" normal >> "$L"
bash "$H/cw.sh" webp off-p-n 0 240 "" normal >> "$L"
bash "$H/cw.sh" webo on-o-r 0 600 "&horde=1" >> "$L"
bash "$H/cw.sh" webp on-p-r 0 600 "&horde=1" >> "$L"
bash "$H/cw.sh" webo on-o-n 0 600 "&horde=1" normal >> "$L"
bash "$H/cw.sh" webp on-p-n 0 600 "&horde=1" normal >> "$L"
echo CAPS DONE >> "$L"
