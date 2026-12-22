// Origin: the lava town and the rift town, untouched, after a tier 3 hit and after a tier 4 hit (flat colours, hard
// edges; drawings only). Written by the Art Director session (Claude, claude-sonnet-5-6), 2026-12-22.
// Run through the fight-view renderer:  node fightview.mjs <out-dir> tiers   writes <out-dir>/tiers-<kind>.html
import * as G from './lib.mjs';
import { KINDS, pieces } from './rockkinds.mjs';
import { HOUSES, lens, poly, seg, edge, house, fighter, pileRead } from './towns.mjs';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';

const BH = G.BH, W = 900, H = 506, TALL = 14 * BH, CX = 1 * BH, INK = '#0a0d14';
const SHADE = G.RULES.shadeTo, LIT = G.RULES.litTo;
const dim = (c, t) => G.mix(c, SHADE, t), light = (c, t) => G.mix(c, LIT, t);
const PLASTER = '#eee6d6', TIMBER = '#d2aa66';   // both already in the build (the harbour village wall, dry ground)

// a tier's hole on rock, straight down (ground-that-breaks.md): radius and depth in body heights
const HITS = { 3: { R: 7.3, D: 3.0 }, 4: { R: 10.2, D: 4.3 } };
const NAMES = { hit: 'the big house', left: 'the left house', mid: 'the middle house', right: 'the right house' };

const TOWNS = [
  { kind: 'lava', title: 'A town on a lava field', roof: 'gable', rise: 2.4, course: [0.36, 0.6], block: [0.7, 1.5],
    lines: ['Black blocks from the old flows, steep black roofs.', 'One ember-orange course at the knee on every house.', 'Inside, every house is plastered pale. You only see it once a fight breaks one open.'] },
  { kind: 'rift', title: 'A town in a rift', roof: 'ash', course: [0.4, 0.6], block: [0.7, 1.2],
    lines: ['The walls are the rock’s own columns, stood on end side by side.', 'Their ends run on above each roof as a row of stubs.', 'Flat ash-red roofs.'] },
];

// ---------- the rift's walls: columns stood on end ----------
function columns(P, pl, pt, h, left, haze) {
  let s = '';
  const r = G.rng(h.seed * 31);
  let i = 0;
  for (let x = h.x0; x < h.x1 - 0.05; i++) {
    const w = 0.45 + r() * 0.22, x1 = Math.min(h.x1, x + w);
    let t = 0.3;                                   // how high this column still stands
    while (t < h.wall - 0.01 && left(t) <= x + 0.05) t = Math.min(h.wall, t + 0.1);
    if (left(0.3) <= x + 0.05) {
      s += poly(P, [[x, 0.3, h.z0], [x1, 0.3, h.z0], [x1, t, h.z0], [x, t, h.z0]], haze(pt.courses[i % 3]), ` stroke="${haze(pt.joint)}" stroke-width="1.2"`);
      if (t < h.wall - 0.05) s += poly(P, [[x, t, h.z0], [x1, t, h.z0], [x1 - 0.12, t + 0.16, h.z0], [x + 0.12, t + 0.16, h.z0]], haze(pt.cap), edge);   // a stump's broken end
    }
    x = x1;
  }
  return s;
}
function stubs(P, pt, h, haze, roofFrom) {
  let s = '';
  for (let x = h.x0, i = 0; x < h.x1 - 0.4; x += 0.92, i++) {
    if (x < roofFrom) continue;
    const y0 = h.wall + 0.34, y1 = y0 + 0.62;
    s += poly(P, [[x, y0, h.z0], [x + 0.5, y0, h.z0], [x + 0.5, y1, h.z0], [x, y1, h.z0]], haze(pt.courses[i % 3]), edge);
    s += poly(P, [[x, y1, h.z0], [x + 0.5, y1, h.z0], [x + 0.38, y1 + 0.14, h.z0], [x + 0.12, y1 + 0.14, h.z0]], haze(pt.cap), edge);
  }
  return s;
}

