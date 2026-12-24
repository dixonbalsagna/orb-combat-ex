extends SceneTree
## Every building stands on the ground (Rendering, 2026-12-23): its foot as drawn against the ground each pane really draws under it (DrawnGround), at the nine places its footing is read at,
## through the game's own main. The near ground's rule (tile_fore) holds the land between the lens and the fight down to the sight line; with see-through on every building stands, and one on a hill
## the rule had taken out of the picture hung in the sky with nothing under it (the EP, in the clip of a tier 4 throw on planet 7).
## Two parts: a throw toward the rival at tier 4 with the split screen, every tick from the release to STILL ticks after he stands; then both fighters set down at PLACES places round the planet.
## Under two pixels at its distance is not counted. A building on ground held down a little comes down with it; on a hill the rule takes away it goes with the hill (RenderLook.HOUSE_LEFT).
## It fails as well when one leaves with its hill or comes back in the picture within a second of its last time (a blink), or a fighter comes within NEAR of one that is gone.
## Counted: a building in a pane's picture and far enough from the lens to be drawn. Passes when none floats (its foot more than BAR over the ground at all of its places in the picture) and none is
## more than BAR over a place the rule holds down.
##   godot --headless --path . --script res://render/tools/house_foot_check.gd [-- --places=12 --tier=4 --x=23200 --planet=7 --seed=12345 --one --no-throw --all --no-drop]
## --fight=60: at each place two computer players then fight for so many seconds, and the leaving and coming back of buildings in the picture is counted (--no-margin: without the margin).
## --one: one view, no split. --no-drop: the buildings keep the height the match has them at whatever ground is drawn, as until 2026-12-23: it must fail. --all: a line for each building found over the bar.

const BAR: float = 12.0
const STILL: int = 90
const NEAR: float = 120.0   # no fighter comes nearer than this to a building that is gone (RenderLook.HOUSE_LINE, HOUSE_BODY)

const DrawnGround = preload("res://render/tools/drawn_ground.gd")

var main: Node
var opt := {"places": "12", "tier": "4", "x": "23200", "planet": "7", "seed": "12345"}
var has := {}
var n_seen: int = 0          # buildings looked at, a pane and a tick each
var n_held: int = 0          # ... of them, on ground the rule holds down by more than BAR
var n_bad: int = 0
var worst: float = 0.0
var worst_at: String = "none"
var n_gone: int = 0          # ... and those gone with their hill
var n_dug: int = 0
var n_edge: int = 0          # one place of its footing over a drop, the rest on the ground: said, not a fault (World's rule: a footing goes at most RenderLook.TILE_FOOT_CAP under its base)
var edge_most: float = 0.0
var c_ticks: int = 0         # --fight: ticks counted, a pane each
var c_last: int = -1
var c_cam := {}
var c_was := {}              # pane -> building -> 0 drawn, 1 gone with its hill, 2 too near the lens
var c_turn := {}
var c_hill: int = 0
var c_wide: int = 0          # ... of them, with the lens past RenderLook.HOUSE_WIDE: a house is a few pixels there
var c_lens: int = 0
var c_shown: int = 0        # buildings of the near ground's list in the picture, a pane and a tick each
var c_blink: int = 0
var c_blink_lens: int = 0    # ... at the lens: said, not a fault (the lens would be inside its walls)
var c_gone: int = 0
var c_most: int = 0
var c_soon: int = 100000
var c_soon_at: String = "none"
var c_near: float = INF
var c_near_at: String = "none"
var c_struck: int = 0
var c_struck_near: float = INF
var c_hp := {}
var c_gone_last := {}
var bad_of := {}             # building -> [ticks, the worst, where]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		else:
			has[kv[0]] = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _panes() -> Array:
	if main.split_view == null:
		return [main.pane]
	var out: Array = []
	var lf = main.split_view.last_frame
	for k in range(main.panes.size()):
		if main.panes[k] != null and main.panes[k]._tiles != null and (lf == null or k >= lf.active.size() or bool(lf.active[k])):
			out.append(main.panes[k])
	return out


