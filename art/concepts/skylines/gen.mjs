// Origin: concept sheets for landmarks that read at distance, 3,000 to 6,000 units behind the fight: a city, a town, a harbour and a ridge, each by day and by night (deterministic: a fixed integer hash, no external images or fonts). Written by the Art Director session (Claude, claude-sonnet-5-5), 2026-12-18.
// Human direction: Orb, via the EP (the course turns toward a landmark; each wave gets a new backdrop; Game Design's lens reach is about 3,000 to 6,000 units, docs/design/rulings-2026-12-15.md section 9). Landscape only, no fighters, flat colour, hard edges.
// Run from the repo root:  node art/concepts/skylines/gen.mjs  ->  city.svg, town.svg, harbour.svg, ridge.svg, numbers.json
// Picture model: 640 x 360, a lens of F = 672 px (15 degrees above and below the axis), so 100 units are 22, 15 and 11 px at 3,000, 4,500 and 6,000. The frame's top edge clears the ceilings World measured with the game's lens and the planet's curve (docs/world/skyline-heights.md, 2026-12-18); the landmark's foot sits that many units below the top edge. Units: 1 body height = 75. Revised 2026-12-18 for World's heights and ceilings.
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const OUT = dirname(fileURLToPath(import.meta.url));
const KEY = '#0a0d14', INK = '#1b1428', BG = '#e8e5ee';
const PW = 640, PH = 360, F = 672, CY = 180, HC = 150;
const F1 = n => (Math.round(n * 10) / 10).toString();
const esc = t => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const FONT = `font-family="'Segoe UI', system-ui, -apple-system, Helvetica, Arial, sans-serif"`;
const text = (x, y, t, { size = 12, weight = 400, fill = INK, anchor = 'start' } = {}) => `<text x="${F1(x)}" y="${F1(y)}" ${FONT} font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}">${esc(t)}</text>`;
const h2r = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
const r2h = a => '#' + a.map(v => Math.round(Math.max(0, Math.min(255, v))).toString(16).padStart(2, '0')).join('');
const mix = (a, b, t) => { const A = h2r(a), B = h2r(b); return r2h(A.map((v, i) => v + (B[i] - v) * t)); };
const lin = c => c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
const Lstar = h => { const [r, g, b] = h2r(h).map(v => lin(v / 255)); const y = 0.2126729 * r + 0.7151522 * g + 0.072175 * b; return y > 0.008856 ? 116 * Math.cbrt(y) - 16 : 903.3 * y; };
function hash(a, b, c, d) { let x = Math.imul(a | 0, 374761393) ^ Math.imul(b | 0, 668265263) ^ Math.imul(c | 0, 2246822519) ^ Math.imul(d | 0, 3266489917); x = Math.imul(x ^ (x >>> 13), 1274126177); return ((x ^ (x >>> 16)) >>> 0) / 4294967296; }

// the three distances, and the haze each landmark takes (one flat step for the whole landmark)
const DIST = [3000, 4500, 6000];
const CEIL = { small: { 3000: 1540, 4500: 2370, 6000: 3380 }, medium: { 3000: 1200, 4500: 1750, 6000: 2400 } };   // World's figures, taken as given
const HAZE = { 3000: 0.28, 4500: 0.36, 6000: 0.48 };       // proposed: never lighter than the ground step at the landmark's base (28, 28, 48), a little more at 4,500
const GROUND_STEPS = { at: [750, 2000, 5000, 12000], k: [0, 0.12, 0.28, 0.48, 0.70] };
const DAY = { top: '#2f7cc4', horizon: '#c4e0ee', ground: '#70a246', sea: '#2c78a8' };
const NIGHT = { top: '#090d1c', horizon: '#232f55', ground: '#2f3c2c', sea: '#16304a' };

