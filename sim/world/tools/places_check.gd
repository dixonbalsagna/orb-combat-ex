extends SceneTree
## The towns of the changed planets (data/biomes/places-new-planet.json, written by places_bake.gd). Always: the table holds every planet at every size offered, each with that planet's number of towns, and with
## the planet change off it isn't used. With the change on (the new-planet set): the table is current, and the planets asked for keep at least 95 in 100 of today's buildings, landmarks among them.
##   godot --headless --path . --script res://sim/world/tools/places_check.gd [-- --planets=7,4 --size=medium]

const SHORT: Dictionary = {"2560/12": 0.85}   # sets that can't keep 95 in 100: small planet 12's two cities stand half in the sea or on steep ground wherever they're put

var failed: int = 0


func _ok(good: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if good else "FAIL", what])
	if not good:
		failed += 1


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


func _init() -> void:
	var T: Dictionary = WorldPlacesTable.data()
	_ok(not T.is_empty(), "there is a table")
	var on: bool = WorldStarts.setName() == "new-planet"
	var sizes: PackedStringArray = WorldPlanetSize.names(true)
	var missing: String = ""
	for size in sizes:
		var cols: String = str(WorldPlanetSize.colsOf({"planet": 1, "planetSize": size}))
		for p in range(1, 13):
			if not T.get("sizes", {}).get(cols, {}).has(str(p)) or not T.get("today", {}).get(cols, {}).has(str(p)):
				missing += " %s/%d" % [size, p]
	_ok(missing == "", "every planet at every size offered has a row (missing:%s)" % (missing if missing != "" else " none"))
	if not on:
		WorldClimate.useGen(3)
		SimConst.setPlanet(int(WorldPlanetSize.colsOf({"planet": 7, "planetSize": "medium"})))
		WorldPlanet.forget()
		var P: WorldPlanet.Planet = WorldPlanet.make(7)
		_ok(not WorldPlacesTable.used() and WorldPlacesTable.rowsFor(P).is_empty(), "with the planet change off the table is not used")
	else:
		_ok(WorldPlacesTable.wanted() and WorldPlacesTable.changed().is_empty(), "with the planet change on the table is in date (changed since it was made: %s; bake it again with places_bake.gd)" % (", ".join(WorldPlacesTable.changed()) if not WorldPlacesTable.changed().is_empty() else "nothing"))
		_ok(WorldPlacesTable.used(), "and it is read")
		var size: String = _arg("size", "medium")
		var circ: Dictionary = {}
		for ps in _arg("planets", "7,4").split(","):
			var p: int = int(ps)
			var cols: int = WorldPlanetSize.colsOf({"planet": p, "planetSize": size})
			SimConst.setPlanet(cols)
			WorldClimate.useGen(3)
			WorldPlanet.forget()
			var P: WorldPlanet.Planet = WorldPlanet.make(p)
			circ = WorldPlanet.circleOf([1.0, 0.0, 0.0], [0.0, 0.0, 1.0])
			var rows: Array = T.sizes[str(cols)][str(p)]
			_ok(WorldPlacesTable.used() and P.n == rows.size(), "%s planet %d has its %d towns from the table" % [size, p, rows.size()])   # (the count alone passes on towns drawn fresh)
			var total: int = 0
			for i in range(P.n):
				var S: SimState = SimCore.createSim()
				S.fieldRecs = WorldField.recordsOf(P, [i])
				total += WorldPlan.LayFreeJob.new(S, P, i, circ).finish().buildings.size()
				SimCore.dispose(S)
			var was: int = int(T.today[str(cols)][str(p)])
			var floor_: float = float(SHORT.get("%d/%d" % [cols, p], 0.95))
			_ok(float(total) >= floor_ * float(was), "%s planet %d keeps %d of today's %d buildings (%.1f%%, floor %d%%)" % [size, p, total, was, 100.0 * float(total) / float(was), int(100.0 * floor_)])
	print("  (the change %s)" % ("on" if on else "off"))
	print("PLACES CHECK: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)
