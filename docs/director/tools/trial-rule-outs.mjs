// TRIAL BRANCH ONLY (Encounter, 27 December 2026): goes on proof/... beside .github/workflows/trial-bodies.yml, never on main.
// Takes one rule out of a throwaway checkout, so its check can be run without it: the row that proves the rule must then fail.
//   node docs/director/tools/trial-rule-outs.mjs out <rule>         edits sim/ in this checkout (exactly one place, or it stops)
//   node docs/director/tools/trial-rule-outs.mjs caught <rule> <log>   exit 0 when that row failed in the log and nothing crashed
//   node docs/director/tools/trial-rule-outs.mjs fits               every rule is found once, and its row is in its check; edits nothing
import { readFileSync, writeFileSync } from 'node:fs';

const B = 'sim/director/body_hits.gd', H = 'sim/director/horde.gd', W = 'sim/director/walls.gd';
const T = 'sim/director/tools/';
const shown = (n) => `\tvar v: PackedFloat64Array = SimBodyHit.velocity(mover)\n\tvar t: PackedFloat64Array = SimBodyHit.velocity(target)\n\tvar ${n}`;
const own = (n) => `\tvar v := PackedFloat64Array([mover.vx, mover.vy])\n\tvar t := PackedFloat64Array([target.vx, target.vy])\n\tvar ${n}`;
/** rule -> [the file it lives in, its text, the text without it, the check, words of the row that must fail] */
const RULES = {
  closing: [B, shown('sp:'), own('sp:'), 'body_hit_check.gd', 'on a paced first leg the speed it shows is what counts'],
  square: [B, shown('x:'), own('x:'), 'body_hit_check.gd', 'how square it is goes by that speed too'],
  on: [B, '\tvar own: PackedFloat64Array = SimBodyHit.velocity(M)', '\tvar own := PackedFloat64Array([M.vx, M.vy])', 'body_hit_check.gd', 'goes on from the speed it shows'],
  least: [B, '\tif not promised(S, mover):\n\t\treturn 0.0', '\tif true:\n\t\treturn 0.0', 'body_hit_check.gd', 'and the send still gets to its building'],
  guard: [H, '\tif _tg(A, H_N) == 0:\n\t\treturn   # its own blow ended it', '\tif false:\n\t\treturn   # its own blow ended it', 'held_check.gd', 'a blow that ends the flurry itself'],
  leave: [H, '\tif ups(S) == 0 and pads(S) > 0:\n\t\t_end(S, 2)', '\tif false:\n\t\t_end(S, 2)', 'horde_check.gd', 'the run ends on that tick as down'],
  reach: [W, 'minf(float(c.get("lookBh", 0.0)) * DirInterrupt.BH, reach)', 'float(c.get("lookBh", 0.0)) * DirInterrupt.BH', 'walls_check.gd', 'the step in stays level'],
  under: [H, 'maxf(y, WorldTerrain.groundY(S, x, z))', 'y', 'walls_check.gd', 'in or under it'],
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
