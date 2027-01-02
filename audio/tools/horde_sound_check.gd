extends SceneTree
## The horde's sounds (docs/audio/horde-sounds.md; audio/audio_horde.gd; the cues are Encounter's, sim/director/horde.gd).
##   bash tools/godot-run.sh --path . --script res://audio/tools/horde_sound_check.gd [-- --out=DIR]
## In any build: the four new sounds render and sit at their levels, every one of the horde's cues has a sound or a reason to be silent
## (the contract below), every layer names a sound the bank has, a body's fall is heard once, the rules bend by kind and weight as
## written, and with the file's `enabled` false nothing plays. In a build with the horde (its data file in) it also plays a real horde
## match and checks that every horde cue the sim sends is in the data (the kept target's change cue among them, with its switch on), that waves, arrivals, falls and the rest are heard, that nothing
## else plays, and that the sim is the same with the sound read or not. --out=DIR (the horde only) writes the moments as WAVs, mixed
## from the cues that fired at the game's level. The last line is the verdict.

const RATE: int = 24000
const NEW_IDS: Array = ["horde.wave", "horde.heart", "horde.down", "horde.up"]
## The EP's list, with every text each cue carries (from sim/director/horde.gd): [cue, texts]. "" is a cue with no text.
const CONTRACT: Array = [
	["horde_wave", [""]], ["horde_arrive", ["fodder", "bruiser", "speedster"]], ["horde_wind", [""]], ["horde_pack", ["hit", "guarded", "miss", "dodged", "blocked"]],
	["horde_blow", ["start", "air", "whiff", "off", "half"]], ["horde_fall", ["dropped", "sent", "launched", "down"]], ["horde_worn", ["half", "quarter"]], ["horde_last", [""]],
	["horde_down", [""]], ["horde_up", [""]], ["horde_join", ["fresh", "back"]], ["horde_leave", [""]], ["horde_rest", [""]], ["horde_lone", [""]],
	["horde_over", ["cleared", "down", "time"]], ["horde_hold", ["go", "stop"]],
	["horde_knock", ["light", "medium", "heavy"]], ["horde_guard", ["front"]],   # GD rulings-2026-12-20: the knock, and a bruiser's guard
	["horde_break", ["light", "medium", "heavy"]], ["horde_juggle", ["1", "2", "3", "4", "5", "6"]], ["horde_bounce", ["land", "light", "medium", "heavy"]], ["horde_slam", [""]],   # section 2: the juggle
	["horde_finish", ["up", "upAway", "across", "downAway", "into", "past"]],   # section 2a: the finish that goes where it's aimed (sim/director/finish.gd)
	["horde_charge", ["start", "release", "spoiled"]],   # section 5: a held charged strike
	["horde_chase", ["start", "catch", "miss", "off", "owed"]],   # the flight after the one you sent (Encounter's pile-chase)
	["horde_carry", ["2", "3", "4"]],   # Simulation's (sim/core/horde.gd carry), the text the place the body left
]
var failed: int = 0
var bank: AudioBank
var out_dir: String = ""


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	DirHorde.noCarryForTests = true   # Encounter's carry at the fall (GB-019, DirHorde._fell) off: this check drives SimHorde.carry itself, as it was written to
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	bank = AudioBank.new()
	var horde: bool = ResourceLoader.exists("res://sim/core/horde.gd")
	print("the horde is %s this build" % ("IN" if horde else "NOT in"))
	_data(horde)
	_new_sounds()
	_mapping()
	_chase()
	_targets()
	_holds()
	_finish()
	_rear_third()
	_guard()
	_juggle(horde)
	_charge(horde)
	_sweep_rows(horde)
	_inset(horde)
	_roof()
	_off()
	if horde:
		_half()
		_flight()
		_real()
		_guard_real()
		_juggle_real()
		_charge_real()
		_sweep_real()
		_inset_real()
		_passive()
		_target_real()
		_hold_real()
		_half_real()
	else:
		print("skip  the real horde match needs the horde; the rows above stand on their own")
	print("HORDE SOUND: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _data(horde: bool) -> void:
	print("--- the sounds")
	var cfg: Dictionary = bank.horde
	ok(bool(cfg.get("enabled", false)), "horde_cues.json is enabled (it makes no sound until the sim sends a horde cue)")
	for id in NEW_IDS:
		var good: bool = bank.has_sound(id)
		var peak: float = -99.0
		var secs: float = 0.0
		if good:
			for v in range(bank.variants(id)):
				var buf: PackedFloat32Array = bank.buffer(id, v)
				peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
				secs = float(buf.size()) / float(bank.rate_of(id))
		var want: float = float(bank._recipe(id).get("peak_db", 0.0))
		ok(good and absf(peak - want) < 0.3 and secs > 0.3 and secs <= 1.5, "%-12s renders: %.2f s, peak %.1f dB" % [id, secs, peak])
	var missing: PackedStringArray = PackedStringArray()
	var silent: int = 0
	var rules: int = 0
	for kind in cfg.cues:
		for key in cfg.cues[kind]:
			var r: Dictionary = cfg.cues[kind][key]
			if r.has("silent"):
				silent += 1
				if String(r.silent).length() < 12:
					missing.append("%s/%s: no reason" % [kind, key])
				continue
			rules += 1
			for k in ["layers", "priority", "cls", "cap"]:
				if not r.has(k):
					missing.append("%s/%s lacks %s" % [kind, key, k])
			for L in r.get("layers", []):
				if not bank.has_sound(String(L.sound)):
					missing.append("%s/%s: no sound %s" % [kind, key, String(L.sound)])
				if float(L.gain_db) > -1.0 or float(L.gain_db) < -20.0:
					missing.append("%s/%s: %s at %.1f dB is out of range" % [kind, key, String(L.sound), float(L.gain_db)])
	ok(missing.is_empty(), "every rule is whole, names sounds the bank has, and sits between -20 and -1 dB; every silence has its reason (%d rules, %d silent) %s" % [rules, silent, ", ".join(missing)])
	var least_hit: int = 40
	var cheap: Array = []
	for kind in ["horde_arrive", "horde_wind", "horde_blow", "horde_fall"]:
		for key in cfg.cues[kind]:
			var r: Dictionary = cfg.cues[kind][key]
			if not r.has("silent") and key != "*/behind":
				cheap.append(int(r.priority))
	ok(cheap.max() <= 52, "the frequent sounds (arriving, winding up, swinging, falling) stay under a heavy hit's rung (the most %d, a heavy hit is 60)" % cheap.max())
	ok(int(cfg.cues.horde_down["*"].priority) > int(cfg.cues.horde_wave["*"].priority) and int(cfg.cues.horde_wind["*/behind"].priority) > int(cfg.cues.horde_wind["*"].priority), "what the player must not miss is higher: down over the wave's horn, a blow from behind over a plain wind-up")
	var extra: Array = bank.extra_ids()
	var warmed: int = 0
	for id in NEW_IDS:
		if extra.has(id):
			warmed += 1
	ok(warmed == (NEW_IDS.size() if horde else 0), "the warm-up renders them %s (%d of %d)" % ["in a build with the horde" if horde else "in no build without the horde", warmed, NEW_IDS.size()])


## The four new sounds, one after another, as the rules play them (wave, the two wear stages, the fall, the get-up).
func _new_sounds() -> void:
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var S := _match()
	var line: Array = []
	var t: int = 0
	for row in [["horde_wave", "1"], ["horde_worn", "half"], ["horde_worn", "quarter"], ["horde_last", ""], ["horde_down", ""], ["horde_up", ""], ["horde_over", "cleared"]]:
		for c in _heard(ac, S, _event(S, 0, row[0], row[1])):
			line.append([t, c])
		t += 90
	_wav("horde-new-sounds", line)
	SimCore.dispose(S)


func _match(setup: Dictionary = {}, ai2: bool = true) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"v2": [true, true], "intro": false, "planet": 7, "touch": 2, "planetGen": 3}
	su.merge(setup, true)
	SimCore.newMatch(S, 41, {"p1": false, "p2": ai2}, su)
	return S


## A sim cue as the host would hand it on (built by hand, so any slot can act: a build without the horde has two bodies only).
func _event(_S: SimState, actor: int, kind: String, text: String, source: String = "") -> Array:
	var e := SimState.FxEvent.new()
	e.type = "cue"
	e.kind = kind
	e.text = text
	e.source = source
	e.actor = float(actor)
	return [e]


## What the horde's own mapper makes of staged cues, by itself (the whole mapper also keeps the wind and the weather going, which are not its).
func _heard(ac: AudioCues, S: SimState, events: Array) -> Array:
	var out: Array = []
	for e in events:
		ac.horde.on_cue(S, e, out)
	return out


func _mapping() -> void:
	print("--- the cues")
	var S := _match()
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var heard: Dictionary = {}
	var gaps: PackedStringArray = PackedStringArray()
	for row in CONTRACT:
		for text in row[1]:
			var r: Dictionary = ac.horde.rule_for(row[0], text, "")
			if r.is_empty():
				gaps.append("%s \"%s\"" % [row[0], text])
				continue
			var n: int = _heard(ac, S, _event(S, 0, row[0], text, "fodder" if row[0] == "horde_fall" else "")).size()
			heard["%s/%s" % [row[0], text]] = n
			var voiceless: bool = r.has("silent") or (row[0] == "horde_blow" and text == "half") or row[0] == "horde_guard" or row[0] == "horde_charge"      # these change the blow's own hit (the sections on the flurry and the guard), no voice of their own; a charge's spoil waits a few ticks (the section on charged strikes)
			if voiceless != (n == 0):
				gaps.append("%s \"%s\": %s but %d cues" % [row[0], text, "silent" if r.has("silent") else "sounding", n])
	ok(gaps.is_empty(), "every cue of the contract (%d of them, %d texts) is a sound or a named silence, and does what its rule says %s" % [CONTRACT.size(), heard.size(), ", ".join(gaps)])
	var quiet: Array = []
	for k in heard:
		if int(heard[k]) == 0:
			quiet.append(k)
	quiet.sort()
	print("     silent on purpose: " + ", ".join(quiet))
	ok(_heard(ac, S, _event(S, 0, "horde_unknown", "x")).is_empty(), "a horde cue the data does not know makes no sound (and the real match below fails the check if it ever sends one)")

	DirHorde.rearOn()
	var play: Dictionary = DirHorde._c().play      # the old warning's rows are with the rear-third rule off; the section on it has the other
	var rear_was = play.get("rear", {}).get("enabled", false)
	if play.has("rear"):
		play.rear["enabled"] = false
	var plain: Array = _heard(ac, S, _event(S, 0, "horde_wind", "A"))
	var behind: Array = _heard(ac, S, _event(S, 0, "horde_wind", "A", "behind"))
	ok(plain.size() == 1 and behind.size() == 2 and behind[0].gain_db > plain[0].gain_db + 4.0 and behind[0].pitch < plain[0].pitch and behind[0].cls == "horde.behind" and int(behind[0].priority) > int(plain[0].priority), "a wind-up from behind is louder (%.1f over %.1f dB), lower and doubled, and ranks higher" % [behind[0].gain_db, plain[0].gain_db])
	if play.has("rear"):
		play.rear["enabled"] = rear_was
	var wave: Array = _heard(ac, S, _event(S, -1, "horde_wave", "3", "12"))
	ok(wave.size() == 1 and wave[0].ambient and wave[0].sound == "horde.wave", "the wave's horn is in the middle of the screen, from no one")
	ok(ac.consume(S, _event(S, -1, "horde_wave", "1", "3")).any(func(c): return c.sound == "horde.wave"), "and the whole mapper hands it on")

	var p: Dictionary = {}
	for kind in ["fodder", "bruiser", "speedster"]:
		p[kind] = _heard(ac, S, _event(S, 2, "horde_arrive", kind))
	ok(p.fodder.size() == 1 and p.bruiser.size() == 1 and p.speedster.size() == 1 and p.bruiser[0].pitch < p.fodder[0].pitch - 0.15 and p.speedster[0].pitch > p.fodder[0].pitch + 0.1, "an arrival is heard by kind: a bruiser lower (%.2f), a speedster higher (%.2f) than a fodder (%.2f)" % [p.bruiser[0].pitch, p.speedster[0].pitch, p.fodder[0].pitch])

	ac.reset(41)
	var f1: Array = _heard(ac, S, _event(S, 2, "horde_fall", "sent", "bruiser"))
	var f2: Array = _heard(ac, S, _event(S, 2, "horde_fall", "sent", "bruiser"))
	ok(f1.size() == 2 and f2.is_empty(), "a body sent by a medium blow falls once: its landing (the same word again) is silent")
	var l1: Array = _heard(ac, S, _event(S, 3, "horde_fall", "launched", "fodder"))
	var l2: Array = _heard(ac, S, _event(S, 3, "horde_fall", "sent", "fodder"))
	ok(l1.size() == 1 and l2.is_empty(), "a body launched by a heavy falls once, and its landing is silent")
	var d1: Array = _heard(ac, S, _event(S, 4, "horde_fall", "dropped", "fodder"))
	var d2: Array = _heard(ac, S, _event(S, 4, "horde_fall", "dropped", "speedster"))
	ok(d1.size() == 1 and d2.size() == 1, "every body dropped where it stands is heard")
	_heard(ac, S, _event(S, 2, "horde_arrive", "fodder"))
	ok(_heard(ac, S, _event(S, 2, "horde_fall", "sent", "fodder")).size() == 2, "a place that refilled and is sent again is heard again")
	var dbs: Array = []
	for kind in ["fodder", "bruiser", "speedster"]:
		ac.reset(41)
		dbs.append(_heard(ac, S, _event(S, 2, "horde_fall", "dropped", kind))[0].gain_db)
	ok(dbs[1] > dbs[0] + 2.0, "a bruiser falls heavier than a fodder (%.1f over %.1f dB)" % [dbs[1], dbs[0]])
	var last: Array = _heard(ac, S, _event(S, 0, "horde_last", ""))
	ok(last.size() == 1 and last[0].cls == "coop.brink", "the last legs share the brink's caption class, so one line says it")
	var worn: Array = []
	for t in ["half", "quarter"]:
		worn.append(_heard(ac, S, _event(S, 0, "horde_worn", t))[0])
	ok(worn[1].gain_db > worn[0].gain_db + 2.0 and worn[1].pitch < worn[0].pitch, "worn down: the quarter is louder and lower than the half (%.1f over %.1f dB)" % [worn[1].gain_db, worn[0].gain_db])
	var ov: Array = []
	for t in ["cleared", "down", "time"]:
		ov.append(_heard(ac, S, _event(S, -1, "horde_over", t)).size())
	ok(ov == [2, 2, 1], "the end has its own sound for each of cleared, down and time")
	SimCore.dispose(S)


func _chase() -> void:
	print("--- the chase")
	var S := _match()
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var got: Array = []
	for text in ["start", "catch", "miss", "off", "owed"]:
		got.append(_heard(ac, S, _event(S, 0, "horde_chase", text, "last")))
	var n: Array = got.map(func(c): return c.size())
	ok(n == [1, 1, 0, 0, 0], "a chase rings once at its start and once as it catches, and nothing else: %s" % str(n))
	ok(n[0] == 1 and n[1] == 1 and got[0][0].sound == "horde.sweep" and got[1][0].sound == "horde.slam" and got[0][0].gain_db < got[1][0].gain_db, "the rush is the air sound, softer than the thump it arrives with")
	ac.horde.cfg["enabled"] = false
	ok(_heard(ac, S, _event(S, 0, "horde_chase", "start", "last")).is_empty() and _heard(ac, S, _event(S, 0, "horde_chase", "catch", "last")).is_empty(), "switched off, the chase is silent")


func _off() -> void:
	print("--- switched off")
	var S := _match()
	var ac := AudioCues.new(bank)
	ac.reset(41)
	ac.horde.cfg["enabled"] = false
	var n: int = 0
	for row in CONTRACT:
		for text in row[1]:
			n += _heard(ac, S, _event(S, 0, row[0], text, "")).size()
	ok(n == 0, "with the file's `enabled` false no horde cue makes any sound")
	SimCore.dispose(S)


# ---- hold to go (Encounter's w12-hold-to-go; target.hold): the take is a change of target (the knock above), the flight's start and stop are horde_hold cues

## The causes a flight can stop for, from the record (docs/director/runs/b16fc0a3e/w12-hold-to-go/park/README.md) and the starts' two sources.
const HOLD_STOPS: Array = ["letgo", "dodge", "guard", "arrived", "hit", "fell", "target", "blow", "press", "notfree", "taken", "down", "left", "onyou", "nobody"]
const HOLD_GOS: Array = ["target", "take"]


func _holds() -> void:
	print("--- hold to go")
	var cfg: Dictionary = bank.horde
	var S := _match()
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var loud: PackedStringArray = PackedStringArray()
	for cause in HOLD_STOPS:
		if not _heard(ac, S, _event(S, 0, "horde_hold", "stop", cause)).is_empty():
			loud.append(cause)
	ok(loud.is_empty(), "no flight's stop makes a sound of its own (%d causes): each already has the sound of what ended it %s" % [HOLD_STOPS.size(), ", ".join(loud)])
	var gos: Array = []
	for cause in HOLD_GOS:
		ac.reset(41)
		var g: Array = _heard(ac, S, _event(S, 0, "horde_hold", "go", cause))
		gos.append(g)
	var shape: bool = true
	for g in gos:
		shape = shape and g.size() == 1 and g[0].sound == "rush.whoosh" and g[0].cls == "horde.hold" and g[0].caption == "" and absf(g[0].x - S.fighters[0].x) < 0.01
	ok(shape, "a flight's start (kept target or taken) is one low whoosh at the flier, with no caption")
	var lt: Dictionary = _loud("impact.light")
	var w: Dictionary = _loud("rush.whoosh")
	var layer: Dictionary = cfg.cues.horde_hold.go.layers[0]
	var under: float = lt.peak - (w.peak + float(layer.gain_db))
	print("     the start's whoosh: peak %.1f dB under a landed light blow, %.0f ms long" % [under, w.secs * 1000.0])
	ok(under >= 6.0 and int(cfg.cues.horde_hold.go.priority) < 52 and int(cfg.cues.horde_hold.go.priority) < int(cfg.cues.horde_target["point/had"].priority), "it is well under a landed blow (%.1f dB) and ranks below the knock and the hits" % under)
	ac.reset(41)
	var both: Array = []
	both.append_array(_heard(ac, S, _event(S, 0, "horde_target", "hold", String(S.fighters[1].keys) + "|0|0")))
	both.append_array(_heard(ac, S, _event(S, 0, "horde_hold", "go", "take")))
	ok(both.size() == 2 and both[0].sound == "horde.target" and both[1].sound == "rush.whoosh", "a take is the knock, then the whoosh on the same tick; a start at the kept target is the whoosh alone")
	SimCore.dispose(S)


# ---- the felling blow (Pile-On's tougher pack): a light that fells must read as a finish over the lights before it, and never outweigh a launch

const KIND_NAMES: Array = ["fodder", "bruiser", "speedster"]


## The brawl's hit of a strength, as it plays (data/brawl_cues.json), then the horde's fall cues for `how`, if any, all on one tick.
func _blow(ac: AudioCues, S: SimState, strength: String, how: String, kind: String) -> Array:
	var h: Dictionary = AudioBank.load_json("res://audio/data/brawl_cues.json").hit[strength]
	var out: Array = [ac.make_cue(String(h.sound), S.fighters[0].x, S.fighters[0].y, float(h.gain_db), 1.0, int(h.priority), "Sfx", String(h.cls), int(h.cap), "", S)]
	if how != "":
		ac.reset(41)
		out.append_array(_heard(ac, S, _event(S, 2, "horde_fall", how, kind)))
	return out


## What those cues add up to: peak, the average level of the first 250 ms, the ear's centroid (tone_check's weighting) and the audible length.
func _sum(cs: Array) -> Dictionary:
	var rate: int = 32000
	var mix := PackedFloat32Array()
	mix.resize(rate * 2)
	for c in cs:
		var src: PackedFloat32Array = bank.buffer(c.sound, 0)
		var step: float = float(bank.rate_of(c.sound)) * c.pitch / float(rate)
		var g: float = AudioDsp.db_to_lin(c.gain_db)
		var i: int = 0
		var q: float = 0.0
		while i < mix.size() and q < float(src.size() - 1):
			mix[i] += lerpf(src[int(q)], src[int(q) + 1], q - floorf(q)) * g
			q += step
			i += 1
	var tc = load("res://audio/tools/tone_check.gd")
	var n: int = 8192
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(n)
	im.resize(n)
	for i in range(n):
		re[i] = mix[i] * (1.0 if i < n / 2 else 0.5 - 0.5 * cos(TAU * float(i) / float(n - 1)))
	tc.fft(re, im)
	var tot: float = 0.0
	var wsum: float = 0.0
	for k in range(1, n >> 1):
		var f: float = float(k) * float(rate) / float(n)
		var pw: float = (re[k] * re[k] + im[k] * im[k]) * float(tc.heard(f))
		tot += pw
		wsum += pw * f
	var ss: float = 0.0
	var m: int = int(0.25 * rate)
	for i in range(m):
		ss += mix[i] * mix[i]
	var pk: float = AudioDsp.peak(mix)
	var last: int = 0
	for i in range(mix.size()):
		if absf(mix[i]) > pk * 0.03:
			last = i
	return {"peak": linear_to_db(maxf(pk, 1e-9)), "rms": 10.0 * log(maxf(ss / float(m), 1e-18)) / log(10.0), "cen": wsum / maxf(tot, 1e-18), "ms": 1000.0 * float(last) / float(rate)}


