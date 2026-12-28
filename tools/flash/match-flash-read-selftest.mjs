// Self-test of the saved-match flash reading's pure parts (tools/flash/match-flash-read.mjs, record-hook.mjs): the playback goes into the capture hook exactly once, a window has its lead-in, a record and the
// check's line are read, and a page state that is not the replay's is refused. No Godot and no browser.   node tools/flash/match-flash-read-selftest.mjs
import '../git-env-clean.mjs';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { captureWindow, patchCapture } from './record-hook.mjs';
import { checkedHash, readRecord, recordCommit, repoFor } from './match-flash-read.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = join(HERE, '..', '..');
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const read = (f) => readFileSync(join(ROOT, f), 'utf8');

const hook = read('render/tools/flash_capture.gd');
const patched = patchCapture(hook);
check('the playback goes into today\'s capture hook: the scene is known, the record\'s match is started, its inputs drive it, its state is reported', /and sc != "record":/.test(patched) && /main\.start_match\(int\(_rec\.replay\.seed\), _rec\.replay\.ai/.test(patched) && /_rec_drive\(t\)\n\t\treturn/.test(patched.replace(/\r/g, '')) && /_rec_check\(\)/.test(patched) && /func _rec_load\(\)/.test(patched));
check('the playback is refused where it is already in, and where the hook has moved, naming the place', (() => { try { patchCapture(patched); return false; } catch (e) { return /already/.test(e.message); } })() && (() => { try { patchCapture(hook.replace('func drive(sc: String', 'func drive2(sc: String')); return false; } catch (e) { return /its inputs are the record/.test(e.message); } })());
check('the repository\'s own capture hook holds no playback (it is put into scratch copies only)', !/_rec_load|__record/.test(hook));
check('the hook reads film_in for the intents, as the host still does', /if film_in\[k\] != null:/.test(read('render/core/sim_host.gd')));
check('the capture driver takes a record and reports its state', /'--record'/.test(read('tools/flash/capture-web.mjs')) && /recordHash/.test(read('tools/flash/capture-web.mjs')));
const w = captureWindow(8440, 8640, 150);
check('a window carries its lead-in: frames from 150 ticks before, one a tick to the end', w.start === 8290 && w.skip === 8289 && w.ticks === 351 && captureWindow(60, 90, 150).start === 1 && captureWindow(60, 90, 150).skip === 0);
check('a window the wrong way round, or before tick 1, is refused', [[0, 5, 1], [10, 9, 1], [1.5, 9, 1]].every((a) => { try { captureWindow(...a); return false; } catch { return true; } }));
const rec = { seed: 5, ticks: 100, inputs: [], toggles: [], ai: { p1: false, p2: true }, build: '3c783a0 2026-12-01' };
check('a record is read from a match file, a bare record or the "match record:" line of a log; its commit is the build\'s', readRecord(JSON.stringify({ kind: 'orb-solo-match', replay: rec })).seed === 5 && readRecord(JSON.stringify(rec)).ticks === 100 && readRecord(`2026Z match record: ${JSON.stringify(rec)}`).seed === 5 && recordCommit(rec) === '3c783a0' && recordCommit({}) === '' && (() => { try { readRecord('{"seed":1}'); return false; } catch { return true; } })());
check('the check\'s line gives the state at the tick asked, and a replay that fails is an error with its words', checkedHash('x\nrecord check: replays to its final state; state at tick 90: 0abc\n', 90) === '0abc' && (() => { try { checkedHash('record check: DOES NOT REPLAY here (data, tick -1)', 90); return false; } catch (e) { return /DOES NOT REPLAY/.test(e.message); } })() && (() => { try { checkedHash('record check: replays to its final state; state at tick 9: 0abc', 90); return false; } catch { return true; } })());
check('a match file made with the dev dials moved (replayExact false) is refused, with the settings it names', (() => { try { readRecord(JSON.stringify({ kind: 'orb-solo-match', replayExact: false, settings: 'dial_arrival=1', replay: rec })); return false; } catch (e) { return /dev dials/.test(e.message) && /dial_arrival=1/.test(e.message); } })() && readRecord(JSON.stringify({ kind: 'orb-solo-match', replayExact: true, replay: rec })).seed === 5);
const src = read('tools/flash/match-flash-read.mjs');
check('a capture whose state is not the replay\'s fails the run; Reduce flashing is on unless asked off; one browser at a time', /meta\.recordHash !== want\) throw/.test(src) && /const reduced = !argv\.includes\('--normal'\)/.test(src) && /for \(const size of /.test(src) && !/Promise\.all/.test(src));
{
  const bare = mkdtempSync(join(tmpdir(), 'mfr-'));
  const said = (f) => { try { f(); return ''; } catch (e) { return e.message; } };
  check('a copy outside the project says so in plain words and asks for --repo', /is not a git checkout.*outside the project.*give --repo/.test(said(() => repoFor(undefined, bare, 'abc1234'))));
  check('a --repo that is not a checkout is refused', /is not a git checkout.*give --repo/.test(said(() => repoFor(bare, ROOT, 'abc1234'))) && !/outside the project/.test(said(() => repoFor(bare, ROOT, 'abc1234'))));
  spawnSync('git', ['-C', bare, 'init', '-q']);
  check('a checkout that does not hold the commit is refused by name; with no commit asked, the folder is taken', /the commit abc1234 is not in/.test(said(() => repoFor(bare, ROOT, 'abc1234'))) && repoFor(bare, ROOT, '') !== '');
  rmSync(bare, { recursive: true, force: true });
}
check('the tool lowers its own priority, so it needs no wrapper', /setPriority\(process\.pid, osConstants\.priority\.PRIORITY_BELOW_NORMAL\)/.test(src));
console.log(failed ? `match flash read self-test FAILED: ${failed} of ${ran}` : `match flash read self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
