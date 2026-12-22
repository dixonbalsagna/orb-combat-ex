// Every kind side by side under the same blow: once in its own colours, once all in one grey. If two greys look alike, their shapes are not different enough. node research/planet-ground/sheet.mjs
import fs from 'node:fs';
import { makeWorld, blow } from './lib/world.mjs';
import * as X from './lib/draw.mjs';
const K = [['layered', 'highland', { cold: 0.2, wet: 0.3 }], ['rock', 'highland', { cold: 0.2, wet: 0.3 }], ['volcanic', 'volcanic', { cold: 0, wet: 0.3 }], ['sand', 'desert', { cold: 0, wet: 0.05 }], ['column', 'plain', { cold: 0.1, wet: 0.5 }], ['wet', 'wetland', { cold: 0.1, wet: 0.95 }], ['forest', 'forest', { cold: 0.2, wet: 0.6 }], ['permafrost', 'tundra', { cold: 0.9, wet: 0.5 }], ['ice', 'seaice', { cold: 1, wet: 0.4 }], ['city', 'plain', { cold: 0.1, wet: 0.4 }]];
const only = process.argv.slice(2), list = K.filter(([n]) => (!only.length || only.includes(n)) && fs.existsSync(new URL(`./kinds/${n}.mjs`, import.meta.url))), px = 380, cols = 5, rows = Math.ceil(list.length / cols), out = (f) => decodeURIComponent(new URL(`./img/${f}.png`, import.meta.url).pathname.replace(/^\/(\w:)/, '$1'));
const A = new X.Img(cols * (px + 6), rows * (px + 26), X.BG), B = new X.Img(cols * (px + 6), rows * (px + 26), X.BG);
for (const [i, [name, site, climate]] of list.entries()) {
  const kind = await import(`./kinds/${name}.mjs`), S = JSON.parse(fs.readFileSync(new URL(`./sites/${site}.json`, import.meta.url), 'utf8')), W = makeWorld({ kind, site: S, seed: 7, climate, records: [blow('bigslam', 0, 0, { n: 1, R: 480 })] });
  const F = X.read(W, 0, 0, 1700, 2.1), x = (i % cols) * (px + 6), y = Math.floor(i / cols) * (px + 26), o = { w: px, h: px, dist: 1180, pitch: 0.82, yaw: -1.1 };
  A.blit(X.view(F, o), x, y + 22); A.text(x + 6, y + 4, name, 2, [225, 225, 225]);
  const g = [150, 150, 154], G = { ...F, A: F.A.map((r) => ({ ...r, mat: g, pmat: g, wetMat: [70, 78, 92], crackMat: g })), W: { ...W, mat: () => g } }; B.blit(X.view(G, o), x, y + 22); B.text(x + 6, y + 4, name, 2, [225, 225, 225]);
}
A.save(out('all-kinds')); B.save(out('all-kinds-grey')); console.log('drawn', list.map((x) => x[0]).join(' '));
