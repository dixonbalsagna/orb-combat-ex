// Self-test of the turnstile (tools/machine/turnstile.mjs and its place in tools/godot-run.sh): the order of the line, the share, a dead job's place, and real launcher runs with a stand-in engine, so no
// Godot is needed. It uses its own folder and limit; the PC's real line is never touched.   node tools/machine/turnstile-selftest.mjs
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, utimesSync, writeFileSync } from 'node:fs';
import { spawn, spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { AGE_MS, BIG_GB, JOB_GB, RULE, STARVE_MS, UNSEEN_MS, YOUNG_MS, aheadOf, floorOf, jobGB, memoryLines, memoryShort, noteBig, plan, readFirst, readTickets, recentCrashes, statusLines, nobodyNamed, limitOf, GITHUB_LINE, growTo, enginesRunning, mismatchLines } from './turnstile.mjs';
import { openAt, parseBoxes } from './crash-boxes.mjs';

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
{
  const others = [T(1, 'a', 'gate', 1), T(3, 'b', 'normal', 3), T(4, 'c', 'normal', 4)], keep = { session: 'sim', reserve: true };
  check('...and with --reserve one place is kept for it: the others fill the rest, and are never all shut out', plan(others, 3, now, keep).admit.join() === '1,3' && plan(others, 3, now, keep).line.join() === '4' && plan(others, 2, now, keep).admit.length === 1);
  check('...the kept place is its own: its job takes it, and once it holds one the others have all the rest', plan([...others, T(2, 'sim-12', 'normal', 9)], 3, now, keep).admit.join() === '2,1,3' && plan([run(9, 'sim-12'), ...others], 3, now, keep).admit.join() === '1,3');
  check('...with one place in all nothing is kept, and what an older command wrote (only) means the same', plan(others, 1, now, keep).admit.join() === '1' && plan(others, 3, now, { session: 'sim', only: true }).admit.join() === '1,3');
}

// ---- waiting counts (pure)
{
  const at = STARVE_MS + 100000, W = (pid, s, cls, waited, rule = RULE) => ({ ...T(pid, s, cls, at - waited), rule });
  const goes = (list, first = null) => plan([run(90, 'z'), ...list], 2, at, first).admit.join();
  for (const cls of ['normal', 'short']) check(`a ${cls} job that has waited 20 minutes goes before a newer gate`, goes([W(1, 'a', cls, STARVE_MS), W(2, 'b', 'gate', 1000)]) === '1');
  check('...one minute short of that, the gate still goes', goes([W(1, 'a', 'normal', STARVE_MS - 60000), W(2, 'b', 'gate', 1000)]) === '2');
  check('those that have waited go in order of arrival, whatever their class', plan([run(90, 'z'), W(1, 'a', 'short', STARVE_MS + 10), W(2, 'b', 'normal', STARVE_MS + 500), W(3, 'c', 'gate', 1000)], 4, at).admit.join() === '2,1,3');
  check('...and are not held back by their session\'s share', plan([run(1, 'a'), run(2, 'a'), run(3, 'b'), W(4, 'a', 'normal', STARVE_MS), W(5, 'b', 'gate', 1000)], 4, at).admit.join() === '4');
  check('the session named to go first is still before them', goes([W(1, 'a', 'normal', STARVE_MS + 5), W(2, 'named-1', 'short', 1000)], { session: 'named' }) === '2');
  check('a ticket from an older turnstile is not moved up: its own job would not agree, and two could wait on each other', goes([W(1, 'a', 'normal', STARVE_MS + 5, 0), W(2, 'b', 'gate', 1000)]) === '2');
}

// ---- memory (pure)
const R = (started) => ({ ...run(1, 'a'), started });
check('with memory to spare a job starts', !memoryShort([R(0)], 8, 4, YOUNG_MS + 1));
check('short of the floor it waits', memoryShort([R(0)], 3.9, 4, YOUNG_MS + 1));
check('with nothing of ours running one goes, whatever the memory', !memoryShort([], 0.1, 4, now));
check('a job that has only just started counts as memory already spoken for', memoryShort([R(now)], 4 + JOB_GB / 2, 4, now + 1) && !memoryShort([R(now)], 4 + JOB_GB / 2, 4, now + YOUNG_MS + 1));
check('a memory that cannot be read, or a floor of 0, holds nothing', !memoryShort([R(0)], null, 4, now) && !memoryShort([R(0)], 1, 0, now));
check('each one ahead in line keeps room for itself: the second goes only if there is room for two', !memoryShort([R(0)], 5.5, 4, YOUNG_MS + 1, 1) && memoryShort([R(0)], 5.5, 4, YOUNG_MS + 1, 2));
check('with nothing running, the first in line goes and the second does not jump it', !memoryShort([], 0.1, 4, now, 0) && memoryShort([], 0.1, 4, now, 1));
const Q = [{ pid: 1, seen: now - UNSEEN_MS - 1 }, { pid: 2, seen: now }, { pid: 3 }, { pid: 4, seen: now }];
check('one that has stopped looking keeps no room; one written by the older turnstile does', aheadOf(Q, [1, 2, 3, 4], 4, now) === 2 && aheadOf(Q, [1, 2, 3, 4], 1, now) === 0);
check('the floor is turnstile.json\'s unless the shell says', floorOf({}) === 4 && floorOf({ ORB_TURNSTILE_MIN_FREE_GB: '0' }) === 0 && floorOf({ ORB_TURNSTILE_MIN_FREE_GB: '6' }) === 6);

// ---- the number, and three places (pure)
check('the limit is turnstile.json\'s unless the shell says, and a number that is no whole number from 1 up is 1', limitOf({}) === JSON.parse(readFileSync(join(HERE, 'turnstile.json'), 'utf8')).limit && limitOf({ ORB_TURNSTILE_LIMIT: '7' }) === 7 && ['0', '-2', '2.5', 'three'].every((v) => limitOf({ ORB_TURNSTILE_LIMIT: v }) === 1));
{
  const pair = [T(1, 'a', 'normal', 1), T(2, 'b', 'gate', 2)];
  check('with three running of three nobody starts, a gate neither', plan([run(7, 'x'), run(8, 'y'), run(9, 'z'), ...pair], 3, now).admit.length === 0);
  check('...and with two running a short gate passes the run that waits', plan([run(8, 'y'), run(9, 'z'), ...pair], 3, now).admit.join() === '2');
  const t0 = 1e7, full = [run(7, 'x'), run(8, 'y'), run(9, 'z'), T(1, 'a', 'normal', t0 - 7 * 60000), T(2, 'b', 'normal', t0 - 30000)];
  check('status says how full it is, how many wait and how long the first has waited', statusLines(full, 3, t0)[0] === 'Godot jobs: 3 of 3 running, 2 waiting; the first has waited 7 min', statusLines(full, 3, t0)[0]);
  check('...in seconds while that is short', statusLines([T(1, 'a', 'normal', t0 - 30000)], 3, t0)[0] === 'Godot jobs: 0 of 3 running, 1 waiting; the first has waited 30 s');
}

// ---- every engine is a place (pure)
{
  const three = { ...run(10, 'a'), places: 3 }, one = run(10, 'a'), waits = T(1, 'b', 'gate', 1), grow = (list, want = 6, ...more) => growTo(list, 10, want, 3, 1000, ...more);
  check('a job that runs three engines fills three places', plan([three, waits], 3, now).admit.length === 0 && statusLines([three, waits], 3, 1000)[0].startsWith('Godot jobs: 3 of 3 running, 1 waiting') && /x  \(3 engines\)/.test(statusLines([three], 3, 1000).join('\n')));
  check('a runner alone grows to the limit and no further, or to what it wants', grow([one]) === 3 && grow([one], 2) === 2 && grow([one], 1) === 1);
  check('...takes only what is free beside others', grow([one, run(20, 'b')]) === 2 && grow([one, run(20, 'b'), run(30, 'c')]) === 1);
  check('...and leaves a place for a job that would start now', grow([one, waits]) === 2);
  check('...not the place kept for a named session, and none that memory has no room for', grow([one], 3, { session: 'other', reserve: true }) === 2 && grow([one], 3, null, 2, 4) === 1);
  check('...and a process with no ticket of its own is told so', growTo([run(20, 'b')], 10, 3, 3, 1000) === 0);
}

// ---- big jobs (pure)
const P = (pid, ppid, gb, born = '') => ({ pid, ppid, gb, born });
const tree = [P(10, 1, 0.01, '5'), P(11, 10, 0.02, '6'), P(12, 11, 4.5, '7'), P(13, 10, 0.5, '8'), P(20, 1, 0.4, '5'), P(99, 10, 9, '1')];
check('a job holds what its process and everything it started hold', Math.abs(jobGB(tree, 10) - 5.03) < 1e-9 && jobGB(tree, 20) === 0.4, String(jobGB(tree, 10)));
check('...not a process older than its "parent" (a reused number), and a job that is not there is unknown', jobGB(tree, 10) < 9 && jobGB(tree, 77) === null && jobGB(null, 10) === null);
{
  const B = (pid, session, memory, cls = 'gate', arrived = 1) => ({ ...T(pid, session, cls, arrived), memory });
  const list = [run(90, 'z'), B(1, 'a', 5), T(2, 'b', 'normal', 2)];
  check(`a job that says more than ${BIG_GB} GB does not start while another session is named`, plan(list, 4, now, { session: 'sim' }).admit.join() === '2' && plan(list, 4, now, { session: 'sim' }).line.join() === '1');
  check('...it starts as usual when nobody is named', plan(list, 4, now).admit.join() === '1,2');
  check('...and the named session\'s own big job starts', plan([run(90, 'z'), B(1, 'sim-1', 5)], 4, now, { session: 'sim' }).admit.join() === '1');
  check(`...one that says ${BIG_GB} GB or less is like any other`, plan([run(90, 'z'), B(1, 'a', BIG_GB)], 4, now, { session: 'sim' }).admit.join() === '1');
  const live = [{ ...run(10, 'a'), label: 'big.gd' }, { ...run(20, 'b'), label: 'small.gd' }, { ...T(3, 'c', 'gate', 1), label: 'w.gd' }, { ...B(4, 'd', 5), label: 'asks.gd' }];
  const st = statusLines(live, 10, now, { session: 'sim', until: 0 }, tree).join('\n');
  check('status shows what each running job holds', /memory, what\):/.test(st) && /5\.03 GB  big\.gd/.test(st) && /0\.40 GB  small\.gd/.test(st), st);
  check('...marks one past the line that did not say so, and only that one', /big\.gd  \(over 3 GB and did not say so: --memory\)/.test(st) && !/small\.gd  \(over/.test(st), st);
  check('...and says why a big one waits', /asks\.gd  \(wants 5 GB: waits while somebody is named\)/.test(st), st);
  check('with no process list the status is as it was', /for, what\):/.test(statusLines(live, 10, now).join('\n')));
  const m = memoryLines(live, 3, 4, 10, now + YOUNG_MS, null, tree).join('\n');
  check('when the floor holds the line, status names the job that holds the most', /floor is holding 2 waiting; the most is held by pid 10, big\.gd, session a: 5\.03 GB \(all running jobs together 5\.43 GB\)/.test(m), m);
  check('...and says nothing of it when memory is plenty or nobody waits', !/most is held/.test(memoryLines(live, 30, 4, 10, now + YOUNG_MS, null, tree).join()) && !/most is held/.test(memoryLines(live.slice(0, 2), 3, 4, 10, now + YOUNG_MS, null, tree).join()));
}