func _finish() -> void:
	print("--- the felling blow")
	var S := _match()
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var cfg: Dictionary = bank.horde
	var r: Dictionary = cfg.cues.horde_fall.dropped
	var one: bool = r.layers.size() == 1 and String(r.layers[0].sound) == "horde.fell" and String(r.cls) == "horde.fall" and int(r.cap) == 3
	ok(one and int(r.priority) <= int(cfg.cues.horde_fall.launched.priority) and int(r.priority) <= 52, "a felled body is one voice (horde.fell), in the falls' own class and cap of 3, its rank %d at or under a launch's %d" % [int(r.priority), int(cfg.cues.horde_fall.launched.priority)])
	var light: Dictionary = _sum(_blow(ac, S, "light", "", ""))
	print("     %-26s peak %6.1f dB, first 250 ms %6.1f dB, heard centroid %4.0f Hz, audible %4.0f ms" % ["a light that fells nothing", light.peak, light.rms, light.cen, light.ms])
	for kind in KIND_NAMES:
		var fell: Dictionary = _sum(_blow(ac, S, "light", "dropped", kind))
		var sent: Dictionary = _sum(_blow(ac, S, "medium", "sent", kind))
		var launch: Dictionary = _sum(_blow(ac, S, "heavy", "launched", kind))
		for row in [["fells a " + kind, fell], ["medium sends a " + kind, sent], ["heavy launches a " + kind, launch]]:
			print("     %-26s peak %6.1f dB, first 250 ms %6.1f dB, heard centroid %4.0f Hz, audible %4.0f ms" % [row[0], row[1].peak, row[1].rms, row[1].cen, row[1].ms])
		ok(fell.rms >= light.rms + 3.0 and fell.cen <= light.cen * 0.85 and fell.ms >= light.ms * 1.3, "%-9s the felling light is clearly the finish: %+.1f dB over the plain light, lower (%.0f Hz under %.0f) and longer (%.0f ms over %.0f)" % [kind, fell.rms - light.rms, fell.cen, light.cen, fell.ms, light.ms])
		ok(fell.peak <= launch.peak - 1.0 and fell.rms <= launch.rms - 2.0, "%-9s and under a heavy's launch of it: peak %.1f dB under, first 250 ms %.1f dB under" % [kind, launch.peak - fell.peak, launch.rms - fell.rms])
	SimCore.dispose(S)


# ---- a blow from the rear third (rulings-2026-12-13 section 5; data/fight/horde.json play.rear): rare, warned every time. Its warning
# (data/horde_cues.json `rear`) plays only with that switch on; with it off the old */behind sound is exactly as it was.

## Both warnings are pinned here whatever the build says, and the switch is put back.
func _rear_third() -> void:
	print("--- a blow from the rear third")
	DirHorde.rearOn()      # the data is read
	var play: Dictionary = DirHorde._c().play
	if not play.has("rear") or not bank.horde.has("rear"):
		ok(false, "data/fight/horde.json has play.rear and horde_cues.json has `rear`")
		return
	var was = play.rear.get("enabled", false)
	var R: Dictionary = bank.horde.rear
	var picked: String = String(R.pick)
	var old: Dictionary = bank.horde.cues.horde_wind["*/behind"]
	var S := _match({"horde": true, "assists": [[], []]}, true)      # one player: the second seat is the computer's hand, parked
	var T := _match({"horde": true, "assists": [[], []]}, false)     # two
	var b: int = SimHorde.seats
	var k1: String = String(S.fighters[0].keys)
	var k2: String = String(S.fighters[1].keys)
	var ac := AudioCues.new(bank)
	ok(not AudioHorde.both_seats(S) and AudioHorde.both_seats(T), "one player is one seat in play, two are two")

	play.rear["enabled"] = false
	var same: bool = true
	for M in [S, T]:
		for keys in [k1, k2]:
			ac.reset(41)
			var got: Array = _heard(ac, M, _event(M, b, "horde_wind", keys, "behind"))
			same = same and got.size() == old.layers.size()
			for i in range(mini(got.size(), old.layers.size())):
				var c = got[i]
				same = same and c.sound == String(old.layers[i].sound) and absf(c.gain_db - float(old.layers[i].gain_db)) < 1.6 and absf(c.pitch / float(old.layers[i].pitch) - 1.0) < 0.07 \
					and c.bus == "Sfx" and c.cls == String(old.cls) and c.cap == int(old.cap) and c.priority == int(old.priority) and c.duck.is_empty() and c.group == "" and c.far.is_empty()
	ok(same, "with play.rear off a wind-up from behind sounds as before: */behind's layers on Sfx, no dip, no group, one player or two")

	play.rear["enabled"] = true
	for pick in ["knocks", "layers"]:
		R["pick"] = pick
		ac.horde.cfg.rear["pick"] = pick      # the mapper keeps its own copy of the data
		var O: Dictionary = R.options[pick]
		var whole: bool = true
		var shape: String = ""
		for row in [[S, k1, 1.0, float(O.dip_db)], [T, k1, float(R.seat_pitch[k1]), float(O.dip_db_two)], [T, k2, float(R.seat_pitch[k2]), float(O.dip_db_two)]]:
			ac.reset(41)
			var got: Array = _heard(ac, row[0], _event(row[0], b, "horde_wind", row[1], "behind"))
			var good: bool = got.size() == O.layers.size()
			for i in range(mini(got.size(), O.layers.size())):
				var c = got[i]
				good = good and c.sound == String(O.layers[i].sound) and absf(c.pitch / (float(O.layers[i].pitch) * float(row[2])) - 1.0) < 0.07 and c.bus == "Alert" and c.cls == "horde.behind" \
					and c.priority == int(R.priority) and c.caption == String(R.caption) and c.duck.size() == R.dip_buses.size() and c.group == "horde.behind.%s.%d" % [row[1], i] and not c.far.is_empty()
				for d in c.duck:
					good = good and absf(float(d.db) - float(row[3])) < 0.01 and int(d.ms) == int(O.dip_ms) and String(d.bus) != "Alert"
			if not good:
				whole = false
				shape += " [%s: %d cue(s)]" % [row[1], got.size()]
		ok(whole, "%s: one warning for one warned swing, on Alert, captioned, the rest dipped %.0f dB alone and %.0f with two for %d ms%s" % [pick, float(O.dip_db), float(O.dip_db_two), int(O.dip_ms), shape])
		ok(float(R.seat_pitch[k2]) / float(R.seat_pitch[k1]) >= 1.25 and float(O.dip_ms) + 80.0 < 500.0, "%s: the second player's is %.2f times the first's pitch, and the dip has lifted before the blow (30 ticks)" % [pick, float(R.seat_pitch[k2]) / float(R.seat_pitch[k1])])
		_rear_voices(S, T, pick)
	R["pick"] = picked
	ac.horde.cfg.rear["pick"] = picked

	ac.reset(41)
	var front: Array = _heard(ac, S, _event(S, b, "horde_wind", k1, ""))
	ok(front.size() == 1 and front[0].bus == "Sfx" and front[0].duck.is_empty(), "a wind-up from the front is the plain one, with the rear rule on")

	# the recipe: two knocks, 0.13 s apart
	var buf: PackedFloat32Array = bank.buffer("horde.behind", 0)
	var rate: int = bank.rate_of("horde.behind")
	var lv: Array = []
	for span in [[0.0, 0.05], [0.095, 0.128], [0.13, 0.18]]:
		var sum: float = 0.0
		var n: int = 0
		for i in range(int(span[0] * rate), mini(int(span[1] * rate), buf.size())):
			sum += buf[i] * buf[i]
			n += 1
		lv.append(10.0 * log(maxf(sum / float(maxi(n, 1)), 1e-12)) / log(10.0))
	ok(lv[0] - lv[1] >= 8.0 and lv[2] - lv[1] >= 8.0 and absf(lv[0] - lv[2]) < 2.0 and buf.size() > int(0.2 * rate) and buf.size() < int(0.45 * rate), "horde.behind is two knocks: %.1f dB, a gap at %.1f, %.1f again (%.2f s)" % [lv[0], lv[1], lv[2], float(buf.size()) / rate])
	ok(bank.extra_ids().has("horde.behind"), "and the warm-up renders it before it is needed")
	_rear_match(true)
	_rear_match(false)
	play.rear["enabled"] = was
	SimCore.dispose(S)
	SimCore.dispose(T)


## On real voices: every layer of the warning takes one, though the pool is full of a fight; both players' warnings sound at once; the dip
## holds the other buses and not the warning's; it sounds from across the planet.
func _rear_voices(S: SimState, T: SimState, pick: String) -> void:
	var vo := AudioVoices.new(bank)
	root.add_child(vo)
	var ac := AudioCues.new(bank)
	ac.reset(41)
	ac.horde.cfg.rear["pick"] = pick
	var x: float = S.fighters[0].x
	for i in range(int(vo.mix.voices)):
		vo.play(ac.make_cue("impact.heavy", x, S.fighters[0].y, -6.0, 1.0, 60, "Sfx", "", 0, "", S), x, 1.0)
	var b: int = SimHorde.seats
	var want: int = bank.horde.rear.options[pick].layers.size()
	var played: int = 0
	for row in [[T, String(T.fighters[0].keys)], [T, String(T.fighters[1].keys)]]:
		for c in _heard(ac, row[0], _event(row[0], b, "horde_wind", row[1], "behind")):
			if vo.play(c, x, 1.0):
				played += 1
	var voices: Dictionary = {}
	for i in range(vo._pool.size()):
		if vo._meta[i].cls == "horde.behind" and vo._pool[i].playing:
			voices[vo._meta[i].group] = true
	var dip: float = float(bank.horde.rear.options[pick].dip_db_two)
	var held: bool = absf(vo.duck_db("Sfx") - dip) < 0.5 and absf(vo.duck_db("Music") - dip) < 0.5 and vo.duck_db("Alert") == 0.0
	ok(played == 2 * want and voices.size() == 2 * want and held, "%s on real voices, all %d taken by a fight: both players' warnings sound at once (%d of %d voices), the rest held %.0f dB" % [pick, int(vo.mix.voices), voices.size(), 2 * want, vo.duck_db("Sfx")])
	var again: Array = _heard(ac, T, _event(T, b, "horde_wind", String(T.fighters[0].keys), "behind"))
	for c in again:
		vo.play(c, x + 4800.0, 1.0)
	var count: int = 0
	for i in range(vo._pool.size()):
		if vo._meta[i].cls == "horde.behind" and vo._pool[i].playing:
			count += 1
	ok(count == 2 * want and again.size() == want, "%s: the same player's next one replaces their own and not the other's, and is played from half the planet away" % pick)
	for p in vo._pool:
		p.stop()
	vo.queue_free()


## A real Pile-On with the rule on: each warned swing the sim sends is one warning, whole, and no other wind-up is one.
func _rear_match(alone: bool) -> void:
	var sim: int = 0
	var heard: int = 0
	var other: int = 0
	var ticks: int = 0
	var by: Dictionary = {}
	for sd in [41, 42]:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": alone}, {"v2": [true, true], "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "horde": true, "assists": [[], []]})
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		var ins: Array = []
		for i in range(S.fighters.size()):
			ins.append(null)
		for t in range(3600):
			SimCore.step(S, ins)
			ticks += 1
			var warned: int = 0
			for e in S.out.fx:
				if String(e.type) == "cue" and String(e.kind) == "horde_wind" and String(e.source) == "behind":
					warned += 1
					by[String(e.text)] = int(by.get(String(e.text), 0)) + 1
			sim += warned
			var made: int = 0
			for c in ac.consume(S, S.out.fx):
				if c.cls == "horde.behind":
					made += 1
					if c.bus != "Alert":
						other += 1
			heard += made / maxi(ac.horde.cfg.rear.options[String(ac.horde.cfg.rear.pick)].layers.size(), 1)
			S.out.fx.clear()      # the host's part: each tick's events are read once
			if SimCore.ended(S):
				break
		SimCore.dispose(S)
	ok(sim >= 2 and heard == sim and other == 0, "real matches, %s: %d warned swings, %d warnings (%.1f a minute over %.1f min%s)" % ["one player" if alone else "two", sim, heard, float(sim) * 3600.0 / float(maxi(ticks, 1)), float(ticks) / 3600.0, "" if alone else ", by seat %s" % str(by)])


# ---- a bruiser's guard (GD rulings-2026-12-20 section 1; data/fight/horde.json toughByWave): the blow that meets it sounds blocked, and lower.

func _guard() -> void:
	print("--- a bruiser's guard")
	var S := _match({"horde": true, "assists": [[], []]}, true)
	var v: int = SimHorde.seats
	var ac := AudioCues.new(bank)
	var whole: bool = true
	var shape: String = ""
	for kind in ["light", "medium"]:
		ac.reset(41)
		var block: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "guard", 40.0 if kind == "medium" else 6.0)])
		for first in [true, false]:
			ac.reset(41)
			var cue: SimState.FxEvent = _one(S, v, "horde_guard", "front", "bruiser")
			var hit: SimState.FxEvent = _dmg(S, 0, v, kind, 40.0 if kind == "medium" else 6.0)
			var got: Array = _hits(ac, S, 100, [cue, hit] if first else [hit, cue])
			var good: bool = got.size() == 1 and got[0].sound == "impact.guard" and got[0].cls == "hit.guard" and got[0].caption == "[blocked]"
			if not good:
				whole = false
				shape += " [%s, cue %s: %s]" % [kind, "first" if first else "after", "-" if got.is_empty() else got[0].sound]
		if block.size() != 1:
			whole = false
	ok(whole, "a blow that meets a bruiser's guard is one blocked sound, in the blocked hit's voices, the cue before or after its damage%s" % shape)
	ac.reset(41)
	var plain: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "guard")])
	ac.reset(41)
	var shut: Array = _hits(ac, S, 100, [_one(S, v, "horde_guard", "front", "bruiser"), _dmg(S, 0, v, "light")])
	ok(plain.size() == 1 and shut.size() == 1 and shut[0].pitch < plain[0].pitch * 0.9, "and lower than a fight's blocked light (x%.2f of its pitch)" % (shut[0].pitch / plain[0].pitch if shut.size() == 1 and plain.size() == 1 else 0.0))
	ac.reset(41)
	var other: Array = _hits(ac, S, 100, [_one(S, v + 1, "horde_guard", "front", "bruiser"), _dmg(S, 0, v, "light")])
	ac.reset(41)
	var twice: Array = _hits(ac, S, 100, [_one(S, v, "horde_guard", "front", "bruiser"), _dmg(S, 0, v, "light"), _dmg(S, 0, v, "light")])
	ac.reset(41)
	var heavy: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "heavy", 80.0)])
	ac.reset(41)
	var alone: Array = _heard(ac, S, [_one(S, v, "horde_guard", "front", "bruiser")])
	ok(other.size() == 1 and other[0].sound != "impact.guard" and twice.size() == 2 and twice[0].sound == "impact.guard" and twice[1].sound != "impact.guard" and heavy.size() == 1 and heavy[0].sound != "impact.guard" and alone.is_empty(), "another body's guard changes nothing, one guard blocks one hit, a heavy sounds as itself, and the cue alone is silent")
	SimCore.dispose(S)


## A real Pile-On with both slice A switches on in memory (and the guard from wave 1, so it is met): each guard the sim says is one blocked sound.
func _guard_real() -> void:
	DirHorde.rearOn()      # the data is read
	var c: Dictionary = DirHorde._c()
	if not c.has("toughByWave") or not c.has("knock"):
		print("skip  this build has no knock or toughByWave block; the staged rows stand on their own")
		return
	print("--- a real horde match, the knock and the guard")
	var was: Array = [c.knock.enabled, c.toughByWave.enabled, c.toughByWave.guard.fromWave]
	c.knock["enabled"] = true
	c.toughByWave["enabled"] = true
	c.toughByWave.guard["fromWave"] = 1
	var said: int = 0
	var blocked: int = 0
	var knocks: int = 0
	var unknown: Dictionary = {}
	for sd in [41, 42, 43]:
		var S := _match({"horde": true, "assists": [[], []]}, true)
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		S.game.seed = sd
		for t in range(12000):      # bruisers come with the second wave, later with the juggle on
			var i := SimIntent.new()
			i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
			i.light = t % 8 == 0
			SimCore.step(S, [i, null, null, null, null])
			var guards: int = 0
			var landed: Dictionary = {}
			for e in S.out.fx:
				if String(e.type) == "cue" and String(e.kind) == "horde_guard":
					guards += 1
				elif String(e.type) == "cue" and String(e.kind) == "horde_knock":
					knocks += 1
				elif String(e.type) == "damage" and String(e.kind) in ["light", "medium", "guard"]:
					landed[int(e.victim)] = true   # (a guarded blow's damage is kind "guard", as a fight's blocked hit is)
				if String(e.type) == "cue" and String(e.kind).begins_with("horde_") and not bank.horde.cues.has(String(e.kind)):
					unknown[String(e.kind)] = true
			# a guard met by a bolt has no hit sound of the brawl's to change: count the guards that met a blow
			var met: int = 0
			for e in S.out.fx:
				if String(e.type) == "cue" and String(e.kind) == "horde_guard" and landed.has(int(e.actor)):
					met += 1
			said += met
			for q in ac.consume(S, S.out.fx):
				if String(q.cls) == "hit.guard" and q.sound == "impact.guard":
					blocked += 1
			S.out.fx.clear()
			S.out.feed.clear()
			if SimCore.ended(S) or said >= 20 * (sd - 40):      # twenty a match is enough
				break
		SimCore.dispose(S)
	ok(said > 0 and blocked >= said and unknown.is_empty(), "three matches of lights: %d knocks said, %d guards met by a blow, %d blocked sounds, every horde cue in the data %s" % [knocks, said, blocked, ", ".join(unknown.keys())])
	c.knock["enabled"] = was[0]
	c.toughByWave["enabled"] = was[1]
	c.toughByWave.guard["fromWave"] = was[2]


# ---- the juggle (GD rulings-2026-12-20 section 2; data/fight/horde.json juggle): the break, the climbing catches, the landings and the slam.

const JUGGLE_IDS: Array = ["horde.break", "horde.slam"]


func _pack(cs: Array) -> Array:
	return cs.filter(func(c): return String(c.sound).begins_with("horde."))


