// Self-test of tools/marketing/check-shot-list.mjs: a made-up project in a temporary folder (its own git repository for the archive's checksum), then each way the list can be wrong.
//   node tools/marketing/check-shot-list-selftest.mjs
import '../git-env-clean.mjs';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const CHECK = fileURLToPath(new URL('check-shot-list.mjs', import.meta.url));
const REPO = fileURLToPath(new URL('../..', import.meta.url));
let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };

const d = mkdtempSync(join(tmpdir(), 'shot-list-'));
const put = (file, text) => { mkdirSync(dirname(join(d, file)), { recursive: true }); writeFileSync(join(d, file), typeof text === 'string' ? text : JSON.stringify(text)); };
const git = (...a) => spawnSync('git', ['-C', d, '-c', 'user.name=selftest', '-c', 'user.email=selftest@example.invalid', '-c', 'core.autocrlf=false', '-c', 'commit.gpgsign=false', ...a], { encoding: 'utf8' });
const run = () => spawnSync(process.execPath, [CHECK, d], { encoding: 'utf8' });

try {
  const picture = 'not really a picture\n';
  put('art/map.png', picture);
  git('init', '-q'); git('add', 'art/map.png'); git('commit', '-q', '-m', 'a picture');
  const commit = git('rev-parse', 'HEAD').stdout.trim();
  put('docs/legal/page-fixed-lines.md', '- **AI line:** words\n');
  put('tools/clips/clips.json', { defaults: { seed: 1 }, clips: { beam: { from: 10 }, first: { event: { name: 'launch' } }, parked: { from: 5, pending: true } } });

  const open = ['legal-asset-review', 'orb-approval', 'fighters-in-progress'];
  const shot = (id, over = {}) => ({ id, kind: 'clip', shows: 'x', how: { recipe: 'beam', seed: 1, from: 10, command: 'node x' }, uses: ['archive'], status: 'ready', disclosure: 'ai-line', staged: true, shows_fighters: true, required_each_milestone: true, public: { allowed: false, blocked_by: open }, ...over });
  const REQUIRED = ['beam-struggle', 'city-launch', 'building-fall', 'transformation', 'planet-lap', 'lan-2v2'];
  const list = () => ({ disclosure: { id: 'ai-line', source: 'docs/legal/page-fixed-lines.md' }, public_rules: { fighters_final: false, blockers: { 'legal-asset-review': 'x', 'orb-approval': 'x', 'fighters-in-progress': 'x' } }, statuses: { ready: 'x', 'needs-recipe': 'x' }, shots: REQUIRED.map((id) => shot(id)) });
  const entry = (over = {}) => ({ shot: 'beam-struggle', milestone: 'm', file: 'art/map.png', sha256: createHash('sha256').update(picture).digest('hex'), bytes: Buffer.byteLength(picture), source_commit: commit, disclosure: 'ai-line', public: false, ...over });
  const write = (l = list(), a = { entries: [entry()] }) => { put('docs/marketing/shot-list.json', l); put('docs/marketing/shot-archive.json', a); };
  const fails = (name, change, re, arch) => { const l = list(); if (change) change(l); write(l, arch); const r = run(); check(name, r.status === 1 && re.test(r.stdout), r.stdout + r.stderr); };

  write();
  let r = run();
  check('a whole list and a true archive entry: exit 0, no warning', r.status === 0 && /0 faults, 0 warnings/.test(r.stdout), r.stdout + r.stderr);
  fails('an id used twice', (l) => l.shots.push(shot('beam-struggle')), /id used twice/);
  fails('a shot with a field missing', (l) => delete l.shots[0].shows, /no shows/);
  fails('the AI disclosure left off a shot', (l) => { l.shots[0].disclosure = 'none'; }, /the AI disclosure is not optional/);
  fails('a recipe that does not exist', (l) => { l.shots[0].how.recipe = 'gone'; }, /no recipe gone/);
  fails('a seed that differs from the recipe', (l) => { l.shots[0].how.seed = 2; }, /seed 2, the recipe has 1/);
  fails('a window that drifted from the recipe', (l) => { l.shots[0].how.from = 11; }, /window differs/);
  fails('an event recipe with another event', (l) => { l.shots[0].how = { recipe: 'first', seed: 1, event: 'crater', command: 'x' }; }, /window differs/);
  fails('ready while the recipe is pending', (l) => { l.shots[0].how = { recipe: 'parked', seed: 1, from: 5, command: 'x' }; }, /the recipe is pending/);
  fails('ready with no command', (l) => delete l.shots[0].how.command, /ready with no command/);
  fails('not ready and nothing said about why', (l) => { l.shots[0].status = 'needs-recipe'; l.shots[0].how = {}; }, /no waits_for/);
  fails('public while it shows unfinished fighters', (l) => { l.shots[0].public = { allowed: true, blocked_by: [], legal: 'RL-1', orb_approved: '2026-01-01' }; }, /art is not final/);
  fails('public with no Legal row or approval date', (l) => { l.public_rules.fighters_final = true; l.shots[0].public = { allowed: true, blocked_by: [] }; }, /public needs/);
  fails('a closed shot that does not list Orb\'s approval', (l) => { l.shots[0].public.blocked_by = ['legal-asset-review', 'fighters-in-progress']; }, /must list orb-approval/);
  fails('a required shot missing', (l) => l.shots.splice(2, 1), /required shot building-fall is missing/);
  fails('an archive entry for no shot', null, /no such shot/, { entries: [entry({ shot: 'nothing' })] });
  fails('an archive checksum that differs at its commit', null, /checksum differs/, { entries: [entry({ sha256: '0'.repeat(64) })] });
  fails('an archive commit that is not a full hash', null, /full commit hash/, { entries: [entry({ source_commit: commit.slice(0, 8) })] });
  // the replay rule (A-MARKET-07)
  const local = (over = {}) => entry({ storage: 'local', file: 'homework/clips/beam.webm', sha256: 'a'.repeat(64), bytes: 1000, source_commit: 'f'.repeat(40), ...over });
  write(list(), { entries: [local(), entry({ playable_now: false, reason: 'data', checked: '2026-12-01' }), entry({ playable_now: true, matches_played: false })] });
  r = run();
  check('a local file is recorded by checksum and size with no git read (no warning for a file git never held); an entry that no longer plays, with its reason, passes', r.status === 0 && /0 faults, 0 warnings/.test(r.stdout), r.stdout + r.stderr);
  fails('a local file with no checksum', null, /needs its sha256/, { entries: [local({ sha256: 'abc' })] });
  fails('a local file with no size', null, /needs its size/, { entries: [local({ bytes: undefined })] });
  fails('a storage word that is not local', null, /storage "cloud"/, { entries: [entry({ storage: 'cloud' })] });
  fails('a local file made public', null, /public, but its shot is not/, { entries: [local({ public: true })] });
  fails('no longer plays, with no reason', null, /reason must say why/, { entries: [entry({ playable_now: false })] });
  fails('no longer plays, with a reason the game never gives', null, /reason must say why/, { entries: [entry({ playable_now: false, reason: 'it broke' })] });
  fails('no longer plays, with no day it was tried', null, /checked must give the day/, { entries: [entry({ playable_now: false, reason: 'data' })] });
  fails('a day that is no day', null, /checked must give the day/, { entries: [entry({ playable_now: false, reason: 'data', checked: '2026-02-31' })] });
  fails('a day written another way', null, /checked must give the day/, { entries: [entry({ playable_now: false, reason: 'data', checked: '1 Dec 2026' })] });
  fails('a bad day on an entry that still plays', null, /checked must be a day/, { entries: [entry({ playable_now: true, checked: 'yesterday' })] });
  fails('playable_now as a word', null, /playable_now must be true or false/, { entries: [entry({ playable_now: 'no' })] });
  const replay = (how) => (l) => { l.shots[0].how = { replay: 'x.json', command: 'node x', ...how }; };
  fails('a replay shot with no build', replay({ stand_in: 'city-launch' }), /no how\.build/);
  fails('a replay shot with nothing to re-make it', replay({ build: 'abc1234' }), /no how\.stand_in/);
  fails('a replay shot whose stand-in is not a recipe shot', replay({ build: 'abc1234', stand_in: 'nowhere' }), /is not a recipe shot/);
  {
    const l = list(); replay({ build: 'abc1234', stand_in: 'city-launch' })(l); write(l);
    r = run();
    const w = list(); w.shots[0].how = { replay: 'x.json', waits_for: 'a recipe' }; w.shots[0].status = 'needs-recipe'; write(w);
    const r2 = run();
    check('a replay shot with its build and a recipe stand-in passes, and so does one that says what it waits for', r.status === 0 && r2.status === 0, r.stdout + r2.stdout);
  }

  write(list(), { entries: [entry({ source_commit: 'f'.repeat(40) })] });
  r = run();
  check('a commit this checkout does not hold (a shallow checkout): a warning, not a fault', r.status === 0 && /warn: .*shallow checkout/.test(r.stdout), r.stdout + r.stderr);

  // the project's own list passes, and the CI data job runs both commands
  r = spawnSync(process.execPath, [CHECK, REPO], { encoding: 'utf8' });
  check('the real shot list and archive pass', r.status === 0, r.stdout + r.stderr);
  const ci = readFileSync(join(REPO, '.github', 'workflows', 'ci.yml'), 'utf8');
  check('CI runs the self-test and the check', ci.includes('node tools/marketing/check-shot-list-selftest.mjs && node tools/marketing/check-shot-list.mjs'));
} finally { rmSync(d, { recursive: true, force: true }); }

console.log(failed ? `shot list check self-test FAILED: ${failed} of ${ran}` : `shot list check self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);
