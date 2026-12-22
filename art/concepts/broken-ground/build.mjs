// node build.mjs <kind> [out-dir]  ->  <kind>.svg and <kind>.html (the html is only for taking a picture).
// Every sheet is laid out here, so all nine share one style; a kind file holds only its data and small hooks.
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import * as G from './lib.mjs';
const { BH, INK, RULES, mix, L, dE, rng, newId } = G;

const here = dirname(fileURLToPath(import.meta.url));
const id = process.argv[2];
const K = (await import(pathToFileURL(join(here, 'kinds', `${id}.mjs`)).href)).default;
const out = process.argv[3] || here;
const W = 1800, H = 1440;

const mult = (k) => K.crater?.[k] ?? 1;
const soot = (base) => mix(base, '#2a2630', 0.35);
const shape = () => Object.fromEntries(['sides', 'rough', 'profile', 'ledged', 'ledgesAt', 'rim'].filter((k) => K.crater?.[k] !== undefined).map((k) => [k, K.crater[k]]));

// ---------- what lies on the planet at the impact point, by state: the same for every camera ----------
function world(state) {
  const P = K.piece, w = { pieces: [], craters: [], cracks: [], marks: [], clear: 0 };
  const pieces = (o) => G.scatter({ style: P.style, top: P.top, side: P.side, ...o });
  const second = (o) => (P.style2 ? G.scatter({ style: P.style2, top: P.top2 || P.side, side: P.side2 || P.side, ...o }) : []);
  if (state === 'scuffed') {
    w.marks.push({ pts: G.blotch(0, 0, 90, 55, 11, 11, 0.6), tone: mix(K.surface.base, RULES.shadeTo, 0.16) });
    for (const [i, dz] of [-28, 4, 34].entries()) w.marks.push({ pts: G.blotch(70 + i * 22, dz, 130 - i * 18, 7, 20 + i, 10, 0.25), tone: mix(K.scuffTone || K.surface.base, RULES.shadeTo, 0.26) });
    for (let i = 0; i < 4; i++) w.cracks.push({ short: [-60 + i * 36, -40 + (i % 2) * 70, 60 + i * 8, 0.6 + i * 1.5, RULES.crackW.scuffed, 30 + i] });
    w.pieces.push(...pieces({ x: 40, z: 0, r0: 30, r1: 170, n: 9, max: RULES.slabMax.scuffed, seed: 5 }));
  }
  if (state === 'broken') {
    w.cracks.push({ x: 0, z: 0, r: 300 * mult('cracks'), width: RULES.crackW.broken, seed: 41 });
    w.craters.push({ x: 0, z: 0, r: 120 * mult('radius'), depth: 46 * mult('depth'), steep: mult('steep'), seed: 3, ...shape(), ...(K.crater?.shallow || {}) });
    w.pieces.push(...pieces({ x: 0, z: 0, r0: 130 * mult('radius'), r1: 260 * mult('radius'), n: 14, max: RULES.slabMax.broken, seed: 8 }), ...second({ x: 0, z: 0, r0: 120, r1: 300, n: 8, max: 0.35, seed: 9 }));
    w.clear = 150 * mult('radius');
  }
  if (state === 'wrecked') {
    w.cracks.push({ x: 40, z: 20, r: 520 * mult('cracks'), width: RULES.crackW.wrecked, seed: 42 }, { x: -260, z: 90, r: 230 * mult('cracks'), width: RULES.crackW.broken, seed: 43 });
    for (const [x, z, rx, rz, s] of [[-300, -90, 110, 60, 1], [300, 130, 150, 80, 2], [270, -110, 90, 55, 3]]) w.marks.push({ pts: G.blotch(x, z, rx, rz, 60 + s, 12, 0.7), tone: soot(K.surface.base) }, { pts: G.blotch(x + 8, z, rx * 0.55, rz * 0.55, 70 + s, 10, 0.7), tone: soot(soot(K.surface.base)) });
    w.craters.push({ x: -262, z: 100, r: 128 * mult('radius'), depth: 140 * mult('depth'), steep: mult('steep'), seed: 6, ...shape(), rim: mult('rim') * 0.55 });
    w.craters.push({ x: 40, z: 10, r: 215 * mult('radius'), depth: 180 * mult('depth'), steep: mult('steep'), seed: 4, ...shape(), pieces: pieces({ x: 40, z: 30, r0: 0, r1: 80, n: 7, max: 0.6, seed: 14 }).map((q) => ({ ...q })) });
    const main = w.craters[1];
    main.noRimIn = [w.craters[0]];   // no rim inside the older bowl
    w.craters[0].noRimIn = [{ ...main, noRimIn: undefined }];   // and the new hole takes the old rim where they meet
    main.pieces.forEach((q) => { const drop = G.floorDepth(main); q.y = -drop; q.base = q.base.map((p) => [p[0], -drop, p[2]]); q.top = q.top.map((p) => [p[0], p[1] - drop, p[2]]); });
    w.pieces.push(...pieces({ x: 40, z: 10, r0: 235 * mult('radius'), r1: 450 * mult('radius'), n: 30, max: RULES.slabMax.wrecked, seed: 15 }), ...second({ x: 40, z: 10, r0: 220, r1: 520, n: 18, max: 0.5, seed: 16 }));
    w.clear = 420 * mult('radius');
  }
  // blocks that have fallen and stopped on the ledges
  for (const c of w.craters) {
    const pro = G.profileOf(c), r = rng(c.seed * 131);
    for (let k = 1; k < pro.length - 1; k++) {
      const [u0, d0] = pro[k - 1], [u1, d1] = pro[k];
      if (!c.ledged || Math.abs(d1 - d0) > 1) continue;
      for (let j = 0; j < 5; j++) {
        const a = Math.PI * (0.12 + 0.76 * r()), u = (u0 + u1) / 2, size = Math.max(14, (u0 - u1) * c.r * (0.45 + r() * 0.5));
        const q = G.piece({ x: c.x + Math.cos(a) * c.r * u, z: c.z + Math.sin(a) * c.r * u * 0.92, size, seed: c.seed * 71 + k * 13 + j, style: 'block', top: P.top, side: P.side });
        q.y = -d0; q.base = q.base.map((p) => [p[0], -d0, p[2]]); q.top = q.top.map((p) => [p[0], p[1] - d0, p[2]]);
        (c.pieces = c.pieces || []).push(q);
      }
    }
    w.pieces.push(...G.rimPieces(K, c));
  }
  // nothing loose hangs over a hole
  w.pieces = w.pieces.filter((q) => w.craters.every((c) => Math.hypot(q.x - c.x, (q.z - c.z) / 0.92) > c.r * (q.noShadow ? 0.98 : 1.3 + q.size / c.r * 0.4)));
  return w;
}

