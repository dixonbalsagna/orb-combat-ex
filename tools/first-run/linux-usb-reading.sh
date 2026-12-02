#!/bin/sh
# Orb Combat EX: the Linux reading from a USB stick (gate G21's Linux half, and G23; Legal RL-298, RL-300, RL-302, RL-303, RL-308, RL-321, RL-324, RL-326). docs/tools/linux-usb-kit.md.
# Made into RUN-READING.sh by tools/first-run/linux-usb-kit.mjs; the lines marked @...@ are filled in then. Run it on a Linux LIVE system ("Try Ubuntu"), never an installed one by our asking.
#   1. the first start (FIRST-START.sh beside it): the file's checksum, the headless test, and the person goes to the warning and closes the game. No key is pressed by a script there;
#   2. the game, its program file unchanged and started with no skip word, plays on a HIDDEN screen of 1280 by 800 this script makes (the smallest full screen a friend is likely to have), so nobody sees
#      it, and writes every frame onto this drive. The game opens on its list of modes; the script presses THERE AND ONLY THERE (RL-302): Enter (Against the computer), Up, Up, Enter ("I understand,
#      start", under the flashing warning), Escape (the How to Play card). The game's recorder writes frames at the size the game's settings name, not the screen's, so a two-line settings file
#      (override.cfg) is put beside THE SCRIPT'S OWN copy of the program, in memory, never in the package: it sets the picture to 1280 by 800 and nothing else.
#   Player one is then driven by a fixed pattern of ordinary key presses that attack and fire beams (RL-303 (1); the testers' build has no key that hands a fighter to the computer, RL-308).
# Two modes. "counted" (the default, RL-303): three matches or more, each to its end card, where "Save this match" writes the match file (tried after each turn of the pattern; the saved file's
# appearing is how the end card is known). "trial" (the method trial): one match of a set number of frames, no match file.
# The frames are read later on Orb's main PC. NOTHING IS SENT ANYWHERE; frames never go into the repository. It installs three small programs (a hidden screen, a window keeper, a key presser) into the
# live system's memory, which is gone at power off. It deletes nothing.
set -u

ARCHIVE_NAME="@ARCHIVE@"
WANT_SUM="@SUM@"
WANT_HASH="@HASH@"
TICKS="@TICKS@"
MODE="${ORB_READING_MODE:-counted}"
FRAMES="${ORB_READING_FRAMES:-1500}"                  # trial: the frames of the match to record
if [ "$MODE" = "trial" ]; then MATCHES="${ORB_READING_MATCHES:-1}"; else MATCHES="${ORB_READING_MATCHES:-3}"; fi
MAX_FRAMES="${ORB_READING_MAX_FRAMES:-72000}"          # counted: a match that has not reached its end card in this many frames (20 minutes of play) is given up
END_FRAMES="${ORB_READING_END_FRAMES:-240}"            # counted: frames of the end card recorded after the save
CARD_MOST=$(( END_FRAMES + ${ORB_READING_CARD_SLACK:-1200} ))   # counted: the longest still run at the end that can be the card (the wait for the save, and the frames after it)
PACE="${ORB_READING_PACE:-1}"                          # 0: no waits between the pattern's keys (the self-test's stand-in)
GB_PER_MATCH="${ORB_READING_GB_PER_MATCH:-6}"          # counted: free space asked per match (about 84 KB a frame at 1152 by 648 on 2026-11-28, so about 115 KB at this size; 10 minutes is about 4 GB)
SIZE_W=1280
SIZE_H=800
# the game's own lines (the graphics it reports, which a reading's record must name) are written as they come, so they are still there when the game is stopped
if command -v stdbuf >/dev/null 2>&1; then lines="stdbuf -oL -eL"; else lines=""; fi
MIN_DISTINCT="${ORB_READING_MIN_DISTINCT:-300}"
POLL="${ORB_READING_POLL:-1}"
LIMIT="${ORB_READING_LIMIT:-900}"                      # polls a step may wait
SETTLE="${ORB_READING_SETTLE:-45}"                     # polls the first screen must stay unchanged before a key is pressed (the loading screen ignores keys)

