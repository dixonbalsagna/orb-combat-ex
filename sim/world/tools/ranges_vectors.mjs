// The numbers and the JavaScript reference for sim/world/ranges.gd, both from Research's own files (research/planet-gen/gen/game.mjs, BELTS and planet), so neither can drift from what Orb was shown.
//   node sim/world/tools/ranges_vectors.mjs data        writes the numbers into data/biomes/ranges.json and keeps the switch that file has
//   node sim/world/tools/ranges_vectors.mjs vectors     writes sim/world/tools/ranges_vectors.json
// The points are det.mjs randUnit(seed, 9999, k): the first 60 anywhere, then 240 where the ranges, with two giants among them, move the ground by more than 50 units. Heights and strengths are written as the eight bytes of
// each number (hex, little-endian), because a decimal read back can be off in its last bit.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { BELTS, planet } from '../../../research/planet-gen/gen/game.mjs';
import { randUnit } from '../../../research/planet-gen/lib/det.mjs';

// the engine's name for each number: Research's own, but for `pass`, which is a word of GDScript's. `sway` is a number of the engine's and a constant in the JavaScript
const KEYS = ['half', 'short', 'full', 'join', 'smooth', 'rangeH', 'apron', 'crestLo', 'knee', 'upCap', 'seg', 'sway', 'pass', 'low', 'stray', 'stream', 'peakScale', 'peakOct', 'peakLo', 'peakW', 'roughScale', 'roughOct', 'sRough', 'giants', 'giantH', 'giantW', 'giantY'];
// World's own number, on top of Research's (no part of the JavaScript reference: ranges_check.gd reads the chains with it at 0)
const OWN = { cross: 0.68, uneven: 0.65, swellLo: 0.55, swellHi: 1.45, breaks: 0.12, spur: 0.5, topFrom: 11000, topCap: 14000 };
const ON_THE_PLATES = ['wide', 'mountainAbove', 'highlandH'];   // numbers of option 2 that only the plates' ground reads
const numbers = Object.fromEntries(KEYS.map((k) => { const v = k === 'sway' ? BELTS.sway || 1.2 : BELTS[k]; if (typeof v !== 'number') throw Error('no number ' + k); return [k === 'pass' ? 'saddle' : k, v]; }));
for (const k in BELTS) if (!KEYS.includes(k) && !ON_THE_PLATES.includes(k)) throw Error('BELTS has a number the engine does not read: ' + k);

const root = new URL('../../../', import.meta.url), DATA = new URL('data/biomes/ranges.json', root);
if (process.argv[2] === 'data') {
  const enabled = existsSync(DATA) ? JSON.parse(readFileSync(DATA, 'utf8')).enabled : false;
  writeFileSync(DATA, JSON.stringify({
    schema: 'biomes.ranges/1',
    _about: "Mountain ranges as chains of peaks where land.json's plates close (sim/world/ranges.gd; Research's option 2, Orb's pick), in place of land.json's ranges. enabled: off, nothing here is read and no planet changes; on, every planet does. giants: how many of a planet's strongest peaks stand well above the rest. The numbers are written by sim/world/tools/ranges_vectors.mjs from research/planet-gen/gen/game.mjs, whose README says what each does ('Orb's pick on today's planets'). Lengths along and across a range are in radians and shares of its width, heights in units. cross is World's own, on top of Research's numbers: the share of what averaging took off where ranges cross that stands on top, over the height limit, so the tall summits are where ranges meet (0: none). uneven, swellLo, swellHi, breaks and spur are World\'s own too, so that no two ranges look alike: peaks spaced unevenly, high and low parts along a range, a break now and then, spurs of different lengths. topFrom and topCap: over topFrom a summit is pressed toward topCap, so that where ranges cross is no giant.",
    enabled, ...numbers, ...OWN,
  }, null, 2) + '\n');
} else if (process.argv[2] === 'vectors') {
  const hex = (a) => Buffer.from(Float64Array.from(a).buffer).toString('hex');
  const out = { _about: "The JavaScript reference for ranges_check.gd, made by ranges_vectors.mjs: the numbers, and per seed the points k of randUnit(seed, 9999, k) with the height and the strengths of the range and the rift there, as hex of little-endian doubles: with land.gd's own ranges (own), with the chains of peaks (chains) and with two giants among them (giants).", numbers, seeds: [] };
  for (const seed of [3, 4, 7]) {
    const T = { own: planet(seed, false), chains: planet(seed, false, BELTS), giants: planet(seed, false, { ...BELTS, giants: 2 }) }, ks = [], rows = { own: [], chains: [], giants: [] };
    for (let k = 0; ks.length < 300; k++) {
      const p = randUnit(seed, 9999, k), r = Object.fromEntries(Object.entries(T).map(([n, P]) => [n, [P.ground(...p), ...P.strength(...p)]]));
      if (ks.length >= 60 && Math.abs(r.giants[0] - r.own[0]) <= 50) continue;
      ks.push(k); for (const n in rows) rows[n].push(r[n]);
    }
    out.seeds.push({ seed, k: ks, ...Object.fromEntries(Object.entries(rows).map(([n, v]) => [n, { h: hex(v.map((q) => q[0])), range: hex(v.map((q) => q[1])), rift: hex(v.map((q) => q[2])) }])) });
  }
  writeFileSync(new URL('sim/world/tools/ranges_vectors.json', root), JSON.stringify(out) + '\n');
} else { console.error('usage: node sim/world/tools/ranges_vectors.mjs data | vectors'); process.exit(2); }
