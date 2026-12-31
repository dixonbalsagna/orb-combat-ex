extends SceneTree
## pile-wider (docs/camera/pending/pile-wider): under Reduce flashing the whole Pile-On view stands a steady share further out, and nothing else about it
## changes: only the finished picture is widened, and the camera decides by its own. Two cameras watch the same fights, one with the share and one without.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/pile_wider_check.gd -- [--share=0.05] [--old] [--no-tilt]
## The share is the data's own (swing.json pileWider), or 0.2 where that is 0; --share asks for another.
## --old-floor asks it with the size floor as it was until 28 December, never counting a player taller than straight on: the first row must fail in one fight at least (seed 3, two players, then).
## --old asks the same with the share at 0: the first row of every fight must fail. It needs Orb's state. Places are where the shaders draw a body (DrawnPlace).
## --no-tilt plays the horizon row with the height tilt's most at 0 degrees: that row must fail.
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const CB = preload("res://render/camera/tests/calm_brawl_check.gd")
const VW := 1280.0
const VH := 720.0
const FLOOR := 43.0      # px at 720p: nobody in the one view is drawn under this for the share's sake
const HALF := 30         # ticks: half a second
const HORIZON := 0.045   # on the small planet, 8 body heights up, the height tilt holds the horizon within this of its own number (SplitRig.ht_horizon), a share of the height: pile_calm_check's own limit ...
const SAME := 0.015       # ... and the wider picture shows it this near where the picture without it does: more than the seven starts show with the tilt (0.0124, 31 December), less than they show without it (0.0197: the EP; 0.025 would have let the fault through)
                         # tilt has to hold the horizon and not let it ride along. A player never sees the two side by side, only the way from one to the other: 18 px of 720 over the share's own 62 ticks at the most
const JOLT := 0.094      # the most the picture's pace may change in a tick, widths
var share := 0.2
var old := false
var old_floor := false
var no_tilt := false
var failed := 0
var rows := 0


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, w: float, reduced: bool) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.swing_view = CamPlaces.piece("swingView")   # (the pieces the game sets, as it does)
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flash_reduced = reduced
	r.set("pile_wider", 0.0 if old else w)
	r.set("pw_drawn", not old_floor)
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


func _init() -> void:
	if float(CamPlaces.data().get("pileWider", 0.0)) > 0.0:
		share = float(CamPlaces.data().pileWider)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--share="):
			share = float(a.substr(8))
		old = old or a == "--old"
		old_floor = old_floor or a == "--old-floor"
		no_tilt = no_tilt or a == "--no-tilt"
	if not CamPlaces.piece("pileOnCalm"):
		print("pile_wider_check: FAILED to start: it needs Orb's state (node tools/orb-state.mjs .): the calm Pile-On view is off in this data")
		quit(2)
		return
	for sd in [1017191, 2210477, 4400003]:
		_fight(sd, 1, 3600)
	for sd in [3, 11, 21, 144, 233]:
		_fight(sd, 2, 3600)
	_same("one on one, Reduce flashing on", false, true)
	_same("a Pile-On, Reduce flashing off", true, false)
	_struggle()
	_horizon()
	_sent_up()
	_switched()
	print("pile_wider_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _setup(sd: int, players: int, horde: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": players < 2}, WorldDefault.apply({"horde": horde, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []]}, sd, true))
	S.out.fx.clear()
	return S


class Play:
	var pads: Array = []
	var st: Dictionary = {}


func _inputs(S: SimState, p: Play, players: int, t: int, sd: int) -> Array:
	if p.pads.is_empty():
		for s in range(2):
			var q = PC.Pad.new()
			q.seat = s
			q.seed = 93 + s
			p.pads.append(q)
	if players == 1:
		return [PC._intent(S, p.pads[0], t), null, null, null, null]
	return PC._roam(S, p.pads, p.st, t, sd)


## How big and whole fighter f is drawn in pane p: [height px at 720p, whether his head and feet are in the picture].
func _drawn(fr: SplitFrame, p: int, f) -> Array:
	var a: Vector2 = DrawnPlace.at(fr, p, f.x, f.y, f.z, 0.0)
	var b: Vector2 = DrawnPlace.at(fr, p, f.x, f.y, f.z, CamParams.BODY_H)
	return [(a - b).length(), a.y <= VH and b.y >= 0.0 and a.x >= 0.0 and a.x <= VW]


