// Tabulates qa/godot/wave_read.gd's runs (combat overhaul wave 1, EP 2026-11-30): every level with the trial switches off and on, side by side.
//   node qa/wave-read.js <folder of chunk files named b<block>_<level>_<off|on>_<default|swap>_<k>.out> [--blocks=1,2] > table.md
//   ... --scripts=<folder of files named <script>_<scr|scr-off>_hard_<arm>_<k>.out> : after it, the struggle rows for the scripted player in slot 0 (wave_read.gd --script)
//   ... --iso=<folder of files named <switch>_<level>_default_<k>.out> : after it, buildings fallen with one switch on at a time, beside block 1's off and on runs of the same seeds (default arm)
// Shares carry Wilson 95% intervals; medians and per-minute rates a bootstrap 95% over matches. A match the wall clock ended is dropped and counted as invalid.
const fs = require('fs'), path = require('path');
const dir = process.argv[2];
const only = (process.argv.find(a => a.startsWith('--blocks=')) || '').slice(9).split(',').filter(Boolean);
const z = 1.96;
const wil = (k, n) => { if (!n) return [NaN, NaN]; const p = k / n, d = 1 + z * z / n, c = p + z * z / (2 * n), r = z * Math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)); return [100 * (c - r) / d, 100 * (c + r) / d]; };
const pct = (k, n) => (n ? `${(100 * k / n).toFixed(1)}% (${Math.max(0, wil(k, n)[0]).toFixed(0)}-${Math.min(100, wil(k, n)[1]).toFixed(0)}) n=${n}` : '-');
const share = (k, n) => (n ? `${(100 * k / n).toFixed(0)}%` : '-');
let seed = 11; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const boot = (items, f, n = 1000) => { if (items.length < 2) return [NaN, NaN]; const v = []; for (let i = 0; i < n; i++) { const s = []; for (let j = 0; j < items.length; j++) s.push(items[Math.floor(rnd() * items.length)]); v.push(f(s)); } v.sort((a, b) => a - b); return [v[Math.floor(0.025 * n)], v[Math.floor(0.975 * n)]]; };
const q = (a, p) => { const b = [...a].sort((x, y) => x - y); return b.length ? b[Math.min(b.length - 1, Math.floor(p * b.length))] : NaN; };
const sum = (a, f) => a.reduce((s, x) => s + f(x), 0);
const tally = (list) => { const o = {}; for (const k of list) o[k] = (o[k] || 0) + 1; return o; };
const top = (o, n = 6) => { const t = sum(Object.values(o), v => v); return Object.entries(o).sort((a, b) => b[1] - a[1]).slice(0, n).map(([k, v]) => `${k} ${share(v, t)}`).join('; ') + (t ? ` (n=${t})` : '-'); };

const cells = {}, runs = [];
let invalid = 0;
for (const f of fs.readdirSync(dir).sort()) {
  const m = /^b(\d+)_(easy|medium|hard)_(off|on|old|oldon)_(default|swap)_(\d+)\.out$/.exec(f);
  if (!m || (only.length && !only.includes(m[1]))) continue;
  m[3] = { old: 'off', oldon: 'on' }[m[3]] || m[3];   // an older tree's runs are read as the same two arms
  const key = `${m[2]}_${m[3]}`;
  const cell = cells[key] || (cells[key] = []);
  for (const line of fs.readFileSync(path.join(dir, f), 'utf8').split('\n')) {
    if (line.startsWith('WAVE_RUN ')) runs.push({ sw: m[3], level: m[2], ...JSON.parse(line.slice(9)) });
    else if (line.startsWith('WAVE ')) { const r = JSON.parse(line.slice(5)); if (r.walled) invalid++; else cell.push(r); }
    else if (/^(SCRIPT ERROR|ERROR)/.test(line)) { process.stderr.write(`${f}: ${line}\n`); }
  }
}
// every run proves its arm: off runs read all five off, on runs all five on
for (const r of runs) {
  const want = r.sw === 'on';
  const bad = Object.entries(r.on).filter(([, v]) => v !== want).map(([k]) => k);
  if (bad.length) throw new Error(`a ${r.sw} run (${r.level}) read ${bad.join(', ')} the other way`);
}
const hashes = tally(runs.map(r => `${r.sw} ${r.level} ${r.dataHash}`));

const order = ['easy', 'medium', 'hard'].flatMap(l => [`${l}_off`, `${l}_on`]).filter(k => cells[k] && cells[k].length);
const rows = [];
const row = (label, f) => rows.push([label, ...order.map(k => { try { return f(cells[k]); } catch (e) { return 'n/a ' + e.message; } })]);
const mins = ms => sum(ms, m => m.T) / 60;
const rate = (ms, count) => { const f = s => sum(s, count) / mins(s); const [a, b] = boot(ms, f); return `${f(ms).toFixed(2)} (${a.toFixed(2)}-${b.toFixed(2)})`; };
const per = (ms, count) => (sum(ms, count) / ms.length).toFixed(1);

