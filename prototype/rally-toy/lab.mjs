// The Rally Toy's lab: plays the rally's sums with two computer partners, thousands of times, and prints what the rallies do.
// It starts from first-law.js, the law the toy began with, and builds the later two from it. The page plays the third (check.mjs holds the two to each other).
//   node prototype/rally-toy/lab.mjs --law 7 [climb | team | chains | all]   the second law, Game Design's seventh cut
//   node prototype/rally-toy/lab.mjs --law 9 [climb | close | team | chains | all]   the third, its ninth cut
//   node prototype/rally-toy/lab.mjs page [--page <file>]   the page itself, against the ninth cut alone and against Game Design's 5 body heights, for players who time it and players who mash. --page: another copy of it, such as an older one
//   node prototype/rally-toy/lab.mjs charged [--page <file>]   the page's charged return: how fast, how often a player gets one off, and what blows from a pack do to it
//   node prototype/rally-toy/lab.mjs [sliders | limits | grid | people | mash | weight | tower | spike | beam | team | chains | all] [--n 200]   the first law
// No browser, no Godot. The same seeds give the same tables; the ones quoted are in lab.txt, lab-7.txt and lab-9.txt.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : d; };
const source = fs.readFileSync(path.join(here, "first-law.js"), "utf8");
export const RL = new Function(source + '\nreturn RL;')();

