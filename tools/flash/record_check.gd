extends SceneTree
## Before a saved match is captured (tools/flash/match-flash-read.mjs): does the file replay here to its own final state, and what is the sim's state at the last tick to be captured? Headless; reads only.
##   bash tools/godot-run.sh --path <tree of the match's commit> --script res://tools/flash/record_check.gd -- --file=<match file> --at=<tick>
## Prints "record check: replays to its final state; state at tick N: <hash>". Exit 2 when it does not replay.


func _init() -> void:
	SimInputData.load_and_apply()
	var file: String = ""
	var at: int = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			file = a.substr(7)
		elif a.begins_with("--at="):
			at = int(a.substr(5))
	var j = JSON.parse_string(FileAccess.get_file_as_string(file)) if file != "" else null
	if not (j is Dictionary) or at < 1:
		printerr("record_check: --file=<match file> --at=<tick>")
		quit(2)
		return
	if j.get("replayExact", true) == false:
		print("record check: NOT A REPLAY: it was made with Orb's dev dials moved (replayExact false), so it does not play back on the data; settings: %s" % str(j.get("settings", "?")))
		quit(2)
		return
	var rp: Dictionary = j.get("replay", j)
	var played: Dictionary = SimReplay.play(rp, str(rp.get("build", "")) if rp.has("build") else null)
	if not bool(played.get("ok", false)):
		print("record check: DOES NOT REPLAY here (%s, tick %d): is this tree the commit it was made with?" % [str(played.get("reason")), int(played.get("firstBadTick", -1))])
		quit(2)
		return
	if at > int(rp.ticks):
		print("record check: the match is %d ticks long: there is no tick %d" % [int(rp.ticks), at])
		quit(2)
		return
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var cur: Array = []
	cur.resize(SimStage.slotCount(S))
	var ii: int = 0
	var ti: int = 0
	for t in range(at):
		while ti < rp.toggles.size() and int(rp.toggles[ti][0]) == t:
			SimCore.toggleAI(S, int(rp.toggles[ti][1]))
			ti += 1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			var inp: Array = rp.inputs[ii]
			var p: int = SimReplay.join(inp[2], inp[3])
			var it = SimIntent.unpack(p) if p >= 0 else null
			if inp.size() == 5 and it != null:
				SimIntent.unpack2(int(inp[4]), it)
			cur[int(inp[1])] = it
			ii += 1
		SimCore.step(S, cur)
		S.out.fx.clear()
		S.out.feed.clear()
	print("record check: replays to its final state; state at tick %d: %s" % [at, SimHash.stateHash(S).gameplay])
	SimCore.dispose(S)
	quit(0)
