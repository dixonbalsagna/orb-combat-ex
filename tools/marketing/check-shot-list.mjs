// Checks the shot list and its archive (docs/marketing/shot-list.json, shot-archive.json). No dependencies, no browser, no Godot.
//   node tools/marketing/check-shot-list.mjs [project root, default the current folder]
// Written by Community and Marketing (A2 job 14); kept by Tools. Exit 0 clean, 1 with one line a fault. Self-test: check-shot-list-selftest.mjs.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

const root = resolve(process.argv[2] || '.');
const read = (p) => readFileSync(join(root, p), 'utf8');
const json = (p) => JSON.parse(read(p));
const faults = [];
const warns = [];
const bad = (m) => faults.push(m);

const list = json('docs/marketing/shot-list.json');
const archive = json('docs/marketing/shot-archive.json');
const clips = json('tools/clips/clips.json');

const REQUIRED = ['beam-struggle', 'city-launch', 'building-fall', 'transformation', 'planet-lap', 'lan-2v2'];
const KINDS = ['clip', 'still'];
const ALWAYS = ['legal-asset-review', 'orb-approval'];

if (!read(list.disclosure.source).includes('**AI line:**')) bad(`${list.disclosure.source}: no "AI line" entry to point at`);

const ids = new Set();
for (const s of list.shots) {
  const at = `shot ${s.id}`;
  if (ids.has(s.id)) bad(`${at}: id used twice`);
  ids.add(s.id);
  for (const k of ['id', 'kind', 'shows', 'how', 'uses', 'status', 'disclosure', 'public']) if (!s[k]) bad(`${at}: no ${k}`);
  for (const k of ['staged', 'shows_fighters', 'required_each_milestone']) if (typeof s[k] !== 'boolean') bad(`${at}: ${k} must be true or false`);
  if (!KINDS.includes(s.kind)) bad(`${at}: kind ${s.kind}`);
  if (!list.statuses[s.status]) bad(`${at}: status ${s.status}`);
  if (s.disclosure !== list.disclosure.id) bad(`${at}: the AI disclosure is not optional (disclosure must be "${list.disclosure.id}")`);

  const how = s.how || {};
  if (how.recipe) {
    const r = clips.clips[how.recipe];
    if (!r) bad(`${at}: no recipe ${how.recipe} in tools/clips/clips.json`);
    else {
      const seed = r.seed ?? clips.defaults.seed;
      if (how.seed !== seed) bad(`${at}: seed ${how.seed}, the recipe has ${seed}`);
      if (r.event ? how.event !== r.event.name : how.from !== r.from) bad(`${at}: window differs from the recipe`);
      if (r.pending && s.status === 'ready') bad(`${at}: ready, but the recipe is pending`);
    }
  }
  if (s.status === 'ready' && !how.command) bad(`${at}: ready with no command`);
  if (s.status !== 'ready' && !how.waits_for) bad(`${at}: ${s.status} with no waits_for`);

  const p = s.public || {};
  const by = p.blocked_by || [];
  for (const b of by) if (!list.public_rules.blockers[b]) bad(`${at}: unknown blocker ${b}`);
  const wip = s.shows_fighters && !list.public_rules.fighters_final;
  if (typeof p.allowed !== 'boolean') bad(`${at}: public.allowed must be true or false`);
  else if (p.allowed) {
    if (wip) bad(`${at}: public, but it shows fighters and their art is not final`);
    if (by.length) bad(`${at}: public with blockers left`);
    if (!/^RL-\d+$/.test(p.legal || '') || !/^\d{4}-\d{2}-\d{2}$/.test(p.orb_approved || '')) bad(`${at}: public needs "legal": "RL-n" and "orb_approved": "date"`);
  } else {
    for (const b of ALWAYS) if (!by.includes(b)) bad(`${at}: blocked_by must list ${b}`);
    if (wip && !by.includes('fighters-in-progress')) bad(`${at}: blocked_by must list fighters-in-progress`);
  }
}
for (const id of REQUIRED) if (!list.shots.some((s) => s.id === id && s.required_each_milestone)) bad(`X-34: the required shot ${id} is missing`);

for (const e of archive.entries) {
  const at = `archive ${e.shot} (${e.milestone})`;
  const shot = list.shots.find((s) => s.id === e.shot);
  if (!shot) bad(`${at}: no such shot in the list`);
  if (e.disclosure !== list.disclosure.id) bad(`${at}: no AI disclosure`);
  if (e.public !== false && !shot?.public.allowed) bad(`${at}: public, but its shot is not`);
  if (!/^[0-9a-f]{40}$/.test(e.source_commit || '')) { bad(`${at}: source_commit must be a full commit hash`); continue; }
  try {
    const blob = execFileSync('git', ['-C', root, 'show', `${e.source_commit}:${e.file}`], { maxBuffer: 64 * 1024 * 1024, stdio: ['ignore', 'pipe', 'ignore'] });
    if (createHash('sha256').update(blob).digest('hex') !== e.sha256) bad(`${at}: checksum differs from ${e.file} at that commit`);
    if (blob.length !== e.bytes) bad(`${at}: ${blob.length} bytes at that commit, the record says ${e.bytes}`);
  } catch {
    // A shallow checkout does not hold old commits: said, not failed.
    warns.push(`${at}: could not read ${e.file} at ${e.source_commit.slice(0, 8)} (shallow checkout, or the record is wrong)`);
  }
}

for (const w of warns) console.log(`warn: ${w}`);
for (const f of faults) console.log(`FAIL: ${f}`);
console.log(`shot list: ${list.shots.length} shots, ${archive.entries.length} archive entries, ${faults.length} faults, ${warns.length} warnings`);
process.exit(faults.length ? 1 : 0);
