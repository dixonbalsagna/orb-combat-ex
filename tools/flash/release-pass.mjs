// The recorded full-set pass that must exist before the site can go online (Legal's list, RL-121; the EP accepted the design, 2026-10-06).
//
//   node tools/flash/release-pass.mjs --record --summary <run-pixels summary.json> [--commit <sha>]    write tools/flash/release-pass.json from a full required-set run
//   node tools/flash/release-pass.mjs --verify [--commit <sha>]                                       check it against a commit (default HEAD); exit 1 with the reasons if it does not hold
//   a LOCKED build (Legal RL-358): add --locked --build <web export dir, index.pck or program> to --record, and --build <...> to --verify
//
// The PILE-ON clips (the EP's and QA's rule, 2026-12-12; pileon-build.mjs): a build carries Pile-On when its own packed data says Pile-On can be reached. Then those clips are required, read on that build, and a
// build with a switch they need off is REFUSED. Only a build without Pile-On has them listed as "not read: needs Orb's full state", which counts toward no total. With --build each named build is judged; with
// none, the commit's data (a plain export of it), and a commit that carries Pile-On needs --build. A run with --scratch-word page words is never recorded.
//
// A ONE-MODE record (Legal's RL-358, docs/legal/flash-normal-mode-ruling.md, 2026-12-03): a build that ships with Reduce flashing LOCKED on is read in that mode alone. The record then carries
//   `locked` with the words "Reduce flashing locked; normal mode not read", its rows are the `-reduced` clips only, and it holds only while BOTH are shown for the build players get, not for a plan:
//   the lock reads true (and the capture hook false) in the build's OWN packed data, the build was made from the commit under check, and no route back to normal mode is found in that commit's tree
//   with the lock applied (the desktop and site route scans, and no writer of the option or the flag in sim/, net/ or audio/, where a replay or a join would live). A static scan cannot prove there
//   is no other route. Without `locked` a record needs both modes, whatever the build. The warning's words and what pages and README offer are checked elsewhere (desktop-package.mjs, the site checks).
//
// What the record holds, and what makes it stale:
//   contentHash      the git tree and blob ids of everything the player runs: every top-level entry of the commit except the ones export_presets.cfg excludes (prototype, qa, research,
//                    docs, tools, .github) and the repository's own text files (CLAUDE.md, DIRECTORS.md, README.md, dotfiles). A commit that changes only docs/, tools/, qa/, research/,
//                    prototype/, .github/ or those text files leaves it unchanged, so a docs-only commit does not invalidate a pass. Any change to render/, sim/, data/, ui/, audio/, art/,
//                    project.godot does, and so does the Web preset's block of export_presets.cfg or a line outside every preset (Legal RL-197: another preset's change, the Windows or Linux build's,
//                    leaves it alone; tools/flash/web-preset.mjs). Art/ is hashed whole: conservative.
//   requiredSetHash  sha-256 of tools/flash/sources.json at the commit (the scenarios, seeds, pairings and lengths): a changed set needs a new run
//   analyserHash     sha-256 of tools/flash/wcag.js and verdict.js at the commit (the reading of the standard and the verdict rule), line endings normalised
//   hookHash         sha-256 of render/tools/flash_capture.gd at the commit (the staging the clips were captured with)
//   rows             one per clip of the required set: its verdict (PASS), the three runs' counts, the red count, the margin and the whole-screen dips
// A release pass is never "just under" (Legal's addendum 6, RL-128, 2026-10-12): besides the combined rule (primary at most 2.5, no sensitivity run above 3, so a clip at exactly 3 is not a pass),
//   a row whose three readings (primary, area-15%, stricter memory) differ by more than 1.0 is SENSITIVE and counts only with a `recapture` row at another seed or start that passes and is not itself
//   sensitive; and a row with a counted change within 15% above the area threshold in its worst second must total 2.0 or less there. Both modes are in the required set (every clip is captured
//   normal and reduced) and the pass is on the commit being published (the four hashes).
// RL-131 (addendum 7, 2026-10-12): a clip captured on a starved machine is void, so every row records the capture's condition (the guard: CPU cap, time limit, owner's tag; the
//   machine's load before and after; the rate) and a rate under 1 frame a second voids it; a clip whose worst second is above 2.0 needs a SECOND independent capture and the worse reading counts
//   (captures that differ by more than 0.5 are flagged and re-run); a sensitive clip's re-capture must be a different run (another seed or variant), never a later window of the same run;
//   the HUD's own rate is a separate line of the pass (hud_check against 3 a second); and the 20 seeds are listed with the rule that picked them (tools/flash/pick-seeds.mjs).
// --verify fails unless the file exists, the four hashes equal the commit's, the rows are exactly the required clips, every row is PASS and no two whole-screen dips of a clip are
// closer than DIP_GAP_TICKS (the cap on dips: the flash count already includes each dip, this keeps them from coming in a train).
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { requiredClips } from './clips.mjs';
import { NOT_READ, commitOf, packOf, pileOnRule, readOnProblems } from './pileon-build.mjs';
import { lockReduceFlashing, routeProblems } from '../desktop-package.mjs';
import { packedValue } from '../desktop-local-build.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const REPO = resolve(here, '..', '..');
export const RECORD = join(here, 'release-pass.json');
export const DIP_GAP_TICKS = 60;
export const SENSITIVE_SPREAD = 1.0;   // readings of one clip's worst second that differ by more than this: sensitive, re-captured at another seed or start before it counts
export const SECOND_CAPTURE_ABOVE = 2.0;  // a worst second above this (and up to 3) needs a second independent capture
export const SECOND_DIFF = 0.5;           // two captures that differ by more than this are flagged and re-run
export const MIN_FRAMES_A_SECOND = 1.0;   // a capture slower than this ran on a starved machine: void
export const HUD_LIMIT = 3;               // the HUD's own flicker rate, a second, shown as its own line
export const CLEAR_SECOND = 2.0;        // a second with a change within 15% above the threshold must total no more than this
// An interim record (Legal's RL-136, photosensitivity-note.md addendum 8): the playable build may return for a limited time with these three conditions waived and the waiver recorded.
export const INTERIM_WAIVES = ['whole-set-combined-rule', 'margin-rule-and-second-captures', 'ci-gate-on-the-full-set'];
const isDate = (d) => typeof d === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(d);
/** The interim block of the pass file, or null. */
export function interimOf(file = RECORD) {
  try { const r = JSON.parse(readFileSync(file, 'utf8')); return r && r.interim && typeof r.interim === 'object' ? r.interim : null; } catch { return null; }
}
import { webPresetHash } from './web-preset.mjs';
const NOT_THE_PLAYER = new Set(['prototype', 'qa', 'research', 'docs', 'tools', '.github', '.git', 'CLAUDE.md', 'DIRECTORS.md', 'README.md', '.gitignore', '.gitattributes', '.gdignore', '.editorconfig', 'LICENSE', 'LICENSE.md']);

