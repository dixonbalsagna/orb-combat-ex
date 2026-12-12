// Encounter's checks, all of them, in one command (2026-12-12; docs/director/tools/README.md). It makes its own copies of the game from a commit, puts one in Orb's full state, runs every check on
// each and writes one table. Nothing in the repo is changed. Node built-ins only.
//   node docs/director/tools/run-checks.mjs --work=<scratch folder>                       every check that isn't gate-only, on main's data and in Orb's full state
//     --states=main,orb,duel   main: the commit's data. orb: Orb's full state (tools/orb-state.mjs). duel: Orb's full state with Pile-On off, which is what a check that names its mode plays there
//     --only=a_check,b_check   just these.   --plan=keep,beam   just these plans of director-checks.json.   --all   the gate-only ones too (launch_cost_check, loader_check)
//     --ref=HEAD               the commit to take.   --overlay=<folder>   files laid over every copy first (a park, by repo path)
//     --jobs=3                 runs at once, 3 at most on a PC.   --limit=300   seconds a check may take, where director-checks.json names none
//     --again                  run what already has a result too. Without it a stopped run carries on where it was
//     --notes=<json>           { "x_check": { "class": "fault" or "stale", "why": "..." } } for the table's last column, faults first
//     --list                   print what would run, and start nothing.   --table   write the table from the results so far, and start nothing
//   node docs/director/tools/run-checks.mjs --tree=<folder> [--work=...]                  one tree as it is, already imported (CI): no copy, no state
//   node docs/director/tools/run-checks.mjs --self-test                                   its own check, with a stand-in for the engine
// The engine starts only through the launcher (tools/godot-run.sh): headless, a new data folder each, a time limit each, at below-normal priority (everything this starts inherits it).
// Exit: 0 when every run passed, 1 when one is red, 2 when it couldn't start.
import { spawn, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { constants, setPriority, tmpdir } from 'node:os';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { scriptErrors, verdictProblems } from '../../../tools/gate.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO = resolve(HERE, '../../..');
const PATHS = ['audio', 'data', 'localization', 'net', 'qa', 'render', 'sim', 'tools', 'ui', 'project.godot', 'export_presets.cfg'];   // what a check needs of the repo
const WIN = process.platform === 'win32';
const BASH = WIN ? ['C:/Program Files/Git/bin/bash.exe', 'C:/Program Files/Git/usr/bin/bash.exe'].find((p) => existsSync(p)) : '/bin/bash';
const CI = !!(process.env.GITHUB_ACTIONS || process.env.CI);
const PLANS = ['keep', 'beam', '2v2', 'off', 'retire', 'gate'];
const DONE = '.made-by-run-checks';   // in a copy that is finished: imported, and in its state
const fwd = (p) => p.split(sep).join('/');

/** What a run's log and exit code say. status: ok, red (rows failed) or broken (it didn't finish as a check does). Pure. */
export function read(text, code, wantsVerdict = true) {
  const fails = String(text).split(/\r?\n/).filter((l) => /^\s*FAIL\b/.test(l)).map((l) => l.trim().replace(/^FAIL\s*/, ''));
  const errors = scriptErrors(text);
  const verdict = wantsVerdict ? verdictProblems(text) : [];
  let why = '';
  if (code === 124) why = 'stopped at its time limit';
  else if (code === 3) why = 'a script did not compile';
  else if (errors.length) why = `${errors.length} script error(s): ${errors[0].trim().slice(0, 160)}`;
  else if (verdict.length && verdict[0].startsWith('no verdict')) why = 'no verdict line';
  if (why) return { status: 'broken', fails, errors: errors.length, why };
  if (code !== 0 || verdict.length) return { status: 'red', fails, errors: 0, why: fails.length ? `${fails.length} row(s) failed` : `exit ${code}, and no row says why` };
  return { status: 'ok', fails, errors: 0, why: '' };
}

/** The table, worst first: faults, then reds nobody has read yet, then stale ones, then the rest. Pure. */
export function table(rows, results, states, notes = {}) {
  const of = (s, c) => results[`${s}/${c}`];
  const cell = (r) => (!r ? '' : r.status === 'ok' ? 'ok' : r.status === 'red' ? `**${r.fails.length || 'some'} red**` : `**${r.why.split(':')[0]}**`);
  const red = (c) => states.some((s) => of(s, c) && of(s, c).status !== 'ok');
  const rank = (c) => (notes[c]?.class === 'fault' ? 0 : red(c) ? (notes[c]?.class ? 2 : 1) : 3);
  const secs = (c) => Math.max(0, ...states.map((s) => of(s, c)?.secs || 0));
  const heads = { main: "Main's data", orb: "Orb's state", duel: "Orb's state, Pile-On off", tree: 'This tree' };
  const last = (c) => {
    const n = notes[c];
    if (n) return `${n.class === 'fault' ? '**Fault.**' : `${n.class[0].toUpperCase()}${n.class.slice(1)}.`} ${n.why}`;
    return red(c) ? 'not read yet' : '';
  };
  const list = rows.map((r, i) => ({ ...r, i })).filter((r) => states.some((s) => of(s, r.check))).sort((a, b) => rank(a.check) - rank(b.check) || a.i - b.i);
  const out = [`| Check | Time | ${states.map((s) => heads[s] || s).join(' | ')} | Plan | Stale or a fault |`, `| :--- | ---: | ${states.map(() => ':---').join(' | ')} | :--- | :--- |`];
  for (const r of list) out.push(`| \`${r.check}\` | ${secs(r.check)} s | ${states.map((s) => cell(of(s, r.check))).join(' | ')} | ${r.plan} | ${last(r.check)} |`);
  const bad = [];
  for (const r of list) {
    for (const s of states) {
      const x = of(s, r.check);
      if (!x || x.status === 'ok') continue;
      bad.push(`- \`${r.check}\`, ${s}: ${x.why}`, ...x.fails.slice(0, 12).map((f) => `    - ${f.slice(0, 260)}`));
      if (x.fails.length > 12) bad.push(`    - and ${x.fails.length - 12} more`);
    }
  }
  return `${out.join('\n')}\n${bad.length ? `\n## What failed\n\n${bad.join('\n')}\n` : ''}`;
}

/** Runs the jobs, at most n at once, in order. Each job is a function that returns a promise. */
export async function pool(jobs, n) {
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(n, jobs.length) }, async () => { while (next < jobs.length) await jobs[next++](); }));
}