// ----- the second law: Game Design's seventh cut (docs/design/co-op-setups.md, cc84adb70), on the switch --law 7.
// first-law.js is only read: these swaps are made on a copy in memory, and each must be found exactly once or the lab stops.
// Numbers are Game Design's page's, or today's from data/fight/horde.json, data/director/interrupts.json (the lunge) and sim/world/slide.gd (a launch's travel).
// The ninth cut (a923f7c7d) pays a change of hands, not the rush. On a body the partner sent the blow counts 3.2 times, from any distance; the striker's speed never counts;
// a blow keeps 0.6 of any speed against the way it sends, whichever side the striker is on; an up strike is today's; a return takes the flat arc that comes down at the partner,
// or the blow's own line when they are within 5 body heights; a bolt never changes hands; a beam carries the body along itself, sideways speed gone, by its stage.
export function seventh(src, cut = 7) {
  const swap = (a, b) => { if (src.split(a).length !== 2) throw new Error('first-law.js has changed, and this no longer fits it: ' + a.slice(0, 80)); src = src.replace(a, () => b); };
  swap('    next: 70   ', `    law: ${cut}, blow: 'medium',          // the attack that returns it: light 228, medium 301, heavy 395
    mult: 2.2, unit: 3500,           // a rush's blow is multiplied by 1 + mult x its speed along the line / unit; a lunge's and a standing hit's by exactly 1
    rehit: 0.85, handsFresh: true,   // each hit in a row by the same hands flies 0.85 as far; a change of hands starts that and the clock again
    ceiling: 1,                      // body heights over where it broke or last touched the ground: from there up a send goes level
    lunge: { reach: 4000 * 20 / 60, speed: 4000, least: 3, wind: { light: 6, medium: 10, heavy: 10 } },
    claims: false,                   // OURS, not the page's. true: a press at a body the partner sent is the rush, however near it is
    rushRise: null,                  // OURS. null: under the ceiling a rush's send keeps the table's rise (the page); a number: that many degrees
    broke: 'air',                    // 'air': the ceiling is counted from where the toy serves it, 3 body heights up; 'ground': from the ground, as for a standing enemy
    pairShares: true,                // a push on a tackled body is shared with the tackler (the page doesn't say)
    carry: [1000, 1414, 2000], sent: 3.2, close: 5,   // the ninth cut's: a beam's push by stage, what a blow counts on a body the partner sent, and how near they stand when there's no room for a return
    launchG: 1000, launchDrag: 0.55, travel: 1.5, hangTicks: 40, paceFloor: 0.25,
    next: 70   `);
  swap('push: { heavy: 395, level2: 820, level3: 1060, spike: 2000, bolt: 228 }', 'push: { tap: 707, level2: 1061, level3: 1414, light: 228, medium: 301, heavy: 395, spike: 2000, bolt: 228, beam: 395 }');
  // the law: the blow's own send times the rush, plus the keep; a spike is 2,000 plus the fall, and nothing for the dive
  swap('s = t.push / R.heft + (R.heftOnShare ? R.share / R.heft : R.share) * Math.max(0, t.vs[0] * t.n[0] + t.vs[1] * t.n[1]) + R.keep * into + back;',
    'if (R.law === 9) { into = t.plain ? 0 : Math.max(0, -(v[0] * t.n[0] + v[1] * t.n[1])); }\n      s = t.fall ? t.push * (t.sent || 1) + back : t.push * (t.sent || 1) / R.heft * (t.rush && R.law !== 9 ? 1 + R.mult * Math.max(0, t.vs[0] * t.n[0] + t.vs[1] * t.n[1]) / R.unit : 1) + R.keep * into;');
  swap('x = (v[0] * R.heft + t.with[0] * t.m) / (R.heft + t.m); y = (v[1] * R.heft + t.with[1] * t.m) / (R.heft + t.m);', 'x = t.with[0] * 0.5; y = t.with[1] * 0.5;');   // a tackle: on at half the tackler's speed
  swap('on: on, sv: sv, apart:', 'on: on, sv: sv, rush: !!t.rush, far: t.far, low: B.y < (S.R.broke === "ground" ? S.R.floorY : B.base) + S.R.ceiling * BH, apart:');
  // the body: whose hands, how many in a row, where its ceiling is, a launch's own flight, and the hang
  swap("crossed: false, held: -1 };", "crossed: false, held: -1, hand: -1, run: 0, base: Math.max(200, P.y), trv: 1, fl: false, k: 1 };");
  swap('if (B.held < 0) B.vy -= R.g * DT;', 'if (B.held < 0) { B.vy -= (B.fl ? R.launchG : R.g) * DT * B.k; if (B.fl) B.vx *= Math.pow(R.launchDrag, DT); }');
  swap('B.x = wrap(R, B.x + B.vx * DT); B.y += B.vy * DT;', 'B.x = wrap(R, B.x + B.vx * DT * B.k * B.trv); B.y += B.vy * DT * B.k;');
  swap('nx = ox + B.vx * DT;', 'nx = ox + B.vx * DT * B.k * B.trv;');
  swap('B.vx = (B.vx >= 0 ? 1 : -1) * v; B.vy = v; B.y += 0.01;', 'B.vx = (B.vx >= 0 ? 1 : -1) * v; B.vy = v; B.base = B.y; B.y += 0.01; B.fl = false; B.trv = 1; B.k = Math.min(1, Math.max(R.paceFloor, 2 * v / R.g * 60 / R.hangTicks));');
  swap('  function clone(B) {', `  function hang(S) {   // a send's arc takes at least hangTicks to land: its clock slows for it, never its path
    var R = S.R, B = S.B, c, n; B.fl = false; B.trv = 1; B.k = 1; if (B.spiked || B.held >= 0) return;
    c = clone(B); c.stop = 0; for (n = 1; n < R.hangTicks; n++) { flyTick(S, c, false); if (c.lands > B.lands || c.state === 'down') break; }
    B.k = n >= R.hangTicks ? 1 : Math.max(R.paceFloor, n / R.hangTicks);
  }
  function hands(S, i) {   // a hit by seat i: returns what the hits in a row leave of its send, and counts it
    var R = S.R, B = S.B, m;
    if (B.hand !== i) { if (R.handsFresh || B.hand < 0) { B.run = 0; B.firstT = S.t; B.spent = !!R.catches && B.hits >= R.catches; } B.hand = i; }
    m = Math.pow(R.rehit, B.run / 2); B.run++; return m;   // 0.85 of the distance is the root of it in speed
  }
  function clone(B) {`);
  // the line: the send table's rise, away from the side the striker came from; level from the ceiling up
  swap('return unit(sdx(R, from[0], B.x), B.y - from[1]);', 'return tableLine(S, sdx(R, from[0], B.x) >= 0 ? 1 : -1, R.blow, P.rush && P.rush.fly === \'rush\');');
  swap('  function atPartner(S, i, off) {', `  function tableLine(S, h, blow, rush) {
    var R = S.R, B = S.B, a = B.y >= (R.broke === 'ground' ? R.floorY : B.base) + R.ceiling * BH ? 0 : (rush && R.rushRise !== null ? R.rushRise : { light: 60, medium: 42, heavy: 30 }[blow]) * Math.PI / 180;
    return [h * Math.cos(a), Math.sin(a)];
  }
  function flatArc(S, i, push, sent) {   // the ninth cut's return: the lower of the two arcs that come down at the partner, at the speed this blow will give it; too weak to get there, as far towards them as it goes
    var R = S.R, B = S.B, O = S.P[1 - i], dx = sdx(R, B.x, O.x), dy = O.y - B.y, h = dx >= 0 ? 1 : -1, a = 0, k, v, s, q;
    dx = Math.max(1, Math.abs(dx));
    for (k = 0; k < 12; k++) {
      v = law(R, [B.vx, B.vy], { n: [h * Math.cos(a), Math.sin(a)], push: push, vs: [0, 0], sent: sent }); s = v[0] * v[0] + v[1] * v[1];
      q = s * s - R.g * (R.g * dx * dx + 2 * dy * s); a = q < 0 ? Math.PI / 4 : Math.atan((s - Math.sqrt(q)) / (R.g * dx));
    }
    return [h * Math.cos(a), Math.sin(a)];
  }
  function atPartner(S, i, off) {`);
  // a hit
  swap('over = B.spent, first = B.still;', 'first = B.still, r = P.rush, over = B.spent && !(r && r.ok && !(R.catches && B.hits >= R.catches)), m = 1, up, sent;');
  swap("    count(S);\n    B.spiked = spike;", "    count(S); up = R.law === 9 && way[1] > 0 && !way[0], sent = R.law === 9 && !first && !up && B.by === 1 - i ? R.sent : 1; if (!first) m = hands(S, i);\n    if (sent > 1 && !spike && !way[0] && !way[1] && len(sdx(R, P.x, S.P[1 - i].x), P.y - S.P[1 - i].y) > R.close * BH) n = flatArc(S, i, push * m, sent);\n    B.spiked = spike;");
  swap('push: spike ? Math.max(push, R.push.spike) : push, vs: [P.vx, P.vy], fall: spike });', "push: spike ? R.push.spike : first ? push : push * m, far: r ? r.far : 0, vs: r && r.fly === 'lunge' ? [0, 0] : [P.vx, P.vy], fall: spike, sent: sent, plain: up, rush: !first && !!r && r.fly === 'rush' });\n    if (first) { B.fl = true; B.k = 1; B.base = B.y; B.trv = 1 + (R.travel - 1) * Math.abs(n[0]) / (Math.abs(n[0]) + Math.abs(n[1])); } else hang(S);");
  // the press: in lunge reach it is today's lunge; beyond it, the rush
  swap("var P = S.P[i], m = solve(S, P);\n    if (!m)", "var P = S.P[i], R = S.R, B = S.B, d = len(sdx(R, P.x, B.x), B.y - P.y), near = kind === 'hit' && B.state === 'air' && d <= R.lunge.reach && !(R.claims && B.by === 1 - i), m = near ? { n: R.lunge.wind[R.blow] + Math.max(R.lunge.least, Math.ceil(d / (R.lunge.speed * DT))) } : solve(S, P);\n    if (!m)");
  swap("push: push || S.R.push.heavy, from: [P.x, P.y] };", "push: push || R.push[R.blow], from: [P.x, P.y], fly: near ? 'lunge' : 'rush', far: d / BH, n: m.n, ok: !B.spent };");
  swap('  function stepRush(S, i) {', `  function stepLunge(S, i) {   // today's: a wind-up, then a flight timed to land on its tick, following the body
    var P = S.P[i], R = S.R, B = clone(S.B), r = P.rush, left, k, dx, dy, side;
    if (S.B.state !== 'air' || S.B.spent && S.B.spiked) { free(P, 8); return; }
    P.t++; left = r.n - P.t;
    if (P.t <= R.lunge.wind[R.blow]) { drift(S, P, [0, 0]); if (P.t === R.lunge.wind[R.blow]) r.side = sdx(R, S.B.x, P.x) >= 0 ? 1 : -1; return; }
    dx = sdx(R, P.x, S.B.x); dy = S.B.y - P.y; if (len(dx, dy) > R.lunge.reach * 1.02) { free(P, 8); S.ev.push({ k: 'whiff', who: i }); return; }
    for (k = 0; k < left; k++) { flyTick(S, B, false); if (B.state === 'down') break; }
    side = r.side; dx = sdx(R, P.x, B.x) + side * 60; dy = B.y - P.y; k = Math.max(1, left + 1);
    P.vx = dx / k / DT; P.vy = dy / k / DT; P.x = wrap(R, P.x + dx / k); P.y = Math.max(R.floorY, P.y + dy / k); P.face = -side;
    if (left <= 0) { r.from = [wrap(R, S.B.x + side * 100), S.B.y]; strike(S, i, r.push, r.way, r.from, r.at); }
  }
  function stepRush(S, i) {
    if (S.P[i].rush.fly === 'lunge') { stepLunge(S, i); return; }`);
  swap('strike(S, i, R.push.heavy, way[0] || way[1] ? way', 'strike(S, i, R.push[R.blow], way[0] || way[1] ? way');
  swap(': R.push.heavy; P.held = 0;', ': R.push.tap; P.held = 0;');
  swap('count(S); B.spiked = false; B.row = 0; B.over = -1; B.state = \'air\';\n    touch(S, \'tackle\'', 'count(S); hands(S, i); B.spiked = false; B.row = 0; B.over = -1; B.state = \'air\'; B.fl = false; B.trv = 1; B.k = 1;\n    touch(S, \'tackle\'');
  // a shot pushes like a light, at the table's rise turned to its heading; a beam pushes once, like its break today
  swap("touch(S, 'bolt', s.who, { add: [s.u[0] * R.push.bolt, s.u[1] * R.push.bolt] });", "if (B.still) B.base = B.y; m = R.push.bolt * (R.law === 9 ? Math.pow(R.rehit, B.run++ / 2) : hands(S, s.who)); dx = tableLine(S, s.u[0] >= 0 ? 1 : -1, 'light'); B.spiked = false; touch(S, 'bolt', s.who, { add: [dx[0] * m, dx[1] * m] }); hang(S);");
  swap('var R = S.R, k, s, B = S.B, T = R.tower, dx;', 'var R = S.R, k, s, B = S.B, T = R.tower, dx, m;');
  swap('      now++;', '      now++; if (b.touched) continue;');
  swap("if (!b.touched) { count(S); B.state = 'air';", "if (!b.touched) { if (B.still) B.base = B.y; count(S); hands(S, b.who); B.state = 'air';");
  swap('c = B.held >= 0 ? R.heft / (R.heft + R.own) : 1;', 'c = B.held >= 0 && R.pairShares ? 0.5 : 1;');
  swap('{ add: [b.u[0] * G.push[b.stage] * c, b.u[1] * G.push[b.stage] * c] }', '{ add: beamAdd(S, b, c) }');
  swap('  function stepBeams(S) {', `  function beamAdd(S, b, c) {   // the seventh cut: one push. The ninth: the speed it has along the beam, plus the push, and nothing sideways; a second beam at the same time only adds its own
    var R = S.R, B = S.B, u = b.u, p = (R.law === 9 ? R.carry[b.stage] : R.push.beam) * c, a = B.vx * u[0] + B.vy * u[1];
    if (R.law !== 9 || S.beams.some(function (q) { return q !== b && q.touched && inBeam(S, q, B.x, B.y); })) return [u[0] * p, u[1] * p];
    return [u[0] * (a + p) - B.vx, u[1] * (a + p) - B.vy];
  }
  function stepBeams(S) {`);
  swap('b.touched = true; B.by = b.who; B.stop = 0;', 'b.touched = true; B.by = b.who; B.stop = 0; hang(S);');
  if (cut === 9) swap("B.by = s.who; S.shots.splice", "if (B.by < 0) B.by = s.who; S.shots.splice");
  // two beams on it: with one push each, both pushing inside one stream's length is what "at once" means
  swap("if (now > 1 && !B.crossed)", "if (now > 1 && S.beams.filter(function (q) { return q.touched; }).length > 1 && !B.crossed)");
  return src;
}
export const RL7 = new Function(seventh(source) + '\nreturn RL;')(), RL9 = new Function(seventh(source, 9) + '\nreturn RL;')();
const PAGE = new Function(fs.readFileSync(process.argv.includes("--page") ? process.argv[process.argv.indexOf("--page") + 1] : path.join(here, "index.html"), "utf8").match(/<script id="engine">([\s\S]*?)<\/script>/)[1] + '\nreturn RL;')();   // what the page plays (law 10 here)
const LAW = Number(opt('--law', 1)), E = LAW === 9 ? RL9 : LAW > 1 ? RL7 : RL;
const N = Number(opt('--n', 200)), BH = RL.BH, NONE = { catches: 0, window: 0 };

