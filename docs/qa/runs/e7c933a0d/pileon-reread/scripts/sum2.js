// node sum.js <out folder>: one table set from the PILE lines, a cell a row
const fs = require('fs'), path = require('path');
const dir = process.argv[2];
const mean = a => a.reduce((s, v) => s + v, 0) / (a.length || 1);
const md = a => { const b = [...a].sort((x, y) => x - y), n = b.length; return n ? (n % 2 ? b[(n - 1) / 2] : (b[n / 2 - 1] + b[n / 2]) / 2) : NaN; };
const mmss = t => `${Math.floor(t / 3600)}:${String(Math.floor(t / 60) % 60).padStart(2, '0')}`;
const pct = x => (100 * x).toFixed(0);
const add = (a, b) => { for (const [k, v] of Object.entries(b)) a[k] = (a[k] || 0) + v; return a; };
const cells = [];
const order = f => { const [tree, lvl, pad, who] = f.split('_'); return [tree === 'build' ? 0 : 1, ['easy', 'medium', 'hard'].indexOf(lvl), who === 'one' ? 0 : 1, ['medium', 'mixed', 'mash'].indexOf(pad)].join(''); };
for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.out')).sort((a, b) => order(a).localeCompare(order(b)))) {
  const text = fs.readFileSync(path.join(dir, f), 'utf8');
  const runs = text.split('\n').filter(l => l.startsWith('PILE {')).map(l => JSON.parse(l.slice(5)));
  if (runs.length) cells.push({ name: f.replace('.out', '').replace(/_/g, ' '), runs, errors: (text.match(/SCRIPT ERROR/g) || []).length, errLines: text.split('\n').filter(l => /^(ERROR|WARNING)|SCRIPT ERROR/.test(l)).length });
}
const T = (head, row) => { console.log('| ' + head.join(' | ') + ' |'); console.log('| ' + head.map((h, i) => i ? '---:' : ':---').join(' | ') + ' |'); for (const c of cells) console.log('| ' + [c.name, ...row(c)].join(' | ') + ' |'); console.log(''); };
console.log('## Run, body, downs');
T(['Cell (tree level pad players)', 'runs', 'cleared / down / time', 'run mean', 'run range', 'body lost % mean (range, per seat)', 'downs', 'twelve fodder s: median (range)'], c => {
  const r = c.runs, t = r.map(x => x.runT), lost = r.flatMap(x => x.lost), f = r.map(x => x.f12 / 60).filter(x => x > 0);
  return [r.length, [1, 2, 3].map(k => r.filter(x => x.over === k).length).join(' / '), mmss(mean(t)), `${mmss(Math.min(...t))} to ${mmss(Math.max(...t))}`, `${pct(mean(lost))} (${pct(Math.min(...lost))} to ${pct(Math.max(...lost))})`, r.reduce((s, x) => s + x.downs.reduce((a, b) => a + b, 0), 0), `${md(f).toFixed(1)} (${Math.min(...f).toFixed(1)} to ${Math.max(...f).toFixed(1)})`];
});
console.log('## Wave times (s, mean), waves 1 to 8');
T(['Cell', '1', '2', '3', '4', '5', '6', '7', '8'], c => [0, 1, 2, 3, 4, 5, 6, 7].map(i => { const v = c.runs.map(x => x.waveTicks[i]).filter(x => x !== undefined); return v.length ? (mean(v) / 60).toFixed(0) : '-'; }));
console.log('## The field, by wave (worst wave of any run, and the mean over waves)');
T(['Cell', 'two or more in the fight %: worst / mean', 'none in the fight %: worst / mean', 'waves under 60% two-in', 'waves over 10% none-in', 'a seat with nobody in reach %: worst wave'], c => {
  const two = c.runs.flatMap(x => x.twoIn), none = c.runs.flatMap(x => x.noneIn), nr = c.runs.flatMap(x => x.noReach);
  return [`${pct(Math.min(...two))} / ${pct(mean(two))}`, `${pct(Math.max(...none))} / ${pct(mean(none))}`, `${two.filter(x => x < 0.6).length} of ${two.length}`, `${none.filter(x => x > 0.1).length} of ${none.length}`, pct(Math.max(...nr))];
});
console.log('## Falls');
T(['Cell', 'falls a run', 'by a light (dropped) %', 'medium (sent) %', 'heavy (launched) %', 'fodder / bruiser / speedster falls a run', 'launched into a building %', 'planner picks for heavy falls'], c => {
  const all = c.runs.reduce((a, x) => add(a, x.falls), {});
  const by = k => Object.entries(all).filter(([n]) => n.startsWith(k + ' ')).reduce((s, [, v]) => s + v, 0), kind = k => Object.entries(all).filter(([n]) => n.endsWith(' ' + k)).reduce((s, [, v]) => s + v, 0);
  const tot = Object.values(all).reduce((s, v) => s + v, 0), plans = c.runs.reduce((a, x) => add(a, x.plans), {}), np = Object.values(plans).reduce((s, v) => s + v, 0);
  return [(tot / c.runs.length).toFixed(0), pct(by('dropped') / tot), pct(by('sent') / tot), pct(by('launched') / tot), ['fodder', 'bruiser', 'speedster'].map(k => (kind(k) / c.runs.length).toFixed(0)).join(' / '), by('launched') ? pct(c.runs.reduce((s, x) => s + x.launchedHit, 0) / by('launched')) : '-', np ? Object.entries(plans).sort((a, b) => b[1] - a[1]).slice(0, 4).map(([k, v]) => `${k} ${pct(v / np)}`).join(', ') : '-'];
});
console.log('## Presses it took to fell (landed blows since the body arrived)');
T(['Cell', 'fodder, no heavy: blows %', 'bruiser, no heavy', 'speedster, no heavy', 'felled with a heavy among the blows %'], c => {
  const a = c.runs.reduce((s, x) => add(s, x.feller), {}), tot = Object.values(a).reduce((s, v) => s + v, 0);
  const dist = k => { const e = Object.entries(a).filter(([n]) => n.startsWith(k + ' no-heavy ')), s = e.reduce((q, [, v]) => q + v, 0); return s ? e.sort().map(([n, v]) => `${n.split(' ').pop()}: ${pct(v / s)}`).join(', ') : '-'; };
  return [dist('fodder'), dist('bruiser'), dist('speedster'), pct(Object.entries(a).filter(([n]) => n.endsWith(' heavy')).reduce((s, [, v]) => s + v, 0) / tot)];
});
console.log('## The push back, and oddities (per run unless said)');
T(['Cell', 'wind-ups a minute', 'pack hit / guarded / dodged / miss', 'heavies thrown / spoiled by a pack hit %', 'whiffs / air swings', 'swing ticks; starts by cause (all runs)', 'spacing / over lanes / against stick / unanswered (all runs)', 'longest a body lived s', 'highest a player flew', 'SCRIPT ERROR / ERROR lines'], c => {
  const r = c.runs, pk = r.reduce((a, x) => add(a, x.pack), {}), bc = r.reduce((a, x) => add(a, x.blowCue), {}), sw = r.reduce((a, x) => add(a, x.swings), {});
  const heavy = r.reduce((s, x) => s + x.heavy, 0), sp = r.reduce((s, x) => s + x.heavySpoiled, 0);
  const sum = k => r.reduce((s, x) => s + x[k], 0);
  return [(mean(r.map(x => x.windups / (x.runT / 3600)))).toFixed(0), ['hit', 'guarded', 'dodged', 'miss'].map(k => ((pk[k] || 0) / r.length).toFixed(0)).join(' / '), heavy ? `${(heavy / r.length).toFixed(0)} / ${pct(sp / heavy)}` : '-', `${((bc.whiff || 0) / r.length).toFixed(0)} / ${((bc.air || 0) / r.length).toFixed(0)}`, `${sum('swingTicks')}; ${Object.entries(sw).map(([k, v]) => k + ' ' + v).join(', ') || 'none'}`, `${sum('spacingBad')} / ${sum('overLanes')} / ${sum('against')} / ${sum('noAnswer')}`, (Math.max(...r.map(x => x.maxAge)) / 60).toFixed(0), Math.max(...r.map(x => x.maxY)), `${c.errors} / ${c.errLines}`];
});
console.log('## Settings read back from the sim');
T(['Cell', 'level', 'lanes', 'gap ticks (first read)', 'kept target on'], c => [[...new Set(c.runs.map(x => x.levelRead))].join(' '), [...new Set(c.runs.map(x => x.lanes))].join(' '), [...new Set(c.runs.map(x => x.gap))].join(' '), [...new Set(c.runs.map(x => String(x.targetOn)))].join(' ')]);
const downs = cells.flatMap(c => c.runs.flatMap(x => x.downAt.map(d => `${c.name} seed ${x.seed}: seat ${d[0]} wave ${d[1]} at ${d[2]} s`)));
console.log('## Downs, where', downs.length ? '\n' + downs.join('\n') : '(none)');