const git = (root, args) => execFileSync('git', args, { cwd: root, encoding: 'utf8', maxBuffer: 1 << 28 }).trim();
const sha256 = (text) => createHash('sha256').update(text).digest('hex');
/** The committed bytes of a file as text with LF line endings. */
const showAt = (root, sha, path) => execFileSync('git', ['show', `${sha}:${path}`], { cwd: root, encoding: 'utf8', maxBuffer: 1 << 28 }).replace(/\r\n/g, '\n');

/** The content hash of a commit: the ids of every top-level entry the player runs. Returns { hash, entries: ["name oid", ...] }. */
export function contentHash(root, sha) {
  const entries = git(root, ['ls-tree', sha]).split('\n').filter(Boolean).map((l) => {
    const m = /^\d+ \w+ ([0-9a-f]+)\t(.+)$/.exec(l);
    return { oid: m[1], name: m[2] };
  }).filter((e) => !NOT_THE_PLAYER.has(e.name)).map((e) => {
    // export_presets.cfg counts by the WEB preset's block and the lines outside any preset only (Legal RL-197): another preset (Windows, Linux) changes nothing the web page shows
    if (e.name === 'export_presets.cfg') { try { return `${e.name} web-preset-${webPresetHash(showAt(root, sha, e.name))}`; } catch { /* not readable: the blob id, as before */ } }
    return `${e.name} ${e.oid}`;
  }).sort();
  return { hash: sha256(entries.join('\n')), entries };
}

export function hashesAt(root, sha) {
  return {
    contentHash: contentHash(root, sha).hash,
    requiredSetHash: sha256(showAt(root, sha, 'tools/flash/sources.json')),
    analyserHash: sha256(showAt(root, sha, 'tools/flash/wcag.js') + '\n--\n' + showAt(root, sha, 'tools/flash/verdict.js')),
    hookHash: sha256(showAt(root, sha, 'render/tools/flash_capture.gd')),
  };
}

/** The most the three readings of a row's worst second differ by (primary, area-15%, stricter memory). */
export function spreadOf(r) {
  const v = [r.primary, r.areaLower, r.stricter].filter((x) => typeof x === 'number');
  return v.length ? Math.max(...v) - Math.min(...v) : 0;
}
/** How many of a row's worst-second changes sit within 15% above the area threshold. A row carries `marginalCount`, or the older "marginal/total" string. */
export function marginalCountOf(r) {
  if (typeof r.marginalCount === 'number') return r.marginalCount;
  const m = /^(\d+)\/(\d+)$/.exec(String(r.marginal || ''));
  return m ? Number(m[1]) : 0;
}
/** The combined rule on three readings: FAIL over 3 on any, OVER GATE over 2.5 on the primary, PASS. */
export function verdictOf(x) {
  const over3 = [x.primary, x.areaLower, x.stricter].some((v) => typeof v === 'number' && v > 3);
  if (over3) return 'FAIL';
  return typeof x.primary === 'number' && x.primary > 2.5 ? 'OVER GATE' : 'PASS';
}
/** The readings that count for a row: the worse of its capture and its second capture, reading by reading. */
export function effective(r) {
  const s = r.second && typeof r.second === 'object' ? r.second : null;
  const worse = (a, b) => (typeof a === 'number' && typeof b === 'number' ? Math.max(a, b) : (typeof a === 'number' ? a : b));
  return {
    primary: worse(r.primary, s && s.primary), areaLower: worse(r.areaLower, s && s.areaLower), stricter: worse(r.stricter, s && s.stricter),
    marginalCount: Math.max(marginalCountOf(r), s ? marginalCountOf(s) : 0),
  };
}
/** What RL-131 says about how a row was captured and whether it needs, and has, a second capture. */
export function captureProblems(r, opts = {}) {
  const out = [];
  const g = r.guard;
  if (!g || typeof g !== 'object') out.push(`${r.id} has no recorded capture condition (the guard, the machine's load before and after, the rate): RL-131`);
  else if (typeof g.framesPerSecond === 'number' && g.framesPerSecond < MIN_FRAMES_A_SECOND) out.push(`${r.id} was captured at ${g.framesPerSecond} frames a second: the machine was starved and the clip is void`);
  if (opts.interim) return out;   // the second captures and the sensitive re-captures are waived by an interim
  if (typeof r.primary === 'number' && r.primary > SECOND_CAPTURE_ABOVE && r.primary <= 3) {
    const s = r.second;
    if (!s || typeof s !== 'object') out.push(`${r.id} reads ${r.primary} in its worst second (above ${SECOND_CAPTURE_ABOVE}): it needs a second independent capture, and the worse reading counts`);
    else {
      if (s.guard && typeof s.guard.framesPerSecond === 'number' && s.guard.framesPerSecond < MIN_FRAMES_A_SECOND) out.push(`${r.id}: its second capture was taken on a starved machine and is void`);
      const d = Math.max(...['primary', 'areaLower', 'stricter'].map((k) => (typeof r[k] === 'number' && typeof s[k] === 'number' ? Math.abs(r[k] - s[k]) : 0)));
      if (d > SECOND_DIFF + 1e-9) out.push(`${r.id}: its two captures differ by ${d} (more than ${SECOND_DIFF}): flagged, re-run`);
      const v = verdictOf(effective(r));
      if (v !== 'PASS') out.push(`${r.id}: with its second capture the worse readings are ${v}, not PASS`);
    }
  }
  if (r.recapture && typeof r.recapture === 'object' && /^\s*skip\b/i.test(String(r.recapture.how || ''))) out.push(`${r.id}: a sensitive clip's re-capture must be a different run (another seed, or a variant: start position, distance, direction or camera phase), not a later window of the same run (${r.recapture.how})`);
  return out;
}

