// Reads a NATIVE clip (a folder of PNGs, one a tick, from `flash_worst.gd --capture=`) the way the web nightly reads a clip, and sets it beside the nightly's recorded value (ADR 0016's spike, step a).
//   node tools/flash/native-read.mjs <clip dir> [--clip clash-normal] [--out reading.json]
// Two readings, as the nightly does at one size: full scale and the analyser's default for the width; the worst counts (tools/flash/readings.mjs). With --clip it prints the nightly's recorded four figures
// (tools/flash/nightly-baseline.json) and whether the native reading equals or beats each. It counts for no gate: a native reading replaces the web one only by Legal's row (docs/tools/browser-retirement-plan.md, section 4).
// Exit 0 read (whatever it read), 2 could not be read.
import { spawnSync } from 'node:child_process';
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { createRequire } from 'node:module';
import { defaultScale, numbers } from './readings.mjs';

const here = import.meta.dirname;
const W = createRequire(import.meta.url)('./wcag.js');
const argv = process.argv.slice(2);
const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
const dir = argv.find((a, i) => !a.startsWith('--') && (i === 0 || !argv[i - 1].startsWith('--')));
if (!dir) { console.error('usage: node tools/flash/native-read.mjs <clip dir> [--clip clash-normal] [--out reading.json]'); process.exit(2); }
const pngs = readdirSync(resolve(dir)).filter((f) => /\.png$/i.test(f));
if (!pngs.length) { console.error(`native-read: no PNG in ${dir}`); process.exit(2); }
const first = W.decodePng(readFileSync(join(resolve(dir), pngs.sort()[0])));
const scales = [...new Set([1, defaultScale(first.w)])];
const readings = [];
for (const scale of scales) {
  const out = join(resolve(dir), `..`, `native-read-${scale}.json`);
  const r = spawnSync(process.execPath, [join(here, 'analyse-frames.js'), resolve(dir), '--fps', '60', '--scale', String(scale), '--json', out], { encoding: 'utf8' });
  let rep;
  try { rep = JSON.parse(readFileSync(out, 'utf8')); } catch { console.error(`native-read: the analyser gave no reading at scale ${scale}: ${(r.stderr || r.stdout).slice(0, 300)}`); process.exit(2); }
  readings.push({ size: `${first.w}x${first.h}`, scale, frames: rep[0].result.frames, ...numbers(rep[0].result) });
}
const worst = { primary: 0, red: 0, area15: 0, twoSec: 0 };
for (const k of Object.keys(worst)) worst[k] = Math.max(...readings.map((x) => x[k] ?? 0));
console.log(`native reading of ${dir} (${readings[0].frames} frames at ${readings[0].size})`);
for (const x of readings) console.log(`  scale ${x.scale}: primary ${x.primary}, red ${x.red}, area-15% ${x.area15}, two-second ${x.twoSec}`);
console.log(`  worst:    primary ${worst.primary}, red ${worst.red}, area-15% ${worst.area15}, two-second ${worst.twoSec}`);
let rec = null;
if (opt('--clip')) {
  const base = JSON.parse(readFileSync(join(here, 'nightly-baseline.json'), 'utf8'));
  rec = (base.clips || {})[opt('--clip')] || null;
  if (rec) {
    console.log(`  the web nightly's recorded value for ${opt('--clip')}: primary ${rec.primary}, red ${rec.red}, area-15% ${rec.area15}, two-second ${rec.twoSec}`);
    for (const k of Object.keys(worst)) console.log(`    ${k}: native ${worst[k]} vs web ${rec[k]}: ${worst[k] <= rec[k] ? 'equal or better' : 'WORSE than the web reading'}`);
  } else console.log(`  no recorded value for ${opt('--clip')} in nightly-baseline.json`);
}
if (opt('--out')) writeFileSync(opt('--out'), JSON.stringify({ clip: opt('--clip') || null, readings, worst, recorded: rec }, null, 2) + '\n');
