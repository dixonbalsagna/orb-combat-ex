// Checks the Planet Toy with no browser:  node prototype/planet-toy/check.mjs [--page <file>]
// It runs the toy's own generator (the "engine" block of index.html) and reads the page's text.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');   // --page <file>: check another copy (used to prove the check catches a broken one)
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'index.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README.md'), 'utf8');
const m = html.match(/<script id="engine">([\s\S]*?)<\/script>/);
if (!m) { console.log('FAIL the page has no engine block'); process.exit(1); }
const PT = new Function(m[1] + '\nreturn PT;')();
const R = PT.RULES, K = PT.KIND;

let fails = 0, rows = 0, planets = 0;
function ok(cond, what) { rows++; if (!cond) { fails++; console.log('FAIL ' + what); } }
const EVERYDAY = {}; PT.SETTINGS.forEach((s) => { EVERYDAY[s.id] = s.def; }); EVERYDAY.cities = 12;
const cache = new Map();
function planet(seed, over) { const key = seed + JSON.stringify(over || {}); if (!cache.has(key)) { cache.set(key, PT.make(seed, { ...EVERYDAY, ...(over || {}) })); planets++; } return cache.get(key); }
const SEEDS = [7, 101];
const landShare = (P, kinds) => { let a = 0; for (const k of kinds) a += P.facts.shares[k]; return a / P.facts.land; };