func _fight(sd: int, players: int, ticks: int) -> void:
	var S: SimState = _setup(sd, players, true)
	var play := Play.new()
	var rs: Array = [_rig(S, share, true), _rig(S, 0.0, true)]
	var last: Array = [null, null]
	var pan: Array = [Vector2.ZERO, Vector2.ZERO]
	var way := [0.0, 0.0]
	var zway := [0.0, 0.0]
	var zmost := [0.0, 0.0]
	var jolt := [0.0, 0.0]
	var least := INF
	var most := 0.0
	var held := 0
	var one := 0
	var under := 0
	var cut := [0, 0]
	var lost := 0
	var seen := [0, 0]
	var other_split := 0
	var other_cam := 0
	var under2 := 0
	var split := 0
	var small := INF
	var small0 := INF
	for t in range(ticks):
		if S.horde.over != 0:
			break
		for s in range(players):
			S.fighters[s].hp = S.fighters[s].maxhp
			S.fighters[s].ki = maxf(S.fighters[s].ki, 60.0)
		SimCore.step(S, _inputs(S, play, players, t, sd))
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for i in range(2):
			rs[i].step(S, VW, VH, ev)
		var fr: Array = [rs[0].current(), rs[1].current()]
		other_split += int(absf(rs[0].sep - rs[1].sep) > 1.0e-9)
		other_cam += int(rs[0]._cur.cam_x != rs[1]._cur.cam_x or rs[0]._cur.cam_y != rs[1]._cur.cam_y or rs[0]._cur.cam_z != rs[1]._cur.cam_z)
		if rs[1].sep > 0.0 or rs[0].sep > 0.0:
			split += 1
			for s in range(players):
				if not S.fighters[s].out:
					var h: Array = [_drawn(fr[0], s, S.fighters[s]), _drawn(fr[1], s, S.fighters[s])]
					small = minf(small, h[0][0])
					small0 = minf(small0, h[1][0])
					under2 += int(h[0][0] < minf(FLOOR, h[1][0]) - 0.6)
					cut[0] += int(not h[0][1])
					cut[1] += int(not h[1][1])
			last = [null, null]
			continue
		if rs[0].solo_kind != "" or rs[1].solo_kind != "" or rs[0].intro_active:
			last = [null, null]
			continue
		one += 1
		var least_px := INF
		for s in range(players):
			var f = S.fighters[s]
			if f.out:
				continue
			var d: Array = [_drawn(fr[0], 0, f), _drawn(fr[1], 0, f)]
			least_px = minf(least_px, d[0][0])
			under += int(d[0][0] < minf(FLOOR, d[1][0]) - 0.6)
			for i in range(2):
				cut[i] += int(not d[i][1])
		if least_px > FLOOR + 0.5 and t > 60:
			var k: float = fr[1].cam_z[0] / fr[0].cam_z[0]
			least = minf(least, k)
			most = maxf(most, k)
		held += int(least_px <= FLOOR + 0.5)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if f.hd == null or f.out:
				continue
			var inn: Array = [false, false]
			for i in range(2):
				var q: Vector2 = DrawnPlace.at(fr[i], 0, f.x, f.y, f.z, CamParams.CHEST)
				inn[i] = q.x >= 0.0 and q.x <= VW and q.y >= 0.0 and q.y <= VH
				seen[i] += int(inn[i])
			lost += int(inn[1] and not inn[0])
		for i in range(2):
			var now := Vector3(fr[i].cam_x[0], fr[i].cam_y[0], fr[i].cam_z[0])
			if last[i] != null and not fr[i].cut:
				var v := Vector2(SimWrap.sdx(last[i].x, now.x), now.y - last[i].y) * now.z / VW
				jolt[i] = maxf(jolt[i], (v - pan[i]).length())
				pan[i] = v
				way[i] += v.length()
				var dz: float = absf(log(now.z / last[i].z))
				zway[i] += dz
				zmost[i] = maxf(zmost[i], dz)
			else:
				pan[i] = Vector2.ZERO
			last[i] = now
	var who := "seed %d, %s" % [sd, "one player" if players == 1 else "two players"]
	ok(one > 1000 and least >= 1.0 + share - 0.004 and most <= 1.0 + share + 0.004, "%s: the picture stands %.3f to %.3f times as far out, all the time (asked %.3f; %d ticks in one view, on %d of them the size floor holds it)" % [who, least, most, 1.0 + share, one, held])
	ok(under == 0, "%s: ... and in the one view nobody playing is drawn under %.0f px for it (on %d ticks)" % [who, FLOOR, under])
	ok(cut[0] <= cut[1], "%s: ... head and feet in the picture: cut on %d ticks, against %d without it" % [who, cut[0], cut[1]])
	ok(lost == 0 and seen[0] >= seen[1], "%s: ... every enemy the picture had is still in it (%d not; seen %d body-ticks, against %d)" % [who, lost, seen[0], seen[1]])
	ok(zmost[0] <= zmost[1] + 1.0e-6 and zway[0] <= zway[1] + 0.001, "%s: ... no zoom move of its own: %.3f in all and %.4f in a tick at the most, against %.3f and %.4f (e-folds)" % [who, zway[0], zmost[0], zway[1], zmost[1]])
	ok(way[0] <= way[1] and jolt[0] <= maxf(JOLT, jolt[1]), "%s: ... the picture goes %.1f widths in all, against %.1f; its pace changes by %.4f a tick at the most, against %.4f" % [who, way[0], way[1], jolt[0], jolt[1]])
	ok(other_cam == 0, "%s: ... the camera's own sums are what they were, tick for tick (%d not)" % [who, other_cam])
	if players == 2:
		ok(split > 200 and other_split == 0, "%s: ... the split opens and shuts on the same ticks, just as far (%d ticks of a split, other on %d)" % [who, split, other_split])
		ok(under2 == 0, "%s: ... in a split nobody is drawn under %.0f px for it (on %d ticks; %.0f px at the smallest, %.0f without it)" % [who, FLOOR, under2, small, small0])
	SimCore.dispose(S)


