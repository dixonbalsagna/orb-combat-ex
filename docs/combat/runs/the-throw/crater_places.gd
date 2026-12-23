extends SceneTree
## Where the lip rule thinks each crater is (WorldContact._nearRim reads S.craters by strip x) against its planet point in the store: when it was dug and after 120 s of a Medium fight (Combat, 22 December 2026; the-throw.md section 9).
## Copy into a tree's sim/director/tools/ and run it with --headless --script. Results in 2026-12-22-crater-places.txt.


func _init() -> void:
	for p in [7, 10, 12]:
		var su: Dictionary = {"horde": false, "intro": "skip", "planet": p, "touch": 3, "planetGen": 3, "planetSize": "medium", "aiLevel": "medium"}
		var st: Dictionary = WorldStarts.baked(su)
		if not st.is_empty():
			su["arena"] = st.arena
		SimIntro._ensure(); SimIntro.craterE = 0.0
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 100 + p, {"p1": true, "p2": true}, su)
		var seen := 0
		var dugAt := {}
		while S.T < 120.0 and S.game.ko == null:
			SimCore.step(S, [null, null]); S.out.fx.clear(); S.out.feed.clear()
			while seen < S.craters.size():
				dugAt[seen] = _off(S, S.craters[seen])
				seen += 1
		for i in range(S.craters.size()):
			print("planet %d crater %d r %.0f dug at %.0f s: strip x off its planet point by %s when dug, %s at 120 s (radii)" % [p, i, S.craters[i].r, S.craters[i].t, dugAt[i], _off(S, S.craters[i])])
		SimCore.dispose(S)
	quit(0)
func _off(S, c) -> String:
	for k in range(S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_CRATER and absf(S.store[o + 4] - c.r) < 0.01 and absf(S.store[o + 5] - c.depth) < 0.01:
			SimField.stripIn(S.frame, S.store[o + 1], S.store[o + 2], S.store[o + 3])
			return "%.2f along, %.2f to the side" % [absf(SimWrap.sdx(c.x, SimField.sx)) / c.r, absf(SimField.sz) / c.r]
	return "no record"
