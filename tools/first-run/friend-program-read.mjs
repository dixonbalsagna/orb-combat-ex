// The numbers a friend's-program reading on a CI runner prints (Tools, 2026-12-20; docs/tools/friend-part2-plan.md; Legal RL-449 conditions 4 and 5). Pure measuring: it reads a program or a frames folder and prints
// numbers. It presses no key, starts no program and keeps no picture. The workflow (.github/workflows/friend-read-windows.yml) and tools/first-run/runner-program-read.ps1 do the rest.
//   node tools/first-run/friend-program-read.mjs packhash <program> [--expect <list hash>]
//        the pack's file-list hash and content hash (the same two lines the friend build's record on Orb's PC prints, tools/desktop-local-build.mjs). With --expect, exit 1 when the list hash differs;
//        without it the line says NOT COMPARED, and the reading is a probe, not G21.
//   node tools/first-run/friend-program-read.mjs picture <frames folder> --size <WxH>
//        the picture check as measured values (RL-449 (4)): the first frame's size against the size asked, then size, distinct colours and mean brightness of frames at 30, 50, 60, 70 and 90 per cent; and the
//        warning evidence from the folder's clip.json (menuFrame, warningFrame, pressedAt, matchFrom): the warning screen came before the press, stayed up, held still, and the fight is read from after the press.
//        Exit 1 when the size is wrong or the warning evidence fails, 2 on bad input.
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createHash } from 'node:crypto';
import { packListHash } from '../desktop-package.mjs';

const { decodePng } = createRequire(import.meta.url)('../flash/wcag.js');

/** The warning evidence from a clip.json and the number of distinct pictures among the frames the warning stood for. Pure. `distinctBeforePress`: how many different pictures the last `held` frames before the press were. */
export function warningEvidence(clip, distinctBeforePress, held = 30) {
  const n = (v) => (Number.isInteger(v) ? v : null);
  const m = n(clip && clip.menuFrame), w = n(clip && clip.warningFrame), p = n(clip && clip.pressedAt), f = n(clip && clip.matchFrom);
  const problems = [];
  if (m === null || w === null || p === null || f === null) problems.push('clip.json does not name the list of modes, the warning, the press and the match (menuFrame, warningFrame, pressedAt, matchFrom)');
  else {
    if (!(m < w)) problems.push(`the warning (frame ${w}) did not come after the list of modes (frame ${m})`);
    if (!(w < p)) problems.push(`the press (frame ${p}) did not come after the warning was drawn (frame ${w})`);
    if (!(p < f)) problems.push(`the match (from frame ${f}) did not begin after the press (frame ${p})`);
    if (p - w < held) problems.push(`the warning stood for only ${p - w} frames before the press (at least ${held} are asked)`);
    if (distinctBeforePress === null) problems.push('the frames before the press could not be compared');
    else if (distinctBeforePress > 3) problems.push(`the ${held} frames before the press are ${distinctBeforePress} different pictures: the warning was not held still`);
  }
  return { ok: problems.length === 0, problems, line: problems.length ? `FINDING: ${problems.join('; ')}` : `the warning was drawn before the press: list of modes frame ${m}, warning frame ${w}, "I understand, start" pressed at frame ${p} (the warning stood ${p - w} frames; the last ${held} before the press are ${distinctBeforePress} picture(s)); the match is read from frame ${f}` };
}

/** Size, distinct colours (of a 1 in 7 sample of the pixels, quantised to 6 bits a channel) and mean brightness (0 to 255) of one decoded PNG. Pure. */
export function measureFrame(img) {
  const seen = new Set();
  let sum = 0, n = 0;
  for (let i = 0; i < img.w * img.h; i += 7) {
    const r = img.data[i * 4], g = img.data[i * 4 + 1], b = img.data[i * 4 + 2];
    seen.add(((r >> 2) << 12) | ((g >> 2) << 6) | (b >> 2));
    sum += 0.2126 * r + 0.7152 * g + 0.0722 * b; n++;
  }
  return { size: `${img.w}x${img.h}`, colours: seen.size, mean: n ? Math.round(sum / n * 10) / 10 : 0 };
}

/** The mean brightness of each cell of a 16 by 9 grid over the picture: 144 numbers, enough to say whether two pictures are the same screen (or one is the other dimmed) and not to show either. Pure. */
export function cellMeans(img, cols = 16, rows = 9) {
  const out = new Array(cols * rows).fill(0), cnt = new Array(cols * rows).fill(0);
  for (let y = 0; y < img.h; y += 3) for (let x = 0; x < img.w; x += 3) {
    const c = Math.min(cols - 1, Math.floor(x * cols / img.w)) + cols * Math.min(rows - 1, Math.floor(y * rows / img.h)), i = (y * img.w + x) * 4;
    out[c] += 0.2126 * img.data[i] + 0.7152 * img.data[i + 1] + 0.0722 * img.data[i + 2]; cnt[c]++;
  }
  return out.map((v, i) => (cnt[i] ? v / cnt[i] : 0));
}

/** How two pictures' cell means differ: the share of cells that differ by more than 15 per cent (and 3 grey levels), and the median of b over a for the cells with some light in a. Pure. */
export function cellsCompare(a, b) {
  let diff = 0; const ratios = [];
  for (let i = 0; i < a.length; i++) {
    if (Math.abs(a[i] - b[i]) > 3 && Math.abs(a[i] - b[i]) > 0.15 * Math.max(a[i], b[i])) diff++;
    if (a[i] > 8) ratios.push(b[i] / a[i]);
  }
  ratios.sort((x, y) => x - y);
  return { changed: Math.round(100 * diff / a.length), median: ratios.length ? Math.round(ratios[Math.floor(ratios.length / 2)] * 100) / 100 : null };
}

