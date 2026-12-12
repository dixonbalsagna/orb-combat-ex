import { pathToFileURL } from 'node:url';
const root = process.argv[2];
const m = await import(pathToFileURL(root + '/tools/trial-switches.mjs').href);
const { rows, problems } = m.readList(root);
if (problems.length) { console.log(problems); process.exit(1); }
const chosen = m.choose(rows, 'all');
for (const l of m.applyRows(root, chosen)) console.log(l);
