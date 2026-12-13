#!/usr/bin/env node
// Reads hook-sim.mjs's rows. The spike ticks come from QUIET runs without these timers (both repetitions' t_sim over --over ms), so the machine's load while this ran cannot make one;
// the split is each part's share of the step on those ticks, averaged over the split runs, not its absolute time.
//   node sim-split.mjs <split run folder> <quiet run folder> <quiet variant> <scene> [--over 5] [--list 40] [--holds _fell=<line>,_send=<line>]
// --holds (with hook-sim --fn on _land, _fell, _send, chooseLaunch): the line of the block in _land that calls _fell, and in _fell that calls _send, so each level nests once.
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const [dir, qdir, qv, scene] = process.argv.slice(2);
const opt = (n, d) => { const i = process.argv.indexOf(n); return i >= 0 ? Number(process.argv[i + 1]) : d; };
const OVER = opt('--over', 5) * 1000, LIST = opt('--list', 40);
const csv = (p) => { const l = readFileSync(p, 'utf8').trim().split('\n'); const h = l[0].split(','); return l.slice(1).map((x) => { const v = x.split(',').map(Number); return Object.fromEntries(h.map((k, i) => [k, v[i]])); }); };
const files = (d, re) => readdirSync(d).filter((f) => re.test(f)).sort().map((f) => join(d, f));
const quiet = files(qdir, new RegExp(`^${qv}-${scene}-r\\d+\\.csv$`)).map((f) => new Map(csv(f).filter((r) => r.ticks === 1).map((r) => [r.tick, r])));
// A split run counts only if it played the quiet runs' fight (x and live bodies at every shared tick). Under load the warm-up can run one tick more, the bot's presses then
// land a tick off and the fight goes another way; such a run is left out, and said.
const used = [];
let n = 0, differ = 0;
for (const f of files(dir, new RegExp(`-${scene}-r\\d+\\.csv$`))) {
  let m = 0, d = 0;
  for (const r of csv(f)) { const o = quiet[0].get(r.tick); if (!o || r.ticks !== 1) continue; m++; if (o.x !== r.x || o.alive !== r.alive) d++; }
  if (d) console.log(`left out ${f.split(/[\\/]/).pop()}: a different fight (differs on ${d} of ${m} shared ticks)`);
  else { used.push(f); n += m; }
}
if (!used.length) { console.log('no split run played the quiet runs\' fight'); process.exit(1); }
const split = used.map((f) => new Map(readFileSync(f + '.sim.jsonl', 'utf8').trim().split('\n').map((l) => JSON.parse(l)).map((r) => [r.tick, r])));

const ticks = [...quiet[0].keys()].filter((t) => quiet.every((q) => q.has(t)) && split.every((s) => s.has(t)));
const qsim = (t) => quiet.reduce((a, q) => a + q.get(t).t_sim, 0) / quiet.length;
const spikes = ticks.filter((t) => quiet.every((q) => q.get(t).t_sim > OVER));
const keys = new Set(); for (const s of split) for (const r of s.values()) for (const k of Object.keys(r)) if (k.startsWith('x.')) keys.add(k);
const val = (t, k) => split.reduce((a, s) => a + (s.get(t)[k] || 0), 0) / split.length;
const median = (xs) => { const s = xs.slice().sort((a, b) => a - b); return s[s.length >> 1] || 0; };
const med = {}; for (const k of [...keys, 'step']) med[k] = median(ticks.map((t) => val(t, k)));

// parents and children by the unit's own name
const lineOf = (k) => Number(k.split('@').pop());
// which drilled blocks call the next function down, by the unit's line (--holds fell=L,send=L from the built tree)
const HOLDS = Object.fromEntries((process.argv[process.argv.indexOf('--holds') + 1] || '').split(',').map((x) => x.split('=')).filter((x) => x.length === 2));
const holds = (k, fn) => String(lineOf(k)) === HOLDS[fn];
const childrenOf = (k) => {
  if (/_fightTick\.DirExchange\.dirUpdate@/.test(k)) return (c) => c.startsWith('x.dirUpdate.');
  if (/dirUpdate\._update@/.test(k)) return (c) => c.startsWith('x._update.');
  if (/dirUpdate\.DirHorde\.tick@/.test(k)) return (c) => c.startsWith('x.tick.') && lineOf(c) < 300;
  if (/^x\.tick\._worn@/.test(k)) return (c) => c.startsWith('x._land.');   // the per-fighter loop (named for its first call): a player's pack blow lands
  if (/^x\._land\./.test(k) && holds(k, '_fell')) return (c) => c.startsWith('x._fell.');
  if (/^x\._fell\./.test(k) && holds(k, '_send')) return (c) => c.startsWith('x._send.');
  if (/^x\._send\.DirLaunch\.chooseLaunch@/.test(k)) return (c) => c.startsWith('x.chooseLaunch.');
  if (/_fightTick\.WorldCollateral\.tick@/.test(k)) return (c) => c.startsWith('x.tick.') && lineOf(c) >= 300;
  if (/_fightTick\.SimFighter\.stepFighter@/.test(k)) return (c) => c.startsWith('x.stepFighter.');
  if (/_fightTick\.SimControl\.control@/.test(k)) return (c) => c.startsWith('x.control.');
  if (/_fightTick\.DirHorde\.shots@/.test(k)) return (c) => c.startsWith('x.shots.');
  if (/_fightTick\.SimShots\.step@/.test(k)) return (c) => c.startsWith('x.step.');
  return null;
};
const leaves = [], parents = [];
for (const k of keys) { const f = childrenOf(k); const kids = f ? [...keys].filter(f) : []; if (kids.length) parents.push([k, kids]); else leaves.push(k); }
const leafVal = (t) => {
  const m = {}; for (const k of leaves) m[k] = val(t, k);
  for (const [k, kids] of parents) m[`(rest of ${k.slice(2)})`] = Math.max(0, val(t, k) - kids.reduce((a, c) => a + val(t, c), 0));
  m['(step outside the fight tick)'] = Math.max(0, val(t, 'step') - [...keys].filter((c) => c.startsWith('x._fightTick.')).reduce((a, c) => a + val(t, c), 0));
  return m;
};
const usual = {}; { const all = ticks.map(leafVal); for (const k of Object.keys(all[0])) usual[k] = median(all.map((m) => m[k])); }

