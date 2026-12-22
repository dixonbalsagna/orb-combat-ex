// Origin: a town built of the ground it stands on, before and after a tier 3 hit at the edge of a house (flat colours,
// hard edges; drawings only). Written by the Art Director session (Claude, claude-sonnet-5-6), 2026-12-22.
// Run through the fight-view renderer:  node fightview.mjs <out-dir> town   writes <out-dir>/town-<kind>.html (one capture each)
import * as G from './lib.mjs';
import { KINDS, pieces } from './rockkinds.mjs';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { inflateSync } from 'node:zlib';

const BH = G.BH, W = 900, H = 506, TALL = 14 * BH, CX = 1 * BH, TAN = 0.2679491924;
const SHADE = G.RULES.shadeTo, LIT = G.RULES.litTo, INKLINE = '#0a0d14';
export const dim = (c, t) => G.mix(c, SHADE, t), light = (c, t) => G.mix(c, LIT, t);
const f1 = (v) => v.toFixed(1);

// ---------- the houses: the same town in every panel, in body heights ----------
// x0..x1 along the fight, z0 the front wall behind the fighters' line, z1 the back; wall to the eaves, top the ridge
export const HOUSES = [
  { id: 'hit', x0: 2.6, x1: 8.0, z0: 4.2, z1: 8.4, wall: 3.2, top: 4.9, door: 6.9, seed: 3 },
  { id: 'left', x0: -9.8, x1: -4.8, z0: 6.4, z1: 10.4, wall: 3.0, top: 4.5, door: -8.6, seed: 5 },
  { id: 'mid', x0: -2.9, x1: 1.6, z0: 9.2, z1: 12.8, wall: 2.6, top: 4.0, door: 0.3, seed: 7 },
  { id: 'right', x0: 9.6, x1: 13.8, z0: 5.6, z1: 9.6, wall: 2.8, top: 4.3, door: 10.6, seed: 9 },
  { id: 'far1', x0: -13.4, x1: -9.0, z0: 16, z1: 20, wall: 3.0, top: 4.6, door: -10.4, seed: 11, far: true },
  { id: 'far2', x0: -6.6, x1: -1.8, z0: 18, z1: 22, wall: 3.4, top: 5.0, door: -4.6, seed: 13, far: true },
  { id: 'far3', x0: 3.4, x1: 7.6, z0: 17, z1: 21, wall: 2.8, top: 4.4, door: 6.2, seed: 15, far: true },
  { id: 'far4', x0: 10.6, x1: 15.6, z0: 19, z1: 23, wall: 3.2, top: 4.8, door: 12.2, seed: 17, far: true },
];
const HIT = HOUSES[0];

// ---------- the three planets ----------
// stone: walls laid from the beds under the town (rock-kinds.json tones only). today: the build's village looks (render/core/shapes.gd)
export const PLANETS = [
  { kind: 'folded', pile: true, title: 'A town on a folded range', roof: 'gable', beds: ['b', 'b', 'l', 'd', 'b'], course: [0.18, 0.3], block: [0.7, 1.3], stoneNote: 'Thin slabs in courses, the range’s own blue-grey. Slate-like roofs from the dark bed.',
    today: { name: 'today’s hill village', wall: '#a3a892', wall2: '#8a8f7a', shade: '#666b59', roof: '#c9a55a', trim: '#6f5a3c' },
    cover: { top: ['#4f6a39', '#5d7a42', '#4a3728'], rim: '#4a3728' }, lane: ['#4a3728', '#62492f'] },
  { kind: 'bed', pile: true, title: 'A town on an old sea bed', roof: 'slab', beds: ['b', 'l', 'm', 'b', 'b'], course: [0.34, 0.66], block: [1.1, 2.0], stoneNote: 'Big pale blocks, beds of uneven thickness, as the ground is. Flat stone-slab roofs.',
    today: { name: 'today’s harbour village', wall: '#eee6d6', wall2: '#ddd4c0', shade: '#a89f8a', roof: '#4c6f8e', trim: '#4c6f8e' },
    cover: { top: ['#8a8a5a', '#9a9a68', '#a89c72'], rim: '#a89c72' }, lane: ['#a89c72', '#b9ad84'] },
  { kind: 'river', pile: true, title: 'A town in desert beds', roof: 'flat', beds: ['p', 'p', 'p', 'p', 'p'], course: [0.42, 0.56], block: [0.7, 1.2], stoneNote: 'Square blocks from the cliffs’ pale bed, with one red and one dark course at the same height on every house.',
    today: { name: 'today’s workshop village', wall: '#b86a55', wall2: '#a5533f', shade: '#7a3d2f', roof: '#4a4a4f', trim: '#2f2a2a' },
    cover: { top: ['#d2aa66', '#dfbd7a', '#b98d56'], rim: '#b98d56' }, lane: ['#b98d56', '#c29659'] },
];