// ---------- the four landmarks, in world units (x from the landmark's centre, base at 0) ----------
// colour families: lit face, shade face, roof or cap
const FAM = {
  city: { lit: '#586078', shade: '#363c52', top: '#2a2e40' },
  town: { lit: '#6a5a58', shade: '#463c44', top: '#33303e' },
  harbour: { lit: '#4e5666', shade: '#323846', top: '#262b38' },
  ridge: { lit: '#867f72', shade: '#4a463e', top: '#e6eef2' },
};
const LAND = {
  city: {
    name: 'City', note: 'Towers of many heights with flat tops, steps and one spire; a clock tower in the middle. The rhythm of tall verticals against the sky is the signature.',
    parts: [
      ['tower', -900, 150, 760], ['tower', -740, 120, 1180], ['stepped', -600, 170, 1480], ['tower', -430, 110, 900], ['spire', -300, 100, 1700], ['tower', -170, 160, 1250],
      ['clock', 0, 130, 1500], ['tower', 150, 130, 1050], ['stepped', 300, 180, 1900], ['tower', 480, 110, 820], ['tower', 610, 150, 1400], ['spire', 770, 100, 1120], ['tower', 920, 140, 700], ['tower', 1060, 120, 520],
    ],
    lowRow: true,
  },
  town: {
    name: 'Town', note: 'A low row of gabled roofs with one hall and one chimney: nothing taller than 900 units. The long low horizontal, broken by pitched roofs, is the signature.',
    parts: [
      ['house', -520, 220, 330], ['house', -340, 200, 390], ['house', -170, 230, 310], ['hall', 40, 420, 675], ['house', 300, 210, 360], ['house', 470, 240, 320], ['chimney', 640, 60, 900], ['house', 700, 200, 340], ['house', 880, 230, 300],
    ],
  },
  harbour: {
    name: 'Harbour', note: 'A very long, very low quay and warehouses, with cranes (a mast and a jib) and a stand of ship masts. A sea band in front. The horizontal line with sparse thin verticals is the signature.',
    parts: [
      ['warehouse', -900, 520, 260], ['warehouse', -300, 460, 300], ['warehouse', 250, 500, 250], ['warehouse', 800, 420, 280],
      ['crane', -640, 70, 1000], ['crane', -60, 70, 880], ['crane', 520, 70, 1050], ['mast', -480, 26, 560], ['mast', -430, 26, 480], ['mast', -380, 26, 600], ['mast', 140, 26, 520], ['mast', 190, 26, 590], ['mast', 1010, 26, 500],
    ],
    sea: true,
  },
  ridge: {
    name: 'Ridge', note: 'No verticals at all: one continuous diagonal line, three peaks of different heights and a snow cap on each, rock lit on the left and in shade on the right. The sloping line is the signature.',
    parts: [['peak', -1500, 2100, 1500], ['peak', -300, 2600, 2450], ['peak', 1100, 2300, 3300], ['peak', 2400, 1800, 2000]],
    ridge: true,
  },
};

// the game's cities: the mass of towers about 2,600, the landmark spires 3,900 (World's measurement)
LAND.city.parts = LAND.city.parts.map(([t, x, w, h]) => [t, x, w, t === 'spire' ? Math.round(h * 2.3) : t === 'clock' ? 2700 : Math.round(h * 1.4)]);

