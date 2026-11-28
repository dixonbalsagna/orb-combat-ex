#!/bin/sh
# Orb Combat EX: the Linux reading from a USB stick (gate G21's Linux half, and G23; Legal RL-298, RL-300, RL-302, RL-303). docs/tools/linux-usb-kit.md.
# Made into RUN-READING.sh by tools/first-run/linux-usb-kit.mjs; the lines marked @...@ are filled in then. Run it on a Linux LIVE system ("Try Ubuntu"), never an installed one by our asking.
#   1. the first start (FIRST-START.sh beside it): the file's checksum, the headless test, the warning screen, closed by itself. No key is pressed there;
#   2. the game, unchanged and started with no skip word, plays on a HIDDEN screen this script makes, so nobody sees it, and writes every frame onto this drive. The game waits at its flashing warning
#      until someone presses the button, so the script presses it THERE AND ONLY THERE (RL-302): Up, Enter ("I understand, start"), Escape (the How to Play card), y (both fighters computer-driven).
# The frames are read later on Orb's main PC. NOTHING IS SENT ANYWHERE; frames never go into the repository. It installs three small programs (a hidden screen, a window keeper, a key presser) into the
# live system's memory, which is gone at power off. It deletes nothing.
set -u

ARCHIVE_NAME="@ARCHIVE@"
WANT_SUM="@SUM@"
WANT_HASH="@HASH@"
TICKS="@TICKS@"
FRAMES="${ORB_READING_FRAMES:-1500}"
MATCHES="${ORB_READING_MATCHES:-1}"
MIN_DISTINCT="${ORB_READING_MIN_DISTINCT:-300}"
POLL="${ORB_READING_POLL:-1}"
LIMIT="${ORB_READING_LIMIT:-3600}"

say() { printf '%s\n' "$*"; }
game=""
xvfb=""
keeper=""
shut() {
  for p in "$game" "$keeper" "$xvfb"; do
    if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then kill "$p" 2>/dev/null; wait "$p" 2>/dev/null || true; fi
  done
  game=""; keeper=""; xvfb=""
}
stop() { say ""; say "STOPPED: $*"; say "Nothing more was run."; shut; exit 1; }
trap 'shut' EXIT INT TERM

here=$(cd "$(dirname "$0")" && pwd) || exit 1
archive="$here/$ARCHIVE_NAME"
out="$here/reading"

say "Orb Combat EX: the Linux reading"
say ""
[ -f "$archive" ] || stop "I cannot find $ARCHIVE_NAME beside this script."
[ -f "$here/FIRST-START.sh" ] || stop "FIRST-START.sh is not beside this script."
[ ! -e "$out" ] || stop "there is already a folder called reading here. Give it another name first (nothing is overwritten)."

say "PART 1: the first start. Follow what it says."
say ""
sh "$here/FIRST-START.sh" "$archive" || stop "the first start did not finish."
case "$(cat "$here/first-start-result.txt" 2>/dev/null)" in
  *"(same)"*) ;;
  *) stop "the game's own test did not give the build's result, so a reading of it would not count." ;;
esac

say ""
say "PART 2: recording, on a hidden screen. You will see nothing of the game. It can take a long time."
for need in Xvfb xdotool openbox; do
  if ! command -v "$need" >/dev/null 2>&1; then
    say "    Fetching the hidden screen's programs into the live system. This needs the internet."
    sudo apt-get update -qq || stop "no internet, or the list of programs could not be read."
    sudo apt-get install -y -qq xvfb xdotool openbox >/dev/null || stop "the hidden screen's programs could not be fetched."
    break
  fi
done

gb=$(( (FRAMES + 600) * MATCHES * 2 / 1000 + 2 ))
free=$(df -Pk "$here" | awk 'NR==2 { print int($4 / 1048576) }')
[ "${free:-0}" -ge "$gb" ] || [ "${ORB_READING_ANY_SPACE:-}" = "1" ] || stop "this drive has ${free:-0} GB free; the recording needs about $gb GB."

work=$(mktemp -d) || stop "no room for the game in memory."
tar -xzf "$archive" -C "$work" || stop "the file would not unpack."
bin=$(find "$work" -type f -name 'orb-combat-ex.x86_64' | head -n 1)
[ -n "$bin" ] || stop "the game is not in the file."
[ -x "$bin" ] || chmod u+x "$bin" || stop "I could not make the game runnable."
mkdir -p "$out" || stop "I cannot write on this drive."

# a screen number nothing is using, and never the one a person is looking at
screen=""
for n in 97 98 99 96 95; do
  if [ ! -e "/tmp/.X$n-lock" ] && [ "${DISPLAY:-}" != ":$n" ] && [ "${DISPLAY:-}" != ":$n.0" ]; then screen=$n; break; fi
done
[ -n "$screen" ] || stop "no free number for a hidden screen."