row('matches', ms => String(ms.length));
row('**LENGTH** median s (band 360-480)', ms => { const f = s => q(s.map(m => m.T), 0.5); const [a, b] = boot(ms, f); return `${f(ms).toFixed(0)} (${a.toFixed(0)}-${b.toFixed(0)})`; });
row('p10 / p90 s (bands: at least 300 / at most 660)', ms => `${q(ms.map(m => m.T), 0.1).toFixed(0)} / ${q(ms.map(m => m.T), 0.9).toFixed(0)}`);
row('reached the 660 s time cap', ms => pct(ms.filter(m => m.timeCap).length, ms.length));
row('no KO by 900 s', ms => String(ms.filter(m => !m.ko).length));
row('a fighter reached tier 4 (band at least 60%)', ms => pct(ms.filter(m => Math.max(...m.tier) >= 4).length, ms.length));
row('**WINS** slot 0 (both arms; fair is 50)', ms => { const d = ms.filter(m => m.winner >= 0); return pct(d.filter(m => m.winner === 0).length, d.length); });
row('PROTAGONIST (either slot; band 45-55)', ms => { const d = ms.filter(m => m.winner >= 0); return pct(d.filter(m => m.names[m.winner] === 'PROTAGONIST').length, d.length); });
row('**RUNNING** share of match time a fighter flies away beyond 12.5 BH (both added)', ms => { const f = s => 100 * sum(s, m => m.away[0] + m.away[1]) / sum(s, m => m.ticks); const [a, b] = boot(ms, f); return `${f(ms).toFixed(1)}% (${a.toFixed(1)}-${b.toFixed(1)})`; });
row('running spells of 1 s or more, a match', ms => per(ms, m => m.spells.length));
row('... how a spell ends (read over 3 s)', ms => top(tally(ms.flatMap(m => m.spells.map(s => (s.out.startsWith('got away') ? 'got away' : s.out)))), 8));
row('... spells that end with him hit, on the brink', ms => { const s = ms.flatMap(m => m.spells.filter(x => x.brink)); return s.length ? pct(s.filter(x => x.out.startsWith('hit') || x.out === 'ko').length, s.length) + ' of brink spells hit' : 'no brink spells'; });
row('pursuit exchanges a match; slips away / caught', ms => { const p = ms.flatMap(m => m.pursuits); return `${(p.length / ms.length).toFixed(1)}; ${top(tally(p.map(x => (x.runDown ? 'caught, decisive' : x.branch))), 4)}`; });
row('back turned / winded a match (flee rules)', ms => `${per(ms, m => m.turned[0] + m.turned[1])} / ${per(ms, m => m.winded[0] + m.winded[1])}`);
row('brink openings that came from a turned back (flee rules)', ms => { const b = ms.flatMap(m => m.brinkOpens); return pct(b.filter(x => x.turned).length, b.length); });
row('... of those, he was running at the time', ms => { const b = ms.flatMap(m => m.brinkOpens).filter(x => x.turned); return pct(b.filter(x => x.ran).length, b.length); });
row('matches whose first brink opening was a turned back', ms => pct(ms.filter(m => m.brinkOpens[0] && m.brinkOpens[0].turned).length, ms.length));
row("KO within 60 s of the loser's last entry to the brink (the old F6, kept to read against earlier reads; only runs that record it)",ms => { const k = ms.filter(m => m.ko && m.brinkIn); const t = k.map(m => { const e = m.brinkIn.filter(b => b[0] === m.ko.loser && b[1] === 'enter').pop(); return e ? m.T - e[2] : null; }).filter(x => x !== null); return t.length ? `${pct(t.filter(x => x <= 60).length, t.length)}; median ${q(t, 0.5).toFixed(0)} s` : '-'; });
// flag 5 (Game Design): by fighter and cause; only runs that record it
for (const who of ['PROTAGONIST', 'RIVAL']) {
  const mine = (ms, key) => { const o = {}; let n = 0; for (const m of ms) { if (!m[key]) continue; n++; const i = m.names.indexOf(who); if (i < 0) continue; for (const [c, v] of Object.entries(m[key][i])) o[c] = (o[c] || 0) + v; } return n ? { o, n } : null; };
  row(`${who}: seconds a match opening the gap, by cause (flee rules)`, ms => { const x = mine(ms, 'opening'); return x && Object.keys(x.o).length ? Object.entries(x.o).sort((a, b) => b[1] - a[1]).map(([c, v]) => `${c} ${(v / 60 / x.n).toFixed(1)}`).join('; ') : '-'; });
  row(`${who}: seconds a match with his back turned, by what last opened the gap`, ms => { const x = mine(ms, 'back'); return x && Object.keys(x.o).length ? Object.entries(x.o).sort((a, b) => b[1] - a[1]).map(([c, v]) => `${c} ${(v / 60 / x.n).toFixed(1)}`).join('; ') : '-'; });
  row(`${who}: brink openings from his turned back, by cause (a match)`, ms => { const r = ms.filter(m => m.back); if (!r.length) return '-'; const b = r.flatMap(m => m.brinkOpens.filter(x => x.turned && m.names[x.v] === who)); return b.length ? `${(b.length / r.length).toFixed(2)}: ${top(tally(b.map(x => x.cause || 'not recorded')), 3)}` : (r.some(m => m.turned[0] + m.turned[1] > 0) ? '0.00' : '-'); });
}
// the wind (R2, R3) and destruction by tier; only runs that record them
row('**WIND** matches where a fighter was winded (more than 0 wanted)', ms => { const r = ms.filter(m => m.windedTicks); return r.length && r.some(m => m.back.some(b => Object.keys(b).length)) ? pct(r.filter(m => m.windedTicks[0] + m.windedTicks[1] > 0).length, r.length) : '-'; });
row('... share of match time winded: all matches, either fighter / worst single match', ms => { const r = ms.filter(m => m.windedTicks && m.back.some(b => Object.keys(b).length)); if (!r.length) return '-'; const sh = r.flatMap(m => [0, 1].map(i => 100 * m.windedTicks[i] / m.ticks)); return `${(sum(sh, x => x) / sh.length).toFixed(2)}% / ${Math.max(...sh).toFixed(1)}%; ${sh.filter(x => x > 15).length} of ${sh.length} fighter-matches over 15%`; });
// Game Design's recast (rulings-2026-12-03.md): no chaser winded over 15% of a match; fleers over it are reported. The fleer is the fighter who opened the gap for more ticks than the other in that match; anyone else counts as the chaser.
const opened = (m, i) => Object.values((m.opening || [{}, {}])[i]).reduce((a, v) => a + v, 0);
const longWinded = ms => ms.filter(m => m.windedTicks && m.back.some(b => Object.keys(b).length)).flatMap(m => [0, 1].filter(i => 100 * m.windedTicks[i] / m.ticks > 15).map(i => ({ m, i, fleer: opened(m, i) > opened(m, 1 - i) })));
row('... CHASERS winded over 15% of a match (none) / fleers over 15% (reported)', ms => { if (!ms.some(m => m.windedTicks && m.back.some(b => Object.keys(b).length))) return '-'; const w = longWinded(ms), c = w.filter(x => !x.fleer); return `${c.length ? 'FAIL ' : 'PASS '}${c.length}${c.length ? ' (' + c.map(x => `seed ${x.m.seed} ${x.m.arm} slot ${x.i}`).join(', ') + ')' : ''} / ${w.length - c.length}`; });
row('... winded time by what was going on: he opening the gap / the other opening / neither', ms => { const r = ms.filter(m => m.windedBy && m.back.some(b => Object.keys(b).length)); if (!r.length) return '-'; const t = [0, 1, 2].map(k => sum(r, m => m.windedBy[0][k] + m.windedBy[1][k])), all = t[0] + t[1] + t[2]; return all ? t.map(v => `${(100 * v / all).toFixed(0)}%`).join(' / ') : '-'; });
// Game Design (rulings-2026-12-03.md): after a flee spell ends, time winded while neither fleeing nor chasing: median 10 s or less, longest 30 s or less (one figure a winded stretch).
row('... after a flee spell, winded while neither fleeing nor chasing, s a winded stretch: median (10 or less) / longest (30 or less)', ms => { const r = ms.filter(m => m.windAfter && m.back.some(b => Object.keys(b).length)); if (!r.length) return '-'; const v = r.flatMap(m => m.windAfter); if (!v.length) return 'nobody was winded'; const md = q(v, 0.5), mx = Math.max(...v); return `${md <= 10 && mx <= 30 ? 'PASS' : 'FAIL'} ${md.toFixed(1)} / ${mx.toFixed(1)} (n=${v.length})`; });
row('... times winded a match, share of them on the brink', ms => { const r = ms.filter(m => m.windedAt && m.back.some(b => Object.keys(b).length)); if (!r.length) return '-'; const w = r.flatMap(m => m.windedAt); return `${(w.length / r.length).toFixed(2)}; ${share(w.filter(x => x[1]).length, w.length)} on the brink (n=${w.length})`; });
row('... lowest wind seen: median match', ms => { const r = ms.filter(m => m.minWind && m.back.some(b => Object.keys(b).length)); return r.length ? q(r.map(m => Math.min(...m.minWind)), 0.5).toFixed(0) : '-'; });
row('**DESTRUCTION** buildings fallen a match by the fight\'s tier at the fall (1 / 2 / 3 / 4)', ms => { const r = ms.filter(m => m.fallsByTier); return r.length ? [1, 2, 3, 4].map(k => (sum(r, m => m.fallsByTier[k] || 0) / r.length).toFixed(1)).join(' / ') : '-'; });
row('**GRABS** tries a minute (both)', ms => rate(ms, m => m.grabs.length));
row('... how a try ends', ms => top(tally(ms.flatMap(m => m.grabs.map(g => g[2]))), 8));
row('**BEAMS** fired a match (both)', ms => per(ms, m => m.beamFire[0] + m.beamFire[1]));
row('... outcomes', ms => top(tally(ms.flatMap(m => m.beamOut.map(b => b[1]))), 8));
row('... left the beam (DODGE + PART) a match', ms => per(ms, m => m.beamOut.filter(b => b[1] === 'DODGE' || b[1] === 'PART').length));
row('... beam damage a match (both)', ms => per(ms, m => (m.dmg[0].beam || 0) + (m.dmg[1].beam || 0)));
row('struggles a match', ms => (sum(ms, m => m.struggles.length) / ms.length).toFixed(2));
row('... ends', ms => top(tally(ms.flatMap(m => m.struggles.map(s => s.how))), 5));
row('... starting point, share toward the favoured side: median / most one-sided', ms => { const s = ms.flatMap(m => m.struggles).map(x => Math.abs(x.mid - 0.5) + 0.5); return s.length ? `${q(s, 0.5).toFixed(3)} / ${Math.max(...s).toFixed(3)}` : '-'; });
row('... won by the side favoured at the start (draws and even starts apart)', ms => { const s = ms.flatMap(m => m.struggles).filter(x => x.winner >= 0 && Math.abs(x.mid - 0.5) > 0.0005); return pct(s.filter(x => x.winner === (x.mid > 0.5 ? x.a : 1 - x.a)).length, s.length); });
row('... won by the bigger beam stage (where the stages differ)', ms => { const s = ms.flatMap(m => m.struggles).filter(x => x.winner >= 0 && x.stage[0] !== x.stage[1] && x.stage[0] > 0 && x.stage[1] > 0); return pct(s.filter(x => (x.winner === x.a) === (x.stage[0] > x.stage[1])).length, s.length); });
row('... the bigger beam stage starts ahead (row D\'s check: every one after the build)', ms => { const s = ms.flatMap(m => m.struggles).filter(x => x.stage[0] !== x.stage[1] && x.stage[0] > 0 && x.stage[1] > 0); return s.length ? pct(s.filter(x => Math.abs(x.mid - 0.5) > 0.0005 && (x.mid > 0.5) === (x.stage[0] > x.stage[1])).length, s.length) : '-'; });
row('... from a level start (within 0.005): slot 0 wins / PROTAGONIST wins (row A: neither over 60%)', ms => { const s = ms.flatMap(m => m.struggles.filter(x => x.winner >= 0 && Math.abs(x.mid - 0.5) <= 0.005).map(x => ({ w: x.winner, p: m.names[x.winner] === 'PROTAGONIST' }))); return s.length ? `${pct(s.filter(x => x.w === 0).length, s.length)} / ${pct(s.filter(x => x.p).length, s.length)}` : '-'; });
row('... won by the one who fired first', ms => { const s = ms.flatMap(m => m.struggles).filter(x => x.winner >= 0); return pct(s.filter(x => x.winner === x.a).length, s.length); });
row('... won by the higher tier (where tiers differ)', ms => { const s = ms.flatMap(m => m.struggles).filter(x => x.winner >= 0 && x.tier[0] !== x.tier[1]); return pct(s.filter(x => (x.winner === x.a) === (x.tier[0] > x.tier[1])).length, s.length); });
row('**SHOTS** fired a match (both)', ms => per(ms, m => sum(m.shots, s => sum(Object.entries(s).filter(([k]) => k.endsWith('.fire')), e => e[1]))));
row('... what a shot that reached a fighter did', ms => { const o = {}; for (const m of ms) for (const s of m.shots) for (const [k, v] of Object.entries(s)) { const x = /\.hit\.(.+)$/.exec(k); if (x) o[x[1]] = (o[x[1]] || 0) + v; } return top(o, 6); });
row('... shots that hit a fighter, per shot fired', ms => { let h = 0, f = 0; for (const m of ms) for (const s of m.shots) for (const [k, v] of Object.entries(s)) { if (k.endsWith('.fire') && !k.startsWith('mine')) f += v; if (k.endsWith('.hit.hit') && !k.startsWith('mine')) h += v; } return `${share(h, f)} (n=${f})`; });
row('... how a shot ends', ms => { const o = {}; for (const m of ms) for (const s of m.shots) for (const [k, v] of Object.entries(s)) { const x = /\.end\.(.+)$/.exec(k); if (x) o[x[1]] = (o[x[1]] || 0) + v; } return top(o, 7); });
// flight strikes (rulings-2026-12-03.md): the zip's bands, read at Medium and Hard; Easy reported. Hard's clean band is 20 to 45 (rulings-2026-12-04.md (4))
for (const [key, what, lo, hi] of [['clean', 'lands clean', 35, 55], ['countered', 'countered', 10, 25], ['caught', 'striker caught']]) {
  row(`${key === 'clean' ? '**FLIGHT STRIKES** ' : '... '}${what} (${lo === undefined ? 'reported, no bar' : key === 'clean' ? 'Medium 35 to 55%, Hard 20 to 45%; Easy reported' : `${lo} to ${hi}%; Easy reported`})`, ms => { const r = ms.filter(m => m.fs); const n = sum(r, m => m.fs.n); if (!n) return '-'; const k = sum(r, m => m.fs[key]), v = 100 * k / n; const lv = r[0].level; const [l2, h2] = key === 'clean' && lv === 'hard' ? [20, 45] : [lo, hi]; return `${lv === 'easy' || lo === undefined ? '' : v >= l2 && v <= h2 ? 'PASS ' : 'FAIL '}${v.toFixed(1)}% (n=${n})`; });
}
// 15.places.low (rulings-2026-12-05.md section 3): each match's hardest-hit settlement (World's place, 10 buildings or more) by the share of its buildings that fell at tiers 1 and 2 (the fight at tier 1 or 2 at every stage change
// of the building up to its fall); median 15% or less, none over 30%; binds at Medium (96 matches a cell). The old count (the fall event's tier) and the by-fall-tier count are printed beside it.
row('**PLACES** hardest-hit settlement at tiers 1 and 2: matches over 30% (at most 10%) / over 50% (none) / highest / median (binds at Medium; rulings-2026-12-05.md) [the count; by the fall tier; the old count]', ms => {
  const r = ms.filter(m => m.placesLow); if (!r.length) return '-';
  const one = k => { const v = r.map(m => 100 * m.placesLow.worst[k]); return { md: q(v, 0.5), mx: Math.max(...v), over: v.filter(x => x > 30).length, over50: v.filter(x => x > 50).length }; };
  const a = one(1), b = one(0), c = one(2), f = x => `${x.over} of ${r.length} (${(100 * x.over / r.length).toFixed(1)}%) / ${x.over50} / ${x.mx.toFixed(1)} / ${x.md.toFixed(1)}`;
  return `${r[0].level === 'medium' ? (a.over / r.length <= 0.10 && a.over50 === 0 ? 'PASS ' : 'FAIL ') : ''}${f(a)} [${f(b)}; ${f(c)}]`;
});
// the mood and the acts (spec-wounds section 9; the bands bind at Medium, computer against computer: rulings-2026-12-04.md); only runs that record them
const mr = ms => ms.filter(m => m.mood && sum(m.mood, v => v) > 0);
row('**MOOD** share of match time calm / tense / frenzied % (20-40 / 40-65 / 5-20; binds at Medium)', ms => { const r = mr(ms); if (!r.length) return '-'; const t = [0, 1, 2].map(i => sum(r, m => m.mood[i])), all = t[0] + t[1] + t[2]; const v = t.map(x => 100 * x / all); const ok = [v[0] >= 20 && v[0] <= 40, v[1] >= 40 && v[1] <= 65, v[2] >= 5 && v[2] <= 20]; return `${v.map(x => x.toFixed(1)).join(' / ')}${ms[0].level === 'medium' ? ' (' + ok.map(o => (o ? 'PASS' : 'FAIL')).join(' / ') + ')' : ''}`; });
row('... act 2 / act 3 / act 4 begin, median s (90-150 / 150-240 / reported)', ms => { const r = mr(ms); if (!r.length) return '-'; return [0, 1, 2].map(i => { const v = r.map(m => m.actAt[i]).filter(x => x >= 0); return v.length ? q(v, 0.5).toFixed(0) : '-'; }).join(' / '); });
row('... the brink plays in act 4: matches with a brink where the act on its tick was 4 (all)', ms => { const r = mr(ms).filter(m => m.brinkAct > 0); if (!r.length) return '-'; const k = r.filter(m => m.brinkAct === 4).length; return `${k === r.length ? 'PASS' : 'FAIL'} ${k} of ${r.length}${k === r.length ? '' : ' (not 4: ' + r.filter(m => m.brinkAct !== 4).map(m => `seed ${m.seed} ${m.arm} act ${m.brinkAct}`).join(', ') + ')'}`; });
row('**KO** last blow', ms => top(tally(ms.filter(m => m.ko).map(m => m.ko.blow)), 6));
row('... kind of finisher', ms => top(tally(ms.filter(m => m.ko).map(m => (!m.ko.finisher ? 'no finisher seen' : m.ko.finisherKind || 'time cap, no opening'))), 6));
row('... what won the last decisive exchange', ms => top(tally(ms.filter(m => m.ko).map(m => m.ko.why || 'none')), 6));
row('**BUILDINGS** buildings fallen a match; bodies into buildings', ms => `${per(ms, m => m.falls)}; ${per(ms, m => m.buildingHits)}`);
// window 3 (brief 2026-12-01): the brink to the KO, the stretch without an opening, the loser's closes, contests and survivals, and whom the Protagonist loses to
const loserOf = m => (m.ko ? m.ko.loser : -1);
const ins = (m, v) => (m.brinkIn || []).filter(b => b[0] === v).sort((a, b) => a[2] - b[2]);
const quart = a => (a.length ? `${q(a, 0.5).toFixed(0)} (${q(a, 0.25).toFixed(0)}-${q(a, 0.75).toFixed(0)})` : '-');
const inBand = (a, lo, hi) => (a.length ? pct(a.filter(x => x >= lo && x <= hi).length, a.length) : '-');
const bandLo = ms => (ms.length && ms[0].level === 'hard' ? 35 : 45);   // Game Design 2026-12-01: Hard's brink-to-KO band is 35 to 90 s; Medium's (and Easy's reading) 45 to 90
const hasBrink = ms => ms.some(m => m.brinkIn && m.brinkIn.length);
row('**BRINK to KO**: from the loser\'s FIRST entry to the KO, s: median (quartiles); share inside the band (45-90 s; Hard 35-90 s)', ms => { const a = ms.filter(m => m.ko && ins(m, loserOf(m)).some(b => b[1] === 'enter')).map(m => m.T - ins(m, loserOf(m)).find(b => b[1] === 'enter')[2]); return a.length ? `${quart(a)}; ${inBand(a, bandLo(ms), 90)}` : '-'; });
row('... from his LAST entry (F6\'s start), s: median (quartiles); share inside the band (45-90 s; Hard 35-90 s)', ms => { const a = ms.filter(m => m.ko && ins(m, loserOf(m)).some(b => b[1] === 'enter')).map(m => m.T - ins(m, loserOf(m)).filter(b => b[1] === 'enter').pop()[2]); return a.length ? `${quart(a)}; ${inBand(a, bandLo(ms), 90)}` : '-'; });
row('... KOs with no brink entry for the loser (a KO from outside the brink)', ms => { if (!hasBrink(ms)) return '-'; const k = ms.filter(m => m.ko); return pct(k.filter(m => !ins(m, loserOf(m)).some(b => b[1] === 'enter')).length, k.length); });
row('... first opening on the loser after his first entry, s: median (quartiles)', ms => { const a = ms.filter(m => m.ko && ins(m, loserOf(m)).some(b => b[1] === 'enter')).map(m => { const e = ins(m, loserOf(m)).find(b => b[1] === 'enter')[2]; const o = m.brinkOpens.filter(x => x.v === loserOf(m) && x.T >= e)[0]; return o ? o.T - e : null; }).filter(x => x !== null); return a.length ? quart(a) : '-'; });
const gaps = m => { // the stretches of one fighter's brink between its start, his openings and its end, in seconds
  const out = [];
  for (const v of [0, 1]) {
    let start = null;
    const ev = ins(m, v);
    const close = (end) => { if (start === null) return; const pts = [start, ...m.brinkOpens.filter(x => x.v === v && x.T >= start && x.T <= end).map(x => x.T), end]; for (let i = 1; i < pts.length; i++) out.push({ gap: pts[i] - pts[i - 1], none: pts.length === 2 }); start = null; };
    for (const b of ev) { if (b[1] === 'enter' && start === null) start = b[2]; else if (b[1] === 'exit') close(b[2]); }
    close(m.T);
  }
  return out;
};
row('... longest stretch with a rival on the brink and no opening, a match: median / most (s)', ms => { if (!hasBrink(ms)) return '-'; const a = ms.map(m => Math.max(0, ...gaps(m).map(g => g.gap))); return `${q(a, 0.5).toFixed(0)} / ${Math.max(...a).toFixed(0)}`; });
row('... matches with such a stretch over 180 s (pre-set: none)', ms => { if (!hasBrink(ms)) return '-'; return `${ms.filter(m => gaps(m).some(g => g.gap > 180)).length} of ${ms.length}`; });
row('... brink spells that never had an opening', ms => { if (!hasBrink(ms)) return '-'; const g = ms.flatMap(m => gaps(m)); return `${g.filter(x => x.none).length} of ${ms.reduce((s, m) => s + ins(m, 0).filter(b => b[1] === 'enter').length + ins(m, 1).filter(b => b[1] === 'enter').length, 0)} entries`; });
row('**OPENINGS** a match (both); ones that ended: how (closes by kind)', ms => { if (!hasBrink(ms)) return '-'; return `${per(ms, m => m.brinkOpens.length)}; ${top(tally(ms.flatMap(m => m.closes.map(c => c[1]))), 4)}`; });
row('... the loser\'s: openings, closes a match; closes by kind', ms => { const k = ms.filter(m => m.ko); if (!k.length || !hasBrink(ms)) return '-'; return `${(sum(k, m => m.brinkOpens.filter(x => x.v === loserOf(m)).length) / k.length).toFixed(1)}, ${(sum(k, m => m.closes.filter(c => c[0] === loserOf(m)).length) / k.length).toFixed(1)}; ${top(tally(k.flatMap(m => m.closes.filter(c => c[0] === loserOf(m)).map(c => c[1]))), 4)}`; });
row('... contests (a finisher the loser could survive) a match; survived share', ms => { const k = ms.filter(m => m.ko); if (!k.length || !hasBrink(ms)) return '-'; const c = k.flatMap(m => m.contests.filter(x => x[0] === loserOf(m))); return `${(c.length / k.length).toFixed(2)}; ${pct(c.filter(x => x[2]).length, c.length)}`; });
row('... contests, all fighters: a match; survived share', ms => { if (!hasBrink(ms)) return '-'; const c = ms.flatMap(m => m.contests); return `${(c.length / ms.length).toFixed(2)}; ${pct(c.filter(x => x[2]).length, c.length)}`; });
// F6 as Game Design recast it (section 7, clarified 2026-12-01): a brink stretch is one fighter's enter to exit (or to the KO or the end); a stretch with a turned back is counted from his FIRST turn in it (backsBrink), once; the bar is that it ends in a KO within 60 s more often than a stretch with no turn (counted from the entry), at every level
const stretches = (m) => { const out = []; for (const v of [0, 1]) { let s = null; const fin = (e, open) => { if (s === null) return; const turns = (m.backsBrink || []).filter(x => x[0] === v && x[1] >= s && x[1] <= e).map(x => x[1]); const koHere = open && m.ko && m.ko.loser === v; out.push({ v, s, e, turn: turns.length ? Math.min(...turns) : null, ko: !!koHere }); s = null; }; for (const b of ins(m, v)) { if (b[1] === 'enter' && s === null) s = b[2]; else if (b[1] === 'exit') fin(b[2], false); } fin(m.T, true); } return out; };
row('**F6 (Game Design section 7)**: brink stretches with a turned back / with none: KO within 60 s (of the first turn / of the entry); only runs that record the turn', ms => { const r = ms.filter(m => m.backsBrink); if (!r.length) return '-'; const st = r.flatMap(stretches); const w = st.filter(x => x.turn !== null), n = st.filter(x => x.turn === null); const kw = w.filter(x => x.ko && x.e - x.turn <= 60).length, kn = n.filter(x => x.ko && x.e - x.s <= 60).length; return `with a turn ${w.length ? pct(kw, w.length) : '0 stretches'}; no turn ${n.length ? pct(kn, n.length) : '0 stretches'}; ${w.length && n.length ? (kw / w.length > kn / n.length ? 'turn costs more' : 'TURN COSTS NO MORE') : '-'}`; });
row('... the same stretches: ended in the KO at all (with a turn / no turn)', ms => { const r = ms.filter(m => m.backsBrink); if (!r.length) return '-'; const st = r.flatMap(stretches); const w = st.filter(x => x.turn !== null), n = st.filter(x => x.turn === null); return `${w.length ? pct(w.filter(x => x.ko).length, w.length) : '-'}; ${n.length ? pct(n.filter(x => x.ko).length, n.length) : '-'}`; });
row('... the same, from an opening that came from a turned back (every run since 23f4848b records these)', ms => { if (!hasBrink(ms)) return '-'; const o = ms.flatMap(m => m.brinkOpens.filter(x => x.turned).map(x => m.ko && m.ko.loser === x.v && m.T - x.T <= 60)); return o.length ? pct(o.filter(Boolean).length, o.length) : '0 openings'; });
for (const who of ['PROTAGONIST', 'RIVAL']) {
  const lost = ms => ms.filter(m => m.ko && m.names[loserOf(m)] === who);
  row(`${who} lost: matches; how the last decisive exchange went; kind of finisher`, ms => { const l = lost(ms); return l.length ? `${l.length}; ${top(tally(l.map(m => m.ko.why || 'none')), 4)}; ${top(tally(l.map(m => (!m.ko.finisher ? 'none seen' : m.ko.finisherKind || 'time cap'))), 4)}` : '-'; });
  row(`... ${who}'s first opening on him: kind / cause`, ms => { const l = lost(ms).filter(m => m.brinkOpens.some(x => x.v === loserOf(m))); return l.length ? top(tally(l.map(m => { const o = m.brinkOpens.filter(x => x.v === loserOf(m))[0]; return `${o.kind}${o.cause ? '/' + o.cause : ''}${o.turned ? ' (turned back)' : ''}`; })), 5) : '-'; });
}
row('world swings a match; of them from a launch', ms => `${per(ms, m => m.swings.length)}; ${per(ms, m => m.swings.filter(s => s[0] === 'launch').length)}`);

