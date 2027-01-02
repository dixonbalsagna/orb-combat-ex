// The owner-private desktop build, made on Orb's own PC with one command (A-TOOLS-01; Legal RL-262 section 1: "on Orb's own PC with the same packaging script the outside package uses, with the same route scan, the
// same notices and the same warning"; the file is never made or kept by a CI run). Windows and Linux (the Linux half added 2026-11-23, path to Alpha 1 job 7).
//   node tools/desktop-local-build.mjs [--platform windows|linux|both|macos] [--commit <rev>] [--out <folder>] [--godot <exe>] [--frames 2400] [--keep-scratch] [--with-working-tools] [--lan]
//   --platform: default both. The Linux package is a .tar.gz written by tools/lib/targz.mjs (the program 0755, the rest 0644: Windows' own tar cannot give a file an executable bit). The Linux program is an ELF and is
//   PLAYED only on a Linux machine; on this PC it is exported, packed, unpacked and read (magic bytes, pck, notices, lock, the executable bit in the archive), and its record says it was not played here
//   (the desktop-builds.yml run plays it on a Linux runner and compares the hash with the project's).
//   --with-working-tools: TEST ONLY, for trying a change to tools/desktop-package.mjs before it is committed: that one file is copied from the working tree into the scratch copy. The build record and the last
//   line say so, and the package is then not a build of the commit alone (do not hand it on).
// What it does, the way .github/workflows/desktop-builds.yml does for the owner-private audience, on a SCRATCH copy of the commit (`git archive <rev>`: the committed files, never your working tree, which it
// does not read or change):
//   1 lock Reduce flashing on, 2 put the version number into the export preset, 3 the routes check (lock, bypass words, no net/, feedback target not a public issue), 4 write build_info.json,
//   5 import, 6 export "Windows Desktop" (release), 7 the project's bench and the exported program's bench: both must print the SAME gameplay hash, 8 pack: the program, README.txt (with Orb's owner-approved
//   notice and the ORB-PRIVATE line), NOTICES.txt and build_info.json, zipped, 9 unzip somewhere new and verify the folder the way a player's PC finds it.
// It refuses (exit 1) at the first step that fails and says which. It writes: <out>/orb-combat-ex-ORB-PRIVATE-windows-x86_64-<commit8>.zip and/or ...-linux-x86_64-<commit8>.tar.gz, their SHA-256 and a build-record.txt
// (with this PC's folder paths taken out: tools/record-paths.mjs, so the record can go into the repository). Default <out>:
// homework/Files/desktop/<commit8>-ORB-PRIVATE (git-ignored). The file is for Orb and Orb 2 only: it moves by a drive, the home network or a private message, never a public link.
// THE TESTERS' PACKAGE (A2, 2026-11-25; the EP: made on Orb's PC, never a run file and never a repository secret):
//   node tools/desktop-local-build.mjs --audience testers --builds-yes <date> [--channel-file <file>] [--commit <rev>] [--platform ...]
// The same steps with these differences. It refuses before anything is built unless the commit is on main and holds Orb's recorded yes (docs/ep/approvals/desktop-test-builds.txt, dated as typed, 0 to 30 days
// old), and, before the slow part, unless the testers' words are final (tools/site-tester.json) and the report-channel line is filled (.private/testers/report-channel.txt, git-ignored, read from your folder and
// never written into the record). The testers' menu hides the modes testers cannot use. The files are orb-combat-ex-windows-x86_64.zip and orb-combat-ex-linux-x86_64.tar.gz in
// homework/Files/desktop/<commit8>-testers, the names tools/store/itch-push.mjs reads. Nothing is uploaded: the upload is Orb's, by hand.
// FEATURE SWITCHES (the EP, 2026-11-26): --feature <name>=on|off (repeatable) builds with a ui/data/features.json switch that main keeps otherwise (the developer keys: --feature dev_keys=on).
// OWNER-PRIVATE ONLY: refused for --audience testers, so a friends' package is always exactly main. Only the scratch copy's features.json is edited, never the repository's; the lock and the routes check run on the
// result; the record and build_info.json name every switch changed, and each is read back from the built program. The safety switches cannot be changed this way (the Reduce flashing lock and row, the capture
// hook, testers_package). Such a build is filed apart (<commit8>-ORB-PRIVATE-switches, its archives ending -switches) so the first run and the tools keep taking the plain build.
// THE TRIAL BUILD (the EP, 2026-11-28): --trial [id,id] turns on the switches of tools/trial-switches.json (all of them when none is named): the data keys that are off on main and on in the build Orb plays.
// Owner-private only, scratch copy only, like --feature (the two can be given together). After each export every row of the list is read back out of the built program's own data: the ones asked for must
// be on and all the others off. The record and build_info.json name them.
//   node tools/desktop-local-build.mjs --trial
// WHAT CHANGED (the EP, 2026-12-06): a switch build's record lists every switch that differs from the previous Orb build (the newest other record beside it, or --previous <record or folder>), each with its
// owner's plain-words line from tools/trial-switches.json (tools/build-changes.mjs); a changed switch with no line stops the build.
// THE DEVELOPER KEYS are not a trial row (they never land on main): Orb's own build takes them by name, --trial --feature dev_keys=on. A testers' package refuses --feature, and its check refuses packed dev keys.
// THE LAN BUILD (the EP, 2026-12-11): --lan makes Orb's Pile-On build for two PCs on the home network, from Netcode's list (docs/net/lan-horde-build/README.md):
//   node tools/desktop-local-build.mjs --lan [--trial ...] [--feature ...]
// Windows only. Owner-private only: refused for --audience testers and in a CI run (public builds never pack net/: Legal RL-204, RL-374). Scratch copy only, after the lock, the switches and the routes check have
// run on the tree without it: the horde switch and the planet dials on, lan_play on, net/ packed without net/tools/. The README gets Legal's network paragraph, Netcode's note and firewall remover are placed
// beside the game (byte for byte the commit's files, their sha1 checked against that README), the three switches and the packed net/ are read back from the built program, and the folder verify must report
// exactly the LAN differences and nothing else. Filed in <commit8>-ORB-PRIVATE-lan-horde, the archive ending -lan-horde.
// THE MAC PACKAGE (2026-12-20, docs/tools/macos-package-plan.md): --platform macos exports the "macOS" preset (universal, ad-hoc signed, not notarized) and packs a .tar.gz with the program's executable bit
//   set inside the app, which Windows' own zip tools would drop. Nobody here can run it, and the record says so.
// THE FRIEND'S ONLINE COPY (2026-12-20, docs/tools/friend-copy-plan.md; Legal RL-424 to RL-427): --audience friend. A testers' package (the same refusals, lock, menu and words) with the switches of
//   tools/friend-switches.json built in and read back, the music folders left out, the online privacy blocks in README.txt, for Windows (the default, 2026-12-20, RL-443), a Mac (--platform macos), Linux (--platform linux, Legal RL-453, RL-457: one steam-run-free line for NixOS, no file shipped) or several from one command (--platform both: a Windows zip and a Mac .tar.gz; --platform all: those and a Linux .tar.gz). Refused while the list's `online` is null.
//   The online step (docs/tools/friend-online-step.md): the list's `online` row and the desktop presets that pack net/ (not net/tools/) are applied AFTER the routes check, which reads the tree without them; the
//   add-on's library is copied beside the program on Windows and Linux (size and sha256 held to the unpacked zip's) and must be inside the app on a Mac, whose signature only a Mac can check.
// Godot runs at below-normal priority and headless (no window). Node built-ins, git, tar and PowerShell only.
import { spawn, spawnSync } from 'node:child_process';
import { packLeaks } from './pack-leak.mjs';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir, constants as osConstants } from 'node:os';
import { setPriority } from 'node:os';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cleanPaths } from './record-paths.mjs';
import { folderEntries, readTarGz, targz } from './lib/targz.mjs';
import { linkTemplates } from './lib/userdata.mjs';
import { ADDON_DLL, ADDON_LIBS, LICENCE_POINTER, WEBRTC_TEXTS, besideProblems, codeOfLine, musicInPack, netPackProblems, packListHash, packPaths, presetsOf } from './desktop-package.mjs';
import { APPROVALS, approvalProblems } from './store/itch-push.mjs';
import { CHANNEL_FILE } from './desktop-package.mjs';
import { applyRows, choose, readBack, readList } from './trial-switches.mjs';
import { RECORD_FILE, changeList, findPrevious, switchSetOf, tableAt, tableLines } from './build-changes.mjs';
import { userdataEnv } from './lib/userdata.mjs';
import { offSwitches } from './off-switches.mjs';
import { exportProblems, refusal, tempEnv } from './lib/export-guard.mjs';
import { LIST_FILE as FRIEND_LIST, excludeMusic, loadFriend, netPresets } from './friend.mjs';
import { addonInto } from './webrtc.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const OWNER_NOTICE = 'site-interim-owner.json';
const PRESETS = { windows: 'Windows Desktop', linux: 'Linux', macos: 'macOS' };
const PROGRAMS = { windows: 'orb-combat-ex.exe', linux: 'orb-combat-ex.x86_64', macos: 'Orb Combat EX.app' };
export const MAC_EXECUTABLE = 'Orb Combat EX.app/Contents/MacOS/Orb Combat EX';
export const MAC_PACK = 'Orb Combat EX.app/Contents/Resources/Orb Combat EX.pck';

