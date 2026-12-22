// City paving: street slabs over road base over soil and rock. It breaks into straight-edged slabs.
// The street is drawn flat in plan; loose and tipped slabs carry their own piece of the markings.
const SLAB = '#6c707c', ROAD = '#4b4f5c', KERB = '#9a9eab', DRAIN = '#3a3d48', JOINT = '#565a66', RJOINT = '#3e424e';
const DASH = '#d8cfae', EDGE = '#b9bcc4', GAP = '#24272f', YARD = '#60646f';
const PZ = 1400, PX = 1500, C = 86;
const rect = (x0, z0, x1, z1) => [[x0, 0, z0], [x1, 0, z0], [x1, 0, z1], [x0, 0, z1]];
const fill = (G, cam, x0, z0, x1, z1, c) => G.poly(cam, rect(x0, z0, x1, z1), c, ' stroke="none"');

// the street plan as rectangles [x0, z0, x1, z1, tone], in painting order
function plan(x0, x1, z0, z1) {
  const roads = [], marks = [], kerbs = [], cross = [];
  const xs = [];
  for (let n = Math.floor((x0 - 560) / PX); 300 + n * PX < x1; n++) xs.push(300 + n * PX);
  for (let m = Math.floor((z0 - 600) / PZ); m * PZ - 660 < z1; m++) {
    const c = m * PZ;
    roads.push([x0, c - 172, x1, c + 172, ROAD]);
    let a = x0;
    for (const xc of [...xs, x1 + 600]) {   // kerbs and lines stop at each side street
      const b = Math.min(x1, xc - 20);
      if (b > a) for (const s of [-1, 1]) {
        kerbs.push([a, c + s * 172 - (s < 0 ? 20 : 0), b, c + s * 172 + (s > 0 ? 20 : 0), KERB]);
        marks.push([a, c + s * 142 - 5, b - 90, c + s * 142 + 5, EDGE]);
      }
      a = Math.max(a, xc + 280);
    }
    for (let x = Math.floor(x0 / 150) * 150; x < x1; x += 150) if (!xs.some((xc) => x + 80 > xc - 100 && x < xc + 280)) marks.push([x + 14, c - 7, x + 94, c + 7, DASH]);
    for (const xc of xs) for (let z = c - 156; z < c + 150; z += 52) marks.push([xc - 84, z, xc - 14, z + 28, EDGE]);   // crossing
  }
  for (const xc of xs) {
    cross.push([xc, z0, xc + 260, z1, ROAD]);
    for (let z = Math.floor(z0 / 150) * 150; z < z1; z += 150) if (Math.abs(((z + 40) % PZ + PZ * 1.5) % PZ - PZ / 2) > 250) marks.push([xc + 123, z + 10, xc + 137, z + 90, DASH]);
    for (let m = Math.floor((z0 - 600) / PZ); m * PZ - 660 < z1; m++) for (const [a, b] of [[192, PZ - 192]]) {
      kerbs.push([xc - 20, m * PZ + a, xc, m * PZ + b, KERB], [xc + 260, m * PZ + a, xc + 280, m * PZ + b, KERB]);
    }
  }
  return { roads, cross, marks, kerbs, xs };
}
// the part of polygon P (plan x, z) inside a convex polygon Q
function clipTo(P, Q) {
  let out = P;
  const n = Q.length, cx = Q.reduce((s, p) => s + p[0], 0) / n, cz = Q.reduce((s, p) => s + p[2], 0) / n;
  for (let i = 0; i < n && out.length; i++) {
    const a = Q[i], b = Q[(i + 1) % n];
    let nx = -(b[2] - a[2]), nz = b[0] - a[0];
    if (nx * (cx - a[0]) + nz * (cz - a[2]) < 0) { nx = -nx; nz = -nz; }
    const side = (p) => nx * (p[0] - a[0]) + nz * (p[2] - a[2]);
    const next = [];
    out.forEach((p, j) => {
      const q = out[(j + 1) % out.length], sp = side(p), sq = side(q);
      if (sp >= 0) next.push(p);
      if ((sp >= 0) !== (sq >= 0)) { const t = sp / (sp - sq); next.push([p[0] + (q[0] - p[0]) * t, 0, p[2] + (q[2] - p[2]) * t]); }
    });
    out = next;
  }
  return out;
}
// a marking laid on a slab's tilted top
function onTop(G, cam, q, mark, yAt, tone) {
  const p = clipTo(mark, q.base);
  return p.length < 3 ? '' : G.poly(cam, p.map(([x, , z]) => [x, yAt(x, z) + 0.6, z]), tone, ' stroke="none"');
}
// a rectangular slab lying loose: thick, straight edged, resting with one end a little up
function loose(G, x, z, len, wid, rot, seed, y, painted) {
  const r = G.rng(seed), ca = Math.cos(rot), sa = Math.sin(rot), th = Math.min(13, 6 + len * 0.08), lift = r() * Math.min(12, len * 0.14);
  const pt = (u, v) => [x + u * ca - v * sa, y, z + u * sa + v * ca];
  const base = [pt(-len / 2, -wid / 2), pt(len / 2 * (0.82 + r() * 0.18), -wid / 2), pt(len / 2, wid / 2 * (0.6 + r() * 0.4)), pt(-len / 2 * (0.85 + r() * 0.15), wid / 2)];
  const yAt = (px, pz) => y + th + lift * Math.max(0, Math.min(1, ((px - x) * ca + (pz - z) * sa) / len + 0.5));
  const q = { x, z, y, base, top: base.map((p) => [p[0], yAt(p[0], p[2]), p[2]]), topTone: SLAB, sideTone: ROAD, size: len };
  if (painted) q.draw = (cam) => G.drawPiece(cam, { ...q, draw: null }) + onTop(G, cam, q, [pt(-len, -7), pt(len, -7), pt(len, 7), pt(-len, 7)], yAt, painted);
  return q;
}
// round the hole the old road stands up in straight-edged plates, inner edge lifted, markings still on them
function rimSlabs(G, Cr, marks) {
  const N = Cr.sides || 28, r = G.rng((Cr.seed || 1) * 313), out = [];
  for (let i = 0; i < N; i++) {
    const a = G.crest(Cr, i), b = G.crest(Cr, i + 1);
    if (a.h < 1 || b.h < 1) continue;
    const mx = (a.x + b.x) / 2, mz = (a.z + b.z) / 2, l = Math.hypot(b.x - a.x, b.z - a.z) || 1;
    let nx = (b.z - a.z) / l, nz = -(b.x - a.x) / l;
    if (nx * (mx - Cr.x) + nz * (mz - Cr.z) < 0) { nx = -nx; nz = -nz; }
    const W = Math.min(96, Cr.r * (0.28 + r() * 0.2)) * (nz < -0.3 ? 0.66 : 1), up = (a.h + b.h) / 2 * (0.8 + r() * 0.7) * (nz < -0.3 ? 0.45 : 1), gap = 0.05 + r() * 0.07;
    if (r() < 0.16) continue;
    const at = (t, o) => [a.x + (b.x - a.x) * t + nx * o, 0, a.z + (b.z - a.z) * t + nz * o];
    const base = [at(gap, 2), at(1 - gap, 2), at(1 - gap - r() * 0.1, W * (0.8 + r() * 0.3)), at(gap + r() * 0.1, W * (0.75 + r() * 0.3))];
    const yAt = (px, pz) => Math.max(0, up * (1 - Math.max(0, (px - mx) * nx + (pz - mz) * nz) / W));
    const top = base.map((p) => [p[0], yAt(p[0], p[2]) + 11, p[2]]);
    base.forEach((p) => { p[1] = Math.max(0, yAt(p[0], p[2])); });
    const q = { x: mx + nx * W * 0.5, z: mz + nz * W * 0.5, y: 0, base, top, topTone: SLAB, sideTone: ROAD, size: l, noShadow: true };
    const flat = base.map((p) => [p[0], 0, p[2]]), onRoad = Math.abs(((q.z % PZ) + PZ * 1.5) % PZ - PZ / 2) < 172;
    if (onRoad) q.topTone = '#5a5e6b';
    const line = [q.x - 110, Math.round(q.z / PZ) * PZ - 7, q.x + 110, Math.round(q.z / PZ) * PZ + 7, DASH];
    q.draw = (cam) => G.drawPiece(cam, { ...q, draw: null }) + [...marks, line].filter(([x0, z0, x1, z1]) => x1 > q.x - 120 && x0 < q.x + 120 && z1 > q.z - 120 && z0 < q.z + 120).map(([x0, z0, x1, z1, c]) => onTop(G, cam, { base: flat }, rect(x0, z0, x1, z1), (px, pz) => yAt(px, pz) + 11, c)).join('');
    out.push(q);
  }
  return out;
}

