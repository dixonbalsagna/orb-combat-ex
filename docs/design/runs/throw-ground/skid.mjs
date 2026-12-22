// For docs/design/rulings-2026-12-22.md section 8. Run: node docs/design/runs/throw-ground/skid.mjs
// A thrown body's skid over a given height line, by the rules in sim/world/contact.gd (stepContact's leave test, moveAir's drag and gravity, _land's split). Units; 75 a body height. No engine.
const COL = 32, DT = 1 / 60, MU = 1200, KV = 1.2, G = 1000, BH = 75;
function skid(h, v, o = {}) {
  const tv = o.tv ?? 1.42, br = o.br ?? 1.3, drag = o.drag ?? 0.08, depth = o.depth ?? null, hops = []; let x = 0, y = h(0), t = 0, roll = 0, air = null, vy = 0, vx = 0, extra = 0;
  for (; t < 900; t++) {
    if (air) { vy -= 3 * G * DT; vx *= drag ** DT; x += vx * DT; y += vy * DT; air.top = Math.max(air.top, y - h(x)); if (y <= h(x)) { const s = (h(x + COL) - h(x - COL)) / (2 * COL), q2 = 1 + s * s; air.v1 = v = Math.abs(vx / tv + s * vy) / q2; air.len = (x - air.x) / BH; air.ticks = t - air.t; hops.push(air); air = null; y = h(x); } continue; }
    const sl = (h(x + COL) - h(x)) / COL; let a = MU * br + KV * v + G * sl; if (v < 600 || roll) { a *= 0.6; roll++; } if (o.cut) a *= 1 + o.cut(x);
    const v2 = Math.max(0, v - a * DT), xa = x + v2 * tv * DT, yb = y + (sl * v2 - G * DT) * DT;
    if (!o.stay && yb - h(xa) > 1.5) { air = { x, t, v, top: 0, slope: Math.atan(sl) * 57.3 }; vx = v2 * tv; vy = sl * v2; v = v2; continue; }
    x += (v + v2) / 2 * tv * DT; y = h(x); v = v2; if (v <= 60 || roll >= 72) break;
  }
  return { len: x / BH, hops, t };
}
{
  const T = [[1, 2030], [2, 2850], [3, 4000], [4, 5650]], deg = (d) => Math.tan(d / 57.2958), show = (r) => r.len.toFixed(0) + ' bh' + r.hops.slice(0, 3).map((q) => ` [hop ${q.len.toFixed(1)} bh, ${(q.top / BH).toFixed(2)} high, ${q.ticks} ticks, ${q.v.toFixed(0)} to ${q.v1.toFixed(0)}, at ${(q.x / BH).toFixed(0)}]`).join('');
  console.log('straight slopes, no crest at all'); for (const [t, v] of T) for (const d of [10, 5, 0, -2, -3, -4, -5, -8, -10, -20]) { const h = (x) => deg(d) * x, r = skid(h, v); console.log('tier', t, String(d).padStart(4), 'deg', show(r), '| if it never left:', skid(h, v, { stay: 1 }).len.toFixed(0)); }
  console.log('a rounded crest 4 bh along: up a, then down b, turned over w bh');
  for (const [t, v] of T.slice(2)) for (const [a, b, w] of [[0, -3, 4], [3, 0, 4], [5, 0, 4], [5, -5, 4], [10, 0, 4], [10, -10, 6], [15, 0, 4], [20, 0, 4]]) { const A = deg(a), B = deg(b), c = 4 * BH, W = w * BH, h = (x) => { const u = x - c; if (u <= -W / 2) return A * x; const h0 = A * (c - W / 2); if (u < W / 2) { const z = u + W / 2; return h0 + A * z + (B - A) * z * z / (2 * W); } return h0 + (A + B) / 2 * W + B * (u - W / 2); }; const r = skid(h, v); console.log('tier', t, a, 'to', b, 'over', w, show(r), '| never left:', skid(h, v, { stay: 1 }).len.toFixed(0), '| hop with the flight\'s own drag:', skid(h, v, { drag: 0.55 }).len.toFixed(0)); }
}
// 1. World's test on random height lines (waves of 6 to 60 bh, columns 32 units, straight between): does "passes" mean "never leaves"?
let seed = 7; const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const line = (tilt, amp) => { const w = [6, 11, 20, 35, 60].map((l) => [2 * Math.PI / (l * BH), rnd() * 6.283, amp * l * BH * (0.5 + rnd())]); const c = new Map(), at = (i) => { if (!c.has(i)) { const x = i * COL; c.set(i, tilt * x + w.reduce((s, [k, p, a]) => s + a * Math.sin(k * x + p), 0)); } return c.get(i); }; const h = (x) => { const u = x / COL, i = Math.floor(u); return at(i) + (at(i + 1) - at(i)) * (u - i); }; h.at = at; return h; };
const T1 = (h, full) => { for (let i = 0; i * COL <= 45 * BH; i++) { const x = i * COL / BH, a = h.at(i), b = h.at(i + 1); if (x <= full ? a + 2.1 * (b - a) - h.at(i + 3) > 1.8 : a + 1.4 * (b - a) - h.at(i + 2) > 1.8) return false; } return true; };
for (const full of [45, 20]) { let pass = 0, passHop = 0, fail = 0, failHop = 0, worst = 0, up = 0, dn = 0, upP = 0, dnP = 0; for (let k = 0; k < 8000; k++) { const deg = -12 + 24 * rnd(), h = line(Math.tan(deg / 57.3), 0.006 * rnd()), r = skid(h, 4000), hop = r.hops.some((q) => q.v > 1000), ok = T1(h, full); if (deg > 0) { up++; upP += ok; } else { dn++; dnP += ok; } if (ok) { pass++; passHop += hop; for (const q of r.hops) worst = Math.max(worst, q.len); } else { fail++; failHop += hop; } }
  console.log('full-speed test for', full, 'bh: pass', pass, 'of which left the ground', passHop, 'longest hop', worst.toFixed(1), '| fail', fail, 'of which really left', failHop, '| uphill lines passing', (100 * upP / up).toFixed(0) + '%', 'downhill', (100 * dnP / dn).toFixed(0) + '%'); }