/** The names of the package, from the commit. Pure. `zip` is the archive's name whatever its kind (.zip for Windows, .tar.gz for Linux). */
export function names(commit8, platform = 'windows', audience = 'owner', switched = false, lan = false) {
  const friend = audience === 'friend', testers = audience === 'testers' || friend;
  const mark = testers ? '' : lan ? '-lan-horde' : switched ? '-switches' : '';
  const arch = platform === 'macos' ? 'universal' : 'x86_64';
  const folder = friend ? `orb-combat-ex-friend-${platform}-${arch}` : testers ? `orb-combat-ex-${platform}-${arch}` : `orb-combat-ex-ORB-PRIVATE-${platform}-${arch}`;
  const zip = `${folder}${testers ? '' : '-' + commit8 + mark}.${platform === 'windows' ? 'zip' : 'tar.gz'}`;
  return { folder, zip, archive: zip, defaultOut: join(REPO, 'homework', 'Files', 'desktop', `${commit8}-${friend ? 'friend' : testers ? 'testers' : 'ORB-PRIVATE'}${mark}`) };
}

/** Switches that --feature never changes: they keep a build safe or say who it is for. */
export const FIXED_FEATURES = ['lock_reduce_flashing', 'reduce_flashing', 'capture_hook', 'testers_package'];

/** The --feature <name>=on|off arguments: { features: [{ name, on }], problems: [] }. `audience` testers takes none. Pure. */
export function featureArgs(args, audience) {
  const features = [], problems = [];
  args.forEach((x, i) => {
    if (x.startsWith('--feature=')) { problems.push('--feature takes its value as the next word: --feature name=on'); return; }
    if (x !== '--feature') return;
    const m = /^([a-z][a-z0-9_]*)=(on|off)$/.exec(args[i + 1] || '');
    if (!m) { problems.push(`--feature needs name=on or name=off (got "${args[i + 1] || ''}")`); return; }
    if (FIXED_FEATURES.includes(m[1])) problems.push(`--feature cannot change ${m[1]}: it is one of the fixed switches (${FIXED_FEATURES.join(', ')})`);
    else if (features.some((f) => f.name === m[1])) problems.push(`--feature names ${m[1]} twice`);
    else features.push({ name: m[1], on: m[2] === 'on' });
  });
  if (features.length && audience === 'testers') problems.push('--feature is refused for a testers\' package: it is always exactly main');
  if (features.length && audience === 'friend') problems.push('--feature is refused for the friend\'s copy: its switches are the committed list');
  return { features, problems };
}

/** features.json's text with the switches set: { text, changed: [{ name, on, was }] }. Only the one true or false of each named switch under "features" is replaced. Throws on a name that is not a switch. Pure. */
export function applyFeatures(text, features) {
  const doc = JSON.parse(text).features || {};
  let out = String(text);
  const changed = [];
  for (const f of features) {
    if (typeof doc[f.name] !== 'boolean') throw new Error(`ui/data/features.json has no switch "${f.name}" (true or false) in this commit`);
    const re = new RegExp(`^([ \\t]*"${f.name}"[ \\t]*:[ \\t]*)(true|false)`, 'gm');
    if ((out.match(re) || []).length !== 1) throw new Error(`ui/data/features.json: the line of "${f.name}" was not found exactly once`);
    out = out.replace(re, (all, lead) => lead + String(f.on));
    changed.push({ name: f.name, on: f.on, was: doc[f.name] });
  }
  return { text: out, changed };
}

/** The value a switch has in the built program's own bytes (its packed features.json is text inside the program): true, false, or null when the program holds it not at all or both ways. Pure. */
export function packedValue(bytes, name) {
  const b = Buffer.isBuffer(bytes) ? bytes.toString('latin1') : String(bytes);
  const on = new RegExp(`"${name}"\\s*:\\s*true`).test(b), off = new RegExp(`"${name}"\\s*:\\s*false`).test(b);
  return on && !off ? true : off && !on ? false : null;
}
/** The safety switches read back out of the built program (A2 job 4; verify-from-packed-data): every name in `want` must read as asked, and every switch the tree it was exported from names must read
 *  the same in the program as in that tree. `tree` is the exported features.json's "features". Returns { ok, lines, problems }. Pure. */
export function switchReadback(bytes, want, tree = {}) {
  const names = [...new Set([...Object.keys(want), 'dev_keys'])], lines = [], problems = [];
  for (const name of names) {
    const v = packedValue(bytes, name);
    lines.push(`${name} ${v === null ? 'NOT FOUND in the program' : v}${name in want ? ` (asked ${want[name]})` : ' (reported only)'}`);
    if (name in want && v !== want[name]) problems.push(`${name} reads ${v === null ? 'nowhere' : v} in the program, asked ${want[name]}`);
    if (typeof tree[name] === 'boolean' && v !== null && v !== tree[name]) problems.push(`${name} is ${v} in the program but ${tree[name]} in the tree it was exported from`);
  }
  return { ok: problems.length === 0, lines, problems };
}
/** The files of a folder with their sizes, `a/b.txt 12`, sorted, for the record (Legal RL-320 (1): the record lists the folder's files). */
export function folderListing(dir, base = dir, out = []) {
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    const p = join(dir, e.name);
    if (e.isDirectory()) folderListing(p, base, out); else out.push(`${p.slice(base.length + 1).split(String.fromCharCode(92)).join('/')} ${statSync(p).size}`);
  }
  return out.sort();
}

/** Whether the built program's bytes hold the switch as asked (the packed features.json is text inside it). Pure. */
export function packedHas(bytes, f) {
  const b = bytes.toString('latin1');
  return new RegExp(`"${f.name}"\\s*:\\s*${f.on}`).test(b) && !new RegExp(`"${f.name}"\\s*:\\s*${!f.on}`).test(b);
}
/** The --trial argument: { wanted: 'all' | 'a,b' | null, problems }. `audience` testers takes none. Pure. */
export function trialArg(args, audience) {
  const i = args.indexOf('--trial');
  if (args.some((x) => x.startsWith('--trial='))) return { wanted: null, problems: ['--trial takes its list as the next word: --trial id,id'] };
  if (i < 0) return { wanted: null, problems: [] };
  if (args.indexOf('--trial', i + 1) >= 0) return { wanted: null, problems: ['--trial is given twice'] };
  const next = args[i + 1];
  const wanted = next === undefined || next.startsWith('--') ? 'all' : next;
  return { wanted, problems: audience === 'testers' ? ['--trial is refused for a testers\' package: it is always exactly main'] : audience === 'friend' ? ['--trial is refused for the friend\'s copy: its switches are the committed list'] : [] };
}
// ---- the LAN build (--lan) ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
export const LAN_KIT_DIR = 'docs/net/lan-horde-build';
export const LAN_KIT = ['READ-ME-FIRST.txt', 'Remove the firewall permission (afterwards).cmd', 'firewall-remove.ps1'];
/** The switches a LAN build turns on, in the shape tools/trial-switches.mjs reads a row (so they are read back out of the built program the same way). */
export const LAN_ROWS = [
  { id: 'lan_horde', what: 'the horde switch (the Pile-On row and the horde run)', file: 'data/fight/horde.json', path: ['enabled'], from: false, to: true },
  { id: 'lan_dials', what: 'the planet dials, as Orb\'s build has them', file: 'data/biomes/dials.json', path: ['enabled'], from: false, to: true },
  { id: 'lan_play', what: 'play over a network', file: 'ui/data/features.json', path: ['features', 'lan_play'], from: false, to: true },
];

