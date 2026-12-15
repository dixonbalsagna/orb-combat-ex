extends SceneTree
## w11-target-frame (docs/camera/pending/w11-target-frame; the target spec's S9): in Pile-On with the kept target on
## (data/director/interrupts.json target.enabled), each seat's picture holds its target. Staged scenes as horde_check's T13 stages them (one or
## two seats free and still high over the ground, pack bodies placed in body heights, every lane shut), a SplitRig set as the game sets it and
## stepped after each tick on that tick's events. Each row runs with the switch (rig.target_frame) on and, as the control, off.
##   godot --headless --path . --script res://render/camera/tests/target_frame_check.gd [-- --trace]
## The camera judged is the ordinary one, not the calm Pile-On camera (pile_calm_check's): the rig's switch is set here, so the rows read the same
## on main's data and on Orb's build state.
## Rows:
##   S9      (also with the stick pushed 30 ticks, half a second, before the press: then the body is in your picture before the press, as the would-be pick,
##           in your pane's framing set at full weight before the press, and in your picture the last 10 ticks to the landing; before that it can
##           sit at the panes' divider while the pane widens at its eased rate)
##           two players, apart enough that the panes split (your partner 30 bh off). A body set on your partner (its mark) stands 15 bh from you,
##           inside the press's reach; a body on you 3 bh behind is your target (past trading distance). You push the stick at the body on your
##           partner and press X: the press picks it (`point`) and lunges. On: it is in your picture from at most HOLD_BY ticks after the change
##           and on every tick from then to the blow landing. Off (the control): it is out of your picture for longer than that.
##   near    one player, a target held 8 bh off with nobody else on him: in the picture every tick once eased in. Off: the frame drops it.
##   split   two players apart (split), your target 10 bh off on your partner's side: in your pane every tick once eased in.
##   change  the target changes from a body 6 bh on one side to one 14 bh on the other: no cut, no pane step over STEP of the width a tick
##           or jolt over JOLT, and the new target in the picture within HOLD_BY ticks.
##   far     a target 24 bh off (past TARGET_FULL_BH): no cut, and the frame leans toward it (the focus nearer it than with the switch off).
##   blow    (cut 2) mid-lunge at a far target, the stick pushed at another far body: that body's held weight stays 0 while the blow is in hand
##           (a mid-blow face press is a kept press that never re-picks, so the picture holds the target only).
##   keep    (cut 2) one view, one player: the target 3 bh one side, the stick held at a body 15 bh the other side for 30 ticks, then let go:
##           within the step and jolt limits, and the focus never goes out and back while the stick is held.
##   rock    (cut 2) the stick rocked between two bodies 15 bh off on opposite sides every 8 ticks for 2 s: the focus's travel stays under ROCK.
##   freeze  (cut 2) the target changes during a hit's freeze (S.dirS.stop): the picture holds the old set until the freeze ends.
##   high    (w12-target-frame-keep) one view, one player, a target taken 14 bh off and 10 bh above the seat (and, mirrored, 10 bh below): the
##           player comes first. The seat's chest stays inside VKEEP_TOP..VKEEP_BOT of the height at the zoom drawn on every tick, the frame
##           leans toward the target (the camera's height nearer it than with the switch off), no cut, steps within STEP.
##   quiet   (w12-target-frame-keep) a Pile-On match (seeds 39 and 21, seat 0 idle, the kept target off, so the frame never holds a body), the
##           rig on and off side by side for 1500 ticks: every drawn camera value is the same on as off (the frame changes nothing while it
##           holds nobody).
##   pair    (w12-target-frame-keep) the w11 look pair's scene: a Pile-On match (seed 39, seat 0 played), and after the opening the last pack
##           body held 14 bh in front of seat 0 and 10 bh above, the rest of the pack 35 bh behind, the stick pushed at it 40 ticks and X
##           pressed: the player's chest stays inside VKEEP_TOP..VKEEP_BOT on every tick of the one view, the frame leaning toward the target
##           (in the picture more ticks than with the switch off). The fault this row was made for: a lean toward a held body behind, with no
##           pull on the height, put the chest at 0.89 to 0.94. And the player stays inside 0.08..0.92 of the width on every tick, the staging's
##           own move included (it places held bodies 35 bh off at once: the lean was led into a 0.76-of-the-width step and, kept at the
##           target zoom while the shown zoom lagged, the player was off the picture's edge for seven ticks).
##   quiet, held (w12-target-frame-keep) the same match with the kept target on: the frame holds a body in reach (in the picture anyway) within
##           a second; until it first holds a body of its own (out of reach, not the partner), the picture on is the picture off, for 100 ticks
##           at least. With Encounter's eased entrance on (entryEaseTicks, Orb's copy since 2026-12-15) the first body held is the kept target
##           itself while it still slows in, 4.5 body heights off and not yet landed, so it is the frame's own from its first tick: the row then
##           asks only that nothing differs before it (the two pictures differed by at most 0.026 of the width over the 1500 ticks after).
## Every row: no cut on any tick, and each pane's step a tick within STEP (chase_rush_check's limits for a rush: 0.30, jolt 0.10).
## The last line is "target_frame_check: N checks passed" or the count failed.

