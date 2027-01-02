extends SceneTree
## The ground of a village stays a village's once the match runs (data/render/still-ground.json townPaint; docs/rendering/pending/town-paint/README.md). Headless. On each planet, at every village and city on the fighters' line:
##   1. load: before the match's first tick its ground has the kind World's own record of the place gives it, read here apart from the field's own reading;
##   2. runs: TICKS later too;
##   3. tile: the finest tile there, worked out point by point before the first tick and again after TICKS, has the same kind of ground at every point, and the same height.
##   godot --headless --path . --script res://render/tools/town_paint_check.gd [-- --planets=7,4,5,9] [--size=big] [--as-before] [--new-planets]
## --as-before: the switch off: rows 2 and 3 must fail (and row 1 may: the edges of some villages were a city's from the load on). The kept sizes are off in every run: they read the record by themselves. --new-planets: it fails unless World's new planets are on (the trial rows planet_change and giant_peaks). The last line is "TOWN PAINT: n check(s) failed".

const TICKS: int = 12
const CLOSE: float = 40.0     # ... and where no place of the other kind lies as near, give or take this many units: on the seam between a village and a city either name is right
const DEEP: float = 0.9       # a column counts where its place's band has at least this much of it: on the edge the ground is half the country's

var main: Node
var fails: int = 0
var through: int = 0          # planets whose every row was asked: a script error leaves one out
var as_before: bool = false
var size: String = "big"
var planets: Array = [7, 4, 5, 9]
var fd: RenderTileField
var S: SimState


