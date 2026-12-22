// Desert sand. It does not crack: it slumps into wide shallow bowls, slides down its own walls and wipes its ripples flat.
// bed rock from materials.json: sandstone, told apart by light and dark, and one iron seam, the only strong colour
const SS = '#94836d', SSL = '#a79580', SSD = '#726453', IRON = '#a2591f';
const SLID = '#d4b465', SLIDSIDE = '#b8964f';   // slid sand: kept below a pale face or arm
const LAYERS = [
  { to: 24, label: 'loose sand', tones: ['#d8b868'] },
  { to: 90, label: 'packed sand', tones: ['#a07a44'] },
  { to: 97, label: 'dark bed', tones: [SSD] },
  { to: 104, label: 'pale bed', tones: [SSL] },
  { to: 115, label: 'iron seam', tones: [IRON] },
  { to: 148, label: 'sandstone', tones: [SS] },
  { to: 156, label: 'pale bed 2', tones: [SSL] },
  { to: 165, label: 'dark bed 2', tones: [SSD] },
  { to: 9999, label: 'deep stone', tones: [SS] },
];
// the cut-away names fewer beds, so its labels do not sit on each other
const CUTLABELS = [LAYERS[0], LAYERS[1], { to: 156, label: 'sandstone, one iron seam', tones: [SS] }, { to: 9999, label: 'sandstone', tones: [SS] }];
const LIT = '#ecd28c', BASE = '#d8b868', RIPPLE = '#c3a259', LEE = '#bd9b52', PACKED = '#a07a44', GLASS = '#1f3d38', GLASSEDGE = '#bfe0d8';

// a long band lying on the ground between two edges z = f(x), cut into short lengths so far parts are culled
function band(G, cam, xa, xb, step, near, far, tone) {
  let s = '';
  for (let x = xa; x < xb; x += step * 4) {
    const pts = [];
    for (let i = 0; i <= 4; i++) { const u = Math.min(xb, x + i * step); pts.push([u, 0, near(u)]); }
    for (let i = 4; i >= 0; i--) { const u = Math.min(xb, x + i * step); pts.push([u, 0, far(u)]); }
    s += G.poly(cam, pts, tone);
  }
  return s;
}
// dune crests: a lit windward band on the near side of a sharp crest, a darker lee face beyond it
const DUNES = [[-560, 46, 260, 0.4], [470, 80, 330, 2.1], [1080, 110, 420, 4.0], [1900, 150, 520, 1.1], [3100, 220, 700, 3.3], [4800, 300, 900, 5.2], [7000, 380, 1200, 0.9]];
const crestZ = ([z, a, wave, ph]) => (x) => z + a * Math.sin(x / wave + ph) + a * 0.35 * Math.sin(x / (wave * 0.37) + ph * 2);
function dunes(G, cam, x0, x1) {
  let s = '';
  for (const [i, d] of DUNES.entries()) {
    const c = crestZ(d), k = 1 + i * 0.35;
    const lee = (x) => Math.max(6, (70 + 46 * Math.sin(x / 290 + i * 2)) * k);
    const wind = (x) => Math.max(6, (52 + 28 * Math.sin(x / 210 + i)) * k);
    const step = 70 * Math.max(1, k * 0.8);
    s += band(G, cam, x0, x1, step, (x) => c(x) - wind(x), c, LIT);
    s += band(G, cam, x0, x1, step, c, (x) => c(x) + lee(x), LEE);
    s += band(G, cam, x0, x1, step, (x) => c(x) + lee(x), (x) => c(x) + lee(x) * 1.45, '#cbab5e');
  }
  return s;
}
// ripples: long shallow rows, broken into stretches, each a lit strip with its own shadow behind it
function ripples(G, cam, x0, x1, z0, z1) {
  let s = '';
  const step = 62;
  for (let row = Math.floor(z0 / step); row * step < Math.min(z1, 1050); row++) {
    const z = row * step;
    if (cam.scale([cam.C[0], 0, z]) * 9 < 2.4) continue;
    const r = G.rng(3000 + row);
    for (let x = x0 + r() * 300; x < x1;) {
      const len = 180 + r() * 360, n = Math.max(3, Math.round(len / 78)), off = (r() - 0.5) * 26;
      const f = (u) => z + off + 17 * Math.sin(u / 170 + row * 0.7) + 7 * Math.sin(u / 61 + row);
      const taper = (i) => Math.sin(Math.PI * (i + 0.35) / (n + 0.7));
      const us = Array.from({ length: n + 1 }, (_, i) => x + len * i / n);
      const mid = us.map((u) => [u, 0, f(u)]);
      const lo = us.map((u, i) => [u, 0, f(u) - 9 * taper(i)]).reverse();
      const hi = us.map((u, i) => [u, 0, f(u) + 10 * taper(i)]).reverse();
      s += G.poly(cam, [...mid, ...lo], '#e6c97d') + G.poly(cam, [...mid, ...hi], RIPPLE);
      x += len + 50 + r() * 190;
    }
  }
  return s;
}
// a tapered spray of sand thrown or slid outward from a centre
const fan = (cx, cz, a, r0, r1, w0, w1) => [[r0, -w0], [r1 * 0.9, -w1], [r1, -w1 * 0.3], [r1 * 0.94, w1 * 0.25], [r1 * 0.99, w1 * 0.8], [r0, w0]].map(([d, o]) => [cx + Math.cos(a + o) * d, 0, cz + Math.sin(a + o) * d * 0.92]);

