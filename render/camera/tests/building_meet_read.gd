extends SceneTree
## What the picture does when a body meets a building (walls and the projectile meeting on: ADR 0015, docs/architecture/projectile-meet.md).
## A reading, not a check: it passes nothing. Reduce flashing on unless --normal; 1280 by 720; the data's own camera pieces.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/building_meet_read.gd -- [--duel] [--stage] [--pile] [--over] ...
## --duel: staged sends in a duel: through a house, through it faster, off a low tower, stuck in it, off a tall one, a stop, a glance, down onto a roof; each
##   with who watches: nobody (computer against computer), the sender, the body, and each of them on their own PC (net_seat). Under each, the
##   same send with the walls and the meeting off. --only=<rows> --who=<watchers> (comma lists, the rows without their commas); --trace= prints ticks.
## --stage: seat 0 of a Pile-On sent into a face, through a house, or put out of a building in the tick; their PC, the partner's, one screen.
## --pile: a two-seat Pile-On beside a building, both pads playing, on three rigs, the walls and the meeting on and off (--from= --to= --ticks=):
##   every building_hit and every one-tick place change of a body, and the pictures' hardest change within 30 ticks. --trace=jumps, --trace=violent.
## --nowalls: in all of these, the meeting on and the walls off.
## --over: how far a closing rush that arcs over a building (DirWalls._over) lifts a body in one tick, in a Pile-On and in a duel.
const VW: float = 1280.0
const VH: float = 720.0
const JUMP: float = 90.0

var normal: bool = false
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
	if b.cut or not a.shows(i) or not b.shows(i) or (b.sep > 0.001 and b.e > 0.5 and b.e_slot != i) or (a.sep > 0.001 and a.e > 0.5 and a.e_slot != i):   # (one view draws pane 0, whoever's shot has it)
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


func _duels() -> void:
	var rows: Array = [
		["through a house", "house", 3000.0, 0.0, 0.45, 0],
		["through, faster", "house", 4200.0, 0.0, 0.45, 1],
		["bounce, low", "low", 1800.0, 0.0, 0.4, 0],
		["embed", "low", 2300.0, 0.0, 0.4, 0],
		["bounce", "tall", 1500.0, 0.0, 0.2, 0],
		["bounce, fast", "tall", 2600.0, 0.0, 0.2, 0],
		["stop", "tall", 700.0, 100.0, 0.2, 0],
		["glance", "tall", 900.0, 1400.0, 0.1, 0],
		["roof", "low", 500.0, -400.0, 1.0, 0],
	]
	print("duel: the send, who watches: with the meeting | without it")
	for q in rows:
		if not only.is_empty() and not only.has(String(q[0]).replace(",", "")):
			continue
		for who in ["nobody", "the sender", "the body", "the sender's PC", "the body's PC"]:
			if not whos.is_empty() and not whos.has(who):
				continue
			var a: Dictionary = _duel(q[0], q[1], q[2], q[3], q[4], who, true, q[5])
			if a.is_empty():
				print("%s: no such building on the line" % q[0])
				break
			var c: Dictionary = _duel(q[0], q[1], q[2], q[3], q[4], who, false, q[5])
			var out: PackedStringArray = []
			for r in [a, c]:
				out.append("jolt %.3f at %s zoom %.4f pace %.2f body off %d you off %d cuts %s hits %s" % [r.jolt, r.jolt_at, r.zj, r.pace, r.body_off, r.you_off, ",".join(r.cuts), ",".join(r.hits)])
			print("%-16s %-16s %s\n%-33s | %s" % [q[0], who, out[0], "", out[1]])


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


