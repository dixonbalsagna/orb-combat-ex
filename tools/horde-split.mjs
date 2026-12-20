#!/usr/bin/env node
// The two halves of horde_check in Orb's state (CI, 2026-12-20). The whole check took 43 minutes on a slow runner against a 45-minute limit
// (run 50592990543). Each half is a job of its own, and each passes its list to the check's --only switch.
//
//   node tools/horde-split.mjs a     the sections for the first job (every section not named below, so a NEW section lands here by itself)
//   node tools/horde-split.mjs b     the sections for the second job
//
// The list of sections is read from the check itself (its `const SECTIONS`), so none can be left out. It exits 1, printing nothing to stdout,
// if it can't read that list, if a name below is no longer a section, or if a half would be empty.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

// The heaviest sections of run 50592990543, seconds: t30 661, t22 273, t28 192, t16 153, t13 141 (1420 of 2605). The first half keeps the
// other 1185, with the more room of the two, because new sections land there. Re-balance from a log when either job nears its budget.
const SECOND = ['t13', 't16', 't22', 't28', 't30'];

const CHECK = fileURLToPath(new URL('../sim/director/tools/horde_check.gd', import.meta.url));

function fail(why) {
  console.error(`horde-split: ${why}`);
  process.exit(1);
}

const part = process.argv[2];
if (part !== 'a' && part !== 'b') fail('say which half: a or b');
const list = readFileSync(CHECK, 'utf8').match(/^const SECTIONS: Array = \[([^\]]*)\]/m);
if (!list) fail('no `const SECTIONS` line in sim/director/tools/horde_check.gd');
const all = [...list[1].matchAll(/"([a-z0-9_]+)"/g)].map((m) => m[1]);
const gone = SECOND.filter((s) => !all.includes(s));
if (gone.length) fail(`not a section any more: ${gone.join(', ')}`);
const rows = part === 'b' ? all.filter((s) => SECOND.includes(s)) : all.filter((s) => !SECOND.includes(s));
if (!rows.length) fail(`half ${part} is empty`);
process.stdout.write(rows.join(','));
