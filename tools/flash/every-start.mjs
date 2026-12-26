// The worst over every start (Legal RL-534, RL-537). Two figures for each of the three counts, from pictures already captured (struggle-read --keep-pictures); it captures nothing.
//   sound   (RL-537's cure, not yet Legal's rule): every point's changes are found ONCE, over the whole run from its first picture; each start only pairs and counts those of them that
//           come at or after it; the worst start decides; every second is judged, the first one too. A count begun late therefore never takes its own zero.
//   strict  (RL-534 as written, in force until the cure is proved): each count begun afresh at every tick, its own first second included where the counter judges it at all
//           (the one count; the main analyser and the place count keep a second of warm-up of their own), plus the whole run.
//
// --sound-only (RL-544; off by default) leaves the strict figure out, which takes most of the time. The printout and the json (plan.soundOnly; each row's strict) say it was not counted,
// and pass or fail then comes from the sound figures alone.
//
// node tools/flash/every-start.mjs <folder of frame-*.png> [--skip N] [--workers N] [--only main,place,one] [--from TICK --to TICK] [--json out.json] [--sound-only]
//   --from/--to  judge only the seconds that begin in these ticks (a stretch); default: the whole capture.
// Exit 0 every figure at or under 3, 1 any figure over (sound or strict), 2 no reading.
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { setPriority, constants } from 'node:os';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const req = createRequire(join(ROOT, 'tools', 'flash', 'wcag.js'));
const W = req('./wcag.js');
const { shrink } = req('./analyse-frames.js');
const FPS = 60, LINE = 3;
const cut = (text, from, to) => { const a = text.indexOf(from), b = text.indexOf(to, a); if (a < 0 || b < 0) throw new Error(`a counter no longer holds "${from}"`); return text.slice(a, b); };
const must = (text, a, b) => { if (text.split(a).length !== 2) throw new Error(`a counter no longer holds "${a}"`); return text.replace(a, () => b); };

/** The one count's own two channels, with the seconds it may judge bounded: those that begin in [lo, hi] (picture numbers from the start of the run). */
export function oneCounter(accDir) {
  let src = cut(readFileSync(join(accDir, 'flash_onecount.cjs'), 'utf8'), 'const LIMIT = 3', '/**\n * count pictures').replace(/\r/g, '');
  src = must(src, 'function channel(detect, w, h, ww, wh, fps) {', 'function channel(detect, w, h, ww, wh, fps, lo, hi) {\n  const A = lo + fps - 1, B = hi + fps - 1;   // the last picture of the first and of the last second judged');
  src = must(src, 'if (edge && L.edges[k] / 2 > L.separate)', 'if ((edge || tau === A) && tau >= A && tau <= B && L.edges[k] / 2 > L.separate)');
  src = must(src, 'if (m) for (const L of levels) {', 'if ((m || t === A) && t >= A && t <= B) for (const L of levels) {');
  const f = new Function(`${src}\nreturn { channel, lumDetector, redDetector, LIMIT };`)();
  return (get, from, to, lo, hi) => {
    let gen = null, red = null;
    for (let k = from; k < to; k++) {
      const d = get(k);
      if (!gen) {
        const ww = Math.min(d.w, Math.round((d.w * 341) / 1024)), wh = Math.min(d.h, Math.round((d.h * 256) / 768));
        gen = f.channel(f.lumDetector(d.w * d.h), d.w, d.h, ww, wh, FPS, lo, hi);
        red = f.channel(f.redDetector(d.w * d.h), d.w, d.h, ww, wh, FPS, lo, hi);
      }
      gen.push(d.data); red.push(d.data);
    }
    const g = gen.finish(), r = red.finish();
    return { worst: Math.max(g.flashes, r.flashes), lower: Math.max(g.lower, r.lower), at: g.at };
  };
}