## A seat's picture in Pile-On when their own body meets a building: seat 0 beside a building across the line, sent into it as a pack blow sends
## them (a point rush), or found inside one and put out in the tick (DirWalls.tick). Two rigs: that player's PC and the partner's; and one screen.
func _stage() -> void:
	print("pile-on, staged on seat 0 (their own PC | the partner's PC | one screen): hardest change of the picture, pace, off the picture")
	for q in [["sent into a tall face", "tall", 1500.0], ["sent into a low face", "low", 1800.0], ["sent through a house", "house", 2400.0], ["sent, the open", "open", 1500.0], ["put out sideways", "pop", 0.0], ["put out onto the roof", "popup", 0.0]]:
		var kind: String = String(q[1])
		if nowalls and kind in ["pop", "popup"]:
			continue   # (only the walls put a body out)
		var site: Array = _site("low" if kind in ["open", "pop", "popup"] else kind, 0, 0.3)
		if site.is_empty():
			print("  %s: no such building" % q[0])
			continue
		var on: bool = kind != "open"
		var S := SimCore.createSim()
		SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": site[0], "touch": site[1], "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "juggle": true, "walls": on and not nowalls, "meet": on})
		var b = S.buildings[int(site[2])]
		var f = S.fighters[0]
		var g = S.fighters[1]
		var x0: float = SimWrap.wrap(b.x + float(site[3]) - 420.0)
		var y0: float = WorldStructures.baseY(S, b) + 0.3 * WorldStructures.curH(b)
		if kind == "pop" or kind == "popup":   # he settles inside it with the walls off, then they come on: the tick that puts him out is all that's read
			S.wallsOn = false
			S.meetOn = false
			x0 = SimWrap.wrap(b.x + float(site[3]) + (110.0 if kind == "pop" else 0.5 * (float(site[4]) - float(site[3]))))
			if kind == "popup":
				y0 = WorldStructures.baseY(S, b) + WorldStructures.curH(b) - 90.0
		var place := func() -> void:
			for w in [[f, x0], [g, SimWrap.wrap(x0 - 260.0)]]:
				w[0].x = w[1]
				w[0].y = maxf(y0, WorldTerrain.groundY(S, w[1]) + 40.0)
				w[0].vx = 0.0
				w[0].vy = 0.0
				w[0].hp = w[0].maxhp
		place.call()
		var rigs: Array = [_rig(S, 0, 0), _rig(S, 1, 1), _rig(S, -1, -2)]
		for t in range(240):
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
			S.out.fx.clear()
			S.out.feed.clear()
			place.call()
			for rg in rigs:
				rg.step(S, VW, VH, [])
		f.stunTicks = 0
		if kind == "pop" or kind == "popup":
			S.wallsOn = true
			S.meetOn = true
		else:
			var r2 := SimState.Rush.new()
			var secs: float = 0.6
			r2.px = SimWrap.wrap(f.x + float(q[2]) * secs)
			r2.py = f.y
			r2.pz = f.z
			r2.end = S.T + secs
			r2.set("send", true)   # a blow's send: with the walls off only a send meets (Rush.send, where the core has it)
			f.rush = r2
		var out: Array = [[0.0, 0.0, 0, -1], [0.0, 0.0, 0, -1], [0.0, 0.0, 0, -1]]
		var prev: Array = [rigs[0].current(), rigs[1].current(), rigs[2].current()]
		var st: Array = [Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, 0)]
		var hits: PackedStringArray = []
		for t in range(150):
			f.hp = f.maxhp
			var bx: float = f.x
			var by: float = f.y
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for e in ev:
				if String(e.type) == "building_hit":
					hits.append("%s@%d" % [String(e.text), t])
			var moved: float = Vector2(SimWrap.sdx(bx, f.x), f.y - by).length()
			if moved > 40.0 and f.rush == null:
				hits.append("moved %.0f@%d" % [moved, t])
			for i in range(3):
				rigs[i].step(S, VW, VH, ev.duplicate())
				var fr: SplitFrame = rigs[i].current()
				var s: Vector3 = _step(prev[i], fr, 0)
				if not is_nan(s.x) and not is_nan(st[i].x):
					var j: float = Vector2(s.x - st[i].x, s.y - st[i].y).length()
					if j > float(out[i][0]):
						out[i][0] = j
						out[i][3] = t
					out[i][1] = maxf(out[i][1], Vector2(s.x, s.y).length() * 60.0)
				if trace != "" and i == 0 and String(q[0]).begins_with(trace):
					print("   %3d body %.0f,%.0f %s cam %.0f,%.0f z %.3f step %.4f,%.4f" % [t, f.x, f.y, f.state, fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], s.x, s.y])
				st[i] = s
				out[i][2] += 0 if _seen(fr, S.fighters[1 if i == 1 else 0]) else 1
				prev[i] = fr
		var words: PackedStringArray = []
		for i in range(3):
			words.append("%.3f at %d, pace %.2f, off %d" % [out[i][0], out[i][3], out[i][1], out[i][2]])
		print("  %-24s %s   %s" % [q[0], " | ".join(words), ", ".join(hits)])