# the ONLY way a key is pressed: on the hidden screen this script made, while it is still this script's. Anything else stops the run (RL-302 condition 1)
press() {
  { [ -n "$xvfb" ] && kill -0 "$xvfb" 2>/dev/null; } || stop "the hidden screen is gone, so nothing is pressed."
  [ "${DISPLAY:-}" != ":$screen" ] || stop "that screen is a person's, so nothing is pressed."
  DISPLAY=":$screen" WAYLAND_DISPLAY= xdotool key --clearmodifiers "$1" || stop "the key $1 could not be pressed on the hidden screen."
}
# the pictures so far, in order. The newest may be half written, so it is left out wherever pictures are compared
all_frames() { find "$frames" -name 'frame*.png' | sort; }
count() { find "$frames" -name 'frame*.png' | wc -l | tr -d ' '; }
sums() { while IFS= read -r f; do sha256sum "$f" | cut -c1-64; done; }
recent() { all_frames | tail -n 13 | head -n 12 | sums | sort -u | wc -l | tr -d ' '; }
newest() { all_frames | tail -n 2 | head -n 1 | sums; }
# wait_for <what> <test>: until the test holds; the game must stay running
wait_for() {
  what=$1; shift; waited=0
  while ! "$@"; do
    kill -0 "$game" 2>/dev/null || stop "the game closed while I waited for $what (see the game.log of this match)."
    [ "$waited" -lt "$LIMIT" ] || stop "I waited a long time and never saw $what."
    sleep "$POLL"; waited=$((waited + 1))
  done
}
is_still() { [ "$(count)" -ge 30 ] && [ "$(recent)" = "1" ]; }
is_other_still() { is_still && [ "$(newest)" != "$warning" ]; }
is_moving() { [ "$(recent)" -ge 6 ]; }
has_enough() { [ "$(count)" -ge $(( from + FRAMES + 1 )) ]; }

{
  say "archive sha256 $WANT_SUM"
  say "headless result $WANT_HASH at tick $TICKS (the build's, and this machine's)"
  say "setup: a Linux live system; the matches drawn on a hidden screen"
  say "the program was started unchanged, with no skip word; the flashing warning was in the first frames and its button was pressed by this script, on the hidden screen only"
} >"$out/record.txt" 2>/dev/null || true

m=1
while [ "$m" -le "$MATCHES" ]; do
  dir="$out/match-$m"; frames="$dir/frames"
  mkdir -p "$frames" || stop "I cannot write on this drive."
  say "    match $m of $MATCHES..."
  Xvfb ":$screen" -screen 0 1920x1200x24 >"$dir/hidden-screen.log" 2>&1 &
  xvfb=$!
  sleep "${ORB_READING_SCREEN_WAIT:-3}"
  kill -0 "$xvfb" 2>/dev/null || stop "the hidden screen did not start (see its hidden-screen.log)."
  DISPLAY=":$screen" WAYLAND_DISPLAY= openbox >"$dir/keeper.log" 2>&1 &
  keeper=$!
  # the game's own folders are new for each match, so every run begins as a first run does: the warning, then the How to Play card
  DISPLAY=":$screen" WAYLAND_DISPLAY= XDG_DATA_HOME="$work/data-$m" XDG_CONFIG_HOME="$work/config-$m" "$bin" --display-driver x11 --rendering-driver opengl3 --audio-driver Dummy --write-movie "$frames/frame.png" --fixed-fps 60 >"$dir/game.log" 2>&1 &
  game=$!
  wait_for "a still screen (the flashing warning)" is_still
  warning=$(newest)
  warning_at=$(( $(count) - 2 ))
  press Up
  press Return
  wait_for "the card after the warning" is_other_still
  press Escape
  wait_for "the match moving" is_moving
  press y
  from=$(count)
  wait_for "$FRAMES frames of the match" has_enough
  shut
  n=$(count)
  after=$(( n - from - 1 ))
  # THE PICTURE MUST MOVE: a recording of a screen that waits is hundreds of the same picture, and a reading would find "no flashes" in it
  distinct=$(all_frames | tail -n "+$(( from + 1 ))" | head -n "$after" | sums | sort -u | wc -l | tr -d ' ')
  printf '{ "scenario": "linux-program-match-%s", "reduced": true, "fps": 60, "warningFrame": %s, "matchFrom": %s }\n' "$m" "$warning_at" "$from" >"$frames/clip.json"
  renderer=$(grep -m 1 -iE 'OpenGL API' "$dir/game.log" || true)
  say "match $m: frames $n; the warning is in frame $warning_at; the match from frame $from, $after frames, $distinct different pictures; ${renderer:-renderer not reported}" >>"$out/record.txt"
  if [ $(( distinct * 2 )) -lt "$after" ] || [ "$distinct" -lt "$MIN_DISTINCT" ]; then
    say "    match $m recorded a STILL PICTURE ($distinct different pictures in $after): that is not a match."
    say "match $m: VOID, the picture did not move: this is no reading of anything" >>"$out/record.txt"
    cat "$out/record.txt"
    stop "the recording did not move, so it is no reading. Keep the folder: it says what happened."
  fi
  m=$(( m + 1 ))
done

say ""
say "What is written in reading/record.txt:"
cat "$out/record.txt"
say ""
say "Done. Shut the computer down, take this drive to the main PC, and say it is ready."
say "The frames stay on your own computers. This script sent nothing."
