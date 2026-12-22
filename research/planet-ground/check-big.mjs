// The same rules as check.mjs on the planet's own hills and with the biggest blows, up to 8,320 across the radius. node research/planet-ground/check-big.mjs [kind ...]
import fs from 'node:fs';
import { makeWorld, blow, h2 } from './lib/world.mjs';
const SITE = { layered: 'highland', column: 'slope', rock: 'slope', sand: 'desert', ice: 'seaice', permafrost: 'tundra', wet: 'wetland', forest: 'forest', volcanic: 'volcanic', city: 'plain' };
const all = Object.keys(SITE).filter((k) => fs.existsSync(new URL(`./kinds/${k}.mjs`, import.meta.url))), names = process.argv.slice(2).length ? process.argv.slice(2) : all; let bad = 0;
const SIZES = [[1245, 'full send'], [3000, 'very big'], [8320, 'the most']];
for (const name of names) {
  const kind = await import(`./kinds/${name}.mjs`), site = JSON.parse(fs.readFileSync(new URL(`./sites/${SITE[name]}.json`, import.meta.url), 'utf8')); let lifted = 0, worst = 0, where = '', order = 0, nan = 0, n = 0; const t = Date.now();
  for (const [k, [R, label]] of SIZES.entries()) for (let s = 1; s <= 4; s++) {
    const small = ['skid3', 'trench', 'beam', 'skid4'], recs = [blow('full', (h2(s, k, 1) - 0.5) * R * 0.5, (h2(s, k, 2) - 0.5) * R * 0.5, { n: 1, R, D: Math.min(R * 0.22, 900) }), blow(small[s - 1], (h2(s, k, 3) - 0.5) * 900, (h2(s, k, 4) - 0.5) * 900, { n: 2, dir: h2(s, k, 5) * 6.28 }), blow('bigslam', (h2(s, k, 6) - 0.5) * 1200, (h2(s, k, 7) - 0.5) * 1200, { n: 3, R: 700 })];
    const at = (r) => makeWorld({ kind, site, seed: s, records: r, climate: { cold: s % 2 ? 0.9 : 0.1, wet: s > 2 ? 0.9 : 0.2 } }), orders = [[0, 1, 2], [2, 1, 0], [1, 2, 0]].map((o) => o.map((i) => recs[i])), chains = orders.map((o) => [0, 1, 2, 3].map((m) => at(o.slice(0, m))));
    for (let i = 0; i < 900; i++) {
      const u = (h2(s, i, 11 + k) - 0.5) * 3400, v = (h2(s, i, 21 + k) - 0.5) * 3400; let end = null; n++;
      for (const c of chains) { const h = c.map((W) => W.at(u, v).h); if (h.some((x) => !Number.isFinite(x))) nan++; for (let m = 1; m < 4; m++) if (h[m] > h[m - 1] + 1e-6 && !(kind.rim && (kind.dug ? !kind.dug(c[m - 1], u, v) : c[m - 1].cut(u, v) <= 0))) { lifted++; if (h[m] - h[m - 1] > worst) { worst = h[m] - h[m - 1]; where = `${label}, seed ${s}`; } } if (end === null) end = h[3]; else if (Math.abs(end - h[3]) > 1e-6) order++; }
    }
  }
  const ok = !lifted && !order && !nan; if (!ok) bad++;
  console.log(`${ok ? 'pass' : 'FAIL'}  ${name.padEnd(11)} ${n} points, three orders each: lifted ${lifted}${lifted ? ` (worst ${worst.toFixed(1)}, ${where})` : ''}, order matters ${order}, not a number ${nan}   ${Date.now() - t} ms`);
}
process.exit(bad ? 1 : 0);
