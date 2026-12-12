// node sum5.js <out folder of the flurry re-read> <out folder of the same read one commit earlier (rule on landings)> [<out4 folder of the e3e708949 read> <out folder of the e3e708949 read>]
// The flurry re-read's tables: halves, Game Design's two lines, the masher, the field, downs and clears, the hard rows, houses in roof reach at each wave's start.
// The optional folders hold the earlier read (e3e708949, flurry rule on landings, gap 125 tree g125): its cells are printed beside the new ones for the same seeds.
const fs = require('fs'), path = require('path');
const [dn, db, d4, d3] = [process.argv[2], process.argv[3], process.argv[4], process.argv[5]];
const mean = a => a.reduce((s, v) => s + v, 0) / (a.length || 1);
const md = a => { const b = [...a].sort((x, y) => x - y), n = b.length; return n ? (n % 2 ? b[(n - 1) / 2] : (b[n / 2 - 1] + b[n / 2]) / 2) : NaN; };
const mmss = t => `${Math.floor(t / 3600)}:${String(Math.floor(t / 60) % 60).padStart(2, '0')}`;
const pct = x => (100 * x).toFixed(0);
const load = (dir, f) => { const text = fs.readFileSync(path.join(dir, f), 'utf8'); return { runs: text.split('\n').filter(l => l.startsWith('PILE {')).map(l => JSON.parse(l.slice(5))), errors: (text.match(/SCRIPT ERROR/g) || []).length }; };
const cells = {};
const names = { mixed_one: 'mixed alone', mixed_two: 'mixed two', medium_one: 'light-only alone', mash_one: 'mash alone', mash_two: 'mash two', heavy_one: 'heavy alone' };
for (const f of fs.readdirSync(dn).filter(f => f.endsWith('.out'))) cells['new ' + f.replace('orb_medium_', '').replace('.out', '')] = load(dn, f);
for (const f of fs.readdirSync(db).filter(f => f.endsWith('.out'))) cells['before ' + f.replace('orb_medium_', '').replace('.out', '')] = load(db, f);
if (d4) for (const f of fs.readdirSync(d4).filter(f => /^g125_gap_medium_(mixed|mash)_(one|two)\.out$/.test(f))) cells['old ' + f.replace('g125_gap_medium_', '').replace('.out', '')] = load(d4, f);
if (d3) for (const f of fs.readdirSync(d3).filter(f => /^fl_medium_(medium|heavy)_one\.out$/.test(f))) cells['old113 ' + f.replace('fl_medium_', '').replace('.out', '')] = load(d3, f);
const T = (head, rows) => { console.log('| ' + head.join(' | ') + ' |'); console.log('| ' + head.map((h, i) => i ? '---:' : ':---').join(' | ') + ' |'); for (const r of rows) console.log('| ' + r.join(' | ') + ' |'); console.log(''); };
const ord = k => k.startsWith('new') ? 0 : k.startsWith('before') ? 1 : 2;
const keys = Object.keys(cells).sort((a, b) => ord(a) - ord(b));
const nm = k => { const [t, c] = k.split(' '); return (t === 'new' ? 'NEW ' : t === 'before' ? 'BEFORE (rule on landings, same state) ' : t === 'old' ? 'earlier (113 rule on landings, gap 125) ' : 'earlier gap 113 ') + (names[c] || c); };
const row = (k, f) => [nm(k), ...f(cells[k])];
const sumk = (c, k) => c.runs.reduce((a, x) => a + (x[k] || 0), 0);
const N = keys.filter(k => k.startsWith('new'));
console.log('## 1. Halves (a light counted half: the flurry rule firing). Mixed and light-only must read 0');
T(['Cell', 'runs', 'halves in all runs (blow cue "half")', 'of them on a fodder (grunt)', 'most in one run', 'runs with any'], keys.map(k => row(k, c => [c.runs.length, sumk({ runs: c.runs.map(x => ({ h: x.blowCue.half || 0 })) }, 'h'), sumk(c, 'halfFodder'), Math.max(...c.runs.map(x => x.blowCue.half || 0)), c.runs.filter(x => (x.blowCue.half || 0) > 0).length])));
console.log('## 2. Run time, wave 8, body lost, downs and clears');
T(['Cell', 'runs', 'cleared / down / time', 'run mean (range)', 'wave 1 to 8 (s, mean)', 'wave 8 (s): mean (range)', 'body lost % mean (range)', 'downs', 'script errors'], keys.map(k => row(k, c => {
  const r = c.runs, t = r.map(x => x.runT), lost = r.flatMap(x => x.lost), w8 = r.map(x => x.waveTicks[7]).filter(v => v !== undefined).map(v => v / 60);
  return [r.length, [1, 2, 3].map(q => r.filter(x => x.over === q).length).join(' / '), `${mmss(mean(t))} (${mmss(Math.min(...t))} to ${mmss(Math.max(...t))})`, [0, 1, 2, 3, 4, 5, 6, 7].map(i => (mean(r.map(x => x.waveTicks[i]).filter(v => v !== undefined)) / 60).toFixed(0)).join(' '), w8.length ? `${mean(w8).toFixed(1)} (${Math.min(...w8).toFixed(0)} to ${Math.max(...w8).toFixed(0)}; ${w8.length} runs reached it)` : '-', `${pct(mean(lost))} (${pct(Math.min(...lost))} to ${pct(Math.max(...lost))})`, r.reduce((s, x) => s + x.downAt.length, 0), c.errors];
})));
const nk = k => cells['new ' + k], ok = k => cells['old ' + k];
console.log('## Game Design\'s two lines for the mixed pad alone (section 10)');
if (nk('mixed_one')) { const r = nk('mixed_one').runs, t = mean(r.map(x => x.runT)), w8 = r.map(x => x.waveTicks[7]).filter(v => v !== undefined).map(v => v / 60);
  console.log(`- run average ${mmss(t)} (${(t / 3600).toFixed(2)} min): ${t >= 7 * 3600 ? 'at or over' : 'UNDER'} 7:00`);
  console.log(`- wave 8 average ${mean(w8).toFixed(1)} s over ${w8.length} of ${r.length} runs: ${mean(w8) >= 60 ? 'at or over' : 'UNDER'} 60 s\n`); }
