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
	var slabs: int = -1      # -1: the picture's own count
	var hits: Array = []     # roll strikes staged by hand
	var real: bool = false   # ask VFX's rule instead
	var found: int = 0       # what it gave
	var forget: bool = false # a broken tear, for a control: the skid is forgotten as it leaves the ground

	func _lift(slot: int, out: Array) -> void:
		super(slot, out)
		if forget:
			_tracks.erase(slot)

	func strikes(S: SimState) -> Array:
		if not real:
			return hits
		var got: Array = super(S)
		found += got.size()
		return got

	func drawn_slots(S: SimState) -> int:
		return slabs if slabs >= 0 else super(S)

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


# One piece a step on the list's ticks, never under 6 apart, each further along the slide than the last (none said twice), and the
# count going on after the hop that ends at tick 34.
func _once_in_order(way: Array, ticks: Array, x0: float) -> bool:
	if way.map(func(g): return int(g.n)) != ticks:
		return false
	for i in range(1, way.size()):
		if int(way[i].n) - int(way[i - 1].n) < 6 or SimWrap.sdx(x0, way[i].cue.x) <= SimWrap.sdx(x0, way[i - 1].cue.x):
			return false
	return way.any(func(g): return int(g.n) > 34)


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
	# the feet have their own switch, which a trial may hold on: off for the long tear's row, then on
	var feet_was: bool = bool(cm.tear.cfg.feet["enabled"])
	cm.tear.cfg.feet["enabled"] = false
	var feet: Array = slide(S, cm, 4600.0, true).got
	ok(feet.is_empty(), "a skid on the feet is silent with the feet's sound off (%d cues)" % feet.size())
	cm.tear.reset()
	cm.tear.cfg.feet["enabled"] = true
	var own_feet: Array = slide(S, cm, 4600.0, true).got
	var beds: Array = _sounds(own_feet, "tear.bed.")
	ok(not beds.is_empty() and beds.all(func(g): return String(g.cue.sound).begins_with("tear.bed.feet.")) and _sounds(own_feet, "tear.after.").is_empty(), "with it on, the skid has the feet's sound and none of the long tear (%d cues)" % own_feet.size())
	cm.tear.cfg.feet["enabled"] = feet_was
	cm.tear.reset()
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
	var h_x0: float = S.fighters[0].slideX0
	ok(_once_in_order(h_way, h_expect, h_x0), "the count goes on: the pieces are still on the list's ticks %s, none said twice (heard on %s)" % [str(h_expect), str(h_way.map(func(g): return int(g.n)))])
	var h_beds: Array = _sounds(h_got, "tear.bed.")
	ok(h_beds.size() == 2 and int(h_beds[1].n) == 35 and h_got.any(func(g): return String(g.cue.stop_group).begins_with("tear.") and int(g.n) == 20), "the bed stops as the body leaves the ground and starts again as it comes down")
	var h_heaps: Array = _sounds(h_got, "tear.heap.")
	ok(h_heaps.size() == 1 and int(h_heaps[0].n) == h_stop and _sounds(h_got, "tear.after.").size() == 1, "one heap, where it stops and not where it hops")
	cm.tear.reset()
	# the control: a tear that forgets the skid in the air says the first slabs again, and the row above must see it
	var x_was: float = S.fighters[0].x
	cm.tear.forget = true
	var broken: Dictionary = slide(S, cm, 4600.0, false, 3.0, 0, [20, 34])
	cm.tear.forget = false
	cm.tear.reset()
	var b_way: Array = _sounds(broken.got, "tear.piece.")
	ok(not _once_in_order(b_way, b_way.map(func(g): return int(g.n)), S.fighters[0].slideX0), "control: a tear that starts the count again is caught (%d pieces)" % b_way.size())
	S.fighters[0].x = x_was      # the rows after start where they did without it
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
	feet_rows(S, cm)
	crowd_rows(cm)
	roll_rows(cm)
	SimCore.dispose(S)
	_end()


