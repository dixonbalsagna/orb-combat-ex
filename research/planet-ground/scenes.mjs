// The scenes that cut across kinds. node research/planet-ground/scenes.mjs [skid] [slide] [river] [climate] [beds]
import fs from 'node:fs';
import { makeWorld, blow } from './lib/world.mjs';
import * as X from './lib/draw.mjs';
import { letGo, withSlides } from './lib/slide.mjs';
import { riverOf, withRiver } from './lib/river.mjs';
import * as layered from './kinds/layered.mjs';
import * as column from './kinds/column.mjs';
const want = process.argv.slice(2), on = (k) => !want.length || want.includes(k), site = (n) => JSON.parse(fs.readFileSync(new URL(`./sites/${n}.json`, import.meta.url), 'utf8')), out = (f) => decodeURIComponent(new URL(`./img/${f}.png`, import.meta.url).pathname.replace(/^\/(\w:)/, '$1'));
const label = (im, x, y, t) => im.text(x, y, t, 2, [225, 225, 225]);
if (on('slide')) {
  const s0 = site('slope'), b = blow('bigslam', 0, 0, { n: 1, R: 300 }), W0 = makeWorld({ kind: layered, site: s0, seed: 7 }), s = letGo(W0.H0, b, { hold: 0.55 }), W = withSlides(makeWorld({ kind: layered, site: s0, seed: 7, records: [b] }), [s]), mu = s.fx * 200, mv = s.fy * 200, fall = Math.atan2(s.fy, s.fx);
  X.sunFrom(fall + 1.0); const F = X.read(W, mu, mv, 2800, 2.8), im = new X.Img(1500, 1000, X.BG); im.blit(X.view(F, { w: 1000, h: 700, dist: 1550, pitch: 0.56, yaw: fall + Math.PI + 0.42 }), 0, 0); im.blit(X.plan(F, { px: 495 }), 1003, 0); im.blit(X.section(W, { u0: mu, v0: mv, a: fall, len: 2800, w: 1500, h: 295 }), 0, 704); im.save(out('slide')); X.sunFrom(2.575);
  console.log('slide', JSON.stringify(s));
}
if (on('river')) {
  const s0 = site('river'), im = new X.Img(1500, 1240, X.BG), make = (recs) => withRiver(makeWorld({ kind: layered, site: s0, seed: 7, records: recs }), riverOf(s0, makeWorld({ kind: layered, site: s0, seed: 7 }).base), recs);
  const W0 = make([]), R = riverOf(s0, W0.base), [ru, rv] = R.line[16], dir = 5 / 24 * Math.PI * 2, b = blow('trench', ru - Math.cos(dir) * 250, rv - Math.sin(dir) * 250, { n: 1, R: 130, len: 8.5, dir }), W = make([b]), mu = ru + Math.cos(dir) * 300, mv = rv + Math.sin(dir) * 300;
  X.sunFrom(dir + 2.4);
  for (const [k, w] of [[0, W0], [1, W]]) { const F = X.read(w, mu, mv, 2800, 2.8); im.blit(X.view(F, { w: 1000, h: 500, dist: 1500, pitch: 0.75, yaw: dir + 0.9 }), 0, k * 505); im.blit(X.plan(F, { px: 495 }), 1003, k * 505); }
  im.blit(X.section(W, { u0: b.u + Math.cos(dir) * b.len / 2, v0: b.v + Math.sin(dir) * b.len / 2, a: dir, len: 1700, w: 1500, h: 225, up: 0.62 }), 0, 1012); label(im, 10, 8, 'before'); label(im, 10, 513, 'a trench cut across it'); label(im, 10, 1016, 'cut along the trench'); im.save(out('river')); X.sunFrom(2.575);
  console.log('river water', JSON.stringify(W.water.map((x) => ({ level: Math.round(x.level), spill: x.spill && x.spill.z.map(Math.round).join(' '), taken: x.taken }))));
}
if (on('climate')) {   // one spot of one seed, the same two blows, on a cold planet and a warm one
  const s0 = site('highland'), bs = [blow('bigslam', -560, 60, { n: 1, R: 520, D: 150 }), blow('bigslam', 330, -60, { n: 2, R: 700, D: 225 })], im = new X.Img(1700, 1010, X.BG);
  for (const [k, climate, name] of [[0, { cold: 0.95, wet: 0.45 }, 'cold planet'], [1, { cold: 0.1, wet: 0.6 }, 'warm planet, same spot, same blows']]) {
    const W = makeWorld({ kind: column, site: s0, seed: 7, records: bs, climate }), F = X.read(W, 0, 0, 2700, 2.7); im.blit(X.view(F, { w: 846, h: 640, dist: 1620, pitch: 0.72, yaw: -1.15 }), k * 854, 0);
    im.blit(X.section(W, { u0: -60, v0: 0, a: -0.13, len: 2500, w: 846, h: 330, up: 1.3 }), k * 854, 670); label(im, k * 854 + 10, 8, name);
  }
  im.save(out('climate')); console.log('climate drawn');
}
if (on('ridge')) {   // a full-power hit on a ridge: the skyline itself changes. And one spot hit three times, smallest to biggest, each hole the ground for the next
  const s0 = site('ridge'), dir = s0.ridgeDir, b = blow('full', 0, 0, { n: 1, R: 620, D: 270 }), im = new X.Img(1500, 1010, X.BG), top = makeWorld({ kind: layered, site: s0, seed: 7 }).base(0, 0); X.sunFrom(dir + 2.2);
  for (const [k, r] of [[0, []], [1, [b]]]) { const W = makeWorld({ kind: layered, site: s0, seed: 7, records: r }), F = X.read(W, 0, 0, 4200, 4), mid = F.h.reduce((x, y) => x + y, 0) / F.h.length; im.blit(X.view(F, { w: 746, h: 500, dist: 2000, pitch: 0.16, yaw: dir + Math.PI / 2, look: [0, 0, top - mid - 60] }), k * 754, 0); label(im, k * 754 + 10, 8, k ? 'after one full-power hit' : 'a ridge'); }
  const s1 = site('highland'), three = [blow('slam', -60, 40, { n: 1 }), blow('bigslam', 60, -30, { n: 2, R: 420 }), blow('full', 0, 0, { n: 3, R: 760 })]; X.sunFrom(2.575);
  for (let k = 0; k < 3; k++) { const W = makeWorld({ kind: column, site: s1, seed: 7, climate: { cold: 0.1, wet: 0.2 }, records: three.slice(0, k + 1) }), F = X.read(W, 0, 0, 2300, 2.6); im.blit(X.view(F, { w: 496, h: 500, dist: 1450, pitch: 0.8, yaw: -1.15 }), k * 502, 508); label(im, k * 502 + 10, 516, ['one hit', 'a second in the same place', 'a third'][k]); }
  im.save(out('ridge')); console.log('ridge drawn');
}
if (on('mesh')) {   // the same two craters read at coarser and coarser ground meshes, and from high above
  const s0 = site('highland'), W = makeWorld({ kind: column, site: s0, seed: 7, climate: { cold: 0.1, wet: 0.2 }, records: [blow('full', -380, 120, { n: 1, R: 620 }), blow('full', 430, -140, { n: 2, R: 700, D: 200 })] }), im = new X.Img(1500, 1010, X.BG);
  const mesh = (c) => ({ ...W, at: (u, v) => {   // heights only at the mesh's corners, straight lines between them; colour still read at every point, as a shader would
    const i = Math.floor(u / c), j = Math.floor(v / c), a = u / c - i, b = v / c - j, h = (x, y) => W.at((i + x) * c, (j + y) * c).h, r = W.at(u, v); return { ...r, h: (h(0, 0) * (1 - a) + h(1, 0) * a) * (1 - b) + (h(0, 1) * (1 - a) + h(1, 1) * a) * b, piece: 0, wet: null }; }, mat: W.mat });
  for (const [k, c, t] of [[0, 0, 'read at every 3 units'], [1, 8, 'a mesh of 8-unit cells'], [2, 16, '16'], [3, 32, "32, today's finest"]]) { const F = X.read(c ? mesh(c) : W, 0, 0, 2200, 3), x = (k % 2) * 502, y = Math.floor(k / 2) * 506; im.blit(X.view(F, { w: 498, h: 500, dist: 1350, pitch: 0.62, yaw: -1.15 }), x, y); label(im, x + 8, y + 8, t); }
  const F = X.read(W, 0, 0, 7000, 8); im.blit(X.view(F, { w: 494, h: 1006, dist: 6200, pitch: 1.15, yaw: -1.15 }), 1006, 0); label(im, 1014, 8, 'from high above');
  im.save(out('mesh')); console.log('mesh drawn');
}

