// Self-test of tools/lib/export-guard.mjs and of the places that use it (Tools, 2026-12-07). No engine and no browser: the packs are written here, in the engine's own layout.
// The real trap (an export that exits 0 with an empty project.binary) is played with the engine by tools/godot-export-check.mjs.
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { exportProblems, logProblems, packEntries, siteProblems, tempEnv } from './export-guard.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const TOOLS = dirname(HERE);
let failed = 0, ran = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`FAIL ${name}${extra ? `\n  ${extra}` : ''}`); } };

// a pack of format 4: GDPC, version, engine version, flags, file base, directory offset, then (at that offset) the count and each file's name, offset, size, md5, flags
function pack(files) {
  const head = Buffer.alloc(112);
  head.write('GDPC', 0, 'latin1');
  [4, 4, 7, 2, 2].forEach((v, i) => head.writeUInt32LE(v, 4 + i * 4));
  head.writeBigUInt64LE(112n, 24);
  head.writeBigUInt64LE(112n, 32);
  const count = Buffer.alloc(4); count.writeUInt32LE(files.length, 0);
  const rows = files.map(([name, size]) => {
    const len = Math.ceil((name.length + 1) / 4) * 4;
    const b = Buffer.alloc(4 + len + 8 + 8 + 16 + 4);
    b.writeUInt32LE(len, 0); b.write(name, 4);
    b.writeBigUInt64LE(BigInt(size), 4 + len + 8);
    return b;
  });
  return Buffer.concat([head, count, ...rows]);
}
const PAGE = '<!doctype html><script>const GODOT_CONFIG = {}; const engine = new Engine(GODOT_CONFIG);</script>';

