extends SceneTree
## throw-open (docs/camera/pending/throw-open): the thrown body stays in its own view through its first turn when the stick's throw along the ground
## (Combat's, data/director/stick.json fullSend.groundThrow; forced on here) is made at tier 3 or 4;
## from tier 2 his slide is framed, with the ground under him and his trench behind him in his pane; and nothing else changes.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/throw_open_check.gd -- [--read] [--planet=7] [--more-trench]
## Real presses beside a standing rival, on every open spot of the planet, both ways. --read prints the picture tick by tick.

const VW: float = 1280.0
const VH: float = 720.0
const LIMIT: float = 0.094   # the hardest the picture's speed changes in a tick, widths: today's hardest throw between two people when this was set (the EP, 2026-12-22)
const GROUND: float = 0.2    # the slide: at least this share of the height is ground under him ...
const TRENCH: float = 4.0    # ... and at least this many body heights of his trench are in view behind him (or all there is of it yet) ...
const SLIDE_AT: int = 6      # ... from this many ticks after the touch until he stops (tier 2: from the split's opening, which stays when it was)
const FEW: int = 5           # ... but for this many ticks of a throw (a skip over a dip, the split still opening)
const SLIGHT: float = 0.5    # his trench: a tick that shows him up to this many body heights less of it than asked is a slight one, and isn't counted in FEW ...
const SLIGHT_FEW: int = 12   # ... but there are at most this many short ticks of either sort (a fifth of a second)
const HOLE_AT: int = 17      # a throw out of a crater: first he climbs its side, and the ground under him is the hole's; asked from this many ticks after the touch ...
const HOLE_TRENCH: float = 3.0   # ... and for this much trench (main's own settings, tier 4: the side sends his picture up as fast as he goes, and it shows 3.2 for a dozen ticks; Orb's settings 3.8)
const HELD: int = 5          # ... and not for this many ticks after the sim holds him still for a tick at speed: going over a crest he stands for one tick (0 of 78 units, tier 4, x 26400,
                             # 26 ticks after the touch, main's own settings) while his picture is already moving, and it slides past him by a body height. That is his step, not the
                             # picture's place, and in Orb's settings the same hold comes later and slower and costs nothing. How many ticks were left out is printed
const AIR: float = 3.0       # ... nor while he is this many body heights off the ground: a throw that flies out of a hole has no trench under him (World's rule lets it fly that high)
const TURN: int = 25         # the first turn: ticks after the release

var passed: int = 0
var failed: int = 0
var planet: int = 7


var more: float = 0.0        # --more-trench: a body height more of his trench is asked than there is room for: the rows of his slide must fail
var caught: int = 0          # throws whose slide without the camera's help is short by these same rules


func _ok(good: bool, what: String) -> void:
	if good:
		passed += 1
		print("  ok: %s" % what)
	else:
		failed += 1
		print("  FAILED: %s" % what)


func _rig(S: SimState, human: int, seat: int, red: bool, on: bool) -> SplitRig:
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
	r.flash_reduced = red
	r.pile_calm = true
	r.calm_two = true
	r.lunge_gentle = 0
	r.net_seat = seat
	r.test_human_slot = human
	r.throw_open = on
	r.reset(S, VW, VH)
	return r


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


func _match(seed_: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## A match begun as the game begins one (World's baked start, the entrance skipped): both stand in the hole they landed in, and the throw starts there.
func _hole_match() -> SimState:
	WorldStarts.data()["enabled"] = true
	var su: Dictionary = {"horde": false, "intro": "skip", "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium"}
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var none := SimIntent.new()
	for k in range(1200):
		SimCore.step(S, [none, none])
		S.out.fx.clear()
		S.out.feed.clear()
		if S.intro == null or S.intro.left <= 0:
			break
	return S


## Open spots: no building, water or steep slope for 45 body heights ahead.
func _spots() -> Array:
	var S := _match(7)
	var out: Array = []
	for i in range(int(SimConst.W / 160.0)):
		var x: float = SimWrap.wrap(float(i) * 160.0)
		var d: float = 1.0 if out.size() % 2 == 0 else -1.0
		if not out.is_empty() and absf(SimWrap.sdx(float(out[-1][0]), x)) < 1500.0:
			continue
		if not WorldStructures.along(S, SimWrap.wrap(minf(x - d * 300.0, x + d * 3500.0)), SimWrap.wrap(maxf(x - d * 300.0, x + d * 3500.0)), 10.0).is_empty():
			continue
		var good := true
		for k in range(-4, 108):
			var xk: float = SimWrap.wrap(x + d * 32.0 * float(k))
			var g: float = WorldTerrain.groundY(S, xk)
			if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - d * 256.0))) > 256.0 * tan(deg_to_rad(20.0)):
				good = false
				break
		if good:
			out.append([x, d])
	SimCore.dispose(S)
	return out


