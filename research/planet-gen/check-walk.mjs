// Whether the ground steps anywhere along a walk, for the plates' own ranges and the two shapes the engine has (jagged, ribbed): node check-walk.mjs [--gap=0.5] [--every=1]
// check-seams.mjs looks where one landform hands over to the next; this one looks everywhere on its way. From 240 places on ranges of planets 3, 4 and 7 it walks 2,400 units east and north, reading every half unit, and halves a gap
// toward its larger half until it closes. What doesn't close is a step. One walk in twenty is walked again with a step planted in it, so a search that can't find one says so. At --gap=60 it misses over half of them.
import { makePlates, plateGround } from './gen/plates.mjs';
import { JAGGED, RIBBED } from './gen/game.mjs';
import { randUnit } from './lib/det.mjs';

const arg = (k, d) => Number((process.argv.find((a) => a.startsWith(`--${k}=`)) || `=${d}`).split('=')[1]), gap = arg('gap', .5), every = arg('every', 1), LEN = 2400, OPEN = .5, RAD = 4800 * 32 / (2 * Math.PI);

/** [how many steps, the highest, the steepest slope] along at(0..LEN) */
function steps(at) {
  let n = 0, worst = 0, slope = 0, prev = at(0);
  for (let m = 1; m <= Math.round(LEN / gap); m++) {
    let lo = gap * (m - 1), hi = gap * m, hl = prev, hh = at(hi); prev = hh; slope = Math.max(slope, Math.abs(hh - hl) / gap);
    for (let q = 0; q < 40 && Math.abs(hh - hl) > OPEN; q++) { const mid = (lo + hi) / 2, g = at(mid); if (Math.abs(g - hl) >= Math.abs(hh - g)) { hi = mid; hh = g; } else { lo = mid; hl = g; } }
    if (Math.abs(hh - hl) > OPEN) { n++; worst = Math.max(worst, Math.abs(hh - hl)); }
  }
  return [n, worst, slope];
}

let bad = 0;
for (const seed of [3, 4, 7]) {
  const S = makePlates(seed), read = (rg, p) => { S.ranges = rg; return plateGround(S, ...p); }, places = []; S.plainY = true;   // the engine's polar fades read plain y
  for (let k = 0; places.length < 240; k++) { const p = randUnit(seed, 9999, k), own = read(null, p); if (Math.hypot(p[0], p[2]) >= .2 && (Math.abs(read(JAGGED, p) - own) > 50 || Math.abs(read(RIBBED, p) - own) > 50)) places.push(p); }
  for (const [name, rg] of [['own', null], ['jagged', JAGGED], ['ribbed', RIBBED]]) {
    S.ranges = rg; let walks = 0, n = 0, worst = 0, slope = 0, planted = 0; const seen = { 2: 0, 3: 0, 5: 0 };
    for (let i = 0; i < places.length; i += every) {
      const u = places[i], l = Math.hypot(u[0], u[2]);
      for (const w of [[-u[2] / l, 0, u[0] / l], [-u[0] * u[1] / l, l, -u[2] * u[1] / l]]) {
        const at = (d) => { const x = u[0] + w[0] * d / RAD, y = u[1] + w[1] * d / RAD, z = u[2] + w[2] * d / RAD, k = Math.sqrt(x * x + y * y + z * z); return plateGround(S, x / k, y / k, z / k); };
        const r = steps(at); walks++; n += r[0]; worst = Math.max(worst, r[1]); slope = Math.max(slope, r[2]);
        if (walks % 20 === 0) { planted++; for (const h in seen) seen[h] += steps((d) => at(d) + (d > 1234.5 + walks * .37 ? Number(h) : 0))[0] === r[0] + 1 ? 1 : 0; }
      }
    }
    const good = n === 0 && planted > 0 && seen[5] === planted; if (!good) bad++;
    console.log(`${good ? 'ok  ' : 'FAIL'} planet ${seed}, ${name}: ${walks} walks, ${n} steps${n ? `, the highest ${worst.toFixed(1)}` : ''}; steepest slope ${slope.toFixed(1)}; planted steps found, of ${planted}: ${Object.entries(seen).map(([h, c]) => `${c} of ${h} units`).join(', ')}`);
  }
}
console.log(bad ? `${bad} FAILED` : 'no steps'); process.exit(bad ? 1 : 0);