const live = new Set();   // the engines this run started, stopped with it: by their own process ids, never by name
function stop(c) {
  if (WIN) spawnSync('taskkill', ['/PID', String(c.pid), '/T', '/F'], { stdio: 'ignore' });
  else c.kill('SIGTERM');
}

/** One engine run through the launcher, its output kept in `log`. { code, secs, text }. */
function engine(o, data, log, args, limit) {
  return new Promise((done) => {
    mkdirSync(data, { recursive: true });
    const timed = args.includes('--script') ? ['--time-limit', String(limit)] : [];
    const t0 = Date.now();
    const c = spawn(BASH, [fwd(o.launcher), '--fresh', ...timed, '--headless', ...args], { cwd: REPO, env: { ...process.env, ORB_RUN_DATA: fwd(data) }, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
    live.add(c);
    let text = '';
    let ended = false;
    for (const s of [c.stdout, c.stderr]) s.on('data', (d) => { text += d.toString('utf8'); });
    const late = setTimeout(() => stop(c), (limit + 60) * 1000);   // the launcher holds a script run to its limit; this is for an import, and for a launcher that is stuck itself
    const end = (code) => {
      if (ended) return;
      ended = true;
      clearTimeout(late);
      live.delete(c);
      writeFileSync(log, text);
      if (resolve(data).startsWith(resolve(o.work, 'run-data') + sep)) { try { rmSync(data, { recursive: true, force: true }); } catch { /* the engine may still hold a file: left for the OS */ } }
      done({ code, secs: Math.round((Date.now() - t0) / 1000), text });
    };
    c.on('error', (e) => { text += `\ncould not start: ${e.message}\n`; end(2); });
    c.on('close', (code) => end(code ?? 2));
  });
}

function sh(cmd, args, cwd) {
  const r = spawnSync(cmd, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 28 });
  if (r.status !== 0) throw new Error(`${cmd} ${args.slice(0, 4).join(' ')}: ${(r.stderr || r.stdout || r.error?.message || '').trim().slice(0, 400)}`);
  return r.stdout.trim();
}

/** The overlay's name: what is in it, so a changed overlay gets copies and results of its own. */
function overlayId(dir) {
  if (!dir) return '';
  const h = createHash('sha256');
  const files = readdirSync(dir, { withFileTypes: true, recursive: true }).filter((e) => e.isFile()).map((e) => join(e.parentPath, e.name)).sort();
  for (const f of files) { h.update(fwd(relative(dir, f))); h.update(readFileSync(f)); }
  return h.digest('hex').slice(0, 8);
}

/** A copy of the commit's game in the state named, imported, under work. One made before from the same commit and overlay is used again; a half-made one is left alone and a new name taken. */
async function makeTree(o, state) {
  const sha = o.sha.slice(0, 8);
  const base = join(o.work, `${sha}${o.over ? `-${o.over}` : ''}-${state}`);
  let dir = base;
  for (let n = 2; existsSync(dir); n++) {
    if (existsSync(join(dir, DONE))) { console.log(`${state}: the copy made before, ${dir}`); return dir; }
    dir = `${base}-${n}`;
  }
  mkdirSync(dir, { recursive: true });
  const tar = join(o.work, `${sha}.tar`);
  if (!existsSync(tar)) sh('git', ['-c', 'core.autocrlf=false', '-c', 'core.eol=lf', 'archive', '--format=tar', '-o', tar, o.sha, '--', ...PATHS], REPO);
  sh(WIN ? 'C:/Windows/System32/tar.exe' : 'tar', ['-xf', `../${sha}.tar`], dir);
  if (o.overlay) cpSync(o.overlay, dir, { recursive: true, force: true });
  if (state !== 'main') {
    const orb = join(REPO, 'tools/orb-state.mjs');   // this repo's: the copy's own refuses to edit the folder it lives in. It reads the copy's list of switches
    sh(process.execPath, [orb, dir], dir);
    sh(process.execPath, [orb, dir, '--check'], dir);
    if (state === 'duel') {
      const f = join(dir, 'data/fight/horde.json');
      const was = readFileSync(f, 'utf8');
      const now = was.replace(/^(\s*"enabled":\s*)true/m, '$1false');   // the file's own switch: its first "enabled"
      writeFileSync(f, now);
      if (now === was || JSON.parse(now).enabled !== false) throw new Error('duel: Pile-On could not be switched off in data/fight/horde.json');
    }
  }
  const r = await engine(o, join(o.work, 'run-data', `import-${state}`), join(o.work, 'logs', `import-${state}.txt`), ['--path', fwd(dir), '--import'], 900);
  if (r.code !== 0) throw new Error(`${state}: the import ended with ${r.code} (logs/import-${state}.txt)`);
  writeFileSync(join(dir, DONE), `${o.sha} ${state} ${o.over}\n`);
  console.log(`${state}: ${dir}, imported in ${r.secs} s`);
  return dir;
}

function options(argv) {
  const flags = ['--all', '--again', '--list', '--table', '--self-test'];
  const known = ['work', 'states', 'only', 'plan', 'ref', 'overlay', 'jobs', 'limit', 'notes', 'tree', 'launcher', 'checks'];
  const bad = argv.filter((a) => !flags.includes(a) && !known.some((k) => a.startsWith(`--${k}=`)));
  if (bad.length) throw new Error(`not an option: ${bad.join(' ')}`);
  const get = (k, d = '') => { const a = argv.find((x) => x.startsWith(`--${k}=`)); return a ? a.slice(k.length + 3) : d; };
  const folder = (k) => (get(k) ? resolve(get(k)) : '');
  const names = (k) => get(k).split(',').filter(Boolean);
  const tree = folder('tree');
  const states = tree ? ['tree'] : get('states', 'main,orb').split(',');
  if (!tree && states.some((s) => !['main', 'orb', 'duel'].includes(s))) throw new Error('--states takes main, orb and duel');
  const list = JSON.parse(readFileSync(resolve(get('checks', join(HERE, 'director-checks.json'))), 'utf8')).checks;
  const only = names('only');
  const plans = names('plan');
  const miss = [...only.filter((c) => !list.some((r) => r.check === c)), ...plans.filter((p) => !list.some((r) => r.plan === p))];
  if (miss.length) throw new Error(`not in the list of checks: ${miss.join(', ')}`);
  const rows = list.filter((r) => {
    if (only.length) return only.includes(r.check);
    if (plans.length) return plans.includes(r.plan);
    return argv.includes('--all') || r.limit === undefined;   // the ones with a limit of their own are too long for CI
  });
  const limit = Number(get('limit', '300'));
  if (!(limit > 0)) throw new Error('--limit takes seconds');
  const work = folder('work');
  if (!work && !argv.includes('--list')) throw new Error('--work=<scratch folder> is needed');
  if (work && `${work}${sep}`.startsWith(REPO + sep) && !CI) throw new Error('--work must be a scratch folder outside the repo');
  const overlay = folder('overlay');
  if (overlay && !existsSync(overlay)) throw new Error(`no overlay folder: ${overlay}`);
  return {
    tree, states, rows, limit, work, overlay,
    jobs: Math.min(Math.max(1, Math.floor(Number(get('jobs', '3'))) || 1), CI ? 8 : 3),
    ref: get('ref', 'HEAD'),
    launcher: resolve(get('launcher', join(REPO, 'tools/godot-run.sh'))),
    notes: get('notes') ? JSON.parse(readFileSync(resolve(get('notes')), 'utf8')) : {},
    again: argv.includes('--again'), list: argv.includes('--list'), table: argv.includes('--table'),
  };
}

async function main(argv) {
  let o;
  try { o = options(argv); } catch (e) { console.error(`run-checks: ${e.message}`); return 2; }
  if (o.list) {
    for (const r of o.rows) console.log(`${r.check}  ${r.plan}  ${r.limit || o.limit} s at most  (${r.nov} s in November)`);
    console.log(`${o.rows.length} check(s) on ${o.states.join(', ')}: ${o.rows.length * o.states.length} run(s), ${o.jobs} at once`);
    return 0;
  }
  if (!BASH) { console.error('run-checks: no bash for the launcher (Git for Windows)'); return 2; }
  mkdirSync(join(o.work, 'logs'), { recursive: true });
  try { o.over = overlayId(o.overlay); o.sha = o.tree ? `the tree ${fwd(o.tree)}` : sh('git', ['rev-parse', `${o.ref}^{commit}`], REPO); } catch (e) { console.error(`run-checks: ${e.message}`); return 2; }
  const file = join(o.work, 'results.json');
  const from = `${o.sha}${o.over ? ` + ${o.over}` : ''}`;   // the results of another commit or overlay are kept apart
  const onDisk = () => (existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {});
  const mine = {};   // what this run has run
  let results = onDisk()[from] || {};
  const write = () => {
    const all = onDisk();   // read again each time: another run may share the folder, and its results stay
    results = all[from] = { ...all[from], ...mine };
    writeFileSync(file, `${JSON.stringify(all, null, 1)}\n`);
    const md = `# Encounter's checks on ${o.tree ? o.sha : o.sha.slice(0, 9)}${o.over ? ` with the overlay ${o.over}` : ''}\n\n${table(o.rows, results, o.states, o.notes)}`;
    writeFileSync(join(o.work, 'table.md'), md);
    return md;
  };
  if (!o.table) {
    try { setPriority(0, constants.priority.PRIORITY_BELOW_NORMAL); } catch { /* not allowed here: normal priority */ }
    for (const s of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.once(s, () => { for (const c of live) stop(c); process.exit(143); });
    const dirs = {};
    try { for (const s of o.states) dirs[s] = o.tree || await makeTree(o, s); } catch (e) { console.error(`run-checks: ${e.message}`); return 2; }
    const jobs = [];
    for (const r of o.rows) {
      for (const s of o.states) {
        const id = `${s}/${r.check}`;
        if (results[id] && !o.again) continue;
        jobs.push(async () => {
          const log = join(o.work, 'logs', `${s}-${r.check}${o.over ? `-${o.over}` : ''}.txt`);
          const x = await engine(o, join(o.work, 'run-data', `${s}-${r.check}`), log, ['--path', fwd(dirs[s]), '--script', `res://sim/director/tools/${r.check}.gd`], r.limit || o.limit);
          const got = { ...read(x.text, x.code, r.verdict !== false), code: x.code, secs: x.secs };
          mine[id] = got;
          write();
          console.log(`${new Date().toTimeString().slice(0, 8)} ${s} ${r.check}: ${got.status}${got.why ? `, ${got.why}` : ''} (${x.secs} s)`);
        });
      }
    }
    console.log(`${jobs.length} run(s) to do, ${o.jobs} at once`);
    await pool(jobs, o.jobs);
  }
  console.log(`\n${write()}\nwritten to ${join(o.work, 'table.md')}`);
  return o.rows.some((r) => o.states.some((s) => results[`${s}/${r.check}`]?.status !== 'ok')) ? 1 : 0;
}

// ---- its own check: the reading of logs, and a whole run with a stand-in for the launcher that prints what a check would -----------------------------------------------------------------------
async function selfTest() {
  let fails = 0;
  let n = 0;
  const ok = (c, w) => { n += 1; if (!c) { fails += 1; console.log(`FAIL  ${w}`); } };
  const V = 'X Y: 0 check(s) failed';
  ok(read(`ok    a\n${V}\n`, 0).status === 'ok', 'a clean run is ok');
  const one = read('FAIL  a row\nX Y: 1 check(s) failed\n', 1);
  ok(one.status === 'red' && one.fails[0] === 'a row', 'a failed row is red, and kept');
  ok(read('X Y: 2 check(s) failed\n', 0).status === 'red', 'a verdict that counts failures is red, whatever the exit code');
  ok(read(`ok    a\nSCRIPT ERROR: x\n${V}\n`, 0).status === 'broken', 'a script error is broken, whatever the verdict');
  ok(read('ok    a\n', 0).status === 'broken' && read('ok    a\n', 0, false).status === 'ok', 'no verdict line is broken, but for a check that has none');
  ok(read('', 124).why.includes('time limit') && read('', 3).why.includes('compile'), "the launcher's two stops are named");
  ok(read('', 1, false).status === 'red', 'an exit code alone is red');
  const list = JSON.parse(readFileSync(join(HERE, 'director-checks.json'), 'utf8')).checks;
  ok(list.every((r) => existsSync(join(REPO, 'sim/director/tools', `${r.check}.gd`)) && r.why && PLANS.includes(r.plan)), 'every check in the list exists, with a plan and why');
  ok(new Set(list.map((r) => r.check)).size === list.length, 'and none is in it twice');
  if (!BASH) { console.log('run-checks self-test: no bash here, so the whole run is not tested'); return 1; }
  const dir = mkdtempSync(join(tmpdir(), 'run-checks-'));
  const say = [console.log, console.error];
  const quiet = async (a) => { console.log = () => {}; console.error = () => {}; try { return await main(a); } finally { [console.log, console.error] = say; } };
  const quiet2 = async (list) => { console.log = () => {}; console.error = () => {}; try { await Promise.all(list.map((a) => main(a))); } finally { [console.log, console.error] = say; } };
  const said = () => readFileSync(join(dir, 'said.txt'), 'utf8').trim().split('\n');
  const tbl = () => readFileSync(join(dir, 'work', 'table.md'), 'utf8');
  try {
    const names = ['good', 'bad', 'stuck', 'good2', 'good3', 'good4'];
    writeFileSync(join(dir, 'list.json'), JSON.stringify({ checks: names.map((c) => ({ check: c, plan: 'keep', nov: 1, why: 'x' })) }));
    // it says when each started and ended, so the test can count how many ran at once, and see the arguments and the data folder
    writeFileSync(join(dir, 'stand-in.sh'), [`D="${fwd(dir)}"`, 'echo "start $* data $ORB_RUN_DATA" >> "$D/said.txt"', 'sleep 0.5', 'echo "end" >> "$D/said.txt"', 'case "$*" in',
      '  *bad.gd*) echo "FAIL  a row"; echo "X: 1 check(s) failed"; exit 1 ;;', '  *stuck.gd*) exit 124 ;;', '  *) echo "ok    a row"; echo "X: 0 check(s) failed" ;;', 'esac', ''].join('\n'));
    const a = [`--tree=${dir}`, `--work=${join(dir, 'work')}`, `--checks=${join(dir, 'list.json')}`, `--launcher=${join(dir, 'stand-in.sh')}`, '--jobs=2'];
    ok(await quiet(a) === 1, 'a red one makes the whole run exit 1');
    let at = 0;
    let most = 0;
    for (const l of said()) { at += l.startsWith('start') ? 1 : -1; most = Math.max(most, at); }
    ok(most === 2 && said().length === 12, `six checks ran, two at once (${said().length / 2} ran, ${most} at once)`);
    const starts = said().filter((l) => l.startsWith('start'));
    ok(starts.every((l) => l.includes('--fresh --time-limit 300 --headless --path')) && new Set(starts.map((l) => l.split(' data ')[1])).size === 6, 'each headless, with a time limit and a data folder of its own');
    ok(tbl().indexOf('`bad`') < tbl().indexOf('`good`') && tbl().includes('**1 red**') && tbl().includes('**stopped at its time limit**') && tbl().includes('- a row'), 'the table has the red ones first, with what failed');
    ok(await quiet(a) === 1 && said().length === 12, 'a second run starts nothing that has a result');
    const two = a.map((x) => (x.startsWith('--work=') ? `--work=${join(dir, 'shared')}` : x));
    await quiet2([[...two, '--only=good,good2'], [...two, '--only=good3,good4']]);
    ok(Object.keys(Object.values(JSON.parse(readFileSync(join(dir, 'shared', 'results.json'), 'utf8')))[0]).length === 4, 'two runs at once in one folder keep each other\'s results');
    writeFileSync(join(dir, 'said.txt'), `${said().slice(0, 12).join('\n')}\n`);
    ok(await quiet([...a, '--again', '--only=good']) === 0 && said().length === 14, '--again --only runs that one again, and exits 0');
    writeFileSync(join(dir, 'notes.json'), JSON.stringify({ stuck: { class: 'fault', why: 'x' }, bad: { class: 'stale', why: 'y' } }));
    await quiet([...a, '--table', `--notes=${join(dir, 'notes.json')}`]);
    ok(tbl().indexOf('`stuck`') < tbl().indexOf('`bad`') && tbl().includes('**Fault.** x') && tbl().includes('Stale. y') && said().length === 14, 'with notes, faults come before stale ones, and --table starts nothing');
    ok(await quiet(['--states=main']) === 2 && await quiet(['--only=nobody', '--list']) === 2 && await quiet(['--oops']) === 2, 'no scratch folder, an unknown check and an unknown option are refused');
    ok(CI || await quiet([`--work=${join(REPO, 'x')}`, '--table']) === 2, 'a scratch folder inside the repo is refused');
  } finally { try { rmSync(dir, { recursive: true, force: true }); } catch { /* left for the OS */ } }
  console.log(fails ? `run-checks self-test FAILED: ${fails} of ${n}` : `run-checks self-test ok: ${n} checks`);
  return fails ? 1 : 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exitCode = await (process.argv.includes('--self-test') ? selfTest() : main(process.argv.slice(2)));
