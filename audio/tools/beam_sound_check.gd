extends SceneTree
## The beam trial's sounds (docs/audio/beam-trial.md; audio/audio_beam_trial.gd, data/beam_trial_cues.json), on staged cues:
## off, the cues are exactly what they were; a body inside a beam gets one swelling layer and no hit sound a tick; holding is
## a grind that is higher for the listener than for the rival; the struggle's bed and pulse rise as the listener gains and fall
## as it loses; the count-in, the surges and the danger thump; a loop that stops being fed is silenced and comes back (the beam's, the bed's, the coil's); the distant
## impact at a carry-on's end: heavier the more its line knocked down, heard from screens away, silent only for an end in sight with nothing down. No sound device. From the
## repo root:
##   bash tools/godot-run.sh --path . --script res://audio/tools/beam_sound_check.gd
## Exit code 1 on a failure.

var bank: AudioBank
var fails: int = 0


class Ev:
	var type: String = "cue"
	var kind: String = ""
	var text: String = ""
	var source: String = ""
	var actor: float = -1.0
	var target: float = -1.0
	var victim: float = -1.0
	var attacker: float = -1.0
	var x: float = 0.0
	var y: float = 0.0
	var amount: float = 0.0
	var k: float = 0.0
	var n: float = 0.0
	var tick: int = 0
	var b: float = -1.0
	var to: float = 0.0
	var ux: float = 0.0
	var x1: float = 0.0
	var y1: float = 0.0


func _initialize() -> void:
	bank = AudioBank.new()
	_run.call_deferred()