const scrub = (G, x, z, h, c) => G.cover(x, z, (sx, sy, k) => {
  const s = k * h;
  if (s < 3) return '';
  return `<path d="M ${sx - s * 0.7} ${sy} L ${sx - s * 0.75} ${sy - s * 0.55} L ${sx - s * 0.3} ${sy - s * 0.4} L ${sx - s * 0.18} ${sy - s} L ${sx + s * 0.08} ${sy - s * 0.45} L ${sx + s * 0.55} ${sy - s * 0.82} L ${sx + s * 0.4} ${sy - s * 0.3} L ${sx + s * 0.75} ${sy - s * 0.35} L ${sx + s * 0.6} ${sy} Z" fill="${c}"/>`;
});
const cactus = (G, x, z, h) => G.cover(x, z, (sx, sy, k) => {
  const s = k * h / 100;
  if (s < 0.06) return '';
  const P = (pts) => 'M ' + pts.map(([u, v]) => `${(sx + u * s).toFixed(1)} ${(sy - v * s).toFixed(1)}`).join(' L ') + ' Z';
  return `<path d="${P([[-7, 0], [-7, 36], [-28, 40], [-30, 70], [-22, 74], [-19, 68], [-19, 50], [-7, 48], [-7, 94], [0, 100], [8, 94], [8, 60], [20, 60], [20, 78], [25, 82], [31, 78], [30, 52], [8, 48], [8, 0]])}" fill="#4d8040"/><path d="${P([[1, 0], [1, 98], [8, 94], [8, 60], [20, 60], [20, 78], [25, 82], [31, 78], [30, 52], [8, 48], [8, 0]])}" fill="#386030"/>`;
});