const dir = mkdtempSync(join(tmpdir(), 'turnstile-'));
const bash = process.platform === 'win32' ? ['C:/Program Files/Git/bin/bash.exe', 'C:/Program Files/Git/usr/bin/bash.exe'].find((p) => existsSync(p)) : '/bin/bash';
try {
  // ---- a dead job holds nothing
  const gone = spawnSync(process.execPath, ['-e', '']).pid;
  const q = join(dir, 'q0');
  spawnSync(process.execPath, ['-e', `require('fs').mkdirSync(${JSON.stringify(fwd(q))})`]);
  writeFileSync(join(q, `${gone}.json`), JSON.stringify(T(gone, 'a', 'gate', 1, 'running')));
  check('a dead process\'s ticket holds no place, and is removed', readTickets(q).length === 0 && readdirSync(q).length === 0);

  // ---- the line in the log
  {
    const d = join(dir, 'qb');
    spawnSync(process.execPath, ['-e', `require('fs').mkdirSync(${JSON.stringify(fwd(d))})`]);
    const live = [{ ...run(10, 'a'), label: 'big.gd' }, { ...run(12, 'b'), label: 'said.gd', memory: 5 }, { ...run(20, 'c'), label: 'small.gd' }];
    const first = noteBig(d, live, tree), again = noteBig(d, live, tree), log = () => readFileSync(join(d, 'big-jobs.log'), 'utf8').trim().split('\n');
    check('a job past the line that did not say so gets one line in the log, once', first.length === 1 && again.length === 0 && log().length === 1 && /^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d  5\.0 GB without --memory  pid 10  session a  big\.gd$/.test(log()[0]), JSON.stringify(log()));
  }

  // ---- naming one to go first, from the command line
  const cli = (...a) => spawnSync(process.execPath, [join(HERE, 'turnstile.mjs'), ...a, '--dir', q], { encoding: 'utf8' });
  const set = cli('first', 'sim', '--reserve', '--minutes', '30');
  check('first <session> says what it did, and status shows it', set.status === 0 && /sim goes first, with one place kept for it/.test(set.stdout) && /goes first: sim, with one place kept for it, until \d\d:\d\d/.test(cli('status').stdout), set.stdout + set.stderr);
  check('it ends by itself when its time is up', readFirst(q, Date.now() + 31 * 60000) === null && readFirst(q) === null);
  cli('first', 'sim');
  check('first --clear takes it away', cli('first', '--clear').status === 0 && readFirst(q) === null);
  const old = cli('first', 'sim', '--only');
  check('the old --only is taken as --reserve and says so', old.status === 0 && /read as --reserve/.test(old.stdout) && readFirst(q).reserve === true, old.stdout);
  cli('first', '--clear');
  check('first with no name is refused', cli('first', '--only').status === 2);
  const at = (session, label) => [{ pid: 1, session, label }];
  check('a name a job has is not warned about, by its start too', nobodyNamed({ session: 'f4930' }, at('f4930939-92a3', 'x.gd')) === null && nobodyNamed({ session: 'tools' }, at('tools', 'copy build')) === null);
  const wrong = nobodyNamed({ session: 'f4930939', reserve: true }, at('tools', 'copy build'));
  check('a name no job has is warned about, with the names there are and, with --reserve, that a place stays empty', /no job waiting or running is under "f4930939"/.test(wrong) && /one place stays empty/.test(wrong) && /tools \(copy build\)/.test(wrong) && !/stays empty/.test(nobodyNamed({ session: 'x' }, [])), wrong);
  const named = cli('first', 'nobody-here');
  check('from the command line it is set all the same, and warned', named.status === 0 && /WARNING: no job/.test(named.stdout) && readFirst(q) !== null, named.stdout);
  cli('first', '--clear');

  // ---- short of memory, the next of it goes by the line: real waiting processes, a figure for the free memory that is changed under them
  {
    const holders = [], waiters = [];
    const until = async (f, ms = 30000) => { const t0 = Date.now(); while (!f() && Date.now() - t0 < ms) await wait(100); return f(); };
    const scene = (name, more = {}) => {
      const d = join(dir, name); spawnSync(process.execPath, ['-e', `require('fs').mkdirSync(${JSON.stringify(fwd(d))})`]);
      const mem = join(dir, `${name}.gb`), free = (gb) => { writeFileSync(`${mem}.tmp`, String(gb)); renameSync(`${mem}.tmp`, mem); };
      const hold = () => { const h = spawn(process.execPath, ['-e', 'setInterval(() => {}, 1e6)'], { stdio: 'ignore' }); holders.push(h); return h; };
      const env = { ...process.env, ORB_FREE_COMMIT_GB: '', ORB_FREE_COMMIT_FILE: mem, ORB_TURNSTILE_MIN_FREE_GB: '4', ORB_TURNSTILE_LIMIT: '10', ...more };
      const queue = async (session, cls, ...extra) => {
        const h = hold(), w = spawn(process.execPath, [join(HERE, 'turnstile.mjs'), 'wait', '--pid', String(h.pid), '--class', cls, '--session', session, '--label', session, '--dir', d, ...extra], { env, stdio: 'ignore' });
        const me = { h, w, in: false }; waiters.push(w);
        w.on('exit', (code) => { me.in = code === 0; });
        await until(() => readTickets(d).some((x) => x.pid === h.pid && x.seen));
        return me;
      };
      free(2.5);
      writeFileSync(join(d, `${hold().pid}.json`), JSON.stringify(T(holders.at(-1).pid, 'r', 'normal', 0, 'running')));
      return { d, free, hold, queue };
    };
    try {
      const a = scene('m-named');
      const short = await a.queue('s-short', 'short'), gate = await a.queue('s-gate', 'gate'), named = await a.queue('s-named', 'normal');
      writeFileSync(join(a.d, 'first.json'), JSON.stringify({ session: 's-named', only: false, until: Date.now() + 600000 }));
      a.free(4.5); await until(() => named.in); await wait(2500);
      check('room for one more: the session named to go first gets it, although it came last', named.in && !gate.in && !short.in, `named ${named.in} gate ${gate.in} short ${short.in}`);
      a.free(5.5); await until(() => gate.in); await wait(2500);
      check('room for the next: a gate gets it before a short job that came first', gate.in && !short.in, `gate ${gate.in} short ${short.in}`);

      const o = scene('m-older'), older = () => JSON.parse(readFileSync(join(o.d, 'memory.json'), 'utf8'));
      const first = await o.queue('s-first', 'gate');
      await until(() => existsSync(join(o.d, 'memory.json')));
      check('while the first in line waits for memory, the figure an older copy reads is under the floor', older().held === true && older().gb < 4 && Date.now() - older().at < 5000, JSON.stringify(older()));
      const second = () => JSON.parse(readFileSync(join(o.d, 'memory-real.json'), 'utf8'));
      check('...in the file the version before this one reads, too', second().held === true && second().gb < 4, JSON.stringify(second()));
      o.free(4.5); await until(() => first.in); await wait(2500);
      check('...and once it is in, that figure is left to go stale', Date.now() - older().at >= 2000, JSON.stringify(older()));

      const w = scene('m-waited');
      const fresh = await w.queue('s-gate', 'gate'), long = await w.queue('s-long', 'normal');
      const file = join(w.d, `${long.h.pid}.json`), ticket = JSON.parse(readFileSync(file, 'utf8'));
      writeFileSync(file, JSON.stringify({ ...ticket, arrived: Date.now() - STARVE_MS - 60000 }));
      w.free(4.5); await until(() => long.in); await wait(2500);
      check('a real waiting job written 21 minutes ago gets the next memory before a gate', long.in && !fresh.in && ticket.rule === RULE, `long ${long.in} gate ${fresh.in} rule ${ticket.rule}`);

      const g = scene('m-big'), naming = join(g.d, 'first.json');
      writeFileSync(naming, JSON.stringify({ session: 's-other', only: false, until: Date.now() + 600000 }));
      g.free(30);
      const asks = await g.queue('s-asks', 'gate', '--memory', '5'), plain = await g.queue('s-plain', 'normal');
      await until(() => plain.in); await wait(2500);
      check('a waiting job that said 5 GB stays out while somebody is named, and others pass it', plain.in && !asks.in && readTickets(g.d).find((x) => x.pid === asks.h.pid)?.seen === 1, `plain ${plain.in} asks ${asks.in}`);
      rmSync(naming, { force: true }); await until(() => asks.in);
      check('...and goes in when the naming ends', asks.in);

      const pf = join(dir, 'procs.json'), n = scene('m-note', { ORB_PROCS_FILE: pf });
      const running = readTickets(n.d)[0];
      writeFileSync(pf, JSON.stringify([P(running.pid, 1, 4.6)]));
      n.free(1);
      await n.queue('s-first', 'gate');
      await until(() => existsSync(join(n.d, 'big-jobs.log')));
      check('the first in line writes down a running job that passed 3 GB unsaid, and stops nothing', /4\.6 GB without --memory  pid \d+  session r /.test(readFileSync(join(n.d, 'big-jobs.log'), 'utf8')) && readTickets(n.d).some((x) => x.pid === running.pid && x.state === 'running'));

      const f = scene('m-full', { ORB_TURNSTILE_LIMIT: '1' }), shown = join(f.d, 'memory-real-2.json');
      f.free(30);
      const holder = readTickets(f.d)[0], waits = await f.queue('s-next', 'normal');
      await until(() => existsSync(shown));
      const figure = JSON.parse(readFileSync(shown, 'utf8'));
      check('with every place taken, the figure an older copy reads is under the floor, so it starts no run over the limit', !waits.in && figure.held === true && figure.gb < 4 && Date.now() - figure.at < 5000, JSON.stringify(figure));
      holders.find((h) => h.pid === holder.pid).kill(); await until(() => waits.in);
      check('...and the waiting one goes in when a place is free', waits.in);

      const given = (more) => spawnSync(process.execPath, ['--input-type=module', '-e', `const m = await import(${JSON.stringify(new URL('./turnstile.mjs', import.meta.url).href)}); console.log(m.enginesAtOnce(6, { dir: ${JSON.stringify(join(dir, 'm-engines'))}, session: 's-runner' }))`], { encoding: 'utf8', timeout: 60000, env: { ...process.env, CI: '', GITHUB_ACTIONS: '', ORB_TURNSTILE: '', ORB_TURNSTILE_HELD: '', ORB_TURNSTILE_LIMIT: '3', ORB_TURNSTILE_MIN_FREE_GB: '0', ...more } }).stdout.trim();
      check('a real runner asking for six engines is given the limit of three', given({}) === '3');
      check('...one under a parent that holds one place runs one at a time, and on CI or with the queue off it runs what it asked for', given({ ORB_TURNSTILE_HELD: '1' }) === '1' && given({ CI: 'true' }) === '6' && given({ ORB_TURNSTILE: '0' }) === '6');

      const b = scene('m-dies');
      const head = await b.queue('s-head', 'gate'), behind = await b.queue('s-behind', 'short');
      head.h.kill(); await until(() => !readTickets(b.d).some((x) => x.pid === head.h.pid));
      b.free(4.5); await until(() => behind.in);
      check('a job that dies at the head of the line does not hold the one behind it', behind.in && !head.in);

      const c = scene('m-deaf'), deaf = c.hold().pid;
      writeFileSync(join(c.d, `${deaf}.json`), JSON.stringify({ ...T(deaf, 's-deaf', 'gate', 1), seen: Date.now() - UNSEEN_MS - 1000 }));
      const next = await c.queue('s-next', 'short');
      c.free(4.5); await until(() => next.in);
      check('one at the head that is alive but has stopped looking is passed over, and keeps its ticket', next.in && readTickets(c.d).some((x) => x.pid === deaf && x.state === 'waiting'));
    } finally { for (const p of [...waiters, ...holders]) p.kill(); await wait(500); }
  }

  if (!bash) console.log('note: no bash found: the launcher was not run');
  else {
    const launcher = fwd(join(HERE, '..', 'godot-run.sh'));
    const eng = join(dir, 'standin.sh');
    writeFileSync(eng, '#!/bin/bash\nfor a in "$@"; do case "$a" in --nap=*) n="${a#--nap=}" ;; --tag=*) t="${a#--tag=}" ;; --code=*) c="${a#--code=}" ;; esac; done\necho "$t start" >> "$ORDER"\nsleep "${n:-1}"\necho "$t end" >> "$ORDER"\necho DONE\nexit "${c:-0}"\n');
    chmodSync(eng, 0o755);
    const order = join(dir, 'order.txt');
    const base = { ...process.env, CI: '', GITHUB_ACTIONS: '', GODOT: '', ORB_FRESH: '', ORB_TEMPLATES: '', ORB_RUN_TIMEOUT: '', ORB_RUN_CLASS: '', ORB_RUN_MEMORY: '', ORB_PROCS_FILE: '', ORB_TURNSTILE_HELD: '', ORB_TURNSTILE: '1', ORB_BOX_CHECK: '0', ORB_CRASH_BOX_XML: '', ORB_TURNSTILE_LIMIT: '1', ORB_TURNSTILE_MIN_FREE_GB: '0', ORB_FREE_COMMIT_GB: '', ORB_TURNSTILE_DIR: fwd(join(dir, 'q')), ORB_GODOT_EXE: fwd(eng), ORB_RUN_DATA: fwd(join(dir, 'data')), ORDER: fwd(order) };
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

    const a = start('a', 10);
    await until(() => lines().includes('a start'));
    const b = start('b', 1, ['--time-limit', '4']);                    // waits longer than its own limit
    await until(() => /in line/.test(b.err()));
    const g = start('g', 1, ['--class', 'gate']);
    await until(() => /in line/.test(g.err()));
    const st = spawnSync(bash, [launcher, '--status'], { encoding: 'utf8', env: base, timeout: 30000 }).stdout;
    check('--status shows who runs and who waits, the gate first', /1 of 1 running, 2 waiting/.test(st) && /s-a/.test(st) && st.indexOf('s-g') > 0 && st.indexOf('s-g') < st.indexOf('s-b'), st);
    const [ra, rb, rg] = await Promise.all([a.done, b.done, g.done]);
    check('a waiting run says its place in one line', (rb.err.match(/waiting for a place: 1st in line \(1 of 1 running; class normal\)/g) || []).length === 1, rb.err);
    check('...and, once, that GitHub is the quicker way; a run that did not wait says nothing of it', rb.err.split(GITHUB_LINE).length === 2 && !ra.err.includes(GITHUB_LINE), rb.err + ra.err);
    check('every run ends well, and waiting does not count against the time limit', ra.code === 0 && rb.code === 0 && rg.code === 0 && /DONE/.test(rb.out), `${ra.code} ${rb.code} ${rg.code} ${rb.err}`);
    check('one at a time, the gate before the normal run that came first', lines().join(',') === 'a start,a end,g start,g end,b start,b end', lines().join(','));

    // a big run says so to the launcher
    rmSync(order, { force: true });
    const named = join(dir, 'q', 'first.json');
    writeFileSync(named, JSON.stringify({ session: 's-other', only: false, until: Date.now() + 600000 }));
    const big = start('big', 0, ['--memory', '5']);
    await until(() => /nobody is named/.test(big.err()) || lines().includes('big start'));
    check('--memory 5 waits while another session is named, and says why', /it said it wants 5 GB, so it starts when nobody is named to go first \(s-other/.test(big.err()) && !lines().includes('big start'), big.err() + lines().join(','));
    rmSync(named, { force: true });
    const rbig = await big.done;
    check('...and runs when the naming ends', rbig.code === 0 && lines().includes('big end'), `${rbig.code} ${rbig.err}`);
    check('--memory that is no number is refused', (() => { const r = spawnSync(bash, [launcher, '--memory', 'lots', '--path', '.'], { encoding: 'utf8', env: base, timeout: 30000 }); return r.status === 2 && /number of GB/.test(r.stderr); })());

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
    // short of memory: a free place is not enough, but with nothing running one always goes
    rmSync(order, { force: true });
    const short = { ORB_TURNSTILE_LIMIT: '3', ORB_TURNSTILE_MIN_FREE_GB: '4', ORB_FREE_COMMIT_GB: '2.5' };
    const m1 = start('m1', 4, [], short);
    await until(() => lines().includes('m1 start'));
    const m2 = start('m2', 0, [], short);
    await until(() => /waiting for memory/.test(m2.err()) || lines().includes('m2 start'));
    check('short of memory, a job with a free place waits and says why', /waiting for memory: 2\.5 GB of committed memory free, floor 4 GB \(1 running\)/.test(m2.err()) && !lines().includes('m2 start'), m2.err() + lines().join(','));
    const [r1, r2] = await Promise.all([m1.done, m2.done]);
    check('...and runs once nothing of ours is running', r1.code === 0 && r2.code === 0 && lines().join(',') === 'm1 start,m1 end,m2 start,m2 end', lines().join(','));

    // a crashed engine is loud and named, on both ways of running it
    const crashEnv = { ...base, ORB_TURNSTILE: '0', ORB_SESSION: 's-crash', ORB_TURNSTILE_DIR: fwd(join(dir, 'qc')) };
    const ran1 = (code, script, env = {}) => spawnSync(bash, [launcher, '--path', '.', ...(script ? ['--script', 'res://probe_x.gd'] : []), '--', '--nap=0', '--tag=c', `--code=${code}`], { encoding: 'utf8', env: { ...crashEnv, ...env }, timeout: 60000 });
    for (const [way, script, what] of [['a --script run', true, 'probe_x.gd'], ['any other run', false, 'a scene run']]) {
      const r = ran1(139, script);
      check(`${way}: a segmentation fault is said, with the run's name, and keeps its code`, r.status === 139 && new RegExp(`CRASH: the engine ended with exit 139 after \\d+ s: a segmentation fault.*The run: ${what}, session s-crash`).test(r.stderr), `${r.status} ${r.stderr}`);
      const ok = ran1(1, script);
      check(`${way}: an ordinary failure is not called a crash`, ok.status === 1 && !/CRASH/.test(ok.stderr), `${ok.status} ${ok.stderr}`);
    }
    if (process.platform === 'win32') { const r = ran1(127, true); check('on Windows, exit 127 from an engine that is there is said as a stop from outside or a crash, never as a proven crash', r.status === 127 && /STOPPED OR CRASHED.*NOT a proven crash.*Stop-Process.*0xC06D007F/.test(r.stderr), r.stderr); }
    const onCi = ran1(139, false, { CI: 'true' });
    check('on CI the engine replaces the shell and nothing is added', onCi.status === 139 && !/CRASH/.test(onCi.stderr), `${onCi.status} ${onCi.stderr}`);
    const log = recentCrashes(join(dir, 'qc'));
    check('every crash is written down with its time, code, run and arguments', log.length >= 2 && log.every((l) => /^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d  exit (139|127)  after \d+ s  (probe_x\.gd|a scene run)  session s-crash  in .+  args: .*--code=/.test(l)), log.join(' | '));
    const seen = spawnSync(process.execPath, [join(HERE, 'turnstile.mjs'), 'status', '--dir', join(dir, 'qc')], { encoding: 'utf8', env: crashEnv, timeout: 30000 }).stdout;
    check('--status lists the day\'s crashes', /crashes in the past day/.test(seen) && /exit 139/.test(seen), seen);

    // a crash box Windows showed and no exit code saw: read from its log after each run, written once, with every run open then (the events here are made up)
    const event = (id, at, exe = 'Godot_v4.7.2-stable_win64.exe', code = '0xc06d007f') => `<Event><System><EventID>26</EventID><TimeCreated SystemTime='${new Date(at).toISOString().replace('Z', '4567Z')}'/><EventRecordID>${id}</EventRecordID></System><EventData><Data Name='Caption'>${exe} - Application Error</Data><Data Name='Message'>The exception unknown software exception (${code}) occurred in the application at location 0x00007FFA00001234.\n</Data></EventData></Event>`;
    const T = Date.parse('2026-01-02T03:04:05.000Z');
    const parsed = parseBoxes(event(7, T) + event(8, T, 'notepad.exe') + event(9, T, 'orb-combat-ex.exe', '0xc0000005'));
    check('a box from the engine or a built game is read with its code and address; another program\'s is not', parsed.map((b) => b.id).join() === '7,9' && parsed[0].at === T && parsed[0].code === '0xc06d007f' && parsed[0].address === '0x00007FFA00001234', JSON.stringify(parsed));
    const open = openAt({ at: T }, [{ s: T - 60000, e: T - 5000, what: 'ended-just-before', session: 'aaaaaaaa1', rc: 0 }, { s: T - 90000, e: T - 60000, what: 'long-done', session: 'b', rc: 0 }, { s: T + 30000, e: T + 40000, what: 'later', session: 'c', rc: 0 }], [{ label: 'still-going', session: 'dddddddd1', started: T - 1000 }, { label: 'started-after', session: 'e', started: T + 30000 }]);
    check('the runs open at that moment are those that ran then or ended just before, and those still running', open.join('; ').replace(/started \d\d:\d\d:\d\d, /g, 'started T, ') === 'ended-just-before (session aaaaaaaa, started T, exit 0); still-going (session dddddddd, started T, still running)', open.join('; '));
    {
      const q = join(dir, 'boxq'), xml = join(dir, 'boxes.xml');   // a folder of its own: the big-job rows' made-up pids (10, 12, 20) are live processes on Linux
      const env = { ...crashEnv, ORB_TURNSTILE_DIR: fwd(q), ORB_BOX_CHECK: '1', ORB_CRASH_BOX_XML: xml };
      writeFileSync(xml, event(41, Date.now()));
      if (process.platform === 'win32') {
        const first = ran1(0, true, env), again = ran1(0, true, env);
        const lines = () => (existsSync(join(q, 'crashes.log')) ? readFileSync(join(q, 'crashes.log'), 'utf8').split('\n').filter(Boolean) : []);   // no log yet fails its row, and the rows after it still run
        check('through the launcher: a box during a run that exits 0 is said and written down with the run\'s name', first.status === 0 && /A WINDOWS CRASH BOX was shown/.test(first.stderr) && lines().length === 1 && /BOX record 41  Godot_v4\.7\.2-stable_win64\.exe  0xc06d007f at 0x\w+  open then: probe_x\.gd \(session s-crash, started \d\d:\d\d:\d\d, exit 0\)  \(when written down: [\d.]+ GB of memory free/.test(lines()[0]), `${first.status} ${first.stderr}`);
        check('the same box is written once', again.status === 0 && !/CRASH BOX/.test(again.stderr) && lines().length === 1, again.stderr);
        const off = ran1(0, true, { ...env, ORB_TURNSTILE_DIR: fwd(join(dir, 'qoff')), ORB_BOX_CHECK: '0' });
        check('ORB_BOX_CHECK=0 asks nothing', off.status === 0 && !/CRASH BOX/.test(off.stderr), off.stderr);
      }
      writeFileSync(xml, event(42, Date.now() - 3600000));
      const status = spawnSync(process.execPath, [join(HERE, 'turnstile.mjs'), 'status', '--dir', q], { encoding: 'utf8', env, timeout: 30000 }).stdout;
      check('--status finds a box no launched run saw, and says so', /BOX record 42 .*open then: no launched run/.test(readFileSync(join(q, 'crashes.log'), 'utf8')) && /BOX record 42/.test(status), status);
    }
    check('the window starter sets the no-box mode before it starts anything', /SetErrorMode\(0x0003\);[\s\S]{0,400}CreateProcessW\(null, sb/.test(readFileSync(join(HERE, 'window-probe.ps1'), 'utf8')));

    // Windows: a crash puts a box on the screen unless the engine inherits SEM_FAILCRITICALERRORS (1) and SEM_NOGPFAULTERRORBOX (2). Read from a small program in the engine's place; nothing here raises a
    // real fault, as a box that came up anyway would be in front of the PC's owner.
    const csc = 'C:/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe';
    if (process.platform === 'win32' && existsSync(csc)) {
      const exe = join(dir, 'errmode.exe');
      writeFileSync(join(dir, 'errmode.cs'), 'using System; using System.Runtime.InteropServices; class P { [DllImport("kernel32.dll")] static extern uint GetErrorMode(); static void Main() { Console.WriteLine("errmode " + GetErrorMode()); } }');
      const built = spawnSync(csc, ['/nologo', `/out:${exe}`, join(dir, 'errmode.cs')], { encoding: 'utf8', timeout: 60000 });
      const mode = (r) => Number(/errmode (\d+)/.exec(r.stdout || '')?.[1] ?? NaN);
      const ps = (cmd) => spawnSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', cmd], { encoding: 'utf8', env: { ...crashEnv, ORB_GODOT_EXE: fwd(exe) }, timeout: 60000 });
      const q = (s) => "'" + s + "'";
      const outside = mode(ps(`& ${q(exe)}`));
      check('the parent of this test has no such protection of its own', built.status === 0 && (outside & 2) === 0, `${built.status} ${outside}`);
      for (const [way, args] of [['a --script run', ['--path', '.', '--script', 'res://probe_x.gd']], ['any other run', ['--path', '.']]]) {
        const got = mode(ps(`& ${q(bash)} ${q(launcher)} ${args.map(q).join(' ')}`));
        check(`${way}: the engine starts with both set, even when the launcher was started without them`, (got & 3) === 3, String(got));
      }
      check('a Node tool\'s engine inherits both as well', (mode(spawnSync(exe, [], { encoding: 'utf8' })) & 3) === 3);
    } else console.log('note: not Windows (or no csc): the inherited error mode was not read');
    const bad = spawnSync(bash, [launcher, '--class', 'urgent', '--path', '.'], { encoding: 'utf8', env: base, timeout: 30000 });
    check('a class that is none of the three is refused', bad.status === 2 && /gate, normal or short/.test(bad.stderr), bad.stderr);
    {
      const f = join(dir, 'afile'); writeFileSync(f, ''); rmSync(order, { force: true });
      const r = spawnSync(bash, [launcher, '--path', '.', '--script', 'res://x.gd', '--', '--nap=0', '--tag=shut'], { encoding: 'utf8', env: { ...base, ORB_TURNSTILE_DIR: fwd(join(f, 'no')), ORB_TURNSTILE_PATIENCE_MS: '1' }, timeout: 60000 });
      check('a turnstile that cannot work stops the run and says why: no engine starts', r.status === 2 && /gave this run no place \(exit 4\)/.test(r.stderr) && !lines().includes('shut start'), `${r.status} ${r.stderr} ${lines().join(',')}`);
      // the waiting script itself does not run (crashed, or half copied): the launcher does not take that for a place either
      const broken = join(dir, 'broken'); mkdirSync(join(broken, 'machine'), { recursive: true });
      writeFileSync(join(broken, 'godot-run.sh'), readFileSync(launcher)); writeFileSync(join(broken, 'machine', 'turnstile.mjs'), 'process.exit(1);\n');
      const c = spawnSync(bash, [fwd(join(broken, 'godot-run.sh')), '--path', '.', '--script', 'res://x.gd', '--', '--nap=0', '--tag=crash'], { encoding: 'utf8', env: base, timeout: 90000 });
      check('...nor does a waiting script that only crashes', c.status === 2 && /gave this run no place \(exit 1\)/.test(c.stderr) && !lines().includes('crash start'), `${c.status} ${c.stderr} ${lines().join(',')}`);
    }
  }
  // ---- a job is never let go while its ticket says "waiting" (2026-12-28: two were, and four engines ran where three may)
  {
    const d = join(dir, 'let-go'); mkdirSync(d);
    const holders = [], waiters = [];
    const hold = () => { const h = spawn(process.execPath, ['-e', 'setInterval(() => {}, 1e6)'], { stdio: 'ignore' }); holders.push(h); return h; };
    const until = async (g, ms = 60000) => { const t0 = Date.now(); while (!g() && Date.now() - t0 < ms) await wait(100); return g(); };
    const stateOf = (h) => { try { return JSON.parse(readFileSync(join(d, `${h.pid}.json`), 'utf8')); } catch { return null; } };
    const queue = async (more = {}) => {
      const h = hold(), w = spawn(process.execPath, [join(HERE, 'turnstile.mjs'), 'wait', '--pid', String(h.pid), '--session', 'w', '--label', 'w.gd', '--dir', d], { env: { ...process.env, ORB_TURNSTILE_LIMIT: '1', ORB_TURNSTILE_MIN_FREE_GB: '0', ...more }, stdio: ['ignore', 'ignore', 'pipe'] });
      const me = { h, said: '', done: false, code: null }; waiters.push(w);
      w.stderr.on('data', (x) => { me.said += x; });
      w.on('exit', (code) => { me.done = true; me.code = code; });
      await until(() => stateOf(h)?.seen);
      return me;
    };
    try {
      // a ticket that cannot be opened for a moment counts as running: its place is not given away
      const a = hold(); writeFileSync(join(d, `${a.pid}.json`), JSON.stringify(T(a.pid, 'r', 'normal', 0, 'running')));
      const busy = (file, how) => { if (file.endsWith(`${a.pid}.json`)) throw Object.assign(new Error('busy'), { code: 'EBUSY' }); return readFileSync(file, how); };
      const seen = readTickets(d, busy);
      check('a running ticket somebody else has open still holds its place', seen.length === 1 && seen[0].unread && plan([...seen, T(2, 'b', 'gate', 1)], 1, Date.now()).admit.length === 0, JSON.stringify(seen));
      check('...and one that is gone holds nothing', readTickets(d, () => { throw Object.assign(new Error('gone'), { code: 'ENOENT' }); }).length === 0 && readdirSync(d).includes(`${a.pid}.json`));

      const w = await queue();
      rmSync(join(d, `${w.h.pid}.json`), { force: true });
      await until(() => stateOf(w.h), 30000);
      check('a waiting job whose ticket goes is not let go: the ticket is written again, with its turn', !w.done && stateOf(w.h)?.state === 'waiting' && readTickets(d).length === 2, `done ${w.done} ${JSON.stringify(stateOf(w.h))}`);

      writeFileSync(join(d, `${w.h.pid}.json`), '{"pid":');
      await wait(4000);
      check('...nor one whose ticket is spoiled: it is written again', !w.done && stateOf(w.h)?.state === 'waiting', `done ${w.done} ${w.said}`);

      // a lock that stays busy: waited out
      const lock = join(d, 'lock');
      const keep = () => { try { mkdirSync(lock); } catch { /* there */ } try { utimesSync(lock, new Date(), new Date()); } catch { /* next time */ } };
      const hog = setInterval(keep, 100);
      await until(() => /turnstile has trouble/.test(w.said));
      await wait(2000);
      check('a lock that stays busy does not let a job go', !w.done && /turnstile has trouble .*still waiting/.test(w.said) && stateOf(w.h)?.state === 'waiting', w.said);
      // ...and past all patience the job is stopped, told why, and starts nothing
      const p = await (async () => { clearInterval(hog); rmSync(lock, { recursive: true, force: true }); return queue({ ORB_TURNSTILE_PATIENCE_MS: '1' }); })();
      const hog2 = setInterval(keep, 100);
      await until(() => p.done, 90000);
      clearInterval(hog2); rmSync(lock, { recursive: true, force: true });
      check('a turnstile that stays in trouble stops the job (exit 4), says nothing was started, and leaves no ticket', p.done && p.code === 4 && /nothing was started/.test(p.said) && stateOf(p.h) === null, `done ${p.done} code ${p.code} ${p.said}`);
      a.kill(); p.h.kill();
      await until(() => w.done);
      check('...and the one that waited through it all gets its place', w.done && stateOf(w.h)?.state === 'running', JSON.stringify(stateOf(w.h)));
    } finally { for (const x of [...waiters, ...holders]) x.kill(); }
  }

  // ---- the tickets against the engines that run (pure)
  {
    const E = (pid, ppid, engine = '', what = '', born = '') => ({ pid, ppid, gb: 0.1, born, engine, what });
    const gd = 'Godot_v4.exe', con = 'Godot_v4_console.exe';
    const procs = [E(10, 1), E(11, 10), E(12, 11, con, 'a.gd'), E(13, 12, gd, 'a.gd'), E(20, 1), E(21, 20, gd, 'b.gd'), E(30, 1, gd, 'c.gd')];
    const tk = [{ ...run(10, 'aaaa'), label: 'a.gd' }, { ...T(20, 'bbbb', 'normal', 1), label: 'b.gd' }];
    const found = enginesRunning(procs, tk);
    check('the console program and its engine are one engine, under the ticket above them', found.length === 3 && found[0].ticket === tk[0] && found[1].ticket === tk[1] && found[2].ticket === null, JSON.stringify(found.map((e) => [e.pid, e.ticket?.pid])));
    const said = mismatchLines(tk, procs, 3).join('\n');
    check('status says an engine runs under a ticket that says waiting, and one with none', /3 engine\(s\) really running, the tickets count 1 of 3/.test(said) && /engine 21 \(b\.gd\) RUNS UNDER A TICKET THAT SAYS WAITING: pid 20/.test(said) && /engine 30 \(c\.gd\) has NO TICKET/.test(said), said);
    check('...and nothing when they agree, or when processes cannot be read', mismatchLines(tk.slice(0, 1), procs.slice(0, 4), 3, 0).length === 0 && mismatchLines(tk, null, 3).length === 0);
    check('...more engines than a ticket holds, and more than may run at all', /runs 2 engines and holds 1 place/.test(mismatchLines([tk[0]], [E(10, 1), E(14, 10, gd), E(15, 10, gd)], 3).join()) && /2 engines run where 1 may/.test(mismatchLines([{ ...tk[0], places: 2 }], [E(10, 1), E(14, 10, gd), E(15, 10, gd)], 1).join()));
    const idle = [{ ...run(40, 'cccc'), label: 'd.gd', started: 1000 }];
    check('status names a ticket that holds a place with no engine, after a minute of it', /pid 40, session cccc, d\.gd HOLDS A PLACE AND HAS NO ENGINE \(given it 600 s ago\)/.test(mismatchLines(idle, [E(40, 1)], 3, 601000).join('\n')) && mismatchLines(idle, [E(40, 1)], 3, 30000).length === 0);
    check('a parent born after its child is another process with its number', enginesRunning([E(10, 1, '', '', '9'), E(12, 10, gd, '', '5')], tk)[0].ticket === null);
  }

  check('the status of an empty line reads plainly', statusLines([], 10, 0).join() === 'Godot jobs: 0 of 10 running, 0 waiting');
} finally { rmSync(dir, { recursive: true, force: true, maxRetries: 10, retryDelay: 300 }); }
console.log(failed ? `turnstile self-test FAILED: ${failed} of ${ran}` : `turnstile self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