/** The --lan argument: { lan, problems }. `env` is the environment: a CI run never makes this build. Pure. */
export function lanArg(args, audience, platform, env = {}) {
  if (args.some((x) => x.startsWith('--lan='))) return { lan: false, problems: ['--lan takes no value'] };
  if (!args.includes('--lan')) return { lan: false, problems: [] };
  const problems = [];
  if (audience !== 'owner') problems.push('--lan is refused for a testers\' package: only Orb\'s own build may pack the network (Legal RL-204, RL-339, RL-374)');
  if (env.CI || env.GITHUB_ACTIONS) problems.push('--lan is refused in a CI run: a build that packs the network is made on Orb\'s own PC and is never public (Legal RL-204, RL-262, RL-374)');
  if (platform !== 'windows') problems.push('--lan builds for Windows only (the note and the firewall remover are Windows\' own): leave --platform out, or --platform windows');
  if (args.some((x, i) => x === '--feature' && /^lan_play=/.test(args[i + 1] || ''))) problems.push('--lan sets lan_play itself: do not name it with --feature');
  return { lan: true, problems };
}

/** The --online argument (Legal RL-509: Play online in Orb's own copy): { online, zip, problems }. It rides on --lan, so it is refused for every other audience, in CI and on other platforms.
 *  The add-on's zip is read from a file the person names: this choice never downloads it. Pure. */
export function onlineArg(args, lan) {
  if (args.some((x) => x.startsWith('--online='))) return { online: false, zip: null, problems: ['--online takes no value'] };
  if (!args.includes('--online')) return { online: false, zip: null, problems: [] };
  const at = args.indexOf('--webrtc-zip'), zip = at >= 0 && args[at + 1] && !args[at + 1].startsWith('--') ? args[at + 1] : null;
  const problems = [];
  if (!lan) problems.push("--online goes with --lan: only Orb's own LAN build may pack the online add-on (Legal RL-509)");
  if (!zip) problems.push("--online needs --webrtc-zip <file>: the add-on's pinned zip, already on this PC (this choice never downloads it)");
  return { online: true, zip, problems };
}

/** ui/notices/third_party.json's text with the line that points at NOTICES.txt added to the page's own text (the scratch copy only). Pure. */
export function licencePointer(text) {
  const doc = JSON.parse(text);
  if (typeof doc.text !== 'string') throw new Error('ui/notices/third_party.json has no "text": the licenses page would not show the line');
  // the page shows title and text only when there is text: with none of its own, the block is ours; with some, the line follows under its own heading
  if (!doc.text) { doc.title = 'Online play'; doc.text = LICENCE_POINTER; } else if (!doc.text.includes(LICENCE_POINTER)) doc.text = `${doc.text}\n\nOnline play\n${LICENCE_POINTER}`;
  return JSON.stringify(doc, null, 2) + '\n';
}

/** What in the packed sources would break RL-509 (3), and this script can see: a server other than Cloudflare's STUN, any relay (turn:), or UPnP. `files` maps a path to its text. Pure. */
export function onlineSourceProblems(files) {
  const out = [];
  let stun = 0;
  for (const [rel, text] of Object.entries(files)) {
    String(text).split('\n').forEach((line, i) => {
      const code = rel.endsWith('.gd') ? codeOfLine(line) : line;
      for (const m of code.matchAll(/["'](stuns?|turns?):([^"']*)["']/gi)) {
        if (m[1].toLowerCase() === 'stun' && /^stun\.cloudflare\.com(:\d+)?$/i.test(m[2])) stun++;
        else out.push(`${rel}:${i + 1} names ${m[1]}:${m[2]}: only stun.cloudflare.com may be asked, and no relay (RL-509 (3))`);
      }
      // no web server either, of ours or anybody's: the game asks the one STUN address and speaks to the other player, and nothing else (RL-583 G10). A scene's own node is not seen here
      const web = rel.endsWith('.gd') ? /\b(HTTPRequest|HTTPClient|WebSocketPeer|WebSocketMultiplayerPeer)\b/.exec(code) : null;
      if (web) out.push(`${rel}:${i + 1} uses ${web[1]}: no server is asked but stun.cloudflare.com (RL-583 G10)`);
      if (/\bUPNP\b/.test(code)) out.push(`${rel}:${i + 1} uses UPNP: no router is changed (RL-509 (3))`);
    });
  }
  if (!stun) out.push("no stun.cloudflare.com address was found in the packed sources: the check read the wrong files");
  return out;
}

