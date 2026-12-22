// Self-test of the friend's-program reading on a CI runner (Tools, 2026-12-20; docs/tools/friend-part2-plan.md; Legal RL-449's five conditions): the numbers it prints, and the workflow and the key script held to the conditions.
//   node tools/first-run/friend-program-read-selftest.mjs
// Nothing is started and no window is opened: the workflow and the script are READ as text, and the pack functions run on made-up packs.
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { tmpdir } from 'node:os';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { extraFileProblems, manifestOf, packListHash } from '../desktop-package.mjs';
import { LAN_KIT } from '../desktop-local-build.mjs';
import { addPrints, ANCHOR, MARK, PRINTS } from './diag-clock.mjs';
import { cellMeans, cellsCompare, measureFrame, stepFrames, warningEvidence } from './friend-program-read.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = join(HERE, '..', '..');
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const NL = String.fromCharCode(10);

// a made-up Godot pack (format 4): files = [[path, text]]
const makePack = (files) => {
  const u32 = (v) => { const b = Buffer.alloc(4); b.writeUInt32LE(v); return b; };
  const u64 = (v) => { const b = Buffer.alloc(8); b.writeBigUInt64LE(BigInt(v)); return b; };
  const header = Buffer.alloc(112);
  header.write('GDPC', 0, 'latin1'); header.writeUInt32LE(4, 4); header.writeUInt32LE(4, 8); header.writeUInt32LE(7, 12); header.writeUInt32LE(2, 16); header.writeUInt32LE(2, 20);
  const data = Buffer.concat(files.map(([, t]) => Buffer.from(t)));
  header.writeBigUInt64LE(112n, 24); header.writeBigUInt64LE(BigInt(112 + data.length), 32);
  let at = 0;
  const entry = ([p, t]) => { const name = Buffer.alloc(Math.ceil((Buffer.byteLength(p) + 1) / 4) * 4); name.write(p); const e = Buffer.concat([u32(name.length), name, u64(at), u64(Buffer.byteLength(t)), Buffer.alloc(16), u32(0)]); at += Buffer.byteLength(t); return e; };
  return Buffer.concat([header, data, u32(files.length), ...files.map(entry)]);
};
const inExe = (pack) => { const n = Buffer.alloc(8); n.writeBigUInt64LE(BigInt(pack.length)); return Buffer.concat([Buffer.from('MZ'), Buffer.alloc(40), pack, n, Buffer.from('GDPC')]); };

// ---- the pack's file-list hash (RL-449 (5)) ----
{
  const a = [['ui/data/features.json', '{"lock_reduce_flashing":true}'], ['sim/core/rng.gd', 'extends RefCounted'], ['audio/sfx/hit.wav', 'RIFF']];
  const h = packListHash(makePack(a));
  check('the file-list hash is the same for the program and for its bare pack, and in any order of the files', h.count === 3 && packListHash(inExe(makePack(a))).list === h.list && packListHash(makePack([a[2], a[0], a[1]])).list === h.list && packListHash(makePack([a[2], a[0], a[1]])).content === h.content);
  check('a renamed file, a changed size, a missing file each change the list hash; a changed byte at the same size changes only the content hash', packListHash(makePack([['ui/data/other.json', a[0][1]], a[1], a[2]])).list !== h.list && packListHash(makePack([[a[0][0], a[0][1] + ' '], a[1], a[2]])).list !== h.list && packListHash(makePack([a[0], a[1]])).list !== h.list
    && (() => { const x = packListHash(makePack([[a[0][0], a[0][1].replace('true', 'fals')], a[1], a[2]])); return x.list === h.list && x.content !== h.content; })());
  check('a file that is not a pack is refused', (() => { try { packListHash(Buffer.from('not a pack at all, not even a little bit of one, no GDPC here')); return false; } catch { return true; } })());
  const tmp = mkdtempSync(join(tmpdir(), 'fpr-'));
  try {
    const exe = join(tmp, 'p.exe');
    writeFileSync(exe, inExe(makePack(a)));
    const run = (...x) => spawnSync(process.execPath, [join(HERE, 'friend-program-read.mjs'), 'packhash', exe, ...x], { encoding: 'utf8' });
    const none = run(), same = run('--expect', h.list.toUpperCase()), wrong = run('--expect', 'a'.repeat(64));
    check('the command prints both hashes; with no expected hash it says NOT COMPARED and that the run is a probe', none.status === 0 && none.stdout.includes(`pack file list hash (3 files): ${h.list}`) && none.stdout.includes(`pack content hash: ${h.content}`) && /NOT COMPARED.*probe/.test(none.stdout));
    check('an expected hash that matches passes, and one that differs fails the run and voids the reading', same.status === 0 && /packed files match/.test(same.stdout) && wrong.status === 1 && /reading is void/.test(wrong.stdout));
  } finally { rmSync(tmp, { recursive: true, force: true }); }
}

