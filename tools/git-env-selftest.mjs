// A self-test that makes a practice repository must leave every other repository alone, whatever GIT_DIR says (tools/git-env-clean.mjs). Everything here happens in a folder of its own under the temp folder.
import './git-env-clean.mjs';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
let n = 0, bad = 0;
const check = (name, ok, more = '') => { n++; if (!ok) bad++; console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${ok || !more ? '' : ' | ' + more}`); };
const root = mkdtempSync(join(tmpdir(), 'orb-git-env-'));
const git = (dir, ...a) => spawnSync('git', ['-C', dir, '-c', 'user.name=selftest', '-c', 'user.email=selftest@example.invalid', '-c', 'core.autocrlf=false', '-c', 'commit.gpgsign=false', ...a], { encoding: 'utf8' });

/** A repository that stands for the one that must not be touched, the environment that points at it, and everything a test could change in it. */
function decoy(name) {
  const d = join(root, name); mkdirSync(d);
  writeFileSync(join(d, 'mine.txt'), 'mine\n'); git(d, 'init', '-q'); git(d, 'add', 'mine.txt'); git(d, 'commit', '-q', '-m', 'mine');
  const g = join(d, '.git');
  const state = () => createHash('sha1').update([git(d, 'for-each-ref').stdout, git(d, 'rev-parse', 'HEAD').stdout, readFileSync(join(g, 'config'), 'utf8'), readFileSync(join(g, 'index')).toString('base64')].join('\n')).digest('hex');
  // as on the day: a work tree that is somewhere else, and an index of its own that does not match HEAD
  const tree = join(root, name + '-tree'); mkdirSync(tree);
  return { env: { ...process.env, GIT_DIR: g, GIT_WORK_TREE: tree, GIT_INDEX_FILE: join(root, name + '-index') }, state, before: state() };
}

try {
  // 1. every script under tools/ that makes a repository imports the cleaner
  const walk = (dir) => readdirSync(dir, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? (e.name === 'node_modules' ? [] : walk(join(dir, e.name))) : /\.m?js$/.test(e.name) ? [join(dir, e.name)] : []));
  const makers = walk(here).filter((f) => /['"](init|clone)['"]|\bgit init\b/.test(readFileSync(f, 'utf8')));
  const without = makers.filter((f) => !/^import '(\.\/|(\.\.\/)+)git-env-clean\.mjs';/m.test(readFileSync(f, 'utf8'))).map((f) => relative(here, f));
  check(`every script that makes a repository imports git-env-clean.mjs (${makers.length} found)`, makers.length >= 12 && without.length === 0, without.join(', '));

  // 2. a practice repository made under a stray GIT_DIR, with the cleaner and (to show the row can fail) without it
  const child = (withClean, d) => {
    const p = join(root, `practice-${withClean}`); mkdirSync(p); const s = join(root, `child-${withClean}.mjs`);
    writeFileSync(s, `${withClean ? `import ${JSON.stringify(pathToFileURL(join(here, 'git-env-clean.mjs')).href)};\n` : ''}import { spawnSync } from 'node:child_process';\nimport { writeFileSync } from 'node:fs';\n` +
      `const g = (...a) => spawnSync('git', ['-C', ${JSON.stringify(p)}, '-c', 'user.name=selftest', '-c', 'user.email=selftest@example.invalid', '-c', 'commit.gpgsign=false', ...a]);\n` +
      `writeFileSync(${JSON.stringify(join(p, 'map.png'))}, 'x'); g('init', '-q'); g('add', 'map.png'); g('commit', '-q', '-m', 'a picture');\n`);
    spawnSync(process.execPath, [s], { env: d.env, cwd: p });
    return git(p, 'log', '-1', '--format=%s').stdout.trim();
  };
  const one = decoy('decoy-1'), subject = child(true, one);
  check('under a stray GIT_DIR the practice repository gets its commit', subject === 'a picture', subject);
  check('...and the repository GIT_DIR points at is untouched (refs, HEAD, config, index)', one.state() === one.before);
  const two = decoy('decoy-2'); child(false, two);
  check('negative control: without the cleaner that repository IS written to', two.state() !== two.before);

  // 3. the self-test that did it on 2026-12-28, run whole under a stray GIT_DIR
  const three = decoy('decoy-3');
  const run = (env) => spawnSync(process.execPath, [join(here, 'marketing', 'check-shot-list-selftest.mjs')], { env, encoding: 'utf8', timeout: 120000 });
  const plain = run({ ...process.env }), stray = run(three.env);
  const verdict = (r) => `${r.status} ${String(r.stdout).split('\n').filter((l) => /^\s*FAIL|self-test/.test(l)).map((l) => l.replace(/[0-9a-f]{8,}/g, '#').slice(0, 60)).join(';')}`;
  check('check-shot-list-selftest says the same under a stray GIT_DIR as without one', plain.status !== null && verdict(plain) === verdict(stray), `${verdict(plain)} / ${verdict(stray)}`);
  check('...and leaves that repository untouched', three.state() === three.before);
} finally { rmSync(root, { recursive: true, force: true }); }
console.log(bad ? `git env self-test FAILED: ${bad} of ${n}` : `git env self-test ok: ${n} checks`);
process.exit(bad ? 1 : 0);
