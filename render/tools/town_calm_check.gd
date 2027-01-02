extends "res://render/tools/house_foot_check.gd"
## The town's calm while the view moves fast past it (Rendering, 2026-12-23; RenderLook.CALM_FAST, trial row calm_town), through the game's own main: a tier 4 throw toward the rival with the
## split screen and Reduce flashing on, every pane on every tick from the set-down to STILL ticks after the thrown fighter stands. The view's travel is measured here from the camera, not taken from
## the code under test. It passes when
##   - when a half of the split first moves at FAST pixels a tick or more, two thirds of the calm is there, and all of it from the fourth such tick: it began with the blow;
##   - it never comes on in a view that hardly moves with nobody thrown, never by more than STEP a tick, and goes no faster than over a second, so no step of it can be seen;
##   - it is gone again at the end, and was never there before the throw;
##   - with Reduce flashing off, or without its key, there is none;
##   - nothing the view passes changes its tone in one tick (Tools' night town, 2026-12-23: the ground lit up in one at a hit): in that throw, in two throws sent into a view that is fast already, and in
##     half a minute of a pile-on in a town at night. The tones are worked out here from what the shaders are given, by the shaders' own formulas, for dark, middling and pale ground, walls, lit
##     windows and trees, in relative luminance before the world's light: the ground gets brighter by EVEN a tick at most where a throw begins in a calm view, by LIFT in any other, the rest by LIFT.
##   godot --headless --path . --script res://render/tools/town_calm_check.gd [-- --x=23200 --tier=4 --planet=7]
## --late: the calm waits for the view to move. It must fail. --jump: the ground goes from the view's calm to a throw's in the tick he moves, as until 2026-12-24. It must fail.

const FAST: float = 40.0
const SLOW: float = 5.0
const STEP: float = 0.13
const EVEN: float = 0.01
const LIFT: float = 0.03
const SINK: float = 0.06    # ... and nothing gets darker by more than this a tick, but for pale ground under a throw from a still view (as without the calm)
const FASTISH: float = 0.2    # a view this calm was fast already when he was sent
const NIGHT_TICKS: int = 1500
const NIGHT_HITS: int = 2      # somebody sent into a view that is fast already, at least this often in the night town, or the rows about it have nothing to judge
const NIGHT_SEEDS: Array = [1, 2, 3, 4]   # its matches: how often one has such a send turns on how the fight goes, so another is played, and judged too, until there have been NIGHT_HITS

var t_at := {}          # pane -> [tick, cam x, calm]
var t_fast: int = 0
var t_late: int = 0
var t_run := {}         # pane -> its fast ticks so far
var t_late_at: String = ""
var t_first: String = "the second pane never came on"
var t_jump: float = 0.0   # the most it rose in a tick in a view that hardly moved
var t_rise: float = 0.0   # ... the most it rose in any
var t_drop: float = 0.0   # ... and the most it fell in any
var t_most: float = 0.0
var t_end := {}
var t_front: float = 0.0
var e_on: bool = false
var e_was := {}             # pane -> [tick, its tones, its calm]
var e_up := {}              # ground, walls, windows, trees -> [the most brighter in a tick, where]
var e_down := {}
var e_hit := [0.0, ""]      # ... and the ground's in the first ticks of a throw in a view that is calm already
var e_hits := {}            # what -> how many of those there were
var e_thrown: float = 0.0
var e_since := {}           # pane -> ticks since a throw began while its own view was fast already (1000 and more: its view was still, or slow)
var e_from := {}            # ... and how calm each half's view was then, for the log
var e_tick: int = -1
var e_join := [0.0, ""]     # the most the two halves' ground differs as they join
var e_lift: float = 0.0     # the most a throw from a still view brought pale ground down in a tick (said, not judged)


func _look(_what: String) -> void:
	pass


