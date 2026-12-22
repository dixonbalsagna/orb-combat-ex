// Broken ground from the fight's own camera: level, the eye a little above the feet, and the ground under the fighters' line shown as a cut face (docs/camera/broken-ground.md; the numbers of the view follow Art's fightview.mjs).
// node research/planet-ground/fight.mjs [kind ...]   writes img/fight.png (rock and soil), or img/fight-NAME.png for each kind named
import fs from 'node:fs';
import { makeWorld, blow, clamp } from './lib/world.mjs';
import * as X from './lib/draw.mjs';
const BH = 75, TAN = 0.2679491924, SKY = [92, 150, 208], LOW = [196, 218, 234], mul = (c, k) => [c[0] * k, c[1] * k, c[2] * k];
// One frame. The line runs through (u0, v0) along angle a; the camera looks across it. tall: how much of the world the picture's height shows, at the line. feet: where the feet stand, up from the bottom.
export function frame(W, { u0, v0, a, w = 660, h = 371, tall = 12 * BH, feet = 3.5 / 12, stand = 0, body = true }) {
  const was = W.line; W.line = { u: u0, v: v0, a };                                                                      // loose slabs keep low on and near the fighters' line (W.stand)
  const im = new X.Img(w, h, SKY), D = tall / 2 / TAN, f = h / 2 / TAN, c = Math.cos(a), s = Math.sin(a), at = (x, d) => [u0 + c * x - s * d, v0 + s * x + c * d], g0 = W.at(...at(stand, 0)), eye = g0.h + tall * (0.5 - feet), hor = h / 2;
  for (let y = Math.floor(h * 0.22); y < h; y++) for (let x = 0; x < w; x++) im.set(x, y, LOW);
  const prev = [];                                                                                                      // the column before, for which way a face turns
  for (let x = 0; x < w; x++) {
    const X0 = (x + 0.5 - w / 2) / f * D; let top = h, last = null, k = 0; const now = [];
    for (let d = 0, step = 5; d < 9000 && top > 0; step = d < 1400 ? 5 : 5 + (d - 1400) * 0.012, d += step, k++) {
      const z = D + d, wx = X0 * z / D, [u, v] = at(wx, d), r = W.at(u, v), hi = r.h + (r.piece || 0), water = r.wet !== null && r.wet !== undefined && r.wet > hi, H = water ? r.wet : hi, Y = hor - (H - eye) * f / z; now.push(H);
      if (d === 0) {                                                                                                    // the cut face: every bed at its true height, in three level steps of dark, a lit edge along the line
        const dug = W.raw(u, v) - r.h > 2, y0 = Math.max(0, Math.round(Y)); for (let y = y0; y < h; y++) { const zz = eye + (hor - y) * z / f, down = g0.h - zz; im.set(x, y, water && zz > r.h ? [46, 98, 128] : zz > r.h ? mul(r.pmat || [120, 110, 100], 0.9) : dug && y < y0 + 2 ? [214, 204, 180] : mul(W.mat(u, v, zz), down < 24 ? 0.82 : down < 130 ? 0.7 : 0.58)); } top = y0; last = H; continue;
      }
      const y1 = Math.max(0, Math.round(Y)); if (y1 < top) {
        const back = (H - last) / step, side = prev.length > k ? (H - prev[k]) / Math.max(1, z / f) : 0, steep = back > 0.8, turn = clamp(side, -4, 4), lit = steep ? (turn < -0.6 ? 1.0 : turn > 0.6 ? 0.66 : 0.82) : clamp(0.98 - turn * 0.08 - back * 0.12, 0.72, 1.06), haze = clamp((d - 1500) / 9000, 0, 0.55);
        for (let y = y1; y < top; y++) { const zz = eye + (hor - y) * z / f; let q = water ? (r.wetMat || [46, 98, 128]) : zz > r.h + 1 ? (r.pmatAt ? r.pmatAt(zz) : r.pmat) || [130, 120, 108] : zz > r.h - 5 || back < 3.2 ? r.mat || W.mat(u, v, r.h - 1) : W.mat(u, v, zz); if (r.crack > 0.5 && !water) q = mul(q, 0.55); q = mul(q, water ? 1 : lit); im.set(x, y, [q[0] + (LOW[0] - q[0]) * haze, q[1] + (LOW[1] - q[1]) * haze, q[2] + (LOW[2] - q[2]) * haze]); }
        top = y1;
      }
      last = H;
    }
    prev.length = 0; prev.push(...now);
  }
  if (body) {                                                                                                           // a colour stand-in, one body height tall, not a fighter
    const px = f / D, cx = w / 2 + stand * px, gy = hor - (g0.h - eye) * px, T = BH * px, box = (x0, x1, y0, y1, q) => { for (let y = Math.round(gy - y1 * T); y < gy - y0 * T; y++) for (let x = Math.round(cx + x0 * T); x < cx + x1 * T; x++) im.set(x, y, q); };
    box(-0.2, 0.2, 0, 0.48, [24, 60, 60]); box(-0.03, 0.03, 0, 0.36, [20, 24, 30]); box(-0.24, 0.24, 0.44, 0.8, [40, 128, 128]); box(-0.12, 0.12, 0.8, 1, [232, 222, 204]);
  }
  W.line = was; return im;
}
const SITES = { layered: ['highland', 0.2, 0.3], column: ['highland', 0.1, 0.2], rock: ['highland', 0.2, 0.3], sand: ['desert', 0, 0.05], ice: ['seaice', 1, 0.4], permafrost: ['tundra', 0.9, 0.5], wet: ['wetland', 0.1, 0.95], forest: ['forest', 0.2, 0.6], volcanic: ['volcanic', 0, 0.3], city: ['plain', 0.1, 0.4] }, NAMES = { layered: 'layered rock', column: 'soil' };
async function row(kind) {
  const K = await import(`./kinds/${kind}.mjs`), [st, cold, wet] = SITES[kind], site = JSON.parse(fs.readFileSync(new URL(`./sites/${st}.json`, import.meta.url), 'utf8')), dir = 0.25, mk = (records) => makeWorld({ kind: K, site, seed: 7, climate: { cold, wet }, records }), n = NAMES[kind] || kind;
  const L = blow('skid3').len, S = mk([blow('skid3', -Math.cos(dir) * L / 2, -Math.sin(dir) * L / 2, { n: 1, dir })]), on = (t) => [Math.cos(dir) * L * t, Math.sin(dir) * L * t], F = (W, t, o) => frame(W, { u0: on(t)[0], v0: on(t)[1], a: dir, ...o });
  const C = mk([blow('full', 0, 0, { n: 1, R: 14.6 * BH, D: 3.2 * BH })]);
  return [[`${n}: a skid, all of it, zoomed out`, F(S, 0.02, { tall: 26 * BH })], ['its start, at the usual size', F(S, -0.42, {})], ['its end', F(S, 0.44, { stand: -150 })], [`${n}: a full-power crater, tier 4`, frame(C, { u0: 0, v0: 0, a: dir })], ['zoomed out', frame(C, { u0: 0, v0: 0, a: dir, tall: 26 * BH })]];
}
const want = process.argv.slice(2), sheet = (cells, file) => { const rows = Math.ceil(cells.length / 5), im = new X.Img(1986, rows * 800, X.BG); cells.forEach(([t, p], i) => { const k = i % 5, y = Math.floor(i / 5) * 800 + (k > 2 ? 400 : 0), x = (k > 2 ? k - 3 : k) * 663; im.text(x + 6, y + 8, t, 2, [225, 225, 225]); im.blit(p, x, y + 27); }); im.save(decodeURIComponent(new URL(`./img/${file}.png`, import.meta.url).pathname.replace(/^\/(\w:)/, '$1'))); console.log(file, 'drawn'); };
if (process.argv[1].endsWith('fight.mjs')) { if (!want.length) sheet([...await row('layered'), ...await row('column')], 'fight'); else for (const k of want) sheet(await row(k), `fight-${k}`); }
