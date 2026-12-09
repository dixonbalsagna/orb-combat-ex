#!/bin/bash
# calm-rebuild: the new row on the tree without the fix (it should fail), the fix, the row again, then the render gate set on the fixed tree
S="C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/ck"
R="$S/out/results.txt"
until grep -q "^QNOONDONE" "$R"; do sleep 15; done
echo "== q-calm $(date '+%a %H:%M') cr = ff2a41fab + contrast-knobs + the new row" >> "$R"
TL=900 bash "$S/run.sh" cr c-row-before flash_reg_check
python "$S/edit_calm.py" "$S/cr" fix >> "$R" 2>&1
TL=900 bash "$S/run.sh" cr c-row-after flash_reg_check
sed -e 's#bash "\$W/run.sh" main #bash "$W/run.sh" cr #; s#g(){ TL=900 bash "\$W/run.sh" main#g(){ TL=900 bash "$W/run.sh" cr#; s#knob tree = 260db9503 + contrast-knobs.patch, knobs off#calm-rebuild tree = ff2a41fab + contrast-knobs + calm-rebuild#; s#(cd "\$W/main" \&\& node#(cd "$W/cr" \&\& node#; s#"g-#"cg-#; s#out/g-validate#out/cg-validate#' "$S/q-gate.sh" > "$S/q-gate-cr.sh"
bash "$S/q-gate-cr.sh"
echo "QCALMDONE $(date '+%H:%M')" >> "$R"
