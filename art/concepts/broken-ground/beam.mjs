// A beam's cut beside a skid's trench, on the same ground (docs/art/crater-wall-bands.md, "A beam's trench is burnt").
// Usage: node beam.mjs <kind> [out-dir]
import * as G from './lib.mjs';
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, resolve } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));
const id = process.argv[2], out = process.argv[3] ? resolve(process.argv[3]) : here;
const K = (await import(`./kinds/${id}.mjs`)).default;
const BURN = { rock: ['#463a37'], paving: ['#463a37'], soil: ['#40322a'], forest: ['#40322a'], wetland: ['#40322a'], sand: ['#4f6b5e', '#a9c4b0'], ice: ['#3d6f86', '#b8dde8'] };
const [burn, streak] = BURN[id] || BURN.rock;
const scorch = G.mix(burn, K.surface.base, 0.35);   // the ground singed beside the cut

const skid = { x0: -560, x1: 330, z: 0, skew: 40, half: 120, depth: 165, rim: K.crater?.rim ?? 0.6, ...(K.trench || {}) };
const beam = { ...skid, x0: -2200, x1: 2200, z: -700, skew: 1400, even: true, half: skid.half * 0.8, depth: skid.depth * 0.6, rim: 0.5, rough: id === 'sand' ? 0.02 : 0.12, segs: 64, profile: [[1, 0], [0.82, 0.72], [0.6, 1], [0, 1]], floor: burn };
// the same beds, mixed toward the burn
const burnt = { ...K, layers: K.layers.map((l) => ({ ...l, tones: l.tones.map((t) => G.mix(t, burn, 0.45)) })), rim: { ...(K.rim || {}), tone: scorch, tones: null } };
const span = { x0: -3200, x1: 3200, z0: -900, z1: 3600 };

function panel(y, h, T, KK, isBeam) {
  const cam = G.camera({ w: 1776, h, span: 1340, deg: 40, at: [-40, -60, 20], dist: 1800, cy: 0.52 });
  let b = `<rect width="${cam.w}" height="${cam.h}" fill="${K.sky.horizon}"/>` + G.surface(cam, K, span);
  if (K.paint) b += K.paint(G, cam, K, { ...span, state: 'trench', world: { craters: [], cracks: [], marks: [], pieces: [] } });
  const cover = K.cover ? K.cover(G, K, { ...span, state: 'trench', world: { craters: [] } }).filter((q) => Math.abs(q.z - T.z - (T.skew || 0) * (q.x - T.x0) / (T.x1 - T.x0)) > T.half * 2.4) : [];
  if (isBeam) {
    for (const side of [-1, 1]) {   // the scorch strip: hard-edged, ragged, in tongues
      const at = Array.from({ length: 121 }, (_, i) => G.trenchAt(T, i / 120));
      const reach = (i) => 1.3 + G.hash(i, side + 2, 51) * 0.22 + (i % 5 === 2 ? G.hash(i, side + 2, 57) * 0.75 : 0);
      b += G.poly(cam, [...at.map((q) => [q.x, 0, q.z + side * q.half * 1.02]), ...at.map((q, i) => [q.x + (i % 5 === 2 ? 40 : 0), 0, q.z + side * q.half * reach(i)]).reverse()], scorch);
    }
    b += G.trench(cam, KK, T);
    if (streak) {   // one hard pale streak along the floor, never outside the cut
      const at = Array.from({ length: 41 }, (_, i) => G.trenchAt(T, i / 40));
      const open = [...at.map((q) => [q.x, q.h, q.z - q.half * 0.96]), ...at.map((q) => [q.x, q.h, q.z + q.half * 0.96]).reverse()];
      b += `<clipPath id="s${y}"><path d="${G.path(open.map(cam.proj))}"/></clipPath><g clip-path="url(#s${y})">` + G.poly(cam, [...at.map((q) => [q.x, -q.depth, q.z + q.half * 0.08]), ...at.map((q, i) => [q.x, -q.depth, q.z + q.half * (0.26 + G.hash(i, 3, 53) * 0.08)]).reverse()], streak) + '</g>';
    }
    b += G.sorted(cam, [...cover, G.standIn(-570, -190, G.FIGHTERS[0])]);
  } else {
    b += G.trenchMarks(cam, KK, T) + G.trench(cam, KK, T) + G.sorted(cam, cover) + G.sorted(cam, [...G.trenchPieces(KK, T), G.standIn(-570, -190, G.FIGHTERS[0])]);
  }
  return `<clipPath id="p${y}"><rect x="12" y="${y}" width="1776" height="${h}"/></clipPath><g clip-path="url(#p${y})"><g transform="translate(12 ${y})">${b}</g></g><rect x="12" y="${y}" width="1776" height="${h}" fill="none" stroke="#3a3f4a" stroke-width="2"/>`;
}
const body = G.text(14, 40, `${K.title}: a beam’s cut and a skid’s trench`, 32, { bold: true })
  + G.text(14, 70, 'The same ground, the same camera. The beam burns what it takes; the body only pushes it.', 18)
  + G.text(14, 112, 'A beam’s cut, cold: burnt floor, the beds showing faintly, a scorched strip each side, no loose pieces', 22, { bold: true }) + panel(126, 660, beam, burnt, true)
  + G.text(14, 826, 'A skidding body’s trench: clean earth and stone, loose pieces, a heap where it stopped', 22, { bold: true }) + panel(840, 660, skid, K, false);
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1800" height="1512" viewBox="0 0 1800 1512"><rect width="1800" height="1512" fill="#e2e0da"/>${body}</svg>`;
writeFileSync(join(out, `${id}-beam.svg`), svg);
if (out !== here) writeFileSync(join(out, `${id}-beam.html`), `<!doctype html><meta charset="utf-8"><body style="margin:0">${svg}</body>`);
console.log(`${id}-beam: ${(svg.length / 1024).toFixed(0)} kB`);