say() { printf '%s\n' "$*"; }
# what kind of machine this is, for the record (the kind only: no name, no distribution). An online build machine does not count (RL-299); a live system is told by how it was started (casper or live on the
# kernel's line, or a root folder laid over a read-only one); anything else is said not to have been recognised as one
machine_setup() {
  if [ "${GITHUB_ACTIONS:-}" = "true" ]; then say "an online build machine (not a counted reading, RL-299)"; return; fi
  if grep -qE '(^| )boot=(casper|live)( |$)|/casper/' "${ORB_KIT_CMDLINE:-/proc/cmdline}" 2>/dev/null || awk '$2 == "/" && $3 == "overlay" { found = 1 } END { exit !found }' "${ORB_KIT_MOUNTS:-/proc/mounts}" 2>/dev/null; then
    say "a Linux live system"
  else
    say "a Linux computer not recognised as a live system"
  fi
}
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

case "$MODE" in counted | trial) ;; *) stop "ORB_READING_MODE is counted or trial, not $MODE." ;; esac
if [ "$MODE" = "counted" ] && [ "$MATCHES" -lt 3 ] && [ "${ORB_READING_ANY_COUNT:-}" != "1" ]; then stop "a counted reading is at least three matches (RL-303)."; fi

say ""
say "PART 2: recording, on a hidden screen. You will see nothing of the game. It can take many hours."
for need in Xvfb xdotool openbox; do
  if ! command -v "$need" >/dev/null 2>&1; then
    say "    Fetching the hidden screen's programs into the live system. This needs the internet."
    sudo apt-get update -qq || stop "no internet, or the list of programs could not be read."
    sudo apt-get install -y -qq xvfb xdotool openbox >/dev/null || stop "the hidden screen's programs could not be fetched."
    break
  fi
done

if [ "$MODE" = "trial" ]; then gb=$(( (FRAMES + 600) * MATCHES * 3 / 1000 + 2 )); else gb=$(( GB_PER_MATCH * MATCHES )); fi
free=$(df -Pk "$here" | awk 'NR==2 { print int($4 / 1048576) }')
[ "${free:-0}" -ge "$gb" ] || [ "${ORB_READING_ANY_SPACE:-}" = "1" ] || stop "this drive has ${free:-0} GB free; the recording needs about $gb GB."

work=$(mktemp -d) || stop "no room for the game in memory."
tar -xzf "$archive" -C "$work" || stop "the file would not unpack."
bin=$(find "$work" -type f -name 'orb-combat-ex.x86_64' | head -n 1)
[ -n "$bin" ] || stop "the game is not in the file."
[ -x "$bin" ] || chmod u+x "$bin" || stop "I could not make the game runnable."
# the recorder's size, beside this script's own copy only (see the top of this file). A package that already carries such a file is not what was built: stop
settings="$(dirname "$bin")/override.cfg"
[ ! -e "$settings" ] || stop "the game's package already holds a settings file (override.cfg): that is not what was built, so it is not read."
printf '[display]\n\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\n' "$SIZE_W" "$SIZE_H" >"$settings" || stop "I could not set the recording's size."
mkdir -p "$out" || stop "I cannot write on this drive."

# a screen number nothing is using, and never the one a person is looking at
screen=""
for n in 97 98 99 96 95; do
  if [ ! -e "/tmp/.X$n-lock" ] && [ "${DISPLAY:-}" != ":$n" ] && [ "${DISPLAY:-}" != ":$n.0" ]; then screen=$n; break; fi
done
[ -n "$screen" ] || stop "no free number for a hidden screen."

