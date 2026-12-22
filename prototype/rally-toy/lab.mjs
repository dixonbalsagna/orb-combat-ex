// The Rally Toy's lab: plays the toy's own sums with two computer partners, thousands of times, and prints what the rallies do.
//   node prototype/rally-toy/lab.mjs [sliders | limits | grid | people | mash | weight | tower | spike | beam | team | chains | all] [--n 200] [--page <file>]
// No browser, no Godot. The same seeds give the same tables.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), argv = process.argv.slice(2);
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : d; };
const html = fs.readFileSync(opt("--page", path.join(here, "index.html")), "utf8");
export const RL = new Function(html.match(/<script id="engine">([\s\S]*?)<\/script>/)[1] + '\nreturn RL;')();
const N = Number(opt('--n', 200)), BH = RL.BH, NONE = { catches: 0, window: 0 };

// ----- one serve, two computer partners
export function serve(o, seed) {
  const S = RL.start({ toPartner: false, ...o.over }, seed * 7919, { gap: o.gap || 24 }), pat = o.patience === undefined ? 14 : o.patience, max = o.max || 3600;
  S.P[0].ai.aim = S.P[1].ai.aim = o.aim || 'aim';
  let t = 0, top = 0; const st = o.styles || [o.style || 'rally', o.style || 'rally'];
  while (!S.log.length && t++ < max) {
    RL.step(S, [0, 1].map((i) => (o.mash && (o.mash === 2 || i === 0) && S.B.state === 'air' && S.P[i].state !== 'carry')
      ? { x: 0, y: 0, at: 0, hit: (t + i * 7) % (o.every || 18) < 3 }   // a masher: presses Hit over and over, looking at nothing
      : RL.ai(S, i, st[i], o.react || 20, pat)));
    if (S.B.state === 'air' && S.B.y > top) top = S.B.y;
    if (o.stopAt && S.chain.filter((c) => c.src === 'return').length >= o.stopAt) break;
  }
  return { ...(S.log[0] || { how: 'going', chain: S.chain.slice(), hits: S.B.hits }), top: top / BH };
}
const med = (a) => { if (!a.length) return NaN; const b = [...a].sort((x, y) => x - y); return b[b.length >> 1]; };
const pc = (n, of) => String(Math.round(100 * n / of)).padStart(4);
// how one serve went: climbs = returns in a row from the first, each at least 8 in 100 faster than the hit before it
export function read(d, over) {
  const cap = (over && over.cap) || RL.RULES.cap, h = d.chain.filter((c) => c.src === 'launch' || c.src === 'return'), r = h.slice(1);
  let climbs = 0; while (climbs < r.length && r[climbs].is >= h[climbs].is * 1.08) climbs++;
  return { returns: r.length, climbs, sp: h.map((c) => c.is), flat: r.filter((c) => c.is > cap * 0.98).length, never: r.length >= 20, how: d.how, top: d.top, gaps: h.slice(1).map((c, i) => c.t - h[i].t), on: r.map((c) => c.on), apart: h.map((c) => c.apart / BH) };
}
export function batch(o, n = N) { const out = []; for (let s = 1; s <= n; s++) out.push(read(serve(o, s), o.over)); return out; }
function row(label, o) {
  const A = batch(o), F = batch({ ...o, over: { ...o.over, ...NONE }, stopAt: 20 }, Math.min(N, 60));
  const sp = []; for (let k = 0; k <= 6; k++) { const a = A.map((x) => x.sp[k]).filter((v) => v !== undefined); sp.push(a.length >= A.length / 2 ? String(Math.round(med(a))).padStart(5) : '    -'); }
  console.log(`${label.padEnd(22)}| ${pc(A.filter((x) => x.climbs < 2).length, A.length)} ${String(100 - pc(A.filter((x) => x.climbs < 2).length, A.length)).padStart(4)} |${String(med(A.map((x) => x.climbs))).padStart(4)} ${String(med(A.map((x) => x.returns))).padStart(4)} ${String(med(A.map((x) => x.flat))).padStart(4)} | ${sp.join(' ')} | ${pc(F.filter((x) => x.never).length, F.length)} ${String(med(F.map((x) => x.returns))).padStart(4)}`);
}
const head = (t) => console.log(`\n${t}\n${'(in 100 serves)'.padEnd(22)}| dies grow |climb rets  top | speed: launch, then each return          | no limits: never stops, returns`);