// 1. the page: nothing loaded, nothing kept, nothing read about the machine
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
// Legal (RL-415) and Narrative: one mix name had to change, and "As today" means nothing to a player
for (const w of ['Home' + 'world', 'As to' + 'day']) ok(!html.includes(w), 'the page still says "' + w + '"');
ok(html.includes("['Standard', function"), 'the mix that puts every setting on its everyday step is not called Standard');
ok(html.includes('Made with AI assistance (Claude). A prototype for the team; not for a public page.'), 'the AI line is missing from the top of the page');
// the Executive Producer, 19 December 2026: the first screen says plainly that these are not the game's own planets
// and Legal (RL-417): the line by the code must not say the same planet comes out anywhere, which would contradict it
ok(html.includes('The same code makes the same planet in this toy.') && !/same planet anywhere/.test(html), 'the line by the planet code does not say "in this toy"');
ok(/<div id="top">[^]*?<p id="ownLine">These planets are shaped like the game's, but the toy makes them itself\. They are not the game's own planets, and a seed here is a different planet in the game\.<\/p>\s*<\/div>/.test(html), 'the top of the page no longer says that these are not the game\'s own planets');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
ok(!/\r/.test(html), 'the page has CR line ends');
ok(!/opacity|globalAlpha|transition|animation:|blur\(/.test(html), 'the page fades, blurs or animates something in its styles');

// 2. the settings themselves
ok(PT.SETTINGS.length === 26, 'the toy has ' + PT.SETTINGS.length + ' settings, not 26 (25 and the great landmark\'s own switch)');
ok(PT.SETTINGS.filter((s) => s.main).length === 7, 'the toy does not put exactly seven settings up front');
// Orb, 20 December 2026: the number of continents and their shape, organised logically. They sit side by side up front, the number first; no step of
// the shape is really a number ("One great continent", "Twin continents"), and islands are a number of continents, not a shape
{ const ci = PT.SETTINGS.findIndex((s) => s.id === 'count'), si = PT.SETTINGS.findIndex((s) => s.id === 'shape'), C = PT.SETTINGS[ci], Sh = PT.SETTINGS[si];
  ok(ci >= 0 && si === ci + 1 && C.main === 1 && Sh.main === 1 && C.group === Sh.group, 'the number of continents and their shape are not side by side up front');
  ok(JSON.stringify(C.steps) === JSON.stringify(['One', 'Two', 'Three to five', 'Six or more', 'Many islands']) && JSON.stringify(Sh.steps) === JSON.stringify(['Realistic', 'Long and winding', 'Ring around a sea', 'Shattered']), 'the steps of the number of continents or of their shape are not the ones agreed');
  ok(!/Twin continents|One great continent/.test(html) && html.includes("name: 'The main settings'") && !html.includes('The main six'), 'the page still has a shape that is really a number, or still calls the front group by a count'); }
// World's read of the toy, 19 December 2026: rivers are written in the game and switched off, not built; five settings carry a cost.
// World's read of the second sitting, 20 December 2026: the number of continents carries a cost, and where mountains rise carries two, each under its own name
ok(/tuned over many seeds, not as a promise on every seed/.test(readme), 'README.md does not say that the three new behaviours are targets and not promises');
ok(PT.SETTINGS.every((s) => ['built', 'off', 'dial', 'new'].includes(s.today)) && PT.SETTINGS.find((s) => s.id === 'rivers').today === 'off', 'a setting does not say where it stands in the game today, or rivers are called built');
ok(['cities', 'megas', 'rugged', 'great', 'worn'].every((id) => (PT.SETTINGS.find((s) => s.id === id).cost || '').length > 30) && PT.SETTINGS.filter((s) => s.cost).length === 6, 'World\'s costs are not on the five settings they belong to');
for (const s of PT.SETTINGS) {
  ok(PT.GROUPS.some((g) => g.id === s.group), s.id + ': no such group');
  if (!s.number) ok(s.def >= 0 && s.def < s.steps.length && s.steps.length >= 2, s.id + ': its everyday step is not one of its steps');
  ok(readme.includes(s.name), 'README.md does not name the setting "' + s.name + '"');
  if (s.cost) ok(readme.includes('- **' + s.name + ':** ' + s.cost + '.'), 'README.md does not carry World\'s cost for ' + s.name);
  if (s.costs) for (const c of s.costs) ok(readme.includes('- **' + c[0] + ':** ' + c[1] + '.'), 'README.md does not carry World\'s cost for ' + c[0]);
  if (s.id === 'count') ok(/replaces its continents/.test(s.cost || '') && /ice cap counts as extra land/.test(s.cost || ''), 'the number of continents does not carry World\'s cost of 20 December (it replaces the game\'s continents; the ice cap is extra land)');
  if (s.id === 'ranges') ok(Array.isArray(s.costs) && s.costs.length === 2 && s.costs[0][0] === 'Where plates meet' && s.steps.includes(s.costs[0][0]) && /bent belts/.test(s.costs[0][1]) && s.costs[1][0] === 'Coast ranges and cliffs' && /tuned, not exact per seed/.test(s.costs[1][1]), 'where mountains rise does not carry World\'s two costs of 20 December (plate ranges; coast ranges and cliffs)');
  if (s.id === 'rivers') ok(/\| Rivers \|[^\n]*\| Written in the game, switched off \|/.test(readme) && !/\| Rivers \|[^\n]*Built in the game/.test(readme), 'README.md still calls rivers built in the game');
  if (!s.number) for (const st of s.steps) ok(readme.includes(st), 'README.md does not name the step "' + st + '" of ' + s.name);
}

// 3. the same seed and steps make the same planet; a held step stays held; a rolled one moves with the seed
{
  const a = PT.make(7, {}), b = PT.make(7, {});
  let diff = 0; for (let i = 0; i < a.kind.length; i++) if (a.kind[i] !== b.kind[i] || a.road[i] !== b.road[i] || a.urban[i] !== b.urban[i]) diff++;
  ok(diff === 0 && a.places.length === b.places.length, 'the same seed made two different planets');
  planets += 2;
  let held = 0, moved = new Set();
  for (let seed = 1; seed <= 40; seed++) { const st = PT.resolve(seed, { shape: 3, megas: 3 }); if (st.shape === 3 && st.megas === 3) held++; moved.add(st.ranges); }
  ok(held === 40, 'a held setting changed when the seed changed');
  ok(moved.size >= 4, 'a rolled setting hardly moves from seed to seed (' + moved.size + ' steps seen in 40 seeds)');
  ok(PT.resolve(5, {}).size === 2, 'the planet\'s size was rolled; it should stay on medium until it is chosen');
  for (const seed of [3, 99, 123456]) {
    const picks = { ...EVERYDAY, shape: 2, count: 4, megas: 2, cities: 20, rain: -1 }, back = PT.parse(PT.code(seed, picks));
    ok(back && back.seed === seed && PT.SETTINGS.every((s) => back.picks[s.id] === picks[s.id]), 'a planet code does not read back as the seed and steps it was made from');
  }
  for (const bad of ['', 'hello', '7', '7.abc', '7.' + '0'.repeat(PT.SETTINGS.length + 1), '7.' + '0'.repeat(24)]) ok(PT.parse(bad) === null, 'the text "' + bad + '" was taken for a planet code');
}

for (const seed of SEEDS) {
  const tag = 'seed ' + seed + ': ';
  // 4. land and sea, mountains, ice: what was asked is what was made
  R.landShare.forEach((want, step) => { const P = planet(seed, { sea: step }); ok(Math.abs(P.facts.land - want) < 0.035, tag + PT.SETTINGS[1].steps[step] + ': land is ' + (P.facts.land * 100).toFixed(1) + '% of the planet; the step asks for ' + want * 100 + '%'); });
  let lastM = -1;
  R.mountainShare.forEach((want, step) => {
    const P = planet(seed, { mshare: step, ice: 0 }), got = P.facts.mountains;
    ok(Math.abs(got - want) < 0.012 + 0.2 * want, tag + 'mountains are ' + (got * 100).toFixed(1) + '% of the land; the step asks for ' + want * 100 + '%');
    ok(got > lastM, tag + 'more mountains were asked for and fewer came'); lastM = got;
  });
  let lastI = -1;
  R.iceLat.forEach((lat, step) => { const P = planet(seed, { ice: step }); ok(step === 0 ? P.facts.ice === 0 : P.facts.ice > lastI, tag + 'polar ice step ' + step + ' covers ' + (P.facts.ice * 100).toFixed(1) + '%' + (step === 0 ? '; "None" must be none' : ', not more than the step before')); lastI = P.facts.ice; });

  // 5. climate
  const cold = planet(seed, { temp: 0 }), hot = planet(seed, { temp: 4 });
  ok(landShare(cold, [K.tundra, K.taiga, K.ice]) > landShare(hot, [K.tundra, K.taiga, K.ice]) + 0.05, tag + 'a cold planet has no more cold land than a hot one');
  ok(landShare(hot, [K.desert, K.savanna, K.jungle]) > landShare(cold, [K.desert, K.savanna, K.jungle]) + 0.05, tag + 'a hot planet has no more hot land than a cold one');
  ok(landShare(planet(seed, { rain: 0 }), [K.desert]) > landShare(planet(seed, { rain: 4 }), [K.desert]) + 0.1, tag + 'an arid planet has no more desert than a drenched one');
  ok(landShare(planet(seed, { forest: 3 }), [K.forest, K.jungle, K.taiga]) > landShare(planet(seed, { forest: 0 }), [K.forest, K.jungle, K.taiga]) + 0.1, tag + 'thick forest cover has no more trees than bare');
  { const P = planet(seed, { bands: 2 }); let top = 0; for (const k of [K.tundra, K.taiga, K.plains, K.forest, K.desert, K.savanna, K.jungle, K.wetland]) top = Math.max(top, P.facts.shares[k] / P.facts.land); ok(top > 0.5, tag + 'one climate everywhere: the commonest climate is only ' + (top * 100).toFixed(0) + '% of the land'); }

  // 6. water on the land
  ok(planet(seed, { rivers: 0 }).facts.rivers === 0, tag + 'rivers "None" has rivers');
  ok(planet(seed, { rivers: 3 }).facts.rivers > planet(seed, { rivers: 1 }).facts.rivers, tag + '"Many" rivers are no more than "Few"');
  ok(planet(seed, { lakes: 0 }).facts.lakes === 0 && planet(seed, { lakes: 3 }).facts.lakes > planet(seed, { lakes: 1 }).facts.lakes, tag + 'the lakes setting does not move the lakes');

  // 7. places: what was asked or a line saying why not; never in water, on ice, on a peak or in a river
  for (const [over, name] of [[{}, 'everyday'], [{ cities: 24, megas: 4, towns: 3 }, 'crowded'], [{ cities: 24, megas: 4, sea: 4, ice: 4 }, 'crowded ocean ice age'], [{ cities: 0, megas: 0, towns: 0 }, 'empty'], [{ size: 0, cities: 4, megas: 4, sea: 4, ice: 4, count: 0, shape: 0, towns: 3 }, 'a tiny ocean ice-age planet with one continent']]) {
    const P = planet(seed, over), st = P.steps, f = P.facts, askT = Math.round(P.size.towns * R.townMul[st.towns]);
    ok(f.cities <= st.cities && f.megacities <= st.megas && f.towns <= askT, tag + name + ': more places than were asked for');
    for (const [got, asked, word] of [[f.megacities, st.megas, 'megacit'], [f.cities, st.cities, 'cit'], [f.towns, askT, 'town']]) ok(got === asked || P.notes.some((n) => n.includes(word) && n.includes('room for ' + got)), tag + name + ': ' + got + ' of ' + asked + ' ' + word + '... were placed and no line says so');
    if (st.size === 0) ok(f.megacities < st.megas, tag + name + ': four megacities fitted, so this planet no longer tests a planet that falls short');
    // the ground a place may stand on leaves out water, ice, peaks and rivers, whatever the score
    let open = 0; for (let i = 0; i < P.fit.length; i++) { const k = P.kind[i]; if (P.fit[i] >= 0 && (!P.land[i] || k === K.ice || k === K.lake || k === K.mountains || k === K.snow || k === K.seaIce || P.river[i])) open++; }
    ok(open === 0, tag + name + ': ' + open + ' places of water, ice, peak or river are open to building');
    let bad = 0;
    for (const pl of P.places) { const k = P.kind[pl.i]; if (!P.land[pl.i] || k === K.ice || k === K.lake || k === K.mountains || k === K.snow || k === K.seaIce || P.river[pl.i]) bad++; }
    ok(bad === 0, tag + name + ': ' + bad + ' places stand in water, on ice, on a peak or in a river');
    let wet = 0; for (let i = 0; i < P.urban.length; i++) if (P.urban[i] && (!P.land[i] || P.kind[i] === K.lake || P.kind[i] === K.ice || P.river[i])) wet++;
    ok(wet === 0, tag + name + ': ' + wet + ' built-up places lie in water, on ice or in a river');
    const mega = P.places.find((p) => p.type === 'megacity'), city = P.places.find((p) => p.type === 'city');
    if (mega && city) ok(Math.abs(mega.reach / city.reach - R.megaReach) < 1e-6, tag + name + ': a megacity does not reach ' + R.megaReach + ' times as far as a city');
  }
  ok(planet(seed, { sprawl: 2 }).places[0].reach > planet(seed, { sprawl: 0 }).places[0].reach * 1.5, tag + 'sprawling cities reach no further than tight ones');

  // 8. roads: none when none is asked; never over sea, lake or ice
  { const none = planet(seed, { roads: 0 }), main = planet(seed, { roads: 1 }), web = planet(seed, { roads: 2 });
    let n0 = 0, bad = 0, c1 = 0, c2 = 0;
    for (let i = 0; i < none.road.length; i++) { n0 += none.road[i]; c1 += main.road[i]; c2 += web.road[i]; for (const P of [main, web]) if (P.road[i] && (!P.land[i] || P.kind[i] === K.ice || P.kind[i] === K.lake)) bad++; }
    ok(n0 === 0, tag + 'roads "None" has roads'); ok(c1 > 0 && c2 > c1, tag + 'a web has no more road than main roads (' + c1 + ', ' + c2 + ' places of road)');
    ok(bad === 0, tag + bad + ' places of road lie on the sea, a lake or the ice'); }

  // 9. the number of continents, and their shape. A land counts as a continent when it holds 4% of the land or more (the page's own count).
  { const lands = (P) => { const a = P.comps.map((c) => c.area).sort((x, y) => y - x), tot = a.reduce((x, y) => x + y, 0); return a.map((x) => x / tot); };
    const NAMES = ['realistic', 'long and winding', 'ring around a sea', 'shattered'];
    for (const shape of [0, 1, 2]) { const nm = tag + NAMES[shape] + ', ';
      const one = lands(planet(seed, { count: 0, shape })), two = lands(planet(seed, { count: 1, shape })), few = lands(planet(seed, { count: 2, shape })), many = lands(planet(seed, { count: 3, shape }));
      ok(one[0] >= 0.75, nm + 'one continent: the biggest land is ' + (one[0] * 100).toFixed(0) + '% of the land');
      ok(two[1] >= 0.28 && two[0] + two[1] >= 0.85, nm + 'two continents: the two biggest lands are ' + (two[0] * 100).toFixed(0) + '% and ' + (two[1] * 100).toFixed(0) + '%');
      const nf = few.filter((x) => x >= 0.05).length, nmny = many.filter((x) => x >= 0.03).length;
      ok(nf >= 3 && nf <= 5, nm + 'three to five continents: there are ' + nf); ok(nmny >= 6, nm + 'six or more continents: there are ' + nmny); }
    for (const shape of [0, 1, 3]) { const isl = lands(planet(seed, { count: 4, shape })); ok(isl[0] < 0.2 && isl.length >= 40, tag + NAMES[shape] + ', many islands: the biggest land is ' + (isl[0] * 100).toFixed(0) + '% of the land, of ' + isl.length + ' lands'); }
    // a shattered land is cut by the sea but mostly holds together: more lands than a realistic one, and still one main body
    { const sh = planet(seed, { count: 0, shape: 3 }), re = planet(seed, { count: 0, shape: 0 }), l = lands(sh);
      ok(l[0] >= 0.3 && l.filter((x) => x >= 0.05).length <= 6 && !sh.notes.some((t) => /continent/.test(t)), tag + 'shattered, one continent: the biggest piece is ' + (l[0] * 100).toFixed(0) + '% of the land, or the planet complains that a shattered land is in pieces'); }
    // a planet that could not give the number asked says so, and one that did says nothing
    for (const count of [0, 1, 2, 3]) for (const shape of [0, 1]) { const P = planet(seed, { count, shape }), n = P.facts.continents, met = count === 0 ? n === 1 : count === 1 ? n === 2 : count === 2 ? n >= 3 && n <= 5 : n >= 6, said = P.notes.some((t) => /^You asked for (one continent|two continents|three to five continents|six or more continents)\. This planet has \d+\.$/.test(t));
      ok(met !== said, tag + 'count step ' + count + ', shape ' + shape + ': the planet has ' + n + ' continents and ' + (said ? 'says it fell short' : 'says nothing')); }
    // islands thrown up by volcanoes never join two continents
    { const l = lands(planet(seed, { count: 1, volcano: 2 })); ok(l[1] >= 0.28 && l[0] + l[1] >= 0.85, tag + 'two continents with many volcanoes: the two biggest lands are ' + (l[0] * 100).toFixed(0) + '% and ' + (l[1] * 100).toFixed(0) + '%'); }
    // a winding land is thin: on the whole its ground lies nearer the sea than a realistic land's does; a shattered land has more coast for its size
    const inland = (P) => { let d = 0, l = 0; for (let i = 0; i < P.land.length; i++) if (P.land[i]) { l += P.area[i]; d += P.dcoast[i] * P.area[i]; } return d / l; }, coast = (P) => { let c = 0, l = 0; for (let i = 0; i < P.land.length; i++) if (P.land[i]) { l++; if (P.dcoast[i] <= 1) c++; } return c / l; };
    for (const count of [0, 1]) ok(inland(planet(seed, { count, shape: 1 })) < inland(planet(seed, { count, shape: 0 })) * 0.85, tag + 'long and winding land, count step ' + count + ': its ground lies ' + inland(planet(seed, { count, shape: 1 })).toFixed(1) + ' from the sea on the whole, realistic land ' + inland(planet(seed, { count, shape: 0 })).toFixed(1) + '; it is no thinner');
    ok(coast(planet(seed, { count: 0, shape: 3 })) > coast(planet(seed, { count: 0, shape: 0 })) * 1.3, tag + 'shattered land has no more coast for its size than realistic land');
    // a ring holds a sea of its own: a second body of sea water, apart from the ocean
    const P = planet(seed, { count: 0, shape: 2 }), W = P.W, H = P.H, seen = new Uint8Array(W * H), seas = [];
    for (let s = 0; s < W * H; s++) { if (P.land[s] || seen[s]) continue; let a = 0; const st = [s]; seen[s] = 1; while (st.length) { const c = st.pop(), y = (c / W) | 0, x = c - y * W; a += P.area[c]; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const yy = y + dy; if (yy < 0 || yy >= H) continue; const n = yy * W + ((x + dx + W) % W); if (!P.land[n] && !seen[n]) { seen[n] = 1; st.push(n); } } } seas.push(a); }
    seas.sort((a, b) => b - a); const all = seas.reduce((a, b) => a + b, 0);
    ok(seas.length >= 2 && seas[1] / all > 0.02, tag + 'a ring around a sea: there is no second sea (' + seas.length + ' bodies of water)'); }

  // 10. where the ranges form
  { const stats = (P) => { let n = 0, e = 0, dc = 0, ld = 0, ln = 0; for (let i = 0; i < P.land.length; i++) { if (!P.land[i]) continue; ld += P.dcoast[i]; ln++; if (P.kind[i] === K.mountains || P.kind[i] === K.snow) { n++; dc += P.dcoast[i]; if (P.east[i] < P.west[i]) e++; } } return { eastShare: e / Math.max(1, n), coastRatio: (dc / Math.max(1, n)) / (ld / Math.max(1, ln)) }; };
    const E = stats(planet(seed, { ranges: 1, mshare: 3 })), Wt = stats(planet(seed, { ranges: 2, mshare: 3 })), C = stats(planet(seed, { ranges: 3, mshare: 3 })), Mid = stats(planet(seed, { ranges: 4, mshare: 3 }));
    ok(E.eastShare > 0.7, tag + 'ranges on continents\' east sides: only ' + (E.eastShare * 100).toFixed(0) + '% of the mountains are nearer the east coast');
    ok(Wt.eastShare < 0.3, tag + 'ranges on continents\' west sides: ' + (Wt.eastShare * 100).toFixed(0) + '% of the mountains are nearer the east coast');
    ok(C.coastRatio < 0.8, tag + 'ranges along every coast stand as far inland as the land does on the whole');
    ok(Mid.coastRatio > 1.3, tag + 'ranges down the middle stand no further inland than the land does on the whole');
    // Orb, 20 December 2026: variety. A range is not always the same few steps from the sea: some of it stands right at the sea as cliffs,
    // some well inland, most between. Held for the coast rules and for "where plates meet".
    const GS = 512 / 384, where = (P) => { let n = 0, sea = 0, far = 0; for (let i = 0; i < P.land.length; i++) if (P.kind[i] === K.mountains || P.kind[i] === K.snow) { n++; const d = P.dcoast[i] / GS; if (d <= 1.5) sea++; else if (d >= 7) far++; } return { sea: sea / Math.max(1, n), far: far / Math.max(1, n), mid: (n - sea - far) / Math.max(1, n) }; };
    for (const [rg, name] of [[1, 'east coasts'], [2, 'west coasts'], [3, 'every coast'], [0, 'where plates meet']]) { const v = where(planet(seed, { ranges: rg, mshare: 3 }));
      ok(v.sea >= 0.06 && v.far >= 0.12 && v.mid >= 0.3, tag + name + ': ' + (v.sea * 100).toFixed(0) + '% of the mountains stand at the sea, ' + (v.mid * 100).toFixed(0) + '% between and ' + (v.far * 100).toFixed(0) + '% well inland; a range should do all three'); }
    { const P = planet(seed, { ranges: 1, mshare: 3 }); ok(P.facts.cliffs >= 0.05 && PT.facts(P).some((t) => /^Mountains meet the sea along \d+% of the coast, as cliffs\.$/.test(t)), tag + 'east coasts: the planet does not say that mountains meet the sea as cliffs'); }
    ok(R.coastOff[0] <= 0.5 && R.coastOff[1] >= 12 && R.coastWide[1] >= 2 * R.coastWide[0], 'the rules no longer let a coast range wander from the sea to well inland, or vary in width'); }

  // 11. the world's story
  ok(planet(seed, { great: 1 }).marks.some((mk) => mk.type === 'great'), tag + 'one great landmark was asked for and none stands');
  ok(!planet(seed, { great: 0 }).marks.some((mk) => mk.type === 'great'), tag + 'a great landmark stands unasked');
  ok(planet(seed, { landmarks: 2 }).marks.length > planet(seed, { landmarks: 0 }).marks.length, tag + '"Many" landmarks are no more than "Rare"');
  ok(planet(seed, { worn: 0 }).craters.length === 0 && planet(seed, { worn: 2 }).craters.length > planet(seed, { worn: 1 }).craters.length && !planet(seed, { worn: 0 }).places.some((p) => p.ruined), tag + 'the wear setting does not move the old craters, or an untouched world has ruins');
  for (const c of planet(seed, { worn: 2 }).craters) if (!planet(seed, { worn: 2 }).land[c.i]) { ok(false, tag + 'an old crater lies in the sea'); break; }
  ok(planet(seed, { volcano: 2 }).facts.islands >= planet(seed, { volcano: 0 }).facts.islands, tag + 'many volcano chains leave fewer islands than none');
}
// 12. size: a bigger planet has more places, by the game's own table
{ const small = PT.resolve(9, { size: 1, cities: -1 }), big = PT.resolve(9, { size: 3, cities: -1 });
  ok(small.cities >= 2 && small.cities <= 6 && big.cities >= 12 && big.cities <= 36, 'rolled city counts do not follow the planet\'s size (' + small.cities + ' on small, ' + big.cities + ' on big)');
  ok(PT.SIZES.map((s) => s.cities).join() === '2,4,12,24,48' && PT.SIZES.map((s) => s.towns).join() === '4,12,44,88,176', 'the sizes\' own city and town counts are not World\'s table'); }
