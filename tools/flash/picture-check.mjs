// The scene comparison for G21 (Tools, 2026-12-21; Legal RL-451, RL-298 (3), RL-463; docs/tools/scene-comparison-plan.md section 4): are the scenes the program drew the scenes the reference build draws?
//   node tools/flash/picture-check.mjs --frames <the reading's frames folder> --ref <folder of reference pictures ref-<tick>.png> --clip <the reading's clip.json> [--search 30] [--offset n] [--paint x,y,w,h]
// --offset reuses the alignment found on the reading itself: a control (a reference with the buildings hidden, a painted-out block) must not be aligned on its own, or the difference it carries would hide the alignment.
//   node tools/flash/picture-check.mjs --self-test
// A reference picture is named for the tick of play it shows (ref-000060.png is the match's 60th tick); the reading's frame for that tick is `matchFrom + offset + tick` (the movie writer keeps the game's time,
// one frame a tick). The offset is SEARCHED over twelve of the ticks, and must be clearly the best, or the verdict is "could not compare". Both pictures of a pair are shrunk to 64 by 36 tiles; a tile DIFFERS
// when its colour differs by more than TILE_DIFF; a second DIFFERS when a connected patch of differing tiles (not a lone tile) has at least PATCH_MIN tiles. The verdict counts the differing seconds.
// It reads only and prints numbers: the count, the largest patch, and the three worst ticks (never the pictures). The thresholds are NOT CALIBRATED until the controls have set them on a runner
// (docs/tools/scene-comparison-plan.md section 4 (6)): until then the verdict says "not calibrated" and no pass is claimed. --paint paints a block out of every reading picture in memory (a control: must differ).
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const { decodePng } = createRequire(import.meta.url)('./wcag.js');

export const COLS = 64, ROWS = 36;
export const CALIBRATED = false;        // set true only by a commit that names the run whose controls set the numbers below
export const TILE_DIFF = 0.12;          // the largest channel's difference of a tile's mean colour, 0 to 1
export const PATCH_MIN = 6;             // connected tiles that make a second differ (a lone tile, or a handful, is the two drawings' own noise)
export const FAIL_SECONDS = 1;          // differing seconds that make the verdict DIFFERS
export const OFFSET_RATIO = 0.7;        // the best offset's mean difference must be under this share of the next best (a different offset)

/** A picture {w,h,data (RGBA)} shrunk to cols by rows of mean colours: Float32Array(cols*rows*3), 0 to 1. Pure. */
export function shrink(img, cols = COLS, rows = ROWS) {
  const sum = new Float64Array(cols * rows * 3), cnt = new Float64Array(cols * rows);
  for (let y = 0; y < img.h; y++) {
    const ty = Math.min(rows - 1, Math.floor(y * rows / img.h));
    for (let x = 0; x < img.w; x++) {
      const t = ty * cols + Math.min(cols - 1, Math.floor(x * cols / img.w)), i = (y * img.w + x) * 4;
      sum[t * 3] += img.data[i]; sum[t * 3 + 1] += img.data[i + 1]; sum[t * 3 + 2] += img.data[i + 2]; cnt[t]++;
    }
  }
  const out = new Float32Array(cols * rows * 3);
  for (let t = 0; t < cols * rows; t++) for (let c = 0; c < 3; c++) out[t * 3 + c] = cnt[t] ? sum[t * 3 + c] / cnt[t] / 255 : 0;
  return out;
}

/** The tiles that differ: Uint8Array(cols*rows), 1 where the largest channel differs by more than `tile`. Pure. */
export function diffTiles(a, b, tile = TILE_DIFF, cols = COLS, rows = ROWS) {
  const m = new Uint8Array(cols * rows);
  for (let t = 0; t < cols * rows; t++) {
    const d = Math.max(Math.abs(a[t * 3] - b[t * 3]), Math.abs(a[t * 3 + 1] - b[t * 3 + 1]), Math.abs(a[t * 3 + 2] - b[t * 3 + 2]));
    if (d > tile) m[t] = 1;
  }
  return m;
}