/** The main analyser. Its detectors depend only on the last memory of pictures, so their changes are taken once; only the pooling and the counting differ by start. */
export function mainCounter(get, n) {
  const src = readFileSync(join(ROOT, 'tools', 'flash', 'wcag.js'), 'utf8').replace(/\r/g, '');
  const Pool = new Function('maxWindow', `${cut(src, 'class Pool {', '\n/**\n * Analyses frames')}\nreturn Pool;`)(W.maxWindow);
  const o = W.DEFAULTS, f0 = get(0), size = f0.w * f0.h;
  const ww = Math.round(f0.w * o.windowW), wh = Math.round(f0.h * o.windowH), thr = Math.ceil(o.areaShare * ww * wh);
  const kinds = [{ H: FPS, red: false }, { H: FPS, red: true }];
  const lum = new Float32Array(size);
  const list = (m) => { let c = 0; for (let i = 0; i < size; i++) c += m[i]; const out = new Uint32Array(c); for (let i = 0, j = 0; i < size; i++) if (m[i]) out[j++] = i; return out; };
  for (const K of kinds) {
    const det = K.red ? new W.WindowRedDetector(size, o, K.H) : new W.WindowDetector(size, o.lumDelta, o.darkBelow, K.H);
    K.frames = [];
    for (let k = 0; k < n; k++) {
      const d = get(k).data;
      if (!K.red) for (let i = 0, p = 0; i < size; i++, p += 4) lum[i] = W.relLum(d[p], d[p + 1], d[p + 2]);
      const c = det.push(K.red ? d : lum);
      K.frames.push({ up: c.up, down: c.down, u: list(det.upMask), d: list(det.downMask) });
    }
  }
  return { kinds: kinds.map((K) => K.frames), shape: { size, w: f0.w, h: f0.h, ww, wh, thr }, Pool };
}

/** One start of the main analyser: changes count from a second after `from`, as its own warm-up has it. */
function mainFrom(M, from, to, lo, hi) {
  const { size, w, h, ww, wh, thr } = M.shape, o = W.DEFAULTS;
  const det = { upMask: new Uint8Array(size), downMask: new Uint8Array(size) };
  let worst = 0, lower = 0, at = 0;
  for (const frames of M.kinds) {
    const pool = new M.Pool(size, w, h, ww, wh, thr, o.poolMin, o.levels);
    for (let k = from + FPS; k < to; k++) {
      const F = frames[k];
      det.upMask.fill(0); det.downMask.fill(0);
      for (const i of F.u) det.upMask[i] = 1;
      for (const i of F.d) det.downMask[i] = 1;
      pool.push(k - from, det, { up: F.up, down: F.down });
    }
    const judged = (ev) => W.worstWindow(ev.filter((e) => e.f >= lo && e.f <= hi + FPS - 1), FPS);
    const mid = o.levels.indexOf(1);
    const g = judged(pool.events[mid]), l = judged(pool.events[0]);
    if (g.flashes > worst) { worst = g.flashes; at = g.atFrame; }
    lower = Math.max(lower, l.flashes);
  }
  return { worst, lower, at };
}

/** The place count's own, its changes bounded to the seconds judged. */
export function placeCounter(accDir) {
  const text = readFileSync(join(accDir, 'flash_places.cjs'), 'utf8').replace(/\r/g, '');
  let src = cut(text, 'const COLS = 13', 'module.exports = { places };');
  src = must(src, 'const worst = (ev) => { let best = 0, at = null;', 'const worst = (all) => { const ev = all.filter((e) => e.t - 1 >= lo && e.t - 1 <= hi + fps - 1); let best = 0, at = null;');
  src = must(src, 'lower = 0.85 } = {}) {', 'lower = 0.85, lo = 0, hi = 1e9 } = {}) {');
  return new Function('require', `${src}\nreturn places;`)(createRequire(join(accDir, 'flash_places.cjs')));
}

function placeFrom(places, get, from, to, lo, hi) {
  const p = places(W, (i) => get(from + i), to - from, { lo, hi });
  return { worst: p.primary.flashes, lower: p.lower.flashes, at: p.primary.fromTick ?? 0 };
}

