// The numbers in ../ground-read.md. Node only, with Art's own colour code (CIEDE2000; Machado 2009 at full strength;
// Art's world light per sky key). Run from the repo root:  node docs/accessibility/tools/ground_read.mjs
// Accessibility & Localization, 2026-12-22.
import { readFileSync } from 'node:fs';
import { WORLD, tinted, dE00 } from '../../../art/concepts/sky/world.mjs';
import { simulate } from '../../../art/concepts/sky/colour.mjs';
import { KEYS } from '../../../art/concepts/sky/keys.mjs';

const json = (p) => JSON.parse(readFileSync(new URL('../../../' + p, import.meta.url), 'utf8'));
const hx = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16));
const mix = (a, b, t) => '#' + hx(a).map((v, i) => Math.round(v + (hx(b)[i] - v) * t).toString(16).padStart(2, '0')).join('');
const VIS = ['default', 'protan', 'deutan', 'tritan'];
const d = (a, b, v) => (v === 'default' ? dE00(a, b) : dE00(simulate(a, v), simulate(b, v)));
const lit = (c) => mix(c, '#fff4dc', 0.15), shaded = (c) => mix(c, '#0d0f18', 0.3);
const f1 = (x) => x.toFixed(1);

// Grounds: [name, base tone, the other tones it is drawn with]
const rocks = json('art/concepts/broken-ground/rock-kinds.json').kinds;
const grounds = rocks.map((k) => [k.name, k.base, [k.light, k.dark, lit(k.base), shaded(k.base), ...(k.accent ? [k.accent] : [])]]);
for (const [n, c] of [['Grass', '#4e7c36'], ['Sand', '#d8b868'], ['Snow', '#ebe8e2']]) grounds.push([n, c, [lit(c), shaded(c)]]);
// the covers as the dusk throw pictures draw them (dimmed by hand, so no sky tint on top)
const dusk = ['#9aa6c0', '#a9b4ca', '#8793ae', '#6f7b98', '#465a39', '#566c43'];

// Torsos: the two in the build (data/fighters/*/fighter.json), the four on the turnaround sheets, and each sheet's pale gear
const build = { P: '#3d8fdc', A: '#a52a2a' };
const sheet = { P: '#1a3d46', A: '#2a2043', E: '#2a2f1e', C: '#3a161c' };
const pale = { P: '#c4ece6', A: '#cbd3e2', E: '#e0deb8', C: '#cfc7cb' };

console.log('Base tone at noon, torso under 15 (P, A as built; E, C from the sheets)');
const four = { P: build.P, A: build.A, E: sheet.E, C: sheet.C };
for (const [name, base, rest] of grounds) {
  const cells = VIS.map((v) => Object.entries(four).map(([id, col]) => [id, d(col, base, v)]).filter(([, x]) => x < 15).map(([id, x]) => `${id} ${f1(x)}`).join(', ') || '.');
  const band = Object.entries(four).filter(([, col]) => !VIS.some((v) => d(col, base, v) < 15))
    .map(([id, col]) => [id, Math.min(...VIS.flatMap((v) => rest.map((c) => d(col, c, v))))]).filter(([, x]) => x < 10).map(([id, x]) => `${id} ${f1(x)}`).join(', ') || '.';
  console.log(`| ${name} | ${cells.join(' | ')} | ${band} |`);
}
console.log('\nSheet torsos of P and A, base tone at noon, under 15');
for (const id of ['P', 'A']) for (const [name, base] of grounds) {
  const bad = VIS.map((v) => [v, d(sheet[id], base, v)]).filter(([, x]) => x < 15).map(([v, x]) => `${v} ${f1(x)}`);
  if (bad.length) console.log(' ', id, name, bad.join(', '));
}

// Every tone, every vision, every sky key: how often the torso alone is under 15, and how often torso and pale piece both are
const tones = [...grounds.flatMap(([n, base, rest]) => [base, ...rest].map((c) => [n, c, true])), ...dusk.map((c) => ['dusk drawing', c, false])];
const count = (torso, part) => {
  let alone = 0, both = 0, total = 0;
  for (const [, c, tint] of tones) for (const v of VIS) for (const key of tint ? KEYS.map((k) => k.id) : ['noon']) {
    const g = tint ? tinted(c, WORLD[key].ground) : c;
    const body = (h) => (tint ? tinted(h, WORLD[key].bodies) : h);
    total++;
    if (d(body(torso), g, v) < 15) { alone++; if (d(body(part), g, v) < 15) both++; }
  }
  return `torso alone ${alone} of ${total}; with the pale part, both ${both}`;
};
console.log('\nAll tones, visions and keys');
for (const id of ['P', 'A']) console.log(' ', id, 'as built:', count(build[id], pale[id]));
for (const id of ['P', 'A', 'E', 'C']) console.log(' ', id, 'sheet:', count(sheet[id], pale[id]));

console.log('\nEnergy (data/art/energy-lanes.json): whole sprite under Art\'s floor (20, or 14 simulated), and the main colour alone on base tones');
let fails = 0;
const worstMain = {};
for (const [id, lane] of Object.entries(json('data/art/energy-lanes.json').lanes)) for (const [name, base, rest] of grounds) for (const v of VIS) for (const k of KEYS) {
  for (const p of Object.values(lane.kinds)) {
    for (const c of [base, ...rest]) if (Math.max(...[p.core, p.main, p.edge].map((h) => d(h, tinted(c, WORLD[k.id].ground), v))) < (v === 'default' ? 20 : 14)) fails++;
    const x = d(p.main, tinted(base, WORLD[k.id].ground), v);
    if (!worstMain[id] || x < worstMain[id][0]) worstMain[id] = [x, name, v, k.id];
  }
}
console.log('  whole-sprite fails:', fails);
for (const [id, [x, ...at]] of Object.entries(worstMain)) console.log(' ', id, 'main alone, worst', f1(x), at.join(' '));

console.log('\nAuras on base tones at noon, under 20 (typical) or 14 (simulated)');
const presets = json('data/art/colour-vision.json').presets;
const auras = { default: ['#8fd6ff', '#9a80d8'] };
for (const v of VIS.slice(1)) auras[v] = [presets[v].protagonist.aura, presets[v].rival.aura];
for (const [name, base] of [...grounds, ['dusk snow drawing', '#9aa6c0']]) for (const v of VIS) auras[v].forEach((c, i) => {
  const x = d(c, base, v);
  if (x < (v === 'default' ? 20 : 14)) console.log(' ', name, 'PA'[i], v, c, f1(x));
});

console.log('\nThe throw pictures\' two covers (base tone), the build\'s torsos under 15');
for (const [name, c] of [['turf', '#465a39'], ['snow', '#9aa6c0']]) for (const [id, col] of Object.entries(build)) {
  const bad = VIS.map((v) => [v, d(col, c, v)]).filter(([, x]) => x < 15).map(([v, x]) => `${v} ${f1(x)}`);
  if (bad.length) console.log(' ', name, id, bad.join(', '));
}
