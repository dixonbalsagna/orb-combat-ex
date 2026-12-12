// node sum4.js <out4 folder> <out folder of the first set>: the follow-up's tables (the house-count control, every structure that falls, gapTicks 113 to 125)
const fs = require('fs'), path = require('path');
const [d4, d3] = [process.argv[2], process.argv[3]];
const mean = a => a.reduce((s, v) => s + v, 0) / (a.length || 1);
const md = a => { const b = [...a].sort((x, y) => x - y), n = b.length; return n ? (n % 2 ? b[(n - 1) / 2] : (b[n / 2 - 1] + b[n / 2]) / 2) : NaN; };
const mmss = t => `${Math.floor(t / 3600)}:${String(Math.floor(t / 60) % 60).padStart(2, '0')}`;
const pct = x => (100 * x).toFixed(0);
const load = (dir, f) => { const text = fs.readFileSync(path.join(dir, f), 'utf8'); return { runs: text.split('\n').filter(l => l.startsWith('PILE {')).map(l => JSON.parse(l.slice(5))), errors: (text.match(/SCRIPT ERROR/g) || []).length }; };
const cells = {};
for (const f of fs.readdirSync(d4).filter(f => f.endsWith('.out'))) cells[f.replace('.out', '')] = load(d4, f);
for (const f of fs.readdirSync(d3).filter(f => /^fl_medium_(mixed|mash|heavy)_(one|two)\.out$/.test(f))) cells['fl113_' + f.replace('fl_', '').replace('.out', '')] = load(d3, f);
const T = (head, rows) => { console.log('| ' + head.join(' | ') + ' |'); console.log('| ' + head.map((h, i) => i ? '---:' : ':---').join(' | ') + ' |'); for (const r of rows) console.log('| ' + r.join(' | ') + ' |'); console.log(''); };
const lostOf = c => c.runs.flatMap(x => x.lost);
console.log('## gapTicks medium 113 to 125, flight on (original setup, same seeds)');
const names = [['fl113_medium_mixed_one', '113 mixed alone'], ['g125_gap_medium_mixed_one', '125 mixed alone'], ['fl113_medium_mixed_two', '113 mixed two'], ['g125_gap_medium_mixed_two', '125 mixed two'], ['fl113_medium_mash_one', '113 mash alone'], ['g125_gap_medium_mash_one', '125 mash alone'], ['fl113_medium_mash_two', '113 mash two'], ['g125_gap_medium_mash_two', '125 mash two']];
T(['Cell', 'runs', 'gap read', 'run mean (range)', 'body lost % mean (range)', 'over 45 (alone)', 'wave 1 to 8 (s)', 'two or more in fight % mean / worst', 'none in the fight % mean / worst', 'downs', 'wind-ups a minute', 'script errors'], names.filter(([k]) => cells[k]).map(([k, n]) => {
  const c = cells[k], r = c.runs, t = r.map(x => x.runT), lost = lostOf(c), two = r.flatMap(x => x.twoIn), none = r.flatMap(x => x.noneIn);
  const w = [0, 1, 2, 3, 4, 5, 6, 7].map(i => (mean(r.map(x => x.waveTicks[i]).filter(v => v !== undefined)) / 60).toFixed(0)).join(' ');
  return [n, r.length, [...new Set(r.map(x => x.gap))].join(' '), `${mmss(mean(t))} (${mmss(Math.min(...t))} to ${mmss(Math.max(...t))})`, `${pct(mean(lost))} (${pct(Math.min(...lost))} to ${pct(Math.max(...lost))})`, n.includes('alone') ? `${r.filter(x => mean(x.lost) > 0.45).length} of ${r.length}` : '-', w, `${pct(mean(two))} / ${pct(Math.min(...two))}`, `${pct(mean(none))} / ${pct(Math.max(...none))}`, r.reduce((s, x) => s + x.downAt.length, 0), mean(r.map(x => x.windups / (x.runT / 3600))).toFixed(0), c.errors];
}));
console.log('Per run, body lost alone, mixed pad:');
for (const [k, n] of [['fl113_medium_mixed_one', '113'], ['g125_gap_medium_mixed_one', '125']]) if (cells[k]) console.log(`- ${n}: ${cells[k].runs.map(x => pct(mean(x.lost))).join(' ')} (mean ${pct(mean(lostOf(cells[k])))})`);
console.log('\n## The masher against the mixed pad (flight on)');
const rows = [];
for (const [g, mx, ms] of [['113', 'fl113_medium_mixed', 'fl113_medium_mash'], ['125', 'g125_gap_medium_mixed', 'g125_gap_medium_mash']]) for (const who of ['one', 'two']) {
  const a = cells[`${mx}_${who}`], b = cells[`${ms}_${who}`] || cells[`${ms.replace('g125_gap', 'g125_gap')}_${who}`];
  if (!a || !b) continue;
  const ta = mean(a.runs.map(x => x.runT)), tb = mean(b.runs.map(x => x.runT));
  rows.push([g, who === 'one' ? 'alone' : 'two', mmss(ta), mmss(tb), `${(100 * (1 - tb / ta)).toFixed(0)}%`, pct(mean(lostOf(a))), pct(mean(lostOf(b))), b.runs.reduce((s, x) => s + x.downAt.length, 0)]);
}
T(['gapTicks', 'players', 'mixed run', 'mash run', 'mash faster by (limit 20%)', 'mixed lost %', 'mash lost % (at least the mixed)', 'masher downs'], rows);
console.log('## The house-count control (a start-town house felled on purpose at tick 120)');
T(['Setup', 'house', 'floors', 'distance from seat 0 (bh)', 'houses standing in the start town before / after', 'its own alive flag after', 'world structuresLost before / after', 'town at tick 121 / 600', 'structuresLost at 121 / 600'], Object.entries(cells).filter(([k]) => /ctl/.test(k)).flatMap(([k, c]) => c.runs.map(x => { const q = x.control; return [x.lan ? 'LAN setup' : 'original setup', q.kind, q.floors, q.distBh, `${q.townBefore} / ${q.townAfter}`, q.aliveFlagAfter, `${q.lostBefore} / ${q.lostAfter}`, `${q.townAt121} / ${q.townAt600}`, `${q.lostAt121} / ${q.lostAt600}`]; })));
const rc = Object.entries(cells).filter(([k]) => /_rc_/.test(k)).sort((a, b) => a[0].localeCompare(b[0]));
console.log('## Every structure that falls, per run (the control house left out)');
T(['Cell', 'runs', 'fall a run: mean (range)', 'houses / towers / other a run', 'in roof reach of the start %', 'from the start spot, bh: median / 90th / farthest', 'from seat 0, bh: median / 90th', 'from the nearest pack body, bh: median / 90th', 'sender tier at the fall: 1 / 2 / 3 / 4 %', 'top tier a seat reached: 1 / 2 / 3 / 4 runs', 'by wave 1 to 8 (all runs)'], rc.map(([k, c]) => {
  const r = c.runs, fl = r.flatMap(x => x.structFalls.filter(f => !f.ctl)), cnt = r.map(x => x.lostEnd);
  const kind = n => (fl.filter(f => f.kind === n).length / r.length).toFixed(1), oth = (fl.filter(f => f.kind !== 'house' && f.kind !== 'tower').length / r.length).toFixed(1);
  const q = (a, p) => a.length ? a[Math.min(a.length - 1, Math.floor(p * a.length))] : '-', srt = a => [...a].sort((x, y) => x - y);
  const ds = srt(fl.map(f => f.dStart)), d0 = srt(fl.map(f => f.d0)), db = srt(fl.map(f => f.dBody).filter(v => v >= 0));
  const tier = [1, 2, 3, 4].map(t => pct(fl.filter(f => f.tier === t).length / (fl.length || 1))).join(' / '), top = [1, 2, 3, 4].map(t => r.filter(x => x.tierMax === t).length).join(' / ');
  return [k.replace(/_/g, ' '), r.length, `${mean(cnt).toFixed(1)} (${Math.min(...cnt)} to ${Math.max(...cnt)})`, `${kind('house')} / ${kind('tower')} / ${oth}`, pct(fl.filter(f => f.inReach).length / (fl.length || 1)), `${md(ds)} / ${q(ds, 0.9)} / ${ds[ds.length - 1] ?? '-'}`, `${md(d0)} / ${q(d0, 0.9)}`, `${md(db)} / ${q(db, 0.9)}`, tier, top, [1, 2, 3, 4, 5, 6, 7, 8].map(w => fl.filter(f => f.w === w).length).join(' ')];
}));
console.log('## The start town: houses in roof reach of the start spot (World and Game Design count these; the first set counted the spot\'s whole place)');
T(['Cell', 'runs', 'in reach at the start (median)', 'standing at wave 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 start, % (mean)', 'at the end of wave 2, % (mean; lowest)', 'standing at the end % (mean; lowest)', 'runs that lose half', 'first house lost, s (median, runs that lose one)', 'half gone, s (median)', 'houses within 10 bh of the start at the end % (mean)', 'the whole place at the end % (mean)'], rc.map(([k, c]) => {
  const r = c.runs, n0 = r.map(x => x.reach.n0), pc = (x, i) => x.reach.atWave[i] / x.reach.n0;
  const w = [0, 1, 2, 3, 4, 5, 6, 7].map(i => pct(mean(r.map(x => pc(x, i)).filter(v => !isNaN(v))))).join(' / ');
  const w2 = r.map(x => x.reach.atWave[2] / x.reach.n0).filter(v => !isNaN(v)), en = r.map(x => x.reach.end / x.reach.n0);
  const first = r.map(x => x.reach.first).filter(v => v >= 0), half = r.map(x => x.reach.t50).filter(v => v >= 0);
  return [k.replace(/_/g, ' '), r.length, md(n0), w, `${pct(mean(w2))} (${pct(Math.min(...w2))})`, `${pct(mean(en))} (${pct(Math.min(...en))})`, `${half.length} of ${r.length}`, first.length ? `${md(first)} (${first.length} of ${r.length})` : '-', half.length ? md(half) : '-', pct(mean(r.map(x => x.reach.n10end / x.reach.near10))), pct(mean(r.map(x => x.town.end / x.town.n0)))];
}));
console.log('Script errors by cell:', Object.entries(cells).map(([k, c]) => `${k} ${c.errors}`).join('; '));
