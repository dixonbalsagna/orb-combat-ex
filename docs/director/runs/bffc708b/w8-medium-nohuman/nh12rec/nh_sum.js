// node nh_sum.js <scratch>: noHuman 12 against 8. Identity against the scripted players (old = g/w8/w8o_<mode>.json, new = g/nh/nh_<mode>.json),
// then Medium computer-only length over seeds 1-30 (old_cpu_a/b, nh12_cpu_a/b).
const fs = require('fs'); const N = process.argv[2];
const J = f => JSON.parse(fs.readFileSync(f, 'utf8'));
const key = r => JSON.stringify([r.koAt, r.ticks, r.winner, r.cues, r.brawl, r.attacks, r.dmgByKind, r.events]);
for (const m of ['mash', 'rbeam']) {
  const A = J(`${N}/g/w8/w8o_${m}.json`), B = J(`${N}/g/nh/nh12_${m}.json`);
  const same = A.filter((r, i) => key(r) === key(B[i])).length;
  console.log(`${m}: ${same} of ${A.length} matches identical (KO ${A.map(r => r.koAt.toFixed(0)).join(',')} / ${B.map(r => r.koAt.toFixed(0)).join(',')})`);
}
const q = (a, p) => { const s = a.slice().sort((x, y) => x - y); return s[Math.floor(p * (s.length - 1) + 0.5)]; };
const row = (lab, R) => {
  const k = R.map(r => r.koAt), l = R.flatMap(r => r.brawl.lens), mins = k.reduce((a, b) => a + b, 0) / 60;
  const st = R.reduce((s, r) => s + (r.cues.brawl_start || 0), 0);
  return `| ${lab} | ${R.length} | ${q(k, .5).toFixed(0)} | ${q(k, .1).toFixed(0)} | ${q(k, .9).toFixed(0)} | ${(k.reduce((a, b) => a + b, 0) / k.length).toFixed(0)} | ${(l.reduce((a, b) => a + b, 0) / l.length / 60).toFixed(1)} | ${(st / mins).toFixed(2)} | ${R.filter(r => r.timeout).length} |`;
};
console.log('\n| Medium, computer only | matches | median s | p10 s | p90 s | mean s | brawl mean s | brawls a minute | timed out |');
console.log('| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |');
console.log(row('noHuman 8 (now)', [...J(`${N}/g/nh/old_cpu_a.json`), ...J(`${N}/g/nh/old_cpu_b.json`)]));
console.log(row('noHuman 12 (window 8)', [...J(`${N}/g/nh/nh12_cpu_a.json`), ...J(`${N}/g/nh/nh12_cpu_b.json`)]));
