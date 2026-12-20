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
ok(PT.SETTINGS.length === 25, 'the toy has ' + PT.SETTINGS.length + ' settings, not 25 (24 and the great landmark\'s own switch)');
ok(PT.SETTINGS.filter((s) => s.main).length === 6, 'the toy does not put exactly six settings up front');
// World's read of the toy, 19 December 2026: rivers are written in the game and switched off, not built; five settings carry a cost
ok(PT.SETTINGS.every((s) => ['built', 'off', 'dial', 'new'].includes(s.today)) && PT.SETTINGS.find((s) => s.id === 'rivers').today === 'off', 'a setting does not say where it stands in the game today, or rivers are called built');
ok(['cities', 'megas', 'rugged', 'great', 'worn'].every((id) => (PT.SETTINGS.find((s) => s.id === id).cost || '').length > 30) && PT.SETTINGS.filter((s) => s.cost).length === 5, 'World\'s costs are not on the five settings they belong to');
for (const s of PT.SETTINGS) {
  ok(PT.GROUPS.some((g) => g.id === s.group), s.id + ': no such group');
  if (!s.number) ok(s.def >= 0 && s.def < s.steps.length && s.steps.length >= 2, s.id + ': its everyday step is not one of its steps');
  ok(readme.includes(s.name), 'README.md does not name the setting "' + s.name + '"');
  if (s.cost) ok(readme.includes(s.cost), 'README.md does not carry World\'s cost for ' + s.name);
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
  for (let seed = 1; seed <= 40; seed++) { const st = PT.resolve(seed, { shape: 4, megas: 3 }); if (st.shape === 4 && st.megas === 3) held++; moved.add(st.ranges); }
  ok(held === 40, 'a held setting changed when the seed changed');
  ok(moved.size >= 4, 'a rolled setting hardly moves from seed to seed (' + moved.size + ' steps seen in 40 seeds)');
  ok(PT.resolve(5, {}).size === 2, 'the planet\'s size was rolled; it should stay on medium until it is chosen');
  for (const seed of [3, 99, 123456]) {
    const picks = { ...EVERYDAY, shape: 5, megas: 2, cities: 20, rain: -1 }, back = PT.parse(PT.code(seed, picks));
    ok(back && back.seed === seed && PT.SETTINGS.every((s) => back.picks[s.id] === picks[s.id]), 'a planet code does not read back as the seed and steps it was made from');
  }
  for (const bad of ['', 'hello', '7', '7.abc', '7.' + '0'.repeat(PT.SETTINGS.length + 1)]) ok(PT.parse(bad) === null, 'the text "' + bad + '" was taken for a planet code');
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
  for (const [over, name] of [[{}, 'everyday'], [{ cities: 24, megas: 4, towns: 3 }, 'crowded'], [{ cities: 24, megas: 4, sea: 4, ice: 4 }, 'crowded ocean ice age'], [{ cities: 0, megas: 0, towns: 0 }, 'empty'], [{ size: 0, cities: 4, megas: 4, sea: 4, ice: 4, shape: 3, towns: 3 }, 'a tiny ocean ice-age planet with one continent']]) {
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

  // 9. continent shapes
  { const one = planet(seed, { shape: 3 }).facts, twin = planet(seed, { shape: 4 }).facts, arch = planet(seed, { shape: 2 }).facts, shat = planet(seed, { shape: 6 }).facts;
    ok(one.biggest > 0.85, tag + 'one great continent: the biggest land is ' + (one.biggest * 100).toFixed(0) + '% of the land');
    ok(twin.biggest + twin.second > 0.85 && twin.second > 0.2, tag + 'twin continents: the two biggest lands are ' + (twin.biggest * 100).toFixed(0) + '% and ' + (twin.second * 100).toFixed(0) + '%');
    ok(arch.continents + arch.islands >= 40, tag + 'super archipelago: only ' + (arch.continents + arch.islands) + ' lands');
    ok(shat.continents >= 6, tag + 'shattered: only ' + shat.continents + ' continents');
    const coast = (P) => { let c = 0, l = 0; for (let i = 0; i < P.land.length; i++) if (P.land[i]) { l++; if (P.dcoast[i] <= 1) c++; } return c / l; };
    ok(coast(planet(seed, { shape: 1 })) > coast(planet(seed, { shape: 0 })) * 1.25, tag + 'snakey land has no more coast for its size than realistic land');
    // a ring holds a sea of its own: a second body of sea water, apart from the ocean
    const P = planet(seed, { shape: 5 }), W = P.W, H = P.H, seen = new Uint8Array(W * H), seas = [];
    for (let s = 0; s < W * H; s++) { if (P.land[s] || seen[s]) continue; let a = 0; const st = [s]; seen[s] = 1; while (st.length) { const c = st.pop(), y = (c / W) | 0, x = c - y * W; a += P.area[c]; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const yy = y + dy; if (yy < 0 || yy >= H) continue; const n = yy * W + ((x + dx + W) % W); if (!P.land[n] && !seen[n]) { seen[n] = 1; st.push(n); } } } seas.push(a); }
    seas.sort((a, b) => b - a); const all = seas.reduce((a, b) => a + b, 0);
    ok(seas.length >= 2 && seas[1] / all > 0.02, tag + 'a ring round an inland sea: there is no second sea (' + seas.length + ' bodies of water)'); }

  // 10. where the ranges form
  { const stats = (P) => { let n = 0, e = 0, dc = 0, ld = 0, ln = 0; for (let i = 0; i < P.land.length; i++) { if (!P.land[i]) continue; ld += P.dcoast[i]; ln++; if (P.kind[i] === K.mountains || P.kind[i] === K.snow) { n++; dc += P.dcoast[i]; if (P.east[i] < P.west[i]) e++; } } return { eastShare: e / Math.max(1, n), coastRatio: (dc / Math.max(1, n)) / (ld / Math.max(1, ln)) }; };
    const E = stats(planet(seed, { ranges: 1, mshare: 3 })), Wt = stats(planet(seed, { ranges: 2, mshare: 3 })), C = stats(planet(seed, { ranges: 3, mshare: 3 })), Mid = stats(planet(seed, { ranges: 4, mshare: 3 }));
    ok(E.eastShare > 0.7, tag + 'ranges on continents\' east sides: only ' + (E.eastShare * 100).toFixed(0) + '% of the mountains are nearer the east coast');
    ok(Wt.eastShare < 0.3, tag + 'ranges on continents\' west sides: ' + (Wt.eastShare * 100).toFixed(0) + '% of the mountains are nearer the east coast');
    ok(C.coastRatio < 0.8, tag + 'ranges along every coast stand as far inland as the land does on the whole');
    ok(Mid.coastRatio > 1.3, tag + 'ranges down the middle stand no further inland than the land does on the whole'); }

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

console.log(fails ? fails + ' of ' + rows + ' checks FAILED' : 'all ' + rows + ' checks passed');
console.log(planets + ' planets made, on seeds ' + SEEDS.join(' and '));
process.exit(fails ? 1 : 0);