// ----- two readings of the time a send leaves
const still = [{ x: 0, y: 0 }, { x: 0, y: 0 }];
function flight(X, S) {   // the body's path from now if nobody touches it
  const T = structuredClone(S), p = []; for (let k = 0; k < 260; k++) { X.step(T, still); if (T.B.state !== 'air') break; p.push([T.B.x, T.B.y]); } return p;
}
const off = (X, S, i, q) => Math.hypot(X.sdx(S.R, S.P[i].x, q[0]), q[1] - S.P[i].y) / BH;
function times(X, S, i) {   // how long the last hit leaves partner i, who stays where they are: until it is within 3 body heights (Combat's measure), and the last press that still hits it
  const path = flight(X, S), arrive = path.findIndex((q) => off(X, S, i, q) <= 3) + 1, n0 = S.chain.length;
  const lands = (k) => { const T = structuredClone(S); for (let t = 0; t < k + 200; t++) { const inp = [{ x: 0, y: 0 }, { x: 0, y: 0 }]; inp[i].hit = t === k; X.step(T, inp); if (T.chain.slice(n0).some((c) => c.who === i)) return true; if (T.B.state !== 'air' || (t > k && T.P[i].state === 'free' && !T.P[i].buf)) return false; } return false; };
  let last = 0; for (let k = path.length; k > 0; k -= 2) if (lands(k)) { last = k; break; }
  return { arrive, last };
}
function stands(X, S, i, o) {   // a partner who holds their ground: they let it come and swing when it gets to them. Never a rush.
  const P = S.P[i], M = P.stand || (P.stand = { of: -1 }), inp = { x: 0, y: 0, hit: false };
  if (S.B.state !== 'air' || S.B.by === i || P.state !== 'free') return inp;
  if (M.of !== S.B.lastT) { M.of = S.B.lastT; M.path = flight(X, S); M.t = S.t; M.at = S.t + Math.max(4, Math.round((o.react || 20) + (X.rnd(S) + X.rnd(S) - 1) * 6)); }
  if (S.t < M.at) return inp;
  const k = S.t - M.t, left = M.path.slice(k); if (!left.length) return inp;
  const d = left.map((q) => off(X, S, i, q)), best = d.indexOf(Math.min(...d)), w = S.R.lunge.wind[S.R.blow] + Math.max(S.R.lunge.least, Math.ceil(d[0] * BH / (S.R.lunge.speed / 60)));
  inp.hit = best <= w && d[0] * BH <= S.R.lunge.reach && !P.hitPrev; return inp;
}

// ----- one serve, two computer partners
const toward = (X, S, i) => { const d = X.sdx(S.R, S.P[i].x, S.B.x); return Math.abs(d) > 20 ? Math.sign(d) : 0; };
export function serve(o, seed) {
  const X = ({ 1: RL, 7: RL7, 9: RL9, 10: PAGE })[o.law || LAW], z = { rng: seed * 6151 }, gap = (o.gap || 24) * (o.vary ? 0.85 + 0.3 * RL.rnd(z) : 1), meter = o.vary && X !== RL ? 1 + 0.285 * RL.rnd(z) : 1, u = X.RULES.push,
    S = X.start({ toPartner: false, ...o.over, ...(meter > 1 ? { push: { ...u, tap: u.tap * meter, level2: u.level2 * meter, level3: u.level3 * meter } } : {}) }, seed * 7919, { gap, mid: o.vary ? -gap / 2 - 8 : o.mid }), pat = o.patience === undefined ? 14 : o.patience, max = o.max || 3600;
  S.P[0].ai.aim = S.P[1].ai.aim = o.aim || 'aim';
  const serveAs = o.serve === 'any' ? Math.floor(RL.rnd(z) * 3) : o.serve;
  [0, 1].forEach((i) => { S.P[i].ai.plan = Array.isArray(o.plan) ? o.plan[i] : o.plan; });
  const last = [null, null], blow = { at: 0, who: -1, n: 0, hit: false }; let n = 0;
  // the pack: o.pack, a blow lands on each player this many seconds apart on average, never two within 8 ticks (horde.json play.spacingTicks). o.once: one blow a rally, on whoever is due to make the second return, 6 to 30 ticks after the first
  const hurt = (i, inp) => { const c = S.chain.at(-1); if (o.once && !blow.at && c && c.src === 'return' && S.B.state === 'air' && c.who !== i) { blow.at = S.t + 6 + Math.floor(RL.rnd(z) * 24); blow.who = i; blow.n = S.chain.length; } if (blow.at === S.t && blow.who === i && S.chain.length === blow.n) { inp.struck = true; blow.hit = true; } if (o.pack && S.B.state === 'air' && S.t - S.P[i].hurt >= 8 && RL.rnd(z) < 1 / (o.pack * 60 - 7)) inp.struck = true; return inp; };
  let t = 0, top = 0; const st = o.styles || [o.style || 'rally', o.style || 'rally'];
  while (!S.log.length && t++ < max) {
    if (o.heavies) S.P.forEach((p, i) => { if (p.rush) last[i] = p.rush.push; });
    X.step(S, [0, 1].map((i) => hurt(i, o.rhythm && (o.rhythm === 2 || i === 0) && S.B.state === 'air' && S.P[i].state !== 'carry'
      ? { x: o.stick ? toward(X, S, i) : 0, y: 0, strike: (t + i * 7) % (o.every || 18) < (o.hold || 14) }   // holds the charge 14 ticks (or a flick of the stick, 3) and lets go, every 18 ticks or o.every, looking at nothing
      : (o.mash && (o.mash === 2 || i === 0) && S.B.state === 'air' && S.P[i].state !== 'carry')
      ? { x: o.stick ? toward(X, S, i) : 0, y: 0, at: o.keys ? undefined : 0, hit: (t + i * 7) % (o.every || 18) < 3 }   // a masher: presses Hit over and over, looking at nothing; stick: with the left stick held toward the body all the while. keys: as a key press is, with no aim of its own (the older tables' mashers aim dead at the partner when the two are close, which no press does)
      : serveAs !== undefined && S.B.state === 'ready' ? { x: 0, y: 0, hit: i === S.server && t > 20 && t < 24 + S.R.charge[serveAs] + (serveAs ? 4 : 0) }   // a pass of one strength
      : o.stand && S.B.state === 'air' ? stands(X, S, i, o)
      : X.ai(S, i, st[i], o.react || 20, pat))));
    for (; n < S.chain.length; n++) if (S.chain[n].src === 'return') S.chain[n].heavy = last[S.chain[n].who] === S.R.push.heavy;
    if (o.time && S.B.state === 'air' && S.chain.length && !S.chain.at(-1).left && ['launch', 'return'].includes(S.chain.at(-1).src)) S.chain.at(-1).left = times(X, S, 1 - S.chain.at(-1).who);
    if (S.B.state === 'air' && S.B.y > top) top = S.B.y;
    if (o.stopAt && S.chain.filter((c) => c.src === 'return').length >= o.stopAt) break;
  }
  return { blow: blow.hit, ...(S.log[0] || { how: 'going', chain: S.chain.slice(), hits: S.B.hits }), top: top / BH };
}
const med = (a) => { if (!a.length) return NaN; const b = [...a].sort((x, y) => x - y); return b[b.length >> 1]; };
const pc = (n, of) => String(Math.round(100 * n / of)).padStart(4);
// how one serve went: climbs = returns in a row from the first, each at least 8 in 100 faster than the hit before it
export function read(d, over) {
  const cap = (over && over.cap) || RL.RULES.cap, h = d.chain.filter((c) => c.src === 'launch' || c.src === 'return'), r = h.slice(1);
  let climbs = 0; while (climbs < r.length && r[climbs].is >= h[climbs].is * 1.08) climbs++;
  const builds = [1.04, 1.08, 1.12].map((by) => r.length > 2 && r[1].is >= r[0].is * by && r[2].is >= r[1].is * by);   // for the 7th cut, whose passes can start faster than a first return: the 2nd and 3rd each faster than the one before
  return { builds, returns: r.length, climbs, sp: h.map((c) => c.is), flat: r.filter((c) => c.is > cap * 0.98).length, never: r.length >= 20, how: d.how, top: d.top, arrive: h.map((c) => c.left && c.left.arrive), last: h.map((c) => c.left && c.left.last), gaps: h.slice(1).map((c, i) => c.t - h[i].t), on: r.map((c) => c.on), rush: r.map((c) => c.rush), far: r.map((c) => c.far), quarter: r.length > 3 && r[3].is >= r[0].is * 1.25, low: r.map((c) => c.low), drop: r.some((c, i) => i && c.is < r[i - 1].is * 0.75), heavy: r.map((c) => !!c.heavy), blow: d.blow, apart: h.map((c) => c.apart / BH) };
}
export function batch(o, n = N) { const out = []; for (let s = 1; s <= n; s++) out.push(read(serve(o, s), o.over)); return out; }
function row(label, o) {
  const A = batch(o), F = batch({ ...o, over: { ...o.over, ...NONE }, stopAt: 20 }, Math.min(N, 60));
  const sp = []; for (let k = 0; k <= 6; k++) { const a = A.map((x) => x.sp[k]).filter((v) => v !== undefined); sp.push(a.length >= A.length / 2 ? String(Math.round(med(a))).padStart(5) : '    -'); }
  console.log(`${label.padEnd(22)}| ${pc(A.filter((x) => x.climbs < 2).length, A.length)} ${String(100 - pc(A.filter((x) => x.climbs < 2).length, A.length)).padStart(4)} |${String(med(A.map((x) => x.climbs))).padStart(4)} ${String(med(A.map((x) => x.returns))).padStart(4)} ${String(med(A.map((x) => x.flat))).padStart(4)} | ${sp.join(' ')} | ${pc(F.filter((x) => x.never).length, F.length)} ${String(med(F.map((x) => x.returns))).padStart(4)}`);
}
const head = (t) => console.log(`\n${t}\n${'(in 100 serves)'.padEnd(22)}| dies grow |climb rets  top | speed: launch, then each return          | no limits: never stops, returns`);

