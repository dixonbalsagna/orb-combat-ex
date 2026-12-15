extends SceneTree
## What happened in the matches a reading recorded, from their saved match files (Tools, 2026-11-28; Legal RL-303: between the counted matches there must be a beam, a clash or struggle, a signature, a
## building coming down and a knockout, shown from the match files; and who drove the two). Both fighters computer-driven, or player one driven by recorded inputs that attack and fire beams against the
## computer (RL-303 (1), RL-308: the testers' build has no takeover key, so the reading script presses a fixed pattern of keys). Headless; reads only.
##   bash tools/godot-run.sh --path . --script res://tools/flash/match_events.gd -- --file=<solo-...-save.json> [--file=...]
##   bash tools/godot-run.sh --path . --script res://tools/flash/match_events.gd -- --self-test
## Each file is first replayed with SimReplay.play (the build's own test waived, the data and every checkpoint still held), then stepped again to count the events; the two must end on the same state.
## Run it on a tree of the commit the files were made with. Prints one line a file, then what was seen and what is missing across them.
## Exit 0: every file reproduced and every moment was seen. 1: something is missing (add matches). 2: a file would not reproduce, or could not be read.

const MOMENTS: Array = ["beam", "clash or struggle", "signature", "building down", "knockout"]


## The moments one tick's events show, added into `seen` (name -> first tick).
static func note(events: Array, tick: int, seen: Dictionary) -> void:
	for e in events:
		var type: String = String(e.type)
		var kind: String = String(e.kind) if "kind" in e and e.kind != null else ""
		var m: Array = []
		if (type == "cue" and kind == "beam_fire") or type == "beam_outcome":
			m.append("beam")
		if (type == "cue" and (kind == "beam_struggle" or kind == "beam_meet")) or type == "clash_draw" or (type == "beam_outcome" and kind == "CLASH"):
			m.append("clash or struggle")
		if (type == "attack" and kind == "sig") or type == "beam_outcome":
			m.append("signature")
		if type == "building_fall":
			m.append("building down")
		if type == "ko":
			m.append("knockout")
		for k in m:
			if not seen.has(k):
				seen[k] = tick


## Adds one tick's attacks and beams by fighter 0 into `p1` ({attacks, beams}). A signature is a beam. Pure.
static func note_p1(events: Array, p1: Dictionary) -> void:
	for e in events:
		if not ("actor" in e) or e.actor == null or int(e.actor) != 0:
			continue
		if String(e.type) == "attack":
			p1.attacks += 1
			if "kind" in e and String(e.kind) == "sig":
				p1.beams += 1
		elif String(e.type) == "cue" and String(e.kind) == "beam_fire":
			p1.beams += 1


## Who drove the two, as the printed words. Pure.
static func drive_words(cpu_from: int, p2_computer: bool, p1: Dictionary) -> String:
	if cpu_from >= 0:
		return "both computer-driven from tick %d" % cpu_from
	if p2_computer:
		return "player one by recorded inputs (%d attacks, %d beams), player two computer-driven" % [int(p1.attacks), int(p1.beams)]
	return "NOT both computer-driven at the end"


## Steps a replay's own recorded inputs and hand-overs, as SimReplay.play does, and notes the moments. Returns {seen, final, cpu_from (the tick from which both of the pair are computer-driven, -1 never), p2_computer, p1}.
static func walk(rp: Dictionary) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var cur: Array = []
	cur.resize(SimStage.slotCount(S))
	var ii: int = 0
	var ti: int = 0
	var seen: Dictionary = {}
	var cpu_from: int = -1
	var p1: Dictionary = {"attacks": 0, "beams": 0}
	for t in range(int(rp.ticks)):
		while ti < rp.toggles.size() and int(rp.toggles[ti][0]) == t:
			SimCore.toggleAI(S, int(rp.toggles[ti][1]))
			ti += 1
		var both: bool = S.fighters[0].ai != null and S.fighters[1].ai != null
		if both and cpu_from < 0:
			cpu_from = t
		elif not both:
			cpu_from = -1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			var inp: Array = rp.inputs[ii]
			var p: int = SimReplay.join(inp[2], inp[3])
			var it = SimIntent.unpack(p) if p >= 0 else null
			if inp.size() == 5 and it != null:
				SimIntent.unpack2(int(inp[4]), it)
			cur[int(inp[1])] = it
			ii += 1
		SimCore.step(S, cur)
		note(S.out.fx, t, seen)
		note_p1(S.out.fx, p1)
		S.out.fx.clear()
		S.out.feed.clear()
	var final: String = SimHash.stateHash(S).gameplay
	var over: bool = S.game.ko != null
	var p2_computer: bool = S.fighters[1].ai != null
	SimCore.dispose(S)
	return {"seen": seen, "final": final, "cpu_from": cpu_from, "over": over, "p2_computer": p2_computer, "p1": p1}


