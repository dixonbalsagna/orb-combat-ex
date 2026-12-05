// node w5sum.js <label=records.json[,more.json]> ...   Mood, brawls and pace from QA's batch records, side by side.
const fs = require('fs');
const repo = process.env.QA_REPO;
const { evaluate } = require(repo + '/qa/godot/bands.js');
const med = a => { if (!a.length) return NaN; const s = a.slice().sort((x, y) => x - y), n = s.length; return n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2; };
const sets = process.argv.slice(2).map(x => { const [label, files] = x.split('='); let R = files.split(',').flatMap(f => JSON.parse(fs.readFileSync(f, 'utf8'))); const m = /^(.*):(\d+)$/.exec(label); if (m) R = R.filter(r => r.seed <= +m[2]); return { label: m ? m[1] + ' (1-' + m[2] + ')' : label, R }; });
const rows = [];
const row = (name, f) => rows.push([name, ...sets.map(s => f(s.R, s))]);
row('matches', R => R.length);
row('match length median, s', R => med(R.map(r => r.koAt)).toFixed(0));
row('timed out / wall capped', R => R.filter(r => r.timeout).length + ' / ' + R.filter(r => r.wallCapped).length);
const ev = sets.map(s => Object.fromEntries(evaluate({ default: s.R }, { scale: 'game', cap: 900 }).map(r => [r.id, r])));
for (const id of ['mood.calm', 'mood.tense', 'mood.frenzied', 'mood.calmAct1', 'mood.frenziedAct4', 'mood.act2', 'mood.act3', 'mood.act4', 'mood.brinkAct4', '10.exPerMin']) {
  rows.push([id, ...ev.map(e => (e[id] ? (e[id].status === 'INFO' ? '' : e[id].status + ' ') + String(e[id].value).replace(/ \[.*\]/, '') : '-'))]);
}
const mins = R => R.reduce((s, r) => s + r.koAt, 0) / 60;
const blows = (R, k) => R.reduce((s, r) => s + (k ? (r.brawl.blows[k] || 0) : Object.values(r.brawl.blows).reduce((a, b) => a + b, 0)), 0);
const lens = R => R.flatMap(r => r.brawl.lens);
row('light blows a minute, both', R => (blows(R, 'light') / mins(R)).toFixed(1));
row('all brawl blows a minute, both', R => (blows(R) / mins(R)).toFixed(1));
row('light blows a minute of brawl', R => (blows(R, 'light') / (lens(R).reduce((a, b) => a + b, 0) / 3600)).toFixed(0));
row('brawls started a minute', R => (R.reduce((s, r) => s + (r.cues.brawl_start || 0), 0) / mins(R)).toFixed(2));
row('brawl length mean / median / longest, s', R => { const l = lens(R); return `${(l.reduce((a, b) => a + b, 0) / l.length / 60).toFixed(1)} / ${(med(l) / 60).toFixed(1)} / ${(Math.max(...l) / 60).toFixed(0)}`; });
row('brawls started / ended', R => `${R.reduce((s, r) => s + (r.cues.brawl_start || 0), 0)} / ${R.reduce((s, r) => s + (r.cues.brawl_end || 0), 0)}`);
row('share of match time in a brawl', R => (100 * lens(R).reduce((a, b) => a + b, 0) / 60 / (mins(R) * 60)).toFixed(0) + '%');
row('how brawls end (top 5)', R => { const o = {}; for (const r of R) for (const [k, v] of Object.entries(r.brawl.ends)) o[k] = (o[k] || 0) + v; const t = Object.values(o).reduce((a, b) => a + b, 0); return Object.entries(o).sort((a, b) => b[1] - a[1]).slice(0, 5).map(([k, v]) => `${k || '(none)'} ${(100 * v / t).toFixed(0)}%`).join(', '); });
row('flight strikes a minute', R => (R.reduce((s, r) => s + r.zips.length, 0) / mins(R)).toFixed(1));
row('longest stretch with no blow, shot or beam, median / worst, s', R => `${med(R.map(r => r.maxPlayGap)).toFixed(1)} / ${Math.max(...R.map(r => r.maxPlayGap)).toFixed(1)}`);
row('wins slot 0', R => R.filter(r => r.winner === 0).length + ' of ' + R.length);
console.log('| | ' + sets.map(s => s.label).join(' | ') + ' |');
console.log('| :--- |' + sets.map(() => ' ---: |').join(''));
for (const r of rows) console.log('| ' + r.join(' | ') + ' |');
