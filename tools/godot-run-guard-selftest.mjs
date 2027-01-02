// Self-test of the launcher's guard on --script runs (tools/godot-run.sh): a run whose script does not compile is stopped at once and exits non-zero; a run that outlives its time limit is stopped and exits 124;
// a good run passes untouched. Stand-in engines (shell scripts) print what Godot prints, so no engine is needed and CI can run it. With ORB_GUARD_REAL_ENGINE=<the Godot console exe> the same cases also run
// against the real engine, in a scratch project of one idle scene and four scripts.   node tools/godot-run-guard-selftest.mjs
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const bash = process.platform === 'win32' ? ['C:/Program Files/Git/bin/bash.exe', 'C:/Program Files/Git/usr/bin/bash.exe'].find((p) => existsSync(p)) : '/bin/bash';
const fwd = (p) => p.split('\\').join('/');

if (!bash) console.log('note: no bash found: the launcher guard was not run');
else {
  const dir = mkdtempSync(join(tmpdir(), 'guard-'));
  try {
    const launcher = fwd(join(HERE, 'godot-run.sh'));
    const engine = (name, body) => { const f = join(dir, name + '.sh'); writeFileSync(f, '#!/bin/bash\n' + body + '\n'); chmodSync(f, 0o755); return fwd(f); };
    const pidOf = (n) => fwd(join(dir, n + '.pid'));
    // what Godot prints for a script that does not compile (stderr), then what it does next: it does not exit
    const compileLines = "echo 'SCRIPT ERROR: Parse Error: Expected expression after \"+\" operator.' >&2\necho '   at: GDScript::reload (res://bad.gd:3)' >&2\necho 'ERROR: Failed to load script \"res://bad.gd\" with error \"Parse error\".' >&2";
    const engines = {
      good: engine('good', 'echo "Godot Engine v4.7.2"; echo "GOOD RAN"; echo "a warning" >&2; exit 0'),
      exit5: engine('exit5', 'echo "ARGS $*"; exit 5'),
      // the failure that sat for 7.7 hours: errors in the log, then the engine runs on and never exits
      compileHang: engine('compileHang', `echo $$ > "${pidOf('compileHang')}"\necho "Godot Engine v4.7.2"\n${compileLines}\nexec sleep 300`),
      // a dependency that does not compile: the script still starts, and would run on
      compileRuns: engine('compileRuns', `echo $$ > "${pidOf('compileRuns')}"\necho 'SCRIPT ERROR: Compile Error: Failed to compile depended scripts.' >&2\necho 'ERROR: Failed to load script "res://pre.gd" with error "Compilation failed".' >&2\nsleep 6\necho "RAN ON"\nexit 0`),
      // no line at all: a script that is not a main loop, the main scene runs and idles
      silentHang: engine('silentHang', `echo $$ > "${pidOf('silentHang')}"\necho "Godot Engine v4.7.2"\nexec sleep 300`),
      slowGood: engine('slowGood', 'echo start; sleep 4; echo FINISHED; exit 0'),
      // the words in the middle of a line, and a warning: neither is a compile failure
      chatty: engine('chatty', 'echo "note: this check reports a Parse Error word inside a sentence"; echo "WARNING: Compilation failed to matter, said nobody" >&2; echo "CHATTY DONE"; exit 0'),
      // a child of the engine that outlives it and holds its output open
      leftover: engine('leftover', '(sleep 25) &\necho "LEFT DONE"\nexit 0'),
      compileShort: engine('compileShort', `${compileLines}\nsleep 1\necho "SHORT DONE"\nexit 0`),
    };
    const go = (exe, args, env = {}) => {
      const t0 = Date.now();
      const r = spawnSync(bash, [launcher, ...args], { encoding: 'utf8', timeout: 60000, env: { ...process.env, GODOT: '', ORB_FRESH: '', ORB_TEMPLATES: '', ORB_GODOT_EXE: exe, ORB_RUN_DATA: fwd(join(dir, 'data')), ORB_RUN_TIMEOUT: '', ORB_RUN_LOGWATCH: '', ORB_TURNSTILE: '0', ...env } });
      return { ...r, secs: (Date.now() - t0) / 1000 };
    };
    // is a stand-in's pid still alive? (its pid is the shell's own, so ask the shell)
    const alive = (n) => !!existsSync(join(dir, n + '.pid')) && spawnSync(bash, ['-c', 'kill -0 "$(cat "$0")" 2>/dev/null', pidOf(n)]).status === 0;
    const S = ['--path', '.', '--script', 'res://x.gd'];

    // 1. a script that did not compile: stopped at once, non-zero, the log passes through, the engine is gone
    const c = go(engines.compileHang, S);
    check('a log that shows a script did not compile stops the engine and exits 3 (not 0, not a hang)', c.status === 3 && c.secs < 30, `${c.status} in ${c.secs}s ${c.stderr}`);
    check('the log still passes through, each stream on its own descriptor, and the reason is named', /Godot Engine/.test(c.stdout) && /Parse Error: Expected expression/.test(c.stderr) && /Failed to load script/.test(c.stderr) && !/Parse Error/.test(c.stdout) && /STOPPED: the log shows a script that did not compile/.test(c.stderr), c.stdout + c.stderr);
    check('the engine process is gone afterwards', !alive('compileHang'));
    const cr = go(engines.compileRuns, S);
    check('a dependency that does not compile ("Compilation failed") stops a run that would have gone on', cr.status === 3 && !/RAN ON/.test(cr.stdout) && cr.secs < 30, `${cr.status} ${cr.stdout}${cr.stderr}`);
    check('...and its process is gone', !alive('compileRuns'));
    check('the short form -s is guarded too', go(engines.compileHang, ['--path', '.', '-s', 'res://x.gd']).status === 3);

    // 2. a run that outlives its time limit: stopped, 124
    const h = go(engines.silentHang, ['--time-limit', '2', ...S]);
    check('--time-limit stops a silent hang and exits 124', h.status === 124 && h.secs < 30 && /STOPPED: the time limit of 2 s/.test(h.stderr), `${h.status} in ${h.secs}s ${h.stderr}`);
    check('...and the engine process is gone', !alive('silentHang'));
    check('--time-limit=N is the same', go(engines.silentHang, ['--time-limit=2', ...S]).status === 124);
    check('ORB_RUN_TIMEOUT sets it too', go(engines.silentHang, S, { ORB_RUN_TIMEOUT: '2' }).status === 124);
    check('the flag beats the variable (0: no limit)', (() => { const r = go(engines.slowGood, ['--time-limit', '0', ...S], { ORB_RUN_TIMEOUT: '1' }); return r.status === 0 && /FINISHED/.test(r.stdout); })());
    check('the variable alone stops a slow run too (negative of the line above)', go(engines.slowGood, S, { ORB_RUN_TIMEOUT: '1' }).status === 124);
    check('the default limit is 7200 seconds, long enough for the longest step measured (31 minutes)', /\$\{ORB_RUN_TIMEOUT:-7200\}/.test(require_text()));
    { const r = go(engines.good, ['--', '--headless', '--path', '.', '--editor', '--quit']); check('engine arguments after a leading -- are refused before anything runs', r.status === 2 && /after a leading --/.test(r.stderr), `${r.status} ${r.stderr}`); }
    { const r = go(engines.good, ['--headless', ...S, '--', '--path', 'x']); check('...and the game\'s own arguments after a later -- still pass', r.status === 0, `${r.status} ${r.stderr}`); }
    check('a limit that is not a number is refused before anything runs', (() => { const r = go(engines.good, ['--time-limit', 'abc', ...S]); return r.status === 2 && /REFUSED/.test(r.stderr) && !/GOOD RAN/.test(r.stdout); })());

    // the copies warning (2026-12-27): counted behind a run, said at the next one, and no run waits for it
    {
      const pad = join(dir, 'pad');
      const whole = (n) => { for (const m of ['docs', 'tools', 'render']) mkdirSync(join(pad, n, m), { recursive: true }); writeFileSync(join(pad, n, 'project.godot'), ''); };
      for (const n of ['a', 'b', 'c', 'd', 'e']) whole(n);
      const note = join(dir, 'q', 'copies-dddddddd.txt');
      const env = { CI: '', GITHUB_ACTIONS: '', ORB_TURNSTILE: '0', ORB_TURNSTILE_HELD: '', ORB_TURNSTILE_DIR: fwd(join(dir, 'q')), CLAUDE_CODE_SESSION_ID: 'dddddddd-4444-4444-8444-dddddddddddd', ORB_SCRATCH: pad, ORB_WORK_ROOT: join(dir, 'work') };
      const first = go(engines.good, S, { ...env, ORB_COPIES_DELAY_MS: '40000' });
      check('copies: the run that starts a count does not wait for it (a count of 40 s, a run far under it), and passes', first.status === 0 && /GOOD RAN/.test(first.stdout) && first.secs < 30, `${first.status} in ${first.secs}s ${first.stderr}`);
      rmSync(note, { force: true });
      go(engines.good, S, env);
      for (let i = 0; i < 120 && !(existsSync(note) && /TOO MANY/.test(readFileSync(note, 'utf8'))); i++) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 500);
      const next = go(engines.good, S, env);
      check('copies: the next run says so, and still runs', next.status === 0 && /GOOD RAN/.test(next.stdout) && /TOO MANY COPIES.*holds 5 whole copies/.test(next.stderr), `${next.status} ${next.stderr}`);
      writeFileSync(note, '');
      const quiet = go(engines.good, S, env);
      check('copies: a fresh note with nothing in it says nothing (the control)', quiet.status === 0 && !/TOO MANY COPIES/.test(quiet.stderr), quiet.stderr);
    }

    // an import that has done its work and does not exit (2026-12-27): ended and counted as done; one that has not written its uid cache is left alone
    {
      const proj = join(dir, 'imp');
      mkdirSync(join(proj, '.godot'), { recursive: true });
      const uid = fwd(join(proj, '.godot', 'uid_cache.bin'));
      const done = engine('importHang', `echo $$ > "${pidOf('importHang')}"\necho "IMPORT WORK"\necho x > "${uid}"\nexec sleep 300`);
      const im = ['--path', fwd(proj), '--import'];
      const h2 = go(done, im, { ORB_IMPORT_STILL: '5', CI: '', GITHUB_ACTIONS: '' });
      check('an import that wrote its uid cache and then sits still is stopped, says so, and exits 0', h2.status === 0 && /IMPORT WORK/.test(h2.stdout) && /did not exit/.test(h2.stderr) && !alive('importHang'), `${h2.status} in ${h2.secs}s ${h2.stderr}`);
      const old = go(engines.slowGood, im, { ORB_IMPORT_STILL: '2', CI: '', GITHUB_ACTIONS: '' });
      check('...and one whose uid cache is from an earlier run is left to finish (the control)', old.status === 0 && /FINISHED/.test(old.stdout) && !/did not exit/.test(old.stderr), `${old.status} ${old.stdout}${old.stderr}`);
    }

    // 3. the negative controls: a good run passes, with its output and its exit code
    const g = go(engines.good, S);
    check('a good run passes: exit 0, its output intact, no stop message', g.status === 0 && /GOOD RAN/.test(g.stdout) && /a warning/.test(g.stderr) && !/STOPPED/.test(g.stderr), `${g.status} ${g.stdout}${g.stderr}`);
    const e = go(engines.exit5, S);
    check('the engine\'s own exit code comes back, and --headless and the arguments are as given', e.status === 5 && /ARGS --headless --path \. --script res:\/\/x\.gd/.test(e.stdout), `${e.status} ${e.stdout}`);
    const ch = go(engines.chatty, S);
    check('the words inside a sentence, and a warning, are not a compile failure', ch.status === 0 && /CHATTY DONE/.test(ch.stdout), `${ch.status} ${ch.stdout}${ch.stderr}`);
    const off = go(engines.compileShort, S, { ORB_RUN_LOGWATCH: '0' });
    check('ORB_RUN_LOGWATCH=0 turns the log watch off (the run then ends as it ends)', off.status === 0 && /SHORT DONE/.test(off.stdout), `${off.status} ${off.stdout}`);
    check('...and the same run, watched, is stopped', go(engines.compileShort, S).status === 3);

    const lo = go(engines.leftover, S);
    check('a child the engine leaves holding its output open does not keep the launcher waiting (at most about 5 s)', lo.status === 0 && /LEFT DONE/.test(lo.stdout) && lo.secs < 20, `${lo.status} in ${lo.secs}s`);

    // 4. what is not guarded keeps the exec path
    const imp = go(engines.compileShort, ['--path', '.', '--import']);
    check('an import (no --script) is not watched: its own exit code, no stop message', imp.status === 0 && /SHORT DONE/.test(imp.stdout) && !/STOPPED/.test(imp.stderr), `${imp.status} ${imp.stdout}${imp.stderr}`);

    // 4b. a time limit that is asked for is kept on every kind of run (2026-12-21: a scene run asked to stop at 360 s ran 1 h 42 min, because only --script runs were guarded)
    const SC = ['--path', '.'];
    const sc = go(engines.silentHang, ['--time-limit', '2', ...SC]);
    check('a SCENE run (no --script) with --time-limit is stopped at the limit: 124, the reason named, the engine gone', sc.status === 124 && sc.secs < 30 && /STOPPED: the time limit of 2 s/.test(sc.stderr) && !alive('silentHang'), `${sc.status} in ${sc.secs}s ${sc.stderr}`);
    check('ORB_RUN_TIMEOUT is kept on a scene run too', go(engines.silentHang, SC, { ORB_RUN_TIMEOUT: '2' }).status === 124);
    check('an import with a limit asked for is stopped by it', go(engines.silentHang, ['--time-limit', '2', '--path', '.', '--import']).status === 124);
    check('a --program run with a limit asked for is stopped by it', go(engines.good, ['--time-limit', '2', '--program', engines.silentHang]).status === 124);
    const scw = go(engines.compileShort, ['--time-limit', '60', ...SC]);
    check('a scene run under a limit is the clock only: the compile lines in its log do not stop it, its own exit comes back', scw.status === 0 && /SHORT DONE/.test(scw.stdout) && !/STOPPED/.test(scw.stderr), `${scw.status} ${scw.stdout}${scw.stderr}`);
    const scg = go(engines.good, ['--time-limit', '30', ...SC]);
    check('a scene run that ends inside its limit passes untouched: exit 0, output intact, no stop message', scg.status === 0 && /GOOD RAN/.test(scg.stdout) && !/STOPPED/.test(scg.stderr), `${scg.status} ${scg.stdout}${scg.stderr}`);
    check('a scene run with no limit asked for has no clock (the 7200 default is for --script runs): a slow run ends as it ends', go(engines.slowGood, SC, { ORB_RUN_TIMEOUT: '' }).status === 0);
    check('--time-limit 0 on a scene run is no limit', go(engines.slowGood, ['--time-limit', '0', ...SC], { ORB_RUN_TIMEOUT: '1' }).status === 0);
    check('a limit that is not a number is refused on a scene run too, before anything runs', (() => { const r = go(engines.good, ['--time-limit', 'abc', ...SC]); return r.status === 2 && /whole seconds/.test(r.stderr) && !/GOOD RAN/.test(r.stdout); })());

    // 4c. the whole tree of the engine (the console build is a wrapper that starts the real one; a tool's OS.create_process starts more). The stand-in's child is `detached`, as Godot's own are: a
    // session of its own on Linux, and on Windows outside Node's kill-with-parent job, which until 2026-12-21 killed the child by itself and hid that the launcher left it alive on Linux
    const treeJs = join(dir, 'tree-stub.mjs');
    writeFileSync(treeJs, "import { spawn } from 'node:child_process';\nimport { writeFileSync } from 'node:fs';\nconst c = spawn(process.execPath, ['-e', 'setInterval(()=>{},1000)'], { stdio: 'ignore', detached: true });\nwriteFileSync(process.env.TREE_OUT, JSON.stringify({ parent: process.pid, child: c.pid }));\nsetInterval(() => {}, 1000);\n");
    const treeEng = engine('treeHang', `exec "${fwd(process.execPath)}" "${fwd(treeJs)}"`);
    const pids = () => { try { return JSON.parse(readFileSync(join(dir, 'tree.json'), 'utf8')); } catch { return null; } };
    const up = (pid) => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };
    const goneBy = (pid, ms) => { const t0 = Date.now(); while (up(pid) && Date.now() - t0 < ms) spawnSync(bash, ['-c', 'sleep 0.3']); return !up(pid); };
    for (const [label, args] of [['a --script run (the limit)', ['--time-limit', '3', ...S]], ['a scene run (the limit)', ['--time-limit', '3', ...SC]]]) {
      rmSync(join(dir, 'tree.json'), { force: true });
      go(treeEng, args, { TREE_OUT: fwd(join(dir, 'tree.json')) });
      const pp = pids();
      check(`the time limit of ${label} stops the engine AND the process it started`, !!pp && goneBy(pp.parent, 8000) && goneBy(pp.child, 8000), JSON.stringify(pp));
      if (pp) for (const k of [pp.parent, pp.child]) { try { process.kill(k, 'SIGKILL'); } catch {} }
    }
    // a TERM to the launcher: the stop that a TaskStop or a timeout around it sends
    const termed = (args) => {
      rmSync(join(dir, 'tree.json'), { force: true });
      const r = spawnSync(bash, ['-c', `bash "${launcher}" ${args.join(' ')} > /dev/null 2>&1 &\np=$!\nsleep 3\nkill -TERM $p\nwait $p\necho "launcher exit $?"`], { encoding: 'utf8', timeout: 60000, env: { ...process.env, GODOT: '', ORB_FRESH: '', ORB_TEMPLATES: '', ORB_RUN_TIMEOUT: '', ORB_GODOT_EXE: treeEng, ORB_RUN_DATA: fwd(join(dir, 'data')), TREE_OUT: fwd(join(dir, 'tree.json')) } });
      return { out: r.stdout, pp: pids() };
    };
    const reap = (pp) => { if (pp) for (const k of [pp.parent, pp.child]) { try { process.kill(k, 'SIGKILL'); } catch {} } };
    {
      const { out, pp } = termed(S);
      check('a TERM to the launcher on a --script run reaches the engine AND the process it started', !!pp && goneBy(pp.parent, 8000) && goneBy(pp.child, 8000), `${out} ${JSON.stringify(pp)}`);
      reap(pp);
    }
    {   // the exec path (no --script, nothing asked for): the launcher IS the engine. Under Git Bash the kill takes the tree; on Linux and macOS a TERM reaches what a direct start would get, the engine.
        // No run on this path starts a process of its own: the tools that do (OS.create_process, OS.execute) are all --script runs.
      const { out, pp } = termed(SC);
      const both = process.platform === 'win32';
      check(`a TERM to the launcher on the exec path (a scene run, no limit) reaches the engine${both ? ' AND the process it started' : ''}`, !!pp && goneBy(pp.parent, 8000) && (!both || goneBy(pp.child, 8000)), `${out} ${JSON.stringify(pp)}`);
      reap(pp);
    }
    {   // a script that does not compile, in an engine that has already started something: the log watch's stop takes it too
      const failJs = join(dir, 'tree-fail.mjs');
      writeFileSync(failJs, readFileSync(treeJs, 'utf8') + "console.error('ERROR: Failed to load script \"res://x.gd\" with error \"Parse error\".');\n");
      const failEng = engine('treeFail', `exec "${fwd(process.execPath)}" "${fwd(failJs)}"`);
      rmSync(join(dir, 'tree.json'), { force: true });
      const r = go(failEng, S, { TREE_OUT: fwd(join(dir, 'tree.json')) });
      const pp = pids();
      check('the log watch\'s stop reaches the engine AND the process it started', r.status === 3 && !!pp && goneBy(pp.parent, 8000) && goneBy(pp.child, 8000), `${r.status} ${JSON.stringify(pp)}`);
      reap(pp);
    }

    // 5. a stop of the launcher stops the engine
    const stopped = spawnSync(bash, ['-c', `bash "${launcher}" ${S.join(' ')} > /dev/null 2>&1 &\np=$!\nsleep 3\nkill -TERM $p\nwait $p\necho "launcher exit $?"`], { encoding: 'utf8', timeout: 60000, env: { ...process.env, GODOT: '', ORB_FRESH: '', ORB_TEMPLATES: '', ORB_GODOT_EXE: engines.silentHang, ORB_RUN_DATA: fwd(join(dir, 'data')), ORB_RUN_TIMEOUT: '' } });
    check('a TERM sent to the launcher (a timeout around it, a TaskStop) stops the engine too', /launcher exit 143/.test(stopped.stdout) && !alive('silentHang'), stopped.stdout + stopped.stderr);

    // 5b. a --script that is not a main loop is refused before the engine starts (the engine would put up a message box, even headless)
    {
      const p = join(dir, 'loops');
      mkdirSync(p);
      const put = (n, body) => writeFileSync(join(p, n), body);
      put('tree.gd', 'extends SceneTree\n');
      put('named.gd', '@tool\nclass_name SimThing extends MainLoop # the loop\n');
      put('node.gd', 'extends Node\nfunc _ready() -> void:\n\tpass\n');
      put('bare.gd', 'func f() -> void:\n\tpass\n');
      put('bom.gd', '\uFEFFextends SceneTree\r\n');
      put('child.gd', 'extends "res://node.gd"\n');
      put('childok.gd', "extends 'res://tree.gd'\n");
      put('own.gd', 'extends SimToolBase\n\nclass Inner extends Node:\n\tpass\n');
      const at = ['--path', fwd(p), '--script'];
      const refused = (r) => r.status === 2 && /message box/.test(r.stderr) && !/ARGS/.test(r.stdout);
      const ran5 = (r) => r.status === 5 && /ARGS/.test(r.stdout);
      for (const [n, why] of [['node.gd', 'extends Node'], ['bare.gd', "no 'extends' line"], ['child.gd', 'extends Node']]) {
        const r = go(engines.exit5, [...at, 'res://' + n]);
        check(`${n} is refused before the engine starts, and says ${why}`, refused(r) && r.stderr.includes(why), `${r.status} ${r.stdout}${r.stderr}`);
      }
      check('the short form -s is refused too', refused(go(engines.exit5, ['--path', fwd(p), '-s', 'res://node.gd'])));
      for (const n of ['tree.gd', 'named.gd', 'bom.gd', 'childok.gd', 'own.gd', 'not-there.gd']) {
        const r = go(engines.exit5, [...at, 'res://' + n]);
        check(`${n} goes to the engine`, ran5(r), `${r.status} ${r.stdout}${r.stderr}`);
      }
      check('--check-only compiles a script that is not a main loop (no box on that path)', ran5(go(engines.exit5, ['--check-only', ...at, 'res://node.gd'])));
      check('the same words after -- are the game\'s own arguments, not the engine\'s', ran5(go(engines.exit5, ['--path', fwd(p), '--', '--script', 'res://node.gd'])));
    }

    // 6. the real engine, when one is named
    const real = process.env.ORB_GUARD_REAL_ENGINE;
    if (real && existsSync(real)) {
      const proj = join(dir, 'proj');
      mkdirSync(proj);
      writeFileSync(join(proj, 'project.godot'), 'config_version=5\n\n[application]\nconfig/name="guard"\nrun/main_scene="res://idle.tscn"\n');
      writeFileSync(join(proj, 'idle.tscn'), '[gd_scene format=3]\n\n[node name="Idle" type="Node"]\n');
      writeFileSync(join(proj, 'good.gd'), 'extends SceneTree\nfunc _init() -> void:\n\tprint("GOOD RAN")\n\tquit(0)\n');
      writeFileSync(join(proj, 'bad.gd'), 'extends SceneTree\nfunc _init() -> void:\n\tvar x: int = "not an int" +\n\tprint(x)\n\tquit(0)\n');
      writeFileSync(join(proj, 'dep_bad.gd'), 'extends RefCounted\nfunc f() -> int:\n\treturn undefined_thing + 1\n');
      writeFileSync(join(proj, 'pre.gd'), 'extends SceneTree\nconst D = preload("res://dep_bad.gd")\nfunc _init() -> void:\n\tprint("PRE RAN")\n\tquit(0)\n');
      // a run that never quits. NEVER a script that is not a SceneTree here: the engine answers that with a message box on the PC (2026-12-21); the launcher refuses it, tested above with stand-ins
      writeFileSync(join(proj, 'hang.gd'), 'extends SceneTree\nfunc _init() -> void:\n\tprint("HANG STARTED")\n');
      const rgo = (script, args = []) => go(fwd(real), ['--path', fwd(proj), '--script', 'res://' + script, ...args]);
      const rg = rgo('good.gd');
      check('REAL ENGINE, negative control: a good script passes with its output', rg.status === 0 && /GOOD RAN/.test(rg.stdout), `${rg.status} ${rg.stdout}${rg.stderr}`);
      const rb = rgo('bad.gd');
      check('REAL ENGINE: a script with a parse error exits 3 and the error is in the log', rb.status === 3 && /Parse Error/.test(rb.stderr), `${rb.status} ${rb.stderr}`);
      const rp = rgo('pre.gd');
      check('REAL ENGINE: a script whose dependency does not compile exits 3 (before, it ran on and exited 0; a fast one may print before the stop lands)', rp.status === 3 && /Compilation failed/.test(rp.stderr), `${rp.status} ${rp.stdout}${rp.stderr}`);
      const rh = go(fwd(real), ['--time-limit', '6', '--path', fwd(proj), '--script', 'res://hang.gd']);
      check('REAL ENGINE: a script that never quits (no log line) is stopped by the time limit, 124', rh.status === 124 && rh.secs < 40, `${rh.status} in ${rh.secs}s`);
    } else console.log('note: ORB_GUARD_REAL_ENGINE not set: the real engine was not run');
  } finally { rmSync(dir, { recursive: true, force: true }); }
}
function require_text() { return readFileSync(join(HERE, 'godot-run.sh'), 'utf8'); }
console.log(failed ? `godot launcher guard self-test FAILED: ${failed} of ${ran}` : `godot launcher guard self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