// ---------- drawing one landmark at one distance ----------
function scene(kind, d, night, planet) {
  const E = night ? NIGHT : DAY, spec = LAND[kind], fam = FAM[kind], o = [];
  const poly = (pts, fill) => o.push(`<polygon points="${pts.map(p => F1(p[0]) + ',' + F1(p[1])).join(' ')}" fill="${fill}"/>`);
  const rect = (x, y, w, h, fill) => o.push(`<rect x="${F1(x)}" y="${F1(y)}" width="${F1(w)}" height="${F1(h)}" fill="${fill}"/>`);
  const sk = k => mix(E.top, E.horizon, k);
  rect(0, 0, PW, 81, E.top); rect(0, 81, PW, 54.5, sk(0.5)); rect(0, 135, PW, PH - 135, E.horizon);
  if (night) for (let i = 0; i < 40; i++) rect(hash(5, i, 1, 2) * PW, hash(5, i, 3, 4) * 130, 1.6, 1.6, '#dfe6f2');
  // the frame's top edge clears CEIL units over the landmark's foot, so the foot sits CEIL x scale px down the picture (off the bottom when the curve hides it)
  const gcol = spec.sea ? E.sea : E.ground;
  const s = F / d, base = CEIL[planet][d] * s, haze = HAZE[d], hz = c => mix(c, E.horizon, haze);
  if (base < PH) rect(0, base, PW, PH - base, mix(gcol, E.horizon, haze));
  const baseCol = night ? c => mix(c, '#06080f', 0.55) : c => c;
  const lit0 = hz(baseCol(fam.lit)), shade0 = hz(baseCol(fam.shade)), top = hz(baseCol(fam.top));
  // a flat ground strip of the landmark's own plot, so it stands on something
  const plot = mix(spec.sea ? '#3a3d48' : '#2c3a30', E.horizon, haze + 0.05);
  const X = x => PW / 2 + x * s, Y = h => base - h * s;
  const lights = [];
  const addLights = (x, w, h, n, seed) => { for (let i = 0; i < n; i++) lights.push([X(x - w * 0.4 + hash(seed, i, 1, 3) * w * 0.8), Y(h * (0.12 + hash(seed, i, 2, 5) * 0.8))]); };
  let tallest = 0;
  spec.parts.forEach(([t, x, w, h], i) => {
    tallest = Math.max(tallest, h);
    const lit = i % 2 ? mix(lit0, '#ffffff', 0.07) : lit0, shade = i % 2 ? mix(shade0, '#ffffff', 0.07) : shade0;   // neighbouring buildings differ by a step so the verticals stay apart when the top is cropped
    const x0 = X(x - w / 2), x1 = X(x + w / 2), xm = X(x), yt = Y(h), yb = base;
    if (t === 'tower') { rect(x0, yt, xm - x0, yb - yt, lit); rect(xm, yt, x1 - xm, yb - yt, shade); addLights(x, w, h, Math.round(h / 150), 20 + i); }
    else if (t === 'stepped') { [[1, 0.62], [0.78, 0.82], [0.56, 1]].forEach(([wf, hf]) => { const xa = X(x - w * wf / 2), xb = X(x + w * wf / 2), ya = Y(h * hf); rect(xa, ya, xm - xa, yb - ya, lit); rect(xm, ya, xb - xm, yb - ya, shade); }); addLights(x, w, h, Math.round(h / 140), 30 + i); }
    else if (t === 'spire') { rect(x0, Y(h * 0.78), xm - x0, yb - Y(h * 0.78), lit); rect(xm, Y(h * 0.78), x1 - xm, yb - Y(h * 0.78), shade); poly([[x0, Y(h * 0.78)], [xm, yt], [xm, Y(h * 0.78)]], lit); poly([[xm, yt], [x1, Y(h * 0.78)], [xm, Y(h * 0.78)]], shade); addLights(x, w, h * 0.78, Math.round(h / 180), 40 + i); }
    else if (t === 'clock') { rect(x0, Y(h * 0.8), xm - x0, yb - Y(h * 0.8), lit); rect(xm, Y(h * 0.8), x1 - xm, yb - Y(h * 0.8), shade); poly([[x0 - (xm - x0) * 0.1, Y(h * 0.8)], [xm, yt], [x1 + (xm - x0) * 0.1, Y(h * 0.8)]], top); const cx = xm, cy = Y(h * 0.68), r = Math.max(1.6, w * 0.2 * s); poly([[cx - r, cy], [cx, cy - r], [cx + r, cy], [cx, cy + r]], hz(night ? '#e0b45c' : '#e8e0c8')); }
    else if (t === 'house') { const hb = h * 0.62; rect(x0, Y(hb), xm - x0, yb - Y(hb), lit); rect(xm, Y(hb), x1 - xm, yb - Y(hb), shade); poly([[x0 - w * 0.06 * s, Y(hb)], [xm, yt], [x1 + w * 0.06 * s, Y(hb)]], top); lights.push([X(x - w * 0.2), Y(hb * 0.5)]); if (hash(50, i, 1, 1) > 0.4) lights.push([X(x + w * 0.2), Y(hb * 0.55)]); }
    else if (t === 'hall') { const hb = h * 0.6; rect(x0, Y(hb), xm - x0, yb - Y(hb), lit); rect(xm, Y(hb), x1 - xm, yb - Y(hb), shade); poly([[x0, Y(hb)], [X(x - w * 0.15), yt], [X(x + w * 0.15), yt], [x1, Y(hb)]], top); lights.push([X(x - w * 0.25), Y(hb * 0.5)], [X(x), Y(hb * 0.5)], [X(x + w * 0.25), Y(hb * 0.5)]); }
    else if (t === 'chimney') { rect(x0, yt, xm - x0, yb - yt, lit); rect(xm, yt, x1 - xm, yb - yt, shade); poly([[x0 - w * 0.4 * s, yt], [x1 + w * 0.4 * s, yt], [x1 + w * 0.2 * s, yt + w * 0.5 * s], [x0 - w * 0.2 * s, yt + w * 0.5 * s]], top); }
    else if (t === 'warehouse') { rect(x0, yt, xm - x0, yb - yt, lit); rect(xm, yt, x1 - xm, yb - yt, shade); for (let k = 0; k < 4; k++) { const a = X(x - w / 2 + (w / 4) * k), b = X(x - w / 2 + (w / 4) * (k + 1)); poly([[a, yt], [a, Y(h * 1.28)], [b, yt]], top); } }
    else if (t === 'crane') { rect(x0, yt, xm - x0, yb - yt, lit); rect(xm, yt, x1 - xm, yb - yt, shade); poly([[xm - w * 0.5 * s, yt], [X(x + 560), Y(h * 0.98)], [X(x + 560), Y(h * 0.92)], [xm - w * 0.5 * s, Y(h * 0.9)]], top); poly([[xm, yt], [X(x - 260), Y(h * 0.97)], [X(x - 260), Y(h * 0.93)], [xm, Y(h * 0.94)]], top); lights.push([xm, yt]); }
    else if (t === 'mast') { rect(x0, yt, x1 - x0, yb - yt, shade); rect(X(x - 70), Y(h * 0.82), X(x + 70) - X(x - 70), Math.max(1, 10 * s), shade); }
    else if (t === 'peak') { const hw = w; const left = [[X(x - hw), yb], [X(x), yt], [X(x), yb]], right = [[X(x), yt], [X(x + hw), yb], [X(x), yb]]; poly(left, lit); poly(right, shade); const cap = h * 0.72; poly([[X(x - hw * (1 - cap / h)), Y(cap)], [X(x), yt], [X(x), Y(cap * 0.96)], [X(x - hw * 0.2), Y(cap * 0.9)]], hz(night ? '#8fa0b8' : '#e6eef2')); poly([[X(x), yt], [X(x + hw * (1 - cap / h)), Y(cap)], [X(x + hw * 0.18), Y(cap * 0.91)], [X(x), Y(cap * 0.96)]], hz(night ? '#58667e' : '#b9c6d0')); }
  });
  if (base < PH) rect(0, base - 1.5, PW, 3, plot);
  if (night) { const ptsHaze = mix('#e0b45c', E.horizon, haze * 0.5); lights.forEach(([x, y]) => { if (y > 0 && y < base) rect(x - 1, y - 1, 2, 2, ptsHaze); }); if (spec.sea || kind === 'harbour') for (let i = 0; i < 18; i++) rect(X(-1000 + i * 118) - 1, base - 3 * s * 8, 2, 2, ptsHaze); }
  const topY = Y(tallest), pxTall = tallest * s;
  return { svg: o.join(''), topY, pxTall, clipped: topY < 0, tallest, base, shows: Math.min(1, CEIL[planet][d] / tallest) };
}