const VW: float = 1280.0
const VH: float = 720.0
const BHU: float = 75.0
const SETTLE: int = 200       # ticks the staged scene runs before the row's action (past SPLIT_LOOK_FROM's 3 s: the opening keeps the pair centred and opens no split)
const HOLD_BY: int = 40       # the target in the picture within this many ticks of a change (TARGET_RATE's 10, then the zoom and the focus easing out to it)
const ROCK: float = 0.5       # the rock row: the most the focus may travel in 2 s, in widths (a sway would be several)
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
	rig.pile_calm = false   # these rows judge the target's hold on the ordinary camera, whatever the data's switch says: the calm one (data/camera/swing.json pileOnCalm, on in Orb's build) keeps a target by its own rule, read in pile_calm_check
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
	var r: Dictionary = {"seen": [], "cut": 0, "step": 0.0, "jolt": 0.0, "fx": [], "ev": [], "pw": []}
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
		r.pw.append(float(rig._many_pw[0][watch]) if fr.shows(1) else float(rig._many_w[watch]))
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
			print("  t%d %s sep %.2f cam %.0f z %.3f seen %s pw0 %s tgf %s pc %s pn %s hw %s" % [t, fr.mode, fr.sep, fr.cam_x[0], fr.cam_z[0], r.seen[-1], str(rig._many_pw[0]), str(rig._tgf), str(rig._tgf_pc), str(rig._tgf_pn), str(rig._tgf_hw)])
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
		var held_at: int = -1   # the first tick your pane (or the one view) holds it at full weight
		for t in range(r.pw.size()):
			if float(r.pw[t]) >= 0.999:
				held_at = t
				break
		var held: bool = first >= 0 and _all(r.seen, first, land if land >= 0 else r.seen.size())
		var out_n: int = 0
		for t in range(maxi(change, 0), land if land >= 0 else r.seen.size()):
			if not r.seen[t]:
				out_n += 1
		res.append({"held_at": held_at, "seen": r.seen, "before": before, "split": split0, "change": change, "via": via, "land": land, "first": first, "held": held, "out": out_n, "cut": r.cut, "step": r.step, "jolt": r.jolt, "tgt": int(S.horde.mark[0])})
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
		ok(a.held_at >= 0 and a.held_at < a.change and a.out < b.out and _all(a.seen, a.land - 10, a.land), "%s: your pane holds the body the stick points at from tick %d (the pick held after its %d-tick dwell), before the press (at %d), and it is in your picture the last 10 ticks to the landing; out %d ticks from the press to the landing (first drawn there at %d; it sits at the panes' divider while the pane widens at its eased rate), against %d with the switch off" % [tag, a.held_at, CamParams.TARGET_PICK_DWELL, a.change, a.out, a.before, b.out])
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


