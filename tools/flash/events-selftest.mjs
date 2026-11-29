// Self-test of tools/flash/events.mjs, on reports the analyser itself makes from small made-up pictures: a strobing patch of the match, a still one, and the listing's limits.
//   node tools/flash/events-selftest.mjs
import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { changes, stretches, describe, parseAnchor, tickRanges } from './events.mjs';

const W = createRequire(import.meta.url)('./wcag.js');
const here = dirname(fileURLToPath(import.meta.url));
let checks = 0, failed = 0;
const check = (name, ok, detail) => { checks++; if (!ok) { failed++; console.log(`FAIL ${name}${detail === undefined ? '' : `\n${detail}`}`); } };

const w = 64, h = 36;
const solid = (v) => { const data = new Uint8Array(w * h * 4); for (let i = 0; i < w * h; i++) data.set([v, v, v, 255], i * 4); return { w, h, data }; };
const dark = solid(0), light = solid(255);
// 420 frames at 60: dark, but from frame 200 to 289 (1-based 201 to 290) it turns every 6 frames
const strobe = Array.from({ length: 420 }, (_, i) => (i >= 200 && i < 290 && Math.floor((i - 200) / 6) % 2 === 0 ? light : dark));
const result = W.analyse(strobe, { fps: 60 });
const entry = { clip: '/some/where/frames', meta: { reduced: true, matchFrom: 100 }, result };

check('the made-up strobe fails the analyser (else this test tests nothing)', result.combined.verdict === 'FAIL', JSON.stringify(result.combined));
const found = stretches(result.general.events, 60, 2.5);
check('one stretch over the gate, where the strobe is', found.length === 1 && found[0].list[0].tick === 201 && found[0].list[found[0].list.length - 1].tick >= 280 && found[0].list[found[0].list.length - 1].tick <= 292, JSON.stringify(found));
check('its most flashes in a second is what the analyser counted', found[0] && found[0].most === result.general.flashes, `${found[0] && found[0].most} against ${result.general.flashes}`);
check('a gate above it finds nothing', stretches(result.general.events, 60, 20).length === 0);
check('same-sign neighbours are one change, the first kept', JSON.stringify(changes([{ tick: 1, sign: 1 }, { tick: 2, sign: 1 }, { tick: 3, sign: -1 }])) === JSON.stringify([{ tick: 1, sign: 1 }, { tick: 3, sign: -1 }]));
// two bursts a long way apart are two stretches
const two = [];
for (const at of [100, 1000]) for (let k = 0; k < 8; k++) two.push({ tick: at + k * 5, sign: k % 2 ? -1 : 1, runMaxOfThreshold: 1.5, marginal: false, pooledPx: 500 });
check('two bursts far apart are two stretches', stretches(two, 60, 2.5).length === 2);

