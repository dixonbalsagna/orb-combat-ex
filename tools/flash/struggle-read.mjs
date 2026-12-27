// One named beam scene, read the native way, as one command anyone can repeat (the EP, 2026-12-25; Legal RL-529): a clean copy of a revision, a patch or two if asked, Orb's switches,
// the engine's own capture off screen, then the four flash counts. It edits nothing in the repository; everything lands under --work.
//   node tools/flash/struggle-read.mjs --work <folder outside the repo>                      the struggle against the computer, HEAD, as played
//     --scene struggle|struggle2|single|pilebeam|brawl|pilebrawl      (tools/flash/flash_worst.gd says what each plays)
//     --rev <revision>   --patch <file.patch>  (repeatable; applied to the clean copy, so a change is read before it lands)
//     --hide beam,effects,particles,heads,figures      leave those pieces out of the picture: what carries a count
//     --planet N  --touch N  --sky noon|night the planet, its touch-down, and the sky held there (the game's own words; without them planet 7, touch-down 3, sunset)
//     --mode reduced|normal                    reduced (Reduce flashing on) is the default
//     --keep-pictures                          otherwise the pictures are deleted once counted (RL-469 (c))
//   node tools/flash/struggle-read.mjs --self-test
// A scene with stretches (the struggle: run-up, hold, end) is also counted over each, apart; the exit code is the whole window's.
// Exit 0 every count at or under 3 a second and no red flash, 1 a count over 3 or a red flash, 2 no reading (usage, a failed step, or the scene's event did not happen).
// The line is the published one (over 3 on any count, on either area). The printout judges Orb's copy (full area) and a friend's or a public one (15% less too) on a line each (RL-545). The window opens off screen through tools/machine/window-guard.mjs, one at a time; a busy machine is waited out.
// The held camera: --heldcam T keeps the picture where it stood at tick T (the match and the ground go on), to take the camera's own movement out of a reading.
import { spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { copyFileSync, existsSync, linkSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { constants, setPriority } from 'node:os';
import { basename, dirname, isAbsolute, join, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { exportRevision } from './head-export.mjs';
import { patchCount } from './patch-count.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
export const LINE = 3;
/** Each scene's window and the event that has to happen in its counted part. */
export const SCENES = {
  struggle: { ticks: 1020, skip: 600, event: 'cue:beam_struggle', what: 'one on one against the computer, two beams pushing', parts: 'struggle' },
  struggle2: { ticks: 540, skip: 0, event: 'cue:beam_struggle', what: 'one on one, two players, two beams pushing', parts: 'struggle' },
  single: { ticks: 460, skip: 0, event: 'cue:beam_fire', what: 'one on one against the computer, lone signature beams that hit', parts: 'beams' },
  pilebeam: { ticks: 180, skip: 0, event: 'cue:beam_fire', what: 'a signature beam as a match that names no mode plays it', parts: 'beams' },
  brawl: { ticks: 720, skip: 0, event: 'damage', what: 'one on one against the computer, a plain brawl, no signature pressed', parts: 'none' },
  pilebrawl: { ticks: 720, skip: 0, event: 'damage', what: 'a plain brawl as a match that names no mode plays it (Pile-On), no signature pressed', parts: 'none' },
};
const PIECES = ['beam', 'effects', 'particles', 'heads', 'figures', 'tint', 'outline', 'cue', 'guard'];
/** Two looks drawn with the figure, which no layer hides: left out by editing the clean copy (the struck body's tint, the struck body's lit outline). */
export const EDITS = {
  tint: ['render/core/look.gd', 'const HIT_TINT: float = 0.6', 'const HIT_TINT: float = 0.0'],
  outline: ['render/core/fighter_view.gd', 'RenderLook.HIT_EDGE if edge', 'RenderLook.OUTLINE if edge'],   // both the plain line and calm-blows' 
  cue: ['render/core/fighter_view.gd', 'cue_ring.visible = rt >= 0.0 and rt < 1.0', 'cue_ring.visible = false'],
  guard: ['render/core/fighter_view.gd', 'guard.visible = RenderLook.GUARD_ARC_ON and ga > 0.01', 'guard.visible = false'],
};
/** "Every effect hidden" as one word, --hide all-effects: what is left is the figures, the ground, the sky, the HUD and the camera. */
export const ALL_EFFECTS = ['beam', 'effects', 'particles', 'heads', 'tint', 'outline', 'cue', 'guard'];
/** The scene as this plan runs it (--ticks lets a scene run on, to reach a later shot). */
export const sceneOf = (plan) => (plan.ticks != null ? { ...SCENES[plan.scene], ticks: plan.ticks } : SCENES[plan.scene]);
/** The analysers count nothing until they have two seconds behind them, so a stretch cut out of a capture is given that much of its own first picture, standing still. */
export const LEAD = 120;

/** The stretches of a scene that are also counted on their own, from the run's own events: [{ name, from, to, list }]. `list`: picture numbers, 1-based, picture n being tick skip + n. Pure.
 *  A struggle: firing is every second that begins before the two beams push and can hold the second release, push every second wholly inside the struggle, end the second before it stops to a hundred ticks after.
 *  Lone beams: from each release that no other release is within a second of, to a second after its hit. */
export function partsOf(s, marks = {}) {
  const fires = marks['cue:beam_fire'] ?? [];
  let parts = [];
  if (s.parts === 'struggle') {
    const first = marks['struggle:first']?.[0], last = marks['struggle:last']?.[0];
    const second = fires.filter((t) => t <= first).at(-1);
    if (first == null || last == null || second == null) return [];
    parts = [['firing', second - 60, first + 59], ['push', first, last], ['end', last - 60, last + 100]];
  } else if (s.parts === 'beams') {
    const hits = [...(marks['beam_outcome:HIT'] ?? []), ...(marks['beam_outcome:PART'] ?? [])].sort((a, b) => a - b);
    for (const f of fires) {
      if (fires.some((o) => o !== f && Math.abs(o - f) <= 60)) continue;
      const hit = hits.find((h) => h >= f && !fires.some((o) => o > f && o <= h));
      if (hit != null) parts.push([`beam at ${f}`, f, hit + 60]);
    }
  }
  return parts.map(([name, a, b]) => {
    const from = Math.max(1, a - s.skip), to = Math.min(b, s.ticks) - s.skip;
    return { name, from: s.skip + from, to: s.skip + to, list: [...Array(LEAD).fill(from), ...Array.from({ length: to - from + 1 }, (_, x) => from + x)] };
  });
}

/** The game's own command-line words a plan passes on (main.gd reads them): the planet's touch-down, and the sky held at one key (noon, night) or place of its lap. Without them the game's own
 *  choice stands: touch-down 3 and the sunset. Pure. */
export const gameWords = (plan) => [...(plan.touch != null ? [`--touch=${plan.touch}`] : []), ...(plan.sky != null ? [`--sky=${plan.sky}`] : [])];

/** The command line as a plan, or { problem }. Pure. */
export function planOf(argv) {
  const plan = { scene: 'struggle', rev: 'HEAD', patches: [], hide: [], mode: 'reduced', motion: 'off', destruction: 'off', keep: false, work: null };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--keep-pictures') { plan.keep = true; continue; }
    if (a === '--entrance') { plan.entrance = true; continue; }
    if (a.startsWith('--motion=')) { plan.motion = a.slice(9); continue; }
    if (a.startsWith('--destruction=')) { plan.destruction = a.slice(14); continue; }
    const v = argv[++i];
    if (v === undefined || v.startsWith('--')) return { problem: `${a} wants a value` };
    if (a === '--work') plan.work = v;
    else if (a === '--scene') plan.scene = v;
    else if (a === '--rev') plan.rev = v;
    else if (a === '--patch') plan.patches.push(v);
    else if (a === '--hide') plan.hide = v.split(',').filter(Boolean).flatMap((h) => (h === 'all-effects' ? ALL_EFFECTS : [h]));
    else if (a === '--ticks') plan.ticks = Number(v);
    else if (a === '--mode') plan.mode = v;
    else if (a === '--motion') plan.motion = v;
    else if (a === '--destruction') plan.destruction = v;
    else if (a === '--heldcam') plan.heldcam = Number(v);
    else if (a === '--planet') plan.planet = Number(v);
    else if (a === '--touch') plan.touch = Number(v);
    else if (a === '--sky') plan.sky = v;
    else if (a === '--seed') plan.seed = Number(v);
    else return { problem: `unknown argument ${a}` };
  }
  if (!plan.work) return { problem: '--work <folder> is needed' };
  if (!SCENES[plan.scene]) return { problem: `no scene ${plan.scene}: ${Object.keys(SCENES).join(', ')}` };
  const odd = plan.hide.find((h) => !PIECES.includes(h));
  if (odd) return { problem: `--hide takes ${PIECES.join(', ')}, not ${odd}` };
  if (!['reduced', 'normal'].includes(plan.mode)) return { problem: '--mode is reduced or normal' };
  if (!['off', 'reduced'].includes(plan.motion)) return { problem: '--motion is off or reduced' };
  if (!['off', 'on'].includes(plan.destruction)) return { problem: '--destruction is off (as the game ships) or on' };
  if (plan.touch != null && !Number.isInteger(plan.touch)) return { problem: '--touch is a whole number, the planet\'s touch-down' };
  return plan;
}

/** True when `dir` is `root` or inside it. Pure. */
export function inside(root, dir) {
  const r = relative(resolve(root), resolve(dir));
  return r === '' || (!r.startsWith('..') && !isAbsolute(r));
}

/** Why the capture is no reading (empty when it is one). `hashes`: one per picture in order; `run`: flash_worst's run file or null. Pure. */
export function proofProblems(plan, run, hashes) {
  const s = sceneOf(plan), out = [], want = s.ticks - s.skip;
  if (hashes.length !== want) out.push(`${hashes.length} pictures for a window of ${want} ticks`);
  let changed = 0;
  for (let i = 1; i < hashes.length; i++) if (hashes[i] !== hashes[i - 1]) changed++;
  if (hashes.length < 2 || changed * 2 < hashes.length - 1) out.push(`the picture is still: ${changed} pictures differ from the one before`);
  if (!run) return [...out, 'the run file is missing: what was played is unknown'];
  if (run.ticks !== s.ticks) out.push(`the run stopped at tick ${run.ticks}, not ${s.ticks}`);
  if (run.reduce_flashing !== (plan.mode === 'reduced')) out.push('the run was not in the mode asked for');
  if (typeof run.reduced_motion !== 'boolean') out.push('the run does not say whether Reduced motion was on: an older recorder, which held it on in the reduced mode');
  else if (run.reduced_motion !== (plan.motion === 'reduced')) out.push(`Reduced motion was ${run.reduced_motion ? 'on' : 'off'}, not as asked for`);
  if (typeof run.destruction !== 'boolean') out.push('the run does not say whether destruction (shrapnel, dust, holes) was on: an older recorder, which had it on where players have it off');
  else if (run.destruction !== (plan.destruction === 'on')) out.push(`destruction was ${run.destruction ? 'on' : 'off'}, not as asked for`);
  const at = (run.marks?.[s.event] ?? []).filter((t) => t >= s.skip && t < s.ticks);
  if (!at.length) out.push(`the scene's event (${s.event}) did not happen in the counted part`);
  if (plan.hide.some((h) => !EDITS[h]) && !(run.events?.hidden_nodes > 0)) out.push('nothing was hidden, though --hide asked');
  if (s.parts === 'struggle' && run.marks?.['struggle:last']?.[0] > s.ticks - 60) out.push('the struggle did not end a second before the window did, so its end is not in the pictures');
  return out;
}

/** { over: [names of the counts over the line], red: bool }. `rows`: [{ name, worst, lower, two, red }]. Pure. */
export function verdictOf(rows) {
  const over = rows.filter((r) => [r.worst, r.lower, r.two].some((v) => v != null && v > LINE)).map((r) => r.name);
  return { over, red: rows.some((r) => r.red > 0) };
}

const sleep = (ms) => new Promise((ok) => setTimeout(ok, ms));
const run = (exe, args, opts = {}) => new Promise((ok) => {
  const c = spawn(exe, args, { windowsHide: true, ...opts });
  let out = '', err = '';
  c.stdout.on('data', (d) => (out += d));
  c.stderr.on('data', (d) => (err += d));
  c.on('error', (e) => ok({ code: -1, out, err: String(e) }));
  c.on('close', (code) => ok({ code, out, err }));
});
class NoReading extends Error {}
const must = (r, what) => { if (r.code !== 0) throw new NoReading(`${what} failed (exit ${r.code}): ${(r.err || r.out).trim().slice(-600)}`); return r; };

/** The clean copy with the patches and Orb's switches, imported. Kept for the next run of the same revision and patches. */
async function prepare(plan, work, env) {
  const tree = join(work, 'tree'), mark = join(work, 'tree.ready');
  const sha = must(await run('git', ['rev-parse', `${plan.rev}^{commit}`], { cwd: REPO }), 'git rev-parse').out.trim();
  const patches = plan.patches.map((p) => resolve(p));
  const edits = plan.hide.filter((h) => EDITS[h]);
  const key = [sha, ...patches.map((p) => createHash('sha1').update(readFileSync(p)).digest('hex')), ...edits].join(' ');
  if (existsSync(mark) && readFileSync(mark, 'utf8') === key) return { tree, sha };
  rmSync(mark, { force: true });
  rmSync(tree, { recursive: true, force: true });
  const x = exportRevision(REPO, tree, sha);
  if (!x.ok) throw new NoReading(x.message);
  const bare = { ...env, GIT_CEILING_DIRECTORIES: work };
  for (const p of patches) must(await run('git', ['-c', 'core.autocrlf=false', 'apply', '--whitespace=nowarn', p], { cwd: tree, env: bare }), `applying ${p}`);
  for (const e of edits) {
    const [file, from, to] = EDITS[e], at = join(tree, file), text = readFileSync(at, 'utf8');
    if (text.split(from).length !== 2) throw new NoReading(`--hide ${e}: ${file} no longer holds the line this leaves out`);
    writeFileSync(at, text.replace(from, () => to));
  }
  must(await run(process.execPath, [join(tree, 'tools', 'orb-state.mjs'), tree], { env: { ...env, CI: '1' } }), "setting Orb's switches");
  must(await run('bash', ['tools/godot-run.sh', '--headless', '--path', '.', '--import'], { cwd: tree, env }), 'the import');
  writeFileSync(mark, key);
  return { tree, sha };
}

/** An option the revision's own flash_worst.gd does not know would be passed over in silence and the reading taken for something it is not. */
export function unknownTo(script, plan) {
  const out = plan.heldcam != null && !script.includes('"--heldcam="') ? ['--heldcam'] : [];
  if (plan.entrance && !script.includes('"--entrance"')) out.push('--entrance');
  if (plan.motion === 'reduced' && !script.includes('"--motion="')) out.push('--motion');
  if (plan.destruction === 'on' && !script.includes('"--destruction="')) out.push('--destruction');
  for (const h of plan.hide) if (!EDITS[h] && !script.includes(`"${h}"`)) out.push(`--hide ${h}`);
  return out;
}

async function capture(plan, tree, out, env) {
  const unknown = unknownTo(readFileSync(join(tree, 'tools', 'flash', 'flash_worst.gd'), 'utf8'), plan);
  if (unknown.length) throw new NoReading(`this revision's flash_worst.gd does not know ${unknown.join(', ')}: add the patch that brings it, or read a later revision`);
  const s = sceneOf(plan), cap = join(out, 'pictures'), runs = join(out, 'runs'), fwd = (p) => p.replace(/\\/g, '/');
  const args = ['tools/machine/window-guard.mjs', '--limit', '900', '--tier', 'low', '--proof', join(out, 'window-proof.json'), '--', '--path', '.', '--fixed-fps', '60',
    '--rendering-method', 'gl_compatibility', '--rendering-driver', 'opengl3', '--audio-driver', 'Dummy', '--script', 'res://tools/flash/flash_worst.gd', '--',
    `--only=${plan.scene}`, `--modes=${plan.mode}`, `--ticks=${s.ticks}`, `--skip=${s.skip}`, `--planet=${plan.planet ?? 7}`, ...gameWords(plan), ...(plan.seed != null ? [`--seeds=${plan.seed}`] : []), `--capture=${fwd(cap)}`, '--size=960x540', `--out=${fwd(runs)}`,
    ...(plan.hide.some((h) => !EDITS[h]) ? [`--hide=${plan.hide.filter((h) => !EDITS[h]).join(',')}`] : []),
    ...(plan.heldcam != null ? [`--heldcam=${plan.heldcam}`] : []), ...(plan.entrance ? ['--entrance'] : []), ...(plan.motion === 'reduced' ? ['--motion=reduced'] : []), ...(plan.destruction === 'on' ? ['--destruction=on'] : [])];
  const until = Date.now() + 2 * 3600e3;
  for (;;) {
    rmSync(cap, { recursive: true, force: true });
    mkdirSync(cap, { recursive: true });
    const r = await run(process.execPath, args, { cwd: tree, env });
    writeFileSync(join(out, 'capture.log'), r.out + r.err);
    if (![75, 76, 77].includes(r.code) || Date.now() > until) { must(r, 'the capture'); break; }
    console.log(`the screen or the machine is taken (window guard exit ${r.code}): waiting`);
    await sleep(10000); // short: with several sessions queuing, a long wait gives the free slot away every time
  }
  const frames = join(cap, `${plan.scene}-${plan.mode}`);
  const file = join(runs, `flash-${plan.scene}-${plan.mode}.json`);
  return { frames, cap, run: existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : null };
}

/** What the capture's own check says of a held view (flash_worst.gd _say_held). A revision without the check could hold a view that a send then turned (until 2026-12-26), so silence is not "held". Pure. */
export const heldSaid = (log) => log.split(/\r?\n/).find((l) => l.startsWith('HELD ')) || 'HELD not checked by this revision: do not take the view as held without looking at the far ground from start to end';

/** The main analyser's exit:0 every clip passes, 1 one does not (the figures are still written), anything else is no reading. Pure. */
export const analysed = (code) => code === 0 || code === 1;

/** The three counts, each with its own tool from the clean copy. */
export async function count(tree, frames, out) {
  const json = join(out, 'main.json');
  const main = await run(process.execPath, [join(tree, 'tools/flash/analyse-frames.js'), frames, '--scale', '1', '--json', json]);
  if (!analysed(main.code)) must(main, 'the main analyser');
  const m = JSON.parse(readFileSync(json, 'utf8'))[0].result;
  const req = createRequire(join(tree, 'tools', 'flash', 'wcag.js'));
  const W = req(join(tree, 'tools/flash/wcag.js')), { shrink } = req(join(tree, 'tools/flash/analyse-frames.js'));
  // Accessibility's two counters: the clean copy's, or this checkout's when the revision read does not carry them (a perf landing branch does not)
  const acc = [tree, REPO].map((r) => join(r, 'docs', 'accessibility', 'tools')).find((d) => existsSync(join(d, 'flash_places.cjs')) && existsSync(join(d, 'flash_onecount.cjs')));
  if (!acc) throw new NoReading('the place count and the one count (docs/accessibility/tools) are in neither the revision read nor this checkout');
  const { places } = req(join(acc, 'flash_places.cjs'));
  const files = readdirSync(frames).filter((f) => /\.png$/i.test(f)).sort();
  const p = places(W, (i) => shrink(W.decodePng(readFileSync(join(frames, files[i]))), 2), files.length);
  // Legal's "patch 5" (RL-546): on every reading, its overs counted. From this checkout, whatever the revision read holds.
  const patched = patchCount(frames, { places: join(acc, 'flash_places.cjs'), json: join(out, 'patch5.json') });
  const o = must(await run(process.execPath, [join(acc, 'flash_onecount.cjs'), frames, '--root', tree, '--scale', '2', '--json']), 'the one count');
  const one = JSON.parse(o.out.trim().split('\n').pop());
  return [
    { name: 'main analyser', worst: m.general.flashes, lower: m.combined.lower, two: m.combined.stricter, red: m.red.flashes },
    { name: 'place count', worst: p.primary.flashes, lower: p.lower.flashes, two: p.stricter?.flashes ?? null, red: [p.primary, p.lower, p.stricter].some((x) => x?.colour === 'red' && x.flashes > LINE) ? 1 : 0 },
    { name: 'one count', worst: one.general.flashes, lower: one.general.lower, two: null, red: one.red.flashes, at: one.general.at },
    patched,
  ];
}

/** The three counts over one stretch of the pictures. */
export async function countPart(tree, frames, pngs, part, out) {
  const dir = join(out, `part-${part.name}`), to = join(dir, 'pictures');
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(to, { recursive: true });
  for (const f of readdirSync(frames).filter((x) => !/\.png$/i.test(x))) copyFileSync(join(frames, f), join(to, f));
  part.list.forEach((n, i) => {
    const from = join(frames, pngs[n - 1]), dest = join(to, `frame-${String(i + 1).padStart(6, '0')}.png`);
    try { linkSync(from, dest); } catch { copyFileSync(from, dest); }
  });
  try { return await count(tree, to, dir); } finally { rmSync(to, { recursive: true, force: true }); }
}

export const table = (rows) => ['count            flashes a second   15% less area   two-second memory   red',
  ...rows.map((r) => `${r.name.padEnd(17)}${String(r.worst).padEnd(19)}${String(r.lower).padEnd(16)}${String(r.two ?? '-').padEnd(20)}${r.red}`)].join('\n');
/** The ticks of the one count's worst second: `at` is the last picture of it, 0-based in the pictures counted (`list`, or the whole capture). Pure. */
export function secondOf(s, rows, list) {
  const at = rows.find((r) => r.name === 'one count')?.at;
  if (at == null || at < 0) return null;
  const end = s.skip + (list ? list[at] : at + 1);
  return [end - 59, end];
}
const where = (s, rows, list) => { const w = secondOf(s, rows, list); return w ? `\none count's worst second: ticks ${w[0]} to ${w[1]}` : ''; };
/** RL-545: the one reading judged twice, a line each. Orb's and Orb 2's copy is judged at the published area (a two-second memory count there too); a friend's copy or anything public
 *  is held to 2.5 there, and to the line with the area 15% smaller (RL-318). A red flash fails both. Pure. */
export function judged(rows) {
  const FRIENDS = 2.5;
  const names = (keys) => rows.filter((r) => keys.some((k) => r[k] != null && r[k] > LINE)).map((r) => r.name), red = rows.some((r) => r.red > 0);
  const line = (who, over) => `${who}: ${over.length || red ? `OVER: ${[...over, ...(red ? ['a red flash'] : [])].join(', ')}` : 'passes'}`;
  return [line(`Orb's and Orb 2's copy (full area)`, names(['worst', 'two'])), line(`a friend's copy or anything public (15% less area too)`, rows.filter((r) => r.worst > FRIENDS || [r.two, r.lower].some((v) => v != null && v > LINE)).map((r) => r.name))];
}
const said = (rows) => judged(rows).join('\n');

async function main(argv) {
  const plan = planOf(argv);
  if (plan.problem) { console.error(`struggle-read: ${plan.problem}`); return 2; }
  const work = resolve(plan.work);
  if (inside(REPO, work)) { console.error('struggle-read: --work must be a folder outside the repository'); return 2; }
  try { setPriority(process.pid, constants.priority.PRIORITY_BELOW_NORMAL); } catch { /* the runs are only slower to give way */ }
  const env = { ...process.env, ORB_RUN_DATA: join(work, 'userdata') };
  const name = `${plan.scene}-${plan.mode}${plan.hide.length ? `-without-${plan.hide.join('-')}` : ''}`, out = join(work, name);
  try {
    mkdirSync(out, { recursive: true });
    const { tree, sha } = await prepare(plan, work, env);
    const c = await capture(plan, tree, out, env);
    const pngs = existsSync(c.frames) ? readdirSync(c.frames).filter((f) => /\.png$/i.test(f)).sort() : [];
    const hashes = pngs.map((f) => createHash('sha1').update(readFileSync(join(c.frames, f))).digest('hex'));
    const problems = proofProblems(plan, c.run, hashes);
    if (problems.length) throw new NoReading(problems.join('; '));
    const rows = await count(tree, c.frames, out);
    const v = verdictOf(rows), s = sceneOf(plan);
    const at = c.run.marks[s.event].find((t) => t >= s.skip);
    console.log(`${plan.scene}: ${s.what}; ${sha.slice(0, 9)}${plan.patches.length ? ` + ${plan.patches.map((p) => `${basename(p, '.patch')} ${createHash('sha256').update(readFileSync(p)).digest('hex').slice(0, 12)}`).join(', ')}` : ''}, Orb's switches, Reduce flashing ${c.run.reduce_flashing ? 'on' : 'off'}, Reduced motion ${c.run.reduced_motion ? 'on' : 'off'}, destruction ${c.run.destruction ? 'on' : 'off'}, planet ${plan.planet ?? 7}${plan.touch != null ? ` touch ${plan.touch}` : ''}${plan.sky != null ? `, sky ${plan.sky}` : ''}${plan.hide.length ? `, without ${plan.hide.join(', ')}` : ''}; ${s.event} at tick ${at}`);
    if (plan.heldcam != null) console.log(heldSaid(readFileSync(join(out, 'capture.log'), 'utf8')));
    console.log(`whole, ticks ${s.skip} to ${s.ticks}:\n${table(rows)}${where(s, rows)}\n${said(rows)}`);
    const parts = [];
    for (const part of partsOf(s, c.run.marks)) {
      const r = await countPart(tree, c.frames, pngs, part, out), pv = verdictOf(r);
      parts.push({ name: part.name, from: part.from, to: part.to, worstSecond: secondOf(s, r, part.list), rows: r, ...pv });
      console.log(`\n${part.name}, ticks ${part.from} to ${part.to}:\n${table(r)}${where(s, r, part.list)}\n${said(r)}`);
    }
    writeFileSync(join(out, 'reading.json'), JSON.stringify({ plan: { ...plan, patches: plan.patches.map((p) => ({ name: basename(p), sha256: createHash('sha256').update(readFileSync(p)).digest('hex').slice(0, 12) })), work: undefined }, revision: sha, settings: { reduce_flashing: c.run.reduce_flashing, reduced_motion: c.run.reduced_motion, destruction: c.run.destruction }, eventTick: at, rows, ...v, parts }, null, 1));
    if (!plan.keep) rmSync(c.cap, { recursive: true, force: true });
    return v.over.length || v.red ? 1 : 0;
  } catch (e) {
    console.error(`struggle-read: NO READING: ${e instanceof NoReading ? e.message : e.stack}`);
    return 2;
  }
}

function selfTest() {
  let bad = 0, n = 0;
  const is = (name, got, want) => { n++; if (JSON.stringify(got) !== JSON.stringify(want)) { bad++; console.log(`FAIL ${name}: ${JSON.stringify(got)} is not ${JSON.stringify(want)}`); } };
  is('the defaults', planOf(['--work', 'w']), { scene: 'struggle', rev: 'HEAD', patches: [], hide: [], mode: 'reduced', motion: 'off', destruction: 'off', keep: false, work: 'w' });
  is('Reduced motion is on only by name', [planOf(['--work', 'w', '--motion=reduced']).motion, planOf(['--work', 'w', '--motion', 'reduced']).motion, !!planOf(['--work', 'w', '--motion', 'on']).problem], ['reduced', 'reduced', true]);
  is('all the words', planOf(['--work', 'w', '--scene', 'pilebeam', '--patch', 'a', '--patch', 'b', '--hide', 'particles,heads', '--keep-pictures']),
    { scene: 'pilebeam', rev: 'HEAD', patches: ['a', 'b'], hide: ['particles', 'heads'], mode: 'reduced', motion: 'off', destruction: 'off', keep: true, work: 'w' });
  for (const argv of [[], ['--work'], ['--work', 'w', '--scene', 'x'], ['--work', 'w', '--hide', 'sparks'], ['--work', 'w', '--mode', 'calm'], ['--work', 'w', '--what', '1']]) is(`refused ${argv.join(' ')}`, typeof planOf(argv).problem, 'string');
  is('inside', [inside('/a/repo', '/a/repo'), inside('/a/repo', '/a/repo/x'), inside('/a/repo', '/a/other'), inside('/a/repo', '/a')], [true, true, false, false]);
  const plan = planOf(['--work', 'w', '--scene', 'struggle2']), hashes = Array.from({ length: 540 }, (_, i) => `h${i}`);
  const good = { ticks: 540, reduce_flashing: true, reduced_motion: false, destruction: false, marks: { 'cue:beam_struggle': [158], 'struggle:first': [158], 'struggle:last': [400] }, events: {} };
  is('a struggle still going at the end', proofProblems(plan, { ...good, marks: { ...good.marks, 'struggle:last': [539] } }, hashes).length, 1);
  is('stretches round a struggle', partsOf(SCENES.struggle2, { ...good.marks, 'cue:beam_fire': [127, 157] }).map((p) => [p.name, p.from, p.to]), [['firing', 97, 217], ['push', 158, 400], ['end', 340, 500]]);
  is('a reading', proofProblems(plan, good, hashes), []);
  is('no struggle, no reading', proofProblems(plan, { ...good, marks: {} }, hashes).length, 1);
  is('a still picture', proofProblems(plan, good, Array(540).fill('h')).length, 1);
  is('too few pictures', proofProblems(plan, good, hashes.slice(1)).length, 1);
  is('no run file', proofProblems(plan, null, hashes).length, 1);
  is('the wrong mode', proofProblems(plan, { ...good, reduce_flashing: false }, hashes).length, 1);
  is('a film that does not say Reduced motion, and one that had it on unasked', [proofProblems(plan, { ...good, reduced_motion: undefined }, hashes).length, proofProblems(plan, { ...good, reduced_motion: true }, hashes).length], [1, 1]);
  is('a film that does not say destruction, and one that had it on unasked', [proofProblems(plan, { ...good, destruction: undefined }, hashes).length, proofProblems(plan, { ...good, destruction: true }, hashes).length], [1, 1]);
  is('hide that hid nothing', proofProblems({ ...plan, hide: ['particles'] }, good, hashes).length, 1);
  is('an event before the counted part', proofProblems(planOf(['--work', 'w']), { ...good, ticks: 1020, marks: { 'cue:beam_struggle': [158] } }, hashes.slice(0, 420)).length, 1);
  const row = (name, worst, lower, two = null, red = 0) => ({ name, worst, lower, two, red });
  is('at the line is under', verdictOf([row('a', 3, 3, 3), row('b', 2.5, 3)]), { over: [], red: false });
  is('any figure over', verdictOf([row('a', 3, 3.5), row('b', 2, 2, 3.5), row('c', 4, 4)]).over, ['a', 'b', 'c']);
  is('red', verdictOf([row('a', 1, 1, 1, 1)]).red, true);
  is('the sky and the touch-down go to the game as its own words', gameWords(planOf(['--work', 'w', '--touch', '2', '--sky', 'noon'])), ['--touch=2', '--sky=noon']);
  is('neither unless asked', gameWords(planOf(['--work', 'w'])), []);
  is('a touch-down that is no number is refused', planOf(['--work', 'w', '--touch', 'two']).problem != null, true);
  is('3.5 only at the smaller area passes Orb\'s copy and not a friend\'s', judged([row('a', 3, 3.5)]), ['Orb\'s and Orb 2\'s copy (full area): passes', 'a friend\'s copy or anything public (15% less area too): OVER: a']);
  is('3 at full area passes Orb\'s copy and not a friend\'s (2.5 there, RL-318)', judged([row('a', 3, 3), row('b', 2.5, 3, 3)]), ['Orb\'s and Orb 2\'s copy (full area): passes', 'a friend\'s copy or anything public (15% less area too): OVER: a']);
  is('over at full area or on the two-second memory fails both', judged([row('b', 2, 2, 3.5), row('c', 4, 4)]), ['Orb\'s and Orb 2\'s copy (full area): OVER: b, c', 'a friend\'s copy or anything public (15% less area too): OVER: b, c']);
  is('a red flash fails both', judged([row('a', 1, 1, 1, 1)]), ['Orb\'s and Orb 2\'s copy (full area): OVER: a red flash', 'a friend\'s copy or anything public (15% less area too): OVER: a red flash']);
  const ps = partsOf(SCENES.struggle, { 'cue:beam_fire': [61, 661, 692], 'struggle:first': [699], 'struggle:last': [920] });
  is('the three stretches', ps.map((p) => [p.name, p.from, p.to, p.list.length, p.list[0], p.list[LEAD]]), [['firing', 632, 758, 247, 32, 32], ['push', 699, 920, 342, 99, 99], ['end', 860, 1020, 281, 260, 260]]);
  const lone = partsOf(SCENES.single, { 'cue:beam_fire': [61, 213, 361, 390, 700], 'beam_outcome:PART': [111], 'beam_outcome:HIT': [440] });
  is('lone beams that hit', lone.map((p) => [p.name, p.from, p.to]), [['beam at 61', 61, 171]]);
  is('a held camera and the two looks', planOf(['--work', 'w', '--heldcam', '105', '--hide', 'tint,outline']), { scene: 'struggle', rev: 'HEAD', patches: [], hide: ['tint', 'outline'], mode: 'reduced', motion: 'off', destruction: 'off', keep: false, work: 'w', heldcam: 105 });
  is('what the capture says of a hold is passed on, and silence is not a hold', [heldSaid('a\r\nHELD view MOVED: 58 px at the worst\r\nb'), heldSaid('a\nb').startsWith('HELD not checked')], ['HELD view MOVED: 58 px at the worst', true]);
  is('the two looks hide no node, so none need be', proofProblems(planOf(['--work', 'w', '--hide', 'tint,outline']), { ...good, events: {} }, hashes).length, proofProblems(planOf(['--work', 'w']), { ...good, events: {} }, hashes).length);
  is('another planet and seed', ((p) => [p.planet, p.seed])(planOf(['--work', 'w', '--planet', '12', '--seed', '4242'])), [12, 4242]);
  is('an option the revision does not know is refused, not passed over', unknownTo('elif a.begins_with("--hide="): ["beam"]', { heldcam: 5, hide: ['beam', 'figures', 'tint'] }), ['--heldcam', '--hide figures']);
  is('the entrance, and a tree that cannot open one', [planOf(['--work', 'w', '--entrance', '--seed', '4']).entrance, planOf(['--work', 'w', '--entrance', '--seed', '4']).seed, unknownTo('', { entrance: true, hide: [] })], [true, 4, ['--entrance']]);
  is('every effect hidden in one word, and a scene run on', [planOf(['--work', 'w', '--hide', 'all-effects']).hide, sceneOf(planOf(['--work', 'w', '--scene', 'pilebeam', '--ticks', '540'])).ticks, sceneOf(planOf(['--work', 'w', '--scene', 'pilebeam'])).ticks], [ALL_EFFECTS, 540, 180]);
  is('no events, no stretches', [partsOf(SCENES.struggle), partsOf(SCENES.single)], [[], []]);
  const rows = [{ name: 'one count', at: 101 }];
  is('the worst second of the whole', secondOf(SCENES.struggle, rows), [643, 702]);
  is('and of a stretch', secondOf(SCENES.struggle, [{ name: 'one count', at: LEAD + 3 }], ps[0].list), [576, 635]);
  is('an over reading is a reading', [0, 1, 2, -1].map(analysed), [true, true, false, false]);
  console.log(bad ? `struggle-read self-test: ${bad} of ${n} FAILED` : `struggle-read self-test: ${n} ok`);
  return bad ? 1 : 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  process.exit(process.argv.includes('--self-test') ? selfTest() : await main(process.argv.slice(2)));
}
