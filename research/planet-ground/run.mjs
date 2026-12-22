// The same blows on every kind of ground, as pictures. node research/planet-ground/run.mjs <kind> [--quick] [--only pair,blows,full]
//   img/<kind>-pair.png   a big blow beside an older one: slanted view and the cut-through under it
//   img/<kind>-blows.png  stomp, slam, big slam, thrown body, trench, beam: from above, with the cut-through (across the long ones)
//   img/<kind>-full.png   a full-power crater from high up, with three smaller ones overlapping it
import fs from 'node:fs';
import { makeWorld, blow } from './lib/world.mjs';
import { read, view, plan, section, Img, BG } from './lib/draw.mjs';
const [name, ...rest] = process.argv.slice(2), quick = rest.includes('--quick'), only = (rest[rest.indexOf('--only') + 1] || '').split(','), want = (k) => !rest.includes('--only') || only.includes(k);
const SITE = { layered: 'highland', rock: 'highland', sand: 'desert', ice: 'seaice', permafrost: 'tundra', wet: 'wetland', forest: 'forest', volcanic: 'volcanic', city: 'plain' };
const CLIMATE = { layered: { cold: 0.2, wet: 0.3 }, rock: { cold: 0.2, wet: 0.3 }, sand: { cold: 0, wet: 0.05 }, ice: { cold: 1, wet: 0.4 }, permafrost: { cold: 0.9, wet: 0.5 }, wet: { cold: 0.1, wet: 0.95 }, forest: { cold: 0.2, wet: 0.6 }, volcanic: { cold: 0, wet: 0.4 }, city: { cold: 0.1, wet: 0.5 } };
const kind = await import('./kinds/' + name + '.mjs'), out = (f) => decodeURIComponent(new URL('./img/' + name + '-' + f + '.png', import.meta.url).pathname.replace(/^\/(\w:)/, '$1'));
const site = JSON.parse(fs.readFileSync(new URL('./sites/' + SITE[name] + '.json', import.meta.url), 'utf8')), base = { kind, site, seed: 7, climate: CLIMATE[name] };
const q = quick ? 2 : 1, t0 = Date.now();
if (want('pair')) {
  const W = makeWorld({ ...base, records: [blow('bigslam', -340, 60, { n: 1, R: 400 }), blow('bigslam', 330, -60, { n: 2, R: 520 })] });
  const im = new Img(1200, 860, BG), F = read(W, 20, 0, 1900, 2 * q); im.blit(view(F, { w: 1200, h: 620, dist: 1250, pitch: 0.55 }), 0, 0); im.blit(section(W, { u0: 0, a: -0.18, len: 1900, w: 1200, h: 235 }), 0, 625); im.save(out('pair'));
}
if (want('blows')) {
  const L = [['stomp', 420], ['slam', 900], ['bigslam', 1500], ['body', 1300], ['trench', 1700], ['beam', 1700]], im = new Img(6 * 330, 520, BG);
  L.forEach(([t, size], i) => {
    const W = makeWorld({ ...base, records: [blow(t, t === 'body' ? -220 : t === 'trench' ? -540 : t === 'beam' ? -570 : 0, 0, { n: i + 1, dir: 0.0 })] }), F = read(W, 0, 0, size, size / (quick ? 220 : 440));
    im.blit(plan(F, { px: 320 }), i * 330 + 5, 24); im.blit(section(W, { a: t === 'trench' || t === 'beam' ? Math.PI / 2 : 0, len: t === 'trench' || t === 'beam' ? 700 : size, w: 320, h: 165 }), i * 330 + 5, 350); im.text(i * 330 + 8, 5, `${t} ${size} across`, 2, [220, 220, 220]);
  }); im.save(out('blows'));
}
if (want('full')) {
  const W = makeWorld({ ...base, records: [blow('full', 0, 0, { n: 1 }), blow('bigslam', 900, 500, { n: 2 }), blow('slam', 700, 900, { n: 3 }), blow('slam', -500, 300, { n: 4 })] }), F = read(W, 0, 0, 4600, 5 * q);
  const im = new Img(1200, 860, BG); im.blit(view(F, { w: 1200, h: 620, dist: 3300, pitch: 0.75 }), 0, 0); im.blit(section(W, { a: 0.3, len: 4600, w: 1200, h: 235 }), 0, 625); im.save(out('full'));
}
console.log(name, 'pictures in', Date.now() - t0, 'ms');
