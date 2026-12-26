// Self-test of tools/flash/native-window.mjs: the arguments it gives the program for the nightly's windows, and each assumption that voids a native reading. Made data only (no Godot, no window).
//   node tools/flash/native-window-selftest.mjs
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { argsOf, checkProblems, clipOf, meteorDefault } from './native-window.mjs';

const here = dirname(fileURLToPath(import.meta.url)), root = join(here, '..', '..');
const json = (p) => JSON.parse(readFileSync(p, 'utf8'));
const sources = json(join(here, 'sources.json')), roster = json(join(root, 'data', 'fighters', 'roster.json')), windows = json(join(here, 'nightly-windows.json'));
const look = readFileSync(join(root, 'render', 'vfx', 'vfx_look.gd'), 'utf8');
const yml = readFileSync(join(root, '.github', 'workflows', 'flash-nightly.yml'), 'utf8');
const words = /FLASH_WORDS: '([^']*)'/.exec(yml)[1];
let ran = 0, failed = 0;
const check = (name, ok) => { ran++; if (!ok) { failed++; console.log('FAIL ' + name); } };

// the real clips the workflow's native job reads
const list = [...yml.slice(yml.indexOf('\n  native:')).matchAll(/clip: \[([^\]]*)\]/g)][0][1].split(',').map((s) => s.trim());
for (const id of list) {
  const c = clipOf(id, sources, roster, windows);
  const a = c.problem ? { problems: [c.problem] } : argsOf(c, words, look);
  check(`${id}: every page word of the nightly has a native argument`, a.problems.length === 0);
  check(`${id}: plays the web reading's planet, its mode and to its window's end`, !c.problem && a.args.includes('--planet=7') && a.args.includes(`--modes=${c.reduced ? 'reduced' : 'normal'}`) && a.args.includes(`--ticks=${c.window.skip + c.window.ticks}`) && c.window.holds.length > 0);
}
check('the trail the web word asks for is the program\'s default', meteorDefault(look) === 'loud');
const clip = clipOf('clash-normal', sources, roster, windows);
check('a word the program cannot take is named, not dropped', argsOf(clip, words + '&heldcam=5', look).problems.some((p) => p.startsWith('heldcam=5')));
check('words with no planet are refused', argsOf(clip, 'flashcap=1', look).problems.some((p) => p.includes('no planet')));
check('a night clip passes its sky on', argsOf(clipOf('clash-night-normal', sources, roster, windows), words, look).args.includes('--sky=night'));
check('an AI-seed clip is refused', !!clipOf('ai-12345-normal', sources, roster, windows).problem);

const W = clip.window, n = W.ticks;
const moving = Array.from({ length: n }, (_, i) => 'h' + i);
const marks = {}; for (const h of W.holds) marks[h] = [W.skip + 100];
const good = { planet: 7, reduced: false, reduce_flashing: false, reduced_motion: false, ticks: W.skip + W.ticks, marks };
const bad = (hashes, run) => checkProblems(clip, 7, hashes, run);
check('a good capture holds', bad(moving, good).length === 0);
check('a picture short is no reading', bad(moving.slice(1), good).some((p) => p.includes('pictures for a window')));
check('a still picture is no reading', bad(moving.map(() => 'same'), good).some((p) => p.includes('still')));
check('another planet is no reading', bad(moving, { ...good, planet: 3 }).some((p) => p.includes('planet')));
check('the wrong mode is no reading', bad(moving, { ...good, reduce_flashing: true }).some((p) => p.includes('mode')));
check('a run that does not say Reduced motion was off is no reading', bad(moving, { ...good, reduced_motion: undefined }).some((p) => p.includes('Reduced motion')));
check('a run that stopped early is no reading', bad(moving, { ...good, ticks: 100 }).some((p) => p.includes('stopped at tick')));
check('a window without its event is no reading', bad(moving, { ...good, marks: {} }).length > 0);
check('a missing run file is no reading', bad(moving, null).some((p) => p.includes('missing')));

console.log(failed ? `native window self-test FAILED: ${failed} of ${ran}` : `native window self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
