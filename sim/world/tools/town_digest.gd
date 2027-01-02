extends SceneTree
## A mark of every building of big planets 7, 4, 5 and 9 as a match starts them: run on two trees to show a switch that is off changes nothing.
##   godot --headless --path . --script res://sim/world/tools/town_digest.gd

func _initialize() -> void:
	var S := SimState.new()
	for planet in [7, 4, 5, 9]:
		var j = SimCore.beginMatch(S, 1, {}, {"planet": planet, "planetGen": 3, "planetSize": "big", "horde": true, "waves": 2, "v2": [true, true], "touch": 1})
		while not j.step():
			pass
		var rows: Array = []
		for b in S.buildings:
			rows.append([b.x, b.z, b.w, b.d, b.h, b.row, b.maxhp, b.place, b.plan])
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(var_to_bytes(rows))
		print("town digest: planet %d, %d buildings, %s" % [planet, rows.size(), h.finish().hex_encode().substr(0, 16)])
	SimCore.dispose(S)
	quit(0)
