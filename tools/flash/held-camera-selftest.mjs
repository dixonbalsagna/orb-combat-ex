// Self-test of tools/flash/held-camera.mjs, the retake that names a failed clip's owner, and of the Pile-On clips it was made for. Node built-ins only; no browser, no build.
//   node tools/flash/held-camera-selftest.mjs
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { DROP, GATE, HOLD_LEAD, failedSizes, inAndOut, routeWords, sceneryWords, heldNote, heldOver, holdsFor, kindOf, lostInStretch, lostRanges, routeOf, turnNote, turnedIn, withWords } from './held-camera.mjs';
import { READING_WORDS, queryOf, requiredClips, unknownWords } from './clips.mjs';
import { CARRIES, NEEDS } from './pileon-build.mjs';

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

// the scenery alone: what it reads in the clip's failing seconds, and apart from them what it reads elsewhere (the worst second anywhere once read as this failure's, 2026-12-12)
{
  const flash = (from, n) => Array.from({ length: n }, (_, i) => ({ tick: from + i * 6, sign: i % 2 ? -1 : 1 }));
  const report = (general, red = []) => ({ result: { fps: 60, general: { events: general }, red: { events: red } } });
  const got = inAndOut([report([...flash(200, 2), ...flash(900, 7)])], [[179, 257]]);
  check('a loud second elsewhere is kept out of the failing seconds, and reported as outside', same(got, { inside: 1, outside: 3.5 }), JSON.stringify(got));
  check('a second that touches a failing stretch counts as inside it, whole', same(inAndOut([report(flash(150, 8))], [[179, 257]]), { inside: 4, outside: 0 }), JSON.stringify(inAndOut([report(flash(150, 8))], [[179, 257]])));
  check('the worst of both scales and of red', same(inAndOut([report(flash(200, 2)), report([], flash(210, 6))], [[179, 257]]), { inside: 3, outside: 0 }));
  check('nothing counted reads 0 and 0, with no red section too', same(inAndOut([{ result: { fps: 60, general: { events: [] } } }], [[179, 257]]), { inside: 0, outside: 0 }));
  check('the line says which is which', sceneryWords({ inside: 1, outside: 3.5 }) === "scenery alone 1 in the clip's failing seconds (3.5 outside them, not this failure)", sceneryWords({ inside: 1, outside: 3.5 }));
}