if (on('skid')) {   // the trench a skidding body leaves: tier 2 on every ground, and one tier 4 with a cut down its middle and three across
  const list = [['layered', 'highland', 0.2, 0.3, 'layered rock'], ['rock', 'highland', 0.2, 0.3, 'bare rock'], ['column', 'highland', 0.1, 0.3, 'soil'], ['column', 'highland', 0.9, 0.3, 'frozen soil over rock'], ['forest', 'forest', 0.2, 0.6, 'forest floor'], ['wet', 'wetland', 0.1, 0.95, 'mud'], ['permafrost', 'tundra', 0.9, 0.5, 'permafrost'], ['sand', 'desert', 0, 0.05, 'sand'], ['volcanic', 'volcanic', 0, 0.3, 'lava'], ['ice', 'seaice', 1, 0.4, 'sea ice'], ['city', 'plain', 0.1, 0.4, 'street']], im = new X.Img(2000, 1240, X.BG), dir = 0.25, len = 139 * 9.7;
  X.sunFrom(dir + 2.0, 0.75);
  for (const [i, [k, st, cold, wet, name]] of list.entries()) { const K = await import(`./kinds/${k}.mjs`), W = makeWorld({ kind: K, site: site(st), seed: 7, climate: { cold, wet }, records: [blow('skid2', -Math.cos(dir) * len / 2, -Math.sin(dir) * len / 2, { n: 1, dir })] }), F = X.read(W, 60, 15, 2500, 2.8), x = (i % 4) * 502, y = Math.floor(i / 4) * 414; im.blit(X.view(F, { w: 496, h: 384, dist: 1280, pitch: 0.7, yaw: dir + 1.25 }), x, y + 24); label(im, x + 8, y + 6, name); }
  im.save(out('skid')); console.log('skid drawn');
  const K = await import('./kinds/layered.mjs'), b4 = blow('skid4', 0, 0, { dir }), L4 = b4.len, b = blow('skid4', -Math.cos(dir) * L4 / 2, -Math.sin(dir) * L4 / 2, { n: 1, dir }), W = makeWorld({ kind: K, site: site('highland'), seed: 7, climate: { cold: 0.2, wet: 0.3 }, records: [b] }), F = X.read(W, 120, 30, 5000, 4), big = new X.Img(1500, 1040, X.BG);
  big.blit(X.view(F, { w: 1000, h: 640, dist: 2750, pitch: 0.62, yaw: dir + 1.25 }), 0, 0); big.blit(X.plan(F, { px: 495 }), 1003, 0); big.blit(X.section(W, { a: dir, len: L4 * 1.5, w: 1500, h: 190, up: 1.4 }), 0, 650);
  [0.02, 0.4, 0.95].forEach((t, k) => { big.blit(X.section(W, { u0: b.u + b.cx * L4 * t, v0: b.v + b.sy * L4 * t, a: dir + Math.PI / 2, len: 1700, w: 498, h: 170 }), k * 501, 864); label(big, k * 501 + 8, 846, ['across the start', 'across the middle', 'across the end'][k]); }); big.save(out('skid-rock')); console.log('skid-rock drawn');
}