// ---- RL-537's cure: the changes once, from the whole run ----
/** Lists of point numbers, one list a picture, packed into shared memory so every worker reads the same ones. */
function pack(lists) {
  const off = new Int32Array(new SharedArrayBuffer((lists.length + 1) * 4));
  lists.forEach((l, k) => { off[k + 1] = off[k] + l.length; });
  const data = new Int32Array(new SharedArrayBuffer(Math.max(1, off[lists.length]) * 4));
  lists.forEach((l, k) => data.set(l, off[k]));
  return { off, data };
}
const listAt = (p, k) => p.data.subarray(p.off[k], p.off[k + 1]);
const ones = (mask) => { let c = 0; for (let i = 0; i < mask.length; i++) c += mask[i]; const out = new Int32Array(c); for (let i = 0, j = 0; i < mask.length; i++) if (mask[i]) out[j++] = i; return out; };
const wcagText = () => readFileSync(join(ROOT, 'tools', 'flash', 'wcag.js'), 'utf8').replace(/\r/g, '');
/** wcag.js's two detectors with no warm-up: a change is reported from the second picture of the run, measured from what the run has shown so far. */
function openDetectors() {
  const src = wcagText(), open = (from, to) => must(cut(src, from, to), 'report = this.k >= H;', 'report = this.k >= 1;');
  return {
    Light: new Function(`${open('class WindowDetector {', '\n/**\n * The red counterpart')}\nreturn WindowDetector;`)(),
    Red: new Function('isSatRed', 'uv', `${open('class WindowRedDetector {', '\n/** The most pixels of a 0/1 mask')}\nreturn WindowRedDetector;`)(W.isSatRed, W.uv),
  };
}
const lumInto = (lum, d) => { for (let i = 0, p = 0; i < lum.length; i++, p += 4) lum[i] = W.relLum(d[p], d[p + 1], d[p + 2]); return lum; };

/** A change is a turn: a move from the last peak or valley. The main analyser and the place count remember one second only, so they can mark the same rise twice (up, a dip under the
 *  threshold, up again: Legal's strip reads 3.5 by them that way, the place count from the whole run too). Here a mark that goes the same way as the point's last mark is kept only if the
 *  point has turned the other way in between, by a turn that remembers its peak or valley however old (so a slow fade between two flashes still parts them). Run once, over the whole run.
 *  Returns (values, upMask, downMask) => [up list, down list]; `red`: values are RGBA and the turn is into or out of a saturated red, else values are luminance. */
export function turnsOnly(size, red) {
  const last = new Int8Array(size), opp = new Uint8Array(size), dir = new Int8Array(size), ext = new Float64Array(size), lo = new Float64Array(size).fill(2), hi = new Float64Array(size).fill(-1);
  const E = W.DEFAULTS.lumDelta - 1e-9, DARK = W.DEFAULTS.darkBelow;
  const has = new Uint8Array(size), state = new Uint8Array(size), cu = new Float32Array(size), cv = new Float32Array(size), share = new Float32Array(size);
  const turn = red ? (v, i) => {
    const p = i * 4, r = v[p], g = v[p + 1], b = v[p + 2];
    const sat = W.isSatRed(r, g, b, W.DEFAULTS.redShare, W.DEFAULTS.redSpace) ? 1 : 0, [u, w] = W.uv(r, g, b), q = r + g + b > 0 ? r / (r + g + b) : 0;
    if (!has[i]) { has[i] = 1; state[i] = sat; cu[i] = u; cv[i] = w; share[i] = q; return 0; }
    if (sat !== state[i] && Math.hypot(u - cu[i], w - cv[i]) > W.DEFAULTS.redUv) { state[i] = sat; cu[i] = u; cv[i] = w; share[i] = q; return sat ? 1 : -1; }
    if (sat === state[i] && (sat ? q > share[i] : q < share[i])) { cu[i] = u; cv[i] = w; share[i] = q; }
    return 0;
  } : (v, i) => {
    const L = v[i], d = dir[i];
    if (d === 0) {
      if (L < lo[i]) lo[i] = L;
      if (L > hi[i]) hi[i] = L;
      if (L - lo[i] >= E && lo[i] < DARK) { ext[i] = L; return (dir[i] = 1); }
      if (hi[i] - L >= E && L < DARK) { ext[i] = L; return (dir[i] = -1); }
    } else if (d === 1) {
      if (L > ext[i]) ext[i] = L; else if (ext[i] - L >= E && L < DARK) { ext[i] = L; return (dir[i] = -1); }
    } else if (L < ext[i]) ext[i] = L; else if (L - ext[i] >= E && ext[i] < DARK) { ext[i] = L; return (dir[i] = 1); }
    return 0;
  };
  const u = new Uint8Array(size), d = new Uint8Array(size);
  return (values, up, down) => {
    for (let i = 0; i < size; i++) {
      const t = turn(values, i);
      if (t && t === -last[i]) opp[i] = 1;
      u[i] = 0; d[i] = 0;
      if (up[i] && (last[i] !== 1 || opp[i])) { u[i] = 1; last[i] = 1; opp[i] = 0; }
      if (down[i] && (last[i] !== -1 || opp[i])) { d[i] = 1; last[i] = -1; opp[i] = 0; }
    }
    return [ones(u), ones(d)];
  };
}

