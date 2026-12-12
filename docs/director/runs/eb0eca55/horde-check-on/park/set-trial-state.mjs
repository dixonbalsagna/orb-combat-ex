// Puts a checkout's data in the state of Orb's Pile-On build (desktop-local-build --lan --trial), from the repo's own lists: every row of
// tools/trial-switches.json and the build tool's LAN_ROWS. For a throwaway tree only (a CI checkout, a scratch copy): it edits the data files.
//   node set-trial-state.mjs <repo root> <tree>
// Reads every key back and exits 1 if one is wrong. A starting point for Tools (docs/director/pending/horde-check-on/README.md).
import { readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
const [,, repo, tree] = process.argv;
if (!repo || !tree) { console.error('usage: node set-trial-state.mjs <repo root> <tree>'); process.exit(2); }
const lib = (f) => import(pathToFileURL(join(resolve(repo), f)).href);
const T = await lib('tools/trial-switches.mjs');
const B = await lib('tools/desktop-local-build.mjs');
const { rows, problems } = T.loadList(readFileSync(join(tree, T.LIST_FILE), 'utf8'));
if (problems.length) throw new Error(problems.join('; '));
const all = [...T.choose(rows, 'all'), ...B.LAN_ROWS];
for (const row of all) {
  if (row.id === 'lan_play') { const f = join(tree, row.file), r = B.lanFeature(readFileSync(f, 'utf8')); writeFileSync(f, r.text); console.log(`${row.id}: ${r.did}`); } else for (const l of T.applyRows(tree, [row])) console.log(l);
}
const at = (file, path) => path.reduce((o, k) => (o || {})[k], JSON.parse(readFileSync(join(tree, file), 'utf8')));
let n = 0, wrong = 0;
for (const r of all) for (const k of [r, ...(r.more || [])]) { n += 1; if (JSON.stringify(at(k.file || r.file, k.path)) !== JSON.stringify(k.to)) { wrong += 1; console.log(`WRONG ${r.id} ${k.path.join('.')}`); } }
console.log(`read back: ${n} keys, ${wrong} wrong`);
process.exit(wrong || !n ? 1 : 0);
