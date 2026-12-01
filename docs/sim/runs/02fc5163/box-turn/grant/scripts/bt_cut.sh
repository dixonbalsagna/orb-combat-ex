#!/bin/sh
# bt_cut.sh <scratchpad>: cut box-turn.patch (sim/core) and grant-encounter-box-turn.patch (sim/director) from the box-turn tree against HEAD.
set -u
NS="${1:?scratchpad}"; R="/c/Users/<user>/Documents/Claude Proj/Breakers-Like"; C="$NS/btcut"
rm -rf "${NS:?}/btcut"; mkdir -p "$C/a" "$C/b"
CORE="sim/core/state.gd sim/core/sim.gd sim/core/swing.gd sim/core/fighter.gd sim/core/flight.gd sim/core/shots.gd"
NEW="sim/core/box.gd sim/core/box.gd.uid sim/core/tools/box_turn_check.gd sim/core/tools/box_turn_check.gd.uid"
DIR="sim/director/launch.gd sim/director/walk.gd sim/director/wallkick.gd sim/director/arc.gd sim/director/camintent.gd sim/director/chase.gd sim/director/phrase.gd sim/director/beamplay.gd"
git -C "$R" archive HEAD $CORE $DIR | tar -x -C "$C/a"
for f in $CORE $NEW $DIR; do mkdir -p "$C/b/$(dirname $f)"; cp "$NS/bt/$f" "$C/b/$f"; done
cd "$C" || exit 1
: > "$NS/box-turn.patch"; : > "$NS/grant-encounter-box-turn.patch"
for f in $CORE; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$NS/box-turn.patch"; done
for f in $NEW; do git -c core.autocrlf=false diff --no-index /dev/null "b/$f" >> "$NS/box-turn.patch"; done
for f in $DIR; do git -c core.autocrlf=false diff --no-index "a/$f" "b/$f" >> "$NS/grant-encounter-box-turn.patch"; done
for p in "$NS/box-turn.patch" "$NS/grant-encounter-box-turn.patch"; do
  sed -i 's#^diff --git a/a/#diff --git a/#; s# b/b/# b/#; s#^--- a/a/#--- a/#; s#^+++ b/b/#+++ b/#; s#^diff --git a/b/#diff --git a/#' "$p"
done
# prove: a clean HEAD export, box-turn then the grant, strictly, gives the tree's files
rm -rf "${NS:?}/btchk"; mkdir -p "$NS/btchk"
git -C "$R" archive HEAD sim/core sim/director | tar -x -C "$NS/btchk"
cd "$NS/btchk" || exit 1
git -c core.autocrlf=false -c core.eol=lf apply "$NS/box-turn.patch" && echo "box-turn applies" || echo "box-turn FAILS"
git -c core.autocrlf=false -c core.eol=lf apply "$NS/grant-encounter-box-turn.patch" && echo "grant applies after it" || echo "grant FAILS"
bad=0; for f in $CORE $NEW $DIR; do cmp -s "$f" "$NS/bt/$f" || { echo "DIFFERS $f"; bad=1; }; done; [ $bad = 0 ] && echo "byte for byte"
for p in "$NS/box-turn.patch" "$NS/grant-encounter-box-turn.patch"; do echo "$(basename "$p"): sha1 $(sha1sum "$p" | cut -c1-40) sha256 $(sha256sum "$p" | cut -c1-64) lines $(wc -l < "$p")"; done
