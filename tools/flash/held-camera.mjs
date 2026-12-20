// Whose is a failed clip? The held-camera retake (Rendering's proposal and QA's conditions, 2026-12-12; docs/rendering/runs/a7f20225/two-player-flash). It NAMES AN OWNER and never turns a fail into a pass:
// a clip that failed has failed whatever this says, and this exits 1 whenever one did.
//
//   node tools/flash/held-camera.mjs --dir <site> --path "/index.html?flashcap=1" --clips <run-pixels --out folder> --out <NEW folder> [--clip id,id] [--keep] [--cpu-cap 25]
//
// For every clip of <clips>/summary.json that is not PASS, at each size it failed at, the SAME fight is taken again (the same scene, seed, page words, ticks and size) with one page word more: heldcam=A.B.C,
// the camera held where it stands at tick A, then where it stands at B, and so on (render/tools/flash_capture.gd _held_cam). A, B and C are HOLD_LEAD ticks before each stretch the clip is over in
// (events.mjs tickRanges), so the jump to a held view is more than the analyser's one second before the stretch. The rig runs on untouched: the fight is the clip's own, tick for tick.
// The word lives in the capture hook, which no build players get offers (UiHud.bypass_allowed).
//
// The route, from the held reading (QA):
//   the clip failed on a sensitivity run alone        nobody's: "fails on sensitivity only: look by hand" (its primary reading was never over, so the held one cannot say)
//   else, held at or under the gate of 2.5            Camera
//   still over, and lower by more than 1              both
//   still over, and lower by 1 or less                the effect's owner first
// The camera is held, not the world: the fight's line turns on the planet as two fighters fly apart, and the ground turns under a held camera with it (docs/rendering/contrast-plan.md, last section). When a held
// reading stays over, its line says how far the world turned in those seconds (the hook's `turn`): it may be the turn and not an effect. That changes no route and no verdict.
// It reports the ticks where the held picture had lost a player (the hook's `lost`): a low reading with nobody in the picture says less. For the first clip of each kind (a route, a player count
// and a planet: kindOf) the scenery-only version is taken too (scenery=1: the same camera, no bodies, effects or interface), to show what the camera and the world make by themselves. Its line gives what it
// reads IN the seconds the clip failed in, and apart from that what it reads anywhere else, which is not this failure (inAndOut).
// A held picture that is over only OUTSIDE the stretches the clip failed in says so on its line (heldNote): it jumps at every hold tick after the first, and that jump is the retake's own, not the effects'.
//
// For a whole clip only: one read with --skip, --variant or --ticks is another stretch of the match and is not routed. run-pixels.mjs takes a short list of page words and these are not on it, so a retake is never a clip's reading.
// It writes <out>/routes.json. One browser at a time (capture-web.mjs and its guard). Exit 1 a clip failed (always, routed or not), 0 none had, 2 bad input or no clip to look at, a clip that was never read, or a retake that could not be taken.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { changes, tickRanges } from './events.mjs';
import { parseSize, scalesFor, worstOf } from './readings.mjs';

export const GATE = 2.5;        // our gate on the primary reading (RL-119)
export const DROP = 1;          // a fall of more than this, still over the gate: the camera is part of it
export const TURN_SAY = 1;      // degrees the world turns in a stretch before it is worth saying
export const HOLD_LEAD = 70;    // ticks before a stretch the camera is held: the analyser remembers 60

/** Who looks at a failed clip, from its reading and the held one. Pure. */
export function routeOf(clip, held) {
  if (clip <= GATE) return 'by hand';   // over on a sensitivity run alone: the primary held reading says nothing about whose it is (EP, 2026-12-12)
  if (held <= GATE) return 'Camera';
  return clip - held > DROP ? 'both' : 'effect';
}

/** A route as its line says it. Pure. */
export const routeWords = (to) => ({ 'by hand': 'fails on sensitivity only: look by hand', effect: "the effect's owner first", both: "Camera and the effect's owner", Camera: 'Camera' })[to];

/** The ticks to hold the camera from, for the stretches [from, to] a clip is over in (in order). A stretch whose hold would fall inside the one before keeps that one's: a second jump there would count. Pure. */
export function holdsFor(ranges) {
  const out = [];
  let end = -Infinity;
  for (const [from, to] of [...ranges].sort((a, b) => a[0] - b[0])) {
    const at = Math.max(1, from - HOLD_LEAD);
    if (!out.length || at > end) out.push(at);
    end = Math.max(end, to);
  }
  return out;
}

/** Does the range [from, to] meet any of the ranges? */
const meets = ([a, b], ranges) => ranges.some(([from, to]) => a <= to && b >= from);