## One player still and held in place while seat 0's intent comes from `pad` (the stick moves nothing): the bodies still. Per tick: the focus
## offset from the seat (of the width, signed), steps and jolts as _run's, the rig's held weights, and whether seat 0 has a blow in hand.
func _held_run(S: SimState, rig: SplitRig, ticks: int, pad: Callable) -> Dictionary:
	var r: Dictionary = {"off": [], "cut": 0, "step": 0.0, "jolt": 0.0, "hw": [], "blow": [], "travel": 0.0}
	var A = S.fighters[0]
	var x0: float = A.x
	var y0: float = A.y
	var prev: SplitFrame = rig.current().duplicate()
	var last_d: float = 0.0
	for t in range(ticks):
		_still(S)
		SimCore.step(S, [pad.call(t), null, null, null, null])
		A.x = x0
		A.y = y0
		A.vx = 0.0
		A.vy = 0.0
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		r.off.append(SimWrap.sdx(x0, float(fr.cam_x[0])) / BHU)   # (in body heights: a width share would fall as the zoom widens)
		r.hw.append(rig._tgf_hw.duplicate())
		r.blow.append(A.hd.at != 0)
		if fr.cut:
			r.cut += 1
		else:
			var d: float = absf(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0]))) * float(fr.cam_z[0]) / VW
			r.step = maxf(r.step, d)
			r.travel += d
			if t > 0:
				r.jolt = maxf(r.jolt, absf(d - last_d))
			last_d = d
		prev = fr.duplicate()
	return r