# where a sound sits by ear: the energy at 48 pitches from 40 Hz to 8 kHz, weighted as tone_check weighs it
func centroid(id: String) -> float:
	var T = load("res://audio/tools/tone_check.gd")
	var buf: PackedFloat32Array = bank.buffer(id, 0)
	var rate: float = float(bank.rate_of(id))
	var n: int = mini(buf.size(), 12000)
	var tot: float = 0.0
	var sum: float = 0.0
	for k in range(48):
		var f: float = 40.0 * pow(200.0, float(k) / 47.0)
		var co: float = 2.0 * cos(TAU * f / rate)
		var a: float = 0.0
		var b: float = 0.0
		for i in range(n):
			var v: float = buf[i] + co * a - b
			b = a
			a = v
		var p: float = (a * a + b * b - co * a * b) * float(T.heard(f)) * f      # times f: the pitches are spaced by ratio
		tot += p
		sum += p * f
	return sum / maxf(tot, 1e-12)


func _feet_sounds(got: Array) -> Array:
	return got.filter(func(g): return String(g.cue.stop_group).begins_with("feet.") or String(g.cue.cls).begins_with("tear.feet."))


func feet_rows(S: SimState, cm: AudioCues) -> void:
	print("6. a slide on the feet")
	var f = S.fighters[0]
	var unknown: Array = []
	for fam in bank.tear.feet.ground:
		for key in ["bed", "bite", "piece", "heap"]:
			var id: String = String(bank.tear.feet.ground[fam][key])
			if id != "" and not bank.tear.sounds.has(id):
				unknown.append(id)
	ok(unknown.is_empty() and bank.tear.looks.values().all(func(v): return bank.tear.feet.ground.has(v)), "every ground has its sounds %s" % str(unknown))
	cm.tear.cfg["enabled"] = false      # its switch stands alone
	cm.tear.cfg.feet["enabled"] = true
	cm.reset(7)
	cm.tear.force = "soil"
	# the random spread on every cue (cues.json `variation`) is off for these two: the levels compared are the slide's own
	var spread = cm.cfg["variation"]
	cm.cfg["variation"] = {"pitch": 0.0, "gain_db": 0.0}
	var fast: Array = slide(S, cm, 1450.0, true).got
	cm.tear.reset()
	var slow: Array = slide(S, cm, 700.0, true).got
	cm.tear.reset()
	cm.cfg["variation"] = spread
	var beds: Array = _sounds(fast, "tear.bed.feet.soft")
	var loops: Array = beds.filter(func(g): return g.cue.loop)
	var pieces: Array = _sounds(fast, "tear.piece.")
	var heaps: Array = _sounds(fast, "tear.heap.")
	var stops: Array = fast.filter(func(g): return String(g.cue.stop_group).begins_with("feet."))
	ok(loops.size() == 1 and int(loops[0].n) == 1 and stops.size() == 1, "the scrape starts on the first tick and stops once (%d loop, %d stop)" % [loops.size(), stops.size()])
	ok(pieces.size() >= 2 and int(pieces[0].n) == 1, "the heels bite on the first tick, and earth comes up along the way (%d pieces)" % pieces.size())
	ok(heaps.size() == 1 and not stops.is_empty() and int(heaps[0].n) == int(stops[0].n), "a fast one ends in one thud, on the tick the scrape stops")
	ok(_sounds(slow, "tear.heap.").is_empty(), "a slow one ends in no thud")
	# (_sounds leaves the updates out, so the levels along the way are read from the slides themselves)
	var f_up: Array = fast.filter(func(g): return g.cue.update and String(g.cue.sound) == "tear.bed.feet.soft")
	var s_up: Array = slow.filter(func(g): return g.cue.update and String(g.cue.sound) == "tear.bed.feet.soft")
	var sized: bool = f_up.size() > 1 and s_up.size() > 0
	ok(sized and f_up[0].cue.gain_db > s_up[0].cue.gain_db + 2.0 and f_up[0].cue.pitch > s_up[0].cue.pitch, "sized by speed: %s" % ("%.1f dB x%.2f at 1450, %.1f dB x%.2f at 700" % [f_up[0].cue.gain_db, f_up[0].cue.pitch, s_up[0].cue.gain_db, s_up[0].cue.pitch] if sized else "no updates"))
	ok(sized and f_up.back().cue.gain_db < f_up[0].cue.gain_db - 5.0, "it dies away as the body slows")
	cm.tear.force = "sand"
	var sand: Array = slide(S, cm, 1450.0, true).got
	cm.tear.reset()
	ok(_sounds(sand, "tear.piece.").size() == 1, "on sand, the bite and the scrape only (%d piece(s))" % _sounds(sand, "tear.piece.").size())
	cm.tear.force = "paving"
	var road: Array = slide(S, cm, 1450.0, true).got
	cm.tear.reset()
	ok(_sounds(road, "tear.bed.feet.hard").size() > 0 and _sounds(road, "tear.bed.feet.soft").is_empty(), "a road scrapes hard")
	cm.tear.force = "ice"
	var ice: Array = slide(S, cm, 1450.0, true).got
	cm.tear.reset()
	cm.tear.force = "water"
	var wet: Array = slide(S, cm, 1450.0, true).got
	cm.tear.reset()
	ok(_sounds(ice, "tear.piece.ice").size() >= 2 and _sounds(wet, "tear.piece.").size() == 1, "ice throws pieces along the way, water only the bite (%d, %d)" % [_sounds(ice, "tear.piece.ice").size(), _sounds(wet, "tear.piece.").size()])
	cm.tear.force = "paving"
	var crawl: Array = slide(S, cm, 450.0, true).got
	cm.tear.reset()
	ok(_feet_sounds(crawl).is_empty(), "under the least speed, nothing")
	ok(_feet_sounds(slide(S, cm, 1450.0, false).got).is_empty(), "a lying slide is not this sound")
	cm.tear.reset()

	# the knock back the director carries: no slide, the body moved by a rush
	cm.tear.force = "soil"
	for row in [["slideShort", 280.0, true], ["bump", 280.0, true], ["slideShort", 90.0, false], ["drift", 280.0, false]]:
		cm.tear.reset()
		S.out.fx.clear()
		S.tick += 1
		f.slide = 0.0
		f.slideFeet = false
		f.vx = 0.0
		f.state = "free"
		f.y = WorldTerrain.groundY(S, f.x)
		var R := SimState.Rush.new()
		R.end = float(S.tick + 20) / 60.0
		f.rush = R
		SimFx.knockback(S, f, S.fighters[1], String(row[0]), float(row[1]), S.tick + 20)
		var evs: Array = S.out.fx.duplicate()
		var got: Array = []
		for n in range(1, 30):
			if n <= 20:
				f.x = SimWrap.wrap(f.x + float(row[1]) / 20.0)
				f.y = WorldTerrain.groundY(S, f.x)
			else:
				f.rush = null
			var out: Array = []
			cm.tear.consume(S, evs, out)
			evs = []
			S.tick += 1
			for c in out:
				got.append({"n": n, "cue": c})
		f.rush = null
		var heard: bool = not _sounds(got, "tear.bed.feet.").is_empty()
		var ended: bool = got.any(func(g): return String(g.cue.stop_group).begins_with("feet.") and int(g.n) == 21)
		ok(heard == row[2] and ended == row[2] and cm.tear._feet.is_empty() and cm.tear._knocks.is_empty(), "a carried %s of %d units: %s" % [row[0], int(row[1]), "scrapes, and stops when the carry does" if row[2] else "nothing"])

	# the slide's own wear is no blow while the feet are heard
	for on in [true, false]:
		cm.tear.cfg.feet["enabled"] = on
		cm.reset(5)
		f.slideFeet = true
		f.slide = 1200.0
		f.vx = 1200.0
		f.state = "launched"
		f.y = WorldTerrain.groundY(S, f.x)
		S.tick += 1
		cm.tear.consume(S, [], [])
		S.tick += 8
		S.out.fx.clear()
		SimFx.damage(S, f, S.fighters[1], 3.2, "", "impact", "", false)
		var heard_hits: int = cm.consume(S, S.out.fx.duplicate()).filter(func(c): return String(c.sound).begins_with("impact.")).size()
		ok(heard_hits == (0 if on else 1), "a skid's friction wear with the feet's sound %s: %d hit(s)" % ["on" if on else "off", heard_hits])
	S.out.fx.clear()
	f.slide = 0.0
	f.slideFeet = false
	cm.tear.cfg.feet["enabled"] = false
	cm.tear.reset()
	ok(_feet_sounds(slide(S, cm, 1450.0, true).got).is_empty(), "switched off, a slide on the feet is silent")
	f.slideFeet = false

	var lying: float = 0.0
	for id in ["tear.bed.rock", "tear.bed.soft", "tear.bed.wet"]:
		lying = maxf(lying, centroid(id))
	for id in ["tear.bed.feet.hard", "tear.bed.feet.soft"]:
		var c: float = centroid(id)
		ok(c <= lying * 1.25, "%s sits low: %.0f Hz by ear (the lying slide's brightest loop is %.0f)" % [id, c, lying])


