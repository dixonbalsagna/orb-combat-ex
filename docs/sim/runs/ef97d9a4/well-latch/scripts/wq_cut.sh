#!/bin/sh
# wq_cut.sh <scratchpad>: cut well-latch.patch from $NS/wq (its scratch git: commit "stack" = main ef97d9a4 + well x3 + snap) and prove it
# with throwaway indexes in that scratch git: it applies on main + beamseg-trial + the parked well (121d42c7) + grants + snap and gives
# wq's files byte for byte, and it applies on main + the
# well's three patches alone (no snap; the well is cut on beamseg-trial, so that goes first). Writes the patch to docs/sim/pending/well-latch/.
set -u
NS="${1:?scratchpad}"; R="${2:?repo}"
cd "$NS/wq" || exit 1
case "$(pwd -P)" in */scratchpad/wq) ;; *) echo refusing; exit 1 ;; esac
mkdir -p "$R/docs/sim/pending/well-latch"; P="$R/docs/sim/pending/well-latch/well-latch.patch"
git -c core.autocrlf=false diff --no-color stack -- sim/core/well.gd sim/core/tools/well_check.gd > "$NS/well-latch.patch"
echo "cut: $(grep -c '' "$NS/well-latch.patch") lines; files: $(grep '^+++ ' "$NS/well-latch.patch" | tr '\n' ' ')"
export GIT_INDEX_FILE="$NS/wq_idx_a"
rm -f "$NS/wq_idx_a"
git read-tree base && git -c core.autocrlf=false apply --cached "$R/docs/architecture/pending/beamseg-trial/beamseg-trial.patch" && for p in "$R/docs/sim/pending/well/well.patch" "$R/docs/sim/pending/well/grant-tools-well.patch" "$R/docs/sim/pending/well/grant-netcode-well.patch" "$R/docs/director/pending/snap/snap.patch"; do git -c core.autocrlf=false apply --cached "$p" || echo "FAILED $p"; done && git -c core.autocrlf=false apply --cached "$NS/well-latch.patch" && echo "applies on main + beamseg-trial + the well (121d42c7) + grants + snap"
for f in sim/core/well.gd sim/core/tools/well_check.gd; do
  a=$(git ls-files -s "$f" | cut -d' ' -f2); b=$(git hash-object "$f"); [ "$a" = "$b" ] && echo "  $f: byte for byte" || echo "  $f: DIFFERS"
done
export GIT_INDEX_FILE="$NS/wq_idx_b"
rm -f "$NS/wq_idx_b"
git read-tree base && git -c core.autocrlf=false apply --cached "$R/docs/architecture/pending/beamseg-trial/beamseg-trial.patch" && for p in well.patch grant-tools-well.patch grant-netcode-well.patch; do git -c core.autocrlf=false apply --cached "$R/docs/sim/pending/well/$p" || echo "FAILED $p"; done
git -c core.autocrlf=false apply --cached --check "$NS/well-latch.patch" && echo "applies on main + beamseg-trial + the well alone (no snap)"
unset GIT_INDEX_FILE
rm -f "$NS/wq_idx_a" "$NS/wq_idx_b"
cp "$NS/well-latch.patch" "$P" && echo "parked: $(sha1sum "$P" | cut -c1-40)"
