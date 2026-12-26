// One flash count, built from the published wording (docs/accessibility/flash-one-count.md). Accessibility's own; not a gate, not proved.
//
// node docs/accessibility/tools/flash_onecount.cjs <frames dir> [--crop left|right] [--scale N] [--root <repo>] [--json]
//
// WCAG 2.2, "general flash and red flash thresholds". A change is a move of 0.10 in relative luminance from the last peak or
// valley, the darker state under 0.80 (red: to or from a saturated red, u'v' difference over 0.2). The field is 341 x 256 of
// 1024 x 768, anywhere; over a quarter of it is over the area line. Two ways of finding more than three a second, the larger counts:
//   points   : a quarter of a field made of points that each changed N times in one second is N/2 flashes.
//   separate : every excursion (a change and its return within a second) is a flash at that point while it lasts. Flashes that
//              overlap in time are one flash over their joint area (Legal RL-518). This counts how often that joint area goes
//              over the line and comes back under it, so flashes that hop to other places are counted too.
'use strict';

const LIMIT = 3, AREA = 0.25, LOWER = 0.85, STEP = 4;
const LIN = new Float64Array(256);
for (let i = 0; i < 256; i++) { const c = i / 255; LIN[i] = c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }

/** Luminance turning points: marks[i] = 1 for every point that completes a change of 0.10 on this picture. */
function lumDetector(n) {
  const dir = new Int8Array(n), ext = new Float64Array(n), lo = new Float64Array(n).fill(2), hi = new Float64Array(n).fill(-1);
  const E = 0.1 - 1e-9;
  return (data, out) => {
    let m = 0;
    for (let i = 0, p = 0; i < n; i++, p += 4) {
      const L = 0.2126 * LIN[data[p]] + 0.7152 * LIN[data[p + 1]] + 0.0722 * LIN[data[p + 2]];
      const d = dir[i];
      if (d === 0) {
        if (L < lo[i]) lo[i] = L;
        if (L > hi[i]) hi[i] = L;
        if (L - lo[i] >= E && lo[i] < 0.8) { dir[i] = 1; ext[i] = L; out[m++] = i; } else if (hi[i] - L >= E && L < 0.8) { dir[i] = -1; ext[i] = L; out[m++] = i; }
      } else if (d === 1) {
        if (L > ext[i]) ext[i] = L; else if (ext[i] - L >= E && L < 0.8) { dir[i] = -1; ext[i] = L; out[m++] = i; }
      } else if (L < ext[i]) ext[i] = L; else if (L - ext[i] >= E && ext[i] < 0.8) { dir[i] = 1; ext[i] = L; out[m++] = i; }
    }
    return m;
  };
}

/** Red transitions: into a saturated red, or out of one, more than 0.2 apart in u'v'. */
function redDetector(n) {
  const state = new Uint8Array(n), has = new Uint8Array(n), u = new Float32Array(n), v = new Float32Array(n), ratio = new Float32Array(n);
  return (data, out) => {
    let m = 0;
    for (let i = 0, p = 0; i < n; i++, p += 4) {
      const R = LIN[data[p]], G = LIN[data[p + 1]], B = LIN[data[p + 2]], sum = R + G + B;
      const q = sum > 0 ? R / sum : 0, sat = q >= 0.8 ? 1 : 0;
      const X = 0.4124564 * R + 0.3575761 * G + 0.1804375 * B, Y = 0.2126729 * R + 0.7151522 * G + 0.072175 * B, Z = 0.0193339 * R + 0.119192 * G + 0.9503041 * B;
      const d = X + 15 * Y + 3 * Z, cu = d > 0 ? (4 * X) / d : 0.1978, cv = d > 0 ? (9 * Y) / d : 0.4683;
      if (!has[i]) { has[i] = 1; state[i] = sat; u[i] = cu; v[i] = cv; ratio[i] = q; continue; }
      const far = Math.hypot(cu - u[i], cv - v[i]) > 0.2;
      if (sat !== state[i] && far) { state[i] = sat; u[i] = cu; v[i] = cv; ratio[i] = q; out[m++] = i; continue; }
      // remember the far end: the most red while red, the least red while not
      if (sat === state[i] && (sat ? q > ratio[i] : q < ratio[i])) { u[i] = cu; v[i] = cv; ratio[i] = q; }
    }
    return m;
  };
}

