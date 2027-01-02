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
	_feet_rows()
	_slot_rows()
	_join_rows()
	_roll_rows()
	print("\nrows passed" if fails == 0 else "\nrows FAILED (%d)" % fails)
	quit(0 if fails == 0 else 1)


func _plough_rows() -> void:
	print("the earth a ploughing body throws")
	_check(VfxPlough.on() == (VfxHub.new().plough != null), "the hub holds them only when switched on (%s here)" % ("on" if VfxPlough.on() else "off, as they ship"))
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var bh: float = VfxSkidSteps.BH
	var x0: float = _soil_place(S, "the slides")
	var wrote: Array = [0]
	var peak: Array = [0.0, 0.0]      # the highest thrown in the first third of the slide and in the last
	var puffs_at_stop: Array = [0]
	# a slide from 3,000, braking to a stop, by a thrower of the given tier
	var place: Array = [x0]      # an array, so a row can move the slide (a lambda keeps its own copy of a plain value)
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
			f.x = SimWrap.wrap(float(place[0]) + d)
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
	var feet_was: bool = bool(VfxPlough.cfg()["feet"]["enabled"])
	VfxPlough.cfg()["feet"]["enabled"] = false
	_check(slide.call(3, "turf", true).made == 0, "with feet.enabled off, a skid on the feet ploughs nothing")
	VfxPlough.cfg()["feet"]["enabled"] = feet_was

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
	var pictures: int = ceili(float(four.pieces.size()) / 4.0)      # four new pieces are read a picture
	for k in pictures:
		view.update(four, S, x0 + 30.0 * bh, 8000.0)
	print("  drawn after %d pictures" % pictures)
	_check(view.drawn >= four.pieces.size() * 0.9 and view.get_child_count() == 2, "the view draws them in two instanced meshes (%d)" % view.drawn)
	var had: Array = four.pieces.filter(func(p): return not is_nan(p.y0))
	for q in had:
		q.late = true      # past its one late look, so only a reported dig moves it
	view.ground_over = func(_x, _z): return 60.0      # the ground rises under what lies there, as the end's heap does
	for t in range(int(c["settle_ticks"][2])):
		four.tick += 1
		view.update(four, S, x0 + 30.0 * bh, 8000.0)
	var moved: int = had.filter(func(p): return p.y1 == 60.0).size()
	_check(moved == 0, "control, no dig reported: a lying piece keeps its height (%d moved)" % moved)
	for q in four.pieces:
		VfxGround.dug([{"type": "crater", "x": q.x1}])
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
	# the rock row stands on rock World finds, on the first planet that has it (every other slide is on soil).
	# At tier 4 the pieces reach 2679 ahead of the start (measured); the middle is 1300 on, and half covers
	# that with about 150 to spare at each end.
	var half: float = 1450.0
	var rock_stage: bool = false
	var tried: Array = []
	for pick: Array in [[7, "big"], [4, "big"], [5, "big"], [9, "big"], [6, ""], [1, ""], [2, ""]]:
		var setup: Dictionary = {} if pick[1] == "" else {"planet": pick[0], "planetGen": 3, "planetSize": pick[1]}
		SimConst.setPlanet(WorldPlanetSize.colsOf(setup))
		SimCore.newMatch(S, 6 if pick[1] != "" else int(pick[0]), {}, setup.duplicate(true))
		var rk: Dictionary = load("res://sim/world/tools/find_ground.gd").rock(S, SimWrap.wrap(2250.0 * SimConst.PS), half)
		if bool(rk.get("ok", false)):
			rock_stage = true
			place[0] = SimWrap.wrap(float(rk["x"]) - 1300.0)
			var at: float = float(rk["x"])
			var bm: String = WorldBiomes.biomeAt(at)
			print("  at x %.0f z 0: finder ground %.0f, rock above %s; effect surfaceAt %s, palette top %s, kind_of(rock) %s" % [at, WorldTerrain.groundY(S, at), str(RenderBiomeLook.ROCK_ABOVE.get(bm, "none")), str(WorldContact.surfaceAt(S, at)), str(VfxSkid.pal_of(RenderBiomeLook.id_of(bm))["top"]), VfxPlough.kind_of("rock", RenderBiomeLook.id_of(bm))])
			print("  stage for the rock chips: %s %d, size %s, ground %s, x %.0f" % ["planet" if pick[1] != "" else "match seed", pick[0], pick[1] if pick[1] != "" else "default", WorldBiomes.biomeAt(float(rk["x"])), float(rk["x"])])
			break
		tried.append("%s%d: %s" % [pick[1], pick[0], str(rk.get("why", ""))])
	if not rock_stage:
		_check(false, "no stage for the rock chips: no bare rock %.0f units to each side on any planet asked (%s)" % [half, "; ".join(tried)])
	var chips: VfxPlough = slide.call(4, "rock", false)
	if rock_stage:
		var lo: float = 0.0
		var hi: float = 0.0
		for p in chips.pieces:
			var d_: float = SimWrap.sdx(float(place[0]), p.x1)
			lo = minf(lo, d_)
			hi = maxf(hi, d_)
		print("  the rock slide's pieces reach %.0f behind its start and %.0f ahead of it" % [-lo, hi])
	# back to the match the other rows use
	place[0] = x0
	SimConst.setPlanet(WorldPlanetSize.colsOf({}))
	SimCore.newMatch(S, 6)
	var stones: int = chips.pieces.filter(func(p): return p.stone).size()
	if rock_stage:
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
	var roll_was: bool = bool(VfxPlough.cfg()["roll"]["enabled"])      # the row is about the stream of a lying body; a rolling one has none (_roll_rows)
	VfxPlough.cfg()["roll"]["enabled"] = false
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
	VfxPlough.cfg()["roll"]["enabled"] = roll_was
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
	var feet_on_was: bool = bool(VfxPlough.cfg()["feet"]["enabled"])
	VfxPlough.cfg()["feet"]["enabled"] = false
	f.slideFeet = true
	var feet: int = made.call()
	VfxPlough.cfg()["feet"]["enabled"] = true
	var feet_ploughed: int = made.call()
	f.slideFeet = false
	VfxPlough.cfg()["feet"]["enabled"] = feet_on_was
	VfxPlough.cfg()["enabled"] = false
	var today: int = made.call()
	VfxPlough.cfg()["enabled"] = was
	_check(ploughed == 0 and feet_ploughed == 0 and feet > 0 and today > 0, "nothing bursts at the stop of a ploughed slide, on the feet too with feet.enabled (%d bits; on the feet %d, with it off %d; switched off %d)" % [ploughed, feet_ploughed, feet, today])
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
	var piled := [false]      # the last journey laid a pile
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
		piled[0] = hub.plough != null and hub.plough.runs.size() > i and hub.plough.runs[i] != null and not hub.plough.runs[i].pile.is_empty()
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
	var every_was: bool = bool(VfxPlough.cfg()["every_slot"])
	VfxPlough.cfg()["every_slot"] = false
	var pack_on: Array = journey.call(true, 5, true)
	var pack_off: Array = journey.call(false, 5, true)
	_check(pack_on == pack_off and pack_off[0] > 0 and pack_off[1] > 0 and pack_off[2] > 0, "with every_slot off, a felled pack body keeps its puffs and chunks at the touch, the end and the stop (%s, switched off %s)" % [str(pack_on), str(pack_off)])
	VfxPlough.cfg()["every_slot"] = true
	var all_on: Array = journey.call(true, 5, true)
	_check(piled[0] and all_on[0] < pack_off[0] and all_on[1] == 0 and all_on[2] == 0, "with every_slot it has the new earth, and the old stands aside as for anyone who ploughs (%s)" % str(all_on))
	VfxPlough.cfg()["every_slot"] = every_was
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


