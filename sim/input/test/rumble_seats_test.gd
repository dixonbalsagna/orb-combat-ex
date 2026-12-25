extends SceneTree
## A rumble request is only ever for a person's seat (slot 0 or 1), whatever the event names: a pack body is a slot over 1 and has no pad. Every cue SimHaptics.requests
## knows (read from its own match, so a new case is covered) and every event event_requests reads is sent with every fighter field set to 5. From the repo root:
##   godot --headless --path . --script res://sim/input/test/rumble_seats_test.gd
## Exit 0 if every check passes.

const BODY: int = 5
const TEXTS: Array = ["", "ready", "start", "end", "both", "sharp", "countin", "overwhelmed", "toward", "away", "p1", "9", "b", "through", "step", "point", "fall"]
const SOURCES: Array = ["", "taken", "hit", "ki", "behind", "b", "capped", "slamDown", "keys|1|0"]
const EVENTS: Array = ["damage", "rush", "launch", "land", "building_hit"]
const CUES: Array = ["stick_stage", "stick_full_send", "windup", "horde_target", "beam_surge"]   # the cues event_requests reads

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print("ok    " if c else "FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	var sw: Dictionary = SimInputData.timing["switches"]
	for s in sw.keys():
		if typeof(sw[s]) == TYPE_BOOL:
			sw[s] = true   # every switch on, in memory only: the widest set of requests
	SimInputData.invalidate()
	for name in _cue_names():
		var bad: Array = []
		for text in TEXTS:
			for source in SOURCES:
				for r in SimHaptics.requests(name, BODY, BODY, text, 1.0, -1, source):
					if int(r["slot"]) > 1 or int(r["slot"]) < 0:
						bad.append("%s to slot %d" % [r["kind"], int(r["slot"])])
		ok(bad.is_empty(), "cue %s, actor and target 5: no request for a pad nobody has %s" % [name, str(bad.slice(0, 2))])
	for row in EVENTS.map(func(t): return [t, ""]) + CUES.map(func(k): return ["cue", k]):
		var bad: Array = []
		for text in TEXTS + ["light", "heavy", "embed", "bounce", "stop", "glance"]:
			for source in SOURCES:
				var e := SimState.FxEvent.new()
				e.type = row[0]
				e.kind = row[1] if row[1] != "" else (text if row[0] == "damage" else "")
				e.text = text
				e.source = source
				e.actor = BODY
				e.target = float(BODY)
				e.attacker = BODY
				e.victim = BODY
				e.owner = BODY
				e.k = 2.0
				e.n = 3.0
				e.spd = 2000.0
				e.amount = 2000.0
				e.tick = checks * 100
				for r in SimHaptics.event_requests(e):
					if int(r["slot"]) > 1 or int(r["slot"]) < 0:
						bad.append("%s to slot %d" % [r["kind"], int(r["slot"])])
		ok(bad.is_empty(), "event %s %s, everyone 5: no request for a pad nobody has %s" % [row[0], row[1], str(bad.slice(0, 2))])
	# and a person's seat still gets its own
	var mine: Array = SimHaptics.requests("air_brake", 1, -1, "ready", 0.0)
	ok(mine.size() == 1 and int(mine[0]["slot"]) == 1 and mine[0]["kind"] == "brake_ready", "cue air_brake for player two still asks their pad (%s)" % str(mine))
	print("rumble_seats_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## The names on the case lines of the cue match in sim/input/haptics.gd.
func _cue_names() -> Array:
	var src: String = FileAccess.get_file_as_string("res://sim/input/haptics.gd")
	var from: int = src.find("\n\tmatch name:\n")
	var to: int = src.find("\nstatic func ", from)
	if to < 0:
		to = src.length()   # it is the last function
	var out: Array = []
	var quoted := RegEx.create_from_string("\"([a-z_]+)\"")
	for line in src.substr(from, to - from).split("\n"):
		if line.begins_with("\t\t\""):
			for m in quoted.search_all(line):
				out.append(m.get_string(1))
	ok(out.size() >= 18, "the cue names were read from the match (%d)" % out.size())
	return out