func ok(cond: bool, msg: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", msg])
	if not cond:
		fails += 1


func cue(kind: String, actor: int, more: Dictionary = {}) -> Ev:
	var e := Ev.new()
	e.kind = kind
	e.actor = float(actor)
	for k in more:
		e.set(k, more[k])
	return e


func dmg(M: SimState, victim: int, amount: float, kind: String) -> Ev:
	var f = M.fighters[victim]
	return cue(kind, -1, {"type": "damage", "victim": float(victim), "attacker": float(1 - victim), "amount": amount, "x": f.x, "y": f.y})


func mapper(M: SimState, trial: bool) -> AudioCues:
	var cm := AudioCues.new(bank)
	cm.reset(7)
	cm.beamtrial.force = 1 if trial else 0
	cm.scene.cfg.wind["enabled"] = false      # the wind loop is scene_check's, not this set's
	return cm


func step(M: SimState, cm: AudioCues, events: Array) -> Array:
	M.tick += 1
	return cm.consume(M, events)


func names(cs: Array) -> Array:
	var out: Array = []
	for c in cs:
		if c.sound != "":
			out.append(c.sound)
	return out


func find(cs: Array, sound: String):
	for c in cs:
		if c.sound == sound:
			return c
	return null


func _run() -> void:
	var M := SimCore.createSim()
	SimCore.newMatch(M, 7, {}, {"horde": false})
	# slot 0 is the one human, so the listener is slot 0
	M.fighters[0].ai = null

	print("1. the sounds")
	var ids: Array = []
	for k in bank.beam.sounds:
		ids.append(String(k))
	for k in bank.beam.beds:
		ids.append("amb." + String(k))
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
			if peak < 0.05 or peak > 0.99:
				bad.append("%s peak %.2f" % [id, peak])
	ok(bad.is_empty(), "%d sounds render, none silent or clipped (%.0f ms) %s" % [ids.size(), ms, ", ".join(bad)])
	var in_warm: int = 0
	for id in bank.extra_ids() + bank.ids():
		if ids.has(id):
			in_warm += 1
	ok(in_warm == (ids.size() if AudioBeamTrial.sim_on() else 0), "they are warmed only with the beam trial on (trial %s, %d of %d in the warm-up)" % ["on" if AudioBeamTrial.sim_on() else "off", in_warm, ids.size()])

	print("2. the switch off")
	var off := mapper(M, false)
	var plain := mapper(M, false)
	plain.beamtrial.cfg["enabled"] = false
	var script: Array = [
		[cue("beam_struggle", 0, {"text": "start", "target": 1.0})],
		[cue("beam_pulse", 0, {"target": 1.0, "x": 0.8, "amount": 0.8, "k": 1.0})],
		[cue("beam_surge", 0, {"target": 1.0, "text": "surge", "x": 0.9, "amount": 0.9, "k": 1.0})],
		[dmg(M, 1, 3.0, "beam"), cue("beam_inside", 1, {"text": "hit", "amount": 3.0})],
		[cue("struggle_hold", 0, {"target": 1.0, "text": "one", "x": 0.9})],
	]
	var a: Array = []
	var b: Array = []
	for evs in script:
		M.tick += 1
		a.append_array(off.consume(M, evs))
		b.append_array(plain.consume(M, evs))
	var na: Array = names(a)
	var added: Array = []
	for s in na:
		if s.begins_with("beam.") or s == "amb.drain" or s == "amb.press":
			added.append(s)
	ok(na == names(b) and added.is_empty(), "with the trial off the cues are the same as with the whole set off, and none of the new sounds is among them (%d cues)" % na.size())
	ok(find(a, "impact.light") != null, "and a beam's damage tick sounds as it did")

	print("3. the drain")
	var cm := mapper(M, true)
	var first: Array = step(M, cm, [dmg(M, 1, 2.0, "beam"), cue("beam_inside", 1, {"text": "hit", "amount": 2.0})])
	var starts: int = 0
	for c in first:
		if c.sound == "amb.drain" and c.loop:
			starts += 1
	ok(starts == 1 and find(first, "impact.light") == null, "the first tick inside starts one loop and no hit sound")
	var level_first: float = find(first.filter(func(c): return c.update), "amb.drain").gain_db
	var pitch_first: float = find(first.filter(func(c): return c.update), "amb.drain").pitch
	var level_last: float = level_first
	var pitch_last: float = pitch_first
	var more_starts: int = 0
	var hits: int = 0
	var updates: int = 0
	for t in range(55):
		for c in step(M, cm, [dmg(M, 1, 2.0, "beam"), cue("beam_inside", 1, {"text": "hit", "amount": 2.0})]):
			if c.sound == "amb.drain" and c.loop:
				more_starts += 1
			elif c.sound == "amb.drain" and c.update:
				updates += 1
				level_last = c.gain_db
				pitch_last = c.pitch
			elif c.sound.begins_with("impact."):
				hits += 1
	ok(more_starts == 0 and hits == 0 and updates >= 12, "55 more ticks inside: no new voice, no hit sound, %d moves of the one layer" % updates)
	ok(level_last >= level_first + 4.0 and level_last <= -4.0 and pitch_last > pitch_first + 0.15, "it swells and rises the longer it stays: %.1f to %.1f dB, pitch %.2f to %.2f" % [level_first, level_last, pitch_first, pitch_last])
	var stopped: int = 0
	for t in range(20):
		for c in step(M, cm, []):
			if c.stop_group == "beamdrain.1":
				stopped += 1
	ok(stopped == 1, "out of the beam, it is faded out once")
	var g: Array = step(M, cm, [cue("beam_inside", 0, {"text": "guard", "amount": 2.0})])
	var gu = find(g.filter(func(c): return c.update), "amb.drain")
	ok(gu != null and gu.gain_db < level_first - 3.0 and gu.pitch < 0.85, "guarding in it is quieter and lower (%.1f dB, pitch %.2f)" % [gu.gain_db if gu != null else 0.0, gu.pitch if gu != null else 0.0])
	var touch: Array = step(M, cm, [dmg(M, 1, 60.0, "beam"), cue("beam_touch", 1, {"text": "hit"})])
	ok(find(touch, "impact.heavy") != null, "the front's own touch still sounds as a heavy hit")

	print("4. who is winning")
	var w := mapper(M, true)
	var even: Array = step(M, w, [cue("beam_struggle", 0, {"text": "start", "target": 1.0, "x": 0.5, "amount": 0.5})])
	ok(find(even, "drone.bed.lo") != null, "the struggle's bed starts as before")
	var pulses: Dictionary = {}
	var beds: Dictionary = {}
	for mid in [0.9, 0.5, 0.1]:
		M.game.clash = null
		var got: Array = step(M, w, [cue("beam_pulse", 0, {"target": 1.0, "x": mid, "amount": mid, "k": 3.0})])
		for t in range(4):
			got.append_array(step(M, w, []))
		pulses[mid] = find(got, "tug.pulse").pitch
		var bed = find(got, "drone.bed.lo")
		beds[mid] = bed.pitch if bed != null else -1.0
		ok((find(got, "beam.danger") != null) == (mid < 0.3), "point %.1f: the danger thump %s" % [mid, "sounds" if mid < 0.3 else "is quiet"])
	ok(pulses[0.9] > pulses[0.5] * 1.2 and pulses[0.5] > pulses[0.1] * 1.2, "the pulse's note rises as the listener gains and falls as it loses (%.2f, %.2f, %.2f)" % [pulses[0.9], pulses[0.5], pulses[0.1]])
	ok(beds[0.9] > 1.2 and beds[0.1] < 0.85, "and so does the bed (%.2f winning, %.2f losing)" % [beds[0.9], beds[0.1]])

	print("5. the count-in, the surge, the pressure")
	var p := mapper(M, true)
	step(M, p, [cue("beam_struggle", 0, {"text": "start", "target": 1.0, "x": 0.5})])
	var ci: Array = step(M, p, [cue("beam_pulse", 0, {"text": "countin", "target": 1.0, "x": 0.5, "k": 1.0})])
	ok(names(ci).has("beam.count") and not names(ci).has("tug.pulse"), "a count-in beat is the wood knock, not the pulse")
	var on_beat: Array = step(M, p, [cue("beam_surge", 0, {"text": "countin", "target": 1.0, "k": 1.0})])
	var off_beat: Array = step(M, p, [cue("beam_surge", 0, {"text": "countin", "target": 1.0, "k": 0.0})])
	var theirs: Array = step(M, p, [cue("beam_surge", 1, {"text": "countin", "target": 0.0, "k": 1.0})])
	ok(names(on_beat) == ["beam.count"] and names(off_beat) == ["grip.refuse"] and names(theirs).is_empty(), "a count-in press hears on or off the beat, with no push sound; the computer's makes none")
	var mine: Array = step(M, p, [cue("beam_surge", 0, {"text": "sharp", "target": 1.0, "x": 0.7, "k": 3.0})])
	var rival: Array = step(M, p, [cue("beam_surge", 1, {"text": "surge", "target": 0.0, "x": 0.55, "k": 4.0})])
	ok(names(mine).has("tug.surge") and names(mine).has("beam.up") and names(rival).has("beam.down") and not names(rival).has("beam.up"), "a caught flick: the whump, then up for the listener and down for the rival")
	var h1: Array = step(M, p, [cue("struggle_hold", 0, {"text": "one", "target": 1.0, "x": 0.6, "k": 3.0})])
	var h1u = find(h1.filter(func(c): return c.update), "amb.press")
	var hstarts: int = 0
	var hstops: int = 0
	for t in range(29):
		for c in step(M, p, []):
			hstarts += 1 if (c.sound == "amb.press" and c.loop) else 0
			hstops += 1 if c.stop_group == "beampress" else 0
	var h2: Array = step(M, p, [cue("struggle_hold", 1, {"text": "one", "target": 0.0, "x": 0.57, "k": 4.0})])
	var h2u = find(h2.filter(func(c): return c.update), "amb.press")
	ok(h1u != null and h2u != null and hstarts == 0 and hstops == 0 and find(h2, "amb.press").loop == false and h1u.pitch > 1.1 and h2u.pitch < 0.85,
		"holding is one grind from pulse to pulse: higher when the listener pushes (%.2f), lower when the rival does (%.2f)" % [h1u.pitch if h1u != null else 0.0, h2u.pitch if h2u != null else 0.0])
	for t in range(60):
		for c in step(M, p, []):
			hstops += 1 if c.stop_group == "beampress" else 0
	ok(hstops == 1, "when nobody holds it stops, once")
	var evens: Array = []
	for who in [0, 1]:
		var both: Array = step(M, p, [cue("beam_pulse", 0, {"target": 1.0, "x": 0.55, "k": 5.0}), cue("struggle_hold", who, {"text": "both", "target": float(1 - who), "x": 0.55, "k": 5.0})])
		evens.append(find(both.filter(func(c): return c.update and c.sound == "amb.press"), "amb.press"))
	ok(evens[0] != null and evens[1] != null and absf(evens[0].pitch - 1.0) < 0.001 and absf(evens[1].pitch - 1.0) < 0.001, "both holding with the point unmoved: the grind at its own pitch, whichever slot the cue names")
	var won: Array = step(M, p, [cue("beam_pulse", 0, {"target": 1.0, "x": 0.55, "k": 6.0}), cue("struggle_hold", 0, {"text": "both", "target": 1.0, "x": 0.58, "k": 6.0})])
	ok(find(won.filter(func(c): return c.update and c.sound == "amb.press"), "amb.press").pitch > 1.1, "both holding with power moving the point: the grind says whose way")
	step(M, p, [cue("struggle_hold", 0, {"text": "both", "target": 1.0, "x": 0.6, "k": 6.0})])
	var ended: Array = step(M, p, [cue("beam_end", 0, {"text": "time", "target": 1.0, "x": 0.6})])
	var cut: bool = false
	for c in ended:
		cut = cut or c.stop_group == "beampress"
	ok(cut, "the struggle's end cuts it at once")

	print("6. a loop nobody feeds")
	var vo := AudioVoices.new(bank)
	root.add_child(vo)
	await process_frame
	for row in [["amb.drain", "beamdrain.1"], ["drone.bed.lo", "tug.bed.lo"], ["drone.coil", "coil.0"]]:
		var lp := AudioCues.Cue.new()
		lp.sound = row[0]
		lp.loop = true
		lp.group = row[1]
		lp.ttl_ms = 300
		lp.gain_db = -12.0
		lp.priority = 90
		var up := AudioCues.Cue.new()
		up.sound = row[0]
		up.update = true
		up.group = row[1]
		up.gain_db = -10.0
		var played: bool = vo.play(lp, 0.0, 1.0)
		var slot: int = -1
		for i in range(vo._pool.size()):
			if vo._meta[i].group == row[1]:
				slot = i
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 700:
			vo.play(up, 0.0, 1.0)
			await process_frame
		var fed_db: float = vo._pool[slot].volume_db
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 900:
			await process_frame
		var quiet_db: float = vo._pool[slot].volume_db
		var low: bool = int(vo._meta[slot].priority) < 0
		up.ramp_ms = 60
		if String(row[0]).begins_with("drone."):      # the bed and the coil are brought back by a feed, which changes nothing
			up.feed = true
			up.gain_db = -50.0
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 400:
			vo.play(up, 0.0, 1.0)
			await process_frame
		var back_db: float = vo._pool[slot].volume_db
		var back_pri: int = int(vo._meta[slot].priority)
		vo.stop_group(row[1], 0)
		await process_frame
		ok(played and fed_db > -20.0 and quiet_db < -70.0 and low and absf(back_db - fed_db) < 1.0 and back_pri == 90 and not vo._pool[slot].playing,
			"%s: sounds while fed (%.0f dB), silenced and takeable when not (%.0f dB), back when fed again (%.0f dB), and a stop ends it" % [row[0], fed_db, quiet_db, back_db])
	vo.queue_free()

	print("7. the bed and the coil are fed while nothing moves")
	var q := mapper(M, false)
	step(M, q, [cue("beam_struggle", 0, {"text": "start", "target": 1.0, "x": 0.5})])
	var feeds: int = 0
	var gap: int = 0
	var worst: int = 0
	var moves: int = 0
	for t in range(200):
		gap += 1
		for c in step(M, q, []):
			if c.group == "tug.bed.lo" and c.update and c.ttl_ms > 0:
				feeds += 1 if c.feed else 0
				moves += 0 if c.feed else 1
				worst = maxi(worst, gap)
				gap = 0
	ok(feeds >= 12 and moves == 0 and worst <= AudioCues.LOOP_KEEP_TICKS, "a point that does not move: the bed is only fed, every %d ticks or sooner (%d times in 200, %d moves)" % [worst, feeds, moves])
	step(M, q, [cue("", 0, {"type": "form_hold", "amount": 40.0, "n": 1.0})])
	var cfeeds: int = 0
	var others: int = 0
	for t in range(200):
		for c in step(M, q, []):
			if c.group == "coil.0":
				cfeeds += 1 if (c.feed and c.ttl_ms > 0) else 0
				others += 0 if c.feed else 1
	ok(cfeeds >= 12 and others == 0, "a held coil with no new threshold: only fed, %d times in 200 ticks" % cfeeds)
	step(M, q, [cue("", 0, {"type": "form_release", "amount": 40.0, "n": 1.0})])
	var after_release: int = 0
	for t in range(60):
		for c in step(M, q, []):
			after_release += 1 if c.group == "coil.0" else 0
	ok(after_release == 0, "released, it is fed no more")
	await _distant(M)
	SimCore.dispose(M)
	print("\nbeam sound check %s" % ("FAILED (%d)" % fails if fails > 0 else "passed"))
	quit(1 if fails > 0 else 0)

# ---- the distant impact at a carry-on's end

func carry(phase: String, t: int, x: float, ux: float, k: float) -> Ev:
	return cue("carry_on", 0, {"text": phase, "tick": t, "x": x, "y": 300.0, "ux": ux, "k": k, "x1": SimWrap.wrap(x + ux * k), "y1": 100.0})


func gave(t: int, b: int, x: float, to: int) -> Ev:
	return cue("", -1, {"type": "building_stage", "tick": t, "b": float(b), "x": x, "to": float(to)})


func far_of(cs: Array):
	for c in cs:
		if c.sound.begins_with("beam.far."):
			return c
	return null


## One staged carry-on from x along ux for k: `falls` is [[building, x, stage]], felled on its second tick.
func staged(M: SimState, cm: AudioCues, x: float, ux: float, k: float, falls: Array, last: String = "end"):
	M.tick += 20
	var t: int = M.tick
	var out: Array = cm.consume(M, [carry("start", t, x, ux, k)])
	var evs: Array = []
	for f in falls:
		evs.append(gave(t + 1, int(f[0]), SimWrap.wrap(float(f[1])), int(f[2])))
	M.tick += 1
	out.append_array(cm.consume(M, evs))
	var early: bool = far_of(out) != null
	M.tick += 1
	var e := carry(last, t + 13, x, ux, k)
	out.append_array(cm.consume(M, [e]))
	return null if early else far_of(out)


func _distant(M: SimState) -> void:
	print("8. the distant impact")
	var on := mapper(M, true)
	on.scene.cfg.buildings["enabled"] = false      # the buildings' own sounds are scene_check's
	var none = staged(M, on, 1000.0, 1.0, 3000.0, [])
	ok(none != null and none.sound == "beam.far.blast" and none.caption == "[distant blast]" and bool(none.far.skip_on_screen) and absf(SimWrap.sdx(none.x, 4000.0)) < 1.0,
		"nothing down: one far blast at the carry-on's end, to be skipped if that end is in sight")
	var one = staged(M, on, 1000.0, 1.0, 3000.0, [[3, 2500.0, 3]])
	ok(one != null and one.sound == "beam.far.crumble" and one.caption == "[distant collapse]" and not bool(one.far.skip_on_screen), "a building down along its line: a crumble, heard wherever it ended")
	var many = staged(M, on, 1000.0, 1.0, 3000.0, [[1, 1400.0, 2], [1, 1400.0, 3], [2, 1900.0, 3], [3, 2500.0, 4], [4, 3100.0, 3], [5, 3900.0, 3]])
	ok(many != null and many.sound == "beam.far.collapse", "many down: the collapse")
	ok(none.gain_db < one.gain_db and one.gain_db < many.gain_db and many.pitch < none.pitch, "heavier the more fell: %.1f, %.1f, %.1f dB, pitch %.2f to %.2f" % [none.gain_db, one.gain_db, many.gain_db, none.pitch, many.pitch])
	var away = staged(M, on, 1000.0, 1.0, 3000.0, [[7, 200.0, 4], [8, 5200.0, 4]])
	ok(away != null and away.sound == "beam.far.blast", "what falls off its line is not counted")
	var left = staged(M, on, 500.0, -1.0, 2000.0, [[9, SimConst.W - 900.0, 4]])
	ok(left != null and left.sound != "beam.far.blast", "a line running left across the planet's seam counts what is on it")
	var cut = staged(M, on, 1000.0, 1.0, 900.0, [[2, 1600.0, 3]], "cut")
	ok(cut != null and cut.sound == "beam.far.crumble", "a carry-on cut short sounds at where it got to")
	var again = staged(M, on, 1000.0, 1.0, 3000.0, [])
	ok(again != null and again.sound == "beam.far.blast", "an earlier beam's falls are not counted again")
	var off := mapper(M, false)
	off.scene.cfg.buildings["enabled"] = false
	var quiet = staged(M, off, 1000.0, 1.0, 3000.0, [[3, 2500.0, 3]])
	var shut := mapper(M, true)
	shut.scene.cfg.buildings["enabled"] = false
	shut.beamtrial.cfg.distant["enabled"] = false
	var quiet2 = staged(M, shut, 1000.0, 1.0, 3000.0, [[3, 2500.0, 3]])
	shut.beamtrial.cfg.distant["enabled"] = true
	ok(quiet == null and quiet2 == null, "with the trial off, or the block off, nothing")

	# the player: where it is heard from
	var vo := AudioVoices.new(bank)
	root.add_child(vo)
	await process_frame
	var half: float = vo._half_width()
	var zoom: float = 0.45
	var cam: float = 0.0
	var near_x: float = SimWrap.wrap(half * 0.5 / zoom)
	var far_x: float = 4900.0
	var make := func(x: float, skip: bool) -> AudioCues.Cue:
		var c: AudioCues.Cue = far_of([none]).get_script().new()
		for f in ["sound", "variant", "gain_db", "pitch", "priority", "bus", "cls", "cap", "far"]:
			c.set(f, none.get(f))
		c.far = (none.far as Dictionary).duplicate()
		c.far["skip_on_screen"] = skip
		c.x = x
		return c
	var seen_quiet: bool = vo.play(make.call(near_x, true), cam, zoom)
	var drops: int = vo.dropped
	ok(not seen_quiet and drops == 0, "an end on screen with nothing down: not played (and not counted as a dropped voice)")
	ok(vo.play(make.call(near_x, false), cam, zoom), "an end on screen with falls: played")
	for x in [far_x, 9300.0]:
		vo.stop_group("", 0)
		var played: bool = vo.play(make.call(x, true), cam, zoom)
		var slot: int = -1
		for i in range(vo._pool.size()):
			if vo._pool[i].playing and absf(vo._pool[i].position.x) > half * 0.5:
				slot = i
		var level: float = vo._pool[slot].volume_db - none.gain_db if slot >= 0 else -99.0
		ok(played and slot >= 0 and level <= 0.0 and level >= float(none.far.db) - 0.01 and absf(vo._pool[slot].position.x) <= half * float(none.far.pan) + 1.0,
			"an end %.0f units away is heard: %.1f dB for the distance, to one side but not hard over" % [x, level])
		if slot >= 0:
			vo._pool[slot].stop()
	ok(AudioVoices.far_db(none.far, 2000.0) == 0.0 and AudioVoices.far_db(none.far, 5000.0) > AudioVoices.far_db(none.far, 8000.0) and AudioVoices.far_db(none.far, 20000.0) == float(none.far.db), "farther is quieter, down to a floor")
	for i in range(8):
		vo.play(make.call(far_x, false), cam, zoom)
	var held: int = 0
	for i in range(vo._pool.size()):
		if vo._pool[i].playing and vo._meta[i].cls == "distant":
			held += 1
	ok(held <= int(none.cap), "never more than %d of them at once (%d)" % [int(none.cap), held])
	vo.queue_free()
	await process_frame

	# the sim's own carry-on, a fired beam: one distant impact for it, at its end
	DirBeamSpace.setForce(1)
	for seg in [false, true]:
		var got: Dictionary = _shot(bool(seg))
		ok(got.ends >= 1 and got.sounds == got.ends and got.off == 0.0, "a fired %s: %d carry-on end, %d distant impact, at that end (with falls: %s)" % ["stream" if seg else "beam", got.ends, got.sounds, "yes" if got.weight > 0.0 else "no"])
	DirBeamSpace.setForce(-1)


## Encounter's carryon_check shot: a stage-3 beam fired by the stick from 600 over the ground at a rival 3,000 off.
func _shot(seg: bool) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "beamSeg": seg, "horde": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 1.0e9
		f.ki = 100.0
		f.tier = 4.0
		if "power" in f:
			f.power = 100.0
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	var ay: float = WorldTerrain.groundY(S, A.x, A.z) + 600.0
	var dx: float = SimWrap.wrap(A.x + 3000.0)
	for _k in range(40):
		A.y = ay
		D.x = dx
		D.y = WorldTerrain.groundY(S, dx, D.z) + 2.0
		for f in S.fighters:
			f.vx = 0.0
			f.vy = 0.0
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	var cm := AudioCues.new(bank)
	cm.reset(11)
	cm.beamtrial.force = 1
	var holdT: int = int(DirBeamMove.cfg().stageTicks[2]) + 2
	var r := {"ends": 0, "sounds": 0, "off": 0.0, "weight": 0.0}
	for t in range(holdT + 300):
		var i := SimIntent.new()
		if t <= holdT:
			i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.LEFT
			i.rsMask = DirStick.RB
			i.stanceMask = DirStick.RB
			i.rsAim = DirBeamSpace.sectorTo(S, A, D)
			i.rsStart = t == 0
			i.rsHeld = t < holdT
			i.rsRelease = t == holdT
		SimCore.step(S, [i, SimIntent.new()])
		var ends: Array = []
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "carry_on" and (String(e.text) == "end" or String(e.text) == "cut"):
				ends.append(float(e.x1))
		var cs: Array = cm.consume(S, S.out.fx)
		r.ends += ends.size()
		for c in cs:
			if c.sound.begins_with("beam.far."):
				r.sounds += 1
				r.off = maxf(float(r.off), absf(SimWrap.sdx(c.x, ends[0])) if not ends.is_empty() else 1.0e9)
				r.weight = 1.0 if c.sound != "beam.far.blast" else 0.0
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	return r