func _juggle(horde: bool) -> void:
	print("--- the juggle")
	var extra: Array = bank.extra_ids()
	for id in JUGGLE_IDS:
		var good: bool = bank.has_sound(id)
		var peak: float = -99.0
		var secs: float = 0.0
		if good:
			for v in range(bank.variants(id)):
				var buf: PackedFloat32Array = bank.buffer(id, v)
				peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
				secs = float(buf.size()) / float(bank.rate_of(id))
		var want: float = float(bank._recipe(id).get("peak_db", 0.0))
		ok(good and absf(peak - want) < 0.3 and secs > 0.1 and secs <= 1.0 and extra.has(id) == horde, "%-12s renders: %.2f s, peak %.1f dB, warmed %s" % [id, secs, peak, "in this build" if extra.has(id) else "not"])
	var S := _match({"horde": true, "assists": [[], []]}, true)
	var v: int = SimHorde.seats
	var ac := AudioCues.new(bank)
	var J: Dictionary = ac.horde.cfg.juggle

	# the climb: the same run of blows with and without the catches' numbers, from the same seed, so only the climb differs.
	# The catches come 12 ticks apart (as a juggle's do), the plain lights far enough apart that no flurry rule touches them.
	ac.reset(41)
	var plain: Array = []
	for n in range(1, 10):
		plain.append_array(_hits(ac, S, 1000 * n, [_dmg(S, 0, v, "light", 6.0)]))
	ac.reset(41)
	var run: Array = []
	for n in range(1, 10):
		run.append_array(_hits(ac, S, 100 + 12 * n, [_dmg(S, 0, v, "light", 6.0), _one(S, v, "horde_juggle", str(n), "light/along")]))
	var good: bool = plain.size() == 9 and run.size() == 9
	var line: PackedStringArray = []
	for n in range(1, 10):
		if not good:
			break
		var k: int = mini(n, int(J.most))
		var st: float = 12.0 * log(run[n - 1].pitch / plain[n - 1].pitch) / log(2.0)
		var db: float = run[n - 1].gain_db - plain[n - 1].gain_db
		line.append("%d: +%.1f st %+.1f dB" % [n, st, db])
		if absf(st - float(J.semitones) * k) > 0.01 or absf(db - float(J.db) * k) > 0.01:
			good = false
	ok(good, "each catch is the fight's own hit a step higher and louder, stopping at %d; the flurry's rattle does not stack on it (%s)" % [int(J.most), ", ".join(line)])
	ac.reset(41)
	var lone: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "light", 6.0)])
	ac.reset(41)
	var other: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "light", 6.0), _one(S, v + 1, "horde_juggle", "6", "light/along")])
	ac.reset(41)
	var twice: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "light", 6.0), _one(S, v, "horde_juggle", "6", "light/along"), _dmg(S, 0, v, "light", 6.0)])
	ac.reset(41)
	var alone: Array = _heard(ac, S, [_one(S, v, "horde_juggle", "3", "light/along")])
	ok(lone.size() == 1 and other.size() == 1 and absf(other[0].pitch - lone[0].pitch) < 0.001 and twice.size() == 2 and twice[0].pitch > lone[0].pitch * 1.1 and twice[1].pitch < lone[0].pitch * 1.1 and alone.is_empty(), "another body's catch changes nothing, one catch raises one hit, and the cue alone is silent")

	# the sounds of the rest
	ac.reset(41)
	var br: Dictionary = {}
	for kind in ["fodder", "bruiser"]:
		br[kind] = _heard(ac, S, _event(S, v, "horde_break", "light", kind))
	ok(br.fodder.size() == 1 and br.bruiser.size() == 1 and br.fodder[0].sound == "horde.break" and br.bruiser[0].pitch < br.fodder[0].pitch - 0.1, "a break is one short crunch, lower for a bruiser")
	var big: Array = _heard(ac, S, _event(S, v, "horde_slam", "", "B"))
	var low: Array = _heard(ac, S, _event(S, v, "horde_slam", "", "down"))
	ok(big.size() == 1 and low.size() == 1 and big[0].sound == "horde.slam" and low[0].gain_db < big[0].gain_db and int(big[0].priority) < int(ac.horde.cfg.rear.priority), "a slam's landing is the deep hit, a little smaller for a down strike's, ranked under the rear warning (%d under %d)" % [int(big[0].priority), int(ac.horde.cfg.rear.priority)])
	var bounce: Array = _heard(ac, S, _event(S, v, "juggle_land", "1", "bounce"))
	var lie: Array = _heard(ac, S, _event(S, v, "juggle_land", "2", "lie"))
	ok(bounce.size() == 1 and lie.size() == 1 and bounce[0].sound == "horde.fell" and lie[0].sound == "horde.fell" and bounce[0].gain_db < lie[0].gain_db - 3.0, "the first bounce is a quiet thud, the landing that lies is the full one (%.1f and %.1f dB)" % [bounce[0].gain_db, lie[0].gain_db] if bounce.size() == 1 and lie.size() == 1 else "the landings make their thuds")
	var reb: int = 0
	for src in ["face", "slope", "stop"]:
		reb += _heard(ac, S, _event(S, v, "juggle_rebound", "1", src)).size()
	ok(reb == 3, "a bounce off a wall or a slope is heard (nothing else sounds it)")
	var mute: int = 0
	for row in [["juggle_send", "1", ""], ["juggle_slam", "KAI", ""], ["juggle_land", "3", "slam"], ["horde_bounce", "land", "fodder"], ["horde_bounce", "light", "fodder"], ["horde_fall", "down", "fodder"]]:
		mute += _heard(ac, S, _event(S, v, row[0], row[1], row[2])).size()
	ok(mute == 0, "the send, the drive down, the body put down and the rest of a slam's landing add nothing")
	ac.reset(41)
	var landing: Array = _pack(ac.consume(S, [_one(S, v, "juggle_land", "3", "slam"), _one(S, v, "horde_slam", "", "B"), _one(S, v, "horde_fall", "down", "fodder")]))
	ok(landing.size() == 1 and landing[0].sound == "horde.slam", "a slam's landing tick is one sound of the pack's, not three")
	# a slam's own crater must not bury it: the body is heard first, the crash comes after and quieter
	var body = S.fighters[v]
	var dirt := SimState.FxEvent.new()
	dirt.type = "crater"
	dirt.x = body.x
	dirt.y = body.y
	dirt.energy = 30.0
	var live := SimState.FxEvent.new()
	live.type = "tick"
	live.frozen = false
	var frozen := SimState.FxEvent.new()
	frozen.type = "tick"
	frozen.frozen = true
	var sized := func(cs: Array, id: String): return cs.filter(func(c): return c.sound == id)
	ac.reset(41)
	var free: Array = sized.call(ac.consume(S, [dirt]), "impact.crater")
	ac.reset(41)
	var now: Array = ac.consume(S, [dirt, _one(S, v, "horde_slam", "", "B"), live])
	var hit_at_once: bool = sized.call(now, "horde.slam").size() == 1 and sized.call(now, "impact.crater").is_empty()
	for i in range(3):
		hit_at_once = hit_at_once and sized.call(ac.consume(S, [frozen]), "impact.crater").is_empty()
	var after: int = 0
	var crash: Array = []
	for i in range(1, 31):
		var got: Array = sized.call(ac.consume(S, [live]), "impact.crater")
		if not got.is_empty():
			after = i
			crash.append_array(got)
	dirt.x = SimWrap.wrap(body.x + 2000.0)
	ac.reset(41)
	var far: Array = sized.call(ac.consume(S, [dirt, _one(S, v, "horde_slam", "", "B")]), "impact.crater")
	ok(free.size() == 1 and hit_at_once and crash.size() == 1 and after == int(J.crater_ticks) and absf((crash[0].gain_db - free[0].gain_db) - float(J.crater_db)) < 0.01 and far.size() == 1 and absf(far[0].gain_db - free[0].gain_db) < 0.01, "a slam's hit sounds at once, its crater %d live ticks later (not while frozen), %+.0f dB; another crater is as it was" % [after, float(J.get("crater_db", 0.0))])
	# the finish that goes where it's aimed (section 2a): the deep hit at the blow, by the way, and the body's own thud where it stops
	var ways: Dictionary = {}
	for row in [["up", "B"], ["upAway", "stick"], ["into", "B"], ["across", "B"], ["downAway", "stick"], ["past", "stick"], ["cap", "cap"]]:
		ac.reset(41)
		ways[row[0]] = _heard(ac, S, _event(S, v, "horde_finish", "up" if row[0] == "cap" else row[0], row[1]))
	var one: bool = ways.values().all(func(a): return a.size() == 1 and a[0].sound == "horde.slam" and a[0].cls == "horde.finish")
	ok(one and ways.across[0].pitch < ways.into[0].pitch and ways.into[0].pitch < ways.upAway[0].pitch and ways.upAway[0].pitch < ways.up[0].pitch and ways.up[0].pitch < ways.downAway[0].pitch and ways.up[0].pitch < ways.past[0].pitch and ways.past[0].pitch < ways.downAway[0].pitch and ways.cap[0].gain_db < ways.up[0].gain_db - 1.5 and int(ways.up[0].priority) < int(ac.horde.cfg.rear.priority), "an aimed finish is the slam's deep hit at the blow, six ways (past: back over the striker, a little higher than up), lowest along the ground, smaller past the cap")
	var ground: float = WorldTerrain.groundY(S, body.x)
	var finish := func(air: bool) -> void:
		ac.reset(41)
		body.out = false
		body.y = ground + (900.0 if air else 0.0)
		body.state = "launched" if air else "down"
		ac.consume(S, [_one(S, v, "horde_finish", "up", "B"), live])
	var down := func() -> Array:
		body.out = true      # counting it moves it away, as the sim does
		body.y = ground + 30000.0
		return ac.consume(S, [_one(S, v, "horde_fall", "down", "fodder"), live]).filter(func(c): return c.cls == "horde.stop")
	finish.call(false)
	var lay: Array = down.call()
	var again: Array = down.call()
	finish.call(true)
	var flying: Array = down.call()
	finish.call(false)
	ac.consume(S, [_one(S, v, "horde_arrive", "fodder"), live])
	var fresh: Array = down.call()
	ok(lay.size() == 1 and lay[0].sound == "horde.fell" and again.is_empty() and flying.is_empty() and fresh.is_empty(), "a finished body thuds once where it stops; not one still in the air, not the next body in its place (%d, %d, %d, %d)" % [lay.size(), again.size(), flying.size(), fresh.size()])
	finish.call(false)
	dirt.x = body.x
	var late: Array = []
	var early: bool = not sized.call(ac.consume(S, [dirt, live]), "impact.crater").is_empty()
	for i in range(1, 31):
		if not sized.call(ac.consume(S, [live]), "impact.crater").is_empty():
			late.append(i)
	ok(not early and late == [int(J.crater_ticks)], "an aimed finish's crater waits behind the body, as a slam's does (%s)" % str(late))
	# a body counted down as it lands is off the field on that tick: its landing must not cry out in the player's own voice
	var near = S.fighters[0]
	var cried: Array = [0, 0]
	for gone in [0, 1]:
		ac.reset(41)
		for n in range(12):
			S.T += 5.0
			var hurt := _dmg(S, 0, v, "heavy", 20.0)
			near.x = hurt.x
			near.y = hurt.y
			near.out = false
			body.out = gone == 1
			if gone == 1:
				body.y += 30000.0
			cried[gone] += ac.consume(S, [hurt, live]).filter(func(c): return c.kind == "voice").size()
			if gone == 1:
				body.y -= 30000.0
	body.out = false
	ok(cried[0] > 0 and cried[1] == 0, "a body still on the field cries out when hurt, one that has left it does not, in its own voice or the player's (%d and %d of 12 hits)" % [cried[0], cried[1]])
	SimCore.dispose(S)


## A real Pile-On with the juggle on for the match (the setup's "juggle"): each break, slam and landing the sim says is one sound, and each
## catch a blow made is that blow's hit raised.
func _juggle_real() -> void:
	var probe := _match({"horde": true, "juggle": true, "assists": [[], []]}, true)
	var has: bool = probe.get("jugOn") == true
	SimCore.dispose(probe)
	if not has:
		print("skip  this build has no juggle; the staged rows stand on their own")
		return
	print("--- a real horde match, the juggle")
	var said: Dictionary = {"break": 0, "slam": 0, "finish": 0, "thud": 0, "catch": 0, "bounced": 0, "lay": 0, "rebound": 0}
	var made: Dictionary = {"break": 0, "slam": 0, "finish": 0, "thud": 0, "catch": 0}
	var unknown: Dictionary = {}
	var slam_peak: float = -99.0
	var by_way: Dictionary = {}     # the aimed finishes the sim said, by way
	var ruleless: Dictionary = {}   # and those of them with no sound to make
	for sd in [41, 42, 43, 44]:
		var S := _match({"horde": true, "juggle": true, "assists": [[], []]}, true)
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		S.game.seed = sd
		for t in range(3600):
			var i := SimIntent.new()
			i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
			i.light = t % 9 == 0 and t % 63 != 0
			i.heavy = t % 63 == 0
			SimCore.step(S, [i, null, null, null, null])
			var struck: Dictionary = {}
			var caught: Array = []
			var slam_now: bool = false
			for e in S.out.fx:
				if String(e.type) == "damage" and String(e.kind) in ["light", "medium", "heavy"]:
					struck[int(e.victim)] = true
				if String(e.type) != "cue":
					continue
				var k: String = String(e.kind)
				if (k.begins_with("horde_") or k.begins_with("juggle_")) and not bank.horde.cues.has(k):
					unknown[k] = true
				match k:
					"horde_break":
						said["break"] += 1
					"horde_slam":
						said.slam += 1
						slam_now = true
					"horde_finish":
						said.finish += 1   # (section 2a, its switch on: these pads' plain B is sent another way, so a slam may never come)
						by_way[String(e.text)] = int(by_way.get(String(e.text), 0)) + 1
						var fr: Dictionary = ac.horde.rule_for(k, String(e.text), String(e.source))
						if fr.is_empty() or fr.has("silent"):
							ruleless[String(e.text)] = int(ruleless.get(String(e.text), 0)) + 1
					"horde_juggle":
						caught.append(int(e.actor))
					"juggle_land":
						if String(e.source) == "bounce":
							said.bounced += 1
							said.thud += 1
						elif String(e.source) == "lie":
							said.lay += 1
							said.thud += 1
					"juggle_rebound":
						said.rebound += 1
						said.thud += 1
					"horde_fall":
						if String(e.text) == "dropped":
							said.thud += 1
			var out: Array = ac.consume(S, S.out.fx)
			for c in out:
				match String(c.sound):
					"horde.break":
						made["break"] += 1
					"horde.slam":
						if String(c.cls) == "horde.finish":
							made.finish += 1
						else:
							made.slam += 1
					"horde.fell":
						if String(c.cls) != "horde.stop":      # (an aimed finish's body, the staged rows')
							made.thud += 1
			for body in caught:
				if struck.has(body):
					said["catch"] += 1
					if not ac.horde._catches.has(body):
						made["catch"] += 1
			if slam_now:
				slam_peak = maxf(slam_peak, float(_loudest(out.filter(func(c): return String(c.bus) == "Sfx")).peak))
			S.out.fx.clear()
			S.out.feed.clear()
			if SimCore.ended(S):
				break
		SimCore.dispose(S)
	print("     breaks %d, catches by a blow %d, slams %d, bounces %d, landings that lie %d, rebounds %d; the loudest slam tick peaks %.1f dB before the limiter" % [said["break"], said["catch"], said.slam, said.bounced, said.lay, said.rebound, slam_peak])
	ok(said["break"] > 0 and said["catch"] > 0 and said.slam + said.finish > 0 and said.lay > 0 and unknown.is_empty(), "four matches reach a break, a catch, a slam or an aimed finish, and a landing, and every pack cue is in the data %s" % ", ".join(unknown.keys()))
	ok(made["break"] == said["break"] and made.slam == said.slam and made.finish == said.finish and made.thud == said.thud and made["catch"] == said["catch"], "each is one sound: %d of %d breaks, %d of %d slams, %d of %d aimed finishes, %d of %d thuds, %d of %d catches raised (finishes by way %s; with no sound %s)" % [made["break"], said["break"], made.slam, said.slam, made.finish, said.finish, made.thud, said.thud, made["catch"], said["catch"], str(by_way), str(ruleless)])


# ---- charged strikes (GD rulings-2026-12-20 section 5; data/fight/horde.json charge): the hum, the level tick, the full tick, the spoil and the heavier blow.

func _live() -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = "tick"
	e.frozen = false
	return e


func _stage_cue(S: SimState, actor: int, stage: int, count: int, capped: bool = false) -> SimState.FxEvent:
	var e: SimState.FxEvent = _one(S, actor, "stick_stage", str(stage), "capped" if capped else "")
	e.k = float(stage)
	e.n = count
	return e


func _charge_cue(S: SimState, text: String, source: String = "") -> SimState.FxEvent:
	return _one(S, 0, "horde_charge", text, source)


## What one tick's events make, and the sounds that wait, over `after` live ticks: [tick, cue].
func _charge_run(ac: AudioCues, S: SimState, events: Array, after: int = 20) -> Array:
	var out: Array = []
	for c in ac.consume(S, events):
		if String(c.sound).begins_with("charge.") or c.sound == "grip.refuse" or c.sound == "horde.spoil" or String(c.stop_group).begins_with("hcharge."):
			out.append([0, c])
	for i in range(1, after + 1):
		for c in ac.consume(S, [_live()]):
			if c.sound == "horde.spoil":
				out.append([i, c])
	return out


func _named(run: Array) -> String:
	var names: PackedStringArray = []
	for r in run:
		names.append("stop" if r[1].sound == "" else String(r[1].sound))
	return " ".join(names)


func _charge(horde: bool) -> void:
	print("--- charged strikes")
	var C: Dictionary = bank.horde.charge
	var R: Dictionary = bank.horde.cues.horde_charge.spoiled
	var peak: float = -99.0
	var secs: float = 0.0
	for v in range(bank.variants("horde.spoil")):
		var buf: PackedFloat32Array = bank.buffer("horde.spoil", v)
		peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
		secs = float(buf.size()) / float(bank.rate_of("horde.spoil"))
	ok(absf(peak - float(bank._recipe("horde.spoil").peak_db)) < 0.3 and secs > 0.1 and secs <= 0.5 and bank.extra_ids().has("horde.spoil") == horde, "horde.spoil renders: %.2f s, peak %.1f dB, warmed %s" % [secs, peak, "in this build" if bank.extra_ids().has("horde.spoil") else "not"])
	var whole: bool = bank.has_sound(String(R.layers[0].sound))
	for k in ["hum", "tick", "full", "capped"]:
		whole = whole and bank.has_sound(String(C[k].sound))
	ok(whole and int(R.priority) < int(bank.horde.rear.priority) and int(C.full.priority) < int(bank.horde.rear.priority), "every charge sound is in the bank, and the full tick (%d) and the spoil (%d) rank under the rear warning (%d)" % [int(C.full.priority), int(R.priority), int(bank.horde.rear.priority)])
	var S := _match({"horde": true, "assists": [[], []]}, true)
	var v0: int = SimHorde.seats
	var ac := AudioCues.new(bank)
	var coop_was = ac.coop.cfg.get("enabled", false)

	# a tap: start and release a tick apart, and its blow
	ac.reset(41)
	var press: Array = _charge_run(ac, S, [_charge_cue(S, "start", "B")], 0)
	press.append_array(_charge_run(ac, S, [_charge_cue(S, "release", "0")], 0))
	ac.reset(41)
	var bare: Array = _hits(ac, S, 100, [_dmg(S, 0, v0, "heavy", 80.0)])
	ac.reset(41)
	ac.consume(S, [_charge_cue(S, "start", "B")])
	ac.consume(S, [_charge_cue(S, "release", "0")])
	var tapped: Array = _hits(ac, S, 100, [_dmg(S, 0, v0, "heavy", 80.0)])
	ok(press.is_empty() and bare.size() == 1 and tapped.size() == 1 and absf(tapped[0].gain_db - bare[0].gain_db) < 0.001 and absf(tapped[0].pitch - bare[0].pitch) < 0.001, "a tap makes no sound of its own, and its blow is the fight's heavy as it was")

	# a hold to the top of three stages
	ac.coop.cfg["enabled"] = false
	ac.reset(41)
	var hold: Array = []
	_charge_run(ac, S, [_charge_cue(S, "start", "B")], 0)
	for k in [1, 2, 3]:
		hold.append(_charge_run(ac, S, [_stage_cue(S, 0, k, 3)], 0))
	var more: Array = _charge_run(ac, S, [_stage_cue(S, 0, 4, 4)], 0)
	var let: Array = _charge_run(ac, S, [_charge_cue(S, "release", "3")], 0)
	ok(_named(hold[0]) == "charge.hum" and _named(hold[1]) == String(C.tick.sound) and _named(hold[2]) == String(C.full.sound) and hold[2][0][1].caption == "[charged]" and more.is_empty(), "a hold: the hum at level 1, a quiet tick at 2, the full tick at 3 and no more after (%s | %s | %s)" % [_named(hold[0]), _named(hold[1]), _named(hold[2])])
	ok(let.size() == 1 and let[0][1].stop_group == hold[0][0][1].group and int(let[0][1].fade_ms) == int(C.hum.stop_ms), "the release cuts the hum and adds no sound")
	ac.reset(41)
	_charge_run(ac, S, [_charge_cue(S, "start", "stick")], 0)
	var two: Array = _charge_run(ac, S, [_stage_cue(S, 0, 1, 2)], 0)
	two.append_array(_charge_run(ac, S, [_stage_cue(S, 0, 2, 2)], 0))
	ok(_named(two) == "charge.hum %s" % String(C.full.sound), "a fighter whose power allows two stages hears the full tick at 2 (%s)" % _named(two))
	ac.reset(41)
	_charge_run(ac, S, [_charge_cue(S, "start", "B")], 0)
	var broke: Array = _charge_run(ac, S, [_stage_cue(S, 0, 0, 3, true)], 0)
	ok(_named(broke) == String(C.capped.sound), "a stage the energy will not pay is the dull knock (%s)" % _named(broke))
	ac.reset(41)
	var stray: Array = _charge_run(ac, S, [_stage_cue(S, 0, 1, 3), _stage_cue(S, v0, 3, 3)], 0)
	ok(stray.is_empty(), "a stage with no hold in Pile-On adds nothing")
	ac.coop.cfg["enabled"] = true
	ac.reset(41)
	_charge_run(ac, S, [_charge_cue(S, "start", "B")], 0)
	var withco: Array = []
	for k in [1, 2, 3]:
		withco.append_array(ac.consume(S, [_stage_cue(S, 0, k, 3)]))
	var fulls: int = withco.filter(func(c): return c.sound == String(C.full.sound)).size()
	var quiet: int = withco.filter(func(c): return c.cls == "chargetick").size()
	ok(withco.filter(func(c): return c.sound == "charge.hum").size() == 1 and fulls == 0 and quiet == 0, "with the co-op set on, its stage ticks play and only the hum is added")
	ac.coop.cfg["enabled"] = coop_was
	ac.coop.cfg["enabled"] = false

	# spoiled
	ac.reset(41)
	_charge_run(ac, S, [_charge_cue(S, "start", "B")], 0)
	_charge_run(ac, S, [_stage_cue(S, 0, 1, 3)], 0)
	var lost: Array = _charge_run(ac, S, [_charge_cue(S, "spoiled")])
	ok(_named(lost) == "stop horde.spoil" and int(lost[1][0]) == int(C.spoil_ticks) and lost[1][1].caption == "[charge lost]", "spoiled: the hum is cut at once, and the fizzle comes %d live ticks later (%s)" % [int(lost[1][0]) if lost.size() == 2 else -1, _named(lost)])
	ac.reset(41)
	_charge_run(ac, S, [_charge_cue(S, "start", "stick")], 0)
	var early: Array = _charge_run(ac, S, [_charge_cue(S, "spoiled")])
	ok(_named(early) == "horde.spoil", "spoiled before the first stage: the fizzle alone, no hum to cut")

	# the charged blow
	var got: Dictionary = {}
	for level in [0, 1, 2, 3]:
		ac.reset(41)
		ac.consume(S, [_charge_cue(S, "start", "B")])
		ac.consume(S, [_charge_cue(S, "release", str(level))])
		got[level] = _hits(ac, S, 100, [_dmg(S, 0, v0, "heavy", 80.0), _dmg(S, 0, v0 + 1, "heavy", 80.0)])
	var good: bool = true
	var line: PackedStringArray = []
	for level in [0, 1, 2, 3]:
		var under: bool = C.heavier.get(str(level), {}).has("under")
		good = good and got[level].size() == (3 if under else 2)
		if under and good:
			good = got[level][1].sound == String(C.heavier[str(level)].under.sound) and got[level][1].pitch < got[level][0].pitch * 0.7
			got[level].remove_at(1)
		if not good:
			break
		var st: float = 12.0 * log(got[level][0].pitch / got[0][0].pitch) / log(2.0)
		var db: float = got[level][0].gain_db - got[0][0].gain_db
		line.append("%d: %+.1f dB %+.1f st" % [level, db, st])
		var H: Dictionary = C.heavier.get(str(level), {"db": 0.0, "pitch": 1.0})
		good = good and absf(db - float(H.db)) < 0.01 and absf(got[level][0].pitch / got[0][0].pitch - float(H.pitch)) < 0.001
		good = good and absf(got[level][1].gain_db - got[0][1].gain_db) < 0.01      # once a release: the next blow is plain
	ok(good, "a level 2 or 3 blow lands louder and lower, level 3 with a second low hit under it, once; a tap and level 1 are the fight's heavy (%s)" % ", ".join(line))
	if good:
		ac.reset(41)
		ac.consume(S, [_charge_cue(S, "start", "B")])
		ac.consume(S, [_charge_cue(S, "release", "3")])
		var whole3: Array = _hits(ac, S, 100, [_dmg(S, 0, v0, "heavy", 80.0)])
		var m0: Dictionary = _loudest([got[0][0]])
		var m3: Dictionary = _loudest(whole3)
		print("     before the limiter, a tap's heavy: peak %.1f dB, loudest 250 ms %.1f dB; level 3: peak %.1f dB, loudest 250 ms %.1f dB" % [m0.peak, m0.rms, m3.peak, m3.rms])
		ok(m3.rms >= m0.rms + 3.0, "measured, level 3 is %.1f dB louder than a tap over its loudest 250 ms" % [m3.rms - m0.rms])
	ac.reset(41)
	ac.consume(S, [_charge_cue(S, "release", "3")])
	var light: Array = _hits(ac, S, 100, [_dmg(S, 0, v0, "light", 6.0)])
	var rival: Array = _hits(ac, S, 100, [_dmg(S, 1, v0, "heavy", 80.0)])
	var later: Array = _hits(ac, S, 101 + int(C.hit_within), [_dmg(S, 0, v0, "heavy", 80.0)])
	ac.reset(41)
	ac.consume(S, [_charge_cue(S, "release", "3")])
	ac.consume(S, [_charge_cue(S, "start", "B")])
	var after_new: Array = _hits(ac, S, 100, [_dmg(S, 0, v0, "heavy", 80.0)])
	ok(light.size() == 1 and rival.size() == 1 and later.size() == 1 and after_new.size() == 1 and absf(later[0].gain_db - bare[0].gain_db) < 2.0 and after_new[0].pitch > bare[0].pitch * 0.93, "only the charger's heavy takes it: not a light, not another's, not one too late, not after a new press")
	ac.coop.cfg["enabled"] = coop_was
	SimCore.dispose(S)