## A knock back on the feet: the long skid (the sim's slide) and the short one (a carry, with no slide of its own).
## The place these rows stand: soil, asked of World, not a fixed place (the ground moves). None found is red.
func _soil_place(S, what: String) -> float:
	var from: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var at: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(S, from)
	var x: float = float(at.get("x", from))
	if not bool(at.get("ok", false)):
		_check(false, "no stage for %s: no soil on this planet (match seed 6): %s" % [what, str(at.get("why", ""))])
	else:
		print("  stage for %s: planet of match seed 6, ground %s, x %.0f" % [what, WorldBiomes.biomeAt(x), x])
	return x


func _feet_rows() -> void:
	print("a knock back on the feet throws earth")
	var was: Dictionary = VfxPlough.cfg()["feet"].duplicate()
	var was_on: bool = VfxPlough.on()
	VfxPlough.cfg()["enabled"] = true
	var bh: float = VfxSkidSteps.BH
	_check(VfxPlough.force_level(600.0, 3.5 * bh) == 2.0 and VfxPlough.force_level(1450.0, 8.0 * bh) == 3.0 and VfxPlough.force_level(9000.0, 90.0 * bh) == 3.0, "its size is its speed and length, between the levels in the data")
	_check(VfxPlough._at([24, 40, 62, 84], 3.0) == 62.0 and VfxPlough._at([24, 40, 62, 84], 2.5) == 51.0, "a whole level is that tier's own number")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var f = S.fighters[1]
	f.x = _soil_place(S, "the knock back on the feet")
	f.z = 0.0
	f.y = WorldTerrain.groundY(S, f.x)
	var ev := SimState.FxEvent.new()
	ev.type = "knockback"
	ev.victim = 1.0
	ev.amount = 3.5 * bh
	ev.x = f.x
	for on: bool in [false, true]:
		VfxPlough.cfg()["feet"]["enabled"] = on
		# the short one: carried 3.5 body heights in 20 ticks, no slide
		var pl := VfxPlough.new()
		pl.reset(3)
		pl.look_over = "soil"
		var x0: float = f.x
		var r := SimState.Rush.new()
		r.end = S.T + 20.0 / 60.0
		f.rush = r
		f.state = "free"
		f.slide = 0.0
		f.slideFeet = false
		ev.kind = "slideShort"
		ev.n = S.tick + 20
		pl.knock(S, ev)
		var covered: bool = false
		for i in range(20):
			S.tick += 1
			f.x = SimWrap.wrap(x0 + 3.5 * bh * float(i + 1) / 20.0)
			pl.step(S)
			covered = covered or pl.may_cover(1, S)
		var thrown: int = pl.pieces.size()
		var run = pl.runs[1]
		if on:
			_check(thrown >= 15 and run != null and not run.pile.is_empty(), "the short knock back throws a pile and clods (%d)" % thrown)
			_check(run != null and run.level >= 2.0 and run.level < 2.4, "at tier 1 it is sized as a tier 2 slide or a little over (level %.2f)" % (run.level if run != null else 0.0))
			_check(not covered, "earth never covers a fighter standing in it")
			f.rush = null
			S.tick += 1
			pl.step(S)
			_check(pl.runs[1] == null and pl.pieces.size() > thrown, "when he stops, the pile lies where it is")
		else:
			_check(thrown == 0 and run == null, "off, a knock back throws nothing")
		f.x = x0
		f.rush = null
		# the long one: the sim's slide on the feet, braking from 1,450
		var pl2 := VfxPlough.new()
		pl2.reset(3)
		pl2.look_over = "rock"
		ev.kind = "slideLong"
		ev.amount = 8.0 * bh
		ev.n = S.tick + 60
		f.state = "launched"
		f.slideFeet = true
		f.vx = 1450.0
		pl2.knock(S, ev)
		var v: float = 1450.0
		while v > 40.0:
			S.tick += 1
			f.slide = v
			f.x = SimWrap.wrap(f.x + v / 60.0)
			pl2.step(S)
			v -= 30.0
		if on:
			_check(pl2.runs[1] != null and pl2.runs[1].level > 2.8 and pl2.pieces.size() >= 25, "a tier 4 skid on the feet is near the film's size or over it (level %.2f, %d pieces)" % [pl2.runs[1].level if pl2.runs[1] != null else 0.0, pl2.pieces.size()])
			var slabs: int = 0
			for p: VfxPlough.Piece in pl2.pieces:
				if p.flat < 0.5:
					slabs += 1
			_check(slabs >= 6, "torn slabs lie along it (%d)" % slabs)
		else:
			_check(pl2.pieces.is_empty(), "off, a skid on the feet throws nothing")
		f.x = x0
		f.slide = 0.0
		f.slideFeet = false
		f.state = "free"
		ev.amount = 3.5 * bh
	VfxPlough.cfg()["feet"] = was
	VfxPlough.cfg()["enabled"] = was_on
	SimCore.dispose(S)


