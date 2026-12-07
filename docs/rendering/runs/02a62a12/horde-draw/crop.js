// crop.js <a.png> <b.png> <x0> <y0> <x1> <y1> <zoom> <out.png>: the same box of two frames, zoomed (nearest), a above b, a 6 px bar between (blue over a, orange over b as side-by-side.mjs)
const fs = require('fs'), path = require('path');
const { decodePng, encodePng } = require(path.resolve('tools/flash/wcag.js'));
const [A, B, X0, Y0, X1, Y1, Z, OUT] = process.argv.slice(2);
const x0 = +X0, y0 = +Y0, x1 = +X1, y1 = +Y1, z = +Z, cw = (x1 - x0) * z, chh = (y1 - y0) * z, bar = 6;
const H = 2 * (chh + bar), out = new Uint8Array(cw * H * 4);
function put(img, top, col) {
  const ch = img.data.length / (img.w * img.h);
  for (let y = 0; y < bar; y++) for (let x = 0; x < cw; x++) { const k = ((top + y) * cw + x) * 4; out[k] = col[0]; out[k + 1] = col[1]; out[k + 2] = col[2]; out[k + 3] = 255; }
  for (let y = 0; y < chh; y++) for (let x = 0; x < cw; x++) {
    const s = ((y0 + Math.floor(y / z)) * img.w + (x0 + Math.floor(x / z))) * ch, k = ((top + bar + y) * cw + x) * 4;
    out[k] = img.data[s]; out[k + 1] = img.data[s + 1]; out[k + 2] = img.data[s + 2]; out[k + 3] = 255;
  }
}
put(decodePng(fs.readFileSync(A)), 0, [60, 120, 255]);
put(decodePng(fs.readFileSync(B)), chh + bar, [255, 150, 40]);
fs.writeFileSync(OUT, encodePng(cw, H, out));
console.log(`${OUT}: ${cw}x${H}`);