func _pile(from: int, to: int, ticks: int) -> void:
	for on in ([true] if trace == "violent" else [true, false]):
		var names: Array = ["player one's PC", "player two's PC", "one screen"]
		var R: Array = []
		for i in range(3):
			R.append({"ev": {}, "hard": 0, "viol": 0, "near": 0, "off": 0, "max": 0.0, "max_at": "", "list": []})
		var mins: float = 0.0
		var outs: Dictionary = {}
		for sd in range(from, to):
			var site: Array = _site(["low", "house", "tall"][sd % 3], 0, 0.3)   # the fight starts beside a building across the line, so there are walls to meet
			var S := SimCore.createSim()
			SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": site[0], "touch": site[1], "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "juggle": true, "walls": on and not nowalls, "meet": on})
			for k in range(2):
				S.fighters[k].x = SimWrap.wrap(S.buildings[int(site[2])].x + float(site[3]) - 400.0 - 200.0 * k)
				S.fighters[k].y = maxf(WorldTerrain.groundY(S, S.fighters[k].x) + 40.0, WorldStructures.baseY(S, S.buildings[int(site[2])]) + 60.0)
			var rigs: Array = [_rig(S, 0, 0), _rig(S, 1, 1), _rig(S, -1, -2)]
			var mem: Dictionary = {}
			var prev: Array = [null, null, null]
			var st: Array = [Vector3(NAN, 0, 0), Vector3(NAN, 0, 0), Vector3(NAN, 0, 0)]
			var evs: Array = []   # [tick, what, seat or -1]
			var log3: Array = [[], [], []]   # jolts by tick
			var last_hard: Array = [-99, -99, -99]
			var px: PackedFloat64Array = PackedFloat64Array()
			for t in range(ticks):
				for q in range(2):
					S.fighters[q].hp = S.fighters[q].maxhp
					S.fighters[q].ki = 100.0
				px.resize(S.fighters.size() * 2)
				for k in range(S.fighters.size()):
					px[k * 2] = S.fighters[k].x
					px[k * 2 + 1] = S.fighters[k].y
				SimCore.step(S, [_pad(S, 0, t, mem), _pad(S, 1, t, mem), null, null, null])
				var ev: Array = S.out.fx.duplicate()
				S.out.fx.clear()
				S.out.feed.clear()
				for e in ev:
					if String(e.type) == "building_hit":
						var w: String = String(e.text) if on else String(e.outcome)
						evs.append([t, w, int(e.actor)])
						outs[("seat " if int(e.actor) < 2 else "pack ") + w] = int(outs.get(("seat " if int(e.actor) < 2 else "pack ") + w, 0)) + 1
				for k in range(2):
					var f = S.fighters[k]
					var d: float = Vector2(SimWrap.sdx(px[k * 2], f.x), f.y - px[k * 2 + 1]).length()
					if d > JUMP and d > 1.6 * Vector2(f.vx, f.vy).length() / 60.0 and f.rush == null:
						evs.append([t, "jump %.0f" % d, k])
						if trace == "jumps":
							print("   jump seed %d tick %d seat %d: %.0f units (%.0f, %.0f), %s" % [sd, t, k, d, SimWrap.sdx(px[k * 2], f.x), f.y - px[k * 2 + 1], f.state])
						outs["seat jump"] = int(outs.get("seat jump", 0)) + 1
				for i in range(3):
					var rig: SplitRig = rigs[i]
					rig.step(S, VW, VH, ev.duplicate())
					var fr: SplitFrame = rig.current()
					var worst: float = 0.0
					if prev[i] != null:
						var s: Vector3 = _step(prev[i], fr, 0)
						if not is_nan(s.x) and not is_nan(st[i].x):
							worst = Vector2(s.x - st[i].x, s.y - st[i].y).length()
						st[i] = s
					log3[i].append(worst)
					if worst * 60.0 > 0.5 and t - int(last_hard[i]) > 10:
						R[i].viol += 1
						last_hard[i] = t
						if trace == "violent":
							var who: String = ""
							for k in range(2):
								var w0 = S.fighters[k]
								who += " | seat %d %s (%.0f, %.0f) v (%.0f, %.0f) moved (%.0f, %.0f) out %s hd %d" % [k, w0.state, w0.x, w0.y, w0.vx, w0.vy, SimWrap.sdx(px[k * 2], w0.x), w0.y - px[k * 2 + 1], w0.out, int(w0.hd.phase)]
							print("   violent %s seed %d tick %d: %.3f z %.3f cam %.0f,%.0f solo '%s' sep %.2f calm %s snap %.2f s ago cut %s mode %s wave %d%s" % [names[i], sd, t, worst, fr.cam_z[0], fr.cam_x[0], fr.cam_y[0], rig.solo_kind, rig.sep, rig._poc_ok, rig.time - rig.poc_snap_t, rig._cut_now, fr.mode, int(S.horde.wave), who])
					if worst > float(R[i].max) and t > 60:
						R[i].max = worst
						R[i].max_at = "seed %d tick %d" % [sd, t]
					if i < 2 and not _seen(fr, S.fighters[i]):
						R[i].off += 1
					elif i == 2 and not (_seen(fr, S.fighters[0]) and _seen(fr, S.fighters[1])):
						R[i].off += 1
					prev[i] = fr
				if S.horde.over != 0:
					break
			mins += float(log3[0].size()) / 3600.0
			for e in evs:
				for i in range(3):
					var m: float = 0.0
					for u in range(int(e[0]), mini(int(e[0]) + 31, log3[i].size())):
						m = maxf(m, log3[i][u])
					var key: String = ("pack " if int(e[2]) >= 2 else ("you " if int(e[2]) == i else "partner ") if i < 2 else "seat ") + String(e[1]).split(" ")[0]
					var g: Array = R[i].ev.get(key, [0, 0.0, 0.0, ""])
					g[0] += 1
					g[1] += m
					if m > float(g[2]):
						g[2] = m
						g[3] = "seed %d tick %d" % [sd, int(e[0])]
					R[i].ev[key] = g
		print("pile-on, walls and meeting %s: %.1f minutes, meetings %s" % ["ON" if on else "OFF", mins, str(outs)])
		for i in range(3):
			print("  %-16s violent changes %.1f a minute, hardest %.3f (%s), a player off the picture %d ticks" % [names[i], float(R[i].viol) / maxf(mins, 1e-6), R[i].max, R[i].max_at, R[i].off])
			for k in R[i].ev:
				var g: Array = R[i].ev[k]
				print("      %-18s %4d, hardest change within 30 ticks: mean %.4f most %.4f (%s)" % [k, g[0], float(g[1]) / float(g[0]), g[2], g[3]])


