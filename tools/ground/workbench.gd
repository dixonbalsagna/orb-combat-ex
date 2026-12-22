extends SceneTree
## The ground workbench (docs/tools/ground-workbench.md): every kind of ground the planet has at a seed, hit by every
## kind of blow, without playing a match. The blows are World's own functions on a fresh match; the only ticks run are
## the skid's own and the water's, so the pictures do not change when the fighting does.
##
##   determinism, headless:  --script res://tools/ground/workbench.gd -- --check [--out=DIR] [--against=FILE]
##   pictures, in a window:  --script res://tools/ground/workbench.gd -- --capture=DIR [--before=DIR]
##   both take:              --seed=N  --power=N (tier 1 to 4)  --only=rock,sand  --blows=slam,skid  --views=close

const BLOWS: Array = ["stomp", "slam", "skid", "trench", "beside"]
const VIEWS: Array = ["close", "fight", "high"]
const PLACE_STEP: float = 128.0
const APART: float = 6000.0   # two places closer than this are never struck in the same match: one blow's mark must not be in the other's picture
const SLAM_SPEED: float = 1800.0
const SKID_SPEED: float = 1400.0
const BEAM_P: float = 4.2
const WATER_TICKS: int = 600
const SHOT := Vector2i(1280, 720)
const CELL := Vector2i(480, 270)
const FIGHT_WIDTH: float = 4000.0
const HIGH_WIDTH: float = 24000.0

var seed_: int = 12345
var power: float = 2.0
var only: Array = []
var blows: Array = BLOWS
var views: Array = VIEWS
var out: String = ""
var before: String = ""
var against: String = ""
var main: Node


func _initialize() -> void:
	var check := false
	var capture := ""
	for a in OS.get_cmdline_user_args():
		if a == "--check":
			check = true
		elif a.begins_with("--capture="):
			capture = a.substr(10)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--before="):
			before = a.substr(9)
		elif a.begins_with("--against="):
			against = a.substr(10)
		elif a.begins_with("--seed="):
			seed_ = int(a.substr(7))
		elif a.begins_with("--power="):
			power = float(a.substr(8))
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--blows="):
			blows = Array(a.substr(8).split(","))
		elif a.begins_with("--views="):
			views = Array(a.substr(8).split(","))
		else:
			_fail("unknown argument: " + a)
			return
	for b in blows:
		if not (b in BLOWS):
			_fail("no such blow: " + b + " (" + ", ".join(BLOWS) + ")")
			return
	for v in views:
		if not (v in VIEWS):
			_fail("no such view: " + v + " (" + ", ".join(VIEWS) + ")")
			return
	if check == (capture != ""):
		_fail("give one of --check or --capture=DIR")
		return
	if check:
		_check()
		return
	out = capture
	DirAccess.make_dir_recursive_absolute(out)
	var vpn := SubViewport.new()
	vpn.size = SHOT
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_capture.call_deferred()


func _fail(why: String) -> void:
	printerr("ground workbench: " + why)
	quit(2)


# ------------------------------------------------------------------ places

## look -> {x, y, wide, crowded, group}: the middle of the widest dry stretch of each kind of ground, clear of buildings
## where there is one. The same seed gives the same places. `group` says which match a place is struck in, so that no two
## near each other are struck together. Both are worked out over every kind, so narrowing a run does not move a blow.
func _places(S: SimState) -> Dictionary:
	var found: Dictionary = _widest(S, true)
	var any: Dictionary = _widest(S, false)
	for look in any:
		if not found.has(look):
			found[look] = any[look]
			found[look]["crowded"] = true
	var result: Dictionary = {}
	var taken: Array = []   # for each group, the places already in it
	for look in WorldGround.LOOKS:   # one order, always
		if not found.has(look):
			continue
		var x: float = found[look].x
		var g: int = 0
		while g < taken.size() and _near(taken[g], x):
			g += 1
		if g == taken.size():
			taken.append([])
		taken[g].append(x)
		found[look]["group"] = g
		if only.is_empty() or look in only:
			result[look] = found[look]
	return result


func _near(xs: Array, x: float) -> bool:
	for other in xs:
		if absf(SimWrap.sdx(other, x)) < APART:
			return true
	return false


