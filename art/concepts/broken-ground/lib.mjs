// Broken ground sheets (docs/art/broken-ground.md): one renderer and one set of rules for every kind of ground.
// Units are game units; a fighter is BH = 75. x right, y up (ground at 0), z into the picture.
export const BH = 75, INK = '#1a171d';
export const LIGHT = norm([-0.5, 0.8, -0.3]);          // toward the light: left, above, a little on the viewer's side
export const RULES = {
  ledgeLit: 0.17,                                       // a ledge top is its bed this much lighter
  litMix: 0.15, litTo: '#fff4dc', shadeMix: 0.30, shadeTo: '#0d0f18', floorMix: 0.20,
  minDugL: 20,                                          // no dug wall or floor darker than this
  minThroatL: 22,                                       // no crack darker than this: a clear step above a fighter's outline
  crackW: { scuffed: 3, broken: 8, wrecked: 16 },       // real widths, units
  pieceSizes: [1.0, 0.6, 0.35],                         // three sizes, as shares of the largest
  slabMax: { scuffed: 0.2, broken: 0.7, wrecked: 1.2 }, // longest side, in BH
  pieceMin: 0.15,                                       // nothing smaller than this (BH) is drawn
};
// ---------- colour ----------
export const hex = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16));
export const toHex = (v) => '#' + v.map((x) => Math.max(0, Math.min(255, Math.round(x))).toString(16).padStart(2, '0')).join('');
export const mix = (a, b, t) => { const A = hex(a), B = hex(b); return toHex(A.map((x, i) => x + (B[i] - x) * t)); };
const lin = (v) => { v /= 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; };
export function lab(c) {
  const [r, g, b] = hex(c).map(lin);
  const f = (t) => (t > 216 / 24389 ? Math.cbrt(t) : (24389 / 27 * t + 16) / 116);
  const x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047), y = f(0.2126 * r + 0.7152 * g + 0.0722 * b), z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883);
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
}
export const L = (c) => lab(c)[0];
export function dE(c1, c2) { // CIEDE2000
  const [L1, a1, b1] = lab(c1), [L2, a2, b2] = lab(c2), rad = Math.PI / 180;
  const Cb = (Math.hypot(a1, b1) + Math.hypot(a2, b2)) / 2, G = 0.5 * (1 - Math.sqrt(Cb ** 7 / (Cb ** 7 + 25 ** 7)));
  const p1 = (1 + G) * a1, p2 = (1 + G) * a2, C1 = Math.hypot(p1, b1), C2 = Math.hypot(p2, b2);
  const h = (b, a) => ((Math.atan2(b, a) / rad) + 360) % 360, h1 = h(b1, p1), h2 = h(b2, p2);
  let dh = h2 - h1; if (C1 * C2 === 0) dh = 0; else if (dh > 180) dh -= 360; else if (dh < -180) dh += 360;
  const dH = 2 * Math.sqrt(C1 * C2) * Math.sin(dh * rad / 2), Lm = (L1 + L2) / 2, Cm = (C1 + C2) / 2;
  let hm = h1 + h2; if (C1 * C2 !== 0) { if (Math.abs(h1 - h2) > 180) hm += h1 + h2 < 360 ? 360 : -360; hm /= 2; }
  const T = 1 - 0.17 * Math.cos((hm - 30) * rad) + 0.24 * Math.cos(2 * hm * rad) + 0.32 * Math.cos((3 * hm + 6) * rad) - 0.2 * Math.cos((4 * hm - 63) * rad);
  const SL = 1 + 0.015 * (Lm - 50) ** 2 / Math.sqrt(20 + (Lm - 50) ** 2), SC = 1 + 0.045 * Cm, SH = 1 + 0.015 * Cm * T;
  const RT = -Math.sin(60 * Math.exp(-(((hm - 275) / 25) ** 2)) * rad) * 2 * Math.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7));
  return Math.sqrt(((L2 - L1) / SL) ** 2 + ((C2 - C1) / SC) ** 2 + (dH / SH) ** 2 + RT * ((C2 - C1) / SC) * (dH / SH));
}
export function floorL(c, min) { let t = 0, o = c; while (L(o) < min && t < 1) { t += 0.02; o = mix(c, '#b8a898', t); } return o; }
export const throat = (src) => floorL(mix(src, '#0d0f18', 0.55), RULES.minThroatL);
// the tone a surface shows for the way it faces
export function faceTone(base, n) {
  const d = dot(norm(n), LIGHT);
  return d > 0.93 ? mix(base, RULES.litTo, RULES.litMix) : d < 0.68 ? mix(base, RULES.shadeTo, RULES.shadeMix) : base;
}
// ---------- maths ----------
export function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
export const hash = (i, j, k = 0) => rng((i * 73856093) ^ (j * 19349663) ^ (k * 83492791))();
function norm(v) { const l = Math.hypot(...v) || 1; return v.map((x) => x / l); }
export const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const f1 = (v) => (Math.round(v * 10) / 10);
let uid = 0;
export const newId = () => `g${uid++}`;
// ---------- camera: looks at `at`, from `dist` back along a pitch of `deg`; `span` = units across the panel at `at` ----------
export function camera({ w, h, span, deg = 24, at = [0, 0, 0], dist = 900, cy = 0.55 }) {
  const th = deg * Math.PI / 180, C = [at[0], at[1] + dist * Math.sin(th), at[2] - dist * Math.cos(th)], f = w / span * dist;
  const cam = (p) => { const q = sub(p, C); return [q[0], q[1] * Math.cos(th) + q[2] * Math.sin(th), -q[1] * Math.sin(th) + q[2] * Math.cos(th)]; };
  const proj = (p) => { const [x, y, z] = cam(p); const zz = Math.max(z, dist * 0.06); return [w / 2 + f * x / zz, h * cy - f * y / zz]; };
  return { w, h, C, f, proj, depth: (p) => cam(p)[2], scale: (p) => f / Math.max(cam(p)[2], 1), span, dist };
}
export const path = (pts) => 'M ' + pts.map((p) => `${f1(p[0])} ${f1(p[1])}`).join(' L ') + ' Z';
// anything wholly off the panel is left out, which keeps the files small
export const offPanel = (cam, p) => p.every((q) => q[0] < -4) || p.every((q) => q[0] > cam.w + 4) || p.every((q) => q[1] < -4) || p.every((q) => q[1] > cam.h + 4);
export const poly = (cam, pts3, fill, extra = '') => { const p = pts3.map(cam.proj); return offPanel(cam, p) ? '' : `<path d="${path(p)}" fill="${fill}"${extra || ` stroke="${fill}" stroke-width="0.6"`}/>`; };
export const line = (w, c) => ` stroke="${c}" stroke-width="${f1(w)}" stroke-linejoin="round" stroke-linecap="round"`;
// ---------- healthy surface: jittered cells in level rows, flat tones by share ----------
export function surface(cam, K, { x0, x1, z0, z1, cell }) {
  const S = K.surface, cw = cell || S.cellW || 60, cd = (S.cellD || S.cellW || 60) * (cw / (S.cellW || 60));
  let out = poly(cam, [[x0, 0, z0], [x1, 0, z0], [x1, 0, z1], [x0, 0, z1]], S.base);
  const j = S.jitter ?? 0.34;
  for (let r = Math.floor(z0 / cd); r * cd < z1; r++) {
    const shift = hash(r, 7) * cw;
    const corner = (i, rr) => [i * cw + shift + (hash(i, rr, 1) - 0.5) * 2 * j * cw, 0, Math.min(z1, Math.max(z0, rr * cd))];
    for (let i = Math.floor((x0 - shift) / cw); i * cw + shift < x1; i++) {
      let p = hash(i, r, 3), tone = null;
      for (const [c, share] of S.patches) { if (p < share) { tone = c; break; } p -= share; }
      if (tone) out += poly(cam, [corner(i, r), corner(i + 1, r), corner(i + 1, r + 1), corner(i, r + 1)], tone);
    }
  }
  return out;
}
// a flat shape lying on the ground (scuff, soot, puddle): irregular, hard edged
export function blotch(x, z, rx, rz, seed, n = 9, rough = 0.35) {
  const r = rng(seed);
  return Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2, k = 1 - rough / 2 + r() * rough; return [x + Math.cos(a) * rx * k, 0, z + Math.sin(a) * rz * k]; });
}
export const patch = (cam, pts, fill) => poly(cam, pts, fill);
// ---------- cracks: tapered wedges at their real width, throat plus a lit lip; under 2 px the seam tone ----------
function strip(cam, pts, w0, w1, tones) {
  const L2 = [], R2 = [], lipL = [];
  let px = 0;
  pts.forEach((p, i) => {
    const a = pts[Math.max(i - 1, 0)], b = pts[Math.min(i + 1, pts.length - 1)], dx = b[0] - a[0], dz = b[2] - a[2], l = Math.hypot(dx, dz) || 1;
    const w = (w0 + (w1 - w0) * i / (pts.length - 1)) / 2, nx = -dz / l * w, nz = dx / l * w;
    L2.push([p[0] + nx, 0, p[2] + nz]); R2.push([p[0] - nx, 0, p[2] - nz]);
    lipL.push([p[0] + (nz > 0 ? nx : -nx) * 1.9, 0, p[2] + Math.abs(nz) * 1.9]);
    px = Math.max(px, w * 2 * cam.scale(p));
  });
  if (px < 0.8) return '';
  if (px < 2) return `<path d="M ${pts.map((p) => cam.proj(p).map(f1).join(' ')).join(' L ')}" fill="none" stroke="${tones.seam}" stroke-width="1"/>`;
  const far = L2[0][2] + L2[L2.length - 1][2] >= R2[0][2] + R2[R2.length - 1][2] ? L2 : R2;
  return poly(cam, [...pts, ...far.slice().reverse().map((p) => [p[0], 0, p[2] + (w0 + w1) * 0.22])], tones.lip) + poly(cam, [...L2, ...R2.slice().reverse()], tones.throat);
}
function wander(x, z, ang, len, steps, r, bend = 0.55) {
  const pts = [[x, 0, z]];
  let a = ang;
  for (let i = 0; i < steps; i++) { a = ang + (r() - 0.5) * bend * 2; x += Math.cos(a) * len / steps; z += Math.sin(a) * len / steps; pts.push([x, 0, z]); }
  return pts;
}
export function crackTones(K) { const c = K.crack; return { throat: floorL(c.throat || throat(c.src), RULES.minThroatL), lip: c.lip || mix(c.src, RULES.litTo, 0.45), seam: c.seam || mix(K.surface.base, c.throat || throat(c.src), 0.5) }; }
// style: star (rock, soil), polygon (plates and slabs), rings (ice), none
export function cracks(cam, K, { x, z, r: R, width, seed, style }) {
  style = style || K.crack.style;
  if (style === 'none') return '';
  const r = rng(seed), t = crackTones(K);
  let out = '';
  const n = style === 'rings' ? 11 : style === 'polygon' ? 8 : 7;
  const angs = Array.from({ length: n }, (_, i) => (i + r() * 0.6) / n * Math.PI * 2);
  const arms = angs.map((a) => wander(x + Math.cos(a) * R * 0.12, z + Math.sin(a) * R * 0.12, a, R * (0.75 + r() * 0.5), 5, r, style === 'rings' ? 0.15 : 0.6));
  arms.forEach((p, i) => {
    out += strip(cam, p, width, width * 0.15, t);
    if (style !== 'rings' && i % 2 === 0) out += strip(cam, wander(p[2][0], p[2][2], angs[i] + (r() < 0.5 ? 0.9 : -0.9), R * 0.3, 3, r), width * 0.55, width * 0.1, t);
  });
  if (style !== 'star') for (const k of style === 'rings' ? [2, 4] : [3]) arms.forEach((p, i) => { const q = arms[(i + 1) % n]; if (style === 'rings' || r() < 0.8) out += strip(cam, [p[k], [(p[k][0] + q[k][0]) / 2 + (r() - 0.5) * R * 0.06, 0, (p[k][2] + q[k][2]) / 2 + (r() - 0.5) * R * 0.06], q[k]], width * 0.5, width * 0.5, t); });
  return out;
}
export const shortCrack = (cam, K, x, z, len, ang, width, seed) => strip(cam, wander(x, z, ang, len, 4, rng(seed)), width, width * 0.15, crackTones(K));
// ---------- loose pieces: prisms lying ON the ground (never raised ground) ----------
// style: slab, block, clod, plate, flap, column. top and side are base tones; facing picks lit or shade.
export function piece({ x, z, size, seed, style = 'block', top, side, y = 0, rot }) {
  const r = rng(seed), P = { slab: [5, 0.62, 0.2], block: [6, 0.8, 0.55], clod: [8, 0.85, 0.45], plate: [5, 0.75, 0.1], flap: [7, 0.7, 0.14], column: [6, 0.4, 0.4] }[style];
  const [n, squash, hr] = P, a0 = rot ?? r() * Math.PI * 2, h = size * hr * (0.8 + r() * 0.4);
  const tiltX = (r() - 0.5) * h * 0.9, tiltZ = (r() - 0.5) * h * 0.9, round = style === 'clod';
  const base = Array.from({ length: n }, (_, i) => {
    const a = i / n * Math.PI * 2 + (r() - 0.5) * (round ? 0.2 : 0.7), k = (round ? 0.85 + r() * 0.3 : 0.7 + r() * 0.5) * size / 2;
    const px = style === 'column' ? Math.sign(Math.cos(a)) * Math.abs(Math.cos(a)) ** 0.3 * size / 2 : Math.cos(a) * k, pz = Math.sin(a) * k * squash;
    return [x + px * Math.cos(a0) - pz * Math.sin(a0), y, z + px * Math.sin(a0) + pz * Math.cos(a0)];
  });
  const topR = base.map((p) => [x + (p[0] - x) * (round ? 0.6 : 0.86), Math.max(y + 1, y + h + (p[0] - x) / size * tiltX * 2 + (p[2] - z) / size * tiltZ * 2), z + (p[2] - z) * (round ? 0.6 : 0.86)]);
  return { x, z, y, base, top: topR, topTone: top, sideTone: side, size };
}
export function drawPiece(cam, q, edge) {
  if (offPanel(cam, [...q.base, ...q.top].map(cam.proj))) return '';
  const n = q.base.length, c = [q.x, q.y + 1, q.z], faces = [];
  for (let i = 0; i < n; i++) {
    const j = (i + 1) % n, f = [q.base[i], q.base[j], q.top[j], q.top[i]];
    let nm = cross(sub(f[1], f[0]), sub(f[3], f[0]));
    if (dot(nm, sub(f[0], c)) < 0) nm = nm.map((v) => -v);
    if (dot(nm, sub(cam.C, f[0])) > 0) faces.push({ f, tone: faceTone(q.sideTone, nm), d: f.reduce((s, p) => s + cam.depth(p), 0) });
  }
  faces.sort((a, b) => b.d - a.d);
  const px = q.size * cam.scale([q.x, q.y, q.z]);
  const w = px > 60 ? 2 : px > 22 ? 1.4 : px > 9 ? 0.8 : 0, ed = edge || throat(q.sideTone);
  let tn = cross(sub(q.top[2], q.top[0]), sub(q.top[Math.floor(n / 2) + 1] || q.top[n - 1], q.top[0]));
  if (tn[1] < 0) tn = tn.map((v) => -v);
  const shadow = q.noShadow ? '' : poly(cam, q.base.map((p) => [p[0] + q.size * 0.16, q.y, p[2] + q.size * 0.04]), mix(q.sideTone, RULES.shadeTo, 0.45));
  return shadow + faces.map((F) => `<path d="${path(F.f.map(cam.proj))}" fill="${F.tone}"${w ? line(w, ed) : ''}/>`).join('') + `<path d="${path(q.top.map(cam.proj))}" fill="${faceTone(q.topTone, tn)}"${w ? line(w, ed) : ''}/>`;
}
// draw a mixed list of pieces and billboards far to near
export function sorted(cam, list) {
  // pieces lying on a heap (y above 0) are drawn after the ground-level ones they rest on
  return list.filter((q) => { const [sx] = cam.proj([q.x, q.y || 0, q.z]); return sx > -cam.w * 0.3 && sx < cam.w * 1.3; }).sort((a, b) => cam.depth([b.x, b.y || 0, b.z]) - cam.depth([a.x, a.y || 0, a.z])).map((q) => (q.draw ? q.draw(cam) : drawPiece(cam, q))).join('');
}
// scatter pieces in a ring round a point, three sizes, largest few
export function scatter({ x, z, r0, r1, n, max, seed, style, top, side }) {
  const r = rng(seed);
  return Array.from({ length: n }, (_, i) => {
    const a = r() * Math.PI * 2, d = r0 + (r1 - r0) * r(), k = RULES.pieceSizes[i < n * 0.15 ? 0 : i < n * 0.5 ? 1 : 2];
    return piece({ x: x + Math.cos(a) * d, z: z + Math.sin(a) * d * 0.8, size: Math.max(RULES.pieceMin * BH, max * BH * k * (0.8 + r() * 0.3)), seed: seed * 31 + i, style, top, side });
  });
}
// ---------- a crater: walls in the ground's layers (rock level by height), and a raised rim of thrown-up ground ----------
// C: x, z, r, depth, seed; steep; sides and rough (the outline); profile [[radius share, depth share], ...] from lip to
// floor centre (flat steps are ledges); ledged (lit ledge tops, darker faces); rim (craters.json class value);
// noRimIn: older craters inside whose bowl this one raises nothing.
export function rimRadius(C, i) { const N = C.sides || 28, k = ((i % N) + N) % N; return C.r * (1 + (hash(k, C.seed || 1, 9) - 0.5) * (C.rough ?? 0.18)); }
export function profileOf(C) {
  if (C.profile) return C.profile.map(([u, f]) => [u, f * C.depth]);
  if (C.ledgesAt) {   // ledges sit on the hard beds, at the same depth in every crater
    const pts = [[1, 0]];
    let u = 1;
    for (const d of C.ledgesAt.filter((q) => q < C.depth - 24)) { u -= 0.05; pts.push([u, d]); u -= 0.2; pts.push([u, d]); }
    u -= 0.07;
    return [...pts, [u, C.depth], [0, C.depth]];
  }
  const n = 7, fl = 0.9;
  return [...Array.from({ length: n + 1 }, (_, i) => { const t = fl * i / n; return [Math.max(0.05, 1 - t) ** (1 / (2 * (C.steep || 1))), C.depth * t]; }), [0, C.depth * fl]];
}
export const floorDepth = (C) => Math.max(...profileOf(C).map((p) => p[1]));
export const rimHeight = (C) => (C.rim ?? 1) * Math.max(0.13 * C.depth, C.rim === 0 ? 0 : 7);
export function layerTone(K, d) {
  let top = 0;
  for (const ly of K.layers) { if (d < ly.to) return ly.tones[ly.every ? Math.floor(Math.max(0, d - top) / ly.every) % ly.tones.length : 0]; top = ly.to; }
  return K.layers[K.layers.length - 1].tones[0];
}
export function boundaries(K, D) {
  const out = [];
  let top = 0;
  for (const ly of K.layers) {
    if (ly.every) for (let d = top + ly.every; d < Math.min(ly.to, D); d += ly.every) out.push(d);
    if (ly.to < D) out.push(ly.to);
    top = ly.to;
  }
  return out;
}
// split the profile's faces wherever a layer changes
export function cutProfile(K, pro) {
  const out = [pro[0]], cuts = boundaries(K, 1e4);
  for (let i = 1; i < pro.length; i++) {
    const [u0, d0] = pro[i - 1], [u1, d1] = pro[i];
    if (Math.abs(d1 - d0) > 1) for (const d of cuts.filter((c) => c > Math.min(d0, d1) + 1 && c < Math.max(d0, d1) - 1)) out.push([u0 + (u1 - u0) * (d - d0) / (d1 - d0), d]);
    out.push(pro[i]);
  }
  return out;
}
export const floorToneOf = (K, C) => floorL(mix(layerTone(K, floorDepth(C) - 1), RULES.shadeTo, RULES.floorMix), RULES.minDugL);
export const insideBowl = (c, x, z) => Math.hypot(x - c.x, (z - c.z) / (c.oval || 0.92)) < c.r;
export function crest(C, i) { // the rim's top at corner i: radius, angle and height; 0 inside an older bowl
  const N = C.sides || 28, a = i / N * Math.PI * 2, rr = rimRadius(C, i), k = ((i % N) + N) % N;
  const x = C.x + Math.cos(a) * rr, z = C.z + Math.sin(a) * rr * (C.oval || 0.92);
  const gone = (C.noRimIn || []).some((o) => insideBowl({ ...o, r: o.r * 1.18 }, x, z));
  return { a, rr, x, z, h: gone ? 0 : rimHeight(C) * (0.6 + 0.8 * hash(k, C.seed || 1, 12)) };
}
export function crater(cam, K, C, { water } = {}) {
  const N = C.sides || 28, pro = cutProfile(K, profileOf(C)), R = K.rim || {};
  const at = (i, [u, d]) => {
    const c = crest(C, i), k = ((i % N) + N) % N;
    if (u >= 0.999 && d === 0) return [c.x, c.h, c.z];
    const jit = d > 0 && d < floorDepth(C) - 1 ? (hash(k, Math.round(d), 5) - 0.5) * (C.ledged ? 4 : 9) : 0;
    return [C.x + Math.cos(c.a) * c.rr * u, -(d + jit), C.z + Math.sin(c.a) * c.rr * u * (C.oval || 0.92)];
  };
  // the outer slope of the rim, far half behind the hole and near half in front of it
  const wide = R.width ?? 1.28, tone = R.tone || K.layers[0].tones[0];
  const outer = [];
  for (let i = 0; i < N; i++) {
    const c0 = crest(C, i), c1 = crest(C, i + 1);
    if (Math.min(c0.h, c1.h) < 1) continue;
    const toe = (c, k) => [C.x + Math.cos(c.a) * c.rr * (wide + (hash(k % N, C.seed || 1, 14) - 0.5) * 0.14), 0, C.z + Math.sin(c.a) * c.rr * (wide + (hash(k % N, C.seed || 1, 14) - 0.5) * 0.14) * (C.oval || 0.92)];
    const f = [[c0.x, c0.h, c0.z], [c1.x, c1.h, c1.z], toe(c1, i + 1), toe(c0, i)];
    let nm = cross(sub(f[1], f[0]), sub(f[3], f[0]));
    if (nm[1] < 0) nm = nm.map((v) => -v);
    if (dot(nm, sub(cam.C, f[0])) <= 0) continue;
    const t = R.tones ? R.tones[Math.floor(hash(i, C.seed || 1, 15) * R.tones.length)] : tone;
    outer.push({ f, tone: faceTone(t, nm), z: (f[0][2] + f[1][2]) / 2, d: f.reduce((s, p) => s + cam.depth(p), 0) });
  }
  outer.sort((a, b) => b.d - a.d);
  const slope = (list) => list.map((q) => poly(cam, q.f, q.tone)).join('');
  let s = slope(outer.filter((q) => q.z > C.z));
  const rim = Array.from({ length: N }, (_, i) => at(i, pro[0])), id = newId(), D = floorDepth(C);
  s += `<clipPath id="${id}"><path d="${path(rim.map(cam.proj))}"/></clipPath><g clip-path="url(#${id})">`;
  const floorTone = floorToneOf(K, C);
  s += `<path d="${path(rim.map(cam.proj))}" fill="${floorTone}"/>`;
  const quads = [];
  for (let k = 0; k < pro.length - 1; k++) for (let i = 0; i < N; i++) {
    const [u0, d0] = pro[k], [u1, d1] = pro[k + 1];
    if (u1 === 0 && Math.abs(d1 - d0) < 1) continue;   // the floor itself
    const f = [at(i, pro[k]), at(i + 1, pro[k]), at(i + 1, pro[k + 1]), at(i, pro[k + 1])];
    let nm = cross(sub(f[1], f[0]), sub(f[3], f[0]));
    if (Math.hypot(...nm) < 1) nm = cross(sub(f[2], f[0]), sub(f[3], f[0]));
    const inward = [C.x - f[0][0], C.depth * 0.5, C.z - f[0][2]];
    if (dot(nm, inward) < 0) nm = nm.map((v) => -v);
    if (dot(nm, sub(cam.C, f[0])) <= 0) continue;
    const ledge = Math.abs(d1 - d0) < 1;
    let t = layerTone(K, ledge ? d0 + 1 : (d0 + d1) / 2);
    t = ledge ? mix(t, RULES.litTo, C.ledged ? RULES.ledgeLit : 0.1) : faceTone(C.ledged ? mix(t, RULES.shadeTo, 0.12) : t, nm);
    quads.push({ f, tone: floorL(t, RULES.minDugL), edge: ledge && C.ledged ? mix(t, RULES.litTo, 0.18) : null, d: f.reduce((v, p) => v + cam.depth(p), 0) / 4 });
  }
  quads.sort((a, b) => b.d - a.d);
  s += quads.map((q) => poly(cam, q.f, q.tone) + (q.edge ? `<path d="M ${cam.proj(q.f[2]).map(f1).join(' ')} L ${cam.proj(q.f[3]).map(f1).join(' ')}" fill="none"${line(Math.max(0.8, Math.min(3, 4 * cam.scale(q.f[2]))), q.edge)}/>` : '')).join('');
  const bottom = pro[pro.length - 2], floor = Array.from({ length: N }, (_, i) => at(i, bottom));
  if (pro[pro.length - 1][0] === 0 && Math.abs(bottom[1] - pro[pro.length - 1][1]) < 1) s += poly(cam, floor, floorTone);
  const r = rng((C.seed || 1) * 77), fr = C.r * bottom[0];
  for (let i = 0; i < 5; i++) { const zz = C.z + (i - 2) * fr * 0.32, half = fr * (0.75 - Math.abs(i - 2) * 0.18); s += poly(cam, [[C.x - half + r() * 20, -D, zz], [C.x + half - r() * 20, -D, zz + (r() - 0.5) * 30], [C.x + half * 0.7, -D, zz + fr * 0.14], [C.x - half * 0.8, -D, zz + fr * 0.12]], floorL(mix(floorTone, i % 2 ? RULES.litTo : RULES.shadeTo, 0.07), RULES.minDugL)); }
  if (C.pieces) s += sorted(cam, C.pieces);
  if (water) {
    const u = Math.max(0.2, ...pro.filter((p) => p[1] >= water.depth).map((p) => p[0]));
    const w = Array.from({ length: N }, (_, i) => at(i, [u, water.depth])).map((p) => [p[0], -water.depth, p[2]]);
    s += poly(cam, w, water.deep) + poly(cam, w.map((p) => [C.x + (p[0] - C.x) * 0.62 - 12, p[1], C.z + (p[2] - C.z) * 0.6 + 8]), water.shallow);
  }
  s += '</g>';
  s += slope(outer.filter((q) => q.z <= C.z));
  // a thin lit edge only where the lip turns up or left toward the light; never a ring all round
  const lipTone = mix(tone, RULES.litTo, 0.35);
  for (let i = 0; i < N; i++) { const a = at(i, pro[0]), b = at(i + 1, pro[0]), m = (i + 0.5) / N * Math.PI * 2; const far = Math.sin(m) > 0.25 || Math.cos(m) < -0.7, raised = crest(C, i).h > 1 && crest(C, i + 1).h > 1;
    if (far || raised) s += `<path d="M ${cam.proj(a).map(f1)} L ${cam.proj(b).map(f1)}" fill="none"${line(Math.max(1, Math.min(3, 5 * cam.scale(a))), lipTone)}/>`;
    // the near side of a raised rim: a shadow line at its foot, so it stands up as much as the back does
    if (raised && Math.sin(m) < -0.1) { const toe = (k) => { const c = crest(C, k), w2 = wide + (hash(((k % N) + N) % N, C.seed || 1, 14) - 0.5) * 0.14; return [C.x + Math.cos(c.a) * c.rr * w2, 0, C.z + Math.sin(c.a) * c.rr * w2 * (C.oval || 0.92)]; }; s += `<path d="M ${cam.proj(toe(i)).map(f1)} L ${cam.proj(toe(i + 1)).map(f1)}" fill="none"${line(Math.max(1, Math.min(4, 7 * cam.scale(a))), mix(tone, RULES.shadeTo, 0.45))}/>`; }
  }
  return s;
}
// what stands on a rim: broken slabs tilted outward ('slabs'), or turf and soil folded back ('collar'); 'soft' has none
export function rimPieces(K, C) {
  const R = K.rim || {}, style = R.style || 'collar';
  if (style === 'soft' || style === 'none' || rimHeight(C) <= 0) return [];
  const N = C.sides || 28, r = rng((C.seed || 1) * 501), out = [], P = K.piece;
  for (let i = 0; i < N; i++) {
    const c0 = crest(C, i), c1 = crest(C, i + 1);
    if (c0.h < 1 || c1.h < 1 || r() < (R.gaps ?? 0.25)) continue;
    const a = (c0.a + c1.a) / 2, rr = (c0.rr + c1.rr) / 2, out1 = rr * (1.05 + r() * 0.08), len = Math.hypot(c1.x - c0.x, c1.z - c0.z);
    const q = piece({ x: C.x + Math.cos(a) * out1, z: C.z + Math.sin(a) * out1 * (C.oval || 0.92), size: Math.max(RULES.pieceMin * BH, Math.min((R.max ?? RULES.slabMax.wrecked) * BH, len * (style === 'slabs' ? 0.85 : 0.9))), seed: (C.seed || 1) * 997 + i, style: style === 'slabs' ? 'slab' : 'flap', top: R.top || P.top, side: R.side || P.side, rot: a + Math.PI / 2 });
    const h = (c0.h + c1.h) / 2, tilt = R.tilt ?? (style === 'slabs' ? 0.95 : 0.45), thick = q.size * (style === 'slabs' ? 0.16 : 0.07);
    // the edge nearer the hole stands higher: the slab lies on the rim and dips outward
    const lift = (p) => { const u = (p[0] - q.x) * Math.cos(a) + (p[2] - q.z) * Math.sin(a); return Math.max(0, h * 0.75 - u * tilt); };
    q.base = q.base.map((p) => [p[0], lift(p), p[2]]);
    q.top = q.top.map((p) => [p[0], lift(p) + thick, p[2]]);
    q.y = h * 0.5; q.noShadow = true;
    out.push(q);
  }
  return out;
}
// ---------- a skid trench: a body came in low (from -x) and stopped (at +x) ----------
// It starts as a scrape, deepens and widens, and ends blunt, with a heap and a fan thrown on ahead of it.
// T: x0, x1, z (path), skew (z drift over the length), half (half width), depth, profile [[half-width share, depth share]], rim
export function trenchAt(T, t) { // the cross-section's centre, half width, depth and rim height at share t of the length
  const ease = (u) => Math.max(0, Math.min(1, u)), x = T.x0 + (T.x1 - T.x0) * t, z = T.z + (T.skew || 0) * t;
  if (T.even) return { x, z, half: T.half * 0.8, depth: T.depth, h: (T.rim ?? 1) * 0.2 * T.depth };   // a beam's cut: one width, one depth
  const end = t > 0.93 ? Math.sqrt(Math.max(0, 1 - ((t - 0.93) / 0.07) ** 2)) : 1;
  const half = T.half * (0.22 + 0.78 * ease(t / 0.55)) * (0.55 + 0.45 * end), depth = T.depth * Math.max(0.04, ease((t - 0.08) / 0.7)) * (0.7 + 0.3 * end);
  return { x, z, half, depth, h: (T.rim ?? 1) * 0.2 * depth * (t > 0.14 ? 1 : 0) };
}
export function trench(cam, K, T) {
  const N = T.segs || 22, R = K.rim || {}, tone = R.tone || K.layers[0].tones[0];
  const pro = T.profile || [[1, 0], [0.82, 0.55], [0.55, 0.95], [0, 1]];
  const cuts = boundaries(K, 1e4);
  const sec = Array.from({ length: N + 1 }, (_, i) => trenchAt(T, i / N));
  const wob = (i, side) => (hash(i, side + 3, 21) - 0.5) * (T.rough ?? 0.3);
  const P = (i, side, v, f) => { const q = sec[i], w = q.half * (1 + wob(i, side)) * v; return [q.x + (f > 0 ? (hash(i, side, 23) - 0.5) * 8 : 0), f === 0 ? q.h : -q.depth * f, q.z + side * w]; };
  const rimLine = (side) => sec.map((_, i) => P(i, side, 1, 0));
  const outer = (side) => {
    const out = [];
    for (let i = 0; i < N; i++) {
      if (sec[i + 1].h < 1) continue;
      const a = P(i, side, 1, 0), b = P(i + 1, side, 1, 0), toe = (k) => [sec[k].x, 0, sec[k].z + side * (sec[k].half * (1.5 + wob(k, side * 5)))];
      let nm = cross(sub(b, a), sub(toe(i), a)); if (nm[1] < 0) nm = nm.map((v) => -v);
      const t = R.tones ? R.tones[Math.floor(hash(i, side + 5, 25) * R.tones.length)] : tone;
      out.push(poly(cam, [a, b, toe(i + 1), toe(i)], faceTone(t, nm)));
    }
    return out.join('');
  };
  let s = outer(1);
  const open = [...rimLine(-1), ...rimLine(1).reverse()], id = newId();
  s += `<clipPath id="${id}"><path d="${path(open.map(cam.proj))}"/></clipPath><g clip-path="url(#${id})">`;
  const floorT = T.floor || floorL(mix(layerTone(K, T.depth - 1), RULES.shadeTo, RULES.floorMix), RULES.minDugL);
  s += `<path d="${path(open.map(cam.proj))}" fill="${floorT}"/>`;
  const quads = [];
  for (let i = 0; i < N; i++) for (const side of [-1, 1]) {
    // the section's steps, split wherever a bed changes: each end is cut at its own height, so beds lie level
    const pts = (k) => pro.map(([v, f], j) => ({ v, d: j ? f * sec[k].depth : -sec[k].h }));   // d < 0 is the raised edge
    const A = pts(i), B = pts(i + 1);
    for (let j = 1; j < A.length; j++) {
      const flat = Math.abs(A[j].d - A[j - 1].d) < 0.5 && Math.abs(B[j].d - B[j - 1].d) < 0.5;
      const bands = flat ? [[-1e4, 1e4]] : [-1e4, 0, ...cuts, 1e4].slice(0, -1).map((c, n, all) => [c, all[n + 1] ?? 1e4]);
      for (const [c0, c1] of bands) {
        const u = (S, c) => flat ? (c < 0 ? 0 : 1) : Math.max(0, Math.min(1, (c - S[j - 1].d) / ((S[j].d - S[j - 1].d) || 1)));
        const at = (k, S, t) => { const v = S[j - 1].v + (S[j].v - S[j - 1].v) * t, d = S[j - 1].d + (S[j].d - S[j - 1].d) * t; const q = sec[k]; return [q.x, -d, q.z + side * q.half * (1 + wob(k, side)) * v]; };
        const a0 = u(A, c0), a1 = u(A, c1), b0 = u(B, c0), b1 = u(B, c1);
        if (!flat && a1 - a0 < 0.001 && b1 - b0 < 0.001) continue;
        const f = [at(i, A, a0), at(i + 1, B, b0), at(i + 1, B, b1), at(i, A, a1)];
        let nm = cross(sub(f[2], f[0]), sub(f[3], f[1]));
        if (Math.hypot(...nm) < 1) continue;
        const inward = [0, Math.max(30, sec[i].depth * 0.6), sec[i].z - f[0][2]];
        if (dot(nm, inward) < 0) nm = nm.map((v) => -v);
        if (dot(nm, sub(cam.C, f[0])) <= 0) continue;
        const mid = -(f[0][1] + f[1][1] + f[2][1] + f[3][1]) / 4;
        let t = mid < 0 && !flat ? tone : layerTone(K, Math.max(0, flat ? -f[0][1] + 1 : mid));
        t = flat ? mix(t, RULES.litTo, RULES.ledgeLit) : faceTone(mix(t, RULES.shadeTo, 0.08), nm);
        quads.push({ f, tone: floorL(t, RULES.minDugL), d: f.reduce((v, p) => v + cam.depth(p), 0) / 4 });
      }
    }
  }
  quads.sort((a, b) => b.d - a.d);
  s += quads.map((q) => poly(cam, q.f, q.tone)).join('');
  // the floor, ploughed: long streaks along the way he went
  const fv = pro[pro.length - 2][0];
  s += poly(cam, [...sec.map((q, i) => [q.x, -q.depth, q.z - q.half * (1 + wob(i, -1)) * fv]), ...sec.map((q, i) => [q.x, -q.depth, q.z + q.half * (1 + wob(i, 1)) * fv]).reverse()], floorT);
  for (const [off, from, k] of [[-0.45, 0.3, 0], [0.05, 0.12, 1], [0.5, 0.45, 0]]) {
    const line_ = sec.map((q) => [q.x, -q.depth, q.z + off * q.half * fv]).filter((_, i) => i / N >= from && i / N <= 0.92);
    s += poly(cam, [...line_, ...line_.slice().reverse().map((p, i) => [p[0], p[1], p[2] + T.half * 0.09 * (1 - i / line_.length * 0.8)])], floorL(mix(floorT, k ? RULES.litTo : RULES.shadeTo, 0.1), RULES.minDugL));
  }
  s += '</g>';
  s += outer(-1);
  const lip = mix(tone, RULES.litTo, 0.35);
  for (const side of [-1, 1]) s += `<path d="M ${rimLine(side).filter((_, i) => i / N > 0.04).map((p) => cam.proj(p).map(f1).join(' ')).join(' L ')}" fill="none"${line(Math.max(1, Math.min(3, 5 * cam.scale([T.x0, 0, T.z]))), lip)}/>`;
  return s;
}
// what lies along a trench: the edges' pieces swept the way he went, then the heap and the fan ahead of the stop
export function trenchPieces(K, T, seed = 5) {
  const R = K.rim || {}, P = K.piece, r = rng(seed), out = [], style = R.style || 'collar';
  for (let i = 0; i < 26; i++) for (const side of [-1, 1]) {
    const t = 0.16 + 0.78 * (i + r() * 0.6) / 26, q = trenchAt(T, t);
    if (style === 'soft' || r() < (R.gaps ?? 0.25) + 0.1) continue;
    const size = Math.max(RULES.pieceMin * BH, Math.min((style === 'slabs' ? 1.0 : 0.75) * BH, q.half * (style === 'slabs' ? 0.3 + r() * 0.65 : 0.2 + r() * r() * 0.75)));
    const p = piece({ x: q.x, z: q.z + side * q.half * (1.12 + r() * 0.3), size, seed: seed * 911 + i * 3 + side, style: style === 'slabs' ? 'slab' : 'flap', top: R.top || P.top, side: R.side || P.side, rot: side * -0.5 });
    // the edge over the trench stands high and the far edge trails back: swept the way he went
    const lift = (v) => Math.max(0, q.h * 0.8 - (v[2] - p.z) * side * 0.8 + (v[0] - p.x) * 0.22);
    p.base = p.base.map((v) => [v[0], lift(v), v[2]]); p.top = p.top.map((v) => [v[0], lift(v) + size * 0.12, v[2]]); p.noShadow = true;
    out.push(p);
  }
  // the heap: low uneven mounds of what he pushed, the pieces piled on and round them, drawn back to front
  const e = trenchAt(T, 0.98), tone = R.tone || K.layers[0].tones[0];
  const block = (dx, dz, size, y, i) => { const p = piece({ x: e.x + T.half * dx, z: e.z + T.half * dz, size: size * (0.7 + r() * 0.5), seed: seed * 37 + i, style: P.style2 || P.style, top: P.top, side: P.side }); p.y = y; p.base = p.base.map((v) => [v[0], v[1] + y, v[2]]); p.top = p.top.map((v) => [v[0], v[1] + y, v[2]]); if (y) p.noShadow = true; return p; };
  const mound = (dx, dz, rx, h, k) => { const n = 7, cx = e.x + T.half * dx, cz = e.z + T.half * dz; const base = Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2 + k, w = 0.6 + hash(i, k, 41) * 0.8; return [cx + Math.cos(a) * rx * w, 0, cz + Math.sin(a) * rx * w]; }); return { x: cx, z: cz, y: 0, size: rx * 2, base, top: base.map((v, i) => [cx + (v[0] - cx) * 0.3 + rx * 0.15, h * (0.6 + hash(i, k, 43) * 0.7), cz + (v[2] - cz) * 0.3]), topTone: mix(tone, RULES.litTo, 0.08), sideTone: tone, noShadow: true }; };
  const mh = T.depth * 0.28;
  const heapParts = [mound(1.0, 0.15, T.half * 0.85, mh * 1.3, 1), mound(0.6, -0.55, T.half * 0.6, mh, 2), mound(0.65, 0.65, T.half * 0.55, mh * 0.8, 3)];
  const back = [[1.2, -0.95], [0.5, -0.9], [1.8, -0.3]].map(([dx, dz], i) => block(dx, dz, 0.6 * BH, 0, i + 50));
  const onTop = [[1.1, 0.0, 1.2], [0.75, -0.45, 0.8], [0.8, 0.55, 0.7], [1.45, 0.35, 0.55], [0.5, 0.05, 0.6], [1.05, -0.55, 0.45]].map(([dx, dz, k], i) => block(dx, dz, 0.55 * BH, mh * k, i + 60));
  const front = [[0.35, 0.95], [1.0, 1.0], [1.65, 0.8], [1.9, 0.2], [0.2, -0.1], [0.3, 0.45]].map(([dx, dz], i) => block(dx, dz, 0.62 * BH, 0, i + 70));
  if (style === 'soft') { onTop.length = 1; back.length = 1; front.length = 2; }   // loose ground heaps smooth
  out.push({ x: e.x + T.half, z: e.z, y: 0, draw: (cam) => [...back, ...heapParts.slice(1), heapParts[0], ...onTop.sort((a, b) => cam.depth([b.x, b.y, b.z]) - cam.depth([a.x, a.y, a.z])), ...front.sort((a, b) => b.z - a.z)].map((q) => drawPiece(cam, q, q.sideTone === tone ? mix(tone, RULES.shadeTo, 0.22) : undefined)).join('') });   // the mounds are loose ground: a soft edge, not an ink one
  for (let i = 0; i < 46; i++) { // the fan: smaller the farther it flew, spread forward
    const d = T.half * (1.4 + r() * r() * 4.2), a = (r() - 0.5) * 1.15, k = 1 - (d / T.half - 1.4) / 5.5;
    out.push(piece({ x: e.x + Math.cos(a) * d, z: e.z + Math.sin(a) * d, size: Math.max(RULES.pieceMin * BH, 0.6 * BH * k * k), seed: seed * 53 + i, style: P.style2 || P.style, top: P.top, side: P.side }));
  }
  return out;
}
// flat marks under a trench: the scrape where he first touched, and the fan's spray of soil ahead
export function trenchMarks(cam, K, T) {
  const e = trenchAt(T, 0.97), tone = K.rim?.tone || K.layers[0].tones[0], scr = mix(K.scuffTone || K.surface.base, RULES.shadeTo, 0.2);
  let s = '';
  for (let i = 0; i < 4; i++) { const x = T.x0 - 230 + i * 26, z = T.z + (i - 1.5) * T.half * 0.2; s += poly(cam, [[x, 0, z], [T.x0 + 120, 0, z + T.half * 0.05 - 6], [T.x0 + 120, 0, z + T.half * 0.05 + 6]], scr); }
  for (let i = 0; i < 7; i++) { // tongues of thrown ground, pointing the way he went
    const a = (i / 6 - 0.5) * 1.3, len = T.half * (3.2 + (hash(i, 3, 31) - 0.3) * 2.2) * (1 - Math.abs(a) * 0.35), w = T.half * 0.26, c = Math.cos(a), n = Math.sin(a);
    s += poly(cam, [[e.x - n * w, 0, e.z + c * w], [e.x + c * len * 0.6 - n * w * 0.8, 0, e.z + n * len * 0.6 + c * w * 0.8], [e.x + c * len, 0, e.z + n * len], [e.x + c * len * 0.55 + n * w * 0.8, 0, e.z + n * len * 0.55 - c * w * 0.8], [e.x + n * w, 0, e.z - c * w]], i % 2 ? tone : mix(tone, RULES.shadeTo, 0.14));
  }
  return s;
}
// ---------- colour stand-ins (not fighter art): a plain figure in each fighter's two colours ----------
export const FIGHTERS = [
  { id: 'teal', main: '#2f7f80', second: '#e6dec8' },
  { id: 'violet', main: '#4d3c78', second: '#c3cad8' },
  { id: 'olive', main: '#5c6144', second: '#e4e0cb' },
  { id: 'plum', main: '#8f8294', second: '#97a1b0' },
];
export const HEADS = [['pale skin', '#d9ae95'], ['olive skin', '#b79170'], ['warm skin', '#b97f5c'], ['deep skin', '#8a5a41'], ['pale hair', '#d8d2c0']];
export function figure(sx, sy, h, F) {
  const k = h / 100, w = Math.max(0.8, Math.min(3.2, h * 0.028));
  const p = (d, fill) => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${f1(w / k)}" stroke-linejoin="round"/>`;
  return `<g transform="translate(${f1(sx)} ${f1(sy)}) scale(${f1(k * 100) / 100})">`
    + p('M -13 -44 L -18 0 L -7 0 L 0 -34 L 7 0 L 18 0 L 13 -44 Z', mix(F.main, '#000000', 0.2))
    + p('M -17 -76 C -8 -82 8 -82 17 -76 L 13 -42 L -13 -42 Z', F.main)
    + p('M -13 -48 L 13 -48 L 13 -40 L -13 -40 Z', F.second)
    + p('M -17 -75 L -27 -52 L -22 -40 L -16 -52 L -11 -66 Z', F.second)
    + p('M 17 -75 L 27 -54 L 30 -40 L 22 -42 L 11 -66 Z', F.second)
    + p('M 0 -100 a 11 11 0 1 0 0.1 0 Z', F.second) + '</g>';
}
export const standIn = (x, z, F, y = 0, h = BH) => ({ x, z, y, draw: (cam) => { const [sx, sy] = cam.proj([x, y, z]); const s = cam.scale([x, y, z]); return `<ellipse cx="${f1(sx)}" cy="${f1(sy)}" rx="${f1(24 * s)}" ry="${f1(6 * s)}" fill="${RULES.shadeTo}" fill-opacity="0.35"/>` + figure(sx, sy, h * s, F); } });
// a billboard for small cover (tufts, ferns, reeds): shape(sx, sy, pixelsPerUnit) returns svg
export const cover = (x, z, shape) => ({ x, z, y: 0, draw: (cam) => { const [sx, sy] = cam.proj([x, 0, z]); return shape(sx, sy, cam.scale([x, 0, z])); } });
export const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
export const text = (x, y, s, size = 18, o = {}) => `<text x="${x}" y="${y}" font-family="Segoe UI, sans-serif" font-size="${size}" fill="${o.fill || '#1d2026'}"${o.bold ? ' font-weight="700"' : ''}${o.anchor ? ` text-anchor="${o.anchor}"` : ''}>${esc(s)}</text>`;