/** What kind of failure this is, for taking the scenery alone once a kind (QA, 2026-12-12): its route, its player count (the scene says it: pileon1, pileon2) and its planet. The hour and the seed do not count. Pure. */
export function kindOf(route, clip) {
  const planet = /(?:^|&)planet=(\d+)/.exec(clip.words || '');
  return `${route} ${clip.scenario} planet ${planet ? planet[1] : 'as the scene has it'}`;
}

/** The stretches a held clip is over in, from its reports (one a scale), in match ticks. The route rests on the primary reading, so when that is over the gate only its stretches count:
 *  a sensitivity run's stretch must not hide that the primary one is over somewhere else. When it is not, the sensitivity runs' are what is left. Pure. */
export function heldOver(reports) {
  const read = (entry) => tickRanges(entry, { frame: 0, tick: 0 });
  const primary = reports.flatMap((e) => read({ ...e, result: { ...e.result, combined: {} } }));
  return (primary.length ? primary : reports.flatMap(read)).sort((a, b) => a[0] - b[0]);
}

/** '' or the warning that a held clip is over only outside the stretches the clip itself failed in (QA, 2026-12-12), with the hold ticks inside those where the picture jumped. The first hold is no jump:
 *  the camera stops where it is. Pure. */
export function heldNote(over, ranges, holds) {
  if (!over.length || over.some((r) => meets(r, ranges))) return '';
  const jumps = holds.slice(1).filter((h) => over.some(([from, to]) => h >= from - 1 && h <= to + 1));
  return `OVER ONLY OUTSIDE the clip's own failing stretches (at ${over.map(([a, b]) => `${a}-${b}`).join(' ')})`
    + `${jumps.length ? `, where the held picture jumps at ${jumps.join(', ')}` : ', and no jump of the held picture is there'}: check that before sending it on`;
}

/** The most flashes a second counts in a capture's reports (one a scale; general and red, primary threshold), told apart: `inside`, the seconds with a change in one of the clip's failing stretches; `outside`,
 *  the seconds with none. Pure. */
export function inAndOut(reports, ranges) {
  const out = { inside: 0, outside: 0 };
  for (const { result: r } of reports) for (const section of [r.general, r.red]) {
    const list = changes((section && section.events) || []);
    for (let i = 0, j = 0; i < list.length; i++) {
      if (j < i) j = i;
      while (j + 1 < list.length && list[j + 1].tick < list[i].tick + r.fps) j++;
      const where = list.slice(i, j + 1).some((e) => meets([e.tick, e.tick], ranges)) ? 'inside' : 'outside';
      out[where] = Math.max(out[where], (j - i + 1) / 2);
    }
  }
  return out;
}

/** The scenery-alone reading as its line says it. Pure. */
export const sceneryWords = ({ inside, outside }) => `scenery alone ${inside} in the clip's failing seconds (${outside} outside them, not this failure)`;

/** The hook's `lost` rows [tick, seat] as { P1: [[from, to], ...], P2: ... }. Pure. */
export function lostRanges(rows) {
  const out = {};
  for (const [tick, seat] of [...(rows || [])].sort((a, b) => a[1] - b[1] || a[0] - b[0])) {
    const list = (out[`P${seat + 1}`] = out[`P${seat + 1}`] || []);
    const last = list[list.length - 1];
    if (last && tick <= last[1] + 1) last[1] = Math.max(last[1], tick); else list.push([tick, tick]);
  }
  return out;
}

/** How far the world turned under the held camera while the held clip was over: the most in any of those stretches, in degrees, from the hook's rows [tick, degrees since the hold]. null when the build does not
 *  report it. Pure. */
export function turnedIn(rows, over) {
  if (!rows) return null;
  let most = 0;
  for (const [from, to] of over) {
    const at = rows.filter(([tick]) => tick >= from && tick <= to).map(([, degrees]) => degrees);
    if (at.length) most = Math.max(most, Math.max(...at) - Math.min(...at));
  }
  return Math.round(most * 10) / 10;
}

/** '' or what a held reading that stays over may owe to the world's turn (the EP, 2026-12-12). It says where to look first: never a pass, and never another route. Pure. */
export function turnNote(reading, turned) {
  if (reading <= GATE) return '';
  if (turned === null) return "this build does not report the world's turn: the held picture may not have been still";
  return turned >= TURN_SAY ? `the world turned ${turned} degrees under the held camera: this may be the turn, not an effect` : '';
}

/** Do any of the lost ranges meet the stretches? Then the held reading may miss what was on the players. Pure. */
export const lostInStretch = (lost, ranges) => Object.values(lost).flat().some((r) => meets(r, ranges));