// 13. the pictures: flat colour, and the globe shows the same planet as the flat map
{ const P = planet(7, {}), tex = PT.paint(P), S = 200, buf = new Uint8ClampedArray(S * S * 4), set = new Set();
  PT.globe(P, tex, buf, S, 0.4, 0.3);
  for (let o = 0; o < tex.length; o += 4) set.add(tex[o] << 16 | tex[o + 1] << 8 | tex[o + 2]);
  ok(set.size <= 80, 'the flat map holds ' + set.size + ' colours (it should be flat tones)');
  let match = 0, n = 0;
  for (let k = 0; k < 400; k++) { const sx = 20 + (k % 20) * 8, sy = 20 + Math.floor(k / 20) * 8, i = PT.under(P, sx, sy, S, 0.4, 0.3); if (i < 0) continue; const back = PT.spot(P, i, S, 0.4, 0.3); n++; if (back && Math.abs(back[0] - sx) < 3 && Math.abs(back[1] - sy) < 3) match++; }
  ok(n > 200 && match === n, 'a place picked on the globe is not where the globe draws it (' + match + ' of ' + n + ')');
  ok(PT.facts(P).length >= 5, 'the planet has no lines saying what it is'); }

// 14. the number asked for is the number got, on more seeds than two (realistic land; a planet that falls short says so, section 9)
{ let hit = 0, n = 0;
  for (let seed = 1; seed <= 12; seed++) for (const count of [0, 1, 2, 3]) { const P = planet(seed, { count }), c = P.facts.continents; n++; if (count === 0 ? c === 1 : count === 1 ? c === 2 : count === 2 ? c >= 3 && c <= 5 : c >= 6) hit++; }
  ok(hit >= n - 2, 'on only ' + hit + ' of ' + n + ' planets is the number of continents the number asked for');
  // a planet known to fall short: seed 13 asked for one continent has two, and must say so
  { const P = planet(13, { count: 0 }), c = P.facts.continents; ok(c !== 1, 'seed 13 asked for one continent now has one, so it no longer tests a planet that falls short of the number: pick another');
    ok(c === 1 || P.notes.includes('You asked for one continent. This planet has ' + c + '.'), 'seed 13 has ' + c + ' continents where one was asked for, and no line says so'); }
  // the sea kept between two continents stays sea, however many volcanoes rise: no island joins two continents
  for (const seed of SEEDS) for (const count of [1, 3]) { const P = planet(seed, { count, volcano: 2 }); let kept = 0, wet = 0; for (let i = 0; i < P.land.length; i++) if (P.keepSea[i]) { kept++; if (P.land[i]) wet++; }
    ok(kept > 1000 && wet === 0, 'seed ' + seed + ', count step ' + count + ', many volcanoes: ' + wet + ' places of the sea kept between continents are land (of ' + kept + ')'); } }

