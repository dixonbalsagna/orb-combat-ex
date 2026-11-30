// SCRATCH (Rendering, 2026-11-30): the night window grids against their facade, from frames already captured (no capture). For a clip's ticks
// from..to: (1) grid samples: along rows, 40-px segments that alternate between two levels at least 6 times with pane-sized steps (a window
// grid), each giving the wall's and the panes' relative luminance (medians of the two levels), every 5th frame; the HUD and anything still over
// the stretch are left out; (2) Tools' detector (tools/flash/wcag.js) over the same frames: of the pixels that began a change, the share inside a
// grid segment (this frame's or the last). Usage: node wgrid.js <repo> <clip dir> <from> <to> [label]
const path = require('path'), fs = require('fs');
const [repo, dir, a, b, label] = process.argv.slice(2);
const W = require(path.join(repo, 'tools/flash/wcag.js'));
const from = +a, to = +b;
const name = (t) => path.join(dir, 'frame-' + String(t).padStart(6, '0') + '.png');
const f0 = W.decodePng(fs.readFileSync(name(from)));
const w = f0.w, h = f0.h, n = w * h;
const lumOf = (t) => {
  const fr = W.decodePng(fs.readFileSync(name(t)));
  const L = new Float32Array(n), warm = new Uint8Array(n);
  for (let i = 0, p = 0; i < n; i++, p += 4) {
    const r = fr.data[p], g = fr.data[p + 1], bb = fr.data[p + 2];
    L[i] = W.relLum(r, g, bb);
    warm[i] = r > 150 && r - bb > 50 && g > 110 ? 1 : 0;
  }
  return { L, warm };
};
// still pixels (HUD, a still sky) over the stretch: three frames
const s1 = lumOf(Math.max(1, from - 60)).L, s2 = lumOf(Math.round((from + to) / 2)).L, s3 = lumOf(to).L;
const still = new Uint8Array(n);
for (let i = 0; i < n; i++) still[i] = Math.max(s1[i], s2[i], s3[i]) - Math.min(s1[i], s2[i], s3[i]) < 0.004 ? 1 : 0;
const SEG = Math.round((+process.env.WG_SEG || 40) * w / 960), STEP = Math.round(SEG / 2), RUNMAX = +process.env.WG_RUN || 16;
function grid(F, mask, samples) {
  const { L, warm } = F;
  for (let y = 0; y < h; y += 2) {
    for (let x0 = 0; x0 + SEG <= w; x0 += STEP) {
      const row = y * w + x0;
      let st = 0;
      for (let k = 0; k < SEG; k++) st += still[row + k];
      if (st > SEG * 0.2) continue;
      const v = Array.from(L.subarray(row, row + SEG)).sort((p, q) => p - q);
      const lo = v[Math.floor(SEG * 0.1)], hi = v[Math.floor(SEG * 0.9)];
      if (hi - lo < 0.02) continue;
      const thr = 0.5 * (lo + hi);
      let cross = 0, last = L[row] >= thr, runLen = 0, okRuns = true, runs = 0;
      for (let k = 1; k < SEG; k++) {
        const up = L[row + k] >= thr;
        runLen++;
        if (up !== last) { cross++; if (runs > 0 && (runLen < 2 || runLen > RUNMAX)) okRuns = false; runs++; runLen = 0; last = up; }
      }
      if (cross < 6 || !okRuns) continue;
      const dk = [], br = []; let wb = 0;
      for (let k = 0; k < SEG; k++) { const l = L[row + k]; if (l >= thr) { br.push(l); wb += warm[row + k]; } else dk.push(l); }
      if (dk.length < SEG * 0.2 || br.length < SEG * 0.2) continue;
      dk.sort((p, q) => p - q); br.sort((p, q) => p - q);
      const dm = dk[dk.length >> 1], bm = br[br.length >> 1];
      for (let k = 0; k < SEG; k++) { mask[row + k] = 1; if (y + 1 < h) mask[row + w + k] = 1; }
      if (samples) samples.push({ d: dm, b: bm, warm: wb > br.length * 0.5 });
    }
  }
}
const det = new W.WindowDetector(n, 0.1, 0.8, 60);
let prevMask = new Uint8Array(n);
const samples = [];
let tot = 0, inGrid = 0;
const per = [];
for (let t = Math.max(1, from - 60); t <= to; t++) {
  const F = lumOf(t);
  det.push(F.L);
  if (t < from) continue;
  const mask = new Uint8Array(n);
  grid(F, mask, (t - from) % 5 === 0 ? samples : null);
  let ft = 0, fg = 0;
  // pane-shaped blobs: a 4-connected patch of pixels that began a change, no wider or taller than PANE px, filling half its box or more
  const ch = new Uint8Array(n), seen = new Uint8Array(n), stack = new Int32Array(n);
  for (let i = 0; i < n; i++) ch[i] = det.upMask[i] || det.downMask[i] ? 1 : 0;
  const PANE = Math.round(48 * w / 960);
  for (let i = 0; i < n; i++) {
    if (!ch[i] || seen[i]) continue;
    let sp = 0, cnt = 0, x0 = w, x1 = 0, y0 = h, y1 = 0; stack[sp++] = i; seen[i] = 1; const comp = [];
    while (sp) { const j = stack[--sp]; comp.push(j); cnt++; const x = j % w, y = (j / w) | 0;
      if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
      for (const k of [j - 1, j + 1, j - w, j + w]) { if (k >= 0 && k < n && !seen[k] && ch[k] && Math.abs((k % w) - x) <= 1) { seen[k] = 1; stack[sp++] = k; } } }
    const bw = x1 - x0 + 1, bh = y1 - y0 + 1;
    if (bw <= PANE && bh <= PANE && cnt >= 6 && cnt >= 0.5 * bw * bh) for (const j of comp) mask[j] = 1;
  }
  for (let i = 0; i < n; i++) {
    if (ch[i]) { ft++; if (mask[i] || prevMask[i]) fg++; }
  }
  tot += ft; inGrid += fg; per.push([t, ft, fg]);
  if (process.env.WG_PIC && +process.env.WG_PIC === t) {   // the frame dimmed; a change begun inside a grid yellow, elsewhere red
    const fr = W.decodePng(fs.readFileSync(name(t))), o = Buffer.alloc(n * 4);
    for (let i = 0, p = 0; i < n; i++, p += 4) {
      o[p] = fr.data[p] >> 2; o[p + 1] = fr.data[p + 1] >> 2; o[p + 2] = fr.data[p + 2] >> 2; o[p + 3] = 255;
      if (det.upMask[i] || det.downMask[i]) { if (mask[i] || prevMask[i]) { o[p] = 255; o[p + 1] = 220; o[p + 2] = 40; } else { o[p] = 230; o[p + 1] = 40; o[p + 2] = 40; } }
      else if (mask[i]) { o[p + 2] = Math.min(255, o[p + 2] + 70); }
    }
    fs.writeFileSync(process.env.WG_OUT, W.encodePng(w, h, o));
  }
  prevMask = mask;
}
const pct = (arr, q) => arr.length ? arr[Math.min(arr.length - 1, Math.floor(arr.length * q))] : NaN;
const show = (xs) => { const s = xs.slice().sort((p, q) => p - q); return `p10 ${pct(s, 0.1).toFixed(3)} p50 ${pct(s, 0.5).toFixed(3)} p90 ${pct(s, 0.9).toFixed(3)}`; };
const dWarm = samples.filter((s) => s.warm), dCold = samples.filter((s) => !s.warm);
console.log(`${label || dir} ticks ${from}-${to} (${w}x${h}):`);
console.log(`  grid samples ${samples.length} (every 5th frame): ${dCold.length} dark panes on a paler wall (or the reverse), ${dWarm.length} warm lit panes on a darker wall`);
for (const [nm, ss] of [['dark panes', dCold], ['lit panes', dWarm]]) {
  if (!ss.length) continue;
  const del = ss.map((s) => s.b - s.d);
  console.log(`  ${nm}: wall-or-pane brighter level ${show(ss.map((s) => s.b))}; darker level ${show(ss.map((s) => s.d))}; difference ${show(del)}; over 0.1: ${(100 * del.filter((x) => x > 0.1).length / del.length).toFixed(0)} %`);
}
console.log(`  pixels that began a change over the stretch: ${tot}; in a window grid or a pane-shaped patch (this frame's grid or the last's): ${inGrid} (${(100 * inGrid / Math.max(tot, 1)).toFixed(1)} %)`);
const top = per.slice().sort((p, q) => q[1] - p[1]).slice(0, 6).sort((p, q) => p[0] - q[0]);
console.log('  the six ticks with most change (tick: began, in grid): ' + top.map(([t, ft, fg]) => `${t}: ${ft}, ${fg}`).join('; '));