function scene(cam, state, { x0, x1, z0, z1, cell, figures = [], haze = true }) {
  const w = world(state);
  let s = `<rect width="${cam.w}" height="${cam.h}" fill="${K.sky.horizon}"/><rect width="${cam.w}" height="${Math.max(0, cam.h * 0.12)}" fill="${K.sky.top}"/>`;
  s += G.surface(cam, K, { x0, x1, z0, z1, cell });
  const ctx = { x0, x1, z0, z1, state, world: w, cell };
  if (K.paint) s += K.paint(G, cam, K, ctx);
  for (const m of w.marks) s += G.patch(cam, m.pts, m.tone);
  for (const c of w.cracks) s += c.short ? (K.crack.style === 'none' ? '' : G.shortCrack(cam, K, ...c.short)) : G.cracks(cam, K, c);
  if (K.ground) s += K.ground(G, cam, K, ctx);
  for (const c of w.craters) s += G.crater(cam, K, c, { water: K.water ? { ...K.water, depth: Math.min(K.water.depth, c.depth * 0.6) } : null });
  if (K.after) s += K.after(G, cam, K, ctx);
  // far haze in flat steps
  if (haze) for (const [from, t] of [[900, 0.12], [2200, 0.16]]) if (z1 > from) s += `<g fill-opacity="${t}">${G.poly(cam, [[x0, 0, from], [x1, 0, from], [x1, 0, z1], [x0, 0, z1]], K.sky.horizon, ' stroke="none"')}</g>`;
  if (K.back) s += K.back(G, cam, K, ctx);
  const cov = K.cover ? K.cover(G, K, ctx).filter((q) => !w.clear || Math.hypot(q.x - (state === 'wrecked' ? 40 : 0), q.z) > w.clear) : [];
  s += G.sorted(cam, [...cov, ...w.pieces, ...figures]);
  return s;
}
const panel = (x, y, w, h, body) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${body}</svg><rect x="${x}" y="${y}" width="${w}" height="${h}" fill="none" stroke="#2a2d35" stroke-width="2"/>`;
const T = G.text;
const T2 = (x, y, str, size, bold) => G.text(x, y, str, size, { bold });

// ---------- the tones that cover large areas once wrecked, and the four colour stand-ins against them ----------
const big = { r: 215, depth: 180 * mult('depth'), steep: mult('steep'), ...shape() };
const D = G.floorDepth(big);
const floorTone = G.floorToneOf(K, big);
const dugTones = [...new Set([0, ...G.boundaries(K, D)].map((d) => G.layerTone(K, d + 1)))];
const ledgeTones = K.crater?.ledged ? (K.crater.ledgesAt || []).map((d) => mix(G.layerTone(K, d + 1), RULES.litTo, RULES.ledgeLit)) : [];
const bigTones = [...new Set([K.surface.base, floorTone, ...dugTones, ...ledgeTones, K.piece.top, ...(K.testTones || [])])];
// skin and pale hair against the light ledges and dug tones: the least difference, and against what
const headScore = G.HEADS.map(([name, c]) => { const worst = bigTones.map((t) => [dE(c, t), t]).sort((a, b) => a[0] - b[0])[0]; return { name, c, d: worst[0], t: worst[1] }; });
const score = G.FIGHTERS.map((F) => {
  const per = bigTones.map((t) => ({ t, main: dE(F.main, t), second: dE(F.second, t) }));
  return { F, best: Math.min(...per.map((p) => Math.max(p.main, p.second))), main: Math.min(...per.map((p) => p.main)) };
});

// ---------- cut-away: a section through a big and a small crater, so the layers line up ----------
function cutaway(w, h) {
  const k = K.cutScale || 1.25, sy = 170 - (1.25 - k) * 40, X = (u) => u * k, Y = (d) => sy + d * k, umax = w / k, dmax = (h - sy) / k;
  const craters = [{ cx: 290, r: 185 * mult('radius'), depth: Math.min(170 * mult('depth'), dmax - 12), steep: mult('steep'), ...shape() }, { cx: 645, r: 92 * mult('radius'), depth: 112 * mult('depth'), steep: mult('steep'), ...shape(), rim: mult('rim') * 0.55 }];
  const profile = (c) => {
    const pro = G.profileOf(c), jit = (i, side) => (i ? (G.hash(i, c.r | 0, side) - 0.5) * (c.ledged ? 4 : 8) : 0);
    const left = pro.slice(0, -1).map(([u, d], i) => [c.cx - c.r * u + jit(i, 1), d]);
    const right = pro.slice(0, -1).map(([u, d], i) => [c.cx + c.r * u + jit(i, 2), d]).reverse();
    return [...left, ...right];
  };
  const toPath = (pts) => G.path(pts.map(([u, d]) => [X(u), Y(d)]));
  // boundary of a layer: straight segments 48 to 96 units long, stepping at most 6 units
  const edge = (d, seed, level) => { const r = rng(seed); const pts = []; for (let u = -20; u <= umax + 100; u += 48 + r() * 48) pts.push([u, d === 0 ? 0 : d + (r() - 0.5) * 12]); return pts; };
  const bands = [];
  let top = 0;
  for (const ly of K.layers) {
    const to = Math.min(ly.to, dmax + 20);
    if (ly.every) for (let d = top, i = 0; d < to; d += ly.every, i++) bands.push([d, Math.min(d + ly.every, to), ly.tones[i % ly.tones.length]]);
    else if (top < to) bands.push([top, to, ly.tones[0]]);
    top = ly.to;
    if (top >= dmax + 20) break;
  }
  const bandShape = ([a, b, tone], f) => `<path d="${toPath([...edge(a, Math.round(a) + 3), ...edge(b, Math.round(b) + 3).reverse()])}" fill="${f ? f(tone) : tone}"/>`;
  let s = `<rect width="${w}" height="${h}" fill="${K.sky.horizon}"/>`;
  s += bands.map((b) => bandShape(b)).join('');
  for (const c of craters) {
    const clip = newId(), p = profile(c);
    s += `<clipPath id="${clip}"><path d="${toPath(p)}"/></clipPath><path d="${toPath(p)}" fill="${K.sky.horizon}"/><g clip-path="url(#${clip})">`;
    // the far wall behind the cut, in upright facets: left side turned from the light, right side toward it
    const cols = [[-1, -0.62, RULES.shadeTo, 0.42], [-0.62, -0.22, RULES.shadeTo, 0.3], [-0.22, 0.24, RULES.shadeTo, 0.14], [0.24, 0.66, RULES.shadeTo, 0.04], [0.66, 1.1, RULES.litTo, 0.12]];
    for (const [a, b, to, t] of cols) {
      const cc = newId();
      s += `<clipPath id="${cc}"><rect x="${X(c.cx + a * c.r * 1.05)}" y="${Y(0) - 2}" width="${X((b - a) * c.r * 1.05) + 1}" height="${h}"/></clipPath><g clip-path="url(#${cc})">${bands.map((bd) => bandShape(bd, (tone) => G.floorL(mix(tone, to, t), RULES.minDugL))).join('')}</g>`;
    }
    const fd = G.floorDepth(c), pro = G.profileOf(c), fr = c.r * Math.max(0.22, pro[pro.length - 2][0]);
    const fTone = G.floorToneOf(K, c);
    // each ledge's top catches the light all the way across
    if (c.ledged) for (let k = 1; k < pro.length - 1; k++) { const [u0, d0] = pro[k - 1], [u1, d1] = pro[k]; if (Math.abs(d1 - d0) < 1 && u1 > 0) s += `<path d="${toPath([[c.cx - c.r * u0, d0 - 7], [c.cx + c.r * u0, d0 - 7], [c.cx + c.r * u1, d0 + 3], [c.cx - c.r * u1, d0 + 3]])}" fill="${mix(G.layerTone(K, d0 + 1), RULES.litTo, RULES.ledgeLit)}"/>`; }
    s += `<path d="${toPath([[c.cx - fr * 1.1, fd], [c.cx - fr * 0.6, fd - c.depth * 0.13], [c.cx + fr * 0.6, fd - c.depth * 0.12], [c.cx + fr * 1.1, fd]])}" fill="${fTone}"/>`;
    if (K.water) { const wd = Math.min(K.water.depth, c.depth * 0.6); s += `<rect x="0" y="${Y(wd)}" width="${w}" height="${h}" fill="${K.water.deep}"/><rect x="0" y="${Y(wd)}" width="${w}" height="${5}" fill="${K.water.shallow}"/>`; }
    s += `</g>`;
  }
  // the raised rim in section: thrown-up ground lying on the old surface
  const humps = [];
  for (const [n, c] of craters.entries()) for (const side of [-1, 1]) {
    const h = G.rimHeight(c), e = c.cx + side * c.r, o = c.cx + side * c.r * 1.3;
    if (h <= 0) continue;
    humps.push({ side, n, e, o, h });
    s += `<path d="${toPath([[e, 0], [e - side * 2, -h], [e + side * c.r * 0.07, -h * 0.82], [o, 0]])}" fill="${K.rim?.tone || K.layers[0].tones[0]}" stroke="${INK}" stroke-width="2" stroke-linejoin="round"/>`;
  }
  // the cut face and the old surface, one dark line
  const surf = [[-5, 0], ...craters.flatMap(profile), [umax + 5, 0]];
  s += `<path d="M ${surf.map(([u, d]) => `${(X(u)).toFixed(1)} ${Y(d).toFixed(1)}`).join(' L ')}" fill="none" stroke="${INK}" stroke-width="2.4" stroke-linejoin="round"/>`;
  // loose pieces on the floors and by the lips: lying on the ground, seen from the side
  const slab = (u, d, len, th, seed) => { const r = rng(seed); return `<path d="${toPath([[u - len / 2, d], [u - len * 0.38, d - th * (0.8 + r() * 0.4)], [u + len * 0.3, d - th * (0.9 + r() * 0.5)], [u + len / 2, d]])}" fill="${K.piece.top}" stroke="${G.throat(K.piece.side)}" stroke-width="2" stroke-linejoin="round"/>`; };
  const [a, b] = craters;
  s += slab(a.cx - 30, a.depth * 0.9, 52, 18, 1) + slab(a.cx + 24, a.depth * 0.9, 30, 14, 2) + slab(b.cx + 4, b.depth * 0.9, 20, 9, 3) + slab(a.cx + a.r * 1.3 + 18, 0, 34, 13, 4) + slab(a.cx + a.r * 1.3 + 48, 0, 18, 8, 5) + slab(a.cx - a.r * 1.3 - 14, 0, 20, 9, 6);
  if (K.cut) s += K.cut(G, K, { X, Y, w, h, craters });
  s += G.figure(X(Math.max(44, a.cx - a.r * 1.3 - 46)), Y(0), BH * k, G.FIGHTERS[0]);
  // labels down the right side
  let t0 = 0, lastY = -99;
  for (const ly of K.layers) {
    if (t0 >= dmax - 8) break;
    const to = Math.min(ly.to, dmax), mid = (t0 + to) / 2, lab = `${ly.label}  ${t0}${ly.to < 9000 ? `–${ly.to}` : '+'} u`;
    if (Y(mid) - lastY < 23 && !ly.key) { t0 = ly.to; continue; }
    lastY = Y(mid);
    s += `<rect x="${w - 250}" y="${Y(mid) - 11}" width="240" height="22" rx="3" fill="#f2efe8"/>` + T(w - 242, Y(mid) + 5, lab, 14);
    t0 = ly.to;
  }
  s += T(12, 26, 'Cut-away: the wall shows what lies under that spot, and two craters line up', 18, { bold: true });
  s += T(12, 48, K.cutNote, 15) ;
  return s;
}

// ---------- the picture every stream aims at first: the big hole beside the older one, close and from high above ----------
if (process.argv[4] === 'first') {
  const view = (y, h, o, span, figs) => { const cam = G.camera({ w: 1776, h, ...o }); return panel(12, y, 1776, h, scene(cam, 'wrecked', { ...span, figures: figs })); };
  let p = `<rect width="1800" height="1830" fill="#e2e0da"/>` + T(14, 40, `${K.title}: a big crater beside an older one`, 32, { bold: true }) + T(14, 70, K.firstLine || K.breaks, 18);
  p += view(86, 1060, { span: 800, deg: 36, at: [-70, -70, 30], dist: 1150, cy: 0.52 }, { x0: -2400, x1: 2400, z0: -800, z1: 3600 }, [G.standIn(-300, -150, G.FIGHTERS[0])]);
  p += T(14, 1180, 'The same spot from high above', 22, { bold: true });
  p += view(1194, 624, { span: 3400, deg: 54, at: [-40, 0, 30], dist: 3400, cy: 0.5 }, { x0: -5000, x1: 5000, z0: -1900, z1: 6000, cell: (K.surface.cellW || 60) * 2 }, [G.standIn(-300, -150, G.FIGHTERS[0])]);
  const d = `<svg xmlns="http://www.w3.org/2000/svg" width="1800" height="1830" viewBox="0 0 1800 1830">${p}</svg>`;
  writeFileSync(join(out, `${id}-first.svg`), d);
  if (out !== here) writeFileSync(join(out, `${id}-first.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0">${d}</body>`);
  console.log(`${id}-first: ${(d.length / 1024).toFixed(0)} kB`);
  process.exit(0);
}

