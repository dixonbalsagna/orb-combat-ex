extends "res://sim/world/tools/check_base.gd"
## The baked starts (data/biomes/starts-baked.json, WorldStarts.baked): read at once, only where they hold, and not stale. The search is run again for two planets (planet 7, where the game starts, and one that moves
## with the day) and compared; -- --all does all twelve, after a change to the generator. A failure here: run sim/world/tools/starts_bake.gd.
##   godot --headless --path . --script res://sim/world/tools/starts_baked_check.gd [-- --all | --planets=3,9]

var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _setup(p: int, size: String = "medium") -> Dictionary:
	return {"planet": p, "planetGen": 3, "planetSize": size, "horde": false, "intro": false}


## Both fighters on the ground at the first tick with control, on every start in the file, with the entrance skipped and played (QA, 22 December: on planets 6 and 8 the rival
## started in the air, level with the other, and a throw sent it across).
func _stand(entries: Dictionary, size: String = "medium") -> void:
	for how in ["skip", true]:
		var bad: Array = []
		var most: float = 0.0
		var n: int = 0
		for p in entries:
			if not entries[p].has("arena"):
				continue
			var su: Dictionary = _setup(p, size)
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
		ok(bad.is_empty() and (n > 0 or (WorldStarts.setName() != "" and entries.values().all(func(e): return not e.has("arena")))) and (size != "medium" or (n == entries.values().filter(func(e): return e.has("arena")).size() and WorldDefault.data().random.pool.all(func(p): return not entries.has(int(p)) or entries[int(p)].has("arena") or str(WorldStarts.picks("throwPick").get(str(int(p)), "")) == "touch-down"))), "%s, the entrance %s: both stand on the ground at the first tick with control on all %d starts the file has (no start: planets %s, where the match starts as today; every planet the game draws has one, or is ruled to start on the plain touch-down in starts.json) (most %.2f body heights off: %s)" % [size, "played" if how is bool else "skipped", n, str(entries.keys().filter(func(k): return not entries[k].has("arena"))), most, str(bad)])