// one set of paints for a town: P.wall(i) the course colours, P.footing, P.roof, P.trim, P.inside, P.rubble
export function paints(planet, kind, local) {
  if (local) {
    const tone = { b: kind.base, l: G.mix(kind.base, kind.light, 0.55), d: G.mix(kind.base, kind.dark, 0.45), m: G.mix(kind.base, kind.dark, 0.2), p: kind.light };
    const P = { local, courses: planet.beds.map((k) => tone[k]), joint: G.mix(kind.base, kind.dark, 0.55), footing: kind.dark, roof: planet.roof === 'flat' ? kind.dark : G.mix(kind.dark, kind.base, 0.18), roofLit: G.mix(kind.base, kind.light, 0.7), trim: kind.light, lintel: kind.light, inside: dim(kind.dark, 0.35), broken: kind.light };
    // desert: walls of the pale bed, or the red fighter is lost on them; the red and dark beds are the two courses
    if (planet.kind === 'river') { P.band = { at: 1.55, light: kind.base, dark: kind.dark }; P.joint = G.mix(kind.light, kind.dark, 0.3); P.trim = P.lintel = kind.base; P.broken = G.mix(kind.light, LIT, 0.25); P.inside = dim(kind.dark, 0.3); }
    if (planet.kind === 'bed') { P.roof = kind.dark; P.roofLit = kind.light; P.inside = dim(kind.dark, 0.5); P.footing = G.mix(kind.dark, SHADE, 0.12); }
    return P;
  }
  const T = planet.today;
  return { local, courses: [T.wall, T.wall, T.wall], joint: null, footing: T.shade, roof: T.roof, roofLit: light(T.roof, 0.3), trim: T.trim, lintel: T.trim, inside: dim(T.shade, 0.45), broken: T.wall2 };
}

// the fallen house, where its stone would be lost: two clear steps from the beds behind it (darker, on these two)
const PILE = {
  river: (kind, pt) => ({ roof: dim(kind.dark, 0.55), timber: '#2e2118', inner: dim(kind.dark, 0.35) }),
  folded: (kind, pt) => ({ roof: dim(pt.local ? kind.dark : pt.roof, pt.local ? 0.3 : 0.55), timber: '#2e2118', inner: dim(kind.dark, 0.55) }),
  bed: (kind, pt) => ({ roof: pt.local ? G.mix(kind.dark, SHADE, 0.25) : dim(pt.roof, 0.1), timber: '#4a3728', inner: dim(kind.dark, 0.55) }),
};

// ---------- the camera of the panel (the same sums as render) ----------
export function lens(feet) {
  const D = TALL / 2 / TAN, k = H / 2 / TAN, ey = feet + TALL * (0.5 - 3.5 / 12);
  // x and y in body heights above the old street, z back from the fighters' line
  return (x, y, z = 0) => [W / 2 + (x * BH - CX) * k / (D + z * BH), H / 2 - (y * BH - ey) * k / (D + z * BH)];
}
export const poly = (P, pts, fill, extra = '') => `<path d="M ${pts.map((p) => { const q = P(...p); return f1(q[0]) + ' ' + f1(q[1]); }).join(' L ')} Z" fill="${fill}"${extra}/>`;
export const seg = (P, a, b, c, w) => { const A = P(...a), B = P(...b); return `<path d="M ${f1(A[0])} ${f1(A[1])} L ${f1(B[0])} ${f1(B[1])}" stroke="${c}" stroke-width="${w}" fill="none"/>`; };
export const edge = ` stroke="${INKLINE}" stroke-width="1.3" stroke-linejoin="round"`;

