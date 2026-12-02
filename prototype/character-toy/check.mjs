// Checks the character toy's engine with no browser: it pulls the two data blocks and the engine out of index.html and runs them.
//   node prototype/character-toy/check.mjs            checks the index.html beside this file
//   node prototype/character-toy/check.mjs <file>     checks another copy
// Plain Node, no dependencies. It prints 'all checks passed' and exits 0, or lists what failed and exits 1. It takes a minute or so.
// What it covers: the same seed and clicks give the same cards and fighter; budgets, strain, making room and the shelf; Combat's and
// Game Design's sums; the transformation gate; tampered and sloppy files; the campaign by the automatic rule and by hand; export and
// import; that every player pick of hair colour, style and aura is taken once it is unlocked; that what the toy itself rolls, a starter
// or a card, never lands on the look still checked on shipped things; that hair levels stack in order; what unlocks what; and the
// feedback a friend sends back.
import { readFileSync } from 'node:fs';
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
  for (let i = 0; i < 150; i++) { for (const c of E.offer(S, 'lab').concat(E.deal(S, 'boss', TOY.wildTracks, 3))) if (c.track === 'size' || c.track2 === 'size') sz++; for (const c of E.offer(S, 'dojo')) if (c.track === 'size') dojoSz++; }
  ok(sz === 0 && dojoSz > 0, 'size offered outside the dojo ' + sz + ' times, at the dojo ' + dojoSz);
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
  ok(E.isOpen(S.run, 'hc_black') && E.isOpen(S.run, 'hc_blue') && !E.isOpen(S.run, 'hc_teal') && !E.isOpen(S.run, 'hc_green') && !E.isOpen(S.run, 'hc_white') && !E.isOpen(S.run, 'hc_gold') && !E.isOpen(S.run, 'glow_2') && E.isOpen(S.run, 'glow_1') && !E.isOpen(S.run, 'motion_float'), 'what is open at the start is not what the catalogue says');
  const before = E.hairOf(S.fighter).picks.colour, no = E.setHair(S, { picks: { colour: 'hc_green' } }); ok(!no.ok && /not unlocked yet/.test(no.why) && E.hairOf(S.fighter).picks.colour === before, 'a locked colour was taken, or no reason was given');
  ok(E.setHair(S, { picks: { colour: 'hc_brown' } }).ok, 'an open colour was refused');
  for (let seed = 1; seed <= 400; seed++) { const N = E.newRun(seed), h = E.hairOf(N.fighter), all = [h.picks.colour, h.picks.highlight].concat(h.forms.flatMap((q) => [q.shape, q.colour, q.motion, q.glow === 'same' ? 'same' : 'glow_' + q.glow])).filter((x) => x !== 'none' && x !== 'same'); ok(all.every((id) => E.isOpen(N.run, id)), `seed ${seed}: a new fighter starts with a locked hair option: ` + all.filter((id) => !E.isOpen(N.run, id))); }
  // a transformation level earns its reward, and says what it gave
  S.run.playthrough = 2; S.run.feat = true; const c = E.offer(S, 'dojo')[0]; ok(c.track === 'formLevel', 'the Dojo did not offer level 1'); E.take(S, c);
  ok(S.run.unlocked.includes('u_level1') && E.isOpen(S.run, 'hc_green') && E.isOpen(S.run, 'motion_lift') && E.setHair(S, { picks: { colour: 'hc_green' } }).ok, 'reaching level 1 did not unlock green hair and the lifting motion');
  ok(!E.isOpen(S.run, 'hc_violet') && !E.isOpen(S.run, 'hc_gold'), 'level 1 unlocked more than it should');
  // the first fight won earns teal, a lost one earns nothing; pale colours come from boss wins, never from a level; no option sits under two rewards
  { let sawWin = false, sawLoss = false;
    for (let seed = 1; seed <= 60 && !(sawWin && sawLoss); seed++) { const F = E.newRun(seed), r = E.enter(F, E.reachable(F.run)[0], 'plain'); ok(r && r.fight, 'the first stop is not a fight'); if (!r || !r.fight) break;
      if (r.fight.won) { sawWin = true; ok(F.run.unlocked.includes('u_fight1') && E.isOpen(F.run, 'hc_teal'), `seed ${seed}: a first win did not open teal`); } else { sawLoss = true; ok(F.run.unlocked.length === 0 && !E.isOpen(F.run, 'hc_teal'), `seed ${seed}: a lost fight earned something`); } }
    ok(sawWin && sawLoss, 'sixty seeds never showed both a won and a lost first fight'); }
  { const seen = {}; for (const u of TOY.unlocks.rewards) for (const id of u.gives) { ok(!(u.when.level !== undefined && ['hc_white', 'hc_silver', 'hc_gold'].includes(id)), `${u.id}: a transformation level opens a pale colour`); ok(!seen[id], id + ' is locked by two rewards'); seen[id] = 1; ok(E.optionName(id) !== id, id + ' is not an option the toy knows'); } }
  const list = E.unlockList(S); ok(list.length === TOY.unlocks.rewards.length && list.find((u) => u.id === 'u_level1').earned && !list.find((u) => u.id === 'u_level3').earned && list.every((u) => u.name && u.gives && !BADTEXT.test(u.name + u.gives)), 'the list of what unlocks what is wrong');
  // cards never deal a hair option that is still locked
  for (let i = 0; i < 120; i++) for (const cd of E.offer(S, 'dojo')) { const a = E.hairOf(S.fighter), b = E.hairOf(cd.next.fighter); b.forms.forEach((q, k) => { for (const key of ['shape', 'colour', 'motion']) if (q[key] !== a.forms[k][key]) ok(E.isOpen(S.run, q[key]), 'a card dealt the locked hair option ' + q[key]); if (q.glow !== a.forms[k].glow && q.glow !== 'same') ok(E.isOpen(S.run, 'glow_' + q.glow), 'a card dealt a locked glow'); }); }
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
  { let hairCards = 0; const worn = (f) => JSON.stringify([0, 1, 2, 3].map((l) => E.hairAt(f, l)));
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
  const PAPER = new RegExp(['RL-' + '\\d', '(docs|prototype|tools)/', 'Users' + '[/\\\\]'].join('|')); ok(!PAPER.test(html), 'the file holds a review number or a repository path: ' + (html.match(PAPER) || [''])[0]);
  ok(/<noscript>/.test(html) && /webglcontextlost/.test(html), 'the no-script notice or the lost-picture handler is missing'); }
console.log(fails ? `${fails} FAILED` : 'all checks passed');
process.exit(fails ? 1 : 0);
