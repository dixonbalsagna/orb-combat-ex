extends SceneTree
## launch-room-top (docs/camera/pending/launch-room-top; pieces.launchRoomTop in data/camera/swing.json, off): launch-room stays out until 10 ticks past the top.
## launch_room_check's own fights and player, three cameras on each, set as the game sets them: launch-room to the top, launch-room as it is (32 ticks), neither.
##   ... launch_room_top_check.gd -- --planet=7 --size=big --gen=3 [--old]
## --old: the first camera is today's too: the first row must fail.
## (launch_room_check's bar of 60 px isn't asked here: with pile-wider's share, which its cameras leave out, a standing body is under 60 px on 72 of 100 ticks today.)
## What launch_room_check says of itself:
## launch-room (docs/camera/pending/launch-room): one player's Pile-On, an enemy sent up that would be gone in a blink stays in the picture for half a second, and
## what it costs stays small. calm_brawl_check's own six fights, with the room and without it side by side.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/launch_room_check.gd -- [--old] [--planet=N] [--size=medium|big] [--gen=N]
## --old asks the same with the room off: the first row must fail.
## --together counts the ticks calm-sweep has the picture out with all the others, as before: the row of 45 px must fail (42, in Orb's state).
## --planet, --size and --gen: the planet as the game names it, from the game's own first start where its list has one; without them, the setup that names no
## planet, as before. The first line says which.
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const HABITS: Array = ["rest", "toward", "aims"]
const HALF := 30        # ticks: half a second
const ARMS: Array = [["to the top", true, true], ["32 ticks", true, false], ["neither", false, false]]
const WHOLE := 78.0        # B's and level 2's sends, straight up and up and away together: whole to 10 ticks past the top, of a hundred (the EP, 29 December)
const UNDER := 10.0        # a standing body under 48 px: at most this many points of a hundred ticks more than today
const VERT := 0.05         # ... its pace up or down changes by no more than this share of the width in a tick (--jump: as before, must fail on big 7)
const TRIPS := 1.05        # the picture goes out at most this many times as often
const KINDS: Array = ["X or Y", "B", "level 2", "level 3"]
const RISES: Array = [[5.0, 8.6, 12.0], [3.2, 5.4, 7.5]]   # body heights they rise at least: straight up, up and away (between Combat's figures: docs/combat/pending/launch-reach)
var sd_now: int = 0       # print only: the fight being played
var shut: Array = [[-1, 0, 0, 0], [-1, 0, 0, 0], [-1, 0, 0, 0]]   # print only, a camera: the tick its picture last came back in, its trips out, how many began within 60 ticks of that, within 120
var sends: Array = []      # [way, kind, for each camera [whole to the top and 10, whole to the end]]
var game := true
const SHORT_MOST := 8.0     # the bars: launches seen for under half a second, of a hundred ...
const LOW_MOST := 15.0      # ... near the ground, the player's middle in the bottom third, of a hundred ticks
const SMALL_MOST := 20.0    # ... a standing body under 60 px of 720, of a hundred ticks
const JOLT := 0.094        # ... the most the picture's pace may change in a tick, widths (the EP's line for a throw)
var failed := 0
var rows := 0
var arms: Array = []
var juggles := false   # whether this data has juggles, and so launches, at all


func _rig(S: SimState, on: bool, reduced: bool = true, room: bool = true) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = reduced
	r.pile_calm = true
	r.whole_body = true
	r.finish_room = room
	r.calm_brawl = on
	if game:
		RenderTileGround.on = true   # (as main.gd sets it before it builds its camera; without it the camera knows no curve, no height tilt, no swing: the runs of 29 December)
		r.swing_view = CamPlaces.piece("swingView") and RenderTileGround.on
		r.peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on
		r.curve = r.curve and RenderTileGround.on
		r.launch_director = CamPlaces.piece("launchDirector")
		r.close_brawl = CamPlaces.piece("closeBrawl")
		r.readable = CamPlaces.piece("readable")
		r.follow_through = CamPlaces.piece("followThrough")
		r.flight_reveal = CamPlaces.piece("flightReveal")
	r.pile_wider = float(CamPlaces.data().get("pileWider", 0.0)) if game else 0.0   # (off: this check compares today's rules at the camera's own size. The share has its own rows, how long an enemy sent up is seen, in pile_wider_check.)
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


## One tick of a body's drawn height: it goes out when it falls 5 in 100 under its last high, and is on its way back once it's 5 in 100 over its last low.
func _out(o: Array, tall: float) -> void:
	if o[0] == 0.0:
		o[0] = tall
	elif o[1]:
		o[0] = minf(o[0], tall)
		if tall > o[0] * 1.05:
			o[0] = tall
			o[1] = false
	else:
		o[0] = maxf(o[0], tall)
		if tall < o[0] * 0.95:
			o[0] = tall
			o[1] = true
			o[2] += 1