// the seventh cut's own questions. vary: each serve has its own distance (15 in 100 either way) and meter (empty to full: a pass up to 1.285 times faster);
// without it a table of 200 serves is one rally played 200 times, because the send table fixes the line. line: the send table's rise, level from the ceiling up (the page). The tower stands 8 body heights past the right-hand player.
const at7 = (gap, o) => ({ law: LAW === 9 ? 9 : 7, aim: 'line', gap, vary: true, ...o, over: { ...(o && o.over) } });
const mix = (o, over) => ({ ...o, over: { ...o.over, ...over } });

const jobs = {
  climb() {
    const top = (t) => console.log(`\n${t}\n${'(in 100 serves)'.padEnd(34)}| builds, by 4 / 8 / 12 | 4th | stumbles | returns | how fast it leaves: launch, then each return     | rushes, returns 1 to 4 | bh to it at the press, 1 to 4 | ticks since the last hit, 1 to 4 | top bh`);
    const line = (label, o) => {
      const A = batch(o), n = A.length, sp = [], ru = [];
      for (let k = 0; k <= 6; k++) { const v = A.map((x) => x.sp[k]).filter((x) => x !== undefined); sp.push(v.length >= n / 2 ? String(Math.round(med(v))).padStart(5) : '    -'); }
      for (let k = 0; k < 4; k++) { const v = A.map((x) => x.rush[k]).filter((x) => x !== undefined); ru.push(v.length ? pc(v.filter(Boolean).length, v.length) : '   -'); }
      console.log(`${label.padEnd(34)}|     ${[0, 1, 2].map((k) => pc(A.filter((x) => x.builds[k]).length, n)).join(' ')}    |${pc(A.filter((x) => x.quarter).length, n)} |   ${pc(A.filter((x) => x.drop).length, n)}   |${String(med(A.map((x) => x.returns))).padStart(5)}    | ${sp.join(' ')} |   ${o.law === 1 ? '   -   -   -   -' : ru.join('')}     |      ${[0, 1, 2, 3].map((k) => { const v = A.map((x) => x.far[k]).filter((x) => x !== undefined); return (v.length ? med(v).toFixed(0) : '-').padStart(4); }).join('')}         |       ${[0, 1, 2, 3].map((k) => { const v = A.map((x) => x.gaps[k]).filter((x) => x !== undefined); return (v.length ? String(med(v)) : '-').padStart(4); }).join('')}           | ${med(A.map((x) => x.top)).toFixed(0).padStart(4)}`);
    };
    // the seventh cut: the page, then our three changes one on top of the other, then each of the last two left out. The ninth: the page, and the page with the rush leaving late
    const NEXT = LAW === 9, NTH = NEXT ? '9th' : '7th', PAGE = [NEXT ? 'at once' : 'the page', {}], LATE = [NEXT ? 'leaving late' : 'the page, leaving late', { late: 14 }];
    const ONE = NEXT ? PAGE : ['1 the rush', { claims: true }], TWO = NEXT ? LATE : ['1+2 and it leaves late', { claims: true, late: 14 }], ALL = NEXT ? PAGE : ['1+2+3 and flies low', { claims: true, late: 14, rushRise: 15 }], NOT2 = NEXT ? LATE : ['1+3 (not late)', { claims: true, rushRise: 15 }], OURS = NEXT ? 'leaving at once' : '1+2+3', U = (...a) => [...new Set(a)];
    const run = (label, gap, over, o) => line(label, at7(gap, { patience: 0, serve: 'any', ...o, over }));
    console.log('builds: the 2nd and 3rd returns are each at least 4, 8 or 12 in 100 faster than the one before. 4th: the 4th return is at least a quarter faster than the 1st, however it got there. stumbles: some return is a quarter slower than the last.');
    console.log(NEXT ? 'at once: the page, with the rush leaving at the press. leaving late: it leaves 14 ticks before the meeting. In lunge reach (17.8 bh at the press) a press is a lunge either way.' : 'the page: in lunge reach (17.8 bh at the press) a press is a lunge, and never multiplies. Ours: 1, a press at a body the partner sent is always the rush. 2, it leaves 14 ticks before the meeting. 3, under the ceiling a rush sends it at 15 degrees, not the table\'s 42.');
    console.log('The players press as soon as they have seen it, unless it says so. Any pass: a tap, level 2 or level 3, one third each, the meter anywhere.');
    top('THE FIRST LAW, read the same way: aimed at the partner, heavies, 24 bh apart');
    for (const [w, o, v] of [['at once', { patience: 0 }, {}], ['let it come', { patience: 14 }, {}], ['at once, and it leaves late', { patience: 0 }, { late: 14 }]]) line(w, { law: 1, gap: 24, vary: true, ...o, over: v });
    top(NTH + ' cut: how far apart they stand. Mediums, any pass');
    for (const [n, v] of U(PAGE, LATE, ONE, TWO, ALL, NOT2)) for (const gap of [12, 18, 24, 30, 36, 48]) run(`${n}, ${gap} bh`, gap, v);
    top(NTH + ' cut, the page, players who let it come (press 14 ticks before the meeting)');
    for (const gap of [12, 18, 24, 30, 36, 48]) run(`${PAGE[0]}, ${gap} bh`, gap, {}, { patience: 14 });
    top(NTH + ' cut, the page, with one thing changed that is not a rule: how fast plain flight is between hits, and how far a lunge reaches. Mediums, any pass, 24 bh apart');
    for (const fly of [1400, 2000, 2800]) run(`${PAGE[0]}, flight ${fly}${fly === 1400 ? ' *' : ''}`, 24, { fly });
    for (const [w, v] of [['', {}], [', late', { late: 14 }]]) for (const reach of [14, 10, 7, 4]) run(`${PAGE[0]}, reach ${reach} bh${w}`, 24, { ...v, lunge: { ...E.RULES.lunge, reach: reach * BH } });
    top(NTH + ' cut: by the pass. Mediums, 24 bh apart');
    for (const [n, v] of U(PAGE, ONE, TWO, ALL)) for (const serve of [0, 1, 2]) run(`${n}, ${['tap', 'level 2', 'level 3'][serve]}`, 24, v, { serve });
    top(NTH + ' cut: by the attack. Any pass, 24 bh apart (today a heavy hit on a body in the air is a slam, so heavies never return it)');
    for (const [n, v] of U(PAGE, ONE, TWO, ALL)) for (const blow of ['light', 'medium', 'heavy']) run(`${n}, ${blow}`, 24, { ...v, blow });
    top(NTH + ' cut: how quick the players are (ticks from the hit to the press). Mediums, any pass, 24 bh apart');
    for (const [n, v] of U(ONE, NOT2, ALL)) for (const react of [10, 20, 30, 36]) run(`${n}, react ${react}`, 24, v, { react });
    top(NTH + ' cut, ' + OURS + ': how late it leaves (ticks before the meeting; 0, at the press). Mediums, any pass');
    for (const gap of [18, 24, 36]) for (const late of [0, 8, 11, 14, 17, 20, 26]) run(`${gap} bh, late ${late}`, gap, { ...ALL[1], late });
    if (!NEXT) for (const broke of ['air', 'ground']) { top(`${NTH} cut, 1+2: the rise of a rush's send under the ceiling. Mediums, any pass, broken ${broke === 'air' ? '3 bh up' : 'on the ground'}`); for (const gap of [24, 36]) for (const rushRise of [null, 30, 20, 15, 10, 0]) run(`${gap} bh, ${rushRise === null ? 'the table (42)' : rushRise + ' degrees'}`, gap, { ...TWO[1], broke, rushRise }); }
    if (!NEXT) { top(NTH + ' cut, ' + OURS + ': which way it goes. Mediums, any pass, 24 bh apart. aim: at the partner, up to 20 degrees off');
    for (const aim of ['line', 'aim']) run(aim, 24, ALL[1], { aim }); }
    top(NTH + ' cut, ' + OURS + ': the multiplier (at flat out on the seventh cut). Mediums, any pass, 24 bh apart');
    for (const m of [0, 0.5, 1, 1.5, 2.2, 3, 4]) run(`x${(1 + m).toFixed(1)}${m === 2.2 ? ' *' : ''}`, 24, { ...ALL[1], mult: m, sent: 1 + m });
    top(NTH + ' cut, ' + OURS + ': what ends it (stopped after 20 returns). Mediums, any pass, 24 bh apart');
    for (const [n, v] of [['as the page has it', {}], ['no fresh start at a change of hands', { handsFresh: false }], ['hits only', { window: 0 }], ['time only', { catches: 0 }], ['neither', { catches: 0, window: 0 }]]) run(n, 24, { ...ALL[1], ...v }, { stopAt: 20 });
    top(NTH + ' cut: mashing. One player, or both, tap every 18 ticks and look at nothing. Mediums, any pass, 24 bh apart');
    for (const [n, v] of U(PAGE, ALL)) for (const mash of [0, 1, 2]) run(`${n}, ${['nobody', 'one', 'both'][mash]}`, 24, v, { mash });
    if (NEXT) {
      for (const every of [8, 12, 30]) run(`at once, both, every ${every} ticks`, 24, {}, { mash: 2, every });
      top('9th cut: slow hands, close together (36 ticks from the hit to the press), on open ground. Mediums, any pass');
      for (const gap of [8, 12, 16]) run(`at once, ${gap} bh, react 36`, gap, { tower: { ...E.RULES.tower, strength: 0 } }, { react: 36 });
      top('9th cut, before the body keeps any speed (the page\'s piece C3 without C1). Mediums, any pass');
      for (const gap of [12, 18, 24]) run(`at once, ${gap} bh`, gap, { keep: 0 });
    }
  },
  sliders() {
    const G = { keep: [0, 0.2, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1], share: [0, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.6, 1], cap: [1500, 2000, 2500, 3000, 3500, 5000], heft: [0.5, 0.75, 1, 1.5, 2, 3], catches: [2, 3, 4, 6, 8, 12], window: [1, 1.5, 2, 2.5, 3, 4, 6] };
    for (const patience of [14, 0]) for (const k of Object.keys(G)) { head(`${k}, both players aim at each other and ${patience ? 'let it come' : 'press at once'}`); for (const v of G[k]) row(`${k} ${v}${v === RL.RULES[k] ? ' *' : ''}`, { over: { [k]: v }, patience }); }
  },
  limits() {
    head('one limit at a time, and neither (both players aim at each other and let it come)');
    for (const [name, over] of [['both, as designed', {}], ['hits only', { window: 0 }], ['time only', { catches: 0 }], ['neither', { catches: 0, window: 0 }]]) row(name, { over });
    console.log('\nwhat ends a rally with neither limit, 60 serves stopped after 20 returns: ' + JSON.stringify(batch({ over: NONE, stopAt: 20 }, 60).reduce((m, x) => { const k = x.never ? 'still going' : x.how; m[k] = (m[k] || 0) + 1; return m; }, {})));
  },
  grid() {
    for (const [name, patience] of [['let it come', 14], ['press at once', 0]]) {
      console.log(`\nkeep (down) by share (across): median climbs, then median returns at the cap, ${name}`);
      const sh = [0, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.6]; console.log('keep   ' + sh.map((v) => String(v).padStart(7)).join(''));
      for (const keep of [0, 0.2, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9]) console.log(String(keep).padEnd(7) + sh.map((share) => { const A = batch({ over: { keep, share }, patience }, Math.min(N, 80)); return `${med(A.map((x) => x.climbs))}/${med(A.map((x) => x.flat))}`.padStart(7); }).join(''));
    }
  },
  people() {
    head('which way the hit goes, and when it is pressed (the sliders as designed)\nline: on along the way the striker came in. rise: 30 degrees up toward the partner. aim: at the partner, up to 20 degrees off');
    for (const aim of ['line', 'rise', 'aim']) for (const patience of [0, 14]) for (const gap of [12, 24, 36, 48]) row(`${aim} ${patience ? 'wait' : 'now '} ${gap} bh`, { aim, patience, gap });
    head('the press claims it and the rush leaves late (14 ticks before the meeting); the players press at once');
    for (const gap of [12, 16, 20, 24, 36, 48]) row(`aim now ${gap} bh, late`, { patience: 0, gap, over: { late: 14 } });
    for (const react of [10, 20, 25, 30, 36]) row(`late, react ${react}`, { patience: 0, react, over: { late: 14 } });
    console.log('\nhow high the body goes in a rally, in body heights (the middle serve, and the highest 1 in 20)');
    for (const aim of ['line', 'rise', 'aim']) for (const patience of [0, 14]) { const a = batch({ aim, patience }).map((x) => x.top).sort((x, y) => x - y); console.log(`${aim} ${patience ? 'wait' : 'now'}`.padEnd(12) + a[a.length >> 1].toFixed(0).padStart(4) + a[Math.floor(a.length * 0.95)].toFixed(0).padStart(5)); }
    head('how quick the players are (ticks from the hit to the press; 24 bh apart)');
    for (const patience of [0, 14]) for (const react of [10, 15, 20, 25, 30, 36]) row(`${patience ? 'wait' : 'now '} react ${react}`, { patience, react });
    console.log('\nticks between one hit and the next (median), and how far apart the players are at the hit (body heights)');
    for (const patience of [0, 14]) { const A = batch({ patience }); console.log((patience ? 'let it come  ' : 'press at once').padEnd(16) + [0, 1, 2, 3, 4].map((k) => `${med(A.map((x) => x.gaps[k]).filter((v) => v !== undefined))}t ${Math.round(med(A.map((x) => x.apart[k + 1]).filter((v) => v !== undefined)))}bh`.padStart(10)).join('')); }
  },
  mash() {
    head('mashing: one player, or both, tap Hit every 18 ticks and look at nothing (24 bh apart, aimed at the partner)');
    for (const late of [0, 14]) for (const mash of [0, 1, 2]) row(`${late ? 'late' : 'now '} ${['no masher', 'one masher', 'two mashers'][mash]}`, { mash, over: { late } });
    for (const every of [6, 12, 30]) row(`now  two, every ${every}`, { mash: 2, every });
    console.log('\nwho hits it after a player\'s own hit: the partner, or the same player again (chasing their own send)');
    for (const late of [0, 14]) for (const mash of [0, 1, 2]) { let own = 0, all = 0; for (let k = 1; k <= N; k++) { const c = serve({ mash, over: { late } }, k).chain.filter((x) => x.who >= 0); for (let j = 1; j < c.length; j++) { all++; if (c[j].who === c[j - 1].who) own++; } } console.log(`${late ? 'late' : 'now '} ${['no masher', 'one masher', 'two mashers'][mash]}`.padEnd(18) + pc(own, all) + ' in 100 are their own again'); }
  },
  weight() {
    for (const heftOnShare of [false, true]) { head(`weight, the striker's share ${heftOnShare ? 'divided by the weight too' : 'as designed'}`); for (const heft of [0.5, 1, 2, 3]) row(`weight ${heft}`, { over: { heft, heftOnShare } }); }
  },
  tower() {
    console.log('\nwhat a tower does with a body that flies straight at it (the game\'s rule), by the body\'s speed');
    console.log('strength'.padEnd(22) + [400, 820, 1060, 1500, 1800, 2050, 2200, 2500, 3500].map((v) => String(v).padStart(9)).join(''));
    for (const [name, strength] of [['house 1', 1], ['low tower 5', 5], ['tall tower 15', 15]]) console.log(name.padEnd(22) + [400, 820, 1060, 1500, 1800, 2050, 2200, 2500, 3500].map((v) => {
      const S = RL.start({ tower: { ...RL.RULES.tower, strength }, cap: 5000 }, 1), B = S.B; B.state = 'air'; B.still = false; B.x = RL.wrap(S.R, -400); B.y = 500; B.vx = v; B.vy = 0; let out = 'missed';
      for (let t = 0; t < 120 && out === 'missed'; t++) { B.vy = 0; B.y = 500; RL.step(S, [{}, {}]); const e = S.ev.find((x) => x.k === 'tower'); if (e) out = e.out; } return out.padStart(9);
    }).join(''));
  },
  spike() {
    console.log('\na body pushed straight down at the top of its flight, or while it falls: speed when it reaches the ground (the crater follows it)');
    console.log('spiked from'.padEnd(18) + '| at rest     | falling 400 | falling 800    (falling: the fall added, section 5 / replaced, section 2)');
    for (const h of [2, 4, 8, 12, 20]) {
      const land = (v, addFall) => { const R = { ...RL.RULES, addFall }, w = RL.law(R, [0, -v], { n: [0, -1], push: R.push.spike, vs: [0, 0], fall: true }); return Math.round(Math.sqrt(w[1] * w[1] + 2 * R.g * h * BH)); };
      console.log(`${h} bh`.padEnd(18) + '| ' + `${land(0, true)}`.padEnd(12) + '| ' + `${land(400, true)} / ${land(400, false)}`.padEnd(12) + '| ' + `${land(800, true)} / ${land(800, false)}`);
    }
    console.log('the push at the hit, by how the striker comes in: standing ' + [[0, 0], [3500, 0], [2475, -2475], [0, -3500]].map((vs, i) => ['', 'level, flat out ', 'diving at 45 ', 'straight down '][i] + Math.round(-RL.law(RL.RULES, [0, 0], { n: [0, -1], push: 2000, vs, fall: true })[1])).join(', ') + ' (cap ' + RL.RULES.cap + ')');
    const up = (v, vs) => RL.law(RL.RULES, [0, -v], { n: [0, 1], push: 395, vs: [0, vs] })[1], far = (v) => `${Math.round(v)}, ${Math.round(v * v / 1200 / BH)} bh up, ${(2 * v / 600).toFixed(1)} s in the air`;
    console.log('a spike caught from under it and sent back up: standing ' + far(up(2150, 0)) + '; rushing up ' + far(up(2150, 3500)) + '. A level 3 pass straight up: ' + far(1060));
  },
  beam() {
    console.log('\na body crossing a beam at right angles: ticks inside it, and the speed it leaves with along the beam (stage 1 and 2)');
    for (const grip of [0, 0.05, 0.1, 0.2]) {
      const cells = [];
      for (const v of [0, 400, 820, 1500, 2500]) for (const stage of [0, 1]) {
        const S = RL.start({ grip, g: 600, tower: { ...RL.RULES.tower, strength: 0 } }, 1), P = S.P[0], idle = { x: 0, y: 0 };
        S.B.state = 'air'; S.B.still = false; S.B.x = RL.wrap(S.R, P.x + 1200); S.B.y = 1500; S.B.vx = 0; P.y = 1500;
        const reach = Math.ceil(1200 / (S.R.beam.front[stage] / 60)); S.B.vy = v; S.B.y = 1500 - v * reach / 60 - (v ? S.R.beam.half[stage] * 0.8 : 0) + 0.5 * 600 * (reach / 60) ** 2;
        S.beams.push({ who: 0, x: P.x, y: 1500, u: [1, 0], stage, t: 0, touched: false }); const b = S.beams[0]; let out = 0;
        for (let t = 0; t < 120; t++) { RL.step(S, [idle, idle]); if (b.touched) out = Math.max(out, S.B.vx); }
        cells.push(`${b.ticks || 0}t ${Math.round(out)}`.padStart(9));
      }
      console.log(`grip ${grip}`.padEnd(11) + ['at rest', '400', '820', '1500', '2500'].map((n, i) => `${n}:${cells[i * 2]}${cells[i * 2 + 1]}`).join(' | '));
    }
  },
  page() {   // what the page plays, for players who time it and players who mash
    console.log("Mediums, any pass, on open ground. ninth: the ninth cut alone. 5 bh: the page, with Game Design's 5 body heights for \"no room for a return\". page: as the page plays it" + (PAGE.RULES.close ? ', at ' + PAGE.RULES.close : '') + ".\nstick held: the masher holds the left stick toward the body all the while. The one who doesn't mash times it.\nstumbles: some return is at least a quarter slower than the one before. climbs: the 4th return is at least a quarter faster than the 1st. short: fewer than 4 returns.\n\nin 100 serves: stumbles / climbs / short, by how far apart they start\n" + ''.padEnd(40) + [5, 8, 12, 16, 24, 32].map((g) => ('| ' + g + ' bh').padEnd(16)).join(''));
    for (const [w, o] of [['both time it', { patience: 14 }], ['one mashes', { mash: 1 }], ['one mashes, stick held', { mash: 1, stick: true }], ['both mash', { mash: 2 }], ['both mash, stick held', { mash: 2, stick: true }], ['the same, tapping every 12 ticks', { mash: 2, stick: true, every: 12 }], ['the same, every 30', { mash: 2, stick: true, every: 30 }]].map(([w, o]) => [w, { ...o, keys: true }])) for (const [law, name, over] of [[9, 'ninth', {}], [10, '5 bh', { close: 5 }], [10, 'page', {}]])
      console.log((w + ', ' + name).padEnd(40) + [5, 8, 12, 16, 24, 32].map((gap) => { const A = batch({ law, aim: 'line', gap, vary: true, serve: 'any', ...o, over: { tower: { ...RL.RULES.tower, strength: 0 }, ...over } }, N), of = (f) => pc(A.filter(f).length, A.length); return ('|' + of((x) => x.drop) + of((x) => x.quarter) + of((x) => x.returns < 4)).padEnd(16); }).join(''));
  },
  charged() {   // the charged return: a strike pointed at the partner, a heavy once it has been held 12 ticks
    const OPEN = { tower: { ...RL.RULES.tower, strength: 0 } }, go = (gap, o) => batch({ law: 10, aim: 'line', gap, vary: true, serve: 'any', heavies: true, patience: 14, keys: true, ...o, over: { ...OPEN, ...o.over } }, N), GAPS = [8, 12, 16, 24, 32];
    const sp = (A, n = 6) => Array.from({ length: n }, (_, k) => { const a = A.map((x) => x.sp[k + 1]).filter((x) => x !== undefined); return a.length >= A.length / 2 ? String(Math.round(med(a))).padStart(5) : '    -'; }).join(' '), hv = (A) => pc(A.flatMap((x) => x.heavy).filter(Boolean).length, A.flatMap((x) => x.heavy).length || 1), of = (A, f) => pc(A.filter(f).length, A.length);
    const EARLY = { early: true, full: true }, SEE = { early: false, full: true }, NOW = { early: false, full: false }, C = ['charged', 'charged'];
    console.log('The page, on open ground, any pass, ' + N + ' serves a cell. A charged hit has to be held 12 ticks. After it is let go it still takes 10 ticks to wind up and at least 3 to fly, as any lunge does.');
    console.log('holds early: starts to hold as soon as they are free, and lets go as it arrives. holds on sight: starts once they have seen the partner hit it (20 ticks), and holds the full 12 even if that is late. on sight, lets go anyway: the same, but lets go as it arrives, full or not.\n');
    console.log('1. how fast each return leaves, 1st to 6th\n' + ''.padEnd(44) + ['12 bh apart', '24 bh apart'].map((x) => ('| ' + x).padEnd(39)).join('') + '| stumbles / short, 12 and 24 bh');
    for (const [w, o] of [['both tap mediums, timed', {}], ['both mash mediums, stick held', { mash: 2, stick: true }], ['both hold early', { styles: C, plan: EARLY }], ['both hold on sight', { styles: C, plan: SEE }], ['both on sight, let go anyway', { styles: C, plan: NOW }], ['one holds early, one taps', { styles: ['charged', 'rally'], plan: EARLY }], ['one holds early, one mashes', { mash: 1, stick: true, styles: ['rally', 'charged'], plan: EARLY }], ['both hold and let go, not looking', { rhythm: 2, stick: true }], ['the same, holding 13 of every 36', { rhythm: 2, stick: true, hold: 13, every: 36 }], ['not looking, on the thirteenth cut (see 5)', { rhythm: 2, stick: true, over: { takeBack: true } }], ['both hold early, on the thirteenth cut', { styles: C, plan: EARLY, over: { takeBack: true } }]]) { const A = [12, 24].map((g) => go(g, o)); console.log(w.padEnd(44) + A.map((a) => '| ' + sp(a) + '  ').join('') + '|' + A.map((a) => of(a, (x) => x.drop) + of(a, (x) => x.returns < 4)).join('  /')); }
    console.log('\n2. how often it comes off: heavies in 100 returns by the players who charge, stumbles in 100 rallies, and the ticks from one return to the next\n' + ''.padEnd(62) + GAPS.map((g) => ('| ' + g + ' bh').padEnd(16)).join(''));
    for (const [w, plan] of [['holds early', EARLY], ['holds on sight', SEE], ['on sight, lets go anyway', NOW], ['holds early, lets go up to 8 ticks out', { ...EARLY, slip: 8 }], ['holds on sight, lets go the moment it is full', { ...SEE, atOnce: true }], ['taps mediums, for comparison', null]]) for (const react of [12, 20, 36]) console.log((w + ', sees it in ' + react).padEnd(62) + GAPS.map((g) => { const A = go(g, plan ? { styles: C, plan, react, patience: plan.atOnce ? 999 : 14 } : { react }), G = A.flatMap((x) => x.gaps.slice(1)); return ('|' + hv(A) + ' ' + of(A, (x) => x.drop) + ' ' + String(G.length ? Math.round(med(G)) : '-').padStart(4)).padEnd(16); }).join(''));
    console.log('\n3. a pack around them: a blow lands on each player this often. It spoils a hold or a swing and stuns nobody. They start again after 20 ticks. 16 bh apart\ntaps if late: after a blow they let go of whatever they have when it arrives, instead of holding the full 12\n' + ''.padEnd(46) + '| heavies in 100 | stumbles | short | how fast each return leaves');
    const WHO3 = [['tap mediums', {}], ['hold early', { styles: C, plan: EARLY }], ['hold early, taps if late', { styles: C, plan: { ...EARLY, save: true } }]];
    for (const [w, o] of WHO3) for (const [n, p] of [['no blows', {}], ['every 4 seconds', { pack: 4 }], ['every 2 seconds', { pack: 2 }], ['every second', { pack: 1 }], ['every half second', { pack: 0.5 }]]) { const A = go(16, { ...o, ...p }); console.log((w + ', ' + n).padEnd(46) + '|      ' + hv(A) + '      |   ' + of(A, (x) => x.drop) + '   | ' + of(A, (x) => x.returns < 4) + '  | ' + sp(A)); }
    console.log('\n4. one blow in the middle: it lands on whoever is due to make the second return, 6 to 30 ticks after the first. What becomes of that return, in 100\n' + ''.padEnd(32) + ['12 bh', '16 bh', '24 bh'].map((x) => ('| ' + x + ': a heavy, a medium, none; ticks late').padEnd(46)).join(''));
    for (const [w, o] of WHO3) console.log(w.padEnd(32) + [12, 16, 24].map((g) => { const A = go(g, { ...o, once: true }).filter((x) => x.blow), Z = go(g, o), m2 = (Q) => med(Q.map((x) => x.gaps[1]).filter((x) => x !== undefined)), two = A.filter((x) => x.returns > 1); return ('|' + pc(two.filter((x) => x.heavy[1]).length, A.length) + pc(two.filter((x) => !x.heavy[1]).length, A.length) + pc(A.length - two.length, A.length) + '   ' + String(m2(A) - m2(Z)).padStart(3)).padEnd(46); }).join(''));
    console.log('\n5. the right stick mashed at the partner, looking at nothing, the left stick held toward the body. In the thirteenth cut that strike could hit a body you had just sent them; now it cannot. stumbles / climbs in 100 rallies, by how far apart they start\n' + ''.padEnd(52) + GAPS.map((g) => ('| ' + g + ' bh').padEnd(12)).join(''));
    for (const [w, o] of [['one flicks it, one times mediums', { rhythm: 1, hold: 3 }], ['one holds and lets go, one times mediums', { rhythm: 1 }], ['one holds and lets go, one holds early', { rhythm: 1, styles: ['rally', 'charged'], plan: EARLY }], ['one, slower: 13 of every 36, one holds early', { rhythm: 1, hold: 13, every: 36, styles: ['rally', 'charged'], plan: EARLY }], ['one, slower, one times mediums', { rhythm: 1, hold: 13, every: 36 }], ['both flick it', { rhythm: 2, hold: 3 }], ['both hold and let go', { rhythm: 2 }], ['both, slower', { rhythm: 2, hold: 13, every: 36 }]]) for (const takeBack of [true, false]) console.log((w + (takeBack ? ', 13th' : ', now')).padEnd(52) + GAPS.map((g) => { const A = go(g, { stick: true, ...o, over: { takeBack } }); return ('|' + of(A, (x) => x.drop) + ' ' + of(A, (x) => x.quarter)).padEnd(12); }).join(''));
  },
  close() {   // the ninth cut, near and far, standing and rushing
    const WHO = [['stand', { stand: true }, {}], ['rush, at once', { patience: 0 }, {}], ['rush, late', { patience: 0 }, { late: 14 }]], m0 = (a) => { const b = a.filter((x) => x > 0); return b.length ? String(med(b)).padStart(4) : '   -'; }, OPEN = { tower: { ...E.RULES.tower, strength: 0 } };
    console.log('\n9th cut, near and far, on open ground (no tower). stand: they hold their ground, let it come and swing as it reaches them, and never rush. rush: they press as soon as they have seen it and fly home between hits.');
    console.log('climbs twice: the 2nd and 3rd returns are each at least 8 in 100 faster than the one before. slower: returns at least a quarter slower than the one before, in 100 returns. gets to them: ticks from the hit until the body is within 3 body heights of a partner who stays put; never: in 100 hits, it does not come that near. last press: the latest one that still hits it.');
    for (const blow of ['medium', 'light']) {
      console.log(`\n${blow}s, any pass\n${'(in 100 serves)'.padEnd(26)}| climbs twice | 4 returns or more | slower | how fast it leaves: launch, then each return     | gets to them, after hits 0 to 3 | never | last press, after hits 0 to 3 | ticks since the last hit, 1 to 4 | top bh`);
      for (const [w, o, v] of WHO) for (const gap of [5, 8, 12, 16, 24, 30]) {
        const A = batch(at7(gap, { serve: 'any', time: true, ...o, over: { ...OPEN, blow, ...v } }), 100), n = A.length, sp = []; for (let k = 0; k <= 6; k++) { const a = A.map((x) => x.sp[k]).filter((x) => x !== undefined); sp.push(a.length >= n / 2 ? String(Math.round(med(a))).padStart(5) : '    -'); }
        const pairs = A.flatMap((x) => x.sp.slice(2).map((c, i) => c < x.sp[i + 1] * 0.75)), arr = A.flatMap((x) => x.arrive.slice(0, 4)).filter((x) => x !== undefined), col = (f) => [0, 1, 2, 3].map((k) => m0(A.map((x) => f(x)[k]).filter((x) => x !== undefined))).join('');
        console.log(`${(w + ', ' + gap + ' bh').padEnd(26)}|     ${pc(A.filter((x) => x.builds[1]).length, n)}     |       ${pc(A.filter((x) => x.returns >= 4).length, n)}        |  ${pc(pairs.filter(Boolean).length, pairs.length || 1)}  | ${sp.join(' ')} |        ${col((x) => x.arrive)}         | ${pc(arr.filter((x) => !x).length, arr.length)}  |       ${col((x) => x.last)}        |        ${col((x) => x.gaps)}          | ${med(A.map((x) => x.top)).toFixed(0).padStart(4)}`);
      }
    }
    console.log('\nthe same with a low tower 8 body heights behind one of them. Mediums, any pass, rushing at once: returns a quarter slower, in 100');
    for (const gap of [5, 8, 12]) { const p = batch(at7(gap, { serve: 'any', patience: 0 }), 100).flatMap((x) => x.sp.slice(2).map((c, i) => c < x.sp[i + 1] * 0.75)); console.log(`  ${gap} bh: ${pc(p.filter(Boolean).length, p.length).trim()}`); }
    console.log(`\nthe number itself: climbs twice / slower / the 4th return's speed, by what a blow counts on a partner's send. Rushing at once, any pass\n${''.padEnd(18)}| ${[2, 2.5, 2.8, 3.2, 3.6, 4, 5].map((m) => ('x' + m).padEnd(16)).join('| ')}`);
    for (const blow of ['medium', 'light']) for (const gap of [8, 12, 24]) console.log(`${(blow + 's, ' + gap + ' bh').padEnd(18)}| ` + [2, 2.5, 2.8, 3.2, 3.6, 4, 5].map((m) => { const A = batch(at7(gap, { serve: 'any', patience: 0, over: { ...OPEN, blow, sent: m } }), 100), p = A.flatMap((x) => x.sp.slice(2).map((c, i) => c < x.sp[i + 1] * 0.75)), v = A.map((x) => x.sp[4]).filter(Boolean); return `${pc(A.filter((x) => x.builds[1]).length, 100).trim()} / ${pc(p.filter(Boolean).length, p.length || 1).trim()} / ${v.length ? Math.round(med(v)) : '-'}`.padEnd(16); }).join('| '));
  },
  team() {   // three plays nobody wrote, staged on purpose. Each line is what the one law does with them.
    const idle = { x: 0, y: 0 }, tell = (S) => S.chain.map((c) => `${c.who < 0 ? '' : c.who ? 'B ' : 'A '}${c.src} ${Math.round(c.is)}`).join(' > ') + (S.done ? `  [${S.done.how}${S.done.sp ? ' at ' + Math.round(S.done.sp) : ''}]` : '');
    const set = (o, bx, by) => { const S = E.start({ ...o.over, tower: { ...E.RULES.tower, strength: o.strength || 5 } }, 3); S.P[0].x = E.wrap(S.R, o.a * BH); S.P[1].x = E.wrap(S.R, o.b * BH); S.home = S.P.map((p) => p.x); S.P[0].y = S.P[1].y = o.y || by; Object.assign(S.B, { state: 'air', still: false, x: E.wrap(S.R, bx * BH), y: by, vx: 0, vy: 0, lastT: 0 }); S.P[1].ai.seen = 0; return S; };
    console.log('\nthe ram: B tackles it at the tower (strength 5). A, behind B, does nothing, or beams the pair in the back');
    for (const stage of [-1, 0, 1]) {
      const S = set({ a: -52, b: -40 }, -30, 480), hold = stage < 0 ? 0 : S.R.beam.charge[stage]; S.B.vy = 160;
      const lead = stage === 1 ? 24 : 0;   // A winds the longer beam up first
      if (lead) for (let t = 0; t < lead; t++) { S.B.vy = 160; S.B.y = 480; E.step(S, [{ ...idle, beam: true }, idle]); }
      for (let t = 0; t < 400 && !S.done; t++) E.step(S, [{ ...idle, beam: t + lead < hold }, { ...idle, grab: t < 2 }]);
      console.log(['  no beam       ', '  stage 1 beam  ', '  stage 2 beam  '][stage + 1] + tell(S));
    }
    if (LAW > 1) {   // the page doesn't say whether a pushed pair weighs two bodies, or what a throw keeps of the carry
      const S = set({ a: -52, b: -40, over: { pairShares: false } }, -30, 480); S.B.vy = 160;
      for (let t = 0; t < 400 && !S.done; t++) E.step(S, [{ ...idle, beam: t < 12 }, { ...idle, grab: t < 2 }]); console.log('  the same, the beam pushing the pair as if it were one body  ' + tell(S));
      const T = set({ a: -52, b: -40, strength: 0 }, -30, 480); T.B.vy = 160;
      for (let t = 0; t < 400 && !T.done; t++) E.step(T, [idle, { ...idle, grab: t < 2, hit: t === 40 }]); console.log('  a tackle let go with a hit, across  ' + tell(T));
    }
    console.log('through the tower to a partner on the far side: A beams it, B waits 15 body heights beyond');
    for (const [stage, vx] of LAW > 1 ? [[0, 0], [1, 0], [2, 0], [1, 800]] : [[0, 0], [1, 0]]) {
      const S = set({ a: -36, b: 17 }, vx ? -26 : -22, 520); S.B.vy = 420; S.B.vx = vx; const hold = S.R.beam.charge[stage];
      for (let t = 0; t < 600 && !S.done && S.chain.length < 4; t++) E.step(S, [{ ...idle, beam: t < hold }, S.B.x < 9000 && S.B.x > 200 ? E.ai(S, 1, 'rally', 20, 14) : idle]);
      console.log(`  stage ${stage + 1} beam${vx ? ', the body already flying that way at ' + vx : ''}  ` + tell(S));
    }
    console.log('the drop and lift: B spikes it down at A, who is under it and sends it back up');
    { const S = set({ a: -30, b: -28 }, -29, 1500); S.P[0].y = 150; S.B.vy = 100;
      for (let t = 0; t < 900 && !S.done; t++) { const spiked = S.chain.some((c) => c.src === 'spike'); E.step(S, [{ x: 0, y: 1, hit: spiked && t % 6 < 3 && S.chain.length < 2 }, { x: 0, y: -1, hit: t === 1 }]); if (S.chain.length > 1 && !S.top) S.top = 0; if (S.chain.length > 1) S.top = Math.max(S.top, S.B.y); }
      console.log('  ' + tell(S) + `, up to ${Math.round((S.top || 0) / BH)} body heights`); }
  },
  chains() {   // random play: every press a coin toss, nobody aiming for anything. Which chains come out that nobody wrote?
    const seen = {}, ends = {}, marks = { 'a tower gives the pass back, and a player hits it on': 0, 'one player hits it into the other\'s beam, fired before the hit': 0, 'both beams push it at once': 0, 'a spike is caught under it and sent back up': 0, 'three bolts or more in a row keep it up': 0, 'a partner knocks it out of the tackler\'s arms': 0, 'a beam drives the tackler and the body on': 0, 'it goes through the tower and a player meets it on the far side': 0, 'a spike goes through the tower\'s roof': 0 };
    const n = N * 5, key = Object.keys(marks); let serves = 0, two = 0;
    for (let s = 1; s <= n; s++) {
      const S = E.start({ toPartner: LAW > 1 ? false : s % 2 === 0 }, s * 104729, { gap: 24, mid: -14 }), hold = [{}, {}], hits = new Set(); let t = 0, q = 0, bolts = 0, z = { rng: s * 31 + 7 };
      while (!S.log.length && t++ < 2400) {
        const inp = [0, 1].map((i) => { const H = hold[i]; for (const k of ['hit', 'beam', 'grab']) { if (H[k] > 0) H[k]--; else if (!H['w' + k]) { if (E.rnd(z) < (S.B.state === 'ready' ? 0.02 : 0.03)) { H[k] = 2 + Math.floor(E.rnd(z) * 40); H['w' + k] = 1; } } else H['w' + k] = 0; } if (E.rnd(z) < 0.05) { H.x = Math.floor(E.rnd(z) * 3) - 1; H.y = Math.floor(E.rnd(z) * 3) - 1; } return { x: H.x || 0, y: H.y || 0, hit: H.hit > 0, beam: H.beam > 0, grab: H.grab > 0 }; });
        const held = S.B.held, before = S.beams.filter((b) => b.t > 0 && !b.touched).map((b) => b);
        E.step(S, inp);
        const C = S.chain;
        for (; q < C.length; q++) {
          const c = C[q], p = C[q - 1], pp = C[q - 2];
          bolts = c.src === 'bolt' ? bolts + 1 : c.src === 'hop' ? 0 : c.who >= 0 ? 0 : bolts; if (bolts >= 3) hits.add(key[4]);
          if (p && c.who >= 0 && (p.src === 'bounce' || p.src === 'glance') && pp && pp.who >= 0) hits.add(key[0]);
          if (c.src === 'beam' && p && p.who >= 0 && p.who !== c.who && (p.src === 'return' || p.src === 'launch' || p.src === 'spike')) { const b = S.beams.find((x) => x.line === c); if (b && S.t - b.t < p.t) hits.add(key[1]); }
          if (c.src === 'crossed') hits.add(key[2]);
          if (p && p.src === 'spike' && c.src === 'return' && c.who !== p.who && c.is > 0 && S.B.vy > 0) hits.add(key[3]);
          if (held >= 0 && c.who >= 0 && c.who !== held && (c.src === 'return' || c.src === 'spike' || c.src === 'tackle')) hits.add(key[5]);
          if (held >= 0 && c.src === 'beam') hits.add(key[6]);
          if (p && p.src === 'through' && c.who >= 0 && pp && pp.src !== 'spike') hits.add(key[7]);
          if (c.src === 'through' && p && p.src === 'spike') hits.add(key[8]);
        }
      }
      const d = S.log[0]; if (!d) continue; serves++;
      const who = new Set(d.chain.filter((c) => c.who >= 0).map((c) => c.who)); if (who.size > 1) two++;
      hits.forEach((k) => marks[k]++); ends[d.how] = (ends[d.how] || 0) + 1;
      const word = d.chain.filter((c) => c.src !== 'hop').map((c, i, a) => (c.who < 0 ? c.src : (c.who === a[0].who ? 'A' : 'B') + ' ' + c.src)); if (who.size > 1 && word.length >= 3) { const w = word.slice(0, 5).join(' > ') + (word.length > 5 ? ' > ...' : '') + '  [' + d.how + ']'; seen[w] = (seen[w] || 0) + 1; }
    }
    console.log(`\nrandom presses, ${serves} serves, both players touched it in ${two}. Different chains of three or more touches by both players: ${Object.keys(seen).length}`);
    console.log('ends: ' + JSON.stringify(ends)); console.log('things with no line of their own in the sums, and how many serves showed them:');
    for (const k of key) console.log(String(marks[k]).padStart(6) + '  ' + k);
    console.log('some of the chains:'); Object.entries(seen).sort((a, b) => b[1] - a[1]).slice(0, 14).forEach(([k, v]) => console.log(String(v).padStart(6) + '  ' + k));
  }
};
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  if (LAW > 1) console.log(LAW === 9 ? "DON'T QUOTE THE MASHERS HERE: in the table headed \"mashing\", every row with \"one\" or \"both\" used a masher that aims dead at the partner when the two are close, which no key press does. Pressing as a key does: one masher, 99 rallies in 100 stumble and 8 climb (not 92 and 83); both, 44 and 67 (not 29 and 72). The \"nobody\" row and every other table stand. For the rule as it is now, see lab-page.txt." : "DON'T QUOTE THE MASHERS HERE: in the table headed \"mashing\", every row ending \"one\" or \"both\" used a masher that aims dead at the partner when the two are close, which no key press does. Pressing as a key does, on the page's rule: one masher, 100 rallies in 100 stumble and 4 climb (not 91 and 21); both, 85 and 0 (not 68 and 5). Rows ending \"nobody\" and every other table stand.");   // the older mashing tables keep their old masher (no keys: true), so the files say so
  if (LAW > 1) console.log(`Game Design's ${LAW === 9 ? 'NINTH cut (docs/design/co-op-setups.md at a923f7c7d)' : 'SEVENTH cut (docs/design/co-op-setups.md at cc84adb70), replaced since: the ninth is in lab-9.txt'}.\n`);
  const want = argv.filter((a, i) => !a.startsWith('--') && !(argv[i - 1] || '').startsWith('--')), list = !want.length || want[0] === 'all' ? Object.keys(jobs).filter((j) => LAW === 1 && !['climb', 'close', 'page', 'charged'].includes(j) || LAW > 1 && j === 'climb' || LAW === 9 && j === 'close' || (LAW > 1 && ['team', 'chains'].includes(j))) : want;
  for (const j of list) { if (!jobs[j]) { console.log('no such job: ' + j + ' (' + Object.keys(jobs).join(', ') + ')'); process.exit(2); } jobs[j](); }
}
