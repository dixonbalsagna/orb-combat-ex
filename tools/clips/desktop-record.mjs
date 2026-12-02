// The record of a recording of the exported desktop program, and nothing else of it (A-MARKET-03; the EP, 2026-12-01: the recording shows fighters, so no frame or clip is ever kept as an artifact).
//   node tools/clips/desktop-record.mjs --frames <folder> --program <file> --commit <sha> --asked <frames> --out <folder> [--bench "<line>"] [--motion "<line>"]
// Writes record.json and record.md into --out: how many frames the program wrote, their size in pixels, their bytes, one checksum over all of them, the program's checksum and the commit. No picture, no frame
// name list. Exit 0 when frames were recorded, 1 when none were (that is the finding: the movie writer did not record) or their sizes differ, 2 on a usage error.
import { createHash } from 'node:crypto';
import { closeSync, mkdirSync, openSync, readFileSync, readSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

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

/** The record's text for a person. Pure. */
export function recordText(r) {
  return [
    '# A recording of the exported desktop program: the record only',
    '',
    r.recorded ? `The movie writer recorded ${r.recording.frames} frames (asked ${r.asked}) at ${r.recording.sizes.join(', ')}, ${r.recording.bytes} bytes in all.` : 'The movie writer recorded NO frame in this release export.',
    `Commit ${r.commit}. Program sha256 ${r.program.sha256}, ${r.program.bytes} bytes.`,
    ...(r.recorded ? [`Checksum over all frames ${r.recording.sha256}.`] : []),
    ...(r.bench ? [`The program's headless test: ${r.bench}`] : []),
    ...(r.motion ? [`Does the picture move: ${r.motion}`] : []),
    '',
    'No frame, clip or program was kept: the recording shows fighters, and a public repository\'s artifacts can be downloaded by others.',
    '',
  ].join('\n');
}

export function makeRecord({ frames, program, commit, asked, bench, motion }) {
  const recording = measure(frames);
  return { commit, program: { sha256: fileSha(program), bytes: statSync(program).size }, asked, recorded: recording.frames > 0, recording, ...(bench ? { bench } : {}), ...(motion ? { motion } : {}), kept: 'this record only' };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (n) => { const i = a.indexOf(n); return i >= 0 && i + 1 < a.length ? a[i + 1] : null; };
  const frames = opt('--frames'), program = opt('--program'), commit = opt('--commit'), asked = Number(opt('--asked')), out = opt('--out');
  if (!frames || !program || !commit || !out || !Number.isInteger(asked) || asked <= 0) { console.error('usage: node tools/clips/desktop-record.mjs --frames <folder> --program <file> --commit <sha> --asked <frames> --out <folder> [--bench <line>] [--motion <line>]'); process.exit(2); }
  if (resolve(out) === resolve(frames)) { console.error('desktop-record: --out must not be the frames folder (what is uploaded holds no frame)'); process.exit(2); }
  const r = makeRecord({ frames, program, commit, asked, bench: opt('--bench'), motion: opt('--motion') });
  mkdirSync(out, { recursive: true });
  writeFileSync(join(out, 'record.json'), JSON.stringify(r, null, 2) + '\n');
  writeFileSync(join(out, 'record.md'), recordText(r));
  console.log(recordText(r));
  process.exit(r.recorded && r.recording.sizes.length === 1 && r.recording.sizes[0] !== 'not a PNG' ? 0 : 1);
}
