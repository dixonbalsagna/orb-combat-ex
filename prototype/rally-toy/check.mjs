// Checks the Rally Toy with no browser:  node prototype/rally-toy/check.mjs [--page <file>]
// It runs the toy's own sums (the "engine" block of index.html), holds them to Game Design's page, and reads the page's text.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { RL, batch, serve, RL7, RL9 } from './lab.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const pageAt = process.argv.indexOf('--page');   // --page <file>: check another copy (used to prove the check catches a broken one)
const html = fs.readFileSync(pageAt > 0 ? process.argv[pageAt + 1] : path.join(here, 'index.html'), 'utf8');
const readme = fs.readFileSync(path.join(here, 'README.md'), 'utf8');
const engine = html.match(/<script id="engine">([\s\S]*?)<\/script>/)[1], page = html.replace(engine, '');
const R0 = RL.RULES, BH = RL.BH, idle = { x: 0, y: 0 };
let fails = 0, rows = 0;
function ok(cond, what) { rows++; if (!cond) { fails++; console.log('FAIL ' + what); } }
const near = (a, b, by) => Math.abs(a - b) <= by;
const med = (a) => [...a].sort((x, y) => x - y)[a.length >> 1];

// 1. the page: nothing loaded, nothing kept, nothing read about the machine, no fades
const BANNED = ['new Date', 'Math.random', 'localStorage', 'sessionStorage', 'fetch(', 'XMLHttpRequest', 'navigator.', 'location.', 'url(', 'http:', 'https:',
  '<img', '<link', 'import(', 'document.cookie', 'performance.now', 'screen.width', 'indexedDB', 'WebSocket', 'sendBeacon', '@import', '<iframe', 'getGamepads'];