/** features.json's text with lan_play true: added when the switch is absent (main does not hold it), flipped when false. { text, did }. Pure. */
export function lanFeature(text) {
  const features = JSON.parse(text).features;
  if (!features || typeof features !== 'object') throw new Error('ui/data/features.json has no "features" object');
  if (features.lan_play === true) return { text, did: 'was already true' };
  let out;
  if (features.lan_play === false) out = applyFeatures(text, [{ name: 'lan_play', on: true }]).text;
  else {
    const m = /"features"\s*:\s*\{(\r?\n)([ \t]*)/.exec(text);
    if (!m) throw new Error('ui/data/features.json: the "features" object does not open on its own line');
    out = text.slice(0, m.index + m[0].length) + '"lan_play": true,' + m[1] + m[2] + text.slice(m.index + m[0].length);
  }
  if (JSON.parse(out).features.lan_play !== true) throw new Error('ui/data/features.json: lan_play did not become true');
  return { text: out, did: features.lan_play === false ? 'false -> true' : 'added, true' };
}

/** export_presets.cfg's text with the "Windows Desktop" preset packing net/ but not net/tools/: only that preset's exclude_filter, which must start "net/*, ". Pure. */
export function lanPreset(text) {
  const lines = String(text).split('\n');
  let name = null, done = 0;
  for (let i = 0; i < lines.length; i++) {
    const n = /^name="(.*)"\s*$/.exec(lines[i]);
    if (n) name = n[1];
    if (name === 'Windows Desktop' && lines[i].startsWith('exclude_filter="net/*, ')) { lines[i] = 'exclude_filter="net/tools/*, ' + lines[i].slice('exclude_filter="net/*, '.length); done++; }
  }
  if (done !== 1) throw new Error('export_presets.cfg: the "Windows Desktop" preset\'s exclude_filter does not start "net/*, " exactly once');
  const out = lines.join('\n');
  const left = presetsOf(out).filter((p) => p.name !== 'Windows Desktop' && p.name !== 'Web' && !p.exclude.includes('net/*'));
  if (left.length) throw new Error(`export_presets.cfg: the ${left.map((p) => p.name).join(', ')} preset(s) do not exclude net/*`);
  return out;
}

/** The sha1 (first 8) Netcode's README gives each kit file, and the problems with the files as the commit holds them. `read(name)` gives a file's bytes or null. Pure. */
export function lanKit(readme, read) {
  const files = [], problems = [];
  for (const name of LAN_KIT) {
    const row = String(readme).split(/\r?\n/).find((l) => l.startsWith(`| \`${name}\` |`));
    const want = row && /\|\s*`([0-9a-f]{8})`\s*\|/.exec(row);
    const bytes = read(name);
    if (!bytes) { problems.push(`${name} is not in ${LAN_KIT_DIR}`); continue; }
    if (!want) { problems.push(`${LAN_KIT_DIR}/README.md gives no sha1 for ${name}`); continue; }
    const got = createHash('sha1').update(bytes).digest('hex').slice(0, 8);
    if (got !== want[1]) problems.push(`${name} is ${got}, the README says ${want[1]}: Netcode updates the table when a text changes`);
    else files.push({ name, bytes, sha1: got });
  }
  return { files, problems };
}

/** What the pack's own file list says about net/ (tools/desktop-package.mjs netPackProblems, the one rule for every package that may hold it). */
export const lanPackProblems = netPackProblems;

/** The folder verify of a LAN build: it must fail on exactly the LAN differences (net/ packed; the note and the remover beside the game) and on nothing else. `output` is desktop-package verify's. Pure. */
export function lanVerifyProblems(output) {
  const said = String(output).split(/\r?\n/).map((l) => /^desktop package FAILED \(windows\): (.*)$/.exec(l)).filter(Boolean).map((m) => m[1]);
  const expected = [(s) => s.startsWith('the package carries scripts from res://net/'), ...LAN_KIT.map((f) => (s) => s.startsWith(`${f} is in the package folder but not in its manifest`))];
  const out = said.filter((s) => !expected.some((e) => e(s))).map((s) => `unexpected: ${s}`);
  expected.forEach((e, i) => { if (!said.some(e)) out.push(`the expected difference was not reported (${i === 0 ? 'net/ packed' : LAN_KIT[i - 1] + ' beside the game'}): the verify did not see the LAN build`); });
  return out;
}

/** Why a testers' package may not be made from this commit (empty when it may). `approval` is the approval file's text in that commit, null when the commit does not hold it. Pure. */
export function testersRefusals({ onMain, approval, typed, today }) {
  const out = [];
  if (!onMain) out.push('the commit is not on main: a testers\' package is made of a commit on main only (Legal RL-262)');
  out.push(...approvalProblems('builds', approval, typed, today));
  return out;
}

/** The platforms a --platform value names; null when it names none. Pure. */
export function platformsOf(v, audience = 'owner') { return v === 'all' && audience === 'friend' ? ['windows', 'macos', 'linux'] : v === 'both' ? (audience === 'friend' ? ['windows', 'macos'] : ['windows', 'linux']) : v === 'windows' || v === 'linux' || v === 'macos' ? [v] : null; }

/** The Windows hosts can start a Windows program and a Linux host a Linux one; a Mac neither. Pure. */
export function canPlay(platform, host) { return (platform === 'windows' && host === 'win32') || (platform === 'linux' && host === 'linux'); }

/** The gameplay hash line of a bench's output, or null. Pure. */
export function hashLine(text) { const m = /^gameplay hash at tick \d+: [0-9a-f]+/m.exec(String(text)); return m ? m[0] : null; }

/** The Godot executable: --godot, GODOT, then the usual place on this PC. */
function godotExe(given) {
  const local = process.env.LOCALAPPDATA ? join(process.env.LOCALAPPDATA, 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe') : '';
  const found = [given, process.env.GODOT, local].find((p) => p && existsSync(p));
  if (!found) throw new Error('no Godot executable: pass --godot <exe> or set GODOT (the 4.7.2 console build)');
  return found;
}

/** The template files an export of these platforms needs, named (the debug one too: the engine checks both are there). Pure. */
export function templatesNeeded(platforms) {
  return ['version.txt', ...platforms.flatMap((p) => (p === 'windows' ? ['windows_debug_x86_64.exe', 'windows_release_x86_64.exe'] : p === 'macos' ? ['macos.zip'] : ['linux_debug.x86_64', 'linux_release.x86_64']))];
}

/** The environment of a bench run of the game: every folder the game may write to (its user data) is inside `scratch`, so a build never touches the data folder of the person who builds. Pure. */
export function playEnv(scratch, env = process.env) { return userdataEnv(join(scratch, 'userdata'), env); }

function run(cmd, args, { cwd, limitMs = 10 * 60 * 1000, below = false, env } = {}) {
  return new Promise((ok) => {
    const child = spawn(cmd, args, { cwd, env, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
    if (below) { try { setPriority(child.pid, osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* gone */ } }
    let out = '';
    const keep = (d) => { out += d; if (out.length > 2e6) out = out.slice(-1e6); };   // bounded: the tail is what matters
    child.stdout.on('data', keep); child.stderr.on('data', keep);
    const timer = setTimeout(() => { try { if (process.platform === 'win32') spawn('taskkill', ['/PID', String(child.pid), '/T', '/F'], { windowsHide: true }); else child.kill('SIGKILL'); } catch { /* gone */ } }, limitMs);
    child.on('error', (e) => { clearTimeout(timer); ok({ code: -1, out: String(e) }); });
    child.on('close', (code) => { clearTimeout(timer); ok({ code, out }); });
  });
}

/** Why the friend's copy cannot be made from this commit (empty when it can). `listText` is tools/friend-switches.json in that commit (null when it holds none). Pure. */
export function friendRefusals(listText, platforms, licenceTexts) {
  const out = [];
  if (!licenceTexts) out.push(`this commit has no ${WEBRTC_TEXTS}: the friend's copy carries the online add-on's license texts in full (Legal RL-428)`);
  if (listText === null) { out.push(`this commit has no ${FRIEND_LIST}`); return out; }
  let online = null;
  try { online = JSON.parse(listText).online ?? null; } catch { out.push(`${FRIEND_LIST} in this commit is not JSON`); return out; }
  if (online === null) out.push('the online path is not in this commit yet (the list\'s "online" is null): a friend\'s copy without it would carry words about online play that are not true');
  return out;
}

const sha256 = (f) => createHash('sha256').update(readFileSync(f)).digest('hex');
/** The scripts and data a package could hold, by path: every .gd and .json under the game's own folders, no tools folder. */
function packedSources(tree) {
  const out = {};
  const walk = (rel) => {
    for (const e of readdirSync(join(tree, rel), { withFileTypes: true })) {
      const at = rel ? `${rel}/${e.name}` : e.name;
      if (e.isDirectory()) { if (e.name !== 'tools') walk(at); } else if (/\.(gd|json)$/.test(e.name)) out[at] = readFileSync(join(tree, at), 'utf8');
    }
  };
  for (const d of ['net', 'ui', 'sim', 'render', 'data', 'audio']) if (existsSync(join(tree, d))) walk(d);
  return out;
}
const ps = (script) => spawnSync('powershell', ['-NoProfile', '-NonInteractive', '-Command', script], { encoding: 'utf8' });

async function main() {
  const a = process.argv.slice(2);
  const opt = (n, d) => { const i = a.indexOf(n); return i >= 0 && i + 1 < a.length ? a[i + 1] : d; };
  const online = onlineArg(a, a.includes('--lan'));
  if (online.problems.length) { console.error(`desktop-local-build: ${online.problems.join('; ')}`); process.exit(2); }
  const platforms = platformsOf(opt('--platform', a.includes('--lan') ? 'windows' : opt('--audience') === 'friend' ? 'windows' : 'both'), opt('--audience'));
  if (!platforms) { console.error('desktop-local-build: --platform is windows, linux, both or macos (and, for --audience friend, all)'); process.exit(2); }
  const audience = opt('--audience', 'owner');
  if (audience !== 'owner' && audience !== 'testers' && audience !== 'friend') { console.error('desktop-local-build: --audience is owner (the default), testers or friend'); process.exit(2); }
  const friend = audience === 'friend';
  const testers = audience === 'testers' || friend;   // the friend's copy is a testers' package with a named list: the same refusals, lock, menu and words
  const { features, problems: featureProblems } = featureArgs(a, audience);
  const { wanted: trialWanted, problems: trialProblems } = trialArg(a, audience);
  const { lan, problems: lanProblems } = lanArg(a, audience, platforms.join(' and '), process.env);
  const argProblems = [...featureProblems, ...trialProblems, ...lanProblems];
  if (argProblems.length) { for (const p of argProblems) console.error(`desktop-local-build REFUSED: ${p}`); process.exit(2); }
  const switched = features.length > 0 || trialWanted !== null || lan;
  if (process.platform === 'darwin') { console.error('desktop-local-build: Windows and Linux hosts only for now'); process.exit(2); }
  const rev = opt('--commit', 'HEAD');
  const frames = String(opt('--frames', '2400'));
  const git = (...g) => spawnSync('git', ['-C', REPO, ...g], { encoding: 'utf8' });
  const r = git('rev-parse', '--verify', `${rev}^{commit}`);
  if (r.status !== 0) { console.error(`desktop-local-build: "${rev}" is not a commit of this repository`); process.exit(2); }
  const sha = r.stdout.trim(), c8 = sha.slice(0, 8), date = git('log', '-1', '--format=%cs', sha).stdout.trim();
  const mtime = Number(git('log', '-1', '--format=%ct', sha).stdout.trim()) || 0;
  const onMain = git('merge-base', '--is-ancestor', sha, 'main').status === 0;
  const out = resolve(opt('--out', names(c8, 'windows', audience, switched, lan).defaultOut));
  if (friend) {
    const list = git('show', `${sha}:${FRIEND_LIST}`);
    const texts = git('show', `${sha}:${WEBRTC_TEXTS}`);
    const refused = friendRefusals(list.status === 0 ? list.stdout : null, platforms, texts.status === 0 ? texts.stdout : null);
    if (refused.length) { for (const p of refused) console.error(`desktop-local-build REFUSED: ${p}`); process.exit(1); }
  }
  if (testers) {
    const approval = git('show', `${sha}:${APPROVALS.builds.file}`);
    const refused = testersRefusals({ onMain, approval: approval.status === 0 ? approval.stdout : null, typed: opt('--builds-yes'), today: new Date().toISOString().slice(0, 10) });
    if (refused.length) { for (const p of refused) console.error(`desktop-local-build REFUSED: ${p}`); process.exit(1); }
  }
  const channelFile = resolve(opt('--channel-file') || join(REPO, CHANNEL_FILE));
  const godot = godotExe(opt('--godot'));
  const scratch = mkdtempSync(join(tmpdir(), testers ? 'orb-testers-build-' : 'orb-private-build-'));
  const tree = join(scratch, 'tree');
  const rec = [`${friend ? "The friend's online copy" : testers ? "Testers' desktop package" : 'Owner-private desktop build'} (tools/desktop-local-build.mjs), ${platforms.join(' and ')}`, `commit ${sha} (${date}); ${onMain ? 'on main' : 'NOT on main (a local owner-private build may be of any commit)'}`, `made ${new Date().toISOString()}`, `made on ${process.platform === 'win32' ? 'Windows' : 'Linux'}`, ...(testers ? [`Orb's recorded yes of ${opt('--builds-yes')} (${APPROVALS.builds.file} in this commit)`] : []), ''];
  const step = (name, ok, detail = '') => { const line = `${ok ? 'ok  ' : 'FAIL'} ${name}${detail ? ': ' + detail : ''}`; console.log(line); rec.push(line); if (!ok) { fail(name); } };
  const fail = (name) => { writeRecord(); console.error(`desktop-local-build FAILED at: ${name} (scratch copy kept for a look: ${scratch})`); process.exit(1); };
  // the record is cleaned of this PC's folder paths as it is written (tools/record-paths.mjs): the scratch folder is <scratch>, a user's folder <user>
  const writeRecord = () => { try { mkdirSync(out, { recursive: true }); writeFileSync(join(out, 'build-record.txt'), cleanPaths(rec.join('\n')) + '\n'); } catch { /* the folder is not writable */ } };
  const results = [];
  try {
    mkdirSync(tree, { recursive: true });
    const tarFile = join(scratch, 'commit.tar');
    const arch = spawnSync('git', ['-C', REPO, 'archive', '--format=tar', '-o', tarFile, sha], { encoding: 'utf8' });
    if (arch.status !== 0) step('git archive of the commit', false, String(arch.stderr).slice(0, 200));
    // Windows' own tar (bsdtar) reads "C:\..." paths; the GNU tar that Git for Windows puts on the PATH reads "C:" as a remote host, so it is named by path
    const winTar = join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'tar.exe');
    const tarx = existsSync(winTar) ? spawnSync(winTar, ['-xf', tarFile, '-C', tree], { encoding: 'utf8' }) : spawnSync('tar', ['--force-local', '-xf', tarFile, '-C', tree], { encoding: 'utf8' });
    rmSync(tarFile, { force: true });
    step('the commit unpacked into a scratch copy (the working tree is not read)', tarx.status === 0, tarx.status === 0 ? tree : String(tarx.stderr || tarx.error).slice(0, 200));

    const pkgTool = join(tree, 'tools', 'desktop-package.mjs');
    const testOnly = a.includes('--with-working-tools');
    if (testOnly) {
      cpSync(join(REPO, 'tools', 'desktop-package.mjs'), pkgTool);
      rec.push("TEST ONLY: tools/desktop-package.mjs is the WORKING TREE copy, not the commit's: this is not a build of the commit alone");
      console.log('TEST ONLY: tools/desktop-package.mjs copied from the working tree');
    }
    const toolText = readFileSync(pkgTool, 'utf8');
    if (testers && !toolText.includes('fillChannel')) step('this commit\'s packaging tool knows the testers\' words', false, 'it is older than the testers\' package: build a newer commit');
    if (!toolText.includes('PRIVATE_LINE')) step('this commit\'s packaging tool knows the ORB-PRIVATE line', false, 'it is older than the owner-private change: build a newer commit');
    // the LAN build's texts, before anything slow: the commit's own bytes (git show: no line-ending conversion), each checked against the sha1 in Netcode's README
    let kit = null;
    if (lan) {
      const blob = (name) => { const g = spawnSync('git', ['-C', REPO, 'show', `${sha}:${LAN_KIT_DIR}/${name}`]); return g.status === 0 ? g.stdout : null; };
      kit = lanKit(String(blob('README.md') || ''), blob);
      step(`LAN: the note and the firewall remover of ${LAN_KIT_DIR} in this commit match its README (sha1 ${kit.files.map((f) => f.sha1).join(', ')})`, kit.problems.length === 0, kit.problems.join('; '));
      step('LAN: this commit\'s packaging tool can write the network paragraph', toolText.includes("'--net'"), toolText.includes("'--net'") ? '' : 'it is older than the network words: build a newer commit');
    }
    const node = (args, cwd = tree) => run(process.execPath, args, { cwd });
    let x = await node([pkgTool, 'lock', '--root', tree]); step('lock Reduce flashing on (scratch copy only)', x.code === 0, x.out.trim().split(/\r?\n/).pop());
    let changed = [], trialRows = [], trialChosen = [];
    let friendList = null;
    if (friend) {
      let lines = [];
      try {
        const trial = readList(tree);
        if (trial.problems.length) throw new Error(trial.problems.join('; '));
        friendList = loadFriend(readFileSync(join(tree, FRIEND_LIST), 'utf8'), trial.rows);
        if (friendList.problems.length) throw new Error(friendList.problems.join('; '));
        lines = applyRows(tree, friendList.rows.filter((r) => r !== friendList.online));   // the online row waits for the routes check, which reads a tree with no network
      } catch (e) { step('the friend\'s switch list is set (scratch copy only)', false, e.message); }
      for (const l of lines) step(`FRIEND ${l} (scratch copy only)`, true);
      rec.push(`NOT EXACTLY MAIN: the ${friendList.rows.length} switches of ${FRIEND_LIST} in this commit (Legal RL-427) are built in, and the music folders are left out`);
      try { const presets = join(tree, 'export_presets.cfg'); writeFileSync(presets, excludeMusic(readFileSync(presets, 'utf8'), platforms.map((p) => PRESETS[p]))); step('the music folders are excluded from the export (scratch copy only)', true); }
      catch (e) { step('the music folders are excluded from the export', false, e.message); }
      // the online add-on, only when the list says the copy plays online (tools/webrtc.mjs: the pinned zip, checked before anything is read; --webrtc-zip <file> uses a copy already on this PC)
      if (friendList.online) {
        try {
          const zip = opt('--webrtc-zip') ? resolve(opt('--webrtc-zip')) : null;
          const written = await addonInto(tree, { targets: platforms, zip });
          step(`the online add-on is fetched, its size and sha256 checked, and unpacked with its licences (scratch copy only): ${written.length} files`, true);
        } catch (e) { step('the online add-on is fetched and checked', false, e.message); }
      }
    }
    if (platforms.includes('macos')) { x = await node([pkgTool, 'astc', '--root', tree]); step('the texture setting a universal Mac export needs (scratch copy only)', x.code === 0, x.out.trim().split(/\r?\n/).pop()); }
    if (features.length) {
      const ff = join(tree, 'ui', 'data', 'features.json');
      try { const r2 = applyFeatures(readFileSync(ff, 'utf8'), features); writeFileSync(ff, r2.text); changed = r2.changed; } catch (e) { step('the switches asked for are set (scratch copy only)', false, e.message); }
      for (const f of changed) step(`SWITCH ${f.name} ${f.on ? 'on' : 'off'} in this build (main: ${f.was ? 'on' : 'off'}; scratch copy only)`, true);
    }
    // the trial switches: the COMMIT's list (it travels with the switches it names), applied to the scratch copy
    if (trialWanted !== null) {
      let lines = [];
      try {
        const list = readList(tree);
        if (list.problems.length) throw new Error(list.problems.join('; '));
        trialRows = list.rows; trialChosen = choose(trialRows, trialWanted);
        const clash = trialChosen.find((r) => features.some((f) => r.file === 'ui/data/features.json' && r.path.join('.') === `features.${f.name}`));
        if (clash) throw new Error(`${clash.id} is named by --trial and by --feature: name it once`);
        lines = applyRows(tree, trialChosen);
      } catch (e) { step('the trial switches are set (scratch copy only)', false, e.message); }
      for (const l of lines) step(`TRIAL ${l} (scratch copy only)`, true);
    }
    if (testers) { x = await node([pkgTool, 'testers', '--root', tree]); step('the testers\' menu: modes testers cannot use are hidden (scratch copy only)', x.code === 0, x.out.trim().split(/\r?\n/).pop()); }
    x = await node([pkgTool, 'version', '--root', tree]); step('version number into the export presets', x.code === 0, x.out.trim().split(/\r?\n/).pop());
    x = await node([pkgTool, 'routes', '--root', tree, testers ? '--testers' : '--no-testers']); step(`routes check (lock, bypass words, no net/, feedback target)${lan ? ', run before the LAN changes: after them this build packs net/ on purpose' : ''}`, x.code === 0, x.out.trim().split(/\r?\n/).pop().slice(0, 160));
    // the friend's online step (docs/tools/friend-online-step.md), after the routes check as the LAN changes are: the online row, the presets that pack net/ (not net/tools/), the licenses page's line
    const friendNet = friend && !!friendList.online;
    if (friendNet) {
      try {
        for (const l of applyRows(tree, [friendList.online])) step(`FRIEND ONLINE ${l} (scratch copy only)`, true);
        const presets = join(tree, 'export_presets.cfg');
        writeFileSync(presets, netPresets(readFileSync(presets, 'utf8'), platforms.map((p) => PRESETS[p])));
        step('FRIEND ONLINE: the desktop presets built here pack net/ but not net/tools/ (scratch copy only)', true);
        const f = join(tree, 'ui', 'notices', 'third_party.json'); writeFileSync(f, licencePointer(readFileSync(f, 'utf8')));
        step('FRIEND ONLINE: the in-game licenses page points to NOTICES.txt (scratch copy only)', true);
      } catch (e) { step('FRIEND ONLINE: the switch, the presets and the licenses line are set (scratch copy only)', false, e.message); }
      { const problems = onlineSourceProblems(packedSources(tree)); step('FRIEND ONLINE: the packed sources ask only stun.cloudflare.com, name no relay and use no UPnP', problems.length === 0, problems.join('; ').slice(0, 300)); }
      rec.push('NOT EXACTLY MAIN (Online): the WebRTC add-on and net/ (not net/tools/) packed, Play online on: for the named people the copy is for, never a release or a link');
    }
    if (lan) {
      try {
        for (const row of LAN_ROWS) {
          const file = join(tree, row.file), text = readFileSync(file, 'utf8');
          if (row.id === 'lan_play') { const r3 = lanFeature(text); writeFileSync(file, r3.text); step(`LAN: lan_play in ${row.file}: ${r3.did} (scratch copy only)`, true); continue; }
          const now = row.path.reduce((o, k) => (o || {})[k], JSON.parse(text));
          if (now === row.to) step(`LAN: ${row.what}: ${row.file} ${row.path.join('.')} was already true`, true);
          else step(`LAN: ${row.what}: ${applyRows(tree, [row])[0].replace(/^[a-z_]+: /, '')} (scratch copy only)`, true);
        }
        const presets = join(tree, 'export_presets.cfg');
        writeFileSync(presets, lanPreset(readFileSync(presets, 'utf8')));
        step('LAN: the Windows Desktop preset packs net/ but not net/tools/ (exclude_filter starts net/tools/*; scratch copy only)', true);
      } catch (e) { step('LAN: the switches and the preset are set (scratch copy only)', false, e.message); }
      rec.push('NOT EXACTLY MAIN (LAN): the horde switch on, the planet dials on, lan_play on, net/ packed (not net/tools/); READ-ME-FIRST.txt and the firewall remover beside the game');
    }
    // Play online (RL-509): the add-on unpacked from the named zip (size and sha256 checked), the licenses page's line, and the sources read for what a script can see
    if (online.online) {
      try {
        const written = await addonInto(tree, { targets: ['windows'], zip: resolve(online.zip) });
        step(`ONLINE: the add-on is read from the named zip, its size and sha256 checked, and unpacked with its licenses (scratch copy only; nothing downloaded): ${written.length} files`, true);
      } catch (e) { step('ONLINE: the add-on is read from the named zip and checked', false, e.message); }
      try { const f = join(tree, 'ui', 'notices', 'third_party.json'); writeFileSync(f, licencePointer(readFileSync(f, 'utf8'))); step('ONLINE: the in-game licenses page points to NOTICES.txt (scratch copy only)', true); }
      catch (e) { step('ONLINE: the in-game licenses page points to NOTICES.txt', false, e.message); }
      { const problems = onlineSourceProblems(packedSources(tree)); step('ONLINE: the packed sources ask only stun.cloudflare.com, name no relay and use no UPnP (RL-509 (3))', problems.length === 0, problems.join('; ').slice(0, 300)); }
      rec.push('NOT EXACTLY MAIN (Online): the WebRTC add-on packed and Play online in the menu (Legal RL-509: Orb and Orb 2 only, never a release or a link)');
    }
    x = await node([join(tree, 'tools', 'write-build-info.mjs'), '--commit', sha, '--date', date]); step('build_info.json written', x.code === 0, x.out.trim());
    const info = JSON.parse(readFileSync(join(tree, 'build_info.json'), 'utf8'));
    // every data switch still off with no trial row, by name (the EP, 2026-12-25): in the record, and for an owner's own build in build_info.json, so each saved match says it too
    { const off = offSwitches(tree, readList(tree).rows); rec.push(`note switches off with no trial row (${off.count}):`, ...off.lines.map((l) => `  off ${l}`)); if (!testers) { info.off = off.lines; writeFileSync(join(tree, 'build_info.json'), JSON.stringify(info) + '\n'); } step(`the switches off with no trial row are listed (${off.count})`, true); }
    if (switched) { if (trialWanted !== null) info.trial = trialChosen.map((r) => r.id); info.features = Object.fromEntries(changed.map((f) => [f.name, f.on])); writeFileSync(join(tree, 'build_info.json'), JSON.stringify(info) + '\n'); step('build_info.json names the switches changed', true, JSON.stringify({ features: info.features, trial: info.trial })); }
    // what changed since the previous Orb build (the EP, 2026-12-06): every switch that differs, each with its owner's plain-words line; one without a line stops the build here
    if (switched && !testers) {
      const prevArg = opt('--previous', null);
      let prev = null;
      if (prevArg) { const p = resolve(prevArg); const prevRec = existsSync(p) && statSync(p).isDirectory() ? join(p, RECORD_FILE) : p; prev = existsSync(prevRec) ? { set: switchSetOf(readFileSync(prevRec, 'utf8')) } : null; if (!prev || !prev.set || !prev.set.sha) step('--previous names a build record with a switch list', false, prevArg); }
      else prev = findPrevious(dirname(out), sha);
      if (!prev) rec.push('what changed: no earlier Orb build record with a switch list was found beside this one (nothing to compare)');
      else {
        const cur = { sha, trial: info.trial || [], features: info.features || {} };
        const r2 = changeList(prev.set, cur, tableLines(readFileSync(join(tree, 'tools', 'trial-switches.json'), 'utf8')), tableAt(prev.set.sha, REPO));
        step(`what changed since the previous Orb build (${prev.set.sha.slice(0, 8)}): every switch that differs has a plain-words line`, r2.missing.length === 0, r2.missing.length ? `no line for ${r2.missing.join(', ')}: add its \`what\` row to tools/trial-switches.json (\`featureLines\` for a feature switch)` : `${r2.lines.length} differ, ${r2.same} the same`);
        for (const l of r2.lines) { console.log(`     ${l}`); rec.push(`     ${l}`); }
      }
    }
    // before the slow part: a draft, or a missing or placeholder report channel, stops here. The README it makes is thrown away; neither the line nor the README goes into the record
    if (testers) { for (const pf of friend ? platforms : platforms.slice(0, 1)) { x = await node([pkgTool, 'text', '--platform', pf, '--out', join(scratch, 'preflight'), '--build-info', join(tree, 'build_info.json'), '--testers', ...(friend ? ['--friend'] : []), '--channel-file', channelFile]); step(`the testers\' words are final and the report channel is filled${friend ? ` (${pf})` : ''}`, x.code === 0, x.code === 0 ? '' : x.out.trim().split(/\r?\n/).pop().slice(0, 300)); rmSync(join(scratch, 'preflight'), { recursive: true, force: true }); if (x.code !== 0) break; } }

    // the export runs with its own data folders, so it finds its templates there: copied, since a hard link is not possible on every volume
    const placed = linkTemplates(join(scratch, 'userdata'), process.env, { copy: true, only: templatesNeeded(platforms) });
    step('the export templates placed in the build\'s own data folder', placed !== null && placed >= 0, placed === null ? 'no export templates are installed (Godot 4.7.2: Editor, Manage Export Templates)' : `${placed} file(s)`);
    x = await run(godot, ['--headless', '--path', tree, '--import'], { below: true, limitMs: 10 * 60 * 1000, env: playEnv(scratch) }); step('import', x.code === 0, `exit ${x.code}`);
    // the project's own bench: the hash every exported program must print (the same game data, the same seed)
    const b1 = await run(godot, ['--headless', '--path', tree, '--fixed-fps', '60', '--', '--seed=4', `--frames=${frames}`, '--bench'], { below: true, env: playEnv(scratch) });
    const h1 = hashLine(b1.out);
    step('the project\'s own bench prints a gameplay hash', !!h1, h1 || 'none');

    for (const platform of platforms) {
      const n = names(c8, platform, audience, switched, lan), program = PROGRAMS[platform];
      const exp = join(scratch, 'export-' + platform); mkdirSync(exp, { recursive: true });
      const pkg = join(scratch, 'pkg-' + platform, n.folder); mkdirSync(pkg, { recursive: true });
      const mac = platform === 'macos';
      const target = mac ? join(exp, 'orb-combat-ex.zip') : join(exp, program);
      x = await run(godot, ['--headless', '--path', tree, '--export-release', PRESETS[platform], target], { below: true, env: tempEnv(playEnv(scratch), join(scratch, 'tmp')) });
      step(`export "${PRESETS[platform]}" (release, Compatibility, ${mac ? 'universal, ad-hoc signed, not notarized' : 'x86_64, pck embedded'})`, x.code === 0 && existsSync(target), existsSync(target) ? `${statSync(target).size} bytes` : `exit ${x.code}: ${x.out.trim().split(/\r?\n/).pop()}`);
      // the Mac export is a zip holding the app: it is unpacked into the package folder, and the game's data is its pack inside the app
      if (mac) {
        const winTarX = join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'tar.exe');
        const u = existsSync(winTarX) ? spawnSync(winTarX, ['-xf', target, '-C', pkg], { encoding: 'utf8' }) : spawnSync('unzip', ['-q', target, '-d', pkg], { encoding: 'utf8' });
        step('macos: the app unpacked into the package folder', u.status === 0 && existsSync(join(pkg, MAC_EXECUTABLE)) && existsSync(join(pkg, MAC_PACK)), u.status === 0 ? program : String(u.stderr || u.error).slice(0, 160));
      }
      const bin = mac ? join(pkg, MAC_PACK) : target;
      { const broken = existsSync(bin) ? exportProblems(bin, x.out) : []; if (broken.length) { step('the export is sound', false, broken[0]); throw new Error(refusal(broken)); } }
      let benchLine = '';
      if (canPlay(platform, process.platform)) {
        const b2 = await run(bin, ['--headless', '--fixed-fps', '60', '--', '--seed=4', `--frames=${frames}`, '--bench'], { cwd: exp, below: true, env: playEnv(scratch) });
        const h2 = hashLine(b2.out);
        step(`the ${platform} program's bench prints the same gameplay hash as the project's`, !!h1 && h1 === h2, `${h1 || 'none'} | ${h2 || 'none'}`);
        benchLine = `bench ${h2} (the program was played here)`;
      } else {
        benchLine = mac ? `bench: the Mac program was NOT played here; the project's own bench on this PC printed ${h1}. THIS PROGRAM HAS NOT BEEN STARTED ON A MAC: the first to open it is the person it is sent to, unless a Mac runner starts the same commit first`
          : `bench: the ${platform} program was NOT played on this PC (it is not a ${process.platform === 'win32' ? 'Windows' : 'Linux'} program); the project's own bench here printed ${h1}${testers ? '. NOBODY HAS STARTED THIS PROGRAM: a person starts it on its own kind of machine before it is handed on' : ', and the desktop-builds.yml run plays the Linux program on a Linux runner and compares its hash'}`;
        console.log(`note ${benchLine}`);
        rec.push(`note ${benchLine}`);
      }

      const notice = testers ? [] : ['--notice', OWNER_NOTICE, '--private'];
      x = await node([pkgTool, 'text', '--platform', platform, '--out', pkg, '--build-info', join(tree, 'build_info.json'), ...(testers ? ['--testers', ...(friend ? ['--friend'] : []), '--channel-file', channelFile] : notice), ...(lan ? ['--net'] : []), ...(online.online ? ['--online'] : [])]); step(`${platform}: README.txt, NOTICES.txt and build_info.json (${testers ? "the testers' words" : 'owner notice, ORB-PRIVATE line'}${lan ? ', the network paragraph' : ''})`, x.code === 0, x.out.trim().split(/\r?\n/).pop());
      if (lan) {
        for (const f of kit.files) writeFileSync(join(pkg, f.name), f.bytes);
        step(`LAN: ${LAN_KIT.join(', ')} placed beside the game (Netcode's files, byte for byte; the note passed by Legal, RL-382)`, kit.files.length === LAN_KIT.length);
      }
      {
        // the safety switches, read back out of the built program's own data (not the tree's file): lock on, capture hook off, the testers' menu flag as the audience, and for testers the developer keys off
        const tf = JSON.parse(readFileSync(join(tree, 'ui', 'data', 'features.json'), 'utf8')).features || {};
        const want = { lock_reduce_flashing: true, capture_hook: false, testers_package: testers, ...(testers ? { dev_keys: false } : {}) };
        const sw = switchReadback(readFileSync(bin), want, tf);
        for (const l of sw.lines) { console.log(`     ${l}`); rec.push(`     ${platform}: ${l}`); }
        step(`${platform}: read from the built program's own data: the safety switches are as the audience needs`, sw.ok, sw.problems.join('; ').slice(0, 300));
      }
      if (switched) { const bytes = readFileSync(bin); for (const f of changed) step(`${platform}: the built program holds ${f.name} ${f.on ? 'on' : 'off'}`, packedHas(bytes, f)); }
      if (trialWanted !== null) {
        let back = { ok: false, problems: ['the pack was not read'], lines: [] };
        try { back = readBack(readFileSync(bin), trialRows, trialChosen); } catch (e) { back = { ok: false, problems: [e.message], lines: [] }; }
        for (const l of back.lines) { console.log(`     ${l}`); rec.push(`     ${platform}: ${l}`); }
        step(`${platform}: read from the built program: the ${trialChosen.length} trial switch(es) asked for are on and the other ${trialRows.length - trialChosen.length} off`, back.ok, back.problems.join('; ').slice(0, 300));
      }
      if (lan) {
        const bytes = readFileSync(bin);
        let back = { ok: false, problems: ['the pack was not read'], lines: [] }, packed = ['the pack was not read'];
        try { back = readBack(bytes, LAN_ROWS, LAN_ROWS); packed = lanPackProblems(packPaths(bytes)); } catch (e) { back = { ok: false, problems: [e.message], lines: [] }; packed = [e.message]; }
        for (const l of back.lines) { console.log(`     ${l}`); rec.push(`     ${platform}: ${l}`); }
        step(`LAN: read from the built program: the horde switch, the planet dials and lan_play are on`, back.ok, back.problems.join('; ').slice(0, 300));
        step('LAN: read from the built program\'s file list: net/lan_link.gd is packed and nothing under net/tools/', packed.length === 0, packed.join('; ').slice(0, 300));
      }
      if (friend) {
        const bytes = readFileSync(bin);
        let back = { ok: false, problems: ['the pack was not read'], lines: [] }, music = ['the pack was not read'];
        try { back = readBack(bytes, friendList.all, friendList.rows); music = musicInPack(packPaths(bytes)); } catch (e) { back = { ok: false, problems: [e.message], lines: [] }; music = [e.message]; }
        for (const l of back.lines) { console.log(`     ${l}`); rec.push(`     ${platform}: ${l}`); }
        step(`${platform}: read from the built program: the ${friendList.rows.length} switches of the friend's list are on and every other trial row off`, back.ok, back.problems.join('; ').slice(0, 300));
        step(`${platform}: read from the built program's file list: no music file is in it`, music.length === 0, music.slice(0, 3).join(', '));
        { const lan = packedValue(bytes, 'lan_play'); step(`${platform}: lan_play is not on in the built program (the friend's copy has no home-network mode: Legal RL-339, RL-455; it reads ${lan === null ? 'absent' : lan})`, lan !== true); }
        // Legal RL-449 (5): the line a flash reading on a CI runner is held against (tools/first-run/friend-program-read.mjs packhash prints the same two lines for its own build; they must be equal)
        if (friendNet) {
          let packed = ['the pack was not read'];
          try { packed = netPackProblems(packPaths(bytes)); } catch (e) { packed = [e.message]; }
          step(`${platform}: read from the built program's file list: net/lan_link.gd is packed and nothing under net/tools/`, packed.length === 0, packed.join('; ').slice(0, 300));
        }
        try { const ph = packListHash(bytes); for (const l of [`pack file list hash (${ph.count} files): ${ph.list}`, `pack content hash: ${ph.content}`]) { console.log(`     ${l}`); rec.push(`     ${platform}: ${l}`); } } catch (e) { step(`${platform}: the pack's file-list hash could not be made`, false, e.message); }
      }
      if (!mac) cpSync(bin, join(pkg, program));
      if (online.online) {
        const out1 = readdirSync(exp).filter((f) => f.toLowerCase().endsWith('.dll'));
        step("ONLINE: the export put the add-on's library beside the program, and no other", out1.join() === ADDON_DLL, out1.join(', ') || 'no library');
        if (out1.includes(ADDON_DLL)) cpSync(join(exp, ADDON_DLL), join(pkg, ADDON_DLL));
        const same = existsSync(join(pkg, ADDON_DLL)) && sha256(join(pkg, ADDON_DLL)) === sha256(join(tree, 'addons', 'webrtc_native', 'lib', ADDON_DLL));
        step("ONLINE: that library is the pinned zip's, byte for byte", same);
        const on = packedValue(readFileSync(bin), 'online_play');
        step(`ONLINE: read from the built program: online_play is ${on === null ? 'absent' : on} (the link is already loaded by lan_play; the add-on makes Online show)`, on !== true);
      }
      // the friend's online copy: the export puts the add-on's library beside the program (inside the app on a Mac), and the package step copied only the program
      if (friendNet) {
        const lib = ADDON_LIBS[platform];
        if (mac) {
          step('macos: the online add-on\'s library is inside the app', existsSync(join(pkg, lib)), lib);
          const note = 'note macos: the app\'s signature was NOT checked here (only a Mac can): .github/workflows/mac-check.yml runs codesign --verify --deep on its own export';
          console.log(note); rec.push(note);
        } else {
          const libs = readdirSync(exp).filter((f) => /\.(dll|so|dylib)$/i.test(f));
          step(`${platform}: the export put the add-on's library beside the program, and no other`, libs.join() === lib, libs.join(', ') || 'no library');
          if (libs.includes(lib)) cpSync(join(exp, lib), join(pkg, lib));
          const from = join(tree, 'addons', 'webrtc_native', 'lib', lib), to = join(pkg, lib);
          const same = existsSync(from) && existsSync(to) && statSync(to).size === statSync(from).size && sha256(to) === sha256(from);
          step(`${platform}: that library is the pinned zip's, by size and sha256`, same, existsSync(to) ? `${lib} ${statSync(to).size} bytes, sha256 ${sha256(to)}` : `${lib} is not in the package folder`);
        }
      }
      { let leaks;   // what no package may carry, friend's or Orb's (tools/pack-leak.mjs)
        try { leaks = packLeaks(packPaths(readFileSync(bin)), pkg); } catch (e) { leaks = [e.message]; }
        step(`${platform}: nothing under net/tools, .private, homework or docs is packed, and no text file holds an absolute path`, !leaks.length, leaks.slice(0, 5).join('; '));
        if (leaks.length) continue; }   // no zip
      mkdirSync(out, { recursive: true });
      const archive = join(out, n.archive);
      rmSync(archive, { force: true });
      const chk = join(scratch, 'check-' + platform); mkdirSync(chk, { recursive: true });
      if (platform === 'windows') {
        // Windows' own tar writes the zip's names with forward slashes, as the zip format has it; PowerShell 5.1's Compress-Archive writes backslashes, which other unzippers (and so an upload tool that unpacks) may take as part of a name
        const z = existsSync(winTar) ? spawnSync(winTar, ['-a', '-cf', archive, '-C', dirname(pkg), basename(pkg)], { encoding: 'utf8' }) : ps(`Compress-Archive -Path '${pkg}' -DestinationPath '${archive}' -CompressionLevel Optimal`);
        step('windows: zipped', z.status === 0 && existsSync(archive), existsSync(archive) ? `${statSync(archive).size} bytes` : String(z.stderr).slice(0, 160));
        const u = ps(`Expand-Archive -Path '${archive}' -DestinationPath '${chk}' -Force`);
        step('windows: unzipped somewhere new, the way a player does', u.status === 0, '');
      } else {
        const runs = mac ? MAC_EXECUTABLE : program;
        writeFileSync(archive, targz(folderEntries(pkg, n.folder, [runs]), mtime));
        step(`${platform}: archived as .tar.gz (the program 0755, the rest 0644)`, existsSync(archive), `${statSync(archive).size} bytes`);
        const modes = readTarGz(readFileSync(archive));
        const prog = modes.find((e) => e.name === `${n.folder}/${runs}`);
        step(`${platform}: the program has its executable bit inside the archive`, !!prog && (prog.mode & 0o111) === 0o111, prog ? prog.mode.toString(8) : 'the program is not in the archive');
        const tx = existsSync(winTar) && process.platform === 'win32' ? spawnSync(winTar, ['-xzf', archive, '-C', chk], { encoding: 'utf8' }) : spawnSync('tar', ['-xzf', archive, '-C', chk], { encoding: 'utf8' });
        step(`${platform}: unpacked somewhere new with the system tar, the way a player does`, tx.status === 0, tx.status === 0 ? '' : String(tx.stderr).slice(0, 160));
      }
      { const beside = besideProblems(chk, n.folder); step(`${platform}: the archive holds the one folder and nothing beside it (RL-320)`, beside.length === 0, beside.join('; ').slice(0, 300)); }
      x = await node([pkgTool, 'verify', '--platform', platform, '--dir', join(chk, n.folder), '--commit', sha, '--locked', testers ? '--testers' : '--no-testers', ...(friend ? ['--friend'] : []), ...(online.online ? ['--online'] : []), ...(friendNet ? ['--online'] : []), ...notice]);
      if (!lan) step(`${platform}: the folder verifies (files, magic bytes, embedded pck, notices, lock, ${testers ? "the testers' words and menu" : 'ORB-PRIVATE line'})`, x.code === 0, x.out.trim().split(/\r?\n/).pop().slice(0, 200));
      else { const wrong = lanVerifyProblems(x.out); step(`${platform}: the folder verify reports exactly the LAN differences (net/ packed; the note and the remover beside the game) and nothing else`, x.code !== 0 && wrong.length === 0, wrong.join(' | ').slice(0, 400)); }

      rec.push(`${platform}: the unpacked folder holds exactly (Legal RL-320 (1)): ${folderListing(join(chk, n.folder)).join(', ')}`);
      const sum = sha256(archive);
      writeFileSync(join(out, `${n.archive}.sha256.txt`), `${sum}  ${n.archive}\n`);
      rec.push('', `file ${n.archive}`, `size ${statSync(archive).size} bytes`, `sha256 ${sum}`, `version ${info.version || 'none'}`, benchLine, '');
      results.push({ platform, archive, sum, size: statSync(archive).size });
    }
    const closing = friend ? `For Orb's named friends, shared to each one's own account only; the sending is Orb's, by hand. Commit this record under docs/tools/runs/${c8}/. Never a public link.` : testers ? `For named outside testers, through the restricted page only; the upload is Orb's, by hand. Commit this record under docs/tools/runs/${c8}/ so tools/store/itch-push.mjs can find the sums. Never a public link.` : 'For Orb and Orb 2 only. Move it by a drive, the home network or a private message. Never a public link.';
    if (switched) rec.push(`NOT EXACTLY MAIN: this build has ${[...changed.map((f) => `${f.name} ${f.on ? 'on' : 'off'}`), ...trialChosen.map((r) => `${r.id} on (trial)`), ...(lan ? ['the LAN changes above (horde, planet dials, lan_play, net/ packed)'] : [])].join(', ')}.`);
    rec.push(closing);
    writeRecord();
    if (testOnly) console.log("\nTEST ONLY: this package used the working tree's packaging tool and is not a build of the commit alone: do not hand it on.");
    for (const q of results) console.log(`\nDONE (${q.platform}): ${q.archive}\n  sha256 ${q.sum}\n  ${q.size} bytes; commit ${c8}; version ${info.version || 'none'}`);
    console.log(`\n  ${closing}`);
  } finally {
    if (!a.includes('--keep-scratch') && !process.exitCode) { try { rmSync(scratch, { recursive: true, force: true }); } catch { /* left for the OS */ } }
  }
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main().catch((e) => { console.error(`desktop-local-build: ${e.message}`); process.exit(1); });
void readdirSync;
