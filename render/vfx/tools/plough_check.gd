extends "res://render/vfx/tools/effects_check.gd"
const RealThrow := preload("res://render/vfx/tools/real_throw.gd")
## The earth a ploughing body throws (rows of their own). Headless: godot --path . --script res://render/vfx/tools/plough_check.gd


func _run() -> void:
	WorldPin.oldOpening()
	SimHorde.enabled()
	SimHorde.on_ = false
	_plough_rows()
	_turn_rows()
	_jet_rows()
	print("\nrows passed" if fails == 0 else "\nrows FAILED (%d)" % fails)
	quit(0 if fails == 0 else 1)


func _plough_rows() -> void:
	print("the earth a ploughing body throws")
	_check(VfxPlough.on() == (VfxHub.new().plough != null), "the hub holds them only when switched on (%s here)" % ("on" if VfxPlough.on() else "off, as they ship"))
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var bh: float = VfxSkidSteps.BH
	var x0: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var wrote: Array = [0]
	var peak: Array = [0.0, 0.0]      # the highest thrown in the first third of the slide and in the last
	var puffs_at_stop: Array = [0]
	# a slide from 3,000, braking to a stop, by a thrower of the given tier
	var slide := func(tier: int, look: String, feet: bool) -> VfxPlough:
		var pl := VfxPlough.new()
		pl.reset(3)
		pl.look_over = look
		var debris = VfxHub.new().debris
		debris.reset(3)
		var f = S.fighters[0]
		f.state = "launched"
		f.launchTier = float(tier)
		f.slideFeet = feet
		var d: float = 0.0
		var v: float = 3000.0
		for t in range(90):
			if v <= 100.0:
				break
			d += v / 60.0
			v -= 35.0
			f.slide = v
			f.x = SimWrap.wrap(x0 + d)
			f.vx = v
			var had: String = str(SimHash.stateHash(S).gameplay)
			var before: int = pl.pieces.size()
			pl.step(S, debris)
			if str(SimHash.stateHash(S).gameplay) != had:
				wrote[0] += 1
			for i in range(before, pl.pieces.size()):
				var third: int = 0 if v > 2000.0 else (1 if v < 1100.0 else -1)
				if third >= 0:
					peak[third] = maxf(peak[third], pl.pieces[i].up)
		f.slide = 0.0
		f.vx = 0.0
		f.state = "down"
		var made: int = pl.made
		var p0: int = pl.puffs
		for t in range(60):
			pl.step(S, debris)
		puffs_at_stop[0] = pl.puffs - p0 + pl.made - made
		return pl

	var by_tier: Array = []
	for tier: int in [1, 2, 3, 4]:
		by_tier.append(slide.call(tier, "turf", false))
	var n: Array = by_tier.map(func(p): return p.made)
	_check(n[0] < n[1] and n[1] < n[2] and n[2] < n[3] and n[0] >= 4, "more is thrown the higher the tier: %s pieces" % str(n))
	_check(puffs_at_stop[0] == 0, "nothing new is thrown at or after the stop")
	peak[0] = 0.0
	peak[1] = 0.0
	var four: VfxPlough = slide.call(4, "turf", false)
	var c: Dictionary = VfxPlough.cfg()
	_check(peak[0] <= float(c["ahead_bh"][3]) * bh + 0.1 and peak[0] > peak[1] * 1.8, "it flies highest while fast and low by the end (%.2f, then %.2f body heights)" % [peak[0] / bh, peak[1] / bh])
	var again: VfxPlough = slide.call(4, "turf", false)
	var tag := func(p) -> String: return "%.2f %.2f %.2f" % [p.x1, p.z1, p.up]
	_check(four.pieces.map(tag) == again.pieces.map(tag), "the same slide throws the same pieces twice")
	_check(wrote[0] == 0, "nothing the sim hashes is written")
	_check(four.runs[0] != null and four.runs[0].pile.is_empty() and four.pieces.size() <= int(c["cap"]), "the pile comes to rest at the stop, %d pieces held (%d at most)" % [four.pieces.size(), int(c["cap"])])
	var rest: Array = four.pieces.filter(func(p): return p.lift > 0.0)      # what was the pile, lying as the heap
	var sizes: Array = rest.map(func(p): return p.size / bh)
	_check(not sizes.is_empty() and sizes.min() < 0.3 and sizes.max() <= float(c["pile_size_bh"][1]) + 0.001, "the heap is earth, not boulders: %d lumps and crumbs from %.2f to %.2f body heights" % [rest.size(), sizes.min() if not sizes.is_empty() else 0.0, sizes.max() if not sizes.is_empty() else 0.0])
	var grassy := VfxPlough.new()      # the slide above is through a city (stone); this heap is on the plains
	grassy.reset(3)
	grassy.look_over = "soil"
	var thrower = S.fighters[0]
	for k in range(400):
		thrower.x = SimWrap.wrap(float(k) * 24.0 * SimConst.PS)
		if WorldBiomes.biomeAt(thrower.x) == "plains":
			break
	var run := VfxPlough.Run.new()
	grassy._heap(S, thrower, 0, run, 4)
	var leaning: Array = run.pile.filter(func(h): return h.tip > 0.0)
	_check(not leaning.is_empty() and leaning.size() < run.pile.size() and leaning.all(func(h): return h.top.g > h.top.r), "on grass some of the heap carries green on a top leaned to the camera: %d of %d" % [leaning.size(), run.pile.size()])
	var sand = slide.call(3, "sand", false)
	var heap: Array = sand.pieces.filter(func(p): return p.flat < 1.0)
	_check(sand.made == 0 and not heap.is_empty(), "sand throws none of these (its own dust does) and heaps at the front, %d wide low lumps" % heap.size())
	_check(slide.call(3, "turf", true).made == 0, "a skid on the feet ploughs nothing")

	# where turf tears: the wall's own earth, grass on about one in three
	var big: VfxPlough = slide.call(4, "turf", false)
	var grassed: int = 0
	var rng := SimRng.new(5)
	var id: int = RenderBiomeLook.id_of("plains")
	var soil: Color = RenderCraterBands.tones_of(id)[1]
	var earthy: bool = true
	for k in range(600):
		var turf: bool = rng.range_(0.0, 1.0) < float(c["turf_share"])
		var cols: Array = VfxPlough.colours(rng, "clod", id, turf)
		if cols[0] == VfxSkid.pal_of(id)["top"]:
			grassed += 1
		if cols[1] != soil and cols[1] != soil.lerp(RenderCraterBands.tones_of(id)[0], 0.5):
			earthy = false
	_check(earthy and grassed >= 140 and grassed <= 240, "on grass the pieces are the wall's earth, %d in 600 with grass" % grassed)

	# thrown ahead from the ground's open edge when the view has one (Rendering's plough), from the body's front when not
	var starts := func(edge: float) -> Array:
		var lp := VfxPlough.new()
		lp.reset(3)
		lp.look_over = "turf"
		var g = S.fighters[0]
		g.state = "launched"
		g.launchTier = 4.0
		g.slideFeet = false
		g.slide = 3000.0
		g.vx = 3000.0
		g.x = x0
		var out: Array = []
		for t in range(30):
			lp.step(S)
			if not is_nan(edge):
				lp.runs[0].edge = SimWrap.wrap(x0 + edge)
				lp.runs[0].edge_tick = lp.tick
		for q in lp.pieces:
			out.append(SimWrap.sdx(x0, q.x0))
		return out
	var plain: Array = starts.call(NAN)
	var edged: Array = starts.call(6.0 * bh)
	_check(plain.max() < 1.5 * bh and edged.max() > 5.5 * bh and plain.size() == edged.size(), "ahead leaves from the open edge when there is one (%.1f body heights out, %.1f without)" % [edged.max() / bh, plain.max() / bh])

	# cover: fast, up to 15 ticks at a time, then 30 without; slow or stopped, never
	var pl := VfxPlough.new()
	pl.reset(3)
	pl.look_over = "turf"
	var f = S.fighters[0]
	f.state = "launched"
	f.launchTier = 3.0
	f.slideFeet = false
	f.slide = 3000.0
	f.vx = 3000.0
	f.x = x0
	var got: Array = []
	for t in range(70):
		pl.step(S)
		var may: bool = pl.may_cover(0, S)
		got.append(may)
		pl.count_cover(0, may)
	var first: int = got.find(false)
	var back: int = got.find(true, first)
	_check(first == 15 and back - first >= 30, "a fast body may be covered %d ticks at a time, then %d clear" % [first, back - first])
	f.slide = 1200.0
	pl.step(S)
	_check(not pl.may_cover(0, S), "under half the touch's speed, never")
	_check(not pl.may_cover(1, S), "a fighter who isn't sliding, never")

	var view := VfxPloughView.new()
	get_root().add_child(view)
	view.ground_over = func(_x, _z): return 0.0
	view.update(four, S, x0 + 30.0 * bh, 8000.0)
	_check(view.drawn >= four.pieces.size() * 0.9 and view.get_child_count() == 2, "the view draws them in two instanced meshes (%d)" % view.drawn)
	view.ground_over = func(_x, _z): return 60.0      # the ground rises under what lies there, as the end's heap does
	for t in range(int(c["settle_ticks"][2])):
		four.tick += 1
		view.update(four, S, x0 + 30.0 * bh, 8000.0)
	var lain: Array = four.pieces.filter(func(p): return not is_nan(p.y0) and four.at(p).k >= 1.0)
	var up: int = lain.filter(func(p): return p.y1 == 60.0).size()
	_check(not lain.is_empty() and up == lain.size(), "what has landed rises with the ground within %d ticks: %d of %d" % [int(c["settle_ticks"][2]), up, lain.size()])
	# Reduce flashing: flung chunks stand closer in brightness to what they pass
	var k: Dictionary = c["calm"]
	var was: bool = k["enabled"]
	var light := Color(0.85, 0.55, 0.35)
	var dark := Color(0.2, 0.14, 0.1)
	var down: Color = VfxPloughView.soft_tone(light, 1.0, float(k["mid"]), float(k["keep"]))
	var up_: Color = VfxPloughView.soft_tone(dark, 1.0, float(k["mid"]), float(k["keep"]))
	_check(VfxPloughView.luminance(down) < VfxPloughView.luminance(light) * 0.75 and VfxPloughView.luminance(up_) > VfxPloughView.luminance(dark) * 1.5 and down.r > down.g and down.g > down.b, "a light chunk comes down (%.2f to %.2f) and a dark one up (%.2f to %.2f), both still brown" % [VfxPloughView.luminance(light), VfxPloughView.luminance(down), VfxPloughView.luminance(dark), VfxPloughView.luminance(up_)])
	var tones: Array = []
	for state: Array in [[false, true], [true, false], [true, true]]:      # [Reduce flashing, the switch]
		view.calm = state[0]
		k["enabled"] = state[1]
		view.update(four, S, x0 + 30.0 * bh, 8000.0)
		tones.append(four.pieces.filter(func(p): return not p.soft.is_empty()).size())
	k["enabled"] = was
	view.calm = false
	_check(tones[0] == 0 and tones[1] == 0 and tones[2] > 0, "only with the switch and Reduce flashing both on are any tones softened (%d, %d, %d)" % tones)
	var chips: VfxPlough = slide.call(4, "rock", false)
	var stones: int = chips.pieces.filter(func(p): return p.stone).size()
	_check(stones == chips.pieces.size() and stones > 0 and not run.pile.is_empty() and run.pile.all(func(h): return not h.stone) and float(k["keep_rock"]) <= float(k["keep"]), "rock chips are marked (%d of %d), earth on the plains is not, and rock goes at least as far" % [stones, chips.pieces.size()])
	view.clear()
	_check(view.drawn == 0, "a new match leaves none")
	view.queue_free()


