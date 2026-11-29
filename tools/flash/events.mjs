// WHERE a reading's events are: reads the analyser's JSON (analyse-frames.js --json, or a clip's analysis.json from run-pixels.mjs) and prints, as plain numbers, every stretch of the recording that is
// over the gate on the primary reading: its frames, the second into the recording, the match tick where one can be worked out, and each change the analyser counted there. Reads no picture, keeps none.
//   node tools/flash/events.mjs <analysis.json> [more.json ...] [--anchor FRAME:TICK] [--max 40]
//   node tools/flash/events.mjs <analysis.json> --anchor FRAME:TICK --ranges      one line, "a-b,c-d": the match ticks to ask the game about (tools/flash/stretch_causes.gd)
// A clip run-pixels.mjs read has one report a size and scale (<clip>/analysis-s*.json): give it those. Its <clip>/analysis.json is the worst of them, with the events of ONE, and says so.
// --anchor: a frame of the recording at which the match was at TICK (a Linux reading: the frame where player one was handed to the computer, and the tick the match file gives it). Ticks printed from it
// are ABOUT: they drift wherever the game held the match still (a pause, the end card).
// Stretches of the primary reading come first. A sensitivity run over the failing limit (lower area threshold, longer memory) has its stretches listed after, those lying on a primary stretch by name only.
// A report from before the analyser kept those events (2026-11-29) names the run, with where its worst second starts if known.
import { readFileSync } from 'node:fs';
import { basename } from 'node:path';
import { pathToFileURL } from 'node:url';

/** Same-sign neighbours are one change (the analyser's rule, wcag.js worstWindow). */
export function changes(events) {
  const out = [];
  for (const e of events) if (!out.length || out[out.length - 1].sign !== e.sign) out.push(e);
  return out;
}

/** Every run of changes where some second holds more than `gate` flashes (changes / 2), overlapping seconds joined: [{ list, most }]. */
export function stretches(events, fps, gate) {
  const ch = changes(events);
  const spans = [];
  for (let i = 0, j = 0; i < ch.length; i++) {
    if (j < i) j = i;
    while (j + 1 < ch.length && ch[j + 1].tick < ch[i].tick + fps) j++;
    const flashes = (j - i + 1) / 2;
    if (flashes <= gate) continue;
    const last = spans[spans.length - 1];
    if (last && i <= last.to) { last.to = Math.max(last.to, j); last.most = Math.max(last.most, flashes); } else spans.push({ from: i, to: j, most: flashes });
  }
  return spans.map((s) => ({ list: ch.slice(s.from, s.to + 1), most: s.most }));
}

