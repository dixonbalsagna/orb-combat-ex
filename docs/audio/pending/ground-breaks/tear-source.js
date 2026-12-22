// The long tear on VFX's step list: the recipes, the rule, the clips of a tier 3 throw on the folded range and on old high ground under snow, and their measurements.
// (The two 45 body-height clips, tear-1 and tear-2, were made by this file as first committed, before the shared list.)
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
  // one step, one voice: the crack on the step's tick, the slab's thud 5 ticks (83 ms) later, as the picture drops it
  'ground.tear.slab': rec(-4, 1.8, [R(820, 0.002, 0.06, 0.6), T(112, 78, 0.03, 0.14, 0.7), T(70, 44, 0.05, 0.32, 1.0, 0.0833), R(260, 0.004, 0.26, 0.85, 0.0833)]),
  'ground.tear.clod': rec(-7, 1.2, [R(330, 0.004, 0.11, 1.0), T(105, 230, 0.07, 0.13, 0.35, 0.03), R(560, 0.006, 0.07, 0.3, 0.05)]),
  'ground.tear.heap.rock': rec(-3, 1.8, [T(82, 42, 0.07, 0.6, 1.0), R(240, 0.006, 0.7, 0.8), R(800, 0.002, 0.09, 0.35), G(30, 0.25, 0.5, [100, 280], 0.07, 0.4, 0.08)], 2),
  'ground.tear.heap.wet': rec(-5, 1.3, [T(78, 44, 0.08, 0.45, 1.0), R(280, 0.01, 0.55, 0.9), R(620, 0.003, 0.12, 0.35), T(95, 210, 0.09, 0.16, 0.25, 0.22)], 2),
};
// Old high ground under snow (Art's second throw): no beds of rock to tear, only huge blocks breaking out, few and very big, each with its snow coming off first.
beds['ground.tear.granite'] = rec(-7, 1.4, [R(190, 0.03, 40, 1.0), R(420, 0.03, 40, 0.22)], 1);
beds['ground.tear.snow'] = rec(-8, 1.0, [R(380, 0.03, 40, 1.0, 0, { wobble: 0.55, wobble_hz: 6 }), R(900, 0.03, 40, 0.16, 0, { wobble: 0.8, wobble_hz: 9 })], 1);
// one step, one voice: the snow puffs off the top, then 5 ticks on the block breaks out, then it rolls its quarter turn
pieces['ground.tear.block'] = rec(-3, 1.8, [R(760, 0.025, 0.11, 0.3), T(64, 38, 0.07, 0.55, 1.0, 0.0833), R(200, 0.004, 0.6, 0.95, 0.0833), T(158, 92, 0.03, 0.15, 0.45, 0.0833), R(520, 0.003, 0.07, 0.4, 0.0833), T(72, 48, 0.05, 0.24, 0.55, 0.3), R(250, 0.006, 0.26, 0.55, 0.3)]);
pieces['ground.tear.heap.snow'] = rec(-3, 1.7, [T(70, 34, 0.09, 0.75, 1.0), R(190, 0.006, 0.85, 0.95), T(150, 80, 0.04, 0.18, 0.4), R(480, 0.003, 0.1, 0.35), R(640, 0.07, 0.55, 0.4, 0.17)], 2);
pieces['ground.tear.puff'] = rec(-9, 1.0, [R(620, 0.045, 0.2, 1.0), R(240, 0.05, 0.26, 0.6, 0.02)]);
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

// The body: the game's own skid friction (sim/world/slide.gd: a = 1200 + 1.2 v, stopping under 60), a tick at a time.
function skid(v0) { const t = []; let v = v0, x = 0; while (v > 60) { x += v / 60; v -= (1200 + 1.2 * v) / 60; t.push([Math.max(v, 0), x]); } return { t, secs: t.length / 60, bh: x / 75 }; }

// VFX's one step list, ported as it stands from render/vfx/skid_steps.gd (docs/vfx/pending/skid-slabs) and data/vfx/skid.json.
const BH = 75, LIST = { full_speed: 3600, close_k: 0.55, min_gap_ticks: 6, max_steps: 24, base_bh: 4 };
const stepLen = (u, base) => base * BH * (LIST.close_k + (1 - LIST.close_k) * Math.min(Math.max(u, 0), 1));
function steps(k, base = LIST.base_bh) {
  const out = []; let next = stepLen(1, base), n = 0, last = -1e9, made = 0;
  k.t.forEach(([v, d], tick) => {
    const u = v / LIST.full_speed;
    while (d >= next && made < LIST.max_steps) {
      if (tick - last >= LIST.min_gap_ticks) { out.push({ k: n, s: next, u: Math.min(u, 1.5), tick }); last = tick; made++; }
      n++; next += Math.max(stepLen(u, base), BH);
    }
  });
  return out;
}

