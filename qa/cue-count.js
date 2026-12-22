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
  if (two) {
    const all = set.flatMap((p) => p.breaks).filter((b) => !b[4]);
    const d = all.map((b) => b[1]);
    console.log(`\nDistance between the two players when one breaks an enemy (${d.length} breaks, both players up): median ${med(d)} body heights; within 20: ${pct(d.filter((x) => x <= 20).length, d.length)}, within 50: ${pct(d.filter((x) => x <= 50).length, d.length)}, within 100: ${pct(d.filter((x) => x <= 100).length, d.length)}`);
    console.log(`Per run median: ${set.map((p) => med(p.breaks.filter((b) => !b[4]).map((b) => b[1]))).join(', ')}`);
  }
}
