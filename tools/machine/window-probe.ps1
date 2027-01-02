# The Windows half of the guarded window launcher (Tools, 2026-12-21; Orb's decision of the same day, docs/tools/window-launcher.md).
# Used only by tools/machine/window-guard.mjs, which holds the lock, checks the PC is idle and judges the proof. Read-only subcommands:
#   gpu          the 3D engine's use by every process, as JSON (what Orb's own programs are asking of the card)
#   foreground   the window in front: its process, rectangle, whether it covers a whole monitor
#   monitors     each monitor's bounds
# and the one that runs a program:
#   run -Spec <spec.json>
#     Makes a NEW, HIDDEN desktop of this session (a desktop object that is never switched to: nothing on it is ever drawn to the screen and nothing on it can take focus or input), starts the program ON IT
#     at below-normal priority inside a job object that ends the whole tree when this script ends, and watches it: the time limit, Orb starting something (the card busy with another program, or any
#     program in front covering a whole monitor), and the proof (the foreground window before, every change of it during, and after; every window of the program, and on which desktop; no window of
#     it on the desktop Orb sees). It never starts the program on the visible desktop: if the hidden one cannot be made, it refuses.
#   Exit 0 and one JSON line "RESULT {...}" last on stdout; the program's own output goes to the log file the spec names.
param(
  [Parameter(Position = 0, Mandatory = $true)][ValidateSet('gpu', 'foreground', 'monitors', 'run', 'selftest-parse', 'selftest-ours', 'selftest-ident')][string]$Cmd,
  [string]$Spec = ''
)
$ErrorActionPreference = 'Stop'
# No window's title is read or written: it can hold something private. UTF-8 out all the same, for names: the console's code page turns a curly quote into a straight one, which broke the JSON (2026-12-25).
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class WinProbe {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] public struct STARTUPINFO {
    public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
    public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
    public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
  }
  [StructLayout(LayoutKind.Sequential)] public struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
  [StructLayout(LayoutKind.Sequential)] public struct JOBOBJECT_BASIC_LIMIT_INFORMATION {
    public long PerProcessUserTimeLimit, PerJobUserTimeLimit; public int LimitFlags; public UIntPtr MinimumWorkingSetSize, MaximumWorkingSetSize;
    public int ActiveProcessLimit; public UIntPtr Affinity; public int PriorityClass, SchedulingClass;
  }
  [StructLayout(LayoutKind.Sequential)] public struct IO_COUNTERS { public ulong a, b, c, d, e, f; }
  [StructLayout(LayoutKind.Sequential)] public struct JOBOBJECT_EXTENDED_LIMIT_INFORMATION {
    public JOBOBJECT_BASIC_LIMIT_INFORMATION Basic; public IO_COUNTERS Io; public UIntPtr ProcessMemoryLimit, JobMemoryLimit, PeakProcessMemoryUsed, PeakJobMemoryUsed;
  }
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  delegate void WinEventProc(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time);

  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", EntryPoint = "GetWindowLongW")] static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumDesktopWindows(IntPtr d, EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateDesktopW(string name, IntPtr dev, IntPtr dm, int flags, uint access, IntPtr sa);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr d);
  [DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr mod, WinEventProc proc, uint pid, uint thread, uint flags);
  [DllImport("user32.dll")] static extern bool UnhookWinEvent(IntPtr h);
  [DllImport("user32.dll")] static extern int GetMessage(out MSG m, IntPtr h, uint a, uint b);
  [DllImport("user32.dll")] static extern bool PostThreadMessage(uint t, uint msg, IntPtr w, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct MSG { public IntPtr hwnd; public uint message; public IntPtr wParam, lParam; public uint time; public int x, y; }
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateProcessW(string app, StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags, IntPtr env, string cwd, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h, uint ms);
  [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr h, out uint code);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateJobObjectW(IntPtr sa, string name);
  [DllImport("kernel32.dll")] static extern bool SetInformationJobObject(IntPtr job, int cls, ref JOBOBJECT_EXTENDED_LIMIT_INFORMATION info, int len);
  [DllImport("kernel32.dll")] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr proc);
  [DllImport("kernel32.dll")] static extern bool TerminateJobObject(IntPtr job, uint code);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool QueryInformationJobObject(IntPtr job, int cls, IntPtr info, int len, IntPtr retLen);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();

  [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
  [DllImport("kernel32.dll")] static extern bool IsProcessInJob(IntPtr proc, IntPtr job, out bool result);
  [DllImport("kernel32.dll")] static extern bool GetProcessTimes(IntPtr h, out long created, out long exited, out long kernel, out long user);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool QueryFullProcessImageNameW(IntPtr h, uint flags, StringBuilder name, ref int size);
  public class Who { public long created; public int inJob = -1; public string exe = ""; }
  // the process itself, not only its number: when it started, whether it is in the job, its program's name (never a window's title). created 0: it could not be opened
  public static Who Identify(uint pid, IntPtr job) {
    var w = new Who();
    IntPtr h = pid == 0 ? IntPtr.Zero : OpenProcess(0x1000, false, pid);   // PROCESS_QUERY_LIMITED_INFORMATION
    if (h == IntPtr.Zero) return w;
    try {
      long c, e, k, u; if (GetProcessTimes(h, out c, out e, out k, out u)) w.created = c;
      bool b; if (job != IntPtr.Zero && IsProcessInJob(h, job, out b)) w.inJob = b ? 1 : 0;
      var sb = new StringBuilder(1024); int n = sb.Capacity;
      if (QueryFullProcessImageNameW(h, 0, sb, ref n)) w.exe = System.IO.Path.GetFileNameWithoutExtension(sb.ToString());
    } catch { } finally { CloseHandle(h); }
    return w;
  }

  public static IntPtr Foreground() { return GetForegroundWindow(); }
  public static uint PidOf(IntPtr h) { uint p; GetWindowThreadProcessId(h, out p); return p; }
  public static int[] Rect(IntPtr h) { RECT r; if (!GetWindowRect(h, out r)) return new int[] { 0, 0, 0, 0 }; return new int[] { r.Left, r.Top, r.Right, r.Bottom }; }
  public static bool Visible(IntPtr h) { return IsWindowVisible(h); }
  public static int ExStyle(IntPtr h) { return GetWindowLong(h, -20); }
  public static int Style(IntPtr h) { return GetWindowLong(h, -16); }

  // every top-level window of the desktop the caller is attached to (desktop 0), or of the named desktop handle
  public static List<IntPtr> Windows(IntPtr desktop) {
    var list = new List<IntPtr>();
    EnumProc p = delegate (IntPtr h, IntPtr l) { list.Add(h); return true; };
    if (desktop == IntPtr.Zero) EnumWindows(p, IntPtr.Zero); else EnumDesktopWindows(desktop, p, IntPtr.Zero);
    GC.KeepAlive(p);
    return list;
  }

  // 0xFF: every desktop right except SWITCHDESKTOP, so this process can never bring the desktop to the screen; plus the standard rights to delete it
  public static IntPtr MakeDesktop(string name) { return CreateDesktopW(name, IntPtr.Zero, IntPtr.Zero, 0, 0x000F00FFu, IntPtr.Zero); }
  public static int LastError() { return Marshal.GetLastWin32Error(); }
  public static void DropDesktop(IntPtr d) { CloseDesktop(d); }

  public static IntPtr MakeJob() {
    var job = CreateJobObjectW(IntPtr.Zero, null);
    var info = new JOBOBJECT_EXTENDED_LIMIT_INFORMATION();
    info.Basic.LimitFlags = 0x2000;   // JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE: the tree ends when this script ends, however it ends
    SetInformationJobObject(job, 9, ref info, Marshal.SizeOf(typeof(JOBOBJECT_EXTENDED_LIMIT_INFORMATION)));
    return job;
  }
  public static void KillJob(IntPtr job) { TerminateJobObject(job, 1); }
  // the processes in the job now: the program and everything it started, whether or not its parent still runs (class 3, JobObjectBasicProcessIdList: two counts, then the ids). null: it would not say
  public static int[] JobPids(IntPtr job) {
    int size = 8 + 4096 * IntPtr.Size;
    IntPtr buf = Marshal.AllocHGlobal(size);
    try {
      if (!QueryInformationJobObject(job, 3, buf, size, IntPtr.Zero)) return null;
      var ids = new int[Marshal.ReadInt32(buf, 4)];
      for (int i = 0; i < ids.Length; i++) ids[i] = (int)Marshal.ReadIntPtr(buf, 8 + i * IntPtr.Size).ToInt64();
      return ids;
    } finally { Marshal.FreeHGlobal(buf); }
  }

  // the program, started ON THE NAMED DESKTOP (lpDesktop; never null), no console window, below-normal priority, in the job
  public static int Start(string commandLine, string cwd, string desktopName, IntPtr job, out IntPtr hProcess) {
    var si = new STARTUPINFO();
    si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
    if (String.IsNullOrEmpty(desktopName)) throw new Exception("no desktop named: refusing to start a program on the visible desktop");
    si.lpDesktop = "WinSta0\\" + desktopName;
    PROCESS_INFORMATION pi;
    uint flags = 0x08000000u | 0x00004000u | 0x00000004u;   // CREATE_NO_WINDOW | BELOW_NORMAL_PRIORITY_CLASS | CREATE_SUSPENDED (so it is in the job before it runs a line)
    var sb = new StringBuilder(commandLine);
    SetErrorMode(0x0003);   // no crash box from what is started here, or from anything it starts (PowerShell's own mode shows one; a child inherits this)
    if (!CreateProcessW(null, sb, IntPtr.Zero, IntPtr.Zero, false, flags, IntPtr.Zero, cwd, ref si, out pi)) throw new Exception("CreateProcess failed: " + Marshal.GetLastWin32Error());
    if (!AssignProcessToJobObject(job, pi.hProcess)) { TerminateJobObject(job, 1); throw new Exception("the job object refused the process: " + Marshal.GetLastWin32Error()); }
    ResumeThread(pi.hThread);
    CloseHandle(pi.hThread);
    hProcess = pi.hProcess;
    return pi.dwProcessId;
  }
  [DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr h);
  [DllImport("kernel32.dll")] static extern uint SetErrorMode(uint mode);
  public static bool Exited(IntPtr hProcess, out uint code) { code = 0; if (WaitForSingleObject(hProcess, 0) == 0) { GetExitCodeProcess(hProcess, out code); return true; } return false; }

  // The foreground window's changes, exactly (the OS's own event, not a poll), each with the process identified as the event arrives
  public class Ev { public long ms, hwnd, pid, created; public int inJob; public string exe; }
  public static List<Ev> Events = new List<Ev>();
  static IntPtr watched = IntPtr.Zero;
  static IntPtr hook = IntPtr.Zero; static Thread th; static uint thId; static WinEventProc keep; static long t0;
  public static bool WatchForeground(IntPtr job) {
    watched = job;
    t0 = Environment.TickCount;
    var ready = new ManualResetEvent(false);
    th = new Thread(delegate () {
      thId = GetCurrentThreadId();
      keep = delegate (IntPtr hk, uint ev, IntPtr hwnd, int o, int c, uint t, uint tm) {
        uint pid; GetWindowThreadProcessId(hwnd, out pid);
        Who w = Identify(pid, watched);
        lock (Events) Events.Add(new Ev { ms = Environment.TickCount - t0, hwnd = hwnd.ToInt64(), pid = pid, created = w.created, inJob = w.inJob, exe = w.exe });
      };
      hook = SetWinEventHook(3, 3, IntPtr.Zero, keep, 0, 0, 0);   // EVENT_SYSTEM_FOREGROUND, out of context
      ready.Set();
      MSG m;
      while (GetMessage(out m, IntPtr.Zero, 0, 0) > 0) { }
      if (hook != IntPtr.Zero) UnhookWinEvent(hook);
    });
    th.IsBackground = true; th.SetApartmentState(ApartmentState.STA); th.Start();
    return ready.WaitOne(5000) && hook != IntPtr.Zero;   // false: the focus cannot be recorded, so a run could not prove it took none
  }
  public static void StopWatch() { if (thId != 0) PostThreadMessage(thId, 0x0012, IntPtr.Zero, IntPtr.Zero); if (th != null) th.Join(2000); }
  public static List<Ev> Snapshot() { lock (Events) return new List<Ev>(Events); }
}
'@

