#!/bin/sh
# Orb Combat EX one-press bench (Performance and Platform, A2). Double-click (or add to Steam) and it:
#   1. starts the installed game with an empty data folder of its own, times the loading, waits for you to press Start, runs a seeded computer match and records the frames;
#   2. starts it once more to time a later start;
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
trap 'exit 1' INT TERM

prog="$work/orb-bench-game.x86_64"
# a hard link keeps the file where it is on the disk; a copy only where linking is not possible
ln "$game" "$prog" 2>/dev/null || cp "$game" "$prog" || { echo "could not copy the game"; exit 1; }
[ -x "$prog" ] || chmod +x "$prog" 2>/dev/null
cp "$here/ocx_bench.gd" "$work/ocx_bench.gd" || exit 1
script="$work/ocx_bench.gd"
if command -v cygpath >/dev/null 2>&1; then script=$(cygpath -m "$script"); out_arg=$(cygpath -m "$out"); else out_arg="$out"; fi
printf '[autoload]\n\nOcxBench="*%s"\n' "$script" > "$work/override.cfg"

# the bench's own data folder: your settings, saves and caches are not read or written
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

extra=""
[ "${ORB_BENCH_SELFTEST:-}" = "1" ] && extra="--ocx-selftest"
rm -f "$out"

run_once() {   # $1 = full or load
	now=$(date +%s%3N)
	# shellcheck disable=SC2086
	${ORB_BENCH_LAUNCH:-} "$prog" -- --ocx-bench "--ocx-pass=$1" "--ocx-out=$out_arg" "--ocx-launched=$now" $extra > "$work/$1.log" 2>&1
	code=$?
	echo "the $1 run ended with code $code"
	return $code
}

if run_once full && [ -f "$out" ]; then
	run_once load || printf '\nthe second start ended with an error (code above); the first part stands\n' >> "$out"
fi
if [ ! -f "$out" ]; then
	printf 'Orb Combat EX bench result (A2)\nSTOPPED: the game closed before it could write anything.\n' > "$out"
	exit 1
fi
if grep -q '^STOPPED' "$out" || grep -q '(unfinished' "$out"; then
	grep -q '^STOPPED' "$out" || printf 'STOPPED: the game closed part-way (a crash, or it was closed by hand).\n' >> "$out"
	echo "the bench did not finish; the file says where it stopped: $out"
	exit 1
fi
echo "done: send orb-bench-result.txt (in the bench folder)"
exit 0
