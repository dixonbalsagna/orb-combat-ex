#!/usr/bin/env node
// Reads crash-bench.mjs's folder (Performance and Platform, 2026-12-21): a row a run, then the worst frames of the "on" runs with what was in them. Headless: f_all is the CPU's
// frame. The k_* pieces nest (k_walls holds sends' meetings, k_jugwalls the juggle's), so they are not added up. A run that runs.txt marks INVALID is marked here too.
//   node crash-read.mjs <folder> [--from-tick 600] [--worst 8]
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

const argv = process.argv.slice(2);
const root = argv[0];
const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? Number(argv[i + 1]) : d; };
const FROM = opt('--from-tick', 600), WORST = opt('--worst', 8);
if (!root || !existsSync(root)) { console.error('usage: crash-read.mjs <folder>'); process.exit(2); }

const pct = (a, p) => (a.length ? a[Math.min(a.length - 1, Math.floor((p / 100) * a.length))] : 0);
const ms = (us) => (us / 1000).toFixed(1);
const PIECES = ['f_all', 't_sim', 'f_view', 'v_planet', 'v_tiles', 't_vfx', 'k_clear', 'k_walls', 'k_contact', 'k_jugwalls', 'k_flymeet', 'k_meet', 'k_fall', 'k_heap', 'k_packout', 'k_trap', 'k_vfxbld', 'k_audbld', 'k_planev'];

for (const scene of readdirSync(root).filter((d) => statSync(join(root, d)).isDirectory())) {
  const dir = join(root, scene);
  const bad = existsSync(join(dir, 'runs.txt')) ? readFileSync(join(dir, 'runs.txt'), 'utf8').split('\n').filter((l) => l.includes('INVALID')).map((l) => l.split(':')[0]) : [];
  console.log(`\n== ${scene}`);
  console.log('run                          frames  f_all p50/p95/p99/max ms     >16.7 >33 >50  t_sim p99/max  less fill p50/p95/p99  meets (thr/emb/bnc/gl/stop)  falls  sent  lost');
  const worst = [], asks = [], breaks = [];
  for (const file of readdirSync(dir).filter((f) => f.endsWith('.csv')).sort()) {
    const [head, ...lines] = readFileSync(join(dir, file), 'utf8').trim().split('\n');
    const keys = head.split(',');
    const rows = lines.map((l) => { const v = l.split(','); return Object.fromEntries(keys.map((k, i) => [k, Number(v[i])])); }).filter((r) => r.tick >= FROM);
    if (!rows.length) { console.log(`${file}: no frames after tick ${FROM}`); continue; }
    const col = (k) => rows.map((r) => r[k] || 0).sort((a, b) => a - b);
    const sum = (k) => rows.reduce((s, r) => s + (r[k] || 0), 0);
    const all = col('f_all'), sim = col('t_sim');
    const bare = rows.map((r) => r.f_all - (r.g_fill || 0)).sort((a, b) => a - b);   // less the ground's tile fill, which takes what room it finds and differs from run to run
    const over = (x) => all.filter((v) => v > x * 1000).length;
    const name = file.replace(/\.csv$/, '');
    console.log(`${(name + (bad.includes(name) ? ' INVALID' : '')).padEnd(28)} ${String(rows.length).padStart(6)}  ${[50, 95, 99].map((p) => ms(pct(all, p))).join(' / ')} / ${ms(all.at(-1))}`.padEnd(70)
      + ` ${String(over(16.7)).padStart(5)} ${String(over(33)).padStart(3)} ${String(over(50)).padStart(3)}  ${ms(pct(sim, 99))} / ${ms(sim.at(-1))}`.padEnd(36)
      + `  ${[50, 95, 99].map((p) => ms(pct(bare, p))).join(' / ')}`.padEnd(20)
      + `  ${sum('k_meet_n')} (${['k_through', 'k_embed', 'k_bounce', 'k_glance', 'k_stop'].map(sum).join('/')})  ${sum('k_fall_n')}  ${sum('k_volley_n')}  ${sum('falls')}`);
    if (name.startsWith('on-')) for (const r of rows) worst.push({ name, r });
    // a frame in which a building broke, and the worst of it and the five after (the view's refresh and the ground's re-bake can land later)
    const hit = [];
    for (let i = 0; i < rows.length; i++) {
      const r = rows[i];
      if (!(r.k_fall_n > 0 || r.k_through > 0 || r.falls > 0)) continue;
      hit.push(Math.max(...rows.slice(i, i + 6).map((x) => x.f_all)));
      i += 5;
    }
    if (hit.length) breaks.push({ name, n: hit.length, p50: pct(all, 50), hit: hit.sort((a, b) => a - b) });
    for (const r of rows) if (r.k_clear_n > 0 && r.k_apart !== undefined) asks.push({ name, r });
  }
  worst.sort((a, b) => b.r.f_all - a.r.f_all);
  if (breaks.length) console.log('\nwhere a building breaks (the worst of that frame and the five after; against the run\'s median frame):');
  for (const b of breaks) console.log(`  ${b.name.padEnd(28)} ${b.n} breaks, p50 ${ms(pct(b.hit, 50))}, worst ${ms(b.hit.at(-1))}; run median ${ms(b.p50)}; over 16.7 ms: ${b.hit.filter((v) => v > 16700).length}, over 33: ${b.hit.filter((v) => v > 33000).length}`);
  if (asks.length) {
    const BANDS = [500, 2000, 5000, 10000, 20000, Infinity];
    const causes = ['other', 'launch', 'chase', 'form', 'brawl', 'small'];
    console.log(`\nswings asked with the walls on: ${asks.length}; by the farthest body's distance from the pivot:`);
    let lo = 0;
    for (const hi of BANDS) {
      const in_ = asks.filter(({ r }) => r.k_apart >= lo && r.k_apart < hi);
      if (in_.length) {
        const t = in_.map(({ r }) => r.k_clear).sort((a, b) => a - b);
        console.log(`  ${String(lo).padStart(6)} to ${hi === Infinity ? 'more' : hi}: ${in_.length} asks (${causes.map((c, i) => [c, in_.filter(({ r }) => r.k_cause === i).length]).filter(([, n]) => n).map(([c, n]) => `${c} ${n}`).join(', ')}), search ms median ${ms(pct(t, 50))}, worst ${ms(t.at(-1))}`);
      }
      lo = hi;
    }
  }
  if (worst.length) console.log(`\nworst ${WORST} frames with it on (ms; pieces of 0.3 ms and more):`);
  for (const { name, r } of worst.slice(0, WORST)) {
    const parts = PIECES.filter((k) => (r[k] || 0) >= 300).map((k) => `${k} ${ms(r[k])}${r[`${k}_n`] > 1 ? ` x${r[`${k}_n`]}` : ''}`);
    console.log(`  ${name} tick ${r.tick}: ${parts.join(', ')}${r.k_meet_n ? `; meets ${r.k_meet_n}` : ''}${r.k_fall_n ? `, falls ${r.k_fall_n}` : ''}${r.swing ? ', swinging' : ''}`);
  }
}