## A real throw, then the line turns under what it left: every piece stays where it lies on the planet.
func _turn_rows() -> void:
	var pl := VfxPlough.new()
	pl.reset(3)
	var debris = VfxHub.new().debris
	debris.reset(3)
	var off := [0, 0]      # new pieces, and of those the ones that start off ground that isn't breaking
	var S: SimState = RealThrow.run(3.0, func(at):
		pl.step(at, debris)
		var f = at.fighters[1]
		var run = pl.runs[1]
		if run == null or f.slide <= 0.0:
			return
		var bh: float = VfxSkidSteps.BH
		var half: float = VfxSkid.half_width(f, pl._ground_kind(at, f)[0])
		for p in pl.pieces:
			if p.born != pl.tick:
				continue
			off[0] += 1
			var along: float = SimWrap.sdx(f.x, p.x0) * run.dir
			if along < -bh * 1.15 or along > run.off + bh * 0.8 or absf(p.z0 - f.z) > half * 1.1:
				off[1] += 1)
	_check(off[0] >= 40 and off[1] == 0, "every new piece starts on ground that's breaking: the front edge, the sides or the drop (%d new, %d elsewhere)" % [off[0], off[1]])
	var places := func() -> Array:
		var out: Array = []
		for p in pl.pieces:
			out.append(Vector2(p.x0, p.z0))
			out.append(Vector2(p.x1, p.z1))
		return out
	var had: Array = RealThrow.points(S, places.call())
	var n: int = pl.pieces.size()
	RealThrow.turn(S)
	var before: float = RealThrow.worst(S, places.call(), had)
	pl.keep(S)
	var after: float = RealThrow.worst(S, places.call(), had)
	_check(n >= 20 and after < 3.0 and before > 300.0, "a real throw, the line turned %.0f degrees: %d pieces each within %.2f units of its own spot (left where they were kept, %.0f off)" % [RealThrow.TURN_DEG, n, after, before])
	# the stop: the slide's own end makes no burst and no puff for a body that ploughed
	var hub = VfxHub.new()
	hub.reset(S, 3)
	var f = S.fighters[1]
	var end := {"x1": f.x, "z1": f.z, "w": 120.0, "energy": 12.0, "variant": "ground", "owner": 0}
	var made := func() -> int:
		# the plough has had him launched and sliding, as in a match (it takes nobody on his feet)
		hub.plough = VfxPlough.new()
		hub.plough.reset(3)
		hub.earth.plough = hub.plough
		f.state = "launched"
		f.slide = 2000.0
		f.vx = 2000.0
		hub.plough.step(S)
		hub.debris.reset(3)
		hub.earth.on_slide_end(S, end)
		return hub.debris.bits.size()
	var was: bool = bool(VfxPlough.cfg()["enabled"])      # the row sets the switch itself: it holds in either state
	VfxPlough.cfg()["enabled"] = true
	var ploughed: int = made.call()
	f.slideFeet = true
	var feet: int = made.call()
	f.slideFeet = false
	VfxPlough.cfg()["enabled"] = false
	var today: int = made.call()
	VfxPlough.cfg()["enabled"] = was
	_check(ploughed == 0 and feet > 0 and today > 0, "nothing bursts at the stop of a ploughed slide (%d bits; on the feet %d, switched off %d)" % [ploughed, feet, today])
	_muted_rows(S)
	SimCore.dispose(S)


