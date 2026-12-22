#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-21): the ground at a big crater and in flight (docs/perf/planet-ground-budget.md). Scratch tree only, after hook-frame.mjs,
// chase_frame.gd and hook-city.mjs (for --stage=city|open); not together with hook-crash.mjs or hook-strip.mjs.
// Adds columns k_*: microseconds a frame in each piece and k_*_n the calls (pieces nest: k_marks holds k_markone, k_visitb holds k_visit), the staged craters of
// crater_stage.gd, and --steadyfill (the ground's fill does the same work every frame).
//   node hook-ground.mjs <scratch tree>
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
// whole-call timer and call count around a `func` with a one-line header; `gives` for a func that returns a value without a written return type
const wrap = (file, name, key, gives = false) => {
  const s = read(file);
  const m = s.match(new RegExp(`^(static )?func ${name}\\((.*)\\)( -> ([A-Za-z0-9_.\\[\\]]+))?:.*$`, 'm'));
  if (!m) throw new Error(`${file}:${name}: no one-line func header`);
  const [head, , args, , ret] = m;
  const names = []; let depth = 0, cur = '';
  for (const c of args + ',') {
    if (c === '(' || c === '[' || c === '{') depth++;
    if (c === ')' || c === ']' || c === '}') depth--;
    if (c === ',' && depth === 0) { if (cur.trim()) names.push(cur.trim().split(/[:= ]/)[0]); cur = ''; } else cur += c;
  }
  const call = `${name}_ghw_(${names.join(', ')})`;
  const add = [`\tChaseT.add("${key}", ghw_)`, `\tChaseT.s["${key}_n"] = int(ChaseT.s.get("${key}_n", 0)) + 1`];
  const back = gives || (ret && ret !== 'void');
  const body = back ? [`\tvar ghr_ = ${call}`, ...add, '\treturn ghr_'] : [`\t${call}`, ...add];
  write(file, s.replace(head, () => [head, '\tvar ghw_: int = Time.get_ticks_usec()', ...body, '', '', head.replace(`func ${name}(`, `func ${name}_ghw_(`)].join('\n')));
  col(key); col(`${key}_n`);
};

wrap('sim/world/crater.gd', 'dig', 'k_dig', true);
wrap('sim/world/structures.gd', 'damageArea', 'k_dmg');
wrap('sim/core/field.gd', '_clearColumns', 'k_clear');
wrap('render/core/tile_field.gd', '_marks_ask', 'k_marks');
wrap('render/core/tile_field.gd', '_mark_ask', 'k_markone');
wrap('render/core/tile_field.gd', '_rebake_waits', 'k_waits');
wrap('render/core/ground_field.gd', 'update', 'k_gfield');
wrap('render/core/planet_view.gd', '_visit_budgeted', 'k_visitb');
wrap('render/core/planet_view.gd', '_visit', 'k_visit');
wrap('render/core/planet_view.gd', 'consume', 'k_planev');
wrap('render/core/tile_ground.gd', '_profile', 'k_profile');
wrap('render/vfx/vfx_hub.gd', 'consume', 'k_vfx');
for (const c of ['k_crater_r', 'k_crater_got', 'k_crater_down']) col(c);

copyFileSync(join(here, 'crater_stage.gd'), join(root, 'crater_stage.gd'));
const host = 'render/core/sim_host.gd';
write(host, once(read(host), '\trecorder.before_step(S, inputs)', '\trecorder.before_step(S, inputs)\n\tCraterStage.step(S)', host));

let d = read('chase_frame.gd');
d = once(d, 'const KEYS: Array = [', `const KEYS: Array = [${COLS.map((c) => `"${c}", `).join('')}`, 'chase_frame.gd');
d = once(d, '\t\telif a == "--lan":\n', '\t\telif a == "--steadyfill":\n\t\t\tRenderTileField.steady_fill = true\n\t\telif a == "--lan":\n', 'chase_frame.gd');
write('chase_frame.gd', d);
console.log(`hook-ground applied: ${COLS.length} columns`);