// 15. the globe is seen from outside (Orb's third picture had east on the left): with north up, a place further east is drawn further right,
//     and a drag to the right carries the land to the right
{ const P = planet(7), S = 620; let n = 0, right = 0;
  for (let i = 0; i < P.W * P.H; i += 977) { const y = (i / P.W) | 0, x = i - y * P.W; if (Math.abs(y - P.H / 2) > 60) continue; const a = PT.spot(P, i, S, 0.4, 0.2), b = PT.spot(P, y * P.W + ((x + 3) % P.W), S, 0.4, 0.2); if (!a || !b) continue; n++; if (b[0] > a[0]) right++; }
  ok(n >= 20 && right === n, 'on the globe a place further east is drawn further left (' + (n - right) + ' of ' + n + ' places): the globe is mirrored');
  // the globe's own picture agrees with where it says a place is: the colour drawn at a place's spot is that place's colour on the flat map
  { const tex = PT.paint(P), buf = new Uint8ClampedArray(S * S * 4); PT.globe(P, tex, buf, S, 0.4, 0.2); let seen = 0, same = 0;
    for (let i = 0; i < P.W * P.H; i += 53) { const a = PT.spot(P, i, S, 0.4, 0.2); if (!a || Math.hypot(a[0] - S / 2, a[1] - S / 2) > S * 0.47 * 0.8) continue; const o = (Math.floor(a[1]) * S + Math.floor(a[0])) * 4; seen++; if (buf[o] === tex[i * 4] && buf[o + 1] === tex[i * 4 + 1] && buf[o + 2] === tex[i * 4 + 2]) same++; }
    ok(seen > 100 && same >= seen * 0.9, 'the globe\'s picture shows a place\'s own colour at its spot for only ' + same + ' of ' + seen + ' places: the picture is mirrored or turned against its marks'); }
  const mid = PT.under(P, S / 2, S / 2, S, 0.4, 0.2), after = PT.spot(P, mid, S, 0.4 + 40 / (S * 0.47), 0.2);
  ok(!!after && Math.abs(after[0] - (S / 2 + 40)) < 4 && html.includes('state.yaw = drag.yaw + (p[0] - drag.p[0]) / (S * 0.47);') && html.includes('ArrowLeft: [0.15, 0], ArrowRight: [-0.15, 0]'), 'a drag to the right does not carry the land to the right, or the arrow keys turn the other way');
  // with "East coasts" the mountains are on the right of the land, on the globe as on the flat map
  const E = planet(7, { ranges: 1, mshare: 3 }); let l = 0, r = 0;
  for (let i = 0; i < E.land.length; i++) if (E.kind[i] === K.mountains || E.kind[i] === K.snow) { const a = PT.spot(E, i, S, 0, 0); if (!a) continue; let j = i, steps = 0; while (E.land[j] && steps < 400) { j = ((j / E.W) | 0) * E.W + ((j % E.W + 1) % E.W); steps++; } const b = PT.spot(E, j, S, 0, 0); if (!b) continue; if (b[0] > a[0]) r++; else l++; }
  ok(r > 20 && r > l * 5, 'with east coasts chosen, the sea to the east of a mountain is drawn to its right for only ' + r + ' of ' + (l + r) + ' mountain places'); }