## Where the share has no say, it changes nothing: the same picture tick for tick.
func _same(what: String, horde: bool, reduced: bool) -> void:
	var S: SimState = _setup(3, 1, horde)
	var a: SplitRig = _rig(S, share, reduced)
	var b: SplitRig = _rig(S, 0.0, reduced)
	var play := Play.new()
	var other := 0
	for t in range(1500):
		var inp: Array = _inputs(S, play, 1, t, 3) if horde else [SimIntent.new(), null]
		if not horde:
			inp[0].mx = signf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)) if t % 200 < 60 else 0.0
			inp[0].light = t % 9 == 0
			inp[0].heavy = t % 97 == 0
		SimCore.step(S, inp)
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		for i in range(2):
			other += int(a.current().cam_x[i] != b.current().cam_x[i] or a.current().cam_y[i] != b.current().cam_y[i] or a.current().cam_z[i] != b.current().cam_z[i])
	ok(other == 0, "%s: the same picture as without it, tick for tick (1500 ticks, %d not)" % [what, other])
	SimCore.dispose(S)


## Reduce flashing switched on in the middle of a fight: the picture eases out, it doesn't jump.
func _switched() -> void:
	var S: SimState = _setup(1017191, 1, true)
	var a: SplitRig = _rig(S, share, false)
	var b: SplitRig = _rig(S, 0.0, false)
	var play := Play.new()
	var step := 0.0
	var was := 1.0
	var at_end := 0.0
	for t in range(400):
		if t == 200:
			a.flash_reduced = true
			b.flash_reduced = true
		SimCore.step(S, _inputs(S, play, 1, t, 3))
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		var k: float = b.current().cam_z[0] / a.current().cam_z[0]
		step = maxf(step, absf(log(k / was)))
		was = k
		at_end = k
	ok(absf(at_end - 1.0 - share) < 0.004 and step <= CamParams.POC_ZOOM_VMAX / 60.0 + 1.0e-6, "switched on in a fight: the picture eases out to %.3f times, at most %.4f a tick (e-folds; line %.4f)" % [at_end, step, CamParams.POC_ZOOM_VMAX / 60.0])
	SimCore.dispose(S)


