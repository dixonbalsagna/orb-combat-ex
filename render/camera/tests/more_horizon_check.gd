extends SceneTree
## more-horizon (docs/camera/pending/more-horizon; pieces.moreHorizon in data/camera/swing.json, off): the higher a player flies, the more planet is in the picture under the horizon.
## The bars are the EP's of 29 December. Orb's words of 27 December: "find a way to include more visible horizon when flying at greater altitude".
##   tools/godot-run.sh --headless --path . --script res://render/camera/tests/more_horizon_check.gd [-- --planets=7,4 --today --close --slow]
## The camera is built with every setting main.gd gives its own (tools/flash/flash_worst.gd --fight holds that list against the game's, to the pixel); the switch is set here, whatever the data says.
## The heights are staged: the bodies are put there, the match stands still. --today: the switch off in both cameras: the first row must fail.
## --slow: the tilt doesn't keep up with a player's own climb, as in more-horizon-4: the climb's first two rows must fail, on each planet.
## --close: the picture goes in for all of the tilt, as before 29 December: the width row must fail with two fighters.

const PC := preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const AT: Array = [15.0, 60.0, 300.0]   # body heights over the ground where the picture is read ...
const GROWS := 0.03                     # ... and by how much of the height the planet's part grows from each to the next, at least
const LOW := 10.0                       # up to here not a number of the picture is another
const TALL := 0.80                      # a fighter at the top one is drawn at least this tall against today's picture there
const WIDE := 0.90                     # the picture is at least this wide against today's, on every tick of the flight
const CLIMB := 20.0                     # body heights a second up ...
const DIVE := 66.0                      # ... and down (pile_calm_check's dive)
const FAST := 39.7                      # body heights a second, a player's own climb flat out (the film of 29 December)
const KEEP := 0.10                      # ... all the way from 15 body heights to the top at least this share of the picture is under the horizon ...
const GAP := 30                         # ... but for this many ticks in a row
const OWN_RATE := 10.0                  # ... and the tilt goes at most this fast, degrees a second
const HOP := 9.0                        # a flown hop within two seconds tips it at most this many degrees, once forward and once back
const HOPS: Array = [14.0, 20.0, 37.0]  # body heights
const HOLD := 900                       # ticks at each height before it is read: the tilt goes 4 degrees a second

var failed := 0
var rows := 0
var today := false
var close := false
var slow := false   # --slow: the tilt doesn't keep up with a player's own climb (more-horizon-4): the climb's first row must fail


func _init() -> void:
	var planets := PackedStringArray(["7", "4"])
	for a in OS.get_cmdline_user_args():
		today = today or a == "--today"
		close = close or a == "--close"
		slow = slow or a == "--slow"
		if a.begins_with("--planets="):
			planets = a.substr(10).split(",", false)
	for p in planets:
		for two in [false, true]:
			_flight(int(p), two)
		_own(int(p))
		_hands(int(p))
	print("more_horizon_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func ok(c: bool, what: String) -> void:
	rows += 1
	if not c:
		failed += 1
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, on: bool) -> SplitRig:
	RenderTileGround.on = true   # (as main.gd sets it before it builds its camera; without it the camera knows no curve, no height tilt, no swing: the runs of 29 December)
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView") and RenderTileGround.on
	r.peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on
	r.curve = r.curve and RenderTileGround.on
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.more_horizon = on
	if close:
		r.mh_near = 1.0
		r.mh_wide = false
	r.reset(S, VW, VH)
	return r


## The way up and down, in body heights: [height, is this a tick to read, which of AT].
func _way() -> Array:
	var out: Array = []
	var h: float = 0.0
	for _t in range(120):
		out.append([0.0, -1])
	for to in [LOW - 0.5] + AT:
		while h < to:
			h = minf(h + CLIMB / 60.0, to)
			out.append([h, -1])
		for t in range(HOLD):
			out.append([h, AT.find(to) if t == HOLD - 1 else -1])
	while h > 0.0:
		h = maxf(h - DIVE / 60.0, 0.0)
		out.append([h, -1])
	for _t in range(300):
		out.append([0.0, -1])
	return out


