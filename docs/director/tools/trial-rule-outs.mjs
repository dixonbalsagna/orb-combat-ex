// TRIAL BRANCH ONLY (Encounter, 27 December 2026): goes on proof/... beside .github/workflows/trial-bodies.yml, never on main.
// Takes one rule out of a throwaway checkout, so its check can be run without it: the row that proves the rule must then fail.
//   node docs/director/tools/trial-rule-outs.mjs out <rule>         edits sim/ in this checkout (exactly one place, or it stops)
//   node docs/director/tools/trial-rule-outs.mjs caught <rule> <log>   exit 0 when that row failed in the log and nothing crashed
//   node docs/director/tools/trial-rule-outs.mjs fits               every rule is found once, and its row is in its check; edits nothing
import { readFileSync, writeFileSync } from 'node:fs';

const B = 'sim/director/body_hits.gd', H = 'sim/director/horde.gd', W = 'sim/director/walls.gd';
const F = 'sim/director/finish.gd';
const T = 'sim/director/tools/';
const shown = (n) => `\tvar v: PackedFloat64Array = SimBodyHit.velocity(mover)\n\tvar t: PackedFloat64Array = SimBodyHit.velocity(target)\n\tvar ${n}`;
const own = (n) => `\tvar v := PackedFloat64Array([mover.vx, mover.vy])\n\tvar t := PackedFloat64Array([target.vx, target.vy])\n\tvar ${n}`;
/** rule -> [the file it lives in, its text, the text without it, the check, words of the row that must fail] */
const RULES = {
  lowlands: [F, '(settled or top <= 0.0 or height(S, M) <= top * DirBands.BH)', 'true', 'finish_check.gd', 'low at the press and over'],
  lowsettled: [F, '(settled or top <= 0.0 or', '(top <= 0.0 or', 'finish_check.gd', 'what the blow read stands'],
  upagain: [F, ' == 1 and not upAgain(S, A) else UP, 0]', ' == 1 else UP, 0]', 'finish_check.gd', 'straight up after a rising blow, pointed'],
  uppool: [F, 'LAST_UP_AFTER if DirHorde._tg(M, DirHorde.T_JR) == 1 else 7', '7', 'finish_check.gd', 'straight up after a rising blow, pointed'],
  even: [F, '\t\tif even > 0.0:', '\t\tif false:', 'finish_check.gd', 'degrees at most from one height to the next, 5 the bar'],
  evenslide: [F, '(_stickDeg(t) if _blend() <= 0.0 else _tiltRange(t)[0])', '_stickDeg(t)', 'finish_check.gd', 'degrees at most from one height to the next, 5 the bar'],
  closing: [B, shown('sp:'), own('sp:'), 'body_hit_check.gd', 'on a paced first leg the speed it shows is what counts'],
  square: [B, shown('x:'), own('x:'), 'body_hit_check.gd', 'how square it is goes by that speed too'],
  on: [B, '\tvar own: PackedFloat64Array = SimBodyHit.velocity(M)', '\tvar own := PackedFloat64Array([M.vx, M.vy])', 'body_hit_check.gd', 'goes on from the speed it shows'],
  least: [B, '\tif not promised(S, mover):\n\t\treturn 0.0', '\tif true:\n\t\treturn 0.0', 'body_hit_check.gd', 'and the send still gets to its building'],
  guard: [H, '\tif _tg(A, H_N) == 0:\n\t\treturn   # its own blow ended it', '\tif false:\n\t\treturn   # its own blow ended it', 'held_check.gd', 'a blow that ends the flurry itself'],
  leave: [H, '\tif ups(S) == 0 and pads(S) > 0:\n\t\t_end(S, 2)', '\tif false:\n\t\t_end(S, 2)', 'horde_check.gd', 'the run ends on that tick as down'],
  reach: [W, 'minf(float(c.get("lookBh", 0.0)) * DirInterrupt.BH, reach)', 'float(c.get("lookBh", 0.0)) * DirInterrupt.BH', 'walls_check.gd', 'the step in stays level'],
  under: [H, 'maxf(y, WorldTerrain.groundY(S, x, z))', 'y', 'walls_check.gd', 'in or under it'],
  own: [H, 'float(_c().play.crowdBh[0]) * DirBands.BH - 1.0 and _placeOpen(S, x, y, z)', '0.0 and _placeOpen(S, x, y, z)', 'walls_check.gd', 'W17 the places:'],
  beside: [H, 'for part in _c().play.besideParts:', 'for part in []:', 'walls_check.gd', 'W17 the wall behind the body'],
  climb: [H, 'if not climbForTests or not', 'if true or not', 'walls_check.gd', 'W17 a blow at a body behind a tall house'],
  drop: [H, 'if S.frame != null and dropForTests and', 'if false and', 'walls_check.gd', 'W17 a blow at a body behind a tall house'],
  bank: [H, 'if S.wallsOn and bankForTests else M.y', 'if false else M.y', 'walls_check.gd', 'W17 a blow at a body at the foot of a steep bank'],
  floor: [H, 'if S.wallsOn and floorForTests and _noNearer', 'if false and _noNearer', 'walls_check.gd', 'W17 the floor under a blow'],
  pending: [H, ' and f.hd.at > S.tick and r.tgt != null', ' and r.tgt != null', 'walls_check.gd', 'W17 a run with no blow in hand'],
  round: [H, 'if not roundForTests or minf', 'if true or minf', 'walls_check.gd', 'W18 the way round'],
  shutoff: [H, '\t\tif _shutOff(S, A, r):', '\t\tif false:', 'walls_check.gd', 'W17 a blow with no way beside its body'],
  keptbreak: ['sim/director/finish.gd', 'S.tick, -1.0 if v & 16 != 0 else 1.0,', 'S.tick, _hx(A, M),', 'walls_check.gd', 'W17 the wall behind the body'],
  keptsend: ['sim/director/finish.gd', '_hx(A, M) if kept & 1 == 0 else', '_hx(A, M) if true else', 'walls_check.gd', 'W17 the wall behind the body'],
  stepin: [H, '\t\t\t_stopBeside(S, f, P, i, sm)', '\t\t\tpass', 'walls_check.gd', 'W17 the way in with play.standClear'],
  side: [H, '[own, -own] if own != 0.0', '[own] if own != 0.0', 'walls_check.gd', 'it goes round to the other side'],
  clear: [H, '\tif up < r:', '\tif false:', 'walls_check.gd', 'W18 the places: open country'],
  turnback: [H, ' != n and _endOpen(S, P, n, f.z):', ' != n:', 'walls_check.gd', 'W18 no jump'],
  past: [H, 'if sd * SimWrap.sdx(P.x, f.x) < -DirBands.BH:', 'if false:', 'walls_check.gd', 'W18 dashed past'],
};

