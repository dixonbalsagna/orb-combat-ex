extends SceneTree
## The friends' build sounds (docs/audio/friends-sound.md; audio/audio_scene.gd, AudioVoices.ui, data/scene_cues.json): the new
## sounds render and are not silent or clipped; the wind starts quiet, fades up, keeps moving and stands down when the biome beds
## are on; building events become one cue a kind a tick; a collapse waits for its ripple; the menu call plays; switched off, the
## cues are exactly what they were. Staged events and seeded matches; no sound device. From the repo root:
##   godot --headless --path . --script res://audio/tools/scene_check.gd
## Exit code 1 on a failure.

var bank: AudioBank
var fails: int = 0


class Ev:
	var type: String = ""
	var x: float = 0.0
	var y: float = 0.0
	var h: float = 0.0
	var depth: float = 0.0
	var delay: float = 0.0
	var n: float = 0.0
	var target: float = -1.0
	var attacker: float = -1.0
	var source: String = ""
	var victim: float = -1.0
	var kind: String = ""
	var to: float = 0.0
	var outcome: String = ""
	var amount: float = 0.0
	var text: String = ""          # building_hit of SimMeet: the outcome (glance, through, embed, bounce, stop)
	var k: float = 0.0             # ... the speed into the face
	var spd: float = 0.0           # ... the body's whole speed
	var spdOut: float = 0.0
	var cls: int = -1              # ... the building's class; -1 is an older building_hit
	var actor: float = -1.0
	var b: float = 0.0
	var dur: float = 0.0           # ... an embed's hold


func _initialize() -> void:
	bank = AudioBank.new()
	_run.call_deferred()


