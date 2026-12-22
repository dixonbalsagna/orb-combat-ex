// Checks every kind of ground against the rules that stand. node research/planet-ground/check.mjs [kind ...]
//   1. a blow never lifts ground that has been dug: add blows one at a time, and no point inside any crater ever goes up (pieces lying loose are not ground).
//      A kind with a raised edge (it exports rim) may lift ground no blow has dug yet; a kind without one may lift nothing at all;
//   2. the order of the blows does not matter; 3. the same place read twice, alone or in a sweep, gives the same bits; 4. ground far from any blow is the healthy ground.
import fs from 'node:fs';
import { makeWorld, blow, h1, h2 } from './lib/world.mjs';
const all = fs.readdirSync(new URL('./kinds/', import.meta.url)).filter((f) => f.endsWith('.mjs') && !f.startsWith('_')).map((f) => f.slice(0, -4)), names = process.argv.slice(2).length ? process.argv.slice(2) : all;
const TYPES = ['stomp', 'slam', 'bigslam', 'body', 'trench', 'beam', 'skid1', 'skid2']; let bad = 0;
for (const name of names) {
  const kind = await import('./kinds/' + name + '.mjs'); let raised = 0, lift = 0, lifted = 0, order = 0, same = 0, far = 0, n = 0, worst = '';
  for (let s = 1; s <= 24; s++) {
    const recs = Array.from({ length: 4 }, (_, i) => blow(TYPES[Math.floor(h2(s, i, 1) * TYPES.length)], (h2(s, i, 2) - 0.5) * 700, (h2(s, i, 3) - 0.5) * 700, { n: i + 1, dir: h2(s, i, 4) * 6.28 }));
    const climate = s % 3 === 0 ? { cold: 1, wet: 0.5 } : s % 3 === 1 ? { cold: 0, wet: 0.2 } : { cold: 0, wet: 0.9 };
    const at = (r) => makeWorld({ kind, seed: s, records: r, climate, jointDir: h1(s, 9) * 3 }), Ws = [0, 1, 2, 3, 4].map((k) => at(recs.slice(0, k))), Wr = at([...recs].reverse());
    for (let k = 0; k < 900; k++) {
      const u = (h2(s, k, 7) - 0.5) * 1500, v = (h2(s, k, 8) - 0.5) * 1500, H = Ws.map((W) => W.at(u, v).h); n++;
      for (let i = 1; i < 5; i++) if (H[i] > H[i - 1] + 1e-6) { if (kind.rim && (kind.dug ? !kind.dug(Ws[i - 1], u, v) : Ws[i - 1].cut(u, v) <= 0)) { raised++; continue; } lifted++; if (H[i] - H[i - 1] > lift) { lift = H[i] - H[i - 1]; worst = `seed ${s} blow ${i} ${recs[i - 1].type}`; } }
      if (Math.abs(Wr.at(u, v).h - H[4]) > 1e-6) order++;
      if (at(recs).at(u, v).h !== H[4]) same++;
    }
    for (let k = 0; k < 40; k++) { const u = 20000 + k * 37, v = -15000 + k * 91; if (Math.abs(Ws[4].at(u, v).h - Ws[0].at(u, v).h) > 1e-6) far++; }
  }
  const ok = !lifted && !order && !same && !far; if (!ok) bad++;
  console.log(`${ok ? 'pass' : 'FAIL'}  ${name.padEnd(11)} ${n} points: lifted ${lifted}${lifted ? ` (worst ${lift.toFixed(1)} units, ${worst})` : ''}, order matters ${order}${raised ? `, edges raised on fresh ground ${raised}` : ''}, not repeatable ${same}, healthy ground changed ${far}`);
}
process.exit(bad ? 1 : 0);