/** The size of the largest 4-connected patch of set tiles. Pure. */
export function largestPatch(mask, cols = COLS, rows = ROWS) {
  const seen = new Uint8Array(mask.length);
  let best = 0;
  for (let s = 0; s < mask.length; s++) {
    if (!mask[s] || seen[s]) continue;
    let n = 0; const stack = [s]; seen[s] = 1;
    while (stack.length) {
      const t = stack.pop(); n++;
      const x = t % cols, y = Math.floor(t / cols);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) continue;
        const u = ny * cols + nx;
        if (mask[u] && !seen[u]) { seen[u] = 1; stack.push(u); }
      }
    }
    if (n > best) best = n;
  }
  return best;
}

/** One pair: {patch (the largest connected patch of differing tiles), tiles (how many differ), differs}. Pure. */
export function comparePair(a, b, o = {}) {
  const m = diffTiles(a, b, o.tile ?? TILE_DIFF);
  let tiles = 0; for (const v of m) tiles += v;
  const patch = largestPatch(m);
  return { patch, tiles, differs: patch >= (o.patchMin ?? PATCH_MIN) };
}

/** The mean of the tile differences of a pair (for the offset search). Pure. */
export function meanDiff(a, b) {
  let s = 0;
  for (let i = 0; i < a.length; i++) s += Math.abs(a[i] - b[i]);
  return s / a.length;
}

/** The best offset among `offsets`, from a `cost(offset)` (the mean difference over the sample ticks): { best, ok, ratio }. ok only when the best is clearly best: its cost under OFFSET_RATIO of the MEDIAN offset's (neighbouring offsets look alike in slow play, so the next best is no measure; a still picture costs the same everywhere and never passes). Pure. */
export function pickOffset(offsets, cost, ratio = OFFSET_RATIO) {
  const c = offsets.map((o) => ({ o, v: cost(o) })).sort((x, y) => x.v - y.v);
  if (c.length < 3) return { best: c[0] ? c[0].o : 0, ok: false, ratio: 1 };
  const med = c[Math.floor(c.length / 2)].v;
  const r = med > 0 ? c[0].v / med : 1;
  return { best: c[0].o, ok: r < ratio, ratio: r };
}

/** The whole verdict from the pairs: {seconds, differing, worst (the three worst: tick and patch), largest, verdict}. verdict: "drawn the same", "DIFFERS (reading void)" or, when the numbers are not calibrated, "not calibrated". Pure. */
export function verdictOf(pairs, o = {}) {
  const differing = pairs.filter((p) => p.differs);
  const worst = [...pairs].sort((x, y) => y.patch - x.patch).slice(0, 3).map((p) => ({ tick: p.tick, patch: p.patch }));
  const largest = pairs.reduce((m, p) => Math.max(m, p.patch), 0);
  const failing = differing.length >= (o.failSeconds ?? FAIL_SECONDS);
  const calibrated = o.calibrated ?? CALIBRATED;
  return { seconds: pairs.length, differing: differing.length, worst, largest, verdict: failing ? (calibrated ? 'DIFFERS (reading void)' : 'not calibrated (it would read as DIFFERS)') : (calibrated ? 'drawn the same' : 'not calibrated (it would read as drawn the same)'), failing, calibrated };
}

const pad = (n, w) => String(n).padStart(w, '0');
const load = (p) => decodePng(readFileSync(p));
/** Paints a block of a picture (in memory) to black: the control that must differ. Pure on the copy it returns. */
export function paint(img, x, y, w, h) {
  const d = new Uint8Array(img.data);
  for (let yy = Math.max(0, y); yy < Math.min(img.h, y + h); yy++) for (let xx = Math.max(0, x); xx < Math.min(img.w, x + w); xx++) { const i = (yy * img.w + xx) * 4; d[i] = 0; d[i + 1] = 0; d[i + 2] = 0; }
  return { w: img.w, h: img.h, data: d };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (k) => { const i = a.indexOf(k); return i >= 0 && i + 1 < a.length ? a[i + 1] : null; };
  if (a.includes('--self-test')) { import('./picture-check-selftest.mjs').then((m) => m.run()).then((c) => process.exit(c)); } else main(a);
}

