// Massive bare rock (granite-like). There are no beds and hardly a joint to break along, so the blow makes its own cracks, and those cracks belong to the blow, not to the place.
// The rule: a blow throws out a star of a few cracks. Between two cracks the rock breaks off in one straight edge. Out to that edge whole sheets peel off (the rock's old surface-following cracks), and only the small middle is crushed deep.
// A fresh hole's edge is raised: the plates between the cracks tip up on their outer hinge. Only ground nobody has dug may rise.
// Everything is a sum over the blows (sheets, pit) or the most any blow asks for (cracks, flakes), so the order never matters and nothing is ever lifted.
import fs from 'node:fs';
import { h1, h2, h3, clamp, smooth, cell1, noise2, inBlow, looseOf, scrapeOf, RIM } from '../lib/world.mjs';
import { MAT } from '../lib/names.mjs';
export const P = JSON.parse(fs.readFileSync(new URL('../rules/rock.json', import.meta.url), 'utf8'));
export const steep = P.steep, rim = P.rim;
const SKIN = [120, 121, 118], LICHEN = [130, 132, 118], OLD = [138, 134, 128], STAIN = [160, 140, 121], STAIN2 = [156, 147, 138], FRESH = [176, 174, 174], DEEP = [146, 147, 154], CRUSH = [216, 213, 208], LINE = [104, 97, 94], GLASS = MAT.glass, SHINE = [96, 82, 98], BAKED = [176, 126, 114];
const lerp = (a, b, t) => a + (b - a) * t;

// ---- healthy ground: a broad dome, and patches where the first sheet is already gone
const GROW = Array.from({ length: P.sheets + 1 }, (_, k) => Math.pow(P.grow, k));
const thick = (W, k) => Math.min(P.Tmax, P.T0 * GROW[k]) * (1 + P.sheetJitter * (h1(W.seed + 17, k) - 0.5));
const swell = (W, u, v) => P.swell * noise2(u, v, P.swellScale, W.seed + 11);
const lens = (W, u, v) => 1 + P.lens * noise2(u, v, P.lensScale, W.seed + 13);                       // sheets swell and pinch
const patch = (W, u, v) => noise2(u, v, 170, W.seed + 23), peeled = (W, u, v) => noise2(u, v, P.peelScale, W.seed + 19) + 0.3 * patch(W, u, v) > P.peelFrom;
export const relief = (W, u, v) => swell(W, u, v) - (peeled(W, u, v) ? thick(W, 0) * lens(W, u, v) : 0);
export function matAt(W, u, v, z) {
  const L = lens(W, u, v), d = (W.base(u, v) + swell(W, u, v) - z) / L, up = lift(W, u, v); let top = 0;
  if (up.up > 1) {   // a plate that stands up: the top sheet itself, with crushed rock wedged in under it. The rock below has not moved
    const k = peeled(W, u, v) ? 1 : 0, t = thick(W, k), s = k ? thick(W, 0) : 0, p = d + up.up / L; if (up.mat && p < s + up.up / L) return p < s + 4 ? up.mat : up.mat === SKIN ? FRESH : up.mat;
    if (p < s + 3) return SKIN; if (p < s + t) return FRESH; if (d < s + t) return noise2(u, z, 9, W.seed + 29) > 0 ? DEEP : LINE;
  }
  for (const b of W.records) if (b.type === 'beam') { const s = slot(b, u - b.u, v - b.v), m = s.m + 5 * Math.max(0, d / b.D - 0.92); if (d > 2 && m < P.halo) return m < P.skin ? GLASS : BAKED; }   // the walls of a beam's slot: a glass skin, then rock baked red
  if (d < 3) return SKIN;
  for (let k = 0; k < P.sheets; k++) { const t = thick(W, k); if (d < top + t) return d < top + P.jointLine * t && k ? LINE : d > 150 ? DEEP : FRESH; top += t; }
  return DEEP;
}