## The places split by the match that strikes them: [[group, {look: place}], ...], in order.
func _grouped(places: Dictionary) -> Array:
	var groups: Dictionary = {}
	for look in places:
		var g: int = places[look]["group"]
		if not groups.has(g):
			groups[g] = {}
		groups[g][look] = places[look]
	var order: Array = groups.keys()
	order.sort()
	var list: Array = []
	for g in order:
		list.append([g, groups[g]])
	return list


func _widest(S: SimState, clear: bool) -> Dictionary:
	var best: Dictionary = {}
	var n: int = int(SimConst.W / PLACE_STEP)
	var run_look := ""
	var run_start := 0
	for i in range(n + 1):
		var look := ""
		if i < n:
			var x: float = i * PLACE_STEP
			if _dry(S, x) and not (clear and _built(S, x)):
				look = WorldContact.lookAt(S, x)
		if look == run_look:
			continue
		if run_look != "" and (not best.has(run_look) or (i - run_start) * PLACE_STEP > best[run_look].wide):
			var mid: float = (run_start + i - 1) * 0.5 * PLACE_STEP
			best[run_look] = {"x": mid, "y": WorldTerrain.groundY(S, mid), "wide": (i - run_start) * PLACE_STEP, "crowded": false}
		run_look = look
		run_start = i
	return best


func _dry(S: SimState, x: float) -> bool:
	return not WorldTerrain.seaAt(S, x) and WorldWater.surfaceAt(S, x) <= WorldTerrain.groundY(S, x)


func _built(S: SimState, x: float) -> bool:
	for b in S.buildings:
		if b.alive and b.z > -700.0 and absf(SimWrap.sdx(x, b.x)) < b.w * 0.5 + 200.0:
			return true
	return false


# ------------------------------------------------------------------ blows

## One blow of `kind` at x. `tick` is called once after every step that made events.
func _blow(S: SimState, kind: String, x: float, tick: Callable) -> void:
	var A = S.fighters[1]
	match kind:
		"stomp":
			WorldCrater.dig(S, x, WorldCrater.powerupEnergy(power), A, "powerup")
		"slam":
			_slam(S, x, WorldCrater.impactEnergy(SLAM_SPEED, power, S))
		"beside":   # an older crater, then a bigger one into its side
			var E: float = WorldCrater.impactEnergy(SLAM_SPEED * 0.75, power, S)
			var R: float = WorldCrater.radiusOf(E)
			_slam(S, SimWrap.wrap(x - R * 0.6), E)
			tick.call()
			_slam(S, SimWrap.wrap(x + R * 0.6), E * 2.5)
		"skid":
			var f = S.fighters[0]
			f.x = SimWrap.wrap(x - 600.0)
			f.y = WorldTerrain.groundY(S, f.x)
			f.state = "launched"
			f.face = 1.0
			f.vx = SKID_SPEED
			f.vy = 0.0
			WorldSlide.begin(S, f, A, SKID_SPEED, 3.0)
			for k in range(600):
				if f.slide <= 0.0:
					break
				WorldSlide.step(S, f, SimConst.DT)
				tick.call()
		"trench":
			var end: float = SimWrap.wrap(x + 1400.0)
			var at: float = SimWrap.wrap(x - 1400.0)
			while SimWrap.sdx(at, end) > 0.0:
				WorldCrater.scorch(S, at, BEAM_P, "FIELD SCAR", A)
				at = SimWrap.wrap(at + 30.0 * SimConst.WS)
			WorldCrater.dig(S, end, WorldCrater.beamStrikeEnergy(BEAM_P), A, "beam", 0.0, 1.0, true)
	tick.call()


func _slam(S: SimState, x: float, energy: float) -> void:
	var shape: PackedFloat64Array = WorldCraters.shapeAt(S, x)   # before the dig: the dig changes the ground
	var rec = WorldCrater.dig(S, x, energy, S.fighters[1], "impact", 0.1, 1.0, false, 0.0, shape)
	WorldCraters.after(S, rec, shape, 0.0)


## Every place in `places` hit by one kind of blow, then the water left to move.
func _strike(S: SimState, kind: String, places: Dictionary, tick: Callable) -> void:
	for look in places:
		_blow(S, kind, places[look].x, tick)
	for k in range(WATER_TICKS):
		WorldWater.step(S)


