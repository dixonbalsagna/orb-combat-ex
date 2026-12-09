extends SceneTree
## w11-target-frame (docs/camera/pending/w11-target-frame; the target spec's S9): in Pile-On with the kept target on
## (data/director/interrupts.json target.enabled), each seat's picture holds its target. Staged scenes as horde_check's T13 stages them (one or
## two seats free and still high over the ground, pack bodies placed in body heights, every lane shut), a SplitRig set as the game sets it and
## stepped after each tick on that tick's events. Each row runs with the switch (rig.target_frame) on and, as the control, off.
##   godot --headless --path . --script res://render/camera/tests/target_frame_check.gd [-- --trace]
## Rows:
##   S9      (also with the stick pushed 20 ticks before the press: then the body is in your picture before the press, as the would-be pick,
##           and the last 10 ticks to the landing; between, it can sit at the panes' divider while the pane widens at its eased rate)
##           two players, apart enough that the panes split (your partner 30 bh off). A body set on your partner (its mark) stands 15 bh from you,
##           inside the press's reach; a body on you 3 bh behind is your target (past trading distance). You push the stick at the body on your
##           partner and press X: the press picks it (`point`) and lunges. On: it is in your picture from at most HOLD_BY ticks after the change
##           and on every tick from then to the blow landing. Off (the control): it is out of your picture for longer than that.
##   near    one player, a target held 8 bh off with nobody else on him: in the picture every tick once eased in. Off: the frame drops it.
##   split   two players apart (split), your target 10 bh off on your partner's side: in your pane every tick once eased in.
##   change  the target changes from a body 6 bh on one side to one 14 bh on the other: no cut, no pane step over STEP of the width a tick
##           or jolt over JOLT, and the new target in the picture within HOLD_BY ticks.
##   far     a target 24 bh off (past TARGET_FULL_BH): no cut, and the frame leans toward it (the focus nearer it than with the switch off).
## Every row: no cut on any tick, and each pane's step a tick within STEP (chase_rush_check's limits for a rush: 0.30, jolt 0.10).
## The last line is "target_frame_check: N checks passed" or the count failed.

const VW: float = 1280.0
const VH: float = 720.0
const BHU: float = 75.0
const SETTLE: int = 200       # ticks the staged scene runs before the row's action (past SPLIT_LOOK_FROM's 3 s: the opening keeps the pair centred and opens no split)
const HOLD_BY: int = 40       # the target in the picture within this many ticks of a change (TARGET_RATE's 10, then the zoom and the focus easing out to it)
const STEP: float = 0.30
const JOLT: float = 0.10
const PLAYS: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []]}

var fails: int = 0
var checks: int = 0
var trace: bool = false


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _tOn(on: bool) -> void:
	DirInterrupt.data().target.enabled = on


## horde_check's _stage: seat 0 (and seat 1 with `two`) free and still, 12 bh over the highest ground near; bodies [dx, dy, kind] in bh from seat 0.
func _stage(bodies: Array, two: bool) -> SimState:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": not two}, su)
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	var A = S.fighters[0]
	var x0: float = A.x
	var top: float = -INF
	for j in range(-40, 41):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(x0 + float(j) * 100.0)))
	var y0: float = top + 12.0 * BHU
	A.y = y0
	A.face = 1.0
	for n in range(3):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies.size():
			var b: Array = bodies[n]
			var kind: int = int(b[2])
			SimHorde.fresh(S, k, String(SimHorde.packCfg(kind).fighter), SimWrap.wrap(x0 + float(b[0]) * BHU), y0 + float(b[1]) * BHU)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = kind
			f.hd.worth = float(SimHorde.packCfg(kind).worth)
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 100000
	_still(S)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


func _still(S: SimState) -> void:
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		f.vx = 0.0
		f.vy = 0.0
		f.rush = null
		f.state = "free"
		f.stunTicks = 0
		if k >= SimHorde.seats:
			f.hd.phase = 5
			f.hd.t = S.tick + 100000
			f.hd.at = 0
		else:
			f.hd.at = 0
			f.hd.t = 0
			f.hd.buf = 0
			f.ki = 100.0
			f.hp = f.maxhp