/** The one count: its own channel, fed the stored changes (turns already, each the other way from the last). */
function oneSource(accDir, lo, hi) {
  let src = cut(readFileSync(join(accDir, 'flash_onecount.cjs'), 'utf8').replace(/\r/g, ''), 'const LIMIT = 3', '/**\n * count pictures');
  src = must(src, 'function channel(detect, w, h, ww, wh, fps) {', 'function channel(detect, w, h, ww, wh, fps, lo, hi) {\n  const A = lo + fps - 1, B = hi + fps - 1;');
  src = must(src, 'if (edge && L.edges[k] / 2 > L.separate)', 'if ((edge || tau === A) && tau >= A && tau <= B && L.edges[k] / 2 > L.separate)');
  src = must(src, 'if (m) for (const L of levels) {', 'if ((m || t === A) && t >= A && t <= B) for (const L of levels) {');
  return new Function(`${src}\nreturn { channel, lumDetector, redDetector };`)();
}
export function oneChanges(accDir, get, n) {
  const f = oneSource(accDir), d0 = get(0), size = d0.w * d0.h, out = new Int32Array(size);
  const chans = [f.lumDetector(size), f.redDetector(size)].map((det) => { const lists = []; for (let k = 0; k < n; k++) lists.push(out.slice(0, det(get(k).data, out))); return pack(lists); });
  return { w: d0.w, h: d0.h, chans };
}
export function oneSound(accDir) {
  const f = oneSource(accDir);
  return (C, from, to, lo, hi) => {
    const ww = Math.min(C.w, Math.round((C.w * 341) / 1024)), wh = Math.min(C.h, Math.round((C.h * 256) / 768));
    const res = C.chans.map((p) => {
      const ch = f.channel((k, out) => { const l = listAt(p, k); out.set(l); return l.length; }, C.w, C.h, ww, wh, FPS, lo, hi);
      for (let k = from; k < to; k++) ch.push(k);
      return ch.finish();
    });
    return { worst: Math.max(res[0].flashes, res[1].flashes), lower: Math.max(res[0].lower, res[1].lower), at: res[0].at };
  };
}

