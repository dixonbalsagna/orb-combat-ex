// Checks the Clash Toy's second page (answer.html) with no browser:  node prototype/clash-toy/check-answer.mjs [--page <file>]
// It runs the page's own sums (its "engine" block) and reads the page's text.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');   // --page <file>: check another copy (used to prove the check catches a broken one)
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'answer.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README-answer.md'), 'utf8');
const m = html.match(/<script id="engine">([\s\S]*?)<\/script>/);
if (!m) { console.log('FAIL the page has no engine block'); process.exit(1); }
const OP = new Function(m[1] + '\nreturn OP;')();
const R = OP.RULES;

let fails = 0, rows = 0;
function ok(cond, what) { rows++; if (!cond) { fails++; console.log('FAIL ' + what); } }

// 1. the page: nothing loaded, nothing kept, nothing read about the machine, no fades
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
const AI = 'Made with AI assistance (Claude). A prototype for the team; not for a public page.';
ok(html.includes(AI), 'the AI line is missing from the top of the page');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
for (const f of html.matchAll(/ctx\.font = '(\d+)px/g)) ok(Number(f[1]) >= 14, 'text drawn smaller than 14 px: ' + f[0]);
ok(!/\r/.test(html), 'the page has CR line ends');
ok(!/opacity|globalAlpha|transition|animation:|blur\(|shadowBlur/.test(html), 'the page fades, blurs or animates something in its styles');

// 1b. Legal's conditions for the first page (RL-468), kept here: the notice, no pure white, one burst a try, nothing changes the whole picture
const NOTICE = 'This page has bright moving beams and a burst at the end of each clash. If flashing or moving light bothers you, do not use it.';
const top = (html.match(/<div id="top">([\s\S]*?)<\/div>/) || ['', ''])[1];
ok(top.includes('<p>' + AI + '</p>') && top.includes('<p>' + NOTICE + '</p>'), 'the AI line and the notice about bright moving beams are not both in the top lines of the page, word for word');
ok(readme.includes(NOTICE) && readme.includes(AI), 'the notice or the AI line is not in README-answer.md, word for word');
ok(/never hosted and never linked from a public page/.test(readme), 'the README does not say the toy stays a file');
const colours = [...html.matchAll(/#[0-9a-fA-F]{3,8}\b/g)].map((c) => c[0].toLowerCase());
ok(colours.length > 20 && colours.every((c) => c.length === 7), 'a colour in the page is not a six-figure hex, so the no-pure-white row cannot read it');
ok(!colours.includes('#ffffff') && !/\bwhite\b|rgba?\(|hsla?\(/i.test(html), 'the page draws pure white, or a colour this check cannot read');
const lum = (c) => 0.2126 * parseInt(c.slice(1, 3), 16) + 0.7152 * parseInt(c.slice(3, 5), 16) + 0.0722 * parseInt(c.slice(5, 7), 16);
ok(colours.every((c) => lum(c) <= 243), 'a colour in the page is brighter than the cream core (' + colours.filter((c) => lum(c) > 243) + ')');
ok((html.match(/fx = \{/g) || []).length === 1 && /function ended\(\) \{[\s\S]{0,160}fx = \{ t: 0, r: r, s: OP\.stream\(S\) \};/.test(html), 'the ending picture is started somewhere other than the one ending');
ok((html.match(/ended\(\)/g) || []).length === 2 && html.includes("if (e.k === 'end') ended();"), 'the ending is called from somewhere other than the try ending once');
ok(!/fx\.t = |fx\.t -|fx\.t %/.test(html) && html.includes('if (t < 30) {'), 'the burst can run again, or has no end');
ok((html.match(/rect\(0, 0, W, H,/g) || []).length === 1 && html.includes("rect(0, 0, W, H, '#111a2a');"), 'the whole picture is filled more than once, or not in its one fixed colour');
ok(!/fillRect\(0, 0, W, H|ctx\.(translate|scale|rotate|setTransform|transform)\(|globalCompositeOperation|\.filter\b|style\.(background|filter|color)/.test(html), 'something shakes, tints or filters the whole picture');
ok(!/document\.body\.style|classList/.test(html), 'the page changes its own look from script');

// 2. the grid is the game's own. Encounter's page, while it is in the repository, is read and compared cell by cell.
const TODAY = [[5, 13, 21, 28, 36, 39], [28, 34, 40, 45, 50, 56], [45, 50, 54, 58, 63, 67]];
const CATCH = [[50, 50, 50, 57, 64, 39], [62, 62, 62, 64, 69, 75], [78, 78, 78, 78, 81, 86]];
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
ok(same(OP.LATEST.today, TODAY) && same(OP.LATEST.catch, CATCH), 'the page\'s grid is not the one this check holds (Encounter, 21 December)');
ok(same(OP.DIST, [10, 20, 30, 40, 50, 60]), 'the page\'s distances are not 10 to 60 body heights');
const src = path.join(here, '..', '..', 'docs', 'director', 'pending', 'b2-answers', 'README.md');
if (fs.existsSync(src)) {
  const text = fs.readFileSync(src, 'utf8'), t2 = [], c2 = [];
  for (let s = 1; s <= 3; s++) {
    const row = text.split('\n').find((l) => l.startsWith('| Open air, stage ' + s + ' |'));
    const cells = row ? [...row.matchAll(/(\d+) → (\d+)/g)] : [];
    t2.push(cells.map((c) => Number(c[1]))); c2.push(cells.map((c) => Number(c[2])));
  }
  ok(same(t2, TODAY) && same(c2, CATCH), 'the grid no longer matches Encounter\'s page (docs/director/pending/b2-answers/README.md): update the toy');
} else console.log('note: Encounter\'s page is not in the repository any more, so the grid was compared with this check\'s own copy only');
let never = 0, equal = [];
for (let s = 0; s < 3; s++) for (let d = 0; d < 6; d++) { if (CATCH[s][d] < TODAY[s][d]) never++; if (CATCH[s][d] === TODAY[s][d]) equal.push(s + ':' + d); }
ok(never === 0, 'the catch gives less time than today somewhere');
ok(same(equal, ['0:5']), 'the catch and today are equal somewhere other than a quick beam at 60 body heights, which it cannot reach');

// run one try: play(S) -> hold or not, each tick
function run(rule, stage, d, seed, play, busy) {
  const S = OP.start(rule, stage, d, seed, busy);
  let ends = 0, guard = 0;
  while (S.phase !== 'done' && guard++ < 4000) { OP.step(S, { hold: play(S) }); ends += S.ev.filter((e) => e.k === 'end').length; }
  S.ends = ends;
  return S;
}
const pushAt = (rel) => (S) => S.t - S.fireAt >= rel;   // up before, then held for good

// 3. the heart of it: a push meets exactly when the grid says so, for every cell, both ways, every tick from their charge
// until the try gives up waiting (a little after the last push the catch would still meet)
for (const rule of ['today', 'catch']) for (let stage = 1; stage <= 3; stage++) {
  let wrong = 0, relWrong = 0, wouldWrong = 0, shape = 0, tries = 0;
  for (let d = 0; d < 6; d++) for (let rel = -R.charge[stage - 1] + 1; rel <= CATCH[stage - 1][d] + R.ready; rel++) {
    const S = run(rule, stage, d, 5 + d, pushAt(rel)), r = S.result; tries++;
    const want = rel <= OP.LATEST[rule][stage - 1][d];
    if ((r.end === 'met') !== want || (r.end !== 'met' && r.end !== 'late')) wrong++;
    if (r.rel !== rel) relWrong++;
    if (r.would.today !== (rel <= TODAY[stage - 1][d]) || r.would.catch !== (rel <= CATCH[stage - 1][d])) wouldWrong++;
    if (S.ends !== 1 || r.hurt < 0 || r.hurt > 1 || (r.end === 'late' && r.hurt !== 1)
      || (r.where === 'gap' && !(r.hurt === 0 && r.p > -1 && r.p <= 0)) || (r.where === 'hands' && r.p !== -1) || (r.where === 'middle' && (r.p !== 0 || r.hurt !== 0))
      || (r.end === 'met' && r.where === 'none')) shape++;
  }
  ok(wrong === 0, rule + ', stage ' + stage + ': ' + wrong + ' of ' + tries + ' pushes met when the grid says they miss, or missed when it says they meet');
  ok(relWrong === 0, rule + ', stage ' + stage + ': the result did not carry the tick you pushed (' + relWrong + ')');
  ok(wouldWrong === 0, rule + ', stage ' + stage + ': the both-ways verdict disagrees with the grid (' + wouldWrong + ')');
  ok(shape === 0, rule + ', stage ' + stage + ': a result ended twice, or its hurt or meeting place is out of range (' + shape + ')');
}

// 4. the same press, both ways: only the outcome may differ, and only where the grid differs
{
  let bad = 0;
  for (let stage = 1; stage <= 3; stage++) for (let d = 0; d < 6; d++) for (let rel = 0; rel <= CATCH[stage - 1][d] + R.ready; rel += 3) {
    const a = run('today', stage, d, 9, pushAt(rel)).result, b = run('catch', stage, d, 9, pushAt(rel)).result;
    if (a.rel !== b.rel || !same(a.would, b.would) || !same(a.latest, b.latest) || (a.end === b.end) !== (a.would.today === a.would.catch)) bad++;
  }
  ok(bad === 0, 'the same press under the two rules differed in more than its outcome (' + bad + ')');
}

// 5. while they charge: always meets, in the middle, at no cost
{
  let bad = 0;
  for (const rule of ['today', 'catch']) for (let stage = 1; stage <= 3; stage++) for (let d = 0; d < 6; d += 2) {
    const r = run(rule, stage, d, 3, pushAt(-R.charge[stage - 1] + 2)).result;
    if (r.end !== 'met' || r.where !== 'middle' || r.hurt !== 0 || !r.would.today || !r.would.catch) bad++;
  }
  ok(bad === 0, 'a push early in their charge did not meet in the middle at no cost (' + bad + ')');
}

// 6. presses that must not count
{
  let S = run('catch', 2, 2, 4, () => false);
  ok(S.result.end === 'none' && S.result.hurt === 1 && S.result.rel === null && !S.result.would.today && !S.result.would.catch && S.ends === 1, 'never pushing did not end as no answer, with the whole beam taken');
  ok(S.t - S.fireAt > OP.latest('catch', 2, 2) + R.ready, 'a try with no answer ended while a push could still have met');
  const before = JSON.stringify(S); OP.step(S, { hold: true }); OP.step(S, { hold: false });
  ok(JSON.stringify(S) === before, 'stepping a finished try changed it');

  S = run('today', 2, 2, 4, pushAt(OP.latest('catch', 2, 2) + R.ready + 2));   // a push after the try has given up waiting
  ok(S.result.end === 'none' && S.result.rel === null, 'a push after the try had ended still counted');

  S = run('catch', 2, 2, 4, () => true);   // held from the first tick: the key is never seen up
  ok(S.result.end === 'none' && S.pushAt < 0, 'holding from before the try began counted as an answer');

  S = run('catch', 2, 2, 4, (T) => T.t >= 3);   // up, then held from before their charge and never let go
  ok(S.result.end === 'none' && S.early === 1, 'a hold from before their charge counted as an answer, or was not marked early');

  S = run('catch', 2, 2, 4, (T) => (T.t >= 3 && T.t < 20) || T.t - T.fireAt >= 10);   // early, let go, then a real push 10 ticks after their fire
  ok(S.result.end === 'met' && S.result.rel === 10 && S.early === 1, 'after an early hold and a let-go, a real push did not count with its own time');

  // let go before your beam leaves: nothing leaves; a second push counts with its own, later, time
  const twice = (T) => { const rel = T.t - T.fireAt; return (rel >= 2 && rel < 2 + R.ready - 2) || rel >= 30; };
  S = run('today', 1, 2, 4, twice);
  ok(S.drops === 1 && S.result.rel === 30 && S.result.end === 'late', 'today: a push let go early still counted, or the second push kept the first one\'s time');
  S = run('catch', 1, 2, 4, twice);
  ok(S.drops === 1 && S.result.rel === 30 && S.result.end === 'met', 'the catch: a second push at 30 ticks did not meet a quick beam at 30 body heights');
  S = run('catch', 1, 2, 4, (T) => { const rel = T.t - T.fireAt; return rel >= 2 && rel < 8; });
  ok(S.result.end === 'none' && S.drops === 1, 'a push let go before the beam left ended as an answer');
}

// 7. your beam leaves RULES.ready ticks after the push, and the try is decided then (or at their fire, if your beam was out first)
{
  let S = run('today', 2, 2, 4, pushAt(6));
  ok(S.ansAt - S.pushAt === R.ready && S.result.ticks === S.ansAt, 'your beam did not leave ' + R.ready + ' ticks after the push, or the try was decided at another tick');
  S = run('today', 2, 2, 4, pushAt(-40));
  ok(S.ansAt < S.fireAt && S.result.ticks === S.fireAt, 'a beam that was out before theirs did not meet at their fire');
}

// 8. the wait before their charge: from the seed, inside its bounds, and not the same every time
{
  const seen = new Set(); let out = 0, len = 0;
  for (let seed = 1; seed <= 200; seed++) {
    const S = OP.start('today', 2, 2, seed);
    if (S.chargeAt < R.idle[0] || S.chargeAt >= R.idle[1]) out++;
    if (S.fireAt - S.chargeAt !== R.charge[1]) len++;
    seen.add(S.chargeAt);
  }
  ok(out === 0 && len === 0, 'their charge started outside its bounds, or did not last its length');
  ok(seen.size >= 40, 'their charge starts at only ' + seen.size + ' different moments in 200 tries');
  ok(OP.start('today', 2, 2, 77).chargeAt === OP.start('catch', 3, 4, 77).chargeAt, 'the same seed did not give the same wait');
}

// 9. mid-swing: a hold during your blow becomes a push the tick the blow ends; off, nothing changes
{
  let bad = 0, spread = new Set(), sameWait = 0;
  for (let seed = 1; seed <= 120; seed++) {
    const A = OP.start('catch', 2, 2, seed, true), B = OP.start('catch', 2, 2, seed, false);
    if (A.chargeAt !== B.chargeAt) sameWait++;
    if (A.busy < 0 || A.busy > R.blow || A.swingTo !== A.fireAt + A.busy || A.swingFrom !== A.swingTo - R.blow || B.busy !== 0 || B.swingFrom !== B.swingTo) bad++;
    spread.add(A.busy);
    const S = run('catch', 2, 2, seed, pushAt(-5), true);          // held from just before their fire, inside the blow
    const want = S.swingFrom <= S.fireAt - 5 ? S.busy : -5;
    if (S.result.rel !== want) bad++;
    const late = run('catch', 2, 2, seed, pushAt(R.blow + 3), true); // pushed after the blow is over: as normal
    if (late.result.rel !== R.blow + 3) bad++;
  }
  ok(bad === 0, 'mid-swing: a hold during the blow did not become a push when the blow ended, or a push outside it was moved (' + bad + ')');
  ok(sameWait === 0, 'mid-swing changed how long they wait before charging');
  ok(spread.size >= 15, 'mid-swing: their fire lands at only ' + spread.size + ' different points of your blow in 120 tries');
  const S = run('today', 1, 0, 6, (T) => T.t - T.fireAt >= -5 && T.t - T.fireAt < 0, true);   // held in the blow, let go before it ends
  ok(S.result.end === 'none' && S.drops === 0, 'mid-swing: a hold let go during the blow counted as a push or a drop');
}

// 10. the picture agrees with the grid: their beam is gone about when today's timing says a push is too late
{
  let off = [];
  for (let s = 1; s <= 3; s++) for (let d = 0; d < 6; d++) {
    if (s === 1 && d === 5) continue;   // a quick beam does not reach 60 body heights
    const gap = TODAY[s - 1][d] + R.ready - (OP.arrive(s, d) + R.len[s - 1]);
    if (Math.abs(gap) > 2) off.push('stage ' + s + ' at ' + OP.DIST[d] + ': ' + gap.toFixed(1));
  }
  ok(off.length === 0, 'the picture\'s beam ends more than 2 ticks from when today\'s timing runs out (' + off.join('; ') + ')');
  let bad = 0;
  for (const rule of ['today', 'catch']) {
    const S = OP.start(rule, 2, 2, 8); let last = 0;
    for (let t = 0; t < 400 && S.phase !== 'done'; t++) {
      OP.step(S, { hold: S.t - S.fireAt >= 30 });
      const st = OP.stream(S);
      if (st.front < last - 1e-9 || st.tail > st.front + 1e-9 || st.on < 0 || st.on > 1) bad++;
      if (st.caught && (rule !== 'catch' || S.pushAt < 0 || st.front < 1)) bad++;
      if (rule === 'catch' && S.pushAt >= 0 && st.front >= 1 && !st.caught && S.phase !== 'done') bad++;
      last = st.front;
    }
  }
  ok(bad === 0, 'the picture: their beam ran backward, or was shown caught when it should not be (or not when it should)');
}

// 11. the page says what the sums do
ok(html.includes("id: 'today'") && html.includes("id: 'catch'"), 'the page does not offer both timings');
ok(/U\.met\[0\]\+\+/.test(html) && /U\.met\[1\]\+\+/.test(html) && html.includes('The same press, both ways'), 'the page does not score each try both ways');
ok(html.includes('It is read from the game\\\'s own measured numbers'), 'the rules list does not say where the numbers come from');
ok(/id="kBusy">/.test(html) && !/id="kBusy" checked/.test(html) && html.includes('not a rule from the game'), 'the mid-swing switch is missing, is on to begin with, or is not marked as the toy\'s own');
ok(/id="kStrip" checked>/.test(html), 'the strip is not shown to begin with');
ok(!/index\.html/.test(html), 'the second page reaches for the first one');

console.log((fails ? 'FAILED ' + fails + ' of ' : 'pass: ') + rows + ' rows');
process.exit(fails ? 1 : 0);