/** The page path with more words. Pure. */
export const withWords = (path, ...words) => words.filter(Boolean).reduce((p, w) => `${p}${p.includes('?') ? '&' : '?'}${w}`, path);

/** The sizes a summary row failed at, each with its worst reading there and the scales that were over. Pure. */
export function failedSizes(entry) {
  const rows = entry.readings || (entry.result && entry.result.readings) || [];
  const by = new Map();
  for (const r of rows.filter((x) => x.verdict !== 'PASS')) {
    const s = by.get(r.size) || { size: r.size, reading: 0, scales: [], at: [] };
    s.reading = Math.max(s.reading, r.primary, r.red || 0);
    s.scales.push(r.scale);
    if (r.atTick > 0) s.at.push(r.atTick);
    by.set(r.size, s);
  }
  return [...by.values()];
}

function main(argv) {
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  if (opt('--session')) process.env.MERIDIAN_SESSION = opt('--session');   // the captures this starts inherit the owner's name
  const DIR = opt('--dir'), PATH = opt('--path', '/index.html?flashcap=1'), CLIPS = opt('--clips'), OUT = opt('--out');
  if (!DIR || !CLIPS || !OUT) { console.error('usage: node tools/flash/held-camera.mjs --dir <site> --path "/index.html?flashcap=1" --clips <run-pixels --out folder> --out <NEW folder> [--clip id,id] [--keep] [--cpu-cap 25]'); return 2; }
  const sumFile = join(CLIPS, 'summary.json');
  if (!existsSync(sumFile)) { console.error(`held-camera: no summary.json in ${CLIPS} (a run-pixels.mjs --out folder)`); return 2; }
  if (existsSync(OUT)) { console.error(`held-camera: ${OUT} is there already: an old retake must not be read as this one`); return 2; }
  const only = opt('--clip') ? opt('--clip').split(',') : null;
  const all = JSON.parse(readFileSync(sumFile, 'utf8')).filter((e) => !only || only.includes(e.id));
  const missing = (only || []).filter((id) => !all.some((e) => e.id === id));
  if (!all.length || missing.length) { console.error(`held-camera: ${missing.length ? `no clip ${missing.join(', ')} in ${sumFile}` : `${sumFile} holds no clip`}: nothing was looked at`); return 2; }
  const unread = all.filter((e) => e.error || !e.result);
  const failed = all.filter((e) => !e.error && e.result && !e.result.pass);
  for (const e of unread) console.log(`${e.id}: NOT READ (${e.error || 'no result'}): nothing to route, and never a pass`);
  // run-pixels counts a clip NOT PASS when its register count differs from the headless run's, whatever the picture read: there is no stretch to hold the camera for, and it is not "none failed"
  const drift = all.filter((e) => !e.error && e.result && e.result.pass && e.cross && !e.cross.missing && !e.cross.agrees);
  for (const e of drift) console.log(`${e.id}: NOT PASS (its register count differs from the headless run's): nothing for this retake to route`);
  if (!failed.length) { console.log(`held-camera: no flash reading failed in ${all.length} clips; nothing to route`); return drift.length ? 1 : unread.length ? 2 : 0; }
  mkdirSync(OUT, { recursive: true });
  const here = dirname(fileURLToPath(import.meta.url));
  const node = (args) => spawnSync(process.execPath, args, { encoding: 'utf8', maxBuffer: 1 << 26, env: { ...process.env, MSYS_NO_PATHCONV: '1' } });

  /** One more capture of the clip with a page word, read at the size's scales: { clip, reports, result }. Throws, naming the clip. */
  const take = (e, size, word, name) => {
    const s = parseSize(size), dir = join(OUT, name);
    const c = node([join(here, 'capture-web.mjs'), '--dir', DIR, '--path', withWords(PATH, e.words, word), '--scenario', e.scenario, '--seed', String(e.seed), ...(e.slots ? ['--slots', e.slots.join(',')] : []), ...(e.reduced ? ['--reduced'] : []),
      '--ticks', String(e.ticks), '--width', String(s.w), '--height', String(s.h), '--out', dir, '--timeout', '3600', '--cpu-cap', opt('--cpu-cap', '25')]);
    if (c.status !== 0) throw new Error(`${e.id} at ${size}, ${word}: ${String(c.stdout + c.stderr).trim().split('\n').pop()}`);
    const clip = JSON.parse(readFileSync(join(dir, 'clip.json'), 'utf8'));
    if (clip.seedPlayed !== undefined && clip.seedPlayed !== e.seed) throw new Error(`${e.id} at ${size}: the retake played seed ${clip.seedPlayed}, not ${e.seed}: another fight`);
    const reports = [];
    const readings = scalesFor(s.w).map((scale) => {
      const json = join(dir, `analysis-s${scale}.json`);
      node([join(here, 'analyse-frames.js'), dir, '--scale', String(scale), '--json', json]);   // (its exit code is the verdict; the numbers are what is wanted)
      reports.push(JSON.parse(readFileSync(json, 'utf8'))[0]);
      return { size, scale, result: reports[reports.length - 1].result };
    });
    if (!argv.includes('--keep')) for (const f of readdirSync(dir)) if (/\.png$/i.test(f)) rmSync(join(dir, f));
    return { clip, reports, result: worstOf(readings) };
  };
  const numberOf = (r) => Math.max(r.general.flashes, r.red ? r.red.flashes : 0);

  const routes = [], kinds = new Set();
  let trouble = unread.length;
  for (const e of failed) for (const f of failedSizes(e)) {
    try {
      const dir = f.size === (e.sizes || [])[0] ? join(CLIPS, e.id) : join(CLIPS, `${e.id}@${f.size}`);
      const first = JSON.parse(readFileSync(join(dir, 'clip.json'), 'utf8'));
      if (first.skip || first.variant || (first.ticks !== undefined && first.ticks !== e.ticks)) throw new Error(`${e.id} at ${f.size}: the clip was read as a window or a variant (skip ${first.skip || 0}, variant ${first.variant || 0}, ${first.ticks} ticks): the retake is for a whole clip`);
      const found = f.scales.flatMap((scale) => tickRanges(JSON.parse(readFileSync(join(dir, `analysis-s${scale}.json`), 'utf8'))[0], { frame: 0, tick: 0 }));
      const ranges = found.length ? found : f.at.map((t) => [t, t + 60]);
      if (!ranges.length) throw new Error(`${e.id} at ${f.size}: its report names no stretch to hold the camera for`);
      const holds = holdsFor(ranges);
      const held = take(e, f.size, `heldcam=${holds.join('.')}`, `${e.id}@${f.size}-held`);
      const reading = numberOf(held.result), to = routeOf(f.reading, reading), lost = lostRanges(held.clip.lost);
      const over = heldOver(held.reports), note = heldNote(over, ranges, holds), turned = turnedIn(held.clip.turn, over), turn = turnNote(reading, turned);
      const row = { id: e.id, size: f.size, verdict: 'FAIL', reading: f.reading, held: reading, heldVerdict: held.result.combined.verdict, holds, stretches: ranges, heldStretches: over, heldOnlyOutside: note !== '', worldTurned: turned, route: to, lost, lostInStretch: lostInStretch(lost, ranges) };
      const kind = kindOf(to, e);
      if (!kinds.has(kind)) {
        kinds.add(kind);
        const alone = inAndOut(take(e, f.size, 'scenery=1', `${e.id}@${f.size}-scenery`).reports, ranges);
        row.scenery = alone.inside;
        row.sceneryOutside = alone.outside;
      }
      routes.push(row);
      const gone = Object.entries(lost).map(([who, l]) => `${who} ${l.map(([a, b]) => (a === b ? a : `${a}-${b}`)).join(' ')}`).join('; ');
      console.log(`${e.id} ${f.size}: FAIL stands (${f.reading}); camera held from ${holds.join(', ')}: ${reading} -> ${routeWords(to)}${to === 'by hand' ? ` (held: area 15% lower ${held.result.combined.lower}, longer memory ${held.result.combined.stricter})` : ''}${row.scenery === undefined ? '' : `; ${sceneryWords({ inside: row.scenery, outside: row.sceneryOutside })}`}${note ? `; ${note}` : ''}${turn ? `; ${turn}` : ''}`
        + `${gone ? `; players out of the held picture: ${gone}${row.lostInStretch ? ' (INSIDE a stretch: what was on them is not in this reading)' : ''}` : ''}`);
      if (to === 'Camera' && held.result.combined.verdict !== 'PASS') console.log(`  note: the held clip is at or under ${GATE} on the primary reading, but a sensitivity run is still over (area 15% lower ${held.result.combined.lower}, longer memory ${held.result.combined.stricter}): look at it`);
    } catch (err) { trouble++; console.error(`${e.id} ${f.size}: FAIL stands, NOT ROUTED: ${err.message}`); }
  }
  writeFileSync(join(OUT, 'routes.json'), JSON.stringify(routes, null, 2) + '\n');
  console.log(`held-camera: ${failed.length} clip(s) failed and still do; ${routes.length} routed, in ${join(OUT, 'routes.json')}`);
  return trouble ? 2 : 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) process.exit(main(process.argv.slice(2)));