## A real Pile-On with the charge on (forced for the match): B and the stick held for set times by one seat. Every hold the sim says ends in a release
## or a spoil; each one that reaches a stage has one hum, cut once; each spoil one fizzle.
func _charge_real() -> void:
	DirHorde.rearOn()      # the data is read
	if not DirHorde._c().has("charge"):
		print("skip  this build has no charge; the staged rows stand on their own")
		return
	print("--- a real horde match, charged strikes")
	DirHorde.setChargeForce(1)
	var said: Dictionary = {"start": 0, "release": 0, "spoiled": 0}
	var made: Dictionary = {"hum": 0, "stop": 0, "full": 0, "spoil": 0}
	var staged: int = 0
	var heavier: int = 0
	var charged_releases: int = 0
	var unknown: Dictionary = {}
	for sd in [41, 42, 43, 44]:
		var S := _match({"horde": true, "assists": [[], []]}, true)
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		ac.coop.cfg["enabled"] = false
		S.game.seed = sd
		var holding: bool = false
		var humming: bool = false
		for t in range(3600):
			var i := SimIntent.new()
			i.mode = 0
			i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
			var cycle: int = t / 90
			var at: int = t % 90
			var long: int = [1, 20, 34, 55][cycle % 4]
			if (cycle / 4) % 2 == 0:
				i.sig = at == 0
				i.sigHeld = at < long
			else:
				i.rsStart = at == 0
				i.rsHeld = at < long
				i.rsRelease = at == long
				i.rsDir = SimStrikeRead.RIGHT if (t / 90) % 2 == 0 else SimStrikeRead.LEFT
			S.fighters[0].power = 100.0
			S.fighters[0].ki = 100.0
			SimCore.step(S, [i, null, null, null, null])
			var waiting: bool = ac.horde._charged.has(0)
			var struck: bool = false
			for e in S.out.fx:
				if String(e.type) == "damage" and String(e.kind) == "heavy" and int(e.attacker) == 0:
					struck = true
			for e in S.out.fx:
				if String(e.type) != "cue":
					continue
				var k: String = String(e.kind)
				if k.begins_with("horde_") and not bank.horde.cues.has(k):
					unknown[k] = true
				if int(e.actor) != 0:
					continue
				if k == "horde_charge":
					said[String(e.text)] = int(said.get(String(e.text), 0)) + 1
					holding = String(e.text) == "start" or (holding and String(e.text) == "shrug")   # (a hit the charge outlasts: it's still held)
					if String(e.text) == "release" and bank.horde.charge.heavier.has(String(e.source)):
						charged_releases += 1
					if not (String(e.text) in ["start", "shrug"]):
						humming = false
				elif k == "stick_stage" and holding and int(float(e.k)) >= 1 and not humming:
					humming = true
					staged += 1
			for c in ac.consume(S, S.out.fx):
				if c.sound == "charge.hum" and String(c.group).begins_with("hcharge."):
					made.hum += 1
				elif String(c.stop_group).begins_with("hcharge."):
					made.stop += 1
				elif c.sound == "horde.spoil":
					made.spoil += 1
				elif c.sound == String(bank.horde.charge.full.sound):
					made.full += 1
			if waiting and struck and not ac.horde._charged.has(0):
				heavier += 1
			S.out.fx.clear()
			S.out.feed.clear()
			if SimCore.ended(S):
				break
		SimCore.dispose(S)
	DirHorde.setChargeForce(-1)
	print("     holds %d: released %d, spoiled %d, reached a stage %d; hums %d, cut %d, full ticks %d, fizzles %d; blows of level 2 or 3 heard heavier %d of %d releases" % [said.start, said.release, said.spoiled, staged, made.hum, made.stop, made.full, made.spoil, heavier, charged_releases])
	ok(said.start > 0 and said.release > 0 and staged > 0 and made.hum == staged and made.stop == made.hum and unknown.is_empty(), "every hold that reaches a stage has one hum, cut once (%d, %d, %d) %s" % [staged, made.hum, made.stop, ", ".join(unknown.keys())])
	ok(made.spoil == said.spoiled, "each spoiled hold is one fizzle (%d of %d)" % [made.spoil, said.spoiled])
	ok(made.full > 0 and heavier > 0, "holds reach the full tick (%d), and the charged blows that land are heavier (%d of %d releases; the rest were spoiled by a pack blow on the way)" % [made.full, heavier, charged_releases])


# ---- a beam through a crowd (GD rulings-2026-12-20 section 5; data/fight/horde.json beams): one rush a beam, a thud a body after, no hit or fall a body.

func _touch(S: SimState, shooter: int, body: int, stage: int = 1) -> Array:
	var hurt: SimState.FxEvent = _dmg(S, shooter, body, "beam", 60.0 * float(stage))
	var cue: SimState.FxEvent = _one(S, body, "beam_touch", "hit", str(stage))
	return [hurt, cue]


## One tick's events at `tick`: the pack's and the hits' cues (the grunt, the wind and the beam's own are not these rows').
func _tick_of(ac: AudioCues, S: SimState, tick: int, events: Array) -> Array:
	S.tick = tick
	var all: Array = ac.consume(S, events)
	for i in range(int(bank.horde.sweep.delay_ticks) + 1):      # the rush waits a few live ticks
		all.append_array(ac.consume(S, [_live()]))
	return all.filter(func(c): return String(c.sound).begins_with("horde.") or String(c.sound).begins_with("impact."))


func _sweep_rows(horde: bool) -> void:
	print("--- a beam through a crowd")
	var W: Dictionary = bank.horde.sweep
	var peak: float = -99.0
	var secs: float = 0.0
	for v in range(bank.variants("horde.sweep")):
		var buf: PackedFloat32Array = bank.buffer("horde.sweep", v)
		peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
		secs = float(buf.size()) / float(bank.rate_of("horde.sweep"))
	ok(absf(peak - float(bank._recipe("horde.sweep").peak_db)) < 0.3 and secs > 0.3 and secs <= 0.8 and bank.extra_ids().has("horde.sweep") == horde, "horde.sweep renders: %.2f s, peak %.1f dB, warmed %s" % [secs, peak, "in this build" if bank.extra_ids().has("horde.sweep") else "not"])
	var SW := _match({"horde": true, "assists": [[], []]}, true)
	var waiter := AudioCues.new(bank)
	waiter.reset(41)
	var at_once: Array = waiter.consume(SW, _touch(SW, 0, SimHorde.seats)).filter(func(c): return c.sound == "horde.sweep")
	var waited: int = 0
	for i in range(1, 31):
		if waiter.consume(SW, [_live()]).any(func(c): return c.sound == "horde.sweep"):
			waited = i
			break
	ok(at_once.is_empty() and waited == int(W.delay_ticks), "the rush comes %d live ticks after the first body, behind the beam's own blast" % waited)
	SimCore.dispose(SW)
	ok(int(W.rush.priority) < int(bank.horde.rear.priority) and int(W.each.priority) < int(W.rush.priority), "the rush (%d) ranks under the rear warning (%d) and over its own thuds (%d)" % [int(W.rush.priority), int(bank.horde.rear.priority), int(W.each.priority)])
	var S := _match({"horde": true, "assists": [[], []]}, true)
	var v0: int = SimHorde.seats
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var one: Array = _tick_of(ac, S, 100, _touch(S, 0, v0))
	ok(one.size() == 1 and one[0].sound == "horde.sweep" and one[0].cls == "horde.sweep" and one[0].caption == "", "the first body of a beam is one rush, no hit sound and no caption (%s)" % _cue_names(one))
	var next: Array = _tick_of(ac, S, 109, _touch(S, 0, v0 + 1))
	var third: Array = _tick_of(ac, S, 141, _touch(S, 0, v0 + 2))
	ok(next.size() == 1 and next[0].sound == String(W.each.sound) and next[0].cls == "horde.swept" and third.size() == 1 and third[0].sound == String(W.each.sound), "each body after it, within %d ticks of the last, is a small thud and no new rush (%s | %s)" % [int(W.window_ticks), _cue_names(next), _cue_names(third)])
	var again: Array = _tick_of(ac, S, 141 + int(W.window_ticks) + 1, _touch(S, 0, v0))
	var fire: Array = _tick_of(ac, S, 141 + int(W.window_ticks) + 2, [_one(S, 0, "beam_fire", "space", "1")])
	var fresh: Array = _tick_of(ac, S, 141 + int(W.window_ticks) + 3, _touch(S, 0, v0))
	ok(_cue_names(again) == "horde.sweep" and fire.all(func(c): return not String(c.sound).begins_with("horde.")) and _cue_names(fresh) == "horde.sweep", "a later touch, or a new beam, rushes again (%s | %s)" % [_cue_names(again), _cue_names(fresh)])
	var levels: Array = []
	for n in [1, 2, 4, 6]:
		ac.reset(41)
		var ev: Array = []
		for k in range(n):
			ev.append_array(_touch(S, 0, v0 + k % (S.fighters.size() - v0)))      # (the mapper counts touches; a match opens with few places)
		var got: Array = _tick_of(ac, S, 100, ev)
		levels.append(got[0].gain_db if got.size() == 1 else -99.0)
	ok(absf(levels[1] - levels[0] - float(W.more_db)) < 0.01 and absf(levels[2] - levels[0] - 3.0 * float(W.more_db)) < 0.01 and absf(levels[3] - levels[2]) < 0.01, "bodies on one tick are one rush, louder with them and stopping at %d more (1, 2, 4, 6 bodies: %.1f, %.1f, %.1f, %.1f dB)" % [int(W.more_most), levels[0], levels[1], levels[2], levels[3]])
	var st: Array = []
	for stage in [1, 3, 6]:
		ac.reset(41)
		st.append(_tick_of(ac, S, 100, _touch(S, 0, v0, stage))[0].gain_db)
	ac.reset(41)
	var rush: Array = _tick_of(ac, S, 100, _touch(S, 0, v0))
	var H: Dictionary = AudioBank.load_json("res://audio/data/brawl_cues.json").hit.heavy
	var mr: Dictionary = _loudest(rush)
	var mh: Dictionary = _loudest([_flat(ac, String(H.sound), float(H.gain_db), 1.0)])
	print("     before the limiter: the rush peaks %.1f dB, loudest 250 ms %.1f dB; a heavy hit %.1f and %.1f dB" % [mr.peak, mr.rms, mh.peak, mh.rms])
	ok(mr.rms >= mh.rms - 3.0 and mr.peak <= mh.peak + 1.0, "one rush carries about as much as one heavy hit: %+.1f dB over its loudest 250 ms, its peak %+.1f dB" % [mr.rms - mh.rms, mr.peak - mh.peak])
	ok(st[1] > st[0] and st[2] > st[1] and absf(st[2] - st[0] - float(W.stage_db) * float(int(W.stage_most) - 1)) < 0.01, "a higher stage rushes louder (%.1f, %.1f, %.1f dB at stages 1, 3, 6)" % [st[0], st[1], st[2]])
	ac.reset(41)
	var felled: Array = _touch(S, 0, v0, 3)
	felled.append(_one(S, v0, "horde_fall", "launched", "fodder"))
	var fall: Array = _tick_of(ac, S, 100, felled)
	var land: Array = _tick_of(ac, S, 130, [_one(S, v0, "horde_fall", "sent", "fodder")])
	ac.reset(41)
	var plain: Array = _tick_of(ac, S, 100, [_one(S, v0, "horde_fall", "launched", "fodder")])
	ok(_cue_names(fall) == "horde.sweep" and land.is_empty() and plain.size() >= 1, "a body the beam fells adds no fall or landing sound of its own (another fall keeps its %s)" % _cue_names(plain))
	ac.reset(41)
	var broke: Array = _touch(S, 0, v0)
	broke.append(_one(S, v0, "horde_break", "light", "fodder"))
	var crunch: Array = _tick_of(ac, S, 100, broke)
	ok(_cue_names(crunch) == "horde.break horde.sweep", "a body the beam breaks still cracks, and the rush follows it (%s)" % _cue_names(crunch))
	ac.reset(41)
	var duel: Array = _tick_of(ac, S, 100, _touch(S, 0, 1))
	ac.reset(41)
	ac.horde.cfg["enabled"] = false
	var off: Array = _tick_of(ac, S, 100, _touch(S, 0, v0))
	ac.horde.cfg["enabled"] = true
	ok(duel.size() == 1 and String(duel[0].sound).begins_with("impact.") and off.size() == 1 and String(off[0].sound).begins_with("impact."), "a fighter in a beam, and a horde with its sounds off, keep the fight's hit (%s, %s)" % [_cue_names(duel), _cue_names(off)])
	SimCore.dispose(S)


func _cue_names(cs: Array) -> String:
	var n: PackedStringArray = []
	for c in cs:
		n.append(String(c.sound))
	return " ".join(n)


## Real Pile-On matches with beams forced on, a beam every four seconds: each beam that touches the pack is one rush, each further body a thud, and no
## pack body makes a hit sound of its own from a beam.
func _sweep_real() -> void:
	DirHorde.rearOn()      # the data is read
	if not DirHorde._c().has("beams"):
		print("skip  this build has no beams in Pile-On; the staged rows stand on their own")
		return
	print("--- a real horde match, beams")
	DirBeamMove.setForce(1)
	DirBeamAim.setForce(1)
	DirBeamSpace.setForce(1)
	DirHorde.setBeamsForce(1)
	var said: Dictionary = {"beams": 0, "touches": 0, "first": 0, "later": 0}
	var made: Dictionary = {"rush": 0, "thud": 0}
	var unhandled: int = 0
	for juggle in [false, true]:
		for sd in [41, 42, 43, 44]:
			var S := _match({"horde": true, "juggle": juggle, "assists": [[], []]}, true)
			var ac := AudioCues.new(bank)
			ac.reset(sd)
			S.game.seed = sd
			var last: int = -999999
			for t in range(3600):
				var i := SimIntent.new()
				i.mode = 0
				i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
				if t > 300 and t % 240 == 0:
					S.fighters[0].ki = 100.0
					DirBeamSpace.fire(S, S.fighters[0], 1 + (t / 240) % 3)
				SimCore.step(S, [i, null, null, null, null])
				var here: Array = []
				for e in S.out.fx:
					if String(e.type) == "cue" and String(e.kind) == "beam_fire" and int(e.actor) == 0:
						said.beams += 1
						last = -999999
					elif String(e.type) == "cue" and String(e.kind) == "beam_touch" and S.fighters[int(e.actor)].hd != null and S.fighters[int(e.actor)].hd.kind != 0:
						here.append(int(e.actor))
					elif String(e.type) == "damage" and String(e.kind) == "beam" and S.fighters[int(e.victim)].hd != null and S.fighters[int(e.victim)].hd.kind != 0 and not ac.horde.swept_damage(S, e):
						unhandled += 1
				if not here.is_empty():
					said.touches += here.size()
					if S.tick - last <= int(bank.horde.sweep.window_ticks):
						said.later += here.size()
					else:
						said.first += 1      # the others of that tick are in the rush's level
					last = S.tick
				for c in ac.consume(S, S.out.fx):
					if c.sound == "horde.sweep":
						made.rush += 1
					elif c.cls == "horde.swept":
						made.thud += 1
				S.out.fx.clear()
				S.out.feed.clear()
				if SimCore.ended(S):
					break
			SimCore.dispose(S)
	DirHorde.setBeamsForce(-1)
	DirBeamSpace.setForce(-1)
	DirBeamAim.setForce(-1)
	DirBeamMove.setForce(-1)
	print("     beams %d, bodies touched %d: rushes %d, thuds %d" % [said.beams, said.touches, made.rush, made.thud])
	ok(said.touches > 0 and unhandled == 0 and made.rush == said.first and made.thud == said.later, "each beam's first bodies are one rush (%d of %d), each body after is one thud (%d of %d)" % [made.rush, said.first, made.thud, said.later])


# ---- the partner inset (GD rulings-2026-12-20 section 8; Camera's strip calls AudioCues.partner_inset once as it opens): two low cues, never over a tell.

## What the cue is on `tick`, then over the `after` live ticks that follow (the cues that waited): [tick offset, cue].
func _inset_run(ac: AudioCues, S: SimState, kind: String, slot: int, tick: int, after: int = 40) -> Array:
	S.tick = tick
	var run: Array = []
	ac.partner_inset(S, kind, slot)
	for i in range(0, after + 1):
		S.tick = tick + i
		for c in ac.consume(S, [_live()]):
			if String(c.cls).begins_with("inset."):
				run.append([i, c])
	return run