// ---- a direction as a number from 0 to 4 without any trigonometry, and back
const turn = (x, y) => { const s = Math.abs(x) + Math.abs(y) || 1; return y >= 0 ? (x >= 0 ? y / s : 1 - x / s) : (x < 0 ? 2 - y / s : 3 + x / s); };
const unturn = (a) => { a -= 4 * Math.floor(a / 4); const x = a < 2 ? 1 - a : a - 3, y = a < 1 ? a : a < 3 ? 2 - a : a - 4, l = Math.sqrt(x * x + y * y); return [x / l, y / l]; };

// ---- the star of a round blow: which two cracks we stand between, and the place written as (al, be) along those two. A straight edge from r0 on one crack to r1 on the next is al / r0 + be / r1 = 1.
function star(W, b, x, y) {
  const N = Math.max(5, Math.floor(P.sides * Math.pow(b.R / P.sidesR, P.sidesPow) + 0.5)), s = W.seed + 101 + b.n * 71, a = turn(x, y) / 4 * N, at = (i) => i + P.starJitter * (h1(s, ((i % N) + N) % N) - 0.5);   // N is worked out once, when the blow lands
  let i = Math.floor(a); if (a < at(i)) i--; else if (a >= at(i + 1)) i++;
  const e0 = unturn(at(i) * 4 / N), e1 = unturn(at(i + 1) * 4 / N), det = e0[0] * e1[1] - e0[1] * e1[0];
  return { N, s, calm: Math.min(1, Math.sqrt(P.sides / N)), i: ((i % N) + N) % N, j: (((i + 1) % N) + N) % N, e0, e1, al: (x * e1[1] - y * e1[0]) / det, be: (e0[0] * y - e0[1] * x) / det };
}
const edge = (S, key, r, uneven) => { const un = uneven * S.calm; return S.al / (r * (1 + un * (h2(S.s + 7, S.i, key) * 2 - 1))) + S.be / (r * (1 + un * (h2(S.s + 7, S.j, key) * 2 - 1))); };   // below 1 inside
// How deep crack k of the star is at (x, y): widest at the pit, gone at its end, and it may fork once
function ray(S, k, e, x, y, R, reach) {
  if (h2(S.s, k, 21) * S.N > P.long) return 0;
  const len = R * lerp(P.reach[0], P.reach[1], h2(S.s, k, 22)) * reach, al = x * e[0] + y * e[1], c = x * e[1] - y * e[0]; if (al < 0 || al > len) return 0;
  const g = 1 - al / len, w = Math.max(2.2, P.crackWidth * R * g), D = clamp(P.crackDeep * R * g, P.crackMin, P.crackMax), d = Math.abs(c); if (d < w) return D * (1 - 0.6 * d / w);
  const f = len * lerp(0.35, 0.6, h2(S.s, k, 23)); if (al < f || h2(S.s, k, 24) > P.fork) return 0;
  const d2 = Math.abs(c - (al - f) * (h2(S.s, k, 25) < 0.5 ? -0.42 : 0.42)); return d2 < w * 0.7 ? D * 0.7 : 0;
}

