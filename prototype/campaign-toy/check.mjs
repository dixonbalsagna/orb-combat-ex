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
  const seen = { text: [], box: [], font: 16 };
  const ctx = new Proxy({}, {
    get(t, k) {
      if (k === 'seen') return seen;
      if (k === 'measureText') return s => ({ width: String(s).length * seen.font * 0.54 });
      if (k === 'fillText' || k === 'strokeText') return (s, x, y) => { s = String(s); seen.text.push(s); const w = s.length * seen.font * 0.54, al = t.textAlign || 'left', x0 = al === 'center' ? x - w / 2 : al === 'right' ? x - w : x; seen.box.push([s, x0, y - seen.font, x0 + w, y + seen.font * 0.3]); };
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

// 2b. a small window gets the small layout: every screen draws at the window's own size, with every word inside it and
//     nothing under 14 px; and a window that is big enough gets the full screen back
function smallOk(T, w, h, where) {
  const ctx = fakeCtx();
  try { T.draw(ctx); } catch (e) { ok(false, where + ': draw threw: ' + e.message); return; }
  for (const s of ctx.seen.text) ok(!BAD.test(s) && s.length > 0, where + ': broken text "' + s + '"');
  for (const b of ctx.seen.box) ok(b[1] >= -2 && b[3] <= w + 2 && b[2] >= -2 && b[4] <= h + 2, where + ': "' + b[0] + '" runs outside the window (' + Math.round(b[1]) + ' to ' + Math.round(b[3]) + ' across, ' + Math.round(b[2]) + ' to ' + Math.round(b[4]) + ' down)');
  ok(T.S.minFont >= 14, where + ': text at ' + T.S.minFont + ' px, under the 14 px floor');
}
{
  const T0 = make();
  ok(!T0.setWindow(1280, 720).small && !T0.setWindow(960, 540).small && !T0.setWindow(1920, 1080).small, 'a full-size window got the small layout');
  ok(T0.setWindow(800, 600).small && T0.setWindow(959, 539).small && T0.setWindow(1600, 500).small, 'a small window did not get the small layout');
  const v = T0.setWindow(800, 600); ok(v.w === 800 && v.h === 600, 'an 800 by 600 window is not drawn at 800 by 600');
  const tiny = T0.setWindow(500, 300); ok(tiny.w === 640 && tiny.h === 480, 'the small layout went under 640 by 480');
}
for (const size of [[800, 600], [640, 480], [960, 500], [700, 720]]) for (const key of [DATA.order[0], DATA.order[3], DATA.order[4]]) for (const choose of ['fly', 'map']) for (const len of [1, 3, 4]) {
  const T = make(); T.S.opts.choose = choose; T.setWindow(size[0], size[1]);
  const where0 = 'small ' + size.join('x') + ' ' + key + ' ' + choose + ' length ' + len + ' ';
  smallOk(T, size[0], size[1], where0 + 'card'); press(T, 'a');
  for (let i = 0; i < T.rows().length; i++) { smallOk(T, size[0], size[1], where0 + 'home row ' + i); press(T, 'down'); }
  toRow(T, 'toy'); press(T, 'a'); toRow(T, 'tplanet'); while (T.save().planet !== key) press(T, 'right'); toRow(T, 'tlen'); let guard = 0; while (T.save().episodes !== len && guard++ < 6) press(T, 'right');
  for (let i = 0; i < T.rows().length; i++) { smallOk(T, size[0], size[1], where0 + 'toy row ' + i); press(T, 'down'); }
  toRow(T, 'gallery'); press(T, 'a'); smallOk(T, size[0], size[1], where0 + 'gallery'); press(T, 'b', 'b');
  toRow(T, 'quick'); press(T, 'a'); smallOk(T, size[0], size[1], where0 + 'setup'); press(T, 'a'); run(T, 300); smallOk(T, size[0], size[1], where0 + 'quick fight'); press(T, 'a'); smallOk(T, size[0], size[1], where0 + 'match over'); toRow(T, 'home'); press(T, 'a');
  toRow(T, 'campaign'); press(T, 'a'); for (let i = 0; i < T.rows().length; i++) { smallOk(T, size[0], size[1], where0 + 'story row ' + i); press(T, 'down'); }
  toRow(T, 'new'); press(T, 'a'); for (let i = 0; i < 4; i++) { smallOk(T, size[0], size[1], where0 + 'new story row ' + i); press(T, 'right', 'up'); } press(T, 'b', 'b');
  toRow(T, 'continue'); press(T, 'a');
  for (let i = 0; i < T.rows().length; i++) { smallOk(T, size[0], size[1], where0 + 'planet row ' + i); press(T, 'down'); }
  T.act('join', 2); smallOk(T, size[0], size[1], where0 + 'join card'); T.act('a', 2); run(T, 300);
  // play the story to its end, drawing every step; lose one fight on the way
  let steps = 0, lost = false;
  while (!T.save().arcDone && steps++ < 60) {
    if (T.S.screen === 'planet') { const i = T.rows().findIndex(r => r.state === 'now'); while (T.focusOf() !== i) press(T, 'down'); press(T, 'a'); }
    else if (T.S.screen === 'fly') { smallOk(T, size[0], size[1], where0 + 'fly'); press(T, 'start'); smallOk(T, size[0], size[1], where0 + 'pause'); press(T, 'b'); const s = T.curCol(T.save()).sites[0]; T.hold(1, Math.sign(s.arc)); let ms = 0; while (T.S.screen === 'fly' && T.S.fly.arrive < 0 && ms < 30000) { T.tick(16); ms += 16; } T.hold(1, 0); smallOk(T, size[0], size[1], where0 + 'arriving'); run(T, 1500); }
    else if (T.S.screen === 'pick') { for (let i = 0; i < T.rows().length; i++) { smallOk(T, size[0], size[1], where0 + 'pick row ' + i); press(T, 'down'); } press(T, 'a'); smallOk(T, size[0], size[1], where0 + 'travel'); run(T, 6000); }
    else if (T.S.screen === 'fight') { run(T, 300); smallOk(T, size[0], size[1], where0 + 'fight'); if (!lost && steps > 3) { lost = true; press(T, 'right', 'a'); } else press(T, 'a'); run(T, 300); }
    else if (T.S.screen === 'over') { smallOk(T, size[0], size[1], where0 + 'over'); if (T.save().arcDone) break; press(T, 'a'); run(T, 300); }
    else { ok(false, where0 + 'stuck on ' + T.S.screen); break; }
  }
  ok(T.save().arcDone, where0 + 'the story did not reach its end in the small layout (stopped on ' + T.S.screen + ')');
  smallOk(T, size[0], size[1], where0 + 'arc over');
  T.setWindow(1280, 720); drawOk(T, where0 + 'back at full size');
}

// 2c. the flat map is the game's own still view: X swaps it with the globe, the buttons at the foot say so, and it draws the whole planet
{
  const T = make(); press(T, 'a', 'a'); ok(T.S.screen === 'planet' && T.S.opts.map === 'auto' && T.mapNow() === 'B', '2c: the campaign screen does not open on the globe, on Auto');
  const words = () => { const c = fakeCtx(); T.draw(c); return c.seen; };
  ok(words().text.includes('Flat map'), '2c: the globe screen does not offer the flat map'); press(T, 'x'); ok(T.S.opts.map === 'C', '2c: X did not bring the flat map');
  const seen = words(); ok(seen.text.includes('Globe'), '2c: the flat map does not offer the globe back');
  const p = T.planet(T.save().planet), names = p.places.filter(x => x.canon).map(x => x.name); ok(names.length > 0 && names.every(n => seen.text.some(t => t.includes(n))), '2c: a named place is missing from the flat map'); // a place that is a next fight is named in that fight's label
  press(T, 'x'); ok(T.S.opts.map === 'B', '2c: X did not bring the globe back'); T.S.opts.map = 'A'; press(T, 'x'); ok(T.S.opts.map === 'B', '2c: X from the band did not go to the globe');
  // Reduce motion says where the still map is
  const T2 = make(); press(T2, 'a'); toRow(T2, 'toy'); press(T2, 'a'); toRow(T2, 'tmotion'); press(T2, 'right'); ok(!T2.S.opts.motion && T2.S.opts.map === 'auto' && T2.mapNow() === 'C' && /flat map, which never moves/.test(T2.S.note || ''), '2c: Reduce motion on did not bring the flat map and say so');
  press(T2, 'right'); ok(T2.mapNow() === 'B', '2c: Reduce motion off did not bring the globe back for a player who has not picked');
  press(T2, 'right', 'b'); toRow(T2, 'continue'); press(T2, 'a', 'x'); ok(T2.S.opts.map === 'B' && !T2.S.opts.motion, '2c: X under Reduce motion did not pick the globe'); press(T2, 'b'); toRow(T2, 'toy'); press(T2, 'a'); toRow(T2, 'tmotion'); press(T2, 'right', 'right'); ok(T2.S.opts.map === 'B' && T2.mapNow() === 'B', '2c: a picked map was changed by Reduce motion');
  { const T4 = make(); T4.setWindow(800, 600); press(T4, 'a'); toRow(T4, 'toy'); press(T4, 'a'); toRow(T4, 'tmotion'); press(T4, 'right'); const c = fakeCtx(); T4.draw(c); ok(!c.seen.text.some(t => /press X|\bX \(M|press M/.test(t)) && !T4.S.note, '2c: the small window talks of a button for a map it does not show'); }
  // a route that crosses the edge of the flat map is drawn to both edges, with an arrow outside each
  let crossed = 0;
  for (const key of DATA.order) for (const len of [3, 4]) { const T3 = make(); press(T3, 'a'); toRow(T3, 'toy'); press(T3, 'a'); toRow(T3, 'tplanet'); while (T3.save().planet !== key) press(T3, 'right'); toRow(T3, 'tlen'); let g = 0; while (T3.save().episodes !== len && g++ < 6) press(T3, 'right'); press(T3, 'b'); toRow(T3, 'continue'); press(T3, 'a'); T3.S.opts.map = 'C'; const c = fakeCtx(); T3.draw(c); const n = c.seen.text.filter(t => t === '›').length, m = c.seen.text.filter(t => t === '‹').length; ok(n === m, '2c: ' + key + ': ' + n + ' arrows on the right edge and ' + m + ' on the left'); if (n) crossed++; }
  console.log('flat map: ' + crossed + ' of ' + DATA.order.length * 2 + ' sample stories cross the edge and show the arrows');
}

// 2d. letters are 14 real pixels in every window: a shrunk full screen draws its small letters bigger, and the check
//     measures what reaches the window (the size drawn times the window's scale), not layout units
{
  let cut1 = 0;
  for (const size of [[1280, 720], [1366, 650], [1024, 576], [960, 540], [560, 420], [1920, 1080]]) {
    let cuts = 0, texts = 0;
    for (const map of 'BC') for (const name of Object.keys(reach)) for (const motion of [true, false]) {
      const T = make(); T.S.opts.map = map; T.S.opts.motion = motion; const V = T.setWindow(size[0], size[1]), px = Math.min(size[0] / V.w, size[1] / V.h);
      reach[name](T); run(T, 500);
      const where = 'window ' + size.join('x') + ' ' + map + ' ' + name + ' ' + T.S.screen, ctx = fakeCtx();
      try { T.draw(ctx); } catch (e) { ok(false, where + ': draw threw: ' + e.message); continue; }
      ok(T.S.minFont >= 13.99, where + ': letters at ' + T.S.minFont.toFixed(1) + ' real px');
      for (const b of ctx.seen.box) { texts++; if (/…$/.test(b[0]) && !/Flying…/.test(b[0])) cuts++; ok(b[1] >= -2 && b[3] <= V.w + 2 && b[2] >= -2 && b[4] <= V.h + 2, where + ': "' + b[0] + '" runs outside the screen (' + Math.round(b[1]) + ' to ' + Math.round(b[3]) + ' across, ' + Math.round(b[2]) + ' to ' + Math.round(b[4]) + ' down)'); }
      if (name === 'planet') { for (let i = 0; i < 4; i++) { press(T, 'down'); run(T, 200); const c2 = fakeCtx(); T.draw(c2); ok(T.S.minFont >= 13.99, where + ' row ' + i + ': letters at ' + T.S.minFont.toFixed(1) + ' real px'); } }
    }
    if (size[0] === 1280) cut1 = cuts;
    console.log('window ' + size.join(' by ') + ': ' + cuts + ' of ' + texts + ' pieces of text cut short with "…"' + (size[0] === 1280 ? '' : ' (' + cut1 + ' at full size)'));
  }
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
// 4c. The three looks you pick from are shown as tiles, not only as a sentence (a friend who designs screens read the toy, 16 December 2026):
//     on New story for every length, and after a won fight wherever the rail has room. A tile's word must be the sentence's word, in the sentence's order.
{ const TIERW = ['Plain', 'Fine', 'Rare', 'Showpiece'], seenAt = T => { const c = fakeCtx(); T.draw(c); return c.seen.text; }, tiles = texts => texts.filter(t => TIERW.includes(t));
  for (const len of [1, 2, 3, 4]) { const T = make(); press(T, 'a'); toRow(T, 'campaign'); press(T, 'a'); toRow(T, 'new'); press(T, 'a'); toRow(T, 'nl'); while (T.S.newLen !== len) press(T, 'right');
    const texts = seenAt(T), said = (texts.join(' ').match(/fights: ([A-Za-z, ]+)\./) || ['', ''])[1].split(', ');
    ok(said.length === 3 && said.every(w => TIERW.includes(w)), '4c: New story of ' + len + ' no longer names its three picks: ' + said.join(', '));
    ok(tiles(texts).join(', ') === said.join(', '), '4c: New story of ' + len + ' does not show its three picks as tiles: tiles ' + (tiles(texts).join(', ') || 'none') + ', words ' + said.join(', ')); }
  const T = make(); T.S.opts.choose = 'map'; press(T, 'a', 'a'); let guard = 0, wins = 0, tiled = 0;
  while (!T.save().arcDone && guard++ < 200) { const sv = T.save();
    if (T.S.screen === 'planet') { T.S.focus.planet = sv.eps.length - 1; press(T, 'a'); }
    else if (T.S.screen === 'pick') { press(T, 'a'); run(T, 4000); }
    else if (T.S.screen === 'fight' || T.S.screen === 'over') { if (T.S.screen === 'fight') press(T, 'a'); else if (!sv.arcDone) press(T, 'a');
      const m = T.S.note && T.S.note.match(/Your pick of three looks: ([A-Za-z, ]+)\./);
      if (m) { wins++; const got = tiles(seenAt(T)); ok(T.S.notePick && T.S.notePick.map(t => TIERW[t]).join(', ') === m[1], '4c: the note about a won fight carries a different pick from the one it names');
        if (got.length) { tiled++; ok(got.join(', ') === m[1], '4c: after a won fight the tiles say ' + got.join(', ') + ' and the note says ' + m[1]); ok(!seenAt(T).some(t => t.includes(m[1])), '4c: the picks are written out under their own tiles'); }
        else ok(seenAt(T).join(' ').includes(m[1].split(', ')[2] + '.'), '4c: with no room for tiles the note no longer names the picks'); } }
    else break; }
  ok(wins >= 5 && tiled >= 3, '4c: too few won fights showed their picks as tiles to prove it: ' + tiled + ' of ' + wins);
  console.log('picks as tiles: 4 story lengths, ' + tiled + ' of ' + wins + ' won fights (the rest had no room and kept the sentence)');
}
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