func _inset(horde: bool) -> void:
	print("--- the partner inset")
	var I: Dictionary = bank.horde.inset
	var rows: Dictionary = {}
	for id in ["inset.stakes", "inset.awesome"]:
		var peak: float = -99.0
		var secs: float = 0.0
		for v in range(bank.variants(id)):
			var buf: PackedFloat32Array = bank.buffer(id, v)
			peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
			secs = float(buf.size()) / float(bank.rate_of(id))
		rows[id] = secs
		ok(absf(peak - float(bank._recipe(id).peak_db)) < 0.3 and secs >= 0.3 and secs <= 0.8 and bank.extra_ids().has(id) == horde, "%-14s renders: %.2f s, peak %.1f dB, warmed %s" % [id, secs, peak, "in this build" if bank.extra_ids().has(id) else "not"])
	var S := _match({"horde": true, "assists": [[], []]}, true)
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var st: Array = _inset_run(ac, S, "stakes", 1, 1000)
	var aw: Array = _inset_run(ac, S, "awesome", 1, 1000)
	ok(st.size() == 1 and aw.size() == 1 and st[0][1].sound == "inset.stakes" and aw[0][1].sound == "inset.awesome" and st[0][1].ambient and aw[0][1].ambient and st[0][1].caption == "" and aw[0][1].caption == "" and int(st[0][1].cap) == 1 and int(aw[0][1].cap) == 1 and st[0][1].group == "inset.1" and aw[0][1].group == "inset.1", "each kind is one cue, at once, in the middle, with no caption text of its own (UI's line is by its class), one voice, and the group inset.<partner slot> that UI names the partner by")
	ok(int(I.stakes.priority) < 60 and int(I.awesome.priority) < 60 and int(I.stakes.priority) < int(I.tell_rank), "ranked under a heavy hit (60) and every tell (%d)" % int(I.tell_rank))
	var bogus: int = _inset_run(ac, S, "bogus", 1, 1500, 2).size() + _inset_run(ac, S, "stakes", -1, 1500, 2).size() + _inset_run(ac, S, "stakes", 99, 1500, 2).size()
	ok(bogus == 0, "an unknown kind or partner makes no sound")
	ac.reset(41)
	var seat0: Array = _inset_run(ac, S, "stakes", 0, 1600, 1)
	ok(seat0.size() == 1 and seat0[0][1].group == "inset.0", "the group follows the partner's slot (inset.0 for slot 0)")
	# the floor: the same kind again soon is nothing, another kind is not held, after the floor it sounds
	ac.reset(41)
	var first: Array = _inset_run(ac, S, "stakes", 1, 2000, 1)
	var soon: Array = _inset_run(ac, S, "stakes", 1, 2000 + int(I.floor_ticks) - 1, 1)
	var other: Array = _inset_run(ac, S, "awesome", 1, 2000 + int(I.floor_ticks) - 1, 1)
	var later: Array = _inset_run(ac, S, "stakes", 1, 2000 + int(I.floor_ticks), 1)
	ok(first.size() == 1 and soon.is_empty() and other.size() == 1 and later.size() == 1, "the same kind again within %d ticks makes none, another kind is not held, and it sounds again after" % int(I.floor_ticks))
	# a tell: the cue waits until tell_ticks after it, never over it
	ac.reset(41)
	var tell: Array = ac.consume(S, [_one(S, 0, "horde_wave", "1", "3")])      # a horn (rank 72)
	var wave_rank: int = 0
	for c in tell:
		wave_rank = maxi(wave_rank, int(c.priority))
	S.tick = 3000
	ac.last_tell = 3000
	var held: Array = _inset_run(ac, S, "stakes", 1, 3005, 40)
	ok(held.size() == 1 and int(held[0][0]) == int(I.tell_ticks) - 5, "a tell 5 ticks ago: the cue waits for it, %d live ticks, and plays right after it (%d ticks from the tell)" % [int(held[0][0]) if held.size() == 1 else -1, 5 + (int(held[0][0]) if held.size() == 1 else 0)])
	ac.last_tell = 3000
	var clear: Array = _inset_run(ac, S, "awesome", 1, 3000 + int(I.tell_ticks), 5)
	ok(clear.size() == 1 and int(clear[0][0]) == 0, "a tell %d ticks ago is over: the cue sounds at once" % int(I.tell_ticks))
	ok(wave_rank >= int(I.tell_rank), "the wave's horn is a tell (rank %d)" % wave_rank)
	# a tell that comes while it waits holds it again; a bed is no tell; a wait that never clears is dropped
	ac.reset(41)
	ac.last_tell = 5000
	S.tick = 5005
	var wait_a: Array = ac.partner_inset(S, "stakes", 1)
	S.tick = 5018
	ac.last_tell = 5018      # (a new tell)
	var got_a: Array = []
	for i in range(19, 120):
		S.tick = 5000 + i
		for c in ac.consume(S, [_live()]):
			if String(c.cls).begins_with("inset."):
				got_a.append(S.tick - 5018)
	ok(wait_a.is_empty() and got_a == [int(I.tell_ticks)], "a newer tell holds it again: it plays %s ticks after that one" % str(got_a))
	ac.reset(41)
	ac.last_tell = 6000
	S.tick = 6001
	ac.partner_inset(S, "awesome", 1)
	var dropped: bool = true
	for i in range(2, 200):
		S.tick = 6000 + i
		ac.last_tell = S.tick - 1      # a tell every tick
		if ac.consume(S, [_live()]).any(func(c): return String(c.cls).begins_with("inset.")):
			dropped = false
	ok(dropped, "if tells never stop it is dropped after %d ticks, not queued for ever" % int(I.wait_most))
	ac.reset(41)
	var bed := ac.make_cue("amb.wind", 0.0, 0.0, -10.0, 1.0, 95, "Ambience", "amb", 1, "", S)
	bed.loop = true
	var seen_tell: Array = [bed]
	S.tick = 7000
	ac.horde.note_tells(S, seen_tell)
	ok(ac.last_tell < 0, "a loop (the wind bed, rank 95) is no tell")
	ac.reset(41)
	var plain: Array = _inset_run(ac, S, "stakes", 1, 4000, 1)
	ok(plain.size() == 1 and int(plain[0][0]) == 0, "with no tell, on the tick it is asked")
	# the level: under the fight's heavy hit
	var H: Dictionary = AudioBank.load_json("res://audio/data/brawl_cues.json").hit.heavy
	var heavy: Dictionary = _loudest([_flat(ac, String(H.sound), float(H.gain_db), 1.0)])
	var lo: Dictionary = {}
	for kind in ["stakes", "awesome"]:
		lo[kind] = _loudest([_flat(ac, String(I[kind].sound), float(I[kind].gain_db), 1.0)])
	print("     before the limiter: a heavy hit peaks %.1f dB, loudest 250 ms %.1f dB; stakes %.1f and %.1f; awesome %.1f and %.1f" % [heavy.peak, heavy.rms, lo.stakes.peak, lo.stakes.rms, lo.awesome.peak, lo.awesome.rms])
	ok(lo.stakes.rms <= heavy.rms - 4.0 and lo.awesome.rms <= heavy.rms - 4.0 and lo.stakes.peak <= heavy.peak - 4.0 and lo.awesome.peak <= heavy.peak - 4.0, "both sit under a heavy hit: loudest 250 ms %.1f and %.1f dB under, peak %.1f and %.1f dB under" % [heavy.rms - lo.stakes.rms, heavy.rms - lo.awesome.rms, heavy.peak - lo.stakes.peak, heavy.peak - lo.awesome.peak])
	# low, and tellable apart: the heard centroid of each, and where their weight sits in time
	var cs: Dictionary = _sum([_flat(ac, "inset.stakes", float(I.stakes.gain_db), 1.0)])
	var ca: Dictionary = _sum([_flat(ac, "inset.awesome", float(I.awesome.gain_db), 1.0)])
	var rs: Dictionary = _tone_from("inset.stakes", 0.0)
	var ra: Dictionary = _tone_from("inset.awesome", 0.0)
	print("     heard centroid: stakes %.0f Hz, awesome %.0f Hz; over 2 kHz: stakes %.1f%%, awesome %.1f%%" % [cs.cen, ca.cen, rs.over * 100.0, ra.over * 100.0])
	ok(cs.cen <= 600.0 and ca.cen <= 600.0 and rs.over <= 0.05 and ra.over <= 0.05, "both are low: not tinny (no more than 5% of the heard energy over 2 kHz)")
	var ds: float = _late_vs_early("inset.stakes")
	var da: float = _late_vs_early("inset.awesome")
	ok(ds < 0.0 and da > 0.0, "stakes ends lower than it starts (%.0f Hz late against early), awesome ends higher (%+.0f Hz)" % [ds, da])
	SimCore.dispose(S)


## The change in the sound's pitch between its early and late part, by the zero-crossing rate over 60 ms windows near the loudest points: Hz late minus Hz early.
func _late_vs_early(id: String) -> float:
	var buf: PackedFloat32Array = bank.buffer(id, 0)
	var rate: int = bank.rate_of(id)
	var win: int = int(0.06 * float(rate))
	var best: Array = []
	var n: int = buf.size() - win
	var step: int = win / 2
	var levels: Array = []
	for i in range(0, n, step):
		var ss: float = 0.0
		var zc: int = 0
		for j in range(i, i + win):
			ss += buf[j] * buf[j]
			if j > i and (buf[j] >= 0.0) != (buf[j - 1] >= 0.0):
				zc += 1
		levels.append([ss, float(zc) / (2.0 * float(win) / float(rate))])
	var top: float = 0.0
	for l in levels:
		top = maxf(top, l[0])
	var loud: Array = levels.filter(func(l): return l[0] >= top * 0.1)
	if loud.size() < 4:
		return 0.0
	var half: int = loud.size() / 2
	var early: float = 0.0
	var late: float = 0.0
	for i in range(half):
		early += loud[i][1]
		late += loud[loud.size() - 1 - i][1]
	return (late - early) / float(half)


## A real two-seat Pile-On with an inset asked for every two seconds, stakes and awesome in turn, with the match's own tells: no cue plays within
## tell_ticks after a tell, one cue an inset (less the floor's), and the sim is the same with the sound asked or not.
func _inset_real() -> void:
	print("--- a real horde match, the partner inset")
	var I: Dictionary = bank.horde.inset
	var asked: int = 0
	var heard: int = 0
	var over: int = 0
	var tells: int = 0
	var same: bool = true
	for sd in [41, 42, 43]:
		var S := _match({"horde": true, "assists": [[], []]}, false)
		var Q: SimState = _match({"horde": true, "assists": [[], []]}, false)
		S.game.seed = sd
		Q.game.seed = sd
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		var last_tell: int = -999999
		for t in range(3600):
			var ins: Array = [_pad(t), _pad(t + 7), null, null, null]
			SimCore.step(S, ins)
			SimCore.step(Q, ins)
			var made: Array = []
			if t > 100 and t % 120 == 0:
				var kind: String = "stakes" if (t / 120) % 2 == 0 else "awesome"
				var got: Array = ac.partner_inset(S, kind, 1)
				asked += 1
				made.append_array(got)
			made.append_array(ac.consume(S, S.out.fx))
			for c in made:
				if int(c.priority) >= int(I.tell_rank) and not String(c.cls).begins_with("inset.") and String(c.sound) != "" and not c.loop and not c.update and not String(c.sound).begins_with("amb."):
					last_tell = S.tick
					tells += 1
			for c in made:
				if String(c.cls).begins_with("inset."):
					heard += 1
					if S.tick - last_tell < int(I.tell_ticks):
						over += 1
			S.out.fx.clear()
			S.out.feed.clear()
			Q.out.fx.clear()
			Q.out.feed.clear()
			if t % 600 == 0 and SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
				same = false
			if SimCore.ended(S):
				break
		SimCore.dispose(S)
		SimCore.dispose(Q)
	print("     %d insets asked, %d cues heard (the floor and a tell can move or drop some), %d tells met" % [asked, heard, tells])
	ok(asked > 0 and heard > 0 and over == 0, "no inset cue ever plays within %d ticks after a tell (%d played, %d over one)" % [int(I.tell_ticks), heard, over])
	ok(same, "the sim's state is the same with the inset's sound asked or not")


# ---- the roof send (World's, data/biomes/roof.json): a felled body down through a house. Its crash and the holed house's settling stand in for
# that house's plain hit and crack; a house brought down keeps the buildings' collapse. Staged as sim/world/tools/roof_send_check.gd stages it.

const ROOF_IDS: Array = ["horde.roof.crash", "horde.roof.settle"]
const ROOF_PLAY: Dictionary = {"planet": 7, "touch": 2, "planetGen": 3, "power": true, "intro": false}


func _roof_match() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, ROOF_PLAY)
	return S


func _roof_put(S: SimState, spot: Array) -> void:
	var D = S.fighters[1]
	var A = S.fighters[0]
	var face: float = 1.0 if SimWrap.sdx(spot[0], S.buildings[spot[2]].x) >= 0.0 else -1.0
	D.x = spot[0]
	D.y = spot[1]
	D.z = 0.0
	D.vx = 0.0
	D.vy = 0.0
	A.x = SimWrap.wrap(D.x - face * 150.0)
	A.y = D.y
	A.face = face


func _roof_plan(S: SimState, bi: int):
	var A = S.fighters[0]
	return WorldBrunt.aimDown(S, A, S.fighters[1], S.buildings[bi], SimPower.sendForce(S, A, 1800.0, "koFallback"), SimForms.launchMul(S, A))


## The first spot of the opening world with a planned roof send: [x, y, building index].
func _roof_spot(S: SimState) -> Array:
	for h in S.buildings:
		if not WorldBrunt.roofTarget(h) or absf(h.z) > 800.0:
			continue
		for dx in [-700.0, -500.0, -350.0, 350.0, 500.0, 700.0]:      # inside the box round the player (roof.json capAsideBh, 10 bh = 750), as World's roof_send_check stages it
			for up in [200.0, 450.0, 600.0]:
				var spot: Array = [SimWrap.wrap(h.x + dx), WorldStructures.baseY(S, h) + WorldStructures.curH(h) + up, h.idx]
				_roof_put(S, spot)
				if _roof_plan(S, h.idx) != null:
					return spot
	return []


## Two sends into the same house, the mapper reading every tick (read false: the sim stepped with nothing reading it). Each send: the cues
## (wind left out) as [tick, cue], the cues of the roof's own tick, and the tick of the roof (-1: never hit).
func _roof_sends(ac: AudioCues, spot: Array, read: bool = true) -> Dictionary:
	var S := _roof_match()
	ac.reset(41)
	var bi: int = int(spot[2])
	var sends: Array = []
	var base: int = 0
	for n in range(2):
		_roof_put(S, spot)
		var plan = _roof_plan(S, bi)
		if plan == null:
			break
		var rec: Dictionary = {"all": [], "roof": [], "at": -1, "stood": false}
		S.out.fx.clear()
		DirLaunch.doLaunch(S, S.fighters[0], S.fighters[1], plan, SimPower.sendForce(S, S.fighters[0], 1800.0, "koFallback"), false)
		for t in range(240):
			var entry: bool = false
			for e in S.out.fx:
				if String(e.type) == "building_hit" and int(e.b) == bi:
					entry = true
			if read:
				for c in ac.consume(S, S.out.fx):
					if c.sound != "amb.wind":
						rec.all.append([base + t, c])
						if entry:
							rec.roof.append(c)
			if entry:
				rec.at = base + t
				rec.stood = S.buildings[bi].alive
			S.out.fx.clear()
			SimCore.step(S, [null, null])
		sends.append(rec)
		base += 240
	var h: String = str(SimHash.stateHash(S).values())
	SimCore.dispose(S)
	return {"sends": sends, "hash": h}


func _names(cs: Array) -> Array:
	var out: Array = []
	for c in cs:
		out.append(c.sound)
	return out


func _of(cs: Array, prefix: String) -> Array:
	var out: Array = []
	for c in cs:
		if String(c.sound).begins_with(prefix):
			out.append(c)
	return out


## Peak and the loudest 250 ms of what those cues add up to, all started on one tick, over 3.5 s.
func _loudest(cs: Array) -> Dictionary:
	var rate: int = 32000
	var mix := PackedFloat32Array()
	mix.resize(int(rate * 3.5))
	for c in cs:
		var src: PackedFloat32Array = bank.buffer(c.sound, 0)
		var step: float = float(bank.rate_of(c.sound)) * c.pitch / float(rate)
		var g: float = AudioDsp.db_to_lin(c.gain_db)
		var i: int = 0
		var q: float = 0.0
		while i < mix.size() and q < float(src.size() - 1):
			mix[i] += lerpf(src[int(q)], src[int(q) + 1], q - floorf(q)) * g
			q += step
			i += 1
	var win: int = rate / 4
	var best: float = 0.0
	var ss: float = 0.0
	for i in range(mix.size()):
		ss += mix[i] * mix[i]
		if i >= win:
			ss -= mix[i - win] * mix[i - win]
		best = maxf(best, ss / float(win))
	return {"peak": linear_to_db(maxf(AudioDsp.peak(mix), 1e-9)), "rms": 10.0 * log(maxf(best, 1e-18)) / log(10.0)}


## The ear's centroid and the share over 2 kHz of a sound from `from` seconds in (tone_check reads only the first 64 ms, and the settling
## starts after the crash).
func _tone_from(id: String, from: float) -> Dictionary:
	var tc = load("res://audio/tools/tone_check.gd")
	var buf: PackedFloat32Array = bank.buffer(id, 0)
	var rate: int = bank.rate_of(id)
	var n: int = 16384
	var at: int = int(from * rate)
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(n)
	im.resize(n)
	for i in range(mini(n, buf.size() - at)):
		re[i] = buf[at + i]
	tc.fft(re, im)
	var tot: float = 0.0
	var wsum: float = 0.0
	var over: float = 0.0
	for k in range(1, n >> 1):
		var f: float = float(k) * float(rate) / float(n)
		var pw: float = (re[k] * re[k] + im[k] * im[k]) * float(tc.heard(f))
		tot += pw
		wsum += pw * f
		if f >= 2000.0:
			over += pw
	return {"cen": wsum / maxf(tot, 1e-18), "over": over / maxf(tot, 1e-18)}


## A rule or a recipe as the cue it makes, with no random spread, for the level rows.
func _flat(ac: AudioCues, sound: String, db: float, pitch: float):
	var c = ac.Cue.new()
	c.sound = sound
	c.gain_db = db
	c.pitch = pitch
	return c


func _roof() -> void:
	print("--- the roof send")
	var was: bool = WorldBrunt.roofOn()
	var R: Dictionary = bank.horde.cues.horde_roof
	var good: bool = true
	for id in ROOF_IDS:
		if not bank.has_sound(id):
			good = false
			continue
		var peak: float = -99.0
		var secs: float = 0.0
		for v in range(bank.variants(id)):
			var buf: PackedFloat32Array = bank.buffer(id, v)
			peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
			secs = float(buf.size()) / float(bank.rate_of(id))
		var want: float = float(bank._recipe(id).get("peak_db", 0.0))
		ok(absf(peak - want) < 0.3 and secs > 0.3 and secs <= 1.5, "%-17s renders: %.2f s, peak %.1f dB" % [id, secs, peak])
	ok(good, "both roof sounds are in the bank")
	var hit: Dictionary = bank.scene.buildings.hit
	var crack: Dictionary = bank.scene.buildings.crack
	ok(String(R.crash.cls) == String(hit.cls) and int(R.crash.cap) == int(hit.cap) and int(R.crash.priority) == int(hit.priority) and String(R.settle.cls) == String(crack.cls) and int(R.settle.cap) == int(crack.cap) and int(R.settle.priority) <= int(crack.priority),
		"they take the places of the voices they replace: the crash in the building hit's class, cap %d and rank %d, the settling in the crack's class and cap, rank %d at or under it" % [int(R.crash.cap), int(R.crash.priority), int(R.settle.priority)])

	# off, as on main
	WorldBrunt.setRoof(false)
	var extra: Array = bank.extra_ids()
	ok(not extra.has(ROOF_IDS[0]) and not extra.has(ROOF_IDS[1]), "World's switch off: the warm-up renders neither")
	var ac := AudioCues.new(bank)
	var S := _roof_match()
	WorldBrunt.setRoof(true)
	var spot: Array = _roof_spot(S)
	WorldBrunt.setRoof(false)
	if spot.is_empty():
		ok(false, "the opening world has a house with a planned roof send inside the box round the player (the roof rows stage their spot there)")
		SimCore.dispose(S)
		WorldBrunt.setRoof(was)
		return
	_roof_put(S, spot)
	S.fighters[1].splashed.append(WorldBrunt.MARK_ROOF)
	var e := SimState.FxEvent.new()
	e.type = "building_hit"
	e.actor = 1.0
	e.b = float(spot[2])
	e.x = S.buildings[spot[2]].x
	e.outcome = "punch"
	var out: Array = []
	ac.reset(41)
	ac.scene.consume(S, [e], out)
	ok(_names(_of(out, "horde.")).is_empty() and _names(_of(out, "build.")) == ["build.hit"], "World's switch off: even a marked body's hit on a house is the plain building hit")

	# on
	WorldBrunt.setRoof(true)
	extra = bank.extra_ids()
	ok(extra.has(ROOF_IDS[0]) and extra.has(ROOF_IDS[1]), "World's switch on: the warm-up renders both")
	out = []
	ac.reset(41)
	ac.scene.consume(S, [e], out)
	ok(_names(_of(out, "horde.")) == ["horde.roof.crash", "horde.roof.settle"] or _names(_of(out, "horde.")) == ["horde.roof.crash"], "switch on, the same hit: the roof crash, not the building hit (%s)" % str(_names(out)))
	S.fighters[1].splashed = PackedInt32Array()
	out = []
	ac.reset(41)
	S.tick += 100
	ac.scene.consume(S, [e], out)
	ok(_names(_of(out, "horde.")).is_empty() and _names(_of(out, "build.")) == ["build.hit"], "switch on, a body with no roof mark (any other launch): the plain building hit")
	SimCore.dispose(S)

	var run: Dictionary = _roof_sends(ac, spot)
	var quiet: Dictionary = _roof_sends(ac, spot, false)
	ok(run.sends.size() == 2 and int(run.sends[0].at) >= 0 and int(run.sends[1].at) >= 0 and bool(run.sends[0].stood) and not bool(run.sends[1].stood),
		"two staged sends into one house: the first leaves it standing, the second brings it down")
	ok(String(run.hash) == String(quiet.hash), "the sim ends in the same state with the sound read or not")
	if run.sends.size() < 2:
		WorldBrunt.setRoof(was)
		return
	var first: Array = run.sends[0].roof
	var second: Array = run.sends[1].roof
	var allSecond: Array = []
	for p in run.sends[1].all:
		allSecond.append(p[1])
	ok(_names(_of(first, "horde.roof.")) == ["horde.roof.crash", "horde.roof.settle"] and _of(first, "build.hit").is_empty() and _of(first, "build.crack").is_empty(),
		"the first send is the crash and the settling, in place of that house's hit and crack: %s" % str(_names(first)))
	ok(_names(_of(second, "horde.roof.")) == ["horde.roof.crash"] and _of(second, "build.hit").is_empty() and not _of(allSecond, "build.fall").is_empty(),
		"the second is the crash and the buildings' own collapse, no settling: %s" % str(_names(second)))

	# the same two sends as main sounds them (these rules taken out)
	var before := AudioCues.new(AudioBank.new())
	before.horde.cfg.cues.erase("horde_roof")
	var old: Dictionary = _roof_sends(before, spot)
	ok(_names(_of(old.sends[0].roof, "build.")) == ["build.hit", "build.crack"] and _of(old.sends[0].roof, "horde.roof.").is_empty() and old.sends[0].roof.size() == first.size() and old.sends[1].roof.size() >= second.size(),
		"as many voices as before (%d and %d on the roof's tick, %d and %d before)" % [first.size(), second.size(), old.sends[0].roof.size(), old.sends[1].roof.size()])

	# levels: never louder than a heavy's launch plus the building fall
	var fall: Dictionary = bank.scene.buildings.fall
	var crashC = _flat(ac, "horde.roof.crash", float(R.crash.layers[0].gain_db), 1.0)
	var settleC = _flat(ac, "horde.roof.settle", float(R.settle.layers[0].gain_db), 1.0)
	var fallC = _flat(ac, "build.fall", float(fall.gain_db), 1.0)
	var hitC = _flat(ac, "build.hit", float(hit.gain_db), 1.0)
	var crackC = _flat(ac, "build.crack", float(crack.gain_db), 1.0)
	var L: Dictionary = bank.horde.cues.horde_fall.launched
	var launchC = _flat(ac, String(L.layers[0].sound), float(L.layers[0].gain_db), float(L.layers[0].pitch))
	var heavy: Dictionary = AudioBank.load_json("res://audio/data/brawl_cues.json").hit.heavy
	var heavyC = _flat(ac, String(heavy.sound), float(heavy.gain_db), 1.0)
	var rows: Dictionary = {
		"the old hit and crack": _loudest([hitC, crackC]), "the crash alone": _loudest([crashC]), "first send: crash + settle": _loudest([crashC, settleC]),
		"second send: crash + fall": _loudest([crashC, fallC]), "the launch layer alone": _loudest([launchC]), "heavy launch": _loudest([heavyC, launchC]), "heavy launch + building fall": _loudest([heavyC, launchC, fallC]),
		"the settling alone": _loudest([settleC])}
	for k in rows:
		print("     %-30s peak %6.1f dB, loudest 250 ms %6.1f dB" % [k, rows[k].peak, rows[k].rms])
	var cap: Dictionary = rows["heavy launch + building fall"]
	for k in ["first send: crash + settle", "second send: crash + fall"]:
		ok(rows[k].peak <= cap.peak and rows[k].rms <= cap.rms, "%s is no louder than a heavy's launch plus the building fall: peak %.1f dB under, loudest 250 ms %.1f dB under" % [k, cap.peak - rows[k].peak, cap.rms - rows[k].rms])
	ok(rows["the crash alone"].peak <= rows["the launch layer alone"].peak and rows["the crash alone"].rms <= rows["the launch layer alone"].rms, "the crash alone is under even the pack's own layer of the launch that sent him")
	ok(rows["the settling alone"].rms <= rows["the crash alone"].rms - 6.0, "the settling sits well under the crash: %.1f dB" % [rows["the crash alone"].rms - rows["the settling alone"].rms])
	var newC: Dictionary = _sum([crashC])
	var oldC: Dictionary = _sum([hitC, crackC])
	print("     heard centroid: the crash %.0f Hz, the old hit and crack %.0f Hz" % [newC.cen, oldC.cen])
	ok(newC.cen <= oldC.cen and rows["the crash alone"].rms >= rows["the old hit and crack"].rms - 1.0, "the crash is no brighter and no thinner than what it replaces")

	var st: Dictionary = _tone_from("horde.roof.settle", 0.3)
	ok(st.cen <= 600.0 and st.over <= 0.05, "the settling is low too: heard centroid %.0f Hz, %.1f%% over 2 kHz" % [st.cen, st.over * 100.0])

	# listening pairs: each send as main sounds it and as it sounds here, from the heavy that sends him to the end of the fall, as a pack
	# body at a low tier would make it: the staged body's own voice and the neighbours its landing breaks (a pack landing breaks none, data/
	# biomes/packland.json) are left out, and the heavy's hit and launch layer, which a staged launch has no press for, are put in.
	for n in range(2):
		for pair in [["before", old], ["after", run]]:
			var rec: Dictionary = pair[1].sends[n]
			var line: Array = [[n * 240, heavyC], [n * 240, launchC]]
			for c in rec.all:
				var id: String = c[1].sound
				if id.begins_with("voice.") or (id.begins_with("build.") and int(c[0]) > int(rec.at) + 5):
					continue
				line.append(c)
			line.append([n * 240 + 230, ac.Cue.new()])
			_wav("roof-%s-send-%s" % ["first" if n == 0 else "second", pair[0]], line)
	WorldBrunt.setRoof(was)