func _init() -> void:
	ok(WorldStarts.dataErrors().is_empty(), "starts.json is clean (%s)" % str(WorldStarts.dataErrors()))
	var B: Dictionary = WorldStarts.bakedData()
	if "--only-clear" in OS.get_cmdline_user_args():
		WorldContact.errors()
		WorldTrench.setOn(B.trench == true)
		_clear()
		if "--clear" in OS.get_cmdline_user_args():
			_spotsClear(B)
		WorldTrench.setOn(false)
		_done()
		return
	var entries: Dictionary = {}
	for e in B.get("starts", []):
		entries[int(e.planet)] = e
	ok(not B.is_empty() and entries.size() == 12 and entries.has(1) and entries.has(12), "starts-baked.json reads, with planets 1 to 12 (%d)" % entries.size())
	if B.is_empty():
		_done()
		return
	ok(str(B.ground) == WorldStarts.groundKey(), "%s was read on today's ground data (run sim/world/tools/starts_bake.gd if not)" % WorldStarts.bakedPath().trim_prefix("res://"))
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
	var spots: Dictionary = WorldStarts.picks("dealSpot")
	if control:
		WorldStarts.data()["dealSpot"] = {}
	var missed: Array = []
	var leaked: Array = []
	var dealt: int = 0
	WorldStarts._dealHand = control   # the second control: the deal's scene forced on hand picks
	var hands: int = 0
	for key in spots.duplicate(true):
		var Q := WorldStarts.job(_setup(int(key)))
		for kind in spots[key]:
			var want: Dictionary = spots[key][kind].arena
			var got: int = 0
			for m in range(8):
				var d: Dictionary = Q.start("surprise", m, {"mode": "duel"})
				if d.get("kind", "") == kind and String(d.get("card", "ground")) == "ground":   # (with many starts on, only the ground card takes the scene)
					got += 1
					if str(d.arena.c) != str(want.c) or str(d.arena.t) != str(want.t):
						missed.append("%s %s match %d" % [key, kind, m])
				if control:
					WorldStarts.data()["dealSpot"] = spots
				var h: Dictionary = Q.start(kind, m, {"mode": "duel"})
				var held: Dictionary = spots.duplicate()
				spots.clear()   # the same pick with no dealSpot at all: a hand pick must not differ (it may well meet the dealt spot, one of its own)
				var plain: Dictionary = Q.start(kind, m, {"mode": "duel"})
				spots.merge(held)
				if control:
					WorldStarts.data()["dealSpot"] = {}
				hands += 1
				if str(h) != str(plain):
					leaked.append("%s %s hand pick %d" % [key, kind, m])
			dealt += got
	WorldStarts._dealHand = false
	if control:
		WorldStarts.data()["dealSpot"] = spots
	ok((dealt > 0 or (spots.is_empty() and WorldStarts.setName() != "")) and missed.is_empty(), "where the data gives the deal a scene, Surprise me deals that one for the card (%d dealt, other spots: %s)" % [dealt, str(missed.slice(0, 3))])
	ok(leaked.is_empty(), "a kind picked by hand is not touched by dealSpot: %d picks, the same without it (%s)" % [hands, str(leaked.slice(0, 3))])
	# the planet the rows below read a start from: 7, or in another set the first planet that has one (there a planet may have none until its throws are run)
	var w: int = 7
	if WorldStarts.setName() != "" and not entries[7].has("arena"):
		for p in entries:
			if entries[p].has("arena"):
				w = p
				break
	var was = WorldStarts.data().enabled
	WorldStarts.data()["enabled"] = false
	ok(WorldStarts.baked(_setup(w)).is_empty(), "switch off: nothing")
	WorldStarts.data()["enabled"] = true
	var t0: int = Time.get_ticks_usec()
	var st: Dictionary = WorldStarts.baked(_setup(w))
	print("  note: the read took %.2f ms the first time" % (float(Time.get_ticks_usec() - t0) / 1000.0))
	ok(st.get("arena", {}).has("c") and int(st.arena.cols) == SimConst.PLANET_NC_MEDIUM, "planet %d has a start, a whole ring" % w)
	var no: Array = []
	for q in [["a planet not in the file", _setup(13)], ["a planet not drawn, at another size", _setup(1, "small")], ["generation 2", _setup(w).merged({"planetGen": 2}, true)],
			["an arena already named", _setup(w).merged({"arena": st.get("arena", {})}, true)], ["no planet", {}]]:
		if not WorldStarts.baked(q[1]).is_empty():
			no.append(q[0])
	if WorldDials.enabled() and not WorldStarts.baked(_setup(w).merged({WorldDials.KEYS[0]: 1}, true)).is_empty():
		no.append("a dial set")
	ok(no.is_empty(), "nothing for a planet not in the file, another size of an undrawn planet, another generation, an arena already named or no planet (%s)" % str(no))
	for p in entries:
		if not entries[p].has("arena"):
			ok(WorldStarts.baked(_setup(p)).is_empty(), "planet %d has no start in the file: the match starts as today" % p)
	var key: String = str(B.ground)
	WorldStarts._saidStale = WorldStarts.bakedPath()   # the stale file below is made on purpose: it says nothing, so the gate's note means a real one
	B["ground"] = "another"
	ok(WorldStarts.baked(_setup(w)).is_empty(), "ground data changed since the bake: nothing")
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
		_again(_setup(p), entries.get(p, {}), "planet %d" % p)
	var su: Dictionary = _setup(w)
	su["arena"] = entries[w].arena
	su.arena["cols"] = int(su.arena.cols)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var dry: bool = true
	for f in [S.fighters[0], S.fighters[1]]:
		if WorldTerrain.seaAt(S, f.x) or WorldWater.surfaceAt(S, f.x) > WorldTerrain.groundY(S, f.x) + 1.0:
			dry = false
	ok(S.frame != null and dry, "planet %d's match on the file's start has its field line and stands both dry" % w)
	SimCore.dispose(S)
	_stand(entries)
	_sizes(B)
	_clear()
	if "--clear" in OS.get_cmdline_user_args():
		_spotsClear(B)
	WorldTrench.setOn(false)
	_done()


