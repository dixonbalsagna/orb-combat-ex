// Pictures straight from node: a slanted view, a plan and a cut-through. Flat tones and hard edges. Nothing here feeds a rule.
import { Img } from '../../planet-gen/lib/img.mjs';
const mul = (c, k) => [Math.min(255, c[0] * k), Math.min(255, c[1] * k), Math.min(255, c[2] * k)];
export const BG = [24, 28, 38];
// Read a square of ground once: size units across, step apart, round (u0, v0).
export function read(W, u0, v0, size, step) {
  const n = Math.floor(size / step) + 1, h = new Float32Array(n * n), top = new Float32Array(n * n), A = new Array(n * n), o = size / 2;
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const r = W.at(u0 - o + i * step, v0 - o + j * step), k = j * n + i; h[k] = r.h; top[k] = r.h + (r.piece || 0); if (r.wet !== null && r.wet !== undefined && r.wet > top[k]) top[k] = r.wet; A[k] = r; }
  return { W, u0, v0, size, step, n, h, top, A, o };
}
let SUN = (() => { const a = [-0.55, 0.35, 0.62], l = Math.hypot(...a); return a.map((x) => x / l); })();
export function sunFrom(angle, high = 0.62) { const l = Math.hypot(0.65, high); SUN = [Math.cos(angle) * 0.65 / l, Math.sin(angle) * 0.65 / l, high / l]; }   // which way the light comes from
function tone(nx, ny, nz) { const d = nx * SUN[0] + ny * SUN[1] + nz * SUN[2]; return d > 0.72 ? 1.12 : d > 0.45 ? 0.95 : d > 0.15 ? 0.74 : 0.55; }
function surf(F, x, y, z) {   // the colour of what we hit at height z above sample (x, y)
  const i = Math.min(F.n - 1, Math.max(0, Math.round(x))), j = Math.min(F.n - 1, Math.max(0, Math.round(y))), k = j * F.n + i, r = F.A[k], u = F.u0 - F.o + x * F.step, v = F.v0 - F.o + y * F.step;
  if (r.wet !== null && r.wet !== undefined && r.wet >= r.h && z >= r.wet - 0.5) return r.wetMat || [46, 98, 128];
  if (r.piece > 0 && z > r.h + 0.5) return r.pmatAt ? r.pmatAt(z) : r.pmat;
  if (r.crack > 0.5) return mul(r.crackMat || F.W.mat(u, v, r.h), 0.42);
  if (r.mat && z > r.h - 3) return r.mat;
  return F.W.mat(u, v, Math.min(z, r.h) - 0.5);
}
// Slanted view from yaw, pitch (radians) and a distance; the target is the middle of the square.
export function view(F, { w = 1000, h = 560, yaw = -0.9, pitch = 0.62, dist = null, fov = 0.72, look = [0, 0, 0] } = {}) {
  const im = new Img(w, h, BG), n = F.n, T = F.top; let hi = -1e9, lo = 1e9, sum = 0; for (let k = 0; k < T.length; k++) { if (T[k] > hi) hi = T[k]; if (T[k] < lo) lo = T[k]; sum += F.h[k]; }
  const mid = sum / T.length, D = dist || F.size * 0.95, cp = Math.cos(pitch), sp = Math.sin(pitch), f = [Math.cos(yaw) * cp, Math.sin(yaw) * cp, -sp], cam = [look[0] - f[0] * D, look[1] - f[1] * D, mid + look[2] - f[2] * D];
  const r = [-Math.sin(yaw), Math.cos(yaw), 0].map((x) => -x), up = [Math.cos(yaw) * sp, Math.sin(yaw) * sp, cp], st = F.step;
  const at = (x, y) => T[(y | 0) * n + (x | 0)];
  for (let py = 0; py < h; py++) for (let px = 0; px < w; px++) {
    const a = (px - w / 2) / h * 2 * fov, b = (h / 2 - py) / h * 2 * fov, d = [0, 1, 2].map((k) => f[k] + r[k] * a + up[k] * b);
    if (Math.abs(d[2]) < 1e-3) d[2] = -1e-3;
    let t0 = d[2] < 0 ? (hi + 1 - cam[2]) / d[2] : 0, t1 = Math.min(D * 2.2, ((d[2] < 0 ? lo - 1 : hi + 1) - cam[2]) / d[2]); if (t0 < 0) t0 = 0;
    const dt = st * 0.7 / Math.hypot(d[0], d[1]), X = (t) => (cam[0] + d[0] * t + F.o) / st, Y = (t) => (cam[1] + d[1] * t + F.o) / st;
    for (let t = t0; t < t1 + dt; t += dt) {
      let x = X(t) + 0.5, y = Y(t) + 0.5; if (x < 1 || y < 1 || x >= n - 1 || y >= n - 1) continue;
      let z = cam[2] + d[2] * t; if (z > at(x, y)) continue;
      { let a0 = t - dt, a1 = t; for (let q = 0; q < 5; q++) { const m = (a0 + a1) / 2, mx = X(m) + 0.5, my = Y(m) + 0.5; if (mx >= 1 && my >= 1 && mx < n - 1 && my < n - 1 && cam[2] + d[2] * m <= at(mx, my)) a1 = m; else a0 = m; } x = X(a1) + 0.5; y = Y(a1) + 0.5; z = cam[2] + d[2] * a1; }
      const g = at(x, y), wall = z < g - st * 1.2, xi = x | 0, yi = y | 0;
      let nx = (at(xi - 1, yi) - at(xi + 1, yi)) / (2 * st), ny = (at(xi, yi - 1) - at(xi, yi + 1)) / (2 * st), nz = 1; const l = Math.hypot(nx, ny, nz);
      let k = wall ? tone(nx / l, ny / l, 0.1) * 0.92 : tone(nx / l, ny / l, nz / l);
      // hard shadow
      const zz = Math.max(z, g - (wall ? 1e9 : 0)); let sh = false; for (let q = 2; q < 90; q++) { const sx = x + SUN[0] * q * 1.5, sy = y + SUN[1] * q * 1.5; if (sx < 1 || sy < 1 || sx >= n - 1 || sy >= n - 1) break; if (at(sx, sy) > (wall ? z : g) + SUN[2] * q * 1.5 * st + 1.5) { sh = true; break; } }
      if (sh) k = Math.min(k, 0.58);
      im.set(px, py, mul(surf(F, x - 0.5, y - 0.5, wall ? z : g), k)); break;
    }
  }
  return im;
}
export function plan(F, { px = 500 } = {}) {
  const im = new Img(px, px, BG), n = F.n, T = F.top;
  for (let y = 0; y < px; y++) for (let x = 0; x < px; x++) {
    const fx = x / px * (n - 1), fy = (1 - y / px) * (n - 1), i = Math.max(1, Math.min(n - 2, Math.round(fx))), j = Math.max(1, Math.min(n - 2, Math.round(fy)));
    let nx = (T[j * n + i - 1] - T[j * n + i + 1]) / (2 * F.step), ny = (T[(j - 1) * n + i] - T[(j + 1) * n + i]) / (2 * F.step); const l = Math.hypot(nx, ny, 1);
    im.set(x, y, mul(surf(F, i, j, T[j * n + i]), tone(nx / l, ny / l, 1 / l)));
  }
  return im;
}
// A cut-through along the line through (u0, v0) at angle a: what is left, what lies under it, and the healthy ground as a line. up: how much taller than true.
export function section(W, { u0 = 0, v0 = 0, a = 0, len = 1600, w = 1000, h = 260, up = 1, depth = null } = {}) {
  const im = new Img(w, h, BG), s = len / w, c = Math.cos(a), n = Math.sin(a); let hi = -1e9; const R = [], O = [];
  for (let x = 0; x < w; x++) { const t = (x - w / 2) * s, u = u0 + c * t, v = v0 + n * t, r = W.at(u, v), H = (W.old || W.raw)(u, v); R.push([u, v, r]); O.push(H); hi = Math.max(hi, H, r.h + (r.piece || 0)); }
  const top = hi + 24 * s / up, Y = (z) => Math.round((top - z) / s * up);
  for (let x = 0; x < w; x++) {
    const [u, v, r] = R[x];
    for (let y = Math.max(0, Y(r.h + (r.piece || 0))); y < h; y++) {
      const z = top - y * s / up; let col;
      if (z > r.h) col = r.pmatAt ? r.pmatAt(z) : r.pmat; else { col = W.mat(u, v, z); if (r.mat && z > r.h - 5) col = r.mat; if (r.crack > 0.5 && z > r.h - 14) col = mul(col, 0.4); }
      if (col) im.set(x, y, col);
    }
    if (r.wet !== null && r.wet !== undefined && r.wet > r.h) for (let y = Math.max(0, Y(r.wet)); y < Math.min(h, Y(r.h)); y++) im.set(x, y, r.wetMat && y - Y(r.wet) < 5 / s * up ? r.wetMat : [46, 98, 128]);
    if (x % 6 < 3) { const y = Y(O[x]); if (O[x] > r.h + 1) im.set(x, y, [236, 236, 240]); }
  }
  return im;
}
export { Img };
