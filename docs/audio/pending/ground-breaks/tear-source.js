// The long tear: the recipes, the rule that drives them by the body's speed, two clips and their measurements.
'use strict';
const S = require('./synth.js');
const path = require('path');
const { recipes } = require('./recipes-source.js');
// Run from anywhere in the repository: node docs/audio/pending/ground-breaks/tear-source.js
const DATA = path.join(__dirname, '../../../../audio/data/');
const imp = require(DATA + 'impacts.json'), world = require(DATA + 'world_cues.json'), all = { ...world.sounds, ...recipes }, done = {};
const buf = id => done[id] ||= { b: S.render(imp.sounds?.[id] || all[id], imp.bank_seed, id, 0), rate: (imp.sounds?.[id] || all[id]).rate };
const RATE = 24000;
const OUT = __dirname + '/';
const SEED = 20261222;

const T = (f, f_to, tau, t60, gain, at = 0) => ({ type: 'tone', f, f_to, tau, attack: 0.004, t60, gain, at });
const R = (lp, attack, t60, gain, at = 0, x = {}) => ({ type: 'rumble', lp, attack, t60, gain, at, ...x });
const G = (rate0, tau, len, f, t60, gain, at = 0) => ({ type: 'grains', rate0, tau, len, f, t60, gain, at, click: 0 });
const rec = (peak_db, drive, layers, variants = 3) => ({ rate: 24000, variants, drive, peak_db, jitter: { f: 0.09, t60: 0.1, gain: 0.1 }, layers });

// Beds are loops: rendered long and flat, then folded onto themselves so there is no seam.
const beds = {
  'ground.tear.rock': rec(-6, 1.6, [R(360, 0.02, 40, 1.0), R(700, 0.02, 40, 0.3, 0, { wobble: 0.7, wobble_hz: 11 }), G(34, 99, 1.6, [110, 300], 0.05, 0.5)], 1),
  'ground.tear.wet': rec(-8, 1.2, [R(260, 0.03, 40, 1.0, 0, { wobble: 0.45, wobble_hz: 5 }), R(520, 0.03, 40, 0.28, 0, { wobble: 0.9, wobble_hz: 8 }), G(14, 99, 1.6, [120, 240], 0.09, 0.35)], 1),
};
// Pieces: what the ground does, one for each stretch the body covers.
const pieces = {
  'ground.tear.slab': rec(-4, 1.8, [R(900, 0.002, 0.05, 0.55), T(120, 82, 0.03, 0.16, 0.8), T(74, 50, 0.04, 0.26, 1.0, 0.085), R(300, 0.004, 0.2, 0.7, 0.085)]),
  'ground.tear.clod': rec(-7, 1.2, [R(330, 0.004, 0.11, 1.0), T(105, 230, 0.07, 0.13, 0.35, 0.03), R(560, 0.006, 0.07, 0.3, 0.05)]),
  'ground.tear.heap.rock': rec(-3, 1.8, [T(82, 42, 0.07, 0.6, 1.0), R(240, 0.006, 0.7, 0.8), R(800, 0.002, 0.09, 0.35), G(30, 0.25, 0.5, [100, 280], 0.07, 0.4, 0.08)], 2),
  'ground.tear.heap.wet': rec(-5, 1.3, [T(78, 44, 0.08, 0.45, 1.0), R(280, 0.01, 0.55, 0.9), R(620, 0.003, 0.12, 0.35), T(95, 210, 0.09, 0.16, 0.25, 0.22)], 2),
};
const cache = new Map();
const one = (set, id, v) => { const k = id + v; if (!cache.has(k)) cache.set(k, S.render(set[id], SEED, id, v)); return cache.get(k); };
function loopOf(id) {
  const x = Math.trunc(0.2 * RATE), n = Math.trunc(1.3 * RATE);
  const r = { ...beds[id] }; const raw = S.render(r, SEED, id, 0);
  const o = new Float32Array(n);
  for (let i = 0; i < n; i++) o[i] = raw[i + x] ?? 0;
  for (let i = 0; i < x; i++) { const a = i / x; o[n - x + i] = o[n - x + i] * Math.sqrt(1 - a) + (raw[i] ?? 0) * Math.sqrt(a); }
  return o;
}

// The body: the game's own skid friction (sim/world/slide.gd: a = 1200 + 1.2 v, stopping under 60).
function skid(v0) { const t = [], dt = 1 / RATE; let v = v0, x = 0; while (v > 60) { t.push([v, x]); x += v * dt; v -= (1200 + 1.2 * v) * dt; } return { t, secs: t.length / RATE, bh: x / 75 }; }