## What building.gdshader is given for a building: how far it comes down with the ground held down for the view (under 0: gone with its hill), and the lowest its foot reaches.
func _sent(pl, bi: int) -> Vector2:
	var st: Array = pl._stub_tex0 if pl._row0[bi] >= 0 else pl._stub_tex
	var r: float = (st[0] as Image).get_pixelv(PlanetView.inst_xy(pl._inst[bi][0], 0, 1)).r
	var at: int = int((r - 1.0e7 + 500.0) / 2000.0) if r >= 1.0e7 and r < 2.0e7 else 0
	if at > PlanetView.FORE_PLACES:
		return Vector2(-1.0, 0.0)
	return pl._bld_mat.get_shader_parameter("house_fore")[at - 1] if at > 0 else Vector2(0.0, 1.0e9)


## How much of the picture (1280 by 720) a building's box takes up, across and up: foot its middle at the foot, hx and hz half its width and depth, h its height.
func _shown(cam: Camera3D, foot: Vector3, hx: float, h: float, hz: float) -> Vector2:
	var to: Transform3D = cam.global_transform.affine_inverse()
	var k: float = 360.0 / tan(deg_to_rad(cam.fov) * 0.5)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c in range(8):
		var p: Vector3 = to * (foot + Vector3(hx if c & 1 else -hx, h if c & 2 else 0.0, hz if c & 4 else -hz))
		var s := Vector2(p.x, p.y) * k / maxf(-p.z, 1.0)
		lo = lo.min(s)
		hi = hi.max(s)
	return Vector2(maxf(minf(hi.x, 640.0) - maxf(lo.x, -640.0), 0.0), maxf(minf(hi.y, 360.0) - maxf(lo.y, -360.0), 0.0))


