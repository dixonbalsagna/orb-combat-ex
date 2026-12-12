// node sum.js <out folder>: one table set from the PILE lines, a cell a row
const fs = require('fs'), path = require('path');
const dir = process.argv[2];
const mean = a => a.reduce((s, v) => s + v, 0) / (a.length || 1);
const md = a => { const b = [...a].sort((x, y) => x - y), n = b.length; return n ? (n % 2 ? b[(n - 1) / 2] : (b[n / 2 - 1] + b[n / 2]) / 2) : NaN; };
const mmss = t => `${Math.floor(t / 3600)}:${String(Math.floor(t / 60) % 60).padStart(2, '0')}`;
const pct = x => (100 * x).toFixed(0);
const add = (a, b) => { for (const [k, v] of Object.entries(b)) a[k] = (a[k] || 0) + v; return a; };
const cells = [];
const order = f => { const [tree, lvl, pad, who] = f.split('_'); return [tree === 'build' ? 0 : 1, ['easy', 'medium', 'hard'].indexOf(lvl), who === 'one' ? 0 : 1, ['medium', 'mixed', 'heavy', 'mash'].indexOf(pad)].join(''); };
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
const get = n => cells.find(c => c.name === n);
const q = (a, p) => { const b = [...a].sort((x, y) => x - y); return b.length ? b[Math.min(b.length - 1, Math.floor(p * b.length))] : NaN; };
console.log('## Hard rows (all runs of the cell)');
T(['Cell', 'flight slots', 'carried', 'most in flight a seat (at most 2)', 'held in place: both busy / slot free before the tick (0) / seat unknown', 'lights on a winding grunt', 'of them spoiling its wind-up (0)', 'half-worth lights (cues)', 'a fodder\'s light counted half (0)', 'grunt felled by fewer presses (0)'], c => {
  const s = k => c.runs.reduce((a, x) => a + (x[k] || 0), 0);
  return [c.runs[0].flights, s('carried'), Math.max(...c.runs.map(x => x.maxFly)), `${s('heldBusy')} / ${s('heldFree')} / ${s('heldUnknown')}`, s('lightOnGrunt'), s('lightSpoil'), c.runs.reduce((a, x) => a + (x.blowCue.half || 0), 0), s('halfFodder'), s('fewer')];
});
console.log('## How long the field stands empty (after the heavies)');
T(['Cell', 'time with nobody in the fight, % of wave time', 'stretches of 0.2 s or more a run', 'of them within 3 s of a heavy fall %', 'stretches of 0.5 s or more: median / 90th / longest (s)', 'time with fewer than two, % of wave time', 'longest fewer-than-two (s)'], c => {
  const r = c.runs, act = r.reduce((s, x) => s + x.activeTicks, 0), long = r.flatMap(x => x.emptyLong).map(t => t / 60), en = r.reduce((s, x) => s + x.emptyN, 0);
  return [(100 * r.reduce((s, x) => s + x.emptyTicks, 0) / act).toFixed(1), (en / r.length).toFixed(1), en ? pct(r.reduce((s, x) => s + x.emptyAfterHeavy, 0) / en) : '-', long.length ? `${q(long, 0.5).toFixed(1)} / ${q(long, 0.9).toFixed(1)} / ${Math.max(...long).toFixed(1)}` : '-', (100 * r.reduce((s, x) => s + x.thinTicks, 0) / act).toFixed(1), (Math.max(...r.map(x => x.thinMax)) / 60).toFixed(1)];
});
console.log('## Downs, by wave (all runs of the cell)');
T(['Cell', 'runs', 'cleared', 'downs', 'downs by wave 1 to 8'], c => {
  const byW = [0, 0, 0, 0, 0, 0, 0, 0]; for (const x of c.runs) for (const d of x.downAt) byW[d[1] - 1]++;
  return [c.runs.length, c.runs.filter(x => x.over === 1).length, byW.reduce((a, b) => a + b, 0), byW.join(' ')];
});
console.log('## Body lost alone, per run (GB-021: judged on the mean, 20 to 45%)');
for (const c of cells.filter(c => / one$/.test(c.name) && /medium (mixed|heavy)/.test(c.name))) console.log(`${c.name}: ${c.runs.map(x => pct(x.lost[0])).join(' ')} (mean ${pct(mean(c.runs.map(x => x.lost[0])))}; range ${pct(Math.min(...c.runs.map(x => x.lost[0])))} to ${pct(Math.max(...c.runs.map(x => x.lost[0])))}; over 45: ${c.runs.filter(x => x.lost[0] > 0.45).length} of ${c.runs.length})`);
console.log('\n## The masher against mixed play (GB-020: mash loses at least as much, clears at most 20% faster; judged with flight on)');
console.log('| Tree, level, players | vs pad | pad run | mash run | mash faster by | pad lost % | mash lost % | masher downs |');
console.log('| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |');
for (const tr of ['ship', 'fl']) for (const lv of ['medium', 'easy']) for (const who of ['one', 'two']) for (const pad of ['mixed', 'heavy', 'medium']) {
  const a = get(`${tr} ${lv} ${pad} ${who}`), b = get(`${tr} ${lv} mash ${who}`);
  if (!a || !b) continue;
  const ta = mean(a.runs.map(x => x.runT)), tb = mean(b.runs.map(x => x.runT));
  console.log(`| ${tr} ${lv} ${who} | ${pad} | ${mmss(ta)} | ${mmss(tb)} | ${pct((ta - tb) / ta)}% | ${pct(mean(a.runs.flatMap(x => x.lost)))} | ${pct(mean(b.runs.flatMap(x => x.lost)))} | ${b.runs.reduce((s, x) => s + x.downs.reduce((p, z) => p + z, 0), 0)} |`);
}
console.log('\n## Roofs: heavy falls and the roof sends (Game Design\'s band: 25 to 45% of heavy falls in a town; reported only)');
T(['Cell', 'heavy falls a run', 'with a house in reach (30 bh, roof 1 bh below) %', 'with a house inside the cap (10 bh below and aside of the sender) %', 'ROOF SMASH offered % of heavy falls', 'ROOF SMASH sent % of all heavy falls', '... of those with a house in reach', '... of those with one inside the cap', 'sends whose body struck a building %'], c => {
  const r = c.runs, h = r.reduce((s, x) => s + x.heavyFalls, 0);
  if (!h) return ['-', '-', '-', '-', '-', '-', '-', '-'];
  const sum = k => r.reduce((s, x) => s + x[k], 0), rs = sum('roofSends');
  return [(h / r.length).toFixed(0), pct(sum('heavyTown') / h), pct(sum('heavyCap') / h), pct(sum('roofOffered') / h), pct(rs / h), sum('heavyTown') ? pct(sum('roofSendsTown') / sum('heavyTown')) : '-', sum('heavyCap') ? pct(sum('roofSendsCap') / sum('heavyCap')) : '-', rs ? pct(sum('roofHits') / rs) : '-'];
});
console.log('## The start town (pack landing on): houses standing');
T(['Cell', 'houses at the start (median)', 'distance from the start, bh', 'standing at wave 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 start, % (mean)', 'standing at the end % (mean; lowest)', 'runs that lose half the town', 'first house lost, s (median, runs that lose one)', 'half gone, s (median)'], c => {
  const r = c.runs.map(x => x.town), n0 = r.map(t => t.alive0);
  const at = i => { const v = r.filter(t => t.atWave[i] !== undefined && t.alive0 > 0).map(t => t.atWave[i] / t.alive0); return v.length ? pct(mean(v)) : '-'; };
  const end = r.filter(t => t.alive0 > 0).map(t => t.end / t.alive0), ff = r.map(t => t.firstFall).filter(v => v >= 0), h = r.map(t => t.t50).filter(v => v >= 0);
  return [md(n0), md(r.map(t => t.startDist)).toFixed(1), [0, 1, 2, 3, 4, 5, 6, 7].map(at).join(' / '), `${pct(mean(end))} (${pct(Math.min(...end))})`, `${h.length} of ${r.length}`, ff.length ? md(ff).toFixed(0) : '-', h.length ? md(h).toFixed(0) : '-'];
});
