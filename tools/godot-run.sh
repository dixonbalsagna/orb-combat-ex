#!/bin/bash
# THE ONE WAY a session or a script starts the game (Tools, 2026-11-28; the EP's brief: no game run started by any session may touch Orb's real data folder).
#
#   bash tools/godot-run.sh --path . --script res://render/tools/sky_check.gd          any Godot arguments; --headless is added
#   G="$PWD/tools/godot-run.sh"; "$G" --path . --import                               where a script keeps the engine in a variable
#   bash tools/godot-run.sh --program <exported program> -- --seed=4 --bench           a built program, kept away the same way
#   eval "$(bash tools/godot-run.sh --print-env)"                                     for tools that start the engine themselves: moves user:// for everything this shell starts
#   bash tools/godot-run.sh --where                                                   the data folder this shell's runs use
#   bash tools/godot-run.sh --fresh <anything above>                                  a NEW EMPTY data folder for this run (or ORB_FRESH=1): for gates and shards, below
#   bash tools/godot-run.sh --drop [folder ...]                                       removes the template files from this session's run data folders (or the folders named), below
#
#   bash tools/godot-run.sh --time-limit 600 <a --script run>                          this run's time limit in seconds (0 or none: no limit); or ORB_RUN_TIMEOUT=600 for every run of the shell
#   bash tools/godot-run.sh --class gate <a run>                                       the run's class in the waiting line: gate (critical path, goes first), normal (the default), short (under 3 minutes); or ORB_RUN_CLASS
#   bash tools/godot-run.sh --memory 5 <a run>                                        the run will hold about 5 GB: say so over 3 GB, and it starts only when nobody is named to go first; or ORB_RUN_MEMORY
#   bash tools/godot-run.sh --status                                                   who is running a Godot job on this PC, what each holds, and who is waiting
#
# THE TURNSTILE (2026-12-21; tools/machine/turnstile.mjs, docs/tools/turnstile.md): at most tools/machine/turnstile.json's number of Godot jobs run at once on this PC, across every session; the rest wait in
# line, and waiting does not count against the time limit. Not on CI. ORB_TURNSTILE=0 turns it off for a shell (say why in your report).
#
# What it does: every folder the game writes to (APPDATA, LOCALAPPDATA, HOME, USERPROFILE and the XDG folders) is moved inside a scratch folder of this session, then the engine runs: its output and exit
# code are its own, and a stop of this script stops it (on CI it REPLACES this shell). A crash is said on stderr with the run's name, and written to <home>/.orb-turnstile/crashes.log.
# EXCEPT a --script run, which cannot hang silently (2026-12-09: a feet_check sat idle for 7.7 hours after its script failed to compile; Godot then runs the main scene and never exits). The engine is then
# a child of this script, its output (each stream on its own descriptor) is passed through line by line, and two things stop it:
#   - a line that shows a script did not compile ("Parse Error:", "Compile Error:", "ERROR: Failed to load script", "... Compilation failed"; at the start of a line, as Godot prints them): the engine is stopped
#     at once and this script exits 3 after the log's last lines. ORB_RUN_LOGWATCH=0 turns this off.
#   - the time limit: --time-limit <seconds> (first arguments, with --fresh), else ORB_RUN_TIMEOUT, else 7200 (the longest step measured is 31 minutes). 0 or none: no limit. Exit 124, as `timeout` does.
# A stop of this script (TERM, INT or HUP: a `timeout` around it, a TaskStop) stops the engine too. Imports, exports, --program and runs with no --script (a scene run) are not watched for compile errors and, with no limit asked for, keep the exec path.
#   A time limit that is ASKED FOR (--time-limit N, or ORB_RUN_TIMEOUT in the environment) is kept on those runs too, the clock only: until 2026-12-21 it was accepted and silently ignored, and a scene run asked to stop at 360 s ran 1 h 42 min (Rendering). No limit asked for: no clock, as before (the 7200 default is for --script runs only).
#   ORB_RUN_DATA    the scratch data folder (default: <temp>/orb-run-data/<session id>); kept between runs of a session, so a planet baked once is not baked again. Delete it to start clean.
#   ORB_GODOT_EXE   the engine (default: GODOT when it is not this script, then the usual 4.7.2 console build on this PC, then `godot` on the PATH)
# A reused data folder keeps the game's caches, and those are keyed by DATA, NOT CODE: a gate or a shard that must see what the code does now takes a fresh folder (--fresh), or a moved golden can pass.
# An export needs the engine's export templates, which live under the real APPDATA: that one folder's files are hard-linked into the run's data folder, read there, never written; nothing else of the real
# folder is touched. NTFS allows 1,023 links to a file: when an installed one is full, the link is made to a shared copy of it (the pool: <temp>/orb-run-data/templates-pool, ORB_TEMPLATE_POOL), and a full
# copy gets a further one. The pool is made by --print-env and by exports (2 GB a copy, once); a plain run only links what exists, and a plain --fresh run places nothing. The templates are found even when
# this shell's environment has been moved already: ORB_TEMPLATES, then this environment's, then the OS's own answer.
# --drop frees links: with no folder, every run data folder of THIS session (its default one, ORB_RUN_DATA's, and any in its scratch folders). It removes only files in a data folder's own
# export_templates; it refuses another session's folder, a real data folder and a folder that holds several sessions'. Not while an export of yours is running.
set -u
refuse() { echo "godot-run REFUSED: $*" >&2; exit 2; }
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
win=0; command -v cygpath > /dev/null 2>&1 && win=1
posix() { if [ "$win" = 1 ]; then cygpath -u "$1"; else printf '%s' "$1"; fi; }
native() { if [ "$win" = 1 ]; then cygpath -w "$1"; else printf '%s' "$1"; fi; }
lower() { printf '%s' "$1" | tr 'A-Z\\' 'a-z/'; }

