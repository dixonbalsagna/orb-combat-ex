// Layered cliff rock: a standing face and a soil slope behind an open rock shelf. The face takes blows by notching
// and biting; the slope takes them by letting go. Bed rocks and tones are kinds/rock.mjs's, from materials.json.
const Z = 440;                                     // the face's foot, behind everything that lies on the shelf
const H = 184;                                     // top of the face
const SHALE = '#655d55', SAND = '#94836d', LIME = '#a79d88', GRANITE = '#a39a8b', CAP = '#56603f', TOP = '#697249';
const SOIL = '#6b5338', SOIL2 = '#7b6145', TURF = '#667040';
// beds by height: thick and thin, never the same order twice
const BEDS = [[0, 22, SHALE], [22, 34, SAND], [34, 92, LIME], [92, 104, SHALE], [104, 118, SAND], [118, 168, GRANITE], [168, H, CAP]];
const STEP = 66;
const SL = { x0: 0, x1: 500, mid: 250 };         // the soil slope banked against the face

// what a blow has taken out of the face: deeper toward the top, never an overhang
const BITES = {
  broken: [{ x: -90, half: 120, foot: 0, top: 120, from: 60 }],
  wrecked: [{ x: -110, half: 210, foot: 60, top: 250, from: 0 }, { x: -470, half: 100, foot: 0, top: 110, from: 70 }, { x: 250, half: 175, foot: 20, top: 190, from: 0 }],
};
function lineZ(G, state, x, k) {
  const i = Math.round(x / STEP), [lo] = BEDS[k];
  let z = Z + k * 11 + (G.hash(i, 5) - 0.5) * 46 + (G.hash(i, k, 8) - 0.5) * 10;
  for (const b of BITES[state] || []) {
    const u = Math.abs(x - b.x) / b.half;
    if (u < 1 && lo >= b.from) z += (b.foot + (b.top - b.foot) * lo / H) * Math.min(1, (1 - u) * 1.9) * (0.82 + G.hash(i, k, 12) * 0.36);
  }
  return z;
}
function face(G, cam, state, x0, x1) {
  const xs = [], st = x1 - x0 > 10000 ? STEP * 2 : STEP;
  for (let i = Math.floor(x0 / st); i * st <= x1; i++) xs.push(i * st + (G.hash(i, 3) - 0.5) * STEP * 0.5);
  const at = (i, k) => lineZ(G, state, Math.round(xs[i] / STEP) * STEP, k), last = BEDS.length - 1;
  let s = '';
  // the ground on top
  for (let i = 0; i < xs.length - 1; i++) s += G.poly(cam, [[xs[i], H, at(i, last)], [xs[i + 1], H, at(i + 1, last)], [xs[i + 1], H, 3600], [xs[i], H, 3600]], TOP);
  for (let i = Math.floor(x0 / 170); i * 170 < x1; i++) for (let j = 0; j < 9; j++) {
    const x = i * 170 + G.hash(i, j, 1) * 150, z = Z + 260 + j * j * 34 + G.hash(i, j, 2) * 90, t = G.hash(i, j, 3);
    if (t < 0.6) s += G.poly(cam, G.blotch(x, z, 50 + t * 70, 24 + t * 40, i * 13 + j, 8, 0.6).map((p) => [p[0], H, p[2]]), t < 0.3 ? '#747c55' : t < 0.45 ? '#5c6545' : '#73606a');
  }
  // beds from the top down; each lower bed stands in front of the one above and carries a lit ledge
  for (let k = last; k >= 0; k--) {
    const [lo, hi, base] = BEDS[k];
    const segs = xs.slice(0, -1).map((x, i) => ({ i, d: cam.depth([(x + xs[i + 1]) / 2, lo, (at(i, k) + at(i + 1, k)) / 2]) })).sort((a, b) => b.d - a.d);
    for (const { i } of segs) {
      const a = xs[i], b = xs[i + 1], za = at(i, k), zb = at(i + 1, k);
      if (k < last && cam.C[1] > hi) s += G.poly(cam, [[a, hi, za], [b, hi, zb], [b, hi, at(i + 1, k + 1) + 1], [a, hi, at(i, k + 1) + 1]], G.mix(base, G.RULES.litTo, 0.13));
      const l = Math.hypot(b - a, zb - za), d = (-(zb - za) * 0.857 + (b - a) * 0.514) / l;
      const fresh = za - lineZ(G, 'healthy', Math.round(a / STEP) * STEP, k) > 20 && k < last ? G.mix(base, '#c4b594', 0.34) : base;   // newly broken rock is paler
      const tone = d > 0.82 ? G.mix(fresh, G.RULES.litTo, G.RULES.litMix * 0.7) : d < 0.15 ? G.mix(fresh, G.RULES.shadeTo, G.RULES.shadeMix) : fresh;
      s += G.poly(cam, [[a, lo, za], [b, lo, zb], [b, hi, zb], [a, hi, za]], tone);
      if (k === last - 1 && fresh !== base) s += G.poly(cam, [[a, hi - 17, za - 1], [b, hi - 17, zb - 1], [b, hi, zb - 1], [a, hi, za - 1]], d < 0.15 ? '#4c3a26' : SOIL);
      // upright joints break the thicker beds into blocks
      if (k < last && hi - lo > 14 && G.hash(i, k, 21) < 0.36) {
        const t = 0.25 + G.hash(i, k, 22) * 0.5, m = (u) => [a + (b - a) * u, za + (zb - za) * u], p = m(t), q = m(t + 0.07), r = m(t + 0.04);
        s += G.poly(cam, [[p[0], hi, p[1]], [q[0], hi, q[1]], [r[0], lo + (G.hash(i, k, 23) < 0.5 ? 0 : (hi - lo) * 0.35), r[1]]], G.mix(fresh, G.RULES.shadeTo, 0.45));
      }
    }
  }
  for (const [from, t] of [[900, 0.12], [2200, 0.16]]) s += `<g fill-opacity="${t}">${G.poly(cam, [[x0, H, from], [x1, H, from], [x1, H, 3600], [x0, H, 3600]], '#c8dae6', ' stroke="none"')}</g>`;
  if (state === 'scuffed') for (const [x, y, w, h, seed] of [[-60, 70, 46, 24, 1], [12, 46, 26, 15, 2], [-114, 108, 22, 13, 3], [-16, 104, 15, 10, 4], [40, 80, 12, 8, 5]]) {
    const k = BEDS.findIndex(([lo, hi]) => y >= lo && y < hi), z = Math.min(lineZ(G, state, x - w / 2, k), lineZ(G, state, x, k), lineZ(G, state, x + w / 2, k)) - 30;
    const r = G.rng(seed), pts = Array.from({ length: 7 }, (_, i) => { const a = i / 7 * Math.PI * 2, m = 0.65 + r() * 0.6; return [x + Math.cos(a) * w / 2 * m, y + Math.sin(a) * h / 2 * m, z]; });
    s += G.poly(cam, pts, '#bbb19a') + G.poly(cam, pts.map((p) => [x + (p[0] - x) * 0.55 + 4, y + (p[1] - y) * 0.55 - 3, z - 1]), '#a2967f');
  }
  return s;
}