const count = (s, x) => s.split(x).length - 1;
const [way, rule, log] = process.argv.slice(2);
const fail = (m) => { console.error(`trial-rule-outs: ${m}`); process.exit(1); };
if (way === 'fits') {
  for (const [k, [f, x, , c, row]] of Object.entries(RULES)) {
    const n = count(readFileSync(f, 'utf8'), x), r = count(readFileSync(T + c, 'utf8'), row);
    if (n !== 1 || r < 1) fail(`${k}: found ${n} time(s) in ${f}, its row ${r} time(s) in ${c}`);
  }
  console.log(`trial-rule-outs: ${Object.keys(RULES).length} rules fit`);
} else if (!(rule in RULES)) fail(`no rule ${rule}`);
else if (way === 'out') {
  const [f, x, y] = RULES[rule], s = readFileSync(f, 'utf8');
  if (count(s, x) !== 1) fail(`${rule}: found ${count(s, x)} time(s) in ${f}, want 1`);
  writeFileSync(f, s.replace(x, () => y));
  console.log(`${rule}: out of ${f}`);
} else if (way === 'caught') {
  const s = readFileSync(log, 'utf8'), bad = s.split(/\r?\n/).filter((l) => /^ *FAIL/.test(l));
  if (/SCRIPT ERROR|Parse Error/.test(s)) fail(`${rule}: the run crashed, which proves nothing`);
  if (!bad.some((l) => l.includes(RULES[rule][4]))) fail(`${rule}: MISSED, its row did not fail (${bad.length} other row(s) did)`);
  console.log(`${rule}: caught (${bad.length} row(s) failed)`);
} else fail('usage: out <rule> | caught <rule> <log> | fits');