# ---- the flurry's half (GB-020, Game Design's rulings 2026-12-11 section 7; behind horde.json blow.flurry): a light that counts half on a grunt says so on its cue,
# and its hit is made lighter: smaller and duller than the plain light, never louder than it, and no voice more than the plain light's one.

func _dmg(S: SimState, attacker: int, victim: int, kind: String, amount: float = 29.7) -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = "damage"
	e.attacker = float(attacker)
	e.victim = float(victim)
	e.kind = kind
	e.amount = amount
	e.region = "core"
	e.x = S.fighters[victim].x
	e.y = S.fighters[victim].y
	return e


func _half_cue(S: SimState, actor: int, victim: int) -> SimState.FxEvent:
	return _one(S, actor, "horde_blow", "half", String(S.fighters[victim].keys))


## The melee hit cues of a tick's events (a fresh mapper unless one is given).
func _hits(ac: AudioCues, S: SimState, tick: int, events: Array) -> Array:
	S.tick = tick
	return ac.consume(S, events).filter(func(c): return String(c.cls).begins_with("hit."))


func _half() -> void:
	print("--- the flurry's half")
	var S := _match({"horde": true, "assists": [[], []]}, true)
	var v: int = SimHorde.seats
	var ac := AudioCues.new(bank)
	var R: Dictionary = bank.horde.cues.horde_blow.get("half", {})
	var light: Dictionary = AudioBank.load_json("res://audio/data/brawl_cues.json").hit.light
	ok(R.has("layers") and R.layers.size() == 1 and String(R.layers[0].sound) == "horde.half" and bank.has_sound("horde.half") and String(R.cls) == String(light.cls) and int(R.cap) == int(light.cap) and float(R.layers[0].gain_db) <= 0.0 and float(R.layers[0].pitch) <= 1.0, "a half has a rule: one sound (horde.half, which the bank has), the plain light's class and cap, at or under its level and pitch")
	ok(not bank.horde.sounds.has("horde.half") or int(bank.horde.sounds["horde.half"].variants) >= 3, "and a few takes of it")
	var sounds_ok: bool = true
	var shape: String = ""
	for sd in [41, 42, 43]:
		ac.reset(sd)
		var whole: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "light")])
		ac.reset(sd)
		var half: Array = _hits(ac, S, 100, [_half_cue(S, 0, v), _dmg(S, 0, v, "light")])
		ac.reset(sd)
		var after: Array = _hits(ac, S, 100, [_dmg(S, 0, v, "light"), _half_cue(S, 0, v)])
		var good: bool = whole.size() == 1 and half.size() == 1 and after.size() == 1 and whole[0].sound == "impact.light" and half[0].sound == "horde.half" and after[0].sound == "horde.half" and half[0].cls == whole[0].cls and half[0].cap == whole[0].cap and half[0].priority == whole[0].priority
		if not good:
			sounds_ok = false
			shape = "seed %d: whole %d voice(s) %s, half %d %s, cue after %d" % [sd, whole.size(), whole[0].sound if whole.size() > 0 else "-", half.size(), half[0].sound if half.size() > 0 else "-", after.size()]
			continue
		var w: Dictionary = _sum(whole)
		var h: Dictionary = _sum(half)
		print("     seed %d  whole light: peak %6.1f dB, first 250 ms %6.1f dB, centroid %4.0f Hz, audible %3.0f ms | half: peak %6.1f dB, first 250 ms %6.1f dB, centroid %4.0f Hz, audible %3.0f ms" % [sd, w.peak, w.rms, w.cen, w.ms, h.peak, h.rms, h.cen, h.ms])
		ok(h.peak <= w.peak - 3.0 and h.rms <= w.rms - 3.0 and h.cen <= w.cen * 0.85 and h.ms <= w.ms, "seed %d: the half is smaller (%.1f dB under the plain light's peak, %.1f dB under its first 250 ms), duller (%.0f Hz under %.0f) and no longer (%.0f ms against %.0f)" % [sd, w.peak - h.peak, w.rms - h.rms, h.cen, w.cen, h.ms, w.ms])
	ok(sounds_ok, "a light with a half cue (before or after its damage in the tick) is one voice, horde.half, in the plain light's class, cap and rank; without one, the plain light%s" % ("" if sounds_ok else " (" + shape + ")"))
	# what is not a half
	ac.reset(41)
	var other_body: Array = _hits(ac, S, 100, [_half_cue(S, 0, v + 1), _dmg(S, 0, v, "light")])
	ac.reset(41)
	var other_seat: Array = _hits(ac, S, 100, [_half_cue(S, 1, v), _dmg(S, 0, v, "light")])
	ac.reset(41)
	var guarded: Array = _hits(ac, S, 100, [_half_cue(S, 0, v), _dmg(S, 0, v, "guard")])
	ac.reset(41)
	var medium: Array = _hits(ac, S, 100, [_half_cue(S, 0, v), _dmg(S, 0, v, "medium", 40.0)])
	ac.reset(41)
	var twice: Array = _hits(ac, S, 100, [_half_cue(S, 0, v), _dmg(S, 0, v, "light"), _dmg(S, 0, v, "light")])
	ac.reset(41)
	var nothing: Array = _hits(ac, S, 100, [_half_cue(S, 0, v)])
	ok(other_body.size() == 1 and other_body[0].sound == "impact.light" and other_seat.size() == 1 and other_seat[0].sound == "impact.light", "a half is for the seat's light on that body: a half for another body, or another seat's, leaves this light whole")
	ok(guarded.size() == 1 and guarded[0].sound == "impact.guard" and medium.size() == 1 and medium[0].sound == "impact.medium", "a guarded light and a medium keep their sounds")
	ok(twice.size() == 2 and twice.filter(func(c): return c.sound == "horde.half").size() == 1, "one half makes one hit lighter, not both lights it comes with")
	ok(nothing.is_empty(), "the half cue is not a sound of its own")
	var j: int = SimHorde.placeEnd()
	if S.fighters.size() > j:      # the flight on: a blow that breaks a body open moves it to a flight slot in the same tick
		ac.reset(41)
		var moved: Array = _hits(ac, S, 100, [_half_cue(S, 0, v), _event(S, j, "horde_carry", str(v))[0], _dmg(S, 0, j, "light")])
		ok(moved.filter(func(c): return c.sound == "horde.half").size() == 1, "a half on a blow that moves its body to a flight slot is still heard as a half")
	# a run: the brawl's flurry mode (from the fourth light in a second the lite rattle) at each place of a run of lights 8 ticks apart: the half is never the louder
	var worst: float = -99.0
	var worst_rms: float = -99.0
	var ac_w := AudioCues.new(bank)
	var ac_h := AudioCues.new(bank)
	ac_w.reset(42)
	ac_h.reset(42)
	var run_ok: bool = true
	for i in range(8):
		var t: int = 100 + i * 8
		var w2: Array = _hits(ac_w, S, t, [_dmg(S, 0, v, "light")])
		var h2: Array = _hits(ac_h, S, t, [_half_cue(S, 0, v), _dmg(S, 0, v, "light")])
		if w2.size() != 1 or h2.size() != 1 or h2[0].sound != "horde.half":
			run_ok = false
			continue
		var ws: Dictionary = _sum(w2)
		var hs: Dictionary = _sum(h2)
		worst = maxf(worst, hs.peak - ws.peak)
		worst_rms = maxf(worst_rms, hs.rms - ws.rms)
	ok(run_ok and worst <= -2.0 and worst_rms <= -2.0, "in a run of eight lights 8 ticks apart (the rattle from the fourth) each half is under the plain light of its place: at most %.1f dB against its peak, %.1f dB against its first 250 ms" % [worst, worst_rms])
	ac.reset(41)
	ac.horde.cfg["enabled"] = false
	var off: Array = _hits(ac, S, 100, [_half_cue(S, 0, v), _dmg(S, 0, v, "light")])
	ok(off.size() == 1 and off[0].sound == "impact.light", "with the file's `enabled` false the light is plain")
	SimCore.dispose(S)


## A masher in a real match with the flurry on (only in a build whose data has it): every half the sim says makes one lighter hit, and no other hit is lighter.
func _half_real() -> void:
	var fl = DirHorde._c().blow.get("flurry")
	if fl == null or not bool(fl.get("enabled", false)):
		print("skip  this build has no flurry on; the rows above stand on their own")
		return
	print("--- a real horde match, the flurry")
	var S := _match({"horde": true, "assists": [[], []]}, true)
	S.game.seed = 41
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var said: int = 0
	var lights: int = 0
	var lighter: int = 0
	var plain: int = 0
	var timeline: Array = []
	for t in range(12000):      # bruisers and speedsters come with the later waves
		var i := SimIntent.new()
		i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
		i.light = t % 8 == 0
		SimCore.step(S, [i, null, null, null, null])
		var halves: int = 0
		var blocked: int = 0      # a half on a blow that met a guard is heard as the block
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
				halves += 1
			elif String(e.type) == "damage" and String(e.kind) == "guard" and int(e.attacker) == 0:
				blocked += 1
			elif String(e.type) == "damage" and String(e.kind) == "light" and int(e.attacker) == 0 and int(e.victim) >= SimHorde.seats:
				lights += 1
		halves = maxi(halves - blocked, 0)
		said += halves
		var made: Array = ac.consume(S, S.out.fx)
		var here: int = 0
		for c in made:
			if c.sound == "horde.half":
				here += 1
				lighter += 1
				timeline.append([t, c])
			elif c.sound == "impact.light" or c.sound == "impact.light.lite":
				plain += 1
		if here != halves:
			ok(false, "tick %d: %d half cue(s) said, %d lighter hit(s) heard" % [S.tick, halves, here])
			break
		S.out.fx.clear()
		S.out.feed.clear()
		if said >= 60 or (S.horde != null and S.horde.over != 0):
			break
	ok(said > 0 and lighter == said, "a masher's lights: %d of %d on grunts were halves, each heard as one lighter hit (%d); %d plain light hits besides" % [said, lights, lighter, plain])
	_wav("flurry-half", timeline)
	SimCore.dispose(S)


# ---- the kept target's change cue (Encounter's w11-kept-target; the stand-in's target-feel-spec.md): its sound is a back-up to the body's own turn

const TARGET_IDS: Array = ["horde.target", "horde.letgo"]


## The first `n` samples' energy as the ear weighs it (tone_check's weighting), in dB, and the plain RMS over the first 120 ms, in dB.
func _loud(id: String, v: int = 0) -> Dictionary:
	var tc = load("res://audio/tools/tone_check.gd")
	var buf: PackedFloat32Array = bank.buffer(id, v)
	var rate: int = bank.rate_of(id)
	var n: int = 2048
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(n)
	im.resize(n)
	for i in range(mini(n, buf.size())):
		re[i] = buf[i] * (0.5 - 0.5 * cos(TAU * float(i) / float(n - 1)))
	tc.fft(re, im)
	var tot: float = 0.0
	var raw: float = 0.0
	var above: float = 0.0
	for k in range(1, n >> 1):
		var pw: float = re[k] * re[k] + im[k] * im[k]
		var fk: float = float(k) * float(rate) / float(n)
		tot += pw * float(tc.heard(fk))
		raw += pw
		if fk >= 180.0:
			above += pw
	var ss: float = 0.0
	var m: int = mini(buf.size(), int(0.12 * rate))
	for i in range(m):
		ss += buf[i] * buf[i]
	var last: int = 0
	var pk: float = AudioDsp.peak(buf)
	for i in range(buf.size()):
		if absf(buf[i]) > pk * 0.01:
			last = i
	return {"peak": linear_to_db(maxf(pk, 1e-9)), "rms": 10.0 * log(maxf(ss / float(maxi(m, 1)), 1e-18)) / log(10.0), "heard": 10.0 * log(maxf(tot, 1e-18)) / log(10.0), "above": above / maxf(raw, 1e-18), "audible_ms": 1000.0 * float(last) / float(rate), "secs": float(buf.size()) / float(rate)}


