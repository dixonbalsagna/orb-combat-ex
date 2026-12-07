// SCRATCH HOOK (Performance and Platform, 2026-11-30; beam-width's cost). Applied only to a scratch tree (docs/perf/tools/beam-width/prepare.mjs), after scratch-hooks/hook-perf.mjs and
// look-cost/hook-look.mjs; never to the repo. Adds two scenes to the capture hook (render/tools/flash_capture.gd): `bwflight` and `bwstruggle`.
//   node hook-beam.mjs <scratch tree>
// Words (the page's address, or FlashCapture.bw_words from the headless check): bwstage (6) P1's beam stage; bwanswer (1) P2's in the struggle; bwgap (3000) the pair's distance; bwalt (900) their height
// over the higher ground; bwdy (600, flight only) how far P2 is lifted off the line once the beam has left, so it flies past untouched; bwtier (4); bwt (0.35) the beam's age, seconds, at the flight frame;
// bwseg (0) the beam as a stream (setup beamSeg); bwhide (0) 1 hides BeamView at the frame (the same picture without the beams BeamView draws);
// bwlayers (7) which of BeamView's three prisms are drawn at the frame, as bits: 1 the sheath, 2 the body, 4 the core (a layer left out is not drawn by any camera; the picture is staged, the cost is what is read).
// bwshots (0) keeps up to that many blasts in the air once P1's beam is there: one "bolt" every 4 ticks, the two fighters in turn, each at the other (SimShots.fire; the 2026-12-02 combined reading).
// bwlight (0) 1 calls VfxHub.set_beam_detail("light") every step (Beam detail: Light, shown to players as Simple; only where the park docs/vfx/pending/beam-detail is applied; 2026-12-06);
// bwground (0) 1 stands P2 on the ground and does not lift them; bwcarry (0) freezes the flight frame that many ticks after the beam's carry_on cue "start" instead of at bwt (VFX's staging, docs/vfx/beam-width-answer-2026-12-02.md).
// The scene writes into the sim (positions held, hp, ki, tier), the same in every arm: it is staging, not play.
import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const p = root + '/render/tools/flash_capture.gd';
let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const rep = (a, b, what) => { if (!s.includes(a)) throw new Error('anchor missing: ' + what); s = s.replace(a, () => b); };

rep('const FILM_SCENES: Dictionary = {', 'const FILM_SCENES: Dictionary = {"bwflight": [false, false], "bwstruggle": [false, false], ', 'FILM_SCENES');
rep('\tif sc == "beamduel":   # the duel starts', '\tif sc.begins_with("bw"):\n\t\tvar bws: Dictionary = main._match_setup(seed if seed != 0 else SEED)\n\t\tbws.merge(su, true)\n\t\tsu = bws\n\t\tsu["beamSeg"] = _bwk("bwseg", 0.0) > 0.0\n\t\t_bw_reset()\n\tif sc == "beamduel":   # the duel starts', 'the setup');
rep('\tmatch sc:\n\t\t"beamduel":', '\tmatch sc:\n\t\t"bwflight":\n\t\t\t_bw_drive(false, t, S)\n\t\t"bwstruggle":\n\t\t\t_bw_drive(true, t, S)\n\t\t"beamduel":', 'drive');
rep('"rcpu": RenderingServer', '"bw": bw_state(), "rcpu": RenderingServer', 'run hook-perf.mjs first');

