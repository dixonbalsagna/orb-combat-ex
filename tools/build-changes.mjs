// What changed since Orb's previous build (Tools, 2026-12-06; the EP's job 2 of the alpha brief): every switch that differs from the previous Orb build, each with its plain-words line.
//   node tools/build-changes.mjs <previous build folder or record> <this build folder or record> [--repo <the repository whose history holds both commits>]      prints the list; exit 1 when a changed switch has no line
// A build's record (build-record.txt, written by tools/desktop-local-build.mjs) names the commit it was made from and, in the line "build_info.json names the switches changed", the trial switches
// and feature switches the build holds. Two records give the difference with nobody typing it. The words come from DATA the switch's owner keeps: the `what` of a row of tools/trial-switches.json
// (the table at the commit the build was made from; a switch that has left the table is read from the previous build's own commit), and `featureLines` of the same file for a feature switch
// (--feature, such as the developer keys). A changed switch with no line is a problem, and desktop-local-build refuses the build (exit 1) on it. Node built-ins and git only; nothing is built or run.
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = resolve(fileURLToPath(new URL('..', import.meta.url)));
export const RECORD_FILE = 'build-record.txt';
export const TABLE_FILE = 'tools/trial-switches.json';

/** { sha, trial: [ids], features: {name: bool} } from a build record's text; null when the record names no switch list (not a switch build, or an older record). Pure. */
export function switchSetOf(text) {
  const t = String(text || '');
  const m = /build_info\.json names the switches changed:\s*(\{.*\})\s*$/m.exec(t);
  if (!m) return null;
  let j;
  try { j = JSON.parse(m[1]); } catch { return null; }
  const c = /^commit ([0-9a-f]{40})\b/m.exec(t);
  return { sha: c ? c[1] : null, trial: Array.isArray(j.trial) ? j.trial.slice() : [], features: j.features && typeof j.features === 'object' ? { ...j.features } : {} };
}
/** The names a record has ON: its trial switches and its feature switches that are true (a switch Orb's build once took as a trial row and now takes as a feature is the same name). Pure. */
export const onSet = (s) => [...new Set([...s.trial, ...Object.entries(s.features).filter(([, v]) => v === true).map(([k]) => k)])];

/** The difference: { added: [on now, off or absent before], removed: [on before, not now], same: how many are on in both }. Pure. */
export function diffSets(prev, cur) {
  const a = onSet(prev), b = onSet(cur);
  return { added: b.filter((i) => !a.includes(i)), removed: a.filter((i) => !b.includes(i)), same: b.filter((i) => a.includes(i)).length };
}

/** { rows: { id: what }, featureLines: { name: line } } from a table file's text; empty when it is not readable. Pure. */
export function tableLines(text) {
  try {
    const d = JSON.parse(text);
    const rows = {};
    for (const r of Array.isArray(d.rows) ? d.rows : []) if (r && typeof r.id === 'string' && typeof r.what === 'string' && r.what.trim()) rows[r.id] = r.what.trim();
    const fl = {};
    for (const [k, v] of Object.entries(d.featureLines && typeof d.featureLines === 'object' ? d.featureLines : {})) if (typeof v === 'string' && v.trim()) fl[k] = v.trim();
    return { rows, featureLines: fl };
  } catch { return { rows: {}, featureLines: {} }; }
}

/** The list: { lines, missing, same }. `now` and `before` are tableLines of the two commits' tables. Every changed switch needs a line (a row's `what`, or `featureLines` for a feature switch); one without is in `missing`. Pure. */
export function changeList(prev, cur, now, before) {
  const d = diffSets(prev, cur);
  const lines = [], missing = [];
  const clip = (s) => s.replace(/\s+/g, ' ').trim();
  const say = (id, first, second) => first.rows[id] || first.featureLines[id] || second.rows[id] || second.featureLines[id];
  for (const id of d.added) {
    const w = say(id, now, before);
    if (!w) { missing.push(id); continue; }
    lines.push(`+ ${id}: now ON (it was off or absent in the previous build): ${clip(w)}`);
  }
  for (const id of d.removed) {
    const w = say(id, before, now);
    if (!w) { missing.push(id); continue; }
    lines.push(`- ${id}: no longer switched on here (main turns it on now, or the trial was dropped): ${clip(w)}`);
  }
  return { lines, missing, same: d.same };
}
/** The newest build record in `dir`'s subfolders that holds a switch list, other than the commit `curSha`: { folder, record, set } or null. */
export function findPrevious(dir, curSha) {
  if (!existsSync(dir)) return null;
  const found = [];
  for (const n of readdirSync(dir)) {
    const rec = join(dir, n, RECORD_FILE);
    if (!existsSync(rec)) continue;
    const set = switchSetOf(readFileSync(rec, 'utf8'));
    if (!set || !set.sha || (curSha && set.sha.startsWith(String(curSha).slice(0, 8)))) continue;
    found.push({ folder: join(dir, n), record: rec, set, at: statSync(rec).mtimeMs });
  }
  found.sort((a, b) => b.at - a.at);
  return found[0] || null;
}

/** A table's lines at a commit of this repository: tableLines of the file as that commit holds it (empty when the commit does not have it). */
export function tableAt(sha, repo = ROOT) {
  try { return tableLines(execFileSync('git', ['-C', repo, 'show', `${sha}:${TABLE_FILE}`], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })); } catch { return { rows: {}, featureLines: {} }; }
}

const recordPath = (p) => (existsSync(p) && statSync(p).isDirectory() ? join(p, RECORD_FILE) : p);

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const args = process.argv.slice(2);
  const ri = args.indexOf('--repo');
  const repo = ri >= 0 ? resolve(args[ri + 1] || '.') : ROOT;
  const [pa, pb] = args.filter((x, i) => !x.startsWith('--') && args[i - 1] !== '--repo');
  if (!pa || !pb) { console.error('usage: node tools/build-changes.mjs <previous build folder or record> <this build folder or record>'); process.exit(2); }
  const read = (p) => { try { return switchSetOf(readFileSync(recordPath(resolve(p)), 'utf8')); } catch { return null; } };
  const prev = read(pa), cur = read(pb);
  if (!prev || !cur || !prev.sha || !cur.sha) { console.error('build-changes: a record is missing, or names no switch list or commit'); process.exit(2); }
  const r = changeList(prev, cur, tableAt(cur.sha, repo), tableAt(prev.sha, repo));
  console.log(`what changed since the previous Orb build (${prev.sha.slice(0, 8)} to ${cur.sha.slice(0, 8)}): ${r.lines.length} switch(es) differ, ${r.same} the same`);
  for (const l of r.lines) console.log(l);
  for (const m of r.missing) console.log(`FAIL ${m} changed and has no plain-words line (its row's \`what\` in ${TABLE_FILE}, or \`featureLines\` for a feature switch)`);
  process.exit(r.missing.length ? 1 : 0);
}