// ---------- a skid trench, and the game's own wide, shallow crater ----------
function panelled(name, w, h, body) {
  const d = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><rect width="${w}" height="${h}" fill="#e2e0da"/>${body}</svg>`;
  writeFileSync(join(out, `${name}.svg`), d);
  if (out !== here) writeFileSync(join(out, `${name}.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0">${d}</body>`);
  console.log(`${name}: ${(d.length / 1024).toFixed(0)} kB`);
  process.exit(0);
}
function ground(cam, { x0, x1, z0, z1, cell }) {
  let s = `<rect width="${cam.w}" height="${cam.h}" fill="${K.sky.horizon}"/>` + G.surface(cam, K, { x0, x1, z0, z1, cell });
  if (K.paint) s += K.paint(G, cam, K, { x0, x1, z0, z1, state: 'trench', world: { craters: [], cracks: [], marks: [], pieces: [] }, cell });
  return s;
}
const coverFor = (span, clear) => (K.cover ? K.cover(G, K, { ...span, state: 'trench', world: { craters: [] } }) : []).filter(clear);
if (process.argv[4] === 'trench') {
  const T = { x0: -560, x1: 330, z: 0, skew: 40, half: 120 * mult('radius'), depth: 165 * mult('depth'), rim: mult('rim') || 0.6, ...(K.trench || {}) };
  const span = { x0: -3200, x1: 3200, z0: -900, z1: 3600 };
  const view = (y, h, o, cell, fig) => {
    const cam = G.camera({ w: 1776, h, ...o });
    let b = ground(cam, { ...span, cell }) + G.trenchMarks(cam, K, T);
    if (K.crack.style !== 'none') for (const [t, side] of [[0.5, -1], [0.66, 1], [0.8, -1], [0.88, 1]]) { const q = G.trenchAt(T, t); b += G.shortCrack(cam, K, q.x, q.z + side * q.half * 1.1, 130, side * 0.8, G.RULES.crackW.broken, 400 + t * 100 | 0); }
    b += G.trench(cam, K, T);
    b += G.sorted(cam, [...coverFor(span, (q) => Math.abs(q.z - T.z) > T.half * 2 || q.x < T.x0 - 250 || q.x > T.x1 + 520)]);
    b += G.sorted(cam, [...G.trenchPieces(K, T), ...fig]);
    return panel(12, y, 1776, h, b);
  };
  let p = T2(14, 40, `${K.title}: where a skidding body stopped`, 32, true) + T2(14, 70, K.trenchLine || 'He came in low from the left: a scrape, then a deepening cut with a raised edge, then the heap and the fan where he stopped.', 18);
  p += view(86, 760, { span: 1340, deg: 40, at: [-40, -60, 20], dist: 1800, cy: 0.52 }, undefined, [G.standIn(-570, -190, G.FIGHTERS[0])]);
  p += T2(14, 880, 'From high above: the way he travelled still reads', 22, true);
  p += view(894, 560, { span: 3000, deg: 58, at: [20, 0, 20], dist: 3000, cy: 0.5 }, (K.surface.cellW || 60) * 2, [G.standIn(-570, -190, G.FIGHTERS[0])]);
  panelled(`${id}-trench`, 1800, 1466, p);
}
if (process.argv[4] === 'wide') {   // Game Design's true shape at the top form: 13 body heights in radius, 2.6 deep
  const c = { x: 0, z: 200, r: 13 * BH, depth: 2.6 * BH, steep: mult('steep'), seed: 4, ...shape(), sides: 26 };
  const cam = G.camera({ w: 1176, h: 560, span: 2500, deg: 30, at: [0, -60, 100], dist: 2900, cy: 0.52 });
  const span = { x0: -5200, x1: 5200, z0: -1900, z1: 6500, cell: (K.surface.cellW || 60) * 2 };
  c.pieces = G.scatter({ x: 0, z: 200, r0: 0, r1: c.r * 0.35, n: 12, max: 0.9, seed: 61, style: K.piece.style, top: K.piece.top, side: K.piece.side });
  c.pieces.forEach((q) => { const d = G.floorDepth(c); q.y = -d; q.base = q.base.map((v) => [v[0], -d, v[2]]); q.top = q.top.map((v) => [v[0], v[1] - d, v[2]]); });
  let b = ground(cam, span) + G.cracks(cam, K, { x: 0, z: 200, r: c.r * 1.7, width: G.RULES.crackW.wrecked, seed: 42 }) + G.crater(cam, K, c);
  b += G.sorted(cam, [...G.rimPieces(K, c), ...G.scatter({ x: 0, z: 200, r0: c.r * 1.3, r1: c.r * 1.8, n: 34, max: 1.1, seed: 62, style: K.piece.style, top: K.piece.top, side: K.piece.side }), G.standIn(-c.r - 110, 0, G.FIGHTERS[0])]);
  panelled(`${id}-wide`, 1200, 660, T2(14, 36, `${K.title}: the game’s own crater shape at the top form`, 24, true) + T2(14, 62, '13 body heights in radius, 2.6 deep, with the same beds at the same heights. The figure at the left is one body tall.', 16) + panel(12, 80, 1176, 560, b));
}

