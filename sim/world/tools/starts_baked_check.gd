extends "res://sim/world/tools/check_base.gd"
## The baked starts (data/biomes/starts-baked.json, WorldStarts.baked): read at once, only where they hold, and not stale. The search is run again for two planets (planet 7, where the game starts, and one that moves
## with the day) and compared; -- --all does all twelve, after a change to the generator. A failure here: run sim/world/tools/starts_bake.gd.
##   godot --headless --path . --script res://sim/world/tools/starts_baked_check.gd [-- --all | --planets=3,9]

var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _setup(p: int) -> Dictionary:
	return {"planet": p, "planetGen": 3, "planetSize": "medium", "horde": false, "intro": false}


## Both fighters on the ground at the first tick with control, on every start in the file, with the entrance skipped and played (QA, 22 December: on planets 6 and 8 the rival
## started in the air, level with the other, and a throw sent it across).
func _stand(entries: Dictionary) -> void:
	for how in ["skip", true]:
		var bad: Array = []
		var most: float = 0.0
		var n: int = 0
		for p in entries:
			if not entries[p].has("arena"):
				continue
			var su: Dictionary = _setup(p)
			su["intro"] = how
			su["arena"] = entries[p].arena.duplicate()
			su.arena["cols"] = int(su.arena.cols)
			var S: SimState = SimCore.createSim()
			SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
			var t: int = 0
			while S.intro != null and S.intro.left > 0 and t < 1500:
				SimCore.step(S, [SimIntent.new(), SimIntent.new()])
				t += 1
			n += 1
			for f in [S.fighters[0], S.fighters[1]]:
				var h: float = (f.y - WorldTerrain.groundY(S, f.x, f.z)) / 75.0
				most = maxf(most, absf(h))
				if absf(h) > 0.1:
					bad.append("planet %d %s %.2f" % [p, f.name, h])
			SimCore.dispose(S)
		ok(n == entries.size() and bad.is_empty(), "the entrance %s: both stand on the ground at the first tick with control on all %d starts (most %.2f body heights off: %s)" % ["played" if how is bool else "skipped", n, most, str(bad)])