func _blow() -> void:
	_tOn(true)
	var S := _stage([[12.0, 0.0, 1], [-14.0, 0.0, 1]], false)
	S.horde.mark[2] = 0
	S.horde.mark[3] = 0
	_aim(S, 0, 2)
	var rig := _rig(S, true)
	_run(S, rig, SETTLE, _idle, 2, false)
	var hw0: float = float(rig._tgf_hw[3])
	var pad := func(t: int) -> SimIntent:
		var i := SimIntent.new()
		i.light = t == 0
		i.mx = -1.0 if t >= 2 else 0.0   # the press with no stick (the kept target), then the stick pushed back at the other far body
		return i
	var r: Dictionary = _run(S, rig, 40, pad, 2, true)
	var blow_n: int = 0
	var w_max: float = 0.0
	SimCore.dispose(S)
	# (the seat lunges, so _run, which lets it move; the held weights were read from the rig after the run's ticks below)
	_tOn(true)
	S = _stage([[12.0, 0.0, 1], [-14.0, 0.0, 1]], false)
	S.horde.mark[2] = 0
	S.horde.mark[3] = 0
	_aim(S, 0, 2)
	rig = _rig(S, true)
	_run(S, rig, SETTLE, _idle, 2, false)
	var A = S.fighters[0]
	for t in range(40):
		for k in range(SimHorde.placeEnd()):
			if k >= SimHorde.seats and not S.fighters[k].out:
				S.fighters[k].hd.phase = 5
				S.fighters[k].hd.t = S.tick + 100000
		A.hp = A.maxhp
		SimCore.step(S, [pad.call(t), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		if A.hd.at != 0:
			blow_n += 1
			w_max = maxf(w_max, float(rig._tgf_hw[3]))
	SimCore.dispose(S)
	_tOn(false)
	ok(blow_n >= 5 and w_max == 0.0 and hw0 == 0.0, "blow: mid-lunge at the target 12 bh off, the stick pushed back at a body 14 bh the other way: its held weight stays 0 on all %d ticks the blow is in hand (most %.3f)" % [blow_n, w_max])
	ok(r.cut == 0 and r.step <= STEP and r.jolt <= JOLT, "blow: eased: %d cuts, step %.3f, jolt %.3f" % [r.cut, r.step, r.jolt])


func _keep() -> void:
	_tOn(true)
	var S := _stage([[-3.0, 0.0, 1], [15.0, 0.0, 1]], false)
	S.horde.mark[2] = 0
	S.horde.mark[3] = 0
	_aim(S, 0, 2)
	var rig := _rig(S, true)
	_run(S, rig, SETTLE, _idle, 2, false)
	var pad := func(t: int) -> SimIntent:
		var i := SimIntent.new()
		i.mx = 1.0 if t < 30 else 0.0
		return i
	var r: Dictionary = _held_run(S, rig, 120, pad)
	SimCore.dispose(S)
	_tOn(false)
	var peak: float = -INF
	var back: float = 0.0
	for t in range(30):
		peak = maxf(peak, float(r.off[t]))
		back = maxf(back, peak - float(r.off[t]))
	var picked: bool = float(r.hw[29][3]) > 0.5
	ok(picked and r.cut == 0 and r.step <= STEP and r.jolt <= JOLT, "keep: the stick held 30 ticks at a body 15 bh off (held weight %.2f at 30), then let go: %d cuts, step %.4f, jolt %.4f" % [float(r.hw[29][3]), r.cut, r.step, r.jolt])
	ok(back <= 0.1, "keep: while the stick is held the focus only goes its way: out to %.2f bh from the seat, never back more than %.3f bh" % [peak, back])
	print("      keep: the focus at let-go %.2f bh, 30 ticks later %.2f, 90 ticks later %.2f (the held weight then %.2f, %.2f)" % [float(r.off[29]), float(r.off[59]), float(r.off[119]), float(r.hw[59][3]), float(r.hw[119][3])])


func _rock() -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(true)
		var S := _stage([[-15.0, 0.0, 1], [15.0, 0.0, 1]], false)
		S.horde.mark[2] = 0
		S.horde.mark[3] = 0
		S.horde.mark[0] = 2
		_aim(S, 0, -1)
		var rig := _rig(S, on)
		_run(S, rig, SETTLE, _idle, 2, false)
		var pad := func(t: int) -> SimIntent:
			var i := SimIntent.new()
			i.mx = 1.0 if (t / 8) % 2 == 0 else -1.0
			return i
		res.append(_held_run(S, rig, 120, pad))
		SimCore.dispose(S)
	_tOn(false)
	var a: Dictionary = res[0]
	ok(a.cut == 0 and a.travel <= ROCK and a.step <= STEP and a.jolt <= JOLT, "rock: the stick rocked between bodies 15 bh off either side every 8 ticks for 2 s: the focus travels %.3f widths (off %.3f), step %.4f, jolt %.4f, %d cuts" % [a.travel, res[1].travel, a.step, a.jolt, a.cut])


func _freeze() -> void:
	_tOn(true)
	var S := _stage([[5.0, 0.0, 1], [-12.0, 0.0, 1]], false)
	S.horde.mark[2] = 0
	S.horde.mark[3] = 0
	_aim(S, 0, 2)
	var rig := _rig(S, true)
	_run(S, rig, SETTLE, _idle, 2, false)
	S.dirS.stop = 0.25
	_aim(S, 0, 3)   # the target changes as the freeze starts
	var frozen_n: int = 0
	var w_frozen: float = 0.0
	var held_old: bool = true
	var after: float = 0.0
	for t in range(60):
		var was_frozen: bool = float(S.dirS.stop) > 0.0
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		if was_frozen and float(S.dirS.stop) > 0.0:
			frozen_n += 1
			w_frozen = maxf(w_frozen, float(rig._tgf_hw[3]))
			held_old = held_old and int(rig._tgf[0][0]) == 2
		after = float(rig._tgf_hw[3])
	SimCore.dispose(S)
	_tOn(false)
	ok(frozen_n >= 5 and w_frozen == 0.0 and held_old and after > 0.5, "freeze: the target changes as a hit's freeze starts: for its %d frozen ticks the picture holds the old target (the new one's held weight %.3f), then takes the new one (%.2f after)" % [frozen_n, w_frozen, after])


## The high row: one player, the target taken at (14 bh, up bh) once the scene has settled. Per tick: the seat's chest on screen (fraction of the
## height), the target seen, and the camera's height; the lean is the mean camera height over the last 30 ticks, toward the target (+).
func _high_run(up: float, on: bool) -> Dictionary:
	_tOn(true)
	var S := _stage([[40.0, 0.0, 1]], false)   # (settles 40 bh off, out of the framing; placed when the row starts, so the ease-in is measured)
	S.horde.mark[2] = 0
	S.horde.mark[0] = 2
	_aim(S, 0, -1)
	var rig := _rig(S, on)
	_run(S, rig, SETTLE, _idle, 2, false)
	S.fighters[2].x = SimWrap.wrap(S.fighters[0].x + 14.0 * BHU)
	S.fighters[2].y = S.fighters[0].y + up * BHU
	_aim(S, 0, 2)
	var o: Dictionary = {"lo": 1.0, "hi": 0.0, "seen": 0, "cut": 0, "step": 0.0, "lean": 0.0}
	var prev: SplitFrame = rig.current().duplicate()
	var A = S.fighters[0]
	for t in range(150):
		_still(S)
		A.hp = A.maxhp
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		var cy: float = fr.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z)).y / VH
		o.lo = minf(o.lo, cy)
		o.hi = maxf(o.hi, cy)
		if _in(fr, S.fighters[2], 0):
			o.seen += 1
		if fr.cut:
			o.cut += 1
		else:
			o.step = maxf(o.step, maxf(absf(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0]))), absf(float(fr.cam_y[0]) - float(prev.cam_y[0]))) * float(fr.cam_z[0]) / VW)
		if t >= 120:
			o.lean += (float(fr.cam_y[0]) - A.y) * signf(up) / 30.0
		if trace:
			print("  high %+.0f %s t%d %s pitch %.2f chest %.3f cam y %.0f z %.3f seen %s hw %s" % [up, "on" if on else "off", t, fr.mode, rig._pitch_now, cy, fr.cam_y[0], fr.cam_z[0], _in(fr, S.fighters[2], 0), str(rig._tgf_hw)])
		prev = fr.duplicate()
	SimCore.dispose(S)
	_tOn(false)
	return o


