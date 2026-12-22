// Volcanic ground: a thin cooled crust over ash over columnar basalt. It breaks into six-sided plates and columns.
// The only warm colour in the walls is one rust scoria seam. Orange is a thin static line in a few fresh cracks.
const CRUST = '#3a343b', ASH = '#6f6a72', SEAM = '#8d5540', BASALT = '#4b4549', ASH2 = '#5f5a62', FILL = '#7b767e';
const ORANGE = '#c4652f';
const COLS = [62, 120];                     // the depth of the columnar bed

// a six-sided slab: centre, size, turn, thickness; y gives each corner's height
function hex(G, x, z, size, rot, th, y, top, side, seed, noShadow) {
  const r = G.rng(seed);
  const base = Array.from({ length: 6 }, (_, i) => { const a = rot + i * Math.PI / 3 + (r() - 0.5) * 0.3, k = size / 2 * (0.82 + r() * 0.3); return [x + Math.cos(a) * k, 0, z + Math.sin(a) * k * 0.85]; });
  const h = base.map((p) => (typeof y === 'function' ? y(p[0], p[2]) : y));
  return { x, z, y: Math.min(...h), top: base.map((p, i) => [p[0], h[i] + th, p[2]]), base: base.map((p, i) => [p[0], h[i], p[2]]), topTone: top, sideTone: side, size, noShadow };
}
// standing basalt columns, in a tight clump
function clump(G, x, z, seed, n, hmax) {
  const r = G.rng(seed);
  return Array.from({ length: n }, (_, i) => {
    const a = i * 2.4, d = 17 * Math.sqrt(i), px = x + Math.cos(a) * d, pz = z + Math.sin(a) * d * 0.7;
    const h = hmax * (0.35 + r() * 0.65) * (1 - i / n * 0.4);
    const base = Array.from({ length: 6 }, (_, k) => [px + Math.cos(k * Math.PI / 3 + 0.2) * 13, 0, pz + Math.sin(k * Math.PI / 3 + 0.2) * 11]);
    return { x: px, z: pz, y: 0, base, top: base.map((p) => [p[0], h, p[2]]), topTone: '#6a656c', sideTone: '#4f4a51', size: 30 };
  });
}
// a thin warm line lying in a crack: fixed, no glow, a few units wide
function ember(G, cam, pts) {
  const w = Math.min(2.4, 2.6 * cam.scale(pts[0]));
  if (w < 0.7) return '';
  const d = 'M ' + pts.map((p) => cam.proj(p).map((v) => v.toFixed(1)).join(' ')).join(' L ');
  return `<path d="${d}" fill="none" stroke="#26222a" stroke-width="${(w * 3).toFixed(1)}" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${ORANGE}" stroke-width="${Math.max(0.8, w).toFixed(1)}" stroke-linejoin="round"/>`;
}
// fields of cooled crust plates, fixed to the ground: a dark seam under, then one six-sided plate each
function plates(G, cam, x0, x1, z0, z1) {
  const S = 78, D = 66;
  let s = '';
  const fields = [[-360, -170, 250, 1], [290, 330, 230, 2]];   // two by the spot, the rest scattered
  for (let j = Math.floor(z0 / 620); j * 620 < Math.min(z1, 4200); j++) for (let i = Math.floor(x0 / 700); i * 700 < x1; i++) {
    const x = i * 700 + G.hash(i, j, 64) * 380, z = j * 620 + G.hash(i, j, 65) * 330;
    if (G.hash(i, j, 63) < 0.44 && Math.hypot(x, z) > 700) fields.push([x, z, 150 + G.hash(i, j, 66) * 150, i * 7 + j]);
  }
  for (const [fx, fz, rx, seed] of fields) {
    const rz = rx * 0.62;
    const near = cam.scale([fx, 0, fz]) * S;
    if (near < 9) { s += G.patch(cam, G.blotch(fx, fz, rx, rz, 500 + seed, 11, 0.5), '#413c46'); continue; }
    for (let r = Math.floor((fz - rz) / D); r * D < fz + rz; r++) for (let c = Math.floor((fx - rx) / S); c * S < fx + rx; c++) {
      const x = c * S + (r & 1) * S / 2 + (G.hash(c, r, 61) - 0.5) * 14, z = r * D + (G.hash(c, r, 62) - 0.5) * 12, d = ((x - fx) / rx) ** 2 + ((z - fz) / rz) ** 2;
      if (d > 1) continue;
      const pts = (k) => Array.from({ length: 6 }, (_, n) => { const a = Math.PI / 6 + n * Math.PI / 3, m = k * (0.88 + G.hash(c * 7 + n, r, 67) * 0.24); return [x + Math.cos(a) * S * 0.57 * m, 0, z + Math.sin(a) * D * 0.66 * m]; });
      const t = G.hash(c, r, 68);
      s += G.poly(cam, pts(1.08), '#2d2931') + G.poly(cam, pts(0.9), t < 0.28 ? '#56515b' : t < 0.66 ? '#49444d' : '#3f3b43');
    }
  }
  return s;
}
// the same corner the lib uses for a crater wall, so lines drawn on the wall lie on it
function wallPoint(G, C, i, u, d, deep) {
  const c = G.crest(C, i), N = C.sides, k = ((i % N) + N) % N;
  const jit = d > 0 && d < deep - 1 ? (G.hash(k, Math.round(d), 5) - 0.5) * 9 : 0;
  return [C.x + Math.cos(c.a) * c.rr * u, -(d + jit), C.z + Math.sin(c.a) * c.rr * u * (C.oval || 0.92)];
}
// upright joints on the columnar bed of the far wall
function columns(G, cam, K, C, i0) {
  const pro = G.cutProfile(K, G.profileOf(C)), deep = G.floorDepth(C), N = C.sides;
  const rim = Array.from({ length: N }, (_, i) => wallPoint(G, C, i, 1, 0, deep)).map((p, i) => cam.proj([p[0], G.crest(C, i).h, p[2]]));
  const id = `col${i0}-${Math.round(cam.w)}-${Math.round(cam.span)}-${Math.round(C.x)}-${Math.round(C.r)}`;
  let s = '';
  for (let k = 0; k < pro.length - 1; k++) {
    const [u0, d0] = pro[k], [u1, d1] = pro[k + 1];
    if (d0 < COLS[0] - 1 || d1 > COLS[1] + 1 || d1 - d0 < 8) continue;
    for (let i = 0; i < N; i++) {
      if (Math.sin((i + 0.5) / N * Math.PI * 2) < 0.05) continue;
      const a = wallPoint(G, C, i, u0, d0, deep), b = wallPoint(G, C, i + 1, u0, d0, deep), c = wallPoint(G, C, i + 1, u1, d1, deep), d = wallPoint(G, C, i, u1, d1, deep);
      const lerp = (p, q, t) => p.map((v, n) => v + (q[n] - v) * t);
      for (const [t, wide, tone] of [[0.04, 0.2, '#6b646b'], [0.44, 0.07, '#2d2930'], [0.66, 0.2, '#5d575e'], [0.94, 0.06, '#2d2930']]) {
        if (wide > 0.1 && G.hash(i, k, 71) < 0.3) continue;
        s += G.poly(cam, [lerp(a, b, t), lerp(a, b, Math.min(1, t + wide)), lerp(d, c, Math.min(1, t + wide)), lerp(d, c, t)], tone);
      }
    }
  }
  return s ? `<clipPath id="${id}"><path d="${G.path(rim)}"/></clipPath><g clip-path="url(#${id})">${s}</g>` : '';
}