/** What the margin rules (RL-128) say about one row, alone. */
export function marginProblems(r) {
  const out = [];
  const sp = spreadOf(r);
  if (sp > SENSITIVE_SPREAD + 1e-9) {
    const rc = r.recapture;
    if (!rc || typeof rc !== 'object') out.push(`${r.id} is sensitive (its readings differ by ${sp}, over ${SENSITIVE_SPREAD}) and has no re-capture at another seed or start`);
    else if (rc.verdict !== 'PASS') out.push(`${r.id} is sensitive and its re-capture (${rc.how || 'another seed or start'}) is ${rc.verdict}, not PASS`);
    else if (spreadOf(rc) > SENSITIVE_SPREAD + 1e-9) out.push(`${r.id} is still sensitive after its re-capture (${rc.how || 'another seed or start'}): its readings differ by ${spreadOf(rc)}`);
    else if (marginalCountOf(rc) >= 1 && typeof rc.primary === 'number' && rc.primary > CLEAR_SECOND) out.push(`${r.id}: the re-capture has a change within 15% above the threshold in a second that totals ${rc.primary}`);
  }
  const e = effective(r);
  if (e.marginalCount >= 1 && typeof e.primary === 'number' && e.primary > CLEAR_SECOND) {
    out.push(`${r.id} has ${e.marginalCount} counted change${e.marginalCount === 1 ? '' : 's'} within 15% above the area threshold in its worst second, which totals ${e.primary} (it must total ${CLEAR_SECOND} or less)`);
  }
  return out;
}

/** Red flashes must be 0 in every capture of every clip, interim or not (Legal RL-141 to RL-143: the analyser's red count is the authority on the explosions' reds). */
export function redProblems(r) {
  const out = [];
  for (const [what, x] of [['', r], [' (second capture)', r.second], [' (re-capture)', r.recapture]]) {
    if (!x) continue;
    if (x === r ? x.red !== 0 : typeof x.red === 'number' && x.red > 0) out.push(`${r.id}${what} reads ${x.red === undefined ? 'no red count' : x.red + ' red flashes'}: the pass must show red flashes at 0`);
  }
  return out;
}

export const EXTRA_SEEDS_MIN = 22;            // seeds 1008 and 1009 and at least 20 further nightly-style seeds on the same commit (RL-156)
export const EXTRA_SEEDS_MUST = [1008, 1009];  // the seeds of the nightly that took the demo down
export const CANARY = 'blastdummy-PROTAGONIST-REFERENCE';   // a clip whose two modes are known to differ measurably (a blast: the calm ground and the soft flames against the full ones)

/** Legal addendum 10 (RL-156): every clip records the Reduce flashing state READ BACK from the running game, the two modes of a clip must show different pictures (frame probes), and the canary
 *  pair, whose modes are known to differ, must not read the same: a pair that does not differ means the hook did not set the mode (the bug of 2026-10-17: every earlier record was calm in both). */
