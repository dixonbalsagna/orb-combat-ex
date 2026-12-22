extends SceneTree
## The span of a Pile-On match a G21 reading covers, from its saved match file (Tools, 2026-12-21; Legal RL-463; docs/tools/scene-comparison-plan.md section 3b).
## The span starts at the first frame, runs at least MIN_TICKS (5 minutes, 18,000 ticks) of play after the card closes, and goes on until the run's own event list shows each of the NEEDED moments
## at least once and a body of each kind that has arrived; it ends at the BACKSTOP (12:00, 43,200 ticks) at the latest. A moment or a kind missing at the end is a FINDING, not a pass.
##   bash tools/godot-run.sh --path . --script res://tools/flash/span_events.gd -- --file=<solo-...-save.json> [--min-ticks=18000]
##   bash tools/godot-run.sh --path . --script res://tools/flash/span_events.gd -- --self-test
## It replays the file with SimReplay.play (the data and every checkpoint held), steps it again to read the events (the two must end on the same state), and prints the span in ticks and each moment with the
## tick it was first seen. Headless; reads only. The program that made the recording prints nothing: this is how the events are known without changing it.
## Exit 0: the span is complete (every moment and every arrived kind seen). 1: something is missing (a finding). 2: the file would not reproduce, or could not be read.

const MIN_TICKS: int = 18000
const BACKSTOP: int = 43200
const NEEDED: Array = ["juggle", "charge to full", "beam", "slam", "building damaged in stages", "building felled", "crater"]
## Its own item (Legal RL-471): a body sent into a building (building_hit). It is read and printed, and its absence is named, but it never makes the span incomplete: with the Pile-On sends the planned smash is air-braked and
## the body does not reach the building (Tools' finding of 2026-12-21, for Encounter), so waiting for it would run every span to the backstop. A building damaged in stages and felled by a beam, a blow or a slam is the building moment.
const OWN_ITEM: String = "building hit"
const KINDS: Array = ["fodder", "bruiser", "speedster"]


static func _f(e, name: String) -> String:
	return String(e.get(name)) if name in e and e.get(name) != null else ""


## The moments (and body kinds) one tick's events show, added into `seen` (name -> first tick). Names: the NEEDED ones, "arrived:<kind>" (a body of that kind came into the fight: the cue horde_arrive,
## its text the kind) and "broken:<kind>" (one broke open: horde_break, its source the kind), and "caught" (a juggle's catch: juggle_send with a text of 2 or more; informational). Pure.
static func note(events: Array, tick: int, seen: Dictionary) -> void:
	for e in events:
		var type: String = _f(e, "type")
		var kind: String = _f(e, "kind")
		var m: Array = []
		if type == "cue":
			if kind == "horde_break":
				m.append("juggle")
				var bk: String = _f(e, "source")
				if bk != "":
					m.append("broken:" + bk)
			elif kind == "juggle_send" and int(_f(e, "text")) >= 2:
				m.append("caught")
			elif kind == "horde_slam":
				m.append("slam")
			elif kind == "horde_charge" and _f(e, "text") == "release" and _f(e, "source") == "3":
				m.append("charge to full")
			elif kind == "beam_fire":
				m.append("beam")
			elif kind == "horde_arrive" and _f(e, "text") != "":
				m.append("arrived:" + _f(e, "text"))
		elif type == "beam_outcome":
			m.append("beam")
		elif type == "building_hit":
			m.append("building hit")
		elif type == "building_stage":
			m.append("building damaged in stages")
		elif type == "building_fall":
			m.append("building felled")
		elif type == "crater":
			m.append("crater")
		for k in m:
			if not seen.has(k):
				seen[k] = tick


## The span from what was seen: {end (ticks), missing (the NEEDED moments never seen, and the kinds that arrived and never broke), complete}. `ticks` is the match's length. Pure.
static func span(seen: Dictionary, ticks: int, min_ticks: int = MIN_TICKS) -> Dictionary:
	var missing: Array = []
	var last: int = 0
	for n in NEEDED:
		if seen.has(n):
			last = maxi(last, int(seen[n]))
		else:
			missing.append(n)
	for k in KINDS:
		if seen.has("arrived:" + k):
			if seen.has("broken:" + k):
				last = maxi(last, int(seen["broken:" + k]))
			else:
				missing.append("a body of the kind " + k + " (arrived, never broken)")
	var cap: int = mini(ticks, BACKSTOP)
	var end: int = mini(maxi(min_ticks, last), cap)
	return {"end": end, "missing": missing, "complete": missing.is_empty() and ticks >= min_ticks}


