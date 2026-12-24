// Self-test of tools/player-watch.mjs (CD-19): the reading is pure, so each way the live site can disagree with the repository is a fixture. No network. CI runs it.
//   node tools/player-watch-selftest.mjs
import { ciNightlyFrom, classify, daysBetween, NOTICE_FILE, readJobs, reading } from './player-watch.mjs';
import { siteNotice } from './site-notice.mjs';
import { readFileSync } from 'node:fs';
import { EXPECTED, READ_STEP } from './flash/nightly-ci.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const WORDS = JSON.parse(readFileSync(new URL(NOTICE_FILE, import.meta.url), 'utf8'));
const NOTICE = siteNotice(WORDS);   // today's notice, built as tools/build-site.mjs builds it
const GAME = '<script src="index.js"></script><script>engine.startGame({})</script> build 257a766';
const GAME_NOPIN = '<script src="index.js"></script><script>engine.startGame({})</script>';
const off = { offline: true, pin: '257a766c26f8766fb09b063864c41c5d8ba64dc0', interim: null };
const live = { offline: false, pin: '257a766c26f8766fb09b063864c41c5d8ba64dc0', interim: { expires: '2026-11-15' } };
const gate = { engineFlip: { until: '2026-11-15' } };
const nightly = (d) => ({ runs: [{ date: d }] });
const R = (o) => reading({ today: '2026-11-08', notice: WORDS, gate, nightly: nightly('2026-11-07'), site: off, live: { status: 200, body: NOTICE, pck: 404 }, ...o });
const has = (r, level, re) => r.lines.some((l) => l.level === level && re.test(l.text));

const withTag = (tag) => NOTICE.replace('</body>', () => `${tag}</body>`);
check('the built notice of today reads offline', classify(NOTICE, WORDS) === 'offline');
check('the same notice with an engine on it does not read offline', classify(withTag('<script src="index.js"></script>'), WORDS) === 'game' && classify(withTag('<a href="index.wasm">x</a>'), WORDS) === 'game');
check('the same notice with a canvas or a script of any kind reads other; one inside a comment does not count', classify(withTag('<canvas id="c"></canvas>'), WORDS) === 'other' && classify(withTag('<SCRIPT>start()</SCRIPT>'), WORDS) === 'other' && classify(withTag('<!-- <script></script> -->'), WORDS) === 'offline');
check('a page that lost a line of the notice, or says other words, reads other', classify(NOTICE.replace(/<h2>[^<]*<\/h2>/, ''), WORDS) === 'other' && classify('<h2>The playable build is offline for now.</h2>', WORDS) === 'other');
check('the words are read from the notice file: changed words and a page built from them read offline, today\'s page does not', (() => { const w = { title: 'T & "U"', blocks: [{ h2: 'New <words>' }, { ul: ['a', 'b'] }] }; return classify(siteNotice(w), w) === 'offline' && classify(NOTICE, w) === 'other'; })());
{
  const r0 = R({ live: { status: 200, body: withTag('<canvas></canvas>'), pck: 404 } });
  check('a canvas on the page while offline: FAIL, and it says why', r0.fail && has(r0, 'FAIL', /it holds a canvas/));
}
check('classify: the engine page is a game, anything else is other, and with no notice file nothing reads offline', classify(GAME, WORDS) === 'game' && classify('<p>hi</p>', WORDS) === 'other' && classify(NOTICE, null) === 'other' && classify('') === 'other');
check('daysBetween counts calendar days', daysBetween('2026-11-08', '2026-11-15') === 7 && daysBetween('2026-11-15', '2026-11-08') === -7 && daysBetween('2026-10-30', '2026-11-08') === 9);

let r = R({});
check('offline repository and an offline notice: ok, the take-down holds', !r.fail && r.state === 'offline' && r.expect === 'offline' && has(r, 'OK', /take-down holds/));
r = R({ live: { status: 200, body: GAME, pck: 200 } });
check('offline repository but a game served: FAIL, says the take-down did not take', r.fail && has(r, 'FAIL', /A GAME IS SERVED/));
r = R({ live: { status: 200, body: NOTICE, pck: 200 } });
check('an offline notice with the pack still answering 200: FAIL', r.fail && has(r, 'FAIL', /index\.pck answers HTTP 200/));
r = R({ live: { status: 404, body: '', pck: 404 } });
check('nothing published (unpublished by hand) while the repository says offline: ok', !r.fail && has(r, 'OK', /unpublished by hand/));
r = R({ live: { status: 0, body: '', error: 'ENOTFOUND' } });
check('an unreachable address: FAIL', r.fail && r.state === 'unreachable');
r = R({ live: { status: 503, body: '', pck: undefined } });
check('a 5xx answer: FAIL', r.fail && r.state === 'unreachable');