// ---- the warning evidence and the picture's numbers (RL-449 (4)) ----
{
  const clip = { menuFrame: 40, warningFrame: 120, pressedAt: 400, matchFrom: 520 };
  check('the warning evidence: a warning that came after the list of modes, stood 30 frames or more, held still, and was pressed before the match, is ok and printed with its frame numbers', (() => { const w = warningEvidence(clip, 1); return w.ok && /warning frame 120/.test(w.line) && /pressed at frame 400/.test(w.line) && /match is read from frame 520/.test(w.line); })());
  check('the warning evidence: a warning that did not stand, did not hold still, came after the press, or whose frames are missing is a finding', [warningEvidence({ ...clip, pressedAt: 130 }, 1), warningEvidence(clip, 9), warningEvidence({ ...clip, warningFrame: 450 }, 1), warningEvidence({ ...clip, matchFrom: 300 }, 1), warningEvidence({ menuFrame: 1 }, 1), warningEvidence(clip, null), warningEvidence(null, 1)].every((w) => !w.ok && /^FINDING/.test(w.line)));
  const img = (w, h, f) => { const data = new Uint8Array(w * h * 4); for (let i = 0; i < w * h; i++) { const [r, g, b] = f(i); data[i * 4] = r; data[i * 4 + 1] = g; data[i * 4 + 2] = b; data[i * 4 + 3] = 255; } return { w, h, data }; };
  const flat = measureFrame(img(64, 36, () => [10, 10, 10])), busy = measureFrame(img(64, 36, (i) => [(i * 7) & 255, (i * 13) & 255, (i * 29) & 255]));
  check('the picture numbers: size, colours and mean brightness; a flat picture has one colour and a busy one many', flat.size === '64x36' && flat.colours === 1 && flat.mean === 10 && busy.colours > 50);
}