fresh="${ORB_FRESH:-}"; limit=""; window=0; class="${ORB_RUN_CLASS:-normal}"
memory="${ORB_RUN_MEMORY:-}"
while :; do   # the launcher's own options, first, in any order
  case "${1:-}" in
    --window) window=1; shift ;;   # ONLY for tools/machine/window-guard.mjs (Orb's decision of 2026-12-21): see below
    --fresh) fresh=1; shift ;;
    --time-limit) [ -n "${2:-}" ] || refuse "--time-limit takes seconds (0 or none: no limit)"; limit="$2"; shift 2 ;;
    --time-limit=*) limit="${1#*=}"; shift ;;
    --class) [ -n "${2:-}" ] || refuse "--class takes gate, normal or short"; class="$2"; shift 2 ;;
    --class=*) class="${1#*=}"; shift ;;
    --memory) [ -n "${2:-}" ] || refuse "--memory takes the GB the run will hold, such as 5"; memory="$2"; shift 2 ;;
    --memory=*) memory="${1#*=}"; shift ;;
    *) break ;;
  esac
done
data="${ORB_RUN_DATA:-${TMPDIR:-/tmp}/orb-run-data/${CLAUDE_CODE_SESSION_ID:-shell}}"
data="$(posix "$data")"
case "$data" in /*) ;; *) data="$(pwd)/$data" ;; esac
[ -n "$fresh" ] && [ "$fresh" != 0 ] && data="${data%/}/fresh-$(date +%Y%m%d-%H%M%S)-$$-$RANDOM"

# the folders that hold a person's real game data on this machine, as the environment says NOW (before anything is moved)
real_roaming="${APPDATA:+$(posix "$APPDATA")}"
real_xdg="${XDG_DATA_HOME:-${HOME:-}/.local/share}"; real_xdg="$(posix "$real_xdg")"
for r in "$real_roaming/Godot" "$real_xdg/godot"; do
  [ "$r" = "/Godot" ] && continue
  case "$(lower "$data")/" in "$(lower "$r")"/*) case "$(lower "$r")" in *orb-run-data*) ;; *) refuse "ORB_RUN_DATA is inside a real data folder ($r)" ;; esac ;; esac
done
case "$(lower "$data")" in */app_userdata*) case "$(lower "$data")" in *orb-run-data*) ;; *) refuse "ORB_RUN_DATA is an app_userdata folder" ;; esac ;; esac

# --window: a run WITH a window (capture and bench tools only). Taken only when window-guard.mjs started it: it holds the machine-wide lock, has put a nonce in its owner file and in ORB_WINDOW_NONCE,
# and starts this script on a hidden desktop of the session (nothing is drawn to Orb's screen, nothing can take focus). Anyone else is refused. docs/tools/window-launcher.md.
if [ "$window" = 1 ]; then
  [ -n "${ORB_WINDOW_LOCK:-}" ] && [ -n "${ORB_WINDOW_NONCE:-}" ] && [ -f "$(posix "$ORB_WINDOW_LOCK")/owner.json" ] && grep -q "\"nonce\": \"$ORB_WINDOW_NONCE\"" "$(posix "$ORB_WINDOW_LOCK")/owner.json" \
    || refuse "--window is only for tools/machine/window-guard.mjs (the machine-wide lock and its nonce are missing): runs are headless, pictures go through the guard (docs/tools/window-launcher.md)"
  [ -n "${ORB_RUN_DATA:-}" ] || refuse "--window needs ORB_RUN_DATA (a scratch data folder; never Orb's game data)"
fi
case "$class" in gate|normal|short) ;; *) refuse "--class (or ORB_RUN_CLASS) is gate, normal or short: $class" ;; esac
case "$memory" in *[!0-9.]*|*.*.*|.) refuse "--memory (or ORB_RUN_MEMORY) is a number of GB, such as 5: $memory" ;; esac
turnstile="$(dirname "$self")/machine/turnstile.mjs"
# the turnstile's folder is the person's own, found before the run's folders are moved
real_home="${USERPROFILE:-${HOME:-}}"; [ -n "$real_home" ] && real_home="$(posix "$real_home")"
tdir="${ORB_TURNSTILE_DIR:-${real_home:-${TMPDIR:-/tmp}}/.orb-turnstile}"; tdir="$(posix "$tdir")"
if [ "${1:-}" = "--status" ]; then exec node "$(native "$turnstile")" status --dir "$(native "$tdir")"; fi
if [ "${1:-}" = "--where" ]; then native "$data"; echo; exit 0; fi
if [ "${1:-}" = "--drop" ]; then dropping=1; shift; else dropping=0; fi
if [ "$dropping" = 0 ]; then
  mkdir -p "$data/appdata" "$data/localappdata" "$data/home" "$data/xdg" "$data/xdgconfig" "$data/xdgcache" || refuse "the scratch data folder cannot be made: $data"
