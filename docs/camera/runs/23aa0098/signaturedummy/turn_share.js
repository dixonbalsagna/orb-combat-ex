'use strict';
// Camera's share of a flash second, from captured frames only (no Godot). Camera, 2026-11-30, the EP's (b).
//   node turn_share.js <repo> <frames dir> <from tick> <to tick> <out.json>
// Frames are frame-NNNNNN.png, one per tick (tick N = frame N). Box-averaged by 2 (960x540 -> 480x270, the analyser's scale).
// 1. Tools' detector (tools/flash/wcag.js WindowDetector, lumDelta 0.10, darkBelow 0.80, H 60) runs from <from>; its masks are exact
//    once warm (bounded memory), so start at least 60 ticks before the stretch you read.
// 2. Each tick, the split's divider is found (a thin dark line), and each pane's picture motion against the last tick is estimated as a
//    zoom plus a shift (coarse-to-fine search on sqrt luminance, robust cost), then refined per 16x16 block by up to 2 px (depth parallax).
// 3. A turned pixel is CAMERA when the motion-compensated last frame has its value (within 0.05 linear luminance) and the plain last
//    frame does not; REST otherwise (beam, particles, fighters, pointers, HUD, or a slow change).
// 4. Tools' pooling and second count (copied from wcag.js Pool / worstWindow) run on three mask sets: all, camera only, rest only.
const fs = require('fs');
const path = require('path');
const [repo, dir, fromS, toS, outPath] = process.argv.slice(2);
const W = require(path.join(repo, 'tools/flash/wcag.js'));
const T0 = +fromS, T1 = +toS;
const TOL = +(process.env.TOL || 0.05);   // the match tolerance, linear luminance (half the detector's 0.10)

function load(t) {
  const fr = W.decodePng(fs.readFileSync(path.join(dir, `frame-${String(t).padStart(6, '0')}.png`)));
  const s = 2, w = Math.floor(fr.w / s), h = Math.floor(fr.h / s), out = new Uint8Array(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let r = 0, g = 0, b = 0;
    for (let j = 0; j < s; j++) for (let i = 0; i < s; i++) { const p = ((y * s + j) * fr.w + (x * s + i)) * 4; r += fr.data[p]; g += fr.data[p + 1]; b += fr.data[p + 2]; }
    const q = (y * w + x) * 4; out[q] = Math.round(r / 4); out[q + 1] = Math.round(g / 4); out[q + 2] = Math.round(b / 4); out[q + 3] = 255;
  }
  const lum = new Float32Array(w * h);
  for (let i = 0, p = 0; i < w * h; i++, p += 4) lum[i] = W.relLum(out[p], out[p + 1], out[p + 2]);
  // divider candidates at full resolution: dark, a 1-3 px light grey core, dark (the split line's own drawing), in 480-scale coordinates
  const pts = [];
  const fl = (x, y) => { const p = (y * fr.w + x) * 4; return W.relLum(fr.data[p], fr.data[p + 1], fr.data[p + 2]); };
  const grey = (x, y) => { const p = (y * fr.w + x) * 4; const r = fr.data[p], g = fr.data[p + 1], b = fr.data[p + 2]; return Math.abs(r - g) < 14 && Math.abs(g - b) < 14 && r > 110; };
  for (let y = 6; y < fr.h - 6; y += 6) for (let x = 2; x < fr.w - 6; x++) {
    if (fl(x, y) >= 0.02 || !grey(x + 1, y)) continue;
    let k = x + 1; while (k < x + 4 && grey(k, y)) k++;
    if (k > x + 1 && k <= x + 4 && fl(k, y) < 0.02) pts.push([(x + k) / 4, y / 2]);
  }
  return { w, h, lum, pts };
}

// ---- divider: a near-black line 1-3 px wide with brighter picture both sides, fitted x = a + b*y over most rows
function divider(pts, w, h) {
  const rows = Math.floor((2 * h - 12) / 6);
  let best = null;
  for (let it = 0; it < 400 && pts.length > 1; it++) {
    const p = pts[(it * 7919) % pts.length], q = pts[(it * 104729 + 13) % pts.length];
    if (Math.abs(p[1] - q[1]) < h / 4) continue;
    const b = (q[0] - p[0]) / (q[1] - p[1]), a = p[0] - b * p[1];
    const ys = new Set();
    for (const r of pts) if (Math.abs(a + b * r[1] - r[0]) <= 2) ys.add(r[1]);
    if (!best || ys.size > best.n) best = { a, b, n: ys.size };
  }
  return best && best.n >= 0.5 * rows ? best : null;
}
const side = (dv, x, y) => (dv ? (x < dv.a + dv.b * y ? 0 : 1) : 0);   // pane by screen side (left = 0)
const nearDiv = (dv, x, y) => dv && Math.abs(dv.a + dv.b * y - x) <= 4;