const VREF = 3600, clamp = (v, a, b) => Math.min(b, Math.max(a, v));
function tear(cfg, v0) {
  const k = skid(v0), at = 0.25, i0 = Math.trunc((at + 0.04) * RATE);
  let out = new Float32Array(Math.trunc((at + k.secs + 1.8) * RATE));
  const add = (b, rate, db, t, pitch = 1) => {
    const n = Math.trunc(b.length * RATE / rate / pitch), o = new Float32Array(n);
    for (let i = 0; i < n; i++) { const p = i * pitch * rate / RATE, j = Math.trunc(p), f = p - j; o[i] = (b[j] ?? 0) * (1 - f) + (b[j + 1] ?? 0) * f; }
    out = S.mixInto(out, o, Math.trunc(t * RATE), S.dbToLin(db));
  };
  // the touch: the ground's own hit and break (already in the set)
  for (const [id, db] of cfg.touch) { const s = buf(id); add(s.b, s.rate, db, at); }
  // the bed: one loop, level and pitch following the speed
  const loop = loopOf(cfg.bed), bed = new Float32Array(out.length); let ph = 0;
  for (let i = 0; i < k.t.length; i++) {
    const u = k.t[i][0] / VREF, ts = i / RATE;
    const gain = S.dbToLin(cfg.bedDb + 12 * Math.log10(clamp(u, 0.08, 1.4))) * Math.min(1, ts / 0.08) * Math.min(1, (k.secs - ts) / 0.1);
    ph += 0.8 + 0.2 * Math.min(u, 1.2);
    const j = Math.trunc(ph) % loop.length, f = ph - Math.trunc(ph);
    bed[i0 + i] = (loop[j] * (1 - f) + loop[(j + 1) % loop.length] * f) * gain;
  }
  out = S.mixInto(out, bed, 0, 1);
  // the pieces: one for each stretch covered, so their rate is the speed; never closer than 90 ms
  let next = 0.6 * cfg.every * 75, lastT = -1, n = 0;
  for (let i = 0; i < k.t.length; i++) {
    const [v, x] = k.t[i], u = v / VREF, ts = i / RATE;
    if (x >= next && ts - lastT >= 0.09) {
      add(one(pieces, cfg.piece, n % 3), 24000, cfg.pieceDb + 6 * Math.log10(clamp(u, 0.15, 1.3)), at + 0.04 + ts, cfg.pitches[n % cfg.pitches.length] * (0.92 + 0.08 * Math.min(u, 1)));
      n++; lastT = ts; next += cfg.every * 75 * (0.55 + 0.45 * Math.min(u, 1));
    }
  }
  // the stop: the heap, then the last pieces, further and further apart
  const end = at + 0.04 + k.secs;
  add(one(pieces, cfg.heap, 0), 24000, cfg.heapDb, end - 0.03);
  const a = buf(cfg.after); add(a.b, a.rate, cfg.afterDb, end + 0.12);
  [[0.22, -9, 0.95], [0.43, -13, 1.06], [0.74, -17, 0.9]].forEach(([d, db, p], q) => add(one(pieces, cfg.piece, q), 24000, cfg.pieceDb + db, end + d, p));
  return { out, k, n, bed };
}

const KINDS = {
  folded: { touch: [['surf.rock.hit', -4], ['ground.break.strata', 0]], bed: 'ground.tear.rock', bedDb: -7, piece: 'ground.tear.slab', pieceDb: -6, every: 4, pitches: [1, 0.9, 1.07, 0.95], heap: 'ground.tear.heap.rock', heapDb: -2, after: 'ground.after.strata', afterDb: -5 },
  wet: { touch: [['surf.mud.hit', -1], ['ground.break.mud', 3]], bed: 'ground.tear.wet', bedDb: -4, piece: 'ground.tear.clod', pieceDb: -4, every: 4, pitches: [1, 1.12, 0.9, 1.05, 0.94], heap: 'ground.tear.heap.wet', heapDb: 1, after: 'ground.after.mud', afterDb: -2 },
};
const share = (b, fc) => { const h = Float32Array.from(b); const n = 4; let e = 0, t = 0; const a = Math.exp(-2 * Math.PI * fc / RATE); let l1 = 0, l2 = 0, l3 = 0, l4 = 0; for (let i = 0; i < h.length; i++) { l1 = (1 - a) * h[i] + a * l1; l2 = (1 - a) * l1 + a * l2; l3 = (1 - a) * l2 + a * l3; l4 = (1 - a) * l3 + a * l4; const hi = h[i] - l4; e += hi * hi; t += h[i] * h[i]; } return e / t; };

for (const [name, cfg] of Object.entries(KINDS)) {
  const r = tear(cfg, 6000);
  const p = S.peak(r.out); if (p > 0.98) for (let i = 0; i < r.out.length; i++) r.out[i] *= 0.98 / p;
  S.writeWav(OUT + 'clips/tear-' + (name === 'folded' ? '1-folded-range' : '2-wet-soil') + '.wav', r.out, RATE);
  const [hz, over2k] = S.specAll(r.out, RATE);
  const touch = r.out.slice(Math.trunc(0.25 * RATE), Math.trunc(0.55 * RATE));
  const mid = r.out.slice(Math.trunc(0.6 * RATE), Math.trunc((0.25 + r.k.secs) * RATE));
  console.log(name, 'skid', r.k.secs.toFixed(2) + ' s', Math.round(r.k.bh) + ' bh', 'pieces', r.n, '| heard centre', Math.round(hz), 'Hz', (over2k * 100).toFixed(1) + '% over 2 kHz',
    '| loudest 250 ms: touch', S.loudest(touch, RATE, 250).toFixed(1), 'body of the tear', S.loudest(mid, RATE, 250).toFixed(1), 'bed alone', S.loudest(r.bed, RATE, 250).toFixed(1), 'dB | peak', S.peak(r.out).toFixed(2), '| small speaker', S.loudest(S.smallSpeaker(mid, RATE), RATE, 250).toFixed(1));
}
const today = buf('impact.crater'); console.log('today one crater: loudest', S.loudest(today.b, today.rate, 250).toFixed(1), 'centre', Math.round(S.specAll(today.b, today.rate)[0]));
require('fs').writeFileSync(OUT + 'tear-recipes.json', JSON.stringify({ note: 'The long tear (docs/audio/ground-breaks.md §5). Proposed, not in the game. Beds are loops.', seed: SEED, beds, pieces, kinds: KINDS }, null, 1) + '\n');