console.log(`Runs: ${runs.length}; data hashes: ${Object.entries(hashes).map(([k, v]) => `${k} (${v})`).join(', ')}. Matches the wall clock ended (dropped): ${invalid}.\n`);
console.log('| Measure | ' + order.map(k => k.replace('_', ' ')).join(' | ') + ' |');
console.log('| :--- |' + order.map(() => ' :--- |').join(''));
for (const r of rows) if (!r.slice(1).every(v => v === '-')) console.log('| ' + r.join(' | ') + ' |');   // a row no run records is left out

const iso = (process.argv.find(a => a.startsWith('--iso=')) || '').slice(6);
if (iso) {
  const read = (d, re) => fs.readdirSync(d).filter(f => re.test(f)).sort().flatMap(f => fs.readFileSync(path.join(d, f), 'utf8').split('\n').filter(l => l.startsWith('WAVE ') || l.startsWith('WAVE_RUN ')).map(l => l.startsWith('WAVE_RUN ') ? { run: JSON.parse(l.slice(9)) } : JSON.parse(l.slice(5))));
  const names = ['beam_trial', 'grab_charge', 'ballistic_shots', 'flee_rules', 'landmark_swing'];
  for (const level of ['easy', 'medium', 'hard']) {
    const sets = [['all off', read(dir, new RegExp('^b1_' + level + '_off_default_\\d+\\.out$')), []]];
    for (const v of names) {
      if (!fs.readdirSync(iso).some(f => f.startsWith(`${v}_${level}_default_`))) continue;
      sets.push([v + (v === 'flee_rules' ? ' (with ballistic_shots, which it needs)' : ''), read(iso, new RegExp('^' + v + '_' + level + '_default_\\d+\\.out$')), v === 'flee_rules' ? ['flee_rules', 'ballistic_shots'] : [v]]);
    }
    if (sets.length < 2) continue;
    sets.push(['all five on', read(dir, new RegExp('^b1_' + level + '_on_default_\\d+\\.out$')), names]);
    console.log(`
**${level}**: one switch at a time (default arm, the same 12 seeds)

| Switches on | matches | buildings fallen a match | bodies into buildings a match | shots ending on a building | length median s |
| :--- | :--- | :--- | :--- | :--- | :--- |`);
    for (const [label, all, want] of sets) {
      for (const x of all.filter(a => a.run)) { const on = Object.entries(x.run.on).filter(([, v]) => v).map(([k]) => k).sort().join(); if (on !== [...want].sort().join()) throw new Error(`${label} ${level}: the run read on = ${on}`); }
      const ms = all.filter(a => !a.run && !a.walled);
      if (!ms.length) continue;
      const f = s => sum(s, m => m.falls) / s.length; const [a, b] = boot(ms, f);
      let end = 0, bld = 0; for (const m of ms) for (const s of m.shots) for (const [k, v] of Object.entries(s)) if (k.includes('.end.')) { end += v; if (k.endsWith('.end.building')) bld += v; }
      console.log(`| ${label} | ${ms.length} | ${f(ms).toFixed(0)} (${a.toFixed(0)}-${b.toFixed(0)}) | ${(sum(ms, m => m.buildingHits) / ms.length).toFixed(1)} | ${share(bld, end)} | ${q(ms.map(m => m.T), 0.5).toFixed(0)} |`);
    }
  }
}