fi

# the installed export templates, wherever this shell's environment points now
os_templates() {
  if [ "$win" = 1 ]; then printf '%s/Godot/export_templates' "$(cygpath -u -F 26 2>/dev/null)"; return; fi
  h="$(getent passwd "$(id -u)" 2>/dev/null | cut -d: -f6)"; [ -n "$h" ] && printf '%s/.local/share/godot/export_templates' "$h"
}
templates() {
  for c in "${ORB_TEMPLATES:-}" "${real_roaming:+$real_roaming/Godot/export_templates}" "$real_xdg/godot/export_templates" "$(os_templates)"; do
    [ -n "$c" ] || continue
    c="$(posix "$c")"
    for v in "$c"/*/; do [ -d "$v" ] && [ -n "$(ls "$v" 2>/dev/null)" ] && { printf '%s' "$c"; return 0; }; done
  done
  return 1
}
pool="$(posix "${ORB_TEMPLATE_POOL:-${TMPDIR:-/tmp}/orb-run-data/templates-pool}")"
# place <installed file> <target> <version> <copy or empty>: a link to the installed file; when that cannot be made, a link to the pool's copy of it, or to a further copy when that one is full.
# Only with "copy" is a pool copy made, and the file itself copied when no link can be made at all. ORB_TEMPLATES_NOLINK=1 (the self-test) takes the installed file as full.
place() {
  [ -z "${ORB_TEMPLATES_NOLINK:-}" ] && ln "$1" "$2" 2>/dev/null && return 0
  local n p made
  for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do
    p="$pool/$3/$n/${1##*/}"; made=0
    if [ ! -f "$p" ] || [ "$1" -nt "$p" ]; then
      [ "$4" = copy ] || break
      mkdir -p "${p%/*}" && cp -p "$1" "$p.$$" 2>/dev/null && mv -f "$p.$$" "$p" 2>/dev/null; made=1
      [ -e "$p.$$" ] && rm -f "${p:?}.$$"
    fi
    ln "$p" "$2" 2>/dev/null && return 0
    [ "$made" = 1 ] && break   # a copy just made takes no link: this volume allows none
  done
  [ "$4" = copy ] && cp "$1" "$2"
}
# put_templates [copy]: put each installed template file into the run's data folder
put_templates() {
  src="$(templates)" || return 1
  if [ "$win" = 1 ]; then dst="$data/appdata/Godot/export_templates"; else dst="$data/xdg/godot/export_templates"; fi
  # A hard link cannot cross drives (2026-12-27: with the data on another drive, every run tried about a hundred links that could not be made). Only an export needs the files, and it copies them.
  if [ "$win" = 1 ] && [ "${1:-}" != copy ]; then
    local from to; from="$(cygpath -m "$src")"; to="$(cygpath -m "$dst")"
    [ "$(lower "${from:0:2}")" = "$(lower "${to:0:2}")" ] || return 0
  fi
  for v in "$src"/*/; do
    v="${v%/}"; [ -d "$v" ] || continue; mkdir -p "$dst/${v##*/}"
    for f in "$v"/*; do
      [ -f "$f" ] || continue; t="$dst/${v##*/}/${f##*/}"; [ -e "$t" ] && continue
      place "$f" "$t" "${v##*/}" "${1:-}" || [ "${1:-}" != copy ] || echo "godot-run: could not place the template ${f##*/}" >&2
    done
  done
  return 0
}
# one spelling of a folder, links resolved, so that two can be compared
canon() { local c; c="$(cd "$1" 2>/dev/null && pwd -P)" || return 1; if [ "$win" = 1 ]; then c="$(cygpath -am "$c")"; fi; printf '%s/' "$(lower "${c%/}")"; }
drop() {
  local sid="${CLAUDE_CODE_SESSION_ID:-}" tmp d c r rc other n
  tmp="$(posix "${TMPDIR:-/tmp}")"; tmp="${tmp%/}"
  if [ $# = 0 ]; then
    set -- "$data"
    if [ -n "$sid" ]; then
      [ "$data" = "$tmp/orb-run-data/$sid" ] || set -- "$@" "$tmp/orb-run-data/$sid"
      for d in "$tmp"/claude/*/"$sid"; do [ -d "$d" ] && set -- "$@" "$d"; done
      d="${ORB_WORK_ROOT:-E:/OrbCombat-dev/work}/${sid%%-*}"; [ -d "$d" ] && set -- "$@" "$d"   # the session's folder on the second drive (2026-12-27)
    fi
  fi
  for d in "$@"; do
    d="$(posix "$d")"; [ -d "$d" ] || continue
    c="$(canon "$d")" || continue
    # neither inside nor around the installed templates or the OS's own data folder
    for r in "$(os_templates)" "${ORB_TEMPLATES:-}"; do
      [ -n "$r" ] || continue; r="$(posix "$r")"
      case "$r" in */export_templates) r="${r%/export_templates}" ;; esac
      rc="$(canon "$r")" || continue
      case "$c" in "$rc"*) refuse "--drop: $d is inside a real data folder" ;; esac
      case "$rc" in "$c"*) refuse "--drop: $d holds a real data folder" ;; esac
    done
    # not a folder that holds several sessions' run data
    for r in "$tmp/orb-run-data" "$tmp/claude" "${ORB_WORK_ROOT:-E:/OrbCombat-dev/work}"; do
      rc="$(canon "$r")" || continue
      case "$rc" in "$c"*) refuse "--drop: $d holds other sessions' folders too" ;; esac
    done
    if [ -n "$sid" ]; then
      other="$(printf '%s' "$c" | grep -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | grep -vix "$sid" | head -1)"
      [ -n "$other" ] && refuse "--drop: $d is another session's folder"
    fi
    n="$(find "${d:?}" -type d \( -name .git -o -name .godot -o -name node_modules \) -prune -o -type f \( -path '*/appdata/Godot/export_templates/*' -o -path '*/xdg/godot/export_templates/*' \) -print -exec rm -f -- {} + | wc -l)"
    printf 'dropped %s template files under %s\n' "$((n))" "$(native "$d")"
  done
}
if [ "$dropping" = 1 ]; then drop "$@"; exit 0; fi

