// node cls.js <log...>  Of charged blows let go with a building standing within 15 bh ahead (any depth): how many had one the game could take,
// what ruled out the rest, and how far above the roof the enemy was when height ruled it out (bh).
const fs = require('fs');
let rel = 0, any = 0, elig = 0; const tot = {}, lead = {}, over = [], near = [];
for (const f of process.argv.slice(2)) for (const l of fs.readFileSync(f, 'utf8').replace(/\r\n/g, '\n').split('\n')) {
  if (!l.startsWith('Q cls ')) continue;
  rel++;
  const [, , , s, o] = l.split(' ');
  if (s === '-') continue;
  any++;
  const c = Object.fromEntries(s.split(',').map((x) => [x.split(':')[0], Number(x.split(':')[1])]));
  for (const [k, v] of Object.entries(c)) tot[k] = (tot[k] || 0) + v;
  const ov = o && o !== 'over=-' ? o.slice(5).split(';').map(Number) : [];
  over.push(...ov);
  if (c.eligible) { elig++; continue; }
  if (ov.length) near.push(Math.min(...ov));
  const top = Object.entries(c).sort((a, b) => b[1] - a[1])[0][0];
  lead[top] = (lead[top] || 0) + 1;
}
const show = (o) => Object.entries(o).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v}`).join(', ') || 'none';
const spread = (a) => { if (!a.length) return 'none'; const s = [...a].sort((x, y) => x - y); const n = (lo, hi) => a.filter((v) => v > lo && v <= hi).length; return `n ${a.length}, middle ${s[Math.floor(s.length / 2)]}; up to 1 bh ${n(-99, 1)}, 1 to 3 ${n(1, 3)}, 3 to 6 ${n(3, 6)}, over 6 ${n(6, 999)}`; };
console.log(`charged blows let go: ${rel}; with a building standing within 15 bh ahead: ${any}; of those, with at least one the game could take: ${elig}`);
console.log(`blows with none, by what ruled out most of their buildings: ${show(lead)}`);
console.log(`every building counted, over all releases: ${show(tot)}`);
console.log(`enemy above the roof, bh, every building refused for height: ${spread(over)}`);
console.log(`blows with none, the closest height miss of each (bh above that roof): ${spread(near)}`);
