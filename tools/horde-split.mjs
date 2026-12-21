#!/usr/bin/env node
// The three parts of horde_check in Orb's state (CI, 2026-12-20). The whole check took 43 minutes on a slow runner against a 45-minute limit (run 50592990543), and with Encounter's six
// Pile-On rows on (np-trial-fixes) it runs longer: T1 to T13 about 9 minutes, T14 to T22 about 15, T23 to T47 about 23 (a busy PC, the EP's figures, 2026-12-20). Each part is a job of its own,
// and each passes its list to the check's --only switch.
//
//   node tools/horde-split.mjs a     sections t1 to t13
//   node tools/horde-split.mjs b     sections t14 to t22
//   node tools/horde-split.mjs c     every other section: t23 and up, and any section not named t<number>, so a NEW section lands here by itself (the longest part, with the room)
//
// The list of sections is read from the check itself (its `const SECTIONS`), so none can be left out and none is in two parts. It exits 1, printing nothing to stdout, if it can't read that
// list or if a part would be empty. Re-balance the two boundaries below from a log when a job nears its budget.
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

export const A_LAST = 13;   // part a: t1 .. t13
export const B_LAST = 22;   // part b: t14 .. t22; part c: the rest

const CHECK = fileURLToPath(new URL('../sim/director/tools/horde_check.gd', import.meta.url));

/** The sections of a part ('a', 'b' or 'c') out of the check's own list, in its order. Pure. */
export function partOf(all, part) {
  const num = (s) => { const m = /^t(\d+)$/.exec(s); return m ? Number(m[1]) : null; };
  const which = (s) => { const n = num(s); return n === null ? 'c' : n <= A_LAST ? 'a' : n <= B_LAST ? 'b' : 'c'; };
  return all.filter((s) => which(s) === part);
}

/** The check's own list of sections, from its source text. Pure. null when the line is not there. */
export function sectionsOf(text) {
  const list = text.match(/^const SECTIONS: Array = \[([^\]]*)\]/m);
  return list ? [...list[1].matchAll(/"([a-z0-9_]+)"/g)].map((m) => m[1]) : null;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const fail = (why) => { console.error(`horde-split: ${why}`); process.exit(1); };
  const part = process.argv[2];
  if (part !== 'a' && part !== 'b' && part !== 'c') fail('say which part: a, b or c');
  const all = sectionsOf(readFileSync(CHECK, 'utf8'));
  if (!all) fail('no `const SECTIONS` line in sim/director/tools/horde_check.gd');
  const rows = partOf(all, part);
  if (!rows.length) fail(`part ${part} is empty`);
  process.stdout.write(rows.join(','));
}