// the courses of a front wall between x0 and x1 (body heights), stopping at the eaves; left(y) is where the wall starts at height y
export function masonry(P, pl, pt, h, left, haze) {
  let s = '', y = 0.3, i = 0;
  const r = G.rng(h.seed * 31);
  while (y < h.wall - 0.02) {
    let t = pl.course[0] + r() * (pl.course[1] - pl.course[0]);
    if (pt.band) { if (y < pt.band.at && y + t > pt.band.at - 0.02) t = pt.band.at - y; if (Math.abs(y - pt.band.at) < 0.01) t = 0.34; if (Math.abs(y - pt.band.at - 0.34) < 0.01) t = 0.22; }
    const y1 = Math.min(h.wall, y + Math.max(0.1, t)), x0 = left(y);
    if (x0 < h.x1 - 0.05) {
      let c = pt.local ? pt.courses[i % pt.courses.length] : pt.courses[0];
      if (pt.band && Math.abs(y - pt.band.at) < 0.01) c = pt.band.light;
      if (pt.band && Math.abs(y - pt.band.at - 0.34) < 0.01) c = pt.band.dark;
      s += poly(P, [[x0, y, h.z0], [h.x1, y, h.z0], [h.x1, y1, h.z0], [x0, y1, h.z0]], haze(c));
      if (pt.joint) for (let x = h.x0 + r() * pl.block[1]; x < h.x1 - 0.1; x += pl.block[0] + r() * (pl.block[1] - pl.block[0])) if (x > x0 + 0.1) s += seg(P, [x, y, h.z0], [x, y1, h.z0], haze(pt.joint), 1);
      if (pt.joint) s += seg(P, [x0, y1, h.z0], [h.x1, y1, h.z0], haze(pt.joint), 0.8);
    }
    y = y1; i++;
  }
  return s;
}

export function windows(P, h, pt, left, haze) {
  let s = '';
  const bays = [h.x0 + (h.x1 - h.x0) * 0.2, h.x0 + (h.x1 - h.x0) * 0.5, h.x0 + (h.x1 - h.x0) * 0.8];
  for (const storey of [0.75, 2.05]) for (const x of bays) {
    if (storey < 1 && Math.abs(x - h.door) < 1.0) continue;
    if (storey + 0.75 > h.wall - 0.1 || x - 0.42 < left(storey) + 0.25) continue;
    s += poly(P, [[x - 0.42, storey - 0.1, h.z0], [x + 0.42, storey - 0.1, h.z0], [x + 0.42, storey + 0.78, h.z0], [x - 0.42, storey + 0.78, h.z0]], haze(pt.lintel));
    s += poly(P, [[x - 0.3, storey, h.z0], [x + 0.3, storey, h.z0], [x + 0.3, storey + 0.64, h.z0], [x - 0.3, storey + 0.64, h.z0]], haze('#2b2f38'));
  }
  if (h.door > left(0.3) + 0.5) {
    s += poly(P, [[h.door - 0.55, 0, h.z0], [h.door + 0.55, 0, h.z0], [h.door + 0.55, 1.55, h.z0], [h.door - 0.55, 1.55, h.z0]], haze(pt.lintel), edge);
    s += poly(P, [[h.door - 0.4, 0, h.z0], [h.door + 0.4, 0, h.z0], [h.door + 0.4, 1.4, h.z0], [h.door - 0.4, 1.4, h.z0]], haze('#2b2f38'));
  }
  return s;
}

