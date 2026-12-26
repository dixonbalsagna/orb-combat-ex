// One nightly window read the NATIVE way, beside the web reading (ADR 0016; the EP, 2026-12-21). The driver is flash_worst.gd --capture, the reader native-read.mjs; this holds what the driver assumes.
//   node tools/flash/native-window.mjs <clip id> --args --words "<the nightly's FLASH_WORDS>"                     prints flash_worst.gd's arguments for the clip's window
//   node tools/flash/native-window.mjs <clip id> --dir-name                                                      prints the folder the capture writes the clip's frames into
//   node tools/flash/native-window.mjs <clip id> --check <frames folder> --run <run file> --words "<words>"       after the capture and BEFORE the reading (the reader deletes the frames)
// The assumptions --check holds, each a way a reading could look fine and mean nothing (a low figure of the wrong or a still picture is not a reading):
//   the capture wrote one picture for every tick of the window; the picture changes (at least half the pictures differ from the one before); the run played the planet the web reading plays and the
//   clip's Reduce flashing mode, to the window's end; and the event the window is there to read happens in its counted part (window-check.mjs, the same rule as the web windows).
// Exit 0 holds or printed, 1 an assumption does not hold (no reading), 2 usage or a clip this path cannot play.
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { requiredClips } from './clips.mjs';
import { windowOf } from './nightly-windows.mjs';
import { windowProblems } from './window-check.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = join(HERE, '..', '..');

/** The clip of an id with its window: { id, scenario, reduced, words, window } or { problem }. Pure. */
export function clipOf(id, sources, roster, windows) {
  const c = requiredClips(sources, roster).find((j) => j.id === id);
  if (!c) return { problem: `no clip ${id} in tools/flash/sources.json` };
  if (c.multi || c.slots || c.pileOn) return { problem: `${id}: this path plays the default pair's fixed scenes only (not an AI-seed, chosen-fighter or Pile-On clip yet)` };
  return { id, scenario: c.scenario, reduced: c.reduced, words: c.words || '', window: { ...windowOf(windows, id), holds: windows.clips?.[id]?.holds || [] } };
}

/** What the game plays with no word, read from render/vfx/vfx_look.gd's text. Pure. */
export function meteorDefault(lookText) {
  const on = /const METEOR_DEFAULT: bool = (true|false)/.exec(lookText), prof = /const METEOR_PROFILE: String = "([^"]*)"/.exec(lookText);
  return on && on[1] === 'true' && prof ? prof[1] : null;
}

/** flash_worst.gd's arguments for a clip: the window, and the web nightly's page words as arguments. A word the program cannot take is a problem, never dropped silently. Pure. */
export function argsOf(clip, flashWords, lookText) {
  const args = [`--only=${clip.scenario}`, `--modes=${clip.reduced ? 'reduced' : 'normal'}`, `--ticks=${clip.window.skip + clip.window.ticks}`, `--skip=${clip.window.skip}`];
  const problems = [];
  let planet = null;
  for (const w of [flashWords, clip.words].join('&').split('&').filter(Boolean)) {
    const [k, v = ''] = w.split('=');
    if (k === 'flashcap') continue;                       // the capture path's own --capture
    else if (k === 'tiles' && v === '1') continue;        // the tile ground is on by default in the program
    else if (k === 'planet' || k === 'touch' || k === 'sky') { args.push(`--${k}=${v}`); if (k === 'planet') planet = Number(v); }   // main.gd reads these from the command line too
    else if (k === 'meteor') { if (meteorDefault(lookText) !== v) problems.push(`meteor=${v}: the program cannot be told the trail's profile (the page word is web only) and its default is ${meteorDefault(lookText)}`); }
    else problems.push(`${w}: the native path has no way to play this page word`);
  }
  if (planet === null) problems.push('the words name no planet: the reading could not be held to the web\'s');
  return { args, planet, problems };
}

/** Assumptions that do not hold (empty when all do). `hashes`: one per picture in name order; `run`: flash_worst's run file or null. Pure. */
export function checkProblems(clip, planet, hashes, run) {
  const out = [];
  const w = clip.window;
  if (hashes.length !== w.ticks) out.push(`${clip.id}: ${hashes.length} pictures for a window of ${w.ticks} ticks`);
  let changed = 0;
  for (let i = 1; i < hashes.length; i++) if (hashes[i] !== hashes[i - 1]) changed++;
  if (hashes.length < 2 || changed * 2 < hashes.length - 1) out.push(`${clip.id}: the picture is still: ${changed} of ${Math.max(hashes.length - 1, 0)} pictures differ from the one before`);
  if (!run) return [...out, `${clip.id}: the run file is missing: what was played is unknown`];
  if (run.planet !== planet) out.push(`${clip.id}: played planet ${run.planet}, the web reading plays planet ${planet}`);
  if (run.reduced !== clip.reduced || run.reduce_flashing !== clip.reduced) out.push(`${clip.id}: the run's Reduce flashing mode is not the clip's`);
  if (run.reduced_motion !== false) out.push(`${clip.id}: the run does not say Reduced motion was off (an older flash_worst.gd held it on in the reduced mode)`);
  if (run.ticks !== w.skip + w.ticks) out.push(`${clip.id}: the run stopped at tick ${run.ticks}, the window ends at ${w.skip + w.ticks}`);
  return [...out, ...windowProblems(clip.id, w, run)];
}

function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const id = argv[0];
  const json = (p) => JSON.parse(readFileSync(p, 'utf8'));
  if (!id || id.startsWith('--')) { console.error('usage: node tools/flash/native-window.mjs <clip id> --args --words "<words>" | --dir-name | --check <frames folder> --run <run file> --words "<words>"'); return 2; }
  const clip = clipOf(id, json(join(HERE, 'sources.json')), json(join(ROOT, 'data', 'fighters', 'roster.json')), json(join(HERE, 'nightly-windows.json')));
  if (clip.problem) { console.error(`native-window: ${clip.problem}`); return 2; }
  if (argv.includes('--dir-name')) { console.log(`${clip.scenario}-${clip.reduced ? 'reduced' : 'normal'}`); return 0; }
  const a = argsOf(clip, opt('--words') || '', readFileSync(join(ROOT, 'render', 'vfx', 'vfx_look.gd'), 'utf8'));
  if (a.problems.length) { for (const p of a.problems) console.error(`native-window: ${p}`); return 2; }
  if (argv.includes('--args')) { console.log(a.args.join(' ')); return 0; }
  const dir = opt('--check'), runPath = opt('--run');
  if (!dir || !runPath) { console.error('native-window: --args, --dir-name or --check <frames folder> --run <run file>'); return 2; }
  const pngs = existsSync(dir) ? readdirSync(resolve(dir)).filter((f) => /\.png$/i.test(f)).sort() : [];
  const hashes = pngs.map((f) => createHash('sha1').update(readFileSync(join(resolve(dir), f))).digest('hex'));
  const problems = checkProblems(clip, a.planet, hashes, existsSync(runPath) ? json(runPath) : null);
  for (const p of problems) console.log(`assumption does not hold: ${p}`);
  console.log(problems.length ? 'native window: NO READING' : `native window ok: ${hashes.length} pictures, planet ${a.planet}, ${clip.window.holds?.join(', ') || 'the window'} in the counted part`);
  return problems.length ? 1 : 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) process.exit(main(process.argv.slice(2)));
