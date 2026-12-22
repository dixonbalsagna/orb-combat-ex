// The slope that lets go, big: before, and after. The drawing is kinds/cliff.mjs's; this only frames it.
// Usage: node slope.mjs [out-dir]
import * as G from './lib.mjs';
import K from './kinds/cliff.mjs';
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, resolve } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));
const out = process.argv[2] ? resolve(process.argv[2]) : here;
const span = { x0: -2200, x1: 2600, z0: -900, z1: 3000 };

function panel(x, y, w, h, state, figure) {
  const cam = G.camera({ w, h, span: 820, deg: 20, at: [250, 70, 330], dist: 1700, cy: 0.52 });
  let b = `<rect width="${w}" height="${h}" fill="${K.sky.horizon}"/>` + G.surface(cam, K, span);
  b += K.back(G, cam, K, { ...span, state, world: { craters: [], cracks: [], marks: [], pieces: [] } });
  b += G.sorted(cam, [...K.cover(G, K, { ...span, state, world: { craters: [] } }).filter((q) => q.z < 250), ...(figure ? [G.standIn(-40, 150, G.FIGHTERS[0])] : [])]);
  return `<clipPath id="p${x}_${y}"><rect x="${x}" y="${y}" width="${w}" height="${h}"/></clipPath><g clip-path="url(#p${x}_${y})"><g transform="translate(${x} ${y})">${b}</g></g><rect x="${x}" y="${y}" width="${w}" height="${h}" fill="none" stroke="#3a3f4a" stroke-width="2"/>`;
}
const body = G.text(14, 40, 'The slope that lets go', 32, { bold: true })
  + G.text(14, 70, 'A blow at the foot of a wooded slope. The bedded rock shows where the soil was; it lands below in a low tongue, blocks and trees on it.', 18)
  + panel(12, 86, 1776, 900, 'wrecked', true)
  + G.text(14, 1022, 'Before', 22, { bold: true }) + panel(12, 1036, 882, 440, 'healthy', true)
  + G.text(908, 1022, 'After a smaller blow: a slip', 22, { bold: true }) + panel(906, 1036, 882, 440, 'broken', true);
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1800" height="1488" viewBox="0 0 1800 1488"><rect width="1800" height="1488" fill="#e2e0da"/>${body}</svg>`;
writeFileSync(join(out, 'slope.svg'), svg);
if (out !== here) writeFileSync(join(out, 'slope.html'), `<!doctype html><meta charset="utf-8"><body style="margin:0">${svg}</body>`);
console.log(`slope: ${(svg.length / 1024).toFixed(0)} kB`);
