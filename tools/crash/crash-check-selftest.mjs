// Self-test of the pure parts of tools/crash/crash-check.mjs (Tools, 2026-11-23). node tools/crash/crash-check-selftest.mjs
import { PROBE, REASON, withProbe, readCrash, gameDataFolders } from './crash-check.mjs';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { CONFIG, scanPaths } from '../report-scan.mjs';
let bad = 0, n = 0;
const check = (name, ok, extra) => { n++; if (!ok) { bad++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const p = withProbe('[application]\n\nconfig/name="x"\n');
check('the probe autoload is added once, as a new section when there is none', /\[autoload\]\n\nCrashProbe="\*res:\/\/crash_probe\.gd"/.test(p) && p.split('CrashProbe').length === 2);
check('an existing autoload section gets it too', /\[autoload\]\n\nCrashProbe=.*\nA="/.test(withProbe('[autoload]\nA="*res://a.gd"\n')) || withProbe('[autoload]\nA="*res://a.gd"\n').includes('CrashProbe'));
check('the probe crashes on request and says the reason, and hangs on request, one second in', PROBE.includes(`OS.crash("${REASON}")`) && /while true:/.test(PROBE) && PROBE.includes('create_timer(1.0)') && PROBE.includes('\t'));
check('the probe sets the report logs headless opt-in before anything else (the game logs copy does nothing in a headless run without it)', PROBE.includes('Engine.set_meta("report_logs_headless", true)') && PROBE.indexOf('report_logs_headless') < PROBE.indexOf('get_cmdline_user_args'));
const log = (t) => ({ name: 'godot.log', size: t.length, mtimeMs: 1, text: t });
let r = readCrash({ logs: [log(`Godot Engine v4.7.2.stable\n\nERROR: ${REASON}\n   at: crash (core/core_bind.cpp:349)\n`)], exit: 3221225501 });
check('a crashed run with a log that has the reason reads as died, logged, says why', r.died && r.logged && r.saysWhy && r.versionLine);
r = readCrash({ logs: [], exit: 3221225501 });
check('a crash that left no log reads as logged: false', r.died && !r.logged && !r.saysWhy);
r = readCrash({ logs: [log('Godot Engine v4.7.2.stable\n')], exit: 0 });
check('a clean exit is not a death, and a log without the reason does not say why', !r.died && !r.saysWhy);
// row 7 reads the game's data folders only: a stand-in home also holds the linked export templates (the Linux runner's four "size" findings, run 46830754863)
for (const [name, base, templates] of [['Linux', ['xdg', 'godot'], ['xdg', 'godot', 'export_templates', '4.7.2.stable']], ['Windows', ['appdata', 'Godot'], ['appdata', 'Godot', 'export_templates', '4.7.2.stable']]]) {
  const home = mkdtempSync(join(tmpdir(), 'cc-home-'));
  const data = join(home, ...base, 'app_userdata', 'Orb Combat EX', 'logs'), tpl = join(home, ...templates);
  mkdirSync(data, { recursive: true });
  mkdirSync(tpl, { recursive: true });
  writeFileSync(join(data, 'godot.log'), 'Godot Engine v4.7.2.stable\nok\n');
  writeFileSync(join(tpl, 'a-template.zip'), Buffer.alloc(CONFIG.perFileBytes + 1));
  const folders = gameDataFolders(home);
  const sc = scanPaths(folders, {});
  check(`${name}: the game's data folder is what is scanned, not the export templates beside it`, folders.length === 1 && folders[0].endsWith('app_userdata') && sc.files.length === 1 && sc.findings.length === 0 && scanPaths([home], {}).findings.some((f) => f.rule === 'size'), `${folders.length} ${sc.files.length} ${sc.findings.length}`);
  rmSync(home, { recursive: true, force: true });
}
check('a home with no game data gives no folder, so the row cannot pass on nothing', gameDataFolders(join(tmpdir(), 'cc-none-such')).length === 0 && /folders\.length > 0 && sc\.files\.length > 0 && sc\.findings\.length === 0/.test(readFileSync(new URL('./crash-check.mjs', import.meta.url), 'utf8')));
console.log(`crash-check selftest: ${n} checks, ${bad} failed`);
process.exit(bad ? 1 : 0);