function integral(mask, w, h, I) {
  const W1 = w + 1;
  for (let y = 0; y < h; y++) { let run = 0; const a = y * W1, b = a + W1, row = y * w; for (let x = 0; x < w; x++) { run += mask[row + x]; I[b + x + 1] = I[a + x + 1] + run; } }
}
const sum = (I, W1, x, y, ww, wh) => I[(y + wh) * W1 + x + ww] - I[y * W1 + x + ww] - I[(y + wh) * W1 + x] + I[y * W1 + x];
function mostInWindow(I, w, h, ww, wh) {
  let best = 0, bx = 0, by = 0;
  for (let y = 0; y + wh <= h; y++) for (let x = 0; x + ww <= w; x++) { const s = sum(I, w + 1, x, y, ww, wh); if (s > best) { best = s; bx = x; by = y; } }
  return { best, x: bx, y: by };
}

/** One channel (luminance or red): the two counts, at the published area and at 15 % less. */
function channel(detect, w, h, ww, wh, fps) {
  const n = w * h, out = new Int32Array(n);
  const count = new Uint16Array(n), ring = [], dep = new Int32Array(n).fill(-1e9);
  const away = Array.from({ length: fps }, () => new Uint8Array(n));
  const mask = new Uint8Array(n), I = new Int32Array((w + 1) * (h + 1));
  const xs = [], ys = [];
  for (let x = 0; x + ww <= w; x += STEP) xs.push(x);
  if (xs[xs.length - 1] !== w - ww) xs.push(w - ww);
  for (let y = 0; y + wh <= h; y += STEP) ys.push(y);
  if (ys[ys.length - 1] !== h - wh) ys.push(h - wh);
  const P = xs.length * ys.length;
  const levels = [1, LOWER].map((l) => ({
    thr: Math.ceil(AREA * ww * wh * l), points: 0, pointsAt: -1, px: 0, py: 0,
    on: new Uint8Array(P), edges: new Uint16Array(P), hist: new Uint8Array(P * fps), separate: 0, sepAt: -1, sx: 0, sy: 0,
  }));
  let t = 0;

  function settle(tau) {
    const slot = away[tau % fps];
    let total = 0;
    for (let i = 0; i < n; i++) total += slot[i];
    const need = total >= levels[1].thr / 2;
    if (need) integral(slot, w, h, I);
    for (const L of levels) {
      const base = (tau % fps) * P;
      for (let j = 0, k = 0; j < ys.length; j++) for (let q = 0; q < xs.length; q++, k++) {
        // on when the joint area goes over the line; off only when it is back under 85 % of it, so an area hovering at the line is one flash
        const area = need ? sum(I, w + 1, xs[q], ys[j], ww, wh) : 0;
        const on = area >= L.thr ? 1 : area < L.thr * LOWER ? 0 : L.on[k];
        L.edges[k] -= L.hist[base + k];
        const edge = on !== L.on[k] ? 1 : 0;
        L.hist[base + k] = edge; L.edges[k] += edge; L.on[k] = on;
        if (edge && L.edges[k] / 2 > L.separate) { L.separate = L.edges[k] / 2; L.sepAt = tau; L.sx = xs[q]; L.sy = ys[j]; }
      }
    }
    slot.fill(0);
  }

  return {
    push(data) {
      if (t >= fps) settle(t - fps);
      const m = detect(data, out);
      if (t >= fps) { const old = ring[t % fps]; for (let k = 0; k < old.length; k++) count[old[k]]--; }
      ring[t % fps] = Int32Array.from(out.subarray(0, m));
      for (let k = 0; k < m; k++) {
        const i = out[k];
        count[i]++;
        if (t - dep[i] <= fps - 1) { for (let tau = dep[i]; tau < t; tau++) away[tau % fps][i] = 1; dep[i] = -1e9; } else dep[i] = t; // back at picture t, so away until t - 1
      }
      if (m) for (const L of levels) {
        for (;;) {
          // one change and back is left to the other count: points that each flashed once need not have flashed together
          const want = Math.max(4, Math.round(L.points * 2) + 1);
          let total = 0;
          for (let i = 0; i < n; i++) { mask[i] = count[i] >= want ? 1 : 0; total += mask[i]; }
          if (total < L.thr) break;
          integral(mask, w, h, I);
          const got = mostInWindow(I, w, h, ww, wh);
          if (got.best < L.thr) break;
          L.points = want / 2; L.pointsAt = t; L.px = got.x; L.py = got.y;
        }
      }
      t++;
    },
    finish() {
      const end = t;
      // still away at the last picture: it has not come back yet, so it is away to the end
      for (let i = 0; i < n; i++) if (end - dep[i] <= fps) for (let tau = dep[i]; tau < end; tau++) away[tau % fps][i] = 1;
      for (let tau = Math.max(0, end - fps); tau < end; tau++) settle(tau);
      const [a, b] = levels;
      // Over the line by the points way, that is the number: the rate a quarter of a field really sees. Under it, the separate way
      // adds what the points way cannot: flashes that hop, and shares that only add up together.
      const pick = (L) => (L.points <= LIMIT && L.separate > L.points
        ? { flashes: L.separate, by: 'separate', at: L.sepAt, x: L.sx, y: L.sy }
        : { flashes: L.points, by: 'points', at: L.pointsAt, x: L.px, y: L.py });
      return { flashes: pick(a).flashes, ...pick(a), points: a.points, separate: a.separate, lower: pick(b).flashes };
    },
  };
}

