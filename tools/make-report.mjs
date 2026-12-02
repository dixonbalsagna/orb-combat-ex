// "Make my report": one press, one small zip, on Windows, Linux and a Steam Deck (Tools, 2026-12-01; A-TOOLS-05; X-21; Legal G13; docs/tools/make-report.md).
//
//   node make-report.mjs [--from <folder> ...] [--out <folder>] [--no-game-folder]
//   node tools/make-report.mjs --write-launcher <folder>    writes a folder that runs this anywhere: this file, the report scan, "Make my report.cmd" (Windows) and make-my-report.sh (Linux, Deck)
//
// It gathers what the game keeps for a report (its own reports folder: saved matches and the two copied logs) and, from the folder it is run in and each --from folder, a LAN match's saved files and logs:
// only files the game itself writes, by the names in report-scan.json's knownFiles (Legal RL-344 (2)); anything else put in those folders stays where it is.
// It copies; it never changes or deletes an original, and it sends nothing. Each copy is cleaned of folder paths, addresses and this computer's account and machine names (the patterns of report-scan.json,
// the same the game cleans its logs with), then the report scan reads the cleaned copies: a finding left means no zip. The zip stays under the report limits (9 MB in all, 4 MB a file): a long log keeps its
// end, an over-large match file is left out and named in README.txt. Clips are not made here. Nothing it prints holds a folder path or a name. Needs Node.js; Node built-ins and report-scan.mjs only, so a
// copy of this file works with no repository.
import { chmodSync, copyFileSync, existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { deflateRawSync } from 'node:zlib';
import { CONFIG, machineNames, scanText } from './report-scan.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
export const GAME = 'Orb Combat EX';
/** The only names a report takes, in the game's own folder or anywhere else (RL-344 (2)): the list is report-scan.json's knownFiles, which the game's own zip mirrors. */
export const KNOWN = CONFIG.knownFiles.rx.map((r) => new RegExp(r, 'i'));
const README_ROOM = 65536;
/** Legal's RL-344, word for word, in this README and in the game's own zip. */
export const CHECK_FIRST = 'Not everything private can be caught for certain, so look through the files before you send them.';

/** The game's reports folder (user://reports of the exported program) on this kind of machine. Pure. */
export function reportsDir(platform, env, home) {
  const base = platform === 'win32' ? join(env.APPDATA || join(home, 'AppData', 'Roaming'), 'Godot')
    : platform === 'darwin' ? join(home, 'Library', 'Application Support', 'Godot')
      : join(env.XDG_DATA_HOME || join(home, '.local', 'share'), 'godot');
  return join(base, 'app_userdata', GAME, 'reports');
}

const ALLOW = CONFIG.allowLines.rx.map((r) => new RegExp(r));
const BLANK = { windowsUserFolder: '<user>', posixHome: '<user>' };

/** A text with folder paths, addresses and the names taken out, line by line; the engine's own banner lines are left. Pure. */
export function redact(text, names = []) {
  const rules = Object.entries(CONFIG.patterns).map(([id, p]) => [new RegExp(p.rx, 'g'), BLANK[id] || (id === 'driveRoot' ? '<path>' : '<removed>')]);
  const words = names.filter((n) => n && n.length >= 3).map((n) => new RegExp(`(?<![A-Za-z0-9])${n.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}(?![A-Za-z0-9])`, 'gi'));
  return String(text).split('\n').map((l) => {
    if (ALLOW.some((a) => a.test(l.replace(/\r$/, '')))) return l;
    let x = l;
    for (const [rx, to] of rules) x = x.replace(rx, to);
    for (const rx of words) x = x.replace(rx, '<user>');
    return x;
  }).join('\n');
}

/** The end of a long log, from a line start, no more than `max` bytes. Pure. */
export function tailText(text, max) {
  const b = Buffer.from(text, 'utf8');
  if (b.length <= max) return text;
  const head = '[the start of this file was left out to keep the report small]\n';
  const cut = b.subarray(b.length - Math.max(0, max - head.length - 4));
  const nl = cut.indexOf(10);
  return head + cut.subarray(nl >= 0 ? nl + 1 : cut.length).toString('utf8');
}

/** What goes in and what is left out, from [{ name, text, mtime }] already cleaned: logs first, then the newest, within the limits. Pure. */
export function choose(items, cfg = CONFIG) {
  const rank = (i) => (/\.(log|txt)$/i.test(i.name) ? 0 : 1);
  const sorted = [...items].sort((a, b) => rank(a) - rank(b) || b.mtime - a.mtime || a.name.localeCompare(b.name));
  const keep = [], left = [], used = new Set();
  let total = 0;
  for (const i of sorted) {
    let text = i.text;
    if (Buffer.byteLength(text) > cfg.perFileBytes) {
      if (rank(i) !== 0) { left.push(`${i.name}: over ${(cfg.perFileBytes / 1048576).toFixed(0)} MB`); continue; }
      text = tailText(text, cfg.perFileBytes);
    }
    const size = Buffer.byteLength(text);
    if (total + size > cfg.totalBytes - README_ROOM) { left.push(`${i.name}: the report was full (newer files went in first)`); continue; }
    let name = i.name;
    for (let n = 2; used.has(name.toLowerCase()); n++) name = i.name.replace(/(\.[^.]*)?$/, `-${n}$1`);
    used.add(name.toLowerCase());
    total += size;
    keep.push({ name, text, mtime: i.mtime });
  }
  return { keep, left, total };
}

const CRC = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc32 = (b) => { let c = 0xffffffff; for (const v of b) c = CRC[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };

/** A zip of [{ name, data: Buffer }] (deflated, forward slashes, UTF-8 names), the same on every system. */
export function zipBytes(entries, when = new Date()) {
  const time = (when.getHours() << 11) | (when.getMinutes() << 5) | (when.getSeconds() >> 1);
  const date = ((when.getFullYear() - 1980) << 9) | ((when.getMonth() + 1) << 5) | when.getDate();
  const local = [], central = [];
  let at = 0;
  for (const e of entries) {
    const name = Buffer.from(e.name, 'utf8'), packed = deflateRawSync(e.data), crc = crc32(e.data);
    const h = Buffer.alloc(30);
    h.writeUInt32LE(0x04034b50, 0); h.writeUInt16LE(20, 4); h.writeUInt16LE(0x800, 6); h.writeUInt16LE(8, 8); h.writeUInt16LE(time, 10); h.writeUInt16LE(date, 12);
    h.writeUInt32LE(crc, 14); h.writeUInt32LE(packed.length, 18); h.writeUInt32LE(e.data.length, 22); h.writeUInt16LE(name.length, 26);
    const c = Buffer.alloc(46);
    c.writeUInt32LE(0x02014b50, 0); c.writeUInt16LE(20, 4); c.writeUInt16LE(20, 6); h.copy(c, 8, 6, 30); c.writeUInt32LE(at, 42);
    local.push(h, name, packed);
    central.push(c, name);
    at += 30 + name.length + packed.length;
  }
  const cd = Buffer.concat(central), end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(entries.length, 8); end.writeUInt16LE(entries.length, 10); end.writeUInt32LE(cd.length, 12); end.writeUInt32LE(at, 16);
  return Buffer.concat([...local, cd, end]);
}

/** The files of the known names under `root`, at most `depth` folders down (0: the folder itself only). Anything else is left where it is. */
export function findFiles(root, depth = 2) {
  const out = [];
  const walk = (d, n) => {
    let list; try { list = readdirSync(d, { withFileTypes: true }); } catch { return; }
    for (const e of list) {
      const p = join(d, e.name);
      if (e.isDirectory()) { if (n < depth && !/^(node_modules|tree|web|\.git)$/i.test(e.name)) walk(p, n + 1); continue; }
      if (!KNOWN.some((r) => r.test(e.name))) continue;
      try { const s = statSync(p); out.push({ path: p, name: e.name, mtime: s.mtimeMs, size: s.size }); } catch { /* gone */ }
    }
  };
  walk(resolve(root), 0);
  return out;
}

export function readmeText(stamp, keep, left) {
  return [
    `Orb Combat EX: a report, made ${stamp}`,
    '',
    'Nothing in it was sent anywhere. You choose whether to post the zip, and where you were asked to post it.',
    'Folder paths, network addresses and this computer\'s account and machine names were taken out of the copies. Your own files were not changed.',
    CHECK_FIRST,
    '',
    'FILES',
    ...keep.map((f) => `  ${f.name}  ${(Buffer.byteLength(f.text) / 1024).toFixed(0)} KB`),
    ...(left.length ? ['', 'LEFT OUT', ...left.map((l) => `  ${l}`)] : []),
    '',
  ].join('\r\n');
}

export function cmdText() {
  return [
    '@echo off',
    'title Orb Combat EX - make my report',
    'rem Makes one small zip of the game\'s saved matches and logs. Nothing is sent anywhere and your files are not changed.',
    'cd /d "%~dp0"',
    'where node >nul 2>nul',
    'if errorlevel 1 (',
    '  echo This needs Node.js, from nodejs.org.',
    '  echo Without it, send the files yourself: the pause screen names the folder the saved reports go in.',
    ') else (',
    '  node make-report.mjs',
    ')',
    'pause',
    '',
  ].join('\r\n');
}

export function shText() {
  return [
    '#!/bin/sh',
    '# Orb Combat EX: makes one small zip of the game\'s saved matches and logs. Nothing is sent anywhere and your files are not changed.',
    'cd "$(dirname "$0")" || exit 1',
    'if command -v node >/dev/null 2>&1; then',
    '  node make-report.mjs',
    'else',
    '  echo "This needs Node.js, from nodejs.org."',
    '  echo "Without it, send the files yourself: the pause screen names the folder the saved reports go in."',
    'fi',
    'printf "Press Enter to close. "',
    'read -r _ || true',
    '',
  ].join('\n');
}

/** Writes a folder that runs the report on any machine with Node: no path of this PC or of the repository goes into it. */
export function writeLauncher(folder, from = HERE) {
  mkdirSync(folder, { recursive: true });
  for (const f of ['make-report.mjs', 'report-scan.mjs', 'report-scan.json']) copyFileSync(join(from, f), join(folder, f));
  writeFileSync(join(folder, 'Make my report.cmd'), cmdText());
  writeFileSync(join(folder, 'make-my-report.sh'), shText());
  try { chmodSync(join(folder, 'make-my-report.sh'), 0o755); } catch { /* windows */ }
}

/** The whole run. Returns { code, lines }: what to print holds file names only. */
export function make({ froms = [], out = process.cwd(), gameFolder = true, platform = process.platform, env = process.env, home = homedir(), names = machineNames(), now = new Date(), cwd = process.cwd() } = {}) {
  const found = [];
  if (gameFolder) found.push(...findFiles(reportsDir(platform, env, home), 0));
  for (const f of [cwd, ...froms]) found.push(...findFiles(f));
  const seen = new Set(), items = [];
  for (const f of found) {
    let text; try { text = readFileSync(f.path, 'utf8'); } catch { continue; }
    const clean = redact(text, names), key = `${f.name}\0${clean}`;
    if (!seen.has(key)) { seen.add(key); items.push({ name: redact(f.name, names).replace(/[<>]/g, '_'), text: clean, mtime: f.mtime }); }
  }
  if (!items.length) return { code: 3, lines: ['No saved matches or logs were found. In the game, use "Save this match" or the report button, then run this again.'] };
  const { keep, left } = choose(items);
  const p2 = (n) => String(n).padStart(2, '0');
  const stamp = `${now.getFullYear()}${p2(now.getMonth() + 1)}${p2(now.getDate())}-${p2(now.getHours())}${p2(now.getMinutes())}${p2(now.getSeconds())}`;
  const readme = redact(readmeText(stamp, keep, left), names);   // cleaned like the rest: an account named after a word of the page must not stop every report
  // the report scan reads the cleaned copies (G13): anything left means no zip
  const findings = [...keep, { name: 'README.txt', text: readme }].flatMap((f) => scanText(f.text, names).map((h) => `${f.name}:${h.line}: ${h.rule}`));
  if (findings.length) return { code: 1, lines: ['The report scan still finds something private in these lines, so no zip was made:', ...findings.slice(0, 20)] };
  const name = `orb-report-${stamp}.zip`;
  if (existsSync(join(out, name))) return { code: 3, lines: [`${name} is there already: wait a second and run it again.`] };
  mkdirSync(out, { recursive: true });
  const zip = zipBytes([{ name: 'report/README.txt', data: Buffer.from(readme) }, ...keep.map((f) => ({ name: `report/${f.name}`, data: Buffer.from(f.text) }))], now);
  writeFileSync(join(out, name), zip);
  return { code: 0, name, lines: [`Made ${name} in this folder: ${keep.length} file(s), ${(zip.length / 1024).toFixed(0)} KB. The report scan found nothing private in it.`, ...(left.length ? [`Left out: ${left.length} file(s), named in README.txt inside the zip.`] : []), 'Nothing was sent anywhere.'] };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const all = (n) => a.reduce((l, v, i) => (v === n && i + 1 < a.length ? [...l, a[i + 1]] : l), []);
  const known = new Set(['--from', '--out', '--no-game-folder', '--write-launcher']);
  const bad = a.filter((v, i) => v.startsWith('--') ? !known.has(v) : !['--from', '--out', '--write-launcher'].includes(a[i - 1]));
  if (bad.length) { console.error('usage: node make-report.mjs [--from <folder> ...] [--out <folder>] [--no-game-folder] | --write-launcher <folder>'); process.exit(2); }
  try {
    const wl = all('--write-launcher')[0];
    if (wl) { writeLauncher(resolve(wl)); console.log('Wrote the report launcher: "Make my report.cmd" and make-my-report.sh, with the files they run.'); process.exit(0); }
    const r = make({ froms: all('--from').map((f) => resolve(f)), out: resolve(all('--out')[0] || process.cwd()), gameFolder: !a.includes('--no-game-folder') });
    for (const l of r.lines) (r.code ? console.error : console.log)(l);
    process.exit(r.code);
  } catch (e) { console.error(`make-report: ${redact(e.message, machineNames())}`); process.exit(1); }
}
