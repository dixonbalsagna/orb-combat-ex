extends SceneTree
# horde-default: the stage is the check's own and it runs on main's data and in Orb's state
## beam_depth (craters.json): a beam harms what it passes near. One beam-path blast (the same call the beam makes, at form 1) in front of a house near the
## fight's plane and in front of a house far behind it, each in a fresh match, with the block off and on. Off, both are harmed (the control: today a far house
## falls to a blast it is nowhere near in depth); on, only the near one. The last line is the verdict.
##
##   godot --headless --path . --script res://sim/world/tools/beam_depth_check.gd

var failed: int = 0


func _say(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])


## The hp a house lost to one blast in front of it: house chosen as the first one whose nearest face is lo to hi units from the fight's plane.
func _blow(lo: float, hi: float, block: Dictionary) -> Array:
	var P: Dictionary = WorldCraters.parsed()
	if block.is_empty():
		P.erase("beamDepth")
	else:
		P["beamDepth"] = block
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {})
	var out: Array = [-1.0, 0.0]
	for b in S.buildings:
		if b.alive and not WorldSettle.noTarget(b.landmark) and WorldStructures.dz(b) >= lo and WorldStructures.dz(b) <= hi:
			var had: float = b.hp
			S.fighters[0].tier = 1
			var x: float = b.x
			var y: float = WorldStructures.baseY(S, b) + 50.0
			WorldStructures.damageArea(S, x, y, 272.0, 400.0, S.fighters[0], false, 0.0, -1, 0.0, 1.0, "area", WorldStructures.beamZ(null, x, y))
			out = [had - b.hp, WorldStructures.dz(b) / 75.0]
			break
	SimCore.dispose(S)
	return out


func _initialize() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/craters.json"))
	var block: Dictionary = j.get("beamDepth", {}).duplicate(true)
	block["enabled"] = true
	print("beam depth check: the data file has it %s" % ("on" if WorldCraters.parsed().has("beamDepth") else "off"))
	for house in [["near", 0.0, 250.0], ["far", 1100.0, 2000.0]]:
		var off: Array = _blow(house[1], house[2], {})
		var on: Array = _blow(house[1], house[2], block)
		if off[0] < 0.0:
			_say(false, "no %s house found" % house[0])
		elif house[0] == "near":
			_say(off[0] > 0.0 and on[0] > 0.0, "near house, %.1f bh back: lost %.0f hp off, %.0f on" % [off[1], off[0], on[0]])
		else:
			_say(off[0] > 0.0 and on[0] == 0.0, "far house, %.1f bh back: lost %.0f hp off, %.0f on" % [off[1], off[0], on[0]])
	print("BEAM DEPTH CHECK: %s (%d failed)" % ["PASS" if failed == 0 else "FAIL", failed])
	quit(0 if failed == 0 else 1)