// one whole house: the side that faces the camera, the front wall, its footing course and its roof
export function house(P, pl, pt, h, haze, left = () => h.x0, roofFrom = h.x0) {
  let s = '';
  const zm = (h.z0 + h.z1) / 2, sx = h.x0 * BH > (h.cx ?? CX) ? h.x0 : h.x1 * BH < (h.cx ?? CX) ? h.x1 : null;
  const broken = left(1) > h.x0 + 0.05;
  if (sx !== null && !(broken && sx === h.x0)) {
    const c = pt.courses[0], side = (sx === h.x0) !== !!h.flip ? light(c, 0.12) : dim(c, 0.3);
    const pts = [[sx, 0, h.z0], [sx, 0, h.z1], [sx, h.wall, h.z1]];
    if (pl.roof === 'gable') pts.push([sx, h.top, zm]);
    pts.push([sx, h.wall, h.z0]);
    s += poly(P, pts, haze(side), edge);
    if (pt.seams) for (let z = h.z0 + 0.55; z < h.z1 - 0.2; z += 0.55) s += seg(P, [sx, 0, z], [sx, h.wall, z], haze(pt.joint), 1);
  }
  const lowest = left(0.1);
  s += (pt.walls ?? masonry)(P, pl, pt, h, left, haze);
  s += windows(P, h, pt, left, haze);
  if (lowest < h.x1 - 0.1) {
    s += poly(P, [[Math.max(lowest, h.x0 - 0.12), 0, h.z0 - 0.12], [h.x1 + 0.12, 0, h.z0 - 0.12], [h.x1 + 0.12, 0.34, h.z0 - 0.12], [Math.max(lowest, h.x0 - 0.12), 0.34, h.z0 - 0.12]], haze(pt.footing), edge);
  }
  // the wall's own outline
  const outline = [[h.x1, 0, h.z0], [h.x1, h.wall, h.z0]];
  for (let y = h.wall; y >= 0; y -= 0.2) outline.push([left(y - 0.001 < 0 ? 0 : y - 0.001), y, h.z0]);
  s += `<path d="M ${outline.map((p) => { const q = P(...p); return f1(q[0]) + ' ' + f1(q[1]); }).join(' L ')}" fill="none" stroke="${INKLINE}" stroke-width="1.3" stroke-linejoin="round"/>`;
  // roof
  const rx = Math.max(h.x0 - 0.28, roofFrom), r1 = h.x1 + 0.28;
  if (pl.roof === 'gable') {
    const jag = roofFrom > h.x0 ? [[rx + 0.5, h.wall + 0.35, h.z0 + 0.45], [rx + 0.05, h.wall + 0.75, h.z0 + 0.9], [rx + 0.6, h.wall + 1.1, h.z0 + 1.4]] : [];
    s += poly(P, [[rx, h.wall - 0.08, h.z0 - 0.25], [r1, h.wall - 0.08, h.z0 - 0.25], [r1 - 0.1, h.top, zm], [rx + (jag.length ? 0.1 : 0.1), h.top, zm], ...jag.reverse()], haze(pt.roof), edge);
    for (let k = 1; k < 6; k++) { const t = k / 6, y = h.wall - 0.08 + (h.top - h.wall + 0.08) * t, z = h.z0 - 0.25 + (zm - h.z0 + 0.25) * t; s += seg(P, [rx + (roofFrom > h.x0 ? 0.55 : 0), y, z], [r1 - 0.1 * t, y, z], haze(pt.local ? dim(pt.roof, 0.3) : dim(pt.roof, 0.12)), 1.1); }
    s += seg(P, [rx, h.top, zm], [r1 - 0.1, h.top, zm], haze(pt.roofLit), 2.2);
  } else {
    const lip = pl.roof === 'slab' ? 0.5 : 0.34;
    s += poly(P, [[rx, h.wall, h.z0 - 0.2], [r1, h.wall, h.z0 - 0.2], [r1, h.wall + lip, h.z0 - 0.2], [rx, h.wall + lip, h.z0 - 0.2]], haze(pt.roof), edge);
    s += seg(P, [rx, h.wall + lip, h.z0 - 0.2], [r1, h.wall + lip, h.z0 - 0.2], haze(pt.roofLit), 2.4);
    if (pl.roof === 'slab' && r1 - rx > 3) s += poly(P, [[rx + 0.9, h.wall + lip, h.z0], [r1 - 0.9, h.wall + lip, h.z0], [r1 - 1.2, h.wall + lip + 0.5, h.z0 + 0.4], [rx + 1.2, h.wall + lip + 0.5, h.z0 + 0.4]], haze(pt.roof), edge);
    else if (pl.roof === 'flat' && h.seed % 3 !== 0) for (const x of [h.x0 + 0.7, h.x1 - 0.7]) if (x > roofFrom + 0.3) s += poly(P, [[x - 0.35, h.wall + lip, h.z0], [x + 0.35, h.wall + lip, h.z0], [x + 0.35, h.wall + lip + 0.45, h.z0], [x - 0.35, h.wall + lip + 0.45, h.z0]], haze(pt.roof), edge);
  }
  if (pt.crown) s += pt.crown(P, pt, h, haze, roofFrom);
  return s;
}