## One press held to its top and let go, read by one rig off and one on. how: "toward" (the throw) or "down" (the drive, not the throw).
## Returns, for each rig: the ticks of the first turn with his chest in no view, the hardest change of any view, and every frame.
func _press(spot: Array, tier: int, how: String, human: int, seat: int, red: bool, read: bool = false, again: bool = false) -> Array:
	var kind: String = String(spot[2]) if spot.size() > 2 else ""
	var hole: bool = kind == "hole"   # (from the entrance's crater, where the other one landed)
	var S := _hole_match() if hole else _match(7)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ki = 100.0
		f.hp = 100000.0
	A.tier = tier
	A.power = 0.0 if kind == "weak" else 50.0   # (weak: at tier 2 the throw leaves under LAUNCH_MIN_SPEED)
	A.x = float(spot[0]) if not hole else SimWrap.wrap(D.x - float(spot[1]) * 58.0)
	D.x = SimWrap.wrap(A.x + float(spot[1]) * 58.0)
	A.y = WorldTerrain.groundY(S, A.x, A.z)
	D.y = WorldTerrain.groundY(S, D.x, D.z)
	var none := SimIntent.new()
	var o: Array = []
	var rigs: Array = []
	var passed_: bool = kind == "passed"   # (they have just passed each other: the cameras begin with him on the other side)
	var dx: float = D.x
	if passed_:
		D.x = SimWrap.wrap(A.x - float(spot[1]) * 400.0)
	for n in range(2):
		rigs.append(_rig(S, human, seat, red, n == 1))
		o.append({"off": [], "hard": 0.0, "frames": [], "sent": -1, "large": false, "far": 0.0, "threw": false, "low": 0, "short": 0, "slight": 0, "lack": 0.0, "ground": 9.0, "trench": 99.0, "slid": 0})
	if passed_:
		for r in rigs:
			for m in range(30):
				r.step(S, VW, VH, [])
		D.x = dx
	var was: Array = [[null, null], [null, null]]
	var stp: Array = [[null, null], [null, null]]
	var dir: int = SimStrikeRead.DOWN if how == "down" else (SimStrikeRead.RIGHT if float(spot[1]) > 0.0 else SimStrikeRead.LEFT)
	var held: int = 0
	var top: int = 0
	var gone := false
	var sent: int = -1
	var touch: int = -1
	var x0: float = 0.0
	var stopped := false
	var held_at: int = -99
	var held_n: int = 0
	for k in range(600):
		var w: SimIntent = none
		if k >= 90 and not gone:
			gone = top >= 6 or held >= 300
			w = _word(dir, held == 0 and not gone, gone, not gone, int(DirStick._reader().level_at(held)))
			held += 1
			A.ki = 100.0
		var bx: float = D.x
		var bv: float = absf(float(D.vx)) / 60.0
		SimCore.step(S, [w, none])
		if touch >= 0 and not stopped and k - touch > SLIDE_AT and bv > 17.0 and absf(SimWrap.sdx(bx, D.x)) < 0.1 * bv:
			held_at = k
		if touch >= 0 and not stopped and (float(D.y) - WorldTerrain.groundY(S, D.x, D.z)) / 75.0 > AIR:
			held_at = k
		if k - held_at <= HELD:
			held_n += 1
		if not gone and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			top += 1
		if sent < 0 and D.state == "launched":
			sent = k
			for n in range(2):
				o[n].sent = k
				o[n].threw = DirHorde._tg(D, DirHorde.T_TW) != 0
		if sent >= 0 and touch < 0 and float(D.slide) > 0.0:
			touch = k
			x0 = D.x
		stopped = stopped or (touch >= 0 and k - touch > 3 and (D.state != "launched" or absf(float(D.vx)) < 40.0))
		for n in range(2):
			var r: SplitRig = rigs[n]
			r.step(S, VW, VH, S.out.fx.duplicate())
			if again and n == 1 and sent >= 0 and k - sent == 10:   # (a rematch in the middle of the throw)
				o[n].before = [r._to_n, r._sh_side]
				r.reset(S, VW, VH)
				o[n].after = [r._to_n, r._sh_side]
			var fr: SplitFrame = r.current()
			var seen := false
			var said: String = ""
			for p in range(2):
				var st = null
				if was[n][p] != null and fr.shows(p) and not fr.cut:
					st = Vector2(SimWrap.sdx(was[n][p].x, fr.cam_x[p]), fr.cam_y[p] - was[n][p].y) * float(fr.cam_z[p]) / VW
					if stp[n][p] != null and sent >= 0 and k - sent <= 75:
						o[n].hard = maxf(o[n].hard, (st - stp[n][p]).length())
				stp[n][p] = st
				was[n][p] = Vector2(fr.cam_x[p], fr.cam_y[p]) if fr.shows(p) else null
				if fr.shows(p):
					var s: Vector2 = DrawnPlace.at(fr, p, D.x, D.y, float(D.z), CamParams.CHEST)
					seen = seen or DrawnPlace.shown(fr, p, s)
					said += " | view %d %.3f, %.3f" % [p + 1, s.x / VW, s.y / VH]
			if touch >= 0 and not stopped and k - touch >= (HOLE_AT if hole else SLIDE_AT) and k - held_at > HELD and (tier >= 3 or fr.sep >= 0.999) and fr.shows(1) and fr.e < 0.5:
				var g: Vector2 = DrawnPlace.at(fr, 1, D.x, WorldTerrain.groundY(S, D.x, D.z), float(D.z))
				var run: float = absf(SimWrap.sdx(x0, D.x)) / 75.0
				var vis: float = 0.0
				for m in range(int(run * 5.0)):
					var xb: float = SimWrap.wrap(D.x - float(spot[1]) * 15.0 * float(m + 1))
					if DrawnPlace.shown(fr, 1, DrawnPlace.at(fr, 1, xb, WorldTerrain.groundY(S, xb, D.z), float(D.z))):
						vis += 0.2
				o[n].slid += 1
				o[n].ground = minf(o[n].ground, 1.0 - g.y / VH)
				o[n].low += int(1.0 - g.y / VH < GROUND)
				var lack: float = minf((HOLE_TRENCH if hole else TRENCH) + more, run - 0.4) - vis
				if lack > 0.001:
					o[n].slight += 1
					o[n].short += int(lack > SLIGHT + 0.001)
					o[n].lack = maxf(o[n].lack, lack)
				if run >= TRENCH + 0.4:
					o[n].trench = minf(o[n].trench, vis)
			if sent >= 0:
				if not seen and (k - sent <= TURN or touch >= 0 and not stopped):
					o[n].off.append(k - sent)
				if k - sent <= 90:
					o[n].large = o[n].large or (fr.share_slot == 1 and fr.sep >= 0.999)
				if read and k - sent <= 30:
					print("    %s t %d split %.2f large side %d%s" % ["on " if n == 1 else "off", k - sent, fr.sep, fr.share_slot, said])
			o[n].frames.append([fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.cam_x[1], fr.cam_y[1], fr.cam_z[1], fr.sep, fr.e, fr.share_slot, fr.c.x, fr.c.y])
			o[n].last = fr.share_slot
			o[n].left = held_n
		S.out.fx.clear()
		S.out.feed.clear()
		if sent >= 0 and k - sent > 240:
			break
	SimCore.dispose(S)
	return o