for (const b of BANNED) ok(!html.includes(b), 'the page contains "' + b + '"');
const AI = 'Made with AI assistance (Claude). A prototype for the team; not for a public page.';
const NOTICE = 'This page has bright moving beams, fast movement and a small burst at each hit. If flashing or moving light bothers you, do not use it.';
const top = (html.match(/<div id="top">([\s\S]*?)<\/div>/) || ['', ''])[1];
ok(top.includes('<p>' + AI + '</p>') && readme.includes(AI), 'the AI line is missing from the top of the page or the README');
ok(top.includes('<p>' + NOTICE + '</p>') && readme.includes(NOTICE), 'the notice about moving light is not in the top lines and the README, word for word');
ok(/never hosted and never linked from a public page/.test(readme), 'the README does not say the toy stays a file');
ok(/<noscript>[^<]*made with AI assistance[^<]*<\/noscript>/.test(html), 'the no-script line does not say it is made with AI assistance');
ok(!/\r/.test(html), 'the page has CR line ends');
for (const f of html.matchAll(/font(?:-size)?:\s*(\d+)px/g)) ok(Number(f[1]) >= 14, 'text smaller than 14 px: ' + f[0]);
for (const f of html.matchAll(/ctx\.font = (\d+) \+ F/g)) ok(Number(f[1]) >= 14, 'text drawn smaller than 14 px: ' + f[0]);
ok(!/opacity|globalAlpha|transition|animation:|blur\(|shadowBlur|createLinearGradient|createRadialGradient/.test(html), 'the page fades, blurs or animates something');
const colours = [...html.matchAll(/#[0-9a-fA-F]{3,8}\b/g)].map((c) => c[0].toLowerCase());
const lum = (c) => 0.2126 * parseInt(c.slice(1, 3), 16) + 0.7152 * parseInt(c.slice(3, 5), 16) + 0.0722 * parseInt(c.slice(5, 7), 16);
ok(colours.length > 20 && colours.every((c) => c.length === 7), 'a colour in the page is not a six-figure hex, so the next rows cannot read it');
ok(!/\bwhite\b|rgba?\(|hsla?\(/i.test(html) && colours.every((c) => lum(c) <= 243), 'the page draws pure white, or a colour this check cannot read');
ok((html.match(/rect\(0, 0, W, VIEW, /g) || []).length === 1 && html.includes("rect(0, 0, W, VIEW, '#111a2a')"), 'the whole picture is filled more than once, or not in its one fixed colour');
ok(!/ctx\.(translate|scale|rotate|setTransform|transform|filter)\b|globalCompositeOperation|style\.(background|filter|color)|document\.body\.style|classList/.test(html), 'something shakes, tints or filters the whole picture');
ok(html.includes('r: 12 + 22 * f }') && /\+\+stars\[i\]\.t > 7/.test(html), 'the burst at a hit is not the small, short one (at most 34 px from its middle to its longest tip, 8 ticks)');
{ const d = page.indexOf('function draw()'), a = page.indexOf('the burst at a hit, behind everybody', d), b = page.indexOf('fighter(S.P[0]', d); ok(a > d && b > a, 'the burst is drawn over the fighters, not behind them'); }

// 2. one law: nothing but touch() and gravity moves the body, and nothing in the sums looks at who hit it before or how
ok((engine.match(/B\.vx = v\[0\]; B\.vy = v\[1\];/g) || []).length === 2, 'the body\'s velocity is set from the law somewhere other than touch() and the forecast');
{
  const sets = engine.split('\n').filter((l) => /\bB\.v[xy]\s*(=|\+=|-=|\*=)[^=]/.test(l)).map((l) => l.trim());
  const known = [/^B\.vx = v\[0\]; B\.vy = v\[1\]; B\.still = false;$/, /^if \(B\.held < 0\) B\.vy -= R\.g \* DT;$/, /out === 'through'/, /out === 'embed'/, /touch\(S, out, -1/, /its first landing hops/, /B\.state = 'down'; B\.vx = B\.vy = 0;/];
  ok(sets.length === known.length && sets.every((l) => known.some((k) => k.test(l))), 'something new moves the body outside the one law:\n  ' + sets.filter((l) => !known.some((k) => k.test(l))).join('\n  '));
  const reads = engine.replace('if (S.chain[S.chain.length - 1] === b.line) ', '').replace(/S\.chain\.push\(/g, '').replace(/S\.chain = \[\]/g, '').replace(/S\.chain\.slice\(\)/g, '').replace(/b\.line = S\.chain\[S\.chain\.length - 1\]/g, '');
  ok(!/S\.chain/.test(reads), 'the sums read the record of earlier hits, so a chain could have a rule of its own');
}
const L = (v, t, o) => RL.law({ ...R0, ...o }, v, t), blow = (n, vs) => ({ n, push: 395, vs: vs || [0, 0] });
{
  const run = (vs) => { let v = [0, 0]; const out = []; for (let i = 0; i < 6; i++) { const n = i % 2 ? [-1, 0] : [1, 0]; v = L(v, blow(n, i ? [n[0] * vs, 0] : [0, 0])); out.push(Math.round(Math.abs(v[0]))); } return out; };
  ok(run(0).slice(0, 4).every((v, i) => near(v, [395, 630, 770, 860][i], 6)), 'standing returns do not match Game Design\'s 395, 630, 770, 860: ' + run(0));
  ok(run(3500).slice(0, 4).every((v, i) => near(v, [395, 1510, 2170, 2500][i], 6)), 'rushed returns do not match Game Design\'s 395, 1,510, 2,170, 2,500: ' + run(3500));
}
ok(near(L([1000, 0], blow([1, 0], [3500, 0]))[0], 395 + 875, 1e-6), 'a hit from behind did not replace the body\'s speed');
ok(near(L([0, 1000], blow([1, 0]))[0], 395, 1e-6), 'a hit across did not replace the body\'s speed');
ok(near(L([1000, 0], blow([-1, 0], [3500, 0]))[0], -395, 1e-6), 'a body chased down from behind kept some of its speed');
ok(near(L([0, 0], blow([1, 0]), { heft: 2 })[0], 197.5, 1e-6), 'a body of twice the weight did not leave at half the push');
ok(near(L([0, -400], { n: [0, -1], push: 2000, vs: [0, 0], fall: true })[1], -2400, 1e-6) && near(L([0, -400], { n: [0, -1], push: 2000, vs: [0, 0], fall: true }, { addFall: false })[1], -2000, 1e-6), 'a spike does not add (or, by the other reading, replace) the fall');
ok(near(L([0, 0], { with: [3500, 0], m: 1 })[0], 1750, 1e-6), 'a tackle into a still body of equal weight is not half the tackler\'s speed');
ok(near(L([300, 0], { add: [0, 200] }, { heft: 2 })[1], 100, 1e-6) && near(L([300, 0], { add: [0, 200] })[0], 300, 1e-6), 'a shove is not added by weight');
for (const t of [blow([1, 0], [9000, 0]), { add: [9000, 0] }, { with: [9000, 0], m: 5 }]) ok(near(Math.hypot(...L([2400, 0], t)), 2500, 1e-6), 'a touch left the body faster than the cap');

// 3. flight: Game Design's passes, and the tower by the game's rule
function throwAt(v, deg) {
  const S = RL.start({ tower: { ...R0.tower, strength: 0 } }, 1), B = S.B, y0 = R0.floorY; Object.assign(B, { state: 'air', still: false, y: y0 + 0.01, vx: v * Math.cos(deg * Math.PI / 180), vy: v * Math.sin(deg * Math.PI / 180) });
  const x0 = B.x; let t = 0; while (B.lands === 0 && t++ < 600) RL.step(S, [idle, idle]); return { bh: RL.sdx(R0, x0, B.x) / BH, s: t / 60 };
}
for (const [v, deg, bh, sec] of [[395, 30, 3, 0.65], [820, 45, 15, 1.9], [1060, 45, 25, 2.5]]) { const g = throwAt(v, deg); ok(near(g.bh, bh, bh * 0.06) && near(g.s, sec, 0.1), `a throw at ${v} went ${g.bh.toFixed(1)} bh in ${g.s.toFixed(2)} s, not Game Design's ${bh} in ${sec}`); }
function atTower(v, strength, taken) {
  const S = RL.start({ cap: 5000, tower: { ...R0.tower, strength } }, 1), B = S.B; S.tower.taken = taken || 0; Object.assign(B, { state: 'air', still: false, x: RL.wrap(R0, -400), y: 500, vx: v, vy: 0 });
  for (let t = 0; t < 120; t++) { if (!S.ev.some((e) => e.k === 'tower')) { B.vy = 0; B.y = 500; } RL.step(S, [idle, idle]); const e = S.ev.find((x) => x.k === 'tower'); if (e) return { out: e.out, vx: B.vx, S }; } return { out: 'missed' };
}
for (const [v, s, out] of [[820, 1, 'bounce'], [1060, 1, 'through'], [1060, 5, 'bounce'], [1600, 5, 'embed'], [2050, 5, 'through'], [2400, 15, 'bounce'], [2500, 15, 'embed'], [3600, 15, 'through']]) ok(atTower(v, s).out === out, `a body at ${v} into a tower of strength ${s}: ${atTower(v, s).out}, not ${out}`);
ok(near(atTower(1000, 5).vx, -600, 1), 'a bounce does not give back 0.6 of the speed into the face');
ok(near(atTower(2200, 5).vx, 2200 * Math.sqrt(1 - 5 / (2200 / 900) ** 2), 1) && atTower(2200, 5).S.tower.down, 'a crash through did not keep the speed the rule says, or left the tower standing');
ok(atTower(1000, 5).S.tower.taken > 0.5 && atTower(1800, 5, 2).out === 'through', 'the tower does not remember what it has taken');

// 4. replay; the cap in play; a rush meets what it aimed for; a rush the partner spoiled stops short
const play = (seed, styles, over, ticks, each) => { const S = RL.start(over || {}, seed, {}); const log = []; for (let t = 0; t < ticks; t++) { RL.step(S, [0, 1].map((i) => RL.ai(S, i, styles[i], 20, 14))); if (each) each(S); log.push(S.B.x + S.B.y * 1e-3); } return { S, log }; };
ok(JSON.stringify(play(5, ['mix', 'mix'], {}, 3000).log) === JSON.stringify(play(5, ['mix', 'mix'], {}, 3000).log), 'the same seed played two different sittings');
ok(JSON.stringify(play(5, ['mix', 'mix'], {}, 1500).log) !== JSON.stringify(play(6, ['mix', 'mix'], {}, 1500).log), 'two seeds played the same sitting');
{
  let over = 0, met = 0, missed = 0, off = 0, fires = 0, hits = 0, wide = 0, short = 0, turned = 0;
  for (let seed = 1; seed <= 25; seed++) {
    let press = null, beam = null;
    play(seed, ['mix', 'mix'], {}, 3000, (S) => {
      for (const e of S.ev) {
        if (e.k === 'touch' && e.src !== 'through' && e.is > S.R.cap + 1e-6) over++;
        if (e.k === 'press') press = { who: e.who, at: S.t + e.n, n: S.chain.length };
        else if (press && e.k === 'touch' && e.who === press.who && S.chain.length - 1 === press.n) { met++; if (Math.abs(S.t - press.at) > 4) off++; press = null; }
        else if (press && e.k === 'short' && e.who === press.who) { if (S.chain.length === press.n && S.B.state === 'air') missed++; else short++; press = null; }
        if (e.k === 'fire' && e.aimed) { fires++; beam = { b: S.beams[S.beams.length - 1], n: S.chain.length }; beam.u = beam.b.u.slice(); }
      }
      if (beam && (beam.b.u[0] !== beam.u[0] || beam.b.u[1] !== beam.u[1])) turned++;
      if (beam && (beam.b.touched || S.chain.length !== beam.n || !S.beams.includes(beam.b))) { if (beam.b.touched) hits++; else if (S.chain.length === beam.n) wide++; beam = null; }
    });
  }
  ok(over === 0, over + ' touches left the body over the cap');
  ok(met > 100 && missed === 0, 'a rush nobody else spoiled missed (' + missed + ' of ' + (met + missed) + ')');
  ok(off <= met * 0.03, 'a rush met the body more than 4 ticks from when it said, ' + off + ' of ' + met);
  ok(hits > 50 && wide === 0, 'an aimed beam that nobody spoiled missed (' + wide + ', against ' + hits + ' that hit)');
  ok(turned === 0, 'a beam turned after it was fired');
}
{   // two beams on one body add
  const push = (n) => { const S = RL.start({ g: 0, tower: { ...R0.tower, strength: 0 } }, 1), B = S.B; Object.assign(B, { state: 'air', still: false, x: 3000, y: 1500 }); S.P.forEach((p) => { p.x = 9000; }); [[1, 0], [0, 1]].slice(0, n).forEach((u, i) => S.beams.push({ who: i, x: 3000 - u[0] * 300, y: 1500 - u[1] * 300, u, stage: 0, t: 0, touched: false })); for (let t = 0; t < 8; t++) RL.step(S, [idle, idle]); return [B.vx, B.vy, S.chain.some((c) => c.src === 'crossed')]; };
  const a = push(1), b = push(2); ok(a[0] > 0 && a[1] === 0 && !a[2], 'one beam does not push along its own line alone'); ok(near(b[0], a[0], 1e-6) && b[1] > 0 && b[2], 'two beams on one body do not both push it');
}
{   // a spent juggle: the next catch is a spike, and then it is out of play
  let bad = 0, forced = 0; for (let k = 1; k <= 40; k++) { const c = serve({ over: { catches: 3 } }, k).chain.filter((x) => x.who >= 0); if (c.length > 5) bad++; if (c[4]) { forced++; if (c[4].src !== 'spike') bad++; } }
  ok(bad === 0 && forced > 20, 'after the last catch the next hit was not a spike, or the body was still in play after it');
}
{   // the computer takes its time, and draws nothing it should not
  let soon = 0, n = 0; for (let k = 1; k <= 30; k++) { const c = serve({ react: 20, patience: 0 }, k).chain.filter((x) => x.who >= 0); for (let i = 1; i < c.length; i++) { n++; if (c[i].t - c[i - 1].t < 14) soon++; } } ok(soon === 0 && n > 100, 'the computer hit it sooner than a person could, ' + soon + ' of ' + n);
}

// 5. what FINDINGS.md says, held to the sums (60 serves each; the lab prints the full tables)
const B = (o) => batch(o, 60), climbs = (o) => med(B(o).map((x) => x.climbs)), third = (o) => med(B(o).map((x) => x.sp[3] || 0));
ok(climbs({}) === 3, 'aimed at each other and let come, a rally no longer climbs three times: ' + climbs({}));
ok(climbs({ aim: 'line', patience: 0 }) <= 1 && climbs({ aim: 'rise', patience: 0 }) <= 1, 'a hit along the striker\'s own way, or 30 degrees up, now makes a rally climb');
ok(climbs({ patience: 0, over: { late: 14 } }) === 3 && third({ patience: 0 }) < 0.8 * third({ patience: 0, over: { late: 14 } }), 'a rush that leaves late no longer gives players who press at once the full climb');
ok(climbs({ over: { late: 14 }, patience: 0, gap: 12 }) <= 1, 'partners 12 body heights apart now get a climbing rally');
ok(climbs({ over: { share: 0 } }) === 0 && climbs({ over: { share: 0.6 } }) <= 1 && climbs({ over: { keep: 0 } }) <= 1, 'the ends of the sliders no longer kill the climb');
ok(batch({ over: { catches: 0, window: 0 }, stopAt: 20 }, 60).filter((x) => x.never).length >= 20, 'with no limits, rallies now stop by themselves');
ok(third({ mash: 1 }) < 0.95 * third({}), 'mashing is now as good as timing');

// 5b. the later laws (lab.mjs --law 7 and 9): Game Design's own sums, then what FINDINGS.md says of them
const climbs3 = (go) => { let v = 707; return [1, 2, 3].map(() => (v = go(v))); }, PAGES = [['heavy', [1688, 2277, 2500]], ['medium', [1387, 1796, 2041]], ['light', [1154, 1422, 1583]]];
for (const [w, want] of PAGES) {
  const a = climbs3((v) => RL7.law(RL7.RULES, [-v, 0], { n: [1, 0], push: RL7.RULES.push[w], vs: [3500, 0], rush: true })[0]), b = climbs3((v) => RL9.law(RL9.RULES, [-v, 0], { n: [1, 0], push: RL9.RULES.push[w], vs: [3500, 0], rush: true, sent: RL9.RULES.sent })[0]);
  ok(a.every((v, i) => near(v, want[i], 1.5)) && b.every((v, i) => near(v, want[i], 1.5)), w + ' returns are not the page\'s: ' + a.map(Math.round) + ' on the seventh cut, ' + b.map(Math.round) + ' on the ninth');
}
{   // whose send it was, not the rush; whichever side the striker is on; the lunge
  const hit = (X, t) => X.law(X.RULES, [-1000, 0], { n: [1, 0], push: 301, vs: [0, 0], ...t })[0];
  ok(near(hit(RL7, { rush: false }), 901, 1e-6) && near(hit(RL9, { vs: [3500, 0], rush: true, sent: 1 }), 901, 1e-6), 'a lunge on the seventh cut, or a rush at your own body on the ninth, is more than a plain hit');
  ok(near(hit(RL9, { sent: 3.2 }), 963.2 + 600, 1e-6) && near(hit(RL9, { vs: [-3500, 0], sent: 3.2 }), 963.2 + 600, 1e-6), 'on the ninth cut the side the striker came from changes the send');
}
const rally = (law, over, gap = 24, o = {}) => batch({ law, aim: 'line', gap, vary: true, serve: 'any', patience: 0, ...o, over }, 60), share = (A, f) => A.filter(f).length / A.length, speed = (A, k) => med(A.map((x) => x.sp[k] || 0));
for (const gap of [24, 36]) { const A = rally(7, {}, gap); ok(speed(A, 3) < 0.9 * speed(A, 1) && share(A, (x) => x.rush[1]) < 0.15, 'on the seventh cut as written, a rally ' + gap + ' body heights apart now climbs, or its second return is a rush'); }
{ const one = rally(7, { claims: true }), best = rally(7, { claims: true, late: 14, rushRise: 15 });
  ok(speed(one, 3) > 1.2 * speed(one, 1) && share(best, (x) => x.builds[1]) > 0.85 && med(best.map((x) => x.returns)) === 6, 'on the seventh cut, our changes no longer make it climb'); }
for (const gap of [12, 24, 36]) for (const late of [0, 14]) { const A = rally(9, { late }, gap); ok(share(A, (x) => x.quarter) > 0.95 && share(A, (x) => x.drop) < 0.05 && med(A.map((x) => x.returns)) === 6, 'on the ninth cut a rally ' + gap + ' body heights apart no longer climbs and ends at six, the rush leaving ' + (late ? 'late' : 'at once')); }
for (const gap of [5, 8, 16]) for (const o of [{ stand: true }, {}]) { const A = rally(9, { tower: { ...R0.tower, strength: 0 } }, gap, o); ok(share(A, (x) => x.returns >= 4) > 0.95 && share(A, (x) => x.drop) < 0.05, 'on the ninth cut, ' + gap + ' body heights apart, players who ' + (o.stand ? 'stand' : 'rush') + ' lose the rally or send a dud'); }
ok(share(rally(9, {}, 24, { react: 36 }), (x) => x.quarter) > 0.95, 'on the ninth cut slow hands lose the climb');
ok(share(rally(9, {}, 24, { mash: 2 }), (x) => x.quarter) > 0.5, 'on the ninth cut two mashers no longer get a climbing rally');
{   // the ninth cut's own touches, in play
  const none = { ...R0.tower, strength: 0 }, air = (S, o) => Object.assign(S.B, { state: 'air', still: false, ...o });
  const spike = (by) => { const S = RL9.start({ tower: none }, 1); air(S, { x: 3000, y: 600, vx: 0, vy: 100, by, hand: by }); S.P[0].x = 3000; S.P[0].y = 1400; S.P[1].x = 6000; for (let t = 0; t < 200 && !S.chain.length; t++) RL9.step(S, [{ x: 0, y: -1, hit: t === 1 }, idle]); return S.chain[0] || {}; };
  const a = spike(1), b = spike(0); ok(a.src === 'spike' && near(a.is, 2500, 1) && b.src === 'spike' && b.is < 2300, 'a spike on the partner\'s send does not go down at the cap (' + Math.round(a.is) + '), or one on your own does (' + Math.round(b.is) + ')');
  const send = (by, way, apart = 24) => { const S = RL9.start({ tower: none }, 1), B = S.B; S.P[0].x = 3000; S.P[1].x = 3000 + apart * BH; S.P[0].y = S.P[1].y = 900; S.home = S.P.map((p) => p.x); air(S, { x: 3400, y: 900, vx: -1100, vy: 0, by, hand: by }); let off = null, sent = null;
    for (let t = 0; t < 400 && off === null && B.state === 'air'; t++) { RL9.step(S, [{ ...idle, ...way, hit: t === 1 }, idle]); if (!sent) sent = S.chain.find((c) => c.src === 'return'); if (sent && B.x >= S.P[1].x) off = (B.y - S.P[1].y) / BH; } return { is: sent ? sent.is : 0, off }; };
  const r = send(1, {}); ok(r.off !== null && Math.abs(r.off) < 1, 'the ninth cut\'s return does not come down at the partner: ' + r.off + ' body heights off');
  ok(near(send(1, { y: 1 }).is, 301, 1), 'an up strike on the partner\'s send is not today\'s: ' + send(1, { y: 1 }).is); ok(r.is > 1400 && send(0, {}).is < 1100, 'your own body counts 3.2 times, or your partner\'s doesn\'t: ' + [send(0, {}).is, r.is].map(Math.round));
  const T = RL9.start({ g: 0, tower: none }, 1); air(T, { x: 3000, y: 1500, vx: 1500, vy: 0 }); T.P.forEach((p) => { p.x = 9000; });
  T.beams.push({ who: 0, x: 3020, y: 700, u: [0, 1], stage: 0, t: 0, touched: false }); for (let t = 0; t < 20 && !T.beams.some((q) => q.touched); t++) RL9.step(T, [idle, idle]);
  ok(T.beams.some((q) => q.touched) && Math.abs(T.B.vx) < 1 && near(T.B.vy, 1000, 1), 'the ninth cut\'s beam does not take the body along itself: ' + [T.B.vx, T.B.vy].map(Math.round));
  const U = RL9.start({ g: 0, tower: none }, 1); air(U, { x: 3000, y: 900, vx: 0, vy: 0, by: 1, hand: 1 }); U.P[1].x = 9000; U.shots.push({ who: 0, x: 2950, y: 900, u: [1, 0], t: 0 }); for (let t = 0; t < 5; t++) RL9.step(U, [idle, idle]); ok(U.chain[0] && U.chain[0].src === 'bolt' && U.B.by === 1, 'a bolt changes hands');
}

// 6. the page says what the sums do
ok(html.includes("LINES = ['At your partner', 'On along the way you flew in']") && R0.toPartner === true && R0.late === 0, 'the two choices, or what they start on, have changed');
ok(!/id="kLate" checked/.test(html), 'the late rush is on to begin with');
for (const k of ['keep', 'share', 'cap', 'heft', 'catches', 'window']) ok(html.includes("{ k: '" + k + "', name:"), 'the slider for ' + k + ' is missing');

console.log((fails ? 'FAILED ' + fails + ' of ' : 'pass: ') + rows + ' rows');
process.exit(fails ? 1 : 0);