# the ONLY way a key is pressed (press key|keydown|keyup <key>): on the hidden screen this script made, while it is still this script's. Anything else stops the run (RL-302 condition 1)
press() {
  verb=$1; shift
  case "$verb" in key | keydown | keyup) ;; *) stop "press does keys only, not $verb." ;; esac
  { [ -n "$xvfb" ] && kill -0 "$xvfb" 2>/dev/null; } || stop "the hidden screen is gone, so nothing is pressed."
  [ "${DISPLAY:-}" != ":$screen" ] || stop "that screen is a person's, so nothing is pressed."
  DISPLAY=":$screen" WAYLAND_DISPLAY= xdotool "$verb" --clearmodifiers "$@" || stop "the key $* could not be pressed on the hidden screen."
}
saved_file() { find "$work/data-$m" -name 'solo-*-save.json' 2>/dev/null | head -n 1; }
# the pictures so far, in order. The newest may be half written, so it is left out wherever pictures are compared
all_frames() { find "$frames" -name 'frame*.png' | sort; }
count() { find "$frames" -name 'frame*.png' | wc -l | tr -d ' '; }
sums() { tr '\n' '\0' | xargs -0 -r sha256sum | cut -c1-64; }   # one line a picture, in order
recent() { all_frames | tail -n 13 | head -n 12 | sums | sort -u | wc -l | tr -d ' '; }
newest() { all_frames | tail -n 2 | head -n 1 | sums; }
alive() { kill -0 "$game" 2>/dev/null; }
# wait_for <what> <test>: until the test holds; the game must stay running
wait_for() {
  what=$1; shift; waited=0
  while ! "$@"; do
    alive || stop "the game closed while I waited for $what (see the game.log of this match)."
    [ "$waited" -lt "${WAIT_LIMIT:-$LIMIT}" ] || stop "I waited a long time and never saw $what."
    sleep "$POLL"; waited=$((waited + 1))
  done
}
is_moving() { [ "$(recent)" -ge 6 ]; }
# wait_frames <n>: until n more pictures have been written, so the pattern keeps the game's time however slowly it is drawn
wait_frames() {
  [ "$PACE" != "0" ] || return 0
  upto=$(( $(count) + $1 ))
  while [ "$(count)" -lt "$upto" ]; do
    alive || return 0
    sleep "$POLL"
  done
}
# one turn of player one's fixed pattern (the keyboard's own: J light, K heavy, L signature, hold E to charge, hold Q with a strike arrow and let go: a beam)
pattern() {
  press key j; wait_frames 20
  press key j; wait_frames 20
  press key k; wait_frames 35
  press key j; wait_frames 20
  press key l; wait_frames 65
  press keydown e; wait_frames 90
  press keyup e; wait_frames 10
  press keydown q; press keydown Right; wait_frames 76
  press keyup Right; press keyup q; wait_frames 20
}
# one line a step, with the frame and the seconds since the match's program started: what happened, and how fast frames are written
log_step() { say "    match $m step: $1 (frame $(count), second $(( $(date +%s) - started )))" | tee -a "$out/steps.txt"; }
# settle <polls>: until the finished picture has been the same for that many polls in a row, and at least 30 frames exist. Returns 1 if it never holds that long
settle() {
  same=0; last=""; waited=0
  while [ "$same" -lt "$1" ]; do
    alive || stop "the game closed while the screen was settling (see the game.log of this match)."
    [ "$waited" -lt "$LIMIT" ] || return 1
    sleep "$POLL"; waited=$(( waited + 1 ))
    now=""; [ "$(count)" -ge 30 ] && [ "$(recent)" = "1" ] && now=$(newest)
    if [ -n "$now" ] && [ "$now" = "$last" ]; then same=$(( same + 1 )); else same=0; fi
    last=$now
  done
}
# key <name> <times>: press one key and wait for the picture to change. Sent again only while the picture has not changed at all, so a key that arrived is never sent twice
key() {
  before=$(newest); sent=0
  while [ "$sent" -lt "$2" ]; do
    press key "$1"; sent=$(( sent + 1 )); waited=0
    while [ "$waited" -lt "${ORB_READING_KEY_WAIT:-60}" ]; do
      alive || stop "the game closed after the key $1 (see the game.log of this match)."
      sleep "$POLL"; waited=$(( waited + 1 ))
      if [ "$(newest)" != "$before" ]; then log_step "$1 changed the picture (sent $sent time(s))"; return 0; fi
    done
  done
  log_step "$1 did NOT change the picture after $sent time(s)"
  return 1
}

{
  say "archive sha256 $WANT_SUM"
  say "headless result $WANT_HASH at tick $TICKS (the build's, and this machine's)"
  say "setup: $(machine_setup); the matches drawn on a hidden screen of $SIZE_W by $SIZE_H"
  say "mode: $MODE"
  say "the program file was unchanged and started with no skip word; a settings file beside this script's own copy set the recording to $SIZE_W by $SIZE_H (RL-326). The file, whole (override.cfg):"
  sed -n '/./s/^/    | /p' "$settings"
  say "the script chose Against the computer and pressed I understand, start under the flashing warning, on the hidden screen only"
  say "player one was then driven by a fixed pattern of ordinary key presses (attacks and beams); player two by the game's computer"
} >"$out/record.txt" 2>/dev/null || true

