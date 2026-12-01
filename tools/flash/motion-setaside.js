// The smooth-motion set-aside (Legal RL-327; docs/legal/flash-reading-rulings.md section 2). AN OPTION, OFF BY DEFAULT. IT COUNTS FOR NO GATE until Legal rules again: the gate, the nightly and the release
// record read the analyser without it. The per-pixel count stays; a general-flash change is set aside only when smooth movement of the picture explains it:
//   1 the pixel's new value matches the earlier frame moved along the measured motion; whatever is left over is counted (the count then runs on the leftover);
//   2 the movement is one direction, steadily, for the whole counting window on BOTH sides of the change (one second; two for the two-second reading); a steady zoom is one direction per place;
//     places moving against each other inside one area window, and not as one zoom, set nothing aside there;
//   3 from one frame to the next the picture moves less than a quarter of the pattern's repeat (told by looking for a second place the picture also fits, within four times the step);
//   4 when in doubt it counts: no match, two possible answers, a reversal, a step past the search, new picture coming in at the edge;
//   5 red is never set aside (this file is not given the red masks).
// Wherever any of this is not met, the masks are the analyser's own, unchanged.
'use strict';

const DEFAULTS = {
  block: 16,        // block size at half the analysed size
  maxStep: 12,      // the largest step searched, in half-size pixels a frame (24 analysed pixels)
  tol: 0.045,       // a pixel is matched when what is left (after the sub-pixel slack and the block's overall brightening) is within this ("well within 0.10")
  badShare: 0.04,   // a block whose best move leaves more than this share of its pixels unmatched has no known motion
  slack: 0.25,      // sub-pixel slack: this share of the local step in luminance
  dirCos: 0.7,      // a block's moves must agree with its recent direction at least this much (about 45 degrees)
  minMove: 0.4,     // steps under this (half-size pixels) have no direction
  // Which doubts spoil the whole counting window. 'window' (the default, the strictest): any doubtful frame for a block, of any kind, spoils one memory on either side. 'frame': a reversal or layers
  // against each other still spoil the window (they are about its direction); a frame with no match, two answers or new picture at the edge counts ITSELF only (its plain change goes into the leftover).
  // Which of the two is condition 2 and 4's meaning is Legal's to say.
  doubt: 'window',
};
const REASONS = ['nomatch', 'step', 'reverse', 'layers', 'edge'];

function half(lum, w, h) {
  const hw = w >> 1, hh = h >> 1, out = new Float32Array(hw * hh);
  for (let y = 0; y < hh; y++) for (let x = 0; x < hw; x++) { const i = 2 * y * w + 2 * x; out[y * hw + x] = 0.25 * (lum[i] + lum[i + 1] + lum[i + w] + lum[i + w + 1]); }
  return out;
}
// how fast the picture changes here: the range over the pixel and its four neighbours (the whole step of an edge, also for the pixel half-way across it)
function steep(img, w, h) {
  const out = new Float32Array(w * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x;
    let lo = img[i], hi = img[i], u;
    if (x > 0) { u = img[i - 1]; if (u < lo) lo = u; if (u > hi) hi = u; }
    if (x < w - 1) { u = img[i + 1]; if (u < lo) lo = u; if (u > hi) hi = u; }
    if (y > 0) { u = img[i - w]; if (u < lo) lo = u; if (u > hi) hi = u; }
    if (y < h - 1) { u = img[i + w]; if (u < lo) lo = u; if (u > hi) hi = u; }
    out[i] = hi - lo;
  }
  return out;
}
// bilinear sample, or NaN outside the picture
function at(img, w, h, x, y) {
  if (x < -0.001 || y < -0.001 || x > w - 0.999 || y > h - 0.999) return NaN;
  const x0 = Math.max(0, Math.min(w - 1, Math.floor(x))), y0 = Math.max(0, Math.min(h - 1, Math.floor(y)));
  const fx = Math.max(0, x - x0), fy = Math.max(0, y - y0), x1 = Math.min(w - 1, x0 + 1), y1 = Math.min(h - 1, y0 + 1);
  return (img[y0 * w + x0] * (1 - fx) + img[y0 * w + x1] * fx) * (1 - fy) + (img[y1 * w + x0] * (1 - fx) + img[y1 * w + x1] * fx) * fy;
}

