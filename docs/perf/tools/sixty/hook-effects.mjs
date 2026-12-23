#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-22; the 60 plan's first step). On a scratch tree only, AFTER pileon-chase/hook-frame.mjs (ChaseT). It splits the effects step
// (SimHost.tick after the sim) by consumer, counts the fighter bodies posed and those posed that no picture shows, and holds the ground fill at its floor.
//   node hook-effects.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const edit = (file, pairs) => {
  const p = root + '/' + file;
  let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
  for (const [a, b] of pairs) {
    if (s.split(a).length !== 2) throw new Error(`${file}: anchor not found once: ${JSON.stringify(a.slice(0, 80))}`);
    s = s.replace(a, () => b);
  }
  writeFileSync(p, s);
};
const add = (k, v = 'cx') => `\t${v} = ChaseT.add("${k}", ${v})\n`;

edit('render/core/sim_host.gd', [
  ['\tct = ChaseT.add("t_cam", ct)\n', '\tct = ChaseT.add("t_cam", ct)\n\tvar cx: int = ct\n'],
  ['\tvar fx: Array = _roof_depth', add('x_feed') + '\tvar fx: Array = _roof_depth'],
  ['\tfxv.consume(S, _clash_sparks(S, vfx.reference_events(_without_fall_debris(S, fx) if vfx.enabled and vfx.destruction_enabled else fx)))\n',
    '\tvar kept: Array = _clash_sparks(S, vfx.reference_events(_without_fall_debris(S, fx) if vfx.enabled and vfx.destruction_enabled else fx))\n' + add('x_filter') + '\tfxv.consume(S, kept)\n' + add('x_fxv')],
  ['\tpending_cues.append_array(audio_cues.consume(S, S.out.fx))\n', add('x_impact') + '\tpending_cues.append_array(audio_cues.consume(S, S.out.fx))\n'],
  ['\tct = ChaseT.add("t_consume", ct)\n', add('x_audio') + '\tct = ChaseT.add("t_consume", ct)\n'],
  ['\tct = ChaseT.add("t_vfx", ct)\n', '\tct = ChaseT.add("t_vfx", ct)\n\tcx = ct\n'],
  ['\tflashes_due.emit(S.out.fx)\n\t_ask_beams()\n\t_ask_hits()\n', '\tflashes_due.emit(S.out.fx)\n' + add('x_flash_owners') + '\t_ask_beams()\n\t_ask_hits()\n' + add('x_flash_asks')],
  ['\tif S.hordeOn:\n\t\t_horde_events()\n', '\tif S.hordeOn:\n\t\t_horde_events()\n' + add('x_horde')],
  ['\tfx_usec = Time.get_ticks_usec() - t1\n', add('x_hub') + '\tfx_usec = Time.get_ticks_usec() - t1\n'],
  ['\t_ocur = _ocapture()\n\tticked.emit(ticks)\n', '\t_ocur = _ocapture()\n' + add('x_capture') + '\tticked.emit(ticks)\n' + add('x_ticked')],
]);

// The bodies. A body is "posed" when its view is updated (the pose is solved there, once a frame) and "shown" when its box meets the picture (half its height allowed each side).
edit('render/core/pane_world.gd', [
  ['\t\tv.update(S, S.fighters[i], pose, vx, cam.z)\n',
    '\t\tvar bu: int = Time.get_ticks_usec()\n\t\tvar bs: int = RenderAnim.solve_usec\n\t\tv.update(S, S.fighters[i], pose, vx, cam.z)\n\t\tbu = Time.get_ticks_usec() - bu\n\t\tbs = RenderAnim.solve_usec - bs\n\t\tvar shown: bool = false\n\t\tif v.visible and not cam_rig.is_position_behind(v.position):\n\t\t\tvar lo: Vector2 = cam_rig.unproject_position(v.position)\n\t\t\tvar hi: Vector2 = cam_rig.unproject_position(v.position + Vector3(0.0, FighterView.HEIGHT, 0.0))\n\t\t\tvar half: float = maxf(absf(lo.y - hi.y) * 0.5, 4.0)\n\t\t\tshown = Rect2(Vector2.ZERO, vp).intersects(Rect2(minf(lo.x, hi.x) - half, minf(lo.y, hi.y) - half, absf(lo.x - hi.x) + half * 2.0, absf(lo.y - hi.y) + half * 2.0))\n\t\tChaseT.s["up_%d" % i] = 1\n\t\tif shown:\n\t\t\tChaseT.s["on_%d" % i] = 1\n\t\tChaseT.s["u_on" if shown else "u_off"] = int(ChaseT.s.get("u_on" if shown else "u_off", 0)) + bu\n\t\tChaseT.s["s_on" if shown else "s_off"] = int(ChaseT.s.get("s_on" if shown else "s_off", 0)) + bs\n'],
  ['\tvar cp: int = Time.get_ticks_usec()\n', '\tChaseT.s["n_panes"] = int(ChaseT.s.get("n_panes", 0)) + 1\n\tvar cp: int = Time.get_ticks_usec()\n'],
]);

// The ground fill held at its floor, so frames are comparable (it otherwise takes half of whatever a frame leaves under 16.7 ms).
edit('render/core/tile_ground.gd', [
  ['\treturn clampi(RenderLook.TILE_FILL_US + int(RenderLook.TILE_FILL_ROOM * (float(RenderLook.TILE_FILL_TARGET_US) - _fill_dt)), RenderLook.TILE_FILL_US, RenderLook.TILE_FILL_MAX_US)\n',
    '\tfield.frame_room = false\n\treturn RenderLook.TILE_FILL_US\n'],
]);

// The driver writes the new columns, and the count of bodies posed and posed but shown in no picture.
edit('chase_frame.gd', [
  ['"n_marks", "n_shadow"]', '"n_marks", "n_shadow", "x_feed", "x_filter", "x_fxv", "x_impact", "x_audio", "x_flash_owners", "x_flash_asks", "x_horde", "x_hub", "x_capture", "x_ticked", "n_panes", "u_on", "u_off", "s_on", "s_off", "b_posed", "b_unseen", "b_all"]'],
  ['\t\tfor k in KEYS:\n\t\t\trow.append', '\t\tvar posed: int = 0\n\t\tvar unseen: int = 0\n\t\tfor bi in range(S.fighters.size()):\n\t\t\tif ChaseT.s.has("up_%d" % bi):\n\t\t\t\tposed += 1\n\t\t\t\tif not ChaseT.s.has("on_%d" % bi):\n\t\t\t\t\tunseen += 1\n\t\tChaseT.s["b_posed"] = posed\n\t\tChaseT.s["b_unseen"] = unseen\n\t\tChaseT.s["b_all"] = S.fighters.size()\n\t\tfor k in KEYS:\n\t\t\trow.append'],
]);
// --net-seat=0: the picture framed as one PC of a LAN pair frames it, its own player alone (no network is opened).
edit('chase_frame.gd', [
  ['var _out: String = ""\n', 'var _out: String = ""\nvar _net_seat: int = -1\n'],
  ['\t\telif a == "--lan":\n', '\t\telif a.begins_with("--net-seat="):\n\t\t\t_net_seat = int(a.substr(11))\n\t\telif a == "--lan":\n'],
  ['\t\tChaseT.s = {}\n\t\tRenderingServer', '\t\tif _net_seat >= 0:\n\t\t\t_main.split_rig.net_seat = _net_seat\n\t\t\tprint("chase_frame: framing seat %d alone" % _net_seat)\n\t\tChaseT.s = {}\n\t\tRenderingServer'],
]);
console.log('hook-effects applied');