// The edges wander a little: the place, bent, in the blow's own frame.
// Each blow's outline is asked for several times at one place (cut, nearest, raised edge). ASKED keeps the last answer for each blow, so it is worked out once.
const ASKED = new WeakMap();
function asked(W, b, u, v) { let m = ASKED.get(b); if (!m) ASKED.set(b, m = { s: NaN }); if (m.s !== W.seed || m.u !== u || m.v !== v) { m.s = W.seed; m.u = u; m.v = v; m.at = null; m.lobe = null; } return m; }
function bent(W, b, u, v) { const m = asked(W, b, u, v); return m.at || (m.at = bend(W, b, u, v)); }
function bend(W, b, u, v) { const x = u - b.u, y = v - b.v, q = b.R * P.bendScale, s = W.seed + 211 + b.n * 37; return [x + P.bend * b.R * noise2(x, y, q, s), y + P.bend * b.R * noise2(x, y, q, s + 1)]; }
// A straight-edged side for the long blows: how wide sheet `key` breaks at a units along, on side s. Corners every F times R.
function chord(sb, s, a, R, key, un, F = P.flake) { const [i, lo, hi] = cell1(a, F * R, 0.8, sb + s), f = (a - lo) / (hi - lo); return lerp(1 + un * (h3(sb, i, s, key) * 2 - 1), 1 + un * (h3(sb, i + 1, s, key) * 2 - 1), f); }
// The body's shell-shaped flake: below 1 inside it
function shell(W, b, x, y, a, c) { const R = b.R, sb = W.seed + 211 + b.n * 37, ao = a + 0.5 * R, co = c - R * P.skew * (h2(sb, 1, 1) - 0.5), r = Math.sqrt(ao * ao + co * co), p1 = r / (P.shell * R), p2 = Math.abs(c) / (0.42 * R + 0.55 * Math.max(0, ao)); return { ao, r, qs: ao > 0 ? Math.sqrt(p1 * p1 * p1 * p1 + p2 * p2 * p2 * p2) * (1 + 0.3 * noise2(x, y, 0.55 * R, sb + 4)) : 9 }; }
// The outline every other rule reads (W.cut, W.near, W.rise): a factor on the distance that puts q = 1 exactly where our first sheet breaks.
export function lobe(W, b, u, v) { if (b.hot) return 1; const m = asked(W, b, u, v); return m.lobe === null ? (m.lobe = outline(W, b, u, v)) : m.lobe; }
function outline(W, b, u, v) {
  const R = b.R, sb = W.seed + 211 + b.n * 37, f = inBlow(b, u, v);
  if (b.shape === 'skid') {   // the scoop runs into the trench as a funnel, so even its outline points the way the body went
    const s = f.across < 0 ? 1 : 2, fun = f.a > 0 && f.a < P.funnel * R ? Math.min(1, Math.abs(f.across) / (1.9 - (0.9 + f.along / 3) * smooth(f.a / (P.funnel * R))) / f.q) : 1; return fun * (1 + 0.07 * noise2(u, v, 0.8 * R, sb + 3)) / lerp(1, chord(sb, s, f.a, R, 0, P.skidUneven, P.skidFlake), smooth(Math.abs(f.across) / 0.7));
  }
  const [x, y] = bent(W, b, u, v); if (b.shape === 'round') return edge(star(W, b, x, y), 0, P.ringAt * R, P.ringUneven) / f.q;
  const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, e = a - clamp(a / b.len, 0, 1) * b.len;
  if (b.type === 'trench') return (Math.abs(c) + 0.7 * Math.abs(e)) / (R * chord(sb, c < 0 ? 1 : 0, a, R, 0, P.flakeUneven)) / f.q;
  return Math.min(f.q, edge(star(W, b, x - 0.35 * R * b.cx, y - 0.35 * R * b.sy), 0, R * 1.25, P.ringUneven), shell(W, b, x, y, a, c).qs) / f.q;
}