## Steps a replay's own recorded inputs and hand-overs, as SimReplay.play does, and notes the events. Returns {seen, final}.
static func walk(rp: Dictionary) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var cur: Array = []
	cur.resize(SimStage.slotCount(S))
	var ii: int = 0
	var ti: int = 0
	var seen: Dictionary = {}
	for t in range(int(rp.ticks)):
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
		note(S.out.fx, t, seen)
		S.out.fx.clear()
		S.out.feed.clear()
	var final: String = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	return {"seen": seen, "final": final}


## One file's reading: {ok, why, seen, ticks, seed}.
static func read_file(path: String) -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary):
		return {"ok": false, "why": "not a match file"}
	if j.get("replayExact", true) == false:
		return {"ok": false, "why": "it was made with Orb's dev dials moved (replayExact false), so it does not play back on the data"}
	var rp: Dictionary = j.get("replay", j)
	var played: Dictionary = SimReplay.play(rp, str(rp.get("build", "")) if rp.has("build") else null)
	if not bool(played.get("ok", false)):
		return {"ok": false, "why": "it does not replay here (%s at tick %d): is this tree the commit it was made with?" % [str(played.get("reason")), int(played.get("firstBadTick", -1))]}
	var w: Dictionary = walk(rp)
	if String(w.final) != String(played.final):
		return {"ok": false, "why": "stepping it again ended on another state than the replay"}
	return {"ok": true, "why": "", "seen": w.seen, "ticks": int(rp.ticks), "seed": int(rp.seed)}


## The record's lines for a reading: the span in ticks and each moment with its tick, then the claim's limit (RL-463 (2)). Pure.
static func lines(r: Dictionary, sp: Dictionary) -> Array:
	var out: Array = ["span: from the first frame; ticks 0 to %d of the match's %d (at least %d after the card closed, then until every moment below was seen, at the latest the backstop at %d)" % [int(sp.end), int(r.ticks), MIN_TICKS, BACKSTOP]]
	for n in NEEDED:
		out.append("  %s: %s" % [n, ("first at tick %d" % int(r.seen[n])) if r.seen.has(n) else "NOT SEEN"])
	out.append("  a body sent into a building (its own item, RL-471): %s" % (("first at tick %d" % int(r.seen[OWN_ITEM])) if r.seen.has(OWN_ITEM) else "NOT SEEN (a named finding, not a missing moment: the planned smash is air-braked in the Pile-On sends)"))
	for k in KINDS:
		var a: String = ("arrived at tick %d" % int(r.seen["arrived:" + k])) if r.seen.has("arrived:" + k) else "never arrived"
		var b: String = (", first broke at tick %d" % int(r.seen["broken:" + k])) if r.seen.has("broken:" + k) else (", never broke" if r.seen.has("arrived:" + k) else "")
		out.append("  body kind %s: %s%s" % [k, a, b])
	if r.seen.has("caught"):
		out.append("  (a juggle's catch first at tick %d)" % int(r.seen["caught"]))
	out.append("the reading claims nothing for later minutes or waves than the span above")
	if not sp.missing.is_empty():
		out.append("FINDING: missing at the end of the span: " + ", ".join(PackedStringArray(sp.missing)))
	return out


func _init() -> void:
	SimInputData.load_and_apply()
	var files: Array = []
	var min_ticks: int = MIN_TICKS
	var self_test: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			files.append(a.substr(7))
		elif a.begins_with("--min-ticks="):
			min_ticks = int(a.substr(12))
		elif a == "--self-test":
			self_test = true
	if self_test:
		quit(_self_test())
		return
	if files.size() != 1:
		printerr("span_events: --file=<match file> (one), or --self-test")
		quit(2)
		return
	var r: Dictionary = read_file(files[0])
	if not bool(r.ok):
		print("CANNOT BE READ: %s" % r.why)
		quit(2)
		return
	var sp: Dictionary = span(r.seen, int(r.ticks), min_ticks)
	for l in lines(r, sp):
		print(l)
	print("SPAN EVENTS: %s" % ("complete" if bool(sp.complete) else "a finding (see above)"))
	quit(0 if bool(sp.complete) else 1)


