extends SceneTree
## Where the start town's houses lie: by place, how many buildings within 5, 10, 20 and 40 bh of the start spot (no fight; one match made, nothing stepped).
func _init() -> void:
	var S := SimCore.createSim()
	var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, 1001, true)
	SimCore.newMatch(S, 1001, {"p1": false, "p2": true}, su)
	var x0: float = S.fighters[0].x
	var places: Dictionary = {}
	for b in S.buildings:
		if not b.alive:
			continue
		var d: float = absf(SimWrap.sdx(x0, b.x)) / 75.0
		if d <= 40.0:
			var k: int = int(b.place)
			if not places.has(k):
				places[k] = {"n": 0, "min": 999.0, "max": 0.0, "kinds": {}}
			var q: Dictionary = places[k]
			q.n += 1
			q.min = minf(q.min, d)
			q.max = maxf(q.max, d)
			q.kinds[String(b.kind)] = int(q.kinds.get(String(b.kind), 0)) + 1
	var within: Array = []
	for lim in [5.0, 10.0, 20.0, 40.0]:
		var n: int = 0
		for b in S.buildings:
			if b.alive and absf(SimWrap.sdx(x0, b.x)) / 75.0 <= lim:
				n += 1
		within.append(n)
	print("TOWN " + JSON.stringify({"places": places, "within5_10_20_40": within}))
	quit()
