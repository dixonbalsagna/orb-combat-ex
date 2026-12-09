// Do the player's settings survive a real restart of the BUILT PROGRAM (X-20; UI & UX with Tools, 2026-12-01). One run per platform, Windows or Linux.
//   node tools/restart/restart-program-check.mjs [--rev HEAD] [--godot <exe>] [--keep] [--out <file>]
// What it does, on a SCRATCH copy of the commit (git archive; the working tree is not read): adds UI's restart check (ui/tools/restart_check_core.gd, which the program's export leaves out) and a probe
// (an autoload, scratch only, never in the game) that adds it when the command line says --phase=save or --phase=check; exports the host's desktop preset (release, as a player's build is); then starts the
// PROGRAM twice, headless, on one data folder of its own (tools/smoke isolatedEnv: never a player's). The first run changes settings through the game's own screens, rebinds a key, picks start-menu
// choices, starts a match and closes with the pause menu's Quit; the second is a new process that reads them back and checks they are in force. A program ignores --script, which is why the check goes in.
// The record is written clean of folder paths. Nothing is uploaded. Every Godot (the import, the export, the program) runs headless at below-normal priority with its data folders moved off the real ones.
import { spawn, spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir, setPriority, constants as osConstants } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { cleanPaths } from '../record-paths.mjs';
import { linkTemplates, userdataEnv } from '../lib/userdata.mjs';
import { logsUnder } from '../crash/crash-check.mjs';
import { templatesNeeded } from '../desktop-local-build.mjs';
import { exportProblems, refusal, tempEnv } from '../lib/export-guard.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
export const CORE_FROM = 'ui/tools/restart_check_core.gd';
export const CORE_AS = 'restart_probe_core.gd';

export const PROBE = `extends Node
## Scratch only (tools/restart/restart-program-check.mjs): never in the game. Asked for a restart phase on the command line, it adds UI's restart check to the running program.
func _ready() -> void:
\tfor a in OS.get_cmdline_user_args():
\t\tif a.begins_with("--phase="):
\t\t\tvar core: Node = load("res://${CORE_AS}").new()
\t\t\tcore.set("use_current_scene", true)   # the program's own start scene is the one under test
\t\t\tget_tree().root.add_child.call_deferred(core)
\t\t\treturn
`;

/** The project.godot text with the probe autoload added. Pure. */
export function withProbe(text) {
  const line = 'RestartProbe="*res://restart_probe.gd"';
  if (/^\[autoload\]/m.test(text)) return text.replace(/^\[autoload\]\s*$/m, `[autoload]\n\n${line}`);
  return text.replace(/\s*$/, '\n') + `\n[autoload]\n\n${line}\n`;
}

/** What one phase said, from the program's output and log together. Pure. => { verdict: number|null, checks: number|null, failLines: string[], dataFolder: string|null } */
export function readPhase(phase, text) {
  const v = text.match(new RegExp(`RESTART ${phase.toUpperCase()}: (\\d+) failed`));
  const c = text.match(new RegExp(`restart_check \\(${phase}\\): (\\d+) checks`));
  const d = text.match(new RegExp(`restart_check \\(${phase}\\): data folder (.+)`));
  const fails = [...new Set(text.split(/\r?\n/).filter((l) => /^FAIL\s/.test(l)).map((l) => l.trim()))];
  return { verdict: v ? Number(v[1]) : null, checks: c ? Number(c[1]) : null, failLines: fails, dataFolder: d ? d[1].trim() : null };
}

/** The last folder name of a data folder path, either slash: the program's own user folder. Pure. */
export function userFolderName(path) {
  return path ? path.replace(/[\\/]+$/, '').split(/[\\/]/).pop() : null;
}

