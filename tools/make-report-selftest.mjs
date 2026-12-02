// Self-test of tools/make-report.mjs (A-TOOLS-05): the game folder of each system, the cleaning, the limits, the zip, the report scan on what comes out, and the launcher folder run on its own.
//   node tools/make-report-selftest.mjs
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, utimesSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { hostname, tmpdir, userInfo } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateRawSync } from 'node:zlib';
import { CONFIG, machineNames, scanPaths, scanSizes } from './report-scan.mjs';
import { CHECK_FIRST, choose, cmdText, readmeText, KNOWN, make, redact, reportsDir, shText, tailText, writeLauncher, zipBytes, GAME } from './make-report.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO = resolve(HERE, '..');
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const slash = (p) => p.split(String.fromCharCode(92)).join('/');
const BS = String.fromCharCode(92);
// a made-up path is joined at run time: written whole in a source line, the content screen would take it for a real person's folder
const made = (...parts) => parts.join('/');

/** The entries of a zip, read through its central directory. */
function unzip(buf) {
  const end = buf.lastIndexOf(Buffer.from([0x50, 0x4b, 0x05, 0x06]));
  let at = buf.readUInt32LE(end + 16);
  const out = new Map();
  for (let i = 0; i < buf.readUInt16LE(end + 10); i++) {
    const method = buf.readUInt16LE(at + 10), size = buf.readUInt32LE(at + 20), nl = buf.readUInt16LE(at + 28), el = buf.readUInt16LE(at + 30), cl = buf.readUInt16LE(at + 32), off = buf.readUInt32LE(at + 42);
    const name = buf.subarray(at + 46, at + 46 + nl).toString('utf8'), start = off + 30 + buf.readUInt16LE(off + 26) + buf.readUInt16LE(off + 28);
    const raw = buf.subarray(start, start + size);
    out.set(name, method === 8 ? inflateRawSync(raw) : raw);
    at += 46 + nl + el + cl;
  }
  return out;
}

