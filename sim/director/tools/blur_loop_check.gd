extends SceneTree
## blur-loop (EP, 2026-11-30): a blur string's ender plays once a string and inside the chain's cap. The rows put an exchange in the state
## s1003 (Medium, switches off, swap arm, seed 1003, at L4 275) stood in at each lapsed chain window from 414.85 s to the time cap, and ask
## DirExchange._blurDue whether the blur plays its ender again: a guard break (so its ender's launch reads as a heavy, and one rule for B
## staggers: END_STAY), the string at enderAfter landed strikes or more, both fighters locked, nobody pressing. On the code before the fix,
## rows 1 to 3 fail: that is the loop. Ends on the verdict line.
##   godot --headless --path . --script res://sim/director/tools/blur_loop_check.gd

var failed: int = 0


func _init() -> void:
	SimInputData.load_and_apply()
	var after: int = int(DirLaunch.data().get("blur", {}).get("enderAfter", 4))
	print("      enderAfter %d; the interrupts on: %s" % [after, str(DirInterrupt.on())])
	_expect(not _due(7.0, true, 7), "s1003's lapse (links 7, its last link the blur's own ender, which stayed): the ender doesn't play again")
	_expect(not _due(2.0, true, after), "once a string: with its closing blow played and stayed, a lapsed window plays no second ender")
	_expect(not _due(5.0, false, after), "the chain's cap holds on its own links too: at 5 links a lapsed window plays no ender")
	_expect(_due(2.0, false, after), "and a blur still closes: at %d landed strikes, inside the cap, with no closing blow yet, the ender is due" % after)
	print("BLUR LOOP: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


## A guard break between two locked fighters, its chain window lapsed: links, whether a done blow of the attacker's was marked closing
## (DirRecipe.dress marks a string's closer, pressed or the blur's own), and the string's landed strikes; its last launch beat stayed.
func _due(links: float, closed: bool, landed: int) -> bool:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1003, {"p1": false, "p2": false}, {"intro": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	var ex = DirExchange.newEx(A, D, "heavy")
	ex.tag = "GUARD BREAK"
	ex.combo = links
	var b := SimState.Beat.new()
	b.op = "chainStrike"
	b.done = true
	b.args = {"a": "A", "d": "D", "closing": closed}
	ex.beats.append(b)
	A.state = "locked"
	D.state = "locked"
	A.stunTicks = 0
	DirInterrupt.si(A, DirInterrupt.LAST_END, DirInterrupt.END_STAY)
	DirInterrupt.si(A, DirInterrupt.LANDED, landed)
	var due: bool = DirExchange._blurDue(S, ex)
	SimCore.dispose(S)
	return due
