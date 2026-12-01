// Synthetic frames through tools/flash/wcag.js: no game, no capture. Does a smooth pan over a static high-contrast grid count as flashes?
// node research/flash-standards/synth-pan.js   (from the repo root; about 5 minutes)
const path = require('path').resolve(__dirname, '../../tools/flash/wcag.js');
const W = require(path);
const w = 512, h = 384, N = 240;   // the window scales with the frame (341x256 at 1024x768)
const lin2srgb = (l) => { const v = l <= 0.0031308 ? 12.92 * l : 1.055 * Math.pow(l, 1 / 2.4) - 0.055; return Math.max(0, Math.min(255, Math.round(v * 255))); };
// A facade: dark windows on a pale wall, cell (cx x cy) px, window (wx x wy) px, luminances lo and hi (relative). Box-filtered horizontally, so a sub-pixel pan is smooth
function facade(x, y, o) { const { cx, cy, wx, wy, lo, hi } = o, yy = ((y % cy) + cy) % cy; if (yy >= wy) return hi; let cov = 0; const S = 4; for (let s = 0; s < S; s++) { const xx = (((x + (s + 0.5) / S) % cx) + cx) % cx; cov += xx < wx ? 1 : 0; } cov /= S; return lo * cov + hi * (1 - cov); }
function frames(fn) { const out = []; for (let t = 0; t < N; t++) { const d = Buffer.alloc(w * h * 4); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = lin2srgb(fn(x, y, t)), i = (y * w + x) * 4; d[i] = d[i + 1] = d[i + 2] = v; d[i + 3] = 255; } out.push({ w, h, data: d }); } return out; }
function read(name, fn) { const r = W.analyse(frames(fn)); const g = r.general; console.log(name.padEnd(58), 'primary', String(g.flashes).padEnd(5), 'area-15%', String(g.flashesIfThresholdLower).padEnd(5), '2s memory', String(r.cross && r.cross.general ? r.cross.general.flashes : (r.crossGeneral ? r.crossGeneral.flashes : '?')).padEnd(5), 'largest window share', (g.largestWindowOfThreshold||0).toFixed(2)); return r; }
const city = { cx: 24, cy: 20, wx: 12, wy: 10, lo: 0.03, hi: 0.45 };
const r0 = W.analyse(frames((x, y) => facade(x, y, city))); console.log('keys:', Object.keys(r0).join(', '));
read('A. the facade, still', (x, y) => facade(x, y, city));
for (const v of [0.5, 1, 2, 4, 8]) read(`B. the facade panning smoothly, ${v} px a frame (${v * 2} at 1024 wide)`, (x, y, t) => facade(x + v * t, y, city));
read('C. the same pan at 4 px, low contrast (0.30 to 0.45)', (x, y, t) => facade(x + 4 * t, y, Object.assign({}, city, { lo: 0.30 })));
read('D. the facade still, a 4 Hz flash of the whole frame (control)', (x, y, t) => facade(x, y, city) * (Math.floor(t / 7.5) % 2 ? 0.35 : 1));
read('E. fine vertical stripes (8 px), panning 2 px a frame', (x, y, t) => (Math.floor((x + 2 * t) / 4) % 2 ? 0.45 : 0.03));
read('F. a pale field, no pattern, panning (control: nothing to see)', () => 0.4);
// The mean luminance of each 341x256-sized window, as a coarse averaged reading for comparison: how much does a window's average move?
function meanSwing(fn) { const ww = Math.round(w * 341 / 1024), wh = Math.round(h * 256 / 768); let worst = 0; for (const [ox, oy] of [[0, 0], [ww, wh], [2 * ww, 0]]) { let lo = 1, hi = 0; for (let t = 60; t < N; t++) { let s = 0; for (let y = oy; y < oy + wh; y += 2) for (let x = ox; x < ox + ww; x += 2) s += fn(x, y, t); const m = s / ((ww / 2) * (wh / 2)); lo = Math.min(lo, m); hi = Math.max(hi, m); } worst = Math.max(worst, hi - lo); } return worst; }
console.log('window-average swing, facade pan 4 px a frame:', meanSwing((x, y, t) => facade(x + 4 * t, y, city)).toFixed(4), '(a flash needs 0.10)');
console.log('window-average swing, 4 Hz whole-frame flash:', meanSwing((x, y, t) => facade(x, y, city) * (Math.floor(t / 7.5) % 2 ? 0.35 : 1)).toFixed(4));