## Seat s's target: body k (its mark, kept), or nobody (k < 0).
func _aim(S: SimState, s: int, k: int) -> void:
	var A = S.fighters[s]
	if k >= 0:
		S.horde.mark[s] = k
		DirHorde._ts(A, DirHorde.T_ON, 1)
	else:
		DirHorde._ts(A, DirHorde.T_ON, 0)


## Seat 1 placed beside body k, fighting it (the partner with a body on him).
func _partner_on(S: SimState, k: int, dx_bh: float) -> void:
	var Q = S.fighters[1]
	var M = S.fighters[k]
	Q.x = SimWrap.wrap(M.x + dx_bh * BHU)
	Q.y = M.y
	Q.face = -signf(dx_bh)
	S.horde.mark[k] = 1
	S.horde.mark[1] = k


func _rig(S: SimState, on: bool) -> SplitRig:
	var rig := SplitRig.new()
	rig.swing_view = CamPlaces.piece("swingView")
	rig.peak_launch = CamPlaces.piece("peakLaunch")
	rig.launch_director = CamPlaces.piece("launchDirector")
	rig.close_brawl = CamPlaces.piece("closeBrawl")
	rig.readable = CamPlaces.piece("readable")
	rig.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	rig.follow_through = CamPlaces.piece("followThrough")
	rig.flight_reveal = CamPlaces.piece("flightReveal")
	rig.flat_mode = CamPlaces.flat_mode()
	rig.target_frame = on
	rig.reset(S, VW, VH)
	return rig


## Whether body f's chest is in seat p's picture (pane p in a split, the one view otherwise), drawn there at least half (own_pane_check's rule).
func _in(fr: SplitFrame, f, p: int) -> bool:
	var pane: int = p if fr.shows(1) else 0
	var sp: Vector2 = fr.screen_pos(pane, f.x, f.y + CamParams.CHEST, float(f.z))
	if sp.x < 0.0 or sp.x > VW or sp.y < 0.0 or sp.y > VH:
		return false
	if not fr.shows(1):
		return true
	var w1: float = fr.weight1(sp)
	return (w1 if pane == 1 else 1.0 - w1) > 0.5


