// Checks the Clash Toy with no browser:  node prototype/clash-toy/check.mjs [--page <file>]
// It runs the toy's own sums (the "engine" block of index.html) and reads the page's text.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');   // --page <file>: check another copy (used to prove the check catches a broken one)
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'index.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README.md'), 'utf8');
const m = html.match(/<script id="engine">([\s\S]*?)<\/script>/);
if (!m) { console.log('FAIL the page has no engine block'); process.exit(1); }
const CL = new Function(m[1] + '\nreturn CL;')();
const R = CL.RULES, T0 = R.countIn * R.pulse;

let fails = 0, rows = 0;
function ok(cond, what) { rows++; if (!cond) { fails++; console.log('FAIL ' + what); } }

// 1. the page: nothing loaded, nothing kept, nothing read about the machine, no fades
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
ok(html.includes('Made with AI assistance (Claude). A prototype for the team; not for a public page.'), 'the AI line is missing from the top of the page');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
for (const f of html.matchAll(/ctx\.font = '(\d+)px/g)) ok(Number(f[1]) >= 14, 'text drawn smaller than 14 px: ' + f[0]);
ok(!/\r/.test(html), 'the page has CR line ends');
ok(!/opacity|globalAlpha|transition|animation:|blur\(|shadowBlur/.test(html), 'the page fades, blurs or animates something in its styles');
ok(!/#fff\b|#ffffff|white/i.test(html), 'the page draws pure white (the burst must not white out the picture)');

// 1b. Legal's conditions (RL-468): the notice, no pure white, one burst a clash, the swell changes size only, nothing changes the whole picture
const NOTICE = 'This page has bright moving beams and a burst at the end of each clash. If flashing or moving light bothers you, do not use it.';
const top = (html.match(/<div id="top">([\s\S]*?)<\/div>/) || ['', ''])[1];
ok(top.includes('<p>' + NOTICE + '</p>'), 'the notice about bright moving beams is not in the top lines of the page, word for word');
ok(readme.includes(NOTICE), 'the notice about bright moving beams is not in the README, word for word');
ok(readme.includes('Made with AI assistance (Claude). A prototype for the team; not for a public page.'), 'the AI line is missing from the README');
ok(/never hosted and never linked from a public page/.test(readme), 'the README does not say the toy stays a file');
// no pure white: every colour written in the page is a six-figure hex, and none is pure white. The lightest (the core and the ring) are cream.
const colours = [...html.matchAll(/#[0-9a-fA-F]{3,8}\b/g)].map((c) => c[0].toLowerCase());
ok(colours.length > 20 && colours.every((c) => c.length === 7), 'a colour in the page is not a six-figure hex, so the no-pure-white row cannot read it');
ok(!colours.includes('#ffffff') && !/\bwhite\b|rgba?\(|hsla?\(/i.test(html), 'the page draws pure white, or a colour this check cannot read (no pure white is allowed; cream is)');
const lum = (c) => 0.2126 * parseInt(c.slice(1, 3), 16) + 0.7152 * parseInt(c.slice(3, 5), 16) + 0.0722 * parseInt(c.slice(5, 7), 16);
ok(colours.every((c) => lum(c) <= 243), 'a colour in the page is brighter than the cream core (' + colours.filter((c) => lum(c) > 243) + ')');
// the burst once a round: the sums end a clash once, and the page starts the burst in one place, from that ending, and never restarts it
{
  let ends = 0; const S = CL.start('push', 2, 2, 3);
  for (let t = 0; t < 4000; t++) { const live = S.phase !== 'done'; CL.step(S, [{ hold: true, tap: false }, { hold: true, tap: false }]); if (live) ends += S.ev.filter((e) => e.k === 'end').length; }
  ok(ends === 1 && S.phase === 'done', 'a clash ended ' + ends + ' times, not once');
  const before = JSON.stringify(S); CL.step(S, [{ hold: true, tap: true }, { hold: true, tap: true }]);
  ok(JSON.stringify(S) === before, 'stepping a finished clash changed it');
}
ok((html.match(/fx = \{/g) || []).length === 1 && /function ended\(\) \{[\s\S]{0,200}fx = \{ t: 0, r: r \};/.test(html), 'the burst is started somewhere other than the one ending');
ok((html.match(/ended\(\)/g) || []).length === 2 && html.includes("if (e.k === 'end') ended();"), 'the ending is called from somewhere other than the clash ending once');
ok(!/fx\.t = |fx\.t -|fx\.t %/.test(html) && html.includes('} else if (t < 46) {'), 'the burst can run again, or has no end');
// the swell changes size only: it is set on the beat, counted down, and used once, in the meeting point's radius
{
  const uses = html.split('\n').filter((l) => /\bswell\b/.test(l) && !/<p class="hint">/.test(l)).map((l) => l.trim());
  ok(uses.length === 4, 'the beat\'s swell is used in ' + uses.length + ' lines, not the four expected');
  ok(uses.every((l) => !/fillStyle|strokeStyle|COL\[|#[0-9a-f]{6}/i.test(l.replace(/^var S = null.*$/, '')) || /^r = \(/.test(l)), 'the beat\'s swell touches a colour');
  ok(uses.some((l) => l.startsWith('r = (') && l.endsWith('* (1 + 0.2 * swell / 8);')), 'the beat\'s swell is not a change of the meeting point\'s size alone');
}
// nothing changes the whole picture: one full-picture fill, in one fixed colour, and no shake, tint or filter
ok((html.match(/rect\(0, 0, W, H,/g) || []).length === 1 && html.includes("rect(0, 0, W, H, '#111a2a');"), 'the whole picture is filled more than once, or not in its one fixed colour');
ok(!/fillRect\(0, 0, W, H|ctx\.(translate|scale|rotate|setTransform|transform)\(|globalCompositeOperation|\.filter\b|style\.(background|filter|color)/.test(html), 'something shakes, tints or filters the whole picture');
ok(!/document\.body\.style|classList/.test(html), 'the page changes its own look from script');

// run a clash: each seat's play is a function (S, seat) -> {hold, tap}
const hold = () => ({ hold: true, tap: false });
const onBeat = (S) => ({ hold: true, tap: S.t % R.pulse === 0 && S.t / R.pulse >= R.countIn });
const offBeat = (S) => ({ hold: true, tap: S.t % R.pulse === 15 });
function run(mode, s0, s1, a, b, seed, each) {
  const S = CL.start(mode, s0, s1, seed || 1);
  let guard = 0;
  while (S.phase !== 'done' && guard++ < 5000) { const before = S.p; CL.step(S, [a(S, 0), b(S, 1)]); if (each) each(S, before); }
  return S;
}

// 2. both ways: the start, the count-in, replay
for (const mode of ['push', 'steps']) {
  let S = CL.start(mode, 2, 2, 5);
  ok(S.p === 0, mode + ': equal beams do not start in the middle');
  ok(Math.abs(CL.start(mode, 5, 2, 5).p - 3 * R.headStart) < 1e-12 && CL.start(mode, 1, 4, 5).p < 0, mode + ': the stronger beam does not get its head start');
  S = CL.start(mode, 3, 1, 5); const p0 = S.p;
  for (let t = 0; t < T0; t++) CL.step(S, [onBeat(S), hold()]);
  ok(S.p === p0 && S.stored === 0 && S.f[0].ki === R.push.ki, mode + ': something moved or drained during the two beats of count-in');
  const A = run(mode, 2, 2, onBeat, (S2) => CL.ai(S2, 1), 77), B = run(mode, 2, 2, onBeat, (S2) => CL.ai(S2, 1), 77);
  ok(JSON.stringify(A.result) === JSON.stringify(B.result) && A.t === B.t, mode + ': the same seed and the same presses gave two different clashes');
  const C = run(mode, 2, 2, onBeat, (S2) => CL.ai(S2, 1), 78);
  ok(A.result && C.result, mode + ': a clash against the computer never ended');
}

// 3. A, smooth push
{
  let S = run('push', 2, 2, hold, hold);
  ok(S.result.end === 'empty' && Math.abs(S.result.at) < 1e-9, 'push: two equal beams that only hold did not stay in the middle until the energy ran out (' + S.result.end + ' at ' + S.result.at + ')');
  ok(Math.abs(S.result.hurt[0] - S.result.hurt[1]) < 1e-9 && S.result.hurt[0] > 0 && S.result.winner === -1, 'push: an even end in the middle did not hurt both the same');

  let worst = 0, backward = 0, moves = 0;
  S = run('push', 2, 2, onBeat, hold, 1, (S2, before) => { const d = S2.p - before; if (d < -1e-12) backward++; if (d !== 0) moves++; worst = Math.max(worst, Math.abs(d)); });
  ok(S.result.end === 'overwhelm' && S.result.winner === 0, 'push: hitting every beat against none did not push the point all the way (' + S.result.end + ')');
  ok(backward === 0, 'push: the point moved back toward the side that was winning');
  ok(S.result.hurt[1] > 5 * S.result.hurt[0], 'push: the fighter the point reached was not hurt far more than the other (' + S.result.hurt.map((h) => h.toFixed(1)) + ')');
  ok(worst <= R.push.k * CL.base({ stage: 2 }) * (1 + R.push.surge) + 1e-12, 'push: the point jumped further in one tick than the hardest push allows');
  ok(moves > 3 * (S.t - T0) / R.pulse, 'push: the point moved in steps, not all the time (' + moves + ' moves in ' + (S.t - T0) + ' ticks)');
  const tOn = S.t;

  S = run('push', 2, 2, offBeat, hold);
  ok(S.result.end === 'empty' && Math.abs(S.result.at) < 1e-9 && S.f[0].hits === 0, 'push: taps off the beat moved the point');
  const twice = (S2) => ({ hold: true, tap: (S2.t % R.pulse === 0 || S2.t % R.pulse === 2) && S2.t / R.pulse >= R.countIn });
  S = run('push', 2, 2, twice, hold);
  ok(S.t === tOn && S.f[0].hits < S.f[0].taps, 'push: a second tap on the same beat counted as a second shove');

  S = run('push', 3, 1, hold, hold);
  ok(S.result.winner === 0 && S.result.end === 'overwhelm', 'push: a stronger beam that only holds did not beat a weaker one');
  let A = CL.start('push', 6, 1, 1); for (let t = 0; t < T0 + 60; t++) CL.step(A, [hold(), hold()]);
  ok(A.f[0].ki < A.f[1].ki, 'push: the stronger beam did not use its energy faster');

  // out of energy: the beam thins and loses ground
  A = CL.start('push', 2, 2, 1); A.f[0].ki = 3; let pBefore = 0;
  for (let t = 0; t < T0 + 40; t++) { if (t === T0 + 20) pBefore = A.p; CL.step(A, [hold(), hold()]); }
  ok(A.f[0].empty && Math.abs(A.f[0].push - CL.base(A.f[0]) * R.push.floor) < 1e-12 && A.p < pBefore, 'push: an empty beam did not drop to its floor and lose ground');

  // letting go: it goes off where it stands
  const quit = (S2) => ({ hold: S2.t < T0 + 100, tap: false });
  let at = 0; S = run('push', 2, 2, quit, onBeat, 1, (S2) => { if (S2.phase !== 'done') at = S2.p; });
  ok(S.result.end === 'letgo' && Math.abs(S.result.at - at) <= R.push.k * 4 && S.t <= T0 + 100 + R.push.letGo + 1, 'push: letting go did not end it where the point stood');
  ok(S.result.at < 0 && S.result.hurt[0] > S.result.hurt[1], 'push: letting go with the point on your side did not cost you more');

  // the burst: more poured in is bigger; nearer is worse
  const short = run('push', 2, 2, (S2) => ({ hold: S2.t < T0 + 60, tap: false }), hold), long = run('push', 2, 2, (S2) => ({ hold: S2.t < T0 + 300, tap: false }), hold);
  ok(long.result.size > 2 * short.result.size, 'push: a longer struggle did not make a bigger burst');
  const X = { stored: 500, p: -0.5 }, Y = { stored: 500, p: 0.5 }, Z = { stored: 500, p: 0 };
  ok(CL.burst(X).hurt[0] > CL.burst(Z).hurt[0] && CL.burst(Z).hurt[0] > CL.burst(Y).hurt[0], 'push: the burst did not hurt more the nearer it stood');
  ok(Math.abs(CL.burst(X).hurt[0] - CL.burst(Y).hurt[1]) < 1e-9, 'push: the burst is not the same for both sides at the same distance');

  // a seat that never holds is given a moment, then counted as letting go
  S = run('push', 2, 2, () => ({ hold: false, tap: false }), hold);
  ok(S.result.end === 'letgo' && S.t >= T0 + R.grace && S.t <= T0 + R.grace + R.push.letGo + 1, 'push: a seat that never held was not given its moment, or never ended');
}

// 4. B, steps on the beat
{
  const changes = [];
  let S = run('steps', 2, 2, onBeat, hold, 1, (S2, before) => { if (S2.p !== before) changes.push([S2.t - 1, S2.p - before]); });
  ok(S.result.end === 'overwhelm' && S.result.winner === 0, 'steps: hitting every beat against none did not push the point all the way');
  ok(S.result.hurt[0] === 0 && S.result.hurt[1] === CL.beamHurt(2), 'steps: an overwhelm did not put the whole beam through');
  ok(changes.every(([t]) => (t - R.beatHalf - 1) % R.pulse === 0), 'steps: the point moved between beats');
  ok(changes.every(([, d]) => Math.abs(d - R.steps.surge) < 1e-9), 'steps: a beat hit against a hold moved the point by something other than the surge');

  S = run('steps', 2, 2, hold, hold);
  ok(S.result.end === 'even' && S.result.hurt[0] === R.steps.evenHurt && S.result.hurt[1] === R.steps.evenHurt && S.pulses === R.steps.pulses, 'steps: nobody ahead after the last beat did not go off in the middle for both');

  const once = (S2) => ({ hold: true, tap: S2.t === T0 });
  S = run('steps', 2, 2, once, hold);
  ok(S.result.end === 'timeout' && S.result.winner === 0 && S.result.hurt[1] === CL.beamHurt(2) / 2 && S.result.hurt[0] === 0, 'steps: time running out did not give the side it ended nearer half a beam');

  S = run('steps', 2, 2, (S2) => ({ hold: S2.t < T0 + 40, tap: false }), hold);
  ok(S.result.end === 'drop' && S.result.hurt[0] === CL.beamHurt(2) && S.result.winner === 1, 'steps: letting go did not let the whole beam through');

  S = run('steps', 2, 2, offBeat, hold);
  ok(S.result.end === 'even', 'steps: taps off the beat moved the point');

  const holdOnly = (S2) => ({ hold: true, tap: false }), late = (S2) => ({ hold: S2.t % R.pulse < 12, tap: false });   // held under half of each beat, but never let go for long enough to drop
  S = run('steps', 2, 2, holdOnly, late);
  ok(S.p > 0, 'steps: holding against a beam that mostly is not held did not gain ground');
}

// 5. the computer
for (let level = 0; level < 3; level++) {
  let hits = 0, beats = 0;
  for (let seed = 1; seed <= 60; seed++) {
    const S = run('steps', 2, 2, hold, (S2) => CL.ai(S2, level), seed);
    hits += S.f[1].hits; beats += S.pulses;
  }
  ok(Math.abs(hits / beats - R.ai[level]) < 0.07, 'the computer at level ' + level + ' hit ' + (hits / beats).toFixed(2) + ' of the beats, not about ' + R.ai[level]);
}
{
  const S = CL.start('push', 2, 2, 9); let early = 0;
  for (let t = 0; t < T0; t++) { if (CL.ai(S, 2).tap) early++; CL.step(S, [hold(), hold()]); }
  ok(early === 0 && S.rng === 9, 'the computer tapped, or drew a number, during the count-in');
}

// 6. the page says what the sums do
ok(html.includes("id: 'push'") && html.includes("id: 'steps'"), 'the page does not offer both ways of deciding');
ok(/id="kSlow">/.test(html) && !/id="kSlow" checked/.test(html), 'the Speed switch is missing, or is on to begin with');
ok(R.slow > 0.4 && R.slow < 1, 'the Speed switch is not a modest slowing');

console.log((fails ? 'FAILED ' + fails + ' of ' : 'pass: ') + rows + ' rows');
process.exit(fails ? 1 : 0);
