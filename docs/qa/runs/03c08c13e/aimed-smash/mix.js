// node mix.js <log...>  Per-release table and a summary by aim mode, over one or more mixed staged logs.
const fs = require('fs');
const num = (l, k) => { const m = l.match(new RegExp('\\b' + k + '=(-?[0-9.]+)')); return m ? Number(m[1]) : NaN; };
const str = (l, k) => { const m = l.match(new RegExp('\\b' + k + '=(\\S+)')); return m ? m[1] : ''; };
const count = (a) => a.reduce((o, k) => (o[k] = (o[k] || 0) + 1, o), {});
const show = (o) => Object.entries(o).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v}`).join(', ') || 'none';
const table = [];
const stops = {};
for (const file of process.argv.slice(2)) {
  const lines = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n').split('\n');
  for (const l of lines) if (l.startsWith('Q stop ')) stops[file + ':' + num(l, 'n')] = { mk: str(l, 'mk') === 'true', a0: num(l, 'a0'), dyc: num(l, 'dyc'), off: str(l, 'off') };
  const rel = [], cues = [], sends = [], hits = [], whyb = [];
  for (const l of lines) {
    if (l.startsWith('Q release ')) rel.push({ file: file.split(/[\\/]/).pop(), mode: str(l, 'mode'), tick: num(l, 'tick'), house: num(l, 'house'), houses: str(l, 'houses') === '-' ? [] : str(l, 'houses').split(',').map((h) => Number(h.split('@')[0])), passed: str(l, 'passed') === 'true', gap: num(l, 'gap_bh'), wall: num(l, 'wall_bh'), behind: str(l, 'behind') === 'true', beyond: str(l, 'beyond') === 'true', tier: num(l, 'tier'), stage: num(l, 'stage'), full: str(l, 'full') === 'true' });
    else if (l.startsWith('Q cue ')) cues.push({ tick: num(l, 'tick'), level: num(l, 'level') });
    else if (l.startsWith('Q send ')) sends.push({ tick: num(l, 'tick'), stick: num(l, 'stick'), body: num(l, 'body'), chosen: l.match(/chosen=(.*?) all=/)[1], all: l.split(' all=')[1] });
    else if (l.startsWith('Q hit ')) hits.push({ tick: num(l, 'tick'), body: num(l, 'body'), building: num(l, 'building'), kind: str(l, 'kind') });
    else if (l.startsWith('Q whyb ')) whyb.push({ stick: num(l, 'stick'), b: num(l, 'b'), why: l.split(' ').pop() });
  }
  rel.forEach((r, i) => {
    const end = Math.min(r.tick + 90, i + 1 < rel.length ? rel[i + 1].tick : Infinity);
    const cue = cues.find((c) => c.tick >= r.tick && c.tick <= r.tick + 12);
    r.thrown = !!cue; r.level = cue ? cue.level : -1;
    const s = r.send = sends.find((x) => x.tick >= r.tick && x.tick < end) || null;
    r.offered = !!s && /BUILDING SMASH#/.test(s.all);
    r.offeredHouse = !!s && r.houses.some((h) => s.all.includes(`BUILDING SMASH#${h} `));
    r.planned = !!s && s.chosen === 'BUILDING SMASH';
    r.arrived = false; r.atHouse = ''; r.anyHit = false; r.why = '';
    if (s) {
      const next = sends.find((x) => x.body === s.body && x.tick > s.tick);
      const mine = hits.filter((h) => h.body === s.body && h.tick >= s.tick && h.tick < s.tick + 300 && (!next || h.tick < next.tick));
      r.anyHit = mine.length > 0;
      r.atHouse = mine.filter((h) => r.houses.includes(h.building)).map((h) => h.kind).join('+');
      if (r.planned) { const t = Number(s.all.match(/BUILDING SMASH#(\d+)/)[1]); r.arrived = mine.some((h) => h.building === t); }
      r.why = [...new Set(whyb.filter((w) => w.stick === s.stick && r.houses.includes(w.b)).map((w) => w.why))].sort().join('/');
    }
    const l = lines.find((x) => x.startsWith('Q release ') && num(x, 'tick') === r.tick);
    r.marked = str(l, 'marked') === 'true'; r.up = num(l, 'tgt_up'); r.tst = str(l, 'tgt_state'); r.beyond = str(l, 'beyond') === 'true'; r.wall = num(l, 'wall_bh'); r.ahead = str(l, 'ahead') === '' ? r.houses : (str(l, 'ahead') === '-' ? [] : str(l, 'ahead').split(',').map((h) => Number(h.split('@')[0])));
    r.grounded = r.up <= 1 && r.tst !== 'juggled' && r.tst !== 'launched';
    r.stop = stops[file + ':' + num(l, 'n')] || null;
    table.push(r);
  });
}
for (const r of table) console.log(`${r.file} tick=${r.tick} mode=${r.mode} tier=${r.tier} stage=${r.stage} thrown=${r.thrown} level=${r.level} side=${r.behind ? 'behind' : 'house-side'} beyond=${r.beyond} houses=${r.houses.join(',') || '-'} sent=${r.send ? r.send.chosen : '-'} offered=${r.offered} planned=${r.planned} arrived=${r.arrived} at_house=${r.atHouse || '-'} why=${r.why || '-'} text=${r.send ? r.send.all : '-'}`);
console.log('==== SUMMARY (thrown, with a house within 15 bh the way pushed, last flash)');
for (const tier of [...new Set(table.map((r) => r.tier))].sort()) for (const m of ['held', 'still', 'late', 'rs']) {
  const all = table.filter((r) => r.mode === m && r.tier === tier && r.thrown && r.full);
  const set = all.filter((r) => r.houses.length);
  if (!all.length) continue;
  const sent = set.filter((r) => r.send);
  console.log(`tier ${tier} ${m}: thrown ${all.length}, flew past the enemy during the hold ${set.filter((r) => r.passed).length}, levels ${show(count(set.map((r) => 'L' + r.level)))}, sent ${sent.length}, smash offered ${sent.filter((r) => r.offered).length} (at that house ${sent.filter((r) => r.offeredHouse).length}), planned ${sent.filter((r) => r.planned).length} (on a house within 15 bh ahead ${sent.filter((r) => r.planned && r.houses.includes(Number(r.send.all.match(/BUILDING SMASH#(\d+)/)[1]))).length}), arrived ${sent.filter((r) => r.arrived).length}, body hit that house ${sent.filter((r) => r.atHouse).length}, hit any building ${sent.filter((r) => r.anyHit).length}`);
  console.log(`   picked: ${show(count(sent.map((r) => r.send.chosen)))} | at the house: ${show(count(sent.filter((r) => r.atHouse).map((r) => r.atHouse)))} | the house's plan: ${show(count(sent.filter((r) => !r.planned).map((r) => r.why || 'not read')))}`);
}