const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
// The last stretch is only a thin furrow (rock: 4 body heights, about where the speed share falls under 0.3), so the tear thins before the heap.
const THIN = { u: 0.3, floor: 0.08, bed: -10, piece: -8 }, thin = u => clamp((THIN.u - u) / (THIN.u - THIN.floor), 0, 1);
function tear(cfg, v0) {
  const k = skid(v0), at = 0.25, list = steps(k, cfg.base);
  let out = new Float32Array(Math.trunc((at + k.secs + 1.8) * RATE));
  const add = (b, rate, db, t, pitch = 1) => {
    const n = Math.trunc(b.length * RATE / rate / pitch), o = new Float32Array(n);
    for (let i = 0; i < n; i++) { const p = i * pitch * rate / RATE, j = Math.trunc(p), f = p - j; o[i] = (b[j] ?? 0) * (1 - f) + (b[j + 1] ?? 0) * f; }
    out = S.mixInto(out, o, Math.trunc(t * RATE), S.dbToLin(db));
  };
  // the touch: the ground's own hit and break (already in the set)
  for (const [id, db, late = 0] of cfg.touch) { const s = buf(id); add(s.b, s.rate, db, at + late); }
  // the long tear under the steps: one loop, level and pitch following the speed, from 40 ms after the touch
  const loop = loopOf(cfg.bed), top = cfg.under && loopOf(cfg.under.bed), bed = new Float32Array(out.length), i0 = Math.trunc((at + 0.04) * RATE), end = at + k.secs, len = Math.trunc(end * RATE) - i0; let ph = 0;
  for (let i = 0; i < len; i++) {
    const ts = i / RATE, q = (ts + 0.04) * 60, a = Math.min(Math.trunc(q), k.t.length - 1), b = Math.min(a + 1, k.t.length - 1);
    const u = (k.t[a][0] + (k.t[b][0] - k.t[a][0]) * clamp(q - a, 0, 1)) / LIST.full_speed;
    const gain = S.dbToLin(cfg.bedDb + 12 * Math.log10(clamp(u, 0.2, 1.4)) + THIN.bed * thin(u)) * Math.min(1, ts / 0.08) * Math.min(1, (len / RATE - ts) / 0.1);
    ph += 0.8 + 0.2 * Math.min(u, 1.2);
    const j = Math.trunc(ph) % loop.length, f = ph - Math.trunc(ph);
    bed[i0 + i] = (loop[j] * (1 - f) + loop[(j + 1) % loop.length] * f) * gain;
    if (top) {      // what lies on top comes off first: its own loop for the first stretch, handing over across 4 body heights
      const d = k.t[a][1] + (k.t[b][1] - k.t[a][1]) * clamp(q - a, 0, 1), w = clamp((d - cfg.under.bh * BH + 150) / 300, 0, 1);
      bed[i0 + i] = bed[i0 + i] * Math.sqrt(w) + (top[j % top.length] * (1 - f) + top[(j + 1) % top.length] * f) * gain * S.dbToLin(cfg.under.db - cfg.bedDb) * Math.sqrt(1 - w);
    }
  }
  out = S.mixInto(out, bed, 0, 1);
  // the steps: each one the picture's slab, crack then thud; big and low near the touch, smaller near the stop
  for (const st of list) add(one(pieces, cfg.piece, st.k % 3), 24000, cfg.pieceDb + 6 * Math.log10(clamp(st.u, 0.15, 1.3)) + (st.u < THIN.u ? THIN.piece : 0), at + (st.tick + 1) / 60, cfg.pitches[st.k % cfg.pitches.length] * (0.9 + 0.16 * (1 - Math.min(st.u, 1))));
  // the stop: the heap's last thud on the tick the body stops, the ground's settle, then the last pieces further apart
  add(one(pieces, cfg.heap, 0), 24000, cfg.heapDb, end);
  const a = buf(cfg.after); add(a.b, a.rate, cfg.afterDb, end + 0.15);
  [[0.25, -11, 1.0], [0.48, -15, 1.1], [0.8, -19, 0.95]].forEach(([d, db, p], q) => add(one(pieces, cfg.tail || cfg.piece, q), 24000, (cfg.tailDb ?? cfg.pieceDb) + db, end + d, p));
  return { out, k, list, bed, end };
}