if [ "${1:-}" = "--print-env" ]; then
  put_templates copy || true   # a tool started under this environment may export, and finds them here
  # only the two that decide where user:// is: a shell's git, npm and the rest keep their own settings
  printf "export APPDATA='%s' XDG_DATA_HOME='%s'\n" "$(native "$data/appdata")" "$(native "$data/xdg")"
  exit 0
fi

program=""
if [ "${1:-}" = "--program" ]; then [ -n "${2:-}" ] || refuse "--program takes the exported program's path"; program="$2"; shift 2; fi

exe="$program"
if [ -z "$exe" ]; then
  exe="${ORB_GODOT_EXE:-}"
  if [ -z "$exe" ] && [ -n "${GODOT:-}" ]; then case "$(lower "$GODOT")" in *godot-run.sh) ;; *) exe="$GODOT" ;; esac; fi
  if [ -z "$exe" ] && [ -n "${LOCALAPPDATA:-}" ]; then u="$(posix "$LOCALAPPDATA")/Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe"; [ -f "$u" ] && exe="$u"; fi
  [ -z "$exe" ] && exe="$(command -v godot || true)"
  [ -n "$exe" ] || refuse "no engine: set ORB_GODOT_EXE (or GODOT) to the Godot 4.7.2 console build"
fi
[ "$(lower "$(posix "$exe")")" = "$(lower "$self")" ] && refuse "the engine named is this script"

headless=0 exporting=0 userargs=0 scripted=0 checkonly=0 script_arg="" proj_arg="" pack_arg="" prev=""
for a in "$@"; do
  [ "$a" = "--" ] && userargs=1
  [ "$userargs" = 1 ] && continue
  case "$prev" in --script|-s) script_arg="$a" ;; --path) proj_arg="$a" ;; --main-pack) pack_arg="$a" ;; esac
  case "$a" in --script=*) script_arg="${a#--script=}" ;; --check-only) checkonly=1 ;; esac
  prev="$a"
  case "$a" in
    --headless) headless=1 ;;
    --script|--script=*|-s) scripted=1 ;;
    --display-driver|--display-driver=*) refuse "$a: runs are headless only (pictures come from the web build, through tools/machine)" ;;
    --export-release|--export-debug|--export-pack|--export-patch) exporting=1 ;;
  esac
done

# Engine arguments after a LEADING "--" go to the game, and the engine never sees them (2026-12-22: an import written "-- --headless --path . --editor --quit" ran the game instead, and did not end).
if [ -z "$program" ] && [ "${1:-}" = "--" ]; then
  for a in "$@"; do case "$a" in --path|--editor|--import|--script|--quit|--export-release|--export-debug) refuse "$a is after a leading --, so it goes to the game and not to the engine: drop that --" ;; esac; done
fi