func _init() -> void:
	var read: bool = OS.get_cmdline_user_args().has("--read")
	for a in OS.get_cmdline_user_args():
		if a == "--more-trench":
			more = 1.0
		if a.begins_with("--planet="):
			planet = int(a.substr(9))
	DirStick.throwForce = 1
	WorldTrench.setOn(true)   # World's trench, as Orb's copy has it: without it the body rides about two body heights over the floor it cuts
	var spots: Array = _spots()
	print("planet %d, %d open spots: %s" % [planet, spots.size(), str(spots)])
	_ok(spots.size() >= 2, "there are open spots to throw on")
	spots.append_array([[0.0, 1.0, "hole"], [0.0, -1.0, "hole"]])
	spots.append_array([spots[0].slice(0, 2) + ["passed"], spots[1].slice(0, 2) + ["passed"], spots[0].slice(0, 2) + ["weak"], spots[1].slice(0, 2) + ["weak"]])
	print("and from the entrance's crater, both ways, just after passing each other, and by a thrower with no power: the last six of each list, right then left")
	for q in [["two people", -2, -1], ["you throw the computer", 0, -1], ["the thrown one's own PC", -2, 1]]:
		for red in [true, false]:
			for tier in [2, 3, 4]:
				var lost0: Array = []
				var lost1: Array = []
				var hard0: float = 0.0
				var hard1: float = 0.0
				var threw := true
				var large := true
				var gr: Array = [[], []]
				var tr: Array = [[], []]
				var worst: int = 0
				var slight: int = 0
				var lack: float = 0.0
				var slid: int = 999
				var left: Array = []
				for sp in spots:
					var r: Array = _press(sp, tier, "toward", q[1], q[2], red, read and red)
					threw = threw and int(r[0].sent) >= 0 and bool(r[0].threw)
					lost0.append(r[0].off.size())
					lost1.append(r[1].off.size())
					hard0 = maxf(hard0, r[0].hard)
					hard1 = maxf(hard1, r[1].hard)
					large = large and bool(r[1].large)
					for n in range(2):
						gr[n].append(snappedf(r[n].ground, 0.01))
						tr[n].append(snappedf(r[n].trench, 0.1))
					worst = maxi(worst, maxi(r[1].low, r[1].short))
					slight = maxi(slight, r[1].slight)
					lack = maxf(lack, r[1].lack)
					caught += int(int(q[2]) < 0 and (maxi(r[0].low, r[0].short) > FEW or r[0].slight > SLIGHT_FEW))
					slid = mini(slid, r[1].slid)
					left.append(r[1].left)
				var nm: String = "tier %d, %s, Reduce flashing %s" % [tier, q[0], "on" if red else "off"]
				_ok(threw, "%s: every press was the throw" % nm)
				_ok(lost1.max() == 0, "%s: in his view from the release to his stop, %s frames lost with it off, %s on" % [nm, str(lost0), str(lost1)])
				_ok(hard1 <= LIMIT, "%s: the hardest change %.3f off, %.3f on" % [nm, hard0, hard1])
				if int(q[2]) < 0:   # (his own PC has him alone on the screen: no pane to frame)
					_ok(slid > 20 and worst <= FEW and slight <= SLIGHT_FEW, "%s: his slide has the ground under him and his trench behind him, at most %d ticks short, %d with the slight ones, %.1f body heights at the most (%s left out after a hold or in the air); least ground %s off, %s on; least trench %s off, %s on" % [nm, worst, slight, lack, str(left), str(gr[0]), str(gr[1]), str(tr[0]), str(tr[1])])
				if int(q[1]) == 0:
					_ok(large, "%s: the thrown side is the large one" % nm)
	_ok(caught > 0, "without it %d throws are short by the same rules (or the rows of his slide show nothing)" % caught)
	# what it leaves alone
	for v in [["tier 1, two people", 1, "toward", -2, -1], ["tier 1, you throw the computer", 1, "toward", 0, -1], ["the computer throws you", 4, "toward", 1, -1], ["the computer throws you, tier 2, no power", 2, "toward", 1, -1], ["the drive (right stick down), tier 4", 4, "down", -2, -1], ["the drive, you against the computer", 3, "down", 0, -1]]:
		var same := true
		var sent := true
		for sp in (spots.slice(-2) if String(v[0]).ends_with("no power") else spots.slice(0, 3)):
			var r: Array = _press(sp, v[1], v[2], v[3], v[4], true)
			same = same and r[0].frames == r[1].frames
			sent = sent and int(r[0].sent) >= 0 and (v[2] == "toward") == bool(r[0].threw)
		_ok(sent, "%s: he was sent" % v[0])
		_ok(same, "%s: the same picture, on or off" % v[0])
	var m: Dictionary = _press(spots[0], 4, "toward", 0, -1, true, false, true)[1]
	_ok(int(m.before[0]) > 0 and float(m.before[1]) < 0.0 and int(m.after[0]) == -1 and float(m.after[1]) == 1.0, "a rematch in the middle of a throw forgets it: %s, then %s" % [str(m.before), str(m.after)])
	for h in [-2, 0]:
		var w: Array = _press(spots[0], 2, "toward", h, -1, true)
		var a: int = -1
		var b: int = -1
		for k in range(w[0].frames.size()):
			a = k - int(w[0].sent) if a < 0 and k > int(w[0].sent) and float(w[0].frames[k][6]) > 0.0 else a
			b = k - int(w[1].sent) if b < 0 and k > int(w[1].sent) and float(w[1].frames[k][6]) > 0.0 else b
		_ok(a == b and a > 0, "tier 2, %s: the split opens when it did, %d and %d ticks after the release" % ["two people" if h < 0 else "you throw", a, b])
	print("throw_open_check: %s" % ("%d checks passed" % passed if failed == 0 else "%d FAILED, %d passed" % [failed, passed]))
	quit(0 if failed == 0 else 1)