// the house at the edge of the hole: what stood on ground the hole took is gone; the rest stands, broken in blocks
function brokenHouse(P, pl, pt, edgeZ) {
  const h = HIT, none = (c) => c;
  // where the front wall ends at each height: the hole's edge along it, stepped back block by block going up
  let xb = h.x0;
  for (let x = h.x0; x <= h.x1; x += 0.05) if (edgeZ(x) > h.z0) xb = x + 0.05;
  const steps = [[0.7, 0.0], [1.25, 0.5], [1.8, 0.15], [2.4, 0.95], [2.85, 0.6], [Infinity, 1.25]];
  const left = (y) => Math.min(h.x1 - 0.2, xb + steps.find((s) => y < s[0])[1]);
  let s = '';
  // the back half still has ground under it: one room wall, seen through the torn front, and the floor between the storeys
  const zi = Math.min(h.z1 - 0.8, edgeZ(h.x0) + 0.15), xr = left(99) + 0.5, zm = (h.z0 + h.z1) / 2, gable = pl.roof === 'gable';
  const room = dim(pt.courses[0], 0.45);
  // the torn roof: nothing but the ridge beam and the rafters left, the sky between them
  if (gable) {
    const beam = (a, b) => seg(P, a, b, INKLINE, 6) + seg(P, a, b, pt.local ? '#4a3728' : pl.today.trim, 3.6);
    s += beam([h.x0 + 0.7, h.top - 0.3, zm], [xr + 0.2, h.top - 0.05, zm]);
    for (const [x, drop] of [[h.x0 + 0.9, 0.55], [h.x0 + 1.9, 0], [h.x0 + 2.9, 0]]) if (x < xr) s += beam([x, h.top - 0.2 - drop * 0.3, zm], [x - drop, h.wall + (drop ? 0.25 : 0), zi]);
  }
  const ragged = [[h.x0, 0, zi], [xr, 0, zi], [xr, h.wall, zi], [4.9, h.wall, zi], [4.6, h.wall - 0.35, zi], [3.7, h.wall - 0.35, zi], [3.5, h.wall, zi], [3.1, h.wall - 0.7, zi], [h.x0, h.wall - 0.7, zi]];
  s += poly(P, ragged, room, edge);
  s += poly(P, [[h.x0 + 1.0, 2.05, zi], [h.x0 + 1.6, 2.05, zi], [h.x0 + 1.6, 2.7, zi], [h.x0 + 1.0, 2.7, zi]], '#b9c8d6', edge);   // the sky through the far window
  // the torn end of the side wall: blocks left toothed
  for (let y = 0, i = 0; y < h.wall - 0.9; y += 0.36, i++) { const w = i % 2 ? 0.34 : 0.62; s += poly(P, [[h.x0, y, zi - 0.05], [h.x0 + w, y, zi - 0.05], [h.x0 + w, y + 0.36, zi - 0.05], [h.x0, y + 0.36, zi - 0.05]], i % 2 ? pt.courses[0] : pt.broken, edge); }
  // the floor, snapped, its end sagging
  const zf = zi - 0.7;
  s += poly(P, [[h.x0 + 0.5, 1.28, zf], [h.x0 + 1.5, 1.6, zf], [xr, 1.6, zf], [xr, 1.86, zf], [h.x0 + 1.5, 1.86, zf], [h.x0 + 0.5, 1.52, zf]], pt.broken, edge);
  s += house(P, pl, pt, h, none, left, left(9) - 0.15);
  // the floor slab and roof timbers that stick out of the break
  s += poly(P, [[left(1.7) - 0.55, 1.6, h.z0], [left(1.7), 1.6, h.z0], [left(1.7), 1.82, h.z0], [left(1.7) - 0.5, 1.74, h.z0]], pt.broken, edge);
  const rafter = pt.local ? '#4a3728' : pl.today.trim;
  for (const [y, len, fall] of [[h.wall + 0.02, 1.15, 0.45], [h.wall + 0.55, 0.8, 0.2]]) {
    const x = left(9) - 0.1;
    s += seg(P, [x + 0.15, y, h.z0 + 0.5], [x - len, y - fall, h.z0 + 0.5], INKLINE, 6) + seg(P, [x + 0.15, y, h.z0 + 0.5], [x - len, y - fall, h.z0 + 0.5], rafter, 3.6);
  }
  // one crack up the standing wall from the break
  const c = [[left(0.9) + 0.02, 0.9], [left(0.9) + 0.45, 1.2], [left(0.9) + 0.4, 1.5], [left(0.9) + 0.95, 1.95], [left(0.9) + 0.9, 2.25]];
  for (let i = 1; i < c.length; i++) s += seg(P, [c[i - 1][0], c[i - 1][1], h.z0], [c[i][0], c[i][1], h.z0], INKLINE, 2.6 - i * 0.4);
  return s;
}

