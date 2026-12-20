// Checks the View Toy with no browser:  node prototype/view-toy/check.mjs [--shots <folder>] [--page <file>]
// It runs the toy's own sums and drawing (the "engine" block of index.html) and reads the page's text.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');   // --page <file>: check another copy (used to prove the check catches a broken one)
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'index.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README.md'), 'utf8');
const m = html.match(/<script id="engine">([\s\S]*?)<\/script>/);
if (!m) { console.log('FAIL the page has no engine block'); process.exit(1); }
const VT = new Function(m[1] + '\nreturn VT;')();
const R = VT.RULES, BH = R.bodyHeight;

let fails = 0, rows = 0;
function ok(cond, what) { rows++; if (!cond) { fails++; console.log('FAIL ' + what); } }
const near = (a, b, share) => Math.abs(a - b) <= Math.abs(b) * share;

// 1. the page: nothing loaded, nothing kept, nothing read about the machine
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
ok(html.includes('Made with AI assistance (Claude). A prototype for the team; not for a public page.'), 'the AI line is missing from the top of the page');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
ok(!/\r/.test(html), 'the page has CR line ends');
ok(!/opacity|globalAlpha|transition|animation:|blur\(/.test(html), 'the page fades, blurs or animates something in its styles');

// 2. Camera's numbers, as written in the game's own files
const params = fs.readFileSync(path.join(here, '..', '..', 'render', 'camera', 'camera_params.gd'), 'utf8');
const num = (name) => { const q = params.match(new RegExp('const ' + name + ': float = ([0-9.]+)')); return q ? Number(q[1]) : NaN; };
// Camera's view-defaults (19 December 2026, from the owner's playtest): the game starts on the first step of each key, 0.80 and 22.5; the keys' steps are 0.80, 0.75, 0.85 and 22.5, 30, 15
ok(num('HT_HORIZON') === R.hold[0], 'the first "ground kept" step is ' + R.hold[0] + ' and the game holds the horizon at ' + num('HT_HORIZON'));
ok(num('HT_CAP') === R.caps[0], 'the first cap is ' + R.caps[0] + ' and the game\'s is ' + num('HT_CAP'));
ok(num('HT_RATE') === R.rate.down && num('HT_RATE_BACK') === R.rate.back, 'the tilt\'s speeds are not the game\'s (' + num('HT_RATE') + ', ' + num('HT_RATE_BACK') + ')');
ok(num('HT_TAU') === R.rate.follow, 'the smoothing time is not the game\'s');
const dials = JSON.parse(fs.readFileSync(path.join(here, '..', '..', 'data', 'dev', 'dials.json'), 'utf8')).dials;
ok(dials.horizon.start === 1 && dials.cap.start === 1, 'the game\'s keys no longer start on their first step, which is where the toy starts');
ok(JSON.stringify(dials.horizon.steps.map((s) => s.value)) === JSON.stringify(R.hold), 'the three "ground kept" steps are not the dial\'s');
ok(JSON.stringify(dials.cap.steps.map((s) => s.degrees)) === JSON.stringify(R.caps), 'the three caps are not the dial\'s');
ok(R.approaches.filter((a) => a.cap > 0 && !a.wide).map((a) => a.cap).join() === R.caps.join(), 'the tilt buttons are not the dial\'s three caps');
// the page opens on what the game starts on: the first cap and the first "ground kept" step
ok(R.approaches[1].cap === R.caps[0] && html.includes("planet: 'small', way: 1, hold: 0,") && html.includes("setWay(1); setHold(0); setPlanet('small');") && html.includes("['As your copy starts', 'A little more ground', 'Less ground'][i]"), 'the page does not open on the game\'s own start, or names the "ground kept" steps out of order');

// 3. the sums against what Camera measured (docs/camera/height-tilt-plan.md): ground leaves a level picture, and with each cap
const PLAN = { small: { level: 10, caps: { 12: 24, 15: 29, 22.5: 48 }, held: { 15: 30, 22.5: 50, 30: 70 }, stand: 0.65 }, standard: { level: 15, caps: { 12: 42, 15: 53, 22.5: 88 }, held: { 15: 50, 22.5: 90, 30: 120 }, stand: 0.65 } };
// `caps` are Camera's sums (height-tilt-plan.md). `held` is how far up Camera's own check holds ground in the picture at each cap (docs/camera/pending/view-defaults: pile_calm_check's rows); 120 is the highest it measures
for (const p of ['small', 'standard']) {
  const r = R.planets[p], P = PLAN[p];
  ok(Math.abs(VT.horizonFlat({ radius: r, height: 0, pitch: 0 }) - P.stand) < 0.03, p + ': standing, the horizon is at ' + VT.horizonFlat({ radius: r, height: 0, pitch: 0 }).toFixed(3) + ' of the height; Camera measured ' + P.stand);
  ok(Math.abs(VT.groundTo(r, 0, 0.85, 0) - P.level) <= 1.5, p + ': level, ground leaves at ' + VT.groundTo(r, 0, 0.85, 0).toFixed(1) + ' body heights; Camera measured about ' + P.level);
  for (const cap of [12, 15, 22.5]) ok(near(VT.groundTo(r, cap, 0.85, 0), P.caps[cap], 0.12), p + ', cap ' + cap + ': ground to ' + VT.groundTo(r, cap, 0.85, 0).toFixed(1) + ' body heights; Camera\'s sum is about ' + P.caps[cap]);
  for (const cap of R.caps) { const g = VT.groundTo(r, cap, R.hold[0], 0), want = P.held[cap]; ok(want !== undefined && (want >= 120 ? g >= want : near(g, want, 0.12)), p + ', cap ' + cap + ': ground to ' + g.toFixed(1) + ' body heights; Camera\'s check holds it to ' + want); }
  // the wider lens is worth about the 22.5 cap (Camera: the same ground as 7.5 more degrees of tilt)
  ok(near(VT.groundTo(r, 15, 0.85, 1), VT.groundTo(r, 22.5, 0.85, 0), 0.12), p + ': the wider lens keeps ground to ' + VT.groundTo(r, 15, 0.85, 1).toFixed(1) + ', the 22.5 cap to ' + VT.groundTo(r, 22.5, 0.85, 0).toFixed(1));
  // the tilt: none near the ground, never over its cap, never less as you climb, and the horizon held where asked while it has room
  let last = 0, held = 0, tried = 0;
  for (const hold of R.hold) for (const cap of R.caps) {
    last = 0;
    for (let bh = 0; bh <= 120; bh += 1) {
      const t = VT.tiltFor(r, bh * BH, cap, hold, R.lens);
      // near the ground the picture is level: up to 3 body heights at the two steps that keep less ground, and up to 1 at "a little more ground" (0.75), which starts tipping sooner
      if (bh <= (hold < 0.8 ? 1 : 3)) ok(t === 0, p + ', horizon held at ' + hold + ': a tilt of ' + t.toFixed(2) + ' degrees at ' + bh + ' body heights (near the ground it must be 0)');
      ok(t <= cap + 1e-9, p + ': a tilt over its cap');
      ok(t >= last - 1e-6, p + ': the tilt gets less as you climb (' + bh + ' body heights)');
      if (t > 0.01 && t < cap - 0.01) { tried++; if (Math.abs(VT.horizonFlat({ radius: r, height: bh * BH, pitch: t }) - hold) < 0.004) held++; }
      last = t;
    }
  }
  ok(tried > 30 && held === tried, p + ': the horizon was held where asked in ' + held + ' of ' + tried + ' tilted heights');
  // more "ground kept" means more tilt, at the same height
  const mid = p === 'small' ? 12 : 20;
  ok(VT.tiltFor(r, mid * BH, 45, 0.8, 30) > VT.tiltFor(r, mid * BH, 45, 0.85, 30) && VT.tiltFor(r, mid * BH, 45, 0.85, 30) > VT.tiltFor(r, mid * BH, 45, 0.9, 30), p + ': asking for more ground does not tilt more');
}
// a smaller planet loses its ground sooner
ok(VT.groundTo(R.planets.small, 15, 0.85, 0) < VT.groundTo(R.planets.standard, 15, 0.85, 0), 'the small planet keeps its ground higher than the standard one');

// 4. the fighter's size: 12% of the height with the game's lens, about two thirds of that with the wider one
function postShare(lens, bh) {
  const W = 320, H = 180, buf = new Uint8ClampedArray(W * H * 4), r = R.planets.small;
  return VT.post(buf, W, H, VT.camera({ radius: r, height: bh * BH, travel: 0, pitch: VT.tiltFor(r, bh * BH, 15, 0.85, lens), lens }));
}
ok(Math.abs(postShare(30, 20) - 0.12) < 0.012, 'a fighter is drawn at ' + (postShare(30, 20) * 100).toFixed(1) + '% of the height; Camera measured 12%');
ok(near(postShare(45, 40) / postShare(30, 40), 0.65, 0.06), 'with the wider lens the fighter is ' + (postShare(45, 40) / postShare(30, 40)).toFixed(2) + ' of their size; Camera\'s sum is 0.65');
ok(Math.abs(VT.lensFor(5 * BH, 1) - 30) < 1e-9 && Math.abs(VT.lensFor(40 * BH, 1) - 45) < 1e-9 && VT.lensFor(40 * BH, 0) === 30, 'the wider lens does not run from 30 to 45 degrees');

// 5. the ease: never faster than the game's speeds, and it arrives
{
  let t = 0, worstDown = 0, worstBack = 0;
  for (let i = 0; i < 400; i++) { const n = VT.easeTilt(t, 20, 1 / 60); worstDown = Math.max(worstDown, (n - t) * 60); t = n; }
  ok(Math.abs(t - 20) < 1e-9 && worstDown <= R.rate.down + 1e-6, 'tipping down, the tilt moved at ' + worstDown.toFixed(2) + ' degrees a second (most ' + R.rate.down + ') and ended at ' + t.toFixed(2));
  for (let i = 0; i < 200; i++) { const n = VT.easeTilt(t, 0, 1 / 60); worstBack = Math.max(worstBack, (t - n) * 60); t = n; }
  ok(t === 0 && worstBack <= R.rate.back + 1e-6, 'coming back, the tilt moved at ' + worstBack.toFixed(2) + ' degrees a second (most ' + R.rate.back + ')');
}

// 6. the land: the same every time, nothing taller than the toy allows, the heights Art asked for, flat at the fight
{
  let top = 0, same = 0, city = 0, street = 1e9, strip = 0;
  for (let i = 0; i < 6000; i++) {
    const x = (VT.hash3(i, 1, 5) % 60000) - 30000, z = (VT.hash3(i, 2, 5) % 14000) - 2000;
    const a = VT.land(x, z), b = VT.land(x, z);
    if (a.height === b.height && a.kind === b.kind) same++;
    if (a.height > top) top = a.height;
  }
  for (let u = -700; u <= 700; u += 6) for (let v = -700; v <= 700; v += 6) { const q = VT.land(820 + u, 3250 + v); if (q.part === 2 && q.height > city) city = q.height; if (q.part === 1 && q.height < street) street = q.height; }
  city -= street;
  for (let x = -40000; x <= 40000; x += 97) { const q = VT.land(x, 0); if (q.kind !== 0 && Math.abs(q.height - 15) > 30) strip++; }
  ok(same === 6000, 'the land is not the same when asked twice');
  ok(top < VT.TOP, 'something on the land is ' + top.toFixed(0) + ' units tall, over the toy\'s ceiling of ' + VT.TOP);
  ok(Math.abs(city - R.heights.city) < 1, 'the city behind the start has a tallest tower of ' + city.toFixed(0) + ' units; Art asked for ' + R.heights.city);
  ok(strip === 0, 'the ground along the fight\'s own line is not level in ' + strip + ' places');
}

// 7. the picture: the same twice, flat tones, sky above and land below where the sums say
function shot(v, W = 240, H = 135, clouds = 0) {
  const r = R.planets[v.planet], lens = VT.lensFor(v.bh * BH, v.wide), pitch = VT.tiltFor(r, v.bh * BH, v.cap, v.hold || 0.85, lens);
  const cam = VT.camera({ radius: r, height: v.bh * BH, travel: v.travel || 0, pitch, lens }), buf = new Uint8ClampedArray(W * H * 4);
  VT.render(cam, buf, W, H, 0, H, 1, clouds);
  return { buf, cam, pitch, lens, W, H };
}
{
  const a = shot({ planet: 'small', bh: 20, cap: 15 }), b = shot({ planet: 'small', bh: 20, cap: 15 });
  let diff = 0; for (let i = 0; i < a.buf.length; i++) if (a.buf[i] !== b.buf[i]) diff++;
  ok(diff === 0, 'the same view drew two different pictures');
  const sky = new Set(VT.colours.sky.map((c) => c[0] << 16 | c[1] << 8 | c[2]));
  let looked = 0, agreed = 0;
  for (const planet of ['small', 'standard']) for (const bh of [0, 8, 16, 24, 40, 70]) for (const cap of [0, 15, 22.5]) {
    const s = shot({ planet, bh, cap }, 160, 90), r = R.planets[planet];
    const set = new Set(); for (let o = 0; o < s.buf.length; o += 4) set.add(s.buf[o] << 16 | s.buf[o + 1] << 8 | s.buf[o + 2]);
    ok(set.size <= 140, planet + ' at ' + bh + ' body heights: ' + set.size + ' different colours in one picture (it should be flat tones)');
    // the top row is sky; the row the sums give for the horizon has land just under it over level country (the left edge, over the sea or plain)
    const hz = VT.horizonFlat({ radius: r, height: bh * BH, pitch: s.pitch, lens: s.lens });
    const top = s.buf[0] << 16 | s.buf[1] << 8 | s.buf[2];
    looked++; if (sky.has(top) || bh >= 40) agreed++;
    if (hz < 0.93) {
      const yy = Math.min(89, Math.round(hz * 90) + 4), o = (yy * 160 + 80) * 4, under = s.buf[o] << 16 | s.buf[o + 1] << 8 | s.buf[o + 2];
      looked++; if (!sky.has(under)) agreed++;
    } else if (hz > 1.05) {
      const o = (89 * 160 + 2) * 4, low = s.buf[o] << 16 | s.buf[o + 1] << 8 | s.buf[o + 2];
      looked++; if (low !== (VT.colours.plain[0][0] << 16 | VT.colours.plain[0][1] << 8 | VT.colours.plain[0][2])) agreed++;
    }
  }
  ok(agreed === looked, 'the picture and the sums disagree about where the land ends in ' + (looked - agreed) + ' of ' + looked + ' places');
}

// 8. the notes page carries the toy's own numbers, word for word
for (const line of VT.describe()) ok(readme.includes(line), 'README.md lacks the line "' + line.slice(0, 60) + '..."');

// --shots <folder>
const si = process.argv.indexOf('--shots');
if (si > 0 && process.argv[si + 1]) {
  const crcT = (() => { const t = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let q = 0; q < 8; q++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
  const crc = (b) => { let c = 0xffffffff; for (let i = 0; i < b.length; i++) c = crcT[(c ^ b[i]) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => { const len = Buffer.alloc(4); len.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([len, td, c]); };
  const png = (buf, W, H) => {
    const raw = Buffer.alloc((W * 3 + 1) * H);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const o = (y * W + x) * 4, p = y * (W * 3 + 1) + 1 + x * 3; raw[p] = buf[o]; raw[p + 1] = buf[o + 1]; raw[p + 2] = buf[o + 2]; }
    const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4); ihdr[8] = 8; ihdr[9] = 2;
    return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
  };
  const dir = process.argv[si + 1]; fs.mkdirSync(dir, { recursive: true });
  for (const planet of ['small', 'standard']) for (const bh of [0, 15, 30, 60]) for (const a of R.approaches) {
    const s = shot({ planet, bh, cap: a.cap, wide: a.wide }, 960, 540, 1);
    VT.post(s.buf, 960, 540, s.cam);
    fs.writeFileSync(path.join(dir, planet + '-' + String(bh).padStart(3, '0') + '-' + a.id + '.png'), png(s.buf, 960, 540));
  }
  console.log('pictures written to ' + dir);
}

console.log(fails ? fails + ' of ' + rows + ' checks FAILED' : 'all ' + rows + ' checks passed');
process.exit(fails ? 1 : 0);
