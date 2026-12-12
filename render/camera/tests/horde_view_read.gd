extends SceneTree
## A horde match through the rig (docs/camera/pending/horde-camera): Simulation's gate runs (sim/core/tools/horde_gates.gd: the host's own setup,
## the default world for the seed, the level and the seating by run number, the gate pad), with a SplitRig set as the game sets it stepped after
## each tick, as the host steps it (that tick's events, then the list drained), and the picture read.
##   godot --headless --path . --script res://render/camera/tests/horde_view_read.gd -- [--from=0] [--to=1000] [--ticks=3600] [--size=1280x720] [--trace=i] [--calm]
## Run i is seed 1000 + i at level ["easy", "medium", "hard"][i % 3], seated by (i / 3) % 4 as the gates seat it: alone (0, 1), two from the
## start (2), or a second pad joining (3; half of those leave and come back), here inside the window. Reduce flashing is on for an even i, off
## for an odd one. Every tick it reads:
##   parked  an away body (`f.out`, parked far above the fight) inside a drawn picture: none may be;
##   pack    a pack body in the fight (in it, winding up, open or reeling) within REACH of the seat it fights, outside every drawn picture:
##           at most OFF_LIMIT ticks in a row. With --calm (the rig's pile_calm switch on, docs/camera/pending/pile-on-calm) and while it acts
##           (a Pile-On with one seat in it), the rule is the calm picture's: a seat's focus enemy (SplitRig._poc_focus), in the fight within
##           REACH of that seat, outside every drawn picture at most OFF_LIMIT ticks in a row; a wind-up at a seat begun
##           outside the picture (SplitRig._poc_wind) at most WIND_LIMIT (it flies in by itself to strike); the other pack bodies, seen when they fit and never
##           chased, get no rule. Without --calm, or while the switch doesn't act (two players), the rule is as above;
##   seat    a seat in the match outside every drawn picture: at most OFF_LIMIT ticks in a row;
##   pop     each drawn pane's step a tick, of the width, cuts aside: never over POP (a picture that moves half its width at once reads as a
##           jump); the largest step and its change (the jolt) are printed against chase_rush_check's limits for a rush (0.30, 0.10).
## Then the seam: the sim held, the seats and the pack in the fight are carried together across the wrap seam (x = 0 / W) at SPEED a tick,
## from a relocation's cut, the rig stepped on each pose (render/tools/seam_sweep.gd's method), read by the same rules.
## A seat moved by the sim more than JUMP in a tick (or above SKY) is a sim find: the run's live read stops there and it is printed.
## Each run prints a RUN line; the last line is "horde_view_read: N checks passed" or the count failed. A long reading tool (about ten seconds a
## run), not a *_check.gd: it is not in CI.

const WIND_LIMIT: int = 45         # --calm: a wind-up begun outside the picture may be out this long (it flies in by itself to strike; the picture doesn't move for it)
const OFF_LIMIT: int = 15          # own_pane_check's limit: a body may be out of every picture this many ticks in a row
const REACH: float = CamParams.HORDE_REACH_BH * CamParams.BODY_H   # 600: a pack body this near the seat it fights is in reach (the pack's lanes hold it at 68 to 170)
const POP: float = 0.5            # a step a tick over this much of the width, with no cut, is a pop
const SPEED: float = 25.0         # the seam pass: units a tick (seam_sweep's) ...
const SPAN: float = 3000.0        # ... over this span centred on the seam
const PLAYS: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []]}   # the gates' (the host's own setup)
const LEVELS: Array = ["easy", "medium", "hard"]
const JUMP: float = 3000.0       # a seat moved this far in one tick, or above SKY, was sent by the sim, not flown: a sim find, and the run's read stops there
const SKY: float = 15000.0

var VW: float = 1280.0
var VH: float = 720.0
var from_i: int = 0
var to_i: int = 12
var max_ticks: int = 3600
var trace_i: int = -1
var calm: bool = false        # --calm: the rig's pile_calm switch on (the pack rule follows it, above)
var _calm_now: bool = false   # ... and whether it acts this tick ...
var _focus: Array = [-1, -1]  # ... and each seat's focus enemy ...
var _wind: Array = []         # ... and the wind-ups it brings in (SplitRig._poc_wind)
var only: Array = []   # --runs=a,b,c: these runs only
var fails: int = 0
var checks: int = 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)