# A --script that is not a SceneTree or MainLoop makes the engine put up a MESSAGE BOX, even headless (main.cpp), and the run sits behind it until its time limit (2026-12-21: Orb saw one). It is refused here,
# before the engine starts. Only what the file itself shows is refused: no "extends" line, or a built-in class that is not a main loop. A class name of the project's own, a file that is not there (the
# engine says so without a box) and a --check-only run (it only compiles) go to the engine.
loopless() {   # loopless <script file> <project dir> [depth]: says why it is not a main loop, or nothing
  local f="$1" proj="$2" d="${3:-0}" base bom=$'\xef\xbb\xbf'
  [ -f "$f" ] && [ "$d" -lt 5 ] || return 0
  base="$(tr -d '\r' < "$f" | sed -n "1s/^$bom//; s/^\(@[a-z_]*[[:space:]]*\)*\(class_name[[:space:]]\{1,\}[A-Za-z0-9_]*[[:space:]]\{1,\}\)\{0,1\}extends[[:space:]]\{1,\}\([^[:space:]#]*\).*/\3/p" | head -n 1)"
  case "$base" in
    '') echo "it has no 'extends' line" ;;
    \"res://*\" | \'res://*\') base="${base:1:${#base}-2}"; loopless "$proj/${base#res://}" "$proj" "$((d + 1))" ;;
    Node | Node2D | Node3D | RefCounted | Resource | Object | Control | CanvasItem | CanvasLayer | Window | Viewport | SubViewport | EditorScript) echo "it extends $base" ;;
  esac
}
if [ -n "$script_arg" ] && [ "$checkonly" = 0 ]; then
  proj="$(posix "${proj_arg:-.}")"
  # a run from a pack has an empty --path: the script is looked for in the copy the pack was made from (tools/pack-copy.mjs writes <pack>.from)
  if [ -n "$pack_arg" ] && [ -f "$(posix "$pack_arg").from" ]; then proj="$(posix "$(head -n 1 "$(posix "$pack_arg").from")")"; fi
  case "$script_arg" in res://*) f="$proj/${script_arg#res://}" ;; /* | [A-Za-z]:*) f="$(posix "$script_arg")" ;; *) f="$proj/$script_arg" ;; esac
  why="$(loopless "$f" "$proj")"
  [ -z "$why" ] || refuse "--script $script_arg: $why, so it is not a main loop, and the engine would put up a message box and wait. Make it extend SceneTree (--check-only only compiles it)"
fi

if [ "$exporting" = 1 ]; then put_templates copy || refuse "no export templates found (ORB_TEMPLATES, $real_roaming/Godot/export_templates, $real_xdg/godot/export_templates, or the OS's own folder)"
elif [ -z "$fresh" ] || [ "$fresh" = 0 ]; then put_templates || true; fi   # a kept folder: links only; a fresh one-run folder gets none

# Whole copies of the repo piled up once to hundreds (2026-12-27): a session holding too many is told at each of its runs. It never stops a run and never makes one wait: what is said is the note of
# the last count, and a new count starts behind the run when the note is over ten minutes old (a count took 6 to 60 s on a busy drive with a full scratchpad).
if [ -z "${CI:-}${GITHUB_ACTIONS:-}" ] && [ -z "${ORB_TURNSTILE_HELD:-}" ] && [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] && command -v node > /dev/null 2>&1 && [ -f "${turnstile%/*}/scratch-clean.mjs" ]; then
  note="$tdir/copies-${CLAUDE_CODE_SESSION_ID%%-*}.txt"
  [ -s "$note" ] && cat "$note" >&2
  if [ -z "$(find "$note" -mmin -10 2> /dev/null)" ] && mkdir -p "$tdir" 2> /dev/null && touch "$note" 2> /dev/null; then   # touched first: one count at a time, not one for every run
    node "$(native "${turnstile%/*}/scratch-clean.mjs")" --copies --note "$(native "$note")" < /dev/null > /dev/null 2>&1 &
  fi
fi

# Does this run wait its turn? A Godot run (the engine or a built program) on a person's PC; not CI, not a run started by a run that already holds a place (it would wait for itself), not a stand-in engine.
queue=0
if [ -z "${CI:-}${GITHUB_ACTIONS:-}" ] && [ "${ORB_TURNSTILE:-}" != 0 ] && [ -z "${ORB_TURNSTILE_HELD:-}" ] && [ -f "$turnstile" ]; then
  case "$(lower "${exe##*[/\\]}")" in *godot*) queue=1 ;; esac
  { [ -n "$program" ] || [ "${ORB_TURNSTILE:-}" = 1 ]; } && queue=1
fi
what=""; prev=""   # the line --status shows: the script, or what else the run does
for a in "$@"; do case "$prev" in --script|-s) what="${a##*/}" ;; esac; case "$a" in --import) what="import" ;; --export-*) what="export" ;; esac; prev="$a"; done
[ -n "$what" ] || what="${program:+a built program}"; [ -n "$what" ] || what="a scene run"

export APPDATA="$(native "$data/appdata")" LOCALAPPDATA="$(native "$data/localappdata")" HOME="$(native "$data/home")" USERPROFILE="$(native "$data/home")"
export XDG_DATA_HOME="$(native "$data/xdg")" XDG_CONFIG_HOME="$(native "$data/xdgconfig")" XDG_CACHE_HOME="$(native "$data/xdgcache")"
# An export writes its settings through <temp>/tmpproject.binary. Two exports at once share that file, and the one that cannot open it still EXITS 0 with a pack that never starts (2026-12-07), so each
# export gets a temp folder of its own. Check what it wrote before using it: node tools/lib/export-guard.mjs <exported page> [--log <the log>] (the capture launchers check the pack themselves).
if [ "$exporting" = 1 ]; then
  t="$data/tmp/export-$$-$RANDOM"; mkdir -p "$t" || refuse "the export's temp folder cannot be made: $t"
  export TEMP="$(native "$t")" TMP="$(native "$t")" TMPDIR="$t"
