extends SceneTree
## The horde's sounds (docs/audio/horde-sounds.md; audio/audio_horde.gd; the cues are Encounter's, sim/director/horde.gd).
##   bash tools/godot-run.sh --path . --script res://audio/tools/horde_sound_check.gd [-- --out=DIR]
## In any build: the four new sounds render and sit at their levels, every one of the horde's cues has a sound or a reason to be silent
## (the contract below), every layer names a sound the bank has, a body's fall is heard once, the rules bend by kind and weight as
## written, and with the file's `enabled` false nothing plays. In a build with the horde (its data file in) it also plays a real horde
## match and checks that every horde cue the sim sends is in the data, that waves, arrivals, falls and the rest are heard, that nothing
## else plays, and that the sim is the same with the sound read or not. --out=DIR (the horde only) writes the moments as WAVs, mixed
## from the cues that fired at the game's level. The last line is the verdict.

const RATE: int = 24000
const NEW_IDS: Array = ["horde.wave", "horde.heart", "horde.down", "horde.up"]
## The EP's list, with every text each cue carries (from sim/director/horde.gd): [cue, texts]. "" is a cue with no text.
const CONTRACT: Array = [
	["horde_wave", [""]], ["horde_arrive", ["fodder", "bruiser", "speedster"]], ["horde_wind", [""]], ["horde_pack", ["hit", "guarded", "miss", "dodged", "blocked"]],
	["horde_blow", ["start", "air", "whiff", "off"]], ["horde_fall", ["dropped", "sent", "launched"]], ["horde_worn", ["half", "quarter"]], ["horde_last", [""]],
	["horde_down", [""]], ["horde_up", [""]], ["horde_join", ["fresh", "back"]], ["horde_leave", [""]], ["horde_rest", [""]], ["horde_lone", [""]],
	["horde_over", ["cleared", "down", "time"]],
]
var failed: int = 0
var bank: AudioBank
var out_dir: String = ""


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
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
	_off()
	if horde:
		_real()
		_passive()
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
			if r.has("silent") != (n == 0):
				gaps.append("%s \"%s\": %s but %d cues" % [row[0], text, "silent" if r.has("silent") else "sounding", n])
	ok(gaps.is_empty(), "every cue of the contract (%d of them, %d texts) is a sound or a named silence, and does what its rule says %s" % [CONTRACT.size(), heard.size(), ", ".join(gaps)])
	var quiet: Array = []
	for k in heard:
		if int(heard[k]) == 0:
			quiet.append(k)
	quiet.sort()
	print("     silent on purpose: " + ", ".join(quiet))
	ok(_heard(ac, S, _event(S, 0, "horde_unknown", "x")).is_empty(), "a horde cue the data does not know makes no sound (and the real match below fails the check if it ever sends one)")

	var plain: Array = _heard(ac, S, _event(S, 0, "horde_wind", "A"))
	var behind: Array = _heard(ac, S, _event(S, 0, "horde_wind", "A", "behind"))
	ok(plain.size() == 1 and behind.size() == 2 and behind[0].gain_db > plain[0].gain_db + 4.0 and behind[0].pitch < plain[0].pitch and behind[0].cls == "horde.behind" and int(behind[0].priority) > int(plain[0].priority), "a wind-up from behind is louder (%.1f over %.1f dB), lower and doubled, and ranks higher" % [behind[0].gain_db, plain[0].gain_db])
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
