extends SceneTree
## Game Design's wave 1 balance read (docs/design/wave1-balance-read.md; the EP's brief of 2026-11-30), the levers outside the struggle:
##   - R1: on the brink with the flee rules on, the computer's escape weight while hurt is its level's brinkEscape (ai.json levels), in place
##     of stance.escape.hurt; off the brink, or with the flee rules off (main), it is stance.escape.hurt as before;
##   - L2: the placeholder finisher contest (DirExchange._opContest) tilts from finishers.json contest.tiltAfter, the key the authored
##     contest already reads, in place of the constant 480: its chance at 7:00 and at 9:00.
##   godot --headless --path . --script res://sim/director/tools/wave1_levers_check.gd
## Ends on the verdict line "WAVE1 LEVERS: N check(s) failed".

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


## The placeholder contest's chance at match time T (seconds), A beating D: the finisher_contest event's chance.
func _contestAt(T: float) -> float:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"intro": false})
	for _k in range(3):
		SimCore.step(S, [null, null])
	var A = S.fighters[0]
	var D = S.fighters[1]
	S.T = T
	var ex = DirExchange.newEx(A, D, "melee")
	S.out.fx.clear()
	DirExchange._opContest(S, ex, {"w": "A"})
	var c: float = -1.0
	for e in S.out.fx:
		if String(e.type) == "finisher_contest":
			c = float(e.chance)
	SimCore.dispose(S)
	return c


func _init() -> void:
	SimInputData.load_and_apply()
	var we: Dictionary = DirAI.skill().stance.escape
	var S := SimCore.createSim()
	SimCore.newMatch(S, 3, {"p1": true, "p2": true}, {"intro": false})
	var f = S.fighters[0]
	var rows: Array = []
	var r1: bool = true
	for lvl in ["easy", "medium", "hard"]:
		DirAI.level = lvl
		var want: float = float(DirAI.lv().get("brinkEscape", -1.0))
		S.fleeOn = false
		f.brink = true
		var off: float = DirAI.escapeHurt(S, f, we)
		S.fleeOn = true
		f.brink = false
		var noBrink: float = DirAI.escapeHurt(S, f, we)
		f.brink = true
		var onBrink: float = DirAI.escapeHurt(S, f, we)
		rows.append("%s: flee off %.2f, flee on off the brink %.2f, on the brink %.2f (brinkEscape %.2f)" % [lvl, off, noBrink, onBrink, want])
		r1 = r1 and want >= 0.0 and off == float(we.hurt) and noBrink == float(we.hurt) and onBrink == want
	DirAI.level = ""
	f.brink = false
	S.fleeOn = false
	SimCore.dispose(S)
	print("      the escape weight while hurt (stance.escape.hurt %.2f): %s" % [float(we.hurt), "; ".join(PackedStringArray(rows))])
	ok(r1, "R1: on the brink with the flee rules on, the escape weight while hurt is the level's brinkEscape; off the brink or with the flee rules off it is stance.escape.hurt")
	var cs: Dictionary = DirData.contest()
	var at: float = float(cs.tiltAfter)
	var c7: float = _contestAt(420.0)
	var c9: float = _contestAt(540.0)
	var w7: float = maxf(0.0, DirExchange.CONTEST_BASE - DirExchange.CONTEST_TILT * maxf(0.0, (420.0 - at) / 60.0))
	var w9: float = maxf(0.0, DirExchange.CONTEST_BASE - DirExchange.CONTEST_TILT * maxf(0.0, (540.0 - at) / 60.0))
	print("      the placeholder contest, contest.tiltAfter %d s: at 7:00 %.3f (want %.3f), at 9:00 %.3f (want %.3f)" % [int(at), c7, w7, c9, w9])
	ok(absf(c7 - w7) < 0.0001 and absf(c9 - w9) < 0.0001, "L2: the placeholder contest tilts from finishers.json contest.tiltAfter (%d s), the authored contest's own key" % int(at))
	print("WAVE1 LEVERS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
