// The eight kinds of rock as the fight sees them: colours from rock-kinds.json, one shape tell each, drawn as a
// pattern of (along the wall, height) so the far wall and the cut face show the same rock. Units: 75 to a body height.
import * as G from './lib.mjs';
import { readFileSync } from 'node:fs';
export const KINDS = JSON.parse(readFileSync(new URL('./rock-kinds.json', import.meta.url), 'utf8')).kinds;
const mod = (v, p) => ((v % p) + p) % p;
const PAT = {
  sea(c, x, y) {   // pillows of different sizes, none in a row: the nearest of one jittered centre to a cell
    if (y > -30) return c.light;
    const gx = Math.floor(x / 68), gy = Math.floor(y / 52);
    let best = 9, dy = 0;
    for (let i = gx - 1; i <= gx + 1; i++) for (let j = gy - 1; j <= gy + 1; j++) {
      const px = (i + 0.15 + 0.7 * G.hash(i, j, 1)) * 68, py = (j + 0.2 + 0.6 * G.hash(i, j, 2)) * 52, rr = 0.75 + 0.6 * G.hash(i, j, 3);
      const d = Math.hypot((x - px) / (40 * rr), (y - py) / (28 * rr));
      if (d < best) { best = d; dy = y - py; }
    }
    return best > 0.92 ? c.dark : best > 0.62 && dy > 3 ? c.light : c.base;
  },
  lava(c, x, y) {
    const d = -y + 9 * Math.sin(x / 47) + 6 * Math.sin(x / 19), row = Math.floor(d / 40), v = mod(d, 40);
    const cell = Math.floor(x / 150), at = (cell + 0.2 + 0.6 * G.hash(cell, row, 2)) * 150 + (v - 20) * (G.hash(cell, row, 3) - 0.5) * 1.3;
    if (G.hash(cell, row, 4) < 0.3 && Math.abs(x - at) < 4 && v > 7) return c.accent;
    return v < 7 ? c.light : v < 13 ? c.dark : c.base;
  },
  rift(c, x, y) {
    if (-y > 96 + x * 0.04 && -y < 118 + x * 0.04) return c.accent;
    const i = Math.floor(x / 36), u = mod(x, 36);
    if (u < 5 || mod(-y + G.hash(i, 5) * 140, 140) < 4) return c.dark;
    return [c.base, c.light, c.base, G.mix(c.base, c.dark, 0.5)][Math.floor(G.hash(i, 6) * 4)];
  },
  folded(c, x, y) {
    const v = -y + 46 * Math.sin(x / 74) + 14 * Math.sin(x / 33), k = mod(v, 92);
    return k < 34 ? c.base : k < 48 ? c.light : k < 76 ? c.dark : k < 82 ? c.light : c.base;
  },
  worn(c, x, y) {
    const u = x * 0.84 + y * 0.54, i = Math.floor(u / 24), v = mod(u, 24);
    return v < 4 ? c.dark : [c.base, c.base, c.light, c.dark][Math.floor(G.hash(i, 7) * 4)];
  },
  old(c, x, y) {   // huge blocks: few cracks, none level, and a coarse grain
    const tilt = -y + 0.3 * x + 4000, row = Math.floor(tilt / 230), lean = x + y * 0.55 + row * 137 + 9000, i = Math.floor(lean / 330);
    if ((mod(tilt, 230) < 5 && G.hash(i, row, 11) < 0.7) || (mod(lean, 330) < 5 && G.hash(i, row, 12) < 0.8)) return c.dark;
    const u = Math.floor(x / 22), v = Math.floor(y / 18), s = G.hash(u, v, 8), round = Math.hypot(mod(x, 22) - 11, (mod(y, 18) - 9) * 1.2) < 8;
    if (round && s < 0.05) return G.mix(c.base, c.dark, 0.45);
    if (round && s > 0.95) return c.light;
    return G.hash(i, row, 9) < 0.4 ? G.mix(c.base, c.light, 0.28) : c.base;
  },
  bed(c, x, y) {   // beds of uneven thickness that swell and pinch out; a joint here and there, never in line
    const d = -y, line = (k) => k * 34 + (G.hash(k, 17) - 0.5) * 12 + (G.hash(k, 18) < 0.45 ? 24 : 5) * Math.sin(x / (110 + 160 * G.hash(k, 19)) + 6 * G.hash(k, 20));
    let top = -1e9, k0 = 0;
    for (let k = Math.floor(d / 34) - 2; k <= Math.floor(d / 34) + 2; k++) { const v = line(k); if (v <= d && v > top) { top = v; k0 = k; } }
    const v = d - top;
    if (v < 5) return c.dark;
    const u = x + G.hash(k0, 10) * 500 + v * (G.hash(k0, 21) - 0.5) * 0.8, cell = Math.floor(u / 260);
    if (G.hash(cell, k0, 15) < 0.14 && Math.abs(u - (cell + 0.15 + 0.7 * G.hash(cell, k0, 16)) * 260) < 2.5) return c.dark;
    const t = G.hash(k0, 22);
    return v < 10 ? c.light : t < 0.28 ? G.mix(c.base, c.dark, 0.34) : t < 0.45 ? G.mix(c.base, c.light, 0.6) : c.base;
  },
  river(c, x, y) {
    const k = mod(-y + 8, 160);
    if (k < 84) return mod(x * 0.3 + y + Math.floor(-y / 160) * 40, 44) < 4 && k > 18 ? G.mix(c.base, c.light, 0.2) : c.base;
    return k < 108 ? c.light : k < 114 ? c.dark : k < 160 ? c.dark : c.base;
  },
};
// hole shapes: the same size for all eight; the steps in the wall are part of each tell
export const SHAPE = {
  sea: { rough: 0.1, sides: 30 }, lava: { rough: 0.3, sides: 26, ledges: [100] }, rift: { rough: 0.24, sides: 22 }, folded: { rough: 0.22, sides: 20 },
  worn: { rough: 0.26, sides: 24 }, old: { rough: 0.16, sides: 13 }, bed: { rough: 0.12, sides: 26, ledges: [45, 90, 135, 180] }, river: { rough: 0.3, sides: 28, ledges: [84, 160], ragged: true },
};
export const pattern = (kind, x, y) => PAT[kind.short](kind, x, y);
// loose pieces: boxes { x, z, w, d, h, rot, seed } round the rim and on the floor
export function pieces(short, R) {
  const r = G.rng(40 + KINDS.findIndex((k) => k.short === short));
  const of = { sea: [10, 34, 30, 16, 14], lava: [70, 16, 22, 26, 44], rift: [30, 24, 10, 40, 80], folded: [8, 30, 30, 18, 20], worn: [14, 40, 30, 8, 10], old: [10, 90, 90, 30, 40], bed: [16, 46, 24, 16, 8], river: [12, 56, 40, 24, 16] }[short];
  const [n, w0, w1, h0, h1] = of;
  return Array.from({ length: n }, (_, i) => {
    const a = 0.12 + r() * 2.9, onRim = i % 3 !== 0, d = onRim ? 1.04 + r() * 0.14 : 0.3 + r() * 0.5;
    const w = w0 + r() * w1;
    return { x: Math.cos(a) * R * d, z: Math.max(150, Math.sin(a) * R * d), w, d: short === 'rift' ? 30 : Math.max(30, w * 0.8), h: h0 + r() * h1, rot: r() * 3, seed: i };
  }).filter((b) => Math.abs(b.x) > 120 || b.z > 260);
}