func _slot_rows() -> void:
	print("earth in every fighter slot, and the cap")
	var was_on: bool = VfxPlough.on()
	var was_every: bool = bool(VfxPlough.cfg()["every_slot"])
	var was_cap: int = int(VfxPlough.cfg()["cap"])
	VfxPlough.cfg()["enabled"] = true
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	while S.fighters.size() < 8:
		S.fighters.append(SimRoster.createFighter(FighterData.def(FighterData.order()[0]), S.fighters[0].x, "p%d" % (S.fighters.size() + 1), true))
	var bh: float = VfxSkidSteps.BH
	var x0: float = S.fighters[0].x
	S.fighters[1].x = x0
	for every: bool in [false, true]:
		VfxPlough.cfg()["every_slot"] = every
		var pl := VfxPlough.new()
		pl.reset(3)
		pl.look_over = "soil"
		var f = S.fighters[5]
		f.state = "launched"
		f.launchTier = 2.0
		f.x = SimWrap.wrap(x0 + 3.0 * bh)
		for t in range(30):
			f.slide = 2000.0
			f.vx = 2000.0
			f.x = SimWrap.wrap(f.x + 2000.0 / 60.0)
			pl.step(S)
		if every:
			_check(pl.pieces.size() > 10 and pl.runs.size() == 8 and pl.runs[5] != null and not pl.runs[5].pile.is_empty(), "a body in the sixth slot ploughs with its pile and clods (%d)" % pl.pieces.size())
		else:
			_check(pl.pieces.is_empty() and pl.runs.size() == 4, "off, the first four slots only")
		f.state = "free"
		f.slide = 0.0
		f.vx = 0.0
	# at the cap: two slides by the players, then six far off
	VfxPlough.cfg()["cap"] = 60
	var pl2 := VfxPlough.new()
	pl2.reset(3)
	pl2.look_over = "soil"
	for i in range(8):
		var f = S.fighters[i]
		f.x = SimWrap.wrap(x0 + (0.0 if i < 2 else 200.0 * bh + 20.0 * bh * float(i)))
		f.launchTier = 4.0
	for t in range(60):
		for i in range(8):
			var f = S.fighters[i]
			f.state = "launched"
			f.slide = 2000.0
			f.vx = 2000.0 if i != 1 else -2000.0
			if i >= 2:
				f.x = SimWrap.wrap(f.x + 2000.0 / 60.0)
		pl2.step(S)
	var near: int = 0
	for p: VfxPlough.Piece in pl2.pieces:
		if minf(absf(SimWrap.sdx(S.fighters[0].x, p.x1)), absf(SimWrap.sdx(S.fighters[1].x, p.x1))) < 60.0 * bh:
			near += 1
	_check(pl2.pieces.size() <= 60 and near >= 50, "at the cap the pieces nearest the players stay (%d of %d by them)" % [near, pl2.pieces.size()])
	var piles: int = 0
	for i in range(8):
		if pl2.runs[i] != null and not pl2.runs[i].pile.is_empty():
			piles += 1
	_check(piles == 8, "and no sliding body loses its pile (%d of 8)" % piles)
	VfxPlough.cfg()["cap"] = was_cap
	VfxPlough.cfg()["every_slot"] = was_every
	VfxPlough.cfg()["enabled"] = was_on
	SimCore.dispose(S)


