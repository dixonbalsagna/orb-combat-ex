extends SceneTree
## The two words (SimWounds.word; docs/design/rulings-2026-12-22.md section 1). Run:
##   bash tools/godot-run.sh --path . --script res://sim/core/tools/words_check.gd [-- --negative-control]
## The negative control reads with no data, and the rows that expect a word must then fail.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _put(f, wear: int, tier: float, ki: float, hp: float = 1.0) -> void:
	f.wear[SimWounds.CORE] = wear
	f.tier = tier
	f.ki = ki
	f.hp = f.maxhp * hp


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimWounds._words = {}
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, {"intro": false, "horde": false})
	var f = S.fighters[0]
	var third: int = int(f.wd.stageAt[1])   # the core turning battered: a third of the fight left
	var half: int = int(f.wd.stageAt[2]) / 2
	_put(f, 0, 4.0, 100.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_NONE, "fresh: neither, at any tier and energy")
	_put(f, third, 1.0, 0.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_BEATEN, "the core just battered: beaten (left %.17f)" % SimWounds.left(S, f))
	_put(f, third - int(f.wd.stageAt[2]) / 1000, 1.0, 0.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_NONE, "a thousandth of the bar short of it: neither")
	_put(f, half, 3.0, 60.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_FURIOUS, "half left, tier 3, 60 energy: furious")
	_put(f, half, 2.0, 100.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_NONE, "... at tier 2: neither")
	_put(f, half, 4.0, 59.9)
	ok(SimWounds.word(S, f) == SimWounds.WORD_NONE, "... under 60 energy: neither")
	_put(f, third, 3.0, 60.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_FURIOUS, "a third left and loaded: furious shows")
	_put(f, 0, 1.0, 0.0, 0.0)
	ok(SimWounds.word(S, f) == SimWounds.WORD_NONE, "a duel: hit points at zero say nothing")
	var h0: String = String(SimHash.stateHash(S).gameplay)
	for k in range(100):
		SimWounds.word(S, f)
	ok(String(SimHash.stateHash(S).gameplay) == h0, "reading writes nothing")
	SimCore.dispose(S)
	var P := SimCore.createSim()
	SimCore.newMatch(P, 4, {"p1": false, "p2": false}, {"intro": false, "horde": true})
	var g = P.fighters[0]
	_put(g, 0, 1.0, 0.0, 0.3)
	ok(SimWounds.word(P, g) == SimWounds.WORD_BEATEN, "a Pile-On: the body bar at 0.3 is beaten (the lower of the two)")
	_put(g, third, 1.0, 0.0, 1.0)
	ok(SimWounds.word(P, g) == SimWounds.WORD_BEATEN, "... and so is the core battered with a full bar")
	SimCore.dispose(P)
	if neg:
		print("words_check negative control %s: %d rows failed with no data" % ["PASS" if fails >= 4 else "FAIL", fails])
		quit(0 if fails >= 4 else 1)
		return
	print("WORDS CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
