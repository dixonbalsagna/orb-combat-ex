import { pathToFileURL } from 'node:url'; import { readFileSync, writeFileSync } from 'node:fs'; import { join } from 'node:path';
const root = process.argv[2];
const t = await import(pathToFileURL(root + '/tools/trial-switches.mjs').href);
const d = await import(pathToFileURL(root + '/tools/desktop-local-build.mjs').href);
for (const row of d.LAN_ROWS) {
  if (row.id === 'lan_play') { const f = join(root, row.file); const r = d.lanFeature(readFileSync(f, 'utf8')); writeFileSync(f, r.text); console.log('lan_play', r.did); }
  else console.log(t.applyRows(root, [row])[0]);
}
