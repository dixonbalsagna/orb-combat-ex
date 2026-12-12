#!/usr/bin/env node
// SCRATCH HOOK 4 (Performance and Platform, 2026-12-12): inside the edge-pointer block of UiHud._update_layers, a checkpoint before every statement one level in, labelled with the
// statement's own text. Scratch tree only, after hook-stall3.mjs.   node hook-stall4.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';
const p = process.argv[2] + '/ui/hud/ui_hud.gd';
const L = readFileSync(p, 'utf8').replace(/\r\n/g, '\n').split('\n');
const s = L.findIndex((l) => l.startsWith('\tif not _split.is_empty() and anchor_fn.is_valid() and _lb < 0.5:'));
if (s < 0) throw new Error('block not found');
let e = s + 1;
while (e < L.length && !/^\t[^\t]/.test(L[e])) e++;
const out = L.slice(0, s + 1);
let prev = '';
for (let i = s + 1; i < e; i++) {
  const l = L[i];
  if (/^\t\t[^\t\s#\)\]\}]/.test(l) && !/^\t\t(else|elif)\b/.test(l)) {
    out.push(prev ? `\t\t_pk("${prev}")` : '\t\t_pt = Time.get_ticks_usec()');
    prev = 'sub ' + l.trim().slice(0, 48).replace(/["\\%]/g, '').replace(/\s+/g, '_');
  }
  out.push(l);
}
out.push(`\t\t_pk("${prev}")`);
writeFileSync(p, out.concat(L.slice(e)).join('\n'));
console.log(`hook-stall4: checkpoints in the block, lines ${s + 1} to ${e}`);
