// Reads a counted desktop reading off the drive and says whether it counts, and if not why (Tools, 2026-11-28; Legal RL-298 and RL-303; docs/tools/linux-usb-kit.md).
//   node tools/flash/counted-reading.mjs <drive>/reading [--godot-events <saved match_events output>] [--out <record.md>]
// Run on this PC, in a checkout of THE PACKAGE'S COMMIT (the match files replay only there). For each match-N: did the picture move (motion.mjs, from the match's first frame); the analyser over the whole
// recording (the warning, cards and menus included); then match_events.gd over every saved match file, through tools/godot-run.sh. Writes numbers only: no frame is copied anywhere.
// The picture check (RL-298 condition 3) is not built, so the best this can say today is "everything but the picture check". It never says a build is safe or cleared.
import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';
import { judge as judgeMotion, measure } from './motion.mjs';

const { decodePng, encodePng } = createRequire(import.meta.url)('./wcag.js');

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(HERE, '..', '..');

/** What match_events.gd printed: { matches: [{n, ok, seed, computer, scripted: {attacks, beams} | null, over, shows}], missing: [..] | null when it did not finish, unread: bool }. Pure. */
export function parseEvents(text) {
  const matches = [];
  let missing = null, unread = false;
  for (const line of String(text).split(/\r?\n/)) {
    let m = /^match (\d+): seed (-?\d+), \d+ ticks, (both computer-driven from tick \d+|player one by recorded inputs \(\d+ attacks, \d+ beams\), player two computer-driven|NOT both computer-driven at the end), to a result (yes|NO); shows (.*)$/.exec(line);
    if (m) {
      const s = /\((\d+) attacks, (\d+) beams\)/.exec(m[3]);
      matches.push({ n: Number(m[1]), ok: true, seed: Number(m[2]), computer: m[3].startsWith('both'), scripted: s ? { attacks: Number(s[1]), beams: Number(s[2]) } : null, over: m[4] === 'yes', shows: m[5] });
    }
    m = /^match (\d+): CANNOT BE READ: (.*)$/.exec(line);
    if (m) matches.push({ n: Number(m[1]), ok: false, why: m[2] });
    m = /^MATCH EVENTS: (.*)$/.exec(line);
    if (m) { if (m[1] === 'all five seen') missing = []; else if (m[1].startsWith('MISSING ')) missing = m[1].slice(8).split(', '); else unread = true; }
  }
  return { matches, missing, unread };
}

/** The frames a counting run keeps as stills from launch to the match (Legal, RL-321): the first, one a second, the list of modes, the warning and the match's first. clip: its clip.json. Pure. */
export function stillFrames(clip) {
  const last = clip.matchFrom;
  if (!Number.isInteger(last)) return [];
  const want = new Set([0, clip.menuFrame, clip.warningFrame, last]);
  for (let i = 60; i <= last; i += 60) want.add(i);
  return [...want].filter((i) => Number.isInteger(i) && i >= 0 && i <= last).sort((a, b) => a - b);
}
const stillName = (i) => `frame${String(i).padStart(8, '0')}.png`;

/** One sheet of the stills, a quarter of their size, in time order, four to a row (for a person to look through). */
function sheet(files, out) {
  const first = decodePng(readFileSync(files[0]));
  const w = Math.max(1, first.w >> 2), h = Math.max(1, first.h >> 2), cols = 4, gap = 4, rows = Math.ceil(files.length / cols);
  const W = cols * (w + gap), H = rows * (h + gap), data = new Uint8Array(W * H * 4).fill(255);
  files.forEach((f, n) => {
    const img = decodePng(readFileSync(f)), x0 = (n % cols) * (w + gap), y0 = Math.floor(n / cols) * (h + gap);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const p = (y * 4 * img.w + x * 4) * 4, q = ((y0 + y) * W + x0 + x) * 4;
      for (let c = 0; c < 4; c++) data[q + c] = img.data[p + c];
    }
  });
  writeFileSync(out, encodePng(W, H, data));
}

