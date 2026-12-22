// Is there a step in the ground where one landform hands over to the next? The formula only reads the plate edges near a place, and along a
// range only the nearest peak, so every such choice must change hands where both sides stand at the same height. This walks random short
// lines, finds each change of hands (which edges are read, which peak), closes in on it to the last digit, and measures the step there.
// A check that only looks for steep places misses these: it reported none while the ranges had steps of up to 11 units.
//   node research/planet-gen/check-seams.mjs [lines a seed, 60000]
import fs from 'node:fs';
import { RANGES, JAGGED, JAGGED_B, RIBBED } from './gen/game.mjs';
import { randUnit, unit3 } from './lib/det.mjs';
const N = +(process.argv[2] || 60000), here = new URL('./', import.meta.url).href;
let src = fs.readFileSync(new URL('./gen/plates.mjs', import.meta.url), 'utf8').replace(/from '\.\.\/lib/g, `from '${here}lib`).replace(/from '\.\//g, `from '${here}gen/`);
const mark = (after, add) => { const m = src.match(after); if (!m) throw Error('gen/plates.mjs has changed: ' + after); src = src.replace(m[0], () => m[0] + add); };
mark(/ {4}if \(xw > [^\n]*continue;/, ' S.hand += (a * 7919 + b * 104729) * 3.7;');   // the edges read here
mark(/j = Math\.floor\(t\), r = draw\(seed, rg\.stream[^\n]*;/, ' S.hand += j * 1.37;');   // the peak read here
const M = await import('data:text/javascript;base64,' + Buffer.from(src).toString('base64'));
let bad = 0;
for (const [name, rg] of [['plates as they are', null], ['rounded peaks', RANGES], ['jagged peaks', JAGGED], ['separate peaks (3b)', JAGGED_B], ['ribbed peaks (4)', RIBBED]]) {
  let n = 0, over = 0, worst = 0;
  for (let seed = 1; seed <= 12; seed++) {
    const S = M.makePlates(seed); S.ranges = rg; S.plainY = true;
    const at = (p) => { S.hand = 0; const h = M.plateGround(S, ...p); return [h, S.hand]; };
    for (let i = 0; i < N; i++) {
      let a = randUnit(93, 6, i), d = randUnit(94, 7, i), c = unit3(a[0] + d[0] * 0.03, a[1] + d[1] * 0.03, a[2] + d[2] * 0.03), A = at(a), C = at(c);
      if (A[1] === C[1]) continue;
      for (let k = 0; k < 46; k++) { const m = unit3(a[0] + c[0], a[1] + c[1], a[2] + c[2]), H = at(m); if (H[1] === A[1]) { a = m; A = H; } else { c = m; C = H; } }
      const step = Math.abs(A[0] - C[0]); n++; if (step > 0.01) over++; if (step > worst) worst = step;
    }
  }
  bad += over; console.log(`${name}: ${n} changes of hands, ${over} with a step over a hundredth of a unit, worst ${worst.toFixed(4)}`);
}
process.exitCode = bad ? 1 : 0;