// ---- motion: pixel x at t came from M^-1(x) at t-1, with M(p) = c + s*(p - c) + d
function sample(L, w, h, x, y) {
  if (x < 0 || y < 0 || x > w - 1.001 || y > h - 1.001) return -1;
  const x0 = x | 0, y0 = y | 0, fx = x - x0, fy = y - y0, i = y0 * w + x0;
  return (L[i] * (1 - fx) + L[i + 1] * fx) * (1 - fy) + (L[i + w] * (1 - fx) + L[i + w + 1] * fx) * fy;
}
function estimate(cur, prev, w, h, inPane, cx, cy) {
  const sc = (v) => Math.sqrt(Math.max(v, 0));
  const cost = (s, dx, dy, step) => {
    let c = 0, n = 0;
    for (let y = 2; y < h - 2; y += step) for (let x = 2; x < w - 2; x += step) {
      if (!inPane(x, y)) continue;
      const px = cx + (x - dx - cx) / s, py = cy + (y - dy - cy) / s;
      const v = sample(prev, w, h, px, py);
      if (v < 0) continue;
      c += Math.min(Math.abs(sc(cur[y * w + x]) - sc(v)), 0.1); n++;
    }
    return n > 200 ? c / n : 1e9;
  };
  let best = { s: 1, dx: 0, dy: 0, c: cost(1, 0, 0, 6) };
  for (let s = 0.96; s <= 1.0401; s += 0.005) for (let dx = -40; dx <= 40; dx += 4) for (let dy = -24; dy <= 24; dy += 4) {
    const c = cost(s, dx, dy, 6); if (c < best.c) best = { s, dx, dy, c };
  }
  const b0 = best;
  for (let s = b0.s - 0.004; s <= b0.s + 0.0041; s += 0.001) for (let dx = b0.dx - 4; dx <= b0.dx + 4; dx += 1) for (let dy = b0.dy - 4; dy <= b0.dy + 4; dy += 1) {
    const c = cost(s, dx, dy, 3); if (c < best.c) best = { s, dx, dy, c };
  }
  best.still = cost(1, 0, 0, 3);
  return best;
}

// ---- Tools' pooling, on given masks (wcag.js Pool and worstWindow, copied)
class Pool {
  constructor(n, w, h, ww, wh, thr, poolMin) {
    Object.assign(this, { n, w, h, ww, wh, thr, poolMin });
    this.acc = { up: new Uint8Array(n), down: new Uint8Array(n) }; this.run = { up: null, down: null };
    this.sat = new Int32Array((w + 1) * (h + 1)); this.events = []; this.last = 'down';
  }
  push(k, up, down, cu, cd) {
    const dom = cu > cd ? 'up' : cd > cu ? 'down' : (this.last === 'up' ? 'down' : 'up');
    if (cu + cd > 0) this.last = dom;
    for (const dir of ['up', 'down']) {
      const cnt = dir === dom ? (dir === 'up' ? cu : cd) : 0, mask = dir === 'up' ? up : down, acc = this.acc[dir];
      if (cnt >= this.poolMin * this.n) {
        if (!this.run[dir]) { acc.fill(0); this.run[dir] = { size: 0, max: 0, fired: false }; }
        const run = this.run[dir];
        for (let i = 0; i < this.n; i++) if (mask[i]) { if (!acc[i]) run.size++; acc[i] = 1; }
        if (run.size >= Math.ceil(this.thr / 8)) {
          const wmax = W.maxWindow(acc, this.w, this.h, this.ww, this.wh, this.sat);
          if (wmax > run.max) run.max = wmax;
          if (!run.fired && wmax >= this.thr) { run.fired = true; this.events.push({ f: k, s: dir === 'up' ? 1 : -1, size: run.size, run }); }
        }
      } else this.run[dir] = null;
    }
  }
}

