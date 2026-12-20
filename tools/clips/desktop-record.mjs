// The record of a recording of the exported desktop program, and nothing else of it (A-MARKET-03; the EP, 2026-12-01: the recording shows fighters, so no frame or clip is ever kept as an artifact).
//   node tools/clips/desktop-record.mjs --frames <folder> --program <file> --commit <sha> --asked <frames> --out <folder> [--bench "<line>"] [--motion "<line>"] [--clip <the reading kit's clip.json>]
// With --clip (Legal RL-348): the record says the flashing warning came before any fight and was pressed by script; a recording where it did not is a finding (G6), said in the record, and exit 1. It also names
// the two edits the build was made with (the Reduce flashing lock and the testers' menu), read from the program's own data, so nobody takes the run for the full program or for a package.
// With --kit-record (the reading kit's record.txt): the record prints, whole, the override.cfg the kit put beside its own temporary copy of the program (RL-326's term). Anything in it beyond the two display-size
// lines, or no such file in the kit's record, is a finding.
// Writes record.json and record.md into --out: how many frames the program wrote, their size in pixels, their bytes, one checksum over all of them, the program's checksum and the commit. No picture, no frame
// name list. Exit 0 when frames were recorded, 1 when none were (that is the finding: the movie writer did not record) or their sizes differ, 2 on a usage error.
import { createHash } from 'node:crypto';
import { closeSync, mkdirSync, openSync, readFileSync, readSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { packedValue } from '../desktop-local-build.mjs';

/** The width and height of a PNG from its first bytes, or null. Pure. */
export function pngSize(head) {
  if (head.length < 24 || head.readUInt32BE(0) !== 0x89504e47 || head.toString('latin1', 12, 16) !== 'IHDR') return null;
  return { w: head.readUInt32BE(16), h: head.readUInt32BE(20) };
}

/** What the frames folder holds: { frames, bytes, sizes: ['1152x648'], sha256 } where sha256 is over each frame's own checksum, in name order. Reads one frame at a time. */
export function measure(dir) {
  const names = readdirSync(dir).filter((n) => /\.png$/i.test(n)).sort();
  const all = createHash('sha256'), sizes = new Set();
  let bytes = 0;
  for (const n of names) {
    const p = join(dir, n), data = readFileSync(p), s = pngSize(data);
    sizes.add(s ? `${s.w}x${s.h}` : 'not a PNG');
    bytes += data.length;
    all.update(`${createHash('sha256').update(data).digest('hex')}\n`);
  }
  return { frames: names.length, bytes, sizes: [...sizes].sort(), sha256: names.length ? all.digest('hex') : null };
}

const fileSha = (p) => {
  const h = createHash('sha256'), b = Buffer.alloc(1 << 20), fd = openSync(p, 'r');
  try { for (let n; (n = readSync(fd, b, 0, b.length, null)) > 0;) h.update(b.subarray(0, n)); } finally { closeSync(fd); }
  return h.digest('hex');
};

/** What the record says about the warning, from the reading kit's clip.json (null when there is none). { ok, line }. Pure. */
export function warningNote(clip, screen = 'the hidden screen the job started itself') {
  const w = clip && clip.warningFrame, m = clip && clip.matchFrom;
  if (Number.isInteger(w) && Number.isInteger(m) && w >= 0 && w < m) {
    return { ok: true, line: `the flashing warning came before any fight (frame ${w}; the fight is read from frame ${m}) and "I understand, start" was pressed by script, on ${screen}; player one is played by the script's fixed key pattern, not by a person or the computer` };
  }
  return { ok: false, line: `FINDING (G6): the recording does not show the flashing warning before the fight (warning frame ${Number.isInteger(w) ? w : 'none'}, fight from frame ${Number.isInteger(m) ? m : 'none'})` };
}

/** The two edits the recorded build was made with, from what the program's own data holds (true, false or null each). { ok, line }: ok only when both read true, as the workflow made them. Pure. */
export function buildLine(lock, testers) {
  const read = (v) => (v === null || v === undefined ? 'not found' : String(v));
  const ok = lock === true && testers === true;
  const what = `two edits to the project: the Reduce flashing lock (lock_reduce_flashing ${read(lock)} in the program's data) and the testers' menu, which hides the modes testers cannot use (testers_package ${read(testers)})`;
  return { ok, line: ok ? `NOT the full program, and NOT a package anyone gets: this build was made for the run with ${what}.` : `FINDING: this build should have been made with ${what}; it does not read so.` };
}

/** The override.cfg the reading kit says it used, taken from the kit's own record.txt (which prints it whole). { ok, lines, line }: ok only when it holds [display] and the two viewport size lines. Pure. */
export function settingsFile(kitRecord) {
  const all = String(kitRecord || '').split(/\r?\n/);
  const at = all.findIndex((l) => l.includes('The file, whole (override.cfg):'));
  const lines = [];
  for (let i = at + 1; at >= 0 && i < all.length; i++) { const m = /^\s*\| (.*)$/.exec(all[i]); if (!m) break; lines.push(m[1].trim()); }
  const ok = lines.length === 3 && lines[0] === '[display]' && /^window\/size\/viewport_width=\d+$/.test(lines[1]) && /^window\/size\/viewport_height=\d+$/.test(lines[2]);
  const line = !lines.length ? 'FINDING: the kit\'s record does not print the settings file (override.cfg) it used'
    : ok ? "A settings file, override.cfg, was put beside the script's own temporary copy of the program (never in a package), only to set the picture's size (Legal RL-326). The file, whole:"
      : 'FINDING: the settings file (override.cfg) holds more than the two display-size lines RL-326 allows. The file, whole:';
  return { ok, lines, line };
}

/** The record's text for a person. Pure. */
export function recordText(r) {
  return [
    '# A recording of the exported desktop program: the record only',
    '',
    r.recorded ? `The movie writer recorded ${r.recording.frames} frames (asked ${r.asked}) at ${r.recording.sizes.join(', ')}, ${r.recording.bytes} bytes in all.` : 'The movie writer recorded NO frame in this release export.',
    `Commit ${r.commit}. Program sha256 ${r.program.sha256}, ${r.program.bytes} bytes.`,
    ...(r.build ? [r.build] : []),
    ...(r.recorded ? [`Checksum over all frames ${r.recording.sha256}.`] : []),
    ...(r.bench ? [`The program's headless test: ${r.bench}`] : []),
    ...(r.motion ? [`Does the picture move: ${r.motion}`] : []),
    ...(r.note ? [`How it was started: ${r.note}`] : []),
    ...(r.settings ? ['', r.settings.line, ...(r.settings.lines.length ? ['', ...r.settings.lines.map((l) => `    ${l}`)] : [])] : []),
    '',
    'No frame, clip or program was kept: the recording shows fighters, and a public repository\'s artifacts can be downloaded by others.',
    '',
  ].join('\n');
}

export function makeRecord({ frames, program, commit, asked, bench, motion, note, build, settings }) {
  const recording = measure(frames);
  return { commit, program: { sha256: fileSha(program), bytes: statSync(program).size }, asked, recorded: recording.frames > 0, recording, ...(bench ? { bench } : {}), ...(motion ? { motion } : {}), ...(note ? { note } : {}), ...(build ? { build } : {}), ...(settings ? { settings: { line: settings.line, lines: settings.lines } } : {}), kept: 'this record only' };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (n) => { const i = a.indexOf(n); return i >= 0 && i + 1 < a.length ? a[i + 1] : null; };
  const frames = opt('--frames'), program = opt('--program'), commit = opt('--commit'), asked = Number(opt('--asked')), out = opt('--out');
  if (!frames || !program || !commit || !out || !Number.isInteger(asked) || asked <= 0) { console.error('usage: node tools/clips/desktop-record.mjs --frames <folder> --program <file> --commit <sha> --asked <frames> --out <folder> [--bench <line>] [--motion <line>] [--clip <file> --kit-record <file>]'); process.exit(2); }
  if (resolve(out) === resolve(frames)) { console.error('desktop-record: --out must not be the frames folder (what is uploaded holds no frame)'); process.exit(2); }
  const clipFile = opt('--clip');
  const screen = opt('--screen') || undefined;            // Windows runner (RL-449): 'a GitHub-hosted runner's own desktop, which nobody can watch'
  const sizeArg = opt('--size-arg');                       // the size was asked of the program by its own --resolution argument, so there is no settings file to read
  let warning = null;
  if (clipFile) { let clip = null; try { clip = JSON.parse(readFileSync(clipFile, 'utf8')); } catch { /* no clip file: a finding below */ } warning = warningNote(clip, screen); }
  let built = null;
  if (clipFile) { const bytes = readFileSync(program); built = buildLine(packedValue(bytes, 'lock_reduce_flashing'), packedValue(bytes, 'testers_package')); }
  let settings = null;
  if (clipFile && sizeArg) settings = { ok: true, lines: [], line: `The picture's size, ${sizeArg}, was asked of the program by its own command-line argument --resolution; no settings file was put anywhere (Legal RL-326, RL-449).` };
  else if (clipFile) { let text = ''; try { text = readFileSync(opt('--kit-record'), 'utf8'); } catch { /* no kit record: a finding below */ } settings = settingsFile(text); }
  const r = makeRecord({ frames, program, commit, asked, bench: opt('--bench'), motion: opt('--motion'), note: warning && warning.line, build: built && built.line, settings });
  mkdirSync(out, { recursive: true });
  writeFileSync(join(out, 'record.json'), JSON.stringify(r, null, 2) + '\n');
  writeFileSync(join(out, 'record.md'), recordText(r));
  console.log(recordText(r));
  process.exit(r.recorded && r.recording.sizes.length === 1 && r.recording.sizes[0] !== 'not a PNG' && (!warning || warning.ok) && (!built || built.ok) && (!settings || settings.ok) ? 0 : 1);
}