const KINDS = {
  folded: { touch: [['surf.rock.hit', -2], ['ground.break.strata', 2]], bed: 'ground.tear.rock', bedDb: -7, piece: 'ground.tear.slab', pieceDb: -6, pitches: [1, 0.93, 1.05, 0.96], heap: 'ground.tear.heap.rock', heapDb: -2, after: 'ground.after.strata', afterDb: -5 },
  'old-high-ground-snow': { touch: [['surf.snow.hit', -1], ['ground.break.snow', 0], ['surf.rock.hit', -5, 0.11], ['ground.break.rock', -1, 0.11]], base: 10, under: { bed: 'ground.tear.snow', bh: 7, db: -13 },
    bed: 'ground.tear.granite', bedDb: -16, piece: 'ground.tear.block', pieceDb: -2, pitches: [0.92, 1.02, 0.96, 1.08], heap: 'ground.tear.heap.snow', heapDb: -1, after: 'ground.after.snow', afterDb: -3, tail: 'ground.tear.puff', tailDb: -3 },
};
// share of the energy under 150 Hz (two low-passes), and the number of separate blows: 20 ms slices that jump 6 dB over the quietest of the 80 ms before
const low = b => { const a = Math.exp(-2 * Math.PI * 150 / RATE); let l1 = 0, l2 = 0, e = 0, all = 0; for (const x of b) { l1 = (1 - a) * x + a * l1; l2 = (1 - a) * l1 + a * l2; e += l2 * l2; all += x * x; } return e / all; };
const hits = b => { const n = RATE / 50, env = []; for (let i = 0; i + n <= b.length; i += n) { let s = 0; for (let j = i; j < i + n; j++) s += b[j] * b[j]; env.push(10 * Math.log10(s / n + 1e-12)); } let c = 0, hold = 0; for (let i = 4; i < env.length; i++) { if (i >= hold && env[i] - Math.min(...env.slice(i - 4, i)) > 6 && env[i] > -30) { c++; hold = i + 5; } } return c; };
const share = (b, fc) => { const h = Float32Array.from(b); const n = 4; let e = 0, t = 0; const a = Math.exp(-2 * Math.PI * fc / RATE); let l1 = 0, l2 = 0, l3 = 0, l4 = 0; for (let i = 0; i < h.length; i++) { l1 = (1 - a) * h[i] + a * l1; l2 = (1 - a) * l1 + a * l2; l3 = (1 - a) * l2 + a * l3; l4 = (1 - a) * l3 + a * l4; const hi = h[i] - l4; e += hi * hi; t += h[i] * h[i]; } return e / t; };

for (const [kind, cfg] of Object.entries(KINDS)) {
  const r = tear(cfg, 4600), name = 'throw-tier3-' + (kind === 'folded' ? 'folded-range' : kind);
  const p = S.peak(r.out); if (p > 0.98) for (let i = 0; i < r.out.length; i++) r.out[i] *= 0.98 / p;
  S.writeWav(OUT + 'clips/' + name + '.wav', r.out, RATE);
  const [hz, over2k] = S.specAll(r.out, RATE), part = (a, b) => r.out.slice(Math.trunc(a * RATE), Math.trunc(b * RATE));
  console.log(name, '|', r.k.secs.toFixed(2), 's', r.k.bh.toFixed(1), 'body heights |', r.list.length, 'steps at ticks', r.list.map(s => s.tick).join(' '), '| stop at tick', r.k.t.length);
  console.log('  heard centre', Math.round(hz), 'Hz', (over2k * 100).toFixed(1) + '% over 2 kHz | loudest 250 ms: touch', S.loudest(part(0.25, 0.5), RATE, 250).toFixed(1),
    'the slide', S.loudest(part(0.55, r.end), RATE, 250).toFixed(1), 'the stop', S.loudest(part(r.end, r.end + 0.4), RATE, 250).toFixed(1), 'the 0.15 s before the heap', S.loudest(part(r.end - 0.15, r.end - 0.01), RATE, 100).toFixed(1),
    'dB | small speaker', S.loudest(S.smallSpeaker(part(0.55, r.end), RATE), RATE, 250).toFixed(1), '| under 150 Hz', (low(r.out) * 100).toFixed(0) + '% of the energy | hits you could count during the slide', hits(part(0.45, r.end)));
}
const today = buf('impact.crater'); console.log('today one crater: loudest', S.loudest(today.b, today.rate, 250).toFixed(1), 'centre', Math.round(S.specAll(today.b, today.rate)[0]));
require('fs').writeFileSync(OUT + 'tear-recipes.json', JSON.stringify({ note: 'The long tear on VFX\'s step list (docs/audio/ground-breaks.md §9). Proposed, not in the game. Beds are loops.', seed: SEED, beds, pieces, kinds: KINDS }, null, 1) + '\n');
