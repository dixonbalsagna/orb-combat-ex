## The other PC goes from a Pile-On: the computer takes seat 1 (what NetSession.dropSlot does at its tick). No sockets.
## Not staged: gone while held by an enemy, or holding one.
extends SceneTree

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok " if c else "FAIL", what])
	if not c:
		fails += 1


func _go(how: String) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	ok(S.hordeOn, how + ": Pile-On is on")
	if not S.hordeOn:
		return
	for t in range(120):
		SimCore.step(S, [null, null, null, null, null])
	if how == "down":
		S.fighters[0].hd.phase = 7
	if how == "breather":
		S.horde.rest = 600
	var down: bool = NetLan.leftDown(S, 0)
	ok(NetLan.goneState(false, false, S, 0).down == (how == "down"), how + ": the gone state says down only if you were")
	SimCore.toggleAI(S, 1)
	for t in range(300):
		SimCore.step(S, [null, null, null, null, null])
	ok(S.fighters[1].out, how + ": the gone fighter is off the field")
	ok(down == (how == "down") and (S.horde.over == 2) == down, "%s: the run is over only if down (over %d)" % [how, S.horde.over])
	ok(("alone" in NetLan.goneWords(true, down)) != down and ("ALONE" in NetLan.goneBanner(1, true, down)) != down, how + ": the words fit")
	var on_gone: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		if not S.fighters[k].out and S.horde.mark[k] == 1:
			on_gone += 1
	ok(on_gone == 0 or down, "%s: no enemy still marks the gone seat (%d)" % [how, on_gone])


func _init() -> void:
	for how in ["standing", "down", "breather"]:
		_go(how)
	print("gone_check: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
