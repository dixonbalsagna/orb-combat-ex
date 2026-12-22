// What it takes to work out broken ground fast enough for a fight. Runs the real rules on a copy of the lab with counters in it, switches the savings on one at a time, and checks each against the full answer.
// node research/planet-ground/budget.mjs [work] [grid] [pieces] [whole] [edge] [match] [shared] [pile] [pic]   (no name: all of them; pic draws img/budget.png)
import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path'; import { fileURLToPath, pathToFileURL } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url)), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'ground-budget-')), lab = path.join(tmp, 'research', 'planet-ground');
process.on('exit', () => fs.rmSync(tmp, { recursive: true, force: true }));
fs.mkdirSync(lab, { recursive: true }); fs.copyFileSync(path.join(here, 'fight.mjs'), path.join(lab, 'fight.mjs'));
for (const d of ['lib', 'kinds', 'rules', 'sites']) fs.cpSync(path.join(here, d), path.join(lab, d), { recursive: true });
fs.cpSync(path.join(here, '..', 'planet-gen', 'lib'), path.join(tmp, 'research', 'planet-gen', 'lib'), { recursive: true }); fs.cpSync(path.join(here, '..', '..', 'sim', 'core'), path.join(tmp, 'sim', 'core'), { recursive: true });
const f = path.join(lab, 'lib', 'world.mjs'); let s = fs.readFileSync(f, 'utf8'); const swap = (a, b) => { if (s.split(a).length !== 2) throw Error('budget.mjs is out of step with world.mjs: ' + a); s = s.replace(a, () => b); };
swap('export const h1 = (s, a) =>', 'export const C = { hash: 0, noise: 0, cell: 0, blow: 0, base: 0, table: false };\nexport const h1 = (s, a) => ++C.hash &&'); swap('export const h2 = (s, a, b) =>', 'export const h2 = (s, a, b) => (C.hash += 2) &&'); swap('export const h3 = (s, a, b, c) =>', 'export const h3 = (s, a, b, c) => (C.hash += 3) &&');
swap('export function inBlow(b, u, v) {', 'export function inBlow(b, u, v) { C.blow++;'); swap('if (!g) return 0;', 'C.base++; if (!g) return 0;');
// Noise from a table: the four corner values of a cell are drawn once and kept, so a read is four looked-up numbers and a blend. The same numbers, to the last digit or two.
swap('export const noise2 = (u, v, scale, s) => vn(u / scale, v / scale, 0.5, s) * 2 - 1;', `const TN = 1 << 15, TK = new Int32Array(TN * 3).fill(-2147483648), TV = new Float64Array(TN * 4), corner = (x, y, s) => { const b = fm((fm((s ^ x) >>> 0) ^ y) >>> 0); return (fm(b) + fm((b ^ 1) >>> 0)) / 4294967296 - 1; };
export const noise2 = (u, v, scale, s) => { C.noise++; const x = u / scale, y = v / scale; if (!C.table) return vn(x, y, 0.5, s) * 2 - 1;
  const i = Math.floor(x), j = Math.floor(y); let p = x - i, q = y - j; p = p * p * (3 - 2 * p); q = q * q * (3 - 2 * q); const k = (Math.imul(i, 73856093) ^ Math.imul(j, 19349663) ^ Math.imul(s, 83492791)) >>> 17, t = k * 3, w = k * 4;
  if (TK[t] !== i || TK[t + 1] !== j || TK[t + 2] !== (s | 0)) { C.cell++; TK[t] = i; TK[t + 1] = j; TK[t + 2] = s; TV[w] = corner(i, j, s); TV[w + 1] = corner(i + 1, j, s); TV[w + 2] = corner(i, j + 1, s); TV[w + 3] = corner(i + 1, j + 1, s); }
  const a = TV[w] + (TV[w + 1] - TV[w]) * p, b = TV[w + 2] + (TV[w + 3] - TV[w + 2]) * p; return a + (b - a) * q; };`);
