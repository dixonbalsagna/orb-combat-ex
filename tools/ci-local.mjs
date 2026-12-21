#!/usr/bin/env node
// Runs the CI steps that need no Godot, no browser and no network, locally (Tools, 2026-12-20). A park runs this before it is reported, so the lints that bite only in CI (CI went red on 17e5eeb55 for the
// launch lint, which the `data` job does not hold) are seen first.
//   node tools/ci-local.mjs [--jobs data,flash-selftests,qa,sim] [--timeout 600] [--list]
// It reads .github/workflows/ci.yml: for each named job, every step whose `run:` is ONE line starting `node ` (quoted or not). It skips what cannot run on a PC: a Godot or $variable line, a browser
// (`--require-browser`), the network, the build tools that refuse a working checkout (orb-state, webrtc unpack, the director checks) and the world checks. Each step runs in the cwd, one after
// another, with the time limit; it prints the steps that failed with the lines that look like the cause, and exits 1 if any failed. Run it in a CLEAN CLONE of main with your park applied (some
// steps read the git tree, and a step that edits data must not run in the shared repository: none here does).
import { readFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

export const DEFAULT_JOBS = ['data', 'flash-selftests', 'qa', 'sim'];
const NEEDS_MORE = /\$GODOT|godot-run\.sh|\$\{|\$\(|\$[A-Z_]+|--require-browser|capture\.mjs|gate\.mjs --|orb-state\.mjs \.|webrtc\.mjs unpack|run-checks\.mjs|world-checks\.mjs --run|\bgh |curl |deploy|upload|--run\b/i;

/** The steps of the named jobs that this tool runs, from ci.yml's text: [{ job, cmd }], and the ones it skips. Pure. */
export function stepsOf(text, jobs = DEFAULT_JOBS) {
  const lines = text.split('\n'), run = [], skipped = [];
  let job = null, inJobs = false;
  for (const l of lines) {
    if (/^jobs:\s*$/.test(l)) { inJobs = true; continue; }
    if (!inJobs) continue;
    const j = /^  ([A-Za-z0-9_-]+):\s*$/.exec(l);
    if (j) { job = j[1]; continue; }
    if (!job || !jobs.includes(job)) continue;
    const m = /^\s+run:\s+'?(node [^']*?)'?\s*$/.exec(l);
    if (!m) continue;
    (NEEDS_MORE.test(m[1]) ? skipped : run).push({ job, cmd: m[1] });
  }
  return { run, skipped };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (k, d) => { const i = a.indexOf(k); return i >= 0 && i + 1 < a.length ? a[i + 1] : d; };
  const jobs = opt('--jobs', DEFAULT_JOBS.join(',')).split(',').filter(Boolean), limit = Number(opt('--timeout', 600)) * 1000;
  const here = dirname(fileURLToPath(import.meta.url));
  const { run, skipped } = stepsOf(readFileSync(join(here, '..', '.github', 'workflows', 'ci.yml'), 'utf8'), jobs);
  if (a.includes('--list')) { for (const s of run) console.log(`${s.job}: ${s.cmd}`); console.log(`${run.length} steps (${skipped.length} skipped)`); process.exit(0); }
  const seen = new Set(), bad = [];
  const t0 = Date.now();
  for (const s of run) {
    if (seen.has(s.cmd)) continue; seen.add(s.cmd);
    const r = spawnSync(s.cmd, { shell: true, cwd: join(here, '..'), encoding: 'utf8', timeout: limit });
    if (r.status !== 0) bad.push(`[${s.job}] ${s.cmd}  (${r.error && r.error.code === 'ETIMEDOUT' ? 'TIMED OUT' : 'rc ' + r.status})\n   ${(r.stdout + r.stderr).split('\n').filter((x) => /FAIL|error|Error|ratchet|refus|not in/i.test(x)).slice(0, 6).join('\n   ')}`);
  }
  console.log(`ci-local: ${seen.size - bad.length}/${seen.size} steps ok in ${Math.round((Date.now() - t0) / 1000)} s (${skipped.length} skipped: they need Godot, a browser, the network or a variable)`);
  for (const b of bad) console.log('--- ' + b);
  process.exit(bad.length ? 1 : 0);
}
