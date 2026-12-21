#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-20): a stage-6 beam in a Pile-On crowd (Encounter's np-c-beams, rulings-2026-12-20 section 5). Scratch tree only, after
// hook-frame.mjs and hook-city.mjs, with np-c-beams.patch applied.
//  - data/fight/horde.json: beams.enabled on (the grant patch's block; worthPerStage 2), and the juggle with --juggle
//  - the sim step (scratch copy only) fires DirBeamSpace.fire from player one at the nearest pack body when the driver asks, so the step's events reach the effects
//  - chase_frame.gd: `--beam-every=240 --beam-stage=6`; columns beam (beams live), touched (pack bodies the live beams have touched), pack (bodies standing within 1,500 units)
//   node hook-beam.mjs <scratch tree> [--juggle]
import { readFileSync, writeFileSync } from 'node:fs';

const root = process.argv[2];
const read = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const write = (f, s) => writeFileSync(`${root}/${f}`, s);
const once = (s, anchor, to, f) => {
  if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
  return s.replace(anchor, () => to);
};

const J = 'data/fight/horde.json';
const j = JSON.parse(read(J));
j.beams = { enabled: true, worthPerStage: 2 };
if (process.argv.includes('--juggle')) j.juggle.enabled = true;
write(J, JSON.stringify(j, null, 2));

write('chase_t.gd', once(read('chase_t.gd'), 'static var s: Dictionary = {}\n', 'static var s: Dictionary = {}\nstatic var beam_req: int = 0\nstatic var beam_fired: int = 0\n', 'chase_t.gd'));

write('sim/core/sim.gd', once(read('sim/core/sim.gd'), '\tDirBeam.beamStep(S, dt)\n', [
  '\tif ChaseT.beam_req > 0:',
  '\t\tvar ca = S.fighters[0]',
  '\t\tvar ck: int = -1',
  '\t\tvar cd: float = 1.0e12',
  '\t\tfor k in range(SimHorde.seats, S.fighters.size()):',
  '\t\t\tvar cf = S.fighters[k]',
  '\t\t\tif not cf.out and cf.hd != null and cf.hd.kind != 0 and cf.hd.phase >= 1 and cf.hd.phase <= 5 and absf(SimWrap.sdx(ca.x, cf.x)) < cd:',
  '\t\t\t\tcd = absf(SimWrap.sdx(ca.x, cf.x))',
  '\t\t\t\tck = k',
  '\t\tif ck >= 0 and not ca.out:',
  '\t\t\tS.horde.mark[0] = ck',
  '\t\t\tca.ki = 100.0',
  '\t\t\tDirBeamSpace.fire(S, ca, ChaseT.beam_req)',
  '\t\t\tChaseT.beam_fired += 1',
  '\t\t\tChaseT.beam_req = 0',
  '\tDirBeam.beamStep(S, dt)',
  '',
].join('\n'), 'sim/core/sim.gd'));

let d = read('chase_frame.gd');
d = once(d, 'const KEYS: Array = [', 'const KEYS: Array = ["beam", "touched", "pack", ', 'chase_frame.gd');
d = once(d, 'var _held: int = 0', 'var _beam_every: int = 0\nvar _beam_stage: int = 6\nvar _held: int = 0', 'chase_frame.gd');
d = once(d, '\t\telif a == "--lan":\n', '\t\telif a.begins_with("--beam-every="):\n\t\t\t_beam_every = int(a.substr(13))\n\t\telif a.begins_with("--beam-stage="):\n\t\t\t_beam_stage = int(a.substr(13))\n\t\telif a == "--lan":\n', 'chase_frame.gd');
d = once(d, '\t\tvar S = _main.host.S\n', [
  '\t\tvar S = _main.host.S',
  '\t\tif _beam_every > 0 and _n > 120 and _n % _beam_every == 0:',
  '\t\t\tChaseT.beam_req = _beam_stage',
  '\t\tvar cbt: int = 0',
  '\t\tfor b in S.beams:',
  '\t\t\tvar m: int = int(b.touched)',
  '\t\t\twhile m != 0:',
  '\t\t\t\tcbt += m & 1',
  '\t\t\t\tm >>= 1',
  '\t\tvar cpk: int = 0',
  '\t\tfor k in range(SimHorde.seats, S.fighters.size()):',
  '\t\t\tvar cf = S.fighters[k]',
  '\t\t\tif not cf.out and cf.hd != null and cf.hd.kind != 0 and absf(SimWrap.sdx(S.fighters[0].x, cf.x)) < 1500.0:',
  '\t\t\t\tcpk += 1',
  '\t\tChaseT.s["beam"] = S.beams.size() * 1000',
  '\t\tChaseT.s["touched"] = cbt * 1000',
  '\t\tChaseT.s["pack"] = cpk * 1000',
  '',
].join('\n'), 'chase_frame.gd');
// --start-wave=N: the run opens on wave N (the late waves' kinds; the number up at once is the same every wave: 3 places and the flight slots)
d = once(d, 'var _held: int = 0', 'var _start_wave: int = 1\nvar _held: int = 0', 'chase_frame.gd');
d = once(d, '\t\telif a == "--lan":\n', '\t\telif a.begins_with("--start-wave="):\n\t\t\t_start_wave = int(a.substr(13))\n\t\telif a == "--lan":\n', 'chase_frame.gd');
d = once(d, '\tif _stage == 2:\n', '\tif _stage == 2:\n\t\tvar sw = _main.host.S\n\t\tif _start_wave > 1 and sw != null and sw.horde != null and sw.horde.wave == 0:\n\t\t\tsw.horde.wave = _start_wave - 1\n\t\t\tprint("chase_frame: the run opens on wave %d" % _start_wave)\n', 'chase_frame.gd');
d = once(d, '\t\tChaseT.s = {}\n\t\t_last', '\t\tChaseT.s = {}\n\t\tif _start_wave > 1:\n\t\t\tprint("chase_frame: wave at the measured start %d" % _main.host.S.horde.wave)\n\t\t_last', 'chase_frame.gd');
d = once(d, '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', '\t\t\tprint("chase_frame: beams fired %d" % ChaseT.beam_fired)\n\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', 'chase_frame.gd');
write('chase_frame.gd', d);
console.log('hook-beam applied' + (process.argv.includes('--juggle') ? ' (juggle on)' : ''));
