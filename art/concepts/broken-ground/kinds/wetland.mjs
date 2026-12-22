// Wet lowland and river bank: marsh grass over wet mud, a river with a shingle edge. It does not crack:
// it oozes, smears and slumps back, and every hole fills with water. Tones from the wetland row of biomes.json.
// materials.json: mud #4f4434, gravel #9a9080; lit is 15% toward #fff4dc and shade 30% toward #0d0f18
const MUD = '#4f4434', WET = '#3b332c', LIT = '#69604d', GLOSS = '#857c67', SHINGLE = '#9a9080', PEB = ['#aba28f', '#706a62'];
const SHALLOW = '#6ca682', DEEP = '#4d8474', FOAM = '#b9dcc0';
const REED = { dark: '#47663a', mid: '#7fa05a', straw: '#b0ac66', head: '#6a4a30' };
const WD = 56;   // water stands this far under the old surface in any hole
const CLAY = '#8298a8';   // the signature seam: blue-grey clay, level in every hole, above the water

// the river: its two edges as z for a given x. The big blow at x 40 lands on the near edge.
const mid = (x) => 345 - 95 * Math.cos((x - 40) / 430);
const half = (x) => 92 + 14 * Math.sin(x / 190);
const near = (x) => mid(x) - half(x), far = (x) => mid(x) + half(x);
const inRiver = (x, z, pad = 0) => z > near(x) - pad && z < far(x) + pad;

const POOLS = [[-445, -35, 105, 48], [500, -55, 95, 52], [-570, 440, 130, 70], [390, 600, 150, 75], [-90, 720, 110, 60], [860, 120, 120, 62], [-960, 70, 150, 70], [760, 640, 90, 55], [-300, -360, 120, 50]];
function pools(G, x0, x1, z1) {
  const list = [...POOLS], r = G.rng(91);
  for (let i = 0; i < 46; i++) {
    const x = -6500 + r() * 13000, z = -2200 + r() * 9500, rx = 70 + r() * 170;
    if (Math.abs(x) < 1100 && z > -600 && z < 900) continue;
    if (!inRiver(x, z, 140)) list.push([x, z, rx, rx * (0.4 + r() * 0.2)]);
  }
  return list.filter(([x, z]) => x > x0 && x < x1 && z < z1);
}

// the wall's radius share at a depth, read off the crater's own profile
function uOf(G, c, d) {
  const p = G.profileOf(c);
  for (let i = 1; i < p.length; i++) if (p[i][1] >= d) return p[i - 1][0] + (p[i][0] - p[i - 1][0]) * (d - p[i - 1][1]) / (p[i][1] - p[i - 1][1] || 1);
  return p[p.length - 2][0];
}