// the world turning under a held camera: said when the held reading stays over, and it decides nothing
{
  const rows = Array.from({ length: 200 }, (_, i) => [100 + i, i < 60 ? 0 : (i - 60) * 0.5]);   // still to tick 160, then half a degree a tick
  check('the turn is what happened while the held clip was over', turnedIn(rows, [[200, 240]]) === 20 && turnedIn(rows, [[110, 150]]) === 0, `${turnedIn(rows, [[200, 240]])}`);
  check('the stretch it turned in most is the one given', turnedIn(rows, [[110, 150], [165, 175], [200, 240]]) === 20);
  check('a build that does not report it is told from one where nothing turned', turnedIn(undefined, [[200, 240]]) === null && turnedIn([], [[200, 240]]) === 0);
  check('a held reading that stays over says the turn, in degrees', turnNote(3, 20) === 'the world turned 20 degrees under the held camera: this may be the turn, not an effect');
  check('under a degree, or with the reading at the gate, nothing is said', turnNote(3, 0.9) === '' && turnNote(GATE, 20) === '');
  check('over, on a build that does not report it: that is said', /does not report/.test(turnNote(3, null)) && turnNote(1, null) === '');
  check('the turn is no part of the route: it takes the two readings and nothing else', routeOf.length === 2 && routeOf(3, 3) === 'effect');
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
  for (const word of ['heldcam=70', 'scenery=1', 'nocam=1', 'nohud=1', 'tier=4', 'a-new-word']) {
    const r = spawnSync(process.execPath, [join(here, 'run-pixels.mjs'), '--dir', dir, '--path', `/index.html?flashcap=1&${word}`, '--out', join(dir, 'never'), '--clip', 'no-such-clip'], { encoding: 'utf8' });
    check(`run-pixels refuses ${word} by name: never a clip's reading`, r.status === 2 && r.stderr.includes(`page word "${word.split('=')[0]}"`) && !existsSync(join(dir, 'never')), r.stdout + r.stderr);
  }
  const known = spawnSync(process.execPath, [join(here, 'run-pixels.mjs'), '--dir', dir, '--path', `/index.html?${READING_WORDS.map((w) => `${w}=1`).join('&')}`, '--out', join(dir, 'never'), '--clip', 'no-such-clip'], { encoding: 'utf8' });
  check('run-pixels takes every word of its list', !/page word/.test(known.stderr), known.stdout + known.stderr);
  check('a word is told by its whole name, and nothing rides in a value or past a second ?', same(unknownWords('sceneryx=1&skyx&planet=7'), ['sceneryx', 'skyx']) && same(unknownWords('flashcap=1?scenery=1'), ['scenery']) && same(unknownWords('touch=1&hel%64cam=5'), ['hel%64cam']) && same(unknownWords(''), []) && same(unknownWords(undefined), []));
  check('an address with no words has none', queryOf('/index.html') === '' && queryOf('/play/?flashcap=1&sky=night') === 'flashcap=1&sky=night');
  const web = readFileSync(join(here, 'capture-web.mjs'), 'utf8'), held = readFileSync(join(here, 'held-camera.mjs'), 'utf8');
  check('the refusal is run-pixels\' alone: capture-web takes the words, and the retake goes through it', !/READING_WORDS|unknownWords/.test(web) && held.includes("'capture-web.mjs'") && !held.includes("'run-pixels.mjs'"));
  check('bad input is exit 2', spawnSync(process.execPath, [join(here, 'held-camera.mjs')], { encoding: 'utf8' }).status === 2);
  rmSync(dir, { recursive: true, force: true });
}

