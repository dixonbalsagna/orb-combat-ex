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
function scene(kind, blows) { const s = GT.newScene(kind); for (const b of blows) GT.addBlow(s, b[0], b[1], b[2], b[3] || 0, b[4], b[5]); return s; }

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
    const TM = 1 / GT.RULES.grow.tipSpeed;   // a moment part-way through the growth, whatever speed the tips are set to
    const times = [0.05, 0.12, 0.2, 0.3, TM, 0.55, 0.7, 0.9, 1.2, 1.6, 2.2, 3, 5, 99].sort((a, b) => a - b);
    let prev = null, never = 0, cracked = 0, wmax = 0, bins = new Array(12).fill(0), binsMid = new Array(12).fill(0);
    for (const t of times) {
      const now = pts.map((p) => GT.sample(s, p[0], p[1], t, ON, fat));
      // 4. a crack never goes away once it is there, and the bowl never refills: no fading, no popping back
      if (prev) for (let i = 0; i < pts.length; i++) {
        const rho = Math.hypot(pts[i][0], pts[i][1]) / mk.R;
        if (prev[i].crack && !now[i].crack && rho > 1.02) never++;
      }
      if (t === TM) now.forEach((q, i) => { if (q.crack) { const rho = Math.hypot(pts[i][0], pts[i][1]) / mk.R, a = Math.floor((Math.atan2(pts[i][1], pts[i][0]) + Math.PI) / (Math.PI * 2) * 12) % 12; if (rho > binsMid[a]) binsMid[a] = rho; } });
      if (t === 99) now.forEach((q, i) => { if (q.crack) { cracked++; if (q.width > wmax) wmax = q.width; const rho = Math.hypot(pts[i][0], pts[i][1]) / mk.R, a = Math.floor((Math.atan2(pts[i][1], pts[i][0]) + Math.PI) / (Math.PI * 2) * 12) % 12; if (rho > bins[a]) bins[a] = rho; } });
      prev = now; grown += pts.length;
    }
    ok(never === 0, kind + ' blow ' + b + ': ' + never + ' cracked points outside the bowl stopped being cracked later');
    if (kind === 'sand') ok(cracked === 0 || s.segs.length > 0 && cracked === 0, 'sand blow ' + b + ': sand cracked (' + cracked + ' points)');
    if (kind === 'soil' && b === 0) ok(cracked === 0, 'soil, light blow: it cracked, and the rule is turned earth only');
    if (k.spokes) {   // the three grounds that crack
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
// 11a. a blow inside an older crater digs down from that crater's surface (Orb, 18 December): the old crater is the ground now
for (const kind of GT.KINDS) {
  for (const [bigB, smallB, off] of [[2, 0, 0.3], [2, 0, 0.6], [2, 1, 0.2], [1, 0, 0.5]]) {
    const big = scene(kind, [[0, 0, bigB]]), R = big.marks[0].R, x0 = R * off, z0 = R * 0.1;
    const both = scene(kind, [[0, 0, bigB, 0], [x0, z0, smallB, 1]]), m = both.marks[1];   // the second blow lands a second after the first
    const tag = kind + ', a ' + GT.RULES.blows[smallB].name.toLowerCase() + ' blow inside a ' + GT.RULES.blows[bigB].name.toLowerCase() + ' crater: ';
    const before = GT.bowls(big, x0, z0, 99), after = GT.bowls(both, x0, z0, 99);
    ok(Math.abs(after - (before - m.D)) < 1e-6, tag + 'its middle is at ' + after.toFixed(1) + '; the old crater was ' + before.toFixed(1) + ' there and the new bowl is ' + m.D.toFixed(1) + ' deep, so it should be ' + (before - m.D).toFixed(1));
    let lifted = 0, worst = 0;
    for (let a = 0; a < 72; a++) for (let q = 0; q <= 12; q++) {
      const r = m.R * 0.68 * q / 12, x = x0 + Math.cos(a / 72 * 6.2832) * r, z = z0 + Math.sin(a / 72 * 6.2832) * r;
      for (const t of [1.03, 1.08, 1.15, 1.3, 99]) { const d = GT.bowls(both, x, z, t) - GT.bowls(big, x, z, 99); if (d > 1e-6) { lifted++; if (d > worst) worst = d; } }
    }
    ok(lifted === 0, tag + 'the ground inside it was lifted in ' + lifted + ' readings (by up to ' + worst.toFixed(1) + ' units) before or after the bowl formed');
    const q = GT.sample(both, x0, z0, 99, ON);
    ok(q.height === after && q.colour.join() === GT.K[kind].c_floor.map(Math.round).join() || kind === 'ice' && smallB === 2 || Math.abs(q.colour[0] - GT.K[kind].c_floor[0]) < 30, tag + 'its middle is not drawn as a floor');
  }
}
ok(GT.RULES.speeds.includes(GT.RULES.grow.tipSpeed), 'the cracks\' speed is not one of the three the page offers');

// 11b. a slide: the trench a knocked-back body ploughs
let slideReads = 0, powerReads = 0;
for (const kind of GT.KINDS) {
  const k = GT.K[kind], SL = GT.RULES.slide;
  for (let b = 0; b < 3; b++) {
    const s = scene(kind, [[0, 0, b, 0, 'slide', 0]]), sl = s.slides[0], rootE = Math.sqrt(GT.RULES.blows[b].E), tag = kind + ' slide ' + b + ': ';
    ok(Math.abs(sl.hw - (56 + 24 * rootE)) < 1e-9 && sl.len === SL.len[b] && sl.depth === SL.depth[b], tag + 'its half-width, length or depth is not the rule\'s');
    ok(Math.abs(GT.bowls(s, sl.len / 2, 0, 99) + sl.depth) < 1e-6, tag + 'the trench is ' + (-GT.bowls(s, sl.len / 2, 0, 99)).toFixed(1) + ' deep at its middle, not ' + sl.depth);
    ok(GT.bowls(s, sl.len / 2, sl.hw * 5, 99) === 0 && GT.bowls(s, sl.len + sl.hw * 4, 0, 99) === 0 && GT.bowls(s, -sl.hw * 4, 0, 99) === 0, tag + 'the ground is moved away from the trench');
    // the body ploughs it: part-way through, the far end is untouched and the near end is dug; nothing ever fills back in
    ok(GT.bowls(s, sl.len * 0.95, 0, sl.T / 2) === 0 && GT.bowls(s, sl.len * 0.3, 0, sl.T / 2) < -1, tag + 'half-way through, the trench is not half ploughed');
    let refill = 0;   // the heap ahead of the body may lift a place before it is dug; once dug it stays dug
    for (let i = 1; i < 20; i++) { let last = 0; for (let t = 0.05; t <= sl.T + 0.4; t += 0.05) { const h = GT.bowls(s, sl.len * i / 20, 0, t); if (last < -1 && h > last + 1e-9) refill++; last = Math.min(last, h); } }
    ok(refill === 0, tag + 'the trench got shallower again in ' + refill + ' readings');
    ok(s.segs.every((g) => g.level === 3 || g.level === 4), tag + 'a slide threw a fault or a link');
    ok(sl.fan === SL.fan[b] && sl.spurs <= 2 * Math.floor(sl.len / SL.spurStep) && (b === 0 || sl.spurs > 0), tag + sl.spurs + ' spurs and a fan of ' + sl.fan);
    ok(s.segs.every((g) => g.t0 >= 0 && g.t0 <= sl.T + SL.spurGrow), tag + 'a mark beside the trench starts before the slide or long after it');
    // read the ground beside the trench over time
    const pts = [], fat = sl.hw * 0.12;
    for (let j = 0; j < 40; j++) for (let i = 0; i < 70; i++) pts.push([-sl.hw * 3 + (sl.len + sl.hw * 7) * i / 69 + 0.31, (j / 39 - 0.5) * sl.hw * 8 + 0.17]);
    const thrown = new Set([k.c_thrown, k.c_ray].filter(Boolean).map((c) => c[0] << 16 | c[1] << 8 | c[2]));
    let prev = null, gone = 0, cracked = 0, early = 0, lateEnd = 0, wedges = 0, wedgesAtStart = 0;
    for (const t of [0.02, sl.T * 0.25, sl.T * 0.5, sl.T * 0.75, sl.T, sl.T + 0.3, 99]) {
      const now = pts.map((p) => GT.sample(s, p[0], p[1], t, ON, fat));
      slideReads += pts.length;
      if (prev) now.forEach((q, i) => { if (prev[i].crack && !q.crack && q.height > -1) gone++; });
      now.forEach((q, i) => {
        if (t === sl.T * 0.5 && q.crack && pts[i][0] > GT.slideFront(sl, t) + sl.hw * 3.2) early++;
        if (t === 99 && q.crack) { cracked++; if (pts[i][0] > sl.len * 0.8) lateEnd++; }
        const c = q.colour[0] << 16 | q.colour[1] << 8 | q.colour[2];
        if (thrown.has(c)) { if (t === 99) wedges++; if (t === 0.02) wedgesAtStart++; }
      });
      prev = now;
    }
    ok(gone === 0, tag + gone + ' cracked points beside the trench stopped being cracked');
    if (k.slideRule.cracks) {
      ok(cracked > 30 && lateEnd > 0, tag + 'hardly any cracks beside the trench (' + cracked + ', ' + lateEnd + ' near its end)');
      ok(early === 0, tag + early + ' cracks ran ahead of the body');
    } else {
      ok(cracked === 0, tag + 'this ground cracked beside a slide (' + cracked + ' points); it should throw ' + (kind === 'sand' ? 'sand' : 'earth'));
      ok(wedges > 10 && wedgesAtStart === 0, tag + wedges + ' points of thrown ' + (kind === 'sand' ? 'sand' : 'earth') + ' (' + wedgesAtStart + ' before the body moved)');
    }
    if (kind === 'paving') {
      let tipped = 0;
      for (let i = 0; i < 200; i++) { const x = sl.len * (0.1 + 0.8 * (i % 20) / 19), z = sl.hw * (1.15 + 0.4 * Math.floor(i / 20) / 9) * (i % 2 ? 1 : -1); if (Math.abs(GT.height(s, x, z, 99, 1) - GT.bowls(s, x, z, 99)) > 0.5) tipped++; }
      ok(tipped > (b === 0 ? 0 : 10), tag + 'no slab beside the trench tipped (' + tipped + ' of 200 places moved)');
    }
  }
  // 11c. a power-up: cracks spreading where a fighter stands
  const PW = GT.RULES.power;
  for (let b = 0; b < 3; b++) {
    const s = scene(kind, [[0, 0, b, 0, 'power']]), m = s.marks[0], tag = kind + ' power-up ' + b + ': ';
    const blowDeep = GT.RULES.depthShare * m.R * k.cls.depth;
    ok(Math.abs(-GT.bowls(s, 0, 0, 99) - blowDeep * PW.dish) < 1e-6, tag + 'the dish is ' + (-GT.bowls(s, 0, 0, 99)).toFixed(1) + ' deep; a blow\'s bowl would be ' + blowDeep.toFixed(1) + ' and the rule is ' + PW.dish * 100 + '% of it');
    ok(-GT.bowls(s, 0, 0, 99) < 75 / 4, tag + 'the dish is ' + (-GT.bowls(s, 0, 0, 99)).toFixed(1) + ' units deep, over a quarter of a fighter\'s height: the fighter is left standing in a hole');
    ok(s.segs.length === 0, tag + 'a power-up threw a fault or a link');
    const lines = 24, radii = 48, fat = m.R * 0.06, reachAt = [], final = [];
    let cracksEver = 0, shrank = 0, lastReach = 0;
    for (let t = 0.03; t <= m.reach / PW.step * PW.every + 1.2; t += 0.035) {
      let far = 0, any = 0;
      for (let a = 0; a < lines; a++) for (let q = 1; q <= radii; q++) {
        const rho = (m.reach + 0.5) * q / radii, th = a / lines * Math.PI * 2 + 0.07;
        if (GT.sample(s, Math.cos(th) * rho * m.R, Math.sin(th) * rho * m.R, t, ON, fat).crack) { any++; if (rho > far) far = rho; }
      }
      powerReads += lines * radii;
      if (far < lastReach - 1e-9) shrank++;
      lastReach = Math.max(lastReach, far); reachAt.push(far); cracksEver = Math.max(cracksEver, any);
    }
    ok(shrank === 0, tag + 'the web drew back ' + shrank + ' times');
    if (kind === 'sand') {
      ok(cracksEver === 0, tag + 'sand cracked under a power-up');
      // the ripples are pressed into rings: all the way round at one distance, the sand is one tone
      let tones = new Set();
      for (let a = 0; a < 80; a++) { const th = a / 80 * Math.PI * 2, c = GT.sample(s, Math.cos(th) * m.R * 0.8, Math.sin(th) * m.R * 0.8, 99, ON).colour; tones.add(c[0] << 16 | c[1] << 8 | c[2]); }
      ok(tones.size === 1, tag + 'round a circle inside the web the sand shows ' + tones.size + ' tones, so the ripples are not rings');
    } else {
      ok(cracksEver > 20, tag + 'hardly any cracks (' + cracksEver + ')');
      // pulses: the reach climbs in steps and waits between them
      let waits = 0, run = 1;
      for (let i = 1; i < reachAt.length; i++) {
        if (Math.abs(reachAt[i] - reachAt[i - 1]) < 1e-9 && reachAt[i] > 0 && reachAt[i] < lastReach - 0.05) { run++; if (run === 3) waits++; } else run = 1;
      }
      ok(waits >= 2, tag + 'the web ran out in one go (' + waits + ' waits), not in pulses');
      ok(lastReach > m.reach - 0.75 && lastReach <= m.reach + 0.55, tag + 'the web reached ' + lastReach.toFixed(2) + ' radii; the rule stops it near ' + m.reach.toFixed(2));
    }
    if (k.spokes) {
      ok(m.ringR.length === PW.rings[b].length, tag + 'the wrong number of rings');
      // a ring is straight pieces between spokes, so it sags inward between them
      for (const ring of PW.rings[b]) {
        let met = 0;
        for (let a = 0; a < 48; a++) { const th = a / 48 * Math.PI * 2 + 0.05; let hit = 0; for (let d = -(ring * (1 - Math.cos(Math.PI / m.N)) + 0.1); d <= 0.1; d += 0.015) if (GT.sample(s, Math.cos(th) * (ring + d) * m.R, Math.sin(th) * (ring + d) * m.R, 99, ON, m.R * 0.02).crack) hit = 1; met += hit; }
        ok(met >= 28, tag + 'the ring at ' + ring + ' radii is met in only ' + met + ' of 48 directions');
      }
    }
  }
  // a power-up beside a blow is not linked to it
  ok(!scene(kind, [[0, 0, 1, 0], [520, 0, 1, 0, 'power']]).segs.some((g) => g.level === 2) && !scene(kind, [[0, 0, 1, 0, 'power'], [520, 0, 1, 0]]).segs.some((g) => g.level === 2), kind + ': a power-up and a blow near each other are linked by a rift');
}
// a slide is fixed to the ground like everything else: the same place, the same colour, from two cameras
{
  const s = scene('rock', [[-300, 0, 1, 0, 'slide', 0.2]]);
  for (const view of [MID, TURNED]) {
    const W = 480, H = 270, cam = GT.camera(view), buf = new Uint8ClampedArray(W * H * 4);
    GT.render(s, cam, buf, W, H, 99, ON, 0, H, 1);
    let same = 0, n = 0;
    for (let i = 0; i < 900; i++) {
      const x = -700 + (i % 30) * 60 + 7, z = -500 + Math.floor(i / 30) * 34 + 3, q = GT.sample(s, x, z, 99, ON);
      if (q.crack || q.lip || q.seam || q.height !== 0) continue;
      const pr = GT.project(cam, x, 0, z, W, H);
      if (!pr || pr[0] < 2 || pr[0] > W - 3 || pr[1] < 2 || pr[1] > H - 3) continue;
      const o = (Math.floor(pr[1]) * W + Math.floor(pr[0])) * 4;
      n++; if (Math.abs(buf[o] - q.colour[0]) <= 1 && Math.abs(buf[o + 1] - q.colour[1]) <= 1 && Math.abs(buf[o + 2] - q.colour[2]) <= 1) same++;
    }
    ok(n > 60 && same / n > 0.8, 'beside a slide, only ' + same + ' of ' + n + ' places have the ground\'s own colour in the picture');
  }
}
// 11d. rocks thrown up by the cracks, and no stray crack (Orb, 19 December)
let rocks = 0;
for (const kind of GT.KINDS) {
  const k = GT.K[kind], D = GT.RULES.debris, F = GT.RULES.fault, P3 = [0, 0, 0];
  let lastCount = 0;
  for (let b = 0; b < 3; b++) {
    const s = scene(kind, [[0, 0, b, 0]]), m = s.marks[0], tag = kind + ' blow ' + b + ': ', rim = s.bits.filter((q) => q.rim), rest = s.bits.filter((q) => !q.rim);
    rocks += s.bits.length;
    ok(rim.length === D.rim[b] && rest.length >= m.sp.length, tag + rim.length + ' rim pieces and ' + rest.length + ' others; the rule is ' + D.rim[b] + ' from the rim and at least one a spoke');
    ok(s.bits.length > lastCount, tag + 'a harder blow throws no more rock than a softer one'); lastCount = s.bits.length;
    let early = 0, sunk = 0, wander = 0, high = 0, flew = 0;
    for (const q of s.bits) {
      if (GT.bitAt(q, q.t0 - 0.001, P3)) early++;
      const mid = GT.bitAt(q, q.t0 + q.air * 0.5, P3); if (mid && mid[1] > 4) flew++;
      if (mid && mid[1] > (D.up[1] * 1.01) * (D.up[1] * 1.01) / (2 * D.fall)) high++;
      for (const dt of [0.01, q.air * 0.25, q.air * 0.9]) { const p = GT.bitAt(q, q.t0 + dt, P3); if (!p || p[1] < -1e-6) sunk++; }
      const a = GT.bitAt(q, q.t0 + q.air + 0.01, P3).slice(), z = GT.bitAt(q, q.t0 + q.air + 30, P3);
      if (a[1] !== 0 || z[0] !== a[0] || z[2] !== a[2]) wander++;
    }
    ok(early === 0, tag + early + ' rocks are in the air before their crack reaches them');
    ok(flew === s.bits.length && sunk === 0 && high === 0, tag + 'a rock does not fly (' + flew + ' of ' + s.bits.length + ' rise), or goes under the ground (' + sunk + '), or higher than the rule allows (' + high + ')');
    ok(wander === 0, tag + wander + ' rocks do not stay where they land');
    if (k.spokes) {   // a rock starts on a crack: just after it is thrown, there is a crack under where it began
      let on = 0; for (const q of rest) if (GT.sample(s, q.x, q.z, q.t0 + 0.04, ON, 14).crack) on++;
      ok(on >= rest.length * 0.8, tag + 'only ' + on + ' of ' + rest.length + ' rocks start on a crack');
    }
    const W = 320, H = 180, cam = GT.camera(MID), buf = new Uint8ClampedArray(W * H * 4);
    GT.render(s, cam, buf, W, H, 99, ON, 0, H, 1); const still = buf.slice();
    ok(GT.debris(s, cam, buf, W, H, 0.0005) === 0, tag + 'rocks are drawn before anything has broken');
    GT.render(s, cam, buf, W, H, 99, ON, 0, H, 1);
    const drawn = GT.debris(s, cam, buf, W, H, 99); let changed = 0; for (let i = 0; i < buf.length; i += 4) if (buf[i] !== still[i] || buf[i + 1] !== still[i + 1] || buf[i + 2] !== still[i + 2]) changed++;
    ok(drawn > 0 && changed > drawn, tag + 'the rocks that have landed are not drawn');
    // no stray: a fault reaches no further than the rule's length, and a strong blow's two leave on opposite sides
    if (b > 0) {
      let far = 0; for (const g of s.segs) if (g.level <= 1) far = Math.max(far, Math.hypot(g.bx - m.x, g.bz - m.z) / m.R);
      ok(far <= 1.05 + F.lenMax[b] * 1.15, tag + 'a fault runs out to ' + far.toFixed(1) + ' radii; the rule stops it by ' + (1 + F.lenMax[b]).toFixed(1));
      if (b === 1 && m.sp && m.sp.length) { const longest = Math.max(...m.sp.map((q) => q.L)); ok(far <= longest * 1.25, tag + 'a fault runs to ' + far.toFixed(2) + ' radii, far past its longest spoke at ' + longest.toFixed(2)); }
      const roots = s.segs.filter((g) => g.level === 0 && Math.abs(Math.hypot(g.ax - m.x, g.az - m.z) / m.R - 1.02) < 0.01).map((g) => Math.atan2(g.az - m.z, g.ax - m.x));
      ok(roots.length === F.count[b], tag + roots.length + ' faults leave the rim; the rule is ' + F.count[b]);
      if (b === 1 && roots.length === 2) { let d = Math.abs(roots[0] - roots[1]); if (d > Math.PI) d = 2 * Math.PI - d; ok(d > 2, tag + 'the two faults leave the rim on the same side (' + (d * 57.3).toFixed(0) + ' degrees apart), which reads as one stray'); }
    }
  }
  ok(scene(kind, [[0, 0, 1, 0, 'power']]).bits.every((q) => !q.rim), kind + ': a power-up throws a rim burst though it has no bowl');
}
ok((1 + GT.RULES.fault.lenMax[2]) / (1 + GT.RULES.fault.lenMin[2]) <= 1.35, 'one of the biggest blow\'s three faults can be much longer than another');
ok(Math.max(...GT.RULES.speeds) >= 7 && GT.RULES.fault.lenMax[1] <= 1.6, 'the top crack speed or the strong blow\'s fault length has gone back to before Orb\'s note of 19 December');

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
console.log('rocks: ' + rocks + ' thrown by fifteen blows, each followed from its crack to where it lands');
console.log('slides and power-ups: ' + slideReads + ' readings beside fifteen slides, ' + powerReads + ' readings of fifteen power-ups as they grow');
console.log('five grounds, three blows each: ' + grown + ' readings of the ground over time, ' + seen + ' places compared between the ground and two pictures of it, ' + widths + ' crack widths measured');
process.exit(fails ? 1 : 0);