## How often a building leaves the picture's near ground or comes back while it is in the picture, and whether one that is gone is ever touched: every tick, each pane.
func _count(what: String) -> void:
	var S: SimState = main.host.S
	var tk: int = main.host.ticks
	if tk == c_last:
		return
	c_last = tk
	var q: int = -1
	for pw in _panes():
		q += 1
		c_ticks += 1
		var tg = pw._tiles
		var pl = pw.planet
		var eye: Vector3 = pw.cam_rig.position
		var half: float = pw.cam_rig.half_width(1280.0)
		var cut: bool = bool(pw.cutaway.get("cut", false)) or absf(SimWrap.sdx(float(c_cam.get(q, pw.view_cam_x)), pw.view_cam_x)) > 400.0
		c_cam[q] = pw.view_cam_x
		var now := {}
		var gone_n: int = 0
		c_most = maxi(c_most, pl.fore_down.size())
		for bi in pl._fore_was:
			var b = S.buildings[bi]
			var dp: float = PlanetView._depth(b).y
			var gx: float = SimWrap.sdx(pw.view_cam_x, float(b.g.x))
			var at: Vector2 = tg.bent_place(gx, float(b.g.z))
			var ax: Vector2 = (tg.bent_place(gx + 50.0, float(b.g.z)) - at).normalized()
			var hx: float = 0.5 * (absf(ax.x) * b.w + absf(ax.y) * dp)
			var hz: float = 0.5 * (absf(ax.y) * b.w + absf(ax.x) * dp)
			if absf(at.x - eye.x) > half * maxf(eye.z - at.y + hz, 0.0) / eye.z + hx:
				continue
			var st: int = int(pl._fore_was[bi]) if _sent(pl, bi).x < 0.0 else (2 if eye.z - at.y - 0.5 * dp < RenderSeeThrough.lens_clear() else 0)
			var foot: float = WorldStructures.baseY(S, b) - at.length_squared() / (2.0 * maxf(tg._reff, 1000.0)) - (maxf(_sent(pl, bi).x, 0.0) if st == 0 else 0.0)
			var shown: Vector2 = _shown(pw.cam_rig, Vector3(at.x, foot, at.y), hx, float(pl._top[bi]) - WorldStructures.baseY(S, b), hz)
			if shown.x >= 8.0 and shown.y >= 8.0:   # (above the picture or under it, nobody sees it come or go)
				now[bi] = st
				c_shown += 1
			if st == 1:
				gone_n += 1
				c_gone_last[bi] = tk
				for i in range(pw.fighter_views.size()):
					if S.hordeOn and S.fighters[i].out:
						continue
					var c: Vector3 = pw.fighter_views[i].position
					var away: float = Vector2(maxf(absf(c.x - at.x) - hx, 0.0), maxf(absf(c.z - at.y) - hz, 0.0)).length()
					if away < c_near:
						c_near = away
						c_near_at = "%s, pane %d, tick %d: building %d, fighter %d" % [what, q, tk, bi, i]
			var key: Vector2i = Vector2i(q, bi)
			var old: Dictionary = c_was.get(q, {})
			if not cut and now.has(bi) and old.has(bi) and (old[bi] == 0) != (st == 0):   # (from one reason to the other it stays gone)
				var by_hill: bool = st == 1 or old[bi] == 1
				if by_hill:
					c_hill += 1
					c_wide += int(eye.z > RenderLook.HOUSE_WIDE)
				else:
					c_lens += 1
				var since: int = tk - int(c_turn.get(key, -100000))
				c_turn[key] = tk
				if since < c_soon:
					c_soon = since
					c_soon_at = "%s, pane %d, tick %d: building %d (%s, %.0f high) %s after %d ticks, %.0f from the lens" % [what, q, tk, bi, b.shape, b.h, "leaves" if st > 0 else "is back", since, eye.z - at.y - hz]
				if since < 60:
					c_blink += int(by_hill)
					c_blink_lens += int(not by_hill)
				if has.has("all") and eye.z < RenderLook.HOUSE_WIDE:
					print("  %s, pane %d, tick %d: building %d (%s, %.0f high) %s%s; %.0f in front of the fight, %.0f across, the lens at %.0f; see-through %.2f; %.0f by %.0f px" % [
							what, q, tk, bi, b.shape, b.h, "leaves" if st > 0 else "is back", " with its hill" if by_hill else " at the lens", at.y, at.x - eye.x, eye.z, float(pl._stub[bi]), shown.x, shown.y])
		c_was[q] = now
		c_gone += gone_n
	for bi in c_hp:   # one that is gone, or was a second ago, and is struck
		var hp: float = float(S.buildings[bi].hp)
		if hp < float(c_hp[bi]) - 0.01:
			c_struck += 1
			var near: float = INF
			for f in S.fighters:
				if not (S.hordeOn and f.out):
					near = minf(near, Vector2(maxf(absf(SimWrap.sdx(f.x, S.buildings[bi].x)) - 0.5 * S.buildings[bi].w, 0.0), maxf(absf(S.buildings[bi].z - f.z) - 0.5 * PlanetView._depth(S.buildings[bi]).y, 0.0)).length())
			if has.has("all") and near < 600.0:
				print("  %s, tick %d: building %d is struck (%.0f of its %.0f) within a second of being gone; the nearest fighter %.0f from it" % [what, tk, bi, float(c_hp[bi]) - hp, float(S.buildings[bi].maxhp), near])
			c_struck_near = minf(c_struck_near, near)
	c_hp.clear()
	for bi in c_gone_last.keys():
		if tk - int(c_gone_last[bi]) > 60:
			c_gone_last.erase(bi)
		else:
			c_hp[bi] = float(S.buildings[bi].hp)


## Two computer players fight at this place for so many ticks, as in play.
func _fight(what: String, ticks: int) -> void:
	var S: SimState = main.host.S
	for f in S.fighters:
		f.ai = SimState.AiState.new()
	for _k in range(ticks):
		for f in S.fighters:
			f.hp = maxf(f.hp, 60.0)   # nobody falls: the whole minute is fought
		main.host.film_in = [null, null]
		main.frame(1.0 / 60.0)
		_count(what)
		if _k % 60 == 30:
			_look(what)