const jobs = {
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
  team() {   // three plays nobody wrote, staged on purpose. Each line is what the one law does with them.
    const idle = { x: 0, y: 0 }, tell = (S) => S.chain.map((c) => `${c.who < 0 ? '' : c.who ? 'B ' : 'A '}${c.src} ${Math.round(c.is)}`).join(' > ') + (S.done ? `  [${S.done.how}${S.done.sp ? ' at ' + Math.round(S.done.sp) : ''}]` : '');
    const set = (o, bx, by) => { const S = RL.start({ tower: { ...RL.RULES.tower, strength: o.strength || 5 } }, 3); S.P[0].x = RL.wrap(S.R, o.a * BH); S.P[1].x = RL.wrap(S.R, o.b * BH); S.home = S.P.map((p) => p.x); S.P[0].y = S.P[1].y = o.y || by; Object.assign(S.B, { state: 'air', still: false, x: RL.wrap(S.R, bx * BH), y: by, vx: 0, vy: 0, lastT: 0 }); S.P[1].ai.seen = 0; return S; };
    console.log('\nthe ram: B tackles it at the tower (strength 5). A, behind B, does nothing, or beams the pair in the back');
    for (const stage of [-1, 0, 1]) {
      const S = set({ a: -52, b: -40 }, -30, 480), hold = stage < 0 ? 0 : S.R.beam.charge[stage]; S.B.vy = 160;
      const lead = stage === 1 ? 24 : 0;   // A winds the longer beam up first
      if (lead) for (let t = 0; t < lead; t++) { S.B.vy = 160; S.B.y = 480; RL.step(S, [{ ...idle, beam: true }, idle]); }
      for (let t = 0; t < 400 && !S.done; t++) RL.step(S, [{ ...idle, beam: t + lead < hold }, { ...idle, grab: t < 2 }]);
      console.log(['  no beam       ', '  stage 1 beam  ', '  stage 2 beam  '][stage + 1] + tell(S));
    }
    console.log('through the tower to a partner on the far side: A beams it, B waits 15 body heights beyond');
    for (const stage of [0, 1]) {
      const S = set({ a: -36, b: 17 }, -22, 520); S.B.vy = 420; const hold = S.R.beam.charge[stage];
      for (let t = 0; t < 600 && !S.done && S.chain.length < 4; t++) RL.step(S, [{ ...idle, beam: t < hold }, S.B.x < 9000 && S.B.x > 200 ? RL.ai(S, 1, 'rally', 20, 14) : idle]);
      console.log(`  stage ${stage + 1} beam  ` + tell(S));
    }
    console.log('the drop and lift: B spikes it down at A, who is under it and sends it back up');
    { const S = set({ a: -30, b: -28 }, -29, 1500); S.P[0].y = 150; S.B.vy = 100;
      for (let t = 0; t < 900 && !S.done; t++) { const spiked = S.chain.some((c) => c.src === 'spike'); RL.step(S, [{ x: 0, y: 1, hit: spiked && t % 6 < 3 && S.chain.length < 2 }, { x: 0, y: -1, hit: t === 1 }]); if (S.chain.length > 1 && !S.top) S.top = 0; if (S.chain.length > 1) S.top = Math.max(S.top, S.B.y); }
      console.log('  ' + tell(S) + `, up to ${Math.round((S.top || 0) / BH)} body heights`); }
  },
  chains() {   // random play: every press a coin toss, nobody aiming for anything. Which chains come out that nobody wrote?
    const seen = {}, ends = {}, marks = { 'a tower gives the pass back, and a player hits it on': 0, 'one player hits it into the other\'s beam, fired before the hit': 0, 'both beams push it at once': 0, 'a spike is caught under it and sent back up': 0, 'three bolts or more in a row keep it up': 0, 'a partner knocks it out of the tackler\'s arms': 0, 'a beam drives the tackler and the body on': 0, 'it goes through the tower and a player meets it on the far side': 0, 'a spike goes through the tower\'s roof': 0 };
    const n = N * 5, key = Object.keys(marks); let serves = 0, two = 0;
    for (let s = 1; s <= n; s++) {
      const S = RL.start({ toPartner: s % 2 === 0 }, s * 104729, { gap: 24, mid: -14 }), hold = [{}, {}], hits = new Set(); let t = 0, q = 0, bolts = 0, z = { rng: s * 31 + 7 };
      while (!S.log.length && t++ < 2400) {
        const inp = [0, 1].map((i) => { const H = hold[i]; for (const k of ['hit', 'beam', 'grab']) { if (H[k] > 0) H[k]--; else if (!H['w' + k]) { if (RL.rnd(z) < (S.B.state === 'ready' ? 0.02 : 0.03)) { H[k] = 2 + Math.floor(RL.rnd(z) * 40); H['w' + k] = 1; } } else H['w' + k] = 0; } if (RL.rnd(z) < 0.05) { H.x = Math.floor(RL.rnd(z) * 3) - 1; H.y = Math.floor(RL.rnd(z) * 3) - 1; } return { x: H.x || 0, y: H.y || 0, hit: H.hit > 0, beam: H.beam > 0, grab: H.grab > 0 }; });
        const held = S.B.held, before = S.beams.filter((b) => b.t > 0 && !b.touched).map((b) => b);
        RL.step(S, inp);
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
  const want = argv.filter((a, i) => !a.startsWith('--') && !(argv[i - 1] || '').startsWith('--')), list = !want.length || want[0] === 'all' ? Object.keys(jobs) : want;
  for (const j of list) { if (!jobs[j]) { console.log('no such job: ' + j + ' (' + Object.keys(jobs).join(', ') + ')'); process.exit(2); } jobs[j](); }
}