func _end() -> void:
	print("tear check %s" % ("passed" if fails == 0 else "FAILED (%d)" % fails))
	quit(0 if fails == 0 else 1)


# Pile-On: two places to tear, and a player's own skid always gets one. Staged on a horde match: the slide's fields written by hand.
func crowd_rows(cm: AudioCues) -> void:
	print("7. a player's skid and the pack's")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {}, {"horde": true})
	if S.fighters.size() < 4:
		ok(false, "a Pile-On has no pack places at the start (%d bodies)" % S.fighters.size())
		SimCore.dispose(S)
		return
	cm.tear.cfg["enabled"] = true
	cm.tear.cfg.feet["enabled"] = false
	cm.reset(7)
	cm.tear.force = "rock"
	for i in [2, 3]:
		if S.fighters[i].hd.kind == 0:
			S.fighters[i].hd.kind = 1
	var on := func(i: int, x: float) -> void:
		var f = S.fighters[i]
		f.x = SimWrap.wrap(x)
		f.y = WorldTerrain.groundY(S, f.x)
		f.slideX0 = f.x
		f.slideD = 0.0
		f.slide = 3000.0
		f.vx = 3000.0
		f.slideFeet = false
		f.tumbleT = -1
		f.launchTier = 3.0
		f.state = "launched"
	var run := func(who: Array, ticks: int) -> Array:
		var got: Array = []
		for n in range(ticks):
			S.tick += 1
			for i in who:
				var f = S.fighters[i]
				f.x = SimWrap.wrap(f.x + 40.0)
				f.y = WorldTerrain.groundY(S, f.x)
				f.slideD += 40.0
			var out: Array = []
			cm.tear.consume(S, [], out)
			got.append_array(out)
		return got
	on.call(2, 1000.0)
	on.call(3, 5000.0)
	run.call([2, 3], 20)
	ok(cm.tear._tracks.has(2) and cm.tear._tracks.has(3), "two pack bodies take the two places")
	on.call(0, 9000.0)
	var first: Array = run.call([2, 3, 0], 1)
	var kept: Array = cm.tear._tracks.keys()
	ok(cm.tear._tracks.has(0) and cm.tear._tracks.size() == 2, "a player's skid takes a pack body's place (tears on %s)" % str(kept))
	ok(first.filter(func(c): return String(c.stop_group).begins_with("tear.")).size() == 1 and not first.any(func(c): return String(c.sound).begins_with("tear.heap.") or String(c.sound).begins_with("tear.after.")), "the one given up fades, with no thud and no settling")
	var other: int = 3 if cm.tear._tracks.has(2) else 2
	S.out.fx.clear()
	SimFx.damage(S, S.fighters[other], S.fighters[0], 3.2, "", "impact", "", false)
	ok(cm.tear.wear(S, S.out.fx[0]), "the skid with no place makes no punch of its own wear")
	S.out.fx.clear()
	run.call([2, 3, 0], 10)
	ok(not cm.tear._tracks.has(other), "it does not take the place back while both are held")
	S.fighters[0].slide = 0.0
	S.fighters[0].state = "down"
	var back: Array = run.call([2, 3], 1)
	var late: bool = cm.tear._tracks.has(other) and float(cm.tear._tracks[other].tr.next_s) > float(S.fighters[other].slideD)
	ok(late and back.any(func(c): return c.loop), "given a place again, its scrape starts and the steps it missed are passed over, not said late")
	cm.tear.reset()
	on.call(0, 1000.0)
	on.call(1, 5000.0)
	run.call([0, 1], 5)
	on.call(2, 9000.0)
	run.call([0, 1, 2], 5)
	ok(cm.tear._tracks.has(0) and cm.tear._tracks.has(1) and not cm.tear._tracks.has(2), "the pack never takes a player's place")

	# one place left to the pack: the body nearest a player has it, whatever its slot
	var held: int = int(cm.tear.cfg.max_tears)
	cm.tear.cfg["max_tears"] = 1
	cm.tear.reset()
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		f.slide = 0.0
		f.state = "free"
		if i < 2:
			f.out = false      # both seats played
			f.x = SimWrap.wrap(1000.0 + 100.0 * i)
	on.call(2, 3000.0)
	on.call(3, 1500.0)
	run.call([2, 3], 1)
	ok(cm.tear._tracks.keys() == [3], "the nearer pack body is heard first (tears on %s)" % str(cm.tear._tracks.keys()))
	cm.tear.cfg["max_tears"] = held

	# no crack where the picture stands no slab
	var cracks: Array = []
	for drawn in [2, 3]:
		cm.tear.slabs = drawn
		cm.tear.reset()
		for i in range(S.fighters.size()):
			S.fighters[i].slide = 0.0
			S.fighters[i].state = "free"
		on.call(2, 3000.0)
		var got: Array = run.call([2], 20)
		cracks.append(got.filter(func(c): return String(c.sound).begins_with("tear.piece.")).size())
		ok(got.any(func(c): return c.loop), "a pack body's skid scrapes, slabs or none")
	cm.tear.slabs = -1
	ok(cracks[0] == 0 and cracks[1] >= 2, "a slot the picture gives no slabs cracks none (%d), one it does cracks (%d)" % [cracks[0], cracks[1]])
	cm.tear.cfg["enabled"] = false
	cm.tear.reset()
	SimCore.dispose(S)


