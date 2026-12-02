#!/bin/sh
# Orb Combat EX one-press bench (Performance and Platform, A2). Add it to Steam and start it from Game Mode (the one way in, so that the Steam button can always stop it). It:
#   1. starts the installed game with an empty data folder of its own, times the loading, waits for you to press Start, runs a seeded computer match and records the frames;
#   2. starts it once more to time a later start (only if the first run finished: choosing Quit never reopens the game);
#   3. leaves ONE file beside this script: orb-bench-result.txt.
# It never changes the installed game or your saved settings: the program is linked (or copied) into a work folder here, with a settings file that loads ocx_bench.gd, and the folder is removed after.
#   run-bench.sh [path to orb-combat-ex.x86_64]
# For tests only: ORB_BENCH_LAUNCH="<command to start a program with>", ORB_BENCH_SELFTEST=1 (headless, short; no menu).
set -u
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd) || exit 1
out="$here/orb-bench-result.txt"

game=""
for c in "${1:-}" "$here/orb-combat-ex.x86_64" "$here/../orb-combat-ex.x86_64" "$here/../orb-combat-ex-linux-x86_64/orb-combat-ex.x86_64" "$here/orb-combat-ex-linux-x86_64/orb-combat-ex.x86_64"; do
	if [ -n "$c" ] && [ -f "$c" ]; then game="$c"; break; fi
done
if [ -z "$game" ]; then
	printf 'Orb Combat EX bench result (A2)\nSTOPPED: the game was not found. Put the orb-deck-bench folder inside the game folder (the one with orb-combat-ex.x86_64) and start the bench again.\n' > "$out"
	echo "the game was not found: put this folder inside the game folder"
	exit 1
fi
case "$here" in
	*'"'*) echo "the folder's name has a quote mark in it: please move the bench to a plainer folder"; exit 1 ;;
esac

work=$(mktemp -d "$here/work.XXXXXX") || { echo "cannot write beside the bench: move the folder somewhere you can write"; exit 1; }
cleanup() { rm -rf "${work:?}"; }
trap cleanup EXIT
trap 'exit 1' INT TERM HUP

prog="$work/orb-bench-game.x86_64"
# a hard link keeps the file where it is on the disk; a copy only where linking is not possible
ln "$game" "$prog" 2>/dev/null || cp "$game" "$prog" || { echo "could not copy the game"; exit 1; }
[ -x "$prog" ] || chmod +x "$prog" 2>/dev/null
cp "$here/ocx_bench.gd" "$work/ocx_bench.gd" || exit 1
script="$work/ocx_bench.gd"
# the game writes this only when the first run has finished whole
done_mark="$work/full.finished"
if command -v cygpath >/dev/null 2>&1; then script=$(cygpath -m "$script"); out_arg=$(cygpath -m "$out"); done_arg=$(cygpath -m "$done_mark"); else out_arg="$out"; done_arg="$done_mark"; fi
printf '[autoload]\n\nOcxBench="*%s"\n' "$script" > "$work/override.cfg"

# the bench's own data folder: your settings, saves and caches are not read or written
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
# the graphics driver keeps its own shader cache (Mesa: MESA_SHADER_CACHE_DIR if set, else under XDG_CACHE_HOME); Steam may set it for what it starts. Point it at the bench's cache too, so a first start
# is not read from a cache an earlier run filled, and the player's own cache is neither read nor filled (Legal RL-336)
unset MESA_GLSL_CACHE_DIR
export MESA_SHADER_CACHE_DIR="$XDG_CACHE_HOME"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

extra=""
[ "${ORB_BENCH_SELFTEST:-}" = "1" ] && extra="--ocx-selftest"
rm -f "$out"

run_once() {   # $1 = full or load
	# what the bench's OWN cache folder holds as this start begins (only inside the work folder; yes or no, no names): RL-336
	if [ -z "$(find "$XDG_CACHE_HOME" -type f 2>/dev/null | head -n 1)" ]; then empty=yes; else empty=no; fi
	now=$(date +%s%3N)
	# shellcheck disable=SC2086
	${ORB_BENCH_LAUNCH:-} "$prog" -- --ocx-bench "--ocx-pass=$1" "--ocx-out=$out_arg" "--ocx-done=$done_arg" "--ocx-launched=$now" "--ocx-cache-empty=$empty" $extra > "$work/$1.log" 2>&1
	code=$?
	echo "the $1 run ended with code $code"
	return $code
}

run_once full
# a second start only after a finished first run: if the person quit, or it stopped for any reason, nothing opens again
if [ ! -f "$done_mark" ]; then
	if [ ! -f "$out" ]; then
		printf 'Orb Combat EX bench result (A2)\nSTOPPED: the game closed before it could write anything.\n' > "$out"
	elif ! grep -q '^STOPPED' "$out"; then
		printf 'STOPPED: the game closed part-way (a crash, or it was closed by hand).\n' >> "$out"
	fi
	echo "the bench did not finish; the file says where it stopped: $out"
	exit 1
fi
run_once load || printf '\nthe second start ended with an error (code above); the first part stands\n' >> "$out"
if ! grep -q '^== second start' "$out"; then
	printf '\nSTOPPED: the second start was closed before it finished; the first part stands.\n' >> "$out"
	exit 1
fi
echo "done: send orb-bench-result.txt (in the bench folder)"
exit 0