func _initialize() -> void:
	as_before = OS.get_cmdline_user_args().has("--as-before")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(s: String) -> int: return int(s))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	RenderTileField.steady_fill = true
	RenderTileGround.pause_still = false   # the ground goes on being made while the match stands still
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _run() -> void:
	await process_frame
	RenderTileField.town_paint = not as_before
	RenderTileGround.rims = false
	RenderTileStore.on = false
	print("     the switch in this run: townPaint %s, kept sizes off" % ("on" if RenderTileField.town_paint else "off"))
	for p in planets:
		_one(int(p))
	_ok(through == planets.size(), "%d of %d planets looked at to the end" % [through, planets.size()])
	print("TOWN PAINT: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _frame(run: bool) -> void:
	main.host.paused = not run
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


## The match stands still until the ground has nothing left to make. False: it never had.
func _rest() -> bool:
	RenderTileField.steady_slice = 200000
	var quiet: int = 0
	for k in range(4000):
		_frame(false)
		quiet = quiet + 1 if fd.at_rest() else 0
		if quiet >= 8:
			break
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	return quiet >= 8


## The places on the line: by record, [name, its columns].
func _places() -> Dictionary:
	var recs: Array = S.fieldRecs.filter(func(r) -> bool: return str(r.k) == "platform")
	var out: Dictionary = {}
	for c in range(SimConst.NC):
		var x: float = (float(c) + 0.5) * SimConst.COL
		if fd.place_at(x, 0.0) < DEEP:
			continue
		var d: Vector3 = fd.dir_at(x, 0.0, S.frame0)
		var best: int = -1
		var least: float = INF
		var by_kind: Dictionary = {}
		for i in range(recs.size()):
			var off: float = acos(clampf(d.dot(Vector3(recs[i].px, recs[i].py, recs[i].pz).normalized()), -1.0, 1.0)) * fd.R - float(recs[i].r)
			var of: int = int(int(fd.P.kind[int(recs[i].id)]) == WorldPlanet.KIND_CITY)
			by_kind[of] = minf(float(by_kind.get(of, INF)), off)
			if off < least:
				least = off
				best = i
		if best < 0 or absf(float(by_kind.get(0, INF)) - float(by_kind.get(1, -INF))) < CLOSE:
			continue
		if not out.has(best):
			out[best] = ["city" if int(fd.P.kind[int(recs[best].id)]) == WorldPlanet.KIND_CITY else "village", []]
		out[best][1].append(x)
	return out


## Columns of a place whose ground isn't called what its record says.
func _wrong(places: Dictionary) -> Dictionary:
	var out: Dictionary = {"city": 0, "village": 0}
	for b in places:
		for x in places[b][1]:
			if RenderBiomeLook.name_of(fd.palette_at(fd.dir_at(x, 0.0, S.frame0))) != places[b][0]:
				out[places[b][0]] += 1
	return out


## The finest tile at x, its points' heights and kinds as the field works them out now.
func _tile(x: float) -> Array:
	var k: int = fd.key_at(fd.dir_at(x, 0.0, S.frame0), RenderTileField.LEVELS - 1)
	var n: int = RenderTileField.level_n(RenderTileField.LEVELS - 1)
	var had: int = fd._job_key
	fd._start(k)
	var h := PackedFloat64Array()
	var c := PackedInt32Array()
	for b in range(RenderTileField.TEX):
		for a in range(RenderTileField.TEX):
			var r: Array = fd._field_node(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, a - 1, b - 1)
			h.append(float(r[0]))
			c.append(int(r[1]))
	fd._job_key = had
	return [h, c]


func _one(planet: int) -> void:
	main.start_match(4, {"p1": false, "p2": false}, {"horde": false, "planet": planet, "planetSize": size, "planetGen": 3, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for n in range(4):
		_frame(false)
	var name_: String = "planet %d %s" % [planet, size]
	var tg: RenderTileGround = main.pane._tiles
	if S.frame0 == null or tg == null or tg.field == null or not tg.field.field_world:
		_ok(false, "%s: this game can't play it" % name_)
		return
	fd = tg.field
	_ok(fd.kept == null and RenderTileField.town_paint == not as_before, "%s: the switch stands as asked, the kept sizes are off" % name_)
	_ok(WorldStarts.setName() == "new-planet" or not ("--new-planets" in OS.get_cmdline_user_args()), "%s: %s" % [name_, "World's new planets" if WorldStarts.setName() == "new-planet" else "today's planets"])
	var quiet: bool = _rest()
	var t0: float = S.T
	_ok(quiet and t0 == 0.0, "%s: the ground's work is done and the match hasn't moved (%.2f s)" % [name_, t0])
	var places: Dictionary = _places()
	var many: Dictionary = {"city": 0, "village": 0}
	var cols: Dictionary = {"city": 0, "village": 0}
	for b in places:
		many[places[b][0]] += 1
		cols[places[b][0]] += places[b][1].size()
	_ok(many.village > 0, "%s: on the line there are %d villages (%d columns) and %d cities (%d columns)" % [name_, many.village, cols.village, many.city, cols.city])
	var w0: Dictionary = _wrong(places)
	_ok(w0.village == 0 and w0.city == 0, "%s, 1. before the first tick %d of the villages' columns and %d of the cities' are called something else" % [name_, w0.village, w0.city])
	var was: Dictionary = {}
	for b in places:
		was[b] = _tile(places[b][1][places[b][1].size() / 2])
	for n in range(TICKS):
		_frame(true)
	quiet = _rest()
	_ok(S.T > t0 and quiet, "%s: the match ran for %.2f s, and the ground's work is done" % [name_, S.T - t0])
	var w1: Dictionary = _wrong(places)
	_ok(w1.village == 0 and w1.city == 0, "%s, 2. %d ticks on %d of the villages' columns and %d of the cities' are called something else" % [name_, TICKS, w1.village, w1.city])
	var pts: int = 0
	var kinds: int = 0
	var highs: int = 0
	for b in places:
		var now: Array = _tile(places[b][1][places[b][1].size() / 2])
		for i in range(now[1].size()):
			pts += 1
			kinds += 1 if now[1][i] != was[b][1][i] else 0
			highs += 1 if now[0][i] != was[b][0][i] else 0
	_ok(pts > 0 and kinds == 0 and highs == 0, "%s, 3. of %d points on %d of the finest tiles %d have another kind of ground than before the first tick, %d another height" % [name_, pts, places.size(), kinds, highs])
	through += 1
