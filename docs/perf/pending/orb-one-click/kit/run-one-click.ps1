# Orb Combat EX one-click test (Performance and Platform, A2: A-CONTROLS-08, A-PERF-04, A-PERF-06). Started by RUN-ME.cmd.
# It starts the game you already have three times, each time with a settings file of its own, in a work folder it makes beside this one and removes at the end:
#   1. loading (launch to menu, Start to match, Start to control), then a seeded computer-against-computer match with its frame times: you press Start once;
#   2. a second start, to time a later start;
#   3. the press-to-picture probe: it gives the game a pad's guard, dash, stick flick and light attack by itself, and times each one to the frame drawn.
# It never changes the game, your settings or your saves: the game's data folders (APPDATA and LOCALAPPDATA) are pointed at the work folder for the three starts. Nothing is sent anywhere.
# It leaves ONE file beside this script: orb-one-click-result.txt.
#   run-one-click.ps1 [-Game <path to orb-combat-ex.exe>]
# For tests only: -SelfTest (short, headless; no menu) with ORB_ONECLICK_LAUNCH and ORB_ONECLICK_LAUNCH_ARGS naming a program and its leading arguments to start the game with.
param(
  [string]$Game = '',
  [switch]$SelfTest
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$out = Join-Path $here 'orb-one-click-result.txt'

function Say([string]$words) { Write-Host $words }

# --- find the game
$gamePath = ''
$candidates = @($Game, (Join-Path $here 'orb-combat-ex.exe'), (Join-Path $here '..\orb-combat-ex.exe'))
foreach ($c in $candidates) { if ($c -and (Test-Path -LiteralPath $c -PathType Leaf)) { $gamePath = (Resolve-Path -LiteralPath $c).Path; break } }
if (-not $gamePath) {
  $parent = Split-Path -Parent $here
  $hit = Get-ChildItem -LiteralPath $parent -Filter 'orb-combat-ex.exe' -File -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($hit) { $gamePath = $hit.FullName }
}
if (-not $gamePath) {
  Set-Content -LiteralPath $out -Value "Orb Combat EX one-click test`r`nSTOPPED: the game (orb-combat-ex.exe) was not found. Put this folder next to it, or inside the game's folder, and start RUN-ME.cmd again." -Encoding UTF8
  Say 'The game (orb-combat-ex.exe) was not found. Put this folder next to it and start RUN-ME.cmd again.'
  exit 1
}

# --- a work folder of its own
if ($here -match '"') { Say 'This folder has a quote mark in its name. Please move it to a plainer folder.'; exit 1 }
$work = Join-Path $here ('work-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $work | Out-Null
$appdata = Join-Path $work 'appdata'
$local = Join-Path $work 'local'
New-Item -ItemType Directory -Path $appdata, $local | Out-Null
$prog = Join-Path $work 'orb-one-click-game.exe'
try { New-Item -ItemType HardLink -Path $prog -Target $gamePath | Out-Null } catch { Copy-Item -LiteralPath $gamePath -Destination $prog }
Copy-Item -LiteralPath (Join-Path $here 'ocx_bench.gd') -Destination (Join-Path $work 'ocx_bench.gd')
Copy-Item -LiteralPath (Join-Path $here 'ocx_latency.gd') -Destination (Join-Path $work 'ocx_latency.gd')
function Fwd([string]$p) { return ($p -replace '\\', '/') }
$cfg = "[autoload]`n`nOcxBench=`"*" + (Fwd (Join-Path $work 'ocx_bench.gd')) + "`"`nOcxLatency=`"*" + (Fwd (Join-Path $work 'ocx_latency.gd')) + "`"`n"
[System.IO.File]::WriteAllText((Join-Path $work 'override.cfg'), $cfg)

$benchOut = Join-Path $work 'bench.txt'
$latOut = Join-Path $work 'latency.txt'
$doneMark = Join-Path $work 'full.finished'

# the game's own data folders are the work folder's for these starts
$saveAppdata = $env:APPDATA; $saveLocal = $env:LOCALAPPDATA
$env:APPDATA = $appdata; $env:LOCALAPPDATA = $local

function Start-Game([string[]]$userArgs) {
  # one argument string, each path in quotes
  $line = '-- ' + (($userArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' ')
  $launch = $env:ORB_ONECLICK_LAUNCH
  if ($launch) {
    $lead = $env:ORB_ONECLICK_LAUNCH_ARGS
    $p = Start-Process -FilePath $launch -ArgumentList ($lead + ' "' + (Fwd $prog) + '" ' + $line) -PassThru -Wait -WindowStyle Hidden
  } else {
    $p = Start-Process -FilePath $prog -ArgumentList $line -PassThru -Wait -WorkingDirectory $work
  }
  return $p.ExitCode
}
function Now-Ms { return [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
function Cache-Empty { if (Get-ChildItem -LiteralPath $local -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1) { return 'no' } else { return 'yes' } }
$st = @(); if ($SelfTest) { $st = @('--ocx-selftest') }

try {
  Say ''
  Say 'Orb Combat EX one-click test. About 15 minutes. The game opens three times by itself.'
  Say ''
  Say 'PART 1 of 3: loading and frame times.'
  Say 'In the game: close the how-to card if one is open. Choose "Against the computer". Read the warning.'
  Say 'Then choose "I understand, start". Then leave the PC alone unless you want to stop (look away, then close the game window with Alt and F4): no keys, mouse or pad.'
  $a = @('--ocx-bench', '--ocx-pass=full', "--ocx-out=$(Fwd $benchOut)", "--ocx-done=$(Fwd $doneMark)", "--ocx-launched=$(Now-Ms)", "--ocx-cache-empty=$(Cache-Empty)") + $st
  $code1 = Start-Game $a
  if (Test-Path -LiteralPath $doneMark) {
    Say ''
    Say 'PART 2 of 3: a second start (quick). Leave the PC alone unless you want to stop.'
    $a = @('--ocx-bench', '--ocx-pass=load', "--ocx-out=$(Fwd $benchOut)", "--ocx-done=$(Fwd $doneMark)", "--ocx-launched=$(Now-Ms)", "--ocx-cache-empty=$(Cache-Empty)") + $st
    $null = Start-Game $a
  } else {
    Say 'Part 1 did not finish, so parts 2 and 3 are skipped (the file says where it stopped).'
  }
  # part 3 starts a match without the warning: only after part 1 finished whole (its mark) and the second start wrote its heading (RL-377)
  if ((Test-Path -LiteralPath $doneMark) -and (Test-Path -LiteralPath $benchOut) -and (Select-String -LiteralPath $benchOut -Pattern '^== second start' -Quiet)) {
    Say ''
    Say 'PART 3 of 3: press to picture. The game plays by itself and presses buttons for you. Keep your hands off the pad, keys and mouse unless you want to stop (Alt and F4).'
    $a = @('--ocx-latency', "--ocx-out=$(Fwd $latOut)", '--ocx-actions=guard,dash,strike,face') + $st
    $null = Start-Game $a
  }
} finally {
  $env:APPDATA = $saveAppdata; $env:LOCALAPPDATA = $saveLocal
}

# --- the one file
$lines = @('Orb Combat EX one-click test', ('day: ' + (Get-Date -Format 'yyyy-MM-dd')), '')
$lines += '=== part 1 and 2: loading and frame times ==='
if (Test-Path -LiteralPath $benchOut) { $lines += (Get-Content -LiteralPath $benchOut) } else { $lines += 'NOT RUN: the game closed before it wrote anything.' }
$lines += ''
$lines += '=== part 3: press to picture ==='
if (Test-Path -LiteralPath $latOut) { $lines += (Get-Content -LiteralPath $latOut) } else { $lines += 'NOT RUN: part 1 did not finish, or the game closed before it wrote anything.' }
[System.IO.File]::WriteAllLines($out, [string[]]$lines)

# --- tidy up: only the folder this script made
if ((Split-Path -Leaf $work) -like 'work-*' -and (Split-Path -Parent $work) -eq $here) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
Say ''
Say 'Done. Send the file orb-one-click-result.txt (in this folder) to the EP, privately. Nothing was sent by itself.'
exit 0
