extends SceneTree
## Headless checks for "no press of B fires a beam or a signature, alone or with any shoulder, in any stance or layout" (docs/design/overnight-2026-11-08.md (b); docs/controls/b-no-beam.md): every pad, keyboard and touch
## preset, every stance on its own and in the pairs a thumb can hold (LB guard, RB energy, RT power, LT dodge), B tapped and held, at three distances, the flight strikes on (the Sunday build's rows), a standing rival,
## the real layout built tick by tick into the sim. With switches.bNoBeam on no combination starts a beam. Off (the control), some combination does, so the scan can tell. From the repo root:
##   godot --headless --path . --script res://sim/input/test/b_no_beam_layouts_test.gd
## The full scan runs on the old arena: a match that names no world builds the data's planet, 0.7 s a match, about 30 minutes for the whole scan (2026-12-15). The rows are about what a press does, so each switch state
## then repeats a sample (the pad, each stance alone, tap and held, 212) on the data's own world and wants the arena's answer. Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0
var zip_fs0: bool = false
var runs: int = 0
var latest: int = 0   # the latest tick after B's press at which a beam was first seen
var world: String = "arena"   # "" for the data's own world (the sample)

const PRESETS: Array = ["arena", "arena-swapped", "simple-pad", "kb-solo", "kb-solo-swapped", "kb-shared-p1", "kb-shared-p2", "touch-full"]
const STANCES: Array = [[], ["guard"], ["mode"], ["power"], ["dodge"], ["guard", "mode"], ["dodge", "guard"], ["power", "dodge"], ["mode", "dodge"], ["power", "mode"], ["power", "guard"]]
const DISTS: Array = [80.0, 212.0, 800.0]
const WATCH: int = 60   # ticks watched after B's press (a held B is let go at 24); the last line says how late a beam was seen
const SINGLES: Array = [[], ["guard"], ["mode"], ["power"], ["dodge"]]   # the sample's stances


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.pin_switches_off()
	zip_fs0 = bool(DirZip.fsCfg().get("enabled", false))
	DirZip.fsCfg()["enabled"] = true   # the Sunday build's flight strikes row: one key in interrupts.json, two in timing.json
	_sw(true)
	var leaks_on: Array = _scan()
	ok(leaks_on.is_empty(), "on: no B press starts a beam in any preset, stance, hold or distance (%d leaks: %s)" % [leaks_on.size(), str(leaks_on.slice(0, 6))])
	print("scanned %d runs with the switch on" % runs)
	_sample(leaks_on, "on")
	_sw(true, true)
	runs = 0
	var leaks_keep: Array = _scan()
	var all_rt: bool = true
	var rt_alone: bool = false
	for l in leaks_keep:
		all_rt = all_rt and (" power " in (" " + String(l) + " ") or String(l).contains("power"))
		rt_alone = rt_alone or String(l).begins_with("arena power ")
	ok(not leaks_keep.is_empty() and all_rt and rt_alone, "interim (bNoBeamKeepRt): the only beams from B are the ones with RT in the combination, and RT + B on the pad is still one (%d leaks, e.g. %s)" % [leaks_keep.size(), str(leaks_keep.slice(0, 4))])
	print("scanned %d runs with the interim: %d beams from B, all with RT held" % [runs, leaks_keep.size()])
	_sample(leaks_keep, "interim")
	runs = 0
	var leaks_chan: Array = _scan(30)   # the same scan with B 30 ticks after the stances (an RT channel is on): Game Design's condition
	ok(leaks_chan.is_empty(), "interim: B pressed 30 ticks after the stance (an RT channel) fires no signature in any preset or stance combination (%d leaks: %s)" % [leaks_chan.size(), str(leaks_chan.slice(0, 4))])
	print("scanned %d runs with the interim and B 30 ticks after the stance: %d beams from B" % [runs, leaks_chan.size()])
	_sample(leaks_chan, "interim, B 30 ticks later", 30)
	_sw(false)
	runs = 0
	var leaks_off: Array = _scan()
	ok(leaks_off.size() >= 1, "off (the control): the same scan finds beams from B (%d found, e.g. %s), so it can tell" % [leaks_off.size(), str(leaks_off.slice(0, 3))])
	print("scanned %d runs with the switch off: %d beams from B (%s)" % [runs, leaks_off.size(), str(leaks_off.slice(0, 12))])
	_sample(leaks_off, "off")
	DirZip.fsCfg()["enabled"] = zip_fs0
	SimInputData.pin_switches_off()
	print("the latest beam was first seen %d ticks after the press, of %d watched" % [latest, WATCH])
	print("b_no_beam_layouts_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _sw(on: bool, keep_rt: bool = false) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	sw["signatureRtOnly"] = true
	sw["flightStrikeB"] = true
	sw["dodgeHeld"] = true
	sw["bNoBeam"] = on
	sw["bNoBeamKeepRt"] = keep_rt
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()


## The sample on the data's own world, against what the arena scan found for the same runs.
func _sample(scanned: Array, what: String, lead: int = 10) -> void:
	var keys: Array = []
	for st in SINGLES:
		for h in ["tap", "held"]:
			keys.append("arena %s %s 212" % ["+".join(st) if not st.is_empty() else "none", h])
	var want: Array = keys.filter(func(k): return k in scanned)
	world = ""
	var got: Array = _scan(lead, ["arena"], SINGLES, [212.0])
	world = "arena"
	ok(got == want, "%s: the sample of %d runs on the data's own world answers as the arena does (%s, want %s)" % [what, keys.size(), str(got), str(want)])


## The control of an action's plain binding in a preset ("" if it has none).
func _ctl(preset: Dictionary, action: String) -> String:
	for b in preset["bindings"]:
		if str(b["action"]) == action and b.get("layer", null) == null and b.get("gesture", null) == null and (b["controls"] as Array).size() == 1:
			return str(b["controls"][0])
	return ""


func _scan(lead: int = 10, presets: Array = PRESETS, stances: Array = STANCES, dists: Array = DISTS) -> Array:
	var leaks: Array = []
	for pid in presets:
		var preset: Dictionary = SimInputData.preset(pid)
		if preset.is_empty():
			ok(false, "scan: the preset %s exists" % pid)
			continue
		var b: String = _ctl(preset, "signature")
		if b == "":
			continue
		for st in stances:
			var ctls: Array = []
			var have: bool = true
			for a in st:
				var c: String = _ctl(preset, a)
				if c == "":
					have = false
				ctls.append(c)
			if not have:
				continue
			for hold_b in [false, true]:
				for dist in dists:
					if _beam(preset, ctls, b, hold_b, dist, lead):
						leaks.append("%s %s %s %d" % [pid, "+".join(st) if not st.is_empty() else "none", "held" if hold_b else "tap", int(dist)])
	return leaks


func _beam(preset: Dictionary, ctls: Array, b: String, hold_b: bool, dist: float, lead: int = 10) -> bool:
	runs += 1
	var layout := SimLayout.new(preset)
	var su := {"v2": [true, true], "assists": [[], []], "intro": false}
	su["horde"] = false   # a duel check: Pile-On (on in Orb's state) has no beam from B, so every row here was about nothing
	if world != "":
		su["world"] = world
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, su)
	var a = S.fighters[0]
	var r = S.fighters[1]
	r.x = SimWrap.wrap(a.x + dist)
	r.y = a.y
	var quiet := SimIntent.new()
	var beam: bool = false
	for t in range(30):
		SimCore.step(S, [layout.build(), quiet])
		layout.consumed()
		S.out.fx.clear()
	for c in ctls:
		layout.press(c)
	for t in range(lead):
		SimCore.step(S, [layout.build(), quiet])
		layout.consumed()
		S.out.fx.clear()
	layout.press(b)
	for t in range(WATCH):
		if t == (24 if hold_b else 3):
			layout.release(b)
		SimCore.step(S, [layout.build(), quiet])
		layout.consumed()
		for e in S.out.fx:
			var nm: String = String(e.kind) if String(e.type) == "cue" else String(e.type)
			if int(e.actor) == 0 and (nm == "beam_fire" or nm == "beam_charge" or nm == "beam_outcome"):
				beam = true
		S.out.fx.clear()
		if beam:
			latest = maxi(latest, t)
			break
	SimCore.dispose(S)
	return beam
