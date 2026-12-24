extends SceneTree
## The feet check (Rendering, A1 clipping; the stand-in's planet design §6): a fighter's feet as drawn against the ground as drawn,
## computer against computer on the tile ground, through the game's own main with its own setup (so the opening plays), every frame
## for each fighter standing (his y within 1 unit of the sim's ground at both ticks the picture lies between: on the tick he lands he is still drawn coming down):
##   the ground drawn under him: the triangle of the pane's own mesh at the place he is drawn (DrawnGround: the tile on screen, not the finest there is);
##   his feet as drawn: his view's own place.
## Until 2026-12-22 it read the finest tile (RenderTileField.height_at) at the match's place and worked his feet out from the same lift the game does, so it passed while a
## thrown body slid up to 88 units over the ground on screen. --no-lift puts his feet at the height the match has him at, whatever ground is drawn: it must fail.
## Passes when no sample is more than WORST units off either way and at most SHARE of them are more than OVER off.
## Needs the tile ground on (the globe ground by default, or --tiles). A long gate: about 20 minutes, run it at below-normal priority.
## The tiles fill on the work clock (RenderTileField.steady_fill, as a capture's: play's slice at an ordinary frame), so what's baked by a
## frame doesn't hang on this machine's speed or load, and a run reads the same every time. On the wall clock a headless frame is slow,
## the fill took play's least slice, and the same seed passed on one run and failed on the next.
##   godot --headless --path . --script res://render/tools/feet_check.gd [-- --seeds=1,2,... --ticks=1800 --size=small --split --slow --no-lift | --heap]
## --size: World's planetSize (a size the data holds plays as named: WorldPlanetSize.heldOverride, a tool's way in). --split: the split screen attached,
## as the game has it, each fighter read through the pane nearest him (at big the panes part, and the single view's tiles are not his).
## --heap: a short run of its own (half a minute): both stand still, and a heap of rubble comes up under them on the strip, as a fallen building's does where World keeps it off its store. Until 2026-12-24
## whoever stood on one was drawn as high over it again as the heap is.
## --slow: a slow machine, on the same work clock: the fill gets play's least slice (TILE_FILL_US) and no frame room for its urgent budget.

const DrawnGround = preload("res://render/tools/drawn_ground.gd")

var main: Node
var seeds: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
var ticks: int = 1800
var SIZE: String = ""   # --size: the planet size to play (World's setup key planetSize)
var SPLIT: bool = false   # --split: the split screen attached, as the game has it (main attaches it unless --nosplit); each fighter read through the pane nearest him
var SLOW: bool = false   # --slow: a slow machine's fill (the header)
var BARE: bool = false   # --no-lift: his feet at the match's own height (the header)
var HEAP: bool = false   # --heap: rubble under the two who stand (the header)
const OVER: float = 8.0
const WORST: float = 25.0
const SHARE: float = 0.03   # a ratchet (the EP, 2026-11-14): 4% while feet stood on grooves the tiles didn't draw, 3% once a body's own column took his own lift, then lower


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--size="):
			SIZE = a.substr(7)
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a == "--split":
			SPLIT = true
		elif a == "--slow":
			SLOW = true
		elif a == "--no-lift":
			BARE = true
		elif a == "--heap":
			HEAP = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true   # the fill on the work clock: the same every run, whatever the machine (the header)
	if SLOW:
		RenderTileField.steady_slice = RenderLook.TILE_FILL_US
		RenderTileField.steady_room = false
	if not RenderTileGround.on:
		print("feet check FAILED: the tile ground is off (it needs the globe ground on, or --tiles)")
		quit(1)
		return
	if SPLIT:
		main.split_view = SplitView.new()
		main.add_child(main.split_view)
		main.split_view.attach(main)
	if HEAP:
		await _heap()
		return
	var n_all: int = 0
	var n_over: int = 0
	var worst: float = 0.0
	for seed in seeds:
		if SIZE != "":
			WorldPlanetSize.heldOverride = true   # a size the data holds plays as named (a tool may; World's size_check)
		main.start_match(seed, {"p1": true, "p2": true}, ({"planetSize": SIZE} if SIZE != "" else main._match_setup(seed)).merged({"horde": false}))   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
		while main.host.loading():
			main.frame(1.0 / 60.0)
		var S: SimState = main.host.S
		var pane = main.pane
		var P: PlanetView = pane.planet
		var tf: RenderTileField = P.tile_field
		var t_end: int = main.host.ticks + ticks
		var n: int = 0
		var over: int = 0
		var w: float = 0.0
		var stood: Array = [[], []]   # which fighters stood at the last tick, and at this one
		var stood_t: int = -1
		var off_pane: int = 0   # --split: samples of a fighter outside every rendered pane's view (no picture shows his feet)
		while main.host.ticks < t_end and not (S.game.ko != null and S.game.koT > 3.0):
			main.frame(1.0 / 60.0)
			if main.host.loading() or S != main.host.S:
				break
			var al: float = main.host.alpha()
			if main.host.ticks != stood_t:
				stood_t = main.host.ticks
				stood = [stood[1], S.fighters.map(func(q): return absf(float(q.y) - WorldTerrain.groundY(S, float(q.x))) <= 1.0)]
			for i in range(S.fighters.size()):
				var F = S.fighters[i]
				var x: float = float(F.x)
				var z: float = float(F.z) if "z" in F else 0.0
				if i >= stood[0].size() or not bool(stood[0][i]) or not bool(stood[1][i]):
					continue
				if SPLIT:
					# the pane whose camera is nearest him, of the panes the split renders this frame (SplitFrame.active): a pane not rendered keeps its last
					# camera and bowls, perhaps a match old
					var bd: float = INF
					var lf = main.split_view.last_frame
					for k in range(main.panes.size()):
						var pw = main.panes[k]
						if pw == null or pw._tiles == null or (lf != null and k < lf.active.size() and not bool(lf.active[k])):
							continue
						var dd: float = absf(SimWrap.sdx(pw.view_cam_x, x))
						if dd < bd:
							bd = dd
							pane = pw
					if bd > pane.cam_rig.half_width(1280.0) * 1.25:
						off_pane += 1
						continue
					P = pane.planet
					tf = P.tile_field
				var tg = pane._tiles
				if tg == null or tf == null:
					continue
				var wx: float = main.host.fighter_x(i, al)
				var wz: float = main.host.fighter_z(i, al)
				var got: Array = DrawnGround.at(S, pane, tg, tf, DrawnGround.under(pane, tg, wx, wz))
				if got.is_empty():
					continue   # past the last tile drawn: no picture shows his feet
				var feet: float = DrawnGround.feet(pane, i, wx, wz) if not BARE else main.host.fighter_pose(i, al).y
				var gap: float = absf(feet - float(got[0]))
				n += 1
				w = maxf(w, gap)
				if gap > OVER:
					over += 1
		print("%s seed %d: %d standing samples, %d over %.0f units, the worst %.1f%s" % ["ok  " if (w <= WORST and float(over) <= SHARE * float(maxi(n, 1))) else "FAIL", seed, n, over, OVER, w, (" (%d outside every pane, not read)" % off_pane) if SPLIT else ""])
		# the tiles a new mark reached, baked again (RenderTileField's fair order): how many, their nodes, and the longest any waited, asked to begun
		var tfs: Dictionary = {}
		for pw in [main.pane] + (main.panes if SPLIT else []):
			if pw != null and pw.planet != null and pw.planet.tile_field != null:
				tfs[pw.planet.tile_field.get_instance_id()] = pw.planet.tile_field
		for q in tfs.values():
			print("    tiles baked again %d (%d nodes), the longest wait %d frames (%d past its due)" % [q.rebakes, q.rebake_nodes, q.rebake_wait_most, q.rebake_late_most])
		n_all += n
		n_over += over
		worst = maxf(worst, w)
	var ok: bool = worst <= WORST and float(n_over) <= SHARE * float(maxi(n_all, 1))
	print("%s %d seeds: %d standing samples, %d over %.0f units (%.1f%%, at most %.0f%%), the worst %.1f (at most %.0f)" % ["ok  " if ok else "FAIL", seeds.size(), n_all, n_over, OVER, 100.0 * float(n_over) / float(maxi(n_all, 1)), 100.0 * SHARE, worst, WORST])
	print("feet check %s" % ("passed" if ok else "FAILED"))
	quit(0 if ok else 1)


