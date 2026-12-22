extends SceneTree
## A launch in a network match, on each player's own PC (net_seat), with SplitRig.net_launch_ease off (before) and on (after). A reading, not a check: it passes nothing.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/net_launch_read.gd -- [--duel] [--pile]
## --duel: staged sends beside a building, with the projectile meeting on and in the open (the walls off), watched on the sent player's own PC, on the sender's, and
##   by each of them on one PC (those rows must read the same before and after).
## --pile: a minute of a two-seat Pile-On, both pads playing, on each seat's own PC: how many ticks the two pictures differ, and the hardest change of each.
const VW: float = 1280.0
const VH: float = 720.0
const JUMP: float = 90.0

var normal: bool = false
var ease_on: bool = true
var nowalls: bool = false     # --nowalls: the meeting without solid walls (a sent body meets a building, nothing else does)
var trace: String = ""
var only: PackedStringArray = []   # --only= rows and --who= watchers, comma lists; empty: all
var whos: PackedStringArray = []


func _rig(S: SimState, seat: int, human: int) -> SplitRig:
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView")
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = not normal
	r.net_seat = seat
	r.net_launch_ease = ease_on
	r.test_human_slot = human
	r.reset(S, VW, VH)
	return r


func _seen(fr: SplitFrame, f) -> bool:
	for pane in range(2):
		if fr.shows(pane) and DrawnPlace.shown(fr, pane, DrawnPlace.at(fr, pane, f.x, f.y, float(f.z), CamParams.CHEST)):
			return true
	return false


## The pictures' step (x, y in widths, half the zoom's change), pane by pane; NAN where there's no step to read (a cut, a pane not shown).
func _step(a: SplitFrame, b: SplitFrame, i: int) -> Vector3:
	if b.cut or not a.shows(i) or not b.shows(i) or (b.sep > 0.001 and b.e > 0.5 and b.e_slot != i) or (a.sep > 0.001 and a.e > 0.5 and a.e_slot != i):
		return Vector3(NAN, NAN, NAN)
	var z: float = b.cam_z[i]
	return Vector3(SimWrap.sdx(a.cam_x[i], b.cam_x[i]) * z / VW, (b.cam_y[i] - a.cam_y[i]) * z / VW, 0.5 * log(b.cam_z[i] / a.cam_z[i]))


const PLACES: Array = [[7, 2], [7, 1], [3, 2], [11, 2], [13, 2], [7, 3], [3, 1], [11, 1], [13, 1], [3, 3], [11, 3], [13, 3], [25, 1], [25, 2], [25, 3]]
var _site_of: Dictionary = {}   # kind + skip -> [planet, touch, building, lo, hi]


## A building of the class across the fighters' line, clear for 900 units west of its face at the send's height: [planet, touch, index, lo, hi].
func _site(kind: String, skip: int, k: float) -> Array:
	var key: String = "%s%d/%.2f" % [kind, skip, k]
	if _site_of.has(key):
		return _site_of[key]
	var left: int = skip
	for pl in PLACES:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"planet": pl[0], "touch": pl[1], "planetGen": 3, "intro": false, "horde": false, "power": true, "walls": true, "meet": true})
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			if not b.alive or WorldSettle.noTarget(b.landmark) or WorldBrunt.strengthClass(b) != {"house": 0, "low": 1, "tall": 2}[kind] or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
				continue
			var lo: float = SimBox.lo
			var hi: float = SimBox.hi
			var y: float = WorldStructures.baseY(S, b) + k * WorldStructures.curH(b)
			var clear: bool = true
			for q in range(1, 19):
				var qx: float = SimWrap.wrap(b.x + lo - 50.0 * q)
				if DirWalls.inside(S, qx, y, 0.0) != null or WorldTerrain.groundY(S, qx) > y + 40.0:
					clear = false
					break
			if not clear:
				continue
			if left == 0:
				_site_of[key] = [pl[0], pl[1], i, lo, hi]
				print("  site %s: planet %d touch %d building %d, %.0f high, %.0f wide on the line" % [key, pl[0], pl[1], i, WorldStructures.curH(b), hi - lo])
				return _site_of[key]
			left -= 1
	_site_of[key] = []
	return []


