# The friend's Windows program, started and played by a fixed key pattern on a GitHub-hosted Windows runner, its frames written by the movie writer (Tools, 2026-12-20; docs/tools/friend-part2-plan.md; Legal RL-449).
# PowerShell 5.1 or 7. ONLY for .github/workflows/friend-read-windows.yml. It is in no package and no kit that is sent to anyone (tools/first-run/friend-program-read-selftest.mjs holds that), and it is never run on Orb's PC.
#   runner-program-read.ps1 -Exe <orb-combat-ex.exe> -Out <folder> [-Frames 600] [-Size 1152x648] [-MaxSeconds 3000]
# What it does, and the only things it does (RL-449):
#   1. REFUSES unless the runner is GitHub-hosted (RUNNER_ENVIRONMENT = github-hosted, and GITHUB_ACTIONS = true), never a self-hosted runner and never a person's desktop.
#   2. Starts the program ITSELF (the file it is given, with the movie writer on and a window size), and presses keys only on that process's own window. No other window is touched.
#   3. The keys are ordinary ones the game takes from a keyboard, from the list below: Enter, Escape, the four arrows, W A S D and Space (the keyboard's own move and dodge keys), and J K L E Q (its attack, signature and charge keys). Anything else stops it.
#   4. It writes the frames the movie writer makes into <Out>\frames and nothing else of the picture; the workflow reads them and deletes them. Numbers and the program's own text lines only leave this folder.
param(
  [Parameter(Mandatory = $true)][string]$Exe,
  [Parameter(Mandatory = $true)][string]$Out,
  [int]$Frames = 600,
  [string]$Size = '1152x648',   # the program's own default picture (the movie writer drew 1152x648 whatever window size was asked, in probe round 1)
  [int]$MaxSeconds = 3000,
  [int]$MoveWait = 360   # how long after the card closes the match may take to start moving before the run stops and says what it saw
)
$ErrorActionPreference = 'Stop'
$KEYS = @{ ENTER = 0x0D; ESC = 0x1B; SPACE = 0x20; LEFT = 0x25; UP = 0x26; RIGHT = 0x27; DOWN = 0x28; A = 0x41; D = 0x44; S = 0x53; W = 0x57; J = 0x4A; K = 0x4B; L = 0x4C; E = 0x45; Q = 0x51; F9 = 0x78 }

if ($env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:GITHUB_ACTIONS -ne 'true') {
  Write-Host "REFUSED: this is not a GitHub-hosted runner (RUNNER_ENVIRONMENT=$($env:RUNNER_ENVIRONMENT), GITHUB_ACTIONS=$($env:GITHUB_ACTIONS)): no key is pressed on any other screen (Legal RL-449)."
  exit 3
}
if ($Size -notmatch '^\d{3,4}x\d{3,4}$') { throw "the size $Size is not WIDTHxHEIGHT" }
if (-not (Test-Path -LiteralPath $Exe)) { throw "no program at $Exe" }

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class RunnerRead {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint mapType);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
}
'@

