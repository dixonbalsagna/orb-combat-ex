// Says what never ran: the steps of a run's cancelled jobs (a job at its time limit shows as "cancelled", one line in a red list, and everything behind the cut is silent; 2026-12-29).
//   node tools/gh-never-ran.mjs <run id>      exit 1 when something never ran, 0 when nothing did
//   node tools/gh-never-ran.mjs --self-test   no network
import { execFileSync } from 'node:child_process';

export function neverRan(jobs) {
  return jobs.filter((j) => j.conclusion === 'cancelled' || j.conclusion === 'timed_out').map((j) => ({ job: j.name, steps: (j.steps || []).filter((s) => (s.conclusion === 'cancelled' || s.conclusion === 'skipped') && !/^(Post |Complete job)/.test(s.name)).map((s) => s.name) }));
}
export function words(found) {
  if (!found.length) return ['never ran: nothing (no job was cancelled)'];
  return [`never ran: ${found.reduce((n, f) => n + f.steps.length, 0)} steps in ${found.length} jobs`, ...found.flatMap((f) => [`  ${f.job}`, ...f.steps.map((s) => `    ${s}`)])];
}
const a = process.argv[2];
if (a === '--self-test') {
  const found = neverRan([{ name: 'a', conclusion: 'cancelled', steps: [{ name: 'one', conclusion: 'success' }, { name: 'two', conclusion: 'cancelled' }, { name: 'three', conclusion: 'skipped' }, { name: 'Post x', conclusion: 'skipped' }] }, { name: 'b', conclusion: 'failure', steps: [{ name: 'four', conclusion: 'skipped' }] }]);
  const ok = words(found)[0] === 'never ran: 2 steps in 1 jobs' && words([])[0].startsWith('never ran: nothing');
  console.log(ok ? 'gh-never-ran self-test ok: 2 checks' : `gh-never-ran self-test FAILED: ${words(found).join(' / ')}`); process.exit(ok ? 0 : 1);
} else {
  if (!/^\d+$/.test(a || '')) { console.error('usage: node tools/gh-never-ran.mjs <run id> | --self-test'); process.exit(2); }
  const out = execFileSync('gh', ['api', '--paginate', `repos/{owner}/{repo}/actions/runs/${a}/jobs?per_page=100`, '--jq', '.jobs[] | {name, conclusion, steps}'], { encoding: 'utf8', maxBuffer: 64e6 });
  const found = neverRan(out.split('\n').filter(Boolean).map((l) => JSON.parse(l)));
  for (const line of words(found)) console.log(line);
  process.exit(found.length ? 1 : 0);
}
