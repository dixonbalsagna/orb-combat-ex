// Checks the Ground Toy with no browser:  node prototype/ground-toy/check.mjs [--shots <folder>] [--page <file>]
// It runs the toy's own drawing rules (the "engine" block of index.html) and reads the page's text.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');   // --page <file>: check another copy of the page (used to prove the check catches a broken one)
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'index.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README.md'), 'utf8');
const m = html.match(/<script id="engine">([\s\S]*?)<\/script>/);
if (!m) { console.log('FAIL the page has no engine block'); process.exit(1); }
const GT = new Function(m[1] + '\nreturn GT;')();

let fails = 0, rows = 0;
function ok(cond, what) { rows++; if (!cond) { fails++; console.log('FAIL ' + what); } }
const key = (c) => c[0] << 16 | c[1] << 8 | c[2];
const ON = { depth: 1, carve: 0, soft: 0 };
function scene(kind, blows) { const s = GT.newScene(kind); for (const b of blows) GT.addBlow(s, b[0], b[1], b[2], b[3] || 0); return s; }

// 1. the page: nothing loaded, nothing kept, nothing read about the machine
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
ok(html.includes('Made with AI assistance (Claude). A prototype for the team; not for a public page.'), 'the AI line is missing from the top of the page');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
ok(!/\r/.test(html), 'the page has CR line ends');
ok(!/opacity|globalAlpha|transition|animation:|blur\(/.test(html), 'the page fades, blurs or animates something in its styles');

// 2. the same every time; the numbers of the game's own table
ok(GT.hash3(1, 2, 3) === GT.hash3(1, 2, 3) && GT.hash3(1, 2, 3) !== GT.hash3(2, 1, 3), 'the hash is not a pure function of its three numbers');
const craters = JSON.parse(fs.readFileSync(path.join(here, '..', '..', 'data', 'biomes', 'craters.json'), 'utf8'));
for (const kind of GT.KINDS) {
  const k = GT.K[kind], row = craters.classes[k.row];
  ok(!!row, kind + ': no row "' + k.row + '" in data/biomes/craters.json');
  if (!row) continue;
  for (const f of ['radius', 'depth', 'rim', 'steep']) ok(row[f] === k.cls[f], kind + ': ' + f + ' is ' + k.cls[f] + ' in the toy and ' + row[f] + ' in the data');
  ok(row.cracks === k.style, kind + ': the crack style is "' + k.style + '" in the toy and "' + row.cracks + '" in the data');
}
ok(craters.tier.energy[0] === GT.RULES.blows[0].E && craters.tier.energy[2] === GT.RULES.blows[1].E && craters.tier.energy[3] === GT.RULES.blows[2].E, 'the three blows are not tiers 1, 3 and 4 of the data');

function small(s, view, t, opts, W = 240, H = 135) {
  const buf = new Uint8ClampedArray(W * H * 4);
  GT.render(s, GT.camera(view), buf, W, H, t, opts, 0, H, 1);
  return buf;
}
const MID = { tx: 0, tz: 0, dist: 1500, elev: 0.42, yaw: 0 };
const TURNED = { tx: 60, tz: -40, dist: 1300, elev: 0.6, yaw: 1.1 };

let grown = 0, widths = 0, seen = 0;
for (const kind of GT.KINDS) {
  const k = GT.K[kind];
  // 3. healthy ground: one flat tone with depth off; a pattern with it on; nothing cracked
  const bare = GT.newScene(kind);
  const off = small(bare, MID, 0, { depth: 0, carve: 0, soft: 0 }), on = small(bare, MID, 0, ON);
  const ground = (buf) => { const set = new Set(); for (let y = 70; y < 135; y++) for (let x = 0; x < 240; x++) { const o = (y * 240 + x) * 4; set.add(buf[o] << 16 | buf[o + 1] << 8 | buf[o + 2]); } return set.size; };
  ok(ground(off) === 1, kind + ': healthy ground with depth off is ' + ground(off) + ' tones, not 1');
  ok(ground(on) > 1, kind + ': healthy ground with depth on shows no pattern');
  let healthyCracks = 0;
  for (let i = 0; i < 400; i++) if (GT.sample(bare, (i % 20) * 37.3 - 300, Math.floor(i / 20) * 41.7 - 300, 5, ON).crack) healthyCracks++;
  ok(healthyCracks === 0, kind + ': healthy ground has cracks');

  const reachW = [];
  for (let b = 0; b < 3; b++) {
    const s = scene(kind, [[0, 0, b]]), mk = s.marks[0], rootE = Math.sqrt(GT.RULES.blows[b].E);
    const spec = k.spokes || k.rays;
    ok(mk.N === Math.round(spec.base + spec.perRootE * rootE), kind + ' blow ' + b + ': ' + mk.N + ' spokes, the rule gives ' + Math.round(spec.base + spec.perRootE * rootE));
    ok(Math.abs(mk.R - 160 * rootE * k.cls.radius) < 1e-9, kind + ' blow ' + b + ': the radius is not 160 x root(E) x the ground factor');
    // points round the blow, out to 2.6 radii
    const pts = [];
    for (let j = 0; j < 46; j++) for (let i = 0; i < 46; i++) pts.push([(i / 45 - 0.5) * 5.2 * mk.R + 0.37, (j / 45 - 0.5) * 5.2 * mk.R + 0.21]);
    const fat = 5.2 * mk.R / 45;   // read with lines widened to the spacing of the points, so none slips between them
    const times = [0.05, 0.12, 0.2, 0.3, 0.42, 0.55, 0.7, 0.9, 1.2, 1.6, 2.2, 3, 5, 99];
    let prev = null, never = 0, cracked = 0, wmax = 0, bins = new Array(12).fill(0), binsMid = new Array(12).fill(0);
    for (const t of times) {
      const now = pts.map((p) => GT.sample(s, p[0], p[1], t, ON, fat));
      // 4. a crack never goes away once it is there, and the bowl never refills: no fading, no popping back
      if (prev) for (let i = 0; i < pts.length; i++) {
        const rho = Math.hypot(pts[i][0], pts[i][1]) / mk.R;
        if (prev[i].crack && !now[i].crack && rho > 1.02) never++;
      }
      if (t === 0.42) now.forEach((q, i) => { if (q.crack) { const rho = Math.hypot(pts[i][0], pts[i][1]) / mk.R, a = Math.floor((Math.atan2(pts[i][1], pts[i][0]) + Math.PI) / (Math.PI * 2) * 12) % 12; if (rho > binsMid[a]) binsMid[a] = rho; } });
      if (t === 99) now.forEach((q, i) => { if (q.crack) { cracked++; if (q.width > wmax) wmax = q.width; const rho = Math.hypot(pts[i][0], pts[i][1]) / mk.R, a = Math.floor((Math.atan2(pts[i][1], pts[i][0]) + Math.PI) / (Math.PI * 2) * 12) % 12; if (rho > bins[a]) bins[a] = rho; } });
      prev = now; grown += pts.length;
    }
    ok(never === 0, kind + ' blow ' + b + ': ' + never + ' cracked points outside the bowl stopped being cracked later');
    if (kind === 'sand') ok(cracked === 0 || s.segs.length > 0 && cracked === 0, 'sand blow ' + b + ': sand cracked (' + cracked + ' points)');
    if (kind === 'soil' && b === 0) ok(cracked === 0, 'soil, light blow: it cracked, and the rule is turned earth only');
    if (k.style !== 'none') {
      ok(cracked > 20, kind + ' blow ' + b + ': hardly any cracks (' + cracked + ' points)');
      // 5. tips advance, each at its own pace: part-way through, the reach differs a lot from one direction to the next
      const live = binsMid.filter((v) => v > 0);
      const spread = live.length ? (Math.max(...live) - Math.min(...live)) / (live.reduce((a, v) => a + v, 0) / live.length) : 0;
      ok(live.length >= 6 && spread >= 0.15, kind + ' blow ' + b + ': part-way through, the cracks reach the same distance all round (spread ' + spread.toFixed(2) + '), which is a ring wiping outward');
      reachW.push([Math.max(...bins), wmax]); widths++;
    }
    // 6. the picture and the ground agree: the same place has the same colour from two cameras
    for (const view of [MID, TURNED]) {
      const W = 480, H = 270, cam = GT.camera(view), buf = new Uint8ClampedArray(W * H * 4);
      const LOOK = kind === 'sand' ? { depth: 0, carve: 0, soft: 0 } : ON;   // sand's ripples give way to patches far off, by rule
      GT.render(s, cam, buf, W, H, 99, LOOK, 0, H, 1);
      let same = 0, n = 0;
      for (let i = 0; i < pts.length; i += 7) {
        const p = pts[i], q = GT.sample(s, p[0], p[1], 99, LOOK);
        if (q.crack || q.lip || q.seam || q.height !== 0) continue;   // lines get a least width on screen; the bowl hides ground behind its rim
        const pr = GT.project(cam, p[0], 0, p[1], W, H);
        if (!pr || pr[0] < 2 || pr[0] > W - 3 || pr[1] < 2 || pr[1] > H - 3) continue;
        const o = (Math.floor(pr[1]) * W + Math.floor(pr[0])) * 4;
        n++; if (Math.abs(buf[o] - q.colour[0]) <= 1 && Math.abs(buf[o + 1] - q.colour[1]) <= 1 && Math.abs(buf[o + 2] - q.colour[2]) <= 1) same++;
      }
      seen += n;
      ok(n > 40 && same / n > 0.8, kind + ' blow ' + b + ': only ' + same + ' of ' + n + ' places have the ground\'s own colour in the picture (the marks are not fixed to the ground)');
    }
    // 7. flat colour: a whole picture holds a short list of tones, at every moment of the growth
    for (const t of [0.3, 99]) {
      const buf = small(s, MID, t, ON, 320, 180), set = new Set();
      for (let o = 0; o < buf.length; o += 4) set.add(buf[o] << 16 | buf[o + 1] << 8 | buf[o + 2]);
      ok(set.size <= 150, kind + ' blow ' + b + ' at ' + t + ' s: ' + set.size + ' different colours in one picture (it should be flat tones)');
    }
    // 8. faults: none from a light blow, more from a bigger one, and kept
    const faults = s.segs.filter((g) => g.level === 0).length;
    ok(b === 0 ? s.segs.length === 0 : faults > 0, kind + ' blow ' + b + ': ' + faults + ' fault pieces');
    if (b > 0 && kind !== 'sand') {
      const mids = s.segs.filter((g) => g.level === 0).map((g) => [(g.ax + g.bx) / 2, (g.az + g.bz) / 2]);
      const before = mids.filter((p) => GT.sample(s, p[0], p[1], 99, ON).crack).length;
      for (let i = 0; i < 20; i++) GT.addBlow(s, 6000 + i * 700, 5000, 0, 0);
      const after = mids.filter((p) => GT.sample(s, p[0], p[1], 99, ON).crack).length;
      ok(before === mids.length && after === mids.length, kind + ' blow ' + b + ': a fault lost pieces after twenty more blows (' + before + ', ' + after + ' of ' + mids.length + ')');
    }
  }
  if (reachW.length === 3) {
    ok(reachW[0][0] < reachW[2][0] * 1.05, kind + ': a light blow cracks as far (in radii) as the biggest');
    ok(reachW[0][1] < reachW[1][1] && reachW[1][1] < reachW[2][1], kind + ': the widest crack does not grow with the blow (' + reachW.map((r) => r[1].toFixed(1)).join(', ') + ')');
  }
  // 9. the carved look changes the shape near the blow and nothing far away
  const sc = scene(kind, [[0, 0, 2]]), R = sc.marks[0].R;
  let moved = 0, far = 0;
  for (let i = 0; i < 300; i++) {
    const a = i * 0.7, rr = R * (0.95 + (i % 10) * 0.05), x = Math.cos(a) * rr, z = Math.sin(a) * rr;
    if (Math.abs(GT.height(sc, x, z, 99, 1) - GT.bowls(sc, x, z, 99)) > 0.5) moved++;
    const fx = Math.cos(a) * R * 14, fz = Math.sin(a) * R * 14;
    if (GT.height(sc, fx, fz, 99, 1) !== 0) far++;
  }
  ok(kind === 'sand' ? true : moved > 20, kind + ': the carved look moves nothing near the rim');
  ok(far === 0, kind + ': the carved look moves ground far from any blow');
  // 10. the rules page carries this ground's rules, word for word
  for (const line of GT.describe(kind)) ok(readme.includes(line), kind + ': README.md lacks the rule "' + line.slice(0, 60) + '..."');
}

// 11. wreckage that overlaps is one shape; craters near each other are linked; far ones are not
{
  const R = 160 * Math.sqrt(4.3), FLAT = { depth: 0, carve: 0, soft: 0 };
  const near = scene('soil', [[-R * 1.25, 0, 1], [R * 1.25, 0, 1]]), apart = scene('soil', [[-R * 3, 0, 1], [R * 3, 0, 1]]), one = scene('soil', [[-R * 1.25, 0, 1]]);
  const tone = (s, x, z) => key(GT.sample(s, x, z, 99, FLAT).colour);
  const family = new Set();
  for (const c of [GT.K.soil.c_bare, GT.K.soil.c_lump]) for (const f of GT.RULES.facet) family.add(key(c.map((v) => Math.round(v * f))));
  const turned = (s) => [-40, -20, 0, 20, 40].filter((z) => family.has(tone(s, 0, z))).length;
  ok(turned(near) === 5, 'soil: two fields of turned earth near each other do not join in the middle (' + turned(near) + ' of 5 places turned)');
  ok(turned(one) === 0, 'soil: one field alone already reaches the place where two are meant to join');
  ok(turned(apart) === 0, 'soil: turned earth appears between two blows far apart');
  ok(near.segs.some((g) => g.level === 2), 'two craters near each other have no rift linking them');
  ok(!apart.segs.some((g) => g.level === 2), 'two craters far apart are linked');
  const chase = scene('paving', [[-1100, 200, 1, 0], [-420, 60, 1, 0.45], [300, 120, 1, 0.9], [1000, -40, 1, 1.35]]);
  ok(chase.segs.filter((g) => g.level === 2).length >= 6, 'a chase of four craters is not linked into a rift');
}
// 12. the same picture twice
{
  const s = scene('rock', [[0, 0, 2]]), a = small(s, MID, 0.6, ON), b = small(scene('rock', [[0, 0, 2]]), MID, 0.6, ON);
  let diff = 0; for (let i = 0; i < a.length; i++) if (a[i] !== b[i]) diff++;
  ok(diff === 0, 'the same scene drew two different pictures');
}

// --shots <folder>: a picture of each ground, for a look without a browser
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
  const THREE = [[-900, 300, 0], [-150, 300, 1], [900, 500, 2]], WIDE = { tx: 0, tz: 300, dist: 2600, elev: 0.3, yaw: 0 };
  for (const kind of GT.KINDS) {
    for (const [name, blows, view, t, opts] of [
      ['three-strengths', THREE, WIDE, 99, ON], ['biggest', [[0, 0, 2]], MID, 99, ON], ['biggest-growing', [[0, 0, 2]], MID, 0.45, ON],
      ['biggest-carved', [[0, 0, 2]], MID, 99, { depth: 1, carve: 1, soft: 0 }], ['strong-no-depth', [[0, 0, 1]], MID, 99, { depth: 0, carve: 0, soft: 0 }]]) {
      const W = 960, H = 540, buf = new Uint8ClampedArray(W * H * 4);
      GT.render(scene(kind, blows), GT.camera(view), buf, W, H, t, opts, 0, H, 1);
      fs.writeFileSync(path.join(dir, kind + '-' + name + '.png'), png(buf, W, H));
    }
  }
  console.log('pictures written to ' + dir);
}

console.log(fails ? fails + ' of ' + rows + ' checks FAILED' : 'all ' + rows + ' checks passed');
console.log('five grounds, three blows each: ' + grown + ' readings of the ground over time, ' + seen + ' places compared between the ground and two pictures of it, ' + widths + ' crack widths measured');
process.exit(fails ? 1 : 0);
