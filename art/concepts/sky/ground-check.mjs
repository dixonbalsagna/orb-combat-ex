// Origin: the fighters' readability check over the broken ground: the eight rocks and three covers (deterministic, Node only).
// Written by the Art Director session (Claude, claude-sonnet-5-6), 2026-12-22, on Accessibility's ask (docs/accessibility/ground-read.md).
// Same rule as the biome check in world.mjs checks(): a body 15 or more from the tinted ground at every sky key and mood, the auras (never dimmed)
// 20 or more, or 14 under each colour-vision simulation with that preset's auras. Run from the repo root:  node art/concepts/sky/ground-check.mjs
import { readFileSync } from 'node:fs';
import { WORLD, WORLD_MOOD, BODY, tinted, dE00 } from './world.mjs';
import { simulate } from './colour.mjs';
import { KEYS } from './keys.mjs';

const json = (p) => JSON.parse(readFileSync(new URL('../../../' + p, import.meta.url), 'utf8'));
export const ROCKS = json('art/concepts/broken-ground/rock-kinds.json').kinds.map((k) => [k.name, k.base]);
// the main top tone of each cover as fightview.mjs draws it by day
export const COVERS = [['turf', '#4f6a39'], ['dry crust', '#d2aa66'], ['snow', '#e8eef6']];
export const VISIONS = ['default', 'protan', 'deutan', 'tritan'];
const presets = json('data/art/colour-vision.json').presets;
export const AURAS = { default: { P: '#8fd6ff', A: '#9a80d8' } };
for (const v of VISIONS.slice(1)) AURAS[v] = { P: presets[v].protagonist.aura, A: presets[v].rival.aura };
export const FLOOR = { body: 15, aura: (v) => (v === 'default' ? 20 : 14) };
const see = (c, v) => (v === 'default' ? c : simulate(c, v));
const MOODS = [null, 'frenzy', 'ruin'];

// every ground tone as it can be seen: [key, mood, colour]
export function skins(hex) {
  const out = [];
  for (const k of KEYS) for (const mood of MOODS) out.push([k.id, mood ?? 'calm', tinted(hex, WORLD[k.id].ground, mood ? WORLD_MOOD[mood].ground : null)]);
  return out;
}
// the worst distance of one colour from one ground, under one vision; body: true tints the colour as a body
export function worst(colour, hex, v, body = false) {
  let w = [99, '', ''];
  for (const [key, mood, g] of skins(hex)) {
    const c = body ? tinted(colour, WORLD[key].bodies, mood === 'calm' ? null : WORLD_MOOD[mood].bodies) : colour;
    const d = dE00(see(c, v), see(g, v));
    if (d < w[0]) w = [d, key, mood];
  }
  return w;
}
export function groundChecks(auras = AURAS) {
  const rows = [];
  for (const [ground, hex] of [...ROCKS, ...COVERS]) for (const v of VISIONS) for (const who of ['P', 'A']) {
    const [a, ak, am] = worst(auras[v][who], hex, v), [b, bk, bm] = worst(BODY[who === 'P' ? 'protagonist' : 'rival'], hex, v, true);
    const noon = dE00(see(auras[v][who], v), see(hex, v));
    rows.push({ ground, vision: v, who, aura: a, auraAt: `${ak} ${am}`, auraNoon: noon, auraFails: a < FLOOR.aura(v), body: b, bodyAt: `${bk} ${bm}`, bodyFails: b < FLOOR.body });
  }
  return rows;
}

if (process.argv[1] && process.argv[1].endsWith('ground-check.mjs')) {
  const rows = groundChecks(), f = (x) => x.toFixed(1);
  console.log('AURAS under the floor (worst over every sky key and mood; noon shown beside)');
  for (const r of rows.filter((r) => r.auraFails)) console.log(`  ${r.who} ${r.vision.padEnd(7)} ${AURAS[r.vision][r.who]} on ${r.ground}: ${f(r.aura)} at ${r.auraAt}, noon ${f(r.auraNoon)}`);
  console.log('BODIES under 15 (worst over every sky key and mood)');
  for (const r of rows.filter((r) => r.bodyFails)) console.log(`  ${r.who} ${r.vision.padEnd(7)} on ${r.ground}: ${f(r.body)} at ${r.bodyAt}`);
  console.log(`rows ${rows.length}; aura fails ${rows.filter((r) => r.auraFails).length}; body fails ${rows.filter((r) => r.bodyFails).length}`);
}