// 16. the map is drawn larger with its stair-steps cut: twice the size each time, flat colours only, nothing blended
{ const P = planet(7), tex = PT.paint(P), g1 = PT.grow(tex, P.W, P.H), g2 = PT.grow(g1.data, g1.W, g1.H), pack = (d, o) => (d[o] << 16) | (d[o + 1] << 8) | d[o + 2];
  ok(g2.W === P.W * 4 && g2.H === P.H * 4 && g2.data.length === g2.W * g2.H * 4, 'the larger map is not four times the planet\'s own');
  const was = new Set(); for (let o = 0; o < tex.length; o += 4) was.add(pack(tex, o)); let odd = 0, moved = 0;
  for (let o = 0; o < g2.data.length; o += 4) if (!was.has(pack(g2.data, o))) odd++;
  for (let y = 0; y < P.H; y += 3) for (let x = 0; x < P.W; x += 3) { let same = 0; for (let dy = 0; dy < 4; dy++) for (let dx = 0; dx < 4; dx++) if (pack(g2.data, ((y * 4 + dy) * g2.W + x * 4 + dx) * 4) === pack(tex, (y * P.W + x) * 4)) same++; if (same < 4) moved++; }
  ok(odd === 0, odd + ' places of the larger map have a colour the planet\'s own map does not: something was blended');
  ok(moved === 0, moved + ' places lost more than three quarters of themselves when the map was drawn larger');
  ok(html.includes("firstNote = lines.length - P.notes.length;") && html.includes("if (i >= firstNote) li.className = 'short';") && !html.includes('if (i >= 5) li.className'), 'the page marks a line as the planet\'s own note by counting lines, so a plain fact can be marked as a warning');
  ok(html.includes('state.big = PT.grow(g1.data, g1.W, g1.H);') && html.includes('PT.globe(P, state.big.data, d, S, state.yaw, state.pitch, state.big.W, state.big.H);'), 'the page does not draw the globe from the larger map'); }

