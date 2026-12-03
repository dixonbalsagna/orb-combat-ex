#!/bin/sh
# fv_cut.sh <scratchpad>: cut spell-fade.patch (sim/core + data) and grant-tools-spell-fade.patch from the fv tree against HEAD, then prove them
# on a clean HEAD export (strict apply, in order, byte for byte) and on the window-4 target tree's files (apply --check).
set -u
NS="${1:?scratchpad}"; R="/c/Users/<user>/Documents/Claude Proj/Breakers-Like"; C="$NS/fvcut"
rm -rf "${NS:?}/fvcut"; mkdir -p "$C/a" "$C/b"
CORE="sim/core/flee.gd sim/core/wounds.gd sim/core/state.gd sim/core/sim.gd sim/core/tools/flee_check.gd data/fight/vitals.json"
TOOLS="tools/schemas/fight-vitals.schema.json tools/fixtures/virtual/data/fight/vitals.json tools/fixtures/cases.json"
git -C "$R" archive HEAD $CORE $TOOLS | tar -x -C "$C/a"
for f in $CORE $TOOLS; do mkdir -p "$C/b/$(dirname $f)"; cp "$NS/fv/$f" "$C/b/$f"; done
cd "$C" || exit 1
P1="$NS/spell-fade.patch"; P2="$NS/grant-tools-spell-fade.patch"
: > "$P1"; : > "$P2"
for f in $CORE; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$P1"; done
for f in $TOOLS; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$P2"; done
for p in "$P1" "$P2"; do
  sed -i 's#^diff --git a/a/#diff --git a/#; s# b/b/# b/#; s#^--- a/a/#--- a/#; s#^+++ b/b/#+++ b/#' "$p"
done
rm -rf "${NS:?}/fvchk"; mkdir -p "$NS/fvchk"
git -C "$R" archive HEAD sim/core data/fight tools/schemas tools/fixtures | tar -x -C "$NS/fvchk"
cd "$NS/fvchk" || exit 1
for p in "$P1" "$P2"; do git -c core.autocrlf=false -c core.eol=lf apply "$p" && echo "$(basename "$p") applies" || echo "$(basename "$p") FAILS"; done
bad=0; for f in $CORE $TOOLS; do cmp -s "$f" "$NS/fv/$f" || { echo "DIFFERS $f"; bad=1; }; done; [ $bad = 0 ] && echo "byte for byte"
cd "$NS/w4" || exit 1
git -c core.autocrlf=false -c core.eol=lf apply --check "$P1" && echo "spell-fade.patch applies on the window-4 target tree too" || echo "spell-fade.patch does NOT apply on the window-4 tree"
for p in "$P1" "$P2"; do echo "$(basename "$p"): sha1 $(sha1sum "$p" | cut -c1-40) sha256 $(sha256sum "$p" | cut -c1-64) lines $(wc -l < "$p")"; done
