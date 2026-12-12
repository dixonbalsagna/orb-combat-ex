// Self-test of tools/flash/held-camera.mjs, the retake that names a failed clip's owner, and of the Pile-On clips it was made for. Node built-ins only; no browser, no build.
//   node tools/flash/held-camera-selftest.mjs
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { DROP, GATE, HOLD_LEAD, failedSizes, routeWords, heldNote, heldOver, holdsFor, kindOf, lostInStretch, lostRanges, routeOf, withWords } from './held-camera.mjs';
import { NOT_A_READING_WORD, requiredClips } from './clips.mjs';

const here = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// QA's route, at its edges
check('held at the gate goes to Camera', routeOf(4.5, GATE) === 'Camera' && routeOf(3, 1) === 'Camera');
check('held over the gate and down by more than 1 goes to both', routeOf(5, 3.5) === 'both' && routeOf(4.5, 3) === 'both');
check('held over the gate and down by exactly 1 is the effect first', routeOf(4, 3) === 'effect' && DROP === 1);
check('held the same, or higher, is the effect first', routeOf(4, 4) === 'effect' && routeOf(3, 3.5) === 'effect');

// a clip over on a sensitivity run alone is nobody's by default
check('failed on sensitivity alone is looked at by hand, whatever the held primary reads', routeOf(GATE, 1) === 'by hand' && routeOf(2, 2) === 'by hand' && routeOf(2, 4) === 'by hand');
check('and its line says so', routeWords(routeOf(2, 0)) === 'fails on sensitivity only: look by hand' && routeWords('Camera') === 'Camera');

// where the camera is held
check('each stretch is held from its lead before', same(holdsFor([[179, 257], [678, 731], [1180, 1290]]), [109, 608, 1110]));
check('a stretch whose hold falls inside the one before keeps that hold', same(holdsFor([[300, 400], [420, 500]]), [230]));
check('never before the first tick', same(holdsFor([[40, 90]]), [1]));
check('the order given does not matter', same(holdsFor([[1180, 1290], [179, 257]]), [109, 1110]));
check('the lead is longer than the second the analyser remembers', HOLD_LEAD > 60);

// over only outside the stretches the clip failed in: said on the line, with the jump if there is one
{
  const ranges = [[179, 257], [678, 731]], holds = holdsFor(ranges);   // held from 109, then from 608: the picture jumps at 608
  const jump = heldNote([[608, 660]], ranges, holds);
  check('over only outside the stretches is said, with the ticks and the jump there', /^OVER ONLY OUTSIDE/.test(jump) && jump.includes('608-660') && jump.includes('jumps at 608'), jump);
  check('outside with no jump there is said as that', /^OVER ONLY OUTSIDE/.test(heldNote([[900, 950]], ranges, holds)) && heldNote([[900, 950]], ranges, holds).includes('no jump'));
  check('the first hold is no jump', heldNote([[100, 130]], ranges, holds).includes('no jump'));
  check('over in a stretch too: nothing said', heldNote([[608, 660], [690, 700]], ranges, holds) === '' && heldNote([[731, 800]], ranges, holds) === '');
  check('not over at all: nothing said', heldNote([], ranges, holds) === '');
}
// where a held clip is over: the primary reading's stretches when it is over the gate, else the sensitivity runs'
{
  const flash = (from, n) => Array.from({ length: n }, (_, i) => ({ frame: from + i * 6, tick: from + i * 6, sign: i % 2 ? -1 : 1 }));
  const report = (primary, stricter) => ({ result: { fps: 60, params: { gate: 2.5, maxFlashes: 3 }, general: { events: primary, eventsLower: [] }, red: { events: [], eventsLower: [] },
    combined: { lower: 0, stricter: stricter.length ? 4 : 0 }, cross: { general: { events: stricter }, red: { events: [] } } } });
  const starts = (reports) => heldOver(reports).map(([a]) => a);
  check('the primary stretch is kept, and the sensitivity one does not hide it', same(starts([report(flash(608, 8), flash(700, 9))]), [608]), JSON.stringify(heldOver([report(flash(608, 8), flash(700, 9))])));
  check('with the primary reading under the gate, the sensitivity stretch is what is left', same(starts([report([], flash(700, 9))]), [700]));
  check('both scales are read', same(starts([report(flash(900, 8), []), report(flash(608, 8), [])]), [608, 900]));
  check('nothing over reads as none', same(heldOver([report([], [])]), []));
}

