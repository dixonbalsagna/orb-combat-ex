#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-21): the cost of crash-through (the meet and the walls) by piece. Scratch tree only, after hook-frame.mjs and chase_frame.gd.
// Adds columns k_*: microseconds a frame spent in each piece (with k_*_n the calls, and k_through, k_embed, k_bounce, k_glance, k_stop the meetings by outcome), and the staged
// volleys and separations of crash_volley.gd. Pieces nest (k_walls holds the sends' meetings, k_jugwalls the juggle's), so they are not to be added up.
//   node hook-crash.mjs <scratch tree>
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = process.argv[2];
const here = dirname(fileURLToPath(import.meta.url));
const read = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const write = (f, s) => writeFileSync(`${root}/${f}`, s);
const once = (s, anchor, to, f) => {
  if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
  return s.replace(anchor, () => to);
};

const COLS = [];
const col = (c) => { if (!COLS.includes(c)) COLS.push(c); };
// whole-call timer and call count around a `func` with a one-line header and a written return type
const wrap = (file, name, key, after = []) => {
  const s = read(file);
  const m = s.match(new RegExp(`^(static )?func ${name}\\((.*)\\) -> ([A-Za-z0-9_.\\[\\]]+):.*$`, 'm'));
  if (!m) throw new Error(`${file}:${name}: no one-line func header with a return type`);
  const [head, , args, ret] = m;
  const names = []; let depth = 0, cur = '';
  for (const c of args + ',') {
    if (c === '(' || c === '[' || c === '{') depth++;
    if (c === ')' || c === ']' || c === '}') depth--;
    if (c === ',' && depth === 0) { if (cur.trim()) names.push(cur.trim().split(/[:= ]/)[0]); cur = ''; } else cur += c;
  }
  const call = `${name}_chk_(${names.join(', ')})`;
  const count = `\tChaseT.add("${key}", chk_)\n\tChaseT.s["${key}_n"] = int(ChaseT.s.get("${key}_n", 0)) + 1`;
  const body = ret === 'void' ? [`\t${call}`, count, ...after] : [`\tvar chr_ = ${call}`, count, ...after, '\treturn chr_'];
  write(file, s.replace(head, () => [head, '\tvar chk_: int = Time.get_ticks_usec()', ...body, '', '', head.replace(`func ${name}(`, `func ${name}_chk_(`)].join('\n')));
  col(key); col(`${key}_n`);
};

// each swing asked with the walls on: how far the farthest kept body is from the pivot (units, the clear-angle search's cost), the angle asked and the cause (1 launch, 2 chase,
// 3 form, 4 brawl, 5 small, 0 other)
const sw = 'sim/core/swing.gd';
write(sw, once(read(sw), '\t\tvar clear: float = clearAngle(S, float(a.pivotX) if a.has("pivotX") else _pivotFree(S), absf(deg), way)', [
  '\t\tvar chp_: float = float(a.pivotX) if a.has("pivotX") else _pivotFree(S)',
  '\t\tvar chfar_: float = 0.0',
  '\t\tfor chf_ in _kept(S):',
  '\t\t\tchfar_ = maxf(chfar_, absf(SimWrap.sdx(chp_, chf_.x)))',
  '\t\tChaseT.s["k_apart"] = maxi(int(ChaseT.s.get("k_apart", 0)), int(chfar_))',
  '\t\tChaseT.s["k_deg"] = int(absf(deg))',
  '\t\tChaseT.s["k_cause"] = ["launch", "chase", "form", "brawl", "small"].find(cause) + 1',
  '\t\tvar clear: float = clearAngle(S, chp_, absf(deg), way)',
].join('\n'), sw));
for (const c of ['k_apart', 'k_deg', 'k_cause']) col(c);
// the sim
wrap('sim/core/meet.gd', 'meet', 'k_meet', ['\tChaseT.s["k_" + String(chr_.outcome)] = int(ChaseT.s.get("k_" + String(chr_.outcome), 0)) + 1']);
for (const o of ['k_through', 'k_embed', 'k_bounce', 'k_glance', 'k_stop']) col(o);
wrap('sim/core/swing.gd', 'clearAngle', 'k_clear');
wrap('sim/core/swing.gd', '_wouldTrap', 'k_trap');
wrap('sim/core/swing.gd', '_packOut', 'k_packout');
wrap('sim/director/walls.gd', 'tick', 'k_walls');
wrap('sim/core/fighter.gd', 'contactLine', 'k_contact');
wrap('sim/core/juggle.gd', '_walls', 'k_jugwalls');
wrap('sim/world/brunt.gd', '_checkMeet', 'k_flymeet');
wrap('sim/world/structures.gd', 'collapse', 'k_fall');
wrap('sim/world/structures.gd', '_heapRecord', 'k_heap');
// the presentation
for (const f of ['_on_building_hit', '_on_floor_hit', '_on_floors_fall', '_on_building_fall', '_on_collapse']) wrap('render/vfx/vfx_hub.gd', f, 'k_vfxbld');
wrap('render/vfx/vfx_hub.gd', 'consume', 'k_vfx');
wrap('render/core/planet_view.gd', 'consume', 'k_planev');
wrap('audio/audio_scene.gd', '_buildings', 'k_audbld');
col('k_volley_n');

copyFileSync(join(here, 'crash_volley.gd'), join(root, 'crash_volley.gd'));
const host = 'render/core/sim_host.gd';
write(host, once(read(host), '\trecorder.before_step(S, inputs)', '\trecorder.before_step(S, inputs)\n\tCrashVolley.step(S)', host));

let d = read('chase_frame.gd');
d = once(d, 'const KEYS: Array = [', `const KEYS: Array = [${COLS.map((c) => `"${c}", `).join('')}`, 'chase_frame.gd');
write('chase_frame.gd', d);
console.log(`hook-crash applied: ${COLS.length} columns`);