/** The main analyser: the changes from the open detectors, then its own pooling and counting from each start. */
export function mainChanges(get, n) {
  const o = W.DEFAULTS, d0 = get(0), size = d0.w * d0.h, D = openDetectors();
  const ww = Math.round(d0.w * o.windowW), wh = Math.round(d0.h * o.windowH), thr = Math.ceil(o.areaShare * ww * wh);
  const lum = new Float32Array(size);
  const kinds = [false, true].map((red) => {
    const det = red ? new D.Red(size, o, FPS) : new D.Light(size, o.lumDelta, o.darkBelow, FPS), up = [], down = [];
    const keep = turnsOnly(size, red);
    for (let k = 0; k < n; k++) {
      const d = get(k).data, v = red ? d : lumInto(lum, d);
      det.push(v);
      const [u, w] = keep(v, det.upMask, det.downMask);
      up.push(u); down.push(w);
    }
    return { up: pack(up), down: pack(down) };
  });
  return { kinds, shape: { size, w: d0.w, h: d0.h, ww, wh, thr } };
}
export function mainSound(C, Pool, from, to, lo, hi) {
  const { size, w, h, ww, wh, thr } = C.shape, o = W.DEFAULTS;
  const det = { upMask: new Uint8Array(size), downMask: new Uint8Array(size) };
  let worst = 0, lower = 0, at = 0;
  for (const K of C.kinds) {
    const pool = new Pool(size, w, h, ww, wh, thr, o.poolMin, o.levels);
    for (let k = from; k < to; k++) {
      const u = listAt(K.up, k), d = listAt(K.down, k);
      det.upMask.fill(0); det.downMask.fill(0);
      for (const i of u) det.upMask[i] = 1;
      for (const i of d) det.downMask[i] = 1;
      pool.push(k - from, det, { up: u.length, down: d.length });
    }
    const judged = (ev) => W.worstWindow(ev.filter((e) => e.f >= lo && e.f <= hi + FPS - 1), FPS);
    const g = judged(pool.events[o.levels.indexOf(1)]), l = judged(pool.events[0]);
    if (g.flashes > worst) { worst = g.flashes; at = g.atFrame; }
    lower = Math.max(lower, l.flashes);
  }
  return { worst, lower, at };
}

