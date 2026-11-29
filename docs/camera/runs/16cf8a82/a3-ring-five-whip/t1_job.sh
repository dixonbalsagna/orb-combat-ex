#!/bin/bash
# main c281da7f + a2-pump + ring-five whip: signaturedummy RIVAL v REFERENCE normal (the beam pull 3786-3830), then the camera suite on the stack
SP="${SP:?set SP to your scratch folder}"
cd "$SP"
rm -rf "${SP:?}/orbrun_t1"; mkdir -p orbrun_t1
export ORB_RUN_DATA="$SP/orbrun_t1"
GR="${R:?set R to the repo}/tools/godot-run.sh"
(cd t1 && timeout 1800 bash "$GR" --path . --import > "$SP/t1_imp.log" 2>&1)
rm -rf "${SP:?}/kweb_t1"; mkdir -p kweb_t1
(cd t1 && timeout 3600 bash "$GR" --path . --export-release Web "$SP/kweb_t1/index.html" > "$SP/t1_exp.log" 2>&1)
echo "export: $(ls kweb_t1 | wc -l) files, $(grep -c 'SCRIPT ERROR\|Parse Error' t1_exp.log) errors"
./gc_cap.sh sdt1 kweb_t1 signaturedummy-RIVAL-REFERENCE-normal "flashcap=1"
grep -a "^signaturedummy" gcc_sdt1_signaturedummy-RIVAL-REFERENCE-normal.log | tail -1
echo t1-caps-done
./q_gates.sh t1 > /dev/null 2>&1
grep -aE "check|sweep" k_gates_t1.out | grep -avE "passed" ; echo "gates: $(grep -ac passed k_gates_t1.out) passed lines"
echo t1-done