## The old puffs and chunks at the touch, the end and the stop stand aside only for a body that has the new earth: not for a felled pack body (the plough serves
## the first four slots), not for one that slams straight down and never slides.
func _muted_rows(S: SimState) -> void:
	var had: int = S.fighters.size()
	while S.fighters.size() < 6:
		var d = SimRoster.createFighter(FighterData.def(FighterData.order()[0]), 0.0, "pack%d" % S.fighters.size(), true)
		d.x = SimWrap.wrap(S.fighters[1].x + 40.0 * S.fighters.size())      # on the same dry ground
		S.fighters.append(d)
	var was: bool = bool(VfxPlough.cfg()["enabled"])
	# one journey of body i: [bits at the touch, at its end, at the slide's stop]
	var journey := func(on: bool, i: int, slides: bool) -> Array:
		VfxPlough.cfg()["enabled"] = on
		var hub = VfxHub.new()
		hub.reset(S, 3)
		var f = S.fighters[i]
		var keep: Array = [f.state, f.slide, f.slideFeet, f.vx, f.y]
		f.state = "launched"
		f.slideFeet = false
		f.vx = 3000.0
		f.slide = 0.0
		f.y = WorldTerrain.groundY(S, f.x, f.z)
		if hub.plough != null:
			hub.plough.step(S)
		f.slide = 3000.0 if slides else 0.0
		if hub.plough != null:
			hub.plough.step(S)
		var ev := {"actor": i, "x": f.x, "y": f.y, "z": f.z, "spd": 2500.0, "kind": "skid" if slides else "slam", "surface": "soil", "type": "land"}
		hub.debris.reset(3)
		hub.earth.on_contact(S, ev)
		var touch: int = hub.debris.bits.size()
		f.state = "free"      # the sim ends the journey, the plough steps, then the events are read
		f.slide = 0.0
		if hub.plough != null:
			hub.plough.step(S)
		hub.debris.reset(3)
		for kind in ["tumble_end", "journey_end"]:
			hub.earth.on_contact(S, {"type": kind, "actor": i, "x": f.x, "y": f.y, "z": f.z, "kind": "rest"})
		var end_: int = hub.debris.bits.size()
		hub.debris.reset(3)
		hub.earth.on_slide_end(S, {"x1": f.x, "z1": f.z, "w": 120.0, "energy": 12.0, "variant": "ground", "owner": 0 if i != 0 else 1})
		var stop: int = hub.debris.bits.size()
		f.state = keep[0]
		f.slide = keep[1]
		f.slideFeet = keep[2]
		f.vx = keep[3]
		f.y = keep[4]
		return [touch, end_, stop]
	var pack_on: Array = journey.call(true, 5, true)
	var pack_off: Array = journey.call(false, 5, true)
	_check(pack_on == pack_off and pack_off[0] > 0 and pack_off[1] > 0 and pack_off[2] > 0, "a felled pack body keeps its puffs and chunks at the touch, the end and the stop (%s, switched off %s)" % [str(pack_on), str(pack_off)])
	var slam_on: Array = journey.call(true, 1, false)
	var slam_off: Array = journey.call(false, 1, false)
	_check(slam_on == slam_off and slam_off[0] > 0 and slam_off[1] > 0 and slam_off[2] > 0, "so does one that slams straight down and never slides (%s, switched off %s)" % [str(slam_on), str(slam_off)])
	var dug_on: Array = journey.call(true, 1, true)
	var dug_off: Array = journey.call(false, 1, true)
	_check(dug_on[0] < dug_off[0] and dug_on[1] == 0 and dug_on[2] == 0, "one that ploughs still has the smaller cloud at the touch and none at the end or the stop (%s, switched off %s)" % [str(dug_on), str(dug_off)])
	VfxPlough.cfg()["enabled"] = was
	S.fighters.resize(had)
