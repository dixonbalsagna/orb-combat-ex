// Puts the planets the toy shows into index.html, so the toy opens from disk with nothing to load.
//
//   node prototype/campaign-toy/tools/embed-planets.mjs
//
// Reads  docs/world/campaign-map-data/planet-*.json     World's export from the real generator
//        docs/narrative/place-name-samples.md           Narrative's names for those five planets
// Writes the block <script id="planets"> ... </script> inside prototype/campaign-toy/index.html
//
// Only what the maps draw is kept: the whole-planet map, the places, where each opening ring starts
// and heads, the named regions and ranges, and the tallest peaks. Names: planet 7's nine canon names
// are marked as canon; every other name is Narrative's sample and is NOT final (Legal has not screened it).
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');
const DIR = path.join(ROOT, 'docs/world/campaign-map-data');
const FILES = ['planet-7-medium', 'planet-12-medium', 'planet-3-medium', 'planet-13-small', 'planet-17-big'];

// Narrative's page: one section a planet, each list in the order of World's ids (cities, then towns),
// regions as ocean, plains, forest, desert, ranges largest first, peaks tallest first. Bold marks a canon name.
const md = fs.readFileSync(path.join(ROOT, 'docs/narrative/place-name-samples.md'), 'utf8');
function namesFor(seed) {
  const m = md.match(new RegExp('## Planet ' + seed + ' \\(([^]*?)(?=\\n## |$)'));
  if (!m) throw new Error('no names for planet ' + seed);
  const list = label => {
    const l = m[1].match(new RegExp('\\*\\*' + label + ':\\*\\*\\s*(.*)')) || m[1].match(new RegExp('\\*\\*' + label + '\\*\\*[^:\\n]*:\\s*(.*)'));
    if (!l) throw new Error('planet ' + seed + ': no ' + label);
    return l[1].split(',').map(s => s.trim().replace(/\s*\([^)]*\)$/, '')).map(s => ({ name: s.replace(/\*\*/g, ''), canon: /^\*\*/.test(s) }));
  };
  return { regions: list('Regions'), ranges: list('Mountain ranges'), peaks: list('Peaks'), cities: list('Cities'), towns: list('Towns') };
}

const r2 = x => Math.round(x * 100) / 100;
const planets = {};
for (const f of FILES) {
  const w = JSON.parse(fs.readFileSync(path.join(DIR, f + '.json'), 'utf8')), P = w.planet, nm = namesFor(P.seed);
  const cities = w.places.filter(p => p.kind === 'city').sort((a, b) => a.id - b.id), towns = w.places.filter(p => p.kind === 'town').sort((a, b) => a.id - b.id);
  if (cities.length !== nm.cities.length || towns.length !== nm.towns.length) throw new Error(`${f}: ${cities.length} cities and ${towns.length} towns, but ${nm.cities.length} and ${nm.towns.length} names`);
  const named = new Map();
  cities.forEach((p, i) => named.set(p.id, nm.cities[i]));
  towns.forEach((p, i) => named.set(p.id, nm.towns[i]));
  for (const p of w.places) if (p.name && named.get(p.id).name !== p.name) throw new Error(`${f}: place ${p.id} is ${p.name} for World and ${named.get(p.id).name} for Narrative`);
  planets[f] = {
    seed: P.seed, size: P.size, name: P.canonName || null, ringColumns: P.ringColumns, radiusUnits: P.radiusUnits,
    surface: { w: w.surface.width, h: w.surface.height, legend: w.surface.legend, step: w.surface.heightStepUnits, biome: w.surface.biomeRows, height: w.surface.heightRows },
    // id, c or t, lat, lon, radius in units, ground, name, canon (1 or 0), landmark
    // Bellgate's landmark is the Clock Tower (the EP, 10 December; World's file still says Bell Tower)
    places: w.places.map(p => [p.id, p.kind[0], p.lat, p.lon, p.radius, p.ground, named.get(p.id).name, named.get(p.id).canon ? 1 : 0, p.landmark === 'Bell Tower' ? 'Clock Tower' : p.landmark || '']),
    rings: w.rings.map(r => [r.line[0][0], r.line[0][1], r.line[1][0], r.line[1][1]]), // where it starts, and a point just along it
    regions: w.regions.slice(0, 4).map((r, i) => [nm.regions[i].name, r2(r.lat), r2(r.lon), nm.regions[i].canon ? 1 : 0]),
    ranges: w.mountainRanges.slice(0, 3).map((r, i) => [nm.ranges[i].name, r2(r.lat), r2(r.lon), nm.ranges[i].canon ? 1 : 0]),
    peaks: w.peaks.slice(0, 14).map(k => [r2(k.lat), r2(k.lon), Math.round(k.height)]),
  };
}
const json = JSON.stringify({ note: 'Made by tools/embed-planets.mjs from World\'s planet files and Narrative\'s name samples. Do not edit by hand.', order: FILES, planets });
const file = path.join(ROOT, 'prototype/campaign-toy/index.html');
const html = fs.readFileSync(file, 'utf8');
const re = /(<script id="planets" type="application\/json">)[^]*?(<\/script>)/;
if (!re.test(html)) throw new Error('index.html has no planets block');
fs.writeFileSync(file, html.replace(re, (_, a, b) => a + json + b));
console.log('embedded', FILES.length, 'planets,', (json.length / 1024).toFixed(0), 'KB');