console.log('\n==== MARKED ENEMY AND MISSES (stick held at the house)');
{
  const held = table.filter((r) => r.mode === 'held' && r.thrown && r.full);
  const ground = held.filter((r) => r.marked && r.grounded);
  console.log(`held releases ${held.length}; marked enemy on the ground ${ground.length}, of those passed ${ground.filter((r) => r.passed).length}; marked enemy flying ${held.filter((r) => r.marked && !r.grounded).length}, of those passed ${held.filter((r) => r.marked && !r.grounded && r.passed).length}; no marked enemy ${held.filter((r) => !r.marked).length}`);
  for (const r of held) if (r.send) r.offeredAhead = r.ahead.some((h) => r.send.all.includes(`BUILDING SMASH#${h} `));
  const q = held.filter((r) => r.send && r.ahead.length);
  console.log(`blow landed with a qualifying house ahead ${q.length}; smash offered at a house ahead ${q.filter((r) => r.offeredAhead).length}; planned ${q.filter((r) => r.planned).length}; arrived ${q.filter((r) => r.arrived).length}`);
  for (const r of q.filter((r) => !r.offeredAhead)) console.log(`  miss tick=${r.tick} houses=${r.ahead.join(',')} picked=${r.send.chosen} why=${r.why || 'not-listed'}`);
}

{
  const held = table.filter((r) => r.mode === 'held' && r.thrown && r.full && r.stop);
  if (held.length) {
    const cls = (s) => (!s.mk || s.off !== '-') ? (!s.mk ? 'not marked' : s.off) : (s.a0 <= 45 && (s.dyc > 98 || Math.abs(s.dyc) <= 0.85)) ? 'should stop' : 'by design (too far above or below)';
    console.log('\n==== STOP SPLIT (stick held at the house; should stop: marked, not sent flying, within 45 degrees at the start and level enough to reach)');
    for (const k of [...new Set(held.map((r) => cls(r.stop)))].sort()) console.log(`${k}: releases ${held.filter((r) => cls(r.stop) === k).length}, flown past ${held.filter((r) => cls(r.stop) === k && r.passed).length}`);
  }
}
