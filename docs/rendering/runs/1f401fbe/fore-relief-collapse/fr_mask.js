// SCRATCH (Rendering, 2026-11-30): the pixels that began a down change (red) and an up change (green) on one tick, by Tools' detector, over the frame
// dimmed. Usage: node fr_mask.js <repo> <clip dir> <tick> <out png>
const path = require('path'), fs = require('fs');
const [repo, dir, tick, outp] = process.argv.slice(2);
const W = require(path.join(repo, 'tools/flash/wcag.js'));
const files = fs.readdirSync(dir).filter((f) => /^frame-\d+\.png$/.test(f)).sort();
const f0 = W.decodePng(fs.readFileSync(path.join(dir, files[0])));
const n = f0.w * f0.h, det = new W.WindowDetector(n, 0.1, 0.8, 60), lum = new Float32Array(n);
let fr;
for (let k = 0; k < +tick; k++) {
  fr = W.decodePng(fs.readFileSync(path.join(dir, files[k])));
  for (let i = 0, p = 0; i < n; i++, p += 4) lum[i] = W.relLum(fr.data[p], fr.data[p + 1], fr.data[p + 2]);
  det.push(lum);
}
const o = Buffer.alloc(n * 4);
let top = 0, bot = 0;
for (let i = 0, p = 0; i < n; i++, p += 4) {
  const y = Math.floor(i / f0.w);
  o[p] = fr.data[p] >> 2; o[p + 1] = fr.data[p + 1] >> 2; o[p + 2] = fr.data[p + 2] >> 2; o[p + 3] = 255;
  if (det.downMask[i]) { o[p] = 255; o[p + 1] = 40; o[p + 2] = 40; if (y >= 510) bot++; else top++; }
  else if (det.upMask[i]) { o[p] = 40; o[p + 1] = 220; o[p + 2] = 40; }
}
fs.writeFileSync(outp, W.encodePng(f0.w, f0.h, o));
console.log('tick ' + tick + ': down px above y 510 ' + top + ', below ' + bot);