// row D, two scripted pads: <folder of files pair_dtree_medium_<arm>_<k>.out>
const pr = (process.argv.find(a => a.startsWith('--pair=')) || '').slice(7);
if (pr && fs.existsSync(pr)) {
  const ms = fs.readdirSync(pr).sort().filter(f => /^pair_.*\.out$/.test(f)).flatMap(f => fs.readFileSync(path.join(pr, f), 'utf8').split('\n').filter(l => l.startsWith('WAVE ')).map(l => JSON.parse(l.slice(5))));
  const all = ms.flatMap(m => m.struggles).filter(x => x.winner !== -2);
  const diff = all.filter(x => x.stage[0] !== x.stage[1] && x.stage[0] > 0 && x.stage[1] > 0);
  const bigA = x => x.stage[0] > x.stage[1];
  const dec = diff.filter(x => x.winner >= 0);
  console.log('\n**Row D, two scripted pads: a charged stick beam against a small one, released together, neither a fire-back; both push as the human script does**\n\n| Struggles | with stages that differ | the bigger beam starts ahead | the bigger beam wins (draws apart) | drawn |\n| :--- | :--- | :--- | :--- | :--- |');
  console.log(`| ${all.length} | ${diff.length} | ${pct(diff.filter(x => Math.abs(x.mid - 0.5) > 0.0005 && (x.mid > 0.5) === bigA(x)).length, diff.length)} | ${pct(dec.filter(x => (x.winner === x.a) === bigA(x)).length, dec.length)} | ${diff.length - dec.length} |`);
}
const sc = (process.argv.find(a => a.startsWith('--scripts=')) || '').slice(10);
if (sc && fs.existsSync(sc)) {
  const groups = {};
  for (const f of fs.readdirSync(sc).sort()) {
    const m = /^(surge|surgehold|still|human|hold)_(scr|scr-off|scr-hold)_hard_(default|swap)_(\d+)\.out$/.exec(f);
    if (!m) continue;
    const g = groups[m[1] + ' ' + m[2]] || (groups[m[1] + ' ' + m[2]] = []);
    for (const l of fs.readFileSync(path.join(sc, f), 'utf8').split('\n')) if (l.startsWith('WAVE ')) g.push(JSON.parse(l.slice(5)));
    else if (l.startsWith('WAVE_RUN ')) { const r = JSON.parse(l.slice(9)); if (Object.values(r.on).some(v => v !== (m[2] !== 'scr-off'))) throw new Error(f + ': switches read the other way'); }
  }
  console.log('\n**Scripted player (slot 0) against Hard, struggles only** (rows B, C, E, F of docs/design/wave1-balance-read.md; presses are the sim\'s own surge cues: sharp / plain / stray a struggle)\n\n| Script, switches | matches | struggles | presses | script wins, all (draws apart) | wins, starting behind by up to 0.10 | wins, starting behind at all | draws | equal beams (same stage and tier) |\n| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |');
  for (const [k, ms] of Object.entries(groups)) {
    const s = ms.flatMap(m => m.struggles).filter(x => x.winner !== -2);
    const d = s.filter(x => x.winner >= 0);
    const share0 = x => (x.a === 0 ? x.mid : 1 - x.mid);
    const win = list => pct(list.filter(x => x.winner === 0).length, list.length);
    const name = k.replace(' scr-off', ', switches off').replace(' scr-hold', ', on, computer never surges').replace(' scr', ', on');
    const per = key => (sum(s, x => x.press[0][key] || 0) / Math.max(1, s.length)).toFixed(1);
    const eq = s.filter(x => x.stage[0] === x.stage[1] && x.tier[0] === x.tier[1]);
    const behind10 = d.filter(x => share0(x) < 0.5 && share0(x) >= 0.4);
    console.log(`| ${name} | ${ms.length} | ${s.length} | ${per('sharp')} / ${per('surge')} / ${per('stray')} | ${win(d)} | ${win(behind10)} | ${win(d.filter(x => share0(x) < 0.5))} | ${s.length - d.length} | ${eq.length ? `script ${eq.filter(x => x.winner === 0).length}, computer ${eq.filter(x => x.winner === 1).length}, drawn ${eq.filter(x => x.winner === -1).length}` : '-'} |`);
  }
}