// The ten Pile-On clips, each in both modes since 2026-12-17 (QA, 2026-12-12): seven picked for the place, the players and the hour, the fast flight picked because it fails (GB-025), and two players who part, the only clips the split screen opens in (2026-12-13)
{
  const clips = requiredClips().filter((c) => c.id.startsWith('pileon-'));
  const want = {};
  const base = {
    'pileon-town-night-1p-reduced': ['pileon1', 1, 'planet=7&touch=3&sky=night'], 'pileon-town-night-2p-reduced': ['pileon2', 1, 'planet=7&touch=3&sky=night'],
    'pileon-town-noon-1p-reduced': ['pileon1', 1, 'planet=7&touch=3&sky=noon'], 'pileon-town-noon-2p-reduced': ['pileon2', 1, 'planet=7&touch=3&sky=noon'],
    'pileon-towers-night-2p-reduced': ['pileon2', 1, 'planet=3&touch=1&sky=night'], 'pileon-sky-night-2p-reduced': ['pileon2', 1, 'planet=12&touch=3&sky=night'],
    'pileon-town2-night-2p-reduced': ['pileon2', 2, 'planet=7&touch=3&sky=night'],
    'pileon-flight-1p-reduced': ['pileon1', 6, 'planet=7&touch=3'],
    'pileon-apart-night-2p-reduced': ['pileon2apart', 1, 'planet=7&touch=3&sky=night'], 'pileon-scatter-night-2p-reduced': ['pileon2scatter', 3, 'planet=7&touch=3&sky=night'],
  };
  for (const [id, v] of Object.entries(base)) { want[id] = v; want[id.replace(/-reduced$/, '-normal')] = v; }
  check('the ten clips, each in both modes (Reduce flashing on and off), 1,500 ticks each', clips.length === 20 && clips.every((c) => want[c.id] && c.reduced === /-reduced$/.test(c.id) && c.ticks === 1500 && same([c.scenario, c.seed, c.words], want[c.id])), clips.map((c) => c.id).join());
  const hook = readFileSync(join(here, '..', '..', 'render', 'tools', 'flash_capture.gd'), 'utf8');
  const kind = (id) => kindOf('Camera', clips.find((c) => c.id === `${id}-reduced`) || {});
  check('noon, night and the other fight in the town are one kind of failure', new Set(['pileon-town-night-2p', 'pileon-town-noon-2p', 'pileon-town2-night-2p'].map(kind)).size === 1);
  check('another planet, another player count and another route are each another kind', new Set(['pileon-town-night-2p', 'pileon-towers-night-2p', 'pileon-sky-night-2p', 'pileon-town-night-1p'].map(kind)).size === 4
    && kindOf('both', clips[0]) !== kindOf('Camera', clips[0]));
  check('two players who part are another kind than two who stay together', new Set(['pileon-town-night-2p', 'pileon-apart-night-2p', 'pileon-scatter-night-2p'].map(kind)).size === 3);
  check('the capture hook has the four scenes, the refusal of another state, and both page words', /"pileon1": \[false, true\], "pileon2": \[false, false\], "pileon2apart": \[false, false\], "pileon2scatter": \[false, false\]/.test(hook) && hook.includes('_pileon_state()') && hook.includes('_page_kv("heldcam")') && hook.includes('_page_flag("scenery")'));
  // the record's rule reads the same switches the hook stages the clips on, and the one the game reaches Pile-On by
  const staged = /const PILEON_STATE: Array = \[([\s\S]*?)\n\]/.exec(hook);
  const rows = staged ? JSON.parse(`[${staged[1].replace(/,\s*$/, '')}]`) : [];
  check('the rule asks for exactly the switches the capture hook asks for', rows.length > 0 && same(rows.map((e) => JSON.stringify(e)).sort(), NEEDS.map((e) => JSON.stringify(e)).sort()), JSON.stringify(rows));
  const sim = readFileSync(join(here, '..', '..', 'sim', 'core', 'horde.gd'), 'utf8');
  check('Pile-On is reached by the switch the sim reads', sim.includes('res://data/fight/horde.json') && /on_ = [^\n]*\.get\("enabled"\)/.test(sim) && CARRIES[0] === 'data/fight/horde.json' && CARRIES[1].join() === 'enabled');
  check('every Pile-On clip of sources.json, and only they, are marked as Pile-On clips', requiredClips().filter((c) => c.pileOn).map((c) => c.id).join() === JSON.parse(readFileSync(join(here, 'sources.json'), 'utf8')).pileonClips.flatMap((c) => [c.id + '-normal', c.id + '-reduced']).join());
  const nightly = /FLASH_WORDS: '([^']*)'/.exec(readFileSync(join(here, '..', '..', '.github', 'workflows', 'flash-nightly.yml'), 'utf8'));
  const used = new Set(['flashcap', ...[...requiredClips().map((c) => c.words), nightly && nightly[1]].flatMap((w) => String(w || '').split('&').filter(Boolean).map((s) => s.split('=')[0]))]);
  check('the list of page words is exactly what the required clips and the nightly use', !!nightly && same([...used].sort(), [...READING_WORDS].sort()), `used ${[...used].sort().join()}; listed ${[...READING_WORDS].sort().join()}`);
  const src = JSON.parse(readFileSync(join(here, 'sources.json'), 'utf8'));
  check('a clip expected to fail, in either mode, names its owner, and no clip has an exception', src.pileonClips.every((c) => (c.expect !== 'fail' || (typeof c.owner === 'string' && c.owner.length > 0)) && (!c.normal || c.normal.expect !== 'fail' || (typeof c.normal.owner === 'string' && c.normal.owner.length > 0))) && !JSON.stringify(src.pileonClips).match(/waive|except|skip/i));
}

console.log(`held-camera self-test: ${ran - failed} of ${ran} checks passed`);
process.exit(failed ? 1 : 0);