func _init() -> void:
	ok(WorldStarts.dataErrors().is_empty(), "starts.json is clean (%s)" % str(WorldStarts.dataErrors()))
	var B: Dictionary = WorldStarts.bakedData()
	var entries: Dictionary = {}
	for e in B.get("starts", []):
		entries[int(e.planet)] = e
	ok(not B.is_empty() and entries.size() == 12 and entries.has(1) and entries.has(12), "starts-baked.json reads, with planets 1 to 12 (%d)" % entries.size())
	if B.is_empty():
		_done()
		return
	ok(str(B.ground) == WorldStarts.groundKey(), "it was read on today's ground data (run sim/world/tools/starts_bake.gd if not)")
	WorldContact.errors()
	WorldTrench.setOn(B.trench == true)
	var empty: Array = []
	for p in entries:
		var Q := WorldStarts.job(_setup(p))
		if not Q.done or Q.kinds().is_empty() or Q.start("surprise", 0, {}).is_empty():
			empty.append(p)
	ok(empty.is_empty(), "all twelve planets come with their kinds: the menu's job is done at once and Surprise me has a start (%s)" % str(empty))
	ok(not WorldStarts.job(_setup(13)).done and not WorldStarts.job(_setup(7), true).done, "a planet not in the file, or a search asked for, is still searched")
	# starts.json dealSpot: Surprise me's own scene for a card on a planet; a kind picked by hand keeps its own spots
	var control: bool = "--negative-control" in OS.get_cmdline_user_args()
	var spots: Dictionary = WorldStarts.data().get("dealSpot", {})
	if control:
		WorldStarts.data()["dealSpot"] = {}
	var missed: Array = []
	var leaked: Array = []
	var dealt: int = 0
	for key in spots:
		var Q := WorldStarts.job(_setup(int(key)))
		for kind in spots[key]:
			var want: Dictionary = spots[key][kind].arena
			var got: int = 0
			for m in range(8):
				var d: Dictionary = Q.start("surprise", m, {"mode": "duel"})
				if d.get("kind", "") == kind:
					got += 1
					if str(d.arena.c) != str(want.c) or str(d.arena.t) != str(want.t):
						missed.append("%s %s match %d" % [key, kind, m])
				var h: Dictionary = Q.start(kind, m, {"mode": "duel"})
				if str(h.get("arena", {}).get("c", "")) == str(want.c) and str(h.arena.t) == str(want.t):
					leaked.append("%s %s hand pick %d" % [key, kind, m])
			dealt += got
	if control:
		WorldStarts.data()["dealSpot"] = spots
	ok(dealt > 0 and missed.is_empty(), "where the data gives the deal a scene, Surprise me deals that one for the card (%d dealt, other spots: %s)" % [dealt, str(missed.slice(0, 3))])
	ok(leaked.is_empty(), "a kind picked by hand keeps its own spots (%s)" % str(leaked.slice(0, 3)))
	var was = WorldStarts.data().enabled
	WorldStarts.data()["enabled"] = false
	ok(WorldStarts.baked(_setup(7)).is_empty(), "switch off: nothing")
	WorldStarts.data()["enabled"] = true
	var t0: int = Time.get_ticks_usec()
	var st: Dictionary = WorldStarts.baked(_setup(7))
	print("  note: the read took %.2f ms the first time" % (float(Time.get_ticks_usec() - t0) / 1000.0))
	ok(st.get("arena", {}).has("c") and int(st.arena.cols) == SimConst.PLANET_NC_MEDIUM, "planet 7 has a start, a whole ring")
	var no: Array = []
	for q in [["a planet not in the file", _setup(13)], ["another size", _setup(7).merged({"planetSize": "small"}, true)], ["generation 2", _setup(7).merged({"planetGen": 2}, true)],
			["an arena already named", _setup(7).merged({"arena": st.get("arena", {})}, true)], ["no planet", {}]]:
		if not WorldStarts.baked(q[1]).is_empty():
			no.append(q[0])
	if WorldDials.enabled() and not WorldStarts.baked(_setup(7).merged({WorldDials.KEYS[0]: 1}, true)).is_empty():
		no.append("a dial set")
	ok(no.is_empty(), "nothing for a planet not in the file, another size or generation, an arena already named or no planet (%s)" % str(no))
	for p in entries:
		if not entries[p].has("arena"):
			ok(WorldStarts.baked(_setup(p)).is_empty(), "planet %d has no start in the file: the match starts as today" % p)
	var key: String = str(B.ground)
	B["ground"] = "another"
	ok(WorldStarts.baked(_setup(7)).is_empty(), "ground data changed since the bake: nothing")
	B["ground"] = key
	WorldStarts.data()["enabled"] = was
	var planets: Array = [7]
	var day: int = int(Time.get_unix_time_from_system() / 86400.0)
	planets.append([1, 2, 3, 4, 5, 6, 8, 9, 10, 11, 12][day % 11])
	for a in OS.get_cmdline_user_args():
		if a == "--all":
			planets = range(1, 13)
		if a.begins_with("--planets="):
			planets = Array(a.substr(10).split(",")).map(func(v): return int(v))
	WorldContact.errors()
	WorldTrench.setOn(B.trench == true)
	for p in planets:
		var J := WorldStarts.job(_setup(p), true)
		var n: int = 0
		while not J.step(2000) and n < 100000:
			n += 1
		var now: Dictionary = WorldStarts.bakeEntry(J)
		var kept: Dictionary = entries.get(p, {})
		var same: bool = J.done and now.has("arena") == kept.has("arena")
		if same and now.has("arena"):
			var a: Dictionary = kept.arena
			same = now.two == kept.two and int(now.arena.cols) == int(a.cols) and str(now.arena.c) == str(a.c) and str(now.arena.t) == str(a.t)
		ok(same, "planet %d: the search run again gives the file's answer (%s)" % [p, "a start" if now.has("arena") else "none"])
		# every kind's: the job the menu gets, done at once, answers as the search does
		var F := WorldStarts.job(_setup(p))
		var differ: Array = []
		var asked: int = 0
		for kind in Array(J.kinds()) + ["surprise", "anywhere"]:
			for m in range(6):
				for o in [{}, {"first": true, "two": true}, {"first": true}, {"mode": "pile-on"}, {"mode": "duel", "two": true}]:
					asked += 1
					var a: Dictionary = J.start(kind, m, o)
					var b: Dictionary = F.start(kind, m, o)
					if str(a) != str(b):
						differ.append("%s %d %s" % [kind, m, str(o)])
		ok(F.done and F.kinds() == J.kinds() and differ.is_empty(), "planet %d: the menu's job is done at once with the same %d kinds, and answers as the search does (%d asks, differ: %s)" % [p, J.kinds().size(), asked, str(differ.slice(0, 3))])
	var su: Dictionary = _setup(7)
	su["arena"] = entries[7].arena
	su.arena["cols"] = int(su.arena.cols)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var dry: bool = true
	for f in [S.fighters[0], S.fighters[1]]:
		if WorldTerrain.seaAt(S, f.x) or WorldWater.surfaceAt(S, f.x) > WorldTerrain.groundY(S, f.x) + 1.0:
			dry = false
	ok(S.frame != null and dry, "planet 7's match on the file's start has its field line and stands both dry")
	SimCore.dispose(S)
	_stand(entries)
	WorldTrench.setOn(false)
	_done()


func _done() -> void:
	print("STARTS BAKED: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
