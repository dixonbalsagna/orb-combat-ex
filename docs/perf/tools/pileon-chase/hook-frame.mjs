#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-10; Pile-On chase). Applied only to a scratch tree (prepare.mjs --frame), never to the repo. It times the parts of a frame
// (SimHost.tick, main.frame, PaneWorld.render) into the static ChaseT, and lets the driver hand the two seats' inputs to the host (Engine meta "chase_pad").
//   node hook-frame.mjs <scratch tree>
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
writeFileSync(root + '/chase_t.gd', 'class_name ChaseT\nextends RefCounted\n## SCRATCH: microseconds by part since the driver last emptied it.\nstatic var s: Dictionary = {}\nstatic func add(k: String, t0: int) -> int:\n\tvar t: int = Time.get_ticks_usec()\n\ts[k] = int(s.get(k, 0)) + t - t0\n\treturn t\n');

edit('render/core/sim_host.gd', [
  ['\tvar t0: int = Time.get_ticks_usec()\n\trecorder.before_step(S, inputs)', '\tif Engine.has_meta("chase_pad"):\n\t\tvar cp = Engine.get_meta("chase_pad")\n\t\tfor k in range(2):\n\t\t\tif S.fighters[k].ai == null:\n\t\t\t\tinputs[k] = cp.intent(S, k, S.tick)\n\t\tvar until: int = Time.get_ticks_usec() + int(Engine.get_meta("chase_load", 0))\n\t\twhile Time.get_ticks_usec() < until:\n\t\t\tpass\n\tvar ct: int = Time.get_ticks_usec()\n\tvar t0: int = Time.get_ticks_usec()\n\trecorder.before_step(S, inputs)'],
  ['\tvar t1: int = Time.get_ticks_usec()\n\tcam.camStep(S, S.dt, vw, vh)', '\tct = ChaseT.add("t_sim", ct)\n\tvar t1: int = Time.get_ticks_usec()\n\tcam.camStep(S, S.dt, vw, vh)\n\tct = ChaseT.add("t_cam", ct)'],
  ['\tdrained.emit(S.out.fx, lines)\n\tvfx.consume(S, fx)', '\tct = ChaseT.add("t_consume", ct)\n\tdrained.emit(S.out.fx, lines)\n\tct = ChaseT.add("t_drained", ct)\n\tvfx.consume(S, fx)\n\tct = ChaseT.add("t_vfx", ct)'],
  ['\tif S.hordeOn:\n\t\t_horde_events()', '\tif S.hordeOn:\n\t\t_horde_events()\n\tct = ChaseT.add("t_rest", ct)'],
]);

edit('render/core/main.gd', [
  ['\thost.prefetch_step()', '\tvar cf: int = Time.get_ticks_usec()\n\tvar cw0: int = cf\n\thost.prefetch_step()'],
  ['\tvar n: int = host.advance(delta, vp.x, vp.y)', '\tcf = ChaseT.add("f_pre", cf)\n\tvar n: int = host.advance(delta, vp.x, vp.y)\n\tcf = ChaseT.add("f_advance", cf)\n\tChaseT.s["ticks"] = int(ChaseT.s.get("ticks", 0)) + n'],
  ['\trender_view(host.alpha())\n\tui_hud.advance(', '\tcf = ChaseT.add("f_sync", cf)\n\trender_view(host.alpha())\n\tcf = ChaseT.add("f_view", cf)\n\tui_hud.advance('],
  ['\thost.pending_cues.clear()\n\tvar t2: int = Time.get_ticks_usec()', '\thost.pending_cues.clear()\n\tcf = ChaseT.add("f_hud_audio", cf)\n\tChaseT.add("f_all", cw0)\n\tvar t2: int = Time.get_ticks_usec()'],
]);