## The tones each thing is drawn at under this pane's calm: terrain.gdshaderinc's calm_run, building.gdshader's calm_lum and its lit pane, cover.gdshaderinc's calm_town.
func _tones(pw) -> Dictionary:
	var g = pw.planet._terrain_mat
	var b = pw.planet._bld_mat
	var run: Vector2 = g.get_shader_parameter("calm_run") if g.get_shader_parameter("calm_run") != null else Vector2.ZERO
	var fall: float = float(g.get_shader_parameter("calm_fall")) if g.get_shader_parameter("calm_fall") != null else 0.0
	var by: Vector2 = g.get_shader_parameter("calm_own") if g.get_shader_parameter("calm_own") != null else Vector2(RenderLook.CALM_EARTH, RenderLook.CALM_EARTH_OWN)
	var town: Vector2 = b.get_shader_parameter("calm_town") if b.get_shader_parameter("calm_town") != null else Vector2.ZERO
	var tone: Vector2 = b.get_shader_parameter("calm_tone") if b.get_shader_parameter("calm_tone") != null else Vector2(0.1, 0.04)
	var cov: Vector3 = pw.planet._cover_mat.get_shader_parameter("calm_town") if pw.planet._cover_mat != null and pw.planet._cover_mat.get_shader_parameter("calm_town") != null else Vector3.ZERO
	var out := {"ground": [], "walls": [], "windows": [], "trees": []}
	for mid in [0.12, 0.25, 0.4]:
		for y in [0.25 * mid, 0.6 * mid, 1.2 * mid, 1.8 * mid]:
			var to: float = lerpf(y, lerpf(run.y, by.x * mid, by.y * fall), run.x)
			out.ground.append(lerpf(to, minf(to, y), fall) if run.x > 0.0 else y)
	for y in [0.2, 0.45, 0.7]:
		out.walls.append(y - town.y * minf(y - _near(y, tone.x, RenderLook.CALM_WALL.x), RenderLook.CALM_WALL_NEAR))
		out.walls.append(y - town.x * minf(y - _near(y, 0.2, RenderLook.CALM_WALL.x), RenderLook.CALM_WALL.y))
		out.windows.append(y + 0.3 - town.y * maxf(0.3 - tone.y, 0.0))
		out.trees.append(lerpf(y, _near(y, cov.z, RenderLook.CALM_COVER), cov.y))
		out.trees.append(lerpf(y, _near(y, cov.z, RenderLook.CALM_COVER), cov.x))
	return out


func _near(l: float, t: float, room: float) -> float:
	var d: float = maxf(l - t, 0.0)
	return l - d + d / (1.0 + d / room)