// ---- what one blow asks of a place. ring and m(k): how deep its shallow ring goes and where sheet k's own edge runs; pit; crack and flake: depths below the healthy ground; tip: how far a plate or a heaped block stands up, used only on ground nobody has dug
function slot(b, x, y) { const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, t = clamp(a / b.len, 0, 1), e = a - t * b.len; return { a, c, t, m: Math.sqrt(e * e + c * c) / (P.slot * b.R) }; }
function ask(W, b, u, v) {
  let x = u - b.u, y = v - b.v; const far = b.len + b.R * ((b.shape === 'skid' ? P.ahead[1] : P.reach[1]) + 1); if (x * x + y * y > far * far) return null;
  const R = b.R, sb = W.seed + 211 + b.n * 37, o = { b, ring: 0, m: null, pit: 0, crack: 0, flake: 0, tip: 0, tmat: null, seam: 0, split: 0, scrape: 0, core: 9, hot: 0, baked: 0 };
  if (b.shape === 'skid') return skid(W, b, u, v, o);
  if (b.type !== 'beam') [x, y] = bent(W, b, u, v);
  if (b.shape === 'round') {
    const S = star(W, b, x, y), soft = b.type === 'stomp', mp = edge(S, 50, P.pit * R, P.pitUneven), m0 = edge(S, 0, P.ringAt * R, P.ringUneven);
    o.ring = P.ringDepth * b.D; o.m = soft && h2(S.s, S.i, 33) > P.stompFlake ? () => 9 : (k) => (k ? Math.max(m0, edge(S, k, P.ringAt * R, P.ringUneven)) : m0); o.core = mp;
    if (mp < 1) o.pit = (soft ? 0.7 : P.pitDepth) * b.D * (P.bench * clamp((1 - mp) / 0.22, 0, 1) + (1 - P.bench) * clamp((1 - edge(S, 51, P.pit * R * 0.72, P.pitUneven)) / 0.8, 0, 1));   // the wall in two flights with a bench between, each with its own edges
    if (mp > 0.8) o.crack = Math.max(ray(S, S.i, S.e0, x, y, R, soft ? P.stompReach : 1), ray(S, S.j, S.e1, x, y, R, soft ? P.stompReach : 1));
    if (!soft && m0 >= 1) {   // two rows of plates outside the break, each on its own hinge, its side toward the hole up. A few stand far up
      const mA = edge(S, 60, P.ringAt * R * P.rowA, 0.12), mB = edge(S, 61, P.ringAt * R * P.rowB, 0.16), row = mA < 1 ? 0 : mB < 1 ? 1 : 2;
      if (row < 2) { const t = row ? (1 - mB) / (mA - mB) : (1 - mA) / (m0 - mA), w = S.be / (S.al + S.be + 1e-9), hi = h3(S.s, S.i, row, 31), low = b.D * RIM.share * P.rim * (row ? 0.5 : 1), stand = h3(S.s, S.i, row, 32) < P.stuck ? Math.min(low * (P.stand - 1), P.standMax) : 0; o.tip = (low + stand) * (0.45 + 0.75 * hi) * t * (0.75 + 0.5 * (hi < 0.5 ? w : 1 - w)); }
    }
    return o;
  }
  const a = x * b.cx + y * b.sy, c = -x * b.sy + y * b.cx, t = clamp(a / b.len, 0, 1), e = a - t * b.len, ac = Math.abs(c), side = c < 0 ? 1 : 0;
  if (b.type === 'beam') {
    const m = slot(b, x, y).m; o.core = m; o.hot = 1;
    if (m < 1) { const m2 = m * m, m4 = m2 * m2; o.pit = b.D * (0.8 + 0.8 * t * (1 - t)) * (1 - m4 * m4); }
    else if (m * P.slot < P.craze) { const z = craze(W, b, a, c), f = 1 - (m - 1) * P.slot / (P.craze - P.slot); if (z.e < P.crazeWidth * R * (0.4 + f) && z.g < f * 1.25) o.crack = P.crazeDepth; else if (z.h < P.pop * f * f * 1.5) o.flake = P.popDepth * (0.5 + z.h * 1.5); o.baked = f + 0.5 * (z.g - 0.5); }
    return o;
  }
  if (b.type === 'trench') {
    const F = P.flake * R, [i] = cell1(a, F, 0.8, sb + side), d = ac + 0.7 * Math.abs(e), m0 = d / (R * chord(sb, side, a, R, 0, P.flakeUneven));
    o.ring = P.ringDepth * b.D; o.m = (k) => (k ? Math.max(m0, d / (R * chord(sb, side, a, R, k, P.flakeUneven))) : m0); const mp = d / (P.trenchFloor * R * chord(sb, side, a, R, 50, P.floorUneven)); o.core = mp < 1 ? 0.8 : mp;
    if (mp < 1) { const s = a + P.pluckBow * ac, [p, p0, p1] = cell1(s, P.pluck * R, 0.8, sb + 5 + 2 * side), g = (s - p0) / (p1 - p0), hp = h2(sb + 6 + 2 * side, p, 1); o.pit = b.D * clamp((1 - mp) / 0.3, 0, 1) * (0.28 + 0.24 * g + 0.32 * hp); if (g > 0.72 && mp < 0.7) o.core = 0.3; }   // plucked: blocks pulled out of the floor, each side on its own; each slopes down forward and ends in a wall
    for (let j = i - 1; j <= i + 1; j++) {
      const a0 = F * (j + 0.8 * (h1(sb + side, j) - 0.5)), len = R * lerp(P.slantReach[0], P.slantReach[1], h3(sb, j, side, 71)), cc = ac - 0.3 * R; if (h3(sb, j, side, 72) > P.slantShare || a0 < 0 || a0 > b.len || cc < 0 || cc > len) continue;
      const g = 1 - cc / len; if (Math.abs(a - a0 - cc * P.slant) < Math.max(3, 0.06 * R * g)) o.crack = Math.max(o.crack, clamp(0.3 * R * g, P.crackMin, 40));
    }
    return o;
  }
  // body: one shell-shaped flake that opens forward from where the body struck, its ribs spreading from that point, then the scar
  const S = star(W, b, x - 0.35 * R * b.cx, y - 0.35 * R * b.sy), { ao, r, qs } = shell(W, b, x, y, a, c), inside = qs < 1, m0 = edge(S, 0, R * 1.25, P.ringUneven);
  o.ring = 0.3 * b.D; o.m = (k) => (inside ? 0 : k ? Math.max(m0, edge(S, k, R * 1.25, P.ringUneven)) : m0);
  if (inside) { const [, r0, r1] = cell1(r, P.rib * R, 0.9, sb + 7), g = 1 - qs; o.pit = P.shellDepth * b.D * clamp(ao / (0.35 * R), 0, 1) * g * (1.9 - 0.9 * g) * (1 - P.ribDepth * (r - r0) / (r1 - r0)); o.core = 0.95; }
  if (a > 0.6 * R && a < b.len * 1.06) {
    const w0 = P.scar * R * (1 - 0.6 * t), bow = a + P.chatterBow * c * c / w0, [n, n0, n1] = cell1(bow, P.chatter * R, 0.8, sb + 8), g = (bow - n0) / (n1 - n0), w = w0 * (0.6 + 0.8 * h2(sb + 9, n, 1)) * (0.55 + 0.45 * g), cs = c - w0 * 0.7 * (h2(sb + 9, n, 3) - 0.5), hit = h2(sb + 9, n, 2) > P.chatterSkip * t;
    const mark = hit && Math.abs(cs) < w ? P.scarDepth * b.D * (1 - 0.6 * t) * (0.25 + 0.75 * g) * (1 - cs * cs / (w * w)) : 0, rub = ac < w0 * 0.45 * (1 + 0.6 * noise2(x, y, 0.3 * R, sb + 4)) ? 0.07 * b.D * (1 - t) : 0, p = Math.max(mark, rub);   // each mark is a chip that deepens forward and ends in a bowed wall; between marks the rock is only rubbed white
    if (p > o.pit) { o.pit = p; o.core = mark > rub ? 0.95 : 0.3; }
  }
  return o;
}
// ---- the trench a skidding body leaves: a clean scoop, a split groove whose blocks are pulled out of the floor, slabs tipped outward and forward along both sides, a heap of blocks at the blunt end, and long cracks ahead of the stop
function skid(W, b, u, v, o) {
  const f = W.inBlow(b, u, v), R = b.R, sb = W.seed + 211 + b.n * 37, s = f.across < 0 ? 1 : 2, ac = Math.abs(f.across), q = f.q, on = smooth((f.along - 0.05) / 0.14); let e2 = f.a - b.len;
  if (q < 1) {
    o.ring = P.ringDepth * b.D * f.k; o.m = (k) => (k ? q * (1 + P.skidStep * h3(sb, Math.floor(f.a / (P.flake * R)), s, k)) : q);
    const mp = q / (P.skidFloor * chord(sb, s, f.a, R, 50, 0.2)); o.core = mp < 1 ? 0.95 : 2;
    if (mp < 1) {   // the floor: blocks pulled out on each side of a long split. Each step runs down forward and ends in a wall; seen from above they are arrowheads pointing the way it went
      const x = f.a + P.pluckBow * ac * R, [p, p0, p1] = cell1(x, P.pluck * R, 0.8, sb + 5 + 2 * s), g = (x - p0) / (p1 - p0), hp = h2(sb + 6 + 2 * s, p, 1), step = 0.62 + 0.2 * g + 0.18 * hp;
      o.pit = P.skidDepth * b.D * f.k * clamp((1 - mp) / 0.3, 0, 1) * lerp(1 - 0.35 * mp * mp, step, on);
      if (on > 0.5 && Math.abs(f.across - 0.16 * noise2(f.a, 7.7, R, sb + 12)) < P.splitWidth * (1 - 0.6 * f.along)) o.split = P.splitDepth * b.D * f.k;
      o.scrape = scrapeOf(b, f, W.seed); if (g > 0.8 && on > 0.5) o.core = 0.3;
    }
    return o;
  }
  if (f.past > 0.25 && f.past < 2.5 && ac < 1.8) {   // the heap: big blocks shoved together, each as high as the heap at its own middle, each tilted its own way
    const z = jumble(sb + 40, f.a, f.across * R, P.heapBlock * R), p = ((z.x - b.len) / R - 1.05) / 0.95, m = z.y / R / 1.35, env = Math.max(0, 1 - p * p) * Math.max(0, 1 - m * m);
    if (env > 0.1) { o.tip = b.D * P.heapUp * Math.sqrt(env) * (0.6 + 0.55 * z.h) + (z.dx * (z.g - 0.35) + z.dy * (z.h - 0.5)) * 0.7; o.tmat = z.g < 0.45 ? FRESH : z.g < 0.7 ? DEEP : z.g < 0.85 ? STAIN : SKIN; if (z.e < 0.022 * R) { o.tip *= 0.45; o.seam = 1; } if (o.tip < 3) o.tip = 3; return o; }
  }
  if (f.past < 0.45 && q < 2.4 && f.along > 0.04) {   // slabs along both sides: each hinged at its outer edge, its trench side up, its front end highest. More and bigger toward the end
    const x = f.a - ac * R * P.lean, [n, x0, x1] = cell1(x, P.slab * R, 0.75, sb + 20 + s), g = (x - x0) / (x1 - x0), h = h2(sb + 23 + s, n, 1), wide = (0.3 + 0.55 * h2(sb + 23 + s, n, 2)) * (0.55 + 0.75 * f.along), t = 1 - (q - 1) / wide;
    if (t > 0 && h2(sb + 23 + s, n, 3) < 0.55 + 0.5 * f.along) o.tip = on * (0.45 + 0.55 * f.along) * (0.07 * R * (0.5 + h) + b.D * P.slabUp * (0.4 + 0.8 * h) * t * (0.25 + 0.75 * g));
    const far = h2(sb + 23 + s, n, 4) < P.seamLong ? 1.2 * h2(sb + 23 + s, n, 5) : 0, w = Math.max(2.2, 0.03 * R * clamp((t + far) / (1 + far), 0.15, 1));   // the split behind each slab; only some run on past it
    if (on > 0.6 && t > -far && x - x0 < w) o.crack = 12 + 0.16 * R * clamp(t + far, 0, 1);
  }
  e2 -= 0.4 * R;   // the cracks ahead: a fan from the stop, the middle one longest
  if (e2 > 0) { const c = f.across * R + 0.1 * R * noise2(f.a, f.across * R, 0.9 * R, sb + 13); for (let k = 0; k < 5; k++) { const sl = (k - 2) * P.fan + 0.2 * (h2(sb + 30, k, 1) - 0.5), len = R * lerp(P.ahead[0], P.ahead[1], h2(sb + 30, k, 2)) * (1 - 0.18 * Math.abs(k - 2)), g = 1 - e2 / len; if (g > 0 && Math.abs(c - sl * e2) < Math.max(2.4, 0.055 * R * g)) o.crack = Math.max(o.crack, clamp(0.3 * R * g, P.crackMin, 60)); } }
  return o;
}
// The nearest of nine uneven points: its middle, how far we are from it, how near the gap to the next block, and two draws of its own
function jumble(s, a, c, S) {
  const i = Math.floor(a / S), j = Math.floor(c / S); let d1 = 1e9, d2 = 1e9, o = { x: 0, y: 0, dx: 0, dy: 0, h: 0, g: 0, e: 0 };
  for (let p = i - 1; p <= i + 1; p++) for (let q = j - 1; q <= j + 1; q++) { const x = (p + 0.1 + 0.8 * h3(s, p, q, 1)) * S, y = (q + 0.1 + 0.8 * h3(s, p, q, 2)) * S, d = Math.sqrt((a - x) * (a - x) + (c - y) * (c - y)); if (d < d1) { d2 = d1; d1 = d; o.x = x; o.y = y; o.dx = a - x; o.dy = c - y; o.p = p; o.q = q; } else if (d < d2) d2 = d; }
  o.h = h3(s, o.p, o.q, 3); o.g = h3(s, o.p, o.q, 4); o.e = (d2 - d1) / 2; return o;
}
// Heat cracks: the nearest of nine uneven points; e = how near the line between two cells, h and g = the cell's own draws
function craze(W, b, a, c) {
  const S = P.crazeCell * b.R, i = Math.floor(a / S), j = Math.floor(c / S), s = W.seed + 307 + b.n * 13; let d1 = 1e9, d2 = 1e9, h = 0, g = 0;
  for (let p = i - 1; p <= i + 1; p++) for (let q = j - 1; q <= j + 1; q++) { const x = (p + 0.05 + 0.9 * h3(s, p, q, 1)) * S - a, y = (q + 0.05 + 0.9 * h3(s, p, q, 2)) * S - c, d = Math.sqrt(x * x + y * y); if (d < d1) { d2 = d1; d1 = d; h = h3(s, p, q, 3); g = h3(s, p, q, 4); } else if (d < d2) d2 = d; }
  return { e: (d2 - d1) / 2, h, g };
}