## A beam struggle and its throw keep today's size: the share eases off for them, no faster than when the option is changed, and back after.
func _struggle() -> void:
	var S: SimState = _setup(3, 1, true)
	var r: SplitRig = _rig(S, share, true)
	var full: float = r._pw_w
	var most := 0.0
	var n: int = ceili(full * 60.0 / CamParams.POC_ZOOM_VMAX) + 1   # the ticks the share needs at its own pace: 39 at 0.12, 62 at 0.2
	var gone: Array = []
	for what in ["struggle", "throw"]:
		for t in range(2 * n):
			var was: float = r._pw_w
			r._sv_hold = what == "struggle" and t < n
			r._tw_t = 0.0 if what == "throw" and t < n else -1.0
			r._pw_tick(false)
			most = maxf(most, absf(r._pw_w - was))
			if t == n - 1 or t == 2 * n - 1:
				gone.append(r._pw_w)
	ok(full > 0.0 and gone == [0.0, full, 0.0, full] and most <= CamParams.POC_ZOOM_VMAX / 60.0 + 1.0e-9, "a beam struggle, and its throw: the share is gone %d ticks in and whole again %d ticks after, at most %.4f a tick" % [n, n, most])
	SimCore.dispose(S)


## The horizon's height in the picture as pile_calm_check's _tilt_horizon reads it (the highest ground drawn along three lines away from the camera), but along the same
## three lines of the planet for both pictures: that one takes them 0.4 of the picture's width to either side, so the wider picture was asked about other ground, and a hill there counted as its doing.
static func _line_up(S: SimState, fr: SplitFrame, places: Array) -> float:
	var best: float = 1.0e9
	var zmax: float = minf(RenderLook.FOG_FAR, SimField.R * acos(0.05))
	for xs in places:
		var g: float = maxf(WorldTerrain.groundY(S, xs), WorldWater.SEA_LEVEL)
		var zd: float = 0.0
		while zd < zmax:
			var q = PC._tilt_pt(fr, xs, g, -zd)
			if q != null and q.x >= 0.0 and q.x <= VW and q.y < best:
				best = q.y
			zd += 25.0 * (1.0 + zd / 4000.0)
	return best / VH


## The horizon on the small planet with the player 8 body heights up: the height tilt holds it, with the wider picture and without. (Until 28 December this row asked the wider picture to lift
## it. It can't: docs/camera/pending/pile-wider-print/README.md.)
## At every start the planet's list has (a match whose start lies in water moves on to the next, so any dry one can be where it is played); the worst is judged.
func _horizon() -> void:
	var su: Dictionary = WorldDefault.apply(PC.PLAYS.duplicate(true), 11762653, false)
	su["planetSize"] = "small"
	var starts: Array = []
	var own: Dictionary = WorldStarts.baked(su)
	if not own.is_empty():
		starts.append(own.arena)
		var at_own: Dictionary = su.duplicate(true)
		at_own["arena"] = own.arena
		starts.append_array(WorldStarts.after(at_own))
	var held: float = 0.0
	var dry := 0
	var apart: Array = [-1.0, ""]
	var off: Array = [-1.0, ""]
	for k in range(starts.size()):
		var g: Dictionary = _horizon_at(su, starts[k])
		var said: String = "start %d of %d: %.3f of the height from the top, against %.3f without the share" % [k + 1, starts.size(), g.at[0], g.at[1]]
		print("  HORIZON %s; tilted %.1f and %.1f degrees; the player on %.0f; %s" % [said, g.tilts[0], g.tilts[1], g.ground, "judged" if g.wet <= 0.0 else "in water (%.2f): a match moves on from it, not judged" % g.wet])
		if g.wet > 0.0:
			continue
		dry += 1
		held = g.held
		if absf(g.at[0] - g.at[1]) > apart[0]:
			apart = [absf(g.at[0] - g.at[1]), said]
		var far: float = maxf(absf(g.at[0] - g.held), absf(g.at[1] - g.held))
		if far > off[0]:
			off = [far, said]
	ok(dry >= 2 and apart[0] <= SAME and off[0] <= HORIZON, "the horizon on the small planet (%s), 8 body heights up, at %d dry starts of %d (2 at least): the two pictures at most %.4f apart (%.3f; %s), at most %.4f from the %.2f it's held at (%.3f; %s)" % [str(su.get("planet", "the seed's")), dry, starts.size(), apart[0], SAME, apart[1], off[0], held, HORIZON, off[1]])


