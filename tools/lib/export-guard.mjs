// The export guard (Tools, 2026-12-07; the EP's brief after Animation lost a two-hour capture and World hit the same).
// The trap: every export writes its settings through <temp>/tmpproject.binary. Two exports at once share that file; the one that cannot open it still EXITS 0 and writes a pack whose
// project.binary is empty, and the game never starts. Two guards:
//   tempEnv(dir)                 an environment with TEMP, TMP and TMPDIR in a new folder of this export's own (tools/godot-run.sh does the same for exports started through it)
//   exportProblems(out, log)     what is wrong with an export: the log's lines, and the pack itself. [] when it is sound. A capture must not start while it says anything.
//
//   node tools/lib/export-guard.mjs <exported index.html, .pck or program> [--log <export log>]      exit 0 sound, 1 broken (says why), 2 wrong use
import { closeSync, existsSync, mkdirSync, mkdtempSync, openSync, readFileSync, readSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

export function tempEnv(base = process.env, parent = tmpdir()) {
  mkdirSync(parent, { recursive: true });
  const dir = mkdtempSync(join(parent, 'export-tmp-'));
  return { ...base, TEMP: dir, TMP: dir, TMPDIR: dir };
}

// lines of an export log that mean the pack cannot be trusted, whatever the exit code says
const BAD_LINE = /tmpproject\.binary|Couldn't save project\.binary|Failed to export project|Cannot export project|Project export for preset .* failed|Condition "err != OK" is true.*(pack|export)/i;
export const logProblems = (text) => [...new Set(String(text || '').split(/\r?\n/).map((l) => l.replace(/\u001b\[[0-9;]*m/g, '').trim()).filter((l) => BAD_LINE.test(l)))].slice(0, 3);

// the pack's own directory (Godot's GDPC format; version 3 and later keep the directory's offset at byte 32): { name: size }
export function packEntries(file) {
  const fd = openSync(file, 'r');
  try {
    const at = (pos, len) => { const b = Buffer.alloc(len); if (readSync(fd, b, 0, len, pos) !== len) throw new Error('the pack is cut short'); return b; };
    const head = at(0, 96);
    if (head.toString('latin1', 0, 4) !== 'GDPC') throw new Error('not a Godot pack (no GDPC at its start)');
    let p = head.readUInt32LE(4) >= 3 ? Number(head.readBigUInt64LE(32)) : 96;
    const count = at(p, 4).readUInt32LE(0); p += 4;
    if (count > 1e6) throw new Error('the pack directory cannot be read');
    const out = {};
    for (let i = 0; i < count; i++) {
      const len = at(p, 4).readUInt32LE(0); p += 4;
      if (len > 4096) throw new Error('the pack directory cannot be read');
      const name = at(p, len).toString('utf8').replace(/\0+$/, '').replace(/^res:\/\//, ''); p += len;
      out[name] = Number(at(p + 8, 8).readBigUInt64LE(0)); p += 8 + 8 + 16 + 4;
    }
    return out;
  } finally { closeSync(fd); }
}

export function packProblems(pck) {
  if (!existsSync(pck)) return [`there is no pack: ${pck}`];
  if (statSync(pck).size === 0) return [`the pack is empty: ${pck}`];
  let entries;
  try { entries = packEntries(pck); } catch (e) { return [`the pack is broken (${e.message}): ${pck}`]; }
  const size = entries['project.binary'];
  if (size === undefined) return [`the pack has no project.binary, so the game cannot start: ${pck}`];
  if (size === 0) return [`the pack's project.binary is EMPTY, so the game cannot start (two exports sharing one temp folder do this): ${pck}`];
  return [];
}

// out: the page (.html: the pack beside it), a .pck, or a program (its pack is embedded or beside it; an embedded one is judged by the log only)
export function exportProblems(out, log) {
  const problems = logProblems(log).map((l) => `the export log says: ${l.slice(0, 220)}`);
  if (!existsSync(out)) return [`the export wrote no ${out}`, ...problems];
  const pck = /\.pck$/i.test(out) ? out : out.replace(/\.[^./\\]*$/, '') + '.pck';
  if (/[.]html?$/i.test(out)) problems.push(...pageProblems(out));
  else if (/\.pck$/i.test(out) || existsSync(pck)) problems.push(...packProblems(pck));
  return problems;
}

// for a folder about to be served to a browser: every page with a pack beside it. A folder with no Godot page (a mock page) has nothing to judge.
export function siteProblems(dir, page = '/index.html') {
  let path = String(page).split(/[?#]/)[0].replace(/^[/]+/, '');   // the address asked for: no query; a folder means its index.html
  if (!/[.]html?$/i.test(path)) path = join(path, 'index.html');
  const html = join(dir, path);
  return existsSync(html) ? pageProblems(html) : [];
}

// a pack is judged when the page is one of the engine's own (it must have a sound one), or when the file beside the page is a pack by its own first bytes
function pageProblems(html) {
  const pck = html.replace(/[.]html?$/i, '.pck');
  const godot = /GODOT_CONFIG|\.startGame\(/.test(readFileSync(html, 'utf8')) || (existsSync(pck) && readFileSync(pck).toString('latin1', 0, 4) === 'GDPC');
  return godot ? packProblems(pck) : [];
}

export const refusal = (problems) => `BROKEN EXPORT, nothing was captured or handed on:\n  ${problems.join('\n  ')}\nExport again into a new folder (tools/godot-run.sh gives each export its own temp folder).`;

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const a = process.argv.slice(2);
  const i = a.indexOf('--log');
  const logFile = i >= 0 ? a.splice(i, 2)[1] : null;
  if (a.length !== 1 || (i >= 0 && !logFile)) { console.error('usage: node tools/lib/export-guard.mjs <exported index.html, .pck or program> [--log <export log>]'); process.exit(2); }
  if (logFile && !existsSync(logFile)) { console.error(`no such log: ${logFile}`); process.exit(2); }
  const p = exportProblems(resolve(a[0]), logFile ? readFileSync(logFile, 'utf8') : '');
  if (p.length) { console.error(refusal(p)); process.exit(1); }
  console.log(`export ok: ${a[0]}`);
}