/**
 * count pictures of w x h RGBA from get(i). opts.windowOf = the whole screen's size when a part is read.
 * Returns { general, red, over, window, thr }.
 */
function count(get, n, opts = {}) {
  const fps = opts.fps || 60;
  let gen = null, red = null, ww, wh;
  for (let k = 0; k < n; k++) {
    const f = get(k);
    if (!gen) {
      const whole = opts.windowOf || f;
      ww = Math.min(f.w, Math.round((whole.w * 341) / 1024)); wh = Math.min(f.h, Math.round((whole.h * 256) / 768));
      gen = channel(lumDetector(f.w * f.h), f.w, f.h, ww, wh, fps);
      red = channel(redDetector(f.w * f.h), f.w, f.h, ww, wh, fps);
    }
    gen.push(f.data); red.push(f.data);
  }
  const g = gen.finish(), r = red.finish();
  return { general: g, red: r, over: g.flashes > LIMIT || r.flashes > 0 && r.flashes > LIMIT, window: [ww, wh], thr: Math.ceil(AREA * ww * wh) };
}

module.exports = { count, LIMIT };

if (require.main === module) {
  const fs = require('fs'), path = require('path');
  const args = process.argv.slice(2);
  const opt = (f) => { const i = args.indexOf(f); return i >= 0 ? args[i + 1] : null; };
  const dir = args.find((a, i) => !a.startsWith('--') && !['--crop', '--scale', '--root'].includes(args[i - 1]));
  if (!dir) { console.error('a folder of PNG frames is needed'); process.exit(2); }
  const root = opt('--root') || path.join(__dirname, '..', '..', '..');
  const W = require(path.join(root, 'tools', 'flash', 'wcag.js'));
  const scale = +(opt('--scale') || 1), crop = opt('--crop');
  const files = fs.readdirSync(dir).filter((f) => /\.png$/i.test(f)).sort();
  let windowOf = null;
  const get = (k) => {
    let f = W.decodePng(fs.readFileSync(path.join(dir, files[k])));
    if (scale > 1) {
      const w = Math.floor(f.w / scale), h = Math.floor(f.h / scale), d = new Uint8Array(w * h * 4);
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) for (let c = 0; c < 4; c++) {
        let s = 0;
        for (let v = 0; v < scale; v++) for (let u = 0; u < scale; u++) s += f.data[((y * scale + v) * f.w + x * scale + u) * 4 + c];
        d[(y * w + x) * 4 + c] = Math.round(s / (scale * scale));
      }
      f = { w, h, data: d };
    }
    if (crop) {
      windowOf = { w: f.w, h: f.h };
      const w = Math.floor(f.w / 2), x0 = crop === 'right' ? f.w - w : 0, d = new Uint8Array(w * f.h * 4);
      for (let y = 0; y < f.h; y++) d.set(f.data.subarray((y * f.w + x0) * 4, (y * f.w + x0 + w) * 4), y * w * 4);
      f = { w, h: f.h, data: d };
    }
    return f;
  };
  const first = get(0);
  const r = count((k) => (k ? get(k) : first), files.length, { windowOf });
  if (args.includes('--json')) console.log(JSON.stringify({ dir, frames: files.length, scale, crop, ...r }));
  else {
    const line = (name, c) => `${name}: ${c.flashes} a second (points ${c.points}, separate ${c.separate}; 15 % less area ${c.lower}), ${c.flashes ? `by ${c.by}, picture ${c.at + 1}, field at ${c.x},${c.y}` : 'none'}`;
    console.log(`${dir}: ${files.length} pictures${crop ? `, ${crop} half` : ''}${scale > 1 ? `, at 1/${scale}` : ''}; field ${r.window.join(' x ')}, over ${r.thr} points`);
    console.log(line('  general', r.general));
    console.log(line('  red', r.red));
    console.log(`  ${r.over ? 'OVER THE PUBLISHED LINE' : 'not over the published line by this count (which is not proved)'}`);
  }
}