// round off a closed outline: flowing mud has no corners
function smooth(p, k = 4) {
  const n = p.length, out = [];
  for (let i = 0; i < n; i++) {
    const [a, b, c, d] = [p[(i + n - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n]];
    for (let j = 0; j < k; j++) { const t = j / k, t2 = t * t, t3 = t2 * t; out.push(b.map((v, m) => 0.5 * (2 * v + (c[m] - a[m]) * t + (2 * a[m] - 5 * v + 4 * c[m] - d[m]) * t2 + (3 * v - a[m] - 3 * c[m] + d[m]) * t3))); }
  }
  return out;
}

// a rounded, scalloped outline: mud that has run, not broken
function ooze(G, x, z, rx, rz, seed, lobes = 9, clampZ = false, n = 44) {
  const r = G.rng(seed), p = r() * 6, q = r() * 6;
  return Array.from({ length: n }, (_, i) => {
    const a = i / n * Math.PI * 2, k = 0.86 + 0.17 * Math.abs(Math.sin(a * lobes / 2 + p)) + 0.07 * Math.sin(3 * a + q);
    const px = x + Math.cos(a) * rx * k, pz = z + Math.sin(a) * rz * k;
    return [px, 0, clampZ ? Math.min(pz, near(px) + 22) : pz];
  });
}
// a thrown glob: thin tail toward the hole, round head away from it
function glob(G, cam, x, z, a, len, w, tone) {
  const ux = Math.cos(a), uz = Math.sin(a) * 0.85, P = (t, s) => [x + ux * t * len - Math.sin(a) * s * w, 0, z + uz * t * len + Math.cos(a) * s * w];
  return G.patch(cam, [P(0, 0.08), P(0.5, 0.22), P(0.72, 0.62), P(0.9, 0.6), P(1, 0.15), P(0.94, -0.45), P(0.74, -0.6), P(0.52, -0.24)], tone);
}
// reeds lying flat: fans of blades pressed down, all pointing away from the blow
function flat(G, cam, fans) {
  const paths = { dark: '', mid: '', straw: '' };
  let heads = '';
  for (const [x, z, a, len, seed] of fans) {
    const r = G.rng(seed);
    for (let i = 0; i < 6; i++) {
      const b = a + (i - 2.5) * 0.13 + (r() - 0.5) * 0.1, l = len * (0.6 + r() * 0.55), w = 4.4;
      const tip = [x + Math.cos(b) * l, 0, z + Math.sin(b) * l * 0.85], nx = -Math.sin(b) * w, nz = Math.cos(b) * w;
      const pts = [[x + nx, 0, z + nz], [x + Math.cos(b) * l * 0.6 + nx * 0.7, 0, z + Math.sin(b) * l * 0.5 + nz * 0.7], tip, [x - nx, 0, z - nz]].map(cam.proj);
      if (G.offPanel(cam, pts) || cam.scale(tip) * len < 4) continue;
      paths[['dark', 'mid', 'straw'][(i + seed) % 3]] += G.path(pts);
      if (i === 2 && seed % 3 === 0) heads += G.path([[tip[0] - nx, 0, tip[2] - nz], [tip[0] + nx, 0, tip[2] + nz], [tip[0] + Math.cos(b) * 14 + nx, 0, tip[2] + Math.sin(b) * 12 + nz], [tip[0] + Math.cos(b) * 14 - nx, 0, tip[2] + Math.sin(b) * 12 - nz]].map(cam.proj));
    }
  }
  return Object.entries(paths).map(([k, d]) => (d ? `<path d="${d}" fill="${REED[k]}"/>` : '')).join('') + (heads ? `<path d="${heads}" fill="${REED.head}"/>` : '');
}
// a standing clump
function reed(G, x, z, h, seed) {
  return G.cover(x, z, (sx, sy, s) => {
    const px = s * h;
    if (px < 5 || sx < -px || sx > 2400 || sy < -px) return '';
    const r = G.rng(seed);
    const blade = (i, tall) => {
      const bx = sx + (i - 2.5) * px * 0.085, lean = (r() - 0.5 + (i - 2.5) * 0.09) * px * 0.55, th = px * (tall * (0.65 + r() * 0.4)), w = Math.max(0.7, px * 0.04);
      return { d: `M ${(bx - w).toFixed(1)} ${sy.toFixed(1)} L ${(bx + lean).toFixed(1)} ${(sy - th).toFixed(1)} L ${(bx + w).toFixed(1)} ${sy.toFixed(1)} Z`, tx: bx + lean * 0.8, ty: sy - th * 0.8 };
    };
    const back = [0, 2, 4].map((i) => blade(i, 1)), front = [1, 3, 5].map((i) => blade(i, 0.82));
    let out = `<path d="${back.map((b) => b.d).join(' ')}" fill="${REED.dark}"/><path d="${front.map((b) => b.d).join(' ')}" fill="${seed % 3 === 0 ? REED.straw : REED.mid}"/>`;
    if (px > 16 && seed % 2) for (const b of back.slice(0, 2)) out += `<rect x="${(b.tx - px * 0.032).toFixed(1)}" y="${(b.ty - px * 0.1).toFixed(1)}" width="${(px * 0.064).toFixed(1)}" height="${(px * 0.2).toFixed(1)}" rx="${(px * 0.03).toFixed(1)}" fill="${REED.head}"/>`;
    return out;
  });
}

export default {
  title: 'Wet lowland and river bank',
  line: 'Marsh grass over wet mud, pools, reed beds, and a river with a shingle edge. Tones from the wetland row of biomes.json.',
  breaks: 'It does not crack. Mud oozes, smears and slumps back; every hole fills with water; a hit on the bank lets the river in.',
  states: { healthy: 'river, shingle, pools, reeds', scuffed: 'mud smears, reeds pressed over', broken: 'a sagging pool, reeds flat', wrecked: 'the bank is cut, the river pours in' },
  sky: { top: '#4a8ec0', horizon: '#c6dcd4' },
  surface: { base: '#789a62', cellW: 110, jitter: 0.36, patches: [['#86a86c', 0.17], ['#66885a', 0.19], ['#7d8a58', 0.11]] },
  scuffTone: MUD,
  // muds close in hue, told apart by light and dark, uneven; the blue clay is the one strong colour
  layers: [
    { to: 10, label: 'turf', tones: ['#436038'] },
    { to: 26, label: 'mud', tones: ['#4f4434'] },
    { to: 52, label: 'blue clay', key: true, tones: [CLAY] },
    { to: 62, label: 'silt', tones: ['#6d624d'] },
    { to: 116, label: 'dark mud', tones: ['#3e362b'] },
    { to: 128, label: 'gravel', tones: ['#857c6c'] },
    { to: 9999, label: 'shale', tones: ['#5d564c'] },
  ],
  crack: { src: '#4f4434', style: 'none' },
  piece: { style: 'clod', top: '#69604d', side: '#4f4434', style2: 'flap', top2: '#789a62', side2: '#4f4434' },
  water: { depth: WD, deep: DEEP, shallow: SHALLOW },
  testTones: [DEEP, SHALLOW, MUD, LIT, SHINGLE, CLAY],
  // slack and wide: a mud beach sliding under the water, never a wall
  crater: { radius: 0.9, depth: 1.2, steep: 0.8, cracks: 0, sides: 34, rough: 0.09, rim: 0.2,
    profile: [[1, 0], [0.92, 0.05], [0.86, 0.1], [0.8, 0.16], [0.75, 0.21], [0.7, 0.27], [0.6, 0.45], [0.48, 0.68], [0.34, 0.88], [0.2, 1], [0, 1]],
    shallow: { profile: [[1, 0], [0.93, 0.18], [0.84, 0.4], [0.76, 0.62], [0.55, 0.85], [0.3, 1], [0, 1]] } },
  rim: { style: 'soft', tone: MUD, width: 1.16 },
  closeView: { span: 560, deg: 31, at: [-50, -10, 10], dist: 760, cy: 0.5 },
  firstLine: 'Wet ground does not break: it slumps. Slack flooded holes, sagging lips, the river pouring in. The blue clay sits at one height in both.',
  cutNote: 'One seam of blue-grey clay, 26 to 52 units down, level in every hole. Water stands at 56; lip and floor slide back.',

  paint(G, cam, K, { x0, x1, z1, state, world }) {
    const far_ = x1 > 5000, step = far_ ? 90 : 40;
    const xs = [];
    for (let x = x0; x <= x1 + step; x += step) xs.push(x);
    const jit = (x, k) => (G.hash(Math.round(x / step), k, 5) - 0.5) * 16;
    const band = (lo, hi, k, tone) => G.patch(cam, [...xs.map((x) => [x, 0, lo(x) + jit(x, k)]), ...xs.slice().reverse().map((x) => [x, 0, hi(x) + jit(x, k + 1)])], tone);
    let s = '';
    // bare mud flats in the marsh
    const r = G.rng(33);
    for (let i = 0; i < 34; i++) {
      const x = -1500 + r() * 3000, z = -520 + r() * 1700, rx = 40 + r() * 90;
      if (!inRiver(x, z, rx + 40)) s += G.patch(cam, ooze(G, x, z, rx, rx * 0.42, 200 + i, 7, false, 20), '#7d7a52');
    }
    for (const [i, [x, z, rx, rz]] of pools(G, x0, x1, z1).entries()) {
      const n = Math.abs(x) < 1000 && z < 900 ? 36 : 16;
      s += G.patch(cam, ooze(G, x, z, rx * 1.3, rz * 1.34, 300 + i, 6, false, n), MUD) + G.patch(cam, ooze(G, x, z, rx, rz, 300 + i, 6, false, n), DEEP)
        + G.patch(cam, ooze(G, x - rx * 0.12, z + rz * 0.1, rx * 0.56, rz * 0.5, 400 + i, 5, false, n), SHALLOW);
    }
    s += band((x) => near(x) - 58, (x) => far(x) + 44, 1, MUD) + band((x) => near(x) - 30, (x) => far(x) + 24, 3, WET)
      + band((x) => near(x) - 20, (x) => far(x) + 12, 5, SHINGLE) + band(near, far, 7, SHALLOW)
      + band((x) => near(x) + 46, (x) => far(x) - 38, 9, DEEP);
    // pebbles on both edges
    if (!far_) {
      const paths = ['', ''];
      for (let i = 0; i < 165; i++) {
        const x = -1050 + i * 12.9, side = i % 3 === 2;
        const z = side ? far(x) + G.hash(i, 2) * 14 : near(x) - 24 + G.hash(i, 1) * 24, rr = 3.5 + G.hash(i, 3) ** 2 * 8;
        const pts = G.blotch(x, z, rr, rr * 0.7, 500 + i, 6, 0.4).map(cam.proj);
        if (!G.offPanel(cam, pts) && cam.scale([x, 0, z]) * rr > 0.9) paths[i % 2] += G.path(pts);
      }
      s += paths.map((d, i) => (d ? `<path d="${d}" fill="${PEB[i]}"/>` : '')).join('');
      // the current: short flat streaks
      for (let i = 0; i < 30; i++) {
        const x = -900 + i * 62 + G.hash(i, 8) * 30, z = mid(x) + (G.hash(i, 9) - 0.5) * half(x) * 1.2, len = 26 + G.hash(i, 10) * 40;
        s += G.patch(cam, [[x, 0, z], [x + len * 0.5, 0, z + 4 + (mid(x + len) - mid(x)) * 0.5], [x + len, 0, z + mid(x + len) - mid(x)], [x + len * 0.5, 0, z - 1 + (mid(x + len) - mid(x)) * 0.5]], FOAM);
      }
    }
    // thrown mud lands flat and soft, not as blocks
    world.pieces = world.pieces.map((q, n) => (q.draw || q.topTone !== K.piece.top ? q : { x: q.x, y: q.y, z: q.z, draw: (cm) => {
      const R_ = q.size / 2, at = (k, h, dx) => G.blotch(q.x + dx, q.z, R_ * k, R_ * k * 0.72, 40 + n, 14, 0.34).map((p) => [p[0], q.y + h, p[2]]);
      return G.poly(cm, at(1.16, 0, 3), WET) + G.poly(cm, at(1, q.size * 0.07, 0), MUD) + G.poly(cm, at(0.7, q.size * 0.19, -q.size * 0.04), LIT) + G.poly(cm, at(0.26, q.size * 0.26, -q.size * 0.18), GLOSS);
    } }));
    // loose mud that lands in the river sinks; beam scorch does not sit on water
    world.pieces = world.pieces.filter((q) => !inRiver(q.x, q.z, -6));
    world.marks = world.marks.filter((m) => { const x = m.pts.reduce((a, p) => a + p[0], 0) / m.pts.length, z = m.pts.reduce((a, p) => a + p[2], 0) / m.pts.length; return state !== 'wrecked' || z < near(x) - 60; });
    return s;
  },

  ground(G, cam, K, { world, state }) {
    let s = '';
    if (state === 'scuffed') {
      for (const [i, [x, z, len]] of [[-6, -30, 190], [26, 6, 220], [2, 40, 150]].entries()) {
        s += G.patch(cam, [[x, 0, z - 4], [x + len * 0.5, 0, z - 9], [x + len * 0.82, 0, z - 17], [x + len, 0, z - 6], [x + len * 1.03, 0, z + 9], [x + len * 0.86, 0, z + 17], [x + len * 0.62, 0, z + 8], [x + len * 0.2, 0, z + 6]], WET)
          + G.patch(cam, G.blotch(x + len * 0.9, z - 1, 16, 7, 60 + i, 9, 0.3), GLOSS);
      }
      for (let i = 0; i < 16; i++) s += glob(G, cam, 190 + G.hash(i, 1) * 90, -40 + G.hash(i, 2) * 90, -0.9 + G.hash(i, 3) * 1.8, 16 + G.hash(i, 4) * 22, 9, i % 2 ? WET : MUD);
      return s + flat(G, cam, Array.from({ length: 12 }, (_, i) => [-10 + G.hash(i, 5) * 260, (i % 2 ? 1 : -1) * (30 + G.hash(i, 6) * 26), (G.hash(i, 7) - 0.5) * 0.4, 52, 700 + i]));
    }
    for (const [n, c] of world.craters.entries()) {
      s += G.patch(cam, ooze(G, c.x, c.z, c.r * 1.46, c.r * 1.34, 80 + n, 11, true), MUD) + G.patch(cam, ooze(G, c.x, c.z, c.r * 1.22, c.r * 1.13, 85 + n, 9, true), WET);
      const throws = Math.round(c.r / 6);
      for (let i = 0; i < throws; i++) {
        const a = (i + G.hash(i, n, 1) * 0.7) / throws * Math.PI * 2, d = c.r * (1.34 + G.hash(i, n, 2) * 0.5), x = c.x + Math.cos(a) * d, z = c.z + Math.sin(a) * d * 0.9;
        if (inRiver(x, z, 20) || world.craters.some((o) => o !== c && Math.hypot(x - o.x, z - o.z) < o.r * 1.3)) continue;
        const len = c.r * (0.18 + G.hash(i, n, 3) * 0.3);
        s += glob(G, cam, x, z, a, len, 7 + c.r * 0.07, i % 3 ? WET : MUD);
      }
    }
    // reeds lie flat round every hole
    const fans = [];
    for (const [n, c] of world.craters.entries()) {
      const k = Math.round(c.r / 5.5);
      for (let i = 0; i < k; i++) {
        const a = (i + G.hash(i, n, 7) * 0.8) / k * Math.PI * 2, d = c.r * (1.17 + G.hash(i, n, 8) * 0.55), x = c.x + Math.cos(a) * d, z = c.z + Math.sin(a) * d * 0.92;
        if (inRiver(x, z, 24) || world.craters.some((o) => o !== c && Math.hypot(x - o.x, z - o.z) < o.r * 1.12)) continue;
        fans.push([x, z, a, 48 + G.hash(i, n, 9) * 30, 800 + n * 100 + i]);
      }
    }
    return s + flat(G, cam, fans);
  },

  after(G, cam, K, { world, state }) {
    let s = '';
    for (const [n, c] of world.craters.entries()) {
      const wd = Math.min(WD, c.depth * 0.6), rw = uOf(G, c, wd);
      const P = (a, k, y) => [c.x + Math.cos(a) * c.r * k, y, c.z + Math.sin(a) * c.r * k * 0.92];
      const main = state === 'wrecked' && n === 1;
      // slumps: the lip sags and slides out into the water, breaking the circle
      const angs = main ? [[0.34, 0.34], [2.82, 0.24], [3.75, 0.42], [5.3, 0.36]] : state === 'wrecked' ? [[0.7, 0.36], [3.7, 0.46], [5.3, 0.32]] : [[0.75, 0.42], [3.2, 0.5], [5.1, 0.38]];
      for (const [i, [a, sp]] of angs.entries()) {
        const reach = rw * (0.68 + G.hash(i, n, 3) * 0.12), y = G.rimHeight(c);
        // a tongue of the collar flowing in: broad at the lip, narrowing to a round toe in the water
        // sheet of mud off the lip, sagging into three round bulges where it meets the water
        const lobes = [[0.62, 0.11], [0.04, -0.02], [-0.58, 0.08]];
        const shape = [P(a - sp * 1.15, 1.09, 0), P(a - sp * 0.45, 1.15, y), P(a + sp * 0.5, 1.12, y), P(a + sp * 1.2, 1.07, 0), P(a + sp * 0.82, 0.95, -wd * 0.45),
          P(a + sp * 0.86, rw * 0.94, -wd), ...lobes.flatMap(([u, d]) => [P(a + sp * (u + 0.26), reach + d + 0.09, -wd), P(a + sp * (u + 0.13), reach + d, -wd), P(a + sp * (u - 0.13), reach + d, -wd), P(a + sp * (u - 0.26), reach + d + 0.09, -wd)]), P(a - sp * 0.88, rw * 0.94, -wd), P(a - sp * 0.84, 0.95, -wd * 0.45)];
        s += G.poly(cam, smooth(shape, 3), MUD);
        for (const [n_, [u, d]] of lobes.entries()) {
          const m = P(a + sp * u, reach + d + 0.075, -wd), rr = c.r * sp * (n_ === 1 ? 0.15 : 0.11);
          s += G.poly(cam, smooth(G.blotch(m[0], m[2], rr, rr * 0.6, 40 + i * 3 + n_, 8, 0.4).map((q) => [q[0], -wd, q[2]]), 3), n_ === 1 ? GLOSS : LIT);
        }
      }
      // a ripple where the water is still moving
      const ring = Array.from({ length: 13 }, (_, i) => P(3.5 + i * 0.17, rw * 0.5, -wd));
      const back = ring.slice().reverse().map((p) => [p[0], p[1], p[2] + 5]);
      s += G.poly(cam, [...ring, ...back], FOAM);
    }
    if (state === 'wrecked') {   // the bank is gone: the river runs over the lip into the hole
      const c = world.craters[1], wd = Math.min(WD, c.depth * 0.6), rw = uOf(G, c, wd);
      const P = (a, k, y) => [c.x + Math.cos(a) * c.r * k, y, c.z + Math.sin(a) * c.r * k * 0.92];
      // river (wide) - the notch in the bank (narrow) - the fan in the hole (wide)
      const top = (x) => [x, 0, near(x) + 84];
      s += G.poly(cam, [top(-96), top(-30), top(40), top(112), top(178), P(0.98, 1.12, 0), P(1.34, 0.99, 0), P(1.52, 0.95, 0), P(1.74, 0.99, 0), P(2.18, 1.11, 0)], DEEP);
      // the fall: a ragged lip, spreading as it drops
      s += G.poly(cam, [P(1.2, 1.02, 0), P(1.34, 0.97, 0), P(1.45, 0.99, 0), P(1.56, 0.95, 0), P(1.7, 0.98, 0), P(1.82, 0.95, 0), P(1.94, 1.02, 0), P(2.0, rw * 0.96, -wd * 0.55), P(2.22, rw * 0.9, -wd), P(2.34, 0.62, -wd), P(2.0, 0.56, -wd), P(1.82, 0.45, -wd), P(1.56, 0.5, -wd), P(1.3, 0.43, -wd), P(1.1, 0.57, -wd), P(0.78, 0.62, -wd), P(0.92, rw * 0.9, -wd), P(1.13, rw * 0.96, -wd * 0.55)], '#7db795');
      for (const [i, [a, a1]] of [[1.3, 1.02], [1.44, 1.27], [1.57, 1.55], [1.7, 1.84], [1.84, 2.1]].entries()) {
        const at = (t) => (t < 0.55 ? P(a, 0.97 - (0.97 - rw * 0.95) * (t / 0.55), -wd * (t / 0.55)) : P(a + (a1 - a) * (t - 0.55) / 0.45, rw * 0.95 - (rw * 0.95 - 0.58) * (t - 0.55) / 0.45, -wd));
        const dash = (t0, t1) => { const p0 = at(t0), p1 = at(t1), pm = at((t0 + t1) / 2); return G.poly(cam, [p0, [pm[0] + 7, pm[1], pm[2]], p1, [pm[0] - 1, pm[1], pm[2]]], '#bfe0c6'); };
        s += i % 2 ? dash(0.16, 0.5) + dash(0.64, 1) : dash(0.04, 0.34) + dash(0.48, 0.86);
      }
      for (const [a0, a1_] of [[1.22, 1.4], [1.5, 1.66], [1.74, 1.9]]) {
        const lip = [P(a0, 1.0, 1), P((a0 + a1_) / 2, 0.965, 1), P(a1_, 0.995, 1)];
        s += G.poly(cam, [...lip, ...lip.slice().reverse().map((q) => [q[0], q[1], q[2] + 7])], FOAM);
      }
      // broken water where it lands
      for (let i = 0; i < 9; i++) {
        const a = 0.9 + i * 0.165, k = 0.4 + (i % 2) * 0.07 + Math.abs(i - 4) * 0.028, m = P(a, k, -wd), rr = 9 + G.hash(i, 3) * 11;
        s += G.poly(cam, G.blotch(m[0], m[2], rr, rr * 0.6, 900 + i, 8, 0.5).map((p) => [p[0], -wd, p[2]]), i % 3 ? FOAM : '#e2efe0');
      }
      // the two torn ends of the bank
      for (const [a, sg] of [[0.98, 1], [2.18, -1]]) {
        const m = P(a, 1.03, 0);
        s += G.patch(cam, [[m[0] - 16 * sg, 0, m[2] - 4], [m[0] + 4 * sg, 0, m[2] + 30], [m[0] + 34 * sg, 0, m[2] + 8], [m[0] + 24 * sg, 0, m[2] - 16]], WET);
      }
    }
    return s;
  },

  cover(G, K, { x0, x1, state }) {
    const r = G.rng(23), list = [];
    const ok = (x, z) => !(x > -350 && x < -185 && z < 0 && z > -330) && !(x > 120 && x < 240 && z < -80 && z > -330)
      && !(state === 'scuffed' && x > -40 && x < 300 && z > -70 && z < 80) && !(state === 'broken' && Math.hypot(x, z) < 215) && !inRiver(x, z, 4);
    const put = (x, z, h, seed) => { if (x > x0 && x < x1 && ok(x, z)) list.push(reed(G, x, z, h, seed)); };
    // beds along both banks, in groups
    for (let g = 0; g < 34; g++) {
      const cx = -1500 + g * 92 + (r() - 0.5) * 60, back = g % 3 !== 0;
      for (let i = 0; i < 4; i++) { const x = cx + (r() - 0.5) * 80; put(x, back ? far(x) + 40 + r() * 60 : near(x) - 58 - r() * 34, back ? 60 + r() * 45 : 34 + r() * 24, g * 10 + i); }
    }
    // rings at the pools
    for (const [n, [x, z, rx, rz]] of POOLS.entries()) for (let i = 0; i < 7; i++) { const a = 0.4 + i * 0.36 + r() * 0.2; put(x + Math.cos(a) * rx * 1.12, z + Math.sin(a) * rz * 1.18, 38 + r() * 34, 500 + n * 9 + i); }
    // loose clumps
    for (let i = 0; i < 44; i++) put(-1500 + r() * 3000, -480 + r() * 1800, 20 + r() * 24, 900 + i);
    for (let i = 0; i < 12; i++) { const x = -700 + r() * 1400; if (ok(x, near(x) - 50)) list.push(G.piece({ x, z: near(x) - 34 - r() * 20, size: 12 + r() * 14, seed: 60 + i, style: 'block', top: '#8d8a74', side: '#6e6e62' })); }
    return list;
  },

  cut(G, K, { X, Y, w, craters }) {
    let s = '';
    const path = (pts) => G.path(pts.map(([u, d]) => [X(u), Y(d)]));
    for (const c of craters) {
      const wd = Math.min(WD, c.depth * 0.6);
      const rr = (d) => c.r * uOf(G, c, d), deep = G.floorDepth(c);
      const ds = Array.from({ length: 11 }, (_, i) => wd + (deep - 3 - wd) * i / 10);
      // the water again, over whatever lies on the floor
      s += `<path d="${path([...ds.map((d) => [c.cx - Math.max(8, rr(d) - 6), d]), ...ds.slice().reverse().map((d) => [c.cx + Math.max(8, rr(d) - 6), d])])}" fill="${DEEP}"/>`;
      s += `<path d="${path([[c.cx - rr(wd) + 5, wd], [c.cx + rr(wd) - 5, wd], [c.cx + rr(wd + 6) - 7, wd + 5], [c.cx - rr(wd + 6) + 7, wd + 5]])}" fill="${SHALLOW}"/>`;
      // 60% of the depth slides back (craters.json "mud" refill): soft mud settles under the water
      const lvl = deep * 0.66, bed = Array.from({ length: 6 }, (_, i) => lvl + (deep - 2 - lvl) * i / 5);
      const half_ = rr(lvl) - 3;
      s += `<path d="${path([[c.cx - half_, lvl - 6], [c.cx - half_ * 0.7, lvl - 2], [c.cx - half_ * 0.45, lvl - 7], [c.cx - half_ * 0.2, lvl - 8], [c.cx + half_ * 0.05, lvl - 2], [c.cx + half_ * 0.3, lvl - 1], [c.cx + half_ * 0.55, lvl - 6], [c.cx + half_ * 0.8, lvl - 7], [c.cx + half_, lvl - 5], ...bed.slice(1).map((d) => [c.cx + Math.max(8, rr(d) - 3), d]), ...bed.slice(1).reverse().map((d) => [c.cx - Math.max(8, rr(d) - 3), d])])}" fill="${MUD}"/>`;
      // the lip sagging down both walls to a rounded toe under the water
      for (const side of [-1, 1]) {
        const at = (d, inset) => [c.cx + side * (rr(d) - inset * 0.8), d];
        const wedge = [[c.cx + side * (c.r * 1.14), 0], [c.cx + side * c.r, -G.rimHeight(c) - 1], at(wd * 0.5, 0), at(wd, 0), at(wd + 22, 1), at(wd + 40, 8), at(wd + 42, c.r * 0.17), at(wd + 30, c.r * 0.27), at(wd + 12, c.r * 0.26), at(wd * 0.6, c.r * 0.16), [c.cx + side * (c.r - 12), 7]];
        s += `<path d="${path(smooth(wedge, 3))}" fill="${LIT}" stroke="${WET}" stroke-width="1.6" stroke-linejoin="round"/>`;
      }
    }
    // reeds standing, and lying away from each hole
    const stand = (u, h, seed) => { const r = G.rng(seed); let d = ''; for (let i = 0; i < 7; i++) { const b = X(u) + (i - 3) * 4, lean = (r() - 0.5 + (i - 3) * 0.08) * 24; d += `M ${b - 2} ${Y(0)} L ${b + lean} ${Y(0) - h * (0.6 + r() * 0.4)} L ${b + 2} ${Y(0)} Z `; } return `<path d="${d}" fill="${seed % 2 ? REED.mid : REED.dark}"/>`; };
    s += stand(22, 80, 1) + stand(40, 56, 2) + stand(866, 60, 3) + stand(850, 40, 4);
    const [a, b] = craters;
    for (const [u, side] of [[a.cx + a.r * 1.14, 1], [b.cx - b.r * 1.14, -1], [b.cx + b.r * 1.14, 1], [a.cx - a.r * 1.14, -1]]) {
      for (let i = 0; i < 3; i++) s += `<path d="M ${X(u)} ${Y(0) - 1} L ${X(u + side * (30 + i * 8))} ${Y(0) - 3 - i * 3} L ${X(u + side * 4)} ${Y(0) - 6} Z" fill="${[REED.dark, REED.mid, REED.straw][i]}"/>`;
    }
    return s;
  },
  rules: [
    'No cracks. Skids smear; holes get a scalloped collar of wet mud and thrown globs (craters.json "mud").',
    'Slack wide bowl, sagging lip (rim 0.2). Water to 56 units down; 60% of the depth slides back as mud.',
    'A hole that reaches the bank takes the river: a flat sheet over the lip, broken water where it lands.',
    'Reeds lie flat in fans pointing away from the blow. Standing reeds stay lower than a fighter near the fight.',
    'Pieces: rounded mud clods and grass mats, three sizes. Anything that lands in the river sinks.',
    'Crater: 0.9 wide, 1.2 deep, slack walls. Shingle edge: "shingle" (cracks none, pebble spray).',
  ],
};