func _high() -> void:
	for up in [10.0, -10.0]:
		var a: Dictionary = _high_run(up, true)
		var b: Dictionary = _high_run(up, false)
		var where: String = "above" if up > 0.0 else "below"
		ok(a.lo >= CamParams.VKEEP_TOP and a.hi <= CamParams.VKEEP_BOT, "high: one player, the target 14 bh off and 10 bh %s: the player's chest stays inside the band on every tick (%.3f to %.3f of the height; the band %.2f to %.2f)" % [where, a.lo, a.hi, CamParams.VKEEP_TOP, CamParams.VKEEP_BOT])
		ok(a.lean > b.lean + 1.0, "high, %s: the frame leans toward the target: the camera %.0f units its way of the seat over the last 30 ticks, against %.0f off (in the picture %d of 150 ticks, off %d)" % [where, a.lean, b.lean, a.seen, b.seen])
		ok(a.cut == 0 and a.step <= STEP, "high, %s: eased: %d cuts, largest step %.4f of the width" % [where, a.cut, a.step])
		print("      high, %s, the control: off, the chest %.3f to %.3f" % [where, b.lo, b.hi])


## The quiet row: two copies of one match (the kept target off), one rig on and one off, stepped in lockstep; stops if the on rig ever holds a
## body (a held weight over 0). The ticks compared, the first tick any drawn value differs (-1 if none), and the off picture's lowest chest.
func _quiet_run(seed: int, held: bool = false) -> Dictionary:
	_tOn(held)
	var Ss: Array = []
	var rigs: Array = []
	for on in [true, false]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": false, "p2": true}, {"horde": true, "intro": false})
		Ss.append(S)
		rigs.append(_rig(S, on))
	var o: Dictionary = {"ticks": 0, "diff": -1, "chest": 0.0, "first": -1}
	for t in range(1500):
		var frs: Array = []
		for i in range(2):
			var S: SimState = Ss[i]
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			rigs[i].step(S, VW, VH, ev)
			frs.append(rigs[i].current())
		var own: bool = false
		var r0: SplitRig = rigs[0]
		for k in range(r0._tgf_hw.size()):
			if float(r0._tgf_hw[k]) > 0.0:
				if o.first < 0:
					o.first = t
				if k >= SimHorde.seats and k < Ss[0].fighters.size() and not (k == r0._many_partner or r0._in_reach(Ss[0], k)):
					own = true
		if own:
			break
		o.ticks += 1
		var a: SplitFrame = frs[0]
		var b: SplitFrame = frs[1]
		var same: bool = a.mode == b.mode and a.cut == b.cut and a.sep == b.sep
		for p in range(2):
			same = same and a.cam_x[p] == b.cam_x[p] and a.cam_y[p] == b.cam_y[p] and a.cam_z[p] == b.cam_z[p]
		if not same and o.diff < 0:
			o.diff = t
		var A = Ss[1].fighters[0]
		if b.mode == "merged":
			o.chest = maxf(o.chest, b.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z)).y / VH)
	for S in Ss:
		SimCore.dispose(S)
	_tOn(false)
	return o


