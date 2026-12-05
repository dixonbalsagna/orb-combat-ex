// SCRATCH (Rendering, 2026-12-03): targeted timers, after hook-rt.mjs (PaneWorld.pv / pv_add). Each spec: <file>|<func start>|<label>|<line regex>.
// Every line in that function whose text (after its tabs) matches the regex is timed: a plain statement alone, a block header (for/while/if ending in ':') with its whole
// block (an if with its elif/else chain). The label "n.<label>" counts the line's runs instead (1 us a run). Scratch only.
import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const specs = process.argv.slice(3);
let uid = 0;
const indentOf = (l) => l.length - l.replace(/^\t+/, '').length;
for (const sp of specs) {
  const [file, fn, label, rx] = sp.split('|');
  const path = `${root}/${file}`;
  const L = readFileSync(path, 'utf8').replace(/\r\n/g, '\n').split('\n');
  const i0 = L.findIndex((l) => l.startsWith(fn));
  if (i0 < 0) throw new Error(`anchor: ${fn} in ${file}`);
  let i1 = L.findIndex((l, i) => i > i0 && (l.startsWith('func ') || l.startsWith('static func ') || l.startsWith('## ')));
  if (i1 < 0) i1 = L.length;
  const re = new RegExp(rx);
  const out = L.slice(0, i0);
  let n = 0;
  const body = L.slice(i0, i1);
  // collect insertions: [start index, end index (exclusive)] within body
  const marks = [];
  for (let i = 1; i < body.length; i++) {
    const l = body[i], st = l.replace(/^\t+/, '');
    if (!st || st.startsWith('#') || /^(elif |else)/.test(st) || !re.test(st)) continue;
    let end = i + 1;
    if (/:\s*(#.*)?$/.test(st) && /^(for |while |if )/.test(st)) {
      const ind = indentOf(l);
      while (end < body.length && (body[end].trim() === '' || indentOf(body[end]) > ind || (indentOf(body[end]) === ind && /^(elif |else)/.test(body[end].replace(/^\t+/, ''))))) end++;
      while (end > i + 1 && body[end - 1].trim() === '') end--;
    } else {
      let depth = 0;
      for (let k = i; k < body.length; k++) { const s = body[k]; depth += (s.match(/[([{]/g) || []).length - (s.match(/[)\]}]/g) || []).length; end = k + 1; if (depth <= 0) break; }
    }
    marks.push([i, end]);
    n++;
  }
  // apply from the bottom up
  const b2 = [...body];
  for (const [s, e] of marks.reverse()) {
    const ind = body[s].slice(0, indentOf(body[s]));
    if (label.startsWith('n.')) {
      b2.splice(s, 0, `${ind}PaneWorld.pv["${label}"] = float(PaneWorld.pv.get("${label}", 0.0)) + 0.001`);
    } else {
      const v = `_r${++uid}`;
      b2.splice(e, 0, `${ind}PaneWorld.pv_add("${label}", ${v})`);
      b2.splice(s, 0, `${ind}var ${v}: int = Time.get_ticks_usec()`);
    }
  }
  out.push(...b2, ...L.slice(i1));
  writeFileSync(path, out.join('\n'));
  console.log(`${label}: ${n} lines in ${file} ${fn}`);
}
