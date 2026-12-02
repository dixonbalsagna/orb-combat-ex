// Self-test of the Linux first-start kit (tools/first-run/linux-first-start.{mjs,sh}): the record is read, and the script is RUN with a stand-in program in a real archive: right file, wrong file, different
// result, no desktop.   node tools/first-run/linux-first-start-selftest.mjs
import { createHash } from 'node:crypto';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { delimiter, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { kitText, linuxEntry, KIT_NAME, TEMPLATE } from './linux-first-start.mjs';
import { targz } from '../lib/targz.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const SUM = 'a'.repeat(64), H = '0123456789abcdef';
const record = ['Owner-private desktop build', 'commit abc', '', 'file orb-combat-ex-windows-x86_64.zip', 'size 1 bytes', `sha256 ${'b'.repeat(64)}`, 'version 0', 'bench gameplay hash at tick 2400: ffffffffffffffff', '', 'file orb-combat-ex-linux-x86_64.tar.gz', 'size 2 bytes', `sha256 ${SUM}`, 'version 0', `bench gameplay hash at tick 2400: ${H}`, ''].join('\r\n');
const e = linuxEntry(record);
check('the Linux archive\'s own name, checksum and expected result are read from a build record, not the Windows ones', e.archive === 'orb-combat-ex-linux-x86_64.tar.gz' && e.sum === SUM && e.hash === H && e.ticks === '2400', JSON.stringify(e));
const refuses = (t) => { try { linuxEntry(t); return false; } catch { return true; } };
check('a record with no Linux package, no checksum or no result is refused', refuses(record.split('file orb-combat-ex-linux')[0]) && refuses(record.replace(`sha256 ${SUM}`, '')) && refuses(record.replace(`bench gameplay hash at tick 2400: ${H}`, '')));
const template = readFileSync(TEMPLATE, 'utf8');
check('a value that is not the shape it should be is never written into the script', (() => { try { kitText(template, { ...e, archive: 'x"; echo.tar.gz' }); return false; } catch { return true; } })());
const code = template.split('\n').filter((l) => !l.trim().startsWith('#')).join('\n');
check('the script deletes nothing and has no way to send anything', !/(^|[;&|\s])(rm|curl|wget|nc|ssh|scp|sftp)\s/.test(code) && !/https?:\/\//.test(code));
check('it presses no key, records no picture and puts no settings file by the game: the person does everything (RL-302 condition 3)', !/xdotool|--write-movie|override\.cfg|Xvfb/.test(code));

const win = process.platform === 'win32';
const sh = win ? ['C:/Program Files/Git/usr/bin/sh.exe', 'C:/Program Files/Git/bin/sh.exe'].find((p) => existsSync(p)) : '/bin/sh';
if (!sh) console.log('note: no sh found: the script itself was not run');
else {
  const dir = mkdtempSync(join(tmpdir(), 'first-start-'));
  const fwd = (p) => p.split('\\').join('/');
  try {
    const archive = 'orb-combat-ex-linux-x86_64.tar.gz';
    // a stand-in program: the bench prints a result; otherwise it leaves a mark that it was opened, then closes as a person would (STAND_STAYS: it stays open, to be closed by the script)
    const program = (hash) => Buffer.from(`#!/bin/sh\ncase "$*" in *--bench*) echo noise; echo "gameplay hash at tick 2400: ${hash}" ;; *) : > "$(dirname "$0")/opened"; [ -n "\${STAND_STAYS:-}" ] && exec sleep 30; exit 0 ;; esac\n`);
    // stand-in screen tools, so the size does not depend on the machine the test runs on
    const tools = join(dir, 'tools'); mkdirSync(tools);
    const screenTools = { xrandr: '#!/bin/sh\n[ -n "${STAND_NO_SIZE:-}" ] && exit 1\necho "Screen 0: minimum 8 x 8, current 1920 x 1080, maximum 32767 x 32767"\n', xdpyinfo: '#!/bin/sh\nexit 1\n' };
    for (const [n, body] of Object.entries(screenTools)) { writeFileSync(join(tools, n), body); try { chmodSync(join(tools, n), 0o755); } catch { /* windows */ } }
    // the person: Enter to open, then what they saw first, and three answers
    const GOOD = '\n1\nn\ny\ny\n';
    const run = (name, { hash = H, want = H, sum = null, display = ':0', input = GOOD, withArchive = true, extra = {} } = {}) => {
      const at = join(dir, name);
      const box = mkdtempSync(at + '-');
      const bytes = targz([{ name: 'game', dir: true, mode: 0o755 }, { name: 'game/orb-combat-ex.x86_64', data: program(hash), mode: 0o755 }]);
      if (withArchive) writeFileSync(join(box, archive), bytes);
      const real = createHash('sha256').update(bytes).digest('hex');
      writeFileSync(join(box, KIT_NAME), kitText(template, { archive, sum: sum || real, hash: want, ticks: '2400' }));
      const env = { ...process.env, PATH: `${tools}${delimiter}${process.env.PATH}`, GITHUB_ACTIONS: '', ORB_FIRST_START_ANY_SYSTEM: '1', ORB_FIRST_START_WAIT: '30', DISPLAY: display, WAYLAND_DISPLAY: '', ...extra };
      const r = spawnSync(sh, [fwd(join(box, KIT_NAME))], { encoding: 'utf8', input, env, timeout: 120000 });
      const unpacked = readdirSync(box).filter((n) => n.startsWith('first-start-') && !n.endsWith('.txt'));
      const result = existsSync(join(box, 'first-start-result.txt')) ? readFileSync(join(box, 'first-start-result.txt'), 'utf8').trim() : '';
      const opened = unpacked.length > 0 && existsSync(join(box, unpacked[0], 'game', 'opened'));
      return { r, out: `${r.stdout}${r.stderr}`, result, unpacked, opened, real, box };
    };
    const a = run('good');
    check('the right file: the test runs, the person closes the game, and the one line holds what G23 records (RL-324)', a.r.status === 0 && a.opened && a.result === `G23 first start | archive sha256 ${a.real} | bench ${H} (same) | screen 1920x1080 | first screen: list of modes | fight or flashing before the warning: no | warning after Against the computer: yes | closed with Back, Quit, Close the game, no start: yes | game ended: by itself | a Linux x86_64 desktop`, `${a.r.status} [${a.result}] ${a.out}`);
    const run2 = run('runner', { extra: { GITHUB_ACTIONS: 'true' } });
    check('on an online build machine the line says so, and cannot pass for a person\'s G23 record', run2.r.status === 0 && /\| an online build machine, no person: not a G23 record$/.test(run2.result) && !/desktop/.test(run2.result), run2.result);
    check('the person is told to choose Against the computer, not to start, and to leave by Back, Quit, Close the game', /Choose {2}Against the computer\./.test(a.out) && /Do NOT choose {2}I understand, start/.test(a.out) && /Back, {2}then {2}Quit, {2}then {2}Close the game/.test(a.out), a.out);
    const s = run('stays', { extra: { STAND_STAYS: '1', ORB_FIRST_START_WAIT: '2' }, input: '\n2\ny\nn\nn\n' });
    check('a game left open is closed by the script, and the line says that and what was answered', s.r.status === 0 && /first screen: warning with a start button \| fight or flashing before the warning: yes \| warning after Against the computer: no \| closed with Back, Quit, Close the game, no start: no \| game ended: closed by this script after 2 seconds/.test(s.result), s.result);
    const z = run('nosize', { extra: { STAND_NO_SIZE: '1' }, input: '2560 x 1440\n\n1\nn\ny\ny\n' });
    check('a desktop that does not say its size: the person types it, and the line says it was typed', /\| screen 2560x1440 as typed \|/.test(z.result), z.result);
    const y = run('nosize2', { extra: { STAND_NO_SIZE: '1' }, input: 'my laptop\n\n' });
    check('only a size is ever written: other typing becomes "not read", and missing answers stay "not answered"', /\| screen not read \| first screen: not answered \|/.test(y.result) && !/laptop/.test(y.result), y.result);
    check('the line to send holds no folder or computer name', a.result !== '' && !a.result.includes(a.box) && !a.result.includes(fwd(a.box)) && !/\/(home|tmp|c)\//i.test(a.result), a.result);
    const w = run('wrong', { sum: SUM });
    check('another file than the one Orb made is not unpacked or run', w.r.status === 1 && /not the file Orb made/.test(w.out) && w.unpacked.length === 0 && w.result === '', w.out);
    const d = run('different', { hash: 'deadbeefdeadbeef', input: '\n1\nn\nn\ny\n' });
    check('a different result and a missing warning are said, not hidden', /\(DIFFERENT\)/.test(d.result) && /warning after Against the computer: no/.test(d.result), d.result);
    const n = run('nodisplay', { display: '', input: '' });
    check('with no desktop the game is not opened and the line says it was not tried', n.r.status === 0 && !n.opened && /first screen: not tried \| fight or flashing before the warning: not tried \| warning after Against the computer: not tried/.test(n.result), `${n.result} ${n.out}`);
    const m = run('missing', { withArchive: false });
    check('with no game file it stops and says which file it needs', m.r.status === 1 && /I cannot find orb-combat-ex-linux/.test(m.out), m.out);
  } finally { rmSync(dir, { recursive: true, force: true }); }
}
console.log(failed ? `linux first start self-test FAILED: ${failed} of ${ran}` : `linux first start self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