// the tapper (--chain=<folder of chain_<tree>_<level>_<arm>_<k>.out>): slot 0 presses X every 18 ticks, so a send he throws is followed by taps; chain length by the kind of send that opened it
const ch = (process.argv.find(a => a.startsWith('--chain=')) || '').slice(8);
if (ch) {   // one folder, or several joined by commas
  const groups = {};
  for (const [cd, f] of ch.split(',').filter(d => fs.existsSync(d)).flatMap(d => fs.readdirSync(d).sort().map(f => [d, f]))) {
    const m = /^chain_(off|on)_(easy|medium|hard)_(default|swap)_(\d+)\.out$/.exec(f);
    if (!m) continue;
    const g = groups[m[1]] || (groups[m[1]] = []);
    for (const l of fs.readFileSync(path.join(cd, f), 'utf8').split('\n')) {
      if (l.startsWith('WAVE ')) { const r = JSON.parse(l.slice(5)); if (!r.walled) g.push(r); }
      else if (l.startsWith('WAVE_RUN ')) { const r = JSON.parse(l.slice(9)); if (Object.values(r.on).some(v => v !== (m[1] === 'on'))) throw new Error(f + ': switches read the other way'); }
    }
  }
  for (const [sw, ms] of Object.entries(groups)) {
    const mine = ms.flatMap(m => m.chases.filter(c => c.a === 0).map(c => ({ ...c, seed: m.seed })));   // his own: slot 0's taps
    const chains = [];   // a chain: link 1, 2, ... in order
    for (const c of mine) { if (c.link === 1) chains.push({ kind: c.kind || 'unknown', links: 1, catches: c.catches, ends: [c.end] }); else if (chains.length) { const k = chains[chains.length - 1]; k.links = c.link; k.catches += c.catches; k.ends.push(c.end); } }
    const by = {};
    for (const k of chains) (by[k.kind] || (by[k.kind] = [])).push(k);
    console.log(`\n**Chase chain by send kind, the tapper's own sends, switches ${sw}** (${ms.length} matches, ${chains.length} chains; a chain is the taps after one send, each inside 40 ticks of the last)\n\n| Send kind | chains | links: median / most | catches a chain: mean | chains of 3 or more links | ends: catch / landing / stopped or teched |\n| :--- | :--- | :--- | :--- | :--- | :--- |`);
    for (const [kind, list] of Object.entries(by).sort((a, b) => b[1].length - a[1].length)) {
      const e = tally(list.flatMap(k => k.ends));
      console.log(`| ${kind} | ${list.length} | ${q(list.map(k => k.links), 0.5)} / ${Math.max(...list.map(k => k.links))} | ${(sum(list, k => k.catches) / list.length).toFixed(2)} | ${share(list.filter(k => k.links >= 3).length, list.length)} | ${e.catch || 0} / ${e.landing || 0} / ${(e.stopped || 0) + (e.teched || 0)} |`);
    }
    console.log(`| all | ${chains.length} | ${q(chains.map(k => k.links), 0.5)} / ${Math.max(0, ...chains.map(k => k.links))} | ${(sum(chains, k => k.catches) / Math.max(1, chains.length)).toFixed(2)} | ${share(chains.filter(k => k.links >= 3).length, chains.length)} | |`);
  }
}