# ------------------------------------------------------------------ determinism

func _fresh() -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"intro": false, "horde": false})
	return S


## The ground round a place: its height every half column for 2,400 units each way, and what is on top.
func _around(S: SimState, at_x: float) -> String:
	var ys := PackedFloat64Array()
	var looks := ""
	var at: float = -2400.0
	while at <= 2400.0:
		var x: float = SimWrap.wrap(at_x + at)
		ys.append(WorldTerrain.groundY(S, x))
		looks += WorldContact.lookAt(S, x) + " "
		at += SimConst.COL * 0.5
	return var_to_bytes(ys).hex_encode() + looks


## {"<blow> <look>": hash of the ground around the place, "<blow> state <group>": that match's whole state}. `unmarked`
## gets the blows that left the ground as it was: two runs that both dug nothing must not pass as alike.
func _marks(unmarked: Array) -> Dictionary:
	var marks: Dictionary = {}
	var P := _fresh()
	var groups: Array = _grouped(_places(P))
	SimCore.dispose(P)
	for kind in blows:
		for group in groups:
			var S := _fresh()
			var places: Dictionary = group[1]
			var was: Dictionary = {}
			for look in places:
				was[look] = _around(S, places[look].x)
			_strike(S, kind, places, func(): S.out.fx.clear())
			for look in places:
				var now: String = _around(S, places[look].x)
				if now == was[look]:
					unmarked.append(kind + " " + look)
				marks[kind + " " + look] = now.md5_text()
			marks["%s state %d" % [kind, group[0]]] = JSON.stringify(SimHash.stateHash(S)).md5_text()
			SimCore.dispose(S)
	return marks


func _check() -> void:
	var unmarked: Array = []
	var first := _marks(unmarked)
	var second := _marks([])
	var differ: Array = []
	for k in first:
		if second.get(k) != first[k]:
			differ.append(k + " (between two runs in this process)")
	if against != "":
		var f := FileAccess.open(against, FileAccess.READ)
		var was = JSON.parse_string(f.get_as_text()) if f != null else null
		if not (was is Dictionary):
			_fail("--against: cannot read " + against)
			return
		var narrowed: bool = not only.is_empty() or blows.size() != BLOWS.size()   # compared on the places it did
		for k in first:
			if was.get(k) != first[k] and not (narrowed and " state " in k):
				differ.append(k + " (from " + against + ")")
		for k in was:
			if not first.has(k) and not narrowed:
				differ.append(k + " (in " + against + ", not here)")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		var w := FileAccess.open(out.path_join("ground-marks.json"), FileAccess.WRITE)
		if w == null:
			_fail("--out: cannot write in " + out)
			return
		w.store_string(JSON.stringify(first, "  ") + "\n")
	var S := _fresh()
	var places := _places(S)
	for look in places:
		print("place %-8s x %9.0f  %6.0f wide  match %d%s" % [look, places[look].x, places[look].wide, places[look]["group"], "  (among buildings)" if places[look].crowded else ""])
	SimCore.dispose(S)
	for d in differ:
		print("DIFFERS " + d)
	var rows: int = first.size()
	if places.is_empty() or rows == 0:
		_fail("nothing was checked")
		return
	for u in unmarked:
		print("UNMARKED " + u + ": the ground is as it was before the blow")
	print("ground workbench check: %d marks, %d differ, %d blows left no mark (seed %d, power %d)" % [rows, differ.size(), unmarked.size(), seed_, int(power)])
	quit(1 if differ.size() + unmarked.size() > 0 else 0)


# ------------------------------------------------------------------ pictures

## Pass the events to the drawing side and let its effects move one tick, as render/tools/shots.gd does.
func _feed() -> void:
	var host = main.host
	var t := SimState.FxEvent.new()
	t.type = "tick"
	t.dt = SimConst.DT
	host.S.out.fx.append(t)
	host.fxv.consume(host.S, host.S.out.fx)
	if host.get("impact") != null:
		host.impact.consume(host.S, host.S.out.fx)
	host.S.out.fx.clear()


func _width(view: String, kind: String, S: SimState) -> float:
	if view == "fight":
		return FIGHT_WIDTH
	if view == "high":
		return HIGH_WIDTH
	if kind == "skid" or kind == "trench":
		return 2400.0
	return clampf(3.0 * WorldCrater.radiusOf(WorldCrater.impactEnergy(SLAM_SPEED, power, S)), 900.0, 6000.0)