// ---------- the fighters: a stand-in figure in its own colours, its aura with the dark outline round it ----------
export function fighter(P, k, x, y, who) {
  const [sx, sy] = P(x, y, 0), h = P(x, y, 0)[1] - P(x, y + 1, 0)[1];
  const F = who === 'P' ? { main: '#3d8fdc', second: '#c4ece6', aura: '#8fd6ff' } : { main: '#a52a2a', second: '#cbd3e2', aura: '#9a80d8' };
  const u = h / 100, A = (a, b) => `${f1(sx + a * u)} ${f1(sy - b * u)}`;
  const d = `M ${A(-20, -6)} C ${A(-52, 10)} ${A(-48, 52)} ${A(-44, 66)} C ${A(-52, 84)} ${A(-30, 90)} ${A(-22, 96)} C ${A(-22, 124)} ${A(22, 124)} ${A(22, 96)} C ${A(30, 90)} ${A(52, 84)} ${A(44, 66)} C ${A(48, 52)} ${A(52, 10)} ${A(20, -6)} C ${A(8, -12)} ${A(-8, -12)} ${A(-20, -6)} Z`;
  return `<path d="${d}" fill="${F.aura}" fill-opacity="0.22"/><path d="${d}" fill="none" stroke="${INKLINE}" stroke-width="5.6" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${F.aura}" stroke-width="2.6" stroke-linejoin="round"/>` + G.figure(sx, sy, h, F);
}

// the pixels of a render (our own png: one IDAT, no line filters), as lightness
function lightness(png) {
  let p = 8;
  const idat = [];
  while (p < png.length) { const n = png.readUInt32BE(p); if (png.toString('ascii', p + 4, p + 8) === 'IDAT') idat.push(png.subarray(p + 8, p + 8 + n)); p += 12 + n; }
  const raw = inflateSync(Buffer.concat(idat)), seen = new Map(), out = new Float32Array(W * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const o = y * (W * 3 + 1) + 1 + x * 3, key = raw[o] << 16 | raw[o + 1] << 8 | raw[o + 2];
    let v = seen.get(key);
    if (v === undefined) seen.set(key, v = G.L('#' + key.toString(16).padStart(6, '0')));
    out[y * W + x] = v;
  }
  return out;
}
// how a pile stands against what is behind it: the same picture with and without it, pixel by pixel
export function pileRead(withIt, without) {
  const a = lightness(withIt), b = lightness(without), d = [];
  for (let i = 0; i < a.length; i++) if (Math.abs(a[i] - b[i]) > 0.01) d.push(a[i] - b[i]);
  const abs = d.map(Math.abs).sort((x, y) => x - y), pc = (f) => Math.round(f / d.length * 100);
  return `${d.length} px; middle step ${abs[abs.length >> 1].toFixed(0)} L*; ${pc(abs.filter((v) => v >= 20).length)}% at 20 or more (two clear steps), ${pc(abs.filter((v) => v < 10).length)}% under 10; darker ${pc(d.filter((v) => v < 0).length)}%`;
}

