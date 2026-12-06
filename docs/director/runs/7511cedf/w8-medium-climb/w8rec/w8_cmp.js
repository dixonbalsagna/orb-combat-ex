// node w8_cmp.js <dir> <mode>...: old (w8o) against new (w8n) records, match by match. Same = KO time, ticks, winner, every cue count,
// the brawl block (lengths, ends, blows), attacks and damage by kind all equal. Also the computer's mean light-tap gap is not in the records,
// so the brawl blows a minute stand in for pace.
const fs = require('fs'); const d = process.argv[2];
const key = r => JSON.stringify([r.koAt, r.ticks, r.winner, r.cues, r.brawl, r.attacks, r.dmgByKind]);
for (const m of process.argv.slice(3)) {
  const A = JSON.parse(fs.readFileSync(`${d}/w8o_${m}.json`, 'utf8')), B = JSON.parse(fs.readFileSync(`${d}/w8n_${m}.json`, 'utf8'));
  let same = 0; const rows = [];
  for (let i = 0; i < A.length; i++) {
    const s = key(A[i]) === key(B[i]); if (s) same++;
    const bl = r => Object.values(r.brawl.blows).reduce((a, b) => a + b, 0);
    rows.push(`seed ${A[i].seed}: ${s ? 'same' : 'DIFFERENT'} (KO ${A[i].koAt.toFixed(0)} / ${B[i].koAt.toFixed(0)} s, brawl blows ${bl(A[i])} / ${bl(B[i])}, brawls ${A[i].cues.brawl_start || 0} / ${B[i].cues.brawl_start || 0})`);
  }
  console.log(`== ${m}: ${same} of ${A.length} matches identical`); for (const r of rows) console.log('  ' + r);
}