func _join_rows() -> void:
	print("the pack at its share, a sized trench, and the splash")
	var was_on: bool = VfxPlough.on()
	var was_every: bool = bool(VfxPlough.cfg()["every_slot"])
	VfxPlough.cfg()["enabled"] = true
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": false, "p2": false}, {"horde": true, "hordeFlight": true, "intro": false})
	var pack: int = -1
	for i in range(S.fighters.size()):
		if i >= 4 and VfxSkid.is_pack(S.fighters[i]):
			pack = i
	_check(pack >= 4, "a horde match has a pack body past the first four slots (%d)" % pack)
	var bh: float = VfxSkidSteps.BH
	var f = S.fighters[pack]
	VfxPlough.cfg()["every_slot"] = true
	_check(VfxPlough.share_of(f) < 1.0 and VfxPlough.share_of(S.fighters[0]) == 1.0, "a pack body throws less than a fighter (%.2f)" % VfxPlough.share_of(f))
	VfxSkid.sized_over = func(_St, _b): return [300.0, 200.0, 1.0]
	_check(VfxSkid.width_of(S, f, "soil") == 300.0, "a slide with a trench size of its own spreads to it")
	VfxPlough.cfg()["every_slot"] = false
	_check(VfxSkid.own_size(S, f).is_empty() and VfxPlough.share_of(f) == 1.0, "off, neither")
	VfxSkid.sized_over = Callable()
	# into water: the first wet column with dry ground before it
	var wet_x: float = -1.0
	var dry_x: float = -1.0
	for c in range(1, SimConst.NC):
		var x: float = float(c) * SimConst.COL + 1.0
		if WorldWater.surfaceAt(S, x) != WorldWater.DRY and WorldWater.surfaceAt(S, x - SimConst.COL * 2.0) == WorldWater.DRY:
			wet_x = x
			dry_x = x - SimConst.COL * 2.0
			break
	_check(wet_x >= 0.0, "the planet has a shore")
	var was_in: bool = bool(VfxPlough.cfg()["slide_in"])
	for on: int in [0, 1]:
		VfxPlough.cfg()["slide_in"] = on == 1
		var h := VfxHub.new()
		h.reset(S, 5)
		var g = S.fighters[0]
		g.state = "launched"
		g.slide = 1500.0
		g.vx = 1500.0
		g.x = dry_x
		g.y = WorldWater.surfaceAt(S, wet_x) + 20.0
		h.water.begin_tick()
		h.water.slide_in(S, [])
		g.x = wet_x
		h.water.slide_in(S, [])
		h.water.slide_in(S, [])
		_check(h.water.slide_ins == on, "into water: %d splash with the switch %s" % [h.water.slide_ins, "on" if on == 1 else "off"])
		g.state = "free"
		g.slide = 0.0
		g.vx = 0.0
	VfxPlough.cfg()["slide_in"] = was_in
	VfxPlough.cfg()["every_slot"] = was_every
	VfxPlough.cfg()["enabled"] = was_on
	SimCore.dispose(S)


