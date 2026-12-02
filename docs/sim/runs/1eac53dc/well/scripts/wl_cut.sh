#!/bin/sh
# wl_cut.sh <scratchpad>: cut well.patch (sim/core + data), grant-tools-well.patch and grant-netcode-well.patch from the well tree against HEAD,
# then prove them on a clean HEAD export: each applies strictly, in order, and gives the tree's files byte for byte.
set -u
NS="${1:?scratchpad}"; R="/c/Users/<user>/Documents/Claude Proj/Breakers-Like"; C="$NS/wlcut"
rm -rf "${NS:?}/wlcut"; mkdir -p "$C/a" "$C/b"
CORE="sim/core/state.gd sim/core/sim.gd sim/core/fighter.gd sim/core/hash.gd sim/core/replay.gd sim/core/dir.gd sim/core/power.gd"
NEW="sim/core/well.gd sim/core/well.gd.uid sim/core/tools/well_check.gd sim/core/tools/well_check.gd.uid data/fight/well.json"
TOOLS="tools/schemas/map.json tools/trial-switches.json tools/fixtures/cases.json"
TNEW="tools/schemas/fight-well.schema.json tools/fixtures/virtual/data/fight/well.json"
NET="net/tools/trial.gd net/desync.gd net/tools/desync_check.gd"
git -C "$R" archive HEAD $CORE $TOOLS $NET | tar -x -C "$C/a"
# the tree is an export of 1eac53dc: a touched file HEAD has changed since would be reverted by the cut (trial-switches.json is re-based by hand)
for f in $CORE $TOOLS $NET; do [ "$f" = tools/trial-switches.json ] && continue; git -C "$R" diff --quiet 1eac53dc HEAD -- "$f" || echo "HEAD CHANGED $f since 1eac53dc: re-base it"; done
for f in $CORE $NEW $TOOLS $TNEW $NET; do mkdir -p "$C/b/$(dirname $f)"; cp "$NS/wl/$f" "$C/b/$f"; done
cd "$C" || exit 1
P1="$NS/well.patch"; P2="$NS/grant-tools-well.patch"; P3="$NS/grant-netcode-well.patch"
: > "$P1"; : > "$P2"; : > "$P3"
for f in $CORE; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$P1"; done
for f in $NEW; do git -c core.autocrlf=false diff --no-index /dev/null "b/$f" >> "$P1"; done
for f in $TOOLS; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$P2"; done
for f in $TNEW; do git -c core.autocrlf=false diff --no-index /dev/null "b/$f" >> "$P2"; done
for f in $NET; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$P3"; done
for p in "$P1" "$P2" "$P3"; do
  sed -i 's#^diff --git a/a/#diff --git a/#; s# b/b/# b/#; s#^--- a/a/#--- a/#; s#^+++ b/b/#+++ b/#; s#^diff --git a/b/#diff --git a/#' "$p"
done
rm -rf "${NS:?}/wlchk"; mkdir -p "$NS/wlchk"
git -C "$R" archive HEAD sim/core data/fight tools/schemas tools/trial-switches.json tools/fixtures net | tar -x -C "$NS/wlchk"
cd "$NS/wlchk" || exit 1
for p in "$P1" "$P2" "$P3"; do git -c core.autocrlf=false -c core.eol=lf apply "$p" && echo "$(basename "$p") applies" || echo "$(basename "$p") FAILS"; done
bad=0; for f in $CORE $NEW $TOOLS $TNEW $NET; do cmp -s "$f" "$NS/wl/$f" || { echo "DIFFERS $f"; bad=1; }; done; [ $bad = 0 ] && echo "byte for byte"
for p in "$P1" "$P2" "$P3"; do echo "$(basename "$p"): sha1 $(sha1sum "$p" | cut -c1-40) sha256 $(sha256sum "$p" | cut -c1-64) lines $(wc -l < "$p")"; done