// ---------- the sheet ----------
let svg = `<rect width="${W}" height="${H}" fill="#e2e0da"/>` + T(14, 40, K.title, 32, { bold: true }) + T(14, 68, K.line, 17) + T(14, 90, K.breaks, 17);

const states = [['healthy', 'Healthy'], ['scuffed', 'Scuffed'], ['broken', 'Broken'], ['wrecked', 'Wrecked']];
states.forEach(([st, label], i) => {
  const x = 12 + i * 446, y = 104, w = 438, h = 340;
  const cam = G.camera({ w, h, span: 740, deg: 31, at: [-20, 0, 30], dist: 1000, cy: 0.56 });
  svg += panel(x, y, w, h, scene(cam, st, { x0: -1900, x1: 1900, z0: -520, z1: 2600, figures: [G.standIn(-270, -80, G.FIGHTERS[0])] }));
  svg += T(x + 4, y + h + 24, `${label}`, 20, { bold: true }) + T(x + 96, y + h + 24, K.states[st], 15);
});

svg += panel(12, 484, 1106, 384, cutaway(1106, 384));

// colour test
{
  const w = 662, h = 384;
  const cam = G.camera({ w, h: 250, span: 800, deg: 30, at: [20, 0, 20], dist: 1000, cy: 0.55 });
  const figs = [G.standIn(-205, -175, G.FIGHTERS[0]), G.standIn(-20, 105, G.FIGHTERS[1], -D), G.standIn(175, -165, G.FIGHTERS[2]), G.standIn(110, 120, G.FIGHTERS[3], -D)];
  let b = `<rect width="${w}" height="${h}" fill="#f2efe8"/>` + `<svg width="${w}" height="250">${scene(cam, 'wrecked', { x0: -1200, x1: 1200, z0: -500, z1: 2000, figures: figs })}</svg>`;
  b += T(10, 270, 'Colour test (plain stand-ins). Least difference from any wrecked tone; 15 passes.', 14, { bold: true });
  score.forEach((q, i) => {
    const x = 10 + i * 164;
    b += `<rect x="${x}" y="282" width="20" height="20" fill="${q.F.main}" stroke="${INK}"/><rect x="${x + 20}" y="282" width="20" height="20" fill="${q.F.second}" stroke="${INK}"/>` + T(x + 48, 298, q.F.id, 15, { bold: true });
    b += T(x, 322, `figure ${q.best.toFixed(0)} ${q.best >= 15 ? 'passes' : 'FAILS'}`, 15, { bold: q.best < 15 }) + T(x, 342, `main colour alone ${q.main.toFixed(0)}`, 13);
  });
  b += T(10, 364, 'Skin and pale hair, least difference:', 12, { bold: true });
  headScore.forEach((q, i) => { const x = 10 + i * 130; b += `<rect x="${x}" y="370" width="11" height="11" fill="${q.c}" stroke="${INK}"/>` + T(x + 15, 380, `${q.name} ${q.d.toFixed(0)}`, 12); });
  svg += panel(1126, 484, w, h, b);
}

