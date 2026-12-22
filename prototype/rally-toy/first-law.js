// The Rally Toy's first law (Game Design's sixth cut), kept word for word for the lab: lab.mjs builds the seventh and ninth cuts from it.
// The page itself plays the ninth, with the tenth's three additions.
// The rally's sums. No drawing, no page, no clock: one call to step() is one tick (a sixtieth of a second).
// Lengths are the game's units: 75 units is one body height. x runs round a small planet, y is up from the ground.
// ONE LAW: every change to the flying body's speed goes through touch(), whoever or whatever made it. There is no rule for any
// pay-off, chain or team move anywhere in this block. The check script holds it to that.
var RL = (function () {
  'use strict';
  var BH = 75, DT = 1 / 60;
  var RULES = {
    // the law's numbers: the sliders (Game Design's first values, docs/design/co-op-setups.md)
    keep: 0.6,          // the share of its speed a body coming at the hitter keeps, sent back
    share: 0.25,        // the share of the striker's own speed, along the line, that goes into the send
    cap: 2500,          // no body is faster than this after any touch
    heft: 1,            // the body's weight: a grunt is 1
    catches: 6,         // hits after the first before the juggle is spent (0: no limit)
    window: 2.5,        // seconds from the first catch before the juggle is spent (0: no limit)
    // choices this toy makes, or readings of the page it is testing
    heftOnShare: false, // true: the striker's share is divided by the body's weight as well (not in Game Design's page)
    toPartner: true,    // with no way held, or one toward the partner, a hit in the air goes at the partner; false: on along the line the striker came in on (page, section 4)
    late: 0,            // 0: a rush leaves at the press; n: the press claims it, and the rush leaves when the meeting is n ticks away (not in the page)
    addFall: true,      // a spike adds the fall the body already has (page, section 5); false: it replaces it (section 2)
    grip: 0,            // the share of its sideways speed a beam takes off a body each tick (0: Game Design's law as written)
    // the blows' own pushes, for a body of weight 1 at rest
    push: { heavy: 395, level2: 820, level3: 1060, spike: 2000, bolt: 228 },
    charge: [0, 20, 45],   // ticks held for a heavy, level 2, level 3
    // the world
    g: 600, round: 18000, floorY: 37, bounceBh: 1.5,
    tower: { x: 0, w: 300, h: 900, strength: 5 },
    speedUnit: 900, rebound: 0.6, along: 0.7, glance: 0.8391, floor: 60, embedFrom: 0.5, embedLine: 1500, inRow: 2,
    // the players
    fly: 1400, flat: 3500, ramp: 8, contact: 75, stop: 6, recover: 12, carryTicks: 90, grabWait: 90, own: 1,
    // shots and beams
    bolt: { speed: 3600, life: 90, r: 55, gap: 10 },
    beam: { charge: [12, 36, 60], front: [8400, 10800, 13200], lasts: [20, 36, 54], half: [110, 130, 150], push: [60, 80, 100], reach: 5400, wind: 6 },
    next: 70            // ticks after a body is down before the next one
  };

  function copy(o) { return JSON.parse(JSON.stringify(o)); }
  function rnd(S) {
    var t = (S.rng = (S.rng + 0x6D2B79F5) | 0);
    t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  function wrap(R, x) { x = x % R.round; return x < 0 ? x + R.round : x; }
  function sdx(R, a, b) { var d = (b - a) % R.round, h = R.round / 2; return d > h ? d - R.round : d < -h ? d + R.round : d; }   // from a to b, the short way
  function len(x, y) { return Math.sqrt(x * x + y * y); }

  // ---------------------------------------------------------------------------------------------- the one law
  // v: the body's velocity. t: the touch. Returns the velocity after it, never faster than the cap.
  //   a blow  { n: [x, y] its line, push, vs: [x, y] the striker's velocity, fall: true for a spike }
  //   a shove { add: [x, y] a change of speed for weight 1 }        (a bolt; a beam, once a tick)
  //   a face  { face: [x, y] outward, away, along }                 (a building gives back what it gives back)
  //   a pair  { with: [x, y], m }                                   (two bodies go on together)
  function law(R, v, t) {
    var x, y, sp, into, back, s, k;
    if (t.n) {
      into = v[0] * t.vs[0] + v[1] * t.vs[1] > 0 ? 0 : Math.max(0, -(v[0] * t.n[0] + v[1] * t.n[1]));   // how fast it was coming at the hitter; chased down from behind, nothing
      back = t.fall && R.addFall ? Math.max(0, v[0] * t.n[0] + v[1] * t.n[1]) : 0;   // a spike on a falling body
      s = t.push / R.heft + (R.heftOnShare ? R.share / R.heft : R.share) * Math.max(0, t.vs[0] * t.n[0] + t.vs[1] * t.n[1]) + R.keep * into + back;
      x = t.n[0] * s; y = t.n[1] * s;
    } else if (t.add) { x = v[0] + t.add[0] / R.heft; y = v[1] + t.add[1] / R.heft; }
    else if (t.face) {
      k = v[0] * t.face[0] + v[1] * t.face[1];   // below 0: into the face
      x = (v[0] - k * t.face[0]) * t.along + t.face[0] * t.away; y = (v[1] - k * t.face[1]) * t.along + t.face[1] * t.away;
    } else { x = (v[0] * R.heft + t.with[0] * t.m) / (R.heft + t.m); y = (v[1] * R.heft + t.with[1] * t.m) / (R.heft + t.m); }
    sp = len(x, y);
    if (sp > R.cap) { x *= R.cap / sp; y *= R.cap / sp; }
    return [x, y];
  }
  // The only place a body's velocity changes, but for gravity. src: what touched it. log: false for the ticks of a beam after its first.
  function touch(S, src, who, t, log) {
    var B = S.B, was = len(B.vx, B.vy), v = law(S.R, [B.vx, B.vy], t), sv = t.vs ? len(t.vs[0], t.vs[1]) : 0,
      on = t.n && was > 1 ? (sv > 1 ? -(B.vx * t.vs[0] + B.vy * t.vs[1]) / was / sv : -(B.vx * t.n[0] + B.vy * t.n[1]) / was) : 0;   // on: 1 met head-on, 0 across, -1 from behind
    B.vx = v[0]; B.vy = v[1]; B.still = false;
    if (log === false) return;
    S.chain.push({ t: S.t, src: src, who: who, was: was, is: len(v[0], v[1]), x: B.x, y: B.y, on: on, sv: sv, apart: len(sdx(S.R, S.P[0].x, S.P[1].x), S.P[0].y - S.P[1].y) });
    B.lastT = S.t;
    S.ev.push({ k: 'touch', src: src, who: who, was: was, is: len(v[0], v[1]), x: B.x, y: B.y, on: on });
  }

  // ---------------------------------------------------------------------------------------------- the start
  function seat(x) {
    return { x: x, y: 260, vx: 0, vy: 0, face: 1, state: 'free', t: 0, rush: null, buf: '', bufT: -99, held: 0, lit: 0, grabT: -999, boltT: -99, hitPrev: false, beamPrev: false, grabPrev: false, ai: { seen: -1, act: '', at: 0, up: 0, level: 0 } };
  }
  function start(over, seed, setup) {
    var R = copy(RULES), k; for (k in over || {}) if (over[k] !== undefined) R[k] = over[k];
    setup = setup || {};
    var gap = (setup.gap || 24) * BH, mid = setup.mid === undefined ? -20 * BH : setup.mid * BH;
    var S = { R: R, t: 0, rng: seed | 0, P: [seat(wrap(R, mid - gap / 2)), seat(wrap(R, mid + gap / 2))], home: [wrap(R, mid - gap / 2), wrap(R, mid + gap / 2)],
              B: null, beams: [], shots: [], tower: { taken: 0, down: false, marks: 0 }, holes: [], chain: [], ev: [], served: 0, done: null, log: [] };
    S.P[1].face = -1;
    serve(S);
    return S;
  }
  function serve(S) {
    var R = S.R, who = S.served % 2, P = S.P[who], O = S.P[1 - who], side = sdx(R, P.x, O.x) >= 0 ? 1 : -1;
    var x = wrap(R, P.x + side * 130);
    S.B = { x: x, y: Math.max(200, P.y), vx: 0, vy: 0, still: true, stop: 0, by: -1, lands: 0, hits: 0, firstT: -1, spent: false, spiked: false, row: 0, over: -1, lastT: S.t, state: 'ready', spin: 0, crossed: false, held: -1 };
    S.server = who; S.served++; S.chain = []; S.done = null;
    S.ev.push({ k: 'serve', who: who });
  }

  // ---------------------------------------------------------------------------------------------- the flying body
  // One tick of flight, on S's own body or a copy of it (the forecast). real: also marks the tower, logs and ends the flight.
  function towerUp(S) { return !S.tower.down && S.R.tower.strength > 0; }
  function meet(S, B, face, real) {   // the game's rule for a sent body and a building (sim/core/meet.gd): angle first, then energy against strength
    if (B.held >= 0) { if (real) free(S.P[B.held], 12); B.held = -1; }   // a carried body meets it alone; the tackler stops at the face
    var R = S.R, vi = -(B.vx * face[0] + B.vy * face[1]), vp = Math.abs(B.vx * face[1]) + Math.abs(B.vy * face[0]), sp = len(vi, vp), u = R.speedUnit;
    var E = (sp / u) * (sp / u), s = Math.max(1e-9, R.tower.strength - S.tower.taken), out, away = 0, lost;
    if (vi < vp * R.glance) { out = 'glance'; away = vi >= R.floor ? vi * R.rebound : 0; }
    else if (E >= s) out = 'through';
    else if (E >= s * R.embedFrom && vi >= R.embedLine) out = 'embed';
    else if (vi >= R.floor && B.row < R.inRow) { out = 'bounce'; away = vi * R.rebound; }
    else out = 'stop';
    if (out === 'through') { var m = Math.sqrt(1 - s / E); lost = s; B.over = 1; if (real) touch(S, 'through', -1, { add: [B.vx * (m - 1) * R.heft, B.vy * (m - 1) * R.heft] }); else { B.vx *= m; B.vy *= m; } }
    else if (out === 'embed') { lost = E; if (real) { touch(S, 'embed', -1, { face: face, away: 0, along: 0 }); } B.vx = B.vy = 0; B.state = 'down'; }
    else { if (real) touch(S, out, -1, { face: face, away: away, along: R.along }); else { var v = law(R, [B.vx, B.vy], { face: face, away: away, along: R.along }); B.vx = v[0]; B.vy = v[1]; } lost = Math.max(0, E - (len(B.vx, B.vy) / u) * (len(B.vx, B.vy) / u)); B.row++; }
    if (real) { S.tower.taken += lost; S.tower.marks++; S.ev.push({ k: 'tower', out: out, x: B.x, y: B.y, E: E }); if (S.tower.taken >= R.tower.strength - 1e-9) { S.tower.down = true; S.ev.push({ k: 'fell' }); } }
    return out;
  }
  function flyTick(S, B, real) {
    var R = S.R, T = R.tower, ox, nx, half = T.w / 2 + 28, top = T.h + R.floorY, dir;
    if (B.stop > 0) { B.stop--; return; }
    if (B.still || B.state !== 'air') return;
    ox = sdx(R, T.x, B.x); var oy = B.y;
    if (B.held < 0) B.vy -= R.g * DT;
    B.x = wrap(R, B.x + B.vx * DT); B.y += B.vy * DT; B.spin += (B.vx >= 0 ? 1 : -1) * Math.min(0.5, len(B.vx, B.vy) / 6000);
    nx = ox + B.vx * DT;
    if (towerUp(S) && B.over !== 1) {
      if (Math.abs(ox) >= half && Math.abs(nx) < half || (ox < -half && nx > half) || (ox > half && nx < -half)) {
        dir = ox < 0 ? -1 : 1;
        if (B.y < top) { B.x = wrap(R, T.x + dir * half); if (meet(S, B, [dir, 0], real) === 'embed' && real) down(S, 'embed'); return; }
      } else if (Math.abs(nx) < half && oy >= top && B.y < top) {
        if (B.spiked) { B.y = top; if (meet(S, B, [0, 1], real) === 'embed' && real) down(S, 'embed'); return; }
        B.y = top; land(S, B, real, 'roof'); return;
      }
    }
    if (B.over === 1 && Math.abs(nx) >= half) B.over = -1;
    if (B.y <= R.floorY) { B.y = R.floorY; land(S, B, real, 'ground'); }
  }
  function land(S, B, real, on) {
    var R = S.R, v = Math.sqrt(R.bounceBh * BH * R.g * 0.5), sp = len(B.vx, B.vy);
    if ((B.spiked || B.held >= 0) && on === 'ground') { B.state = 'down'; if (real) { S.holes.push({ x: B.x, sp: sp }); if (S.holes.length > 14) S.holes.shift(); S.ev.push({ k: 'crater', sp: sp, x: B.x }); down(S, 'crater', sp); } return; }
    B.lands++;
    if (B.lands > 1) { B.state = 'down'; if (real) down(S, 'landed'); return; }
    B.vx = (B.vx >= 0 ? 1 : -1) * v; B.vy = v; B.y += 0.01;   // its first landing hops, as the game's juggle does today
    if (real) { S.chain.push({ t: S.t, src: 'hop', who: -1, was: sp, is: len(v, v), y: B.y }); S.ev.push({ k: 'hop', x: B.x, y: B.y }); }
  }
  function down(S, how, sp) {
    var B = S.B, i; B.state = 'down'; B.vx = B.vy = 0;
    for (i = 0; i < 2; i++) if (S.P[i].state === 'rush' || S.P[i].state === 'carry') free(S.P[i], 8);
    S.done = { how: how, t: S.t, sp: sp || 0, chain: S.chain.slice(), hits: B.hits, spent: B.spent };
    S.log.push(S.done); S.ev.push({ k: 'down', how: how });
  }
  function clone(B) { var c = {}, k; for (k in B) c[k] = B[k]; return c; }

  // Where a rush from P can meet the body: the first tick its known path is within what flat-out flight can cover. Null: it lands first.
  function reachBy(R, sp, n) { var a = R.flat / R.ramp, up = Math.max(0, Math.ceil((R.flat - sp) / a)), m = Math.min(n, up); return DT * (m * sp + a * m * (m + 1) / 2 + (n - m) * R.flat); }
  function solve(S, P, most) {
    var R = S.R, B = clone(S.B), n, d, sp = P.state === 'rush' ? len(P.vx, P.vy) : 0, lands = B.lands;
    if (B.state !== 'air' && B.state !== 'ready' || B.spent && B.spiked) return null;
    for (n = 1; n <= (most || 360); n++) {
      flyTick(S, B, false);
      if (B.state === 'down') return null;
      d = len(sdx(R, P.x, B.x), B.y - P.y);
      if (d <= R.contact + reachBy(R, sp, n)) return { n: n, x: B.x, y: B.y, hop: B.lands > lands };
    }
    return null;
  }
  // Where a beam meets it: the first tick the front gets to where the body is. (Game Design's lead. It is worked out once, at the fire.)
  function lead(S, P, stage) {
    var R = S.R, B = clone(S.B), n, d;
    for (n = 1; n <= 200; n++) {
      flyTick(S, B, false); if (B.state === 'down') return null;
      d = len(sdx(R, P.x, B.x), B.y - P.y);
      if (n > R.beam.wind && d <= R.beam.front[stage] * DT * (n - R.beam.wind) && d <= R.beam.reach) return { n: n, x: B.x, y: B.y };
    }
    return null;
  }

  // ---------------------------------------------------------------------------------------------- the players
  function free(P, t) { P.state = t ? 'wait' : 'free'; P.t = t || 0; P.rush = null; P.vx *= 0.2; P.vy *= 0.2; }
  function unit(x, y) { var l = len(x, y) || 1; return [x / l, y / l]; }
  // The blow's line. A held way decides it; with none, the way the striker came at the body does (bearing, not a menu).
  function lineOf(S, i, way, from, at) {
    var R = S.R, P = S.P[i], O = S.P[1 - i], B = S.B, side = sdx(R, P.x, B.x) >= 0 ? 1 : -1, up = way[1] > 0, dn = way[1] < 0, h = way[0], a;
    if (at !== undefined && at !== null) return atPartner(S, i, at);
    if (dn) { a = sdx(R, from[0], B.x); a = Math.max(-0.342, Math.min(0.342, a / 400)); return [a, -Math.sqrt(1 - a * a)]; }   // down, tilted at most 20 degrees away from the striker's side
    if (up && h) return [h * 0.7071, 0.7071];
    if (up) return [side * 0.2588, 0.9659];
    if (h && !B.still && R.toPartner && h === (sdx(R, B.x, O.x) >= 0 ? 1 : -1)) return atPartner(S, i, 0);
    if (h) return [h * 0.8660, 0.5];
    if (B.still) { h = sdx(R, P.x, O.x) >= 0 ? 1 : -1; return [h * 0.7071, 0.7071]; }   // a launch with no way held goes up toward your partner
    if (R.toPartner) return atPartner(S, i, 0);
    return unit(sdx(R, from[0], B.x), B.y - from[1]);
  }
  function atPartner(S, i, off) {   // the way to the partner, lifted by what the fall will take off on the way; off: the thumb's error, radians
    var R = S.R, O = S.P[1 - i], B = S.B, dx = sdx(R, B.x, O.x), dy = O.y - B.y, t = len(dx, dy) / Math.min(R.cap, 1500), u = unit(dx, dy + 0.5 * R.g * t * t), c = Math.cos(off), z = Math.sin(off);
    return [u[0] * c - u[1] * z, u[0] * z + u[1] * c];
  }
  function strike(S, i, push, way, from, at) {   // a blow lands: the one law, and the juggle's count
    var P = S.P[i], B = S.B, R = S.R, n = lineOf(S, i, way, from, at), spike = n[1] < -0.9, over = B.spent, first = B.still;
    if (over && !spike) { n = lineOf(S, i, [0, -1], from); spike = true; }   // a spent juggle: the next catch slams it (the game's rule today)
    if (B.held >= 0) free(S.P[B.held], 12);   // knocked out of the tackler's arms
    count(S);
    B.spiked = spike; B.row = 0; B.over = -1; B.held = -1; B.state = 'air';
    touch(S, first ? 'launch' : spike ? 'spike' : 'return', i, { n: n, push: spike ? Math.max(push, R.push.spike) : push, vs: [P.vx, P.vy], fall: spike });
    B.by = i; B.stop = R.stop;
    P.face = n[0] >= 0 ? 1 : -1; free(P, R.stop + R.recover);
  }
  function count(S) {   // a catch, by anyone, with anything
    var B = S.B, R = S.R;
    if (B.still) return;
    B.hits++; if (B.firstT < 0) B.firstT = S.t;
    if (R.catches && B.hits >= R.catches) B.spent = true;
  }
  function begin(S, i, kind, way, at, push) {   // a press at the body: fly at where it is going to be
    var P = S.P[i], m = solve(S, P);
    if (!m) { S.ev.push({ k: 'noreach', who: i }); return false; }
    P.state = 'rush'; P.t = 0; P.rush = { kind: kind, way: way, at: at, push: push || S.R.push.heavy, from: [P.x, P.y] };
    S.ev.push({ k: 'press', who: i, kind: kind, n: m.n });
    return true;
  }
  function stepRush(S, i) {
    var P = S.P[i], R = S.R, B = S.B, m = solve(S, P), d, sp, u, dist;
        if (!m) { free(P, 8); S.ev.push({ k: 'short', who: i }); return; }
    d = [sdx(R, P.x, m.x), m.y - P.y]; dist = len(d[0], d[1]);
    if (P.t > 0 && dist > 2 * R.contact && P.vx * d[0] + P.vy * d[1] < 0) { free(P, 8); S.ev.push({ k: 'short', who: i }); return; }   // it is behind the striker now: a rush never turns to follow
    if (R.late && P.t === 0 && !B.still && !m.hop && m.n > R.late && sdx(R, P.x, B.x) * B.vx + (B.y - P.y) * B.vy < 0) { drift(S, P, [0, 0]); return; }   // claimed, and still coming: let it come
    u = unit(d[0], d[1]); sp = Math.min(R.flat, len(P.vx, P.vy) + R.flat / R.ramp);
    P.vx = u[0] * sp; P.vy = u[1] * sp; P.t++; P.face = u[0] >= 0 ? 1 : -1;
    P.x = wrap(R, P.x + P.vx * DT * Math.min(1, dist / (sp * DT + 1e-9))); P.y = Math.max(R.floorY, P.y + P.vy * DT * Math.min(1, dist / (sp * DT + 1e-9)));
    if (m.n <= 1 || len(sdx(R, P.x, B.x), B.y - P.y) <= R.contact) {
      if (P.rush.kind === 'hit') strike(S, i, P.rush.push, P.rush.way, P.rush.from, P.rush.at);
      else tackle(S, i);
    }
  }
  function tackle(S, i) {   // two bodies go on together: their momentum, shared by weight
    var P = S.P[i], B = S.B;
    if (B.held >= 0) free(S.P[B.held], 12);
    count(S); B.spiked = false; B.row = 0; B.over = -1; B.state = 'air';
    touch(S, 'tackle', i, { with: [P.vx, P.vy], m: S.R.own });
    B.held = i; B.by = i; P.state = 'carry'; P.t = 0; P.rush = null; P.grabT = S.t;
  }
  function stepCarry(S, i, hit, letGo, way) {
    var P = S.P[i], B = S.B, R = S.R, sp;
    P.t++; P.vx = B.vx; P.vy = B.vy;
    if (hit) { B.held = -1; strike(S, i, R.push.heavy, way[0] || way[1] ? way : [B.vx >= 0 ? 1 : -1, 0], [P.x, P.y], S.P[i].throwAt); return; }
    if (letGo || P.t >= R.carryTicks) { B.held = -1; free(P, 12); return; }
    sp = len(B.vx, B.vy) || 1; P.x = wrap(R, B.x - B.vx / sp * 60); P.y = Math.max(R.floorY, B.y - B.vy / sp * 60);
  }
  function fire(S, i, stage) {
    var P = S.P[i], m = S.B.state === 'air' || S.B.state === 'ready' ? lead(S, P, stage) : null, u;
    u = m ? unit(sdx(S.R, P.x, m.x), m.y - P.y) : [P.face, 0];
    P.face = u[0] >= 0 ? 1 : -1;
    S.beams.push({ who: i, x: P.x, y: P.y, u: u, stage: stage, t: -S.R.beam.wind, touched: false });
    P.state = 'wait'; P.t = S.R.beam.wind + S.R.beam.lasts[stage]; P.vx = P.vy = 0;
    S.ev.push({ k: 'fire', who: i, stage: stage, aimed: !!m });
  }
  function bolt(S, i) {
    var P = S.P[i], R = S.R, B = clone(S.B), n, d, u = [P.face, 0];
    if (S.t - P.boltT < R.bolt.gap) return;
    P.boltT = S.t;
    if (B.state === 'air' || B.state === 'ready') for (n = 1; n <= R.bolt.life; n++) { flyTick(S, B, false); d = len(sdx(R, P.x, B.x), B.y - P.y); if (d <= R.bolt.speed * DT * n) { u = unit(sdx(R, P.x, B.x), B.y - P.y); break; } }
    P.face = u[0] >= 0 ? 1 : -1;
    S.shots.push({ who: i, x: P.x + u[0] * 40, y: P.y + u[1] * 40, u: u, t: 0 });
    S.ev.push({ k: 'bolt', who: i });
  }

  // inp: { x, y: -1, 0 or 1; hit, beam, grab: held or not }
  function stepSeat(S, i, inp) {
    var P = S.P[i], R = S.R, B = S.B, way = [inp.x || 0, inp.y || 0], hit = inp.hit && !P.hitPrev, up = !inp.hit && P.hitPrev, grab = inp.grab && !P.grabPrev, bUp = !inp.beam && P.beamPrev, k, u;
    P.hitPrev = !!inp.hit; P.beamPrev = !!inp.beam; P.grabPrev = !!inp.grab;
    if (P.state === 'rush') { stepRush(S, i); return; }
    if (P.state === 'carry') { P.throwAt = inp.at; stepCarry(S, i, hit, grab, way); return; }
    if (hit || grab) { P.buf = hit ? 'hit' : 'grab'; P.bufT = S.t; }   // a press a little early still counts
    if (P.state === 'wait') { if (--P.t <= 0) P.state = 'free'; P.held = 0; P.lit = inp.beam ? P.lit : 0; drift(S, P, [0, 0]); return; }
    if (P.buf && S.t - P.bufT <= 12) { if (P.buf === 'hit') hit = true; else grab = true; } P.buf = '';
    if (inp.beam) { P.lit++; drift(S, P, way); return; }
    if (bUp && P.lit) { k = P.lit; P.lit = 0; if (k < R.beam.charge[0]) bolt(S, i); else fire(S, i, k >= R.beam.charge[2] ? 2 : k >= R.beam.charge[1] ? 1 : 0); return; }
    if (B.state === 'ready') {   // a body at rest: hold to wind up, let go to launch
      if (inp.hit) { P.held++; drift(S, P, [way[0] * 0.3, way[1] * 0.3]); return; }
      if (up && P.held) {
        k = P.held >= R.charge[2] ? R.push.level3 : P.held >= R.charge[1] ? R.push.level2 : R.push.heavy; P.held = 0;
        if (len(sdx(R, P.x, B.x), B.y - P.y) < 400) { P.vx = P.vy = 0; strike(S, i, k, way, [P.x, P.y]); } else begin(S, i, 'hit', way, null, k);
        return;
      }
    } else if (hit && B.state === 'air') { if (begin(S, i, 'hit', way, inp.at)) return; }
    if (grab && S.t - P.grabT >= R.grabWait && (B.state === 'air' || B.state === 'ready')) { if (begin(S, i, 'grab', way)) return; }
    P.held = 0; drift(S, P, way);
  }
  function drift(S, P, way) {   // plain flight
    var R = S.R, u = way[0] || way[1] ? unit(way[0], way[1]) : [0, 0], f = R.fly * Math.min(1, len(way[0], way[1]));
    P.vx += (u[0] * f - P.vx) * 0.15; P.vy += (u[1] * f - P.vy) * 0.15;
    P.x = wrap(R, P.x + P.vx * DT); P.y = Math.max(R.floorY, Math.min(3000, P.y + P.vy * DT));
    if (way[0]) P.face = way[0] > 0 ? 1 : -1; else if (Math.abs(P.vx) < 60) P.face = sdx(R, P.x, S.B.x) >= 0 ? 1 : -1;
  }

  // ---------------------------------------------------------------------------------------------- shots and beams
  function stepShots(S) {
    var R = S.R, k, s, B = S.B, T = R.tower, dx;
    for (k = S.shots.length - 1; k >= 0; k--) {
      s = S.shots[k]; s.t++; s.x = wrap(R, s.x + s.u[0] * R.bolt.speed * DT); s.y += s.u[1] * R.bolt.speed * DT; dx = sdx(R, T.x, s.x);
      if ((B.state === 'air' || B.state === 'ready') && len(sdx(R, s.x, B.x), B.y - s.y) <= R.bolt.r + 30) {
        count(S); B.state = 'air'; B.row = 0; B.over = -1;
        touch(S, 'bolt', s.who, { add: [s.u[0] * R.push.bolt, s.u[1] * R.push.bolt] }); B.by = s.who; S.shots.splice(k, 1); continue;
      }
      if (s.t > R.bolt.life || s.y < 0 || (towerUp(S) && Math.abs(dx) < T.w / 2 && s.y < T.h)) S.shots.splice(k, 1);
    }
  }
  function inBeam(S, b, px, py) {   // is a place inside the stream now? The stream runs from its tail to its front.
    var R = S.R, G = R.beam, f, tail, dx, dy, a, c;
    if (b.t <= 0) return null;
    f = Math.min(G.reach, G.front[b.stage] * DT * b.t); tail = G.front[b.stage] * DT * Math.max(0, b.t - G.lasts[b.stage]);
    dx = sdx(R, b.x, px); dy = py - b.y; a = dx * b.u[0] + dy * b.u[1]; c = dx * b.u[1] - dy * b.u[0];
    return a >= tail && a <= f + 60 && Math.abs(c) <= G.half[b.stage] ? { a: a, c: c } : null;
  }
  function stepBeams(S) {
    var R = S.R, G = R.beam, k, b, B = S.B, m, c, now = 0;
    for (k = S.beams.length - 1; k >= 0; k--) {
      b = S.beams[k]; b.t++;
      if (G.front[b.stage] * DT * (b.t - G.lasts[b.stage]) > G.reach) { S.beams.splice(k, 1); continue; }
      if (B.state !== 'air' && B.state !== 'ready') continue;
      m = inBeam(S, b, B.x, B.y); if (!m) continue;
      now++;
      if (!b.touched) { count(S); B.state = 'air'; B.row = 0; B.over = -1; B.spiked = false; }
      c = B.held >= 0 ? R.heft / (R.heft + R.own) : 1;   // a carried body weighs what the pair weighs
      touch(S, 'beam', b.who, { add: [b.u[0] * G.push[b.stage] * c, b.u[1] * G.push[b.stage] * c] }, !b.touched);
      if (!b.touched) b.line = S.chain[S.chain.length - 1];
      b.touched = true; B.by = b.who; B.stop = 0; b.ticks = (b.ticks || 0) + 1;
      if (R.grip) { c = B.vx * b.u[1] - B.vy * b.u[0]; touch(S, 'beam', b.who, { add: [-b.u[1] * c * R.grip * R.heft, b.u[0] * c * R.grip * R.heft] }, false); }
      if (S.chain[S.chain.length - 1] === b.line) b.line.is = len(B.vx, B.vy);   // the record's speed, until something else touches it
    }
    if (now > 1 && !B.crossed) { B.crossed = true; S.ev.push({ k: 'crossed' }); S.chain.push({ t: S.t, src: 'crossed', who: -1, was: 0, is: len(B.vx, B.vy), y: B.y }); }
  }

  // ---------------------------------------------------------------------------------------------- one tick
  function step(S, inp) {
    var B, R = S.R, i, first;
    S.ev = []; S.t++; B = S.B;
    first = S.t % 2;   // neither seat always goes first
    for (i = 0; i < 2; i++) stepSeat(S, (i + first) % 2, inp[(i + first) % 2]);
    stepShots(S); stepBeams(S);
    if (B.state === 'air') flyTick(S, B, true);
    if (R.window && B.firstT >= 0 && S.t - B.firstT >= R.window * 60) B.spent = true;
    if (S.done && S.t - S.done.t >= R.next) { if (S.tower.down) S.tower = { taken: 0, down: false, marks: 0 }; serve(S); }
    return S;
  }

  // ---------------------------------------------------------------------------------------------- the computer
  // It sees a touch, takes its time (ticks), then does one thing. style: rally, spike, beam, tackle, bolt, mix. One seed, one replay.
  // patience: 0, it presses as soon as it has reacted; n, it lets the body come and presses when the meeting is n ticks away or less.
  function ai(S, i, style, react, patience) {
    var P = S.P[i], O = S.P[1 - i], B = S.B, R = S.R, A = P.ai, inp = { x: 0, y: 0, hit: false, beam: false, grab: false }, last = B.lastT, r, m;
    react = react || 20;
    if (B.state === 'ready') {
      if (S.server !== i) { A.seen = -1; return goHome(S, i, inp); }
      if (A.seen !== -2 - S.served) { A.seen = -2 - S.served; A.at = S.t + 24 + Math.floor(rnd(S) * 20); A.level = rnd(S) < 0.5 ? 1 : 2; A.act = 'serve'; }
      if (S.t >= A.at && S.t < A.at + R.charge[A.level] + 4) inp.hit = true;
      return inp;
    }
    if (B.state !== 'air') return goHome(S, i, inp);
    if (P.state === 'carry') { if (P.t > A.up) { inp.hit = !P.hitPrev; inp.y = A.level ? -1 : 1; if (!A.level) inp.at = A.off; } return inp; }
    if (A.seen !== last) {   // something touched it: decide again
      A.seen = last; r = rnd(S);
      A.act = style === 'mix' ? (B.hits >= 1 && r < 0.3 ? 'spike' : r < 0.55 ? 'rally' : r < 0.75 ? 'beam' : 'tackle') : style;
      A.at = S.t + Math.max(4, Math.round(react + (rnd(S) + rnd(S) - 1) * 6)); A.up = 8 + Math.floor(rnd(S) * 20); A.level = rnd(S) < 0.6 ? 1 : 0;
      A.stage = rnd(S) < 0.5 ? 0 : 1; A.off = (rnd(S) + rnd(S) - 1) * 0.35;   // up to 20 degrees off, most often under 10
      if (B.by === i && style !== 'solo') A.act = 'watch';   // its own send: the partner's turn
    }
    if (P.state !== 'free' || A.act === 'watch') { if (P.lit && A.act === 'beam') inp.beam = P.lit < R.beam.charge[A.stage] + 1; return A.act === 'watch' ? goHome(S, i, inp) : inp; }
    if (S.t < A.at) return goHome(S, i, inp);
    if (patience && (A.act === 'rally' || A.act === 'spike' || A.act === 'tackle') && B.lands === 0) {
      m = solve(S, P);
      if (m && !m.hop && m.n > patience && sdx(R, P.x, B.x) * B.vx + (B.y - P.y) * B.vy < 0) return goHome(S, i, inp);   // still coming: let it come
    }
    if (A.act === 'beam') { inp.beam = P.lit < R.beam.charge[A.stage] + 1; return inp; }
    if (A.act === 'bolt') { inp.beam = !P.beamPrev && S.t - P.boltT >= R.bolt.gap; return inp; }
    if (A.act === 'tackle') { if (S.t - P.grabT < R.grabWait) A.act = 'rally'; else { inp.grab = !P.grabPrev; return inp; } }
    if (A.act === 'spike') inp.y = -1; else if (P.ai.aim === 'rise') inp.x = sdx(R, B.x, O.x) >= 0 ? 1 : -1; else if (P.ai.aim !== 'line') inp.at = A.off;
    inp.hit = !P.hitPrev;
    return inp;
  }
  function goHome(S, i, inp) {
    var P = S.P[i], d = sdx(S.R, P.x, S.home[i]), e = 260 - P.y;
    if (Math.abs(d) > 60) inp.x = d > 0 ? 1 : -1; if (Math.abs(e) > 60) inp.y = e > 0 ? 1 : -1;
    return inp;
  }

  return { RULES: RULES, BH: BH, law: law, start: start, step: step, ai: ai, solve: solve, lead: lead, sdx: sdx, wrap: wrap, rnd: rnd, inBeam: inBeam, towerUp: towerUp };
})();