## A run: `ticks` ticks, seat 0's intent from `pad` (tick -> SimIntent or null), the bodies held still unless `live`. Per tick: whether body
## `watch` is in seat 0's picture, the cut flag, each pane's step (of the width) and jolt, pane 0's focus x, and the tick's events.
func _run(S: SimState, rig: SplitRig, ticks: int, pad: Callable, watch: int, live: bool) -> Dictionary:
	var r: Dictionary = {"seen": [], "cut": 0, "step": 0.0, "jolt": 0.0, "fx": [], "ev": []}
	var prev: SplitFrame = rig.current().duplicate()
	var last_d: Array = [0.0, 0.0]
	for t in range(ticks):
		if not live:
			_still(S)
		for s in range(SimHorde.seats):
			S.fighters[s].hp = S.fighters[s].maxhp
		SimCore.step(S, [pad.call(t), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		r.seen.append(_in(fr, S.fighters[watch], 0))
		r.fx.append(float(fr.cam_x[0]))
		r.ev.append(ev)
		if fr.cut:
			r.cut += 1
		else:
			for p in range(2):
				if p == 1 and not (fr.shows(1) and prev.shows(1)):
					continue
				var d: float = absf(SimWrap.sdx(float(prev.cam_x[p]), float(fr.cam_x[p]))) * float(fr.cam_z[p]) / VW
				r.step = maxf(r.step, d)
				if t > 0:
					r.jolt = maxf(r.jolt, absf(d - float(last_d[p])))
				last_d[p] = d
		if trace:
			print("  t%d %s sep %.2f cam %.0f z %.3f seen %s pw0 %s" % [t, fr.mode, fr.sep, fr.cam_x[0], fr.cam_z[0], r.seen[-1], str(rig._many_pw[0])])
		prev = fr.duplicate()
	return r


func _idle(_t: int) -> SimIntent:
	return SimIntent.new()


## The first tick from `from` on which seat 0's picture shows the watched body, and whether it stays shown to `to` (exclusive). -1 never.
func _first(seen: Array, from: int, to: int) -> int:
	for t in range(from, mini(to, seen.size())):
		if seen[t]:
			return t
	return -1


func _all(seen: Array, from: int, to: int) -> bool:
	for t in range(from, mini(to, seen.size())):
		if not seen[t]:
			return false
	return true


func _s9(lead: int = 0) -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(true)
		var S := _stage([[15.0, 0.0, 1], [-3.0, 0.0, 1]], true)
		_partner_on(S, 2, 15.0)
		S.horde.mark[3] = 0
		_aim(S, 0, 3)   # the body on you is your target as the scene starts
		_aim(S, 1, 2)
		var rig := _rig(S, on)
		_run(S, rig, SETTLE, _idle, 2, false)
		var split0: bool = rig.current().shows(1)
		var press := func(t: int):
			var i := SimIntent.new()
			i.mx = 1.0 if t <= lead + 1 else 0.0
			i.light = t == lead
			return i
		var r: Dictionary = _run(S, rig, 120, press, 2, true)
		var change: int = -1
		var land: int = -1
		var via: String = ""
		for t in range(r.ev.size()):
			for e in r.ev[t]:
				if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_target" and change < 0:
					change = t
					via = String(e.text)
				if e.type == "damage" and int(e.attacker) == 0 and int(e.victim) == 2 and land < 0:
					land = t
		var first: int = _first(r.seen, maxi(change, 0), land if land >= 0 else r.seen.size())
		var before: int = _first(r.seen, 0, maxi(change, 0) + 1)   # first seen from the stick's push (the would-be pick), up to the press
		var held: bool = first >= 0 and _all(r.seen, first, land if land >= 0 else r.seen.size())
		var out_n: int = 0
		for t in range(maxi(change, 0), land if land >= 0 else r.seen.size()):
			if not r.seen[t]:
				out_n += 1
		res.append({"seen": r.seen, "before": before, "split": split0, "change": change, "via": via, "land": land, "first": first, "held": held, "out": out_n, "cut": r.cut, "step": r.step, "jolt": r.jolt, "tgt": int(S.horde.mark[0])})
		SimCore.dispose(S)
	_tOn(false)
	var a: Dictionary = res[0]
	var b: Dictionary = res[1]
	var tag: String = "S9" if lead == 0 else "S9, the stick %d ticks before the press" % lead
	ok(a.split and b.split and a.change >= 0 and a.via == "point" and a.land > a.change, "%s setup: the panes are split (on %s, off %s); the press points at the body on your partner 15 bh off (cue %s at %d) and the blow lands at %d" % [tag, a.split, b.split, a.via, a.change, a.land])
	if lead == 0:
		ok(a.first >= 0 and a.first - a.change <= HOLD_BY and a.held, "%s: your target is in your picture %d ticks after the change and every tick to the blow landing (%d ticks out of it in all)" % [tag, a.first - a.change, a.out])
		ok(b.out > a.out, "%s, the control: off, the target is out of your picture %d ticks between the change and the landing (on %d)" % [tag, b.out, a.out])
	else:
		ok(a.before >= 0 and a.before < a.change and a.out < b.out and _all(a.seen, a.land - 10, a.land), "%s: the body the stick points at is in your picture %d ticks after the push, before the press (at %d), and the last 10 ticks to the landing; out %d ticks from the press to the landing, where it sits at the panes' divider while the pane widens at its eased rate (off: %d)" % [tag, a.before, a.change, a.out, b.out])
		ok(b.before < 0 or b.before >= b.change, "%s, the control: off, it isn't in your picture before the press (first %d)" % [tag, b.before])
	ok(a.cut == 0 and a.step <= STEP and a.jolt <= JOLT, "%s: eased: %d cuts, largest step %.3f of the width, jolt %.3f" % [tag, a.cut, a.step, a.jolt])


## A target held `d` bh off seat 0 (nobody else on him, or the partner `two` far away the other side), stepped `ticks`: [ticks out of the
## picture after HOLD_BY, cuts, step, jolt, pane 0's mean focus offset toward the target (units)].
func _held(d: float, two: bool, ticks: int, on: bool) -> Dictionary:
	_tOn(true)
	var S := _stage([[d, 0.0, 1]], two)
	if two:
		var Q = S.fighters[1]
		Q.x = SimWrap.wrap(S.fighters[0].x - 40.0 * BHU)
		Q.y = S.fighters[0].y
	S.horde.mark[2] = 0
	S.horde.mark[0] = 2
	_aim(S, 0, -1)
	var rig := _rig(S, on)
	_run(S, rig, SETTLE, _idle, 2, false)
	_aim(S, 0, 2)   # the target is taken (from nobody) once the scene has settled
	var r: Dictionary = _run(S, rig, ticks, _idle, 2, false)
	var out_n: int = 0
	for t in range(HOLD_BY, r.seen.size()):
		if not r.seen[t]:
			out_n += 1
	var lean: float = 0.0
	for t in range(ticks - 30, ticks):
		lean += SimWrap.sdx(S.fighters[0].x, float(r.fx[t])) * signf(d)
	var o: Dictionary = {"out": out_n, "cut": r.cut, "step": r.step, "jolt": r.jolt, "lean": lean / 30.0}
	SimCore.dispose(S)
	_tOn(false)
	return o


func _near() -> void:
	var a: Dictionary = _held(8.0, false, 150, true)
	var b: Dictionary = _held(8.0, false, 150, false)
	ok(a.out == 0 and a.cut == 0 and a.step <= STEP, "near: one player, the target 8 bh off: in the picture every tick after %d (out %d, cuts %d, step %.3f)" % [HOLD_BY, a.out, a.cut, a.step])
	print("      near, the control: off, out of the picture %d ticks of %d" % [b.out, 150 - HOLD_BY])
	var c: Dictionary = _held(16.0, false, 150, true)
	var d: Dictionary = _held(16.0, false, 150, false)
	ok(c.out == 0 and c.cut == 0 and c.step <= STEP, "near: one player, the target 16 bh off (inside the press's reach): in the picture every tick after %d (out %d, cuts %d, step %.3f)" % [HOLD_BY, c.out, c.cut, c.step])
	ok(d.out > 0, "near, the control: off, the 16 bh target is out of the picture %d ticks (the row can fail)" % d.out)


func _split() -> void:
	var a: Dictionary = _held(10.0, true, 150, true)
	var b: Dictionary = _held(10.0, true, 150, false)
	ok(a.out == 0 and a.cut == 0 and a.step <= STEP, "split: two players 40 bh apart, your target 10 bh off: in your pane every tick after %d (out %d, cuts %d, step %.3f)" % [HOLD_BY, a.out, a.cut, a.step])
	print("      split, the control: off, out of your pane %d ticks" % b.out)


func _change() -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(true)
		var S := _stage([[-6.0, 0.0, 1], [14.0, 0.0, 1]], false)
		S.horde.mark[2] = 0
		S.horde.mark[3] = 0
		_aim(S, 0, 2)
		var rig := _rig(S, on)
		_run(S, rig, SETTLE, _idle, 3, false)
		_aim(S, 0, 3)   # the change (as a D-pad change would make it, no press)
		var r: Dictionary = _run(S, rig, 120, _idle, 3, false)
		res.append({"first": _first(r.seen, 0, r.seen.size()), "held": _all(r.seen, maxi(_first(r.seen, 0, r.seen.size()), 0), r.seen.size()), "cut": r.cut, "step": r.step, "jolt": r.jolt})
		SimCore.dispose(S)
	_tOn(false)
	var a: Dictionary = res[0]
	ok(a.first >= 0 and a.first <= HOLD_BY and a.held, "change: the target goes from 6 bh one side to 14 bh the other: in the picture %d ticks after and held" % a.first)
	ok(a.cut == 0 and a.step <= STEP and a.jolt <= JOLT, "change: eased: %d cuts, largest step %.4f of the width a tick, jolt %.4f" % [a.cut, a.step, a.jolt])
	print("      change, the control: off, the new target first in the picture %d ticks after (-1 never)" % res[1].first)


func _far() -> void:
	var a: Dictionary = _held(24.0, false, 150, true)
	var b: Dictionary = _held(24.0, false, 150, false)
	ok(a.cut == 0 and a.step <= STEP and a.jolt <= JOLT, "far: a target 24 bh off: no cut (%d), step %.4f, jolt %.4f" % [a.cut, a.step, a.jolt])
	ok(a.lean > b.lean + 50.0, "far: the frame leans toward it: the focus %.0f units its way, against %.0f with the switch off" % [a.lean, b.lean])


func _init() -> void:
	trace = OS.get_cmdline_user_args().has("--trace")
	_s9()
	_s9(20)
	_near()
	_split()
	_change()
	_far()
	if fails == 0:
		print("target_frame_check: %d checks passed" % checks)
	else:
		print("target_frame_check: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)