## A closing rush that arcs over a building (DirWalls._over): how far it lifts a body in one tick.
func _over_read() -> void:
	for mode in ["pile", "duel"]:
		var n: int = 0
		var big: Dictionary = {}
		var worst: Array = []
		var mins: float = 0.0
		for sd in range(1, 7):
			var site: Array = _site(["low", "house", "tall"][sd % 3], 0, 0.3)
			var S := SimCore.createSim()
			if mode == "pile":
				SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": site[0], "touch": site[1], "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "juggle": true, "walls": not nowalls, "meet": true})
			else:
				SimCore.newMatch(S, sd, {"p1": true, "p2": true}, {"intro": false, "planet": site[0], "touch": site[1], "planetGen": 3, "power": true, "walls": not nowalls, "meet": true})
			for k in range(2):
				S.fighters[k].x = SimWrap.wrap(S.buildings[int(site[2])].x + float(site[3]) - 400.0 - 200.0 * k)
				S.fighters[k].y = maxf(WorldTerrain.groundY(S, S.fighters[k].x) + 40.0, WorldStructures.baseY(S, S.buildings[int(site[2])]) + 60.0)
			var mem: Dictionary = {}
			for t in range(2400):
				var py: Array = [S.fighters[0].y, S.fighters[1].y]
				for q in range(2):
					S.fighters[q].hp = S.fighters[q].maxhp
				SimCore.step(S, [_pad(S, 0, t, mem), _pad(S, 1, t, mem), null, null, null] if mode == "pile" else [null, null])
				S.out.fx.clear()
				S.out.feed.clear()
				mins += 1.0 / 3600.0
				for k in range(2):
					var f = S.fighters[k]
					var up: float = f.y - float(py[k])
					if f.rush != null and up > 200.0:
						n += 1
						for lim in [200, 500, 1000, 5000]:
							if up > lim:
								big[lim] = int(big.get(lim, 0)) + 1
						var r = f.rush
						worst.append([up, "seed %d tick %d seat %d: up %.0f to %.0f, rush of %.0f ticks over %.0f units, %.0f along it" % [sd, t, k, up, f.y, r.dur * 60.0, absf(SimWrap.sdx(r.x0, r.tgt.x if r.tgt != null else r.px)), absf(SimWrap.sdx(r.x0, f.x))]])
				if (mode == "pile" and S.horde.over != 0) or S.game.ko != null:
					break
		worst.sort_custom(func(a, b): return a[0] > b[0])
		print("%s, walls and meeting on: %.1f minutes; one-tick lifts in a closing rush, over 200, 500, 1000, 5000 units: %s" % [mode, mins, str(big)])
		for w in worst.slice(0, 8):
			print("   ", w[1])


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var o := {"from": 1, "to": 5, "ticks": 3600}
	for s in a:
		if s.begins_with("--trace="):
			trace = s.substr(8) if s.length() > 8 else " "
		if s.begins_with("--only="):
			only = s.substr(7).split(",")
		if s.begins_with("--who="):
			whos = s.substr(6).split(",")
		for k in o:
			if s.begins_with("--%s=" % k):
				o[k] = int(s.split("=")[1])
	normal = a.has("--normal")
	nowalls = a.has("--nowalls")
	print("building meet read: Reduce flashing %s%s" % ["off" if normal else "on", ", the walls off in every row" if nowalls else ""])
	if a.has("--over"):
		_over_read()
	if a.has("--duel"):
		_duels()
	if a.has("--stage"):
		_stage()
	if a.has("--pile"):
		_pile(o.from, o.to, o.ticks)
	quit(0)