function Get-Foreground {
  $h = [WinProbe]::Foreground()
  if ($h -eq [IntPtr]::Zero) { return [ordered]@{ hwnd = 0; pid = 0; exe = ''; rect = @(0, 0, 0, 0); coversMonitor = $false } }
  $p = [WinProbe]::PidOf($h); $r = [WinProbe]::Rect($h)
  $exe = ''; try { $exe = (Get-Process -Id $p -ErrorAction Stop).ProcessName } catch { }
  # a game's full screen: the window is exactly a monitor and has no title bar (a maximized program has one, and its frame reaches a little past the monitor)
  $covers = $false
  $captioned = (([WinProbe]::Style($h) -band 0xC00000) -eq 0xC00000)
  foreach ($s in [System.Windows.Forms.Screen]::AllScreens) {
    $b = $s.Bounds
    if ($r[0] -le $b.X -and $r[1] -le $b.Y -and $r[2] -ge ($b.X + $b.Width) -and $r[3] -ge ($b.Y + $b.Height) -and -not $captioned) { $covers = $true }
  }
  [ordered]@{ hwnd = $h.ToInt64(); pid = [int]$p; exe = $exe; rect = $r; coversMonitor = $covers }
}
function Get-Monitors { @([System.Windows.Forms.Screen]::AllScreens | ForEach-Object { [ordered]@{ name = $_.DeviceName; x = $_.Bounds.X; y = $_.Bounds.Y; w = $_.Bounds.Width; h = $_.Bounds.Height } }) }
function Get-Gpu {
  $c = Get-Counter '\GPU Engine(*engtype_3D)\Utilization Percentage' -ErrorAction Stop
  $by = @{}
  foreach ($s in $c.CounterSamples) { if ($s.InstanceName -match '^pid_(\d+)_') { $k = [string]$Matches[1]; if (-not $by.ContainsKey($k)) { $by[$k] = 0.0 }; $by[$k] += [double]$s.CookedValue } }
  [ordered]@{ total = [math]::Round(($by.Values | Measure-Object -Sum).Sum, 1); byPid = $by }
}
# Why a foreground event's process is ours ('': it is not). The process itself, number and start time together, never the number alone: Windows hands an ended process's number to the next one, and a job full
# of short sleeps leaves a dead number every second (a good run ended on somebody else's window that way). Never by parent number either (2026-12-26).
function Get-Why($e, $job, $seen, $seenIds, [scriptblock]$isAlive) {
  if ($e.inJob -eq 1) { return 'in the job when it came to the front' }
  if ($e.created -ne 0 -and $seenIds.Contains("$($e.pid):$($e.created)")) { return 'the same process (number and start time) was seen in the job' }
  if ($e.created -ne 0 -and $e.inJob -eq 0) { return '' }
  # it could not be opened or asked: the number alone, as before, so the guard is no softer
  $id = [int]$e.pid
  if (($job -contains $id) -or ($seen.Contains($id) -and -not (& $isAlive $id))) { return 'it could not be identified, and its number was in the job' }
  ''
}
# One foreground change as it leaves this script. A program's name only for a process of ours; anything else is "another program" (what Orb has open is not recorded, 2027-01-01), with its pid, its start
# time and why it was judged not ours: enough to tell a number used again from a real one of ours.
function Format-Event($e, $job, $seen, $seenIds, [scriptblock]$isAlive) {
  $why = [string](Get-Why $e $job $seen $seenIds $isAlive); $ours = [bool]$why
  if (-not $ours) {
    $why = if ($e.created -eq 0) { 'it could not be identified, and its number is not one of ours that has ended' } elseif ($seen.Contains([int]$e.pid)) { 'its number was one of ours, its start time is not: the number was used again' } else { 'not in the job, and nothing of ours ever had its number' }
  }
  $started = if ($e.created -ne 0) { [DateTime]::FromFileTimeUtc($e.created).ToString('o') } else { '' }
  [ordered]@{ ms = $e.ms; hwnd = $e.hwnd; pid = $e.pid; started = $started; program = $(if ($ours) { [string]$e.exe } else { 'another program' }); ours = $ours; why = $why }
}
$alive = { param($i) [bool](Get-Process -Id $i -ErrorAction SilentlyContinue) }
function Quote-Arg([string]$a) { if ($a -match '^[A-Za-z0-9_./:=,@%+-]+$') { return $a }; '"' + ($a -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"' }

switch ($Cmd) {
  'gpu' { Get-Gpu | ConvertTo-Json -Compress -Depth 4; break }
  'foreground' { Get-Foreground | ConvertTo-Json -Compress; break }
  'monitors' { ConvertTo-Json -Compress -InputObject @(Get-Monitors); break }
  'selftest-parse' { ConvertTo-Json -Compress -InputObject @{ t = [string][char]0x201C + [char]0x201D + [char]0x00E9 }; break }   # a made-up title: what the self-test reads back
  'selftest-ours' {   # made-up numbers: {job, seen, alive, ask} in, one true or false per number asked
    $c = Get-Content -Raw -LiteralPath $Spec | ConvertFrom-Json
    $seen = New-Object 'System.Collections.Generic.HashSet[int]'; foreach ($i in $c.seen) { [void]$seen.Add([int]$i) }
    $up = @($c.alive | ForEach-Object { [int]$_ })
    $ids = New-Object 'System.Collections.Generic.HashSet[string]'; foreach ($i in $c.seenIds) { [void]$ids.Add([string]$i) }
    ConvertTo-Json -Compress -InputObject @($c.ask | ForEach-Object { [bool](Get-Why $_ @($c.job) $seen $ids { param($i) $up -contains $i }) })
    break
  }
  'selftest-ident' {   # real processes, no window anyone can see: one started in a job on a hidden desktop, and this script itself, outside it
    $desk = [WinProbe]::MakeDesktop('orbcap-ident-' + $PID)
    if ($desk -eq [IntPtr]::Zero) { exit 3 }
    $job = [WinProbe]::MakeJob(); $hp = [IntPtr]::Zero
    try {
      $child = [WinProbe]::Start('C:\Windows\System32\cmd.exe /c ping -n 4 127.0.0.1', 'C:\Windows', 'orbcap-ident-' + $PID, $job, [ref]$hp)
      $mine = [WinProbe]::Identify([uint32]$child, $job); $other = [WinProbe]::Identify([uint32]$PID, $job)
    } finally { [WinProbe]::KillJob($job); [WinProbe]::DropDesktop($desk) }
    $none = New-Object 'System.Collections.Generic.HashSet[int]'; $noIds = New-Object 'System.Collections.Generic.HashSet[string]'
    $seen = New-Object 'System.Collections.Generic.HashSet[int]'; [void]$seen.Add($PID)   # this script's number, as if one of ours had run under it and ended
    $ids = New-Object 'System.Collections.Generic.HashSet[string]'; [void]$ids.Add("${PID}:$($other.created - 1)")
    $dead = { param($i) $false }
    # the same two as they would leave a run: ours keeps its name, the other does not (its made-up name must not come out)
    $left = @(
      (Format-Event ([pscustomobject]@{ ms = 1; hwnd = 1; pid = $child; created = $mine.created; inJob = $mine.inJob; exe = $mine.exe }) @() $none $noIds $dead),
      (Format-Event ([pscustomobject]@{ ms = 2; hwnd = 2; pid = $PID; created = $other.created; inJob = $other.inJob; exe = 'made-up-foreign' }) @() $seen $ids $dead))
    [ordered]@{
      left = $left
      child = [ordered]@{ inJob = $mine.inJob; started = [bool]$mine.created; exe = $mine.exe; ours = [bool](Get-Why ([pscustomobject]@{ pid = $child; created = $mine.created; inJob = $mine.inJob }) @() $none $noIds $dead) }
      other = [ordered]@{ inJob = $other.inJob; started = [bool]$other.created; ours = [bool](Get-Why ([pscustomobject]@{ pid = $PID; created = $other.created; inJob = $other.inJob }) @() $seen $ids $dead) }
    } | ConvertTo-Json -Compress
    break
  }
  'run' {
    $cfg = Get-Content -Raw -LiteralPath $Spec | ConvertFrom-Json
    $limit = [int]$cfg.limitS
    $name = 'orbcap-' + $PID + '-' + (Get-Random -Maximum 99999)
    $desk = [WinProbe]::MakeDesktop($name)
    if ($desk -eq [IntPtr]::Zero) { 'RESULT ' + (@{ ok = $false; reason = 'no-hidden-desktop'; error = [WinProbe]::LastError() } | ConvertTo-Json -Compress); exit 3 }
    $job = [WinProbe]::MakeJob()
    $before = Get-Foreground
    # RL-469 (f): a run that cannot prove its window stays off every screen does not start, and one that stops proving it is stopped (below)
    if (-not [WinProbe]::WatchForeground($job)) { [WinProbe]::DropDesktop($desk); 'RESULT ' + (@{ ok = $false; reason = 'cannot-prove-focus'; error = 'the foreground-change event could not be hooked' } | ConvertTo-Json -Compress); exit 3 }
    $cmdline = (@($cfg.exe) + @($cfg.args) | ForEach-Object { Quote-Arg ([string]$_) }) -join ' '
    $hp = [IntPtr]::Zero
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $reason = 'exited'; $code = -1; $rootPid = 0
    $prio = ''; $own = @{}; $hidden = @(); $onInput = @(); $maxOther = 0.0; $busyRuns = 0; $fgFull = $null; $samples = 0; $nextGpu = 0; $tree = @(); $seen = New-Object 'System.Collections.Generic.HashSet[int]'
    $seenIds = New-Object 'System.Collections.Generic.HashSet[string]'
    function Add-Seen([int]$i) { [void]$seen.Add($i); $c = [WinProbe]::Identify([uint32]$i, $job).created; if ($c -ne 0) { [void]$seenIds.Add("${i}:$c") } }
    try {
      $rootPid = [WinProbe]::Start($cmdline, [string]$cfg.cwd, $name, $job, [ref]$hp)
      $tree = @($rootPid); Add-Seen $rootPid
      try { $prio = (Get-Process -Id $rootPid -ErrorAction Stop).PriorityClass.ToString() } catch { $prio = 'unknown' }
      while ($true) {
        [uint32]$ec = 0
        if ([WinProbe]::Exited($hp, [ref]$ec)) { $code = [int]$ec; $reason = 'exited'; break }
        if ($limit -gt 0 -and $sw.Elapsed.TotalSeconds -ge $limit) { $reason = 'time-limit'; break }
        $samples++
        # the windows: those on the hidden desktop, and any of the program's tree on the desktop Orb sees (there must be none). The tree is what the job holds.
        $ids = [WinProbe]::JobPids($job)
        if ($null -eq $ids) { $reason = 'cannot-prove-focus'; $err = 'the job would not say which processes are in it'; break }
        $tree = @($ids); foreach ($i in $tree) { Add-Seen $i }
        foreach ($w in [WinProbe]::Windows($desk)) {
          if ([WinProbe]::Visible($w)) { $r = [WinProbe]::Rect($w); $hidden += , @{ pid = [int][WinProbe]::PidOf($w); rect = $r; ex = [WinProbe]::ExStyle($w); t = [math]::Round($sw.Elapsed.TotalSeconds, 1) } }
        }
        foreach ($w in [WinProbe]::Windows([IntPtr]::Zero)) { $wp = [int][WinProbe]::PidOf($w); if ($tree -contains $wp) { $onInput += , @{ pid = $wp; rect = [WinProbe]::Rect($w); t = [math]::Round($sw.Elapsed.TotalSeconds, 1) } } }
        if ($onInput.Count -gt 0) { $reason = 'visible-window'; break }   # a window of the program on the desktop Orb sees: stop at once
        if ($sw.Elapsed.TotalSeconds -ge 0) { $evNow = [WinProbe]::Snapshot(); $took = @($evNow | Where-Object { Get-Why $_ $tree $seen $seenIds $alive }); if ($took.Count -gt 0) { $reason = 'took-focus'; break } }   # a window of the program became the foreground window: stop at once
        # Orb starting something: a program in front that covers a whole monitor (not ours), or the card busy with others
        $fg = Get-Foreground
        if ($fg.coversMonitor -and -not ($tree -contains $fg.pid) -and $fg.exe -notin @('explorer', 'SearchHost', 'ShellExperienceHost', 'LockApp')) { $fgFull = $fg; $reason = 'foreground-fullscreen'; break }
        if ($cfg.gpuStopPct -and $sw.Elapsed.TotalSeconds -ge $nextGpu) {
          $nextGpu = $sw.Elapsed.TotalSeconds + 3
          try {
            $g = Get-Gpu; $other = 0.0
            foreach ($k in $g.byPid.Keys) { if (-not ($tree -contains [int]$k)) { $other += [double]$g.byPid[$k] } }
            if ($other -gt $maxOther) { $maxOther = $other }
            if ($other -gt [double]$cfg.gpuStopPct) { $busyRuns++ } else { $busyRuns = 0 }
            if ($busyRuns -ge 2) { $reason = 'gpu-busy'; break }
          } catch { }
        }
        Start-Sleep -Milliseconds 250
      }
    } catch {
      $reason = 'error'; $err = $_.Exception.Message + ' [cmd ' + $cmdline + '] [cwd ' + [string]$cfg.cwd + '] [desktop ' + $name + ']'
    } finally {
      [WinProbe]::KillJob($job)
      Start-Sleep -Milliseconds 300
      [WinProbe]::StopWatch()
      $after = Get-Foreground
      $ev = [WinProbe]::Snapshot()
      [WinProbe]::DropDesktop($desk)
    }
    # the job is closed: ours are those that were in it when they came to the front, or were seen in it (the same process)
    $fgEvents = @($ev | ForEach-Object { Format-Event $_ @() $seen $seenIds $alive })
    $own = @($fgEvents | Where-Object { $_.ours })
    $res = [ordered]@{
      ok = ($reason -eq 'exited' -or $reason -eq 'time-limit'); reason = $reason; exitCode = $code; secs = [math]::Round($sw.Elapsed.TotalSeconds, 1); pid = $rootPid; desktop = $name
      priority = $prio; monitors = @(Get-Monitors); before = $before; after = $after
      foregroundEvents = $fgEvents; foregroundOnProgram = $own.Count
      windowsOnHiddenDesktop = @($hidden | Select-Object -First 20); windowsOnVisibleDesktop = @($onInput | Select-Object -First 20)
      maxOtherGpuPct = [math]::Round($maxOther, 1); fgFullscreen = $fgFull; samples = $samples; inJob = $seen.Count
    }
    if ($err) { $res.error = $err }
    'RESULT ' + ($res | ConvertTo-Json -Compress -Depth 6)
    break
  }
}