func _horizon_at(setup: Dictionary, start: Dictionary) -> Dictionary:
	var su: Dictionary = setup.duplicate(true)
	su["arena"] = start.duplicate(true)
	var c0: String = String(su.arena.c[0])   # (a start the list doesn't know is never moved: the last bit of one figure, the same place)
	su.arena.c[0] = c0.left(-1) + ("%x" % (c0.right(1).hex_to_int() ^ 1))
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11762653, {"p1": false, "p2": true}, su)
	var wet: float = SimCore.startWet(S)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var A = S.fighters[0]
	var x0: float = PC._tilt_flat(S, float(A.x))
	var g0: float = WorldTerrain.groundY(S, x0)
	var at: Array = []
	var tilts: Array = []
	var own: Array = []      # (as the row read it until 29 December, each picture along its own lines)
	var frames: Array = []
	var held: float = 0.0
	for w in [share, 0.0]:
		A.y = g0
		var r: SplitRig = _rig(S, w, true)
		r.height_tilt = true
		r.ht_cap = 0.0 if no_tilt else CamParams.HT_CAP
		held = r.ht_horizon
		r.reset(S, VW, VH)
		for t in range(1800):   # (up in steps of 2 body heights, 6 s each, as pile_calm_check's hover)
			var y: float = g0 + 2.0 * CamParams.BODY_H * (float(maxi(t / 360 - 1, 0)) + (smoothstep(0.0, 150.0, float(t % 360)) if t >= 360 else 0.0))
			A.x = x0
			A.vx = 0.0
			A.vy = (y - float(A.y)) * 60.0
			A.y = y
			A.face = 1.0
			r.step(S, VW, VH, [])
		own.append(PC._tilt_horizon(S, r.current()))
		frames.append(r.current().duplicate())
		tilts.append(r.ht)
	var places: Array = [-0.4, 0.0, 0.4].map(func(sx): return SimWrap.wrap(float(frames[1].cam_x[0]) + sx * VW / float(frames[1].cam_z[0])))   # (the picture without the share: the wider one shows them too)
	for fr in frames:
		at.append(_line_up(S, fr, places))
	print("  each along its own lines: %.3f and %.3f; the ground on the shared lines %s, on the wider picture's own %s" % [own[0], own[1], str(places.map(func(x): return roundi(WorldTerrain.groundY(S, x)))), str([-0.4, 0.0, 0.4].map(func(sx): return roundi(WorldTerrain.groundY(S, SimWrap.wrap(float(frames[0].cam_x[0]) + sx * VW / float(frames[0].cam_z[0]))))))])
	var out: Dictionary = {"at": at, "tilts": tilts, "held": held, "wet": wet, "ground": g0}
	SimCore.dispose(S)
	return out


## An enemy sent up is seen as long as without it, and gone within half a second no more often (calm_brawl_check's fights and player, the aimed finisher on).
func _sent_up() -> void:
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	var seen: Array = [[], []]
	for sd in [1017191, 2210477, 4400003, 5550123]:
		var S: SimState = _setup(sd, 1, true)
		var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
		var rs: Array = [_rig(S, share, true), _rig(S, 0.0, true)]
		var up: Dictionary = {}   # body: [ticks seen, gone from the picture] for each camera
		for t in range(5400):
			if S.horde.over != 0:
				break
			var P = S.fighters[0]
			var inp: SimIntent = CB._pad(S, 0, pad, t)
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
			SimCore.step(S, [inp, null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for i in range(2):
				rs[i].step(S, VW, VH, ev)
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				var by: int = 0 if f.hd == null or f.out or not DirFinish.sent(f) else DirHorde._tg(f, DirFinish.F_BY)
				if by % 8 != 1 or not (by / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
					if up.has(k):
						for i in range(2):
							seen[i].append(up[k][i][0])
					up.erase(k)
					continue
				if not up.has(k):
					up[k] = [[0, false], [0, false]]
				if DirFinish.held(f):
					continue
				for i in range(2):
					var at: Vector2 = DrawnPlace.at(rs[i].current(), 0, f.x, f.y, f.z, CamParams.CHEST)
					if at.x < 0.0 or at.x > VW or at.y < 0.0 or at.y > VH:
						up[k][i][1] = true
					up[k][i][0] += int(not up[k][i][1])
		SimCore.dispose(S)
	var typ := [0, 0]
	var few := [0.0, 0.0]
	for i in range(2):
		seen[i].sort()
		typ[i] = int(seen[i][seen[i].size() / 2]) if not seen[i].is_empty() else 0
		for x in seen[i]:
			few[i] += 100.0 * int(x < HALF) / seen[i].size()
	ok(seen[0].size() >= 100 and typ[0] >= typ[1] + 1 and few[0] <= few[1], "an enemy sent up is seen %d ticks, typically, against %d, and gone within half a second in %.0f of a hundred, against %.0f (%d launches)" % [typ[0], typ[1], few[0], few[1], seen[0].size()])