// Water: solid rock does not leak, so in a wet climate the crushed pit of a round blow keeps a pool. Its level is one number for each blow, worked out once: part way up the pit, and never above the lowest of four points on the pit's own lip.
const POOL = new WeakMap();
function pool(W, b) {
  let m = POOL.get(W); if (!m) POOL.set(W, m = new Map()); if (m.has(b)) return m.get(b);
  const low = (r) => Math.min(W.H0(b.u + r, b.v), W.H0(b.u - r, b.v), W.H0(b.u, b.v + r), W.H0(b.u, b.v - r)), z = W.H0(b.u, b.v) - b.D * (P.ringDepth + P.pitDepth), full = low(P.pit * b.R * 1.3) - b.D * P.ringDepth * 1.3 - 4, w = z + (full - z) * P.poolFill * W.climate.wet;
  m.set(b, w); return w;
}
// How far the ground at a place stands up: nothing where any blow has dug, else the tipped plate or heaped block that stands highest, on a gentle swelling. (LAST only saves asking twice for the same place.)
let LAST = { W: null };
function lift(W, u, v, A) {
  if (LAST.W === W && LAST.u === u && LAST.v === v) return LAST; const o = { W, u, v, up: 0, mat: null, seam: 0 }; LAST = o; if (!W.records.length || W.cut(u, v) > 0) return o;
  for (const x of A || W.records.map((b) => ask(W, b, u, v))) if (x && x.tip > o.up) { o.up = x.tip; o.mat = x.tmat; o.seam = x.seam; }
  const r = W.rise(u, v); if (r.L > 0 && r.b.shape === 'round') o.up += P.bulge * r.L; return o;
}
export function breakAt(W, u, v) {
  const L = lens(W, u, v), old = peeled(W, u, v), A = []; let split = 0, scrape = 0, pit = 0, crack = 0, flake = 0, baked = 0, core = 9, hot = 0, in0 = null;
  for (const b of W.records) {
    const o = ask(W, b, u, v); if (!o) continue; A.push(o); pit += o.pit + o.split; if (o.split) split = 1; if (o.scrape) scrape = 1;
    if (o.crack > crack) crack = o.crack; if (o.flake > flake) flake = o.flake; if (o.baked > baked) baked = o.baked; if (o.core < core) { core = o.core; hot = o.hot; in0 = o.b; }
  }
  const up = lift(W, u, v, A), H = W.base(u, v) + swell(W, u, v) + up.up; if (up.mat) crack = 0;   // a heap lies over the cracks
  // sheets go one by one from the top. Each sheet has its own edges, so the shells stand back from each other unevenly
  const start = old ? thick(W, 0) * L : 0, k0 = old ? 1 : 0; let k = k0, top = start;
  for (; k < P.sheets; k++) {
    let want = start; for (const o of A) if (o.ring) { const m = o.m(k); if (m < 1) want += o.ring * clamp((1 - m) / P.ringRamp, 0, 1); }
    const t = thick(W, k) * L; if (want === start || want <= top + P.goesAt * t) break; top += t;
  }
  const cut = top + pit, deep = Math.max(cut, start + crack, start + flake), h = H - deep, gone = k - k0;   // a crack or flake has its own depth below the healthy ground, so taking rock away beside it can never fill it
  let mat = gone > 0 ? (k === 1 ? STAIN : k === 2 ? STAIN2 : FRESH) : old ? OLD : patch(W, u, v) > 0.34 ? LICHEN : SKIN;   // a peeled sheet shows an old joint face, stained by water; deeper ones are clean
  if (hot && core < 1) mat = Math.abs(core - 0.45) < 0.06 ? SHINE : GLASS; else if (pit > 0.5) mat = scrape ? CRUSH : core < 0.5 ? CRUSH : core < 0.9 ? null : FRESH; else if (deep > cut + 1 && flake >= crack) mat = FRESH; else if (baked > 0.5) mat = BAKED; else if (up.mat) mat = up.mat;
  const near = A.length ? W.near(u, v) : null, p = near ? piece(W, near, u, v) : null;
  let wet = null; if (core < 1 && in0.shape === 'round' && in0.type !== 'stomp' && (W.climate.wet || 0) > P.poolFrom) { const l = pool(W, in0); if (l > h) wet = l; }
  return { h, mat, crack: (deep > cut + 1 && crack >= flake) || split || up.seam ? 1 : 0, piece: p ? p.h : 0, pmat: p ? p.mat : null, wet, wetMat: (W.climate.cold || 0) > 0.7 ? MAT.ice : undefined };
}