## The search run again on this setup gives the file's entry, and the menu's job (done at once from the file) answers every ask as the search does.
func _again(setup: Dictionary, kept: Dictionary, label: String) -> void:
	var J := WorldStarts.job(setup, true)
	var n: int = 0
	while not J.step(2000) and n < 100000:
		n += 1
	var now: Dictionary = WorldStarts.bakeEntry(J)
	var same: bool = J.done and now.has("arena") == kept.has("arena")
	if same and now.has("arena"):
		var a: Dictionary = kept.arena
		same = now.two == kept.two and int(now.arena.cols) == int(a.cols) and str(now.arena.c) == str(a.c) and str(now.arena.t) == str(a.t)
	ok(same, "%s: the search run again gives the file's answer (%s)" % [label, "a start" if now.has("arena") else "none"])
	# every kind's: the job the menu gets, done at once, answers as the search does
	var F := WorldStarts.job(setup)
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
	ok(F.done and F.kinds() == J.kinds() and differ.is_empty(), "%s: the menu's job is done at once with the same %d kinds, and answers as the search does (%d asks, differ: %s)" % [label, J.kinds().size(), asked, str(differ.slice(0, 3))])


## The other sizes: every planet the game can draw is in the file at every size offered, is served at once, and never with a medium scene.
func _sizes(B: Dictionary) -> void:
	var drawn: Array = [int(WorldDefault.data().fixed.planet)]
	for p in WorldDefault.data().random.pool:
		if not drawn.has(int(p)):
			drawn.append(int(p))
	drawn.sort()
	var was = WorldStarts.data().enabled
	WorldStarts.data()["enabled"] = true
	var every: Array = []   # [size, planet, entry]
	for name in WorldPlanetSize.names(true):
		var cols: int = WorldPlanetSize.colsOf({"planet": 1, "planetSize": name})
		if cols == SimConst.PLANET_NC_MEDIUM:
			continue
		var blk: Dictionary = (B.get("sizes", {}) as Dictionary).get(name, {})
		var here: Dictionary = {}
		for e in blk.get("starts", []):
			here[int(e.planet)] = e
		ok(int(blk.get("cols", 0)) == cols and drawn.all(func(p): return here.has(p)), "%s: every planet the game draws is in the file (%s)" % [name, str(drawn)])
		var bad: Array = []
		var without: Array = []
		for p in drawn:
			if not here.has(p):
				continue
			every.append([name, p, here[p]])
			var Q := WorldStarts.job(_setup(p, name))
			if not Q.done or Q.kinds().is_empty() or Q.start("surprise", 0, {}).is_empty():
				bad.append("%d not served at once" % p)
				continue
			var got: Dictionary = WorldStarts.baked(_setup(p, name))
			if not here[p].has("arena"):
				without.append(p)
				if not got.is_empty():
					bad.append("%d: a start the file has not" % p)
			elif str(got.get("arena", {}).get("c", "")) != str(here[p].arena.c):
				bad.append("%d: baked() is not the file's start" % p)
			for m in range(8):
				var d: Dictionary = Q.start("surprise", m, {"mode": "duel"})
				if not d.is_empty() and not (here[p].kinds[d.kind] as Array).any(func(s): return str(s.arena.c) == str(d.arena.c) and str(s.arena.t) == str(d.arena.t)):
					bad.append("%d match %d: a scene that is not this size's" % [p, m])
		ok(bad.is_empty(), "%s: served at once, its own scenes only (%s); no first-fight start on planets %s" % [name, str(bad.slice(0, 3)), str(without)])
		var starts: Dictionary = {}
		for p in here:
			starts[p] = here[p]
		_stand(starts, name)
	# starts.json throwOut: the failed line is gone, and the planet opens a first fight on none
	for name in WorldStarts.picks("throwOut"):
		for key in WorldStarts.picks("throwOut")[name]:
			var Q := WorldStarts.job(_setup(int(key), name))
			var claims: int = (Q.found.get("folded range", []) as Array).filter(func(s): return s.one or s.two).size()
			ok(Q.done and claims == 0 and WorldStarts.baked(_setup(int(key), name)).is_empty(), "%s planet %s: its line failed the throw, so no first-fight start and no line claims one (%d)" % [name, key, claims])
	# the search again is long on a big planet: a sample, the game's first planet at big and one more that moves with the day; --sizes=all does them all
	var sample: Array = every.filter(func(q): return q[0] == "big" and q[1] == int(WorldDefault.data().fixed.planet))
	if not every.is_empty():
		sample.append(every[int(Time.get_unix_time_from_system() / 86400.0) % every.size()])
	if "--sizes=all" in OS.get_cmdline_user_args():
		sample = every
	for q in sample:
		_again(_setup(q[1], q[0]), q[2], "%s planet %d" % [q[0], q[1]])
	WorldStarts.data()["enabled"] = was


