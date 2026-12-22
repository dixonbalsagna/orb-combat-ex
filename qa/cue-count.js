// Tables for the event count and the Pile-On reads (QA, 2026-12-21). Reads the CUES / FIRST lines of qa/godot/cue_count.gd and the PILEX lines of qa/godot/pile_reads.gd.
//   node qa/cue-count.js <log> [<log> ...]
'use strict';
const fs = require('fs');
const duels = [], firsts = [], piles = [];
for (const file of process.argv.slice(2)) {
  for (const line of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
    if (line.startsWith('CUES ')) duels.push(JSON.parse(line.slice(5)));
    else if (line.startsWith('FIRST ')) firsts.push(JSON.parse(line.slice(6)));
    else if (line.startsWith('PILEX ')) piles.push(JSON.parse(line.slice(6)));
  }
}
const med = (a) => { if (!a.length) return null; const s = [...a].sort((x, y) => x - y); const m = s.length >> 1; return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2; };
const pct = (k, n) => n ? (100 * k / n).toFixed(0) + '%' : '-';

function table(title, matches) {
  if (!matches.length) return;
  const names = [...new Set(matches.flatMap((m) => Object.keys(m.counts)))].sort();
  console.log(`\n### ${title}: ${matches.length} matches\n`);
  console.log('| Event | Per match (mean) | Median | Matches with one or more |\n| :--- | ---: | ---: | ---: |');
  for (const k of names) {
    const v = matches.map((m) => m.counts[k] || 0);
    const w = v.filter((x) => x > 0).length;
    console.log(`| \`${k}\` | ${(v.reduce((a, b) => a + b, 0) / v.length).toFixed(2)} | ${med(v)} | ${w} of ${v.length} (${pct(w, v.length)}) |`);
  }
}