const tmp = mkdtempSync(join(tmpdir(), 'mkr-'));
try {
  check('the game folder is the exported program\'s on Windows, Linux (and a Deck) and a Mac', slash(reportsDir('win32', { APPDATA: 'A' }, 'H')) === `A/Godot/app_userdata/${GAME}/reports` && slash(reportsDir('linux', {}, 'H')) === `H/.local/share/godot/app_userdata/${GAME}/reports` && slash(reportsDir('linux', { XDG_DATA_HOME: 'X' }, 'H')) === `X/godot/app_userdata/${GAME}/reports` && slash(reportsDir('darwin', {}, 'H')) === `H/Library/Application Support/Godot/app_userdata/${GAME}/reports`);
  check('the game\'s name is the one the project exports under', readFileSync(join(REPO, 'project.godot'), 'utf8').includes(`config/name="${GAME}"`));
  const dirty = [`at C:${BS}Users${BS}somebody${BS}AppData${BS}x.json`, `home ${made('', 'home', 'deck', 'games')}`, `drive ${made('D:', 'games', 'x')}`, 'peer 192.168.1.20 and 127.0.0.1', 'mail a.b@example.org', 'Godot Engine v4.7.2.stable', 'hello Zebulon and ZEBULON-PC'].join('\n');
  const clean = redact(dirty, ['Zebulon', 'ZEBULON-PC']);
  check('a copy loses folder paths, drives, addresses, mail and the names; the engine\'s banner and 127.0.0.1 stay', !/somebody|deck|D:|192\.168|example\.org|zebulon/i.test(clean) && clean.includes('<user>') && clean.includes('127.0.0.1') && clean.includes('Godot Engine v4.7.2.stable'), clean);
  check('a long log keeps its end from a whole line, and says so', (() => { const t = Array.from({ length: 5000 }, (_, i) => `line ${i}`).join('\n'); const x = tailText(t, 2000); return Buffer.byteLength(x) <= 2000 && x.startsWith('[the start of this file was left out') && x.endsWith('line 4999') && /\nline \d+\n/.test(x); })());
  const mb = 1048576;
  const many = [{ name: 'log-this-run.log', text: 'a'.repeat(5 * mb), mtime: 1 }, { name: 'big.json', text: 'b'.repeat(5 * mb), mtime: 9 }, ...Array.from({ length: 6 }, (_, i) => ({ name: `solo-${i}.json`, text: 'c'.repeat(2 * mb), mtime: 100 + i }))];
  const ch = choose(many);
  check('within the limits: the log first (cut to a file\'s limit), then the newest; an over-large match file and what does not fit are named', ch.keep[0].name === 'log-this-run.log' && Buffer.byteLength(ch.keep[0].text) <= CONFIG.perFileBytes && ch.keep[1].name === 'solo-5.json' && ch.total <= CONFIG.totalBytes && scanSizes(ch.keep.map((f) => ({ file: f.name, size: Buffer.byteLength(f.text) }))).length === 0 && ch.left.some((l) => l.startsWith('big.json: over 4 MB')) && ch.left.some((l) => /solo-0\.json: the report was full/.test(l)));
  check('two files of one name and different content both go in', choose([{ name: 'a.log', text: '1', mtime: 2 }, { name: 'a.log', text: '2', mtime: 1 }]).keep.map((f) => f.name).join() === 'a.log,a-2.log');
  const z = unzip(zipBytes([{ name: 'report/a.txt', data: Buffer.from('hello '.repeat(100)) }, { name: 'report/é.txt', data: Buffer.from('x') }]));
  check('the zip reads back: names with forward slashes, the same bytes', z.get('report/a.txt').toString() === 'hello '.repeat(100) && z.get('report/é.txt').toString() === 'x');

  // a whole run, as a person's: a made game folder for this system, a LAN folder to run in, and the launcher written from this repository
  const home = join(tmp, 'home');
  const env = { ...process.env, APPDATA: join(tmp, 'appdata'), XDG_DATA_HOME: join(tmp, 'xdg'), HOME: home, USERPROFILE: home };
  const game = reportsDir(process.platform, env, home);
  mkdirSync(game, { recursive: true });
  const me = userInfo().username, pc = hostname();
  const solo = 'solo-1a2b3c4d-main-20261201-120000-save.json';
  writeFileSync(join(game, solo), JSON.stringify({ kind: 'orb-solo-match', note: `C:${BS}Users${BS}${me}${BS}x`, replay: { seed: 4, ticks: 10 } }));
  writeFileSync(join(game, 'log-last-run.log'), `Godot Engine v4.7.2.stable\nloaded ${made('', 'home', me, 'games')} on ${pc} from 10.0.0.7\n`);
  const lan = join(tmp, 'launcher');
  writeLauncher(lan);
  mkdirSync(join(lan, 'saved'), { recursive: true });
  writeFileSync(join(lan, 'saved', 'lan-1a2b3c4d-old-20261201-120500-report.json'), '{"kind":"orb-lan-match"}');
  writeFileSync(join(lan, 'lan-log-old.txt'), 'ping 12 ms\n');
  writeFileSync(join(lan, 'my-diary.txt'), 'not for anyone');
  // things a person might drop into the game's own folder: none of them is the game's, so none goes in (RL-344 (2))
  writeFileSync(join(game, 'my-note.txt'), 'a private note');
  writeFileSync(join(game, 'passwords.json'), '{}');
  mkdirSync(join(game, 'old'), { recursive: true });
  writeFileSync(join(game, 'old', 'solo-1a2b3c4d-main-20261101-120000-save.json'), '{"an":"older copy a person filed away"}');
  const before = readFileSync(join(game, solo), 'utf8');
  const files = ['make-report.mjs', 'report-scan.mjs', 'report-scan.json', 'Make my report.cmd', 'make-my-report.sh'];
  check('the launcher folder holds the two scripts and what they run, and no path of this PC or of the repository', files.every((f) => existsSync(join(lan, f))) && ['Make my report.cmd', 'make-my-report.sh'].every((f) => { const t = readFileSync(join(lan, f), 'utf8'); return !t.includes(REPO) && !slash(t).includes(slash(REPO)) && !/[A-Za-z]:[\\/]|\/home\/|Breakers/.test(t); }));
  check('the Windows script has Windows line ends and pauses; the shell script has none and says what to do without Node', !/[^\r]\n/.test(cmdText()) && cmdText().includes('pause') && !shText().includes('\r') && shText().startsWith('#!/bin/sh') && /without it/i.test(shText()) && /without it/i.test(cmdText()));
  const r = spawnSync(process.execPath, [join(lan, 'make-report.mjs')], { cwd: lan, env, encoding: 'utf8', timeout: 60000 });
  const zips = readdirSync(lan).filter((f) => /^orb-report-\d{8}-\d{6}\.zip$/.test(f));
  check('run from the launcher folder alone, with no repository: one zip beside it', r.status === 0 && zips.length === 1, `${r.status} ${r.stderr}${r.stdout}`);
  const said = `${r.stdout}${r.stderr}`;
  check('what it prints holds no folder path and no account or machine name', !said.includes(tmp) && !slash(said).includes(slash(tmp)) && ![me, pc].filter((n) => n.length >= 3).some((n) => new RegExp(`(?<![A-Za-z0-9])${n}(?![A-Za-z0-9])`, 'i').test(said)) && !/[A-Za-z]:[\\/]|\/home\//.test(said), said);
  if (zips.length === 1) {
    const buf = readFileSync(join(lan, zips[0])), entries = unzip(buf);
    const names = [...entries.keys()].sort().join();
    check('the zip holds the game folder\'s saves and logs, the LAN files and a README, and not the stranger\'s file', names === ['report/README.txt', 'report/lan-1a2b3c4d-old-20261201-120500-report.json', 'report/lan-log-old.txt', 'report/log-last-run.log', `report/${solo}`].sort().join(), names);
    const x = join(tmp, 'unzipped');
    mkdirSync(x, { recursive: true });
    for (const [n, data] of entries) writeFileSync(join(x, n.split('/').pop()), data);
    const scan = scanPaths([x], { names: machineNames() });
    check('the report scan (G13) runs on what came out and finds nothing, within the limits', scan.files.length === 5 && scan.findings.length === 0 && buf.length < 10 * mb, JSON.stringify(scan.findings.map((f) => `${f.rule}:${f.line}`)));
    check('the cleaned match file is still JSON and the originals are untouched', JSON.parse(entries.get(`report/${solo}`).toString()).replay.seed === 4 && readFileSync(join(game, solo), 'utf8') === before);
  }
  const bare = join(tmp, 'bare');
  mkdirSync(bare, { recursive: true });
  const none = spawnSync(process.execPath, [join(HERE, 'make-report.mjs'), '--no-game-folder'], { cwd: bare, env, encoding: 'utf8', timeout: 60000 });
  check('nothing to gather: exit 3, says what to press, writes nothing', none.status === 3 && /Save this match/.test(none.stderr) && readdirSync(bare).length === 0);
  check('a wrong word is a usage error', spawnSync(process.execPath, [join(HERE, 'make-report.mjs'), '--send'], { cwd: bare, env, encoding: 'utf8', timeout: 60000 }).status === 2);
  const odd = join(tmp, 'odd');
  mkdirSync(odd, { recursive: true });
  writeFileSync(join(odd, 'lan-log-main.txt'), 'Orb Combat EX report\n');
  check('an account named after a word of the page does not stop the report', make({ cwd: odd, out: odd, gameFolder: false, names: ['Orb', 'report'] }).code === 0);
  check("the README carries Legal's look-before-you-send sentence word for word, after the line that says what was taken out (RL-344)", (() => {
    const row = readFileSync(join(REPO, 'docs', 'legal', 'review-log.md'), 'utf8').split(String.fromCharCode(10)).find((l) => l.startsWith('| RL-344 |')) || '';
    const t = readmeText('S', [], []).split(String.fromCharCode(13, 10));
    const at = t.indexOf(CHECK_FIRST);
    return row.includes(`'${CHECK_FIRST}'`) && at > 0 && t[at - 1].includes('were taken out of the copies');
  })());
  {
    const takes = (n) => KNOWN.some((r) => r.test(n));
    const mine = ['solo-1a2b3c4d-main-20261201-120000-save.json', 'solo-unknown-main-20261201-120000-over-2.json', 'lan-dev-old-20261201-120000-report.json', 'lan-1a2b3c4d-main-20261201-120000-pause.json', 'lan-1a2b3c4d-main-20261201-120000-test.json', 'lan-log-main.txt', 'orb-first-play-20261201-1200.json', 'log-this-run.log', 'log-last-run.log'];
    const theirs = ['my-note.txt', 'passwords.json', 'README.txt', 'solo-notes.json', 'solo-1a2b3c4d-main-20261201-120000-save.json.bak', 'log-old-run.log', 'x-lan-log-main.txt', 'report-scan.json'];
    check("the known names are the game's own and nothing else", mine.every(takes) && theirs.every((n) => !takes(n)), [...mine.filter((n) => !takes(n)), ...theirs.filter(takes)].join(', '));
    const rec = readFileSync(join(REPO, 'render', 'core', 'match_recorder.gd'), 'utf8'), lanGd = readFileSync(join(REPO, 'net', 'lan.gd'), 'utf8');
    check("the names the game's recorder and the network save under are still the ones the list was written for", rec.includes('"solo-%s-main-%04d%02d%02d-%02d%02d%02d-%s.json"') && lanGd.includes('"lan-%s-%s-%s-%s" % [commit if commit != "" else "dev", doc.pc, stamp, reason]'));
  }
  check('the tool takes nothing from the network', !/node:(http|https|net|dgram|tls)|fetch\(/.test(readFileSync(join(HERE, 'make-report.mjs'), 'utf8')));
  // the launcher's own script, run as a person's double-click would (no key press waits: the input is empty)
  rmSync(join(lan, zips[0] || 'none'), { force: true });
  const sc = process.platform === 'win32' ? spawnSync('".\\Make my report.cmd"', { shell: true, cwd: lan, env, input: '\r\n', encoding: 'utf8', timeout: 90000 }) : spawnSync('sh', ['make-my-report.sh'], { cwd: lan, env, input: '\n', encoding: 'utf8', timeout: 90000 });
  check('this system\'s own launcher script makes the zip', readdirSync(lan).some((f) => /^orb-report-.*\.zip$/.test(f)), `${sc.status} ${sc.stdout}${sc.stderr}`.slice(0, 400));
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
console.log(failed ? `make report self-test FAILED: ${failed} of ${ran}` : `make report self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
