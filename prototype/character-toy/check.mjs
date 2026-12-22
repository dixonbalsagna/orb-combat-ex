// Checks the character toy's engine with no browser: it pulls the two data blocks and the engine out of index.html and runs them.
//   node prototype/character-toy/check.mjs            checks the index.html beside this file
//   node prototype/character-toy/check.mjs <file>     checks another copy
// Plain Node, no dependencies. It prints 'all checks passed' and exits 0, or lists what failed and exits 1. It takes a minute or so.
// What it covers: the same seed and clicks give the same cards and fighter; budgets, strain, making room and the shelf; Combat's and
// Game Design's sums; the transformation gate; tampered and sloppy files; the campaign by the automatic rule and by hand; export and
// import; that every player pick of hair colour, style and aura is taken once it is unlocked; that what the toy itself rolls, a starter
// or a card, never lands on the look still checked on shipped things; that hair levels stack in order; what unlocks what; and the
// feedback a friend sends back; and the kinds of opponent, what they do to a fight's chance, and the fight told in beats.
import { readFileSync, existsSync, readdirSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
const html = readFileSync(process.argv[2] || new URL('./index.html', import.meta.url), 'utf8');
const block = (id) => { const m = html.match(new RegExp('<script[^>]*id="' + id + '"[^>]*>([^]*?)</script>')); if (!m) throw new Error('no block ' + id); return m[1]; };
const CAT = JSON.parse(block('catalog')), TOY = JSON.parse(block('toy'));
const ENGINE = new Function(block('engine') + '\nreturn ENGINE;')();
const E = ENGINE(CAT, TOY), T = TOY.tracks;
let fails = 0; const ok = (c, m) => { if (!c) { fails++; if (fails < 40) console.log('FAIL', m); } };
const canon = (o) => JSON.stringify(o, (k, v) => (v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.keys(v).sort().map((x) => [x, v[x]])) : v));
const BADTEXT = /undefined|NaN|\[object|null\b/;
function checkState(S, where) {
  const bad = E.validateBuild(S.fighter.build); ok(!bad.length, where + ': build fails its own check: ' + bad.join('; '));
  const b = E.beamOf(E.recipeOf(S.fighter)); if (S.fighter.beamFrom === 'aura') ok(S.fighter.build.picks.beam === b.family, where + ': beam does not follow the aura');
  E.sheet(S).forEach((r) => ok(typeof r.text === 'string' && r.text.length > 0 && !BADTEXT.test(r.text + (r.use || '') + (r.strain || '')), where + ': sheet row broken: ' + r.id + ' ' + r.text));
  const ex = E.exportState(S), im = E.importState(JSON.parse(JSON.stringify(ex)));
  ok(im.ok, where + ': import refused its own export: ' + (im.reasons || []).join('; '));
  if (im.ok) { ok(canon(im.state.fighter) === canon(S.fighter), where + ': fighter changed in export/import'); ok(canon(im.state.run) === canon(S.run), where + ': run changed in export/import'); }
}
function checkCards(S, cards, where) {
  ok(new Set(cards.map((c) => c.key)).size === cards.length, where + ': repeated card');
  for (const c of cards) {
    ok(!BADTEXT.test([c.title].concat(c.lines, [c.note || '']).join(' | ')), where + ': card text: ' + [c.title].concat(c.lines).join(' | '));
    const pk = c.next.fighter.build.picks; ok(pk.grabs.length >= 1 && pk.grabs.length <= T.grabs.max, where + ': grab count');
    const overs = E.BUILD.map((t) => E.overOf(c.next.fighter, t)); ok(E.canTake(c) === overs.every((o) => o <= TOY.strain.max), where + ': canTake disagrees with the budgets');
    if (E.canTake(c)) { const bad = E.validateBuild(c.next.fighter.build); ok(!bad.length, where + ': card "' + c.title + '" gives a bad build: ' + bad.join('; ')); }
    if (S.run.playthrough === 1) ok(!/^form|^size/.test(c.track) && !/^form|^size/.test(c.track2 || ''), where + ': a transformation card on playthrough 1: ' + c.title);
  }
}
// 1. sandbox visits: same seed and clicks, same cards and fighter; budgets, strain and make-room
function sandbox(seed, steps, trace) {
  const S = E.newRun(seed);
  for (let i = 0; i < steps; i++) {
    if (i === 30) { S.run.playthrough = 2; S.run.feat = true; } if (i === 70) S.run.playthrough = 3; if (i === 110) S.run.playthrough = 4;
    const venue = TOY.venues[(i * 7 + seed) % 3].id, held = []; let cards = E.offer(S, venue, held);
    if (i % 5 === 4) { E.dismiss(S); cards = E.offer(S, venue, held); }
    trace.push(cards.map((c) => c.title + '|' + c.lines.join('|')).join(' || '));
    ok(cards.length === 3, `seed ${seed} step ${i} ${venue}: ${cards.length} cards`); checkCards(S, cards, `seed ${seed} step ${i}`);
    let c = cards.find((x) => x.track === 'formLevel') || cards[(i * 3 + seed) % cards.length];
    if (c && !E.canTake(c)) {      // make room on the card until it can be taken, as the page does
      const st = c.next; let guard = 0;
      while (!E.fits(st.fighter) && guard++ < 30) { const tid = E.BUILD.find((t) => E.overOf(st.fighter, t) > TOY.strain.max), opts = E.roomOptions(st, tid); ok(opts.length > 0, `seed ${seed} step ${i}: over budget with nothing to shelve in ${tid}`); if (!opts.length) break; ok(E.makeRoom(st, tid, opts[(i + guard) % opts.length].key), 'makeRoom refused its own option'); }
      ok(E.canTake(c), `seed ${seed} step ${i}: could not make room`);
    }
    if (c) ok(E.take(S, c), 'take refused');
    if (i % 11 === 3 && S.run.shelf.length) E.putBack(S, i % S.run.shelf.length);
    checkState(S, `seed ${seed} step ${i}`);
  }
  return S;
}
let shelved = 0, strained = 0;
for (const seed of [1, 2, 3, 7, 42, 999]) {
  const t1 = [], t2 = [], a = sandbox(seed, 150, t1), b = sandbox(seed, 150, t2);
  ok(t1.join('\n') === t2.join('\n'), `seed ${seed}: the same clicks gave different offers`); ok(canon(a) === canon(b), `seed ${seed}: the same clicks gave a different fighter`);
  ok(a.run.level === 3, `seed ${seed}: level reached ${a.run.level}`); shelved += a.run.shelf.length; strained += E.BUILD.filter((t) => E.overOf(a.fighter, t) > 0).length;
}
console.log('after the sandbox runs:', shelved, 'things on shelves,', strained, 'strained tracks'); ok(shelved > 0, 'make-room was never exercised');
// 2. Combat's and Game Design's sums
{ const S = E.newRun(1), f = S.fighter, pk = f.build.picks;
  ok(E.costOf(f, 'grabs') === 3 && E.costOf(f, 'special') === 1 && E.costOf(f, 'style') === 4 && E.FRAMED.every((t) => E.costOf(f, t) === 3), 'the base fighter does not spend what Game Design says');
  pk.grabs = [{ catch: 'catch_leg', hold: 'hold_wheel', release: 'release_building' }]; ok(E.costOf(f, 'grabs') === 10, 'the ankle swing is not 10');
  pk.grabs.push({ catch: 'catch_collar', hold: 'hold_barrel', release: 'release_setdown' }); ok(E.costOf(f, 'grabs') === 15 && E.overOf(f, 'grabs') === 1 && !E.validateBuild(f.build).length, 'ankle swing plus bearhug should be 15, one over, carried strained');
  pk.grabs.push({ catch: 'catch_collar', hold: 'hold_clinch', release: 'release_sky' }); ok(E.costOf(f, 'grabs') === 19 && E.validateBuild(f.build).length > 0, 'all three of Orb\'s grabs (19) should not fit');
  pk.grabs = [{ catch: 'catch_collar', hold: 'hold_wheel', release: 'release_across' }]; ok(E.validateBuild(f.build).length > 0, 'the wheel without the leg or dive catch was accepted');
  pk.grabs = [{ catch: 'catch_collar', hold: 'hold_clinch', release: 'release_building' }]; ok(E.validateBuild(f.build).length > 0, 'the building send without the wheel was accepted');
  pk.grabs = [{ catch: 'catch_collar', hold: 'hold_clinch', release: 'release_across' }];
  pk.special = { base: 'special_spark_mine', tech: ['tech_seeker', 'tech_heavy', 'tech_scatter'] }; ok(E.costOf(f, 'special') === 10 && !E.validateBuild(f.build).length, 'Orb\'s three mine wishes on a spark mine should be 10 of 10');
  pk.special = { base: 'special_spark_mine', tech: ['tech_seeker', 'tech_runner'] }; ok(E.validateBuild(f.build).length > 0, 'two ways of moving were accepted');
  pk.special = { base: 'special_spark_mine', tech: ['tech_scatter', 'tech_chain'] }; ok(E.validateBuild(f.build).length > 0, 'two ways of multiplying were accepted');
  pk.special = { base: 'special_spark_mine', tech: ['tech_low', 'tech_wide', 'tech_chain'] }; ok(E.validateBuild(f.build).length > 0, 'low glow, wide trip and chain (0.42) were accepted');
  ok(JSON.stringify(E.sizeTable(0)) === '[1000,1000,1000,1000]' && JSON.stringify(E.sizeTable(3)) === '[1000,1086,1129,1150]', 'size table ' + JSON.stringify(E.sizeTable(3))); }
// 3. the gate, and tampered files
{ const S = E.newRun(11);
  for (let i = 0; i < 40; i++) ok(!E.offer(S, 'dojo').some((c) => /^form|^size/.test(c.track)), 'dojo offered a transformation on playthrough 1');
  S.run.playthrough = 2; for (let i = 0; i < 20; i++) ok(!E.offer(S, 'dojo').some((c) => c.track === 'formLevel'), 'level 1 offered without the feat');
  S.run.feat = true; const cards = E.offer(S, 'dojo'); ok(cards[0].track === 'formLevel', 'level 1 not offered once the gate is open'); E.take(S, cards[0]); ok(S.run.level === 1 && !E.canUnlock(S.run), 'level 1 not taken, or level 2 open on playthrough 2');
  S.run.feat = false; E.settle(S.run); ok(S.run.level === 0, 'level kept without the feat');
  const ex = E.exportState(E.newRun(3)), t = (f) => { const o = JSON.parse(JSON.stringify(ex)); f(o); return E.importState(o); };
  ok(!t((o) => { o.build.picks.grabs[0].release = 'release_moon'; }).ok, 'unknown id accepted'); ok(!t((o) => { o.build.tune.beam.width = 2; }).ok, 'beam steps accepted');
  ok(!t((o) => { o.build.tune.size.steps = 1.5; }).ok, 'a decimal accepted'); ok(!t((o) => { o.build.tune.size.table[3] = 1300; }).ok, 'a wrong size table accepted');
  ok(!t((o) => { o.build.picks.style.lean.hand = 4; }).ok, 'leanings accepted'); ok(!t((o) => { o.build.picks.rally = 'x'; }).ok, 'rally accepted'); ok(!t((o) => { o.build.extra = 1; }).ok, 'unknown key accepted');
  ok(!t((o) => { o.build.picks.signature.parts.path.lock = 'yes'; }).ok, 'a lock that is not true or false accepted'); ok(!t((o) => { o.base = 'RIVAL'; }).ok, 'mismatched base accepted');
  ok(t((o) => { o.look.parts.energy.layers[0].shape = 'nonsense'; }).ok, 'a look with an unknown piece should fall back'); const lv = t((o) => { o.toy.level = 3; }); ok(lv.ok && lv.state.run.level === 0, 'level 3 on playthrough 1 kept');
  for (const junk of [{ look: null }, { look: { parts: 7 } }, { look: { parts: { hair: 'x', energy: [], _forms: { levels: 'no' } } } }, { toy: { map: { cols: 'x' }, history: [null, 4, { fighter: { build: 3 } }], shelf: [null, { kind: 'grab', grab: 9 }], taken: [null] } }, { toy: 5 }, { look: { parts: { hair: { picks: 3, tune: [], forms: [null, 2, {}] } } } }]) {
    const r = t((o) => Object.assign(o, junk)); ok(r.ok, 'a sloppy look or record was refused: ' + JSON.stringify(junk).slice(0, 60)); if (r.ok) { try { E.sheet(r.state); E.offer(r.state, 'dojo'); E.hairAt(r.state.fighter, 3); E.reachable(r.state.run); } catch (e) { ok(false, 'a sloppy file loaded into a state that throws: ' + e.message); } } } }
// 4. the campaign: a route from the first mission to the boss, by hand and by the automatic rule, over many playthroughs
{ for (const seed of [1, 5, 9, 31]) {
    const play = () => { const S = E.newRun(seed), log = []; for (let p = 0; p < 12; p++) { const e = E.autoPlaythrough(S); ok(!!e, `seed ${seed}: playthrough ${p + 1} did not end`); log.push(canon(e)); checkState(S, `auto seed ${seed} playthrough ${p + 1}`); } return { S, log }; };
    const a = play(), b = play(); ok(a.log.join() === b.log.join() && canon(a.S) === canon(b.S), `seed ${seed}: automatic play is not repeatable`);
    const H = a.S.run.history; ok(H.length === 12 && a.S.run.playthrough === 13, 'history length');
    ok(H[0].level === 0 && H[0].steps.every((s) => !/Transformation|Level \d|final form/.test(s.took || '')), `seed ${seed}: something to do with transforming on playthrough 1: ` + H[0].steps.map((s) => s.took).join(' / '));
    H.forEach((h, i) => { ok(h.steps.length === TOY.campaign.middleColumns + 2 && h.steps[0].name === TOY.campaign.first && h.steps[h.steps.length - 1].type === 'boss', 'a playthrough is not first mission to boss'); ok(h.level <= i, 'a level before its playthrough'); ok(!E.validateBuild(h.fighter.build).length, 'a snapshot is not a valid fighter'); });
    const firstWin = H.findIndex((h) => h.boss === 'won'); if (firstWin >= 0 && firstWin < 10) ok(H[H.length - 1].level >= 1, `seed ${seed}: beat the boss on playthrough ${firstWin + 1} but never reached level 1`);
    console.log(`seed ${seed}: boss ${H.map((h) => (h.boss === 'won' ? 'W' : 'L')).join('')}  level ${H.map((h) => h.level).join('')}  spend ${H.map((h) => Object.values(h.spend).reduce((x, y) => x + y, 0)).join(',')}`);
  }
  // by hand: every reachable node can be entered, cards taken or left, and the map only ever moves forward one column
  const S = E.newRun(77); let guard = 0;
  while (S.run.history.length < 3 && guard++ < 60) { const ids = E.reachable(S.run); ok(ids.length >= 1, 'nowhere to go'); ids.forEach((id) => ok(E.nodeWords(S.run, id).length > 10 && !BADTEXT.test(E.nodeWords(S.run, id)), 'node words'));
    const id = ids[guard % ids.length], col = S.run.map.col, held = []; ok(E.enter(S, 'nope', 'plain') === null, 'entered a node that does not exist');
    const r = E.enter(S, id, ['energy', 'melee', 'plain'][guard % 3], held); ok(r && r.node.col === col + 1, 'the route skipped a column'); ok(E.reachable(S.run).length === 0, 'could move on with a node still open');
    if (r.fight) ok(!BADTEXT.test(r.fight.text) && (r.fight.won ? r.cards.length === (r.node.type === 'boss' ? 3 : 2) : r.cards.length === 0), 'fight reward count: ' + r.cards.length); else ok(r.cards.length === 3, 'a place dealt ' + r.cards.length);
    checkCards(S, r.cards, 'by hand'); const c = r.cards.find((x) => E.canTake(x)); let took = null; if (c && guard % 3) { E.take(S, c); took = c.title; }
    // saved while the node is open: loading steps back, and never throws
    if (guard % 7 === 2) { const mid = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(mid.ok && mid.state.run.map.col === col && E.reachable(mid.state.run).includes(id), 'a save made with cards open did not step back'); }
    E.finish(S, took); checkState(S, 'by hand ' + guard); }
  ok(S.run.history.length === 3, 'three playthroughs by hand did not finish'); }
// 5. Any mix is the player's own (Orb, 2026-12-01): nothing about hair and aura is refused, held back or changed
{ let picks = 0;
  for (const seed of [3, 12, 29]) { const S = E.newRun(seed), ex = E.exportState(S);
    ex.look.parts.energy.layers = [{ shape: 'shell', behaviour: 'jump', material: 'glow', palette: 'gold', seed: 3, sliders: {} }];
    ex.look.parts.hair = { picks: { style: 'hair_spiked', colour: 'hc_gold', highlight: 'none', parting: 'part_none' }, tune: { spikes: 5 }, forms: [{ shape: 'spiked_tall', colour: 'hc_white', glow: 2, motion: 'motion_lift', tune: { length: 2 } }] };
    const im = E.importState(ex); ok(im.ok && !im.note, 'gold spiked hair with a gold flame aura was changed or remarked on when loaded'); im.state.run.preview = true;
    const h = E.hairOf(im.state.fighter); ok(h.picks.colour === 'hc_gold' && h.picks.style === 'hair_spiked' && h.forms[0].colour === 'hc_white' && h.forms[0].shape === 'spiked_tall' && h.forms[0].motion === 'motion_lift', 'the loaded hair is not what the file said');
    for (const col of T.hair.colours) for (const st of T.hair.styles) {
      ok(E.setHair(im.state, { picks: { colour: col.id, style: st.id } }).ok && E.hairOf(im.state.fighter).picks.colour === col.id && E.hairOf(im.state.fighter).picks.style === st.id, `hair ${col.id} with ${st.id} was not taken`); picks++;
      for (let lv = 1; lv <= 3; lv++) for (const sh of st.shapes) for (const mo of st.motions) { ok(E.setHair(im.state, { form: { level: lv, shape: sh.id, motion: mo, colour: col.id, glow: 2 } }).ok && E.hairOf(im.state.fighter).forms[lv - 1].shape === sh.id, 'a level hair pick was not taken'); picks++; } }
    im.state.run.playthrough = 4; im.state.run.feat = true; for (let i = 0; i < 60; i++) { const cs = E.offer(im.state, TOY.venues[i % 3].id); ok(cs.length === 3, 'a place dealt ' + cs.length + ' cards'); const c = cs.find((x) => E.canTake(x)); if (c) E.take(im.state, c); }
    checkState(im.state, 'free mix seed ' + seed); }
  console.log('free mix:', picks, 'hair picks over a gold flame aura, all taken');
  ok(!E.refused, 'the old refusal is still in the toy'); }
// 6. The lint on what the toy itself picks (Legal RL-332): a random starter never lands on the look, and neither does a card the toy rolls
{ let bad = 0; for (let seed = 1; seed <= 3000; seed++) if (E.lint(E.newRun(seed).fighter)) bad++; ok(bad === 0, bad + ' random starters in 3000 land on the look');
  let dealt = 0; for (let seed = 300; seed < 340; seed++) { const S = E.newRun(seed); S.run.playthrough = 4; S.run.feat = true;
    for (let i = 0; i < 60; i++) { const cs = E.offer(S, TOY.venues[(i + seed) % 3].id); dealt += cs.length; for (const c of cs) ok(!E.lint(c.next.fighter), `seed ${seed}: a dealt card lands on the look: ${c.title}`); const c = cs.find((x) => E.canTake(x)); if (c) E.take(S, c); ok(!E.lint(S.fighter), 'a taken card landed on the look'); }
    for (let p = 0; p < 3; p++) { E.autoPlaythrough(S); ok(!E.lint(S.fighter), `seed ${seed}: automatic play landed on the look`); } }
  // the lint knows the look when it sees it: at base, by the Spiked style, by a level that raises the hair, and by the colour as drawn
  const mk = (palette, sliders, hair) => { const ex = E.exportState(E.newRun(3)); ex.look.parts.energy.layers = [{ shape: 'shell', behaviour: 'jump', material: 'glow', palette, seed: 3, sliders: sliders || {} }]; ex.look.parts.hair = hair; return E.importState(ex).state; };
  const F = (palette, sliders, hair) => mk(palette, sliders, hair).fighter;
  const gold = (style, forms) => ({ picks: { style, colour: 'hc_gold', highlight: 'none', parting: 'part_none' }, tune: {}, forms: forms || [] });
  ok(E.lint(F('gold', {}, gold('hair_spiked'))) && E.lint(F('gold', {}, gold('hair_spiked'))).level === 0, 'the lint misses gold spiked hair with a gold flame aura at base');
  ok(!E.lint(F('gold', {}, gold('hair_curls'))), 'the lint flags gold curls with a gold flame aura, which is only two of three');
  ok(E.lint(F('gold', {}, gold('hair_curls', [{ shape: 'curls_lift' }]))), 'the lint misses gold curls that lift at a level');
  ok(E.lint(F('spectrum', { hue: 0, spread: 1 }, gold('hair_spiked'))), 'the lint misses a rainbow aura that is drawn gold in places');
  ok(!E.lint(F('violet', { hue: 0, spread: 0.2 }, gold('hair_spiked'))), 'the lint flags gold spiked hair under a violet aura');
  // and a player who has made that look by their own picks still gets three cards at every place, and their look is left alone
  const P = mk('gold', {}, gold('hair_spiked')); P.run.playthrough = 4; P.run.feat = true; ok(!!E.lint(P.fighter), 'the test look is not the look');
  for (let i = 0; i < 30; i++) { const cs = E.offer(P, TOY.venues[i % 3].id); ok(cs.length === 3, 'a player with their own mix was dealt ' + cs.length + ' cards'); const c = cs.find((x) => E.canTake(x) && x.track !== 'energy' && x.track2 !== 'energy' && x.track !== 'formLooks' && x.track2 !== 'formLooks'); if (c) E.take(P, c); }
  ok(E.hairOf(P.fighter).picks.colour === 'hc_gold' && E.hairOf(P.fighter).picks.style === 'hair_spiked', 'a player\'s own mix was changed by taking cards');
  console.log('lint:', dealt, 'cards dealt to clean fighters, none landing on the look'); }
// 7. the second review's points
{ const S = E.newRun(4); S.run.playthrough = 3; S.run.feat = true; S.run.level = 1; let sz = 0, dojoSz = 0;
  for (let i = 0; i < 150; i++) { for (const c of E.offer(S, 'lab').concat(E.deal(S, 'boss', TOY.wildTracks, 3))) if (c.track === 'size' || c.track2 === 'size' || c.track === 'tree') sz++; for (const c of E.offer(S, 'dojo')) { if (c.track === 'size') sz++; if (c.track === 'tree' && c.kind === 'size') dojoSz++; } }
  ok(sz === 0 && dojoSz > 0, 'size offered outside the tree or the dojo ' + sz + ' times, as a tree branch at the dojo ' + dojoSz);
  const ex = E.exportState(E.newRun(2)); ex.toy.map.cols[1].forEach((nd) => { nd.row = 2; }); ex.toy.map.cols[2] = [Object.assign(ex.toy.map.cols[2][0], { row: 0 })];
  const im = E.importState(ex); ok(im.ok && E.reachable(im.state.run).length > 0 && /route/.test(im.note || ''), 'a file with a route that leads nowhere was kept');
  const ex2 = E.exportState(E.newRun(2)), last = ex2.toy.map.cols.length - 1; ex2.toy.map.col = last; ex2.toy.map.at = ex2.toy.map.cols[last][0].id; ex2.toy.map.steps = ex2.toy.map.cols.map((c, i) => ({ id: c[0].id, col: i, type: c[0].type, name: 'x', result: 'won', took: null, closed: true }));
  const im2 = E.importState(ex2); ok(im2.ok && E.reachable(im2.state.run).length > 0, 'a file standing on a finished boss loaded into a dead route');
  const A = E.newRun(1); A.fighter.build.picks.grabs = [{ catch: 'catch_leg', hold: 'hold_wheel', release: 'release_building' }, { catch: 'catch_collar', hold: 'hold_barrel', release: 'release_setdown' }]; const t0 = A.run.taken.length;
  for (let i = 0; i < 4; i++) E.autoPlaythrough(A); ok(A.run.taken.length - t0 >= 6, 'automatic play took only ' + (A.run.taken.length - t0) + ' cards in four playthroughs while one track was carried strained');
  const R = E.newRun(1); R.fighter.build.picks.grabs[0].release = 'release_turn'; ok(!E.roomOptions({ fighter: R.fighter, shelf: [] }, 'grabs').length, 'make room offers to shelve a part that frees nothing');
  const P = E.newRun(1); ok(!/transformation|size/.test(E.nodeWords(P.run, P.run.map.cols[1].concat(P.run.map.cols[2], P.run.map.cols[3]).find((nd) => nd.type === 'dojo').id)), 'the Dojo preview promises transformation looks or size on playthrough 1'); }
// 8. the feat that opens level 1: two candidate rules
{ const B = E.newRun(6); ok(B.run.featRule === 'boss' && !B.run.feat, 'the feat rule does not start on "beat the boss"'); let p = 0;
  while (!B.run.bossWon && p++ < 40) E.autoPlaythrough(B); ok(B.run.bossWon && B.run.feat, 'beating the boss did not give the feat under the first rule');
  for (const seed of [6, 7, 8]) { const S = E.newRun(seed); S.run.featRule = 'brink'; p = 0;
    while (!S.run.feat && p++ < 60) { E.autoPlaythrough(S); ok(S.run.feat === (S.run.bossWon && S.run.brinkWon), `seed ${seed}: under the second rule the feat and its two halves disagree`); if (!S.run.feat) ok(S.run.level === 0, `seed ${seed}: a level without the feat`); }
    ok(S.run.feat, `seed ${seed}: the feat never came under the second rule in 60 playthroughs`); checkState(S, 'feat seed ' + seed); }
  const L = E.newRun(2).run; L.playthrough = 2; L.featRule = 'brink'; ok(/brink/.test(E.whyLocked(L, 1)), 'the lock does not say what the feat is');
}
// 9. Hair levels stack: each level's change is laid on the level before, in order
{ const S = E.newRun(3); S.run.preview = true; const at = (lv) => E.hairAt(S.fighter, lv), zero = { length: 0, volume: 0, spikes: 0 };
  const lay = (lv, shape, more) => ok(E.setHair(S, { form: Object.assign({ level: lv, shape, colour: 'same', glow: 'same', motion: 'same', tune: zero }, more || {}) }).ok, 'could not set level ' + lv + ' to ' + shape);
  ok(E.setHair(S, { picks: { style: 'hair_spiked', colour: 'hc_black' }, tune: { spikes: 3 } }).ok, 'could not make the hair Spiked');
  lay(1, 'spiked_tall'); lay(2, 'spiked_swept'); lay(3, 'spiked_crest');
  ok(at(0).spikes === 3 && !at(0).draw.up && !at(0).draw.sweep && !at(0).draw.crest, 'base is not plain spikes');
  ok(at(1).spikes === 5 && at(1).draw.up === 1 && !at(1).draw.sweep && !at(1).draw.crest, 'level 1 is not "spikes stand taller"');
  ok(at(2).spikes === 5 && at(2).draw.up === 1 && at(2).draw.sweep === 1 && !at(2).draw.crest, 'level 2 is not tall spikes, swept: it must change level 1, not base');
  ok(at(3).spikes === 5 && at(3).draw.up === 1 && at(3).draw.sweep === 1 && at(3).draw.crest === 1, 'level 3 does not gather the tall swept spikes into a crest');
  lay(2, 'spiked_same'); ok(canon(at(2)) === canon(at(1)), '"Same shape" at level 2 does not carry level 1 on unchanged'); ok(at(3).draw.crest === 1 && at(3).draw.up === 1 && !at(3).draw.sweep, 'level 3 did not follow the change at level 2'); lay(2, 'spiked_swept');
  // the order matters, and both orders work
  lay(1, 'spiked_swept'); lay(2, 'spiked_tall'); ok(!at(1).draw.up && at(1).draw.sweep === 1 && at(2).draw.up === 1 && at(2).draw.sweep === 1 && at(2).spikes === 5, 'swept then taller did not stack'); lay(1, 'spiked_tall'); lay(2, 'spiked_swept');
  // colour, glow and motion carry on up the levels until a level changes them
  lay(1, 'spiked_tall', { colour: 'hc_blue', glow: 1, motion: 'motion_flicker' }); ok(at(3).colour === 'hc_blue' && at(3).glow === 1 && at(3).motion === 'motion_flicker' && at(0).colour === 'hc_black' && at(0).glow === 0, 'colour, glow or motion did not carry up from level 1');
  lay(3, 'spiked_crest', { colour: 'hc_red', glow: 2 }); ok(at(2).colour === 'hc_blue' && at(2).glow === 1 && at(3).colour === 'hc_red' && at(3).glow === 2, 'a change at level 3 leaked down, or did not take');
  // the per-level sliders stack too
  lay(1, 'spiked_tall', { tune: { length: 1, volume: 0, spikes: 0 } }); lay(2, 'spiked_swept', { tune: { length: 1, volume: 0, spikes: 0 } }); ok(at(2).length === at(0).length + 2 && at(1).length === at(0).length + 1, 'the level sliders do not add up level on level');
  // a later shape can undo an earlier one
  lay(3, 'spiked_settle'); ok(!at(3).draw.up && !at(3).draw.sweep && !at(3).draw.crest && at(2).draw.up === 1, '"settle" at level 3 did not undo the levels below it, or reached down into them');
  E.setHair(S, { picks: { style: 'hair_tail' } }); const tz = { length: 0, volume: 0, curl: 0 }, tl = (lv, shape) => E.setHair(S, { form: { level: lv, shape, colour: 'same', glow: 'same', motion: 'same', tune: tz } });
  tl(1, 'tail_loose'); tl(2, 'tail_twin'); tl(3, 'tail_same'); ok(at(1).draw.tail === 0 && at(2).draw.tail === 1 && at(2).draw.twin === 1 && at(3).draw.twin === 1, 'a loose tail was not tied again into two');
  tl(1, 'tail_twin'); tl(2, 'tail_loose'); tl(3, 'tail_high'); ok(at(1).draw.twin === 1 && at(2).draw.tail === 0 && at(3).draw.tail === 1 && at(3).draw.high === 1 && at(3).draw.twin === 1, 'twin, loose, high did not compose in that order');
  // every shape of every style composes with every other, in any order, and every number stays in range
  let combos = 0; for (const st of T.hair.styles) { E.setHair(S, { picks: { style: st.id } }); const z = {}; for (const k in st.opts) z[k] = 0;
    for (const a of st.shapes) for (const b of st.shapes) for (const c of st.shapes) { [a, b, c].forEach((sh, i) => E.setHair(S, { form: { level: i + 1, shape: sh.id, tune: z } })); combos++;
      for (let lv = 0; lv <= 3; lv++) { const hh = at(lv); ok(T.hair.attrs.every((q) => Number.isFinite(hh[q.id]) && hh[q.id] >= 0 && hh[q.id] <= T.hair.max + 2) && typeof hh.up === 'boolean' && Object.values(hh.draw).every(Number.isFinite), `${st.id}: ${a.id}, ${b.id}, ${c.id} gives a broken hair at level ${lv}`); } } }
  console.log('stacking:', combos, 'three-level shape chains, all in range'); checkState(S, 'stacked hair'); }
// 10. Unlocks: some hair options are earned in the campaign; a preview switch opens everything
{ const S = E.newRun(5); ok(!S.run.preview && S.run.unlocked.length === 0, 'a new run starts with something earned, or with the preview on');
  ok(E.isOpen(S.run, 'hc_black') && E.isOpen(S.run, 'hc_blue') && !E.isOpen(S.run, 'hc_teal') && !E.isOpen(S.run, 'hc_green') && !E.isOpen(S.run, 'hc_white') && !E.isOpen(S.run, 'hc_gold') && !E.openAt(S.run, 1, 'glow_2', 'hair_curls') && E.openAt(S.run, 1, 'glow_1', 'hair_curls') && !E.openAt(S.run, 1, 'motion_float', 'hair_curls') && E.openAt(S.run, 1, 'motion_sway', 'hair_curls') && E.openAt(S.run, 1, 'spiked_tall', 'hair_spiked') && !E.openAt(S.run, 1, 'spiked_fan', 'hair_spiked'), 'what is open at the start is not what the catalogue says');
  const before = E.hairOf(S.fighter).picks.colour, no = E.setHair(S, { picks: { colour: 'hc_green' } }); ok(!no.ok && /not unlocked yet/.test(no.why) && E.hairOf(S.fighter).picks.colour === before, 'a locked colour was taken, or no reason was given');
  ok(E.setHair(S, { picks: { colour: 'hc_brown' } }).ok, 'an open colour was refused');
  for (let seed = 1; seed <= 400; seed++) { const N = E.newRun(seed), h = E.hairOf(N.fighter), shut = []; for (const id of [h.picks.colour, h.picks.highlight]) if (E.shutAt(N.run, 0, id, h.picks.style)) shut.push(id); h.forms.forEach((q, i) => { for (const id of [q.shape, q.colour, q.motion, q.glow === 'same' ? 'same' : 'glow_' + q.glow]) if (E.shutAt(N.run, i + 1, id, h.picks.style)) shut.push(`level ${i + 1} ${id}`); }); ok(!shut.length, `seed ${seed}: a new fighter starts with a locked hair option: ` + shut); }
  // a transformation level earns its reward, and says what it gave
  S.run.playthrough = 2; S.run.feat = true; const c = E.offer(S, 'dojo')[0]; ok(c.track === 'formLevel', 'the Dojo did not offer level 1'); E.take(S, c);
  ok(S.run.unlocked.includes('u_level1') && E.isOpen(S.run, 'hc_green') && E.openAt(S.run, 1, 'spiked_fan', 'hair_spiked') && E.openAt(S.run, 1, 'spiked_crest', 'hair_spiked') && !E.openAt(S.run, 2, 'spiked_crest', 'hair_spiked') && E.setHair(S, { picks: { colour: 'hc_green' } }).ok, 'reaching level 1 did not unlock green hair, a second shape at each level and the rest of level 1\'s own shapes');
  ok(!E.isOpen(S.run, 'hc_violet') && !E.isOpen(S.run, 'hc_gold'), 'level 1 unlocked more than it should');
  // the first fight won earns teal, a lost one earns nothing; pale colours come from boss wins, never from a level; no option sits under two rewards
  { let sawWin = false, sawLoss = false;
    for (let seed = 1; seed <= 60 && !(sawWin && sawLoss); seed++) { const F = E.newRun(seed), r = E.enter(F, E.reachable(F.run)[0], 'plain'); ok(r && r.fight, 'the first stop is not a fight'); if (!r || !r.fight) break;
      if (r.fight.won) { sawWin = true; ok(F.run.unlocked.includes('u_fight1') && E.isOpen(F.run, 'hc_teal'), `seed ${seed}: a first win did not open teal`); } else { sawLoss = true; ok(F.run.unlocked.length === 0 && !E.isOpen(F.run, 'hc_teal'), `seed ${seed}: a lost fight earned something`); } }
    ok(sawWin && sawLoss, 'sixty seeds never showed both a won and a lost first fight'); }
  { const seen = {}; for (const u of TOY.unlocks.rewards) for (const id of u.gives) { ok(!(u.when.level !== undefined && ['hc_white', 'hc_silver', 'hc_gold'].includes(id)), `${u.id}: a transformation level opens a pale colour`); ok(!seen[id], id + ' is locked by two rewards'); seen[id] = 1; ok(E.optionName(id) !== id, id + ' is not an option the toy knows'); } }
  const list = E.unlockList(S); ok(list.length === TOY.unlocks.rewards.length + 3 && list.find((u) => u.id === 'u_level1').earned && !list.find((u) => u.id === 'u_level3').earned && list.every((u) => u.name && u.gives && !BADTEXT.test(u.name + u.gives)), 'the list of what unlocks what is wrong');
  // cards never deal a hair option that is still locked
  for (let i = 0; i < 120; i++) for (const cd of E.offer(S, 'dojo')) { const a = E.hairOf(S.fighter), b = E.hairOf(cd.next.fighter); b.forms.forEach((q, k) => { for (const key of ['shape', 'colour', 'motion']) if (q[key] !== a.forms[k][key]) ok(E.openAt(cd.track === 'tree' ? Object.assign({}, S.run, { looks: cd.next.looks }) : S.run, k + 1, q[key], b.picks.style), `a card dealt the locked hair option ${q[key]} at level ${k + 1}`); if (q.glow !== a.forms[k].glow && q.glow !== 'same') ok(E.openAt(cd.track === 'tree' ? Object.assign({}, S.run, { looks: cd.next.looks }) : S.run, k + 1, 'glow_' + q.glow, b.picks.style), 'a card dealt a locked glow'); }); }
  // bosses: playing on earns the rest
  const A = E.newRun(9); let p = 0; while (A.run.unlocked.length < TOY.unlocks.rewards.length && p++ < 80) E.autoPlaythrough(A);
  ok(A.run.unlocked.includes('u_fight1') && A.run.unlocked.includes('u_boss1') && A.run.unlocked.includes('u_boss2') && A.run.unlocked.includes('u_boss3') && A.run.unlocked.includes('u_level3'), 'eighty playthroughs did not earn the boss and level rewards: ' + A.run.unlocked); ok(E.isOpen(A.run, 'hc_gold') === A.run.unlocked.includes('u_boss3'), 'gold is not tied to three bosses');
  console.log('unlocks: every reward earned by play after', p, 'playthroughs:', A.run.unlocked.length === TOY.unlocks.rewards.length); checkState(A, 'unlocks by play');
  // the preview switch opens everything; turning it off leaves what the hair already holds
  const P = E.newRun(5); P.run.preview = true; ok(E.isOpen(P.run, 'hc_gold') && E.setHair(P, { picks: { colour: 'hc_gold' } }).ok && E.setHair(P, { form: { level: 2, glow: 2, colour: 'hc_white' } }).ok && E.hairOf(P.fighter).forms[1].glow === 2 && E.hairOf(P.fighter).forms[1].colour === 'hc_white', 'the preview switch did not open gold, white and the bright glow');
  P.run.preview = false; const st = T.hair.styles.find((x) => x.id === E.hairOf(P.fighter).picks.style), k0 = Object.keys(st.opts)[0];
  ok(E.setHair(P, { tune: { [k0]: st.opts[k0][1] } }).ok && E.hairOf(P.fighter).picks.colour === 'hc_gold', 'with the preview off, a hair that already holds a locked colour could not be edited, or lost it');
  const im = E.importState(JSON.parse(JSON.stringify(E.exportState(P)))); ok(im.ok && E.hairOf(im.state.fighter).picks.colour === 'hc_gold' && !im.state.run.preview, 'a loaded look lost a locked option'); checkState(P, 'preview'); }
// 11. Feedback and sharing: notes are in the fighter's file and leave only by the friend's own hand; a loaded file's notes are never read back in; nothing online, nothing kept, nothing about the machine
{ const S = E.newRun(8); S.run.feedback = { name: 'Sam', notes: ['The tail hair is my favourite.', 'More colours please.', '   '] };
  const ff = E.feedbackFile(S), tx = E.feedbackText(S);
  ok(ff.schema === 'toy.feedback/1' && ff.from === 'Sam' && canon(ff.notes) === canon(['The tail hair is my favourite.', 'More colours please.']) && Array.isArray(ff.sheet) && ff.sheet.length > 5 && JSON.stringify(ff).length < 8000 && ff.about.seed === 8, 'the feedback file is not what it should be');
  ok(tx.includes('from Sam') && tx.includes('2. More colours please.') && tx.includes('1. The tail hair') && !BADTEXT.test(tx), 'the feedback text is broken: ' + tx.slice(0, 120));
  const saved = JSON.stringify(E.exportState(S)); ok(saved.includes('More colours please.') && saved.includes('"Sam"'), "the notes are not in the fighter's file");
  const im = E.importState(JSON.parse(saved)); ok(im.ok && Array.isArray(im.state.run.feedback.notes) && im.state.run.feedback.notes.length === 0 && im.state.run.feedback.name === '', 'a loaded file brought its notes or nickname back in');
  ok(Object.keys(ff).sort().join() === 'about,from,notes,schema,sheet,toy' && Object.keys(ff.about).sort().join() === 'bossesBeaten,cardsTaken,dismissals,fighter,level,playthrough,previewSwitch,seed,unlocked', 'the feedback file holds something it should not: ' + Object.keys(ff) + ' / ' + Object.keys(ff.about));
  ok(tx.includes('dismissals') && tx.includes('preview switch'), 'the feedback text leaves out something the file holds');
  { const L = E.newRun(8); L.run.feedback = { name: 'n'.repeat(500), notes: Array(50).fill('x'.repeat(5000)).concat([7, null, {}]) }; const lf = E.feedbackFile(L), ls = E.exportState(L).toy.feedback; ok(E.feedbackLimits.name === 24 && E.feedbackLimits.notes === 30 && E.feedbackLimits.chars === 1000 && lf.from.length === 24 && lf.notes.length === 30 && lf.notes.every((s) => s.length === 1000) && ls.name.length === 24 && ls.notes.length === 30 && ls.notes.every((s) => s.length === 1000), 'the feedback file did not cut a long nickname or long notes'); }
  const junk = E.exportState(S); junk.toy.feedback = { name: 12345, notes: ['x'] }; const j = E.importState(junk); ok(j.ok && j.state.run.feedback.notes.length === 0 && j.state.run.feedback.name === '', 'sloppy notes broke loading, or were read back in'); { const W = E.newRun(8); W.run.feedback = { name: 12345, notes: 'not a list' }; const wf = E.feedbackFile(W); ok(wf.from === '' && wf.notes.length === 0 && /no notes written/.test(E.feedbackText(W)), 'notes of the wrong kind broke the feedback file'); }
  const big = E.exportState(S); big.toy.feedback = { name: 'n'.repeat(500), notes: 'x'.repeat(50000) }; const b = E.importState(big); ok(b.ok && b.state.run.feedback.notes.length === 0 && b.state.run.feedback.name === '', 'very long notes were not cut');
  const INTERNAL = new RegExp(['\\bOrb\\b', 'Meri' + 'dian', 'Users' + '[/\\\\]', 'App' + 'Data'].join('|'));
  const card = html.slice(html.indexOf('<div id="welcome">'), html.indexOf('<div id="help">')), fbox = html.slice(html.indexOf('<details id="fbBox">'), html.indexOf('<textarea id="fbOut"'));
  ok(card.length > 600 && card.length < 3000 && fbox.length > 300 && fbox.length < 2500, 'the first-screen card or the feedback box was not found');
  for (const s of ['Character Toy: an early look', 'AI helped make it.', 'It is unfinished.', 'Please keep it to yourself.', 'photosensitive epilepsy', "It doesn't go online,", 'it keeps nothing when you close it', 'Got it, open the toy']) ok(card.includes(s), 'the first-screen card lost its words: ' + s);
  for (const s of ['Your notes for Orb.', 'A nickname, if you like', 'Nothing is sent from here', 'maxlength="24"']) ok(fbox.includes(s), 'the feedback box lost its words: ' + s);
  ok(!INTERNAL.test(html.replace(card, '').replace(fbox, '')), 'the shared file holds an internal name or a path outside the card and the feedback box');
  ok(/welcome\(true\);/.test(html) && /if \(!S \|\| !opened\) return;/.test(html), 'the first screen is not shown on every opening, or the page can move behind it');
  const NET = new RegExp(['(src|href)=', 'url\\(', '@import', 'fetch\\(', 'XMLHttpRequest', 'WebSocket', 'EventSource', 'sendBeacon', 'import\\(', 'mailto:', 'navigator\\.share', '<form', '<link', '<iframe', '<img'].join('|'));
  ok(!NET.test(html), 'the file could reach outside itself: ' + (html.match(NET) || [''])[0]);
  const KEEP = new RegExp(['local' + 'Storage', 'session' + 'Storage', 'indexedDB', 'document\\.cookie', 'caches\\.'].join('|')); ok(!KEEP.test(html), 'the file keeps something in the browser: ' + (html.match(KEEP) || [''])[0]);
  const MACHINE = new RegExp(['new Date', 'Date\\.now', 'navigator\\.(userAgent|platform|language|hardware|deviceMemory)', 'location\\.(href|pathname|host)', 'document\\.(URL|referrer)', 'screen\\.(width|height|avail)', 'Intl\\.', 'timeZone'].join('|'));
  ok(!MACHINE.test(html), 'the file reads the clock, the address or the device: ' + (html.match(MACHINE) || [''])[0]); }
// 12. The first-sitting review's points
{ const mkS = (palette, hair) => { const ex = E.exportState(E.newRun(3)); ex.look.parts.energy.layers = [{ shape: 'shell', behaviour: 'jump', material: 'glow', palette, seed: 3, sliders: {} }]; ex.look.parts.hair = hair; const im = E.importState(ex); return im.state; };
  const goldHair = (style, tune, forms, colour) => ({ picks: { style, colour: colour || 'hc_gold', highlight: 'none', parting: 'part_none' }, tune: tune || {}, forms: forms || [] });
  // "grown longer" is judged on the hair as drawn: a slider the floor swallowed does not hide later growth
  const G = mkS('gold', goldHair('hair_curls', { length: 0, curl: 3 }, [{ shape: 'curls_same', tune: { length: -2 } }, { shape: 'curls_loose' }])), g = (lv) => E.hairAt(G.fighter, lv);
  ok(g(1).length === g(0).length && !g(1).grown && g(2).length > g(0).length && g(2).grown, 'hair drawn longer than base is not read as grown: ' + [0, 1, 2].map((l) => g(l).length + '/' + g(l).grown));
  ok(E.lint(G.fighter) && E.lint(G.fighter).level === 2, 'the lint misses gold curls that are drawn longer at level 2 under a gold flame aura');
  const G2 = mkS('gold', goldHair('hair_curls', { length: 0, curl: 3 }, [{ shape: 'curls_same', tune: { length: -2 } }])); G2.run.playthrough = 4; G2.run.feat = true; G2.run.level = 3; G2.run.unlocked = TOY.unlocks.rewards.map((u) => u.id);
  ok(!E.lint(G2.fighter), 'the test fighter is already on the look'); for (let i = 0; i < 400; i++) for (const c of E.offer(G2, 'dojo')) ok(!E.lint(c.next.fighter), 'a card dealt to a player with a lowered slider lands on the look: ' + c.title);
  // a number a style starts above nothing never falls to nothing, in any chain of shapes
  const S = E.newRun(4); S.run.preview = true; const at = (lv) => E.hairAt(S.fighter, lv);
  for (const st of T.hair.styles) { const low = {}, own = Object.keys(st.opts).filter((k) => st.opts[k][0] > 0); for (const k in st.opts) low[k] = st.opts[k][0]; E.setHair(S, { picks: { style: st.id }, tune: low }); const z = {}; for (const k in st.opts) z[k] = -2;
    for (const a of st.shapes) for (const b of st.shapes) for (const c of st.shapes) { [a, b, c].forEach((sh, i) => E.setHair(S, { form: { level: i + 1, shape: sh.id, tune: z } })); for (let lv = 0; lv <= 3; lv++) for (const k of own) ok(at(lv)[k] >= 1, `${st.id}: ${a.id}, ${b.id}, ${c.id} leaves ${k} at ${at(lv)[k]} at level ${lv}`); } }
  // a tail that comes loose falls, whatever was done to it before
  E.setHair(S, { picks: { style: 'hair_tail' } }); const tz = { length: 0, volume: 0, curl: 0 }, tl = (lv, shape) => E.setHair(S, { form: { level: lv, shape, colour: 'same', glow: 'same', motion: 'same', tune: tz } });
  tl(1, 'tail_high'); tl(2, 'tail_loose'); tl(3, 'tail_same'); ok(at(1).draw.high === 1 && at(1).up && !at(2).draw.high && !at(2).draw.up && !at(2).up && at(2).draw.loose === 1, 'a high tail that comes loose stays raised');
  // a hair card always changes something that is drawn
  { let hairCards = 0; const worn = (f) => E.drawnHair(f);      // what is drawn: a flag that is off, or a lift the motion already gives, is not a difference
    for (let seed = 1; seed <= 30; seed++) { const N = E.newRun(seed); N.run.playthrough = 4; N.run.feat = true; N.run.level = 3; N.run.unlocked = TOY.unlocks.rewards.map((u) => u.id);
      for (let i = 0; i < 30; i++) { const cs = E.offer(N, 'dojo'); for (const c of cs) if (c.track === 'formLooks' && String(c.kind || '').startsWith('hair')) { hairCards++; ok(worn(c.next.fighter) !== worn(N.fighter), `seed ${seed}: the card "${c.title}" draws the same hair as before`); } if (i % 2) { const c = cs.find((x) => E.canTake(x)); if (c) E.take(N, c); } } }
    ok(hairCards > 100, 'too few hair cards were dealt to test: ' + hairCards); console.log('review: ' + hairCards + ' hair cards, each changing the drawn hair'); }
  // the starter's re-roll takes a fighter off the look
  for (const [what, hair] of [['gold spiked', goldHair('hair_spiked')], ['gold curls that lift at level 1', goldHair('hair_curls', {}, [{ shape: 'curls_lift' }])], ['black spiked hair turning gold at level 2', goldHair('hair_spiked', {}, [{ shape: 'spiked_same' }, { shape: 'spiked_same', colour: 'hc_gold' }], 'hc_black')]]) {
    const f = mkS('gold', hair).fighter; ok(!!E.lint(f), what + ': the test fighter is not on the look'); ok(E.reroll(f) === true && !E.lint(f), what + ': the re-roll did not take it off the look'); }
  // an earlier toy's file says so when loaded; the toy's own files do not
  { const ex = E.exportState(E.newRun(6)); ok(ex.look.parts.hair.v === 2 && !E.importState(JSON.parse(JSON.stringify(ex))).note, 'the toy remarks on its own file'); ex.look.parts.hair.v = 1; const im = E.importState(ex); ok(im.ok && /earlier toy/.test(im.note), 'a file from before hair levels stacked loads with no word about it'); }
  // a loaded file has earned what its own record shows; the preview switch comes on only from a plain true
  { const A = E.newRun(9); let k = 0; while (A.run.unlocked.length < TOY.unlocks.rewards.length && k++ < 80) E.autoPlaythrough(A);
    const ex = JSON.parse(JSON.stringify(E.exportState(A))); delete ex.toy.unlocked; const im = E.importState(ex); ok(im.ok && im.state.run.unlocked.length === TOY.unlocks.rewards.length, 'a file with no list of what is earned loads with nothing earned: ' + (im.ok ? im.state.run.unlocked : im.reasons));
    const e2 = JSON.parse(JSON.stringify(E.exportState(A))); e2.toy.preview = 'false'; ok(!E.importState(e2).state.run.preview, 'a preview switch that is not a plain true came on'); e2.toy.preview = true; ok(E.importState(e2).state.run.preview === true, 'the preview switch was not kept'); }
  // nothing from the team's paperwork in the file that is sent
  const PAPER = new RegExp(['RL-' + '\\d', '\\b(docs|prototype|tools|data|sim|qa)/', 'Users' + '[/\\\\]'].join('|')); ok(!PAPER.test(html), 'the file holds a review number or a repository path: ' + (html.match(PAPER) || [''])[0]);
  ok(/<noscript>/.test(html) && /webglcontextlost/.test(html), 'the no-script notice or the lost-picture handler is missing'); }
// 13. Sitting 2 of the overhaul (Game Design's numbers): the purse, the rival, the transformation tree, and hair opened level by level
{ const PU = TOY.campaign.purse, RV = TOY.campaign.rival, TR = TOY.tree, CPN = TOY.campaign, all = TOY.unlocks.rewards.map((u) => u.id);
  ok(canon([1, 2, 3].map((s) => E.sizeTable(s))) === canon([[1000, 1049, 1074, 1086], [1000, 1074, 1111, 1129], [1000, 1086, 1129, 1150]]), 'the size curve is not 1.086, 1.129, 1.15 with the rise shared 4/7, 6/7, all: ' + JSON.stringify([1, 2, 3].map((s) => E.sizeTable(s))));
  // coins: every fight pays what the table says; nothing goes below zero; at most ten carry over. The rival: one a route from playthrough 2. Nothing about the player is kept for it (Legal, RL-492): each playthrough it is dealt its answers fresh from the build carried in, one, two, then three
  const want = (st) => (st.result === 'lost' ? (st.type === 'boss' ? PU.boss.lost : PU.lost) : (st.type === 'boss' ? PU.boss.won : st.rival ? PU.rival : PU.win.find((b) => st.odds >= b.min).coins) + (st.brink ? PU.brink : 0));      // any win from the brink pays 2 more, the rival and the boss included (Game Design's answer)
  ok(canon(PU.win) === canon([{ min: 70, coins: 3 }, { min: 40, coins: 4 }, { min: 0, coins: 5 }]) && PU.brink === 2 && PU.lost === 1 && PU.rival === 6 && PU.boss.won === 8 && PU.boss.lost === 3 && PU.carry === 10 && canon(PU.dismiss) === '[0,3,5]' && PU.fourth === 6 && PU.buyBack === 2, "the purse's numbers are not Game Design's");
  ok(RV.from === 2 && RV.bite === 2 && RV.keep === 3 && RV.pMin === 0.35 && RV.half === 0.5 && canon(TR.sizeRise) === '[0,86,129,150]' && TR.perk.energy === 10 && TR.perk.maxPerTrack === 2, "the rival's or the tree's numbers are not Game Design's");
  let fights = 0, rivals = 0, learned = 0, unbeaten = 0;
  // what the rival should hold at the start of playthrough pt, for the fighter carried in: heaviest tracks first, only past half, as many as the number allows
  const dealt = (f, pt) => E.BUILD.map((tid, i) => ({ tid, i, use: E.costOf(f, tid) / E.budgetOf(tid) })).filter((x) => x.use > RV.half).sort((a, b) => b.use - a.use || a.i - b.i).slice(0, pt >= RV.from ? Math.min(RV.keep, pt - RV.from + 1) : 0).map((x) => x.tid);
  for (let seed = 400; seed < 440; seed++) { const S = E.newRun(seed);
    ok(S.run.rival.counters.length === 0 && S.run.rival.dealt === 1, 'a new run starts with answers for the rival');
    for (let p = 0; p < 8; p++) { const rivNodes = S.run.map.cols.flat().filter((x) => x.rival);
      ok(rivNodes.length === (S.run.playthrough >= RV.from ? 1 : 0) && rivNodes.every((x) => x.type === 'fight' && x.col >= 1 && x.col <= CPN.middleColumns && x.name === RV.name), `seed ${seed} playthrough ${S.run.playthrough}: the rival's place on the route is wrong`);
      const e = E.autoPlaythrough(S); ok(!!e, 'a playthrough did not end'); if (!e) break;
      for (const st of e.steps) { if (st.result === 'visited') { ok(st.coins === undefined, 'a place paid coins'); continue; } fights++; ok(st.coins === want(st), `seed ${seed}: a ${st.type} ${st.result} at ${st.odds} paid ${st.coins}, not ${want(st)}`); ok(st.odds >= Math.round((st.rival ? RV.pMin : CPN.pMin) * 100), 'a fight fell under its floor: ' + st.odds); }
      ok(e.coins === e.steps.reduce((a, st) => a + (st.coins || 0), 0) && S.run.coins >= 0 && S.run.coins <= PU.carry && e.left >= 0, `seed ${seed}: the purse after a playthrough is wrong: ${S.run.coins}`);
      const rs = e.steps.find((st) => st.rival); if (rs) rivals++; ok(e.rival === (rs ? rs.result : null), 'the record of the rival is wrong');
      // Legal, RL-492: when the next playthrough starts, the rival holds exactly what the build carried in and the playthrough's number give, whoever won and whether or not it was fought
      const want2 = dealt(S.fighter, S.run.playthrough);
      ok(canon(S.run.rival.counters) === canon(want2) && S.run.rival.dealt === S.run.playthrough && e.learned === null && new Set(S.run.rival.counters).size === S.run.rival.counters.length,
        `seed ${seed}: at the start of playthrough ${S.run.playthrough} the rival holds ${S.run.rival.counters}, not ${want2} (the rival fight before: ${rs ? rs.result : 'not fought'})`);
      if (want2.length) { learned += want2.length; if (!rs || rs.result !== 'won') unbeaten++; }
      ok(S.run.rival.counters.length <= RV.keep, 'the rival keeps more than three answers'); }
    checkState(S, 'purse and rival seed ' + seed); }
  ok(fights > 400 && rivals > 15 && learned > 5 && unbeaten > 5, `too little happened to test: ${fights} fights, ${rivals} rival fights, ${learned} answers dealt, ${unbeaten} playthroughs that began with answers after the rival was lost to or not fought`);
  console.log(`sitting 2: ${fights} fights paid by the table, ${rivals} rival fights, ${learned} answers dealt, ${unbeaten} times after the rival was lost to or not fought`);
  // Legal, RL-492, in the page itself: the gain is not inside any test of the rival fight's result, and no word on the page says the rival learns
  { const body = (html.match(/function dealRival\(S\) \{([\s\S]*?)\n  \}/) || ['', ''])[1];
    ok(body.length > 100 && !/history|steps|result|beaten|counters\.push|rival\.counters\.(concat|slice)/.test(body.replace('S.run.rival.counters = used', '')), "what the rival is dealt reads something other than the fighter and the playthrough's number");
    ok((html.match(/rival\.counters = /g) || []).length === 1 && (html.match(/counters\.push\(/g) || []).length === 0 && !/rs\.result === 'won'\) \{/.test(html), "the rival's answers are set somewhere other than the fresh deal, or inside a test of who won"); }
  ok(!/has learned|It has learned|learned nothing|Beat it, and it comes back|was beaten, and comes back|comes back with an answer/.test(html), 'a word on the page still says the rival learns, or that it comes back with something');
  ok(html.includes("<li><b>The rival</b> (named on the map): from the second playthrough, if you use more than half of a track's budget, it starts with an answer to the track you lean on most, and later playthroughs can bring more. Winning or losing to it doesn't change it. Move off that track and that answer misses.</li>") && html.includes('brings no answers this playthrough. It gets them fresh at the start of each one') && html.includes('starts this playthrough with ${counters.length} answer') && html.includes("'It brings no answers this playthrough'"), "the rival's words are not on the page as sent to Legal");
  // the number alone sets how many: none in the first playthrough, one in the second, two in the third, three from the fourth; a build with nothing past half gets none
  { const G = sandbox(7, 40, []), order = dealt(G.fighter, 9), plain = E.newRun(3);
    ok(order.length === RV.keep, 'the grown test fighter has fewer than three tracks past half: ' + order);
    for (let pt = 1; pt <= 6; pt++) { G.run.playthrough = pt; E.dealRival(G); ok(canon(G.run.rival.counters) === canon(order.slice(0, [0, 1, 2, 3, 3, 3][pt - 1])) && G.run.rival.dealt === pt, `playthrough ${pt}: the rival was dealt ${G.run.rival.counters}`);
      plain.run.playthrough = pt; E.dealRival(plain); ok(plain.run.rival.counters.length === 0, 'an untouched fighter, with nothing past half, was given an answer'); }
    // the reason under the map is true whichever answers bite: one alone names the heaviest track, two level tracks are both named, and an answer to the second-heaviest track does not bite
    { const uses = order.map((tid) => E.costOf(G.fighter, tid) / E.budgetOf(tid)); G.run.playthrough = 3; G.run.rival.counters = order.slice(0, 2); const w1 = E.rivalWords(G), n0 = E.T[order[0]].name.toLowerCase(), n1 = E.T[order[1]].name.toLowerCase();
      if (uses[0] > uses[1] + 1e-9) ok(w1.live === 1 && w1.text.includes(`1 bites now, because ${n0} is your heaviest track`) && !w1.text.includes(n1 + ' is') && !/still/.test(w1.text), 'two answers to tracks that are not level: the reason is wrong: ' + w1.text);
      else ok(w1.live === 2 && /2 bite now, because .+ and .+ are level as your heaviest tracks/.test(w1.text), 'two answers to level tracks: the reason is wrong: ' + w1.text);
      G.run.rival.counters = [order[1]]; const w2 = E.rivalWords(G); if (uses[0] > uses[1] + 1e-9) ok(w2.live === 0 && /None bites now/.test(w2.text), 'an answer to the second-heaviest track bites: ' + w2.text); }
    { const F2 = E.newRun(3), pe = F2.fighter.build.picks.finisherEnergy.parts, pm = F2.fighter.build.picks.finisherMelee.parts, nLock = Math.min(Object.keys(pe).length, Object.keys(pm).length); Object.keys(pe).slice(0, nLock).forEach((k) => { pe[k].lock = true; }); Object.keys(pm).slice(0, nLock).forEach((k) => { pm[k].lock = true; });
      F2.run.playthrough = 3; E.dealRival(F2); const w3 = E.rivalWords(F2);
      ok(canon(F2.run.rival.counters) === canon(['finisherEnergy', 'finisherMelee']) && w3.live === 2 && /2 bite now, because energy finisher and melee finisher are level as your heaviest tracks/.test(w3.text), 'two level tracks, both answered: the deal or the reason is wrong: ' + F2.run.rival.counters + ' / ' + w3.text); }
    const A = sandbox(7, 40, []), B = sandbox(7, 40, []); A.run.playthrough = B.run.playthrough = 3; A.run.rival.beaten = 5; A.run.history = [{ rival: 'won' }]; B.run.rival.counters = ['style', 'style', 'grabs'];
    E.dealRival(A); E.dealRival(B); ok(canon(A.run.rival.counters) === canon(B.run.rival.counters), 'what the rival is dealt depends on what went before'); }
  // the rival's answers bite only while that track is still the heaviest, never push the chance under its floor, and beating it pays from the track it countered
  { let tested = 0, wins = 0;
    for (let seed = 12; seed < 72; seed++) { const S = sandbox(seed, 24, []); S.run.playthrough = 2; S.run.map = E.newMap(S.run); const hv = E.heaviest(S.fighter), useOf = (x) => E.costOf(S.fighter, x) / E.budgetOf(x), other = E.BUILD.find((x) => useOf(x) < hv.use - 1e-9); if (hv.use <= RV.half || !other) continue;      // a fighter who has grown: some track is past half
      S.run.rival.counters = [hv.track, other, hv.track]; let rw = E.rivalWords(S); ok(rw.on && rw.live === 2 && rw.counters.length === 3 && rw.counters[1].live === false && !BADTEXT.test(rw.text), 'the rival\'s live answers are miscounted: ' + rw.live);
      S.run.rival.counters = [other]; rw = E.rivalWords(S); ok(rw.live === 0 && /None bites/.test(rw.text), 'an answer to a track that is not the heaviest bites');
      ok(!BADTEXT.test(E.nodeWords(S.run, S.run.map.cols.flat().find((x) => x.rival).id, S.fighter)), 'the rival\'s words on the map are broken');
      const walk = (counters) => { const C = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))).state; C.run.rival.counters = counters; const rn = C.run.map.cols.flat().find((x) => x.rival);
        for (let g = 0; g < 6; g++) { const ids = E.reachable(C.run); if (!ids.length) return null;
          if (ids.includes(rn.id)) { const str = E.strengthOf(C), r = E.enter(C, rn.id, 'plain'); return { r, st: C.run.map.steps[C.run.map.steps.length - 1], str, rn }; }
          const next = ids.map((id) => E.nodeOf(C.run, id)).sort((a, b) => Math.abs(a.row - rn.row) - Math.abs(b.row - rn.row))[0]; E.enter(C, next.id, 'plain'); E.finish(C, null); }
        return null; };
      const a = walk([]), b = walk([hv.track, hv.track]); if (!a || !b) continue; tested++;
      const pOf = (x, live) => Math.round(Math.min(CPN.pMax, Math.max(RV.pMin, 0.5 + (x.str - x.rn.foe - RV.bite * live) / CPN.spread)) * 100);
      ok(a.st.rival && a.st.live === 0 && b.st.live === 2 && a.st.odds === pOf(a, 0) && b.st.odds === pOf(b, 2) && b.st.odds <= a.st.odds && b.st.odds >= Math.round(RV.pMin * 100), `seed ${seed}: the rival's chance is wrong: ${a.st.odds} with no answers, ${b.st.odds} with two`);
      ok(!BADTEXT.test(a.r.fight.text + b.r.fight.text) && /coin/.test(b.r.fight.text), 'the rival fight\'s words are broken: ' + b.r.fight.text);
      if (b.r.fight.won) { wins++; ok(b.r.cards.length >= 1 && b.r.cards.every((c) => c.track === hv.track), `seed ${seed}: beating the rival did not pay with cards from the track it had countered (${hv.track}): ` + b.r.cards.map((c) => c.track)); } }
    ok(tested > 20 && wins > 3, `too few rival fights to test: ${tested} reached, ${wins} won`); }
  // at a place on the route: the first dismiss is free, then 3, then 5; a fourth card once for 6; outside the route everything is free practice
  { const S = E.newRun(21); ok(E.dismissPrice(S) === 0 && E.dismiss(S) && S.run.coins === 0 && E.fourth(S, []) === null && E.fourthPrice(S) === null && E.atPlace(S.run) === null, 'practice outside the route is not free, or sold a fourth card');
    let place = null; for (let g = 0; g < 4 && !place; g++) { const nds = E.reachable(S.run).map((id) => E.nodeOf(S.run, id)), nd = nds.find((x) => TOY.venues.some((v) => v.id === x.type)) || nds[0], r = E.enter(S, nd.id, 'plain'); if (!r.fight) place = r; else { ok(E.dismissPrice(S) === 0 && E.fourth(S, r.cards) === null, 'a fight sold a fourth card'); E.finish(S, null); } }
    ok(!!place, 'no place on the first columns of the route');
    if (place) { const st = S.run.map.steps[S.run.map.steps.length - 1]; S.run.coins = 20;
      ok(E.dismissPrice(S) === PU.dismiss[0] && E.dismiss(S) && S.run.coins === 20, 'the first dismiss at a place is not free');
      ok(E.dismissPrice(S) === PU.dismiss[1] && E.dismiss(S) && S.run.coins === 20 - PU.dismiss[1], 'the second dismiss is not 3 coins');
      ok(E.dismissPrice(S) === PU.dismiss[2] && E.dismiss(S) && S.run.coins === 20 - PU.dismiss[1] - PU.dismiss[2] && E.dismissPrice(S) === PU.dismiss[2], 'the third dismiss is not 5 coins, or the price did not hold');
      S.run.coins = PU.dismiss[2] - 1; const d0 = S.run.dismissals; ok(E.dismiss(S) === false && S.run.coins === PU.dismiss[2] - 1 && S.run.dismissals === d0 && st.dismissed === 3, 'a dismiss was sold without the coins');
      E.walkAway(S); ok(S.run.dismissals === d0 + 1 && S.run.coins === PU.dismiss[2] - 1, 'walking away cost coins');
      const three = E.offer(S, place.node.type); S.run.coins = PU.fourth - 1; ok(E.fourth(S, three) === null && !st.fourth, 'a fourth card was sold without the coins');
      S.run.coins = PU.fourth + 1; const c4 = E.fourth(S, three); ok(c4 && S.run.coins === 1 && st.fourth === true && !three.some((c) => c.key === c4.key) && E.fourthPrice(S) === null, 'the fourth card was not sold once for 6 coins, or repeats a card');
      S.run.coins = 50; ok(E.fourth(S, three) === null && S.run.coins === 50, 'a second fourth card was sold at the same place'); if (c4) checkCards(S, three.concat([c4]), 'four cards');
      E.finish(S, null); checkState(S, 'after a place with coins spent'); } }
  // the shelf: a part is bought back only at a place on the route that teaches its track, for 2 coins and the part's price
  { let done = 0, tried = 0; for (let seed = 30; seed < 110 && done < 3; seed++) { const S = sandbox(seed, 40, []); if (!S.run.shelf.length) continue; tried++;
      const e = S.run.shelf[0], price = E.shelfPrice(e); S.run.coins = 99; const out = E.putBack(S, 0); ok(out.ok === false && /route/.test(out.why) && S.run.coins === 99, 'a shelf part went back outside the route');
      let at = null; for (let g = 0; g < 5 && !at; g++) { const ids = E.reachable(S.run); if (!ids.length) break; const nds = ids.map((id) => E.nodeOf(S.run, id)), nd = nds.find((x) => TOY.venues.some((v) => v.id === x.type && v.tracks.includes(e.track))) || nds.find((x) => x.type === 'fight' || x.type === 'boss') || nds[0], r = E.enter(S, nd.id, 'plain'); if (!r.fight && E.byId(TOY.venues, nd.type).tracks.includes(e.track)) at = r; else E.finish(S, null); }
      if (!at) continue;
      const ix = S.run.shelf.findIndex((x) => canon(x) === canon(e)), n0 = S.run.shelf.length; S.run.coins = price - 1; let r = E.putBack(S, ix); ok(!r.ok && /coins/.test(r.why) && S.run.shelf.length === n0 && S.run.coins === price - 1, 'a shelf part was bought back without the coins');
      S.run.coins = price + 3; r = E.putBack(S, ix);
      for (let g = 0; !r.ok && /over by/.test(r.why) && g < 8; g++) { const st = { fighter: S.fighter, shelf: S.run.shelf }, o = E.roomOptions(st, e.track); if (!o.length) break; E.makeRoom(st, e.track, o[g % o.length].key); r = E.putBack(S, S.run.shelf.findIndex((x) => canon(x) === canon(e))); }      // it was shelved for want of room, so room is made first, as the page's buttons do
      if (r.ok) { done++; ok(r.price === price && S.run.coins === 3 && price > PU.buyBack && E.validateBuild(S.fighter.build).length === 0, 'the buy-back price or the build after it is wrong: ' + r.price); } else ok(S.run.coins === price + 3 && r.why.length > 5, 'a refused buy-back took coins or gave no reason: ' + r.why); }
    ok(done >= 1, `no shelf part could be bought back (${tried} fighters with a shelf tried)`); }
  // a save made in the middle of a fight hands the fight's coins back, since the fight will be fought again
  { const S = E.newRun(33); E.enter(S, E.reachable(S.run)[0], 'plain'); const paid = S.run.map.steps[0].coins; ok(paid >= 1 && S.run.coins === paid, 'the first fight paid nothing');
    const mid = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(mid.ok && mid.state.run.coins === 0 && mid.state.run.map.col === -1, 'a save made in the middle of a fight kept its coins, so the fight could be fought twice for pay'); }
  // the tree: the Dojo deals one branch a visit once a level is open, each branch once, and nowhere else
  { const S = E.newRun(8); S.run.playthrough = 4; S.run.feat = true;
    for (let i = 0; i < 20; i++) for (const v of TOY.venues) ok(!E.offer(S, v.id).some((c) => c.track === 'tree'), 'a tree branch was dealt before any level was reached');
    S.run.level = 3; S.run.unlocked = all.slice(); const seen = new Set(); let visits = 0;
    for (; visits < 400; visits++) { for (const v of ['temple', 'lab']) ok(!E.offer(S, v).some((c) => c.track === 'tree' || c.track2 === 'tree'), 'a tree branch was dealt away from the Dojo'); ok(!E.deal(S, 'boss', TOY.wildTracks, 3).some((c) => c.track === 'tree'), 'the boss dealt a tree branch');
      const cs = E.offer(S, 'dojo'), tc = cs.filter((c) => c.track === 'tree'), left = E.treeOf(S).some((r) => !r.look || !r.perk || !r.size);
      ok(cs.length === 3 && tc.length <= 1, 'the Dojo dealt ' + tc.length + ' tree branches in one visit, or not three cards'); checkCards(S, cs, 'tree visit ' + visits);
      if (!tc.length) { ok(!left, 'branches remain but the Dojo dealt none'); break; }
      const c = tc[0], id = c.branch.level + c.branch.id; ok(!seen.has(id), 'the branch ' + id + ' was dealt after it was taken'); ok(/^Level [123] tree, (Look|Size|Perk)/.test(c.title), 'a tree card is misnamed: ' + c.title);
      if (c.kind === 'size') ok(c.branch.level === S.fighter.build.tune.size.steps + 1, `size step ${S.fighter.build.tune.size.steps + 1} came from level ${c.branch.level}'s branch`);
      if (c.kind === 'look') ok(c.next.looks[c.branch.level - 1] === true && !S.run.looks[c.branch.level - 1], 'a Look branch card does not carry its branch');
      if (c.kind === 'perk') { ok(c.choose && c.choose.options.length >= 1 && c.choose.options.includes(c.choose.value), 'a perk card has no track to name'); const alt = c.choose.options.find((x) => x !== c.choose.value);
        if (alt && visits % 2) { ok(E.choosePerk(c, alt) && c.next.fighter.build.tune.perks.find((q) => q.level === c.branch.level).track === alt && c.title.includes(T[alt].name.slice(1)) && !BADTEXT.test(c.title + c.lines.join(' ')), 'naming another track on a perk card did not take: ' + c.title); ok(!E.choosePerk(c, 'nope') && c.choose.value === alt, 'a perk took a track that is not one'); } }
      if (!E.canTake(c)) { const st = c.next; let g = 0; while (!E.fits(st.fighter) && g++ < 20) { const tid = E.BUILD.find((x) => E.overOf(st.fighter, x) > TOY.strain.max), o = E.roomOptions(st, tid).filter((x) => x.key !== 'size'); if (!o.length) break; E.makeRoom(st, tid, o[0].key); } }
      if (!E.canTake(c)) continue;
      const str0 = E.strengthOf(S), spend0 = E.spendOf(S.fighter); ok(E.take(S, c), 'a tree branch could not be taken'); seen.add(id); const row = E.treeOf(S)[c.branch.level - 1];
      ok(c.kind === 'look' ? row.look : c.kind === 'size' ? row.size : !!row.perk, 'taking the ' + id + ' branch did not mark it taken');
      if (c.kind === 'perk') ok(E.strengthOf(S) - (E.spendOf(S.fighter) - spend0) === str0 + TR.perk.worth && E.perkWords(S.fighter, row.perk).length > 10 && !BADTEXT.test(E.perkWords(S.fighter, row.perk)), 'a perk at a reached level is not worth its point, or has no words'); }
    const tree = E.treeOf(S); ok(tree.every((r) => r.open && r.look && r.perk && r.size) && seen.size === 9, 'the tree was not filled by Dojo visits: ' + JSON.stringify(tree) + ' after ' + visits + ' visits'); checkState(S, 'a full tree');
    ok(E.BUILD.every((tid) => S.fighter.build.tune.perks.filter((q) => q.track === tid).length <= TR.perk.maxPerTrack), 'a track holds more than two perks');
    const wrong = (ps, why) => { const x = E.copy(S.fighter.build); x.tune.perks = ps; ok(E.validateBuild(x).length > 0, why); };
    wrong([{ level: 1, track: 'grabs' }, { level: 1, track: 'style' }], 'two perks at one level were accepted'); wrong([{ level: 1, track: 'grabs' }, { level: 2, track: 'grabs' }, { level: 3, track: 'grabs' }], 'three perks on one track were accepted'); wrong([{ level: 4, track: 'grabs' }], 'a perk at level 4 was accepted');
    wrong([{ level: 1, track: 'beam' }], 'a perk on a track with no budget was accepted'); wrong('x', 'perks that are not a list were accepted'); wrong([{ level: 1, track: 'grabs', extra: 1 }], 'a perk with an extra key was accepted'); wrong([null], 'an empty perk was accepted'); }
  // an earlier toy's file: no perks, the even size steps, no record of Look branches, coins or the rival
  { const S = E.newRun(15); S.run.playthrough = 4; S.run.feat = true; S.run.level = 2; const ex = JSON.parse(JSON.stringify(E.exportState(S)));
    delete ex.build.tune.perks; ex.build.tune.size = { steps: 2, table: [1000, 1057, 1086, 1100] }; delete ex.toy.looks; delete ex.toy.coins; delete ex.toy.rival;
    const im = E.importState(ex); ok(im.ok && /new curve/.test(im.note) && canon(im.state.fighter.build.tune.size.table) === canon(E.sizeTable(2)) && canon(im.state.fighter.build.tune.perks) === '[]', 'an earlier file with no perks and the old size steps did not load onto the new curve: ' + (im.reasons || im.note));
    if (im.ok) ok(canon(im.state.run.looks) === '[true,true,false]' && im.state.run.coins === 0 && im.state.run.rival.counters.length === 0, 'an earlier file\'s reached levels did not keep their looks open');
    const own = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(own.ok && !own.note, 'the toy remarks on its own file: ' + own.note);
    const bad = JSON.parse(JSON.stringify(E.exportState(S))); bad.build.tune.size = { steps: 2, table: [1000, 1, 2, 3] }; ok(!E.importState(bad).ok, 'a size table that fits neither curve was accepted');
    const j = JSON.parse(JSON.stringify(E.exportState(S))); j.toy.coins = -5; j.toy.looks = [true, 'x', true]; j.toy.rival = { counters: ['beam', 'grabs', 7, 'grabs', 'style', 'special'], beaten: -2 };      // no 'dealt': an earlier toy's answers, which are dropped
    const ji = E.importState(j); ok(ji.ok && ji.state.run.coins === 0 && canon(ji.state.run.looks) === canon([0, 1, 2].map((i) => i < ji.state.run.level)) && canon(ji.state.run.rival) === canon({ counters: [], dealt: 0, beaten: 0 }) && /earlier rule and were dropped/.test(ji.note || ''), 'sloppy coins or looks broke loading, or an earlier file\'s rival answers were kept: ' + canon(ji.ok ? ji.state.run : ji.reasons).slice(0, 200));
    // answers dealt for this very playthrough are kept, tidied: known tracks, each once, no more than the number allows; answers dealt for another playthrough are dropped
    const k = JSON.parse(JSON.stringify(E.exportState(S))); k.toy.playthrough = 3; k.toy.rival = { counters: ['grabs', 7, 'grabs', 'style', 'special'], dealt: 3, beaten: 1 }; delete k.toy.map;
    const ki = E.importState(k); ok(ki.ok && canon(ki.state.run.rival) === canon({ counters: ['grabs', 'style'], dealt: 3, beaten: 1 }), 'answers dealt for this playthrough were not kept and tidied: ' + canon(ki.ok ? ki.state.run.rival : ki.reasons));
    k.toy.rival.dealt = 2; const kj = E.importState(k); ok(kj.ok && kj.state.run.rival.counters.length === 0 && kj.state.run.rival.dealt === 2, 'answers dealt for another playthrough were kept'); }
  // hair is opened level by level: the ladder's shape from the start, a second shape on reaching level 1, the rest with that level's Look branch; colours only by rewards
  { const S = E.newRun(5), sid = 'hair_spiked'; S.run.preview = true; E.setHair(S, { picks: { style: sid } }); S.run.preview = false; const sh = (lv, id) => E.shutAt(S.run, lv, id, sid);
    ok(!sh(1, 'spiked_tall') && !sh(2, 'spiked_swept') && !sh(3, 'spiked_fan') && !sh(1, 'spiked_same') && /level 1/.test(sh(1, 'spiked_fan')) && /reach transformation level/.test(sh(1, 'spiked_crest')) && /reach transformation level/.test(sh(2, 'spiked_fan')) && !sh(1, 'motion_flicker') && /reach transformation level/.test(sh(2, 'motion_flicker')) && !sh(2, 'motion_still') && !sh(1, 'glow_1') && /reach transformation level/.test(sh(1, 'glow_2')), 'what a level may pick at the start is not the ladder shape, its motion and a soft glow');
    const r = E.setHair(S, { form: { level: 1, shape: 'spiked_crest' } }); ok(!r.ok && /not unlocked yet/.test(r.why) && /reach transformation level/.test(r.why), 'a shape behind the Look branch was taken: ' + r.why);
    ok(E.setHair(S, { form: { level: 1, shape: 'spiked_tall' } }).ok, 'the ladder shape of a level was refused');
    S.run.unlocked = ['u_level1']; ok(!sh(1, 'spiked_fan') && !sh(3, 'spiked_swept') && sh(1, 'spiked_crest') && E.setHair(S, { form: { level: 1, shape: 'spiked_fan' } }).ok, 'reaching level 1 did not open a second shape at each level');
    S.run.looks = [false, true, false]; ok(!sh(2, 'spiked_crest') && !sh(2, 'motion_lift') && !sh(2, 'glow_2') && sh(1, 'spiked_crest') && sh(3, 'glow_2') && E.setHair(S, { form: { level: 2, shape: 'spiked_crest', glow: 2, motion: 'motion_lift' } }).ok && !E.setHair(S, { form: { level: 3, shape: 'spiked_crest' } }).ok, 'a Look branch did not open its own level, or opened another');
    ok(sh(2, 'hc_gold') && sh(0, 'hc_gold') && !sh(2, 'hc_blue'), 'a Look branch opened a colour, which only rewards do');
    for (const st of T.hair.styles) ok(st.second.length === 3 && st.second.every((id, i) => st.shapes.some((x) => x.id === id) && id !== st.ladder[i].shape && id !== st.shapes[0].id), st.id + ': its second shapes are not three real shapes apart from its ladder');
    const list = E.unlockList(S); ok(list.length === all.length + 3 && list.find((u) => u.id === 'look2').earned && !list.find((u) => u.id === 'look1').earned && list.every((u) => u.name && u.gives && !BADTEXT.test(u.name + u.gives)), 'the list of what unlocks what does not show the Look branches');
    S.run.playthrough = 4; S.run.feat = true; S.run.level = 3; let lookCards = 0;
    for (let i = 0; i < 150; i++) for (const c of E.offer(S, 'dojo').concat(E.deal(S, 'boss', TOY.wildTracks, 3))) { if (c.track !== 'formLooks' && c.track2 !== 'formLooks') continue; lookCards++;
      const a = S.fighter.look.parts, b = c.next.fighter.look.parts; for (const lv of [1, 3]) ok(canon(a.hair.forms[lv - 1]) === canon(b.hair.forms[lv - 1]) && canon(a._forms.levels[lv - 1]) === canon(b._forms.levels[lv - 1]), `a look card changed level ${lv}, whose Look branch is not taken: ${c.title}`); }
    ok(lookCards > 20, 'too few look cards to test: ' + lookCards); }
  // the same seed played by the rule gives the same fighter, purse and rival
  { const play = (seed) => { const S = E.newRun(seed); for (let q = 0; q < 7; q++) E.autoPlaythrough(S); return canon(E.exportState(S)); }; ok(play(61) === play(61), 'the same seed played by the rule gave two different results'); } }
// 15. The second-sitting review's points
{ const PU = TOY.campaign.purse, RV = TOY.campaign.rival, toPlace = (S, want) => { for (let g = 0; g < 5; g++) { const nds = E.reachable(S.run).map((id) => E.nodeOf(S.run, id)); if (!nds.length) return null; const nd = nds.find((x) => TOY.venues.some((v) => v.id === x.type && (!want || want(v)))) || nds.find((x) => x.type === 'fight' || x.type === 'boss') || nds[0], r = E.enter(S, nd.id, 'plain'); if (!r.fight && (!want || want(E.byId(TOY.venues, nd.type)))) return r; E.finish(S, null); } return null; };
  const reload = (S) => E.importState(JSON.parse(JSON.stringify(E.exportState(S))));
  // a save made with a node open steps back to exactly where it was: the same fight is rolled, the same cards are dealt, and what was spent at the place is handed back
  { let lost = 0; for (let seed = 1; seed <= 60; seed++) { const S = E.newRun(seed), id = E.reachable(S.run)[0], r = E.enter(S, id, 'plain'), st = S.run.map.steps[0]; const mid = reload(S); ok(mid.ok && mid.state.run.coins === 0 && mid.state.run.map.col === -1, 'a save in a fight did not step back');
      const r2 = E.enter(mid.state, id, 'plain'), st2 = mid.state.run.map.steps[0]; ok(r2.fight.won === r.fight.won && st2.odds === st.odds && st2.coins === st.coins && canon(r2.cards.map((c) => c.key)) === canon(r.cards.map((c) => c.key)), `seed ${seed}: a fight fought again after a save and load came out differently`); if (!r.fight.won) lost++; }
    ok(lost >= 5, 'too few lost fights to test the reload: ' + lost);
    const S = E.newRun(21), at = toPlace(S); ok(!!at, 'no place reached'); const three = at.cards.map((c) => c.key), type = at.node.type, id = at.node.id; S.run.coins = 20;
    E.dismiss(S); const second = E.offer(S, type).map((c) => c.key); E.dismiss(S); const third = E.offer(S, type); ok(!!E.fourth(S, third) && S.run.coins === 20 - PU.dismiss[1] - PU.fourth, 'the test did not spend what it meant to');
    const mid = reload(S); ok(mid.ok && mid.state.run.coins === 20 && E.atPlace(mid.state.run) === null, 'a save at a place did not hand back what its dismisses and fourth card cost: ' + (mid.ok ? mid.state.run.coins : mid.reasons));
    const again = E.enter(mid.state, id, 'plain'); ok(again && canon(again.cards.map((c) => c.key)) === canon(three) && E.dismissPrice(mid.state) === 0 && E.fourthPrice(mid.state) === PU.fourth, 'the place did not deal the same three cards after a save and load');
    if (again) { E.dismiss(mid.state); ok(canon(E.offer(mid.state, type).map((c) => c.key)) === canon(second), 'the free dismiss after a save and load dealt a different second set'); }
    const done = E.newRun(21); toPlace(done); E.finish(done, null); const st = done.run.map.steps[done.run.map.steps.length - 1]; ok(st.closed && st.rng === undefined && st.draws === undefined && st.spent === undefined, 'a finished stop still carries the stream'); }
  // a base the fighter already carries is not sold back; a bought fourth card stays through a new deal
  { const S = E.newRun(5), b1 = T.special.bases.find((b) => b.price > T.special.bases[0].price).id; S.fighter.build.picks.special.base = b1; ok(E.makeRoom({ fighter: S.fighter, shelf: S.run.shelf }, 'special', 'base') && S.run.shelf.length === 1, 'the test could not shelve a base'); S.fighter.build.picks.special.base = b1;
    const at = toPlace(S, (v) => v.tracks.includes('special')); ok(!!at, 'no place that teaches the special attack'); if (at) { S.run.coins = 10; const r = E.putBack(S, 0); ok(!r.ok && /already/.test(r.why) && S.run.coins === 10 && S.run.shelf.length === 1, 'a base the fighter already carries was sold back: ' + JSON.stringify(r));
      const four = E.offerAgain(S, at.node.type, true), three = E.offerAgain(S, at.node.type, false); ok(four.length === 4 && new Set(four.map((c) => c.key)).size === 4 && three.length === 3, 'a new deal did not keep the fourth card: ' + four.length); checkCards(S, four, 'four cards dealt again'); } }
  // the rival: a track at exactly half is spared, a track tied for heaviest still counts, the oldest answer is the one dropped, and three answers to one track read as one line
  { const N = E.newRun(3), hv0 = E.heaviest(N.fighter); N.run.playthrough = 2; N.run.rival.counters = [hv0.track]; const w0 = E.rivalWords(N);
    ok(hv0.use === RV.half && w0.live === 0 && /past half/.test(w0.text), 'an untouched fighter, whose finishers sit at exactly half, is bitten: ' + w0.text);
    const F = E.newRun(3); { const pe = F.fighter.build.picks.finisherEnergy.parts, pm = F.fighter.build.picks.finisherMelee.parts, nLock = Math.min(Object.keys(pe).length, Object.keys(pm).length); Object.keys(pe).slice(0, nLock).forEach((k) => { pe[k].lock = true; }); Object.keys(pm).slice(0, nLock).forEach((k) => { pm[k].lock = true; }); }
    const ue = E.costOf(F.fighter, 'finisherEnergy') / E.budgetOf('finisherEnergy'), um = E.costOf(F.fighter, 'finisherMelee') / E.budgetOf('finisherMelee'), hv = E.heaviest(F.fighter); F.run.playthrough = 2;
    ok(ue === um && hv.use === ue && ue > RV.half && hv.track === 'finisherEnergy', 'the test fighter\'s two finishers are not tied for heaviest: ' + ue + ' ' + um + ' ' + hv.track);
    F.run.rival.counters = ['finisherMelee', 'finisherMelee', 'finisherMelee']; const w = E.rivalWords(F), words = E.nodeWords(Object.assign({}, F.run, { map: { cols: [[{ id: 'x', col: 1, row: 0, type: 'fight', rival: true, name: RV.name, reward: 'style', foe: 1 }]], steps: [] } }), 'x', F.fighter);
    ok(w.live === 3 && w.groups.length === 1 && w.groups[0].n === 3 && /melee finisher/.test(w.text) && !BADTEXT.test(w.text), 'an answer to a track tied for heaviest misses: ' + w.text);
    ok(/3 answers/.test(words) && words.split('it braces for your melee finisher').length === 2 && !BADTEXT.test(words), 'three answers to one track are not said once: ' + words);
    let dropped = 0, spared = 0; for (let seed = 1; seed < 140 && (dropped < 2 || spared < 2); seed++) { for (const grown of [true, false]) { const S = grown ? sandbox(seed, 24, []) : E.newRun(seed); S.run.playthrough = 2; S.run.map = E.newMap(S.run); S.run.rival.counters = ['style', 'grabs', 'special'];
        let e = null, met = null; for (let g = 0; g < 8 && !e; g++) { const nds = E.reachable(S.run).map((id) => E.nodeOf(S.run, id)); if (!nds.length) break; const nd = nds.find((x) => x.rival) || nds.sort((a, b) => Math.abs(a.row - S.run.map.cols.flat().find((x) => x.rival).row) - Math.abs(b.row - S.run.map.cols.flat().find((x) => x.rival).row))[0], r = E.enter(S, nd.id, 'plain'); if (nd.rival) met = r; e = E.finish(S, null); }
        if (!e) continue; void met; const past = E.heaviest(S.fighter).use > RV.half;      // won, lost or not fought: nothing is carried over, and the new playthrough's answers are dealt fresh
        if (past) { dropped++; ok(S.run.rival.counters[0] === E.heaviest(S.fighter).track && S.run.rival.counters.length <= 2 && canon(S.run.rival.counters) !== canon(['style', 'grabs', 'special']), `seed ${seed}: the answers of the playthrough before were kept: ` + S.run.rival.counters); }
        else { spared++; ok(S.run.rival.counters.length === 0, `seed ${seed}: the rival answered a track used at half or under, or kept an old answer: ` + S.run.rival.counters); } } }
    ok(dropped >= 2 && spared >= 2, `too few playthroughs to test the fresh deal: ${dropped} past half, ${spared} at half`); }
  // perks read in level order; a loaded file's Look branches are held to its level
  { const S = E.newRun(15); S.fighter.build.tune.perks = [{ level: 3, track: 'style' }, { level: 1, track: 'style' }]; ok(/from level 1, and 20% less from level 3/.test(E.perkWords(S.fighter, 'style')), 'perks out of order read backwards: ' + E.perkWords(S.fighter, 'style'));
    const ex = JSON.parse(JSON.stringify(E.exportState(E.newRun(15)))); ex.toy.looks = [true, true, true]; const im = E.importState(ex); ok(im.ok && canon(im.state.run.looks) === '[false,false,false]', 'a file at level 0 loaded with Look branches taken');
    const old = JSON.parse(JSON.stringify(E.exportState(E.newRun(15)))); delete old.toy.looks; old.toy.level = 3; old.toy.playthrough = 2; old.toy.feat = true; const io2 = E.importState(old); ok(io2.ok && io2.state.run.level === 1 && canon(io2.state.run.looks) === '[true,false,false]', 'an earlier file\'s Look branches were counted from a level its gate does not allow'); }
  // a level's sliders open with its Look branch; a slider moved back to nothing is always allowed
  { const S = E.newRun(5); S.run.preview = true; E.setHair(S, { picks: { style: 'hair_spiked' } }); S.run.preview = false; const t0 = E.hairOf(S.fighter).forms[0].tune.spikes || 0;
    let r = E.setHair(S, { form: { level: 1, tune: { spikes: t0 === 2 ? 1 : 2 } } }); ok(!r.ok && /slider/.test(r.why) && /reach transformation level/.test(r.why), 'a level slider moved without the Look branch: ' + (r.why || 'taken'));
    ok(E.setHair(S, { form: { level: 1, tune: { spikes: 0 } } }).ok && E.setHair(S, { picks: { colour: 'hc_brown' } }).ok && E.setHair(S, { tune: { spikes: 3 } }).ok, 'a slider back to nothing, a base colour or a base slider was refused');
    S.run.looks = [true, false, false]; ok(E.setHair(S, { form: { level: 1, tune: { spikes: 2 } } }).ok && !E.setHair(S, { form: { level: 2, tune: { length: 2 } } }).ok, 'a Look branch did not open its own level\'s sliders, or opened another\'s'); }
  // the Dojo's words on the map say what it can deal now
  { const S = E.newRun(8); S.run.playthrough = 3; S.run.feat = true; S.run.level = 1; const run = Object.assign({}, S.run, { map: { cols: [[{ id: 'd', col: 1, row: 0, type: 'dojo' }]], steps: [] } }), w1 = E.nodeWords(run, 'd', S.fighter); run.looks = [true, false, false]; const w2 = E.nodeWords(run, 'd', S.fighter);
    ok(!/transformation looks/.test(w1) && /branch/.test(w1) && /transformation looks/.test(w2) && !BADTEXT.test(w1 + w2), 'the Dojo\'s words on the map promise look cards it cannot deal, or leave out the tree: ' + w1); } }
// 17. The third-sitting review's points
{ const AP = TOY.appearance, RV = TOY.campaign.rival;
  // the look's parts sit under names the landed look profile allows: its own, or a key that starts with an underscore
  { const ALLOWED = ['energy', 'body', 'colours', 'face', 'hair', 'outfit', 'accessories', 'voice', 'poses'], keys = Object.keys(E.exportState(E.newRun(1)).look.parts);
    ok(keys.every((k) => ALLOWED.includes(k) || k.startsWith('_')) && keys.includes('poses') && keys.includes('_nameplate') && keys.includes('face') && keys.includes('outfit'), 'a saved look holds a part the look profile does not allow: ' + keys); }
  // the rival's title is earned in the click of the win, and a save made then keeps it; a loss earns nothing
  { let wins = 0, losses = 0; for (let seed = 1; seed < 80 && (wins < 3 || losses < 2); seed++) { const S = E.newRun(seed); E.autoPlaythrough(S); const rn = S.run.map.cols.flat().find((x) => x.rival); if (!rn) { ok(false, 'no rival on playthrough 2'); break; } let r = null;
      for (let g = 0; g < 6 && !r; g++) { const ids = E.reachable(S.run); if (!ids.length) break; if (ids.includes(rn.id)) { r = E.enter(S, rn.id, 'plain'); break; } const nd = ids.map((id) => E.nodeOf(S.run, id)).sort((a, b) => Math.abs(a.row - rn.row) - Math.abs(b.row - rn.row))[0]; E.enter(S, nd.id, 'plain'); E.finish(S, null); }
      if (!r) continue; const had = S.run.unlocked.includes('u_rival');
      if (r.fight.won) { wins++; ok(had && S.run.rival.beaten === 0 && E.setAppearance(S, 'nameplate', 'title', 'title_rival').ok, `seed ${seed}: the rival was beaten but its title is not earned until the playthrough ends`); E.finish(S, null); const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && im.state.run.unlocked.includes('u_rival'), 'a save made after beating the rival lost its title'); }
      else { losses++; ok(!had, `seed ${seed}: a lost rival fight earned its title`); } }
    ok(wins >= 3 && losses >= 1, `too few rival fights to test the title: ${wins} won, ${losses} lost`); }
  // a file earns the brink title from the fights it records, and the mythic tints stay open once their reward is earned
  { const S = E.newRun(3); S.run.history = [{ playthrough: 1, boss: 'lost', level: 0, steps: [{ id: 'a', col: 0, type: 'fight', name: 'x', result: 'won', brink: true, closed: true }] }]; S.run.playthrough = 2; S.run.map = E.newMap(S.run);
    const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && im.state.run.unlocked.includes('u_brink'), 'a file whose record shows a win from the brink loaded without its title');
    const R = E.newRun(1).run, myth = CAT.palettes.find((x) => x.tier === 'mythic'); R.unlocked = ['u_level3']; R.level = 2; ok(E.tintOpen(R, myth), 'the mythic tints closed again when the level was lowered, though their reward is earned'); R.unlocked = []; ok(!E.tintOpen(R, myth), 'the mythic tints are open with nothing earned'); }
  // words: no "Title: No title", no colour for closed eyes, no outfit colours for a fighter wearing nothing coloured; a name of spaces is no name
  { const S = E.newRun(6), row = () => E.sheet(S).find((r) => r.id === 'stance').text; ok(/No title/.test(row()) && !/Title: No title/.test(row()), 'the sheet says "Title: No title": ' + row());
    E.setAppearance(S, 'face', 'eyes', 'eyes_closed'); E.setAppearance(S, 'face', 'eyeColour', 'ec_green'); ok(!/green/i.test(E.appearanceWords(S.fighter).face) && /Closed eyes/.test(E.appearanceWords(S.fighter).face), 'closed eyes are given a colour: ' + E.appearanceWords(S.fighter).face);
    for (const [k, id] of [['top', 'top_bare'], ['legs', 'legs_plain'], ['extra', 'extra_none']]) E.setAppearance(S, 'outfit', k, id); ok(!/trim/.test(E.appearanceWords(S.fighter).outfit), 'a fighter wearing nothing coloured is given outfit colours: ' + E.appearanceWords(S.fighter).outfit);
    E.setAppearance(S, 'outfit', 'extra', 'extra_sash'); ok(/trim/.test(E.appearanceWords(S.fighter).outfit), 'a sash has no colours said');
    const ex = JSON.parse(JSON.stringify(E.exportState(S))); ex.name = '    '; const im = E.importState(ex); ok(im.ok && im.state.fighter.name === 'Unnamed fighter', 'a name of only spaces was kept as a name: "' + (im.ok ? im.state.fighter.name : '') + '"'); }
  // every face, outfit and stance pick is kept by a save and load
  { const S = E.newRun(6), LISTS = { face: { eyes: AP.eyes, eyeColour: AP.eyeColours, brows: AP.brows, mouth: AP.mouths, mark: AP.marks }, outfit: { top: AP.tops, legs: AP.legs, extra: AP.extras, main: AP.colours, trim: AP.colours }, stance: { pick: AP.stances } };
    for (const part in LISTS) for (const key in LISTS[part]) for (const o of LISTS[part][key]) { E.setAppearance(S, part, key, o.id); const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && E.appearanceOf(im.state.fighter)[part][key] === o.id, `${part} ${key} ${o.id} was not kept by a save and load`); } }
  // a braid wound into a crown: "rides high" lets it down into a high braid, and growing longer changes what is drawn
  { const B = E.newRun(4); B.run.preview = true; E.setHair(B, { picks: { style: 'hair_braid' } }); const z = { length: 0, volume: 0, curl: 0 }, lay = (lv, shape) => E.setHair(B, { form: { level: lv, shape, colour: 'same', glow: 'same', motion: 'same', tune: z } }), drawn = () => JSON.parse(E.drawnHair(B.fighter));
    lay(1, 'braid_crown'); lay(2, 'braid_high'); lay(3, 'braid_same'); ok(E.hairAt(B.fighter, 2).draw.tail === 1 && !E.hairAt(B.fighter, 2).draw.wound && E.hairAt(B.fighter, 2).draw.high === 1, 'the braid rides high did not let a wound braid down');
    lay(2, 'braid_long'); ok(canon(drawn()[2]) !== canon(drawn()[1]) && drawn()[2].length === drawn()[1].length + 2, 'a wound braid that grows longer draws the same');
    lay(1, 'braid_high'); lay(2, 'braid_crown'); ok(drawn()[2].draw.high === undefined && drawn()[2].draw.wound === 1, 'a wound braid still counts flags that are not drawn'); }
  // the drawing: brows over the fringe, the small beam figure with plain arms, the stances' hands clear of the shoulders, a short crop drawn short
  ok(/function browsPaint\(/.test(html) && html.split('browsPaint(g, X, Y, U,').length === 5 && /float figurePlain\(vec2 p\)/.test(html) && /fd = figurePlain\(\(p - FIG1\)/.test(html) && /\(d\.crop \? 0\.5 : 1\)/.test(html), 'the brows, the small figure\'s plain arms or the short crop\'s short tufts are missing');
  for (const st of AP.stances) st.arms.forEach((a, i) => { const sx = i ? 1 : -1, d = Math.hypot(a[2] - sx * 0.15, a[3] - 0.27), up = Math.hypot(a[0] - sx * 0.15, a[1] - 0.27), fore = Math.hypot(a[2] - a[0], a[3] - a[1]); ok(d > 0.085 && up > 0.08 && fore > 0.08 && Math.hypot(a[2], a[3] - 0.44) > 0.16, `${st.id}: an arm folds back onto itself, or a hand sits in the head (hand ${d.toFixed(3)} from the shoulder)`); }); }
// 18. Sitting 4: skin tone and body shape; the Moves figure wears the look; forearms over a level's chest pieces
{ const AP = TOY.appearance;
  // the lists: eleven skin tones (ten deep to light, and the grey stand-in), six shapes; the medium shape is the figure as it was
  ok(AP.skins.length === 11 && AP.shapes.length === 6 && AP.defaults.body.skin === 'skin_slate' && AP.defaults.body.shape === 'shape_medium' && canon(AP.skins.find((x) => x.id === 'skin_slate').rgb) === '[59,69,92]', 'the skin tones or body shapes are not the lists the toy states');
  { const lum = (c) => 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2], human = AP.skins.filter((x) => x.id !== 'skin_slate'); ok(human.every((x, i) => !i || lum(x.rgb) > lum(human[i - 1].rgb)) && lum(human[0].rgb) < 50 && lum(human[human.length - 1].rgb) > 210, 'the skin tones do not run deep to light across a broad range'); }
  { const m = AP.shapes.find((x) => x.id === 'shape_medium'); ok(m.sh === 0.15 && m.tw === 0.23 && m.arm === 0.09 && m.leg === 0.11 && m.hip === 0.065, 'the medium shape is not the figure as it was');
    for (const s of AP.shapes) ok(s.sh >= 0.12 && s.sh <= 0.19 && s.tw >= 0.17 && s.tw <= 0.32 && s.arm >= 0.07 && s.arm <= 0.12 && s.leg >= 0.085 && s.leg <= 0.14 && s.hip >= 0.05 && s.hip <= 0.09 && s.tw / 2 <= s.sh + 0.02, s.id + ': a body shape is out of the range the drawing was made for'); }
  // every skin tone with every shape is taken, said in words, and kept by a save and load; nothing is locked
  const S = E.newRun(6); let n = 0;
  for (const sk of AP.skins) for (const sh of AP.shapes) { ok(E.setAppearance(S, 'body', 'skin', sk.id).ok && E.setAppearance(S, 'body', 'shape', sh.id).ok && !E.lockOf(sk.id) && !E.lockOf(sh.id), `${sk.id} with ${sh.id} was not taken, or is locked`); n++;
    const w = E.appearanceWords(S.fighter).body; ok(w.startsWith(sk.name + ' skin') && w.endsWith(sh.name.charAt(0).toLowerCase() + sh.name.slice(1)) && !BADTEXT.test(w), 'the body\'s words are wrong: ' + w);
    const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && canon(E.appearanceOf(im.state.fighter).body) === canon(E.appearanceOf(S.fighter).body), `${sk.id} with ${sh.id} was not kept by a save and load`); }
  ok(n === 66 && E.sheet(S).some((r) => r.id === 'body' && r.file === 'look') && !E.setAppearance(S, 'body', 'skin', 'shape_lean').ok, 'the body is not on the sheet, or took a pick from the wrong list'); checkState(S, 'the body');
  ok(Object.keys(E.exportState(S).look.parts).includes('body'), 'the body is not saved under the look\'s own "body" part');
  // random starters draw evenly from each list, and a seed's face, outfit and stance are what they were before the body was added
  { const sk = {}, sh = {}; for (let seed = 1; seed <= 2200; seed++) { const b = E.appearanceOf(E.newRun(seed).fighter).body; sk[b.skin] = (sk[b.skin] || 0) + 1; sh[b.shape] = (sh[b.shape] || 0) + 1; }
    ok(AP.skins.filter((x) => !x.standIn).every((x) => sk[x.id] >= 175 && sk[x.id] <= 265) && AP.shapes.every((x) => sh[x.id] >= 310 && sh[x.id] <= 425), 'random starters do not draw evenly from the ten skin tones and the six shapes: ' + JSON.stringify(sk) + ' ' + JSON.stringify(sh));
    ok(sk.skin_slate === undefined && AP.skins.filter((x) => x.standIn).length === 1 && AP.skins.find((x) => x.standIn).id === 'skin_slate', 'the grey stand-in was drawn for a new random starter: ' + sk.skin_slate);
    const a2 = E.appearanceOf(E.newRun(2).fighter), a7 = E.appearanceOf(E.newRun(7).fighter); ok(a2.stance.pick === 'stance_hips' && a7.outfit.top === 'top_vest' && a7.outfit.main === 'oc_teal', 'adding the body changed a seed\'s stance or outfit: ' + a2.stance.pick + ' ' + a7.outfit.top + ' ' + a7.outfit.main); }
  // an earlier file, with no body part, keeps the grey stand-in at the medium shape; so does a broken one; rolling a new look keeps the body
  { const ex = JSON.parse(JSON.stringify(E.exportState(E.newRun(9)))); delete ex.look.parts.body; const im = E.importState(ex); ok(im.ok && canon(E.appearanceOf(im.state.fighter).body) === canon({ v: 1, skin: 'skin_slate', shape: 'shape_medium' }) && !im.note, 'an earlier file did not keep the grey stand-in: ' + canon(E.appearanceOf(im.state.fighter).body));
    ex.look.parts.body = { skin: 7, shape: '<b>' }; const jb = E.importState(ex); ok(jb.ok && E.appearanceOf(jb.state.fighter).body.skin === 'skin_slate' && E.appearanceOf(jb.state.fighter).body.shape === 'shape_medium', 'a broken body part did not fall back to the stand-in');
    const R = E.newRun(9); E.setAppearance(R, 'body', 'skin', 'skin_deep'); E.setAppearance(R, 'body', 'shape', 'shape_heavy'); const before = canon(E.appearanceOf(R.fighter).face); E.rerollAppearance(R); ok(E.appearanceOf(R.fighter).body.skin === 'skin_deep' && E.appearanceOf(R.fighter).body.shape === 'shape_heavy' && canon(E.appearanceOf(R.fighter).face) !== before, 'rolling a new look changed the body, or changed nothing'); }
  // the drawing: forearms laid over a level's chest pieces; the aura's figure and the Moves figure take the body's shape and look; plain legs wear plain shorts
  ok(html.includes("bodyPaint(g, X, Y, U, true, ap, 'base');") && html.includes("bodyPaint(g, X, Y, U, true, ap, 'forearms');") && html.indexOf("bodyPaint(g, X, Y, U, true, ap, 'forearms');") > html.indexOf("for (const pass of ['chest', 'arms'])"), 'the forearms are not drawn after a level\'s chest pieces');
  ok(/float figurePlain\(vec2 p\)\{ return figureArms\(p, vec4\(-\.205, \.12, -\.26, -\.03\), vec4\(\.205, \.12, \.26, -\.03\), vec4\(\.15, \.115, \.045, \.055\), \.065\); \}/.test(html) && /if \(u\.uBody\) gl\.uniform4f\(u\.uBody, sp\.sh, sp\.tw \/ 2, sp\.arm \/ 2, sp\.leg \/ 2\)/.test(html), 'the aura\'s figure does not take the body\'s shape, or the small figure is not the plain one');
  ok(/function figLook\(\)/.test(html) && /function figHair\(g, f, head, z, L\)/.test(html) && /drawFig\(g, st\.F, '#eef3fb', '#b4bdd0', L\)/.test(html) && /const STANCE_POSE = \{/.test(html) && AP.stances.every((st) => html.includes(st.id + ':')), 'the Moves figure does not wear the look, or a stance has no pose for it');
  ok(/o\.legs === 'legs_plain'\) seg\(hip, at\(hip, foot, 0\.24\)/.test(html) && /const lineOn = \(skin\)/.test(html), 'plain legs have no plain shorts, or the face\'s lines do not follow the skin tone'); }
// 19. Legal's conditions on the body; every aura piece on the tints' ladder; the Temple's glimpse (Game Design)
{ const AP = TOY.appearance, TI = TOY.unlocks.tints, KINDS = [['shape', 'shapes'], ['behaviour', 'behaviours'], ['material', 'materials'], ['palette', 'palettes']];
  // no tone that is not a human skin tone, except the one grey stand-in; the lightest is named "Very light"
  { const hueSat = (c) => { const mx = Math.max(...c), mn = Math.min(...c); let hue = 0; if (mx > mn) { hue = mx === c[0] ? (c[1] - c[2]) / (mx - mn) : mx === c[1] ? (c[2] - c[0]) / (mx - mn) + 2 : (c[0] - c[1]) / (mx - mn) + 4; hue = (hue * 60 + 360) % 360; } return { hue, sat: mx ? (mx - mn) / mx : 0 }; };
    for (const s of AP.skins) { const q = hueSat(s.rgb); ok(s.standIn || (q.hue >= 8 && q.hue <= 40 && q.sat >= 0.15 && q.sat <= 0.6 && s.rgb[0] > s.rgb[1] && s.rgb[1] > s.rgb[2]), `${s.name} is not a human skin tone (hue ${Math.round(q.hue)}, saturation ${q.sat.toFixed(2)})`); }
    ok(AP.skins.find((x) => x.id === 'skin_fair').name === 'Very light' && !AP.skins.some((x) => /fair|green|blue|pink|purple|white/i.test(x.name)), 'a skin tone has a name Legal ruled out'); }
  // tone and shape never steer another random pick: they are drawn last, and nothing else in the roll, the lint or the cards reads them
  { const eng = html.slice(html.indexOf('<script id="engine">'), html.indexOf('</script>', html.indexOf('<script id="engine">'))), roll = eng.slice(eng.indexOf('function rollAppearance('), eng.indexOf('const appearanceOf'));
    ok(roll.length > 300 && roll.indexOf('out.body =') > roll.indexOf('out.nameplate =') && roll.indexOf('out.body =') > roll.indexOf('out.stance =') && roll.split('.body').length === 2, 'the body is not the last thing a starter rolls, or the roll reads it');
    ok(!/\.body\b/.test(eng.slice(eng.indexOf('function trioAt('), eng.indexOf('function tryHair('))) && !/\.body\b/.test(eng.slice(eng.indexOf('function deal('), eng.indexOf('function offer('))), 'the lint or the dealing reads the body');
    let same = 0; for (let seed = 1; seed <= 150; seed++) { const a = E.newRun(seed), b = E.newRun(seed); E.setAppearance(b, 'body', 'skin', 'skin_deep'); E.setAppearance(b, 'body', 'shape', 'shape_heavy'); const ra = E.enter(a, E.reachable(a.run)[0], 'plain'), rb = E.enter(b, E.reachable(b.run)[0], 'plain'), ca = E.offer(a, 'temple'), cb = E.offer(b, 'temple'); if (ra.fight.won === rb.fight.won && canon(ca.map((c) => c.key)) === canon(cb.map((c) => c.key)) && a.run.rng === b.run.rng) same++; }
    ok(same === 150, 'changing the skin tone and shape changed a fight or a deal on ' + (150 - same) + ' of 150 seeds'); }
  // every aura piece follows the tints' ladder by its tier; a new fighter starts with common pieces only
  { const run = (o) => Object.assign(E.newRun(1).run, o), won = (k) => Array.from({ length: k }, () => ({ boss: 'won', steps: [] })), of = (list, tier) => CAT[list].find((x) => x.tier === tier);
    for (const [k, list] of KINDS) { ok(E.pieceOpen(run({ playthrough: 3 }), k, of(list, 'common')) && !E.pieceOpen(run({ playthrough: 3 }), k, of(list, 'rare')) && E.pieceOpen(run({ playthrough: 4 }), k, of(list, 'rare')) && E.pieceOpen(run({ history: won(1) }), k, of(list, 'rare')) && !E.pieceOpen(run({ playthrough: 9, history: won(1) }), k, of(list, 'exotic')) && E.pieceOpen(run({ history: won(2) }), k, of(list, 'exotic')) && !E.pieceOpen(run({ playthrough: 9, history: won(3), level: 2 }), k, of(list, 'mythic')) && E.pieceOpen(run({ level: 3 }), k, of(list, 'mythic')) && E.pieceOpen(run({ preview: true }), k, of(list, 'mythic')), `aura ${list} do not open by the tints' ladder`); }
    let rareStart = 0; for (let seed = 1; seed <= 400; seed++) for (const L of E.recipeOf(E.newRun(seed).fighter).layers) for (const [k, list] of KINDS) if (E.byId(CAT[list], L[k]).tier !== 'common') rareStart++; ok(rareStart === 0, rareStart + ' pieces in 400 new fighters are not common');
    ok(new Set(Array.from({ length: 200 }, (_, i) => canon(E.recipeOf(E.newRun(i + 1).fighter).layers.map((L) => [L.shape, L.behaviour, L.material, L.palette])))).size >= 4, 'new fighters\' auras all look the same once made common'); }
  // the Temple's third card is, about one visit in five, a glimpse: one piece from the next tier up; taking it opens that piece for good; no other place deals one; none once every tier is open
  { let visits = 0, glimpses = 0, taken = 0;
    for (let seed = 700; seed < 730; seed++) { const N = E.newRun(seed); for (let i = 0; i < 30; i++) { for (const v of ['dojo', 'lab']) ok(!E.offer(N, v).some((c) => c.glimpse), 'a glimpse was dealt away from the Temple'); const cs = E.offer(N, 'temple'); visits++; ok(cs.length === 3 && cs.filter((c) => c.glimpse).length <= 1 && cs.slice(0, 2).every((c) => !c.glimpse), 'the Temple dealt a glimpse that is not its third card, or more than one'); checkCards(N, cs, 'temple with a glimpse');
        const gc = cs.find((c) => c.glimpse); if (!gc) continue; glimpses++;
        const before = E.recipeOf(N.fighter).layers, after = E.recipeOf(gc.next.fighter).layers, added = gc.next.glimpsed.filter((x) => !N.run.glimpsed.includes(x)); let changed = 0, piece = null;
        after.forEach((L, li) => { for (const [k, list] of KINDS) if (L[k] !== before[li][k]) { changed++; piece = { k, list, id: L[k] }; } });
        ok(changed === 1 && added.length === 1 && piece && added[0] === piece.k + ':' + piece.id && E.byId(CAT[piece.list], piece.id).tier === 'rare' && /glimpse/i.test(gc.title) && !BADTEXT.test(gc.title + gc.lines.join(' ')), `seed ${seed}: a glimpse is not one piece from the next tier up: ` + gc.title + ' ' + added);
        if (piece && taken < 12 && E.canTake(gc)) { ok(!E.pieceOpen(N.run, piece.k, E.byId(CAT[piece.list], piece.id)), 'a glimpse showed a piece that was already open'); E.take(N, gc); taken++; ok(E.pieceOpen(N.run, piece.k, E.byId(CAT[piece.list], piece.id)) && N.run.glimpsed.includes(added[0]), 'taking a glimpse did not open its piece for good'); const im = E.importState(JSON.parse(JSON.stringify(E.exportState(N)))); ok(im.ok && canon(im.state.run.glimpsed) === canon(N.run.glimpsed), 'a save lost a glimpsed piece'); } } checkState(N, 'glimpses seed ' + seed); }
    ok(glimpses >= visits * 0.12 && glimpses <= visits * 0.28 && taken >= 8, `the Temple's glimpse is not about one visit in five: ${glimpses} of ${visits}, ${taken} taken`); console.log(`sitting 4: ${glimpses} glimpses in ${visits} Temple visits, ${taken} taken`);
    const P = E.newRun(3); P.run.preview = true; for (let i = 0; i < 40; i++) ok(!E.offer(P, 'temple').some((c) => c.glimpse), 'a glimpse was dealt with every tier already open');
    const j = JSON.parse(JSON.stringify(E.exportState(E.newRun(3)))); j.toy.glimpsed = ['shape:shell', 'shape:nope', 7, 'palette:eclipse', 'palette:eclipse', 'hat:gold']; const ji = E.importState(j); ok(ji.ok && canon(ji.state.run.glimpsed) === canon(['shape:shell', 'palette:eclipse']), 'a sloppy list of glimpsed pieces broke loading: ' + (ji.ok ? ji.state.run.glimpsed : ji.reasons));
    ok(TI.glimpse.chance === 0.2 && TOY.venues.filter((v) => v.glimpse).map((v) => v.id).join() === 'temple', 'the glimpse is not one visit in five at the Temple only'); }
  // the shoulder guard is plates with a flat lower edge and a wide strap, not a ring on a thin line
  { const bp = html.slice(html.indexOf('function bodyPaint('), html.indexOf('const EYE_SHAPES')), gd = bp.slice(bp.indexOf("o.top === 'top_guard'"), bp.indexOf("if (o.extra === 'extra_sash'")); ok(gd.length > 300 && /Math\.PI, 2 \* Math\.PI\); g\.closePath\(\)/.test(gd) && !/0, 6\.2832\)/.test(gd) && gd.split('plate(').length === 3, 'the shoulder guard is drawn as a ring again'); }
  ok(/#tree \.lv\.shut \{ opacity:\.7; \}/.test(html), 'the tree\'s chips on a level not reached are too faint'); }
// 20. The fourth-sitting review's points
{ const AP = TOY.appearance;
  // "Roll a new look" is not steered by the skin tone or the shape
  { let same = 0; for (let seed = 1; seed <= 120; seed++) { const a = E.newRun(seed), b = E.newRun(seed); E.setAppearance(a, 'body', 'skin', 'skin_slate'); E.setAppearance(a, 'body', 'shape', 'shape_medium'); E.setAppearance(b, 'body', 'skin', 'skin_deep'); E.setAppearance(b, 'body', 'shape', 'shape_heavy'); E.rerollAppearance(a); E.rerollAppearance(b); const x = E.appearanceOf(a.fighter), y = E.appearanceOf(b.fighter); if (canon([x.face, x.outfit, x.stance, x.nameplate]) === canon([y.face, y.outfit, y.stance, y.nameplate]) && y.body.skin === 'skin_deep') same++; }
    ok(same === 120, 'the skin tone or shape steered "Roll a new look" on ' + (120 - same) + ' of 120 seeds'); }
  // every tone reads: the face's lines against the skin, the plain shorts against the skin, and the body's edge against the dark stage
  { const lin = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }, L = (c) => 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2]), ratio = (a, b) => (Math.max(L(a), L(b)) + 0.05) / (Math.min(L(a), L(b)) + 0.05), l601 = (c) => 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2];
    const m = html.match(/const paleSkin = \(skin\) => 0\.299 \* skin\[0\] \+ 0\.587 \* skin\[1\] \+ 0\.114 \* skin\[2\] > (\d+);/), cut = m ? +m[1] : NaN; ok(cut === 120, 'the switch between light and dark face lines moved: ' + cut);
    ok(html.includes("const lineOn = (skin) => (paleSkin(skin) ? '#2a2230' : `rgb(${skin.map((x) => Math.min(255, Math.round(x * 1.35 + 62))).join(',')})`);"), 'the face\'s lines on a dark skin are no longer the skin\'s own colour, a few shades lighter');
    ok(/rim = lum < 65 \? lit\(skin, 55\) : dim\(skin, 0\.6\)/.test(html) && /const PLAIN = cloth\(lum < 75 \? \[118, 126, 146\] : \[46, 50, 62\]\)/.test(html), 'the deepest tones lost their lighter edge or their lighter plain shorts');
    for (const s of AP.skins) { const line = l601(s.rgb) > cut ? [42, 34, 48] : s.rgb.map((x) => Math.min(255, Math.round(x * 1.35 + 62))), shorts = l601(s.rgb) < 75 ? [118, 126, 146] : [46, 50, 62], rim = l601(s.rgb) < 65 ? s.rgb.map((x) => Math.min(255, x + 55)) : s.rgb.map((x) => Math.round(x * 0.6)), stage = [24, 31, 45];
      ok(ratio(line, s.rgb) >= 3, `${s.name}: the face's lines read at only ${ratio(line, s.rgb).toFixed(2)} to 1`); ok(ratio(shorts, s.rgb) >= 1.6, `${s.name}: the plain shorts read at only ${ratio(shorts, s.rgb).toFixed(2)} to 1`);
      ok(s.standIn || Math.max(ratio(s.rgb, stage), ratio(rim, stage)) >= 2,      /* the grey stand-in is kept exactly as it always was */ `${s.name}: the body is swallowed by the dark stage (${ratio(s.rgb, stage).toFixed(2)} and ${ratio(rim, stage).toFixed(2)} to 1)`); } }
  // the drawing's fixes are in place
  ok(html.includes('const wb = Math.min(-0.14, -0.025 - sp.tw / 2);') && html.includes('seg([0, Math.min(0.26, 0.375 - sp.tw / 2)]') && html.includes('g.rect(0, 0, cw, Y(0.035)); g.clip(); bodyPaint(g, X, Y, U, false,') && html.includes('Math.min(0.31, 0.31 / kx)'), 'a wide shape\'s waist, shoulders, bust or cape lost its fix');
  for (const s of AP.shapes) ok(Math.min(-0.14, -0.025 - s.tw / 2) <= -0.02 - s.tw / 2 && Math.min(0.26, 0.375 - s.tw / 2) + s.tw / 2 <= 0.376, s.id + ': the trunk\'s round end shows under the waist, or its top rises over the shoulders');
  ok(html.includes("id === 'form_layer_crystals_arms' || id === 'form_layer_crystals_shoulders')) continue;") && /if \(pale\) \{ g\.lineWidth = 0\.003 \* U; g\.strokeStyle = 'rgba\(42,34,48,\.5\)'; g\.stroke\(\); \}/.test(html) && html.includes("g.strokeStyle = 'rgba(16,19,28,.6)'; g.stroke(); dot(x, ey, ir * 0.42, DARK);"), 'the shoulder crystals, the eye\'s edge or the iris\'s rim lost its fix');
  ok(html.includes('if (L && L.shorts) shortsOn(footFar);') && html.includes('shortsOn(footNear); g.fillStyle = L.shortsCol;') && html.includes("g.lineCap = 'butt'; g.strokeStyle = L.trim;") && html.includes('ey = 1; g.fillStyle = L.eye;') && html.includes('if (d.braid) strand(root, tip, 2.6, L.hairDark);') && html.includes("rim: deep ? css(skin.map((x) => Math.min(255, x + 75))) : '#0d1119'") && html.includes('Your fighter is on the left, in their own look; the practice dummy is on the right.'), 'the Moves figure lost a fix: shorts on both thighs, flat wristbands, the eye, the braid\'s cord, the deep tones\' outline, or the caption'); }
// 20a. The 4.1 fixes. A new fighter's aura is one of the toy's own four presets, designed from common pieces, with nothing swapped when the fighter is made (Game Design).
//      On a dark skin the brows, the mouth and a closed eye are a few shades lighter than the skin, in its own hue, not near white (Legal, RL-351).
{ const P = TOY.presets, KIND = { shape: 'shapes', behaviour: 'behaviours', material: 'materials', palette: 'palettes' };
  ok(Array.isArray(P) && P.length === 4 && canon(TOY.starters) === canon([0, 1, 2, 3]) && new Set(P.map((x) => x.name)).size === 4 && P.every((x) => typeof x.name === 'string' && x.name), 'the toy does not hold four named presets of its own, all of them starters');
  ok(!/commonOnly/.test(html) && !/CAT\.presets/.test(block('engine')), 'a new fighter\'s aura is swapped after it is picked, or still comes from the catalogue\'s presets');
  for (const pr of P) { ok(pr.layers.length >= 1 && pr.layers.length <= CAT.maxLayers && pr.trail >= 0 && pr.trail <= 0.4, pr.name + ': too many layers, or a trail past the common range');
    pr.layers.forEach((L, i) => { for (const k of Object.keys(KIND)) { const e = CAT[KIND[k]].find((x) => x.id === L[k]); ok(e && e.tier === 'common', `${pr.name}, layer ${i + 1}: the ${k} ${L[k]} is not a common piece`); }
      for (const s of CAT.sliders) { const r = s.ranges.find((x) => x.tier === 'common'), v = L.sliders[s.id]; if (v !== undefined) ok(r && v >= r.min && v <= r.max, `${pr.name}, layer ${i + 1}: ${s.id} ${v} is outside the common range`); } }); }
  ok(new Set(P.map((pr) => canon(pr.layers.map((L) => [L.shape, L.behaviour, L.material, L.palette])))).size === 4, 'two presets are the same pieces');
  // every new fighter wears one preset exactly as designed, and all four turn up
  { const seen = [0, 0, 0, 0]; let off = 0;
    for (let seed = 1; seed <= 400; seed++) { const r = E.recipeOf(E.newRun(seed).fighter), ix = P.findIndex((pr) => pr.trail === r.trail && pr.layers.length === r.layers.length && pr.layers.every((L, i) => ['shape', 'behaviour', 'material', 'palette', 'seed'].every((k) => r.layers[i][k] === L[k]) && Object.keys(L.sliders).every((k) => r.layers[i].sliders[k] === L.sliders[k]))); if (ix < 0) off++; else seen[ix]++; }
    ok(off === 0, off + ' of 400 new fighters wear an aura that is not one of the presets as designed'); ok(seen.every((c) => c >= 70), 'the four presets do not all turn up: ' + seen.join(', ')); }
  // the deep tones' face lines
  { const l601 = (c) => 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2], dark = TOY.appearance.skins.filter((s) => l601(s.rgb) <= 120); ok(dark.length === 5 && dark.some((s) => s.id === 'skin_deep'), 'the tones that take a lighter face line changed: ' + dark.map((s) => s.name).join(', '));
    for (const s of dark) { const line = s.rgb.map((x) => Math.min(255, Math.round(x * 1.35 + 62))), order = (c) => [0, 1, 2].sort((a, b) => c[b] - c[a]).join('');
      ok(line.every((x, i) => x > s.rgb[i] + 40) && order(line) === order(s.rgb), `${s.name}: the face's line is not a lighter shade of the skin's own colour`);
      ok(Math.max(...line) - Math.min(...line) >= 35 && l601(line) <= 205, `${s.name}: the face's line is near white (${line.join(',')})`); }
    const deepest = dark.filter((s) => l601(s.rgb) < 65); ok(deepest.length === 2 && deepest.every((s) => l601(s.rgb.map((x) => Math.min(255, Math.round(x * 1.35 + 62)))) < 150), 'on the two deepest tones the face\'s line is too pale');
    ok(html.includes("g.fillStyle = DARK; g.fill(); g.strokeStyle = LIGHT; g.lineWidth = 0.004 * U; g.stroke(); }") && html.includes("pale = paleSkin(skin);") && !html.includes("'#dfe6f5');      // the face's lines"), 'the open mouth\'s edge, or the light-skin test, no longer follows the face\'s line colour');
    ok(html.includes("eye: paleSkin(skin) ? '#2a2230' : '#dfe6f5', kw:"), 'the Moves figure\'s small eye changed with the face\'s lines'); } }
// 21. Sitting 5: every id is marked against the game's own data, and the marks are checked against the repo's landed files
{ const G = TOY.game, TT = E.T, STATES = Object.keys(G.states), sorted = (a) => a.slice().sort().join(' '), atOf = (m) => (typeof m === 'string' ? m : (m ? m.at : ''));
  const FRAMED = ['signature', 'finisherEnergy', 'finisherMelee'], pick = [];
  for (const s of TT.grabs.slots) for (const p of s.parts) pick.push(p.id);
  for (const b of TT.special.bases) pick.push(b.id); for (const b of TT.special.tech) pick.push(b.id);
  for (const tid of FRAMED) { for (const f of TT[tid].frames) pick.push(f.id); for (const pt of TT[tid].parts) for (const v of pt.values) pick.push(v.id); }
  for (const s of TT.style.styles) pick.push(s.id); for (const f of TOY.beam.families) pick.push(f.id);
  // the map covers every id a build can hold, and nothing else
  ok(new Set(pick).size === pick.length, 'two pickable parts share an id'); ok(sorted(Object.keys(G.ids)) === sorted(pick), 'the map of ids does not match what a build can hold: missing ' + pick.filter((id) => !G.ids[id]).join(' ') + '; extra ' + Object.keys(G.ids).filter((id) => !pick.includes(id)).join(' '));
  for (const [id, g] of Object.entries(G.ids)) { ok(STATES.includes(g.at), id + ': an unknown state ' + g.at); ok(!g.as || g.at === 'landed' || g.at === 'parked', id + ': names an id in the game but is marked ' + g.at); ok(!g.poses || g.at === 'landed' || g.at === 'posed', id + ': has poses but is marked ' + g.at); ok(g.at !== 'posed' || (g.poses && g.poses.length), id + ': marked posed with no pose'); ok(g.at !== 'parked' || !!g.note, id + ': marked written and waiting with no word on where'); }
  ok(STATES.includes(G.base.at) && STATES.includes(G.rally.at) && STATES.includes(G.style.at) && G.energy.at === 'parked' && !!G.energy.note, 'the base, the comeback rule, the leanings or the energy pieces carry an unknown state');
  ok(!/[.]json|docs\/|data\/|[A-Za-z]:[\\/]/.test(JSON.stringify(G)), 'the map names a file or a folder: the page goes to friends, so those stay in the README and the proposal page');
  // Legal's conditions on this section in a friends' copy (RL-352): folded when the page opens; no codename, no branch or machine name, and none of the words Legal struck from move words, in an id or a caption
  { const all = JSON.stringify(G) + JSON.stringify(E.exportState(E.newRun(5)).game) + JSON.stringify(E.gameRows(E.newRun(5)));
    ok(!/meridian|devour|seize|throat|\bmain\b|branch|localhost|desktop-/i.test(all), 'the team section carries a codename, a branch or machine name, or a word Legal struck from move words');
    ok(/<details id="gameBox"><summary>Where this lives in the game<\/summary>/.test(html) && !/<details[^>]*id="gameBox"[^>]*\bopen\b/.test(html) && !/gameBox'\)\.open = true|gameBox\.open = true/.test(html), 'the team section is not folded when the page opens'); }
  // no id a file saved by an earlier toy can hold was renamed or dropped, counted place by place
  { const count = (list) => { const o = {}; for (const id of list) o[id] = (o[id] || 0) + 1; return o; }, now = count(['catalog', 'toy'].flatMap((b) => [...block(b).matchAll(/"id":\s*"([^"]+)"/g)].map((x) => x[1]))), was = count('glints chevrons honeycomb shell sparks rings cloud drops arcs forms shards filaments lattice helix breathe spiral swarm stopgo jump ripple float rain hug arc orbit wander ascend implode rewind ember frost neon void glow smoke crackle plasma ink dark prism shimmer negative coral glacier venom molten aurora eclipse azure ember gold viridian violet rose moon riptide dusk spectrum blacklight anomaly power size speed density reach erratic vibrate detail form spin hue spread cycle twist warp trail dojo temple lab limb hand foot elbow knee shoulder head path line drop rise arc_in arc_out spin style_open_arcs style_straight_heavy style_low_sweep style_close_bones catch catch_collar catch_long catch_leg catch_dive catch_pry catch_tether hold hold_clinch hold_carry hold_lift hold_barrel hold_ring hold_wheel release release_across release_turn release_setdown release_drive release_sky release_yank release_building special_spark_mine special_blast_mine special_rising_pillar special_needle_plate special_snap_line special_clamp_pit special_lob_bounce special_lob_split special_lob_cling special_lob_roll tech_seeker tech_heavy tech_scatter tech_chain tech_twin tech_wide tech_runner tech_hanging tech_crack tech_updraft tech_early tech_low tech_smolder tech_lure sig_held_line sig_volley_walk sig_turning_line sig_ground_vent path path_level path_up path_ground width width_narrow width_mid width_wide release verb_hold verb_flick verb_draw verb_stoke fine_rise_release fine_long_trench fine_closing_volley steps steps_3 steps_4 steps_5 blast blast_sky blast_ground blast_level size bsize_tight bsize_full bsize_vast finm_walk_down finm_throw_follow finm_long_rush blows blows_4 blows_5 blows_6 route route_ground route_air route_terrain send send_away send_up send_down pause pause_none pause_short pause_long form_aura_swell form_aura_storm form_aura_still form_aura_turn form_aura_crown form_aura_trails form_layer_ki_chest form_layer_ki_limbs form_layer_crystals_shoulders form_layer_crystals_arms form_layer_crystal_brow form_layer_marks form_layer_eyes form_layer_mantle form_layer_halo length volume spikes curl part_none part_left part_centre part_right motion_still motion_sway motion_flicker motion_lift motion_float hair_spiked spiked_same spiked_tall spiked_fan spiked_swept spiked_crest spiked_settle hair_curls curls_same curls_lift curls_loose curls_bloom curls_tight curls_drop hair_tail tail_same tail_loose tail_high tail_twin tail_long tail_single hair_long long_same long_swept long_crown long_waist long_veil long_down hair_crop crop_same crop_up crop_swept crop_grown crop_shaved crop_flat hair_braid braid_same braid_high braid_twin braid_long braid_crown braid_single hc_black hc_brown hc_chestnut hc_red hc_copper hc_blue hc_teal hc_green hc_violet hc_pink hc_gold hc_white hc_silver look size perk width reach sweep beam_straight beam_wide beam_lance beam_twin beam_split beam_sweeping u_fight1 u_boss1 u_boss2 u_boss3 u_level1 u_level2 u_level3 u_brink u_rival u_tree skin_deep skin_dark_brown skin_brown skin_warm_brown skin_tan skin_olive skin_golden skin_beige skin_light skin_fair skin_slate shape_slender shape_lean shape_medium shape_broad shape_stocky shape_heavy eyes_round eyes_narrow eyes_wide eyes_sharp eyes_lidded eyes_closed ec_brown ec_hazel ec_grey ec_blue ec_green ec_amber ec_violet brows_none brows_straight brows_arched brows_heavy brows_stern mouth_level mouth_smile mouth_smirk mouth_frown mouth_open mouth_gritted mark_none mark_scar_brow mark_scar_cheek mark_freckles mark_paint mark_beauty top_bare top_vest top_wrap top_jacket top_coat top_guard legs_plain legs_trousers legs_leggings legs_shorts extra_none extra_sash extra_scarf extra_wristbands extra_cape oc_charcoal oc_slate oc_navy oc_teal oc_forest oc_olive oc_crimson oc_rust oc_plum oc_sand oc_cream oc_ash stance_squared stance_side stance_folded stance_hips stance_open stance_fists title_none title_newcomer title_wanderer title_quiet title_unbowed title_boss title_rival title_thrice title_keeper title_champion boss brink energy melee plain'.split(' '));
    const gone = Object.keys(was).filter((id) => (now[id] || 0) < was[id]); ok(Object.keys(was).length === 386 && !gone.length, 'ids an earlier save can hold are gone, or gone from one of their lists: ' + gone.join(' '));
    ok(!now.same && !now.none, "'same' or 'none' became an id: the lists of what a fighter holds drop them as 'nothing picked'"); }
  // the sample blows' words are the fourth sitting's, seed by seed, and reading them does not move the run
  { const fnv = (s) => { let h = 0x811c9dc5; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; } return h.toString(16); }, all = [];
    for (let seed = 1; seed <= 40; seed++) { const A = E.newRun(seed), s = A.fighter.build.picks.style, before = [A.run.rng, A.run.draws], bl = E.styleBlows(s, 5); all.push(E.styleString(s, 5).join(','));
      ok(A.run.rng === before[0] && A.run.draws === before[1], `seed ${seed}: reading the blows moved the run`);
      for (const b of bl) { const cell = G.blows[b.limb][b.path]; ok(b.words === `${TT.style.groups[1].items.find((x) => x.id === b.path).one} ${TT.style.groups[0].items.find((x) => x.id === b.limb).one}`, `seed ${seed}: a blow's words are not its path and limb`); ok(b.blow ? cell.includes(b.blow) && b.poses.length === 3 : cell.length === 0 && b.poses.length === 0, `seed ${seed}: ${b.words} was given a strike of another limb or path`); } }
    ok(fnv(all.join('|')) === '9ab6881b', 'the sample blows a friend reads moved from the fourth sitting\'s on seeds 1 to 40'); }
  // the rows, the tally and the saved file's marks
  for (let seed = 1; seed <= 30; seed++) { const S = E.newRun(seed); for (let p = 0; p < seed % 4; p++) E.autoPlaythrough(S);
    const rows = E.gameRows(S), ex = E.exportState(S), marks = ex.game.ids, tally = E.gameTally(marks), pk = ex.build.picks;
    ok(rows.every((r) => STATES.includes(r.at) && typeof r.id === 'string' && r.id && !BADTEXT.test(r.name + r.id + r.note)), `seed ${seed}: a row of the team's list is broken`);
    ok(rows.filter((r) => r.sample).length === 5 && rows.filter((r) => r.sample).every((r) => (r.id.startsWith('strike.') ? r.at === 'landed' && r.poses.length === 3 : r.at === 'new' && !r.poses.length)), `seed ${seed}: a sample blow with a strike is not marked as in the game today, or one without is`);
    ok(STATES.every((k) => tally[k] === Object.values(marks).filter((m) => atOf(m) === k).length) && Object.values(tally).reduce((a, b) => a + b, 0) === Object.keys(marks).length, `seed ${seed}: the tally is not a count of the ids the file marks`);
    // Legal's conditions on the block in a saved file (RL-353): ids, state marks and the fixed note only; nothing else, and no date, time, machine or build detail
    ok(canon(Object.keys(ex.game)) === canon(['note', 'states', 'ids']) && ex.game.note === 'For the people building the game: where each id in this fighter lives in the game on the day the toy was made. Written afresh at every save, and never read when a file is loaded.' && canon(ex.game.states) === canon(G.states), `seed ${seed}: the saved block holds more than the fixed note, the five states and the ids`);
    ok(Object.entries(marks).every(([id, m]) => /^[A-Za-z0-9_:.]+$/.test(id) && (typeof m === 'string' ? STATES.includes(m) : m && canon(Object.keys(m)) === canon(['at', 'as']) && STATES.includes(m.at) && /^[a-z_]+$/.test(m.as))), `seed ${seed}: a mark in the saved block is not a plain id with a state`);
    ok(!/\d{4}|\d\d:\d\d|[.]json|docs\/|data\/|[A-Za-z]:[\\/]|RL-\d|review|version|0\.9/i.test(JSON.stringify(ex.game)), `seed ${seed}: the saved block names a file, a folder, a review, a date, a time or a version`);
    // every key is an id of the toy's own (an energy piece filed under its kind), and every id the fighter holds is there
    ok(Object.keys(marks).every((key) => key === 'style:leanings' || key === ex.base || key === pk.rally || ['catalog', 'toy'].some((b) => block(b).includes(`"id":"${key.replace(/^(shape|behaviour|material|palette):/, '')}"`) || block(b).includes(`"id": "${key.replace(/^(shape|behaviour|material|palette):/, '')}"`))), `seed ${seed}: the saved block marks something that is not an id: ${Object.keys(marks).join(' ')}`);
    const held = [ex.base, pk.rally, pk.beam, pk.style.base, pk.special.base].concat(pk.special.tech, pk.grabs.flatMap((g) => TT.grabs.slots.map((s) => g[s.id])), FRAMED.flatMap((tid) => [pk[tid].frame].concat(TT[tid].parts.map((pt) => pk[tid].parts[pt.id].v))));
    for (const id of held) { const m = marks[id]; ok(STATES.includes(atOf(m)), `seed ${seed}: ${id} is in the saved build with no mark`); if (G.ids[id]) ok(atOf(m) === G.ids[id].at && ((m && typeof m === 'object' && m.as) || '') === (G.ids[id].as || ''), `seed ${seed}: ${id}'s mark in the file differs from the map`); }
    for (const L of ex.look.parts.energy.layers) for (const k of ['shape', 'behaviour', 'material', 'palette']) ok(marks[k + ':' + L[k]] === (G.energyLanded[k].includes(L[k]) ? G.energy.at : 'catalogue'), `seed ${seed}: the aura's ${k} ${L[k]} is not marked, or wrongly`);
    { const hp = ex.look.parts.hair, lk = Object.values(hp.picks).concat(hp.forms.flatMap((x) => [x.shape, x.colour, x.motion])).filter((x) => typeof x === 'string' && x !== 'same' && x !== 'none').concat(ex.look.parts._forms.levels.flatMap((x) => [x.aura].concat(x.layers)), ['body', 'face', 'outfit', 'poses', '_nameplate'].flatMap((k) => Object.entries(ex.look.parts[k] || {}).filter(([key, v]) => key !== 'v' && typeof v === 'string').map(([, v]) => v)));
      ok(lk.length >= 15 && lk.every((id) => marks[id] === 'new') && marks.none === undefined && marks.same === undefined, `seed ${seed}: a piece of the look is in the saved file with no mark, or 'none' is marked as if it were an id: ${lk.filter((id) => marks[id] !== 'new').join(' ')}`); }
    // a file's marks are never read: changed or missing, the same fighter loads and the same marks are written again
    const bent = JSON.parse(JSON.stringify(ex)); bent.game = { ids: { PROTAGONIST: 'new', catch_collar: { at: 'landed', as: 'x' } }, states: { landed: 'x' }, note: 'x' }; const bare = JSON.parse(JSON.stringify(ex)); delete bare.game;
    for (const [o, what] of [[bent, 'changed'], [bare, 'missing']]) { const im = E.importState(o); ok(im.ok && canon(im.state.fighter) === canon(S.fighter) && canon(im.state.run) === canon(S.run) && canon(E.exportState(im.state)) === canon(ex), `seed ${seed}: marks ${what} in a file changed what loaded`); } }
  ok(html.includes("function syncJson() { $('json').value = JSON.stringify(E.exportState(S), null, 1); }") && /function point\(i\) \{[^}]*renderGame\(\);/.test(html), 'the saved block is not shown in the text box with the rest, or the team\'s list no longer follows the fighter on show');
  // --- the repo's own files. The folders are named here and in the README only, never in the page. ---
  const here = [new URL('../../', import.meta.url), pathToFileURL(process.cwd() + '/')].find((u) => existsSync(new URL('data/combat/recipes.json', u)));
  ok(!!here, "the game's data was not found: run this from the repo, so the marks can be checked against the landed files");
  if (here) { const has = (p) => existsSync(new URL(p, here)), text = (p) => readFileSync(new URL(p, here), 'utf8'), J = (p) => JSON.parse(text(p));
    // the energy look: the lists are the game's own catalogue, each id is the toy's own id too, and the game's switch for made looks is still off (when it is turned on, these become 'in the game today')
    { const cat = J('data/look/energy-catalogue.json'), plural = { shape: 'shapes', behaviour: 'behaviours', material: 'materials', palette: 'palettes' };
      for (const k of Object.keys(plural)) { ok(sorted(G.energyLanded[k]) === sorted(cat[plural[k]].map((x) => x.id)), `the game's energy catalogue changed its ${plural[k]}: ${cat[plural[k]].map((x) => x.id).join(' ')}`); for (const id of G.energyLanded[k]) ok(CAT[plural[k]].some((x) => x.id === id), `${k} ${id} is in the game's catalogue and not in the toy's`); }
      ok(sorted(cat.sliders.map((x) => x.id)) === sorted(CAT.sliders.map((x) => x.id)), 'the aura\'s sliders differ from the game\'s catalogue');
      ok(J('data/look/look.json').enabled === false, 'the game\'s switch for made looks is on: the energy pieces in its catalogue are in the game today now, so re-mark them'); }
    // every pose the map names is in Animation's landed pose files
    const poses = new Set(), protag = {}, keyset = {}; for (const f of readdirSync(new URL('data/anim/waves/', here)).filter((f) => f.endsWith('.poses.json'))) for (const m of text('data/anim/waves/' + f).matchAll(/"([a-z0-9]{2,3})[.]([a-z0-9_]+)[.]([a-z0-9_]+)"/g)) { poses.add(`${m[1]}.${m[2]}.${m[3]}`); if (f.startsWith('protag') && /^(chamber|contact|follow)$/.test(m[3])) (protag[m[2]] = protag[m[2]] || new Set()).add(m[1] + '.' + m[3]); }
    for (const f of readdirSync(new URL('data/anim/waves/', here)).filter((f) => /^protag.*[.]keysets[.]json$/.test(f))) { const ks = J('data/anim/waves/' + f).keysets || {}; for (const k of Object.keys(ks)) if (ks[k]._combat && ks[k].limb && ks[k].path) keyset[ks[k]._combat] = { limb: String(ks[k].limb).replace(/_[lr]$/, ''), path: ks[k].path }; }
    for (const [id, g] of Object.entries(G.ids)) for (const p of g.poses || []) ok(poses.has(p), `${id}: the pose ${p} is not in the landed pose files`);
    // the grapple: switched on; the throws by their sends; the clinch lists exactly the poses a match sends (the tie-up's seats, its set and cave, the pummels); the carry and the lift are posed and nothing feeds them
    { const th = J('data/anim/throws.json'), cl = J('data/anim/clinch.json').poses, gf = J('data/anim/grip_feed.json'), on = J('data/director/interrupts.json').grapple.enabled === true; ok(on, 'the grapple is switched off: the catch, the clinch and the four throws are no longer in the game today');
      for (const id of ['release_across', 'release_turn', 'release_drive', 'release_sky']) { const g = G.ids[id], send = th.sends[g.as]; ok(g.at === 'landed' && !!send, `${id}: the throws have no send named ${g.as}`); if (send) ok(g.poses.every((p) => JSON.stringify(send).includes('"' + p.split('.').slice(0, 2).join('.'))), `${id}: its poses are not the ones the send ${g.as} plays`); }
      ok(sorted(Object.keys(gf.grips)) === 'reach tie', 'the grip feed sends more than the reach and the tie-up now: look again at the carry, the pin and the brace, which are marked posed or left out');
      ok(canon(G.ids.catch_collar.poses) === canon([cl.reach]) && canon(G.ids.hold_clinch.poses) === canon([cl.seat, cl.ahead, cl.behind, gf.set_pose, gf.cave_pose, cl.pummel_l, cl.pummel_r]), 'the catch or the clinch no longer lists exactly the poses a match sends');
      ok(G.ids.hold_carry.at === 'posed' && G.ids.hold_carry.poses.includes(cl.carry) && G.ids.hold_carry.poses.includes(cl.pin) && G.ids.hold_lift.at === 'posed' && !Object.values(G.ids).some((g) => g.at === 'landed' && (g.poses || []).some((p) => [cl.brace, cl.pin, cl.carry, cl.strain].includes(p))), 'a pose nothing sends (the brace, the pin, the carry, the strain) is listed as in the game today'); }
    // shots: the mine is a kind a match fires today and it chains at three body heights; the lob is a kind in the data
    { const sh = J('data/fight/shots.json'), kinds = Object.keys(sh.kinds), bl = J('data/director/interrupts.json').blast; for (const b of TT.special.bases) { const g = G.ids[b.id]; if (g.as) ok(kinds.includes(g.as), `${b.id}: the game has no shot kind ${g.as}`); }
      ok(G.ids.special_spark_mine.as === 'mine' && G.ids.special_lob_bounce.as === 'lob' && G.ids.special_lob_bounce.at === 'parked', 'the mines or the lobs lost the shot kind they answer to');
      ok(bl.mine.enabled === true && bl.mine.kind === 'mine', 'no match lays a mine now: the mines, and the two techniques every mine already has, are no longer in the game today');
      ok(G.ids.tech_chain.at === 'landed' && G.ids.tech_chain.as === 'mine' && sh.kinds.mine.mine.chainR > 0 && sh.kinds.mine.mine.chainTicks > 0 && G.ids.tech_hanging.as === 'mine', 'the game\'s mine no longer chains as the Chain technique says, or the marks moved'); }
    // finishers: the authored ones run; the energy finisher answers to the Protagonist's own; the melee one is only written down for the Anti-hero
    { const fin = J('data/combat/finishers.json'); ok(fin.profile === 'authored', 'the game is back on the placeholder finisher: the marked finisher is no longer in the game today');
      ok(fin.finishers.some((x) => x.id === G.ids.fine_rise_release.as) && fin.select.byFighter[TOY.base] === G.ids.fine_rise_release.as, 'the energy finisher no longer answers to the Protagonist\'s own');
      ok(G.ids.finm_walk_down.at === 'parked' && !G.ids.finm_walk_down.as && !!fin.shapes.rival, 'the melee finisher\'s written shape for the Anti-hero is gone, or it is marked as built'); }
    // the base and the comeback rule
    { ok(has(`data/fighters/${TOY.base}/fighter.json`), 'the game has no fighter ' + TOY.base); if (has(`data/fighters/${TOY.base}/fighter.json`)) ok(J(`data/fighters/${TOY.base}/fighter.json`).rally.rule === E.newRun(1).fighter.build.picks.rally, 'the base fighter\'s comeback rule is not the toy\'s'); }
    // the fighting style: the leanings use the parked identity table's names for the Protagonist; if that table lands, the mark is out of date
    { ok(!has('data/combat/identity.json'), 'the identity table has landed: the leanings are no longer "written, waiting"'); const idp = 'docs/combat/pending/movegen/identity.json'; ok(has(idp), 'the parked identity table moved');
      if (has(idp)) { const fs = J(idp).fighters || {}, w = (fs.protagonist || {}).weights; ok(!!w, 'the identity table has no row for the Protagonist'); for (const g of TT.style.groups) ok(!!w && sorted(Object.keys(w[g.id] || {})) === sorted(g.items.map((x) => x.id)), `the leanings' ${g.id} names differ from the identity table's`); } }
    // parked: the energy kits hold the thrown grab, the ring that binds, the net that yanks, the traps and the lobs' forms; the Anti-hero's dive catch is in a parked list. None has landed where it is due.
    { const kit = (f) => `docs/combat/pending/energy/energy.${f}.json`, kits = ['protagonist', 'rival', 'cyborg', 'empress']; ok(kits.every((f) => has(kit(f))) && !has('data/combat/energy') && !has('data/combat/energy.json'), 'the energy kits moved or landed: the parts marked "written, waiting" need a second look');
      if (kits.every((f) => has(kit(f)))) { const k = Object.fromEntries(kits.map((f) => [f, J(kit(f))]));
        ok(sorted(kits.map((f) => k[f].grab.look)) === 'cage lash net ring' && k.rival.grab.payoff === 'bind' && k.protagonist.grab.payoff === 'yank', 'the kits\' thrown grabs changed: the tether, the ring that binds or the net that yanks');
        ok(sorted(kits.map((f) => k[f].medium.l2.template)) === 'bounce cling roll split' && kits.every((f) => k[f].trap && k[f].trap.template && k[f].mines && k[f].mines.spark && k[f].mines.blast), 'the kits\' lob forms, traps or mines changed'); }
      ok(['catch_tether', 'hold_ring', 'release_yank', 'catch_dive', 'special_rising_pillar', 'special_needle_plate', 'special_snap_line', 'special_clamp_pit'].every((id) => G.ids[id].at === 'parked'), 'a part the parked files hold is no longer marked written and waiting');
      ok(has('docs/combat/pending/grabs.antihero.wave4.json') && text('docs/combat/pending/grabs.antihero.wave4.json').includes('grab.dive_catch'), 'the Anti-hero\'s parked dive catch moved'); }
    // the blows: the toy's table is every strike the game's pools hold for the Protagonist (the recipes' and the right stick's), strike by strike, and the switches that throw them are on
    { const rec = J('data/combat/recipes.json'), stick = J('data/combat/stick.json'), where = new Map(); for (const pools of [rec.pools.protagonist, stick.pools.protagonist]) for (const k of Object.keys(pools)) for (const e of pools[k]) { if (!where.has(e.id)) where.set(e.id, { status: e.status, pools: [] }); where.get(e.id).pools.push(k); }
      const al = J('data/director/alchemy.json').recipes; ok(al.enabled === true && al.fighters[TOY.base] === 'protagonist' && J('data/input/timing.json').switches.rightStick === true, 'the switch that throws the pooled strikes, or the right stick, is off: the sample blows are no longer in the game today');
      const want = {}; for (const l of Object.keys(G.blows)) { want[l] = {}; for (const p of Object.keys(G.blows[l])) want[l][p] = []; }
      for (const [id, w] of where) { if (w.status !== 'posed' || w.pools.every((k) => k.startsWith('reach.') || k.startsWith('stick.beam.'))) continue; const pc = rec.pieces[id] || keyset[id]; if (pc && want[pc.limb] && want[pc.limb][pc.path]) want[pc.limb][pc.path].push(id.replace('strike.', '')); else ok(false, `the game's strike ${id} has a limb or a path the toy does not know`); }
      ok(sorted(Object.keys(G.blows)) === sorted(TT.style.groups[0].items.map((x) => x.id)), 'the blow table\'s limbs are not the style\'s');
      for (const l of Object.keys(G.blows)) { ok(sorted(Object.keys(G.blows[l])) === sorted(TT.style.groups[1].items.map((x) => x.id)), `the blow table's paths for the ${l} are not the style's`); for (const p of Object.keys(G.blows[l])) { ok(sorted(G.blows[l][p]) === sorted(want[l][p]), `the game's strikes for ${l}, ${p} changed: ${want[l][p].join(' ') || 'none'}`);
        for (const b of G.blows[l][p]) { const pre = G.blowPrefix[b] || G.blowPrefix['*']; ok(protag[b] && ['chamber', 'contact', 'follow'].every((k) => protag[b].has(pre + '.' + k)), `the strike ${b} has no ${pre} poses in the Protagonist's packs`); } } }
      // and the pose names the page shows for a sample blow are in the pose files as written
      for (let seed = 1; seed <= 40; seed++) for (const b of E.styleBlows(E.newRun(seed).fighter.build.picks.style, 5)) for (const ps of b.poses) ok(poses.has(ps), `seed ${seed}: the page shows the pose ${ps}, which is not in the landed pose files`); } }
}
// 14. Accessibility's points: no text under 12 pixels in the page's styles, and a win and a loss in the route table differ by a mark, not only by colour
{ const css = html.slice(html.indexOf('<style>'), html.indexOf('</style>')), small = [];
  for (const m of css.matchAll(/font(?:-size)?:[^;}]*?([0-9.]+)px/g)) if (+m[1] < 12) small.push(m[0]);
  ok(css.length > 2000 && !small.length, 'text smaller than 12 pixels in the styles: ' + small.join(' | '));
  ok(html.includes("s.result === 'won' ? '✓' : s.result === 'lost' ? '✗' : ''") && html.includes('#strip button.on .cap { color:var(--text); }'), 'the route table marks or the selected caption colour are missing'); }
// 16. Sitting 3 of the overhaul: the face, the outfit, the stance and a title; two more hairstyles; aura tints on rewards; Game Design's answers
{ const AP = TOY.appearance, LISTS = { face: { eyes: AP.eyes, eyeColour: AP.eyeColours, brows: AP.brows, mouth: AP.mouths, mark: AP.marks }, outfit: { top: AP.tops, legs: AP.legs, extra: AP.extras, main: AP.colours, trim: AP.colours }, stance: { pick: AP.stances } };
  // every pick of face, outfit and stance is taken, said in words, and saved
  const S = E.newRun(6); let picks = 0;
  for (const part in LISTS) for (const key in LISTS[part]) for (const o of LISTS[part][key]) { ok(E.setAppearance(S, part, key, o.id).ok && E.appearanceOf(S.fighter)[part][key] === o.id, `${part} ${key} ${o.id} was not taken`); picks++; const w = E.appearanceWords(S.fighter); ok(!BADTEXT.test(w.face + w.outfit + w.stance + w.title), 'the appearance words are broken: ' + w.face + ' | ' + w.outfit); }
  ok(picks > 60 && !E.setAppearance(S, 'face', 'eyes', 'nope').ok && !E.setAppearance(S, 'hat', 'x', 'y').ok && !E.setAppearance(S, 'face', 'eyes', 'brows_heavy').ok, 'an appearance pick that is not in its list was taken'); checkState(S, 'appearance');
  ok(['face', 'outfit', 'stance'].every((id) => E.sheet(S).some((r) => r.id === id && r.file === 'look')), 'the sheet has no rows for the face, the outfit and the stance');
  for (const list of Object.values(AP)) if (Array.isArray(list)) ok(new Set(list.map((x) => x.id)).size === list.length && list.every((x) => typeof x.name === 'string' && x.name.length > 1 && x.name.length < 40), 'an appearance list repeats an id or has a bad name');
  // a title still to be earned is refused with its reason; an earned one is taken; the preview opens them; a loaded file keeps what it holds
  const open4 = AP.titles.slice(0, 4), earnedOnly = AP.titles.slice(4);
  for (const tt of open4) ok(E.setAppearance(S, 'nameplate', 'title', tt.id).ok && !E.lockOf(tt.id), 'an open title was refused: ' + tt.name);
  for (const tt of earnedOnly) { const r = E.setAppearance(S, 'nameplate', 'title', tt.id); ok(!r.ok && /not earned yet/.test(r.why) && !!E.lockOf(tt.id) && !BADTEXT.test(r.why), `the title ${tt.name} is not earned yet but was taken, or has no reward: ` + (r.why || '')); }
  S.fighter.name = 'Sam'; E.setAppearance(S, 'nameplate', 'title', 'title_wanderer'); ok(E.fullName(S.fighter) === 'Sam, the Wanderer', 'the full name is wrong: ' + E.fullName(S.fighter)); E.setAppearance(S, 'nameplate', 'title', 'title_none'); ok(E.fullName(S.fighter) === 'Sam', 'no title still shows one');
  S.run.unlocked = ['u_brink']; ok(E.setAppearance(S, 'nameplate', 'title', 'title_unbowed').ok && !E.setAppearance(S, 'nameplate', 'title', 'title_champion').ok, 'an earned title was refused, or one not earned was taken');
  S.run.preview = true; ok(E.setAppearance(S, 'nameplate', 'title', 'title_champion').ok, 'the preview switch did not open a title'); S.run.preview = false;
  const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && E.appearanceOf(im.state.fighter).nameplate.title === 'title_champion' && !im.note, 'a loaded file lost a title it held, or was remarked on');
  const junk = JSON.parse(JSON.stringify(E.exportState(S))); junk.look.parts.face = { eyes: 'nope', brows: 7, mark: 'mark_freckles' }; junk.look.parts.outfit = 'x'; delete junk.look.parts.poses; junk.look.parts._nameplate = { title: '<b>x</b>' };
  const ji = E.importState(junk); ok(ji.ok && canon(E.appearanceOf(ji.state.fighter)) === canon(E.fitAppearance(E.appearanceOf(ji.state.fighter))) && E.appearanceOf(ji.state.fighter).face.mark === 'mark_freckles' && E.appearanceOf(ji.state.fighter).nameplate.title === 'title_none', 'a sloppy appearance broke loading, or did not fall back: ' + (ji.ok ? canon(E.appearanceOf(ji.state.fighter)) : ji.reasons));
  // an earlier file, with no face, outfit, stance or title, loads with the look its seed rolls
  const old = JSON.parse(JSON.stringify(E.exportState(E.newRun(6)))); for (const k of ['face', 'outfit', 'poses', '_nameplate']) delete old.look.parts[k]; const oi = E.importState(old); ok(oi.ok && canon(E.appearanceOf(oi.state.fighter)) === canon(E.appearanceOf(E.newRun(6).fighter)), 'an earlier file did not load with its seed\'s own face and outfit');
  // the toy's own roll: every id known, trim apart from the main colour, never a title; the same seed gives the same look, different seeds differ; rolling a new look draws from the run and keeps the title
  { const seen = new Set(); for (let seed = 1; seed <= 300; seed++) { const a = E.appearanceOf(E.newRun(seed).fighter); seen.add(canon(a)); ok(canon(a) === canon(E.fitAppearance(a)) && a.outfit.main !== a.outfit.trim && a.nameplate.title === 'title_none', `seed ${seed}: the starter's appearance is wrong`); }
    ok(seen.size > 250 && canon(E.appearanceOf(E.newRun(41).fighter)) === canon(E.appearanceOf(E.newRun(41).fighter)), 'starters\' looks repeat too much, or a seed gives two looks: ' + seen.size);
    const R1 = E.newRun(9); E.setAppearance(R1, 'nameplate', 'title', 'title_quiet'); const d0 = R1.run.draws, before = canon(E.appearanceOf(R1.fighter)); E.rerollAppearance(R1);
    ok(R1.run.draws === d0 && E.appearanceOf(R1.fighter).nameplate.title === 'title_quiet' && canon(E.appearanceOf(R1.fighter)) !== before, 'rolling a new look drew from the run\'s stream, changed nothing, or lost the title');
    { const R2 = E.newRun(9); E.setAppearance(R2, 'nameplate', 'title', 'title_quiet'); E.rerollAppearance(R2); ok(canon(E.appearanceOf(R2.fighter)) === canon(E.appearanceOf(R1.fighter)), 'the same look rolled again on the same seed gave two different looks'); const once = canon(E.appearanceOf(R2.fighter)); E.rerollAppearance(R2); ok(canon(E.appearanceOf(R2.fighter)) !== once, 'a second roll gave the same look');
      let same = 0; for (let seed = 1; seed <= 200; seed++) { const a = E.newRun(seed), b = E.newRun(seed); E.rerollAppearance(b); E.rerollAppearance(b); const ra = E.enter(a, E.reachable(a.run)[0], 'plain'), rb = E.enter(b, E.reachable(b.run)[0], 'plain'); if (ra.fight.won === rb.fight.won && canon(ra.cards.map((c) => c.key)) === canon(rb.cards.map((c) => c.key))) same++; } ok(same === 200, 'rolling a new look changed the next fight or its cards on ' + (200 - same) + ' of 200 seeds'); } checkState(R1, 'a rolled look'); }
  // titles are earned by deeds, and play by the rule earns every one
  { const A = E.newRun(9); let k = 0; while (A.run.unlocked.length < TOY.unlocks.rewards.length && k++ < 80) E.autoPlaythrough(A); for (const tt of earnedOnly) ok(E.isOpen(A.run, tt.id), `eighty playthroughs by the rule did not earn the title ${tt.name}`);
    ok(A.run.rival.beaten >= 1 && A.run.brinkWon && A.run.looks.every(Boolean), 'the deeds behind the titles did not happen'); console.log('sitting 3: every title earned by the rule after', k, 'playthroughs'); }
  // six hairstyles, each with a ladder, second shapes and six shapes; the two new ones stack
  ok(T.hair.styles.length === 6 && T.hair.styles.every((st) => st.shapes.length === 6 && st.ladder.length === 3 && st.second.length === 3 && st.motions.length === 3 && st.ladder.every((q) => st.shapes.some((x) => x.id === q.shape))), 'a hairstyle is missing its six shapes, its ladder or its second shapes');
  { const B = E.newRun(4); B.run.preview = true; ok(E.setHair(B, { picks: { style: 'hair_braid' } }).ok, 'the braid was refused'); const at = (lv) => E.hairAt(B.fighter, lv), z = { length: 0, volume: 0, curl: 0 }, lay = (lv, shape) => E.setHair(B, { form: { level: lv, shape, colour: 'same', glow: 'same', motion: 'same', tune: z } });
    lay(1, 'braid_high'); lay(2, 'braid_twin'); lay(3, 'braid_crown'); ok(at(0).draw.braid === 1 && at(0).draw.tail === 1 && at(1).draw.high === 1 && at(1).up && at(2).draw.twin === 1 && at(2).draw.high === 1 && at(3).draw.wound === 1 && at(3).draw.tail === 0 && !at(3).up && !at(3).draw.twin, 'the braid\'s shapes do not stack: high, in two, wound into a crown');
    lay(3, 'braid_single'); ok(at(3).draw.tail === 1 && !at(3).draw.twin && !at(3).draw.high && !at(3).draw.wound && !at(3).up, 'one low braid again did not undo the others');
    E.setHair(B, { picks: { style: 'hair_crop' } }); const zc = { length: 0, volume: 0, spikes: 0 }, layc = (lv, shape) => E.setHair(B, { form: { level: lv, shape, colour: 'same', glow: 'same', motion: 'same', tune: zc } });
    layc(1, 'crop_up'); layc(2, 'crop_shaved'); layc(3, 'crop_grown'); ok(at(0).draw.crop === 1 && at(1).draw.up === 1 && at(2).draw.shaved === 1 && at(2).draw.up === 1 && at(3).length === at(2).length + 2 && at(3).draw.shaved === 1 && at(3).spikes >= 1, 'the short crop\'s shapes do not stack: brushed up, shaved, grown out');
    layc(3, 'crop_flat'); ok(!at(3).draw.up && !at(3).draw.shaved && !at(3).draw.sweep, 'combed flat again did not undo the others'); checkState(B, 'the new hairstyles'); }
  // aura tints open on rewards, not by the playthrough number alone
  { const pal = (tier) => CAT.palettes.find((x) => x.tier === tier), run = (o) => Object.assign(E.newRun(1).run, o), won = (k) => Array.from({ length: k }, () => ({ boss: 'won', steps: [] })), TI = TOY.unlocks.tints;
    ok(['common', 'rare', 'exotic', 'mythic'].map((tier) => CAT.palettes.filter((x) => x.tier === tier).length).join() === '9,4,3,2' && TI.rare.bosses === 1 && TI.rare.floor === 4 && TI.exotic.bosses === 2 && TI.mythic.level === 3, 'the tints are not nine common, four rare, three exotic and two mythic, or their rewards are not Game Design\'s');
    ok(E.tintOpen(run({ playthrough: 3 }), pal('common')) && !E.tintOpen(run({ playthrough: 3 }), pal('rare')) && E.tintOpen(run({ playthrough: 4 }), pal('rare')) && E.tintOpen(run({ history: won(1) }), pal('rare')), 'the rare tints do not open with the first boss win, or from playthrough 4');
    ok(!E.tintOpen(run({ playthrough: 9, history: won(1) }), pal('exotic')) && E.tintOpen(run({ history: won(2) }), pal('exotic')) && !E.tintOpen(run({ playthrough: 9, history: won(3), level: 2 }), pal('mythic')) && E.tintOpen(run({ level: 3 }), pal('mythic')) && !E.tintOpen(run({ level: 3 }), pal('exotic')), 'the exotic tints do not open with the second boss win, or the mythic at level 3');
    ok(E.tintOpen(run({ preview: true }), pal('mythic')), 'the preview switch does not open the tints');
    const KINDS = [['shape', 'shapes'], ['behaviour', 'behaviours'], ['material', 'materials'], ['palette', 'palettes']];
    let energyCards = 0; for (let seed = 500; seed < 520; seed++) { const N = E.newRun(seed); N.run.playthrough = 3; for (let i = 0; i < 40; i++) { const cs = E.offer(N, 'temple');
        for (const c of cs) { if (c.track !== 'energy' && c.track2 !== 'energy') continue; energyCards++; if (c.glimpse) continue;      // a glimpse is the one card that reaches a tier ahead; it has its own checks
          for (const [k, list] of KINDS) { const had = new Set(E.recipeOf(N.fighter).layers.map((L) => L[k])); for (const L of E.recipeOf(c.next.fighter).layers) ok(had.has(L[k]) || E.byId(CAT[list], L[k]).tier === 'common' || N.run.glimpsed.includes(k + ':' + L[k]), `seed ${seed}: a card brought the ${k} "${L[k]}" before its tier was open`); } }
        const c = cs.find((x) => E.canTake(x)); if (c && i % 2) E.take(N, c); } }
    ok(energyCards > 200, 'too few energy cards to test the tints: ' + energyCards);
    const rows = E.unlockList(E.newRun(1)); ok(/rare aura pieces/.test(rows.find((u) => u.id === 'u_boss1').gives) && /exotic aura pieces/.test(rows.find((u) => u.id === 'u_boss2').gives) && /mythic aura pieces/.test(rows.find((u) => u.id === 'u_level3').gives), 'the unlock list does not say which reward opens which aura pieces'); }
  // Game Design's answers: a whole shelved grab is bought back at 2 and its dearest part; the automatic rule goes to meet the rival
  { const g = {}; for (const s of T.grabs.slots) g[s.id] = s.parts[s.parts.length - 1].id; const dear = Math.max(...T.grabs.slots.map((s) => s.parts[s.parts.length - 1].price)), sum = T.grabs.slots.reduce((a, s) => a + s.parts[s.parts.length - 1].price, 0);
    ok(E.shelfPrice({ track: 'grabs', kind: 'grab', grab: g }) === TOY.campaign.purse.buyBack + dear && sum > dear, 'a whole grab is not bought back at 2 and its dearest part');
    let met = 0; for (let seed = 600; seed < 610; seed++) { const N = E.newRun(seed); for (let q = 0; q < 6; q++) { const e = E.autoPlaythrough(N); if (e && e.rival) met++; } } ok(met >= 12, 'the automatic rule met the rival only ' + met + ' times in sixty playthroughs'); }
  // Legal's conditions on the drawings: no outfit colour is drawn as orange; a scar is one plain line and face paint one stripe; clothes carry no emblem
  { const hsv = (c) => { const mx = Math.max(...c), mn = Math.min(...c), sat = mx ? (mx - mn) / mx : 0; let hue = 0; if (mx > mn) { hue = mx === c[0] ? (c[1] - c[2]) / (mx - mn) : mx === c[1] ? (c[2] - c[0]) / (mx - mn) + 2 : (c[0] - c[1]) / (mx - mn) + 4; hue = (hue * 60 + 360) % 360; } return { hue, sat, val: mx / 255 }; };
    for (const col of AP.colours) { const q = hsv(col.rgb); ok(!(q.hue >= 12 && q.hue <= 48 && q.sat >= 0.5 && q.val >= 0.5), `the outfit colour ${col.name} is drawn as orange (hue ${Math.round(q.hue)}, saturation ${q.sat.toFixed(2)}, value ${q.val.toFixed(2)})`); }
    ok(!AP.colours.some((col) => /orange/i.test(col.name)) && hsv([255, 140, 0]).hue > 12 && hsv([255, 140, 0]).hue < 48, 'an outfit colour is named orange, or the test would not know orange');
    const fp = html.slice(html.indexOf('function facePaint('), html.indexOf('// The hair, painted in two passes')), line = (id) => { const i = fp.indexOf(`'${id}'`), j = fp.indexOf('\n', i); return i < 0 ? '' : fp.slice(i, j); };
    ok(fp.length > 1500 && fp.length < 9000, 'the face drawing was not found');
    for (const id of ['mark_scar_brow', 'mark_scar_cheek']) ok(line(id).split('curve(').length === 2 && !/for \(/.test(line(id)), `${id} is not drawn as one plain line`);
    ok(line('mark_paint').split('moveTo(').length === 2 && line('mark_paint').split('quadraticCurveTo(').length === 2 && !/for \(|curve\(/.test(line('mark_paint')), 'the face paint is not one stripe');
    const bp = html.slice(html.indexOf('function bodyPaint('), html.indexOf('function facePaint(')); ok(bp.length > 3000 && !/fillText|strokeText|drawImage|createPattern/.test(bp + fp), 'the body or the face draws a letter, a picture or a pattern'); }
  // the whole-look check counts every standing or grown shape of the new styles: brushed up, grows out, the braid rides high, grows longer, wound into a crown
  { const mkL = (hair) => { const ex = E.exportState(E.newRun(3)); ex.look.parts.energy.layers = [{ shape: 'shell', behaviour: 'jump', material: 'glow', palette: 'gold', seed: 3, sliders: {} }]; ex.look.parts.hair = hair; return E.importState(ex).state.fighter; };
    const gold = (style, tune, forms) => ({ picks: { style, colour: 'hc_gold', highlight: 'none', parting: 'part_none' }, tune, forms: forms || [] });
    ok(!E.lint(mkL(gold('hair_crop', { length: 0, volume: 1, spikes: 1 }))) && !E.lint(mkL(gold('hair_braid', { length: 2, volume: 1, curl: 0 }))), 'a plain gold short crop or braid under a gold flame aura is flagged, which is only two of three');
    for (const [style, tune, shape] of [['hair_crop', { length: 0, volume: 1, spikes: 1 }, 'crop_up'], ['hair_crop', { length: 0, volume: 1, spikes: 1 }, 'crop_grown'], ['hair_braid', { length: 2, volume: 1, curl: 0 }, 'braid_high'], ['hair_braid', { length: 2, volume: 1, curl: 0 }, 'braid_long'], ['hair_braid', { length: 2, volume: 1, curl: 0 }, 'braid_crown']]) {
      const f = mkL(gold(style, tune, [{ shape }])), hit = E.lint(f); ok(hit && hit.level === 1, `the whole-look check misses gold hair with "${shape}" at level 1 under a gold flame aura`); ok(E.reroll(f) === true && !E.lint(f), `the re-roll did not take "${shape}" off the look`); }
    let bad = 0; for (let seed = 3001; seed <= 5000; seed++) if (E.lint(E.newRun(seed).fighter)) bad++; ok(bad === 0, bad + ' random starters in 2000 more land on the look with six hairstyles'); }
  // the aura's own figure follows the stance, and no stance puts an elbow or a hand out of reach
  ok(/uniform vec4 uArmL, uArmR, uBody; uniform float uHip;/.test(html) && /function setArms\(u\)/.test(html) && /function facePaint\(/.test(html), 'the aura\'s own figure does not follow the stance, or the face is not drawn');
  for (const st of AP.stances) ok(st.arms.length === 2 && st.arms.every((a) => a.length === 4 && a.every((x) => Number.isFinite(x) && Math.abs(x) < 0.45)), st.id + ': a stance has a hand or an elbow out of reach'); }
// 22. Sitting 6: kinds of opponent, an ending that counts, and the fight told in beats; Game Design's two changes; the review's points
{ const CP = TOY.campaign, KD = CP.kinds, B = E.BUILD, FIN = { finisherEnergy: 'energy', finisherMelee: 'melee' }, ENDS = TOY.endings.map((e) => e.id), MID = B.filter((x) => !FIN[x]);
  const ENDK = ['end', 'endThrough', 'endBraced'], low = (s) => s.charAt(0).toLowerCase() + s.slice(1), ENDSAY = {}; for (const e of TOY.endings) ENDSAY[e.id] = (e.id === 'plain' ? '' : 'your ') + low(e.name);
  const HOLDS = T.grabs.slots.find((s) => s.id === 'hold').parts, G = T.style.groups, nm = (list, id) => (list.find((x) => x.id === id) || {}).name;
  const partName = (tid, ids) => (tid === 'style' ? `${(G[1].items.find((x) => x.id === ids[0]) || {}).one} ${low(nm(G[0].items, ids[1]) || '?')}` : tid === 'grabs' ? (ids.length ? low(nm(HOLDS, ids[0]) || '?') : 'grab') : tid === 'special' ? low(nm(T.special.bases, ids[0]) || '?') : low(nm(T[tid].frames, ids[0]) || '?'));
  const fnv = (s) => { let h = 2166136261; for (const ch of s) h = Math.imul(h ^ ch.charCodeAt(0), 16777619) >>> 0; return h; }, bare = (m) => canon(m.cols.map((col) => col.map((nd) => Object.assign({}, nd, { kind: undefined, district: undefined }, nd.type === 'fight' && nd.col > 0 && !nd.rival ? { name: undefined } : {}))));      // a route without its kinds, its districts and its middle fights' names, which follow from the districts
  // the list: six kinds, every build track worth more against one kind and less against another, and the weights the page's words state
  ok(KD.list.length === 6 && new Set(KD.list.map((k) => k.id)).size === 6 && KD.list.every((k) => /^kind_[a-z]+$/.test(k.id) && k.name && k.line && B.includes(k.soft) && B.includes(k.hard) && k.soft !== k.hard), 'the list of kinds is broken');
  ok(B.every((tid) => KD.list.filter((k) => k.soft === tid).length === 1 && KD.list.filter((k) => k.hard === tid).length === 1), 'a build track is not worth more against exactly one kind and less against exactly one');
  ok(KD.softBy === 0.5 && KD.hardBy === 0.5 && KD.boss.softBy === 0.25 && KD.boss.hardBy === 0.25, 'the weights are no longer a half, and a quarter against the boss (Game Design), so the words on the page are untrue');
  for (const k of KD.list) { const w = E.kindWords(k), wb = E.kindWords(k, true);
    ok(/Worth half again against it: .*Worth half: /.test(w) && /Worth a quarter more against it: .*Worth a quarter less: /.test(wb) && !/half/.test(wb) && !BADTEXT.test(wb), k.id + ': its words do not state the weights: ' + w + ' / ' + wb);
    ok(!BADTEXT.test(w) && w.includes(T[k.soft].name.toLowerCase()) && w.includes(T[k.hard].name.toLowerCase()) && (w.match(/only if you end the fight with it/g) || []).length === [k.soft, k.hard].filter((x) => FIN[x]).length, k.id + ': its words are broken: ' + w); }
  // a seed's first route, stream and first Dojo cards are what they were before kinds existed, and so is a route drawn at playthroughs 2 and 3: fingerprints retaken from the seventh sitting's build, with kinds, districts and the middle fights' names set aside
  { const PINS = [3778208640, 1067114528, 1633582294, 16129879, 2254233352, 4100639711, 1755902701, 202049401, 3534949602, 2825782250, 1713432597, 3599175697];      // taken from the seventh sitting's build
    PINS.forEach((pin, i) => { const S = E.newRun(i + 1); ok(fnv(bare(S.run.map) + '|' + S.run.rng + '|' + S.run.draws + '|' + canon(E.offer(S, 'dojo').map((c) => c.key))) === pin, `seed ${i + 1}: the route, the run's stream or the first Dojo cards are not what they were before kinds`); });
    const PINS2 = [2105933999, 4095540789, 3729994909, 3899887734, 1801708902, 1698349659, 1537230542, 3053785288, 1233916001, 467849261, 3612406910, 592335778, 1355987411, 930580755, 81795791, 1121434327]; let i = 0;
    for (let seed = 1; seed <= 8; seed++) for (const pt of [2, 3]) { const r = E.newRun(seed).run; r.playthrough = pt; const m = E.newMap(r); ok(fnv(bare(m) + '|' + r.rng + '|' + r.draws) === PINS2[i++], `seed ${seed}: a route drawn at playthrough ${pt}, or the stream after it, is not what it was before kinds`); } }
  // where kinds sit, what they do to the chance, the roll, and the tale of every fight, over the rule's play
  let fights = 0, kinded = 0, seen = new Set(), tales = 0, moved = 0, maps = 0, lostThrough = 0, both = 0, rivalLive = 0, hardEnd = 0;
  const pOf = (S, nd, end) => { const k = KD.list.find((x) => x.id === nd.kind), on = (tid) => !FIN[tid] || FIN[tid] === end, rw = nd.rival ? E.rivalWords(S) : null;
    const by = nd.type === 'boss' ? KD.boss : KD, sw = k ? (on(k.soft) ? by.softBy * E.costOf(S.fighter, k.soft) : 0) - (on(k.hard) ? by.hardBy * E.costOf(S.fighter, k.hard) : 0) : 0;
    return Math.min(CP.pMax, Math.max(nd.rival ? CP.rival.pMin : CP.pMin, 0.5 + (E.strengthOf(S) + sw - nd.foe - CP.rival.bite * (rw ? rw.live : 0)) / CP.spread)); };
  for (let seed = 1; seed <= 30; seed++) { const S = E.newRun(seed * 13 + 5);
    for (let guard = 0; S.run.history.length < 6 && guard < 80; guard++) {
      const m = S.run.map, flat = m.cols.flat();
      if (m.col < 0) { ok(!flat[0].kind, `seed ${seed}: the first mission has a kind`); ok(flat.every((nd) => (nd.type === 'boss' || (nd.type === 'fight' && nd.col > 0 && !nd.rival)) === !!E.kindOf(nd)), `seed ${seed}: a kind sits where it should not, or is missing`); ok(flat.filter((nd) => nd.rival).every((nd) => !nd.kind), `seed ${seed}: the rival has a kind`);
        ok(new Set(flat.filter((nd) => nd.kind && nd.type === 'fight').map((nd) => nd.kind)).size >= 2, `seed ${seed}: the middle fights of a playthrough's map offer one kind only (Game Design: at least two, the boss not counted)`); maps++;
        // the boss's kind comes from the seed and the playthrough alone: a run set to this playthrough by hand, with another fighter and another route, has the same boss
        const r2 = E.newRun(S.run.seed).run; r2.playthrough = S.run.playthrough; ok(E.newMap(r2).cols[4][0].kind === flat[flat.length - 1].kind, `seed ${seed}: the boss's kind depends on the route or the play before it`);
        ok(/This time it is .*Worth a quarter more against it/.test(E.nodeWords(S.run, flat[flat.length - 1].id, S.fighter, 'plain')), `seed ${seed}: the boss's words do not state its milder weights`); }
      const r0 = S.run.rng, d0 = S.run.draws, noted = {};
      for (const nd of flat) if (nd.type === 'fight' || nd.type === 'boss') { noted[nd.id] = {};
        const k = E.kindOf(nd), ahead = nd.col > m.col;
        for (const end of ENDS) { const ch = E.chanceAt(S, nd.id, end); noted[nd.id][end] = ch; ok(Math.abs(ch.p - pOf(S, nd, end)) < 1e-9 && ch.odds === Math.round(ch.p * 100), `seed ${seed}: the chance at ${nd.id} ending ${end} is not the stated sum`);
          E.tellFight(S, nd, end, true, false, []); E.tellFight(S, nd, end, false, false, []);      // telling a fight draws nothing
          const words = E.nodeWords(S.run, nd.id, S.fighter, end);
          ok(!BADTEXT.test(words) && (!k || words.includes(k.name.slice(4))), `seed ${seed}: the words for ${nd.id} are broken: ${words}`);
          ok(ahead ? words.includes(`Your chance now: ${ch.odds} in 100`) && (!(k && (FIN[k.soft] || FIN[k.hard])) || words.endsWith(', ending with ' + ENDSAY[end])) : !/Your chance now/.test(words), `seed ${seed}: the words for ${nd.id} give the wrong chance or ending, or a chance for a fight no longer ahead: ${words}`); }
        const plain = noted[nd.id].plain.p;
        if (k) { for (const tid of [k.soft, k.hard]) if (FIN[tid]) { const other = FIN[tid] === 'energy' ? 'melee' : 'energy'; if (!FIN[tid === k.soft ? k.hard : k.soft]) ok(Math.abs(noted[nd.id][other].p - plain) < 1e-9, `seed ${seed}: a finisher's side counted without that ending`); }
          if (FIN[k.soft] && FIN[k.hard]) ok(E.kindSwing(S.fighter, nd, 'plain').sum === 0, `seed ${seed}: a plain last hit is not neutral against ${k.id}`);
          if (E.kindSwing(S.fighter, nd, FIN[k.soft] || 'plain').sum !== 0) moved++; } }
      ok(S.run.rng === r0 && S.run.draws === d0, `seed ${seed}: looking at a chance, a place's words or a tale moved the run's stream`);
      const before = JSON.parse(JSON.stringify(S.fighter)), liveTracks = E.rivalWords(S).counters.filter((c) => c.live).map((c) => c.track), r = E.autoStep(S), st = r.step; if (st.result === 'visited') continue;
      fights++; const nd = { kind: st.kind, type: st.type, col: st.col }, k = E.kindOf(nd), tale = st.tale || [], words = E.taleWords(st), won = st.result === 'won', last = tale[tale.length - 1] || [];
      if (k) { kinded++; seen.add(k.id); }
      // the fight was rolled at the chance the map showed for the ending it was fought with: the rule draws its ending, then the fight draws its roll
      { const nt = noted[st.id][st.ending], me = { rng: r0, draws: d0 }; E.draw(me); ok(st.odds === nt.odds && (E.draw(me) < nt.p) === won, `seed ${seed}: ${st.id} was not rolled at the chance shown (${nt.odds}), or its step says another (${st.odds})`); }
      ok(tale.length >= 2 && tale.length <= 4 && tale.every((b) => b.length <= 4), `seed ${seed}: a fight's tale is missing or misshapen: ${JSON.stringify(tale)}`); tales += tale.length;
      ok(words.length === tale.length && words.every((w) => w && !BADTEXT.test(w) && !/  |your \.|your ,/.test(w)), `seed ${seed}: a tale's words are broken: ${words.join(' | ')}`);
      ok(won ? ENDK.includes(last[0]) && last[1] === st.ending : last[0] === 'fell', `seed ${seed}: a tale does not end as the fight did`);
      ok(tale.filter((b) => b[0] === 'brink').length === (st.brink ? 1 : 0) && tale.filter((b) => ENDK.includes(b[0]) || b[0] === 'fell').length === 1, `seed ${seed}: the brink or the ending is told wrongly`);
      ok(tale.every((b) => (b[0] !== 'landed' || won) && (b[0] !== 'short' || !won)), `seed ${seed}: a won fight says a part was not enough, or a lost one that it landed clean`);
      const sideOf = (b) => (b[0] === 'through' ? k && k.soft : b[0] === 'stopped' ? k && k.hard : null);
      ok(tale.filter((b) => b[0] === 'through' || b[0] === 'stopped').every((b) => sideOf(b) === b[1] && E.costOf(before, b[1]) > 0 && (!FIN[b[1]] || (!won && FIN[b[1]] === st.ending))), `seed ${seed}: a beat says a track got through or was shrugged off that is not the kind's, or a finisher that was not the ending`);
      ok(tale.filter((b) => b[0] === 'traded').length === (k ? 0 : 1), `seed ${seed}: blows are traded against a kind, or not in a plain fight`);
      if (k && won) ok((last[0] === 'endThrough') === (FIN[k.soft] === st.ending && E.costOf(before, k.soft) > 0) && (last[0] === 'endBraced') === (FIN[k.hard] === st.ending && E.costOf(before, k.hard) > 0), `seed ${seed}: the ending's words do not fit the kind: ${last[0]} against ${k.id} ending ${st.ending}`);
      if (k && !won && FIN[k.hard] === st.ending && E.costOf(before, k.hard) > 0) { hardEnd++; ok(tale.some((b) => b[0] === 'stopped' && b[1] === k.hard), `seed ${seed}: a fight lost on the finisher the kind shrugs off does not say so`); }
      { const ti = tale.findIndex((b) => b[0] === 'through'), si = tale.findIndex((b) => b[0] === 'stopped' && !FIN[b[1]]); if (ti >= 0 && si >= 0) { both++; const sw = E.kindSwing(before, nd, st.ending); ok((ti < si) === (sw.soft >= sw.hard), `seed ${seed}: the kind's two sides are not told the bigger first`); } }
      // the parts a beat names are the fighter's own, as they stood in the fight, and the words say them
      tale.forEach((b, i) => { if (!B.includes(b[1])) return; const pk = before.build.picks, ids = b.slice(2);
        ok(b[1] === 'style' ? ids.length === 2 && E.styleBlows(pk.style, 5).some((x) => x.path === ids[0] && x.limb === ids[1]) : b[1] === 'grabs' ? pk.grabs.some((g) => g.hold === ids[0]) : b[1] === 'special' ? pk.special.base === ids[0] : pk[b[1]].frame === ids[0], `seed ${seed}: a beat names a part the fighter did not have: ${JSON.stringify(b)}`);
        ok(words[i].includes(partName(b[1], ids)), `seed ${seed}: a beat's words do not say its part: ${JSON.stringify(b)} said as "${words[i]}"`); });
      if (ENDK.includes(last[0]) && st.ending !== 'plain') { const ft = st.ending === 'energy' ? 'finisherEnergy' : 'finisherMelee'; ok(last[2] === before.build.picks[ft].frame && words[words.length - 1].includes(ENDSAY[st.ending] + ', the ' + partName(ft, [last[2]])), `seed ${seed}: the ending names another finisher`); }
      if (ENDK.includes(last[0]) && st.ending === 'plain') ok(words[words.length - 1] === 'You ended it with ' + ENDSAY.plain, `seed ${seed}: a plain ending is said wrongly`);
      // a lost fight never says the opponent had no answer; and the rival's tale does not praise a track it had a live answer to
      if (!won) { if (tale.some((b) => b[0] === 'through')) lostThrough++; ok(words.every((w) => !/has no answer/.test(w)), `seed ${seed}: a lost fight says the opponent had no answer`); }
      if (st.rival && liveTracks.length) { rivalLive++; ok(tale.every((b) => b[0] !== 'landed' || !liveTracks.includes(b[1])), `seed ${seed}: the rival's tale praises a track it had an answer to`); }
      const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && canon(im.state.run) === canon(S.run), `seed ${seed}: a save and load lost a fight's kind or tale`);
    } }
  ok(fights > 300 && kinded > 150 && seen.size === 6 && moved > 100 && maps >= 180 && lostThrough > 10 && both > 30 && rivalLive > 5, `sitting 6: too little was seen: ${fights} fights, ${kinded} against a kind, ${seen.size} kinds, ${moved} chances moved, ${maps} maps, ${lostThrough} lost with a side through, ${both} with both sides, ${rivalLive} rival fights with a live answer, ${hardEnd} lost on the shrugged-off finisher`);
  // the same fight, entered twice from a saved state, tells the same tale; and the ending the player chose is the one told
  for (let seed = 1; seed <= 20; seed++) for (const end of ENDS) { const S = E.newRun(seed), id = S.run.map.cols[0][0].id, snap = JSON.stringify(E.exportState(S));
    const a = E.enter(S, id, end), S2 = E.importState(JSON.parse(snap)).state, b = E.enter(S2, id, end);
    ok(canon(a.fight.tale) === canon(b.fight.tale) && a.fight.text === b.fight.text && S.run.map.steps[0].ending === end && !BADTEXT.test(a.fight.text), `seed ${seed}: a fight entered twice is told differently, or its words are broken`); }
  // a save made with the boss's note open steps back to before the fight, the feat and what it unlocked included; fought again under another ending, it is the same roll at that ending's chance
  { let handed = 0, bossSaid = 0;
    for (let seed = 1; seed <= 40; seed++) { const S = E.newRun(seed * 3 + 2); for (let g = 0; g < 60 && S.run.history.length < 1 + (seed % 3); g++) E.autoStep(S);
      const boss = S.run.map.cols[4][0]; for (let g = 0; g < 8 && !E.reachable(S.run).includes(boss.id); g++) E.autoStep(S); if (!E.reachable(S.run).includes(boss.id)) continue;
      const k = E.kindOf(boss), pre = JSON.stringify(E.exportState(S)), was = canon([S.run.feat, S.run.bossWon, S.run.brinkWon, S.run.unlocked, S.run.coins]);
      for (const end of ENDS) { const Z = E.importState(JSON.parse(pre)).state, me = { rng: Z.run.rng, draws: Z.run.draws }, ch = E.chanceAt(Z, boss.id, end), r = E.enter(Z, boss.id, end);
        ok(r.fight.won === (E.draw(me) < ch.p), `seed ${seed}: the boss ending ${end} was not rolled at its own chance`);
        if (k) { bossSaid++; ok(r.fight.text.startsWith(`${CP.boss}, this time ${low(k.name)}: your chance was ${ch.odds} in 100. `) && !/against/.test(r.fight.text.split(':')[0]), `seed ${seed}: the boss's fight is not said as "this time": ${r.fight.text}`); }
        const back = E.importState(JSON.parse(JSON.stringify(E.exportState(Z)))); ok(back.ok, `seed ${seed}: a save with the boss's note open was refused`);
        if (back.ok) { const R = back.state.run; ok(canon([R.feat, R.bossWon, R.brinkWon, R.unlocked, R.coins]) === was && R.map.steps.every((s) => s.closed) && E.reachable(R).includes(boss.id), `seed ${seed}: a save with the boss's note open (${end}, ${r.fight.won ? 'won' : 'lost'}) does not step back to before the fight`); if (r.fight.won) handed++; } }
    }
    ok(handed > 15 && bossSaid > 60, `the step back was barely tried: ${handed} won fights handed back, ${bossSaid} boss fights said`); }
  // a file's kinds and tales: a kind only where a kind can be, a tale kept whole or not at all, nothing unknown said, names from the toy's own lists
  { const S = E.newRun(77), has = (want) => S.run.history.some((e) => e.steps.some((s) => s.result === want && s.col > 0 && !s.brink && s.tale && s.tale.length >= 3)); for (let i = 0; i < 3 || (i < 30 && !(has('won') && has('lost'))); i++) E.autoPlaythrough(S); for (let g = 0; g < 30 && !S.run.map.steps.some((s) => s.kind); g++) { const ids = E.reachable(S.run), id = ids.find((x) => E.nodeOf(S.run, x).type === 'fight' && E.kindOf(E.nodeOf(S.run, x))) || ids[0]; E.enter(S, id, 'plain'); E.finish(S, null); }      // walk to a fight against a kind and stand past it
    const good = JSON.stringify(E.exportState(S)), load = (edit) => { const ex = JSON.parse(good); edit(ex); return E.importState(ex); };
    let at = null; const fought = (ex) => ex.toy.history[at[0]].steps[at[1]], hOf = (im) => im.state.run.history[at[0]].steps[at[1]];
    const find = (want) => { const hs = JSON.parse(good).toy.history; for (let i = 0; i < hs.length; i++) for (let j = 0; j < hs[i].steps.length; j++) { const s = hs[i].steps[j]; if (s.result === want && s.col > 0 && !s.brink && s.tale && s.tale.length >= 3) return [i, j]; } return null; };
    { const im = load((ex) => { ex.toy.map.cols[0][0].kind = 'kind_shell'; const rv = ex.toy.map.cols.flat().find((x) => x.rival); if (rv) rv.kind = 'kind_slip'; ex.toy.map.cols[4][0].kind = 'kind_nobody'; });
      ok(im.ok && !im.state.run.map.cols[0][0].kind && im.state.run.map.cols.flat().filter((x) => x.rival).every((x) => !x.kind) && !im.state.run.map.cols[4][0].kind, 'a kind was read onto the first mission or the rival, or an unknown kind was kept');
      ok(im.ok && !/before opponents/.test(im.note), 'a file of this build with one kind missing is called an earlier file'); }
    for (const WANT of ['won', 'lost']) { at = find(WANT); ok(!!at, 'no ' + WANT + ' fight in the file to try odd tales on'); if (!at) continue;
    const real = fought(JSON.parse(good)), wonStep = WANT === 'won';
    const BAD = [
      ['a beat of five entries', (t) => t.map((b, i) => (i ? b : b.concat(['hold_clinch', 'hold_clinch', 'hold_clinch']).slice(0, 5)))],
      ['an id from another list', (t) => [[t[0][0], 'grabs', 'kind_shell']].concat(t.slice(1))],
      ['a beat with no track', (t) => [['through', '']].concat(t.slice(1))],
      ['a beat that is not a list', (t) => ['nope'].concat(t.slice(1))],
      ['a number for a word', (t) => [[7, 'style', 'line', 'hand']].concat(t.slice(1))],
      ['markup for an id', (t) => [['landed', 'special', '<script>']].concat(t.slice(1))],
      ['an unknown word', (t) => [['shout', 'grabs']].concat(t.slice(1))],
      ['the wrong closing', (t) => t.slice(0, -1).concat([wonStep ? ['fell', ''] : real.ending === 'plain' ? ['end', 'plain'] : ['end', real.ending, T[real.ending === 'energy' ? 'finisherEnergy' : 'finisherMelee'].frames[0].id]])],
      ['two closings', (t) => t.slice(0, -1).concat([t[t.length - 1], t[t.length - 1]]).slice(-4)],
      ['no closing', (t) => t.slice(0, -1).concat([['traded', 'style', 'line', 'hand'], ['traded', 'style', 'line', 'hand']]).slice(0, 4)],
      ['a result the beats deny', (t) => [[wonStep ? 'short' : 'landed', 'special', 'special_spark_mine']].concat(t.slice(-1))],
      ['five beats', (t) => [t[0], t[0], t[0], t[0]].concat(t.slice(-1))],
      ['one beat', (t) => t.slice(-1)],
      ['a finisher ending with no finisher named', (t) => (wonStep ? t.slice(0, -1).concat([['end', 'energy']]) : [['stopped', 'finisherEnergy']].concat(t.slice(-1)))],
    ];
    for (const [name, edit] of BAD) { const im = load((ex) => { const h = fought(ex); if (name === 'a finisher ending with no finisher named' && wonStep) h.ending = 'energy'; h.tale = edit(real.tale.map((b) => b.slice())); });
      ok(im.ok && !hOf(im).tale, `a file's tale with ${name} was kept: ${im.ok ? JSON.stringify(hOf(im).tale) : 'refused'}`); }
    { const im = load((ex) => { const h = fought(ex); h.brink = false; h.tale = h.tale.filter((b) => b[0] !== 'brink'); h.tale.splice(h.tale.length - 1, 0, ['brink', '']); h.tale = h.tale.slice(-4); }); ok(im.ok && !hOf(im).tale, 'a file\'s tale tells a brink its fight did not have'); }
    { const im = load(() => {}); ok(im.ok && canon(hOf(im).tale) === canon(real.tale) && hOf(im).kind === real.kind, 'the toy\'s own tale or kind is not kept by a load'); }
    }
    { const im = load((ex) => { const h = fought(ex); h.kind = '<b>x</b>'; const first = ex.toy.history[0].steps[0]; first.kind = 'kind_shell'; const v = ex.toy.history[0].steps.find((s) => s.result === 'visited'); if (v) { v.kind = 'kind_slip'; v.tale = fought(JSON.parse(good)).tale; } const rv = ex.toy.history.flatMap((e) => e.steps).find((s) => s.rival); if (rv) rv.kind = 'kind_anvil'; });
      const all = im.ok ? im.state.run.history.flatMap((e) => e.steps) : [];
      ok(im.ok && !hOf(im).kind && !im.state.run.history[0].steps[0].kind && all.filter((s) => s.result === 'visited').every((s) => !s.kind && !s.tale) && all.filter((s) => s.rival).every((s) => !s.kind), 'a step in a file keeps a kind it could not have had: an unknown one, or one on the first mission, a place or the rival'); }
    { const im = load((ex) => { const s = ex.toy.map.steps.find((x) => x.kind); if (s) s.kind = KD.list.find((k) => k.id !== s.kind).id; });
      ok(im.ok && im.state.run.map.steps.every((s) => (s.kind || null) === (im.state.run.map.cols.flat().find((x) => x.id === s.id).kind || null) || s.result === 'visited') && im.state.run.map.steps.some((s) => s.kind), 'a step on the route says another kind than its place holds'); }
    { const im = load((ex) => { for (const nd of ex.toy.map.cols.flat()) if (nd.name) nd.name = 'ANY WORDS A FILE CARES TO PUT'; for (const e of ex.toy.history) for (const s of e.steps) s.name = '<i>words</i>'; });
      const names = im.ok ? im.state.run.map.cols.flat().map((x) => x.name).filter(Boolean).concat(im.state.run.history.flatMap((e) => e.steps.map((s) => s.name))) : ['refused'];
      const own = [CP.first, CP.boss, CP.rival.name, 'A fight'].concat(CP.fights, TOY.venues.map((v) => v.name)); ok(im.ok && names.every((x) => own.includes(x)), 'a file\'s own words are kept as a place\'s name: ' + names.filter((x) => !own.includes(x)).slice(0, 2).join(' | ')); }
    { const im = load((ex) => { ex.toy.map.cols[0][0].type = 'dojo'; }); ok(im.ok && /route could not be read/.test(im.note) && im.state.run.map.cols[0][0].type === 'fight', 'a route whose first place is not a fight was kept'); } }
  // a file from before kinds: its route is as it was and is fought by the old sum, a note says so, and kinds turn up from the next playthrough
  { const S = E.newRun(41); E.autoPlaythrough(S); E.autoStep(S); const ex = JSON.parse(JSON.stringify(E.exportState(S)));
    for (const nd of ex.toy.map.cols.flat()) delete nd.kind; for (const s of ex.toy.map.steps) { delete s.kind; delete s.tale; } for (const e of ex.toy.history) for (const s of e.steps) { delete s.kind; delete s.tale; }
    const im = E.importState(ex); ok(im.ok && /before opponents came in kinds/.test(im.note), 'a file from before kinds loads without its note');
    if (im.ok) { const Z = im.state; ok(Z.run.map.cols.flat().every((nd) => !nd.kind), 'a file from before kinds was given kinds on the route it had');
      for (const nd of Z.run.map.cols.flat()) if (nd.type === 'fight' || nd.type === 'boss') ok(Math.abs(E.chanceAt(Z, nd.id, 'energy').p - pOf(Z, Object.assign({}, nd, { kind: undefined }), 'plain')) < 1e-9, 'a fight without a kind is not settled by the plain sum');
      E.autoPlaythrough(Z); ok(E.kindOf(Z.run.map.cols[4][0]) && !/before opponents/.test(E.importState(JSON.parse(JSON.stringify(E.exportState(Z)))).note), 'kinds do not turn up on the next playthrough of an earlier file'); }
    const now = E.importState(JSON.parse(JSON.stringify(E.exportState(E.newRun(41))))); ok(now.ok && !/before opponents/.test(now.note), 'the toy\'s own file is taken for an earlier one'); }
  // the page. These rows read the page's source: they hold that the pieces are there and wired, not how they behave; the browser run in the README is what saw them work
  ok(html.includes("E.nodeWords(S.run, nd.id, S.fighter, ending)") && html.includes("E.chanceAt(S, nd.id, ending).odds") && html.includes("const kd = E.kindOf(nd);"), 'the map no longer shows a fight\'s kind and chance');
  ok(html.includes("onclick: () => { ending = e.id; renderEnding(); renderMap(); }") && html.includes("end: (id) => { ending = id; renderEnding(); renderMap(); }"), 'choosing an ending no longer redraws the chances on the map');
  ok(html.includes("watching ? 'Stop watching' : 'Watch it'") && /function taleSegs\(f, step\)/.test(html) && html.includes("const paneNow = () => (watching ? 'play' : cards ? 'fighter' : tab);"), 'a fight can no longer be watched');
  ok(html.includes("if (watching && (!pending || !pending.fight)) { watching = false; play = null; }") && html.includes("function stopWatching() { watching = false; play = null;") && html.includes("tab = b.dataset.tab; if (watching) stopWatching(); render();") && html.includes("play = null; if (watching) stopWatching();"), 'watching can outlive its fight, hold the tabs, or leave its playback behind');
  ok(html.includes("snap = -1; hover = -1; watching = true;") && html.includes("startPlay(pending.name, taleSegs(S.fighter, step), step.district);"), 'a watched fight may be played on another fighter than the one who fought');
  ok(/#mapNote, #arenaCap \{ pointer-events:none;/.test(html) && html.includes("#mapNote.top { bottom:auto; top:26px; } #arenaCap.top { bottom:auto; top:8px; }") && html.includes("$('mapNote').className = col.length > 1 && nd.row === 2 ? 'top' : '';"), 'the note under the map can cover the place being pointed at');
  ok(html.includes('<li><b>Opponents:</b>') && html.includes("E.taleWords(s).join('. ')") && html.includes("toast((r.note ? r.note + '.' : 'Loaded.')"), 'the how-to or the playthrough table no longer tells of kinds and tales, or a load\'s note runs into the next sentence');
  // Legal, RL-360: the floating cloud is never stood on, ridden or flown on, and never called a nimbus. A row on words only: it reads the listed wordings, not the drawing
  { const ON = '(?:rid(?:e|es|ing|den)|rode|st(?:and|ands|anding|ood) on|fl(?:y|ies|ying|ew|own) on|s(?:it|its|itting|at) on|mount(?:s|ed|ing)?|carried by|travel(?:s|led|ling)? on)';
    const bad = (s) => /nimbus/i.test(s) || new RegExp(ON + '[^.<"]{0,40}cloud|cloud[^.<"]{0,40}(?:to ride|to stand on|to fly on|to sit on|is ridden|is stood on)', 'i').test(s);
    ok(!bad(html), 'the cloud is ridden, stood on or flown on, or called a nimbus (Legal, RL-360)');
    ok(['your fighter rode the cloud', 'stood on the cloud', 'was flying on the cloud', 'flew on the cloud', 'mount the cloud', 'a Nimbus', 'a cloud to ride', 'sat on a small cloud'].every(bad) && !bad('a small golden cloud that floats above their head and gently rains'), 'the row for the cloud does not catch the wordings it is meant to'); }
  console.log(`sitting 6: ${fights} fights by the rule, ${kinded} against a kind, ${tales} beats told, ${moved} chances a kind moved, ${maps} maps`); }
// 23. Sitting 7: districts. Every place sits in one of the game's biomes; a district changes no chance; a won fight's signature leaves its mark by ground and by aim
{ const CP = TOY.campaign, DL = CP.districts.list, ENDS = TOY.endings.map((e) => e.id), SIG = T.signature, low = (s) => s.charAt(0).toLowerCase() + s.slice(1);
  const depthBy = (f) => { const s = f.build.picks.signature; return s.frame === 'sig_ground_vent' ? 'cut' : s.parts.path.v === 'path_ground' ? 'cut' : s.parts.path.v === 'path_up' ? 'over' : 'graze'; };
  const dOf = (id) => DL.find((d) => d.id === id), byName = (name) => DL.find((d) => d.fights.includes(name));
  // the list: seven districts, each fight's name in exactly one of them, every word a district needs
  ok(DL.length === 7 && new Set(DL.map((d) => d.id)).size === 7 && DL.every((d) => /^[a-z_]+$/.test(d.id) && /^the [a-z]+$/.test(d.name) && d.where.endsWith(d.name) && d.scorch && (d.id === 'ocean') === (d.scorch !== 'a scorch') && !/closes again/.test(d.cut) && /^[A-Z]+( [A-Z]+)?$/.test(d.variant) && d.cut && !/[.]$/.test(d.cut) && Array.isArray(d.fights) && d.fights.length), 'the list of districts is broken');
  ok(CP.fights.every((nm) => DL.filter((d) => d.fights.includes(nm)).length === 1) && DL.every((d) => d.fights.every((nm) => CP.fights.includes(nm))), 'a fight\'s name is in no district, in two, or a district names a fight the toy does not have');
  ok(!/[.]json|docs\/|data\/|[A-Za-z]:[\\/]/.test(JSON.stringify(CP.districts)), 'the districts name a file or a folder: the page goes to friends');
  // against the game's own data: each district is one of the game's biomes, and its variant is the game's own name for a signature there
  { const here = [new URL('../../', import.meta.url), pathToFileURL(process.cwd() + '/')].find((u) => existsSync(new URL('data/combat/sigvariants.json', u)));
    ok(!!here, 'the game\'s signature variants were not found: run this check inside the repo');
    if (here) { const V = JSON.parse(readFileSync(new URL('data/combat/sigvariants.json', here), 'utf8')).variants;
      for (const d of DL) ok(V[d.id] && V[d.id].name === d.variant, `${d.id}: the game's name for a signature there is ${V[d.id] ? V[d.id].name : 'missing'}, the toy says ${d.variant}`); } }
  // the three depths: by the kind of signature and where it is aimed, on fighters made for it
  { const S = E.newRun(5), f = S.fighter, sg = f.build.picks.signature, want = [];
    for (const fr of SIG.frames) for (const pv of SIG.parts.find((p) => p.id === 'path').values) { sg.frame = fr.id; sg.parts.path.v = pv.id; const depth = E.depthOf(f); want.push(depth);
      ok(depth === (fr.id === 'sig_ground_vent' || pv.id === 'path_ground' ? 'cut' : pv.id === 'path_up' ? 'over' : 'graze'), `${fr.id} ${pv.id}: the depth is ${depth}`);
      for (const d of DL) { const w = E.groundWords(f, d.id); ok(!BADTEXT.test(w) && w === (depth === 'cut' ? `Over ${d.name} this leaves ${d.variant}: ${d.cut}` : depth === 'graze' ? `Over ${d.name} this leaves ${d.scorch}: it runs level` : `Over ${d.name} this leaves no mark: it is angled up`), `the Moves tab's words for ${fr.id} ${pv.id} over ${d.id} are wrong: ${w}`); } }
    ok(['cut', 'graze', 'over'].every((x) => want.includes(x)), 'a depth is never reached'); }
  // over the rule's play: where districts sit, that they change nothing, and the mark every won fight leaves
  let nodes = 0, fights = 0, marks = { cut: 0, graze: 0, over: 0 }, said = 0, seenAll = new Set(), ruleSoft = 0, rulePlain = 0, ruleOwn = 0; const FIN = { finisherEnergy: 'energy', finisherMelee: 'melee' };
  const halls = new Set(), drawn = new Set(); let sameDraws = 0;
  for (let seed = 1; seed <= 30; seed++) { const S = E.newRun(seed * 11 + 3), hallBy = {};
    for (let guard = 0; S.run.history.length < 6 && guard < 80; guard++) {
      const m = S.run.map, flat = m.cols.flat(), r0 = S.run.rng, d0 = S.run.draws;
      if (m.col < 0) for (const nd of flat) { nodes++; const d = E.districtOf(nd); seenAll.add(nd.district);
        ok(!!d, `seed ${seed}: ${nd.id} has no district`);
        const bn = nd.type === 'fight' && !nd.rival ? byName(nd.name) : null; ok(!bn || bn.id === nd.district, `seed ${seed}: ${nd.name} is not in the district its name says`);
        const ven = TOY.venues.find((v) => v.id === nd.type), w = E.nodeWords(S.run, nd.id, S.fighter, 'plain'), head = (ven ? `${ven.name} (${ven.place})` : nd.name) + `, ${d ? d.where : '?'}${nd.type === 'boss' ? ', its home ground' : ''}: `;
        ok(!BADTEXT.test(w) && w.startsWith(head) && w.split(d ? d.where : '?').length === 2 && !/\bIt is (in|on|over) the\b/.test(w), `seed ${seed}: the words for ${nd.id} do not say its district once, beside its name: ${w}`);
        if (ven) { ok(nd.district !== 'ocean' && flat.filter((x) => x.type === nd.type).every((x) => x.district === nd.district), `seed ${seed}: ${ven.name} is over the ocean, or in two districts on one map`); halls.add(nd.district); (hallBy[nd.type] = hallBy[nd.type] || new Set()).add(nd.district); } else if (!bn) drawn.add(nd.district);
        if (nd.type === 'fight' || nd.type === 'boss') { const keep = nd.district, was = ENDS.map((e) => E.chanceAt(S, nd.id, e).p); nd.district = DL.find((x) => x.id !== keep).id; ok(canon(was) === canon(ENDS.map((e) => E.chanceAt(S, nd.id, e).p)), `seed ${seed}: a district changed a fight's chance`); nd.district = keep; } }
      E.marksWords(S); E.marksSeen(S); for (const d of DL) E.groundWords(S.fighter, d.id);
      ok(S.run.rng === r0 && S.run.draws === d0, `seed ${seed}: reading a district, a mark or the tally moved the run's stream`);
      const before = JSON.parse(JSON.stringify(S.fighter)), cut0 = E.marksSeen(S).map((d) => d.id), r = E.autoStep(S), st = r.step, nd = flat.find((x) => x.id === st.id);
      ok(st.district === nd.district, `seed ${seed}: a step is not in its place's district`);
      if (st.result === 'visited') { ok(!st.mark, `seed ${seed}: a place that is no fight left a mark`); continue; }
      fights++; const won = st.result === 'won', w = E.markWords(st), d = dOf(st.district);
      // Game Design: the rule picks its ending by the kind. The ending the kind is weak to, if the fighter has it; else a plain last hit rather than the one it resists; else its own pick, which is still drawn
      { const me = { rng: r0, draws: d0 }, own = TOY.endings[Math.min(TOY.endings.length - 1, Math.floor(E.draw(me) * TOY.endings.length))].id, k = E.kindOf(nd), se = k ? FIN[k.soft] : null, he = k ? FIN[k.hard] : null;
        const want = se && E.costOf(before, k.soft) > 0 ? se : he && own === he ? 'plain' : own; if (want === se) ruleSoft++; else if (he && own === he) rulePlain++; else ruleOwn++;
        ok(st.ending === want, `seed ${seed}: the rule ended ${st.id} with ${st.ending}; by Game Design's rule it should be ${want} (its own pick was ${own})`); }
      ok(won ? Array.isArray(st.mark) && st.mark.length === 2 && st.mark[0] === depthBy(before) && st.mark[1] === before.build.picks.signature.frame : !st.mark && w === '', `seed ${seed}: ${st.id} ${st.result}: its mark is ${JSON.stringify(st.mark)}, the fighter's signature would leave ${depthBy(before)}`);
      if (won) { marks[st.mark[0]]++; const sig = low(SIG.frames.find((x) => x.id === st.mark[1]).name);
        ok(!BADTEXT.test(w) && w === (st.mark[0] === 'cut' ? `Your ${sig} cut ${d.variant} into ${d.name}: ${d.cut}` : st.mark[0] === 'graze' ? `Your ${sig} ran level over ${d.name} and left ${d.scorch}` : `Your ${sig}, angled up, left no mark on ${d.name}`), `seed ${seed}: a mark is said wrongly: ${w}`); said++; }
      const cut1 = E.marksSeen(S).map((x) => x.id), want = cut0.concat(won && st.mark[0] === 'cut' && !cut0.includes(st.district) ? [st.district] : []);
      ok(canon(cut1.slice().sort()) === canon(want.slice().sort()), `seed ${seed}: the tally of districts cut is ${cut1.join(' ')}, it should be ${want.join(' ')}`);
      const tw = E.marksWords(S); ok(tw.startsWith(`Your signature has cut its mark into ${cut1.length} of 7 districts`) && cut1.every((id) => tw.includes(dOf(id).name)) && /a ground vent always does/.test(tw) && !BADTEXT.test(tw), `seed ${seed}: the tally's words are wrong: ${tw}`);
      const im = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(im.ok && canon(im.state.run) === canon(S.run), `seed ${seed}: a save and load lost a district or a mark`);
    }
    if (Object.values(hallBy).every((s) => s.size === 1)) sameDraws++; }      // over six playthroughs a hall moves: the draw is by playthrough, not by seed alone
  ok(halls.size === 6 && drawn.size === 7 && sameDraws === 0, `the drawn districts are not drawn: halls in ${halls.size} of 6 land districts, the first mission, rival and boss in ${drawn.size} of 7, ${sameDraws} seeds with the same draw on every playthrough`);
  ok(ruleSoft > 30 && rulePlain > 5 && ruleOwn > 100, `the rule's choice of ending was barely tried: ${ruleSoft} weak endings taken, ${rulePlain} resisted endings turned to a plain hit, ${ruleOwn} own picks`);
  // the endings by hand, since the rule no longer walks into the one a kind resists: a kind's finisher sides under each ending, won and lost
  { let through = 0, braced = 0, stopped = 0;
    for (let seed = 1; seed <= 60; seed++) { const S = E.newRun(seed * 7 + 2); for (let i = 0; i < seed % 4; i++) E.autoPlaythrough(S);
      for (let g = 0; g < 6; g++) { const ids = E.reachable(S.run); if (!ids.length) break;
        for (const id of ids) { const nd = E.nodeOf(S.run, id), k = E.kindOf(nd); if (!k || !(FIN[k.soft] || FIN[k.hard])) continue; const snap = JSON.stringify(E.exportState(S));
          for (const end of ENDS) { const Z = E.importState(JSON.parse(snap)).state, r = E.enter(Z, id, end), st = Z.run.map.steps[Z.run.map.steps.length - 1], last = st.tale[st.tale.length - 1];
            if (r.fight.won && FIN[k.soft] === end) { through++; ok(last[0] === 'endThrough' && /has no answer$/.test(E.taleWords(st).pop()), `seed ${seed}: a fight won with the finisher ${k.id} is weak to is not said so`); }
            else if (r.fight.won && FIN[k.hard] === end) { braced++; ok(last[0] === 'endBraced' && /was braced for it$/.test(E.taleWords(st).pop()), `seed ${seed}: a fight won with the finisher ${k.id} resists is not said so`); }
            else if (r.fight.won) ok(last[0] === 'end', `seed ${seed}: a plain or neutral ending against ${k.id} is told as ${last[0]}`);
            if (!r.fight.won) { const told = st.tale.some((b) => b[0] === 'stopped' && b[1] === k.hard); if (FIN[k.hard] === end) { stopped++; ok(told, `seed ${seed}: a fight lost on the finisher ${k.id} shrugs off does not say so`); } else if (FIN[k.hard]) ok(!told, `seed ${seed}: a lost fight says ${k.id} shrugged off a finisher that was not the ending`); } } }
        E.autoStep(S); } }
    ok(through > 15 && braced > 15 && stopped > 8, `the endings by hand were barely tried: ${through} through, ${braced} braced, ${stopped} shrugged off`); }
  ok(nodes > 1500 && fights > 300 && seenAll.size === 7 && marks.cut > 20 && marks.graze > 20 && marks.over > 20 && said > 200, `sitting 7: too little was seen: ${nodes} places, ${fights} fights, ${seenAll.size} districts, marks ${JSON.stringify(marks)}`);
  // the fight's note says the mark when the fight is won, and only then; the same fight told twice says the same
  { let wonN = 0, lostN = 0; for (let seed = 1; seed <= 30; seed++) for (const end of ENDS) { const S = E.newRun(seed), id = S.run.map.cols[0][0].id, snap = JSON.stringify(E.exportState(S)), a = E.enter(S, id, end), st = S.run.map.steps[0], b = E.enter(E.importState(JSON.parse(snap)).state, id, end);
      ok(a.fight.text === b.fight.text, `seed ${seed}: a fight entered twice is told differently`);
      if (a.fight.won) { wonN++; ok(a.fight.text.includes('. ' + E.markWords(st) + '.') && E.markWords(st).length > 20, `seed ${seed}: a won fight's note does not say its mark: ${a.fight.text}`); } else { lostN++; ok(!/cut [A-Z][A-Z ]+ into|left a scorch|left no mark/.test(a.fight.text), `seed ${seed}: a lost fight's note says a mark`); } }
    ok(wonN > 20 && lostN > 10, `the note's mark was barely tried: ${wonN} won, ${lostN} lost`); }
  { let seenR = 0; for (let seed = 1; seed <= 60; seed++) { const S = E.newRun(seed); E.autoPlaythrough(S);
      for (let g = 0; g < 6; g++) { const rid = E.reachable(S.run).find((x) => E.nodeOf(S.run, x).rival); if (!rid) { if (!E.autoStep(S)) break; continue; }
        const r = E.enter(S, rid, 'plain'), st = S.run.map.steps[S.run.map.steps.length - 1]; if (r.fight.won) { seenR++; ok(new RegExp('(It knew nothing about you yet|which made it harder|your build has moved on)\\. ' + E.markWords(st).replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '\\. \\d+ coins?$').test(r.fight.text), `seed ${seed}: the rival's note does not say its own sentence, then the mark, then the coins: ${r.fight.text}`); } break; } }
    ok(seenR > 8, `the rival's note was barely tried: ${seenR} wins`); }
  // a district changes nothing a fight or a place gives: the same state with every drawn district changed plays the same
  for (let seed = 1; seed <= 12; seed++) { const A = E.newRun(seed * 5 + 1), B = E.newRun(seed * 5 + 1); for (let i = 0; i < 2; i++) { E.autoPlaythrough(A); E.autoPlaythrough(B); }
    for (const nd of B.run.map.cols.flat()) if (!(nd.type === 'fight' && !nd.rival && byName(nd.name))) nd.district = DL[(DL.findIndex((d) => d.id === nd.district) + 3) % 7].id;
    for (let i = 0; i < 3; i++) { E.autoPlaythrough(A); E.autoPlaythrough(B); }
    const strip = (S) => JSON.stringify(S, (k, v) => (k === 'district' || k === 'mark' ? undefined : v)); ok(strip(A) === strip(B), `seed ${seed}: changing the districts changed the play`); }
  // a file's districts and marks: known ids only, a named fight where its name says, a mark only on a won fight in a district, a route's steps where their places are
  { const S = E.newRun(77); for (let i = 0; i < 6; i++) E.autoPlaythrough(S); for (let g = 0; g < 30 && !S.run.map.steps.some((s) => s.mark); g++) { const ids = E.reachable(S.run), id = ids.find((x) => E.nodeOf(S.run, x).type === 'fight') || ids[0]; E.enter(S, id, 'plain'); E.finish(S, null); }
    const good = JSON.stringify(E.exportState(S)), load = (edit) => { const ex = JSON.parse(good); edit(ex); return E.importState(ex); }, all = (im) => im.state.run.history.flatMap((e) => e.steps);
    ok(S.run.map.steps.some((s) => s.mark), 'no won fight on the route to try a file with');
    { const im = load((ex) => { for (const nd of ex.toy.map.cols.flat()) if (nd.type !== 'fight' && nd.type !== 'boss') nd.district = 'ocean'; }); ok(im.ok && im.state.run.map.cols.flat().every((nd) => nd.type === 'fight' || nd.type === 'boss' || !nd.district), 'a file put a hall over the ocean'); }
    { const P = E.newRun(31); for (let g = 0; g < 60 && P.run.history.length < 3; g++) { const ids = E.reachable(P.run), id = ids.find((x) => { const q = E.nodeOf(P.run, x); return q.type === 'fight' && !q.rival && byName(q.name); }) || ids[0]; E.enter(P, id, 'plain'); E.finish(P, null); }      // three playthroughs by hand, through the named fights
      const fileP = JSON.stringify(E.exportState(P)), im = (() => { const ex = JSON.parse(fileP); for (const e of ex.toy.history) for (const s of e.steps) if (s.type === 'fight' && !s.rival && byName(s.name)) s.district = DL.find((d) => d.id !== byName(s.name).id).id; return E.importState(ex); })();
      ok(im.ok && all(im).filter((s) => s.type === 'fight' && !s.rival && byName(s.name)).length > 5 && all(im).every((s) => !(s.type === 'fight' && !s.rival && byName(s.name)) || s.district === byName(s.name).id), 'a file moved a past named fight out of its district'); }
    { const im = load((ex) => { for (const e of ex.toy.history) for (const s of e.steps) if (s.type !== 'fight' && s.type !== 'boss') { s.result = 'won'; s.district = 'desert'; s.mark = ['cut', 'sig_held_line']; s.tale = [['traded', 'style', 'line', 'hand'], ['end', 'plain']]; s.ending = 'plain'; } });
      ok(im.ok && all(im).filter((s) => s.type !== 'fight' && s.type !== 'boss').length > 3 && all(im).filter((s) => s.type !== 'fight' && s.type !== 'boss').every((s) => s.result === 'visited' && !s.mark && !s.tale && E.markWords(s) === ''), 'a file made a place a won fight, with a mark'); }
    { const im = load((ex) => { for (const nd of ex.toy.map.cols.flat()) nd.district = nd.type === 'fight' && !nd.rival ? 'ocean' : 'nowhere'; });
      ok(im.ok && im.state.run.map.cols.flat().every((nd) => (nd.type === 'fight' && !nd.rival && byName(nd.name) ? nd.district === byName(nd.name).id : nd.type === 'fight' && !nd.rival ? nd.district === 'ocean' : !nd.district)), 'a file moved a named fight out of its district, or an unknown district was kept');
      ok(im.ok && im.state.run.map.steps.every((s) => (s.district || null) === (im.state.run.map.cols.flat().find((x) => x.id === s.id).district || null) && (s.district || !s.mark)), 'a step on the route is not where its place is, or keeps a mark with no district'); }
    { const im = load((ex) => { for (const e of ex.toy.history) for (const s of e.steps) { if (s.result === 'lost') { s.district = 'desert'; s.mark = ['cut', 'sig_held_line']; } if (s.result === 'visited') s.mark = ['cut', 'sig_held_line']; } });
      ok(im.ok && all(im).every((s) => s.result === 'won' || !s.mark), 'a file gave a mark to a lost fight or to a place'); }
    for (const [name, mk] of [['a ground vent that does not cut', ['graze', 'sig_ground_vent']], ['a ground vent angled up', ['over', 'sig_ground_vent']], ['an unknown depth', ['deep', 'sig_held_line']], ['an unknown signature', ['cut', 'hold_clinch']], ['markup', ['cut', '<b>x</b>']], ['three entries', ['cut', 'sig_held_line', 'x']], ['a word', 'cut'], ['numbers', [1, 2]]]) { const im = load((ex) => { for (const e of ex.toy.history) for (const s of e.steps) if (s.result === 'won') s.mark = mk; });
      ok(im.ok && all(im).every((s) => !s.mark) && all(im).every((s) => !/[<>]/.test(E.markWords(s))), `a file's mark with ${name} was kept`); }
    { const im = load((ex) => { for (const e of ex.toy.history) for (const s of e.steps) if (s.result === 'won') { s.district = '<i>x</i>'; s.mark = ['cut', 'sig_held_line']; } }); ok(im.ok && all(im).filter((s) => s.result === 'won').length > 3 && all(im).filter((s) => s.result === 'won').every((s) => (s.type === 'fight' && !s.rival && byName(s.name) ? s.district === byName(s.name).id : !s.district && !s.mark)) && all(im).every((s) => !/[<>]/.test(String(s.district || ''))), 'a file\'s unknown district, or a mark with no district, was kept'); }
    { const im = load(() => {}); ok(im.ok && canon(im.state.run) === canon(S.run), 'the toy\'s own districts and marks are not kept by a load'); }
    // a route with a place and a won fight on it: a step is its place, whatever the file calls it, and a step whose place has no district keeps no mark
    { let R = null; for (let seed = 1; seed <= 60 && !R; seed++) { const Z = E.newRun(seed); for (let g = 0; g < 4; g++) { const ids = E.reachable(Z.run), st0 = Z.run.map.steps, want = st0.some((s) => s.result === 'visited') ? ids.find((x) => E.nodeOf(Z.run, x).type === 'fight') : ids.find((x) => E.nodeOf(Z.run, x).type !== 'fight'); if (!ids.length) break; E.enter(Z, want || ids[0], 'plain'); E.finish(Z, null); if (Z.run.history.length) break; }
        if (!Z.run.history.length && Z.run.map.steps[0].mark && Z.run.map.steps.some((s) => s.result === 'visited') && Z.run.map.steps.length >= 2) R = Z; }
      ok(!!R, 'no route with a won first mission and a place on it was found to try a file with');
      if (R) { const fileR = JSON.stringify(E.exportState(R)), loadR = (edit) => { const ex = JSON.parse(fileR); edit(ex); return E.importState(ex); };
        { const im = loadR((ex) => { const s = ex.toy.map.steps.find((x) => x.result === 'visited'); s.type = 'fight'; s.name = 'Dune standoff'; s.result = 'won'; s.mark = ['cut', 'sig_held_line']; s.ending = 'plain'; s.tale = [['traded', 'style', 'line', 'hand'], ['end', 'plain']]; });
          const s = im.ok ? im.state.run.map.steps.find((x) => x.type !== 'fight' && x.type !== 'boss') : null; ok(im.ok && s && s.result === 'visited' && !s.mark && !s.tale && s.name !== 'Dune standoff' && im.state.run.map.steps.every((x) => x.type === im.state.run.map.cols.flat().find((y) => y.id === x.id).type), 'a file made a place on the route a won fight with a mark'); }
        { const im = loadR((ex) => { delete ex.toy.map.cols[0][0].district; }); ok(im.ok && !im.state.run.map.steps[0].district && !im.state.run.map.steps[0].mark && im.state.run.map.steps.length >= 2, 'a step whose place has no district keeps its district or its mark'); } } }
    // the tally counts the playthroughs a file keeps: with more than 200, the page and the loaded file agree
    { const Z = E.importState(JSON.parse(good)).state, cutE = Z.run.history.find((e) => e.steps.some((s) => s.mark && s.mark[0] === 'cut')), plain = JSON.parse(JSON.stringify(Z.run.history[0])); for (const s of plain.steps) delete s.mark;
      ok(!!cutE, 'no playthrough with a cut in the file to try the tally with');
      if (cutE) { Z.run.history = [cutE].concat(Array.from({ length: 200 }, () => JSON.parse(JSON.stringify(plain)))); for (const s of Z.run.map.steps) delete s.mark;
        const im = E.importState(JSON.parse(JSON.stringify(E.exportState(Z)))); ok(im.ok && im.state.run.history.length === 200 && canon(E.marksSeen(Z).map((d) => d.id)) === canon(E.marksSeen(im.state).map((d) => d.id)) && E.marksSeen(Z).length === 0, 'the tally on the page counts a playthrough a loaded file would not keep'); } }
    // a file from before districts: its named fights are where their names say, its other places have none, nothing is marked, and it plays on the same
    { const ex = JSON.parse(good); for (const nd of ex.toy.map.cols.flat()) delete nd.district; for (const s of ex.toy.map.steps) { delete s.district; delete s.mark; } for (const e of ex.toy.history) for (const s of e.steps) { delete s.district; delete s.mark; }
      const im = E.importState(ex); ok(im.ok && im.state.run.map.cols.flat().every((nd) => (nd.type === 'fight' && !nd.rival && byName(nd.name) ? nd.district === byName(nd.name).id : !nd.district)) && all(im).every((s) => (s.type === 'fight' && !s.rival && byName(s.name) ? s.district === byName(s.name).id : !s.district) && !s.mark), 'a file from before districts is not read as it should be');
      { let tried = 0; for (let seed = 1; seed <= 30; seed++) { const ex2 = JSON.parse(JSON.stringify(E.exportState(E.newRun(seed)))); for (const nd of ex2.toy.map.cols.flat()) delete nd.district; const W = E.importState(ex2).state, id = W.run.map.cols[0][0].id, r = E.enter(W, id, 'plain'); if (r.fight.won) { tried++; ok(!W.run.map.steps[0].mark && !W.run.map.steps[0].district && !/cut [A-Z]|left (a|no) /.test(r.fight.text), `seed ${seed}: a fight won where there is no district left a mark`); } } ok(tried > 10, 'a fight with no district was barely tried'); }
      if (im.ok) { const Z = im.state, Y = E.importState(JSON.parse(good)).state; E.autoPlaythrough(Z); E.autoPlaythrough(Y); const strip = (S) => JSON.stringify(S, (k, v) => (k === 'district' || k === 'mark' ? undefined : v)); ok(strip(Z) === strip(Y) && Z.run.map.cols.flat().every((nd) => E.districtOf(nd)), 'a file from before districts plays on differently, or its next route has no districts'); } } }
  // the page. These rows read the page's source: they hold that the pieces are there and wired; the run in headless Chrome is what saw them work
  ok(DL.every((d) => new RegExp('\\b' + d.id + ": '[Mm]").test(html.slice(html.indexOf('const GLYPH = {'), html.indexOf('const glyphOf'))) && new RegExp('\\b' + d.id + ': \\{ sky: ').test(html)), 'a district has no shape for the map, or no ground for the stage');
  ok(html.includes("const dd = E.districtOf(nd); if (dd) {") && html.includes("svg('path', { d: GLYPH[dd.id] })") && html.includes("for (const id of E.ringOf(S.run)) dk.append(glyphOf(id), E.byId(TOY.campaign.districts.list, id).name);") && html.includes("$('marksNote').textContent = E.marksWords(S) + '.';"), 'the map no longer shows each place\'s district, its key, or the tally of marks');
  ok(html.includes("if (tid === 'signature') { const gw = E.groundWords(f, groundNow); s.push(markSeg(groundNow, E.depthOf(f), gw, pk.signature.frame)); return gw; }") && html.includes("if (typeof after === 'string') play.after = after;") && html.includes("onclick: () => { groundNow = d.id; play = null; renderPlay(); }") && html.includes("ground: groundNow, scar: null };"), 'the Moves tab no longer plays the signature over a chosen ground');
  ok(html.includes("if (step.mark) segs.push(reset(), markSeg(step.district, step.mark[0], E.markWords(step), step.mark[1]));") && html.includes("startPlay(pending.name, taleSegs(S.fighter, step), step.district);") && html.includes("if (ground) play.st.ground = ground;"), 'a watched fight is no longer played on its own district, or no longer ends on its mark');
  ok(html.includes("const GD = GROUND[st.ground] || GROUND.city") && html.includes("drawBackdrop(g, st.ground);") && html.includes("g.fillStyle = GD.ground;"), 'the stage no longer draws a district\'s sky, far shapes and ground');
  { const cr = html.indexOf("for (const c of st.craters) {"), sc = html.indexOf("if (st.scar) drawScar(g, st.scar);"); ok(cr > 0 && sc > cr && html.includes("$('arenaCap').className = st.scar ? 'top' : '';") && html.includes("#mapNote.top { bottom:auto; top:26px; } #arenaCap.top { bottom:auto; top:8px; }") && html.includes("const x0 = sc.vent ? 358 : 420, x1 = sc.vent ? 654 : 760"), 'the mark is no longer drawn over a move\'s craters and where a ground vent burst, or its caption can cover it'); }
  ok(html.includes("#map .node .dglyph circle { fill:#0d1118;") && html.includes("$('groundBtns').style.display = watching ? 'none' : '';") && html.includes("g.strokeRect(b.x + ox, GY - b.h, b.w, b.h);") && html.includes("width: 28, height: 28, class: 'dglyph'"), 'the district\'s disc takes the place\'s own colours, the Ground row shows under a watched fight, the buildings have lost their outline, or the key\'s shapes are small again');
  ok(['village', 'city', 'mountains', 'desert', 'plains', 'forest', 'ocean'].every((id) => html.slice(html.indexOf('function drawScar('), html.indexOf('function drawArena(')).includes(`sc.district === '${id}'`)), 'a district\'s cut has no picture of its own');
  ok(html.includes('<li><b>Districts:</b>') && html.includes("${s.mark ? '. ' + E.markWords(s) : ''}") && html.includes("${E.districtOf(s) ? ', ' + E.districtOf(s).where : ''}"), 'the how-to or the playthrough table no longer tells of districts and marks');
  // nothing in a district's drawing moves or flickers: its three drawing functions read no clock
  { const a = html.indexOf('function drawBackdrop('), b = html.indexOf('function drawArena('), body = html.slice(a, b); ok(a > 0 && b > a && !/\btime\b|Date|performance|Math\.random|requestAnimationFrame/.test(body), 'a district\'s backdrop, ground or mark reads the clock: it must be still'); }
  console.log(`sitting 7: ${nodes} places in districts, ${fights} fights by the rule, marks ${marks.cut} cut, ${marks.graze} scorched, ${marks.over} none`); }
// 24. Sitting 8: a playthrough as an episode on one planet. The route runs along the planet's ring to the boss's home ground; the columns carry their roles; "Next time"
{ const CP = TOY.campaign, DL = CP.districts.list, KL = CP.kinds.list, IDS = DL.map((d) => d.id), low = (s) => s.charAt(0).toLowerCase() + s.slice(1), dOf = (id) => DL.find((d) => d.id === id), mod = (a, b) => ((a % b) + b) % b;
  const byName = (name) => DL.find((d) => d.fights.includes(name)), isHall = (nd) => TOY.venues.some((v) => v.id === nd.type);
  // the roles are the campaign design's five, and every kind has a home of its own, none of them the village
  ok(canon(CP.roles) === canon(['Cold open', 'Rise', 'Twist', 'Escalation', 'Climax']), 'the five roles are not the campaign design\'s');
  ok(KL.every((k) => IDS.includes(k.home) && k.home !== 'village') && new Set(KL.map((k) => k.home)).size === KL.length, 'a kind has no home, shares one, or lives in the village');
  { const here = [new URL('../../', import.meta.url), pathToFileURL(process.cwd() + '/')].find((u) => existsSync(new URL('docs/design/campaign.md', u)));
    ok(!!here, 'the campaign design was not found: run this check inside the repo');
    if (here) { const doc = readFileSync(new URL('docs/design/campaign.md', here), 'utf8'); ok(CP.roles.every((r, i) => doc.includes(`| **${i + 1}. ${r}** |`)), 'a role is no longer the campaign design\'s name for that column'); } }
  // the ring: the seven districts in an order of the seed's own, the same on every playthrough, and not the same for every seed
  { const rings = new Set(); for (let seed = 1; seed <= 60; seed++) { const ring = E.ringOf({ seed, playthrough: 1 });
      ok(ring.length === 7 && canon(ring.slice().sort()) === canon(IDS.slice().sort()), `seed ${seed}: the ring is not the seven districts once each: ${ring.join(' ')}`);
      ok(canon(ring) === canon(E.ringOf({ seed, playthrough: 7 })) && canon(ring) === canon(E.ringOf(E.newRun(seed).run)), `seed ${seed}: the ring is not the same on every playthrough`); rings.add(ring.join(' ')); }
    ok(rings.size > 40, `the ring is the same for too many seeds: ${rings.size} rings on 60 seeds`); }
  // over the rule's play: where every place lies, the words, and "Next time"
  let maps = 0, places = 0, links = 0, steps = { 0: 0, 1: 0, 2: 0 }, nexts = 0, names = new Set(), homes = new Set(), heres = 0;
  let hallHere = 0;
  for (let seed = 1; seed <= 30; seed++) { const S = E.newRun(seed * 9 + 4), ring0 = canon(E.ringOf({ seed: S.run.seed }));
    for (let guard = 0; S.run.history.length < 6 && guard < 80; guard++) {
      const m = S.run.map, cols = m.cols, flat = cols.flat(), r0 = S.run.rng, d0 = S.run.draws, ring = E.ringOf(S.run), boss = cols[4][0], k = E.kindOf(boss);
      ok(canon(ring) === ring0, `seed ${seed}: the ring changed during the run, or is not drawn from the seed alone`); ok(E.onRing(S.run), `seed ${seed}: a route of this build is not laid along the ring`);
      if (m.col < 0) { maps++; homes.add(boss.district);
        ok(k && boss.district === k.home, `seed ${seed}: the boss is not on its home ground: ${boss.district}, and ${k ? k.id + ' lives in ' + k.home : 'it has no kind'}`);
        const s0 = ring.indexOf(k.home) - 4, pos = (nd) => mod(s0 + nd.col + (cols[nd.col].length === 1 ? 0 : nd.row - 1), 7);
        for (const nd of flat) { if (isHall(nd)) continue; places++; ok(nd.district === ring[pos(nd)], `seed ${seed}: ${nd.id} lies in ${nd.district}; by its column and row it should be in ${ring[pos(nd)]}`);
          if (nd.type === 'fight' && nd.col > 0 && !nd.rival) { names.add(nd.name); ok(byName(nd.name) && byName(nd.name).id === nd.district, `seed ${seed}: ${nd.name} is not a name of ${nd.district}`); } }
        for (let c = 0; c < 4; c++) for (const a of cols[c]) for (const b of cols[c + 1]) if (E.linked(a, b) && !isHall(a) && !isHall(b)) { const step = mod(ring.indexOf(b.district) - ring.indexOf(a.district), 7); links++; if (steps[step] !== undefined) steps[step]++; ok(step <= 2, `seed ${seed}: the route goes backwards round the planet from ${a.id} to ${b.id}`); }
        const bw = E.nodeWords(S.run, boss.id, S.fighter, 'plain'); ok(bw.startsWith(`${CP.boss}, ${dOf(boss.district).where}, its home ground: `) && bw.split('its home ground').length === 2, `seed ${seed}: the boss's words do not say its home ground: ${bw.slice(0, 80)}`);
        ok(flat.filter((nd) => nd.type !== 'boss').every((nd) => !/home ground/.test(E.nodeWords(S.run, nd.id, S.fighter, 'plain'))), `seed ${seed}: a place that is not the boss is said to be on home ground`);
        const rw = E.ringWords(S); ok(rw === `This planet, going round: ${ring.map((id) => dOf(id).name).join(', ')}, and round again. You start ${dOf(flat[0].district).where}` && !BADTEXT.test(rw), `seed ${seed}: the ring's words are wrong: ${rw}`); }
      E.ringOf(S.run); E.ringWords(S); E.hereWords(S); E.nextWords(S.run); ok(S.run.rng === r0 && S.run.draws === d0, `seed ${seed}: reading the ring or "Next time" moved the run's stream`);
      const h0 = S.run.history.length, r = E.autoStep(S);
      if (S.run.history.length > h0) { nexts++; const nb = S.run.map.cols[4][0], nk = E.kindOf(nb); ok(E.nextWords(S.run) === `Next time: ${low(nk.name)}, ${dOf(nb.district).where}` && dOf(nb.district).id === nk.home, `seed ${seed}: "Next time" does not name the next boss and its home: ${E.nextWords(S.run)}`); }
      else { heres++; const at = flat.find((x) => x.id === r.step.id), ven = TOY.venues.find((v) => v.id === at.type); if (ven) hallHere++;
        ok(E.hereWords(S) === (ven ? `You are at the ${low(ven.name)}, ${dOf(at.district).where}, off the route` : `You are ${dOf(at.district).where}`) && E.ringWords(S).endsWith('. ' + E.hereWords(S)), `seed ${seed}: the words for where you stand are wrong: ${E.hereWords(S)}`); }
    } }
  ok(maps >= 180 && places > 900 && links > 400 && steps[0] > 30 && steps[1] > 100 && steps[2] > 30 && nexts >= 180 && heres > 500 && names.size === CP.fights.length && homes.size === KL.length && hallHere > 100, `sitting 8: too little was seen: ${maps} maps, ${places} places on the ring, ${links} links (${JSON.stringify(steps)}), ${nexts} endings, ${names.size} names, ${homes.size} homes`);
  // by the same clicks, a played run is what the seventh sitting's build gives, apart from a middle fight's name, the districts and the marks: fingerprints taken from that build
  { const RUNS = [3470054455, 4263561388, 538711907, 2719937143, 2817678943, 3424883228, 1758899375, 3731772520, 216896412, 3747333201],      // retaken on 2026-12-21, when the rival's answers became a fresh deal at each playthrough's start (Legal's rule). That day the same forty clicks were played on the twelfth sitting's build and on this one with the rival's answers emptied in both: all ten runs came out the same over nine playthroughs, so nothing but the rival's answers changed. A first playthrough is pinned to the eleventh's in section 28
    fnv = (s) => { let h = 2166136261; for (const ch of s) h = Math.imul(h ^ ch.charCodeAt(0), 16777619) >>> 0; return h; }, ENDS3 = ['plain', 'energy', 'melee'];
    RUNS.forEach((pin, i) => { const seed = i + 1, S = E.newRun(seed); let fought = 0;
      for (let c = 0; c < 40; c++) { const ids = E.reachable(S.run); if (!ids.length) break; const r = E.enter(S, ids[(seed + c) % ids.length], ENDS3[(seed + c * 2) % 3]); let took = null; if (r.fight) fought++; if (r.cards.length && (seed + c) % 3) { const cd = r.cards.find((x) => E.canTake(x)); if (cd) { E.take(S, cd); took = cd.title; } } E.finish(S, took); }
      ok(fought > 10 && fnv(JSON.stringify(S, (kk, v) => (kk === 'district' || kk === 'mark' || kk === 'name' ? undefined : v))) === pin, `seed ${seed}: forty clicks by hand no longer give the run pinned on 2026-12-21 (kinds, chances, results, cards, coins and the fighter)`); }); }
  // a route laid before the ring (a file of the seventh sitting, or one edited by hand): it loads as it is with a note, its boss is not said to be at home, and the next route follows the ring
  { let tried = 0; for (let seed = 1; seed <= 20; seed++) { const S = E.newRun(seed), ex = JSON.parse(JSON.stringify(E.exportState(S))), b = ex.toy.map.cols[4][0], kb = KL.find((x) => x.id === b.kind), away = DL.find((d) => d.id !== kb.home && d.id !== 'village').id; b.district = away;
      const own = E.importState(JSON.parse(JSON.stringify(E.exportState(S)))); ok(own.ok && !/planet's ring/.test(own.note), `seed ${seed}: the toy's own file is taken for one from before the ring`);
      const im = E.importState(ex); ok(im.ok && /from before the planet's ring/.test(im.note), `seed ${seed}: a route that is not laid along the ring loads without its note`);
      if (im.ok) { tried++; const Z = im.state, zb = Z.run.map.cols[4][0], w = E.nodeWords(Z.run, zb.id, Z.fighter, 'plain');
        ok(zb.district === away && !E.onRing(Z.run) && w.startsWith(`${CP.boss}, ${dOf(away).where}: `) && !/home ground/.test(w), `seed ${seed}: a boss away from its home is moved, or is said to be on home ground: ${w.slice(0, 70)}`);
        E.autoPlaythrough(Z); ok(E.onRing(Z.run) && E.kindOf(Z.run.map.cols[4][0]).home === Z.run.map.cols[4][0].district, `seed ${seed}: the route after an older one does not follow the ring`); } }
    ok(tried === 20, 'a route from before the ring was barely tried'); }
  // the page. These rows read the page's source; the run in headless Chrome is what saw them work
  { const a = html.indexOf("(E.nextWords(S.run) ? ' ' + E.nextWords(S.run) + '.' : '') + ` Playthrough ${S.run.playthrough} begins.`"); ok(a > 0 && html.includes("(ended && E.nextWords(S.run) ? ' ' + E.nextWords(S.run) + '.' : '') + earnedSince(n0));") && html.includes("Math.max(5200, 320 * String(msg).split(' ').length)"), '"Next time" no longer closes the playthrough that ended, is not said when the automatic play ends one, or a long message is hidden as soon as a short one'); }
  ok(html.includes("dk.title = E.ringWords(S) + '.';") && html.includes('<li><b>The route:</b> the five stops are a cold open, a rise, a twist, an escalation and a climax. The fights lie in order round the planet, each stop one district on, and the boss waits on its home ground. A Dojo, a temple or a laboratory is where it is, off that order.</li>'), 'the ring\'s line in words is no longer on the page, or the how-to\'s line on the route has changed');
  ok(html.includes("const th = svg('text', { class: 'role', x: X(c) + 24, y: 15 }); th.textContent = TOY.campaign.roles[c] || ''; el.append(th);") && /#map text\.role \{[^}]*font:600 17px/.test(html), 'the map no longer shows each column\'s role, or shows it small');
  ok(html.includes("dk.append(h('b', null, 'This planet, going round:'));") && html.includes("dk.append(', and round again.' + (E.hereWords(S) ? ' ' + E.hereWords(S) + '.' : ''));"), 'the key under the map is no longer the planet\'s ring in order, with where you stand');
  console.log(`sitting 8: ${maps} maps, ${places} places on the ring, ${links} links between fights, none backwards, ${nexts} "Next time"s`); }
// 25. Sitting 9: a friend's first five minutes. A guide line on a first playthrough, the right-hand column in a friend's order, the sheet's rows in the order a friend meets them
{ // the sheet. The page's own order and its two helpers are cut out of the page and run on the engine's rows: every row has a place, the build comes first under its heading, the look after under its own
  const m = html.match(/const SHEET_ORDER = (\[[^\]]*\]);/), hl = html.match(/const rank = \(id\) => [^\n]*, groupOf = \(id\) => [^\n]*;/); ok(!!m && !!hl, 'the page no longer orders the sheet\'s rows');
  if (m && hl) { const ORDER = JSON.parse(m[1].replace(/'/g, '"')), fn = new Function('SHEET_ORDER', hl[0] + '\nreturn { rank, groupOf };')(ORDER), seen = new Set(); let sheets = 0;
    ok(new Set(ORDER).size === ORDER.length, 'the sheet\'s order names a row twice');
    const read = (S, where) => { sheets++; const rows = E.sheet(S), drawn = rows.map((r, i) => ({ r, i })).sort((x, y) => fn.rank(x.r.id) - fn.rank(y.r.id) || x.i - y.i).map((x) => x.r), heads = drawn.map((r) => fn.groupOf(r.id));
      for (const r of rows) { const id = /^form\d+$/.test(r.id) ? 'form' : r.id; seen.add(id); ok(ORDER.includes(id), `${where}: the sheet has a row the page's order does not know: ${r.id}`); ok(fn.groupOf(r.id) === (r.file === 'look' ? 'How you look' : 'Your build'), `${where}: the row ${r.id}, marked ${r.file}, is drawn under "${fn.groupOf(r.id)}"`); }
      ok(heads[0] === 'Your build' && heads[heads.length - 1] === 'How you look' && heads.filter((x, i) => i && x !== heads[i - 1]).length === 1, `${where}: the sheet is not one block of the build and then one of the look: ${heads.join(', ')}`);
      const build = drawn.filter((r) => E.BUILD.includes(r.id)).map((r) => r.id); ok(canon(build) === canon(E.BUILD), `${where}: the build's rows are not in the order the cards name them: ${build.join(' ')}`); };
    for (let seed = 1; seed <= 20; seed++) { const S = E.newRun(seed); read(S, `seed ${seed}, a new fighter`); for (let g = 0; g < 3; g++) { E.autoStep(S); read(S, `seed ${seed}, a first playthrough`); } for (let p = 0; p < 5; p++) { E.autoPlaythrough(S); read(S, `seed ${seed}, playthrough ${p + 2}`); } }
    ok(sheets === 180 && ORDER.every((id) => seen.has(id) || (id === 'shelf' && html.includes("rows.push({ id: 'shelf', name: 'On the shelf', file: 'campaign'"))), 'the sheet\'s order names a row the engine never gives: ' + ORDER.filter((id) => !seen.has(id)).join(' '));      // the rule never shelves, so the shelf's row is read from the engine's source
    ok(html.includes("rows.map((r, i) => ({ r, i })).sort((x, y) => rank(x.r.id) - rank(y.r.id) || x.i - y.i).map((x) => x.r).forEach((r) => {") && html.includes("if (groupOf(r.id) !== group) { group = groupOf(r.id); box.append(h('div', { class: 'tn grp' }, group)); }"), 'the sheet no longer draws its rows in that order, each block under its heading');
    { const a = html.indexOf('<input id="pin" type="checkbox">'), b = html.indexOf('<div id="sheet"></div>'); ok(a > 0 && b > a, 'the beam\'s own controls have dropped under the sheet\'s last row again'); } }
  // the guide, cut out of the page and run on the states a friend can be in: after the first screen only, on a first playthrough only, never pointing at a map that is not on screen, nothing said at a lost boss
  { const a = html.indexOf('function guideNow()'), b = html.indexOf('function renderGuide()'), body = a > 0 && b > a ? html.slice(a, b) : 'function guideNow() { return undefined; }';
    const at = (o) => new Function('opened', 'guideOff', 'S', 'cards', 'pending', 'tab', body + '\nreturn guideNow();')(o.opened !== false, !!o.off, { run: { playthrough: o.pt || 1, history: Array.from({ length: o.hist || 0 }, () => ({})), map: { col: o.col === undefined ? -1 : o.col } } }, o.cards || null, o.pending || null, o.tab || 'campaign');
    const START = 'Start here: click the lit First mission on the map.', WON = 'You won. Point at a card to see it on your fighter, then press Take, or take nothing.', PLACE = 'This place teaches. Point at a card to see it on your fighter, then Take one, or Leave.', LOST = 'You lost that one. The route goes on: press Carry on.', NEXT = 'Now choose where to go next: point at a lit place to see what it gives and your chance.';
    const says = (o, text, why) => { let g; try { g = at(o); } catch (e) { g = { text: 'it threw: ' + e.message }; } ok((g ? g.text : null) === text, `the guide ${why}: it says ${g ? '"' + g.text + '"' : 'nothing'}`); };
    says({}, START, 'does not start a new fighter off'); says({ col: 1 }, NEXT, 'does not say to choose the next place between stops');
    says({ cards: [1, 2], pending: { fight: { won: true }, type: 'fight' } }, WON, 'does not say what to do with a won fight\'s cards'); says({ cards: [1, 2, 3], pending: { fight: { won: true }, type: 'boss' } }, WON, 'does not say what to do with a won boss\'s cards');
    says({ cards: [1, 2, 3], pending: { fight: null, type: 'dojo' }, col: 1 }, PLACE, 'does not say what to do at a place on the route'); says({ cards: [1, 2, 3], tab: 'fighter' }, PLACE, 'does not say what to do at a place tried from the Fighter tab');
    says({ pending: { fight: { won: false }, type: 'fight' }, col: 1 }, LOST, 'does not say what to do after a lost fight'); says({ pending: { fight: { won: false }, type: 'boss' }, col: 4 }, null, 'speaks at a lost boss, where the playthrough ends');
    says({ opened: false }, null, 'shows before the first screen\'s button is pressed (Legal, RL-371)'); says({ opened: false, cards: [1], pending: { fight: { won: true }, type: 'fight' } }, null, 'shows before the first screen\'s button is pressed (Legal, RL-371)');
    says({ off: true }, null, 'shows after it was hidden'); says({ pt: 2 }, null, 'shows on a second playthrough'); says({ hist: 1 }, null, 'shows for a fighter who has finished a playthrough'); says({ pt: 1, hist: 3, cards: [1] }, null, 'shows for a fighter who has finished a playthrough');
    says({ tab: 'fighter' }, null, 'points at the map from the Fighter tab'); says({ tab: 'play', col: 2 }, null, 'points at the map from the Moves tab');
    ok(!/\bof 3\b/.test(body + html.slice(b, b + 500)), 'the guide numbers its prompts again, though they come round more than once'); }
  // the guide on the page: drawn with the page, shown and hidden by what it has to say, put away by its button for as long as the page is open, and kept nowhere
  ok(html.includes("function render() { renderGuide(); renderTabs();") && html.includes("const g = guideNow(), el = $('guide'); el.style.display = g ? 'block' : 'none'; el.textContent = ''; if (!g) return;") && html.includes("el.append(g.text + ' ', h('button', { class: 'mini', onclick: () => { guideOff = true; renderGuide(); } }, 'Hide the guide'));") && html.includes('<div id="guide" class="box" style="display:none"></div>'), 'the guide no longer follows the page, is not shown and hidden by what it has to say, or cannot be put away');
  ok((html.match(/\bguideOff = /g) || []).length === 2 && html.includes("guideOff = false;") && html.includes("guideOff = true; renderGuide();"), 'hiding the guide is no longer one switch, set once by its button and never set back');
  // Legal, RL-371 (and RL-333): the guide comes after the first-screen card, never instead of it. The card is still put up when the page opens, and the guide is drawn when its button is pressed
  ok(/\nwelcome\(true\);/.test(html) && html.includes("let opened = false;") && html.includes("else { opened = true; renderGuide(); } }") && html.indexOf('<div id="welcome">') > 0 && html.indexOf('<div id="welcome">') < html.indexOf('<div id="guide"'), 'the first screen is no longer put up when the page opens, or the guide is not drawn when its button is pressed (Legal, RL-371)');
  // the buttons and the place the guide names are what the page and the route call them
  ok(html.includes("}, 'Carry on')") && html.includes("pending && pending.fight ? 'Take nothing' : 'Leave'") && html.includes("can ? 'Take' : 'Take (make room first)'") && [1, 2, 3, 4, 5, 6, 7, 8].every((s) => E.newRun(s).run.map.cols[0][0].name === 'First mission') && /<button[^>]*data-tab="campaign"/.test(html), 'the guide names a button or a place the page no longer calls that');
  ok(/#toast \{ position:fixed; left:36%; bottom:18px;/.test(html), 'a message can sit over the guide line again');
  // the right-hand column: the sheet first, then the ending, the run, transformations; the long and the rare folded; the team's section folded (Legal, RL-352)
  { const names = ['The sheet', 'End the fight with', 'The run', 'Transformations', 'Unlocks', 'Save and load', 'Send feedback', 'Where this lives in the game'], open = [true, true, true, true, false, false, false, false];
    const found = [...html.matchAll(/    <details( open)?( id="[A-Za-z]+")?><summary>([^<]+)/g)].map((x) => [x[3].trim(), !!x[1]]);
    ok(canon(found.map((x) => x[0])) === canon(names), 'the right-hand column is no longer in a friend\'s order: ' + found.map((x) => x[0]).join(', '));
    ok(canon(found.map((x) => x[1])) === canon(open), 'the right-hand column\'s sections are not open and folded as they should be: ' + found.map((x) => (x[1] ? 'open ' : 'folded ') + x[0]).join(', ')); }
  console.log('sitting 9: 180 sheets drawn in a friend\'s order, the guide tried in 16 states, the column\'s eight sections'); }
// 26. Sitting 10: a friend who designs screens for a living read the toy. Choices in sight (steps where sliders were, swatches for colours), a card read at a glance,
//     a picture for every place and no letters on the map, tabs that are tabs, the fighter held in sight, a click on a part of the fighter, a list of moves beside the stage
{ const cutOut = (from, to) => { const a = html.indexOf(from), b = a < 0 ? -1 : html.indexOf(to, a); return a >= 0 && b > a ? html.slice(a, b) : ''; };
  let glanced = 0, pictured = 0; const kinds = new Set();
  // a card at a glance: the page's own function, cut out and run on cards the engine deals. Every kind of card has a sign of its own, the budget shown is the budget's change, and a look says so
  { const src = cutOut('const GLANCE = {', '// A track\'s small sign'), ti = cutOut('const TICON = {', 'const iconOf = '); ok(!!src && !!ti, 'the page no longer reads a card at a glance');
    if (src && ti) { const G = new Function('E', src + '\nreturn { glanceOf, GLANCE };')(E), TICON = new Function(ti + '\nreturn TICON;')();
      for (const seed of [3, 11, 58]) { const S = E.newRun(seed);
        for (let i = 0; i < 150; i++) {
          if (i === 30) { S.run.playthrough = 2; S.run.feat = true; } if (i === 70) S.run.playthrough = 3; if (i === 110) S.run.playthrough = 4;
          const cards = E.offer(S, TOY.venues[(i * 7 + seed) % 3].id, []), where = `seed ${seed} step ${i}`;
          for (const c of cards) { glanced++; kinds.add(c.track + ':' + c.kind); const g = G.glanceOf(c, S.fighter), d = E.BUILD.reduce((a, t) => a + E.costOf(c.next.fighter, t) - E.costOf(S.fighter, t), 0), look = [c.track, c.track2].filter(Boolean).every((t) => T[t].file === 'look');
            ok(g.word !== 'Change' && typeof g.sign === 'string' && g.sign.length > 0 && g.sign.length <= 2, `${where}: no glance of its own for a ${c.track} card of kind ${c.kind}`);
            ok(g.d === d && (d > 0 ? g.cost === 'Budget +' + d : d < 0 ? g.cost === 'Budget −' + -d : !/[+−]\d/.test(g.cost)), `${where}: "${c.title}" shows "${g.cost}" but changes the budget by ${d}`);
            ok((g.cost === 'Look only') === (look && d === 0), `${where}: "${c.title}" is marked "${g.cost}", and is ${look ? '' : 'not '}a look`);
            for (const t of [c.track, c.track2].filter(Boolean)) ok(typeof TICON[t] === 'string' && TICON[t].length > 10, `${where}: no sign for the track ${t}`); }
          let c = cards.find((x) => x.track === 'formLevel') || cards.find((x) => x.track === 'tree') || cards[(i * 3 + seed) % cards.length];
          if (c && !E.canTake(c)) { const st = c.next; let guard = 0; while (!E.fits(st.fighter) && guard++ < 30) { const tid = E.BUILD.find((t) => E.overOf(st.fighter, t) > TOY.strain.max), opts = E.roomOptions(st, tid); if (!opts.length) break; E.makeRoom(st, tid, opts[(i + guard) % opts.length].key); } }
          if (c && E.canTake(c)) E.take(S, c);
        } }
      ok(glanced > 1200 && kinds.size >= 20 && kinds.has('formLevel:unlock') && [...kinds].some((k) => k.startsWith('tree:')) && [...kinds].some((k) => k.endsWith(':double')) && [...kinds].some((k) => k.startsWith('formLooks:')), `the walk met too few kinds of card to prove the glance: ${[...kinds].sort().join(' ')}`);
      ok(html.includes("glanceEl(c), h('div', null, ...pills,") && html.includes("const gl = glanceOf(c, S.fighter);"), 'an offered card no longer opens with its glance'); } }
  // a row of choices: the page's own function, cut out and run on a stand-in for the page
  { const src = cutOut('function choiceRow(', '// A long list of words stays a list'); ok(!!src, 'the page no longer lays a choice out in a row');
    if (src) { const toasts = [], picked = [];
      class El { constructor(tag, attrs) { this.tag = tag; this.attrs = {}; this.kids = []; this.on = {}; this.style = {}; this.dataset = {}; this.text = ''; for (const k in (attrs || {})) { if (k.startsWith('on')) this.on[k.slice(2)] = attrs[k]; else if (attrs[k] !== false && attrs[k] !== undefined) this.attrs[k] = attrs[k]; } }
        append(...k) { this.kids.push(...k); } set textContent(v) { this.text = v; } get textContent() { return this.text + this.kids.map((k) => (typeof k === 'string' ? k : k.textContent)).join(''); } }
      const h = (tag, attrs, ...kids) => { const el = new El(tag, attrs); for (const k of kids) if (k !== null && k !== undefined && k !== false) el.append(k); return el; };
      const choiceRow = new Function('h', 'toast', src + '\nreturn choiceRow;')(h, (m) => toasts.push(m));
      const opts = [{ id: 'a', name: 'Amber', rgb: [1, 2, 3] }, { id: 'b', name: 'Blue', rgb: [4, 5, 6], shut: 'To earn: win a fight' }, { id: 'c', name: 'Clay', rgb: [7, 8, 9] }];
      const row = choiceRow('Colour', 'c', opts, (v) => picked.push(v)), btns = row.kids[1].kids;
      ok(btns.length === 3 && btns.filter((b) => b.attrs['aria-pressed'] === 'true').length === 1 && btns[2].attrs['aria-pressed'] === 'true', 'a row of choices does not mark the one chosen');
      ok(/Clay/.test(row.kids[0].textContent) && !/Amber|Blue/.test(row.kids[0].textContent), 'a colour chosen by its swatch is not also named in words');
      ok(btns.every((b, i) => b.kids[0] && b.kids[0].style.background === `rgb(${opts[i].rgb.join(',')})` && String(b.attrs['aria-label']).startsWith(opts[i].name)), 'a swatch is not its own colour, or has no name to be read out');
      ok(btns[1].attrs['aria-disabled'] === 'true' && String(btns[1].attrs.title).includes('win a fight') && !btns[0].attrs['aria-disabled'], 'a locked choice does not say how it is earned');
      btns[1].on.click(); btns[0].on.click(); btns[2].on.click(); ok(canon(picked) === canon(['b', 'a']), 'pressing a choice does not pick it (a locked one too, so the toy can say why), or the chosen one is picked again: ' + picked.join(' '));
      const off = choiceRow('Parting', 'n', [{ id: 'n', name: 'No parting' }, { id: 'm', name: 'Made up' }], (v) => picked.push(v), 'Spiked hair has no parting to choose'), n0 = picked.length; off.kids[1].kids[1].on.click();
      ok(picked.length === n0 && toasts.length === 1 && /no parting/.test(toasts[0]) && off.kids[1].attrs.class.includes('off') && off.kids.length === 3 && /no parting/.test(off.kids[2].textContent), 'a choice with nothing to choose is not switched off with its reason');
      const steps = choiceRow('Length', '2', [0, 1, 2, 3].map((v) => ({ id: String(v), name: String(v) })), (v) => picked.push(v), '', 'step'); ok(steps.kids[1].attrs.class.includes('step') && steps.kids[1].kids.map((b) => b.text).join('') === '0123', 'a stepped choice does not show every step'); } }
  // the hair: steps where the sliders were, few enough to sit in a row; a style with one parting has the row switched off
  ok(!/type: 'range'/.test(html) && html.includes("for (let v = lo; v <= hi; v++) steps.push("), 'a slider is back on the page, or the hair\'s steps are gone');
  { const H = T.hair; for (const st of H.styles) for (const a of H.attrs) if (st.opts[a.id]) ok(st.opts[a.id][1] - st.opts[a.id][0] + 1 <= 8, `${st.name}: ${a.name} has too many steps to lay out in a row`); ok(2 * H.delta + 1 <= 8, 'a level\'s change has too many steps to lay out in a row');
    ok(H.styles.some((st) => st.partings.length === 1) && html.includes("st.partings.length < 2 ? `${st.name} hair has no parting to choose` : ''"), 'no style is left with one parting, or the page no longer switches the Parting row off for it'); }
  // colours as swatches: every colour a control offers has its colour written down; only the titles stay a list of words
  { const AP = TOY.appearance, rgbOk = (o) => Array.isArray(o.rgb) && o.rgb.length === 3 && o.rgb.every((x) => Number.isInteger(x) && x >= 0 && x <= 255);
    for (const [nm, list] of [['hair colours', T.hair.colours], ['skin tones', AP.skins], ['eye colours', AP.eyeColours], ['outfit colours', AP.colours]]) ok(list.every(rgbOk), `the ${nm} cannot all be shown as swatches`);
    const m = html.match(/const LOOK_ROWS = (\[[^;]*);/), lim = html.match(/const LONG_LIST = (\d+);/); ok(!!m && !!lim && html.includes("if (list.length <= LONG_LIST || list.some((o) => o.rgb)) {"), 'the page no longer lays a short list or a list of colours out in sight');
    if (m && lim) { const stay = JSON.parse(m[1].replace(/'/g, '"')).flatMap((r) => r[2].map((k) => k[2])).filter((nm) => AP[nm].length > +lim[1] && !AP[nm].some((o) => o.rgb)); ok(canon(stay) === canon(['titles']), 'the appearance lists still drawn as a drop-down are not just the titles: ' + stay.join(', ')); } }
  // a picture for every place: each district and each hall has its own, flat shapes only, nothing fetched; every place on every map has one; no letter over a place
  { const src = cutOut('const PIC = {', 'const picOf = '), PIC = src ? new Function(src + '\nreturn PIC;')() : {}; ok(!!src, 'the page has no pictures of places');
    const need = TOY.campaign.districts.list.map((d) => d.id).concat(TOY.venues.map((v) => v.id), ['who']);
    for (const id of need) ok(Array.isArray(PIC[id]) && PIC[id].length >= 2, `no picture for ${id}`);
    for (const id in PIC) for (const sh of PIC[id]) ok(['rect', 'circle', 'path'].includes(sh[0]) && /^(#[0-9a-f]{6}|none)$/.test(sh[2]) && (sh[3] === undefined || /^#[0-9a-f]{6}$/.test(sh[3])) && !(sh[2] === 'none' && !sh[3]), `the picture of ${id} has a shape that is not a plain flat shape`);
    ok(new Set(need.map((id) => canon(PIC[id] || id))).size === need.length, 'two places share one picture');
    for (let seed = 1; seed <= 30; seed++) { const S = E.newRun(seed); for (let pt = 0; pt < 6; pt++) { for (const nd of S.run.map.cols.flat()) { pictured++; const v = TOY.venues.find((x) => x.id === nd.type), d = E.districtOf(nd); ok(!!PIC[v ? v.id : d ? d.id : ''], `seed ${seed} playthrough ${pt + 1}: ${nd.name} has no picture on the map`); } E.autoPlaythrough(S); } }
    const rm = cutOut('function renderMap() {', 'function mapNote() {');
    ok(rm.includes('picOf(pid,') && !/MARK\[/.test(rm) && !/nd\.rival \? 'R'/.test(rm), 'the map writes a letter over a place again, or draws no picture in it');
    ok(rm.includes("nd.rival || nd.type === 'boss'") && rm.includes("tx.textContent = st.result === 'lost' ? '✗' : '✓'"), 'the rival and the boss are not told from a plain fight on the map, or a place played no longer carries its tick or cross');
    ok(!/R on the map/.test(html), 'the help still says the rival is an R on the map');
    ok(!/url\(/.test(rm + src), 'a picture reaches for something by address');
    ok(cutOut('function renderVenues() {', '// A card\'s line').includes('picOf(v.id)'), 'a place to try has no picture on its card'); }
  // tabs that are tabs: three tabs over one panel, the open one said, the arrow keys moving along them (the page's own handler, cut out and pressed)
  { const tl = html.match(/<div id="tabList" role="tablist"[^>]*>(.*?)<\/div>/), tabs = tl ? [...tl[1].matchAll(/<button role="tab" id="(\w+)" data-tab="(\w+)" aria-controls="view">([^<]+)<\/button>/g)] : [];
    ok(tabs.length === 3 && canon(tabs.map((x) => x[2])) === canon(['campaign', 'fighter', 'play']) && html.includes('<div id="view" role="tabpanel">'), 'Campaign, Fighter and Moves are not three tabs over one panel');
    ok(html.includes("b.setAttribute('aria-selected', b.dataset.tab === tab ? 'true' : 'false'); b.tabIndex = b.dataset.tab === tab ? 0 : -1;"), 'the tabs do not say which one is open');
    const kd = (html.match(/\$\('tabList'\)\.onkeydown = (\(e\) => \{[^\n]*\});\n/) || [])[1]; ok(!!kd, 'the arrow keys no longer move along the tabs');
    if (kd) { const press = (at, key, cards) => { const clicked = [], bs = [0, 1, 2].map((i) => ({ focus() {}, click() { clicked.push(i); } })); new Function('$', 'document', 'cards', 'return ' + kd)(() => ({ querySelectorAll: () => bs }), { activeElement: bs[at] }, cards || null)({ key, preventDefault() {} }); return clicked.join(''); };
      ok(press(0, 'ArrowRight') === '1' && press(2, 'ArrowRight') === '0' && press(0, 'ArrowLeft') === '2' && press(1, 'Home') === '0' && press(0, 'End') === '2' && press(1, 'a') === '' && press(1, 'ArrowRight', [1]) === '', 'the arrow keys do not move along the tabs as tabs do, or they move while cards are open'); } }
  // the fighter held in sight, and a click on a part of it (the page's own reading of the click, cut out and tried at two sizes of fighter and two sizes of stage)
  ok(/#left\.pin #view \{ position:sticky; top:0;/.test(html) && html.includes("$('left').className = (on === 'fighter' ? 'pin' : '') + (mid ? ' mid' : '') + (mid && seeEnergy ? ' energy' : '')"), 'the fighter is not held in sight while its controls scroll, or the page no longer puts it in the middle');
  { const pa = cutOut('function partAt(', 'function jumpTo('), fm = html.match(/const FIG = (\{[^}]*\});/); ok(!!pa && !!fm, 'a click on the fighter is no longer read');
    if (pa && fm) { const FIG = new Function('return ' + fm[1])(), at = (figS, fx, fy, cw, ch) => { const partAt = new Function('FIG', 'figS', pa + '\nreturn partAt;')(FIG, figS), asp = cw / ch, sc = FIG.s * figS, oy = FIG.y + FIG.feet * FIG.s * (figS - 1); return partAt(((FIG.x + fx * sc) / (2 * asp) + 0.25) * cw, (1 - ((oy + fy * sc) / 2 + 0.5)) * ch, cw, ch); };
      for (const z of [1, 1.3]) for (const [cw, ch] of [[704, 396], [1000, 562]]) ok(at(z, 0, 0.6, cw, ch) === 'hair' && at(z, 0, 0.45, cw, ch) === 'face' && at(z, 0.2, 0.45, cw, ch) === 'hair' && at(z, 0, 0.2, cw, ch) === 'top' && at(z, -0.25, 0.2, cw, ch) === 'top' && at(z, 0.05, -0.3, cw, ch) === 'legs' && at(z, 0.6, 0.2, cw, ch) === '' && at(z, 0, -0.7, cw, ch) === '', `a click on the fighter (size ${z}, stage ${cw} wide) does not find the part under it`); }
    ok(html.includes("openCard({ hair: 'hair', face: 'face', top: 'outfit', legs: 'legs' }[part] || openPart);") && html.includes("if (busy() || snap >= 0 || tab !== 'fighter') return;\n  openCard("), 'a click on a part does not open that part\'s card, or opens it while cards are open or an old fighter is on show'); }
  // Moves: a list beside the stage with a play mark on each; plain figures only when asked for
  ok(html.includes('<input id="playPlain" type="checkbox"> Plain figures') && html.includes("if (L && $('playPlain').checked) L = undefined;"), 'the Moves stage has lost its plain figures, or they are on without being asked for');
  ok(html.includes("}, label, playMark()));") && /#left\.moves \{ display:grid; grid-template-columns:260px minmax\(0,1fr\);/.test(html) && /#left\.moves #playBtns \{ flex-direction:column;/.test(html), 'the moves are not a list beside the stage, each with its play mark');
  ok(!/Press a move below/.test(html), 'the Moves stage still says the moves are below it');
  console.log(`sitting 10: ${glanced} cards read at a glance in ${kinds.size} kinds, ${pictured} places pictured on 180 maps, a row of choices pressed 7 ways, the tabs' keys 7 ways, a click on the fighter 32 ways`); }
// 27. Sitting 11: the fighter in the middle. Six cards beside the parts they change, one open at a time and the rest folded to a line; a line from each card to a point
//     beside its part, never on the fighter; the row of levels under the fighter; the right-hand column behind buttons. The page's own functions, cut out and run.
{ const cutOut = (from, to) => { const a = html.indexOf(from), b = a < 0 ? -1 : html.indexOf(to, a); return a >= 0 && b > a ? html.slice(a, b) : ''; };
  class El { constructor(tag, attrs) { this.tag = tag; this.attrs = {}; this.kids = []; this.on = {}; this.style = {}; this.dataset = {}; this.text = ''; this.open = false; this.focused = 0; for (const k in (attrs || {})) { if (k.startsWith('on')) this.on[k.slice(2)] = attrs[k]; else if (attrs[k] !== false && attrs[k] !== undefined) this.attrs[k] = attrs[k]; } }
    append(...k) { for (const x of k) { if (x && typeof x === 'object') x.parent = this; this.kids.push(x); } } remove() { if (this.parent) this.parent.kids = this.parent.kids.filter((x) => x !== this); }
    set textContent(v) { this.text = v; this.kids = []; } get textContent() { return this.text + this.kids.map((k) => (typeof k === 'string' ? k : k.textContent)).join(''); }
    querySelectorAll() { return []; } querySelector() { return this.sub || null; } getBoundingClientRect() { return { left: 0, top: 0, right: 0, bottom: 0, width: 0, height: 0 }; } scrollIntoView() {} focus() { this.focused++; } setAttribute(k, v) { this.attrs[k] = v; } }
  const h = (tag, attrs, ...kids) => { const el = new El(tag, attrs); for (const k of kids) if (k !== null && k !== undefined && k !== false) el.append(k); return el; };
  const A = cutOut('const LOOK_ROWS = ', '// One choice of a few'), B = cutOut('function choiceRow(', '// A long list of words stays a list'), C = cutOut('const LONG_LIST = ', 'function showFullName()'), D = cutOut('// A level is picked to dress it', 'const low1 = '), F = cutOut('function partAt(', 'const stagePart = '), fm = html.match(/const FIG = (\{[^}]*\});/);
  ok(!!A && !!B && !!C && !!D && !!F && !!fm, 'the page no longer has the cards beside the fighter');
  let ends = 0, widest = 0, drawn = 0;
  if (A && B && C && D && F && fm) {
    const FIG = new Function('return ' + fm[1])();
    const page = (S, figS) => { const els = {}, env = { edits: [], renders: 0, tabsDrawn: 0, els }, $ = (id) => els[id] || (els[id] = new El('div', { id }));
      const M = new Function('E', 'TOY', 'S', '$', 'h', 'svg', 'toast', 'document', 'env', 'FIG', 'figS', `let tab = 'fighter', cards = null, pending = null, snap = -1, hairTarget = 0, viewLevel = 0;
        const low1 = (s) => s.charAt(0).toLowerCase() + s.slice(1), busy = () => !!cards || !!pending, shown = () => ({ fighter: S.fighter, level: 0 });
        const editLook = (...a) => env.edits.push(['look', ...a]), editHair = (p) => env.edits.push(['hair', p]), showFullName = () => {}, renderTabs = () => { env.tabsDrawn++; }, render = () => { env.renders++; };
        ${A}\n${B}\n${C}\n${D}\n${F}
        return { renderLook, sumOf, pickLevel, jumpTo, midNow, lineEnd, hairWide, partPoint, partAt, PARTS, ROW_OF, get openPart() { return openPart; }, set openPart(v) { openPart = v; }, get seeEnergy() { return seeEnergy; }, set seeEnergy(v) { seeEnergy = v; },
          get hairTarget() { return hairTarget; }, get viewLevel() { return viewLevel; }, set snap(v) { snap = v; }, set cards(v) { cards = v; }, set tab(v) { tab = v; }, set pending(v) { pending = v; } };`)(E, TOY, S, $, h, () => new El('svg'), () => {}, { activeElement: null }, env, FIG, figS);
      return Object.assign(M, { env, els }); };
    const AP = TOY.appearance, low1 = (x) => x.charAt(0).toLowerCase() + x.slice(1);
    // the six cards hold every row of the appearance once, the hair's card first; three stand on each side of the fighter
    let shape = false;
    { const M = page(E.newRun(1), 1), rows = M.PARTS.flatMap((P) => P.rows);
      shape = M.PARTS.length === 6 && M.PARTS.filter((P) => P.side === 'L').length === 3 && M.PARTS.filter((P) => P.side === 'R').length === 3;
      ok(M.PARTS.length === 6 && new Set(M.PARTS.map((P) => P.id)).size === 6 && M.PARTS[0].id === 'hair' && M.PARTS[0].rows.length === 0 && M.PARTS.filter((P) => P.side === 'L').length === 3 && M.PARTS.filter((P) => P.side === 'R').length === 3, 'the fighter\'s cards are not six, three on each side, the hair first');
      ok(new Set(rows).size === rows.length && canon(rows.slice().sort()) === canon(Object.keys(M.ROW_OF).sort()) && rows.length === 14, 'a row of the appearance is in no card, or in two: ' + rows.join(' ')); }
    if (shape) {
    // a card's line ends beside its part, never on the fighter: where the page's own reading of a click finds no part, on the card's own side, and clear of the hair on show
    for (const z of [1, 1.3]) { const M = page(E.newRun(1), z);
      for (const [cw, ch] of [[860, 484], [1040, 585]]) for (const P of M.PARTS) for (const hw of [0.3, 0.45, 0.62]) { ends++; const at = M.lineEnd(P, hw), px = M.partPoint(at, cw, ch);
        ok(M.partAt(px[0], px[1], cw, ch) === '', `${P.name}: its line ends on the fighter (size ${z}, hair ${hw} wide)`);
        { const own = M.partPoint(P.at, cw, ch); ok(M.partAt(own[0], own[1], cw, ch) === '', `${P.name}: its own point is on the fighter, before the hair is counted (size ${z})`); }
        ok(P.side === 'L' ? px[0] < cw / 4 : px[0] > cw / 4, `${P.name}: its line ends on the far side of the fighter`);
        ok(at[1] <= 0 ? at[1] < -0.2 : Math.abs(at[0]) > hw, `${P.name}: its line ends inside hair ${hw} wide`);
        if (z === 1 && hw === 0.3) ok(px[0] > 8 && px[0] < cw / 2 - 8 && px[1] > 8 && px[1] < ch - 8, `${P.name}: its line ends outside the picture`); } }
    for (let seed = 1; seed <= 60; seed++) { const S = E.newRun(seed), M = page(S, 1); for (let lv = 0; lv <= T.formLevel.max; lv++) { const hw = M.hairWide(E.hairAt(S.fighter, lv)); widest = Math.max(widest, hw); ok(hw >= 0.3 && hw < 0.72, `seed ${seed} level ${lv}: the hair's width is read as ${hw}`);
      for (const P of M.PARTS) if (P.at[1] > 0) ok(Math.abs(M.lineEnd(P, hw)[0]) >= hw + 0.05 - 1e-9, `seed ${seed} level ${lv}: ${P.name}'s line ends inside the hair`); } }
    ok(widest > 0.42, 'no hair the toy makes is wider than a card\'s own point, so the lines were not tried against wide hair: ' + widest);
    // one card open at a time, the rest folded to a line that says what is chosen; a click opens a card, and a click on the open one folds it
    for (let seed = 1; seed <= 12; seed++) { const S = E.newRun(seed), M = page(S, 1), ap = E.appearanceOf(S.fighter);
      for (const open of ['hair', 'outfit', 'legs', 'face', 'body', 'stance', '']) { M.openPart = open; M.renderLook(); drawn++; const L = M.els.partsL.kids, R = M.els.partsR.kids, all = L.concat(R), where = `seed ${seed}, ${open || 'no'} card open`;
        ok(L.length === 3 && R.length === 3 && canon(L.map((c) => c.attrs['data-part'])) === canon(M.PARTS.filter((P) => P.side === 'L').map((P) => P.id)) && canon(R.map((c) => c.attrs['data-part'])) === canon(M.PARTS.filter((P) => P.side === 'R').map((P) => P.id)), `${where}: the cards are not three to the left and three to the right`);
        ok(all.filter((c) => /\bon\b/.test(c.attrs.class)).length === (open ? 1 : 0) && all.filter((c) => c.kids[0].attrs['aria-expanded'] === 'true').length === (open ? 1 : 0), `${where}: not just that one card is open`);
        for (const c of all) { const P = M.PARTS.find((x) => x.id === c.attrs['data-part']), isOpen = P.id === open, body = c.kids[1];
          ok(c.kids[0].tag === 'button' && c.kids[0].textContent.startsWith(P.name) && c.kids[0].attrs['aria-expanded'] === (isOpen ? 'true' : 'false'), `${where}: the ${P.name} card's heading does not name it or say whether it is open`);
          if (!isOpen) ok(body && body.attrs.class === 'sum' && body.textContent.length > 3 && !BADTEXT.test(body.textContent), `${where}: the folded ${P.name} card does not say what is chosen`);
          else if (P.id === 'hair') ok(body && body.attrs.class === 'pb' && body.kids.length >= 4 && body.kids.every((r) => r.attrs.class === 'fld') && body.kids[0].kids[0].textContent.startsWith('Style'), `${where}: the open Hair card does not start with the style, or has something other than rows of choices at base`);
          else ok(body && body.attrs.class === 'pb' && canon(body.kids.map((r) => r.dataset.look)) === canon(P.rows), `${where}: the open ${P.name} card does not hold its own rows`); } }
      // pressing: a folded card's heading opens it (and brings the fighter back into the picture), the open one's folds it, a click anywhere on a folded card opens it
      M.openPart = 'hair'; M.seeEnergy = true; M.renderLook(); M.els.partsR.kids[0].kids[0].on.click(); ok(M.openPart === 'face' && M.seeEnergy === false, `seed ${seed}: a press on a folded card's heading does not open it, or leaves the beam in the picture`);
      M.els.partsR.kids[0].kids[0].on.click(); ok(M.openPart === '', `seed ${seed}: a press on the open card's heading does not fold it`);
      M.els.partsL.kids[2].on.click({ target: { closest: () => null } }); ok(M.openPart === 'legs', `seed ${seed}: a click on a folded card does not open it`);
      // a choice pressed in an open card changes that row and no other
      M.openPart = 'outfit'; M.renderLook(); { const row = M.els.partsL.kids[1].kids[1].kids[0], b = row.kids[1].kids.find((x) => x.attrs['aria-pressed'] !== 'true'); b.on.click(); const e = M.env.edits[M.env.edits.length - 1];
        ok(e && canon(e) === canon(['look', 'outfit', 'top', b.attrs['data-id']]) && b.attrs['data-id'] !== ap.outfit.top, `seed ${seed}: a choice pressed in the Outfit card does not change the top`); } }
    // the folded line: the fighter's own picks, by name, and a colour's swatch beside its name
    for (let seed = 1; seed <= 60; seed++) { const S = E.newRun(seed), M = page(S, 1), ap = E.appearanceOf(S.fighter), w = E.appearanceWords(S.fighter), of = (list, id) => AP[list].find((o) => o.id === id), rgb = (o) => `rgb(${o.rgb.join(',')})`;
      const line = (id) => { const arr = M.sumOf(M.PARTS.find((P) => P.id === id), ap); return { txt: arr.map((k) => (typeof k === 'string' ? k : '')).join(''), sw: arr.filter((k) => typeof k !== 'string').map((k) => k.style.background) }; };
      const hs = E.hairOf(S.fighter), st = T.hair.styles.find((x) => x.id === hs.picks.style), hc = T.hair.colours.find((x) => x.id === hs.picks.colour), hl = line('hair');
      ok(hl.txt.startsWith(st.name) && hl.txt.endsWith(low1(hc.name)) && canon(hl.sw) === canon([rgb(hc)]) && (st.partings.length > 1) === hl.txt.includes(low1(T.hair.partings.find((x) => x.id === hs.picks.parting).name)), `seed ${seed}: the folded Hair card reads "${hl.txt}"`);
      const o = ap.outfit, ol = line('outfit'), none = o.extra === AP.extras[0].id;
      ok(ol.txt.startsWith(of('tops', o.top).name) && ol.txt.endsWith(`${low1(of('colours', o.main).name)} with ${low1(of('colours', o.trim).name)} trim`) && canon(ol.sw) === canon([rgb(of('colours', o.main)), rgb(of('colours', o.trim))]) && (none ? !/none/i.test(ol.txt) : ol.txt.includes(low1(of('extras', o.extra).name))), `seed ${seed}: the folded Outfit card reads "${ol.txt}"`);
      ok(line('legs').txt === of('legs', o.legs).name && line('legs').sw.length === 0, `seed ${seed}: the folded Legs card does not name the legs`);
      ok(line('face').txt === w.face && canon(line('face').sw) === canon([rgb(of('eyeColours', ap.face.eyeColour))]), `seed ${seed}: the folded Face card does not say the face, or its swatch is not the eyes' colour`);
      ok(line('body').txt === w.body && canon(line('body').sw) === canon([rgb(of('skins', ap.body.skin))]), `seed ${seed}: the folded Body card does not say the body, or its swatch is not the skin tone`);
      ok(line('stance').txt.includes(w.stance) && line('stance').txt.includes(w.title), `seed ${seed}: the folded Stance and title card does not say both`); }
    // a level picked under the fighter: its hair's card opens, and the fighter shows that level only as far as the run has reached; looking back, nothing but the picked level changes
    { const S = E.newRun(4), M = page(S, 1); S.run.level = 1; M.openPart = 'face'; M.seeEnergy = true; M.pickLevel(3);
      ok(M.hairTarget === 3 && M.viewLevel === 1 && M.openPart === 'hair' && M.seeEnergy === false && M.env.renders === 1, 'picking a level does not open the hair\'s card, or shows a level the run has not reached');
      const note = () => { const b = M.els.partsL.kids[0].kids[1], k = b && b.kids[0]; return k && typeof k === 'object' ? k : { textContent: '', attrs: {} }; };
      M.renderLook(); ok(/not reached in this run yet/.test(note().textContent), 'the hair\'s card does not say that the level being dressed is not reached yet');
      M.pickLevel(1); M.renderLook(); ok(M.viewLevel === 1 && note().attrs.class === 'hint' && !/not reached/.test(note().textContent), 'a reached level is said to be not reached, or the level\'s card has lost its note');
      M.pickLevel(0); ok(M.viewLevel === 0 && M.hairTarget === 0, 'picking Base does not show the base');
      M.snap = 0; M.openPart = 'face'; M.pickLevel(2); ok(M.hairTarget === 2 && M.openPart === 'face' && M.viewLevel === 0, 'looking back at an old fighter, a level picked moves today\'s cards'); }
    // when the fighter stands in the middle: on the Fighter tab, with no cards open, no fight's note up and no old fighter on show
    { const M = page(E.newRun(1), 1), is = (o) => { M.tab = o.tab || 'fighter'; M.cards = o.cards || null; M.pending = o.pending || null; M.snap = o.snap === undefined ? -1 : o.snap; return M.midNow(); };
      ok(is({}) === true && is({ tab: 'campaign' }) === false && is({ tab: 'play' }) === false && is({ cards: [1] }) === false && is({ pending: { id: 1 } }) === false && is({ snap: 0 }) === false, 'the fighter is put in the middle at the wrong times'); }
    // a click on a part of the fighter opens that part's card; not while cards are open, an old fighter is on show, or another tab is up
    { const M = page(E.newRun(1), 1), go = (part, o) => { M.tab = (o && o.tab) || 'fighter'; M.cards = (o && o.cards) || null; M.snap = o && o.snap !== undefined ? o.snap : -1; M.openPart = 'body'; M.seeEnergy = true; M.jumpTo(part); return M.openPart + (M.seeEnergy ? '+beam' : ''); };
      ok(go('hair') === 'hair' && go('face') === 'face' && go('top') === 'outfit' && go('legs') === 'legs' && go('') === 'body', 'a click on a part of the fighter does not open that part\'s card');
      ok(go('face', { cards: [1] }) === 'body+beam' && go('face', { snap: 0 }) === 'body+beam' && go('face', { tab: 'play' }) === 'body+beam', 'a click on the fighter opens a card while cards are open, an old fighter is on show or another tab is up'); }
    // the right-hand column as a drawer: opened at the section asked for only where the fighter is in the middle of a wide window; Close and Escape put it away and hand the keys back
    { const src = cutOut('function openDrawer(', "$('bSheet').onclick"), esc = (html.match(/window\.addEventListener\('keydown', (\(e\) => \{ if \(e\.key !== 'Escape'\) return;[^\n]*\})\);\n/) || [])[1]; ok(!!src && !!esc, 'the right-hand column can no longer be opened from its buttons, or Escape no longer closes it');
      if (src && esc) { const run = (mid, wide) => { const els = {}, $ = (id) => els[id] || (els[id] = Object.assign(new El('details', { id }), { sub: new El('summary') })), from = new El('button'), log = { tabs: 0, help: 0 };
          const D = new Function('$', 'midNow', 'wideMid', 'renderTabs', 'help', `let drawer = false, drawerFrom = null;\n${src}\nconst key = ${esc};\nreturn { openDrawer, closeDrawer, key, get drawer() { return drawer; } };`)($, () => mid, () => wide, () => { log.tabs++; }, () => { log.help++; });
          return { D, els, from, log, $ }; };
        { const r = run(true, true); r.D.openDrawer('dRun', r.from); ok(r.D.drawer === true && r.els.dRun.open === true && r.els.dRun.sub.focused === 1 && r.log.tabs === 1, 'a button does not open the right-hand column at its section');
          r.D.closeDrawer(); ok(r.D.drawer === false && r.from.focused === 1 && r.log.tabs === 2, 'Close does not put the column away, or does not hand the keys back to the button');
          r.D.openDrawer('unlockBox', r.from); r.$('help').style.display = 'flex'; r.D.key({ key: 'Escape' }); ok(r.D.drawer === true && r.log.help === 1, 'Escape closes the column from behind the help');
          r.$('help').style.display = 'none'; r.D.key({ key: 'a' }); ok(r.D.drawer === true, 'any key closes the column'); r.D.key({ key: 'Escape' }); ok(r.D.drawer === false, 'Escape does not close the column'); }
        { const r = run(true, false); r.D.openDrawer('fbBox', r.from); ok(r.D.drawer === false && r.els.fbBox.open === true, 'in a narrow window the column is treated as a drawer, or its section does not open'); }
        { const r = run(false, true); r.D.openDrawer('fbBox', r.from); ok(r.D.drawer === false && r.els.fbBox.open === true, 'off the Fighter tab the column is treated as a drawer'); } } }
    }
  }
  // the layout, as the page writes it: the fighter held in the middle while the cards scroll, the picture cut to the fighter's half and slid to the beam's half,
  // the row of levels under the fighter, the column put away behind three buttons, and no word left pointing at the boxes that are gone
  ok(html.includes('#fighterRow, #midCol { display:contents; }') && /#left\.mid #midCol \{[^}]*position:sticky; top:0; \}/.test(html) && /#left\.mid #fighterRow \{ display:grid; grid-template-columns:minmax\(250px,430px\) var\(--stageW\) minmax\(250px,430px\);/.test(html), 'the fighter is not held in the middle between two columns of cards');
  ok(/#left\.mid #view > #stage \{[^}]*width:200%;/.test(html) && html.includes('#left.mid.energy #view > #stage { transform:translateX(-50%); }') && /#left\.mid #view \{[^}]*aspect-ratio:8 \/ 9;[^}]*overflow:hidden;/.test(html), 'the picture in the middle is not cut to the fighter, or does not move to the beam and blast');
  { const at = ['<div id="fighterRow"><div id="midCol">', '<div id="view" role="tabpanel">', '<div id="under">', 'id="bSeeFighter">Fighter</button><button type="button" id="bSeeEnergy">Beam and blast</button>', '<div id="nameMid"></div>', '<div id="strip"></div>', '<div id="partsL"></div>', '<div id="partsR"></div>', '<svg id="lines" aria-hidden="true"></svg>', '<div id="toast"></div>'].map((x) => html.indexOf(x));
    ok(at.every((x, i) => x > 0 && (i === 0 || x > at[i - 1])), 'the fighter, what stands under it (the picture\'s switch, the name, the row of levels) and the two columns of cards are not laid out in that order: ' + at.join(' ')); }
  ok(html.includes("if (ticks % 3 === 0) drawLines();") && html.includes("const p = partPoint(lineEnd(P, hw), B.width, B.height),") && html.includes('#left.mid #lines { display:block; position:absolute; left:0; top:0; width:100%; height:100%; pointer-events:none;'), 'the lines from the cards are not drawn, do not follow the fighter, or can be clicked');
  ok(/#app\.mid #side \{ display:none; position:fixed;/.test(html) && html.includes('#app.mid.drawer #side { display:block; }') && ['bSheet', 'bRun', 'bUnlocks'].every((id) => html.includes(`id="${id}" aria-controls="side"`)) && html.includes('<details open id="dSheet"><summary>The sheet</summary>') && html.includes('<div id="drawerTop"><button type="button" id="bDrawerClose">Close</button></div>'), 'the right-hand column is not put away behind its three buttons on the Fighter tab, or has no Close');
  ok(html.includes("const home = mid && wideMid() ? $('nameMid') : $('nameHome'); if ($('nameRow').parentNode !== home) home.append($('nameRow'));") && html.includes('<div id="nameHome"><div id="nameRow">'), 'the fighter\'s name is not typed under the fighter when the fighter is in the middle');
  ok(!/id="(hairBox|lookBox|hair|lookCtl)"/.test(html) && !/Under <b>Appearance<\/b>/.test(html) && html.includes('On this tab the sheet, the run and Unlocks are behind buttons at the top right.'), 'the help still points at boxes that are gone, or does not say where the column went');
  ok(html.includes('<span class="long">Click the hair, face, top or legs to change them</span><span class="short">Click a part to change it</span>') && html.includes('#left.mid #partTip { left:auto !important; top:auto !important; right:calc(50% + 8px); bottom:8px; }'), 'the tip on the picture is not kept clear of the fighter\'s head');
  console.log(`sitting 11: six cards drawn in ${drawn} states, ${ends} line ends tried against the fighter, 240 heads of hair measured (the widest ${widest.toFixed(2)}), 360 folded lines read, the drawer opened and closed 7 ways`); }
// 28. Sitting 12: sooner (Game Design's rulings of 19 December 2026, section 10.1, after the owner's note that nobody should have to play a hundred games).
//     A level brings its look; an open level is offered at any place; at a place you may ask for one thing it teaches; the tree's reward is a perk at
//     every level; the toy's own player goes after one build and asks for it. A change of kind that was asked for does not use up the visit (ruling 10.4),
//     and Game Design's line on it is held here. A first playthrough by the same clicks is what the eleventh sitting gave.
{ const WISH = E.WISH, HAIR = TOY.tracks.hair, others = (tid) => (tid === 'style' ? T.style.styles : tid === 'special' ? T.special.bases : tid === 'grabs' ? E.byId(T.grabs.slots, 'catch').parts : T[tid].frames).length - 1;
  const headOf = (f, tid) => { const p = f.build.picks; return tid === 'style' ? p.style.base : tid === 'special' ? p.special.base : tid === 'grabs' ? p.grabs.map((g) => g.catch).sort().join('+') : p[tid].frame; };
  const atLevel = (seed, lv, eng) => { const X = eng || E, S = X.newRun(seed); S.run.playthrough = lv + 1; S.run.feat = true; for (let i = 0; i < lv; i++) { const c = X.offer(S, 'dojo')[0]; if (!c || c.track !== 'formLevel' || !X.take(S, c)) return null; } return S; };
  const follows = (run) => canon(run.looks) === canon([0, 1, 2].map((i) => i < run.level));
  // a level brings its look
  let dealt = 0;
  for (const seed of [3, 11, 29]) for (let lv = 1; lv <= 3; lv++) { const S = atLevel(seed, lv); ok(!!S && S.run.level === lv && follows(S.run), `seed ${seed}: reaching level ${lv} did not bring its look, or brought another level's`); if (!S) continue;
    const st = E.byId(HAIR.styles, E.hairOf(S.fighter).picks.style);
    ok(st.shapes.every((q) => !E.shutAt(S.run, lv, q.id || q, st.id)) && !E.shutAt(S.run, lv, 'tune', st.id) && !E.shutAt(S.run, lv, 'glow_' + HAIR.glowMax, st.id), `seed ${seed}: at level ${lv} one of its own shapes, its sliders or the bright glow is still shut`);
    if (lv < 3) ok(/reach transformation level/.test(E.shutAt(S.run, lv + 1, 'tune', st.id)), `seed ${seed}: level ${lv + 1}'s sliders are open before the level is reached`);
    let look = 0, tree = 0; for (let v = 0; v < 25; v++) for (const c of E.offer(S, 'dojo')) { dealt++; if (c.track === 'tree') { tree++; if (c.kind === 'look') look++; } }
    ok(tree > 0 && look === 0, `seed ${seed}, level ${lv}: the Dojo still deals a Look branch (${look} of ${tree} branch cards)`);
    ok(E.treeOf(S).every((r) => r.look === r.open), `seed ${seed}: the tree shows a look that does not go with its level`); }
  { const S4 = E.newRun(4); S4.run.playthrough = 2; S4.run.feat = true; const c = E.offer(S4, 'dojo')[0]; ok(c && c.track === 'formLevel' && c.lines.some((l) => /Its look is yours to change at once/.test(l)) && c.lines.some((l) => /a Size and a Perk branch/.test(l)) && !c.lines.some((l) => /a Look, a Size/.test(l)), 'a new level\'s card does not say its look comes with it'); }
  // a loaded file's looks follow its level, whatever it says about branches
  { const S = atLevel(7, 2), ex = JSON.parse(JSON.stringify(E.exportState(S))); ex.toy.looks = [false, false, true]; const im = E.importState(ex); ok(im.ok && im.state.run.level === 2 && canon(im.state.run.looks) === '[true,true,false]', 'a loaded file\'s looks do not follow its level');
    const ex0 = JSON.parse(JSON.stringify(E.exportState(E.newRun(7)))); ex0.toy.looks = [true, true, true]; const im0 = E.importState(ex0); ok(im0.ok && canon(im0.state.run.looks) === '[false,false,false]', 'a file at level 0 loaded with a look open'); }
  // the tree's reward: a perk at every level, and nothing that comes by itself
  { const u = TOY.unlocks.rewards.find((x) => x.id === 'u_tree'); ok(!!u && u.name === 'Take a perk at every level' && u.when.perks === 3 && u.when.looks === undefined && canon(u.gives) === '["title_keeper"]', 'the tree\'s reward is not "Take a perk at every level", or lost its title');
    const S = atLevel(9, 3); ok(!!S && follows(S.run) && !S.run.unlocked.includes('u_tree'), 'reaching level 3 with its three looks earned the tree\'s reward by itself');
    if (S) { S.fighter.build.tune.perks = [{ level: 1, track: E.BUILD[0] }, { level: 2, track: E.BUILD[1] }]; E.earn(S); ok(!S.run.unlocked.includes('u_tree'), 'two perks earned the reward for a perk at every level');
      S.fighter.build.tune.perks = [{ level: 1, track: E.BUILD[0] }, { level: 1, track: E.BUILD[1] }, { level: 2, track: E.BUILD[2] }]; E.earn(S); ok(!S.run.unlocked.includes('u_tree'), 'three perks on two levels earned the reward for a perk at every level');
      S.fighter.build.tune.perks = [{ level: 1, track: E.BUILD[0] }, { level: 2, track: E.BUILD[1] }, { level: 3, track: E.BUILD[2] }]; E.earn(S); ok(S.run.unlocked.includes('u_tree') && E.isOpen(S.run, 'title_keeper'), 'a perk at every level did not earn its reward'); } }
  // an open level is offered at any place; never in a first playthrough; level 1 never without its feat
  { let none1 = 0, noFeat = 0, first = 0, tried = 0;
    for (let seed = 1; seed <= 20; seed++) for (const v of TOY.venues) { if (E.offer(E.newRun(seed), v.id).some((c) => c.track === 'formLevel')) none1++;
      const B = E.newRun(seed); B.run.playthrough = 2; if (E.offer(B, v.id).some((c) => c.track === 'formLevel')) noFeat++;
      const C = E.newRun(seed); C.run.playthrough = 2; C.run.feat = true; const cs = E.offer(C, v.id); tried++; if (cs.length === 3 && cs[0].track === 'formLevel' && cs.filter((c) => c.track === 'formLevel').length === 1) first++; }
    ok(none1 === 0, `a level was offered in a first playthrough (${none1} deals)`); ok(noFeat === 0, `level 1 was offered without its feat (${noFeat} deals)`);
    ok(first === tried && tried === 60, `only ${first} of ${tried} places offered an open level, as the first of their three cards`); ok(TOY.tracks.formLevel.anyPlace === true, 'the data no longer says any place offers an open level'); }
  // asking: three cards of the one thing, other kinds first, no glimpse and no wildcard, the level's card kept, the same ask the same cards
  let asks = 0;
  { let wrong = 0, wild = 0, level = 0, few = 0, three = 0, of3 = 0, twice = 0; const lens = new Set();
    for (let seed = 1; seed <= 20; seed++) for (const v of TOY.venues) for (const S of [E.newRun(seed), atLevel(seed, 1)]) { if (S.run.level) S.run.playthrough = 3;
      for (const tid of E.askable(S, v.id)) { const A = JSON.parse(JSON.stringify(S)), B = JSON.parse(JSON.stringify(S)), cs = E.ask(A, v.id, tid), again = E.ask(B, v.id, tid); asks++; if (!cs) { wrong++; continue; }
        const lead = cs.filter((c) => c.track === 'formLevel' || c.track === 'tree'), mine = cs.filter((c) => !lead.includes(c)); lens.add(lead.length);
        if (mine.length !== 3 || mine.some((c) => c.track !== tid || c.track2)) wrong++; if (cs.some((c) => c.wild || c.glimpse)) wild++;
        if (E.canUnlock(A.run) !== lead.some((c) => c.track === 'formLevel')) level++; if (canon(cs.map((c) => c.key || c.title)) !== canon((again || []).map((c) => c.key || c.title))) twice++;
        if (WISH.includes(tid)) { const k = new Set(mine.map((c) => headOf(c.next.fighter, tid)).filter((h) => h !== headOf(A.fighter, tid))).size; if (k < Math.min(2, others(tid))) few++; if (others(tid) >= 3) { of3++; if (k === 3) three++; } } } }
    ok(wrong === 0, `${wrong} asked-for deals were not three cards of the one thing asked for`); ok(wild === 0, `${wild} asked-for deals held a glimpse or a wildcard`); ok(level === 0, `${level} asked-for deals dropped the open level's card, or added one`);
    ok(few === 0, `${few} asked-for deals did not lead with other kinds`); ok(of3 > 300 && three >= of3 * 0.9, `only ${three} of ${of3} asked-for deals with three other kinds to show showed three`); ok(twice === 0, `${twice} asks gave different cards the second time, from the same state`);
    ok(lens.has(0) && lens.has(1) && lens.has(2), 'the asks never met a deal with a level and a branch beside the three');
    const S = E.newRun(5); ok(E.ask(S, 'temple', 'grabs') === null && E.ask(S, 'dojo', 'formLevel') === null && E.ask(S, 'dojo', 'formLooks') === null && E.ask(S, 'nowhere', 'style') === null && !E.askable(S, 'dojo').includes('formLooks'), 'a place was asked for a thing it does not teach, for a level, or for a level\'s look before any level');
    ok(E.askable(atLevel(5, 1), 'dojo').includes('formLooks') && canon(E.askable(S, 'temple')) === canon(E.byId(TOY.venues, 'temple').tracks), 'what a place can be asked for is not what it teaches'); }
  // on the route: free, once a visit; a dismiss brings more of it, none seen before; the fourth card is of it too; nothing of it is kept once the stop is left
  const toPlace = (X, seed, want) => { const S = X.newRun(seed); for (let g = 0; g < 14; g++) { const ids = X.reachable(S.run); if (!ids.length) return null; const id = ids.find((x) => X.nodeOf(S.run, x).type === want); if (id) return { S, r: X.enter(S, id, 'plain') }; X.enter(S, ids[g % ids.length], 'plain'); X.finish(S, null); } return null; };
  const TOY2 = JSON.parse(JSON.stringify(TOY)); TOY2.ask.keepsVisit = !TOY.ask.keepsVisit; const E2 = ENGINE(CAT, TOY2), ENDS = TOY.ask.keepsVisit ? E2 : E, KEEPS = TOY.ask.keepsVisit ? E : E2;
  let stops = 0;
  for (const X of [ENDS, KEEPS]) for (let seed = 1; seed <= 40 && stops < 400; seed++) { const at = toPlace(X, seed, seed % 2 ? 'temple' : 'lab'); if (!at) continue; const S = at.S, type = at.r.node.type, coins = S.run.coins; stops++;
    const a = X.ask(S, type, 'special'); ok(!!a && S.run.coins === coins && X.askedAt(S) === 'special', `seed ${seed}: asking on the route cost coins, or was not noted`); if (!a) continue;
    ok(X.ask(S, type, 'signature') === null && X.ask(S, type, 'special') === null, `seed ${seed}: a place was asked twice in one visit`);
    S.run.coins = 30; ok(X.dismiss(S), 'a dismiss after asking was refused'); const b = X.offerAgain(S, type, false), seen = new Set(a.map((c) => c.key));
    ok(b.length >= 3 && b.filter((c) => c.track === 'special').length === 3 && !b.some((c) => c.wild || c.glimpse), `seed ${seed}: after a dismiss the place no longer deals what was asked for`);
    ok(!b.some((c) => c.key && seen.has(c.key)), `seed ${seed}: a dismiss after asking brought back a card already seen`);
    const c4 = X.fourth(S, b); ok(!!c4 && c4.track === 'special' && !seen.has(c4.key) && !b.some((c) => c.key === c4.key), `seed ${seed}: the fourth card after asking is not another of what was asked for`);
    const kind = b.find((c) => c.track === 'special' && headOf(c.next.fighter, 'special') !== headOf(S.fighter, 'special') && X.canTake(c)); if (!kind) continue;
    const went = X.take(S, kind);
    if (X === ENDS) { ok(went === true, `seed ${seed}: with the switch off, an asked-for card did not end the visit as any card does`); X.finish(S, kind.title); }
    else { ok(went === 'more' && !!X.atPlace(S.run) && X.askedAt(S) === null && X.ask(S, type, 'signature') === null, `seed ${seed}: with the switch on, an asked-for change of kind used up the visit, or the place could be asked again`);
      const usual = X.offerAgain(S, type, false); ok(usual.length === 3 && new Set(usual.map((c) => c.track)).size > 1, `seed ${seed}: after the asked-for card the place did not lay out its usual three`);
      const c2 = usual.find((c) => X.canTake(c)); ok(!c2 || X.take(S, c2) === true, `seed ${seed}: the second card of a visit kept the visit open again`); X.finish(S, c2 ? c2.title : kind.title); }
    const st = S.run.map.steps[S.run.map.steps.length - 1] || S.run.history[S.run.history.length - 1].steps.slice(-1)[0];
    ok(st.closed && !('asked' in st) && !('seen' in st) && !('askUsed' in st), `seed ${seed}: a stop that was left still says what was asked there`); }
  ok(stops >= 40, `only ${stops} stops at a place were reached to try asking on the route`);
  // the promise on the page (Legal, RL-418 and RL-419): after asking, no deal brings back a card this visit has already shown without saying so. The
  // visit's cards are the place's usual three shown before the ask, every asked-for deal, every dismiss and the fourth card; in practice the same thing
  // asked again keeps the list, and so does asking for another thing between. When a place has no more of the thing, what comes back is tagged, and
  // nothing is tagged that is new.
  let promised = 0;
  { let silent = 0, short = 0, early = 0, late = 0, plain = 0, again2 = 0;
    const see = (cs, seen) => { for (const c of cs) if (c.key) seen.add(c.key); };
    const note = (tid, n, cs, seen) => { const mine = cs.filter((c) => c.track === tid); promised++; if (n < 9 && mine.length < 3) short++;
      for (const c of mine) { if (seen.has(c.key) !== !!c.again) silent++; if (c.again) { if (n <= 1) early++; else late++; } } see(cs, seen); };
    for (let seed = 1; seed <= 8; seed++) for (const v of TOY.venues) {
      const S0 = E.newRun(seed); if (E.offer(JSON.parse(JSON.stringify(S0)), v.id).some((c) => c.again)) plain++;
      for (const tid of E.askable(S0, v.id)) { const S = JSON.parse(JSON.stringify(S0)), list = [], seen = new Set(); see(E.offer(S, v.id, null, list), seen);
        note(tid, 0, E.ask(S, v.id, tid, list), seen); for (let n = 1; n <= 3; n++) { E.dismiss(S); note(tid, n, E.offerAgain(S, v.id, false, tid, list), seen); }
        const other = E.askable(S, v.id).find((x) => x !== tid); if (other) see(E.ask(S, v.id, other, list), seen); const back = E.ask(S, v.id, tid, list); again2 += back.filter((c) => c.again).length; note(tid, 5, back, seen); }
      const at = toPlace(E, seed, v.id); if (!at) continue;
      for (const tid of E.askable(at.S, v.id)) { const S = JSON.parse(JSON.stringify(at.S)), seen = new Set(); see(at.r.cards, seen); S.run.coins = 99; let cs = E.ask(S, v.id, tid); note(tid, 0, cs, seen); E.dismiss(S); cs = E.offerAgain(S, v.id, false); note(tid, 1, cs, seen);
        const c4 = E.fourth(S, cs); if (c4) note(tid, 9, [c4], seen); for (let n = 2; n <= 3; n++) { E.dismiss(S); const all = E.offerAgain(S, v.id, !!E.atPlace(S.run).fourth), mine = all.filter((c) => c.track === tid); note(tid, n, mine.slice(0, 3), seen); note(tid, 9, mine.slice(3), seen); see(all, seen); } } }
    ok(silent === 0, `${silent} cards came back without saying so, or said so when they were new, counting the place's usual three and an ask repeated in practice`); ok(short === 0, `${short} deals after asking were short of three cards of the thing`);
    ok(early === 0, `${early} cards were tagged as back on the ask itself or on a first dismiss, when every place still has new ones`); ok(late > 0 && again2 > 0, 'no place ever ran out of new cards, on a third dismiss or on a repeated ask, so the tag was never tried');
    ok(plain === 0, `${plain} deals nobody asked for held a card tagged as back`);
    // the place's usual cards are on the route's list from the moment the stop is entered
    const at = toPlace(E, 3, 'temple'); ok(!!at && Array.isArray(at.S.run.map.steps[at.S.run.map.steps.length - 1].seen) && at.S.run.map.steps[at.S.run.map.steps.length - 1].seen.length === at.r.cards.filter((c) => c.key).length, 'a stop on the route does not list its usual cards as seen'); }
  // "This place has no more of it that you have not seen" (Legal, RL-421): when a card comes back tagged, the place has truly run out. A long search
  // from the state before that deal finds no new card beyond the ones the deal laid. And once out, the place does not search all over again.
  { let tagged = 0, left = 0, twice = 0;
    for (const [seed, vid, tid] of [[1, 'temple', 'finisherEnergy'], [2, 'lab', 'finisherMelee'], [3, 'temple', 'signature'], [4, 'dojo', 'grabs'], [5, 'lab', 'finisherEnergy'], [6, 'lab', 'signature'], [7, 'dojo', 'finisherMelee'], [8, 'temple', 'finisherEnergy'], [9, 'lab', 'grabs'], [10, 'temple', 'signature'], [11, 'dojo', 'finisherMelee'], [12, 'lab', 'finisherEnergy']]) {
      const at = toPlace(E, seed, vid); if (!at) continue; const S = at.S, seen = new Set(at.r.cards.map((c) => c.key).filter(Boolean)); S.run.coins = 99; let cs = E.ask(S, vid, tid); for (const c of cs) if (c.key) seen.add(c.key);
      for (let n = 1; n <= 6; n++) { const before = JSON.parse(JSON.stringify(S)), was = new Set(seen), d0 = S.run.draws; E.dismiss(S); cs = E.offerAgain(S, vid, false); const used = S.run.draws - d0;
        if (cs.some((c) => c.again)) { tagged++; const laid = new Set(cs.filter((c) => !c.again).map((c) => c.key)); let more = 0; for (let i = 0; i < 1500; i++) for (const c of E.deal(before, vid, [tid], 1, {})) if (c.key && !was.has(c.key) && !laid.has(c.key)) more++; if (more) left++;
          const d1 = S.run.draws; E.dismiss(S); E.offerAgain(S, vid, false); if (S.run.draws - d1 > used / 3) twice++; break; }
        for (const c of cs) if (c.key) seen.add(c.key); } }
    ok(tagged >= 6, `only ${tagged} of twelve visits ran a place out of new cards, to try the line against`); ok(left === 0, `on ${left} of ${tagged} deals with a card back the place still had a new card it did not lay: the line "no more of it" was not true`);
    ok(twice === 0, `on ${twice} of ${tagged} visits a place that had run out searched all over again on the next dismiss`);
    ok(TOY.ask.search >= 500 && TOY.ask.searchPerSeen >= 20, 'the data lets a place give up its search for a new card too soon'); }
  // with the switch on, a card that changes no kind is the visit's card as ever (a finisher has two other kinds, so the third card is no change of kind)
  { let plain = 0; for (let seed = 1; seed <= 30 && plain < 5; seed++) { const at = toPlace(KEEPS, seed, 'lab'); if (!at) continue; const S = at.S, a = KEEPS.ask(S, 'lab', 'finisherEnergy'); if (!a) continue;
      const c = a.find((x) => x.track === 'finisherEnergy' && headOf(x.next.fighter, 'finisherEnergy') === headOf(S.fighter, 'finisherEnergy') && KEEPS.canTake(x)); if (!c) continue; plain++; ok(KEEPS.take(S, c) === true, `seed ${seed}: a card that changed no kind kept the visit open`); }
    ok(plain >= 3, 'no asked-for deal held a card that changes no kind, to try the switch against'); }
  // the build the toy's own player goes after: six picks from the toy's lists, none of them the starter's, the same for a seed, kept in a file by id only
  { let bad = 0, held = 0, differ = 0; for (let seed = 1; seed <= 60; seed++) { const S = E.newRun(seed), w = E.wishOf(S); if (w.length !== 6 || w.some((x) => !x.name || BADTEXT.test(x.name) || !WISH.includes(x.track))) bad++; held += w.filter((x) => x.held).length; if (canon(S.run.wish) !== canon(E.newRun(seed).run.wish)) differ++; }
    ok(bad === 0 && held === 0 && differ === 0, `the wanted build is not six named picks (${bad}), or holds something a new fighter has (${held}), or is not the same for a seed (${differ})`);
    ok(new Set(Array.from({ length: 60 }, (_, i) => canon(E.newRun(i + 1).run.wish))).size > 40, 'sixty seeds want hardly any different builds');
    const S = E.newRun(12); for (let p = 0; p < 2; p++) E.autoPlaythrough(S); const ex = JSON.parse(JSON.stringify(E.exportState(S))), keep = ex.toy.wish.special;
    ex.toy.wish = { style: '<b>x</b>', special: keep, signature: 7, grabs: 'hold_clinch' }; ex.toy.history[0].got = 99; ex.toy.history[1].got = 'six'; const im = E.importState(ex);
    ok(im.ok && im.state.run.wish.special === keep && E.wishOf(im.state).every((x) => x.name && !/[<>]/.test(x.name)) && WISH.every((tid) => typeof im.state.run.wish[tid] === 'string'), 'a file\'s wanted build was not read by id, or an unknown id was kept');
    ok(im.ok && im.state.run.history[0].got === 6 && !('got' in im.state.run.history[1]), 'a file\'s count of wanted picks was kept out of range, or as a word');
    ok(E.paceWords(S).length >= 2 && E.paceWords(S).every((l) => l && !BADTEXT.test(l) && !/[<>]/.test(l)) && /holds \d of the 6/.test(E.paceWords(S)[1]), 'the lines on what arrived when are broken'); }
  // the toy's own player: its looks and levels stay together, it never gives up what it was after, and it has its build soon
  let arrived = 0, plays = 0;
  { const SEEDS = 40; let apart = 0, back = 0, off = 0, asked = 0; const when = [];
    for (let seed = 1; seed <= SEEDS; seed++) { const S = E.newRun(seed); let last = 0, got = null;
      for (let p = 1; p <= 8; p++) { const t0 = S.run.taken.length; E.autoPlaythrough(S); plays++; if (!follows(S.run)) apart++; const e = S.run.history[S.run.history.length - 1]; if (e.got < last) back++; last = e.got; if (e.got !== E.wishHeld(S)) off++; if (got === null && e.got === 6) got = p; }
      when.push(got === null ? 99 : got); const said = /All 6 were held by the end of playthrough (\d+)\./.exec(E.paceWords(S).join(' ')); if ((said ? +said[1] : null) !== got) off++; }
    arrived = when.filter((p) => p <= 5).length;
    ok(apart === 0, `${apart} playthroughs by the rule ended with a look and its level apart`); ok(back === 0, `the toy's own player gave up something it was after (${back} playthroughs)`); ok(off === 0, `${off} playthroughs' count of wanted picks is not the fighter's, or the page's line on it is wrong`);
    ok(arrived >= SEEDS * 0.8, `the toy's own player has the build it wanted by playthrough 5 on only ${arrived} of ${SEEDS} seeds: asking is not getting it there`);
    const med = when.slice().sort((a, b) => a - b)[SEEDS >> 1]; ok(med <= 4, `half the seeds have the wanted build only by playthrough ${med}`); }
  // Game Design's line (ruling 10.4): a player who chases a build stays within 3 build points of one who does not, beats the boss within 10 points
  // as often, and reaches level 3 as soon. The one who does not is the same rule on an engine whose player wants nothing.
  let lineSays = '';
  { const SEEDS = 60, PL = 12, T0 = JSON.parse(JSON.stringify(TOY)); T0.ask.wish = []; const E0 = ENGINE(CAT, T0);
    const play = (X) => { const sp = Array(PL).fill(0), l3 = []; let boss = 0, short = 0; for (let seed = 1; seed <= SEEDS; seed++) { const S = X.newRun(seed); let at = 99; for (let p = 0; p < PL; p++) { const e = X.autoPlaythrough(S); sp[p] += X.spendOf(S.fighter) / SEEDS; if (e.boss === 'won') boss++; if (at === 99 && S.run.level >= 3) at = p + 1; } l3.push(at); if (X.wishHeld(S) < X.WISH.length) short++; } l3.sort((a, b) => a - b); return { sp, boss: 100 * boss / (SEEDS * PL), short, half: l3[SEEDS >> 1], nine: l3[Math.floor(SEEDS * 0.9)] }; };
    const A = play(E), B = play(E0), gap = Math.max(...A.sp.map((x, i) => B.sp[i] - x));
    ok(E0.WISH.length === 0 && E0.wishHeld(E0.newRun(3)) === 0 && !E0.newRun(3).run.history.length, 'the player who chases nothing still wants something');
    ok(TOY.ask.keepsVisit === true, 'the switch is off: Game Design ruled that a change of kind you asked for does not use up the visit');
    ok(A.short === 0, `on ${A.short} of ${SEEDS} seeds the toy's own player still lacks something it wanted after ${PL} playthroughs`);
    ok(gap <= 3, `a player who chases a build falls ${gap.toFixed(1)} build points behind one who does not; Game Design's line is 3`);
    ok(A.boss >= B.boss - 10, `a player who chases a build beats the boss ${A.boss.toFixed(0)}% of the time against ${B.boss.toFixed(0)}%; Game Design's line is within 10 points`);
    ok(A.half <= B.half && A.nine <= B.nine, `a player who chases a build reaches level 3 by playthrough ${A.half} (nine in ten by ${A.nine}) against ${B.half} (${B.nine}); Game Design's line is as soon`);
    lineSays = `at most ${Math.max(0, gap).toFixed(1)} build points behind, the boss beaten ${A.boss.toFixed(0)}% against ${B.boss.toFixed(0)}%, level 3 by playthrough ${A.half} then ${A.nine} against ${B.half} then ${B.nine}`; }
  // a first playthrough by the same clicks, with nothing asked, is what the eleventh sitting's build gave: fingerprints taken from that build, the wanted build and its count left out
  { const FIRST = [278158055, 230311270, 3460255930, 2407020499, 279282681, 37387052, 283958764, 1764475265, 2513856956, 1751580775], fnv = (s) => { let h = 2166136261; for (const ch of s) h = Math.imul(h ^ ch.charCodeAt(0), 16777619) >>> 0; return h; }, ENDS3 = ['plain', 'energy', 'melee'], DROP = ['district', 'mark', 'name', 'wish', 'got', 'dealt'];      // 'dealt' and the rival's answers came after that build: the second playthrough's fresh deal is left out, so the first playthrough itself is still held to the eleventh's
    FIRST.forEach((pin, i) => { const seed = i + 1, S = E.newRun(seed);
      for (let c = 0; c < 40 && S.run.history.length < 1; c++) { const ids = E.reachable(S.run); if (!ids.length) break; const r = E.enter(S, ids[(seed + c) % ids.length], ENDS3[(seed + c * 2) % 3]); let took = null; if (r.cards.length && (seed + c) % 3) { const cd = r.cards.find((x) => E.canTake(x)); if (cd) { E.take(S, cd); took = cd.title; } } E.finish(S, took); }
      ok(S.run.history.length === 1 && fnv(JSON.stringify(S, (kk, v) => (DROP.includes(kk) ? undefined : kk === 'counters' ? [] : v))) === pin, `seed ${seed}: a first playthrough by the same clicks, with nothing asked, is no longer what the eleventh sitting's build gave`); }); }
  // the page: the row that asks, cut out of the page and run on a stand-in for it
  { const cutOut = (from, to) => { const a = html.indexOf(from), b = a < 0 ? -1 : html.indexOf(to, a); return a >= 0 && b > a ? html.slice(a, b) : ''; }, src = cutOut('function askRow(onRoute) {', 'function renderOffer() {'); ok(!!src, 'the page has no row that asks');
    if (src) { const clicked = [];
      class El { constructor(tag, attrs) { this.tag = tag; this.kids = []; this.on = {}; this.text = ''; for (const k in (attrs || {})) if (k.startsWith('on')) this.on[k.slice(2)] = attrs[k]; } append(...k) { this.kids.push(...k); } set textContent(v) { this.text = v; this.kids = []; } get textContent() { return this.text + this.kids.map((k) => (typeof k === 'string' ? k : k.textContent)).join(''); } }
      const h = (tag, attrs, ...kids) => { const el = new El(tag, attrs); for (const k of kids) el.append(k); return el; };
      const run = (o) => { const row = new El('div'); new Function('$', 'h', 'E', 'S', 'cards', 'venueNow', 'pending', 'askedNow', 'low1', 'askFor', src + '\naskRow(' + !!o.route + ');')(() => row, h, { T, atPlace: () => (o.route ? { askUsed: !!o.used } : null), askedAt: () => o.asked || null, askable: () => o.list || ['style', 'grabs', 'finisherMelee'] }, { run: {} }, o.cards === undefined ? [1, 2, 3] : o.cards, o.venue === undefined ? 'dojo' : o.venue, o.pending || null, o.practice || null, (s) => s.charAt(0).toLowerCase() + s.slice(1), (tid) => clicked.push(tid)); return { text: row.textContent, buttons: row.kids.filter((k) => k.tag === 'button') }; };
      const fresh = run({ route: true }); ok(/^Ask for one thing it teaches, free: /.test(fresh.text) && canon(fresh.buttons.map((b) => b.textContent)) === canon(['style', 'grabs', 'finisherMelee'].map((t) => T[t].name)), 'at a place on the route the row does not offer each thing it teaches, by name: ' + fresh.text);
      fresh.buttons[1].on.click(); ok(canon(clicked) === '["grabs"]', 'pressing a thing in the row does not ask for it');
      const asked = run({ route: true, asked: 'special', used: true }); ok(/^You asked for special energy attack\. Other kinds of it come first\. A dismiss brings more you have not seen, for as long as this place has any\./i.test(asked.text) && asked.buttons.length === 0, 'once a place on the route is asked, the row does not say for what, or still offers to ask: ' + asked.text);
      const back = run({ route: true, asked: 'finisherEnergy', used: true, cards: [{}, { again: true }, {}] }); ok(/This place has no more of it that you have not seen, so the cards marked "seen before" are back\./.test(back.text) && !/brings more you have not seen/.test(back.text), 'with a card back on the table the row does not say that cards are back: ' + back.text);
      const used = run({ route: true, used: true }); ok(/^You have asked once at this stop\./.test(used.text) && used.buttons.length === 0, 'after the asked-for card is taken the row still offers to ask: ' + used.text);
      const prac = run({ practice: 'grabs' }); ok(/^You asked for grabs\./i.test(prac.text) && /Ask again: /.test(prac.text) && prac.buttons.length === 3, 'in practice the row does not let a place be asked again: ' + prac.text);
      ok(run({ route: true, pending: { fight: {} } }).text === '' && run({ cards: null }).text === '' && run({ venue: null }).text === '' && run({ route: true, list: [] }).text === '', 'the row shows at a fight\'s reward, with no cards on the table, or with nothing to ask for'); }
    for (const s of ['<div id="askRow" class="hint"></div>', '<div class="hint" id="paceLines"></div>', "$('paceLines').textContent = E.paceWords(S).join(' ');", "if (went === 'more') { cards = E.offerAgain(S, venueNow, false);", 'cards = E.offerAgain(S, venueNow, fourthHere(), askedNow, seenNow);', 'const cs = E.ask(S, venueNow, tid, seenNow);', "c.again ? h('span', { class: 'pill' }, 'seen before') : null", 'askedNow = null; seenNow = []; cards = E.offer(S, id, null, seenNow);', 'At a place you can ask for one thing it teaches, and it lays out three kinds of that. Take one, and the place still lays out its usual three.', 'from the second playthrough any place can open level 1, once its feat is done. A level brings its look with it.', 'That completes the feat: any place will offer transformation level 1 from playthrough 2 on. ', 'go after one build picked for the seed, asking for it at places, and of two cards that both bring it taking the one that leaves the stronger build;', "br(row.look, 'Look', 'Comes with the level:"])
      ok(html.includes(s), 'the page lost a piece of this sitting: ' + s);
    ok(!html.includes('cards.length > 3);') && !html.includes('Look branch at the Dojo') && !html.includes('the Dojo will offer transformation level 1') && !html.includes('a Look, a Size and a Perk branch, one a Dojo visit'), 'the page still counts a fourth card by the cards on the table, or still says a look is a branch or that only the Dojo opens a level');
    ok(TOY.ask.price === 0 && TOY.ask.perVisit === 1 && TOY.ask.keepsVisit === true && canon(TOY.ask.wish) === canon(['style', 'special', 'signature', 'finisherEnergy', 'finisherMelee', 'grabs']) && TOY.toyVersion === '0.10', 'the data on asking is not Game Design\'s: free, once a visit, six headline picks'); }
  console.log(`sitting 12: ${dealt} Dojo cards read for a Look branch, ${asks} asks at places in practice and ${stops} on the route, ${promised} deals after asking read for a card seen before, ${plays} playthroughs by the rule; the toy's own player had its build by playthrough 5 on ${arrived} of 40 seeds. Game Design's line, chaser against not: ${lineSays}`); }
console.log(fails ? `${fails} FAILED` : 'all checks passed');
process.exit(fails ? 1 : 0);
