// SCRATCH HOOK (Performance and Platform, 2026-12-03). Applied only to a scratch export (make-audit-sites.mjs, variant burst), after hook-evlog.mjs; never to the repo.
//   The flash capture's `collapse` scene aims its blasts at front-row buildings that a blast no longer reaches on the re-laid city, so only its first blast brings anything down.
//   Here each blast goes into the thickest stand of buildings near the pair that a blast from player one's depth can reach, with landmarks that take no blast left out; where there is no stand of 6 or
//   more near the pair, nothing is blasted. The ticks and the radius are the scene's own; a third blast is added 6 ticks after the first (to finish what two leave standing). At seed 12345 on c72c7d69
//   the blasts at ticks 90 and 540 find a stand (14 and 18 buildings fall); at the others the pair has left the buildings.
//   The time inside the blast calls is put into the tick's events as blast_us*N (microseconds): the scene calls the blast from outside the sim step, so the game's tick timer does not see it.
//   node hook-burststage.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';
const p = process.argv[2] + '/render/tools/flash_capture.gd';
let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const gate = '\tif u < 0 or (u % 150 != 0 and u % 150 != 3):\n';
if (!s.includes(gate)) throw new Error('anchor: the blast ticks');
s = s.replace(gate, () => '\tif u < 0 or (u % 150 != 0 and u % 150 != 3 and u % 150 != 6):\n');   // before the places below are looked up: it moves them
const from = s.indexOf('func _stage_collapse(S: SimState, t: int) -> void:');
const a = s.indexOf('\tvar front: Array = []\n', from);
const endLine = '\tWorldStructures.explode(S, b0.x, WorldTerrain.groundY(S, b0.x) + 40.0, 800.0, S.fighters[0])\n';
const z = s.indexOf(endLine, a);
if (from < 0 || a < 0 || z < 0 || z - from > 2500) throw new Error('anchor: _stage_collapse is not as expected');
const body = `	if u % 150 == 0:
		_burst_x = _burst_target(S)
	if is_nan(_burst_x):
		return
	S.fighters[0].tier = 3.0
	var t0: int = Time.get_ticks_usec()
	WorldStructures.explode(S, _burst_x, WorldTerrain.groundY(S, _burst_x) + 40.0, 800.0, S.fighters[0])
	_burst_us += Time.get_ticks_usec() - t0
`;
s = s.slice(0, a) + body + s.slice(z + endLine.length);
const ev = '\t_ev_last = " ".join(parts)\n';
if (!s.includes(ev)) throw new Error('anchor: run hook-evlog.mjs first');
s = s.replace(ev, () => '\tif _burst_us > 0:\n\t\tparts.append("blast_us*%d" % _burst_us)\n\t\t_burst_us = 0\n' + ev);
s += `

## SCRATCH (collapse burst)
var _burst_x: float = NAN
var _burst_us: int = 0


## The x of the building with the most standing, reachable neighbours within 900 units, among those near the pair (1,500 units, else 5,000). NAN: none.
func _burst_target(S: SimState) -> float:
	var mid: float = SimWrap.wrap(S.fighters[0].x + 0.5 * SimWrap.sdx(S.fighters[0].x, S.fighters[1].x))
	for reach in [1500.0, 5000.0]:
		var near: Array = []
		var zc: float = S.fighters[0].z if S.depthOn else 0.0
		for b in S.buildings:
			if b.alive and not WorldSettle.noTarget(b.landmark) and maxf(0.0, absf(zc - b.z) - b.d * 0.5) <= 600.0 and absf(SimWrap.sdx(mid, b.x)) < reach + 900.0:
				near.append(b)
		var best: float = NAN
		var bn: int = 0
		for b in near:
			if absf(SimWrap.sdx(mid, b.x)) >= reach:
				continue
			var n: int = 0
			for c in near:
				if absf(SimWrap.sdx(b.x, c.x)) < 900.0:
					n += 1
			if n > bn:
				bn = n
				best = b.x
		if bn >= 6:
			return best
	return NAN
`;
writeFileSync(p, s);
console.log('burst stage hook applied');
