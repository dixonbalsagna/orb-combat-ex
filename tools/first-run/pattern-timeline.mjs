// The Windows reading's key pattern as a timeline (Tools, 2026-12-21). tools/first-run/key-pattern.json is the pattern as DATA (ops over key names the driver may press); this expands it to
// "<tick> down|up <KeyCode>" lines for tools/first-run/pattern_probe.gd (the headless probe that tunes it), and is what the self-test checks against the driver's key table.
//   node tools/first-run/pattern-timeline.mjs [--pattern key-pattern.json] [--rounds 3] [--out timeline.txt]   (a pattern's "rounds" is how often its body repeats; --rounds overrides)
// Ops: {"say": text} (a progress line), {"hold": [keys], "frames": n} (down, wait n, up), {"tap": key} (down 2 frames, up), {"wait": n}, {"repeat": n, "ops": [...]}.
import { readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

export const CODES = { ENTER: 'Enter', ESC: 'Escape', SPACE: 'Space', LEFT: 'ArrowLeft', UP: 'ArrowUp', RIGHT: 'ArrowRight', DOWN: 'ArrowDown', A: 'KeyA', D: 'KeyD', S: 'KeyS', W: 'KeyW', J: 'KeyJ', K: 'KeyK', L: 'KeyL', E: 'KeyE', Q: 'KeyQ', I: 'KeyI', F9: 'F9' };

/** Every key name the pattern presses (for the driver's key-table check). */
export function keysUsed(ops, set = new Set()) {
  for (const o of ops) { if (o.hold) o.hold.forEach((k) => set.add(k)); if (o.tap) set.add(o.tap); if (o.ops) keysUsed(o.ops, set); }
  return set;
}
/** The pattern's ops with its repeats expanded (rounds: how often the body runs). */
export function expand(doc, rounds) {
  const out = [];
  const walk = (ops) => { for (const o of ops) { if (o.repeat) for (let i = 0; i < o.repeat; i++) walk(o.ops); else out.push(o); } };
  walk(doc.intro || []);
  for (let r = 0; r < (rounds ?? doc.rounds ?? 1); r++) walk(doc.body || []);
  return out;
}
/** [{ tick, down, code }] for the ops, from tick `start`; and the total ticks. */
export function timeline(ops, start = 0) {
  const ev = []; let t = start;
  for (const o of ops) {
    if (o.hold) { for (const k of o.hold) ev.push({ tick: t, down: true, code: CODES[k] }); t += o.frames; for (const k of o.hold) ev.push({ tick: t, down: false, code: CODES[k] }); }
    else if (o.tap) { ev.push({ tick: t, down: true, code: CODES[o.tap] }); t += 2; ev.push({ tick: t, down: false, code: CODES[o.tap] }); }
    else if (o.wait) t += o.wait;
  }
  return { events: ev, ticks: t };
}
if (process.argv[1] && resolve(process.argv[1]) === import.meta.filename) {
  const a = process.argv.slice(2), opt = (n, d) => { const i = a.indexOf(n); return i >= 0 ? a[i + 1] : d; };
  const doc = JSON.parse(readFileSync(resolve(opt('--pattern', join(import.meta.dirname, 'key-pattern.json'))), 'utf8'));
  const { events, ticks } = timeline(expand(doc, opt('--rounds') ? Number(opt('--rounds')) : undefined), 60);
  const text = events.map((e) => `${e.tick} ${e.down ? 'down' : 'up'} ${e.code}`).join('\n') + '\n';
  if (opt('--out')) writeFileSync(opt('--out'), text); else process.stdout.write(text);
  console.error(`pattern: ${events.length} key changes over ${ticks} ticks`);
}
