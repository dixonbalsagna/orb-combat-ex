// The place-by-place flash count (Accessibility, 2026-12-23): the THIRD reading beside tools/flash/wcag.js's old and new counts, the worst of the three deciding (Legal RL-516). It is not a
// proven method: docs/accessibility/flash-places.md says how it works and what it misses. It takes wcag.js's own per-pixel change detectors and area window, adds changes measured from
// each pixel's last turning point, and asks the question of each window position on its own, so that what happens elsewhere in the picture cannot decide which of its changes are counted.
//
//   node docs/accessibility/tools/flash_places.cjs <folder of frame-*.png> [--scale N] [--root <repo>]
'use strict';
const fs = require('fs');
const path = require('path');

const COLS = 13, ROWS = 9;      // window positions, evenly spread edge to edge (a step of a fifteenth of the picture's width and a twelfth of its height)

// THE TURNING-POINT CHANGES (RL-516). The analyser's detector marks a change only when a pixel first stands far enough from the highest or lowest of the last second, so after a white flash
// a darker flicker stays "below the highest" all second long and its falls are never marked (and a red fading out passes through dull reds too close to the grey after it). These are marked
// as well as the detector's: after a change, the next one is measured from the furthest point the pixel has reached since. A pixel with no change for a whole memory starts again.
function turningLight(n, H, delta, dark) {
  const dir = new Int8Array(n), at = new Int32Array(n), ref = new Float32Array(n), up = new Uint8Array(n), down = new Uint8Array(n);
  return {
    up, down,
    push(v, det, k) {
      for (let i = 0; i < n; i++) {
        const x = v[i];
        up[i] = 0; down[i] = 0;
        if (dir[i] && k - at[i] >= H) dir[i] = 0;
        let turn = 0;
        if (dir[i] === 1) { if (x > ref[i]) ref[i] = x; else if (ref[i] - x >= delta && x < dark) turn = -1; }
        else if (dir[i] === -1) { if (x < ref[i]) ref[i] = x; else if (x - ref[i] >= delta && ref[i] < dark) turn = 1; }
        if (turn) { if (k >= H) (turn === 1 ? up : down)[i] = 1; }   // the first memory is the warm-up, as for the detector
        else turn = det.upMask[i] ? 1 : det.downMask[i] ? -1 : 0;   // the detector's own change starts or restarts the sequence
        if (turn) { dir[i] = turn; at[i] = k; ref[i] = x; }
      }
    },
  };
}

// The same for red: into red from the least red state since the last change, out of red from the reddest one (u'v' more than the analyser's threshold apart).
function turningRed(n, H, o, isSatRed) {
  const LIN = new Float32Array(256);
  for (let c = 0; c < 256; c++) LIN[c] = c / 255 <= 0.04045 ? c / 255 / 12.92 : ((c / 255 + 0.055) / 1.055) ** 2.4;
  const dir = new Int8Array(n), at = new Int32Array(n), up = new Uint8Array(n), down = new Uint8Array(n);
  const nu = new Float32Array(n), nv = new Float32Array(n), nAt = new Int32Array(n).fill(-1);   // the least red state that is not a saturated red
  const su = new Float32Array(n), sv = new Float32Array(n), sAt = new Int32Array(n).fill(-1);   // the reddest saturated red
  return {
    up, down,
    push(d, det, k) {
      for (let i = 0, p = 0; i < n; i++, p += 4) {
        const r = d[p], g = d[p + 1], b = d[p + 2];
        const R = LIN[r], G = LIN[g], B = LIN[b];
        const X = 0.4124 * R + 0.3576 * G + 0.1805 * B, Y = 0.2126 * R + 0.7152 * G + 0.0722 * B, Z = 0.0193 * R + 0.1192 * G + 0.9505 * B;
        const w = X + 15 * Y + 3 * Z, u = w < 1e-12 ? 0.19784 : 4 * X / w, v = w < 1e-12 ? 0.46834 : 9 * Y / w;
        const sat = isSatRed(r, g, b, o.redShare, o.redSpace);
        up[i] = 0; down[i] = 0;
        if (dir[i] && k - at[i] >= H) dir[i] = 0;
        let turn = 0;
        if (sat) {
          if (sAt[i] < 0 || k - sAt[i] >= H || u >= su[i]) { su[i] = u; sv[i] = v; sAt[i] = k; }
          if (dir[i] !== 1 && nAt[i] >= 0 && k - nAt[i] < H && Math.hypot(u - nu[i], v - nv[i]) > o.redUv) { turn = 1; su[i] = u; sv[i] = v; sAt[i] = k; nAt[i] = -1; }
        } else {
          if (nAt[i] < 0 || k - nAt[i] >= H || u <= nu[i]) { nu[i] = u; nv[i] = v; nAt[i] = k; }
          if (dir[i] !== -1 && sAt[i] >= 0 && k - sAt[i] < H && Math.hypot(u - su[i], v - sv[i]) > o.redUv) { turn = -1; nu[i] = u; nv[i] = v; nAt[i] = k; sAt[i] = -1; }
        }
        if (turn && k >= H) (turn === 1 ? up : down)[i] = 1;
        if (!turn) turn = det.upMask[i] ? 1 : det.downMask[i] ? -1 : 0;
        if (turn) { dir[i] = turn; at[i] = k; }
      }
    },
  };
}