fs.writeFileSync(f, s);
// Which piece a point stands on (W.tag), for the count of pieces: a block of rock, a plate of road, a paving stone.
const tag = (kind, pairs) => { const g = path.join(lab, 'kinds', kind + '.mjs'); let t = fs.readFileSync(g, 'utf8'); for (const [a, b] of pairs) { if (t.split(a).length !== 2) throw Error('budget.mjs is out of step with ' + kind + ': ' + a); t = t.replace(a, () => b); } fs.writeFileSync(g, t); };
tag('layered', [['        h = Math.min(top, hi + o);\n', '        h = Math.min(top, hi + o); W.tag = c.id;\n'], ['tipped = true;', 'W.tag = c.id; tipped = true;'], ['export function breakAt(W, u, v) {', 'export function breakAt(W, u, v) { W.tag = 0;']]);
tag('column', [[', S1 = flat > 6 ? S / 2 : S, y =', ', S1 = flat > 6 ? S / 2 : S, _ = (W.edge = [x, flat > 6 ? flat : 0, S, S1]), y ='], ['if (x <= 0) continue;', 'if (x <= 0) { W.edge = [x, 0, 1, 1]; continue; }'], ['  if (top.gone) { r = rock', '  W.gone = !!top.gone; if (top.gone) { r = rock'], ['r = rock.breakAt(under(W), u, v);', 'r = rock.breakAt(under(W), u, v); W.tag = under(W).tag;'], ['export function breakAt(W, u, v) {', 'export function breakAt(W, u, v) { W.tag = 0;']]);
tag('city', [['  drop = Math.min(drop, PL.cap); if (hot > T * 0.8) gone = true;', '  drop = Math.min(drop, PL.cap); if (hot > T * 0.8) gone = true; W.tag = gone ? 0 : st ? st.id : plates.length ? plates.reduce((q, p) => q * 31 + p.p.id, 1) : 0;'], ['export function breakAt(W, u, v) {', 'export function breakAt(W, u, v) { W.tag = 0;']]);
const { makeWorld, blow, C, h1, h2, noise2 } = await import(pathToFileURL(f)), K = {}, BH = 75; for (const k of ['layered', 'column', 'city']) K[k] = await import(pathToFileURL(path.join(lab, 'kinds', k + '.mjs')));
const KINDS = [['layered', 'highland', 'Layered rock', 0.2, 0.3], ['column', 'highland', 'Soil over rock', 0.1, 0.2], ['city', 'plain', 'Street', 0.1, 0.4]], site = (n) => JSON.parse(fs.readFileSync(path.join(lab, 'sites', n + '.json'), 'utf8'));
const BLOWS = [['big slam', { type: 'bigslam', R: 480, D: 106 }], ['full hit, tier 4', { type: 'full', R: 14.6 * BH, D: 3.2 * BH }]];
// Each question asked once: the depth, the raised edge and the healthy ground are asked for again and again at the middle of the same block, plate or stone. Remember the answers.
const asked = { all: 0, fresh: 0 };
function remember(W) {
  const N = 1 << 14, wrap = (g) => { const U = new Float64Array(N).fill(NaN), V = new Float64Array(N), A = new Float64Array(N), R = new Array(N); return (u, v, m) => { asked.all++; m = m === undefined ? -1 : typeof m === 'string' ? -2 - m.length : m; const k = (Math.imul((u * 64) | 0, 73856093) ^ Math.imul((v * 64) | 0, 19349663) ^ ((m * 8) | 0)) >>> 18; if (U[k] === u && V[k] === v && A[k] === m) return R[k]; asked.fresh++; U[k] = u; V[k] = v; A[k] = m; return R[k] = g(u, v, m); }; };
  const cut = W.cut, rise = W.rise, near = W.near, inB = W.inBlow; W.raw = wrap(W.raw); const per = W.records.map((b) => wrap((u, v) => inB(b, u, v)));
  W.cut = ((c) => (u, v, only) => (only ? cut(u, v, only) : c(u, v)))(wrap((u, v) => cut(u, v))); W.rise = wrap((u, v, m) => rise(u, v, m === -1 ? 0 : m)); W.near = wrap((u, v) => near(u, v));
  W.H0 = wrap((u, v) => W.raw(u, v) + W.rise(u, v).L); W.inBlow = (b, u, v) => { const i = W.records.indexOf(b); return i < 0 ? inB(b, u, v) : { ...per[i](u, v) }; }; return W;
}
const steps = () => C.hash * 6 + (C.table ? C.noise * 22 + C.cell * 72 : C.noise * 90) + C.blow * 14 + C.base * 60, clear = () => { C.hash = C.noise = C.cell = C.blow = C.base = 0; asked.all = asked.fresh = 0; };
const mk = ([k, st, , cold, wet], b, memo) => { const W = makeWorld({ kind: K[k], site: site(st), seed: 7, climate: { cold, wet }, records: [blow(b.type, 0, 0, { n: 1, R: b.R, D: b.D })] }); return memo ? remember(W) : W; };
const fmt = (n) => (n >= 1e6 ? (n / 1e6).toFixed(n < 1e7 ? 1 : 0) + ' M' : Math.round(n / 1e3) + ' k'), show = (rows) => { const w = rows[0].map((_, i) => Math.max(...rows.map((r) => String(r[i]).length)) + 2); for (const r of rows) console.log(r.map((x, i) => String(x).padEnd(w[i])).join('')); console.log(); };
const REACH = { layered: 2.62, column: 3.05, city: 2.65 };   // how far from its middle a blow changes anything at all, in radii of the hole as that ground takes it
const want = process.argv.slice(2), on = (n) => !want.length || want.includes(n);
// Soil's torn edge as spokes: one every 32 units along the lip, each with its corners put exactly on the lip, the foot of each step and a few places down the fallen soil. For one round blow.
const RUN = [35, 120, 300];
function spokes(W) {
  const b = W.records[0]; let r = b.R * 1.3; const n = Math.round(6.2832 * r / 32), A = [], x = (c, s, r) => { const was = { ...C }; W.edge = [-60, 0, 1, 1]; W.at(b.u + c * r, b.v + s * r); Object.assign(C, was); C.noise += 4; C.blow += 1; return W.edge; };   // finding the lip needs only the outline: four noise reads and a distance, so that is what it is charged
  for (let k = 0; k < n; k++) { const a = k / n * 6.2832, c = Math.cos(a), s = Math.sin(a); let e; for (let i = 0; i < 6; i++) { e = x(c, s, r); if (Math.abs(e[0] - 2) < 1) break; r += (e[0] - 2) * 0.8; } e = x(c, s, r - 8); const [, flat, S, S1] = e, l = 2.75, at = [-46, -1, 0, S1 / l, Math.max(S1 / l + 1, flat), Math.max(S1 / l + 2, flat + (S - S1) / l)]; for (const q of RUN) at.push(at[5] + q); A.push(at.map((d) => { const q = r + 2 - d, o = W.at(b.u + c * q, b.v + s * q); return [q, o.h]; })); }
  return { n, A, at: (u, v) => { const a = ((Math.atan2(v - b.v, u - b.u) / 6.2832) % 1 + 1) % 1 * n, k = Math.floor(a) % n, t = a - Math.floor(a), P = A[k], Q = A[(k + 1) % n], q = Math.hypot(u - b.u, v - b.v), R = (i) => P[i][0] + (Q[i][0] - P[i][0]) * t, Z = (i) => P[i][1] + (Q[i][1] - P[i][1]) * t; if (q > R(0) || q < R(P.length - 1)) return null; for (let i = 1; i < P.length; i++) if (q >= R(i)) return Z(i) + (Z(i - 1) - Z(i)) * (q - R(i)) / (R(i - 1) - R(i) || 1); return null; } };
}
if (on('work')) {
  const rows = [['ground', 'blow', 'way', 'points', 'steps a point', 'steps in all', 'processor time, ms', 'different from the full answer']];
  for (const kd of KINDS) for (const [bn, b] of BLOWS) {
    const half = b.R * 2.5, full = mk(kd, b), reach = REACH[kd[0]] * full.records[0].R; C.table = false;
    for (const [name, g, tab, memo, cull] of [['every point of a square, 4 units apart', 4, 0, 0, 0], ['only as far as the blow reaches', 4, 0, 0, 1], ['points 8 units apart', 8, 0, 0, 1], ['noise from a table', 8, 1, 0, 1], ['each piece asked once', 8, 1, 1, 1]]) {
      let n = 0, S = 0, best = 1e9; for (let rep = 0; rep < (memo || b.R < 600 ? 3 : 1); rep++) {
        C.table = !!tab; const W = mk(kd, b, memo); clear(); n = 0; const t = process.cpuUsage().user;
        for (let u = -half; u < half; u += g) for (let v = -half; v < half; v += g) { if (cull && u * u + v * v > reach * reach) continue; W.at(u, v); n++; }
        best = Math.min(best, (process.cpuUsage().user - t) / 1000); S = steps();
      }
      let bad = 0, m = 0; if (tab) { const W = mk(kd, b, memo); for (let i = 0; i < 20000; i++) { const u = (h2(5, i, 1) - 0.5) * 2 * half, v = (h2(5, i, 2) - 0.5) * 2 * half; C.table = false; const x = full.at(u, v); C.table = true; const y = W.at(u, v); m++; if (Math.abs(x.h - y.h) > 1e-6 || !!x.crack !== !!y.crack) bad++; } }
      rows.push([kd[2], bn, name, fmt(n), Math.round(S / n), fmt(S), Math.round(best), tab ? `${bad} of ${m}` : '-']);
    }
  }
  show(rows);
}
if (on('pieces')) {
  // Every point that stands on a piece, gathered by piece: is the piece one flat plane? And how many pieces are there?
  const rows = [['ground', 'blow', 'share of the broken ground that is pieces', 'pieces', 'off a flat plane: worst tenth, worst hundredth (units)', 'steps to settle one', 'steps in all', 'changed outside the reach']];
  C.table = true; for (const kd of KINDS) for (const [bn, b] of BLOWS) {
    const W = mk(kd, b, 1), R = W.records[0].R, reach = REACH[kd[0]] * R, G = new Map(), g = b.R / 90; let n = 0, on = 0, out = 0;
    for (let u = -reach * 1.25; u < reach * 1.25; u += g) for (let v = -reach * 1.25; v < reach * 1.25; v += g) { const d = u * u + v * v, r = W.at(u, v); if (d > reach * reach) { if (Math.abs(r.h - W.raw(u, v)) > 0.01 || r.crack || r.piece) out++; continue; } if (Math.abs(r.h - W.raw(u, v)) < 1) continue; n++; if (!W.tag) continue; on++; if (r.crack) continue; let q = G.get(W.tag); if (!q) G.set(W.tag, q = []); q.push([u, v, r.h]); }
    const E = []; let many = 0; for (const q of G.values()) { many++; if (q.length < 8) continue; let mu = 0, mv = 0, mh = 0; for (const p of q) { mu += p[0]; mv += p[1]; mh += p[2]; } mu /= q.length; mv /= q.length; mh /= q.length; let a = 0, c = 0, d = 0, e = 0, f = 0; for (const p of q) { const x = p[0] - mu, y = p[1] - mv, z = p[2] - mh; a += x * x; c += x * y; d += y * y; e += x * z; f += y * z; } const D = a * d - c * c || 1, sx = (e * d - f * c) / D, sy = (f * a - e * c) / D; for (const p of q) E.push(Math.abs(p[2] - mh - sx * (p[0] - mu) - sy * (p[1] - mv))); }
    E.sort((x, y) => x - y); clear(); const X = mk(kd, b, 1), T = [...G.values()].map((q) => q[q.length >> 1]); clear(); for (const p of T) X.at(p[0], p[1]); const st = steps(); rows.push([kd[2], bn, Math.round(on / n * 100) + '%', many, E.length ? E[Math.floor(E.length * 0.9)].toFixed(1) + ', ' + E[Math.floor(E.length * 0.99)].toFixed(1) : '-', many ? Math.round(st / many) : '-', fmt(st), out]);
  } show(rows);
}
if (on('whole')) {
  // The whole job the cheap way, in the order it would be done: rings from the middle out, each ring's pieces (one full answer each, and OUT places along its outline at four noise reads and a distance) and its ground corners.
  // Ground corners two ways: the full rule at each, or the smooth bowl the game draws today (nothing to work out) with only the pieces and soil's spokes on top. How far is that smooth bowl from the full answer where no piece stands?
  // NS: billionths of a second a step in GDScript, from the match's read of bedded rock timed in Godot 4.7.2 (middle of 400 runs, on a busy machine; the best runs were a third faster).
  const OUT = 12, NS = [29, 36], cell = 32, rows = [['ground', 'blow', 'pieces', 'one piece, ms', 'pieces, steps', 'edge, steps', 'ground corners', 'corners, steps', 'all with corners, ms', 'all over the smooth bowl, ms', 'smooth bowl off by: middle, worst tenth', 'over a quarter body', 'done by frame 20: pieces inside the hole, soil edge']]; C.table = true;
  for (const kd of KINDS) for (const [bn, b] of BLOWS) {
    const W = mk(kd, b, 1), R = W.records[0].R, reach = REACH[kd[0]] * R, G = new Map(), E = []; let sp = null, e = 0; clear(); if (kd[0] === 'column') { sp = spokes(W); e = steps(); }
    for (let u = -reach; u < reach; u += b.R / 90) for (let v = -reach; v < reach; v += b.R / 90) { const r = W.at(u, v), smooth = W.H0(u, v) - W.cut(u, v); if (W.tag) { if (!r.crack && Math.abs(r.h - W.raw(u, v)) >= 1 && !G.has(W.tag)) G.set(W.tag, [u, v]); continue; } if (r.crack || Math.abs(r.h - W.raw(u, v)) < 1 && Math.abs(smooth - W.raw(u, v)) < 1) continue; if (sp && !W.gone && sp.at(u, v) !== null) continue; E.push(Math.abs(r.h - smooth)); }
    E.sort((x, y) => x - y); let X = mk(kd, b, 1); clear(); for (const p of G.values()) X.at(p[0], p[1]); C.noise += G.size * OUT * 4; C.blow += G.size * OUT; const ps = steps(); X = mk(kd, b, 1); clear(); let c = 0; for (let u = -reach; u < reach; u += cell) for (let v = -reach; v < reach; v += cell) if (u * u + v * v < reach * reach) { X.at(u, v); c++; } const cs = steps(), hole = R * (sp ? 1.3 : 1), D = [...G.values()].map((p) => Math.hypot(p[0], p[1])).sort((x, y) => x - y), inside = D.filter((x) => x <= hole).length, one = ps / G.size, pc = (x) => Math.round(Math.min(1, x) * 100) + '%';
    const far = [...NS].reverse().map((x) => { const n = 20e6 / x, k = n / one; return pc(k / inside) + (sp ? ', ' + pc(Math.max(0, n - ps) / e) : ''); }).join(' to '), ms = (n) => NS.map((x) => (n * x / 1e6).toFixed(0)).join(' to ');
    rows.push([kd[2], bn, G.size, NS.map((x) => (one * x / 1e6).toFixed(2)).join(' to '), fmt(ps), e ? fmt(e) : '-', c, fmt(cs), ms(ps + e + cs), ms(ps + e), E.length ? E[E.length >> 1].toFixed(1) + ', ' + E[Math.floor(E.length * 0.9)].toFixed(1) : '-', (E.filter((x) => x > 19).length / E.length * 100).toFixed(0) + '%', far]);
  } show(rows);
}
if (on('grid')) {
  // The ground drawn as a mesh: heights only at its corners, straight lines between. How much of the broken ground comes out wrong?
  const rows = [['ground', 'cells', 'over 6 units off', 'over a quarter body (19)', 'a cell on the screen, usual size']]; C.table = true;
  for (const kd of KINDS) { const W = mk(kd, BLOWS[0][1], 1), R = W.records[0].R * 1.8, at = new Map(), H = (i, j, c) => { const k = i * 65536 + j; let x = at.get(k); if (x === undefined) at.set(k, x = W.at(i * c, j * c).h); return x; };
    for (const c of [4, 8, 16, 32]) { at.clear(); let n = 0, a = 0, d = 0; for (let k = 0; k < 40000; k++) { const u = (h2(9, k, 1) - 0.5) * 2 * R, v = (h2(9, k, 2) - 0.5) * 2 * R, x = W.at(u, v).h; if (Math.abs(x - W.raw(u, v)) < 1) continue; const i = Math.floor(u / c), j = Math.floor(v / c), p = u / c - i, q = v / c - j, y = (H(i, j, c) * (1 - p) + H(i + 1, j, c) * p) * (1 - q) + (H(i, j + 1, c) * (1 - p) + H(i + 1, j + 1, c) * p) * q, e = Math.abs(x - y); n++; if (e > 6) a++; if (e > 19) d++; }
      rows.push([kd[2], c, Math.round(a / n * 100) + '%', Math.round(d / n * 100) + '%', Math.round(c * 1080 / (12 * BH)) + ' px']); } } show(rows);
}
if (on('edge')) { // what the spokes cost, and how far they are from the full answer along the edge
  const rows = [['soil', 'spokes', 'steps in all', 'middle', 'worst tenth', 'over a quarter body']]; C.table = true; for (const [bn, b] of BLOWS) { const W = mk(KINDS[1], b, 1); clear(); const sp = spokes(W), st = steps(), E = []; for (let k = 0; k < 40000; k++) { const u = (h2(4, k, 1) - 0.5) * 3 * b.R, v = (h2(4, k, 2) - 0.5) * 3 * b.R, h = W.at(u, v).h, g = W.gone, z = g ? null : sp.at(u, v); if (z !== null) E.push(Math.abs(z - h)); } E.sort((x, y) => x - y); rows.push([bn, sp.n, fmt(st), E[E.length >> 1].toFixed(1), E[Math.floor(E.length * 0.9)].toFixed(1), (E.filter((x) => x > 19).length / E.length * 100).toFixed(1) + '%']); } show(rows);
}
if (on('match')) {
  // One read by the match in bedded rock: which block stands here and how high is its top. No cracks, no loose slabs, no tipping.
  const read = K.layered.read, rows = [['blow', 'hash rounds', 'noise reads', 'blow distances', 'steps', 'most']];
  C.table = true; for (const [bn, b] of BLOWS) { const W = mk(KINDS[0], b, 1), R = W.records[0].R * 1.1; let S = 0, M = 0, n = 0; const T = [0, 0, 0]; for (let k = 0; k < 6000; k++) { const u = (h2(3, k, 1) - 0.5) * 2 * R, v = (h2(3, k, 2) - 0.5) * 2 * R; clear(); read(W, u, v); const x = steps(); n++; S += x; M = Math.max(M, x); T[0] += C.hash; T[1] += C.noise; T[2] += C.blow; } rows.push([bn, ...T.map((x) => (x / n).toFixed(1)), Math.round(S / n), M]); }
  show(rows);
}
if (on('pile')) {
  // A Pile-On: up to eight blows on one spot, each at a random place within one radius of the first. What does the NEXT blow cost, the plain way and with old answers kept?
  // Plain: every piece in the new blow's reach is settled again, asking every blow so far how deep it dug there.
  // Kept: the depths are added into one shared grid (32-unit corners, whole sixteenths of a unit, so the sum is the same in any order), the new blow asks only itself, and a piece whose depth did not change keeps its old answer.
  const G = 32, L = K.layered, NS = [29, 36], ms = (n) => NS.map((x) => (n * x / 1e6).toFixed(0)).join(' to '), OUT = 12;
  const full = (r, d) => ({ type: 'full', R: r / 0.9 * BH, D: d / 1.2 * BH }), PILE = [BLOWS[0], ['full hit, tier 1', full(4.8, 1.4)], ['full hit, tier 2', full(6.8, 2)], ['full hit, tier 3', full(9.4, 2.8)], BLOWS[1]];   // Game Design's sizes
  for (const [bn, b] of PILE) {
    const rows = [['Layered rock, ' + bn, 'pieces standing in reach', 'plain: ms', 'depth grid: ms', 'pieces that changed', 'of them inside the hole', 'kept: ms', 'all pieces, whole pile', 'grid against the full sum: places a unit or more apart', 'a bed or more']], sum = new Map(), recs = []; C.table = true; const site0 = site('highland');
    const world = (r) => makeWorld({ kind: L, site: site0, seed: 7, climate: { cold: 0.2, wet: 0.3 }, records: r }); let before = new Map();
    for (let n = 1; n <= 8; n++) {
      const a = h1(17, n) * 6.28, r = n === 1 ? 0 : b.R * Math.sqrt(h1(18, n)); recs.push(blow(b.type, Math.cos(a) * r, Math.sin(a) * r, { n, R: b.R, D: b.D })); const W = world(recs), one = world([recs[n - 1]]), nb = W.records[n - 1], R = nb.R * 1.45;
      clear(); for (let i = Math.floor((nb.u - R) / G); i <= (nb.u + R) / G; i++) for (let j = Math.floor((nb.v - R) / G); j <= (nb.v + R) / G; j++) { const d = Math.round(one.cut(i * G, j * G) * 16); if (d) sum.set(i * 65536 + j, (sum.get(i * 65536 + j) || 0) + d); } const gs = steps();
      const kept = (u, v) => { C.noise++; const i = Math.floor(u / G), j = Math.floor(v / G), x = u / G - i, y = v / G - j, at = (p, q) => (sum.get(p * 65536 + q) || 0) / 16; return (at(i, j) * (1 - x) + at(i + 1, j) * x) * (1 - y) + (at(i, j + 1) * (1 - x) + at(i + 1, j + 1) * x) * y; };
      // the pieces standing now, by name: found by reading the ground, each settled once at its own middle
      const reach = 2.62, g = b.R / 60, now = new Map(), here = []; for (let u = -b.R * 4; u < b.R * 4; u += g) for (let v = -b.R * 4; v < b.R * 4; v += g) { const x = W.at(u, v); if (!W.tag || x.crack || Math.abs(x.h - W.raw(u, v)) < 1 || now.has(W.tag)) continue; now.set(W.tag, [u, v, Math.round(x.h)]); if (Math.hypot(u - nb.u, v - nb.v) < reach * nb.R) here.push(W.tag); }
      clear(); for (const id of here) { const p = now.get(id); W.at(p[0], p[1]); } C.noise += here.length * OUT * 4; C.blow += here.length * OUT; const plain = steps();
      const own = one.cut, changed = here.filter((id) => { const [u, v] = now.get(id); return !before.has(id) || own(u, v) > 0.5 || one.rise(u, v).L > 1; }); one.cut = kept; clear(); for (const id of changed) { const p = now.get(id); one.at(p[0], p[1]); } C.noise += changed.length * OUT * 4; C.blow += changed.length * OUT; const cheap = steps() + gs;
      let off = 0, bed = 0, m = 0; const V = world(recs); V.cut = kept; for (let k = 0; k < 6000; k++) { const u = nb.u + (h2(21, k, 1) - 0.5) * 2 * nb.R, v = nb.v + (h2(21, k, 2) - 0.5) * 2 * nb.R, e = Math.abs(L.read(W, u, v) - L.read(V, u, v)); m++; if (e >= 1) off++; if (e > 30) bed++; }
      rows.push([n, here.length, ms(plain), ms(gs), changed.length, changed.filter((id) => own(now.get(id)[0], now.get(id)[1]) > 0.5).length, ms(cheap), now.size, (off / m * 100).toFixed(1) + '%', (bed / m * 100).toFixed(1) + '%']);
      before = now;
    } show(rows);
  }
}
if (on('shared')) {
  // The one small grid of heights that the match and the picture both read, made once when the blow lands: the block rule at the middle of every cell in the hole, each block asked once.
  const rows = [['bedded rock', 'cells', 'how many', 'steps a cell', 'ms', 'kilobytes', 'over a quarter body off, nearest cell', 'still off after looking one cell round']]; C.table = true;
  for (const [bn, b] of BLOWS) for (const g of [8, 16, 32]) {
    const W = mk(KINDS[0], b, 1), R = W.records[0].R * 1.1, H = new Map(); clear(); let n = 0; for (let i = Math.floor(-R / g); i * g < R; i++) for (let j = Math.floor(-R / g); j * g < R; j++) { const u = (i + 0.5) * g, v = (j + 0.5) * g; if (u * u + v * v > R * R) continue; H.set(i * 65536 + j, K.layered.read(W, u, v)); n++; } const st = steps();
    const X = mk(KINDS[0], b, 1); let off = 0, far = 0, m = 0; for (let k = 0; k < 20000; k++) { const a = h2(31, k, 1) * 6.2832, r = Math.sqrt(h2(31, k, 2)) * R * 0.95, u = Math.cos(a) * r, v = Math.sin(a) * r, h = K.layered.read(X, u, v), i = Math.floor(u / g), j = Math.floor(v / g), e = (p, q) => { const x = H.get((i + p) * 65536 + j + q); return x === undefined ? 1e9 : Math.abs(x - h); }; m++; if (e(0, 0) > 18.75) { off++; let w = 1e9; for (let p = -1; p <= 1; p++) for (let q = -1; q <= 1; q++) w = Math.min(w, e(p, q)); if (w > 18.75) far++; } }
    rows.push([bn, g, n, Math.round(st / n), [29, 36].map((x) => (st * x / 1e6).toFixed(0)).join(' to '), Math.round(n * 4 / 1024), (off / m * 100).toFixed(1) + '%', (far / m * 100).toFixed(1) + '%']);
  } show(rows);
}
if (on('pic')) {
  // Before: the rule at every point. After: each block, plate and stone drawn as one flat piece with its own edges, over the smooth bowl, which takes no working out. Soil's torn edge is a strip of spokes. (Cracks are drawn from the full answer in both.)
  // Part way: the pieces are settled from the middle out, so the ground is seen to break outward; past that front it is still the smooth bowl.
  const { frame } = await import(pathToFileURL(path.join(lab, 'fight.mjs'))), X = await import(pathToFileURL(path.join(lab, 'lib', 'draw.mjs'))), im = new X.Img(1986, 3 * 400, X.BG); let y = 0;
  for (const kd of KINDS) {
    C.table = true; const W = mk(kd, { type: 'full', R: 9.4 / 0.9 * BH, D: 2.8 / 1.2 * BH }, 0), b = W.records[0], reach = REACH[kd[0]] * b.R, G = new Map(), planes = new Map();
    for (let u = -reach; u < reach; u += 10) for (let v = -reach; v < reach; v += 10) { const r = W.at(u, v); if (!W.tag || r.crack) continue; let q = G.get(W.tag); if (!q) G.set(W.tag, q = [0, 0, 0, 0, 0, 0, 0, 0, 0]); q[0]++; q[1] += u; q[2] += v; q[3] += r.h; q[4] += u * u; q[5] += u * v; q[6] += v * v; q[7] += u * r.h; q[8] += v * r.h; }
    for (const [id, q] of G) { if (q[0] < 6) continue; const n = q[0], mu = q[1] / n, mv = q[2] / n, mh = q[3] / n, a = q[4] - n * mu * mu, c = q[5] - n * mu * mv, d = q[6] - n * mv * mv, e = q[7] - n * mu * mh, f = q[8] - n * mv * mh, D = a * d - c * c; if (D > 1) planes.set(id, [mu, mv, mh, (e * d - f * c) / D, (f * a - e * c) / D]); }
    const After = Object.create(W), Part = Object.create(W);
    const sp = kd[0] === 'column' ? spokes(W) : null; After.at = (u, v) => { const o = W.at(u, v), t = W.tag, p = t && planes.get(t), edgeZ = sp && !W.gone ? sp.at(u, v) : null; if (edgeZ !== null) return { ...o, h: edgeZ }; if (o.crack || (t && !p)) return o; if (p) return { ...o, h: p[2] + p[3] * (u - p[0]) + p[4] * (v - p[1]) }; return { ...o, h: W.H0(u, v) - W.cut(u, v) }; };
    Part.at = (u, v) => (Math.hypot(u, v) < b.R * 0.62 ? After.at(u, v) : { ...W.at(u, v), h: W.H0(u, v) - W.cut(u, v), crack: 0, piece: 0, mat: W.cut(u, v) > 2 ? W.mat(u, v, W.H0(u, v) - W.cut(u, v) - 1) : W.at(u, v).mat });
    for (const [i, V, t] of [[0, W, 'BEFORE: EVERY POINT WORKED OUT'], [1, Part, 'PART WAY: BREAKING OUT FROM THE MIDDLE'], [2, After, `AFTER: FLAT PIECES${sp ? ' AND TORN EDGE' : ''} ON THE BOWL`]]) { im.text(i * 663 + 6, y + 8, i ? t : kd[2].toUpperCase() + '. ' + t, 2, [225, 225, 225]); im.blit(frame(V, { u0: 0, v0: 0, a: 0.25 }), i * 663, y + 27); }
    y += 400;
  }
  im.save(path.join(here, 'img', 'budget.png')); console.log('budget drawn');
}