function main(a) {
  const opt = (k) => { const i = a.indexOf(k); return i >= 0 && i + 1 < a.length ? a[i + 1] : null; };
  const frames = opt('--frames'), ref = opt('--ref'), clipFile = opt('--clip');
  if (!frames || !ref || !clipFile) { console.error('usage: picture-check.mjs --frames <folder> --ref <folder> --clip <clip.json> [--search 30] [--offset n] [--paint x,y,w,h]'); process.exit(2); }
  let clip; try { clip = JSON.parse(readFileSync(clipFile, 'utf8')); } catch { console.error('picture-check: the clip file cannot be read'); process.exit(2); }
  const from = Number(clip.matchFrom), search = Number(opt('--search') ?? 30);
  const refs = readdirSync(ref).map((n) => /^ref-(\d+)\.png$/.exec(n)).filter(Boolean).map((m) => ({ tick: Number(m[1]), name: m[0] })).sort((x, y) => x.tick - y.tick);
  const names = new Set(readdirSync(frames));
  if (!Number.isFinite(from) || !refs.length) { console.log('could not compare: no reference pictures or no matchFrom'); process.exit(2); }
  const box = opt('--paint') ? opt('--paint').split(',').map(Number) : null;
  const frameAt = (idx) => { const n = `frame${pad(idx, 8)}.png`; return names.has(n) ? load(join(frames, n)) : null; };
  const readRef = (r) => shrink(load(join(ref, r.name)));
  const readFrame = (idx) => { const im = frameAt(idx); return im ? shrink(box ? paint(im, ...box) : im) : null; };
  const first = load(join(ref, refs[0].name));
  const sampleN = Math.min(12, refs.length), sample = Array.from({ length: sampleN }, (_, i) => refs[Math.floor(i * (refs.length - 1) / Math.max(1, sampleN - 1))]);
  const sampleRefs = sample.map(readRef);
  const offsets = []; for (let o = -search; o <= search; o++) offsets.push(o);
  const cache = new Map();
  const cost = (o) => { let s = 0, n = 0; sample.forEach((r, i) => { const key = from + o + r.tick; if (!cache.has(key)) cache.set(key, readFrame(key)); const f = cache.get(key); if (f) { s += meanDiff(f, sampleRefs[i]); n++; } }); return n ? s / n : Infinity; };
  const given = opt('--offset');
  const off = given !== null ? { best: Number(given), ok: Number.isFinite(Number(given)), ratio: 0, given: true } : pickOffset(offsets, cost);
  const sizeOf = (im) => `${im.w}x${im.h}`;
  const fr0 = frameAt(from + off.best + refs[0].tick);
  console.log(`reference pictures: ${refs.length} (ticks ${refs[0].tick} to ${refs[refs.length - 1].tick}); the reference is ${sizeOf(first)}${fr0 ? `, the reading's ${sizeOf(fr0)}` : ''}`);
  if (!fr0 || sizeOf(first) !== sizeOf(fr0)) { console.log('could not compare: the pictures are not of one size, or the reading has no frame there'); process.exit(2); }
  console.log(off.given ? `offset: ${off.best} (given: the controls reuse the alignment of the reading itself)` : `offset search: best ${off.best} (cost ratio to the median offset ${off.ratio.toFixed(2)}; clearly best needs under ${OFFSET_RATIO})`);
  if (!off.ok) { console.log('could not compare: no offset is clearly the best (the pictures are not of the same play, or it is too still to align)'); process.exit(2); }
  const pairs = [];
  for (const r of refs) {
    const f = readFrame(from + off.best + r.tick);
    if (!f) { pairs.push({ tick: r.tick, patch: 0, tiles: 0, differs: false, missing: true }); continue; }
    pairs.push({ tick: r.tick, ...comparePair(f, readRef(r)) });
  }
  const miss = pairs.filter((p) => p.missing).length;
  if (miss) { console.log(`could not compare: ${miss} of ${pairs.length} reading frames are missing`); process.exit(2); }
  const v = verdictOf(pairs);
  console.log(`seconds compared: ${v.seconds}; differing: ${v.differing}; the largest connected patch of differing tiles: ${v.largest}; the three worst ticks: ${v.worst.map((w) => `${w.tick} (${w.patch})`).join(', ')}`);
  console.log(`numbers: tile ${TILE_DIFF}, patch ${PATCH_MIN} tiles, fail at ${FAIL_SECONDS} second(s); calibrated: ${v.calibrated}`);
  console.log(`PICTURE CHECK: ${v.verdict}`);
  process.exit(v.failing ? 1 : (v.calibrated ? 0 : 3));
}
