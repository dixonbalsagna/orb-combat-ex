// Reads a NATIVE clip (a folder of PNGs, one a tick, from `flash_worst.gd --capture=` taken through the guarded window launcher) the way the web nightly reads a clip, and sets it beside the nightly's
// recorded value (ADR 0016, step a). Under Legal's RL-469 a reading through the hidden window counts for G4, per tier, only on these conditions, which this tool holds:
//   (a) the guard's printed proof is saved WITH the reading, and a reading without it is VOID: no proof file, a proof that did not hold, a run that did not finish (it ended because the machine got busy,
//       a program went full screen, or the guard could not prove the window stayed off every screen) is no reading at all (exit 2, "VOID");
//   (c) the frames stay on Orb's PC and are DELETED after the analyser (never in run files, uploads or the repo); only the numbers and the proof are kept (--keep-frames keeps them and the reading then
//       counts for nothing: countsForG4 false);
//   (d) the record names the tier, the renderer and the adapter.
//   node tools/flash/native-read.mjs <clip dir> --proof <window-proof.json> [--clip clash-normal] [--out reading.json] [--delete-frames (needed for a reading that counts)]
//   node tools/flash/native-read.mjs <clip dir> --unproven [...]      a reading that counts for nothing (the runner spike's virtual display): no proof asked, the record says countsForG4 false
// Two readings, as the nightly does at one size: full scale and the analyser's default for the width; the worst counts (tools/flash/readings.mjs). With --clip it prints the nightly's recorded four
// figures (tools/flash/nightly-baseline.json). It counts for no gate until Legal's row says so for this tier; the web reading stays the one that counts today.
// Exit 0 read (whatever it read), 2 void or could not be read.
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { createRequire } from 'node:module';
import { defaultScale, numbers } from './readings.mjs';

const here = import.meta.dirname;
const norm = (p) => resolve(String(p)).replace(/\\/g, '/').toLowerCase();

/** Why a proof makes a reading void, as a list of plain sentences ([] when it holds). Pure. `dir` is the frames folder the reading would read; the capture the proof's run was told to make is `dir`'s parent. */
export function proofVoid(proof, dir) {
  const v = [];
  if (!proof || typeof proof !== 'object') return ['there is no proof file: a reading without the guard\'s printed proof is void'];
  if (!Array.isArray(proof.printed) || !proof.printed.length) v.push('the proof does not carry the guard\'s printed lines (it is not a proof this tool takes)');
  const r = proof.result;
  if (!r) v.push('the proof holds no result of the run');
  else {
    if (r.reason !== 'exited') v.push(`the run ended as "${r.reason}", not by finishing${['gpu-busy', 'foreground-fullscreen'].includes(r.reason) ? ' (the machine got busy: no reading)' : ''}${['visible-window', 'took-focus', 'cannot-prove-focus'].includes(r.reason) ? ' (the guard could not prove the window stayed off every screen)' : ''}`);
    else if (r.exitCode !== 0) v.push(`the program exited ${r.exitCode}`);
  }
  if (!proof.verdict || proof.verdict.pass !== true) v.push('the proof did not hold (its own verdict is not "pass")');
  if (proof.noReading === true) v.push('the guard marked the run "no reading"');
  const rec = proof.record || {};
  if (!/^(low|high)$/.test(String(rec.tier || ''))) v.push('the proof names no tier (low or high): a reading counts per tier');
  if (!rec.renderer || !rec.renderer.method || !rec.renderer.driver) v.push('the proof names no renderer');
  if (!rec.adapter) v.push('the proof names no adapter (the program\'s log did not say which graphics device it used)');
  const cap = (proof.args || []).find((a) => String(a).startsWith('--capture='));
  if (!cap) v.push('the proof\'s run was not a capture run (no --capture)');
  else if (dir && norm(String(cap).slice(10)) !== norm(resolve(dir, '..'))) v.push(`the proof is of a run that captured to ${String(cap).slice(10)}, not to the folder these frames are in`);
  return v;
}

