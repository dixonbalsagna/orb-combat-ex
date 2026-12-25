extends SceneTree
## Who is drawn under water (GroundField.under_level; docs/rendering/geometry-and-warmup.md, "A body going under water"), on a planet, against the match's own water (WorldWater.surfaceAt):
##   1. ring: at every column of the ring a body just under the water is under it, to its level, and one just over it isn't; over dry ground nobody is;
##   2. holes: the same in holes a fight dug through dry land to under the sea's level; there the old ground stands over the water, so a body on it or in the air over it is not under;
##   3. drawn: a fighter moved down through such a hole is drawn under water when he is under it, and never over it.
##   godot --headless --path . --script res://render/tools/under_level_check.gd [-- --as-before]
## --as-before: the level read from the ground as it was before the fight (until 2026-12-25): rows 1 and 2 must fail.
## The last line is "UNDER LEVEL: N check(s) failed".

const HOLES: int = 8
const HITS: int = 6          # beams a hole, of BEAM's power, and the frames its water gets to run in
const BEAM: float = 60.0
const FILL: int = 60
const NEAR: float = 40.0   # a body this near the surface is between two frames' heights: not asked

var main: Node
var failed: int = 0
var as_before: bool = false


func _initialize() -> void:
	as_before = OS.get_cmdline_user_args().has("--as-before")
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	failed += 0 if cond else 1
	print(("ok   " if cond else "FAIL ") + what)


func _level(S: SimState, x: float, y: float) -> float:
	if not as_before:
		return GroundField.under_level(S, x, y)
	var c: int = int(SimWrap.wrap(x) / SimConst.COL) % SimConst.NC
	var gr: float = S.base[c] + S.deform[c]
	var lv: float = gr + S.water[c]
	if S.base[c] < WorldWater.RESERVOIR_BASE:
		lv = WorldWater.SEA_LEVEL
	return lv if lv - gr >= RenderLook.LAKE_BANDS.x and y < lv else GroundField.NO_SHORE


## Column c's answer against the match's water: "" when right; wet[0] counts those deep enough to hide a body.
func _column(S: SimState, c: int, wet: Array) -> String:
	var x: float = (float(c) + 0.5) * SimConst.COL
	var at: float = WorldWater.surfaceAt(S, x)
	var deep: bool = at != WorldWater.DRY and WorldWater.depthOf(S, c) >= RenderLook.LAKE_BANDS.x
	if not deep:
		var no: float = _level(S, x, -1.0e6)
		return "" if no == GroundField.NO_SHORE else "column %d has no deep water, and a body in it is under %.1f" % [c, no]
	wet[0] += 1
	var below: float = _level(S, x, at - 5.0)
	var over: float = _level(S, x, at + 5.0)
	if absf(below - at) < 0.01 and over == GroundField.NO_SHORE:
		return ""
	return "column %d, water at %.1f: a body 5 under it reads %.1f, one 5 over it %.1f" % [c, at, below, over]


func _run() -> void:
	await process_frame
	main.start_match(4, {"p1": false, "p2": false}, {"planet": 4, "touch": 3, "planetGen": 2, "horde": false, "intro": false})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	for t in range(3):
		main.frame(1.0 / 60.0)
	_ok(S.frame != null and GroundField.gen2_ring(S), "the match is on a planet")
	var wet: Array = [0]
	var bad: Array = []
	for c in range(SimConst.NC):
		var w: String = _column(S, c, wet)
		if w != "":
			bad.append(w)
	_ok(wet[0] > 100 and bad.is_empty(), "%d columns of the ring, %d under deep water: %d read wrong %s" % [SimConst.NC, wet[0], bad.size(), "" if bad.is_empty() else bad[0]])
	# The holes: dry land not far over the sea, well apart, each dug to under it.
	var holes: Array = []
	var was: Dictionary = {}
	var c0: int = 0
	while c0 < SimConst.NC and holes.size() < HOLES:
		var g: float = WorldTerrain.baseAt(S, c0)
		if g > 20.0 and g < 220.0 and WorldWater.depthOf(S, c0) < WorldWater.MIN_DEPTH and WorldWater.depthOf(S, (c0 + 60) % SimConst.NC) < WorldWater.MIN_DEPTH:
			for k in range(-60, 61):
				was[posmod(c0 + k, SimConst.NC)] = WorldTerrain.baseAt(S, posmod(c0 + k, SimConst.NC))
			holes.append(c0)
			c0 += 150
		c0 += 1
	for t in range(HITS * 4):   # as a beam's hit digs them (WorldCrater.dig), so that water runs in as it does in a match
		if t % 4 == 0:
			for h in holes:
				WorldCrater.dig(S, (float(h) + 0.5) * SimConst.COL, WorldCrater.beamStrikeEnergy(BEAM), S.fighters[0], "beam", 1.0, 1.0, true)
		main.frame(1.0 / 60.0)
	for t in range(FILL):
		main.frame(1.0 / 60.0)
	wet = [0]
	bad = []
	var stood: int = 0   # wet columns whose old ground stands over the water: where a body on it isn't under
	var stood_bad: int = 0
	var spot: int = -1
	for c in was:
		var n: int = wet[0]
		var w: String = _column(S, c, wet)
		if w != "":
			bad.append(w)
		if wet[0] > n and float(was[c]) > WorldWater.surfaceAt(S, (float(c) + 0.5) * SimConst.COL) + 5.0:
			stood += 1
			if _level(S, (float(c) + 0.5) * SimConst.COL, float(was[c])) != GroundField.NO_SHORE:
				stood_bad += 1
			if spot < 0 or WorldWater.depthOf(S, c) > WorldWater.depthOf(S, spot):
				spot = c
	print("     the water a fight let in (S.water) stands in %d of those columns" % [was.keys().filter(func(c: int) -> bool: return S.water[c] >= RenderLook.LAKE_BANDS.x).size()])
	_ok(stood > 50 and bad.is_empty() and stood_bad == 0, "%d holes, %d of %d columns under deep water: %d read wrong %s; at %d the old ground stood over the water, and a body at its height is under in %d" % [holes.size(), wet[0], was.size(), bad.size(), "" if bad.is_empty() else bad[0], stood, stood_bad])
	if spot < 0:
		_done()
		return
	var x: float = (float(spot) + 0.5) * SimConst.COL
	var lv: float = WorldWater.surfaceAt(S, x)
	var seen: Array = [0, 0]
	var wrong: Array = []
	for t in range(80):
		var f = S.fighters[0]
		f.x = x
		f.z = 0.0
		f.y = lv + 300.0 - 7.0 * float(t)
		f.vx = 0.0
		f.vy = 0.0
		main.frame(1.0 / 60.0)
		var v: FighterView = main.pane.fighter_views[0]
		var y: float = S.fighters[0].y
		if absf(y - lv) < NEAR or absf(SimWrap.sdx(x, S.fighters[0].x)) > SimConst.COL or not v.visible:
			continue
		var is_under: bool = y < lv
		seen[int(is_under)] += 1
		if (v.anim_body._hull.next_pass != null) != is_under:
			wrong.append("at %.0f with the water at %.0f" % [y, lv])
	_ok(seen[0] > 10 and seen[1] > 10 and wrong.is_empty(), "a fighter moved down through a hole: %d frames over its water, %d under it, drawn wrong on %d %s" % [seen[0], seen[1], wrong.size(), "" if wrong.is_empty() else wrong[0]])
	_done()


func _done() -> void:
	print("UNDER LEVEL: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)
