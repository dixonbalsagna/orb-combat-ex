// pace.mjs: how soon a fighter becomes the player's own, measured on the character toy's engine. Plain Node, no browser, no dependencies.
//
//   node prototype/character-toy/tools/pace.mjs                    60 seeds, 30 playthroughs, the index.html one folder up
//   node prototype/character-toy/tools/pace.mjs 40 12              seeds, playthroughs
//   node prototype/character-toy/tools/pace.mjs 40 12 <file>       another copy of the toy
//   node prototype/character-toy/tools/pace.mjs 40 12 <file> --no-ask   the second player never asks (how the toy played before its twelfth sitting)
//
// Part 1 plays by the toy's own automatic rule, which goes after one build picked for the seed and asks for it at places. For each
// thing a player waits for it prints the playthrough by which half of the seeds have it, the playthrough by which nine in ten do, and
// how many seeds never got it. Then how strong the fighter is and how often it wins, playthrough by playthrough.
// Part 2 is a second player with a build of its own in mind, drawn here and not by the toy: one fighting style, one special, one kind
// of signature, one kind of each finisher and one catch for a grab. It goes where that is taught, asks for it, and otherwise plays as
// the rule does. It is a cross-check on part 1 with a different wish, and with --no-ask it shows what asking is worth.
// Part 3 reads Game Design's line (docs/design/rulings-2026-12-19.md, 10.4): a player who chases a build stays within 3 build points of one
// who does not, beats the boss within 10 points as often, and reaches level 3 as soon. The one who does not is the same rule on an engine
// whose player wants nothing. The toy's check.mjs holds the same line.
// The numbers are the toy's, on its own rolled fights. They are not the game's.
import { readFileSync } from 'node:fs';
const args = process.argv.slice(2), flags = args.filter((a) => a.startsWith('--')), pos = args.filter((a) => !a.startsWith('--'));
const SEEDS = +(pos[0] || 60), N = +(pos[1] || 30), NOASK = flags.includes('--no-ask');
const html = readFileSync(pos[2] || new URL('../index.html', import.meta.url), 'utf8');
const block = (id) => { const m = html.match(new RegExp('<script[^>]*id="' + id + '"[^>]*>([^]*?)</script>')); if (!m) throw new Error('no block ' + id); return m[1]; };
const CAT = JSON.parse(block('catalog')), TOY = JSON.parse(block('toy')), ENGINE = new Function(block('engine') + '\nreturn ENGINE;')(), E = ENGINE(CAT, TOY), T = TOY.tracks;
const q = (a, f) => { const s = a.slice().sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(f * s.length))]; };
const line = (name, when) => { const all = Array.from({ length: SEEDS }, (_, i) => (when[i + 1] === undefined ? Infinity : when[i + 1])), never = all.filter((x) => x === Infinity).length, show = (x) => (x === Infinity ? 'never' : String(x)); console.log('  ' + name.padEnd(46) + show(q(all, 0.5)).padStart(6) + show(q(all, 0.9)).padStart(8) + String(never).padStart(7)); };