s += `

## SCRATCH (beam-width's cost)
const BW_LEAD: int = 40          # ticks of standing still before P1 presses
var bw_words: Dictionary = {}    # the headless check's words; empty: the page's address
var _bw_fired: int = -1          # the tick P1's beam was first there
var _bw_y: float = 0.0
var _bw_ready: bool = false
var _bw_ready_tick: int = -1
var _bw_views: Array = []
var _bw_carry_at: int = -1       # the tick of the beam's carry_on "start" cue
var _bw_hooked: bool = false
var _bw_shot_n: int = 0


func _bw_on_drained(events: Array, _lines) -> void:
	if not scenario.begins_with("bw"):
		return
	for e in events:
		if str(e.type) == "cue" and str(e.kind) == "carry_on" and str(e.text) == "start" and _bw_carry_at < 0:
			_bw_carry_at = int(e.tick)


func _bwk(key: String, d: float) -> float:
	if bw_words.has(key):
		return float(bw_words[key])
	var v: String = _page_kv(key)
	return float(v) if v != "" else d


func _bw_reset() -> void:
	_bw_fired = -1
	_bw_ready = false
	_bw_ready_tick = -1
	_bw_views = []
	_bw_carry_at = -1
	_bw_shot_n = 0


func _bw_beam(who):
	for b in main.host.S.beams:
		if b.A == who:
			return b
	return null


func _bw_intent(S: SimState, f, o, r: int, hold: int) -> SimIntent:
	var i := SimIntent.new()
	if r >= 0 and r <= hold:
		i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
		i.rsMask = DirStick.RB
		i.stanceMask = DirStick.RB
		i.rsAim = DirBeamSpace.sectorTo(S, f, o)
		i.rsStart = r == 0
		i.rsHeld = r < hold
		i.rsRelease = r == hold
	return i


func _bw_drive(struggle: bool, t: int, S: SimState) -> void:
	var host: SimHost = main.host
	var A = S.fighters[0]
	var D = S.fighters[1]
	if not _bw_hooked:
		_bw_hooked = true
		host.drained.connect(_bw_on_drained)
	var ground: bool = _bwk("bwground", 0.0) > 0.0
	var stage: int = int(_bwk("bwstage", 6.0))
	if t == 0:
		D.x = SimWrap.wrap(A.x + _bwk("bwgap", 3000.0))
		_bw_y = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, D.x)) + _bwk("bwalt", 900.0)
		for f in [A, D]:
			f.vx = 0.0
			f.vy = 0.0
			f.ki = 100.0
			f.hp = 100000.0
			f.tier = _bwk("bwtier", 4.0)
			f.act.v2 = true
	if _bw_fired < 0:
		for f in [A, D]:   # full power until the beam leaves, or stage 6 is out of reach (the count of stages reads tier and power)
			if "power" in f:
				f.power = 100.0
	if _bw_fired < 0 and _bw_beam(A) != null:
		_bw_fired = t
	if S.game.clash == null:
		var lift: float = 0.0 if struggle or _bw_fired < 0 else _bwk("bwdy", 600.0)
		A.y = _bw_y
		A.vy = 0.0
		D.y = WorldTerrain.groundY(S, D.x) + 2.0 if ground else _bw_y + lift
		D.vy = 0.0
	var holdA: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var ins: Array = [_bw_intent(S, A, D, t - BW_LEAD, holdA), SimIntent.new()]
	if struggle and _bw_fired >= 0:
		var holdD: int = int(DirBeamMove.cfg().stageTicks[int(_bwk("bwanswer", 1.0)) - 1]) + 2
		ins[1] = _bw_intent(S, D, A, t - (_bw_fired + 1), holdD)
	host.set("film_in", ins)
	if _bw_fired >= 0 and not _bw_ready and t % 4 == 0 and S.shots.size() < int(_bwk("bwshots", 0.0)):
		if SimShots.fire(S, _bw_shot_n % 2, "bolt", {"target": 1 - _bw_shot_n % 2, "spread": 0.1}) != null:
			_bw_shot_n += 1
	if not _bw_ready:
		if struggle:
			var c = S.game.clash
			if c != null:
				var st: Dictionary = DirBeamSpace.cfg().struggle
				var countin: int = int(st.countIn) * int(st.pulseTicks)
				_bw_ready = int(round((S.T - float(c.t0)) / SimConst.DT)) >= countin + 4
		elif _bwk("bwcarry", 0.0) > 0.0:
			_bw_ready = _bw_carry_at >= 0 and host.ticks - _bw_carry_at >= int(_bwk("bwcarry", 0.0))
		else:
			var b = _bw_beam(A)
			_bw_ready = b != null and float(b.t) >= _bwk("bwt", 0.35)
		if _bw_ready:
			_bw_ready_tick = t
	if _bwk("bwlight", 0.0) > 0.0 and host.vfx.has_method("set_beam_detail"):
		host.vfx.set_beam_detail("light")
	if _bw_ready and _bwk("bwhide", 0.0) > 0.0:
		for v in _bw_find():
			v.visible = false
	if _bw_ready:
		var lm: int = int(_bwk("bwlayers", 7.0))
		if lm != 7:
			for v in _bw_find():
				for slot in v._pool:
					for j in range(slot.size()):
						slot[j].layers = 1 if ((lm >> j) & 1) == 1 else 0


func _bw_find() -> Array:
	if _bw_views.is_empty():
		for n in main.find_children("*", "Node3D", true, false):
			if n is BeamView:
				_bw_views.append(n)
	return _bw_views


## What the running sim and BeamView say, so a run proves its own arm: the trial and stream switches, the stage and hit half-width of each beam, and the drawn body half-width of BeamView's first two slots.
func bw_state() -> Dictionary:
	var S: SimState = main.host.S
	if S == null or not scenario.begins_with("bw"):
		return {}
	var beams: Array = []
	for b in S.beams:
		beams.append([int(b.stage), snappedf(float(b.hw), 0.1), snappedf(float(b.t), 0.01), snappedf(float(b.p), 0.01), snappedf(float(b.len), 1.0), bool(b.segOn)])
	var halves: Array = []
	for v in _bw_find():
		for i in range(mini(2, v._pool.size())):
			var mi: MeshInstance3D = v._pool[i][1]
			if not mi.visible:
				continue
			if mi.has_meta("bent"):
				halves.append(snappedf(float((mi.material_override as ShaderMaterial).get_shader_parameter("bent_w")) * 0.5, 0.1))
			else:
				halves.append(snappedf(mi.transform.basis.x.length() * 0.5, 0.1))
		break
	return {"shots": S.shots.size(), "carryAt": _bw_carry_at, "ready": _bw_ready, "at": _bw_ready_tick, "fired": _bw_fired, "space": DirBeamSpace.on(), "stream": bool(S.beamSegOn), "clash": S.game.clash != null, "beams": beams, "halves": halves, "views": _bw_find().size()}
`;
writeFileSync(p, s);
console.log('beam hook applied');