// a soft slumped cone: a rounded lip, a long slack slope, a small floor
const CONE = [[1, 0], [0.91, 0.08], [0.74, 0.33], [0.51, 0.67], [0.28, 1], [0, 1]];
const uOf = (v) => { for (let k = 1; k < CONE.length - 1; k++) if (v <= CONE[k][1]) { const [u0, v0] = CONE[k - 1], [u1, v1] = CONE[k]; return u0 + (u1 - u0) * (v - v0) / (v1 - v0); } return CONE[CONE.length - 2][0]; };
const uAt = (G, C, d) => {
  const pro = G.profileOf(C);
  for (let k = 1; k < pro.length - 1; k++) if (d <= pro[k][1]) { const [u0, d0] = pro[k - 1], [u1, d1] = pro[k]; return u0 + (u1 - u0) * (d - d0) / (d1 - d0 || 1); }
  return pro[pro.length - 2][0];
};
// a point on a dug wall, the same shape the renderer cuts (the lip stands at the top of the raised rim)
const wallAt = (G, C, a, d) => {
  const N = C.sides || 28, t = ((a / (Math.PI * 2)) * N + N * 4) % N, i = Math.floor(t), f = t - i;
  const c0 = G.crest(C, i), c1 = G.crest(C, i + 1), h = c0.h * (1 - f) + c1.h * f, d1 = G.profileOf(C)[1][1];
  const u = uAt(G, C, d), x0 = Math.cos(c0.a) * c0.rr, z0 = Math.sin(c0.a) * c0.rr, x1 = Math.cos(c1.a) * c1.rr, z1 = Math.sin(c1.a) * c1.rr;
  const y = d < d1 ? h - (h + d1) * d / d1 : -d;
  return [C.x + (x0 + (x1 - x0) * f) * u, y, C.z + (z0 + (z1 - z0) * f) * u * (C.oval || 0.92)];
};
const rimPts = (G, cam, C) => Array.from({ length: C.sides || 28 }, (_, i) => { const c = G.crest(C, i); return cam.proj([c.x, c.h, c.z]); });
// a wide slump swallows the spots the sheet stands its figures on, so the big hole sits a little back and left
function seat(world, state) {
  if (state !== 'wrecked') return;
  const [old, c] = world.craters, dx = -30, dz = 50;
  c.x += dx; c.z += dz;
  old.depth = 126;
  for (const o of old.noRimIn || []) { o.x += dx; o.z += dz; }
  for (const q of c.pieces || []) { q.x += dx; q.z += dz; q.base = q.base.map((p) => [p[0] + dx, p[1], p[2] + dz]); q.top = q.top.map((p) => [p[0] + dx, p[1], p[2] + dz]); }
  world.pieces = world.pieces.filter((q) => world.craters.every((k) => Math.hypot(q.x - k.x, (q.z - k.z) / 0.92) > k.r * 1.3 + q.size * 0.4));
}