m=1
while [ "$m" -le "$MATCHES" ]; do
  dir="$out/match-$m"; frames="$dir/frames"
  mkdir -p "$frames" || stop "I cannot write on this drive."
  say "    match $m of $MATCHES..."
  Xvfb ":$screen" -screen 0 "${SIZE_W}x${SIZE_H}x24" >"$dir/hidden-screen.log" 2>&1 &
  xvfb=$!
  sleep "${ORB_READING_SCREEN_WAIT:-3}"
  kill -0 "$xvfb" 2>/dev/null || stop "the hidden screen did not start (see its hidden-screen.log)."
  DISPLAY=":$screen" WAYLAND_DISPLAY= openbox >"$dir/keeper.log" 2>&1 &
  keeper=$!
  # the game's own folders are new for each match, so every run begins as a first run does: the list of modes, the warning, then the How to Play card
  DISPLAY=":$screen" WAYLAND_DISPLAY= XDG_DATA_HOME="$work/data-$m" XDG_CONFIG_HOME="$work/config-$m" $lines "$bin" --display-driver x11 --rendering-driver opengl3 --audio-driver Dummy --write-movie "$frames/frame.png" --fixed-fps 60 >"$dir/game.log" 2>&1 &
  game=$!
  started=$(date +%s)
  settle "$SETTLE" || stop "no screen ever held still: there was no first screen to answer."
  log_step "the first screen held still (the list of modes)"
  menu_at=$(( $(count) - 2 ))
  # the size is what the whole reading is of: refused now, not after hours
  recording=$(grep -m 1 'Movie Maker mode enabled' "$dir/game.log" || true)
  printf '%s' "$recording" | grep -q "recording movie in ${SIZE_W}[^0-9]*${SIZE_H} " || stop "match $m: the game is not recording at $SIZE_W by $SIZE_H (it said: ${recording:-nothing})."
  window=$(DISPLAY=":$screen" WAYLAND_DISPLAY= xdotool getactivewindow getwindowgeometry 2>/dev/null | sed -n 's/.*Geometry: *\([0-9]*x[0-9]*\).*/\1/p')
  [ -z "$window" ] || [ "$window" = "${SIZE_W}x${SIZE_H}" ] || stop "match $m: the game's window is $window, not ${SIZE_W}x${SIZE_H}: that is not the screen a friend of that size sees."
  key Return 4 || stop "the list of modes never answered a key: it is not the list, or the keys do not reach the game."
  settle 5 || true
  log_step "Against the computer chosen: the setup screen with the flashing warning"
  warning_at=$(( $(count) - 2 ))
  key Up 4 || stop "the setup screen did not answer."
  settle 3 || true
  key Up 3 || stop "the setup screen did not answer."
  settle 3 || true
  key Return 3 || stop "the button under the warning did not answer."
  settle 5 || true
  key Escape 3 || stop "the card after the warning did not close."
  wait_for "the match moving" is_moving
  log_step "the match is moving; the pattern begins"
  from=$(count)
  note=""
  if [ "$MODE" = "trial" ]; then
    while [ "$(count)" -lt $(( from + FRAMES + 1 )) ]; do
      alive || stop "the game closed during the recording (see its game.log)."
      pattern
      [ "$PACE" != "0" ] || sleep "$POLL"
    done
    log_step "the match frames are recorded"
  else
    found=""
    while [ -z "$found" ]; do
      alive || stop "the game closed before match $m reached its end card (see its game.log)."
      [ $(( $(count) - from )) -lt "$MAX_FRAMES" ] || stop "match $m did not reach its end card in $MAX_FRAMES frames: its recording is not a match to a result."
      pattern
      # "Save this match" on the end card: Left to the card's first button, one Right, Enter. During the match these are strike arrows and an Enter that does nothing
      for k in Left Left Left Left Left Right Return; do press key "$k"; wait_frames 2; done
      sleep "$POLL"
      found=$(saved_file)
    done
    ended=$(count)
    cp "$found" "$dir/match.json" || stop "match $m: the saved match file could not be copied onto the drive."
    seed=$(grep -o '"seed": *[0-9]*' "$dir/match.json" | head -n 1 | grep -o '[0-9]*$')
    while [ "$(count)" -lt $(( ended + END_FRAMES )) ]; do alive || break; sleep "$POLL"; done
    note="; to its end card (saved at frame $ended), seed ${seed:-not read}"
    case " ${seeds:-} " in *" ${seed:-none} "*) note="$note, THE SAME SEED AS AN EARLIER MATCH: run another" ;; esac
    seeds="${seeds:-} ${seed:-none}"
  fi
  shut
  n=$(count)
  after=$(( n - from - 1 ))
  # THE PICTURE MUST MOVE: a recording of a screen that waits is hundreds of the same picture, and a reading would find "no flashes" in it
  list=$(all_frames | tail -n "+$(( from + 1 ))" | head -n "$after" | sums)
  judged=$after
  if [ "$MODE" = "counted" ]; then
    # the saved match file shows the match reached its end card, and the card holds still: that last run of one picture is not the match, so movement is judged without it. A run too long to be the card stays in
    still=$(printf '%s\n' "$list" | awk '{ a[NR] = $0 } END { n = NR; while (n > 0 && a[n] == a[NR]) n--; print NR - n }')
    if [ "$still" -gt 1 ] && [ "$still" -le "$CARD_MOST" ]; then
      judged=$(( after - still ))
      list=$(printf '%s\n' "$list" | head -n "$judged")
      note="$note; movement judged on $judged frames (the still card at the end, $still frames, left out)"
    fi
  fi
  distinct=$(printf '%s\n' "$list" | grep . | sort -u | wc -l | tr -d ' ')
  # stills from launch to the match, kept apart from the frames so that they stay when those are cleared, and so that "no fight before the warning" can be looked at (Legal, RL-321): the first picture,
  # one a second, the list of modes, the warning, and the match's first picture
  mkdir -p "$dir/stills" || stop "I cannot write on this drive."
  all_frames | awk -v last="$from" -v menu="$menu_at" -v warn="$warning_at" '{ i = NR - 1 } i <= last && (i % 60 == 0 || i == menu || i == warn || i == last)' | while IFS= read -r f; do cp "$f" "$dir/stills/" || exit 1; done || stop "match $m: the stills from launch to the match could not be copied."
  kept=$(find "$dir/stills" -name 'frame*.png' | wc -l | tr -d ' ')
  printf '{ "scenario": "linux-program-match-%s", "reduced": true, "fps": 60, "menuFrame": %s, "warningFrame": %s, "matchFrom": %s }\n' "$m" "$menu_at" "$warning_at" "$from" >"$frames/clip.json"
  renderer=$(grep -m 1 -iE 'OpenGL API' "$dir/game.log" || true)
  say "match $m: ${SIZE_W}x${SIZE_H}, window ${window:-not read}; frames $n; the list of modes in frame $menu_at; the warning is in frame $warning_at; the match from frame $from, $after frames, $distinct different pictures$note; $kept stills from launch to the match in match-$m/stills; ${renderer:-renderer not reported}" >>"$out/record.txt"
  if [ $(( distinct * 2 )) -lt "$judged" ] || [ "$distinct" -lt "$MIN_DISTINCT" ]; then
    say "    match $m recorded a STILL PICTURE ($distinct different pictures in $judged): that is not a match."
    say "match $m: VOID, the picture did not move: this is no reading of anything" >>"$out/record.txt"
    cat "$out/record.txt"
    stop "the recording did not move, so it is no reading. Keep the folder: it says what happened."
  fi
  m=$(( m + 1 ))
done

say ""
say "What is written in reading/record.txt:"
cat "$out/record.txt"
if [ "$MODE" = "counted" ]; then
  say "seeds: the game's menu picks them, so a chosen seed (such as the worst of another reading) cannot be asked for" >>"$out/record.txt"
  say "not yet checked: which moments the matches show (read on the main PC from the match files)"
fi
say ""
say "Done. Shut the computer down, take this drive to the main PC, and say it is ready."
say "The frames stay on your own computers. This script sent nothing."
