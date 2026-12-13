// One full tester-safety read of a commit, in one command, that can be stopped and carried on (Tools, 2026-12-13; the EP's alpha brief).
//
//   node tools/flash/safety-read.mjs --work <folder> [--commit <rev>] [--page <file.md>] [--shard 1/2] [--only id,id] [--no-owners] [--cpu-cap 40] [--godot <exe>]
//   node tools/flash/safety-read.mjs --work <folder> --prepare      build the two web exports and stop
//   node tools/flash/safety-read.mjs --work <folder> --page-only    write the page from what has been read so far
//   node tools/flash/safety-read.mjs --self-test
//
// What it reads: every Reduce flashing clip of tools/flash/sources.json. The main clips on a web export of the commit as it is (page words of the nightly), the Pile-On clips on an export of
// the same commit put in Orb's full state (tools/orb-state.mjs). One capture at a time, through run-pixels.mjs and its guarded launcher, below normal priority.
// Order: the Pile-On clips, then the clips that did not pass the last full read, then the rest, so a night cut short has read what matters most. When all are read, each clip that did not
// pass is taken again with the camera held (tools/flash/held-camera.mjs), which names whose it is. It records nothing in release-pass.json and changes nothing in the repository but the page.
//
// STOP after the clip in hand: make a file named STOP in the work folder. STOP at once: a file named STOP-NOW (or Ctrl+C): the clip in hand is thrown away and read again next time.
// Run the same command again to carry on: a clip with a reading is never read again. --commit must be the one the work folder was started with.
// Two sessions can share a work folder with --shard 1/2 and --shard 2/2 (each one capture at a time), after one --prepare.
// Exit 0 every clip read and passing, 1 every clip read and some did not, 2 bad input or an export that could not be made, 3 stopped or clips still unread.
import { spawn, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { homedir, constants as osConstants, setPriority } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { requiredClips } from './clips.mjs';
import { exportRevision } from './head-export.mjs';
import { tickRanges } from './events.mjs';
import { routeWords } from './held-camera.mjs';
import { exportProblems, tempEnv } from '../lib/export-guard.mjs';
import { linkTemplates, userdataEnv } from '../lib/userdata.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO = resolve(HERE, '..', '..');
const MAIN_PATH = '/index.html?flashcap=1&planet=7&meteor=loud&tiles=1';   // .github/workflows/flash-nightly.yml FLASH_WORDS, as the earlier full reads
const PILEON_PATH = '/index.html?flashcap=1';                             // a Pile-On clip brings its own words
const LAST_READS = ['5bbc5529', '8a36c864'];                              // docs/tools/runs: the last read of all 42
const TRIES = 2;
const WEB_TEMPLATES = ['web_nothreads_release.zip', 'web_nothreads_debug.zip', 'web_release.zip', 'web_debug.zip', 'version.txt'];

/** The clips in the order they are read: [{ ...job, pileOn }]. `before` is a Map id -> the last read's verdict. Pure. */
export function orderClips(jobs, before) {
  const rank = (j) => (j.pileOn ? 0 : before.get(j.id) && before.get(j.id) !== 'PASS' ? 1 : before.has(j.id) ? 2 : 3);
  return jobs.filter((j) => j.reduced).map((j, i) => [j, i]).sort((a, b) => rank(a[0]) - rank(b[0]) || a[1] - b[1]).map(([j]) => j);
}

/** The i-th of n's share of the list ('2/2'); the whole list for no shard. null when the words are not a shard. Pure. */
export function shardOf(list, words) {
  if (!words) return list;
  const m = /^(\d+)\/(\d+)$/.exec(words);
  if (!m || +m[1] < 1 || +m[1] > +m[2]) return null;
  return list.filter((_, i) => i % +m[2] === +m[1] - 1);
}

/** What a run-pixels summary row is worth: 'read', 'starved' (under a frame a second: void, Legal RL-131) or 'failed'. Pure. */
export function rowState(row) {
  if (!row || row.error || !row.result) return 'failed';
  const fps = row.guard && row.guard.framesPerSecond;
  return typeof fps === 'number' && fps < 1 ? 'starved' : 'read';
}

const spans = (list) => list.map(([a, b]) => `${a}-${b}`).join(', ');

/** The owner cell of one clip. `routes` is held-camera's rows for it (null: not taken yet). Pure. */
export function ownerCell(clip) {
  if (!clip.read) return '';
  if (clip.verdict === 'PASS') return '-';
  if (!clip.routes) return clip.expected ? `not taken yet (the clip list expects: ${clip.expected})` : 'not taken yet';
  if (!clip.routes.length) return 'retake named nobody: look by hand';
  return clip.routes.map((r) => {
    const marks = [r.heldOnlyOutsideClipStretches ? 'over only outside the failing seconds: check' : '', r.turnNote ? 'world turned: may not be an effect' : '', r.lostInStretch ? 'a player left the held picture' : ''].filter(Boolean);
    return `${r.size}: ${routeWords(r.route) || r.route} (held ${r.held}${marks.length ? '; ' + marks.join('; ') : ''})`;
  }).join('; ');
}

/** The page. `clips` in reading order: { id, pileOn, read, verdict, primary, lower, stricter, red, over, routes, expected, error }. Pure. */
export function pageText(head, clips) {
  const count = (v) => clips.filter((c) => c.read && c.verdict === v).length;
  const unread = clips.filter((c) => !c.read).length;
  const out = [
    `# Tester-safety read of ${head.commit8}`, '',
    `Reduce flashing on. Main clips on the commit as it is (words \`${MAIN_PATH.split('?')[1]}\`); Pile-On clips on the same commit in Orb's full state. Written ${head.now}.`, '',
    `**${clips.length} clips: ${count('PASS')} pass, ${count('FAIL')} fail, ${count('OVER GATE')} over the gate only, ${unread} not read.** Red flashes in ${clips.filter((c) => c.red > 0).length}.`, '',
    'Pass: the primary reading at most 2.5, the other two at most 3, no red (RL-318). One reading a clip: the release rule\'s second captures and Legal\'s pattern read are not in this.', '',
    '| Clip | Set | Primary / 15% lower / 2 s | Result | Over the line (ticks) | Owner |', '| :--- | :--- | :--- | :--- | :--- | :--- |',
  ];
  for (const c of clips) {
    out.push(`| ${c.id.replace(/-reduced$/, '')} | ${c.pileOn ? 'Pile-On' : 'main'} | ${c.read ? `${c.primary}/${c.lower}/${c.stricter}${c.red ? `, red ${c.red}` : ''}` : ''} | ${c.read ? c.verdict.toLowerCase().replace('over gate', 'over the gate') : c.error ? `not read: ${c.error}` : 'not read yet'} | ${c.read && c.over && c.over.length ? spans(c.over) : ''} | ${ownerCell(c)} |`);
  }
  return out.join('\n') + '\n';
}

// ---- the run ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

const readJson = (p) => { try { return JSON.parse(readFileSync(p, 'utf8')); } catch { return null; } };
const writeJson = (p, v) => writeFileSync(p, JSON.stringify(v, null, 2) + '\n');
const freshDir = (parent, stem) => { mkdirSync(parent, { recursive: true }); let n = 1; while (existsSync(join(parent, `${stem}${n}`))) n++; return join(parent, `${stem}${n}`); };
const say = (text) => console.log(`${new Date().toTimeString().slice(0, 8)} ${text}`);
const git = (...args) => spawnSync('git', ['-C', REPO, ...args], { encoding: 'utf8' });

let child = null, stopNow = false;
function killChild() {
  if (!child || child.exitCode !== null) return;
  if (process.platform === 'win32') spawnSync('taskkill', ['/PID', String(child.pid), '/T', '/F'], { stdio: 'ignore', timeout: 15000 });
  else child.kill('SIGKILL');
}

/** One program, below normal, its output in `log`; ended at `minutes` or on STOP-NOW. { code, out }. */
function run(work, exe, args, { env = process.env, cwd = REPO, log, minutes }) {
  return new Promise((ok) => {
    let out = '', late = false;
    child = spawn(exe, args, { cwd, env: { ...env, MSYS_NO_PATHCONV: '1', MERIDIAN_SESSION: env.MERIDIAN_SESSION || 'tools' }, stdio: ['ignore', 'pipe', 'pipe'] });
    try { setPriority(child.pid, osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* gone */ }
    child.stdout.on('data', (d) => { out += d; }); child.stderr.on('data', (d) => { out += d; });
    const watch = setInterval(() => { if (existsSync(join(work, 'STOP-NOW'))) { stopNow = true; killChild(); } }, 3000);
    const timer = setTimeout(() => { late = true; killChild(); }, minutes * 60000);
    const done = (code) => { clearInterval(watch); clearTimeout(timer); if (log) writeFileSync(log, out); ok({ code: late || stopNow ? -1 : code, out, late }); };
    child.on('error', (e) => { out += e.message; done(-1); });
    child.on('close', done);
  });
}

/** The web export of the commit, in Orb's state when `orb`. Made once; returns the folder that is served. */
async function webExport(work, sha, orb, godot) {
  const name = orb ? 'orb' : 'main';
  const made = readJson(join(work, `web-${name}.json`));
  if (made && existsSync(join(made.dir, 'index.html'))) return made.dir;
  const base = freshDir(work, `build-${name}-`), tree = join(base, 'tree'), web = join(base, 'web'), data = join(base, 'userdata');
  say(`building the ${orb ? "Orb-state" : 'main'} web export`);
  const x = exportRevision(REPO, tree, sha);
  if (!x.ok) throw new Error(x.message);
  mkdirSync(web, { recursive: true });
  if (orb) {
    const s = await run(work, process.execPath, [join(HERE, '..', 'orb-state.mjs'), tree], { log: join(base, 'orb-state.log'), minutes: 5 });
    if (s.code !== 0) throw new Error(`orb-state.mjs failed: ${join(base, 'orb-state.log')}`);
  }
  linkTemplates(data, process.env, { copy: true, only: WEB_TEMPLATES });
  const env = tempEnv(userdataEnv(data), base);
  const imp = await run(work, godot, ['--headless', '--path', tree, '--import'], { env, log: join(base, 'import.log'), minutes: 30 });
  if (imp.code !== 0) throw new Error(`import failed or was stopped: ${join(base, 'import.log')}`);
  const exp = await run(work, godot, ['--headless', '--path', tree, '--export-release', 'Web', join(web, 'index.html')], { env, log: join(base, 'export.log'), minutes: 30 });
  const problems = existsSync(join(web, 'index.html')) ? exportProblems(join(web, 'index.html'), readFileSync(join(base, 'export.log'), 'utf8')) : ['no index.html was written'];
  if (exp.code !== 0 || problems.length) throw new Error(`export failed (${problems.join('; ') || 'exit ' + exp.code}): ${join(base, 'export.log')}`);
  writeJson(join(work, `web-${name}.json`), { commit: sha, dir: web });
  return web;
}

function clipState(work, job) {
  const at = join(work, 'clips', job.id), done = readJson(join(at, 'done.json'));
  const c = { id: job.id, pileOn: !!job.pileOn, expected: job.expected || null, read: false, routes: null };
  if (!done) { const t = readJson(join(at, 'last-error.json')); if (t) c.error = t.error; return c; }
  const row = readJson(join(at, done.try, 'summary.json')).find((r) => r.id === job.id), res = row.result;
  const over = [];
  const dir = join(at, done.try, job.id);
  for (const d of [dir, ...(row.sizes || []).slice(1).map((s) => `${dir}@${s}`)]) {
    if (!existsSync(d)) continue;
    for (const f of readdirSync(d)) if (/^analysis-s.*\.json$/.test(f)) { const e = readJson(join(d, f)); if (e) over.push(...tickRanges(e[0], { frame: 0, tick: 0 })); }
  }
  over.sort((a, b) => a[0] - b[0]);
  const merged = [];
  for (const [a, b] of over) { const last = merged[merged.length - 1]; if (last && a <= last[1] + 1) last[1] = Math.max(last[1], b); else merged.push([a, b]); }
  const held = readJson(join(work, 'held', job.id, 'done.json'));
  return { ...c, read: true, verdict: res.combined.verdict, primary: res.general.flashes, lower: res.combined.lower, stricter: res.combined.stricter, red: res.red.flashes, over: merged, routes: held ? held.routes : null };
}

async function main(argv) {
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  const has = (n) => argv.includes(n);
  if (!opt('--work')) { console.error('safety-read: --work <folder> is needed'); return 2; }
  const work = resolve(opt('--work'));
  mkdirSync(work, { recursive: true });
  const started = readJson(join(work, 'commit.json'));
  const rev = opt('--commit', started ? started.sha : 'HEAD');
  const found = git('rev-parse', '--verify', `${rev}^{commit}`);
  if (found.status !== 0) { console.error(`safety-read: no commit ${rev}`); return 2; }
  const sha = found.stdout.trim();
  if (started && started.sha !== sha) { console.error(`safety-read: ${work} was started on ${started.sha.slice(0, 8)}, not ${sha.slice(0, 8)}: take a new work folder`); return 2; }
  if (!started) writeJson(join(work, 'commit.json'), { sha });

  const at = (file) => { const r = git('show', `${sha}:${file}`); return r.status === 0 ? r.stdout : null; };
  const lf = (t) => String(t).replace(/\r\n/g, '\n');
  if (lf(at('tools/flash/sources.json')) !== lf(readFileSync(join(HERE, 'sources.json'), 'utf8'))) { console.error(`safety-read: the clip list checked out here is not ${sha.slice(0, 8)}'s: run it from a checkout of that commit`); return 2; }
  const sources = JSON.parse(at('tools/flash/sources.json'));
  const jobs = requiredClips(sources, JSON.parse(at('data/fighters/roster.json')));
  for (const pc of sources.pileonClips || []) { const j = jobs.find((x) => x.id === `${pc.id}-reduced`); if (j) { j.pileOn = true; j.expected = pc.owner || null; } }
  const before = new Map();
  for (const r of LAST_READS) for (const c of (readJson(join(REPO, 'docs', 'tools', 'runs', r, 'readings.json')) || { clips: [] }).clips) before.set(c.id, (c.after || c).verdict);
  let all = orderClips(jobs, before);
  if (opt('--only')) all = all.filter((j) => opt('--only').split(',').includes(j.id));
  const mine = shardOf(all, opt('--shard'));
  if (!mine || !mine.length) { console.error('safety-read: no clip to read (check --only and --shard)'); return 2; }

  const page = () => {
    const text = pageText({ commit8: sha.slice(0, 8), now: new Date().toISOString().slice(0, 16).replace('T', ' ') + ' UTC' }, all.map((j) => clipState(work, j)));
    const out = resolve(opt('--page', join(work, 'README.md')));
    mkdirSync(dirname(out), { recursive: true });
    writeFileSync(out, text);
  };
  if (has('--page-only')) { page(); say(`page written`); return 0; }

  const lock = join(work, `running-${(opt('--shard') || '1/1').replace('/', 'of')}.pid`);
  const other = +(readJson(lock) || 0);
  if (other) { let alive = false; try { process.kill(other, 0); alive = true; } catch { /* gone */ } if (alive) { console.error(`safety-read: already running on this work folder (pid ${other})`); return 2; } }
  writeJson(lock, process.pid);
  try { setPriority(process.pid, osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* */ }
  process.on('SIGINT', () => { stopNow = true; killChild(); });
  process.on('SIGTERM', () => { stopNow = true; killChild(); });
  const stopping = () => stopNow || existsSync(join(work, 'STOP')) || existsSync(join(work, 'STOP-NOW'));
  for (const f of ['STOP', 'STOP-NOW']) rmSync(join(work, f), { force: true });   // left by the last stop

  const godot = [opt('--godot'), process.env.GODOT, join(process.env.LOCALAPPDATA || join(homedir(), 'AppData', 'Local'), 'Programs', 'Godot', '4.7.2', 'Godot_v4.7.2-stable_win64_console.exe')].find((p) => p && existsSync(p));
  const cap = opt('--cpu-cap', '40');
  try {
    if (!godot) { console.error('safety-read: no Godot: pass --godot <exe> or set GODOT'); return 2; }
    const web = {};
    try {
      if (has('--prepare') || all.some((j) => !j.pileOn)) web.main = await webExport(work, sha, false, godot);
      if (!stopping() && (has('--prepare') || all.some((j) => j.pileOn))) web.orb = await webExport(work, sha, true, godot);
    } catch (e) { console.error(`safety-read: ${e.message}`); return stopping() ? 3 : 2; }
    if (has('--prepare')) { page(); say('both exports are ready'); return stopping() ? 3 : 0; }
    const dirOf = (j) => (j.pileOn ? web.orb : web.main), pathOf = (j) => (j.pileOn ? PILEON_PATH : MAIN_PATH);

    // 1 the readings
    for (let pass = 1; pass <= TRIES && !stopping(); pass++) {
      for (const [n, job] of mine.entries()) {
        if (stopping()) break;
        const dir = join(work, 'clips', job.id);
        if (existsSync(join(dir, 'done.json'))) continue;
        const out = freshDir(dir, 'try');
        say(`reading ${n + 1} of ${mine.length}: ${job.id}${pass > 1 ? ' (again)' : ''}`);
        const r = await run(work, process.execPath, [join(HERE, 'run-pixels.mjs'), '--dir', dirOf(job), '--path', pathOf(job), '--out', out, '--clip', job.id, '--jobs', '1', '--keep-ranges', '--cpu-cap', cap], { log: `${out}.log`, minutes: 150 });
        if (stopNow) break;
        const row = (readJson(join(out, 'summary.json')) || []).find((x) => x.id === job.id), state = rowState(row);
        if (state === 'read') { writeJson(join(dir, 'done.json'), { try: out.slice(dir.length + 1) }); say(`${job.id}: ${row.result.combined.verdict} ${row.result.general.flashes}/${row.result.combined.lower}/${row.result.combined.stricter}`); }
        else { const why = state === 'starved' ? 'the machine was starved (under a frame a second)' : r.late ? 'no result in 150 minutes' : (row && row.error) || r.out.trim().split('\n').pop().slice(0, 200); writeJson(join(dir, 'last-error.json'), { error: why }); say(`${job.id}: not read: ${why}`); }
        page();
      }
    }
    // 2 whose is each clip that did not pass
    if (!has('--no-owners')) {
      for (const job of mine) {
        if (stopping()) break;
        const c = clipState(work, job);
        if (!c.read || c.verdict === 'PASS' || c.routes) continue;
        const held = join(work, 'held', job.id), out = freshDir(held, 'try');
        const clips = join(work, 'clips', job.id, readJson(join(work, 'clips', job.id, 'done.json')).try);
        say(`held camera: ${job.id}`);
        const r = await run(work, process.execPath, [join(HERE, 'held-camera.mjs'), '--dir', dirOf(job), '--path', pathOf(job), '--clips', clips, '--out', out, '--cpu-cap', cap], { log: `${out}.log`, minutes: 200 });
        if (stopNow) break;
        const routes = readJson(join(out, 'routes.json'));
        if (routes && r.code === 1) writeJson(join(held, 'done.json'), { routes }); else say(`${job.id}: the retake did not finish: ${out}.log`);
        page();
      }
    }
    page();
    const states = all.map((j) => clipState(work, j));
    if (stopping() || states.some((c) => !c.read)) { say(`stopped with ${states.filter((c) => !c.read).length} clip(s) still to read; run the same command to carry on`); return 3; }
    return states.every((c) => c.verdict === 'PASS') ? 0 : 1;
  } finally {
    rmSync(lock, { force: true });
  }
}

// ---- the self-test ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function selfTest() {
  let n = 0, bad = 0;
  const check = (name, ok) => { n++; if (!ok) { bad++; console.log(`FAIL ${name}`); } };
  const jobs = [{ id: 'a-reduced', reduced: true }, { id: 'a-normal', reduced: false }, { id: 'b-reduced', reduced: true }, { id: 'c-reduced', reduced: true }, { id: 'p-reduced', reduced: true, pileOn: true }];
  const before = new Map([['a-reduced', 'PASS'], ['b-reduced', 'FAIL']]);
  check('Pile-On first, then what did not pass, then what passed, then the new', orderClips(jobs, before).map((j) => j.id).join() === 'p-reduced,b-reduced,a-reduced,c-reduced');
  check('two shards cover the list once', [...shardOf([1, 2, 3, 4, 5], '1/2'), ...shardOf([1, 2, 3, 4, 5], '2/2')].sort().join() === '1,2,3,4,5');
  check('a shard that is none is refused', shardOf([1], '3/2') === null && shardOf([1], 'x') === null && shardOf([1], '0/2') === null);
  check('a row with an error, or no row, is not a reading', rowState({ error: 'x' }) === 'failed' && rowState(undefined) === 'failed');
  check('a starved capture is void', rowState({ result: {}, guard: { framesPerSecond: 0.5 } }) === 'starved' && rowState({ result: {}, guard: { framesPerSecond: 3 } }) === 'read');
  check('a pass has no owner; an unread clip has no cell', ownerCell({ read: true, verdict: 'PASS' }) === '-' && ownerCell({ read: false }) === '');
  check('a fail with no retake yet says so, with what the list expects', ownerCell({ read: true, verdict: 'FAIL', routes: null, expected: 'Camera (GB-025)' }).includes('Camera (GB-025)'));
  const route = { size: '960x540', route: 'both', held: 3.5, turnNote: 'x' };
  check('a routed fail names the owner, the held reading and its warning', ownerCell({ read: true, verdict: 'FAIL', routes: [route] }) === "960x540: Camera and the effect's owner (held 3.5; world turned: may not be an effect)");
  const text = pageText({ commit8: 'abcd1234', now: 'now' }, [
    { id: 'a-reduced', read: true, verdict: 'PASS', primary: 2, lower: 2, stricter: 2, red: 0 },
    { id: 'p-reduced', pileOn: true, read: true, verdict: 'OVER GATE', primary: 3, lower: 3, stricter: 3, red: 0, over: [[1, 60], [90, 150]], routes: null },
    { id: 'b-reduced', read: false, error: 'starved' },
    { id: 'c-reduced', read: false },
  ]);
  check('the page counts each kind', text.includes('**4 clips: 1 pass, 0 fail, 1 over the gate only, 2 not read.** Red flashes in 0.'));
  check('the page lists each clip with its reading', text.includes('| p | Pile-On | 3/3/3 | over the gate | 1-60, 90-150 | not taken yet |') && text.includes('| a | main | 2/2/2 | pass |  | - |'));
  check('the page says why a clip was not read', text.includes('not read: starved') && text.includes('| c | main |  | not read yet |'));
  console.log(bad ? `safety-read self-test: ${bad} of ${n} checks failed` : `safety-read self-test ok: ${n} checks`);
  return bad ? 1 : 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const argv = process.argv.slice(2);
  if (argv.includes('--self-test')) process.exit(selfTest());
  main(argv).then((code) => process.exit(code), (e) => { console.error(e.stack || e.message); process.exit(2); });
}
