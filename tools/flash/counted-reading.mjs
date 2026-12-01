// Reads a counted desktop reading off the drive and says whether it counts, and if not why (Tools, 2026-11-28; Legal RL-298 and RL-303; docs/tools/linux-usb-kit.md).
//   node tools/flash/counted-reading.mjs <drive>/reading [--godot-events <saved match_events output>] [--out <record.md>]
// Run on this PC, in a checkout of THE PACKAGE'S COMMIT (the match files replay only there). For each match-N: did the picture move (motion.mjs, from the match's first frame); the analyser over the whole
// recording (the warning, cards and menus included); then match_events.gd over every saved match file, through tools/godot-run.sh. Writes numbers only: no frame is copied anywhere.
// The picture check (RL-298 condition 3) is not built, so the best this can say today is "everything but the picture check". It never says a build is safe or cleared.
import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { judge as judgeMotion, measure } from './motion.mjs';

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

/** The judgement over what was read. matches: [{ name, motion: {moving, problems}, flash: 'PASS' | 'OVER GATE' | 'FAIL' | null, file: bool }]; events: parseEvents' answer. Returns { counts, reasons }. Pure. */
export function judgeReading(matches, events) {
  const reasons = [];
  if (matches.length < 3) reasons.push(`${matches.length} match${matches.length === 1 ? '' : 'es'}: at least three are wanted`);
  for (const m of matches) {
    if (!m.motion || !m.motion.moving) reasons.push(`${m.name}: the picture did not move (${(m.motion && m.motion.problems.join('; ')) || 'not read'}): its reading is void`);
    if (m.flash !== 'PASS') reasons.push(`${m.name}: the analyser says ${m.flash || 'nothing'}`);
    if (!m.file) reasons.push(`${m.name}: no saved match file, so it did not reach its end card`);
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
    matches.push({ name, motion, flash, file: existsSync(file) });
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
