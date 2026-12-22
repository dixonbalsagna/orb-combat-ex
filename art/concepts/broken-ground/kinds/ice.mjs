// Ice and snow: a drift of snow lying over blue ice, with bare ice beside it. Snow takes a deep round hole and throws a
// ring of powder; ice breaks into straight-edged plates, rings and spokes of cracks, and a many-cornered hole to dark water.
const SNOW = '#ebe8e2', ICE = '#8fbccc';                       // materials.json
const PALE = '#a9ccd8', PACKED = '#cbd9de', DUST = '#56636f', DEEP = '#2f6a84', DEEPL = '#47849c', DARK = '#1b3f57';
const COOL = '#47688a';                                        // the shade on snow is blue, not grey

// level beds, told apart by light and dark, uneven; the blue-grey dust band is the one that stands out
const BEDS = [
  { to: 62, label: 'blue ice', tones: [ICE] },
  { to: 70, label: 'pale ice', tones: [PALE] },
  { to: 82, label: 'blue ice 2', tones: ['#75a6ba'] },
  { to: 96, label: 'dust band', tones: [DUST] },
  { to: 134, label: 'deep ice', tones: [DEEP] },
  { to: 142, label: 'deep pale', tones: [DEEPL] },
  { to: 154, label: 'deep dark', tones: [DARK] },
  { to: 9999, label: 'deep ice 2', tones: [DEEP] },
];
const ICE_LAYERS = [{ to: 24, label: 'white ice', tones: [PALE] }, ...BEDS];
const SNOW_LAYERS = [{ to: 24, label: 'snow', tones: ['#e6ebee'] }, { to: 62, label: 'packed snow', tones: [PACKED] }, ...BEDS.slice(1)];
const SHEET_LAYERS = [{ to: 24, label: 'snow', tones: [SNOW] }, ...BEDS];
// the cut-away names fewer beds, so its labels do not sit on each other
const CUTLABELS = [{ to: 24, label: 'snow, or white ice' }, { to: 82, label: 'blue ice' }, { to: 96, label: 'blue-grey dust band' }, { to: 9999, label: 'deep ice, dark water' }];

// outlines: ice is straight and ledged, snow is a round cup
const PLATED = [[1, 0], [0.95, 0.17], [0.78, 0.17], [0.73, 0.7], [0.57, 0.7], [0.52, 1], [0, 1]];
const CUP = [[1, 0], [0.96, 0.2], [0.88, 0.46], [0.74, 0.72], [0.52, 0.92], [0.26, 1], [0, 1]];

