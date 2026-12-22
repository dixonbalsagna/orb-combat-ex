// Proposed recipes for the ground breaking (stream 11). recipes.json holds the set in use, keyed by family; the other names here are spares.
// tone/noise/rumble/grains helpers keep the rows short; grains carry no click (the click was where the tin came from).
'use strict';
const T = (f, f_to, tau, t60, gain, at = 0, x = {}) => ({ type: 'tone', f, f_to, tau, attack: 0.003, t60, gain, at, ...x });
const N = (filter, f, t60, gain, at = 0, x = {}) => ({ type: 'noise', filter, f, q: 0.7, attack: 0.002, t60, gain, at, ...x });
const R = (lp, attack, t60, gain, at = 0, x = {}) => ({ type: 'rumble', lp, attack, t60, gain, at, ...x });
const G = (rate0, tau, len, f, t60, gain, at = 0) => ({ type: 'grains', rate0, tau, len, f, t60, gain, at, click: 0 });
/** a noise layer as recipes write it, turned dark: {filter lp|bp at f} becomes a rumble at f * K (ice keeps its band) */
const dark = (L, id) => {
  if (L.type !== 'noise') return L;
  if (id.includes('ice')) return { ...L, f: L.f * 0.65, q: 2.2, gain: L.gain * 0.5 };
  if (id.includes('mud')) return L;   // wet is a resonant low sweep: kept as written
  const lp = Math.round((L.filter === 'bp' ? L.f * 0.95 : L.f));
  return { type: 'rumble', lp, attack: L.attack, t60: L.t60, gain: L.gain, at: L.at };
};
const rec = (peak_db, drive, layers, variants = 2) => ({ rate: 24000, variants, drive, peak_db, jitter: { f: 0.07, t60: 0.1, gain: 0.1 }, layers });
const many = (ats, fn) => ats.map(fn);

