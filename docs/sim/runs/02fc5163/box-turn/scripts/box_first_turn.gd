extends SceneTree
## Scratch probe (Simulation, box-turn): for each golden match on the planet (SimGolden.MATCHES without a world, and PLANET_MATCH), the first
## tick the line is no longer the first frame's (a footprint can be other than square), the first tick a swing runs, and the first tick a
## fighter's flight is aimed at a non-square building. Plays them as SimGolden.goldenRun does, to tick 18000 at most. Not for the repo.

func _first(arm: String, seed: int, cap: int, setup: Dictionary) -> String:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {}, setup)
	SimGolden.applyArm(arm, S.fighters)
	var notFirst: int = -1
	var swing: int = -1
	var aimed: int = -1
	var steps: int = 0
	while steps < cap and not (S.game.ko != null and S.game.koT > 3.0):
		SimCore.step(S, null)
		S.out.fx.clear()
		S.out.feed.clear()
		steps += 1
		if S.frame == null:
			break
		if swing < 0 and S.swing != null and S.swing.active:
			swing = steps
		if notFirst < 0:
			SimBox.framePair(S)
			if not SimBox._same:
				notFirst = steps
		if aimed < 0 and notFirst >= 0:
			for f in S.fighters:
				if f.aimB >= 0 and not SimBox.square(S.buildings[f.aimB]):
					aimed = steps
		if notFirst >= 0 and aimed >= 0:
			break
	SimCore.dispose(S)
	return "%s seed %d: the line leaves the first frame's at tick %d (checkpoint %d); first swing tick %d; first flight aimed at a turned footprint %d" % [arm, seed, notFirst, notFirst / 120, swing, aimed]


func _init() -> void:
	for m in SimGolden.MATCHES:
		var setup: Dictionary = m[3] if m.size() > 3 else {}
		if setup.has("world"):
			continue
		print("FIRST " + _first(String(m[0]), int(m[1]), int(m[2]) if m.size() > 2 else SimGolden.CAP, setup.duplicate(true)))
	var pm: Dictionary = SimGolden.PLANET_MATCH
	print("FIRST planet match " + _first("default", int(pm.seed), int(pm.cap), pm.setup.duplicate(true)))
	quit(0)
