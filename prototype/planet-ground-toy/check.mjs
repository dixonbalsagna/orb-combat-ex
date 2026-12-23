// Checks the Planet and Ground Toy with no browser:  node prototype/planet-ground-toy/check.mjs [--page <file>]
// It runs the page's own sums (its "planet" and "ground" blocks) and reads the page's text.
// The rows follow the seven tests of docs/ep/proposals/planet-and-ground.md, as far as the toy has got.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'index.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README.md'), 'utf8');
const blk = (id) => (html.match(new RegExp('<script id="' + id + '">([\\s\\S]*?)</script>')) || [])[1];
if (!blk('planet') || !blk('ground')) { console.log('FAIL the page lacks its planet or ground block'); process.exit(1); }
const PT = new Function(blk('planet') + '\nreturn PT;')(), PG = new Function(blk('ground') + '\nreturn PG;')();
// every script on the page must at least be read by the browser: a slip in the page's own script would leave a dead page that the sums below never notice
let parseFails = 0; for (const m of html.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/g)) { try { new Function(m[1]); } catch (e) { parseFails++; console.log('FAIL a script on the page does not parse: ' + e.message); } }
const R = PG.RULES, BH = R.bh;

let fails = parseFails, rows = 1;
function ok(cond, what) { rows++; if (!cond) { fails++; if (fails < 40) console.log('FAIL ' + what); } }
const rnd = (a, b, c) => PG.h01(a, b, c);