// a small wind-bent tree or a scrub bush; lean is degrees from upright (90 = lying)
const tree = (G, x, y, z, h, lean, bush) => ({ x, y, z, draw: (cam) => {
  const [sx, sy] = cam.proj([x, y, z]), s = cam.scale([x, y, z]) * h;
  if (s < 3) return '';
  const p = (pts, fill) => `<path d="${G.path(pts.map(([u, v]) => [sx + u * s, sy - v * s]))}" fill="${fill}"/>`;
  const body = bush ? p([[-0.55, 0], [-0.42, 0.4], [-0.05, 0.56], [0.4, 0.42], [0.55, 0]], '#4c3c4c') + p([[-0.42, 0.4], [-0.05, 0.56], [0.16, 0.48], [-0.2, 0.3]], '#6c4e66')
    : p([[-0.06, 0], [-0.035, 0.55], [0.05, 0.55], [0.07, 0]], '#4a382c') + p([[-0.34, 0.34], [-0.12, 0.72], [-0.2, 0.74], [0.08, 1.04], [0.22, 0.76], [0.14, 0.75], [0.36, 0.36]], '#34502f') + p([[-0.34, 0.34], [-0.12, 0.72], [-0.2, 0.74], [0.08, 1.04], [0, 0.34]], '#476638');
  return lean ? `<g transform="rotate(${lean.toFixed(0)} ${sx.toFixed(1)} ${sy.toFixed(1)})">${body}</g>` : body;
} });
// where the slope's surface is: u across (x), v up it (0 foot, 1 top)
function onSlope(G, x, v) {
  const edge = Math.max(0.08, Math.min(1, (x - SL.x0) / 130, (SL.x1 - x) / 130)), j = Math.round(x / 54), k = Math.round(v * 6);
  const z = Z - 40 - 190 * edge + (170 * edge + 30) * v + (G.hash(j, k, 41) - 0.5) * 18;
  return [x + (G.hash(j, k, 42) - 0.5) * (v > 0 && v < 1 ? 22 : 8), (H - 6) * edge * v ** 1.12 + (v > 0 && v < 1 ? (G.hash(j, k, 43) - 0.5) * 12 : 0), z];
}
// how much of the slope still stands at x: it breaks away above this height
function holds(G, state, x) {
  const half = state === 'wrecked' ? 172 : state === 'broken' ? 80 : 0, u = half ? Math.abs(x - SL.mid) / half : 2;
  if (u >= 1) return 1;
  return Math.min(1, (state === 'wrecked' ? 0.46 : 0.62) + u ** 4 * 0.6 + (G.hash(Math.round(x / 54), 44) - 0.5) * 0.14);
}
const PLANTS = [[50, 0.3, 74], [70, 0.64, 66], [130, 0.82, 80], [204, 0.55, 86], [268, 0.74, 70], [322, 0.3, 78], [372, 0.66, 84], [428, 0.74, 70], [462, 0.45, 60], [250, 0.2, 56]];
function slope(G, cam, state) {
  let s = '';
  const N = 9, M = 6, xs = Array.from({ length: N + 1 }, (_, i) => SL.x0 + (SL.x1 - SL.x0) * i / N);
  for (let j = M - 1; j >= 0; j--) {
    const order = xs.slice(0, -1).map((x, i) => i).sort((a, b) => Math.abs(cam.C[0] - xs[b]) - Math.abs(cam.C[0] - xs[a]));
    for (const i of order) {
      const a = xs[i], b = xs[i + 1], mx = (a + b) / 2;
      const top = (x) => Math.min((j + 1) / M, holds(G, state, x)), bot = j / M;
      if (top(a) <= bot && top(b) <= bot) continue;
      const q = [onSlope(G, a, bot), onSlope(G, b, bot), onSlope(G, b, Math.max(bot, top(b))), onSlope(G, a, Math.max(bot, top(a)))];
      const slid = state !== 'healthy' && state !== 'scuffed' && holds(G, state, mx) < 0.97;
      const base = slid ? ((i + j) % 3 ? SOIL : SOIL2) : (G.hash(i, j, 45) < 0.3 ? '#596238' : G.hash(i, j, 45) > 0.8 ? '#737a4a' : TURF);
      const lit = i < 3 ? G.mix(base, G.RULES.litTo, 0.1) : i > 6 ? G.mix(base, G.RULES.shadeTo, 0.2) : base;
      if (slid) q.forEach((p) => { p[1] *= 0.72; });
      s += G.poly(cam, q, lit);
      // raking streaks down the slid ground, from the break to the foot
      if (slid && j === 0 && G.hash(i, 47) < 0.75) { const t = 0.2 + G.hash(i, 48) * 0.5, top = holds(G, state, mx) * 0.72, at = (u, v) => { const p = onSlope(G, a + (b - a) * u, v / 0.72); return [p[0], p[1] * 0.72 + 1, p[2] - 3]; }; s += G.poly(cam, [at(t, top), at(t + 0.09, top), at(t + 0.2, 0.02), at(t + 0.1, 0.02)], G.mix(SOIL, G.RULES.shadeTo, 0.16)); }
      // the clean edge of the scar: turf lip over a band of raw soil
      if (slid && holds(G, state, a) <= (j + 1) / M && holds(G, state, a) > bot) s += G.poly(cam, [q[3], q[2], [q[2][0], q[2][1] + 5, q[2][2]], [q[3][0], q[3][1] + 5, q[3][2]]], G.mix(SOIL2, G.RULES.litTo, 0.16));
    }
  }
  // trees and scrub that still stand; those above the break have gone down with their ground
  for (const [i, [x, v, h]] of PLANTS.map((p, i) => [i, p]).sort((a, b) => b[1][1] - a[1][1])) {
    const keep = holds(G, state, x);
    if (v > keep - 0.02) continue;
    const p = onSlope(G, x, v), lean = keep < 0.97 && v > keep - 0.3 ? (i % 2 ? 26 : -18) : 0;
    s += tree(G, p[0], p[1], p[2] - 4, i % 3 === 2 ? h * 0.55 : h, lean, i % 3 === 2).draw(cam);
  }
  return s;
}
// the tongue: a low fan of soil, rafts of turf still carrying their trees, and blocks in three sizes
function tongue(G, cam, state) {
  if (state !== 'wrecked' && state !== 'broken') return '';
  const big = state === 'wrecked', foot = Z - 210, reach = big ? 96 : 56, half = big ? 122 : 70, r = G.rng(big ? 77 : 78);
  const lobe = (w, len, y, tone, seed) => {
    const q = G.rng(seed), pts = [[SL.mid - w * 0.62, y, foot + 70], [SL.mid + w * 0.62, y, foot + 70]];
    for (let i = 0; i <= 8; i++) { const a = i / 8 * Math.PI; pts.push([SL.mid + Math.cos(a) * w * (0.85 + q() * 0.3) - len * 0.18, y, foot + 30 - Math.sin(a) * len * (0.82 + q() * 0.36)]); }
    return G.poly(cam, pts, tone);
  };
  // two flat steps of spoil, each with a dark front so it reads as a heap with thickness
  let s = lobe(half + 14, reach + 14, 0, '#453524', 5) + lobe(half, reach, 9, SOIL, 5) + lobe(half * 0.66, reach * 0.62, 13, '#4f3e2a', 6) + lobe(half * 0.62, reach * 0.55, 22, SOIL2, 6);
  const out = [];
  const block = (x, z, size, seed, y) => G.piece({ x, z, y, size, seed, style: seed % 4 ? 'block' : 'slab', top: seed % 3 ? LIME : GRANITE, side: seed % 3 ? '#7a6e5c' : SHALE });
  const spots = big ? [[2, 62, 70], [5, 36, 46], [11, 18, 25]] : [[1, 44, 52], [4, 28, 34], [9, 14, 20]];
  let n = 0;
  for (const [count, lo, hi] of spots) for (let i = 0; i < count; i++) {
    const a = r() * Math.PI, d = Math.sqrt(r()), size = lo + r() * (hi - lo);
    const e = 0.35 + 0.65 * d;
    out.push(block(SL.mid + Math.cos(a) * half * e - reach * 0.18 * Math.sin(a) * e, foot + 40 - Math.sin(a) * reach * e, size, 800 + (big ? 0 : 60) + n++, 10));
  }
  for (const [dx, dz, size, lean] of big ? [[-96, -62, 64, 34], [112, -52, 70, -55]] : [[-10, -20, 46, 24]]) {
    const x = SL.mid + dx - 20, z = foot + dz, raft = G.piece({ x, z, y: 16, size, seed: 870 + dx, style: 'flap', top: TURF, side: SOIL });
    out.push(raft, tree(G, x + 4, 26, z - 2, size * 0.95, lean, false), tree(G, x - size * 0.28, 24, z - 6, size * 0.36, lean * 0.5, true));
  }
  if (big) for (const [x, z, h, lean] of [[SL.mid - 10, foot - 74, 72, -86]]) out.push(tree(G, x, 12, z, h, lean, false));
  return s + G.sorted(cam, out);
}
// blocks lying on the shelf under the face: more of them, and larger, as the face is bitten
function fallen(G, state, x0, x1) {
  const out = [], add = (x, z, size, seed, style) => out.push(G.piece({ x, z: Math.min(z, lineZ(G, state, x, 0) - size * 0.55), size, seed, style: style || 'block', top: seed % 3 ? LIME : GRANITE, side: seed % 3 ? '#7a6e5c' : SHALE }));
  const r = G.rng(131);
  for (let i = Math.floor(x0 / 190); i * 190 < x1; i++) { const x = i * 190 + G.hash(i, 31) * 150; if (x < SL.x0 - 40 || x > SL.x1) add(x, Z - 30 - G.hash(i, 32) * 40, 13 + G.hash(i, 33) * 18, 900 + Math.abs(i)); }
  if (state === 'scuffed') for (let i = 0; i < 6; i++) add(-110 + r() * 150, Z - 30 - r() * 80, 12 + r() * 10, 300 + i);
  if (state === 'broken') for (let i = 0; i < 13; i++) add(-200 + r() * 230, Z - 20 - r() * 120, i < 3 ? 46 + r() * 14 : 14 + r() * 24, 400 + i, i % 3 ? 'block' : 'slab');
  if (state === 'wrecked') {
    for (let i = 0; i < 24; i++) add(-330 + r() * 340, Z + 40 - r() * 190, i < 4 ? 54 + r() * 18 : i < 13 ? 32 + r() * 16 : 15 + r() * 14, 500 + i, i % 4 ? 'block' : 'slab');
    for (let i = 0; i < 8; i++) add(-540 + r() * 150, Z - r() * 100, i < 2 ? 46 : 16 + r() * 18, 600 + i);
  }
  return out;
}