## A player's own flight, flat out, and the same ways thrown: three cameras side by side: with it, as more-horizon-4 had it, today's.
func _own(planet: int) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 900 + planet, {"p1": false, "p2": true}, {"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "big"})
	for _t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var A = S.fighters[0]
	var x0: float = PC._tilt_flat(S, float(A.x))
	var g0: float = maxf(WorldTerrain.groundY(S, x0), WorldWater.SEA_LEVEL)
	A.rush = null
	A.stunTicks = 0
	S.dirS.ex = null
	var rs: Array = [_rig(S, not today), _rig(S, not today), _rig(S, false)]
	rs[0].mh_own = not slow
	rs[1].mh_own = false
	print("OWN FLIGHT planet %d big: %.0f round, height tilt %s, curve %s; keeps up with a climb: %s" % [planet, SimConst.W, rs[0].height_tilt, rs[0].curve, rs[0].mh_own])
	var top: Array = _fly(S, A, x0, g0, rs, _hop(300.0, 420), true)
	ok(top[0] > 400 and top[1] <= GAP, "planet %d big, flat out from 15 to 300 bh and there: at most %d ticks in a row with under %.0f in 100 of the picture under the horizon (at most %d; as more-horizon-4 %d, today %d), the least %.1f in 100, read on %d ticks" % [planet, top[1], 100.0 * KEEP, GAP, top[6], top[7], 100.0 * top[2], top[0]])
	ok(top[3] <= OWN_RATE + 0.001 and top[4] <= CamParams.HT_RATE_BACK + 0.001 and top[3] > CamParams.HT_RATE + 0.1, "... the tilt goes at most %.2f degrees a second forward (over %.0f, at most %.0f) and %.2f back (at most %.0f)" % [top[3], CamParams.HT_RATE, OWN_RATE, top[4], CamParams.HT_RATE_BACK])
	ok(top[8] == 0 and top[9] >= WIDE, "... the player is whole on every tick (cut on %d), and the picture is at least %.1f in 100 as wide as today's (at least %.0f)" % [top[8], 100.0 * top[9], 100.0 * WIDE])
	for h in HOPS:
		var o: Array = _fly(S, A, x0, g0, rs, _hop(h, 0), true)
		ok(o[5] <= HOP and o[10] <= 1 and o[3] <= OWN_RATE + 0.001 and o[4] <= CamParams.HT_RATE_BACK + 0.001 and o[11] < 0.1, "... a flown hop to %.0f bh and down again tips it %.2f degrees at most (at most %.0f; as more-horizon-4 %.2f), forward %d time(s), %.2f a second forward, %.2f back, %.2f degrees left at the end" % [h, o[5], HOP, o[12], o[10], o[3], o[4], o[11]])
	var same := 0.0
	var up_ := 0.0
	for h in [15.0, 37.0, 120.0]:
		var o: Array = _fly(S, A, x0, g0, rs, _hop(h, 0), false)
		same = maxf(same, o[13])
		up_ = maxf(up_, o[5])
	ok(same == 0.0 and up_ > 1.0, "... thrown up to 15, 37 and 120 bh the picture is more-horizon-4's to the last digit (at most %.6f off; it tips up to %.1f degrees)" % [same, up_])
	var way: Array = []
	for _t in range(120):
		way.append(0.0)
	var n: int = 0
	for _i in range(10):
		var one: Array = _hop(20.0, 0).slice(120, -300)
		n = one.size()
		way += one
	for _t in range(300):
		way.append(0.0)
	var peaks: Array = []
	var ten: Array = _fly(S, A, x0, g0, rs, way, true, peaks, n)
	var most := 0.0
	for p in peaks.slice(1):
		most = maxf(most, p)
	ok(peaks.size() == 10 and peaks[0] > 0.0 and most <= maxf(peaks[0] * 1.1, peaks[0] + 0.2) and ten[4] <= CamParams.HT_RATE_BACK + 0.001, "... ten flown hops of 20 bh, %d ticks each: the first tips it %.2f degrees, none after it more than %.2f (they don't add up), at most %.2f a second back" % [n, peaks[0] if peaks.size() > 0 else -1.0, most, ten[4]])
	SimCore.dispose(S)


## Rest, up to h body heights flat out, wait there, down as fast, rest: a height a tick.
func _hop(h: float, wait: int) -> Array:
	var out: Array = []
	for _t in range(120):
		out.append(0.0)
	var y := 0.0
	var v := 0.0
	var k: float = 1.0 - pow(0.0008, 1.0 / 60.0)   # (the match's own way to gather speed, fighter.gd's step; at full speed in one tick, as this did until horizon8, nobody flies)
	while y < h:
		v += (FAST - v) * k
		y += v / 60.0
		if wait > 0:
			y = minf(y, h)   # (the ceiling)
		out.append(y)
	if wait > 0:
		v = 0.0
	for _t in range(wait):
		out.append(h)
	while y > 0.0:   # (turning round they still rise a little, as by the pad)
		v += (-FAST - v) * k
		y = maxf(y + v / 60.0, 0.0)
		out.append(y)
	for _t in range(300):
		out.append(0.0)
	return out


## A line for the first 60 body heights of a climb: where the player is, how high the camera takes itself to be and over what ground, and what the tilt does with it.
func _way_print(what: String, S: SimState, A, r: SplitRig, h: float) -> void:
	var c: SplitFrame = r.current()
	var cx: float = float(c.cam_x[0])
	var under: float = maxf(WorldTerrain.groundY(S, cx), WorldWater.SEA_LEVEL)
	print("  WAY %s: player %.1f bh up; camera %.1f bh over its ground, %.1f bh to the side, that ground %.1f bh over the player's; picture %.1f bh wide; asks %.2f degrees, stands at %.2f, going %.2f a second; %.1f in 100 under the horizon; %s" % [what, h, (float(c.cam_y[0]) - under) / BH, SimWrap.sdx(float(A.x), cx) / BH, (under - maxf(WorldTerrain.groundY(S, A.x), WorldWater.SEA_LEVEL)) / BH, VW / (float(c.cam_z[0]) * BH), r._mh_goal, r.ht, r._ht_v, 100.0 * maxf(1.0 - PC._tilt_horizon(S, c), 0.0), "their own flight" if r._mh_stops(S, A) == "" else r._mh_stops(S, A)])


## The same climb and a hop to 37 bh by a pad: its stick and its trigger through the game's own input into the match, nobody's place written. (The rows above write
## the height and the stick themselves, and so passed over what a match has otherwise: alone in a Pile-On the camera's list holds the player twice.)
func _hands(planet: int) -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "south", true)
	hub.pad_button(7, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var su: Dictionary = hub.setup()
	su.merge({"horde": true, "intro": false, "aiLevel": "medium", "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "big"}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 900 + planet, {"p1": false, "p2": true}, su)
	var r: SplitRig = _rig(S, not today)
	r.mh_own = not slow
	var A = S.fighters[0]
	var stops: Dictionary = {}   # why it wasn't their own flight up, on the ticks of the climb from 15 bh
	var here: Dictionary = {}
	var climb: Array = [0, 0, 0, INF, 0.0]   # ticks from 15 bh to the top, under KEEP in a row, the longest such run, the least share, the most degrees a second forward
	var hop: Array = [0.0, 0.0, 0.0]         # the most tilt, the most height, the tilt it began with
	var phase: int = 0   # 0 waits, 1 up, 2 at the top, 3 down, 4 waits, 5 up to 37, 6 down, 7 done
	var since: int = 0
	var was: float = float(r.ht)
	for t in range(4000):
		if phase == 7 or S.horde.over != 0:
			break
		A.hp = A.maxhp
		var up: float = (float(A.y) - maxf(WorldTerrain.groundY(S, A.x), WorldWater.SEA_LEVEL)) / BH
		var next: bool = [t >= 90, up >= 300.0, t - since >= 60, up <= 0.1, t - since >= 180 and A.state == "free", up >= 37.0, up <= 0.1][phase]
		if next:
			phase += 1
			since = t
			if phase == 5:
				hop[2] = float(r.ht)
		var way: float = [0.0, 1.0, 0.0, -1.0, 0.0, 1.0, -1.0, 0.0][phase]
		hub.pad_stick(7, 0.0, way)   # (up is +1)
		hub.pad_trigger(7, "lt", 1.0 if way != 0.0 else 0.0)
		SimCore.step(S, [hub.intent(0), null])
		hub.consumed()
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		r.step(S, VW, VH, ev)
		if phase == 1 and up > 0.0 and up < 60.0 and t % 4 == 0:
			_way_print("by pad", S, A, r, up)
		if (phase == 1 or phase == 2) and up >= 15.0:
			var b: float = maxf(1.0 - PC._tilt_horizon(S, r.current()), 0.0)
			climb[0] += 1
			climb[1] = climb[1] + 1 if b < KEEP else 0
			climb[2] = maxi(climb[2], climb[1])
			climb[3] = minf(climb[3], b)
			climb[4] = maxf(climb[4], (float(r.ht) - was) * 60.0)
			if phase == 1:
				var why: String = r._mh_stops(S, A)
				stops[why if why != "" else "their own flight"] = int(stops.get(why if why != "" else "their own flight", 0)) + 1
				here[r._mh_here] = int(here.get(r._mh_here, 0)) + 1
		elif phase == 5 or phase == 6:
			hop[0] = maxf(hop[0], float(r.ht))
			hop[1] = maxf(hop[1], up)
		was = float(r.ht)
	print("BY PAD planet %d big: the climb's ticks by what the camera took them for: %s; players it counts: %s; reached part %d of 7" % [planet, str(stops), str(here), phase])
	ok(climb[0] > 300 and climb[2] <= GAP and climb[4] <= OWN_RATE + 0.001, "planet %d big, flown by a pad from 15 to 300 bh: at most %d ticks in a row with under %.0f in 100 of the picture under the horizon (at most %d), the least %.1f in 100, read on %d ticks; the tilt goes %.2f degrees a second at most (at most %.0f)" % [planet, climb[2], 100.0 * KEEP, GAP, 100.0 * climb[3], climb[0], climb[4], OWN_RATE])
	ok(phase == 7 and hop[1] >= 37.0 and hop[0] <= HOP, "... and a hop by the pad to %.1f bh tips it %.2f degrees at most (at most %.0f; %.2f as it began)" % [hop[1], hop[0], HOP, hop[2]])
	SimCore.dispose(S)


## [ticks read from 15 bh up to the way down, the longest run under KEEP, the least share, degrees a second forward, back, the most tilt, that run as more-horizon-4, today's,
##  ticks the player is cut, the least width against today's, times it goes forward, the tilt left, the most tilt as more-horizon-4, the most any number is off more-horizon-4's]
func _fly(S: SimState, A, x0: float, g0: float, rs: Array, way: Array, own: bool, peaks: Array = [], n: int = 0) -> Array:
	var o: Array = [0, 0, INF, 0.0, 0.0, 0.0, 0, 0, 0, INF, 0, 0.0, 0.0, 0.0]
	var gap: Array = [0, 0, 0]
	for r in rs:
		r.reset(S, VW, VH)
	var was: float = float(rs[0].ht)
	var from: float = was   # (the tilt where it last turned round)
	var fore := false
	var falls := false
	var last := 0.0
	var low: Array = [0, 0.0, 0.0]   # the longest run under KEEP, the height it ends at, the picture's width there
	for t in range(way.size()):
		var h: float = way[t]
		falls = falls or h < last
		A.x = x0
		A.vx = 0.0
		A.vy = (h - last) * BH * 60.0
		A.y = g0 + h * BH
		A.face = 1.0
		A.state = "free" if own else "launched"
		A.heldMy = (1.0 if h > last else (-1.0 if h < last else 0.0)) if own else 0.0
		last = h
		for r in rs:
			r.step(S, VW, VH, [])
		var fr: Array = [rs[0].current(), rs[1].current(), rs[2].current()]
		var ht: float = float(rs[0].ht)
		o[3] = maxf(o[3], (ht - was) * 60.0)
		o[4] = maxf(o[4], (was - ht) * 60.0)
		o[5] = maxf(o[5], ht)
		o[12] = maxf(o[12], float(rs[1].ht))
		o[13] = maxf(o[13], maxf(maxf(absf(ht - float(rs[1].ht)), absf(fr[0].cam_z[0] - fr[1].cam_z[0])), maxf(absf(fr[0].cam_y[0] - fr[1].cam_y[0]), absf(SimWrap.sdx(fr[0].cam_x[0], fr[1].cam_x[0])))))
		if own and way.size() > 1100 and A.vy > 0.0 and h < 60.0 and t % 4 == 0:
			_way_print("written", S, A, rs[0], h)
		if not fore and ht > from + 0.1:   # (a tenth of a degree: less is no tip)
			fore = true
			o[10] += 1
		elif fore and ht < from - 0.1:
			fore = false
		from = maxf(from, ht) if fore else minf(from, ht)
		was = ht
		for i in range(3):
			if h >= 15.0 and not falls:
				var b: float = maxf(1.0 - PC._tilt_horizon(S, fr[i]), 0.0)
				gap[i] = gap[i] + 1 if b < KEEP else 0
				if i == 0 and gap[0] > int(low[0]):
					low = [gap[0], h, VW / (float(fr[0].cam_z[0]) * BH)]
				if i == 0:
					o[0] += 1
					o[2] = minf(o[2], b)
				o[1 if i == 0 else 5 + i] = maxi(o[1 if i == 0 else 5 + i], gap[i])
		for q in [[0.0, 2.0], [0.0, 73.0]]:
			var at: Vector2 = DrawnPlace.at(fr[0], 0, A.x + float(q[0]), A.y, A.z, float(q[1]))
			if at.x < 0.0 or at.x > VW or at.y < 0.0 or at.y > VH:
				o[8] += 1
				break
		if rs[0].sep <= 0.0 and rs[2].sep <= 0.0:
			o[9] = minf(o[9], float(fr[2].cam_z[0]) / float(fr[0].cam_z[0]))
		if n > 0 and t >= 120 and t < 120 + 10 * n:
			if (t - 120) % n == 0:
				peaks.append(0.0)
			peaks[-1] = maxf(peaks[-1], ht)
	o[11] = was
	if own and low[0] > 0:
		print("  LOW: %d ticks in a row under %.0f in 100, up to %.1f bh, the picture %.1f bh wide there" % [low[0], 100.0 * KEEP, low[1], low[2]])
	return o


func _flight(planet: int, two: bool) -> void:
	var su: Dictionary = {"horde": not two, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "big"}
	var S := SimCore.createSim()
	SimCore.newMatch(S, 900 + planet, {"p1": false, "p2": not two}, su)
	for _t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var A = S.fighters[0]
	var B = S.fighters[1]
	var x0: float = PC._tilt_flat(S, float(A.x))
	var g0: float = maxf(WorldTerrain.groundY(S, x0), WorldWater.SEA_LEVEL)
	A.y = g0
	A.x = x0
	if two:
		B.x = SimWrap.wrap(x0 + 4.0 * BH)
		B.y = g0
	var rs: Array = [_rig(S, false), _rig(S, not today)]
	var name_: String = "planet %d big, %s" % [planet, "two fighters in one picture" if two else "one player in a Pile-On"]
	print("FLIGHT %s: generation %d, %.0f round; height tilt %s, curve %s, held at %.2f, cap %.1f, near-ground %s, lens-floor %s, pile-wider %.2f; more-horizon %s beside %s" % [name_, int(S.frame.gen) if S.frame != null else -1, SimConst.W, str(rs[1].height_tilt), str(rs[1].curve), rs[1].ht_horizon, rs[1].ht_cap, str(rs[1].near_ground), str(rs[1].lens_floor), rs[1].pile_wider, str(rs[1].more_horizon), str(rs[0].more_horizon)])
	if not rs[1].height_tilt or not rs[1].curve:
		ok(false, "%s: the height tilt is off in this data, or the camera knows no curve: nothing here counts" % name_)
		SimCore.dispose(S)
		return
	var below: Array = [[], []]
	var tall: Array = [[], []]
	var low: Array = [0, 0.0]          # ticks up to LOW on the way up, the most any number of the picture is another
	var whole: Array = [0, 0, 0]       # ticks, somebody not whole with it, the same without it
	var split: Array = [0, 0]          # ticks the picture is split with it where today's isn't, and today's own ...
	var split_at: Array = []           # ... and the heights and ticks of those
	var n_ := 0
	var tiny: Array = [0, 0]   # print only: ticks a fighter is drawn under 35 px: today, with it
	var shortest: Array = [[INF, 0.0], [INF, 0.0]]   # print only: the shortest a fighter is drawn on the whole flight, px, and where: today's, with it
	var thin: Array = [INF, 0.0, 0.0, 0.0]   # the least width against today's: [share, at what height, its width, today's]
	var down: Array = [0.0, 0.0]       # the most the tilt goes back in a tick, degrees, and forward ...
	var down0: Array = [0.0, 0.0]      # ... and today's
	var landed: Array = [-1.0, -1.0]   # the tilt as they touch the ground after the dive
	var was: Array = [0.0, 0.0]
	var been := 0.0
	for w in _way():
		var y: float = g0 + float(w[0]) * BH
		for f in ([A, B] if two else [A]):
			f.x = x0 if f == A else SimWrap.wrap(x0 + 4.0 * BH)
			f.vx = 0.0
			f.vy = (y - float(f.y)) * 60.0
			f.y = y
		A.face = 1.0
		for i in range(2):
			rs[i].step(S, VW, VH, [])
		been = maxf(been, float(w[0]))
		var fr: Array = [rs[0].current(), rs[1].current()]
		if been <= LOW:
			low[0] += 1
			low[1] = maxf(low[1], maxf(maxf(absf(SimWrap.sdx(fr[0].cam_x[0], fr[1].cam_x[0])), absf(fr[0].cam_y[0] - fr[1].cam_y[0])), maxf(absf(fr[0].cam_z[0] - fr[1].cam_z[0]), absf(fr[0].pitch - fr[1].pitch))))
		n_ += 1
		for i in range(2):
			var px: float = (DrawnPlace.at(fr[i], 0, A.x, A.y, A.z, 2.0) - DrawnPlace.at(fr[i], 0, A.x, A.y, A.z, 73.0)).length()
			tiny[i] += int(px < 35.0)
			if px < shortest[i][0]:
				shortest[i] = [px, w[0]]
		if rs[0].sep <= 0.0 and rs[1].sep <= 0.0 and float(fr[0].cam_z[0]) / float(fr[1].cam_z[0]) < thin[0]:
			thin = [float(fr[0].cam_z[0]) / float(fr[1].cam_z[0]), w[0], VW / (float(fr[1].cam_z[0]) * BH), VW / (float(fr[0].cam_z[0]) * BH)]
		split[0] += int(rs[1].sep > 0.0 and rs[0].sep <= 0.0)
		split[1] += int(rs[0].sep > 0.0)
		if rs[0].sep > 0.0 or rs[1].sep > 0.0:
			if split_at.is_empty():
				split_at = [n_, w[0], n_, w[0]]
			split_at[2] = n_
			split_at[3] = w[0]
		whole[0] += 1
		for i in range(2):
			var all_ := true
			for f in ([A, B] if two else [A]):
				for q in [[0.0, 2.0], [0.0, 73.0], [-20.0, 38.0], [20.0, 38.0]]:
					var at: Vector2 = DrawnPlace.at(fr[i], 0, f.x + float(q[0]), f.y, f.z, float(q[1]))
					all_ = all_ and at.x >= 0.0 and at.x <= VW and at.y >= 0.0 and at.y <= VH
			whole[2 - i] += int(not all_)
			var d: float = float(rs[i].ht) - float(was[i])
			var l: Array = down if i == 1 else down0
			l[0] = maxf(l[0], -d)
			l[1] = maxf(l[1], d)
			was[i] = float(rs[i].ht)
			if been >= AT[-1] and float(w[0]) == 0.0 and landed[i] < 0.0:
				landed[i] = was[i]
			if w[1] >= 0:
				below[i].append(maxf(1.0 - PC._tilt_horizon(S, fr[i]), 0.0))
				tall[i].append((DrawnPlace.at(fr[i], 0, A.x, A.y, A.z, 2.0) - DrawnPlace.at(fr[i], 0, A.x, A.y, A.z, 73.0)).length())
				print("  %s, %.0f bh up: %s: %.1f in 100 of the picture under the horizon, tilt %.1f, the fighter %.1f px tall, the picture %.1f bh wide" % [name_, w[0], "with it" if i == 1 else "today", 100.0 * below[i][-1], was[i], tall[i][-1], VW / (float(fr[i].cam_z[0]) * BH)])
	var b: Array = below[1]
	ok(b.size() == 3 and b[1] - b[0] >= GROWS and b[2] - b[1] >= GROWS, "%s: more planet under the horizon the higher they fly: %.1f, %.1f and %.1f in 100 of the height at 15, 60 and 300 bh (each at least %.0f more than the one before; today %.1f, %.1f, %.1f)" % [name_, 100.0 * b[0], 100.0 * b[1], 100.0 * b[2], 100.0 * GROWS, 100.0 * below[0][0], 100.0 * below[0][1], 100.0 * below[0][2]])
	ok(low[0] > 1000 and low[1] == 0.0, "... up to %.0f bh the picture is today's to the last digit on %d ticks (at most %.6f off)" % [LOW, low[0], low[1]])
	ok(whole[0] > 3000 and whole[1] <= whole[2] and split[0] == 0, "... everybody is whole, not on %d of %d ticks (today %d), and it splits no picture today's leaves whole: on %d ticks (today's own split: %d ticks%s)" % [whole[1], whole[0], whole[2], split[0], split[1], "" if split_at.is_empty() else ", from tick %d at %.0f bh to tick %d at %.0f bh" % split_at])
	ok(thin[0] >= WIDE and thin[0] < INF, "... the picture is never under %.0f in 100 as wide as today's: at least %.1f, at %.0f bh (%.1f bh wide against %.1f)" % [100.0 * WIDE, 100.0 * thin[0], thin[1], thin[2], thin[3]])
	print("  %s: the shortest a fighter is drawn on the whole flight: %.1f px at %.0f bh with it, %.1f px at %.0f bh today; under 35 px on %d ticks with it, %d today" % [name_, shortest[1][0], shortest[1][1], shortest[0][0], shortest[0][1], tiny[1], tiny[0]])
	ok(tall[1][2] >= TALL * tall[0][2], "... at 300 bh a fighter is drawn %.1f px tall, %.0f in 100 of today's %.1f (at least %.0f)" % [tall[1][2], 100.0 * tall[1][2] / tall[0][2], tall[0][2], 100.0 * TALL])
	ok(down[0] > 0.0 and down[0] <= CamParams.HT_RATE_BACK / 60.0 + 1.0e-6 and down[1] <= CamParams.HT_RATE / 60.0 + 1.0e-6, "... climbing and in a dive of %.0f bh a second from 300 bh the tilt goes at most %.2f degrees a second forward and %.2f back (today's limits %.0f and %.0f; today %.2f and %.2f); as they land %.1f degrees are left (today %.1f)" % [DIVE, 60.0 * down[1], 60.0 * down[0], CamParams.HT_RATE, CamParams.HT_RATE_BACK, 60.0 * down0[1], 60.0 * down0[0], landed[1], landed[0]])
	SimCore.dispose(S)