## The pad's memory between ticks, a seat each (the gates' pad).
class Pad:
	var seat: int = 0
	var seed: int = 1
	var plans: Dictionary = {}
	var seen: Dictionary = {}
	var lastPress: int = -1000


static func _r(seed: int, key: String, n: int) -> float:
	return SimRng.keyed(seed, key, n)


static func _near(S: SimState, s: int):
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.phase < 1 or f.hd.phase > 5:
			continue
		var d: float = DirBands.dist(a, f)
		if d < bd:
			bd = d
			best = f
	return best


static func _odd(i: SimIntent, u: int) -> void:
	match u:
		0: i.heavy = true
		1: i.sig = true
		2: i.context = true
		3:
			i.mode = 1
			i.light = true
		4:
			i.mode = 1
			i.heavy = true
		5:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = 1
		6:
			i.rsStart = true
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		7:
			i.lightHeld = true
			i.upgrade = 1
		8: i.charge = true


## The gates' pad (sim/core/tools/horde_gates.gd `_intent`), unchanged.
static func _intent(S: SimState, p: Pad, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[p.seat]
	if a.out or a.hd.phase == 7 or a.ai != null:
		return i
	if t % 37 == 0:
		_odd(i, int(_r(p.seed, "gate.odd", t) * 9.0) % 9)
		return i
	var M = _near(S, p.seat)
	var reach: float = DirHorde.lungeReach(S)
	if M != null:
		var d: float = DirBands.dist(a, M)
		var dx: float = SimWrap.sdx(a.x, M.x)
		if d > reach * 0.7:
			i.mx = 1.0 if dx > 0.0 else -1.0
			i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
	var target = null
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.phase != 3 or S.horde.mark[k] != p.seat:
			continue
		var key: int = k * 1000003 + f.hd.at
		if not p.seen.has(key):
			p.seen[key] = t
			var how: int = 0
			if _r(p.seed, "pad.defend", key) < 0.5:
				var u: float = _r(p.seed, "pad.how", key)
				how = 1 if u < 0.6 else (2 if u < 0.8 else 3)
			p.plans[key] = [how, f.hd.at]
		if t - int(p.seen[key]) >= 12 and target == null:
			target = f
	for key in p.plans.keys():
		var pl: Array = p.plans[key]
		var due: int = int(pl[1]) - S.tick
		if due < -3:
			p.plans.erase(key)
			continue
		match int(pl[0]):
			1:
				if due <= 10:
					i.guard = true
					i.guardPress = due == 10
			2:
				if due == 4:
					i.guard = true
					i.guardPress = true
			3:
				if due == 6:
					i.dodge = true
	if i.guard or i.dodge:
		return i
	if t - p.lastPress >= 15 and M != null and (DirBands.dist(a, M) <= reach or target != null):
		p.lastPress = t
		if _r(p.seed, "pad.wide", t) < 0.1:
			return i
		if target != null:
			i.mx = 1.0 if SimWrap.sdx(a.x, target.x) > 0.0 else -1.0
		i.light = true
	return i


## Whether a body's chest is in pane p's picture, drawn there at least `share` of the pixel (own_pane_check's rule).
func _in_pane(fr: SplitFrame, f, p: int, share: float) -> bool:
	var sp: Vector2 = fr.screen_pos(p, f.x, f.y + CamParams.CHEST, float(f.z))
	if sp.x < 0.0 or sp.x > VW or sp.y < 0.0 or sp.y > VH:
		return false
	if not fr.shows(1):
		return p == 0
	var w1: float = fr.weight1(sp)
	return (w1 if p == 1 else 1.0 - w1) > share


func _seen(fr: SplitFrame, f, share: float) -> bool:
	for p in range(2):
		if (p == 0 or fr.shows(p)) and _in_pane(fr, f, p, share):
			return true
	return false


func _pos(S: SimState) -> Array:
	var o: Array = []
	for f in S.fighters:
		var rt: String = "-"
		if f.rush != null:
			rt = "rush>%d" % S.fighters.find(f.rush.tgt) if f.rush.tgt != null else "rush>pt"
		o.append("%.0f,%.0f %s %s vy %.0f" % [f.x, f.y, str(f.state), rt, f.vy])
	return o


func _rig(S: SimState, reduced: bool) -> SplitRig:
	var rig := SplitRig.new()
	rig.swing_view = CamPlaces.piece("swingView")   # (as render/core/main.gd sets it, the globe ground on)
	rig.peak_launch = CamPlaces.piece("peakLaunch")
	rig.launch_director = CamPlaces.piece("launchDirector")
	rig.close_brawl = CamPlaces.piece("closeBrawl")
	rig.readable = CamPlaces.piece("readable")
	rig.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	rig.follow_through = CamPlaces.piece("followThrough")
	rig.flight_reveal = CamPlaces.piece("flightReveal")
	rig.flat_mode = CamPlaces.flat_mode()
	rig.flash_reduced = reduced
	rig.pile_calm = calm
	rig.reset(S, VW, VH)
	return rig


## One tick's read of the picture (the rules above), into the run's counters.
func _read(S: SimState, fr: SplitFrame, prev: SplitFrame, c: Dictionary, runs: Array, last: Array) -> void:
	if fr.shows(1):
		c.split += 1
	if fr.cut:
		c.cuts += 1
	var n: int = S.fighters.size()
	for k in range(n):
		var f = S.fighters[k]
		if f.out:
			runs[k] = 0
			if _seen(fr, f, 0.0):
				c.parked += 1
				if c.parked_at == "":
					c.parked_at = "slot %d tick %d" % [k, S.tick]
			continue
		var watch: bool = false
		var wind_k: bool = false
		if k < SimHorde.seats:
			watch = true
		elif _calm_now:
			for s in range(mini(SimHorde.seats, _focus.size())):
				if int(_focus[s]) == k and f.hd.phase >= 2 and f.hd.phase <= 5 and not S.fighters[s].out and DirBands.dist(S.fighters[s], f) <= REACH:
					watch = true   # (the calm picture's rule: a seat's focus enemy ...)
			if not watch and k < _wind.size() and bool(_wind[k]):
				wind_k = true   # (... and a wind-up it brings in, with the eased join's allowance)
		elif f.hd.phase >= 2 and f.hd.phase <= 5:
			var m: int = int(S.horde.mark[k])
			watch = m >= 0 and m < SimHorde.seats and not S.fighters[m].out and DirBands.dist(S.fighters[m], f) <= REACH
		if wind_k:
			if _seen(fr, f, 0.5):
				runs[k] = 0
			else:
				runs[k] += 1
				if int(runs[k]) > int(c.wind):
					c.wind = runs[k]
					c.wind_at = "slot %d ticks %d to %d, %s sep %.2f, phase %d" % [k, S.tick - int(runs[k]) + 1, S.tick, fr.mode, fr.sep, f.hd.phase]
			continue
		if not watch:
			runs[k] = 0
			continue
		if k >= SimHorde.seats:
			c.pack_ticks += 1
		if _seen(fr, f, 0.5):
			if k >= SimHorde.seats:
				c.pack_seen += 1
			runs[k] = 0
			continue
		runs[k] += 1
		var key: String = "seat" if k < SimHorde.seats else "pack"
		if int(runs[k]) > int(c[key]):
			c[key] = runs[k]
			c[key + "_at"] = "slot %d ticks %d to %d, %s sep %.2f, phase %d, %s" % [k, S.tick - int(runs[k]) + 1, S.tick, fr.mode, fr.sep, f.hd.phase, str(f.state)]
	if prev != null and not fr.cut:
		for p in range(2):
			if p == 1 and not (fr.shows(1) and prev.shows(1)):
				last[1] = Vector2.ZERO
				continue
			var z: float = fr.cam_z[p]
			var dx: float = SimWrap.sdx(prev.cam_x[p], fr.cam_x[p])
			var s0 := Vector2(dx * z / VW, (fr.cam_y[p] - prev.cam_y[p]) * z / VW)
			var j: float = (s0 - Vector2(last[p])).length()
			if bool(c.get("in_seam", false)):
				c.seam_step = maxf(float(c.seam_step), s0.length())
			if s0.length() > float(c.step):
				c.step = s0.length()
				c.step_at = "tick %d pane %d %s" % [S.tick, p, fr.mode]
			if j > float(c.jolt):
				c.jolt = j
				c.jolt_at = "tick %d pane %d %s" % [S.tick, p, fr.mode]
			last[p] = s0
			if p == 0 and absf(prev.cam_x[0] - fr.cam_x[0]) > SimConst.W * 0.5:
				c.seam += 1
	else:
		last[0] = Vector2.ZERO
		last[1] = Vector2.ZERO


func _run(i: int) -> void:
	var lv: String = LEVELS[i % 3]
	var mode: int = (i / 3) % 4
	var seed: int = 1000 + i
	var reduced: bool = i % 2 == 0
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = lv
	su = WorldDefault.apply(su, seed, true)
	var two: bool = mode == 2
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	S.out.fx.clear()
	S.out.feed.clear()
	var joinAt: int = -1
	var leaveAt: int = -1
	var backAt: int = -1
	if mode == 3:   # the gates' draws, the times scaled into the window
		joinAt = 600 + int(_r(seed, "gate.join", 0) * 1200.0)
		if _r(seed, "gate.leave", 0) < 0.5:
			leaveAt = joinAt + 600 + int(_r(seed, "gate.leave", 1) * 600.0)
			backAt = leaveAt + 300 + int(_r(seed, "gate.leave", 2) * 300.0)
	var pads: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var rig: SplitRig = _rig(S, reduced)
	var prev: SplitFrame = null
	var last: Array = [Vector2.ZERO, Vector2.ZERO]
	var c := {"parked": 0, "parked_at": "", "pack": 0, "pack_at": "", "wind": 0, "wind_at": "", "pack_ticks": 0, "pack_seen": 0, "seat": 0, "seat_at": "", "step": 0.0, "step_at": "",
		"jolt": 0.0, "jolt_at": "", "seam": 0, "cuts": 0, "split": 0, "seam_step": 0.0, "in_seam": false}
	var runs: Array = []
	runs.resize(S.fighters.size())   # (a slot a body: nine with the fall-flight slots, five without)
	runs.fill(0)
	var was: Array = []
	for s in range(SimHorde.seats):
		was.append(Vector2(S.fighters[s].x, S.fighters[s].y))
	var sim_find: String = ""
	var t: int = 0
	while t < max_ticks:
		if t == joinAt or t == leaveAt or t == backAt:
			SimCore.toggleAI(S, 1)
		var ins: Array = [null, null, null, null, null]
		for p in pads:
			ins[p.seat] = _intent(S, p, t)
		SimCore.step(S, ins)
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		t += 1
		for s in range(SimHorde.seats):
			var P = S.fighters[s]
			var moved: float = Vector2(SimWrap.sdx(float(was[s].x), P.x), P.y - float(was[s].y)).length()
			if not P.out and was[s].y < SKY and (moved > JUMP or P.y > SKY) and sim_find == "":
				sim_find = "seat %d moved %.0f to %.0f,%.0f at tick %d" % [s, moved, P.x, P.y, S.tick]
			was[s] = Vector2(P.x, P.y)
		if sim_find != "":
			break   # (the sim sent a seat: the camera's read stops here)
		_calm_now = calm and rig._poc_on()
		_focus = rig._poc_focus.duplicate()
		_wind = rig._poc_wind.duplicate()
		_read(S, fr, prev, c, runs, last)
		if i == trace_i:
			var w: Array = []
			for k in range(S.fighters.size()):
				w.append("%d:%s%s" % [k, "out" if S.fighters[k].out else str(S.fighters[k].hd.phase), "" if S.fighters[k].out or _seen(fr, S.fighters[k], 0.5) else "!"])
			print("  %d %s sep %.2f cam %.0f,%.0f z %.3f c1 %.0f,%.0f e %.2f/%d solo %s/%d slam %d chase %d pk %s lv %d %s | %s" % [S.tick, fr.mode, fr.sep, fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.cam_x[1], fr.cam_y[1], fr.e, fr.e_slot, rig.solo_kind, rig.solo_slot, rig._slam_slot, rig.chase_slot, rig._pk_phase, rig._launch_victim, " ".join(w), " ".join(_pos(S))])
			print("     many w %s dbg %s" % [str(rig._many_w), str(rig._many_dbg)])
			print("     fx %s wp %s pull %s pzf %s pw1 %s" % [str(rig._fx), str(rig._wp_t), str(rig._many_pull), str(rig._many_pzf), str(rig._many_pw[1])])
		prev = fr.duplicate()
		if S.horde.over != 0:
			break
	# The seam: the sim held, the seats and the pack in the fight carried together across x = 0 / W, from a relocation's cut.
	if sim_find == "" and S.horde.over == 0:
		c.in_seam = true
		var ks: Array = []
		for k in range(S.fighters.size()):
			if not S.fighters[k].out:
				ks.append(k)
		var x0: Array = []
		for k in ks:
			x0.append(float(S.fighters[k].x))
		var cx: float = float(S.fighters[int(ks[0])].x)
		var base: float = SimConst.W - SPAN * 0.5 - cx
		var passes: int = int(SPAN / SPEED)
		for q in range(-60, passes + 1):
			var sh: float = base + SPEED * float(maxi(q, 0))
			for m in range(ks.size()):
				S.fighters[int(ks[m])].x = SimWrap.wrap(float(x0[m]) + sh)
			if q == -60:
				rig.cut(S)
				rig.step(S, VW, VH, [])
				prev = null
				continue
			rig.step(S, VW, VH, [])
			var fs: SplitFrame = rig.current()
			if q >= 0:
				_calm_now = calm and rig._poc_on()
				_focus = rig._poc_focus.duplicate()
				_wind = rig._poc_wind.duplicate()
				_read(S, fs, prev, c, runs, last)
			prev = fs.duplicate()
	var name: String = "run %d (seed %d, %s, %s, %s)" % [i, seed, lv, ["alone", "alone", "two", "join"][mode], "reduced" if reduced else "normal"]
	print("RUN %d %s %s %s ticks %d wave %d parked %d pack %d (%s) pack_seen %d/%d seat %d (%s) step %.3f (%s) jolt %.3f (%s) seam %d (step %.3f) cuts %d split %d%s" % [i, lv,
		["alone", "alone", "two", "join"][mode], "reduced" if reduced else "normal", t, S.horde.wave, c.parked, c.pack, c.pack_at, c.pack_seen, c.pack_ticks,
		c.seat, c.seat_at, c.step, c.step_at, c.jolt, c.jolt_at, c.seam, c.seam_step, c.cuts, c.split, (" SIMFIND " + sim_find) if sim_find != "" else ""])
	_ok(int(c.parked) == 0, "%s: an away body drawn %d ticks (%s)" % [name, c.parked, c.parked_at])
	_ok(int(c.pack) <= OFF_LIMIT, "%s: a pack body in reach out of the picture %d ticks (%s)" % [name, c.pack, c.pack_at])
	if calm:
		_ok(int(c.wind) <= WIND_LIMIT, "%s: a wind-up begun outside the picture, out of it %d ticks (%s)" % [name, c.wind, c.wind_at])
	_ok(int(c.seat) <= OFF_LIMIT, "%s: a seat out of the picture %d ticks (%s)" % [name, c.seat, c.seat_at])
	_ok(int(c.seam) > 0 and float(c.seam_step) <= POP, "%s: at the seam the picture jumped %.3f of the width (crossings %d)" % [name, c.seam_step, c.seam])
	_ok(float(c.step) <= POP, "%s: the picture jumped %.3f of the width with no cut (%s)" % [name, c.step, c.step_at])


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from_i = int(a.substr(7))
		elif a.begins_with("--to="):
			to_i = int(a.substr(5))
		elif a.begins_with("--ticks="):
			max_ticks = int(a.substr(8))
		elif a.begins_with("--runs="):
			for r in a.substr(7).split(","):
				only.append(int(r))
		elif a == "--calm":
			calm = true
		elif a.begins_with("--trace="):
			trace_i = int(a.substr(8))
		elif a.begins_with("--size="):
			var wh: PackedStringArray = a.substr(7).split("x")
			VW = float(wh[0])
			VH = float(wh[1])
	print("Horde view read, runs %d to %d, %d ticks each, %dx%d%s" % [from_i, to_i - 1, max_ticks, int(VW), int(VH), ", the calm switch on" if calm else ""])
	for i in (only if not only.is_empty() else range(from_i, to_i)):
		_run(i)
	if fails == 0:
		print("horde_view_read: %d checks passed" % checks)
	else:
		print("horde_view_read: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)