// ---------- the sheet ----------
function sheet(kind) {
  const W = 3 * PW + 4 * 20, H = 90 + 3 * (PH + 40) + 180, spec = LAND[kind], o = [];
  o.push(`<rect width="${W}" height="${H}" fill="${BG}"/>`);
  o.push(text(20, 40, `${spec.name}: a backdrop at 3,000, 4,500 and 6,000 units`, { size: 26, weight: 700 }));
  o.push(text(20, 62, spec.note, { size: 12.5, fill: '#4a4560' }));
  o.push(text(20, 80, 'Landscape only. Flat colour. Real heights and frame ceilings from World (docs/world/skyline-heights.md). One flat haze step per landmark (28, 36, 48%). Foot sits ceiling-deep in the frame. Rows: day small, day medium, night small.', { size: 12, fill: '#8a2e3a', weight: 600 }));
  const info = {};
  [[false, 'small'], [false, 'medium'], [true, 'small']].forEach(([night, planet], row) => DIST.forEach((d, i) => {
    const x = 20 + i * (PW + 20), y = 90 + row * (PH + 40), sc = scene(kind, d, night, planet);
    o.push(`<svg x="${x}" y="${y}" width="${PW}" height="${PH}" viewBox="0 0 ${PW} ${PH}" overflow="hidden">${sc.svg}</svg>`);
    o.push(`<rect x="${x}" y="${y}" width="${PW}" height="${PH}" fill="none" stroke="#8a849c" stroke-width="1.2"/>`);
    o.push(`<rect x="${x + 6}" y="${y + 6}" width="${night ? 290 : 330}" height="20" fill="#0b0d14" opacity="0.7"/>`);
    o.push(text(x + 12, y + 21, `${night ? 'Night' : 'Day'} · ${planet} · ${d.toLocaleString('en')} u · haze ${Math.round(HAZE[d] * 100)}%`, { size: 12.5, weight: 700, fill: '#fbf9fd' }));
    if (!night) { o.push(`<rect x="${x + 4}" y="${y + PH - 24}" width="600" height="20" fill="#0b0d14" opacity="0.7"/>`); o.push(text(x + 8, y + PH - 9, `top edge clears ${CEIL[planet][d]} u; tallest ${sc.tallest} u shows ${Math.round(sc.shows * 100)}% (${Math.round(sc.pxTall)} px if whole)`, { size: 11.5, weight: 600, fill: '#fbf9fd' })); }
    (info[planet] = info[planet] || {})[d] = { tallest_u: sc.tallest, top_edge_clears_u: CEIL[planet][d], tallest_shows_share: +sc.shows.toFixed(2), px_360_whole: Math.round(sc.pxTall) };
  }));
  // contrast numbers: the landmark's lit tone against the sky band behind it, before and after the haze
  const fam = FAM[kind], skyTop = mix(DAY.top, DAY.horizon, 0.5);
  const rows = DIST.map(d => { const c = mix(fam.lit, DAY.horizon, HAZE[d]), cs = mix(fam.shade, DAY.horizon, HAZE[d]); return `${d.toLocaleString('en')} u: lit ${c} L* ${Lstar(c).toFixed(0)}, shade ${cs} L* ${Lstar(cs).toFixed(0)}, against the horizon band L* ${Lstar(DAY.horizon).toFixed(0)} (contrast ${(Lstar(DAY.horizon) - Lstar(cs)).toFixed(0)} to ${(Lstar(DAY.horizon) - Lstar(c)).toFixed(0)}) and the mid sky L* ${Lstar(skyTop).toFixed(0)}`; });
  const ny = 90 + 3 * (PH + 40) + 14;
  o.push(text(20, ny, 'Value against the sky, by day (L* is lightness 0 to 100; haze lifts the landmark toward the horizon colour)', { size: 13, weight: 700 }));
  rows.forEach((r, i) => o.push(text(20, ny + 22 + i * 18, r, { size: 11.5 })));
  o.push(text(20, ny + 90, `Tones: lit ${fam.lit}, shade ${fam.shade}, roof or cap ${fam.top}. At night the same tones are darkened 55% toward #06080f and a few steady warm points (#e0b45c, 2 x 2 px, haze-dimmed by half the day haze) mark windows and quays; no grid, no flicker.`, { size: 11.5 }));
  return { svg: `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${o.join('')}</svg>\n`, info, contrast: DIST.map(d => ({ d, haze: HAZE[d], lit: mix(fam.lit, DAY.horizon, HAZE[d]), shade: mix(fam.shade, DAY.horizon, HAZE[d]), dL_lit: +(Lstar(DAY.horizon) - Lstar(mix(fam.lit, DAY.horizon, HAZE[d]))).toFixed(1), dL_shade: +(Lstar(DAY.horizon) - Lstar(mix(fam.shade, DAY.horizon, HAZE[d]))).toFixed(1) })) };
}

const numbers = { lens_px: F, haze_proposed: HAZE, ground_haze_steps: GROUND_STEPS, ceiling_u_worlds_figures: CEIL, landmarks: {} };
for (const k of Object.keys(LAND)) { const s = sheet(k); writeFileSync(join(OUT, k + '.svg'), s.svg); numbers.landmarks[k] = { sizes: s.info, contrast: s.contrast }; }
writeFileSync(join(OUT, 'numbers.json'), JSON.stringify(numbers, null, 2) + '\n');
console.log('wrote', Object.keys(LAND).join(', '), 'ceilings', JSON.stringify(CEIL));