// where the ice lies bare (straight edges: it is a sheet, and the snow ends on it in drifts)
const BARE = [
  [[-60, -620], [-20, -300], [-120, -130], [-85, 90], [-175, 300], [-70, 520], [230, 660], [640, 560], [900, 260], [760, -90], [930, -420], [820, -620]],
  [[-1500, 560], [-1180, 420], [-760, 620], [-840, 900], [-1320, 940]],
  [[1180, 760], [1600, 640], [2200, 900], [1900, 1300], [1300, 1180]],
  [[-600, 1400], [120, 1250], [520, 1560], [220, 1900], [-520, 1780]],
  [[-3400, 2300], [-1900, 2000], [-1300, 2700], [-2600, 3200]],
  [[1800, 2400], [3600, 2200], [4200, 3100], [2400, 3500]],
];
const inPoly = (p, x, z) => { let in_ = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if ((p[i][1] > z) !== (p[j][1] > z) && x < (p[j][0] - p[i][0]) * (z - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) in_ = !in_; return in_; };
const onIce = (x, z) => BARE.some((p) => inPoly(p, x, z));
const lay = (p) => p.map(([x, z]) => [x, 0, z]);
const icePath = (G, cam) => BARE.map((p) => G.path(lay(p).map(cam.proj))).join(' ');

// a point on the round snow hole's wall, the lip standing at the top of its rim
const uAt = (pro, d) => { for (let k = 1; k < pro.length - 1; k++) if (d <= pro[k][1]) { const [u0, d0] = pro[k - 1], [u1, d1] = pro[k]; return u0 + (u1 - u0) * (d - d0) / (d1 - d0 || 1); } return pro[pro.length - 2][0]; };
const wallAt = (G, C, a, d) => {
  const N = C.sides || 40, t = ((a / (Math.PI * 2)) * N + N * 4) % N, i = Math.floor(t), f = t - i;
  const c0 = G.crest(C, i), c1 = G.crest(C, i + 1), h = c0.h * (1 - f) + c1.h * f, pro = G.profileOf(C), d1 = pro[1][1];
  const u = uAt(pro, d), x0 = Math.cos(c0.a) * c0.rr, z0 = Math.sin(c0.a) * c0.rr, x1 = Math.cos(c1.a) * c1.rr, z1 = Math.sin(c1.a) * c1.rr;
  const y = d < d1 ? h - (h + d1) * d / d1 : -d;
  return [C.x + (x0 + (x1 - x0) * f) * u, y, C.z + (z0 + (z1 - z0) * f) * u * (C.oval || 0.92)];
};

// the snow hole, all its own: a soft white rim, round steps inside with blue shade (the renderer's facet shade goes grey on snow)
function snowHole(G, cam, K, C) {
  const Kx = { ...K, layers: SNOW_LAYERS, rim: { style: 'soft', width: 1.4 } };
  const toe = (i) => { const q = G.crest(C, i), w2 = Kx.rim.width + (G.hash(((i % (C.sides || 40)) + (C.sides || 40)) % (C.sides || 40), C.seed || 1, 14) - 0.5) * 0.14; return [C.x + Math.cos(q.a) * q.rr * w2, 0, C.z + Math.sin(q.a) * q.rr * w2 * (C.oval || 0.92)]; };
  const slope = (near) => {
    let out = '';
    for (let i = 0; i < (C.sides || 40); i++) {
      const m = (i + 0.5) / (C.sides || 40) * Math.PI * 2;
      if ((Math.sin(m) < 0) !== near) continue;
      const p = G.crest(C, i), q = G.crest(C, i + 1);
      // the outer side of the mound: lit where it faces left, blue where it faces right
      out += G.poly(cam, [[p.x, p.h, p.z], [q.x, q.h, q.z], toe(i + 1), toe(i)], Math.cos(m) < -0.45 ? '#fbf9f4' : Math.cos(m) > 0.55 ? '#d3dee6' : '#f2f1ec');
    }
    return out;
  };
  let s = slope(false);
  const N = C.sides || 40, TAU = Math.PI * 2, D = G.floorDepth(C), id = G.newId();
  const ring = (d) => Array.from({ length: N }, (_, i) => wallAt(G, C, i / N * TAU, d));
  const levels = [0, 14, ...G.boundaries(Kx, D - 6), D];
  let body = '';
  for (let k = 0; k < levels.length - 1; k++) {
    const d0 = levels[k], d1 = levels[k + 1], tone = G.layerTone(Kx, d0 + 1);
    body += G.poly(cam, ring(d0), tone);
    for (const [from, to, t] of [[-1.2, 1.1, G.mix(tone, '#fffaf0', 0.35)], [1.9, 4.6, G.mix(tone, COOL, 0.36)]]) {
      const n = 14, a = (i) => from + (to - from) * i / n;
      const outer = Array.from({ length: n + 1 }, (_, i) => wallAt(G, C, a(i), d0));
      const inner = Array.from({ length: n + 1 }, (_, i) => wallAt(G, C, a(i), d0 + (d1 - d0) * Math.min(1, 1.6 * Math.sin(Math.PI * i / n))));
      body += G.poly(cam, [...outer, ...inner.reverse()], t);
    }
  }
  body += G.poly(cam, ring(D), G.mix(G.layerTone(Kx, D - 1), G.RULES.shadeTo, 0.2));
  const rim = Array.from({ length: N }, (_, i) => { const c = G.crest(C, i); return cam.proj([c.x, c.h, c.z]); });
  s += `<clipPath id="${id}"><path d="${G.path(rim)}"/></clipPath><g clip-path="url(#${id})">${body}</g>` + slope(true);
  const wide = Kx.rim.width;
  const toeAt = (i, k) => { const q = G.crest(C, i), w2 = (wide + (G.hash(((i % N) + N) % N, C.seed || 1, 14) - 0.5) * 0.14) * k; return [C.x + Math.cos(q.a) * q.rr * w2, 0, C.z + Math.sin(q.a) * q.rr * w2 * (C.oval || 0.92)]; };
  for (let i = 0; i < N; i++) {
    const m = (i + 0.5) / N * TAU, p = G.crest(C, i), q = G.crest(C, i + 1);
    if (p.h < 1) continue;
    if (Math.sin(m) < -0.1) s += G.poly(cam, [toeAt(i, 0.9), toeAt(i + 1, 0.9), toeAt(i + 1, 1.05), toeAt(i, 1.05)], '#c6d5e0');
    // the lip: blue under the near edge, white along the back, so white snow still has an edge
    s += `<path d="M ${cam.proj([p.x, p.h, p.z])} L ${cam.proj([q.x, q.h, q.z])}" fill="none"${G.line(Math.max(1, Math.min(3, 5 * cam.scale([p.x, p.h, p.z]))), Math.sin(m) > 0.1 ? '#ffffff' : '#9fb6c9')}/>`;
  }
  return s;
}

// the ring of powder a blow on snow throws out: a flat band, and lumps lying on it
function powder(G, cam, C, seed) {
  const r = G.rng(seed), id = G.newId();
  const collar = G.patch(cam, G.blotch(C.x, C.z, C.r * 2.05, C.r * 1.9, seed, 30, 0.22), '#d3dee6') + G.patch(cam, G.blotch(C.x, C.z, C.r * 1.72, C.r * 1.6, seed + 1, 28, 0.2), '#f5f3ed') + G.patch(cam, G.blotch(C.x, C.z, C.r * 1.46, C.r * 1.36, seed + 2, 26, 0.14), SNOW);
  let spokes = '';
  for (let i = 0; i < 14; i++) {
    const a = (i + r() * 0.6) / 14 * Math.PI * 2, r1 = C.r * (2.1 + r() * 0.5), w = 0.035 + r() * 0.04;
    spokes += G.patch(cam, [[C.r * 1.8, -w], [r1, 0], [C.r * 1.8, w]].map(([d, o]) => [C.x + Math.cos(a + o) * d, 0, C.z + Math.sin(a + o) * d * 0.92]), '#f7f5ef');
  }
  // the powder stops where the bare ice starts: it shows there only as separate lumps
  return `<clipPath id="${id}"><path clip-rule="evenodd" d="M -4000 -4000 H 8000 V 8000 H -4000 Z ${icePath(G, cam)}"/></clipPath><g clip-path="url(#${id})">${collar}${spokes}</g>`;
}
function lump(G, x, z, size, seed) {
  const r = G.rng(seed), n = 7, h = size * (0.26 + r() * 0.12);
  const ring = Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2 + r() * 0.4, k = size / 2 * (0.75 + r() * 0.5); return [Math.cos(a) * k, Math.sin(a) * k * 0.8]; });
  return { x, z, y: 0, size, draw: (cam) => {
    if (size * cam.scale([x, 0, z]) < 2) return '';
    const base = ring.map(([u, v]) => [x + u, 0, z + v]), top = ring.map(([u, v]) => [x + u * 0.66 - size * 0.04, h, z + v * 0.66]);
    let s = G.poly(cam, ring.map(([u, v]) => [x + u * 1.12 + size * 0.2, 0, z + v]), '#b9cbd8');
    s += G.poly(cam, base, '#cfdde7', ` stroke="#8ea7ba" stroke-width="${size * cam.scale([x, 0, z]) > 14 ? 1.3 : 0.7}" stroke-linejoin="round"`);
    return s + G.poly(cam, top, '#fbfaf6');
  } };
}
const lumps = (G, C, seed, n = 24) => {
  const r = G.rng(seed);
  return Array.from({ length: n }, (_, i) => {
    const a = (i + r() * 0.8) / n * Math.PI * 2, d = C.r * (1.45 + r() * 0.6), k = G.RULES.pieceSizes[i % 7 === 0 ? 0 : i % 3 === 0 ? 1 : 2];
    return lump(G, C.x + Math.cos(a) * d, C.z + Math.sin(a) * d * 0.92, Math.max(13, C.r * 0.42 * k * (0.8 + r() * 0.4)), seed * 17 + i);
  });
};
// thin ice floating on the dark water at the bottom of the deep hole
function floes(G, cam, C) {
  const D = G.floorDepth(C), r = G.rng(77), id = G.newId();
  const rim = Array.from({ length: C.sides }, (_, i) => { const c = G.crest(C, i); return cam.proj([c.x, c.h, c.z]); });
  const list = [[-0.3, 0.1, 0.2], [0.2, 0.26, 0.15], [0.27, -0.12, 0.11], [-0.08, -0.2, 0.09], [-0.02, 0.3, 0.08]].map(([u, v, size], i) => {
    const q = G.piece({ x: C.x + C.r * u, z: C.z + C.r * v, size: C.r * size * 1.5, seed: 300 + i, style: 'plate', top: '#cfe4ec', side: '#7fa9bb' });
    q.y = -D + 5; q.noShadow = true; q.base = q.base.map((p) => [p[0], q.y, p[2]]); q.top = q.top.map((p) => [p[0], q.y + 5 + r() * 2, p[2]]);
    return q;
  });
  return `<clipPath id="${id}"><path d="${G.path(rim)}"/></clipPath><g clip-path="url(#${id})">${G.sorted(cam, list)}</g>`;
}

