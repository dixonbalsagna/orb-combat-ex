#!/usr/bin/env node
// SCRATCH HOOK 3 (Performance and Platform, 2026-12-12): a checkpoint before every top-level statement of UiHud._update_layers (HUDSLOW hud <stmt Lnnn>, printed when a stretch takes over 2 ms).
// Scratch tree only, after hook-stall2.mjs (it defines _pk and _pt).   node hook-stall3.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';
const p = process.argv[2] + '/ui/hud/ui_hud.gd';
const L = readFileSync(p, 'utf8').replace(/\r\n/g, '\n').split('\n');
const start = L.findIndex((l) => l.startsWith('func _update_layers() -> void:'));
if (start < 0) throw new Error('no _update_layers');
let end = start + 1;
while (end < L.length && (L[end] === '' || L[end].startsWith('\t'))) end++;
const out = L.slice(0, start + 1);
let prev = 0;
for (let i = start + 1; i < end; i++) {
  const l = L[i];
  const top = /^\t[^\t\s#\)\]\}]/.test(l) && !/^\t(else|elif)\b/.test(l);
  if (top) {
    if (prev) out.push(`\t_pk("stmt L${prev}")`);
    else out.push('\t_pt = Time.get_ticks_usec()');
    prev = i + 1;
  }
  out.push(l);
}
out.push(`\t_pk("stmt L${prev}")`);
// the 4 ms threshold of _pk would hide the small ones: the whole bisect uses it as is (the slow stretch is 10 to 25 ms)
writeFileSync(p, out.concat(L.slice(end)).join('\n'));
console.log(`hook-stall3: ${prev ? 'checkpoints before each top-level statement of _update_layers' : 'none'} (lines ${start + 1} to ${end})`);
