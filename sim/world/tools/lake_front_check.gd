extends SceneTree
## The one-front band flood against the old one-source-at-a-time flood (World, 29 December): every field record of a new big planet's match, the lakes' nodes and digs
## among them, compared without regard to insertion order. The control stops the front one node early and must differ on some planet.
##   godot --headless --path . --script res://sim/world/tools/lake_front_check.gd -- [--planets=1,2,3] [--size=big]

var fails: int = 0


func _init() -> void:
	var size: String = "big"
	var planets: PackedStringArray = "1,2,3,4,5,6,7,8,9,10,11,12".split(",")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = a.trim_prefix("--planets=").split(",", false)
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	WorldPin.newPlanet()
	WorldFieldCache.enabledOverride = 0
	var caught: bool = false
	if "--why" in OS.get_cmdline_user_args():
		for s in planets:
			_why(int(s), size)
		quit(0)
		return
	for s in planets:
		var p: int = int(s)
		var old: Dictionary = _lay(p, size, true, false)
		var one: Dictionary = _lay(p, size, false, false)
		var d: Array = _differ(old.recs, one.recs)
		print("  %s planet %d %s: %d records, %d lakes; differ %d, largest height difference %f; match laid in %d ms old, %d ms one front" % ["ok  " if d[0] == 0 else "FAIL", p, size, old.recs.size(), old.lakes, d[0], d[1], old.ms, one.ms])
		fails += 0 if d[0] == 0 and old.lakes > 0 else 1
		if not caught and _differ(old.recs, _lay(p, size, false, true).recs)[0] > 0:
			caught = true
			print("  ok   control: a front that stops one node early differs on planet %d" % p)
	if not caught:
		print("  FAIL control: a front that stops one node early differs on no planet")
		fails += 1
	print("LAKEFRONT: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## Where the two differ, lake by lake, and each flood's distances against the true ones.
func _why(p: int, size: String) -> void:
	var runs: Array = []
	for way in [true, false]:
		for audit in [false, true]:   # timed without the audit, then audited
			WorldWaterRec.bandUs = 0
			WorldWaterRec.bandOver = 0.0
			WorldWaterRec.bandMissing = 0
			WorldWaterRec.bandAudit = audit
			var got: Dictionary = _lay(p, size, way, false)
			if not audit:
				runs.append(got)
				print("WHY| planet %d %s: match laid in %d ms, of it in the band floods %d ms" % [p, "old" if way else "one front", got.ms, WorldWaterRec.bandUs / 1000])
			else:
				print("WHY| planet %d %s: farthest over the true distance %.1f units; %d nodes within reach never taken" % [p, "old" if way else "one front", WorldWaterRec.bandOver, WorldWaterRec.bandMissing])
	WorldWaterRec.bandAudit = false
	var a: Array = runs[0].recs
	var b: Array = runs[1].recs
	for i in range(mini(a.size(), b.size())):
		if str(a[i].get("k", "")) != "lake" or var_to_bytes(_sorted(a[i])) == var_to_bytes(_sorted(b[i])):
			continue
		var line: String = "level %.3f / %.3f, %s / %s" % [float(a[i].level), float(b[i].level), str(a[i].get("bank", "-")), str(b[i].get("bank", "-"))]
		for part in ["nodes", "dug"]:
			var x: Dictionary = a[i].get(part, {})
			var y: Dictionary = b[i].get(part, {})
			var onlyA: int = 0
			var moved: int = 0
			var up: float = 0.0
			var down: float = 0.0
			for n in x:
				if not y.has(n):
					onlyA += 1
				elif x[n] is float and x[n] != y[n]:
					moved += 1
					up = maxf(up, y[n] - x[n])
					down = maxf(down, x[n] - y[n])
			var onlyB: int = 0
			for n in y:
				onlyB += 0 if x.has(n) else 1
			line += "; %s only old %d, only new %d, moved %d (new higher by up to %.1f, lower by %.1f)" % [part, onlyA, onlyB, moved, up, down]
		print("WHY| planet %d lake record %d: %s" % [p, i, line])


func _lay(planet: int, size: String, oneByOne: bool, short: bool) -> Dictionary:
	WorldPlanet.forget()
	WorldWaterRec.floodOneByOne = oneByOne
	WorldWaterRec.floodShort = short
	var S := SimCore.createSim()
	var from: int = Time.get_ticks_msec()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"planet": planet, "planetGen": 3, "planetSize": size, "horde": false, "intro": false})
	var out: Dictionary = {"recs": [], "lakes": 0, "ms": Time.get_ticks_msec() - from}
	for r in S.fieldRecs:
		out.recs.append(r.duplicate(true))
		out.lakes += 1 if str(r.get("k", "")) == "lake" else 0
	SimCore.dispose(S)
	WorldWaterRec.floodOneByOne = false
	WorldWaterRec.floodShort = false
	return out


## [how many records differ, the largest difference between two numbers under the same key]
func _differ(a: Array, b: Array) -> Array:
	var n: int = absi(a.size() - b.size())
	var big: Array = [0.0]
	for i in range(mini(a.size(), b.size())):
		n += 0 if var_to_bytes(_sorted(a[i])) == var_to_bytes(_sorted(b[i])) else 1
		_far(a[i], b[i], big)
	return [n, big[0]]


func _sorted(v):
	if v is Dictionary:
		var keys: Array = v.keys()
		keys.sort()
		return keys.map(func(k): return [k, _sorted(v[k])])
	return v


func _far(a, b, big: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if b.has(k):
				_far(a[k], b[k], big)
	elif a is float and b is float:
		big[0] = maxf(big[0], absf(a - b))
