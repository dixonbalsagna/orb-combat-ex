extends SceneTree
## Writes data/biomes/starts-baked.json: the first fight's start and every kind's spots, so a match reads them at once (WorldStarts.baked, WorldStarts.job). Planets 1 to 12 at medium size, and the planets the game
## can draw (world.json's pool, and its fixed planet) at every other size offered (sizes.json). Run it after any change to the planet generator, the far places, the lakes or starts.json's search
## (starts_baked_check fails until then). A few minutes. The search reads the ground with the trench on, as the copy that turns the starts on has it.
##   godot --headless --path . --script res://sim/world/tools/starts_bake.gd [-- --trench=off --dry --sizes-only]
## --dry prints and writes nothing. --sizes-only keeps the file's medium entries to the byte and works out the other sizes (the ground's data must be the file's).

const PLANETS := 12


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var trench: bool = not ("--trench=off" in args)
	var sizesOnly: bool = "--sizes-only" in args
	WorldContact.errors()
	WorldTrench.setOn(trench)
	var newSet: bool = WorldStarts.setName() == "new-planet"
	if ("--new" in args and not newSet) or (newSet and not (WorldDeep.on() and WorldRanges.isOn() and WorldFill.floodOn())):   # new planets asked for on a tree where the planet change is off
		push_error("starts_bake: asked for new planets, but the planet change is off here: run node tools/orb-state.mjs . first")
		quit(1)
		return
	var head: String = ""
	if sizesOnly:
		var B: Dictionary = WorldStarts.bakedData()
		if B.is_empty() or str(B.ground) != WorldStarts.groundKey() or (B.trench == true) != trench:
			push_error("starts_bake: --sizes-only needs a file read on today's ground data with the same trench; run a whole bake")
			quit(1)
			return
		head = FileAccess.get_file_as_string(WorldStarts.bakedPath())
		var cut: int = head.find(",\n \"sizes\": {")
		head = head.substr(0, cut) if cut >= 0 else head.strip_edges(false, true).trim_suffix("}").strip_edges(false, true)   # (up to the close of "starts")
	else:
		var rows: PackedStringArray = []
		for p in range(1, PLANETS + 1):
			var row: String = _row(p, "medium")
			if row == "":
				return
			rows.append(row)
		head = "{\n \"schema\": \"%s\",\n \"_about\": \"\",\n \"size\": \"medium\",\n \"gen\": 3,\n \"trench\": %s,\n \"ground\": \"%s\",\n \"starts\": [\n%s\n ]" % [WorldStarts.BAKED_SCHEMA, "true" if trench else "false", WorldStarts.groundKey(), ",\n".join(rows)]
	WorldDefault.data()
	var drawn: Array = [int(WorldDefault.data().fixed.planet)]
	for p in WorldDefault.data().random.pool:
		if not drawn.has(int(p)):
			drawn.append(int(p))
	drawn.sort()
	var blocks: PackedStringArray = []
	for name in WorldPlanetSize.names(true):
		var cols: int = WorldPlanetSize.colsOf({"planet": 1, "planetSize": name})
		if cols == SimConst.PLANET_NC_MEDIUM:
			continue
		var rows2: PackedStringArray = []
		for p in (range(1, 13) if name == "big" and WorldStarts.setName() != "" else drawn):   # the changed planets have a first fight at big size on all twelve
			var row2: String = _row(p, name)
			if row2 == "":
				return
			rows2.append(row2)
		blocks.append("  \"%s\": {\"cols\": %d, \"starts\": [\n%s\n  ]}" % [name, cols, ",\n".join(rows2)])
	var about: String = " \"_about\": \"Starts worked out ahead: the first fight's, so a match reads it at once (WorldStarts.baked), and every kind's spots, so the menu has them all without a search (WorldStarts.job). starts: planets 1 to 12 at medium size. sizes: the planets the game can draw at each other size offered. Written by sim/world/tools/starts_bake.gd: never by hand. A planet with no arena has no start: the match starts as today. ground: the data it was read on; on another the game starts as today and starts_baked_check fails.\","
	var at: int = head.find(" \"_about\":")
	var end: int = head.find("\n", at)
	var text: String = head.substr(0, at) + about + head.substr(end) + ",\n \"sizes\": {\n%s\n }\n}\n" % ",\n".join(blocks)
	if "--dry" in args:
		print(text)
	else:
		var f := FileAccess.open(WorldStarts.bakedPath(), FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print("BAKE done")
	quit(0)


## One planet's entry at one size, as the file holds it; "" (and the tool quits) when the search did not finish.
func _row(p: int, size: String) -> String:
	var t0: int = Time.get_ticks_msec()
	var J := WorldStarts.job({"planet": p, "planetGen": 3, "planetSize": size, "horde": false, "intro": false}, true)
	var n: int = 0
	while not J.step(2000) and n < 100000:
		n += 1
	if not J.done:
		push_error("starts_bake: planet %d %s did not finish" % [p, size])
		quit(1)
		return ""
	var e: Dictionary = WorldStarts.bakeEntry(J)
	var line: String = "  {\"planet\": %d}" % p
	if e.has("arena"):
		line = "  {\"planet\": %d, \"two\": %s, \"arena\": %s}" % [p, "true" if e.two else "false", JSON.stringify(e.arena)]
	var counts: PackedStringArray = []
	for k in WorldStarts.KINDS:
		counts.append("%s %d" % [k, e.kinds.get(k, []).size()])
	print("BAKE %s %d: %d ms, start %s, two %s; spots: %s" % [size, p, Time.get_ticks_msec() - t0, str(e.has("arena")), str(e.get("two", false)), ", ".join(counts)])
	var kinds: PackedStringArray = []
	for k in e.kinds:
		var spots: PackedStringArray = []
		for s in e.kinds[k]:
			spots.append("     " + JSON.stringify(s))
		kinds.append("    \"%s\": [\n%s\n    ]" % [k, ",\n".join(spots)])
	return line.trim_suffix("}") + ", \"r\": %s, \"kinds\": {\n%s\n   }}" % [JSON.stringify(e.r), ",\n".join(kinds)]