## One file's reading: {ok, why, seen, cpu_from, ticks, seed, over}.
static func read_file(path: String) -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary):
		return {"ok": false, "why": "not a match file"}
	if j.get("replayExact", true) == false:
		return {"ok": false, "why": "it was made with Orb's dev dials moved (replayExact false), so it does not play back on the data; settings: %s" % str(j.get("settings", "?"))}
	var rp: Dictionary = j.get("replay", j)
	var played: Dictionary = SimReplay.play(rp, str(rp.get("build", "")) if rp.has("build") else null)
	if not bool(played.get("ok", false)):
		return {"ok": false, "why": "it does not replay here (%s at tick %d): is this tree the commit it was made with?" % [str(played.get("reason")), int(played.get("firstBadTick", -1))]}
	var w: Dictionary = walk(rp)
	if String(w.final) != String(played.final):
		return {"ok": false, "why": "stepping it again ended on another state than the replay"}
	return {"ok": true, "why": "", "seen": w.seen, "cpu_from": w.cpu_from, "ticks": int(rp.ticks), "seed": int(rp.seed), "over": w.over, "p2_computer": w.p2_computer, "p1": w.p1}


func _init() -> void:
	SimInputData.load_and_apply()
	var files: Array = []
	var self_test: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			files.append(a.substr(7))
		elif a == "--self-test":
			self_test = true
	if self_test:
		quit(_self_test())
		return
	if files.is_empty():
		printerr("match_events: --file=<match file> (more than once for more matches), or --self-test")
		quit(2)
		return
	var all: Dictionary = {}
	var bad: bool = false
	var n: int = 0
	for path in files:
		n += 1
		var r: Dictionary = read_file(path)
		if not bool(r.ok):
			bad = true
			print("match %d: CANNOT BE READ: %s" % [n, r.why])
			continue
		for k in r.seen:
			all[k] = true
		var shown: Array = MOMENTS.filter(func(m): return r.seen.has(m))
		print("match %d: seed %d, %d ticks, %s, to a result %s; shows %s" % [n, int(r.seed), int(r.ticks), drive_words(int(r.cpu_from), bool(r.p2_computer), r.p1), "yes" if bool(r.over) else "NO", ", ".join(PackedStringArray(shown)) if not shown.is_empty() else "none of the five"])
	var missing: Array = MOMENTS.filter(func(m): return not all.has(m))
	print("seen across the matches: %s" % ", ".join(PackedStringArray(MOMENTS.filter(func(m): return all.has(m)))))
	print("MATCH EVENTS: %s" % ("a file could not be read" if bad else ("all five seen" if missing.is_empty() else "MISSING " + ", ".join(PackedStringArray(missing)))))
	quit(2 if bad else (0 if missing.is_empty() else 1))