const dir = mkdtempSync(join(tmpdir(), 'export-guard-test-'));
try {
  const site = (name, pck, page = PAGE) => {
    const d = join(dir, name); mkdirSync(d);
    writeFileSync(join(d, 'index.html'), page);
    if (pck) writeFileSync(join(d, 'index.pck'), pck);
    return d;
  };
  const good = site('good', pack([['project.binary', 239], ['m.tscn.remap', 94]]));
  const empty = site('empty', pack([['project.binary', 0], ['m.tscn.remap', 94]]));
  const none = site('none', pack([['m.tscn.remap', 94]]));
  const short = site('short', pack([['project.binary', 239]]).subarray(0, 120));
  const junk = site('junk', Buffer.from('not a pack at all, but long enough to be read as a header '.repeat(3)));
  const nopck = site('nopck', null);
  const mock = site('mock', null, '<!doctype html><title>a mock page</title>');

  check('the pack directory is read: the names and their sizes', packEntries(join(good, 'index.pck'))['project.binary'] === 239);
  check('a sound export has no problem', exportProblems(join(good, 'index.html')).length === 0, exportProblems(join(good, 'index.html')).join(' | '));
  check('an empty project.binary (the shared temp file) is a problem', /project\.binary is EMPTY/.test(exportProblems(join(empty, 'index.html')).join()));
  check('a pack with no project.binary is a problem', /has no project\.binary/.test(exportProblems(join(none, 'index.html')).join()));
  check('a pack cut short is a problem', /broken/.test(exportProblems(join(short, 'index.html')).join()));
  check('a file that is no pack is a problem', /broken/.test(exportProblems(join(junk, 'index.html')).join()));
  check('a missing pack is a problem', /there is no pack/.test(exportProblems(join(nopck, 'index.html')).join()));
  check('a missing page is a problem', /wrote no/.test(exportProblems(join(dir, 'nowhere', 'index.html')).join()));
  check('a folder with a page that is not a Godot export is not judged', siteProblems(mock).length === 0);
  check('a served folder is judged by the page asked for, with its query', siteProblems(empty, '/index.html?flashcap=1').length === 1 && siteProblems(good, '/index.html?flashcap=1').length === 0);
  check('a path ending in / means its index.html', siteProblems(empty, '/').length === 1);

  const trap = "ERROR: Couldn't save project.binary at 'T:/tmp/tmpproject.binary'.\n   at: _save_settings_binary\nERROR: Can't open file from path 'T:/tmp/tmpproject.binary'.\n[ DONE ] savepack\n";
  check('the trap\'s own log lines are found', logProblems(trap).length === 2);
  check('a failed-export line is found, colour codes and all', logProblems('\u001b[91mERROR: Project export for preset "Web" failed.\u001b[0m').length === 1);
  check('an ordinary export log is clean (a file it could not open for another reason is not a broken pack)', logProblems("savepack | Storing File: res://project.binary\nERROR: Can't open file from path 'res://x.png'.\n[ DONE ] export\n").length === 0);
  check('a bad log makes a sound-looking pack a problem', exportProblems(join(good, 'index.html'), trap).length === 2);

  const a = tempEnv({ TEMP: 'shared' }, join(dir, 'tmp')), b = tempEnv({ TEMP: 'shared' }, join(dir, 'tmp'));
  check('each export gets its own TEMP, TMP and TMPDIR, all one folder that exists', a.TEMP === a.TMP && a.TMP === a.TMPDIR && existsSync(a.TEMP) && a.TEMP !== b.TEMP);

  const node = (args, env) => spawnSync(process.execPath, args, { encoding: 'utf8', env: env || process.env, timeout: 20000 });   // a refusal that did not happen fails here instead of waiting on a browser
  const cli = (d) => node([join(HERE, 'export-guard.mjs'), join(d, 'index.html')]);
  check('the command exits 0 on a sound export and 1 on a broken one, saying BROKEN EXPORT', cli(good).status === 0 && cli(empty).status === 1 && /BROKEN EXPORT/.test(cli(empty).stderr));

  // the captures: refused before a browser starts (the exit is at once; a run that got to the browser would not end with these words)
  const web = node([join(TOOLS, 'flash', 'capture-web.mjs'), '--dir', empty, '--path', '/index.html?flashcap=1', '--scenario', 'ai', '--out', join(dir, 'out-web'), '--session', 'selftest', '--browser-path', process.execPath]);
  check('capture-web refuses a broken export before it starts a browser', web.status === 2 && /BROKEN EXPORT/.test(web.stderr) && !existsSync(join(dir, 'out-web')), `${web.status} ${String(web.stderr).slice(0, 200)}`);
  const still = node([join(TOOLS, 'machine', 'capture.mjs'), 'still', '--dir', nopck, '--out', join(dir, 'shot.png'), '--session', 'selftest', '--browser-path', process.execPath]);
  check('the still wrapper refuses it too', still.status === 2 && /BROKEN EXPORT/.test(still.stderr), `${still.status} ${String(still.stderr).slice(0, 200)}`);
  const pix = node([join(TOOLS, 'flash', 'run-pixels.mjs'), '--dir', empty, '--out', join(dir, 'out-pix'), '--clip', 'collapse-normal']);
  check('run-pixels refuses it once, before any clip', pix.status === 2 && /BROKEN EXPORT/.test(pix.stderr) && !existsSync(join(dir, 'out-pix')), `${pix.status} ${String(pix.stderr).slice(0, 200)}`);
  const noName = { ...process.env }; delete noName.MERIDIAN_SESSION; delete noName.GITHUB_ACTIONS;
  const clip = node([join(TOOLS, 'flash', 'check-clip.mjs'), '--clip', 'collapse-normal', '--site', empty, '--out', join(dir, 'out-clip')], noName);
  check('check-clip with no session name stops at once and says how to give one', clip.status === 2 && /MERIDIAN_SESSION or pass --session/.test(clip.stderr), `${clip.status} ${String(clip.stderr).slice(0, 200)}`);

  const sh = readFileSync(join(TOOLS, 'godot-run.sh'), 'utf8');
  check('the launcher gives an export its own temp folder, before it starts the engine', /if \[ "\$exporting" = 1 \]; then\n\s+t="\$data\/tmp\/export-\$\$-\$RANDOM"/.test(sh) && sh.indexOf('export TEMP=') < sh.indexOf('exec "$exe"'));
} finally { rmSync(dir, { recursive: true, force: true }); }
console.log(failed ? `export-guard self-test: ${failed} of ${ran} FAILED` : `export-guard self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
