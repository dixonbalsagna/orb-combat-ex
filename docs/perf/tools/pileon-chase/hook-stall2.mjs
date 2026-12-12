#!/usr/bin/env node
// SCRATCH HOOK 2 (Performance and Platform, 2026-12-12): time checkpoints inside UiHud._advance and UiEventHub.advance, printing HUDSLOW <label> when a stretch took over 4 ms.
// Only for a scratch tree, never the repo. Reads only. Run after hook-stall.mjs.   node hook-stall2.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const edit = (file, pairs) => {
  const p = root + '/' + file;
  let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
  for (const [a, b] of pairs) {
    if (s.split(a).length !== 2) throw new Error(`${file}: anchor not found once: ${a.slice(0, 70)}`);
    s = s.replace(a, () => b);
  }
  writeFileSync(p, s);
};
const PK = (who) => `\nvar _pt: int = 0\nfunc _pk(label: String) -> void:\n\tvar n: int = Time.get_ticks_usec()\n\tif _pt != 0 and n - _pt > 4000:\n\t\tprint("HUDSLOW ${who} %s us=%d frame=%d" % [label, n - _pt, Engine.get_process_frames()])\n\t_pt = n\n`;
edit('ui/hud/ui_hud.gd', [
  ['func _advance(dt: float) -> void:\n\t_sync_lane_colors()\n', 'func _advance(dt: float) -> void:\n\t_pt = Time.get_ticks_usec()\n\t_sync_lane_colors()\n\t_pk("sync_lane_colors")\n'],
  ['\t_report_step(dt)\n', '\t_pk("pre_report")\n\t_report_step(dt)\n\t_pk("report_step")\n'],
  ['\t_lan_step()\n', '\t_pk("pre_lan")\n\t_lan_step()\n\t_pk("lan_step")\n'],
  ['\t_step_swap(dt)\n', '\t_step_swap(dt)\n\t_pk("step_swap")\n'],
  ['\thub.banner_covered = _banner_covered()\n\thub.advance(dt)\n', '\thub.banner_covered = _banner_covered()\n\t_pk("banner_covered")\n\thub.advance(dt)\n\t_pk("hub_advance")\n'],
  ['\t_update_layers()\n\n\n## Which fighter is on the left', '\t_pk("lettering")\n\t_update_layers()\n\t_pk("update_layers")\n\n\n## Which fighter is on the left'],
]);
let hud = readFileSync(root + '/ui/hud/ui_hud.gd', 'utf8'); writeFileSync(root + '/ui/hud/ui_hud.gd', hud.replace(/\r\n/g, '\n') + PK('hud'));
edit('ui/core/ui_event_hub.gd', [
  ['func advance(dt: float) -> void:\n\tframe_n += 1\n', 'func advance(dt: float) -> void:\n\t_pt = Time.get_ticks_usec()\n\tframe_n += 1\n'],
  ['\t_step_struggle(sdt)\n', '\t_pk("pre_struggle")\n\t_step_struggle(sdt)\n\t_pk("step_struggle")\n'],
  ['\tsounds.advance(sdt)\n', '\t_pk("tug_alert")\n\tsounds.advance(sdt)\n\t_pk("sounds_advance")\n'],
  ['\tcinematic_left = maxf(0.0, cinematic_left - dt)\n', '\t_pk("models")\n\tcinematic_left = maxf(0.0, cinematic_left - dt)\n'],
  ['\t_age_cards(dt)\n', '\t_pk("banner")\n\t_age_cards(dt)\n\t_pk("age_cards")\n'],
  ['\t_age_barks(dt)\n', '\t_age_barks(dt)\n\t_pk("age_barks")\n'],
  ['\t_schedule_cards(dt)\n', '\t_schedule_cards(dt)\n\t_pk("schedule_cards")\n'],
]);
let hub = readFileSync(root + '/ui/core/ui_event_hub.gd', 'utf8'); writeFileSync(root + '/ui/core/ui_event_hub.gd', hub.replace(/\r\n/g, '\n') + PK('hub'));
console.log('hook-stall2 applied');