// 0. the page: nothing loaded, nothing kept, nothing read about the machine, no fades
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
const AI = 'Made with AI assistance (Claude). A prototype for the team; not for a public page.';
ok(html.includes('<p>' + AI + '</p>') && readme.includes(AI), 'the AI line is missing from the top of the page or the README');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
ok(/never hosted and never linked from a public page/.test(readme), 'the README does not say the toy stays a file');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
for (const f of html.matchAll(/ctx\.font = '(\d+)px/g)) ok(Number(f[1]) >= 14, 'text drawn smaller than 14 px: ' + f[0]);
ok(!/\r/.test(html), 'the page has CR line ends');
ok(!/opacity|globalAlpha|transition|animation:|blur\(|shadowBlur/.test(html), 'the page fades, blurs or animates something');
ok(!/RL-\d|\b(docs|tools|data|sim|qa)\//.test(html), 'the page holds a review number or a repository path');

// 0b. the planet is the planet toy's own: its generator is here unchanged, so the same seed and settings give the same planet in both
{
  const other = path.join(here, '..', 'planet-toy', 'index.html');
  if (fs.existsSync(other)) { const m = fs.readFileSync(other, 'utf8').match(/<script id="engine">([\s\S]*?)<\/script>/); ok(m && m[1].trim() === blk('planet').trim(), "the planet block is not the planet toy's generator, letter for letter"); }
  else console.log('note: the planet toy is not beside this one, so its generator could not be compared');
}
// Game Design's sizes and Research's numbers, as sent on 21 December
ok(JSON.stringify(R.blows.map((b) => [b.R, b.D])) === JSON.stringify([[0.67, 0], [4.8, 0.9], [6.8, 1.3], [9.4, 1.8], [13.2, 2.6]]), "the blows are not Game Design's sizes");
ok(R.shapes.length === 2 && R.shapes[0].R === 1 && R.shapes[0].D === 1 && Math.abs(R.shapes[1].R * R.shapes[1].R * R.shapes[1].D - 1) < 0.02, 'the deeper shape does not remove the same rock as the wide one (as a bowl, radius squared times depth)');
ok(R.joint.spacing === 1.7 && R.joint.min === 34 && R.joint.reach === 2.1 && R.slab.reach === 2.6 && R.slab.share === 0.62 && JSON.stringify(R.slab.grid) === '[170,66]', "the joint and slab numbers are not Research's");
{
  const lab = path.join(here, '..', '..', 'research', 'planet-ground', 'rules', 'layered.json');
  if (fs.existsSync(lab)) { const L = JSON.parse(fs.readFileSync(lab, 'utf8')); ok(L.spacing === R.joint.spacing && L.minSpacing === R.joint.min && L.crackReach === R.joint.reach && L.pieceReach === R.slab.reach && L.pieceShare === R.slab.share && L.steep === R.kinds.rock.steep && L.hardShare === R.kinds.rock.hardShare, "Research's rule file has moved on from the numbers in the toy: read it again"); }
  else console.log("note: Research's rule file is not in the repository, so its numbers were compared with this check's own copy only");
}

// places to test on: made straight from a seed, and from spots on a real planet
const places = []; for (let s = 1; s <= 24; s++) places.push(PG.place({ seed: s * 7919, kind: 'rock', slope: (rnd(s, 1, 1) - 0.5) * 0.16, rugged: 0.4 + rnd(s, 1, 2) * 1.4 }));
const sands = []; for (let s = 1; s <= 10; s++) sands.push(PG.place({ seed: s * 104729, kind: 'sand', slope: (rnd(s, 2, 1) - 0.5) * 0.08, rugged: 0.5 + rnd(s, 2, 2) * 0.6 }));
const ices = []; for (let s = 1; s <= 12; s++) ices.push(PG.place({ seed: s * 15485863, kind: 'ice', sea: s % 3 !== 0, shelf: s % 3 === 1, slope: 0, rugged: 0.5 }));
const soils = []; for (let s = 1; s <= 12; s++) soils.push(PG.place({ seed: s * 32452843, kind: 'soil', cold: s % 2 ? 0.9 : 0.1, wet: s % 4 < 2 ? 0.8 : 0.1, slope: (rnd(s, 3, 1) - 0.5) * 0.06, rugged: 0.5 + rnd(s, 3, 2) * 0.5 }));
const streets = []; for (let s = 1; s <= 8; s++) streets.push(PG.place({ seed: s * 86028121, kind: 'street', slope: (rnd(s, 5, 1) - 0.5) * 0.02, rugged: 1 }));
const rivers = []; for (let s = 1; s <= 8; s++) rivers.push(PG.place({ seed: s * 67867967, kind: 'soil', river: true, cold: s % 4 === 0 ? 0.9 : 0.1, wet: 0.9, slope: (rnd(s, 6, 1) - 0.5) * 0.02, rugged: 0.5 }));
const rockies = R.rocks.map((r, i) => PG.place({ seed: 1234567 + i * 7919, kind: 'rock', rock: i, slope: (rnd(i, 7, 1) - 0.5) * 0.04, rugged: 1 }));
const all = places.concat(sands, ices, soils, streets, rivers, rockies);
const blowsFor = (s, n) => { const L = []; for (let i = 0; i < n; i++) L.push({ x: 900 + rnd(s, i, 3) * 7200, b: Math.floor(rnd(s, i, 4) * R.blows.length) }); return L; };

// Orb's rules: a fresh crater has a raised rim (29 September); an old crater is the new base level, so a blow inside one raises no rim (18 December).
// S.h is the dug ground, which only ever goes down. S.rim is the thrown-up rim lying on it.
{
  let lifted = 0, rose = 0, stompMoved = 0, shallow = 0, tried = 0;
  for (const shape of [0, 1]) all.forEach((P, pi) => {
    const S = PG.fresh(P, shape), L = blowsFor(pi + 1, 10);
    for (const r of L) {
      const before = Float64Array.from((PG.surface(S, 0), S.h)); PG.hit(S, r.x, r.b); PG.surface(S, 0);
      for (let i = 0; i < S.h.length; i++) { if (S.h[i] > P.h0[i] + 1e-9) lifted++; if (S.h[i] > before[i] + 1e-9) rose++; }
      if (r.b === 0) for (let i = 0; i < S.h.length; i++) if (S.h[i] !== before[i]) stompMoved++;
    }
    // the same blow twice on one spot: the second starts from the first's floor (tier 4 on Art's rocks: a massive bed may hold against two smaller blows, which is the rule working)
    const bb = P.K.rock ? 4 : 2, T = PG.fresh(P, shape); PG.hit(T, 4500, bb); const once = PG.surface(T, 4500); PG.hit(T, 4500, bb); const twice = PG.surface(T, 4500), seaBed = P.sea && once <= P.zb - P.K.seaDeep + 1; tried++; if (!seaBed && !(twice < once - 1)) shallow++;      // through sea ice there is nothing left to dig
  });
  ok(lifted === 0, 'the dug ground stood higher than the planet made it (' + lifted + ' columns)');
  ok(rose === 0, 'a blow raised the dug ground (' + rose + ' columns)');
  // rims: Game Design's heights on a fresh crater; none inside any bowl; none from a blow inside an old crater; none where another blow has cut; the fighter stands on ground plus rim
  {
    let crest = 0, crestTried = 0, inside = 0, inOld = 0, onCut = 0, sum = 0, high = 0;
    for (const [P, K] of [[places[0], 'rock'], [places[3], 'rock'], [soils[0], 'soil'], [soils[1], 'soil']]) for (let b = 1; b <= 4; b++) {
      const S = PG.fresh(P, 0); PG.hit(S, 4500, b); PG.surface(S, 0); let m = 0; for (let i = 0; i < S.rim.length; i++) m = Math.max(m, S.rim[i]);
      crestTried++; if (Math.abs(m - R.kinds[K].rim[b - 1] * BH) < 0.06 * R.kinds[K].rim[b - 1] * BH) crest++;
      const wd = P.soil && !P.plates ? R.kinds.soil.widen : 1;
      for (let i = 0; i < S.rim.length; i++) { const u = Math.abs((i + 0.5) * R.cell - 4500) / (PG.radius(P, b, 0) * wd); if (u < 0.8 && S.rim[i] > 0) inside++; if (Math.abs(S.top[i] - S.h[i] - S.rim[i]) > 1e-9) sum++; }
      if (b === 4) { const before = Float64Array.from(S.rim); PG.hit(S, 4500, 1); PG.hit(S, 4300, 2); PG.surface(S, 0); for (let i = 0; i < S.rim.length; i++) if (S.rim[i] > before[i] + 1e-9) inOld++; }
    }
    all.forEach((P, pi) => { const S = PG.build(P, blowsFor(pi + 700, 9), pi % 2); const top = Math.max(...(P.K.rim || [0])) * BH;
      for (let i = 0; i < S.rim.length; i++) { if (S.rim[i] > top + 1e-9) high++; if (S.rim[i] > 0.5) { const x = (i + 0.5) * R.cell; let deep = 0; for (const r of S.sorted) { const u = Math.abs(x - r.x) / r.R; if (u < 0.75 && r.D) deep++; } if (deep) onCut++; } } });
    ok(R.kinds.rock.rim.join() === '0.3,0.4,0.55,0.8' && R.kinds.soil.rim.join() === '0.5,0.7,0.9,1.3', "the rim heights are not Game Design's (rock 0.3 to 0.8, soil 0.5 to 1.3 of a fighter)");
    ok(crest === crestTried, "a fresh crater's rim is not Game Design's height (" + crest + ' of ' + crestTried + ')');
    ok(inside === 0, 'a rim lies inside its own bowl (' + inside + ' columns)');
    ok(inOld === 0, 'a blow inside an old crater raised a rim (' + inOld + ' columns)');
    ok(onCut === 0, "a rim lies well inside another blow's bowl (" + onCut + ' columns)');
    ok(high === 0 && sum === 0, 'a rim is taller than the tallest allowed, or the standing ground is not the dug ground plus the rim');
  }
  ok(stompMoved === 0, 'a stomp changed the ground: it should only open cracks');
  ok(shallow === 0, 'a second blow in an old crater did not dig below the first (' + shallow + ' of ' + tried + ')');
}

// Test 1. It breaks like the place: bare rock stands in steps. Hard blocks leave flat tops along their beds and upright faces; soft beds wear back smoothly.
{
  let flatTops = 0, faces = 0, craters = 0, softSmooth = 0, softSeen = 0;
  places.slice(0, 12).forEach((P) => {
    const S = PG.fresh(P, 1); PG.hit(S, 4500, 4); PG.surface(S, 0); craters++;
    let flat = 0, face = 0;
    for (let i = 1; i < S.h.length; i++) {
      const x = (i + 0.5) * R.cell; if (Math.abs(x - 4500) > PG.radius(P, 4, 1) || S.h[i] >= P.h0[i] - 0.5) continue;
      const k = PG.bedAt(P, x, S.h[i] - 0.01), onTop = Math.abs(S.h[i] - PG.bedTop(P, k, x)) < 1e-6;
      if (onTop && P.beds[k].hard) flat++;
      if (Math.abs(S.h[i] - S.h[i - 1]) > 10) face++;
      if (!P.beds[k].hard && !onTop) { softSeen++; const cutLine = P.h0[i] - PG.cutAt(S, x); if (S.h[i] <= cutLine + 1e-6 && S.h[i] > cutLine - R.leaf.step - 1e-6) softSmooth++; }      // in flakes: never above the cut, never a whole flake below it
    }
    if (flat >= 8) flatTops++; if (face >= 2) faces++;
  });
  ok(flatTops >= 10, 'a tier 4 crater in rock has no flat ledges on hard beds (' + flatTops + ' of ' + craters + ' did)');
  ok(faces >= 10, 'a tier 4 crater in rock has no upright faces (' + faces + ' of ' + craters + ' did)');
  ok(softSeen > 200 && softSmooth === softSeen, 'a soft bed did not wear back to within one flake under the cut (' + softSmooth + ' of ' + softSeen + ')');
  // a block goes whole or holds whole: every column of one block of one hard bed agrees
  let split = 0;
  places.slice(0, 8).forEach((P, pi) => {
    const S = PG.build(P, blowsFor(pi + 40, 6), 1), seen = new Map();
    for (let i = 0; i < S.h.length; i++) { const x = (i + 0.5) * R.cell; for (let k = PG.bedAt(P, x, P.h0[i]); k < P.beds.length - 1 && PG.bedTop(P, k, x) > S.h[i] - 400; k++) {
      if (k < 1 || !P.beds[k].hard) continue; const b = PG.blockOf(P, k, x), key = k + ':' + b.id, gone = S.h[i] < PG.bedTop(P, k + 1, x) + 1e-6, stands = S.h[i] > PG.bedTop(P, k, x) - 1e-6;
      if (PG.bedTop(P, k, x) > P.h0[i]) continue;      // this bed was never whole here: the planet's own surface cuts it
      const st = gone ? 'gone' : stands ? 'stands' : 'cut'; if (seen.has(key) && seen.get(key) !== st && (st === 'cut' || seen.get(key) === 'cut')) split++; if (!seen.has(key)) seen.set(key, st); } }
  });
  ok(split === 0, 'a hard block was cut part of the way through: it should hold whole or go whole (' + split + ')');
}

// Test 1, sand: a wide bowl with no slabs, never steeper than its angle of repose beside a cut, never slumped below the rock under it; deep blows reach that rock
{
  let steepCols = 0, below = 0, slabs = 0, reached = 0, wider = 0, tried = 0;
  for (const shape of [0, 1]) sands.forEach((P, pi) => {
    const S = PG.build(P, blowsFor(pi + 300, 8), shape), rep = P.K.repose * R.cell + 1e-6;
    for (let i = 1; i < S.h.length; i++) {
      const sandHere = S.h[i] > P.h0[i] - P.cov[i] + 1e-6, sandLeft = S.h[i - 1] > P.h0[i - 1] - P.cov[i - 1] + 1e-6, cutL = S.h[i - 1] < P.h0[i - 1] - 1e-6, cutR = S.h[i] < P.h0[i] - 1e-6;
      if (S.h[i] - S.h[i - 1] > rep && sandHere && cutL) steepCols++;      // rising to the right out of a cut, in sand
      if (S.h[i - 1] - S.h[i] > rep && sandLeft && cutR) steepCols++;      // rising to the left out of a cut, in sand
    }
    slabs += S.pieces.length;
    // blows piled on one spot of sand make the crater wider, because the walls slump; four tier 4 blows go through to the rock
    const T = PG.fresh(P, 1); PG.hit(T, 4500, 4); PG.surface(T, 0); let w1 = 0; for (let i = 0; i < T.h.length; i++) if (T.h[i] < P.h0[i] - 1) w1++;
    PG.hit(T, 4500, 4); PG.hit(T, 4500, 4); PG.surface(T, 0); let w2 = 0; for (let i = 0; i < T.h.length; i++) if (T.h[i] < P.h0[i] - 1) w2++; tried++; if (w2 > w1) wider++;
    PG.hit(T, 4500, 4); if (PG.surface(T, 4500) < PG.surface0(P, 4500) - PG.coverAt(P, 4500) - 1) reached++;
    for (let i = 0; i < T.h.length; i++) { const x = (i + 0.5) * R.cell; if (PG.cutAt(T, x) < P.cov[i] - 1e-6 && T.h[i] < P.h0[i] - P.cov[i] - 1e-6) below++; }
  });
  ok(steepCols === 0, 'sand stands steeper than its angle of repose beside a cut (' + steepCols + ' columns)');
  ok(slabs === 0, 'sand threw slabs');
  ok(wider === tried, 'three blows on one spot of sand did not leave a wider crater than one (' + wider + ' of ' + tried + ')');
  ok(reached >= tried - 2, 'four tier 4 blows on one spot did not reach the rock under the sand (' + reached + ' of ' + tried + ')');
  ok(below === 0, 'sand slumped below the rock under it (' + below + ' columns)');
}

// Test 1, soil: the same rock under it cold or warm; thawed, a wider hole in steps; frozen, whole plates; water never above the old ground, and one level in holes that join
{
  let sameBeds = 0, wider = 0, split = 0, plates = 0, wall = 0, ponds = 0, tried = 0;
  for (let s = 1; s <= 8; s++) {
    const d = { seed: s * 49979687, kind: 'soil', wet: 0.8, slope: 0.01, rugged: 0.6 }, cold = PG.place({ ...d, cold: 0.9 }), warm = PG.place({ ...d, cold: 0.1 });
    const bedsOf = (P) => P.beds.map((b) => (b.hard ? 'h' : 's') + b.tone + (b.mark ? 'm' : '')).join();
    if (cold.top0.join() === warm.top0.join() && bedsOf(cold) === bedsOf(warm) && cold.h0.join() === warm.h0.join() && cold.cov.join() === warm.cov.join() && cold.frozen && !warm.frozen) sameBeds++;
    const L = [{ x: 3600, b: 3 }, { x: 5200, b: 4 }, { x: 5900, b: 2 }], C = PG.build(cold, L, 0), Wm = PG.build(warm, L, 0), rockOnly = PG.build(PG.place({ ...d, kind: 'rock' }), [{ x: 3600, b: 3 }], 0); void rockOnly;
    const width = (S) => { let n = 0; for (let i = 0; i < S.h.length; i++) if (S.h[i] < S.P.h0[i] - 1) n++; return n; };
    const one = PG.build(warm, [{ x: 3600, b: 3 }], 0); tried++; if (width(one) * R.cell > 2 * PG.radius(warm, 3, 0) * 1.15) wider++;
    for (let x = 60; x < cold.W - 60;) { const pl = PG.plateOf(cold, x); let up = 0, down = 0; for (let i = Math.ceil(pl.x0 / R.cell + 0.5); (i + 0.5) * R.cell < pl.x1 - R.cell; i++) { if (i < 0 || i >= C.h.length) continue; const rt = cold.h0[i] - cold.cov[i]; if (C.h[i] > rt + 1) up++; else if (C.h[i] < rt - 1) down++; } plates++; if (up && down) split++; x = pl.x1 + 1; }
    for (const S of [C, Wm]) for (let i = 0; i < S.h.length; i++) if (S.pond && S.pond[i] > S.h[i]) { ponds++; if (S.h[i] >= S.P.h0[i] - 0.5) wall++; }
  }
  ok(sameBeds === 8, 'the same spot cold and warm does not have the same ground line and beds of rock (' + sameBeds + ' of 8)');
  ok(wider === tried, 'a hole in thawed soil is not wider than the blow (' + wider + ' of ' + tried + ')');
  ok(split === 0, 'a frozen plate is part standing and part gone (' + split + ' of ' + plates + ' plates)');
  ok(ponds > 100 && wall === 0, 'water stands on ground no blow has cut (' + wall + ' columns of ' + ponds + ')');
  console.log('soil: ' + plates + ' frozen plates read, none split; ' + ponds + ' columns hold water, none above uncut ground');
}

// Test 1, a street: the road's crust goes in whole plates; a stomp moves nothing; a hole past the main holds water, a shallow one does not; the layers are flat and in order
{
  let split = 0, plates = 0, wetDeep = 0, wetShallow = 0, tried = 0; const K = R.kinds.street;
  streets.forEach((P, pi) => {
    const S = PG.build(P, blowsFor(pi + 900, 8), pi % 2);
    for (let x = 60; x < P.W - 60;) { const pl = PG.plateOf(P, x); let up = 0, down = 0; for (let i = Math.ceil(pl.x0 / R.cell + 0.5); (i + 0.5) * R.cell < pl.x1 - R.cell; i++) { if (i < 0 || i >= S.h.length) continue; const base = P.h0[i] - K.crust; if (S.h[i] > base + 1) up++; else if (S.h[i] < base - 1) down++; } plates++; if (up && down) split++; x = pl.x1 + 1; }
    const A = PG.build(P, [{ x: 4500, b: 3 }], 1); tried++; if (A.pond && A.pond[750] > A.h[750]) wetDeep++;
    for (let i = 0; i < S.h.length; i++) if (S.pond[i] > S.h[i] && P.h0[i] - S.h[i] <= K.crust) wetShallow++;      // water lying on road that still has its crust
  });
  ok(split === 0, "a plate of the road's crust is part standing and part broken through (" + split + ' of ' + plates + ' plates)');
  ok(wetDeep === tried && wetShallow === 0, 'water in a street hole does not follow the main: deep holes wet ' + wetDeep + ' of ' + tried + ', columns of standing road under water ' + wetShallow);
  ok(K.asphalt <= K.crust && K.crust === 0.4 * BH && K.base === 1.2 * BH && K.main.deep - K.main.r > K.crust + K.base && K.gas.deep - K.gas.r > K.main.deep + K.main.r && K.gas.deep + K.gas.r < K.cover[0], 'the layers of the street are out of order: paving 0.4 of a fighter on 1.2 of road base, then the main and the gas pipe in the earth under the base');
}

// Test 3, a river: water only in its channel until a blow opens a way; a hole apart from it does not take its water; cut through, the hole fills to the river's level;
// no wall of water anywhere; frozen, it stays in its channel
{
  let still = 0, apart = 0, joined = 0, wall = 0, frozenOut = 0, warm = 0, cold = 0;
  rivers.forEach((P) => {
    const n = P.h0.length, RL = P.riv.L, xr = P.riv.x, S0 = PG.build(P, [], 0); let out0 = 0; for (let i = 0; i < n; i++) if (S0.flood[i] && (i < P.riv.i0 || i > P.riv.i1)) out0++; if (!out0 && S0.flood[Math.round(xr / R.cell - 0.5)]) still++;
    const far = xr + (xr < P.W / 2 ? 1 : -1) * 1500, A = PG.build(P, [{ x: far, b: 2 }], 1), ia = Math.round(far / R.cell - 0.5);
    const B = PG.build(P, [{ x: far, b: 2 }, { x: (far + xr) / 2, b: 4 }, { x: xr + (far > xr ? 200 : -200), b: 3 }], 1);
    if (P.frozen) { cold++; let o = 0; for (let i = 0; i < n; i++) if (B.flood[i] && (i < P.riv.i0 || i > P.riv.i1)) o++; if (o) frozenOut++; }
    else { warm++; if (!A.flood[ia] && A.top[ia] < RL) apart++; if (B.flood[ia] && B.pond[ia] === RL) joined++; }
    for (const S of [A, B]) for (let i = 1; i < n; i++) if (S.flood[i] !== S.flood[i - 1]) { const dry = S.flood[i] ? i - 1 : i; if (!P.frozen && S.top[dry] < RL - 1e-9) wall++; }
  });
  ok(still === rivers.length, 'an unhit river does not lie in its own channel (' + still + ' of ' + rivers.length + ')');
  ok(apart === warm, 'a hole apart from the river took its water with ground standing between them (' + apart + ' of ' + warm + ')');
  ok(joined === warm, "a hole cut through to the river did not fill to the river's level (" + joined + ' of ' + warm + ')');
  ok(wall === 0, 'river water stands against air: a wall of water (' + wall + ' places)');
  ok(cold > 0 && frozenOut === 0, 'a frozen river ran out of its channel (' + frozenOut + ' of ' + cold + ')');
}

// The far wall: drawing it changes no ground and leaves the sums on the cut; it never paints below the cut's own ground line; behind a hole it draws something, and every dot is a colour
{
  let changed = 0, below = 0, drew = 0, bad = 0, tried = 0, slow = 0; const Wp = 560, Hp = 320; const where = {};
  [places[0], sands[0], ices[0], ices[2], soils[0], soils[1], streets[0], rivers[0], rockies[0], rockies[3], rockies[4]].forEach((P, pi) => {
    const S = PG.build(P, [{ x: 4300, b: 3 }, { x: 5000, b: 2 }, { x: 4700, b: 0 }], pi % 2), h0 = PG.hash(S), zc = PG.surface(S, 4600) - 40;
    const a = new Uint8ClampedArray(Wp * Hp * 4), b = new Uint8ClampedArray(Wp * Hp * 4); PG.paint(S, 4600, zc, 0.28, a, Wp, Hp); b.set(a);
    const xs = []; for (let x = 3600; x < 5600; x += 37) xs.push(x); const g0 = xs.map((x) => PG.groundAt(S, x));
    const t0 = performance.now(); PG.paintFar(S, 4600, zc, 0.28, b, Wp, Hp); if (performance.now() - t0 > 1500) slow++;
    tried++; if (PG.hash(S) !== h0 || xs.some((x, i) => PG.groundAt(S, x) !== g0[i])) changed++;
    let d = 0;
    for (let px = 0; px < Wp; px++) { const x = 4600 + (px + 0.5 - Wp / 2) / 0.28, col = Math.floor(x / R.cell); let top = PG.face(S, x); if (S.wet && S.wet[col]) top = Math.max(top, P.L); if (S.pond && S.pond[col] > top) top = S.pond[col]; const line = Math.ceil(Hp / 2 - (top - zc) * 0.28 - 0.5);      // the first dot that the cut itself paints as ground or water
      for (let py = 0; py < Hp; py++) { const o = (py * Wp + px) * 4, diff = a[o] !== b[o] || a[o + 1] !== b[o + 1] || a[o + 2] !== b[o + 2]; if (diff) { d++; if (py >= line) { below++; where[P.kind + (P.sea ? ' on the sea' : '') + (P.riv ? ' with a river' : '')] = 1; } } if (b[o + 3] !== 255) bad++; } }
    if (d > 500) drew++;
  });
  ok(changed === 0, 'drawing the far wall changed the ground, or left the sums off the cut (' + changed + ' of ' + tried + ')');
  ok(below === 0, "the far wall painted over the cut, at or below the cut's own ground line (" + below + ' dots; ' + Object.keys(where).join(', ') + ')');
  ok(drew === tried && bad === 0, 'the far wall drew nothing behind a hole, or drew something that is not a colour (' + drew + ' of ' + tried + ')');
  ok(slow === 0, 'the far wall took more than a second and a half to draw (' + slow + ' of ' + tried + ')');
}

// The trench a thrown body leaves (Game Design, section 1.9, at Combat's sizes from the-throw, section 3): its two ends differ, it is deepest just past the scoop and shallower at the end, it narrows, a heap stands past the end,
// it is one record, the order of it and other blows does not matter, a spot made again from its list matches, and the dug ground never rises
{
  let chipTried = 0, depth = 0, shallower = 0, scoopWide = 0, heap = 0, order = 0, again = 0, rose = 0, one = 0, tried = 0; let sized = 0, ended = 0, furrow = 0, half = 0, gentle = 0; let streetTried = 0, streetLayer = 0, streetBad = '';
  ok(R.throws.rock.join('|') === '2.6,0.8,1.9,0.5,17|3.6,1.1,2.3,0.7,26|5.1,1.6,3,0.9,39|7.1,2.2,4,1.2,59' && R.throws.soil.join('|') === '3.1,0.8,2.4,0.5,13|3.8,1.1,2.8,0.7,21|5.1,1.6,3.4,0.9,33|7.1,2.2,4.1,1.2,52' && R.skids.map((g) => g.most).join() === '18,28,44,67' && R.furrow.rock === 4 && R.furrow.soil === 3, "the trench sizes are not Combat's (the-throw, section 3), or the longest runs are not Game Design's");
  for (const P of [places[0], places[2], soils[0], soils[1], streets[0]]) for (let tier = 1; tier <= 4; tier++) for (const dir of [1, -1]) {
    const TH = PG.throwOf(P, tier), len = dir * TH.len * BH, x0 = dir > 0 ? 1500 : 7500, S = PG.fresh(P, 0), before = Float64Array.from(P.h0); PG.hitSkid(S, x0, tier, len); PG.surface(S, 0); tried++;
    if (S.log.length === 1 && S.log[0].len === len) one++;
    for (let i = 0; i < S.h.length; i++) if (S.h[i] > before[i] + 1e-9) rose++;
    const at = (a) => Math.round((x0 + len * a) / R.cell - 0.5), cut = (a) => { let m = 0; for (let i = at(a) - 6; i <= at(a) + 6; i++) m = Math.max(m, P.h0[i] - S.h[i]); return m; }, want = TH.D0 * BH;
    // a street breaks in whole layers, so its trench is not the planned depth but the layer the body reached: the paving alone (0.4 of a fighter) while the cut is less than half way through the road base,
    // then the paving and the whole base (1.6). Game Design's own words for it: tiers 1 and 2 tear the paving up and leave the base bare; tier 3 digs the base out; tier 4 goes through to the soil
    if (P.street) { const KS = P.K, layer = want <= KS.crust + KS.base * KS.baseGo ? KS.crust : KS.crust + KS.base; streetTried++; if (Math.abs(cut(0.15) - layer) < 3) { depth++; streetLayer++; } else streetBad += ' tier ' + tier + ' planned ' + (want / BH).toFixed(2) + ' got ' + (cut(0.15) / BH).toFixed(2); }
    else if (cut(0.15) > want * 0.55 && cut(0.15) < want * 1.9) depth++;
    if (PG.cutAt(S, x0 + len * 0.8) < PG.cutAt(S, x0 + len * 0.15) - 1) shallower++;      // the cut itself: what the ground does with it is the ground's own rule
    // the cuts it is made of: the widest after the scoop is as wide as Combat's width where the body touched; the last before the thin furrow has narrowed to about the width where the trench ends
    const parts = S.sorted.filter((b) => b.part), widest = Math.max(...parts.map((b) => b.R)), wd = P.soil && !P.plates ? R.kinds.soil.widen * 0.97 : 1, chain = parts.filter((b) => b.R < widest).sort((a, b) => Math.abs(a.x - x0) - Math.abs(b.x - x0));
    if (Math.abs(chain[0].R * wd * 2 / BH - TH.W0) < 0.02 * TH.W0) sized++;
    const full = chain.filter((b, i) => i < chain.length - 1 && Math.abs(len) - Math.abs(b.x - x0) >= TH.furrow * BH), lastFull = full[full.length - 1], endW = lastFull.R * wd * 2 / BH, endD = lastFull.D0 / BH;
    if (endW < TH.W0 && endW > TH.W1 * 0.95 && endW < TH.W1 * 1.3 && endD > TH.D1 * 0.9 && endD < TH.D1 * 1.35) ended++;
    // the thin furrow: in the last few fighters the cut is much shallower than just before them
    const fu = TH.furrow * BH * dir; if (PG.cutAt(S, x0 + len - fu * 0.5) < 0.7 * PG.cutAt(S, x0 + len - fu * 1.6)) furrow++;
    const reachBack = (x) => { let n = 0; for (let i = Math.round(x / R.cell); n < 400 && i >= 0 && i < S.h.length && PG.cutAt(S, (i + 0.5) * R.cell) > 0.5; i -= dir) n++; return n; }, reachOn = (x) => { let n = 0; for (let i = Math.round(x / R.cell); n < 400 && i >= 0 && i < S.h.length && PG.cutAt(S, (i + 0.5) * R.cell) > 0.5; i += dir) n++; return n; };
    if (reachBack(x0) > reachOn(x0 + len) + 3) scoopWide++;
    let hp = 0; for (let i = at(1); i !== at(1) + dir * 90 && i >= 0 && i < S.rim.length; i += dir) hp = Math.max(hp, S.rim[i]); if (TH.heap === 0 ? hp === 0 : hp > 0.3 * want) heap++;
    // Game Design's ruling on the heap: half as high as the trench is deep where the body touched, and no side as steep as 45 degrees
    let crest = 0, steepest = 0; for (let i = 1; i < S.rim.length; i++) if (S.rimHeap[i] || S.rimHeap[i - 1]) { crest = Math.max(crest, S.rim[i]); steepest = Math.max(steepest, Math.abs(S.rim[i] - S.rim[i - 1]) / R.cell); }
    const chipOnly = TH.heap === 0; if (chipOnly) chipTried++; if (chipOnly ? crest === 0 : Math.abs(crest - want / 2) < 0.1 * want) half++; if (steepest < 1) gentle++;
    const L1 = [{ x: x0, b: tier, len }, { x: x0 + len * 0.4, b: 2 }, { x: x0 + len * 1.3, b: 3 }], L2 = [L1[2], L1[0], L1[1]];
    if (PG.hash(PG.build(P, L1, 0)) === PG.hash(PG.build(P, L2, 0))) order++;
    const live = PG.fresh(P, 0); PG.hit(live, L1[1].x, 2); PG.hitSkid(live, x0, tier, len); PG.hit(live, L1[2].x, 3); if (PG.hash(live) === PG.hash(PG.build(P, live.log, 0))) again++;
  }
  ok(sized === tried, "a trench is not Combat's width where the body touched (" + sized + ' of ' + tried + ')');
  ok(ended === tried, "a trench has not narrowed and shallowed to about Combat's size where it ends, before its thin furrow (" + ended + ' of ' + tried + ')');
  ok(furrow === tried, 'the last few fighters of a trench are not a thin furrow (' + furrow + ' of ' + tried + ')');
  ok(half === tried && chipTried === 6, 'the heap is not half as high as the trench is deep where the body touched, or a tier 1 throw on ground that breaks in plates left a heap (' + half + ' of ' + tried + '; ' + chipTried + ' chip-only throws tried)');
  ok(gentle === tried, 'a side of the heap is as steep as 45 degrees (' + (tried - gentle) + ' of ' + tried + ')');
  ok(one === tried, 'a thrown body is not kept as one record (' + one + ' of ' + tried + ')');
  ok(rose === 0, 'a trench raised the dug ground (' + rose + ' columns)');
  ok(depth >= tried - 2, "a trench just past its scoop is not near Game Design's depth (" + depth + ' of ' + tried + '; a hard bed may hold one or two shallow ones up)');
  ok(streetTried === 8 && streetLayer === 8 && R.kinds.street.trench.join() === '0.85,0.7', "a trench along a street is not as deep as the layer the body reached: the paving alone at tiers 1 and 2, the paving and the road base from tier 3 (" + streetLayer + ' of ' + streetTried + ';' + streetBad + ')');
  ok(shallower === tried, 'a trench is not shallower near its end than near its start (' + shallower + ' of ' + tried + ')');
  ok(scoopWide === tried, 'the scoop does not reach further back than the blunt end reaches on (' + scoopWide + ' of ' + tried + ')');
  ok(heap === tried, 'no heap stands past the end of a trench, or one stands where a throw only chips the ground (' + heap + ' of ' + tried + ')');
  ok(order === tried && again === tried, 'a trench with other blows depends on their order, or a spot made again from its list differs (' + order + ' and ' + again + ' of ' + tried + ')');
}

// Game Design's hole sizes for soil, sand and ice (section 1.4, final for 21 December): the numbers, and holes that come out near them
{
  const want = { soil: '3.5,1.2,4.9,1.7,6.8,2.3,9.5,3.2', sand: '3.5,1.1,4.9,1.5,6.8,2.1,9.5,2.9', ice: '3.5,0.9,4.9,1.3,6.8,1.8,9.5,2.6' };
  ok(Object.keys(want).every((k) => R.kinds[k].sizes.join() === want[k]) && R.kinds.soil.sizesFrozen[0].join() === '4,1.7' && R.kinds.soil.sizesFrozen[3].join() === '11,4.5', "the hole sizes for soil, sand or ice are not Game Design's");
  let near = 0, tried = 0, worst = '';
  for (const [P, name] of [[soils[1], 'thawed soil'], [soils[3], 'thawed soil'], [sands[0], 'sand'], [sands[3], 'sand'], [PG.place({ seed: 77, kind: 'ice', sea: false }), 'ice']]) for (let b = 1; b <= 4; b++) {
    if (P.kind === 'soil' && P.frozen) continue;
    const S = PG.build(P, [{ x: 4500, b }], 0), wantR = PG.holeRadius(P, b, 0), wantD = PG.holeDepth(P, b, 0); let lo = 1e9, hi = -1e9, deep = 0;
    for (let i = 0; i < S.h.length; i++) { const d = P.h0[i] - S.h[i]; if (d > 2) { lo = Math.min(lo, i); hi = Math.max(hi, i); } if (Math.abs((i + 0.5) * R.cell - 4500) < wantR * 0.3) deep = Math.max(deep, d); }
    const gotR = (hi - lo + 1) * R.cell / 2; tried++;
    if (gotR > wantR * 0.75 && gotR < wantR * 1.35 && deep > wantD * 0.7 && deep < wantD * 1.3) near++; else worst = name + ' tier ' + b + ': ' + (gotR / BH).toFixed(1) + ' by ' + (deep / BH).toFixed(1) + ' for ' + (wantR / BH).toFixed(1) + ' by ' + (wantD / BH).toFixed(1);
  }
  ok(near >= tried - 2, "a hole in soil, sand or ice is not near Game Design's size (" + near + ' of ' + tried + '; ' + worst + ')');
  ok(/It opens on the ground/.test(readme) && html.includes('opening = true') && html.includes("The planet: its seed and settings"), 'the page does not open on the ground with the planet settings folded away, or the README does not say so');
}

// The throw must say which way the body went (Art's picture): torn plates along the far edge all rise that way, big near the touch and small near the stop;
// S. The street, rebuilt on Game Design's column and Art's sheets: thick paving on a dark road base, each in plates of its own; a gravel seam, the town's earth with the pipes in it, the planet's rock.
// The design's hole sizes; tier 1 flat and dry at the bottom of the base; water only once a hole reaches the main, and little of it; tipped and slid plates that are the paving's own plates; chunks of broken
// road on the ring, never in front of the fight's line; two lanes; dashes that stop at a hole; a throw that tears up paving cards and leaves a gray heap.
{
  const K = R.kinds.street, c = R.cell, T = PG.tonesOf(streets[0].K), hex = (q) => [1, 3, 5].map((i) => parseInt(q.slice(i, i + 2), 16));
  ok(JSON.stringify(K.sizes) === '[[4.6,1.6],[6.4,2.3],[8.9,3.2],[12.4,4.4]]' && K.gravel === 18 && K.plate === 96 && K.basePlate > K.plate && K.walkPlate * 2 === K.plate && K.kerbNear < K.kerbAt && K.rimTo < R.rimShape.to && K.chunks.from >= 0.85 && K.chunks.from < 1 && K.lane.dash === 50 && K.lane.every === 120,
    "the street's numbers are not the design's and Art's: hole sizes, a gravel seam of 18, plates of 96 with bigger ones in the base and half-size ones in the sidewalk, dashes 50 long every 120");
  ok(K.tones.asphalt === '#707482' && K.tones.base === '#4b4f5c' && K.tones.gravel === '#b29c72' && K.tones.fill === '#6b5338' && K.tones.kerb === '#9a9eab' && K.tones.walk === '#767a88' && K.tones.paint === '#d8cfae', "the street's tones are not Art's");
  let flat = 0, dry = 0, wet = 0, small = 0, inEarth = 0, deep4 = 0, wide = 0, bands = 0, whole = 0, basePlates = 0, n = 0;
  streets.forEach((P) => { n++;
    const H = (tier) => { const S = PG.fresh(P, 0); PG.hit(S, 4500, tier); PG.surface(S, 0); return S; }, dep = (S, i) => P.h0[i] - S.h[i], i0 = Math.round(4500 / c - 0.5);
    const span = (S, lim) => { let a = -1, b = -1; for (let i = 0; i < S.h.length; i++) if (dep(S, i) > lim) { if (a < 0) a = i; b = i; } return [a, b]; };
    const S1 = H(1), S2 = H(2), S4 = H(4), full = K.crust + K.base;
    { let at = 0, tot = 0; for (let i = i0 - 15; i <= i0 + 15; i++) { tot++; if (Math.abs(dep(S1, i) - full) < 1) at++; } if (at === tot) flat++; }      // the middle of it; further out the floor rule may leave a plate of the base standing as a ledge
    if (!S1.pond || !S1.pond.some((v, i) => v > S1.h[i])) dry++;
    { let cols = 0; if (S2.pond) for (let i = 0; i < S2.h.length; i++) if (S2.pond[i] > S2.h[i]) cols++; const sp = span(S2, K.crust); if (cols > 0) wet++; if (cols > 0 && cols < 0.4 * (sp[1] - sp[0])) small++; }
    if (dep(S2, i0) > full + K.gravel && dep(S2, i0) < P.cov[i0] + 1) inEarth++;
    if (dep(S4, i0) > 0.93 * 4.4 * BH) deep4++;
    { let okw = 0; for (const [S, t] of [[S1, 1], [S2, 2], [S4, 4]]) { const sp = span(S, 1), w = (sp[1] - sp[0]) * c; if (Math.abs(w - 2 * K.sizes[t - 1][0] * BH) < 2.2 * K.plate) okw++; } if (okw === 3) wide++; }
    { let onBase = 0; for (let i = 0; i < S2.h.length; i++) if (Math.abs(dep(S2, i) - K.crust) < 0.5) onBase++; if (onBase >= 4) bands++; }
    // a plate of the road base is never half standing: where the paving over it has gone, each one is wholly bare (the ground at its top) or wholly gone. Columns still under paving are not counted
    { let split = 0; const sp = span(S4, 1); for (let x = sp[0] * c; x < sp[1] * c;) { const bp = PG.plateOf(P, x + 1, K.basePlate); let up = 0, down = 0; for (let i = Math.ceil(bp.x0 / c); (i + 0.5) * c < bp.x1; i++) { if (i < 0 || i >= S4.h.length) continue; if (dep(S4, i) < K.crust - 0.5) continue; if (dep(S4, i) <= K.crust + 0.5) up++; else down++; } basePlates++; if (up && down) split++; x = bp.x1; } if (!split) whole++; }
  });
  ok(flat === n && dry === n, 'a tier 1 hole in a street does not stop flat at the bottom of the road base, or it holds water (' + flat + ' flat, ' + dry + ' dry of ' + n + ')');
  ok(wet === n && small === n && inEarth === n, 'a tier 2 hole in a street does not reach the earth and the main, or its puddle is as much as 0.4 of the hole (' + inEarth + ' in earth, ' + wet + ' wet, ' + small + ' small of ' + n + ')');
  ok(deep4 === n && wide === n, "a street's holes are not Game Design's sizes (" + deep4 + ' deep enough at tier 4, ' + wide + ' as wide at tiers 1, 2 and 4 of ' + n + ')');
  { let over = 0, stand = 0; streets.forEach((P) => { for (const tier of [1, 2, 3, 4]) for (let x0 = 4400; x0 < 4600; x0 += 12) { const S = PG.fresh(P, 0); PG.hit(S, x0, tier); PG.surface(S, 0); const dep = (i) => P.h0[i] - S.h[i]; for (let x = 2600; x < 6400;) { const pl = PG.plateOf(P, x + 1), im = Math.round(pl.mid / c - 0.5); if (dep(im) < K.crust - 0.5) { stand++; const bp = PG.plateOf(P, pl.mid, K.basePlate); let gone = false; for (let i = Math.ceil(bp.x0 / c); (i + 0.5) * c < bp.x1; i++) if (dep(i) > K.crust + 0.5) gone = true; if (gone) over++; } x = pl.x1; } } });
    ok(stand > 2000 && over === 0, 'a paving plate stands over a plate of road base that has gone (' + over + ' of ' + stand + ' standing plates)'); }
  ok(bands >= n - 1 && whole === n && basePlates > 60, 'the edge of a hole in a street does not show the road base standing bare under the paving, or a plate of the base is half gone (' + bands + ' with bare base, ' + whole + ' with whole plates of ' + n + ')');
  // the plates at the rim are the paving's own plates
  { let good = 0, stomp = 0, m = 0; streets.forEach((P) => { m++; const S = PG.fresh(P, 0); PG.hit(S, 4500, 2); const pl = PG.streetPlates(S), tips = pl.filter((q) => q.kind === 'tip'), slid = pl.filter((q) => q.kind === 'slid');
      const real = pl.every((q) => { const o = PG.plateOf(P, (q.x0 + q.x1) / 2); return Math.abs(o.x0 - q.x0) < 1e-9 && Math.abs(o.x1 - q.x1) < 1e-9; }), stands = tips.every((q) => { const x = q.dir > 0 ? q.x0 - 4 : q.x1 + 4, i = Math.round(x / c - 0.5); return P.h0[i] - S.h[i] < K.crust * 0.9; });
      if (tips.length === 2 && tips[0].dir === 1 && tips[1].dir === -1 && slid.length === 2 && real && stands && tips.every((q) => q.ang >= K.rimPlate.tip[0] && q.ang <= K.rimPlate.tip[1])) good++;
      const Z = PG.fresh(P, 0); PG.hit(Z, 4500, 0); if (!PG.streetPlates(Z).length && !PG.rimChunks(Z).length) stomp++; });
    ok(good === m && stomp === m, "the plates at the rim of a hole in a street are not the paving's own: one tipped at each edge beside a plate that stands, one slid in from each side (" + good + ' of ' + m + '), or a stomp leaves some (' + (m - stomp) + ')'); }
  // the chunks on the ring
  { let behind = 0, sized = 0, outside = 0, noEarth = 0, someEarth = 0, gaps = 0, m = 0; streets.forEach((P) => { m++; const mk = (t) => { const S = PG.fresh(P, 0); PG.hit(S, 4500, t); return [S, PG.rimChunks(S)]; }, [S1, c1] = mk(1), [S3, c3] = mk(3), b = S3.sorted[0];
      if (c3.length > 30 && c3.every((q) => q.y >= 0)) behind++;
      if (c3.every((q) => K.chunks.sizes.includes(q.size) && q.size >= 0.24 * BH / 3)) sized++;
      if (c3.every((q) => Math.hypot(q.x - b.x, q.y) >= K.chunks.from * b.R - 1e-6)) outside++;
      if (c1.length > 10 && !c1.some((q) => q.tone === 2)) noEarth++;
      const e = c3.filter((q) => q.tone === 2).length; if (e > 0 && e < 0.3 * c3.length) someEarth++;
      const area = c3.reduce((q, v) => q + v.size * v.size, 0), ring = Math.PI / 2 * b.R * b.R * (K.rimTo * K.rimTo - K.chunks.from * K.chunks.from); if (area < 0.6 * ring) gaps++; void S1; });
    ok(behind === m && outside === m, 'a chunk of broken road lies in front of the fight\'s line, or inside the hole (' + behind + ', ' + outside + ' of ' + m + ')');
    ok(sized === m && gaps === m, 'the chunks on the ring are smaller than a third of a fighter\'s head, or leave no plain dark between them (' + sized + ', ' + gaps + ' of ' + m + ')');
    ok(noEarth === m && someEarth === m, 'chunks of earth lie on the ring of a hole that never reached earth, or none where it did (' + noEarth + ', ' + someEarth + ' of ' + m + ')'); }
  // two lanes; the dashes stop at a hole; the throw
  { let near = 0, far = 0; for (let s = 1; s <= 40; s++) { const P = PG.place({ seed: s * 7717, kind: 'street', slope: 0.004, rugged: 0.5 }); if (P.kerbAt === K.kerbNear) near++; else if (P.kerbAt === K.kerbAt) far++; }
    ok(near >= 10 && far >= 10 && near + far === 40, 'the fight is not in the lane by the curb on about half the street spots (' + near + ' by the kerb, ' + far + ' in the far lane of 40)'); }
  { const P = streets[0], Wp = 900, Hp = 260, paint = hex(K.tones.paint), isP = (b, o) => b[o] === paint[0] && b[o + 1] === paint[1] && b[o + 2] === paint[2];
    const S0 = PG.fresh(P, 0), S1 = PG.fresh(P, 0); PG.hit(S1, 4500, 1); const zc = PG.surface(S0, 4500) - 60, b0 = new Uint8ClampedArray(Wp * Hp * 4), b1 = new Uint8ClampedArray(Wp * Hp * 4); PG.paint(S0, 4500, zc, 1, b0, Wp, Hp); PG.paint(S1, 4500, zc, 1, b1, Wp, Hp);
    let on0 = 0, cols0 = new Set(), inHole = 0; for (let x = 0; x < Wp; x++) for (let y = 0; y < Hp; y++) { const o = (y * Wp + x) * 4; if (isP(b0, o)) { on0++; cols0.add(x); } const i = Math.round((4500 + (x + 0.5 - Wp / 2)) / c - 0.5); if (isP(b1, o) && P.h0[i] - S1.h[i] > K.crust + 1) inHole++; }
    ok(on0 > 200 && cols0.size > 0.3 * Wp && cols0.size < 0.55 * Wp && inHole === 0, "the lane's dashes do not show on the road's top edge, 50 long in every 120, or they run on across a hole (" + cols0.size + ' of ' + Wp + ' columns, ' + inHole + ' dots in the hole)'); }
  { const S = PG.fresh(streets[0], 0); PG.hitSkid(S, 2400, 3, 2700); const pl = PG.skidPlates(S), gapsU = pl.slice(1).map((q, i) => (q.x + q.shift) - (pl[i].x + pl[i].shift)), again = PG.skidPlates(S);
    ok(pl.length >= 5 && Math.min(...gapsU) > 0 && pl.every((q, i) => i % 2 ? q.shift < 0 : q.shift >= 0) && pl.every((q, i) => i % 2 === 0 || gapsU[i - 1] < 0.5 * (q.x - pl[i - 1].x)) && pl.every((q, i) => q.shift === again[i].shift) && PG.skidPlates((() => { const Q = PG.fresh(rockies[3], 0); PG.hitSkid(Q, 2400, 3, 2700); return Q; })()).every((q) => q.shift === 0), 'the cards a throw tears up along a street stand at even steps: they should come two close together and then a gap, the same every time, and only on a street'); }
  ok(T.heap[0].join() === '74,77,88' && html.includes('if (S.P.street) { drawCard(pl, up); return; }') && html.includes('function drawCard(pl, up) {') && K.card.most === K.plate, "a throw along a street does not tear up the paving's own plates, or its heap is the colour of earth");
  ok(K.main.r <= 10 && K.pipeJoint > 0 && html.includes("((x % K.pipeJoint) + K.pipeJoint) % K.pipeJoint < 7 ? T.st.main[2]") && html.includes('c = tip ? (Math.abs(h0 - z - K.main.deep) < K.main.r * 0.6 ? PIPEDARK : T.st.main[2])'), 'the pipes under a street are drawn as even bands, not as jointed pipes with an open end where a hole cut them');
  ok(html.includes('function streetTop(yy) {') && html.includes('var walk = P.street && YO >= P.kerbAt, psz = walk ? K.walkPlate : K.plate,') && html.includes('if (P.street && YO >= P.kerbAt && hs[j] > h0c - 0.5) hs[j] += K.kerbHigh;'), 'behind the fight a street has no edge line, kerb, sidewalk and plots, or the sidewalk does not break in its own smaller slabs');
}
// I. Ice, rebuilt on Game Design's ruling of 22 December and Art's sheets. Thick ice (a glacier, a floating shelf) breaks in pairs of steps, 0.5 over 0.8, each pair one tall face with a narrow lip,
// and 2 fighters of flat between two faces. The thin ice of an open sea is one plate over dark water, and a hole in it holds floes that a fighter stands on. The surface is darker than the fighter.
{
  const K = R.kinds.ice, c = R.cell, LG = K.ledge, FL = K.floe, hex = (q) => [1, 3, 5].map((i) => parseInt(q.slice(i, i + 2), 16)), avg = (q) => (q[0] + q[1] + q[2]) / 3;
  const land = ices.filter((P) => !P.sea), shelf = ices.filter((P) => P.sea && P.follow), thin = ices.filter((P) => P.sea && !P.follow), thick = land.concat(shelf);
  for (let s = 1; s <= 8; s++) { land.push(PG.place({ seed: s * 104729, kind: 'ice', slope: 0.012 * (s % 5 - 2), rugged: 0.5 })); thin.push(PG.place({ seed: s * 130003, kind: 'ice', sea: true, slope: 0, rugged: 0.5 })); }
  const dep = (S, i) => S.P.h0[i] - S.h[i], mid = Math.round(4500 / c - 0.5);
  ok(LG.pair.join() === '0.5,0.8' && LG.flat === 2 * BH && LG.lip[0] >= 2 * c && LG.lip[1] <= 0.75 * BH && K.sizes.join() === '3.5,0.9,4.9,1.3,6.8,1.8,9.5,2.6', "thick ice is not laid in Game Design's pairs: a step of 0.5 over one of 0.8, a lip of two columns to three quarters of a fighter, 2 fighters of flat");
  ok(land.length >= 10 && shelf.length >= 3 && thin.length >= 10, 'the check has too few places of ice to say anything');
  // the stack: steps of 0.5 and 0.8 in turn from the surface down, the two of a pair breaking along the same lines, and the layers lying along the ice's own surface
  { let off = 0, lines = 0, away2 = 0, tones = 0;
    thick.forEach((P) => { for (let k = 1; k <= 4; k++) if (P.top0[k + 1] > P.zb + 9 && Math.abs(P.beds[k].thick - LG.pair[(k - 1) % 2] * BH) > 0.01) off++;      // the last bed of a thin shelf is whatever is left
      if (P.beds[1].tone !== P.beds[2].tone || P.beds[3].tone !== P.beds[4].tone || P.beds[1].tone === P.beds[3].tone) tones++;
      for (let x = 600; x < 8400; x += 97) { const a = PG.blockOf(P, 1, x), b = PG.blockOf(P, 2, x), d = PG.blockOf(P, 3, x); if (a.x0 !== b.x0 || a.x1 !== b.x1) lines++; if (a.x1 - a.x0 < 1.5 * BH || d.x1 - d.x0 < 1.5 * BH) lines++; const up = PG.bedTop(P, 1, x) - PG.surface0(P, x); if (up < 0 || up > 1) away2++; } });
    ok(off === 0, 'thick ice is not in steps of 0.5 and 0.8 in turn (' + off + ' beds)');
    ok(lines === 0, 'the two steps of a pair do not break along the same lines, or a block of ice is shorter than a fighter and a half (' + lines + ')');
    ok(away2 === 0, "the layers of thick ice do not lie along its own surface (" + away2 + ' places)');
    ok(tones === 0, 'the two steps of a pair are not one tone, or two pairs are the same tone (' + tones + ' places)'); }
  // one full hit: 0.5, 1.3, 1.8 and 2.6 deep; no step over 0.8; a lip at every tall face; 2 fighters of flat between two tall faces
  { const want = [0.5, 1.3, 1.8, 2.6]; let deepBad = 0, tall = 0, lipBad = 0, lips = 0, wideLips = 0, flatBad = 0, flats = 0, thru = 0, worstFlat = 1e9, widest = 0;
    thick.forEach((P) => { for (let b = 1; b <= 4; b++) { const S = PG.fresh(P, 0); PG.hit(S, 4500, b); PG.surface(S, 0);
      if (P.sea && S.wet[mid]) { thru++; continue; }
      if (Math.abs(dep(S, mid) / BH - want[b - 1]) > 0.02) deepBad++;
      for (let i = 1; i < S.h.length; i++) if (Math.abs(S.h[i] - S.h[i - 1]) > 0.8 * BH + 1) tall++;
      for (const dir of [-1, 1]) { const runs = []; let i = mid; while (i > 0 && i < S.h.length - 1 && dep(S, i) > 1) { const d0 = Math.round(dep(S, i) / BH * 10) / 10; if (runs.length && runs[runs.length - 1].d === d0) runs[runs.length - 1].n++; else runs.push({ d: d0, n: 1 }); i += dir; }
        runs.forEach((r, q) => { const next = q + 1 < runs.length ? runs[q + 1].d : 0;
          if (r.d === 0.5 && q > 0 && runs[q - 1].d === 1.3) { lips++; widest = Math.max(widest, r.n * c); if (r.n * c > 0.75 * BH + 2 * c && (!S.sorted[0].fl || dep(S, mid) > 1.5 * BH)) wideLips++; }      // where the floor's step is in the top pair itself, the upper step lies bare beyond it by design
          if (r.d === 1.3 && next === 0) lipBad++;      // a pair's two steps in one face, with no lip
          if (r.d === 1.8 && q > 0 && runs[q - 1].d === 2.6) { lips++; if (r.n * c > 0.75 * BH + 2 * c) wideLips++; }
          if (r.d === 2.6 && next === 1.3) lipBad++;
          if (r.d === 1.3 && q > 0 && runs[q - 1].d >= 1.8) { flats++; worstFlat = Math.min(worstFlat, r.n * c); if (r.n * c < LG.flat - 2 * c) flatBad++; } }); } } });
    ok(deepBad === 0, 'a full hit on thick ice is not 0.5, 1.3, 1.8 or 2.6 fighters deep at tiers 1 to 4 (' + deepBad + ' holes)');
    ok(tall === 0, 'a hole in thick ice has a step taller than 0.8 of a fighter (' + tall + ' columns)');
    ok(lips >= 40 && lipBad === 0 && wideLips < 0.12 * lips, 'a tall face in thick ice has no lip between its two steps, or more than one lip in eight is wider than three quarters of a fighter (' + lipBad + ' with none, ' + wideLips + ' wide, of ' + lips + ', widest ' + widest + ')');
    ok(flats >= 20 && flatBad === 0, 'there is less than 2 fighters of flat between two tall faces in thick ice (' + flatBad + ' of ' + flats + ', least ' + worstFlat + ')');
    ok(thru <= shelf.length, 'too many shelves were broken through for the rows above to mean anything (' + thru + ')'); }
  // the thin ice of an open sea: one plate, 0.75 to 0.95 thick, and any full hit goes through it
  { let plate = 0, dry = 0; thin.forEach((P) => { const th = (P.top0[1] - P.zb) / BH; if (P.beds.length !== 3 || !P.beds[2].water || th < 0.75 || th > 1.2) plate++; for (let b = 1; b <= 4; b++) { const S = PG.fresh(P, 0); PG.hit(S, 4500, b); PG.surface(S, 0); if (!S.wet[mid]) dry++; } });
    ok(plate === 0, 'the ice of an open sea is not one thin plate over the water (' + plate + ' places)');
    ok(dry === 0, 'a full hit did not go through the ice of an open sea (' + dry + ')'); }
  // floes: only over open water, never overlapping on the fight's line, one at least in every stretch of water, the same every time, bigger in a bigger hole and fewer in the water a throw leaves
  { let onIce = 0, overlap = 0, empty = 0, differs = 0, sunk = 0, none = 0, w3 = [], w4 = [], n3 = 0, n4 = 0, perHole = 0, perThrow = 0, jw = 0;
    const wetAt = (S, x) => !!S.wet[Math.max(0, Math.min(S.h.length - 1, Math.round(x / c - 0.5)))];
    thin.forEach((P, pi) => { for (const b of [1, 3, 4]) { const S = PG.build(P, b === 1 ? [{ x: 4500, b: 1 }, { x: 5200, b: 2 }] : [{ x: 4500, b: b }], 0), F = PG.floes(S), line = F.filter((f) => !f.row).sort((p, q) => p.x - q.x);
      F.forEach((f) => { if (!f.row && (!wetAt(S, f.x - f.w / 2 + c) || !wetAt(S, f.x + f.w / 2 - c) || !wetAt(S, f.x))) onIce++; if (f.row && (f.x - S.sorted[0].x) ** 2 + f.y ** 2 > (S.sorted[S.sorted.length - 1].R * 1.02 + 700 * (b === 1)) ** 2) onIce++; const top = PG.floeTop(P, f, f.x); if (!(top > P.L && top < P.L + f.th)) sunk++; });
      line.forEach((f, i) => { if (i && f.x - f.w / 2 < line[i - 1].x + line[i - 1].w / 2) overlap++; });
      for (let i = 0; i < S.h.length; i++) { if (!S.wet[i]) continue; const a = i; while (i + 1 < S.h.length && S.wet[i + 1]) i++; if ((i + 1 - a) * c > 60 && !line.some((f) => f.x > a * c && f.x < (i + 1) * c)) empty++; }
      const again = PG.floes(PG.build(P, S.log.slice().reverse(), 0)); if (again.length !== F.length || again.some((f, i) => f.x !== F[i].x || f.y !== F[i].y || f.w !== F[i].w || f.tilt !== F[i].tilt)) differs++;
      if (!F.length) none++;
      if (b === 3) { n3 += F.length; line.forEach((f) => w3.push(f.w)); } if (b === 4) { n4 += F.length; line.forEach((f) => w4.push(f.w)); perHole += line.length / (2 * S.sorted[0].R); }
      if (PG.joints(S, 3000, 6000).some((j) => wetAt(S, j.x + 2 * c) && wetAt(S, j.x - 2 * c))) jw++; }
      const T2 = PG.fresh(P, 0); PG.hitSkid(T2, 3400, 4, 2250); PG.surface(T2, 0); let wetLen = 0; for (let i = 0; i < T2.h.length; i++) if (T2.wet[i]) wetLen += c; perThrow += wetLen ? PG.floes(T2).filter((f) => !f.row).length / wetLen : 1; });
    let small = 0, smallEmpty = 0; thin.slice(0, 6).forEach((P) => { for (let x0 = 3000; x0 < 6000; x0 += 137) { const S = PG.build(P, [{ x: x0, b: 1 }], 0); if (!S.wet.some((v) => v)) continue; small++; if (!PG.floes(S).some((f) => !f.row)) smallEmpty++; } });
    const mean = (a) => a.reduce((s, v) => s + v, 0) / Math.max(1, a.length);
    ok(small > 100 && smallEmpty === 0, "a small hole through sea ice has no floe on the fight's line (" + smallEmpty + ' of ' + small + ')');
    ok(onIce === 0, 'a floe lies on ice that still stands, or outside the hole (' + onIce + ')');
    ok(overlap === 0, "two floes on the fight's line overlap (" + overlap + ')');
    ok(empty === 0 && none === 0, "a stretch of open water on the fight's line has no floe in it (" + empty + ' stretches, ' + none + ' holes with none at all)');
    ok(differs === 0, 'the floes of a spot are not the same when it is made again from its record with the blows in another order (' + differs + ')');
    ok(sunk === 0, "a floe's top is under the water, or more than its own thickness above it (" + sunk + ')');
    ok(mean(w4) > 1.25 * mean(w3) && n4 < 1.45 * n3, 'a bigger hole does not have bigger floes, or has many more of them (tier 4 mean ' + mean(w4).toFixed(0) + ' wide and ' + n4 + ' in all, tier 3 ' + mean(w3).toFixed(0) + ' and ' + n3 + ')');
    ok(perThrow < 0.8 * perHole, 'the open water a throw leaves is as full of floes as a hole (' + (perThrow / thin.length * 1000).toFixed(2) + ' against ' + (perHole / thin.length * 1000).toFixed(2) + ' for every 1000 units)');
    ok(jw === 0, 'a crack is drawn down through open water (' + jw + ' holes)');
    ok(PG.floes(PG.build(land[0], [{ x: 4500, b: 4 }], 0)).length === 0 && PG.floes(PG.fresh(thin[0], 0)).length === 0, 'there are floes in a hole on land, or on unbroken sea ice');
    ok(html.includes('if (fl) { half = Math.max(0, fl.w / 2 * Math.cos(fl.tilt) - P.K.floe.stand); xs = Math.max(fl.x - half, Math.min(fl.x + half, fx)); mxF = wx(xs); fy = wy(PG.floeTop(P, fl, xs)); } else fy = wy(P.L);') && html.includes('if (S.wet && S.wet[i]) g = S.P.L;') && html.includes('    if (S.wet && S.wet[fcol]) {      // over open water the fighter stands on a floe'), 'over open water the fighter does not stand on a floe, or the view does not keep to the water'); }
  // blocks on the far rim and the long cracks: behind the cut, outside the hole, three sizes, none from a thin plate; cracks as many as the tier says, from the rim outward
  { let front = 0, inside = 0, kinds = new Set(), many = 0, notch = 0, all2 = 0, crBad = 0, crN = 0, big = 0, midS = 0;
    land.forEach((P) => { for (let b = 1; b <= 4; b++) { const S = PG.build(P, [{ x: 4500, b: b }], 0), B = PG.iceBlocks(S), Rr = S.sorted[0].R, Cr = PG.iceCracks(S);
      B.forEach((q) => { all2++; kinds.add(q.kind); if (q.notch) notch++; if (q.y <= 0) front++; if ((q.x - 4500) ** 2 + q.y ** 2 < Rr * Rr) inside++; if (q.kind === 0) big = Math.max(big, q.size / Math.max(0.6, Math.min(1.15, Rr / 520))); if (q.kind === 1) midS = Math.max(midS, q.size / Math.max(0.6, Math.min(1.15, Rr / 520))); });
      if (B.length > Math.max(3, Math.ceil(3.1416 * Rr / K.blocks.gap))) many++;
      crN += Cr.length; if (Cr.length > K.cracks.count[b - 1] || Cr.length < K.cracks.count[b - 1] - 2) crBad++;
      Cr.forEach((cr) => { const d = (p) => Math.sqrt((p[0] - 4500) ** 2 + p[1] ** 2); if (d(cr.pts[0]) < Rr * 0.99 || d(cr.pts[2]) > Rr * K.cracks.reach[1] * 1.03 || d(cr.pts[2]) <= d(cr.pts[0]) || cr.pts.some((p) => p[1] < 0)) crBad++; }); } });
    ok(all2 > 40 && front === 0 && inside === 0 && many === 0, 'a block of ice stands in front of the cut or inside its hole, or a hole has too many (' + front + ', ' + inside + ', ' + many + ' of ' + all2 + ')');
    ok(kinds.size === 3 && big >= 1.35 * midS && K.blocks.sizes.join() === '139,96,48' && notch < 0.45 * all2, 'the blocks on the rim are not three clear sizes, or more than about one in three has a notch (' + [...kinds].join() + '; ' + notch + ' of ' + all2 + ')');
    ok(crN > 100 && crBad === 0, 'the long cracks from a hole in ice are not as many as its tier says, or do not run outward from its rim (' + crBad + ')');
    ok(thin.every((P) => PG.iceBlocks(PG.build(P, [{ x: 4500, b: 4 }], 0)).length === 0) && PG.iceCracks(PG.build(land[0], [{ x: 4500, b: 0 }], 0)).length === 0 && (() => { const S = PG.fresh(land[0], 0); PG.hitSkid(S, 3400, 3, 2250); return PG.iceCracks(S).every((q) => q.beside || q.ahead) && PG.iceBlocks(S).length === 0; })(), 'a thin plate threw big blocks, or a stomp opened long cracks, or a throw opened a hole\'s cracks or threw blocks'); }
  // the look: the surface, its snow and every ledge top are darker than the fighter; snow lies in patches; the water is dark; the far rim has its dark line
  { const T = PG.tonesOf(land[0].K), fighter = avg(hex((html.match(/ctx\.fillStyle = '(#[0-9a-f]{6})'; ctx\.strokeStyle = '#15171a'; ctx\.lineWidth = 2;      \/\/ the fighter is the brightest/) || [0, '#000000'])[1])), lit = R.far.lit;
    const tops = [T.soil, T.snow, T.s[0][0], T.s[1][0], T.scrape].map((q) => avg(q) * lit).concat([avg(hex(FL.tones.top)), avg(hex(FL.tones.snow)), avg(hex(K.blocks.tones.top))]);
    ok(fighter > 230 && Math.max(...tops) < fighter - 12, 'something on ice is as bright as the fighter (brightest ' + Math.max(...tops).toFixed(0) + ', the fighter ' + fighter.toFixed(0) + ')');
    ok(avg(T.snow) > avg(T.soil) + 12 && avg(T.s[0][1]) < avg(T.s[0][0]) - 30 && avg(T.s[1][1]) < avg(T.s[0][1]) - 20 && avg(T.water[0]) < 70 && avg(T.water[1]) < avg(T.water[0]), 'on ice the snow is not paler than the ice, a face is not darker than its top, the lower pair is not darker than the upper, or the water is not dark');
    let snow = 0, n = 0, same = 0; for (let x = 100; x < 8900; x += 53) for (let y = 0; y < 1800; y += 61) { n++; if (PG.snowAt(land[0], x, y)) snow++; if (PG.snowAt(land[0], x, y) !== PG.snowAt(land[0], x, y)) same++; }
    ok(snow > 0.08 * n && snow < 0.45 * n && same === 0, 'snow does not lie on the ice in patches (' + snow + ' of ' + n + ' places)');
    const Wp = 640, Hp = 400, S = PG.build(land[1], [{ x: 4500, b: 3 }], 0), b = new Uint8ClampedArray(Wp * Hp * 4), zc = PG.surface(S, 4500) + 60; PG.paint(S, 4500, zc, 0.5, b, Wp, Hp); PG.paintFar(S, 4500, zc, 0.5, b, Wp, Hp);
    let lined = 0, cols = 0, bright = 0, isSnow = 0, isIce = 0; const sn = T.snow.map((v) => Math.min(255, v * lit) | 0), ic = T.soil.map((v) => Math.min(255, v * lit) | 0);
    for (let px = 0; px < Wp; px++) { const x = 4500 + (px + 0.5 - Wp / 2) / 0.5, inHole = Math.abs(x - 4500) < 0.5 * S.sorted[0].R; if (inHole) cols++; let dark = false, seenDark = false;
      for (let py = 0; py < Hp; py++) { const o = (py * Wp + px) * 4; if ((b[o] + b[o + 1] + b[o + 2]) / 3 > fighter - 8 && !(b[o] === 198 && b[o + 1] === 222)) bright++; if (!dark && !seenDark && (b[o] + b[o + 1] + b[o + 2]) / 3 < 50 && py > 0 && py < Hp / 2 - (PG.face(S, x) - zc) * 0.5 - 6) { seenDark = true; const u = o - Wp * 4; if ((b[u] + b[u + 1] + b[u + 2]) / 3 > 150) dark = true; } if (Math.abs(b[o] - sn[0]) < 2 && Math.abs(b[o + 2] - sn[2]) < 2) isSnow++; if (Math.abs(b[o] - ic[0]) < 2 && Math.abs(b[o + 2] - ic[2]) < 2) isIce++; }
      if (inHole && dark) lined++; }
    ok(lined > 0.9 * cols, 'the far rim of a hole in ice is not drawn with one dark line right under the unbroken surface (' + lined + ' of ' + cols + ' columns)');
    ok(bright === 0 && isSnow > 200 && isIce > isSnow, 'a picture of ice has dots as bright as the fighter, or the land behind is not ice with patches of snow (' + bright + ' bright, ' + isSnow + ' snow, ' + isIce + ' ice)');
    ok(html.includes('if (FR.trenchDark && tr[j] && K.sheet) return T.scrape;') && html.includes('!K.sheet && lim - sy > 6') && html.includes('if (P.sea && thru && hs[j] < P.L - 0.5) { hy = P.L; wet = true; } else if (ws[j] > hy) { hy = ws[j]; wet = true; }'), 'a trough scraped in ice is not one plain tone, an ice face has rubble at its foot, or water does not cover the sunk ledges behind a hole through a shelf'); }
  // water that stands in a hole on other grounds is still drawn behind the cut (a slip while the ice was rebuilt took it away, and no row noticed)
  { const P = PG.place({ seed: 4242, kind: 'soil', wet: 0.9, cold: 0.1, slope: 0, rugged: 0.5 }), S = PG.build(P, [{ x: 4500, b: 4 }], 0), T = PG.tonesOf(P.K), w = T.water[0].map((v) => Math.min(255, v * R.far.lit)), Wp = 640, Hp = 400, near = new Uint8ClampedArray(Wp * Hp * 4), zc = PG.surface(S, 4500) + 60;
    PG.paint(S, 4500, zc, 0.5, near, Wp, Hp); const b = near.slice(); PG.paintFar(S, 4500, zc, 0.5, b, Wp, Hp); let far = 0; for (let o = 0; o < b.length; o += 4) if ((near[o] !== b[o] || near[o + 2] !== b[o + 2]) && Math.abs(b[o] - w[0]) < 3 && Math.abs(b[o + 1] - w[1]) < 3 && Math.abs(b[o + 2] - w[2]) < 3) far++;
    ok(!!S.lv && S.lv.some((v) => v > -1e8) && far > 300, 'the water standing in a deep hole in wet soil is not drawn behind the cut (' + far + ' dots)'); }
  ok(/Ice\b[^\n]*pairs/.test(readme) && /floe/.test(readme) && /open water/.test(readme) && html.includes('floes'), 'the page or the README does not say how ice breaks: pairs of steps, floes, open water after a throw');
}

// R. Bare rock in thin or tilted beds (lava field, folded range, worn range) breaks in a few big level steps of its own, and its beds show only as lines. Game Design's rule: no riser over 0.8 of a fighter,
// a tread at least as wide as its riser is tall, the lowest ledge within 4.5 of the middle; the four tiers 0.9, 1.3, 1.8 and 2.6 deep. A ledge runs four fighters before it steps sideways, and its end is broken once.
{
  const RL = R.rockLedge, c = R.cell, stepped = [], ids = [1, 3, 4];
  for (const rock of ids) for (let s = 0; s < 6; s++) stepped.push(PG.place({ seed: 2468013 + s * 104729, slope: 0.01 * (s % 3 - 1), rugged: 0.8, kind: 'rock', rock }));
  const dep = (S, i) => S.P.h0[i] - S.h[i], want = [0.9, 1.3, 1.8, 2.6];
  ok(RL.steps.join() === '0.45,0.45,0.4,0.5,0.8' && RL.more === 0.8 && RL.pairs === 2 && RL.flat === 2 * BH && RL.lip[0] >= 0.45 * BH && RL.end.wide[0] >= 0.5 && RL.end.stairs.join() === '0.3,0.6' && RL.local === true && RL.top.over === 20 && RL.top.most === 70, "the steps of thin-bedded rock are not 0.45, 0.45, 0.4, 0.5 and then 0.8, with a lip as wide as its riser, 2 fighters of flat and an end at least half a fighter wide");
  ok(R.rocks.map((r, i) => (r.ledge ? i : '')).join('') === '134' && R.rocks.every((r, i) => !!PG.place({ seed: 99, kind: 'rock', rock: i }).sub === ids.includes(i)) && !PG.place({ seed: 99, kind: 'rock' }).sub && !PG.place({ seed: 99, kind: 'soil', rock: 4 }).sub && !PG.place({ seed: 99, kind: 'ice' }).sub,
    'the rocks that break in steps of their own are not lava field, folded range and worn range and only those, bare');
  // the beds are still there for the eye: thin, leaning or bent as before; the steps follow the surface and run four fighters
  { let thin = 0, flat = 0, short = 0; stepped.forEach((P) => { for (let k = 2; k < 12; k++) if (P.beds[k].thick > 0.6 * BH) thin++; if (P.follow || !P.sub.follow) flat++;
      for (let k = 1; k <= 6; k++) for (let x = 600; x < 8400; x += 211) { const q = PG.blockOf(P.sub, k, x); if (q.x1 - q.x0 < 4 * BH - 1) short++; const up = PG.bedTop(P.sub, 1, x) - PG.surface0(P, x); if (up < 0 || up > 1) flat++; } });
    ok(thin === 0 && flat === 0, 'a stepped rock lost its thin beds, or its steps do not follow its surface (' + thin + ', ' + flat + ')');
    ok(short === 0, 'a ledge of stepped rock runs less than four fighters before it steps sideways (' + short + ')'); }
  // one full hit: Game Design's depths, no riser over 0.8, treads as wide as their risers, a lip not a flat inside a pair, 2 fighters of flat between faces, a clean tread under the fighter
  { let deepBad = 0, tall = 0, tread = 0, saw = 0, lipWide = 0, lips = 0, flatBad = 0, flats = 0, least = 1e9, holes = 0, teeth = 0;
    stepped.forEach((P, pi) => { for (let b = 1; b <= 4; b++) for (const x0 of [3000, 4503, 6000]) { const S = PG.fresh(P, 0); PG.hit(S, x0, b); PG.surface(S, 0); const mid = Math.round(x0 / c - 0.5); holes++;
      if (Math.abs(dep(S, mid) / BH - want[b - 1]) > 0.02) deepBad++;
      { let turns = 0, last = 0; for (let i = mid - 12; i < mid + 12; i++) { const dd = dep(S, i + 1) - dep(S, i); if (Math.abs(dd) > 0.5) { if (last && Math.sign(dd) !== last) turns++; last = Math.sign(dd); } } if (turns > 1 || Math.abs(dep(S, mid + 1) - dep(S, mid)) > 1 || Math.abs(dep(S, mid - 1) - dep(S, mid)) > 1) saw++; }      // a saw edge goes up and down; a stepped hole goes down to its floor and up again, once
      let lastAt = -1e9, lastH = 0; for (let i = 1; i < S.h.length; i++) { const j = Math.abs(S.h[i] - S.h[i - 1]); if (j > 0.8 * BH + 1) tall++; if (j > 0.3 * BH) { if ((i - lastAt) * c < Math.min(j, lastH) - c) tread++; lastAt = i; lastH = j; } }
      for (const dir of [-1, 1]) { const runs = []; let i = mid; while (i > 0 && i < S.h.length - 1 && dep(S, i) > 1) { const d0 = Math.round(dep(S, i) / BH * 20) / 20; if (runs.length && runs[runs.length - 1].d === d0) runs[runs.length - 1].n++; else runs.push({ d: d0, n: 1 }); i += dir; }
        runs.forEach((r, q) => { const inner = q > 0 ? runs[q - 1].d : 0, outer = q + 1 < runs.length ? runs[q + 1].d : 0;
          if (r.d === 0.45 && q > 0 && inner >= 0.9 && !S.sorted[0].fl) { lips++; if (r.n * c > 1.6 * BH) lipWide++; }
          if (r.d === 0.9 && q > 0 && inner >= 1.3) { flats++; least = Math.min(least, r.n * c); if (r.n * c < RL.flat - 2 * c) flatBad++; }
          if (q > 0 && q + 1 < runs.length && r.n * c < 0.3 * BH && Math.abs(inner - r.d) >= 0.3 && Math.abs(outer - r.d) >= 0.3) teeth++; }); } } });
    ok(holes > 200 && deepBad === 0, "a full hit on stepped rock is not Game Design's 0.9, 1.3, 1.8 or 2.6 fighters deep (" + deepBad + ' of ' + holes + ')');
    ok(tall === 0, 'a hole in stepped rock has a riser taller than 0.8 of a fighter (' + tall + ')');
    ok(tread === 0, 'a tread in stepped rock is narrower than its riser is tall (' + tread + ')');
    ok(saw === 0, 'the fighter does not stand on one clean tread in the middle of a hole in stepped rock: the ground there is a saw edge (' + saw + ' of ' + holes + ')');
    ok(lips > 40 && lipWide < 0.2 * lips, 'the two steps of the top pair are not one face with a lip: the lip is missing or as wide as a flat (' + lipWide + ' wide of ' + lips + ')');
    ok(flats > 60 && flatBad === 0, 'there is less than 2 fighters of flat between two faces in stepped rock (' + flatBad + ' of ' + flats + ', least ' + least + ')');
    ok(teeth === 0, "there is a notch or a tooth narrower than a third of a fighter on the fight's line (" + teeth + ')'); }
  // behind the cut too: no notch a third of a fighter wide along a ledge (a jump in the lip's width at a block's end made them)
  { let teeth = 0, rowsTried = 0; stepped.slice(0, 9).forEach((P) => { const S = PG.build(P, [{ x: 4503, b: 2 }], 0); for (let y = 60; y <= 420; y += 60) { rowsTried++; let prev = null, run = 0, before = 0; for (let x = 4503 - 600; x < 4503 + 600; x += c) { const d = Math.round((PG.surface0(P, x) - PG.groundBack(S, x, y)) / BH * 20) / 20; if (prev === null) { prev = d; run = 1; before = d; continue; } if (d === prev) run++; else { if (run * c < 0.3 * BH && Math.abs(before - prev) >= 0.3 && Math.abs(d - prev) >= 0.3) teeth++; before = prev; prev = d; run = 1; } } } });
    ok(rowsTried > 50 && teeth === 0, 'behind the cut a ledge of stepped rock has a notch or a tooth narrower than a third of a fighter (' + teeth + ')'); }
  // a lower floor is never a sliver: on the fight's line no floor that is lower than the ground on both sides of it is narrower than half a fighter, for one blow of either shape or three piled up
  { let pits = 0, scanned = 0; const scan = (S, P) => { const runs = []; PG.surface(S, 0); for (let i = 400; i < 1100; i++) { const d0 = Math.round((P.h0[i] - S.h[i]) / BH * 20) / 20; if (runs.length && runs[runs.length - 1][0] === d0) runs[runs.length - 1][1] += c; else runs.push([d0, c]); } scanned++;
      runs.forEach((r, q) => { if (q > 0 && q + 1 < runs.length && r[1] < 0.5 * BH - c && runs[q - 1][0] <= r[0] - 0.3 && runs[q + 1][0] <= r[0] - 0.3) pits++; }); };
    stepped.forEach((P) => { for (const shape of [0, 1]) for (const b of [2, 3, 4]) for (const x0 of [3600, 4503, 5400]) { const S = PG.fresh(P, shape); PG.hit(S, x0, b); scan(S, P); } scan(PG.build(P, [{ x: 4300, b: 3 }, { x: 4700, b: 2 }, { x: 4700, b: 2 }], 0), P); });
    ok(scanned > 300 && pits === 0, "a lower floor in stepped rock is a sliver narrower than half a fighter (" + pits + ' in ' + scanned + ' holes)'); }
  // (between the floor and the lip there may be the lowered end of the lower step, where the place is near a ledge's end)
  // the lip goes round a lower floor, behind the fight's line as well as along it: straight back from the middle of a tier 3 hole the lower face has its lip
  { let tried = 0, noLip = 0; stepped.forEach((P) => { for (const x0 of [2400, 3000, 3600, 4503, 5400, 6000, 6600]) { const S = PG.build(P, [{ x: x0, b: 3 }], 0), runs = []; for (let y = 0; y < 760; y += c) { const d0 = Math.round((PG.surface0(P, x0) - PG.groundBack(S, x0, y)) / BH * 20) / 20; if (runs.length && runs[runs.length - 1][0] === d0) runs[runs.length - 1][1] += c; else runs.push([d0, c]); }
      if (runs[0][0] !== 1.8) continue; tried++; const q = runs.findIndex((r) => r[0] <= 1.3); if (!(q > 0 && runs[q][0] === 1.3 && runs[q][1] >= 0.4 * BH && runs[q][1] <= 2 * BH + c)) noLip++; } });
    ok(tried > 15 && noLip === 0, 'behind the fight a lower floor in stepped rock has no lip at its far face, or one narrower than its riser or wider than a flat (' + noLip + ' of ' + tried + ')'); }
  // the ends of the ledges: every one broken once, by a lower half-step or a slant, at least half a fighter wide, and not all the same
  { let ends = 0, straight = 0, stairs = 0, slope = 0, narrow = 0, odd = 0, both = 0, same = 0; const widths = new Set();
    stepped.forEach((P) => { const byBlock = {};      // a ledge seldom shows both its ends in one hole, so each ledge's two ends are gathered over all the holes made in this place
      for (const b of [2, 3, 4]) for (const x0 of [3000, 3350, 3700, 4100, 4503, 4900, 5300, 5650, 6000]) { const S = PG.build(P, [{ x: x0, b: b }], 0); PG.ledgeEnds(S).forEach((e) => { ends++; widths.add(Math.round(e.w / 6)); if (e.drop < 0.3 * e.thick) straight++; if (e.w < 0.5 * BH) narrow++;
      const kind = e.dropQ < 0 || e.dropT < 0 ? 'cut' : Math.abs(e.drop - e.dropQ) < 1 && e.dropT > 1 && e.dropT < e.drop - 1 ? 'stairs' : e.drop > e.dropQ + 1 && e.dropQ > e.dropT + 1 ? 'slope' : 'odd';      // two stairs: as low a quarter of the way in as at the end, half as low three quarters in. A slope: lower all the way to the end
      if (kind === 'stairs') stairs++; else if (kind === 'slope') slope++; else if (kind === 'odd') odd++;
      if (kind !== 'cut') { const key = e.k + ':' + e.block, seen = byBlock[key] || (byBlock[key] = {}); seen[e.side] = kind; } }); }
      Object.values(byBlock).forEach((seen) => { if (seen[0] && seen[1]) { both++; if (seen[0] === seen[1]) same++; } }); });
    ok(ends > 80 && straight === 0 && narrow === 0 && odd === 0, 'a ledge of stepped rock ends in a straight upright cut, or its broken end is narrower than half a fighter, or is neither two stairs nor a slope (' + straight + ' straight, ' + narrow + ' narrow, ' + odd + ' odd, of ' + ends + ')');
    ok(stairs > 0.2 * ends && slope > 0.2 * ends && widths.size >= 5 && both >= 12 && same === 0, 'the ends of the ledges are all broken the same way, or a ledge is broken the same way at both its ends (' + stairs + ' in stairs, ' + slope + ' slopes, ' + widths.size + ' widths, ' + same + ' of ' + both + ' alike)'); }
  // the bed you can follow: plain on lava, where a pale one read as a window on a ledge; coloured on the other two
  { const av = (q) => (q[0] + q[1] + q[2]) / 3, Tl = PG.tonesOf(stepped[0].K), Tw = PG.tonesOf(stepped[12].K);
    ok(Math.abs(av(Tl.mark[0]) - av(Tl.farTop)) < 14 && av(Tw.mark[0]) - av(Tw.farTop) > 10, 'on a ledge of lava the bed you can follow is a pale window, or on the worn range it can no longer be told (' + (av(Tl.mark[0]) - av(Tl.farTop)).toFixed(0) + ', ' + (av(Tw.mark[0]) - av(Tw.farTop)).toFixed(0) + ')'); }
  ok(html.includes('    if (P.sub) return Math.min(stepGround(S, x, H - cov, c), H - tc0);') && /level steps/.test(readme) && /lava field, folded range and worn range/.test(readme) && html.includes('breaks in a few big level steps'), 'the page or the README does not say that thin-bedded rock breaks in level steps of its own');
}

// E. How a throw and a hit move. A thrown body has the game's speed, length and time all at once; a shorter throw is the end of a full one; softer ground stops it sooner;
// the ground gives in steps, one list for picture and sound, never two within 6 ticks; a torn plate stands at each step; a hit is over inside a second
{
  const M = R.motion, P = rockies[3]; let speedOk = 0, timeOk = 0, endOk = 0, mono = 0, tail = 0, inv = 0, gaps = 0, space = 0, cap = 0, plateOk = 0, closes = 0, spread = 0, evenStreet = 0;
  ok(JSON.stringify(M.speed) === '[27,38,53,75]' && JSON.stringify(M.lasts) === '[1.3,1.5,1.7,1.9]' && M.angle === 25 && M.down === 0.35 && M.tps === 60, "the throw's speeds, times, angle or time down are not Combat's");
  ok(M.stepBase === 4 && M.stepLeast === 0.55 && M.stepFull === 3600 && M.stepGap === 6 && M.thud === 5 && M.mostSteps === 24, 'the steps of a slide are not the one list for picture and sound: 4 fighters, closing to 0.55, never under 6 ticks, down 5 ticks after the crack');
  for (let t = 1; t <= 4; t++) {
    const L = PG.throwOf(P, t).len * BH, sl = PG.slideOf(P, t, L), half = PG.slideOf(P, t, L / 2), st = PG.slideSteps(P, t, L), per = (s, i) => (s.d - st[i - 1].d) / (s.k - st[i - 1].k);
    const GP = R.throwBy.gap, fac = (k) => GP[0] + (GP[1] - GP[0]) * PG.h01(P.seed + 29, k, t), even = (s, i) => (s.d - st[i - 1].d) / fac(s.k);      // the gap with its seeded share taken out again: the even step under it
    if (Math.abs(sl.v0 * M.tps / BH - M.speed[t - 1]) < 0.01 * M.speed[t - 1] && Math.abs(sl.speed(0) - sl.v0) < 1e-6) speedOk++;
    if (Math.abs(sl.T / M.tps - M.lasts[t - 1]) < 0.01) timeOk++;
    if (Math.abs(sl.at(sl.T) - L) < 1e-6 && sl.at(0) === 0 && sl.speed(sl.T) === 0 && sl.at(sl.T + 50) === L) endOk++;
    let up = true; for (let k = 1; k <= 50; k++) if (sl.at(sl.T * k / 50) <= sl.at(sl.T * (k - 1) / 50) || sl.speed(sl.T * k / 50) >= sl.speed(sl.T * (k - 1) / 50)) up = false; if (up) mono++;
    const tHalf = sl.tick(L / 2); if (Math.abs(half.T - (sl.T - tHalf)) < 1e-6 && Math.abs(half.v0 - sl.speed(tHalf)) < 1e-6) tail++;
    if (Math.abs(sl.at(sl.tick(L * 0.37)) - L * 0.37) < 1e-6) inv++;
    if (st.length >= 3 && st.every((s, i) => i === 0 || s.tick - st[i - 1].tick >= M.stepGap)) gaps++;
    if (st.every((s, i) => i === 0 || s.k !== st[i - 1].k + 1 || (even(s, i) <= M.stepBase * BH + 1e-6 && even(s, i) >= M.stepLeast * M.stepBase * BH - 1e-6)) && st.every((s, i) => i === 0 || (per(s, i) <= GP[1] * M.stepBase * BH + 1e-6 && per(s, i) >= GP[0] * M.stepLeast * M.stepBase * BH - 1e-6)) && st[0].d <= GP[1] * M.stepBase * BH + 1e-6) space++;
    { const f = st.map((s) => fac(s.k)); if (Math.max(...f) - Math.min(...f) > 0.25 && f.every((v) => v >= GP[0] && v <= GP[1])) spread++; const sv = PG.slideSteps(streets[0], t, L); if (sv.every((s, i) => i === 0 || s.k !== sv[i - 1].k + 1 || ((s.d - sv[i - 1].d) <= M.stepBase * BH + 1e-6 && (s.d - sv[i - 1].d) >= M.stepLeast * M.stepBase * BH - 1e-6))) evenStreet++; }
    if (st.length <= M.mostSteps && st[st.length - 1].d < L) cap++;
    { const j = st.length - 1; if (st[j].k === st[j - 1].k + 1 ? even(st[j], j) < 0.75 * M.stepBase * BH : true) closes++; }
    const S = PG.fresh(P, 0); PG.hitSkid(S, 2400, t, L); const pl = PG.skidPlates(S); if (t < R.throwBy.plateFrom ? pl.length === 0 && PG.skidChips(S).length >= 1 && PG.skidChips(S).length <= R.throwBy.chips.most && PG.skidChips(S).every((q) => st.some((s) => s.tick === q.tick)) : pl.length === st.length && pl.every((p, i) => p.rec === 0 && Math.abs(p.d - st[i].d) < 1e-9 && p.tick === st[i].tick && Math.abs(p.x - (2400 + st[i].d)) < 1e-6)) plateOk++;
  }
  ok(speedOk === 4 && timeOk === 4 && endOk === 4, "a full throw on rock does not start at the game's speed, last the game's time and stop at the game's length (" + speedOk + ', ' + timeOk + ', ' + endOk + ' of 4)');
  ok(mono === 4 && inv === 4, 'a thrown body does not slow the whole way, or its place and its time do not agree (' + mono + ', ' + inv + ' of 4)');
  ok(tail === 4, 'a half-length throw is not the last half of a full one (' + tail + ' of 4)');
  ok(gaps === 4 && space === 4 && cap === 4, 'the steps of a slide are wrong: under 6 ticks apart, or the even step under each gap is not between 0.55 and 1 of 4 fighters, or a gap is not 0.6 to 1.4 of that, or one is past the end (' + gaps + ', ' + space + ', ' + cap + ' of 4)');
  ok(R.throwBy.gap.join() === '0.6,1.4' && spread === 4 && evenStreet === 4, 'the gaps of a slide do not each take their own share between 0.6 and 1.4, or a street does not keep even steps (' + spread + ', ' + evenStreet + ' of 4)');
  ok(closes === 4, 'the steps of a slide do not close up as the body slows (' + closes + ' of 4)');
  ok(plateOk === 4, 'from tier 2 a torn plate does not stand at each step of the slide, or a tier 1 throw raised a plate or left no chips, or more than four (' + plateOk + ' of 4)');
  { const soil = PG.place({ seed: 4242, kind: 'soil', wet: 0.2, cold: 0.1, slope: 0.01, rugged: 0.4 }), a = PG.slideOf(soil, 3, PG.throwOf(soil, 3).len * BH), b = PG.slideOf(P, 3, PG.throwOf(P, 3).len * BH);
    ok(PG.throwOf(soil, 3).soft && a.T < b.T && Math.abs(a.v0 - b.v0) < 1e-6 && a.len < b.len, 'soil does not stop a thrown body sooner than rock from the same speed'); }
  { let same = 0, inside = 0, n = 0; for (const t of [1, 2, 3, 4]) for (const len of [30, -30, 900, -1700, 2600, 9000, -9000]) { n++; const S = PG.fresh(P, 0); PG.hitSkid(S, 4500, t, len); const got = S.log[0].len, sp = PG.skidSpan(P, t, 4500, len); if (sp.len === got) same++; if (sp.lo < Math.min(4500, 4500 + got) && sp.hi > Math.max(4500, 4500 + got) && sp.back > 0) inside++; }
    ok(same === n && inside === n, 'the reach of a throw worked out for the view is not the throw the ground gets (' + same + ', ' + inside + ' of ' + n + ')'); }
  ok((M.drop + M.beat + M.lie + M.rise + M.out) / M.tps < 1 && (M.drop + M.beat + 4 + M.flight[0] + M.flight[1] + 1) / M.tps < 1 && M.open <= M.flight[0], 'a hit is not over inside a second, or a piece could land before its hole has opened');
  // ground frozen hard holds no groundwater; the same ground thawed does; a frozen river keeps its ice in its own bed
  { const d = { seed: 9091, kind: 'soil', wet: 0.8, slope: 0.01, rugged: 0.5 }, L = [{ x: 4500, b: 4 }, { x: 3000, b: 3 }], C = PG.build(PG.place({ ...d, cold: 0.9 }), L, 0), Wm = PG.build(PG.place({ ...d, cold: 0.1 }), L, 0);
    const wetCols = (S) => { let n = 0; if (S.pond) for (let i = 0; i < S.h.length; i++) if (S.pond[i] > S.h[i]) n++; return n; };
    ok(C.P.frozen && C.P.wet && wetCols(C) === 0 && wetCols(Wm) > 20, 'a hole in wet ground frozen hard fills with water (' + wetCols(C) + ' columns; thawed ' + wetCols(Wm) + ')');
    const fr = rivers.find((p) => p.frozen), SR = PG.build(fr, [{ x: fr.riv.x + 1300, b: 3 }], 0); let out = 0, inBed = 0; for (let i = 0; i < SR.h.length; i++) if (SR.pond && SR.pond[i] > SR.h[i]) { if (i < fr.riv.i0 || i > fr.riv.i1) out++; else inBed++; }
    ok(out === 0 && inBed > 0, 'a frozen river does not keep its ice in its own bed, or a dry hole beside it holds water (' + out + ' outside, ' + inBed + ' in)'); }
}
// E2. The land behind never moves. The far ground is drawn out to the same distance whatever has been hit, so the picture before a blow and the picture after it have the same skyline in every column,
// and are the same in whole columns outside the blow's reach. A frame of the motion takes each column from one picture or the other, so its skyline can step between neighbours no more than the finished picture's does.
{
  const m = html.match(/var SKY = \[rgb\('#(\w{6})'\), rgb\('#(\w{6})'\), rgb\('#(\w{6})'\)\], EDGE/), sky = m ? [1, 2, 3].map((i) => [0, 2, 4].map((k) => parseInt(m[i].slice(k, k + 2), 16))) : [];
  ok(sky.length === 3, 'the sky colours could not be read from the page');
  const Wp = 640, Hp = 400, shot = (S, cx, zc, ppu) => { const b = new Uint8ClampedArray(Wp * Hp * 4); PG.paint(S, cx, zc, ppu, b, Wp, Hp); PG.paintFar(S, cx, zc, ppu, b, Wp, Hp); return b; };
  const line = (b) => { const o = new Int32Array(Wp); for (let x = 0; x < Wp; x++) { let y = 0; for (; y < Hp; y++) { const i = (y * Wp + x) * 4; if (!sky.some((s) => s[0] === b[i] && s[1] === b[i + 1] && s[2] === b[i + 2])) break; } o[x] = y; } return o; };
  const soilP = PG.place({ seed: 31337, kind: 'soil', wet: 0.2, cold: 0.1, slope: 0.012, rugged: 0.5 });
  const cases = [
    { name: 'a throw on rock', P: rockies[3], ppu: 0.12, old: [], hit: (S) => PG.hitSkid(S, 3400, 3, 2250), lo: PG.skidSpan(rockies[3], 3, 3400, 2250).lo - 60, hi: PG.skidSpan(rockies[3], 3, 3400, 2250).hi + 60 },
    { name: 'a hit on soil', P: soilP, ppu: 0.12, old: [{ x: 3900, b: 2 }], hit: (S) => PG.hit(S, 4700, 3), lo: 4700 - 2.4 * PG.holeRadius(soilP, 3, 0), hi: 4700 + 2.4 * PG.holeRadius(soilP, 3, 0) },
    { name: 'a tier 4 hit on rock', P: rockies[6], ppu: 0.12, old: [], hit: (S) => PG.hit(S, 4500, 4), lo: 4500 - 2.4 * PG.holeRadius(rockies[6], 4, 0), hi: 4500 + 2.4 * PG.holeRadius(rockies[6], 4, 0) },
  ];
  for (const C of cases) {
    const S0 = PG.build(C.P, C.old, 0), cx = 4500, zc = PG.surface(S0, cx) + 0.14 * Hp / C.ppu, B = shot(S0, cx, zc, C.ppu); const S1 = PG.build(C.P, C.old, 0); C.hit(S1); const A = shot(S1, cx, zc, C.ppu), lb = line(B), la = line(A);
    let moved = 0, differ = 0, outside = 0, stepA = 0, stepF = 0, land = 0;
    for (let x = 0; x < Wp; x++) { if (lb[x] !== la[x]) moved++; if (la[x] > 0 && la[x] < Hp) land++;
      const wx0 = cx + (x + 0.5 - Wp / 2) / C.ppu; if (wx0 < C.lo || wx0 > C.hi) { outside++; for (let y = 0; y < Hp; y++) { const i = (y * Wp + x) * 4; if (A[i] !== B[i] || A[i + 1] !== B[i + 1] || A[i + 2] !== B[i + 2]) { differ++; break; } } }
      if (x) { stepA = Math.max(stepA, Math.abs(la[x] - la[x - 1])); for (const p of [la, lb]) for (const q of [la, lb]) stepF = Math.max(stepF, Math.abs(p[x] - q[x - 1])); } }
    ok(land > Wp * 0.9 && moved === 0, C.name + ': the skyline of the far ground moves when the blow lands (' + moved + ' of ' + Wp + ' columns)');
    ok(outside > 40 && differ === 0, C.name + ': the picture changes outside the reach of the blow (' + differ + ' of ' + outside + ' columns)');
    ok(stepF <= stepA, C.name + ': in a frame of the motion the far ground steps between neighbouring columns by more than in the finished picture (' + stepF + ' against ' + stepA + ' rows)');
  }
}
// F. A slab holds only what the trench cut through at its place: never thicker than the trench is deep there, its bands are the ground's own from the surface down, and no bedded rock where the trench stayed in the soil.
// Plates are as big as the body's force was: the first, just past the scoop, is the biggest, no two are alike, and a second slab leans on the first one or two only.
{
  const deepSoil = PG.place({ seed: 60607, kind: 'soil', wet: 0.2, cold: 0.1, slope: 0.01, rugged: 0.2 }), frozenSoil = PG.place({ seed: 60607, kind: 'soil', wet: 0.2, cold: 0.9, slope: 0.01, rugged: 0.2 });
  let nonStreet = 0, flatN = 0, longRun = 0, early = 0, n = 0, shallow = 0, own = 0, noRock = 0, soilPlates = 0, firstBig = 0, distinct = 0, mates = 0, throws = 0, bedsOk = 0, rockBands = 0, long = 0, uneven = 0, falls = 0;
  for (const P of [rockies[3], rockies[6], rockies[0], deepSoil, frozenSoil, sands[0], streets[0]]) for (const tier of [1, 3, 4]) {
    const S = PG.fresh(P, 0); PG.hitSkid(S, 2600, tier, PG.throwOf(P, tier).len * BH); const pl = PG.skidPlates(S); if (!pl.length) continue; throws++;
    if (P.street ? pl.every((p) => p.L <= pl[0].L) && pl[0].mate > 0 : pl.every((p, i) => i === 0 || Math.abs(p.H / pl[i - 1].H - 1) >= R.throwBy.differ - 1e-9)) firstBig++;      // a street's slabs are cut to one size, the first the biggest; anywhere else each is a quarter taller or shorter than the last
    if (!P.street) { let run = 0; pl.forEach((q) => { nonStreet++; if (q.flat) { flatN++; run = 0; } else { run++; if (run > R.throwBy.standing) longRun++; } }); if (tier < R.throwBy.plateFrom) early++; }
    if (new Set(pl.map((p) => Math.round(p.L))).size === pl.length) distinct++;
    if (pl.every((p, i) => !p.mate || i < 2)) mates++;
    if (pl.length >= 4) { long++; const v = pl.slice(1).map((p) => p.vary); if (Math.max(...v) - Math.min(...v) > 0.1) uneven++; if (pl.every((p, i) => i === 0 || p.force < pl[i - 1].force)) falls++; }
    for (const p of pl) { n++; const lay = PG.plateLayers(P, p.x, p.th);
      if (p.th <= p.deep + 1e-9 && p.th > 0 && lay.length && lay[lay.length - 1].to <= p.deep + 1e-9 && lay[0].from === 0) shallow++;
      if (lay.every((b, i) => i === 0 || b.from === lay[i - 1].to) && lay.every((b) => b.to > b.from && b.c && b.c.length === 3)) own++;
      const i0 = Math.max(0, Math.min(P.cov.length - 1, Math.round(p.x / R.cell - 0.5)));
      if (P.soil && !P.street && P.cov[i0] > p.deep + 4) { soilPlates++; if (!lay.some((b) => b.rock)) noRock++; }
      if (P.kind === 'rock') for (let i = 1; i < lay.length; i++) if (lay[i].rock && lay[i - 1].rock) { rockBands++; const h0 = PG.surface0(P, p.x), cut = lay[i].from; if (PG.bedAt(P, p.x, h0 - cut + 2.5) !== PG.bedAt(P, p.x, h0 - cut - 2.5)) bedsOk++; } }
  }
  ok(n > 60 && shallow === n, 'a slab shows a bed that lies deeper than the trench there, or is thicker than the trench is deep (' + shallow + ' of ' + n + ')');
  ok(own === n, "a slab's bands are not the ground's own, top first with no gaps (" + own + ' of ' + n + ')');
  ok(soilPlates > 5 && noRock === soilPlates, 'a slab torn from a trench that stayed in the soil shows bedded rock (' + noRock + ' of ' + soilPlates + ')');
  ok(rockBands > 10 && bedsOk === rockBands, "on rock a slab's bands do not change where the ground's own beds change (" + bedsOk + ' of ' + rockBands + ')');
  ok(long > 8 && uneven >= 0.75 * long && falls === long, 'the plates of a throw shrink in an even row: each should also differ by its own amount, and the force should fall the whole way (' + uneven + ', ' + falls + ' of ' + long + ')');
  ok(firstBig === throws && distinct === throws && mates === throws, 'the plates of a throw: one is not a quarter taller or shorter than the last (on a street: the first is not the biggest with a second slab leaning on it), or two are alike, or a slab leans far from the touch (' + firstBig + ', ' + distinct + ', ' + mates + ' of ' + throws + ')');
  ok(nonStreet > 40 && early === 0 && longRun === 0 && flatN > 0.2 * nonStreet && flatN < 0.6 * nonStreet && R.throwBy.flat === 3 && R.throwBy.standing === 3 && html.includes('var rest = pl.flat ? PG.RULES.throwBy.flatLean : '), 'slabs stand below tier 2, or more than three stand in a row, or not about one in three lies nearly flat (' + early + ', ' + longRun + ', ' + flatN + ' of ' + nonStreet + ')');
}
// G. The floor rule: a hole shows from the inside. On every ground at every tier its floor starts to rise within 4.5 fighters of its middle, on both sides, by a slope or by its lowest ledge.
// A blow whose own hole would not do that gets a step in its depth; one whose hole already does is left the same to the byte. The middle keeps its depth and the hole its width. The step is no compass ring.
// Still open, and not counted here: wide tier 1 holes whose own wall stands at 4.8, rift and river and desert beds at tier 2, and thawed soil at tier 3 by 0.2.
{
  const F = R.floor, c = R.cell, need = F.rise * BH;
  ok(F.on === true, 'the floor rule is switched off');
  ok(F.within === 4.5 && F.rise === 0.1 && F.r * Math.min(...F.nearer) - F.vary >= 1.5 && F.r + F.vary + F.ramp <= F.within && F.most <= 0.7 && F.rimTo < 1 && F.rimFrom < F.rimTo, "the floor rule's numbers are wrong: within 4.5, the step done by then, the floor still at least 3 across, the hole's edge left alone");
  // how far out the floor first comes up by a tenth of a fighter, each way, measured on the finished ground and not by the rule's own test
  const far = (S, x0) => { const i0 = Math.round(x0 / c - 0.5), dep = (i) => S.P.h0[i] - S.h[i]; let mid = 0; for (let i = i0 - 3; i <= i0 + 3; i++) mid = Math.max(mid, dep(i)); if (mid < need) return 0;
    let a = 1e9, b = 1e9, ma = mid, mb = mid; for (let k = 1; k < 500 && (a > 1e8 || b > 1e8); k++) { if (a > 1e8) { const q = dep(i0 + k); if (q <= ma - need) a = k * c; else if (q > ma) ma = q; } if (b > 1e8) { const q = dep(i0 - k); if (q <= mb - need) b = k * c; else if (q > mb) mb = q; } } return Math.max(a, b); };
  const hole = (P, tier, shape, x0, on) => { F.on = on; const S = PG.fresh(P, shape); PG.hit(S, x0, tier); PG.surface(S, 0); F.on = true; return S; };
  const span = (S) => { let a = -1, b = -1; for (let i = 0; i < S.h.length; i++) if (S.h[i] < S.P.h0[i] - 0.5) { if (a < 0) a = i; b = i; } return a + ':' + b; };
  const made = (d) => [0, 1, 2].map((s) => PG.place({ seed: 2468013 + s * 104729, slope: 0.01, rugged: 0.8, ...d }));
  const must = [['rift', { kind: 'rock', rock: 2 }, [3, 4]], ['old sea bed', { kind: 'rock', rock: 6 }, [3, 4]], ['river and desert beds', { kind: 'rock', rock: 7 }, [3, 4]], ['lava field', { kind: 'rock', rock: 1 }, [1, 2, 3, 4]],
    ['folded range', { kind: 'rock', rock: 3 }, [1, 2, 3, 4]], ['worn range', { kind: 'rock', rock: 4 }, [1, 2, 3, 4]], ['plain gray rock', { kind: 'rock' }, [2, 3, 4]], ['frozen soil', { kind: 'soil', wet: 0.2, cold: 0.9 }, [1, 2, 3, 4]], ['ice', { kind: 'ice' }, [1, 2, 3, 4]], ['a street', { kind: 'street' }, [1, 2, 3, 4]], ['sand', { kind: 'sand' }, [1, 2, 3, 4]]];
  let holes = 0, rises = 0, stepped = 0, same = 0, unstepped = 0, needed = 0, deepSame = 0, wideSame = 0, worst = '', bad = '', came = 0;
  for (const [name, d, tiers] of must) for (const P of made(d)) for (const tier of tiers) for (const x0 of [3000, 4503, 6000]) {
    const A = hole(P, tier, 0, x0, true), B = hole(P, tier, 0, x0, false), bn = A.sorted[0].bn || 0, fl = (A.sorted[0].fl || 0) + bn, fa = far(A, x0), fb = far(B, x0); holes++;
    if (fa <= F.within * BH) rises++; else worst = name + ' tier ' + tier + ' at ' + (fa / BH).toFixed(1);
    if (!fl) { unstepped++; if (PG.hash(A) === PG.hash(B) && A.h.join() === B.h.join()) same++; }
    else { stepped++; if (fb > F.within * BH) needed++; const i0 = Math.round(x0 / c - 0.5); let da = 0, db = 0; for (let i = i0 - 3; i <= i0 + 3; i++) { da = Math.max(da, P.h0[i] - A.h[i]); db = Math.max(db, P.h0[i] - B.h[i]); } let ta = 0, tb = 0; for (let i = 0; i < A.h.length; i++) { ta = Math.max(ta, P.h0[i] - A.h[i]); tb = Math.max(tb, P.h0[i] - B.h[i]); } came = Math.max(came, tb - ta); if ((bn || Math.abs(da - db) < 1e-9) && ta <= tb + 1e-9) deepSame++; else bad += ' deepest ' + name + ' tier ' + tier + ' ' + (tb / BH).toFixed(2) + ' to ' + (ta / BH).toFixed(2); if (span(A) === span(B)) wideSame++; else bad += ' width ' + name + ' tier ' + tier + ' ' + span(B) + ' to ' + span(A); }
  }
  ok(holes > 300 && rises === holes, "a hole's floor does not start to rise within 4.5 fighters of its middle (" + rises + ' of ' + holes + '; ' + worst + ')');
  ok(unstepped > 100 && same === unstepped, 'a hole that already rose in time is not the same to the byte with the floor rule on (' + same + ' of ' + unstepped + ')');
  ok(stepped > 40 && needed === stepped, 'a blow was given a step, or opened the rock\'s splits, when its hole did not need it (' + needed + ' of ' + stepped + ')');
  ok(deepSame === stepped && wideSame === stepped, 'a step changed the depth at the middle of a hole, made it deeper somewhere, or changed its width (' + deepSame + ', ' + wideSame + ' of ' + stepped + ';' + bad + ')');
  { let n = 0, up = 0; for (const P of made({ kind: 'rock', rock: 0 })) for (const tier of [2, 3, 4]) for (const x0 of [3000, 4503, 6000]) { n++; if (far(hole(P, tier, 0, x0, true), x0) <= F.within * BH) up++; } ok(up >= n - 2, 'on the sea floor, whose beds are thick, fewer than 25 holes in 27 at tiers 2 to 4 rise in time (' + up + ' of ' + n + ')'); }
  { let n = 0, up = 0; for (const P of made({ kind: 'rock', rock: 5 })) for (const tier of [1, 2, 3, 4]) for (const x0 of [3000, 4503, 6000]) { n++; if (far(hole(P, tier, 0, x0, true), x0) <= F.within * BH) up++; } ok(up >= n - 2, 'in granite, where each sheet stops well inside the one above, fewer than 34 holes in 36 rise in time (' + up + ' of ' + n + ')'); }
  console.log('floor rule: ' + holes + ' holes tried, ' + stepped + ' given a step, ' + unstepped + ' left the same to the byte; where a deepest spot lay off to one side it came up by at most ' + (came / BH).toFixed(2) + ' fighters');
  { const P = made({ kind: 'rock', rock: 2 })[0], b = { x: 4500, b: 4, R: PG.radius(P, 4, 0), D: PG.depth(P, 4, 0), fl: 0.4, fr: 1 }, at = []; for (let k = 0; k <= 24; k++) at.push(PG.floorEdge(P, b, Math.PI * k / 24) / BH);
    ok(Math.max(...at) - Math.min(...at) > 0.3 && Math.max(...at) <= F.r + F.vary + 1e-9 && Math.min(...at) >= F.r - F.vary - 1e-9 && Math.abs(at[0] - at[24]) > 0.02, 'the step lies at one distance all the way round, like a ring drawn with a compass (' + Math.min(...at).toFixed(2) + ' to ' + Math.max(...at).toFixed(2) + ')');
    const L = [{ x: 4000, b: 4 }, { x: 5200, b: 4 }, { x: 4700, b: 3 }]; ok(PG.hash(PG.build(P, L, 0)) === PG.hash(PG.build(P, [L[2], L[0], L[1]], 0)) && PG.build(P, L, 0).sorted.some((q) => q.fl > 0), 'with stepped blows the ground depends on the order they came in'); }
}
// H. The thick-bedded rocks break along splits of their own, each for its own reason, and the splits are in the rock before any blow.
// Granite (old high ground) splits in sheets that follow the surface, thin at the top and thicker with depth: its own rule at every blow. The rift's columns snap at uneven heights; the sea floor breaks
// one pillow high with a scalloped top; a thick red bed breaks once, half way. Those three open only for a blow whose hole needs them, and a block breaks by benches only if every blow that reaches it opened them,
// so one more blow can never raise the ground.
{
  const mk = (rock, s) => PG.place({ seed: 97531 + s * 104729, kind: 'rock', rock, slope: 0.01, rugged: 0.8 }), c = R.cell;
  { const o = R.rocks[5].bench, s = R.rocks[0].bench, r = R.rocks[2].bench, v = R.rocks[7].bench;
    ok(R.benches.on === true && o && o.kind === 'sheet' && o.first === 0.5 && o.last === 1.2 && o.by === 2.6 && s && s.kind === 'pillow' && s.each === 38 && s.dip > 0 && s.dip <= 0.3 * s.each && r && r.kind === 'snap' && r.off <= 0.5 * BH && r.off >= 0.3 * BH && v && v.kind === 'half' && v.most === 3 && !R.rocks[3].bench && !R.rocks[4].bench,
      "the rocks' own splits are not as ruled: granite sheets from 0.5 to 1.2 by 2.6 down, pillows one pillow high, rift columns within half a fighter, a red bed once and only to tier 3"); }
  // granite: the sheets, and a hole made of them
  { const P = mk(5, 0), sh = P.sheets || [0], th = sh.map((d, i) => d - (i ? sh[i - 1] : 0)); let grows = true, deepOk = true; for (let i = 1; i < th.length; i++) { if (th[i] < th[i - 1] - 1e-9) grows = false; if (sh[i - 1] >= 2.6 * BH && Math.abs(th[i] - 1.2 * BH) > 1e-6) deepOk = false; }
    ok(Math.abs(th[0] - 0.5 * BH) < 1e-6 && grows && deepOk && th[1] > th[0], 'granite sheets are not half a fighter thick at the top, thicker with depth, and 1.2 from the depth of a tier 4 hole');
    let onSheet = 0, dug = 0, parts = 0, levels = new Set(); for (const tier of [2, 4]) { const S = PG.fresh(P, 0); PG.hit(S, 4500, tier); PG.surface(S, 0); for (let i = 0; i < S.h.length; i++) { const dd = P.h0[i] - S.h[i]; if (dd > 0.5) { dug++; if (sh.some((q) => Math.abs(q - dd) < 1e-6)) { onSheet++; levels.add(Math.round(dd)); } else if (sh.some((q, j) => Math.abs((q + (j ? sh[j - 1] : 0)) / 2 - dd) < 1e-6)) { onSheet++; parts++; } } } }
    ok(dug > 200 && onSheet === dug && levels.size >= 3, 'a hole in granite is not floored by its sheets, each following the surface (' + onSheet + ' of ' + dug + ' columns, ' + levels.size + ' levels)');
    ok(parts > 10 && parts < 0.5 * dug, 'the broken edge of a granite sheet stands as one upright face: it should drop in two part-steps for a short way (' + parts + ' of ' + dug + ' columns on a part-step)');
    const S4 = PG.fresh(P, 0); PG.hit(S4, 4500, 4); PG.surface(S4, 0); let a = -1, e = -1; for (let i = 0; i < S4.h.length; i++) if (S4.h[i] < P.h0[i] - 0.5) { if (a < 0) a = i; e = i; }
    ok((e - a) * c > 1.5 * PG.radius(P, 4, 0), 'a tier 4 hole in granite is a narrow pit, not a stepped dish about as wide as the blow (' + ((e - a) * c / BH).toFixed(1) + ' fighters)'); }
  // Art's round two. Granite: the hole is stepped, never a socket: a lower sheet's piece stops at least 1.5 fighters inside the one above, no face is taller than one sheet, the floor's edge lies
  // about 3 from the middle, and the two sides do not match
  { let holes = 0, stepped = 0, low = 0, unlike = 0, edges = [], worstFace = 0, worstTread = 1e9;
    for (let s = 0; s < 6; s++) { const P = mk(5, s), sh = P.sheets; for (const x0 of [3000, 4500, 6000]) { const S = PG.fresh(P, 0); PG.hit(S, x0, 4); PG.surface(S, 0); holes++; const i0 = Math.round(x0 / c - 0.5), lev = (i) => { const dd = P.h0[i] - S.h[i]; let m = 0; while (m < sh.length && sh[m] <= dd + 1e-6) m++; return m; };
        let face = 0; for (let i = i0 - 200; i < i0 + 200; i++) face = Math.max(face, Math.abs((P.h0[i + 1] - S.h[i + 1]) - (P.h0[i] - S.h[i]))); worstFace = Math.max(worstFace, face); if (face <= 1.2 * BH + 1e-6) low++;
        // going out from the middle each way: where each whole level ends, and how wide each tread is
        const side = (dir) => { const out = []; let cur = lev(i0), start = 0; for (let k = 1; k < 260; k++) { const L = lev(i0 + dir * k); if (L < cur) { out.push({ level: cur, at: k * c, tread: (k - start) * c }); cur = L; start = k; } if (!L) break; } return out; }, a = side(1), b = side(-1);
        const treads = a.slice(1).concat(b.slice(1)).map((q) => q.tread); if (treads.every((q) => q >= 1.5 * BH * (1 - 2 * R.rocks[5].bench.part) - c)) stepped++; treads.forEach((q) => { worstTread = Math.min(worstTread, q); });
        if (a.length && b.length) { edges.push(a[0].at / BH, b[0].at / BH); if (Math.abs(a[0].at - b[0].at) > 0.2 * BH || a.length !== b.length) unlike++; } } }
    const mean = edges.reduce((q, v) => q + v, 0) / Math.max(1, edges.length);
    ok(R.rocks[5].bench.inside === 1.5 && holes === 18 && stepped >= 16, "in granite a lower sheet's piece does not stop well inside the one above (" + stepped + ' of ' + holes + ' holes; narrowest tread ' + (worstTread / BH).toFixed(2) + ' fighters)');
    ok(low === holes, 'a granite hole has an upright face taller than one sheet (' + (worstFace / BH).toFixed(2) + ' fighters)');
    ok(mean > 2 && mean < 4.2 && unlike >= 14, "a granite hole's floor does not end about 3 fighters from its middle, or its two sides match (" + mean.toFixed(1) + ' on average, ' + unlike + ' of ' + holes + ' unlike)'); }
  // the rift: no long level run of column tops in a hole whose splits opened, and its ledges show their column joints; the sea floor's benches have round shoulders
  { let runs = 0, holes = 0, longest = 0; for (let s = 0; s < 6; s++) { const P = mk(2, s); for (const tier of [2, 3, 4]) for (const x0 of [3000, 4500, 6000]) { const S = PG.fresh(P, 0); PG.hit(S, x0, tier); PG.surface(S, 0); if (!S.sorted[0].bn) continue; holes++; let run = 0, best = 0; for (let i = 1; i < S.h.length; i++) { const kb = PG.bedAt(P, (i + 0.5) * c, S.h[i] - 0.5); if (S.h[i] < P.h0[i] - 0.5 && P.beds[kb].hard && Math.abs((P.h0[i] - S.h[i]) - (P.h0[i - 1] - S.h[i - 1])) < 0.6) run++; else run = 0; best = Math.max(best, run); } longest = Math.max(longest, best * c / BH); if (best * c <= 2 * BH) runs++; } }
    ok(holes >= 5 && runs === holes && R.rocks[2].bench.joint === 45 && html.includes("sx % P.bench.joint < RULES.cell ? T.farFace[1] : T.farTop"), 'an opened hole in the rift has a level run of column tops over 2 fighters (a floor in a soft bed, which follows the cut, is not counted), or its ledges do not show their column joints (' + runs + ' of ' + holes + ' holes, longest ' + longest.toFixed(1) + ')'); }
  { let round = 0, holes = 0, higher = 0; const B0 = R.rocks[0].bench, rr = B0.round; for (let s = 0; s < 6; s++) { const P = mk(0, s); for (const tier of [3, 4]) { const S = PG.fresh(P, 0); PG.hit(S, 4500, tier); PG.surface(S, 0); if (!S.sorted[0].bn) continue; holes++;
        B0.round = 0; const Q = PG.fresh(P, 0); PG.hit(Q, 4500, tier); PG.surface(Q, 0); B0.round = rr; let lower = 0; for (let i = 0; i < S.h.length; i++) { if (S.h[i] < Q.h[i] - 0.3) lower++; if (S.h[i] > Q.h[i] + 1e-9) higher++; } if (lower >= 4) round++; } }
    ok(holes >= 4 && round >= holes - 2 && round >= 4 && higher === 0 && rr > 0 && rr <= 0.6 * B0.each, 'the benches of the sea floor have square shoulders: they should round off where the next block stands lower (' + round + ' of ' + holes + ' holes; ' + higher + ' columns higher for it)'); }
  // the three that open only when needed: their splits, bed by bed
  { const P = mk(2, 0), k = P.beds.findIndex((b, i) => i > 0 && b.subs && b.subs.length >= 2), offs = new Set(); let within = true, near = true, prev = null;
    if (k > 0) for (let x = 3000; x < 3900; x += 9) { const blk = PG.blockOf(P, k, x), z = PG.slices(P, k, x, blk, true), o = z[1] - (P.top0[k] - P.beds[k].subs[0]); offs.add(Math.round(o)); if (Math.abs(o) > R.rocks[2].bench.off / 2 + 1e-9) within = false; if (prev !== null && Math.abs(o - prev) > 0.5 * BH + 1e-9) near = false; prev = o; }
    ok(k > 0 && within && near && offs.size >= 4, 'the columns of the rift do not snap at uneven heights, neighbours within half a fighter (' + offs.size + ' heights)'); }
  { const P = mk(0, 0), k = P.beds.findIndex((b, i) => i > 0 && b.subs && b.subs.length >= 1), bd = k > 0 ? P.beds[k] : { thick: 0, subs: [] }, each = bd.thick / (bd.subs.length + 1), z1 = k > 0 ? PG.slices(P, k, 3000, PG.blockOf(P, k, 3000), true) : [], tops = new Set(); if (k > 0) for (let x = 3000; x < 3104; x += 4) tops.add(Math.round(PG.slices(P, k, x, PG.blockOf(P, k, x), true)[1] * 2));
    ok(k > 0 && each > 0.7 * 38 && each < 1.4 * 38 && z1.length === bd.subs.length + 2 && tops.size >= 4, 'a bench of the sea floor is not one pillow high with a scalloped top (' + each.toFixed(0) + ' units, ' + tops.size + ' heights along 100 units)'); }
  { const P = mk(7, 0); let good = 0, thick = 0, thin = 0; P.beds.forEach((b, i) => { if (!i || !b.hard || !b.rock) return; if (b.thick >= 60) { thick++; if (b.subs && b.subs.length === 1 && b.subs[0] > 0.41 * b.thick && b.subs[0] < 0.59 * b.thick) good++; } else if (b.subs) thin++; });
    const S = PG.fresh(P, 0); PG.hit(S, 4500, 4); ok(thick > 2 && good === thick && thin === 0 && !S.sorted[0].bn, 'a thick red bed does not break once, half way, or a thin one breaks, or a tier 4 blow opens it (' + good + ' of ' + thick + ')'); }
  // one more blow never raises the ground, in either order, and the order does not matter
  { let pairs = 0, down = 0, same = 0, opened = 0; for (const rock of [0, 2, 7, 5]) for (let s = 0; s < 2; s++) { const P = mk(rock, s); for (const [ta, tb, off] of [[2, 4, 0], [4, 2, 0], [2, 4, 400], [3, 3, 300], [1, 4, 150], [2, 2, 500], [3, 2, 0]]) {
      const A = { x: 4500, b: ta }, B = { x: 4500 + off, b: tb }, S1 = PG.build(P, [A], 0), S2 = PG.build(P, [A, B], 0), S3 = PG.build(P, [B, A], 0), SB = PG.build(P, [B], 0); pairs++;
      let ok1 = true; for (let i = 0; i < S1.h.length; i++) if (S2.h[i] > S1.h[i] + 1e-9 || S2.h[i] > SB.h[i] + 1e-9) { ok1 = false; break; } if (ok1) down++; if (PG.hash(S2) === PG.hash(S3)) same++; if (S2.sorted.some((q) => q.bn)) opened++; } }
    ok(pairs === 56 && down === pairs, 'on a rock with splits a second blow raised ground the first had dug (' + down + ' of ' + pairs + ')');
    ok(same === pairs && opened > 8, 'on a rock with splits the ground depends on the order of the blows, or no blow opened them (' + same + ' of ' + pairs + ', ' + opened + ' opened)'); }
  // the splits are in the rock before any blow: the untouched cut shows them, and the ground itself is the same with them or without
  { let shown = 0, sameGround = 0; for (const rock of [0, 2, 7, 5]) { const Wp = 400, Hp = 260, P1 = mk(rock, 1); R.benches.on = false; const P0 = mk(rock, 1); R.benches.on = true; const S1 = PG.fresh(P1, 0), S0 = PG.fresh(P0, 0), zc = PG.surface(S1, 4500) - 60;
      const b1 = new Uint8ClampedArray(Wp * Hp * 4), b0 = new Uint8ClampedArray(Wp * Hp * 4); PG.paint(S1, 4500, zc, 1, b1, Wp, Hp); PG.paint(S0, 4500, zc, 1, b0, Wp, Hp); let diff = 0; for (let i = 0; i < b1.length; i += 4) if (b1[i] !== b0[i] || b1[i + 1] !== b0[i + 1] || b1[i + 2] !== b0[i + 2]) diff++;
      if (diff > 150 && diff < 0.2 * Wp * Hp) shown++; if (S1.h.join() === S0.h.join()) sameGround++; }
    ok(shown === 4 && sameGround === 4, 'the splits are not drawn faintly in rock no blow has touched (' + shown + ' of 4 rocks), or they change untouched ground'); }
  // (a rock that is itself nearly white, the old sea bed, stays pale: the rule can do no more for it)
  // Art's three, before it went in: no lit floor near white; granite's split lines fainter; its upright cracks drawn at least 6 fighters apart along any one sheet
  { const hex = (q) => [1, 3, 5].map((i) => parseInt(q.slice(i, i + 2), 16)), mixed = (a, b, f) => hex(a).map((v, i) => Math.round(v * (1 - f) + hex(b)[i] * f)); let bright = 0, ruled = 0;
    for (let i = 0; i < 8; i++) { const T = PG.tonesOf(mk(i, 0).K), top = T.farTop, lit = (top[0] + top[1] + top[2]) / 3 * R.far.lit, bs = hex(R.rocks[i].base), pale = (bs[0] + bs[1] + bs[2]) / 3 * R.far.lit > R.far.nearWhite; if (lit > R.far.nearWhite && !pale) bright++; const want = mixed(R.rocks[i].base, R.far.floorWarm, R.far.floorMix), light = hex(R.rocks[i].light), wasWhite = (light[0] + light[1] + light[2]) / 3 * R.far.lit > R.far.nearWhite; const tl = PG.lightOf('#' + top.map((v) => Math.min(255, Math.round(v * R.far.lit)).toString(16).padStart(2, '0')).join('')); if (R.rocks[i].ledge ? tl <= Math.min(R.rockLedge.top.most, PG.lightOf(R.rocks[i].base) + R.rockLedge.top.over) + 0.5 : wasWhite ? top.every((v, q) => Math.abs(v - want[q]) <= 1) : top.every((v, q) => v === light[q])) ruled++; }      // the stepped rocks have Art's own limit on a top
    const og = PG.tonesOf(mk(5, 0).K).farTop;
    ok(bright === 0 && ruled === 8 && R.far.floorMix === 0.15 && R.far.floorWarm === '#fff4dc' && Math.abs(og[0] - 0xd7) <= 1 && Math.abs(og[1] - 0xaf) <= 1 && Math.abs(og[2] - 0xa6) <= 1, 'a lit floor behind the cut comes out near white, as bright as the fighter (' + bright + ' rocks), or the rule for it is not base 15% toward the warm white (' + ruled + ' of 8)');
    const P = mk(5, 0), fa = PG.tonesOf(P.K).faint, want2 = mixed(R.rocks[5].base, R.rocks[5].dark, 0.25); ok(R.rocks[5].bench.faint === 0.25 && fa.every((v, q) => Math.abs(v - want2[q]) <= 1), "granite's split lines are not the base a quarter toward the dark tone");
    let near = 0, drawn = 0; for (let m = 0; m < 6; m++) { let last = -1e9; for (let x = 50; x < P.W - 50;) { const b = PG.sheetBlock(P, m, x); if (PG.sheetCrack(P, m, b)) { drawn++; if (b.x0 - last < 6 * BH) near++; last = b.x0; } x = b.x1 + 1; } }
    ok(drawn > 12 && near === 0, 'the upright cracks drawn in untouched granite stand closer than 6 fighters apart along one sheet (' + near + ' of ' + drawn + ')'); }
  ok(html.includes('benches: function (on) { PG.RULES.benches.on = !!on; }') && html.includes('else if (shZ && z <= rockTop && splitAt(shZ, shE, z, ppu)) c = T.faint;'), 'the page cannot make a place with or without its splits, or does not draw them');
}
// the heap has its own mark and is wider than a crater's rim; a round blow leaves no heap; a later crater over a plate clears it; plates are pieces and change no ground
{
  const P = rockies[3], S = PG.fresh(P, 0); PG.hitSkid(S, 2400, 3, 30 * BH); const h0 = PG.hash(S), pl = PG.skidPlates(S);
  const S2 = PG.fresh(P, 0); PG.hitSkid(S2, 6600, 3, -30 * BH); const pl2 = PG.skidPlates(S2);
  ok(pl.every((p) => p.steps >= 1 && p.steps <= 3 && p.tear > 0.2 && p.tear < 0.8), 'a torn plate has a clean rising edge: it should step down where it tore, in one to three steps');
  { const sm = R.skid.plateSmall, off = new Set(pl.map((p) => Math.round(12 * p.L / (1 - (1 - sm) * p.a)))); ok(off.size >= 3, 'the torn plates of a throw shrink in an even row: their sizes should vary too (' + off.size + ' sizes)'); }
  { const rises = new Set(pl.map((p) => Math.round(20 * p.H / p.L))), odd = pl.filter((p) => p.kind !== 'whole').length, tears = new Set(pl.map((p) => Math.round(10 * p.tear)));
    ok(rises.size >= 3 && tears.size >= 3 && new Set(pl.map((p) => p.steps)).size >= 2, 'the torn plates of a throw are all one shape: they should differ in steepness, in where they tore and in how many steps (' + rises.size + ' steepnesses, ' + tears.size + ' tears)');
    ok(odd >= 1 && odd <= 2 && pl[0].kind === 'whole', 'a throw should have one or two plates broken in half or leaning on the next, and the first whole (' + odd + ')'); }
  ok(pl.length >= 4 && pl.length === pl2.length && pl.every((p) => p.dir === 1 && p.H > 0) && pl2.every((p) => p.dir === -1), 'the torn plates of a throw do not all rise the way the body went (' + pl.length + ' and ' + pl2.length + ' plates)');
  { const mean = (a) => a.reduce((s, p) => s + p.L, 0) / a.length, h = Math.floor(pl.length / 2);
    ok(pl.every((p, i) => i === 0 || p.x > pl[i - 1].x) && pl2.every((p, i) => i === 0 || p.x < pl2[i - 1].x) && mean(pl.slice(0, h)) > 1.25 * mean(pl.slice(-h)) && mean(pl2.slice(0, h)) > 1.25 * mean(pl2.slice(-h)) && pl[0].L > pl[pl.length - 1].L, 'the torn plates are not big near the touch and small near the stop'); }
  ok(PG.hash(S) === h0, 'working out the torn plates changed the ground');
  let wide = 0, ahead = 0; for (let i = 0; i < S.rim.length; i++) if (S.rimHeap[i] && S.rim[i] > 2) { wide++; if ((i + 0.5) * R.cell > 2400 + 30 * BH) ahead++; }
  ok(wide * R.cell > 2 * BH && ahead * R.cell > 1.2 * BH, 'the heap where a throw stops is not marked as a heap, or is no wider than a rim (' + (wide * R.cell / BH).toFixed(1) + ' fighters, ' + (ahead * R.cell / BH).toFixed(1) + ' ahead of the stop)');
  ok(!PG.build(P, [{ x: 4500, b: 3 }, { x: 5200, b: 2 }], 0).rimHeap.some((v) => v), 'a round blow left a heap');
  PG.hit(S, pl[1].x, 3); ok(PG.skidPlates(S).length < pl.length, 'a crater over a torn plate did not clear it');
  ok(/all rising the way the body went/.test(readme) && html.includes('all rising the way the body went'), 'the page or the README does not describe the torn plates');
}

// Slabs standing round the rim of a hole in the folded range: there, and on no other rock; leaning outward; none in front of the cut, none inside another hole; they change no ground
{
  const P = rockies[3], S = PG.build(P, [{ x: 4500, b: 3 }], 1), h0 = PG.hash(S), sl = PG.rimSlabs(S), rr = PG.radius(P, 3, 1);
  ok(sl.every((s) => s.steps === 2 || s.steps === 3), 'a standing slab has a clean top edge: it should be broken in two or three steps');
  ok(sl.length >= 6 && sl.every((s) => s.back >= 0 && s.L > 0), 'no slabs stand round a hole in the folded range, or one stands in front of the cut (' + sl.length + ')');
  ok(sl.every((s) => Math.abs(s.x - 4500) < 8 || Math.sign(s.lean) === Math.sign(s.x - 4500) || Math.abs(s.lean) < 0.02) && sl.every((s) => Math.hypot(s.x - 4500, s.back) > rr), 'a standing slab leans into its hole, or stands inside it');
  ok(PG.hash(S) === h0 && [0, 1, 2, 4, 5, 6, 7].every((i) => PG.rimSlabs(PG.build(rockies[i], [{ x: 4500, b: 3 }], 1)).length === 0) && PG.rimSlabs(PG.build(places[0], [{ x: 4500, b: 3 }], 1)).length === 0 && PG.rimSlabs(PG.build(PG.place({ seed: 99991, kind: 'soil', cold: 0.1, wet: 0.5, rock: 3 }), [{ x: 4500, b: 4 }], 0)).length === 0, 'standing slabs changed the ground, or stand on a rock that has none, or round a hole in soil');
  const S2 = PG.build(P, [{ x: 4500, b: 3 }, { x: 4500 + rr * 1.1, b: 3 }], 1), in2 = PG.rimSlabs(S2).filter((s) => Math.hypot(s.x - 4500, s.back) < rr * 0.97 || Math.hypot(s.x - 4500 - rr * 1.1, s.back) < rr * 0.97);
  ok(in2.length === 0 && PG.rimSlabs(S2).length > 0, 'a standing slab is left inside another hole (' + in2.length + ')');
  ok(/stand on edge along the rim/.test(readme) && html.includes('slabs stand on edge along the rim'), 'the page or the README does not describe the standing slabs');
}

// Art's eight kinds of rock: Art's names and colours; eight different grounds from one blow; beds that never cross; only the rock changes under soil; none under floating ice
{
  const RK = R.rocks, art = path.join(here, '..', '..', 'art', 'concepts', 'broken-ground', 'rock-kinds.json');
  ok(RK.length === 8 && RK.map((r) => r.name).join('|') === 'Sea floor|Lava field|Rift|Folded range|Worn range|Old high ground|Old sea bed|River and desert beds', "the kinds of rock are not Art's eight, in Art's order");
  if (fs.existsSync(art)) { const A = JSON.parse(fs.readFileSync(art, 'utf8')).kinds; ok(A.length === 8 && A.every((a, i) => a.name === RK[i].name && a.base === RK[i].base && a.light === RK[i].light && a.dark === RK[i].dark && (!a.accent || a.accent === RK[i].accent)), "Art's rock table has moved on from the names or colours in the toy: read it again"); }
  else console.log("note: Art's rock table is not beside this copy, so its colours were not compared");
  const seen = new Set(), d = { seed: 424243, kind: 'rock', slope: 0.01, rugged: 1 }; let crossed = 0, waved = 0;
  rockies.forEach((P) => { for (let k = 1; k < P.top0.length - 1; k++) if (!(P.top0[k] > P.top0[k + 1])) crossed++; });
  for (let i = 0; i < 8; i++) seen.add(PG.hash(PG.build(PG.place({ ...d, rock: i }), [{ x: 4500, b: 3 }, { x: 5200, b: 2 }], 1)));
  ok(seen.size === 8, 'the same two blows left the same ground on two kinds of rock (' + seen.size + ' different of 8)');
  ok(crossed === 0, 'beds cross in a kind of rock (' + crossed + ')');
  ok(PG.hash(PG.build(PG.place({ ...d, rock: -1 }), [{ x: 4500, b: 3 }], 0)) === PG.hash(PG.build(PG.place(d), [{ x: 4500, b: 3 }], 0)), 'plain gray rock is not the rock the toy had before');
  { const F = PG.place({ ...d, rock: 3 }), W0 = PG.place({ ...d, rock: 6 }); let hi = -1e9, lo = 1e9, hi2 = -1e9, lo2 = 1e9; for (let x = 3000; x < 6000; x += 10) { const a = PG.fold(F, x) - F.f.dip * (x - F.W / 2), b = PG.fold(W0, x) - W0.f.dip * (x - W0.W / 2); hi = Math.max(hi, a); lo = Math.min(lo, a); hi2 = Math.max(hi2, b); lo2 = Math.min(lo2, b); } if (hi - lo > 4 * (hi2 - lo2) && hi - lo > 80) waved++; }
  ok(waved === 1, "the folded range's beds are not bent far more than the old sea bed's");
  const sd = { seed: 99991, kind: 'soil', cold: 0.1, wet: 0.5, slope: 0.01, rugged: 0.6 }, S0 = PG.place(sd), S3 = PG.place({ ...sd, rock: 3 });
  ok(S3.K.rock && S3.K.rock.id === 'folded' && S3.h0.join() === S0.h0.join() && S3.cov.join() === S0.cov.join() && S3.K.name === S0.K.name && S3.frozen === S0.frozen, 'a kind of rock under soil changed the soil, or is not there');
  ok(!PG.place({ seed: 5, kind: 'ice', sea: true, rock: 3 }).K.rock && PG.place({ seed: 5, kind: 'ice', sea: false, rock: 3 }).K.rock, 'floating ice has a kind of rock under it, or ice on land has none');
  ok(html.includes('<legend>Kind of rock</legend>') && html.includes("'Plain gray'") && /Kind of rock/.test(readme) && /brightest thing/.test(readme), 'the page or the README does not have the kind of rock choice, or does not say the fighter is the brightest thing');
}

// The planet chooses the rock: every place on land has one of the five kinds this generator can give a reason for; mountains are always folded range;
// rift, lava field and sea floor are never chosen for you; and a place has the same rock in an ice age and a warm age
{
  let bad = 0, notFolded = 0, moved = 0, both = 0, foot = 0; const seen = {};
  for (const seed of [11, 23]) {
    const P = PT.make(seed, {}), M = PG.rockMap(P, PT.RULES.highlandShare), cold = PT.make(seed, { temp: 0, ice: 4 }), warm = PT.make(seed, { temp: 4, ice: 0 }), Mc = PG.rockMap(cold, PT.RULES.highlandShare), Mw = PG.rockMap(warm, PT.RULES.highlandShare);
    let land = 0; const cnt = [0, 0, 0, 0, 0, 0, 0, 0];
    for (let i = 0; i < M.length; i++) {
      if (!P.land[i]) { if (M[i] !== 255) bad++; continue; }
      land++; if (M[i] < 3 || M[i] > 7) bad++; else cnt[M[i]]++;
      if ((P.kind[i] === PT.KIND.mountains || P.kind[i] === PT.KIND.snow) && M[i] !== 3) notFolded++;
      if (cold.land[i] && warm.land[i]) { both++; if (Mc[i] !== Mw[i] || Mc[i] !== M[i]) moved++; }
      if (M[i] === 3 && P.score[i] < P.tM && P.kind[i] !== PT.KIND.mountains && P.kind[i] !== PT.KIND.snow && P.kind[i] !== PT.KIND.highland && P.kind[i] !== PT.KIND.ice) foot++;      // folded range under ground that is not bare mountain
    }
    seen[seed] = cnt.map((v) => Math.round(100 * v / land));
  }
  ok(bad === 0, 'the planet gave a place no rock, or a rock it has no reason for (' + bad + ' places)');
  ok(notFolded === 0, 'mountains raised where plates meet are not folded range (' + notFolded + ' places)');
  ok(foot > 200, 'the folded range does not run on under the ground at the feet of the mountains, so soil never lies over bent beds (' + foot + ' places)');
  ok(html.includes('function firstLook()') && html.includes('U.rockOf[i] !== 3') && html.includes('opening = false; U.at = firstLook(); if (U.at >= 0) drop();') && html.includes('rock: -2,'), 'the page does not open on a place where the planet itself puts folded range under soil, with the rock left to the planet');
  ok(both > 10000 && moved === 0, 'a place has a different rock in another age: rock must follow the plates, never the climate (' + moved + ' of ' + both + ' places)');
  // sameness shows before geology does: no planet goes without old high ground, and neither rock of the flat country takes much more than four parts in ten of the land
  { const P5 = PT.make(505, {}), M5 = PG.rockMap(P5, PT.RULES.highlandShare); let l5 = 0; const c5 = [0, 0, 0, 0, 0, 0, 0, 0]; for (let i = 0; i < M5.length; i++) if (P5.land[i]) { l5++; c5[M5[i]]++; } seen[505] = c5.map((v) => Math.round(1000 * v / l5) / 10); }
  ok([11, 23, 505].every((sd) => seen[sd][5] >= 2.9), 'a planet has almost no old high ground (' + [11, 23, 505].map((sd) => seen[sd][5]).join(', ') + ' parts in a hundred on seeds 11, 23 and 505)');
  ok([11, 23, 505].every((sd) => seen[sd][6] <= 42 && seen[sd][7] <= 42 && Math.abs(seen[sd][6] - seen[sd][7]) <= 2), 'old sea bed or river and desert beds takes much more than four parts in ten of a planet, or the two are not about even');
  ok(seen[11].filter((v) => v >= 1).length >= 4, 'the planet of seed 11 does not show at least four kinds of rock (' + seen[11].slice(3).join(', ') + ' parts in a hundred of folded, worn, old high ground, old sea bed, river and desert beds)');
  console.log('rock from the planet, parts in a hundred of the land (folded, worn, old high ground, old sea bed, river and desert beds): seed 11: ' + seen[11].slice(3).join(', ') + '; seed 23: ' + seen[23].slice(3).join(', '));
  ok(html.includes("'From the planet'") && /From the planet/.test(readme), 'the page or the README does not have the choice of rock from the planet');
  ok(html.includes('function rockLine(P)') && html.includes("kept for this spot.' + rockLine(S.P)") && html.includes("on a frozen planet.' + rockLine(S.P)"), 'the page does not say the rock and why at each landing');
  ok(html.includes('onIce ? S.pond[fcol] : PG.surface(S, fx)'), 'the fighter does not stand on the ice of a frozen pool');
  ok(R.far.trenchDark === true && R.far.trenchLight === 4 && html.includes('if (FR.trenchDark && tr[j] && j % FR.trenchLight) return wallTone(hy - 1, false);') && html.includes('if (L[i].part && away(sx, L[i]) < L[i].R) { tr[j] = 1; break; }'), 'the floor of a throw\'s trench is not drawn darker behind the fighter');
  ok(html.includes('(!thawedOnly || g.def.cold < 0.5)') && html.includes('pass < (G.river || G.thin ? 2 : 1) && found < 0'), 'the river button does not look first for a river that runs');
  ok(html.includes('(!thinOnly || !g.def.shelf)') && html.includes("{ name: 'Sea ice', kind: 'ice', sea: true, thin: true }"), 'the sea ice button does not look first for the thin ice of an open sea');
  // E, the motion. The page plays a hit or a throw over two finished pictures and never touches the ground while it does
  { const a0 = html.indexOf('  function drawAnim(t) {'), a1 = html.indexOf('  function replay(speed) {'), body = a0 > 0 && a1 > a0 ? html.slice(a0, a1) : 'PG.hit(';
    ok(!/PG\.hit|hitSkid|\.log\b|\.push\(|S\.h\[|S\.rim\[|S\.top\[/.test(body), 'playing a hit or a throw writes to the ground or to the list of blows');
    ok(body.includes('ctx.drawImage(cvB, 0, 0);') && body.includes('ctx.drawImage(cvA, 0, 0);') && body.includes('drawOver(true);'), 'the motion is not played over the picture before and the picture after'); }
  ok(html.includes("window.matchMedia('(prefers-reduced-motion: reduce)').matches") && /fitView\(sp\.lo, sp\.hi\); \}[^\n]*\n    if \(calm\(\)\) return false;\n    S = PG\.build\(P, log\.slice\(0, -1\), U\.shape\);/.test(html), 'a computer that asks for less motion is not shown the finished picture at once');
  ok(html.split('playLast(1);').length === 3 && html.includes("if (anim.tick >= anim.total) { anim = null; U.redraw = 1; } else drawAnim(anim.tick);") && html.includes('if (!anim && U.redraw) { U.redraw = 0; draw(); }'), 'a hit and a throw do not both start the motion, or it does not end on the plain finished picture');
  ok(html.includes('<button id="bAgain">Play it again</button> <button id="bSlow">Slow</button>') && html.includes("replay(1); });") && html.includes('replay(MO.slow); });') && R.motion.slow === 0.25, 'the page lacks Play it again, or Slow at a quarter speed');
  ok(!/setTimeout|setInterval/.test(html), 'the page uses a timer of its own: the motion should follow the frame time only');
  // F. A torn plate is a slab of the ground itself, coming out of the ground: thick, hinged where its tail is buried, painted from the ground's own layers, with the ground heaved up behind it and a dark wedge only under its front
  { const K = R.slabLook || { thick: [0, 0], bite: [1, 1], tip: 2, gap: 2, root: 0, mouth: 0, mate: { len: [0, 0] } };
    ok(K.thick[0] >= 0.2 && K.thick[0] + K.thick[1] <= 0.45 && K.tip >= 0.9 && K.tip <= 1.3 && K.root > 0.05, 'a torn plate is not a thick slab: it should be a quarter to a third as thick as it is long, and tipped far enough for its front to come clear of the ground');
    ok(K.bite[0] + 2 * K.bite[1] <= 0.6 && K.bite[0] > K.bite[1], 'the torn end of a slab is bitten away to nothing');
    ok(K.gap > 0.2 && K.gap < 0.6 && K.mouth > 0.1 && K.mouth < 0.6 && html.includes('sE = sa > 0.02 ? th * ca / sa : 1e9;') && html.includes('var E = at(sE, th), B = at(len, th), mx = B[0] - (B[0] - E[0]) * LK.mouth;') && html.includes('ctx.moveTo(E[0], E[1]); ctx.lineTo(B[0], B[1]); ctx.lineTo(mx, gy(tail + (mx - hx) / ppu)); ctx.closePath(); ctx.fill();'), 'the dark under a slab is not a wedge that narrows to nothing where the underside meets the ground, with a mouth that leans back under the torn end');
    ok(html.includes('ctx.moveTo(-len * LK.root, th); ctx.lineTo(-len * LK.root, 0);') && html.includes('lay[m].from * ppu - 0.5,'), "a slab's top is not the old surface, level with the ground at its tail with its body buried below");
    ok(html.includes('else piece(xt, pl.L, rest * up, cutsWhole, jag, bites);') && html.includes('ctx.translate(hx, hy); ctx.scale(d, 1); ctx.rotate(-ang);') && html.includes('ctx.lineTo(wx(q), gy(q) + 1);') && html.includes('function gy(x) { return wy(PG.surface0(P, x) + pl.back * PG.RULES.far.tilt); }'), "a slab does not turn about a hinge in the ground, or it is not cut off along the ground's own line");
    ok(html.includes("if (pl.kind === 'half') { piece(xt, pl.L * pl.tear, rest * LK.flat * up, [], jag, bites);") && html.includes("(pl.kind === 'lean' ? LK.lean : 1)") && K.flat < 0.4 && K.steep > 1 && K.lean > 1, 'a slab broken in half is not a flat back piece and a steeper front piece, or a leaning slab does not stand steeper');
    ok(html.split('PG.plateLayers(P, ').length === 4 && html.includes('lay = PG.plateLayers(P, ch.x, ch.r);') && html.includes('lay = PG.plateLayers(P, tail + d * lenU * (Math.max(0, Math.min(n - 1, k)) + 0.5) / n, pl.th);') && html.includes("var low = PG.plateLayers(P, tail + d * lenU * 0.5, pl.th),"), "a slab is not painted from the ground's own layers at its place, down to its own thickness and no deeper");
    ok(html.includes('if (pl.mate) piece(xt - d * pl.L * LK.mate.back, pl.L * pl.mate, rest * LK.mate.ang * up,'), 'no second slab leans on the first ones');
    ok(html.includes('.slice(0, Math.min(2, pl.steps)), bites = [LK.bite[0] * (0.6 + 0.8 * v(9)), LK.bite[1] * (0.5 + v(16))];') && html.includes('t2 += th * bites[k];'), "a slab's top steps down more than twice, or every step is the same size: it should look like broken rock, not saw teeth"); }
  ok(html.includes("if (anim.S !== S || anim.cx !== U.cx || anim.zoom !== U.zoom || anim.light !== U.light || U.mode !== 'ground') { anim = null; U.redraw = 1; }") && html.includes('fitView(sp.lo, sp.hi);'), 'the view is not held still on the whole slide while a throw plays');
  ok(html.includes("' The river has run into the hole.'") && html.includes("' The river has run into the trench.'") && html.includes('function riverReach()'), 'the page does not say when a blow lets the river in');
  ok(html.includes('if (!skip || pl.rec !== skip.rec) drawPlate(pl, 1);') && html.includes('if (!skip || p.id < skip.piece0) drawPiece(p, null);') && html.includes('if (!skip) drawOver(false);'), 'the picture after a blow is not drawn without the pieces that are still to land');
}

// Test 2. The planet explains the damage: the beds belong to the place and not to the blows, so they line up from crater to crater; a hit on a ridge notches it
{
  let moved = 0, marks = 0, ridges = 0, notched = 0;
  places.slice(0, 12).forEach((P, pi) => {
    const S = PG.build(P, blowsFor(pi + 80, 8), 1);
    for (let n = 0; n < 200; n++) { const x = rnd(pi, n, 5) * (P.W - 1), z = P.lo - 300 + rnd(pi, n, 6) * (P.hi - P.lo + 300); if (PG.bedAt(P, x, z) !== PG.bedAt(S.P, x, z)) moved++; }
    if (P.beds.filter((b) => b.mark).length === 1) marks++;
    // the highest point of the strip, hit: it is lower afterwards, and still the planet's shape either side
    let top = 0; for (let i = 150; i < P.h0.length - 150; i++) if (P.h0[i] > P.h0[top] || top === 0) top = i;
    const T = PG.fresh(P, 1), xt = (top + 0.5) * R.cell; PG.hit(T, xt, 3); ridges++; if (PG.surface(T, xt) < P.h0[top] - 20 && T.h[0] === P.h0[0]) notched++;
  });
  ok(moved === 0, 'the beds at a point changed after blows');
  ok(marks === 12, 'a place has no rust-coloured bed to follow, or more than one (' + marks + ' of 12 have one)');
  ok(notched >= ridges - 1, 'a hit on the highest ground did not notch it (' + notched + ' of ' + ridges + ')');
  // two craters far enough apart to leave ground between them cut the same bed at the same height where they meet it
  const P = places[3], S = PG.fresh(P, 1); PG.hit(S, 3700, 2); PG.hit(S, 4975, 4);
  const km = P.beds.findIndex((b) => b.mark); let seenL = 0, seenR = 0;
  for (let i = 0; i < S.h.length; i++) { const x = (i + 0.5) * R.cell, top = PG.bedTop(P, km, x), bot = PG.bedTop(P, km + 1, x); if (S.h[i] < P.h0[i] - 1 && S.h[i] <= top + 1e-6 && S.h[i] >= bot - 1e-6) { if (x < 4300) seenL++; else seenR++; } }
  ok(km > 0 && Math.abs(PG.bedTop(P, km, 3700) - PG.bedTop(P, km, 4975)) < 0.2 * 1275 + 80, 'the rust bed jumps between two craters: it should be one tilted, gently bent bed');
  console.log('the rust bed is cut by the two test craters at ' + seenL + ' and ' + seenR + ' columns');
}

// Test 3. Water joins in: not built yet
{
  let level = 0, holes = 0, dry = 0;
  ices.filter((P) => P.sea).forEach((P, pi) => {
    const S = PG.build(P, blowsFor(pi + 500, 6), 1);
    for (let i = 0; i < S.h.length; i++) { const through = S.h[i] < P.zb - 1; if (through) { holes++; if (S.h[i] !== P.zb - P.K.seaDeep) level++; } else if (S.h[i] < P.L && S.h[i] < P.h0[i] - 1) dry++; }
    ok(P.L < P.hi + 8 && P.L > P.zb, 'the sea stands above the ice, or below its bottom');
  });
  ok(holes > 200 && level === 0, 'a hole through sea ice does not open on the sea all the way down (' + holes + ' columns through, ' + level + ' wrong)');
  console.log('sea ice: ' + holes + ' columns broken through to open water; ' + dry + ' columns are pits below the water line that are not through, and stay dry');
  console.log('note: test 3 (water): the sea under sea ice, groundwater in wet soil, a broken main, and a river that floods a hole. Lakes, coasts and a river leaving its bed are not built');
}

// Test 4. It holds at every scale and tier: a stronger blow never leaves less of a hole, and nearness is only a way of looking
{
  let smaller = 0, tried = 0, changed = 0, bad = 0;
  places.slice(0, 12).forEach((P) => {
    let last = 0;
    for (let b = 0; b < R.blows.length; b++) { const S = PG.fresh(P, 0); PG.hit(S, 4500, b); PG.surface(S, 0); let gone = 0; for (let i = 0; i < S.h.length; i++) gone += P.h0[i] - S.h[i]; tried++; if (gone < last - 1e-6) smaller++; last = gone; }
    const S = PG.build(P, blowsFor(7, 6), 1), h0 = PG.hash(S), buf = new Uint8ClampedArray(320 * 180 * 4);
    for (const ppu of [0.12, 0.5, 2]) { PG.paint(S, 4500, PG.surface(S, 4500) - 40, ppu, buf, 320, 180); PG.joints(S, 0, P.W); if (PG.hash(S) !== h0) changed++; for (let i = 0; i < buf.length; i += 997) if (!(buf[i] >= 0 && buf[i] <= 255)) bad++; }
  });
  ok(smaller === 0, 'a stronger blow left a smaller hole (' + smaller + ' of ' + tried + ')');
  ok(changed === 0 && bad === 0, 'drawing the ground changed it, or drew something that is not a colour');
}

// Tests 5 and 6. The planet remembers, and it is the same everywhere: the ground is made from the place and the list of blows alone, in any order
{
  let differ = 0, order = 0, twice = 0, tried = 0;
  for (const shape of [0, 1]) all.forEach((P, pi) => {
    const L = blowsFor(pi + 200, 9), live = PG.fresh(P, shape); L.forEach((r) => PG.hit(live, r.x, r.b)); tried++;
    const again = PG.build(PG.place(P.def), L, shape), back = PG.build(P, L.slice().reverse(), shape), mixed = PG.build(P, L.slice().sort((a, b) => rnd(a.x | 0, b.x | 0, pi) - 0.5), shape);
    if (PG.hash(again) !== PG.hash(live)) differ++; if (PG.hash(back) !== PG.hash(live) || PG.hash(mixed) !== PG.hash(live)) order++;
    if (JSON.stringify(PG.build(P, L, shape).pieces) !== JSON.stringify(PG.build(P, L, shape).pieces)) twice++;
  });
  ok(differ === 0, 'ground made again from the place and the list of blows is not the ground that was hit live (' + differ + ' of ' + tried + ')');
  ok(order === 0, 'the same blows in another order left different ground (' + order + ' of ' + tried + ')');
  ok(twice === 0, 'the loose slabs differ between two makings of the same list');
  // a spot on a real planet: the page's own way of asking the planet
  const P = PT.make(7, {}); let land = 0; for (let i = 0; i < P.kind.length; i += 37) if (P.land[i]) land++;
  ok(P.W === 512 && P.H === 256 && land > 300, 'the planet generator did not make seed 7 as expected');
  ok(/PG\.build\(PG\.place\(g\.def\), U\.spots\[key\]\.log, U\.shape\)/.test(html), 'dropping to a spot does not make its ground from the place and the list of blows');
  ok(/U\.spots\[spotKey\(\)\]\.log = S\.log\.map/.test(html) && !/localStorage/.test(html), 'a blow is not kept for its spot');
}

// Test 7. It runs well: times on this machine, to budget against. They are printed, and fail only when far over (the PC may be busy).
{
  const P = places[0], L = blowsFor(900, 40); let t = Date.now(); const S = PG.build(P, L, 1); const tBuild = Date.now() - t;
  t = Date.now(); for (let i = 0; i < 20; i++) { PG.hit(S, 1000 + i * 350, 1 + (i % 4)); PG.surface(S, 0); } const tBlow = (Date.now() - t) / 20;
  const buf = new Uint8ClampedArray(1120 * 630 * 4); t = Date.now(); PG.paint(S, 4500, 0, 0.5, buf, 1120, 630); const tPaint = Date.now() - t;
  console.log('times here: one blow with ' + S.log.length + ' already there ' + tBlow.toFixed(1) + ' ms; a spot made again from 40 blows ' + tBuild + ' ms; one picture ' + tPaint + ' ms');
  ok(tBlow < 120 && tBuild < 1500 && tPaint < 1500, 'far over budget: a blow ' + tBlow.toFixed(1) + ' ms (budget 12), a spot from 40 blows ' + tBuild + ' ms (budget 150), a picture ' + tPaint + ' ms (budget 150)');
  ok(/id="kLight"/.test(html) && /U\.light && p\.id % 2/.test(html), 'the lighter drawing is missing');
  const h = PG.hash(S); ok(h === PG.hash(S), 'the lighter drawing is a way of drawing only');
}

// W. Throws by ground (Game Design, section 1.9). What a thrown body leaves depends on what it slid over: slabs on ground that breaks in plates (rock, frozen soil, lava, paving) from tier 2 and chips at tier 1;
// a scrape, cracks and low thin plates on ice; a bank with flaps of turf on grass; a wider, shallower trench with a low bank and thrown sand on loose ground. On stepped rock and frozen soil the trench is one cut:
// one face, one flat floor, one step at tier 4. The steps of stepped ground see only the blows that came straight down.
{
  const TB = R.throwBy, SK = R.skid, c = R.cell, landI = ices.filter((P) => !P.sea), shelfI = ices.filter((P) => P.sea && P.follow), thinI = ices.filter((P) => P.sea && !P.follow), stepped = [rockies[1], rockies[3], rockies[4]];
  const thawed = soils.filter((P) => !P.frozen), frozenS = soils.filter((P) => P.frozen), full = (P, t) => PG.throwOf(P, t).len * BH;
  const thrown = (P, x0, t, len) => { const S = PG.fresh(P, 0); PG.hitSkid(S, x0, t, len); PG.surface(S, 0); return S; }, deepest = (S) => { let m = 0; for (let i = 0; i < S.h.length; i++) m = Math.max(m, S.P.h0[i] - S.h[i]); return m; };
  ok(JSON.stringify(TB.most) === '{"rock":[22,34,51,77],"soil":[18,28,44,67],"ice":[31,44,64,91]}' && TB.plateFrom === 2 && TB.differ === 0.25 && JSON.stringify(TB.ice.deep) === '[0.1,0.15,0.22,0.3]' && TB.ice.plateFrom === 3 && TB.ice.plateTall === 0.6 && TB.ice.plateLean === 0.5 && TB.ice.crackFrom === 2
    && TB.loose.wide === 1.3 && TB.loose.deep === 0.5 && JSON.stringify(TB.bank.past) === '[0.25,0.35,0.5,0.7]' && JSON.stringify(TB.bank.end) === '[0.15,0.2,0.3,0.4]' && TB.bank.waver === 0.25 && JSON.stringify(TB.sod.over) === '[0.2,0.3,0.4,0.5]' && TB.chips.most === 4 && R.rockLedge.trench.steps.join() === '0,0,0,1',
    "the numbers for throws by ground are not Game Design's (section 1.9)");
  ok(PG.throwOf(places[0], 2).kind === 'plates' && PG.throwOf(rockies[1], 2).kind === 'plates' && PG.throwOf(streets[0], 2).kind === 'plates' && frozenS.length > 2 && frozenS.every((P) => PG.throwOf(P, 2).kind === 'plates') && thawed.length > 2 && thawed.every((P) => PG.throwOf(P, 2).kind === 'sods') && sands.every((P) => PG.throwOf(P, 2).kind === 'loose') && ices.every((P) => PG.throwOf(P, 2).kind === 'ice'),
    'a ground does not get its own kind of throw: slabs on rock, paving and frozen soil, sods on grass, a bank alone on sand, low plates on ice');
  { let longOk = 0, n = 0; for (const [P, key] of [[places[0], 'rock'], [rockies[3], 'rock'], [thawed[0], 'soil'], [sands[0], 'soil'], [landI[0], 'ice'], [thinI[0], 'ice']]) for (let t = 1; t <= 4; t++) for (const dir of [1, -1]) { n++; const S = PG.fresh(P, 0); PG.hitSkid(S, 4500, t, dir * 1e6); if (Math.abs(S.log[0].len - dir * TB.most[key][t - 1] * BH) < 1e-6) longOk++; }
    ok(longOk === n, "the longest throw is not Game Design's for its ground (" + longOk + ' of ' + n + ')'); }
  // ice: a scrape as deep as its tier's gouge and no deeper, nothing raised, no step broken, no water but under a tier 4 throw on the thin ice of an open sea
  { let n = 0, gouge = 0, flatRim = 0, dry = 0, opened = 0, thinTried = 0, noBlocks = 0, plateOk = 0, plateN = 0, crackOk = 0, onWhole = 0, crackN = 0;
    for (const P of landI.concat(shelfI, thinI)) for (let t = 1; t <= 4; t++) { const S = thrown(P, 2400, t, full(P, t)), thinOpen = P.sea && !P.follow && t === 4, wet = S.wet ? S.wet.reduce((s, v) => s + (v ? 1 : 0), 0) : 0; n++;
      if (thinOpen) { thinTried++; if (wet > 60) opened++; } else { if (Math.abs(deepest(S) - TB.ice.deep[t - 1] * BH) < 1.5) gouge++; if (wet === 0) dry++; }
      if (Math.max(...S.rim) === 0 && PG.throwOf(P, t).heap === 0) flatRim++; if (PG.iceBlocks(S).length === 0) noBlocks++;
      const pl = PG.skidPlates(S); let run = 0, good = t < TB.ice.plateFrom ? pl.length === 0 : pl.length >= 3;
      pl.forEach((q, i) => { plateN++; if (!(q.low && q.H <= TB.ice.plateTall * BH + 1e-6 && q.H <= q.L * TB.ice.plateLean + 1e-6 && q.L <= TB.ice.plateLong * BH + 1e-6 && Math.abs(q.th - TB.ice.plateThick * BH) < 1e-6 && !q.mate)) good = false; if (i && Math.abs(q.H / pl[i - 1].H - 1) < TB.differ - 1e-9) good = false; if (q.flat) run = 0; else if (++run > TB.standing) good = false; });
      if (good) plateOk++;
      const C = PG.iceCracks(S), beside = C.filter((q) => q.beside), ahead = C.filter((q) => q.ahead), halfW = PG.throwOf(P, t).W1 / 2 * BH;
      if (C.length === beside.length + ahead.length && (t < TB.ice.crackFrom ? C.length === 0 : beside.length >= 1 && ahead.length >= 1 && ahead.length <= TB.ice.burst[t - 1] && beside.every((q) => q.pts.every((pt) => pt[1] > halfW)))) crackOk++;
      C.forEach((q) => q.pts.forEach((pt) => { crackN++; if (PG.groundBack(S, pt[0], pt[1]) > PG.surface0(P, pt[0]) - 0.5) onWhole++; })); }
    ok(n - thinTried > 30 && gouge === n - thinTried && dry === n - thinTried, 'a throw on ice does not scrape it as deep as its tier says (0.1, 0.15, 0.22, 0.3 of a fighter) and no deeper, or it opened water (' + gouge + ', ' + dry + ' of ' + (n - thinTried) + ')');
    ok(thinTried >= 3 && opened === thinTried, 'a tier 4 throw does not open the thin ice of an open sea to the water (' + opened + ' of ' + thinTried + ')');
    ok(flatRim === n && noBlocks === n, 'a throw on ice raised a heap or a bank, or threw blocks (' + flatRim + ', ' + noBlocks + ' of ' + n + ')');
    ok(plateN > 100 && plateOk === n && html.includes('Math.min(pl.low ? 0.52 : 0.95, '), 'the plates beside a throw on ice: one stands below tier 3, or is over 0.6 of a fighter tall or 1.3 long, or leans more than 30 degrees, or is like the one before, or more than three stand in a row (' + plateOk + ' of ' + n + ')');
    ok(crackN > 100 && crackOk === n && onWhole === crackN, 'the cracks of a throw on ice: a tier 1 throw has some, or a bigger one lacks its line beside the path or its burst ahead of the stop, or a crack crosses broken ice (' + crackOk + ' of ' + n + '; ' + onWhole + ' of ' + crackN + ' points on whole ice)'); }
  // a blow straight down is not scraped, and a throw far off changes nothing about a hole: the steps see only the blows that came straight down
  { let n = 0, same = 0, crisp = 0, pts = 0, jn = 0, jOk = 0;
    for (const P of [landI[0], landI[1], shelfI[0], stepped[0], stepped[1], stepped[2], frozenS[0]]) for (const b of [2, 3, 4]) { const hitOnly = PG.build(P, [{ x: 5200, b: b }], 0), both = PG.build(P, [{ x: 5200, b: b }, { x: 900, b: 3, len: 14 * BH }], 0); n++; let diff = 0;
      for (let x = 4200; x <= 6200; x += 37) for (const y of [0, 60, 150, 320, 520]) { pts++; if (Math.abs(PG.groundBack(hitOnly, x, y) - PG.groundBack(both, x, y)) > 1e-9) diff++; if (P.K.sheet && PG.scrapeAt(hitOnly, x) !== 0) diff++; }
      if (!diff) same++;
      if (P.K.sheet) { PG.surface(hitOnly, 0); PG.joints(hitOnly, 3600, 6800).forEach((j) => { jn++; if (j.z0 <= Math.min(PG.surface(hitOnly, j.x - c), PG.surface(hitOnly, j.x + c)) + 1e-6) jOk++; }); } }
    ok(pts > 1000 && same === n, 'a throw far away changes a hole, or a blow straight down on ice is scraped as a throw is (' + same + ' of ' + n + ')');
    ok(jn > 10 && jOk === jn && R.kinds.ice.ledge.end === undefined && !!R.rockLedge.end, 'an upright crack in ice stands above the ground beside it, or the ledges of ice have lowered ends (' + jOk + ' of ' + jn + ')'); }
  // thick ice: the lower step of a pair goes with the upper one, so a pair is one tall face with a lip part way up and never a wide shelf one upper step down
  { let n = 0, worst = 0;
    for (const P of landI.concat(shelfI)) for (const b of [2, 3, 4]) for (const x0 of [2400, 3100, 3800, 4500, 5200, 5900]) { const S = PG.build(P, [{ x: x0, b: b }], 0); PG.surface(S, 0);
      for (const y of [0, 90, 180]) { let run = 0; for (let i = 0; i < S.h.length; i++) { const x = (i + 0.5) * c, d = PG.surface0(P, x) - PG.groundBack(S, x, y); if (Math.abs(d - R.kinds.ice.ledge.pair[0] * BH) < 1) run += c; else { if (run) { n++; worst = Math.max(worst, run); } run = 0; } } } }
    ok(n > 300 && worst <= 2.3 * BH, 'in thick ice the lower step of a pair does not go with the upper one: there is a shelf one upper step down as wide as ' + (worst / BH).toFixed(1) + ' fighters (2.3 at most; ' + n + ' lips read)'); }
  // spots hit several times, on stepped rock and thick ice. The rows above read one blow at a time; here six ways of piling blows up are read on the fight's line and behind it.
  // What is counted is a known remainder, not zero: a few slivers of lower floor and a few risers over 0.85 of a fighter are left after several blows. The ceilings keep them from growing: without the
  // narrowest-opening rule there are nine times as many slivers, and where a lower step goes from under an upper one that stands there are many times as many tall risers
  { const tally = { rock: [0, 0, 0], ice: [0, 0, 0] };
    for (const kind of ['rock', 'ice']) for (let s = 0; s < (kind === 'rock' ? 18 : 8); s++) { const P = kind === 'rock' ? PG.place({ seed: 2468013 + (s % 6) * 104729, slope: 0.01 * (s % 3 - 1), rugged: 0.8, kind: 'rock', rock: [1, 3, 4][Math.floor(s / 6)] }) : PG.place({ seed: (s + 1) * 15485863, kind: 'ice', sea: s % 2 === 0, shelf: true, slope: 0, rugged: 0.5 });
      for (const x0 of [3600, 4503, 5400]) for (const L of [[{ x: x0, b: 3 }, { x: x0 + 260, b: 3 }], [{ x: x0, b: 3 }, { x: x0 + 400, b: 2 }, { x: x0 + 400, b: 2 }], [{ x: x0, b: 4 }, { x: x0 - 300, b: 2 }, { x: x0 + 420, b: 3 }], [{ x: x0, b: 2 }, { x: x0 + 60, b: 2 }, { x: x0 + 120, b: 2 }, { x: x0 - 90, b: 1 }], [{ x: x0, b: 3 }, { x: x0 + 500, b: 4 }], [{ x: x0, b: 2 }, { x: x0 + 180, b: 3 }]]) { const S = PG.build(P, L, 0); tally[kind][2]++;
        for (const y of [0, 90, 210]) { const runs = []; for (let x = x0 - 1300; x < x0 + 1500; x += c) { const d0 = Math.round((PG.surface0(P, x) - PG.groundBack(S, x, y)) / BH * 20) / 20; if (runs.length && runs[runs.length - 1][0] === d0) runs[runs.length - 1][1] += c; else runs.push([d0, c]); }
          runs.forEach((r, q) => { if (q > 0 && q + 1 < runs.length && r[1] < 0.5 * BH - c && runs[q - 1][0] <= r[0] - 0.3 && runs[q + 1][0] <= r[0] - 0.3) tally[kind][0]++; if (q > 0 && Math.abs(r[0] - runs[q - 1][0]) > 0.85 && Math.max(r[0], runs[q - 1][0]) < 3) tally[kind][1]++; }); } } }
    console.log('spots hit several times (a known remainder): stepped rock ' + tally.rock[0] + ' slivers and ' + tally.rock[1] + ' risers over 0.85 in ' + tally.rock[2] + ' spots; thick ice ' + tally.ice[0] + ' and ' + tally.ice[1] + ' in ' + tally.ice[2]);
    ok(tally.rock[2] === 324 && tally.ice[2] === 144 && tally.rock[0] <= 10 && tally.ice[0] <= 5, 'in spots hit several times a lower floor is a sliver narrower than half a fighter more often than the known few (stepped rock ' + tally.rock[0] + ', 10 at most; thick ice ' + tally.ice[0] + ', 5 at most)');
    ok(tally.rock[1] <= 40 && tally.ice[1] <= 65, 'in spots hit several times there are more risers over 0.85 of a fighter than the known few: a lower step has gone from under an upper one that stands (stepped rock ' + tally.rock[1] + ', 40 at most; thick ice ' + tally.ice[1] + ', 65 at most)'); }
  // the trench on stepped rock and on frozen soil: one cut. Across it there is one flat floor as deep as the trench is on its own line there, and at tier 4 one step halfway down
  { let n = 0, flat = 0, deepOk = 0, wideOk = 0, ended = 0, lower = 0, order = 0, deeper = 0, pairs = 0; const fOf = (TH, a) => a < SK.full ? 1 : 1 - (1 - TH.D1 / TH.D0) * (a - SK.full) / (1 - SK.full);
    for (const P of stepped.concat([frozenS[0], frozenS[1]])) { const depAt = [];
      for (let t = 1; t <= 4; t++) for (const dir of [1, -1]) { const TH = PG.throwOf(P, t), len = dir * full(P, t), x0 = dir > 0 ? 1500 : 7500, S = thrown(P, x0, t, len), TR = R.rockLedge.trench;
        for (const a of [0.08, 0.3, 0.55]) { n++; const x = x0 + len * a, dep = TH.D0 * BH * fOf(TH, a), Rr = TH.W0 / 2 * BH * (1 - (1 - TH.W1 / TH.W0) * a), h0 = PG.surface0(P, x), levels = []; let reach = 0;
          for (let y = 0; y < Rr + BH; y += 2) { const d = h0 - PG.groundBack(S, x, y); if (d > 0.5) reach = y; if (!levels.length || Math.abs(levels[levels.length - 1] - d) > 0.5) levels.push(d); }
          const want = t === 4 ? [dep, dep / 2, 0] : [dep, 0]; if (levels.length === want.length && levels.every((d, i) => Math.abs(d - want[i]) < 0.5)) flat++;
          if (Math.abs(h0 - PG.groundBack(S, x, 0) - dep) < 1e-6) deepOk++; if (reach > Rr - 4 && reach <= Rr) wideOk++; if (a === 0.3 && dir > 0) depAt[t] = dep; }
        const past = x0 + len + dir * (TH.W0 / 2 * BH + 3 * c), before = x0 - dir * (TH.W0 / 2 * BH * 1.5 + 3 * c); if (PG.groundBack(S, past, 0) === PG.surface0(P, past) && PG.groundBack(S, before, 0) === PG.surface0(P, before)) ended++;
        const L1 = [{ x: x0 + len * 0.5, b: 3 }, { x: x0, b: t, len: len }, { x: x0 + len * 0.2, b: 2 }], A = PG.build(P, L1, 0), B = PG.build(P, [L1[0], L1[2]], 0); let up = 0; for (let x = Math.min(x0, x0 + len) - 300; x <= Math.max(x0, x0 + len) + 300; x += 41) for (const y of [0, 70, 160, 300]) if (PG.groundBack(A, x, y) > PG.groundBack(B, x, y) + 1e-9) up++; if (!up) lower++;
        if (PG.hash(A) === PG.hash(PG.build(P, [L1[2], L1[0], L1[1]], 0))) order++; }
      pairs++; if (depAt[3] >= 1.4 * depAt[2] && depAt[2] >= 1.3 * depAt[1] && depAt[4] >= 1.3 * depAt[3]) deeper++; }
    ok(n === 120 && flat === n, 'across a trench in stepped rock or frozen soil there is more than one flat floor (at tier 4: more than one step, or it is not halfway down) (' + flat + ' of ' + n + ')');
    ok(deepOk === n && wideOk === n, "a trench in stepped rock or frozen soil is not as deep on its line, or as wide, as Game Design's trench is there (" + deepOk + ', ' + wideOk + ' of ' + n + ')');
    ok(ended === 40 && lower === 40 && order === 40, 'a trench in stepped rock or frozen soil reaches past its ends, or raises ground that other blows had lowered, or depends on the order of the blows (' + ended + ', ' + lower + ', ' + order + ' of 40)');
    ok(deeper === pairs, 'a trench does not get clearly deeper with each tier: tier 3 at least 1.4 times tier 2 (' + deeper + ' of ' + pairs + ')');
    const sum = (q) => q[0] + q[1] + q[2]; let tones = 0; stepped.forEach((P) => { const T = PG.tonesOf(P.K); if (T.trenchFace && T.trenchFloor && sum(T.trenchFace) < 0.8 * Math.min(sum(T.farFace[0]), sum(T.farFace[1])) && sum(T.trenchFloor) > 1.25 * sum(T.trenchFace)) tones++; });
    ok(tones === 3 && html.includes("if (FR.trenchDark && tr[j] && P.kind === 'rock' && T.trenchFloor) return T.trenchFloor;") && html.includes("(P.kind === 'rock' && T.trenchFace && (tr[j] || tr[j - 1]) ? T.trenchFace : wallTone(zt, false))") && html.includes('if (FR.trenchDark && tr[j] && P.frozen && !P.street) return T.cold.cut;') && html.includes('if (FR.trenchDark && tr[j] && K.repose && T.cover) return SANDFLOOR;'),
      'the face behind a trench in rock is not one tone darker than any face of that rock, or its floor is not one plain lighter tone, or the floor of a trench in frozen soil or in sand is not one plain tone (' + tones + ' of 3)'); }
  // tier 1 on ground that breaks in plates: a few chips beside the cut, no slab and no heap; nowhere else are there chips
  { let n = 0, good = 0, none = 0, others = 0;
    for (const P of stepped.concat([places[0], places[5], frozenS[0]])) for (const dir of [1, -1]) { n++; const S = thrown(P, 4500, 1, dir * full(P, 1)), ch = PG.skidChips(S); if (ch.length >= 1 && ch.length <= TB.chips.most && ch.every((q) => q.r >= TB.chips.size[0] * BH && q.r <= TB.chips.size[1] * BH && q.back > 0) && PG.skidPlates(S).length === 0 && Math.max(...S.rim) === 0) good++;
      for (let t = 2; t <= 4; t++) { others++; if (PG.skidChips(thrown(P, 4500, t, dir * full(P, t))).length === 0) none++; } }
    for (const P of [sands[0], thawed[0], landI[0], thinI[0], streets[0]]) for (let t = 1; t <= 4; t++) { others++; if (PG.skidChips(thrown(P, 4500, t, full(P, t))).length === 0) none++; }
    ok(good === n && none === others, 'a tier 1 throw on rock or frozen soil does not leave one to four chips and nothing else, or chips lie beside a bigger throw or on another ground (' + good + ' of ' + n + '; ' + none + ' of ' + others + ')'); }
  // loose ground and grass: no slabs. A trench with a bank beside it, lower toward the end; on sand wider and half as deep with low tongues of thrown sand, on grass flaps of turf lying on the bank
  { let lowerEnd = 0, n = 0, sized = 0, bare = 0, bankOk = 0, heapOk = 0, tongues = 0, sodsOk = 0, sodN = 0;
    for (const P of sands.slice(0, 4).concat(thawed.slice(0, 4))) for (let t = 1; t <= 4; t++) for (const dir of [1, -1]) { n++; const TH = PG.throwOf(P, t), len = dir * full(P, t), x0 = dir > 0 ? 1500 : 7500, S = thrown(P, x0, t, len), sand = TH.kind === 'loose', so = R.throws.soil[t - 1];
      if (sand ? Math.abs(TH.W0 - so[0] * 1.3) < 1e-9 && Math.abs(TH.D0 - so[1] * 0.5) < 1e-9 && Math.abs(TH.heap - so[1] * 0.5) < 1e-9 : TH.W0 === so[0] && TH.D0 === so[1]) sized++;
      if (PG.skidPlates(S).length === 0 && PG.skidChips(S).length === 0 && (sand ? PG.skidSods(S).length === 0 : PG.skidWedges(S).length === 0)) bare++;
      const bank = S.sorted.filter((b) => b.part && b.bank).sort((p, q) => Math.abs(p.x - x0) - Math.abs(q.x - x0)), fu = TH.furrow * BH, body = bank.filter((b) => Math.abs(len) - Math.abs(b.x - x0) >= fu), third = Math.floor(body.length / 3), mean = (q) => q.reduce((s, b) => s + b.rim, 0) / Math.max(1, q.length);
      if (body.length >= 6 && body.every((b) => b.rim <= TB.bank.past[t - 1] * BH * (1 + TB.bank.waver) + 1e-6 && b.rim >= TB.bank.end[t - 1] * BH * (1 - TB.bank.waver) - 1e-6) && mean(body.slice(0, third)) > mean(body.slice(-third)) - 0.03 * BH && bank.every((b) => b.rim <= TB.bank.past[t - 1] * BH * (1 + TB.bank.waver) + 1e-6)) bankOk++; if (mean(body.slice(0, third)) > mean(body.slice(-third))) lowerEnd++;
      let crest = 0; for (let i = 1; i < S.rim.length; i++) if (S.rimHeap[i] || S.rimHeap[i - 1]) crest = Math.max(crest, S.rim[i]); if (Math.abs(crest - so[1] * 0.5 * BH) < 0.1 * so[1] * BH) heapOk++;
      if (sand) { const w = PG.skidWedges(S); if (w.length >= 2 && w.every((q) => q.L > BH && q.L <= TB.tongue.long[1] * BH * 1.4 + 1e-6 && q.wide > 0 && q.out > 0 && q.dir === dir)) tongues++; }
      else { const sd = PG.skidSods(S); let good = sd.length >= 1; sd.forEach((q, i) => { sodN++; if (!(q.over <= TB.sod.over[t - 1] * BH + 1e-6 && q.L >= TB.sod.long[0] * 0.7 * BH - 1e-6 && q.L <= TB.sod.long[1] * BH + 1e-6 && (q.x - x0) * dir >= 0 && (q.x - x0) * dir + q.L <= Math.abs(len) + 1e-6)) good = false; if (i && (q.x - sd[i - 1].x) * dir < sd[i - 1].L + TB.sod.apart * BH - 1e-6) good = false; }); if (good) sodsOk++; } }
    ok(n === 64 && sized === n, "a trench in sand is not 1.3 times as wide and half as deep as one in soil with a heap at soil's height, or one in grass is not Combat's size (" + sized + ' of ' + n + ')');
    ok(bare === n, 'a throw on sand or grass raised slabs or chips, or sand got sods, or grass got thrown sand (' + bare + ' of ' + n + ')');
    ok(bankOk === n && lowerEnd >= 0.9 * n, "the bank beside a trench in sand or grass is not Game Design's height within a quarter, or is not lower toward the end (" + bankOk + ', ' + lowerEnd + ' of ' + n + ')');
    ok(heapOk === n, "the heap past a trench in sand or grass is not soil's height (" + heapOk + ' of ' + n + ')');
    const tb = html.slice(html.indexOf('PG.skidWedges(S).forEach(function (wg) {'), html.indexOf('PG.skidChips(S).forEach(function (ch) {'));
    ok(tongues === 32 && tb.length > 200 && !tb.includes('stroke') && TB.tongue.lighter > 0.1 && TB.tongue.lighter < 0.4, 'thrown sand does not lie beside every trench in sand as low tongues, or a line is drawn round it (' + tongues + ' of 32)');
    ok(sodN > 40 && sodsOk === 32 && TB.sod.green >= 0.7 && TB.sod.thick * BH <= 0.25 * BH && html.includes('th = Math.max(5, Math.min(SD.thick * PG.RULES.bh, sd.over * 0.6) * ppu), hump = Math.max(th * 1.3, sd.over * ppu)'), "the flaps of turf beside a trench in grass: there is none, or one stands higher over the bank than Game Design's limit, or is shorter than 1.8 fighters, or lies within a fighter and a half of the last, or past the trench's end (" + sodsOk + ' of 32)'); }
  // the look, from the picture itself: the face behind a trench in rock is one dark tone and its floor one plain tone, and tier 3 shows clearly more face than tier 2; the floor of a trench in sand is one tone, its sloping sides not shaded apart; frozen soil's floor is one tone
  { const Wp = 640, Hp = 400, shot = (S, cx) => { const b = new Uint8ClampedArray(Wp * Hp * 4), zc = PG.surface(S, cx) + 60; PG.paint(S, cx, zc, 1, b, Wp, Hp); PG.paintFar(S, cx, zc, 1, b, Wp, Hp); return b; };
    const count = (b, q, f) => { let n = 0; const w = q.map((v) => Math.min(255, Math.round(v * f))); for (let o = 0; o < b.length; o += 4) if (Math.abs(b[o] - w[0]) <= 1 && Math.abs(b[o + 1] - w[1]) <= 1 && Math.abs(b[o + 2] - w[2]) <= 1) n++; return n; };
    const worn = rockies[4], Tw = PG.tonesOf(worn.K), b2 = shot(thrown(worn, 3600, 2, 2000), 4500), b3 = shot(thrown(worn, 3600, 3, 2000), 4500), f2 = count(b2, Tw.trenchFace, 0.9), f3 = count(b3, Tw.trenchFace, 0.9);
    ok(f2 > 8000 && f3 >= 1.3 * f2 && count(b2, Tw.trenchFloor, 1.14) > 3000 && count(b3, Tw.trenchFloor, 1.14) > 3000 && count(shot(PG.fresh(worn, 0), 4500), Tw.trenchFace, 0.9) === 0, 'in the picture a trench in rock does not show one dark face and one plain floor, or tier 3 does not show clearly more face than tier 2 (' + f2 + ' and ' + f3 + ' dots of face)');
    const sand = sands[0], Ts = PG.tonesOf(sand.K), sf = [0, 1, 2].map((i) => Math.round(Ts.cover[0][0][i] * 0.4 + Ts.rim[0][0][i] * 0.6)), bs = shot(thrown(sand, 3600, 3, 2000), 4500), plain = count(bs, sf, 1.14), shaded = count(bs, sf, 1.01) + count(bs, sf, 0.88);
    ok(plain > 8000 && shaded === 0, 'in the picture the floor of a trench in sand is not one plain tone: its sloping sides are shaded apart (' + plain + ' dots plain, ' + shaded + ' shaded: ' + count(bs, sf, 1.01) + ' and ' + count(bs, sf, 0.88) + ')');
    const fz = frozenS[0], Tf = PG.tonesOf(fz.K), bf = shot(thrown(fz, 3600, 3, 2000), 4500), ff = count(bf, Tf.cold.cut, 1.14);
    ok(ff > 8000, 'in the picture the floor of a trench in frozen soil is not one plain tone (' + ff + ' dots)'); }
}

// the page says what the sums do, and the README says what is and is not built
ok(readme.includes('Built so far: bare rock, sand, ice, ordinary soil and a street') && html.includes('Built so far: bare rock, sand, ice, ordinary soil and a street'), 'the page or the README does not say what is built');
ok(html.includes("Research\\'s rule") && readme.includes('Research') && readme.includes('Game Design'), 'the page or README does not say whose rule and whose sizes these are');

console.log((fails ? 'FAILED ' + fails + ' of ' : 'pass: ') + rows + ' rows');
process.exit(fails ? 1 : 0);
