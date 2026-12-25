// Every switch in the data that is off and has no trial row, by name (Tools, 2026-12-25; the EP, after Orb was told a building "already stops you" while its switch was off and nothing listed it).
//   node tools/off-switches.mjs [tree]          prints them
// desktop-local-build writes the list in the build record and, for Orb's own builds, in build_info.json, which every saved match carries.
// A data file holds far more "false" than switches, so a switch is a false value that is any of: named "enabled" or "on"; at the top of its file; under "features", "switches" or "pieces";
// beside a key that has a trial row; or explained by a "_<its name>" note next to it. A switch written any other way is not found: write its note. An off switch that is a number (0 for none) is not listed.
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';

export const DIRS = ['data', 'ui/data', 'audio/data'];
const BLOCKS = ['features', 'switches', 'pieces'];

const jsonFiles = (root, rel) => !existsSync(join(root, rel)) ? [] : readdirSync(join(root, rel), { withFileTypes: true }).flatMap((e) =>
  e.isDirectory() ? jsonFiles(root, `${rel}/${e.name}`) : e.name.endsWith('.json') && !e.name.endsWith('.schema.json') ? [`${rel}/${e.name}`] : []);

/** The off switches of one file's parsed data, as dotted paths. rowKeys: the set of "<file> <dotted path>" the trial list names. Pure. */
export function offIn(file, data, rowKeys) {
  const beside = new Set([...rowKeys].map((k) => k.slice(0, k.lastIndexOf('.') > k.indexOf(' ') ? k.lastIndexOf('.') : k.indexOf(' '))));
  const out = [];
  const walk = (v, path, parent) => {
    if (v === false) {
      const key = path[path.length - 1], up = path.slice(0, -1);
      if (rowKeys.has(`${file} ${path.join('.')}`)) return;
      if (key === 'enabled' || key === 'on' || path.length === 1 || BLOCKS.includes(up[up.length - 1]) || (up.length && beside.has(`${file} ${up.join('.')}`)) || typeof parent[`_${key}`] === 'string') out.push(path.join('.'));
      return;
    }
    if (v && typeof v === 'object') for (const [k, x] of Object.entries(v)) if (!k.startsWith('_')) walk(x, [...path, k], v);
  };
  walk(data, [], {});
  return out;
}

/** The tree's off switches with no row in `rows` (the trial list's), as "<file>: a, b" lines. A file that is not JSON is named, never skipped silently. */
export function offSwitches(root, rows) {
  const rowKeys = new Set(rows.flatMap((r) => [r, ...(r.more || [])].map((k) => `${k.file || r.file} ${k.path.join('.')}`)));
  const lines = [];
  let count = 0;
  for (const file of DIRS.flatMap((d) => jsonFiles(root, d)).sort()) {
    let data;
    try { data = JSON.parse(readFileSync(join(root, file), 'utf8')); } catch { lines.push(`${file}: NOT READ (not JSON)`); continue; }
    const found = offIn(file, data, rowKeys);
    if (found.length) { lines.push(`${file}: ${found.join(', ')}`); count += found.length; }
  }
  return { lines, count };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const root = resolve(process.argv[2] || fileURLToPath(new URL('..', import.meta.url)));
  const { readList } = await import('./trial-switches.mjs');
  const r = offSwitches(root, readList(root).rows);
  for (const l of r.lines) console.log(l);
  console.log(`off switches with no trial row: ${r.count}`);
  process.exit(r.count ? 0 : 1);
}