/** The block motion of one frame against the one before: { vx, vy, why } per block (why: 0 known, else 1 + the index in REASONS). The step is where the picture now at p was: p - v. Pure. */
function blockMotion(cur, prev, prevSteep, w, h, o) {
  const B = o.block, bw = Math.ceil(w / B), bh = Math.ceil(h / B);
  const vx = new Float32Array(bw * bh), vy = new Float32Array(bw * bh), why = new Uint8Array(bw * bh);
  const stillAt = new Uint8Array(bw * bh);
  const px = new Int32Array(B * B), py = new Int32Array(B * B), val = new Float32Array(B * B), diff = new Float32Array(B * B);
  // disk of integer offsets, nearest first
  const R = o.maxStep, disk = [];
  for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) if (dx * dx + dy * dy <= R * R) disk.push([dx, dy, Math.hypot(dx, dy)]);
  disk.sort((a, b) => a[2] - b[2]);
  for (let by = 0; by < bh; by++) for (let bx = 0; bx < bw; bx++) {
    const k = by * bw + bx;
    let n = 0;
    for (let y = by * B; y < Math.min(h, (by + 1) * B); y++) for (let x = bx * B; x < Math.min(w, (bx + 1) * B); x++) { px[n] = x; py[n] = y; val[n] = cur[y * w + x]; n++; }
    // a block that has not changed has not moved (most of a still picture: not searched)
    let still = true;
    for (let j = 0; j < n && still; j++) { const d = val[j] - prev[py[j] * w + px[j]]; if (d > 0.01 || d < -0.01) still = false; }
    if (still) { stillAt[k] = 1; continue; }
    // how badly the move (dx, dy) fits: the share of pixels left over, with the block's own overall brightening taken out first (a flash on a moving picture must not hide the motion; the leftover keeps it)
    // (a whole-pixel step is read straight from the picture: most steps tried are whole ones)
    const misfit = (dx, dy, loose, stop) => {
      const whole = Number.isInteger(dx) && Number.isInteger(dy);
      const sample = (j) => {
        const sx = px[j] - dx, sy = py[j] - dy;
        if (whole) return sx < 0 || sy < 0 || sx >= w || sy >= h ? NaN : prev[sy * w + sx];
        return at(prev, w, h, sx, sy);
      };
      // the block's overall brightening, from every fifth pixel (a step that shares no divisor with common window spacings)
      let m = 0, sum = 0;
      for (let j = 0; j < n; j += 5) { const s = sample(j); if (s === s) { sum += val[j] - s; m++; } }
      if (m < n * 0.7 / 5) return 2;                   // mostly new picture from outside: this move cannot be checked
      const mean = sum / m;
      let bad = 0, seenPx = 0, gone = 0;
      const most = Math.floor(stop * n);
      for (let j = 0; j < n; j++) {
        const s = sample(j);
        if (s !== s) { gone++; continue; }
        seenPx++;
        let left = val[j] - s - mean;
        if (left < 0) left = -left;
        if (left <= o.tol) continue;
        const sx = Math.max(0, Math.min(w - 1, Math.round(px[j] - dx))), sy = Math.max(0, Math.min(h - 1, Math.round(py[j] - dy)));
        if (left > o.tol + loose * prevSteep[sy * w + sx]) { if (++bad > most) return 1; }
      }
      return gone > n * 0.3 ? 2 : bad / Math.max(1, seenPx);
    };
    // the smallest step that fits (integer steps with a half-pixel slack), then the best half step near it
    let first = null;
    for (const [dx, dy] of disk) if (misfit(dx, dy, 0.55, o.badShare) <= o.badShare) { first = [dx, dy]; break; }
    if (!first) { why[k] = 1; continue; }
    let best = first, bestM = misfit(first[0], first[1], 0.3, 1);
    for (let j = -2; j <= 2; j++) for (let i = -2; i <= 2; i++) {
      const dx = first[0] + i * 0.5, dy = first[1] + j * 0.5, m = misfit(dx, dy, 0.3, 1);
      if (m < bestM - 1e-9 || (m <= bestM + 1e-9 && Math.hypot(dx, dy) < Math.hypot(best[0], best[1]))) { best = [dx, dy]; bestM = m; }
    }
    vx[k] = best[0]; vy[k] = best[1];
    const step = Math.hypot(best[0], best[1]);
    if (step < o.minMove) { vx[k] = 0; vy[k] = 0; continue; }
    // condition 3: does the picture also fit somewhere else within four times the step? Fits joined to the chosen one are the same answer (an edge fits anywhere along itself); a separate one is a repeat
    const reach = Math.ceil(4 * step + 0.5);
    const size = 2 * reach + 1, good = new Int8Array(size * size);
    const cx = Math.round(best[0]), cy = Math.round(best[1]);
    const fits = (ix, iy) => {
      const g = iy * size + ix;
      if (!good[g]) { const dx = cx + ix - reach, dy = cy + iy - reach; good[g] = misfit(dx, dy, 0.55, o.badShare) <= o.badShare ? 1 : -1; }
      return good[g] === 1;
    };
    const joined = new Uint8Array(size * size);
    const queue = [[reach, reach]];
    joined[reach * size + reach] = 1;
    while (queue.length) {
      const [ix, iy] = queue.pop();
      for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
        const nx = ix + i, ny = iy + j;
        if (nx < 0 || ny < 0 || nx >= size || ny >= size || joined[ny * size + nx]) continue;
        if (fits(nx, ny)) { joined[ny * size + nx] = 1; queue.push([nx, ny]); }
      }
    }
    other: for (let iy = 0; iy < size; iy++) for (let ix = 0; ix < size; ix++) {
      if (joined[iy * size + ix] || Math.hypot(ix - reach, iy - reach) > 4 * step + 0.5) continue;
      if (fits(ix, iy)) { why[k] = 2; break other; }
    }
  }
  return { vx, vy, why, bw, bh, still: stillAt };
}