func _targets() -> void:
	print("--- the change of target")
	var cfg: Dictionary = bank.horde
	var S := _match()
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var A = S.fighters[0]
	var K: String = String(S.fighters[1].keys)
	# what each cause and its two facts make (the stand-in's table, section 3)
	var rows: Array = [
		["point", "", 0, "from nobody: nothing of its own"], ["point", K + "|0|0", 0, "pointed at one, from nobody: nothing of its own"],
		["point", K + "|1|0", 1, "pointed from one enemy to another: the knock"],
		["press", K + "|0|0", 0, "a press took a target from nobody: nothing of its own"], ["press", K + "|1|0", 1, "a press took the enemy on you (the target far): the knock"],
		["fall", "|1|1", 0, "your own blow felled it, nobody left: the knock-out carries it"], ["fall", K + "|1|1", 0, "your own blow felled it, the next one taken: the knock-out carries it"],
		["fall", K + "|1|0", 1, "someone else felled it: the knock"], ["fall", "|1|0", 3, "someone else felled it or it left, nobody near: the knock, said as [target gone]"],
		["hold", K + "|0|0", 1, "a held press took whom it turned you to face (hold to go): the knock"],
		["leash", "|1|0", 2, "flown past the leash: a soft let-go"], ["escape", "|1|0", 0, "the escape has its own sound"],
	]
	for r in rows:
		ac.reset(41)
		S.tick += 100
		var out: Array = _heard(ac, S, _event(S, 0, "horde_target", r[0], r[1]))
		var want: int = int(r[2])
		var good: bool = out.size() == (0 if want == 0 else 1)
		if want == 1 or want == 3:
			good = good and out[0].sound == "horde.target" and out[0].caption == ("[new target]" if want == 1 else "[target gone]") and out[0].cls == ("horde.target" if want == 1 else "horde.target.gone") and absf(out[0].gain_db + 10.0) < 2.0
		if want == 2:
			good = good and out[0].sound == "horde.letgo" and out[0].caption == "" and absf(out[0].gain_db + 15.0) < 2.0
		ok(good, "%-6s %-12s %s (%s)" % [r[0], r[1], r[3], "silent" if out.is_empty() else "%s at %.1f dB" % [out[0].sound, out[0].gain_db]])
	ac.reset(41)
	var kept: Array = _heard(ac, S, _event(S, 0, "horde_blow", "air", "kept"))
	var fresh: Array = _heard(ac, S, _event(S, 0, "horde_blow", "air", ""))
	ok(kept.is_empty() and fresh.size() == 1 and fresh[0].caption == "[miss]", "a kept press dropped (a swing at the air from `kept`) makes no sound and no [miss]; a fresh one still does")
	# the knock comes from the new target's side, the pan held at 60%
	ac.reset(41)
	S.tick += 100
	var side: Array = _heard(ac, S, _event(S, 0, "horde_target", "point", K + "|1|0"))
	ok(side.size() == 1 and absf(side[0].x - S.fighters[1].x) < 0.01 and float(side[0].far.pan) <= 0.6 and not side[0].far.get("skip_on_screen", true), "the knock is at the new target (x %.0f), its pan held to %.0f%%" % [side[0].x, 100.0 * float(side[0].far.pan)])
	S.tick += 100
	var none: Array = _heard(ac, S, _event(S, 0, "horde_target", "fall", "|1|0"))
	ok(none.size() == 1 and absf(none[0].x - A.x) < 0.01, "with nobody left it is at the player's own place")
	# every cue gets a small random spread of level and pitch (cues.json variation), drawn afresh, so two knocks never match to the decimal: off for this row, and put back
	var spread: Dictionary = ac.cfg.variation
	ac.cfg["variation"] = {"pitch": 0.0, "gain_db": 0.0}
	ac.reset(41)
	S.tick += 100
	var gone: Array = _heard(ac, S, _event(S, 0, "horde_target", "fall", "|1|0"))
	S.tick += 100
	var taken: Array = _heard(ac, S, _event(S, 0, "horde_target", "fall", K + "|1|0"))
	ac.cfg["variation"] = spread
	var told: Array = []
	for q in [gone, taken]:
		told.append("nothing" if q.size() != 1 else "'%s' is %s at %.3f dB, pitch %.3f" % [q[0].caption, q[0].sound, q[0].gain_db, q[0].pitch])
	ok(gone.size() == 1 and taken.size() == 1 and gone[0].sound == taken[0].sound and is_equal_approx(gone[0].gain_db, taken[0].gain_db) and is_equal_approx(gone[0].pitch, taken[0].pitch) and gone[0].caption == "[target gone]" and taken[0].caption == "[new target]", "the same knock, told apart by its words (spread of %.1f dB off): nobody taken, %s; somebody taken, %s" % [float(spread.gain_db), told[0], told[1]])

	# how loud, how long, how low, against a landed light blow
	var k: Dictionary = _loud("horde.target")
	var lt: Dictionary = _loud("impact.light")
	var gap_pk: float = lt.peak - (k.peak + float(cfg.cues.horde_target["point/had"].layers[0].gain_db))
	var gap_rms: float = lt.rms - (k.rms + float(cfg.cues.horde_target["point/had"].layers[0].gain_db))
	print("     against impact.light: peak %.1f dB under, RMS of the first 120 ms %.1f dB under; %.0f%% of the knock's energy is above 180 Hz (a small speaker's floor), the light blow's %.0f%%; the knock is %.0f ms long, audible to %.0f ms" % [gap_pk, gap_rms, 100.0 * k.above, 100.0 * lt.above, k.secs * 1000.0, k.audible_ms])
	ok(absf(gap_pk - 10.0) <= 1.0, "the knock's peak is about 10 dB under a landed light blow (%.1f dB)" % gap_pk)
	ok(absf(gap_rms - 10.0) <= 3.0 and k.above >= 0.5, "by its average over the first 120 ms it is also about 10 dB under (%.1f dB), and over half of it sits where a small speaker plays (%.0f%% above 180 Hz)" % [gap_rms, 100.0 * k.above])
	ok(k.secs <= 0.12 and k.audible_ms <= 110.0, "under 120 ms, with no ring (%.0f ms long, audible to %.0f ms)" % [k.secs * 1000.0, k.audible_ms])
	var lg: Dictionary = _loud("horde.letgo")
	var lg_gap: float = lt.peak - (lg.peak + float(cfg.cues.horde_target.leash.layers[0].gain_db))
	ok(absf(lg_gap - 15.0) <= 1.0 and lg.secs <= 0.2, "the let-go is 15 dB under a light blow (%.1f dB) and short (%.0f ms)" % [lg_gap, lg.secs * 1000.0])
	for id in TARGET_IDS:
		ok(bank.has_sound(id) and bank.warm_rank(id) == 4, "%s is a sound of the bank" % id)
	if out_dir != "":
		_target_wav()

	# the rations, a player at a time
	var T: Dictionary = cfg.target_limit
	var lim := AudioCues.new(bank)
	lim.reset(41)
	var log: Array = []
	var press: Callable = func(tick: int, player: int, text: String, src: String) -> int:
		S.tick = tick
		var n: int = _heard(lim, S, _event(S, player, "horde_target", text, src)).size()
		log.append([tick, player, text, n])
		return n
	var got: Array = [press.call(1000, 0, "point", K + "|1|0"), press.call(1010, 0, "point", K + "|1|0"), press.call(1029, 0, "press", K + "|1|0"), press.call(1030, 0, "point", K + "|1|0")]
	ok(got == [1, 0, 0, 1], "one knock in 30 ticks a player: ticks 0, 10, 29, 30 sound %s" % str(got))
	var other: int = press.call(1031, 1, "point", K + "|1|0")
	ok(other == 1, "another player's knock is their own (a different player, 1 tick later, sounds)")
	var unc: Array = [press.call(1040, 1, "fall", K + "|1|0"), press.call(1046, 0, "fall", K + "|1|0"), press.call(1047, 1, "fall", K + "|1|0")]
	ok(unc == [0, 0, 1], "a change nobody caused skips the 30-tick gap but not the 15: 9 ticks after a player's knock it is silent, 16 on it sounds; and a player whose second is full hears nothing more %s" % str(unc))
	var lim2 := AudioCues.new(bank)
	lim2.reset(41)
	S.tick = 2000
	var first: int = _heard(lim2, S, _event(S, 0, "horde_target", "point", K + "|1|0")).size()
	S.tick = 2016
	var second: int = _heard(lim2, S, _event(S, 0, "horde_target", "fall", K + "|1|0")).size()
	S.tick = 2031
	var third: int = _heard(lim2, S, _event(S, 0, "horde_target", "point", K + "|1|0")).size()
	S.tick = 2040
	var fourth: int = _heard(lim2, S, _event(S, 0, "horde_target", "fall", K + "|1|0")).size()
	S.tick = 2061
	var fifth: int = _heard(lim2, S, _event(S, 0, "horde_target", "point", K + "|1|0")).size()
	ok([first, second, third, fourth, fifth] == [1, 1, 0, 0, 1], "a change nobody caused sounds 16 ticks on; the window then holds 2, so neither the next (31) nor another (40) sounds; at 61 one does %s" % str([first, second, third, fourth, fifth]))
	# a seeded storm of changes, two players: no player hears more than 2 knocks in any second, caused ones are never within 30 ticks, others never within 15
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var st := AudioCues.new(bank)
	st.reset(41)
	var heard: Dictionary = {0: [], 1: []}
	var causes: Array = [["point", "|1|0", false], ["press", "|1|0", false], ["fall", "|1|0", true], ["fall", "|1|1", false], ["leash", "|1|0", false], ["point", "|0|0", false]]
	var total: int = 0
	for t in range(0, 6000):
		if rng.randf() < 0.18:
			var pl: int = rng.randi() % 2
			var c: Array = causes[rng.randi() % causes.size()]
			S.tick = 5000 + t
			var o: Array = _heard(st, S, _event(S, pl, "horde_target", c[0], K + c[1]))
			total += 1
			if not o.is_empty():
				heard[pl].append([t, c[2]])
	var worst: int = 0
	var gaps_ok: bool = true
	for pl in [0, 1]:
		var h: Array = heard[pl]
		for i in range(h.size()):
			var in_second: int = 0
			for j in range(i, h.size()):
				if int(h[j][0]) - int(h[i][0]) < 60:
					in_second += 1
			worst = maxi(worst, in_second)
			if i > 0:
				var d: int = int(h[i][0]) - int(h[i - 1][0])
				if d < (int(T.gap_uncaused_ticks) if bool(h[i][1]) else int(T.gap_ticks)):
					gaps_ok = false
	ok(worst <= 2 and gaps_ok and heard[0].size() > 20 and heard[1].size() > 20, "a storm of %d changes over 100 seconds, two players: %d and %d knocks; the most in any second %d (2 at the most), and every gap is kept" % [total, heard[0].size(), heard[1].size(), worst])
	SimCore.dispose(S)


## For Orb's later listen: the knock against a landed light blow, one then the other, at the game's level (the limiter's +5 dB), and the let-go.
func _target_wav() -> void:
	var cfg: Dictionary = bank.horde
	var kd: float = float(cfg.cues.horde_target["point/had"].layers[0].gain_db)
	var ld: float = float(cfg.cues.horde_target.leash.layers[0].gain_db)
	var line: Array = []
	for pair in [["impact.light", 0.0], ["horde.target", kd], ["impact.light", 0.0], ["horde.target", kd], ["impact.light", 0.0], ["horde.target", kd], ["horde.letgo", ld], ["impact.light", 0.0]]:
		line.append(pair)
	var total: float = float(line.size()) * 0.7 + 0.5
	var mix := PackedFloat32Array()
	mix.resize(int(total * RATE))
	var t: float = 0.2
	for pair in line:
		var src: PackedFloat32Array = bank.buffer(String(pair[0]), 0)
		var step: float = float(bank.rate_of(String(pair[0]))) / float(RATE)
		var g: float = AudioDsp.db_to_lin(float(pair[1]) + 5.0)
		var i: int = int(t * RATE)
		var q: float = 0.0
		while i < mix.size() and q < float(src.size() - 1):
			mix[i] += lerpf(src[int(q)], src[int(q) + 1], q - floorf(q)) * g
			q += step
			i += 1
		t += 0.7
	DirAccess.make_dir_recursive_absolute(out_dir)
	var err: int = AudioDsp.to_wav(mix, RATE).save_to_wav("%s/target-knock-vs-light.wav" % out_dir)
	print("     wrote target-knock-vs-light.wav: light blow, knock, light, knock, light, knock, let-go, light; error %d" % err)


# ---- a real horde match


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
	i.light = t % 14 == 0
	i.heavy = t % 59 == 0
	i.dodge = t % 97 == 0
	var g: int = t % 130
	i.guard = g >= 40 and g < 50
	i.guardPress = g == 40
	return i


func _real() -> void:
	print("--- a real horde match")
	var seen: Dictionary = {}
	var unknown: PackedStringArray = PackedStringArray()
	var sounds: Dictionary = {}
	var live: int = 0
	var same: bool = true
	var timeline: Array = []
	for sd in [41, 42]:
		var S := _match({"horde": true, "assists": [[], []]}, true)
		var Q: SimState = _match({"horde": true, "assists": [[], []]}, true) if sd == 41 else null
		S.game.seed = sd
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		for t in range(6000):
			if t == 1500 and sd == 41:
				SimCore.toggleAI(S, 1)
				SimCore.toggleAI(Q, 1)
			if t == 2400 and sd == 41:
				SimCore.toggleAI(S, 1)
				SimCore.toggleAI(Q, 1)
			if t == 2700 and sd == 41:
				SimCore.toggleAI(S, 1)
				SimCore.toggleAI(Q, 1)
			var ins: Array = [_pad(t), _pad(t + 7) if S.fighters[1].ai == null else null, null, null, null]
			SimCore.step(S, ins)
			if Q != null:
				SimCore.step(Q, ins)
			for e in S.out.fx:
				if String(e.type) == "cue" and String(e.kind).begins_with("horde_"):
					var key: String = "%s/%s" % [e.kind, e.text]
					seen[key] = int(seen.get(key, 0)) + 1
					if ac.horde.rule_for(String(e.kind), String(e.text), String(e.source)).is_empty():
						unknown.append(key)
			var out: Array = ac.consume(S, S.out.fx)
			for c in out:
				if String(c.cls).begins_with("horde.") or String(c.sound).begins_with("horde."):
					sounds[c.cls] = int(sounds.get(c.cls, 0)) + 1
					timeline.append([t, c])
			S.out.fx.clear()
			S.out.feed.clear()
			if Q != null:
				Q.out.fx.clear()
				Q.out.feed.clear()
				if t % 600 == 0 and SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
					same = false
			if S.horde != null and S.horde.over != 0:
				break
			live += 1
		if Q != null:
			if SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
				same = false
			SimCore.dispose(Q)
		SimCore.dispose(S)
	var keys: Array = seen.keys()
	keys.sort()
	print("     %d ticks played; the horde cues the sim sent: %s" % [live, ", ".join(keys.map(func(k): return "%s x%d" % [k, seen[k]]))])
	ok(unknown.is_empty(), "every horde cue the sim sent is in the data %s" % ", ".join(unknown))
	for need in ["horde_wave/1", "horde_arrive/fodder", "horde_wind/", "horde_blow/start", "horde_fall/dropped", "horde_pack/hit"]:
		var k2: String = need if need.contains("/") else need
		var found: bool = false
		for k in seen:
			if String(k).begins_with(need.split("/")[0] + "/") and (need.split("/")[1] == "" or String(k) == need):
				found = true
		ok(found, "the match sent %s" % need)
	ok(int(sounds.get("horde.wave", 0)) >= 1 and int(sounds.get("horde.arrive", 0)) >= 3 and int(sounds.get("horde.fall", 0)) >= 1 and int(sounds.get("horde.wind", 0)) + int(sounds.get("horde.behind", 0)) >= 1, "and each was heard: " + str(sounds))
	ok(same, "the sim's state is the same with the sound read or not")
	_wav("horde-play", timeline)


## The fall flight (GB-019, docs/sim/fall-flight-api.md; behind horde.json flight.enabled, off on main): a felled body moves to a flight slot on
## cue horde_carry, and the sim renames the tick's events to match. Staged cues first, in the order the sim hands them over; then real falls, each
## flown twice from the same start, left in its place and carried, which must sound the same until it has landed.
func _flight() -> void:
	print("--- the fall flight")
	var S := _match({"horde": true, "hordeFlight": true, "assists": [[], []]}, true)
	var j: int = SimHorde.placeEnd()
	var want: int = SimHorde.seats * SimHorde.perSeatOf(S)      # flight.perSeat, or perSeatJuggle with the juggle on
	ok(SimHorde.flights(S) == want and S.fighters.size() == j + want, "with the flight on a horde match has %d slots, the flight slots %d to %d (%d a seat)" % [S.fighters.size(), j, S.fighters.size() - 1, SimHorde.perSeatOf(S)])
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var carry: SimState.FxEvent = _one(S, j, "horde_carry", "2", "fodder")
	var first: Array = _fall_cues(ac, S, [_one(S, j, "horde_fall", "sent", "fodder"), carry])
	var landing: Array = _fall_cues(ac, S, [_one(S, j, "horde_fall", "sent", "fodder")])
	ok(first.size() == 2 and landing.is_empty(), "a medium's send carried to a flight slot falls once (%d layers), and its landing there is silent" % first.size())
	_heard(ac, S, _event(S, 2, "horde_arrive", "fodder"))
	ok(_fall_cues(ac, S, [_one(S, 2, "horde_fall", "sent", "fodder")]).size() == 2, "the place it left refills and is heard when it falls again")

	# the same tick: the flier in slot j lands, then another body falls and is carried into j. The sim renames the landing to the place (2),
	# where that body now is.
	var tick: Array = [_one(S, 2, "horde_fall", "sent", "bruiser"), _one(S, j, "horde_fall", "sent", "speedster"), _one(S, j, "horde_carry", "2", "speedster")]
	ac.reset(41)
	_fall_cues(ac, S, [_one(S, j, "horde_fall", "sent", "bruiser"), carry])
	var both: Array = _fall_cues(ac, S, tick)
	var after: Array = _fall_cues(ac, S, [_one(S, j, "horde_fall", "sent", "speedster")])
	ok(both.size() == 2 and both.all(func(c): return c.pitch > 0.75) and after.is_empty(), "a landing and a new carry into the same slot on one tick: only the new fall is heard (the speedster's), and its landing is silent")
	ac.reset(41)
	_heard(ac, S, [_one(S, j, "horde_fall", "sent", "bruiser")])
	var unswapped: Array = _heard(ac, S, tick)
	ok(unswapped.size() == 2 and unswapped.all(func(c): return c.pitch < 0.75), "(control: with nothing handed over, that tick sounds the old landing and loses the new fall)")
	var last: int = S.fighters.size() - 1
	ac.reset(41)
	ok(_fall_cues(ac, S, [_one(S, last, "horde_fall", "launched", "fodder")]).size() == 1 and _fall_cues(ac, S, [_one(S, last, "horde_fall", "sent", "fodder")]).is_empty(), "the last of the nine slots (%d) is heard like any other" % last)
	SimCore.dispose(S)

	var unknown: Dictionary = {}
	for w in [2, 3]:
		for sd in [41, 42, 43]:
			var here: Dictionary = _flown(sd, w, false, unknown)
			var there: Dictionary = _flown(sd, w, true, unknown)
			var same: bool = here.cues == there.cues
			var good: bool = there.slot >= j and here.landed > here.fell and here.fell == there.fell and here.landed == there.landed and here.at_landing == 0 and there.at_landing == 0
			ok(good and same, "seed %d, a %s: carried to slot %d it sounds as it did in place (%d cues over %d ticks, %d of them its fall, none at its landing)%s" % [sd, "medium's send" if w == 2 else "heavy's launch", there.slot, there.cues.size(), there.landed - there.fell, there.at_fall, "" if same else ": FIRST DIFFERENCE " + _first_diff(here.cues, there.cues)])
	var heard: Dictionary = _same_tick(41, true, unknown)
	var lost: Dictionary = _same_tick(41, false, unknown)
	ok(heard.slot >= j and heard.again == heard.slot and heard.falls == 2 and heard.at_flier == 2, "in a real match too: a fall carried into slot %d on the tick the last one landed there is heard, at the new flier (%d layers)" % [heard.slot, heard.at_flier])
	ok(lost.again == lost.slot and lost.at_flier == 0, "(control: with nothing handed over, none of that tick's %d layers is at the new flier)" % lost.falls)
	ok(unknown.is_empty(), "every horde cue those matches sent is in the data, horde_carry among them %s" % ", ".join(unknown.keys()))


## One staged cue.
func _one(S: SimState, actor: int, kind: String, text: String, source: String = "") -> SimState.FxEvent:
	return _event(S, actor, kind, text, source)[0]


## The falls the whole mapper makes of one tick's events.
func _fall_cues(ac: AudioCues, S: SimState, events: Array) -> Array:
	return ac.consume(S, events).filter(func(c): return c.cls == "horde.fall")


func _flight_tick(S: SimState, ac: AudioCues, unknown: Dictionary, whole: bool = true) -> Array:
	for e in S.out.fx:
		if String(e.type) == "cue" and String(e.kind).begins_with("horde_") and ac.horde.rule_for(String(e.kind), String(e.text), String(e.source)).is_empty():
			unknown["%s/%s" % [e.kind, e.text]] = true
	var out: Array = []
	if whole:
		out = ac.consume(S, S.out.fx)
	else:
		for e in S.out.fx:
			if String(e.type) == "cue":
				ac.horde.on_cue(S, e, out)
	S.out.fx.clear()
	S.out.feed.clear()
	return out


## The first place whose body is in the fight (and, with `settled`, has been for a moment), or -1.
func _in_fight(S: SimState, settled: bool) -> int:
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if not M.out and M.hd.phase >= (2 if settled else 1) and M.hd.phase <= 5 and (not settled or S.tick >= M.hd.ready + 10):
			return k
	return -1


## As Simulation's fall_flight_check holds them: no place refills while the one flight is compared (with the carry the place is free to).
func _hold_refills(S: SimState) -> void:
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].out:
			S.fighters[k].hd.t = 0


## One real fall of weight w (2 a medium's send, 3 a heavy's launch) in a match with the flight on, left in its place or carried, heard until it
## has landed: a line a cue (tick, class, sound, place), sorted within the tick, as bodies in another slot order draw other small variations.
func _flown(sd: int, w: int, carried: bool, unknown: Dictionary) -> Dictionary:
	var S := _match({"horde": true, "hordeFlight": true, "assists": [[], []]}, true)
	S.game.seed = sd
	var ac := AudioCues.new(bank)
	ac.reset(sd)
	var got: Dictionary = {"cues": [], "slot": -1, "fell": -1, "landed": -1, "at_fall": 0, "at_landing": 0}
	for t in range(2400):
		SimCore.step(S, null)
		if got.fell < 0:
			var k: int = _in_fight(S, true)
			if k >= 0:
				DirHorde._fell(S, S.fighters[0], S.fighters[k], w)
				got.fell = S.tick
				got.slot = SimHorde.carry(S, k, 0) if carried else k
		if got.fell >= 0:
			_hold_refills(S)
		for e in S.out.fx:
			if got.landed < 0 and S.tick > got.fell and got.fell >= 0 and String(e.type) == "cue" and String(e.kind) == "horde_fall" and int(e.actor) == got.slot and String(e.text) == "sent":
				got.landed = S.tick
		var made: Array = _flight_tick(S, ac, unknown)
		if got.fell >= 0:
			var lines: Array = []
			for c in made:
				lines.append("%d %s %s %d %d" % [S.tick, c.cls, c.sound, int(round(c.x)), int(round(c.y))])
				if c.cls == "horde.fall" and S.tick == got.fell:
					got.at_fall += 1
				if c.cls == "horde.fall" and S.tick == got.landed:
					got.at_landing += 1
			lines.sort()
			got.cues.append_array(lines)
		if got.landed >= 0 and S.tick >= got.landed + 30:
			break
	SimCore.dispose(S)
	return got


## A real match: a medium's send carried; on the tick it lands, the next body falls and is carried into the slot just freed.
func _same_tick(sd: int, whole: bool, unknown: Dictionary) -> Dictionary:
	var S := _match({"horde": true, "hordeFlight": true, "assists": [[], []]}, true)
	S.game.seed = sd
	var ac := AudioCues.new(bank)
	ac.reset(sd)
	var got: Dictionary = {"slot": -1, "again": -1, "falls": 0, "at_flier": 0}
	for t in range(2400):
		SimCore.step(S, null)
		var landed: bool = false
		for e in S.out.fx:
			if got.slot >= 0 and String(e.type) == "cue" and String(e.kind) == "horde_fall" and int(e.actor) == got.slot and String(e.text) == "sent":
				landed = true
		var k: int = _in_fight(S, got.slot < 0)
		if k >= 0 and (got.slot < 0 or landed):
			DirHorde._fell(S, S.fighters[0], S.fighters[k], 2)
			var s: int = SimHorde.carry(S, k, 0)
			if got.slot < 0:
				got.slot = s
			else:
				got.again = s
		var made: Array = _flight_tick(S, ac, unknown, whole).filter(func(c): return c.cls == "horde.fall")
		if got.again >= 0:
			got.falls = made.size()
			for c in made:
				if absf(c.y - S.fighters[got.again].y) < 1.0:   # at the new flier, not at the body parked far above the match
					got.at_flier += 1
			break
	SimCore.dispose(S)
	return got


func _first_diff(a: Array, b: Array) -> String:
	for i in range(maxi(a.size(), b.size())):
		var x: String = a[i] if i < a.size() else "(nothing)"
		var y: String = b[i] if i < b.size() else "(nothing)"
		if x != y:
			return "in place [%s], carried [%s]" % [x, y]
	return ""


## Pile-On with the kept target on (Encounter's w11-kept-target; a build without it has no `target` block and this is skipped): a pad that leans every way
## and mashes. Every change of target the sim says is in the data, the knocks are rationed, and the switch off sends none of it.
func _padT(t: int) -> SimIntent:
	var i := SimIntent.new()
	var a: float = float((t / 40) % 8) * TAU / 8.0
	i.mx = cos(a)
	i.my = sin(a)
	i.light = t % 9 == 0
	i.heavy = t % 61 == 0
	i.dodge = t % 97 == 0
	return i


## _padT with the face buttons held: a light press held for 25 ticks in each 70, a heavy held for 25 in each 211 (hold to go reads a held press).
func _padH(t: int) -> SimIntent:
	var i: SimIntent = _padT(t)
	i.lightHeld = i.light or (t % 70) < 25
	i.heavyHeld = i.heavy or (t % 211) < 25
	return i