func _init() -> void:
	var su: Dictionary = _su(1017191)
	print("PLANET %s, size %s, generation %s, 1 player (and one row with 2), launchRoomTop %s in the data, start %s" % [str(su.get("planet", "none: the hand-made arena")), str(su.get("planetSize", "as the data has it")), str(su.get("planetGen", "as the data has it")), "on" if CamPlaces.piece("launchRoomTop") else "off", "from the game's list" if su.has("arena") else "not from the game's list"])
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	for a in ARMS:
		arms.append({"vert": 0.0, "way": 0.0, "ticks": 0, "still": 0, "cut": 0, "near": 0, "low": 0, "jolt": 0.0, "zoom": 0.0, "seen": [], "left": {}, "least": 1.0e9, "swept": 0, "least_swept": 1.0e9, "tall": 0.0, "small": 0, "tiny": 0, "out": [0.0, false, 0]})
	for sd in [1017191, 2210477, 4400003, 5550123, 6600007, 8800011]:
		_fight(sd)
	var few: Array = [0.0, 0.0, 0.0]
	for i in range(3):
		for x in arms[i].seen:
			few[i] += 100.0 * int(x < HALF) / maxf(arms[i].seen.size(), 1.0)
		print("LEFT %s: %s" % [ARMS[i][0], str(arms[i].left)])
	var a: Dictionary = arms[0]
	var n: float = maxf(a.ticks, 1.0)
	if a.seen.is_empty() and not juggles:   # (only where the data has none: with juggles on and no launch, the row below fails)
		print("launch_room_top_check: no launches: run in Orb's state (juggles are off in this data)")
		quit(0)
		return
	_told(n)
	ok(a.seen.size() >= 100 and few[0] <= SHORT_MOST, "an enemy sent up is seen for under half a second in %.1f of a hundred (at most %.0f; at 32 ticks %.1f; %d launches)" % [few[0], SHORT_MOST, few[1], a.seen.size()])
	_bar(a.near > 1500 and 100.0 * a.low / maxf(a.near, 1.0) <= LOW_MOST, "near the ground the player is in the bottom third on %.1f%% of the ticks (at most %.0f)" % [100.0 * a.low / maxf(a.near, 1.0), LOW_MOST])
	_bar(100.0 * a.small / n <= SMALL_MOST, "a standing body is under 60 px of 720 on %.1f%% of the ticks (at most %.0f), and never under %.0f, but for calm-sweep" % [100.0 * a.small / n, SMALL_MOST, a.least])
	ok(a.swept == 0 or a.least_swept >= CamParams.POC_SWEEP_R * VH - 0.1, "while calm-sweep has the picture out (%.1f%% of the ticks), a standing body is never under 35 px%s" % [100.0 * a.swept / n, " (%.1f)" % a.least_swept if a.swept > 0 else ""])
	ok(a.ticks > 0 and a.cut == 0, "the player's head and feet are in the picture on every one of %d ticks (cut on %d)" % [a.ticks, a.cut])
	ok(a.jolt <= JOLT, "the picture's pace changes by %.4f widths a tick at most (line %.3f)" % [a.jolt, JOLT])
	var trips: Array = []
	var pace: Array = []
	for x in arms:
		trips.append(x.out[2] * 3600.0 / maxf(x.ticks, 1.0))
		pace.append(x.way * 60.0 / maxf(x.ticks, 1.0))
	ok(a.vert <= VERT, "its pace up or down changes by %.4f widths a tick at most (at most %.2f; at 32 ticks %.4f)" % [a.vert, VERT, arms[1].vert])
	ok(trips[0] <= trips[1] * TRIPS, "the picture goes out %.1f times a minute (at most 5 in 100 more than at 32 ticks: %.1f; with neither %.1f)" % trips)
	ok(pace[0] <= pace[1] * 1.005, "it moves %.4f widths a second (no more than at 32 ticks: %.4f; with neither %.4f)" % pace)
	ok(a.zoom <= maxf(arms[1].zoom, arms[2].zoom) + 1.0e-6, "its size changes by %.4f a tick at most (at 32 ticks %.4f, with neither %.4f)" % [a.zoom, arms[1].zoom, arms[2].zoom])
	ok(a.least >= arms[1].least, "a standing body is never drawn smaller than today's least (%.1f px of 720; at 32 ticks %.1f), but for calm-sweep" % [a.least, arms[1].least])
	var under: Array = [100.0 * a.tiny / n, 100.0 * arms[1].tiny / maxf(arms[1].ticks, 1.0)]
	ok(under[0] <= under[1] + UNDER, "a standing body is under 48 px on %.1f of a hundred ticks (at most %.0f points over today's %.1f)" % [under[0], UNDER, under[1]])
	_same(2, "two players")
	for i in range(3):
		print("TRIPS %s: %d out; began within 60 ticks of the picture's coming back: %d, within 120: %d" % [ARMS[i][0], shut[i][1], shut[i][2], shut[i][3]])
	print("launch_room_top_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


## A bar from launch-room's count: a row with its cameras, a line with the game's.
func _bar(c: bool, what: String) -> void:
	if game:
		print("(%s) %s" % ["within" if c else "OVER", what])
	else:
		ok(c, what)


## The sends by kind, and the first row.
func _told(ticks: float) -> void:
	var all_: Array = [0, 0, 0, 0, 0]
	var way_: Array = [[0, 0], [0, 0]]
	for w in range(2):
		for k in range(4):
			var n: int = 0
			var g: Array = [0, 0, 0, 0, 0, 0]
			for s in sends:
				if s[0] != w or s[1] != k:
					continue
				n += 1
				for i in range(3):
					g[i] += int(s[2][i][0])
					g[3 + i] += int(s[2][i][1])
			print("SENDS %s, %s: %d (%.1f a minute); whole to the top and 10 ticks: %d with it, %d at 32 ticks, %d with neither; whole to the end: %d, %d, %d" % [["straight up", "up and away"][w], KINDS[k], n, n * 3600.0 / ticks, g[0], g[1], g[2], g[3], g[4], g[5]])
			if k in [1, 2]:
				all_[0] += n
				all_[1] += g[0]
				all_[2] += g[1]
				way_[w][0] += n
				way_[w][1] += g[0]
	ok(way_[0][0] >= 10 and way_[1][0] >= 10 and 100.0 * all_[1] >= WHOLE * all_[0], "B's and level 2's sends are whole to 10 ticks past the top in %.1f of a hundred (at least %.0f; at 32 ticks %.1f; straight up %d of %d, up and away %d of %d, at least 10 of each asked; %.1f a minute)" % [100.0 * all_[1] / maxf(all_[0], 1.0), WHOLE, 100.0 * all_[2] / maxf(all_[0], 1.0), way_[0][1], way_[0][0], way_[1][1], way_[1][0], all_[0] * 3600.0 / ticks])


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


## The match's setup: the planet the command line names, or none.
func _su(sd: int) -> Dictionary:
	var su: Dictionary = {"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []]}
	var named: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			named["planet"] = int(a.substr(9))
		elif a.begins_with("--size="):
			named["planetSize"] = a.substr(7)
		elif a.begins_with("--gen="):
			named["planetGen"] = int(a.substr(6))
	if named.is_empty():
		return WorldDefault.apply(su, sd, true)
	su.merge({"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	su.merge(named, true)
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	return su


func _setup(sd: int, two: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": not two}, _su(sd))
	S.out.fx.clear()
	return S


func _fight(sd: int) -> void:
	var S: SimState = _setup(sd, false)
	sd_now = sd
	for q in shut:
		q[0] = -1
	print("FIGHT seed %d planet %s round %.0f, the player starts at %.0f on ground %.0f" % [sd, str(S.frame.seed) if S.frame != null else "none", SimConst.W, S.fighters[0].x, WorldTerrain.groundY(S, S.fighters[0].x)])
	juggles = juggles or S.jugOn
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var rs: Array = []
	var last: Array = []
	var pan: Array = []
	for a in ARMS:
		var r: SplitRig = _rig(S, true)   # (calm-brawl on, as Orb's state has it)
		r.launch_room = a[1]
		r.lrt_tell = true
		r.lrt_ease = not OS.get_cmdline_user_args().has("--jump")
		r.launch_room_top = a[2] and not OS.get_cmdline_user_args().has("--old")
		rs.append(r)
		last.append(null)
		pan.append(Vector2.ZERO)
	print("CAMERA curve %s, whole-body %s, height tilt %s, lens-floor %s, near-ground %s, pile-wider %.2f, to the top %s, %s" % [str(rs[0].curve), str(rs[0].whole_body), str(rs[0].height_tilt), str(rs[0].lens_floor), str(rs[0].near_ground), rs[0].pile_wider, str(rs[0].launch_room_top), "as the game sets it" if game else "as launch_room_check sets it"])
	var fly: Dictionary = {}   # body: [the tick it left, way, kind, the tick its count to the top ends, for each camera [whole so far, the same to the end]]
	var up: Dictionary = {}   # body: for each arm [ticks seen, gone from the picture, by which edge]
	for t in range(5400):
		if S.horde.over != 0:
			break
		var P = S.fighters[0]
		var inp: SimIntent = _pad(S, 0, pad, t)
		P.hp = P.maxhp
		P.ki = maxf(P.ki, 60.0)
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, ev)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var by: int = 0 if f.hd == null or f.out or not DirFinish.sent(f) else DirHorde._tg(f, DirFinish.F_BY)
			if by % 8 != 1 or not (by / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
				if up.has(k):
					for i in range(rs.size()):
						var u: Array = up[k][i]
						arms[i].seen.append(u[0])
						if u[0] < HALF:
							var e: String = u[2] if u[1] else ("in the picture to its end" + (", out" if f.out else ""))
							arms[i].left[e] = int(arms[i].left.get(e, 0)) + 1
				up.erase(k)
				_landed(rs[0], fly, k)
				continue
			if not up.has(k):
				up[k] = []
				for i in range(rs.size()):
					up[k].append([0, false, ""])
			if DirFinish.held(f):
				continue
			var at_: int = DirHorde._tg(f, DirFinish.F_AT)
			if fly.has(k) and fly[k][0] != at_:
				_landed(rs[0], fly, k)
			if not fly.has(k) and f.vy > 0.0:
				var w: int = int(by / 8 == DirFinish.UP_AWAY)
				var rise: float = f.vy * f.vy / (2.0 * SimJuggle.G_BASE * BH)
				fly[k] = [at_, w, int(rise >= RISES[w][0]) + int(rise >= RISES[w][1]) + int(rise >= RISES[w][2]), S.tick + int(ceil(f.vy / SimJuggle.G_BASE * 60.0)) + 10, []]
				for i in range(rs.size()):
					fly[k][4].append([true, true])
			if fly.has(k) and f.state == "launched":
				for i in range(rs.size()):
					for q in [[0.0, 2.0], [0.0, 73.0], [-20.0, CamParams.CHEST], [20.0, CamParams.CHEST]]:
						var p: Vector2 = DrawnPlace.at(rs[i].current(), 0, f.x + float(q[0]), f.y, f.z, float(q[1]))
						if p.x < 0.0 or p.x > VW or p.y < 0.0 or p.y > VH:
							fly[k][4][i][1] = false
							if S.tick <= fly[k][3]:
								fly[k][4][i][0] = false
			for i in range(rs.size()):
				var at: Vector2 = DrawnPlace.at(rs[i].current(), 0, f.x, f.y, f.z, CamParams.CHEST)
				var u: Array = up[k][i]
				if not u[1] and (at.x < 0.0 or at.x > VW or at.y < 0.0 or at.y > VH):
					u[1] = true
					u[2] = "left" if at.x < 0.0 else ("right" if at.x > VW else ("top" if at.y < 0.0 else "bottom"))
				u[0] += int(not u[1])
		for i in range(rs.size()):
			var r: SplitRig = rs[i]
			var a: Dictionary = arms[i]
			if P.out or r.sep > 0.0 or r.solo_kind != "" or r.intro_active:
				last[i] = null
				continue
			var fr: SplitFrame = r.current()
			a.ticks += 1
			var tall: float = float(fr.cam_z[0]) * BH
			if r._csw_out and not OS.get_cmdline_user_args().has("--together"):   # (calm-sweep has the picture out, by its own word: its own least size, POC_SWEEP_R)
				a.swept += 1
				a.least_swept = minf(a.least_swept, tall)
			else:
				a.least = minf(a.least, tall)
			a.tall += tall
			a.small += int(tall < 60.0)
			a.tiny += int(tall < 48.0)
			var was: Array = [a.out[1], a.out[2]]
			_out(a.out, tall)
			if a.out[2] > was[1]:
				shut[i][1] += 1
				if shut[i][0] >= 0:
					shut[i][2] += int(S.tick - shut[i][0] < 60)
					shut[i][3] += int(S.tick - shut[i][0] < 120)
			elif was[0] and not a.out[1]:
				shut[i][0] = S.tick
			var feet: float = DrawnPlace.at(fr, 0, P.x, P.y, P.z, 0.0).y
			var head: float = DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.BODY_H).y
			a.cut += int(feet > VH or head < 0.0)
			if P.y - WorldTerrain.groundY(S, P.x, P.z) < 2.0 * CamParams.BODY_H:
				a.near += 1
				a.low += int((feet + head) * 0.5 > VH * 2.0 / 3.0)
			var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
			if last[i] != null and not fr.cut:
				var v := Vector2(SimWrap.sdx(last[i].x, now.x), now.y - last[i].y) * now.z / VW
				if i == 0 and (v - pan[i]).length() > 0.05:
					print("JOLT seed %d tick %d: %.4f widths; sideways %.4f, up and down %.4f; size by %.4f" % [sd_now, S.tick, (v - pan[i]).length(), v.x - pan[i].x, v.y - pan[i].y, log(now.z / last[i].z)])
				a.jolt = maxf(a.jolt, (v - pan[i]).length())
				a.vert = maxf(a.vert, absf(v.y - pan[i].y))
				a.zoom = maxf(a.zoom, absf(log(now.z / last[i].z)))
				pan[i] = v
				a.way += v.length()
				a.still += int(v.length() < 1.0e-5 and absf(now.z / last[i].z - 1.0) < 1.0e-6)
			last[i] = now
	for q in rs[0].lrt_jumps:
		print("JUMP seed %d tick %d: %+.4f widths up or down in a tick; the player's own step %+.1f units, the room's %+.1f, the follower's %+.1f; a player for the room before %s, now %s; %s%s" % [sd, q[0], q[1], q[2], q[3], q[4], str(q[5]), str(q[6]), q[7], ", in a lunge" if q[8] else ""])
	SimCore.dispose(S)


## A send is over: into the list.
func _landed(r: SplitRig, fly: Dictionary, k: int) -> void:
	if not fly.has(k):
		return
	sends.append([fly[k][1], fly[k][2], fly[k][4]])
	print("SEND seed %d, body %d, left on tick %d, %s, %s; whole to the top and 10 (tick %d): %s with it, %s at 32 ticks" % [sd_now, k, fly[k][0], ["straight up", "up and away"][fly[k][1]], KINDS[fly[k][2]], fly[k][3], str(fly[k][4][0][0]), str(fly[k][4][1][0])])
	fly.erase(k)


## Where the switch has no say, it changes nothing: the same picture tick for tick.
func _same(players: int, what: String) -> void:
	var S: SimState = _setup(3, players == 2)
	var a: SplitRig = _rig(S, true)
	var b: SplitRig = _rig(S, true)
	a.launch_room = true
	b.launch_room = true
	a.launch_room_top = true
	b.launch_room_top = false
	var pads: Array = []
	var one: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	for s in range(players):
		var p = PC.Pad.new()
		p.seat = s
		p.seed = 93 + s
		pads.append(p)
	var st: Dictionary = {}
	var other := 0
	for t in range(1500):
		SimCore.step(S, PC._roam(S, pads, st, t, 3) if players == 2 else [_pad(S, 0, one, t), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		other += int(a.current().cam_x != b.current().cam_x or a.current().cam_y != b.current().cam_y or a.current().cam_z != b.current().cam_z)
	ok(other == 0, "%s: the same picture as without it, tick for tick (1500 ticks, %d not)" % [what, other])
	SimCore.dispose(S)


## A scripted player who breaks the pack, juggles and ends every juggle with a finish straight up.
static func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.out or A.hd.phase == 7:
		return i
	var k: int = S.horde.mark[s]
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:   # a held B
		p.hold -= 1
		i.sigHeld = p.hold > 0
		if p.said == "toward":
			p.stick.x = 1.0 if dx >= 0.0 else -1.0   # it stays toward the enemy, whichever side they're on by now
		i.mx = p.stick.x
		i.my = p.stick.y
		return i
	if d > 2.0 * BH:
		i.mx = clampf(dx / maxf(d, 1.0), -1.0, 1.0)
		i.my = clampf(dy / maxf(d, 1.0), -1.0, 1.0)
	if A.hd.at != 0 or t % 7 != s:
		return i
	if not DirHorde.broken(M):
		p.n = 0
		if d < 4.0 * BH:
			i.light = (t / 7) % 3 != 0
			i.heavy = not i.light
		return i
	if p.last != k * 100000 + S.horde.felled:
		p.last = k * 100000 + S.horde.felled
		p.n = 0
		var q: float = SimRng.keyed(int(S.game.seed), "pad", t * 2 + s)
		p.want = 1 + int(q * 3.0)
		p.habit = HABITS[int(q * 977.0) % 3]
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	p.stick = Vector2(0.0, 1.0)
	p.said = p.habit   # (the habit at the press: the partner's kill can change the next one while this blow still flies)
	i.sig = true
	i.sigHeld = true
	p.hold = [2, 2, 14, 32][(t / 35) % 4]
	i.mx = p.stick.x
	i.my = p.stick.y
	return i