## The game's camera, put where the view wants it: `place.y` is the ground before any blow, so a before and an after are
## framed alike whatever the change did to the ground.
func _shoot(S: SimState, place: Dictionary, width: float, path: String) -> void:
	var near = S.fighters[0]   # one fighter beside the damage, for scale
	near.x = SimWrap.wrap(place.x - width * 0.34)
	near.y = WorldTerrain.groundY(S, near.x)
	near.state = "free"
	near.vx = 0.0
	near.vy = 0.0
	var far = S.fighters[1]
	far.x = SimWrap.wrap(place.x + SimConst.HALF)
	far.y = WorldTerrain.groundY(S, far.x)
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	main.host.follow(vp.x, vp.y)
	main.host.cam.x = place.x
	main.host.cam.z = vp.x / width
	main.host.cam.y = place.y + 0.14 * vp.y / main.host.cam.z
	main.host._prev = main.host._capture()
	main.host._cur = main.host._capture()
	for k in range(20):   # ground that is rebuilt a few columns a frame has time to finish
		main.render_view(1.0)
		await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(path)


func _capture() -> void:
	await process_frame
	main.started = true
	var P := _fresh()
	var all: Dictionary = _places(P)
	SimCore.dispose(P)
	if all.is_empty():
		_fail("no place was found for " + str(only))
		return
	var wide: Dictionary = {}
	for look in all:
		wide[look] = all[look].wide
	for kind in blows:
		for group in _grouped(all):
			main.start_match(seed_, {}, {"intro": false, "horde": false})
			var S: SimState = main.host.S
			var places: Dictionary = group[1]
			_strike(S, kind, places, _feed)
			for k in range(240):   # the dust thins
				_feed()
			for look in places:
				for view in views:
					var name: String = "%s-%s-%s.png" % [kind, look, view]
					await _shoot(S, places[look], _width(view, kind, S), out.path_join(name))
				print("ground workbench: %s on %s" % [kind, look])
		await _sheet(kind, all.keys(), wide)
	print("ground workbench: pictures in " + out)
	quit()


## One sheet for one kind of blow: a row for each kind of ground, the views across, the "before" beside each "after".
func _sheet(kind: String, looks: Array, wide: Dictionary) -> void:
	var per: int = 2 if before != "" else 1
	var label := 130
	var head := 46
	var size := Vector2i(label + views.size() * per * (CELL.x + 4), head + looks.size() * (CELL.y + 4))
	var vpn := SubViewport.new()
	vpn.size = size
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	var back := ColorRect.new()
	back.color = Color(0.08, 0.08, 0.09)
	back.size = size
	vpn.add_child(back)
	_word(vpn, "%s   seed %d   power %d" % [kind, seed_, int(power)], Vector2(8, 4))
	for v in range(views.size()):
		for s in range(per):
			var word: String = views[v] + ("" if per == 1 else ["   before", "   after"][s])
			_word(vpn, word, Vector2(label + (v * per + s) * (CELL.x + 4), 24))
	for r in range(looks.size()):
		var y: int = head + r * (CELL.y + 4)
		_word(vpn, looks[r] + ("" if not wide.has(looks[r]) else "\n%d wide" % int(wide[looks[r]])), Vector2(8, y + CELL.y / 2))
		for v in range(views.size()):
			var name: String = "%s-%s-%s.png" % [kind, looks[r], views[v]]
			for s in range(per):
				var dir: String = before if per == 2 and s == 0 else out
				var at := Vector2(label + (v * per + s) * (CELL.x + 4), y)
				var file: String = dir.path_join(name)
				if not FileAccess.file_exists(file):
					_word(vpn, "no picture", at + Vector2(8, 8))
					continue
				var img := Image.load_from_file(file)
				img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
				var pic := TextureRect.new()
				pic.texture = ImageTexture.create_from_image(img)
				pic.position = at
				vpn.add_child(pic)
	for k in range(3):
		await RenderingServer.frame_post_draw
	vpn.get_texture().get_image().save_png(out.path_join("sheet-%s.png" % kind))
	vpn.queue_free()


func _word(to: Node, text: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	to.add_child(l)
