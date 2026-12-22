// node raw.js <diag log> <out file>: one block per send the aimed pick saw, and the stop's story for each held release that should have stopped.
const fs = require('fs');
const L = fs.readFileSync(process.argv[2], 'utf8').replace(/\r\n/g, '\n').split('\n');
const num = (l, k) => { const m = l.match(new RegExp('\\b' + k + '=(-?[0-9.]+)')); return m ? Number(m[1]) : NaN; };
const str = (l, k) => { const m = l.match(new RegExp('\\b' + k + '=(\\S+)')); return m ? m[1] : ''; };
const count = (a) => a.reduce((o, k) => (o[k] = (o[k] || 0) + 1, o), {});
const out = [], stops = [], tot = {}, ah = {}; let noAimed = 0, facingAway = 0, noHouseAhead = 0;
for (const l of L) if (l.startsWith('Q aim ') && num(l, 'way') * num(l, 'facing') <= 0) facingAway++;
let way = '', rel = '', level = '', hold = null, trail = [], stop = null, sends = 0;
for (let i = 0; i < L.length; i++) {
  const l = L[i];
  if (l.startsWith('Q hold ')) { hold = { n: num(l, 'n'), tick: num(l, 'tick') }; trail = []; }
  else if (l.startsWith('Q holdstop ')) { if (hold) trail.push(`${num(l, 'stick')}:${str(l, 'why')}`); }
  else if (l.startsWith('Q way ')) way = `mx=${str(l, 'mx')} my=${str(l, 'my')} rightStick=${str(l, 'rsDir')}`;
  else if (l.startsWith('Q stop ')) stop = l;
  else if (l.startsWith('Q release ')) {
    rel = l;
    if (stop && str(stop, 'mk') === 'true' && str(stop, 'off') === '-' && num(stop, 'a0') <= 45 && Math.abs(num(stop, 'dyc')) <= 0.85 && str(l, 'passed') === 'true')
      stops.push(`hold ${num(l, 'n')}: charge from tick ${hold.tick}, released tick ${num(l, 'tick')}, start angle ${str(stop, 'a0')}, height difference when level ${str(stop, 'dyc')} bh; the stop, each change as simtick:why = ${trail.join(' ') || 'never printed'}`);
  } else if (l.startsWith('Q cue ')) level = str(l, 'level');
  else if (l.startsWith('Q houses ')) {
    if (L.slice(i + 1, i + 6).some((x) => x.startsWith('Q houses ' ) && num(x, 'stick') === num(l, 'stick'))) continue;
    const en = L.slice(i + 1, i + 4).find((x) => x.startsWith('Q enemy ')) || '';
    const arc = L.slice(i + 1, i + 8).find((x) => x.startsWith('Q arc ')) || '';
    const sent = L.slice(i + 1, i + 30).find((x) => x.startsWith('Q send ')) || '';
    const items = l.replace(/^Q houses stick=\d+ n=\d+ ?/, '').split(',').filter(Boolean);
    const why = count(items.map((x) => x.split(':')[1].split('@')[0]));
    for (const [k, v] of Object.entries(why)) tot[k] = (tot[k] || 0) + v;
    sends++;
    const ahead = str(rel, 'ahead') === '-' || !rel ? [] : str(rel, 'ahead').split(',').map((h) => h.split('@')[0]);
    const byId = Object.fromEntries(items.map((x) => [x.split(':')[0], x.split(':')[1].split('@')[0]]));
    const mine = count(ahead.map((h) => byId[h] || 'not-in-its-near-list'));
    if (!ahead.length) noHouseAhead++;
    for (const [k, v] of Object.entries(mine)) ah[k] = (ah[k] || 0) + v;
    out.push(`send ${sends} (sim tick ${num(l, 'stick')}, hold ${rel ? num(rel, 'n') : '?'}): charge level ${level}; enemy state=${str(en, 'state')} phase=${str(en, 'phase')} broken=${str(en, 'broken')} height ${str(en, 'up_bh')} bh`);
    out.push(`  stick on the release tick: ${way}; on the send tick: mx=${str(en, 'mx')} my=${str(en, 'my')}; arc: ${arc ? 'listed=' + str(arc, 'listed') + ' got=' + str(arc, 'got') : 'not flown (no house listed)'}; planner picked ${sent ? sent.match(/chosen=(.*?) all=/)[1] : '?'}`);
    out.push(`  the ${ahead.length} houses I count ahead at release: ${Object.entries(mine).map(([k, v]) => k + ' ' + v).join(', ') || 'none'}`);
    out.push(`  houses near (house:reason@wall from me, bh/enemy's height over its roof, bh): ${items.join(' ')}`);
  }
}
const head = [`Sends where the stick pointed the other way from the blow (no aimed pick at all): ${facingAway}`, `Houses I count ahead (near wall within 15 bh of me, past the enemy), over those ${sends} sends, by why the pick refused them: ${Object.entries(ah).sort((a, b) => b[1] - a[1]).map(([k, v]) => k + ' ' + v).join(', ')}; sends with none ahead: ${noHouseAhead}`, `${sends} sends reached the aimed pick. Refusals, house by house, over all of them: ${Object.entries(tot).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v}`).join(', ')}`, '', 'Fly-bys that should have stopped:', ...stops, '', ...out];
fs.writeFileSync(process.argv[3], head.join('\n') + '\n');
console.log(head.slice(0, 5).join('\n'));
