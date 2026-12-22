#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-21): the partner strip in a Pile-On (docs/perf/partner-strip-scene.md). Scratch tree only, after hook-frame.mjs and
// chase_frame.gd; not together with hook-crash.mjs (both move the partner). Columns: k_open (the strip is up), k_inset and k_inset_n (its drawing).
// Camera's lines, as Camera corrected them: _pi_tick returns just after `var P` in every arm (chase_strip.gd calls _pi_open); "live" changes the strip's `still` alone.
//   node hook-strip.mjs <scratch tree>
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = process.argv[2];
const here = dirname(fileURLToPath(import.meta.url));
const edit = (f, pairs) => {
  let s = readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
  for (const [anchor, to] of pairs) {
    if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
    s = s.replace(anchor, () => to);
  }
  writeFileSync(`${root}/${f}`, s);
};

for (const f of ['chase_strip.gd', 'crash_volley.gd']) copyFileSync(join(here, f), join(root, f));
edit('render/camera/split_rig.gd', [
  ['\tvar P = S.fighters[p]\n\t# the running inset', '\tvar P = S.fighters[p]\n\tif ChaseStrip.arm != "":\n\t\tChaseStrip.tick(self, S, P, p)\n\t\treturn\n\t# the running inset'],
  ['still = still or flash_reduced ', 'still = still or (flash_reduced and ChaseStrip.arm != "live") '],
]);
const draw = 'inset.render(host, a, float(iv["cam_x"]), Vector3(0.0, float(iv["cam_y"]), float(iv["cam_z"])), iv.get("jitter", Vector2.ZERO), float(iv.get("pitch", pitch)))';
edit('render/core/main.gd', [
  [`\t\t\t\t${draw}\n`, `\t\t\t\tvar chi_: int = Time.get_ticks_usec()\n\t\t\t\t${draw}\n\t\t\t\tChaseT.add("k_inset", chi_)\n\t\t\t\tChaseT.s["k_inset_n"] = int(ChaseT.s.get("k_inset_n", 0)) + 1\n`],
  ['\t\tif inset != null and compositor.has_method("inset_view"):\n', '\t\tChaseT.s["k_open"] = 0 if split_frame.panel.is_empty() else 1\n\t\tif inset != null and compositor.has_method("inset_view"):\n'],
]);
edit('render/core/sim_host.gd', [['\trecorder.before_step(S, inputs)', '\trecorder.before_step(S, inputs)\n\tCrashVolley.step(S)']]);
edit('chase_frame.gd', [
  ['const KEYS: Array = [', 'const KEYS: Array = ["k_open", "k_inset", "k_inset_n", "k_camx", "k_camy", "k_camz", "k_blocked", '],
  ['\t\telif a == "--lan":\n', '\t\telif a.begins_with("--strip="):\n\t\t\tChaseStrip.arm = a.substr(8)\n\t\telif a == "--lan":\n'],
  ['\t\tChaseT.s = {}\n\t\t_last', '\t\tChaseStrip.setup(_main)\n\t\tChaseT.s = {}\n\t\t_last'],
  ['\tif _stage == 3:\n\t\tvar now', '\tif _stage == 3:\n\t\tif ChaseStrip.arm != "":\n\t\t\tChaseStrip.frame(_main)\n\t\tvar now'],
]);
console.log('hook-strip applied');
