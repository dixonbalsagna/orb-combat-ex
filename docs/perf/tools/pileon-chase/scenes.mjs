#!/usr/bin/env node
// Reads run-scenes.mjs's CSVs and gives, for each variant and scene, the whole frame's median, p95, p99 and worst (ms) over: all frames, frames while the ring swings, busy-wave frames
// (the top quarter of the run's live bodies), the 30 frames from each roof contact and the 30 frames from each house coming down. Repetitions of a scene are pooled. Only runs the
// run log marks VALID are read.   node scenes.mjs <folder of run-scenes.mjs>
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2];
const log = existsSync(join(dir, 'runs.txt')) ? readFileSync(join(dir, 'runs.txt'), 'utf8').split('\n') : [];
const lastLine = (id) => log.filter((l) => l.startsWith(id + ':')).pop() || '';
const files = readdirSync(dir).filter((f) => f.endsWith('.csv')).sort();
const load = (f) => {
  const lines = readFileSync(join(dir, f), 'utf8').trim().split('\n');
  const head = lines[0].split(',');
  return lines.slice(1).map((l) => { const v = l.split(',').map(Number); return Object.fromEntries(head.map((h, i) => [h, v[i]])); });
};
const q = (s, p) => s[Math.min(s.length - 1, Math.floor(s.length * p))];
const stat = (xs) => {
  if (!xs.length) return 'no frames';
  const s = xs.slice().sort((a, b) => a - b);
  const f = (v) => (v / 1000).toFixed(2);
  return `median ${f(q(s, 0.5))}  p95 ${f(q(s, 0.95))}  p99 ${f(q(s, 0.99))}  worst ${f(s[s.length - 1])}  (${xs.length} frames)`;
};
const groups = {};   // 'variant scene' -> [rows per run]
for (const f of files) {
  const id = f.replace(/\.csv$/, '');
  if (!lastLine(id).endsWith('VALID') || lastLine(id).includes('INVALID')) { console.log(`skipped ${id}: ${lastLine(id) || 'not in the log'}`); continue; }
  const [variant, ...rest] = id.split('-');
  const scene = rest.slice(0, 2).join('-');
  (groups[`${variant} ${scene}`] ||= []).push(load(f));
}
const windows = (rows, key) => { const keep = new Set(); let n = 0; rows.forEach((r, i) => { if (r[key] > 0) { n++; for (let k = i; k < Math.min(rows.length, i + 30); k++) keep.add(k); } }); return { keep, n }; };
const PARTS = ['t_sim', 't_vfx', 't_drained', 'f_view', 'g_fill', 'v_fighters', 'v_planet', 'f_hud_audio'];
for (const key of Object.keys(groups).sort((a, b) => a.split(' ')[1].localeCompare(b.split(' ')[1]) || a.localeCompare(b))) {
  const runs = groups[key];
  console.log(`\n=== ${key}: ${runs.length} valid run(s), ${runs.reduce((a, r) => a + r.length, 0)} frames`);
  const pick = (fn) => runs.flatMap((rows) => fn(rows));
  const row = (label, xs) => console.log(`  ${label.padEnd(34)} ${stat(xs)}`);
  row('every frame', pick((rows) => rows.map((r) => r.f_all)));
  row('ring swinging', pick((rows) => rows.filter((r) => r.swing).map((r) => r.f_all)));
  row('busy wave (top quarter of bodies)', pick((rows) => { const al = rows.map((r) => r.alive).sort((a, b) => a - b); const t = q(al, 0.75); return rows.filter((r) => r.alive >= t && t > 0).map((r) => r.f_all); }));
  for (const [label, k] of [['30 frames from a roof contact', 'roofs'], ['30 frames from a house down', 'falls']]) {
    let n = 0;
    const xs = pick((rows) => { const w = windows(rows, k); n += w.n; return rows.filter((_, i) => w.keep.has(i)).map((r) => r.f_all); });
    row(`${label} (${n} events)`, xs);
  }
  const all = runs.flat();
  const swings = all.filter((r) => r.swing).length;
  console.log(`  ring swinging on ${(100 * swings / all.length).toFixed(1)}% of frames; over 16.7 ms on ${(100 * all.filter((r) => r.f_all > 16700).length / all.length).toFixed(2)}%; mean sim step ${(all.reduce((a, r) => a + r.t_sim, 0) / all.length / 1000).toFixed(2)} ms, mean VFX events ${(all.reduce((a, r) => a + r.t_vfx, 0) / all.length / 1000).toFixed(2)} ms`);
  const mall = (k) => all.reduce((a, r) => a + r[k], 0) / all.length / 1000;
  console.log("  mean ms a frame, all frames: " + [...PARTS, "v_tiles", "g_profile", "g_keepoff", "v_vfxlayer"].map((p) => `${p} ${mall(p).toFixed(2)}`).join("  ") + `;  bodies alive ${(all.reduce((a, r) => a + r.alive, 0) / all.length).toFixed(2)}; profile over 1 ms on ${(100 * all.filter((r) => r.g_profile > 1000).length / all.length).toFixed(1)}% of frames`);
  // what the frames after a roof contact are made of, against the run as a whole
  const wr = runs.flatMap((rows) => { const w = windows(rows, 'roofs'); return rows.filter((_, i) => w.keep.has(i)); });
  if (wr.length) {
    const mean = (set, k) => set.reduce((a, r) => a + r[k], 0) / set.length;
    console.log('  roof windows, mean ms a frame (windows vs all): ' + PARTS.map((p) => `${p} ${(mean(wr, p) / 1000).toFixed(2)}/${(mean(all, p) / 1000).toFixed(2)}`).join('  '));
    const worst = wr.slice().sort((a, b) => b.f_all - a.f_all)[0];
    console.log(`  worst roof-window frame ${(worst.f_all / 1000).toFixed(2)} ms: ` + PARTS.map((p) => `${p} ${(worst[p] / 1000).toFixed(2)}`).join('  '));
  }
}

// --compare A0,A1 : one line a scene, the share of frames over 16.7 ms, p95 and p99 of the two variants side by side
const cmp = process.argv.indexOf("--compare");
if (cmp > 0) {
  const names = process.argv[cmp + 1].split(",");
  console.log("\n=== compare " + names.join(" against "));
  const scenes = [...new Set(Object.keys(groups).map((k) => k.split(" ")[1]))].sort();
  for (const sc of scenes) {
    const cells = names.map((v) => { const runs = groups[v + " " + sc]; if (!runs) return "no runs"; const all = runs.flat(); const s2 = all.map((r) => r.f_all).sort((a, b) => a - b); const f = (x) => (x / 1000).toFixed(2); return `over 16.7 ${(100 * all.filter((r) => r.f_all > 16700).length / all.length).toFixed(2)}%  median ${f(q(s2, 0.5))}  p95 ${f(q(s2, 0.95))}  p99 ${f(q(s2, 0.99))}`; });
    console.log(sc.padEnd(10) + cells.map((c, i) => names[i] + ": " + c).join("   |   "));
  }
}
