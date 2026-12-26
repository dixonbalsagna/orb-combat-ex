// The worst over every start (Legal RL-534): each count, begun at every tick, judging only the seconds that begin within the second after its own first second,
// plus the whole run. A figure is the worst of all of them. It reads pictures already captured (struggle-read --keep-pictures) and captures nothing.
//
// node tools/flash/every-start.mjs <folder of frame-*.png> [--skip N] [--workers N] [--only main,place,one] [--from TICK --to TICK] [--json out.json]
//   --from/--to  judge only the seconds that begin in these ticks (a stretch); default: the whole capture.
// Exit 0 every figure at or under 3, 1 over, 2 no reading.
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

const frameOf = (buf, w, h) => (k) => ({ w, h, data: buf.subarray(k * w * h * 4, (k + 1) * w * h * 4) });

if (!isMainThread) {
  const { full, half, n, shape, accDir, main } = workerData;
  const getHalf = frameOf(new Uint8Array(half), shape.hw, shape.hh);
  const one = oneCounter(accDir), places = placeCounter(accDir);
  const M = main ? { ...main, Pool: null } : null;
  if (M) M.Pool = new Function('maxWindow', `${cut(readFileSync(join(ROOT, 'tools', 'flash', 'wcag.js'), 'utf8').replace(/\r/g, ''), 'class Pool {', '\n/**\n * Analyses frames')}\nreturn Pool;`)(W.maxWindow);
  parentPort.on('message', (job) => {
    if (!job) { process.exit(0); }
    const { which, s, lo, hi } = job;
    const r = which === 'one' ? one(getHalf, s, Math.min(n, s + hi + 2 * FPS + 2), lo, hi)
      : which === 'main' ? mainFrom(M, s, Math.min(n, s + hi + FPS), lo, hi)
        : placeFrom(places, getHalf, s, Math.min(n, s + hi + FPS), lo, hi);
    parentPort.postMessage({ ...job, ...r });
  });
  parentPort.postMessage(null);
}

async function run(argv) {
  const plan = { dir: null, skip: 0, workers: 6, only: ['main', 'place', 'one'], from: null, to: null, json: null };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i], v = argv[i + 1];
    if (!a.startsWith('--')) plan.dir = a;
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
  let main = null;
  if (full) { const M = mainCounter(frameOf(full, first.w, first.h), n); main = { kinds: M.kinds, shape: M.shape }; }
  // every start: s judges the seconds that begin from a second after it to a second after that. Pictures are numbered from 0 here; picture k is tick skip + k + 1.
  const lo = plan.from != null ? plan.from - plan.skip - 1 : 0, hi = plan.to != null ? plan.to - plan.skip - 1 : n - FPS;
  const jobs = [];
  for (const which of plan.only) {
    jobs.push({ which, s: 0, lo, hi, whole: true });                                        // the whole run, its own first second included
    for (let s = Math.max(0, lo - 2 * FPS + 1); s <= Math.min(n - FPS - 1, hi - FPS); s++) {
      const a = Math.max(FPS, lo - s), b = Math.min(2 * FPS - 1, hi - s);
      if (a <= b && s + a + FPS <= n) jobs.push({ which, s, lo: a, hi: b, whole: false });
    }
  }
  const results = [];
  await new Promise((done, fail) => {
    let next = 0, live = 0;
    for (let i = 0; i < plan.workers; i++) {
      // the main analyser's changes are copied to each worker once
      const w = new Worker(fileURLToPath(import.meta.url), { workerData: { half, n, shape: { hw, hh }, accDir, main } });
      live++;
      w.on('message', (m) => { if (m) results.push(m); w.postMessage(next < jobs.length ? jobs[next++] : null); });
      w.on('error', fail);
      w.on('exit', () => { if (--live === 0) done(); });
    }
  });
  if (results.length !== jobs.length) throw new Error(`${results.length} of ${jobs.length} counts came back`);
  const tick = (r) => plan.skip + r.s + r.at + 1;
  const rows = plan.only.map((which) => {
    const mine = results.filter((r) => r.which === which), whole = mine.find((r) => r.whole), starts = mine.filter((r) => !r.whole);
    const top = (key) => mine.reduce((b, r) => (r[key] > b[key] ? r : b), whole);
    const t = top('worst'), l = top('lower');
    const spread = starts.length ? [Math.min(...starts.map((r) => r.worst)), Math.max(...starts.map((r) => r.worst))] : null;
    return { name: { main: 'main analyser', place: 'place count', one: 'one count' }[which], worst: t.worst, lower: l.lower, whole: whole.worst, wholeLower: whole.lower, starts: starts.length, atStart: t.whole ? null : plan.skip + t.s + 1, atTick: tick(t), over: starts.filter((r) => r.worst > LINE).length, spread };
  });
  console.log(`worst over every start (RL-534), ticks judged ${plan.skip + lo + 1} to ${plan.skip + Math.min(n, hi + FPS)}${plan.from == null ? ' (the whole capture)' : ''}; ${n} pictures`);
  console.log('count            figure  15% less area   whole run   starts over 3   worst found (start tick, tick)');
  for (const r of rows) console.log(`${r.name.padEnd(17)}${String(r.worst).padEnd(8)}${String(r.lower).padEnd(16)}${String(r.whole).padEnd(12)}${`${r.over} of ${r.starts}`.padEnd(16)}${r.atStart ?? 'whole run'}, ${r.atTick}`);
  if (plan.json) writeFileSync(plan.json, JSON.stringify({ plan, rows }, null, 1));
  const over = rows.some((r) => r.worst > LINE);
  console.log(over ? `OVER 3: ${rows.filter((r) => r.worst > LINE).map((r) => r.name).join(', ')}` : 'under: every figure is 3 or less');
  return over ? 1 : 0;
}

if (isMainThread && process.argv[1] === fileURLToPath(import.meta.url)) {
  process.exitCode = await run(process.argv.slice(2)).catch((e) => { console.error(`NO READING: ${e.message}`); return 2; });
}