export default {
  title: 'Layered cliff rock',
  line: 'A rock face and a soil slope behind an open shelf, heath on top. Bed rocks as World names them, tones from materials.json.',
  breaks: 'The face chips, notches from the top, then bites back to the foot. The slope lets go: a bedded scar above, a tongue of blocks and soil below.',
  states: { healthy: 'level beds, a wooded slope', scuffed: 'pale chips on the face', broken: 'a notch and a small slip', wrecked: 'bitten face, the slope let go' },
  sky: { top: '#4a84c0', horizon: '#c8dae6' },
  surface: { base: '#877c6a', cellW: 76, cellD: 64, jitter: 0.34, patches: [['#938874', 0.2], ['#787061', 0.18], ['#6c7152', 0.07]] },
  scuffTone: '#d6cab0',
  layers: [
    { to: 22, label: 'weathered skin', tones: ['#a39a88'] },
    { to: 70, label: 'shale', tones: [SHALE] },
    { to: 84, label: 'limestone', tones: [LIME] },
    { to: 94, label: 'sandstone', tones: ['#857663'] },
    { to: 106, label: 'iron seam', key: true, tones: ['#a2591f'] },
    { to: 150, label: 'limestone', tones: [LIME] },
    { to: 160, label: 'shale', tones: [SHALE] },
    { to: 172, label: 'sandstone', tones: [SAND] },
    { to: 9999, label: 'granite', tones: [GRANITE] },
  ],
  crack: { src: '#524e46', style: 'star', throat: '#312c29', lip: '#bcb096' },
  piece: { style: 'slab', top: '#a39a88', side: '#7a6e5c', style2: 'block', top2: '#8f8878', side2: '#6b665c' },
  testTones: [LIME, SHALE, GRANITE, TOP, SOIL],
  crater: { radius: 0.95, depth: 1.1, steep: 1.4, cracks: 1, sides: 11, rough: 0.4, ledged: true, ledgesAt: [70, 132], rim: 0.6, shallow: { ledgesAt: [22] } },
  rim: { style: 'slabs', tone: '#948975', gaps: 0.4, width: 1.24, max: 0.7 },
  cutScale: 1.0,
  closeView: { span: 880, deg: 27, at: [70, 30, 170], dist: 1050, cy: 0.55 },
  firstLine: 'The face bites back in steps and the slope lets go: a bedded scar, a tongue of blocks and soil, trees carried down on their turf.',
  cutNote: 'One stack of beds: the face and the slide scar above, the holes below. The rust iron seam is the same in both holes.',
  ground(G, cam, K, { world }) {      // nothing from the blow lies behind the face or under the slide
    world.pieces = world.pieces.filter((q) => q.z < Z - 70 && !(q.x > SL.x0 + 40 && q.z > 120));
    return '';
  },
  back(G, cam, K, { x0, x1, state }) {
    return face(G, cam, state, x0, x1) + slope(G, cam, state) + G.sorted(cam, fallen(G, state, x0, x1)) + tongue(G, cam, state);
  },
  cover(G, K, { x0, x1 }) {
    const r = G.rng(91), list = [];
    for (let i = 0; i < 34; i++) list.push(G.piece({ x: x0 * 0.6 + r() * (x1 - x0) * 0.6, z: -440 + r() * 640, size: i % 8 === 0 ? 44 : 13 + r() * 15, seed: 700 + i, style: 'block', top: '#a39a88', side: '#7a6e5c' }));
    for (let i = 0; i < 60; i++) {
      const x = x0 * 0.6 + r() * (x1 - x0) * 0.6, z = -440 + r() * 640, h = 14 + r() * 14, c = i % 3 ? '#6c4660' : '#645c38';
      list.push(G.cover(x, z, (sx, sy, k) => { const s = k * h; return s < 3 ? '' : `<path d="M ${(sx - s * 0.8).toFixed(1)} ${sy.toFixed(1)} L ${(sx - s * 0.55).toFixed(1)} ${(sy - s * 0.55).toFixed(1)} L ${(sx - s * 0.15).toFixed(1)} ${(sy - s * 0.7).toFixed(1)} L ${(sx + s * 0.35).toFixed(1)} ${(sy - s * 0.6).toFixed(1)} L ${(sx + s * 0.8).toFixed(1)} ${sy.toFixed(1)} Z" fill="${c}"/>`; }));
    }
    return list;
  },
  cut(G, K, { X, Y, w }) {            // the face in section at the right, with a slide from it: scar above, heap below
    let s = '';
    const r = G.rng(63), U1 = w + 10, P = (pts) => G.path(pts.map(([u, h]) => [X(u), Y(-h)]));
    const beds = BEDS.filter(([lo]) => lo < 160).map(([lo, hi, tone]) => [lo, Math.min(hi, 170), tone]);
    // the section's left edge: a stepped scar, set back further with height
    const left = (h) => 868 + h * 0.56;
    const edges = [0, ...beds.map((b) => b[1])].map((h) => { const pts = []; for (let u = left(h) + 34; u < U1; u += 46) pts.push([u, h ? h + (r() - 0.5) * 9 : 0]); return pts; });
    beds.forEach(([lo, hi, tone], k) => {
      s += `<path d="${P([[left(lo), lo], [left(lo) + 3, hi], ...edges[k + 1], [U1, hi], [U1, lo], ...edges[k].slice().reverse()])}" fill="${tone}"/>`;
      s += `<path d="M ${X(left(lo))} ${Y(-lo)} L ${X(left(lo) + 3)} ${Y(-hi)} L ${X(left(hi))} ${Y(-hi)}" fill="none" stroke="${G.INK}" stroke-width="2.4" stroke-linejoin="round"/>`;
    });
    const path = (pts, fill) => `<path d="${P(pts)}" fill="${fill}" stroke="${G.INK}" stroke-width="2" stroke-linejoin="round"/>`;
    // the heap the slide left: soil, then blocks in three sizes, a tree carried down on its turf, one lying flat
    s += path([[764, 0], [790, 17], [826, 25], [858, 44], [884, 46], [868, 0]], SOIL);
    for (const [u, h, len, th] of [[838, 16, 40, 26], [797, 8, 26, 18], [873, 30, 22, 16], [772, 0, 14, 10], [818, 24, 13, 9], [756, 0, 9, 7]]) s += path([[u - len / 2, h], [u - len * 0.34, h + th], [u + len * 0.3, h + th * 0.8], [u + len / 2, h]], LIME);
    s += path([[846, 40], [852, 47], [880, 52], [884, 44]], TURF);
    s += `<g transform="rotate(-34 ${X(864)} ${Y(-48)})">${path([[862, 48], [863, 66], [867, 66], [868, 48]], '#4a382c')}${path([[850, 62], [859, 80], [856, 81], [866, 98], [875, 80], [872, 79], [882, 62]], '#3f5c34')}</g>`;
    s += path([[786, 17], [812, 22], [813, 26], [786, 21]], '#4a382c') + path([[758, 19], [770, 26], [790, 20], [773, 14]], '#3f5c34');
    return s;
  },
  rules: [
    'Beds: level, thick and thin, close in hue; one rust iron seam shows in every hole at one depth.',
    'The face: pale chips, then a notch from the top, then a bite to the foot. No overhang.',
    'The slope: a clean bedded scar above, a low tongue below with blocks in three sizes.',
    'Trees and scrub ride down on their own turf, lean at the scar edge, or lie flat.',
    'Shelf crater: rock class, ledges on hard beds, a rim of tipped slabs (0.6).',
  ],
};