// the players the held picture lost
check('lost ticks join into ranges, a player each', same(lostRanges([[12, 1], [10, 1], [11, 1], [20, 1], [10, 0]]), { P1: [[10, 10]], P2: [[10, 12], [20, 20]] }));
check('none lost reads as none', same(lostRanges(null), {}) && same(lostRanges([]), {}));
check('a loss inside a stretch is told from one outside', lostInStretch({ P2: [[190, 200]] }, [[179, 257]]) && !lostInStretch({ P2: [[100, 178]] }, [[179, 257]]));

// the same fight: the clip's own words, and one more
check('the retake keeps the words of the clip and adds its own', withWords('/index.html?flashcap=1', 'planet=7&touch=3&sky=night', 'heldcam=1.2') === '/index.html?flashcap=1&planet=7&touch=3&sky=night&heldcam=1.2');
check('a clip with no words, and a path with none', withWords('/index.html?flashcap=1', undefined, 'scenery=1') === '/index.html?flashcap=1&scenery=1' && withWords('/play/', null, 'heldcam=5') === '/play/?heldcam=5');

// only the sizes it failed at, each by its worst reading
{
  const row = (size, scale, primary, verdict, red = 0) => ({ size, scale, primary, red, verdict, atTick: 100 });
  const got = failedSizes({ readings: [row('960x540', 1, 3.5, 'FAIL'), row('960x540', 2, 2.5, 'PASS'), row('1024x768', 1, 4, 'FAIL'), row('1024x768', 2, 5, 'FAIL')] });
  check('each failed size once, by its worst reading, with the scales that were over', same(got.map((g) => [g.size, g.reading, g.scales]), [['960x540', 3.5, [1]], ['1024x768', 5, [1, 2]]]), JSON.stringify(got));
  check('a size that passed is not taken again', failedSizes({ readings: [row('960x540', 1, 2, 'PASS')] }).length === 0);
  check('a red count is the reading when it is the larger', failedSizes({ readings: [row('960x540', 1, 1, 'FAIL', 3.5)] })[0].reading === 3.5);
}

// the command: a fail is never a pass, and what was never read is neither
{
  const dir = mkdtempSync(join(tmpdir(), 'held-camera-'));
  const run = (rows) => { writeFileSync(join(dir, 'summary.json'), JSON.stringify(rows)); return spawnSync(process.execPath, [join(here, 'held-camera.mjs'), '--dir', dir, '--clips', dir, '--out', join(dir, `out-${ran}`)], { encoding: 'utf8' }); };
  const pass = { id: 'a', result: { pass: true }, readings: [] };
  check('no clip failed: nothing to route (exit 0)', run([pass]).status === 0);
  check('a clip that was never read is not a pass (exit 2)', run([pass, { id: 'b', error: 'timed out' }]).status === 2);
  const bad = run([{ id: 'c', scenario: 'pileon2', seed: 1, ticks: 10, reduced: true, sizes: ['960x540'], result: { pass: false }, readings: [{ size: '960x540', scale: 1, primary: 4, red: 0, verdict: 'FAIL', atTick: 5 }] }]);
  check('a failed clip whose retake cannot be taken still fails, and says it is not routed (exit 2)', bad.status === 2 && /FAIL stands, NOT ROUTED/.test(bad.stderr), bad.stdout + bad.stderr);
  check('a summary with no clip is not "nothing failed" (exit 2)', run([]).status === 2);
  writeFileSync(join(dir, 'summary.json'), JSON.stringify([pass]));
  const typo = spawnSync(process.execPath, [join(here, 'held-camera.mjs'), '--dir', dir, '--clips', dir, '--out', join(dir, 'out-typo'), '--clip', 'no-such-clip'], { encoding: 'utf8' });
  check('a --clip that is not in the summary is exit 2', typo.status === 2 && /no clip no-such-clip/.test(typo.stderr), typo.stdout + typo.stderr);
  check('a clip whose count differs from the headless run is not "none failed" (exit 1)', run([{ id: 'd', result: { pass: true }, readings: [], cross: { agrees: false } }]).status === 1);
  mkdirSync(join(dir, 'e'));
  writeFileSync(join(dir, 'e', 'clip.json'), JSON.stringify({ skip: 600, variant: 0, ticks: 10 }));
  const win = run([{ id: 'e', scenario: 'pileon2', seed: 1, ticks: 10, reduced: true, sizes: ['960x540'], result: { pass: false }, readings: [{ size: '960x540', scale: 1, primary: 4, red: 0, verdict: 'FAIL', atTick: 5 }] }]);
  check('a clip read as a window is not routed: the retake would be another stretch', win.status === 2 && /window or a variant/.test(win.stderr), win.stdout + win.stderr);
  // `--clip no-such-clip`: should the refusal ever break, run-pixels stops at "no clip matches" and no browser starts
  for (const word of ['heldcam=70', 'scenery=1', 'nocam=1', 'nohud=1']) {
    const r = spawnSync(process.execPath, [join(here, 'run-pixels.mjs'), '--dir', dir, '--path', `/index.html?flashcap=1&${word}`, '--out', join(dir, 'never'), '--clip', 'no-such-clip'], { encoding: 'utf8' });
    check(`run-pixels refuses ${word}: never a clip's reading`, r.status === 2 && /changes the picture/.test(r.stderr) && !existsSync(join(dir, 'never')), r.stdout + r.stderr);
  }
  check('the words that change the picture are told from other words', ['?heldcam=5', 'a=1&scenery=1', 'scenery', '/x?flashcap=1&heldcam=', '?nocam=1', 'planet=7&nohud=1'].every((s) => NOT_A_READING_WORD.test(s)) && ['sky=night', '?sceneryx=1', '?nohudge=1', 'planet=7&touch=3', '?flashcap=1'].every((s) => !NOT_A_READING_WORD.test(s)));
  const web = readFileSync(join(here, 'capture-web.mjs'), 'utf8'), held = readFileSync(join(here, 'held-camera.mjs'), 'utf8');
  check('the refusal is run-pixels\' alone: capture-web takes the words, and the retake goes through it', !web.includes('NOT_A_READING_WORD') && held.includes("'capture-web.mjs'") && !held.includes("'run-pixels.mjs'"));
  check('bad input is exit 2', spawnSync(process.execPath, [join(here, 'held-camera.mjs')], { encoding: 'utf8' }).status === 2);
  rmSync(dir, { recursive: true, force: true });
}

