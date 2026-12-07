// skydiff.mjs <a.png> <b.png>: per-pixel largest channel difference over the frame: a histogram (1-2, 3-5, 6-10, 11-20, >20 levels) and the largest
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const { decodePng } = createRequire('C:/Users/<user>/Documents/Claude Proj/Breakers-Like/tools/flash/x.js')('./wcag.js');
const [pa, pb] = process.argv.slice(2);
const A = decodePng(readFileSync(pa)), B = decodePng(readFileSync(pb));
const bins = [0, 0, 0, 0, 0]; let max = 0, n = 0;
for (let i = 0; i < A.data.length; i += 4) {
  const d = Math.max(Math.abs(A.data[i] - B.data[i]), Math.abs(A.data[i + 1] - B.data[i + 1]), Math.abs(A.data[i + 2] - B.data[i + 2]));
  if (!d) continue; n++; max = Math.max(max, d);
  bins[d <= 2 ? 0 : d <= 5 ? 1 : d <= 10 ? 2 : d <= 20 ? 3 : 4]++;
}
console.log(`${n} px differ; by 1-2 levels ${bins[0]}, 3-5 ${bins[1]}, 6-10 ${bins[2]}, 11-20 ${bins[3]}, over 20 ${bins[4]}; largest ${max}`);