// ---- the re-read's own tables: the hard rows, GB-020's pair, GB-021's per-run losses ----
console.log('\n## Hard rows (all runs of the cell)');
T(['Cell', 'flight slots', 'carried', 'most in flight a seat (at most 2)', 'held in place: both slots busy / one landed that tick / slot free before the tick (0) / seat unknown', 'lights on a winding grunt', 'of them spoiling its wind-up (0)', 'shrug cues', 'grunt felled by fewer presses (0)'], c => {
  const s = k => c.runs.reduce((a, x) => a + (x[k] || 0), 0);
  return [c.runs[0].flights, s('carried'), Math.max(...c.runs.map(x => x.maxFly)), `${s('heldBusy')} / ${s('heldSame')} / ${s('heldFree')} / ${s('heldUnknown')}`, s('lightOnGrunt'), s('lightSpoil'), s('shrug'), s('fewer')];
});
console.log('## Mash against the mixed pad (same tree, same players; GB-020: mash loses at least as much, clears at most 20% faster)');
console.log('| Tree, players | mixed run | mash run | mash faster by | mixed lost % | mash lost % |');
console.log('| :--- | ---: | ---: | ---: | ---: | ---: |');
for (const tr of ['ship', 'fl']) for (const who of ['one', 'two']) {
  const a = cells.find(c => c.name === `${tr} medium mixed ${who}`), b = cells.find(c => c.name === `${tr} medium mash ${who}`);
  if (!a || !b) continue;
  const ta = mean(a.runs.map(x => x.runT)), tb = mean(b.runs.map(x => x.runT));
  console.log(`| ${tr} ${who} | ${mmss(ta)} | ${mmss(tb)} | ${pct((ta - tb) / ta)}% | ${pct(mean(a.runs.flatMap(x => x.lost)))} | ${pct(mean(b.runs.flatMap(x => x.lost)))} |`);
}
console.log('\n## Body lost, per run (alone: the mixed pad over 45% is GB-021\'s trigger)');
for (const c of cells.filter(c => /mixed|mixedn/.test(c.name) && / one$/.test(c.name))) console.log(`${c.name}: ${c.runs.map(x => pct(x.lost[0])).join(' ')} (mean ${pct(mean(c.runs.map(x => x.lost[0])))}; over 45: ${c.runs.filter(x => x.lost[0] > 0.45).length} of ${c.runs.length})`);
const hi = cells.flatMap(c => c.runs.filter(x => x.heldInfo).map(x => `${c.name} seed ${x.seed}: ${JSON.stringify(x.heldInfo)}`));
console.log('\n## Held places with a free slot (tick, wave, how, felling seat, slot, kind, slots out):', hi.length ? '\n' + hi.join('\n') : '(none)');
