// SCRATCH (Rendering, 2026-11-30): fore-relief and collapse-reduced: Tools' analyser's own detector (tools/flash/wcag.js) frame by frame over a clip:
// the pixels that began an up and a down change, which direction led the frame, and the down and up runs' pooled size and densest window (the
// analyser's Pool logic, re-traced here for the print). Usage: node fr_pool.js <repo> <clip dir> <from> <to>
const path = require('path'), fs = require('fs');
const [repo, dir, a, b] = process.argv.slice(2);
const W = require(path.join(repo, 'tools/flash/wcag.js'));
const files = fs.readdirSync(dir).filter((f) => /^frame-\d+\.png$/.test(f)).sort();
const f0 = W.decodePng(fs.readFileSync(path.join(dir, files[0])));
const n = f0.w * f0.h, ww = Math.round(f0.w * 341 / 1024), wh = Math.round(f0.h * 256 / 768), thr = Math.ceil(0.25 * ww * wh);
const det = new W.WindowDetector(n, 0.1, 0.8, 60);
const lum = new Float32Array(n), sat = new Int32Array((f0.w + 1) * (f0.h + 1));
const acc = { up: new Uint8Array(n), down: new Uint8Array(n) }, run = { up: null, down: null };
let last = 'down';
for (let k = 0; k <= +b && k < files.length; k++) {
  const fr = W.decodePng(fs.readFileSync(path.join(dir, files[k])));
  for (let i = 0, p = 0; i < n; i++, p += 4) lum[i] = W.relLum(fr.data[p], fr.data[p + 1], fr.data[p + 2]);
  const c = det.push(lum);
  const dom = c.up > c.down ? 'up' : c.down > c.up ? 'down' : (last === 'up' ? 'down' : 'up');
  if (c.up + c.down > 0) last = dom;
  const out = [];
  for (const d of ['down', 'up']) {
    const cnt = d === dom ? c[d] : 0, mask = d === 'up' ? det.upMask : det.downMask;
    if (cnt >= 0.002 * n) {
      if (!run[d]) { acc[d].fill(0); run[d] = { size: 0 }; }
      for (let i = 0; i < n; i++) if (mask[i]) { if (!acc[d][i]) run[d].size++; acc[d][i] = 1; }
      out.push(d + ' run ' + run[d].size + ' px, window ' + W.maxWindow(acc[d], f0.w, f0.h, ww, wh, sat) + ' (thr ' + thr + ')');
    } else { if (run[d]) out.push(d + ' run ends'); run[d] = null; }
  }
  if (k >= +a) console.log('tick ' + (k + 1) + ': up ' + c.up + ', down ' + c.down + ', led by ' + dom + ' | ' + out.join(' | '));
}