export default function towns({ render, kindWorld, out, only }) {
  const panels = [];
  for (const pl of PLANETS) {
    if (only && only !== 'town' && only !== 'town-' + pl.kind) continue;
    const kind = KINDS.find((x) => x.short === pl.kind);
    const wave = (x, a) => a * (Math.sin(x / 61) + 0.6 * Math.sin(x / 23 + 2)) / 1.6;
    const inYard = (x, z) => G.hash(Math.floor((x + G.hash(Math.floor(z / 80), 41) * 130) / 120), Math.floor(z / 80), 42);
    const C = { seed: 5, count: 0, every: 9, tall: [0, 0], plants: ['#000000'], rim: pl.cover.rim,
      // a town's ground, seen wherever the hole cuts it: the street's surface, earth, a dark last layer, then the rock. A
      // level eye sees the street edge-on, so this thickness is what shows that a house stands on ground
      band: (x, d) => d < 13 ? '#b9ac8f' : d < 66 + wave(x, 4) ? '#62492f' : d < 76 + wave(x * 1.3, 5) ? '#4a3728' : null,
      // the lane runs along the fight; yards behind it
      top: (x, z) => { const az = Math.abs(z) / BH; if (az < 2.6) return inYard(x * 2.3, z * 2.3) < 0.14 ? pl.lane[1] : pl.lane[0]; const h = inYard(x, z); return h < 0.2 ? pl.cover.top[1] : h > 0.86 ? pl.cover.top[2] : pl.cover.top[0]; } };

    // the hole: the same tier 3 full hit for both sets of colours, 7.3 in radius and 3 deep, its edge under one house
    const probe = kindWorld(kind, C, { rim: 0.25 * BH, blocks: [], slumps: [] });
    const gone = (x, z) => probe.hole.at(x * BH, z * BH).rho < 1;
    const edgeZ = (x) => { for (let z = 14; z > 0; z -= 0.05) if (gone(x, z)) return z; return 0; };

    for (const h of HOUSES) {
      let lost = 0, all = 0;
      for (let x = h.x0; x <= h.x1; x += 0.1) for (let z = h.z0; z <= h.z1; z += 0.1) { all++; if (gone(x, z)) lost++; }
      if (lost) console.log(`  ${pl.kind}: house ${h.id} loses ${Math.round(lost / all * 100)}% of its floor`);
    }
    const scene = (local, after, bare = false) => {
      const pt = paints(pl, kind, local), feet = after ? -3 * BH : 0;
      // fresh-broken faces are paler than weathered walls, or the pile is lost against the beds behind it
      const fresh = (c, t) => local ? G.mix(c, kind.light, t) : light(c, t * 0.55);
      const block = (x, z, w, d, h, rot, seed, c) => ({ x: x * BH, z: z * BH, w: w * BH, d: d * BH, h: h * BH, rot, seed, T: { top: fresh(c, 0.65), side: c, top2: fresh(c, 0.4), side2: dim(c, 0.3) } });
      // what fell lies in the hole under where it stood: largest at the bottom, in the house's own colours
      const r = G.rng(61), rubble = [];
      if (after && !bare) for (let i = 0; i < 130; i++) {
        const t = Math.pow(r(), 0.75), x = 4.6 - 3.4 * t + (r() - 0.5) * 2.4 * (0.5 + t), z = 5.3 - 3.0 * t + (r() - 0.5) * 1.8;
        const big = 0.28 + 0.42 * t * t + r() * 0.2, roof = i % 9 === 0, timber = i % 8 === 5;
        if (pl.pile) {
          // mostly roof, timber and dark inner wall, whatever the rock: only one block in ten is outer wall
          const k = i % 20, what = k < 8 ? 'roof' : k < 13 ? 'timber' : k < 18 ? 'inner' : 'wall';
          const tone = PILE[pl.kind](kind, pt), c = what === 'wall' ? pt.courses[0] : tone[what];
          const [w, d, ht] = what === 'timber' ? [1.3, 0.22, 0.3] : what === 'roof' ? [Math.min(0.9, big * 1.4), big * 0.9, 0.2 + r() * 0.1] : [big, big * 0.7, big * 0.62];
          const q = block(x, z, w, d, ht, r() * 3, i, c);
          q.T = { top: light(c, 0.09), side: c, top2: c, side2: dim(c, 0.22) };
          rubble.push(q);
          continue;
        }
        const c = timber ? '#4a3728' : roof ? pt.roof : pt.band && i % 11 === 3 ? pt.band.light : pt.local ? pt.courses[i % pt.courses.length] : pt.courses[0];
        rubble.push(timber ? block(x, z, 1.3, 0.2, 0.3, r() * 3, i, c) : roof ? block(x, z, big * 1.5, big * 0.9, 0.16 + r() * 0.1, r() * 3, i, c) : block(x, z, big, big * 0.7, big * 0.62, r() * 3, i, c));
      }
      const rocks = after ? pieces(pl.kind, 7.3 * BH).filter((b) => !(b.z > 3.4 * BH && b.x > -10 * BH && b.x < 14 * BH) && b.z < 8 * BH) : [];
      const w = after ? kindWorld(kind, C, { rim: 0.25 * BH, blocks: [...rocks, ...rubble], slumps: [{ a: 0.98, w: 0.2, from: 110 }, { a: 2.3, w: 0.1, from: 90 }] }) : kindWorld(kind, C, { intact: true });
      const under = (x, z) => HOUSES.find((h) => x > (h.x0 - 0.15) * BH && x < (h.x1 + 0.15) * BH && z > (h.z0 - 0.15) * BH && z < (h.z1 + 0.15) * BH);
      // a rim never lifts a house, and stops half a body height short of its walls; in front of a house the hole's edge
      // is the ground itself. Its footing shows in section only where the hole cuts under it (the broken house):
      // under a standing house the hole's edge is plain ground, or the house looks as if it stands on air
      const inFront = (x, z) => z > 0 && HOUSES.some((h) => !h.far && x > (h.x0 - 0.5) * BH && x < (h.x1 + 0.5) * BH && z < (h.z1 + 0.5) * BH);
      const world = { ...w,
        h(x, z) { const g = w.h(x, z); return g.kind === 'rim' && (inFront(x, z) || under(x, z)) ? { y: 0, kind: 'ground' } : g; },
        colour(p) {
          if ((p.g.kind === 'wall' || p.g.kind === 'rubble') && p.y < 0 && p.y > -0.5 * BH && under(p.x, p.z) === HIT) return Math.floor((p.x + (p.y < -0.25 * BH ? 40 : 0)) / 70) % 2 ? pt.footing : G.mix(pt.footing, pt.courses[0], 0.35);
          // the top of a steep wall belongs to the ground above it in the renderer: paint it as the cut it is
          if (p.face && p.y < -2 && (p.g.kind === 'ground' || p.g.kind === 'rim')) return G.floorL(G.mix(w.cut(p.y, p.g, p.x), G.RULES.shadeTo, 0.08), G.RULES.minDugL);
          return w.colour(p);
        },
      };
      world.cut = w.cut;
      const P = lens(feet), img = render(world, { W, H, tall: TALL, cx: CX, feet, face: 'band' }).png;
      const hz = (c) => G.mix(c, kind.short === 'river' ? '#c9d3dc' : '#b9c8d6', 0.34);
      let s = '';
      for (const h of HOUSES.filter((h) => h.far)) s += house(P, pl, pt, h, hz);
      for (const h of HOUSES.filter((h) => !h.far && h !== HIT).sort((a, b) => b.z0 - a.z0)) { if (h.z0 > HIT.z1) s += house(P, pl, pt, h, (c) => c); }
      s += after ? brokenHouse(P, pl, pt, edgeZ) : house(P, pl, pt, HIT, (c) => c);
      for (const h of HOUSES.filter((h) => !h.far && h !== HIT && h.z0 <= HIT.z1)) s += house(P, pl, pt, h, (c) => c);
      // the rubble is in front of the house: draw the ground again below the street line, over the houses' feet
      const floorY = world.h(-2.0 * BH, 0).y / BH, at = world.h(1.0 * BH, 0).y / BH;
      s += fighter(P, pt, after ? -2.2 : -2.4, after ? floorY : 0, 'P') + fighter(P, pt, 5.4, after ? 0.9 : 1.1, 'A');
      return { png: img, svg: s, P, at };
    };

    const cells = [['Before: built of the ground’s own stone', true, false], [`Before: the same town in ${pl.today.name}’s colours`, false, false], ['After one tier 3 hit: own stone', true, true], ['After the same hit: today’s colours', false, true]];
    const PW = 900, PH = 506;
    let html = '';
    cells.forEach(([label, local, after], i) => {
      const sc = scene(local, after);
      if (after) console.log(`  pile, ${pl.kind}, ${local ? 'own stone' : 'today'}: ${pileRead(sc.png, scene(local, after, true).png)}`);
      const x = 12 + (i % 2) * (PW + 12), y = 120 + Math.floor(i / 2) * (PH + 46), id = `town-${pl.kind}-${i}`;
      writeFileSync(join(out, `${id}.png`), sc.png);
      // the houses sit behind the hole: clip them to everything above the ground in front of them
      html += `<div style="position:absolute;left:${x}px;top:${y}px;font:700 19px Segoe UI">${G.esc(label)}</div><img src="${id}.png" style="position:absolute;left:${x}px;top:${y + 32}px"><svg style="position:absolute;left:${x}px;top:${y + 32}px;overflow:hidden" width="${PW}" height="${PH}">${sc.svg}</svg>`;
    });
    writeFileSync(join(out, `town-${pl.kind}.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0;background:#e2e0da;color:#1d2026;width:1836px;height:1230px;position:relative"><div style="position:absolute;left:12px;top:14px;font:700 32px Segoe UI">${G.esc(pl.title)}</div><div style="position:absolute;left:12px;top:60px;font:18px Segoe UI">${G.esc(pl.stoneNote)}</div><div style="position:absolute;left:12px;top:86px;font:15px Segoe UI">The same hit both times: 7.3 body heights in radius, 3 deep, its edge under the big house right of centre. The fight’s own camera. Drawings only, no engine; stand-in figures; no one is shown hurt.</div>${html}`);
    console.log(`town ${pl.kind}: 1836x1230`);
  }
}
