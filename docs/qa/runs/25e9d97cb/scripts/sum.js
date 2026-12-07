// node sum.js <label>=<wave out folder> ... : the window 8 read's rows, by label, level and arm (96 a cell). Folders without the w8 probe give the length and places rows only.
const fs = require('fs'), path = require('path');
const q = (a, p) => { const b = [...a].sort((x, y) => x - y); return b.length ? b[Math.min(b.length - 1, Math.floor(p * b.length))] : NaN; };
const md = a => { const b = [...a].sort((x, y) => x - y), n = b.length; return n ? (n % 2 ? b[(n - 1) / 2] : (b[n / 2 - 1] + b[n / 2]) / 2) : NaN; };
const mean = a => a.reduce((s, v) => s + v, 0) / (a.length || 1);
const f0 = v => (Number.isFinite(v) ? v.toFixed(0) : '-');
const f1 = v => (Number.isFinite(v) ? v.toFixed(1) : '-');
const cells = {};
for (const arg of process.argv.slice(2)) {
  const [label, dir] = arg.split('=');
  for (const name of fs.readdirSync(dir).sort()) {
    const m = /^b\d_(easy|medium|hard)_(off|on)_(default|swap)_\d+\.out$/.exec(name);
    if (!m) continue;
    for (const l of fs.readFileSync(path.join(dir, name), 'utf8').split('\n')) {
      if (!l.startsWith('WAVE ')) continue;
      const r = JSON.parse(l.slice(5));
      const k = `${m[1]} ${m[2]} ${label}`;
      (cells[k] || (cells[k] = [])).push(r);
    }
  }
}
const keys = Object.keys(cells).sort((a, b) => b.split(' ')[0].localeCompare(a.split(' ')[0]) || a.localeCompare(b));
const out = [];
out.push('## Length (s)', '| Cell | n | walled / time cap | mean | median | p10 | p90 | min | max |', '| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |');
for (const k of keys) {
  const all = cells[k], ms = all.filter(m => !m.walled), T = ms.map(m => m.T);
  out.push(`| ${k} | ${all.length} | ${all.filter(m => m.walled).length} / ${ms.filter(m => m.timeCap).length} | ${f0(mean(T))} | ${f0(q(T, 0.5))} | ${f0(q(T, 0.1))} | ${f0(q(T, 0.9))} | ${f0(Math.min(...T))} | ${f0(Math.max(...T))} |`);
}
out.push('', '## Places bar (hardest-hit settlement at tiers 1 and 2; over 30% in at most 10% of matches, none over 50%)', '| Cell | over 30% | over 50% | highest % | median % |', '| :--- | ---: | ---: | ---: | ---: |');
for (const k of keys) {
  const v = cells[k].filter(m => !m.walled && m.placesLow).map(m => 100 * m.placesLow.worst[1]);
  if (!v.length) continue;
  const o = v.filter(x => x > 30).length;
  out.push(`| ${k} | ${o} of ${v.length} (${f1(100 * o / v.length)}%) | ${v.filter(x => x > 50).length} | ${f1(Math.max(...v))} | ${f1(md(v))} |`);
}
out.push('', '## In town and by buildings (share of the time before the KO; d0, t1, fall1 medians)', '| Cell | by a standing building % | by a settlement % | start to nearest building, units | first by a building, s | first fall, s | matches never by one | matches with no fall |', '| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |');
for (const k of keys) {
  const ms = cells[k].filter(m => !m.walled && m.w8);
  if (!ms.length) continue;
  const n = ms.reduce((s, m) => s + m.w8.n, 0);
  out.push(`| ${k} | ${f1(100 * ms.reduce((s, m) => s + m.w8.near, 0) / n)} | ${f1(100 * ms.reduce((s, m) => s + m.w8.town, 0) / n)} | ${f0(md(ms.map(m => m.w8.d0)))} | ${f0(md(ms.filter(m => m.w8.t1 >= 0).map(m => m.w8.t1)))} | ${f0(md(ms.filter(m => m.w8.fall1 >= 0).map(m => m.w8.fall1)))} | ${ms.filter(m => m.w8.t1 < 0).length} | ${ms.filter(m => m.w8.fall1 < 0).length} |`);
}
out.push('', '## Destruction (a match, means)', '| Cell | buildings fallen | at tiers 1+2 | at tier 3 | at tier 4 | bodies into buildings | matches reaching tier 4 % | launches |', '| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |');
for (const k of keys) {
  const ms = cells[k].filter(m => !m.walled);
  const t = i => mean(ms.map(m => (m.fallsByTier || {})[i] || 0));
  out.push(`| ${k} | ${f1(mean(ms.map(m => m.falls)))} | ${f1(t(1) + t(2))} | ${f1(t(3))} | ${f1(t(4))} | ${f1(mean(ms.map(m => m.buildingHits)))} | ${f1(100 * ms.filter(m => Math.max(...m.tier) >= 4).length / ms.length)} | ${f1(mean(ms.map(m => m.launches[0] + m.launches[1])))} |`);
}
out.push('', '## Stalls and loops (s)', '| Cell | longest no-damage stretch: median / max | matches with one over 30 s | longest out of control (launched, down, dropped): median / max | such stretches over 8 s | longest unbroken launched: median / max | launched stretches over 4 s a match |', '| :--- | :--- | ---: | :--- | ---: | :--- | ---: |');
for (const k of keys) {
  const ms = cells[k].filter(m => !m.walled && m.w8);
  if (!ms.length) continue;
  const nd = ms.map(m => m.w8.nodmg), bm = ms.map(m => Math.max(...m.w8.busyMax)), lm = ms.map(m => Math.max(...m.w8.lauMax));
  out.push(`| ${k} | ${f1(md(nd))} / ${f1(Math.max(...nd))} | ${nd.filter(x => x > 30).length} | ${f1(md(bm))} / ${f1(Math.max(...bm))} | ${ms.reduce((s, m) => s + m.w8.busy8[0] + m.w8.busy8[1], 0)} | ${f1(md(lm))} / ${f1(Math.max(...lm))} | ${f1(mean(ms.map(m => m.w8.lau4[0] + m.w8.lau4[1])))} |`);
}
console.log(out.join('\n'));