// ---- part 1: the toy's own rule ----
{ const M = {}, hit = (k, seed, p) => { M[k] = M[k] || {}; if (M[k][seed] === undefined) M[k][seed] = p; };
  const spend = Array(N).fill(0), number = Array(N).fill(0), boss = Array(N).fill(0), won = Array(N).fill(0), fought = Array(N).fill(0), cards = Array(N).fill(0);
  for (let seed = 1; seed <= SEEDS; seed++) { const S = E.newRun(seed);
    for (let p = 1; p <= N; p++) { const e = E.autoPlaythrough(S); if (!e) throw new Error('seed ' + seed + ': playthrough ' + p + ' did not end');
      const tr = E.treeOf(S), bw = E.bossesWon(S.run), perks = tr.filter((x) => x.perk).length, sizes = tr.filter((x) => x.size).length;
      if (E.wishHeld && E.wishHeld(S) === TOY.ask.wish.length) hit('the build it wanted (six main picks)', seed, p);
      for (let l = 1; l <= 3; l++) { if (S.run.level >= l) hit('transformation level ' + l, seed, p); if (S.run.looks[l - 1]) hit('level ' + l + "'s look open to change", seed, p); }
      for (let b = 1; b <= 3; b++) if (bw >= b) hit('the boss beaten ' + ['once', 'twice', 'three times'][b - 1], seed, p);
      for (const t of ['rare', 'exotic', 'mythic']) if (E.tierOpen(S.run, t)) hit('the ' + t + ' aura pieces', seed, p);
      for (const n of [5, 8, TOY.unlocks.rewards.length]) if (S.run.unlocked.length >= n) hit(n + ' of the ' + TOY.unlocks.rewards.length + ' rewards', seed, p);
      if (perks >= 3) hit('a perk at every level', seed, p); if (sizes >= 3) hit('all three size steps', seed, p);
      spend[p - 1] += E.spendOf(S.fighter); number[p - 1] += E.strengthOf(S); cards[p - 1] += S.run.taken.length; if (e.boss === 'won') boss[p - 1]++;
      for (const s of e.steps) if (s.type === 'fight') { fought[p - 1]++; if (s.result === 'won') won[p - 1]++; } } }
  console.log(`Part 1. The toy's own rule, ${SEEDS} seeds, ${N} playthroughs each` + (TOY.ask ? `; asking ${TOY.ask.keepsVisit ? 'does not use up the visit' : "is the visit's one card"}` : '; this copy has no asking'));
  console.log('  ' + 'by playthrough'.padEnd(46) + '  half' + ' 9 in 10' + '  never');
  for (const k of Object.keys(M).sort((a, b) => q(Object.values(M[a]), 0.5) - q(Object.values(M[b]), 0.5))) line(k, M[k]);
  const cols = [1, 2, 3, 4, 5, 6, 8, 10, 12, 20, 30].filter((p) => p <= N), row = (name, a, d, den) => console.log('  ' + name.padEnd(24) + cols.map((p) => (a[p - 1] / (den ? den[p - 1] : SEEDS)).toFixed(d).padStart(6)).join(''));
  console.log('  ' + 'at playthrough'.padEnd(24) + cols.map((p) => String(p).padStart(6)).join(''));
  row('build spend', spend, 1); row('fight number', number, 1); row('cards taken so far', cards, 1); row('boss beaten (share)', boss, 2); row('middle fights won', won, 2, fought); }