func _look(what: String) -> void:
	var S: SimState = main.host.S
	var tf = main.pane.planet.tile_field
	var src = main.pane.planet
	var q: int = -1
	for pw in _panes():
		q += 1
		var tg = pw._tiles
		var pl = pw.planet
		var eye: Vector3 = pw.cam_rig.position
		var half: float = pw.cam_rig.half_width(1280.0)
		for bi in range(S.buildings.size()):
			if pl._top[bi] == -INF or bi >= src._ft_dirs.size() or (src._ft_dirs[bi] as PackedVector3Array).size() != 9:
				continue
			var pts: PackedVector3Array = src._ft_dirs[bi]
			if pts[4].dot(tg._pv) < 0.94:
				continue
			var b = S.buildings[bi]
			if not pl.in_picture(S, tg, bi, eye, pw.view_cam_x, half):   # (one nearer the lens than lens_clear isn't drawn)
				continue
			var w: Array = src.writes.get(Vector2i(1 if pl._row0[bi] >= 0 else 0, pl._inst[bi][0]), [null, null])
			if w[0] == null:
				continue
			var t: Transform3D = w[0]
			var foot: float = t.origin.y - 0.5 * t.basis.y.length()
			if not has.has("no-drop"):
				var hf: Vector2 = _sent(pl, bi)
				if hf.x < 0.0:
					n_gone += 1   # its hill is out of the picture, and it with it
					continue
				foot = minf(foot - hf.x, hf.y)
			n_seen += 1
			var most: float = -INF       # the most its foot is over the ground at one of its places
			var least: float = INF       # ... and the least: over it everywhere, it floats
			var left: float = -INF       # ... and the most at a place the rule holds down: the ground went and the building stayed
			var held: float = 0.0
			for d in pts:
				var m: Array = DrawnGround.at(S, pw, tg, tf, d)
				if m.is_empty():
					continue
				var gap: float = foot - float(m[0])
				least = minf(least, gap)
				var p: Vector2 = tg.chart(d)
				if p.y >= eye.z - 1.0 or absf(p.x - eye.x) > half * (eye.z - p.y) / eye.z:   # this place of it is out of the picture
					continue
				most = maxf(most, gap)
				if float(m[3]) - float(m[0]) > 1.0:
					left = maxf(left, gap)
				held = maxf(held, float(m[3]) - float(m[0]))
			if most == -INF:
				continue
			if held > BAR:
				n_held += 1
			var p4: Vector2 = tg.chart(pts[4])
			var line: String = "%s, pane %d, tick %d: building %d (%s, %.0f high, x %.0f) stands %.1f over the ground drawn, held down %.1f there; %.0f in front of the fight of the lens's %.0f, %.0f across; see-through %.2f" % [
					what, q, main.host.ticks, bi, b.shape, b.h, b.g.x, maxf(left, least), held, p4.y, eye.z, p4.x, float(pl._stub[bi])]
			if held < 1.0 and least > BAR:
				n_dug += 1   # nothing held it down for the view: the match has just dug the ground from under it, and it is about to fall
				least = 0.0
			var bad: float = maxf(left, least)
			if bad * 700.0 < 2.0 * (eye.z - p4.y):
				bad = 0.0   # under two pixels at that distance
			if bad > worst:
				worst = bad
				worst_at = line
			if most > BAR and bad <= BAR:
				n_edge += 1
				edge_most = maxf(edge_most, most)
			if bad > BAR:
				n_bad += 1
				var e: Array = bad_of.get(bi, [0, 0.0, ""])
				e[0] += 1
				if most > float(e[1]):
					e[1] = most
					e[2] = line
				bad_of[bi] = e


func _frame(w: SimIntent) -> void:
	main.host.film_in = [w, SimIntent.new()]
	main.frame(1.0 / 60.0)


func _set_down(x: float, d: float, ticks: int) -> void:
	var S: SimState = main.host.S
	for _k in range(ticks):
		var A = S.fighters[0]
		var D = S.fighters[1]
		for f in S.fighters:
			f.ai = null
			f.ki = 100.0
			f.hp = 100000.0
			f.tier = int(opt.tier)
		A.power = 50.0
		A.x = SimWrap.wrap(x)
		D.x = SimWrap.wrap(x + d * 58.0)
		A.y = WorldTerrain.groundY(S, A.x, A.z)
		D.y = WorldTerrain.groundY(S, D.x, D.z)
		_frame(SimIntent.new())