## --heap: a duel, both sticks held down. Once both have stood for half a second a mound of HEAP_H comes up under each, as WorldStructures lays a fallen building's (the strip's own mark and its rubble), and for a second they
## have to be drawn on the ground drawn.
const HEAP_H: float = 60.0
func _heap() -> void:
	main.start_match(1, {"p1": false, "p2": false}, main._match_setup(1).merged({"horde": false}, true))
	var S: SimState = null
	var stood: int = 0
	var laid: int = -1
	var n: int = 0
	var under: float = INF
	var w: float = 0.0
	var line: String = ""
	var down := SimIntent.new()   # both hold the stick down: with nothing held a fighter hovers
	down.my = -1.0
	for _k in range(3000):
		main.host.film_in = [down, down]
		main.frame(1.0 / 60.0)
		S = main.host.S
		if main.host.loading() or S.frame == null:
			continue
		stood = stood + 1 if range(2).all(func(i): return absf(float(S.fighters[i].y) - WorldTerrain.groundY(S, float(S.fighters[i].x))) <= 1.0) else 0
		if laid < 0 and stood >= 30:
			laid = main.host.ticks
			for i in range(2):
				var c0: int = int(SimWrap.wrap(float(S.fighters[i].x)) / SimConst.COL)
				for k in range(-12, 13):
					var c: int = posmod(c0 + k, SimConst.NC)
					var u: float = float(k) / 13.0
					S.deform[c] += HEAP_H * (1.0 - u * u) * (1.0 - u * u)
					S.rubble[c] += HEAP_H * (1.0 - u * u) * (1.0 - u * u)
				WorldTerrain.lowRefresh(S, c0, 16)
		if laid < 0 or main.host.ticks < laid + 10 or stood < 2:
			continue
		for i in range(2):
			var wx: float = main.host.fighter_x(i, main.host.alpha())
			var wz: float = main.host.fighter_z(i, main.host.alpha())
			var got: Array = DrawnGround.at(S, main.pane, main.pane._tiles, main.pane.planet.tile_field, DrawnGround.under(main.pane, main.pane._tiles, wx, wz))
			if got.is_empty():
				continue
			n += 1
			under = minf(under, RenderTileField.strip_at(S, wx))
			var gap: float = DrawnGround.feet(main.pane, i, wx, wz) - float(got[0])
			if absf(gap) > absf(w):
				w = gap
				line = "tick %d, fighter %d" % [main.host.ticks, i + 1]
		if main.host.ticks > laid + 70:
			break
	var ok: bool = n >= 60 and under >= 0.5 * HEAP_H and absf(w) <= OVER
	print("%s on a heap of rubble: %d standing samples, at least %.0f units of it under them, the worst %+.1f off the ground drawn (at most %.0f) %s" % ["ok  " if ok else "FAIL", n, under if n > 0 else 0.0, w, OVER, line])
	print("feet check %s" % ("passed" if ok else "FAILED"))
	quit(0 if ok else 1)