export function modeProblems(rows) {
  const out = [];
  const byId = new Map(rows.map((r) => [r.id, r]));
  for (const r of rows) {
    const reduced = /-reduced$/.test(r.id);
    if (typeof r.reduceFlashing !== 'boolean' || typeof r.flashCalm !== 'boolean') out.push(`${r.id} has no Reduce flashing state read back from the running game (Legal addendum 10)`);
    else if (r.reduceFlashing !== reduced || r.flashCalm !== reduced) out.push(`${r.id}: the game reported Reduce flashing ${r.reduceFlashing ? 'on' : 'off'} and the calm look ${r.flashCalm ? 'on' : 'off'}, which is not the mode of the clip`);
  }
  for (const r of rows) {
    if (!/-normal$/.test(r.id)) continue;
    const o = byId.get(r.id.replace(/-normal$/, '-reduced'));
    if (!o) continue;
    if (!r.probe || !o.probe) { out.push(`${r.id}: no frame probe to compare its two modes with`); continue; }
    const ticks = Object.keys(r.probe).filter((k) => k in o.probe);
    if (!ticks.length || ticks.every((k) => r.probe[k] === o.probe[k])) out.push(`${r.id} and ${o.id} show the same pictures: the two modes were not measured`);
  }
  const cn = byId.get(CANARY + '-normal'), cr = byId.get(CANARY + '-reduced');
  if (cn && cr && cn.primary === cr.primary && cn.areaLower === cr.areaLower && cn.stricter === cr.stricter) out.push(`the canary pair ${CANARY} reads the same in both modes (${cn.primary} / ${cn.areaLower} / ${cn.stricter}): the modes were not measured`);
  return out;
}

/** The nightly-style seeds a record carries (`extraSeeds`: the seeds, the largest primary reading, the rows): at least 22 seeds, 1008 and 1009 among them, none over 3 on the primary reading, each read in its own mode. */
export function extraSeedProblems(x, locked = false) {
  if (!x || !Array.isArray(x.seeds)) return [`the record has no nightly-style seeds (extraSeeds): seeds ${EXTRA_SEEDS_MUST.join(' and ')} and at least ${EXTRA_SEEDS_MIN - EXTRA_SEEDS_MUST.length} further, on the same commit (Legal RL-156)`];
  const out = [];
  const seeds = new Set(x.seeds);
  if (seeds.size < EXTRA_SEEDS_MIN) out.push(`only ${seeds.size} nightly-style seeds are recorded; ${EXTRA_SEEDS_MIN} are needed (1008, 1009 and 20 more)`);
  for (const s of EXTRA_SEEDS_MUST) if (!seeds.has(s)) out.push(`nightly-style seed ${s} is not in the record`);
  const rows = Array.isArray(x.rows) ? x.rows : [];
  for (const s of seeds) for (const m of locked ? ['reduced'] : ['normal', 'reduced']) if (!rows.some((r) => r.id === `ai-${s}-${m}`)) out.push(`nightly-style seed ${s} has no ${m} row`);
  for (const r of rows) {
    if (typeof r.primary !== 'number' || r.primary > 3) out.push(`${r.id} reads ${r.primary} on the primary reading (over 3 is a fail, not a waiver)`);
    if (r.reduceFlashing !== /-reduced$/.test(r.id)) out.push(`${r.id}: the game did not report the mode of the clip (Reduce flashing ${r.reduceFlashing})`);
  }
  return out;
}

export const LOCKED_STATEMENT = 'Reduce flashing locked; normal mode not read';   // Legal RL-358 condition 5, word for word
export const isReducedId = (id) => /-reduced$/.test(id);

/** The builds named by --build as { name, bytes }: a file as it is (an index.pck, or a program with the pck embedded), or a web export folder's index.pck. */
export function readBuilds(paths) {
  return paths.map((p) => {
    let file = resolve(p);
    if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.pck');
    if (!existsSync(file)) throw new Error(`--build ${p}: no such file${file.endsWith('index.pck') ? ' (a folder must be a web export holding index.pck)' : ''}`);
    return { name: basename(file), bytes: readFileSync(file) };
  });
}