// 17. ice (Orb, 20 December 2026): the ice cap is not a continent; ice caps north and south, north only, south only or neither; sea ice where there is no cap
{ const K = PT.KIND, S = PT.SETTINGS, at = S.findIndex((s) => s.id === 'caps'), caps = S[at], ice = S.find((s) => s.id === 'ice');
  ok(caps && S[at - 1].id === 'ice' && caps.group === 'climate' && !caps.main && caps.name === 'Ice caps' && caps.steps.join('|') === 'North and south|North only|South only|Neither', 'there is no "Ice caps" setting next to "Polar ice" with the steps North and south, North only, South only, Neither');
  ok(ice.steps.join('|') === 'None|Small|Normal|Large|Ice age', 'the steps of "Polar ice" still speak of caps, though a pole may have none');
  ok(readme.includes('The third sitting: Orb on ice') && readme.includes('the ice cap doesn\'t count as a continent.') && !/Does the ice cap count as a continent\?/.test(readme), 'README.md does not carry Orb\'s answer on the ice cap, or still asks the question');
  // every older setting rolls as it did before the new one came (the rolls of three seeds, written down from the toy of the second sitting)
  const OLD = { 7: [2,0,4,0,0,0,1,2,3,2,2,2,2,2,0,8,0,2,0,1,0,2,2,0,2], 101: [2,0,2,2,1,2,1,1,2,2,0,2,0,3,2,11,1,2,5,1,1,1,1,0,0], 1234: [2,2,2,0,0,2,2,1,4,2,2,2,0,2,2,16,1,2,0,1,0,1,1,0,1] };
  for (const seed of [7, 101, 1234]) { const r = PT.resolve(seed, {}), now = S.filter((s) => s.id !== 'caps').map((s) => r[s.id]); ok(now.join() === OLD[seed].join(), 'seed ' + seed + ': an older setting rolls differently since the ice caps setting came (' + now.join() + ')'); }
  { let seen = new Set(); for (let seed = 1; seed <= 60; seed++) seen.add(PT.resolve(seed, {}).caps); ok(seen.size === 4, 'over 60 seeds the ice caps setting rolls only ' + seen.size + ' of its 4 steps'); }
  // an older planet code is still read, with the ice caps rolled; a new code carries them as its last mark
  { const old = PT.parse('7.' + '2' + '-'.repeat(24)), neu = PT.code(7, { size: 2, caps: 3 }), back = PT.parse(neu);
    ok(old && old.seed === 7 && old.picks.size === 2 && old.picks.caps === -1, 'a planet code from before the ice caps setting is refused, or does not leave the ice caps rolled');
    ok(neu === '7.2' + '-'.repeat(24) + '3' && back && back.picks.caps === 3 && back.picks.size === 2, 'a planet code does not carry the ice caps as its last mark (' + neu + ')'); }
  const lat = (P, i) => (0.5 - (Math.floor(i / P.W) + 0.5) / P.H) * 180;   // degrees, north up
  for (const seed of SEEDS) for (const iceStep of [2, 3]) { const edge = PT.RULES.iceLat[iceStep], rim = 0.09 * 180 / Math.PI + 0.5;
    for (const step of [0, 1, 2, 3]) { const P = planet(seed, { ice: iceStep, caps: step }), f = P.facts, tag = 'seed ' + seed + ', polar ice step ' + iceStep + ', ice caps "' + caps.steps[step] + '": ';
      for (const pole of [1, -1]) { const name = pole > 0 ? 'north' : 'south', has = step === 0 || (step === 1 && pole > 0) || (step === 2 && pole < 0);
        let capCells = 0, inside = 0, insideIce = 0, floes = 0, holes = 0, seaIn = 0, deepSea = 0, deepFloe = 0, landIn = 0, landIce = 0;
        for (let i = 0; i < P.land.length; i++) { const la = lat(P, i) * pole; if (la < 0) continue; const k = P.kind[i];
          if (k === K.ice) capCells++;
          if (k === K.seaIce) floes++;
          if (k === K.sea) { const y = Math.floor(i / P.W), x = i - y * P.W; if (y > 0 && y < P.H - 1 && [i - P.W, i + P.W, y * P.W + (x + 1) % P.W, y * P.W + (x + P.W - 1) % P.W].filter((j) => P.kind[j] === K.seaIce).length >= 3) holes++; }   // open water with ice on three sides or more
          if (la > edge + rim) { inside++; if (k === K.ice) insideIce++; if (P.land[i]) { landIn++; if (k === K.ice) landIce++; } else { seaIn++; if (la > edge + rim + 9.5) { deepSea++; if (k === K.seaIce) deepFloe++; } } } }
        if (has) { ok(capCells > 0 && (pole > 0 ? f.capNorth : f.capSouth) > 0, tag + 'there is no ice cap in the ' + name);
          ok(inside > 50 && insideIce === inside, tag + 'the ' + name + ' cap is not one sheet: ' + (inside - insideIce) + ' of ' + inside + ' places well inside it are not ice (land ' + landIn + ', sea ' + seaIn + ')'); }
        else { ok(capCells === 0 && (pole > 0 ? f.capNorth : f.capSouth) === 0, tag + 'there are ' + capCells + ' places of ice cap in the ' + name + ', where none was asked for');
          ok(landIce === 0, tag + landIce + ' places of land in the ' + name + ' are under ice, with no cap there');
          if (seaIn > 200) { ok(floes > 0 && (pole > 0 ? f.seaIceNorth : f.seaIceSouth) > 0, tag + 'the ' + name + ' has no cap and no sea ice either');
            ok(holes >= 5, tag + 'the sea ice of the ' + name + ' is not broken: only ' + holes + ' places of open water lie among the floes');
            if (deepSea > 100) ok(deepFloe >= deepSea * 0.9, tag + 'the sea ice of the ' + name + ' is not solid well inside: ' + deepFloe + ' of ' + deepSea + ' places are ice'); } } }
      const want = [': an ice cap at each pole.', ': an ice cap in the north, sea ice in the south.', ': an ice cap in the south, sea ice in the north.', ': no ice cap, sea ice at both poles.'][step];
      ok(PT.facts(P).some((l) => l.includes('Ice covers ') && l.endsWith(' of the planet' + want)), tag + 'no line under the globe says so');
      // nothing is built on a cap and no road crosses it, over land or over sea
      let built = 0; for (let i = 0; i < P.kind.length; i++) if ((P.kind[i] === K.ice || P.kind[i] === K.seaIce) && (P.urban[i] || P.road[i])) built++; for (const pl of P.places) if (P.kind[pl.i] === K.ice || P.kind[pl.i] === K.seaIce) built++; for (const m of P.marks) if (!P.land[m.i] || P.kind[m.i] === K.ice) built++;
      ok(built === 0, tag + built + ' places, roads, landmarks or marked peaks stand on the ice or in the sea');
      // the cap is painted as one flat sheet: the land under it does not show
      { const tex = PT.paint(P), c = PT.COL[K.ice]; let off = 0, n = 0; for (let i = 0; i < P.kind.length; i++) if (P.kind[i] === K.ice && !P.urban[i] && !P.road[i]) { n++; if (tex[i * 4] !== c[0] || tex[i * 4 + 1] !== c[1] || tex[i * 4 + 2] !== c[2]) off++; }
        ok(off === 0, tag + off + ' of ' + n + ' places of ice cap are not painted the one tone of the cap'); } } }
  // no ice at all when polar ice is None, whatever the caps setting says
  for (const step of [0, 1, 2, 3]) { const P = planet(7, { ice: 0, caps: step }); let n = 0; for (let i = 0; i < P.kind.length; i++) if (P.kind[i] === K.ice || P.kind[i] === K.seaIce) n++;
    ok(n === 0 && P.facts.ice === 0 && PT.facts(P).some((l) => l.endsWith('Ice covers 0% of the planet.')), 'polar ice None, ice caps "' + caps.steps[step] + '": ' + n + ' places are ice, or the line under the globe does not say 0%'); }
  // ice is never a continent, and land wholly under the ice is not an island: counted by the ground that shows
  { let buried = 0;
    for (const seed of SEEDS) for (const count of [1, 2, 3]) for (const step of [0, 3]) { const P = planet(seed, { ice: 4, caps: step, count }), free = new Float64Array(P.comps.length); let tot = 0;
      for (let i = 0; i < P.land.length; i++) if (P.land[i] && P.kind[i] !== K.ice) { free[P.comp[i]] += P.area[i]; tot += P.area[i]; }
      const big = Array.from(free).filter((a) => a > tot * 0.04).length, shown = Array.from(free).filter((a) => a > 0).length; if (shown < P.comps.length) buried++;
      ok(P.facts.continents === big && P.facts.islands === shown - big, 'seed ' + seed + ', ice age, ice caps "' + caps.steps[step] + '", count step ' + count + ': the planet says ' + P.facts.continents + ' continents and ' + P.facts.islands + ' islands; by the ground that shows there are ' + big + ' and ' + (shown - big) + ' (' + P.comps.length + ' lands in all)');
      if (step === 3) ok(shown === P.comps.length, 'seed ' + seed + ', ice age with no ice cap, count step ' + count + ': ' + (P.comps.length - shown) + ' lands are wholly under ice'); }
    ok(buried > 0, 'no planet tried had a land wholly under the ice, so the rows above do not show that such a land goes uncounted: pick other seeds'); }
  // the side view: sea ice is a thin slab on the water, and a cap over the sea is ground, not water
  { const P = planet(7, { ice: 3, caps: 1 }), W2 = 200, H2 = 150, buf = new Uint8ClampedArray(W2 * H2 * 4), col = (x, y) => [buf[(y * W2 + x) * 4], buf[(y * W2 + x) * 4 + 1], buf[(y * W2 + x) * 4 + 2]].join();
    let floe = -1, capSea = -1; for (let i = 0; i < P.kind.length; i++) { const x = i % P.W, l = P.kind[i - 1], r = P.kind[i + 1]; if (x < 2 || x > P.W - 3) continue; if (floe < 0 && P.kind[i] === K.seaIce && l === K.seaIce && r === K.seaIce) floe = i; if (capSea < 0 && P.kind[i] === K.ice && !P.land[i] && l === K.ice && r === K.ice && !P.land[i - 1] && !P.land[i + 1]) capSea = i; }
    ok(floe >= 0 && capSea >= 0, 'seed 7 with a large cap in the north has no stretch of sea ice or no cap over the sea to look at from the side');
    if (floe >= 0 && capSea >= 0) { const ground = H2 - 46, si = PT.COL[K.seaIce].join(), ic = PT.COL[K.ice].join();
      PT.strip(P, floe, buf, W2, H2); ok(col(W2 / 2, ground + 1) === si && col(W2 / 2, ground + 20) !== si && col(W2 / 2, ground + 20) !== ic, 'seen from the side, sea ice is not a thin slab on the water (' + col(W2 / 2, ground + 1) + ' over ' + col(W2 / 2, ground + 20) + ')');
      PT.strip(P, capSea, buf, W2, H2); ok(col(W2 / 2, ground + 1) === ic, 'seen from the side, an ice cap over the sea is drawn as water (' + col(W2 / 2, ground + 1) + ')'); } }
  ok(PT.KNAMES[K.ice] === 'ice cap' && PT.KNAMES[K.seaIce] === 'sea ice', 'the ice is not named "ice cap" and "sea ice"');
  ok(/p\.ice = 4; p\.caps = 0;/.test(html), 'the "Ice world" mix does not ask for an ice cap at each pole'); }