export default {
  title: 'City paving',
  line: 'Street and pavement slabs over road base, soil and rock. Greys from the paved rows of crater-wall-bands.md and ground-depth.md.',
  breaks: 'It snaps along straight edges. Plates of road stand up round the hole with their paint on, kerbs come out in lengths, the lines stop at the drop.',
  states: { healthy: 'straight joints, lines, kerbs', scuffed: 'dark skids, chipped joints', broken: 'slabs part, plates tip up', wrecked: 'road torn open to the soil' },
  sky: { top: '#4a7fb8', horizon: '#c6d6e2' },
  surface: { base: SLAB, cellW: C, cellD: C, jitter: 0, patches: [['#737785', 0.2], ['#656975', 0.18]] },
  scuffTone: '#3a3e4a',
  layers: [
    { to: 24, label: 'paving', tones: ['#707482'] },
    { to: 90, label: 'road base', tones: ['#4b4f5c'] },
    { to: 108, label: 'gravel seam', key: true, tones: ['#b29c72'] },
    { to: 146, label: 'soil', tones: ['#6b5338'] },
    { to: 158, label: 'dark rock', tones: ['#5a574e'] },
    { to: 9999, label: 'rock', tones: ['#7e7a6e'] },
  ],
  crack: { src: ROAD, style: 'none', throat: GAP, lip: '#bdbcbc' },
  piece: { style: 'slab', top: SLAB, side: ROAD, style2: 'block', top2: '#72747e', side2: '#565a66' },
  testTones: [ROAD, YARD],
  crater: {
    radius: 1, depth: 1, cracks: 1, rim: 1, sides: 15, rough: 0.34,
    profile: [[1, 0], [0.975, 0.133], [0.91, 0.14], [0.84, 0.5], [0.67, 0.505], [0.66, 0.6], [0.54, 0.605], [0.46, 0.81], [0.34, 1], [0, 1]],
    shallow: { profile: [[1, 0], [0.95, 0.52], [0.76, 0.56], [0.56, 1], [0, 1]] },
  },
  rim: { style: 'none', tone: '#5a5e69', width: 1.14 },
  cutScale: 1.0,
  closeView: { span: 540, deg: 31, at: [-80, -50, -30], dist: 720, cy: 0.5 },
  firstLine: 'Paving snaps straight: plates of road tipped up with their paint on, lines that stop at the drop. One tan gravel seam sits at the same depth in both holes.',
  cutNote: 'Paving, road base, then one tan gravel seam at the same depth in every hole, soil and rock under it.',
  paint(G, cam, K, { x0, x1, z0, z1 }) {
    const P = plan(x0, x1, z0, z1), sc = (z) => cam.scale([cam.C[0], 0, z]);
    let s = '';
    for (let m = Math.floor((z0 - 600) / PZ); m * PZ < z1 + 600; m++) {   // building plots between the streets
      let a = x0;
      for (const xc of [...P.xs, x1 + 600]) { if (xc - 340 > a) { const b = Math.min(x1, xc - 340); s += fill(G, cam, a, m * PZ + 540, b, m * PZ + PZ - 540, KERB) + fill(G, cam, a + 16, m * PZ + 556, b - 16, m * PZ + PZ - 556, YARD); } a = Math.max(a, xc + 600); }
    }
    for (const [a, b, c, d, t] of [...P.roads, ...P.cross]) s += fill(G, cam, a, b, c, d, t);
    // joints: pavement in running bond, road in long plates
    let j = '';
    for (let m = Math.floor((z0 - 600) / PZ); m * PZ - 660 < z1; m++) {
      const c = m * PZ;
      if (sc(c) * C < 9) continue;
      for (const [a, b] of [[-540, -192], [192, 540]]) {
        for (let r = Math.ceil((c + a) / C); r * C < c + b; r++) {
          const z = r * C, lo = Math.max(c + a, z), hi = Math.min(c + b, z + C), sh = G.hash(r, 7) * C;
          if (z < z0 || z > z1) continue;
          j += fill(G, cam, x0, z - 1.6, x1, z + 1.6, JOINT);
          for (let x = Math.floor(x0 / C) * C + sh; x < x1; x += C) if (!P.xs.some((xc) => x > xc - 25 && x < xc + 285)) j += fill(G, cam, x - 1.6, lo, x + 1.6, hi, JOINT);
        }
      }
      for (const z of [-86, 86]) j += fill(G, cam, x0, c + z - 1.5, x1, c + z + 1.5, RJOINT);
      for (let x = Math.floor(x0 / 258) * 258; x < x1; x += 258) j += fill(G, cam, x - 1.5, c - 172, x + 1.5, c + 172, RJOINT);
    }
    s += j;
    for (const [a, b, c, d, t] of [...P.marks, ...P.kerbs]) if (sc(b) * 10 > 0.6) s += fill(G, cam, a, b, c, d, t);
    for (const [a, b, c, d] of P.kerbs) if (c - a > d - b && sc(b) * C > 9) for (let x = Math.floor(a / 112) * 112 + 112; x < c; x += 112) s += fill(G, cam, x - 2, b, x + 2, d, JOINT);
    // covers and drains
    const disc = (x, z, r, t) => G.poly(cam, Array.from({ length: 10 }, (_, i) => [x + Math.cos(i * 0.628) * r, 0, z + Math.sin(i * 0.628) * r]), t);
    for (let x = Math.floor(x0 / 730) * 730 + 210; x < x1; x += 730) s += disc(x - 640, -96, 34, '#666a77') + disc(x - 640, -96, 25, '#565a66') + disc(x, 52, 30, '#666a77') + disc(x, 52, 22, '#565a66') + [0, 1, 2].map((i) => fill(G, cam, x + i * 15, 150, x + i * 15 + 8, 168, DRAIN)).join('');
    return s;
  },
  ground(G, cam, K, { state, world, x0, x1, z0, z1 }) {
    const P = plan(x0, x1, z0, z1);
    let s = '';
    if (state === 'scuffed') {
      for (const [x, z, len, w] of [[-40, -46, 230, 9], [-20, -18, 250, 9], [40, 40, 170, 7]]) s += G.poly(cam, [[x, 0, z], [x + len * 0.7, 0, z - w / 2 + 6], [x + len, 0, z + 8], [x + len * 0.6, 0, z + w / 2 + 6]], '#2c2f39');
      for (const [x, z] of [[-60, 0], [30, -86], [96, 86], [150, 0], [-10, 60]]) s += G.poly(cam, [[x, 0, z - 9], [x + 26, 0, z], [x + 8, 0, z + 12], [x - 18, 0, z + 3]], '#8d909c') + G.poly(cam, [[x - 16, 0, z + 1], [x + 8, 0, z + 2], [x + 2, 0, z + 11]], GAP);
      for (const [x, z, dx, dz] of [[-120, 86, 110, 0], [86, -86, 0, 86], [-86, -20, 70, -66]]) s += G.poly(cam, [[x, 0, z - 2], [x + dx, 0, z + dz - 2], [x + dx, 0, z + dz + 3], [x, 0, z + 3]], GAP);
    }
    for (const c of world.craters) {
      // joints open into gaps, whole slabs shift and some are plucked out, all on straight lines
      const r = G.rng(c.seed * 57), far = state === 'broken' ? 2.1 : 1.85;
      for (let j = Math.floor((c.z - c.r * far) / C); j * C < c.z + c.r * far; j++) {
        const sh = G.hash(j, 7) * C;
        for (let i = Math.floor((c.x - c.r * far - sh) / C); i * C + sh < c.x + c.r * far; i++) {
          const x = i * C + sh, z = j * C, d = Math.hypot(x + C / 2 - c.x, z + C / 2 - c.z) / c.r;
          if (d > far) continue;
          const near = 1 - (d - 1) / (far - 1), roll = r(), w = 2 + near * 5;
          if (roll < near * 0.2) s += fill(G, cam, x + 3, z + 3, x + C - 3, z + C - 3, GAP) + fill(G, cam, x + 3, z + 3, x + C - 12, z + C - 14, '#565a66');
          else if (roll < near * 0.55) s += G.poly(cam, [[x + 4, 0, z + 2], [x + C - 2, 0, z + 7], [x + C - 6, 0, z + C - 3], [x + 1, 0, z + C - 8]], roll < near * 0.38 ? '#7d818e' : '#575b67');
          if (r() < near * 0.85) s += fill(G, cam, x, z - w / 2, x + C * (0.55 + r() * 0.45), z + w / 2, GAP) + fill(G, cam, x, z + w / 2, x + C * 0.5, z + w / 2 + 3, '#9598a4');
          if (r() < near * 0.7) s += fill(G, cam, x - w / 2, z, x + w / 2, z + C * (0.5 + r() * 0.5), GAP);
          if (r() < near * 0.3) { const fx = r() < 0.5, fz = r() < 0.5, px = (u) => (fx ? x + C - u : x + u), pz = (v) => (fz ? z + C - v : z + v); s += G.poly(cam, [[px(0), 0, pz(34)], [px(40), 0, pz(0)], [px(48), 0, pz(0)], [px(0), 0, pz(41)]], GAP); }
        }
      }
      // fallen plates on the floor keep their paint
      if (c.pieces) c.pieces = c.pieces.map((q, i) => (q.base.length !== 5 ? q : loose(G, q.x, q.z, q.size, q.size * 0.62, i * 1.7, c.seed * 7 + i, q.y, i % 3 ? null : DASH)));
    }
    // loose slabs thrown out, and lengths of kerb
    world.pieces = world.pieces.map((q, i) => (q.noShadow || q.base.length !== 5 ? q : loose(G, q.x, q.z, q.size, q.size * 0.64, i * 2.3, 500 + i, 0, i % 4 === 0 ? DASH : i % 7 === 3 ? EDGE : null)));
    for (const c of world.craters) {
      world.pieces.push(...rimSlabs(G, c, P.marks));
      for (const z of [-182, 182]) for (let x = Math.floor((c.x - c.r * 1.9) / 112) * 112; x < c.x + c.r * 1.9; x += 112) {
        const k = G.hash(x / 112 + 40, z, c.seed);
        if (k > 0.55 || world.craters.some((o) => Math.hypot(x + 56 - o.x, z - o.z) < o.r * 1.16)) continue;
        s += fill(G, cam, x + 4, z - 11, x + 106, z + 11, GAP) + fill(G, cam, x + 4, z - 11, x + 90, z + 4, '#565a66');
        const q = loose(G, x + 56 + (k - 0.27) * 60, z + (z > 0 ? 1 : -1) * (24 + k * 50), 88, 21, (k - 0.27) * 1.6, c.seed * 41 + x, 0, null);
        q.topTone = KERB; q.sideTone = '#767a88';
        world.pieces.push(q);
      }
      const r = G.rng(c.seed * 91), n = state === 'broken' ? 3 : 5;
      for (let i = 0; i < n; i++) {
        const side = i % 2 ? 1 : -1, x = c.x + side * c.r * (1.15 + r() * 0.75), z = (i < 3 ? 182 : -182) + (r() - 0.5) * 120;
        if (world.craters.some((o) => Math.hypot(x - o.x, z - o.z) < o.r * 1.25)) continue;
        const q = loose(G, x, z, 56 + r() * 40, 20, (r() - 0.5) * 1.3, c.seed * 17 + i, 0, null);
        q.topTone = KERB; q.sideTone = '#767a88';
        world.pieces.push(q);
      }
    }
    if (state === 'wrecked') for (const [x, z, rot] of [[-520, 300, 0.22], [430, 330, -0.35]]) {   // fallen posts lie flat
      const pole = loose(G, x, z, 150, 8, rot, 9, 0, null), head = loose(G, x + Math.cos(rot) * 84, z + Math.sin(rot) * 84, 20, 16, rot, 4, 0, null);
      pole.topTone = '#6c707c'; pole.sideTone = '#4b4f5c'; head.topTone = '#d8cfae'; head.sideTone = '#8f8a72';
      world.pieces.push(pole, head);
    }
    return s;
  },
  cover(G, K, { x0, x1, state }) {   // lamp posts along the far kerb; those by a wrecked spot are down
    const list = [];
    for (let x = Math.floor(x0 / 430) * 430 + 60; x < x1; x += 430) {
      if (((x - 300) % PX + PX) % PX < 340 || (state === 'wrecked' && Math.abs(x - 40) < 620)) continue;
      list.push(G.cover(x, 214, (sx, sy, k) => {
        const h = 150 * k;
        return h < 6 ? '' : `<path d="M ${(sx - 3.5 * k).toFixed(1)} ${sy.toFixed(1)} L ${(sx - 2.5 * k).toFixed(1)} ${(sy - h).toFixed(1)} L ${(sx + 2.5 * k).toFixed(1)} ${(sy - h).toFixed(1)} L ${(sx + 3.5 * k).toFixed(1)} ${sy.toFixed(1)} Z" fill="#353844"/><rect x="${(sx - 11 * k).toFixed(1)}" y="${(sy - h - 8 * k).toFixed(1)}" width="${(22 * k).toFixed(1)}" height="${(9 * k).toFixed(1)}" fill="#d8cfae"/>`;
      }));
    }
    return list;
  },
  cut(G, K, { X, Y, w, craters }) {
    let s = '';
    const inHole = (u, m = 1) => craters.some((c) => Math.abs(u - c.cx) < c.r * m);
    // the slab joints show in the cut as straight breaks through the top band
    for (let u = 30; u < w / (K.cutScale || 1.25); u += C) if (!inHole(u, 1.3)) s += `<rect x="${X(u)}" y="${Y(0)}" width="3" height="${Y(24) - Y(0)}" fill="${GAP}"/>`;
    for (const [n, c] of craters.entries()) for (const side of [-1, 1]) {   // tipped plates on both lips, paint on top
      const e = c.cx + side * c.r, o = e + side * (n ? 50 : 88), up = n ? 16 : 34, th = 12;
      s += `<path d="${G.path([[X(e + side * 2), Y(-up)], [X(o), Y(-4)], [X(o), Y(0)], [X(o - side * 6), Y(0)], [X(e + side * 2), Y(-up + th)]])}" fill="${SLAB}" stroke="${G.INK}" stroke-width="2" stroke-linejoin="round"/>`;
      s += `<path d="M ${X(e + side * (n ? 12 : 22))} ${Y(-up + (n ? 2 : 6)) - 1} L ${X(e + side * (n ? 34 : 62))} ${Y(-up + (n ? 8 : 22)) - 1}" stroke="${DASH}" stroke-width="3.5"/>`;
    }
    return s;
  },
  rules: [
    'Cracks follow the slab joints; broken edges are straight. Gaps 2 to 7 units.',
    'The lip: plates up to 96 units tipped inner edge up, keeping their paint.',
    'Markings are laid flat in plan and stop dead at a hole. They never bend or zig-zag.',
    'Loose: slabs and kerb lengths, largest 0.2 / 0.7 / 1.2 body heights.',
    'Crater: 1.0 wide, 1.0 deep, rim 1.0 (craters.json "paving"). Walls L 20 or more.',
  ],
};
