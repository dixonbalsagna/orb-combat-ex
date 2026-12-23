extends SceneTree
## The long tear (docs/audio/ground-breaks.md §9; audio/audio_tear.gd, audio/synth/tear_synth.gd, data/tear_cues.json) on VFX's step
## list: the sounds render, the beds loop without a seam, every ground look has a family, and a staged skid on each kind of ground
## gives the bed, a sound on each of the list's own ticks for what stands there (slab, sod, plate) and none where nothing does, then
## the heap at the stop. Feet, a hop, a slow bump and a roll raise nothing; off, nothing changes. Staged: the slide's fields are
## written by hand on a seeded match and the ground's look is forced, so it is not proof of a skid in a fight. From the repo root:
##   godot --headless --path . --script res://audio/tools/tear_check.gd
## Exit code 1 on a failure.


## AudioTear with the ground's look chosen by the check ("" reads the world's own).
class Forced extends AudioTear:
	var force: String = ""

	func _look(S: SimState, x: float) -> String:
		return force if force != "" else super(S, x)


var bank: AudioBank
var fails: int = 0


func _initialize() -> void:
	bank = AudioBank.new()
	_run.call_deferred()


func ok(cond: bool, msg: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", msg])
	if not cond:
		fails += 1


## Slide fighter 0 as the sim's skid would (a = 1200 + 1.2 v), consuming each tick. roll_at: the tick the body starts to tumble
## (0: never). hop: [from, to] ticks in the air, off a bump (the sim's way: no slide, still launched, the distance still counting); land:
## the last tick of a hop that comes down without sliding. Returns {got: [{n, cue}], list: [{n, stands}]}, n = the tick of the slide;
## `list` is the step list walked beside it, as the picture walks it.
func slide(S: SimState, cm: AudioCues, v0: float, feet: bool, tier: float = 3.0, roll_at: int = 0, hop: Array = [], land: int = 0) -> Dictionary:
	var got: Array = []
	var list: Array = []
	var f = S.fighters[0]
	var v: float = v0
	var n: int = 0
	f.slideX0 = f.x
	f.slideD = 0.0
	f.slide = v0
	f.slideFeet = feet
	f.launchTier = tier
	f.tumbleT = -1
	f.state = "launched"
	var tr = load(AudioTear.STEPS).new()
	var look := func(): return String(cm.tear.call("_look", S, f.x))
	while v > 60.0:
		S.tick += 1
		n += 1
		var dx: float = v / 60.0
		v -= (1200.0 + 1.2 * v) / 60.0
		if n == 1:
			tr.begin(f.slideX0, look.call(), maxi(int(floor(tier + 0.001)), 1))      # the picture's rule, written again here
		f.x = SimWrap.wrap(f.x + dx)
		f.y = WorldTerrain.groundY(S, f.x)
		f.vx = maxf(v, 0.0)
		f.slideD += dx
		var up: bool = hop.size() == 2 and n >= int(hop[0]) and n <= int(hop[1])
		f.slide = 0.0 if up else v0
		if up:
			f.y += 30.0      # low: a bump's hop
		if land > 0 and n >= land:
			break
		if roll_at > 0 and n >= roll_at:
			f.tumbleT = n - roll_at
		elif not up:
			for st in tr.advance(f.slideD, 1.0, f.vx, n, look.call()):
				list.append({"n": n, "stands": String(st.stands)})
		var out: Array = []
		cm.tear.consume(S, [], out)
		for c in out:
			got.append({"n": n, "cue": c})
	f.slide = 0.0
	f.tumbleT = -1
	f.state = "down"
	for i in range(70):
		S.tick += 1
		var out2: Array = []
		cm.tear.consume(S, [], out2)
		for c in out2:
			got.append({"n": n + 1 + i, "cue": c})
	return {"got": got, "list": list}


func _sounds(got: Array, prefix: String) -> Array:
	return got.filter(func(g): return String(g.cue.sound).begins_with(prefix) and not g.cue.update)


func _mean_db(a: Array) -> float:
	var t: float = 0.0
	for g in a:
		t += float(g.cue.gain_db)
	return t / maxf(float(a.size()), 1.0)


## One staged skid on `look` at `tier`. want: the piece's sound, or "" for no piece at all. heap: whether one is expected.
func case(S: SimState, cm: AudioCues, look: String, tier: float, want: String, heap: bool, last: bool) -> Array:
	cm.tear.reset()
	cm.tear.force = look
	var r: Dictionary = slide(S, cm, 4600.0, false, tier)
	var got: Array = r.got
	var heaps: Array = _sounds(got, "tear.heap.")
	var stop_n: int = 1000000
	for g in got:
		if String(g.cue.stop_group).begins_with("tear."):
			stop_n = int(g.n)
	var on_way: Array = _sounds(got, "tear.piece.").filter(func(g): return int(g.n) < stop_n)
	var after: Array = _sounds(got, "tear.piece.").filter(func(g): return int(g.n) > stop_n)
	var expect: Array = r.list.filter(func(s): return s.stands != "none").map(func(s): return int(s.n))
	var name: String = "%s, launch tier %s" % [look, str(tier)]
	if want == "":
		ok(on_way.is_empty() and expect.is_empty() and r.list.size() >= 4, "%s: nothing stands, so no thud on %d steps (%d heard)" % [name, r.list.size(), on_way.size()])
	else:
		var right: bool = on_way.all(func(g): return String(g.cue.sound) == want)
		ok(on_way.size() >= 4 and right and on_way.map(func(g): return int(g.n)) == expect, "%s: %d x %s on the list's ticks %s" % [name, on_way.size(), want, str(expect)])
	ok(_sounds(got, "tear.bed.").size() == 1 and _sounds(got, "tear.after.").size() == 1 and heaps.size() == (1 if heap else 0), "%s: the bed, %s and the settling" % [name, "the heap" if heap else "no heap"])
	var fall: bool = last and bool(cm.tear.cfg.stands.slab.last)
	ok(after.size() == (bank.tear.last.size() if fall else 0), "%s: %d small pieces after the stop" % [name, after.size()])
	return on_way


func _run() -> void:
	print("1. the sounds")
	var T: Dictionary = bank.tear
	var bad: Array = []
	for id in T.sounds:
		var buf: PackedFloat32Array = bank.buffer(id, 0)
		var pk: float = AudioDsp.peak(buf)
		if buf.size() < 500 or pk < 0.05 or pk > 1.0:
			bad.append("%s (%d, %.2f)" % [id, buf.size(), pk])
	ok(bad.is_empty(), "%d sounds render, none silent or clipped %s" % [T.sounds.size(), str(bad)])
	var named: Array = []
	for fam in T.families:
		for key in ["bed", "piece", "heap", "after"]:
			named.append(String(T.families[fam][key]))
	for k in T.stands:
		named.append(String(T.stands[k].piece))
	var missing: Array = named.filter(func(id): return id != "" and not T.sounds.has(id))
	ok(missing.is_empty(), "every sound a ground or a kind names is in the list %s" % str(missing))
	for id in T.sounds:
		if not String(id).begins_with("tear.bed."):
			continue
		var b: PackedFloat32Array = bank.buffer(id, 0)
		var seam: float = absf(b[0] - b[b.size() - 1])
		var typical: float = 0.0
		for i in range(1, b.size()):
			typical = maxf(typical, absf(b[i] - b[i - 1]))
		ok(seam <= typical, "%s: the step across the loop's seam (%.4f) is no bigger than one inside it (%.4f)" % [id, seam, typical])
	var looks: Array = WorldGround.LOOKS.duplicate()
	looks.append("water")
	var lost: Array = looks.filter(func(l): return not T.families.has(String(T.looks.get(l, ""))))
	ok(lost.is_empty(), "all %d ground looks have a family %s" % [looks.size(), str(lost)])

	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {}, {"horde": false})
	var cm := AudioCues.new(bank)
	cm.reset(7)
	cm.tear = Forced.new(cm)
	cm.tear.cfg = cm.tear.cfg.duplicate(true)
	cm.tear.cfg["enabled"] = true
	ok(cm.tear.enabled(), "the step list is in the build and the switch turns the tear on")
	if not cm.tear.enabled():
		_end()
		return

	print("2. a staged skid on each kind of ground")
	var slabs: Array = case(S, cm, "rock", 3.0, "tear.piece.slab", true, true)
	case(S, cm, "paving", 1.0, "tear.piece.flat", true, true)
	case(S, cm, "rock", 1.0, "", true, false)
	case(S, cm, "crust", 2.0, "tear.piece.slab", true, true)
	var sods: Array = case(S, cm, "turf", 3.0, "tear.piece.clod", true, false)
	case(S, cm, "sand", 3.0, "", true, false)
	case(S, cm, "snow", 4.0, "", true, false)
	case(S, cm, "rubble", 3.0, "", true, false)
	case(S, cm, "shingle", 3.0, "", true, false)
	case(S, cm, "mud", 3.0, "", true, false)
	case(S, cm, "ice", 2.0, "", false, false)
	case(S, cm, "ice", 3.0, "tear.piece.ice", false, false)
	case(S, cm, "rock", 0.0, "", true, false)      # no launch tier counts as tier 1
	case(S, cm, "rock", 1.99, "", true, false)      # floored: still tier 1
	case(S, cm, "rock", 1.9995, "tear.piece.slab", true, true)      # a hair under 2 is 2
	ok(_mean_db(sods) < _mean_db(slabs) - 7.0, "a sod is a faint pat: %.1f dB against a slab's %.1f" % [_mean_db(sods), _mean_db(slabs)])

	print("3. the bed, and the world's own ground")
	cm.tear.reset()
	cm.tear.force = ""
	var own: Dictionary = slide(S, cm, 4600.0, false)
	var got: Array = own.got
	var starts: Array = got.filter(func(g): return g.cue.loop)
	var heaps: Array = _sounds(got, "tear.heap.")
	var stops: Array = got.filter(func(g): return String(g.cue.stop_group).begins_with("tear."))
	ok(starts.size() >= 1 and int(starts[0].n) == 1, "the bed starts on the first tick of the slide (%d loop(s) started)" % starts.size())
	var stop_n: int = int(stops.back().n) if not stops.is_empty() else 0
	var way: Array = _sounds(got, "tear.piece.").filter(func(g): return int(g.n) < stop_n)
	var expect: Array = own.list.filter(func(s): return s.stands != "none").map(func(s): return int(s.n))
	ok(way.map(func(g): return int(g.n)) == expect, "on the world's own ground, pieces on the list's ticks %s" % str(expect))
	var gaps_ok: bool = true
	for i in range(1, way.size()):
		gaps_ok = gaps_ok and int(way[i].n) - int(way[i - 1].n) >= 6
	ok(gaps_ok, "never under 6 ticks apart")
	ok(heaps.size() <= 1 and (heaps.is_empty() or int(heaps[0].n) == stop_n), "the heap, if any, on the tick the bed stops (tick %d)" % stop_n)
	var ups: Array = got.filter(func(g): return g.cue.update)
	ok(ups.size() >= 5 and ups.back().cue.gain_db < ups[1].cue.gain_db - 12.0 and ups.back().cue.pitch < ups[1].cue.pitch, "the bed falls in level and pitch as the body slows, thinning away before the heap (%.1f dB x%.2f, then %.1f dB x%.2f)" % [ups[1].cue.gain_db, ups[1].cue.pitch, ups.back().cue.gain_db, ups.back().cue.pitch] if ups.size() >= 5 else "too few updates")

	print("4. what raises nothing")
	cm.tear.reset()
	cm.tear.force = "rock"
	var feet: Array = slide(S, cm, 4600.0, true).got
	ok(feet.is_empty(), "a skid on the feet is silent here (%d cues)" % feet.size())
	var bump: Array = slide(S, cm, 900.0, false).got
	ok(not bump.any(func(g): return String(g.cue.sound).begins_with("tear.heap.")) and not bump.any(func(g): return g.cue.loop), "a slow bump has no bed and no heap (%d cues)" % bump.size())
	cm.tear.reset()
	var roll: Array = slide(S, cm, 4600.0, false, 3.0, 20).got
	var roll_stop: int = 0
	for g in roll:
		if String(g.cue.stop_group).begins_with("tear."):
			roll_stop = int(g.n)
	var before: int = _sounds(roll, "tear.piece.").filter(func(g): return int(g.n) < 20).size()
	var rolled: int = _sounds(roll, "tear.piece.").filter(func(g): return int(g.n) >= 20 and int(g.n) <= roll_stop).size()
	ok(before >= 2 and roll_stop > 40 and rolled == 0, "a rolling body raises no more steps (%d pieces before the roll, %d in it, bed stops at tick %d)" % [before, rolled, roll_stop])
	print("5. a hop off a bump")
	cm.tear.reset()
	var whole: Dictionary = slide(S, cm, 4600.0, false)
	cm.tear.reset()
	var hopped: Dictionary = slide(S, cm, 4600.0, false, 3.0, 0, [20, 34])
	var h_got: Array = hopped.got
	var h_stop: int = 0
	for g in h_got:
		if String(g.cue.stop_group).begins_with("tear."):
			h_stop = int(g.n)
	var h_way: Array = _sounds(h_got, "tear.piece.").filter(func(g): return int(g.n) < h_stop)
	var h_expect: Array = hopped.list.map(func(s): return int(s.n))
	ok(h_way.map(func(g): return int(g.n)) == h_expect and h_way.size() <= _sounds(whole.got, "tear.piece.").size(), "the count goes on: the pieces are still on the list's ticks %s, none said twice" % str(h_expect))
	var h_beds: Array = _sounds(h_got, "tear.bed.")
	ok(h_beds.size() == 2 and int(h_beds[1].n) == 35 and h_got.any(func(g): return String(g.cue.stop_group).begins_with("tear.") and int(g.n) == 20), "the bed stops as the body leaves the ground and starts again as it comes down")
	var h_heaps: Array = _sounds(h_got, "tear.heap.")
	ok(h_heaps.size() == 1 and int(h_heaps[0].n) == h_stop and _sounds(h_got, "tear.after.").size() == 1, "one heap, where it stops and not where it hops")
	cm.tear.reset()
	var dropped: Array = slide(S, cm, 4600.0, false, 3.0, 0, [20, 40], 40).got
	ok(_sounds(dropped, "tear.heap.").is_empty() and _sounds(dropped, "tear.after.").is_empty() and _sounds(dropped, "tear.bed.").size() == 1, "a body that comes down without sliding raises no heap")
	# the slide's own friction wear is not a hit, on the way or at the stop, and it leaves the bed up
	var f = S.fighters[0]
	# [a blow, still sliding, what else happens that tick, hit sounds, bed ducked, the row]
	for row in [[false, true, "", 0, false, "the wear while it slides: no hit, the bed stays up"],
			[false, false, "", 0, false, "the wear on the stop's tick: no hit beside the heap"],
			[true, true, "", 1, true, "a blow keeps its hit and ducks the bed"],
			[true, false, "", 1, false, "a blow on the stop's tick keeps its hit"],
			[false, true, "land", 1, true, "a landing keeps its hit and ducks the bed"],
			[false, true, "shake", 1, true, "a thing struck on the way keeps its hit and ducks the bed"],
			[false, false, "shake", 1, false, "stopped against a wall or a rim: its hit is kept"]]:
		cm.reset(5)
		f.slideX0 = f.x
		f.slideD = 40.0
		f.slide = 3000.0
		f.slideFeet = false
		f.vx = 3000.0
		f.state = "launched"
		S.tick += 1
		cm.tear.consume(S, [], [])
		f.slideD = 400.0
		f.slide = 3000.0 if row[1] else 0.0
		f.state = "launched" if row[1] else "down"
		S.tick += 8
		S.out.fx.clear()
		SimFx.damage(S, f, S.fighters[1], 3.2, "", "impact", "", row[0])
		var evs: Array = S.out.fx.duplicate()
		if row[2] == "shake":
			SimFx.shake(S, 10.0, f.x)
			evs = S.out.fx.duplicate()
		elif row[2] == "land":
			SimFx.contactEvent(S, "land", f, f.x, f.y, 900.0).surface = "rock"
			evs = S.out.fx.duplicate()
		var heard: Array = cm.consume(S, evs)
		var hits: int = heard.filter(func(c): return String(c.sound).begins_with("impact.")).size()
		var ducked: bool = row[1] and int(cm.tear._tracks[0].duck_to) > S.tick
		ok(hits == int(row[3]) and ducked == bool(row[4]), "%s (%d heard, ducked %s)" % [row[5], hits, str(ducked)])
	S.out.fx.clear()
	SimFx.damage(S, f, S.fighters[1], 3.2, "", "impact", "", false)
	var fric = S.out.fx[0]
	cm.reset(5)
	f.slide = 3000.0
	f.state = "launched"
	S.tick += 1
	cm.tear.consume(S, [], [])
	cm.tear.begin([])
	ok(cm.tear.wear(S, fric), "the same wear with the tear on is known as wear")
	cm.tear.cfg["enabled"] = false
	ok(not cm.tear.wear(S, fric), "with the tear off, it sounds as before")
	cm.tear.cfg["enabled"] = true
	S.out.fx.clear()
	var quiet: Array = []
	for g in _sounds(whole.got, "tear.piece.") + _sounds(h_got, "tear.piece."):
		if float(g.cue.gain_db) < float(bank.tear.piece.floor_db) - 0.01:
			quiet.append(g.cue.gain_db)
	ok(quiet.is_empty(), "no piece under the floor of %s dB" % str(bank.tear.piece.floor_db))
	cm.tear.reset()
	cm.tear.cfg.stands.slab["last"] = true
	case(S, cm, "rock", 3.0, "tear.piece.slab", true, true)      # switched on, the three small pieces after the heap
	cm.tear.cfg.stands.slab["last"] = false
	cm.tear.cfg["enabled"] = false
	cm.tear.reset()
	var off: Array = slide(S, cm, 4600.0, false).got
	ok(off.is_empty() and not cm.tear.covers(S.fighters[0].x), "switched off, no cue and nothing stands down")
	SimCore.dispose(S)
	_end()


func _end() -> void:
	print("tear check %s" % ("passed" if fails == 0 else "FAILED (%d)" % fails))
	quit(0 if fails == 0 else 1)
