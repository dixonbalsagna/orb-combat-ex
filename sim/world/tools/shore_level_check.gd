extends "res://sim/world/tools/check_base.gd"
# A hole beside the sea fills to the sea, never above it (World, 2026-11-28; sim/world/fill.gd _openLevel; docs/world/probe-pinned-rows.md row 1). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/shore_level_check.gd -- [--negative-control]
# The case: on the hand-made arena a crater by the coast raises the shore with its apron, and the shallows' water rides up with it for a moment; the fill read that and stood a bay 31 above the sea.
#   the trap     right after the dig a shore column's water still stands well above the sea (so the rows below test something)
#   the bay      the fill's level is the sea's, and no column the fill wets ends above it
#   the planet   on the default planet, craters inland of every coast on the line wet no land above the sea
#   at rest      on the arena, no shore column holds water above the sea when the match is laid, so the rule changes nothing until a blow lifts one
# --negative-control reads the old way: the bay rows must fail.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(setup: Dictionary) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"intro": false, "horde": false}
	su.merge(setup)
	SimCore.newMatch(S, 1, {}, su)
	S.out.fx.clear()
	return S


func _wet(S: SimState, i: int) -> float:
	return WorldTerrain.baseAt(S, i) + WorldTerrain.lowD(S)[i] + S.water[i] if S.water[i] >= WorldWater.MIN_DEPTH else -1.0e9


## Digs at x, runs the water until its windows close, and returns {"levels": the new fill windows' source levels, "lift": the highest water on a shore column right after the dig, "wet", "high": the LAND columns (ground
## above the shore line as laid) the fill wetted and the highest surface among them}. The sea's own columns are not counted: water the blow leaves stacked on them is another matter (World's report of 2026-11-28).
func _blow(S: SimState, x: float) -> Dictionary:
	var NC: int = SimConst.NC
	var c: int = int(SimWrap.wrap(x) / SimConst.COL)
	var before := S.water.duplicate()
	WorldCrater.dig(S, x, 25.0, null, "impact", 0.0, 1.0)
	var levels: Array = []
	for w in S.waterWin:
		if w.size() > 4 and int(w[4]) == 1 and int(w[9]) >= 0:
			levels.append(float(w[7]))
	var lift: float = -1.0e9
	for k in range(-120, 121):
		var i: int = posmod(c + k, NC)
		if WorldTerrain.baseAt(S, i) < WorldWater.SHORE_WET and S.water[i] >= WorldWater.MIN_DEPTH:
			lift = maxf(lift, _wet(S, i))
	var n: int = 0
	while not S.waterWin.is_empty() and n < 4000:
		WorldWater.step(S)
		n += 1
	var wet: int = 0
	var high: float = -1.0e9
	for k in range(-120, 121):
		var i: int = posmod(c + k, NC)
		if WorldTerrain.baseAt(S, i) >= WorldWater.SHORE_WET and before[i] < WorldWater.MIN_DEPTH and S.water[i] >= WorldWater.MIN_DEPTH:
			wet += 1
			high = maxf(high, _wet(S, i))
	return {"levels": levels, "lift": lift, "wet": wet, "high": high}


## The arena's west shore: the first dry column inland of it, as probe.gd finds it.
func _westShore(S: SimState) -> float:
	var j: int = int(8300.0 * SimConst.PS / SimConst.COL) + 400
	while j > 0 and (S.base[j] < WorldWater.SHORE_WET or S.water[j] > 0.0):
		j -= 1
	return float(j) * SimConst.COL


func _atRest(S: SimState, label: String) -> void:
	var shore: int = 0
	var above: int = 0
	for i in range(SimConst.NC):
		if WorldTerrain.baseAt(S, i) < WorldWater.SHORE_WET and S.water[i] >= WorldWater.MIN_DEPTH:
			shore += 1
			if _wet(S, i) > WorldWater.SEA_LEVEL + 1.0:
				above += 1
	ok(above == 0, "%s at rest: %d of %d shore columns hold water above the sea" % [label, above, shore])


func _init() -> void:
	if Array(OS.get_cmdline_user_args()).has("--negative-control"):
		WorldFill._shoreFree = true
	WorldPin.arena()
	ok(WorldFill.on(), "water v2 is on in the data")
	var A: SimState = _match({})
	_atRest(A, "arena")
	var x: float = _westShore(A) - 1200.0
	var r: Dictionary = _blow(A, x)
	ok(r.lift > 28.0, "the trap: right after the dig a shore column's water stands %.1f above the sea" % r.lift)
	ok(not r.levels.is_empty() and r.levels.max() <= WorldWater.SEA_LEVEL + 0.001, "the bay's fill takes the sea's level (%s)" % str(r.levels))
	ok(r.wet > 0 and r.high <= WorldWater.SEA_LEVEL + 1.0, "the bay fills %d columns, none above the sea (highest %.2f)" % [r.wet, r.high])
	SimCore.dispose(A)
	var planet: Dictionary = {"planet": 7, "touch": 3, "planetGen": 3}
	var P0: SimState = _match(planet)
	var NC: int = SimConst.NC
	var coasts: Array = []   # [the land column next to the sea, +1 or -1 toward land]
	for i in range(NC):
		var here: bool = WorldTerrain.baseAt(P0, i) < WorldWater.RESERVOIR_BASE
		var there: bool = WorldTerrain.baseAt(P0, posmod(i + 1, NC)) < WorldWater.RESERVOIR_BASE
		if here != there:
			var land: int = posmod(i + 1 if here else i, NC)
			if coasts.is_empty() or absi(land - int(coasts[-1][0])) > 60:
				coasts.append([land, 1 if here else -1])
	SimCore.dispose(P0)
	var trials: int = 0
	var wetted: int = 0
	var worst: float = -1.0e9
	for c in coasts:
		for inland in [400.0, 1200.0]:
			var S: SimState = _match(planet)
			var res: Dictionary = _blow(S, SimWrap.wrap((float(c[0]) + 0.5) * SimConst.COL + float(c[1]) * inland))
			trials += 1
			if res.wet > 0:
				wetted += 1
				worst = maxf(worst, res.high)
			SimCore.dispose(S)
	ok(trials > 0 and worst <= WorldWater.SEA_LEVEL + 1.0, "planet 7: %d craters inland of %d coasts, %d wetted land, the highest %s" % [trials, coasts.size(), wetted, "-" if wetted == 0 else "%.2f" % worst])
	print("SHORELEVEL: %d check(s) failed%s" % [fails, " (negative control)" if WorldFill._shoreFree else ""])
	end_check(0)
