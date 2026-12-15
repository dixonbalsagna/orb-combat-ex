import { writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
const repo = process.argv[2];
const m = await import(pathToFileURL(repo + '/tools/orb-state.mjs').href);
const { rows, problems } = m.stateRows(repo);
if (problems.length) { console.error(problems); process.exit(1); }
const keys = m.keysOf(rows);
writeFileSync(process.argv[3], JSON.stringify({ rows: rows.length, keys }));
console.log(rows.length, 'rows', keys.length, 'keys');