## The events are named from made ones (no match has to happen to show it), the span from made seen-lists, and a short Pile-On match of the computer against itself is recorded, saved, read back and
## reproduced; WHICH moments it shows is the fight's business, so nothing here asks for a particular one. A damaged copy is refused.
func _self_test() -> int:
	var fails: int = 0
	var checks: int = 0
	var seen: Dictionary = {}
	note([{"type": "cue", "kind": "horde_arrive", "text": "fodder", "source": ""}, {"type": "cue", "kind": "horde_arrive", "text": "bruiser", "source": ""},
		{"type": "cue", "kind": "horde_break", "text": "heavy", "source": "fodder"}, {"type": "cue", "kind": "juggle_send", "text": "1"}, {"type": "cue", "kind": "juggle_send", "text": "2"},
		{"type": "cue", "kind": "horde_slam", "text": "", "source": "B"}, {"type": "cue", "kind": "horde_charge", "text": "start", "source": "B"}, {"type": "cue", "kind": "horde_charge", "text": "release", "source": "2"},
		{"type": "cue", "kind": "horde_charge", "text": "release", "source": "3"}, {"type": "cue", "kind": "beam_fire"}, {"type": "building_hit"}, {"type": "building_stage"}, {"type": "building_fall"}, {"type": "crater"}, {"type": "shake"}], 100, seen)
	checks += 1
	var want: Array = ["juggle", "broken:fodder", "caught", "slam", "charge to full", "beam", "building hit", "building damaged in stages", "building felled", "crater", "arrived:fodder", "arrived:bruiser"]
	if seen.size() != want.size() or not want.all(func(w): return seen.has(w) and int(seen[w]) == 100):
		fails += 1
		print("FAIL the events name the moments and the kinds (%s)" % str(seen.keys()))
	checks += 1
	if seen.has("arrived:speedster") or seen.has("broken:bruiser"):
		fails += 1
		print("FAIL a kind that did not arrive, or one that arrived and did not break, is not marked seen")
	# a juggle's own send ("1") and a charge released below full and the charge's start are not the moments
	var none: Dictionary = {}
	note([{"type": "cue", "kind": "juggle_send", "text": "1"}, {"type": "cue", "kind": "horde_charge", "text": "start", "source": "3"}, {"type": "cue", "kind": "horde_charge", "text": "release", "source": "2"}], 5, none)
	checks += 1
	if not none.is_empty():
		fails += 1
		print("FAIL the break's own send, a charge's start and a charge below full name no moment (%s)" % str(none.keys()))
	# the span
	var full: Dictionary = {"juggle": 900, "charge to full": 2000, "beam": 700, "slam": 30000, "building hit": 5000, "building damaged in stages": 600, "building felled": 700, "crater": 400, "arrived:fodder": 10, "broken:fodder": 900, "arrived:bruiser": 3000, "broken:bruiser": 31000}
	var a: Dictionary = span(full, 43200)
	var b: Dictionary = span({"juggle": 900, "charge to full": 2000, "beam": 700, "slam": 1000, "building damaged in stages": 600, "building felled": 700, "crater": 400}, 43200)
	var c: Dictionary = span({"juggle": 900, "beam": 700, "arrived:fodder": 10, "broken:fodder": 900, "arrived:speedster": 40000}, 43200)
	var d: Dictionary = span(full, 12000)
	checks += 4
	if not (int(a.end) == 31000 and bool(a.complete) and a.missing.is_empty()):
		fails += 1
		print("FAIL the span ends at the last moment first seen when that is past five minutes (%s)" % str(a))
	if not (int(b.end) == 18000 and bool(b.complete)):
		fails += 1
		print("FAIL the span runs at least five minutes of play (%s)" % str(b))
	if bool(c.complete) or not ("charge to full" in c.missing and "slam" in c.missing and c.missing.size() == 6):
		fails += 1
		print("FAIL a moment never seen, and a kind that arrived and never broke, are findings (%s)" % str(c))
	if bool(d.complete):
		fails += 1
		print("FAIL a match shorter than five minutes of play is not a complete span (%s)" % str(d))
	# a short Pile-On match, computer against computer, recorded, saved, read back
	var S := SimCore.createSim()
	var rec := SimReplay.recorder(S, 5, {"p1": true, "p2": true}, {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	var live: Dictionary = {}
	for t in range(1800):
		rec.step(null)
		note(S.out.fx, t, live)
		S.out.fx.clear()
		S.out.feed.clear()
	var rp: Dictionary = rec.finish()
	SimCore.dispose(S)
	var path: String = "user://span_events_selftest.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"kind": "orb-solo-match", "replay": rp}))
	f.close()
	var r: Dictionary = read_file(path)
	checks += 2
	if not bool(r.ok):
		fails += 1
		print("FAIL a saved Pile-On match is read: %s" % str(r.why))
	elif r.seen.keys() != live.keys():
		fails += 1
		print("FAIL the events read back are the ones that happened (%s against %s)" % [str(r.seen.keys()), str(live.keys())])
	var broken: Dictionary = rp.duplicate(true)
	broken.seed = int(broken.seed) + 1
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"replay": broken}))
	f.close()
	if bool(read_file(path).ok):
		fails += 1
		print("FAIL a file that does not reproduce is refused")
	print("span_events self-test: %d checks, %d failed; a 1,800-tick Pile-On match of the computer against itself showed %s" % [checks, fails, ", ".join(PackedStringArray(live.keys()))])
	print("SPAN EVENTS CHECK: %d check(s) failed" % fails)
	return 1 if fails > 0 else 0
