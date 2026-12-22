#!/bin/sh
# Starts a built game program on a runner and takes it to a match with ordinary key presses, as a person would (Tools, 2026-12-21). It says each step, then whether a match was reached and played on: the proof is the
# file the game's own "Report this" key (F9) saves, and after about 30 seconds of the match with a few moves and one attack, a second file with a later tick count and a picture that has changed. Hosted runners only: it types on the screen it is given. No picture is kept; the frames are deleted before it ends. Not a flash reading.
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
press() {   # press <name>: Return, Up, Escape, F9, j
  if [ "$os" = "Darwin" ]; then
    case "$1" in Return) c=36 ;; Up) c=126 ;; Escape) c=53 ;; F9) c=101 ;; j) c=38 ;; d) c=2 ;; w) c=13 ;; a) c=0 ;; *) finish 1 "no Mac key code for $1" ;; esac
    said=$(osascript -e "tell application \"System Events\"" -e "set frontmost of (first process whose unix id is $game) to true" -e "key code $c" -e "end tell" 2>&1) || finish 1 "NOT REACHED: macOS refused the scripted key $1: $said"
  else
    xdotool key --clearmodifiers "$1" || finish 1 "NOT REACHED: xdotool could not press $1"
  fi
  step "$1 pressed"
}
move() {   # move <key> <frames>: held that long. The Mac runner is given short presses in a row instead of a hold
  if [ "$os" = "Darwin" ]; then
    for r in 1 2 3; do press "$1"; wait_frames $(( $2 / 3 )); done
  else
    xdotool keydown --clearmodifiers "$1" || finish 1 "NOT REACHED: xdotool could not hold $1"
    wait_frames "$2"
    xdotool keyup --clearmodifiers "$1" || finish 1 "NOT REACHED: xdotool could not let go of $1"
    step "$1 held for $2 frames"
  fi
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
# Escape closes a card, but with no card up it opens the pause menu (runs 51037420297: every match stood paused at about 150 ticks). So it is pressed only while the picture stands still.
n=$(moving); step "with the first report: $n different pictures among the last 12"
esc=0
while [ "$n" -lt 2 ] && [ "$esc" -lt 3 ]; do
  esc=$(( esc + 1 ))
  press Escape; wait_frames 120
  n=$(moving); step "after Escape: $n different pictures among the last 12"
done
# The tick the file was saved at is the LARGEST in it: the first is the mark of the match's first report, the same in every later file (run 51067488536 read 150 twice).
tick_of() { grep -o '"ticks\{0,1\}": *[0-9]*' "$1" | grep -o '[0-9]*$' | sort -n | tail -n 1; }
report; first=$found; t1=$(tick_of "$first"); pic1=$(newest)
play_from=$(count)                          # not "from": wait_frames has its own
move d 90; move w 60; move a 90
press j                                    # one attack
left=$(( play_from + 1800 - $(count) )); [ "$left" -le 0 ] || wait_frames "$left"   # 60 frames are a second of the match
pic2=$(newest); n=$(moving)
report; t2=$(tick_of "$found")
[ "$found" != "$first" ] || finish 1 "NOT REACHED: the match did not play on: no second report was saved"
ran=$(( ${t2:-0} - ${t1:-0} ))
step "about 30 seconds on: ticks $t1 to $t2; $n different pictures among the last 12"
[ "$ran" -ge 900 ] || finish 1 "NOT REACHED: the match did not play on: $ran ticks in about 1800 frames"
[ "$pic1" != "$pic2" ] && [ "$n" -ge 2 ] || finish 1 "NOT REACHED: the match did not play on: the picture stood still"
finish 0 "MATCH REACHED AND PLAYED ON: $ran ticks between the two reports (at least 900 asked), the picture moved; frames drawn $(count), second $(( $(date +%s) - started ))"