r = R({ site: live, live: { status: 200, body: GAME, pck: 200 } });
check('live repository and a game that names the pin: ok, the pin is read from the page', !r.fail && has(r, 'OK', /names the pinned commit 257a766/));
r = R({ site: live, live: { status: 200, body: GAME_NOPIN, pck: 200 } });
check('a game that does not name the pin: a warning, not a fail', !r.fail && has(r, 'WARN', /pin could not be read/));
r = R({ site: live, live: { status: 200, body: NOTICE, pck: 404 } });
check('live repository but players get the notice: FAIL', r.fail && has(r, 'FAIL', /offline notice, not the playable build/));
r = R({ site: live, live: { status: 200, body: GAME, pck: 404 } });
check('a game page with no pack: FAIL', r.fail && r.state.startsWith('broken'));

r = reading({ today: '2026-11-16', gate, nightly: nightly('2026-11-15'), site: live, live: { status: 200, body: GAME, pck: 200 } });
check('a game live after the interim and the engine allowance ended: FAIL on both', r.fail && has(r, 'FAIL', /the interim ended 2026-11-15/) && has(r, 'FAIL', /custom engine allowance \(RL-202\) ended/));
r = reading({ today: '2026-11-13', gate, nightly: nightly('2026-11-12'), site: live, live: { status: 200, body: GAME, pck: 200 } });
check('two days before the end: a warning and no fail', !r.fail && has(r, 'WARN', /2 day\(s\) left/));
r = reading({ today: '2026-11-08', gate, nightly: nightly('2026-11-02'), site: live, live: { status: 200, body: GAME, pck: 200 } });
check('a nightly older than two days while a game is live: FAIL', r.fail && has(r, 'FAIL', /6 day\(s\) old/));
r = R({ nightly: nightly('2026-10-30') });
check('the same age while the site is offline: a warning only', !r.fail && has(r, 'WARN', /9 day\(s\) old; not needed while the site is offline/));
r = R({ nightly: { runs: [] } });
check('no recorded nightly while offline: a warning; while live it is a fail', !r.fail && has(r, 'WARN', /no recorded night/) && reading({ today: '2026-11-08', gate, nightly: { runs: [] }, site: live, live: { status: 200, body: GAME, pck: 200 } }).fail);
r = R({ site: off, gate: {}, live: { status: 200, body: NOTICE, pck: 404 } });
check('no end date on record: ok', !r.fail && has(r, 'OK', /no interim and no allowance end date/));

// ---- the scheduled flash reading of main (CD-09): the last run that READ every clip must be at most two days old, live or offline; its result is a line of its own
{
  const CI = (o) => R({ ciNightly: o });
  let r2 = CI({ last: '2026-11-07' });
  check('a scheduled flash reading one day old is ok', !r2.fail && has(r2, 'OK', /was last read on 2026-11-07 \(1 day\(s\) old\)/));
  r2 = CI({ last: '2026-11-06' });
  check('two days old is still ok (the limit is two)', !r2.fail && has(r2, 'OK', /2 day\(s\) old/));
  r2 = CI({ last: '2026-11-05' });
  check('three days old is a FAIL even while the site is offline', r2.fail && has(r2, 'FAIL', /3 day\(s\) old \(the limit is 2\)/));
  r2 = CI({ last: null });
  check('no run that read every clip is a FAIL', r2.fail && has(r2, 'FAIL', /read every clip: no flash reading/));
  r2 = CI({ last: '2026-11-07', result: { id: 5, conclusion: 'success', red: [] } });
  check('a green current reading: two OK lines', !r2.fail && has(r2, 'OK', /that reading is green/));
  r2 = CI({ last: '2026-11-07', result: { id: 5, conclusion: 'failure', red: ['rushcity-normal', 'rushcity-reduced'] } });
  check('a red current reading is not an old one: no fail, and a WARN naming the clips and the run (never hidden)', !r2.fail && has(r2, 'WARN', /that reading is RED \(run 5\): rushcity-normal, rushcity-reduced/) && !r2.lines.some((l) => l.level === 'OK' && /green/.test(l.text)));
  r2 = CI({ last: '2026-11-05', result: { id: 5, conclusion: 'failure', red: ['rushcity-normal'] } });
  check('an old red reading is both: the FAIL for its age and the WARN for its result', r2.fail && has(r2, 'FAIL', /3 day\(s\) old/) && has(r2, 'WARN', /RED/));
  r2 = CI({ error: 'HTTP 403' });
  check('runs that cannot be read are a warning, not a fail (the reading is not known to be old)', !r2.fail && has(r2, 'WARN', /could not be read: HTTP 403/));
  check('without the run list (a local run) the reading says nothing about it', !R({}).lines.some((l) => /scheduled flash reading/.test(l.text)));
}

