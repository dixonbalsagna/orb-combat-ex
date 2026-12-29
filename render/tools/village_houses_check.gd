extends SceneTree
## A house whose ground is dug away never looks like a taller house (Rendering, 2026-12-27; docs/rendering/village-houses.md): a beam's digs run through a village in the game's own main, houses in reach are felled or left at a
## tenth of their hit points, and every drawn wall is measured on every frame from the first dig until the last has fallen. Read from what the planet view writes (PlanetView.record_writes) and what it hands building.gdshader.
## 1. at rest, before any dig: a wall goes as far under its floor line as its lot slopes, as it always did.
## 2. no wall is drawn lower under its floor line than that, on any frame: what is under it is earth (the shader's: under the depth in win_tex) or nothing. A house that sinks as it falls counts too.
## 3. no standing house hangs: its lowest drawn point is at or under the ground there is at the nine places of its lot, bowls and all, from the frame of the dig.
##    A house nothing has dug under goes by the ground as it's drawn now, and its painted wall ends at that ground on every frame, whatever size of tile has just come (row 5; --walk-only, its footing read only as the
##    walk round all houses gets to it, must fail it).
## 4. the numbers packed for the shader come out whole: rows of windows a floor, footing, palette column.
## What the shader paints there is not seen headless: that is the picture test's (docs/rendering/pending/village-houses/README.md).
##   godot --headless --path . --script res://render/tools/village_houses_check.gd [-- --planet=3 --touch=3 --seed=1]
## --into-hole: with the collapse and VFX's house_into_hole on, and then
## 5. a house whose floor is known (World's floorY) and whose ground is gone starts to fall on the tick it dies.
## --as-before: with data/render/collapse.json footing off, as until 2026-12-27: rows 2 and 3 must fail.

const SLACK: float = 5.0        # the footing's depth is handed over in fours
const AFTER: int = 150          # ticks looked at after the last dig: the ripple's second, and the fall
const SPAN: float = 1200.0      # the beam's run, either way

var main: Node
var opt := {"planet": "3", "touch": "3", "seed": "1"}
var before: bool = false
var into: bool = false
var fails: int = 0
var _bz: float = 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		elif kv[0] == "as-before":
			before = true
		elif kv[0] == "walk-only":
			PlanetView.feet_walk = true
		elif kv[0] == "into-hole":
			into = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	fails += int(not cond)