func _quiet() -> void:
	for seed in [39, 21]:
		var q: Dictionary = _quiet_run(seed)
		ok(q.diff < 0 and q.ticks == 1500, "quiet, seed %d: the kept target off, the frame holds nobody (%d ticks of 1500): the picture on is the picture off (first difference %d; the off picture's chest down to %.3f of the height)" % [seed, q.ticks, q.diff, q.chest])
		var h: Dictionary = _quiet_run(seed, true)
		ok(h.diff < 0 and h.first >= 0 and (h.ticks - h.first >= 100 or (DirHorde.entryEase() > 0 and h.ticks == h.first)), "quiet, held, seed %d: the kept target on, the frame holds a body in reach from tick %d; until it first holds one of its own (tick %d) the picture on is the picture off (first difference %d; the off picture's chest down to %.3f)" % [seed, h.first, h.ticks, h.diff, h.chest])


## The pair row's scene (the w11 look pair's staged scene, with the side taken once: the w12 pair's v3): seat 0's intent at tick t0.
var _pr_aim: int = -1
var _pr_side: float = 1.0   # the side the staged body is held on, taken once (taken each tick, the seat turned to it and it swapped sides every tick)
func _pair_pad(S: SimState, t0: int) -> SimIntent:
	var t: int = t0 - SETTLE
	var i := SimIntent.new()
	var A = S.fighters[0]
	if t == 60:
		_pr_aim = -1
		_pr_side = 1.0 if A.face >= 0.0 else -1.0
		for k in range(SimHorde.placeEnd() - 1, SimHorde.seats - 1, -1):
			var M = S.fighters[k]
			if not M.out and M.hd != null and M.hd.phase != 6:
				_pr_aim = k
				break
	if _pr_aim < 0 or t < 60 or t > 140:
		return i
	var M = S.fighters[_pr_aim]
	if t < 100:
		var side: float = _pr_side
		# just inside the press's reach, which the data sets: 14 bh across and 10 up is 17.2 of main's 17.8; with the grabs on (Orb's build) a
		# press reaches 15.6, and the picture rightly lets go of a body it can't reach
		var near: float = minf(1.0, DirHorde.lungeReach(S) / (17.7 * BHU))
		M.x = SimWrap.wrap(A.x + side * 14.0 * near * BHU)
		M.y = A.y + 10.0 * near * BHU
		M.vx = 0.0
		M.vy = 0.0
		M.hd.phase = 5
		M.hd.t = S.tick + 100000
		var j := 0
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var O = S.fighters[k]
			if k == _pr_aim or O.out or O.hd == null or O.hd.phase == 6:
				continue
			O.x = SimWrap.wrap(A.x - side * (35.0 + 1.5 * j) * BHU)
			O.y = A.y
			O.vx = 0.0
			O.vy = 0.0
			O.hd.phase = 5
			O.hd.t = S.tick + 100000
			j += 1
	if t <= 101:
		i.mx = signf(SimWrap.sdx(A.x, M.x))
	i.light = t == 100
	return i


