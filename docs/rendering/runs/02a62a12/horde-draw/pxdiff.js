// pxdiff.js <dirA> <dirB> <from> <to>: per frame, the pixels that differ and their bounding box (Tools' decodePng)
const fs = require('fs'), path = require('path');
const { decodePng } = require(path.resolve('tools/flash/wcag.js'));
const [A, B, from, to] = process.argv.slice(2);
for (let i = +from; i <= +to; i++) {
  const n = 'frame-' + String(i).padStart(6, '0') + '.png';
  const a = decodePng(fs.readFileSync(path.join(A, n))), b = decodePng(fs.readFileSync(path.join(B, n)));
  const w = a.w, h = a.h, ch = a.data.length / (w * h);
  let c = 0, x0 = w, y0 = h, x1 = -1, y1 = -1;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const k = (y * w + x) * ch;
    if (a.data[k] !== b.data[k] || a.data[k + 1] !== b.data[k + 1] || a.data[k + 2] !== b.data[k + 2]) { c++; if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
  }
  if (c) console.log(`${i} ${c} px, box ${x0},${y0}-${x1},${y1}`);
}