// 2. speed along the way at tier 3
for (const d of [10, 15, 20, 25, 30]) { let v = 4000, x = 0; while (x < d * BH) { v -= (1560 + 1.2 * v) / 60; x += v * 1.42 / 60; } console.log('after', d, 'bh', v.toFixed(0)); }
// 3. what cutting a crest costs: braking x (1 + crest / trench depth), a crest 10 bh long shaped like a hump, 4 bh from the touch, tiers 3 and 4
for (const [t, v] of [[1, 2030], [3, 4000], [4, 5650]]) console.log('tier', t, [0, 0.125, 0.25, 0.5, 1].map((c) => c + ' of the depth: ' + skid(() => 0, v, { stay: 1, cut: (x) => { const u = (x / BH - 4) / 10; return u > 0 && u < 1 ? c * 4 * u * (1 - u) : 0; } }).len.toFixed(1)).join(' | '));
// 4. the drag after a touch, for a real ramp (15 up to 15 down, turned over 4 bh): length against never leaving
for (const [a, b] of [[5, 5], [10, 10], [15, 15]]) for (const [t, v] of [[3, 4000], [4, 5650]]) { const A = Math.tan(a / 57.3), B = -Math.tan(b / 57.3), c = 300, W = 300, h = (x) => { const u = x - c; if (u <= -W / 2) return A * x; const h0 = A * (c - W / 2); if (u < W / 2) { const z = u + W / 2; return h0 + A * z + (B - A) * z * z / (2 * W); } return h0 + (A + B) / 2 * W + B * (u - W / 2); }; console.log(a, 'up', b, 'down, tier', t, 'never left', skid(h, v, { stay: 1 }).len.toFixed(0), [0.08, 0.15, 0.2, 0.3, 0.55].map((g) => { const r = skid(h, v, { drag: g }); return g + ': ' + r.len.toFixed(0) + ' (hop ' + r.hops[0].len.toFixed(0) + ', ' + (r.hops[0].top / BH).toFixed(1) + ' high)'; }).join(' | ')); }