export default {
  title: 'Volcanic ground',
  line: 'Black basalt and grey ash under a thin cooled crust. Tones from the volcanic row of biomes.json and from materials.json.',
  breaks: 'The crust snaps into six-sided plates, ash shows pale under it, and the basalt below stands in columns that break off in drums.',
  states: { healthy: 'crust plates, ash drifts', scuffed: 'a fused pale streak', broken: 'plates tip up, warm cracks', wrecked: 'column walls, rust seam, drums' },
  sky: { top: '#4a78a8', horizon: '#d8c8b0' },
  surface: { base: '#4b4750', cellW: 70, cellD: 60, jitter: 0.36, patches: [['#56525b', 0.2], ['#423e47', 0.18], ['#5e5a64', 0.06]] },
  scuffTone: '#bcb7c0',
  layers: [
    { to: 18, label: 'cooled crust', tones: [CRUST] },
    { to: 50, label: 'grey ash', tones: [ASH] },
    { to: COLS[0], label: 'rust scoria seam', key: true, tones: [SEAM] },
    { to: COLS[1], label: 'columnar basalt', tones: [BASALT] },
    { to: 132, label: 'ash', tones: [ASH2] },
    { to: 148, label: 'basalt', tones: [BASALT] },
    { to: 9999, label: 'old ash', tones: [FILL] },
  ],
  crack: { src: '#2e2a32', style: 'polygon', throat: '#2a262e', lip: '#7d7782' },
  piece: { style: 'plate', top: '#514c55', side: '#3a343b', style2: 'column', top2: '#6a656c', side2: '#4b4549' },
  testTones: [ASH, FILL, BASALT],
  crater: {
    radius: 0.9, depth: 0.9, cracks: 0.9, rim: 0.8, sides: 24, rough: 0.2,
    profile: [[1, 0], [0.98, 0.11], [0.93, 0.115], [0.84, 0.31], [0.81, 0.383], [0.75, 0.39], [0.69, 0.74], [0.5, 0.82], [0.36, 1], [0, 1]],
    shallow: { profile: [[1, 0], [0.96, 0.44], [0.78, 0.5], [0.56, 1], [0, 1]] },
  },
  rim: { style: 'none', tone: '#5d5862', width: 1.3 },
  cutScale: 1.0,
  closeView: { span: 520, deg: 30, at: [-80, -55, -25], dist: 700, cy: 0.5 },
  firstLine: 'The crust snaps into plates over pale ash, the basalt under it stands in columns, and one rust seam sits at the same depth in both holes.',
  cutNote: 'Crust, ash, one rust scoria seam, then columns. All at the same depths under the old surface in every hole.',
  paint(G, cam, K, { x0, x1, z0, z1 }) {
    let s = plates(G, cam, x0, x1, z0, z1);
    // ash drifted into long patches, in two flat steps
    for (let i = Math.floor(x0 / 520); i * 520 < x1; i++) for (let j = Math.floor(z0 / 400); j * 400 < Math.min(z1, 5200); j++) {
      if (G.hash(i, j, 81) > 0.5) continue;
      const x = i * 520 + G.hash(i, j, 82) * 400, z = j * 400 + G.hash(i, j, 83) * 300, rx = 90 + G.hash(i, j, 84) * 150;
      s += G.patch(cam, G.blotch(x, z, rx, rx * 0.28, 300 + i * 17 + j, 13, 0.6), '#635e68') + G.patch(cam, G.blotch(x + rx * 0.15, z + 3, rx * 0.6, rx * 0.14, 400 + i * 13 + j, 11, 0.6), '#716c76');
    }
    return s;
  },
  ground(G, cam, K, { state, world }) {
    let s = '';
    if (state === 'scuffed') {
      // the fused streak's edge holds a thin warm line
      s += ember(G, cam, [[-16, 0, 20], [30, 0, 16], [66, 0, 22], [104, 0, 15], [150, 0, 19]]);
      for (const [x, z] of [[-70, -40], [40, -62], [124, 58]]) s += G.poly(cam, [[x, 0, z - 10], [x + 24, 0, z - 2], [x + 14, 0, z + 12], [x - 12, 0, z + 9]], '#8f8a94');
    }
    // loose plates are six-sided; fallen column drums stay as they are
    world.pieces = world.pieces.map((q, i) => (q.base.length !== 5 ? q : hex(G, q.x, q.z, q.size, i * 1.9, Math.min(12, 4 + q.size * 0.1), 0, i % 3 ? '#514c55' : '#5b565f', CRUST, 900 + i)));
    for (const c of world.craters) {
      const N = c.sides, r = G.rng(c.seed * 211);
      // the crust round the hole is split into plates still lying in place, then plates tipped up on the lip
      for (let i = 0; i < 16; i++) {
        const a = i / 16 * Math.PI * 2 + r() * 0.2, d = c.r * (1.34 + r() * 0.3), x = c.x + Math.cos(a) * d, z = c.z + Math.sin(a) * d * 0.92;
        if (world.craters.some((o) => Math.hypot(x - o.x, z - o.z) < o.r * 1.22)) continue;
        const size = 34 + r() * 34, q = hex(G, x, z, size, r() * 3, 0, 0, '', '', c.seed * 7 + i);
        s += G.poly(cam, q.base.map((p) => [x + (p[0] - x) * 1.18, 0, z + (p[2] - z) * 1.18]), '#2b272f') + G.poly(cam, q.base, i % 2 ? '#514c55' : '#45404a');
      }
      for (let i = 0; i < N; i += 2) {
        const a = G.crest(c, i), b = G.crest(c, i + 1);
        if (a.h < 1 || b.h < 1 || r() < 0.2) continue;
        const mx = (a.x + b.x) / 2, mz = (a.z + b.z) / 2;
        let nx = mx - c.x, nz = mz - c.z; const l = Math.hypot(nx, nz); nx /= l; nz /= l;
        const size = Math.min(84, c.r * (0.3 + r() * 0.14)), up = (a.h + 6) * (0.8 + r() * 0.8) * (nz < -0.3 ? 0.5 : 1);
        world.pieces.push(hex(G, mx + nx * size * 0.34, mz + nz * size * 0.34, size, r() * 3, 9, (px, pz) => Math.max(0, up * (0.5 - ((px - mx - nx * size * 0.34) * nx + (pz - mz - nz * size * 0.34) * nz) / size)), '#57525b', CRUST, c.seed * 31 + i, true));
      }
      // fresh warm cracks: a few short lines only, close to the lip
      const n = state === 'broken' ? 3 : 4;
      for (let i = 0; i < n; i++) {
        const a = 3.6 + i * (state === 'broken' ? 1.9 : 1.5) + c.seed * 0.7, pts = [];
        for (let k = 0; k < 5; k++) { const d = c.r * (1.02 + k * 0.13), t = a + (r() - 0.5) * 0.16; pts.push([c.x + Math.cos(t) * d, 0, c.z + Math.sin(t) * d * 0.92]); }
        if (!world.craters.some((o) => o !== c && Math.hypot(pts[3][0] - o.x, pts[3][2] - o.z) < o.r * 1.2)) s += ember(G, cam, pts);
      }
      // plates that fell in lie on the floor
      if (c.pieces) c.pieces = c.pieces.map((q, i) => (q.base.length !== 5 ? q : hex(G, q.x, q.z, q.size, i * 2.1, 10, q.y, '#57525b', CRUST, 1200 + i)));
    }
    return s;
  },
  after(G, cam, K, { world }) {
    return world.craters.map((c, i) => {
      let s = columns(G, cam, K, c, i);
      if (i === world.craters.length - 1 && c.pieces) s += G.sorted(cam, c.pieces);   // the floor's plates stay over the joints
      return s;
    }).join('');
  },
  cover(G, K, { x0, x1 }) {
    const r = G.rng(53), list = [];
    for (let i = 0; i < 40; i++) list.push(G.piece({ x: x0 * 0.6 + r() * (x1 - x0) * 0.6, z: -440 + r() * 1400, size: i % 8 === 0 ? 46 : 13 + r() * 14, seed: 500 + i, style: i % 3 ? 'block' : 'column', top: '#6a656c', side: '#4b4549' }));
    for (const [x, z, n, h] of [[-330, 360, 11, 130], [430, 560, 8, 96], [-900, 900, 14, 170], [760, 1250, 12, 150], [120, 1700, 9, 120], [-1700, 1900, 14, 180], [1900, 700, 10, 130]]) list.push(...clump(G, x, z, 60 + n + z, n, h));
    return list;
  },
  cut(G, K, { X, Y, w, craters }) {
    let s = '';
    const r = G.rng(37);
    // the columnar bed in upright columns, side by side
    let u = -6;
    while (u < w) {
      const wide = 17 + r() * 17, t = r(), tone = t < 0.33 ? '#57505a' : t < 0.66 ? BASALT : '#3f3a40';
      if (!craters.some((c) => Math.abs(u + wide / 2 - c.cx) < c.r * 1.02)) {
        s += `<rect x="${X(u)}" y="${Y(COLS[0] + 3 + r() * 5)}" width="${X(wide)}" height="${Y(COLS[1] - 3) - Y(COLS[0] + 7)}" fill="${tone}"/><rect x="${X(u)}" y="${Y(COLS[0] + 7)}" width="2.5" height="${Y(COLS[1] - 7) - Y(COLS[0] + 7)}" fill="#2b272e"/>`;
      }
      u += wide;
    }
    for (const [n, c] of craters.entries()) for (const side of [-1, 1]) {   // six-sided plates tipped on both lips
      const e = c.cx + side * c.r, o = e + side * (n ? 44 : 72), up = n ? 14 : 28;
      s += `<path d="${G.path([[X(e + side * 3), Y(-up)], [X(o - side * 6), Y(-9)], [X(o), Y(-4)], [X(o - side * 4), Y(0)], [X(e + side * 3), Y(-up + 11)]])}" fill="#57525b" stroke="${G.INK}" stroke-width="2" stroke-linejoin="round"/>`;
    }
    return s;
  },
  rules: [
    'Cracks: polygons; a thin static orange line in a few short fresh ones only. No glow.',
    'The crust: six-sided plates, flat in place, then tipped up on the lip, then fallen in.',
    'The basalt: upright columns in the wall, short drums lying loose.',
    'One rust scoria seam, 50 to 62 units down, in every hole.',
    'Crater: 0.9 wide, 0.9 deep, rim 0.8 (craters.json "crust"). Walls L 20 or more.',
  ],
};
