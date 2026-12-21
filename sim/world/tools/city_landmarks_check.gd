extends "res://sim/world/tools/check_base.gd"
## A place has one set of landmarks, not one for every band of its plan (Orb, 2026-12-19; docs/world/playtest-1219.md). Ends on "CITY LANDMARKS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/city_landmarks_check.gd [-- --negative-control]
## Rows, on three medium planets: no place stands more of a landmark than its archetype names (what each place has is printed).
## The negative control keeps every band's landmarks, as before: the row must fail.

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


## The most of each landmark (by its 1-based index) one archetype's districts name, the larger of the city's and the town's.
func _limits() -> Dictionary:
	var out: Dictionary = {}
	for s in WorldSettle.data().settlements:
		if s.id != WorldPlanetWorld.ARCH_CITY and s.id != WorldPlanetWorld.ARCH_TOWN:
			continue
		var own: Dictionary = {}
		for dd in s.districts:
			for lm in dd.get("landmarks", []):
				var li: int = WorldSettle.landmarkIndex(lm.key)
				own[li] = int(own.get(li, 0)) + int(lm.get("count", 1))
		for li in own:
			out[li] = maxi(int(out.get(li, 0)), int(own[li]))
	return out


func _init() -> void:
	WorldPlan.landmarksEveryBand = OS.get_cmdline_user_args().has("--negative-control")
	var limit: Dictionary = _limits()
	for sd in [7, 11, 23]:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": sd, "touch": 3, "planetGen": 3, "planetSize": "medium"})
		var places: Dictionary = {}
		for b in S.buildings:
			if not places.has(b.place):
				places[b.place] = {}
			if b.landmark > 0:
				places[b.place][b.landmark] = int(places[b.place].get(b.landmark, 0)) + 1
		var over: int = 0
		var total: int = 0
		var with: int = 0
		var lines: Array = []
		var ids: Array = places.keys()
		ids.sort()
		for id in ids:
			var here: Dictionary = places[id]
			var kinds: Array = here.keys()
			kinds.sort()
			var text: String = ""
			for li in kinds:
				total += int(here[li])
				over += maxi(0, int(here[li]) - int(limit.get(li, 0)))
				text += " %s x%d" % [str(WorldSettle.data().landmarks[li - 1].key), here[li]]
			if not kinds.is_empty():
				with += 1
				lines.append("    place %d:%s" % [id, text])
		print("seed %d, %d places, %d with landmarks, %d landmarks" % [sd, places.size(), with, total])
		for l in lines:
			print(l)
		ok(over == 0 and total > 0, "no place stands more of a landmark than it names (%d over)" % over)
		SimCore.dispose(S)
	WorldPlan.landmarksEveryBand = false
	print("CITY LANDMARKS: %d check(s) failed" % bad)
	end_check()
