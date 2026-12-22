// For docs/design/rulings-2026-12-22.md section 11. Run: node docs/design/runs/house-on-a-hole/floor.mjs
// The share of a building's floor that one full-power hole takes. Body heights. Floor = w along the street x d deep; the hole's middle is `gap` off the wall.
// A spot is lost where the hole is deeper than the footing (half a body height x the root of the strength). The hole: a flat middle (0.37 of its radius), then a straight slope. Paper only.
const lost = (w, d, R, D, gap, foot) => { let n = 0, k = 0; for (let x = 0.05; x < w; x += 0.1) for (let z = -d / 2 + 0.05; z < d / 2; z += 0.1) { n++; const r = Math.hypot(x + gap, z), q = r < 0.37 * R ? D : r < R ? D * (R - r) / (0.63 * R) : 0; if (q > foot) k++; } return k / n; };
const ground = { soil: [[3.5, 1.2], [4.9, 1.7], [6.8, 2.3], [9.5, 3.2]], street: [[4.6, 1.6], [6.4, 2.2], [8.9, 3.1], [12.4, 4.4]] };
const kinds = [['house', 4, 3.6, 1], ['big house', 8, 7, 1], ['low tower', 6.5, 5.2, 5], ['tall tower', 7.5, 6, 15]];
for (const [g, H] of Object.entries(ground)) for (const [name, w, d, s] of kinds) { const foot = 0.5 * Math.sqrt(s); for (const gap of [0, 2, 4]) console.log(g.padEnd(7), name.padEnd(11), `${w} x ${d}, footing ${foot.toFixed(1)}, hit ${gap} off the wall:`, H.map(([R, D], i) => `T${i + 1} ${(100 * lost(w, d, R, D, gap, foot)).toFixed(0)}%`).join('  ')); }
