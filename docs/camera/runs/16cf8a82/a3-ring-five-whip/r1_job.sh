#!/bin/bash
# ring-of-five whip fix (r1 = main + the zip hold framing its own pair): camera suite, sweeps, render gates, digest vs main; then (after v3j) the flash re-read
SP="${SP:?set SP to your scratch folder}"
R="${R:?set R to the repo}"
GR="$R/tools/godot-run.sh"
cd "$SP"; export ORB_RUN_DATA="$SP/orbrun_r1"
./q_gates.sh r1; OUT=k_gates_r1.out
for a in "split_sweep shipped --budget=off" "split_sweep sooner --split-line=sooner" "split_sweep later --split-line=later" "own_pane_check sooner --split-line=sooner" "own_pane_check later --split-line=later"; do
  set -- $a; c=$1; n=$2; shift 2
  ./run_gd.sh r1 kg_r1_${c}_$n.log res://render/camera/tests/$c.gd "$@"
  printf '%-22s %s\n' "$c $n" "$(grep -a '^FAIL\|passed\|failed\|FAILED\|SCRIPT ERROR\|split sweep' kg_r1_${c}_$n.log | sort -u | tail -5 | tr '\n' ' ' | cut -c1-600)" >> $OUT
done
for g in "pane pane_check" "seam seam_sweep --size=1280x720" "det determinism"; do
  set -- $g; n=$1; s=$2; shift 2
  ./run_gd.sh r1 kr_r1_$n.log res://render/tools/$s.gd "$@"
  printf '%-9s %s | %s\n' $n "$(grep -a -i 'passed\|failed\|FAIL' kr_r1_$n.log | tail -2 | tr '\n' ' ' | cut -c1-160)" "script errors $(grep -a -c 'SCRIPT ERROR' kr_r1_$n.log)" >> $OUT
done
cat $OUT
C="ai:1,ai:4,collapse,mashcity,signaturecity,ring:12345:PROTAGONIST+RIVAL+RIVAL,ring:12345:PROTAGONIST+RIVAL+RIVAL+RIVAL+RIVAL"
for t in q0 r1; do ./run_gd.sh $t dgr_$t.log res://render/camera/tests/clip_digest.gd --clips=$C "--out=$SP/dgr_$t.txt"; done
echo "== main vs r1"; python "$R/render/camera/tests/clip_digest_diff.py" dgr_q0.txt dgr_r1.txt
echo r1-gates-done
rm -rf "${SP:?}/kweb_r1"; mkdir -p kweb_r1
(cd r1 && timeout 3600 bash "$GR" --path . --export-release Web "$SP/kweb_r1/index.html" > "$SP/r1_exp.log" 2>&1)
echo "r1 export: $(ls kweb_r1 | wc -l) files"
until grep -q "v3j-done" v3j.out 2>/dev/null; do sleep 30; done
./gc_cap.sh ring5 kweb_r1 ring-PROTAGONIST-RIVAL-RIVAL-RIVAL-RIVAL-reduced,ring-PROTAGONIST-RIVAL-RIVAL-RIVAL-RIVAL-normal "flashcap=1"
for c in reduced normal; do grep -a "^ring-" gcc_ring5_ring-PROTAGONIST-RIVAL-RIVAL-RIVAL-RIVAL-$c.log | tail -1; done
echo r1-done
