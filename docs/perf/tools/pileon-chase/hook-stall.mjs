#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-12; the 60 to 130 ms stalls of brawl-1p). Applied after hook-frame.mjs, only to a scratch tree (prepare.mjs --stall), never to the repo.
// Splits the HUD-and-audio end of main.gd's frame three ways and prints to stdout (the run's log): a STALLCUE line when a cue's play renders a sound (render_ms grew) or takes over 3 ms,
// a STALLFRAME line when the end of the frame takes over 20 ms (HUD advance, captions, audio plays, and the cues of that frame), and NOTREADY lines (sounds the bank has not rendered, and
// whether the warm plan lists them) at fixed frames. Reads only; writes nothing in the game's data.
//   node hook-stall.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';
const p = process.argv[2] + '/render/core/main.gd';
let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const once = (a) => { if (s.split(a).length !== 2) throw new Error('anchor not found once: ' + a.slice(0, 80)); };

const A = '\tui_hud.advance(0.0 if host.paused else delta)\n';
once(A);
s = s.replace(A, () => '\tvar _hs: int = Time.get_ticks_usec()\n' + A + '\tvar _s1: int = Time.get_ticks_usec()\n');

const lines = s.split('\n');
const i = lines.findIndex((l) => l.startsWith('\tui_hud.sound_captions(host.pending_cues, host.S)'));
if (i < 0) throw new Error('sound_captions line not found');
lines.splice(i + 1, 0, '\tvar _s2: int = Time.get_ticks_usec()');
s = lines.join('\n');

const B = '\tfor c in host.pending_cues:\n\t\taudio.play(c, view_cam_x, cam_rig.zoom)\n\thost.pending_cues.clear()\n';
once(B);
const C = `\tvar _bk = audio.bank
\tvar _cl: String = ""
\tvar _tk: int = host.S.tick
\tfor c in host.pending_cues:
\t\tvar _r0: int = Time.get_ticks_usec()
\t\tvar _n0: int = _bk.render_ms.size()
\t\tvar _rdy: bool = _bk.is_ready(c.sound, c.variant)
\t\taudio.play(c, view_cam_x, cam_rig.zoom)
\t\tvar _d: int = Time.get_ticks_usec() - _r0
\t\t_cl += " %s#%d:%s:%dus" % [c.sound, c.variant, "ready" if _rdy else "NOTREADY", _d]
\t\tif _bk.render_ms.size() != _n0 or _d > 3000:
\t\t\tvar _key: String = String(_bk.render_ms.keys().back()) if _bk.render_ms.size() != _n0 else ""
\t\t\tprint("STALLCUE tick=%d cue=%s#%d ready_before=%s play_us=%d new_render=%s render_ms=%s warming=%s queue=%d skipped=%d" % [_tk, c.sound, c.variant, str(_rdy), _d, _key, str(_bk.render_ms.get(_key, 0.0)), str(_bk.warming), _bk._wq.size(), _bk.skipped])
\thost.pending_cues.clear()
\tvar _hud_us: int = Time.get_ticks_usec() - _hs
\tif _hud_us > 20000:
\t\tprint("STALLFRAME tick=%d total_us=%d advance_us=%d captions_us=%d plays_us=%d warming=%s queue=%d cues=%s" % [_tk, _hud_us, _s1 - _hs, _s2 - _s1, Time.get_ticks_usec() - _s2, str(_bk.warming), _bk._wq.size(), _cl])
\tvar _sf: int = int(Engine.get_meta("stall_frames", 0)) + 1
\tEngine.set_meta("stall_frames", _sf)
\tif _sf in [120, 1200, 3600, 7200, 10700]:
\t\tvar _plan: Array = _bk.warm_plan(true)
\t\tvar _nr: Array = []
\t\tvar _nr_off: Array = []
\t\tfor id in _plan:
\t\t\tvar _nv: int = _bk.variants(id)
\t\t\tvar _miss: int = 0
\t\t\tfor v in range(_nv):
\t\t\t\tif not _bk.is_ready(id, v):
\t\t\t\t\t_miss += 1
\t\t\tif _miss > 0:
\t\t\t\t_nr.append("%s(%d/%d)" % [id, _miss, _nv])
\t\tvar _all: Array = _bk.ids()
\t\tfor id in _all:
\t\t\tif not _plan.has(id):
\t\t\t\t_nr_off.append(id)
\t\tprint("NOTREADY frame=%d tick=%d plan_ids=%d with_missing_variants=%d warming=%s queue=%d rendered=%d skipped=%d ids_not_in_plan=%s missing=%s" % [_sf, _tk, _plan.size(), _nr.size(), str(_bk.warming), _bk._wq.size(), _bk._cache.size(), _bk.skipped, str(_nr_off), ", ".join(_nr)])
`;
s = s.replace(B, () => C);
writeFileSync(p, s);
console.log('hook-stall applied');
