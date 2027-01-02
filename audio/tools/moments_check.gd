extends SceneTree
## Do the moments make the sounds they should (audio/audio_moments.gd, data/moment_cues.json; docs/audio/first-play-sound.md)?
## Stages the sim's events by hand and, over seeded matches, checks the cues. The set is parked behind `enabled`; the test
## switches it on in memory only. From the repo root:
##   godot --headless --path . --script res://audio/tools/moments_check.gd
## Exit code 1 on any failure. No sound device is used.

var bank: AudioBank
var cues: AudioCues
var S: SimState
var fails: int = 0


func _initialize() -> void:
	bank = AudioBank.new()
	bank.chunk_force = 0      # this check is the moments' own set; the brawl pass's launch is chunk_check's
	cues = AudioCues.new(bank)
	cues.scene.cfg.wind["enabled"] = false      # this check counts its own set's cues; the wind loop is scene_check's
	_run.call_deferred()


func ok(cond: bool, msg: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", msg])
	if not cond:
		fails += 1


func ev(type: String, extra: Dictionary = {}) -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = type
	for k in extra:
		e.set(k, extra[k])
	return e


func cue(kind: String, text: String, actor: int, extra: Dictionary = {}) -> SimState.FxEvent:
	var e := ev("cue", extra)
	e.kind = kind
	e.text = text
	e.actor = float(actor)
	e.target = float(1 - actor)
	return e


func tick(t: int, events: Array) -> Array:
	S.tick = t
	S.T = float(t) / 60.0
	return cues.consume(S, events).filter(func(c): return c.music.is_empty())      # the rows read the sounds; the music rides on the same list (see _music_arm)


func sounds(list: Array) -> Array:
	return list.map(func(c): return c.sound if c.sound != "" else "(stop " + c.stop_group + ")")


func _run() -> void:
	S = SimCore.createSim()
	SimCore.newMatch(S, 4, {}, {"horde": false})      # one on one, whatever the build plays by default: a Pile-On has no K.O.
	S.fighters[0].x = 4000.0
	S.fighters[1].x = 4100.0
	var fx0: float = S.fighters[0].x
	var fx1: float = S.fighters[1].x
	var staged: Array = [
		cue("beam_charge", "start", 0), cue("beam_charge", "end", 0), cue("beam_fire", "", 0),
		ev("ko", {"winner": 0.0, "loser": 1.0}), ev("decisive", {"winner": 0.0, "loser": 1.0, "kind": "knockback"}),
		ev("launch", {"actor": 1.0, "target": 0.0}), ev("parry", {"actor": 0.0, "target": 1.0}),
		ev("shot_clash", {"x": 4050.0, "y": 100.0}), cue("arc_send", "meteor", 0), ev("crater", {"x": 4300.0, "y": 50.0, "energy": 20.0}),
	]

	print("1. switched off (in memory; main ships it ON since A-AUDIO-01): nothing")
	ok(cues.moments.enabled(), "the switch is ON in the data (Orb's build had it on)")
	cues.moments.cfg["enabled"] = false
	cues.reset(12)
	var n_off: int = 0
	for e in staged:
		var o: Array = tick(1000, [e])
		if e.type == "crater":
			n_off = o.size()          # the ordinary crater sound only
	ok(sounds(tick(1000, [staged[0], staged[1], staged[2], staged[3], staged[4], staged[5], staged[6], staged[7]])).is_empty(), "none of the eight events makes a cue")
	ok(n_off <= 1, "the crater alone makes the ordinary crater sound (%d)" % n_off)

	print("2. switched on: each moment")
	cues.moments.cfg["enabled"] = true
	cues.reset(12)
	var o1: Array = tick(1000, [staged[0]])
	ok(sounds(o1) == ["energy.gather"] and o1[0].group == "beamcharge.0" and absf(o1[0].x - fx0) < 0.01, "a beam's charge: a gather at the shooter, in its own group (%s)" % [sounds(o1)])
	var o2: Array = tick(1030, [staged[1]])
	ok(o2.size() == 1 and o2[0].stop_group == "beamcharge.0" and o2[0].sound == "", "the charge's end cuts it")
	var o3: Array = tick(1040, [staged[2]])
	ok(sounds(o3) == ["energy.blast", "impact.heavy"] and absf(o3[0].x - fx0) < 0.01 and o3[0].pitch < 1.0, "the beam leaving: the blast and a heavy under it, low, at the shooter (%s)" % [sounds(o3)])
	S.game.ko = S.fighters[1]      # the state a ko event comes with; it stands until section 3
	S.game.koT = 0.0
	var o4: Array = tick(1100, [staged[3]])
	ok(sounds(o4) == ["impact.heavy", "impact.crater"] and absf(o4[0].x - fx1) < 0.01 and o4[0].pitch <= 0.6, "a KO: a heavy hit at about half speed and a crater under it, at the loser (%s)" % [sounds(o4)])
	var o5: Array = tick(1100, [staged[4]])
	ok(sounds(o5) == ["impact.heavy"] and o5[0].gain_db < 0.0, "a decisive knockback: a heavy thump under the blow")
	ok(tick(1100, [ev("decisive", {"winner": 0.0, "loser": 1.0, "kind": "launch"})]).is_empty() and tick(1100, [ev("decisive", {"winner": 0.0, "loser": 1.0, "kind": "beam_clash"})]).is_empty(), "a decisive launch and beam clash add nothing (the launch's whoosh and the struggle's lock are theirs)")
	var o6: Array = tick(1110, [staged[5]])
	ok(sounds(o6) == ["rush.whoosh"] and absf(o6[0].x - fx1) < 0.01, "a launch: the whoosh at the sent body, not the launcher")
	ok(sounds(tick(1120, [staged[6]])) == ["impact.absorbed"], "a parry: the absorbed hit")
	var o7: Array = tick(1120, [staged[7]])
	ok(sounds(o7) == ["impact.guard"] and absf(o7[0].x - 4050.0) < 40.0, "two bolts meeting: a guard thud at the meeting point")

	print("3. the meteor's landing")
	S.game.ko = null
	cues.reset(12)
	var m0: Array = tick(2000, [staged[8]])
	ok(m0.is_empty(), "the send is silent and so is the flight (the silence before the landing is kept)")
	var small: Array = tick(2100, [ev("crater", {"x": 4300.0, "y": 50.0, "energy": 1.0})])
	ok(sounds(small).filter(func(s): return s == "impact.heavy").is_empty(), "a small crater in flight is not the landing")
	var m1: Array = tick(2300, [ev("crater", {"x": 4300.0, "y": 50.0, "energy": 20.0})])
	var s1: Array = sounds(m1)
	ok(s1.count("impact.crater") == 2 and s1.count("impact.heavy") == 1, "the landing: the ordinary crater, and the meteor's crater and heavy layered on it (%s)" % [s1])
	var deep: bool = false
	var loud: bool = false
	for c in m1:
		if c.cls == "moment.meteor" and c.sound == "impact.crater":
			deep = c.pitch <= 0.55
			loud = c.gain_db >= 2.0
	ok(deep and loud, "the meteor's crater is as low and as loud as the cue limits allow (pitch 0.5, +3 dB)")
	var m2: Array = tick(2310, [ev("crater", {"x": 4300.0, "y": 50.0, "energy": 20.0})])
	ok(sounds(m2).count("impact.heavy") == 0, "once: the next big crater is an ordinary one")
	cues.reset(12)
	tick(3000, [staged[8]])
	var late: Array = tick(3000 + 1600, [ev("crater", {"x": 4300.0, "y": 50.0, "energy": 20.0})])
	ok(sounds(late).count("impact.heavy") == 0, "past the window it is not the meteor's")

	print("4. seeded matches, the set on: every cue is valid and each moment sounds as often as it happens")
	var all_ok: bool = true
	var why: String = ""
	var fires: int = 0
	var fire_cues: int = 0
	var kos: int = 0
	var ko_cues: int = 0
	var ko_cuts: int = 0
	var launches: int = 0
	var launch_cues: int = 0
	var meteors: int = 0
	for sd in [301, 302, 303, 304]:
		var M := SimCore.createSim()
		SimCore.newMatch(M, sd, {}, {"horde": false})
		var cm := AudioCues.new(bank)
		cm.scene.cfg.wind["enabled"] = false      # this check counts its own set's cues; the wind loop is scene_check's
		cm.moments.cfg["enabled"] = true
		cm.reset(sd)
		var t: int = 0
		while t < 3600 and not (M.game.ko != null and M.game.koT > 3.0):
			SimCore.step(M)
			var out: Array = cm.consume(M, M.out.fx)
			for e in M.out.fx:
				if e.type == "cue" and e.kind == "beam_fire":
					fires += 1
				elif e.type == "ko":
					kos += 1
				elif e.type == "launch":
					launches += 1
				elif e.type == "cue" and e.kind == "arc_send" and e.text == "meteor":
					meteors += 1
			for c in out:
				if c.stop_group.begins_with("ko."):
					ko_cuts += 1
				if c.cls == "moment.fire" and c.sound == "energy.blast":
					fire_cues += 1
				elif c.cls == "moment.ko" and c.sound == "impact.heavy":
					ko_cues += 1
				elif c.cls == "moment.launch":
					launch_cues += 1
				if c.sound == "":
					continue
				if not bank.has_sound(c.sound):
					all_ok = false
					why = "no such sound " + c.sound
				elif c.variant < 0 or c.variant >= bank.variants(c.sound):
					all_ok = false
					why = "variant out of range for " + c.sound
				elif not (is_finite(c.gain_db) and is_finite(c.pitch) and is_finite(c.x) and is_finite(c.y)) or c.pitch < 0.4 or c.pitch > 2.0 or c.gain_db < (-40.0 if (c.loop or c.ambient or c.update or c.cls.begins_with("build.") or c.cls == "body.hit") else -20.0) or c.gain_db > 8.0:      # a struggle bed (and its updates) sits well under the hits: tug_cues.json bed.hi runs from -28 to -10 dB on purpose, and up to +5 semitones; a slow body against a house goes down to -39 on purpose (scene_cues.json body)
					all_ok = false
					why = "number out of range for %s: gain %.1f pitch %.2f" % [c.sound, c.gain_db, c.pitch]
			M.out.fx.clear()
			M.out.feed.clear()
			t += 1
		SimCore.dispose(M)
	ok(all_ok, "every cue names a bank sound with finite, in-range numbers %s" % why)
	ok(fire_cues == fires, "one blast for each beam fired (%d, %d)" % [fire_cues, fires])
	ok(ko_cues == kos, "one KO hit for each KO (%d, %d)" % [ko_cues, kos])
	ok(ko_cuts == 0, "and on one PC no K.O. is ever cut (%d)" % ko_cuts)
	ok(launch_cues == launches, "one whoosh for each launch (%d, %d)" % [launch_cues, launches])
	print("     (%d meteor sends in these matches)" % meteors)

	await _ko_two_pcs()
	_music_arm()
	print("\nmoments check %s" % ["passed" if fails == 0 else "FAILED (%d)" % fails])
	quit(0 if fails == 0 else 1)


## Which sounds are on a voice after these cues are played, in the order of the pool.
func _on_voices(v: AudioVoices, list: Array) -> Array:
	for c in list:
		v.play(c, S.fighters[1].x, 1.0)
	var got: Array = []
	for i in range(v._pool.size()):
		if v._busy(i):
			for name in ["impact.heavy", "impact.crater"]:
				for n in range(bank.variants(name)):
					if v._pool[i].stream == bank.stream(name, n):
						got.append(name)
	return got


func _voices() -> AudioVoices:
	var v := AudioVoices.new(bank)
	root.add_child(v)
	return v


func _ko_cues(list: Array) -> Array:
	return list.filter(func(c): return c.cls == "moment.ko")


func _fields(c) -> Array:
	return [c.sound, c.variant, c.x, c.y, c.gain_db, c.pitch, c.priority, c.bus, c.cls, c.cap, c.caption, c.muffled]


## The K.O. thud with two PCs: at once, its tail faded if the K.O. is taken back, and from the state if only a re-run had it.
func _ko_two_pcs() -> void:
	print("5. the K.O. thud: one PC as it was; two PCs, taken back or only in the re-run")
	var rule: Dictionary = cues.moments.cfg.ko
	S.game.ko = null
	cues.moments.cfg["enabled"] = true

	cues.reset(21)                             # one PC: the event and the state come on the same tick
	S.game.ko = S.fighters[1]
	S.game.koT = 0.0
	var now: Array = _ko_cues(tick(5000, [ev("ko", {"winner": 0.0, "loser": 1.0})]))
	var was := AudioCues.new(bank)             # the thud as it was: the rule's layers, nothing added, from the same draws
	was.reset(21)
	S.tick = 5000
	var old: Array = []
	was.moments._layers(S, rule, Vector2(S.fighters[1].x, S.fighters[1].y), old)
	var same: bool = now.size() == old.size() and now.size() == 2
	for i in range(mini(now.size(), old.size())):
		same = same and _fields(now[i]) == _fields(old[i])
	var later: int = 0
	for t in range(300):
		S.game.koT += 1.0 / 60.0
		later += tick(5001 + t, []).filter(func(c): return c.cls == "moment.ko" or c.stop_group.begins_with("ko.")).size()
	ok(same and later == 0, "an ordinary K.O. on one PC: the same two sounds, level and pitch as it was, once, never cut (%d more)" % later)
	var va: AudioVoices = _voices()
	var vb: AudioVoices = _voices()
	await process_frame
	var heard: Array = _on_voices(va, now)
	var before: Array = _on_voices(vb, old)
	ok(not heard.is_empty() and heard == before, "and on the voices it is what it was (%s, %s)" % [heard, before])

	cues.reset(22)                             # taken back
	S.game.ko = S.fighters[1]
	S.game.koT = 0.0
	var thud: Array = tick(6000, [ev("ko", {"winner": 0.0, "loser": 1.0})])
	var vc: AudioVoices = _voices()
	var vd: AudioVoices = _voices()      # the control: the same thud, never cut
	await process_frame
	_on_voices(vc, _ko_cues(thud))
	_on_voices(vd, _ko_cues(thud))
	S.game.ko = null
	var cut: Array = tick(6008, []).filter(func(c): return c.stop_group.begins_with("ko."))
	ok(_ko_cues(thud).size() == 2 and cut.size() == 2 and cut[0].fade_ms == int(rule.retract_ms), "a K.O. taken back: the thud played at once, then both layers told to fade over %d ms (%d)" % [int(rule.retract_ms), cut.size()])
	ok(tick(6009, []).filter(func(c): return c.stop_group.begins_with("ko.")).is_empty(), "told once")
	var left: Array = _on_voices(vc, cut)
	await create_timer(float(rule.retract_ms) / 1000.0 + 0.2).timeout
	left = _on_voices(vc, [])
	var kept: Array = _on_voices(vd, [])
	ok(left.is_empty() and not kept.is_empty(), "and on the voices the tail is gone, where the same thud left alone still sounds (%s, %s)" % [left, kept])

	cues.reset(23)                             # only the re-run had it: the state, and no event
	S.game.ko = S.fighters[1]
	S.game.koT = 0.1
	var late: Array = _ko_cues(tick(7000, []))
	var again: int = 0
	for t in range(100):
		again += _ko_cues(tick(7001 + t, [])).size()
	ok(late.size() == 2 and absf(late[0].x - S.fighters[1].x) < 0.01 and again == 0, "a K.O. with no event is played from the state, once, at the loser (%d, %d more)" % [late.size(), again])
	cues.reset(24)
	S.game.koT = float(rule.late_s) + 0.1
	ok(_ko_cues(tick(8000, [])).is_empty(), "an old K.O. found in the state is not played")
	cues.reset(25)
	S.game.koT = 0.0
	tick(9000, [ev("ko", {"winner": 0.0, "loser": 1.0})])
	S.game.ko = null                           # long after (2v2's rejoin clears it): not a take-back
	ok(tick(9000 + int(rule.takeback_ticks) + 1, []).filter(func(c): return c.stop_group.begins_with("ko.")).is_empty(), "a K.O. cleared after %d ticks cuts nothing" % int(rule.takeback_ticks))
	for v in [va, vb, vc, vd]:
		v.queue_free()


## Orb plays with the music on (data/music.json, a trial row), and its cues (AudioScore: `music`, no sound of their own) ride on the same list as the
## sounds. The rows above read the list without them (tick()); this row says that is all the music changes: the same tick with the music on and off gives
## the same sounds in the same order, and the music on adds its cues, at least one (the start sting).
func _music_arm() -> void:
	var d := SimState.FxEvent.new()
	d.type = "damage"
	d.attacker = 0.0
	d.victim = 1.0
	d.kind = "light"
	d.amount = 30.0
	d.region = "core"
	d.x = S.fighters[1].x
	d.y = S.fighters[1].y
	var off := AudioCues.new(bank)
	off.scene.cfg.wind["enabled"] = false
	off.score.force = 0
	off.reset(31)
	var on := AudioCues.new(bank)
	on.scene.cfg.wind["enabled"] = false
	on.score.force = 1
	on.reset(31)
	S.tick = 90000
	var a: Array = off.consume(S, [d])
	S.tick = 90000
	var b: Array = on.consume(S, [d])
	var rest: Array = b.filter(func(c): return c.music.is_empty())
	var same: bool = a.size() == rest.size() and not a.is_empty()
	for i in range(mini(a.size(), rest.size())):
		same = same and a[i].sound == rest[i].sound and is_equal_approx(a[i].gain_db, rest[i].gain_db) and is_equal_approx(a[i].pitch, rest[i].pitch) and a[i].cls == rest[i].cls
	ok(same and b.size() > rest.size() and a.all(func(c): return c.music.is_empty()), "with the music on, the same tick gives the same sounds and only the music's cues more (%d sounds, %d music cues)" % [rest.size(), b.size() - rest.size()])