## A dealt Pile-On that stood the player in a gap between two houses, where nothing could reach them (docs/audio/pending/leave-check-stuck, 25 December): the town's start keeps clear ground (roof.json clearBodies)
## and the pack lands a blow. -- --negative-control turns the rule off, and the row fails.
func _clear() -> void:
	var su: Dictionary = {"aiLevel": "medium", "arena": {"cols": 4800, "c": ["bfebbbb2881d6a7b","3fdcf775732f9856","bfcadd18c366db3c"], "t": ["bfdbb84c50243e38","bfec860944800000","bfc11d5c1fc7a639"]}, "assists": [[], []], "horde": true, "planet": 4, "planetGen": 3,
		"planetSize": "medium", "slots": ["PROTAGONIST", "RIVAL"], "touch": 1, "v2": [true, true], "waves": 4, "walls": true}
	var ai: Dictionary = {"p1": false}
	for k in range(2, 14):
		ai["p%d" % k] = true
	var roof: bool = WorldBrunt.roofOn()
	var was = WorldBrunt.roofCfg().clearBodies
	WorldBrunt.setRoof(true)
	if "--negative-control" in OS.get_cmdline_user_args():
		WorldBrunt.roofCfg()["clearBodies"] = 0.0
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 13807805, ai, su)
	WorldBrunt.roofCfg()["clearBodies"] = was   # measured by the rule whether or not it placed the seats
	var x: float = S.fighters[0].x
	var clear: bool = WorldBrunt.clearAt(S, x)
	var back: float = absf(SimWrap.sdx(x, float(WorldBrunt.roofStart(S, x).x)))   # the director reads the town again from the seat: the same spot
	var t: int = 0
	while t < 1200 and S.fighters[0].hd.taken == 0:
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		t += 1
	ok(clear and back < 1.0 and S.fighters[0].hd.taken > 0, "the dealt Pile-On that nothing could reach: the player starts on clear ground (x %.0f, %s; read again %.0f off) and the pack lands a blow (tick %d, %d taken)" % [x, str(clear), back, t, int(S.fighters[0].hd.taken)])
	SimCore.dispose(S)
	WorldBrunt.setRoof(roof)


## -- --clear (long: run it after a rebake): every spot the file holds for the planets the game draws, at every size, has clear ground for both seats as the arena places them.
func _spotsClear(B: Dictionary) -> void:
	var sizes: Dictionary = {"medium": B.starts}
	for name in B.get("sizes", {}):
		sizes[name] = B.sizes[name].starts
	var drawn: Array = [int(WorldDefault.data().fixed.planet)] + (WorldDefault.data().random.pool as Array).map(func(p): return int(p))
	var tight: Array = []
	var n: int = 0
	for name in sizes:
		for e in sizes[name]:
			if not drawn.has(int(e.planet)):
				continue
			var arenas: Array = [e.arena] if e.has("arena") else []
			for k in e.get("kinds", {}):
				for s in e.kinds[k]:
					arenas.append(s.arena)
			for a in arenas:
				var su: Dictionary = _setup(int(e.planet), name)
				su["arena"] = {"cols": int(a.cols), "c": a.c, "t": a.t}
				su["walls"] = true
				var S: SimState = SimCore.createSim()
				SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
				n += 1
				for f in [S.fighters[0], S.fighters[1]]:
					if not WorldBrunt.clearAt(S, f.x):
						tight.append("%s planet %d x %.0f" % [name, e.planet, f.x])
				SimCore.dispose(S)
	ok(tight.is_empty() and n > 0, "every dealt spot of the drawn planets has clear ground for both seats (%d spots, tight: %s)" % [n, str(tight.slice(0, 6))])


func _done() -> void:
	print("STARTS BAKED: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