func _target_real() -> void:
	print("--- a real horde match, the kept target")
	var tcfg = DirInterrupt.data().get("target")
	if tcfg == null:
		print("skip  this build has no kept target; the rows above stand on their own")
		return
	var was: bool = bool(tcfg.get("enabled", false))
	var hold_was: bool = bool(tcfg.get("hold", {}).get("enabled", false))
	var result: Dictionary = {}
	for mode in ["off", "target", "hold"]:
		if mode == "hold" and not tcfg.has("hold"):
			continue
		tcfg["enabled"] = mode != "off"
		if tcfg.has("hold"):
			tcfg.hold["enabled"] = mode == "hold"
		var seen: Dictionary = {}
		var unknown: PackedStringArray = PackedStringArray()
		var timeline: Array = []
		var heard_n: int = 0
		var whoosh: int = 0
		var same: bool = true
		var worst: int = 0
		var wworst: int = 0
		for sd in [41, 42]:
			var knocks: Dictionary = {}
			var whooshes: Array = []
			var two: bool = sd == 42
			var S := _match({"horde": true, "assists": [[], []]}, true)
			var Q: SimState = _match({"horde": true, "assists": [[], []]}, true) if sd == 41 else null
			S.game.seed = sd
			if two:
				SimCore.toggleAI(S, 1)
			var ac := AudioCues.new(bank)
			ac.reset(sd)
			for t in range(4200):
				var ins: Array = [_padH(t), _padH(t + 13) if S.fighters[1].ai == null else null, null, null, null]
				SimCore.step(S, ins)
				if Q != null:
					SimCore.step(Q, ins)
				for e in S.out.fx:
					if String(e.type) == "cue" and (String(e.kind) == "horde_target" or String(e.kind) == "horde_hold" or (String(e.kind) == "horde_blow" and String(e.source) == "kept")):
						var key: String = "%s/%s" % [e.kind, e.text]
						seen[key] = int(seen.get(key, 0)) + 1
						if ac.horde.rule_for(String(e.kind), String(e.text), String(e.source)).is_empty():
							unknown.append(key + " " + String(e.source))
				for c in ac.consume(S, S.out.fx):
					if String(c.cls) == "horde.hold":
						whoosh += 1
						whooshes.append(S.tick)
					if String(c.group).begins_with("horde.target."):
						heard_n += 1
						if not knocks.has(c.group):
							knocks[c.group] = []
						knocks[c.group].append(S.tick)
						timeline.append([t, c])
				S.out.fx.clear()
				S.out.feed.clear()
				if Q != null:
					Q.out.fx.clear()
					Q.out.feed.clear()
					if t % 600 == 0 and SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
						same = false
				if S.horde != null and S.horde.over != 0:
					break
			for g in knocks:
				var h: Array = knocks[g]
				for i in range(h.size()):
					var n: int = 0
					for j in range(i, h.size()):
						if int(h[j]) - int(h[i]) < 60:
							n += 1
					worst = maxi(worst, n)
			for i in range(whooshes.size()):
				var n2: int = 0
				for j in range(i, whooshes.size()):
					if int(whooshes[j]) - int(whooshes[i]) < 60:
						n2 += 1
				wworst = maxi(wworst, n2)
			if Q != null:
				if SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
					same = false
				SimCore.dispose(Q)
			SimCore.dispose(S)
		result[mode] = {"seen": seen, "unknown": unknown, "heard": heard_n, "worst": worst, "same": same, "timeline": timeline, "whoosh": whoosh, "wworst": wworst}
	tcfg["enabled"] = was
	if tcfg.has("hold"):
		tcfg.hold["enabled"] = hold_was
	var off: Dictionary = result["off"]
	var on: Dictionary = result["target"]
	var keys: Array = on.seen.keys()
	keys.sort()
	print("     the change cues with it on: %s; %d knocks heard (the most in any second %d)" % [", ".join(keys.map(func(k): return "%s x%d" % [k, on.seen[k]])), on.heard, on.worst])
	ok(off.seen.is_empty() and off.heard == 0, "the switch off: no change cue is sent and no knock is heard")
	ok(on.unknown.is_empty(), "the switch on: every target cue the sim sent is in the data %s" % ", ".join(on.unknown))
	var any: int = 0
	for k in on.seen:
		if String(k).begins_with("horde_target/"):
			any += int(on.seen[k])
	ok(any >= 10 and on.heard >= 1, "the switch on: targets changed (%d times) and the knocks were heard (%d)" % [any, on.heard])
	ok(on.worst <= 2, "no player hears more than 2 change knocks in any second (the most %d)" % on.worst)
	ok(on.same and off.same, "the sim's state is the same with the sound read or not, the switch off and on")
	ok(off.whoosh == 0 and on.whoosh == 0 and not on.seen.keys().any(func(k): return String(k).begins_with("horde_hold/") or String(k) == "horde_target/hold"), "hold to go off (with the kept target off or on): no hold cue is sent and no whoosh or hold knock is heard")
	if result.has("hold"):
		var hd: Dictionary = result["hold"]
		var hk: Array = hd.seen.keys()
		hk.sort()
		print("     the change and hold cues with hold to go on: %s; %d whooshes heard (the most in any second %d), %d knocks (the most %d)" % [", ".join(hk.map(func(k): return "%s x%d" % [k, hd.seen[k]])), hd.whoosh, hd.wworst, hd.heard, hd.worst])
		var goes: int = 0
		var takes: int = 0
		for k in hd.seen:
			if String(k) == "horde_hold/go":
				goes = int(hd.seen[k])
			if String(k) == "horde_target/hold":
				takes = int(hd.seen[k])
		print("     the masher's presses are short (a mash restarts the hold, so it never flies): %d starts, %d takes" % [goes, takes])
		ok(hd.unknown.is_empty(), "the switch on: every hold and target cue the sim sent is in the data %s" % ", ".join(hd.unknown))
		ok(hd.whoosh == goes, "a whoosh sounds for each start and never more than one (%d heard for %d starts)" % [hd.whoosh, goes])
		ok(hd.wworst <= 2, "no player hears more than 2 flight whooshes in any second (the most %d)" % hd.wworst)
		ok(hd.worst <= 2, "the change knocks stay at 2 a second with the hold on (the most %d)" % hd.worst)
		ok(hd.same, "the sim's state is the same with the sound read or not, hold to go on")
	else:
		print("skip  this build has no hold to go; the rows above stand on their own")
	if out_dir != "" and not on.timeline.is_empty():
		var first: int = int(on.timeline[0][0])
		_wav("horde-target-knocks-in-play", on.timeline.filter(func(p): return int(p[0]) <= first + 600))


## The hold in the real sim, staged as Encounter's T16 does (sim/director/tools/horde_check.gd; two pack bodies 22 and 26 bh off, all still): a face
## press held 16 ticks. With nobody as the target the hold takes the body it turned to face (the knock, and the whoosh on the same tick); with a
## target kept it flies at once (the whoosh alone); its stop and the arrival make no sound of their own; with the switch off, nothing; a tap, nothing.
const BHU: float = 75.0
const STAGE: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "horde": true, "assists": [[], []]}


func _stage(bodies: Array) -> SimState:
	var S := _match(STAGE, true)
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	var A = S.fighters[0]
	var x0: float = A.x
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(x0 + float(j) * 100.0)))
	var y0: float = top + 12.0 * BHU
	A.y = y0
	A.face = 1.0
	for n in range(3):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies.size():
			var b: Array = bodies[n]
			var kind: int = int(b[2])
			SimHorde.fresh(S, k, String(SimHorde.packCfg(kind).fighter), SimWrap.wrap(x0 + float(b[0]) * BHU), y0 + float(b[1]) * BHU)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = kind
			f.hd.worth = float(SimHorde.packCfg(kind).worth)
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 100000
	for k in range(S.fighters.size()):
		var g = S.fighters[k]
		if g.out:
			continue
		g.vx = 0.0
		g.vy = 0.0
		g.rush = null
		g.state = "free"
		g.stunTicks = 0
		if k >= SimHorde.seats:
			g.hd.phase = 5
			g.hd.t = S.tick + 100000
			g.hd.at = 0
		else:
			g.hd.at = 0
			g.hd.t = 0
			g.hd.buf = 0
			g.ki = 100.0
			g.hp = g.maxhp
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## Hold a face press for `held` ticks (then let go), `ticks` in all; what the sim said and what was heard, tick by tick.
func _hold_run(S: SimState, ac: AudioCues, held: int, ticks: int) -> Array:
	var rec: Array = []
	for t in range(ticks):
		var i := SimIntent.new()
		if t < held:
			i.light = t == 0
			i.lightHeld = true
		SimCore.step(S, [i, null, null, null, null])
		var said: Array = []
		for e in S.out.fx:
			if String(e.type) == "cue" and (String(e.kind) == "horde_hold" or String(e.kind) == "horde_target"):
				said.append("%s/%s/%s" % [e.kind, e.text, e.source])
		var heard: Array = []
		for c in ac.consume(S, S.out.fx):
			if String(c.cls) == "horde.hold" or String(c.group).begins_with("horde.target."):
				heard.append(String(c.sound))
		rec.append({"said": said, "heard": heard})
		S.out.fx.clear()
		S.out.feed.clear()
	return rec


func _hold_real() -> void:
	print("--- hold to go in the real sim")
	var tcfg = DirInterrupt.data().get("target")
	if tcfg == null or not tcfg.has("hold"):
		print("skip  this build has no hold to go; the rows above stand on their own")
		return
	var was: bool = bool(tcfg.get("enabled", false))
	var hold_was: bool = bool(tcfg.hold.get("enabled", false))
	var bodies: Array = [[-22.0, 0.0, 1], [26.0, 0.0, 1]]
	var rows: Dictionary = {}
	for c in ["take", "kept", "off", "tap"]:
		tcfg["enabled"] = true
		tcfg.hold["enabled"] = c != "off"
		var S := _stage(bodies)
		var ac := AudioCues.new(bank)
		ac.reset(41)
		var A = S.fighters[0]
		if c == "kept":
			S.horde.mark[0] = 2
			DirHorde._ts(A, DirHorde.T_ON, 1)
		else:
			S.horde.mark[0] = 3
			DirHorde._ts(A, DirHorde.T_ON, 0)
		rows[c] = _hold_run(S, ac, 4 if c == "tap" else 16, 80)
		SimCore.dispose(S)
	tcfg["enabled"] = was
	tcfg.hold["enabled"] = hold_was
	var go_t: Dictionary = {}
	for c in rows:
		for t in range(rows[c].size()):
			for w in rows[c][t].said:
				if String(w).begins_with("horde_hold/go/"):
					go_t[c] = t
	var take_ok: bool = go_t.has("take") and rows.take[go_t.take].heard == ["horde.target", "rush.whoosh"] and rows.take[go_t.take].said.size() == 2
	ok(take_ok, "take: nobody as the target, X held 16 ticks: on the tick the hold takes the body (tick %s) the real cues are %s and the sound is the knock, then the whoosh" % [str(go_t.get("take", -1)), str(rows.take[go_t.take].said if go_t.has("take") else [])])
	var kept_ok: bool = go_t.has("kept") and rows.kept[go_t.kept].heard == ["rush.whoosh"] and rows.kept[go_t.kept].said == ["horde_hold/go/target"]
	ok(kept_ok, "kept: a target in hand, X held 16 ticks: the flight starts on tick %s with the whoosh alone, no knock (%s)" % [str(go_t.get("kept", -1)), str(rows.kept[go_t.kept].said if go_t.has("kept") else [])])
	var extra: int = 0
	for c in ["take", "kept"]:
		for t in range(rows[c].size()):
			if t != go_t.get(c, -1):
				extra += rows[c][t].heard.size()
	var stops: int = 0
	for c in ["take", "kept"]:
		for r in rows[c]:
			for w in r.said:
				if String(w).begins_with("horde_hold/stop/"):
					stops += 1
	if out_dir != "":
		_hold_wav()
	ok(extra == 0 and stops >= 1, "nothing else of the hold is heard in the 80 ticks (%d stop cue(s) sent, none sounds; the swing's own whiff is not the hold's)" % stops)
	var nothing: int = 0
	for c in ["off", "tap"]:
		for r in rows[c]:
			nothing += r.heard.size()
	ok(nothing == 0, "the hold off, or a tap (held 4 ticks): no hold cue and no sound of the hold (%d)" % nothing)
	# real matches (six seeds, 4,200 ticks) of a player who holds a face press each 200 ticks: how often does the hold sound?
	tcfg["enabled"] = true
	tcfg.hold["enabled"] = true
	var starts: int = 0
	var takes: int = 0
	var stop_why: Array = []
	var heard_w: int = 0
	var heard_k: int = 0
	var worst_w: int = 0
	var gap_min: int = 100000
	for sd in [41, 42, 43, 44, 45, 46]:
		var S := _match(STAGE, true)
		S.game.seed = sd
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		var ws: Array = []
		var last_go: int = -1000
		for t in range(4200):
			if t % 200 == 19:
				_clear_the_way(S)
			var i := SimIntent.new()
			var c: int = t % 200
			if c >= 20 and c < 70:
				i.lightHeld = true
				i.light = c == 20
			SimCore.step(S, [i, null, null, null, null])
			for e in S.out.fx:
				if String(e.type) == "cue" and String(e.kind) == "horde_hold" and String(e.text) == "go":
					starts += 1
					gap_min = mini(gap_min, t - last_go)
					last_go = t
				elif String(e.type) == "cue" and String(e.kind) == "horde_hold":
					if not stop_why.has(String(e.source)):
						stop_why.append(String(e.source))
				elif String(e.type) == "cue" and String(e.kind) == "horde_target" and String(e.text) == "hold":
					takes += 1
			for q in ac.consume(S, S.out.fx):
				if String(q.cls) == "horde.hold":
					heard_w += 1
					ws.append(t)
				elif String(q.group).begins_with("horde.target.") and S.tick > 0:
					heard_k += 1
			S.out.fx.clear()
			S.out.feed.clear()
			if S.horde != null and S.horde.over != 0:
				break
		for a in range(ws.size()):
			var n3: int = 0
			for b in range(a, ws.size()):
				if int(ws[b]) - int(ws[a]) < 60:
					n3 += 1
			worst_w = maxi(worst_w, n3)
		SimCore.dispose(S)
	tcfg["enabled"] = was
	tcfg.hold["enabled"] = hold_was
	stop_why.sort()
	print("     six seeded matches of a player who holds a press every 200 ticks: %d flight starts (%d takes), %d whooshes and %d knocks heard, the most whooshes in any second %d, the closest two starts %d ticks; stop_why sent for: %s" % [starts, takes, heard_w, heard_k, worst_w, gap_min, ", ".join(stop_why)])
	ok(starts >= 1 and heard_w == starts and worst_w <= 2, "in them every flight start is heard once (%d for %d) and no second holds more than 2 whooshes (%d)" % [heard_w, starts, worst_w])


## A hold flies only from beyond the lunge's reach and with nobody within the trade distance (DirHorde: `lungeReach`, `target.tradeBh`). Whether a pack in a real match
## leaves such a gap depends on the build (with the switches on that close the pack in, none does), so the tick before each press the bodies in the fight are put
## where the press needs them: 4 bh past both distances on the facing side, a body's width apart. What is checked is the sound of the flight, not the pack's pace.
func _clear_the_way(S: SimState) -> void:
	var A = S.fighters[0]
	var gap: float = maxf(DirHorde.lungeReach(S), float(DirHorde._tc().get("tradeBh", 0.0)) * BHU) + 4.0 * BHU
	var n: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if M.out or M.hd.phase < 1 or M.hd.phase > 5:
			continue
		M.x = SimWrap.wrap(A.x + A.face * (gap + float(n) * BHU))
		M.y = A.y
		M.vx = 0.0
		M.vy = 0.0
		M.rush = null
		n += 1


## For Orb's later listen: a landed light blow, then a take (the knock and the whoosh together), a light blow, a start at a kept target (the whoosh alone), and again.
func _hold_wav() -> void:
	var cfg: Dictionary = bank.horde
	var kd: float = float(cfg.cues.horde_target.hold.layers[0].gain_db)
	var wl: Dictionary = cfg.cues.horde_hold.go.layers[0]
	var line: Array = [["light"], ["take"], ["light"], ["kept"], ["light"], ["take"], ["kept"], ["light"]]
	var mix := PackedFloat32Array()
	mix.resize(int((float(line.size()) * 1.1 + 0.8) * RATE))
	var t: float = 0.2
	for row in line:
		var parts: Array = []
		if row[0] == "light":
			parts.append(["impact.light", 0.0, 1.0])
		else:
			if row[0] == "take":
				parts.append(["horde.target", kd, 1.0])
			parts.append([String(wl.sound), float(wl.gain_db), float(wl.pitch)])
		for part in parts:
			var src: PackedFloat32Array = bank.buffer(String(part[0]), 0)
			var step: float = float(bank.rate_of(String(part[0]))) * float(part[2]) / float(RATE)
			var g: float = AudioDsp.db_to_lin(float(part[1]) + 5.0)
			var i: int = int(t * RATE)
			var q: float = 0.0
			while i < mix.size() and q < float(src.size() - 1):
				mix[i] += lerpf(src[int(q)], src[int(q) + 1], q - floorf(q)) * g
				q += step
				i += 1
		t += 1.1
	DirAccess.make_dir_recursive_absolute(out_dir)
	var err: int = AudioDsp.to_wav(mix, RATE).save_to_wav("%s/hold-take-and-flight-vs-light.wav" % out_dir)
	print("     wrote hold-take-and-flight-vs-light.wav: light blow, take (knock + whoosh), light, kept start (whoosh), light, take, kept, light; error %d" % err)

## A player who stands still and takes it: the body wears down, the last legs, down, and the run ends. Every one is heard.
func _passive() -> void:
	print("--- a player who takes it")
	var S := _match({"horde": true, "assists": [[], []]}, true)
	S.game.seed = 43
	S.fighters[0].maxhp = 150.0      # a small body, so a few minutes of being struck is enough to wear it out (the pack's blows are 2 to 4)
	S.fighters[0].hp = 150.0
	var ac := AudioCues.new(bank)
	ac.reset(43)
	var seen: Dictionary = {}
	var heard: Dictionary = {}
	var timeline: Array = []
	var at: int = 0
	for t in range(12000):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind).begins_with("horde_"):
				var key: String = "%s/%s" % [e.kind, e.text]
				seen[key] = int(seen.get(key, 0)) + 1
		for c in ac.consume(S, S.out.fx):
			if String(c.cls).begins_with("horde.") or c.cls == "coop.brink":
				heard[c.cls] = int(heard.get(c.cls, 0)) + 1
				timeline.append([t, c])
		S.out.fx.clear()
		S.out.feed.clear()
		at = t
		if S.horde.over != 0:
			break
	print("     ended on tick %d, over = %d; sent: %s" % [at, S.horde.over, ", ".join(seen.keys().filter(func(k): return String(k).begins_with("horde_worn") or String(k).begins_with("horde_last") or String(k).begins_with("horde_down") or String(k).begins_with("horde_over")))])
	ok(S.horde.over == 2 and seen.has("horde_worn/half") and seen.has("horde_worn/quarter") and seen.has("horde_last/") and seen.has("horde_down/") and seen.has("horde_over/down"), "the body wore down by its stages to the last legs, the player went down, and the run ended (over = %d)" % S.horde.over)
	ok(int(heard.get("horde.worn", 0)) == 2 and int(heard.get("coop.brink", 0)) == 1 and int(heard.get("horde.down", 0)) == 2 and int(heard.get("horde.over", 0)) == 2, "and each was heard once: the two wear stages, the last legs, the fall (two layers) and the end (two layers) %s" % str(heard))
	_wav("horde-wear-down", timeline.filter(func(p): return int(p[0]) >= at - 60 * 12))
	SimCore.dispose(S)


## The cues that fired as a WAV, at the game's level (the limiter's +5 dB), no distance and no pan.
func _wav(name: String, timeline: Array) -> void:
	if out_dir == "" or timeline.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var from: int = int(timeline[0][0])
	var upto: int = mini(int(timeline[-1][0]), from + 60 * 40)
	var total: float = float(upto - from) / 60.0 + 1.0
	var mix := PackedFloat32Array()
	mix.resize(int(total * RATE))
	for p in timeline:
		var c = p[1]
		if int(p[0]) > upto or c.sound == "" or not bank.has_sound(c.sound):
			continue
		var src: PackedFloat32Array = bank.buffer(c.sound, c.variant)
		var step: float = float(bank.rate_of(c.sound)) * c.pitch / float(RATE)
		var g: float = AudioDsp.db_to_lin(c.gain_db + 5.0)
		var i: int = int(float(int(p[0]) - from) / 60.0 * RATE)
		var q: float = 0.0
		while i < mix.size() and q < float(src.size() - 1):
			mix[i] += lerpf(src[int(q)], src[int(q) + 1], q - floorf(q)) * g
			q += step
			i += 1
	var peak: float = linear_to_db(maxf(AudioDsp.peak(mix), 1e-6))
	if peak > -1.0:
		var k: float = AudioDsp.db_to_lin(-1.0 - peak)      # a crowd this dense is held under the master's ceiling by turning it all down, as the limiter would
		for i in range(mix.size()):
			mix[i] *= k
	var path: String = "%s/%s.wav" % [out_dir, name]
	var err: int = AudioDsp.to_wav(mix, RATE).save_to_wav(path)
	print("     wrote %s.wav: %.1f s, %d horde sounds, peak %.1f dB, error %d" % [name, total, timeline.size(), peak, err])
