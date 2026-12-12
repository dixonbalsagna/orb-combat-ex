#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-12): counts of the ground's and HUD's WORK a frame, beside hook-frame.mjs's times, so two screen sizes can be compared by work done.
// Scratch tree only, after hook-frame.mjs (ChaseT). Counts: tiles drawn (both panes), profile reads, tiles stored, tiles baked again, line-mark reads, shadow ground reads.
//   node hook-count.mjs <scratch tree>
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const add = (file, anchor, key, by = '1', required = true) => {
  const p = root + '/' + file;
  if (!required && !existsSync(p)) { console.log(`hook-count: ${key} not counted in this tree`); return; }
  let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
  if (s.split(anchor).length !== 2) {
    if (!required) { console.log(`hook-count: ${key} not counted in this tree`); return; }
    throw new Error(`${file}: anchor not found once: ${JSON.stringify(anchor)}`);
  }
  const tabs = anchor.match(/^\t*/)[0];
  s = s.replace(anchor, () => `${anchor}${tabs}ChaseT.s["${key}"] = int(ChaseT.s.get("${key}", 0)) + ${by}\n`);
  writeFileSync(p, s);
};
add('render/core/tile_ground.gd', '\tmm.visible_instance_count = _drawn\n', 'n_tiles', '_drawn');
add('render/core/tile_ground.gd', '\tline_reads += 1\n', 'n_prof', '1', false);   // not in builds before c404cde05
add('render/core/tile_field.gd', '\tversion += 1\n', 'n_stored');
add('render/core/tile_field.gd', '\t\trebakes += 1\n', 'n_rebake');
add('render/core/line_marks.gd', '\t\treads += 1\n', 'n_marks', '1', false);
add('render/core/pane_world.gd', '\tshadow_reads += 1\n', 'n_shadow', '1', false);
console.log('hook-count applied');
