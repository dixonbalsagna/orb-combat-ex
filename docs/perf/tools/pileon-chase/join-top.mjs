// the frames that cost most in a join run, from the scene's CSV and its notes file: node join-top.mjs <csv> [how many]
import fs from 'node:fs';
const [p, n = 8] = process.argv.slice(2);
const l = fs.readFileSync(p, 'utf8').trim().split('\n'); const h = l[0].split(',');
const rows = l.slice(1).map((x) => { const v = x.split(',').map(Number); return Object.fromEntries(h.map((k, i) => [k, v[i]])); });
const nf = fs.existsSync(p + '.notes.txt') ? fs.readFileSync(p + '.notes.txt', 'utf8').split('\n') : [];
const jf = Number((nf[0] || '').split(' ')[1]);
console.log(`${p.split('/').pop()}: ${rows.length} frames, join at frame ${jf}`);
for (const r of rows.slice().sort((a, b) => b.f_all - a.f_all).slice(0, Number(n))) {
  console.log(`  frame ${r.frame} (+${r.frame - jf} from join) tick ${r.tick} f_all ${(r.f_all / 1000).toFixed(1)} ms | pre ${(r.f_pre / 1000).toFixed(1)} adv ${(r.f_advance / 1000).toFixed(1)} (sim ${(r.t_sim / 1000).toFixed(1)} drained ${(r.t_drained / 1000).toFixed(1)} vfx ${(r.t_vfx / 1000).toFixed(1)}) view ${(r.f_view / 1000).toFixed(1)} hud ${(r.f_hud_audio / 1000).toFixed(1)} | wall ${(r.wall_us / 1000).toFixed(0)}`);
}
