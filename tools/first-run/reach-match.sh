#!/bin/sh
# Starts a built game program on a runner and takes it to a match with ordinary key presses, as a person would (Tools, 2026-12-21). It says each step, then whether a match was reached: the proof is the
# file the game's own "Report this" key (F9) saves. Hosted runners only: it types on the screen it is given. No picture is kept; the frames are deleted before it ends. Not a flash reading.
#   sh reach-match.sh <work folder> <program> [its arguments...]
# Linux: needs xdotool, and either a DISPLAY or Xvfb (with openbox) to make one. macOS: keys go through osascript, which the runner may refuse; the script then says so and fails.
set -u
work=${1:?usage: reach-match.sh <work folder> <program> [arguments]}; shift
[ "${GITHUB_ACTIONS:-}" = "true" ] || [ "${ORB_REACH_ON_RUNNER:-}" = "1" ] || { echo "reach-match: hosted runners only"; exit 2; }
os=$(uname -s)
LIMIT=${ORB_REACH_LIMIT:-900}   # seconds any one wait may take
mkdir -p "$work/frames" || exit 2
log="$work/game.log"
helpers=""
started=$(date +%s)
# Indents each line it is given. Not sed: the nixos/nix container has none, and the program's one line of error never came out (2026-12-22).
indent() { while IFS= read -r l || [ -n "$l" ]; do printf '%s%s\n' "$1" "$l"; done; }
count() { find "$work/frames" -name 'f*.png' | wc -l | tr -d ' '; }
sum() { if command -v sha1sum >/dev/null 2>&1; then sha1sum "$1"; else shasum "$1"; fi | cut -c1-40; }
# the newest complete picture (the very newest may be half written)
newest() { p=$(find "$work/frames" -name 'f*.png' | sort | tail -n 2 | head -n 1); [ -n "$p" ] && sum "$p"; }
step() { echo "    step: $1 (frame $(count), second $(( $(date +%s) - started )))"; }
finish() {   # finish <exit> <line>
  kill "$game" 2>/dev/null; wait "$game" 2>/dev/null; ended=$?; [ -z "$helpers" ] || kill $helpers 2>/dev/null
  echo "$2"
  if [ "$1" != "0" ]; then
    echo "    the program ended with status $ended after $(count) frames; its log has $(wc -l < "$log" | tr -d ' ') lines, the last of them:"; tail -n 20 "$log" 2>/dev/null | indent "    | "
    [ ! -s "$work/screen.log" ] || { echo "    the virtual screen's last lines:"; tail -n 5 "$work/screen.log" | indent "    | "; }
  fi
  rm -rf "${work:?}/frames"
  exit "$1"
}
alive() { kill -0 "$game" 2>/dev/null || finish 1 "NOT REACHED: the program closed ($1)"; }
wait_frames() { upto=$(( $(count) + $1 )); from=$(date +%s); while [ "$(count)" -lt "$upto" ]; do alive "while drawing"; [ $(( $(date +%s) - from )) -lt "$LIMIT" ] || finish 1 "NOT REACHED: the program stopped drawing"; sleep 1; done; }
# until the picture has not changed for $1 looks in a row, or the look limit: a screen that animates never holds, which is said and carried past
settle() {
  same=0; last=""; looks=0
  while [ "$same" -lt "$1" ] && [ "$looks" -lt 40 ]; do
    alive "while a screen settled"; sleep 1; looks=$(( looks + 1 ))
    now=$(newest)
    if [ -n "$now" ] && [ "$now" = "$last" ]; then same=$(( same + 1 )); else same=0; fi
    last=$now
  done
}
# how many different pictures among the last 12 complete ones
moving() { find "$work/frames" -name 'f*.png' | sort | tail -n 13 | head -n 12 | while IFS= read -r f; do sum "$f"; done | sort -u | wc -l | tr -d ' '; }
press() {   # press <name>: Return, Up, Escape, F9, j, k, l
  if [ "$os" = "Darwin" ]; then
    case "$1" in Return) c=36 ;; Up) c=126 ;; Escape) c=53 ;; F9) c=101 ;; j) c=38 ;; k) c=40 ;; l) c=37 ;; *) finish 1 "no Mac key code for $1" ;; esac
    said=$(osascript -e "tell application \"System Events\"" -e "set frontmost of (first process whose unix id is $game) to true" -e "key code $c" -e "end tell" 2>&1) || finish 1 "NOT REACHED: macOS refused the scripted key $1: $said"
  else
    xdotool key --clearmodifiers "$1" || finish 1 "NOT REACHED: xdotool could not press $1"
  fi
  step "$1 pressed"
}

if [ "$os" != "Darwin" ] && [ -z "${DISPLAY:-}" ]; then
  export DISPLAY=:98
  Xvfb :98 -screen 0 1280x720x24 > "$work/screen.log" 2>&1 &
  helpers="$!"
  sleep 3
  if command -v openbox >/dev/null 2>&1; then openbox > "$work/keeper.log" 2>&1 & helpers="$helpers $!"; sleep 2; fi
fi
XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" "$@" --write-movie "$work/frames/f.png" --fixed-fps 60 > "$log" 2>&1 &
game=$!
wait_frames 60
grep -i -m 2 'OpenGL API\|Metal\|Vulkan' "$log" | indent "    "
settle 4; step "the first screen"
# A press can be lost while a screen is still coming up (run 51028122449: these keys reached a match on Ubuntu in one run and not in the next), so Return is pressed until a report can be saved. Each Return
# moves on by one page: the first screen opens the setup page, which, in the friend build's testers' menu, has the focus on "I understand, start" and takes no Start in its first second (60 frames here).
# F9 saves nothing on a menu, so the saved file is the proof that a match is running.
report() {   # press F9 and look for what it saved; a Mac keeps the game's files under the person's Library, not under XDG
  press F9; wait_frames 90
  if [ "$os" = "Darwin" ]; then found=$(find "$HOME/Library/Application Support" -name 'solo-*.json' 2>/dev/null | sort | tail -n 1); else found=$(find "$work/data" -name 'solo-*.json' 2>/dev/null | sort | tail -n 1); fi
}
found=""; tries=0
while [ -z "$found" ] && [ "$tries" -lt 5 ]; do
  tries=$(( tries + 1 ))
  press Return; wait_frames 150
  report
done
[ -n "$found" ] || finish 1 "NOT REACHED: no saved match file after $tries presses of Return, each followed by F9 ($(moving) different pictures among the last 12)"
step "a report was saved after $tries presses of Return"
press Escape; wait_frames 120              # close the card, if one is up
n=$(moving); step "after the card: $n different pictures among the last 12"
for k in j k l j; do press "$k"; wait_frames 30; done
report                                     # again, after play: the newest file has the later tick count
ticks=$(grep -o '"ticks\{0,1\}": *[0-9]*' "$found" | head -n 1 | grep -o '[0-9]*$')
finish 0 "MATCH REACHED: the game saved $(basename "$found"), $(wc -c < "$found" | tr -d ' ') bytes${ticks:+, ticks $ticks}; frames drawn $(count), second $(( $(date +%s) - started ))"
