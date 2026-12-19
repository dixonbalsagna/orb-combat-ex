#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-18): the half-second slow frames of a two-player Pile-On. Scratch tree only, after hook-frame.mjs.
// Times each call of the things the sim does on a half-second or once-a-second schedule, and of World's sight read; a call of 1 ms or more is written to <out>.notes.txt with the frame it
// fell in (chase_frame's row) and the match tick. `_showSample` is written every time, so its count and the seats in are known.
//   node hook-spike.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';

const root = process.argv[2];
const read = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const write = (f, s) => writeFileSync(`${root}/${f}`, s);
const once = (s, anchor, to, f) => {
  if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
  return s.replace(anchor, () => to);
};

write('chase_t.gd', read('chase_t.gd') + [
  'static var notes: Array = []',
  'static var cur_n: int = 0',
  'static func spike(label: String, t0: int, min_us: int, extra: String = "") -> void:',
  '\tvar d: int = Time.get_ticks_usec() - t0',
  '\tif d >= min_us:',
  '\t\tnotes.append("f%d %s %d us %s" % [cur_n, label, d, extra])',
  '',
].join('\n'));

// whole-call timers; the wrapper keeps the function's own signature (static funcs only). These change no sim state of their own.
const wrap = (file, name, min) => {
  const s = read(file);
  const m = s.match(new RegExp(`^static func ${name}\\((.*)\\)( -> ([A-Za-z0-9_.\\[\\]]+))?:.*$`, 'm'));
  if (!m) throw new Error(`${file}:${name}: no one-line static func header`);
  const [head, args, , ret] = m;
  const names = []; let depth = 0, cur = '';
  for (const c of args + ',') {
    if (c === '(' || c === '[' || c === '{') depth++;
    if (c === ')' || c === ']' || c === '}') depth--;
    if (c === ',' && depth === 0) { if (cur.trim()) names.push(cur.trim().split(/[:= ]/)[0]); cur = ''; } else cur += c;
  }
  const call = `${name}_chw_(${names.join(', ')})`;
  const tick = names.includes('S') ? '"tick %d" % S.tick' : '""';
  const note = `\tChaseT.spike("${name}", chw_, ${min}, ${tick})`;
  const body = ret === 'void' || !ret ? [`\t${call}`, note] : [`\tvar chr_ = ${call}`, note, '\treturn chr_'];
  write(file, s.replace(head, () => [head, '\tvar chw_: int = Time.get_ticks_usec()', ...body, '', '', head.replace(`func ${name}(`, `func ${name}_chw_(`)].join('\n')));
};
wrap('sim/director/swing.gd', '_showSample', 0);
wrap('sim/director/swing.gd', 'reach', 1000);
wrap('sim/director/swing.gd', 'showsAfter', 1000);
wrap('sim/director/swing.gd', '_brawlTick', 1000);
wrap('sim/world/collateral.gd', 'wakeFar', 1000);

let d = read('chase_frame.gd');
d = once(d, '\t\tvar S = _main.host.S\n', '\t\tvar S = _main.host.S\n\t\tChaseT.cur_n = _n\n', 'chase_frame.gd');
d = once(d, '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', [
  '\t\t\tvar chn_ := FileAccess.open(_out + ".notes.txt", FileAccess.WRITE)',
  '\t\t\tchn_.store_string("\\n".join(ChaseT.notes) + "\\n")',
  '\t\t\tchn_.close()',
  '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size',
  '',
].join('\n'), 'chase_frame.gd');
write('chase_frame.gd', d);
console.log('hook-spike applied');
