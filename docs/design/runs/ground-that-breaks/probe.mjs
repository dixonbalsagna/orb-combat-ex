// Rough model for docs/design/ground-that-breaks.md section 3: landings scattered along one line of ground, 0.1 bh cells, no engine.
// Run: node docs/design/runs/ground-that-breaks/probe.mjs (seconds). Columns: rough share, deepest point (bh), landings that dug nothing.
// 'now' is World's cut-only craters; 'rules' adds brokenGives 0.25, the bigger-blow exemption and placeFloor 2; 'repeats' adds the code's repeatCraters rule at 2.
// Worst case on purpose: a real fight's line turns and drifts. For comparing rules, not for predicting a match.
const C = 0.1, rng = (s) => () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const prof = (u, d, hr) => { let h = 0; if (u < 1) { const t = 1 - u * u; h = -d * t * t; if (u > 0.5) { const a = (u - 0.5) / 0.5; h += hr * a * a * (3 - 2 * a); } } else if (u < 2) { const b = u - 1; h = hr * (1 - b * b * (3 - 2 * b)); } return h; };
function run({ n, R, W, len = 600, rules, repeats, tiers, view = 15, seed }) {
  const f = rng(seed), N = Math.round(len / C), h = new Float64Array(N), br = new Float64Array(N), big = new Float64Array(N), cr = []; let x = len / 2, nodig = 0, last = null;
  for (let k = 1; k <= n; k++) {
    x += (len / 2 - x) * 0.04 + (f() + f() + f() - 1.5) * W * 0.16; x = Math.max(90, Math.min(len - 90, x));
    let R0 = tiers ? tiers[Math.min(tiers.length - 1, Math.floor((k - 1) / n * tiers.length))] : R, free = false, X = x;
    if (repeats) { const c = cr.findLast((c) => Math.abs(c.x - x) <= 0.5 * c.r); if (c && c.m < 2 && R0 < c.r * 1.25) { R0 = Math.max(R0, c.r * 1.25); X = c.x; free = true; cr.push({ x: X, r: R0, m: c.m + 1 }); } else cr.push({ x, r: R0, m: c ? 9 : 0 }); }
    const i = Math.round(X / C), w = Math.round(R0 / C); let old = 0, tot = 0, maxR = 0; for (let j = i - w; j <= i + w; j++) { tot++; if (br[j]) old++; maxR = Math.max(maxR, br[j]); } old /= tot;
    const q = Math.round(1.2 * R0 / C), relief = (h[i - q] + h[i + q]) / 2 - h[i], d0 = 0.22 * R0; let d = Math.min(d0, 0.26 * R0 - relief);
    if (rules) { if (!free && R0 < 1.25 * maxR) d *= 1 - 0.75 * old; d = Math.min(d, Math.max(0, h[i] + 2 * Math.max(d0, big[i]))); }
    if (d < 0.08) nodig++; else { const m = Math.round(2 * R0 / C); for (let j = i - m; j <= i + m; j++) { const v = prof(Math.abs(j - i) * C / R0, d, rim(R0) * d); h[j] += br[j] && v > 0 ? 0 : v; } }
    for (let j = i - w; j <= i + w; j++) { br[j] = Math.max(br[j], R0); big[j] = Math.max(big[j], d0); } last = i;
  }
  let t = 0, far = 0, deep = 0; for (let j = last - view / 2 / C; j <= last + view / 2 / C; j++) { const J = Math.round(j); t++; if (Math.abs(h[J + 20] - h[J]) > 0.5) far++; deep = Math.min(deep, h[J]); }
  return [far / t, -deep, nodig / n];
}
const rim = (R) => { const E = (R * 75 / 160) ** 2, t = Math.max(0, Math.min(1, (E - 1) / 15)); return Math.min(0.4, (0.4 + 0.6 * t * t * (3 - 2 * t)) * 0.5 / 0.6); };
for (const R of [5.4, 7.5, 10.5, 14.6, 4.74, 1.9]) console.log("rim", R, (rim(R) * 0.22 * R).toFixed(2));
const T = [5.4, 7.5, 10.5, 14.6], T2 = [3.8, 6.0, 9.4, 14.6];
for (const [name, o] of [['duel t1 30', { n: 30, R: 5.4, W: 80 }], ['duel t4 30', { n: 30, R: 14.6, W: 160, view: 24 }], ['duel climbing 1..4, 35', { n: 35, tiers: T, W: 120 }], ['duel climbing, smaller tier 1, 35', { n: 35, tiers: T2, W: 120 }], ['pile-on today 300', { n: 300, R: 4.74, W: 80 }], ['pile-on new t1 300', { n: 300, R: 1.9, W: 80 }], ['pile-on new t4 300', { n: 300, R: 5.2, W: 80 }]]) {
  const line = []; for (const [vn, v] of [['now', {}], ['rules, no repeats', { rules: true }], ['rules + repeats', { rules: true, repeats: true }]]) { const a = [0, 0, 0]; for (let s = 1; s <= 200; s++) run({ ...o, ...v, seed: s * 7919 }).forEach((z, i) => { a[i] += z / 200; }); line.push(`${vn}: ${(100 * a[0]).toFixed(0)}% deep ${a[1].toFixed(1)} nodig ${(100 * a[2]).toFixed(0)}%`); } console.log(name.padEnd(36) + line.join(' | ')); }
