// SCRATCH HOOK (Performance and Platform, 2026-12-02; the first meteor's route, for Rendering's A-RENDER-08). Applied only to a scratch tree (prepare.mjs), after scratch-hooks/hook-perf.mjs; never to the repo.
// Adds one scene to the capture hook (render/tools/flash_capture.gd), `meteor`, so a meteor can be timed with frame-bench.mjs with no menu on the way. It replaces the 2026-11-01 route (preplay-read.mjs on the
// real page with ?go=1), which now stops at the start menu.
//   node hook-meteor.mjs <scratch tree>
// The scene: both fighters at tier 4, the rival standing idle 80 units east of player one; player one holds the pad's east button (the heavy) from tick 200 for 60 ticks and lets go. The match's first full heavy at tier 4
// is the meteor. The planet and the slots are the page's own words. Its events are told to the driver through the perf hook's `ev` field: the tick's sim event names (a cue as cue:<kind>:<text>), "meteor_trail"
// while the trail has anything to draw, and "meteor_first" on the first such frame. The scene writes into the sim (position, tier) once at tick 0: staging, not play.
import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const p = root + '/render/tools/flash_capture.gd';
let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const rep = (a, b, what) => { if (!s.includes(a)) throw new Error('anchor missing: ' + what); s = s.replace(a, () => b); };

rep('const FILM_SCENES: Dictionary = {', 'const FILM_SCENES: Dictionary = {"meteor": [false, false], ', 'FILM_SCENES');
rep('\tif sc == "beamduel":   # the duel starts', '\tif sc == "meteor":\n\t\tvar mws: Dictionary = main._match_setup(seed if seed != 0 else SEED)\n\t\tmws.merge(su, true)\n\t\tsu = mws\n\t\tsu["startTier"] = 4\n\t\t_mt_seen = false\n\t\t_mt_buf = []\n\tif sc == "beamduel":   # the duel starts', 'the setup');
rep('\tmatch sc:\n\t\t"beamduel":', '\tmatch sc:\n\t\t"meteor":\n\t\t\t_mt_drive(t, S)\n\t\t"beamduel":', 'drive');
rep('\tfor e in events:\n\t\tif LOG_TYPES.has(e.type):', '\tfor e in events:\n\t\tif scenario == "meteor":\n\t\t\t_mt_buf.append("cue:%s:%s" % [str(e.kind), str(e.text)] if str(e.type) == "cue" else str(e.type))\n\t\tif LOG_TYPES.has(e.type):', 'the event log');
rep('"tick": main.host.ticks,\n\t})', '"tick": main.host.ticks, "ev": _mt_take(),\n\t})', 'run scratch-hooks/hook-perf.mjs first');

s += `

## SCRATCH (the meteor scene)
const MT_PRESS: int = 200        # past the scene's own start frames, so the meteor is not read among them
const MT_HOLD: int = 60
var _mt_buf: Array = []
var _mt_seen: bool = false
var _mt_views: Array = []


func _mt_drive(t: int, S: SimState) -> void:
	var A = S.fighters[0]
	var D = S.fighters[1]
	if t == 0:
		D.x = SimWrap.wrap(A.x + 80.0)
		D.y = A.y
		for f in [A, D]:
			f.vx = 0.0
			f.vy = 0.0
	_btn(0, "east", t >= MT_PRESS and t < MT_PRESS + MT_HOLD)


## How many trail vertices the panes drew last frame.
func mt_verts() -> int:
	if _mt_views.is_empty():
		for n in main.find_children("*", "Node3D", true, false):
			if n is VfxMeteorView:
				_mt_views.append(n)
	var total: int = 0
	for v in _mt_views:
		if is_instance_valid(v) and v.is_visible_in_tree():
			total += int(v.verts_drawn)
	return total


## This tick's events as one string (frame-bench.mjs reads it as the row's ev), then cleared.
func _mt_take() -> String:
	if scenario != "meteor":
		return ""
	if mt_verts() > 0:
		_mt_buf.append("meteor_trail")
		if not _mt_seen:
			_mt_seen = true
			_mt_buf.append("meteor_first")
	var out: String = " ".join(PackedStringArray(_mt_buf))
	_mt_buf = []
	return out
`;
writeFileSync(p, s);
console.log('meteor hook applied');