func _pair_run(on: bool) -> Dictionary:
	_tOn(true)
	_pr_aim = -1
	var S := SimCore.createSim()
	SimCore.newMatch(S, 39, {"p1": false, "p2": true}, {"horde": true, "intro": false})
	var rig := _rig(S, on)
	var o: Dictionary = {"lo": 1.0, "hi": 0.0, "xlo": 1.0, "xhi": 0.0, "seen": 0, "cut": 0, "step": 0.0, "at": -1, "step0": 0.0}
	var prev: SplitFrame = rig.current().duplicate()
	for t in range(SETTLE + 160):
		var ins: Array = [_pair_pad(S, t), null]
		while ins.size() < S.fighters.size():
			ins.append(null)
		SimCore.step(S, ins)
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		var u: int = t - SETTLE
		if u >= 60 and u <= 140 and _pr_aim >= 0 and fr.mode == "merged":
			var A = S.fighters[0]
			var cy: float = fr.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z)).y / VH
			var cx: float = fr.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z)).x / VW
			o.lo = minf(o.lo, cy)
			o.hi = maxf(o.hi, cy)
			o.xlo = minf(o.xlo, cx)
			o.xhi = maxf(o.xhi, cx)
			if _in(fr, S.fighters[_pr_aim], 0):
				o.seen += 1
			if fr.cut:
				o.cut += 1
			else:
				var st: float = maxf(absf(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0]))), absf(float(fr.cam_y[0]) - float(prev.cam_y[0]))) * float(fr.cam_z[0]) / VW
				if u == 60:
					o.step0 = st   # tick 60 is the staging's own move: every pack body placed at once, held ones too
				elif st > o.step:
					o.step = st
					o.at = u
			if trace:
				print("  pair %s u%d chest %.3f z %.3f pf %.2f x %.0f y %.0f cut %s" % ["on" if on else "off", u, cy, fr.cam_z[0], rig._tgf_pf if "_tgf_pf" in rig else -1.0, fr.cam_x[0], fr.cam_y[0], str(fr.cut)])
		prev = fr.duplicate()
	SimCore.dispose(S)
	_tOn(false)
	return o


func _pair() -> void:
	var a: Dictionary = _pair_run(true)
	var b: Dictionary = _pair_run(false)
	ok(a.lo >= CamParams.VKEEP_TOP and a.hi <= CamParams.VKEEP_BOT, "pair: the look pair's scene: the player's chest stays inside the band on every tick (%.3f to %.3f of the height; off %.3f to %.3f)" % [a.lo, a.hi, b.lo, b.hi])
	ok(a.seen > b.seen, "pair: the frame holds the target: in the picture %d ticks of 81, against %d off" % [a.seen, b.seen])
	ok(a.cut == 0 and a.step <= STEP and a.step0 <= STEP, "pair: eased: %d cuts, largest step %.4f of the width after the staging's move (at %d; off %.4f at %d), and %.4f on it (off %.4f)" % [a.cut, a.step, a.at, b.step, b.at, a.step0, b.step0])
	ok(a.xlo >= 0.08 and a.xhi <= 0.92, "pair: the player stays inside the picture's width on every tick, the staging's move of held bodies included (%.3f to %.3f of the width; off %.3f to %.3f)" % [a.xlo, a.xhi, b.xlo, b.xhi])


func _init() -> void:
	trace = OS.get_cmdline_user_args().has("--trace")
	_s9()
	_s9(30)
	_near()
	_split()
	_change()
	_far()
	_blow()
	_keep()
	_rock()
	_freeze()
	_high()
	_pair()
	_quiet()
	if fails == 0:
		print("target_frame_check: %d checks passed" % checks)
	else:
		print("target_frame_check: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)
