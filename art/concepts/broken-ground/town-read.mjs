// Origin: how a fighter reads in front of the two towns of towns.mjs (deterministic, Node only). Written by the Art
// Director session (Claude, claude-sonnet-5-6), 2026-12-22. Same floors and sky keys as ../sky/ground-check.mjs, over
// the house walls instead of the ground: body 15, aura 20 (14 under a colour-vision simulation).
// Run from the repo root:  node art/concepts/broken-ground/town-read.mjs
import { KINDS } from './rockkinds.mjs';
import { PLANETS, paints } from './towns.mjs';
import { VISIONS, AURAS, FLOOR, worst } from '../sky/ground-check.mjs';
import { BODY } from '../sky/world.mjs';

const f = (x) => x.toFixed(1);
for (const pl of PLANETS) {
  const kind = KINDS.find((k) => k.short === pl.kind);
  for (const local of [true, false]) {
    const P = paints(pl, kind, local), walls = [P.courses[0]];   // the main wall; thin courses are left out
    console.log(`\n${pl.kind}, ${local ? 'own stone' : pl.today.name} (wall ${walls.join(' ')})`);
    for (const who of ['P', 'A']) {
      const body = Math.min(...walls.map((w) => worst(BODY[who === 'P' ? 'protagonist' : 'rival'], w, 'default', true)[0]));
      const bodySim = Math.min(...VISIONS.slice(1).flatMap((v) => walls.map((w) => worst(BODY[who === 'P' ? 'protagonist' : 'rival'], w, v, true)[0])));
      const auras = VISIONS.map((v) => { const a = Math.min(...walls.map((w) => worst(AURAS[v][who], w, v)[0])); return `${v} ${f(a)}${a < FLOOR.aura(v) ? ' LOW' : ''}`; });
      console.log(`  ${who} body ${f(body)}${body < FLOOR.body ? ' LOW' : ''} (simulated worst ${f(bodySim)}); aura ${auras.join(', ')}`);
    }
  }
}
