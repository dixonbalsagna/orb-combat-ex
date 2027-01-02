extends "res://sim/world/tools/check_base.gd"
## "Is this built ground" (WorldContact.townAt) on a match of the new planets (World, 28 December): it names a village or a city exactly where the contact's table paves, and the line's biome alone never does.
## Planets 7, 4, 5 and 9 at big, each at its prepared start where the file has one. Ends on "TOWNGROUNDCHECK: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/town_ground_check.gd [-- --negative-control]
## --negative-control asks the line's biome (WorldBiomes.biomeAt, what callers ask today) in townAt's place: the rows that find a town must fail.

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _built(S: SimState, x: float) -> String:
	if not control:
		return WorldContact.townAt(S, x)
	var b: String = WorldBiomes.biomeAt(x)
	return b if b == "village" or b == "city" else ""


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	for planet in [7, 4, 5, 9]:
		var su: Dictionary = {"intro": false, "horde": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "big"}
		var S := SimCore.createSim()
		SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
		if S.frame == null:
			ok(false, "planet %d: a field world (none here, so nothing was asked)" % planet)
			SimCore.dispose(S)
			continue
		var town: int = 0
		var open_: int = 0
		var wrong: int = 0
		var at: float = -1.0
		for i in range(SimConst.NC):
			var x: float = (float(i) + 0.5) * SimConst.COL
			var t: String = _built(S, x)
			var paved: bool = (WorldContact._surfCode(S, i) & 4) != 0
			if t != "":
				town += 1
				at = x
			else:
				open_ += 1
			if (t != "") != paved:
				wrong += 1
		ok(town > 0 and open_ > 0, "planet %d: the line has built ground and open ground: %d columns built, %d open" % [planet, town, open_])
		ok(town > 0 and wrong == 0, "planet %d: built exactly where the contact's table paves: %d columns disagree" % [planet, wrong])
		if at >= 0.0:
			var su_: String = WorldContact.surfaceAt(S, at)
			ok(su_ == "paving" or su_ == "rubble", "planet %d: a built column nothing has dug reads paving underfoot: %s" % [planet, su_])
		SimCore.dispose(S)
	print("TOWNGROUNDCHECK: %d check(s) failed%s" % [bad, " (negative control)" if control else ""])
	end_check(0 if bad == 0 else 1)
