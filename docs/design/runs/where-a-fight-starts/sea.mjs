// For docs/design/where-a-fight-starts.md: three ways to hold the sea down at a start, and what each leaves. Research's plates prototype, 12 planets, 400 random dry spots each. No engine.
// Run: node docs/design/runs/where-a-fight-starts/sea.mjs
import { randUnit } from '../../../../research/planet-gen/lib/det.mjs';
import { makePlates, plateGround } from '../../../../research/planet-gen/gen/plates.mjs';
import { withPoles } from '../../../../research/planet-gen/gen/poles.mjs';
const LAP = 2048, N = 400, SEEDS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], R = 150;   // bh
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], nrm = (a) => { const l = Math.hypot(...a); return a.map((v) => v / l); }, dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const rows = [];
for (const seed of SEEDS) {
  const S = makePlates(seed), g = withPoles((s, x, y, z) => plateGround(S, x, y, z)), wet = (P) => g(seed, ...P) <= 0;
  const globe = Array.from({ length: 1500 }, (_, i) => randUnit(seed, 900, i)).map((P) => [P, wet(P)]);
  for (let k = 0, n = 0; n < N; k++) {
    const p = randUnit(seed, 777, k); if (g(seed, ...p) < 70) continue; n++;
    const t = nrm(cross(p, randUnit(seed, 778, k))), u = cross(p, t), at = (d, a) => { const w = 2 * Math.PI * d / LAP; return p.map((v, i) => v * Math.cos(w) + (t[i] * Math.cos(a) + u[i] * Math.sin(a)) * Math.sin(w)); };
    let l = 0, ln = 0; for (let d = -R; d <= R; d += 10) { ln++; l += wet(at(d, 0)); }
    let c = 0, cn = 0; for (const f of [0.1, 0.3, 0.5, 0.7, 0.9]) for (let a = 0; a < 12; a++) { cn++; c += wet(at(R * Math.sqrt(f), a * Math.PI / 6 + f)); }   // rings of equal area
    const side = globe.filter(([P]) => dot(P, p) > 0);
    rows.push({ seed, line: l / ln, ring: c / cn, side: side.filter(([, w]) => w).length / side.length }); } }
const m = (a, f) => (100 * a.reduce((s, r) => s + f(r), 0) / a.length).toFixed(0) + '%';
const T = 1 / 3, rules = { 'any dry spot': () => true, 'the line': (r) => r.line <= T, 'all round, 150 bh': (r) => r.ring <= T, 'the whole side': (r) => r.side <= T, 'line and all round': (r) => r.line <= T && r.ring <= T };
for (const [n, f] of Object.entries(rules)) { const a = rows.filter(f); console.log(n.padEnd(20), 'spots left', m(rows, (r) => +f(r)), ' planets with one', new Set(a.map((r) => r.seed)).size + ' of 12', ' fewest on a planet', Math.min(...SEEDS.map((s) => a.filter((r) => r.seed === s).length)), ' mean sea: line', m(a, (r) => r.line), 'all round', m(a, (r) => r.ring), 'side', m(a, (r) => r.side), ' all round over a third', m(a, (r) => +(r.ring > T))); }
// Of k spots that pass the line and all round, take the one with the least sea on its side.
for (const k of [1, 2, 3, 5]) { const got = []; for (const seed of SEEDS) { const ok = rows.filter((r) => r.seed === seed && r.line <= T && r.ring <= T); for (let i = 0; i + k <= ok.length; i += k) got.push(ok.slice(i, i + k).reduce((b, r) => (r.side < b.side ? r : b))); } console.log('driest side of', k, ' mean sea on the side', m(got, (r) => r.side)); }