New-Item -ItemType Directory -Force -Path $Out | Out-Null
$pics = Join-Path $Out 'frames'   # not $frames: PowerShell names are not case-sensitive, and -Frames is the parameter
New-Item -ItemType Directory -Force -Path $pics | Out-Null
$steps = Join-Path $Out 'steps.txt'
$started = Get-Date
try { $drv = [System.IO.DriveInfo]::new([System.IO.Path]::GetPathRoot((Resolve-Path -LiteralPath $Out).Path)); Write-Host ("disk: {0:N1} GB free of {1:N1} GB on {2} (the pictures of a long span are about 0.26 MB each)" -f ($drv.AvailableFreeSpace / 1GB), ($drv.TotalSize / 1GB), $drv.Name) } catch { Write-Host 'disk: not read' }
function Step([string]$text) {
  $line = "    step: $text (frame $(Count), second $([int]((Get-Date) - $started).TotalSeconds))"
  Write-Host $line
  Add-Content -LiteralPath $steps -Value $line
}
function Count { return [System.IO.Directory]::GetFiles($pics, 'frame*.png').Length }
function Files { $f = [System.IO.Directory]::GetFiles($pics, 'frame*.png'); [Array]::Sort($f); return , $f }
$md5 = [System.Security.Cryptography.MD5]::Create()
function Sig([string]$path) { return [System.BitConverter]::ToString($md5.ComputeHash([System.IO.File]::ReadAllBytes($path))) }
# the newest COMPLETE picture: the one before the last file (the last may still be being written)
function Newest { $f = Files; if ($f.Length -lt 3) { return '' }; return Sig $f[$f.Length - 2] }
function Alive { $script:p.Refresh(); return -not $script:p.HasExited }
function Need-Alive([string]$what) { if (-not (Alive)) { throw "the program closed $what (see game.txt and game-err.txt)" } }
# one line a minute while waiting, so a run that is stopped or cancelled still says where it was (probe round 1 waited 85 minutes after the card closed and left no word): frames written, the newest picture's id, the program's processor time and memory
$script:lastPulse = Get-Date
# READ ONLY: whose window is in front (its process id and title), to tell a game that has been left without focus from one that is waiting. It touches no window.
function ForegroundInfo {
  $h = [RunnerRead]::GetForegroundWindow(); [uint32]$wp = 0
  [void][RunnerRead]::GetWindowThreadProcessId($h, [ref]$wp)
  $sb = New-Object System.Text.StringBuilder 120
  [void][RunnerRead]::GetWindowText($h, $sb, 120)
  $who = if ($wp -eq $script:p.Id) { 'the game' } else { 'NOT the game' }
  return ("in front: process {0} ({1}), title '{2}'" -f $wp, $who, $sb.ToString())
}
function Pulse([string]$where) {
  if (((Get-Date) - $script:lastPulse).TotalSeconds -lt 60) { return }
  $script:lastPulse = Get-Date
  $script:p.Refresh()
  $cpu = if ($script:p.HasExited) { 'exited' } else { [int]$script:p.TotalProcessorTime.TotalSeconds }
  $mem = if ($script:p.HasExited) { 0 } else { [int]($script:p.WorkingSet64 / 1MB) }
  Write-Host "    pulse (${where}): frames $(Count), newest picture $((Newest).Substring(0, [Math]::Min(8, (Newest).Length))), program processor seconds $cpu, memory $mem MB, $(ForegroundInfo), second $([int]((Get-Date) - $started).TotalSeconds)"
}
function Over-Time { return ((Get-Date) - $started).TotalSeconds -gt $MaxSeconds }
function Focus {
  $script:p.Refresh()
  $h = $script:p.MainWindowHandle
  if ($h -eq [IntPtr]::Zero) { throw 'the program has no window to press a key on' }
  [void][RunnerRead]::ShowWindow($h, 9)
  [void][RunnerRead]::SetForegroundWindow($h)
}
function Vk([string]$name) { if (-not $KEYS.ContainsKey($name)) { throw "the key $name is not one of the ordinary keys this reading may press" }; return [byte]$KEYS[$name] }
# wait until n more pictures have been written, so the pattern keeps the game's time however slowly it is drawn
function Wait-Frames([int]$n) {
  $to = (Count) + $n
  while ((Count) -lt $to) { if (-not (Alive)) { return }; if (Over-Time) { throw 'the time limit was reached' }; Pulse 'waiting for frames'; Start-Sleep -Milliseconds 100 }
}
# A key as a keyboard sends it: the virtual key AND its scan code, and the extended flag for the arrows. Probe round 9 (the sim's own prints): with the scan code left at 0, the menus took every key (they read the key's meaning) but the match took NONE (player one pressed nothing in 2,100 ticks): the game's controls read the key's place on the keyboard, which a scan code of 0 does not give.
function Scan([string]$name) { return [byte][RunnerRead]::MapVirtualKey([uint32](Vk $name), 0) }
function Ext([string]$name) { if (@('LEFT', 'UP', 'RIGHT', 'DOWN') -contains $name) { return 1 } else { return 0 } }
function Key-Down([string]$name) { Focus; [RunnerRead]::keybd_event((Vk $name), (Scan $name), [uint32](0 -bor (Ext $name)), [UIntPtr]::Zero) }
function Key-Up([string]$name) { [RunnerRead]::keybd_event((Vk $name), (Scan $name), [uint32](2 -bor (Ext $name)), [UIntPtr]::Zero) }
# a tap lasts two pictures, so the game sees the key down in at least one of its own frames
function Tap([string]$name) { Key-Down $name; Wait-Frames 2; Key-Up $name }
# until the finished picture has been the same for `polls` polls in a row (and at least 30 pictures exist)
function Settle([int]$frames, [int]$capFrames = 0) {
  # counted in the game's own frames: the movie writer keeps the game's time (60 a second) however slowly the runner draws them, so a card that fades in over a second is 60 frames, not 1 second of the runner's clock (probe round 3 pressed a key during such a stretch)
  # $capFrames (when above 0): give up after that many of the game's own frames and say not settled. A live match never holds one picture for 60 polls in a row (a shimmer, a cloud), so a settle that waited for it never ended: the 20,000-frame run of 2026-12-21 waited 17,500 frames at the first screen of the match and never pressed one key of the pattern.
  $f = Files; $idx = [Math]::Max(0, $f.Length - 1); $run = 0; $lastSig = ''; $startCount = Count
  while ($run -lt $frames) {
    Need-Alive 'while the screen was settling'
    if (Over-Time) { return $false }
    if ($capFrames -gt 0 -and ((Count) - $startCount) -gt $capFrames) { return $false }
    Pulse 'waiting for the screen to settle'
    $f = Files
    while ($idx -lt $f.Length - 1) { $sg = Sig $f[$idx]; if ($sg -eq $lastSig) { $run++ } else { $run = 1; $lastSig = $sg }; $idx++ }
    Start-Sleep -Milliseconds 500
  }
  return $true
}
# press one key and wait for the picture to change; sent again only while the picture has not changed at all, so a key that arrived is never sent twice
function Key([string]$name, [int]$times) {
  $before = Newest; $sent = 0
  while ($sent -lt $times) {
    Tap $name; $sent++
    $waited = 0
    while ($waited -lt 90) {
      Need-Alive "after the key $name"
      Start-Sleep -Seconds 1; $waited++
      if ((Newest) -ne $before) { Step "$name changed the picture (sent $sent time(s))"; return $true }
    }
  }
  Step "$name did NOT change the picture after $sent time(s)"
  return $false
}
function Moving { $f = Files; if ($f.Length -lt 12) { return $false }; $d = @{}; foreach ($x in $f[($f.Length - 8)..($f.Length - 2)]) { $d[(Sig $x)] = 1 }; return $d.Count -ge 5 }
# Player one's fixed key pattern is DATA (tools/first-run/key-pattern.json, tuned in the headless probe tools/first-run/pattern_probe.gd): ops over key names of the table above only (Vk refuses any other).
# {"say": text}: a step line; {"hold": [keys], "frames": n}: down, n pictures, up; {"tap": key}: two pictures down; {"wait": n}; {"repeat": n, "ops": [...]}. The intro is played once, the body once for each call.
$patternDoc = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'key-pattern.json') | ConvertFrom-Json
function Play-Ops($ops) {
  foreach ($o in $ops) {
    if ($o.PSObject.Properties.Name -contains 'say') { Step ([string]$o.say) }
    elseif ($o.PSObject.Properties.Name -contains 'hold') { foreach ($k in $o.hold) { Key-Down ([string]$k) }; Wait-Frames ([int]$o.frames); foreach ($k in $o.hold) { Key-Up ([string]$k) } }
    elseif ($o.PSObject.Properties.Name -contains 'tap') { Tap ([string]$o.tap) }
    elseif ($o.PSObject.Properties.Name -contains 'wait') { Wait-Frames ([int]$o.wait) }
    elseif ($o.PSObject.Properties.Name -contains 'repeat') { for ($i = 0; $i -lt [int]$o.repeat; $i++) { Play-Ops $o.ops } }
    else { throw 'an op of key-pattern.json is not one this reading knows' }
  }
}
$script:introDone = $false
function Pattern {
  if (-not $script:introDone) { $script:introDone = $true; Play-Ops $patternDoc.intro }
  Play-Ops $patternDoc.body
}