function paintsFor(pl, kind) {
  if (pl.kind === 'lava') {
    return { local: true, courses: [kind.light, G.mix(kind.light, kind.base, 0.5), kind.light], joint: kind.dark, footing: kind.dark, roof: kind.dark, roofLit: light(kind.light, 0.2), trim: light(kind.light, 0.3), lintel: light(kind.light, 0.3), inside: PLASTER, room: PLASTER, floor: '#62492f', broken: PLASTER, band: { at: 0.42, light: kind.accent, dark: kind.dark } };
  }
  const courses = [kind.base, G.mix(kind.base, kind.light, 0.8), G.mix(kind.base, kind.dark, 0.45)];
  return { local: true, courses, joint: G.mix(kind.base, kind.dark, 0.8), footing: kind.dark, roof: kind.accent, roofLit: light(kind.accent, 0.3), trim: kind.light, lintel: light(kind.light, 0.2), inside: dim(kind.dark, 0.35), room: kind.accent, floor: kind.dark, broken: kind.light, cap: light(kind.light, 0.3), walls: columns, crown: stubs, seams: true };
}

// what fell: mostly roof, timber and inner wall, two clear steps off the beds behind it (EP, 22 December)
const PILE = {
  lava: (kind, i) => { const k = i % 20; return k < 9 ? { c: PLASTER, what: 'block' } : k < 12 ? { c: '#ddd4c0', what: 'slab' } : k < 17 ? { c: TIMBER, what: 'timber' } : k < 19 ? { c: light(kind.light, 0.3), what: 'slab' } : { c: kind.light, what: 'block' }; },
  rift: (kind, i) => { const k = i % 20; return k < 8 ? { c: dim(kind.dark, 0.55), what: 'log' } : k < 14 ? { c: '#2e2118', what: 'timber' } : k < 19 ? { c: dim(kind.accent, 0.55), what: 'slab' } : { c: kind.light, what: 'block' }; },
};

// a house that has lost part of its floor and still stands. P, h and edgeZ may be mirrored (broken on its right)
function broken(P, pl, pt, h, edgeZ) {
  let xb = h.x0;
  for (let x = h.x0; x <= h.x1; x += 0.05) if (edgeZ(x) > h.z0) xb = x + 0.05;
  const steps = [[0.7, 0.0], [1.25, 0.5], [1.8, 0.15], [2.4, 0.95], [2.85, 0.6], [Infinity, 1.25]];
  const left = (y) => Math.min(h.x1 - 0.7, xb + steps.find((s) => y < s[0])[1]);
  const zi = Math.min(h.z1 - 0.8, Math.max(h.z0 + 0.6, edgeZ(h.x0) + 0.15)), xr = Math.min(h.x1 - 0.05, left(99) + 0.5), zm = (h.z0 + h.z1) / 2, wl = h.wall;
  const X = (d) => Math.min(xr, h.x0 + d);
  let s = '';
  const beam = (a, b) => seg(P, a, b, INK, 6) + seg(P, a, b, '#62492f', 3.6);
  if (pl.roof === 'gable') {
    s += beam([h.x0 + 0.7, h.top - 0.3, zm], [xr + 0.2, h.top - 0.05, zm]);
    for (const [d, drop] of [[0.9, 0.55], [1.9, 0], [2.9, 0]]) if (h.x0 + d < xr) s += beam([h.x0 + d, h.top - 0.2 - drop * 0.3, zm], [h.x0 + d - drop, wl + (drop ? 0.25 : 0), zi]);
  }
  // the room: its back wall, ragged along the top
  s += poly(P, [[h.x0, 0, zi], [xr, 0, zi], [xr, wl, zi], [X(2.3), wl, zi], [X(2.0), wl - 0.35, zi], [X(1.1), wl - 0.35, zi], [X(0.9), wl, zi], [X(0.5), wl - 0.7, zi], [h.x0, wl - 0.7, zi]], pt.room, edge);
  if (pt.seams) for (let x = h.x0 + 0.55; x < xr - 0.1; x += 0.55) s += seg(P, [x, 0, zi], [x, wl - 0.7, zi], pt.joint, 1.2);
  if (h.x0 + 1.6 < xr) s += poly(P, [[h.x0 + 1.0, 2.05, zi], [h.x0 + 1.6, 2.05, zi], [h.x0 + 1.6, 2.7, zi], [h.x0 + 1.0, 2.7, zi]], '#b9c8d6', edge);
  // the torn end of the side wall
  for (let y = 0, i = 0; y < wl - 0.9; y += 0.36, i++) { const w = i % 2 ? 0.34 : 0.62; s += poly(P, [[h.x0, y, zi - 0.05], [h.x0 + w, y, zi - 0.05], [h.x0 + w, y + 0.36, zi - 0.05], [h.x0, y + 0.36, zi - 0.05]], i % 2 ? pt.courses[0] : pt.broken, edge); }
  const zf = zi - 0.7;
  s += poly(P, [[h.x0 + 0.5, 1.28, zf], [X(1.5), 1.6, zf], [xr, 1.6, zf], [xr, 1.86, zf], [X(1.5), 1.86, zf], [h.x0 + 0.5, 1.52, zf]], pt.floor, edge);
  s += house(P, pl, pt, h, (c) => c, left, left(9) - 0.15);
  s += poly(P, [[left(1.7) - 0.55, 1.6, h.z0], [left(1.7), 1.6, h.z0], [left(1.7), 1.82, h.z0], [left(1.7) - 0.5, 1.74, h.z0]], pt.floor, edge);
  for (const [y, len, fall] of [[wl + 0.02, 1.15, 0.45], [wl + 0.55, 0.8, 0.2]]) { const x = left(9) - 0.1; s += beam([x + 0.15, y, h.z0 + 0.5], [x - len, y - fall, h.z0 + 0.5]); }
  const c = [[left(0.9) + 0.02, 0.9], [left(0.9) + 0.45, 1.2], [left(0.9) + 0.4, 1.5], [left(0.9) + 0.95, 1.95], [left(0.9) + 0.9, 2.25]];
  for (let i = 1; i < c.length; i++) if (c[i][0] < h.x1) s += seg(P, [c[i - 1][0], c[i - 1][1], h.z0], [c[i][0], c[i][1], h.z0], INK, 2.6 - i * 0.4);
  return s;
}

