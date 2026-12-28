extends SceneTree
## The cross-machine hash trace (Simulation's Mac read, 2026-12-20): fixed matches, the gameplay hash every --every ticks, the
## same lines on any machine that plays the same sim. Tools' mac-check workflow runs it on Linux x64 and on Apple silicon, in
## main's state and again in Orb's (or the friend's), and diffs the lines: the first line that differs names the match and the
## tick where two machines part.
##   godot --headless --path . --script res://sim/core/tools/hash_trace.gd -- [--ticks=3600] [--every=60] [--cases=duel,lan,vs2,pile,trial] [--out=file]
## The matches, computer fighters only (no input, no clock, no machine-dependent reads):
##   duel   a 1v1 on the default world (a field world), the data's own switches
##   lan    the LAN duel as Orb's folder plays it (NetLan.SETUP: planet 7, the energy model, travel 1.5, the dash)
##   vs2    a 2v2 as the LAN plays it, hits across on (NetLan.SETUP2X)
##   pile   two-seat Pile-On on the default world (both seats played by the computer)
##   trial  a duel with Orb's trial switches all on (net/tools/trial.gd's SETUP and its forced switches); last, as it changes the
##          loaded data for the rest of the process
## Reading a parked change that is off, with and without it: compare duel, lan, vs2 and pile. A park that adds a trial row always changes "trial" (that case
## plays with the row on: its data hash, then its states), so there the whole digest differs; --cases=duel,lan,vs2,pile gives digests that should be equal.
## A Pile-On key the setup doesn't name is set false for the duels (a setup without "horde" is a Pile-On where horde.json is on).
## Lines: "TRACE <case> <tick> <hash>"; before each match "TRACE-CASE <case> data <the replay's data hash> setup <keys>"; at the
## end "HASH TRACE: <cases> cases, <lines> lines, digest <hash of every TRACE line>". The digest is what two machines compare; the
## lines say where they part. "TRACE-INFO" lines (the engine and the machine) are left out of the digest.

const CASES: Array = ["duel", "lan", "vs2", "pile", "trial"]


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.substr(k.length() + 3)
	return d


func _setup(name: String) -> Array:
	match name:
		"duel":
			return [{"intro": false, "horde": false}, {"p1": true, "p2": true}]
		"lan":
			var s: Dictionary = NetLan.SETUP.duplicate(true)
			s["horde"] = false
			return [s, {"p1": true, "p2": true}]
		"vs2":
			var s2: Dictionary = NetLan.SETUP2X.duplicate(true)
			s2["horde"] = false
			return [s2, {"p1": true, "p2": true, "p3": true, "p4": true}]
		"pile":
			return [{"intro": false, "horde": true}, {"p1": true, "p2": true}]
		"trial":
			var s3: Dictionary = NetTrial.SETUP.duplicate(true)
			s3["horde"] = false
			return [s3, {"p1": true, "p2": true}]
	return []


func _init() -> void:
	SimInputData.load_and_apply()
	var ticks: int = int(_arg("ticks", "3600"))
	var every: int = maxi(1, int(_arg("every", "60")))
	var names: Array = []
	for c in _arg("cases", ",".join(CASES)).split(",", false):
		if CASES.has(c):
			names.append(c)
	names.sort_custom(func(a, b): return CASES.find(a) < CASES.find(b))   # trial last, whatever the order asked
	var outPath: String = _arg("out", "")
	var lines: PackedStringArray = []
	var info: PackedStringArray = ["TRACE-INFO engine %s, %s %s" % [Engine.get_version_info().string, OS.get_name(), Engine.get_architecture_name()]]
	var h := SimHash.Hasher.new()
	for name in names:
		if name == "trial":
			var why: String = NetTrial.apply(true)
			if why != "":
				print("FAIL  the trial switches: " + why)
				quit(1)
				return
		var su: Array = _setup(name)
		var setup: Dictionary = su[0]
		var keys: Array = setup.keys()
		keys.sort()
		var head: String = "TRACE-CASE %s data %s setup %s" % [name, SimReplay.dataHash(setup), ",".join(PackedStringArray(keys.map(func(k): return str(k))))]
		lines.append(head)
		h.text(head)
		var S := SimCore.createSim()
		SimCore.newMatch(S, 4, su[1], setup)
		for t in range(ticks):
			SimCore.step(S, null)
			S.out.fx.clear()
			S.out.feed.clear()
			if S.stage != null:
				for r in S.stage.fights:
					r.out.fx.clear()
					r.out.feed.clear()
			if (t + 1) % every == 0:
				var l: String = "TRACE %s %d %s" % [name, t + 1, str(SimHash.stateHash(S).gameplay)]
				lines.append(l)
				h.text(l)
		SimCore.dispose(S)
	var tail: String = "HASH TRACE: %d cases, %d lines, digest %s" % [names.size(), lines.size(), h.hex()]
	if outPath != "":
		var fh := FileAccess.open(outPath, FileAccess.WRITE)
		if fh == null:
			print("FAIL  cannot write " + outPath)
			quit(1)
			return
		for l in info + lines:
			fh.store_line(l)
		fh.store_line(tail)
		fh.close()
	else:
		for l in info + lines:
			print(l)
	print(tail)
	quit(0)
