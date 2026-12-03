// The spell-fade rows of the W4 combined read (Game Design, wave1-balance-read.md section 7 item 1): reads the "split" ledgers
// Simulation's probe adds to each WAVE line.   node fade.js <folder of b<block>_<level>_<off|on>_<default|swap>_<k>.out>
const fs = require('fs'), path = require('path');
const dir = process.argv[2];
const cells = {};
for (const f of fs.readdirSync(dir).sort()) {
  const m = /^b\d+_(easy|medium|hard)_(off|on)_(default|swap)_\d+\.out$/.exec(f);
  if (!m) continue;
  const c = cells[`${m[1]} ${m[2]}`] || (cells[`${m[1]} ${m[2]}`] = []);
  for (const l of fs.readFileSync(path.join(dir, f), 'utf8').split('\n')) {
    if (!l.startsWith('WAVE ')) continue;
    const r = JSON.parse(l.slice(5));
    if (r.walled) continue;
    if (!r.split) throw new Error(`${f}: no "split" ledgers (run wave_probe.gd, not wave_read.gd)`);
    c.push({ ...r.split, seed: r.seed, arm: r.arm });
  }
}
if (!Object.keys(cells).length) throw new Error('no run files in ' + dir);
const mean = (a, f) => a.reduce((s, x) => s + f(x), 0) / Math.max(1, a.length);
const two = (v) => v[0] + v[1];
console.log('| Cell | matches | flee spell on, s a match | wear faded inside flee spells, a match (0 wanted, on) | matches with any | wear faded while apart, a match |');
console.log('| :--- | ---: | ---: | ---: | ---: | ---: |');
for (const [k, c] of Object.entries(cells)) {
  console.log(`| ${k} | ${c.length} | ${mean(c, (x) => x.spellT).toFixed(1)} | ${mean(c, (x) => two(x.fadeSpell)).toFixed(0)} | ${c.filter((x) => two(x.fadeSpell) > 0).length} | ${mean(c, (x) => (x.fadeB[0].apart || 0) + (x.fadeB[1].apart || 0)).toFixed(0)} |`);
}
console.log('\nMatches with fade inside a spell, on arm (each is traced: a Rally\'s mend of a broken region also lowers wear and is not fade):');
for (const [k, c] of Object.entries(cells)) {
  if (!k.endsWith(' on')) continue;
  for (const x of c) if (two(x.fadeSpell) > 0) console.log(`- ${k}: seed ${x.seed}, ${x.arm}, ${two(x.fadeSpell).toFixed(0)}`);
}