svg += T(14, 898, 'The same wrecked spot from three distances: nothing changes shape, small things drop out by size', 18, { bold: true });
[['Close: standing at the lip', { span: 430, deg: 20, at: [-90, -40, -40], dist: 560, cy: 0.5, ...(K.closeView || {}) }, 0], ['Fight distance', { span: 1500, deg: 17, at: [20, 0, 60], dist: 1700, cy: 0.62 }, 0], ['High above', { span: 4200, deg: 44, at: [0, 0, 200], dist: 4600, cy: 0.52 }, 1]].forEach(([label, o, far], i) => {
  const x = 12 + i * 594, y = 908, w = 586, h = 340;
  const cam = G.camera({ w, h, ...o });
  const span = far ? { x0: -7000, x1: 7000, z0: -2600, z1: 9000, cell: (K.surface.cellW || 60) * 4 } : { x0: -2400, x1: 2400, z0: -700, z1: 3400 };
  svg += panel(x, y, w, h, scene(cam, 'wrecked', { ...span, figures: [G.standIn(i ? -300 : -225, i ? -70 : -60, G.FIGHTERS[i === 1 ? 1 : 0])] }));
  svg += T(x + 4, y + h + 22, label, 16, { bold: true });
});

// tones and rules
{
  const y = 1292;
  const sw = [['surface', K.surface.base], ...K.surface.patches.map(([c], i) => [`patch ${i + 1}`, c]), ...K.layers.flatMap((ly) => ly.tones.map((c, i) => [ly.tones.length > 1 ? `${ly.label} ${'ABC'[i]}` : ly.label, c])), ['floor', floorTone]];
  if (K.crack.style !== 'none') { const t = G.crackTones(K); sw.push(['throat', t.throat], ['lip', t.lip]); }
  sw.push(['piece top', K.piece.top], ['piece side', K.piece.side]);
  svg += T(14, y, 'Tones', 18, { bold: true });
  sw.slice(0, 18).forEach(([n, c], i) => { const x = 14 + (i % 9) * 100, yy = y + 12 + Math.floor(i / 9) * 68; svg += `<rect x="${x}" y="${yy}" width="92" height="30" fill="${c}" stroke="${INK}"/>` + T(x, yy + 45, n.slice(0, 15), 12) + T(x, yy + 60, `${c}  L ${L(c).toFixed(0)}`, 12); });
  svg += T(934, y, 'This ground’s rules', 18, { bold: true });
  K.rules.forEach((r, i) => { svg += T(934, y + 26 + i * 22, r, 15); });
}

const doc = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${svg}</svg>`;
writeFileSync(join(out, `${id}.svg`), doc);
if (out !== here) writeFileSync(join(out, `${id}.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0">${doc}</body>`);
console.log(`${id}: ${(doc.length / 1024).toFixed(0)} kB, stand-ins ${score.map((q) => `${q.F.id} ${q.best.toFixed(0)}`).join(', ')}; heads ${headScore.map((q) => `${q.name} ${q.d.toFixed(0)}`).join(', ')}`);