## The two jets from a digging fighter's hands.
func _jet_rows() -> void:
	print("earth from the hands of a fighter digging in")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var bh: float = VfxSkidSteps.BH
	var k: Dictionary = VfxPlough.cfg()["hands"]
	var was: bool = k["enabled"]
	var x0: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var f = S.fighters[0]
	var wrote: Array = [0]
	# a slide at 2,000 with or without a dig; the hands stand where Animation had them on a real throw
	var slide := func(on: bool, dig: bool, ticks: int, pl: VfxPlough) -> Array:
		k["enabled"] = on
		pl.look_over = "soil"
		pl.hands_over = func(_S, g): return [[SimWrap.wrap(g.x + 37.0), g.z], [SimWrap.wrap(g.x + 6.0), g.z]]
		f.state = "launched"
		f.launchTier = 3.0
		f.slideFeet = false
		f.skd = SimState.SkidState.new()
		f.skd.dig = dig
		var new: Array = []
		for t in range(ticks):
			f.slide = 2000.0
			f.vx = 2000.0
			f.x = SimWrap.wrap(x0 + float(t) * 2000.0 / 60.0)
			var had: String = str(SimHash.stateHash(S).gameplay)
			pl.step(S)
			if str(SimHash.stateHash(S).gameplay) != had:
				wrote[0] += 1
			for q in pl.pieces:
				if q.jet and q.born == pl.tick:
					new.append([q, SimWrap.sdx(f.x, q.x0)])
		return new
	var make := func() -> VfxPlough:
		var pl := VfxPlough.new()
		pl.reset(3)
		return pl
	var off: Array = slide.call(false, true, 30, make.call())
	var idle: Array = slide.call(true, false, 30, make.call())
	var pool: VfxPlough = make.call()
	var dug: Array = slide.call(true, true, 30, pool)
	_check(off.is_empty() and idle.is_empty() and dug.size() >= 60, "only with the switch on and the hands dug in: %d, %d, %d pieces in half a second" % [off.size(), idle.size(), dug.size()])
	var from: Array = dug.map(func(e): return e[1])
	_check(not from.is_empty() and from.min() >= 6.0 - 2000.0 / 60.0 - 1.0 and from.max() <= 38.0, "they leave from the hands, or the stretch a hand swept this tick (%.0f to %.0f units from the body)" % [from.min() if not from.is_empty() else 0.0, from.max() if not from.is_empty() else 0.0])
	var back: int = dug.filter(func(e): return SimWrap.sdx(e[0].x0, e[0].x1) < 2000.0 * e[0].air).size()
	var high: Array = dug.map(func(e): return e[0].up / bh)
	_check(back == dug.size() and not high.is_empty() and high.max() <= float(k["up_bh"][1]) + 0.001, "they fall back along the slide, and stay low (%.2f body heights at most)" % (high.max() if not high.is_empty() else 0.0))
	f.skd.dig = false
	var life: int = int(ceil(float(k["air_s"][1]) * 60.0)) + int(k["linger_ticks"]) + 1
	for t in range(life):
		pool.step(S)
	_check(pool.pieces.filter(func(q): return q.jet).is_empty(), "and are gone %d ticks after the hands come up" % life)
	var full: VfxPlough = make.call()
	for i in range(int(VfxPlough.cfg()["cap"])):
		var q := VfxPlough.Piece.new()
		q.air = 100.0
		full.pieces.append(q)
	slide.call(true, true, 30, full)
	_check(full.jets_made > 0 and full.pieces.size() <= int(VfxPlough.cfg()["cap"]), "with the pool full the oldest go first, as ever: %d held of %d at most" % [full.pieces.size(), int(VfxPlough.cfg()["cap"])])
	_check(wrote[0] == 0, "the jets write nothing the sim hashes")
	k["enabled"] = was
	f.skd = null