function places(W, get, count, { fps = 60, share = 0.25, lower = 0.85 } = {}) {
  const f0 = get(0), w = f0.w, h = f0.h, n = w * h;
  const ww = Math.round(w * W.DEFAULTS.windowW), wh = Math.round(h * W.DEFAULTS.windowH);
  const thr = [share, share * lower].map((s) => Math.ceil(s * ww * wh));
  const spots = [];
  for (let j = 0; j < ROWS; j++) for (let i = 0; i < COLS; i++) spots.push([Math.round((w - ww) * i / (COLS - 1)), Math.round((h - wh) * j / (ROWS - 1))]);
  // one tracker per (memory, colour): the detector, and each spot's runs and changes
  const trackers = [['primary', 'general', fps], ['primary', 'red', fps], ['twoSec', 'general', 2 * fps], ['twoSec', 'red', 2 * fps]].filter(([, , H]) => count > H + 1).map(([kind, colour, H]) => ({
    kind, H,
    det: colour === 'red' ? new W.WindowRedDetector(n, W.DEFAULTS, H) : new W.WindowDetector(n, W.DEFAULTS.lumDelta, W.DEFAULTS.darkBelow, H),
    red: colour === 'red',
    turning: colour === 'red' ? turningRed(n, H, W.DEFAULTS, W.isSatRed) : turningLight(n, H, W.DEFAULTS.lumDelta, W.DEFAULTS.darkBelow),
    up: new Uint8Array(n), down: new Uint8Array(n),
    spots: spots.map(([x, y]) => ({ x, y, last: -1, run: { 1: null, '-1': null }, ev: [[], []] })),
  }));
  const lum = new Float32Array(n);
  const satU = new Int32Array((w + 1) * (h + 1)), satD = new Int32Array((w + 1) * (h + 1));
  const integral = (mask, sat) => { for (let y = 0; y < h; y++) { let row = 0; for (let x = 0; x < w; x++) { row += mask[y * w + x]; sat[(y + 1) * (w + 1) + x + 1] = sat[y * (w + 1) + x + 1] + row; } } };
  const inWindow = (sat, x, y) => sat[(y + wh) * (w + 1) + x + ww] - sat[y * (w + 1) + x + ww] - sat[(y + wh) * (w + 1) + x] + sat[y * (w + 1) + x];
  for (let k = 0; k < count; k++) {
    const d = get(k).data;
    for (let i = 0, p = 0; i < n; i++, p += 4) lum[i] = W.relLum(d[p], d[p + 1], d[p + 2]);
    for (const T of trackers) {
      T.det.push(T.red ? d : lum);
      T.turning.push(T.red ? d : lum, T.det, k);
      let marked = 0;   // this frame's changes: the detector's and the turning points'
      for (let i = 0; i < n; i++) { T.up[i] = T.det.upMask[i] | T.turning.up[i]; T.down[i] = T.det.downMask[i] | T.turning.down[i]; marked += T.up[i] | T.down[i]; }
      if (marked === 0) { for (const P of T.spots) { P.run[1] = null; P.run[-1] = null; } continue; }
      integral(T.up, satU); integral(T.down, satD);
      for (const P of T.spots) {
        const u = inWindow(satU, P.x, P.y), dn = inWindow(satD, P.x, P.y);
        const dom = u > dn ? 1 : dn > u ? -1 : -P.last;
        if (u + dn > 0) P.last = dom;
        for (const sign of [1, -1]) {
          const changed = sign === 1 ? u : dn;
          // a run of one direction lasts while that direction leads in this window and holds 0.1% of it; its pixels are pooled, so a sweep or a fade is one change
          if (sign !== dom || changed < 0.001 * ww * wh) { P.run[sign] = null; continue; }
          const run = P.run[sign] || (P.run[sign] = { m: new Uint8Array(ww * wh), size: 0, fired: [false, false] });
          const mask = sign === 1 ? T.up : T.down;
          for (let y = 0; y < wh; y++) for (let x = 0; x < ww; x++) if (mask[(P.y + y) * w + P.x + x] && !run.m[y * ww + x]) { run.m[y * ww + x] = 1; run.size++; }
          for (let li = 0; li < 2; li++) if (!run.fired[li] && run.size >= thr[li]) { run.fired[li] = true; P.ev[li].push({ t: k + 1, s: sign }); }
        }
      }
    }
  }
  const worst = (ev) => { let best = 0, at = null; for (let i = 0; i < ev.length; i++) { let sign = 0, m = 0; for (let j = i; j < ev.length && ev[j].t < ev[i].t + fps; j++) if (ev[j].s !== sign) { m++; sign = ev[j].s; } if (m / 2 > best) { best = m / 2; at = ev[i].t; } } return { flashes: best, fromTick: at }; };
  const top = (kind, li) => {
    let out = { flashes: 0, fromTick: null, x: 0, y: 0 };
    for (const T of trackers) if (T.kind === kind) for (const P of T.spots) { const r = worst(P.ev[li]); if (r.flashes > out.flashes) out = { ...r, x: P.x, y: P.y, colour: T.red ? 'red' : 'general' }; }
    return out;
  };
  const has = (kind) => trackers.some((T) => T.kind === kind);
  return { window: [ww, wh], threshold: thr, primary: top('primary', 0), lower: top('primary', 1), stricter: has('twoSec') ? top('twoSec', 0) : null };
}

