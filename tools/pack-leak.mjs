// What a package must not carry (EP, 2026-12-30): files under net/tools/, .private/, homework/ or docs/ in the pack or the package folder, and an absolute path in one of the package's text files.
// Text packed inside the .pck is not read. The build runs it before it zips; node tools/pack-leak.mjs --self-test
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const NAME = /(^|\/)(net\/tools|\.private|homework|docs)\//;
const PATHS = /(\b[A-Za-z]:\\|\b[A-Za-z]:\/(?!\/)|(?<![\w.~-])\/(home|Users)\/[\w.-])/;
const TEXT = /\.(txt|md|json|cfg|ini|plist|sh|bat|command|desktop)$/i;

/** Problems, as lines: `packed` is the pack's file names, `dir` the package folder. */
export function packLeaks(packed, dir) {
  const files = readdirSync(dir, { recursive: true, withFileTypes: true }).filter((e) => e.isFile()).map((e) => join(e.parentPath, e.name));
  const local = (f) => f.slice(dir.length + 1).split('\\').join('/');
  const out = [...packed, ...files.map(local)].filter((n) => NAME.test(n.replace(/^res:\/\//, ''))).map((n) => `${n}: not to be packed`);
  for (const f of files.filter((x) => TEXT.test(x))) if (PATHS.test(readFileSync(f, 'utf8'))) out.push(`${local(f)}: holds an absolute path`);
  return out;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const root = mkdtempSync(join(tmpdir(), 'pack-leak-'));
  let fails = 0, n = 0;
  const run = (names, file, text) => { const d = join(root, `c${n}`); const f = join(d, file); mkdirSync(dirname(f), { recursive: true }); writeFileSync(f, text); return packLeaks(names, d); };
  const ok = (want, what, ...a) => { const got = run(...a); n += 1; if (got.length !== want) { fails += 1; console.log(`FAIL ${what}: ${got.join(' / ')}`); } };
  ok(0, 'a clean pack', ['res://sim/a.gd', 'res://net/lan_link.gd'], 'README.txt', 'see https://example.com/home/page and res://x\n');
  for (const p of ['net/tools/trial.gd', '.private/a.txt', 'homework/1.md', 'docs/a.md']) ok(1, p, [`res://${p}`], 'README.txt', 'x');
  for (const t of ['C:\\somewhere\\x', 'D:/somewhere/x', '/home/someone/x', '/Users/someone/x']) ok(1, t, [], 'build_info.json', `{"at":${JSON.stringify(t)}}`.replaceAll('\\\\', '\\'));
  rmSync(root, { recursive: true, force: true });
  console.log(fails ? `pack-leak self-test FAILED: ${fails} of ${n}` : `pack-leak self-test ok: ${n} cases`);
  process.exit(fails ? 1 : 0);
}
