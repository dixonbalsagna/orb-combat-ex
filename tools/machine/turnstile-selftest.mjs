// Self-test of the turnstile (tools/machine/turnstile.mjs and its place in tools/godot-run.sh): the order of the line, the share, a dead job's place, and real launcher runs with a stand-in engine, so no
// Godot is needed. It uses its own folder and limit; the PC's real line is never touched.   node tools/machine/turnstile-selftest.mjs
import { chmodSync, existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { spawn, spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { AGE_MS, plan, readFirst, readTickets, statusLines } from './turnstile.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const fwd = (p) => p.split('\\').join('/');
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

// ---- the line (pure)
const T = (pid, session, cls, arrived, state = 'waiting') => ({ pid, session, class: cls, arrived, state, label: 'x', started: arrived });
const run = (pid, s) => T(pid, s, 'normal', 0, 'running');
const now = 1000;
check('no more run than the limit', plan([T(1, 'a', 'normal', 1), T(2, 'b', 'normal', 2), T(3, 'c', 'normal', 3)], 2, now).admit.join() === '1,2');
check('a gate goes first, whoever came before', plan([run(9, 'z'), T(1, 'a', 'normal', 1), T(2, 'b', 'short', 2), T(3, 'c', 'gate', 3)], 2, now).admit.join() === '3');
check('then short before normal', plan([run(9, 'z'), T(1, 'a', 'normal', 1), T(2, 'b', 'short', 2)], 2, now).admit.join() === '2');
check('a normal job that has waited its turn is not kept out by short ones', plan([run(9, 'z'), T(1, 'a', 'normal', 1), T(2, 'b', 'short', 2)], 2, AGE_MS + 5).admit.join() === '1');
check('a session over its share waits behind one under it, though it came first', plan([run(1, 'a'), run(2, 'a'), run(3, 'b'), T(4, 'a', 'normal', 1), T(5, 'b', 'normal', 2)], 4, now).admit.join() === '5');
check('...and still gets a free place when nobody under their share wants it', plan([run(1, 'a'), run(2, 'a'), run(3, 'a'), T(4, 'a', 'normal', 1)], 4, now).admit.join() === '4');
check('one session asking for many shares the places handed out with a second session', plan([1, 2, 3, 4].map((i) => T(i, 'a', 'normal', i)).concat([T(5, 'b', 'normal', 9), T(6, 'b', 'normal', 10)]), 4, now).admit.sort().join() === '1,2,5,6');
check('the line behind them is in order', plan([run(9, 'z'), T(1, 'a', 'normal', 1), T(2, 'a', 'normal', 2)], 1, now).line.join() === '1,2');

const queue = [T(1, 'a', 'gate', 1), T(2, 'sim-12', 'normal', 2)];
check('a session named first goes ahead of a gate, by the start of its id', plan([run(9, 'z'), ...queue], 2, now, { session: 'sim' }).admit.join() === '2');
check('...and others still run beside it', plan(queue, 2, now, { session: 'sim' }).admit.join() === '2,1');
check('...unless it is named --only: then nobody else starts, free places or not', plan(queue, 4, now, { session: 'sim', only: true }).admit.join() === '2' && plan(queue, 4, now, { session: 'sim', only: true }).line.join() === '1');

const dir = mkdtempSync(join(tmpdir(), 'turnstile-'));
const bash = process.platform === 'win32' ? ['C:/Program Files/Git/bin/bash.exe', 'C:/Program Files/Git/usr/bin/bash.exe'].find((p) => existsSync(p)) : '/bin/bash';
try {
  // ---- a dead job holds nothing
  const gone = spawnSync(process.execPath, ['-e', '']).pid;
  const q = join(dir, 'q0');
  spawnSync(process.execPath, ['-e', `require('fs').mkdirSync(${JSON.stringify(fwd(q))})`]);
  writeFileSync(join(q, `${gone}.json`), JSON.stringify(T(gone, 'a', 'gate', 1, 'running')));
  check('a dead process\'s ticket holds no place, and is removed', readTickets(q).length === 0 && readdirSync(q).length === 0);

  // ---- naming one to go first, from the command line
  const cli = (...a) => spawnSync(process.execPath, [join(HERE, 'turnstile.mjs'), ...a, '--dir', q], { encoding: 'utf8' });
  const set = cli('first', 'sim', '--only', '--minutes', '30');
  check('first <session> says what it did, and status shows it', set.status === 0 && /sim goes first, and nobody else starts/.test(set.stdout) && /goes first: sim, and nobody else starts, until \d\d:\d\d/.test(cli('status').stdout), set.stdout + set.stderr);
  check('it ends by itself when its time is up', readFirst(q, Date.now() + 31 * 60000) === null && readFirst(q) === null);
  cli('first', 'sim');
  check('first --clear takes it away', cli('first', '--clear').status === 0 && readFirst(q) === null);
  check('first with no name is refused', cli('first', '--only').status === 2);

  if (!bash) console.log('note: no bash found: the launcher was not run');
  else {
    const launcher = fwd(join(HERE, '..', 'godot-run.sh'));
    const eng = join(dir, 'standin.sh');
    writeFileSync(eng, '#!/bin/bash\nfor a in "$@"; do case "$a" in --nap=*) n="${a#--nap=}" ;; --tag=*) t="${a#--tag=}" ;; esac; done\necho "$t start" >> "$ORDER"\nsleep "${n:-1}"\necho "$t end" >> "$ORDER"\necho DONE\n');
    chmodSync(eng, 0o755);
    const order = join(dir, 'order.txt');
    const base = { ...process.env, CI: '', GITHUB_ACTIONS: '', GODOT: '', ORB_FRESH: '', ORB_TEMPLATES: '', ORB_RUN_TIMEOUT: '', ORB_RUN_CLASS: '', ORB_TURNSTILE_HELD: '', ORB_TURNSTILE: '1', ORB_TURNSTILE_LIMIT: '1', ORB_TURNSTILE_DIR: fwd(join(dir, 'q')), ORB_GODOT_EXE: fwd(eng), ORB_RUN_DATA: fwd(join(dir, 'data')), ORDER: fwd(order) };
    // a Node script starting the launcher straight, as the tools do
    const start = (tag, nap, opts = [], env = {}, script = true) => {
      const p = spawn(bash, [launcher, ...opts, '--path', '.', ...(script ? ['--script', 'res://x.gd'] : []), '--', `--nap=${nap}`, `--tag=${tag}`], { env: { ...base, ORB_SESSION: `s-${tag}`, ...env }, stdio: ['ignore', 'pipe', 'pipe'] });
      let out = '', err = '';
      p.stdout.on('data', (d) => { out += d; }); p.stderr.on('data', (d) => { err += d; });
      const done = new Promise((res) => p.on('close', (code) => res({ code, out, err })));
      return { p, done, err: () => err };
    };
    const lines = () => (existsSync(order) ? readFileSync(order, 'utf8').trim().split(/\r?\n/) : []);
    const until = async (f, ms = 20000) => { const t0 = Date.now(); while (!f() && Date.now() - t0 < ms) await wait(100); return f(); };

    const a = start('a', 5);
    await until(() => lines().includes('a start'));
    const b = start('b', 1, ['--time-limit', '4']);                    // waits longer than its own limit
    await until(() => /in line/.test(b.err()));
    const g = start('g', 1, ['--class', 'gate']);
    await until(() => /in line/.test(g.err()));
    const st = spawnSync(bash, [launcher, '--status'], { encoding: 'utf8', env: base, timeout: 30000 }).stdout;
    check('--status shows who runs and who waits, the gate first', /1 of 1 running, 2 waiting/.test(st) && /s-a/.test(st) && st.indexOf('s-g') > 0 && st.indexOf('s-g') < st.indexOf('s-b'), st);
    const [ra, rb, rg] = await Promise.all([a.done, b.done, g.done]);
    check('a waiting run says its place in one line', (rb.err.match(/waiting for a place: 1st in line \(1 of 1 running; class normal\)/g) || []).length === 1, rb.err);
    check('every run ends well, and waiting does not count against the time limit', ra.code === 0 && rb.code === 0 && rg.code === 0 && /DONE/.test(rb.out), `${ra.code} ${rb.code} ${rg.code} ${rb.err}`);
    check('one at a time, the gate before the normal run that came first', lines().join(',') === 'a start,a end,g start,g end,b start,b end', lines().join(','));

    // a killed job never holds a place
    rmSync(order, { force: true });
    const k = start('k', 60, [], {}, false);                             // a scene run: the exec path
    await until(() => lines().includes('k start'));
    const n = start('n', 1);
    await until(() => /in line/.test(n.err()));
    spawnSync(bash, ['-c', 'kill -KILL "$0" 2>/dev/null', String(readTickets(join(dir, 'q')).find((t) => t.session === 's-k')?.pid)]);
    if (process.platform === 'win32') spawnSync('taskkill', ['/PID', String(readTickets(join(dir, 'q')).find((t) => t.session === 's-k')?.pid), '/T', '/F']); else k.p.kill('SIGKILL');
    const rn = await Promise.race([n.done, wait(30000).then(() => null)]);
    check('a killed job\'s place is taken by the next in line', !!rn && rn.code === 0 && lines().includes('n start'), rn ? rn.err : 'still waiting after 30 s');
    k.p.kill('SIGKILL');

    // what does not queue
    rmSync(order, { force: true });
    const h = start('h', 25);
    await until(() => lines().includes('h start'));
    for (const [tag, why, env] of [['ci', 'on CI', { CI: 'true' }], ['held', 'inside a run that holds a place', { ORB_TURNSTILE_HELD: '1' }], ['off', 'with ORB_TURNSTILE=0', { ORB_TURNSTILE: '0' }], ['standin', 'a stand-in engine (no "godot" in its name), unasked', { ORB_TURNSTILE: '' }]]) {
      const r = await start(tag, 0, [], env).done;
      check(`no waiting ${why}`, r.code === 0 && !/in line/.test(r.err) && !lines().includes('h end'), `${r.code} ${r.err}`);
    }
    await h.done;
    const bad = spawnSync(bash, [launcher, '--class', 'urgent', '--path', '.'], { encoding: 'utf8', env: base, timeout: 30000 });
    check('a class that is none of the three is refused', bad.status === 2 && /gate, normal or short/.test(bad.stderr), bad.stderr);
    check('a turnstile that cannot work lets the run go and says why', (() => { const f = join(dir, 'afile'); writeFileSync(f, ''); const r = spawnSync(bash, [launcher, '--path', '.', '--script', 'res://x.gd', '--', '--nap=0', '--tag=open'], { encoding: 'utf8', env: { ...base, ORB_TURNSTILE_DIR: fwd(join(f, 'no')) }, timeout: 30000 }); return r.status === 0 && /running without it/.test(r.stderr); })());
  }
  check('the status of an empty line reads plainly', statusLines([], 10, 0).join() === 'Godot jobs: 0 of 10 running, 0 waiting');
} finally { rmSync(dir, { recursive: true, force: true, maxRetries: 10, retryDelay: 300 }); }
console.log(failed ? `turnstile self-test FAILED: ${failed} of ${ran}` : `turnstile self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