export default {
  title: 'Desert sand',
  line: 'Dune desert: loose sand over packed sand over bedded sandstone. Sand tones from the desert row; stone from materials.json.',
  breaks: 'It does not crack. It slumps: wide shallow bowls, soft-angled walls, slide fans running in, ripples wiped flat. Sandstone shows only deep down.',
  states: { healthy: 'ripple rows and dunes', scuffed: 'skids smear the ripples', broken: 'a shallow bowl, sand sliding in', wrecked: 'wide slumps, sandstone below' },
  sky: { top: '#3c94d0', horizon: '#f0e4c0' },
  surface: { base: BASE, cellW: 150, cellD: 80, jitter: 0.4, patches: [['#d3b261', 0.2], ['#ddbf71', 0.2]] },
  scuffTone: '#d8b868',
  layers: LAYERS,
  crack: { src: PACKED, style: 'none' },
  piece: { style: 'flap', top: '#e9cc82', side: '#a88a44', style2: 'clod', top2: '#b58a4c', side2: PACKED },
  testTones: [LIT, LEE],
  crater: { radius: 1.3, depth: 0.7, steep: 0.6, cracks: 0, rim: 0.8, sides: 48, rough: 0.045, profile: CONE },
  rim: { style: 'soft', tone: '#dcbd6e', width: 1.34 },
  trench: { depth: 82, rough: 0, segs: 26, profile: [[1, 0], [0.78, 0.5], [0.34, 0.92], [0, 1]] },
  trenchLine: 'He came in low from the left. Sand takes a smooth, slack furrow with no slabs: low soft edges, then a soft mound where he stopped.',
  cutScale: 1.0,
  closeView: { span: 660, deg: 33, at: [-120, -60, -20], dist: 850, cy: 0.5 },
  firstLine: 'Sand slumps: a round, soft-lipped cone with slack walls, tongues of loose sand sliding in and the ripples shaken flat round it.',
  cutNote: 'Loose sand 24, packed to 90, then level sandstone beds: the one iron seam sits at the same depth in both holes.',
  paint(G, cam, K, { x0, x1, z0, z1, world }) {
    K.layers = LAYERS;
    // burnt sand fuses to glass rather than sooting: recolour the burn marks the renderer lays next
    const burns = world.craters.length > 1 ? world.marks.splice(0) : [];
    burns.forEach((m, i) => {
      const cx = m.pts.reduce((t, p) => t + p[0], 0) / m.pts.length, cz = m.pts.reduce((t, p) => t + p[2], 0) / m.pts.length;
      const grow = (k) => m.pts.map((p) => [cx + (p[0] - cx) * k, 0, cz + (p[2] - cz) * k]);
      if (i % 2 === 0) world.marks.push({ pts: grow(1.05), tone: PACKED });
      else world.marks.push({ pts: grow(1.08), tone: GLASSEDGE }, { pts: grow(0.92), tone: GLASS });
    });
    return dunes(G, cam, x0, x1) + ripples(G, cam, x0, x1, z0, z1);
  },
  ground(G, cam, K, { world, state }) {
    seat(world, state);
    let s = '';
    if (state === 'scuffed') {
      // two skids ploughed through the rows: a smeared bed, a groove with a shadow, and sand pushed up to nothing at the far end
      s += G.patch(cam, G.blotch(95, 4, 215, 62, 211, 16, 0.3), BASE);
      for (const [z, len, w, k] of [[-26, 300, 15, 1], [30, 250, 12, 2]]) {
        const f = (u) => z + 16 * Math.sin(u / 120 + k);
        s += band(G, cam, -50, -50 + len, len / 8, (u) => f(u) - w * Math.sin(Math.PI * (u + 60) / (len + 30)), f, PACKED);
        s += band(G, cam, -50, -50 + len, len / 8, f, (u) => f(u) + w * Math.sin(Math.PI * (u + 60) / (len + 30)), LIT);
        for (let j = 0; j < 3; j++) { const x = -50 + len + j * 22; s += G.patch(cam, [[x, 0, f(x) - 34 + j * 7], [x + 16, 0, f(x) - 12], [x + 19, 0, f(x) + 14], [x + 2, 0, f(x) + 36 - j * 7], [x + 7, 0, f(x) + 10], [x + 6, 0, f(x) - 12]], j % 2 ? RIPPLE : LIT); }
      }
      for (let j = 0; j < 7; j++) s += G.patch(cam, G.blotch(-40 + j * 48, (j % 3 - 1) * 46, 30, 4, 230 + j, 8, 0.3), j % 2 ? LIT : RIPPLE);
      return s;
    }
    for (const [ci, c] of world.craters.entries()) {
      const r = G.rng(400 + ci * 13 + c.r);
      // the ripples are shaken flat round the hole
      s += G.patch(cam, G.blotch(c.x, c.z, c.r * 1.38, c.r * 1.3, 120 + ci, 18, 0.35), '#d5b465');
      s += G.patch(cam, G.blotch(c.x, c.z, c.r * 1.17, c.r * 1.1, 130 + ci, 18, 0.2), BASE);
      // thrown sand lies in flat fans
      for (let i = 0; i < 13; i++) {
        const a = (i + r() * 0.7) / 13 * Math.PI * 2;
        s += G.patch(cam, fan(c.x, c.z, a, c.r * 1.0, c.r * (1.35 + r() * 0.6), 0.04, 0.1 + r() * 0.08), i % 3 === 2 ? (c.depth > 90 ? '#b4914f' : RIPPLE) : LIT);
      }
    }
    return s;
  },
  after(G, cam, K, { world }) {
    let s = '';
    for (const [ci, c] of world.craters.entries()) {
      const D = G.floorDepth(c), N = c.sides || 48, r = G.rng(700 + ci + c.r);
      const own = G.newId(), TAU = Math.PI * 2;
      const ring = (d) => Array.from({ length: N }, (_, i) => wallAt(G, c, i / N * TAU, d));
      const levels = [0, ...G.boundaries(K, D - 4), D];
      let body = '';
      for (let k = 0; k < levels.length - 1; k++) {
        const d0 = levels[k], d1 = levels[k + 1], tone = G.layerTone(K, d0 + 1);
        body += G.poly(cam, ring(d0), tone);
        // crescents: the right wall faces the light, the left is turned from it
        for (const [from, to, t] of [[-1.25, 1.15, G.mix(tone, G.RULES.litTo, 0.07)], [1.95, 4.5, G.mix(tone, G.RULES.shadeTo, 0.24)]]) {
          const n = 16, a = (i) => from + (to - from) * i / n;
          const outer = Array.from({ length: n + 1 }, (_, i) => wallAt(G, c, a(i), d0));
          const inner = Array.from({ length: n + 1 }, (_, i) => wallAt(G, c, a(i), d0 + (d1 - d0) * Math.min(1, 1.6 * Math.sin(Math.PI * i / n))));
          body += G.poly(cam, [...outer, ...inner.reverse()], t);
        }
      }
      const floorTone = G.mix(G.layerTone(K, D - 1), G.RULES.shadeTo, 0.2);
      body += G.poly(cam, ring(D), floorTone);
      // slide fans: a short bite under the lip, then a straight-sided wedge of loose sand widening to a lobed foot
      // flat sheets of slid sand lying on the wall: a broad ragged patch, one tone, no sides, so it never reads as a solid
      const slides = ci === 0 && world.craters.length > 1 ? [[2.15, 1.05, 0.6]] : [[1.95, 1.5, 0.72], [0.7, 0.8, 0.45]];
      for (const [a, wide, reach] of slides) {
        const n = 10, deep = D * reach;
        const half = (u, d) => (48 + 46 * u + 10 * Math.sin(u * 7 + a * 3)) * wide * (c.r / 280) / (c.r * uAt(G, c, d));
        const side = (k) => Array.from({ length: n + 1 }, (_, i) => { const u = i / n, d = 1 + (deep - 1) * u; return wallAt(G, c, a + k * half(u, d), d); });
        const toe = Array.from({ length: 25 }, (_, i) => { const k = 1 - i / 12, d = Math.min(D, deep + D * 0.13 * Math.abs(Math.sin((i / 24) * Math.PI * 4)) * (0.5 + 0.5 * Math.sin((i / 24) * Math.PI))); return wallAt(G, c, a + half(1, deep) * k, d); });
        body += G.poly(cam, [...side(-1), ...toe.slice().reverse(), ...side(1).reverse()], G.mix(G.layerTone(K, 1), '#a07a44', 0.42));
      }
      // lumps that rode down to the bottom
      body += G.sorted(cam, Array.from({ length: 7 }, (_, i) => { const p = wallAt(G, c, r() * TAU, D); const t = r() * 0.8; return G.piece({ x: p[0] + (c.x - p[0]) * t, z: p[2] + (c.z - p[2]) * t, y: -D, size: c.r * (i < 2 ? 0.12 : 0.065), seed: 800 + i + ci * 10, style: 'clod', top: SLID, side: '#a88a44' }); }));
      let g = `<clipPath id="${own}"><path d="${G.path(rimPts(G, cam, c))}"/></clipPath><g clip-path="url(#${own})">${body}</g>`;
      // the soft crest catches the light at the back and on the left
      for (let i = 0; i < N; i++) {
        const m = (i + 0.5) / N * TAU;
        if (!(Math.sin(m) > 0.1 || Math.cos(m) < -0.6)) continue;
        const p = G.crest(c, i), q = G.crest(c, i + 1);
        g += `<path d="M ${cam.proj([p.x, p.h, p.z])} L ${cam.proj([q.x, q.h, q.z])}" fill="none"${G.line(Math.max(1, Math.min(3, 5 * cam.scale([p.x, p.h, p.z]))), '#f7e6bc')}/>`;
      }
      // the near foot of the rim is a soft lee shadow, not a drawn ring
      const wide = K.rim.width;
      const toeAt = (i, k) => { const q = G.crest(c, i), w2 = (wide + (G.hash(((i % N) + N) % N, c.seed || 1, 14) - 0.5) * 0.14) * k; return [c.x + Math.cos(q.a) * q.rr * w2, 0, c.z + Math.sin(q.a) * q.rr * w2 * (c.oval || 0.92)]; };
      for (let i = 0; i < N; i++) if (Math.sin((i + 0.5) / N * TAU) < -0.1 && G.crest(c, i).h > 1) {
        const thick = 0.09 * Math.sin(-Math.sin((i + 0.5) / N * TAU) * Math.PI / 2);
        g += G.poly(cam, [toeAt(i, 1 - 0.03 - thick), toeAt(i + 1, 1 - 0.03 - thick), toeAt(i + 1, 1.035), toeAt(i, 1.035)], '#c8a65c');
      }
      // a later hole cuts this one: keep it out
      for (const later of world.craters.slice(ci + 1)) {
        const hole = G.newId();
        g = `<clipPath id="${hole}"><path clip-rule="evenodd" d="M -4000 -4000 H 8000 V 8000 H -4000 Z ${G.path(rimPts(G, cam, later))}"/></clipPath><g clip-path="url(#${hole})">${g}</g>`;
      }
      s += g;
    }
    return s;
  },
  back(G, cam, K, { x0, x1 }) {   // far dunes against the sky: long low backs with a steep lee
    let s = '';
    for (const [z, h, tone, lee, seed] of [[5600, 130, '#dcc08c', '#c79664', 5], [3500, 80, '#dbbd7e', '#c2a066', 7], [2300, 46, '#dcbc72', '#b8964f', 9]]) {
      const r = G.rng(seed);
      for (let x = x0 - 300; x < x1;) {
        const w = 1400 + r() * 1400, hh = h * (0.6 + r() * 0.6), zz = z + (r() - 0.5) * 300;
        const top = [[0, 0], [0.16, 0.34], [0.34, 0.7], [0.5, 0.92], [0.62, 1], [0.7, 0.9]].map(([u, v]) => [x + w * u, hh * v, zz]);
        s += G.poly(cam, [...top, [x + w * 0.84, hh * 0.36, zz], [x + w, 0, zz]], tone);
        s += G.poly(cam, [top[4], top[5], [x + w * 0.84, hh * 0.36, zz], [x + w, 0, zz], [x + w * 0.56, 0, zz]], lee);
        x += w * (0.6 + r() * 0.4);
      }
    }
    return s;
  },
  cover(G, K, { x0, x1 }) {
    const r = G.rng(57), list = [];
    for (let i = 0; i < 44; i++) list.push(scrub(G, x0 * 0.6 + r() * (x1 - x0) * 0.6, -430 + r() * 1500, 13 + r() * 16, i % 3 ? '#8a8448' : '#a8a060'));
    for (let i = 0; i < 18; i++) list.push(G.piece({ x: x0 * 0.55 + r() * (x1 - x0) * 0.55, z: -360 + r() * 1300, size: i % 6 === 0 ? 62 : 16 + r() * 18, seed: 60 + i, style: 'block', top: '#a79580', side: '#8a7a66' }));
    for (const [x, z, h] of [[-720, 430, 150], [610, 560, 120], [-60, 760, 110], [980, 380, 135], [-1050, 800, 160], [380, 1250, 140]]) list.push(cactus(G, x, z, h));
    return list;
  },
  cut(G, K, { X, Y, w, h, craters }) {
    const [a] = craters, umax = X(1) ? w / X(1) : w, P = (pts) => G.path(pts.map(([u, d]) => [X(u), Y(d)]));
    const fill = (pts, tone, extra = '') => `<path d="${P(pts)}" fill="${tone}"${extra}/>`;
    const edge = (d) => { const r = G.rng(d + 3), pts = []; for (let u = -20; u <= umax + 100; u += 48 + r() * 48) pts.push([u, d === 0 ? 0 : d + (r() - 0.5) * (d > 90 && d < 170 ? 3 : 9)]); return pts; };
    const depths = [0, 24, 90, 97, 104, 115, 148, 156, 165, 236];
    const bands = (f) => depths.slice(0, -1).map((d, i) => fill([...edge(d), ...edge(depths[i + 1]).reverse()], f(G.layerTone({ layers: LAYERS }, d + 1)))).join('');
    let s = `<rect width="${w}" height="${h}" fill="${K.sky.horizon}"/>` + bands((t) => t);
    const holes = [{ cx: 300, r: 205, depth: 150 }, { cx: 662, r: 122, depth: 128 }];
    const prof = (c) => [...CONE.slice(0, -1).map(([u, v]) => [c.cx - c.r * u, c.depth * v]), ...CONE.slice(0, -1).map(([u, v]) => [c.cx + c.r * u, c.depth * v]).reverse()];
    for (const c of holes) {
      const id = G.newId(), p = prof(c);
      s += `<clipPath id="${id}"><path d="${P(p)}"/></clipPath>` + fill(p, K.sky.horizon) + `<g clip-path="url(#${id})">`;
      for (const [from, to, tone, t] of [[-1, -0.45, G.RULES.shadeTo, 0.3], [-0.45, 0.4, G.RULES.shadeTo, 0.1], [0.4, 1.05, G.RULES.litTo, 0.14]]) {
        const cc = G.newId();
        s += `<clipPath id="${cc}"><rect x="${X(c.cx + from * c.r)}" y="${Y(0) - 2}" width="${X((to - from) * c.r) + 1}" height="${h}"/></clipPath><g clip-path="url(#${cc})">${bands((q) => G.mix(q, tone, t))}</g>`;
      }
      s += `</g>`;
      // the raised rim: a low soft mound of thrown sand either side
      for (const side of [-1, 1]) { const e = c.cx + side * c.r, hh = 0.11 * c.depth; s += fill([[e, 0], [e - side * 1, -hh * 0.55], [e + side * c.r * 0.06, -hh], [e + side * c.r * 0.14, -hh * 0.78], [e + side * c.r * 0.32, 0]], K.rim.tone, ` stroke="${G.INK}" stroke-width="1.8" stroke-linejoin="round"`); }
      // slid sand lying on the left wall, all of it below the old surface
      const w0 = [], w1 = [];
      for (let i = 0; i <= 6; i++) { const v = 0.08 + 0.92 * i / 6, u = uOf(v); w0.push([c.cx - c.r * u, c.depth * v]); w1.push([c.cx - c.r * u + 16 * Math.sin(Math.PI * (0.1 + 0.6 * i / 6)) * c.r / 160, c.depth * v - (i === 6 ? 12 : 0)]); }
      s += fill([...w0, ...w1.reverse()], SLID, ` stroke="${G.throat('#a07a44')}" stroke-width="1.2" stroke-linejoin="round"`);
    }
    const surf = [[-5, 0], ...holes.flatMap(prof), [umax + 5, 0]];
    s += `<path d="M ${surf.map(([u, d]) => `${X(u).toFixed(1)} ${Y(d).toFixed(1)}`).join(' L ')}" fill="none" stroke="${G.INK}" stroke-width="2.4" stroke-linejoin="round"/>`;
    const lump = (u, d, len, th) => fill([[u - len / 2, d], [u - len * 0.36, d - th * 0.8], [u + len * 0.24, d - th], [u + len / 2, d]], K.piece.top, ` stroke="${G.throat(K.piece.side)}" stroke-width="2" stroke-linejoin="round"`);
    s += lump(284, 150, 46, 15) + lump(330, 150, 24, 11) + lump(668, 128, 26, 11) + lump(806, 0, 30, 11) + lump(838, 0, 16, 7);
    for (let u = 812; u < umax; u += 34) s += fill([[u + 36, 0], [u + 56, -5], [u + 64, 0]], SLID);
    // the stand-in figure and the labels are placed by the renderer after this
    a.r = (a.cx - 46 - 26) / 1.3;
    K.layers = CUTLABELS;
    return s;
  },
  rules: [
    'No cracks. The blow wipes the ripples flat round the hole and throws the sand in flat fans.',
    'Crater: a soft cone, 1.3 wide, 0.7 deep, round outline, low soft rim (craters.json "sand").',
    'Walls slide: a bite under the lip, a tongue of loose sand down the wall, a toe at the bottom.',
    'Pieces: flat slabs of crust and small lumps of packed sand; largest 0.2 / 0.7 / 1.2 body heights.',
    'Loose sand 0–24, packed to 90, sandstone below; the iron seam at 104–115 lines up hole to hole.',
    'Burnt sand fuses to dark green glass with a pale edge. Walls and floor stay at L 20 or more.',
  ],
};