module.exports = { places };

if (require.main === module) {
  const argv = process.argv.slice(2);
  const opt = (name, d) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : d; };
  const root = path.resolve(opt('--root', path.join(__dirname, '..', '..', '..')));
  const W = require(path.join(root, 'tools/flash/wcag.js'));
  const { shrink } = require(path.join(root, 'tools/flash/analyse-frames.js'));
  const dir = argv.find((a, i) => !a.startsWith('--') && !['--scale', '--root'].includes(argv[i - 1]));
  if (!dir) { console.error('usage: node flash_places.cjs <folder of frame-*.png> [--scale N] [--root <repo>]'); process.exit(2); }
  const files = fs.readdirSync(dir).filter((f) => /\.png$/i.test(f)).sort();
  const first = W.decodePng(fs.readFileSync(path.join(dir, files[0])));
  const scale = Number(opt('--scale', Math.max(1, Math.ceil(first.w / 640))));
  const get = (i) => shrink(W.decodePng(fs.readFileSync(path.join(dir, files[i]))), scale);
  const r = places(W, get, files.length);
  const say = (x) => (x ? `${x.flashes}${x.fromTick ? ` (window at ${x.x},${x.y}, from frame ${x.fromTick})` : ''}` : 'n/a');
  console.log(`${path.basename(dir)} at 1/${scale}: most any one window position flashes in a second: ${say(r.primary)}; area 15% lower: ${say(r.lower)}; two-second memory: ${say(r.stricter)}`);
}