# A rolling body: the strikes are VFX's (staged here; its own rule in the last row, where it is in the build).
func roll_rows(cm: AudioCues) -> void:
	print("8. a rolling body")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {}, {"horde": false})
	cm.tear.cfg["enabled"] = true
	cm.tear.cfg.feet["enabled"] = false
	var roll := func(look: String, force: float) -> Array:
		cm.reset(7)
		cm.tear.force = look
		var f = S.fighters[0]
		f.x = 1000.0
		f.y = WorldTerrain.groundY(S, f.x)
		f.slideX0 = f.x
		f.slideD = 0.0
		f.slide = 1500.0
		f.vx = 1500.0
		f.slideFeet = false
		f.tumbleT = 0
		f.launchTier = 2.0
		f.state = "launched"
		cm.tear.hits = [{"slot": 0, "x": f.x, "force": force}]
		S.tick += 1
		f.slideD += 25.0
		var out: Array = []
		cm.tear.consume(S, [], out)
		cm.tear.hits = []
		return out.filter(func(c): return not c.loop and not c.update and String(c.stop_group) == "")
	var names := func(cs: Array) -> Array:
		return cs.map(func(c): return String(c.sound))
	var soil: Array = roll.call("soil", 1.0)
	var soft: Array = roll.call("soil", 0.0)
	ok(names.call(soil) == ["tear.heap.soft", "tear.piece.clod"], "a strike on soil: a thud and a clod (%s)" % str(names.call(soil)))
	ok(soil.size() == 2 and soft.size() == 2 and soil[0].gain_db > soft[0].gain_db, "a harder strike is louder")
	ok(names.call(roll.call("sand", 0.5)) == ["tear.heap.soft"], "on sand, the thud and no torn piece")
	ok(roll.call("water", 0.5).is_empty(), "on water, nothing")
	S.fighters[0].slide = 0.0
	S.fighters[0].state = "down"
	cm.reset(7)
	cm.tear.hits = [{"slot": 1, "x": 0.0, "force": 1.0}]
	var none: Array = []
	cm.tear.consume(S, [], none)
	ok(none.is_empty(), "a body with no place among the tears strikes unheard")
	cm.tear.hits = []
	if cm.tear._rolls == null:
		print("  (VFX's RollStrikes is not in this build: its row is not run)")
	else:
		cm.tear.real = true
		cm.tear.force = "soil"      # (the rows above leave it on water, where nothing is heard)
		var got: Array = slide(S, cm, 1500.0, false, 2.0, 1).got
		ok(cm.tear.found > 0 and not _sounds(got, "tear.heap.").is_empty(), "VFX's rule finds the strike a roll starts with (%d found, %d thud(s) heard)" % [cm.tear.found, _sounds(got, "tear.heap.").size()])
		cm.tear.real = false
	cm.tear.force = ""
	cm.tear.cfg["enabled"] = false
	cm.tear.reset()
	SimCore.dispose(S)
