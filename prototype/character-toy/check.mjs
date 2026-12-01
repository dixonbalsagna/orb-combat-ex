// Checks the character toy's engine with no browser: it pulls the two data blocks and the engine out of index.html and runs them.
//   node prototype/character-toy/check.mjs            checks the index.html beside this file
//   node prototype/character-toy/check.mjs <file>     checks another copy
// Plain Node, no dependencies. It prints 'all checks passed' and exits 0, or lists what failed and exits 1. It takes a minute or so.
// What it covers: the same seed and clicks give the same cards and fighter; budgets, strain, making room and the shelf; Combat's and
// Game Design's sums; the transformation gate; tampered and sloppy files; the campaign by the automatic rule and by hand; export and
// import; that every player pick of hair colour, style and aura is taken (Orb lifted the block on 2026-12-01); and that what the toy
// itself rolls, a starter or a card, never lands on the look Legal still checks on shipped things (RL-332).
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
    const im = E.importState(ex); ok(im.ok && !im.note, 'gold spiked hair with a gold flame aura was changed or remarked on when loaded');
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
console.log(fails ? `${fails} FAILED` : 'all checks passed');
process.exit(fails ? 1 : 0);