// ---- the workflow and the key script, held to RL-449's conditions ----
const wf = readFileSync(join(ROOT, '.github', 'workflows', 'friend-read-windows.yml'), 'utf8');
const code = wf.split(NL).filter((l) => !/^\s*#/.test(l)).join(NL);   // comments say what is forbidden; only the lines that run are held
const ps = readFileSync(join(HERE, 'runner-program-read.ps1'), 'utf8');
const psCode = ps.split(NL).filter((l) => !/^\s*#/.test(l)).join(NL);
{
  const runsOn = [...code.matchAll(/^\s*runs-on:\s*(.+?)\s*$/gm)].map((m) => m[1]);
  check('(1) one job, on a GitHub-hosted label (windows-2025) and never a self-hosted or other runner', runsOn.length === 1 && runsOn[0] === 'windows-2025' && !/self-hosted/i.test(code), runsOn.join());
  check('(1) the job proves the runner is hosted before anything is built (RUNNER_ENVIRONMENT = github-hosted, tested, not only GITHUB_ACTIONS), and the script refuses otherwise', /test "\$\{RUNNER_ENVIRONMENT\}" = "github-hosted"/.test(code) && /RUNNER_ENVIRONMENT -ne 'github-hosted'/.test(psCode) && /exit 3/.test(psCode) && code.indexOf('RUNNER_ENVIRONMENT') < code.indexOf('Install Godot'));
  check('the workflow starts by hand only: no push, pull request, schedule or other trigger', /^on:\s*\n\s+workflow_dispatch:/m.test(code) && !/^\s+(push|pull_request|pull_request_target|schedule|workflow_run|release|issues|issue_comment):/m.test(code));
  check('(2) no remote desktop, tmate, ssh, VNC, RDP or tunnel step, and no cache', !/tmate|upterm|\bsshd?\b|\bvnc\b|\brdp\b|remote[- ]desktop|anydesk|teamviewer|ngrok|cloudflared|tailscale|actions\/cache|restore-keys/i.test(code));
  const artifact = /uses: actions\/upload-artifact@[0-9a-f]{40}[\s\S]*?path: \|\n((?:\s+\$\{\{.*\n)+)/.exec(code);
  const paths = artifact ? artifact[1].split(NL).map((s) => s.trim()).filter(Boolean) : [];
  check("(2) only numbers and the program's own text lines are uploaded: no frames folder, picture, clip, sound, program or pack, and a day's keeping", paths.length >= 5 && paths.every((p) => /\/out\/[A-Za-z0-9_.\/-]+\.(md|txt|json)$/.test(p) && !/frames|\.png|\.exe|\.pck|\.webm|\.gif|\.wav|\.ogg/i.test(p)) && /retention-days: 1\b/.test(code), paths.join(' '));
  check('(2) every frame is deleted on the runner in a last step that runs always, and the step checks it is gone', /name: Every frame is deleted[\s\S]*?if: always\(\)[\s\S]*?rm -rf "\$\{RUNNER_TEMP:\?\}\/read\/frames"[\s\S]*?test ! -e/.test(code) && code.indexOf('Every frame is deleted') > code.indexOf('analyse-frames.js'));
  check('(2) no log line prints a picture: no cat, base64, xxd or od of a frame, and the frames folder is never zipped or copied', !/(cat|base64|xxd|od|zip|tar|7z|cp|mv|curl)\s[^\n|]*frames?\/?[^\n|]*\.png/.test(code) && !/(zip|tar|7z)\s[^\n]*read\/frames/.test(code) && !/\bcp\b[^\n]*read\/frames/.test(code));
  check('every action is pinned to a full commit, and the token has read-only contents', [...code.matchAll(/uses:\s*(\S+)/g)].every((m) => /@[0-9a-f]{40}$/.test(m[1])) && /permissions:\s*\n\s+contents: read/.test(code));
  check('(5) the pack hash is taken from the built program and compared with the input the friend build\'s record gives; without it the run says it is a probe', /packhash "\$\{exe\}" \$\{EXPECT:\+--expect "\$\{EXPECT\}"\}/.test(code) && /expect_pack_hash:/.test(code) && /A PROBE, not the G21 reading/.test(code));
  const verdict = code.slice(code.indexOf('name: The verdict'));
  check('(RL-489) the last step turns the run red unless the analyser ended 0 (PASS), whether or not a hash was given, and it is not continue-on-error', code.indexOf('name: The verdict') > code.indexOf('name: Keep the numbers') && /if: \$\{\{ !cancelled\(\) \}\}/.test(verdict) && /\[ "\$\{ANALYSER:-none\}" != "0" \]; then[^\n]*exit 1; fi/.test(verdict) && !/continue-on-error/.test(code) && /echo "ANALYSER=\$\{code\}" >> "\$GITHUB_ENV"/.test(code));
  check('(RL-463) a compared run is red when the span is not whole, and a run with no hash is named a probe in the run list', /\[ -n "\$\{EXPECT\}" \] && \[ "\$\{SPAN:-none\}" != "0" \]; then[^\n]*exit 1; fi/.test(verdict) && /echo "SPAN=\$\{code\}" >> "\$GITHUB_ENV"/.test(code) && /^run-name: .*PROBE/m.test(code));
  check('(5) the record names the runner image and the renderer, and the program\'s checksum', /ImageOS/.test(code) && /ImageVersion/.test(code) && /renderer/.test(code) && /program\.sha256/.test(code));
  check('(4) the warning evidence and the picture check are printed (motion, then the picture check), before the analyser reads anything', code.indexOf('friend-program-read.mjs picture') > 0 && code.indexOf('friend-program-read.mjs picture') < code.indexOf('analyse-frames.js') && code.indexOf('motion.mjs') < code.indexOf('analyse-frames.js'));
  check('the program that is read is the one this job exported, in the friend\'s state, from a commit on main', /friend-state\.mjs apply/.test(code) && /compare\/main/.test(code) && /--export-release "Windows Desktop"/.test(code) && /friend-state\.mjs read/.test(code));
  check('the inputs are checked to be plain numbers or a hash before they reach a command, and are passed as environment, not into the script text', /grep -Eq '\^\[0-9\]\{2,6\}\$'/.test(code) && !/\$\{\{\s*inputs\.(frames|size|expect_pack_hash)\s*\}\}[^\n]*(run|\|)/.test(code.replace(/^\s+(FRAMES|SIZE|EXPECT): .*$/gm, '')));
}
{
  check('the Report this key (F9) is pressed once, after the frames are recorded, copies only the recorder\'s own match files (solo-*.json) to the match folder and says their names, not paths; the workflow replays the file with span_events.gd and keeps its numbers', (psCode.match(/Tap 'F9'/g) || []).length === 1 && /Save-Report\r?\n\s*Step 'the match frames are recorded'/.test(psCode) && /-Filter 'solo-\*\.json'/.test(psCode) && /\$_\.Name \}\) -join/.test(psCode) && /span_events\.gd -- --file=/.test(code) && /out\/span\.txt/.test(code)  && /read\/match\/solo-\*\.json/.test(code));
}
{   // 2026-12-21: the key pattern is data; what it may press and what the driver does with a long run
  const doc = JSON.parse(readFileSync(join(HERE, 'key-pattern.json'), 'utf8'));
  const tableKeys = new Set([...(/\$KEYS = @\{([^}]*)\}/.exec(psCode)?.[1] || '').matchAll(/(\w+)\s*=\s*0x/g)].map((m) => m[1]));
  const used = new Set(); const bad = [];
  const walk = (ops) => { for (const o of ops) { const k = Object.keys(o); if (o.hold) o.hold.forEach((x) => used.add(x)); if (o.tap) used.add(o.tap); if (o.ops) walk(o.ops); if (!k.some((x) => ['say', 'hold', 'tap', 'wait', 'repeat'].includes(x))) bad.push(JSON.stringify(o)); if (o.hold && !(Number.isInteger(o.frames) && o.frames > 0)) bad.push('hold without frames'); } };
  walk(doc.intro || []); walk(doc.body || []);
  check('the key pattern (key-pattern.json) presses only keys of the driver\'s table, never F9, with only ops the driver knows', [...used].every((k) => tableKeys.has(k)) && !used.has('F9') && !used.has('ENTER') && !used.has('ESC') && bad.length === 0, JSON.stringify({ used: [...used], bad }));
  {   // the timeline the probe plays is the pattern's own (pattern-timeline.mjs), balanced and in order
    const { expand, timeline, keysUsed, CODES } = await import('./pattern-timeline.mjs');
    const tl = timeline(expand(doc), 60);
    const open = new Map(); let ordered = true, balanced = true, last = 0;
    for (const e of tl.events) { if (e.tick < last) ordered = false; last = e.tick; if (e.down) { if (open.has(e.code)) balanced = false; open.set(e.code, true); } else { if (!open.has(e.code)) balanced = false; open.delete(e.code); } }
    check('the pattern\'s timeline (what the probe plays) is in order, every key down has its up, every key has a code, and it covers a span of 18,000 ticks in its rounds', ordered && balanced && open.size === 0 && [...keysUsed(doc.body)].every((k) => CODES[k]) && tl.ticks >= 18000, JSON.stringify({ ordered, balanced, open: open.size, ticks: tl.ticks }));
  }
  check('the pattern reaches the Pile-On moments: lights, a heavy and the down strike, a held arrow (the charge), Q with the arrow (the beam)', ['J', 'K', 'DOWN', 'LEFT', 'A', 'Q'].every((k) => used.has(k)) && !used.has('RIGHT') && !used.has('D'));   // to the left, where the town is: flying right met no building for 11,000 ticks (probe 2026-12-21)
  check('a long run says how much disk it has before it starts (a span of 20,000 pictures is about 5 GB)', /disk: \{0:N1\} GB free/.test(psCode));
  check('the pattern is read from its own folder and played op by op (intro once, body each call)', /Join-Path \$PSScriptRoot 'key-pattern\.json'/.test(psCode) && /function Play-Ops/.test(psCode) && /introDone/.test(psCode));
}
{
  const table = /\$KEYS = @\{([^}]*)\}/.exec(psCode);
  const keys = table ? [...table[1].matchAll(/(\w+)\s*=\s*0x([0-9A-Fa-f]+)/g)].map((m) => `${m[1]}=${m[2].toUpperCase()}`).sort() : [];
  check('(3) the keys it may press are exactly the ordinary ones: Enter, Escape, the four arrows, W A S D, Space, J K L E Q, and F9 (the game own Report this key, pressed once at the end so the saved match file can be read; with their real virtual-key codes)', keys.join() === ['A=41', 'D=44', 'DOWN=28', 'E=45', 'ENTER=0D', 'ESC=1B', 'F9=78', 'J=4A', 'K=4B', 'L=4C', 'LEFT=25', 'Q=51', 'RIGHT=27', 'S=53', 'SPACE=20', 'UP=26', 'W=57'].join(), keys.join());
  check('the script presses only through its own key table, only after focusing its own process, and the window is the one of the process it started', /function Vk[\s\S]*?not one of the ordinary keys/.test(psCode) && /keybd_event\(\(Vk \$name\)/.test(psCode) && (psCode.match(/keybd_event/g) || []).length === 3 && /\$script:p\.MainWindowHandle/.test(psCode) && /\$p = Start-Process -FilePath \$Exe/.test(psCode));
  check('it stops only the process it started, by its id, and uses no SendKeys, no taskkill, no process by name and no other window', /Stop-Process -Id \$p\.Id -Force/.test(psCode) && !/SendKeys|taskkill|Get-Process -Name|Stop-Process -Name|FindWindow|EnumWindows|SetWindowPos|MoveWindow|CloseWindow|SendMessage|PostMessage/i.test(psCode) && (psCode.match(/GetForegroundWindow/g) || []).length === 2 && /function ForegroundInfo \{[\s\S]*?GetForegroundWindow\(\)[\s\S]*?\n\}/.test(psCode) && (psCode.match(/\[RunnerRead\]::SetForegroundWindow\(\$h\)/g) || []).length === 1 && (psCode.match(/Stop-Process/g) || []).length === 1);
  check('it opens no network connection and runs nothing but the one program it is given', !/Invoke-WebRequest|Invoke-RestMethod|Net\.WebClient|curl|Start-BitsTransfer|Invoke-Expression|\biex\b|New-PSSession|Enter-PSSession/i.test(psCode) && (psCode.match(/Start-Process/g) || []).length === 1);
  check('the program is started as a first start, with the movie writer on, the window size asked, no sound, and nothing that skips the warning', /--write-movie/.test(psCode) && /--resolution', \$Size/.test(psCode) && /--audio-driver', 'Dummy'/.test(psCode) && !/--skip|--bench|--frames=|dev[_-]?key|capture[_-]?hook/i.test(psCode));
}
// (3) the key script is in no package or kit that is sent to anyone
{
  const names = ['runner-program-read.ps1', 'window.ps1'];
  const bad = [];
  for (const platform of ['windows', 'macos', 'linux']) for (const n of names) {
    if (manifestOf(platform, true).includes(n) || manifestOf(platform, false).includes(n)) bad.push(`${platform} manifest holds ${n}`);
    if (!extraFileProblems(platform, [n, `tools/first-run/${n}`]).length) bad.push(`${platform} package would accept ${n}`);
    if (extraFileProblems(platform, [n]).length !== 1) bad.push(`${platform}: ${n} is not refused`);
  }
  for (const n of names) if (LAN_KIT.includes(n)) bad.push(`the network kit holds ${n}`);
  check('(3) no package manifest holds a key-pressing script, and a package carrying one is refused, for Windows, a Mac and Linux; the network kit does not hold one', bad.length === 0, bad.join('; '));
  // nothing in tools/ that builds a package or a kit names the scripts: only the first-run click (Orb's own) names window.ps1, and only this reading names its own script
  const walk = (d, out = []) => { for (const e of readdirSync(d)) { if (e === 'node_modules' || e.startsWith('.')) continue; const p = join(d, e); statSync(p).isDirectory() ? walk(p, out) : /\.(mjs|js|cjs|sh|ps1|cmd|yml|json)$/.test(e) && out.push(p); } return out; };
  const hits = { 'runner-program-read': [], 'window.ps1': [] };
  for (const f of walk(join(ROOT, 'tools')).concat(walk(join(ROOT, '.github')))) {
    const t = readFileSync(f, 'utf8'), r = relative(ROOT, f).split('\\').join('/');
    for (const k of Object.keys(hits)) if (t.includes(k)) hits[k].push(r);
  }
  const okRunner = ['.github/workflows/friend-read-windows.yml', 'tools/first-run/friend-program-read-selftest.mjs', 'tools/first-run/friend-program-read.mjs', 'tools/first-run/runner-program-read.ps1'];
  const okWindow = ['tools/first-run/first-run-selftest.mjs', 'tools/first-run/first-run.mjs', 'tools/first-run/window.ps1', 'tools/first-run/friend-program-read-selftest.mjs'];
  check("(3) only the reading's own files name the runner script, and only the first-run click (which makes Orb's own build, never a friend's) names window.ps1", hits['runner-program-read'].every((f) => okRunner.includes(f)) && hits['window.ps1'].every((f) => okWindow.includes(f)), JSON.stringify(hits));
}
check("a run of the checks on empty input is not a failure: every printf piped to grep ends in a newline (an empty --expect input has no line for grep -q to match, which stopped the first probe)", [...code.matchAll(/printf '([^']*)' "[^"]*" \| grep/g)].length >= 3 && [...code.matchAll(/printf '([^']*)' "[^"]*" \| grep/g)].every((m) => m[1] === '%s\\n'), JSON.stringify([...code.matchAll(/printf '([^']*)'/g)].map((m) => m[1])));
{
  // PowerShell variable names are NOT case-sensitive: a variable the script assigns must not share a name with one of its parameters (-Frames and $frames were one, and clobbered the number asked)
  const head = /param\(([\s\S]*?)\n\)/.exec(ps), params = head ? [...head[1].matchAll(/\$(\w+)/g)].map((m) => m[1].toLowerCase()) : [];
  const assigned = [...psCode.matchAll(/^\s*\$(?:script:)?(\w+)\s*(?:=|\+=)/gm)].map((m) => m[1].toLowerCase());
  const clash = params.filter((p) => assigned.includes(p));
  check('the script assigns no variable that shares a name (in any letter case) with one of its parameters', params.length >= 5 && clash.length === 0, clash.join());
}
check('a hung program cannot run for hours: the driver step has its own time limit (at most five hours: a 20,000-frame span is about 85 minutes of play, the 45,000-frame backstop about 3 hours), the script a total limit passed in and capped at 15,000 seconds, a wait for the match to start with a diagnosis, and a pulse line every minute', (() => { const m = /name: The program is started[^\n]*\n\s+timeout-minutes: (\d+)/.exec(code); return m && Number(m[1]) <= 300; })() && /-MaxSeconds \(\[int\]\[Math\]::Min\((\d+),/.test(code) && Number(/-MaxSeconds \(\[int\]\[Math\]::Min\((\d+),/.exec(code)[1]) <= 15000 && /\$MoveWait/.test(psCode) && /function Pulse/.test(psCode) && /Pulse 'waiting for the match to move'/.test(psCode) && /Get-Content -LiteralPath \$lf -Tail 15/.test(psCode));
check("a stuck screen is measured, not guessed: steps.txt's frame numbers are read, the workflow prints numbers for them before the motion check", JSON.stringify(stepFrames('    step: ESC changed the picture (sent 1 time(s)) (frame 471, second 164)\nnot a step line\n    step: the first screen held still (the list of modes) (frame 343, second 77)')) === '[{"what":"ESC changed the picture (sent 1 time(s))","frame":471},{"what":"the first screen held still (the list of modes)","frame":343}]' && code.indexOf('friend-program-read.mjs steps') > 0 && code.indexOf('friend-program-read.mjs steps') < code.indexOf('motion.mjs'));
check('two pictures are compared as cell numbers: the same picture differs nowhere, the same one dimmed to 70 per cent reads 0.7 as bright, and a different picture differs in many cells', (() => { const img = (w, h, f) => { const data = new Uint8Array(w * h * 4); for (let i = 0; i < w * h; i++) { const v = f(i % w, Math.floor(i / w)); data[i * 4] = v; data[i * 4 + 1] = v; data[i * 4 + 2] = v; data[i * 4 + 3] = 255; } return { w, h, data }; }; const A = cellMeans(img(160, 90, (x, y) => 40 + (x > 80 ? 100 : 0))), D = cellMeans(img(160, 90, (x, y) => 0.7 * (40 + (x > 80 ? 100 : 0)))), O = cellMeans(img(160, 90, (x, y) => (y > 45 ? 200 : 20))); const same = cellsCompare(A, A), dim = cellsCompare(A, D), other = cellsCompare(A, O); return A.length === 144 && same.changed === 0 && same.median === 1 && dim.median === 0.7 && other.changed > 30; })());
check('the key attempts: three sequences are tried from the first screen (Left Enter, Enter Enter, Up Up Enter), a match that moves with no card is not given an Escape, and the job clock and the key table are each assigned once (the same name used twice is how a PowerShell script loses its clock)', /\$variants = @\(@\('LEFT', 'ENTER'\), @\('ENTER', 'ENTER'\), @\('UP', 'UP', 'ENTER'\)\)/.test(psCode) && /if \(Moving\) \{ \$matchOn = \$true; Step 'the match is moving with no card to close'/.test(psCode) && (psCode.match(/^\s*\$started\s*=/gm) || []).length === 1 && (psCode.match(/^\s*\$KEYS\s*=/gm) || []).length === 1 && !/\$keys\s*=|\$started\s*=\s*\$(true|false)/i.test(psCode.replace(/^\$KEYS = .*$/m, '')));
{
  const host = 'func f():\n\tvar x = 1\n' + ANCHOR + '\tcam.camStep()\n';
  const out = addPrints(host);
  check('the diagnosis prints go in once after the step, are print lines and loops over events only (no pause, no quit, no write), and a second application or a changed host is refused', out.includes(MARK) && out.indexOf(PRINTS) < out.indexOf(ANCHOR) && out.split(ANCHOR).length === 2 && !/get_tree|paused|quit|OS\.|\.append|\.erase|S\.[a-zA-Z_.]+ *=[^=]/.test(PRINTS) && (PRINTS.match(/set_[a-z_]+\(/g) || []).every((x) => x === 'set_meta(') && (PRINTS.match(/set_meta\("[a-z_]+"/g) || []).every((x) => /"dg_(mv|at)"/.test(x)) && (() => { try { addPrints(out); return false; } catch (e) { return /already in/.test(e.message); } })() && (() => { try { addPrints('nothing here'); return false; } catch (e) { return /exactly once/.test(e.message); } })());
  check('the diagnosis switch is off by default, refuses an expected pack hash, is named in the summary as not the reading, edits only after the friend-state checks, and a diagnosis step is only for diag true', /diag:[\s\S]*?default: 'false'/.test(code) && /"\$\{DIAG\}" = "true" \] && \[ -n "\$\{EXPECT\}" \]/.test(code) && /DIAGNOSIS BUILD, NOT THE READING/.test(code) && code.indexOf('routes --root') < code.indexOf('diag-clock.mjs') && /diag-clock\.mjs/.test(code) && (code.match(/inputs\.diag == 'true'/g) || []).length === 2 && !/diag-clock/.test(psCode));
}
check("a key is sent as a keyboard sends it: with its scan code (from MapVirtualKey, not 0) and the extended flag for the arrows, down and up (the menus read a key's meaning and took the keys without one; the match reads its place on the keyboard and took none)", /MapVirtualKey/.test(psCode) && /keybd_event\(\(Vk \$name\), \(Scan \$name\), \[uint32\]\(0 -bor \(Ext \$name\)\)/.test(psCode) && /keybd_event\(\(Vk \$name\), \(Scan \$name\), \[uint32\]\(2 -bor \(Ext \$name\)\)/.test(psCode) && /LEFT.*UP.*RIGHT.*DOWN/.test(psCode.slice(psCode.indexOf("function Ext"))));
check('every wait for the screen to settle after the keys that start the match has a cap in the game\'s own frames (a live match never holds one picture, and the 20,000-frame run of 2026-12-21 waited 17,500 frames at the match\'s first screen)', /function Settle\(\[int\]\$frames, \[int\]\$capFrames = 0\)/.test(psCode) && /capFrames -gt 0 -and/.test(psCode) && /Settle 60 \d+/.test(psCode) && /Settle 90 \d+\)\n\s+\$warning/.test(psCode) && /Settle 90 \d+\)\n\s+if \(Moving\)/.test(psCode));
check('the script and the workflow were read (not empty)', ps.length > 3000 && wf.length > 3000);
mkdirSync(join(tmpdir()), { recursive: true });
console.log(failed ? `friend program read self-test FAILED: ${failed} of ${ran}` : `friend program read self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
