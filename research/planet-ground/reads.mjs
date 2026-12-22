// How far the broken ground you see is from two simpler readings the match could use, in bedded rock on flat ground.
// Plain ledges: the same beds and the same cut, but no blocks, cracks, sag or tipped slabs. Same blocks: the block rule itself, but no cracks, sag or tipped slabs.
// node research/planet-ground/reads.mjs
import { makeWorld, blow } from './lib/world.mjs';
import * as K from './kinds/layered.mjs';
const BH = 75, LIMIT = BH / 4, P = K.P, pct = (a, p) => a[Math.floor((a.length - 1) * p)], lie = (u, v, s, n) => P.dip * (u * Math.cos(P.dipDir) + v * Math.sin(P.dipDir)) + P.warp * n(u, v, P.warpScale, s + 31);
const { noise2 } = await import('./lib/world.mjs');
function plain(W, u, v, blocks) {
  const H = W.H0(u, v), d = W.cut(u, v); if (d <= 0) return H; const o = lie(u, v, W.seed, noise2) + W.rise(u, v).L, g = H - d - o; let [i, lo, hi] = K.bed(W, H - o);
  for (let k = 0; k < 40; k++) { if (K.hard(W, i)) { let m = g; if (blocks) { const c = K.block(W, i, hi - lo, u, v), dc = W.cut(c.u, c.v); m = dc > 0.5 ? W.H0(c.u, c.v) - dc - lie(c.u, c.v, W.seed, noise2) - W.rise(c.u, c.v).L : 1e9; } if (m >= (lo + hi) / 2) return Math.min(H, hi + o); } else if (g >= lo) return Math.min(H, g + o); hi = lo; [i, lo] = K.bed(W, lo - 0.01); } return g + o;
}
const rows = [['the match reads', 'blow', 'where', 'middle', 'worst tenth', 'most', 'share over a quarter body', 'nearest matching height: worst tenth', 'most']];
for (const how of ['plain ledges', 'same blocks']) for (const [name, r, d] of [['full hit, tier 1', 3.8, 1.6], ['full hit, tier 4', 10.2, 4.3]]) {
  const A = { 'in the hole': [[], []], 'the raised edge': [[], []], 'loose slabs': [[], []] };
  for (let s = 1; s <= 4; s++) {
    const b = blow('full', 0, 0, { n: 1, R: r * BH / P.hole.r, D: d * BH / P.hole.d }), W = makeWorld({ kind: K, seed: s, records: [b] }), R = W.records[0].R, st = R / 60, n = 200, h = [], p = [];
    for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const u = (i - n / 2) * st, v = (j - n / 2) * st; h.push(W.at(u, v)); p.push(plain(W, u, v, how === 'same blocks')); }
    for (let j = 40; j < n - 40; j++) for (let i = 40; i < n - 40; i++) {
      const k = j * n + i, u = (i - n / 2) * st, v = (j - n / 2) * st, x = h[k], cut = W.cut(u, v) > 0, e = Math.abs(x.h - p[k]); if (!cut && !(W.rise(u, v).L > 1)) continue; const a = A[cut ? 'in the hole' : 'the raised edge']; a[0].push(e); if (x.piece) A['loose slabs'][0].push(x.piece);
      if (e > LIMIT) { let w = 1e9; for (let q = -38; q <= 38; q++) for (let t = -38; t <= 38; t++) { const m = q * q + t * t; if (m < w && Math.abs(x.h - p[k + q * n + t]) <= LIMIT) w = m; } a[1].push(Math.sqrt(w) * st); } else a[1].push(0);
    }
  }
  for (const w in A) { const [e, x] = A[w].map((a) => a.sort((p, q) => p - q)); if (e.length && (how === 'plain ledges' || w !== 'loose slabs')) rows.push([how, name, w, ...[0.5, 0.9, 1].map((q) => Math.round(pct(e, q))), Math.round(e.filter((y) => y > LIMIT).length / e.length * 100) + '%', ...[0.9, 1].map((q) => (x.length ? (pct(x, q) > 1e4 ? 'none near' : Math.round(pct(x, q))) : '-'))]); }
}
const w = rows[0].map((_, i) => Math.max(...rows.map((r) => String(r[i]).length)) + 2); for (const r of rows) console.log(r.map((x, i) => String(x).padEnd(w[i])).join(''));