## How much each tone moved since the tick before, in every pane; a pane that comes on is held against the first one's, whose picture it was.
## Whether a throw began in a view that was fast already is asked of each half by itself (2026-12-28): until then both were judged by the first one's view, and a second half that stood still, whose pale
## ground a throw may bring down at once, was held to the rule of a fast one because the first had been flying.
func _even(what: String, tk: int) -> void:
	if tk == e_tick:
		return
	e_tick = tk
	var was: Dictionary = e_was.duplicate()
	var calms := {}   # each half's own view, the tick before; one that has just come on: the first's
	for pw in _panes():
		var q: int = main.panes.find(pw)
		var had: Array = was.get(q, [])
		if had.is_empty() or tk - int(had[0]) > 1:
			had = was.get(0, [])
		calms[q] = float(had[2]) if not had.is_empty() else 0.0
		e_since[q] = int(e_since.get(q, e_since.get(0, 1000))) + 1 if was.has(q) and tk - int(was[q][0]) <= 1 else int(e_since.get(0, 1000)) + (1 if q == 0 else 0)
	if PaneWorld._run > 0.0 and e_thrown <= 0.0:
		var fast: bool = false
		for q in calms:
			e_since[q] = 0 if calms[q] >= FASTISH else 1000
			fast = fast or calms[q] >= FASTISH
		e_from = calms.duplicate()
		if fast:
			e_hits[what] = int(e_hits.get(what, 0)) + 1
	e_thrown = PaneWorld._run
	var on := {}
	for pw in _panes():
		var q: int = main.panes.find(pw)
		on[q] = true
		var now: Dictionary = _tones(pw)
		var at: Array = was.get(q, [])
		if at.is_empty() or tk - int(at[0]) > 1:
			at = was.get(0, []) if q > 0 else []
		if not at.is_empty() and tk - int(at[0]) == 1:
			for k in now:
				for i in range(now[k].size()):
					var d: float = float(now[k][i]) - float(at[1][k][i])
					var line: String = "%s, pane %d, tick %d: %.3f to %.3f; the views' calm %s, as the throw began %s" % [what, q, tk, at[1][k][i], now[k][i], calms, e_from]
					if d > float(e_up.get(k, [0.0])[0]):
						e_up[k] = [d, line]
					if k == "ground" and int(e_since[q]) < 20 and d > float(e_hit[0]):
						e_hit = [d, line]
					if k == "ground" and e_thrown > 0.0 and float(calms[q]) < FASTISH and int(e_since[q]) >= 20:
						e_lift = maxf(e_lift, -d)
					elif -d > float(e_down.get(k, [0.0])[0]):
						e_down[k] = [-d, line]
		e_was[q] = [tk, now, pw.planet._bld_mat.get_shader_parameter("calm_town").y if pw.planet._bld_mat.get_shader_parameter("calm_town") != null else 0.0]
	if not on.has(1) and was.has(1) and was.has(0) and int(was[1][0]) == tk - 1:   # the halves have just joined
		for i in range(was[1][1].ground.size()):
			var d: float = absf(float(was[1][1].ground[i]) - float(e_was[0][1].ground[i]))
			if d > float(e_join[0]):
				e_join = [d, "%s, tick %d" % [what, tk]]


func _count(what: String) -> void:
	var tk: int = main.host.ticks
	if e_on:
		_even(what, tk)
	for pw in _panes():
		var q: int = main.panes.find(pw)
		var both: Vector2 = pw.planet._bld_mat.get_shader_parameter("calm_town")
		var calm: float = both.x   # behind the fight; what stands in front passes faster, so it is never less calm
		t_front = minf(t_front, both.y - both.x)
		var at: Array = t_at.get(q, [])
		var fresh: bool = at.is_empty() or tk - int(at[0]) > 1
		if not at.is_empty() and tk == int(at[0]):
			continue
		if fresh and q > 0 and t_at.has(0):
			at = [tk - 1, t_at[0][1], 0.0, true]   # a pane that comes on: what it shows was in the first pane's picture
			if t_first.begins_with("the second"):
				t_first = "the second pane comes on at tick %d with %.2f of it" % [tk, calm]
		if not at.is_empty() and int(at[0]) >= tk - 1:
			var px: float = absf(SimWrap.sdx(at[1], pw.view_cam_x)) * 360.0 / (tan(deg_to_rad(pw.cam_rig.fov) * 0.5) * (pw.cam_rig.position.z + absf(RenderLook.CALM_FAST_Z.x)))
			if px >= FAST and px < RenderLook.CALM_FAST_CUT:
				t_fast += 1
				t_run[q] = int(t_run.get(q, 0)) + 1
				if calm < (0.99 if t_run[q] > 3 else 0.65):
					t_late += 1
					t_late_at = "%s, pane %d, tick %d: %.0f px and %.2f of it" % [what, q, tk, px, calm]
			if not at[3] and (q == 0 or pw.sky_own >= 1.0):   # (as the split closes a second pane's becomes the first's)
				t_rise = maxf(t_rise, calm - float(at[2]))
				if px < SLOW and not main.host.S.fighters.any(func(f) -> bool: return f.state == "launched"):
					t_jump = maxf(t_jump, calm - float(at[2]))
				t_drop = maxf(t_drop, float(at[2]) - calm)
		t_most = maxf(t_most, calm)
		t_at[q] = [tk, pw.view_cam_x, calm, false]
		t_end[q] = [tk, calm]