const spire = (G, x, z, h) => G.cover(x, z, (sx, sy, k) => {
  const s = k * h / 100;
  if (s < 0.05) return '';
  const P = (pts) => 'M ' + pts.map(([u, v]) => `${(sx + u * s).toFixed(1)} ${(sy - v * s).toFixed(1)}`).join(' L ') + ' Z';
  return `<path d="${P([[34, 0], [78, -4], [46, 6]])}" fill="#c6d5e0"/><path d="${P([[-38, 0], [-30, 44], [-18, 30], [-4, 100], [8, 52], [24, 66], [40, 0]])}" fill="${PALE}"/><path d="${P([[-4, 100], [8, 52], [24, 66], [40, 0], [6, 0]])}" fill="#5f8aa2"/>`;
});

export default {
  title: 'Ice and snow',
  line: 'Ice sheet: a drift of snow over blue ice, bare ice beside it. Tones from materials.json and the ice sheet row of biomes.json.',
  breaks: 'Snow takes a deep round hole and throws a ring of powder. Ice cracks in spokes and rings, splits into thin plates and breaks in straight sides.',
  states: { healthy: 'snow drifts, bare blue ice', scuffed: 'blue skids, white scratches', broken: 'a round hole and a plated one', wrecked: 'powder ring, plates, dark water' },
  sky: { top: '#4c8ccc', horizon: '#d4e2ec' },
  surface: { base: SNOW, cellW: 170, cellD: 110, jitter: 0.42, patches: [['#f2f0ea', 0.16], ['#dfe4e7', 0.2]] },
  scuffTone: SNOW,
  layers: SHEET_LAYERS,
  crack: { src: DEEP, style: 'rings', throat: '#282f3b', lip: '#f7efde' },
  piece: { style: 'plate', top: '#cfe4ec', side: '#7fa9bb', style2: 'clod', top2: '#f4f2ec', side2: '#b4c6d5' },
  testTones: [ICE, PALE, PACKED, DARK],
  crater: { radius: 1, depth: 0.8, steep: 1.5, cracks: 1, rim: 0.4, sides: 9, rough: 0.36, ledged: true, profile: PLATED, shallow: { profile: [[1, 0], [0.9, 0.92], [0, 1]] } },
  rim: { style: 'slabs', tone: '#bdd8e1', top: '#d6e9ef', side: '#7fa9bb', width: 1.16, gaps: 0.08, tilt: 0.8, max: 0.9 },
  trench: { depth: 112, rough: 0.12, segs: 18 },
  trenchLine: 'He came in low from the left. Ice splits into thin straight plates along both edges and ends in a stack of them.',
  cutScale: 1.0,
  closeView: { span: 660, deg: 33, at: [-120, -60, -20], dist: 850, cy: 0.5 },
  firstLine: 'Snow: a deep round hole and a ring of powder. Ice: straight sides, thin plates, spoke and ring cracks, dark water. One blue-grey dust band lines up in both.',
  cutNote: 'Snow drifted over blue ice. The beds are level, so the blue-grey dust band sits at one depth in both holes.',
  paint(G, cam, K, { x0, x1, z0, z1, world, state }) {
    K.layers = SHEET_LAYERS;
    K.crack.style = 'none';   // the renderer would crack the snow too; the ice cracks are laid in ground(), and cover() puts this back
    let s = '';
    // wind drifts on the snow: long low slivers, a lit back and a blue foot
    const r = G.rng(808);
    for (let i = 0; i < 260; i++) {
      const x = -2200 + r() * 4400, z = -520 + r() * 2100, len = 90 + r() * 200, w = 8 + r() * 12, bend = (r() - 0.5) * 34;
      if (x < x0 || x > x1 || cam.scale([x, 0, z]) * w < 2) continue;
      s += G.patch(cam, [[x, 0, z], [x + len * 0.45, 0, z + bend + w], [x + len, 0, z + bend * 0.4], [x + len * 0.45, 0, z + bend]], '#f7f5f0');
      s += G.patch(cam, [[x, 0, z], [x + len * 0.45, 0, z + bend], [x + len, 0, z + bend * 0.4], [x + len * 0.5, 0, z + bend - w * 0.8]], '#c9d7e2');
    }
    // the bare ice, with a blue step where the snow ends on it
    for (const [n, p] of BARE.entries()) {
      s += G.poly(cam, lay(p), ICE);
      const id = G.newId(), rr = G.rng(50 + n);
      const xs = p.map((q) => q[0]), zs = p.map((q) => q[1]), ax = Math.min(...xs), bx = Math.max(...xs), az = Math.min(...zs), bz = Math.max(...zs);
      let inner = '';
      // old plates and pressure seams frozen into it, all straight
      for (let i = 0; i < (n ? 9 : 46); i++) {
        const x = ax + rr() * (bx - ax), z = az + rr() * (bz - az), w = 70 + rr() * 150;
        inner += G.patch(cam, [[x, 0, z], [x + w, 0, z + 14 + rr() * 30], [x + w * 0.8, 0, z + 60 + rr() * 50], [x + w * 0.1, 0, z + 44 + rr() * 30]], i % 3 ? '#9ec8d6' : '#7aa9bc');
      }
      for (let i = 0; i < (n ? 3 : 18); i++) {
        const x = ax + rr() * (bx - ax), z = az + rr() * (bz - az), len = 130 + rr() * 260, tilt = (rr() - 0.5) * 1.6;
        inner += G.patch(cam, [[x, 0, z], [x + len, 0, z + len * tilt * 0.5], [x + len * 0.5, 0, z + len * tilt * 0.25 + 4]], '#c4dde5');
      }
      for (let i = 0; i < p.length; i++) {
        const [x, z] = p[i], [u, v] = p[(i + 1) % p.length];
        inner += G.poly(cam, [[x, 0, z], [u, 0, v], [u, 0, v - 22], [x, 0, z - 22]], '#6f9fb5');
      }
      s += `<clipPath id="${id}"><path d="${G.path(lay(p).map(cam.proj))}"/></clipPath><g clip-path="url(#${id})">${inner}</g>`;
    }
    // burns: dirty snow on the snow, a refrozen melt pool on the ice; the skid marks are drawn in ground()
    if (state === 'scuffed') world.marks.splice(0);
    for (const m of world.marks) {
      const cx = m.pts.reduce((t, p) => t + p[0], 0) / m.pts.length, cz = m.pts.reduce((t, p) => t + p[2], 0) / m.pts.length;
      const darker = G.L(m.tone) < 55;
      m.tone = onIce(cx, cz) ? (darker ? '#53829c' : '#74a3b8') : (darker ? '#b4bfc8' : '#cfd8de');
    }
    return s;
  },
  ground(G, cam, K, { world, state }) {
    let s = '';
    const Kice = { ...K, layers: ICE_LAYERS, crack: { ...K.crack, style: 'rings' } };
    // loose things take the material they lie on
    const remat = (q, i) => {
      if (q.noShadow) return null;
      return onIce(q.x, q.z) ? G.piece({ x: q.x, z: q.z, size: q.size, seed: 900 + i, style: 'plate', top: '#d6e9ef', side: '#7fa9bb' }) : lump(G, q.x, q.z, q.size, 900 + i);
    };
    world.pieces = world.pieces.map(remat).filter(Boolean);
    const crackClip = (body) => { const id = G.newId(); return `<clipPath id="${id}"><path d="${icePath(G, cam)}"/></clipPath><g clip-path="url(#${id})">${body}</g>`; };

    if (state === 'scuffed') {
      // snow: two grooves ploughed to the blue beneath; ice: thin white scratches
      for (const [z, len, w] of [[-30, 190, 17], [34, 160, 14]]) {
        s += G.patch(cam, [[-290, 0, z], [-290 + len * 0.6, 0, z + w], [-290 + len, 0, z + 4], [-290 + len * 0.6, 0, z]], '#f8f6f1');
        s += G.patch(cam, [[-290, 0, z], [-290 + len * 0.6, 0, z], [-290 + len, 0, z + 4], [-290 + len * 0.55, 0, z - w]], '#a9c0d2');
      }
      for (let i = 0; i < 9; i++) {
        const x = -55 + (i % 3) * 30, z = -52 + i * 12, len = 150 + (i * 47) % 110;
        s += G.patch(cam, [[x, 0, z], [x + len * 0.6, 0, z + 6], [x + len, 0, z + 9], [x + len * 0.55, 0, z + 1]], i % 4 === 3 ? '#4f7f96' : '#e3f1f4');
      }
      return s;
    }
    if (state === 'broken') {
      const [c] = world.craters;
      s += crackClip(G.cracks(cam, Kice, { x: 0, z: 0, r: 320, width: G.RULES.crackW.broken, seed: 41, style: 'rings' }));
      const hole = { x: -232, z: 66, r: 78, depth: 80, seed: 6, sides: 40, rough: 0.05, profile: CUP, rim: 0.5 };
      s += powder(G, cam, hole, 610) + G.crater(cam, Kice, c, { water: null }) + snowHole(G, cam, K, hole);
      world.pieces = world.pieces.filter((q) => Math.hypot(q.x - hole.x, q.z - hole.z) > hole.r * 1.4);
      world.pieces.push(...lumps(G, hole, 63, 14), ...G.rimPieces(Kice, c));
      world.craters.splice(0);
    }
    if (state === 'wrecked') {
      const [old, main] = world.craters;
      // the older hole is in the snow: round, deep, soft. The new one is in the ice.
      const hole = { ...old, x: -288, z: 140, r: old.r * 0.92, depth: 128, sides: 44, rough: 0.05, profile: CUP, rim: 0.5, ledged: false, pieces: [] };
      s += crackClip(G.cracks(cam, Kice, { x: main.x, z: main.z, r: 500, width: G.RULES.crackW.wrecked, seed: 42, style: 'rings' }));
      s += powder(G, cam, hole, 620) + snowHole(G, cam, K, hole);
      s += G.crater(cam, Kice, main, { water: { depth: G.floorDepth(main) - 5, deep: DARK, shallow: '#24536e' } }) + floes(G, cam, main);
      world.pieces = world.pieces.filter((q) => Math.hypot(q.x - hole.x, q.z - hole.z) > hole.r * 1.4);
      world.pieces.push(...lumps(G, hole, 71).filter((q) => Math.hypot(q.x - main.x, (q.z - main.z) / 0.92) > main.r * 1.15), ...G.rimPieces(Kice, main));
      world.craters.splice(0);
    }
    return s;
  },
  back(G, cam, K, { x0, x1 }) {   // the shelf's edge and rock peaks standing through the ice, against the sky
    let s = '';
    for (const [x, w, h] of [[-3600, 1500, 330], [900, 1100, 250], [3900, 1800, 390]]) {
      const z = 6200;
      s += G.poly(cam, [[x, 0, z], [x + w * 0.42, h, z], [x + w * 0.55, h * 0.8, z], [x + w * 0.66, h * 0.9, z], [x + w, 0, z]], '#8a8478');
      s += G.poly(cam, [[x + w * 0.3, h * 0.71, z], [x + w * 0.42, h, z], [x + w * 0.55, h * 0.8, z], [x + w * 0.66, h * 0.9, z], [x + w * 0.74, h * 0.68, z], [x + w * 0.6, h * 0.6, z], [x + w * 0.47, h * 0.72, z]], '#f0eee8');
    }
    for (const [z, h, seed] of [[4600, 90, 3]]) {
      const r = G.rng(seed);
      for (let x = x0 - 300; x < x1;) {
        const w = 500 + r() * 900, hh = h * (0.6 + r() * 0.7), zz = z + (r() - 0.5) * 240;
        s += G.poly(cam, [[x, 0, zz], [x, hh, zz], [x + w * 0.45, hh * 1.1, zz], [x + w, hh * 0.8, zz], [x + w, 0, zz]], '#a9c4d4');
        s += G.poly(cam, [[x, hh * 0.72, zz], [x, hh, zz], [x + w * 0.45, hh * 1.1, zz], [x + w, hh * 0.8, zz], [x + w, hh * 0.56, zz]], '#eef0ee');
        x += w;
      }
    }
    return s;
  },
  cover(G, K, { x0, x1 }) {
    K.crack.style = 'rings';
    const r = G.rng(23), list = [];
    for (const [x, z, h] of [[-500, 400, 120], [-440, 430, 72], [640, 600, 140], [700, 570, 80], [-90, 850, 100], [1000, 250, 110], [-1100, 800, 150], [420, 1350, 130], [-820, -200, 70]]) list.push(spire(G, x, z, h));
    for (let i = 0; i < 26; i++) {
      const x = x0 * 0.55 + r() * (x1 - x0) * 0.55, z = -380 + r() * 1300, ice = onIce(x, z);
      const size = i % 7 === 0 ? 46 : 13 + r() * 16;
      list.push(ice ? G.piece({ x, z, size, seed: 40 + i, style: 'block', top: '#d6e9ef', side: '#7fa9bb' }) : lump(G, x, z, size, 40 + i));
    }
    return list;
  },
  cut(G, K, { X, Y, w, h, craters }) {
    const [a] = craters, umax = w / X(1), P = (pts) => G.path(pts.map(([u, d]) => [X(u), Y(d)]));
    const fill = (pts, tone, extra = '') => `<path d="${P(pts)}" fill="${tone}"${extra}/>`;
    const edge = (d) => { const r = G.rng(d + 3), pts = []; for (let u = -20; u <= umax + 100; u += 48 + r() * 48) pts.push([u, d === 0 ? 0 : d + (r() - 0.5) * (d > 60 && d < 170 ? 3 : 9)]); return pts; };
    const depths = [0, 24, 62, 70, 82, 96, 134, 142, 154, 240];
    // the drift: snow and packed snow over the left side, thinning out to nothing on the ice
    const drift = (f) => fill([[-20, 0], [530, 0], [490, 12], [470, 24], [420, 30], [386, 48], [330, 62], [230, 60], [140, 66], [-20, 61]], f(PACKED)) + fill([[-20, 0], [530, 0], [490, 12], [470, 24], [380, 27], [300, 22], [180, 26], [90, 21], [-20, 24]], f('#e6ebee'));
    const bands = (f) => depths.slice(0, -1).map((d, i) => fill([...edge(d), ...edge(depths[i + 1]).reverse()], f(G.layerTone({ layers: ICE_LAYERS }, d + 1)))).join('') + drift(f);
    let s = `<rect width="${w}" height="${h}" fill="${K.sky.horizon}"/>` + bands((t) => t);
    const snow = { cx: 280, r: 150, depth: 116, pro: CUP }, ice = { cx: 665, r: 155, depth: 176, pro: PLATED };
    const prof = (c) => [...c.pro.slice(0, -1).map(([u, v]) => [c.cx - c.r * u, c.depth * v]), ...c.pro.slice(0, -1).map(([u, v]) => [c.cx + c.r * u, c.depth * v]).reverse()];
    for (const c of [snow, ice]) {
      const id = G.newId(), p = prof(c);
      s += `<clipPath id="${id}"><path d="${P(p)}"/></clipPath>` + fill(p, K.sky.horizon) + `<g clip-path="url(#${id})">`;
      const cols = c === snow ? [[-1, -0.55, COOL, 0.56], [-0.55, 0.3, COOL, 0.32], [0.3, 1.05, COOL, 0.08]] : [[-1, -0.58, G.RULES.shadeTo, 0.4], [-0.58, -0.2, G.RULES.shadeTo, 0.26], [-0.2, 0.26, G.RULES.shadeTo, 0.12], [0.26, 0.64, G.RULES.shadeTo, 0.04], [0.64, 1.05, G.RULES.litTo, 0.14]];
      for (const [from, to, tone, t] of cols) {
        const cc = G.newId();
        s += `<clipPath id="${cc}"><rect x="${X(c.cx + from * c.r)}" y="${Y(0) - 2}" width="${X((to - from) * c.r) + 1}" height="${h}"/></clipPath><g clip-path="url(#${cc})">${bands((q) => G.mix(q, tone, t))}</g>`;
      }
      if (c === ice) {
        // the ledges catch the light; dark water stands in the bottom with plates afloat
        for (const [u, d] of [[0.95, 30], [0.73, 123.2]]) s += fill([[c.cx - c.r * u, d - 6], [c.cx + c.r * u, d - 6], [c.cx + c.r * (u - 0.14), d + 2], [c.cx - c.r * (u - 0.14), d + 2]], '#d6e9ef');
        s += fill([[c.cx - c.r, 152], [c.cx + c.r, 152], [c.cx + c.r, 200], [c.cx - c.r, 200]], DARK) + fill([[c.cx - c.r, 152], [c.cx + c.r, 152], [c.cx + c.r, 156], [c.cx - c.r, 156]], '#5f97ae');
        for (const [u, len] of [[-52, 46], [20, 28], [58, 18]]) s += fill([[c.cx + u, 154], [c.cx + u + 5, 146], [c.cx + u + len - 4, 147], [c.cx + u + len, 154]], '#d6e9ef', ` stroke="${G.throat('#7fa9bb')}" stroke-width="1.4"`);
      }
      s += `</g>`;
    }
    // rims: a soft mound of thrown snow; thin plates of ice tipped outward
    for (const side of [-1, 1]) {
      const e = snow.cx + side * snow.r;
      s += fill([[e, 0], [e, -8], [e + side * 8, -15], [e + side * 22, -12], [e + side * 46, 0]], '#f7f5ef', ` stroke="${G.INK}" stroke-width="1.8" stroke-linejoin="round"`);
      const f = ice.cx + side * ice.r;
      s += fill([[f - side * 2, -13], [f + side * 4, -18], [f + side * 30, -2], [f + side * 24, 1]], '#d6e9ef', ` stroke="${G.throat('#7fa9bb')}" stroke-width="1.8" stroke-linejoin="round"`);
    }
    const surf = [[-5, 0], ...prof(snow), ...prof(ice), [umax + 5, 0]];
    s += `<path d="M ${surf.map(([u, d]) => `${X(u).toFixed(1)} ${Y(d).toFixed(1)}`).join(' L ')}" fill="none" stroke="${G.INK}" stroke-width="2.4" stroke-linejoin="round"/>`;
    // powder lumps by the snow hole and in its bottom; plates lying by the ice hole
    for (const [u, len] of [[92, 22], [452, 18], [474, 10], [262, 26], [296, 14]]) { const d = u > 200 && u < 350 ? snow.depth : 0; s += fill([[u - len / 2, d], [u - len * 0.3, d - len * 0.38], [u + len * 0.1, d - len * 0.48], [u + len / 2, d]], '#f7f5ef', ` stroke="${G.throat('#b4c6d5')}" stroke-width="1.6" stroke-linejoin="round"`); }
    for (const [u, len] of [[496, 30], [850, 26], [878, 14]]) s += fill([[u - len / 2, 0], [u - len * 0.4, -5], [u + len * 0.46, -7], [u + len / 2, 0]], '#d6e9ef', ` stroke="${G.throat('#7fa9bb')}" stroke-width="1.6" stroke-linejoin="round"`);
    // the stand-in figure and the labels are placed by the renderer after this
    a.r = (a.cx - 46 - 26) / 1.3;
    K.layers = CUTLABELS;
    return s;
  },
  rules: [
    'Ice cracks in 11 spokes with two rings, width 3 / 8 / 16 units. Snow does not crack.',
    'Ice hole: nine straight sides, two ledges, rim of thin plates tipped out (rim 0.4). Dark water below.',
    'Snow hole: round and deep, soft rim 0.5, a ring of powder with white lumps lying flat.',
    'Pieces: thin ice plates and rounded powder lumps, three sizes, by what they lie on.',
    'Beds level by height; snow here is drifted 62 deep. One blue-grey dust band at 82–96.',
    'Shade on snow is blue, so white on white keeps an edge. Walls and floor stay at L 20 or more.',
  ],
};
