// Is a recording of a MATCH? (Tools, 2026-11-28.) A reading of a still screen finds "no flashes" and means nothing: the first desktop trial recorded 1,515 copies of the flashing warning and the analyser passed them.
//   node tools/flash/motion.mjs <frames folder> [--from N] [--every 30] [--min-distinct 300] [--min-change 0.02]
// Frames from --from on (default: clip.json's matchFrom, else 0). Two things must hold: AT LEAST --min-distinct different pictures, and at least half of them different; and THE SCENE CHANGES: pictures --every
// frames apart, shrunk to 64 by 36, differ in at least --min-change of their cells (the middle value over the run), so a blinking cursor or one moving dot is not a match. Exit 0 moving, 1 still, 2 bad input.
// It reads only. It says nothing about what is in the picture: the picture check does that (docs/tools/linux-picture-check.md).
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const { decodePng } = createRequire(import.meta.url)('./wcag.js');
const W = 64, H = 36, LEVELS = 6;   // a cell has changed when its mean grey moved by more than this (of 255)

/** A frame as W x H mean greys. Pure. */
export function cells(fr) {
  const out = new Float64Array(W * H), n = new Float64Array(W * H);
  for (let y = 0; y < fr.h; y++) {
    const cy = Math.min(H - 1, Math.floor((y * H) / fr.h));
    for (let x = 0; x < fr.w; x++) {
      const i = (y * fr.w + x) * 4, c = cy * W + Math.min(W - 1, Math.floor((x * W) / fr.w));
      out[c] += 0.2126 * fr.data[i] + 0.7152 * fr.data[i + 1] + 0.0722 * fr.data[i + 2];
      n[c]++;
    }
  }
  for (let c = 0; c < out.length; c++) out[c] /= n[c] || 1;
  return out;
}

export const changed = (a, b) => { let k = 0; for (let i = 0; i < a.length; i++) if (Math.abs(a[i] - b[i]) > LEVELS) k++; return k / a.length; };
const median = (v) => { const s = [...v].sort((a, b) => a - b); return s.length ? (s.length % 2 ? s[(s.length - 1) / 2] : (s[s.length / 2 - 1] + s[s.length / 2]) / 2) : 0; };

/** The judgement from what was measured. Pure. */
export function judge({ frames, distinct, shares }, { minDistinct = 300, minChange = 0.02 } = {}) {
  const problems = [];
  if (distinct < minDistinct) problems.push(`only ${distinct} different pictures (at least ${minDistinct} wanted)`);
  if (distinct * 2 < frames) problems.push(`under half of the ${frames} pictures differ from each other`);
  const mid = median(shares);
  if (!shares.length) problems.push('too few pictures to see whether the scene changes');
  else if (mid < minChange) problems.push(`the scene hardly changes: ${(100 * mid).toFixed(1)}% of it between samples (at least ${(100 * minChange).toFixed(0)}% wanted)`);
  return { moving: !problems.length, problems, frames, distinct, change: mid };
}

export function measure(dir, { from = 0, every = 30 } = {}) {
  const files = readdirSync(dir).filter((f) => /\.png$/i.test(f)).sort().slice(from);
  if (files.length > 1) files.pop();   // the last one may be half written (the recording is ended by stopping the program)
  const seen = new Set(), shares = [];
  let prev = null;
  for (let i = 0; i < files.length; i++) {
    const bytes = readFileSync(join(dir, files[i]));
    seen.add(createHash('sha1').update(bytes).digest('hex'));
    if (i % every === 0) { const c = cells(decodePng(bytes)); if (prev) shares.push(changed(prev, c)); prev = c; }
  }
  return { frames: files.length, distinct: seen.size, shares };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const argv = process.argv.slice(2);
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : d; };
  const dir = argv.find((a, i) => !a.startsWith('--') && !String(argv[i - 1] || '').startsWith('--'));
  if (!dir || !existsSync(dir)) { console.error('usage: node tools/flash/motion.mjs <frames folder> [--from N] [--every 30] [--min-distinct 300] [--min-change 0.02]'); process.exit(2); }
  let clip = {};
  try { clip = JSON.parse(readFileSync(join(dir, 'clip.json'), 'utf8')); } catch { /* optional */ }
  try {
    const from = Number(opt('--from', clip.matchFrom || 0));
    const r = judge(measure(dir, { from, every: Number(opt('--every', 30)) }), { minDistinct: Number(opt('--min-distinct', 300)), minChange: Number(opt('--min-change', 0.02)) });
    console.log(`motion: from frame ${from}: ${r.frames} pictures, ${r.distinct} different, the scene changes by ${(100 * r.change).toFixed(1)}% of its cells between samples`);
    console.log(r.moving ? 'motion: MOVING (this says the picture moved, not that it is the right picture)' : `motion: STILL, so this is NOT A RECORDING OF A MATCH and any reading of it is void: ${r.problems.join('; ')}`);
    process.exit(r.moving ? 0 : 1);
  } catch (e) { console.error(`motion: ${e.message}`); process.exit(2); }
}