// the run and job lists of the scheduled flash reading, with a fake fetch (no network)
{
  const job = (clip, { read = true, ok = true } = {}) => ({ name: `Read ${clip} on main`, conclusion: ok ? 'success' : 'failure', steps: [{ name: 'Capture the clip', conclusion: 'success' }, { name: `${READ_STEP} (whatever it read)`, conclusion: read ? 'success' : 'failure' }] });
  const all = (over = {}) => EXPECTED.map((clip) => job(clip, over[clip]));
  check('readJobs: every clip read and green', readJobs(all()).whole && readJobs(all()).red.length === 0);
  let s = readJobs(all({ 'rushcity-normal': { ok: false } }));
  check('readJobs: a red clip that was read still makes a whole reading, and is named', s.whole && s.red.join() === 'rushcity-normal');
  s = readJobs(all({ 'clash-reduced': { read: false, ok: false } }));
  check('readJobs: a clip that was not read makes the run not whole', !s.whole && s.red.join() === 'clash-reduced');
  check('readJobs: a missing job is not whole', !readJobs(all().slice(1)).whole);
  check('readJobs: a skipped read step (a speed trial) is not a reading', !readJobs(all().map((j) => ({ ...j, steps: j.steps.map((x) => ({ ...x, conclusion: 'skipped' })) }))).whole);
  check('readJobs: a run from before the step existed is not a reading', !readJobs(all().map((j) => ({ ...j, steps: j.steps.slice(0, 1) }))).whole);

  const answer = (status, body) => ({ status, ok: status >= 200 && status < 300, json: async () => body });
  const fake = (runs, jobsById = {}, jobStatus = 200) => async (url) => (/\/jobs\?/.test(url) ? answer(jobStatus, { jobs: jobsById[/runs\/(\d+)\/jobs/.exec(url)[1]] || [] }) : answer(200, { workflow_runs: runs }));
  check('no GITHUB_REPOSITORY (a local run): nothing is asked', (await ciNightlyFrom({}, fake([]))) === undefined);
  const env = { GITHUB_REPOSITORY: 'o/r' };
  const runs = [{ id: 3, created_at: '2026-11-13T04:24:01Z', conclusion: 'failure' }, { id: 2, created_at: '2026-11-12T04:24:01Z', conclusion: 'failure' }, { id: 1, created_at: '2026-11-11T04:24:01Z', conclusion: 'success' }];
  let got = await ciNightlyFrom(env, fake(runs, { 3: all({ 'clash-reduced': { read: false, ok: false } }), 2: all({ 'rushcity-normal': { ok: false } }), 1: all() }));
  check('the newest run that read every clip gives the date, past a newer run that did not', got.last === '2026-11-12' && got.result.id === 2 && got.result.conclusion === 'failure' && got.result.red.join() === 'rushcity-normal', JSON.stringify(got));
  got = await ciNightlyFrom(env, fake(runs));
  check('no run that read every clip gives null', got.last === null);
  check('a workflow with no run gives null', (await ciNightlyFrom(env, fake([]))).last === null);
  check('a 404 (the workflow file is not on main) gives null, a fail upstream', (await ciNightlyFrom(env, async () => answer(404, {}))).last === null);
  check('another HTTP error is an error, not a date', (await ciNightlyFrom(env, async () => answer(500, {}))).error === 'HTTP 500');
  check('a job list that cannot be read is an error, not a date', /HTTP 403 for the jobs/.test((await ciNightlyFrom(env, fake(runs, {}, 403))).error));
  check('a network failure is an error', (await ciNightlyFrom(env, async () => { throw new Error('offline'); })).error === 'offline');

  // the workflow names the step the watch asks for, and its job names are the ones readJobs looks for
  const yml = readFileSync(new URL('../.github/workflows/flash-nightly.yml', import.meta.url), 'utf8');
  check('the nightly workflow has the read step by that name, running --read-check', yml.includes(`- name: ${READ_STEP} (`) && /--read-check/.test(yml));
  check('the nightly workflow names its jobs "Read <clip> on main"', yml.includes('name: Read ${{ matrix.clip }} on main'));
}

console.log(failed ? `player watch self-test FAILED: ${failed} of ${ran} checks` : `player watch self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