// QA's seven Pile-On clips (2026-12-12)
{
  const clips = requiredClips().filter((c) => c.id.startsWith('pileon-'));
  const want = {
    'pileon-town-night-1p-reduced': ['pileon1', 1, 'planet=7&touch=3&sky=night'], 'pileon-town-night-2p-reduced': ['pileon2', 1, 'planet=7&touch=3&sky=night'],
    'pileon-town-noon-1p-reduced': ['pileon1', 1, 'planet=7&touch=3&sky=noon'], 'pileon-town-noon-2p-reduced': ['pileon2', 1, 'planet=7&touch=3&sky=noon'],
    'pileon-towers-night-2p-reduced': ['pileon2', 1, 'planet=3&touch=1&sky=night'], 'pileon-sky-night-2p-reduced': ['pileon2', 1, 'planet=12&touch=3&sky=night'],
    'pileon-town2-night-2p-reduced': ['pileon2', 2, 'planet=7&touch=3&sky=night'],
  };
  check('the seven clips, Reduce flashing on, 1,500 ticks each', clips.length === 7 && clips.every((c) => want[c.id] && c.reduced && c.ticks === 1500 && same([c.scenario, c.seed, c.words], want[c.id])), clips.map((c) => c.id).join());
  const hook = readFileSync(join(here, '..', '..', 'render', 'tools', 'flash_capture.gd'), 'utf8');
  const kind = (id) => kindOf('Camera', clips.find((c) => c.id === `${id}-reduced`) || {});
  check('noon, night and the other fight in the town are one kind of failure', new Set(['pileon-town-night-2p', 'pileon-town-noon-2p', 'pileon-town2-night-2p'].map(kind)).size === 1);
  check('another planet, another player count and another route are each another kind', new Set(['pileon-town-night-2p', 'pileon-towers-night-2p', 'pileon-sky-night-2p', 'pileon-town-night-1p'].map(kind)).size === 4
    && kindOf('both', clips[0]) !== kindOf('Camera', clips[0]));
  check('the capture hook has both scenes, the refusal of another state, and both page words', /"pileon1": \[false, true\], "pileon2": \[false, false\]/.test(hook) && hook.includes('_pileon_state()') && hook.includes('_page_kv("heldcam")') && hook.includes('_page_flag("scenery")'));
  check('no clip of the set asks for a retake word by itself', requiredClips().every((c) => !NOT_A_READING_WORD.test(c.words || '')));
  const src = JSON.parse(readFileSync(join(here, 'sources.json'), 'utf8'));
  check('a clip expected to fail names its owner, and no clip has an exception', src.pileonClips.every((c) => c.expect !== 'fail' || (typeof c.owner === 'string' && c.owner.length > 0)) && !JSON.stringify(src.pileonClips).match(/waive|except|skip/i));
}

console.log(`held-camera self-test: ${ran - failed} of ${ran} checks passed`);
process.exit(failed ? 1 : 0);