/** The half-size step of each block, made finer on the full-size picture (to a quarter of a pixel). Writes m.fx, m.fy in full-size pixels a frame. Pure but for m. */
function refine(m, cur, prev, w, h, o) {
  const B = o.block * 2, n = m.bw * m.bh;
  m.fx = new Float32Array(n); m.fy = new Float32Array(n);
  for (let by = 0; by < m.bh; by++) for (let bx = 0; bx < m.bw; bx++) {
    const k = by * m.bw + bx;
    if (m.why[k]) continue;
    if (m.vx[k] === 0 && m.vy[k] === 0 && m.still[k]) continue;
    const x0 = bx * B, x1 = Math.min(w, x0 + B), y0 = by * B, y1 = Math.min(h, y0 + B);
    // how much is left over with this step (the block's own overall brightening taken out), over every other pixel
    const score = (dx, dy) => {
      let sum = 0, count = 0;
      for (let y = y0; y < y1; y += 2) for (let x = x0; x < x1; x++) { const s = at(prev, w, h, x - dx, y - dy); if (!Number.isNaN(s)) { sum += cur[y * w + x] - s; count++; } }
      if (!count) return Infinity;
      const mean = sum / count;
      let left = 0;
      for (let y = y0; y < y1; y += 2) for (let x = x0; x < x1; x++) { const s = at(prev, w, h, x - dx, y - dy); if (!Number.isNaN(s)) left += Math.abs(cur[y * w + x] - s - mean); }
      return left / count;
    };
    let bx0 = 2 * m.vx[k], by0 = 2 * m.vy[k], best = score(bx0, by0);
    for (const step of [0.5, 0.25]) {
      const cx = bx0, cy = by0, reach = step === 0.5 ? 2 : 1;
      for (let j = -reach; j <= reach; j++) for (let i = -reach; i <= reach; i++) {
        const dx = cx + i * step, dy = cy + j * step, s = score(dx, dy);
        if (s < best - 1e-7 || (s <= best + 1e-7 && Math.hypot(dx, dy) < Math.hypot(bx0, by0))) { best = s; bx0 = dx; by0 = dy; }
      }
    }
    m.fx[k] = bx0; m.fy[k] = by0;
    m.vx[k] = bx0 / 2; m.vy[k] = by0 / 2;
  }
}

