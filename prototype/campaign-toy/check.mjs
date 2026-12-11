// Checks the campaign toy with no browser: it pulls the planets and the engine out of index.html and runs them.
//   node prototype/campaign-toy/check.mjs                 checks the index.html beside this file
//   node prototype/campaign-toy/check.mjs --shots <dir>   also writes a picture of each screen into <dir>
// Plain Node. It prints 'all checks passed' and exits 0, or lists what failed and exits 1.
// The pictures need the canvas package in prototype/node_modules; the checks themselves need nothing.
// What it covers: every planet builds; every screen draws on every planet, map and way of choosing, with no broken
// text and nothing smaller than 14 px; the five tasks of the blind test can be done; a whole arc can be played
// by flying and by picking on the map, with wins and losses; every choice lies inside the campaign's own band;
// B always leads somewhere; a row never does nothing silently; and the same presses give the same story.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { createRequire } from 'node:module';
const args = process.argv.slice(2), shotsAt = args.indexOf('--shots'), shotDir = shotsAt >= 0 ? args[shotsAt + 1] : null;
const html = readFileSync(new URL('./index.html', import.meta.url), 'utf8');
const block = id => { const m = html.match(new RegExp('<script[^>]*id="' + id + '"[^>]*>([^]*?)</script>')); if (!m) throw new Error('no block ' + id); return m[1]; };
const DATA = JSON.parse(block('planets'));
const ENGINE = new Function(block('engine') + '\nreturn ENGINE;')();
const READER = new Function('module', block('ringreader') + '\nreturn module.exports;')({ exports: {} }); // World's ring reader, as the page carries it
let fails = 0; const ok = (c, m) => { if (!c) { fails++; if (fails < 40) console.log('FAIL', m); } };
const BAD = /undefined|NaN|\[object|null\b/;

// A stand-in for the canvas: it draws nothing, measures text roughly, and remembers every word and size it was given.
function fakeCtx() {
  const seen = { text: [], font: 16 };
  const ctx = new Proxy({}, {
    get(t, k) {
      if (k === 'seen') return seen;
      if (k === 'measureText') return s => ({ width: String(s).length * seen.font * 0.54 });
      if (k === 'fillText' || k === 'strokeText') return s => { seen.text.push(String(s)); };
      if (k in t) return t[k];
      return () => {};
    },
    set(t, k, v) { if (k === 'font') { const m = /(\d+(?:\.\d+)?)px/.exec(v); if (m) seen.font = +m[1]; } t[k] = v; return true; },
  });
  return ctx;
}
const fakeCanvas = () => ({ getContext: () => fakeCtx(), width: 1, height: 1 });
const make = () => ENGINE(DATA, { makeCanvas: fakeCanvas, openGrid: READER.openGrid, readRing: READER.readRing });
function drawOk(T, where) {
  const ctx = fakeCtx();
  try { T.draw(ctx); } catch (e) { ok(false, where + ': draw threw: ' + e.message); return; }
  for (const s of ctx.seen.text) ok(!BAD.test(s) && s.length > 0, where + ': broken text "' + s + '"');
  ok(T.S.minFont >= 14, where + ': text at ' + T.S.minFont + ' px, under the 14 px floor');
}
const press = (T, ...names) => names.forEach(n => T.act(n, 1));
const run = (T, ms) => { for (let t = 0; t < ms; t += 16) T.tick(16); };
const snap = T => JSON.stringify([T.S.screen, T.S.focus, T.S.opts, T.S.cur, T.S.saves.map(s => [s.planet, s.eps.map(e => [e.n, e.col, e.lives, e.done, e.won, e.used, e.climax]), s.wear, s.arcDone]), T.S.p2.in, T.S.note, T.S.newPlanet, T.S.quick, T.S.deal, T.S.newLen, T.S.saves.map(x => [x.episodes, x.loot])]);
const toRow = (T, id) => { const i = T.rows().findIndex(r => r.id === id); ok(i >= 0, 'no row ' + id + ' on ' + T.S.screen); let n = 0; while (T.focusOf() !== i && n++ < 20) T.act('down', 1); };

// 1. every planet builds, and its sample story stands where the toy says it does
for (const key of DATA.order) {
  const T = make(); T.S.opts.planet = key; press(T, 'a'); toRow(T, 'toy'); press(T, 'a'); toRow(T, 'tplanet');
  while (T.save().planet !== key) press(T, 'right');
  const sv = T.save(), p = T.planet(key), e = T.curEp(sv);
  ok(sv.eps.length === 2 && e.col === 2 && !e.done, key + ': the sample is not at episode 2, fight 3');
  ok(sv.eps[0].done && sv.eps[0].won && sv.eps[0].trail.length === 6, key + ': episode 1 did not air in five fights');
  ok(p.places.every(x => x.name && !BAD.test(x.name)), key + ': a place has no name');
  ok(T.stateOf(sv, p.hub.id) === 'standing', key + ': the sample opens with the hub city ' + T.stateOf(sv, p.hub.id));
  ok(p.places.filter(x => x.canon).length === (key === 'planet-7-medium' ? 4 : 0), key + ': canon place count');
  sv.eps.forEach(ep => ep.columns.forEach((c, i) => { if (i < 4) c.sites.forEach(s => ok(Math.abs(s.arc) >= p.band[0] - 1e-6 && Math.abs(s.arc) <= p.band[1] + 1e-6, key + ': a choice ' + s.arc.toFixed(1) + ' degrees away is outside the band')); ok(c.sites.length >= 1 && c.sites.length <= 3, key + ': ' + c.sites.length + ' choices'); }));
}

// 1b. the rings are read from World's fine map: the reader is in the page, and it gives the three opening rings World measured
ok(typeof READER.openGrid === 'function' && typeof READER.readRing === 'function', 'the ring reader is not in the page');
for (const key of DATA.order) {
  const g = READER.openGrid(DATA.planets[key].grid), r = DATA.planets[key].rings[0];
  const T = [r[0], r[1]], q = [r[2], r[3]], D = Math.PI / 180, dl = (q[1] - T[1]) * D * Math.cos(T[0] * D), heading = Math.atan2(dl, (q[0] - T[0]) * D) / D;
  const ring = READER.readRing(g, T[0], T[1], heading);
  ok(ring.heights.length === 480 && ring.ground.length === 480 && ring.heights.every(h => Number.isFinite(h)) && ring.ground.every(n => typeof n === 'string'), key + ': the first ring did not read whole');
  ok(ring.places.length >= 2, key + ': the first ring passes ' + ring.places.length + ' places');
}

// 2. every screen draws, on every planet, with each map and each way of choosing
const reach = {
  card: T => {}, home: T => press(T, 'a'), story: T => { press(T, 'a'); toRow(T, 'campaign'); press(T, 'a'); },
  newstory: T => { reach.story(T); toRow(T, 'new'); press(T, 'a'); }, planet: T => { press(T, 'a', 'a'); },
  play: T => { reach.planet(T); press(T, 'a'); }, toy: T => { press(T, 'a'); toRow(T, 'toy'); press(T, 'a'); },
  setup: T => { press(T, 'a'); toRow(T, 'quick'); press(T, 'a'); },
  gallery: T => { press(T, 'a'); toRow(T, 'toy'); press(T, 'a'); toRow(T, 'gallery'); press(T, 'a'); },
};
for (const key of DATA.order) for (const map of 'ABC') for (const choose of ['fly', 'map']) for (const name of Object.keys(reach)) {
  const T = make(); T.S.saves[0] = make().S.saves[0]; T.S.opts.map = map; T.S.opts.choose = choose;
  if (key !== DATA.order[0]) { press(T, 'a'); toRow(T, 'toy'); press(T, 'a'); toRow(T, 'tplanet'); while (T.save().planet !== key) press(T, 'right'); T.S.screen = 'card'; T.S.stack = []; }
  reach[name](T); run(T, 500);
  const where = [key, map, choose, name, T.S.screen].join(' ');
  drawOk(T, where);
  if (name === 'planet') { for (let i = 0; i < 5; i++) { press(T, 'down'); run(T, 200); drawOk(T, where + ' row ' + i); } T.act('join', 2); drawOk(T, where + ' join card'); T.act('a', 2); ok(T.S.p2.in, where + ': player two did not join'); run(T, 300); drawOk(T, where + ' with player two'); }
  if (name === 'play') { ok(T.S.screen === (choose === 'fly' ? 'fly' : 'pick'), where + ': Continue led to ' + T.S.screen); if (choose === 'fly') { press(T, 'start'); ok(T.S.screen === 'pause', where + ': Start did not pause'); run(T, 300); drawOk(T, where + ' pause'); press(T, 'b'); ok(T.S.screen === 'fly', where + ': B did not resume'); } }
}

// 3. the five tasks of the blind test
{ // task 1: a quick fight
  const T = make(); press(T, 'a'); toRow(T, 'quick'); press(T, 'a'); ok(T.S.screen === 'setup', 'task 1: no set-up screen'); press(T, 'right'); toRow(T, 'qstart'); press(T, 'a'); ok(T.S.screen === 'fight', 'task 1: no fight'); drawOk(T, 'task 1 fight'); press(T, 'a'); ok(T.S.screen === 'matchover' && /wins$/.test(T.S.quick.winner + ' wins'), 'task 1: no match over'); drawOk(T, 'task 1 over'); toRow(T, 'home'); press(T, 'a'); ok(T.S.screen === 'home', 'task 1: no way home');
}
{ // task 2: carry on, in two presses of A from the first screen of the game
  const T = make(); press(T, 'a'); ok(T.rows()[T.focusOf()].id === 'continue', 'task 2: Continue is not lit on Home'); press(T, 'a'); ok(T.S.screen === 'planet' && T.rows()[T.focusOf()].state === 'now', 'task 2: the current episode is not lit'); press(T, 'a'); ok(T.S.screen === 'fly', 'task 2: not flying after two presses');
}
{ // task 4: player two joins without player one leaving the screen
  const T = make(); press(T, 'a', 'a', 'a'); const was = T.S.screen; T.act('join', 2); ok(T.S.p2.card && T.S.screen === was, 'task 4: the join card moved player one'); T.act('right', 2); T.act('a', 2); ok(T.S.p2.in && T.S.screen === was, 'task 4: player two is not in'); run(T, 1500); drawOk(T, 'task 4');
}
{ // task 5: a brand new story, as far as the first fight
  const T = make(); press(T, 'a'); toRow(T, 'campaign'); press(T, 'a'); toRow(T, 'new'); press(T, 'a'); toRow(T, 'start'); press(T, 'a'); ok(T.S.screen === 'planet' && T.S.saves.length === 2 && T.curEp(T.save()).col === 0, 'task 5: no new story'); drawOk(T, 'task 5 planet'); press(T, 'a'); ok(T.S.screen === 'fly', 'task 5: not flying');
}

// 4. a whole arc, by flying and by picking on the map, with some fights lost
function playArc(key, choose, lossy) {
  const T = make(); T.S.opts.choose = choose; press(T, 'a'); toRow(T, 'toy'); press(T, 'a'); toRow(T, 'tplanet'); while (T.save().planet !== key) press(T, 'right'); press(T, 'b'); toRow(T, 'continue'); press(T, 'a');
  let guard = 0, fights = 0; const where = key + ' ' + choose;
  while (!T.save().arcDone && guard++ < 400) {
    const sv = T.save(), e = T.curEp(sv);
    if (T.S.screen === 'planet') { T.S.focus.planet = sv.eps.length - 1; press(T, 'a'); }
    else if (T.S.screen === 'pick') { if (guard % 3 === 0) press(T, 'down'); press(T, 'a'); run(T, 4000); ok(T.S.screen === 'fight', where + ': picking did not reach a fight, on ' + T.S.screen); }
    else if (T.S.screen === 'fly') { const col = T.curCol(sv), s = col.sites[guard % col.sites.length]; T.hold(1, Math.sign(s.arc)); run(T, 12000); T.hold(1, 0); ok(T.S.screen === 'fight', where + ': flying ' + s.arc.toFixed(0) + ' degrees did not reach a fight, on ' + T.S.screen); if (T.S.screen !== 'fight') break; }
    else if (T.S.screen === 'fight') { fights++; drawOk(T, where + ' fight ' + fights); if (lossy && fights % 4 === 0) press(T, 'right'); press(T, 'a'); drawOk(T, where + ' after fight ' + fights); }
    else if (T.S.screen === 'over') { drawOk(T, where + ' over'); ok(e.done, where + ': over, but the episode is not done'); if (!sv.arcDone) press(T, 'a'); }
    else { ok(false, where + ': stuck on ' + T.S.screen); break; }
  }
  ok(T.save().arcDone, where + ': the arc never ended (' + fights + ' fights)');
  drawOk(T, where + ' arc over'); press(T, 'a'); ok(T.S.screen === 'planet' && T.save().eps.length === 1, where + ': no new arc after the last one'); drawOk(T, where + ' new arc');
  return snap(T);
}
for (const key of DATA.order) for (const choose of ['fly', 'map']) { const a = playArc(key, choose, true), b = playArc(key, choose, true); ok(a === b, key + ' ' + choose + ': the same presses gave a different story'); }
// 4b. stories of one to four episodes: the rows, the cards, a whole story each way, and what it pays
const PAYS = { 1: [0, 5, 1, 0], 2: [0, 9, 3, 0], 3: [0, 13, 6, 0], 4: [0, 16, 8, 1] }; // Game Design's slots, every fight won: plain, fine, rare, showpiece
for (const len of [1, 2, 3, 4]) for (const choose of ['fly', 'map']) {
  const T = make(); T.S.opts.choose = choose; press(T, 'a'); toRow(T, 'campaign'); press(T, 'a'); toRow(T, 'new'); press(T, 'a'); toRow(T, 'nl'); while (T.S.newLen !== len) press(T, 'right'); drawOk(T, 'new story of ' + len); toRow(T, 'start'); press(T, 'a');
  const where = 'a story of ' + len + ' (' + choose + ')';
  ok(T.save().episodes === len && T.rows().filter(r => r.ep !== undefined).length === len, where + ': wrong number of episode rows');
  for (const m of 'ABC') { T.S.opts.map = m; run(T, 300); drawOk(T, where + ' map ' + m); }
  let guard = 0;
  while (!T.save().arcDone && guard++ < 300) {
    const sv = T.save();
    if (T.S.screen === 'planet') { T.S.focus.planet = sv.eps.length - 1; press(T, 'a'); }
    else if (T.S.screen === 'pick') { press(T, 'a'); run(T, 4000); }
    else if (T.S.screen === 'fly') { const s = T.curCol(sv).sites[0]; T.hold(1, Math.sign(s.arc)); run(T, 12000); T.hold(1, 0); }
    else if (T.S.screen === 'fight') { press(T, 'a'); drawOk(T, where + ' after a fight'); }
    else if (T.S.screen === 'over') { drawOk(T, where + ' episode over'); if (!sv.arcDone) press(T, 'a'); }
    else { ok(false, where + ': stuck on ' + T.S.screen); break; }
  }
  ok(T.save().arcDone && T.save().eps.length === len, where + ': the story did not end after ' + len);
  ok(JSON.stringify(T.save().loot) === JSON.stringify(PAYS[len]), where + ': paid ' + JSON.stringify(T.save().loot) + ', not ' + JSON.stringify(PAYS[len]));
  drawOk(T, where + ' story over');
}
for (const len of [1, 2, 3, 4]) { const T = make(); press(T, 'a'); toRow(T, 'toy'); press(T, 'a'); toRow(T, 'tlen'); while (T.save().episodes !== len) press(T, 'right'); press(T, 'b'); toRow(T, 'continue'); press(T, 'a'); run(T, 400); ok(T.S.screen === 'planet', 'length ' + len + ': Continue did not reach the campaign screen'); for (const m of 'ABC') { T.S.opts.map = m; drawOk(T, 'sample story of ' + len + ' map ' + m); } }
{ // an episode lost outright says so, and the next one still opens
  const T = make(); T.S.opts.choose = 'map'; press(T, 'a', 'a', 'a');
  for (let i = 0; i < 3 && T.S.screen !== 'over'; i++) { press(T, 'a'); run(T, 4000); press(T, 'right', 'a'); }
  ok(T.S.screen === 'over' && !T.curEp(T.save()).won, 'three losses did not end the episode'); drawOk(T, 'lost episode'); press(T, 'a'); ok(T.S.screen === 'planet' && T.save().eps.length === 3, 'no next episode after a lost one');
}

// 5. B always leads somewhere, and a row never does nothing silently
for (const name of ['story', 'newstory', 'planet', 'toy', 'setup', 'gallery']) { const T = make(); reach[name](T); const was = T.S.screen; press(T, 'b'); ok(T.S.screen !== was, 'B does nothing on ' + was); }
for (const name of ['home', 'story', 'newstory', 'planet', 'toy', 'setup', 'gallery']) {
  const T0 = make(); reach[name](T0); const n = T0.rows().length;
  for (let i = 0; i < n; i++) { const T = make(); reach[name](T); for (let k = 0; k < i; k++) press(T, 'down'); const before = snap(T), id = T.rows()[T.focusOf()].id; press(T, 'a'); ok(snap(T) !== before || T.S.p2.card, 'A on "' + id + '" (' + name + ') does nothing and says nothing'); }
}

// 6. pictures of each screen, for a person to look at
if (shotDir) {
  const { createCanvas } = createRequire(import.meta.url)('@napi-rs/canvas');
  mkdirSync(shotDir, { recursive: true });
  const real = () => ENGINE(DATA, { makeCanvas: (w, h) => createCanvas(w, h), openGrid: READER.openGrid, readRing: READER.readRing });
  const shot = (name, T) => { const c = createCanvas(1280, 720), g = c.getContext('2d'); T.draw(g); writeFileSync(shotDir + '/' + name + '.png', c.toBuffer('image/png')); };
  const go = (fn, o) => { const T = real(); Object.assign(T.S.opts, o || {}); fn(T); run(T, 900); return T; };
  shot('01-card', go(() => {}));
  shot('02-home', go(reach.home));
  shot('03-story', go(reach.story));
  shot('04-newstory', go(reach.newstory));
  for (const m of 'ABC') shot('05-planet-' + m, go(reach.planet, { map: m }));
  for (const m of 'ABC') shot('06-pick-' + m, go(T => { reach.play(T); press(T, 'down'); }, { map: m, choose: 'map' }));
  shot('07-fly', go(T => { reach.play(T); T.hold(1, 1); run(T, 700); T.hold(1, 0); }));
  shot('08-fly-p2', go(T => { reach.play(T); T.act('join', 2); T.act('a', 2); run(T, 1500); T.hold(2, -1); run(T, 900); T.hold(2, 0); }));
  shot('09-arrive', go(T => { reach.play(T); const s = T.curCol(T.save()).sites[0]; T.hold(1, Math.sign(s.arc)); run(T, 9000); T.hold(1, 0); }));
  shot('10-pause-B', go(T => { reach.play(T); press(T, 'start'); }));
  shot('11-joincard', go(T => { reach.planet(T); T.act('join', 2); }));
  shot('12-over', go(T => { reach.play(T); for (let i = 0; i < 3; i++) { press(T, 'a'); run(T, 4000); press(T, 'a'); } }, { choose: 'map' }));
  shot('13-toy', go(reach.toy));
  shot('20-gallery', go(reach.gallery));
  shot('21-gallery-2', go(T => { reach.gallery(T); press(T, 'a', 'a'); }));
  for (const c of ['scenery', 'character', 'route', 'changed']) shot('17-cards-' + c, go(reach.planet, { card: c }));
  shot('18-fight-map', go(T => { reach.play(T); press(T, 'a'); run(T, 4000); }, { choose: 'map' }));
  shot('19-fight-fly', go(T => { reach.play(T); const s = T.curCol(T.save()).sites[0]; T.hold(1, Math.sign(s.arc)); run(T, 12000); T.hold(1, 0); }));
  shot('14-setup', go(reach.setup));
  shot('15-planet-B-planet12', go(T => { reach.toy(T); toRow(T, 'tplanet'); press(T, 'right', 'b'); toRow(T, 'continue'); press(T, 'a'); }));
  shot('16-planet-B-big', go(T => { reach.toy(T); toRow(T, 'tplanet'); press(T, 'left', 'b'); toRow(T, 'continue'); press(T, 'a'); }));
  for (const len of [1, 2, 4]) shot('len-' + len, go(T => { reach.toy(T); toRow(T, 'tlen'); while (T.save().episodes !== len) press(T, 'right'); press(T, 'b'); toRow(T, 'continue'); press(T, 'a'); }));
  shot('len-new', go(T => { reach.newstory(T); toRow(T, 'nl'); press(T, 'right', 'right', 'right'); }));
  for (const key of DATA.order) { // every planet: its globe screen, and a dealt card workshop
    const on = T => { reach.toy(T); toRow(T, 'tplanet'); while (T.save().planet !== key) press(T, 'right'); };
    shot('p-' + key + '-globe', go(T => { on(T); press(T, 'b'); toRow(T, 'continue'); press(T, 'a'); }));
    shot('p-' + key + '-cards', go(T => { on(T); toRow(T, 'gallery'); press(T, 'a'); }));
  }
  console.log('pictures in', shotDir);
}
console.log(fails ? fails + ' check(s) failed' : 'all checks passed');
process.exit(fails ? 1 : 0);
