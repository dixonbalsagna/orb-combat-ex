#!/bin/sh
# Orb Combat EX: the first start on Linux (gate G23; Legal RL-280, RL-321, RL-324). Made by tools/first-run/linux-first-start.mjs from the build's record; the lines marked @...@ are filled in then.
# It checks the game's file, runs the game's own test with no window, then opens the game for the person, who goes to the flashing warning and closes the game from its own menus. It presses no key and
# records no picture. No match is started. NOTHING IS SENT ANYWHERE. It deletes nothing. It records no name, computer name, system name or folder path.
set -u

ARCHIVE_NAME="@ARCHIVE@"
WANT_SUM="@SUM@"
WANT_HASH="@HASH@"
TICKS="@TICKS@"
WAIT="${ORB_FIRST_START_WAIT:-300}"                    # seconds the game may stay open before this script closes it

say() { printf '%s\n' "$*"; }
stop() { say ""; say "STOPPED: $*"; say "Nothing more was run. Tell Orb what this says."; exit 1; }
# ask <question>: y, n, or not answered
ask() {
  printf '%s (y or n) ' "$1"
  read -r answer || answer=""
  case "$answer" in y | Y | yes | Yes) said="yes" ;; n | N | no | No) said="no" ;; *) said="not answered" ;; esac
}

here=$(cd "$(dirname "$0")" && pwd) || exit 1
archive="${1:-$here/$ARCHIVE_NAME}"

say "Orb Combat EX: first start on Linux"
say ""
if [ "${ORB_FIRST_START_ANY_SYSTEM:-}" != "1" ]; then
  case "$(uname -s)/$(uname -m)" in Linux/x86_64 | Linux/amd64) ;; *) stop "this is for a 64-bit Intel or AMD Linux computer." ;; esac
fi
[ -f "$archive" ] || stop "I cannot find $ARCHIVE_NAME. Put it in the same folder as this script, or give its path: sh FIRST-START.sh <path to the file>"

say "1 of 3. Checking the game's file..."
if command -v sha256sum >/dev/null 2>&1; then sum=$(sha256sum "$archive" | cut -d' ' -f1)
elif command -v shasum >/dev/null 2>&1; then sum=$(shasum -a 256 "$archive" | cut -d' ' -f1)
else stop "this computer has no tool to check the file (sha256sum)."; fi
[ "$sum" = "$WANT_SUM" ] || stop "this is not the file Orb made (its checksum is different). Do not run it. Its checksum: $sum"
say "    It is the right file."

work=$(mktemp -d "$here/first-start-XXXXXX") || stop "I could not make a folder here."
tar -xzf "$archive" -C "$work" || stop "the file would not unpack."
bin=$(find "$work" -type f -name 'orb-combat-ex.x86_64' | head -n 1)
[ -n "$bin" ] || stop "the game is not in the file."
[ -x "$bin" ] || chmod u+x "$bin" || stop "I could not make the game runnable."

say "2 of 3. Running the game's own test. No window opens. This takes a few minutes..."
got=$("$bin" --headless --fixed-fps 60 -- --seed=4 --frames="$TICKS" --bench 2>/dev/null | grep '^gameplay hash at tick' | head -n 1)
hash=${got##*: }
if [ -z "$got" ]; then match="no result"; say "    The test gave no result."
elif [ "$hash" = "$WANT_HASH" ]; then match="same"; say "    The test gave the expected result."
else match="DIFFERENT"; say "    The test gave a different result. That is worth knowing; carry on."; fi

# the size of the whole screen, numbers only; empty when this desktop has no tool that says it
screen_size() {
  s=""
  if command -v xrandr >/dev/null 2>&1; then s=$(xrandr --current 2>/dev/null | sed -n 's/.*current \([0-9][0-9]*\) x \([0-9][0-9]*\).*/\1x\2/p' | head -n 1); fi
  if [ -z "$s" ] && command -v xdpyinfo >/dev/null 2>&1; then s=$(xdpyinfo 2>/dev/null | sed -n 's/.*dimensions: *\([0-9][0-9]*x[0-9][0-9]*\) pixels.*/\1/p' | head -n 1); fi
  printf '%s' "$s"
}

size="not read"; first="not tried"; before="not tried"; notice="not tried"; closed="not tried"; ended="not tried"
if [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
  say "3 of 3. Skipped: there is no desktop to open a window on. Run this again from your desktop's terminal."
else
  size=$(screen_size)
  if [ -z "$size" ]; then
    printf 'How big is your screen? Type it like 1920x1080 (or press Enter if you do not know): '
    read -r typed || typed=""
    size=$(printf '%s' "$typed" | sed -n 's/^ *\([0-9]\{3,5\}\) *[xX] *\([0-9]\{3,5\}\) *$/\1x\2 as typed/p')
    [ -n "$size" ] || size="not read"
  fi
  say ""
  say "3 of 3. The game will now open. YOU close it, from its own menus. Read this first:"
  say "    1. The first screen should be a LIST OF MODES, with no fight and nothing flashing."
  say "    2. Choose  Against the computer.  A WARNING ABOUT FLASHING PICTURES should show. Read it."
  say "    3. Do NOT choose  I understand, start."
  say "    4. Choose  Back,  then  Quit,  then  Close the game."
  say "    If a fight starts, or anything flashes, close the window at once."
  printf 'Press Enter to open it... '
  read -r _ || true
  "$bin" >/dev/null 2>&1 &
  game=$!
  waited=0
  while kill -0 "$game" 2>/dev/null && [ "$waited" -lt "$WAIT" ]; do sleep 1; waited=$(( waited + 1 )); done
  if kill -0 "$game" 2>/dev/null; then
    kill "$game" 2>/dev/null
    sleep 2
    if kill -0 "$game" 2>/dev/null; then kill -9 "$game" 2>/dev/null; fi
    ended="closed by this script after $WAIT seconds"
    say "    The game was still open, so this script closed it."
  else
    ended="by itself"
  fi
  wait "$game" 2>/dev/null || true
  say ""
  printf 'What did you see first? 1 = a list of modes, 2 = a flashing warning with a button that starts, 3 = something else: '
  read -r answer || answer=""
  case "$answer" in 1) first="list of modes" ;; 2) first="warning with a start button" ;; 3) first="something else" ;; *) first="not answered" ;; esac
  ask 'Did a fight, or anything flashing, show before you had read the warning?'
  before=$said
  ask 'Did a warning about flashing pictures show after you chose Against the computer?'
  notice=$said
  ask 'Did you close the game with Back, Quit, Close the game, without choosing I understand, start?'
  closed=$said
fi

# the kind of machine, never its name or distribution: on an online build machine nobody is at the screen, and its line must not pass for a person's
machine="a Linux x86_64 desktop"
[ "${GITHUB_ACTIONS:-}" != "true" ] || machine="an online build machine, no person: not a G23 record"
line="G23 first start | archive sha256 $sum | bench $hash ($match) | screen $size | first screen: $first | fight or flashing before the warning: $before | warning after Against the computer: $notice | closed with Back, Quit, Close the game, no start: $closed | game ended: $ended | $machine"
printf '%s\n' "$line" > "$here/first-start-result.txt"
say ""
say "Done. Send Orb this one line (it is also in first-start-result.txt):"
say ""
say "$line"
say ""
say "This script sent nothing. The unpacked game is in the folder $(basename "$work"); you can delete that folder."