func ok(cond: bool, msg: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", msg])
	if not cond:
		fails += 1


func ev(type: String, x: float, more: Dictionary = {}) -> Ev:
	var e := Ev.new()
	e.type = type
	e.x = x
	for k in more:
		e.set(k, more[k])
	return e


func scene_cues(M: SimState, cm: AudioCues, events: Array) -> Array:
	var out: Array = []
	cm.scene.consume(M, events, out)
	return out


func _run() -> void:
	print("1. the new sounds")
	var ids: Array = []
	for k in bank.scene.sounds:
		ids.append(String(k))
	ids.append("amb.wind")
	var bad: PackedStringArray = PackedStringArray()
	var ms: float = 0.0
	for id in ids:
		for v in range(bank.variants(id)):
			var b: PackedFloat32Array = bank.buffer(id, v)
			bank.stream(id, v)
			ms += float(bank.render_ms.get("%s#%d" % [id, v], 0.0))
			var peak: float = 0.0
			for s in b:
				peak = maxf(peak, absf(s))
			var secs: float = float(b.size()) / bank.rate_of(id)
			if peak < 0.05 or peak > 0.99 or secs <= 0.02 or secs > 12.0:
				bad.append("%s#%d peak %.2f %.2f s" % [id, v, peak, secs])
	ok(bad.is_empty(), "%d sounds render, none silent or clipped (%.0f ms to render) %s" % [ids.size(), ms, ", ".join(bad)])
	ok(bank.ids().has("build.fall") and bank.ids().has("ui.move") and bank.extra_ids().has("amb.wind"), "the warm-up renders them ahead of a match")

	var M := SimCore.createSim()
	SimCore.newMatch(M, 7, {}, {"horde": false})      # a duel: the wind and the buildings are read from fighter 0's place
	var here: float = M.fighters[0].x

	print("2. the wind")
	var cm := AudioCues.new(bank)
	cm.reset(7)
	ok(cm.scene.wind_enabled(), "the wind is on in the data")
	var first: Array = scene_cues(M, cm, [])
	ok(first.size() == 2 and first[0].loop and first[0].ambient and first[0].gain_db <= -39.0 and first[1].update and first[1].gain_db > -20.0 and first[1].gain_db < 0.0,
		"one loop, started at %.0f dB and faded to %.0f dB" % [first[0].gain_db if first.size() > 0 else 0.0, first[1].gain_db if first.size() > 1 else 0.0])
	ok(first.size() == 2 and first[0].ttl_ms == AudioCues.LOOP_TTL_MS, "it is a loop that must be kept fed: a held or left game fades it (audio/tools/leave_check.gd)")
	var ups: int = 0
	var starts: int = 0
	var quiet_db: float = 0.0
	var loud_db: float = 0.0
	for t in range(600):
		M.tick += 1
		var evs: Array = []
		if t >= 300 and t % 10 == 0:
			evs.append(ev("damage", here, {"amount": 60.0}))
		for c in scene_cues(M, cm, evs):
			if c.group != "wind" or c.feed:
				continue
			if c.update:
				ups += 1
				if t < 300:
					loud_db = c.gain_db
				else:
					quiet_db = c.gain_db
			else:
				starts += 1
	ok(starts == 0 and ups >= 20 and quiet_db < loud_db - 3.0, "it keeps one voice, moves %d times in 10 s, and drops from %.0f to %.0f dB while blows land" % [ups, loud_db, quiet_db])
	cm.world.cfg["enabled"] = true
	ok(not cm.scene.wind_enabled(), "with the biome beds on, the wind stands down")
	cm.world.cfg["enabled"] = false

	print("3. the buildings")
	cm.reset(7)
	cm.scene.cfg.wind["enabled"] = false
	M.tick = 1000
	var burst: Array = []
	for i in range(19):
		burst.append(ev("building_stage", here + 40.0 * i, {"to": 3.0, "h": 120.0}))
	for i in range(5):
		burst.append(ev("building_stage", here + 40.0 * i, {"to": 1.0, "h": 400.0}))
	var cs: Array = scene_cues(M, cm, burst)
	var names: Array = []
	for c in cs:
		names.append(c.sound)
	ok(cs.size() == 2 and names.has("build.crack") and names.has("build.glass"), "24 stage events in one tick make 2 cues: %s" % str(names))
	var again: Array = scene_cues(M, cm, burst)
	ok(again.is_empty(), "the same again the next tick makes none (a short wait for each kind)")
	M.tick += 60
	cs = scene_cues(M, cm, [ev("building_hit", here, {"h": 300.0, "outcome": "punch"}), ev("floor_hit", here, {"outcome": "dent"}), ev("floors_fall", here, {"n": 6.0})])
	names = []
	for c in cs:
		names.append(c.sound)
	ok(cs.size() == 2 and names.has("build.hit") and names.has("build.floors"), "a blow into a building and a stack falling: %s" % str(names))
	M.tick += 60
	var now: Array = scene_cues(M, cm, [ev("building_fall", here, {"depth": 900.0, "delay": 0.5, "n": 1.0})])
	var early: int = 0
	var landed: Array = []
	for t in range(40):
		M.tick += 1
		var got: Array = scene_cues(M, cm, [])
		if got.size() > 0 and t < 28:
			early += 1
		landed.append_array(got)
	ok(now.is_empty() and early == 0 and landed.size() == 1 and landed[0].sound == "build.fall" and landed[0].pitch < 0.95,
		"a tall collapse sounds after its half-second ripple, lower for its height (pitch %.2f)" % (landed[0].pitch if landed.size() > 0 else 0.0))

	print("4. the menu")
	var vo := AudioVoices.new(bank)
	root.add_child(vo)
	await process_frame
	var p0: int = vo.played
	var m_ok: bool = AudioVoices.ui("move") and AudioVoices.ui("confirm") and AudioVoices.ui("back")
	ok(m_ok and vo.played == p0 + 3, "move, confirm and back each take a voice")
	ok(not AudioVoices.ui("enabled") and not AudioVoices.ui("nothing"), "a name that is not a menu sound plays nothing")
	vo.bank.scene.menu["enabled"] = false
	ok(not AudioVoices.ui("move"), "switched off in the data, the call does nothing")
	vo.bank.scene.menu["enabled"] = true
	var lim: int = AudioVoices._effect_index(0, "AudioEffectHardLimiter")
	ok(lim >= 0 and AudioVoices._effect_index(0, "AudioEffectLimiter") == -1, "the master has the look-ahead limiter and not the old one")
	vo.queue_free()
	SimCore.dispose(M)

	print("5. seeded matches")
	var counts: Dictionary = {}
	var per_s_max: int = 0
	var changed: String = ""
	var total: int = 0
	for sd in [301, 303, 305]:
		var A := SimCore.createSim()
		SimCore.newMatch(A, sd, {}, {"power": true, "dash": true, "horde": false})      # duels: the buildings' counts are a one-on-one fight's
		var on := AudioCues.new(bank)
		on.reset(sd)
		var off := AudioCues.new(bank)
		off.reset(sd)
		off.scene.cfg.wind["enabled"] = false
		off.scene.cfg.buildings["enabled"] = false
		var window: Array = []
		for t in range(3600):
			SimCore.step(A)
			var a_out: Array = on.consume(A, A.out.fx)
			var b_out: Array = off.consume(A, A.out.fx)
			for c in a_out:
				if c.sound.begins_with("build."):
					counts[c.sound] = int(counts.get(c.sound, 0)) + 1
					window.append(t)
					total += 1
			while not window.is_empty() and window[0] <= t - 60:
				window.pop_front()
			per_s_max = maxi(per_s_max, window.size())
			for c in b_out:
				if c.sound.begins_with("build.") or c.sound == "amb.wind":
					changed = "a scene cue with the switches off"
			A.out.fx.clear()
			A.out.feed.clear()
		SimCore.dispose(A)
	ok(changed == "", "switched off, no wind and no building cue is made %s" % changed)
	ok(per_s_max <= 8, "at most %d building cues in any one second; over 3 minutes of matches: %s" % [per_s_max, str(counts) if total > 0 else "none (no building was touched)"])
	_bodies()
	_body_hits()
	print("\nscene check %s" % ("FAILED (%d)" % fails if fails > 0 else "passed"))
	quit(1 if fails > 0 else 0)


# ---- a sent body hits another body (Simulation's event body_hit, mostly staged by hand here; docs/audio/body-hit.md)

func _body_hits() -> void:
	var M: SimState = SimCore.createSim()
	SimCore.newMatch(M, 21, {"p1": false, "p2": false}, {"horde": false})
	M.tick = 100
	var cm := AudioCues.new(bank)
	var R: Dictionary = cm.scene.cfg.get("body_hit", {})
	ok(not R.is_empty() and bool(R.enabled) and bank.has_sound(String(R.get("sound", ""))), "the thud is on in the data, so the body hits' own switch brings it (no second switch to forget)")
	var hit := func(spd: float, actor: int = 0, target: int = 1) -> Ev: return ev("body_hit", M.fighters[0].x, {"amount": spd, "actor": float(actor), "target": float(target), "y": M.fighters[0].y})
	var thuds := func(events: Array, later: int = 100) -> Array:
		M.tick += later
		return cm.consume(M, events).filter(func(c): return c.sound == "body.hit")
	var hurt := func(who: int, kind: String) -> Ev: return ev("damage", M.fighters[who].x, {"amount": 12.0, "victim": float(who), "actor": -1.0, "kind": kind, "y": M.fighters[who].y})
	var fists := func(events: Array) -> int:
		M.tick += 100
		return cm.consume(M, events).filter(func(c): return String(c.sound).begins_with("impact.")).size()
	R["enabled"] = false
	ok(thuds.call([hit.call(1500.0)]).is_empty() and fists.call([hit.call(1500.0), hurt.call(1, "impact")]) == 1, "switched off: no thud, and the landing damage sounds as it did")
	R["enabled"] = true
	var at: Array = [thuds.call([hit.call(600.0)]), thuds.call([hit.call(1500.0)]), thuds.call([hit.call(3500.0)])]
	var one: bool = at.all(func(a): return a.size() == 1 and a[0].cls == "body.hit")
	ok(one and at[0][0].gain_db < at[1][0].gain_db - 3.0 and at[1][0].gain_db < at[2][0].gain_db - 1.5 and at[2][0].pitch < at[0][0].pitch - 0.08, "one thud a hit, louder and lower with the closing speed (%s)" % ", ".join(at.map(func(a): return "%.1f dB x%.2f" % [a[0].gain_db, a[0].pitch] if a.size() > 0 else "-")))
	var graze: Array = thuds.call([hit.call(60.0)])
	ok(graze.size() == 1 and graze[0].gain_db < at[0][0].gain_db - 1.0 and fists.call([hit.call(60.0), hurt.call(1, "impact")]) == 0, "a graze that counted is the quietest thud, never a punch (%s)" % ("%.1f dB" % graze[0].gain_db if graze.size() > 0 else "-"))
	var crowd: Array = thuds.call([hit.call(900.0, 2), hit.call(1400.0, 3), hit.call(2000.0, 4), hit.call(700.0, 5)])
	ok(crowd.size() == 2 and crowd[0].gain_db > crowd[1].gain_db, "four in one tick are two, the fastest first (%d)" % crowd.size())
	var run: Array = [thuds.call([hit.call(1500.0)]), thuds.call([hit.call(1500.0, 0, 2)], 6), thuds.call([hit.call(1500.0, 0, 3)], 6), thuds.call([hit.call(1500.0)], 90)]
	ok(run.all(func(a): return a.size() == 1) and run[1][0].gain_db < run[0][0].gain_db - 1.5 and run[2][0].gain_db < run[1][0].gain_db - 1.5 and run[2][0].pitch < run[0][0].pitch - 0.05 and absf(run[3][0].gain_db - run[0][0].gain_db) < 2.0, "one body bowling on is quieter and lower each time, and whole again in its next flight (%s)" % ", ".join(run.map(func(a): return "%.1f" % a[0].gain_db if a.size() > 0 else "-")))
	var chain: Array = [thuds.call([hit.call(1500.0, 5, 6)]), thuds.call([hit.call(1500.0, 6, 7)], 6)]
	ok(chain[0].size() == 1 and chain[1].size() == 1 and chain[1][0].gain_db < chain[0][0].gain_db - 1.5, "the body it struck carries the count on, so a chain steps down too")
	thuds.call([hit.call(1500.0, 2)])
	var moved: Array = thuds.call([ev("cue", 0.0, {"kind": "horde_carry", "actor": 4.0, "text": "2"}), hit.call(1500.0, 4)], 6)
	ok(moved.size() == 1 and moved[0].gain_db < run[0][0].gain_db - 1.5, "a pack body that changes slot mid-flight keeps its count")
	ok(fists.call([hit.call(1500.0), hurt.call(1, "impact")]) == 0 and fists.call([hit.call(1500.0), hurt.call(0, "impact")]) == 1 and fists.call([hit.call(1500.0), hurt.call(1, "light")]) == 1 and fists.call([hurt.call(1, "impact")]) == 1, "the struck body's landing damage that tick makes no fist sound; anyone else's, a blow, and the next tick's do")
	# the sim's own event and the struck body's damage, as the two arrive
	M.tick += 100
	M.out.fx.clear()
	SimFx.bodyHit(M, 0, 1, M.fighters[1].x, M.fighters[1].y, 0.0, 1200.0, 0, "")
	SimFx.damage(M, M.fighters[1], M.fighters[0], 12.0, "", "impact", "", false)
	var real: Array = cm.consume(M, M.out.fx.duplicate())
	ok(real.filter(func(c): return c.sound == "body.hit").size() == 1 and not real.any(func(c): return String(c.sound).begins_with("impact.")), "the sim's own body_hit: one thud and no punch")
	M.out.fx.clear()
	SimCore.dispose(M)


# ---- a sent body meets a building (SimMeet's building_hit; docs/audio/building-impact-plan.md)

func _meet(how: String, cls: int, spd: float, k: float = -1.0, n: int = 0, dur: float = 0.0, actor: int = 0) -> Ev:
	return ev("building_hit", 0.0, {"text": how, "cls": cls, "spd": spd, "k": spd if k < 0.0 else k, "n": n, "dur": dur, "actor": float(actor), "y": 0.0})


func _sounds(cs: Array) -> String:
	var n: PackedStringArray = []
	for c in cs:
		if c.group != "wind":
			n.append(String(c.sound))
	n.sort()
	return " ".join(n)


func _bodies() -> void:
	print("6. a body meets a building")
	var M := SimCore.createSim()
	SimCore.newMatch(M, 7, {}, {"horde": false})
	var B: Dictionary = bank.scene.body
	for id in ["build.through", "build.embed", "build.scrape", "build.timber", "build.slab", "build.steel"]:
		var peak: float = 0.0
		var secs: float = 0.0
		for v in range(bank.variants(id)):
			var buf: PackedFloat32Array = bank.buffer(id, v)
			peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
			secs = float(buf.size()) / bank.rate_of(id)
		ok(peak > -12.0 and peak <= 0.0 and secs >= 0.2 and secs <= 1.2 and bank.ids().has(id), "%-14s renders: %.2f s, loudest %.1f dB, warmed" % [id, secs, peak])
	var want: Dictionary = {"through": "build.hit build.slab build.through rush.whoosh", "embed": "build.crack build.embed build.slab", "bounce": "build.hit build.slab impact.heavy", "glance": "build.hit build.scrape", "stop": "build.slab impact.heavy"}
	var cm := AudioCues.new(bank)
	cm.reset(7)
	var shape: PackedStringArray = []
	var t: int = 100
	for how in want:
		M.tick = t
		t += 100
		var got: String = _sounds(scene_cues(M, cm, [_meet(how, 1, 1800.0, -1.0, 1)]))
		if got != String(want[how]):
			shape.append("%s: %s" % [how, got])
	ok(shape.is_empty(), "each outcome is its own mix: through a crash, a tearing crash and a rush; embed a deep thump and a crack; bounce a thud and a dull crash; glance a scrape and a light crash; stop one low thud %s" % ", ".join(shape))
	M.tick = 1000
	var house: Array = scene_cues(M, cm, [_meet("through", 0, 1800.0, -1.0, 1)])
	M.tick = 1100
	var tall: Array = scene_cues(M, cm, [_meet("through", 2, 1800.0, -1.0, 1)])
	var crash0: Array = house.filter(func(c): return c.sound == "build.hit")
	var crash2: Array = tall.filter(func(c): return c.sound == "build.hit")
	ok(crash0.size() == 1 and crash2.size() == 1 and crash2[0].gain_db > crash0[0].gain_db + 2.0 and crash2[0].pitch < crash0[0].pitch * 0.85, "a tall tower's crash is bigger and lower than a house's (%.1f dB at x%.2f against %.1f dB at x%.2f)" % [crash2[0].gain_db, crash2[0].pitch, crash0[0].gain_db, crash0[0].pitch] if crash0.size() == 1 and crash2.size() == 1 else "one crash each")
	var lv: Array = []
	for sp in [750.0, 1500.0, 3000.0, 12000.0, 100.0]:
		M.tick += 100
		var c: Array = scene_cues(M, cm, [_meet("through", 1, sp, -1.0, 1)]).filter(func(c): return c.sound == "build.hit")
		lv.append(c[0].gain_db if c.size() == 1 else -99.0)
	var spread: float = 2.0      # (every cue carries a small random spread in level)
	ok(absf(lv[1] - lv[0] - float(B.db_per_doubling)) < spread and absf(lv[2] - lv[1] - float(B.db_per_doubling)) < spread and absf(lv[3] - lv[1] - float(B.speed_db_max)) < spread and absf(lv[4] - lv[1] - float(B.speed_db_min)) < spread, "a crash rises %.0f dB for each doubling of the speed, held between %.0f and +%.0f dB (%.1f, %.1f, %.1f, %.1f, %.1f)" % [float(B.db_per_doubling), float(B.speed_db_min), float(B.speed_db_max), lv[0], lv[1], lv[2], lv[3], lv[4]])
	M.tick += 100
	var run1: Array = scene_cues(M, cm, [_meet("through", 1, 3000.0, -1.0, 1)])
	M.tick += 10
	var second = _meet("through", 1, 1800.0, -1.0, 2)
	second.b = 2.0      # (a run goes through different buildings: each is its own contact)
	var run2: Array = scene_cues(M, cm, [second])
	M.tick += 10
	var third = _meet("through", 1, 900.0, -1.0, 3)
	third.b = 3.0
	var run3: Array = scene_cues(M, cm, [third])
	var r1: float = run1.filter(func(c): return c.sound == "build.hit")[0].gain_db
	var r2: float = run2.filter(func(c): return c.sound == "build.hit")[0].gain_db
	var r3: float = run3.filter(func(c): return c.sound == "build.hit")[0].gain_db
	ok(run1.any(func(c): return c.sound == "rush.whoosh") and not run2.any(func(c): return c.sound == "rush.whoosh") and not run3.any(func(c): return c.sound == "rush.whoosh") and r1 > r2 - 1.0 and r2 > r3 - 1.0 and r1 > r3, "a run of three buildings has one rush, at the first, and each crash is quieter as the body slows (%.1f, %.1f, %.1f dB)" % [r1, r2, r3])
	M.tick += 100
	var held: Array = scene_cues(M, cm, [_meet("embed", 2, 2400.0, 2400.0, 0, 1.5)])
	var late: Array = []
	for i in range(1, 140):
		M.tick += 1
		late.append_array(scene_cues(M, cm, []).filter(func(c): return c.group != "wind"))
	ok(not held.any(func(c): return c.sound == "build.floors") and late.size() == 1 and late[0].sound == "build.floors" and late[0].cls == "build.creak", "an embed's creak comes after its hold (1.5 s), once, and not at the hit")
	M.tick += 100
	var old: Array = scene_cues(M, cm, [ev("building_hit", 0.0, {"outcome": "punch", "h": 300.0, "amount": 1.0})])
	ok(_sounds(old) == "build.hit", "an older building_hit (no class) is the one crash it was")
	# a flight or a dash that meets a wall (wall_meet, staged: Simulation's event is not in this build yet)
	var wall := func(spd: float, actor: int = 0) -> Ev: return ev("wall_meet", 0.0, {"amount": spd, "actor": float(actor), "y": 0.0})
	var turn := func(events: Array) -> Array:
		M.tick += 100
		return scene_cues(M, cm, events).filter(func(c): return c.group != "wind")
	var at: Array = [turn.call([wall.call(430.0)]), turn.call([wall.call(1032.0)]), turn.call([wall.call(3500.0)])]
	var one: bool = at.all(func(a): return a.size() == 1 and a[0].sound == "grip.thud" and a[0].cls == "build.turn")
	ok(one and at[0][0].gain_db < at[1][0].gain_db - 1.5 and at[1][0].gain_db < at[2][0].gain_db - 1.5 and at[2][0].pitch < at[0][0].pitch - 0.02 and turn.call([wall.call(250.0)]).is_empty(), "meeting a wall is one soft thud, louder and lower with the speed (%s), and nothing when it barely moves" % ", ".join(at.map(func(a): return "%.1f dB" % a[0].gain_db if a.size() > 0 else "-")))
	var body_before = M.fighters[1].hd
	M.fighters[1].hd = SimState.HordeBody.new()
	M.fighters[1].hd.kind = 1
	var small: Array = turn.call([wall.call(1032.0, 1)])
	M.fighters[1].hd = body_before
	var crowd: Array = turn.call([wall.call(500.0, 2), wall.call(600.0, 3), wall.call(900.0, 4), wall.call(700.0, 5), wall.call(800.0, 6)])
	ok(one and small.size() == 1 and absf((small[0].gain_db - at[1][0].gain_db) - float(B.pack_db)) < 2.5 and crowd.size() == mini(5, int(B.max_per_tick)) and crowd[0].gain_db > crowd[-1].gain_db - 2.0, "a pack body's is quieter, and a crowd in one tick is at most %d" % int(B.max_per_tick))
	cm.scene.cfg.body["enabled"] = false
	M.tick += 100
	ok(turn.call([wall.call(1032.0)]).is_empty(), "with the body sounds off the wall says nothing")
	var off: Array = scene_cues(M, cm, [_meet("through", 1, 1800.0, -1.0, 1)]).filter(func(c): return c.group != "wind")
	cm.scene.cfg.body["enabled"] = true
	ok(off.is_empty(), "with the body sounds off a meeting is silent (and not the old crash on top)")
	var worst: int = 0
	for how in want:
		for L in B.outcomes[how].layers:
			worst = maxi(worst, int(B.sounds[String(L.id)].priority))
	ok(worst < int(bank.horde.rear.priority), "no body sound ranks over the rear warning (the highest is %d, it is %d)" % [worst, int(bank.horde.rear.priority)])
	# how loud, before the limiter: the biggest meeting is no louder than a heavy launch and a building falling, the bounce is under a heavy hit
	var heavy: Dictionary = AudioBank.load_json("res://audio/data/brawl_cues.json").hit.heavy
	var launch: Dictionary = bank.horde.cues.horde_fall.launched.layers[0]
	var fall: Dictionary = bank.scene.buildings.fall
	var cap_mix: Dictionary = _loud250([_flat(String(heavy.sound), float(heavy.gain_db), 1.0), _flat(String(launch.sound), float(launch.gain_db), float(launch.pitch)), _flat("build.fall", float(fall.gain_db), 1.0)])
	var heavy_only: Dictionary = _loud250([_flat(String(heavy.sound), float(heavy.gain_db), 1.0)])
	var rows: Dictionary = {}
	for how in ["through", "embed", "bounce"]:
		M.tick += 100
		var cs: Array = scene_cues(M, cm, [_meet(how, 2, 6000.0, -1.0, 1, 0.0)]).filter(func(c): return c.group != "wind")
		var flatted: Array = []
		for c in cs:
			flatted.append(_flat(String(c.sound), float(c.gain_db) + 0.0, float(c.pitch)))
		rows[how] = _loud250(flatted)
		print("     %-8s tall tower at 6,000 u/s: peak %.1f dB, loudest 250 ms %.1f dB" % [how, rows[how].peak, rows[how].rms])
	print("     a heavy hit alone: %.1f and %.1f dB; a heavy launch and a building falling: %.1f and %.1f dB" % [heavy_only.peak, heavy_only.rms, cap_mix.peak, cap_mix.rms])
	ok(rows.through.rms <= cap_mix.rms and rows.through.peak <= cap_mix.peak and rows.embed.rms <= cap_mix.rms and rows.embed.peak <= cap_mix.peak, "the biggest meetings are no louder than a heavy launch and a building falling: the crash %.1f dB and the embed %.1f dB in the loudest 250 ms against %.1f" % [rows.through.rms, rows.embed.rms, cap_mix.rms])
	ok(rows.bounce.rms <= heavy_only.rms + 1.0, "a bounce is about a heavy hit or under it (%.1f dB against %.1f)" % [rows.bounce.rms, heavy_only.rms])
	# on real voices: a run of five buildings in five ticks keeps within the caps
	var vo := AudioVoices.new(bank)
	root.add_child(vo)
	var cm2 := AudioCues.new(bank)
	cm2.reset(7)
	var played: Dictionary = {}
	for i in range(5):
		M.tick = 5000 + i
		for c in scene_cues(M, cm2, [_meet("through", 2, 2600.0 - 300.0 * float(i), -1.0, i + 1)]):
			if vo.play(c, 0.0, 1.0):
				played[String(c.cls)] = true
	var live: Dictionary = {}
	for i in range(vo._pool.size()):
		if vo._pool[i].playing:
			live[vo._meta[i].cls] = int(live.get(vo._meta[i].cls, 0)) + 1
	var within: bool = true
	for cl in live:
		var cap: int = 3
		for sid in B.sounds:
			if String(B.sounds[sid].cls) == String(cl):
				cap = int(B.sounds[sid].cap)
		for mid in B.materials:
			if String(B.materials[mid].cls) == String(cl):
				cap = int(B.materials[mid].cap)
		if cl == "build.hit":
			cap = int(bank.scene.buildings.hit.cap)
		within = within and int(live[cl]) <= cap
	ok(within and live.has("build.through"), "five buildings in five ticks, on real voices, hold to the voice caps (%s)" % str(live))
	for p in vo._pool:
		p.stop()
	vo.queue_free()
	_bodies_stuff(M, B)
	SimCore.dispose(M)
	_bodies_real()
	_roof_real()
	_send_real()


## The real events: SimMeet applied to real buildings of each class on the default world, the sim's own building_hit through the mapper. A fresh
## match for each meeting, since a building keeps what it takes.
func _bodies_real() -> void:
	var seen: Dictionary = {}
	var cues_made: int = 0
	var silent: int = 0
	var outcomes: Dictionary = {}
	for c in range(3):
		for row in [["through", 2.0, 0.0], ["embed", 0.7, 0.0], ["bounce", 0.2, 0.0], ["glance", 0.2, 5000.0], ["stop", 0.0004, 0.0]]:
			var S := SimCore.createSim()
			SimCore.newMatch(S, 4, {"p1": false, "p2": false}, {"intro": false, "horde": false, "meet": true})
			if not S.get("meetOn"):
				print("skip  this build has no meet; the staged rows stand on their own")
				SimCore.dispose(S)
				return
			var f = S.fighters[0]
			var b = null
			for h in S.buildings:
				if h.alive and not WorldSettle.noTarget(h.landmark) and WorldBrunt.strengthClass(h) == c and WorldBrunt.strength(S, h, WorldStructures.baseY(S, h) + 40.0) > 0.0:
					b = h
					break
			if b == null:
				SimCore.dispose(S)
				break
			var y: float = WorldStructures.baseY(S, b) + 40.0
			var sp: float = SimPower.speedUnit * sqrt(float(row[1]) * WorldBrunt.strength(S, b, y))
			if row[0] == "embed":
				sp = maxf(sp, 1600.0)
			S.out.fx.clear()
			var d: Dictionary = SimMeet.meet(S, f, b, y, sp, float(row[2]), null, "end", b.x, 0.0)
			var cm := AudioCues.new(bank)
			cm.reset(4)
			var made: Array = cm.consume(S, S.out.fx).filter(func(q): return String(q.sound).begins_with("build.") or q.sound == "impact.heavy" or q.sound == "rush.whoosh")
			var key: String = "class %d %s" % [c, String(d.outcome)]
			seen[key] = made.size()
			outcomes[String(d.outcome)] = true
			if made.is_empty():
				silent += 1
			cues_made += made.size()
			SimCore.dispose(S)
	print("     real meetings and the cues each made: %s" % str(seen))
	ok(outcomes.size() >= 4 and silent == 0 and cues_made > 0, "every real meeting SimMeet sends (%d, reaching %s) makes a sound (%d cues)" % [seen.size(), ", ".join(outcomes.keys()), cues_made])


## Material by class, a harder hit lower, the cap a tick, a pack body quieter, and the host's big slabs.
func _bodies_stuff(M: SimState, B: Dictionary) -> void:
	var cm := AudioCues.new(bank)
	cm.reset(7)
	var by: Array = []
	for cls in range(3):
		M.tick += 100
		var cs: Array = scene_cues(M, cm, [_meet("through", cls, 1800.0, -1.0, 1)])
		by.append(" ".join(cs.filter(func(c): return String(c.cls) == "build.material").map(func(c): return c.sound)))
	ok(by[0] == "build.timber" and by[1] == "build.slab" and by[2] == "build.steel", "the material under a crash is the building's class: house %s, low tower %s, tall tower %s" % by)
	var pt: Array = []
	for sp in [1500.0, 6000.0]:
		var sum: float = 0.0
		for i in range(20):
			M.tick += 100
			sum += scene_cues(M, cm, [_meet("through", 1, sp, -1.0, 1)]).filter(func(c): return c.sound == "build.hit")[0].pitch
		pt.append(sum / 20.0)
	ok(pt[1] < pt[0] * 0.95, "a harder hit is lower as well as louder (mean pitch %.3f at 1,500, %.3f at 6,000)" % pt)
	M.tick += 100
	var many: Array = []
	for i in range(6):
		var e = _meet("bounce", 1, 1000.0 + 100.0 * float(i), -1.0, 0)
		e.actor = float(i)
		many.append(e)
	var thuds: int = scene_cues(M, cm, many).filter(func(c): return c.sound == "impact.heavy").size()
	ok(thuds == int(B.max_per_tick), "six bodies meeting buildings in one tick sound %d meetings (the cap is %d)" % [thuds, int(B.max_per_tick)])
	# one contact, one sound: a body scraping down a wall says building_hit on nearly every tick
	var cn := AudioCues.new(bank)
	cn.reset(9)
	var hits := func(events: Array) -> int: return scene_cues(M, cn, events).filter(func(c): return c.sound == "impact.heavy" or c.sound == "build.scrape" or c.sound == "build.hit").size()
	var on := func(how: String, actor: float, b: float):
		var e = _meet(how, 1, 1200.0, -1.0, 1)
		e.actor = actor
		e.b = b
		return e
	M.tick += 100
	var first: int = hits.call([on.call("glance", 0.0, 4.0)])
	var rest: int = 0
	for i in range(29):
		M.tick += 1
		rest += hits.call([on.call("glance" if i % 3 else "bounce", 0.0, 4.0)])
	ok(first > 0 and rest == 0, "a scrape of 30 building_hits on one building (glances and bounces) is heard once (%d cues, then %d)" % [first, rest])
	M.tick += 1
	var through: int = hits.call([on.call("through", 0.0, 4.0)])
	M.tick += 1
	var again: int = hits.call([on.call("through", 0.0, 4.0)]) + hits.call([on.call("glance", 0.0, 4.0)])
	ok(through > 0 and again == 0, "the wall giving way under the scrape is still heard (%d cues), and only once (then %d)" % [through, again])
	M.tick += 1
	var other: int = hits.call([on.call("glance", 1.0, 4.0)])
	var next: int = hits.call([on.call("glance", 0.0, 5.0)])
	ok(other > 0 and next > 0, "another body on that building, and that body on another building, are each heard (%d and %d cues)" % [other, next])
	M.tick += int(B.again_ticks)
	var near: int = hits.call([on.call("glance", 1.0, 4.0)])
	M.tick += int(B.again_ticks) + 1
	var apart: int = hits.call([on.call("glance", 1.0, 4.0)])
	ok(near == 0 and apart > 0, "a touch %d ticks after the last is the same contact (%d cues); after a longer gap it is a new one (%d)" % [int(B.again_ticks), near, apart])
	# the host's slabs
	var R: Dictionary = bank.scene.rubble
	M.tick += 100
	cm.rubble_land(0, "glass", 0.2, 0.0, 0.0)
	cm.rubble_land(2, "steel", 0.9, 0.0, 0.0)
	cm.rubble_land(1, "concrete", 0.5, 0.0, 0.0)
	cm.rubble_land(2, "concrete", 0.4, 0.0, 0.0)
	cm.rubble_land(0, "timber", 1.0, 0.0, 0.0)
	var got: Array = scene_cues(M, cm, []).filter(func(c): return String(c.cls) == "build.rubble")
	M.tick += 1
	var after: Array = scene_cues(M, cm, []).filter(func(c): return String(c.cls) == "build.rubble")
	ok(got.size() == int(R.max_per_tick) and got[0].sound == "build.steel" and got[1].sound == "build.slab" and after.is_empty(), "five slabs landing at once sound %d, the biggest and heaviest first, and the rest are dropped (%s)" % [got.size(), _sounds(got)])
	var lv: Array = []
	for sz in range(3):
		M.tick += 100
		cm.rubble_land(sz, "concrete", 0.5, 0.0, 0.0)
		lv.append(scene_cues(M, cm, []).filter(func(c): return String(c.cls) == "build.rubble")[0])
	ok(lv[2].gain_db > lv[1].gain_db + 0.5 and lv[1].gain_db > lv[0].gain_db + 2.0 and lv[2].pitch < lv[0].pitch, "a bigger slab is louder and lower (%.1f, %.1f, %.1f dB)" % [lv[0].gain_db, lv[1].gain_db, lv[2].gain_db])
	var fall: Dictionary = bank.scene.buildings.fall
	ok(float(R.db) + float(R.sizes[2].db) + float(R.weight_db) < float(fall.gain_db) and int(R.priority) < int(fall.priority), "the biggest slab stays under the building's own fall (%.1f dB against %.1f, rank %d against %d)" % [float(R.db) + float(R.sizes[2].db) + float(R.weight_db), float(fall.gain_db), int(R.priority), int(fall.priority)])


## Real bodies on real roofs, on the walls' test planet (buildings across the line), the walls and the meet on. A send (a point rush: a knock-back,
## a pop, a spike) stops on a roof and no event says so. A launched flight passes through a roof today, so it is silent there, and so is a
## body flying down under its own control and a send that ends on open ground.
func _roof_real() -> void:
	var rows: Array = [["a send down onto a roof", "rush", true, true], ["a send that ends on open ground", "rush", false, false], ["a launched flight down through a roof", "launched", true, false], ["a fighter flying down onto a roof", "free", true, false]]
	for row in rows:
		var how: String = row[1]
		var onto_roof: bool = row[2]
		var want: bool = row[3]
		var said: Array = []
		var rested: String = ""
		var hashes: Array = []
		for read in [true, false]:
			var S := SimCore.createSim()
			SimCore.newMatch(S, 4, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": true, "depth": false, "meet": true})
			var b = null
			for h in S.buildings:
				if h.alive and not WorldSettle.noTarget(h.landmark) and SimBox.span(h, 0.0, SimDepth.rx, SimDepth.rz) and WorldStructures.curH(h) > 300.0:
					b = h
					break
			if b == null:
				print("skip  no building across the line on this planet; the staged rows stand on their own")
				SimCore.dispose(S)
				return
			var f = S.fighters[0]
			var x: float = b.x
			var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
			if not onto_roof:
				x = SimWrap.wrap(b.x + 5000.0)
				top = WorldTerrain.groundY(S, x)
			f.x = x
			f.y = top + 500.0
			f.z = 0.0
			f.zT = 0.0
			f.vx = 0.0
			f.vy = -2400.0 if how == "launched" else 0.0
			f.state = "launched" if how == "launched" else "free"
			f.stateT = 0.0
			f.rush = null
			if how == "rush":
				var r := SimState.Rush.new()
				r.px = x
				r.py = top - (600.0 if onto_roof else 0.0)
				r.pz = 0.0
				r.end = S.T + 0.3
				f.rush = r
			var cm := AudioCues.new(bank)
			cm.reset(4)
			for i in range(50):
				if how == "free" and f.y > top + 1.0:
					f.y = maxf(top, f.y - 40.0)
				SimCore.step(S, [SimIntent.new(), SimIntent.new()])
				if read:
					for c in cm.consume(S, S.out.fx):
						if String(c.cls) == "build.roof":
							said.append(c)
				S.out.fx.clear()
				S.out.feed.clear()
			if read:
				rested = "%.0f above where it was aimed" % (f.y - top)
			hashes.append(SimHash.stateHash(S).gameplay)
			SimCore.dispose(S)
		ok((said.size() == 1) if want else said.is_empty(), "%s: %s (%d roof thud(s), ends %s)" % [row[0], "one roof thud" if want else "no roof thud", said.size(), rested])
		ok(hashes[0] == hashes[1], "%s: the sim is the same with the sound read or not" % row[0])


## A real send into a real building, through the sim: the walls meet it, the sim says building_hit, and the mapper sounds it.
func _send_real() -> void:
	var met: Array = []
	var heard: PackedStringArray = []
	for sp in [9000.0, 1800.0]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 4, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": true, "depth": false, "meet": true})
		var b = null
		for h in S.buildings:
			if h.alive and not WorldSettle.noTarget(h.landmark) and SimBox.span(h, 0.0, SimDepth.rx, SimDepth.rz) and WorldStructures.curH(h) > 300.0:
				b = h
				break
		if b == null:
			print("skip  no building across the line on this planet; the staged rows stand on their own")
			SimCore.dispose(S)
			return
		var f = S.fighters[0]
		f.x = SimWrap.wrap(b.x - b.w * 0.5 - 600.0)
		f.y = WorldStructures.baseY(S, b) + 120.0
		f.z = 0.0
		f.zT = 0.0
		f.state = "free"
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(b.x + b.w * 0.5 + 600.0)
		r.py = f.y
		r.pz = 0.0
		r.end = S.T + (b.w + 1200.0) / sp
		f.rush = r
		var cm := AudioCues.new(bank)
		cm.reset(4)
		for i in range(60):
			SimCore.step(S, [SimIntent.new(), SimIntent.new()])
			for e in S.out.fx:
				if String(e.type) == "building_hit" and int(e.actor) == 0 and int(e.cls) >= 0:
					met.append(String(e.text))
			for c in cm.consume(S, S.out.fx):
				if String(c.cls).begins_with("build."):
					heard.append(c.sound)
			S.out.fx.clear()
			S.out.feed.clear()
		SimCore.dispose(S)
	ok(met.size() >= 2 and heard.size() >= met.size(), "a fast and a slow send into a real building are met by the walls (%s) and sounded (%d cues: %s)" % [", ".join(met), heard.size(), " ".join(heard)])


func _flat(id: String, db: float, pitch: float):
	var c := AudioCues.Cue.new()
	c.sound = id
	c.gain_db = db
	c.pitch = pitch
	return c


## Peak and the loudest 250 ms of what these cues add up to, all started together, over 3.5 s.
func _loud250(cs: Array) -> Dictionary:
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