func _duel(name: String, kind: String, vx: float, vy: float, k: float, who: String, on: bool, skip: int = 0) -> Dictionary:
	var site: Array = _site(kind, skip, minf(k, 0.95))
	if site.is_empty():
		return {}
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"planet": site[0], "touch": site[1], "planetGen": 3, "intro": false, "horde": false, "power": true, "walls": on and not nowalls, "meet": on})
	var b = S.buildings[int(site[2])]
	var body: int = 0 if who == "the body" else 1
	var f = S.fighters[body]
	var g = S.fighters[1 - body]
	var base: float = WorldStructures.baseY(S, b)
	var x0: float = SimWrap.wrap(b.x + float(site[3]) - 750.0)
	var y0: float = maxf(base + k * float(b.h), WorldTerrain.groundY(S, x0) + 60.0)
	if name.begins_with("roof"):
		y0 = base + float(b.h) + 500.0
		x0 = SimWrap.wrap(b.x - 260.0)
	var hold := func() -> void:
		for q in [[f, x0], [g, SimWrap.wrap(x0 - 110.0)]]:
			q[0].x = q[1]
			q[0].y = y0
			q[0].z = 0.0
			q[0].vx = 0.0
			q[0].vy = 0.0
	hold.call()
	var human: int = -2
	var seat: int = -1
	match who:
		"the sender", "the body":
			human = 0
		"the sender's PC":
			seat = 0
			human = 0
		"the body's PC":
			seat = 1
			human = 1
	if who == "nobody":
		human = -2
	var rig: SplitRig = _rig(S, seat, human)
	for t in range(150):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		hold.call()
		rig.step(S, VW, VH, [])
	f.state = "launched"
	f.stateT = 0.0
	f.launchT = 1.0
	f.launchPower = 1.0
	f.launchBy = g
	f.aimB = -1
	f.stunTicks = 0
	f.wallZ = 0
	f.splashed = PackedInt32Array()
	f.flightHits = 0
	f.vx = vx
	f.vy = vy
	var r := {"hits": [], "jolt": 0.0, "jolt_at": "", "zj": 0.0, "pace": 0.0, "body_off": 0, "you_off": 0, "cuts": [], "end": ""}
	var you: int = 0 if who.begins_with("the sender") else body
	var prev: SplitFrame = rig.current()
	var st: Array = [Vector3(NAN, 0, 0), Vector3(NAN, 0, 0)]
	for t in range(260):
		rig.cut_why = ""
		SimCore.step(S)
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for e in ev:
			if String(e.type) == "building_hit":
				r.hits.append("%s@%d" % [String(e.text) if on else String(e.outcome), t])
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		if fr.cut:
			r.cuts.append("%s@%d" % [rig.cut_why, t])
		for i in range(2):
			var s: Vector3 = _step(prev, fr, i)
			if not is_nan(s.x):
				r.pace = maxf(r.pace, Vector2(s.x, s.y).length() * 60.0)
				if not is_nan(st[i].x):
					var j: float = Vector2(s.x - st[i].x, s.y - st[i].y).length()
					if j > r.jolt:
						r.jolt = j
						r.jolt_at = "%d" % t
					r.zj = maxf(r.zj, absf(s.z - st[i].z))
			st[i] = s
		r.body_off += 0 if _seen(fr, f) else 1
		r.you_off += 0 if _seen(fr, S.fighters[you]) else 1
		if trace != "" and (trace == " " or (name + " " + who).begins_with(trace)):
			print("   %3d on %s body %.0f,%.0f v %.0f,%.0f %s sender %.0f,%.0f %s cam %.0f,%.0f z %.3f sep %.2f e %.2f solo %s/%s step %.4f,%.4f" % [t, on, f.x, f.y, f.vx, f.vy, f.state, g.x, g.y, g.state, fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.sep, fr.e, rig.solo_kind, rig.solo_phase, st[0].x, st[0].y])
			print("        rig mx %.0f my %.0f mz %.3f lead %.0f ant %.2f st %.2f scape %.2f/%s bc %s %.0f pk %s want %s wide %.2f turn %.2f rd %.2f lg %d pace %.3f" % [rig._mx, rig._my, rig._mz, rig._mlead, rig._ant_w, rig._st_w, rig._scape_w, rig._scape_side, rig._bc_on, rig._bcx, rig._pk_phase, rig.split_wanted, rig._wide_t, rig._turn_t, rig._rd_rel, rig._lg_slot, rig._pc_zoom])
		prev = fr
	r.end = f.state
	return r


