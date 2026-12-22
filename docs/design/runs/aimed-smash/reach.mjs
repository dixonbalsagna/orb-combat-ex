// How deep behind the fight an aimed blow can send a body, on paper. node docs/design/runs/aimed-smash/reach.mjs [travel factor]
// The game's flight (sim/world/slide.gd, launch.gd): gravity 1000, sideways speed kept at 0.55 a second, 60 ticks a second.
// Send speed: 900 x sqrt(energy x 0.5) x the level's share (data/fight/power.json koFallback; horde.gd plannerShare).
// With travel 1.5 it lands on QA's logged arcs (docs/qa/runs/03c08c13e/aimed-smash/count.txt): add 'check' after the factor. Level ground; no wall, water or hill on the way.
const BH = 75, G = 1000, KEEP = 0.55, DT = 1 / 60, TRAV = Number(process.argv[2] || 1.5);
const speed = (e, share) => 900 * Math.sqrt(e * 0.5) * share;
// the ground covered (bh) when the body has come down `drop` bh (negative: up to that height, falling), at the best angle between lo and hi degrees
function reach(v, drop, lo = -70, hi = 30) {
  let best = 0;
  for (let d = lo; d <= hi; d++) {
    const uy = Math.tan(d * Math.PI / 180), n = Math.max(1, Math.hypot(1, uy)), s = 1 / (1 + Math.abs(uy));
    let vx = v / n * (1 + (TRAV - 1) * s), vy = uy * v / n, x = 0, y = 0;
    for (let i = 0; i < 1200; i++) { vy -= G * DT; vx *= KEEP ** DT; x += vx * DT; y += vy * DT; if (vy < 0 && y <= -drop * BH) break; }
    if (y <= -drop * BH + 60) best = Math.max(best, x / BH);
  }
  return best;
}
const F = { 'tier 1, level 2': speed(4.94, 0.75), 'tier 1, level 3': speed(4.94, 1), 'top, level 2': speed(4.94 * 12.25, 0.75), 'top, level 3': speed(4.94 * 12.25, 1) };
if (process.argv[3] === 'check') {
  // QA: tick 3562, uy 0.58, house foot 7.3 bh above the body, 9.3 bh from the player and 8.4 from the body, 0.7 short; and 12.2 (11.3), 3.6 short.
  console.log('check: up to 7.3 bh, 30 degrees:', reach(1078.6, -7.3, 30, 30).toFixed(1), 'bh; QA has', (8.4 - 0.7).toFixed(1), 'and', (11.3 - 3.6).toFixed(1));
} else {
  // Depth of a wall z bh behind the fight, bend b: the way is z / sin b and it is z / tan b ahead.
  console.log('ground covered (bh), body at 1, 3, 6, 10 bh over where it lands');
  for (const [k, v] of Object.entries(F)) console.log(k.padEnd(16), Math.round(v), [1, 3, 6, 10].map((h) => reach(v, h).toFixed(1)).join('  '));
  console.log('picture: size at depth z, the camera 22.8 bh away (21.7 bh wide, 30-degree lens): ' + [6, 11, 16, 20, 24.5, 29.5, 40].map((z) => `${z}:${Math.round(100 * 22.8 / (22.8 + z))}%`).join(' '));
  console.log('half the picture’s width at that depth (bh): ' + [-10, 0, 6, 16, 24.5].map((z) => `${z}:${(10.85 * (22.8 + z) / 22.8).toFixed(1)}`).join(' '));
  for (const b of [45, 55, 60]) console.log(`bend ${b}: a wall 16 bh deep is ${(16 / Math.tan(b * Math.PI / 180)).toFixed(1)} bh ahead, ${(16 / Math.sin(b * Math.PI / 180)).toFixed(1)} bh of flight; one 3 bh deep is ${(3 / Math.tan(b * Math.PI / 180)).toFixed(1)} ahead`);
}