/** Condition 2 across places: in each area window, blocks moving against each other must be one zoom (a shift plus a scale); otherwise nothing is set aside there. A block that fits in two places is still
 * heard here (its nearest step), so that a second layer cannot hide by being ambiguous. Marks `why` (4). */
function layers(m, o, winBw, winBh) {
  const { vx, vy, why, bw, bh } = m;
  const mark = [];
  for (let y0 = 0; y0 + 1 <= Math.max(1, bh - winBh + 1); y0 += Math.max(1, winBh >> 1)) for (let x0 = 0; x0 + 1 <= Math.max(1, bw - winBw + 1); x0 += Math.max(1, winBw >> 1)) {
    const pts = [];
    for (let y = y0; y < Math.min(bh, y0 + winBh); y++) for (let x = x0; x < Math.min(bw, x0 + winBw); x++) { const k = y * bw + x; if ((why[k] === 0 || why[k] === 2) && Math.hypot(vx[k], vy[k]) >= 2 * o.minMove) pts.push([x, y, vx[k], vy[k], k]); }
    if (pts.length < 2) continue;
    let against = false;
    for (let i = 0; i < pts.length && !against; i++) for (let j = i + 1; j < pts.length; j++) if (pts[i][2] * pts[j][2] + pts[i][3] * pts[j][3] < 0) { against = true; break; }
    if (!against) continue;
    // least squares for v = t + s * p
    let mx = 0, my = 0, mu = 0, mv = 0;
    for (const p of pts) { mx += p[0]; my += p[1]; mu += p[2]; mv += p[3]; }
    mx /= pts.length; my /= pts.length; mu /= pts.length; mv /= pts.length;
    let num = 0, den = 0;
    for (const p of pts) { num += (p[0] - mx) * (p[2] - mu) + (p[1] - my) * (p[3] - mv); den += (p[0] - mx) ** 2 + (p[1] - my) ** 2; }
    const s = den ? num / den : 0;
    let worst = 0;
    // how far each block is from that one zoom, against what it may be out by: three quarters of a half-size pixel (the steps are measured to about that), or a third of its own step
    for (const p of pts) worst = Math.max(worst, Math.hypot(p[2] - mu - s * (p[0] - mx), p[3] - mv - s * (p[1] - my)) / Math.max(0.75, 0.35 * Math.hypot(p[2], p[3])));
    if (worst > 1) for (let y = y0; y < Math.min(bh, y0 + winBh); y++) for (let x = x0; x < Math.min(bw, x0 + winBw); x++) mark.push(y * bw + x);
  }
  for (const k of mark) if (why[k] === 0) why[k] = 4;
}