/** The frame numbers a driver's steps.txt names ("(frame 471, second 164)"), with the step's own words. Pure. */
export function stepFrames(text) {
  return String(text).split(/\r?\n/).map((l) => /^\s*step: (.*) \(frame (\d+), second \d+\)\s*$/.exec(l)).filter(Boolean).map((m) => ({ what: m[1], frame: Number(m[2]) }));
}

const names = (dir) => readdirSync(dir).filter((x) => /^frame.*\.png$/i.test(x)).sort();
const sig = (p) => createHash('sha1').update(readFileSync(p)).digest('hex');

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (k) => { const i = a.indexOf(k); return i >= 0 && i + 1 < a.length ? a[i + 1] : null; };
  const cmd = a[0];
  if (cmd === 'packhash' && a[1]) {
    let ph;
    try { ph = packListHash(readFileSync(resolve(a[1]))); } catch (e) { console.error(`friend-program-read: ${e.message}`); process.exit(2); }
    console.log(`pack file list hash (${ph.count} files): ${ph.list}`);
    console.log(`pack content hash: ${ph.content}`);
    const want = opt('--expect');
    if (!want) { console.log('NOT COMPARED: no expected hash was given, so this reading is a probe and not the G21 reading (Legal RL-449 (5))'); process.exit(0); }
    const same = want.trim().toLowerCase() === ph.list;
    console.log(same ? 'the file-list hash is the one the friend build\'s record names: the packed files match' : `FINDING: the file-list hash differs from the one asked (${want.trim()}): the packed files do not match the friend build, so this reading is void`);
    process.exit(same ? 0 : 1);
  } else if (cmd === 'steps' && a[1] && a[2]) {
    // numbers only: size, colours and mean brightness of the picture two frames after each step the driver logged, and of the last frame: where a stuck screen is, with no picture shown or kept
    const dir = resolve(a[1]);
    const all = existsSync(dir) ? names(dir) : [];
    if (!all.length) { console.log('no frames to measure'); process.exit(0); }
    const pick = (i) => { const k = Math.min(all.length - 1, Math.max(0, i)), m = measureFrame(decodePng(readFileSync(join(dir, all[k])))); return `frame ${k}: ${m.size}, ${m.colours} colours, mean brightness ${m.mean}`; };
    let text = '';
    try { text = readFileSync(resolve(a[2]), 'utf8'); } catch { /* no steps file: the last frame only */ }
    const lastCells = cellMeans(decodePng(readFileSync(join(dir, all[all.length - 1]))));
    for (const s of stepFrames(text)) {
      const k = Math.min(all.length - 1, s.frame + 2), cmp = cellsCompare(cellMeans(decodePng(readFileSync(join(dir, all[k])))), lastCells);
      console.log(`after "${s.what}": ${pick(s.frame + 2)}; against the last frame: ${cmp.changed} per cent of the screen's cells differ, the last is ${cmp.median === null ? 'n/a' : cmp.median} times as bright where this one has light`);
    }
    // a timeline: every so many frames, how much of the screen changed since the sample before (numbers only), so a screen that stops changing, or changes to another one, shows where
    const every = Math.max(120, Math.ceil(all.length / 50));
    let prev = null;
    for (let i = 0; i < all.length; i += every) {
      const im = decodePng(readFileSync(join(dir, all[i]))), m = measureFrame(im), c = cellMeans(im);
      console.log(`timeline frame ${i}: ${m.colours} colours, brightness ${m.mean}${prev ? `, ${cellsCompare(prev, c).changed} per cent of cells changed since the sample before` : ''}`);
      prev = c;
    }
    console.log(`the last frame: ${pick(all.length - 1)}; and ten before it: ${pick(all.length - 10)}`);
    process.exit(0);
  } else if (cmd === 'picture' && a[1] && opt('--size')) {
    const dir = resolve(a[1]), want = opt('--size');
    if (!existsSync(dir)) { console.error('friend-program-read: no such folder'); process.exit(2); }
    const all = names(dir);
    if (all.length < 10) { console.log(`FINDING: only ${all.length} frames`); process.exit(1); }
    let bad = false;
    const first = measureFrame(decodePng(readFileSync(join(dir, all[0]))));
    console.log(`first frame: ${first.size} (asked ${want}), ${first.colours} colours, mean ${first.mean}`);
    if (first.size !== want) { console.log(`FINDING: the program is not drawing at the size asked (${first.size}, not ${want})`); bad = true; }
    for (const pc of [30, 50, 60, 70, 90]) {
      const i = Math.min(all.length - 1, Math.floor(all.length * pc / 100)), m = measureFrame(decodePng(readFileSync(join(dir, all[i]))));
      console.log(`frame at ${pc}% (number ${i}): ${m.size}, ${m.colours} colours, mean ${m.mean}`);
      if (m.size !== first.size) { console.log('FINDING: the picture changed size during the recording'); bad = true; }
    }
    let clip = null;
    try { clip = JSON.parse(readFileSync(join(dir, 'clip.json'), 'utf8')); } catch { /* a finding below */ }
    let distinct = null;
    if (clip && Number.isInteger(clip.pressedAt) && clip.pressedAt >= 30 && clip.pressedAt <= all.length) distinct = new Set(all.slice(clip.pressedAt - 30, clip.pressedAt).map((x) => sig(join(dir, x)))).size;
    const w = warningEvidence(clip, distinct);
    console.log(w.line);
    process.exit(bad || !w.ok ? 1 : 0);
  } else { console.error('usage: friend-program-read.mjs packhash <program> [--expect <hash>] | picture <frames folder> --size <WxH>'); process.exit(2); }
}