func _throw(x: float) -> void:
	_set_down(x, 1.0, 150)
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var D = S.fighters[1]
	var held: int = 0
	var top: int = 0
	var last: int = -1
	var w := SimIntent.new()
	var go := false
	for _k in range(900):
		if main.host.ticks != last:
			last = main.host.ticks
			w = SimIntent.new()
			if not go:
				w.rsDir = SimStrikeRead.RIGHT
				w.rsLevel = int(DirStick._reader().level_at(held))
				if top >= 6 or held >= 300:
					w.rsRelease = true
					go = true
				else:
					w.rsStart = held == 0
					w.rsHeld = true
					held += 1
				A.ki = 100.0
				if DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
					top += 1
		_frame(w)
		if D.state == "launched":
			break
	if D.state != "launched":
		print("VOID never sent (%s)" % D.state)
		n_bad += 1
		return
	var still: int = 0
	for _k in range(1500):
		_frame(SimIntent.new())
		_look("the throw")
		_count("the throw")
		still = still + 1 if D.state != "launched" else 0
		if still >= STILL:
			break


func _begin(seed: int) -> void:
	main.start_match(seed, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": int(opt.planet), "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	c_was.clear()
	c_turn.clear()
	c_hp.clear()
	c_gone_last.clear()
	c_last = -1


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	PlanetView.fore_margin = not has.has("no-margin")
	PlanetView.record_writes = true
	if not has.has("one"):
		main.split_view = SplitView.new()
		main.add_child(main.split_view)
		main.split_view.attach(main)
	var had_key: bool = RenderSeeThrough.near
	RenderSeeThrough.near = not has.has("no-key")   # its own key (data/render/see-through.json nearHouses): off, every building stands where it was built
	RenderSeeThrough.on = true   # with it off the tile ground's band brings every near building down (RenderLook.TILE_BAND)
	_begin(int(opt.seed))
	print("see-through %s, near houses %s (%s in the data), walls %s, planet %s, %s" % ["on" if RenderSeeThrough.on else "off", "on" if RenderSeeThrough.near else "off", "on" if had_key else "off", "on" if "wallsOn" in main.host.S and bool(main.host.S.wallsOn) else "off", opt.planet, "one view" if has.has("one") else "split"])
	if not has.has("no-throw"):
		_throw(float(opt.x))
	for k in range(int(opt.places)):
		if opt.has("fight"):
			_begin(int(opt.seed) + k)   # a match of its own, so what is found can be played again
		_set_down(SimConst.W * (float(k) + 0.37) / float(opt.places), 1.0, 90)
		_look("set down at place %d" % k)
		if opt.has("fight"):
			_fight("the fight at place %d" % k, int(float(opt.fight) * 60.0))
			_look("after the fight at place %d" % k)
	if c_ticks > 0:
		print("leaving and coming back in the picture, %d ticks of a pane and %.1f buildings in front of the fight in each: %d with their hill (%d of them in a view so wide a house is a few pixels) and %d at the lens; %d and %d of them within a second of the last time, the soonest: %s" % [c_ticks, float(c_shown) / float(c_ticks), c_hill, c_wide, c_lens, c_blink, c_blink_lens, c_soon_at])
		print("gone at a time: %.2f on average; on held ground at once, at most %d of %d places; the nearest a fighter comes to one that is gone: %.0f (%s); struck within a second of being gone: %d%s" % [
				float(c_gone) / float(c_ticks), c_most, PlanetView.FORE_PLACES, c_near, c_near_at, c_struck, "" if c_struck == 0 else ", a fighter %.0f from it at the nearest" % c_struck_near])
	if has.has("all"):
		for bi in bad_of:
			print("  %d looks: %s" % [bad_of[bi][0], bad_of[bi][2]])
	print("the worst: %s" % worst_at)
	var ok: bool = n_bad == 0 and n_seen > 200 and (c_ticks == 0 or c_shown > 0) and n_held + n_gone > 0 and c_blink == 0 and c_near >= NEAR
	print("%s %d looks at a building in the picture, %d of them on ground held down for the view, %d more gone with their hill, %d with the foot more than %.0f over the ground drawn (%d buildings), the worst %.1f" % ["ok  " if ok else "FAIL", n_seen, n_held, n_gone, n_bad, BAR, bad_of.size(), worst])
	if n_dug > 0:
		print("note: %d looks at one over ground the match has dug away, not held down for the view" % n_dug)
	if n_edge > 0:
		print("note: %d looks at one with a corner over a drop or a far tile's coarser ground, by up to %.0f; the rest of its footing is on the ground" % [n_edge, edge_most])
	print("house foot check %s" % ("passed" if ok else "FAILED"))
	quit(0 if ok else 1)