const EVERY = new Set(['after', 'tick']);   // effect events on nearly every tick
const what = (t) => {
  const r = split[0].get(t), before = split[0].get(t - 1), csvRow = quiet[0].get(t);
  const out = [];
  if (before && r.wave !== before.wave) out.push(`wave ${r.wave} arrives`);
  if (before && r.lost !== before.lost) out.push(`${r.lost - before.lost} structure(s) lost`);
  if (csvRow.roofs) out.push(`roof contact ${csvRow.roofs}`);
  if (csvRow.hits) out.push(`flight hit ${csvRow.hits}`);
  if (r.feed.length) out.push('feed: ' + r.feed.join(', '));
  const fx = Object.entries(r.fx).filter(([k]) => !EVERY.has(k)).sort((a, b) => b[1] - a[1]).slice(0, 5).map(([k, v]) => `${k} ${v}`);
  if (fx.length) out.push('fx: ' + fx.join(', '));
  return out.join('; ') || 'nothing marked';
};

console.log(`${scene}: split runs ${split.length}, quiet runs ${quiet.length}; same fight as quiet run 1 on ${n - differ} of ${n} shared ticks`);
console.log(`ticks compared ${ticks.length}; spike ticks (quiet t_sim over ${OVER / 1000} ms in every repetition) ${spikes.length}, median quiet step on them ${(median(spikes.map(qsim)) / 1000).toFixed(1)} ms against ${(median(ticks.map(qsim)) / 1000).toFixed(1)} on a usual tick`);
if (!spikes.length) process.exit(0);
const rows = spikes.map((t) => ({ t, step: val(t, 'step'), m: leafVal(t) }));
const share = {}, excess = {}, lead = {};
for (const r of rows) {
  const ex = Object.fromEntries(Object.entries(r.m).map(([k, v]) => [k, Math.max(0, v - usual[k])]));
  const tot = Object.values(ex).reduce((a, v) => a + v, 0) || 1;
  for (const [k, v] of Object.entries(r.m)) { share[k] = (share[k] || 0) + v / r.step / rows.length; excess[k] = (excess[k] || 0) + ex[k] / tot / rows.length; }
  const top = Object.entries(ex).sort((a, b) => b[1] - a[1])[0];
  r.top = top[0]; r.topShare = top[1] / tot;
  lead[r.top] = (lead[r.top] || 0) + 1;
}
console.log('parts on the spike ticks: share of the step | share of what is above usual | ticks it leads');
for (const [k, v] of Object.entries(excess).sort((a, b) => b[1] - a[1]).slice(0, 10)) console.log(`  ${(100 * share[k]).toFixed(1).padStart(5)}%  ${(100 * v).toFixed(1).padStart(5)}%  ${String(lead[k] || 0).padStart(4)}  ${k}`);
const big = rows.filter((r) => r.topShare >= 0.5).length;
console.log(`one part is half or more of the excess on ${big} of ${rows.length} spike ticks; the largest part's share of the excess, median ${(100 * median(rows.map((r) => r.topShare))).toFixed(0)}%`);

// spikes in runs of ticks (gap 3 or less), with what happened from two ticks before
const groups = [];
for (const r of rows) { const g = groups[groups.length - 1]; if (g && r.t - g[g.length - 1].t <= 3) g.push(r); else groups.push([r]); }
console.log(`${groups.length} separate moments; the ${Math.min(LIST, groups.length)} dearest:`);
for (const g of groups.slice().sort((a, b) => b.reduce((s, r) => s + qsim(r.t), 0) - a.reduce((s, r) => s + qsim(r.t), 0)).slice(0, LIST)) {
  const worst = g.slice().sort((a, b) => qsim(b.t) - qsim(a.t))[0];
  const around = [...new Set([g[0].t - 2, g[0].t - 1, worst.t].filter((t) => split[0].has(t) && quiet[0].has(t)).map((t) => `@${t} ${what(t)}`))];
  console.log(`  ticks ${g[0].t}${g.length > 1 ? '-' + g[g.length - 1].t : ''} (${g.length}) quiet ${(qsim(worst.t) / 1000).toFixed(1)} ms; ${worst.top} ${(100 * worst.topShare).toFixed(0)}% | ${around.join(' | ')}`);
}