const text = describe(entry, { anchor: { frame: 120, tick: 12 } }).join('\n');
check('the head line names the clip (no folders), its verdict and the gate', /^flash events: frames \(reduced\), 64x36, 420 frames at 60 a second; FAIL \(primary /.test(text) && !text.includes('/some/where'), text);
check('the anchor is said to be about', /match tick = frame - 108 \(ABOUT/.test(text), text);
check('a stretch gives frames, seconds into the recording and ticks', /general stretch 1: frames 201-\d+, second 3\.33-[\d.]+ of the recording, tick about 93 to \d+; most in one second: /.test(text), text);
check('each change gives its frame, second, tick, direction and size', /\n {4}frame 201, second 3\.33, tick about 93: brighter, [\d.]+x the area threshold, 100% of the frame by then\n/.test(text), text);
check('with no anchor no tick is printed', !/tick/.test(describe(entry).join('\n')));
check('a change before the match is marked on its stretch', /before the match: warning, menus or loading/.test(describe({ ...entry, meta: { matchFrom: 400 } }).join('\n')));
// a report from before the analyser kept the sensitivity runs' events
const old = { ...result, general: { ...result.general, eventsLower: undefined }, red: { ...result.red, eventsLower: undefined }, cross: undefined };
const longer = describe({ ...entry, result: { ...old, combined: { ...result.combined, lower: 5, stricter: 4, stricterAtTick: 207 } } }).join('\n');
check('a sensitivity run over the limit is named, and said to be missing from the list', /also over with the area threshold 15% lower \(5\): those events are not in the report/.test(longer) && /also over with the longer memory \(4\): its worst second starts at frame 207, second 3\.43; its events are not in the report/.test(longer), longer);
const capped = describe({ ...entry, result: { ...result, general: { ...result.general, events: two } } }, { max: 1 }).join('\n');
check('a limit on the list says how many are left out', /\(the 1 worst are listed; 1 more are not\)/.test(capped), capped);
const merged = describe({ ...entry, result: { ...result, worst: { size: '960x540', scale: 2 }, readings: [{ size: '960x540', scale: 1, primary: 3 }, { size: '960x540', scale: 2, primary: 2.5 }] } }).join('\n');
check('a worst-of report says its events are one reading\'s and names the others', /NOTE: this report is the worst of 2 readings; [^\n]*ONE reading's \(960x540 at scale 2\)[^\n]*960x540 s1: 3, 960x540 s2: 2\.5/.test(merged), merged);
check('a single reading carries no such note', !/NOTE:/.test(text));
const asked = tickRanges({ ...entry, result: { ...old, combined: { ...result.combined, stricter: 4, stricterAtTick: 410 } } }, { frame: 120, tick: 12 });
check('the ticks to ask the game about: the stretch, then the longer memory\'s worst second', asked.length === 2 && asked[0][0] === 93 && asked[0][1] > asked[0][0] && asked[1][0] === 302 && asked[1][1] === 362, JSON.stringify(asked));
const joined = tickRanges({ ...entry, result: { ...old, combined: { ...result.combined, stricter: 4, stricterAtTick: 210 } } }, { frame: 120, tick: 12 });
check('ranges that overlap are one', joined.length === 1 && joined[0][0] === 93, JSON.stringify(joined));
// the analyser keeps the events of both sensitivity runs, and they give the counts it reports
const counted = (list) => W.worstWindow(list.map((e) => ({ f: e.tick, s: e.sign })), 60).flashes;
check('the analyser keeps what the lower area threshold counted', Array.isArray(result.general.eventsLower) && counted(result.general.eventsLower) === result.general.flashesIfThresholdLower && Array.isArray(result.red.eventsLower), JSON.stringify([result.general.flashesIfThresholdLower, result.general.eventsLower && result.general.eventsLower.length]));
check('and what the longer memory counted', Array.isArray(result.cross.general.events) && counted(result.cross.general.events) === result.cross.general.flashes && Array.isArray(result.cross.red.events), JSON.stringify(result.cross.general.flashes));
// a strobing patch just under the area threshold: only the lower-area run counts it
const patch = (v) => { const f = solid(0); for (let y = 4; y < 7; y++) for (let x = 4; x < 23; x++) f.data.set([v, v, v, 255], (y * w + x) * 4); return f; };
const small = W.analyse(strobe.map((f) => (f === light ? patch(255) : dark)), { fps: 60 });
check('a patch of 57 pixels is under the threshold and over the lower one (else the next checks test nothing)', result.thresholdPx === 63 && small.combined.primary <= 2.5 && small.combined.lower > 3, `${small.thresholdPx} px, ${JSON.stringify(small.combined)}`);
const smallEntry = { clip: 'patch', meta: {}, result: small };
const smallText = describe(smallEntry, { anchor: { frame: 120, tick: 12 } }).join('\n');
check('its stretch of the lower-area run is listed, change by change', /also over with the area threshold 15% lower \([\d.]+\): general frames 201-\d+, second 3\.33-[\d.]+ of the recording, tick about 93 to \d+; most in one second: [\d.]+\n {4}frame 201, second 3\.33, tick about 93: brighter, 0\.9\dx the area threshold/.test(smallText), smallText);
const smallAsk = tickRanges(smallEntry, { frame: 120, tick: 12 });
check('and the game is asked about it', smallAsk.length === 1 && smallAsk[0][0] === 93 && smallAsk[0][1] > 150, JSON.stringify(smallAsk));
// the longer memory alone over, somewhere else than the primary stretch (events made up: the listing is what is tested)
const burst = Array.from({ length: 10 }, (_, k) => ({ tick: 340 + k * 5, sign: k % 2 ? -1 : 1, runMaxOfThreshold: 1.5, marginal: false, pooledPx: 500 }));
const slow = { ...entry, result: { ...result, combined: { ...result.combined, lower: 3, stricter: 5, stricterAtTick: 340 }, cross: { ...result.cross, general: { ...result.cross.general, events: burst }, red: { ...result.cross.red, events: [] } } } };
const slowText = describe(slow).join('\n');
check('a longer-memory stretch is listed with its changes', /also over with the longer memory \(5\): general frames 340-385, [^\n]*most in one second: 5\n {4}frame 340, /.test(slowText) && !/also over with the area threshold/.test(slowText), slowText);
const slowAsk = tickRanges(slow, { frame: 120, tick: 12 });
check('and asked about after the primary one', slowAsk.length === 2 && slowAsk[1][0] === 232 && slowAsk[1][1] === 277, JSON.stringify(slowAsk));
const elsewhere = describe({ ...slow, result: { ...slow.result, cross: { ...slow.result.cross, general: { ...slow.result.cross.general, events: two } } } }).join('\n');
check('events that hold no stretch over the limit are said, not left blank', /also over with the longer memory \(5\): no stretch of it is in this report's lists/.test(describe({ ...slow, result: { ...slow.result, cross: { ...slow.result.cross, general: { ...slow.result.cross.general, events: [] } } } }).join('\n')) && elsewhere.length > 0, elsewhere.slice(-300));
check('--anchor takes two whole numbers only', parseAnchor('873:12').frame === 873 && parseAnchor('873:12').tick === 12 && parseAnchor('873') === null && parseAnchor('a:1') === null);

const dir = mkdtempSync(join(tmpdir(), 'events-selftest-'));
const file = join(dir, 'analysis.json');
writeFileSync(file, JSON.stringify([entry]));
const run = (...args) => spawnSync(process.execPath, [join(here, 'events.mjs'), ...args], { encoding: 'utf8' });
const ok = run(file, '--anchor', '120:12');
check('run from the command line it prints the same lines', ok.status === 0 && ok.stdout.trim() === text, `${ok.status}\n${ok.stdout}\n${ok.stderr}`);
check('several reports are printed in turn', run(file, file).stdout.split('flash events: ').length === 3);
const line = run(file, '--anchor', '120:12', '--ranges');
check('--ranges prints one line of ticks, and needs the anchor', line.status === 0 && /^93-\d+\n$/.test(line.stdout.replace(/\r/g, '')) && run(file, '--ranges').status === 2, `${line.status} ${line.stdout}`);
check('a bad anchor is refused', run(file, '--anchor', 'x').status === 2);
check('a missing report is refused', run(join(dir, 'none.json')).status === 2);
writeFileSync(join(dir, 'other.json'), '{"a":1}');
check('another file is refused', run(join(dir, 'other.json')).status === 2);
rmSync(dir, { recursive: true, force: true });

console.log(`flash events self-test: ${checks} checks, ${failed} failed`);
process.exit(failed ? 1 : 0);