/** The lines for one entry of the analyser's report. `anchor`: { frame, tick } or null. */
export function describe(entry, { anchor = null, max = 40 } = {}) {
  const r = entry.result, meta = entry.meta || {};
  const fps = r.fps, gate = r.params && typeof r.params.gate === 'number' ? r.params.gate : 2.5;
  const px = r.width * r.height;
  const matchFrom = Number.isFinite(meta.matchFrom) ? meta.matchFrom : null;
  const sec = (f) => ((f - 1) / fps).toFixed(2);
  const off = anchor ? anchor.frame - anchor.tick : 0;   // the frame at which the match was at tick 0
  const tick = (f) => (!anchor ? '' : f < off ? ', before the match' : `, tick about ${f - off}`);
  const where = (f) => (matchFrom !== null && f < matchFrom ? ' (before the match: warning, menus or loading)' : '');
  const c = r.combined || {};
  const lines = [`flash events: ${basename(String(entry.clip))}${meta.reduced ? ' (reduced)' : ''}, ${r.width}x${r.height}, ${r.frames} frames at ${fps} a second; ${c.verdict} (primary ${c.primary}, area threshold 15% lower ${c.lower}, longer memory ${c.stricter === null || c.stricter === undefined ? 'not read' : c.stricter}; the gate is ${gate})`];
  if (typeof entry.scale === 'number') lines[0] += `, read at scale ${entry.scale}`;
  if (Array.isArray(r.readings) && r.readings.length > 1) lines.push(`NOTE: this report is the worst of ${r.readings.length} readings; the counts above are the largest of them, the events below are ONE reading's (${r.worst.size} at scale ${r.worst.scale}). List the others from <clip>/analysis-s*.json: ${r.readings.map((x) => `${x.size} s${x.scale}: ${x.primary}`).join(', ')}`);
  if (anchor) lines.push(`match tick = frame - ${off} (ABOUT: the match was at tick ${anchor.tick} at frame ${anchor.frame}; it drifts wherever the game held the match still)`);
  let over = 0;
  for (const [kind, section] of [['general', r.general], ['red', r.red]]) {
    const all = stretches(section.events, fps, gate);
    over += all.length;
    lines.push(`${kind}: ${changes(section.events).length} changes counted in all; ${all.length} stretch(es) over the gate on the primary reading`);
    // the worst first when there are more than can be listed; then back into the order they happen
    const shown = all.length > max ? [...all].sort((a, b) => b.most - a.most).slice(0, max).sort((a, b) => a.list[0].tick - b.list[0].tick) : all;
    if (shown.length < all.length) lines.push(`  (the ${max} worst are listed; ${all.length - max} more are not)`);
    for (const [n, s] of shown.entries()) {
      const a = s.list[0].tick, b = s.list[s.list.length - 1].tick;
      const span = !anchor ? '' : a < off ? ', begins before the match' : `, tick about ${a - off} to ${b - off}`;
      lines.push(`  ${kind} stretch ${n + 1}: frames ${a}-${b}, second ${sec(a)}-${sec(b)} of the recording${span}; most in one second: ${s.most}${where(a)}`);
      for (const e of s.list) lines.push(change(e));
    }
  }
  // the two sensitivity runs count other events: list their stretches over the failing limit; where one lies on a stretch listed above, name that one and repeat nothing.
  // A report from before the analyser kept those events (2026-11-29) says so instead of leaving a silent gap.
  const limit = r.params && typeof r.params.maxFlashes === 'number' ? r.params.maxFlashes : 3;
  function change(e) { return `    frame ${e.tick}, second ${sec(e.tick)}${tick(e.tick)}: ${e.sign > 0 ? 'brighter' : 'darker'}, ${e.runMaxOfThreshold.toFixed(2)}x the area threshold${e.marginal ? ' (marginal)' : ''}, ${(100 * e.pooledPx / px).toFixed(0)}% of the frame by then`; }
  const other = (name, count, lists, missing) => {
    if (!lists) { lines.push(`also over ${name} (${count}): ${missing}`); return; }
    let found = 0;
    for (const [kind, events] of lists) {
      const primary = stretches((kind === 'general' ? r.general : r.red).events, fps, gate);
      for (const s of stretches(events, fps, limit)) {
        const a = s.list[0].tick, b = s.list[s.list.length - 1].tick;
        const span = !anchor ? '' : a < off ? ', begins before the match' : `, tick about ${a - off} to ${b - off}`;
        const same = primary.findIndex((p) => p.list[0].tick <= b && p.list[p.list.length - 1].tick >= a);
        lines.push(`also over ${name} (${count}): ${kind} frames ${a}-${b}, second ${sec(a)}-${sec(b)} of the recording${span}; most in one second: ${s.most}${where(a)}${same < 0 ? '' : `; overlaps ${kind} stretch ${same + 1} above`}`);
        if (same < 0) for (const e of s.list) lines.push(change(e));
        found++;
      }
    }
    if (!found) lines.push(`also over ${name} (${count}): no stretch of it is in this report's lists (a worst-of report carries one reading's events: list the others)`);
  };
  if (c.lower > limit) other('with the area threshold 15% lower', c.lower, r.general.eventsLower ? [['general', r.general.eventsLower], ['red', r.red.eventsLower || []]] : null, `those events are not in the report${over ? '' : '; re-read these frames with --area-share to list them'}`);
  if (c.stricter !== null && c.stricter !== undefined && c.stricter > limit) other('with the longer memory', c.stricter, r.cross && r.cross.general && r.cross.general.events ? [['general', r.cross.general.events], ['red', (r.cross.red && r.cross.red.events) || []]] : null, `its worst second starts at frame ${c.stricterAtTick}, second ${sec(c.stricterAtTick)}${tick(c.stricterAtTick)}; its events are not in the report`);
  return lines;
}