edit('render/core/pane_world.gd', [
  ['\tvar S: SimState = host.S\n\tvar vp: Vector2 = get_viewport().get_visible_rect().size\n\tview_cam_x = cam_x\n\tcam_rig.frame(', '\tvar cp: int = Time.get_ticks_usec()\n\tvar S: SimState = host.S\n\tvar vp: Vector2 = get_viewport().get_visible_rect().size\n\tview_cam_x = cam_x\n\tcam_rig.frame('],
  ['\tif PlanetView.pane_sweep and not sweep_late:\n\t\t_sweep(host, S, cam_x, vp)\n', '\tcp = ChaseT.add("v_pre", cp)\n\tif PlanetView.pane_sweep and not sweep_late:\n\t\t_sweep(host, S, cam_x, vp)\n\tcp = ChaseT.add("v_sweep", cp)\n'],
  ['\tplanet.update(S, cam_x, host.impact.heat, host.impact.heat_changed)\n', '\tplanet.update(S, cam_x, host.impact.heat, host.impact.heat_changed)\n\tcp = ChaseT.add("v_planet", cp)\n'],
  ['\tif S.hordeOn:\n\t\t_horde_carry(', '\tcp = ChaseT.add("v_tiles", cp)\n\tif S.hordeOn:\n\t\t_horde_carry('],
  ['\tif SimHost.draw_others:\n\t\t_draw_others(host, a, cam_x, cam, vp)', '\tcp = ChaseT.add("v_fighters", cp)\n\tif SimHost.draw_others:\n\t\t_draw_others(host, a, cam_x, cam, vp)'],
  ['\tvfx_layer.update(host, a, cam_x, cam.z, vp.x)', '\tcp = ChaseT.add("v_cues", cp)\n\tvfx_layer.update(host, a, cam_x, cam.z, vp.x)\n\tcp = ChaseT.add("v_vfxlayer", cp)'],
  ['\tbeams.update(S, cam_x, cam.z, host)', '\tbeams.update(S, cam_x, cam.z, host)\n\tcp = ChaseT.add("v_beams", cp)'],
]);
const mark = (k) => '\tcg = ChaseT.add("' + k + '", cg)\n';
edit('render/core/tile_ground.gd', [
  ['func apply(host: SimHost, cam_x: float, vp: Vector2) -> void:\n\tvar S: SimState = host.S\n', 'func apply(host: SimHost, cam_x: float, vp: Vector2) -> void:\n\tvar cg: int = Time.get_ticks_usec()\n\tvar S: SimState = host.S\n'],
  ['\twater_mat.set_shader_parameter("crater_now", S.T)\n\t_water_marks(S, tk)\n', '\twater_mat.set_shader_parameter("crater_now", S.T)\n' + mark('g_params') + '\t_water_marks(S, tk)\n' + mark('g_water')],
  ['\tpane.planet._tile_foot_slice(S, _pv)\n', '\tpane.planet._tile_foot_slice(S, _pv)\n' + mark('g_foot')],
  ['\t_bowls(S)\n', mark('g_scar') + '\t_bowls(S)\n'],
  ['\tmat.set_shader_parameter("cb_now", _clock)', mark('g_bowls') + '\tmat.set_shader_parameter("cb_now", _clock)'],
  ['\t\t_copy_ground(pane.planet._terrain_mat)\n\t\t_copy_to(water_mat, pane.planet._water_mat)\n', '\t\tvar cy_: int = Time.get_ticks_usec()\n\t\t_copy_ground(pane.planet._terrain_mat)\n\t\t_copy_to(water_mat, pane.planet._water_mat)\n\t\tChaseT.add("g_copy", cy_)\n'],
  ['\t_prof_wait -= 1\n', mark('g_select') + '\t_prof_wait -= 1\n'],
  ['\t_cull_chunks(cam_x, cam_h, reff)\n', mark('g_profile') + '\t_cull_chunks(cam_x, cam_h, reff)\n' + mark('g_cull')],
  ['\t\t_look_ahead(S, tk)\n', '\t\t_look_ahead(S, tk)\n\t' + mark('g_ahead')],
  ['\t\tfield.fill(_fill_slice())\n', mark('g_keepoff').replace('\t', '\t\t') + '\t\tfield.fill(_fill_slice())\n\t' + mark('g_fill')],
]);

edit('render/core/tile_field.gd', [
  ['\tif field_world:\n\t\t_marks_ask()\n', '\tChaseT.s["g_budget"] = budget_us\n\tChaseT.s["g_urgent"] = int(_frame < _urgent_until and frame_room)\n\tif field_world:\n\t\t_marks_ask()\n'],
]);

edit('render/core/main.gd', [
  ['func _on_drained(events: Array, lines: Array) -> void:\n', 'func _on_drained(events: Array, lines: Array) -> void:\n\tvar cd: int = Time.get_ticks_usec()\n'],
  ['\tfor e in events:\n\t\tif String(e.type) == "arena_turn":', '\tcd = ChaseT.add("d_rig", cd)\n\tfor e in events:\n\t\tif String(e.type) == "arena_turn":'],
  ['\tRenderAnim.consume(host.S, events)\n', '\tcd = ChaseT.add("d_planet", cd)\n\tRenderAnim.consume(host.S, events)\n\tcd = ChaseT.add("d_anim", cd)\n'],
  ['\t_haptics_from_events(events)\n', '\tcd = ChaseT.add("d_hud", cd)\n\t_haptics_from_events(events)\n'],
  ['\tUiSimBridge.feed(ui_hud, lines)\n', '\tUiSimBridge.feed(ui_hud, lines)\n\tcd = ChaseT.add("d_rest", cd)\n'],
]);

// particles.update is the last of the pane's work: timed by a wrapper line after it
const pw = root + '/render/core/pane_world.gd';
let s = readFileSync(pw, 'utf8');
const m = s.match(/\n\tparticles\.update\(host\.fxv, host\.impact, cam_x[^\n]*\n/);
if (!m) throw new Error('particles.update not found');
s = s.replace(m[0], () => m[0] + '\tcp = ChaseT.add("v_particles", cp)\n');
writeFileSync(pw, s);
console.log('hooked');
