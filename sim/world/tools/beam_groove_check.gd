extends SceneTree
# horde-default: the stage is the check's own and it runs on main's data and in Orb's state
## beam_groove (craters.json): a beam's groove by the firer's form. One match per reading on the default world; one scorch sample under a fighter of each
## form, the drop of the ground at its middle and across it, with the block off and on. Form 4's factors are 1: on must equal off there (the control that
## the factor is what changes the others). The last line is the verdict.
##
##   godot --headless --path . --script res://sim/world/tools/beam_groove_check.gd

var failed: int = 0


func _say(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])


## [depth at the middle, how wide the cut is, units] of one sample.
func _cut(tier: int, block: Dictionary) -> Array:
	var P: Dictionary = WorldCraters.parsed()
	if block.is_empty():
		P.erase("beamGroove")
	else:
		P["beamGroove"] = block
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {})
	var x: float = float(S.fighters[0].x) + 3000.0
	S.fighters[0].tier = tier
	var before: Array = []
	for i in range(-80, 81):
		before.append(WorldTerrain.groundY(S, x + i * 16.0))
	WorldCrater.scorch(S, x, float(tier), "", S.fighters[0])
	var deep: float = 0.0
	var wide: int = 0
	for i in range(-80, 81):
		var drop: float = before[i + 80] - WorldTerrain.groundY(S, x + i * 16.0)
		if i == 0:
			deep = drop
		if drop > 1.0:
			wide += 16
	SimCore.dispose(S)
	return [deep, wide]


func _initialize() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/craters.json"))
	var block: Dictionary = j.get("beamGroove", {}).duplicate(true)
	block["enabled"] = true
	print("beam groove check: the data file has it %s" % ("on" if WorldCraters.parsed().has("beamGroove") else "off"))
	for tier in [1, 2, 3, 4]:
		var off: Array = _cut(tier, {})
		var on: Array = _cut(tier, block)
		var same: bool = on[0] == off[0] and on[1] == off[1]
		var small: bool = on[0] < off[0] and on[1] < off[1]
		_say(off[0] > 0.0 and (same if tier == 4 else small), "form %d: depth %.1f to %.1f units, width %d to %d units" % [tier, off[0], on[0], off[1], on[1]])
	print("BEAM GROOVE CHECK: %s (%d failed)" % ["PASS" if failed == 0 else "FAIL", failed])
	quit(0 if failed == 0 else 1)
