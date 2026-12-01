// Self-test of the pure parts of tools/first-run/first-run.mjs (Tools, 2026-11-23). node tools/first-run/first-run-selftest.mjs
// What it cannot test: the window half (window.ps1 against a game window), which is unproven until the first click. It checks that the file parses, that every key the steps use is one the helper knows, and that
// the script never presses through the flashing-effects warning (before the person's step only the mode choice, on a window big enough to show the list first; nothing at all if nobody starts; no bypass word).
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { xdotoolKeys, refusal, timeline, ownLines, dataFiles, matchInData } from './linux-numbers.mjs';
import { parseFps, fpsStats, parseLoad, sizesFor, stepProblems, reportText, ownProfile, offeredByBuild, startedIn, keysFor } from './first-run.mjs';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
const HERE = dirname(fileURLToPath(import.meta.url));
let bad = 0, n = 0;
const check = (name, ok, extra) => { n++; if (!ok) { bad++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const out = ['Requested V-Sync mode: Enabled', 'Project FPS: 7 (142.85 mspf)', 'Project FPS: 23 (43.47 mspf)', 'Project FPS: 99 (10.10 mspf)', 'pair bake: 244 ms, 1084 poses', 'pair bake incremental: 1090 poses queued, 6 baked on demand, drained at tick 108', ...Array(10).fill('Project FPS: 100 (10.00 mspf)')].join('\n');
const rows = parseFps(out);
check('the frame-rate lines are read, in order', rows.length === 13 && rows[0].fps === 7 && rows[2].mspf === 10.1);
const st = fpsStats(rows, 3);
check('the steady figures skip the load seconds and the settle time is the first second at 80% of steady', st.steadySeconds === 10 && st.median === 100 && st.mean === 100 && st.settledAtS === 2 && st.min === 100 && st.over60 === 1, JSON.stringify(st));
const st2 = fpsStats([{ fps: 10 }, { fps: 50 }, { fps: 20 }, { fps: 61 }, { fps: 59 }], 1);
check('the shares at 30 and at 58 frames a second', st2.over30 === 0.75 && st2.over60 === 0.5, JSON.stringify(st2));
check('no frame-rate lines gives empty figures, not zeros', fpsStats([], 3).mean === null && fpsStats([], 3).settledAtS === null);
const ld = parseLoad(out);
check('the pair bake and the drained tick are read', ld.pairBakeMs === 244 && ld.poses === 1084 && ld.drainedAtTick === 108);
check('a missing load line is null', parseLoad('nothing').pairBakeMs === null);

const table = JSON.parse(readFileSync(join(HERE, 'sizes.json'), 'utf8'));
const all = sizesFor(table, 'all');
check('every size of the table can be run: default and medium start where the setup starts, small and big press the Planet size row', all.length === 4 && all.every((x) => Array.isArray(x.args)) && ['default', 'medium'].every((n) => all.find((x) => x.name === n).keys.length === 0) && ['small', 'big'].every((n) => all.find((x) => x.name === n).keys.length > 0), JSON.stringify(all));
{
  const sizesData = JSON.parse(readFileSync(join(HERE, '..', '..', 'data', 'biomes', 'sizes.json'), 'utf8'));
  const offered = Object.keys(sizesData.sizes).filter((k) => sizesData.sizes[k].offered);
  check('every size the game offers has a row the first run can play (hidden sizes may have one: it waits for a build that offers them)', offered.every((n) => table.sizes[n] && Array.isArray(table.sizes[n].args) && (n === sizesData.default || (table.sizes[n].keys || []).length > 0)), 'offered: ' + offered.join());
  const packed = Buffer.from(readFileSync(join(HERE, '..', '..', 'data', 'biomes', 'sizes.json'), 'utf8'));
  check('what a program offers is read from its own data, and matches the data file', ['small', 'big', 'huge', 'tiny'].every((n) => offeredByBuild(packed, n) === !!(sizesData.sizes[n] && sizesData.sizes[n].offered)) && offeredByBuild(Buffer.from('nothing'), 'medium') && !offeredByBuild(Buffer.from('nothing'), 'big'), 'offered: ' + offered.join());
  const sizeRow = (t) => Buffer.from('x "big": { "cols": 9600, "offered": ' + t + ', "places": { "cities": 24 } } y');
  check('a size row says offered or not either way', offeredByBuild(sizeRow(true), 'big') && !offeredByBuild(sizeRow(false), 'big'));
  const kp = sizesFor(table, 'small,big').flatMap((x) => x.keys);
  check('the size keys are ones both key helpers know, and each choice leaves the first row lit again (as many Up as Down)', xdotoolKeys(kp).every(Boolean) && kp.every((k) => new RegExp(`\\b${k} = 0x`).test(readFileSync(join(HERE, 'window.ps1'), 'utf8'))) && sizesFor(table, 'small,big').every((x) => x.keys.filter((k) => k === 'UP').length === x.keys.filter((k) => k === 'DOWN').length));
}
let threw = false; try { sizesFor(table, 'huge'); } catch { threw = true; }
check('a size that is not a row is refused', threw);
check('a comma list picks rows in order', sizesFor(table, 'medium, default').map((s) => s.name).join() === 'medium,default');

const steps = JSON.parse(readFileSync(join(HERE, 'steps.json'), 'utf8'));
check('the steps file has no problems', stepProblems(steps).length === 0, stepProblems(steps).join('; '));
check('a bad key, a repeated id and a step with no id are named', stepProblems({ steps: [{ id: 'a', keys: ['F13'] }, { id: 'a' }, {}] }).length === 3);
const person = steps.steps.findIndex((s) => s.human);
const before = steps.steps.slice(0, person);
check('the first screen is looked at before any key, and before the person\'s step the only key is one Enter (Against the computer) on a window of at least 1280 by 720', steps.steps[0].id === 'mode-list' && !(steps.steps[0].keys || []).length && person > 0 && before.flatMap((s) => s.keys || []).join() === 'ENTER' && before.filter((s) => (s.keys || []).length).every((s) => s.needsWindow && s.needsWindow[0] >= 1280 && s.needsWindow[1] >= 720), JSON.stringify(before));
check('the warning is a person\'s to press: their step waits for a started match and presses no key on a person\'s PC', steps.steps[person].until === 'started' && !(steps.steps[person].keys || []).length && /I understand, start/.test(steps.steps[person].human) && (steps.steps[person].ciKeys || []).join() === 'UP,UP,ENTER');
const warn = steps.steps.find((s) => s.id === 'warning');
check('on a small or unmeasured window no key is pressed before the person (the warning may be the first screen)', keysFor(warn, { started: null, window: [1152, 648] }).keys.length === 0 && keysFor(warn, { started: null, window: null }).keys.length === 0 && /1152x648/.test(keysFor(warn, { started: null, window: [1152, 648] }).why) && keysFor(warn, { started: null, window: [1920, 1080] }).keys.join() === 'ENTER');
check('if nobody starts the match, no step presses any key', steps.steps.every((s) => keysFor(s, { started: false, window: [1920, 1080] }).keys.length === 0) && steps.steps.filter((s) => (s.keys || []).length).every((s) => s.id === 'warning' || keysFor(s, { started: true, window: [1920, 1080] }).keys.length > 0));
check('a match counts as started only when the game has saved its menu choices', startedIn('{"howto_seen":true,"pad_tip_seen":true,"menu":{"mode":"solo"}}') && !startedIn('{"howto_seen":true,"pad_tip_seen":true}') && !startedIn('{"menu":"x"}') && !startedIn('{"menu":') && !startedIn(''));
{
  const hud = readFileSync(join(HERE, '..', '..', 'ui', 'hud', 'ui_hud.gd'), 'utf8').split('\r').join('');
  const writes = hud.match(/UiPrefs\.set_value\("menu"/g) || [];
  const start = /\nfunc _menu_start\(\)[^\n]*\n(?:(?!\nfunc )[\s\S])*?UiPrefs\.set_value\("menu"/.test(hud);
  check('the game still saves the menu choices only at Start (ui_hud.gd _menu_start), which is what the run waits for', writes.length === 1 && start, 'writes ' + writes.length + ', in _menu_start ' + start);
}
check('the planet size keys press nothing that starts a match', sizesFor(table, 'all').flatMap((x) => x.keys).every((k) => k !== 'ENTER' && k !== 'SPACE'));
check('a person\'s step without "until", a bad ciKey and a bad window size are named', stepProblems({ steps: [{ id: 'a', human: 'h' }, { id: 'b', ciKeys: ['F13'] }, { id: 'c', needsWindow: [1] }] }).length === 3);
const src = readFileSync(join(HERE, 'first-run.mjs'), 'utf8');
check('no bypass word is put on the program\'s command line (a locked build honours none, and the warning must show)', !/['"`]--?(nonotice|flashcap|study|shot|bench)\b/.test(src.replace(/\/\/.*$/gm, '').replace(/`--frames=\$\{frames\}`/g, '')), 'a bypass word in the source');
check('the headless run is ended by --frames and nothing else; the window run is not given --frames', /headless \? \[`--frames=\$\{frames\}`\] : \[\]/.test(src));
const ps = readFileSync(join(HERE, 'window.ps1'), 'utf8');
check('the window helper knows every key the steps use', steps.steps.flatMap((s) => [...(s.keys || []), ...(s.ciKeys || [])]).every((k) => new RegExp(`\\b${k} = 0x`).test(ps)));
check('the helper names nothing but the process it is given (no process search by name, no kill)', !/Get-Process\s+-Name|Stop-Process|taskkill/i.test(ps));
const r = reportText({ date: '2026-11-23', build: { version: '0.1.1', commit: 'abc1234', date: '2026-11-23' }, machine: { cpu: 'A CPU', gpu: 'A GPU', ramGb: 32, os: 'Windows 11' }, window: '1280x720', runs: [
  { size: 'default', steps: [{ id: 'notice', what: 'w', ok: true, detail: 'the picture changed', still: '00.png' }, { id: 'pause', what: 'p', ok: false, detail: 'no still' }], fps: st, load: ld, loading: { firstPictureS: 4.2 }, closed: true, wallS: 100 },
  { size: 'medium', waiting: 'GW1c has not landed the planet sizes', steps: [] }] });
check('the report says what failed, what was waiting, and gives the numbers', /1 step\(s\) did not go as planned/.test(r) && /Not run: /.test(r) && /4\.2 s/.test(r) && /FAILED: no still/.test(r) && /pair bake 244 ms/.test(r) && /closed: yes, by itself/.test(r), r);
check('a headless report says its frame rates are not a window\'s', /NOT a window's/.test(reportText({ date: 'd', build: {}, machine: { cpu: 'c', gpu: '', ramGb: 1, os: 'o' }, window: null, runs: [{ size: 'default', steps: [{ id: 'x', ok: null }], fps: st, load: ld, loading: {}, closed: true, wallS: 1, headless: true }] })));
const ln = readFileSync(join(HERE, 'linux-numbers.mjs'), 'utf8');
check('every key steps.json uses has an xdotool name', xdotoolKeys(steps.steps.flatMap((s) => [...(s.keys || []), ...(s.ciKeys || [])])).every(Boolean) && xdotoolKeys(['ENTER', 'P', 'UP']).join() === 'Return,p,Up');
check('the Linux numbers script presses keys only on a CI runner with a virtual display the workflow started (RL-270: never on a person screen)', refusal({}) !== '' && refusal({ GITHUB_ACTIONS: 'true', DISPLAY: ':99' }) !== '' && refusal({ GITHUB_ACTIONS: 'true', DISPLAY: ':99', FIRST_RUN_VIRTUAL_DISPLAY: '1' }) === '' && refusal({ GITHUB_ACTIONS: 'true', FIRST_RUN_VIRTUAL_DISPLAY: '1' }) !== '' && refusal({ DISPLAY: ':0', FIRST_RUN_VIRTUAL_DISPLAY: '1' }) !== '');
check('on the runner the person\'s step presses its ciKeys, nothing else', /s\.human \? \(s\.ciKeys \|\| \[\]\) : \(s\.keys \|\| \[\]\)/.test(ln));
check('it takes no still, video or capture, and adds no bypass word or flag to the program (RL-270 conditions 1 and 3)', !/import -window|xwd|scrot|ffmpeg|screenshot|--shot|--frames|--bench|nonotice|flashcap|study|get_image/i.test(ln.replace(/\/\/.*$/gm, '')));
check('the frame-rate timeline buckets by ten seconds', timeline(Array.from({ length: 25 }, (_, i) => ({ fps: i < 10 ? 2 : 20 })), 10).map((b) => b.mean).join() === '2,20,20' && timeline([], 10).length === 0);
const NLN = String.fromCharCode(10);
check("the program's own lines leave out the frame-rate line, cap the count and take folder paths out", ownLines(['Project FPS: 9 (1 mspf)', 'a line', 'at C:/Users/someone/x', ''].join(NLN)).length === 2 && !ownLines('at C:/Users/someone/x').join('').includes('someone') && ownLines(Array(100).fill('x').join(NLN), 40).length === 40);
check('a match shows in the data folder by a field cache or a report, and a bare data folder does not', matchInData([{ path: 'Orb Combat EX/field-cache/a.wfc', size: 1 }]) && matchInData([{ path: 'Orb Combat EX/reports/x.json', size: 1 }]) && !matchInData([{ path: 'Orb Combat EX/logs/godot.log', size: 1 }]) && !matchInData([]) && dataFiles('/no/such/folder').length === 0);
check('the keys closing the program is a row that can fail the run, and the window manager stays as the fallback that reports', ln.includes("add({ id: 'quit-keys'") && ln.includes('ok: keysClosed, detail') && !ln.includes('reported only') && ln.includes("press(['ALT_F4']") && ln.includes('process.exit(run.steps.some((s) => !s.ok) ? 1 : 0)'));
console.log(`first-run selftest: ${n} checks, ${bad} failed`);
process.exit(bad ? 1 : 0);