/** The place count, split in two: finding the changes (its detectors and turning points, no warm-up), and its own places, runs and counting fed those changes. */
function placeText(accDir) {
  return cut(readFileSync(join(accDir, 'flash_places.cjs'), 'utf8').replace(/\r/g, ''), 'const COLS = 13', 'module.exports = { places };');
}
export function placeChanges(accDir, get, n) {
  let src = placeText(accDir);
  src = must(src, 'if (turn) { if (k >= H) (turn === 1 ? up : down)[i] = 1; }', 'if (turn) { if (k >= 1) (turn === 1 ? up : down)[i] = 1; }');
  src = must(src, 'if (turn && k >= H) (turn === 1 ? up : down)[i] = 1;', 'if (turn && k >= 1) (turn === 1 ? up : down)[i] = 1;');
  const turning = new Function(`${src}\nreturn { turningLight, turningRed };`)();
  const o = W.DEFAULTS, d0 = get(0), size = d0.w * d0.h, D = openDetectors(), lum = new Float32Array(size);
  const kinds = [false, true].map((red) => {
    const det = red ? new D.Red(size, o, FPS) : new D.Light(size, o.lumDelta, o.darkBelow, FPS);
    const turn = red ? turning.turningRed(size, FPS, o, W.isSatRed) : turning.turningLight(size, FPS, o.lumDelta, o.darkBelow);
    const up = [], down = [], u = new Uint8Array(size), d = new Uint8Array(size), keep = turnsOnly(size, red);
    for (let k = 0; k < n; k++) {
      const v = red ? get(k).data : lumInto(lum, get(k).data);
      det.push(v); turn.push(v, det, k);
      for (let i = 0; i < size; i++) { u[i] = det.upMask[i] | turn.up[i]; d[i] = det.downMask[i] | turn.down[i]; }
      const [ku, kd] = keep(v, u, d);
      up.push(ku); down.push(kd);
    }
    return { up: pack(up), down: pack(down) };
  });
  return { w: d0.w, h: d0.h, kinds };
}
export function placeSound(accDir) {
  let src = placeText(accDir);
  src = must(src, 'lower = 0.85 } = {}) {', 'lower = 0.85, lo = 0, hi = 1e9, from = 0, stored = null } = {}) {');
  src = must(src, "const trackers = [['primary', 'general', fps], ['primary', 'red', fps], ['twoSec', 'general', 2 * fps], ['twoSec', 'red', 2 * fps]].filter(([, , H]) => count > H + 1).map(",
    "const trackers = [['primary', 'general', fps], ['primary', 'red', fps]].map(");
  src = must(src, "det: colour === 'red' ? new W.WindowRedDetector(n, W.DEFAULTS, H) : new W.WindowDetector(n, W.DEFAULTS.lumDelta, W.DEFAULTS.darkBelow, H),", 'det: null,');
  src = must(src, "turning: colour === 'red' ? turningRed(n, H, W.DEFAULTS, W.isSatRed) : turningLight(n, H, W.DEFAULTS.lumDelta, W.DEFAULTS.darkBelow),", 'turning: null,');
  src = must(src, 'const d = get(k).data;\n    for (let i = 0, p = 0; i < n; i++, p += 4) lum[i] = W.relLum(d[p], d[p + 1], d[p + 2]);\n', '');
  const a = src.indexOf('T.det.push(T.red ? d : lum);'), b = src.indexOf('if (marked === 0)', a);
  if (a < 0 || b < 0) throw new Error('the place count no longer finds its changes where it did');
  src = src.slice(0, a) + `const K = stored.kinds[T.red ? 1 : 0], us = listAt(K.up, from + k), ds = listAt(K.down, from + k);
      T.up.fill(0); T.down.fill(0);
      for (const i of us) T.up[i] = 1;
      for (const i of ds) T.down[i] = 1;
      const marked = us.length + ds.length;
      ` + src.slice(b);
  src = must(src, 'const worst = (ev) => { let best = 0, at = null;', 'const worst = (all) => { const ev = all.filter((e) => e.t - 1 >= lo && e.t - 1 <= hi + fps - 1); let best = 0, at = null;');
  const places = new Function('require', 'listAt', `${src}\nreturn places;`)(createRequire(join(accDir, 'flash_places.cjs')), listAt);
  return (C, from, to, lo, hi) => {
    const p = places(W, () => ({ w: C.w, h: C.h }), to - from, { lo, hi, from, stored: C });
    return { worst: p.primary.flashes, lower: p.lower.flashes, at: p.primary.fromTick ?? 0 };
  };
}

/** The starts that can differ: the first picture, and every picture that follows one with a change in it (a start in still time counts exactly what the start before it counts). */
export function soundStarts(packs, hi) {
  const out = [0];
  for (let s = 1; s <= hi; s++) if (packs.some((p) => p.off[s] > p.off[s - 1])) out.push(s);
  return out;
}

const frameOf = (buf, w, h) => (k) => ({ w, h, data: buf.subarray(k * w * h * 4, (k + 1) * w * h * 4) });

if (!isMainThread) {
  const { full, half, n, shape, accDir, main, sound } = workerData;
  const getHalf = frameOf(new Uint8Array(half), shape.hw, shape.hh);
  const one = oneCounter(accDir), places = placeCounter(accDir), oneS = oneSound(accDir), placeS = placeSound(accDir);
  const Pool = new Function('maxWindow', `${cut(wcagText(), 'class Pool {', '\n/**\n * Analyses frames')}\nreturn Pool;`)(W.maxWindow);
  const M = main ? { ...main, Pool } : null;
  parentPort.on('message', (job) => {
    if (!job) { process.exit(0); }
    const { kind, which, s, lo, hi, to } = job;
    const r = kind === 'sound'
      ? (which === 'one' ? oneS(sound.one, s, to, lo, hi) : which === 'main' ? mainSound(sound.main, Pool, s, to, lo, hi) : placeS(sound.place, s, to, lo, hi))
      : (which === 'one' ? one(getHalf, s, to, lo, hi) : which === 'main' ? mainFrom(M, s, to, lo, hi) : placeFrom(places, getHalf, s, to, lo, hi));
    parentPort.postMessage({ ...job, ...r });
  });
  parentPort.postMessage(null);
}