// ---- loose rock: few and large, each cut by five flat faces. Plates (thin, lying flat, one side stained) and blocks with sloping faces
function piece(W, near, u, v) {
  const b = near.b, skid = b.shape === 'skid'; if (near.q < 0.2 || near.q > (skid ? 4.5 : P.pieceReach + 0.5) || b.type === 'stomp') return null; let best = null;
  for (let g = 0; g < 2; g++) {
    const S = clamp((skid ? P.skidGrid[g] : P.pieceGrid[g]) * b.R, P.pieceMin, P.pieceMax), i = Math.floor(u / S), j = Math.floor(v / S), s = W.seed + 401 + g * 11 + b.n * 101, cu = (i + 0.35 + 0.3 * h3(s, i, j, 1)) * S, cv = (j + 0.35 + 0.3 * h3(s, i, j, 2)) * S, f0 = W.inBlow(b, cu, cv), q = f0.q, lo = skid ? looseOf(f0) : null;
    if (skid ? !lo || h3(s, i, j, 3) > lo.share * P.skidShare[g] : q > P.pieceReach || q < (b.hot ? 0.8 : 0.3) || h3(s, i, j, 3) > P.pieceShare[g] * (q < 1 ? 0.4 : 1 / (q * q))) continue;
    const [cx, sy] = skid ? [b.cx, b.sy] : unturn(h3(s, i, j, 5) * 4), x = (u - cu) * cx + (v - cv) * sy, y = (-(u - cu) * sy + (v - cv) * cx) / 0.7, A = S * 0.34 * (0.5 + 0.5 * h3(s, i, j, 4)) * (lo ? lo.size : 1), flat = h3(s, i, j, 6) < P.plateShare, th = A * 2 * (flat ? 0.2 : 0.5); if (x * x + y * y > A * A * 1.5) continue;
    let h = th * (1 + (lo ? 0.2 + 0.5 * h3(s, i, j, 7) : (h3(s, i, j, 7) - 0.5) * 0.9) * x / A) + 1;   // along a skid they lean forward
    for (let f = 0; f < 5; f++) { const r = h3(s, i, j, 10 + f), n = unturn((f + 0.7 * (r - 0.5)) * 0.8), d = A * (0.62 + 0.38 * h3(s, i, j, 20 + f)) - x * n[0] - y * n[1]; if (d < 0) { h = 0; break; } h = Math.min(h, flat ? h : d * (1.4 + 4 * r)); }
    if (h > 1 && (!best || h > best.h)) best = { h, mat: flat ? (h3(s, i, j, 9) < 0.5 ? STAIN : SKIN) : FRESH };
  }
  return best;
}