// ---- part 2: a second player with its own build in mind ----
{ const WANT = ['style', 'special', 'signature', 'finisherEnergy', 'finisherMelee', 'grabs'], END = { finisherEnergy: 'energy', finisherMelee: 'melee' };
  const list = (k) => (k === 'style' ? T.style.styles : k === 'special' ? T.special.bases : k === 'grabs' ? E.byId(T.grabs.slots, 'catch').parts : T[k].frames).map((x) => x.id);
  const has = (f, k, id) => { const p = f.build.picks; return k === 'style' ? p.style.base === id : k === 'special' ? p.special.base === id : k === 'grabs' ? p.grabs.some((g) => g.catch === id) : p[k].frame === id; };
  const rnd = (seed) => { let s = (seed * 2654435761) >>> 0 || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; };
  const when = {}, each = {}, canAsk = !!E.ask && !NOASK; let asks = 0, boss = 0, plays = 0;
  for (let seed = 1; seed <= SEEDS; seed++) { const S = E.newRun(seed), R = rnd(seed + 7919), want = {}; for (const k of WANT) { const o = list(k).filter((id) => !has(S.fighter, k, id)); want[k] = o[Math.floor(R() * o.length)]; }
    const got = (f) => WANT.filter((k) => has(f, k, want[k])).length;
    for (let p = 1; p <= N; p++) {
      for (let guard = 0, p0 = S.run.history.length; S.run.history.length === p0 && guard < 20; guard++) { const run = S.run, ids = E.reachable(run); if (!ids.length) break;
        const missing = WANT.filter((k) => !has(S.fighter, k, want[k])); let best = ids[0], bv = -1;
        for (const id of ids) { const nd = E.nodeOf(run, id); let v = 0; if (nd.type === 'boss') v = 1; else if (nd.type === 'fight') v = 2 + (missing.includes(nd.reward) ? 12 : 0); else { const ven = E.byId(TOY.venues, nd.type); v = 3 + 15 * ven.tracks.filter((t) => missing.includes(t)).length + (E.canUnlock(run) ? 50 : 0); } if (v > bv) { bv = v; best = id; } }
        const kd = E.kindOf(E.nodeOf(run, best)), end = kd && END[kd.soft] && E.costOf(S.fighter, kd.soft) > 0 ? END[kd.soft] : 'plain', r = E.enter(S, best, end); let cards = r.cards, took = null;
        const score = (c) => { if (c.track === 'formLevel') return 100; const d = got(c.next.fighter) - got(S.fighter); return d < 0 ? -1 : d > 0 && E.canTake(c) ? 90 : E.scoreCard(S, c); }, top = () => cards.reduce((a, c) => (score(c) > score(a) ? c : a), cards[0]);
        let asked = false; if (canAsk && !r.fight) { const tk = E.byId(TOY.venues, r.node.type).tracks.find((t) => missing.includes(t)); if (tk && !(cards.length && score(top()) >= 90)) { const a = E.ask(S, r.node.type, tk); if (a) { cards = a; asked = true; asks++; } } }
        if (cards.length && !r.fight && (score(top()) <= 0 || (asked && score(top()) < 90)) && E.dismissPrice(S) === 0 && E.dismiss(S)) cards = E.offerAgain(S, r.node.type, false);
        if (cards.length && score(top()) > 0) { const c = top(), went = E.take(S, c); took = c.title; if (went === 'more') { cards = E.offerAgain(S, r.node.type, false); if (cards.length && score(top()) > 0) { const c2 = top(); E.take(S, c2); took = c2.title; } } }
        E.finish(S, took); }
      plays++; if (S.run.history[S.run.history.length - 1].boss === 'won') boss++;
      for (const k of WANT) if (has(S.fighter, k, want[k])) { each[k] = each[k] || {}; if (each[k][seed] === undefined) each[k][seed] = p; }
      if (got(S.fighter) === WANT.length && when[seed] === undefined) when[seed] = p; } }
  console.log(`\nPart 2. A second player with its own build in mind, ${canAsk ? 'asking for it (' + (asks / SEEDS).toFixed(1) + ' asks a seed)' : 'never asking'}; it beat the boss in ${(100 * boss / plays).toFixed(0)}% of its playthroughs`);
  console.log('  ' + 'by playthrough'.padEnd(46) + '  half' + ' 9 in 10' + '  never'); line('all six it wanted', when); for (const k of WANT) line('  its ' + T[k].name.toLowerCase(), each[k] || {}); }

// ---- part 3: Game Design's line ----
if (TOY.ask) { const T0 = JSON.parse(JSON.stringify(TOY)); T0.ask.wish = []; const E0 = ENGINE(CAT, T0);
  const play = (X) => { const sp = Array(N).fill(0), l3 = []; let boss = 0; for (let seed = 1; seed <= SEEDS; seed++) { const S = X.newRun(seed); let at = Infinity; for (let p = 0; p < N; p++) { const e = X.autoPlaythrough(S); sp[p] += X.spendOf(S.fighter) / SEEDS; if (e.boss === 'won') boss++; if (at === Infinity && S.run.level >= 3) at = p + 1; } l3.push(at); } return { sp, boss: 100 * boss / (SEEDS * N), half: q(l3, 0.5), nine: q(l3, 0.9) }; };
  const A = play(E), B = play(E0), gap = Math.max(...A.sp.map((x, i) => B.sp[i] - x)), says = (b) => (b ? 'holds' : 'DOES NOT HOLD'), show = (x) => (x === Infinity ? 'never' : x);
  console.log(`\nPart 3. Game Design's line: the toy's own rule chasing its build, against the same rule wanting nothing`);
  console.log(`  build: at most ${Math.max(0, gap).toFixed(1)} points behind (the line is 3): ${says(gap <= 3)}`);
  console.log(`  the boss beaten: ${A.boss.toFixed(0)}% against ${B.boss.toFixed(0)}% (the line is within 10 points): ${says(A.boss >= B.boss - 10)}`);
  console.log(`  level 3: by playthrough ${show(A.half)}, nine in ten by ${show(A.nine)}, against ${show(B.half)} and ${show(B.nine)} (the line is as soon): ${says(A.half <= B.half && A.nine <= B.nine + 1)}`); }