fi
if [ "$window" = 1 ]; then
  [ "$headless" = 0 ] || refuse "--window and --headless together"
  case " $* " in *" --position "*) ;; *) set -- --position -32000,-32000 "$@" ;; esac   # belt and braces: the desktop is hidden already, and the window is placed off every screen as well
  case " $* " in *" --audio-driver "*) ;; *) set -- --audio-driver Dummy "$@" ;; esac   # a hidden window has no business on Orb's speakers (2026-12-25: a bench's music was heard)
else
  [ "$headless" = 1 ] || set -- --headless "$@"
fi

# A stop reaches the engine AND every process it started. On Linux and macOS a kill reaches one process only, and Godot starts its children in sessions of their own (OS.create_process), so a process group
# would miss them: they are found by their parent, BEFORE the parent dies (an orphan is re-parented and can't be found). Under Git Bash `ps` takes no -o, the list is the engine alone, and Git Bash's own
# kill already takes a native program's tree.
tree_of() {
  echo "$1"
  ps -A -o pid= -o ppid= 2>/dev/null | awk -v r="$1" '{ par[$1] = $2 } END { n = 1; q[1] = r; for (i = 1; i <= n; i++) for (c in par) if (par[c] == q[i]) { q[++n] = c; print c } }'
}

# A crashed engine is said loudly, with the run named, and written down (2026-12-21: a Windows crash box on Orb's screen that no log could be matched to a run). These are the exit codes a crash leaves
# in a shell: 139 segmentation fault, 132/134/136 illegal instruction, abort, arithmetic (133, 135, 138 likewise), and on Windows 127, which is NOT a missing command when the engine is there: the shell
# cannot hold a status such as 0xC06D007F, 0xC0000409 or 0xC0000374 and says 127. Not on CI, where the job's log has the exit code already.
crash_note() {   # crash_note <rc> <seconds> <engine> <args...>
  local rc="$1" secs="$2" how id line head=CRASH
  shift 2
  [ -z "${CI:-}${GITHUB_ACTIONS:-}" ] || return 0
  # a crash box the exit code does not show (a child that died, a quit that faulted): Windows' own log is asked after every run (tools/machine/crash-boxes.mjs)
  if [ "$win" = 1 ] && [ "${ORB_BOX_CHECK:-1}" != 0 ] && command -v node > /dev/null 2>&1 && [ -f "${turnstile%/*}/crash-boxes.mjs" ]; then
    node "$(native "${turnstile%/*}/crash-boxes.mjs")" after --dir "$(native "$tdir")" --seconds "$secs" --label "$what" --session "${ORB_SESSION:-${CLAUDE_CODE_SESSION_ID:-shell}}" --rc "$rc" --pid "$(cat "/proc/$$/winpid" 2> /dev/null || echo 0)" || true
  fi
  case "$rc" in
    127) [ "$win" = 1 ] && command -v "$1" > /dev/null 2>&1 || return 0; head="STOPPED OR CRASHED"   # Stop-Process ends a process with -1, which reads 127 too (2026-12-22: 13 "crashes" were stops)
      how="NOT a proven crash, and not a missing command. PowerShell's Stop-Process ends a process with -1, which this shell reads as 127, and so does a Windows crash code such as 0xC06D007F: if a script just stopped this run, that is all it is (taskkill /F shows 1 instead)" ;;
    139) how="a segmentation fault (Windows 0xC0000005)" ;;
    132|133|134|135|136|138) how="a crash (signal $((rc - 128)))" ;;
    *) return 0 ;;
  esac
  id="${ORB_SESSION:-${CLAUDE_CODE_SESSION_ID:-shell}}"
  echo "godot-run: $head: the engine ended with exit $rc after $secs s: $how. The run: $what, session $id" >&2
  shift
  line="$(date '+%Y-%m-%d %H:%M:%S')  exit $rc  after $secs s  $what  session $id  in $PWD  args: $*"
  mkdir -p "$tdir" 2> /dev/null && printf '%s\n' "${line:0:600}" >> "$tdir/crashes.log" 2> /dev/null && echo "godot-run: written down in $(native "$tdir/crashes.log")" >&2
  return 0
}

# A --script run is guarded (see the top): the engine is a child, its output passes through, and a log line that shows a script did not compile, or the time limit, stops it.
guarded_run() {
  local lim="$1" watch="$2" g epid wpid fo fe rc hit i awkprog t0=$SECONDS still="${ORB_IMPORT_STILL:-300}"
  shift 2
  g="$data/.guard-$$-$RANDOM"
  : > "$g.pid"
  # one filter per stream, each on its own descriptor; on the first compile-failure line it writes that line down and stops the engine (its pid is in the pid file by then)
  awkprog='
    function stop(   p, i, l, f, par, q, n, c, list, cmd) {
      for (i = 0; i < 100 && (getline p < PF) <= 0; i++) { close(PF); system("sleep 0.1") }
      close(PF)
      if (p == "") return
      cmd = "ps -A -o pid= -o ppid= 2>/dev/null"   # the engine and what it started, as tree_of does
      while ((cmd | getline l) > 0) { split(l, f, " "); par[f[1]] = f[2] }
      close(cmd)
      list = p; n = 1; q[1] = p
      for (i = 1; i <= n; i++) for (c in par) if (par[c] == q[i]) { q[++n] = c; list = list " " c }
      system("kill -TERM " list " 2>/dev/null")
    }
    { print; fflush() }
    W != "0" && !seen && ($0 ~ /^[ 	]*(SCRIPT ERROR: )?(Parse|Compile) Error:/ || $0 ~ /^[ 	]*ERROR: Failed to load script/ || $0 ~ /^[ 	]*ERROR:.*Compilation failed/) {
      seen = 1; print $0 > HF; close(HF); stop()
    }'
  # the engine writes into two pipes this script owns, so that a child the engine leaves behind cannot keep this script waiting
  if mkfifo "$g.o" "$g.e" 2>/dev/null; then
    awk -v PF="$g.pid" -v HF="$g.hit" -v W="$watch" "$awkprog" < "$g.o" & fo=$!
    awk -v PF="$g.pid" -v HF="$g.hit" -v W="$watch" "$awkprog" < "$g.e" >&2 & fe=$!
    "$@" > "$g.o" 2> "$g.e" 0<&0 &
  else
    echo "godot-run: no named pipes here: the run keeps its time limit, but its log is not watched" >&2
    fo=""; fe=""
    "$@" &
  fi
  epid=$!
  echo "$epid" > "$g.pid"
  (  # the clock, and the second stop for an engine that ignores the first
    start=$SECONDS; hs=0; looked=$SECONDS
    while kill -0 "$epid" 2>/dev/null; do
      sleep 1
      if [ -e "$g.hit" ]; then hs=$((hs + 1)); [ "$hs" -ge 5 ] && kill -KILL "$epid" 2>/dev/null; fi
      # an import that has done its work and does not exit (2026-12-27: seen twice, 19 minutes idle): its uid cache was written by this run and nothing in .godot has changed for $still seconds
      if [ -n "$imported" ] && [ $((SECONDS - looked)) -ge "$(( still < 30 ? 1 : 30 ))" ]; then
        looked=$SECONDS
        if [ "$imported/uid_cache.bin" -nt "$g.pid" ] && [ -z "$(find "$imported" -type f -newermt "$still seconds ago" -print -quit 2>/dev/null)" ]; then
          : > "$g.still"; tree_of "$epid" > "$g.tree"; kill -TERM $(cat "$g.tree") 2>/dev/null; sleep 8; kill -KILL $(cat "$g.tree") 2>/dev/null; break
        fi
      fi
      if [ "$lim" -gt 0 ] && [ $((SECONDS - start)) -ge "$lim" ]; then
        : > "$g.timeout"; tree_of "$epid" > "$g.tree"; kill -TERM $(cat "$g.tree") 2>/dev/null; sleep 8; kill -KILL $(cat "$g.tree") 2>/dev/null; break
      fi
    done
  ) &
  wpid=$!
  trap 'tree="$(tree_of "$epid")"; kill -TERM $tree 2>/dev/null; kill "$wpid" 2>/dev/null; sleep 1; kill -KILL $tree 2>/dev/null; exit 143' TERM INT HUP
  wait "$epid"; rc=$?
  kill "$wpid" 2>/dev/null; wait "$wpid" 2>/dev/null
  if [ -s "$g.tree" ]; then sleep 1; kill -KILL $(cat "$g.tree") 2>/dev/null; fi   # the time limit: the engine is gone, and anything of its tree that ignored the TERM goes now
  if [ -n "$fo" ]; then   # the filters finish the log's last lines (at most 5 s: a child of the engine can hold a pipe open)
    for i in $(seq 1 50); do { kill -0 "$fo" 2>/dev/null || kill -0 "$fe" 2>/dev/null; } || break; sleep 0.1; done
    kill "$fo" "$fe" 2>/dev/null; wait "$fo" "$fe" 2>/dev/null
  fi
  hit="$(head -n 1 "$g.hit" 2>/dev/null | cut -c1-200)"
  if [ -n "$hit" ]; then
    echo "godot-run: STOPPED: the log shows a script that did not compile ($hit); the engine was stopped, as it would otherwise run the main scene and never exit (ORB_RUN_LOGWATCH=0 turns this off)" >&2
    rc=3
  elif [ -e "$g.still" ]; then
    echo "godot-run: the import finished its work and did not exit (nothing in .godot changed for $still s after its uid cache was written); the engine was stopped, and this is counted as done" >&2
    rc=0
  elif [ -e "$g.timeout" ]; then
    echo "godot-run: STOPPED: the time limit of $lim s was reached (--time-limit N or ORB_RUN_TIMEOUT=N changes it, 0 turns it off)" >&2
    rc=124
  else
    crash_note "$rc" "$((SECONDS - t0))" "$@"
  fi
  rm -f -- "${g:?}.pid" "${g:?}.hit" "${g:?}.timeout" "${g:?}.still" "${g:?}.tree" "${g:?}.o" "${g:?}.e"
  exit "$rc"
}
# the limit in whole seconds (0: none) into LIM; a word or a negative is refused before anything runs (set, not echoed: a refuse inside $( ) would only end the substitution)
LIM=0
limit_secs() { local l="$1"; case "$l" in none|off) l=0 ;; ''|*[!0-9]*) refuse "the time limit is whole seconds, or 0 or none for no limit: $l" ;; esac; LIM="$((10#$l))"; }
# the place in line comes last, so a run that would be refused never waits, and the time limit's clock starts after it
take_place() {
  [ "$queue" = 1 ] || return 0
  command -v node > /dev/null 2>&1 || { echo "godot-run: no node here: running without the turnstile" >&2; return 0; }
  local me=$$
  [ "$win" = 1 ] && [ -r "/proc/$$/winpid" ] && me="$(cat "/proc/$$/winpid")"
  # NO PLACE, NO ENGINE (2026-12-28: "|| true" here let a run start whatever the turnstile had said). 4 is the turnstile's own "I give up"; anything else is its script not running, tried twice more
  local tries=0 rc=0
  while :; do
    # a window run has its own lock and its own clock around it (window-guard.mjs): it is counted but never held back
    if [ "$window" = 1 ]; then ORB_TURNSTILE_LIMIT=999 ORB_TURNSTILE_MIN_FREE_GB=0 node "$(native "$turnstile")" wait --pid "$me" --class gate --session "${ORB_SESSION:-${CLAUDE_CODE_SESSION_ID:-shell}}" --label "$what (window)" --dir "$(native "$tdir")"; rc=$?
    else node "$(native "$turnstile")" wait --pid "$me" --class "$class" --session "${ORB_SESSION:-${CLAUDE_CODE_SESSION_ID:-shell}}" --label "$what" --dir "$(native "$tdir")" ${memory:+--memory "$memory"}; rc=$?; fi
    [ "$rc" = 0 ] && break
    tries=$((tries + 1))
    { [ "$rc" = 4 ] || [ "$tries" -ge 3 ]; } && refuse "the turnstile gave this run no place (exit $rc), so nothing was started. Tell Tools & Pipeline; ORB_TURNSTILE=0 runs without it, and say so in your report"
    sleep 5
  done
  export ORB_TURNSTILE_HELD=1
}

imported=""
if [ "$scripted" = 1 ] && [ "$exporting" = 0 ] && [ -z "$program" ]; then
  limit_secs "${limit:-${ORB_RUN_TIMEOUT:-7200}}"
  take_place
  guarded_run "$LIM" "${ORB_RUN_LOGWATCH:-1}" "$exe" "$@"
fi
# An import on a person's PC is watched for the hang above (with any limit asked for); where the project is comes from --path, else here. ORB_IMPORT_STILL=0 turns it off.
imported=""
if [ -z "${CI:-}${GITHUB_ACTIONS:-}" ] && [ -z "$program" ] && [ "${ORB_IMPORT_STILL:-300}" != 0 ]; then
  p="."; prev=""; isimport=0
  for a in "$@"; do [ "$a" = -- ] && break; [ "$a" = --import ] && isimport=1; [ "$prev" = --path ] && p="$a"; prev="$a"; done
  if [ "$isimport" = 1 ]; then
    imported="$(posix "$p")/.godot"
    limit_secs "${limit:-${ORB_RUN_TIMEOUT:-0}}"
    take_place
    guarded_run "$LIM" 0 "$exe" "$@"
  fi
fi
# any other run (a scene run, an export, --program) keeps a limit that was asked for: the clock only, no log watch (2026-12-21)
if [ -n "${limit:-${ORB_RUN_TIMEOUT:-}}" ]; then
  limit_secs "${limit:-${ORB_RUN_TIMEOUT:-}}"
  [ "$LIM" -gt 0 ] && { take_place; guarded_run "$LIM" 0 "$exe" "$@"; }
fi
take_place
# On a person's PC the shell stays, to say a crash (crash_note): the engine is its child, and a stop of this script still stops the engine and what it started. On CI the engine replaces the shell.
[ -z "${CI:-}${GITHUB_ACTIONS:-}" ] || exec "$exe" "$@"
t0=$SECONDS
"$exe" "$@" 0<&0 & epid=$!
trap 'tree="$(tree_of "$epid")"; kill -TERM $tree 2>/dev/null; sleep 1; kill -KILL $tree 2>/dev/null; exit 143' TERM INT HUP
wait "$epid"; rc=$?
crash_note "$rc" "$((SECONDS - t0))" "$exe" "$@"
exit "$rc"