/** The judgement over what was read. matches: [{ name, motion: {moving, problems}, flash: 'PASS' | 'OVER GATE' | 'FAIL' | null, file: bool, stills: bool }]; events: parseEvents' answer. Returns { counts, reasons }. Pure. */
export function judgeReading(matches, events) {
  const reasons = [];
  if (matches.length < 3) reasons.push(`${matches.length} match${matches.length === 1 ? '' : 'es'}: at least three are wanted`);
  for (const m of matches) {
    if (!m.motion || !m.motion.moving) reasons.push(`${m.name}: the picture did not move (${(m.motion && m.motion.problems.join('; ')) || 'not read'}): its reading is void`);
    if (m.flash !== 'PASS') reasons.push(`${m.name}: the analyser says ${m.flash || 'nothing'}`);
    if (!m.file) reasons.push(`${m.name}: no saved match file, so it did not reach its end card`);
    if (!m.stills) reasons.push(`${m.name}: the stills from launch to the match are not all there, so "no fight before the warning" cannot be seen (RL-321)`);
  }
  if (events.unread || events.missing === null) reasons.push('the moments could not be read from every match file');
  else if (events.missing.length) reasons.push(`not shown in any match: ${events.missing.join(', ')} (add matches until all appear, or take the one that cannot back to Legal)`);
  for (const e of events.matches) {
    if (!e.ok) { reasons.push(`match file ${e.n}: ${e.why}`); continue; }
    // RL-303 (1): both computer-driven, or scripted inputs that attack and fire beams (RL-308: the testers' build has no takeover key)
    if (!e.computer && !e.scripted) reasons.push(`match file ${e.n}: the two were not both computer-driven, and player one is not shown as driven against the computer`);
    else if (!e.computer && !(e.scripted.attacks > 0 && e.scripted.beams > 0)) reasons.push(`match file ${e.n}: player one's recorded inputs did not both attack and fire a beam (${e.scripted.attacks} attacks, ${e.scripted.beams} beams)`);
    if (!e.over) reasons.push(`match file ${e.n}: it did not reach a result`);
  }
  const seeds = events.matches.filter((e) => e.ok).map((e) => e.seed);
  if (new Set(seeds).size !== seeds.length) reasons.push('two matches have the same seed: they are one match recorded twice');
  return { counts: !reasons.length, reasons };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const argv = process.argv.slice(2);
  const opt = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : undefined; };
  const dir = argv.find((a, i) => !a.startsWith('--') && !String(argv[i - 1] || '').startsWith('--'));
  if (!dir || !existsSync(dir)) { console.error('usage: node tools/flash/counted-reading.mjs <drive>/reading [--godot-events <file>] [--out <record.md>]'); process.exit(2); }
  const folders = readdirSync(dir).filter((n) => /^match-\d+$/.test(n)).sort((a, b) => Number(a.slice(6)) - Number(b.slice(6)));
  const matches = [], files = [], table = [];
  for (const name of folders) {
    const frames = join(dir, name, 'frames');
    let motion = null, flash = null, columns = '';
    try {
      const clip = JSON.parse(readFileSync(join(frames, 'clip.json'), 'utf8'));
      motion = judgeMotion(measure(frames, { from: clip.matchFrom || 0 }));
      const r = spawnSync(process.execPath, [join(HERE, 'analyse-frames.js'), frames, '--scale', '1'], { encoding: 'utf8', maxBuffer: 1 << 26, timeout: 6 * 3600 * 1000 });
      columns = String(r.stdout).split(/\r?\n/).find((l) => /\b(PASS|OVER GATE|FAIL)\b/.test(l)) || '';
      const m = /(OVER GATE|PASS|FAIL)/.exec(columns);
      flash = r.status === 0 ? 'PASS' : r.status === 1 && m ? m[1] : null;
    } catch (e) { console.error(`${name}: ${e.message}`); }
    const file = join(dir, name, 'match.json');
    if (existsSync(file)) files.push(file);
    // the stills (RL-321), and one sheet of them to look through; both stay with the recording, never in the project
    let stills = false;
    try {
      const want = stillFrames(JSON.parse(readFileSync(join(frames, 'clip.json'), 'utf8')));
      const have = want.map((i) => join(dir, name, 'stills', stillName(i))).filter((f) => existsSync(f));
      stills = want.length > 0 && have.length === want.length;
      if (have.length) { sheet(have, join(dir, name, 'stills-sheet.png')); console.log(`${name}: ${have.length} of ${want.length} stills from launch to the match; look at ${name}/stills-sheet.png (in time order): no fight and nothing flashing before the warning`); }
    } catch (e) { console.error(`${name}: stills: ${e.message}`); }
    matches.push({ name, motion, flash, file: existsSync(file), stills });
    table.push(columns || `${name}: not read`);
    console.log(`${name}: ${motion ? (motion.moving ? 'moving' : 'STILL') : 'not read'}; analyser ${flash || 'did not read it'}; ${existsSync(file) ? 'match file there' : 'NO match file'}`);
  }
  let events = { matches: [], missing: null, unread: true };
  const given = opt('--godot-events');
  if (given) events = parseEvents(readFileSync(given, 'utf8'));
  else if (files.length) {
    const bash = process.platform === 'win32' ? 'C:/Program Files/Git/bin/bash.exe' : 'bash';
    const r = spawnSync(bash, [join(ROOT, 'tools', 'godot-run.sh').split('\\').join('/'), '--path', ROOT.split('\\').join('/'), '--script', 'res://tools/flash/match_events.gd', '--', ...files.map((f) => `--file=${resolve(f).split('\\').join('/')}`)], { encoding: 'utf8', timeout: 3600 * 1000, maxBuffer: 1 << 26 });
    events = parseEvents(r.stdout);
    for (const l of String(r.stdout).split(/\r?\n/)) if (/^(match \d+:|seen across|MATCH EVENTS)/.test(l)) console.log(l);
  }
  const j = judgeReading(matches, events);
  const verdict = j.counts ? 'EVERYTHING BUT THE PICTURE CHECK holds (RL-298 condition 3 is not built, so this is not yet a counted reading)' : `DOES NOT COUNT:\n- ${j.reasons.join('\n- ')}`;
  console.log(verdict);
  const record = opt('--out');
  if (record) {
    let head = '';
    try { head = readFileSync(join(dir, 'record.txt'), 'utf8').trim(); } catch { /* none */ }
    writeFileSync(record, `# A desktop reading\n\n\`\`\`\n${head}\n\`\`\`\n\n\`\`\`\n${table.join('\n')}\n\`\`\`\n\n${events.matches.map((e) => (e.ok ? `match file ${e.n}: seed ${e.seed}; shows ${e.shows}` : `match file ${e.n}: ${e.why}`)).join('\n')}\n\n${verdict}\n\nAn automated flash check on recorded gameplay (docs/tools/flash-check.md). This is not a clearance.\n`);
    console.log(`record: ${record}`);
  }
  process.exit(j.counts ? 0 : 1);
}