function run(exe, args, env, limitMs, cwd) {
  return new Promise((ok) => {
    const child = spawn(exe, args, { cwd, env, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
    try { setPriority(child.pid, osConstants.priority.PRIORITY_BELOW_NORMAL); } catch { /* gone */ }
    let out = '', stopped = false;
    child.stdout.on('data', (d) => { out += d; }); child.stderr.on('data', (d) => { out += d; });
    const t = setTimeout(() => { stopped = true; try { if (process.platform === 'win32') spawn('taskkill', ['/PID', String(child.pid), '/T', '/F'], { windowsHide: true }); else child.kill('SIGKILL'); } catch { /* gone */ } }, limitMs);
    child.on('error', (e) => { clearTimeout(t); ok({ code: -1, out: String(e), stopped }); });
    child.on('close', (code) => { clearTimeout(t); ok({ code: stopped ? null : (code === null ? -1 : code), out, stopped }); });
  });
}

async function main() {
  const a = process.argv.slice(2);
  const opt = (n, d) => { const i = a.indexOf(n); return i >= 0 && i + 1 < a.length ? a[i + 1] : d; };
  const win = process.platform === 'win32';
  const platform = win ? 'windows' : 'linux';
  const preset = win ? 'Windows Desktop' : 'Linux';
  const { godotExe } = await import(pathToFileURL(join(REPO, 'tools', 'preview', 'preview.mjs')).href);
  const godot = godotExe(opt('--godot'));
  const rev = opt('--rev', 'HEAD');
  const sha = spawnSync('git', ['-C', REPO, 'rev-parse', '--verify', `${rev}^{commit}`], { encoding: 'utf8' }).stdout.trim();
  if (!sha) { console.error(`restart-program-check: "${rev}" is not a commit`); process.exit(2); }
  const scratch = mkdtempSync(join(tmpdir(), 'restart-check-'));
  const tree = join(scratch, 'tree');
  const rows = [];
  const row = (name, ok, detail = '') => { rows.push({ name, ok, detail }); console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${detail ? ': ' + detail : ''}`); };
  try {
    mkdirSync(tree, { recursive: true });
    const tarFile = join(scratch, 'c.tar');
    spawnSync('git', ['-C', REPO, 'archive', '--format=tar', '-o', tarFile, sha]);
    const winTar = join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'tar.exe');
    const x = win && existsSync(winTar) ? spawnSync(winTar, ['-xf', tarFile, '-C', tree]) : spawnSync('tar', ['-xf', tarFile, '-C', tree]);
    if (x.status !== 0) throw new Error('could not unpack the commit');
    copyFileSync(join(tree, ...CORE_FROM.split('/')), join(tree, CORE_AS));
    writeFileSync(join(tree, 'restart_probe.gd'), PROBE);
    writeFileSync(join(tree, 'project.godot'), withProbe(readFileSync(join(tree, 'project.godot'), 'utf8')));
    const buildHome = join(scratch, 'build-home'); mkdirSync(buildHome);
    if (!linkTemplates(buildHome, process.env, { copy: true, only: templatesNeeded([platform]) })) throw new Error('no export templates are installed');
    const buildEnv = userdataEnv(buildHome);
    const imp = await run(godot, ['--headless', '--path', tree, '--import'], buildEnv, 15 * 60 * 1000, tree);
    if (imp.code !== 0) throw new Error('import failed');
    const exp = join(scratch, 'export'); mkdirSync(exp);
    const exe = join(exp, win ? 'orb-combat-ex.exe' : 'orb-combat-ex.x86_64');
    const built = await run(godot, ['--headless', '--path', tree, '--export-release', preset, exe], tempEnv(buildEnv, join(scratch, 'tmp')), 15 * 60 * 1000, tree);
    if (!existsSync(exe)) throw new Error('export failed');
    { const broken = exportProblems(exe, built.out); if (broken.length) throw new Error(refusal(broken)); }
    if (!win) spawnSync('chmod', ['+x', exe]);
    row(`the "${preset}" release export with the check added`, true, `${statSync(exe).size} bytes`);

    const home = join(scratch, 'home'); mkdirSync(home);
    const env = { ...userdataEnv(home), ORB_RUN_DATA: home };
    const folders = [];
    for (const phase of ['save', 'check']) {
      const r = await run(exe, ['--headless', '--', `--phase=${phase}`], env, 7 * 60 * 1000, exp);
      const log = logsUnder(home).map((l) => l.text).sort((p, q) => q.length - p.length);
      // the program's output and its newest log hold the same lines; either may be the only one a platform gives
      const said = readPhase(phase, r.out + '\n' + (log.find((t) => t.includes(`restart_check (${phase})`) || t.includes(`RESTART ${phase.toUpperCase()}`)) || ''));
      folders.push(userFolderName(said.dataFolder));
      row(`${phase === 'save' ? 'first run: settings changed through the game, then closed by its own Quit' : 'second run, a new process: they are all still there and in force'}`,
        said.verdict === 0 && r.code === 0 && !r.stopped,
        `${said.checks ?? 'no'} checks, ${said.verdict ?? 'no verdict'} failed, exit ${r.code}${r.stopped ? ' (stopped at the time limit)' : ''}${said.failLines.length ? ': ' + said.failLines.slice(0, 4).join(' | ') : ''}`);
      if (said.verdict !== 0) break;
    }
    row('both runs used the program\'s own user folder, the same one', folders.length === 2 && !!folders[0] && folders[0] === folders[1], folders.filter(Boolean).join(' then '));
  } catch (e) { row('the check could not run', false, e.message); }
  finally { if (!a.includes('--keep')) { try { rmSync(scratch, { recursive: true, force: true }); } catch { /* left */ } } }
  const failed = rows.filter((r) => !r.ok).length;
  const text = cleanPaths([`# Settings survive a real restart, ${platform} program, commit ${sha.slice(0, 8)} (${new Date().toISOString().slice(0, 10)})`, '', ...rows.map((r) => `- ${r.ok ? 'ok' : 'FAIL'}: ${r.name}${r.detail ? ' (' + r.detail + ')' : ''}`), '', `${failed} failed.`].join('\n'));
  if (opt('--out')) writeFileSync(resolve(opt('--out')), text + '\n');
  console.log(`\nrestart-program-check ${platform}: ${failed} failed`);
  process.exit(failed ? 1 : 0);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