/** The reading's record: what is kept (numbers and the proof; never a frame). Pure. */
export function recordOf({ clip, readings, worst, recorded, proof, keptFrames }) {
  const rec = proof ? proof.record : {};
  return { clip: clip || null, tier: rec.tier || null, renderer: rec.renderer || null, adapter: rec.adapter || null, readings, worst, recorded, proof: proof || null, framesDeleted: !keptFrames, countsForG4: !!proof && !keptFrames };
}

function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const dir = argv.find((a, i) => !a.startsWith('--') && (i === 0 || !['--proof', '--clip', '--out'].includes(argv[i - 1])));
  if (!dir) { console.error('usage: node tools/flash/native-read.mjs <clip dir> --proof <window-proof.json> [--clip clash-normal] [--out reading.json] [--delete-frames (needed for a reading that counts)] | --unproven (counts for nothing)'); return 2; }
  let proof = null;
  if (opt('--proof') && existsSync(opt('--proof'))) { try { proof = JSON.parse(readFileSync(opt('--proof'), 'utf8')); } catch { proof = null; } }
  const unproven = argv.includes('--unproven');   // a reading that counts for NOTHING (a runner's virtual display, a trial): no proof is asked, and the record says so
  if (unproven) proof = null;
  const voids = unproven ? [] : proofVoid(proof, dir);
  if (voids.length) { for (const x of voids) console.error(`native-read: VOID: ${x}`); console.error('native-read: no reading was made (Legal RL-469 (a)); the frames were left where they are'); return 2; }

  const W = createRequire(import.meta.url)('./wcag.js');
  const pngs = readdirSync(resolve(dir)).filter((f) => /\.png$/i.test(f)).sort();
  if (!pngs.length) { console.error(`native-read: no PNG in ${dir}`); return 2; }
  const first = W.decodePng(readFileSync(join(resolve(dir), pngs[0])));
  const scales = [...new Set([1, defaultScale(first.w)])];
  const readings = [];
  for (const scale of scales) {
    const out = join(resolve(dir), '..', `native-read-${scale}.json`);
    const r = spawnSync(process.execPath, [join(here, 'analyse-frames.js'), resolve(dir), '--fps', '60', '--scale', String(scale), '--json', out], { encoding: 'utf8' });
    let rep;
    try { rep = JSON.parse(readFileSync(out, 'utf8')); } catch { console.error(`native-read: the analyser gave no reading at scale ${scale}: ${(r.stderr || r.stdout).slice(0, 300)}`); return 2; }
    try { rmSync(out, { force: true }); } catch { /* a leftover json holds numbers only */ }
    readings.push({ size: `${first.w}x${first.h}`, scale, frames: rep[0].result.frames, ...numbers(rep[0].result) });
  }
  const worst = { primary: 0, red: 0, area15: 0, twoSec: 0 };
  for (const k of Object.keys(worst)) worst[k] = Math.max(...readings.map((x) => x[k] ?? 0));
  console.log(`native reading of ${dir} (${readings[0].frames} frames at ${readings[0].size}; ${proof ? `tier ${proof.record.tier}, ${proof.record.renderer.method} / ${proof.record.renderer.driver}, adapter ${proof.record.adapter}` : 'UNPROVEN: counts for nothing'})`);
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
  const keep = !argv.includes('--delete-frames'); // kept unless asked (29 Dec: a bare run deleted another team's pictures)
  const record = recordOf({ clip: opt('--clip'), readings, worst, recorded: rec, proof, keptFrames: keep });
  if (opt('--out')) writeFileSync(opt('--out'), JSON.stringify(record, null, 2) + '\n');
  // (c): the frames are deleted after the analyser, and only the numbers and the proof are kept
  if (!keep) {
    for (const f of pngs) rmSync(join(resolve(dir), f), { force: true });
    console.log(`  the ${pngs.length} frames were deleted after the analyser (RL-469 (c)); the numbers and the proof are kept${opt('--out') ? ' in ' + opt('--out') : ''}`);
  } else console.log('  no --delete-frames: the frames were kept and this reading counts for nothing (countsForG4 false)');
  return 0;
}

if (process.argv[1] && resolve(process.argv[1]) === import.meta.filename) process.exit(main(process.argv.slice(2)));