func _one(calm: bool, key: bool) -> void:
	RenderSeeThrough.calm = key
	t_at.clear()
	t_run.clear()
	t_most = 0.0
	_begin(int(opt.seed))
	main.ui_hud.opts["reduce_flashing"] = calm   # the player's own setting
	main.ui_hud.opts["reduced_motion"] = false
	_throw(float(opt.x))
	for _k in range(int(RenderLook.CALM_FAST_HOLD_S / SimConst.DT)):   # it holds before it goes
		_frame(SimIntent.new())
		_count("the rest")


## A throw sent into a view that has been fast for a while: both fly on side by side, and one of them is sent.
func _in_flight(k: int) -> void:
	var S: SimState = main.host.S
	var way: float = 1.0 if k % 2 == 0 else -1.0
	var x: float = SimWrap.wrap(float(opt.x) + 9000.0 * float(k))
	e_was.clear()
	_set_down(x, 1.0, 60)
	for i in range(150):
		if i < 70 or i >= 110:   # they fly on after it too, so the calm holds
			for n in range(2):
				var f = S.fighters[n]
				if f.state == "launched":
					continue
				f.x = SimWrap.wrap(f.x + way * 60.0)
				f.y = WorldTerrain.groundY(S, f.x, f.z) + 500.0
		if i == 70:
			var f = S.fighters[1]
			f.state = "launched"
			f.launchT = 1.0
			f.stateT = 0.0
			f.vx = way * 3000.0
			f.vy = 200.0
		_frame(SimIntent.new())
		_count("in flight %d" % k)


## One who goes after the nearest of the crowd and strikes in reach: the presses of the web capture's Pile-On clips, six light to two heavy to two signatures, by a seed of its own.
func _pile_in(S: SimState, seat: int) -> SimIntent:
	var w := SimIntent.new()
	var a = S.fighters[seat]
	var M = null
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if not (f.out or f.hd == null or f.hd.phase == 6) and (M == null or DirBands.dist(a, f) < DirBands.dist(a, M)):
			M = f
	if a.out or a.hd == null or a.hd.phase == 7 or M == null:
		return w
	var far: float = SimWrap.sdx(a.x, M.x)
	var off: float = DirBands.dist(a, M)
	if off > DirHorde.lungeReach(S) * 0.7:
		w.mx = 1.0 if far > 0.0 else -1.0
		w.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		w.dash = absf(far) > 1500.0
	if off <= DirHorde.lungeReach(S) and (S.tick + 7 * seat) % 15 == 0:
		var u: float = SimRng.keyed(31 + 7 * seat, "calm.press", S.tick)
		w.light = u < 0.6
		w.heavy = u >= 0.6 and u < 0.8
		w.sig = u >= 0.8
	return w