func _initialize() -> void:
	nowalls = true
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.has("--duel"):
		_sends()
	if a.has("--pile"):
		_same_pile()
	quit(0)


func _sends() -> void:
	for row in [["through, faster", "house", 4200.0, 0.0, 0.45, 1], ["through a house", "house", 3000.0, 0.0, 0.45, 0], ["bounce, fast", "tall", 2600.0, 0.0, 0.2, 0], ["embed", "low", 2300.0, 0.0, 0.4, 0], ["roof", "low", 500.0, -400.0, 1.0, 0]]:
		for who in ["the body's PC", "the sender's PC", "the body", "the sender"]:
			for m in [true, false]:
				var o: PackedStringArray = []
				for q in [false, true]:
					ease_on = q
					var d: Dictionary = _duel(row[0], row[1], row[2], row[3], row[4], who, m, row[5])
					if d.is_empty():
						o.append("no site")
						continue
					o.append("jolt %.3f at %s zoom %.4f pace %.2f body off %d you off %d" % [d.jolt, d.jolt_at, d.zj, d.pace, d.body_off, d.you_off])
				print("%-16s %-16s %s: before %s | after %s" % [row[0], who, "meet" if m else "open", o[0], o[1]])


func _same_pile() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"planet": 7, "touch": 3, "planetGen": 3, "intro": false, "horde": true, "power": true, "dash": true, "slip": true, "kick": true, "v2": [true, true], "walls": false, "meet": true, "juggle": true})
	var R: Array = []
	for q in range(4):   # seat 0 before, after, seat 1 before, after
		ease_on = q % 2 == 1
		R.append(_rig(S, q >> 1, q >> 1))
	var prev: Array = [null, null, null, null]
	var st: Array = [null, null, null, null]
	var hard: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	var differ: Array = [0, 0]
	var mem: Dictionary = {}
	var n: int = 0
	for t in range(3600):
		for s in range(2):
			S.fighters[s].hp = S.fighters[s].maxhp
			S.fighters[s].ki = 100.0
		SimCore.step(S, [_pad(S, 0, t, mem), _pad(S, 1, t, mem), null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		var F: Array = []
		for q in range(4):
			R[q].step(S, VW, VH, ev.duplicate())
			var fr: SplitFrame = R[q].current()
			F.append(fr)
			if prev[q] != null:
				var s: Vector3 = _step(prev[q], fr, 0)
				if t > 60 and st[q] != null and not is_nan(s.x) and not is_nan(st[q].x):
					hard[q] = maxf(hard[q], Vector2(s.x - st[q].x, s.y - st[q].y).length())
				st[q] = s
			prev[q] = fr
		for s in range(2):
			var x: SplitFrame = F[2 * s]
			var y: SplitFrame = F[2 * s + 1]
			if x.cam_x != y.cam_x or x.cam_y != y.cam_y or x.cam_z != y.cam_z or x.sep != y.sep or x.e != y.e:
				differ[s] += 1
		n += 1
		if S.horde.over != 0:
			break
	for s in range(2):
		print("pile-on, seat %d's own PC: %d ticks, the picture differs on %d; hardest change before %.4f, after %.4f" % [s, n, differ[s], hard[2 * s], hard[2 * s + 1]])


func _pad(S, s: int, t: int, mem: Dictionary) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[s]
	var key: String = "rs%d" % s
	if mem.has(key):
		i.rsRelease = true
		i.rsDir = int(mem[key])
		mem.erase(key)
		return i
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd == null or not ((f.hd.phase >= 1 and f.hd.phase <= 5) or DirHorde._jugOk(f)):
			continue
		var d: float = DirBands.dist(a, f) - (2000.0 if DirHorde.broken(f) else 0.0)
		if d < bd:
			bd = d
			best = f
	if best == null:
		return i
	var dx: float = SimWrap.sdx(a.x, best.x)
	var dd: float = DirBands.dist(a, best)
	if dd > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((best.y - a.y) / 400.0, -1.0, 1.0)
	if dd > DirHorde.lungeReach(S) or (t + s * 5) % 10 != 0:
		return i
	var n: int = int(mem.get("n%d" % s, 0))
	mem["n%d" % s] = n + 1
	match n % 5:
		0, 3:
			i.light = true
		1:
			i.heavy = true
		2:
			i.sig = true
		4:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = SimStrikeRead.DOWN
			mem[key] = SimStrikeRead.DOWN
	return i