// 18. the sea between two continents is not a canal, and the coasts that face each other across it are not ruler-straight (seen on seed 42)
{ const seaWidth = (P) => { const W = P.W, H = P.H, d = new Int16Array(W * H).fill(-1); let q = [];   // how far each place of sea is from land, and that distance along the line between two continents
    for (let i = 0; i < W * H; i++) if (P.land[i]) { d[i] = 0; q.push(i); }
    while (q.length) { const nq = []; for (const i of q) { const y = (i / W) | 0, x = i - y * W; for (const j of [y > 0 ? i - W : -1, y < H - 1 ? i + W : -1, y * W + (x + 1) % W, y * W + (x + W - 1) % W]) if (j >= 0 && d[j] < 0) { d[j] = d[i] + 1; nq.push(j); } } q = nq; }
    const v = []; for (let y = 45; y < H - 45; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (P.land[i] || d[i] > 30) continue; if (P.own[i] !== P.own[y * W + (x + 1) % W] || P.own[i] !== P.own[i + W]) v.push(d[i]); }
    v.sort((a, b) => a - b); return v.length > 40 ? v[Math.floor(v.length * 0.1)] : -1; };
  const facing = (P, reach) => { const W = P.W, H = P.H, d = new Int16Array(W * H).fill(-1), near = new Uint8Array(W * H); let q = [];   // the coast places within reach, over the sea, of the line between two continents
    for (let y = 1; y < H - 1; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (!P.land[i] && (P.own[i] !== P.own[y * W + (x + 1) % W] || P.own[i] !== P.own[i + W])) { d[i] = 0; q.push(i); } }
    while (q.length) { const nq = []; for (const i of q) { const y = (i / W) | 0, x = i - y * W; for (const j of [y > 0 ? i - W : -1, y < H - 1 ? i + W : -1, y * W + (x + 1) % W, y * W + (x + W - 1) % W]) { if (j < 0) continue; if (P.land[j]) { near[j] = 1; continue; } if (d[j] < 0 && d[i] < reach) { d[j] = d[i] + 1; nq.push(j); } } } q = nq; }
    return near; };
  const bend = (P, near) => { const W = P.W, H = P.H, a = [];   // lay a line through the coast round each such place (its own land only): how far the coast strays from the line, against how long it is. A straight coast gives a small number
    for (let y = 50; y < H - 50; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (!near[i] || !P.land[i] || P.dcoast[i] > 1) continue;
      let n = 0, sx = 0, sy = 0, sxx = 0, syy = 0, sxy = 0; const cl = Math.cos((0.5 - (y + 0.5) / H) * Math.PI);
      for (let dy = -9; dy <= 9; dy++) for (let dx = -12; dx <= 12; dx++) { const j = (y + dy) * W + (x + dx + W) % W; if (!P.land[j] || P.dcoast[j] > 1 || P.comp[j] !== P.comp[i]) continue; const X = dx * cl, Y = dy; if (X * X + Y * Y > 81) continue; n++; sx += X; sy += Y; sxx += X * X; syy += Y * Y; sxy += X * Y; }
      if (n < 10) continue; const mx = sx / n, my = sy / n, a11 = sxx / n - mx * mx, a22 = syy / n - my * my, a12 = sxy / n - mx * my, tr = a11 + a22, det = a11 * a22 - a12 * a12, l1 = tr / 2 + Math.sqrt(Math.max(0, tr * tr / 4 - det));
      a.push(Math.sqrt(Math.max(0, tr - l1) / Math.max(1e-9, l1))); }
    a.sort((p, q) => p - q); return a.length > 100 ? a[a.length >> 1] : -1; };
  let sum = 0, n = 0;
  for (const seed of SEEDS) for (const count of [1, 2, 3]) { const P = planet(seed, { count }), w = seaWidth(P);
    ok(w >= 7, 'seed ' + seed + ', count step ' + count + ': the sea between two continents is ' + w + ' places from land at its narrowest tenth: a canal, not a sea');
    if (count > 1) { const b = bend(P, facing(P, 16)); ok(b > 0, 'seed ' + seed + ', count step ' + count + ': too few places of coast face another continent to judge them'); if (b > 0) { sum += b; n++; } } }
  ok(n === 4 && sum / n >= 0.15, 'the coasts that face another continent stray from a straight line by ' + (n ? (sum / n).toFixed(3) : 'nothing') + ' of their length on the whole (four planets); under 0.15 they read as ruler-straight');
  ok(PT.RULES.strait[1] >= 0.5 && PT.RULES.straitWander > 0.15 && PT.RULES.straitRough > 0.5, 'the rules for the sea between two continents no longer make it wide, wandering and rough-edged'); }

console.log(fails ? fails + ' of ' + rows + ' checks FAILED' : 'all ' + rows + ' checks passed');
console.log(planets + ' planets made, on seeds ' + SEEDS.join(' and '));
process.exit(fails ? 1 : 0);