## Half a minute of a pile-on for two in a town at night, at tier 4: Tools' night town, where the crowd is sent flying again and again.
func _night(sd: int) -> void:
	var how: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, 1, true)
	how.merge({"planet": int(opt.planet), "touch": 3, "startTier": 4}, true)
	main.start_match(sd, {"p1": false, "p2": false}, how)
	while main.host.loading():
		main.frame(1.0 / 60.0)
	for k in SkyDrive.keys:
		if str(k.id) == "night":
			main.host.sky.hold_phase = float(k.phase)
	e_was.clear()
	for _k in range(NIGHT_TICKS):
		main.host.film_in = [_pile_in(main.host.S, 0), _pile_in(main.host.S, 1)]
		main.frame(1.0 / 60.0)
		_count("the night town")


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	main.split_view = SplitView.new()
	main.add_child(main.split_view)
	main.split_view.attach(main)
	PaneWorld.calm_ahead = not has.has("late")
	PaneWorld.calm_even = not has.has("jump")
	e_on = true
	if has.has("jump"):   # (only what can see it)
		RenderSeeThrough.calm = true
		_begin(int(opt.seed))
		main.ui_hud.opts["reduce_flashing"] = true
		main.ui_hud.opts["reduced_motion"] = false
		for k in range(2):
			_in_flight(k)
		var even: bool = _hits(2, 0)
		print("town calm check %s" % ("passed" if even else "FAILED"))
		quit(0 if even else 1)
		return
	_one(true, true)
	e_on = false
	var ok: bool = _say(t_fast > 5 and t_late == 0, "a view that moves %.0f px a tick or more is calm: %d looks, %d late%s; %s" % [FAST, t_fast, t_late, "" if t_late == 0 else " (the last: %s)" % t_late_at, t_first])
	ok = _say(t_jump <= 0.07 and t_rise <= STEP and t_drop <= 0.02 and t_drop > 0.0, "in a view that hardly moves it rises by %.3f a tick at the most, in any by %.3f, and it goes by %.3f at the most" % [t_jump, t_rise, t_drop]) and ok
	ok = _say(t_front >= -0.03, "what stands in front of the fight is never calmed later or less (%.3f)" % t_front) and ok
	var left: float = 0.0
	for q in t_end:
		if int(t_end[q][0]) == main.host.ticks:
			left = maxf(left, float(t_end[q][1]))
	ok = _say(left == 0.0 and t_most == 1.0, "it is gone %d ticks after the fighter stands (%.2f left)" % [STILL + int(RenderLook.CALM_FAST_HOLD_S / SimConst.DT), left]) and ok
	_one(false, true)
	var off: float = t_most
	_one(true, false)
	ok = _say(off == 0.0 and t_most == 0.0, "with Reduce flashing off there is none (%.2f), nor without its key (%.2f)" % [off, t_most]) and ok
	RenderSeeThrough.calm = true
	main.ui_hud.opts["reduce_flashing"] = true
	e_on = true
	if has.has("late"):
		print("town calm check %s" % ("passed" if ok else "FAILED"))
		quit(0 if ok else 1)
		return
	_begin(int(opt.seed))
	for k in range(4):
		_in_flight(k)
	for sd in NIGHT_SEEDS:
		_night(int(sd))
		if int(e_hits.get("the night town", 0)) >= NIGHT_HITS:
			break
	ok = _hits(2, NIGHT_HITS) and ok
	for k in ["ground", "walls", "windows", "trees"]:
		var u: Array = e_up.get(k, [0.0, "none"])
		var d: Array = e_down.get(k, [0.0, "none"])
		ok = _say(float(u[0]) <= LIFT and float(d[0]) <= SINK, "%s: brighter by %.3f a tick at the most (%s), darker by %.3f (%s)" % [k, u[0], u[1], d[0], d[1]]) and ok
	ok = _say(float(e_join[0]) <= LIFT, "as the halves join their ground differs by %.3f at the most %s" % [e_join[0], e_join[1]]) and ok
	print("note: a throw from a view that is still or slow brings pale ground down by %.3f in a tick at the most, as without the calm" % e_lift)
	print("town calm check %s" % ("passed" if ok else "FAILED"))
	quit(0 if ok else 1)


## Somebody sent into a view that is fast already: at least so many in flight and in the night town, and the ground hardly brighter for it.
func _hits(in_flight: int, at_night: int) -> bool:
	var flown: int = 0
	for k in e_hits:
		flown += int(e_hits[k]) if str(k).begins_with("in flight") else 0
	var ok: bool = _say(flown >= in_flight and int(e_hits.get("the night town", 0)) >= at_night, "throws that began in a view already fast: %d in flight, %d in the night town" % [flown, int(e_hits.get("the night town", 0))])
	return _say(float(e_hit[0]) <= EVEN, "in the first 20 ticks of those the ground gets brighter by %.3f a tick at the most%s" % [e_hit[0], "" if e_hit[1] == "" else " (%s)" % e_hit[1]]) and ok


func _say(ok: bool, what: String) -> bool:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	return ok