table('Duels (computer against computer)', duels);
if (duels.length) console.log(`\nDuel length in seconds: median ${med(duels.map((d) => d.T))}, range ${Math.min(...duels.map((d) => d.T))} to ${Math.max(...duels.map((d) => d.T))}`);
if (firsts.length) {
  const why = {};
  for (const f of firsts) if (!f.heard) why[f.why] = (why[f.why] || 0) + 1;
  console.log(`\nfirst_blow heard in ${firsts.filter((f) => f.heard).length} of ${firsts.length}. Not heard because: ${JSON.stringify(why)}`);
  const kinds = {};
  for (const f of firsts) { const k = f.kind || 'none'; kinds[k] = kinds[k] || [0, 0]; kinds[k][1]++; if (f.heard) kinds[k][0]++; }
  console.log(`By the first blow's weight (heard, total): ${JSON.stringify(kinds)}`);
}
for (const two of [false, true]) {
  const set = piles.filter((p) => p.two === two);
  if (!set.length) continue;
  table(`Pile-On, ${two ? 'two players' : 'one player'} (scripted pads)`, set);
  console.log(`\nRuns: ${set.map((p) => `seed ${p.seed}: wave ${p.wave}, felled ${p.felled}, over ${p.over}, ${(p.t / 3600).toFixed(1)} min`).join('; ')}`);
  const byWave = {};
  for (const p of set) p.waveTicks.forEach((t, i) => { const w = i + 1; const complete = i < p.waveTicks.length - 1 || p.over === 1; (byWave[w] = byWave[w] || []).push([t / 60, complete]); });
  console.log(`\nWave length in seconds, ${two ? 'two players' : 'one player'} (waves the run finished; rest between waves not counted):`);
  console.log('| Wave | Runs | Median | Shortest | Longest | Unfinished (not counted) |\n| ---: | ---: | ---: | ---: | ---: | ---: |');
  for (const w of Object.keys(byWave).map(Number).sort((a, b) => a - b)) {
    const done = byWave[w].filter((x) => x[1]).map((x) => x[0]);
    console.log(`| ${w} | ${done.length} | ${done.length ? med(done).toFixed(0) : '-'} | ${done.length ? Math.min(...done).toFixed(0) : '-'} | ${done.length ? Math.max(...done).toFixed(0) : '-'} | ${byWave[w].length - done.length} |`);
  }
  const h = {};
  for (const p of set) for (const [w, per] of p.houses || []) { (h[w] = h[w] || []).push(Math.max(...per)); }
  console.log('\nHouses in roof reach of a player as the wave starts:\n| Wave | Starts | With a house in reach | Median houses |\n| ---: | ---: | ---: | ---: |');
  for (const w of Object.keys(h).map(Number).sort((a, b) => a - b)) console.log(`| ${w} | ${h[w].length} | ${h[w].filter((x) => x > 0).length} (${pct(h[w].filter((x) => x > 0).length, h[w].length)}) | ${med(h[w])} |`);
  const r = set.filter((p) => (p.w1reach || []).length);
  if (r.length) {
    const gone = r.map((p) => { const i = p.w1reach.indexOf(0); return i < 0 ? p.w1reach.length : i; });
    const last = r.map((p) => p.w1reach.lastIndexOf(1) + 1);
    console.log(`\nWave 1, a house in reach (sampled once a second): first out of reach after median ${med(gone)} s (${Math.min(...gone)} to ${Math.max(...gone)}); in reach ${pct(r.reduce((a, p) => a + p.w1reach.filter((x) => x).length, 0), r.reduce((a, p) => a + p.w1reach.length, 0))} of the wave; last in reach at median ${med(last)} s of a wave of median ${med(r.map((p) => p.w1reach.length))} s`);
  }
  const ends = ["still going at the script cap", "cleared", "all down", "time limit"];
  console.log(`\nHow the runs ended: ${set.map((p) => `seed ${p.seed}: ${ends[p.over] || p.over} in wave ${p.wave} at ${Math.floor(p.t / 3600)}:${String(Math.floor(p.t / 60) % 60).padStart(2, "0")}`).join("; ")}`);
  if (two && set.some((p) => p.juggles)) {
    const J = set.flatMap((p) => p.juggles || []), D = set.flatMap((p) => p.seatDowns || []);
    const waves = [...new Set(J.map((j) => j[0]))].sort((a, b) => a - b);
    const starts = (w) => set.filter((p) => p.wave >= w).length;
    console.log("\nPartners, per wave (mean over the runs that reached it):\n| Wave | Runs | Bodies broken | Bodies both partners hit | Hand-overs | Partner downs |\n| ---: | ---: | ---: | ---: | ---: | ---: |");
    for (const w of waves) { const n = starts(w), jw = J.filter((j) => j[0] === w); console.log(`| ${w} | ${n} | ${(jw.length / n).toFixed(1)} | ${(jw.filter((j) => j[2] > 1).length / n).toFixed(1)} | ${(jw.reduce((a, j) => a + j[3], 0) / n).toFixed(1)} | ${(D.filter((d) => d[0] === w).length / n).toFixed(2)} |`); }
    const both = J.filter((j) => j[2] > 1), len = both.map((j) => j[1]);
    console.log(`\nJuggles both partners had a hand in: ${both.length} of ${J.length}. Hits (the breaking blow and every blow after it): median ${med(len)}, longest ${len.length ? Math.max(...len) : "-"}; ` + [3, 4, 5, 6, 8, 10].map((k) => `${k} or more ${pct(len.filter((x) => x >= k).length, len.length)} (${(len.filter((x) => x >= k).length / set.length).toFixed(1)} a run)`).join(", "));
    console.log(`Downs a run: ${(D.length / set.length).toFixed(1)}; runs with one or more: ${set.filter((p) => (p.seatDowns || []).length).length} of ${set.length}`);
  }
  if (two) {
    const all = set.flatMap((p) => p.breaks).filter((b) => !b[4]);
    const d = all.map((b) => b[1]);
    console.log(`\nDistance between the two players when one breaks an enemy (${d.length} breaks, both players up): median ${med(d)} body heights; within 20: ${pct(d.filter((x) => x <= 20).length, d.length)}, within 50: ${pct(d.filter((x) => x <= 50).length, d.length)}, within 100: ${pct(d.filter((x) => x <= 100).length, d.length)}`);
    console.log(`Per run median: ${set.map((p) => med(p.breaks.filter((b) => !b[4]).map((b) => b[1]))).join(', ')}`);
  }
}