/** Condition 2 in time: a block's step turning away from its recent direction is a reversal. Marks `why` (3) on that frame. `motions` are in frame order. */
function reversals(motions, o) {
  if (!motions.length) return;
  const some = motions.find((m) => m);
  if (!some) return;
  const nb = some.why.length;
  const dx = new Float32Array(nb), dy = new Float32Array(nb), seen = new Uint8Array(nb);
  for (const m of motions) {
    if (!m) continue;
    for (let k = 0; k < nb; k++) {
      if (m.why[k] !== 0) continue;
      const len = Math.hypot(m.vx[k], m.vy[k]);
      if (len < o.minMove) continue;
      const ux = m.vx[k] / len, uy = m.vy[k] / len;
      if (seen[k]) {
        const ref = Math.hypot(dx[k], dy[k]) || 1;
        // a whole-pixel step of a slow diagonal wobbles: steps of one half-size pixel or less may differ by up to 90 degrees without being a reversal
        if ((ux * dx[k] + uy * dy[k]) / ref < (len <= 1 ? 0 : o.dirCos)) m.why[k] = 3;
        dx[k] = 0.7 * dx[k] + 0.3 * ux; dy[k] = 0.7 * dy[k] + 0.3 * uy;
        if (m.why[k] === 3) { dx[k] = ux; dy[k] = uy; }
      } else { dx[k] = ux; dy[k] = uy; seen[k] = 1; }
    }
  }
}

/**
 * The set-aside for one clip at one analysed size. Use: measure(k, lum) for every frame in order, then finish(), then for every frame again apply(k, lum, detector, counts, slot) right after the
 * analyser's own detector.push. `memories` are the detectors' memory lengths (one second, and two for the cross-check), `Detector` is the analyser's WindowDetector, `window` its area window [w, h].
 * apply() rewrites detector.upMask / downMask and returns the new { up, down }. report() says how much was set aside and why the rest was not.
 */