/** The match ticks worth asking the game about (tools/flash/stretch_causes.gd): every stretch over the gate on the primary reading, and every stretch of a sensitivity run that is over the limit
 * (an older report without those events: the longer memory's worst second); joined where they overlap, in order. */
export function tickRanges(entry, anchor) {
  const r = entry.result, c = r.combined || {};
  const off = anchor.frame - anchor.tick;
  const gate = r.params && typeof r.params.gate === 'number' ? r.params.gate : 2.5;
  const limit = r.params && typeof r.params.maxFlashes === 'number' ? r.params.maxFlashes : 3;
  const found = [];
  for (const section of [r.general, r.red]) for (const s of stretches(section.events, r.fps, gate)) found.push([s.list[0].tick - off, s.list[s.list.length - 1].tick - off]);
  const add = (events) => { for (const s of stretches(events || [], r.fps, limit)) found.push([s.list[0].tick - off, s.list[s.list.length - 1].tick - off]); };
  if (typeof c.lower === 'number' && c.lower > limit) { add(r.general.eventsLower); add(r.red.eventsLower); }
  if (typeof c.stricter === 'number' && c.stricter > limit) {
    if (r.cross && r.cross.general && r.cross.general.events) { add(r.cross.general.events); add(r.cross.red && r.cross.red.events); }
    else if (Number.isFinite(c.stricterAtTick)) found.push([c.stricterAtTick - off, c.stricterAtTick - off + r.fps]);
  }
  const out = [];
  for (const [a, b] of found.filter(([, to]) => to >= 0).map(([a, to]) => [Math.max(0, a), to]).sort((x, y) => x[0] - y[0])) {
    const last = out[out.length - 1];
    if (last && a <= last[1]) last[1] = Math.max(last[1], b); else out.push([a, b]);
  }
  return out;
}

export function parseAnchor(text) {
  const m = /^(\d+):(\d+)$/.exec(String(text));
  return m ? { frame: Number(m[1]), tick: Number(m[2]) } : null;
}

function main(argv) {
  const opt = (n, d) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  const files = argv.filter((a, i) => !a.startsWith('--') && !['--anchor', '--max'].includes(argv[i - 1]));
  if (!files.length) { console.error('usage: node tools/flash/events.mjs <analysis.json> [more.json ...] [--anchor FRAME:TICK] [--max 40]'); return 2; }
  let anchor = null;
  if (argv.includes('--anchor')) {
    anchor = parseAnchor(opt('--anchor'));
    if (!anchor) { console.error('events: --anchor takes FRAME:TICK, two whole numbers'); return 2; }
  }
  const asRanges = argv.includes('--ranges');
  if (asRanges && !anchor) { console.error('events: --ranges gives match ticks, so it needs --anchor'); return 2; }
  for (const file of files) {
    let report;
    try { report = JSON.parse(readFileSync(file, 'utf8')); } catch (e) { console.error(`events: cannot read the analyser's report (${e.code || e.message})`); return 2; }
    if (!Array.isArray(report) || !report.length || !report[0].result) { console.error('events: not an analyser report'); return 2; }
    for (const entry of report) console.log(asRanges ? tickRanges(entry, anchor).map(([a, b]) => `${a}-${b}`).join(',') : describe(entry, { anchor, max: Number(opt('--max', 40)) }).join('\n'));
  }
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) process.exit(main(process.argv.slice(2)));