## Each of the five is named from the events that mean it (made up here, so no match has to happen to show it). Then a match of the computer against itself, recorded as the game records one (player one
## human at first, then handed over), saved, read back; and a damaged copy refused. WHICH moments a given match shows is the fight's business and moves with every change to it, so nothing here asks for a
## particular one: seeds are tried in turn until one shows something (up to three minutes each, stopping once two moments are seen).
func _self_test() -> int:
	var fails: int = 0
	var checks: int = 0
	var made: Dictionary = {}
	for e in [{"type": "cue", "kind": "beam_fire"}, {"type": "cue", "kind": "beam_struggle"}, {"type": "attack", "kind": "sig"}, {"type": "building_fall", "kind": ""}, {"type": "ko", "kind": ""}]:
		var one: Dictionary = {}
		note([e], 7, one)
		made.merge(one)
	var other: Dictionary = {}
	note([{"type": "attack", "kind": "light"}, {"type": "cue", "kind": "blow"}, {"type": "shake", "kind": ""}], 7, other)
	var drawn: Dictionary = {}
	note([{"type": "beam_outcome", "kind": "CLASH"}], 7, drawn)
	checks += 3
	if made.size() != MOMENTS.size() or not MOMENTS.all(func(m): return made.has(m)):
		fails += 1
		print("FAIL each of the five is named from its events (%s)" % str(made.keys()))
	if not other.is_empty():
		fails += 1
		print("FAIL other events name no moment (%s)" % str(other.keys()))
	if not (drawn.has("beam") and drawn.has("clash or struggle") and drawn.has("signature")):
		fails += 1
		print("FAIL a clash's outcome names the beam, the clash and the signature (%s)" % str(drawn.keys()))
	var rp: Dictionary = {}
	var live: Dictionary = {}
	var over: bool = false
	var used: int = 0
	for seed in [4, 7, 4242]:
		var S := SimCore.createSim()
		var rec := SimReplay.recorder(S, seed, {"p1": false, "p2": true}, {"intro": false})
		live = {}
		for t in range(10800):
			if t == 30:
				rec.toggle(0)
			rec.step([SimIntent.new(), null] if t < 30 else null)
			note(S.out.fx, t, live)
			S.out.fx.clear()
			S.out.feed.clear()
			if live.size() >= 2 and t % 600 == 599:
				break
		rp = rec.finish()
		over = S.game.ko != null
		used = seed
		SimCore.dispose(S)
		if not live.is_empty():
			break
	var path: String = "user://match_events_selftest.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"kind": "orb-solo-match", "replay": rp}))
	f.close()
	var r: Dictionary = read_file(path)
	checks += 1
	if not bool(r.ok):
		fails += 1
		print("FAIL a saved match is read: %s" % str(r.why))
	else:
		checks += 3
		if int(r.cpu_from) != 30:
			fails += 1
			print("FAIL the hand-over to the computer is read from the file (both from tick %d, wanted 30)" % int(r.cpu_from))
		if r.seen.keys() != live.keys() or bool(r.over) != over:
			fails += 1
			print("FAIL the moments read back are the ones that happened (%s against %s)" % [str(r.seen.keys()), str(live.keys())])
		if live.is_empty():
			fails += 1
			print("FAIL computer against computer shows at least one of the five on one of the seeds tried: if the game stopped firing beams and signatures, that is the game's to look at")
	# who drove (RL-303 (1)): the words the judging step reads, and the count of fighter 0's attacks and beams
	var p1: Dictionary = {"attacks": 0, "beams": 0}
	note_p1([{"type": "attack", "actor": 0.0, "kind": "light"}, {"type": "attack", "actor": 0.0, "kind": "sig"}, {"type": "attack", "actor": 1.0, "kind": "sig"}, {"type": "cue", "actor": 0.0, "kind": "beam_fire"}], p1)
	checks += 2
	if int(p1.attacks) != 2 or int(p1.beams) != 2:
		fails += 1
		print("FAIL fighter 0's attacks and beams are counted, not the other's (%s)" % str(p1))
	if drive_words(-1, true, p1) != "player one by recorded inputs (2 attacks, 2 beams), player two computer-driven" or drive_words(30, true, p1) != "both computer-driven from tick 30" or drive_words(-1, false, p1) != "NOT both computer-driven at the end":
		fails += 1
		print("FAIL who drove the two is said as the judging step reads it (%s)" % drive_words(-1, true, p1))
	var broken: Dictionary = rp.duplicate(true)
	broken.seed = int(broken.seed) + 1
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"replay": broken}))
	f.close()
	checks += 1
	if bool(read_file(path).ok):
		fails += 1
		print("FAIL a file that does not reproduce is refused")
	var inexact: Dictionary = {"kind": "orb-solo-match", "replayExact": false, "settings": "dial_arrival=1", "replay": rp}
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(inexact))
	f.close()
	var ri: Dictionary = read_file(path)
	checks += 1
	if bool(ri.ok) or not str(ri.why).contains("dev dials"):
		fails += 1
		print("FAIL a file made with the dev dials moved is refused, and says why (%s)" % str(ri))
	print("match_events self-test: %d checks, %d failed; the short match (seed %d, %d ticks) showed %s" % [checks, fails, used, int(rp.ticks), ", ".join(PackedStringArray(live.keys()))])
	print("MATCH EVENTS CHECK: %d check(s) failed" % fails)
	return 1 if fails > 0 else 0