function createSetAside({ w, h, frames, memories, delta, dark, window: areaWindow, Detector, options = {}, motions: given = null }) {
  const o = Object.assign({}, DEFAULTS, options);
  const hw = w >> 1, hh = h >> 1, n = w * h, B = o.block;
  const bw = Math.ceil(hw / B), bh = Math.ceil(hh / B);
  const winBw = Math.max(1, Math.round(areaWindow[0] / 2 / B)), winBh = Math.max(1, Math.round(areaWindow[1] / 2 / B));
  const motions = given || new Array(frames).fill(null);   // given: a second analysis of the same clip reuses what was measured
  let prevHalf = null, prevLum = null;
  const badSince = [];                                                 // per memory: [frame] -> Uint8Array of why a block may not be set aside there (0 = may)
  const states = memories.map((H) => ({ H, det: new Detector(n, delta, Infinity, H), S: new Float32Array(n) }));
  const seen = { changed: 0, aside: 0, why: Object.fromEntries(REASONS.map((r) => [r, 0])) };

  function measure(k, lum) {
    if (given) return;
    const cur = half(lum, w, h);
    if (prevHalf) { const m = blockMotion(cur, prevHalf, steep(prevHalf, hw, hh), hw, hh, o); refine(m, lum, prevLum, w, h, o); layers(m, o, winBw, winBh); motions[k] = m; }
    prevHalf = cur;
    prevLum = Float32Array.from(lum);
  }

  function finish() {
    if (!given) reversals(motions, o);
    for (let s = 0; s < memories.length; s++) {
      const H = memories[s];
      const nb = bw * bh, out = new Array(frames);
      for (let k = 0; k < frames; k++) out[k] = new Uint8Array(nb);
      for (let b = 0; b < nb; b++) {
        // a block may be set aside at frame k only if no frame within one memory on either side of k is in doubt
        const bad = new Int8Array(frames);
        for (let k = 0; k < frames; k++) bad[k] = motions[k] ? motions[k].why[b] : 1;
        bad[0] = 0;
        // under 'frame', only the doubts about direction (3 reversal, 4 layers) spread over the window
        const alone = new Uint8Array(frames);
        if (o.doubt === 'frame') for (let k = 0; k < frames; k++) if (bad[k] === 1 || bad[k] === 2) { alone[k] = bad[k]; bad[k] = 0; }
        let last = -1e9, lastWhy = 0;
        for (let k = 0; k < frames; k++) { if (bad[k]) { last = k; lastWhy = bad[k]; } if (k - last < H) out[k][b] = lastWhy; }
        let next = 1e9, nextWhy = 0;
        for (let k = frames - 1; k >= 0; k--) { if (bad[k]) { next = k; nextWhy = bad[k]; } if (!out[k][b] && next - k < H) out[k][b] = nextWhy; }
        for (let k = 0; k < frames; k++) if (!out[k][b] && alone[k]) out[k][b] = alone[k];
      }
      badSince[s] = out;
    }
  }

  // the leftover of frame k against the frame before moved along each block's step: what the motion does not explain (new picture from outside the frame is all leftover, and marked)
  function leftover(k, lum, prev, prevSteepFull, out, edge) {
    const m = motions[k];
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = y * w + x;
      const b = Math.min(bh - 1, Math.floor((y >> 1) / B)) * bw + Math.min(bw - 1, Math.floor((x >> 1) / B));
      // a block whose motion is not known this frame has no leftover to speak of: its plain change goes in
      if (m.why[b] === 1 || m.why[b] === 2) { out[i] = lum[i] - prev[i]; edge[i] = 0; continue; }
      const mx = m.fx[b], my = m.fy[b];
      const sx = x - mx, sy = y - my;
      const s = at(prev, w, h, sx, sy);
      if (Number.isNaN(s)) { out[i] = lum[i] - prev[i]; edge[i] = 1; continue; }
      edge[i] = 0;
      const e = lum[i] - s;
      // a still block is compared exactly; a moving one gets the slack of the step's own precision where the picture changes fast
      const allow = mx === 0 && my === 0 ? 0 : o.slack * prevSteepFull[Math.max(0, Math.min(h - 1, Math.round(sy))) * w + Math.max(0, Math.min(w - 1, Math.round(sx)))];
      out[i] = e > allow ? e - allow : e < -allow ? e + allow : 0;
    }
  }

  const res = new Float32Array(n), edge = new Uint8Array(n), prevFull = new Float32Array(n);
  let steepFull = null, resFor = -1, havePrev = false;

  function apply(k, lum, rawDet, counts, slot) {
    const st = states[slot];
    if (resFor !== k) {
      if (havePrev && motions[k]) leftover(k, lum, prevFull, steepFull, res, edge); else { res.fill(0); edge.fill(0); }
      prevFull.set(lum); steepFull = steep(prevFull, w, h); havePrev = true; resFor = k;
    }
    // the compensated signal: the running sum of the leftovers. An edge pixel (new picture) carries the plain change
    for (let i = 0; i < n; i++) st.S[i] += res[i];
    st.det.push(st.S);
    const may = badSince[slot][k];
    let up = 0, down = 0;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = y * w + x;
      const b = Math.min(bh - 1, Math.floor((y >> 1) / B)) * bw + Math.min(bw - 1, Math.floor((x >> 1) / B));
      const rawUp = rawDet.upMask[i], rawDown = rawDet.downMask[i];
      let u = rawUp, d = rawDown;
      const reason = may[b] || (edge[i] ? 5 : 0);
      if (!reason) {
        // the darker state below `dark`, on the real picture: for a rise it is the leftover's rise below the present value
        u = st.det.upMask[i] && lum[i] - (st.S[i] - st.det.min[i]) < dark ? 1 : 0;
        d = st.det.downMask[i] && lum[i] < dark ? 1 : 0;
      }
      if (slot === 0 && (rawUp || rawDown)) {
        seen.changed++;
        if (!(u || d)) seen.aside++; else if (reason) seen.why[REASONS[reason - 1]]++;
      }
      rawDet.upMask[i] = u; rawDet.downMask[i] = d;
      up += u; down += d;
    }
    return { up, down };
  }

  function report() {
    return { changedPx: seen.changed, setAsidePx: seen.aside, setAsideShare: seen.changed ? seen.aside / seen.changed : 0, keptWhy: Object.fromEntries(REASONS.map((r) => [r, seen.changed ? seen.why[r] / seen.changed : 0])) };
  }

  return { measure, finish, apply, report, motions };
}

module.exports = { DEFAULTS, REASONS, createSetAside, blockMotion, refine, half, steep };