/** Why these builds are not locked builds of commit `sha`, read from their own packed data (RL-358 condition 1). Pure. */
export function buildLockProblems(builds, sha) {
  const out = [];
  if (!builds || !builds.length) return ['a one-mode record needs the build players get (--build): the lock is read from its packed data, not from a plan (Legal RL-358)'];
  for (const b of builds) {
    const lock = packedValue(b.bytes, 'lock_reduce_flashing'), hook = packedValue(b.bytes, 'capture_hook');
    if (lock !== true) out.push(`${b.name}: lock_reduce_flashing reads ${lock === null ? 'nowhere, or both ways,' : lock} in its packed data: this build is not locked, so both modes are needed (RL-358)`);
    if (hook !== false) out.push(`${b.name}: capture_hook reads ${hook === null ? 'nowhere, or both ways,' : hook} in its packed data: a build players get has it false (it can set the mode)`);
    const m = /\{"commit":"([0-9a-f]{7,40})","date":/.exec(Buffer.from(b.bytes).toString('latin1'));
    if (!m) out.push(`${b.name}: no build_info commit in its packed data, so it cannot be told which commit it was made from`);
    else if (!String(sha).startsWith(m[1])) out.push(`${b.name} was built from ${m[1]}, not from the commit under check (${String(sha).slice(0, 8)})`);
  }
  return out;
}

// a replay, a join or a saved match would have to write the option or the flag to turn the lock off: in these folders any such write is a route
const OTHER_FOLDERS = ['sim', 'net', 'audio'];
const LOCK_WRITE = /set_feature\(\s*"lock_reduce_flashing"|set_option\(\s*"reduce_flashing"|settings_set\(\s*"reduce_flashing"|\[\s*"reduce_flashing"\s*\]\s*=(?!=)|\b(reduced_flashing|force_reduced|flash_calm)\s*=(?!=)/;

/** The routes back to normal mode found in a tree whose lock is on (RL-358 condition 2). */
export function routesIn(root) {
  const out = routeProblems(root, { flashOnly: true });
  const walk = (rel) => {
    let ents = [];
    try { ents = readdirSync(join(root, rel), { withFileTypes: true }); } catch { return; }
    for (const e of ents) {
      const r = `${rel}/${e.name}`;
      if (e.isDirectory()) { if (!/^(tools|tests|test|demo)$/.test(e.name)) walk(r); } else if (e.name.endsWith('.gd')) {
        readFileSync(join(root, r), 'utf8').split('\n').forEach((l, i) => { if (!/^\s*#/.test(l) && LOCK_WRITE.test(l)) out.push(`${r}:${i + 1} writes the Reduce flashing option, flag or register (${l.trim().slice(0, 60)}): a replay, a join or a saved match could reach normal mode`); });
      }
    }
  };
  for (const d of OTHER_FOLDERS) walk(d);
  return out;
}

/** routesIn for a commit: its scripts and data copied out, the lock applied as the export applies it. */
export function routeProblemsAt(root, sha) {
  const paths = ['ui', 'render', ...OTHER_FOLDERS, 'data', 'project.godot', 'export_presets.cfg'];
  const have = git(root, ['ls-tree', '--name-only', sha]).split('\n');
  const work = mkdtempSync(join(tmpdir(), 'release-lock-'));
  try {
    execFileSync('git', ['-c', 'core.autocrlf=false', 'archive', '--format=tar', '-o', join(work, 'a.tar'), sha, '--', ...paths.filter((p) => have.includes(p))], { cwd: root, maxBuffer: 1 << 28 });
    execFileSync('tar', ['-xf', 'a.tar'], { cwd: work });   // relative names: GNU tar reads "C:" in -f as a remote host
    lockReduceFlashing(work);
    return routesIn(work);
  } catch (e) {
    return [`the routes could not be checked: ${e.message.split('\n')[0]}`];
  } finally {
    rmSync(work, { recursive: true, force: true });
  }
}

/** The reasons a record does not hold for the hashes of a commit and the required clip ids (an empty list: it holds). Pure, so it can be tested without git. */
export function problemsWith(record, now, ids, opts = {}) {
  const out = [];
  if (!record || typeof record !== 'object') return ['there is no recorded full-set pass (tools/flash/release-pass.json)'];
  // CD-09 (2026-11-13): a record marked superseded is never a pass, for any commit, whatever its hashes say: it was measured with the analyser that counted a counter-phase strobe as 0.5, and a new run replaces it.
  if (record.superseded && typeof record.superseded === 'object') out.push(`this record is SUPERSEDED (${record.superseded.on || 'no date'}, ${record.superseded.by || 'no owner'}): ${record.superseded.why || 'no reason given'}; a new full-set run (release-pass.mjs --record) replaces it`);
  const interim = record.interim && typeof record.interim === 'object' ? record.interim : null;
  const ownerRec = !!(interim && typeof interim.owner === 'string' && interim.owner.trim());   // Orb's decision (2026-10-18): the verdicts are in the record, not required of it
  if (interim && !ownerRec) {
    const today = opts.today || new Date().toISOString().slice(0, 10);
    if (!/^RL-\d+/.test(String(interim.legal))) out.push("the interim has no Legal ruling id (RL-<n>)");
    if (!isDate(interim.from)) out.push('the interim has no start date');
    if (!isDate(interim.expires)) out.push('the interim has no expiry date');
    else if (today > interim.expires) out.push(`the interim expired on ${interim.expires} (today is ${today}): the waivers no longer hold and the full set must pass`);
    for (const w of INTERIM_WAIVES) if (!Array.isArray(interim.waives) || !interim.waives.includes(w)) out.push(`the interim does not record the waiver ${w}`);
  }
  for (const k of ['contentHash', 'requiredSetHash', 'analyserHash', 'hookHash']) {
    if (record[k] !== now[k]) out.push(`${k} differs: the pass was recorded for other ${{ contentHash: 'game content (what the player runs changed since)', requiredSetHash: 'required set (tools/flash/sources.json changed)', analyserHash: 'analyser (wcag.js or verdict.js changed)', hookHash: 'capture staging (render/tools/flash_capture.gd changed)' }[k]}`);
  }
  // RL-358: a one-mode record, for a locked build only. The evidence (opts.lock: { builds, sha, routes }) comes from the build and the commit, never from the record
  const locked = record.locked && typeof record.locked === 'object' ? record.locked : null;
  if (locked) {
    if (locked.statement !== LOCKED_STATEMENT) out.push(`a one-mode record must say "${LOCKED_STATEMENT}" (Legal RL-358)`);
    const L = opts.lock || {};
    out.push(...buildLockProblems(L.builds, L.sha));
    if (!Array.isArray(L.routes)) out.push('the routes back to normal mode were not checked (RL-358)');
    else out.push(...L.routes.map((m) => `route to normal mode: ${m}`));
    ids = ids.filter(isReducedId);
  }
  const rows = Array.isArray(record.rows) ? record.rows : [];
  const have = new Set(rows.map((r) => r.id));
  // the Pile-On clips: what the builds covered carry decides whether they are required (opts.pileOn: { ids, judged, fromBuilds }; evidence from the builds or the commit, never from the record)
  if (opts.pileOn) {
    const P = opts.pileOn, rule = pileOnRule(P.ids.filter((id) => ids.includes(id)), P.judged);
    out.push(...rule.problems);
    ids = ids.filter((id) => !rule.notRead.includes(id));
    out.push(...readOnProblems(rows, P.ids, P.judged, P.fromBuilds));
  }
  for (const r of rows) for (const x of [r, r.second, r.recapture]) if (x && x.scratchWords) out.push(`${r.id} was read with scratch page word(s) ${x.scratchWords.join(', ')}: a scratch run is never a pass`);
  for (const id of ids) if (!have.has(id)) out.push(`the record has no row for required clip ${id}`);
  for (const r of rows) {
    if (!ids.includes(r.id)) out.push(`the record has a row for ${r.id}, which is not in the required set`);
    if (r.verdict !== 'PASS' && !interim) out.push(`${r.id} is ${r.verdict}, not PASS`);
    // red flashes are 0 in every clip, interim or not (Legal RL-141 to RL-143: the analyser is the authority on the explosions' reds)
    if (!ownerRec) for (const m of redProblems(r)) out.push(m);
    if (!interim) for (const m of marginProblems(r)) out.push(m);
    for (const m of captureProblems(r, { interim })) out.push(m);
    if (typeof r.shortestDipGapTicks === 'number' && r.shortestDipGapTicks < DIP_GAP_TICKS) out.push(`${r.id} has two whole-screen dips ${r.shortestDipGapTicks} ticks apart (the cap is ${DIP_GAP_TICKS})`);
  }
  // the hook that left Reduce flashing on made every earlier record calm in both modes: a record holds only if it was made with the fixed hook (RL-156), and the pass file prints the mode per clip
  if (record.hookFixed !== true) out.push("the record was measured before the capture hook set the game's Reduce flashing from the clip's mode (2026-10-17): every clip of it is the calm look, so it is not a pass of full effects (Legal RL-156)");
  for (const m of modeProblems(rows)) out.push(m);
  if (!ownerRec) for (const m of extraSeedProblems(record.extraSeeds, !!locked)) out.push(m);
  // the HUD's own rate, a separate line of the pass (k06), and the seeds with the rule that picked them
  if (!record.hud || typeof record.hud.perSecond !== 'number') out.push('the record has no HUD line (the HUD\'s own flicker rate from hud_check, against ' + HUD_LIMIT + ' a second)');
  else if (record.hud.perSecond > HUD_LIMIT) out.push(`the HUD's own rate is ${record.hud.perSecond} a second (the limit is ${HUD_LIMIT})`);
  if (!record.seedPick || !Array.isArray(record.seedPick.seeds) || !record.seedPick.seeds.length) out.push('the record does not list the AI seeds and the rule that picked them (tools/flash/pick-seeds.mjs)');
  return out;
}

/** What the record covers, each build judged for Pile-On from its own packed data; with no build named, the commit's data. */
export function coveredBuilds(root, sha, builds) {
  if (builds.length) return { fromBuilds: true, judged: builds.map((b) => ({ name: b.name, sha256: createHash('sha256').update(b.bytes).digest('hex'), ...packOf(b.bytes) })) };
  return { fromBuilds: false, judged: [{ name: `commit ${String(sha).slice(0, 8)}`, ...commitOf(root, sha) }] };
}

/** Verify the record file against a commit of a repository. Returns the list of problems. `opts.report`, when given, gets `notRead`: the clips this build is not asked for. */
export function verify(root = REPO, sha = 'HEAD', file = RECORD, opts = {}) {
  if (!existsSync(file)) return ['there is no recorded full-set pass (tools/flash/release-pass.json)'];
  let record;
  try { record = JSON.parse(readFileSync(file, 'utf8')); } catch (e) { return [`tools/flash/release-pass.json is not valid JSON: ${e.message}`]; }
  const clips = requiredClips(JSON.parse(showAt(root, sha, 'tools/flash/sources.json')), JSON.parse(showAt(root, sha, 'data/fighters/roster.json')));
  const ids = clips.map((c) => c.id), pileIds = clips.filter((c) => c.pileOn).map((c) => c.id);
  const full = git(root, ['rev-parse', sha]);
  let builds = [];
  try { builds = readBuilds(opts.builds || []); } catch (e) { return [e.message]; }
  const pileOn = { ids: pileIds, ...coveredBuilds(root, full, builds) };
  if (opts.report) opts.report.notRead = pileOnRule(pileIds, pileOn.judged).notRead;
  const lock = record.locked ? { builds, sha: full, routes: routeProblemsAt(root, full) } : undefined;
  return problemsWith(record, hashesAt(root, sha), ids, { ...opts, pileOn, lock });
}

/** A row of the record from one clip's analysis result (run-pixels summary.json: { id, result }). */
export function rowOf(entry) {
  const r = entry.result;
  const c = r.combined;
  return {
    id: entry.id, verdict: c.verdict, primary: r.general.flashes, red: r.red.flashes, reduceFlashing: entry.mode ? entry.mode.reduce_flashing : undefined, flashCalm: entry.mode ? entry.mode.flash_calm : undefined, probe: entry.probe || undefined, areaLower: c.lower, stricter: c.stricter,
    marginal: `${r.general.marginal + r.red.marginal}/${r.general.worstSecond.length + r.red.worstSecond.length}`,
    marginalCount: r.general.marginal + r.red.marginal, secondChanges: r.general.worstSecond.length + r.red.worstSecond.length,
    spread: Math.round(spreadOf({ primary: r.general.flashes, areaLower: c.lower, stricter: c.stricter }) * 100) / 100,
    guard: entry.guard || null, buildData: entry.buildData || undefined, scratchWords: entry.scratchWords || undefined,
    dips: r.dips.list.map((d) => ({ tick: d.tick, areaOfFrame: Math.round(d.areaOfFrame * 100) / 100, drop: Math.round(d.drop * 1000) / 1000 })), shortestDipGapTicks: r.dips.shortestGapFrames,
  };
}

function main(argv) {
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const sha = opt('--commit') || 'HEAD';
  const buildPaths = argv.flatMap((a, i) => (a === '--build' && argv[i + 1] ? [argv[i + 1]] : []));
  if (argv.includes('--verify')) {
    const report = {};
    const problems = verify(REPO, sha, RECORD, { builds: buildPaths, report });
    for (const id of report.notRead || []) console.log(`${id}: not read: ${NOT_READ}`);
    if (problems.length) { for (const p of problems) console.error(`release pass: ${p}`); return 1; }
    const im = interimOf();
    console.log(`release pass holds for ${sha}: ${im ? `the INTERIM record (${im.legal}, until ${im.expires}) matches the game content, the required set, the analyser and the staging; the waivers are recorded` : 'the recorded full-set pass matches the game content, the required set, the analyser and the staging, and every clip is PASS'}`);
    return 0;
  }
  if (argv.includes('--record')) {
    const sum = opt('--summary');
    if (!sum) { console.error('usage: node tools/flash/release-pass.mjs --record --summary <summary.json> [--commit <sha>]'); return 2; }
    const isLocked = argv.includes('--locked');
    const entries = JSON.parse(readFileSync(sum, 'utf8')).filter((e) => !isLocked || isReducedId(e.id));
    const clips = requiredClips().filter((c) => !isLocked || isReducedId(c.id));
    const bad = [];
    // the Pile-On clips: what the covered builds carry says whether they are asked for
    let builds = [];
    try { builds = readBuilds(buildPaths); } catch (e) { console.error(e.message); return 2; }
    const covered = coveredBuilds(REPO, git(REPO, ['rev-parse', sha]), builds);
    const pileIds = clips.filter((c) => c.pileOn).map((c) => c.id);
    const rule = pileOnRule(pileIds, covered.judged);
    bad.push(...rule.problems);
    const ids = clips.map((c) => c.id).filter((id) => !rule.notRead.includes(id));
    const rows = entries.filter((e) => !e.error).map(rowOf);
    // a run with scratch page words is never recorded, whichever of the summaries it is
    for (const file of [sum, opt('--extra'), opt('--seconds'), opt('--recaptures')].filter(Boolean)) for (const e of JSON.parse(readFileSync(file, 'utf8'))) if (e.scratchWords) bad.push(`${e.id} was read with scratch page word(s) ${e.scratchWords.join(', ')}: a scratch run is never recorded`);
    let locked = null;
    if (isLocked) {
      const full = git(REPO, ['rev-parse', sha]);
      bad.push(...buildLockProblems(builds, full), ...routeProblemsAt(REPO, full).map((m) => `route to normal mode: ${m}`));
      locked = { statement: LOCKED_STATEMENT, legal: 'RL-358', builds: builds.map((b) => ({ name: b.name, sha256: createHash('sha256').update(b.bytes).digest('hex') })), routes: 'none found by the static scans' };
    }
    // clips re-captured at another seed or start (run-pixels summary.json of those clips; --how says how: "seed 7" or "skip 600")
    const rcs = opt('--recaptures');
    if (rcs) {
      const how = opt('--how');
      if (!how) { console.error('--recaptures needs --how "seed N" or "skip N"'); return 2; }
      for (const e of JSON.parse(readFileSync(rcs, 'utf8'))) {
        const base = rows.find((r) => r.id === e.id);
        if (base && !e.error) base.recapture = { ...rowOf(e), how };
      }
    }
    // second independent captures of the clips above 2.0 (a run-pixels summary of those clips, captured again; the worse reading counts)
    const sec = opt('--seconds');
    if (sec) for (const e of JSON.parse(readFileSync(sec, 'utf8'))) { const base = rows.find((r) => r.id === e.id); if (base && !e.error) base.second = { ...rowOf(e), how: 'second capture' }; }
    const interimId = opt('--interim');
    const ownerText = opt('--owner');
    let interim = null;
    if (ownerText) {
      if (interimId) { console.error('--owner and --interim are two different kinds of record'); return 2; }
      if (!ownerText.trim() || !isDate(opt('--from'))) { console.error('--owner needs the owner and the date ("Orb 2026-10-18") and --from <YYYY-MM-DD>'); return 2; }
      interim = { owner: ownerText.trim(), from: opt('--from'), waives: INTERIM_WAIVES.slice() };
    } else if (interimId) {
      interim = { legal: interimId, from: opt('--from'), expires: opt('--expires'), waives: INTERIM_WAIVES.slice() };
      if (!/^RL-\d+/.test(interimId) || !isDate(interim.from) || !isDate(interim.expires)) { console.error('--interim needs a Legal id (RL-<n>), --from <YYYY-MM-DD> and --expires <YYYY-MM-DD>'); return 2; }
    }
    // the nightly-style seeds on the same commit (run-pixels --seeds ...): their own summary
    let extraSeeds = null;
    const ex = opt('--extra');
    if (ex) {
      const es = JSON.parse(readFileSync(ex, 'utf8'));
      for (const e of es) if (e.error) bad.push(`${e.id}: capture failed (nightly-style seeds)`);
      const erows = es.filter((e) => !e.error && e.result).map((e) => ({ id: e.id, primary: e.result.general.flashes, red: e.result.red.flashes, reduceFlashing: e.mode ? e.mode.reduce_flashing : undefined }));
      const eseeds = [...new Set(erows.map((r) => Number((/^ai-(\d+)-/.exec(r.id) || [])[1])).filter(Number.isFinite))].sort((a, b) => a - b);
      extraSeeds = { seeds: eseeds, clips: erows.length, maxPrimary: Math.max(0, ...erows.map((r) => r.primary)), rows: erows };
      if (!interim || !interim.owner) for (const m of extraSeedProblems(extraSeeds, isLocked)) bad.push(m);
    } else if (!interim || !interim.owner) bad.push('no nightly-style seeds: pass --extra <the run-pixels summary of seeds 1008, 1009 and 20 more> (Legal RL-156)');
    const hudRate = opt('--hud-rate');
    const hud = hudRate === undefined ? null : { perSecond: Number(hudRate), limit: HUD_LIMIT, source: opt('--hud-source') || 'ui/tools/hud_check.gd' };
    const pick = opt('--seed-pick');
    const seedPick = pick ? JSON.parse(readFileSync(pick, 'utf8')) : null;
    for (const id of ids) if (!rows.some((r) => r.id === id)) bad.push(`no result for ${id}`);
    if (!rule.problems.length) bad.push(...readOnProblems(rows.filter((r) => ids.includes(r.id)), pileIds, covered.judged, covered.fromBuilds));
    for (const e of entries) if (e.error) bad.push(`${e.id}: capture failed`);
    if (!interim || !interim.owner) for (const r of rows) for (const m of redProblems(r)) bad.push(m);
    for (const m of modeProblems(rows)) bad.push(m);
    if (!interim) for (const r of rows) if (r.verdict !== 'PASS') bad.push(`${r.id} is ${r.verdict}`);
    if (!interim) for (const r of rows) for (const m of marginProblems(r)) bad.push(m);
    for (const r of rows) for (const m of captureProblems(r, { interim })) bad.push(m);
    if (!hud) bad.push('no HUD line: pass --hud-rate <the HUD\'s own worst rate a second from hud_check>');
    else if (hud.perSecond > HUD_LIMIT) bad.push(`the HUD's own rate is ${hud.perSecond} a second`);
    if (!seedPick) bad.push('no seed pick: pass --seed-pick <the output of tools/flash/pick-seeds.mjs>');
    if (bad.length) { console.error('not recorded: the summary is not a full passing run of the required set:'); for (const b of bad) console.error('  ' + b); return 1; }
    const full = git(REPO, ['rev-parse', sha]);
    if (interim) {
      // the honest state at the time of recording, so the pass file says what was waived and why
      interim.standing = {
        clips: rows.length,
        pass: rows.filter((r) => r.verdict === 'PASS').length,
        notPass: rows.filter((r) => r.verdict !== 'PASS').map((r) => ({ id: r.id, verdict: r.verdict, primary: r.primary, areaLower: r.areaLower, stricter: r.stricter })),
        marginRuleNotMet: rows.filter((r) => marginProblems(r).length).map((r) => r.id),
        needSecondCapture: rows.filter((r) => captureProblems(r).some((p) => /needs a second independent capture/.test(p))).map((r) => r.id),
        overThree: rows.filter((r) => r.primary > 3).map((r) => ({ id: r.id, primary: r.primary })),
        redAboveZero: rows.filter((r) => r.red !== 0).map((r) => ({ id: r.id, red: r.red })),
      };
    }
    const record = { hookFixed: true, extraSeeds, _why: 'A recorded full-set pass of the pixel check (tools/flash/release-pass.mjs --record). tools/build-site.mjs refuses to publish the playable site unless this file matches the commit being published and every row is PASS. Do not edit by hand.', commit: full, recorded: new Date().toISOString().slice(0, 10), ...hashesAt(REPO, full), rows: ids.map((id) => rows.find((r) => r.id === id)), covers: covered.judged.map((j) => ({ name: j.name, sha256: j.sha256, data: j.data, pileOn: j.carried })), notRead: rule.notRead.map((id) => ({ id, why: NOT_READ })), hud, seedPick, ...(interim ? { interim } : {}), ...(locked ? { locked } : {}) };
    writeFileSync(RECORD, JSON.stringify(record, null, 2) + '\n');
    console.log(`recorded ${interim && interim.owner ? `an OWNER record (${interim.owner}; ${interim.standing.pass} of ${interim.standing.clips} clips PASS, ${interim.standing.overThree.length} over 3 on the primary)` : interim ? `an INTERIM pass (${interim.legal}, until ${interim.expires}; ${interim.standing.pass} of ${interim.standing.clips} clips PASS)` : `a pass of ${ids.length} clips${locked ? ` (${LOCKED_STATEMENT})` : ''}`} for ${full.slice(0, 8)} in tools/flash/release-pass.json`);
    for (const id of rule.notRead) console.log(`${id}: not read: ${NOT_READ}`);
    return 0;
  }
  console.error('usage: node tools/flash/release-pass.mjs (--record --summary <summary.json> [--locked --build <dir or file>] [--recaptures <summary.json> --how "seed N"] [--seconds <summary.json>] --hud-rate <n> [--hud-source <text>] --seed-pick <pick.json> | --verify [--build <dir or file>: the build the record covers]) [--commit <sha>]\n  interim: --record ... --interim RL-<n> --from <date> --expires <date>  (the waivers of Legal\'s RL-136 are recorded in the file)');
  return 2;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exit(main(process.argv.slice(2)));