const recipes = {
  // ---- hits the game has no sound of its own for yet (ice plays snow's, forest floor mud's, volcanic rock's)
  'ground.hit.ice': rec(-10, 0, [
    N('bp', 850, 0.028, 0.9, 0, { q: 1.1, attack: 0.0004 }),
    T(210, 150, 0.02, 0.07, 1.0),
    T(115, 72, 0.05, 0.22, 0.7, 0.012),
  ]),
  'ground.hit.litter': rec(-10, 0, [
    T(105, 68, 0.03, 0.12, 1.0, 0, { h2: 0.25 }),
    N('lp', 520, 0.07, 0.45),
    T(230, 170, 0.015, 0.04, 0.5, 0.018), N('bp', 620, 0.02, 0.45, 0.016),
    G(150, 0.06, 0.14, [260, 620], 0.012, 0.3, 0.02),
  ]),
  'ground.hit.crust': rec(-9, 0, [
    N('bp', 460, 0.05, 0.9, 0, { q: 0.9, attack: 0.0006 }),
    T(100, 55, 0.04, 0.18, 1.0, 0, { drive: 1.0, h2: 0.3 }),
    N('lp', 900, 0.3, 0.14, 0.03, { attack: 0.05 }),
  ]),

  // ---- the break: a crater opening
  'ground.break.rock': rec(-6, 1.4, [
    N('bp', 520, 0.07, 1.0, 0, { q: 0.8, attack: 0.0005 }),
    T(105, 46, 0.06, 0.5, 1.0, 0, { h2: 0.35, drive: 1.2 }),
    N('bp', 380, 0.09, 0.6, 0.055),
    R(170, 0.02, 0.8, 0.55, 0.03, { wobble: 0.35, wobble_hz: 9 }),
    G(70, 0.18, 0.4, [130, 420], 0.05, 0.3, 0.06),
  ]),
  'ground.break.strata': rec(-6, 1.3, [
    N('bp', 560, 0.045, 0.9, 0.0, { attack: 0.0005 }), T(140, 90, 0.03, 0.14, 0.8, 0.0),
    N('bp', 430, 0.055, 0.9, 0.11, { attack: 0.0005 }), T(112, 70, 0.035, 0.17, 0.9, 0.11),
    N('bp', 320, 0.075, 1.0, 0.25, { attack: 0.0005 }), T(88, 46, 0.06, 0.45, 1.1, 0.25, { h2: 0.35, drive: 1.2 }),
    N('lp', 650, 0.3, 0.2, 0.02, { attack: 0.06, f_to: 250, tau: 0.12 }),
    R(160, 0.03, 0.7, 0.4, 0.26, { wobble: 0.3, wobble_hz: 8 }),
  ]),
  'ground.break.sand': rec(-9, 0, [
    N('lp', 420, 0.6, 1.0, 0, { attack: 0.045, f_to: 150, tau: 0.18 }),
    T(66, 40, 0.08, 0.4, 0.8, 0, { attack: 0.02 }),
    N('bp', 1000, 0.75, 0.42, 0.05, { q: 0.45, attack: 0.16, f_to: 500, tau: 0.3 }),
  ]),
  'ground.break.ice': rec(-7, 0.6, [
    N('bp', 1150, 0.02, 1.0, 0, { q: 1.2, attack: 0.0003 }),
    N('bp', 820, 0.022, 0.7, 0.032, { q: 1.2, attack: 0.0003 }),
    T(150, 62, 0.09, 0.42, 1.0, 0.04),
    T(620, 165, 0.055, 0.2, 0.2, 0.09),
    N('bp', 900, 0.016, 0.45, 0.33, { q: 1.3, attack: 0.0003 }), T(235, 180, 0.02, 0.05, 0.45, 0.33),
    T(470, 140, 0.05, 0.16, 0.13, 0.47),
  ]),
  'ground.break.mud': rec(-8, 0.8, [
    N('lp', 620, 0.26, 1.0, 0, { q: 1.6, attack: 0.012, f_to: 130, tau: 0.07 }),
    T(76, 46, 0.05, 0.3, 1.0, 0, { h2: 0.2 }),
    T(95, 300, 0.09, 0.16, 0.95, 0.09, { h2: 0.3 }), T(75, 240, 0.09, 0.2, 0.85, 0.25, { h2: 0.3 }), T(120, 330, 0.07, 0.13, 0.55, 0.41, { h2: 0.3 }),
    N('lp', 900, 0.16, 0.55, 0.12, { q: 3, attack: 0.02, f_to: 220, tau: 0.05 }),
  ]),
  'ground.break.litter': rec(-8, 0.7, [
    ...many([0, 0.075, 0.13, 0.235], (at, i) => N('bp', 640 - i * 70, 0.022, 0.75, at, { q: 1.0, attack: 0.0004 })),
    ...many([0, 0.075, 0.13, 0.235], (at, i) => T(235 - i * 28, 150 - i * 18, 0.014, 0.05, 0.75, at)),
    T(92, 52, 0.045, 0.28, 1.0, 0.02, { h2: 0.25 }),
    N('lp', 520, 0.2, 0.4, 0.02, { attack: 0.015 }),
    G(190, 0.11, 0.3, [260, 700], 0.012, 0.3, 0.02),
  ]),
  'ground.break.crust': rec(-6, 1.5, [
    N('bp', 560, 0.04, 1.0, 0, { q: 1.0, attack: 0.0004 }),
    N('bp', 400, 0.05, 0.75, 0.05, { q: 1.0, attack: 0.0004 }),
    T(96, 40, 0.07, 0.55, 1.0, 0, { h2: 0.4, drive: 1.4 }),
    R(140, 0.05, 1.1, 0.6, 0.02, { wobble: 0.5, wobble_hz: 6 }),
    N('bp', 1150, 0.9, 0.16, 0.08, { q: 0.6, attack: 0.1, f_to: 700, tau: 0.3 }),
  ]),
  'ground.break.soil': rec(-8, 0.6, [
    N('lp', 620, 0.3, 1.0, 0, { attack: 0.008, f_to: 170, tau: 0.09 }),
    T(84, 48, 0.05, 0.34, 1.0, 0, { h2: 0.25 }),
    G(110, 0.12, 0.3, [160, 420], 0.028, 0.32, 0.02),
    R(160, 0.03, 0.45, 0.3, 0.02),
  ]),
  'ground.break.city': rec(-6, 1.3, [
    N('bp', 720, 0.04, 0.95, 0, { q: 0.8, attack: 0.0004 }),
    N('bp', 500, 0.07, 0.8, 0.045, { q: 0.9, attack: 0.0005 }),
    T(98, 44, 0.05, 0.45, 1.0, 0, { h2: 0.35, drive: 1.1 }),
    G(150, 0.14, 0.38, [200, 720], 0.022, 0.42, 0.02),
    R(160, 0.02, 0.6, 0.4, 0.03, { wobble: 0.3, wobble_hz: 8 }),
  ]),
  'ground.break.water': rec(-8, 0.6, [
    N('lp', 850, 0.55, 1.0, 0, { q: 0.8, attack: 0.012, f_to: 200, tau: 0.14 }),
    T(70, 38, 0.06, 0.4, 0.9),
    T(120, 260, 0.05, 0.1, 0.3, 0.14), T(95, 215, 0.05, 0.12, 0.3, 0.26),
    N('bp', 620, 0.4, 0.3, 0.1, { q: 0.6, attack: 0.08 }),
  ]),

  // ---- after: the pieces coming down, then the settling. One voice, so the voice cap costs one place for both.
  'ground.after.rock': rec(-11, 0.5, [
    ...many([0.28, 0.47, 0.8, 1.02], (at, i) => T(120 - i * 9, 58 - i * 3, 0.03, 0.2, [1, 0.75, 0.85, 0.5][i], at, { h2: 0.3 })),
    ...many([0.28, 0.47, 0.8, 1.02], (at, i) => N('bp', 330 + (i % 2) * 110, 0.06, [0.75, 0.55, 0.6, 0.35][i], at, { q: 0.8 })),
    G(26, 0.7, 1.5, [170, 480], 0.05, 0.35, 0.35),
  ]),
  'ground.after.strata': rec(-11, 0.5, [
    ...many([0.25, 0.41, 0.56, 0.86], (at, i) => N('lp', 620 - i * 80, 0.1, [0.9, 0.7, 0.85, 0.5][i], at, { q: 0.8 })),
    ...many([0.25, 0.41, 0.56, 0.86], (at, i) => T(105 - i * 8, 62 - i * 4, 0.025, 0.16, [0.8, 0.6, 0.75, 0.45][i], at)),
    G(55, 0.45, 1.0, [220, 560], 0.025, 0.28, 0.7),
    N('lp', 420, 0.7, 0.16, 0.9, { attack: 0.2 }),
  ]),
  'ground.after.sand': rec(-14, 0, [
    N('bp', 820, 1.1, 1.0, 0.18, { q: 0.45, attack: 0.3, f_to: 420, tau: 0.6 }),
    N('lp', 300, 0.8, 0.45, 0.2, { attack: 0.18 }),
    N('bp', 620, 0.6, 0.3, 1.1, { q: 0.5, attack: 0.25 }),
  ]),
  'ground.after.ice': rec(-10, 0, [
    ...many([0.3, 0.52, 0.66, 1.06, 1.55], (at, i) => T([215, 172, 262, 150, 196][i], [170, 135, 205, 118, 155][i], 0.012, 0.05, [1, 0.8, 0.7, 0.75, 0.4][i], at)),
    ...many([0.3, 0.52, 0.66, 1.06, 1.55], (at, i) => N('bp', [800, 640, 950, 560, 730][i], 0.012, [0.55, 0.45, 0.4, 0.4, 0.22][i], at, { q: 1.3, attack: 0.0003 })),
    T(300, 105, 0.12, 0.3, 0.16, 1.2),
  ]),
  'ground.after.mud': rec(-12, 0, [
    ...many([0.22, 0.45, 0.78, 1.2], (at, i) => N('lp', 850 - i * 90, 0.13, [1, 0.75, 0.6, 0.35][i], at, { q: 3, attack: 0.012, f_to: 190, tau: 0.04 })),
    ...many([0.25, 0.45, 0.72, 1.27], (at, i) => T([95, 80, 108, 70][i], [300, 250, 330, 215][i], 0.08, 0.15, [0.75, 0.65, 0.5, 0.35][i], at, { h2: 0.3 })),
    N('lp', 260, 0.8, 0.2, 0.3, { attack: 0.2 }),
  ]),
  'ground.after.litter': rec(-13, 0, [
    ...many([0.24, 0.42, 0.7], (at, i) => T(98 - i * 8, 62 - i * 5, 0.025, 0.13, [1, 0.75, 0.55][i], at)),
    ...many([0.24, 0.42, 0.7], (at, i) => N('lp', 480, 0.06, [0.5, 0.4, 0.3][i], at)),
    G(120, 0.55, 1.2, [240, 620], 0.012, 0.3, 0.3),
    N('bp', 520, 0.8, 0.22, 0.35, { q: 0.5, attack: 0.25 }),
    T(190, 135, 0.02, 0.05, 0.3, 1.05), N('bp', 560, 0.018, 0.25, 1.05),
  ]),
  'ground.after.crust': rec(-11, 0.5, [
    ...many([0.3, 0.45, 0.78, 1.0], (at, i) => N('bp', [300, 250, 340, 270][i], 0.045, [1, 0.7, 0.75, 0.5][i], at, { q: 1.3, attack: 0.0004 })),
    ...many([0.3, 0.45, 0.78, 1.0], (at, i) => T(112 - i * 7, 66, 0.02, 0.12, [0.7, 0.5, 0.6, 0.35][i], at)),
    N('bp', 1050, 1.0, 0.17, 0.4, { q: 0.6, attack: 0.3, f_to: 600, tau: 0.5 }),
    G(16, 1.0, 1.4, [420, 780], 0.01, 0.16, 0.45),
    R(120, 0.3, 1.0, 0.3, 0.3, { wobble: 0.4, wobble_hz: 5 }),
  ]),
  'ground.after.soil': rec(-12, 0, [
    G(38, 0.45, 0.8, [85, 230], 0.06, 1.0, 0.2),
    ...many([0.26, 0.5], (at, i) => N('lp', 420, 0.08, [0.55, 0.35][i], at)),
    G(90, 0.35, 0.7, [220, 480], 0.015, 0.2, 0.55),
    N('lp', 300, 0.6, 0.16, 0.7, { attack: 0.2 }),
  ]),
  'ground.after.city': rec(-11, 0.5, [
    ...many([0.27, 0.45, 0.74], (at, i) => N('bp', [420, 330, 480][i], 0.07, [0.9, 0.7, 0.55][i], at, { q: 0.8 })),
    ...many([0.27, 0.45, 0.74], (at, i) => T(108 - i * 10, 58, 0.025, 0.15, [0.9, 0.7, 0.5][i], at, { h2: 0.3 })),
    G(80, 0.5, 1.3, [210, 680], 0.02, 0.38, 0.35),
  ]),
  'ground.after.water': rec(-11, 0, [
    N('bp', 640, 0.9, 1.0, 0.3, { q: 0.55, attack: 0.3, f_to: 420, tau: 0.4 }),
    T(64, 44, 0.08, 0.3, 0.35, 0.62, { attack: 0.08 }),
    ...many([0.95, 1.13, 1.42], (at, i) => T([170, 215, 145][i], [330, 390, 290][i], 0.035, 0.07, [0.3, 0.24, 0.18][i], at)),
    N('lp', 380, 0.8, 0.3, 0.8, { attack: 0.2 }),
  ]),

  // ---- water finding the hole: the game's fill and seep stay; these say what the hole is made of
  'ground.fill.sand': rec(-15, 0, [
    N('lp', 520, 1.4, 1.0, 0, { attack: 0.4, f_to: 240, tau: 0.8 }),
    ...many([0.5, 0.85, 1.3], (at, i) => T([130, 105, 150][i], [250, 205, 270][i], 0.04, 0.07, 0.22, at)),
  ], 1),
  'ground.fill.mud': rec(-13, 0, [
    ...many([0.05, 0.3, 0.52, 0.9, 1.35], (at, i) => T([78, 96, 70, 88, 64][i], [175, 215, 155, 190, 140][i], 0.055, 0.12, [1, 0.8, 0.85, 0.6, 0.45][i], at)),
    N('lp', 420, 1.3, 0.55, 0, { q: 1.4, attack: 0.3, f_to: 180, tau: 0.7 }),
  ], 1),
  'ground.fill.ice': rec(-13, 0, [
    N('lp', 460, 1.2, 0.7, 0, { attack: 0.35 }),
    ...many([0.45, 0.62, 1.15, 1.3], (at, i) => T([190, 240, 165, 205][i], [155, 195, 135, 168][i], 0.02, 0.07, [0.8, 0.55, 0.65, 0.4][i], at)),
    ...many([0.45, 0.62, 1.15, 1.3], (at, i) => N('bp', [700, 880, 600, 760][i], 0.012, 0.3, at, { q: 1.3, attack: 0.0003 })),
  ], 1),

  // ---- the grounds the bones add: snow (powder), frozen ground (plates), gravel (a slump with stones), ash (powder), and a slope letting go
  'ground.break.snow': rec(-9, 0, [
    R(330, 0.02, 0.5, 1.0, 0), T(64, 42, 0.07, 0.32, 0.6, 0, { attack: 0.015 }),
    G(260, 0.16, 0.3, [170, 330], 0.009, 0.35, 0.03),
  ]),
  'ground.after.snow': rec(-15, 0, [
    R(520, 0.35, 1.0, 1.0, 0.15), R(260, 0.2, 0.7, 0.5, 0.45),
  ]),
  'ground.break.frost': rec(-6, 0.6, [
    R(620, 0.0005, 0.05, 1.0, 0), T(128, 64, 0.035, 0.3, 1.0, 0, { h2: 0.3 }),
    R(480, 0.0005, 0.07, 0.8, 0.07), T(96, 52, 0.04, 0.34, 0.8, 0.07, { h2: 0.3 }),
    R(150, 0.03, 0.6, 0.35, 0.05),
  ]),
  'ground.after.frost': rec(-11, 0, [
    ...many([0.3, 0.62, 0.95], (at, i) => R(560 - i * 90, 0.0008, 0.06, [1, 0.75, 0.55][i], at)),
    ...many([0.3, 0.62, 0.95], (at, i) => T(150 - i * 22, 96 - i * 14, 0.02, 0.11, [0.8, 0.65, 0.5][i], at)),
    G(30, 0.5, 0.8, [190, 420], 0.03, 0.3, 0.4),
  ]),
  'ground.break.gravel': rec(-8, 0, [
    R(420, 0.02, 0.4, 1.0, 0), T(74, 44, 0.06, 0.34, 0.8, 0, { attack: 0.01 }),
    G(240, 0.16, 0.45, [240, 640], 0.014, 0.55, 0.02),
  ]),
  'ground.after.gravel': rec(-13, 0, [
    G(150, 0.5, 1.3, [220, 600], 0.016, 1.0, 0.2),
    R(360, 0.25, 0.9, 0.35, 0.25),
  ]),
  'ground.break.ash': rec(-11, 0, [
    R(290, 0.06, 0.7, 1.0, 0), T(58, 40, 0.09, 0.4, 0.5, 0, { attack: 0.03 }),
  ]),
  'ground.after.ash': rec(-16, 0, [
    R(420, 0.5, 1.2, 1.0, 0.2),
  ]),
  // a slope that lets go (World's letGo): it gathers, pours and stops
  'ground.slide.rock': rec(-9, 0.5, [
    R(260, 0.45, 1.5, 1.0, 0, { wobble: 0.45, wobble_hz: 8 }),
    G(60, 0.9, 1.6, [120, 380], 0.05, 0.7, 0.15),
    T(92, 50, 0.05, 0.3, 0.6, 0.7, { h2: 0.3 }), T(80, 44, 0.05, 0.35, 0.5, 1.25, { h2: 0.3 }),
  ], 1),
  'ground.slide.soft': rec(-11, 0, [
    R(430, 0.5, 1.6, 1.0, 0, { wobble: 0.2, wobble_hz: 6 }),
    R(180, 0.4, 1.4, 0.6, 0.1),
    G(70, 1.0, 1.4, [180, 420], 0.012, 0.22, 0.2),
  ], 1),

  // ---- under the biggest blows only: the weight, with harmonics so a small speaker still has something
  'ground.deep': rec(-7, 2.2, [
    T(62, 30, 0.18, 1.1, 1.0, 0, { h2: 0.55, h3: 0.3, drive: 1.6, attack: 0.008 }),
    R(110, 0.05, 1.3, 0.5, 0.05, { wobble: 0.4, wobble_hz: 5 }),
  ], 1),
};
const WEIGHT = { rock: 1, strata: 0.8, sand: 0.55, ice: 0.5, mud: 0.6, litter: 0.55, crust: 0.9, soil: 0.85, city: 1, water: 0.6, snow: 0.45, frost: 0.85, gravel: 0.6, ash: 0.4 };
for (const [id, r] of Object.entries(recipes)) {
  r.layers = r.layers.map(L => dark(L, id)); r.drive = Math.min(r.drive, 0.6);
  if (id.startsWith('ground.after.')) { r.variants = 1; continue; }
  if (!id.startsWith('ground.break.')) continue;
  const w = WEIGHT[id.slice(13)];
  r.layers.push(T(88, 40, 0.08, 0.7, 0.9 * w, 0, { h2: 0.35, drive: 0.8, attack: 0.004 }), R(230, 0.008, 0.75, 0.5 * w, 0));
  r.peak_db = -3 - (1 - w) * 5;
}
module.exports = { recipes };