async function run(argv) {
  const plan = { dir: null, skip: 0, workers: 6, only: ['main', 'place', 'one'], from: null, to: null, json: null, soundOnly: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i], v = argv[i + 1];
    if (!a.startsWith('--')) plan.dir = a;
    else if (a === '--sound-only') plan.soundOnly = true;
    else if (a === '--only') { plan.only = v.split(','); i++; }
    else if (['--skip', '--workers', '--from', '--to'].includes(a)) { plan[a.slice(2)] = Number(v); i++; }
    else if (a === '--json') { plan.json = v; i++; }
    else throw new Error(`unknown argument ${a}`);
  }
  if (!plan.dir) throw new Error('a folder of pictures is needed');
  try { setPriority(constants.priority.PRIORITY_BELOW_NORMAL); } catch { /* the reading is the same either way */ }
  const files = readdirSync(plan.dir).filter((f) => /\.png$/i.test(f)).sort(), n = files.length;
  if (n < 2 * FPS + 1) throw new Error(`${n} pictures is under two seconds`);
  const accDir = join(ROOT, 'docs', 'accessibility', 'tools');
  const first = W.decodePng(readFileSync(join(plan.dir, files[0])));
  const hw = first.w >> 1, hh = first.h >> 1;
  const full = plan.only.includes('main') ? new Uint8Array(n * first.w * first.h * 4) : null;
  const half = new SharedArrayBuffer(n * hw * hh * 4), halfView = new Uint8Array(half);
  files.forEach((f, k) => { const p = W.decodePng(readFileSync(join(plan.dir, f))); full?.set(p.data, k * first.w * first.h * 4); halfView.set(shrink(p, 2).data, k * hw * hh * 4); });
  const getHalf = frameOf(halfView, hw, hh), getFull = full ? frameOf(full, first.w, first.h) : null;
  let main = null;
  if (full && !plan.soundOnly) { const M = mainCounter(getFull, n); main = { kinds: M.kinds, shape: M.shape }; }
  const sound = {};
  if (plan.only.includes('one')) sound.one = oneChanges(accDir, getHalf, n);
  if (plan.only.includes('place')) sound.place = placeChanges(accDir, getHalf, n);
  if (plan.only.includes('main')) sound.main = mainChanges(getFull, n);
  // the seconds judged: those that begin in [lo, hi] (pictures numbered from 0; picture k is tick skip + k + 1)
  const lo = plan.from != null ? plan.from - plan.skip - 1 : 0, hi = plan.to != null ? plan.to - plan.skip - 1 : n - FPS;
  const jobs = [];
  for (const which of plan.only) {
    // sound: every start, over the stored changes
    const packs = which === 'one' ? sound.one.chans : sound[which].kinds.flatMap((K) => [K.up, K.down]);
    for (const s of soundStarts(packs, Math.min(hi, n - 1))) {
      const to = Math.min(n, which === 'one' ? Math.max(hi, s) + 2 * FPS + 2 : Math.max(hi, s) + FPS);
      jobs.push({ kind: 'sound', which, s, lo: Math.max(0, lo - s), hi: hi - s, to, whole: s === 0 });
    }
    if (plan.soundOnly) continue;
    // strict: each count begun afresh, judging the seconds that begin from its own first picture to two seconds after it
    jobs.push({ kind: 'strict', which, s: 0, lo, hi, to: which === 'one' ? Math.min(n, hi + 2 * FPS + 2) : Math.min(n, hi + FPS), whole: true });
    for (let s = Math.max(0, lo - 2 * FPS + 1); s <= Math.min(n - FPS - 1, hi); s++) {
      const a = Math.max(0, lo - s), b = Math.min(2 * FPS - 1, hi - s);
      if (a > b || s + a + FPS > n) continue;
      const to = which === 'one' ? Math.min(n, s + b + 2 * FPS + 2) : Math.min(n, s + b + FPS);
      jobs.push({ kind: 'strict', which, s, lo: a, hi: b, to, whole: false });
    }
  }
  const results = [];
  await new Promise((done, fail) => {
    let next = 0, live = 0;
    for (let i = 0; i < plan.workers; i++) {
      // the main analyser's changes are copied to each worker once
      const w = new Worker(fileURLToPath(import.meta.url), { workerData: { half, n, shape: { hw, hh }, accDir, main, sound } });
      live++;
      w.on('message', (m) => { if (m) results.push(m); w.postMessage(next < jobs.length ? jobs[next++] : null); });
      w.on('error', fail);
      w.on('exit', () => { if (--live === 0) done(); });
    }
  });
  if (results.length !== jobs.length) throw new Error(`${results.length} of ${jobs.length} counts came back`);
  const tick = (r) => plan.skip + r.s + r.at + 1;
  const sum = (kind, which) => {
    const mine = results.filter((r) => r.kind === kind && r.which === which), whole = mine.find((r) => r.whole);
    const top = (key) => mine.reduce((b, r) => (r[key] > b[key] ? r : b), whole);
    const t = top('worst'), l = top('lower');
    return { worst: t.worst, lower: l.lower, whole: whole.worst, wholeLower: whole.lower, starts: mine.length, over: mine.filter((r) => r.worst > LINE).length, atStart: plan.skip + t.s + 1, atTick: tick(t) };
  };
  const rows = plan.only.map((which) => ({ name: { main: 'main analyser', place: 'place count', one: 'one count' }[which], sound: sum('sound', which), strict: plan.soundOnly ? 'not counted (--sound-only)' : sum('strict', which) }));
  console.log(`ticks judged: the seconds that begin from ${plan.skip + lo + 1} to ${plan.skip + hi + 1}${plan.from == null && plan.to == null ? ' (the whole capture)' : ''}; ${n} pictures`);
  console.log(plan.soundOnly ? 'the late-start figure (strict, RL-534) was NOT counted: --sound-only was on' : 'the late-start figure (strict, RL-534) was counted too: --sound-only was off');
  console.log(`count          | sound (RL-537)  figure  15% less  whole run  starts over (start, tick of the worst)${plan.soundOnly ? '' : ' | strict (RL-534)  figure  15% less  whole run'}`);
  for (const r of rows) console.log(`${r.name.padEnd(15)}|                 ${String(r.sound.worst).padEnd(8)}${String(r.sound.lower).padEnd(10)}${String(r.sound.whole).padEnd(11)}${`${r.sound.over} of ${r.sound.starts} (${r.sound.atStart}, ${r.sound.atTick})`.padEnd(40)}${plan.soundOnly ? '' : `|                  ${String(r.strict.worst).padEnd(8)}${String(r.strict.lower).padEnd(10)}${r.strict.whole}`}`);
  if (plan.json) writeFileSync(plan.json, JSON.stringify({ plan, rows }, null, 1));
  const over = (k) => rows.filter((r) => r[k].worst > LINE).map((r) => r.name);
  if (plan.soundOnly) {
    console.log(over('sound').length ? `OVER 3: sound ${over('sound').join(', ')}; the late-start figure was not counted (--sound-only)` : 'under: every sound figure is 3 or less; the late-start figure was not counted (--sound-only)');
    return over('sound').length ? 1 : 0;
  }
  console.log(over('sound').length || over('strict').length ? `OVER 3: sound ${over('sound').join(', ') || 'none'}; strict ${over('strict').join(', ') || 'none'}` : 'under: every figure is 3 or less, sound and strict');
  return over('sound').length || over('strict').length ? 1 : 0;
}

if (isMainThread && process.argv[1] === fileURLToPath(import.meta.url)) {
  process.exitCode = await run(process.argv.slice(2)).catch((e) => { console.error(`NO READING: ${e.message}`); return 2; });
}