export default function tiers({ render, kindWorld, out, only }) {
  for (const pl of TOWNS) {
    if (only && only !== 'tiers' && only !== 'tiers-' + pl.kind) continue;
    const kind = KINDS.find((x) => x.short === pl.kind), pt = paintsFor(pl, kind);
    const houses = HOUSES.map((h) => ({ ...h, top: h.wall + (pl.rise ?? h.top - h.wall) }));
    const wave = (x, a) => a * (Math.sin(x / 61) + 0.6 * Math.sin(x / 23 + 2)) / 1.6;
    const inYard = (x, z) => G.hash(Math.floor((x + G.hash(Math.floor(z / 80), 41) * 130) / 120), Math.floor(z / 80), 42);
    const top = [kind.base, G.mix(kind.base, kind.light, 0.45), G.mix(kind.base, kind.dark, 0.5)];
    const lane = pl.kind === 'lava' ? ['#6f675d', G.mix('#6f675d', kind.light, 0.5)] : [G.mix(kind.accent, kind.base, 0.45), G.mix(kind.accent, kind.base, 0.7)];
    const C = { seed: 5, count: 0, every: 9, tall: [0, 0], plants: ['#000000'], rim: kind.light,
      band: (x, d) => d < 13 ? '#b9ac8f' : d < 66 + wave(x, 4) ? '#62492f' : d < 76 + wave(x * 1.3, 5) ? '#4a3728' : null,
      top: (x, z) => { const az = Math.abs(z) / BH; if (az < 2.6) return inYard(x * 2.3, z * 2.3) < 0.14 ? lane[1] : lane[0]; const h = inYard(x, z); return h < 0.2 ? top[1] : h > 0.86 ? top[2] : top[0]; } };

    const scene = (tier, bare = false) => {
      const hit = tier && HITS[tier], size = hit && { R: hit.R * BH, D: hit.D * BH };
      const feet = tier ? -3 * BH : 0;             // one camera for both hits, so they can be compared
      // what each house has left to stand on: floor is lost where the hole is deeper than the footing (half a body height)
      let lostAt = () => false, edgeZ = () => 0;
      const state = new Map();
      if (hit) {
        const probe = kindWorld(kind, C, { ...size, lumps: false, rim: 0.25 * BH, blocks: [], slumps: [] });
        lostAt = (x, z) => probe.h(x * BH, z * BH).y < -0.5 * BH;
        edgeZ = (x) => { for (let z = 16; z > 0; z -= 0.05) if (lostAt(x, z)) return z; return 0; };
      }
      for (const h of houses) {
        let n = 0, all = 0, sx = 0, sz = 0;
        for (let x = h.x0 + 0.05; x < h.x1; x += 0.1) for (let z = h.z0 + 0.05; z < h.z1; z += 0.1) { all++; if (lostAt(x, z)) { n++; sx += x; sz += z; } }
        const share = n / all;
        state.set(h.id, { share, is: share >= 0.5 ? 'fell' : share > 0.04 ? 'broken' : 'whole', x: n ? sx / n : (h.x0 + h.x1) / 2, z: n ? sz / n : (h.z0 + h.z1) / 2 });
      }
      // the pile of each house that lost something: under where it stood, sliding toward the middle of the hole
      const rubble = [];
      if (hit && !bare) houses.forEach((h, j) => {
        const st = state.get(h.id);
        if (st.is === 'whole' || h.far) return;
        const r = G.rng(61 + j);
        for (let i = 0; i < (st.is === 'fell' ? 120 : 80); i++) {
          const t = Math.pow(r(), 0.75), k = 1 - 0.62 * t;
          const x = st.x * k + (r() - 0.5) * 2.6 * (0.5 + t), z = st.z * k + (r() - 0.5) * 1.8;
          const big = 0.34 + 0.36 * t * t + r() * 0.2, { c, what } = PILE[pl.kind](kind, i);
          const [w, d, ht] = what === 'timber' ? [1.3, 0.22, 0.3] : what === 'log' ? [0.9, 0.32, 0.34] : what === 'slab' ? [Math.min(0.9, big * 1.4), big * 0.9, 0.2 + r() * 0.1] : [big, big * 0.7, big * 0.62];
          rubble.push({ x: x * BH, z: z * BH, w: w * BH, d: d * BH, h: ht * BH, rot: r() * 3, seed: i, T: { top: light(c, 0.12), side: c, top2: c, side2: dim(c, 0.22) } });
        }
      });
      const standing = houses.filter((h) => !h.far && state.get(h.id).is !== 'fell');
      const rocks = hit ? pieces(pl.kind, size.R).filter((b) => !(b.z > 3.4 * BH && b.x > -10 * BH && b.x < 14 * BH) && b.z < 8 * BH) : [];
      const w = hit ? kindWorld(kind, C, { ...size, lumps: false, rim: 0.25 * BH, blocks: [...rocks, ...rubble], slumps: [{ a: 0.98, w: 0.2, from: 110 }, { a: 2.3, w: 0.1, from: 90 }] }) : kindWorld(kind, C, { intact: true, lumps: false });
      const under = (x, z) => standing.find((h) => x > (h.x0 - 0.15) * BH && x < (h.x1 + 0.15) * BH && z > (h.z0 - 0.15) * BH && z < (h.z1 + 0.15) * BH);
      // a rim never lifts a house or stands in front of one (towns.mjs)
      const inFront = (x, z) => z > 0 && standing.some((h) => x > (h.x0 - 0.5) * BH && x < (h.x1 + 0.5) * BH && z < (h.z1 + 0.5) * BH);
      const world = { ...w,
        h(x, z) { const g = w.h(x, z); return g.kind === 'rim' && (inFront(x, z) || under(x, z)) ? { y: 0, kind: 'ground' } : g; },
        colour(p) {
          const u = (p.g.kind === 'wall' || p.g.kind === 'rubble') && p.y < 0 && p.y > -0.5 * BH && under(p.x, p.z);
          if (u && state.get(u.id).is === 'broken') return Math.floor((p.x + (p.y < -0.25 * BH ? 40 : 0)) / 70) % 2 ? pt.footing : G.mix(pt.footing, pt.courses[0], 0.35);
          if (p.face && p.y < -2 && (p.g.kind === 'ground' || p.g.kind === 'rim')) return G.floorL(G.mix(w.cut(p.y, p.g, p.x), G.RULES.shadeTo, 0.08), G.RULES.minDugL);
          return w.colour(p);
        },
      };
      world.cut = w.cut;
      const P = lens(feet), img = render(world, { W, H, tall: TALL, cx: CX, feet, face: 'band' }).png;
      const hz = (c) => G.mix(c, '#b9c8d6', 0.34);
      let s = '';
      for (const h of houses.filter((h) => h.far)) s += house(P, pl, pt, h, hz);
      for (const h of houses.filter((h) => !h.far).sort((a, b) => b.z0 - a.z0)) {
        const st = state.get(h.id);
        if (st.is === 'fell') continue;
        if (st.is === 'whole') { s += house(P, pl, pt, h, (c) => c); continue; }
        if (st.x < (h.x0 + h.x1) / 2) { s += broken(P, pl, pt, h, edgeZ); continue; }
        const m = { ...h, x0: -h.x1, x1: -h.x0, door: -h.door, cx: -CX, flip: true };
        s += broken((x, y, z) => P(-x, y, z), pl, pt, m, (x) => edgeZ(-x));
      }
      const floorY = world.h(-2.0 * BH, 0).y / BH;
      s += fighter(P, pt, tier ? -2.2 : -2.4, tier ? floorY : 0, 'P') + fighter(P, pt, 5.4, tier ? 0.9 : 1.1, 'A');
      return { png: img, svg: s, state };
    };

    const said = (state) => {
      const of = (is) => [...state].filter(([id, v]) => NAMES[id] && v.is === is).map(([id]) => NAMES[id]);
      const list = (a) => a.length > 1 ? a.slice(0, -1).join(', ') + ' and ' + a[a.length - 1] : a[0];
      const fell = of('fell'), hurt = of('broken');
      return [fell.length ? `${list(fell)} ${fell.length > 1 ? 'come' : 'comes'} down` : '', hurt.length ? `${list(hurt)} ${hurt.length > 1 ? 'break' : 'breaks'} and ${hurt.length > 1 ? 'stand' : 'stands'}` : ''].filter(Boolean).join('; ');
    };
    const cells = [[0, 'Before', 12, 120], [3, 'After one tier 3 hit', 12, 672], [4, 'The same town after one tier 4 hit instead', 924, 672]];
    let html = '';
    const after = {};
    for (const [tier, label, x, y] of cells) {
      const sc = scene(tier), id = `tiers-${pl.kind}-${tier}`;
      writeFileSync(join(out, `${id}.png`), sc.png);
      if (tier) {
        after[tier] = said(sc.state);
        console.log(`  ${pl.kind} tier ${tier}: ${[...sc.state].filter(([k]) => NAMES[k]).map(([k, v]) => `${k} ${Math.round(v.share * 100)}% ${v.is}`).join(', ')}`);
        console.log(`  pile, ${pl.kind}, tier ${tier}: ${pileRead(sc.png, scene(tier, true).png)}`);
      }
      html += `<div style="position:absolute;left:${x}px;top:${y}px;font:700 19px Segoe UI">${G.esc(label)}</div><img src="${id}.png" style="position:absolute;left:${x}px;top:${y + 32}px"><svg style="position:absolute;left:${x}px;top:${y + 32}px;overflow:hidden" width="${W}" height="${H}">${sc.svg}</svg>`;
    }
    const cap = (t) => t.charAt(0).toUpperCase() + t.slice(1);
    const notes = [...pl.lines, '', `Tier 3 (a hole ${HITS[3].R * 2} body heights wide): ${after[3]}.`, `Tier 4 (${HITS[4].R * 2} wide): ${after[4]}.`, 'A house falls once it has lost half its floor.', '', 'Drawings only, no engine. Stand-in figures. No one is shown hurt.'];
    html += `<div style="position:absolute;left:940px;top:152px;width:860px;font:21px/1.45 Segoe UI">${notes.map((t) => t ? `<div style="margin-bottom:10px">${G.esc(cap(t))}</div>` : '<div style="height:14px"></div>').join('')}</div>`;
    writeFileSync(join(out, `tiers-${pl.kind}.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0;background:#e2e0da;color:#1d2026;width:1836px;height:1230px;position:relative"><div style="position:absolute;left:12px;top:30px;font:700 34px Segoe UI">${G.esc(pl.title)}</div>${html}`);
    console.log(`tiers ${pl.kind}: 1836x1230`);
  }
}