# The game's own "Report this" key (F9, docs/ui/lan-report.md: one press saves the match so far as a file in its own reports folder, on this PC, nothing is sent): pressed once at the end of the
# recording so the span's events can be READ from the saved match file (tools/flash/span_events.gd, Legal RL-463) and the program itself prints and changes nothing. The file is copied to the match folder
# next to the frames. Says only the NAMES of the files (the recorder's own names), never a path.
function Save-Report {
  Step 'Report this (F9, the game own key) saves the match so far as a file'
  Tap 'F9'; Wait-Frames 90
  $dest = Join-Path $Out 'match'
  New-Item -ItemType Directory -Force -Path $dest | Out-Null
  $found = @(Get-ChildItem -LiteralPath $userdata -Recurse -Filter 'solo-*.json' -ErrorAction SilentlyContinue)
  foreach ($x in $found) { Copy-Item -LiteralPath $x.FullName -Destination $dest }
  Write-Host ("saved match files: " + $found.Count + $(if ($found.Count) { ' (' + (($found | ForEach-Object { $_.Name }) -join ', ') + ')' } else { '' }))
}

$log = Join-Path $Out 'game.txt'; $err = Join-Path $Out 'game-err.txt'
$userdata = Join-Path $Out 'userdata'
New-Item -ItemType Directory -Force -Path $userdata | Out-Null
# the program starts as a first start does (new game folders), with the movie writer on and the window the size asked
$env:APPDATA = $userdata; $env:LOCALAPPDATA = $userdata
$args2 = @('--rendering-driver', 'opengl3_angle', '--audio-driver', 'Dummy', '--resolution', $Size, '--write-movie', (Join-Path $pics 'frame.png'), '--fixed-fps', '60')
$p = Start-Process -FilePath $Exe -ArgumentList $args2 -PassThru -RedirectStandardOutput $log -RedirectStandardError $err
Write-Host "the program started (process $($p.Id)); the movie writer is asked for ${Size}"
$exit = 0
try {
  if (-not (Settle 120)) { throw 'no screen ever held still: there was no first screen to answer' }
  $menu = (Count) - 2
  Step 'the first screen held still (the list of modes)'
  $said = Select-String -LiteralPath $log -Pattern 'Movie Maker mode enabled' -SimpleMatch -ErrorAction SilentlyContinue | Select-Object -First 1
  Write-Host ("the program's own line: " + $(if ($said) { $said.Line } else { 'none (no "Movie Maker mode enabled" line)' }))
  # Probe round 4 (the screen after "I understand, start" was a still picture that Escape did not move, and Enter sent back to the first screen): the game's own code says the warning's buttons
  # take focus first (Up and Down scroll the text when it does not fit, as it does at this size; Left and Right move between the buttons; Enter on no focus only sets it), so the keys that start
  # a match differ from the Linux kit's at its bigger window. Three key sequences are tried, one after another, each from the first screen, and each is said with the numbers of what it did.
  $variants = @(@('LEFT', 'ENTER'), @('ENTER', 'ENTER'), @('UP', 'UP', 'ENTER'))   # Left then Enter started the match in probe round 5; the other two are kept in case a different window size wants them
  $matchOn = $false
  $menu = 0; $warning = 0; $pressed = 0
  for ($vi = 0; $vi -lt $variants.Count -and -not $matchOn; $vi++) {
    $seq = $variants[$vi]
    Step "attempt $($vi + 1): the keys $($seq -join ', ') on the warning"
    if ($vi -gt 0) {
      # back to the first screen: in probe round 4 Enter on the still picture did that
      [void](Key 'ENTER' 1)
      [void](Settle 120)
    }
    if (-not (Key 'ENTER' 4)) { throw 'the list of modes never answered a key: it is not the list, or the keys do not reach the game' }
    [void](Settle 90 900)
    $warning = (Count) - 2
    Step 'Against the computer chosen: the setup screen with the flashing warning'
    for ($ki = 0; $ki -lt $seq.Count; $ki++) {
      if ($ki -eq $seq.Count - 1) { $pressed = Count }
      [void](Key $seq[$ki] 1)
      [void](Settle 60 600)
    }
    [void](Settle 90 600)
    if (Moving) { $matchOn = $true; Step 'the match is moving with no card to close'; break }
    [void](Key 'ESC' 1)
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 45) { Need-Alive 'before the match moved'; if (Moving) { $matchOn = $true; break }; Pulse 'waiting for the match to move'; Start-Sleep -Seconds 1 }
    if ($matchOn) { Step 'the match is moving after the card was closed'; break }
    Step "attempt $($vi + 1): the match did not move"
    if (Over-Time) { throw 'the time limit was reached' }
  }
  if (-not $matchOn) {
    $f = Files; $last = @(); if ($f.Length -ge 8) { $last = $f[($f.Length - 8)..($f.Length - 2)] }
    $d = @{}; foreach ($x in $last) { $d[(Sig $x)] = 1 }
    Write-Host "no key sequence started a match that moves: frames $(Count), $($d.Count) different pictures among the last 7. The program's own last lines:"
    foreach ($lf in @($log, $err)) { if (Test-Path -LiteralPath $lf) { Get-Content -LiteralPath $lf -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "    | $_" } } }
    throw 'the match did not start to move'
  }
  $from = Count
  Step 'the match is moving; the pattern begins'
  while ((Count) -lt ($from + $Frames + 1)) { Need-Alive 'during the recording'; if (Over-Time) { throw 'the time limit was reached before the frames were recorded' }; Pattern }
  Save-Report
  Step 'the match frames are recorded'
  $clip = [ordered]@{ scenario = 'windows-program-match-1'; reduced = $true; fps = 60; menuFrame = $menu; warningFrame = $warning; pressedAt = $pressed; matchFrom = $from }
  ($clip | ConvertTo-Json -Compress) | Set-Content -LiteralPath (Join-Path $pics 'clip.json') -Encoding ascii
} catch {
  Write-Host "FAILED: $($_.Exception.Message)"
  $exit = 1
} finally {
  # only the process this script started, by its own id
  try { $p.Refresh(); if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } } catch { }
}
$secs = [int]((Get-Date) - $started).TotalSeconds
$n = Count
Write-Host "frames written: $n in $secs seconds ($([math]::Round($n / [math]::Max(1, $secs), 2)) a second)"
exit $exit