## A rolling body: a kick at each half turn, a short patch, no pile.
func _roll_rows() -> void:
	print("a rolling body strikes the ground at each turn")
	var was: Dictionary = VfxPlough.cfg()["roll"].duplicate()
	var was_on: bool = VfxPlough.on()
	VfxPlough.cfg()["enabled"] = true
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var f = S.fighters[1]
	var bh: float = VfxSkidSteps.BH
	var soil_x: float = _soil_place(S, "the rolling body")
	for on: bool in [false, true]:
		VfxPlough.cfg()["roll"]["enabled"] = on
		var pl := VfxPlough.new()
		pl.reset(3)
		pl.look_over = "soil"
		var mine := VfxPlough.RollStrikes.new()
		var hits: int = 0
		f.x = soil_x
		f.z = 0.0
		f.y = WorldTerrain.groundY(S, f.x)
		f.state = "launched"
		f.launchTier = 2.0
		f.slideFeet = false
		f.tumbleT = 0
		f.rot = 0.0
		for t in range(36):      # 0.2 radians a tick: a little over one whole turn
			S.tick += 1
			f.slide = 900.0
			f.vx = 900.0
			f.x = SimWrap.wrap(f.x + 900.0 / 60.0)
			f.rot = wrapf(f.rot + 0.2, -PI, PI)
			hits += mine.step(S).size()
			pl.step(S)
		var patches: int = 0
		var longest: float = 0.0
		for p: VfxPlough.Piece in pl.pieces:
			if p.flat < 0.5:
				patches += 1
				longest = maxf(longest, p.size)
		if on:
			_check(hits == 3, "a strike as it starts and at each half turn (%d)" % hits)
			_check(pl.runs[1] == null, "a rolling body has no pile")
			_check(patches == 3 and pl.pieces.size() >= 15 and longest < bh, "each strike kicks clods and leaves a short patch (%d pieces, %d patches)" % [pl.pieces.size(), patches])
		else:
			_check(pl.runs[1] != null and patches == 0, "off, it ploughs as before")
		f.slide = 100.0
		f.rot = wrapf(f.rot + 3.0, -PI, PI)
		S.tick += 30
		_check(mine.step(S).is_empty(), "too slow to strike")
		f.tumbleT = -1
		f.state = "free"
		f.slide = 0.0
		f.vx = 0.0
		f.rot = 0.0
	VfxPlough.cfg()["roll"] = was
	VfxPlough.cfg()["enabled"] = was_on
	SimCore.dispose(S)