func _match() -> SimState:
	main.start_match(int(opt.seed), {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": int(opt.planet), "touch": int(opt.touch), "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	return main.host.S


## Both fighters stand where they are, out of it.
func _hold(S: SimState, x: float) -> void:
	for i in range(2):
		var f = S.fighters[i]
		f.ai = null
		f.hp = 100000.0
		f.x = SimWrap.wrap(x + 200.0 * float(i))
		f.z = 0.0
		f.y = WorldTerrain.groundY(S, f.x, f.z)
		f.vx = 0.0
		f.vy = 0.0


func _at(S2: SimState, x: float, _z: float) -> Array:
	SimField.placeAt(S2, x, _bz)
	return [SimField.ox, SimField.oy, SimField.oz]


## One frame. What was done to the sim since the last one goes out with its tick's own events.
func _frame(S: SimState, x: float) -> void:
	_hold(S, x)
	main.frame(1.0 / 60.0)


## The ground at a house's nine places, the lowest of them: as the tiles have it, and the bowls the vertex stage adds.
func _lowest(S: SimState, P: PlanetView, bi: int) -> float:
	var lo: float = INF
	var b = S.buildings[bi]
	for d in P._places(S, b, -1, PlanetView._depth(b).y):
		lo = minf(lo, P.tile_field.height_at(d) + WorldStore.bowlsAt(S, d.x, d.y, d.z))
	return lo


## Building bi as last written: [the lowest point of its parts on the ground, the lowest of it the shader paints as a wall, the floor line the shader has]. Empty: nothing of it is drawn. Chimneys (they narrow) are left out.
func _drawn(P: PlanetView, bi: int) -> Array:
	var front: bool = P._row0[bi] >= 0
	var img: Image = (P._win0 if front else P._win)[0]
	var low: float = INF
	var wall: float = INF
	var line: float = 0.0
	var ps: Array = P._parts[bi]
	for j in range(ps.size()):
		var p: Array = ps[j]
		if float(p[RenderShapes.Y0]) > 0.0 or float(p[RenderShapes.TX]) != 1.0 or float(p[RenderShapes.TZ]) != 1.0 or float(p[RenderShapes.LEAN]) != 0.0:
			continue
		var k: int = P._inst[bi][j]
		var w = P.writes.get(Vector2i(1 if front else 0, k), [null, null])[0]
		if not (w is Transform3D) or (w as Transform3D).basis.get_scale().y < 0.01:
			continue
		var t: Transform3D = w
		var y0: float = t.origin.y - 0.5 * t.basis.get_scale().y
		var tx: Color = PlanetView.inst_get(img, k, 1, 13)
		line = tx.r
		low = minf(low, y0)
		wall = minf(wall, maxf(y0, tx.r - 4.0 * float((int(tx.a) >> 4) & 127)) if not before else y0)
	return [] if low == INF else [low, wall, line]


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	RenderCollapse.footing = not before
	if into:
		RenderCollapse.on = true
		main.host.vfx.collapse_on = true
		VfxCollapse.warm()
		var ih: Dictionary = (VfxCollapse._data.get("into_hole", VfxCollapse.DEFAULTS["into_hole"]) as Dictionary).duplicate()
		ih["on"] = 1
		VfxCollapse._data["into_hole"] = ih
	PlanetView.record_writes = true
	var S: SimState = _match()
	var P: PlanetView = main.planet
	var x0: float = S.fighters[0].x
	for i in range(240):
		_frame(S, x0)
	if P.tile_field == null or S.frame == null:
		_ok(false, "a planet with its tile ground")
		quit(1)
		return
	# the houses of the run, and their lots as they are now
	var on: Array = []
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if b.alive and b.kind == "house" and b.landmark == 0 and WorldBrunt.isHouse(b) and int(b.row) >= 1 and absf(SimWrap.sdx(x0, b.x)) < SPAN and P._ft_ver[bi] >= 0 and not _drawn(P, bi).is_empty():
			on.append(bi)
	_ok(on.size() >= 8, "houses to look at: %d within %.0f of the fighters (planet %s, touch %s)" % [on.size(), SPAN, opt.planet, opt.touch])
	if on.is_empty():
		quit(1)
		return
	var deep := {}       # how far each lot slopes under its floor
	var floor_ := {}     # the floor it last stood on
	var rest_off: float = 0.0
	var rest_at: String = "none"
	var rows_off: int = 0
	for bi in on:
		var b = S.buildings[bi]
		floor_[bi] = WorldStructures.baseY(S, b)
		deep[bi] = clampf(float(floor_[bi]) - _lowest(S, P, bi), 0.0, RenderLook.TILE_FOOT_CAP)
		var d: Array = _drawn(P, bi)
		var off: float = absf(float(floor_[bi]) - float(deep[bi]) - float(d[1]))
		if off > rest_off:
			rest_off = off
			var lay: int = P.tile_field._at_any
			rest_at = "building %d, on a tile of level %d, its footing read %d tiles ago" % [bi, (P.tile_field._keys[lay] >> 3) & 7 if lay >= 0 else -1, P.tile_field.version - P._ft_ver[bi]]
		var img: Image = (P._win0 if P._row0[bi] >= 0 else P._win)[0]
		var a: int = int(PlanetView.inst_get(img, P._inst[bi][0], 1, 13).a)
		rows_off += int((a & 15) != RenderShapes.rows(b.h / float(maxi(int(b.floors), 1))) or (not before and absf(float(((a >> 4) & 127) * 4) - float(deep[bi])) > SLACK) or ((a >> 11) & 31) >= RenderBiomeLook.COUNT)
	_ok(rest_off <= SLACK, "1. at rest each house's wall ends at the foot of its lot, %.1f off at most (%.0f at most; %s)" % [rest_off, SLACK, rest_at])
	_ok(rows_off == 0, "4. what the shader is handed comes out whole for each (%d not)" % rows_off)
	# the beam: a crater every second tick along the houses' own row, a trench under their fronts, and what it does to the houses it passes
	var zs: Array = on.map(func(bi): return float(S.buildings[bi].z))
	zs.sort()
	_bz = float(zs[zs.size() / 2])
	var worst: float = -INF
	var worst_at: String = ""
	var hang: float = -INF
	var hang_at: String = ""
	var bare: float = 0.0
	var bare_at: String = "none"
	var n_over := {}
	var n_fell := {}
	var hit := {}
	var ticks: int = 60 + AFTER
	var holed: int = 0
	var wait: float = 0.0
	for i in range(ticks):
		if i < 60:
			var x: float = x0 - SPAN + 2.0 * SPAN * float(i) / 60.0
			if i % 2 == 0:
				WorldCrater.pointHook = Callable(self, "_at")
				WorldCrater.dig(S, SimWrap.wrap(x), WorldCrater.explodeEnergy(3), S.fighters[0], "beam", 0.0, 1.0, true, _bz)
				WorldCrater.pointHook = Callable()
			if i % 10 == 0:
				var a: Array = _at(S, x, 0.0)
				WorldStore.addTrench(S, a, _at(S, x + 0.3 * SPAN, 0.0), 220.0, 150.0, S.T, 0)
			for q in range(on.size()):
				var bi: int = on[q]
				var b = S.buildings[bi]
				if hit.has(bi) or SimWrap.sdx(b.x, x) < 0.0:
					continue
				hit[bi] = true
				if b.alive:
					WorldStructures.damageBuilding(S, b, b.hp if q % 2 == 0 else 0.9 * b.hp, S.fighters[0], "implode", SimWrap.wrap(x))
		_frame(S, x0)
		for bi in on:
			var b = S.buildings[bi]
			if b.alive:
				floor_[bi] = WorldStructures.baseY(S, b)
			else:
				if into and not n_fell.has(bi) and P._falls.has(bi) and VfxCollapse.hole_under(S, b.x, b.z, b.w, VfxCollapse.floor_of(S, {}, b)).x >= VfxCollapse.p("into_hole", "hole_min"):
					holed += 1
					wait = maxf(wait, float(P._falls[bi][0]) - S.T)
				n_fell[bi] = true
			var d: Array = _drawn(P, bi)
			if d.is_empty():
				continue
			if b.alive and not before and P._over[bi] == 0:   # nothing has dug under it: its lot is the ground as it's drawn now
				deep[bi] = clampf(float(floor_[bi]) - _lowest(S, P, bi), 0.0, RenderLook.TILE_FOOT_CAP)
				var gap: float = float(d[1]) - (float(floor_[bi]) - float(deep[bi]))
				if gap > bare:
					bare = gap
					bare_at = "tick %d, building %d" % [i, bi]
			var under: float = (float(d[2]) if b.alive else float(floor_[bi])) - float(d[1]) - float(deep[bi])   # (standing: from the floor line it was drawn on)
			if under > worst:
				worst = under
				worst_at = "tick %d, building %d, %s" % [i, bi, "standing" if b.alive else "falling"]
			if not b.alive:
				continue
			var ground: float = _lowest(S, P, bi)
			if ground < float(d[2]) - float(deep[bi]) - 1.0:
				n_over[bi] = true
			if float(d[0]) - ground > hang:
				hang = float(d[0]) - ground
				hang_at = "tick %d, building %d" % [i, bi]
	_ok(n_over.size() >= 3 and n_fell.size() >= 3, "the run dug under %d standing houses and brought %d down" % [n_over.size(), n_fell.size()])
	_ok(worst <= SLACK, "2. no wall is drawn lower than its footing, on any frame: %.1f at most (%s)" % [worst, worst_at])
	_ok(hang <= 1.0, "3. no standing house hangs over its hole, on any frame: its lowest drawn point is %.1f over the ground at most (%s)" % [hang, hang_at])
	if into and holed == 0:
		print("VOID 5. no house that fell had a floor of World's (floorY) over a hole")
	elif into:
		_ok(wait <= 0.0, "5. %d houses whose ground was gone started to fall on the tick they died (longest wait %.2f s)" % [holed, wait])
	_ok(before or bare <= SLACK, "5. no earth shows under a house nothing has dug under, on any frame: its wall ends %.1f over the ground at most (%.0f at most; %s)" % [bare, SLACK, bare_at])
	PlanetView.record_writes = false
	print("village houses check %s" % ("passed" if fails == 0 else "FAILED (%d)" % fails))
	quit(0 if fails == 0 else 1)