const f0 = load(T0), w = f0.w, h = f0.h, n = w * h;
const ww = Math.round(w * 341 / 1024), wh = Math.round(h * 256 / 768), thr = Math.ceil(0.25 * ww * wh);
const det = new W.WindowDetector(n, 0.10, 0.80, 60);
const pools = { all: new Pool(n, w, h, ww, wh, thr, 0.002), camera: new Pool(n, w, h, ww, wh, thr, 0.002), rest: new Pool(n, w, h, ww, wh, thr, 0.002) };
const mk = () => ({ up: new Uint8Array(n), down: new Uint8Array(n) });
const mc = mk(), mr = mk();
let prev = null, prevDv = null;
const ticks = [];
for (let t = T0; t <= T1; t++) {
  const fr = t === T0 ? f0 : load(t), L = fr.lum;
  const dv = divider(fr.pts, w, h);
  const r = det.push(L);
  const row = { tick: t, split: !!dv, divider: dv ? { xTop: +(dv.a).toFixed(1), xBottom: +(dv.a + dv.b * h).toFixed(1) } : null, up: r.up, down: r.down, panes: [] };
  mc.up.fill(0); mc.down.fill(0); mr.up.fill(0); mr.down.fill(0);
  if (prev && (r.up || r.down || t >= T0 + 55)) {
    // per pane: motion, then a per-block refinement, then the classification
    const explained = new Uint8Array(n);
    for (let p = 0; p < (dv ? 2 : 1); p++) {
      const inPane = (x, y) => side(dv, x, y) === p && !nearDiv(dv, x, y);
      let sx = 0, sy = 0, cnt = 0;
      for (let y = 0; y < h; y += 4) for (let x = 0; x < w; x += 4) if (inPane(x, y)) { sx += x; sy += y; cnt++; }
      const cx = cnt ? sx / cnt : w / 2, cy = cnt ? sy / cnt : h / 2;
      const m = estimate(L, prev, w, h, inPane, cx, cy);
      row.panes.push({ pane: p, shiftPx960: [+(2 * m.dx).toFixed(0), +(2 * m.dy).toFixed(0)], zoomPct: +(100 * (m.s - 1)).toFixed(1), fit: +m.c.toFixed(4), stillFit: +m.still.toFixed(4) });
      const B = 16;
      for (let by = 0; by < h; by += B) for (let bx = 0; bx < w; bx += B) {
        let bo = [0, 0], bc = 1e9;
        for (let oy = -2; oy <= 2; oy++) for (let ox = -2; ox <= 2; ox++) {
          let c = 0, k = 0;
          for (let y = by; y < Math.min(h, by + B); y += 2) for (let x = bx; x < Math.min(w, bx + B); x += 2) {
            if (!inPane(x, y)) continue;
            const v = sample(prev, w, h, cx + (x - m.dx - cx) / m.s + ox, cy + (y - m.dy - cy) / m.s + oy);
            if (v < 0) continue; c += Math.min(Math.abs(L[y * w + x] - v), 0.1); k++;
          }
          if (k && c / k < bc) { bc = c / k; bo = [ox, oy]; }
        }
        for (let y = by; y < Math.min(h, by + B); y++) for (let x = bx; x < Math.min(w, bx + B); x++) {
          if (side(dv, x, y) !== p) continue;
          const i = y * w + x;
          if (nearDiv(dv, x, y)) { explained[i] = 1; continue; }   // the divider's own move is the camera's
          const v = sample(prev, w, h, cx + (x - m.dx - cx) / m.s + bo[0], cy + (y - m.dy - cy) / m.s + bo[1]);
          if (v >= 0 && Math.abs(L[i] - v) < TOL && Math.abs(L[i] - prev[i]) >= TOL) explained[i] = 1;
          else if (v < 0 && Math.abs(L[i] - prev[i]) >= TOL) explained[i] = 1;   // picture brought in from outside the last frame: the pan's
        }
      }
    }
    let cu = 0, cd = 0, ru = 0, rd = 0;
    for (let i = 0; i < n; i++) {
      if (det.upMask[i]) { if (explained[i]) { mc.up[i] = 1; cu++; } else { mr.up[i] = 1; ru++; } }
      if (det.downMask[i]) { if (explained[i]) { mc.down[i] = 1; cd++; } else { mr.down[i] = 1; rd++; } }
    }
    Object.assign(row, { cameraUp: cu, cameraDown: cd, restUp: ru, restDown: rd });
    pools.camera.push(t, mc.up, mc.down, cu, cd);
    pools.rest.push(t, mr.up, mr.down, ru, rd);
  } else { pools.camera.push(t, mc.up, mc.down, 0, 0); pools.rest.push(t, mr.up, mr.down, 0, 0); }
  pools.all.push(t, det.upMask, det.downMask, r.up, r.down);
  ticks.push(row);
  prev = L; prevDv = dv;
}
function worst(events, a, b) {
  const ev = events.filter((e) => e.f >= a && e.f <= b);
  const ch = [];
  for (const e of ev) { if (ch.length && ch[ch.length - 1].s === e.s) continue; ch.push(e); }
  let best = 0, at = -1;
  for (let i = 0, j = 0; i < ch.length; i++) { if (j < i) j = i; while (j + 1 < ch.length && ch[j + 1].f < ch[i].f + 60) j++; if ((j - i + 1) / 2 > best) { best = (j - i + 1) / 2; at = ch[i].f; } }
  return { flashes: best, at, events: ev.map((e) => ({ tick: e.f, dir: e.s > 0 ? 'up' : 'down', pooledPx: e.size, runMaxOfThreshold: +(e.run.max / thr).toFixed(2) })) };
}
const res = { from: T0, to: T1, warmFrom: T0 + 60, thresholdPx: thr, count: {} };
for (const k of Object.keys(pools)) res.count[k] = worst(pools[k].events, T0 + 60, T1);
res.ticks = ticks.filter((r) => r.tick >= T0 + 60);
fs.writeFileSync(outPath, JSON.stringify(res, null, 1));
for (const k of Object.keys(res.count)) console.log(`${k.padEnd(7)} ${res.count[k].flashes} flashes (worst second from ${res.count[k].at}); events ${res.count[k].events.map((e) => e.tick + e.dir[0]).join(' ')}`);
