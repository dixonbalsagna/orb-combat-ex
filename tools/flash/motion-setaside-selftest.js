// Legal's cases for the smooth-motion set-aside (RL-327; docs/legal/flash-reading-rulings.md section 2), on made-up frames. Each case that must be set aside is first shown FAILING without the option;
// each case that must count is read both ways.   node tools/flash/motion-setaside-selftest.js [--only name]
'use strict';
const W = require('./wcag.js');
const M = require('./motion-setaside.js');

const WIDE = 512, TALL = 384, FRAMES = 200;   // the size Research read the facade at (research/flash-standards/synth-pan.js)
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) failed++; console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${extra ? `: ${extra}` : ''}`); };

const srgb = (l) => Math.round(255 * Math.max(0, Math.min(1, l <= 0.0031308 ? 12.92 * l : 1.055 * Math.pow(l, 1 / 2.4) - 0.055)));
/** A frame from a picture function (x, y in pixels) -> luminance or [r, g, b] bytes, antialiased as a renderer would (4 x 4 samples). */
function draw(scene) {
  const data = new Uint8Array(WIDE * TALL * 4);
  for (let y = 0; y < TALL; y++) for (let x = 0; x < WIDE; x++) {
    let r = 0, g = 0, b = 0;
    for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) {
      const v = scene(x + (i + 0.5) / 2, y + (j + 0.5) / 2);
      if (typeof v === 'number') { const c = srgb(v); r += c; g += c; b += c; } else { r += v[0]; g += v[1]; b += v[2]; }
    }
    const p = (y * WIDE + x) * 4;
    data[p] = Math.round(r / 4); data[p + 1] = Math.round(g / 4); data[p + 2] = Math.round(b / 4); data[p + 3] = 255;
  }
  return { w: WIDE, h: TALL, data };
}
const mod = (a, b) => ((a % b) + b) % b;
// a facade: dark windows in rows on a pale wall (cell 24 x 20, window 12 x 10)
const facade = (x, y) => (mod(x, 24) < 12 && mod(y, 20) < 10 ? 0.03 : 0.45);
const stripes = (x, period) => (mod(x, period) < period / 2 ? 0.05 : 0.5);
const on4 = (k) => mod(k, 15) < 7;   // 4 flashes a second
const inBox = (x, y, x0, y0, wd, ht) => x >= x0 && x < x0 + wd && y >= y0 && y < y0 + ht;

const PAN = 4;   // pixels a frame: a sixth of the facade's repeat (Research's pan that reads 10)
const CASES = {
  'facade panning one way': { at: (k) => (x, y) => facade(x - PAN * k, y), want: 'aside' },
  'facade panning slowly, under a pixel a frame': { at: (k) => (x, y) => facade(x - 0.7 * k, y), want: 'aside', mayAlreadyPass: true },
  'facade zooming in steadily': { at: (k) => { const z = Math.pow(1.006, k); return (x, y) => facade((x - WIDE / 2) / z + WIDE / 2, (y - TALL / 2) / z + TALL / 2); }, want: 'zoom' },
  'the same facade shaking back and forth': { at: (k) => { const t = mod(k, 16); return (x, y) => facade(x - PAN * (t < 8 ? t : 16 - t), y); }, want: 'counts' },
  'the same facade reversing once a second': { at: (k) => { const t = mod(k, 90); return (x, y) => facade(x - PAN * (t < 45 ? t : 90 - t), y); }, want: 'counts' },
  'a large checkerboard reversing in contrast, still camera': { at: (k) => (x, y) => (((Math.floor(x / 60) + Math.floor(y / 60) + Math.floor(k / 7)) & 1) ? 0.5 : 0.05), want: 'counts' },
  'fine stripes reversing in contrast, still camera': { at: (k) => (x) => stripes(x + (Math.floor(k / 7) & 1) * 6, 12), want: 'counts' },
  'stripes stepping half their repeat a frame': { at: (k) => (x) => stripes(x - 12 * k, 24), want: 'counts' },
  'stripes stepping a third of their repeat a frame': { at: (k) => (x) => stripes(x - 8 * k, 24), want: 'counts' },
  'two layers moving opposite ways in one window': { at: (k) => (x, y) => (mod(y, 60) < 30 ? facade(x - PAN * k, y) : facade(x + PAN * k, y)), want: 'counts' },
  'the whole frame flashing at 4 Hz on top of a pan': { at: (k) => (x, y) => facade(x - PAN * k, y) + (on4(k) ? 0.3 : 0), want: 'four' },
  'a quarter of a window changing by 0.20 at 4 Hz, on top of a pan': { at: (k) => (x, y) => facade(x - PAN * k, y) + (on4(k) && inBox(x, y, 180, 90, 100, 60) ? 0.2 : 0), want: 'counts' },
  'a light blinking while it moves with the picture': { at: (k) => (x, y) => { const u = mod(x - PAN * k, 160); return on4(k) && u < 100 && inBox(10, y, 0, 80, 20, 70) ? 0.75 : facade(x - PAN * k, y); }, want: 'counts' },
  'a panel opening and closing during a pan': { at: (k) => (x, y) => (mod(k, 20) < 8 && inBox(x, y, 150, 80, 140, 80) ? 0.7 : facade(x - PAN * k, y)), want: 'counts' },
  'a plain flash with nothing moving': { at: (k) => () => (on4(k) ? 0.5 : 0.1), want: 'four' },
};

const only = process.argv.includes('--only') ? process.argv[process.argv.indexOf('--only') + 1] : '';
const read = (make, extra = {}) => {
  const cache = new Map();
  const get = (k) => { let f = cache.get(k); if (!f) { f = draw(make(k)); cache.set(k, f); } return f; };
  return [W.analyse(get, { count: FRAMES, ...extra }), get];
};
const fails = (r) => r.combined.verdict !== 'PASS';
const four = (v) => v === null || v === undefined || v >= 3.5;
const nums = (r) => `${r.combined.primary}/${r.combined.lower}/${r.combined.stricter}`;
for (const [name, c] of Object.entries(CASES)) {
  if (only && !name.includes(only)) continue;
  const [old, get] = read(c.at);
  let first = null;
  const make = (doubt) => (a) => { const x = M.createSetAside({ ...a, options: { doubt }, motions: first ? first.motions : null }); if (!first) first = x; return x; };
  const now = W.analyse(get, { count: FRAMES, setAside: make('window') });
  const loose = W.analyse(get, { count: FRAMES, setAside: make('frame') });
  const sa = now.setAside;
  const said = `old ${nums(old)} ${old.combined.verdict}, new ${nums(now)} ${now.combined.verdict}, set aside ${(100 * sa.setAsideShare).toFixed(0)}%`;
  if (c.want === 'aside') check(`${name}: set aside`, (c.mayAlreadyPass || fails(old)) && !fails(now) && (!sa.changedPx || sa.setAsideShare >= 0.9), said);
  // a zoom is allowed (condition 2) but is only PARTLY explained block by block (about 40 to 70% on this scene): what is not, counts. Asked here: never more than without the option, and not nothing
  else if (c.want === 'zoom') check(`${name}: partly set aside, never reading higher`, !fails(now) && sa.setAsideShare > 0.2 && now.combined.primary <= old.combined.primary, said);
  else if (c.want === 'four') check(`${name}: reads 4`, now.combined.primary === 4 && fails(now), said);
  else check(`${name}: counts and fails`, fails(old) && fails(now) && four(now.combined.primary), said);
  // the other reading of doubt: what must count still counts, what must be set aside is no worse
  const saidLoose = `new ${nums(loose)} ${loose.combined.verdict}, set aside ${(100 * loose.setAside.setAsideShare).toFixed(0)}%`;
  if (c.want === 'aside' || c.want === 'zoom') check(`${name} (doubt by frame): not failing`, !fails(loose) && loose.combined.primary <= old.combined.primary, saidLoose);
  else if (c.want === 'four') check(`${name} (doubt by frame): reads 4`, loose.combined.primary === 4 && fails(loose), saidLoose);
  else check(`${name} (doubt by frame): counts and fails`, fails(loose) && four(loose.combined.primary), saidLoose);
}

if (!only) {
  // red is never set aside: a saturated red block coming and going over a pan reads the same red both ways
  const red = (k) => (x, y) => (on4(k) && inBox(x, y, 150, 80, 160, 90) ? [230, 20, 20] : facade(x - PAN * k, y));
  const [old, get] = read(red);
  const now = W.analyse(get, { count: FRAMES, setAside: M.createSetAside });
  check('red is never set aside', old.red.flashes >= 3.5 && now.red.flashes === old.red.flashes, `red old ${old.red.flashes}, new ${now.red.flashes}`);
  const [plain, get2] = read(CASES['facade panning one way'].at);
  const again = W.analyse(get2, { count: FRAMES });
  check('without the option nothing changes: no set-aside report, the same reading twice', plain.setAside === undefined && JSON.stringify(again.combined) === JSON.stringify(plain.combined) && again.general.flashes === plain.general.flashes);
}
console.log(failed ? `motion set-aside self-test FAILED: ${failed} of ${ran}` : `motion set-aside self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