console.log('## 3. The masher against the mixed pad (limit 20% faster; the masher loses at least as much)');
const rows = [];
for (const who of ['one', 'two']) for (const [tag, pre] of [['NEW', 'new'], ['BEFORE', 'before'], ['e3e708949', 'old']]) { const a = cells[`${pre} mixed_${who}`], b = cells[`${pre} mash_${who}`]; if (!a || !b) continue;
  const ta = mean(a.runs.map(x => x.runT)), tb = mean(b.runs.map(x => x.runT)); rows.push([tag, who === 'one' ? 'alone' : 'two', mmss(ta), mmss(tb), `${pct((ta - tb) / ta)}%`, pct(mean(a.runs.flatMap(x => x.lost))), pct(mean(b.runs.flatMap(x => x.lost))), b.runs.reduce((s, x) => s + x.downAt.length, 0)]); }
for (const pad of ['medium_one', 'heavy_one']) { const a = nk(pad), b = nk('mash_one'); if (!a || !b) continue; const ta = mean(a.runs.map(x => x.runT)), tb = mean(b.runs.map(x => x.runT)); rows.push(['NEW vs ' + names[pad], 'alone', mmss(ta), mmss(tb), `${pct((ta - tb) / ta)}%`, pct(mean(a.runs.flatMap(x => x.lost))), pct(mean(b.runs.flatMap(x => x.lost))), b.runs.reduce((s, x) => s + x.downAt.length, 0)]); }
T(['Read', 'players', 'pad run', 'mash run', 'mash faster by', 'pad lost %', 'mash lost %', 'masher downs'], rows);
console.log('## 4. The field (by wave), downs by wave');
T(['Cell', 'two or more in the fight %: worst / mean', 'none in the fight %: worst / mean', 'waves under 60% two-in', 'waves over 10% none-in', 'a seat with nobody in reach %: worst wave', 'downs by wave 1 to 8'], keys.map(k => row(k, c => {
  const two = c.runs.flatMap(x => x.twoIn), none = c.runs.flatMap(x => x.noneIn), nr = c.runs.flatMap(x => x.noReach), byW = [0, 0, 0, 0, 0, 0, 0, 0]; for (const x of c.runs) for (const d of x.downAt) byW[d[1] - 1]++;
  return [`${pct(Math.min(...two))} / ${pct(mean(two))}`, `${pct(Math.max(...none))} / ${pct(mean(none))}`, `${two.filter(x => x < 0.6).length} of ${two.length}`, `${none.filter(x => x > 0.1).length} of ${none.length}`, pct(Math.max(...nr)), byW.join(' ')];
})));
console.log('## 5. Houses in roof reach of the start spot at the start of each wave (standing, % of the set; the set is fixed at the start)');
T(['Cell', 'runs', 'in reach at the start (median)', 'wave 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 start, % (mean)', 'at the end % (mean; lowest)', 'runs that lose half', 'first house lost, s (median)', 'half gone, s (median)'], keys.filter(k => cells[k].runs[0] && cells[k].runs[0].reach && cells[k].runs[0].reach.n0 !== undefined).map(k => row(k, c => {
  const r = c.runs, pc = (x, i) => x.reach.atWave[i] / x.reach.n0, first = r.map(x => x.reach.first).filter(v => v >= 0), half = r.map(x => x.reach.t50).filter(v => v >= 0), en = r.map(x => x.reach.end / x.reach.n0);
  return [r.length, md(r.map(x => x.reach.n0)), [0, 1, 2, 3, 4, 5, 6, 7].map(i => pct(mean(r.map(x => pc(x, i)).filter(v => !isNaN(v))))).join(' / '), `${pct(mean(en))} (${pct(Math.min(...en))})`, `${half.length} of ${r.length}`, first.length ? md(first) : '-', half.length ? md(half) : '-'];
})));
console.log('## 6. Hard rows (all runs of the cell)');
T(['Cell', 'flight slots', 'carried', 'most in flight a seat (at most 2)', 'held in place: both busy / one landed that tick / slot free before the tick (0) / seat unknown', 'lights on a winding grunt', 'of them spoiling its wind-up (0)', 'grunt felled by fewer presses (0)'], keys.filter(k => k.startsWith('new')).map(k => row(k, c => [c.runs[0].flights, sumk(c, 'carried'), Math.max(...c.runs.map(x => x.maxFly)), `${sumk(c, 'heldBusy')} / ${sumk(c, 'heldSame')} / ${sumk(c, 'heldFree')} / ${sumk(c, 'heldUnknown')}`, sumk(c, 'lightOnGrunt'), sumk(c, 'lightSpoil'), sumk(c, 'fewer')])));
console.log('## 7. Settings read back from the sim, roofs, deaths');
T(['Cell', 'level', 'gap ticks', 'kept target on', 'lan setup', 'heavy falls a run', 'ROOF SMASH sent % of heavy falls', 'structures lost a run (mean)', 'clear rate: runs cleared / runs'], N.map(k => row(k, c => {
  const r = c.runs, h = sumk(c, 'heavyFalls');
  return [[...new Set(r.map(x => x.levelRead))].join(' '), [...new Set(r.map(x => x.gap))].join(' '), [...new Set(r.map(x => String(x.targetOn)))].join(' '), [...new Set(r.map(x => String(x.lan)))].join(' '), h ? (h / r.length).toFixed(0) : '-', h ? pct(sumk(c, 'roofSends') / h) : '-', mean(r.map(x => x.lostEnd)).toFixed(1), `${r.filter(x => x.over === 1).length} / ${r.length}`];
})));
const downs = N.flatMap(k => cells[k].runs.flatMap(x => x.downAt.map(d => `${nm(k)} seed ${x.seed}: seat ${d[0]} wave ${d[1]} at ${d[2]} s`)));
console.log('## Downs, where', downs.length ? '\n' + downs.join('\n') : '(none)');
