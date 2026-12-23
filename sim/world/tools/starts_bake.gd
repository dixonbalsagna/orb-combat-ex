extends SceneTree
## Writes data/biomes/starts-baked.json: the first fight's start of planets 1 to 12 at medium size, so a match reads it at once (WorldStarts.baked). Run it after any change to the planet generator, the far places, the
## lakes or starts.json's search (starts_baked_check fails until then). A few minutes. The search reads the ground with the trench on, as the copy that turns the starts on has it.
##   godot --headless --path . --script res://sim/world/tools/starts_bake.gd [-- --trench=off --dry]   (--dry prints and writes nothing)

const PLANETS := 12


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var trench: bool = not ("--trench=off" in args)
	WorldContact.errors()
	WorldTrench.setOn(trench)
	var rows: PackedStringArray = []
	for p in range(1, PLANETS + 1):
		var t0: int = Time.get_ticks_msec()
		var J := WorldStarts.job({"planet": p, "planetGen": 3, "planetSize": "medium", "horde": false, "intro": false}, true)
		var n: int = 0
		while not J.step(2000) and n < 100000:
			n += 1
		if not J.done:
			push_error("starts_bake: planet %d did not finish" % p)
			quit(1)
			return
		var e: Dictionary = WorldStarts.bakeEntry(J)
		var line: String = "  {\"planet\": %d}" % p
		if e.has("arena"):
			line = "  {\"planet\": %d, \"two\": %s, \"arena\": %s}" % [p, "true" if e.two else "false", JSON.stringify(e.arena)]
		print("BAKE %d: %d ms: %s, kinds %s" % [p, Time.get_ticks_msec() - t0, line.strip_edges(), str(e.kinds.keys())])
		var kinds: PackedStringArray = []
		for k in e.kinds:
			var spots: PackedStringArray = []
			for s in e.kinds[k]:
				spots.append("     " + JSON.stringify(s))
			kinds.append("    \"%s\": [\n%s\n    ]" % [k, ",\n".join(spots)])
		rows.append(line.trim_suffix("}") + ", \"r\": %s, \"kinds\": {\n%s\n   }}" % [JSON.stringify(e.r), ",\n".join(kinds)])
	var text: String = "{\n \"schema\": \"%s\",\n" % WorldStarts.BAKED_SCHEMA
	text += " \"_about\": \"The starts of planets 1 to 12, medium size, worked out ahead: the first fight's, so a match reads it at once (WorldStarts.baked), and every kind's spots, so the menu has them all without a search (WorldStarts.job). Written by sim/world/tools/starts_bake.gd: never by hand. A planet with no arena has no start: the match starts as today. ground: the data it was read on; on another the game starts as today and starts_baked_check fails.\",\n"
	text += " \"size\": \"medium\",\n \"gen\": 3,\n \"trench\": %s,\n \"ground\": \"%s\",\n \"starts\": [\n%s\n ]\n}\n" % ["true" if trench else "false", WorldStarts.groundKey(), ",\n".join(rows)]
	if "--dry" in args:
		print(text)
	else:
		var f := FileAccess.open(WorldStarts.BAKED, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print("BAKE done, %d planets" % PLANETS)
	quit(0)
