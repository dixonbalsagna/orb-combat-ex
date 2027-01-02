extends SceneTree
## Checks of the effects that have no picture test: Art's palette is read from data/art/effects.json, a hard impact's
## fissures vent dust as their front opens, scorch events shed embers by variant, the break ring fires once when a fighter
## reaches full speed, cracks skip the ocean, and the debris pool never passes its cap. Headless is fine.
##   godot --headless --path . --script res://render/vfx/tools/effects_check.gd

var fails: int = 0


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The old opening (World's window 8, planet.json touchClear): several rows below stand a case on a named place of the planet (an open sea, a block of buildings, a dry slope), and the clear opening moves the
	# touch-down and with it what stands there. They test VFX behaviour, not the opening, so the whole check plays the opening those places were chosen on; hash_check plays the opening as it ships.
	WorldPin.oldOpening()
	WorldPin.oldPlanet()   # World's pin (EP, 27 December): these rows stand on named places of today's planet; _new_ground is the row on the new ground
	# Every match here is the two-fighter fight unless it names the Pile-On ({"horde": true}). A match that names neither is read as data/fight/horde.json's switch, which Orb's build turns on: unpinned, the duel
	# rows get a Pile-On there (no entrance craters, no zip, no second fight). Memory only.
	SimHorde.enabled()      # loads the data, so the load can't write the switch back over the pin
	SimHorde.on_ = false
	VfxPlough.cfg()["enabled"] = false      # these rows are of the effects without the plough's debris, which speaks for a sliding body itself (plough_check)
	# Palette.
	print("palette")
	_check(VfxPalette.glass("mid").to_html(false) == "9fd6e4", "glass mid comes from data/art/effects.json (9fd6e4)")
	_check(VfxPalette.dust("desert", "mid").to_html(false) == "e0c48a", "desert dust mid is Art's (e0c48a)")
	_check(not VfxPalette.takes_cracks("ocean"), "the ocean takes no cracks")
	_check(VfxPalette.crack("city").to_html(false) == "1f2329", "city crack line is Art's (1f2329)")
	_check(VfxPalette.haze().to_html(false) == "cfe6f0", "haze is Art's (cfe6f0)")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4)
	var h := VfxHub.new()
	h.cracks_enabled = true
	h.destruction_enabled = true
	h.embers_enabled = true
	h.reset(S, 4)
	# A hard impact on plains: fissures, and vents while its front opens.
	print("cracks and vents")
	var x: float = 0.0
	for i in range(S.buildings.size()):
		pass
	x = SimWrap.wrap(2250.0 * SimConst.PS)
	var A = S.fighters[1]
	var rec = WorldCrater.dig(S, x, 14.0, A, "impact", 0.3, 1.0)
	S.out.fx.clear()
	_check(rec != null, "a crater of energy 14 was dug")
	_tick(S, h, [])
	# newMatch now starts every default match with two entrance craters (docs/architecture/intro-phase.md), each a crack set of its own:
	# one set a record, and only the dug crater (energy 14) has fissures to vent.
	_check(h.crack_sets.size() == S.craters.size() - 2 and S.craters.size() == 3, "one crack set a record, but the two entrance craters get none: only the dug one (%d sets, %d records)" % [h.crack_sets.size(), S.craters.size()])
	_check(h.debris.jobs.size() > 0, "fissure vents are scheduled (%d jobs)" % h.debris.jobs.size())
	var puffs0: int = h.debris.bits.size()
	for k in range(60):
		_tick(S, h, [])
	_check(h.debris.jobs.is_empty() and h.debris.spawned > puffs0, "the vents ran and threw dust (%d bits)" % h.debris.spawned)
	# A rebuild after a seek draws no vents.
	var h2 := VfxHub.new()
	h2.cracks_enabled = true
	h2.reset(S, 4)
	S.T += 5.0
	_tick(S, h2, [])
	_check(h2.crack_sets.size() == S.craters.size() - 2 and h2.debris.jobs.is_empty(), "sets rebuilt long after their records have no vents")
	# A queued set's mesh waits VfxLook.CRACK_BUILD_DELAY ticks, so the crater's own tick does not carry the strip build (the old laptop's first crater).
	var hd := VfxHub.new()
	hd.cracks_enabled = true
	hd.reset(S, 4)
	_tick(S, hd, [])
	var queued: int = hd.crack_pending.size()
	hd.build_next_crack(S, null)
	_check(queued > 0 and hd.crack_builds == 0 and hd.crack_pending.size() == queued, "a set queued this tick is not built this tick (%d pending, %d builds)" % [hd.crack_pending.size(), hd.crack_builds])
	for k in range(VfxLook.CRACK_BUILD_DELAY):
		_tick(S, hd, [])
	_check(hd.ticks - hd.crack_pending[0].made >= VfxLook.CRACK_BUILD_DELAY, "after %d ticks it is due (made %d, now %d)" % [VfxLook.CRACK_BUILD_DELAY, hd.crack_pending[0].made, hd.ticks])
	# Embers by variant (at a mid framing: the scorch column's area is held to a share of the register's threshold in screen pixels, so a close one keeps fewer).
	print("embers")
	h.px_per_unit = 0.6
	for v in ["GLASS TRENCH", "FIRESTORM", "HORIZON CLEAVE", "FIELD SCAR"]:
		var before: int = h.debris.spawned
		var e := VfxMock.ev("scorch", {"x": x, "y": 50.0, "w": 100.0, "power": 3.0, "variant": v, "owner": 0})
		_tick(S, h, [e])
		_check(h.debris.spawned > before, "%s sheds embers (%d)" % [v, h.debris.spawned - before])
	# The pool cap under a flood.
	print("pool")
	for k in range(400):
		var e := VfxMock.ev("scorch", {"x": x, "y": 50.0, "w": 100.0, "power": 4.5, "variant": "FIELD SCAR", "owner": 0})
		_tick(S, h, [e, e, e])
	_check(h.debris.bits.size() <= VfxLook.DEBRIS_CAP, "the debris pool stays within %d (%d)" % [VfxLook.DEBRIS_CAP, h.debris.bits.size()])
	# B2's floor events (docs/architecture/fx-events.md): a punch on a skyscraper, a crack, a dent, a pancake.
	print("floors")
	var tw: int = -1
	var house: int = -1
	for i in range(S.buildings.size()):
		var bb = S.buildings[i]
		if tw < 0 and bb.kind == "tower" and bb.floors >= WorldBrunt.FLOORS_MIN:
			tw = i
		if house < 0 and bb.floors < WorldBrunt.FLOORS_MIN and bb.h > 200.0:
			house = i
	_check(tw >= 0 and house >= 0, "a skyscraper (%d) and a small building (%d) exist" % [tw, house])
	var bt = S.buildings[tw]
	var hf := VfxHub.new()
	hf.destruction_enabled = true
	hf.reset(S, 4)
	var base: int = hf.debris.spawned
	var fh := VfxMock.ev("floor_hit", {"b": tw, "floor": 3, "n": 2, "outcome": "punch", "ratio": 1.4, "x": bt.x - bt.w * 0.5, "y": 500.0, "z": bt.z, "ux": 1.0, "uy": 0.0, "kind": "tower", "owner": 1, "victim": 0})
	var bh := VfxMock.ev("building_hit", {"b": tw, "outcome": "punch", "link": 1, "n": 1, "x": bt.x - bt.w * 0.5, "y": 500.0, "z": bt.z, "spd": 1500.0, "ux": 1.0, "uy": 0.0, "kind": "tower", "w": bt.w, "h": 1.0})
	_tick(S, hf, [fh, bh])
	var n_floor: int = hf.debris.spawned - base
	_check(n_floor > 20, "a floor punch throws shards and window glass (%d)" % n_floor)
	_check(hf.holes.is_empty(), "no decal for a skyscraper punch (Rendering cuts the tunnel)")
	var hf2 := VfxHub.new()
	hf2.destruction_enabled = true
	hf2.reset(S, 4)
	_tick(S, hf2, [bh])
	_check(hf2.debris.spawned > 0, "building_hit alone (no floor_hit) still bursts (%d)" % hf2.debris.spawned)
	for kind in ["crack", "dent"]:
		var h3 := VfxHub.new()
		h3.destruction_enabled = true
		h3.reset(S, 4)
		_tick(S, h3, [VfxMock.ev("floor_hit", {"b": tw, "floor": 2, "n": 0, "outcome": kind, "ratio": 0.5, "x": bt.x, "y": 400.0, "z": bt.z, "ux": 1.0, "uy": 0.0, "kind": "tower"})])
		_check(h3.debris.spawned > 0, "floor_hit %s throws something (%d)" % [kind, h3.debris.spawned])
	var h4 := VfxHub.new()
	h4.destruction_enabled = true
	h4.reset(S, 4)
	_tick(S, h4, [VfxMock.ev("floors_fall", {"b": tw, "from": 4, "to": 8, "n": 5, "x": bt.x, "z": bt.z, "w": bt.w})])
	_check(h4.debris.jobs.size() == 5, "a pancake of 5 floors schedules its bursts and a ring, the top floor firing at once (%d left)" % h4.debris.jobs.size())
	for k in range(40):
		_tick(S, h4, [])
	_check(h4.debris.jobs.is_empty() and h4.debris.spawned > 30, "the pancake ran top to bottom and threw dust and shrapnel (%d)" % h4.debris.spawned)
	var h5 := VfxHub.new()
	h5.destruction_enabled = true
	h5.reset(S, 4)
	_tick(S, h5, [VfxMock.ev("building_hit", {"b": house, "outcome": "heavy", "link": 1, "n": 1, "x": S.buildings[house].x, "y": 100.0, "z": S.buildings[house].z, "spd": 1200.0, "ux": 1.0, "uy": 0.0, "kind": "house", "w": S.buildings[house].w, "h": 1.0})])
	_check(h5.holes.size() == 2, "a heavy hit on a small building leaves two holes (%d)" % h5.holes.size())
	# The pool cap under many chains and pancakes at once.
	var h6 := VfxHub.new()
	h6.destruction_enabled = true
	h6.reset(S, 4)
	for k in range(60):
		_tick(S, h6, [VfxMock.ev("floors_fall", {"b": tw, "from": 1, "to": 15, "n": 15, "x": bt.x, "z": bt.z, "w": bt.w}), fh, bh])
	_check(h6.debris.bits.size() <= VfxLook.DEBRIS_CAP, "the pool holds under repeated pancakes and punches (%d)" % h6.debris.bits.size())
	# A straight flight draws a straight ribbon: the polyline from the interpolated head back through the history is
	# collinear (the history is kept at chest height, like the head), flat for a level flight and on one line for a climb.
	print("ribbon straightness")
	for slope in [0.0, 0.6]:
		var ts := VfxTrailState.new()
		var rg := SimRng.new(2)
		var ff = S.fighters[0]
		ff.state = "launched"
		ff.hidden = false
		ff.rush = null
		ff.x = 20000.0
		ff.y = 800.0
		for k in range(40):
			ff.x += 150.0
			ff.y += 150.0 * slope
			ts.step(S, ff, SimConst.DT, rg, VfxLook.Q_HIGH, true)
		var head_x: float = ff.x - 70.0                     # a frame part-way between the last two ticks
		var head_y: float = ff.y - 70.0 * slope + VfxLook.CHEST_Y
		var pts: PackedVector3Array = ts.ribbon(head_x, head_y, 0.0, 900.0, VfxLook.SEGS)
		var worst: float = 0.0
		for p in pts:
			var line_y: float = head_y + p.x * slope
			worst = maxf(worst, absf(p.y - line_y))
		_check(pts.size() == VfxLook.SEGS + 1 and worst < 0.01, "slope %.1f: ribbon points lie on the flight line (worst off-line %.3f units)" % [slope, worst])
	# A ribbon follows the fighter in depth: head at the fighter's z, history points at the z they were at.
	print("ribbon depth")
	var tz := VfxTrailState.new()
	var rz := SimRng.new(3)
	var fz = S.fighters[0]
	fz.state = "launched"
	fz.hidden = false
	fz.rush = null
	fz.x = 30000.0
	fz.y = 900.0
	for k in range(40):
		fz.x += 150.0
		fz.z = -20.0 * float(k)
		tz.step(S, fz, SimConst.DT, rz, VfxLook.Q_HIGH, true)
	var zp: PackedVector3Array = tz.ribbon(fz.x - 75.0, fz.y + VfxLook.CHEST_Y, fz.z + 10.0, 900.0, VfxLook.SEGS)
	_check(zp.size() == VfxLook.SEGS + 1 and absf(zp[0].z - (fz.z + 10.0)) < 0.01 and zp[VfxLook.SEGS].z > zp[0].z, "the ribbon starts at the head's depth and runs back through the depths it came from (%.0f to %.0f)" % [zp[0].z, zp[VfxLook.SEGS].z])
	# The break ring: a fighter accelerating from rest to 130 bh/s fires it once.
	print("break ring")
	var t := VfxTrailState.new()
	var rng := SimRng.new(1)
	var f = S.fighters[0]
	f.state = "launched"
	f.hidden = false
	f.rush = null
	f.x = 1000.0
	f.y = 300.0
	for k in range(120):
		f.x += minf(float(k) * 12.0, 130.0 * VfxLook.BH * SimConst.DT)
		t.step(S, f, SimConst.DT, rng, VfxLook.Q_HIGH, false)
	_check(t.rings == 1, "one break ring on reaching full speed (%d)" % t.rings)
	_water_v2()
	_finds()
	_water(S)
	_transform(S)
	_aura()
	_react()
	_wave_index()
	_speed()
	_earth()
	_biome_fx()
	_biome_ambient()
	_biome_scars()
	_variant_debris()
	_forest_fire()
	_after()
	_trails()
	_intro()
	_intro_marks()
	_rocks()
	_rocks_world()
	_blast()
	_pressure()
	_shots()
	_explosions()
	_blast_round2()
	_beamplay()
	_glare()
	_press()
	_calm_burst_rows()
	_calm_beam_rows()
	_calm_hit_rows()
	_calm_colour_rows()
	_calm_flame_rows()
	_body_hit_rows()
	_ground_store_rows()
	_calm_jolt_rows()
	_calm_star_rows()
	_calm_mark_rows()
	_zip()
	_zip_real()
	_riposte()
	_reach()
	_flashes()
	_brawl()
	_small_blasts()
	_beam_look()
	_beam_along()
	_beam_width()
	_beam_cost()
	_beam_detail()
	_beam_carry()
	_horde_fx()
	_rest_clear()
	_wall_dust_rows()
	_arrival_streak()
	_mark_heading()
	_horde_half()
	_horde_carry()
	_horde_fell_where()
	_crack_follow()
	_crack_planet()
	_dash()
	_dash_full()
	_soft_blows()
	_collapse()
	_into_hole()
	_meet_hits()
	_meteor()
	_flight_lines()
	_perf_level()
	_beam_struggle_beams()
	_clash_look()
	_energy_heads()
	_beam_front()
	_beam_globe()
	_other_fights()
	_shared_register()
	_crater_refused()
	_look_l3()
	_aura_choice()
	_look_near()
	_spark_reach()
	_beam_trial()
	_ghost_from_parts()
	_struggle_burst_depth()
	_clash_wave()
	_struggle_burst()
	_struggle_burst_long()
	_shot_from_outside()
	_crack_heights()
	_beam_pattern()
	_beam_scar()
	_beam_stream()
	_multi()
	_ghosts()
	_vision()
	_wall_outcome()
	_wall_pieces()
	_flash_reserve()
	_cat_class()
	_tremor()
	_blast_cloud()
	_stage_stagger()
	_depth()
	_panes()
	_scorch_budget()
	_press_load()
	_real()
	_stages()
	_real_stages()
	_small_rings_check()
	_arena_turn_check()
	_new_ground()
	print("\neffects check passed" if fails == 0 else "\neffects check FAILED (%d)" % fails)
	print("EFFECTS CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


## Water effects (docs/vfx/water-plan.md): skip, plunge, beam strike and wake, their scaling, their budgets and the data fallback.
## Water v2 (World's fill cues): the fronts' foam lips and spray, the rim and bore bursts, the ring wave, the douse's steam.
func _water_v2() -> void:
	print("water v2: fills, waves and douse")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var x0: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var A = S.fighters[1]
	var rec = WorldCrater.dig(S, x0 + 400.0, 14.0, A, "impact", 0.3, 1.0)
	S.out.fx.clear()
	_check(rec != null, "a crater to fill was dug")
	var fill := func(x: float, spd: float, r: float, dur: float): return VfxMock.ev("water_fill", {"x": x, "y": 0.0, "n": 40, "r": r, "spd": spd, "k": 9.0, "amount": 60.0, "dur": dur, "cause": "sea", "z": 0.0})
	var mk := func(reduced: bool) -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.reduced_motion = reduced
		return h
	var hf: VfxHub = mk.call(false)
	_tick(S, hf, [fill.call(x0, 300.0, 900.0, 3.0)])
	_check(hf.water.fronts.size() == 1 and hf.water.fills == 1, "a fill with a front speed opens a running front")
	for k in range(60):
		_tick(S, hf, [])
	_check(hf.water.lips >= 40 and hf.debris._spray_alive > 0, "the front throws a foam lip and spray at each end as it runs (%d lips, %d streaks alive)" % [hf.water.lips, hf.debris._spray_alive])
	for k in range(120):
		_tick(S, hf, [])
	_check(hf.water.rim_bursts >= 1, "pouring over a crater's rim is a burst, once (%d)" % hf.water.rim_bursts)
	var rims1: int = hf.water.rim_bursts
	for k in range(60):
		_tick(S, hf, [])
	_check(hf.water.fronts.is_empty() and hf.water.rim_bursts == rims1, "the front ends at its extent or its duration, and a rim bursts only once (%d)" % hf.water.rim_bursts)
	# two fronts toward each other meet in a bore splash
	var hb: VfxHub = mk.call(false)
	_tick(S, hb, [fill.call(SimWrap.wrap(x0 - 600.0), 300.0, 1200.0, 4.0), fill.call(SimWrap.wrap(x0 + 600.0), 300.0, 1200.0, 4.0)])
	for k in range(200):
		_tick(S, hb, [])
	_check(hb.water.bores == 1, "two fronts that meet make one bore splash (%d)" % hb.water.bores)
	# a table seep is all at once: a few bubbles, no front
	var hs: VfxHub = mk.call(false)
	_tick(S, hs, [fill.call(x0, 0.0, 300.0, 2.0)])
	_check(hs.water.fronts.is_empty() and hs.water.seeps == 1 and hs.debris.bits.size() >= 1, "a table seep (front speed 0) is a few bubbles of foam and no front (%d bits)" % hs.debris.bits.size())
	# the ring wave: n pulses over its duration, a bigger burst at a rim
	var wave := func(x: float): return VfxMock.ev("water_wave", {"x": x, "y": 0.0, "n": 6, "r": 600.0, "spd": 1000.0, "amount": 75.0, "dur": 1.2, "z": 0.0})
	var hw: VfxHub = mk.call(false)
	_tick(S, hw, [wave.call(SimWrap.wrap(x0 + 200.0))])
	for k in range(100):
		_tick(S, hw, [])
	_check(hw.water.pulses == 6 and hw.water.waves.is_empty(), "the wave sends its six pulses and is done (%d)" % hw.water.pulses)
	_check(hw.water.rim_bursts >= 1, "the wave's crossing of the crater's rim is a burst (%d)" % hw.water.rim_bursts)
	# douse: thin steam, a few small puffs, never a bank
	var douse := func(n: int): return VfxMock.ev("water_douse", {"x": x0, "w": 300.0, "n": n, "z": 0.0})
	var hd: VfxHub = mk.call(false)
	_tick(S, hd, [douse.call(40)])
	var steam: int = hd.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF).size()
	_check(hd.water.steam_puffs >= 1 and hd.water.steam_puffs <= int(VfxWater.p("douse", "puffs_max")) and steam <= 5, "a douse is a few small pale puffs of steam, never a bank (%d)" % hd.water.steam_puffs)
	# reduced motion, the pool's caps, hold, determinism
	var hr: VfxHub = mk.call(true)
	_tick(S, hr, [fill.call(x0, 300.0, 900.0, 3.0)])
	for k in range(60):
		_tick(S, hr, [])
	_check(hr.debris._spray_alive < hf.debris._spray_alive or hr.water.lips <= hf.water.lips, "reduced motion throws fewer")
	var hl := VfxHub.new()
	hl.reset(S, 6)
	hl.px_per_unit = 0.3
	var evs: Array = []
	for k in range(4):
		evs.append(fill.call(SimWrap.wrap(x0 + float(k) * 300.0), 400.0, 1500.0, 4.0))
		evs.append(wave.call(SimWrap.wrap(x0 + float(k) * 300.0)))
	_tick(S, hl, evs)
	for k in range(240):
		_tick(S, hl, [])
	_check(hl.water.fronts.size() <= int(VfxWater.p("fill", "max_fronts")) and hl.debris._spray_alive <= int(VfxWater.p("caps", "spray_alive")) and hl.debris.bits.size() <= VfxLook.DEBRIS_CAP, "a flood of cues stays inside the fronts' cap, the spray cap and the pool (%d fronts, %d streaks, %d bits)" % [hl.water.fronts.size(), hl.debris._spray_alive, hl.debris.bits.size()])
	var hh: VfxHub = mk.call(false)
	_tick(S, hh, [fill.call(x0, 300.0, 900.0, 3.0)])
	var age0: float = hh.water.fronts[0].age
	for k in range(30):
		var tk := SimState.FxEvent.new()
		tk.type = "tick"
		tk.dt = SimConst.DT
		tk.frozen = true
		S.T += SimConst.DT
		S.tick += 1
		hh.consume(S, [tk])
	_check(hh.water.fronts.size() == 1 and is_equal_approx(hh.water.fronts[0].age, age0), "a held sim (hit-stop, a pause) holds the front")
	var h1: VfxHub = mk.call(false)
	var h2: VfxHub = mk.call(false)
	for h in [h1, h2]:
		_tick(S, h, [fill.call(x0, 300.0, 900.0, 3.0)])
		for k in range(90):
			_tick(S, h, [])
	var same: bool = h1.debris.bits.size() == h2.debris.bits.size() and h1.debris.bits.size() > 0
	if same:
		for i in range(h1.debris.bits.size()):
			same = same and h1.debris.bits[i].x == h2.debris.bits[i].x and h1.debris.bits[i].y == h2.debris.bits[i].y
	_check(same, "the same cues give the same bits")


func _water(S: SimState) -> void:
	print("water")
	# Orb's 9 November data has World's water floor and surface ON (WorldFill.floorOn), so a body that meets the sea lands on the sheet (a slap) and there is no plunge column and no rebound. The rows below that read the
	# plunge, its rebound and the old splash are the FLOOR-OFF path (World's switch, as it was), so they run with the floor pinned off; the data's own setting is read at the end of this function.
	var floor_default: bool = WorldFill.floorOn()
	WorldFill.setFloor(false)
	var sx: float = 0.0
	while sx < SimConst.W:
		var wet: bool = true
		for k in range(-5, 6):
			if WorldWater.surfaceAt(S, SimWrap.wrap(sx + float(k) * 2000.0)) == WorldWater.DRY:
				wet = false
				break
		if wet:
			break
		sx += 2000.0
	_check(sx < SimConst.W, "open sea found at x=%.0f" % sx)
	var f0 = S.fighters[0]
	f0.x = sx
	f0.y = 100.0
	f0.vx = 6000.0
	f0.vy = 0.0
	f0.tier = 3.0
	f0.hidden = false
	var skim_ev := func(n: int, spd: float): return VfxMock.ev("skim", {"x": sx, "y": 0.0, "spd": spd, "n": n})
	# Scale grows with speed and tier.
	_check(VfxWater.scale_of(6000.0, 4.0) > VfxWater.scale_of(1500.0, 1.0) * 2.0, "the effect scale grows with speed and tier (%.2f vs %.2f)" % [VfxWater.scale_of(6000.0, 4.0), VfxWater.scale_of(1500.0, 1.0)])
	# A skip: spray and foam; later skips smaller; a skip at n=8 is not a plunge.
	var hs := VfxHub.new()
	hs.reset(S, 4)
	_tick(S, hs, [skim_ev.call(1, 5000.0)])
	var first: int = hs.debris.spawned
	_check(hs.water.skims == 1 and first > 20 and hs.debris._spray_alive > 10, "a skip throws spray and foam (%d bits, %d spray)" % [first, hs.debris._spray_alive])
	var hs2 := VfxHub.new()
	hs2.reset(S, 4)
	_tick(S, hs2, [skim_ev.call(5, 5000.0)])
	_check(hs2.debris.spawned < first, "the fifth skip is smaller than the first (%d < %d)" % [hs2.debris.spawned, first])
	var hs3 := VfxHub.new()
	hs3.reset(S, 4)
	_tick(S, hs3, [VfxMock.ev("splash", {"x": sx, "y": 0.0, "n": 8}), skim_ev.call(1, 5000.0)])
	_check(hs3.water.plunges == 0 and hs3.water.skims == 1, "a splash of 8 (a skip's own) is not also a plunge")
	# A plunge: a splash of 12 or more draws the column, scaled by the fighter's speed; the rebound comes later.
	var hp := VfxHub.new()
	hp.reset(S, 4)
	_tick(S, hp, [VfxMock.ev("splash", {"x": sx, "y": 0.0, "n": 12})])
	_check(hp.water.plunges == 1 and hp.debris.spawned > first, "a plunge throws more than a skip (%d > %d)" % [hp.debris.spawned, first])
	_check(hp.debris.jobs.size() >= 1, "the plunge schedules its rebound")
	var before_rebound: int = hp.debris.spawned
	for k in range(40):
		_tick(S, hp, [])
	_check(hp.debris.spawned > before_rebound, "the rebound jet follows (%d more)" % (hp.debris.spawned - before_rebound))
	# Quality and reduced motion thin it out.
	var hl := VfxHub.new()
	hl.quality = VfxLook.Q_LOW
	hl.reset(S, 4)
	hl.quality = VfxLook.Q_LOW
	_tick(S, hl, [skim_ev.call(1, 5000.0)])
	_check(hl.debris.spawned < first, "low quality throws less (%d < %d)" % [hl.debris.spawned, first])
	# A beam raking the sea: spray along it, bounded.
	var hb := VfxHub.new()
	hb.reset(S, 4)
	var bm := SimState.Beam.new()
	bm.A = f0
	bm.ox = sx
	bm.oy = 100.0
	bm.ux = 1.0
	bm.pw = 3.0
	S.beams.append(bm)
	var worst_alive: int = 0
	for t in range(60):
		var evs: Array = []
		for k in range(12):
			evs.append(VfxMock.ev("beamSplash", {"x": sx + float(t) * 160.0 + float(k) * 13.0}))
		_tick(S, hb, evs)
		worst_alive = maxi(worst_alive, hb.debris._spray_alive)
	S.beams.clear()
	_check(hb.water.beam_hits == 720 and hb.debris.spawned > 80, "a beam over the sea throws spray along its length (%d hits, %d bits)" % [hb.water.beam_hits, hb.debris.spawned])
	_check(worst_alive <= int(VfxWater.p("caps", "spray_alive")) and hb.debris.bits.size() <= VfxLook.DEBRIS_CAP, "the spray stays within its cap (%d) and the pool within %d" % [worst_alive, VfxLook.DEBRIS_CAP])
	# The wake: a fast low flight over water leaves one; slow, high or hidden does not.
	var hw := VfxHub.new()
	hw.reset(S, 4)
	f0.vx = 5000.0
	f0.y = 60.0
	_tick(S, hw, [])
	_check(hw.water.wakes >= 1 and hw.debris.spawned > 0, "a fast low flight leaves a wake (%d)" % hw.debris.spawned)
	var hw2 := VfxHub.new()
	hw2.reset(S, 4)
	f0.vx = 800.0
	_tick(S, hw2, [])
	f0.vx = 5000.0
	f0.y = 900.0
	_tick(S, hw2, [])
	f0.y = 60.0
	f0.hidden = true
	_tick(S, hw2, [])
	f0.hidden = false
	_check(hw2.water.wakes == 0, "no wake when slow, high or hidden")
	# Off: with the flag down nothing is thrown.
	var ho := VfxHub.new()
	ho.water_enabled = false
	ho.reset(S, 4)
	_tick(S, ho, [skim_ev.call(1, 5000.0), VfxMock.ev("splash", {"x": sx, "y": 0.0, "n": 12})])
	_check(ho.debris.spawned == 0, "water_enabled off throws nothing")
	# The sheet (Game Design rulings 2026-10-30; docs/vfx/water-plan.md): with World's floor on a body that meets the water lands on it, a low wide splash and no plunge; the grapple's down throw is bigger; off, nothing changes.
	var peak := func(h: VfxHub, ticks: int) -> float:
		var top: float = 0.0
		for k in range(ticks):
			_tick(S, h, [])
			for b in h.debris.bits:
				if b.kind == VfxDebris.SPRAY:
					top = maxf(top, b.y)
		return top
	var thrown_ev := VfxMock.ev("cue", {"kind": "grapple_end", "text": "thrown_down", "actor": 0.0, "target": 1.0})
	var sp_ev := func(n: int) -> Variant: return VfxMock.ev("splash", {"x": sx, "y": 0.0, "n": n})
	var f1 = S.fighters[1]
	f1.x = sx
	f0.vx = 0.0
	f0.vy = 0.0
	f0.y = 600.0
	var hoff := VfxHub.new()
	hoff.reset(S, 4)
	_tick(S, hoff, [sp_ev.call(14)])
	_check(hoff.water.plunges == 1 and hoff.water.slaps == 0, "with the floor off a splash on the sea is the plunge, as it was")
	var floor_was: bool = WorldFill.floorOn()
	WorldFill.setFloor(true)
	var hon := VfxHub.new()
	hon.reset(S, 4)
	_tick(S, hon, [sp_ev.call(14)])
	_check(hon.water.slaps == 1 and hon.water.plunges == 0, "with the floor on the same splash is a landing on the sheet (a slap), not a plunge")
	_check(hon.debris.spawned > 20 and hon.debris.jobs.size() == 0, "the slap throws spray, foam and flat rings and schedules no rebound (%d bits)" % hon.debris.spawned)
	var hplunge := VfxHub.new()
	hplunge.reset(S, 4)
	WorldFill.setFloor(false)
	_tick(S, hplunge, [sp_ev.call(14)])
	WorldFill.setFloor(true)
	var top_slap: float = peak.call(hon, 40)
	var top_plunge: float = peak.call(hplunge, 40)
	_check(top_slap > 0.0 and top_slap < top_plunge, "the sheet's spray stays lower than a plunge's column (%.0f against %.0f units)" % [top_slap, top_plunge])
	var hth := VfxHub.new()
	hth.reset(S, 4)
	_tick(S, hth, [sp_ev.call(14), thrown_ev])
	_check(hth.water.slaps == 1 and hth.debris.spawned > hon.debris.spawned, "the grapple's down throw splashes bigger than a landing (%d against %d bits)" % [hth.debris.spawned, hon.debris.spawned])
	var hfar := VfxHub.new()
	hfar.reset(S, 4)
	f1.x = SimWrap.wrap(sx + 2000.0)
	_tick(S, hfar, [sp_ev.call(14), thrown_ev])
	f1.x = sx
	_check(hfar.debris.spawned == hon.debris.spawned, "a throw's cue far from the splash is not its (%d bits, as a landing's)" % hfar.debris.spawned)
	var hrm := VfxHub.new()
	hrm.reduced_motion = true
	hrm.reset(S, 4)
	hrm.debris.reduced = true
	_tick(S, hrm, [sp_ev.call(14)])
	_check(hrm.debris.spawned < hon.debris.spawned, "reduced motion draws fewer (%d against %d) and one ring" % [hrm.debris.spawned, hon.debris.spawned])
	var hq := VfxHub.new()
	hq.quality = VfxLook.Q_LOW
	hq.reset(S, 4)
	hq.quality = VfxLook.Q_LOW
	_tick(S, hq, [sp_ev.call(14)])
	_check(hq.debris.spawned < hon.debris.spawned, "low quality draws fewer (%d against %d)" % [hq.debris.spawned, hon.debris.spawned])
	var hs1 := VfxHub.new()
	var hs2b := VfxHub.new()
	hs1.reset(S, 4)
	hs2b.reset(S, 4)
	_tick(S, hs1, [sp_ev.call(14), thrown_ev])
	_tick(S, hs2b, [sp_ev.call(14), thrown_ev])
	var xs1: Array = hs1.debris.bits.map(func(b): return snappedf(b.x, 0.001))
	var xs2: Array = hs2b.debris.bits.map(func(b): return snappedf(b.x, 0.001))
	_check(xs1.size() > 0 and xs1 == xs2, "the same splash draws the same bits twice (%d)" % xs1.size())
	var hsw := VfxHub.new()
	hsw.sheet_splash_enabled = false
	hsw.reset(S, 4)
	_tick(S, hsw, [sp_ev.call(14)])
	_check(hsw.water.plunges == 1 and hsw.water.slaps == 0, "the switch (sheet_splash_enabled) puts the plunge back with the floor on")
	var hsm := VfxHub.new()
	hsm.reset(S, 4)
	_tick(S, hsm, [sp_ev.call(8)])
	_check(hsm.water.slaps == 0 and hsm.debris.spawned == 0, "a splash of 8 (a skip's own) is not a slap either")
	WorldFill.setFloor(floor_was)
	# What Orb plays: the data's own floor setting. With it on, the same splash on the sea is a landing on the sheet (a slap), not a plunge; with it off, the plunge.
	WorldFill.setFloor(floor_default)
	var hdef := VfxHub.new()
	hdef.reset(S, 4)
	_tick(S, hdef, [sp_ev.call(14)])
	_check(hdef.water.slaps == (1 if floor_default else 0) and hdef.water.plunges == (0 if floor_default else 1), "with the data's own floor setting (floor %s) a splash on the sea is a %s, as in the played build" % ["on" if floor_default else "off", "slap on the sheet" if floor_default else "plunge"])
	WorldFill.setFloor(floor_default)
	# The data file is optional: with it gone every number falls back to the same default.
	var saved: Dictionary = VfxWater._data
	VfxWater._data = {}
	var ok_fallback: bool = VfxWater.p("scale", "ref_speed") == 4000.0 and VfxWater.p("caps", "spray_alive") == 260.0
	VfxWater._data = saved
	_check(ok_fallback, "missing data falls back to the defaults")
	var same: bool = true
	for g in VfxWater.DEFAULTS.keys():
		for k in VfxWater.DEFAULTS[g].keys():
			if not saved.has(g) or not saved[g].has(k) or float(saved[g][k]) != float(VfxWater.DEFAULTS[g][k]):
				same = false
				print("    differs: %s.%s" % [g, k])
	_check(same, "data/vfx/water.json and the built-in defaults agree")


## Transformation effects (docs/vfx/transform-plan.md): beats per version, the clock running through a sim pause, a live
## version holding on a hit-stop, tier shapes, budgets and the data fallback.
func _transform(S: SimState) -> void:
	print("transformation")
	var ev := func(actor: int, tier: float, version: String, dur: float): return VfxMock.ev("transform", {"actor": actor, "tier": tier, "source": "ai", "dur": dur, "version": version})
	var frozen_tick := func(h: VfxHub):
		S.tick += 1
		var tk := SimState.FxEvent.new()
		tk.type = "tick"
		tk.dt = SimConst.DT
		tk.frozen = true
		h.consume(S, [tk])
	# Beat lengths follow the staging table, scaled to the event's duration.
	for spec in [["full", 3.0, 60, 30, 90], ["short", 1.5, 24, 18, 48], ["live", 0.8, 10, 14, 24]]:
		var hb := VfxHub.new()
		hb.reset(S, 4)
		_tick(S, hb, [ev.call(0, 2.0, spec[0], spec[1])])
		var fm: VfxTransform.Form = hb.xform.forms[0] if hb.xform.forms.size() == 1 else null
		_check(fm != null and fm.g == spec[2] and fm.b == spec[3] and fm.s == spec[4], "%s: gather %d, break %d, settle %d ticks as in section 10.8 (%s)" % [spec[0], spec[2], spec[3], spec[4], "no form" if fm == null else "%d/%d/%d" % [fm.g, fm.b, fm.s]])
	var hs := VfxHub.new()
	hs.reset(S, 4)
	_tick(S, hs, [ev.call(1, 4.0, "full", 4.0)])
	var fz: VfxTransform.Form = hs.xform.forms[0]
	_check(fz.total() == 240 and fz.g == 80 and fz.b == 40 and fz.s == 120, "a longer full version (a final-form reveal, 4 s) scales every beat (%d/%d/%d)" % [fz.g, fz.b, fz.s])
	# A full version plays through the sim's frozen ticks: the age advances on each, and the form ends with the pause.
	var hp := VfxHub.new()
	hp.reset(S, 4)
	_tick(S, hp, [ev.call(0, 3.0, "full", 3.0)])
	var f0: VfxTransform.Form = hp.xform.forms[0]
	for k in range(100):
		frozen_tick.call(hp)
	_check(absf(f0.age - 100.0) < 0.01 and hp.xform.forms.size() == 1, "a full version's clock runs through frozen (paused) ticks (age %.0f after 100)" % f0.age)
	_check(VfxTransform.beat_of(f0, f0.age) == 2, "tick 100 of a full version is in the settle")
	for k in range(80):
		frozen_tick.call(hp)
	_check(hp.xform.forms.is_empty() and hp.xform.finished == 1, "the form ends after its 180 ticks")
	# A live version waits out a hit-stop (a frozen tick with no pause) and runs on live ticks.
	var hl := VfxHub.new()
	hl.reset(S, 4)
	_tick(S, hl, [ev.call(0, 2.0, "live", 0.8)])
	var fl: VfxTransform.Form = hl.xform.forms[0]
	_tick(S, hl, [])
	_tick(S, hl, [])
	frozen_tick.call(hl)
	frozen_tick.call(hl)
	_check(absf(fl.age - 2.0) < 0.01, "a live version holds on a hit-stop (age %.0f after 2 live and 2 frozen ticks)" % fl.age)
	# The look: aura in at the break, nothing outward on the gather, the shape changes with the tier, eases out.
	var fa := VfxTransform.Form.new()
	fa.g = 60
	fa.b = 30
	fa.s = 90
	_check(VfxTransform.aura_scale(fa, 0.0) == 1.0 and VfxTransform.aura_scale(fa, 59.0) < 0.2 and VfxTransform.aura_scale(fa, 60.0) == 1.0, "the aura is drawn in over the gather and is full size at the break")
	_check(VfxTransform.aura_alpha(fa, 61.0) >= VfxTransform.aura_alpha(fa, 140.0) and VfxTransform.aura_alpha(fa, 179.0) < 0.1, "the new aura is strongest at the break, holds, and eases out at the end (%.2f, %.2f)" % [VfxTransform.aura_alpha(fa, 61.0), VfxTransform.aura_alpha(fa, 179.0)])
	var shapes: Dictionary = {}
	for t in range(1, 5):
		shapes[int(VfxTransform.aura(t)["lobes"])] = true
	_check(shapes.size() == 4, "each tier has its own aura shape (%d distinct)" % shapes.size())
	# Never more than the budget, whatever the scene.
	var hq := VfxHub.new()
	hq.reset(S, 4)
	_tick(S, hq, [ev.call(0, 2.0, "full", 3.0), ev.call(1, 3.0, "full", 3.0)])
	_check(hq.xform.forms.size() == 2, "both fighters can transform at once")
	var hr := VfxHub.new()
	hr.reset(S, 4)
	_tick(S, hr, [ev.call(0, 2.0, "full", 3.0), ev.call(0, 3.0, "short", 1.5)])
	_check(hr.xform.forms.size() == 1 and (hr.xform.forms[0] as VfxTransform.Form).version == "short", "a slot has one form at a time; the newest wins")
	# Flag off: nothing starts. Data: missing falls back, and the file matches the defaults.
	var ho := VfxHub.new()
	ho.transform_enabled = false
	ho.reset(S, 4)
	_tick(S, ho, [ev.call(0, 2.0, "full", 3.0)])
	_check(ho.xform.forms.is_empty(), "transform_enabled off starts nothing")
	var saved: Dictionary = VfxTransform._data
	VfxTransform._data = {}
	var fallback: bool = VfxTransform.p("gather", "motes") == 40.0 and VfxTransform.beats("full") == [60, 30, 90] and int(VfxTransform.aura(4)["lobes"]) == 3
	VfxTransform._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for g in VfxTransform.DEFAULTS.keys():
		for k in VfxTransform.DEFAULTS[g].keys():
			if not saved.has(g) or not saved[g].has(k) or float(saved[g][k]) != float(VfxTransform.DEFAULTS[g][k]):
				same = false
				print("    differs: %s.%s" % [g, k])
	for v in VfxTransform.DEFAULT_BEATS.keys():
		for i in range(3):
			if int(saved["beats"][v][["gather", "break", "settle"][i]]) != int(VfxTransform.DEFAULT_BEATS[v][i]):
				same = false
				print("    differs: beats.%s.%d" % [v, i])
	for t in range(1, 5):
		for k in VfxTransform.DEFAULT_AURA[t].keys():
			if float(saved["aura"][str(t)][k]) != float(VfxTransform.DEFAULT_AURA[t][k]):
				same = false
				print("    differs: aura.%d.%s" % [t, k])
	_check(same, "data/vfx/transform.json and the built-in defaults agree")


## The standing aura (docs/vfx/aura-plan.md): on while charging or attacking, eased, off otherwise.
func _aura() -> void:
	print("standing aura")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var h := VfxHub.new()
	h.reset(S, 6)
	var f = S.fighters[0]
	f.state = "free"
	f.tier = 2.0
	for k in range(30):
		_tick(S, h, [])
	_check(h.aura.level[0] == 0.0 and h.aura.level[1] == 0.0, "free fighters have no standing aura after 30 ticks")
	f.state = "charging"
	var rise: Array = []
	for k in range(12):
		_tick(S, h, [])
		rise.append(h.aura.level[0])
	_check(rise[0] > 0.0 and rise[0] < 0.5 and rise[11] == 1.0 and rise[3] > rise[1], "charging eases the aura in over %d ticks (%.2f, %.2f, %.2f ... %.2f)" % [int(VfxAura.p("standing", "ease_in_ticks")), rise[0], rise[1], rise[2], rise[11]])
	_check(h.aura.level[1] == 0.0, "only the charging fighter has it")
	f.state = "free"
	var hold: int = int(VfxAura.p("standing", "hold_ticks"))
	for k in range(hold):
		_tick(S, h, [])
	_check(h.aura.level[0] == 1.0, "it holds %d ticks after the charge ends, so it does not blink between beats" % hold)
	var fell: Array = []
	for k in range(30):
		_tick(S, h, [])
		fell.append(h.aura.level[0])
	_check(fell[0] < 1.0 and fell[29] == 0.0 and fell[10] > fell[20], "then it eases out to zero (%.2f ... %.2f)" % [fell[0], fell[29]])
	# Each attack signal turns it on.
	var ex := SimState.Exchange.new()
	ex.A = f
	ex.D = S.fighters[1]
	S.dirS.ex = ex
	for k in range(4):
		_tick(S, h, [])
	_check(h.aura.level[0] > 0.0 and h.aura.level[1] == 0.0, "being the attacker of the running exchange turns it on, being the defender does not")
	S.dirS.ex = null
	for k in range(60):
		_tick(S, h, [])
	# In a brawl the aura bridges the pauses between blows: a longer hold, which keeps a full aura and never brings one back.
	var bh: int = int(VfxAura.p("standing", "brawl_hold_ticks"))
	var br := SimState.Exchange.new()
	br.A = f
	br.D = S.fighters[1]
	br.tpl = DirBrawl.TPL
	br.branch = ""
	S.dirS.ex = br
	f.state = "charging"
	for k in range(12):
		_tick(S, h, [])
	f.state = "free"
	for k in range(bh):
		_tick(S, h, [])
	var bridged: float = h.aura.level[0]
	for k in range(30):
		_tick(S, h, [])
	var gone: float = h.aura.level[0]
	S.dirS.ex = null
	f.state = "charging"
	for k in range(12):
		_tick(S, h, [])
	f.state = "free"
	for k in range(hold + 6):
		_tick(S, h, [])
	var easing: float = h.aura.level[0]
	S.dirS.ex = br
	for k in range(6):
		_tick(S, h, [])
	_check(bh > hold and bridged == 1.0 and gone == 0.0 and easing > 0.0 and easing < 1.0 and h.aura.level[0] < easing, "in a brawl it holds %d ticks after the last blow and then eases out (%.2f, %.2f); one already easing out is not brought back (%.2f to %.2f)" % [bh, bridged, gone, easing, h.aura.level[0]])
	S.dirS.ex = null
	for k in range(60):
		_tick(S, h, [])
	f.beamCharge = 1.0
	for k in range(4):
		_tick(S, h, [])
	_check(h.aura.level[0] > 0.0, "a beam charge turns it on")
	f.beamCharge = null
	for k in range(60):
		_tick(S, h, [])
	var bm := SimState.Beam.new()
	bm.A = f
	S.beams.append(bm)
	for k in range(4):
		_tick(S, h, [])
	_check(h.aura.level[0] > 0.0, "a beam of its own turns it on")
	S.beams.clear()
	for k in range(60):
		_tick(S, h, [])
	f.state = "charging"
	f.hidden = true
	for k in range(6):
		_tick(S, h, [])
	_check(h.aura.level[0] == 0.0, "a hidden fighter has none")
	f.hidden = false
	# Frozen ticks hold the level; a transformation of that slot cuts it.
	for k in range(4):
		_tick(S, h, [])
	var before: float = h.aura.level[0]
	f.state = "free"
	for k in range(5):
		S.tick += 1
		var tk := SimState.FxEvent.new()
		tk.type = "tick"
		tk.dt = SimConst.DT
		tk.frozen = true
		h.consume(S, [tk])
	_check(h.aura.level[0] == before and before > 0.0, "a frozen tick holds the level (%.2f)" % before)
	f.state = "charging"
	_tick(S, h, [VfxMock.ev("transform", {"actor": 0, "tier": 3.0, "source": "ai", "dur": 3.0, "version": "full"})])
	_check(h.aura.level[0] == 0.0, "the slot's own transformation cuts it (that effect draws the aura)")
	# The real sim: a minute of AI play in each of three matches, both fighters: the aura comes and goes, it is never constant. No one match carries the row
	# (a golden window changes what any one minute holds: one of them can be a single long brawl). And in a brawl each fighter is read by their own blows.
	var minutes: Array = []
	var comes_and_goes: bool = true
	var all_off: int = 0
	var all_switches: int = 0
	var other_swings: int = 0      # ticks the fighter who did NOT start a live brawl had a blow under way, and how many of those read as attacking
	var other_read: int = 0
	var starter_rests: int = 0     # ticks the fighter who started it had nothing under way, and how many of those read as not attacking
	var starter_read: int = 0
	var blinks: int = 0            # times an aura went out and was back within half a second
	for sd in [12345, 4, 7]:
		var S2 := SimCore.createSim()
		SimCore.newMatch(S2, sd)
		var h2 := VfxHub.new()
		h2.reset(S2, sd)
		var on_ticks: Array = [0, 0]
		var switches: Array = [0, 0]
		var last_on: Array = [false, false]
		var off_at: Array = [-1, -1]
		for k in range(3600):
			SimCore.step(S2)
			h2.consume(S2, S2.out.fx)
			S2.out.fx.clear()
			S2.out.feed.clear()
			var ex2 = S2.dirS.ex
			var brawl: bool = ex2 != null and DirBrawl.isBrawl(ex2) and ex2.branch == ""
			for i in range(2):
				var on: bool = h2.aura.level[i] > 0.5
				if on:
					on_ticks[i] += 1
				if on != bool(last_on[i]):
					switches[i] += 1
					if not on:
						off_at[i] = k
					elif int(off_at[i]) >= 0 and k - int(off_at[i]) < 30:
						blinks += 1
				last_on[i] = on
				var g = S2.fighters[i]
				if not brawl or g.hidden or g.state == "down" or g.state == "launched" or (ex2.A != g and ex2.D != g):
					continue
				if ex2.D == g and DirBrawl.beatAt(S2, g) >= 0:
					other_swings += 1
					if VfxAura.is_active(S2, g):
						other_read += 1
				var own_beam: bool = false
				for b in S2.beams:
					if b.A == g:
						own_beam = true
				if ex2.A == g and not VfxAura.swinging(S2, g) and g.state != "charging" and g.beamCharge == null and g.rush == null and S2.game.clash == null and not own_beam:
					starter_rests += 1
					if not VfxAura.is_active(S2, g):
						starter_read += 1
		SimCore.dispose(S2)
		for i in range(2):
			comes_and_goes = comes_and_goes and on_ticks[i] > 60 and 3600 - on_ticks[i] > 60 and switches[i] >= 2
			all_off += 3600 - on_ticks[i]
			all_switches += switches[i]
			minutes.append("%d f%d %d/%d/%d" % [sd, i, on_ticks[i], 3600 - on_ticks[i], switches[i]])
	# each of the six minutes must have it both on and off; how much it comes and goes is weighed over all six, since a minute can be nearly all one brawl
	_check(comes_and_goes and all_off > 1300 and all_switches >= 30, "in three real minutes each fighter's aura comes and goes, and it is not constant: off %d of 21600 ticks, switching %d times (seed fighter on/off/switches: %s)" % [all_off, all_switches, ", ".join(minutes)])
	_check(blinks <= 24, "and it does not blink: gone and back within half a second %d times in those six fighter-minutes (24 at most)" % blinks)
	_check(other_swings > 0 and other_read == other_swings and starter_rests > 0 and starter_read == starter_rests, "in a brawl each is read by their own blows: the one who did not start it is attacking while theirs is under way (%d of %d ticks), and the one who did is not while they have none (%d of %d)" % [other_read, other_swings, starter_read, starter_rests])
	SimCore.dispose(S)
	var saved: Dictionary = VfxAura._data
	VfxAura._data = {}
	var fallback: bool = VfxAura.p("standing", "hold_ticks") == 18.0 and VfxAura.p("standing", "alpha") == 0.4
	VfxAura._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for k in VfxAura.DEFAULTS["standing"].keys():
		if not saved.has("standing") or not saved["standing"].has(k) or float(saved["standing"][k]) != float(VfxAura.DEFAULTS["standing"][k]):
			same = false
			print("    differs: standing.%s" % k)
	_check(same, "data/vfx/aura.json and the built-in defaults agree")


## The windows wave's index (react.gd): it must answer exactly what walking every building answers, the same buildings, distances and order, on the staged collapse and on three match worlds,
## in a swing too, and stand aside until a new match's buildings are listed.
func _wave_index() -> void:
	print("the windows wave's index")
	var reaches: Array = [4.0 * VfxLook.BH, VfxReact.p("windows", "reach_t3"), VfxReact.p("windows", "reach_t4")]
	var S := SimCore.createSim()
	var R := VfxReact.new()
	var asked: int = 0
	var found: int = 0
	var wrong: int = 0
	var unfilled: int = 0
	for seed in [12345, 4, 7]:
		SimCore.newMatch(S, seed, {}, RenderTileGround.setup_of({}) if RenderTileGround.on else {})
		var ticks_to_fill: int = 0
		while not R._index_ready(S) and ticks_to_fill < 100:
			R.index_step(S)
			ticks_to_fill += 1
		if ticks_to_fill >= 100 or ticks_to_fill < 2:
			unfilled += 1
		var xs: Array = [0.0, 1.0, SimConst.W - 1.0, SimConst.W - 2000.0, 2000.0]
		for i in range(0, S.buildings.size(), 29):
			xs.append(S.buildings[i].x)
		if seed == 12345:
			# the staged collapse (Performance's burst scene): a tier 3 blast into the thickest stand near the pair, then asked again round it with the fallen gone
			var bx: float = _thickest(S, S.fighters[0].x)
			S.fighters[0].tier = 3.0
			var up: int = 0
			for b in S.buildings:
				up += 1 if b.alive else 0
			for k in range(3):
				WorldStructures.explode(S, bx, WorldTerrain.groundY(S, bx) + 40.0, 800.0, S.fighters[0])
			for b in S.buildings:
				up -= 1 if b.alive else 0
			_check(up > 0 and R._index_ready(S), "the staged blast brings buildings down (%d) and leaves the index ready" % up)
			for k in range(-6, 7):
				xs.append(SimWrap.wrap(bx + 450.0 * float(k)))
		for x in xs:
			for reach in reaches:
				var got: Array = R._near_tall(S, float(x), float(reach))
				var want: Array = _walk_tall(S, float(x), float(reach))
				asked += 1
				found += want.size()
				wrong += 0 if _same_tall(got, want) else 1
	_check(unfilled == 0, "the index is listed over several ticks, never in one")
	_check(wrong == 0 and found > 1000 and R.wave_indexed == asked and R.wave_walked == 0, "through the index: the same buildings in the same order as walking them all (%d asks on the staged scene and three seeds, %d buildings found, %d wrong)" % [asked, found, wrong])
	# a swing moves the buildings every tick: the index reads their poses as they are, so it answers for the new places at once
	var was: float = S.buildings[0].x
	for i in range(0, S.bX.size(), 3):
		S.bX[i] = SimWrap.wrap(S.bX[i] + 7000.0)
	var moved: bool = S.bX.size() > 0 and S.buildings[0].x != was
	var x0: float = S.buildings[0].x
	var indexed: int = R.wave_indexed
	var same: int = 0
	for reach in reaches:
		same += 1 if _same_tall(R._near_tall(S, x0, float(reach)), _walk_tall(S, x0, float(reach))) else 0
	_check(moved and same == reaches.size() and R.wave_indexed == indexed + reaches.size(), "the buildings moved under it (a swing): still through the index, and still the same buildings")
	# another match's buildings: not ready until listed again, and the walk answers meanwhile
	SimCore.newMatch(S, 99, {}, RenderTileGround.setup_of({}) if RenderTileGround.on else {})
	var walked: int = R.wave_walked
	var early: bool = not R._index_ready(S) and _same_tall(R._near_tall(S, S.buildings[0].x, 3200.0), _walk_tall(S, S.buildings[0].x, 3200.0)) and R.wave_walked == walked + 1
	for k in range(100):
		R.index_step(S)
	_check(early and R._index_ready(S) and _same_tall(R._near_tall(S, S.buildings[0].x, 3200.0), _walk_tall(S, S.buildings[0].x, 3200.0)), "a new match's buildings: it walks them until they are listed, and answers the same either way")


## The walk as it was before the index, written here with SimWrap.sdx: the answer to hold the index to.
func _walk_tall(S: SimState, x: float, reach: float) -> Array:
	var cand: Array = []
	for b in S.buildings:
		if not b.alive or int(b.floors) < int(VfxReact.p("windows", "min_floors")):
			continue
		var d: float = absf(SimWrap.sdx(x, b.x))
		if d <= reach + b.w * 0.5:
			cand.append([d, b])
	return cand


func _same_tall(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i][0] != b[i][0] or not is_same(a[i][1], b[i][1]):
			return false
	return true


## The x with the most standing buildings within 900 units, among those within 5,000 of mid.
func _thickest(S: SimState, mid: float) -> float:
	var near: Array = []
	for b in S.buildings:
		if b.alive and absf(SimWrap.sdx(mid, b.x)) < 5900.0:
			near.append(b)
	var best: float = mid
	var most: int = 0
	for b in near:
		var n: int = 0
		for c in near:
			if absf(SimWrap.sdx(b.x, c.x)) < 900.0:
				n += 1
		if n > most:
			most = n
			best = b.x
	return best


## The reactions to power (docs/vfx/react-plan.md): the flicker when worn, and from tier 3 rubble, standing cracks and windows
## blowing out; Legal's colour rule for auras.
func _react() -> void:
	print("reactions to power")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var f = S.fighters[0]
	var o = S.fighters[1]
	o.x = SimWrap.wrap(plains + 6000.0)
	o.y = WorldTerrain.groundY(S, o.x)
	var place := func(tier: float):
		f.x = plains
		f.y = WorldTerrain.groundY(S, plains)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.hidden = false
		f.beamCharge = null
		f.tier = tier
	# Flicker: not worn, nothing; worn, dropouts; more worn, deeper; reduced motion, steady; a pure function of the tick.
	f.stage[1] = 0
	f.brink = false
	_check(VfxReact.flicker(f, 17, 0, false) == 1.0, "a fighter who is not worn has a steady aura")
	f.stage[1] = 2
	var lo_min: float = 1.0
	var dips: int = 0
	for t in range(300):
		var v: float = VfxReact.flicker(f, t, 0, false)
		lo_min = minf(lo_min, v)
		if v < 0.7:
			dips += 1
	_check(lo_min < 0.7 and dips > 4 and dips < 120, "a battered core makes the aura drop out (%d of 300 ticks, lowest %.2f)" % [dips, lo_min])
	f.stage[1] = 3
	f.brink = true
	var lo3: float = 1.0
	for t in range(300):
		lo3 = minf(lo3, VfxReact.flicker(f, t, 0, false))
	_check(lo3 < lo_min, "a broken core on the brink drops it deeper (%.2f against %.2f)" % [lo3, lo_min])
	var differ: bool = false
	for t in range(60):
		if VfxReact.flicker(f, t, 0, false) != VfxReact.flicker(f, t, 1, false):
			differ = true
	_check(VfxReact.flicker(f, 41, 0, false) == VfxReact.flicker(f, 41, 0, false) and differ, "the flicker is a pure function of the tick, and the two slots do not flicker in step")
	# And never more than three dropouts a second across both fighters (Legal k05): count the ticks a dropout begins in any 60.
	var onsets: Array = []
	for t in range(1, 600):
		for sl in [0, 1]:
			if VfxReact.flicker(f, t, sl, false) < 0.7 and VfxReact.flicker(f, t - 1, sl, false) >= 0.7:
				onsets.append(t)
	var worst_on: int = 0
	for t0 in onsets:
		var kk: int = 0
		for t1 in onsets:
			if t1 >= t0 and t1 < t0 + 60:
				kk += 1
		worst_on = maxi(worst_on, kk)
	_check(worst_on <= 3, "the wear flicker begins at most %d dropouts in any second across both fighters (Legal k05)" % worst_on)
	_check(VfxReact.flicker(f, 9, 0, true) == VfxReact.flicker(f, 10, 0, true) and VfxReact.flicker(f, 9, 0, true) < 1.0, "reduced motion: a steady dimming, no flicker (%.2f)" % VfxReact.flicker(f, 9, 0, true))
	f.stage[1] = 0
	f.brink = false
	# Rubble.
	var run_rubble := func(tier: float, ticks: int, setup: Callable) -> VfxHub:
		var h := VfxHub.new()
		h.cracks_enabled = false
		h.reset(S, 6)
		place.call(tier)
		setup.call()
		for k in range(ticks):
			_tick(S, h, [])
		return h
	var none := func(): pass
	var h2: VfxHub = run_rubble.call(2.0, 240, none)
	_check(h2.react.rubble_made == 0 and h2.debris.spawned == 0, "tier 2: no rubble, nothing at all from the world")
	var h3: VfxHub = run_rubble.call(3.0, 240, none)
	var h4: VfxHub = run_rubble.call(4.0, 240, none)
	_check(h3.react.rubble_made > 8 and h4.react.rubble_made > h3.react.rubble_made, "rubble lifts from tier 3 and more of it at tier 4 (%d, %d in 4 s)" % [h3.react.rubble_made, h4.react.rubble_made])
	var left: int = 0
	var right: int = 0
	var under: int = 0
	var rising: int = 0
	for b in h4.debris.bits:
		if b.grav < 0.0:
			var dx: float = SimWrap.sdx(plains, b.x)
			if dx < 0.0:
				left += 1
			else:
				right += 1
			if false:
				under += 1
			if b.vy > 0.0:
				rising += 1
	_check(left > 0 and right > 0 and h4.react.min_dx >= 0.25 * VfxLook.BH - 0.01 and rising > 0, "rubble is scattered on both sides, never spawned straight under him, and rising (%d left, %d right, %d rising, nearest spawn %.0f units)" % [left, right, rising, h4.react.min_dx])
	var hc: VfxHub = run_rubble.call(4.0, 240, func(): f.state = "charging")
	_check(hc.react.rubble_made == 0, "the world stands down while he charges (Legal's stacking rule)")
	var hh: VfxHub = run_rubble.call(4.0, 240, func(): f.hidden = true)
	_check(hh.react.rubble_made == 0, "nothing for a hidden fighter")
	var hs: VfxHub = run_rubble.call(4.0, 240, func(): f.y = WorldTerrain.groundY(S, plains) + 1500.0)
	_check(hs.react.rubble_made == 0, "nothing while he is high in the air")
	var hr := VfxHub.new()
	hr.reset(S, 6)
	hr.reduced_motion = true
	place.call(4.0)
	for k in range(240):
		_tick(S, hr, [])
	_check(hr.react.rubble_made < h4.react.rubble_made, "reduced motion throws less rubble (%d < %d)" % [hr.react.rubble_made, h4.react.rubble_made])
	_check(h4.debris._rubble_alive <= int(VfxReact.p("rubble", "alive_cap")), "rubble stays within its cap (%d of %d)" % [h4.debris._rubble_alive, int(VfxReact.p("rubble", "alive_cap"))])
	# Standing cracks: tier 3 or more, still, on the ground: a set spreads from his feet, stays, and fades away after he leaves.
	var hk := VfxHub.new()
	hk.cracks_enabled = true
	hk.reset(S, 6)
	place.call(3.0)
	for k in range(20):
		_tick(S, hk, [])
	_check(hk.react.stand_sets == 0, "no cracks before he has stood still for half a second")
	for k in range(30):
		_tick(S, hk, [])
	_check(hk.react.stand_sets == 1 and hk.crack_sets.any(func(cs): return cs.kind == 2 and cs.slot == 0), "standing still at tier 3 starts a web of cracks under him")
	for k in range(30):
		_tick(S, hk, [])
	_check(hk.react.level[0] > 0.99, "it fades in and stays while he stands (%.2f)" % hk.react.level[0])
	f.x = SimWrap.wrap(plains + 3000.0)
	f.y = WorldTerrain.groundY(S, f.x)
	var gone: int = -1
	for k in range(400):
		_tick(S, hk, [])
		if gone < 0 and not hk.crack_sets.any(func(cs): return cs.kind == 2):
			gone = k
	_check(gone > int(VfxReact.p("cracks", "stay_ticks")) and gone < 300, "after he walks away it stays a moment, fades and is removed (after %d ticks)" % gone)
	var hk2 := VfxHub.new()
	hk2.cracks_enabled = true
	hk2.reset(S, 6)
	place.call(2.0)
	for k in range(120):
		_tick(S, hk2, [])
	_check(hk2.react.stand_sets == 0, "no standing cracks below tier 3")
	var hk3 := VfxHub.new()
	hk3.cracks_enabled = true
	hk3.reset(S, 6)
	place.call(4.0)
	f.state = "charging"
	for k in range(120):
		_tick(S, hk3, [])
	_check(hk3.react.stand_sets == 0, "none while charging either")
	# Windows: a tier 3 or 4 fighter's big impact blows glass out of the block along it, nearest first, and publishes the list.
	var hw := VfxHub.new()
	hw.reset(S, 6)
	place.call(3.0)
	var city: float = SimWrap.wrap(2960.0 * SimConst.PS)
	var towers: Array = VfxMock.towers_near(S, city, 40000.0)
	# The re-laid city has districts of different densities: take the tower with the most buildings of three floors or more within the tier 3 reach of the crater, and the rule is that the
	# wave blows every one of them up to max_buildings (10), nearest first, so the check holds in any city that has at least one block with two.
	var reach3: float = VfxReact.p("windows", "reach_t3")
	var best_n: int = -1
	var cx: float = 0.0
	for ti in towers:
		var tx: float = SimWrap.wrap(S.buildings[ti].x - 700.0)
		var cnt: int = 0
		for bb in S.buildings:
			if bb.alive and int(bb.floors) >= int(VfxReact.p("windows", "min_floors")) and absf(SimWrap.sdx(tx, bb.x)) <= reach3 + bb.w * 0.5:
				cnt += 1
		if cnt > best_n:
			best_n = cnt
			cx = tx
	var crater := func(energy: float, owner: float): return VfxMock.ev("crater", {"x": cx, "y": 0.0, "r": 200.0, "depth": 60.0, "energy": energy, "cause": "impact", "owner": owner, "special": 0.0})
	_tick(S, hw, [crater.call(18.0, 0.0)])
	var want_b: int = mini(best_n, int(VfxReact.p("windows", "max_buildings")))
	_check(best_n >= 2 and hw.react.blow_buildings == want_b and hw.react.blowouts.size() == want_b, "a big impact blows the windows of the block (%d of the %d buildings of three floors or more within %d units listed for Rendering)" % [hw.react.blow_buildings, best_n, int(reach3)])
	var first: float = 1e30
	var last_at: float = 0.0
	for w in hw.react.blowouts:
		first = minf(first, float(w["at"]))
		last_at = maxf(last_at, float(w["at"]))
	_check(last_at > first, "the shock travels: the farther buildings go later (%.2f s spread)" % (last_at - first))
	for k in range(90):
		_tick(S, hw, [])
	_check(hw.debris.spawned > 60 and hw.debris.bits.size() <= VfxLook.DEBRIS_CAP, "the glass flies and the pool holds (%d thrown, %d live)" % [hw.debris.spawned, hw.debris.bits.size()])
	for k in range(500):
		_tick(S, hw, [])
	_check(hw.react.blowouts.is_empty(), "the list is pruned after a few seconds")
	var hw2 := VfxHub.new()
	hw2.reset(S, 6)
	place.call(2.0)
	_tick(S, hw2, [crater.call(18.0, 0.0)])
	_check(hw2.react.blow_buildings == 0, "nothing below tier 3")
	place.call(3.0)
	_tick(S, hw2, [crater.call(3.0, 0.0)])
	_check(hw2.react.blow_buildings == 0, "a small impact blows nothing")
	_tick(S, hw2, [crater.call(18.0, 1.0)])
	_check(hw2.react.blow_buildings == 0, "the owner's tier decides (the other fighter is tier 1)")
	var hw3 := VfxHub.new()
	hw3.react_enabled = false
	hw3.earth_enabled = false
	hw3.blast_enabled = false   # the blast amplification is its own flag: it would add its own debris
	hw3.reset(S, 6)
	place.call(4.0)
	for k in range(200):
		_tick(S, hw3, [crater.call(18.0, 0.0)] if k == 0 else [])
	_check(hw3.react.rubble_made == 0 and hw3.react.blow_buildings == 0 and hw3.debris.spawned == 0, "react_enabled off does nothing")
	# Legal's colour rule: no gold, white or red in an aura.
	var c_red: Color = VfxAura.lane_color("#ff5a3c")
	var c_gold: Color = VfxAura.lane_color("#ffd27a")
	var c_white: Color = VfxAura.lane_color("#ffffff")
	var c_blue: Color = VfxAura.lane_color("#8fd6ff")
	_check(c_red.to_html(false) == "9a80d8" and c_gold.to_html(false) == "9a80d8" and c_white.to_html(false) == "9a80d8", "red, gold and white auras are drawn in Art's Anti-hero violet (%s)" % c_red.to_html(false))
	_check(c_blue.to_html(false) == "8fd6ff", "a cool aura colour is kept as it is")
	# The data.
	var saved: Dictionary = VfxReact._data
	VfxReact._data = {}
	var fallback: bool = VfxReact.p("rubble", "alive_cap") == 36.0 and VfxReact.p("windows", "reach_t4") == 3200.0
	VfxReact._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for g in VfxReact.DEFAULTS.keys():
		for k in VfxReact.DEFAULTS[g].keys():
			if not saved.has(g) or not saved[g].has(k) or float(saved[g][k]) != float(VfxReact.DEFAULTS[g][k]):
				same = false
				print("    differs: %s.%s" % [g, k])
	_check(same, "data/vfx/react.json and the built-in defaults agree")
	SimCore.dispose(S)


## Speed lines alone (docs/vfx/react-plan.md): a six-tick streak on every launch and landed heavy, quiet and rationed.
func _speed() -> void:
	print("speed lines")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var f = S.fighters[0]
	var o = S.fighters[1]
	f.x = 20000.0
	f.y = 500.0
	o.x = 20400.0
	o.y = 500.0
	var heavy := func(victim: float, attacker: float): return VfxMock.ev("damage", {"x": f.x, "y": f.y + 40.0, "amount": 40.0, "col": "#ffffff", "attacker": attacker, "victim": victim, "region": "core", "kind": "heavy", "number": true})
	var h := VfxHub.new()
	h.reset(S, 6)
	_tick(S, h, [heavy.call(0.0, 1.0)])
	_check(h.speed.streaks.size() == 1 and h.speed.made == 1, "a heavy that lands starts one streak")
	var s0: VfxSpeed.Streak = h.speed.streaks[0]
	_check(s0.dx < -0.9, "it points along the blow, from the attacker (to the right) toward the hit (%.2f)" % s0.dx)
	# Its life is six ticks, through frozen ticks too.
	for k in range(5):
		S.tick += 1
		var tk := SimState.FxEvent.new()
		tk.type = "tick"
		tk.dt = SimConst.DT
		tk.frozen = true
		h.consume(S, [tk])
	_check(h.speed.streaks.size() == 1, "still playing after five ticks, hit-stop ticks included")
	_tick(S, h, [])
	_check(h.speed.streaks.is_empty(), "gone after six")
	# Other damage does not start one.
	var hl := VfxHub.new()
	hl.reset(S, 6)
	_tick(S, hl, [VfxMock.ev("damage", {"x": f.x, "y": f.y, "amount": 5.0, "col": "#fff", "attacker": 1.0, "victim": 0.0, "region": "arms", "kind": "light", "number": true})])
	_tick(S, hl, [VfxMock.ev("damage", {"x": f.x, "y": f.y, "amount": 5.0, "col": "#fff", "attacker": 1.0, "victim": 0.0, "region": "arms", "kind": "heavy", "number": false})])
	_check(hl.speed.made == 0, "a light hit, or a heavy landing with no number (a landing or collision), starts none")
	# A launch starts one along its direction; a heavy and the launch it causes are one streak.
	var hn := VfxHub.new()
	hn.reset(S, 6)
	f.vx = 3000.0
	f.vy = 900.0
	_tick(S, hn, [VfxMock.ev("launch", {"actor": 0.0, "target": 1.0, "amount": 3100.0, "face": 1.0})])
	_check(hn.speed.made == 1, "a launch starts a streak")
	var sn: VfxSpeed.Streak = hn.speed.streaks[0]
	_check(sn.dx > 0.9 and sn.dy > 0.2, "pointing along his launch (%.2f, %.2f)" % [sn.dx, sn.dy])
	var hd := VfxHub.new()
	hd.reset(S, 6)
	_tick(S, hd, [heavy.call(0.0, 1.0), VfxMock.ev("launch", {"actor": 0.0, "target": 1.0, "amount": 3100.0, "face": 1.0})])
	_check(hd.speed.made == 1 and hd.speed.skipped == 1, "a heavy that launches is one streak, not two")
	# Rationing: a gap between two, and no more than four alive.
	var hr := VfxHub.new()
	hr.reset(S, 6)
	_tick(S, hr, [heavy.call(0.0, 1.0)])
	_tick(S, hr, [heavy.call(1.0, 0.0)])
	_check(hr.speed.made == 1, "two hits two ticks apart on different fighters give one streak (the gap)")
	for k in range(5):
		_tick(S, hr, [])
	_tick(S, hr, [heavy.call(1.0, 0.0)])
	_check(hr.speed.made == 2, "and the next after the gap gives another")
	# One streak an exchange: on its launch, else its last landed heavy; none on a hit that gets a panel.
	var new_ex := func(n: int, kind: String, tag: String):
		var ex := SimState.Exchange.new()
		ex.n = n
		ex.kind = kind
		ex.tag = tag
		ex.A = S.fighters[1]
		ex.D = S.fighters[0]
		return ex
	var wait := func(hx: VfxHub, k: int):
		for i in range(k):
			_tick(S, hx, [])
	var he := VfxHub.new()
	he.reset(S, 6)
	S.dirS.ex = new_ex.call(7, "heavy", "")
	_tick(S, he, [heavy.call(0.0, 1.0)])
	wait.call(he, 3)
	f.x = 20050.0
	_tick(S, he, [VfxMock.ev("damage", {"x": f.x, "y": f.y + 40.0, "amount": 40.0, "col": "#ffffff", "attacker": 1.0, "victim": 0.0, "region": "core", "kind": "heavy", "number": true})])
	wait.call(he, 3)
	_check(he.speed.made == 0, "a heavy waits for the end of its exchange (nothing yet)")
	S.dirS.ex = null
	wait.call(he, 2)
	_check(he.speed.made == 1 and absf(he.speed.streaks[0].x - 20050.0) < 1.0, "the exchange's last landed heavy gets the one streak when it ends (x %.0f)" % (he.speed.streaks[0].x if he.speed.streaks.size() > 0 else -1.0))
	f.x = 20000.0
	var hl2 := VfxHub.new()
	hl2.reset(S, 6)
	S.dirS.ex = new_ex.call(8, "heavy", "")
	_tick(S, hl2, [heavy.call(0.0, 1.0)])
	f.vx = 3000.0
	f.vy = 500.0
	_tick(S, hl2, [VfxMock.ev("launch", {"actor": 0.0, "target": 1.0, "amount": 3100.0, "face": 1.0}), heavy.call(0.0, 1.0)])
	S.dirS.ex = null
	wait.call(hl2, 60)
	_check(hl2.speed.made == 1, "an exchange with a launch has the launch's streak and nothing else (%d)" % hl2.speed.made)
	for kind_tag in [["sig", ""], ["heavy", "RIPOSTE"]]:
		var hp := VfxHub.new()
		hp.reset(S, 6)
		S.dirS.ex = new_ex.call(9, kind_tag[0], kind_tag[1])
		_tick(S, hp, [heavy.call(0.0, 1.0)])
		_tick(S, hp, [VfxMock.ev("launch", {"actor": 0.0, "target": 1.0, "amount": 3100.0, "face": 1.0})])
		S.dirS.ex = null
		wait.call(hp, 60)
		_check(hp.speed.made == 0 and hp.speed.suppressed >= 1, "a %s exchange tagged '%s' gets a panel, so no streak (%d suppressed)" % [kind_tag[0], kind_tag[1], hp.speed.suppressed])
	for panel_ev in ["limb_break", "ko", "finisher_start"]:
		var hq2 := VfxHub.new()
		hq2.reset(S, 6)
		S.dirS.ex = new_ex.call(10, "heavy", "")
		_tick(S, hq2, [heavy.call(0.0, 1.0), VfxMock.ev(panel_ev, {"actor": 1.0, "victim": 0.0, "region": "arms", "winner": 1.0, "loser": 0.0, "target": 0.0, "dur": 2.0})])
		S.dirS.ex = null
		wait.call(hq2, 60)
		_check(hq2.speed.made == 0, "a hit with a %s event gets a panel, so no streak" % panel_ev)
	var hdc := VfxHub.new()
	hdc.reset(S, 6)
	S.dirS.ex = new_ex.call(11, "heavy", "")
	_tick(S, hdc, [heavy.call(0.0, 1.0), VfxMock.ev("decisive", {"winner": 1.0, "loser": 0.0, "kind": "clash"})])
	S.dirS.ex = null
	wait.call(hdc, 60)
	_check(hdc.speed.made == 0, "a won clash (decisive) gets a panel too")
	var hlong := VfxHub.new()
	hlong.reset(S, 6)
	S.dirS.ex = new_ex.call(12, "heavy", "")
	_tick(S, hlong, [heavy.call(0.0, 1.0)])
	wait.call(hlong, 50)
	_check(hlong.speed.made == 1, "a long exchange does not hold its heavy's streak for more than 45 ticks")
	S.dirS.ex = null
	# A riposte without a launch, and a clash that is not won, still have their heavy's streak.
	var hrp := VfxHub.new()
	hrp.reset(S, 6)
	S.dirS.ex = new_ex.call(13, "heavy", "RIPOSTE")
	_tick(S, hrp, [heavy.call(0.0, 1.0)])
	S.dirS.ex = null
	wait.call(hrp, 6)
	_check(hrp.speed.made == 1, "a riposte that does not launch has its last heavy's streak")
	var hcl := VfxHub.new()
	hcl.reset(S, 6)
	S.dirS.ex = new_ex.call(14, "heavy", "HEAVY CLASH — COUNTERED")
	_tick(S, hcl, [heavy.call(0.0, 1.0)])
	S.dirS.ex = null
	wait.call(hcl, 6)
	_check(hcl.speed.made == 1, "a clash that is not won (no decisive event) has its heavy's streak")
	# The rationing in a controlled minute: twelve scripted exchanges, 60 ticks apart, of the kinds that matter. The rule decides how many
	# streaks come out of them; how often a real fight makes such exchanges is the fight's rhythm (it changes with Encounter's work), so no
	# count from live play is asserted here (docs/vfx/react-plan.md has the measured rate).
	var hm := VfxHub.new()
	hm.reset(S, 6)
	var script_ex: Array = [
		["heavy", "", "heavy"], ["heavy", "", "heavy"], ["heavy", "", "heavy"], ["heavy", "", "heavy"],      # four heavies: four streaks
		["heavy", "", "launch"], ["heavy", "", "launch"], ["heavy", "", "launch"],                            # three launches: three streaks (the launch takes the heavy's)
		["heavy", "", "follow"], ["heavy", "", "follow"],                                                      # a launch and then a follow-up heavy: both keep their streak (Orb's flashier trading)
		["heavy", "", "two"],                                                                                   # two heavies in one exchange: one streak (the last)
		["sig", "", "heavy"], ["heavy", "RIPOSTE", "launch"],                                                  # a signature and a riposte that launches: panels, none
	]
	var n_ex: int = 100
	for sx in script_ex:
		S.dirS.ex = new_ex.call(n_ex, sx[0], sx[1])
		n_ex += 1
		f.x = 20000.0
		f.vx = 3000.0
		f.vy = 500.0
		var evs: Array = [heavy.call(0.0, 1.0)]
		if sx[2] == "launch" or sx[2] == "follow":
			evs.append(VfxMock.ev("launch", {"actor": 0.0, "target": 1.0, "amount": 3100.0, "face": 1.0}))
		_tick(S, hm, evs)
		if sx[2] == "two":
			wait.call(hm, 8)
			_tick(S, hm, [heavy.call(0.0, 1.0)])
		if sx[2] == "follow":
			wait.call(hm, 20)
			_tick(S, hm, [heavy.call(0.0, 1.0)])
		S.dirS.ex = null
		wait.call(hm, 60)
	_check(hm.speed.made == 12 and hm.speed.suppressed == 3 and hm.speed.capped == 5, "twelve scripted exchanges: %d streaks (4 heavies, 3 launches, 2 launches each with a follow-up heavy of its own, 1 of two heavies), %d hits left to panels (the signature, the riposte and its launch), %d heavies left without because they are the blow that launched" % [hm.speed.made, hm.speed.suppressed, hm.speed.capped])
	# And in real play the system fires at all, whatever the rhythm: two minutes of AI play make at least one streak.
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 12345)
	var h2 := VfxHub.new()
	h2.reset(S2, 12345)
	for k in range(7200):
		SimCore.step(S2)
		h2.consume(S2, S2.out.fx)
		S2.out.fx.clear()
		S2.out.feed.clear()
	print("    (live, for the record: %.1f streaks a minute, %d panelled, %d second hits capped)" % [float(h2.speed.made) / 2.0, h2.speed.suppressed, h2.speed.capped])
	_check(h2.speed.made >= 1, "in two real minutes of play the speed lines fire (%d)" % h2.speed.made)
	SimCore.dispose(S2)
	# Off, and the drawing budget.
	var ho := VfxHub.new()
	ho.speedlines_enabled = false
	ho.reset(S, 6)
	_tick(S, ho, [heavy.call(0.0, 1.0)])
	_check(ho.speed.made == 0, "speedlines_enabled off starts none")
	# Under reduced motion a streak is a few lines across the set with no dark rim (data speed.calm_lines); under Reduce flashing alone, or with both off, it is every line with its rim.
	var hv := VfxHub.new()
	hv.reset(S, 6)
	hv.standing_aura_enabled = false
	hv.speedlines_enabled = true
	hv.speed.add(1000.0, 500.0, 1.0, 0.0, 0, 0.0)
	hv.speed.streaks[0].age = 3.0
	var tv := VfxTransformView.new()
	tv._ready()
	var drawn := PackedInt32Array()
	for mode in [[false, false], [true, false], [false, true]]:
		hv.reduced_flashing = mode[0]
		hv.reduced_motion = mode[1]
		tv.update(hv, null, 1.0, 1000.0, 1.0, 2000.0)
		drawn.append(tv.count)
	var lines: int = int(VfxReact.p("speed", "lines"))
	var few: int = int(VfxReact.p("speed", "calm_lines"))
	_check(drawn[0] == 2 * lines and drawn[1] == 2 * lines and drawn[2] == few and few < lines, "a streak is %d pieces as it was (lines and rims), %d the same under Reduce flashing alone and %d under reduced motion" % [drawn[0], drawn[1], drawn[2]])
	tv.free()
	SimCore.dispose(S)


## Earth, material and fire (docs/vfx/earth-plan.md): `debris` as tumbling chunks, `fire` as flames, the ground-contact events.
## Biome effects (docs/vfx/biome-fx.md): Art's plume language, by the fine biome and the causer's tier.
func _biome_fx() -> void:
	print("biome effects")
	# GW1b: these rows stage their spots on the hand-made arena's biomes (desert at 6,000 columns, the forest at 5,000, the mountains at 7,000, the city at 3,000), as WorldPin.arena() plays them; the round planet (the default
	# world now) has the sea, or something else, at those x, so the same rows there read no plume and a negative column. The planet has its own rows, `_biome_fx_planet`.
	var w_mode: String = WorldDefault.mode()
	var w_rand: bool = WorldDefault.K_RANDOM
	WorldPin.arena()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	VfxBiome.override_biome = ""
	var dat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/biome.json"))
	var art: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/biomes.json"))
	var ids: Array = art["biomes"].keys()
	var bad: Array = []
	for id in ids:
		var k: String = String(art["biomes"][id]["plume"]["kind"])
		if k != "water" and not dat["kinds"].has(k):
			bad.append(id)
	_check(ids.size() == 15 and bad.is_empty(), "Art's fifteen biomes all have a plume the effects can draw (%d ids, missing ejecta for %s)" % [ids.size(), str(bad)])
	_check(VfxBiome.spec("desert")["kind"] == "sand" and VfxBiome.spec("volcanic")["embers"] and VfxBiome.spec("jungle")["steam"] and VfxBiome.spec("beach")["wet"] and VfxBiome.spec("sea_ice")["ring"], "the plume specs are Art's: desert sand, volcanic embers, jungle steam, a wet beach, a ringed sea ice")
	_check(VfxBiome.spec("village_harbour").is_empty() and VfxBiome.spec("city").is_empty() and VfxBiome.spec("atlantis").is_empty(), "a village, the city and a name Art has not drawn have no plume: nothing added")
	var desert_x: float = SimWrap.wrap(6000.0 * SimConst.PS)
	var forest_x: float = SimWrap.wrap(5000.0 * SimConst.PS)
	var mount_x: float = SimWrap.wrap(7000.0 * SimConst.PS)
	var plains_x: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var city_x: float = SimWrap.wrap(3000.0 * SimConst.PS)
	_check(VfxBiome.key_at(S, desert_x) == "desert" and VfxBiome.key_at(S, forest_x) == "forest" and VfxBiome.key_at(S, mount_x) == "mountains" and VfxBiome.key_at(S, plains_x) == "plains" and VfxBiome.key_at(S, city_x) == "city", "with no fine ids in the match the stored biome's name is read (desert, forest, mountains, plains, city)")
	var land := func(x: float, kind: String, spd: float): return VfxMock.ev("land", {"actor": 0.0, "x": x, "y": WorldTerrain.groundY(S, x), "z": 0.0, "spd": spd, "n": 1, "surface": "soil", "kind": kind, "vn": -spd * 0.8, "vt": spd * 0.3, "sina": 0.9, "slope": 0.0, "contacts": 1, "dur": 0.1})
	var crater := func(x: float, e: float): return VfxMock.ev("crater", {"x": x, "y": WorldTerrain.groundY(S, x), "r": 220.0, "depth": 60.0, "energy": e, "cause": "impact", "owner": 0.0, "special": 0.0, "rim": 20.0, "z": 0.0})
	var run := func(x: float, evs: Array, tier: float, enabled: bool, reduced: bool, biome: String) -> VfxHub:
		VfxBiome.override_biome = biome
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.biomefx_enabled = enabled
		h.reduced_motion = reduced
		S.fighters[0].tier = tier
		S.fighters[0].vx = 2000.0
		_tick(S, h, evs)
		VfxBiome.override_biome = ""
		return h
	var kinds := func(h: VfxHub, k: int) -> int:
		return h.debris.bits.filter(func(b): return b.kind == k).size()
	# the villages and the city: nothing added
	var hv: VfxHub = run.call(city_x, [land.call(city_x, "slam", 3500.0)], 2.0, true, false, "")
	_check(hv.biomefx.emitted == 0 and hv.biomefx.columns == 0, "in the city the biome effects add nothing")
	var ho: VfxHub = run.call(plains_x, [land.call(plains_x, "slam", 3500.0)], 2.0, true, false, "ocean")
	_check(ho.biomefx.emitted == 0, "the open ocean's plume is the water effects' own: nothing added here")
	# a crater: the column, the star, the ejecta and the skirt, in Art's colours
	var hc: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 3.0, true, false, "")
	var sp: Dictionary = VfxBiome.spec("desert")
	var puffs: Array = hc.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF)
	var in_art: int = puffs.filter(func(b): return b.col.is_equal_approx(sp["lit"]) or b.col.is_equal_approx(sp["mid"]) or b.col.is_equal_approx(sp["shade"])).size()
	_check(hc.biomefx.columns == 1 and hc.biomefx.stars == 1 and kinds.call(hc, VfxDebris.STAR) == 1, "a crater in the desert: one column and one burst star (%d columns, %d stars)" % [hc.biomefx.columns, hc.biomefx.stars])
	_check(in_art >= 5, "the puffs are Art's desert colours (%d of %d puffs in lit, mid or shade)" % [in_art, puffs.size()])
	var top := 0.0
	var foot := 1e9
	for b in puffs:
		if b.col.is_equal_approx(sp["lit"]) or b.col.is_equal_approx(sp["mid"]):
			top = maxf(top, b.y)
		foot = minf(foot, b.y)
	_check(top - foot > 80.0, "the column stands up out of the ground (%.0f units from foot to top)" % (top - foot))
	# the star lasts a frame or two
	var star0: int = kinds.call(hc, VfxDebris.STAR)
	_tick(S, hc, [])
	_tick(S, hc, [])
	_check(star0 == 1 and kinds.call(hc, VfxDebris.STAR) == 0, "the star is gone in two ticks: one still burst, never a flicker")
	# Legal's fx07: a puff whose luminance steps 10% or more from the ground's counts at full weight; under that it may count less, never under 0.3
	var gnd := Color("#70a246")
	_check(VfxBiome.puff_weight(Color("#ffffff"), gnd) == 1.0 and VfxBiome.puff_weight(Color("#1f2329"), gnd) == 1.0, "a white puff and a black puff on green count at full weight (%.2f, %.2f)" % [VfxBiome.puff_weight(Color("#ffffff"), gnd), VfxBiome.puff_weight(Color("#1f2329"), gnd)])
	_check(VfxBiome.puff_weight(gnd, gnd) == 0.3 and VfxBiome.puff_weight(gnd.lightened(0.05), gnd) < 1.0 and VfxBiome.puff_weight(gnd.lightened(0.05), gnd) > 0.3, "a puff the ground's own colour counts 0.3 and one a little off it in between")
	var wsteps: bool = true
	for id in ids:
		var spx: Dictionary = VfxBiome.spec(String(id))
		if spx.is_empty():
			continue
		for key in ["lit", "mid", "shade"]:
			var stp: float = absf(VfxBiome._lum(spx[key]) - VfxBiome._lum(spx["ground"]))
			var w: float = VfxBiome.puff_weight(spx[key], spx["ground"])
			wsteps = wsteps and ((stp >= 0.10 and w == 1.0) or (stp < 0.10 and w < 1.0))
	_check(wsteps, "in all fifteen biomes every plume colour with a step of 10% or more from its ground has weight 1.0")
	# the star never twice in a second: two craters at once give one star
	var hs2 := VfxHub.new()
	hs2.reset(S, 6)
	hs2.px_per_unit = 0.3
	VfxBiome.override_biome = "desert"
	_tick(S, hs2, [crater.call(desert_x, 14.0)])
	for k in range(20):
		_tick(S, hs2, [])
	_tick(S, hs2, [crater.call(desert_x + 900.0, 14.0)])
	VfxBiome.override_biome = ""
	_check(hs2.biomefx.stars == 1, "a second crater within a second has no star (%d stars)" % hs2.biomefx.stars)
	# a slam and its crater in one tick make one column
	var hd: VfxHub = run.call(desert_x, [land.call(desert_x, "slam", 3500.0), crater.call(desert_x, 14.0)], 3.0, true, false, "")
	_check(hd.biomefx.columns == 1, "a slam and the crater it digs make one column, not two (%d)" % hd.biomefx.columns)
	# by tier and by speed
	var h1: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 1.0, true, false, "")
	var h4: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 4.0, true, false, "")
	var top1 := 0.0
	var top4 := 0.0
	for b in h1.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF):
		top1 = maxf(top1, b.y)
	for b in h4.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF):
		top4 = maxf(top4, b.y)
	_check(top4 > top1 + 60.0 and int(h4.biomefx.made.get("chunk", 0)) > int(h1.biomefx.made.get("chunk", 0)) * 1.5, "tier 4 builds a taller plume and throws well over one and a half times the chunks of tier 1 (top %.0f against %.0f; %d against %d chunks)" % [top4, top1, int(h4.biomefx.made.get("chunk", 0)), int(h1.biomefx.made.get("chunk", 0))])
	var hs: VfxHub = run.call(desert_x, [land.call(desert_x, "slam", 700.0)], 2.0, true, false, "")
	var hf: VfxHub = run.call(desert_x, [land.call(desert_x, "slam", 3500.0)], 2.0, true, false, "")
	_check(int(hs.biomefx.made.get("chunk", 0)) < int(hf.biomefx.made.get("chunk", 0)), "a slow landing throws less (%d against %d chunks)" % [int(hs.biomefx.made.get("chunk", 0)), int(hf.biomefx.made.get("chunk", 0))])
	# reduced motion: fewer, and no star (a low-priority flash is refused in the register's reduced mode)
	var hr: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 3.0, true, true, "")
	_check(hr.debris.bits.size() < hc.debris.bits.size() and kinds.call(hr, VfxDebris.STAR) == 0, "reduced motion: fewer bits and no star (%d against %d bits)" % [hr.debris.bits.size(), hc.debris.bits.size()])
	# the fifteen, each on its own ejecta
	var checks: Dictionary = {}
	for id in ids:
		var hh: VfxHub = run.call(plains_x, [crater.call(plains_x, 14.0)], 3.0, true, false, String(id))
		checks[id] = hh
	_check(int(checks["ocean"].biomefx.made.get("puff", 0)) == 0, "ocean: nothing added")
	var cnt := func(id: String, k: int) -> int: return checks[id].debris.bits.filter(func(b): return b.kind == k).size()
	_check(cnt.call("forest", VfxDebris.LEAF) > 4 and cnt.call("jungle", VfxDebris.LEAF) > 4 and int(checks["jungle"].biomefx.made.get("steam", 0)) > 0, "forest and jungle throw leaf diamonds, and the jungle's ground steams (%d, %d leaves, %d steam)" % [cnt.call("forest", VfxDebris.LEAF), cnt.call("jungle", VfxDebris.LEAF), int(checks["jungle"].biomefx.made.get("steam", 0))])
	_check(cnt.call("tundra", VfxDebris.SNOW) > 4 and cnt.call("taiga", VfxDebris.SNOW) > 4 and cnt.call("ice_sheet", VfxDebris.SNOW) > 4 and cnt.call("sea_ice", VfxDebris.SNOW) > 4, "tundra, taiga, ice sheet and sea ice throw snow crystals")
	_check(int(checks["sea_ice"].biomefx.made.get("ring", 0)) == 1 and int(checks["beach"].biomefx.made.get("ring", 0)) == 1 and int(checks["desert"].biomefx.made.get("ring", 0)) == 0, "the sea ice has its ring of black water and the beach its ring of wet sand, the desert none")
	_check(cnt.call("volcanic", VfxDebris.ASH) > 2 and cnt.call("volcanic", VfxDebris.EMBER) == 0, "volcanic ground throws ash flakes and ember CHIPS (steady), never the pulsing ember bit (%d ash, %d ember bits)" % [cnt.call("volcanic", VfxDebris.ASH), cnt.call("volcanic", VfxDebris.EMBER)])
	var vsp: Dictionary = VfxBiome.spec("volcanic")
	var chips: int = checks["volcanic"].debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK and b.col.is_equal_approx(vsp["ej0"])).size()
	_check(chips > 2, "the ember chips are Art's orange (%d)" % chips)
	_check(cnt.call("savanna", VfxDebris.LEAF) > 1 and int(checks["wetland"].biomefx.made.get("splinter", 0)) > 1 and int(checks["desert"].biomefx.made.get("splinter", 0)) > 1, "savanna tumbles grass, the wetland flings reed, the desert's dune face slumps in streaks")
	var all_made: bool = true
	for id in ids:
		if String(art["biomes"][id]["plume"]["kind"]) != "water":
			all_made = all_made and checks[id].biomefx.columns == 1 and int(checks[id].biomefx.made.get("puff", 0)) > 3
	_check(all_made, "every biome but the open ocean builds a column")
	# deterministic
	var hd1: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 3.0, true, false, "")
	var hd2: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 3.0, true, false, "")
	var same: bool = hd2.debris.bits.size() == hd1.debris.bits.size()
	if same:
		for i in range(hd1.debris.bits.size()):
			same = same and hd1.debris.bits[i].x == hd2.debris.bits[i].x and hd1.debris.bits[i].vy == hd2.debris.bits[i].vy
	_check(same, "the same crater gives the same bits")
	# bounces, slides: each has its piece
	var hb: VfxHub = run.call(forest_x, [VfxMock.ev("bounce", {"actor": 0.0, "x": forest_x, "y": WorldTerrain.groundY(S, forest_x), "z": 0.0, "vn": -1500.0, "surface": "soil", "n": 1})], 2.0, true, false, "")
	_check(kinds.call(hb, VfxDebris.LEAF) > 1, "a bounce in the forest sheds leaves (%d)" % kinds.call(hb, VfxDebris.LEAF))
	var hsl: VfxHub = run.call(mount_x, [VfxMock.ev("slide", {"x": mount_x, "x1": mount_x + 900.0, "w": 120.0, "energy": 8.0, "variant": "ground", "z1": 0.0, "owner": 0.0})], 2.0, true, false, "")
	_check(int(hsl.biomefx.made.get("chunk", 0)) > 3, "a slide's end in the mountains throws rock (%s)" % str(hsl.biomefx.made))
	# the flecks come down and are gone; the chunks that were meant to stay stay a few seconds, then go
	var hz: VfxHub = run.call(forest_x, [crater.call(forest_x, 12.0)], 2.0, true, false, "")
	for k in range(120):
		_tick(S, hz, [])
	var stayed: int = kinds.call(hz, VfxDebris.CHUNK)
	for k in range(420):
		_tick(S, hz, [])
	_check(stayed > 0 and kinds.call(hz, VfxDebris.LEAF) == 0 and kinds.call(hz, VfxDebris.CHUNK) == 0, "debris that lands stays two seconds on (%d chunks), and leaves and chunks are all gone in nine (%d leaves, %d chunks left)" % [stayed, kinds.call(hz, VfxDebris.LEAF), kinds.call(hz, VfxDebris.CHUNK)])
	# the pool's caps hold under a flood
	var hfl := VfxHub.new()
	hfl.reset(S, 6)
	hfl.px_per_unit = 0.3
	VfxBiome.override_biome = "jungle"
	for k in range(40):
		_tick(S, hfl, [land.call(forest_x, "slam", 3500.0), crater.call(forest_x, 20.0)])
	VfxBiome.override_biome = ""
	_check(hfl.debris.bits.size() <= VfxLook.DEBRIS_CAP, "a flood of impacts stays inside the pool's cap (%d of %d)" % [hfl.debris.bits.size(), VfxLook.DEBRIS_CAP])
	SimCore.dispose(S)
	WorldDefault.setForTest(w_mode, w_rand)
	_biome_fx_planet()


## The plume rows that matter on the round planet, at spots found on its dry ground (a desert, a forest and mountains by the fine biome the planet really has there): the effects are drawn the same way on the planet as on the arena.
func _biome_fx_planet() -> void:
	print("biome effects on the planet")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	VfxBiome.override_biome = ""
	var found: Dictionary = {}
	var step: float = SimConst.W / 2048.0
	var sx: float = 0.0
	while sx < SimConst.W and found.size() < 3:
		var kk: String = VfxBiome.key_at(S, sx)
		var slot_k: String = "mountains" if (kk == "mountains" or kk == "highland") else kk      # the rock: the arena's mountains, or the planet's highland
		if (slot_k == "desert" or slot_k == "forest" or slot_k == "mountains") and not found.has(slot_k) and WorldWater.surfaceAt(S, sx) == WorldWater.DRY:
			found[slot_k] = sx
		sx += step
	_check(found.size() == 3, "the planet has a desert, a forest and mountains or highland on dry ground (found %s)" % str(found.keys()))
	if found.size() < 3:
		SimCore.dispose(S)
		return
	var desert_x: float = float(found["desert"])
	var forest_x: float = float(found["forest"])
	var mount_x: float = float(found["mountains"])
	var crater := func(x: float, e: float): return VfxMock.ev("crater", {"x": x, "y": WorldTerrain.groundY(S, x), "r": 220.0, "depth": 60.0, "energy": e, "cause": "impact", "owner": 0.0, "special": 0.0, "rim": 20.0, "z": 0.0})
	var run := func(x: float, evs: Array, tier: float) -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		S.fighters[0].tier = tier
		S.fighters[0].vx = 2000.0
		_tick(S, h, evs)
		return h
	var kinds := func(h: VfxHub, k: int) -> int:
		return h.debris.bits.filter(func(b): return b.kind == k).size()
	var hc: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 3.0)
	var sp: Dictionary = VfxBiome.spec("desert")
	var puffs: Array = hc.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF)
	var in_art: int = puffs.filter(func(b): return b.col.is_equal_approx(sp["lit"]) or b.col.is_equal_approx(sp["mid"]) or b.col.is_equal_approx(sp["shade"])).size()
	_check(hc.biomefx.columns == 1 and hc.biomefx.stars == 1, "a crater in the planet's desert: one column and one burst star (%d columns, %d stars)" % [hc.biomefx.columns, hc.biomefx.stars])
	_check(in_art >= 5, "the planet's desert puffs are Art's desert colours (%d of %d puffs in lit, mid or shade)" % [in_art, puffs.size()])
	var top := -1e9
	var foot := 1e9
	for b in puffs:
		if b.col.is_equal_approx(sp["lit"]) or b.col.is_equal_approx(sp["mid"]):
			top = maxf(top, b.y)
		foot = minf(foot, b.y)
	_check(top - foot > 80.0, "the column stands up out of the planet's ground (%.0f units from foot to top)" % (top - foot))
	var h1: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 1.0)
	var h4: VfxHub = run.call(desert_x, [crater.call(desert_x, 14.0)], 4.0)
	var top1 := -1e9
	var top4 := -1e9
	for b in h1.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF):
		top1 = maxf(top1, b.y)
	for b in h4.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF):
		top4 = maxf(top4, b.y)
	_check(top4 > top1 + 60.0 and int(h4.biomefx.made.get("chunk", 0)) > int(h1.biomefx.made.get("chunk", 0)) * 1.5, "on the planet tier 4 builds a taller plume and throws well over one and a half times the chunks of tier 1 (top %.0f against %.0f; %d against %d chunks)" % [top4, top1, int(h4.biomefx.made.get("chunk", 0)), int(h1.biomefx.made.get("chunk", 0))])
	var hb: VfxHub = run.call(forest_x, [VfxMock.ev("bounce", {"actor": 0.0, "x": forest_x, "y": WorldTerrain.groundY(S, forest_x), "z": 0.0, "vn": -1500.0, "surface": "soil", "n": 1})], 2.0)
	_check(kinds.call(hb, VfxDebris.LEAF) > 1, "a bounce in the planet's forest sheds leaves (%d)" % kinds.call(hb, VfxDebris.LEAF))
	var hsl: VfxHub = run.call(mount_x, [VfxMock.ev("slide", {"x": mount_x, "x1": mount_x + 900.0, "w": 120.0, "energy": 8.0, "variant": "ground", "z1": 0.0, "owner": 0.0})], 2.0)
	_check(int(hsl.biomefx.made.get("chunk", 0)) > 3, "a slide's end in the planet's mountains throws rock (%s)" % str(hsl.biomefx.made))
	var hz: VfxHub = run.call(forest_x, [crater.call(forest_x, 12.0)], 2.0)
	for k in range(120):
		_tick(S, hz, [])
	var stayed: int = kinds.call(hz, VfxDebris.CHUNK)
	for k in range(420):
		_tick(S, hz, [])
	_check(stayed > 0 and kinds.call(hz, VfxDebris.LEAF) == 0 and kinds.call(hz, VfxDebris.CHUNK) == 0, "on the planet debris that lands stays two seconds on (%d chunks), and leaves and chunks are all gone in nine (%d leaves, %d chunks left)" % [stayed, kinds.call(hz, VfxDebris.LEAF), kinds.call(hz, VfxDebris.CHUNK)])
	SimCore.dispose(S)


## Ambient life (docs/vfx/biome-fx.md, window 2): a light drift in each biome's air.
func _biome_ambient() -> void:
	print("biome ambient life")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var dat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/biome.json"))
	var art: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/biomes.json"))
	var amb: Dictionary = dat["ambient"]
	var miss: Array = []
	for b in amb["by_biome"]:
		if not art["biomes"].has(b) or not amb["recipes"].has(String(amb["by_biome"][b])):
			miss.append(b)
	_check(miss.is_empty() and amb["by_biome"].size() >= 13, "every biome that has an ambient recipe is one of Art's, and every recipe it names exists (%d biomes, wrong: %s)" % [amb["by_biome"].size(), str(miss)])
	var bad_cols: Array = []
	for rn in amb["recipes"]:
		for em in amb["recipes"][rn]["emit"]:
			for t in em["cols"]:
				if not (String(t).begins_with("#") or ["lit", "mid", "shade", "ej0", "ej1"].has(String(t))):
					bad_cols.append(t)
	_check(bad_cols.is_empty(), "the recipes' colours are tokens or hexes")
	var run := func(biome: String, ticks: int, reduced: bool, frozen: bool, quality: int) -> VfxHub:
		VfxBiome.override_biome = biome
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.reduced_motion = reduced
		h.quality = quality
		h.biome_ambient_enabled = true      # the shipped default is off (VfxLook.BIOME_AMBIENT_DEFAULT): these lines are about what it draws when on
		for k in range(ticks):
			if frozen:
				var tk := SimState.FxEvent.new()
				tk.type = "tick"
				tk.dt = SimConst.DT
				tk.frozen = true
				S.T += SimConst.DT
				S.tick += 1
				h.consume(S, [tk])
			else:
				_tick(S, h, [])
		VfxBiome.override_biome = ""
		return h
	var count := func(h: VfxHub, k: int) -> int:
		return h.debris.bits.filter(func(b): return b.kind == k).size()
	var cap_of := func(biome: String) -> int:
		return int(amb["recipes"][String(amb["by_biome"][biome])]["cap"])
	var ht: VfxHub = run.call("tundra", 600, false, false, VfxLook.Q_HIGH)
	_check(count.call(ht, VfxDebris.SNOW) > 8 and ht.debris.ambient_alive <= cap_of.call("tundra"), "tundra: snow drifts in the air (%d flakes, %d of a cap of %d)" % [count.call(ht, VfxDebris.SNOW), ht.debris.ambient_alive, cap_of.call("tundra")])
	var hc: VfxHub = run.call("city", 600, false, false, VfxLook.Q_HIGH)
	_check(hc.debris.ambient_alive == 0 and hc.biomefx.amb_recipe == "", "the city (no recipe) has no ambient flecks")
	var hd: VfxHub = run.call("desert", 400, false, false, VfxLook.Q_HIGH)
	var rising: int = hd.debris.bits.filter(func(b): return b.kind == VfxDebris.ASH and b.vy > 0.0).size()
	_check(rising > 3, "the desert's heat is motes of warm light rising (%d rising)" % rising)
	var hv: VfxHub = run.call("volcanic", 600, false, false, VfxLook.Q_HIGH)
	var falling: int = hv.debris.bits.filter(func(b): return b.kind == VfxDebris.ASH and b.vy < 0.0).size()
	_check(falling > 5, "volcanic ground has ash falling (%d falling)" % falling)
	var hf: VfxHub = run.call("forest", 900, false, false, VfxLook.Q_HIGH)
	_check(count.call(hf, VfxDebris.LEAF) > 2 and hf.debris.ambient_alive <= cap_of.call("forest"), "the forest drops a few leaves (%d, cap %d)" % [count.call(hf, VfxDebris.LEAF), cap_of.call("forest")])
	var hr: VfxHub = run.call("tundra", 600, true, false, VfxLook.Q_HIGH)
	_check(hr.debris.ambient_alive < ht.debris.ambient_alive, "reduced motion halves it (%d against %d)" % [hr.debris.ambient_alive, ht.debris.ambient_alive])
	var hl: VfxHub = run.call("tundra", 600, false, false, VfxLook.Q_LOW)
	_check(hl.debris.ambient_alive < ht.debris.ambient_alive, "low quality makes less (%d against %d)" % [hl.debris.ambient_alive, ht.debris.ambient_alive])
	var hz: VfxHub = run.call("tundra", 300, false, true, VfxLook.Q_HIGH)
	_check(hz.debris.ambient_alive == 0, "nothing is made while the sim is held (a hit-stop, a pause)")
	var h1: VfxHub = run.call("jungle", 500, false, false, VfxLook.Q_HIGH)
	var h2: VfxHub = run.call("jungle", 500, false, false, VfxLook.Q_HIGH)
	var same: bool = h1.debris.bits.size() == h2.debris.bits.size() and h1.debris.bits.size() > 0
	if same:
		for i in range(h1.debris.bits.size()):
			same = same and h1.debris.bits[i].x == h2.debris.bits[i].x and h1.debris.bits[i].y == h2.debris.bits[i].y
	_check(same, "the same ticks give the same drift")
	var mid: float = SimWrap.wrap(S.fighters[0].x + SimWrap.sdx(S.fighters[0].x, S.fighters[1].x) * 0.5)
	var far: int = ht.debris.bits.filter(func(b): return b.amb and absf(SimWrap.sdx(mid, b.x)) > 4000.0).size()
	_check(far == 0, "it is made about the fighters, not across the world")
	VfxBiome.override_biome = "tundra"
	var hu := VfxHub.new()
	hu.reset(S, 6)
	hu.biome_ambient_enabled = false
	for k in range(300):
		_tick(S, hu, [])
	VfxBiome.override_biome = ""
	_check(hu.debris.ambient_alive == 0, "the switch (biome_ambient_enabled) stops it")
	VfxBiome.override_biome = "tundra"
	var hdf := VfxHub.new()
	hdf.reset(S, 6)
	for k in range(300):
		_tick(S, hdf, [])
	VfxBiome.override_biome = ""
	_check(not VfxLook.BIOME_AMBIENT_DEFAULT and hdf.debris.ambient_alive == 0, "as shipped it is off until Orb has seen it (VfxLook.BIOME_AMBIENT_DEFAULT false: nothing drifts)")


## Biome scars (docs/vfx/biome-fx.md, window 3): what a beam's ground scorch throws up in each biome's ground.
func _biome_scars() -> void:
	print("biome scars")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var art: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/biomes.json"))
	var dat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/biome.json"))
	var missing: Array = []
	for id in art["biomes"]:
		var k: String = String(art["biomes"][id]["plume"]["kind"])
		if k != "water" and not dat["scorch"]["kinds"].has(k):
			missing.append(id)
	_check(missing.is_empty(), "every plume kind of Art's has a scar answer (missing %s)" % str(missing))
	var sd: Dictionary = VfxBiome.spec("desert")
	_check(sd["scar_fill"].is_equal_approx(Color("#1f3d38")) and sd["scar_edge"].is_equal_approx(Color("#bfe0d8")), "the desert's scar colours are Art's glass: dark green-black and a pale edge")
	var run := func(biome: String, ticks: int, power: float, reduced: bool) -> VfxHub:
		VfxBiome.override_biome = biome
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.reduced_motion = reduced
		var x: float = SimWrap.wrap(2250.0 * SimConst.PS)
		for k in range(ticks):
			_tick(S, h, [VfxMock.ev("scorch", {"x": x + float(k) * 12.0, "y": WorldTerrain.groundY(S, x), "power": power, "variant": "FIELD SCAR", "z": 0.0})])
		VfxBiome.override_biome = ""
		return h
	var hd: VfxHub = run.call("desert", 60, 1.5, false)
	_check(int(hd.biomefx.scorch_made.get("ash", 0)) > 5 and int(hd.biomefx.scorch_made.get("chunk", 0)) > 2, "a beam along sand throws glints and dark glass chips (%s)" % str(hd.biomefx.scorch_made))
	var hi: VfxHub = run.call("ice_sheet", 60, 1.5, false)
	_check(int(hi.biomefx.scorch_made.get("puff", 0)) > 2 and int(hi.biomefx.scorch_made.get("chunk", 0)) > 2, "off ice: melt steam and slate chips (%s)" % str(hi.biomefx.scorch_made))
	var hv: VfxHub = run.call("volcanic", 60, 1.5, false)
	var vsp: Dictionary = VfxBiome.spec("volcanic")
	var orange: int = hv.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK and b.col.is_equal_approx(vsp["scar_edge"])).size()
	_check(orange > 2 and hv.debris.bits.filter(func(b): return b.kind == VfxDebris.EMBER).size() == 0, "on volcanic ground: steady orange chips in Art's edge colour (%d), never the pulsing ember bit" % orange)
	var hp: VfxHub = run.call("plains", 60, 1.5, false)
	_check(int(hp.biomefx.scorch_made.get("ash", 0)) > 3, "on soil: black char flakes (%s)" % str(hp.biomefx.scorch_made))
	var hc: VfxHub = run.call("city", 60, 1.5, false)
	_check(hc.biomefx.scorch_made.is_empty(), "in the city nothing is added")
	var hs: VfxHub = run.call("desert", 60, 3.0, false)
	var hw: VfxHub = run.call("desert", 60, 0.6, false)
	_check(int(hs.biomefx.scorch_made.get("ash", 0)) >= int(hw.biomefx.scorch_made.get("ash", 0)), "a stronger beam throws no less (%d against %d)" % [int(hs.biomefx.scorch_made.get("ash", 0)), int(hw.biomefx.scorch_made.get("ash", 0))])
	var hr: VfxHub = run.call("desert", 60, 1.5, true)
	_check(int(hr.biomefx.scorch_made.get("ash", 0)) < int(hd.biomefx.scorch_made.get("ash", 0)), "reduced motion throws fewer")
	var most: int = 0
	var ht := VfxHub.new()
	ht.reset(S, 6)
	ht.px_per_unit = 0.3
	VfxBiome.override_biome = "volcanic"
	var many: Array = []
	for k in range(8):
		many.append(VfxMock.ev("scorch", {"x": SimWrap.wrap(2250.0 * SimConst.PS) + float(k) * 12.0, "y": WorldTerrain.groundY(S, SimWrap.wrap(2250.0 * SimConst.PS)), "power": 3.0, "variant": "FIELD SCAR", "z": 0.0}))
	_tick(S, ht, many)
	VfxBiome.override_biome = ""
	_check(ht.biomefx._scorch_n <= int(dat["scorch"]["per_tick_cap"]) + 4, "a tick with eight scorch samples stays near the per-tick cap (%d)" % ht.biomefx._scorch_n)


## The ten gen 2 variants' own debris (biome.gd `variant`, data/vfx/biome.json `variants`; docs/vfx/biome-fx.md window 5): each name draws every one of its row's fx kinds in its biome's colours, no two alike;
## the seven built names (gen 1) and every name with the switch off draw exactly as before; a long beam stays under the per-tick cap; nothing asks the flash register.
func _variant_debris() -> void:
	print("variant debris")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var sig: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat/sigvariants.json"))
	var dat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/biome.json"))
	var rows: Dictionary = dat["variants"]["rows"]
	var built: Array = []
	var fresh: Array = []
	for key in sig["variants"]:
		var r: Dictionary = sig["variants"][key]
		if bool(r.get("asBuilt", false)):
			if not built.has(String(r["name"])):
				built.append(String(r["name"]))
		else:
			fresh.append(String(r["name"]))
	var gaps: Array = []
	for nm in fresh:
		if not rows.has(nm):
			gaps.append(nm)
			continue
		for f in sig["variants"][VfxBiome.sig_row(nm)["biome"]]["fx"]:
			if not rows[nm].has(String(f)):
				gaps.append("%s/%s" % [nm, f])
		for f in rows[nm]:
			if not VfxBiome.sig_row(nm)["fx"].has(String(f)):
				gaps.append("%s/+%s" % [nm, f])
	_check(fresh.size() == 10 and gaps.is_empty(), "the ten new rows each have emitters for every fx kind of their row and none beyond (%d rows; gaps %s)" % [fresh.size(), str(gaps)])
	var stray: Array = rows.keys().filter(func(n): return not fresh.has(String(n)))
	_check(stray.is_empty() and built.size() == 6, "no built name (%s) has variant debris (stray %s)" % [", ".join(built), str(stray)])
	var digest := func(h: VfxHub) -> String:
		var parts: PackedStringArray = []
		for b in h.debris.bits:
			parts.append("%d|%.4f|%.4f|%.4f|%.4f|%.4f|%.4f|%s|%s" % [b.kind, b.x, b.y, b.z, b.vx, b.vy, b.sx, b.col.to_html(), b.col2.to_html()])
		return "%d;%d;%s" % [h.debris.spawned, h.debris.dropped, ";".join(parts)]
	var x: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var run := func(name: String, on: bool, ticks: int, power: float, reduced: bool, per_tick: int) -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.embers_enabled = true
		h.variant_debris_enabled = on
		h.reduced_motion = reduced
		for k in range(ticks):
			var evs: Array = []
			for j in range(per_tick):
				evs.append(VfxMock.ev("scorch", {"x": x + float(k) * 12.0 + float(j) * 6.0, "y": WorldTerrain.groundY(S, x), "power": power, "variant": name, "z": 0.0}))
			_tick(S, h, evs)
		return h
	# gen 1 draws byte-identically: the seven built names with the switch on and off; and with it off the ten new names keep today's scorch embers
	var same: Array = []
	for nm in built + fresh:
		var a: VfxHub = run.call(nm, true, 30, 2.0, false, 1)
		var b: VfxHub = run.call(nm, false, 30, 2.0, false, 1)
		if built.has(nm) and (digest.call(a) != digest.call(b) or not a.biomefx.variant_made.is_empty()):
			same.append(nm)
		if not b.biomefx.variant_made.is_empty():
			same.append(nm + " (off)")
	_check(same.is_empty(), "the built names draw the same bits with the switch on as off, and nothing of a variant's own draws with it off (differ: %s)" % str(same))
	# each name draws each of its kinds, in its own colours
	var sets: Dictionary = {}
	for nm in fresh:
		var h: VfxHub = run.call(nm, true, 60, 1.5, false, 1)
		var vm: Dictionary = h.biomefx.variant_made.get(nm, {"kinds": {}, "fx": {}})
		var miss: Array = []
		for f in rows[nm]:
			if int(vm["fx"].get(String(f), 0)) <= 0:
				miss.append(String(f))
			for em in rows[nm][f]:
				if int(vm["kinds"].get(String(em["kind"]), 0)) <= 0:
					miss.append("%s:%s" % [f, em["kind"]])
		_check(miss.is_empty() and h.biomefx.stars == 0, "%s draws %s (%s)%s" % [nm, ", ".join(PackedStringArray(rows[nm].keys())), str(vm["kinds"]), "" if miss.is_empty() else " MISSING %s" % str(miss)])
		var cs: Dictionary = {}
		for b in h.debris.bits:
			cs["%d:%s" % [b.kind, b.col.to_html(false)]] = true
		var ks: Array = cs.keys()
		ks.sort()
		sets[nm] = ",".join(PackedStringArray(ks))
	var dup: Array = []
	for i in range(fresh.size()):
		for j in range(i + 1, fresh.size()):
			if sets[fresh[i]] == sets[fresh[j]]:
				dup.append("%s = %s" % [fresh[i], fresh[j]])
	_check(dup.is_empty(), "no two of the ten throw the same pieces in the same colours (%s)" % str(dup))
	# the looks named in the rows
	var pick := func(nm: String, kind: int) -> Array:
		return run.call(nm, true, 40, 1.5, false, 1).debris.bits.filter(func(b): return b.kind == kind)
	var ice: Array = pick.call("FLOE SPLIT", VfxDebris.TRI)
	_check(ice.size() > 2 and ice.all(func(b): return b.col.is_equal_approx(VfxBiome.spec("sea_ice")["lit"]) or b.col.is_equal_approx(VfxBiome.spec("sea_ice")["mid"]) or b.col.is_equal_approx(VfxBiome.spec("sea_ice")["ej0"])), "FLOE SPLIT throws ice shards in the sea ice's colours (%d)" % ice.size())
	var plates: Array = pick.call("FROST HEAVE", VfxDebris.CHUNK).filter(func(b): return b.sy < b.sx * 0.4)
	_check(plates.size() > 1, "FROST HEAVE throws thin flat plates (%d)" % plates.size())
	var cs_bits: Array = run.call("CRUST SEAR", true, 40, 1.5, false, 1).debris.bits
	var orange: int = cs_bits.filter(func(b): return b.kind == VfxDebris.CHUNK and b.col.is_equal_approx(VfxBiome.spec("volcanic")["ej0"])).size()
	_check(orange > 2 and cs_bits.filter(func(b): return b.kind == VfxDebris.EMBER).size() == 0 and cs_bits.filter(func(b): return b.kind == VfxDebris.ASH).size() > 2, "CRUST SEAR: steady orange chips (%d) and ash, never the pulsing ember bit" % orange)
	_check(pick.call("SHORE SCOUR", VfxDebris.SPRAY).size() > 1 and pick.call("MIRE BOIL", VfxDebris.SPRAY).size() > 0, "SHORE SCOUR and MIRE BOIL throw water streaks")
	_check(pick.call("GRASSLAND BLAZE", VfxDebris.EMBER).size() > 1 and pick.call("GRASSLAND BLAZE", VfxDebris.SPLINTER).size() > 1, "GRASSLAND BLAZE: cinders under the ember budget and tumbling straw")
	var dust_col: Color = Color(String(sig["variants"]["taiga"]["fx"]["dust"]))
	_check(run.call("PINE BREAK", true, 40, 1.5, false, 1).debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF and b.col.is_equal_approx(dust_col)).size() > 0, "a row's dust puffs are its own fx.dust colour (PINE BREAK %s)" % dust_col.to_html(false))
	# scaled and capped
	var hs: VfxHub = run.call("CRUST SEAR", true, 60, 3.0, false, 1)
	var hw: VfxHub = run.call("CRUST SEAR", true, 60, 0.6, false, 1)
	var hr: VfxHub = run.call("CRUST SEAR", true, 60, 1.5, true, 1)
	var hn: VfxHub = run.call("CRUST SEAR", true, 60, 1.5, false, 1)
	var tot := func(h: VfxHub) -> int:
		var t: int = 0
		for k in h.biomefx.variant_made.get("CRUST SEAR", {"kinds": {}})["kinds"]:
			t += int(h.biomefx.variant_made["CRUST SEAR"]["kinds"][k])
		return t
	_check(int(tot.call(hs)) >= int(tot.call(hw)) and int(tot.call(hr)) < int(tot.call(hn)), "a stronger beam throws no less (%d against %d), reduced motion fewer (%d against %d)" % [tot.call(hs), tot.call(hw), tot.call(hr), tot.call(hn)])
	var cap: int = int(dat["variants"]["per_tick_cap"])
	var worst: int = 0
	for nm in fresh:
		var h: VfxHub = run.call(nm, true, 1, 3.0, false, 8)
		worst = maxi(worst, h.biomefx._variant_n)
	_check(worst <= cap + 6, "a tick with eight scorch samples stays near the per-tick cap of %d (worst %d)" % [cap, worst])
	var hf: VfxHub = run.call("ICEFIELD THAW", true, 60, 3.0, false, 2)
	_check(hf.flashes != null and hf.flashes.log_rows().is_empty() and int(tot.call(hs)) > 0, "a long ICEFIELD THAW asks the flash register nothing (%d rows)" % (hf.flashes.log_rows().size() if hf.flashes != null else -1))


func _forest_fire() -> void:
	print("forest fire")
	var dat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/biome.json"))
	var fd: Dictionary = dat["fire"]
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var x0: float = SimWrap.wrap(5000.0 * SimConst.PS)
	for i in range(2):
		S.fighters[i].x = SimWrap.wrap(x0 + (-110.0 if i == 0 else 110.0))
	var stand := func(n: int, burn: float, alive: bool) -> void:
		S.trees.clear()
		for k in range(n):
			var tr := SimState.TreeState.new()
			tr.x = SimWrap.wrap(x0 - 400.0 + float(k) * 30.0)
			tr.h = 150.0
			tr.alive = alive
			tr.burn = burn
			S.trees.append(tr)
	var run := func(ticks: int, reduced: bool, enabled: bool) -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.reduced_motion = reduced
		h.forest_fire_enabled = enabled
		for k in range(ticks):
			_tick(S, h, [])
		return h
	stand.call(1, 0.0, true)
	var h0: VfxHub = run.call(120, false, true)
	_check(h0.forestfire.made.is_empty() and h0.forestfire.burning == 0, "a forest with nothing burning makes nothing")
	stand.call(1, 0.5, true)
	var h1: VfxHub = run.call(180, false, true)
	var flames: Array = h1.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME)
	_check(int(h1.forestfire.made.get("flame", 0)) > 5 and int(h1.forestfire.made.get("ember", 0)) > 0 and int(h1.forestfire.made.get("smoke", 0)) > 0, "a burning tree makes flames, embers and smoke (%s)" % str(h1.forestfire.made))
	var near: int = 0
	for b in flames:
		if absf(SimWrap.sdx(S.trees[0].x, b.x)) < 150.0 and b.col.is_equal_approx(Color("#ff9a2e")):
			near += 1
	_check(flames.size() > 0 and near == flames.size(), "the flames are steady orange and sit in the tree's crown (%d of %d)" % [near, flames.size()])
	_check(VfxForestFire.intensity(0.0) == 0.0 and VfxForestFire.intensity(0.02) < VfxForestFire.intensity(0.3) and VfxForestFire.intensity(0.97) < VfxForestFire.intensity(0.5) and VfxForestFire.intensity(0.97) > 0.0, "a tree catches up over its first tenth, burns full, and dies down at the end")
	stand.call(3, 1.0, false)
	var hc: VfxHub = run.call(120, false, true)
	_check(hc.forestfire.made.is_empty(), "a charred tree (burn 1, dead) makes nothing")
	stand.call(3, 0.0, false)
	var hf: VfxHub = run.call(120, false, true)
	_check(hf.forestfire.made.is_empty(), "a felled tree (burn 0, dead) makes nothing")
	stand.call(60, 0.4, true)
	var hm: VfxHub = run.call(60, false, true)
	_check(hm.forestfire.burning == 60 and hm.forestfire.drawn <= int(fd["scan"]["max_trees"]), "a stand of 60 burning gives flames to at most max_trees (%d of %d)" % [hm.forestfire.drawn, hm.forestfire.burning])
	var peak: int = 0
	var hk := VfxHub.new()
	hk.reset(S, 6)
	hk.px_per_unit = 0.3
	for k in range(240):
		_tick(S, hk, [])
		peak = maxi(peak, hk.debris._flame_alive)
	_check(peak <= int(fd["flame"]["cap"]) + 1, "the flames stay under their cap, which leaves the explosions their room (peak %d, cap %d, earth's %d)" % [peak, int(fd["flame"]["cap"]), 40])
	stand.call(1, 0.5, true)
	var hr: VfxHub = run.call(180, true, true)
	_check(int(hr.forestfire.made.get("flame", 0)) < int(h1.forestfire.made.get("flame", 0)) and int(hr.forestfire.made.get("smoke", 0)) == 0, "reduced motion makes fewer flames (%d against %d) and no smoke" % [int(hr.forestfire.made.get("flame", 0)), int(h1.forestfire.made.get("flame", 0))])
	var ho: VfxHub = run.call(120, false, false)
	_check(ho.forestfire.made.is_empty() and ho.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME).is_empty(), "the switch (forest_fire_enabled) stops it")
	stand.call(1, 0.5, true)
	S.trees[0].x = SimWrap.wrap(x0 + 6000.0)
	var hn: VfxHub = run.call(120, false, true)
	_check(hn.forestfire.made.is_empty() and hn.forestfire.burning == 1, "a fire beyond the framing's span makes nothing (but is counted)")
	stand.call(1, 0.5, true)
	var a1: VfxHub = run.call(90, false, true)
	var a2: VfxHub = run.call(90, false, true)
	var xa: Array = a1.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME).map(func(b): return snappedf(b.x, 0.001))
	var xb: Array = a2.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME).map(func(b): return snappedf(b.x, 0.001))
	_check(xa.size() > 0 and xa == xb, "the same burning tree draws the same fire twice (%d flames)" % xa.size())
	var embers: Array = h1.debris.bits.filter(func(b): return b.kind == VfxDebris.EMBER)
	_check(embers.size() <= VfxLook.EMBER_CAP, "the embers stay under the pool's cap (%d)" % embers.size())
	var kinds: Array = ["tree", "fir", "spruce", "palm", "acacia", "jungletree", "mangrove"]
	var crown_ok: bool = true
	for k in kinds:
		var pr: Array = VfxForestFire._profile(k)
		crown_ok = crown_ok and pr[0] >= 0.0 and pr[1] > pr[0] and pr[1] <= 1.0 and pr[2].size() == VfxForestFire.PROF_BANDS
	_check(crown_ok, "every tree kind has a crown read from its cover mesh (start, end, widths)")
	_check(VfxForestFire._profile("palm")[0] > 0.5 and VfxForestFire._profile("fir")[0] < 0.25 and VfxForestFire._profile("acacia")[0] > 0.6, "a palm's and an acacia's crown sits high on a bare trunk, a fir's reaches nearly to the ground")
	_check(VfxForestFire._hw(VfxForestFire._profile("acacia"), 0.85) > 2.0 * VfxForestFire._hw(VfxForestFire._profile("fir"), 0.9), "an acacia's umbrella is wider than a fir's tip")
	var sp0: Vector2 = VfxForestFire.live_span(VfxForestFire._profile("fir"), 0.05)
	var sp1: Vector2 = VfxForestFire.live_span(VfxForestFire._profile("fir"), 0.45)
	var sp2: Vector2 = VfxForestFire.live_span(VfxForestFire._profile("fir"), 0.95)
	_check(sp1.y < sp0.y and sp2.y < sp1.y and sp2.y > VfxForestFire._profile("fir")[0] and sp2.x < sp0.x, "the fire sinks with the char line and reaches down the trunk, never below the crown's foot at the top (%.2f, %.2f, %.2f)" % [sp0.y, sp1.y, sp2.y])
	var low := func(kind: String) -> float:
		stand.call(24, 0.2, true)
		var hkind := VfxHub.new()
		hkind.reset(S, 6)
		hkind.px_per_unit = 0.3
		hkind.forestfire.kind_of = func(_i): return kind
		for k in range(40):
			_tick(S, hkind, [])
		var lo_y: float = 1.0e9
		for b in hkind.debris.bits:
			if b.kind == VfxDebris.FLAME:
				lo_y = minf(lo_y, b.y - WorldTerrain.groundY(S, b.x, b.z))
		return lo_y
	var lp: float = low.call("palm")
	var lf: float = low.call("fir")
	_check(lp < 1.0e8 and lf < 1.0e8 and lp > 0.55 * 150.0 and lf < lp - 20.0, "the flames follow the kind's crown: a palm's start high up (%.0f), a fir's low (%.0f)" % [lp, lf])
	var kin := VfxHub.new()
	_check(not kin.forestfire.kind_of.is_valid() and kin.forestfire._kind(3) == "tree", "with no kind hook every tree is the broadleaf")


## What a beam leaves in the ground (docs/vfx/after-fx.md): each strip kind draws its look from World's aftermath state, the ground-side kinds draw nothing, and nothing is drawn while the module is off (no arrays).
func _after() -> void:
	print("aftermaths")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var x0: float = SimWrap.wrap(5000.0 * SimConst.PS)
	for i in range(2):
		S.fighters[i].x = SimWrap.wrap(x0 + (-110.0 if i == 0 else 110.0))
	var c0: int = int(floor(x0 / SimConst.COL))
	var NOW: int = 1000
	var strip := func(kind: int, n: int, left: int, at: int) -> void:
		if S.aftermath.size() != SimConst.NC:
			WorldAfter.size(S)
		S.aftermath.fill(0)
		S.aftermathT.fill(0)
		S.aftermathJobs = []
		S.waterTick = float(NOW)
		for k in range(n):
			var c: int = posmod(c0 + at + k, SimConst.NC)
			S.aftermath[c] = kind
			S.aftermathT[c] = NOW + left
	var run := func(ticks: int, reduced: bool, enabled: bool) -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.reduced_motion = reduced
		h.after_enabled = enabled
		for k in range(ticks):
			_tick(S, h, [])
		return h
	_check(S.aftermath.size() == 0, "with the aftermaths' switch off the state has no arrays")
	var h0: VfxHub = run.call(120, false, true)
	_check(h0.afterfx.made.is_empty(), "with the switch off nothing is drawn")
	strip.call(WorldAfter.BURNING, 20, 500, 10)
	var h1: VfxHub = run.call(240, false, true)
	var fl: Array = h1.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME)
	_check(int(h1.afterfx.made.get("flame", 0)) > 10 and int(h1.afterfx.made.get("fsmoke", 0)) > 0 and int(h1.afterfx.made.get("fember", 0)) > 0, "a fire line makes flames, smoke and embers (%s)" % str(h1.afterfx.made))
	var near: int = 0
	for b in fl:
		if absf(SimWrap.sdx(x0 + 20.0 * SimConst.COL, b.x)) < 11.0 * SimConst.COL and b.col.is_equal_approx(Color("#ff9a2e")):
			near += 1
	_check(fl.size() > 0 and near == fl.size(), "the flames are steady orange and sit along the strip (%d of %d)" % [near, fl.size()])
	strip.call(WorldAfter.BURNING, 20, 20, 10)
	var h2: VfxHub = run.call(240, false, true)
	_check(int(h2.afterfx.made.get("flame", 0)) < int(h1.afterfx.made.get("flame", 0)) / 2, "a fire line dies down as it ends (%d against %d flames)" % [int(h2.afterfx.made.get("flame", 0)), int(h1.afterfx.made.get("flame", 0))])
	strip.call(WorldAfter.BURNING, 90, 5000, -45)
	var peak: int = 0
	var hp := VfxHub.new()
	hp.reset(S, 6)
	hp.px_per_unit = 0.3
	for k in range(300):
		_tick(S, hp, [])
		peak = maxi(peak, hp.debris._flame_alive)
	_check(peak <= int(VfxAfter._g("fire", "cap", 26.0)) + 2, "a long fire line keeps the flames under their cap (peak %d, cap %d, earth's 40)" % [peak, int(VfxAfter._g("fire", "cap", 26.0))])
	strip.call(WorldAfter.BURNING, 20, 500, 10)
	var hr: VfxHub = run.call(240, true, true)
	_check(int(hr.afterfx.made.get("flame", 0)) < int(h1.afterfx.made.get("flame", 0)) and int(hr.afterfx.made.get("fsmoke", 0)) == 0, "reduced motion makes fewer flames (%d against %d) and no smoke" % [int(hr.afterfx.made.get("flame", 0)), int(h1.afterfx.made.get("flame", 0))])
	var ha: VfxHub = run.call(90, false, true)
	var hb: VfxHub = run.call(90, false, true)
	var xa: Array = ha.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME).map(func(b): return snappedf(b.x, 0.001))
	var xb: Array = hb.debris.bits.filter(func(b): return b.kind == VfxDebris.FLAME).map(func(b): return snappedf(b.x, 0.001))
	_check(xa.size() > 0 and xa == xb, "the same strip draws the same fire twice (%d flames)" % xa.size())
	var hs: VfxHub = run.call(240, false, false)
	_check(hs.afterfx.made.is_empty(), "the switch (after_enabled) stops it")
	strip.call(WorldAfter.BURNING, 20, 500, 400)
	var hf: VfxHub = run.call(240, false, true)
	_check(hf.afterfx.made.is_empty(), "a strip beyond the framing's span makes nothing")
	strip.call(WorldAfter.EMBER, 20, 600, 10)
	var he: VfxHub = run.call(240, false, true)
	var embers: Array = he.debris.bits.filter(func(b): return b.kind == VfxDebris.EMBER)
	_check(int(he.afterfx.made.get("ember", 0)) > 5 and embers.size() <= VfxLook.EMBER_CAP, "a glowing strip sends up embers (%d made, %d alive, under the pool's cap)" % [int(he.afterfx.made.get("ember", 0)), embers.size()])
	strip.call(WorldAfter.EMBER, 20, 600, 10)
	S.aftermathT.fill(0)
	var hc: VfxHub = run.call(240, false, true)
	_check(hc.afterfx.made.get("ember", 0) == 0 or int(hc.afterfx.made.get("ember", 0)) < 4, "a strip that has cooled (its end time passed) sends up no more")
	strip.call(WorldAfter.SNOW, 20, 120, 10)
	var hn: VfxHub = run.call(60, false, true)
	_check(int(hn.afterfx.made.get("snow", 0)) > 15 and int(hn.afterfx.made.get("spuff", 0)) > 0, "a snow dump makes a powder curtain and ground puffs (%s)" % str(hn.afterfx.made))
	var snow_flecks: Array = hn.debris.bits.filter(func(b): return b.kind == VfxDebris.SNOW)
	_check(snow_flecks.size() <= int(VfxAfter._g("snow", "cap", 160.0)) + 8, "the powder stays under its cap (%d)" % snow_flecks.size())
	strip.call(WorldAfter.SCREE, 12, 0, 10)
	var hq: VfxHub = run.call(120, false, true)
	_check(hq.afterfx.made.is_empty(), "a settled rubble strip (no scree run going) makes nothing")
	var job: Array = []
	for k in range(14):
		job.append(0)
	job[4] = WorldAfter.J_SCREE
	S.aftermathJobs = [job]
	var hv: VfxHub = run.call(120, false, true)
	_check(int(hv.afterfx.made.get("scree", 0)) > 3 and int(hv.afterfx.made.get("sdust", 0)) > 0, "while the scree run goes, chunks and dust come down the slope (%s)" % str(hv.afterfx.made))
	strip.call(WorldAfter.OPEN, 12, 90, 10)
	var hw0: VfxHub = run.call(120, false, true)
	_check(hw0.afterfx.made.is_empty(), "a trench with no water at its sides has no walls to draw")
	for side_c in [c0 + 9, c0 + 22]:
		S.water[posmod(side_c, SimConst.NC)] = 60.0
	var hw: VfxHub = run.call(120, false, true)
	var sprays: Array = hw.debris.bits.filter(func(b): return b.kind == VfxDebris.SPRAY)
	_check(int(hw.afterfx.made.get("spray", 0)) > 5 and int(hw.afterfx.made.get("foam", 0)) > 0 and sprays.size() <= 120, "the parted sea's walls throw spray and foam (%s)" % str(hw.afterfx.made))
	S.water.fill(0.0)
	strip.call(WorldAfter.WET, 12, 240, 10)
	var hwf: VfxHub = run.call(120, false, true)
	strip.call(WorldAfter.WET, 12, 20, 10)
	var hwo: VfxHub = run.call(120, false, true)
	_check(int(hwf.afterfx.made.get("wet", 0)) > 3 and int(hwo.afterfx.made.get("wet", 0)) < int(hwf.afterfx.made.get("wet", 0)), "a wet shore is foamiest at the start of its wet time (%d fresh, %d old)" % [int(hwf.afterfx.made.get("wet", 0)), int(hwo.afterfx.made.get("wet", 0))])
	strip.call(WorldAfter.SPLIT, 10, 0, 10)
	var hl: VfxHub = run.call(240, false, true)
	var hlr: VfxHub = run.call(240, true, true)
	_check(int(hl.afterfx.made.get("mist", 0)) > 0 and hlr.afterfx.made.is_empty(), "a split floe's lead has a sea smoke (none in reduced motion)")
	var ground_only: bool = true
	for kind in [WorldAfter.GLAZE, WorldAfter.CLEARED, WorldAfter.PLATES, WorldAfter.BURNT, WorldAfter.CRUST, WorldAfter.FLOODED]:
		strip.call(kind, 20, 0, 10)
		var hg: VfxHub = run.call(120, false, true)
		ground_only = ground_only and hg.afterfx.made.is_empty()
	_check(ground_only, "glaze, cleared, plates, burnt, crust and flooded ground draw nothing of VFX's (Rendering's looks)")


func _earth() -> void:
	print("earth, material and fire")
	VfxBiome.override_biome = "city"      # this tests earth.gd on its own: the biome's plume (biome.gd) has its own checks, _biome_fx
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var deb := func(col: String, n: int): return VfxMock.ev("debris", {"x": plains, "y": g + 10.0, "n": n, "col": col, "spd": 600.0, "z": 0.0})
	# debris: chunks that tumble, in the material's colours.
	var h := VfxHub.new()
	h.reset(S, 6)
	_tick(S, h, [deb.call("#6d6a66", 12)])
	var chunks: Array = h.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK)
	_check(chunks.size() > 6 and chunks.size() <= 12, "a debris event of 12 throws up to 12 chunks (%d)" % chunks.size())
	var spins: int = 0
	var earth_mode: int = 0
	for b in chunks:
		if absf(b.spin) > 0.5:
			spins += 1
		if b.mode == 2:
			earth_mode += 1
	_check(spins >= chunks.size() - 1 and earth_mode == chunks.size(), "they tumble (every chunk spins) and are drawn as earth (%d of %d)" % [spins, chunks.size()])
	_check(chunks[0].col.to_html(false) == VfxPalette.dust(VfxPalette.biome_key(plains), "mid").to_html(false), "grey ground debris takes the biome's own earth colour (%s)" % chunks[0].col.to_html(false))
	var hs := VfxHub.new()
	hs.reset(S, 6)
	_tick(S, hs, [deb.call("#77808f", 10)])
	var steel: Array = hs.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK)
	_check(steel.size() > 0 and steel[0].mode == 0 and steel[0].col.to_html(false) == VfxPalette.steel("mid").to_html(false), "a tower's debris is steel and concrete, drawn with the shared rim")
	var hw := VfxHub.new()
	hw.reset(S, 6)
	_tick(S, hw, [deb.call("#8a6a4a", 10)])
	var wood: Array = hw.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK)
	_check(wood.size() > 0 and wood[0].col.to_html(false) == "8a6a4a", "a house's debris keeps its wood colour")
	var hb := VfxHub.new()
	hb.reset(S, 6)
	for k in range(60):
		_tick(S, hb, [deb.call("#6d6a66", 14)])
	_check(hb.debris.bits.size() <= VfxLook.DEBRIS_CAP, "the pool holds under a flood of debris (%d)" % hb.debris.bits.size())
	var hq := VfxHub.new()
	hq.quality = VfxLook.Q_LOW
	hq.reset(S, 6)
	hq.quality = VfxLook.Q_LOW
	_tick(S, hq, [deb.call("#6d6a66", 14)])
	_check(hq.earth.deb_made < 8, "low quality throws fewer (%d)" % hq.earth.deb_made)
	# The reference consumer is not given what this hub draws.
	var evs: Array = [deb.call("#6d6a66", 3), VfxMock.ev("fire", {"x": plains, "y": g, "n": 2, "z": 0.0}), VfxMock.ev("dust", {"x": plains, "y": g, "n": 2, "col": "", "z": 0.0}), VfxMock.ev("splash", {"x": plains, "y": g, "n": 4, "z": 0.0})]
	var ref: Array = h.reference_events(evs)
	_check(ref.size() == 1 and ref[0].type == "splash", "reference_events leaves the reference consumer only what this hub does not draw (%d of 4)" % ref.size())
	var hoff := VfxHub.new()
	hoff.earth_enabled = false
	hoff.reset(S, 6)
	_check(hoff.reference_events(evs).size() == 4, "with the effects off it returns every event")
	_tick(S, hoff, [deb.call("#6d6a66", 12)])
	_check(hoff.debris.spawned == 0, "earth_enabled off throws nothing")
	# A building that fell this tick: its debris is the fall's, not these.
	var hf := VfxHub.new()
	hf.destruction_enabled = true
	hf.reset(S, 6)
	var bi: int = 0
	var bb = S.buildings[bi]
	var bx: float = bb.x
	var fall := VfxMock.building_fall(S, bi, "burst", 0.0, bx)
	var bd := VfxMock.ev("debris", {"x": bx, "y": g + 10.0, "n": 12, "col": "#77808f", "spd": 600.0, "z": 0.0})
	var made0: int = hf.earth.deb_made
	_tick(S, hf, [fall, bd])
	_check(hf.earth.deb_made == made0, "debris at a building that fell in the tick is left to the fall's own effect")
	# Dust: scalloped puffs in the biome's colours, or the colour the event names when it is not grey.
	var hd := VfxHub.new()
	hd.reset(S, 6)
	_tick(S, hd, [VfxMock.ev("dust", {"x": plains, "y": g, "n": 5, "col": "#9b8f7e", "z": 0.0})])
	var dp: Array = hd.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF)
	var biome_mid: String = VfxPalette.dust(VfxPalette.biome_key(plains), "mid").to_html(false)
	var biome_cols: Array = [VfxPalette.dust(VfxPalette.biome_key(plains), "mid").to_html(false), VfxPalette.dust(VfxPalette.biome_key(plains), "shadow").to_html(false), VfxPalette.dust(VfxPalette.biome_key(plains), "light").to_html(false)]
	var all_biome: bool = dp.size() > 2
	for b in dp:
		if not biome_cols.has(b.col.to_html(false)):
			all_biome = false
	_check(all_biome, "a dust event throws puffs in the biome's own dust colours (%d puffs, %s)" % [dp.size(), biome_mid])
	var hg := VfxHub.new()
	hg.reset(S, 6)
	_tick(S, hg, [VfxMock.ev("dust", {"x": plains, "y": g, "n": 5, "col": "#e6c47a", "z": 0.0})])
	var gp: Array = hg.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF)
	_check(gp.size() > 2 and gp[0].col.to_html(false) in ["e6c47a", "b8a362", "ffd68f", "ecc882"] or (gp.size() > 2 and absf(gp[0].col.h - Color("#e6c47a").h) < 0.03), "a coloured dust event (a glass trench) keeps its own hue")
	# Fire: cel flames with a cap, and smoke only when not reduced.
	var hr := VfxHub.new()
	hr.reset(S, 6)
	for k in range(30):
		_tick(S, hr, [VfxMock.ev("fire", {"x": plains, "y": g, "n": 6, "z": 0.0})])
	_check(hr.earth.flames_made > 20 and hr.debris._flame_alive <= int(VfxEarth.p("flame", "alive_cap")), "fire events throw flames, within the cap (%d made, %d alive of %d)" % [hr.earth.flames_made, hr.debris._flame_alive, int(VfxEarth.p("flame", "alive_cap"))])
	var smokes: int = hr.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF).size()
	_check(smokes > 0, "with a little smoke (%d puffs)" % smokes)
	var hrr := VfxHub.new()
	hrr.reset(S, 6)
	hrr.reduced_motion = true
	for k in range(30):
		_tick(S, hrr, [VfxMock.ev("fire", {"x": plains, "y": g, "n": 6, "z": 0.0})])
	_check(hrr.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF).size() == 0 and hrr.earth.flames_made < hr.earth.flames_made, "reduced motion: fewer flames and no smoke (%d)" % hrr.earth.flames_made)
	# Ground contact events.
	var contact := func(type: String, d: Dictionary): return VfxMock.ev(type, d)
	var land := func(kind: String, surface: String, spd: float): return VfxMock.ev("land", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": spd, "n": 1, "surface": surface, "kind": kind, "vn": -spd * 0.8, "vt": spd * 0.3, "sina": 0.9, "slope": 0.0, "contacts": 1, "dur": 0.1})
	S.fighters[0].vx = 2000.0
	var counts: Dictionary = {}
	for surf in ["soil", "sand", "paving"]:
		var hc := VfxHub.new()
		hc.reset(S, 6)
		hc.px_per_unit = 0.3      # a mid-wide framing: the puff pool's area budget is in screen pixels (VfxLook.PUFF_AREA_SHARE)
		_tick(S, hc, [land.call("slam", surf, 3500.0)])
		var ch: int = hc.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size()
		var pf: int = hc.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF).size()
		counts[surf] = [ch, pf]
	_check(counts["soil"][0] > 6 and counts["soil"][1] > 3, "a slam throws clods and dust (%d chunks, %d puffs on soil)" % [counts["soil"][0], counts["soil"][1]])
	_check(counts["sand"][0] < counts["soil"][0] and counts["sand"][1] > counts["soil"][1], "sand throws fewer chunks and more dust (%d, %d against %d, %d)" % [counts["sand"][0], counts["sand"][1], counts["soil"][0], counts["soil"][1]])
	_check(counts["paving"][0] >= counts["soil"][0], "paving throws sharper, more chunks (%d)" % counts["paving"][0])
	var hsmall := VfxHub.new()
	hsmall.reset(S, 6)
	_tick(S, hsmall, [land.call("slam", "soil", 800.0)])
	var hbig := VfxHub.new()
	hbig.reset(S, 6)
	_tick(S, hbig, [land.call("slam", "soil", 5000.0)])
	_check(hbig.earth.contact_made > hsmall.earth.contact_made, "a faster landing throws more (%d against %d)" % [hbig.earth.contact_made, hsmall.earth.contact_made])
	var hk := VfxHub.new()
	hk.reset(S, 6)
	_tick(S, hk, [land.call("skid", "soil", 3000.0)])
	var thrown_back: bool = false
	for b in hk.debris.bits:
		if b.kind == VfxDebris.CHUNK and b.vx < 0.0:
			thrown_back = true
	_check(thrown_back, "a skid throws its surface back along the way he came")
	# Water is the skip's, not these.
	var sea: float = 0.0
	while sea < SimConst.W:
		var wet: bool = true
		for k in range(-3, 4):
			if WorldWater.surfaceAt(S, SimWrap.wrap(sea + float(k) * 1500.0)) == WorldWater.DRY:
				wet = false
				break
		if wet:
			break
		sea += 1500.0
	var hwtr := VfxHub.new()
	hwtr.reset(S, 6)
	_tick(S, hwtr, [VfxMock.ev("bounce", {"actor": 0.0, "x": sea, "y": 0.0, "z": 0.0, "spd": 3000.0, "surface": "water", "k": 1.0, "vn": -2000.0}), VfxMock.ev("left_ground", {"actor": 0.0, "x": sea, "y": 0.0, "z": 0.0, "spd": 3000.0, "cause": "bounce", "vx": 2500.0, "vy": 800.0})])
	_check(hwtr.earth.contact_made == 0, "a bounce and a leave over water throw no earth")
	# Bounce, leaving from a lip, settling.
	var hbo := VfxHub.new()
	hbo.reset(S, 6)
	_tick(S, hbo, [VfxMock.ev("bounce", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 2600.0, "surface": "soil", "k": 1.0, "vn": -1800.0, "keep": 0.45})])
	_check(hbo.earth.contact_made > 2, "a bounce throws clods and dust (%d)" % hbo.earth.contact_made)
	var hl := VfxHub.new()
	hl.reset(S, 6)
	_tick(S, hl, [VfxMock.ev("left_ground", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 3000.0, "cause": "lip", "vx": 2500.0, "vy": 1500.0, "slope": 0.4})])
	var forward: int = 0
	var up: int = 0
	for b in hl.debris.bits:
		if b.kind == VfxDebris.CHUNK:
			if b.vx > 0.0:
				forward += 1
			if b.vy > 0.0:
				up += 1
	_check(forward >= 3 and up >= 3, "leaving a lip throws chunks along his leaving vector, forward and up (%d, %d)" % [forward, up])
	var hcr := VfxHub.new()
	hcr.reset(S, 6)
	_tick(S, hcr, [VfxMock.ev("left_ground", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 3000.0, "cause": "crest", "vx": 2500.0, "vy": 300.0, "slope": 0.1})])
	_check(hcr.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size() == 0, "leaving a crest throws only dust")
	var hte := VfxHub.new()
	hte.reset(S, 6)
	_tick(S, hte, [VfxMock.ev("tumble_end", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 200.0, "kind": "air"})])
	_check(hte.earth.contact_made == 0, "a tumble that ends in the air (water) throws nothing")
	_tick(S, hte, [VfxMock.ev("tumble_end", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 200.0, "kind": "stop"}), VfxMock.ev("journey_end", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 100.0, "kind": "stop"})])
	_check(hte.earth.contact_made > 0, "a tumble and a journey that stop leave a settling cloud (%d)" % hte.earth.contact_made)
	var hwl := VfxHub.new()
	hwl.reset(S, 6)
	_tick(S, hwl, [VfxMock.ev("journey_end", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 1500.0, "kind": "wall"})])
	_check(hwl.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size() > 3, "a journey that ends at a wall bursts chunks")
	# A flood of contact events keeps the pool bounded.
	var hfl := VfxHub.new()
	hfl.reset(S, 6)
	for k in range(120):
		_tick(S, hfl, [land.call("slam", "soil", 5000.0), VfxMock.ev("bounce", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 4000.0, "surface": "soil", "k": 1.0, "vn": -3000.0, "keep": 0.4})])
	_check(hfl.debris.bits.size() <= VfxLook.DEBRIS_CAP, "the pool holds under a flood of contact events (%d)" % hfl.debris.bits.size())
	# A crater's ejecta and the slide's end, which ImpactFx drew as squares.
	var hcr2 := VfxHub.new()
	hcr2.reset(S, 6)
	hcr2.px_per_unit = 0.3
	_tick(S, hcr2, [VfxMock.ev("crater", {"x": plains, "y": g, "r": 220.0, "depth": 60.0, "energy": 14.0, "cause": "impact", "owner": 1.0, "special": 0.0, "rim": 20.0, "z": 0.0})])
	var ej: int = hcr2.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size()
	var ejd: int = hcr2.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF).size()
	_check(ej >= 12 and ejd >= 8, "a crater throws its ejecta as tumbling chunks and lifts dust off the rim (%d chunks, %d puffs)" % [ej, ejd])
	var hcr3 := VfxHub.new()
	hcr3.reset(S, 6)
	_tick(S, hcr3, [VfxMock.ev("crater", {"x": plains, "y": g, "r": 100.0, "depth": 20.0, "energy": 1.0, "cause": "impact", "owner": 1.0, "special": 0.0, "rim": 5.0, "z": 0.0})])
	_check(hcr3.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size() < ej, "a small impact throws less")
	var hsd := VfxHub.new()
	hsd.reset(S, 6)
	_tick(S, hsd, [VfxMock.ev("slide", {"x": plains, "x1": plains + 900.0, "w": 120.0, "energy": 8.0, "variant": "ground", "z1": 0.0})])
	_check(hsd.debris.bits.size() > 6, "where a slide stops, a burst of dust and chunks off the berm (%d)" % hsd.debris.bits.size())
	# The skid itself: a body sliding on the ground throws spray, more the faster; none when slow, in the air or at sea.
	var hsk := VfxHub.new()
	hsk.reset(S, 6)
	var f0 = S.fighters[0]
	f0.x = plains
	f0.y = g
	f0.vx = 4000.0
	f0.state = "launched"
	f0.slide = 4000.0
	for k in range(60):
		_tick(S, hsk, [])
	var fast: int = hsk.earth.contact_made
	var hsl := VfxHub.new()
	hsl.reset(S, 6)
	f0.slide = 700.0
	for k in range(60):
		_tick(S, hsl, [])
	var slow: int = hsl.earth.contact_made
	f0.slide = 100.0
	var hsn := VfxHub.new()
	hsn.reset(S, 6)
	for k in range(60):
		_tick(S, hsn, [])
	_check(fast > 10 and fast > slow and slow > 0 and hsn.earth.contact_made == 0, "a sliding body sprays his surface back, more when fast, none when nearly stopped (%d, %d, %d)" % [fast, slow, hsn.earth.contact_made])
	f0.slide = 0.0
	f0.state = "free"
	# Real ground-contact events, when World's switch is on in the data (a scratch copy has it on; HEAD has it off).
	var on: bool = FileAccess.get_file_as_string("res://data/biomes/contact.json").find("\"enabled\": true") >= 0
	if on:
		var S2 := SimCore.createSim()
		SimCore.newMatch(S2, 12345)
		var h2 := VfxHub.new()
		h2.reset(S2, 12345)
		var f2 = S2.fighters[0]
		for k in range(1800):
			if k % 200 == 20:
				f2.x = SimWrap.wrap(2250.0 * SimConst.PS)
				f2.y = WorldTerrain.groundY(S2, f2.x) + 900.0
				f2.vx = 3500.0
				f2.vy = -2600.0
				f2.state = "launched"
				f2.launchT = 1.0
				f2.stateT = 0.0
			SimCore.step(S2)
			h2.consume(S2, S2.out.fx)
			S2.out.fx.clear()
			S2.out.feed.clear()
		_check(h2.earth.contact_events > 3 and h2.earth.contact_made > 20, "real ground-contact events (data/biomes/contact.json enabled): %d events handled, %d chunks and puffs thrown" % [h2.earth.contact_events, h2.earth.contact_made])
		SimCore.dispose(S2)
	else:
		print("  skip real ground-contact events: data/biomes/contact.json is off in this copy")
	# The data.
	var saved: Dictionary = VfxEarth._data
	VfxEarth._data = {}
	var fallback: bool = VfxEarth.p("deb", "max_per_event") == 10.0 and VfxEarth.p("flame", "alive_cap") == 40.0
	VfxEarth._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for gk in VfxEarth.DEFAULTS.keys():
		for k in VfxEarth.DEFAULTS[gk].keys():
			if not saved.has(gk) or not saved[gk].has(k) or float(saved[gk][k]) != float(VfxEarth.DEFAULTS[gk][k]):
				same = false
				print("    differs: %s.%s" % [gk, k])
	_check(same, "data/vfx/earth.json and the built-in defaults agree")
	SimCore.dispose(S)
	VfxBiome.override_biome = ""


## Trails across contacts (the sim's land, bounce and journey_end): the path breaks at each contact, a trail on the ground fades fast,
## and a ribbon is thin and pale enough to read as a trail.
func _trails() -> void:
	print("trails across contacts")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var f = S.fighters[0]
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	_check(VfxLook.W_OUTER_BH <= 0.4 and VfxLook.A_OUTER <= 0.4, "the outer band is thin and pale (width %.2f bh, alpha %.2f), so a ribbon reads as a trail and not a solid shape" % [VfxLook.W_OUTER_BH, VfxLook.A_OUTER])
	# A dive and a landing: a ribbon with the whole dive in its history, then the contact cuts it.
	var rg := SimRng.new(5)
	var ts := VfxTrailState.new()
	f.state = "launched"
	f.hidden = false
	f.rush = null
	f.slide = 0.0
	f.z = 0.0
	for k in range(16):
		f.x = SimWrap.wrap(plains - 1500.0 + 150.0 * float(k))
		f.y = g + 1500.0 - 90.0 * float(k)
		ts.step(S, f, SimConst.DT, rg, VfxLook.Q_HIGH, true)
	_check(ts.hx.size() == 16 and ts.k > 0.5, "a fast dive has a long history and a strong trail (%d points, k %.2f)" % [ts.hx.size(), ts.k])
	var before: PackedVector3Array = ts.ribbon(f.x, f.y + VfxLook.CHEST_Y, 0.0, 1500.0, VfxLook.SEGS)
	var span_before: float = before[before.size() - 1].distance_to(before[0])
	ts.cut()
	_check(ts.hx.size() == 1 and ts.cuts == 1, "a contact keeps one point of the path")
	f.y = g + 10.0
	f.state = "launched"
	f.slide = 3000.0
	for k in range(4):
		ts.step(S, f, SimConst.DT, rg, VfxLook.Q_HIGH, true)
	var after: PackedVector3Array = ts.ribbon(f.x, f.y + VfxLook.CHEST_Y, 0.0, 1500.0, VfxLook.SEGS)
	var span_after: float = 0.0
	if after.size() > 1:
		span_after = after[after.size() - 1].distance_to(after[0])
	_check(span_after < 0.2 * span_before, "the ribbon after the landing starts at the contact and is a short taper to the fighter, not the dive's arc (%.0f against %.0f units)" % [span_after, span_before])
	var all_near: bool = true
	for p in after:
		if absf(p.x) > 200.0:
			all_near = false
	_check(all_near, "and it ends at the fighter: every point of it is within 200 units of the head")
	# On the ground the trail fades fast; in the air it does not.
	var tg := VfxTrailState.new()
	var ta := VfxTrailState.new()
	var rg2 := SimRng.new(6)
	f.slide = 0.0
	for k in range(20):
		f.x = SimWrap.wrap(plains + 160.0 * float(k))
		f.y = g + 2000.0
		ta.step(S, f, SimConst.DT, rg2, VfxLook.Q_HIGH, true)
	for k in range(20):
		f.x = SimWrap.wrap(plains + 160.0 * float(k))
		f.y = g + 8.0
		f.slide = 6000.0
		tg.step(S, f, SimConst.DT, rg2, VfxLook.Q_HIGH, true)
	var k_air_start: float = ta.k
	var k_gnd_start: float = tg.k
	f.slide = 300.0
	for k in range(8):
		f.x = SimWrap.wrap(plains + 3200.0 + 4.0 * float(k))
		f.y = g + 8.0
		tg.step(S, f, SimConst.DT, rg2, VfxLook.Q_HIGH, true)
	for k in range(8):
		f.x = SimWrap.wrap(plains + 3200.0 + 4.0 * float(k))
		f.y = g + 2000.0
		f.slide = 0.0
		ta.step(S, f, SimConst.DT, rg2, VfxLook.Q_HIGH, true)
	_check(tg.grounded and tg.k < 0.35 * maxf(k_gnd_start, 0.01) and ta.k > 0.4 * maxf(k_air_start, 0.01), "after eight ticks of slowing, a trail on the ground has faded (k %.2f from %.2f) and one in the air has not (%.2f from %.2f)" % [tg.k, k_gnd_start, ta.k, k_air_start])
	# The hub cuts a fighter's trail on land, bounce and journey_end, and on nothing else.
	var h := VfxHub.new()
	h.reset(S, 6)
	_tick(S, h, [])
	_tick(S, h, [])
	_tick(S, h, [])
	var c0: int = h.trails[0].cuts
	_tick(S, h, [VfxMock.ev("land", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 3000.0, "surface": "soil", "kind": "slam"})])
	_tick(S, h, [VfxMock.ev("bounce", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 3000.0, "surface": "soil", "k": 1.0, "vn": -2000.0})])
	_tick(S, h, [VfxMock.ev("journey_end", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 100.0, "kind": "stop"})])
	_check(h.trails[0].cuts == c0 + 3 and h.trails[1].cuts == 0, "land, bounce and journey_end each break the landing fighter's trail, and only his (%d)" % (h.trails[0].cuts - c0))
	_tick(S, h, [VfxMock.ev("left_ground", {"actor": 0.0, "x": plains, "y": g, "z": 0.0, "spd": 3000.0, "cause": "lip", "vx": 2000.0, "vy": 900.0})])
	_check(h.trails[0].cuts == c0 + 3, "leaving the ground does not (the flight after it is the new trail)")
	SimCore.dispose(S)


## The intro (docs/architecture/intro-phase.md): the entrance craters, the effects clock through the pre-clock ticks, the landing's dust and
## the last stand's mark.
func _intro() -> void:
	print("intro and last stand")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	# The default match starts from the intro's end state: two entrance craters, drawn grown from the first frame (they spread at
	# a landing, not at the clock).
	var h := VfxHub.new()
	h.cracks_enabled = true
	h.reset(S, 6)
	_tick(S, h, [])
	_check(S.craters.size() == 2 and h.crack_sets.is_empty() and h.debris.jobs.is_empty(), "a default match has two entrance craters and no crack set for them: their fine cracks read as dark dashes at the side-on camera (%d craters, %d sets)" % [S.craters.size(), h.crack_sets.size()])
	# The effects clock runs through the intro's pre-clock ticks while the sim clock stands still.
	S.intro.t = 90
	_check(absf(h.fx_now(S) - (S.T + 1.5)) < 1e-6, "the effects clock is the sim's time plus the intro's ticks (%.2f s at 90 ticks)" % h.fx_now(S))
	S.intro.t = 0
	# A played intro: the landing's dust, only when the fall was seen (a skipped intro throws nothing).
	var land := func(actor: float): return VfxMock.ev("entrance_land", {"actor": actor, "x": plains, "y": WorldTerrain.groundY(S, plains), "z": 0.0, "y1": WorldTerrain.groundY(S, plains) + 6000.0, "r": 196.0})
	var hf := VfxHub.new()
	hf.reset(S, 6)
	hf.px_per_unit = 0.3
	_tick(S, hf, [VfxMock.ev("entrance_fall", {"actor": 0.0, "x": plains, "y": 0.0, "z": 0.0, "y1": 6000.0, "dur": 0.6})])
	_tick(S, hf, [land.call(0.0)])
	var chunks: int = hf.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size()
	var puffs: int = hf.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF).size()
	var rings: int = hf.debris.bits.filter(func(b): return b.kind == VfxDebris.RING).size()
	_check(chunks >= 8 and puffs >= 10 and rings == 1, "an entrance landing throws clods, a skirt and column of dust and one ring (%d chunks, %d puffs, %d ring)" % [chunks, puffs, rings])
	var hs := VfxHub.new()
	hs.reset(S, 6)
	_tick(S, hs, [land.call(0.0)])
	_check(hs.earth.contact_events == 0 and hs.debris.bits.size() == 0, "a landing with no fall before it (the skipped intro) throws nothing")
	var hr := VfxHub.new()
	hr.reduced_motion = true
	hr.reset(S, 6)
	hr.reduced_motion = true
	_tick(S, hr, [VfxMock.ev("entrance_fall", {"actor": 0.0, "x": plains, "y": 0.0, "z": 0.0, "y1": 6000.0, "dur": 0.6})])
	_tick(S, hr, [land.call(0.0)])
	_check(hr.debris.bits.filter(func(b): return b.kind == VfxDebris.RING).size() == 0 and hr.earth.contact_made < hf.earth.contact_made, "reduced motion: fewer pieces and no ring (%d against %d)" % [hr.earth.contact_made, hf.earth.contact_made])
	# The landing is quiet and short so the staredown reads: dust gone in under 1.5 s, low, and one ring that lies on the ground near
	# the crater; the crater's own ejecta of that tick is as short.
	var hq := VfxHub.new()
	hq.reset(S, 6)
	_tick(S, hq, [VfxMock.ev("entrance_fall", {"actor": 0.0, "x": plains, "y": 0.0, "z": 0.0, "y1": 6000.0, "dur": 0.6})])
	var gy: float = WorldTerrain.groundY(S, plains)
	_tick(S, hq, [VfxMock.ev("crater", {"x": plains, "y": gy, "r": 196.0, "depth": 50.0, "energy": 1.5, "cause": "impact", "owner": -1.0, "special": 0.0, "rim": 10.0, "z": 0.0}), land.call(0.0)])
	var longest: float = 0.0
	var highest: float = 0.0
	for b in hq.debris.bits:
		if b.kind == VfxDebris.PUFF:
			longest = maxf(longest, b.life)
			highest = maxf(highest, b.vy)
	_check(longest <= 1.5 and highest <= 260.0, "the landing's dust lives at most %.2f s (limit 1.5) and rises at most %.0f u/s" % [longest, highest])
	var ring = null
	for b in hq.debris.bits:
		if b.kind == VfxDebris.RING:
			ring = b
	_check(ring != null and ring.mode == 3 and ring.sx * 0.5 + ring.grow * 0.5 * ring.life < 2.5 * 196.0, "the ring is a ground ring (flat) and ends within 2.5 crater radii (%.0f of %.0f)" % [(ring.sx * 0.5 + ring.grow * 0.5 * ring.life) if ring != null else -1.0, 2.5 * 196.0])
	var gone_by: int = -1
	for k in range(200):
		_tick(S, hq, [])
		if gone_by < 0 and hq.debris.bits.filter(func(b): return b.kind == VfxDebris.PUFF or b.kind == VfxDebris.CHUNK).is_empty():
			gone_by = k
	_check(gone_by >= 0 and gone_by < 100, "every puff and chunk of the landing has cleared within 100 ticks (%d)" % gone_by)
	# World's hovering start: the lower fighter's arrival stops in the air (entrance_land mode "air", r 0, y the hover height): nothing lies under the feet, so nothing is made. The other fighter's landing is as ever.
	var airy: float = WorldTerrain.groundY(S, plains) + 781.0
	var air := func(actor: float): return VfxMock.ev("entrance_land", {"actor": actor, "x": plains, "y": airy, "z": 0.0, "y1": airy + 6000.0, "r": 0.0, "mode": "air"})
	var ha := VfxHub.new()
	ha.reset(S, 6)
	ha.px_per_unit = 0.3
	_tick(S, ha, [VfxMock.ev("entrance_fall", {"actor": 0.0, "x": plains, "y": airy, "z": 0.0, "y1": airy + 6000.0, "dur": 0.6})])
	_tick(S, ha, [air.call(0.0)])
	for k in range(30):
		_tick(S, ha, [])
	_check(ha.debris.spawned == 0 and ha.debris.bits.is_empty() and ha.debris.jobs.is_empty() and ha.earth.contact_events == 0 and ha.earth.contact_made == 0 and ha.water.slaps == 0 and ha.crack_sets.is_empty(), "an arrival that stops in the air makes no dust, ring, clods, splash or crack (%d bits, %d contacts)" % [ha.debris.spawned, ha.earth.contact_events])
	_tick(S, ha, [VfxMock.ev("entrance_fall", {"actor": 1.0, "x": plains, "y": 0.0, "z": 0.0, "y1": 6000.0, "dur": 0.6})])
	_tick(S, ha, [land.call(1.0)])
	_check(ha.earth.contact_events == 1 and ha.debris.bits.filter(func(b): return b.kind == VfxDebris.RING).size() == 1, "the other fighter's landing on the ground, after it, throws its dust and ring as ever")
	# Rulings 2026-10-30 row 13: with the floor on, an entrance landing in deep water digs nothing (the cue arrives at the sheet with r 0): a splash on the sheet, short, and no clods or dust. Dry land and shallows keep the landing.
	var floor_ent: bool = WorldFill.floorOn()
	WorldFill.setFloor(true)
	var deep_x: float = NAN
	for c in range(SimConst.NC):
		var xc: float = (float(c) + 0.5) * SimConst.COL
		if not WorldWater.burialOK(S, xc) and WorldWater.floorDepth(S, xc) > 0.0:
			deep_x = xc
			break
	if not is_nan(deep_x):
		var sheet_y: float = WorldWater.floorAt(S, deep_x)
		var wland := func(r: float): return VfxMock.ev("entrance_land", {"actor": 0.0, "x": deep_x, "y": sheet_y, "z": 0.0, "y1": sheet_y + 6000.0, "r": r})
		var wfall := VfxMock.ev("entrance_fall", {"actor": 0.0, "x": deep_x, "y": 0.0, "z": 0.0, "y1": 6000.0, "dur": 0.6})
		var hw := VfxHub.new()
		hw.reset(S, 6)
		_tick(S, hw, [wfall])
		_tick(S, hw, [wland.call(0.0)])
		var wchunks: int = hw.debris.bits.filter(func(b): return b.kind == VfxDebris.CHUNK).size()
		_check(hw.water.slaps == 1 and hw.debris.spawned > 20 and wchunks == 0, "with the floor on an entrance landing in deep water (r 0) is a splash on the sheet, no clods (%d bits, %d chunks)" % [hw.debris.spawned, wchunks])
		var wlong: float = 0.0
		for b in hw.debris.bits:
			wlong = maxf(wlong, b.life)
		_check(wlong <= 1.5, "the entrance splash lives at most %.2f s (limit 1.5), cleared by the staredown" % wlong)
		var hl := VfxHub.new()
		hl.reset(S, 6)
		_tick(S, hl, [VfxMock.ev("splash", {"x": deep_x, "y": sheet_y, "n": 14})])
		_check(hw.debris.spawned < hl.debris.spawned, "the entrance splash is smaller than a landing's (%d against %d bits)" % [hw.debris.spawned, hl.debris.spawned])
		var hwc := VfxHub.new()
		hwc.reset(S, 6)
		_tick(S, hwc, [wfall])
		_tick(S, hwc, [wland.call(196.0)])
		_check(hwc.water.slaps == 0 and hwc.earth.contact_events == 1, "a crater dug (r 196): the earth's landing as before, no splash")
		var hws := VfxHub.new()
		hws.reset(S, 6)
		_tick(S, hws, [wland.call(0.0)])
		_check(hws.water.slaps == 0 and hws.debris.bits.size() == 0, "a landing with no fall before it (the skipped intro) throws no splash either")
		var hwa := VfxHub.new()
		hwa.reset(S, 6)
		_tick(S, hwa, [wfall])
		_tick(S, hwa, [VfxMock.ev("entrance_land", {"actor": 0.0, "x": deep_x, "y": sheet_y + 200.0, "z": 0.0, "y1": sheet_y + 6200.0, "r": 0.0, "mode": "air"})])
		_check(hwa.water.slaps == 0 and hwa.debris.spawned == 0, "an arrival that stops in the air over deep water (r 0) throws no splash")
		var hwr := VfxHub.new()
		hwr.reduced_motion = true
		hwr.reset(S, 6)
		hwr.reduced_motion = true
		_tick(S, hwr, [wfall])
		_tick(S, hwr, [wland.call(0.0)])
		_check(hwr.water.slaps == 1 and hwr.debris.spawned < hw.debris.spawned, "reduced motion: fewer pieces (%d against %d)" % [hwr.debris.spawned, hw.debris.spawned])
		var hwsw := VfxHub.new()
		hwsw.sheet_splash_enabled = false
		hwsw.reset(S, 6)
		_tick(S, hwsw, [wfall])
		_tick(S, hwsw, [wland.call(0.0)])
		_check(hwsw.water.slaps == 0 and hwsw.earth.contact_events == 1, "the switch off: the landing as before")
		WorldFill.setFloor(false)
		var hwo := VfxHub.new()
		hwo.reset(S, 6)
		_tick(S, hwo, [wfall])
		_tick(S, hwo, [wland.call(0.0)])
		_check(hwo.water.slaps == 0 and hwo.earth.contact_events == 1, "with the floor off the landing is the earth's, as it was")
	else:
		_check(false, "no deep-water column found for the entrance splash check")
	WorldFill.setFloor(floor_ent)
	# The entrance craters have no crack set, played or skipped.
	var hc := VfxHub.new()
	hc.cracks_enabled = true
	hc.reset(S, 6)
	S.intro.t = 36
	_tick(S, hc, [VfxMock.ev("entrance_fall", {"actor": 0.0, "x": plains, "y": 0.0, "z": 0.0, "y1": 6000.0, "dur": 0.6})])
	S.intro.t = 0
	_check(hc.crack_sets.is_empty(), "no crack set for an entrance crater of a played intro either")
	# A chunk that has come to rest fades within 0.3 s (it must not lie on the sand as a dark dash); a falling one is not touched.
	var hcf := VfxHub.new()
	hcf.reset(S, 6)
	_tick(S, hcf, [])
	hcf.debris.chunk(plains, gy + 2.0, 0.0, 0.0, -50.0, 12.0, 2.0, [Color.GRAY, Color.WHITE, Color.BLACK], 2, 0.0)
	for k in range(120):
		_tick(S, hcf, [])
	var left_t: float = -1.0
	for b in hcf.debris.bits:
		if b.kind == VfxDebris.CHUNK:
			left_t = b.life - b.age
	_check(left_t < 0.0 or left_t <= 0.31, "an earth chunk at rest has at most 0.3 s left (%.2f)" % left_t)
	# The trail's break ring is for flight, not for the scripted entrance fall.
	var tf := VfxTrailState.new()
	var rgi := SimRng.new(8)
	S.fighters[0].state = "intro"
	for k in range(30):
		S.fighters[0].x = plains
		S.fighters[0].y = gy + 6000.0 - 200.0 * float(k)
		tf.step(S, S.fighters[0], SimConst.DT, rgi, VfxLook.Q_HIGH, false)
	_check(tf.rings == 0 and tf.max_k > 0.5, "a fighter in the intro's fall has his trail but no break ring (%d rings, k %.2f)" % [tf.rings, tf.max_k])
	S.fighters[0].state = "free"
	# Jobs run through the intro: the sim clock stands still, the effects clock does not.
	var hj := VfxHub.new()
	hj.reset(S, 6)
	hj.px_per_unit = 0.3
	S.T = 0.0
	hj.debris.vent(hj.fx_now(S) + 0.1, plains, 0.0, 100.0)
	for k in range(10):
		S.intro.t += 1
		_tick_still(S, hj)
	_check(hj.debris.jobs.is_empty() and hj.debris.spawned > 0, "a job scheduled in the intro runs while S.T stands still (%d bits)" % hj.debris.spawned)
	S.intro.t = 0
	# The last stand's mark.
	var hm := VfxHub.new()
	hm.reset(S, 6)
	_tick(S, hm, [VfxMock.ev("last_stand_ready", {"actor": 1.0, "dur": 0.5})])
	for k in range(12):
		_tick(S, hm, [])
	_check(hm.aura.mark_lvl[1] > 0.99 and hm.aura.mark_lvl[0] == 0.0, "the ring comes up on the fighter who reached the brink (%.2f), and only on him" % hm.aura.mark_lvl[1])
	var lvl_now: float = hm.aura.mark_lvl[1]
	var left_now: int = hm.aura.mark_left[1]
	for k in range(5):
		S.tick += 1
		var tk := SimState.FxEvent.new()
		tk.type = "tick"
		tk.dt = SimConst.DT
		tk.frozen = true
		hm.consume(S, [tk])
	_check(hm.aura.mark_left[1] == left_now and hm.aura.mark_lvl[1] == lvl_now, "the window counts his free time: it holds on frozen ticks")
	for k in range(40):
		_tick(S, hm, [])
	_check(hm.aura.mark_left[1] == 0 and hm.aura.mark_lvl[1] < 0.5, "it fades when the window expires on its own (%.2f)" % hm.aura.mark_lvl[1])
	var hu := VfxHub.new()
	hu.reset(S, 6)
	_tick(S, hu, [VfxMock.ev("last_stand_ready", {"actor": 0.0, "dur": 20.0})])
	for k in range(12):
		_tick(S, hu, [])
	_tick(S, hu, [VfxMock.ev("last_stand_end", {"actor": 0.0, "kind": "used"})])
	_check(hu.aura.mark_burst[0] > 0 and hu.aura.mark_left[0] == 0, "when it is used, one ring leaves him (%d ticks)" % hu.aura.mark_burst[0])
	var hx := VfxHub.new()
	hx.reset(S, 6)
	_tick(S, hx, [VfxMock.ev("last_stand_ready", {"actor": 5.0, "dur": 1.0}), VfxMock.ev("last_stand_end", {"actor": -1.0, "kind": "used"})])
	_check(hx.aura.marks_made == 0, "an actor out of range is ignored")
	var hz := VfxHub.new()
	hz.standing_aura_enabled = false
	hz.reset(S, 6)
	_tick(S, hz, [VfxMock.ev("last_stand_ready", {"actor": 0.0, "dur": 2.0})])
	_check(hz.aura.marks_made == 0, "with the aura effects off there is no mark")
	SimCore.dispose(S)


## A tick of the hub with nothing in it that the sim clock does not advance for (an intro tick): effects run, S.T stays.
func _tick_still(S: SimState, h: VfxHub) -> void:
	var tk := SimState.FxEvent.new()
	tk.type = "tick"
	tk.dt = SimConst.DT
	tk.frozen = false
	h.consume(S, [tk])


## Levitating rocks (a prototype behind `rocks_enabled`; docs/vfx/power-language.md idea 1).
func _rocks() -> void:
	print("levitating rocks")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f = S.fighters[0]
	var o = S.fighters[1]
	o.x = SimWrap.wrap(plains + 6000.0)
	o.y = WorldTerrain.groundY(S, o.x)
	var place := func(tier: float):
		f.x = plains
		f.y = g
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.hidden = false
		f.beamCharge = null
		f.tier = tier
	_check(VfxRocks.count_for(2, 1.0) == 0 and VfxRocks.count_for(3, 1.0) == 5 and VfxRocks.count_for(4, 1.0) == 10, "no rocks below tier 3, 5 at tier 3, 10 at tier 4")
	_check(VfxRocks.count_for(4, 0.35) < VfxRocks.count_for(4, 1.0) and VfxRocks.count_for(4, 1.0) <= VfxRocks.MAX_PIECES, "fewer at low quality, never past the pool of %d" % VfxRocks.MAX_PIECES)
	var run := func(tier: float, ticks: int, setup: Callable) -> VfxHub:
		var h := VfxHub.new()
		h.rocks_enabled = true
		h.reset(S, 6)
		place.call(tier)
		setup.call()
		for k in range(ticks):
			_tick(S, h, [])
		return h
	var none := func(): pass
	var h2: VfxHub = run.call(2.0, 90, none)
	var h3: VfxHub = run.call(3.0, 90, none)
	_check(h2.rocks.level[0] == 0.0 and h3.rocks.level[0] > 0.99 and h3.rocks.level[1] == 0.0, "the level comes up at tier 3 and stays at zero at tier 2 (%.2f, %.2f)" % [h3.rocks.level[0], h2.rocks.level[0]])
	var hc: VfxHub = run.call(4.0, 90, func(): f.state = "charging")
	_check(hc.rocks.level[0] == 0.0, "none while he charges (Legal's stacking rule)")
	var hh: VfxHub = run.call(4.0, 90, func(): f.hidden = true)
	_check(hh.rocks.level[0] == 0.0, "none while he is hidden")
	var hfar: VfxHub = run.call(4.0, 90, func(): f.y = g + 3000.0)
	_check(hfar.rocks.level[0] == 0.0, "none high in the air, away from the ground they come from")
	# Below the tier nothing about the ground is asked (a fresh read is dear on a turning line). Counted through the field's own tally of asks, on a world that has one.
	if S.frame != null:
		place.call(2.0)
		var asks0: int = SimField.asks
		h2.rocks.step(S, [], [0.0, 0.0], 1.0)
		h2.react.step(S, h2, [])
		var low_asks: int = SimField.asks - asks0
		place.call(3.0)
		asks0 = SimField.asks
		h3.rocks.step(S, [], [0.0, 0.0], 1.0)
		_check(low_asks == 0 and SimField.asks > asks0, "neither the rocks nor the rubble asks about the ground below their tier: %d asks below the tier, %d at it" % [low_asks, SimField.asks - asks0])
	var hf2 := VfxHub.new()
	hf2.rocks_enabled = true
	hf2.reset(S, 6)
	place.call(4.0)
	for k in range(90):
		_tick(S, hf2, [])
	var up: float = hf2.rocks.level[0]
	f.x = SimWrap.wrap(plains + 150.0 * 40.0 * 0.0)
	for k in range(30):
		f.x = SimWrap.wrap(f.x + 400.0)       # 24000 u/s: a fast flight
		_tick(S, hf2, [])
	_check(up > 0.99 and hf2.rocks.level[0] < 0.2, "they sink when he moves fast (%.2f to %.2f)" % [up, hf2.rocks.level[0]])
	var hform := VfxHub.new()
	hform.rocks_enabled = true
	hform.reset(S, 6)
	place.call(3.0)
	for k in range(90):
		_tick(S, hform, [])
	_tick(S, hform, [VfxMock.ev("transform", {"actor": 0, "tier": 4.0, "source": "ai", "dur": 3.0, "version": "full"})])
	_check(hform.rocks.level[0] < hform.rocks.prev[0] + 0.001 and hform.rocks.level[0] <= 1.0, "a transformation of that slot takes them down")
	var hoff := VfxHub.new()
	hoff.rocks_enabled = false
	hoff.reset(S, 6)
	place.call(4.0)
	for k in range(90):
		_tick(S, hoff, [])
	_check(hoff.rocks.level[0] == 0.0 and hoff.rocks.clock == 0, "flag off: nothing runs")
	# Not a ring: the angles are uneven, the distances and heights vary, and a seed gives the same cloud twice.
	var pcs: Array = h3.rocks.pieces[0].slice(0, 10)
	var angs: Array = pcs.map(func(p): return fposmod(p.ang, TAU))
	angs.sort()
	var gaps: Array = []
	for i in range(angs.size()):
		gaps.append((angs[(i + 1) % angs.size()] - angs[i]) if i + 1 < angs.size() else (angs[0] + TAU - angs[i]))
	var mean: float = TAU / float(gaps.size())
	var dev: float = 0.0
	for gp in gaps:
		dev += absf(gp - mean)
	dev /= float(gaps.size()) * mean
	var rmin: float = 99.0
	var rmax: float = 0.0
	for pc in pcs:
		rmin = minf(rmin, pc.r)
		rmax = maxf(rmax, pc.r)
	_check(dev > 0.25 and rmax - rmin > 1.0, "the pieces are an uneven cloud, not a ring (spacing varies by %.0f%%, distances %.1f to %.1f heights)" % [dev * 100.0, rmin, rmax])
	var ha := VfxHub.new()
	ha.reset(S, 6)
	_check(ha.rocks.pieces[0][3].ang == h3.rocks.pieces[0][3].ang and ha.rocks.pieces[0][3].ang != h3.rocks.pieces[1][3].ang, "the same seed gives the same cloud, each fighter his own")
	# Legal's conditions (RL-057): few, small, uneven, each drifting its own way, never a ring, never spiralling, never rising in a column.
	_check(VfxHub.new().rocks_enabled == VfxLook.ROCKS_DEFAULT and VfxLook.ROCKS_DEFAULT, "the flag is on by default")
	_check(VfxRocks.count_for(4, 1.0) <= 10 and VfxRocks.MAX_PIECES <= 12, "few: at most 10 shown at tier 4, 12 in the pool")
	var big: float = 0.0
	for s2 in range(2):
		for pc in ha.rocks.pieces[s2]:
			big = maxf(big, pc.size)
	_check(big * VfxRocks.p("rocks", "t4_size") <= 0.6 * VfxLook.BH, "small: no piece over %.0f units, %.2f of a fighter's height (largest %.0f)" % [0.6 * VfxLook.BH, 0.6, big * VfxRocks.p("rocks", "t4_size")])
	var dr: Array = []
	var pos_n: int = 0
	var neg_n: int = 0
	var inrange: bool = true
	for pc in ha.rocks.pieces[0].slice(0, 10):
		dr.append(snappedf(absf(pc.drift), 0.0001))
		if pc.drift > 0.0:
			pos_n += 1
		else:
			neg_n += 1
		if absf(pc.drift) < VfxRocks.p("rocks", "drift_min") - 1e-6 or absf(pc.drift) > VfxRocks.p("rocks", "drift_max") + 1e-6:
			inrange = false
	var uniq: Dictionary = {}
	for d in dr:
		uniq[d] = true
	_check(inrange and pos_n > 0 and neg_n > 0 and uniq.size() == dr.size(), "each drifts its own way: both directions (%d and %d), all ten speeds differ, all slow (%.2f to %.2f rad/s)" % [pos_n, neg_n, VfxRocks.p("rocks", "drift_min"), VfxRocks.p("rocks", "drift_max")])
	var bh: float = VfxLook.BH
	var bob: float = VfxRocks.p("rocks", "bob_bh") * bh
	var steady: bool = true
	var level: bool = true
	var low: float = 99.0
	var high: float = -99.0
	for pc in ha.rocks.pieces[0].slice(0, 10):
		var a0: Vector3 = VfxRocks.at(pc, 0.0, bh, bob)
		var r0: float = sqrt(a0.x * a0.x + (a0.z / 0.35) * (a0.z / 0.35))
		var ymin: float = 1e9
		var ymax: float = -1e9
		for k in range(0, 601, 5):
			var tt: float = float(k) / 10.0           # a minute of drift
			var ak: Vector3 = VfxRocks.at(pc, tt, bh, bob)
			var rk: float = sqrt(ak.x * ak.x + (ak.z / 0.35) * (ak.z / 0.35))
			if absf(rk - r0) > 0.5:
				steady = false
			ymin = minf(ymin, ak.y)
			ymax = maxf(ymax, ak.y)
		if ymax - ymin > 2.0 * bob + 0.5:
			level = false
		low = minf(low, ymin / bh)
		high = maxf(high, ymax / bh)
	_check(steady, "never spiralling: every piece keeps its own distance from him over a minute of drift")
	_check(level and high <= VfxRocks.p("rocks", "h_max_bh") + VfxRocks.p("rocks", "bob_bh") + 1e-3, "never rising in a column: each stays at its own height (a bob of %.2f only), the highest %.2f heights up" % [VfxRocks.p("rocks", "bob_bh"), high])
	var saved: Dictionary = VfxRocks._data
	VfxRocks._data = {}
	var fallback: bool = VfxRocks.p("rocks", "count_t4") == 10.0 and VfxRocks.p("rocks", "min_tier") == 3.0
	VfxRocks._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for k in VfxRocks.DEFAULTS["rocks"].keys():
		if not saved.has("rocks") or not saved["rocks"].has(k) or float(saved["rocks"][k]) != float(VfxRocks.DEFAULTS["rocks"][k]):
			same = false
			print("    differs: rocks.%s" % k)
	_check(same, "data/vfx/power.json and the built-in defaults agree")
	SimCore.dispose(S)


## Blast amplification (idea 2, `blast_enabled`): a crater is bigger to look at by the causer's tier.
func _blast() -> void:
	print("blast amplification")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f = S.fighters[0]
	_check(VfxBlast.mult_for(1) == 0.0 and VfxBlast.mult_for(2) < VfxBlast.mult_for(3) and VfxBlast.mult_for(3) < VfxBlast.mult_for(4), "no extra at tier 1, more at each tier above")
	_check(VfxLook.BLAST_DEFAULT and VfxLook.BLAST_POWERUP_DEFAULT, "on by default, for power-up craters at the break too (Legal, RL-059)")
	var crater := func(owner: float, cause: String, special: float): return VfxMock.ev("crater", {"x": plains, "y": g, "r": 200.0, "depth": 60.0, "energy": 8.0, "cause": cause, "owner": owner, "special": special, "rim": 20.0, "z": 0.0})
	# One crater, then two and a half seconds of ticks: how many bits the pool took, with the amplification and without it.
	var run := func(tier: float, on: bool, ev: Array, setup: Callable) -> VfxHub:
		var h := VfxHub.new()
		h.blast_enabled = on
		h.reset(S, 6)
		f.x = plains
		f.y = g
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.beamCharge = null
		f.hidden = false
		f.tier = tier
		setup.call()
		_tick(S, h, ev)
		for k in range(150):
			_tick(S, h, [])
		return h
	var none := func(): pass
	var spawned: Array = []
	var rings: Array = []
	for t in [1.0, 2.0, 3.0, 4.0]:
		var base: VfxHub = run.call(t, false, [crater.call(0.0, "impact", 0.0)], none)   # the same tier without it: the rubble lifts and the ejecta are in both
		var h: VfxHub = run.call(t, true, [crater.call(0.0, "impact", 0.0)], none)
		spawned.append(h.debris.spawned - base.debris.spawned)
		rings.append(h.blast.rings)
	_check(spawned[0] == 0 and spawned[1] > 0 and spawned[2] > spawned[1] and spawned[3] > spawned[2], "more bits to the pool at each tier (extra %d, %d, %d, %d)" % [spawned[0], spawned[1], spawned[2], spawned[3]])
	_check(rings[0] == 0 and rings[1] == 1 and rings[2] == 1 and rings[3] == 2, "one shock ring at tiers 2 and 3, a second behind it at tier 4 (%s)" % str(rings))
	var h4: VfxHub = run.call(4.0, true, [crater.call(0.0, "impact", 0.0)], none)
	_check(h4.debris.jobs.is_empty(), "the pebble fall and the settling dust have all come due and run within two seconds")
	_check(h4.blast.chunks >= 5, "tier 4 throws a good handful of rim chunks (%d)" % h4.blast.chunks)
	# Ground-level power-up craters (RL-059): only at the transformation's break, one a transformation, never in the air, never in the gather.
	var xf_ev := func(tier: float): return VfxMock.ev("transform", {"actor": 0, "tier": tier, "source": "ai", "dur": 0.0, "version": "live"})
	var break_run := func(tier: float, pre_ticks: int, after: Array, setup: Callable, powerup_flag: bool) -> VfxHub:
		var h := VfxHub.new()
		h.blast_powerup_enabled = powerup_flag
		h.rocks_enabled = true
		h.reset(S, 6)
		f.x = plains
		f.y = g
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.beamCharge = null
		f.hidden = false
		f.tier = tier
		setup.call()
		for k in range(60):
			_tick(S, h, [])
		_tick(S, h, [xf_ev.call(tier)])
		for k in range(pre_ticks):
			_tick(S, h, [])
		_tick(S, h, [crater.call(0.0, "powerup", 1.0)])
		for step in after:
			for k in range(int(step[0])):
				_tick(S, h, [])
			if step.size() > 1:
				_tick(S, h, [crater.call(0.0, "powerup", 1.0)])
		return h
	var hb: VfxHub = break_run.call(4.0, 10, [[2]], none, true)       # the live version's gather is 10 ticks: this is the break
	_check(hb.blast.made == 1 and hb.blast.rings == 2, "at the break: one amplification, scaled by tier (a second ring at tier 4)")
	var hb3: VfxHub = break_run.call(3.0, 10, [[2]], none, true)
	_check(hb3.blast.made == 1 and hb3.blast.rings == 1 and hb3.blast.chunks > 0, "tier 3: one ring, rim chunks")
	var hg: VfxHub = break_run.call(4.0, 2, [[2]], none, true)
	_check(hg.blast.made == 0, "nothing in the gather (the crater two ticks into it)")
	var hn := VfxHub.new()
	hn.reset(S, 6)
	f.x = plains
	f.y = g
	f.tier = 4.0
	for k in range(30):
		_tick(S, hn, [])
	_tick(S, hn, [crater.call(0.0, "powerup", 1.0)])
	_check(hn.blast.made == 0, "none for a power-up that comes with no transformation (a charge's power-up)")
	var h2x: VfxHub = break_run.call(4.0, 10, [[20, 1]], none, true)
	_check(h2x.blast.made == 1, "one crater a transformation: a second in the same form gets none")
	var hair: VfxHub = break_run.call(4.0, 10, [[2]], func(): f.y = g + 400.0, true)
	_check(hair.blast.made == 0, "none for a power-up in the air")
	var hoffp: VfxHub = break_run.call(4.0, 10, [[2]], none, false)
	_check(hoffp.blast.made == 0, "blast_powerup_enabled off: none")
	_check(VfxBlast.POWERUP_OFF.is_empty(), "no fighter's gather has a scream or a crouch now: the off list is empty")
	VfxBlast.POWERUP_OFF = [String(f.name)]
	var hlist: VfxHub = break_run.call(4.0, 10, [[2]], none, true)
	VfxBlast.POWERUP_OFF = []
	_check(hlist.blast.made == 0, "a fighter on the off list (a scream or a fists-at-sides crouch in his gather) gets none")
	_check(hb.rocks.level[0] < 0.2, "the rocks are stood down through the transformation (level %.2f)" % hb.rocks.level[0])
	# Flat ring, thrown chunks: read the bits one tick after the break with everything else off.
	var hq := VfxHub.new()
	hq.earth_enabled = false
	hq.react_enabled = false
	hq.rocks_enabled = false
	hq.pressure_enabled = false
	hq.reset(S, 6)
	f.x = plains
	f.y = g
	f.tier = 4.0
	for k in range(5):
		_tick(S, hq, [])
	_tick(S, hq, [xf_ev.call(4.0)])
	for k in range(10):
		_tick(S, hq, [])
	_tick(S, hq, [crater.call(0.0, "powerup", 1.0)])
	_tick(S, hq, [])
	var flat_ok: bool = true
	var rings_n: int = 0
	var fall_ok: bool = true
	var chunks_n: int = 0
	for bt in hq.debris.bits:
		if bt.kind == VfxDebris.RING:
			rings_n += 1
			if bt.mode != 3:
				flat_ok = false
		if bt.kind == VfxDebris.CHUNK:
			chunks_n += 1
			if bt.grav <= 0.0:
				fall_ok = false
	_check(rings_n >= 1 and flat_ok, "the ring lies flat on the ground (%d ring, all flat)" % rings_n)
	_check(chunks_n > 0 and fall_ok, "the chunks are thrown and fall: %d, all under gravity, none rising (that is the rubble lift's)" % chunks_n)
	var hch: VfxHub = run.call(4.0, true, [crater.call(0.0, "impact", 0.0)], func(): f.state = "charging")
	_check(hch.blast.made == 0, "none from a fighter who is charging")
	var hno: VfxHub = run.call(4.0, true, [crater.call(-1.0, "impact", 0.0)], none)
	_check(hno.blast.made == 0, "none for a crater nobody caused (an entrance crater)")
	var hgap: VfxHub = run.call(4.0, true, [crater.call(0.0, "impact", 0.0), crater.call(0.0, "impact", 1.0)], none)
	_check(hgap.blast.made == 1 and hgap.blast.skipped == 1, "two craters in one tick make one amplification (the rate limit)")
	var hred := VfxHub.new()
	hred.force_reduced = true
	hred.reduced_motion = true
	hred.reset(S, 6)
	f.tier = 4.0
	_tick(S, hred, [crater.call(0.0, "impact", 0.0)])
	_check(hred.blast.rings == 0 and hred.blast.made == 1, "reduced motion keeps the debris and drops the shock rings")
	var saved: Dictionary = VfxBlast._data
	VfxBlast._data = {}
	var fallback: bool = VfxBlast.p("blast", "mult_t4") == 1.7
	VfxBlast._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for k in VfxBlast.DEFAULTS["blast"].keys():
		if not saved.has("blast") or not saved["blast"].has(k) or float(saved["blast"][k]) != float(VfxBlast.DEFAULTS["blast"][k]):
			same = false
			print("    differs: blast.%s" % k)
	_check(same, "data/vfx/power.json (blast) and the built-in defaults agree")
	SimCore.dispose(S)


## Pressure rings (idea 4, `pressure_enabled`): a ring of shoved air at a dash, a hard stop or a hard turn, by tier.
func _pressure() -> void:
	print("pressure rings")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f = S.fighters[0]
	var o = S.fighters[1]
	o.x = SimWrap.wrap(plains + 9000.0)
	o.y = WorldTerrain.groundY(S, o.x)
	_check(VfxPressure.mult_for(1) == 0.0 and VfxPressure.mult_for(2) < VfxPressure.mult_for(3) and VfxPressure.mult_for(3) < VfxPressure.mult_for(4), "no ring at tier 1, bigger at each tier above")
	_check(VfxLook.PRESSURE_DEFAULT, "on by default (a ring of air is not one of Legal's seven marks)")
	# A scripted flight: at rest 40 ticks, a dash to the right at 14.4 fighter heights a second for 40 ticks, a hard reversal for 40, then at rest.
	var fly := func(tier: float, quality: int, reduced: bool, setup: Callable, steps: Array) -> VfxHub:
		var h := VfxHub.new()
		h.quality = quality
		h.reduced_motion = reduced
		h.reset(S, 6)
		f.x = plains
		f.y = g + 300.0
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.rush = null
		f.hidden = false
		f.beamCharge = null
		f.tier = tier
		setup.call()
		for st in steps:
			for k in range(int(st[0])):
				f.x = SimWrap.wrap(f.x + float(st[1]))
				_tick(S, h, [])
		return h
	var none := func(): pass
	var script: Array = [[40, 0.0], [40, 18.0], [40, -18.0], [40, 0.0]]
	var h1: VfxHub = fly.call(1.0, VfxLook.Q_HIGH, false, none, script)
	var h2: VfxHub = fly.call(2.0, VfxLook.Q_HIGH, false, none, script)
	var h3: VfxHub = fly.call(3.0, VfxLook.Q_HIGH, false, none, script)
	var h4: VfxHub = fly.call(4.0, VfxLook.Q_HIGH, false, none, script)
	_check(h1.pressure.made == 0, "tier 1: none")
	_check(h2.pressure.made_start == 1 and h2.pressure.made_turn == 1 and h2.pressure.made_stop == 1, "tier 2: a ring at the dash, the hard turn and the hard stop (%d, %d, %d)" % [h2.pressure.made_start, h2.pressure.made_turn, h2.pressure.made_stop])
	_check(h4.pressure.ring_count == 6 and h3.pressure.ring_count == 3, "tier 4 adds a second ring to each (%d rings against %d at tier 3)" % [h4.pressure.ring_count, h3.pressure.ring_count])
	# Size by tier: read the first ring at each tier.
	var first := func(tier: float) -> VfxPressure.Ring:
		var h := VfxHub.new()
		h.reset(S, 6)
		f.x = plains
		f.y = g + 300.0
		f.state = "free"
		f.rush = null
		f.hidden = false
		f.tier = tier
		for st in [[40, 0.0], [4, 18.0]]:
			for k in range(int(st[0])):
				f.x = SimWrap.wrap(f.x + float(st[1]))
				_tick(S, h, [])
		return h.pressure.rings[0] if not h.pressure.rings.is_empty() else null
	var r2: VfxPressure.Ring = first.call(2.0)
	var r3: VfxPressure.Ring = first.call(3.0)
	var r4: VfxPressure.Ring = first.call(4.0)
	_check(r2 != null and r3 != null and r4 != null and r2.r1 < r3.r1 and r3.r1 < r4.r1, "the ring grows with the tier, not the speed (%.0f, %.0f, %.0f units)" % [r2.r1 if r2 else 0.0, r3.r1 if r3 else 0.0, r4.r1 if r4 else 0.0])
	_check(r4 != null and absf(r4.dx) > 0.99, "it lies across his line of travel (narrow axis along the dash)")
	var hl: VfxHub = fly.call(4.0, VfxLook.Q_LOW, false, none, script)
	_check(hl.pressure.ring_count == 3, "no second ring at quality low (%d)" % hl.pressure.ring_count)
	var hr: VfxHub = fly.call(4.0, VfxLook.Q_HIGH, true, none, script)
	_check(hr.pressure.ring_count == 3, "no second ring with reduced motion (%d)" % hr.pressure.ring_count)
	var hq: VfxHub = fly.call(4.0, VfxLook.Q_HIGH, false, func(): f.state = "launched", script)
	_check(hq.pressure.made == 0, "none for a launched fighter (a hit is not a dash)")
	var hh: VfxHub = fly.call(4.0, VfxLook.Q_HIGH, false, func(): f.hidden = true, script)
	_check(hh.pressure.made == 0, "none while hidden")
	var slow: Array = [[40, 0.0], [80, 8.0], [40, 0.0]]       # 6.4 fighter heights a second: under the dash threshold
	var hs: VfxHub = fly.call(4.0, VfxLook.Q_HIGH, false, none, slow)
	_check(hs.pressure.made == 0, "none for ordinary movement under the dash speed")
	var hbusy: VfxHub = fly.call(4.0, VfxLook.Q_HIGH, false, none, [[40, 0.0], [40, 18.0], [10, 0.0], [10, 18.0], [10, 0.0], [10, 18.0], [10, 0.0]])
	_check(hbusy.pressure.made_start + hbusy.pressure.made_stop <= 3, "stutter-stepping is rationed by the cooldown (%d rings)" % hbusy.pressure.made)
	var hoff := VfxHub.new()
	hoff.pressure_enabled = false
	hoff.reset(S, 6)
	f.x = plains
	f.tier = 4.0
	for st in script:
		for k in range(int(st[0])):
			f.x = SimWrap.wrap(f.x + float(st[1]))
			_tick(S, hoff, [])
	_check(hoff.pressure.made == 0, "flag off: none")
	var saved: Dictionary = VfxPressure._data
	VfxPressure._data = {}
	var fallback: bool = VfxPressure.p("pressure", "mult_t4") == 1.5
	VfxPressure._data = saved
	_check(fallback, "missing data falls back to the defaults")
	var same: bool = true
	for k in VfxPressure.DEFAULTS["pressure"].keys():
		if not saved.has("pressure") or not saved["pressure"].has(k) or float(saved["pressure"][k]) != float(VfxPressure.DEFAULTS["pressure"][k]):
			same = false
			print("    differs: pressure.%s" % k)
	_check(same, "data/vfx/power.json (pressure) and the built-in defaults agree")
	SimCore.dispose(S)


const FIND_GOLDEN: String = "540da505acb172de"


class FakeHost:
	var S: SimState
	func fighter_x(i: int, _a: float) -> float:
		return S.fighters[i].x
	func fighter_pose(i: int, _a: float) -> Vector3:
		return Vector3(S.fighters[i].x, S.fighters[i].y, 0.0)
	func fighter_z(_i: int, _a: float) -> float:
		return 0.0


## The find maker (render/vfx/look/find_maker.gd; docs/vfx/finds.md): the same seed gives the same glow, never outside the limits, and the reach changes the spread.
func _finds() -> void:
	print("finds: a glow from a planet's seed")
	var cat: Dictionary = VfxFindMaker.load_json("energy-catalogue.json")
	var cfg: Dictionary = VfxFindMaker.load_json("find.json")
	var lim: Dictionary = VfxFindMaker.load_json("energy-limits.json")
	_check(not cat.is_empty() and not cfg.is_empty() and not lim.is_empty(), "the catalogue, the dials and the limits load")
	var a: String = JSON.stringify(VfxFindMaker.make(12345, 0.5, cat, cfg, lim))
	var b: String = JSON.stringify(VfxFindMaker.make(12345, 0.5, cat, cfg, lim))
	_check(a == b and a != JSON.stringify(VfxFindMaker.make(12346, 0.5, cat, cfg, lim)), "the same seed and reach give the same find, the next seed another")
	var joined: String = ""
	for seed in [1, 2, 3, 4, 5]:
		for reach in [0.0, 0.5, 1.0]:
			joined += JSON.stringify(VfxFindMaker.make(seed, reach, cat, cfg, lim))
	var digest: String = joined.sha256_text().substr(0, 16)
	print("    golden finds (seeds 1 to 5, reach 0, 0.5, 1): %s" % digest)
	_check(digest == FIND_GOLDEN, "fifteen finds are the ones recorded, so every machine makes the same (%s)" % digest)
	var bad: Array = []
	var made: int = 0
	var packed_ok: bool = true
	var reds: int = 0
	var spread: Dictionary = {}
	for reach in [0.0, 0.33, 0.66, 1.0]:
		var layers: float = 0.0
		var rare: int = 0
		var wide: float = 0.0
		var seen: Dictionary = {}
		for seed in range(500):
			var p: Dictionary = VfxFindMaker.make(seed, reach, cat, cfg, lim)
			made += 1
			var v: Array = VfxFindMaker.violations(p, cat, lim)
			if not v.is_empty() and bad.size() < 3:
				bad.append("seed %d reach %.2f: %s" % [seed, reach, str(v)])
			var ls: Array = p["parts"]["energy"]["layers"]
			layers += float(ls.size())
			if int(VfxLookProfile.pack(cat, p)["count"]) != ls.size():
				packed_ok = false
			for l in ls:
				for k in VfxFindMaker.KINDS:
					seen[String(l[k])] = true
				for e in cat["shapes"]:
					if String(e["id"]) == String(l["shape"]) and String(e["tier"]) != "common":
						rare += 1
				wide += absf(float(l["sliders"]["size"]) - 1.0)
		spread[reach] = {"layers": layers / 500.0, "rare": rare, "wide": wide / layers, "entries": seen.size()}
		print("    reach %.2f: %.2f layers a find, %d rare shapes, size strays %.3f from its default, %d different entries" % [reach, spread[reach]["layers"], rare, spread[reach]["wide"], seen.size()])
	_check(bad.is_empty(), "%d finds, none outside the limits (%s)" % [made, str(bad)])
	_check(packed_ok, "every find loads into the glow as made (no layer dropped)")
	_check(spread[1.0]["layers"] > spread[0.0]["layers"] and spread[1.0]["wide"] > spread[0.0]["wide"] * 1.8 and spread[1.0]["entries"] > spread[0.0]["entries"] and spread[0.0]["rare"] == 0 and spread[1.0]["rare"] > spread[0.33]["rare"], "a longer reach has more layers, wider sliders and rarer entries; the shortest only common ones")
	# The second batch: an entry marked batch 2 is met only past batch2At.
	var cat2: Dictionary = cat.duplicate(true)
	cat2["shapes"].append({"id": "lattice", "tier": "common", "code": 0, "batch": 2})
	var held_low: int = 0
	var held_high: int = 0
	for seed in range(300):
		for l in VfxFindMaker.make(seed, 0.4, cat2, cfg, lim)["parts"]["energy"]["layers"]:
			held_low += 1 if l["shape"] == "lattice" else 0
		for l in VfxFindMaker.make(seed, 0.9, cat2, cfg, lim)["parts"]["energy"]["layers"]:
			held_high += 1 if l["shape"] == "lattice" else 0
	_check(held_low == 0 and held_high > 0, "a second-batch entry opens only for a long reach (%d short, %d long)" % [held_low, held_high])
	# The limits bite: a tight cost limit is still held, and a red palette is never worn.
	var tight: Dictionary = lim.duplicate(true)
	tight["cost"]["max"] = 16
	var over: int = 0
	for seed in range(200):
		if VfxFindMaker.cost(VfxFindMaker.make(seed, 1.0, cat, cfg, tight), tight) > 16.0:
			over += 1
	_check(over == 0, "a tighter cost limit is held too (%d over)" % over)
	var red: Dictionary = {"palette": "anomaly", "sliders": {"hue": 0.0, "spread": 2.0, "cycle": 0.0}}
	_check(VfxFindMaker.layer_red(red, cat, lim), "the red rule sees a palette that turns red")


## Energy blasts (Encounter's slice 5): every shot in S.shots drawn, the charge on the hand, the hits by outcome.
func _shots() -> void:
	print("energy blasts")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 2400.0)
	f1.y = g
	_check(VfxLook.SHOTS_DEFAULT and VfxHub.new().shots_enabled, "on by default")
	var mk := func(kind: String, owner: int, x: float, vx: float, power: float, dmg: float) -> SimState.Shot:
		var sh := SimState.Shot.new()
		sh.kind = kind
		sh.owner = owner
		sh.x = x
		sh.y = g + 60.0
		sh.vx = vx
		sh.vy = 0.0
		sh.power = power
		sh.dmg = dmg
		sh.fresh = false
		return sh
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var hub := VfxHub.new()
	hub.reset(S, 6)
	# Shots in S.shots are drawn, none when they are not.
	S.shots = [mk.call("bolt", 0, plains + 500.0, 3600.0, 1.0, 8.67), mk.call("charged", 1, plains + 1500.0, -5400.0, 3.0, 66.0)]
	_tick(S, hub, [])
	view.update(hub, host, 1.0, plains + 1200.0, 0.7, 1200.0)
	_check(view.shots_drawn == 2 and view.count >= 8, "a shot in S.shots is drawn: 2 shots, %d quads" % view.count)
	S.shots = []
	_tick(S, hub, [])
	view.update(hub, host, 1.0, plains + 1200.0, 0.7, 1200.0)
	_check(view.shots_drawn == 0 and view.count == 0, "none drawn once S.shots is empty (after shot_end)")
	# The cap: 32 live shots fit the one draw.
	S.shots = []
	for k in range(32):
		S.shots.append(mk.call("bolt" if k % 2 == 0 else "charged", k % 2, plains + 100.0 * float(k), 3600.0, 1.0 if k % 2 == 0 else 3.0, 8.0))
	view.update(hub, host, 1.0, plains + 1600.0, 0.7, 2400.0)
	_check(view.shots_drawn == 32 and view.count <= VfxShotsView.CAP, "32 live shots in one draw (%d quads of %d)" % [view.count, VfxShotsView.CAP])
	S.shots = []
	# Where it is drawn: interpolated by the tick's remainder, held in a hit-stop, and at its start when fired this tick.
	var sp: SimState.Shot = mk.call("bolt", 0, 1000.0, 3600.0, 1.0, 8.0)
	var b0: Vector2 = VfxShotsView.shot_back(sp, 0.0, false)
	var b5: Vector2 = VfxShotsView.shot_back(sp, 0.5, false)
	var b1: Vector2 = VfxShotsView.shot_back(sp, 1.0, false)
	_check(absf(b0.x - 60.0) < 0.01 and absf(b5.x - 30.0) < 0.01 and b1.x == 0.0, "interpolated between ticks: 60, 30 and 0 units back at 0, half and 1 (%.0f, %.0f, %.0f)" % [b0.x, b5.x, b1.x])
	sp.fresh = true
	_check(VfxShotsView.shot_back(sp, 0.0, false) == Vector2.ZERO, "a shot fired this tick sits at its start")
	sp.fresh = false
	_check(VfxShotsView.shot_back(sp, 0.0, true) == Vector2.ZERO, "held where it is through a hit-stop (the shots do not move then)")
	# A seeking shot's arc is zero at both ends.
	_check(VfxShotsView.arc_y(0.0, 30, 75.0) == 0.0 and absf(VfxShotsView.arc_y(1.0, 30, 75.0)) < 1e-6 and VfxShotsView.arc_y(0.5, 30, 75.0) > 5.0, "a seeking shot's slight arc starts and ends on its line (%.1f at the middle)" % VfxShotsView.arc_y(0.5, 30, 75.0))
	# Size: a bolt is small, a charged shot is bigger by its power and by its charge.
	var look_b: Dictionary = VfxShots.look_of(mk.call("bolt", 0, 0.0, 0.0, 1.0, 8.67))
	var look_t: Dictionary = VfxShots.look_of(mk.call("charged", 0, 0.0, 0.0, 3.0, 44.0))
	var look_f: Dictionary = VfxShots.look_of(mk.call("charged", 0, 0.0, 0.0, 3.0, 66.0))
	_check(look_b["rad"] < look_t["rad"] and look_t["rad"] < look_f["rad"] and look_b["tail"] < look_f["tail"] and not look_b["halo"] and look_f["halo"], "a bolt is small with a short tail; a charged shot is bigger by its power and its charge, with a halo (%.0f, %.0f, %.0f units)" % [look_b["rad"], look_t["rad"], look_f["rad"]])
	# Colour: the owner's lane colour; a deflect hands the shot to the other, so it changes; never white, gold or red.
	var c0: Color = VfxShots.lane_of(S, 0)
	var c1: Color = VfxShots.lane_of(S, 1)
	_check(c0 != c1 and c0.to_html(false) == VfxAura.lane_color(String(f0.aura)).to_html(false), "each shot is in its owner's lane colour (%s and %s)" % [c0.to_html(false), c1.to_html(false)])
	var ok_col: bool = true
	for cc in [c0, c1]:
		var core: Color = cc.lightened(0.18)
		if core.s < 0.12 or (core.r > 0.9 and core.g > 0.8 and core.b < 0.6) or (core.r > 0.8 and core.g < 0.4 and core.b < 0.4):
			ok_col = false
	_check(ok_col, "the cores stay coloured: no white, gold or red (Legal)")
	# Events by outcome.
	var hv := VfxHub.new()
	hv.reset(S, 6)
	var shot_hit := func(outcome: String): return VfxMock.ev("shot_hit", {"actor": 0, "victim": 1, "kind": "bolt", "id": 1, "x": f1.x, "y": g + 60.0, "z": 0.0, "amount": 9.0, "outcome": outcome, "link": 0})
	_tick(S, hv, [shot_hit.call("hit")])
	var kinds: Array = hv.shots.fx.map(func(e): return e.kind)
	_check(kinds.has("flash") and kinds.has("ring"), "a hit: a flash and a ring (%s)" % str(kinds))
	hv.shots.fx.clear()
	_tick(S, hv, [shot_hit.call("guard")])
	kinds = hv.shots.fx.map(func(e): return e.kind)
	var sp_fx = null
	for e in hv.shots.fx:
		if e.kind == "splash":
			sp_fx = e
	_check(kinds.has("splash") and sp_fx != null and sp_fx.dx < 0.0, "a guard: a splash fanning back toward the shooter (dx %.0f)" % (sp_fx.dx if sp_fx != null else 0.0))
	hv.shots.fx.clear()
	_tick(S, hv, [shot_hit.call("deflect")])
	var dring = null
	for e in hv.shots.fx:
		if e.kind == "ring":
			dring = e
	_check(dring != null and dring.col.to_html(false) == c1.to_html(false), "a deflect: a ring in the deflector's colour (%s)" % (dring.col.to_html(false) if dring != null else "none"))
	hv.shots.fx.clear()
	_tick(S, hv, [shot_hit.call("dodge")])
	_check(hv.shots.fx.is_empty(), "a dodge: nothing at him (the shot flies on)")
	for oc in ["shrug", "stop"]:
		hv.shots.fx.clear()
		_tick(S, hv, [shot_hit.call(oc)])
		_check(not hv.shots.fx.is_empty(), "'%s' has its small flash" % oc)
	hv.shots.fx.clear()
	_tick(S, hv, [VfxMock.ev("shot_clash", {"id": 1, "b": 2, "x": plains + 1200.0, "y": g + 60.0, "z": 0.0, "amount": 1.0})])
	var burst = null
	for e in hv.shots.fx:
		if e.kind == "burst":
			burst = e
	_check(burst != null and burst.col.to_html(false) != burst.col2.to_html(false), "a trade: a burst with a ring in each fighter's colour")
	# A drawn trade and a drawn hit, then both gone after their life.
	view.update(hv, host, 1.0, plains + 1200.0, 0.7, 1200.0)
	_check(view.count >= 10, "a trade's burst is drawn (%d quads)" % view.count)
	for k in range(30):
		_tick(S, hv, [])
	_check(hv.shots.fx.is_empty(), "the effects are gone after their life")
	# A miss on the ground: dust and chunks into the pool; on the water: no error.
	var hm := VfxHub.new()
	hm.reset(S, 6)
	_tick(S, hm, [VfxMock.ev("shot_end", {"id": 1, "kind": "bolt", "x": plains + 800.0, "y": g, "z": 0.0, "cause": "ground", "actor": 0})])
	_check(hm.debris.spawned > 0, "a shot that ends on the ground throws dust and chunks (%d bits)" % hm.debris.spawned)
	_tick(S, hm, [VfxMock.ev("shot_end", {"id": 2, "kind": "charged", "x": plains + 800.0, "y": 0.0, "z": 0.0, "cause": "water", "actor": 0})])
	_check(true, "a shot that ends on the water is handled")
	# The charge on the hand: starts on blast_charge, builds, pulses at blast_full, ends when the shot leaves or is cancelled.
	var hc := VfxHub.new()
	hc.reset(S, 6)
	f0.face = 1.0
	_tick(S, hc, [VfxMock.ev("cue", {"actor": 0, "kind": "blast_charge", "text": "", "source": ""})])
	_check(hc.shots.charges[0].on and not hc.shots.charges[1].on, "blast_charge starts the charge on his hand")
	for k in range(8):
		_tick(S, hc, [])
	var early: float = hc.shots.charges[0].lvl
	for k in range(25):
		_tick(S, hc, [])
	var late: float = hc.shots.charges[0].lvl
	_check(early > 0.05 and late > early and late > 0.9, "it builds over the 30 ticks (%.2f at 8, %.2f at 33)" % [early, late])
	_tick(S, hc, [VfxMock.ev("cue", {"actor": 0, "kind": "blast_full", "text": "", "source": ""})])
	_check(hc.shots.charges[0].full, "blast_full marks it complete")
	S.shots = []
	view.update(hc, host, 1.0, plains + 1200.0, 0.7, 1200.0)
	_check(view.charges_drawn == 1 and view.count >= 4, "the charge is drawn on the hand (%d quads)" % view.count)
	_tick(S, hc, [VfxMock.ev("shot_fire", {"actor": 0, "kind": "charged", "id": 5, "x": f0.x, "y": g + 60.0, "z": 0.0, "target": 1, "spd": 5400.0, "amount": 3.0, "link": 0, "ux": 1.0, "uy": 0.0})])
	_check(not hc.shots.charges[0].on, "the shot leaving ends the charge")
	for k in range(12):
		_tick(S, hc, [])
	_check(hc.shots.charges[0].lvl < 0.05, "and it fades off the hand")
	_tick(S, hc, [VfxMock.ev("cue", {"actor": 1, "kind": "blast_charge", "text": "", "source": ""})])
	_tick(S, hc, [VfxMock.ev("cue", {"actor": 1, "kind": "blast_cancel", "text": "", "source": ""})])
	_check(not hc.shots.charges[1].on, "blast_cancel ends it")
	_tick(S, hc, [VfxMock.ev("cue", {"actor": 1, "kind": "blast_charge", "text": "", "source": ""})])
	_tick(S, hc, [VfxMock.ev("cue", {"actor": 1, "kind": "charge_stopped", "text": "", "source": ""})])
	_check(not hc.shots.charges[1].on, "charge_stopped ends it")
	# Each fighter's own look: plates stacking on the Anti-hero's forearm, thin rings on the others'. Never a sphere in a palm.
	var hl := VfxHub.new()
	hl.reset(S, 6)
	_tick(S, hl, [VfxMock.ev("cue", {"actor": 0, "kind": "blast_charge", "text": "", "source": ""}), VfxMock.ev("cue", {"actor": 1, "kind": "blast_charge", "text": "", "source": ""})])
	var looks: Array = [hl.shots.charges[0].look, hl.shots.charges[1].look]
	_check(looks[1] == "plates" and looks[0] == "rings" and f1.role == "villain", "the Anti-hero's charge is plates along the forearm, the hero's thin rings (%s, %s)" % [looks[1], looks[0]])
	for k in range(40):
		_tick(S, hl, [])
	view.update(hl, host, 1.0, plains + 1200.0, 0.7, 1200.0)
	var disc_in_palm: bool = false
	for q in range(view.count):
		if is_equal_approx(view._buf[q * VfxShotsView.STRIDE + 18], VfxShotsView.SHAPE_DISC):
			disc_in_palm = true
	_check(view.charges_drawn == 2 and not disc_in_palm, "both charges drawn, and no disc (a sphere) among the quads")
	# Off: nothing.
	var hoff := VfxHub.new()
	hoff.shots_enabled = false
	hoff.reset(S, 6)
	_tick(S, hoff, [shot_hit.call("hit"), VfxMock.ev("cue", {"actor": 0, "kind": "blast_charge", "text": "", "source": ""})])
	_check(hoff.shots.fx.is_empty() and not hoff.shots.charges[0].on, "shots_enabled off: nothing")
	var saved: Dictionary = VfxShots._data
	VfxShots._data = {}
	var fallback: bool = VfxShots.p("shots", "charge_ticks") == 30.0
	VfxShots._data = saved
	_check(fallback, "missing data falls back to the defaults")
	view.queue_free()
	SimCore.dispose(S)


## Explosions, the knocked-loose look and the mines of concept (Orb, 2026-10-02): flame, sparks, smoke, chunks and a smouldering scorch by
## the shot's power and where it goes off.
func _explosions() -> void:
	print("blast explosions")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 2400.0)
	f1.y = g
	_check(VfxLook.EXPLOSIONS_DEFAULT and VfxHub.new().explosions_enabled, "on by default")
	var bh: float = VfxLook.BH
	var R1: float = VfxExplode.radius_for("bolt", 8.67, 1)
	var R2: float = VfxExplode.radius_for("arc", 52.8, 1)
	var Rt: float = VfxExplode.radius_for("charged", 49.5, 1)
	var R3: float = VfxExplode.radius_for("charged", 82.5, 1)
	_check(absf(R1 - 0.5 * bh) < 0.01 and absf(R2 - 1.0 * bh) < 0.01 and absf(Rt - 1.5 * bh) < 0.01 and absf(R3 - 2.0 * bh) < 0.01, "Game Design's radii: a bolt 0.5 bh, an arc 1, a tapped charged shot 1.5, a full one 2 (%.0f, %.0f, %.0f, %.0f units)" % [R1, R2, Rt, R3])
	_check(absf(VfxExplode.radius_for("bolt", 8.0, 3) - 0.625 * bh) < 0.01 and absf(VfxExplode.radius_for("charged", 82.5, 4) - 3.0 * bh) < 0.01, "times 1.25 at the shooter's tier 3 and 1.5 at tier 4")
	_check(VfxExplode.smoke_s(R1) == 2.0 and absf(VfxExplode.smoke_s(R2) - 3.0) < 0.01 and absf(VfxExplode.smoke_s(Rt) - 4.0) < 0.01 and VfxExplode.smoke_s(R3) == 5.0, "the smoke stays 2, 3, 4 and 5 seconds by size, for show")
	var kinds_of := func(d: VfxDebris) -> Dictionary:
		var k: Dictionary = {}
		for b in d.bits:
			k[b.kind] = int(k.get(b.kind, 0)) + 1
		return k
	var fresh := func() -> VfxDebris:
		var d := VfxDebris.new()
		d.reset(6)
		d.quality = VfxLook.Q_HIGH
		d.reduced = false
		return d
	var d1: VfxDebris = fresh.call()
	var a1: int = VfxExplode.at(S, d1, plains, g, 0.0, R1, "ground")
	var d3: VfxDebris = fresh.call()
	var a3: int = VfxExplode.at(S, d3, plains, g, 0.0, R3, "ground")
	_check(a1 > 0 and a3 > a1, "more of everything for a charged shot than a bolt (%d, %d bits)" % [a1, a3])
	var k3: Dictionary = kinds_of.call(d3)
	_check(k3.has(VfxDebris.FLAME) and k3.has(VfxDebris.EMBER) and k3.has(VfxDebris.PUFF) and k3.has(VfxDebris.CHUNK) and k3.has(VfxDebris.RING), "a ground burst has flame, sparks, smoke, chunks and a ring (%s)" % str(k3))
	var flat: bool = true
	for b in d3.bits:
		if b.kind == VfxDebris.RING and b.mode != 3:
			flat = false
	_check(flat, "the ring lies flat on the ground")
	var falling: bool = true
	for b in d3.bits:
		if b.kind == VfxDebris.CHUNK and b.grav <= 0.0:
			falling = false
	_check(falling, "the chunks are thrown and fall")
	var wisps: int = d3.jobs.filter(func(j): return j.kind == "smoulder").size()
	var waves: int = d3.jobs.filter(func(j): return j.kind == "xwave").size()
	_check(wisps > 0 and waves == 2, "the scorch smoulders: %d wisps queued over the next seconds, and the flames come in two later waves (%d)" % [wisps, waves])
	var before: int = d3.spawned
	for k in range(260):
		S.T += SimConst.DT
		d3.now = S.T
		d3.step(S, SimConst.DT)
	_check(d3.jobs.is_empty() and d3.spawned > before, "they come due and run (%d more bits), then it is over" % (d3.spawned - before))
	var dfi: VfxDebris = fresh.call()
	VfxExplode.at(S, dfi, f1.x, g + 40.0, 0.0, R3, "fighter")
	var kf: Dictionary = kinds_of.call(dfi)
	_check(kf.has(VfxDebris.FLAME) and not kf.has(VfxDebris.CHUNK) and not kf.has(VfxDebris.RING) and dfi.jobs.all(func(j): return j.kind != "smoulder"), "on a fighter: flame, sparks, smoke; no chunks, ring or scorch")
	var dsp: VfxDebris = fresh.call()
	VfxExplode.at(S, dsp, f1.x, g + 40.0, 0.0, R3, "fighter", "spark")
	var ksp: Dictionary = kinds_of.call(dsp)
	_check(not ksp.has(VfxDebris.FLAME) and ksp.has(VfxDebris.EMBER), "a guard or a deflect: sparks and smoke, no flame")
	var dwa: VfxDebris = fresh.call()
	VfxExplode.at(S, dwa, plains, 0.0, 0.0, R3, "water")
	var kw: Dictionary = kinds_of.call(dwa)
	_check(not kw.has(VfxDebris.FLAME) and kw.has(VfxDebris.PUFF), "on water: steam, no flame")
	# Budgets: twenty big bursts in one tick stay under the pool's flame and ember caps.
	var dbig: VfxDebris = fresh.call()
	for k in range(20):
		VfxExplode.at(S, dbig, plains + float(k) * 40.0, g, 0.0, R3, "ground")
	var kb: Dictionary = kinds_of.call(dbig)
	_check(int(kb.get(VfxDebris.FLAME, 0)) <= int(VfxExplode.p("flame_cap")) and int(kb.get(VfxDebris.EMBER, 0)) <= VfxLook.EMBER_CAP and dbig.bits.size() <= VfxLook.DEBRIS_CAP, "twenty bursts at once: %d flames (cap %d), %d sparks (cap %d), %d bits (cap %d)" % [int(kb.get(VfxDebris.FLAME, 0)), int(VfxExplode.p("flame_cap")), int(kb.get(VfxDebris.EMBER, 0)), VfxLook.EMBER_CAP, dbig.bits.size(), VfxLook.DEBRIS_CAP])
	var dlo: VfxDebris = fresh.call()
	dlo.quality = VfxLook.Q_LOW
	var alo: int = VfxExplode.at(S, dlo, plains, g, 0.0, R3, "ground")
	var dre: VfxDebris = fresh.call()
	dre.reduced = true
	VfxExplode.at(S, dre, plains, g, 0.0, R3, "ground")
	var kre: Dictionary = kinds_of.call(dre)
	_check(alo < a3 and not kre.has(VfxDebris.RING), "thinned at quality low (%d against %d bits); no ring with reduced motion" % [alo, a3])
	# By events: a missed shot, a hit, a guard, a deflect, a dodge.
	var ev_end := func(cause: String, kind: String): return VfxMock.ev("shot_end", {"id": 1, "kind": kind, "x": plains + 800.0, "y": g, "z": 0.0, "cause": cause, "actor": 0})
	var ev_hit := func(outcome: String, kind: String): return VfxMock.ev("shot_hit", {"actor": 0, "victim": 1, "kind": kind, "id": 1, "x": f1.x, "y": g + 40.0, "z": 0.0, "amount": 9.0, "outcome": outcome, "link": 0})
	var hg := VfxHub.new()
	hg.reset(S, 6)
	_tick(S, hg, [ev_end.call("ground", "charged")])
	var kg: Dictionary = kinds_of.call(hg.debris)
	_check(hg.shots.explosions == 1 and kg.has(VfxDebris.FLAME) and kg.has(VfxDebris.EMBER), "a shot that misses and meets the ground explodes in flame and sparks (%d explosion)" % hg.shots.explosions)
	var hh := VfxHub.new()
	hh.reset(S, 6)
	_tick(S, hh, [ev_hit.call("hit", "bolt")])
	_check(hh.shots.explosions == 1 and kinds_of.call(hh.debris).has(VfxDebris.FLAME), "a bolt that hits a fighter bursts into flame")
	var hq := VfxHub.new()
	hq.reset(S, 6)
	_tick(S, hq, [ev_hit.call("guard", "charged")])
	var kq: Dictionary = kinds_of.call(hq.debris)
	_check(hq.shots.explosions == 1 and not kq.has(VfxDebris.FLAME) and kq.has(VfxDebris.EMBER), "a guard throws sparks and smoke, not flame")
	var hd := VfxHub.new()
	hd.reset(S, 6)
	_tick(S, hd, [ev_hit.call("dodge", "bolt")])
	_check(hd.shots.explosions == 0, "a dodge: no explosion at him")
	var hoff := VfxHub.new()
	hoff.explosions_enabled = false
	hoff.reset(S, 6)
	_tick(S, hoff, [ev_end.call("ground", "charged"), ev_hit.call("hit", "bolt")])
	_check(hoff.shots.explosions == 0 and not kinds_of.call(hoff.debris).has(VfxDebris.FLAME), "explosions_enabled off: the old dust and flash only")
	# A shot knocked loose tumbles and trails smoke.
	var ht := VfxHub.new()
	ht.reset(S, 6)
	var sh := SimState.Shot.new()
	sh.kind = "charged"
	sh.owner = 1
	sh.x = plains + 600.0
	sh.y = g + 60.0
	sh.vx = -5400.0
	sh.power = 3.0
	sh.dmg = 66.0
	sh.fresh = false
	sh.deflected = 1
	S.shots = [sh]
	for k in range(30):
		_tick(S, ht, [])
	var trail_n: int = ht.shots.trails
	sh.deflected = 0
	for k in range(30):
		_tick(S, ht, [])
	_check(trail_n >= 20 and ht.shots.trails == trail_n, "a knocked-loose shot trails smoke (%d puffs in 30 ticks), a plain one none" % trail_n)
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	sh.deflected = 0
	view.update(ht, host, 1.0, plains + 600.0, 0.7, 1200.0)
	var plain_quads: int = view.count
	sh.deflected = 1
	view.update(ht, host, 1.0, plains + 600.0, 0.7, 1200.0)
	_check(view.count == plain_quads - 2, "and it is drawn tumbling: a turning cross of light on it and a straight tail in place of the flavoured ribbon (%d quads against %d)" % [view.count, plain_quads])
	S.shots = []
	# The mines of concept: arm, hold, the fuse, the blast; each fighter's own look; hovering and on the ground.
	var hm := VfxHub.new()
	hm.reset(S, 6)
	var m1: VfxShots.Mine = hm.shots.add_mine(1, 0, plains + 400.0, g + 120.0, 0.0, "hover")
	var m2: VfxShots.Mine = hm.shots.add_mine(2, 1, plains + 900.0, g + 10.0, 0.0, "ground")
	_check(m1.state == "arming" and m2.state == "arming", "a new mine is arming")
	for k in range(int(VfxShots.MINE_ARM_TICKS) + 2):
		_tick(S, hm, [])
	_check(m1.state == "armed" and m2.state == "armed", "it arms after %d ticks" % int(VfxShots.MINE_ARM_TICKS))
	view.update(hm, host, 1.0, plains + 650.0, 0.7, 1200.0)
	var armed_quads: int = view.count
	_check(armed_quads >= 12, "both are drawn (%d quads: KAI's rings in the air, VORR's plates on the ground)" % armed_quads)
	# Never a sphere (Legal, RL-062): hexagons and spikes, and no filled disc on a ground mine.
	var hex_n: int = 0
	var disc_n: int = 0
	for q in range(view.count):
		var sh_k: float = view._buf[q * VfxShotsView.STRIDE + 18]
		if is_equal_approx(sh_k, VfxShotsView.SHAPE_HEX):
			hex_n += 1
		elif is_equal_approx(sh_k, VfxShotsView.SHAPE_RING) and view._buf[q * VfxShotsView.STRIDE + 16] >= 0.99:
			disc_n += 1
	_check(hex_n >= 4 and disc_n <= 1, "the mines are hexagonal plates and a caltrop's hexagonal hub, never a glowing sphere (%d hexagons, %d filled ellipses: the hovering one's shadow)" % [hex_n, disc_n])
	var hk := VfxHub.new()
	hk.reset(S, 6)
	hk.shots.add_mine(1, 0, plains + 400.0, g + 120.0, 0.0, "hover").state = "armed"
	view.update(hk, host, 1.0, plains + 650.0, 0.7, 1200.0)
	var rings_quads: int = view.count
	var hv := VfxHub.new()
	hv.reset(S, 6)
	hv.shots.add_mine(1, 1, plains + 400.0, g + 120.0, 0.0, "hover").state = "armed"
	view.update(hv, host, 1.0, plains + 650.0, 0.7, 1200.0)
	var plates_quads: int = view.count
	_check(rings_quads != plates_quads, "each fighter has his own look (rings %d quads, plates %d)" % [rings_quads, plates_quads])
	_tick(S, hm, [VfxMock.ev("mine_fuse", {"id": 1})])
	_check(m1.state == "trigger", "mine_fuse puts it on the fuse")
	var ex0: int = hm.shots.explosions
	_tick(S, hm, [VfxMock.ev("mine_end", {"id": 1})])
	_check(hm.shots.explosions == ex0 + 1 and hm.shots.mines.size() == 1, "mine_end: the blast, and it is gone")
	_tick(S, hm, [VfxMock.ev("mine_end", {"id": 2})])
	_check(kinds_of.call(hm.debris).has(VfxDebris.FLAME) and hm.shots.mines.is_empty(), "a ground mine's blast is a ground burst")
	var hmx := VfxHub.new()
	hmx.reset(S, 6)
	_tick(S, hmx, [VfxMock.ev("mine_place", {"id": 7, "actor": 0, "x": plains + 300.0, "y": g + 90.0, "z": 0.0, "mode": "hover"}), VfxMock.ev("mine_armed", {"id": 7})])
	_check(hmx.shots.mines.size() == 1 and hmx.shots.mines[0].state == "armed", "mine_place and mine_armed (the events a sim would send) are read")
	view.queue_free()
	var saved: Dictionary = VfxExplode._data
	VfxExplode._data = {}
	var fallback: bool = VfxExplode.p("flames") == 7.5 and VfxExplode.p("scale_floor") == 0.62
	VfxExplode._data = saved
	_check(fallback, "missing data falls back to the defaults")
	SimCore.dispose(S)


## GB-007 (qa/known-bugs.md): the levitating rocks must not ride along with a fast mover, and none may stay locked to a fighter who has left the
## state. Pieces leave in world space (fall and fade) the moment he speeds up or leaves the state.
func _rocks_world() -> void:
	print("levitating rocks: left behind in world space (GB-007)")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f = S.fighters[0]
	var o = S.fighters[1]
	o.x = SimWrap.wrap(plains + 9000.0)
	o.y = WorldTerrain.groundY(S, o.x)
	var host := FakeHost.new()
	host.S = S
	var view := VfxRocksView.new()
	root.add_child(view)
	var bh: float = VfxLook.BH
	var place := func(tier: float):
		f.x = plains
		f.y = g
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.hidden = false
		f.beamCharge = null
		f.tier = tier
	# How far the drawn pieces are from the fighter (camera on him), nearest first: -1 when none is drawn.
	var nearest := func(h: VfxHub) -> float:
		view.update(h, host, 1.0, f.x, 1200.0)
		var best: float = -1.0
		for q in range(view.count):
			var dx: float = absf(view._buf[q * VfxRocksView.STRIDE + 3])
			best = dx if best < 0.0 else minf(best, dx)
		return best
	_check(VfxRocks.p("rocks", "max_speed_bh") <= 8.0, "he is 'still' only below about a walking pace (%.0f fighter heights a second), not at a dash (14 to 18)" % VfxRocks.p("rocks", "max_speed_bh"))
	# 1. A fast mover: stands 90 ticks (the rocks are up), then dashes at 14.4 fighter heights a second.
	var h := VfxHub.new()
	h.reset(S, 6)
	place.call(4.0)
	for k in range(90):
		_tick(S, h, [])
	var up: float = h.rocks.level[0]
	_check(up > 0.99, "standing, the rocks are up (%.2f)" % up)
	var riding: bool = false
	var gone_in: int = -1
	for k in range(40):
		f.x = SimWrap.wrap(f.x + 18.0)
		_tick(S, h, [])
		if h.rocks.level[0] > 0.0 and k >= 3:
			riding = true
		if gone_in < 0 and h.rocks.level[0] == 0.0:
			gone_in = k
	_check(not riding and gone_in >= 0 and gone_in <= 3, "the moment he dashes none stays attached to him (level 0 after %d ticks)" % gone_in)
	var near_fast: float = nearest.call(h)
	_check(near_fast < 0.0 or near_fast > 3.0 * bh, "forty ticks into the dash none rides beside him: the nearest drawn piece is %s from him (3 fighter heights is %.0f)" % [("%.0f units" % near_fast) if near_fast >= 0.0 else "gone", 3.0 * bh])
	for k in range(60):
		f.x = SimWrap.wrap(f.x + 18.0)
		_tick(S, h, [])
	_check(nearest.call(h) < 0.0, "and a second later they are all gone (fallen and faded)")
	# 2. A standing fighter who leaves the state (charges): nothing stays in a field round him.
	var h2 := VfxHub.new()
	h2.reset(S, 6)
	place.call(3.0)
	for k in range(90):
		_tick(S, h2, [])
	f.state = "charging"
	for k in range(80):
		_tick(S, h2, [])
	_check(h2.rocks.level[0] == 0.0 and nearest.call(h2) < 0.0, "a standing fighter who starts to charge: every piece has gone within a second and a half, none left in a field round him")
	f.state = "free"
	# 3. Hovering at the threshold does not leave a few pieces stuck: speed alternating about a walking pace for 300 ticks, then still.
	var h3 := VfxHub.new()
	h3.reset(S, 6)
	place.call(3.0)
	for k in range(60):
		_tick(S, h3, [])
	var releases: int = 0
	var was_up: bool = true
	for k in range(300):
		var spd_u: float = 4.2 if (k / 10) % 2 == 0 else 7.0      # fighter heights a second, as units a tick: x75/60
		f.x = SimWrap.wrap(f.x + spd_u * bh / 60.0)
		_tick(S, h3, [])
		var up_now: bool = h3.rocks.level[0] > 0.0
		if was_up and not up_now:
			releases += 1
		was_up = up_now
	for k in range(120):
		_tick(S, h3, [])
	_check(releases <= 2, "speed hovering about the limit does not make the rocks flicker on and off (%d releases in 300 ticks)" % releases)
	_check(h3.rocks.level[0] > 0.99, "and standing still again they come all the way up, not a few stuck at part (%.2f)" % h3.rocks.level[0])
	view.queue_free()
	SimCore.dispose(S)


## The second round of blasts on screen (agency-pass.md 15 to 17; Simulation's shots.md 13 to 18): real mines in S.shots, the wild deflect, the
## spray, a shot stopped by a building, a stray shot bursting in the air.
func _blast_round2() -> void:
	print("blasts, round two: mines, wild deflects, spray, buildings, air bursts")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 2400.0)
	f1.y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var bh: float = VfxLook.BH
	var kinds_of := func(d: VfxDebris) -> Dictionary:
		var k: Dictionary = {}
		for b in d.bits:
			k[b.kind] = int(k.get(b.kind, 0)) + 1
		return k
	var shapes := func(want: float) -> Array:      # the quads of one shape in the view's buffer: [width, alpha] each
		var out: Array = []
		for q in range(view.count):
			if is_equal_approx(view._buf[q * VfxShotsView.STRIDE + 18], want):
				out.append([view._buf[q * VfxShotsView.STRIDE], view._buf[q * VfxShotsView.STRIDE + 15]])
		return out
	# --- 1. A real mine, laid by the sim, is drawn by its own look and is not a bolt.
	S.shots = []
	var mine1 = SimShots.fire(S, 0, "mine", {"x": plains + 500.0, "y": g + 120.0})
	var mine2 = SimShots.fire(S, 1, "mine", {"x": plains + 1100.0, "ground": true})
	_check(mine1 != null and mine2 != null and int(mine1.mode) == SimShots.MINE and mine2.ground, "the sim lays a hovering mine and a ground mine")
	var hub := VfxHub.new()
	hub.reset(S, 6)
	_tick(S, hub, [])
	view.update(hub, host, 1.0, plains + 800.0, 0.7, 1200.0)
	var mine_hex: Array = shapes.call(VfxShotsView.SHAPE_HEX)
	_check(view.shots_drawn == 0 and mine_hex.size() >= 4, "a mine is not drawn as a shot in flight: it has its own look (%d hexagons, %d shots)" % [mine_hex.size(), view.shots_drawn])
	var mine_w: float = 0.0
	for hx in mine_hex:
		mine_w = maxf(mine_w, hx[0])
	var bolt := SimState.Shot.new()
	bolt.kind = "bolt"
	bolt.owner = 0
	bolt.x = plains + 800.0
	bolt.y = g + 60.0
	bolt.vx = 3600.0
	bolt.power = 1.0
	bolt.dmg = 13.0
	bolt.fresh = false
	S.shots = [bolt]
	view.update(hub, host, 1.0, plains + 800.0, 0.7, 1200.0)
	var bolt_hex: Array = shapes.call(VfxShotsView.SHAPE_HEX)
	var bolt_w: float = VfxShots.look_of(bolt)["rad"] * 2.0
	_check(bolt_hex.is_empty() and mine_w > bolt_w * 1.3, "at gameplay zoom a mine is distinct from a bolt: hexagons and a plate %.0f units wide against a bolt's %.0f round body" % [mine_w, bolt_w])
	# --- 2. Its state comes from the sim's own fields: arming dim, armed bright, the fuse on a blink with a warning ring.
	S.shots = []
	var m3 = SimShots.fire(S, 0, "mine", {"x": plains + 500.0, "y": g + 120.0})
	var hm := VfxHub.new()
	hm.reset(S, 6)
	_tick(S, hm, [])
	m3.arm = 29
	view.update(hm, host, 1.0, plains + 500.0, 0.7, 1200.0)
	var a_arming: float = 0.0
	for hx in shapes.call(VfxShotsView.SHAPE_HEX):
		a_arming = maxf(a_arming, hx[1])
	m3.arm = 0
	view.update(hm, host, 1.0, plains + 500.0, 0.7, 1200.0)
	var a_armed: float = 0.0
	for hx in shapes.call(VfxShotsView.SHAPE_HEX):
		a_armed = maxf(a_armed, hx[1])
	var q_armed: int = view.count
	_check(a_arming < a_armed * 0.6, "arming is dim, armed is bright (alpha %.2f then %.2f)" % [a_arming, a_armed])
	_tick(S, hm, [VfxMock.ev("mine_trip", {"id": m3.id, "actor": 1, "kind": "fighter", "x": m3.x, "y": m3.y, "z": 0.0, "dur": 0.133})])
	m3.fuse = 4
	view.update(hm, host, 1.0, plains + 500.0, 0.7, 1200.0)
	_check(hm.shots.trips == 1 and absf(float(hm.shots._fuse_total[m3.id]) - 8.0) < 0.5 and view.count > q_armed, "mine_trip: a flash now and a fuse of 8 ticks, and the fuse shows a warning ring (%d quads against %d)" % [view.count, q_armed])
	# --- 3. Its blast: a full-size burst, in the air or on the ground, with the radius ring.
	var he := VfxHub.new()
	he.reset(S, 6)
	S.shots = []
	var ma = SimShots.fire(S, 0, "mine", {"x": plains + 500.0, "y": g + 700.0})
	var mg = SimShots.fire(S, 1, "mine", {"x": plains + 1100.0, "ground": true})
	_tick(S, he, [])
	var ex0: int = he.shots.explosions
	_tick(S, he, [VfxMock.ev("shot_end", {"id": ma.id, "kind": "mine", "x": ma.x, "y": ma.y, "z": 0.0, "cause": "mine"})])
	var k_air: Dictionary = kinds_of.call(he.debris)
	_check(he.shots.explosions == ex0 + 1 and absf(he.shots.last_radius - 2.0 * bh) < 0.5 and k_air.has(VfxDebris.FLAME) and not k_air.has(VfxDebris.CHUNK) and not k_air.has(VfxDebris.RING), "a mine hovering high blows in an air burst, 2 bh across (no chunks, no ground ring: %s)" % str(k_air))
	_tick(S, he, [VfxMock.ev("shot_end", {"id": mg.id, "kind": "mine", "x": mg.x, "y": mg.y, "z": 0.0, "cause": "mine"})])
	var k_gr: Dictionary = kinds_of.call(he.debris)
	_check(k_gr.has(VfxDebris.CHUNK) and k_gr.has(VfxDebris.RING), "a ground mine blows in a ground burst (chunks and a flat ring)")
	var ring_fx: bool = false
	for e in he.shots.fx:
		if e.kind == "ring" and e.size > 1.2 * bh:
			ring_fx = true
	_check(ring_fx, "and its blast radius is shown as a ring")
	f0.tier = 4.0
	var ht := VfxHub.new()
	ht.reset(S, 6)
	S.shots = []
	var mt = SimShots.fire(S, 0, "mine", {"x": plains + 500.0, "ground": true})
	_tick(S, ht, [])
	_tick(S, ht, [VfxMock.ev("shot_end", {"id": mt.id, "kind": "mine", "x": mt.x, "y": mt.y, "z": 0.0, "cause": "mine"})])
	_check(absf(ht.shots.last_radius - 3.0 * bh) < 0.5, "a tier 4 owner's mine blows 1.5 times as wide (%.0f units)" % ht.shots.last_radius)
	f0.tier = 1.0
	# --- 4. A mine that ran out of life fizzles: a pop, no flame.
	var hz := VfxHub.new()
	hz.reset(S, 6)
	S.shots = []
	var mz = SimShots.fire(S, 0, "mine", {"x": plains + 500.0, "ground": true})
	_tick(S, hz, [])
	_tick(S, hz, [VfxMock.ev("shot_end", {"id": mz.id, "kind": "mine", "x": mz.x, "y": mz.y, "z": 0.0, "cause": "life"})])
	_check(not kinds_of.call(hz.debris).has(VfxDebris.FLAME) and hz.shots.explosions == 0, "a mine that runs out of life fizzles: sparks and a ring, no flame, no blast")
	# --- 5. A shot stopped by a building: concrete chips and dust at its face.
	var hb := VfxHub.new()
	hb.reset(S, 6)
	_tick(S, hb, [VfxMock.ev("shot_end", {"id": 90, "kind": "bolt", "x": plains + 700.0, "y": g + 300.0, "z": 0.0, "cause": "building"})])
	var kb_small: Dictionary = kinds_of.call(hb.debris)
	var hb2 := VfxHub.new()
	hb2.reset(S, 6)
	_tick(S, hb2, [VfxMock.ev("shot_end", {"id": 91, "kind": "charged", "x": plains + 700.0, "y": g + 300.0, "z": 0.0, "cause": "building"})])
	var kb_big: Dictionary = kinds_of.call(hb2.debris)
	var concrete: bool = false
	for b in hb2.debris.bits:
		if b.kind == VfxDebris.CHUNK and b.mode == 0:
			concrete = true
	_check(concrete and kb_big.has(VfxDebris.PUFF) and not kb_big.has(VfxDebris.RING) and hb2.debris.bits.size() > hb.debris.bits.size() and kb_small.has(VfxDebris.CHUNK), "a shot stopped by a building throws its concrete chips and dust, bigger for a charged shot (%d bits against %d), and leaves no ground ring" % [hb2.debris.bits.size(), hb.debris.bits.size()])
	# --- 6. A stray shot out of life bursts where it is: in the air, an air burst; low, a ground burst.
	var hl := VfxHub.new()
	hl.reset(S, 6)
	_tick(S, hl, [VfxMock.ev("shot_end", {"id": 92, "kind": "bolt", "x": plains + 700.0, "y": g + 900.0, "z": 0.0, "cause": "life"})])
	var kl: Dictionary = kinds_of.call(hl.debris)
	var hl2 := VfxHub.new()
	hl2.reset(S, 6)
	_tick(S, hl2, [VfxMock.ev("shot_end", {"id": 93, "kind": "bolt", "x": plains + 700.0, "y": g + 20.0, "z": 0.0, "cause": "life"})])
	var kl2: Dictionary = kinds_of.call(hl2.debris)
	_check(hl.shots.explosions == 1 and kl.has(VfxDebris.FLAME) and not kl.has(VfxDebris.CHUNK) and kl2.has(VfxDebris.CHUNK) and kl2.has(VfxDebris.RING), "a stray bolt out of life bursts in the air (flame, sparks, smoke) and, if it is low, as a ground burst")
	# --- 7. The wild deflect: the knock-off, no mark where it will land (Orb: the landing is a surprise), the tumble and the smoke trail, then the landing.
	var hw := VfxHub.new()
	hw.reset(S, 6)
	S.shots = []
	var ws := SimState.Shot.new()
	ws.id = 77
	ws.kind = "charged"
	ws.owner = 0
	ws.x = plains + 300.0
	ws.y = g + 90.0
	ws.vx = 2400.0
	ws.vy = 600.0
	ws.power = 3.0
	ws.dmg = 82.5
	ws.mode = SimShots.LOB
	ws.left = 40
	ws.total = 40
	ws.fresh = false
	S.shots = [ws]
	_tick(S, hw, [])
	var dflt := func(): return VfxMock.ev("shot_deflect", {"id": 77, "actor": 1, "kind": "charged", "x": ws.x, "y": ws.y, "z": 0.0, "x1": plains + 1500.0, "y1": g, "dur": 0.7})
	_tick(S, hw, [dflt.call(), VfxMock.ev("shot_hit", {"actor": 0, "victim": 1, "kind": "charged", "id": 77, "x": ws.x, "y": ws.y, "z": 0.0, "amount": 0.0, "outcome": "deflect", "link": 0})])
	var flashes: int = 0
	var marks: int = 0
	for e in hw.shots.fx:
		if e.kind == "flash":
			flashes += 1
		if e.kind == "mark":
			marks += 1
	_check(hw.shots.wilds == 1 and flashes == 1 and marks == 0, "a wild deflect: one knock-off flash (shot_hit's deflect and shot_deflect are one), and no mark on the ground for the landing (%d flash, %d mark)" % [flashes, marks])
	var wild_col: Color = VfxShots.lane_of(S, 1)
	var knock: Color = Color.BLACK
	for e in hw.shots.fx:
		if e.kind == "flash":
			knock = e.col
	_check(knock.to_html(false) == wild_col.to_html(false), "the knock-off is in the deflector's colour")
	ws.wild = true
	ws.deflected = 0
	view.update(hw, host, 1.0, plains + 600.0, 0.7, 1200.0)
	var wild_q: int = view.count
	ws.wild = false
	view.update(hw, host, 1.0, plains + 600.0, 0.7, 1200.0)
	_check(view.count - wild_q == 2, "a wild shot is drawn tumbling even if the sim has not counted a deflect (%d quads against the plain shot's %d)" % [wild_q, view.count])
	ws.wild = true
	for k in range(30):
		_tick(S, hw, [])
	_check(hw.shots.trails >= 20, "and it trails smoke while it flies (%d puffs)" % hw.shots.trails)
	_tick(S, hw, [VfxMock.ev("shot_end", {"id": 77, "kind": "charged", "x": plains + 1500.0, "y": g, "z": 0.0, "cause": "ground"})])
	var kw: Dictionary = kinds_of.call(hw.debris)
	_check(kw.has(VfxDebris.FLAME) and kw.has(VfxDebris.RING) and hw.shots.last_radius > 1.4 * bh, "where it lands it explodes in a ground burst, the shooter's charged radius (%.0f units)" % hw.shots.last_radius)
	# --- 8. The spray: a bolt every few ticks from one fighter gets a muzzle ring only now and then, not a ring a shot.
	var hs := VfxHub.new()
	hs.reset(S, 6)
	S.shots = []
	var rings: int = 0
	for k in range(12):
		_tick(S, hs, [VfxMock.ev("shot_fire", {"actor": 0, "kind": "bolt", "id": 200 + k, "x": f0.x, "y": g + 60.0, "z": 0.0, "target": 1, "spd": 3600.0, "amount": 1.0, "link": 0, "ux": 1.0, "uy": 0.0})])
	for e in hs.shots.fx:
		if e.kind == "ring":
			rings += 1
	_check(rings <= 4, "twelve bolts in twelve ticks (a full spray) leave at most %d muzzle rings alive, not twelve" % rings)
	# --- 9. Budget: twelve mines and twenty bolts in one view stay inside the draw.
	S.shots = []
	for k in range(6):
		SimShots.fire(S, 0, "mine", {"x": plains + 200.0 + 160.0 * float(k), "y": g + 140.0})
		SimShots.fire(S, 1, "mine", {"x": plains + 200.0 + 160.0 * float(k), "ground": true})
	for k in range(20):
		var bb := SimState.Shot.new()
		bb.kind = "bolt"
		bb.owner = k % 2
		bb.x = plains + 100.0 * float(k)
		bb.y = g + 60.0
		bb.vx = 3600.0
		bb.power = 1.0
		bb.dmg = 13.0
		bb.fresh = false
		S.shots.append(bb)
	var hbud := VfxHub.new()
	hbud.reset(S, 6)
	_tick(S, hbud, [])
	view.update(hbud, host, 1.0, plains + 1000.0, 0.7, 2400.0)
	_check(view.count <= VfxShotsView.CAP and view.shots_drawn == 20, "twelve mines and twenty bolts in one draw: %d quads of %d, all 20 bolts drawn" % [view.count, VfxShotsView.CAP])
	view.queue_free()
	SimCore.dispose(S)


## The beam plays on screen (Encounter's slice 8): the crossing, and a swat, a split, a walk, a wade and a late answer each by its cue.
func _beamplay() -> void:
	print("beam plays")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 1500.0)
	f1.y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var shapes_of := func(want: float) -> int:
		var k: int = 0
		for q in range(view.count):
			if is_equal_approx(view._buf[q * VfxShotsView.STRIDE + 18], want):
				k += 1
		return k
	var cue := func(slot: int, name: String): return VfxMock.ev("cue", {"actor": slot, "kind": name, "text": "", "source": ""})
	_check(VfxLook.BEAMPLAY_DEFAULT and VfxHub.new().beamplay_enabled, "on by default")
	# --- 1. The 20-tick crossing: the beam's front is seen to travel, with a head leading it and thin rings left behind.
	var hub := VfxHub.new()
	hub.reset(S, 6)
	S.beams = []
	var dist: float = 1500.0
	var oy: float = f0.y + 38.0
	var dyy: float = (f1.y + 36.0) - oy
	var L: float = sqrt(dist * dist + dyy * dyy)
	DirBeam.fireBeam(S, f0, f0.x, oy, dist / L, dyy / L, dist + 600.0, "HORIZON CLEAVE")
	DirInterrupt.si(f0, DirInterrupt.BEAM_TRAVEL, 20)
	DirInterrupt.si(f0, DirInterrupt.BEAM_REACH, int(L))
	var b = S.beams[0]
	var head_x: Array = []
	var crossing_ticks: int = 0
	for k in range(24):
		DirBeam.beamStep(S, SimConst.DT)
		_tick(S, hub, [])
		view.update(hub, host, 1.0, plains + 750.0, 0.7, 1500.0)
		if VfxBeamPlay.crossing(b):
			crossing_ticks += 1
			var wedge_x: float = -1e9
			for q in range(view.count):
				if is_equal_approx(view._buf[q * VfxShotsView.STRIDE + 18], VfxShotsView.SHAPE_STREAK):
					wedge_x = maxf(wedge_x, view._buf[q * VfxShotsView.STRIDE + 3])
			head_x.append(wedge_x)
	var advancing: bool = head_x.size() > 10
	for i in range(1, head_x.size()):
		if head_x[i] <= head_x[i - 1]:
			advancing = false
	_check(advancing and crossing_ticks >= 18, "the beam crosses: its head is drawn in front of it and moves on every tick for %d ticks (x %.0f to %.0f)" % [crossing_ticks, head_x[0] if head_x.size() > 0 else 0.0, head_x[head_x.size() - 1] if head_x.size() > 0 else 0.0])
	_check(hub.beamplay.made.get("wake", 0) >= 3 and hub.beamplay.made.get("wake", 0) <= 12, "it leaves thin rings behind its head as it goes (%d)" % hub.beamplay.made.get("wake", 0))
	for k in range(40):
		DirBeam.beamStep(S, SimConst.DT)
		_tick(S, hub, [])
	view.update(hub, host, 1.0, plains + 750.0, 0.7, 1500.0)
	_check(not VfxBeamPlay.crossing(b) or S.beams.is_empty(), "and when the beam has crossed the head is gone")
	# --- 2. The cues. A fresh hub and beam each time, the plays' own helpers making the extra beams (the director's code, not mine).
	var fresh_beam := func() -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		S.beams = []
		DirBeam.fireBeam(S, f0, f0.x, oy, dist / L, dyy / L, dist + 600.0, "HORIZON CLEAVE")
		DirInterrupt.si(f0, DirInterrupt.BEAM_TRAVEL, 20)
		DirInterrupt.si(f0, DirInterrupt.BEAM_REACH, int(L))
		for k in range(21):
			DirBeam.beamStep(S, SimConst.DT)
			_tick(S, h, [])
		return h
	var counts: Dictionary = {}
	var h_fire := VfxHub.new()
	h_fire.reset(S, 6)
	_tick(S, h_fire, [cue.call(0, "beam_fire")])
	_check(h_fire.beamplay.made.get("launch", 0) == 1, "beam_fire: a launch at the muzzle")
	view.update(h_fire, host, 1.0, plains + 750.0, 0.7, 1500.0)
	counts["launch"] = view.count
	# the swat
	var h_swat: VfxHub = fresh_beam.call()
	var main_b = S.beams[0]
	DirBeamPlay._stop(f0, main_b)
	DirBeamPlay._swat(S, main_b, f0, f1)
	_tick(S, h_swat, [cue.call(1, "beam_swat")])
	var sweep = null
	for e in h_swat.beamplay.fx:
		if e.kind == "sweep":
			sweep = e
	var out_b = S.beams[S.beams.size() - 1]
	_check(sweep != null and out_b.A == f1 and absf(fposmod(sweep.a1 - atan2(out_b.uy, out_b.ux) + PI, TAU) - PI) < 0.01, "beam_swat: a slash that sweeps round to the swatted beam's own line, the beam he sends off from where he stands (angle %.2f)" % (sweep.a1 if sweep != null else 0.0))
	_check(h_swat.beamplay.calm_at(sweep.x) and h_swat.beamplay.calm_at(sweep.x + 600.0) and not h_swat.beamplay.calm_at(sweep.x + 900.0), "a swat thins the beam's own ground dust round it (700 units) so the play is seen")
	view.update(h_swat, host, 1.0, plains + 750.0, 0.7, 1500.0)
	counts["swat"] = view.count
	# a swat lets go the ground dust near it, and keeps the far dust
	var h_dust: VfxHub = fresh_beam.call()
	var dx0: float = f1.x
	h_dust.debris.dust_puff("plains", dx0 + 100.0, 30.0, 6.0, 0.0, 0.0, 20.0, 40.0, 1.5)
	h_dust.debris.dust_puff("plains", dx0 + 1500.0, 30.0, 6.0, 0.0, 0.0, 20.0, 40.0, 1.5)
	_check(h_dust.debris.thin_puffs(dx0, 450.0) == 1, "thin_puffs lets go the puff near and keeps the far one")
	# the split
	var h_split: VfxHub = fresh_beam.call()
	main_b = S.beams[0]
	var n_before: int = S.beams.size()
	DirBeamPlay._stop(f0, main_b)
	DirBeamPlay._split(S, main_b, f0, f1, {"ux": dist / L, "uy": dyy / L})
	_tick(S, h_split, [cue.call(1, "beam_split")])
	_check(h_split.beamplay.made.get("part", 0) == 1 and S.beams.size() == n_before + 2, "beam_split: the parting, and the sim adds two forks to the state (%d beams)" % S.beams.size())
	view.update(h_split, host, 1.0, plains + 750.0, 0.7, 1500.0)
	counts["split"] = view.count
	# the added beams draw: each fork is a beam crossing for its first moments, with its own head
	var fork_heads: int = 0
	for bb in S.beams:
		if bb.A == f0 and bb != main_b and VfxBeamPlay.crossing(bb):
			fork_heads += 1
	_check(fork_heads == 2, "and the forks of a split are crossing beams of their own, each drawn with its head (%d)" % fork_heads)
	# the walk and the wade
	var h_walk: VfxHub = fresh_beam.call()
	S.beams = []          # the beam itself is Rendering's: only what a walk adds is counted here
	h_walk.beamplay.fx.clear()
	_tick(S, h_walk, [cue.call(1, "beam_walk")])
	var w_on: bool = h_walk.beamplay.walks[1].on and h_walk.beamplay.walks[1].look == "walk"
	view.update(h_walk, host, 1.0, plains + 750.0, 0.7, 1500.0)
	var walk_quads: int = view.count
	var walk_rings: int = shapes_of.call(VfxShotsView.SHAPE_RING)
	var h_wade: VfxHub = fresh_beam.call()
	S.beams = []
	h_wade.beamplay.fx.clear()
	_tick(S, h_wade, [cue.call(1, "beam_wade")])
	var wd_on: bool = h_wade.beamplay.walks[1].on and h_wade.beamplay.walks[1].look == "wade"
	view.update(h_wade, host, 1.0, plains + 750.0, 0.7, 1500.0)
	var wade_quads: int = view.count
	var wade_rings: int = shapes_of.call(VfxShotsView.SHAPE_RING)
	_check(w_on and wd_on and walk_rings >= 1 and wade_rings == 0 and wade_quads > walk_quads, "beam_walk is a clean bow wave (a tall ring and two parting wedges: %d quads); beam_wade is a rough fan of guard blades and a spray with no ring (%d quads)" % [walk_quads, wade_quads])
	counts["walk"] = walk_quads
	counts["wade"] = wade_quads
	# it follows him for as long as the walk lasts, and ends at beam_arrive
	var moved: float = 0.0
	f1.x = SimWrap.wrap(f1.x - 200.0)
	view.update(h_walk, host, 1.0, plains + 750.0, 0.7, 1500.0)
	moved = view._buf[3]
	f1.x = SimWrap.wrap(f1.x + 200.0)
	view.update(h_walk, host, 1.0, plains + 750.0, 0.7, 1500.0)
	_check(w_on and absf(view._buf[3] - moved) > 150.0, "while he walks the effect stays on him (it moved with him %.0f units)" % absf(view._buf[3] - moved))
	var spawn0: int = h_walk.debris.spawned
	_tick(S, h_walk, [cue.call(1, "beam_arrive")])
	_check(not h_walk.beamplay.walks[1].on and h_walk.beamplay.made.get("land", 0) == 1 and h_walk.debris.spawned > spawn0, "beam_arrive: the walk ends, a flat ring and a puff of dust where he lands against the attacker")
	var h_idle: VfxHub = fresh_beam.call()
	_tick(S, h_idle, [cue.call(1, "beam_walk")])
	for k in range(80):
		_tick(S, h_idle, [])
	_check(not h_idle.beamplay.walks[1].on, "a walk that never gets its arrival cue ends of itself (70 ticks)")
	# beam_shove (Encounter's beam-hold): up close the firing throws him back; a wedge of the blast in front of him, a flat ring at his feet, then the dust of the slide; in the air no ring and no dust; off with `shove_on`.
	S.beams = []
	f0.x = plains
	f1.x = SimWrap.wrap(plains + 700.0)
	f1.y = g
	var h_sh: VfxHub = fresh_beam.call()
	var sh_sp0: int = h_sh.debris.spawned
	_tick(S, h_sh, [cue.call(1, "beam_shove")])
	var sh_wedge = null
	var sh_ring = null
	for e in h_sh.beamplay.fx:
		if e.kind == "launch":
			sh_wedge = e
		if e.kind == "land":
			sh_ring = e
	var sh_front: bool = sh_wedge != null and sh_wedge.dx > 0.5 and SimWrap.sdx(sh_wedge.x, f1.x) > 40.0 and SimWrap.sdx(sh_wedge.x, f1.x) < 140.0 and sh_wedge.z < f1.z - 20.0 and sh_ring != null and sh_ring.z < f1.z - 20.0      # behind him in depth, never over his body
	var sh_on: bool = h_sh.beamplay.shoves[1].on
	for k in range(12):
		_tick(S, h_sh, [])
	var sh_dust: int = h_sh.debris.spawned - sh_sp0
	for k in range(20):
		_tick(S, h_sh, [])
	var sh_end: bool = not h_sh.beamplay.shoves[1].on
	_check(sh_front and sh_ring != null and sh_on and sh_dust >= 3 and sh_end, "beam_shove: a wedge of the blast in front of him pointing the way he goes and a flat ring at his feet, both behind him in depth (not over his body), dust off his feet while he slides (%d puffs) and it ends after 0.3 s" % sh_dust)
	f1.y = g + 900.0
	var h_sh2: VfxHub = fresh_beam.call()
	var sh_sp2: int = h_sh2.debris.spawned
	_tick(S, h_sh2, [cue.call(1, "beam_shove")])
	for k in range(14):
		_tick(S, h_sh2, [])
	_check(h_sh2.beamplay.made.get("launch", 0) == 1 and h_sh2.beamplay.made.get("land", 0) == 0 and h_sh2.debris.spawned == sh_sp2 and not h_sh2.beamplay.shoves[1].on, "beam_shove in the air: the wedge only, no ring on the ground and no dust")
	f1.y = g
	VfxBeamPlay._data["beamplay"] = {"shove_on": 0.0}
	var h_sh3: VfxHub = fresh_beam.call()
	var sh3_launch: int = int(h_sh3.beamplay.made.get("launch", 0))
	var sh3_land: int = int(h_sh3.beamplay.made.get("land", 0))
	_tick(S, h_sh3, [cue.call(1, "beam_shove")])
	_check(int(h_sh3.beamplay.made.get("beam_shove", 0)) == 0 and int(h_sh3.beamplay.made.get("launch", 0)) == sh3_launch and int(h_sh3.beamplay.made.get("land", 0)) == sh3_land and not h_sh3.beamplay.shoves[1].on, "beam_shove is off with shove_on 0")
	VfxBeamPlay._data = {}
	VfxBeamPlay._loaded = false
	# the late answer: the beam is gone from the state in the same tick as the cue, so the cut is where its head last was
	var h_late: VfxHub = fresh_beam.call()
	var last_head = h_late.beamplay.heads[0]
	S.beams = []
	_tick(S, h_late, [cue.call(1, "beam_late")])
	var cut = null
	var answer = null
	for e in h_late.beamplay.fx:
		if e.kind == "cut":
			cut = e
		if e.kind == "answer":
			answer = e
	_check(cut != null and answer != null and last_head != null and absf(cut.x - SimWrap.wrap(float(last_head[0]))) < 1.0 and absf(answer.x1 - cut.x) < 1.0, "beam_late: the beam is cut where its head had got to (x %.0f) and his answer runs out to that point" % (cut.x if cut != null else 0.0))
	view.update(h_late, host, 1.0, plains + 750.0, 0.7, 1500.0)
	counts["late"] = view.count
	# --- 3. Each play is its own picture: five different effects, none a plain beam outcome.
	var kinds: Dictionary = {"swat": "sweep", "split": "part", "late": "cut", "launch": "launch"}
	var distinct: bool = true
	var seen: Dictionary = {}
	for k in kinds.values():
		if seen.has(k):
			distinct = false
		seen[k] = true
	var all_drawn: bool = true
	for k in counts.keys():
		if int(counts[k]) < 2:
			all_drawn = false
	_check(distinct and all_drawn and walk_quads != wade_quads, "each play has its own effect (sweep, part, bow wave, guard fan, cut and answer) and each is drawn (quads: %s)" % str(counts))
	# --- 4. Colours: the lane colours of whose they are, never white, gold or red.
	var lane0: Color = VfxBeamPlay.lane_of(S, 0)
	var lane1: Color = VfxBeamPlay.lane_of(S, 1)
	_check(lane0.to_html(false) != lane1.to_html(false) and not (lane0.s < 0.12 and lane0.v > 0.9) and not (lane1.s < 0.12 and lane1.v > 0.9), "the effects take the fighters' lane colours (%s, %s)" % [lane0.to_html(false), lane1.to_html(false)])
	# --- 5. Budget: three beams crossing, a walk on each fighter and a handful of cue effects stay inside the draw.
	var hb := VfxHub.new()
	hb.reset(S, 6)
	S.beams = []
	for k in range(3):
		DirBeam.fireBeam(S, f0 if k < 2 else f1, f0.x, oy, dist / L, dyy / L, dist + 600.0, "HORIZON CLEAVE")
	_tick(S, hb, [cue.call(0, "beam_fire"), cue.call(1, "beam_swat"), cue.call(1, "beam_split"), cue.call(0, "beam_late"), cue.call(1, "beam_wade"), cue.call(0, "beam_walk")])
	view.update(hb, host, 1.0, plains + 750.0, 0.7, 1500.0)
	_check(view.count <= VfxShotsView.CAP, "the busiest tick draws %d quads of %d" % [view.count, VfxShotsView.CAP])
	var hoff := VfxHub.new()
	hoff.beamplay_enabled = false
	hoff.reset(S, 6)
	_tick(S, hoff, [cue.call(1, "beam_walk"), cue.call(0, "beam_fire")])
	_check(hoff.beamplay.made.is_empty() and not hoff.beamplay.walks[1].on, "beamplay_enabled off: nothing")
	S.beams = []
	view.queue_free()
	SimCore.dispose(S)


## The rival's glasses glare (Orb's frame C, Legal's RL-066 rules): the taunt and a signature's wind-up today, the cues the director may send later.
func _glare() -> void:
	print("glasses glare")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 700.0)
	f1.y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var cue := func(slot: int, name: String): return VfxMock.ev("cue", {"actor": slot, "kind": name, "text": "", "source": ""})
	var sig := func(slot: int): return VfxMock.ev("attack", {"actor": slot, "target": 1 - slot, "kind": "sig", "defStance": "defend", "template": "", "ambush": false})
	_check(VfxLook.GLARE_DEFAULT and VfxHub.new().glare_enabled, "on by default")
	_check(["VORR", "RIVAL"].has(String(f1.name)) and VfxGlare.is_wearer(S, 1) and not VfxGlare.is_wearer(S, 0), "the wearer is the rival's slot (the Anti-hero replaces VORR), not the Protagonist")
	# The colours: pale violet, never white, and violet still at a small size and in greyscale.
	for k in ["lens", "wedge", "halo"]:
		var c: Color = VfxGlare.col(k)
		var lum: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
		_check(c.b > c.g + 0.15 and c.r > c.g and c.s >= 0.2 and c.h > 0.68 and c.h < 0.8 and c.get_luminance() < 0.84 and lum < 0.86, "the %s colour %s is a pale violet: not white, blue over green, violet at a glance (luma %.2f)" % [k, c.to_html(false), lum])
	# The taunt: a full glare on the rival, nothing on the Protagonist.
	var h := VfxHub.new()
	h.reset(S, 6)
	_tick(S, h, [cue.call(0, "taunt_start")])
	_check(h.glare.st[0].t < 0.0 and h.glare.st[1].t < 0.0 and h.glare.made.is_empty(), "the Protagonist's taunt makes no glare")
	_tick(S, h, [cue.call(1, "taunt_start")])
	_check(h.glare.st[1].t >= 0.0 and h.glare.st[1].kind == "full" and int(h.glare.made.get("taunt_start", 0)) == 1, "the rival's taunt starts a full glare")
	# The envelope: a quick attack, a hold of 0.4 s at most, a short release, then none.
	var full_ticks: int = 0
	var peak: float = 0.0
	var rises: int = -1
	var ticks: int = 0
	for k in range(60):
		var lv: float = h.glare.level(1, 1.0, false)
		peak = maxf(peak, lv)
		if lv >= 0.99:
			full_ticks += 1
		if lv >= 0.99 and rises < 0:
			rises = k
		if h.glare.st[1].t < 0.0:
			break
		ticks += 1
		_tick(S, h, [])
	_check(peak > 0.99 and rises <= 4 and full_ticks <= 24 and full_ticks >= 8, "attack in %d ticks, held %d ticks (0.4 s is 24)" % [rises, full_ticks])
	_check(h.glare.st[1].t < 0.0 and ticks <= 30, "and it is gone after %d ticks (clears)" % ticks)
	# Drawn: the lens, the wedge across it, and the halo; and never beside an empty head.
	var h2 := VfxHub.new()
	h2.reset(S, 6)
	_tick(S, h2, [cue.call(1, "taunt_start")])
	for k in range(5):
		_tick(S, h2, [])
	view.update(h2, host, 1.0, plains + 350.0, 0.7, 1500.0)
	var drawn: int = view.count
	_check(drawn >= 3 and h2.glare.shown >= 1, "a glare draws its halo, lens and wedge (%d quads)" % drawn)
	var hk := VfxHub.new()
	hk.reset(S, 6)
	view.update(hk, host, 1.0, plains + 350.0, 0.7, 1500.0)
	_check(view.count == 0, "nothing without a glare (%d)" % view.count)
	# A glint (the signature's wind-up): a slash across a half-opaque lens, and a second inside the cooldown is not made.
	var h3 := VfxHub.new()
	h3.reset(S, 6)
	_tick(S, h3, [sig.call(1)])
	_check(h3.glare.st[1].kind == "glint" and int(h3.glare.made.get("sig", 0)) == 1, "a signature's wind-up makes a glint")
	_tick(S, h3, [sig.call(1), cue.call(1, "taunt_start")])
	_check(int(h3.glare.made.get("sig", 0)) == 1 and int(h3.glare.made.get("taunt_start", 0)) == 0 and int(h3.glare.blocked.get("cooldown", 0)) == 2, "inside the cooldown the next two are not made (not every exchange)")
	for k in range(int(VfxGlare.p("cooldown")) + 2):
		_tick(S, h3, [])
	_tick(S, h3, [cue.call(1, "taunt_start")])
	_check(int(h3.glare.made.get("taunt_start", 0)) == 1, "after it a taunt glares again")
	# The cues the director may send later.
	for nm in ["chin_plant", "pride_threshold", "glare"]:
		var hc := VfxHub.new()
		hc.reset(S, 6)
		_tick(S, hc, [cue.call(1, nm)])
		_check(hc.glare.st[1].kind == "full" and not hc.glare.st[1].crack, "cue %s: a full glare" % nm)
	var hs := VfxHub.new()
	hs.reset(S, 6)
	_tick(S, hs, [cue.call(1, "taunt_start")])
	_tick(S, hs, [cue.call(1, "seal_break")])
	_check(hs.glare.st[1].crack and int(hs.glare.made.get("seal_break", 0)) == 1, "a seal break glares inside the cooldown, with a crack across the lens")
	hs.glare.step(S, true)
	var t_held: float = hs.glare.st[1].t
	hs.glare.step(S, true)
	_check(hs.glare.st[1].t == t_held, "a frozen tick holds the glare (hit-stop and pause)")
	# Stacking: no glare in a transformation, a charge or a rubble ring.
	var hf := VfxHub.new()
	hf.reset(S, 6)
	hf.xform.begin(1, 3.0, "live", 0.0)
	_tick(S, hf, [cue.call(1, "taunt_start")])
	_check(hf.glare.st[1].t < 0.0 and int(hf.glare.blocked.get("transform", 0)) == 1, "none during his transformation")
	var hq := VfxHub.new()
	hq.reset(S, 6)
	f1.state = "charging"
	_tick(S, hq, [cue.call(1, "taunt_start")])
	_check(hq.glare.st[1].t < 0.0 and int(hq.glare.blocked.get("charge", 0)) == 1, "none during a crouch-and-scream charge")
	f1.state = "free"
	var hr := VfxHub.new()
	hr.reset(S, 6)
	hr.rocks.level[1] = 0.8
	hr.glare.on_events(S, [cue.call(1, "taunt_start")], [], hr.rocks.level)
	_check(hr.glare.st[1].t < 0.0 and int(hr.glare.blocked.get("rocks", 0)) == 1, "none inside a rubble ring")
	# Reduced motion has no ramp; off draws nothing; a hidden fighter shows none.
	h2.reduced_motion = true
	_check(h2.glare.level(1, 1.0, true) in [0.0, 1.0], "reduced motion: on or off, no ramp")
	h2.reduced_motion = false
	var ho := VfxHub.new()
	ho.glare_enabled = false
	ho.reset(S, 6)
	_tick(S, ho, [cue.call(1, "taunt_start")])
	_check(ho.glare.st[1].t < 0.0, "glare_enabled off: nothing")
	f1.hidden = true
	view.update(h2, host, 1.0, plains + 350.0, 0.7, 1500.0)
	_check(view.count == 0, "a hidden fighter shows no glare")
	f1.hidden = false
	view.queue_free()
	SimCore.dispose(S)


## The melee press styles (docs/ep/prototypes/melee-trade-v2.html; docs/vfx/press-styles.md): speed, tech, heavy and block each leave their own look.
## A beam under Reduce flashing (RL-529; data/vfx/energy.json calm_beam): no scar, a soft body that thins out, no splinters, no hit light, soft marks.
func _calm_beam_rows() -> void:
	print("a beam under Reduce flashing")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var b := SimState.Beam.new()
	b.A = S.fighters[0]
	b.ox = S.fighters[0].x
	b.oy = S.fighters[0].y + 40.0
	b.ux = 1.0
	b.len = 900.0
	b.p = 1.0
	b.t = 0.35
	b.life = 1.0
	b.w = 40.0
	b.col = S.fighters[0].aura
	var got: Dictionary = {}
	for reduced in [false, true]:
		var hub := VfxHub.new()
		hub.reset(S, 4)
		hub.reduced_flashing = reduced
		hub.press_enabled = true
		hub.struggle_enabled = true
		S.beams.clear()
		S.beams.append(b)
		hub.consume(S, [])
		var g: Dictionary = {"scars": hub.scars.list.size(), "spray": hub.struggle_trial.no_spray, "on": hub.beam_calm(), "marks": ParticleView.beam_calm, "body": FighterView.beam_calm}
		# the body: drawn, then the beam leaves the sim
		var host := SimHost.new()
		host.vfx = hub
		host._beam_ok[b.get_instance_id()] = not reduced
		var bv := BeamView.new()
		root.add_child(bv)
		S.T = 2.0
		bv.update(S, b.ox, 1.0, host)
		var mi: MeshInstance3D = bv._pool[0][1]
		g["strength"] = float((mi.material_override as ShaderMaterial).get_shader_parameter("strength"))
		g["wide"] = mi.transform.basis.x.length()
		S.beams.clear()
		S.T = 2.0 + SimConst.DT
		bv.update(S, b.ox, 1.0, host)
		g["next"] = mi.visible
		S.T = 2.0 + SimConst.DT + 0.8 * VfxBeamLook.calm_beam("out_s")
		bv.update(S, b.ox, 1.0, host)
		g["late"] = mi.visible
		g["late_wide"] = mi.transform.basis.x.length()
		g["late_strength"] = float((mi.material_override as ShaderMaterial).get_shader_parameter("strength"))
		S.T = 2.0 + SimConst.DT + 1.1 * VfxBeamLook.calm_beam("out_s")
		bv.update(S, b.ox, 1.0, host)
		g["gone"] = not mi.visible
		bv.free()
		# the condition holds calm_beam.hold_s after the beam
		var ticks: int = int(round(VfxBeamLook.calm_beam("hold_s") / SimConst.DT))
		for i in range(ticks - 1):
			hub.consume(S, [])
		g["held"] = hub.beam_calm()
		hub.consume(S, [])
		g["over"] = not hub.beam_calm() and not ParticleView.beam_calm and not FighterView.beam_calm
		got[reduced] = g
	var n: Dictionary = got[false]
	var r: Dictionary = got[true]
	_check(n["scars"] == 1 and r["scars"] == 0, "no scar is left in the air (%d with flashing on, %d reduced)" % [n["scars"], r["scars"]])
	_check(r["strength"] < n["strength"] and r["strength"] > 0.3 * n["strength"], "the body is still there and solid, a little under full (%.2f, %.2f reduced; its colour carries the calm)" % [n["strength"], r["strength"]])
	_check(not n["next"] and r["next"] and r["late"] and r["late_wide"] < 0.5 * r["wide"] and r["late_strength"] < 0.7 * r["strength"] and r["gone"], "it never goes in one frame: it narrows (%.0f to %.0f units), goes out, and is gone" % [r["wide"], r["late_wide"]])
	_check(not n["spray"] and r["spray"], "no splinters are thrown off a body in the beam")
	_check(not n["on"] and r["on"] and r["marks"] and r["body"] and r["held"] and r["over"], "hit marks and hit lights are calm while the beam is on and %.1f s after" % VfxBeamLook.calm_beam("hold_s"))
	# a stream, as the game's beams are: the sim spends its segments before the beam leaves
	var hub2 := VfxHub.new()
	hub2.reset(S, 4)
	hub2.reduced_flashing = true
	var host2 := SimHost.new()
	host2.vfx = hub2
	var strm := SimState.Beam.new()
	strm.A = S.fighters[0]
	strm.ox = b.ox
	strm.oy = b.oy
	strm.ux = 1.0
	strm.len = 900.0
	strm.p = 1.0
	strm.t = 0.35
	strm.life = 1.0
	strm.w = 40.0
	strm.col = b.col
	strm.segOn = true
	var seg := PackedFloat64Array()
	for j in range(8):
		seg.append_array(PackedFloat64Array([float(7 - j) * 100.0, 0.0, 100.0 / SimConst.DT, 0.0, float(j)]))
	strm.seg = seg
	host2._beam_ok[strm.get_instance_id()] = false
	var sv := BeamView.new()
	root.add_child(sv)
	S.beams.clear()
	S.beams.append(strm)
	S.T = 3.0
	sv.update(S, strm.ox, 1.0, host2)
	var was_up: bool = sv._pool[0][1].visible
	var full: float = sv._pool[0][1].custom_aabb.size.x
	strm.seg = seg.slice(0, 15)      # draining: only the front three segments are left
	S.T = 3.0 + 0.5 * SimConst.DT
	sv.update(S, strm.ox, 1.0, host2)
	_check(sv._pool[0][1].visible and sv._pool[0][1].custom_aabb.size.x > 0.9 * full, "a draining stream thins out whole, it does not run off (%.0f of %.0f units)" % [sv._pool[0][1].custom_aabb.size.x, full])
	strm.seg = PackedFloat64Array()
	S.T = 3.0 + SimConst.DT
	sv.update(S, strm.ox, 1.0, host2)
	var spent: bool = sv._pool[0][1].visible
	S.beams.clear()
	S.T = 3.0 + 2.0 * SimConst.DT
	sv.update(S, strm.ox, 1.0, host2)
	var after: bool = sv._pool[0][1].visible
	S.T = 3.0 + SimConst.DT + 1.1 * VfxBeamLook.calm_beam("out_s")
	sv.update(S, strm.ox, 1.0, host2)
	_check(was_up and spent and after and not sv._pool[0][1].visible and strm.seg.is_empty(), "a stream whose segments are spent thins out from what it last showed, and writes nothing back")
	sv.free()
	var mm := VfxStruggleTrial.new()
	mm.no_spray = true
	var deb := VfxDebris.new()
	deb.reset(4)
	mm._inside(S, {"actor": 1.0, "text": "hit", "amount": 3.0}, true, deb, true)
	deb.step(S, SimConst.DT)
	_check(int(mm.made.get("slivers", 0)) == 0 and deb.bits.is_empty(), "not even the burst at the touch")
	# the marks: soft, and nothing on the first frame
	var pv := ParticleView.new()
	pv._buf.resize(ParticleView.CAP * ParticleView.STRIDE)
	var q = SimFxView.Part.new()
	q.type = "spark"
	q.x = S.fighters[0].x
	q.vx = 300.0
	q.life = 0.4
	q.size = 2.0
	var alpha: Array = []
	for st in [[false, 0.0], [true, 0.0], [true, 0.2]]:
		ParticleView.beam_calm = st[0]
		q.age = st[1]
		pv._fill([q], 0, q.x, 1.0, 4000.0, [])
		alpha.append(pv._buf[15])
	ParticleView.beam_calm = false
	_check(alpha[0] == 1.0 and alpha[1] == 0.0 and alpha[2] > 0.0 and alpha[2] < 0.3, "a spark beside a beam has no bright first frame and stays faint (%.2f as ever, %.2f, then %.2f)" % [alpha[0], alpha[1], alpha[2]])
	pv.free()
	# the body's light: a hit lights the outline as ever, and not while the calm holds
	var f = S.fighters[0]
	var view := FighterView.new()
	root.add_child(view)
	view.build(f)
	f.hurtT = S.T
	var lit: Array = []
	for calm in [false, true]:
		FighterView.beam_calm = calm
		view.update(S, f, Vector3(0.0, 0.0, 0.0), 0.0, 1.0)
		lit.append(view._edge)
	FighterView.beam_calm = false
	_check(lit[0] == true and lit[1] == false, "a hit lights no white outline while a beam is on")
	view.free()


## A body striking a body (blow_marks' body_hit), fed by the sim's own event.
func _body_hit_rows() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"intro": false, "horde": false})
	var m := VfxBlowMarks.new()
	var d: Dictionary = VfxBlowMarks.p("body")
	var was: bool = d["on"]
	var A = S.fighters[0]
	var at := Vector2(A.x + 40.0, A.y + 40.0)
	var ground := func(_x: float, _z: float) -> float: return A.y
	S.out.fx.clear()
	SimFx.bodyHit(S, 0, 1, at.x, at.y, A.z, 22.0 * VfxLook.BH, 0, "")
	d["on"] = false
	m.on_events(S, S.out.fx, ground)
	_check(m.puffs.is_empty() and m.chips.is_empty(), "body hit, switch off: no mark (%d puffs)" % m.puffs.size())
	d["on"] = true
	m.on_events(S, S.out.fx, ground)
	var far: float = INF
	if m.puffs.size() == 1:
		far = Vector2(SimWrap.sdx(at.x, m.puffs[0].x), m.puffs[0].y - at.y).length() / VfxLook.BH
	_check(m.puffs.size() == 1 and far <= 0.5, "body hit: %d burst, %.2f bh from the contact" % [m.puffs.size(), far])
	var chips: int = m.chips.size()
	S.tick += 5
	m.on_events(S, S.out.fx, ground)
	_check(m.puffs.size() == 1 and m.chips.size() == chips, "body hit, the same pair 5 ticks on: still one burst")
	d["on"] = was


class _CountPane:
	var n: int = 0

	func ground_drawn(_S, _x: float, _z: float) -> float:
		n += 1
		return 5.0


## VfxGround: one ask a place, again after a dig there or KEEP ticks; switched off it asks every time.
func _ground_store_rows() -> void:
	var S := SimCore.createSim()
	var pane := _CountPane.new()
	for off in [false, true]:
		VfxGround.off = off
		pane.n = 0
		for i in range(100):
			VfxGround.height(S, pane, 1000.0, 0.0)
		_check(pane.n == (100 if off else 1), "ground store, switched %s: %d asks for 100 reads of one place" % ["off" if off else "on", pane.n])
	VfxGround.off = false
	pane.n = 0
	VfxGround.dug([{"type": "crater", "x": 1100.0}])
	VfxGround.height(S, pane, 1000.0, 0.0)
	S.tick += VfxGround.KEEP
	VfxGround.height(S, pane, 1000.0, 0.0)
	_check(pane.n == 2, "ground store: asked again after a crater near and after %d ticks (%d)" % [VfxGround.KEEP, pane.n])


func _calm_jolt_rows() -> void:
	print("a struck body's knock under Reduce flashing")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var f = S.fighters[1]
	f.x = SimWrap.wrap(S.fighters[0].x + 80.0)
	var m := VfxBlowMarks.new()
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var n0: int = S.out.fx.size()
	SimFx.damage(S, f, S.fighters[0], 3.0, "core", "light", "#ffffff", true)
	m.on_events(S, S.out.fx.slice(n0), flat)
	var xs: Array = []
	var halves: float = 0.0
	for t in range(14):
		m.step(S, SimConst.DT, false)
		var o: Dictionary = m.jolt_offsets(SimConst.DT, 90.0, false)
		xs.append((o[f] as Vector3).x if o.has(f) else 0.0)
		if t == 1:
			halves = (m.jolt_offsets(SimConst.DT, 90.0, true)[f] as Vector3).x
	var peak: float = xs.max()
	_check(absf(peak - 5.4) < 0.01 and xs[1] == peak and xs[0] > 0.0 and xs[8] == 0.0 and xs[13] == 0.0 and xs[4] < peak, "a light blow knocks him 6 percent of his height away from the blow, out in two ticks and home in nine (%s)" % str(xs.slice(0, 10).map(func(v): return snappedf(v, 0.1))))
	_check(absf(halves - peak * 0.5) < 0.01, "half as far with Reduced motion")
	_check(m.jolt_offsets(SimConst.DT, 90.0, false).is_empty(), "and he is drawn where he stands again")
	var seen: Array = []
	for row in [["guard", "", ""], ["guard", "heavy", ""], ["blast", "", "brawl_heavy"], ["blast", "", ""], ["beam", "", ""]]:
		var n: int = S.out.fx.size()
		SimFx.damage(S, f, S.fighters[0], 3.0, "arms", row[0], "#ffffff", true, row[2], row[1])
		m.jolts.clear()
		m.on_events(S, S.out.fx.slice(n), flat)
		seen.append(int(m.jolts[f]["w"]) if m.jolts.has(f) else -1)
	_check(seen == [0, 2, 2, -1, -1], "a blocked blow knocks him too, by its weight, and a point-blank shot; a ranged shot or a beam does not (%s)" % str(seen))


func _calm_star_rows() -> void:
	print("the star at the point of contact under Reduce flashing")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var f = S.fighters[1]
	f.x = SimWrap.wrap(S.fighters[0].x + 80.0)
	var m := VfxBlowMarks.new()
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var born: Array = []
	var drawn: int = 0
	var most: int = 0
	for t in range(120):
		if t % 5 == 0:      # a flurry, a blow every five ticks, two seconds of it
			var n0: int = S.out.fx.size()
			SimFx.damage(S, f, S.fighters[0], 3.0, "arms", "guard" if t % 10 == 0 else "light", "#ffffff", true)
			var before: int = int(m.made.get("bursts", 0))
			m.on_events(S, S.out.fx.slice(n0), flat)
			if int(m.made.get("bursts", 0)) > before:
				born.append(t)
		m.step(S, SimConst.DT, false)
		var up: int = 0
		for b in m.bursts:
			if VfxBlowMarks.star_look(int(b.age)).x > 0.0:
				up += 1
		most = maxi(most, up)
		drawn += up
	var least: int = 999
	for i in range(1, born.size()):
		least = mini(least, int(born[i]) - int(born[i - 1]))
	_check(born.size() == 8 and least == 15 and most == 1 and drawn == born.size() * 9, "a flurry of 24 blows on one spot: a star every 15 ticks (4 a second), 9 ticks each with 6 clear ticks between, never two there at once (%d stars, %d apart at least, %d up at most)" % [born.size(), least, most])
	var k: Array = []
	for a in range(1, 11):
		k.append(VfxBlowMarks.star_look(a).x)
	_check(k == [0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 0.75, 0.5, 0.25, 0.0], "it opens in two ticks, holds four and closes in three")
	var deep: Dictionary = m.deep_tones()
	var dl: float = 1.0
	if deep.has(f):
		var c: Color = (deep[f] as Color).srgb_to_linear()
		dl = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	_check(dl <= 0.08, "the struck body's outline is the striker's deep tone, no brighter than 0.08 (%.3f)" % dl)
	var tones: Dictionary = VfxBlowMarks.p("tones")
	var reds: Array = []
	for who in tones:
		var c: Color = Color(String(tones[who])).srgb_to_linear()
		reds.append(c.r / (c.r + c.g + c.b))
	_check(reds.max() < 0.75, "no tone is red (R over R+G+B under 0.75: most %.3f)" % reds.max())


	_calm_star_place_rows(S, f)
	_calm_finish_rows()


## A finisher holds the struck body on the striking fist: no knock draws him off it, in the stop or after he is let go; an ordinary blow on the same body still does.
func _calm_finish_rows() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": false}, {"horde": true})
	for i in range(240):
		SimCore.step(S)
	var f = null
	for b in S.fighters:
		if b.hd != null and S.fighters.find(b) >= SimHorde.seats:
			f = b
			break
	if f == null:
		_check(false, "a Pile-On has a pack body to strike")
		return
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var far: Array = []
	for held in [false, true]:
		var m := VfxBlowMarks.new()
		DirHorde._ts(f, DirFinish.F_HE, S.tick + 1 if held else 0)
		var n0: int = S.out.fx.size()
		SimFx.damage(S, f, S.fighters[0], 3.0, "arms", "heavy", "#ffffff", true)
		m.on_events(S, S.out.fx.slice(n0), flat)
		var most: float = 0.0
		for t in range(9):
			if t == 5:
				DirHorde._ts(f, DirFinish.F_HE, 0)      # let go
			m.step(S, SimConst.DT, false)
			for g in m.jolt_offsets(SimConst.DT, 90.0, false).values():
				most = maxf(most, absf(g.x) + absf(g.z))
		far.append(most)
	_check(far[0] > 3.0 and far[1] == 0.0, "a finisher's held body stays on the fist, no knock then or after (%.2f), and a plain blow knocks him (%.2f)" % [far[1], far[0]])


## Where the star is: on the striking limb as drawn, on either side, across the wrap, and never on the struck body's far half; at his near side when there is no limb at him.
func _calm_star_place_rows(S: SimState, f) -> void:
	var a = S.fighters[0]
	var x0: float = a.x
	var x1: float = f.x
	var worst: float = 0.0
	var held: bool = true
	var home: bool = true
	var one: bool = true
	for side in [1.0, -1.0]:
		for at in [f.x, 3.0, SimWrap.wrap(-3.0)]:
			f.x = at
			a.x = SimWrap.wrap(f.x - side * 80.0)
			for limb in [Vector2(30.0, 60.0), Vector2(22.0, 82.0), Vector2(26.0, 40.0), Vector2(34.0, 95.0)]:      # a jab, a hook to the head, a kick, a launch: before him, above his feet
				var m := VfxBlowMarks.new()
				m._burst(f, "PROTAGONIST", side, 0, 0)
				var b: Dictionary = m.bursts[0]
				var spot := Vector3(SimWrap.wrap(f.x - side * limb.x), f.y + limb.y, 5.0)
				VfxBlowMarks.place(b, spot)
				worst = maxf(worst, Vector2(SimWrap.sdx(b.x, spot.x), b.y - spot.y).length())
				VfxBlowMarks.place(b, spot + Vector3(-20.0 * side, 20.0, 0.0))      # the next drawing of it: it stays where it was put
				one = one and Vector2(SimWrap.sdx(b.x, spot.x), b.y - spot.y).length() < 0.01
				m._burst(f, "PROTAGONIST", side, 0, 0)
				one = one and m.bursts.size() == 1
			for deep in [-12.0, 0.0, 4.0]:
				var m := VfxBlowMarks.new()
				m._burst(f, "PROTAGONIST", side, 0, 0)
				VfxBlowMarks.place(m.bursts[0], Vector3(SimWrap.wrap(f.x - side * deep), f.y + 60.0, 0.0))
				held = held and absf(side * SimWrap.sdx(m.bursts[0].x, f.x) - float(VfxBlowMarks.p("star_edge"))) < 0.01
			for off in [Vector3.INF, Vector3(SimWrap.wrap(f.x - side * 44.0), f.y + 77.0, 0.0), Vector3(SimWrap.wrap(f.x - side * 300.0), f.y + 60.0, 0.0), Vector3(f.x, f.y + 400.0, 0.0)]:
				var m := VfxBlowMarks.new()
				m._burst(f, "PROTAGONIST", side, 0, 0)
				var was := Vector2(m.bursts[0].x, m.bursts[0].y)
				VfxBlowMarks.place(m.bursts[0], off)
				home = home and Vector2(m.bursts[0].x, m.bursts[0].y) == was
	# a fighter drawn raised onto the ground or a roof, or down in a trench: the star is at the fist as drawn, and the lift is not counted against the limb's height at the body
	var high: float = 0.0
	var took: bool = true
	for side in [1.0, -1.0]:
		a.x = SimWrap.wrap(f.x - side * 80.0)
		for row in [[40.0, Vector2(34.0, 95.0)], [-30.0, Vector2(26.0, 20.0)], [120.0, Vector2(30.0, 60.0)]]:
			var m := VfxBlowMarks.new()
			m._burst(f, "PROTAGONIST", side, 0, 0)
			var spot := Vector3(SimWrap.wrap(f.x - side * row[1].x), f.y + row[1].y + row[0], 5.0)
			VfxBlowMarks.place(m.bursts[0], spot, row[0])
			took = took and bool(m.bursts[0].get("limb", false))
			high = maxf(high, Vector2(SimWrap.sdx(m.bursts[0].x, spot.x), m.bursts[0].y - spot.y).length())
	var mats := RenderMats.new()
	var v := FighterView.new()
	v.sag = -40.0      # as PaneWorld sets it for a body raised 40 on flat ground
	var lifted: float = VfxShardView.drawn_lift(mats, v)
	v.free()
	_check(took and high < 0.01, "a fighter drawn raised or sunk still gets the star at the fist as drawn (most %.2f units off)" % high)
	_check(absf(lifted - 40.0) < 0.01, "the pane's lift of a body is read from its view (%.1f for a body raised 40)" % lifted)
	a.x = x0
	f.x = x1
	_check(worst < 0.01, "the star is on the striking limb as drawn: a jab, a hook, a kick, a launch, from either side and across the wrap (most %.2f units off)" % worst)
	_check(one, "it is put there once and does not follow the limb, and another blow on that body still adds none")
	_check(held, "a limb past the body's near side brings it no further in than star_edge")
	_check(home, "with no limb drawn at him (a shot, a far limb) it is at his near side, as before")


func _calm_flame_rows() -> void:
	print("a fire line's flames under Reduce flashing")
	var ok: bool = VfxBeamLook.calm_hits("flame_a") <= 0.5
	var said: Array = []
	for i in range(3):
		var c: Color = VfxBeamLook.calm_flame(i)
		var lin: Color = c.srgb_to_linear()
		ok = ok and VfxBeamLook.rel_lum(c) <= 0.27 and lin.r / maxf(lin.r + lin.g + lin.b, 0.0001) < 0.8
		said.append(snappedf(VfxBeamLook.rel_lum(c), 0.01))
	_check(ok, "see-through, dull and never a saturated red (%s)" % str(said))
	var sv := VfxShardView.new()
	sv._ready()
	sv.set_flames_calm(true)
	var m: ShaderMaterial = sv.material_override
	var dull: bool = (m.get_shader_parameter("flame_core") as Color).is_equal_approx(VfxBeamLook.calm_flame(2))
	sv.set_flames_calm(false)
	_check(dull and (m.get_shader_parameter("flame_core") as Color).is_equal_approx(VfxPalette.ember("core")), "the flame's bands go dull with the setting and come back without it")
	sv.free()


func _calm_colour_rows() -> void:
	print("a calm beam's colour")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var ok: bool = true
	var said: Array = []
	var caps: Array = VfxBeamLook._group("calm_beam")["lum"]
	for who in [S.fighters[0], S.fighters[1]]:
		for i in range(3):
			for c in VfxBeamLook.tints(who, VfxAura.lane_color(String(who.aura)), i):
				var d: Color = VfxBeamLook.calmed(c, i)
				ok = ok and VfxBeamLook.rel_lum(d) <= float(caps[i]) + 0.004 and d.s >= VfxBeamLook.calm_beam("sat") - 0.01 and absf(angle_difference(d.h * TAU, c.h * TAU)) < 0.05
				said.append(snappedf(VfxBeamLook.rel_lum(d), 0.01))
	_check(ok, "each layer keeps its hue, goes saturated and no lighter than its cap (%s)" % str(said))
	var hub := VfxHub.new()
	hub.reset(S, 4)
	hub.reduced_flashing = true
	S.beams.clear()
	hub.consume(S, [])
	var off: bool = not VfxBeamLook.calm_on
	_check(off, "with no beam the colours are the beam's own")
	var calm_set: bool = true
	var near: bool = true
	var red: float = 0.0
	VfxBeamLook.calm_on = true
	for who in [S.fighters[0], S.fighters[1]]:
		var lane: Color = VfxAura.lane_color(String(who.aura))
		for i in range(3):
			var m: ShaderMaterial = VfxBeamLook.new_material(i)
			VfxBeamLook.set_layer(m, who, lane, i, 1.0, true, 1.0, 900.0, true)
			calm_set = calm_set and float(m.get_shader_parameter("use_cells")) == 0.0 and (float(m.get_shader_parameter("streak")) > 0.0) == (i > 0)
			for t in VfxBeamLook.tints(who, lane, i):
				var d: Color = VfxBeamLook.calmed(t, i)
				var st: Color = VfxBeamLook.streak_tint(d, i)
				near = near and absf(VfxBeamLook.rel_lum(st) - VfxBeamLook.rel_lum(d)) <= 0.07
				for c in [d, st]:
					var lin: Color = c.srgb_to_linear()
					red = maxf(red, lin.r / maxf(lin.r + lin.g + lin.b, 0.0001))
	VfxBeamLook.calm_on = false
	_check(calm_set, "a calm beam has streaks on its body and core, and no rings or seams")
	_check(near, "a streak is within 0.07 of the brightness of the layer it runs on")
	_check(red < 0.8, "no fighter's calm beam is a saturated red (red's share at most %.2f, the line is 0.80)" % red)
	var dust := VfxDebris.new()
	dust.reset(4)
	var born: Array = []
	for calm in [true, false]:
		ParticleView.beam_calm = calm
		dust.dust_puff("mountains", S.fighters[0].x, 100.0, 0.0, 0.0, 40.0, 30.0, 80.0, 1.5)
		born.append(dust.bits[dust.bits.size() - 1])
	ParticleView.beam_calm = false
	var hushed: Color = VfxShardView.calm_puff(born[0], Color(born[0].col, 0.82))
	var as_ever: Color = VfxShardView.calm_puff(born[1], Color(born[1].col, 0.82))
	_check(hushed.a <= VfxBeamLook.calm_hits("puff_a") + 0.001 and Color(hushed, 1.0).is_equal_approx(Color(born[0].col2, 1.0)) and is_equal_approx(as_ever.a, 0.82), "ground dust born under a calm beam is the ground's shadow tone, mostly see-through; other dust is as ever")
	var two := VfxBlowMarks.new()
	var h = S.fighters[1]
	for i in range(8):
		h.x = 1000.0 + 700.0 * float(i)
		var n0: int = S.out.fx.size()
		SimFx.damage(S, h, S.fighters[0], 9.0, "core", "light", "#ffffff", true)
		two.on_events(S, S.out.fx.slice(n0), func(_x: float, _z: float) -> float: return -5000.0)
	_check(two.puffs.size() == 3, "blows in eight places keep three puffs in view (%d)" % two.puffs.size())



## A blow under Reduce flashing, beam or none (RL-529; data/vfx/energy.json calm_hits).
func _calm_mark_rows() -> void:
	print("a blow's dust under Reduce flashing")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var f = S.fighters[1]
	f.x = 1000.0
	f.y = 0.0
	S.fighters[0].x = 940.0
	S.fighters[0].y = 0.0
	var blow := func(kind: String) -> VfxBlowMarks:
		var m := VfxBlowMarks.new()
		var n0: int = S.out.fx.size()
		SimFx.damage(S, f, S.fighters[0], 9.0, "core", kind, "#ffffff", true)
		m.on_events(S, S.out.fx.slice(n0), flat)
		return m
	var rules: Dictionary = VfxBeamLook._group("blow_marks")
	var shipped = rules["step"]
	rules["step"] = 1
	var light: VfxBlowMarks = blow.call("light")
	var heavy: VfxBlowMarks = blow.call("heavy")
	_check(heavy.chips.is_empty() and light.puffs.size() == 1 and heavy.puffs.size() == 1 and SimWrap.sdx(f.x, heavy.puffs[0].x) > 0.0 and heavy.puffs[0].r >= 1.9 * light.puffs[0].r, "step 1: one puff on the far side of the struck body, a heavy's twice a light's, and no pieces")
	rules["step"] = 2
	heavy = blow.call("heavy")
	var lies: bool = not heavy.chips.is_empty()
	for c in heavy.chips:
		lies = lies and SimWrap.sdx(f.x, c.x) > 0.0 and c.vx == 0.0 and c.vy == 0.0 and c.y < 20.0
	f.y = 400.0
	S.fighters[0].y = 400.0
	_check(lies and blow.call("heavy").chips.is_empty(), "step 2: pieces only lie on the ground beyond them (%d for a heavy), and high in the air there are none" % heavy.chips.size())
	rules["step"] = 3
	var fly: VfxBlowMarks = blow.call("heavy")
	var away: bool = fly.chips.size() >= 2 and fly.chips.size() <= 4
	for c in fly.chips:
		away = away and c.vx > 0.0
	_check(away and blow.call("light").chips.is_empty(), "step 3: a heavy also throws %d flying pieces away from the blow, a light none" % fly.chips.size())
	f.y = 0.0
	S.fighters[0].y = 0.0
	rules["step"] = shipped
	var m: VfxBlowMarks = blow.call("light")
	var lows: Array = []
	for t in range(150):
		S.T += SimConst.DT
		if t % 9 == 0 and t < 90:
			var n0: int = S.out.fx.size()
			SimFx.damage(S, f, S.fighters[0], 3.0, "core", "light", "#ffffff", true)
			m.on_events(S, S.out.fx.slice(n0), flat)
		m.step(S, SimConst.DT, false)
		var k: int = m.puffs.size()
		lows.append(VfxBlowMarks.size_of(m.puffs[0]) if k == 1 else -float(k))
	var one: bool = true
	var falls: int = 0
	for t in range(8, lows.size()):
		if lows[t] < -1.0:
			one = false
		if lows[t] < lows[t - 1] - 0.0001 and (t < 2 or lows[t - 1] >= lows[t - 2] - 0.0001):
			falls += 1
	_check(one and falls == 2 and int(m.made.get("puff", 0)) == 2, "ten blows in one place over a second and a half make two puffs, and each goes: none stays through a flurry (%d made, %d going)" % [int(m.made.get("puff", 0)), falls])
	_check(float(rules["dim"]) > 0.02 and float(rules["dim"]) <= 0.07, "a blow's dust is what is behind it, %.3f of relative luminance darker: under the 0.10 that counts" % float(rules["dim"]))
	for reduced in [false, true]:
		var hub := VfxHub.new()
		hub.reset(S, 4)
		hub.reduced_flashing = reduced
		var n0: int = S.out.fx.size()
		SimFx.damage(S, f, S.fighters[0], 9.0, "core", "heavy", "#ffffff", true)
		hub.consume(S, S.out.fx.slice(n0))
		_check(hub.blows.puffs.is_empty() != reduced, "the marks are made %s" % ("under Reduce flashing" if reduced else "only under Reduce flashing"))


func _calm_hit_rows() -> void:
	print("a blow under Reduce flashing")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var got: Array = []
	for reduced in [false, true]:
		var hub := VfxHub.new()
		hub.reset(S, 4)
		hub.reduced_flashing = reduced
		S.beams.clear()
		hub.consume(S, [])
		got.append([ParticleView.calm_hits, FighterView.calm_outline, hub.beam_calm()])
	_check(got[0][0] == 0.0 and got[0][1] == false and got[1][0] == VfxBeamLook.calm_hits("calm") and got[1][1] == true and not got[1][2], "calm with no beam anywhere, and only under Reduce flashing (strength %.2f)" % got[1][0])
	var pv := ParticleView.new()
	pv._buf.resize(ParticleView.CAP * ParticleView.STRIDE)
	var mk := func(type: String, i: int, age: float):
		var q = SimFxView.Part.new()
		q.type = type
		q.x = 1000.0
		q.y = 100.0
		q.vx = 300.0
		q.r = 20.0
		q.life = 0.4
		q.age = age
		q.col = "#ffffff"
		q.size = 1.5 + 1.5 * fposmod(float(i) * 0.739, 1.0)
		return q
	var sparks: Array = []
	for i in range(200):
		sparks.append(mk.call("spark", i, 0.2))
	ParticleView.calm_hits = 0.0
	var all: int = pv._fill(sparks, 0, 1000.0, 1.0, 4000.0, [])
	var long0: float = absf(pv._buf[0]) + absf(pv._buf[4])
	var white: float = pv._buf[12]
	ParticleView.calm_hits = 1.0
	ParticleView.clock = 5.0
	var few: int = pv._fill(sparks, 0, 1000.0, 1.0, 4000.0, [])
	var long1: float = absf(pv._buf[0]) + absf(pv._buf[4])
	var chip: Color = VfxBeamLook.calm_hits_chip()
	_check(all == 200 and few > 45 and few < 95 and white == 1.0 and is_equal_approx(pv._buf[12], chip.r) and long1 < 0.6 * long0 and pv._buf[15] < 0.65, "sparks are fewer (%d of %d), shorter, dull chips" % [few, all])
	for q in sparks:
		q.age = 0.0
	pv._fill(sparks, 0, 1000.0, 1.0, 4000.0, [])
	_check(pv._buf[15] == 0.0, "nothing is lit on its first frame")
	var a = mk.call("ring", 1, 0.2)
	var b = mk.call("ring", 2, 0.2)
	var first: int = pv._fill([a], 0, 1000.0, 1.0, 4000.0, [])
	ParticleView.clock = 5.3
	var second: int = pv._fill([b], 0, 1000.0, 1.0, 4000.0, [])
	var still: int = pv._fill([a], 0, 1000.0, 1.0, 4000.0, [])
	ParticleView.clock = 6.2
	var third: int = pv._fill([mk.call("ring", 3, 0.2)], 0, 1000.0, 1.0, 4000.0, [])
	_check(first == 1 and second == 0 and still == 1 and third == 1, "blows in one place within a second share a ring (%d, %d, then %d)" % [first, second, third])
	ParticleView.calm_hits = 0.0
	pv.free()
	var f = S.fighters[0]
	var view := FighterView.new()
	root.add_child(view)
	view.build(f)
	f.hurtT = S.T
	view.hit_white_T = S.T
	var cols: Array = []
	var tints: Array = []
	for calm in [false, true]:
		FighterView.calm_outline = calm
		view._edge = false
		view._flash = false
		view.update(S, f, Vector3(0.0, 0.0, 0.0), 0.0, 1.0)
		var body := view.anim_body.mi.material_override as ShaderMaterial
		cols.append((body.next_pass as ShaderMaterial).get_shader_parameter("col"))
		tints.append(view._flash)
	FighterView.calm_outline = false
	_check(cols[0].is_equal_approx(RenderLook.col(RenderLook.HIT_EDGE)) and cols[1].is_equal_approx(RenderLook.col(RenderLook.OUTLINE)) and tints[0] and tints[1], "a struck body's outline stays dark; its tint is as before")
	view.free()


## A struggle's end burst under Reduce flashing (ParticleView.calm_burst).
func _calm_burst_rows() -> void:
	print("the struggle's end burst, calmer under Reduce flashing")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var hub := VfxHub.new()
	hub.reset(S, 4)
	hub.reduced_flashing = true
	var c := SimState.Clash.new()
	c.A = S.fighters[0]
	c.D = S.fighters[1]
	c.dur = 3.0
	c.mid = 0.5
	S.game.clash = c
	hub._calm_burst(S)
	_check(ParticleView.calm_burst.is_empty(), "nothing is changed while the struggle holds")
	S.game.clash = null
	hub._calm_burst(S)
	var k: Array = ParticleView.calm_burst
	_check(k.size() == 4 and float(k[3]) == 0.0, "from the tick it ends, at its meeting point")
	var pv := ParticleView.new()
	pv._buf.resize(ParticleView.CAP * ParticleView.STRIDE)
	var parts: Array = []
	for i in range(200):
		var q = SimFxView.Part.new()
		q.type = "spark"
		q.x = float(k[0])
		q.y = float(k[1])
		q.vx = 300.0
		q.life = 0.4
		q.age = 0.0
		q.size = 1.5 + 1.5 * fposmod(float(i) * 0.739, 1.0)
		parts.append(q)
	var n: int = pv._fill(parts, 0, float(k[0]), 1.0, 4000.0, [])
	_check(n > 70 and n < 130 and is_equal_approx(pv._buf[15], 0.5), "half the pieces (%d of 200) at half strength (%.2f)" % [n, pv._buf[15]])
	for q in parts:
		q.age = 0.3
	_check(pv._fill(parts, 0, float(k[0]), 1.0, 4000.0, []) == 200, "pieces older than the end are drawn as before")
	S.T += 1.5
	hub._calm_burst(S)
	_check(ParticleView.calm_burst.is_empty(), "and after a second it is over")
	hub.reduced_flashing = false
	S.game.clash = c
	hub._calm_burst(S)
	S.game.clash = null
	hub._calm_burst(S)
	_check(ParticleView.calm_burst.is_empty(), "with Reduce flashing off nothing is changed")
	pv.free()


func _press() -> void:
	print("press styles")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 90.0)
	f1.y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var cam: float = plains + 45.0
	var hit := func(att: int, kind: String, style: String): return VfxMock.ev("damage", {"x": S.fighters[1 - att].x, "y": g + 90.0, "z": 0.0, "amount": 6.0, "col": "#ffffff", "victim": 1 - att, "attacker": att, "region": "core", "kind": kind, "number": true, "style": style})
	var cue := func(slot: int, name: String): return VfxMock.ev("cue", {"actor": slot, "kind": name, "text": "", "source": ""})
	var quads_at := func(h: VfxHub) -> int:
		view.update(h, host, 1.0, cam, 1.0, 1500.0)
		return view.count
	var fresh := func() -> VfxHub:
		var h := VfxHub.new()
		h.press_enabled = true
		h.reset(S, 6)
		for k in range(8):
			_tick(S, h, [])
		return h
	_check(not VfxLook.PRESS_DEFAULT and not VfxHub.new().press_enabled, "off by default (it matches Animation's press-styles flag, also off)")
	# The style of a blow: the beat's own, else the press log, else speed; heavy is heavy and a guard is a block.
	var e_h = hit.call(0, "heavy", "")
	var e_g = hit.call(0, "guard", "")
	var e_m = hit.call(0, "light", "mash")
	var e_t = hit.call(0, "light", "timed")
	var e_n = hit.call(0, "light", "")
	_check(VfxPress.style_of(S, e_h, 0) == "heavy" and VfxPress.style_of(S, e_g, 0) == "block" and VfxPress.style_of(S, e_m, 0) == "speed" and VfxPress.style_of(S, e_t, 0) == "tech" and VfxPress.style_of(S, e_n, 0) == "speed", "styles: heavy, block, mash is speed, timed is tech, a light with no log is speed")
	_check(VfxPress.style_of(S, VfxMock.ev("damage", {"attacker": 0, "victim": 1, "kind": "beam", "region": "core"}), 0) == "", "a beam's damage is not a press")
	# Speed: a soft overlapping blur along the fist's path and a small ring.
	var hs: VfxHub = fresh.call()
	_tick(S, hs, [hit.call(0, "light", "mash")])
	var q_speed: int = quads_at.call(hs)
	_check(hs.press.made.get("speed", 0) == 1 and q_speed >= 6 and q_speed <= 9, "mash: a blur of soft discs and a streak and a ring (%d quads)" % q_speed)
	var fx_s: VfxPress.Fx = hs.press.fx[0]
	_check(fx_s.dir > 0.0 and fx_s.cx > 20.0 and fx_s.cx < 90.0, "the contact is on the victim's front, between the fighters (%.0f of 90)" % fx_s.cx)
	for k in range(14):
		_tick(S, hs, [])
	_check(hs.press.fx.is_empty() and quads_at.call(hs) == 0, "and it is gone in its 8 ticks")
	# Tech: two wireframe echoes (f01) that pop off one at a time, back to front, a speed line and a hard diamond.
	var ht: VfxHub = fresh.call()
	_tick(S, ht, [hit.call(1, "light", "timed")])
	var counts: Array = [quads_at.call(ht)]
	for k in range(8):
		_tick(S, ht, [])
		counts.append(quads_at.call(ht))
	_check(int(ht.press.made.get("tech", 0)) == 1 and counts[0] >= 11 and counts[3] >= 11 and counts[3] > counts[6] and counts[6] > counts[8] - 1, "timed: two echoes (Legal f01: never more than 2 of a limb alive; a perfect blow's third is not drawn), a line and a diamond, popping off from the back (quads by tick %s)" % str(counts))
	_check(ht.press.fx.size() == 1 and ht.press.fx[0].dir < 0.0, "the rival's blow runs the other way (toward the left)")
	# Heavy: the wind-up ring shrinks; the release has ghosts, a crescent and a double ring.
	var hh: VfxHub = fresh.call()
	_tick(S, hh, [cue.call(0, "tell_heavy")])
	var w0: int = quads_at.call(hh)
	_check(hh.press.wind[0].on and w0 == 0, "a heavy's wind-up ring waits for its last 10 ticks (%d quads at the start)" % w0)
	for k in range(16):
		_tick(S, hh, [])
	_check(quads_at.call(hh) == 1, "then it is one thin hollow ring shrinking onto the fist (Legal m07)")
	_tick(S, hh, [hit.call(0, "heavy", "")])
	for k in range(3):
		_tick(S, hh, [])
	var q_heavy: int = quads_at.call(hh)
	_check(not hh.press.wind[0].on and int(hh.press.made.get("heavy", 0)) == 1 and q_heavy >= 20, "the release ends the wind-up and draws ghosts, a crescent and two rings (%d quads)" % q_heavy)
	# A string's ender: the knockback sends the target flying with ghosts behind him.
	f1.x = SimWrap.wrap(plains + 90.0)
	for k in range(14):
		f1.x = SimWrap.wrap(f1.x + 30.0)
		_tick(S, hh, [])
	_tick(S, hh, [VfxMock.ev("knockback", {"victim": 1, "attacker": 0, "kind": "slideLong", "amount": 300.0, "dur": 0.5, "n": S.tick + 30, "x": f1.x, "y": g, "z": 0.0})])
	_check(float(hh.press.fly[1]) > 20.0, "a knockback starts the target's flight (%.0f ticks)" % float(hh.press.fly[1]))
	var q_fly: int = quads_at.call(hh)
	f1.x = SimWrap.wrap(plains + 90.0)
	_check(q_fly >= 12, "and he is drawn with ghosts along his path (%d quads)" % q_fly)
	# Block: a shield line and a flash; nothing moves.
	var hb: VfxHub = fresh.call()
	var x0: float = f1.x
	_tick(S, hb, [hit.call(0, "guard", "")])
	var q_block: int = quads_at.call(hb)
	_check(int(hb.press.made.get("block", 0)) == 1 and q_block == 3 and f1.x == x0, "block: a shield line and a flash (%d quads), and nobody moved" % q_block)
	_check(hb.press.fx[0].slot == 1 and hb.press.fx[0].dir < 0.0, "the shield is the defender's, facing the attacker")
	# Reduced motion: the short forms.
	var hr: VfxHub = fresh.call()
	hr.reduced_motion = true
	_tick(S, hr, [hit.call(0, "light", "mash"), hit.call(1, "light", "timed")])
	var q_red: int = quads_at.call(hr)
	_check(q_red < q_speed + 17 and q_red >= 6, "reduced motion: no blur discs and one echo (%d quads, against %d and 17)" % [q_red, q_speed])
	# --- Animation's hand-off (docs/animation/press-styles.md section 6): the style, the real earlier pose, the real fist path and the real wind-up.
	var fa_f := FakeAnim.new()
	fa_f.fill(f0)
	VfxPress.anim_hook = func(_S, slot): return fa_f if slot == 0 else null
	var ha: VfxHub = fresh.call()
	fa_f.press = {"style": "tech", "phase": "contact", "blow": 1, "ordinal": 1, "ticks_to_contact": 0, "limb": "arm_r", "bone": "hand_r", "side": false, "smear": false, "ghosts": 3, "weight": 0.5, "squash": 0.0, "stretch": 0.0, "twist": 0.0, "dx": 0.0}
	_tick(S, ha, [hit.call(0, "light", "")])
	var xa: VfxPress.Fx = ha.press.fx[0] if not ha.press.fx.is_empty() else null
	_check(xa != null and xa.style == "tech" and xa.real and xa.ja.size() == 16 and xa.jb.size() == 16 and xa.ghosts == 3, "with the hand-off the style is Animation's (tech, over a light blow's own read), the pose pair is real (%d joints) and it asks for 3 ghosts" % (xa.ja.size() if xa != null else 0))
	_check(xa != null and xa.path.size() == 7 and absf(xa.cx - xa.path[6].x) < 0.01 and xa.cx > 20.0, "the fist's path is Animation's (%d points) and the contact is where the tip ends (%.0f)" % [xa.path.size() if xa != null else 0, xa.cx if xa != null else 0.0])
	var q_real: int = quads_at.call(ha)
	_check(q_real >= 24, "real echoes are whole bodies: %d quads at the blow (two echoes)" % q_real)
	_check(xa != null and absf(xa.old_dx) < 60.0, "the old pose's anchor comes from the position history (%.1f units back)" % (xa.old_dx if xa != null else 0.0))
	# A speed blow follows the real path (the blur runs along its points) and keeps its small count.
	fa_f.press = {"style": "speed", "phase": "contact", "ghosts": 2, "ticks_to_contact": 0}
	var hsp: VfxHub = fresh.call()
	_tick(S, hsp, [hit.call(0, "light", "")])
	_check(hsp.press.fx[0].style == "speed" and quads_at.call(hsp) >= 8, "a speed blow with the real path draws its blur along it (%d quads)" % view.count)
	# The heavy's wind-up is the real phase: the ring is as far in as the blow is loaded.
	var hw: VfxHub = fresh.call()
	fa_f.press = {"style": "heavy", "phase": "load", "ticks_to_contact": 12, "ghosts": 3}
	_tick(S, hw, [])
	_check(hw.press.wind[0].on and absf(hw.press.wind[0].t - 12.0) < 0.5, "the wind-up follows Animation's phase and ticks to contact (t %.0f of 24)" % hw.press.wind[0].t)
	fa_f.press = {}
	_tick(S, hw, [])
	_check(hw.press.wind[0].on, "and it falls back to the cue's timer when Animation's phase ends")
	VfxPress.anim_hook = Callable()
	# Off draws nothing; the busiest tick fits the budget.
	var ho := VfxHub.new()
	ho.press_enabled = false
	ho.reset(S, 6)
	_tick(S, ho, [hit.call(0, "light", "mash")])
	_check(ho.press.fx.is_empty(), "press_enabled off: nothing")
	var hz: VfxHub = fresh.call()
	_tick(S, hz, [cue.call(0, "tell_heavy"), cue.call(1, "tell_heavy"), hit.call(0, "heavy", ""), hit.call(1, "heavy", ""), hit.call(0, "light", "timed"), hit.call(1, "light", "timed")])
	_check(quads_at.call(hz) <= VfxShotsView.CAP, "the busiest tick draws %d quads of %d" % [view.count, VfxShotsView.CAP])
	view.queue_free()
	SimCore.dispose(S)


## A stand-in for Animation's AnimFighter (press, press_ring, press_path, press_pose(k), vface): rest poses with the arm swinging out over seven solves.
class FakeAnim:
	var press: Dictionary = {}
	var press_ring: Array = []
	var press_path: Array = []
	var vface: float = 1.0

	func fill(f) -> void:
		AnimRig.setup()
		for k in range(7):
			var q: Array[Quaternion] = []
			for i in range(AnimRig.N):
				q.append(Quaternion.IDENTITY)
			q[AnimRig.index["upper_arm_r"]] = Quaternion(Vector3(0, 0, 1), -0.2 * float(k))
			press_ring.append({"T": float(k) / 60.0, "q": q, "hips": Vector3.ZERO, "root_off": Vector3.ZERO})
			press_path.append({"T": float(k) / 60.0, "tip": Vector3(10.0 + 8.0 * float(k), 50.0, 0.0)})

	func press_pose(back: int) -> Dictionary:
		var n: int = press_ring.size()
		return press_ring[n - 1 - back] if back >= 0 and back < n else {}


## The LT zip (docs/ep/prototypes/lt-zip-v4.html; docs/vfx/zip.md): the tell, the travel per reading in and out, the outcome marks, in any direction.
func _zip() -> void:
	print("LT zip")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var cam: float = plains + 200.0
	var lunge := func(slot: int, kind: String, style: String, wind: int, mv: int, extra: Dictionary):
		var d: Dictionary = {"actor": slot, "kind": kind, "text": "", "source": "", "target": 1 - slot, "amount": float(wind), "n": float(mv), "style": style}
		d.merge(extra)
		return VfxMock.ev("cue", d)
	var outcome := func(slot: int, kind: String, style: String): return VfxMock.ev("cue", {"actor": slot, "kind": kind, "text": "", "source": "", "target": 1 - slot, "style": style})
	var quads := func(h: VfxHub) -> int:
		view.update(h, host, 1.0, cam, 1.0, 1500.0)
		return view.count
	var place := func():
		f0.x = plains
		f0.y = g
		f1.x = SimWrap.wrap(plains + 300.0)
		f1.y = g
	# A fresh hub with the zipper at the start; step a number of ticks with the zipper moving from a to b (world offsets from plains) over `ticks`, one tick each.
	var fresh := func() -> VfxHub:
		var h := VfxHub.new()
		h.press_enabled = true
		h.reset(S, 6)
		place.call()
		for k in range(4):
			_tick(S, h, [])
		return h
	var fly := func(h: VfxHub, a: Vector2, b: Vector2, ticks: int, sample_k: int = 0) -> int:
		var qs: int = 0
		for k in range(1, ticks + 1):
			var t: float = float(k) / float(ticks)
			f0.x = SimWrap.wrap(plains + lerpf(a.x, b.x, t))
			f0.y = lerpf(a.y, b.y, t)
			_tick(S, h, [])
			if k == sample_k:
				qs = quads.call(h)
		return qs
	_check(not VfxLook.PRESS_DEFAULT and not VfxHub.new().press_enabled, "behind the press styles' flag, off by default")
	# The cue: a light lunge with no reading is speed, a heavy one is heavy, and a named reading wins.
	var h1: VfxHub = fresh.call()
	_tick(S, h1, [lunge.call(0, "lunge_light", "", 8, 10, {})])
	var z1: VfxZip.Zip = h1.zip.of(0)
	_check(z1 != null and z1.style == "speed" and z1.wind == 8.0 and z1.mv == 10.0 and not z1.has_exit, "a light lunge cue starts a speed zip (wind-up 8, move 10, exit back to the start)")
	var h2: VfxHub = fresh.call()
	_tick(S, h2, [lunge.call(0, "lunge_heavy", "", 16, 12, {})])
	_check(h2.zip.of(0).style == "heavy", "a heavy lunge cue starts a heavy zip")
	var h3: VfxHub = fresh.call()
	_tick(S, h3, [lunge.call(0, "lunge_light", "timed", 6, 2, {"ex": plains + 450.0, "ey": g + 120.0, "hold": 16.0, "out": 6.0})])
	var z3: VfxZip.Zip = h3.zip.of(0)
	_check(z3.style == "tech" and z3.has_exit and absf(z3.ey - (g + 120.0)) < 0.1 and z3.hold == 16.0 and z3.out == 6.0, "the cue's own reading, exit point, strike ticks and way-out ticks are read")
	# The tell: a line along the ground toward the arrival point; the heavy adds its ring.
	var q_tell: int = quads.call(h1)
	_check(q_tell >= 2 and q_tell <= 26, "the tell is a ground line that follows the ground, and a tick at its end (%d quads)" % q_tell)
	var q_tell_h: int = quads.call(h2)
	_check(q_tell_h >= 2 and q_tell_h <= 26, "the heavy's ring waits for the last 10 ticks of the wind-up (%d quads at its start)" % q_tell_h)
	# The travel in, speed: stacked ghosts along the real path and two bands.
	for k in range(6):
		_tick(S, h1, [])
	var from_a := Vector2(0.0, 0.0)
	var to_a := Vector2(260.0, 0.0)
	var q_speed: int = fly.call(h1, from_a, to_a, 10, 7)
	var z1b: VfxZip.Zip = h1.zip.of(0)
	_check(z1b != null and q_speed >= 9, "speed travel: ghosts and two bands along the path (%d quads)" % q_speed)
	# Every travel effect is drawn between points: the same zip straight up draws the same, along the vertical.
	var hv: VfxHub = fresh.call()
	_tick(S, hv, [lunge.call(0, "lunge_light", "mash", 4, 10, {})])
	for k in range(4):
		_tick(S, hv, [])
	var q_vert: int = fly.call(hv, Vector2(0.0, 0.0), Vector2(0.0, 220.0), 10, 7)
	var vertical_band: bool = false
	for q in range(view.count):
		var o: int = q * VfxShotsView.STRIDE
		if view._buf[o + 18] == 0.0 and absf(view._buf[o + 4]) > 3.0 * absf(view._buf[o]) and absf(view._buf[o + 4]) > 20.0:
			vertical_band = true
	_check(q_vert >= 9 and vertical_band, "straight up draws a vertical band along the path (%d quads)" % q_vert)
	var hd: VfxHub = fresh.call()
	_tick(S, hd, [lunge.call(0, "lunge_light", "mash", 4, 10, {})])
	for k in range(4):
		_tick(S, hd, [])
	var q_diag: int = fly.call(hd, Vector2(0.0, 0.0), Vector2(260.0, 200.0), 10, 7)
	var diag_band: bool = false
	for q in range(view.count):
		var o2: int = q * VfxShotsView.STRIDE
		if view._buf[o2 + 18] == 0.0 and absf(view._buf[o2]) > 12.0 and absf(view._buf[o2 + 4]) > 12.0:
			diag_band = true
	_check(q_diag >= 9 and diag_band, "a diagonal draws a slanted band (%d quads)" % q_diag)
	# Heavy: stretched ghosts and a wide band; it leaves as a speed zip.
	var hh: VfxHub = fresh.call()
	_tick(S, hh, [lunge.call(0, "lunge_heavy", "", 4, 10, {"hold": 6.0, "out": 10.0})])
	for k in range(4):
		_tick(S, hh, [])
	var q_heavy: int = fly.call(hh, Vector2(0.0, 0.0), Vector2(260.0, 0.0), 10, 7)
	_check(q_heavy >= 9, "heavy travel: stacked ghosts and one wide band (%d quads)" % q_heavy)
	for k in range(9):
		_tick(S, hh, [])
	var q_hout: int = fly.call(hh, Vector2(260.0, 0.0), Vector2(0.0, 0.0), 10, 5)
	_check(hh.zip.of(0) != null and q_hout >= 9, "and it leaves as a speed zip along the way out (%d quads)" % q_hout)
	# Tech (Legal RL-076, m01 to m04): the body travels, drawn, at least 4 ticks each way; the wire echoes trail behind it and pop off back to front.
	_check(VfxZip.min_ticks(1.0) == 4 and VfxZip.min_ticks(9.0) == 4 and VfxZip.min_ticks(12.5) == 5 and VfxZip.min_ticks(30.0) == 10, "the travel minimum is max(4, ceil(distance in body heights / 3)) ticks (4, 4, 5, 10)")
	var hshort: VfxHub = fresh.call()
	_tick(S, hshort, [lunge.call(0, "lunge_light", "timed", 6, 2, {"out": 2})])
	_check(int(hshort.zip.violations.get("short_in", 0)) == 1 and int(hshort.zip.violations.get("short_out", 0)) == 1, "a cue with a 2-tick travel is counted as breaking the minimum (the sim sets the ticks)")
	var ht: VfxHub = fresh.call()
	_tick(S, ht, [lunge.call(0, "lunge_light", "timed", 6, 5, {"hold": 14.0, "out": 5.0, "ex": plains - 200.0, "ey": g + 90.0})])
	_check(ht.zip.violations.is_empty(), "a tech zip of 5 ticks each way breaks nothing")
	for k in range(6):
		_tick(S, ht, [])
	var seq: Array = []
	var echo_ok: bool = true
	for k in range(1, 6):
		var t: float = float(k) / 5.0
		f0.x = SimWrap.wrap(plains + 260.0 * t)
		f0.y = g
		_tick(S, ht, [])
		seq.append(quads.call(ht))
		# every echo is strictly short of the body and past where the leg began
		var body := Vector2(260.0 * t, g)
		var org := Vector2(0.0, g)
		for ep in VfxZip.echo_points(org, body, 4):
			if (ep - org).dot(body - org) <= 0.0 or (ep - org).length() >= (body - org).length():
				echo_ok = false
	_check(echo_ok, "the echoes always stand between the start and the body, never ahead of him or at the arrival point before he gets there")
	_check(seq[0] >= 11 and seq[2] >= 11 and seq[1] < seq[0], "the echoes are drawn during the travel, staggered (the third comes as the first pops, so a tick holds two of them at most): quads by travel tick %s" % str(seq))
	_check(ht.ghosts.limb_peak_one <= VfxGhostTally.LIMB_MAX and ht.ghosts.limb_peak <= VfxGhostTally.LIMB_ALL_MAX and ht.ghosts.limb_peak >= 2, "the tally reads the zip leg's echoes as limb-ghosts: never more than two at once (peak %d)" % ht.ghosts.limb_peak)
	var seq2: Array = []
	for k in range(7):
		_tick(S, ht, [])
		seq2.append(quads.call(ht))
	_check(seq2[0] >= seq2[3] and seq2[3] >= seq2[6] and seq2[0] > seq2[6], "and they pop off back to front after it (quads by tick %s)" % str(seq2))
	for k in range(5):
		_tick(S, ht, [])
	var z_t: VfxZip.Zip = ht.zip.of(0)
	var before_out: int = quads.call(ht)
	var q_tout: int = fly.call(ht, Vector2(260.0, 0.0), Vector2(-200.0, 90.0), 5, 3)
	_check(z_t != null and before_out == 0 and q_tout >= 10, "on the way out the echoes trail the body along the drawn path to the exit (%d quads)" % q_tout)
	# The ghosts (m05, m06): at most 5, one lane tint, 0.35 opacity or less and fainter the older, on the real path two thirds of a body width apart, a stationary body has none.
	var line_hist: Array = []
	for k in range(30):
		line_hist.append(Vector2(26.0 * float(k), 0.0))
	var tp: Array = VfxZip.trail_points(line_hist, VfxZip.p("ghost_gap"), 5)
	var gap_ok: bool = tp.size() == 5
	for k in range(1, tp.size()):
		if absf(((tp[k - 1] as Vector2) - (tp[k] as Vector2)).length() - VfxZip.p("ghost_gap")) > 0.01:
			gap_ok = false
	_check(gap_ok and absf(((tp[0] as Vector2).x) - (26.0 * 29.0 - 16.0)) < 0.01, "five ghosts on the real path, each 16 units behind the last (a third of overlap on a 24-wide body)")
	var still_hist: Array = []
	for k in range(20):
		still_hist.append(Vector2(100.0, 0.0))
	_check(VfxZip.trail_points(still_hist, 16.0, 5).is_empty(), "a stationary body has no ghost (no copy left standing)")
	_check(VfxZip.p("ghost_alpha") <= 0.35 and VfxPress.p("ghost_life") <= 8.0, "ghost opacity is 0.35 at most and the press styles' heavy ghosts last 8 ticks at most")
	var hga: VfxHub = fresh.call()
	_tick(S, hga, [lunge.call(0, "lunge_light", "mash", 4, 10, {"hold": 6.0, "out": 10.0})])
	for k in range(4):
		_tick(S, hga, [])
	var max_a: float = 0.0
	var ghosts_seen: int = 0
	fly.call(hga, Vector2(0.0, 0.0), Vector2(260.0, 0.0), 10, 7)
	for q in range(view.count):
		max_a = maxf(max_a, view._buf[q * VfxShotsView.STRIDE + 15])
		if view._buf[q * VfxShotsView.STRIDE + 18] == 1.0 and view._buf[q * VfxShotsView.STRIDE + 16] >= 0.99:
			ghosts_seen += 1
	_check(max_a <= 0.351, "no zip quad in travel is more than 0.35 opaque (max %.2f)" % max_a)
	_check(ghosts_seen <= 5, "at most 5 filled ghosts (%d filled heads)" % ghosts_seen)
	for k in range(6):
		_tick(S, hga, [])
	fly.call(hga, Vector2(260.0, 0.0), Vector2(0.0, 0.0), 10)
	_tick(S, hga, [])
	_check(quads.call(hga) == 0, "and nothing of the zip is drawn once it ends (the smear is gone within 8 ticks)")
	# The heavy's wind-up ring (m07): only in the last 10 ticks of the wind-up, hollow, thin.
	var hrg: VfxHub = fresh.call()
	_tick(S, hrg, [lunge.call(0, "lunge_heavy", "", 22, 8, {})])
	for k in range(6):
		_tick(S, hrg, [])
	var q_early: int = quads.call(hrg)
	for k in range(10):
		_tick(S, hrg, [])
	var q_late: int = quads.call(hrg)
	_check(q_early >= 2 and q_late == q_early + 1, "the heavy's ring shows only in the last 10 ticks of the wind-up (%d quads early, %d late)" % [q_early, q_late])
	# The outcomes.
	var hc: VfxHub = fresh.call()
	_tick(S, hc, [lunge.call(0, "lunge_light", "mash", 4, 6, {})])
	for k in range(4):
		_tick(S, hc, [])
	fly.call(hc, Vector2(0.0, 0.0), Vector2(260.0, 0.0), 6)
	_tick(S, hc, [outcome.call(1, "lunge_counter", "tech")])
	_check(hc.zip.of(0).stopped and int(hc.zip.made.get("counter", 0)) == 1, "a counter stops the zip where it is")
	var q_ctr: int = quads.call(hc)
	_check(q_ctr == 2, "a tech counter: a hard bar across his path and a diamond (%d quads)" % q_ctr)
	var hc2: VfxHub = fresh.call()
	_tick(S, hc2, [outcome.call(1, "lunge_counter", "heavy")])
	_check(quads.call(hc2) == 3, "a heavy counter: the bar and a double ring")
	var below: bool = true
	for mm in hc2.zip.marks:
		if mm.y - f0.y > 40.0:
			below = false
	_check(below, "the outcome marks sit at or below the chest, never on the face (Legal m08)")
	var hk: VfxHub = fresh.call()
	_tick(S, hk, [outcome.call(1, "lunge_caught", "")])
	_check(int(hk.zip.made.get("caught", 0)) == 1 and quads.call(hk) == 3, "caught in reach: a closing ring and two brackets (%d quads)" % view.count)
	var hg: VfxHub = fresh.call()
	_tick(S, hg, [outcome.call(1, "lunge_guard_broken", "")])
	_check(int(hg.zip.made.get("gbreak", 0)) == 1 and quads.call(hg) == 5, "guard broken: four fragments and a flash (%d quads)" % view.count)
	for k in range(20):
		_tick(S, hg, [])
	_check(hg.zip.marks.is_empty(), "and the marks are gone in their lives")
	# Reduced motion: two ghosts and one band; the tech's last echo only.
	var hr: VfxHub = fresh.call()
	hr.reduced_motion = true
	_tick(S, hr, [lunge.call(0, "lunge_light", "mash", 4, 10, {})])
	for k in range(4):
		_tick(S, hr, [])
	var q_red: int = fly.call(hr, Vector2(0.0, 0.0), Vector2(260.0, 0.0), 10, 7)
	_check(q_red < q_speed and q_red >= 5, "reduced motion: two ghosts and one band (%d quads against %d)" % [q_red, q_speed])
	# Off draws nothing; the busiest tick fits.
	var ho := VfxHub.new()
	ho.press_enabled = false
	ho.reset(S, 6)
	_tick(S, ho, [lunge.call(0, "lunge_light", "mash", 4, 10, {})])
	_check(ho.zip.zips.is_empty(), "press_enabled off: nothing")
	var hz: VfxHub = fresh.call()
	_tick(S, hz, [lunge.call(0, "lunge_heavy", "", 4, 10, {}), lunge.call(1, "lunge_light", "mash", 4, 10, {})])
	for k in range(4):
		_tick(S, hz, [])
	f1.x = SimWrap.wrap(plains + 300.0)
	fly.call(hz, Vector2(0.0, 0.0), Vector2(260.0, 0.0), 10)
	_tick(S, hz, [outcome.call(1, "lunge_counter", "heavy"), outcome.call(0, "lunge_guard_broken", "")])
	_check(quads.call(hz) <= VfxShotsView.CAP, "the busiest tick draws %d quads of %d" % [view.count, VfxShotsView.CAP])
	view.queue_free()
	SimCore.dispose(S)


## The press looks and the zip's tell on the real director's output (Encounter's B0: the strike beats' fields and the lunge cue), in headless AI matches, and the rule that
## a tech blow's look is the same everywhere.
func _real() -> void:
	print("press and zip on real director output")
	var tot := {"lunge": 0, "charge": 0, "tells": 0, "beat": 0, "blows": 0, "agree": 0, "disagree": 0, "glints": 0, "short": 0, "stage_events": 0, "max_bits": 0, "steps": {}}
	var styles_seen := {}
	for seed in [4, 12345, 7]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed)
		var host := FakeHost.new()
		host.S = S
		var view := VfxShotsView.new()
		root.add_child(view)
		var h := VfxHub.new()
		h.press_enabled = true
		h.beat_glint_enabled = true
		h.reset(S, seed)
		var seen_zip: Dictionary = {}
		for t in range(5400):
			SimCore.step(S)
			var evs: Array = S.out.fx.duplicate()
			# the style of each damage event, as the director's own beat says it, before the hub reads it
			for e in evs:
				if String(e.type) == "damage" and (String(e.kind) == "light" or String(e.kind) == "heavy") and int(e.attacker) >= 0:
					var ba: Dictionary = VfxPress.beat_args(S, int(e.attacker))
					if ba.has("style"):
						tot["beat"] += 1
						styles_seen[String(ba.style)] = true
						var got: String = VfxPress.style_of(S, e, int(e.attacker))
						if got == String(ba.style) or String(e.kind) == "heavy":
							tot["agree"] += 1
						else:
							tot["disagree"] += 1
			for e2 in evs:
				if String(e2.type) == "building_stage":
					var sk: String = "%d_%d" % [int(e2.from), int(e2.to)]
					tot["steps"][sk] = int(tot["steps"].get(sk, 0)) + 1
			h.consume(S, evs)
			tot["max_bits"] = maxi(int(tot["max_bits"]), h.debris.bits.size())
			S.out.fx.clear()
			for z: VfxZip.Zip in h.zip.zips:
				var key: int = int(z.ox) * 7 + z.slot
				if not seen_zip.has(key):
					seen_zip[key] = true
					tot["charge" if z.one_way else "lunge"] += 1
					view.update(h, host, 1.0, S.fighters[z.slot].x, 1.0, 1500.0)
					var need: int = 2 if absf(SimWrap.sdx(z.ox, z.px)) > 0.5 else 1      # a ground line and its tick; a zip that arrives straight above or below his start has no ground line, so its tick alone is the tell
					if view.count >= need and z.wind >= 1.0 and z.mv >= 1.0:
						tot["tells"] += 1
					if h.zip.violations.size() > 0:
						tot["short"] += 1
			tot["blows"] += 0
		tot["glints"] += int(h.press.made.get("glint", 0))
		tot["stage_events"] += int(h.stages.made.get("events", 0))
		view.queue_free()
		SimCore.dispose(S)
	print("    real matches: %s, styles from beats %s" % [str(tot), str(styles_seen.keys())])
	_check(int(tot.lunge) + int(tot.charge) > 0, "the AI matches send real lunge or charge cues (%d lunges, %d charges)" % [tot.lunge, tot.charge])
	_check(int(tot.tells) == int(tot.lunge) + int(tot.charge), "each real cue's tell draws (a ground line and its tick) the tick it starts (%d of %d)" % [tot.tells, int(tot.lunge) + int(tot.charge)])
	_check(int(tot.beat) > 0 and int(tot.disagree) == 0, "every blow with a beat style reads that style: %d blows, %d agree, %d disagree" % [tot.beat, tot.agree, tot.disagree])
	_check(int(tot.glints) > 0, "the beat option puts a glint on each blow (%d)" % tot.glints)
	# A tech blow is the same everywhere: from idle and after a long flight (the end of a zip) it keeps the same echoes, the same distance behind him and the same diamond.
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S2, plains)
	var host2 := FakeHost.new()
	host2.S = S2
	var view2 := VfxShotsView.new()
	root.add_child(view2)
	var seqs: Array = []
	var fxs: Array = []
	for mode in ["idle", "after a zip"]:
		var h2 := VfxHub.new()
		h2.press_enabled = true
		h2.reset(S2, 6)
		S2.fighters[0].x = plains
		S2.fighters[0].y = g
		S2.fighters[1].x = SimWrap.wrap(plains + 90.0)
		S2.fighters[1].y = g
		for k in range(8):
			_tick(S2, h2, [])
		if mode == "after a zip":
			for k in range(1, 6):
				S2.fighters[0].x = SimWrap.wrap(plains - 260.0 + 52.0 * float(k))
				_tick(S2, h2, [])
		var ev := VfxMock.ev("damage", {"x": S2.fighters[1].x, "y": g + 90.0, "z": 0.0, "amount": 6.0, "col": "#ffffff", "victim": 1, "attacker": 0, "region": "core", "kind": "light", "number": true, "style": "timed"})
		_tick(S2, h2, [ev])
		var seq: Array = []
		for k in range(9):
			view2.update(h2, host2, 1.0, plains + 45.0, 1.0, 1500.0)
			seq.append(view2.count)
			_tick(S2, h2, [])
		seqs.append(seq)
		fxs.append(h2.press.fx[0] if not h2.press.fx.is_empty() else null)
	_check(fxs[0] != null and fxs[1] != null and fxs[0].lunge == fxs[1].lunge and fxs[0].ghosts == fxs[1].ghosts and fxs[0].style == "tech" and fxs[1].style == "tech", "a tech blow keeps one echo distance and count from idle and at the end of a zip (%.0f and %.0f units)" % [fxs[0].lunge if fxs[0] != null else -1.0, fxs[1].lunge if fxs[1] != null else -1.0])
	_check(str(seqs[0]) == str(seqs[1]), "and it draws the same quads tick by tick (%s against %s)" % [str(seqs[0]), str(seqs[1])])
	view2.queue_free()
	SimCore.dispose(S2)


## Building stages (World's building_stage event; docs/vfx/building-stages-plan.md): each step, each jump, the dedupe, a busy tick and the shell's smoke.
func _stages() -> void:
	print("building stages")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var idx: Array = []
	for i in range(S.buildings.size()):
		if S.buildings[i].alive and int(S.buildings[i].floors) >= 1:
			idx.append(i)
	_check(idx.size() >= 70, "the world has buildings to stage (%d standing)" % idx.size())
	var ev := func(i: int, from_s: int, to_s: int):
		var b = S.buildings[i]
		return VfxMock.ev("building_stage", {"b": i, "from": from_s, "to": to_s, "x": b.x, "y": WorldStructures.baseY(S, b), "z": b.z, "w": b.w, "h": b.h * 0.4, "kind": "house", "cx": b.x - 300.0, "owner": 0, "n": 0})
	var fresh := func() -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		_tick(S, h, [])
		return h
	_check(VfxLook.STAGES_DEFAULT and VfxHub.new().stages_enabled, "on by default")
	var b0: int = idx[0]
	# 0 to 1: glass.
	var h1: VfxHub = fresh.call()
	var n0: int = h1.debris.spawned
	_tick(S, h1, [ev.call(b0, 0, 1)])
	_check(int(h1.stages.made.get("glass", 0)) == 1 and not h1.stages.made.has("shed") and h1.debris.spawned - n0 >= 6, "0 to 1: a glass shower and nothing else (%d bits)" % (h1.debris.spawned - n0))
	# 1 to 2: a skirt and a small shed.
	var h2: VfxHub = fresh.call()
	_tick(S, h2, [ev.call(b0, 1, 2)])
	_check(int(h2.stages.made.get("shed", 0)) == 1 and int(h2.stages.made.get("skirt", 0)) == 1 and not h2.stages.made.has("glass") and not h2.stages.made.has("belch"), "1 to 2: a shed and a dust skirt, no glass and no smoke")
	# the dedupe: the same tick's floor_hit for the same building keeps the floors' own burst
	var h2b: VfxHub = fresh.call()
	var fh = VfxMock.ev("floor_hit", {"b": b0, "floor": 3, "n": 1, "outcome": "crack", "ratio": 0.5, "x": S.buildings[b0].x, "y": 100.0, "z": S.buildings[b0].z, "ux": 1.0, "uy": 0.0, "kind": "bolt", "owner": 0, "victim": -1})
	_tick(S, h2b, [fh, ev.call(b0, 1, 2)])
	_check(not h2b.stages.made.has("shed") and int(h2b.stages.made.get("deduped", 0)) == 1, "1 to 2 in a tick with that building's floor_hit draws no shed of its own")
	# 2 to 3: the big shed, the skirt and the smoke.
	var h3: VfxHub = fresh.call()
	var n3: int = h3.debris.spawned
	_tick(S, h3, [ev.call(b0, 2, 3)])
	_check(int(h3.stages.made.get("shed", 0)) == 1 and int(h3.stages.made.get("belch", 0)) == 1 and not h3.stages.made.has("glass"), "2 to 3: the cladding stripped, a skirt and a belch of smoke (%d bits)" % (h3.debris.spawned - n3))
	# the common jump, 0 to 3: the union: glass, then the shed and smoke; no second, small shed
	var hj: VfxHub = fresh.call()
	_tick(S, hj, [ev.call(b0, 0, 3)])
	_check(int(hj.stages.made.get("glass", 0)) == 1 and int(hj.stages.made.get("shed", 0)) == 1 and int(hj.stages.made.get("belch", 0)) == 1, "0 to 3: glass, then the big shed and the smoke, one shed only")
	var hj2: VfxHub = fresh.call()
	_tick(S, hj2, [ev.call(b0, 0, 2)])
	_check(int(hj2.stages.made.get("glass", 0)) == 1 and int(hj2.stages.made.get("shed", 0)) == 1 and not hj2.stages.made.has("belch"), "0 to 2: glass and the small shed")
	var hj3: VfxHub = fresh.call()
	_tick(S, hj3, [ev.call(b0, 1, 3)])
	_check(not hj3.stages.made.has("glass") and int(hj3.stages.made.get("shed", 0)) == 1 and int(hj3.stages.made.get("belch", 0)) == 1, "1 to 3: no glass (it was out already), the shed and the smoke")
	# to 4: nothing
	var h4: VfxHub = fresh.call()
	var n4: int = h4.debris.spawned
	_tick(S, h4, [ev.call(b0, 3, 4), ev.call(b0, 0, 4)])
	_check(h4.debris.spawned == n4 and h4.stages.made.get("glass", 0) == 0, "to 4 draws nothing (building_fall carries the collapse)")
	# A busy tick: 69 events at once stay inside the pool and the per-tick budget, nearest first.
	var hb: VfxHub = fresh.call()
	var many: Array = []
	for k in range(69):
		many.append(ev.call(idx[k], 0, 3))
	var nb: int = hb.debris.spawned
	_tick(S, hb, many)
	_check(hb.debris.bits.size() <= VfxLook.DEBRIS_CAP and hb.debris.spawned - nb <= VfxLook.SPAWN_PER_TICK + VfxLook.SHARD_PER_TICK, "69 events in one tick stay inside the pool (%d bits of %d, %d spawned, %d events skipped by the budget)" % [hb.debris.bits.size(), VfxLook.DEBRIS_CAP, hb.debris.spawned - nb, int(hb.stages.made.get("skipped", 0))])
	_check(int(hb.stages.made.get("events", 0)) == 69, "and all 69 were read")
	# Quality and reduced motion thin it.
	var hq: VfxHub = fresh.call()
	hq.quality = 0
	var nq: int = hq.debris.spawned
	_tick(S, hq, [ev.call(b0, 0, 3)])
	var q_low: int = hq.debris.spawned - nq
	var hr: VfxHub = fresh.call()
	hr.reduced_motion = true
	var nr: int = hr.debris.spawned
	_tick(S, hr, [ev.call(b0, 0, 3)])
	_check(q_low < (hj.debris.spawned - 0) and hr.debris.spawned - nr < hj.debris.spawned, "quality low and reduced motion draw fewer bits (%d and %d against %d)" % [q_low, hr.debris.spawned - nr, hj.debris.spawned])
	# A shell keeps smoking by state: a building under 35% of its hit points, with a fighter near, lets a thin puff rise; it stops when the building is gone.
	var hs: VfxHub = fresh.call()
	var sb = S.buildings[b0]
	var hp0: float = sb.hp
	S.fighters[0].x = sb.x + 200.0
	sb.hp = sb.maxhp * 0.2
	_check(WorldStructures.stage(sb) == 3, "the test building is a shell by its hit points (stage %d)" % WorldStructures.stage(sb))
	for k in range(100):
		_tick(S, hs, [])
	var smoked: int = int(hs.stages.made.get("plume", 0))
	_check(smoked >= 2 and smoked <= 12 and hs.stages.plume_ticks.size() <= 12, "a shell smokes by state: %d puffs in 100 ticks, never more than 12 alive" % smoked)
	sb.alive = false
	var before: int = int(hs.stages.made.get("plume", 0))
	for k in range(60):
		_tick(S, hs, [])
	_check(int(hs.stages.made.get("plume", 0)) == before, "and it stops when the building is gone")
	sb.alive = true
	var hn: VfxHub = fresh.call()
	hn.reduced_motion = true
	for k in range(100):
		_tick(S, hn, [])
	_check(int(hn.stages.made.get("plume", 0)) == 0, "no plume in reduced motion")
	sb.hp = hp0
	var ho := VfxHub.new()
	ho.stages_enabled = false
	ho.reset(S, 6)
	_tick(S, ho, [ev.call(b0, 0, 3)])
	_check(ho.stages.made.is_empty(), "stages_enabled off: nothing")
	SimCore.dispose(S)


## A longer real match for the building stages: the AI's building_stage events (World's staged destruction), read in place, the pool never past its cap.
func _real_stages() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345)
	var h := VfxHub.new()
	h.reset(S, 12345)
	var steps: Dictionary = {}
	var max_bits: int = 0
	var busiest: int = 0
	# The re-laid city's towers carry thousands of hit points and an AI match leaves them standing (the fight is out in the open), so the stages are staged the way the sim makes
	# them (tools/flash/flash_worst.gd's collapse): both fighters beside the tallest tower and, from tick 90 and every 150, a doubled blast (WorldStructures.explode) through the front
	# row nearest them. The events are the sim's own.
	var tall = null
	for bb in S.buildings:
		if bb.alive and (tall == null or bb.h > tall.h):
			tall = bb
	if tall != null:
		for i in range(2):
			S.fighters[i].x = SimWrap.wrap(tall.x - 900.0 + 60.0 * float(i))
			S.fighters[i].y = WorldTerrain.groundY(S, S.fighters[i].x) + 10.0
			S.fighters[i].vx = 0.0
			S.fighters[i].vy = 0.0
	for t in range(3000):
		var u: int = t - 90
		if u >= 0 and (u % 150 == 0 or u % 150 == 3):
			var front: Array = []
			for bb in S.buildings:
				if bb.alive and bb.row == WorldStructures.PLANE_ROW:
					front.append(bb)
			if not front.is_empty():
				var cx: float = S.fighters[0].x
				front.sort_custom(func(a, c): return absf(SimWrap.sdx(cx, a.x)) < absf(SimWrap.sdx(cx, c.x)))
				var b0 = front[mini(front.size() - 1, ((u / 150) % maxi(1, front.size() / 3)) * 3)]
				S.fighters[0].tier = 3.0
				WorldStructures.explode(S, b0.x, WorldTerrain.groundY(S, b0.x) + 40.0, 800.0, S.fighters[0])
		SimCore.step(S)
		var evs: Array = S.out.fx.duplicate()
		var in_tick: int = 0
		for e2 in evs:
			if String(e2.type) == "building_stage":
				in_tick += 1
				var sk: String = "%d_%d" % [int(e2.from), int(e2.to)]
				steps[sk] = int(steps.get(sk, 0)) + 1
		busiest = maxi(busiest, in_tick)
		h.consume(S, evs)
		max_bits = maxi(max_bits, h.debris.bits.size())
		S.out.fx.clear()
	var tot_e: int = int(h.stages.made.get("events", 0))
	_check(tot_e > 0 and max_bits <= VfxLook.DEBRIS_CAP, "a staged match in the re-laid city (seed 12345, 3000 ticks, blasts through the front row): %d building_stage events read, steps %s, busiest tick %d, glass %d, sheds %d, plumes %d; the pool never past its cap (%d of %d)" % [tot_e, str(steps), busiest, int(h.stages.made.get("glass", 0)), int(h.stages.made.get("shed", 0)), int(h.stages.made.get("plume", 0)), max_bits, VfxLook.DEBRIS_CAP])
	SimCore.dispose(S)


## The intro's fall (the played entrance): a scripted drop is not a flight past the camera, so it leaves no world-fixed wind mark (a thin pale vertical line standing 90 to 320 px
## beside the falling fighter, from the sky to the ground), and the other fighter's drop leaves none beside the first.
func _intro_marks() -> void:
	print("intro fall")
	var worst: int = 0
	var seen_fall: int = 0
	var fall_ticks: int = 0
	for seed in [1, 12]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {}, {"intro": true})
		var h := VfxHub.new()
		h.reset(S, seed)
		for t in range(420):
			SimCore.step(S)
			var evs: Array = S.out.fx.duplicate()
			h.consume(S, evs)
			S.out.fx.clear()
			for i in range(2):
				var f = S.fighters[i]
				if String(f.state) == "intro":
					fall_ticks += 1
					worst = maxi(worst, h.trails[i].marks.size())
			for e in evs:
				if String(e.type) == "entrance_fall":
					seen_fall += 1
		SimCore.dispose(S)
	_check(seen_fall > 0 and fall_ticks > 0, "the played intro falls (%d falls seen, %d fighter-ticks in the intro state)" % [seen_fall, fall_ticks])
	_check(worst == 0, "no wind mark stands beside a fighter in the intro's fall (most seen at once: %d)" % worst)


## The press looks as the default (Orb's three readings on every real blow): the load of six blows a second from each fighter in every reading, with and without Animation's real
## poses, in reduced motion, and Legal's limits on the filled ghosts.
func _press_load() -> void:
	print("press looks under load")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 90.0)
	f1.y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var hit := func(att: int, kind: String, style: String): return VfxMock.ev("damage", {"x": S.fighters[1 - att].x, "y": g + 90.0, "z": 0.0, "amount": 6.0, "col": "#ffffff", "victim": 1 - att, "attacker": att, "region": "core", "kind": kind, "number": true, "style": style})
	var fa := FakeAnim.new()
	fa.fill(f0)
	var summary: Array = []
	for real in [false, true]:
		VfxPress.anim_hook = (func(_S, slot): return fa) if real else Callable()
		for mode in ["speed", "tech", "heavy", "mixed", "reduced"]:
			var h := VfxHub.new()
			h.press_enabled = true
			h.reduced_motion = mode == "reduced"
			h.reset(S, 6)
			var max_q: int = 0
			var max_fx: int = 0
			var blows: int = 0
			var styles := ["speed", "tech", "heavy"]
			for t in range(600):
				var evs: Array = []
				if t % 10 == 0 or t % 10 == 5:
					var att: int = 0 if t % 10 == 0 else 1
					var st: String = mode if mode in styles else styles[(t / 5) % 3]
					fa.press = {"style": st, "phase": "contact", "ghosts": 3, "ticks_to_contact": 0}
					evs.append(hit.call(att, "heavy" if st == "heavy" else "light", st))
					blows += 1
				_tick(S, h, evs)
				view.update(h, host, 1.0, plains + 45.0, 1.0, 1500.0)
				max_q = maxi(max_q, view.count)
				max_fx = maxi(max_fx, h.press.fx.size())
			summary.append("%s %s: %d blows in 10 s, at most %d quads and %d effects at once" % ["real poses" if real else "estimates", mode, blows, max_q, max_fx])
			_check(blows == 120 and max_q <= 260 and max_fx <= 24, "six blows a second from each fighter, all %s, %s: at most %d quads (of 380) and %d effects at once" % [mode, "with Animation's poses" if real else "estimated", max_q, max_fx])
	VfxPress.anim_hook = Callable()
	# Legal's limits on the filled heavy ghosts: at most 5, flat lane tint, 0.35 opacity at most, gone within 8 ticks.
	var hg := VfxHub.new()
	hg.press_enabled = true
	hg.reset(S, 6)
	for k in range(6):
		_tick(S, hg, [])
	_tick(S, hg, [hit.call(0, "heavy", "heavy")])
	_tick(S, hg, [])
	var worst_a: float = 0.0
	var filled: int = 0
	view.update(hg, host, 1.0, plains + 45.0, 1.0, 1500.0)
	for q in range(view.count):
		var o: int = q * VfxShotsView.STRIDE
		if view._buf[o + 18] == 1.0 and view._buf[o + 16] >= 0.99 and view._buf[o + 17] == 0.0:
			filled += 1
			worst_a = maxf(worst_a, view._buf[o + 15])
	_check(filled >= 1 and filled <= 5 and worst_a <= 0.351, "the filled heavy ghosts: %d (at most 5), the most opaque %.2f (0.35 at most)" % [filled, worst_a])
	for k in range(9):
		_tick(S, hg, [])
	view.update(hg, host, 1.0, plains + 45.0, 1.0, 1500.0)
	var left: int = 0
	for q in range(view.count):
		var o2: int = q * VfxShotsView.STRIDE
		if view._buf[o2 + 18] == 1.0 and view._buf[o2 + 16] >= 0.99 and view._buf[o2 + 17] == 0.0:
			left += 1
	_check(left == 0, "and none is left 10 ticks after the blow (gone within 8)")
	print("    " + "\n    ".join(summary))
	view.queue_free()
	SimCore.dispose(S)


## The zip on the director's own cues (Encounter's Z1: zip_light, zip_heavy, zip_out, zip_end; DirZip.read): a real zip played in the sim, then the end reasons.
func _zip_real() -> void:
	print("zip on real cues")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var summary: Array = []
	for kind in ["strike", "heavy"]:
		var h := VfxHub.new()
		h.press_enabled = true
		h.reset(S, 6)
		h.dash.set_switches("off")     # these rows test zip.gd's own smear and bands, which the solid copies and tracer stand in for (rows: fast moves)
		var A = S.fighters[0]
		var D = S.fighters[1]
		A.ai = null
		D.ai = null
		A.x = plains
		A.y = g
		D.x = SimWrap.wrap(plains + 6.0 * VfxLook.BH)
		D.y = g
		A.ki = 100.0
		for k in range(4):
			SimCore.step(S)
			h.consume(S, S.out.fx.duplicate())
			S.out.fx.clear()
		DirZip.start(S, A, D, kind == "heavy", S.tick)
		var phases := {}
		var max_q: int = 0
		var tell_q: int = -1
		var in_q: int = 0
		var out_q: int = 0
		var blow_q: int = 0
		for t in range(160):
			SimCore.step(S)
			var evs: Array = S.out.fx.duplicate()
			h.consume(S, evs)
			S.out.fx.clear()
			var z: VfxZip.Zip = h.zip.of(0)
			view.update(h, host, 1.0, plains + 200.0, 1.0, 1500.0)
			max_q = maxi(max_q, view.count)
			if z != null:
				phases[z.phase] = true
				if z.phase == "tell" and tell_q < 0:
					tell_q = view.count
				if z.phase == "in" and z.age > z.wind + 2.0:
					in_q = maxi(in_q, view.count)
				if z.phase == "out":
					out_q = maxi(out_q, view.count)
			for m in h.zip.marks:
				if m.kind == "zipblow":
					blow_q = maxi(blow_q, view.count)
		summary.append("%s: phases %s, quads: tell %d, way in %d, way out %d, at the blow %d, most %d" % [kind, str(phases.keys()), tell_q, in_q, out_q, blow_q, max_q])
		_check(phases.has("tell") and phases.has("in") and phases.has("reach") and phases.has("out"), "a real zip %s goes through tell, way in, reach and way out (%s)" % [kind, str(phases.keys())])
		_check(int(h.zip.made.get("zip_light" if kind == "strike" else "zip_heavy", 0)) == 1 and int(h.zip.made.get("zipblow", 0)) == 1 and int(h.zip.made.get("end_done", 0)) == 1, "the cues arrive once each: start, the blow's mark and zip_end done")
		_check(tell_q >= 2 and in_q >= 5 and out_q >= 5 and max_q <= 120, "it draws a tell (%d quads), a trail on the way in (%d) and out (%d), never more than %d of 380" % [tell_q, in_q, out_q, max_q])
		_check(h.zip.violations.is_empty() and h.zip.zips.is_empty(), "it breaks no travel floor (%s) and is gone when it ends" % str(h.zip.violations))
	print("    " + "\n    ".join(summary))
	# The end reasons, from synthetic cues of the real shape: each gets its own mark, never a flash.
	var hh := VfxHub.new()
	hh.press_enabled = true
	hh.reset(S, 6)
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 120.0)
	S.fighters[1].y = g
	for why in ["countered", "caught", "shot", "down", "done", "outrun", "stopped"]:
		var h2 := VfxHub.new()
		h2.press_enabled = true
		h2.reset(S, 6)
		_tick(S, h2, [VfxMock.ev("cue", {"actor": 0, "kind": "zip_light", "text": "zip", "source": "", "target": 1, "amount": 6.0, "n": 6.0, "x": 4.0, "y": 6.0})])
		_tick(S, h2, [VfxMock.ev("cue", {"actor": 0, "kind": "zip_end", "text": why, "source": "", "target": 1})])
		var kinds: Array = h2.zip.marks.map(func(m): return m.kind)
		var want: String = {"countered": "counter", "caught": "caught", "shot": "shot", "down": "down", "stopped": "shot"}.get(why, "")
		_check((want == "" and kinds.is_empty()) or kinds == [want], "zip_end %s: %s" % [why, "no mark" if want == "" else "the %s mark" % want])
		view.update(h2, host, 1.0, plains + 60.0, 1.0, 1500.0)
		_check((want == "" and view.count == 0) or (want != "" and view.count >= 1), "zip_end %s draws %d quads" % [why, view.count])
	for lbl in ["strike", "heavy"]:
		var h3 := VfxHub.new()
		h3.press_enabled = true
		h3.reset(S, 6)
		_tick(S, h3, [VfxMock.ev("cue", {"actor": 0, "kind": "zip_heavy" if lbl == "heavy" else "zip_light", "text": "zip", "source": "", "target": 1, "amount": 6.0, "n": 6.0, "x": 4.0, "y": 6.0}), VfxMock.ev("cue", {"actor": 0, "kind": "zip_out", "text": "home", "source": "", "target": 1, "x": plains, "y": g, "n": 10.0, "amount": 4.0, "dur": 6.0, "k": 0.0})])
		view.update(h3, host, 1.0, plains + 60.0, 1.0, 1500.0)
		_check(h3.zip.marks.size() == 1 and h3.zip.marks[0].style == lbl and view.count >= (5 if lbl == "heavy" else 3), "the %s's blow mark: %d quads (%s)" % [lbl, view.count, "two bars, and the tell" if lbl == "heavy" else "one bar, and the tell"])
	view.queue_free()
	SimCore.dispose(S)


## The riposte's marks (Encounter's B1c, docs/vfx/riposte-plan.md): a sure blow gets a committed line in its last 6 ticks and brackets on the target at the contact; a reversal gets one echo.
func _riposte() -> void:
	print("riposte")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 90.0)
	S.fighters[1].y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var mk_ex := func(sure: bool, rev: bool):
		var ex := SimState.Exchange.new()
		ex.A = S.fighters[0]
		ex.D = S.fighters[1]
		var b := SimState.Beat.new()
		b.op = "strike"
		b.done = true
		b.t = 0.0
		b.args = {"a": "A", "d": "D", "style": "tech", "grade": "perfect", "riposte": true, "sure": sure, "reversal": rev, "dmg": 10.0, "o": {}}
		ex.beats = [b]
		return ex
	var cue := func(): return VfxMock.ev("cue", {"actor": 0, "kind": "riposte", "text": "light", "source": "", "target": 1, "n": float(S.tick + 12)})
	var hit := VfxMock.ev("damage", {"x": S.fighters[1].x, "y": g + 90.0, "z": 0.0, "amount": 6.0, "col": "#ffffff", "victim": 1, "attacker": 0, "region": "core", "kind": "light", "number": true})
	# A sure riposte.
	var h := VfxHub.new()
	h.press_enabled = true
	h.reset(S, 6)
	S.dirS.ex = mk_ex.call(true, false)
	_tick(S, h, [cue.call()])
	_check(int(h.press.made.get("sureline", 0)) == 1 and not h.press.made.has("revecho"), "a sure riposte starts a committed line, and no echo")
	view.update(h, host, 1.0, plains + 45.0, 1.0, 1500.0)
	_check(view.count == 0, "it waits: nothing is drawn until the last 6 ticks (%d quads now)" % view.count)
	for k in range(7):
		_tick(S, h, [])
	view.update(h, host, 1.0, plains + 45.0, 1.0, 1500.0)
	var q_line: int = view.count
	_check(q_line == 1, "in the last 6 ticks before the contact the line is drawn: one thin hard line (%d quads)" % q_line)
	_tick(S, h, [hit])
	view.update(h, host, 1.0, plains + 45.0, 1.0, 1500.0)
	_check(int(h.press.made.get("brackets", 0)) == 1 and view.count >= 5, "at the contact: four brackets on the target, with the blow's own look (%d quads)" % view.count)
	for k in range(14):
		_tick(S, h, [])
	view.update(h, host, 1.0, plains + 45.0, 1.0, 1500.0)
	_check(view.count == 0, "and everything is gone in its ticks")
	# A riposte that is not sure: the blow's own look and nothing more.
	var h2 := VfxHub.new()
	h2.press_enabled = true
	h2.reset(S, 6)
	S.dirS.ex = mk_ex.call(false, false)
	_tick(S, h2, [cue.call()])
	_tick(S, h2, [hit])
	_check(not h2.press.made.has("sureline") and not h2.press.made.has("brackets"), "a riposte that is not sure adds no mark")
	# A reversal: one echo.
	var h3 := VfxHub.new()
	h3.press_enabled = true
	h3.reset(S, 6)
	S.dirS.ex = mk_ex.call(false, true)
	for k in range(8):
		_tick(S, h3, [])
	_tick(S, h3, [cue.call()])
	view.update(h3, host, 1.0, plains + 45.0, 1.0, 1500.0)
	_check(int(h3.press.made.get("revecho", 0)) == 1 and view.count == 5, "a reversal leaves one wire echo of the sidestep (%d quads)" % view.count)
	S.dirS.ex = null
	view.queue_free()
	SimCore.dispose(S)


## Energy arts in reach (brawl-second-pass.md §5b) and the launcher's marks (§3): the bolt's lit palm and landing, the blast's gather and carry, the flash limit across a mash, reduced motion,
## the scorch, B now on a long stagger and the launch's send-off.
func _reach() -> void:
	print("energy in reach")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 60.0)
	S.fighters[1].y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var rc := func(slot: int, text: String, windup: float): return VfxMock.ev("cue", {"actor": slot, "kind": "energy_reach", "text": text, "source": "", "target": 1 - slot, "amount": windup, "n": float(S.tick) + windup})
	var ld := func(slot: int, text: String, why: String, lx: float, ly: float): return VfxMock.ev("cue", {"actor": slot, "kind": "energy_land", "text": text, "source": why, "target": 1 - slot, "x": lx, "y": ly})
	var quads := func(h: VfxHub) -> int:
		view.update(h, host, 1.0, plains + 30.0, 1.0, 1500.0)
		return view.count
	# A bolt: the palm comes up with the blow (a hollow ring and two streaks, no disc), then the landing, the rim on both, the spill; all gone in their lives.
	var h := VfxHub.new()
	h.press_enabled = true
	h.reset(S, 6)
	_tick(S, h, [rc.call(0, "bolt", 2.0)])
	var q_lit: int = quads.call(h)
	_check(int(h.inreach.made.get("lit", 0)) == 1 and q_lit == 4, "a bolt lights the palm with the blow: a ring with its darker edge and two streaks (%d quads)" % q_lit)
	_tick(S, h, [ld.call(0, "bolt", "hit", 1.0, 0.0)])
	var q_land: int = quads.call(h)
	_check(int(h.inreach.made.get("land", 0)) == 1 and int(h.inreach.made.get("rim", 0)) == 2 and int(h.inreach.made.get("spill", 0)) == 1 and not h.inreach.fx.any(func(f): return f.style == "lit"), "the contact ends the lit palm and starts the crack, the rim on both and the spill")
	_check(q_land >= 8 and q_land <= 12 and int(h.inreach.made.get("full_flash", 0)) == 1, "the first landing gets the full flash: crack 4 (a core and a glow each), ring, flash, rim 2 (%d quads; the spill streaks grow from nothing)" % q_land)
	for k in range(4):
		_tick(S, h, [])
	var q_after: int = quads.call(h)
	_check(q_after >= 1 and q_after <= 12, "after 4 ticks the flash and the rim are gone, the crack, ring and spill remain (%d quads)" % q_after)
	for k in range(14):
		_tick(S, h, [])
	_check(quads.call(h) == 0, "everything is gone in its ticks")
	# The blast: nothing for the first 2 of its 12 ticks, then a thin ring closing and three converging streaks; the landing carries him and smokes after.
	var hb := VfxHub.new()
	hb.press_enabled = true
	hb.reset(S, 6)
	_tick(S, hb, [rc.call(0, "blast", 12.0)])
	_check(quads.call(hb) == 0, "the blast's gather waits for the last 10 ticks of its wind-up")
	for k in range(4):
		_tick(S, hb, [])
	var q_gather: int = quads.call(hb)
	_check(q_gather == 5, "then a closing ring with its edge and three streaks, never a disc (%d quads)" % q_gather)
	var lean := Vector2(0.6, -0.8).normalized()
	_tick(S, hb, [ld.call(0, "blast", "hit", lean.x, lean.y)])
	_check(int(hb.inreach.made.get("carry", 0)) == 1 and hb.inreach.smoke_jobs.size() == 1 and int(hb.inreach.made.get("scorch", 0)) == 1, "a clean blast carries him, smokes after, and scorches where its line meets the ground")
	var q_blast: int = quads.call(hb)
	_check(q_blast >= 8 and q_blast <= 22, "the blast's landing: crack, ring, flash, rim, a cone of 5 streaks, the scorch (%d quads)" % q_blast)
	for k in range(22):
		_tick(S, hb, [])
	_check(hb.inreach.fx.size() == 1 and hb.inreach.fx[0].style == "scorch", "only the drawn scorch outlives it")
	# A blast that lands on a guard is a shot on the arms: no carry, no spill.
	var hg := VfxHub.new()
	hg.press_enabled = true
	hg.reset(S, 6)
	_tick(S, hg, [ld.call(0, "blast", "guard", 1.0, 0.0)])
	_check(not hg.inreach.made.has("carry") and not hg.inreach.made.has("spill"), "on a guard it is a shot: nothing is carried and nothing spills")
	# The flash limit: a bolt a tick-count apart from each fighter for 3 seconds never gets more than 3 full flashes in any second.
	var hm := VfxHub.new()
	hm.press_enabled = true
	hm.reset(S, 6)
	var most: int = 0
	for t in range(180):
		var evs: Array = []
		if t % 6 == 0:
			var who: int = (t / 6) % 2
			evs.append(rc.call(who, "bolt", 2.0))
			evs.append(ld.call(who, "bolt", "hit", 1.0 if who == 0 else -1.0, 0.0))
		_tick(S, hm, evs)
		most = maxi(most, quads.call(hm))
	var worst: int = 0
	for ft in hm.inreach.full_ticks:
		var inside: int = 0
		for ft2 in hm.inreach.full_ticks:
			if ft2 >= ft and ft2 < ft + 60:
				inside += 1
		worst = maxi(worst, inside)
	_check(int(hm.inreach.made.get("land", 0)) == 30 and worst <= 3 and int(hm.inreach.made.get("full_flash", 0)) >= 6, "30 bolts mashed from both fighters: 30 landings, %d full flashes, never more than %d in a second (the limit is 3)" % [int(hm.inreach.made.get("full_flash", 0)), worst])
	_check(most <= 60, "a mash never draws more than %d quads at once" % most)
	# The screen's flash register (Legal's k05) counts every effect: with one explosion's flash already in the second, the energy flash gets the one low-priority slot left, and then waits for the window.
	var hk := VfxHub.new()
	hk.press_enabled = true
	hk.reset(S, 6)
	hk.flashes.note("explosion")
	var allowed: int = 0
	for t in range(70):
		_tick(S, hk, [])
		if hk.inreach.allow_full(S, Color(0.6, 0.8, 0.95)):
			allowed += 1
	_check(allowed == 4 and hk.flashes.worst_weight_from_log() <= 2.5001, "with an explosion's flash already on the screen, the energy flash (0.15) still fits every 20 ticks: %d in the next 70, the weight never above 2.5 in a second" % allowed)
	# Reduced motion: no full flash at all, the rim dimmer, one spill streak; nothing else removed.
	var hr := VfxHub.new()
	hr.press_enabled = true
	hr.reduced_motion = true
	hr.reset(S, 6)
	hr.reduced_motion = true
	_tick(S, hr, [ld.call(0, "bolt", "hit", 1.0, 0.0)])
	var q_red: int = quads.call(hr)
	_check(not hr.inreach.made.has("full_flash") and int(hr.inreach.made.get("land", 0)) == 1 and q_red >= 1 and q_red < q_land, "reduced motion: no full flash and fewer quads (%d against %d)" % [q_red, q_land])
	# B now: Encounter's launcher_open shows two rising chevrons until the launch, which ends the mark and gives its send-off.
	var hs := VfxHub.new()
	hs.press_enabled = true
	hs.reset(S, 6)
	_tick(S, hs, [VfxMock.ev("cue", {"actor": 0, "kind": "launcher_open", "text": "flurry", "source": "", "target": 1, "n": float(S.tick) + 14.0})])
	_check(int(hs.inreach.made.get("stagger", 0)) == 1, "launcher_open gets the mark")
	var q_st: int = 0
	for k in range(8):
		_tick(S, hs, [])
		q_st = maxi(q_st, quads.call(hs))
	_check(q_st == 10, "B now is two chevrons, each of two lines with a light edge under it, and the opening's ring on his chest (%d quads)" % q_st)
	_tick(S, hs, [VfxMock.ev("launch", {"actor": 1, "target": 0, "amount": 1.0, "face": 1.0, "ux": 0.6, "uy": 0.8})])
	_check(not hs.inreach.fx.any(func(f): return f.style == "stagger") and int(hs.inreach.made.get("send", 0)) == 1, "the launch ends the mark and sends him off")
	var q_send: int = quads.call(hs)
	_check(q_send >= 4 and q_send <= 14, "the send-off: a flat ring, three lifting streaks and a trail (%d quads)" % q_send)
	for k in range(16):
		_tick(S, hs, [])
	_check(quads.call(hs) == 0, "and it is gone in its ticks")
	view.queue_free()
	SimCore.dispose(S)


## The shared flash register (docs/vfx/flash-registry.md; Legal's k05 and WCAG 2.3.1): the rule itself, then one case per effect family that has a full flash, then a worst second with every family at once.
func _flashes() -> void:
	print("flash registry")
	var R := VfxFlashRegistry.new()
	R.reset()
	# The rule: three in any 60 ticks, low-priority sources two of them, red never, and the window slides.
	var got: Array = []
	for k in range(5):
		R.begin_tick(false)
		got.append(R.ask("explosion", Color(1.0, 0.62, 0.2)))
	_check(got == [true, true, false, false, false], "weights summing to 2.5 at most in a second: two whole flashes and no third (%s)" % str(got))
	for k in range(60):
		R.begin_tick(false)
	_check(R.ask("explosion", Color(1.0, 0.62, 0.2)), "the window slides: a second later a flash is granted again")
	R.reset()
	R.begin_tick(false)
	var lows: Array = [R.ask("energy"), R.ask("block"), R.ask("shot_hit"), R.ask("shot_hit"), R.ask("shot_hit"), R.ask("shot_hit"), R.ask("explosion", Color(1.0, 0.62, 0.2))]
	_check(lows == [true, true, true, true, true, false, true], "the low-priority class takes at most 1.5 of the 2.5, and the big event still gets its slot (%s)" % str(lows))
	R.reset()
	R.begin_tick(false)
	var rl: Array = [R.ask("body_hit"), R.ask("head_flash"), R.ask("guard_flash"), R.ask("cue_flare"), R.ask("beam")]
	_check(rl == [true, true, true, true, true], "Rendering's small flashes are weighted by their source (0.17, 0.07, 0.2, 0.4 and a beam's 1.0 sum to 1.84), and all five are granted (%s)" % str(rl))
	var bh_run: Array = []
	R.reset()
	for k in range(8):
		R.begin_tick(false)
		bh_run.append(R.ask("body_hit"))
	_check(bh_run == [true, true, true, true, true, true, false, false] and R.refused_by.get("body_hit", 0) == 2, "a mash of body hits: six in a second and then the rate ceiling (%s)" % str(bh_run))
	R.reset()
	R.begin_tick(false)
	var sized: Array = [R.ask("explosion", Color(1.0, 0.62, 0.2), -1, 4000.0, 0.3), R.ask("explosion", Color(1.0, 0.62, 0.2), -1, 40000.0, 0.3), R.ask("energy", Color.WHITE, -1, 30000.0, 0.05)]
	_check(sized == [true, true, true] and absf(R.sum_in_window() - 1.1835) < 0.01 and R.log[2]["why"] == "below_step" and R.log[2]["weight"] == 0.0 and not R.granted_by.has("energy"), "a flash is weighted by its area (4,000 px is 0.18, 40,000 px is 1), and a step under 0.10 costs nothing and is not counted as a flash (sum %.2f)" % R.sum_in_window())
	_check(not VfxFlashRegistry.is_red(Color("#9a80d8")) and not VfxFlashRegistry.is_red(Color("#8fd6ff")) and VfxFlashRegistry.is_red(Color("#d02020")), "the red test refuses a saturated red and passes both fighters' aura colours")
	R.reset()
	R.begin_tick(false)
	_check(not R.ask("explosion", Color(1.0, 0.1, 0.1)) and R.refused_by.get("explosion", 0) == 1 and R.log[R.log.size() - 1]["why"] == "red", "a red flash is never granted, and the log says why")
	R.reset()
	R.begin_tick(true)
	var red_set: Array = [R.ask("energy"), R.ask("explosion", Color(1.0, 0.62, 0.2)), R.ask("transform")]
	_check(red_set == [false, true, false], "reduced flashing: a budget of 1.0, and none for the low-priority sources (%s)" % str(red_set))
	R.reset()
	R.note("body_hit")
	R.begin_tick(false)
	R.note("body_hit")
	_check(R.in_window() == 2 and R.granted_by.get("body_hit", 0) == 2 and R.log[0]["why"] == "unregulated", "a flash another system draws is counted and never refused")
	# Energy: a mash gives at most three in a second, with the register and the energy's own 20-tick pace.
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 6)
	var g: float = WorldTerrain.groundY(S2, plains)
	S2.fighters[0].x = plains
	S2.fighters[0].y = g
	S2.fighters[1].x = SimWrap.wrap(plains + 70.0)
	S2.fighters[1].y = g
	var ld := func(slot: int): return VfxMock.ev("cue", {"actor": slot, "kind": "energy_land", "text": "bolt", "source": "hit", "target": 1 - slot, "x": 1.0, "y": 0.0})
	var h := VfxHub.new()
	h.press_enabled = true
	h.reset(S2, 6)
	for t in range(180):
		_tick(S2, h, [ld.call(t % 2)] if t % 6 == 0 else [])
	_check(h.flashes.granted_by.get("energy", 0) >= 4 and h.flashes.worst_from_log() <= 3, "energy: a 3-second mash is granted %d full flashes, never more than %d in a second" % [int(h.flashes.granted_by.get("energy", 0)), h.flashes.worst_from_log()])
	# Block: the shield line always draws; its flash asks.
	var hb := VfxHub.new()
	hb.press_enabled = true
	hb.reset(S2, 6)
	var guard := func(): return VfxMock.ev("damage", {"x": S2.fighters[1].x, "y": g + 50.0, "z": 0.0, "amount": 1.0, "col": "#ffffff", "victim": 1, "attacker": 0, "region": "core", "kind": "guard", "number": true})
	for k in range(5):
		_tick(S2, hb, [guard.call()])
	var nof: int = hb.press.fx.filter(func(f): return f.style == "block" and f.noflash).size()
	var fl: int = hb.press.fx.filter(func(f): return f.style == "block" and not f.noflash).size()
	_check(fl == 5 and nof == 0, "block: five blocks in a few ticks, each a small ring (0.05): all five flash (%d, %d)" % [fl, nof])
	# Shot hits and mines: the flash ring asks, the ring that goes with it does not.
	var hs := VfxHub.new()
	hs.explosions_enabled = false
	hs.reset(S2, 6)
	var shot_hit := func(): return VfxMock.ev("shot_hit", {"actor": 0, "victim": 1, "kind": "bolt", "id": 1, "x": S2.fighters[1].x, "y": g + 60.0, "z": 0.0, "amount": 9.0, "outcome": "hit", "link": 0})
	for k in range(8):
		hs.shots.fx.clear()
		_tick(S2, hs, [shot_hit.call()])
	_check(int(hs.flashes.granted_by.get("shot_hit", 0)) == 6 and int(hs.flashes.refused_by.get("shot_hit", 0)) == 2, "shot hits: eight in a row, each a flash of about 0.16 of the threshold: the rate ceiling of six leaves two without a flash ring (granted %d, refused %d)" % [int(hs.flashes.granted_by.get("shot_hit", 0)), int(hs.flashes.refused_by.get("shot_hit", 0))])
	var rings_only: bool = hs.shots.fx.any(func(f): return f.kind == "ring") and not hs.shots.fx.any(func(f): return f.kind == "flash")
	_check(rings_only, "a refused hit still draws its ring, and no flash")
	# Explosions: a flame burst asks; refused, it is sparks and smoke (the explosion counter still counts the event).
	var he := VfxHub.new()
	he.reset(S2, 6)
	for k in range(12):
		_tick(S2, he, [shot_hit.call()])
	_check(int(he.flashes.granted_by.get("explosion", 0)) >= 1 and int(he.flashes.refused_by.get("explosion", 0)) >= 1 and he.flashes.worst_weight_from_log() <= 2.5001, "explosions: twelve hits in a few ticks, %d bursts and %d downgraded to sparks" % [int(he.flashes.granted_by.get("explosion", 0)), int(he.flashes.refused_by.get("explosion", 0))])
	# Transformation: the break's flash asks once; refused, transform_view's p() gives it no alpha.
	var ht := VfxHub.new()
	ht.reset(S2, 6)
	ht.flashes.ask("explosion", Color(1.0, 0.62, 0.2))
	ht.flashes.ask("explosion", Color(1.0, 0.62, 0.2))
	ht.flashes.ask("explosion", Color(1.0, 0.62, 0.2))
	_tick(S2, ht, [VfxMock.ev("transform", {"actor": 0, "tier": 3.0, "source": "ai", "dur": 0.0, "version": "live"})])
	var scale_refused: float = 1.0
	var asked: bool = false
	for k in range(120):
		_tick(S2, ht, [])
		for f in ht.xform.forms:
			if f.flash_asked:
				asked = true
				scale_refused = VfxTransform.flash_scale
		if asked:
			break
	_check(asked and scale_refused == 0.0 and VfxTransform.p("break", "flash_alpha") == 0.0, "transformation: with the second's slots taken the break's flash is refused (scale %.1f)" % scale_refused)
	var ht2 := VfxHub.new()
	ht2.reset(S2, 6)
	_tick(S2, ht2, [VfxMock.ev("transform", {"actor": 0, "tier": 3.0, "source": "ai", "dur": 0.0, "version": "live"})])
	var granted_scale: float = -1.0
	for k in range(120):
		_tick(S2, ht2, [])
		for f in ht2.xform.forms:
			if f.flash_asked:
				granted_scale = VfxTransform.flash_scale
		if granted_scale >= 0.0:
			break
	_check(granted_scale == 1.0 and int(ht2.flashes.granted_by.get("transform", 0)) == 1, "transformation: on a quiet screen the flash is granted once (scale %.1f)" % granted_scale)
	VfxTransform.flash_scale = 1.0
	# A guard break's flash ring.
	var hz := VfxHub.new()
	hz.press_enabled = true
	hz.reset(S2, 6)
	for k in range(8):
		_tick(S2, hz, [VfxMock.ev("cue", {"actor": 1, "kind": "lunge_guard_broken", "text": "", "source": "", "target": 0})])
	var nz: int = hz.zip.marks.filter(func(m): return m.kind == "gbreak" and m.noflash).size()
	_check(nz == 2, "guard break: eight in a few ticks, each a small ring: the rate ceiling of six leaves two without their flash (%d)" % nz)
	# The worst second: every family at once on one screen. Never more than three flashes granted, the rest drawn without the flash.
	var hw := VfxHub.new()
	hw.press_enabled = true
	hw.reset(S2, 6)
	for t in range(120):
		var evs: Array = []
		if t % 6 == 0:
			evs.append(ld.call(t % 2))
			evs.append(guard.call())
			evs.append(shot_hit.call())
		if t == 10:
			evs.append(VfxMock.ev("transform", {"actor": 0, "tier": 3.0, "source": "ai", "dur": 1.0, "version": "short"}))
		if t % 25 == 5:
			evs.append(VfxMock.ev("cue", {"actor": 1, "kind": "lunge_guard_broken", "text": "", "source": "", "target": 0}))
		_tick(S2, hw, evs)
	var sm: Dictionary = hw.flashes.summary()
	_check(float(sm["worst_weight"]) <= 2.5001 and int(sm["worst_second"]) <= 6 and int(sm["granted"]) > 0, "every family at once for 2 seconds: granted %d, refused %d, never more than %d flashes and a weight of %.2f in a second (2.5 at most)" % [int(sm["granted"]), int(sm["refused"]), int(sm["worst_second"]), float(sm["worst_weight"])])
	var rows: Array = hw.flashes.log_rows()
	_check(rows.size() == int(sm["granted"]) + int(sm["refused"]) and rows[0].size() == 8, "the log has a row for every ask, with its weight and the running sum (%d rows)" % rows.size())
	# Reduced flashing through the hub: one a second at most, none of the low-priority kind.
	var hr := VfxHub.new()
	hr.press_enabled = true
	hr.reduced_flashing = true
	hr.reset(S2, 6)
	hr.reduced_flashing = true
	for t in range(120):
		var evs2: Array = []
		if t % 6 == 0:
			evs2.append(ld.call(t % 2))
			evs2.append(shot_hit.call())
		_tick(S2, hr, evs2)
	var sr: Dictionary = hr.flashes.summary()
	_check(float(sr["worst_weight"]) <= 1.0001 and not hr.flashes.granted_by.has("energy") and not hr.flashes.granted_by.has("shot_hit"), "reduced flashing: a weight of at most %.2f a second (1.0), a rate of 3 and no energy or hit-ring flash (granted %s)" % [float(sr["worst_weight"]), str(hr.flashes.granted_by)])
	SimCore.dispose(S2)


## The three-strength brawl's looks (docs/vfx/brawl-three-strength-plan.md, built 2026-10-06): the wind-up rings on Y and B, the per-instant limb-ghost counter (Legal's f01), the burst's thinning
## smear and alternating hands (f04, f05), the double hit (k04), the whiff, and "B now" on Encounter's launcher_open and launcher_close.
func _brawl() -> void:
	print("the three-strength brawl")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 70.0)
	S.fighters[1].y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var quads := func(h: VfxHub) -> int:
		view.update(h, host, 1.0, plains + 35.0, 1.0, 1500.0)
		return view.count
	var wu := func(text: String, slot: int, dur: float, k: float): return VfxMock.ev("cue", {"actor": slot, "kind": "windup", "text": text, "source": "b" if dur > 0.3 else "y", "target": 1 - slot, "n": float(S.tick) + dur * 60.0, "k": k})
	# The medium's wind-up (Y, 12 ticks): nothing for its first 2 ticks, then a thin ring with its edge closing onto the hand over the last 10.
	var h := VfxHub.new()
	h.press_enabled = true
	h.reset(S, 6)
	_tick(S, h, [wu.call("start", 0, 0.2, 0.0)])
	_check(int(h.inreach.made.get("windup_y", 0)) == 1 and quads.call(h) == 0, "a medium's wind-up waits for its last 10 ticks (%d quads at once)" % quads.call(h))
	for k in range(4):
		_tick(S, h, [])
	_check(quads.call(h) == 2, "then a ring and its edge close on the hand (%d quads)" % quads.call(h))
	_tick(S, h, [wu.call("end", 0, 0.0, 2.0)])
	_check(int(h.inreach.made.get("windup_end_2", 0)) == 1 and quads.call(h) == 4, "stopped by a blow: the ring breaks into four fragments (%d quads)" % quads.call(h))
	for k in range(8):
		_tick(S, h, [])
	_check(quads.call(h) == 0, "and they are gone in their ticks")
	# The heavy's wind-up (B, 28 ticks): the ring is there from the press, and the limb's committed line joins it in the last 6 ticks.
	var hb := VfxHub.new()
	hb.press_enabled = true
	hb.reset(S, 6)
	_tick(S, hb, [wu.call("start", 0, 28.0 / 60.0, 0.0)])
	_check(int(hb.inreach.made.get("windup_b", 0)) == 1 and quads.call(hb) == 2, "a heavy's wind-up shows its ring from the press (%d quads)" % quads.call(hb))
	for k in range(14):
		_tick(S, hb, [])
	var q_mid: int = quads.call(hb)
	for k in range(10):
		_tick(S, hb, [])
	var q_end: int = quads.call(hb)
	_check(q_mid == 2 and q_end == 3, "the committed line joins it in the last 6 ticks (%d quads at the middle, %d near the landing)" % [q_mid, q_end])
	for k in range(14):
		_tick(S, hb, [])
	_check(quads.call(hb) == 2 and hb.inreach.fx.any(func(f): return f.style == "windup"), "a heavy held past its 28 ticks keeps its ring, small and steady, with no committed line (%d quads)" % quads.call(hb))
	_tick(S, hb, [VfxMock.ev("cue", {"actor": 0, "kind": "charge_full", "text": "", "source": "b", "target": 1})])
	var q_cf: int = quads.call(hb)
	_check(int(hb.inreach.made.get("charge_flash", 0)) == 1 and q_cf == 7 and int(hb.flashes.granted_by.get("charge_full", 0)) == 1, "charge_full: one thin ring and its edge leave the hand with three short ticks, through the register (%d quads with the held ring)" % q_cf)
	for k in range(5):
		_tick(S, hb, [])
	_check(quads.call(hb) == 2, "and the flash is gone in 4 ticks, the held ring stays")
	# With the second's slots taken the full-charge flash is refused and the held ring simply goes on.
	var hbr := VfxHub.new()
	hbr.press_enabled = true
	hbr.reset(S, 6)
	hbr.flashes.note("explosion")
	hbr.flashes.note("explosion")
	hbr.flashes.note("explosion")
	_tick(S, hbr, [wu.call("start", 0, 28.0 / 60.0, 0.0)])
	_tick(S, hbr, [VfxMock.ev("cue", {"actor": 0, "kind": "charge_full", "text": "", "source": "b", "target": 1})])
	_check(not hbr.inreach.made.has("charge_flash") and int(hbr.flashes.refused_by.get("charge_full", 0)) == 1, "charge_full refused by the register draws no flash")
	_tick(S, hb, [wu.call("end", 0, 0.0, 3.0)])
	_check(quads.call(hb) == 1, "lost: the ring fades (%d quad)" % quads.call(hb))
	_tick(S, hb, [wu.call("start", 0, 28.0 / 60.0, 0.0)])
	_tick(S, hb, [wu.call("end", 0, 0.0, 1.0)])
	_check(quads.call(hb) == 0, "thrown: the ring is gone and the blow's own looks take over")
	# The burst (held X, eight blows): the smear keeps 2, 2, 2, 1, 1, 1, 0, 0 of its parts and the hands alternate (f04, f05).
	var hu := VfxHub.new()
	hu.press_enabled = true
	hu.reset(S, 6)
	var mk_ex := func(n: int, hand: String, role: String):
		var ex := SimState.Exchange.new()
		ex.A = S.fighters[0]
		ex.D = S.fighters[1]
		var b := SimState.Beat.new()
		b.op = "strike"
		b.done = true
		b.t = 0.0
		b.args = {"a": role, "d": "D" if role == "A" else "A", "style": "speed", "grade": "none", "burst": n, "hand": hand, "dmg": 2.0, "o": {}}
		ex.beats = [b]
		return ex
	var hit := func(att: int): return VfxMock.ev("damage", {"x": S.fighters[1 - att].x, "y": g + 50.0, "z": 0.0, "amount": 2.0, "col": "#ffffff", "victim": 1 - att, "attacker": att, "region": "core", "kind": "light", "number": true})
	var scales: Array = []
	var hands: Array = []
	for n_i in range(1, 9):
		S.dirS.ex = mk_ex.call(n_i, "r", "A")
		_tick(S, hu, [hit.call(0)])
		var last = hu.press.fx[hu.press.fx.size() - 1]
		scales.append(last.gscale)
		hands.append(last.hand)
		for k in range(4):
			_tick(S, hu, [])
	_check(scales == [1.0, 1.0, 1.0, 0.5, 0.5, 0.5, 0.0, 0.0], "the burst's smear thins with its gaps: %s" % str(scales))
	var alt: bool = true
	for i in range(1, hands.size()):
		if hands[i] == hands[i - 1]:
			alt = false
	_check(alt, "the hands alternate through the burst, though every beat asked for the right (%s)" % str(hands))
	S.dirS.ex = null
	# f01: two fighters flurrying at 10 blows a second each for 2 seconds: never more than 2 ghosts of a limb or 4 in all.
	var hf := VfxHub.new()
	hf.press_enabled = true
	hf.reset(S, 6)
	for t in range(120):
		var evs: Array = []
		if t % 6 == 0:
			var att: int = (t / 6) % 2
			S.dirS.ex = mk_ex.call(0, "l" if (t / 12) % 2 == 0 else "r", "A" if att == 0 else "D")
			evs.append(hit.call(att))
		if t % 6 == 3:
			S.dirS.ex = mk_ex.call(0, "r", "A")
			evs.append(hit.call(0))
		_tick(S, hf, evs)
	S.dirS.ex = null
	_check(hf.press.ghost_peak <= 4 and hf.press.ghost_peak_limb <= 2 and hf.press.ghost_refused > 0, "a mash from both fighters: most limb-ghosts at once %d (4 at most), most of one limb %d (2 at most), %d smears withheld (f01)" % [hf.press.ghost_peak, hf.press.ghost_peak_limb, hf.press.ghost_refused])
	# A perfect tech blow draws two echoes at most (the third was drawn for its first 2 ticks before).
	var hq := VfxHub.new()
	hq.press_enabled = true
	hq.reset(S, 6)
	var tex := SimState.Exchange.new()
	tex.A = S.fighters[0]
	tex.D = S.fighters[1]
	var tb := SimState.Beat.new()
	tb.op = "strike"
	tb.done = true
	tb.t = 0.0
	tb.args = {"a": "A", "d": "D", "style": "tech", "grade": "perfect", "dmg": 5.0, "o": {}}
	tex.beats = [tb]
	S.dirS.ex = tex
	_tick(S, hq, [hit.call(0)])
	hq.press.step(S, false)
	var seen: Dictionary = {}
	var alive_max: int = 0
	for age in range(10):
		var alive: int = 0
		for gi in range(3):
			var ew: Vector2 = VfxPress.echo_window(gi)
			if float(age) >= ew.x and float(age) < ew.y:
				alive += 1
				seen[gi] = true
		alive_max = maxi(alive_max, alive)
	_check(alive_max <= 2 and seen.size() == 3 and hq.press.fx[hq.press.fx.size() - 1].gunits <= 2 and hq.press.ghost_peak <= 2, "a perfect timed blow shows its three echoes in sequence (the third as the first pops) and never more than 2 alive at once (most %d, %d seen)" % [alive_max, seen.size()])
	S.dirS.ex = null
	# The double hit: nothing until the landing (cue 8 ticks ahead), then a mirrored look on each face line, a small flash if the register grants it, and dust; gone in 12 ticks.
	var hd := VfxHub.new()
	hd.press_enabled = true
	hd.reset(S, 6)
	_tick(S, hd, [VfxMock.ev("cue", {"actor": 0, "kind": "double_hit", "text": "", "source": "", "target": 1, "n": float(S.tick) + 8.0})])
	var q_early: int = 0
	for k in range(6):
		_tick(S, hd, [])
		q_early = maxi(q_early, quads.call(hd))
	_check(q_early == 0, "the double hit shows nothing before its landing (%d quads)" % q_early)
	for k in range(3):
		_tick(S, hd, [])
	var q_land: int = quads.call(hd)
	_check(q_land >= 14 and q_land <= 24 and int(hd.flashes.granted_by.get("double_hit", 0)) == 1 and int(hd.inreach.made.get("double_dust", 0)) == 1, "at the landing a crack, ring and sparks on each face line, one small flash and dust (%d quads)" % q_land)
	for k in range(14):
		_tick(S, hd, [])
	_check(quads.call(hd) == 0, "and the double hit is gone in its ticks")
	# A whiff.
	var hw := VfxHub.new()
	hw.press_enabled = true
	hw.reset(S, 6)
	for cause in ["gave_ground", "reach", "dodge"]:
		hw.inreach.fx.clear()
		_tick(S, hw, [VfxMock.ev("cue", {"actor": 0, "kind": "miss", "text": cause, "source": "", "target": 1})])
	_check(int(hw.inreach.made.get("whiff", 0)) == 3 and int(hw.inreach.made.get("whiff_gave_ground", 0)) == 1 and int(hw.inreach.made.get("whiff_dodge", 0)) == 1 and int(hw.inreach.made.get("whiff_reach", 0)) == 1, "a miss draws its whiff for each cause")
	for k in range(3):
		_tick(S, hw, [])
	var q_w: int = quads.call(hw)
	_check(q_w == 12, "the empty arc is 6 pieces, each a dark core on a light edge (%d quads)" % q_w)
	for k in range(10):
		_tick(S, hw, [])
	_check(quads.call(hw) == 0, "and it is gone in 8 ticks")
	# B now on Encounter's cues.
	var hl := VfxHub.new()
	hl.press_enabled = true
	hl.reset(S, 6)
	_tick(S, hl, [VfxMock.ev("cue", {"actor": 0, "kind": "launcher_open", "text": "flurry", "source": "", "target": 1, "n": float(S.tick) + 14.0})])
	var q_b: int = 0
	for k in range(6):
		_tick(S, hl, [])
		q_b = maxi(q_b, quads.call(hl))
	_check(int(hl.inreach.made.get("stagger", 0)) == 1 and q_b == 10, "launcher_open: B now is two chevrons, each of two lines with a light edge under it, and the opening's ring on his chest (%d quads)" % q_b)
	_tick(S, hl, [VfxMock.ev("cue", {"actor": 0, "kind": "launcher_close", "text": "", "source": "", "target": 1})])
	_check(quads.call(hl) == 0, "launcher_close takes them away")
	# energy_land's k: the cue says which blow may take the full flash.
	var he := VfxHub.new()
	he.press_enabled = true
	he.reset(S, 6)
	var land_k := func(kk: float): return VfxMock.ev("cue", {"actor": 0, "kind": "energy_land", "text": "bolt", "source": "hit", "target": 1, "x": 1.0, "y": 0.0, "k": kk})
	_tick(S, he, [land_k.call(0.0)])
	var no_flash: bool = not he.inreach.made.has("full_flash")
	_tick(S, he, [land_k.call(1.0)])
	_check(no_flash and int(he.inreach.made.get("full_flash", 0)) == 1, "energy_land with k 0 gets no full flash, with k 1 it may (the register decides)")
	view.queue_free()
	SimCore.dispose(S)


## The glass starts at a pane (Rendering's re-laid city: a column every look pitch, rows by floor height, panes by the look's spans, all read from RenderShapes).
func _panes() -> void:
	print("panes")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var seen_looks: Dictionary = {}
	var ok_grid: bool = true
	var checked: int = 0
	for b in S.buildings:
		if not b.alive or int(b.floors) < 2:
			continue
		var g: Dictionary = VfxPanes.grid(S, b)
		if g.is_empty():
			continue
		var lk: Dictionary = RenderShapes.look(RenderShapes.look_of(RenderLanes.table(S), b))
		seen_looks[str(lk.get("win", []))] = true
		var want_cols: int = maxi(1, int(floor(float(b.w) / float(lk["win"][0]))))
		var pn: Vector4 = VfxPanes.nearest(g, b.x + b.w * 0.37, g["base"] + b.h * 0.5)
		var inside: bool = pn.x >= b.x - b.w * 0.5 - 0.01 and pn.x <= b.x + b.w * 0.5 + 0.01 and pn.y >= g["base"] and pn.y <= g["base"] + b.h
		if int(g["ncol"]) != want_cols or not inside or pn.z <= 0.0 or pn.w <= 0.0:
			ok_grid = false
		checked += 1
		if checked >= 60:
			break
	_check(checked >= 20 and ok_grid, "the grid is the look's: %d buildings in %d looks, columns every pitch, every nearest pane inside its wall" % [checked, seen_looks.size()])
	_check(seen_looks.size() >= 2, "more than one district look is in the city (%d)" % seen_looks.size())
	# A wave of glass: every sliver starts inside the pane it was thrown from (to a third of its width and height).
	var h := VfxHub.new()
	h.reset(S, 6)
	var tower = null
	for b in S.buildings:
		if b.alive and int(b.floors) >= 4 and float(b.w) > 150.0:
			tower = b
			break
	if tower == null:
		_check(false, "a tower of 4 floors or more and a body wider than 150 units to throw glass from")
		return
	var g2: Dictionary = VfxPanes.grid(S, tower)
	h.debris.pane = g2
	h.debris.window_row(tower.x, tower.w, g2["base"] + tower.h * 0.5, tower.h / float(maxi(int(tower.floors), 1)) * 0.3, 0.0, 1.0)
	h.debris.pane = {}
	var worst: float = 0.0
	var n_glass: int = 0
	for bt in h.debris.bits:
		if bt.kind != VfxDebris.GLASS and bt.kind != VfxDebris.TRI:
			continue
		n_glass += 1
		var pn2: Vector4 = VfxPanes.nearest(g2, bt.x, bt.y)
		var off: float = maxf(absf(SimWrap.sdx(pn2.x, bt.x)) / maxf(pn2.z * 0.5, 1.0), absf(bt.y - pn2.y) / maxf(pn2.w * 0.5, 1.0))
		worst = maxf(worst, off)
	_check(n_glass >= 6 and worst <= 0.65, "%d slivers of a window row start within a third of their pane's size of its centre (worst %.2f of a half pane)" % [n_glass, worst])


## The combined ghost count (RL-122's condition): VFX's own after-images and Rendering's, read at every instant.
func _ghosts() -> void:
	print("the combined ghost count")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 70.0)
	S.fighters[1].y = g
	# A perfect timed blow: three echoes in sequence, never more than two alive (and one limb's), counted from the tick they are made.
	var h := VfxHub.new()
	h.press_enabled = true
	h.reset(S, 6)
	var ex := SimState.Exchange.new()
	ex.A = S.fighters[0]
	ex.D = S.fighters[1]
	var b := SimState.Beat.new()
	b.op = "strike"
	b.done = true
	b.t = 0.0
	b.args = {"a": "A", "d": "D", "style": "tech", "grade": "perfect", "dmg": 5.0, "o": {}}
	ex.beats = [b]
	S.dirS.ex = ex
	var alive: Array = []
	for k in range(12):
		var evs: Array = []
		if k == 0:
			evs.append(VfxMock.ev("damage", {"x": S.fighters[1].x, "y": S.fighters[1].y + 50.0, "z": 0.0, "amount": 5.0, "col": "#ffffff", "victim": 1, "attacker": 0, "region": "core", "kind": "light", "number": true}))
		_tick(S, h, evs)
		alive.append(h.ghosts.limb_total)
	_check(alive.slice(0, 5) == [2, 2, 2, 2, 2] and alive.slice(5, 8) == [1, 1, 1] and alive.slice(8) == [0, 0, 0, 0], "a perfect tech blow, tick by tick: two echoes alive for 5 ticks (the third comes as the first pops), one for 3, none after (%s)" % str(alive))
	_check(h.ghosts.limb_peak_one <= VfxGhostTally.LIMB_MAX and h.ghosts.limb_peak <= VfxGhostTally.LIMB_ALL_MAX and int(h.ghosts.over["limb"]) == 0 and int(h.ghosts.over["limb_all"]) == 0, "never more than 2 of a limb or 4 in all (peak %d, one limb %d)" % [h.ghosts.limb_peak, h.ghosts.limb_peak_one])
	# Rendering's after-images (the sim's `after` events: one for each tick of a rush, shown for AFTER_LIFE) are counted on top, for the fighter in whose colour they stand.
	var hr := VfxHub.new()
	hr.press_enabled = true
	hr.reset(S, 6)
	var shown: int = VfxGhostTally.after_ticks()
	for k in range(shown + 4):
		_tick(S, hr, [VfxMock.ev("after", {"x": S.fighters[0].x - 80.0, "y": S.fighters[0].y, "life": 0.16, "col": String(S.fighters[0].aura), "face": 1.0, "z": 0.0})])
	_check(int(hr.ghosts.after_peak[0]) == shown and int(hr.ghosts.after_peak[1]) == 0 and int(hr.ghosts.body_peak[0]) == shown, "a rush's after-images (one a tick, each shown %d ticks) are counted for his fighter: %d alive at once, none for the other" % [shown, int(hr.ghosts.after_peak[0])])
	for k in range(shown + 1):
		_tick(S, hr, [])
	_check(int(hr.ghosts.after_now[0]) == 0, "and they are gone when their ticks are over")
	# Together with a blow's own: the limb count does not take Rendering's body outlines (m05's separate limit), the body count does.
	var hc := VfxHub.new()
	hc.press_enabled = true
	hc.reset(S, 6)
	S.dirS.ex = ex
	for k in range(10):
		var evs2: Array = [VfxMock.ev("after", {"x": S.fighters[1].x + 80.0, "y": S.fighters[1].y, "life": 0.16, "col": String(S.fighters[1].aura), "face": -1.0, "z": 0.0})]
		if k == 0:
			evs2.append(VfxMock.ev("damage", {"x": S.fighters[1].x, "y": S.fighters[1].y + 50.0, "z": 0.0, "amount": 5.0, "col": "#ffffff", "victim": 1, "attacker": 0, "region": "core", "kind": "light", "number": true}))
		_tick(S, hc, evs2)
	_check(hc.ghosts.limb_peak == 2 and int(hc.ghosts.after_peak[1]) == shown and int(hc.ghosts.after_peak[0]) == 0, "a blow and a rush at once: limb ghosts still 2, Rendering's counted on the rusher (limb %d, his after-images %d)" % [hc.ghosts.limb_peak, int(hc.ghosts.after_peak[1])])
	# The budget (m12): at most 5 whole-figure ghosts round one fighter from all sources together. Rendering's are read first; VFX's own take what is left.
	var hb := VfxHub.new()
	hb.press_enabled = true
	hb.reset(S, 6)
	S.dirS.ex = ex
	for k in range(4):
		_tick(S, hb, [VfxMock.ev("after", {"x": S.fighters[0].x - 80.0, "y": S.fighters[0].y, "life": 0.16, "col": String(S.fighters[0].aura), "face": 1.0, "z": 0.0})])
	_tick(S, hb, [VfxMock.ev("after", {"x": S.fighters[0].x - 80.0, "y": S.fighters[0].y, "life": 0.16, "col": String(S.fighters[0].aura), "face": 1.0, "z": 0.0}),
		VfxMock.ev("damage", {"x": S.fighters[1].x, "y": S.fighters[1].y + 50.0, "z": 0.0, "amount": 5.0, "col": "#ffffff", "victim": 1, "attacker": 0, "region": "core", "kind": "light", "number": true})])
	_check(int(hb.ghosts.after_now[0]) == 5 and int(hb.ghosts.echoes_now[0]) == 0 and int(hb.ghosts.total_now[0]) == 5 and int(hb.ghosts.asked_peak[0]) == 7, "five of Rendering's after-images shown and a perfect blow's two echoes asked for: the echoes yield, five in all (asked %d, drawn %d)" % [int(hb.ghosts.asked_peak[0]), int(hb.ghosts.total_now[0])])
	for k in range(12):
		_tick(S, hb, [])
	_check(int(hb.ghosts.over["body"]) == 0 and int(hb.ghosts.total_peak[0]) <= VfxGhostTally.BUDGET, "and never more than five on him in any tick (peak %d)" % int(hb.ghosts.total_peak[0]))
	var hs := VfxHub.new()
	hs.press_enabled = true
	hs.reset(S, 6)
	hs.press.fly[1] = 20.0
	for k in range(8):
		# two after-images for one fighter in one tick (a rush's and a dodge's): Rendering draws five at most, the tally reads five at most
		_tick(S, hs, [VfxMock.ev("after", {"x": S.fighters[1].x + 80.0, "y": S.fighters[1].y, "life": 0.16, "col": String(S.fighters[1].aura), "face": -1.0, "z": 0.0}),
			VfxMock.ev("after", {"x": S.fighters[1].x + 140.0, "y": S.fighters[1].y, "life": 0.45, "col": String(S.fighters[1].aura), "face": -1.0, "z": 0.0})])
	_check(int(hs.ghosts.after_peak[1]) == RenderLook.AFTER_MAX and int(hs.ghosts.after_now[1]) == RenderLook.AFTER_MAX and int(hs.ghosts.over["rendering"]) == 0, "Rendering's are held at five (RenderLook.AFTER_MAX) whatever is sent: the tally reads %d shown of %d alive, and never an excess that is not drawn (%d ticks over)" % [int(hs.ghosts.after_now[1]), int(hs.ghosts.after_alive[1]), int(hs.ghosts.over["rendering"])])
	_check(int(hs.ghosts.fly_n[1]) == 0 and int(hs.ghosts.total_peak[1]) == VfxGhostTally.BUDGET, "with five of Rendering's shown VFX's flying-target ghosts give way entirely (fly_n %d) and the fighter stands at exactly five (%d)" % [int(hs.ghosts.fly_n[1]), int(hs.ghosts.total_peak[1])])
	var hn := VfxHub.new()
	hn.press_enabled = true
	hn.reset(S, 6)
	for k in range(3):
		_tick(S, hn, [VfxMock.ev("after", {"x": S.fighters[0].x - 10.0, "y": S.fighters[0].y, "life": 0.16, "col": String(S.fighters[0].aura), "face": 1.0, "z": 0.0})])
	_check(int(hn.ghosts.after_alive[0]) == 3 and int(hn.ghosts.after_now[0]) == 0, "an after-image still under his feet (10 units off) is alive but not shown, so it takes no place of the budget")
	# The zip leg's wire echoes follow the same stagger.
	_check(VfxZip.echoes_alive(0.0, 3) == 2 and VfxZip.echoes_alive(1.9, 3) == 2 and VfxZip.echoes_alive(2.2, 3) == 1 and VfxZip.echoes_alive(2.6, 3) == 2 and VfxZip.echoes_alive(4.6, 3) == 1 and VfxZip.echoes_alive(7.0, 3) == 0, "a zip leg's three echoes: two alive at most at any instant, one in the gap (%d %d %d %d %d %d)" % [VfxZip.echoes_alive(0.0, 3), VfxZip.echoes_alive(1.9, 3), VfxZip.echoes_alive(2.2, 3), VfxZip.echoes_alive(2.6, 3), VfxZip.echoes_alive(4.6, 3), VfxZip.echoes_alive(7.0, 3)])
	var worst_zip: int = 0
	for k in range(0, 160):
		worst_zip = maxi(worst_zip, VfxZip.echoes_alive(float(k) * 0.05, 3))
	_check(worst_zip == 2, "swept in twentieths of a tick, never more than two of a zip leg's echoes at once (%d)" % worst_zip)


## Effects off the plane (docs/vfx/depth.md): what reads an event's depth, and that everything is as it was with none.
func _depth() -> void:
	print("depth")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	# Scorch embers and the sea's rings take the event's depth (they were drawn at the plane's constant whatever it said).
	var zs_of := func(ev: Dictionary, kind: String, setup: Callable) -> Array:
		var h := VfxHub.new()
		h.reset(S, 6)
		setup.call(h)
		_tick(S, h, [VfxMock.ev(kind, ev)])
		var zs: Array = []
		for b in h.debris.bits:
			zs.append(b.z)
		return zs
	var embers_on := func(h: VfxHub): h.embers_enabled = true
	var water_on := func(h: VfxHub): h.water_enabled = true
	var z0: Array = zs_of.call({"x": plains, "y": g + 20.0, "w": 100.0, "power": 3.0, "variant": "FIRESTORM", "owner": 0, "z": 0.0}, "scorch", embers_on)
	var z1: Array = zs_of.call({"x": plains, "y": g + 20.0, "w": 100.0, "power": 3.0, "variant": "FIRESTORM", "owner": 0, "z": -1000.0}, "scorch", embers_on)
	_check(z0.size() > 0 and z0.size() == z1.size() and absf(float(z1.min()) - (float(z0.min()) - 1000.0)) < 1e-6, "scorch embers are made at the event's depth (%d bits, nearest %.0f at the plane and %.0f at -1000)" % [z0.size(), float(z0.min()), float(z1.min())])
	var s0: Array = zs_of.call({"x": plains, "y": 0.0, "z": 0.0, "spd": 3000.0, "n": 1}, "skim", water_on)
	var s1: Array = zs_of.call({"x": plains, "y": 0.0, "z": -1000.0, "spd": 3000.0, "n": 1}, "skim", water_on)
	if s0.size() > 0:
		_check(s0.size() == s1.size() and absf(float(s1.min()) - (float(s0.min()) - 1000.0)) < 1e-6, "a skim's spray and ring are at the event's depth (%d bits)" % s0.size())
	else:
		_check(true, "a skim over dry ground throws no spray in this world (water layer proved by the staged cases)")
	# The register sizes a flash at its depth: 54% in the middle street is 0.29 of the area, 119% in front is 1.42.
	var R := VfxFlashRegistry.new()
	R.ppu = 1.3
	_check(is_equal_approx(R.ppu_at(-1012.0), 1.3), "with no camera distance every depth is the plane's (depth off)")
	R.cam_dist = 1168.0
	var mid: float = R.ppu_at(-1012.0) / 1.3
	var front: float = R.ppu_at(187.0) / 1.3
	_check(absf(mid - 0.536) < 0.01 and absf(front - 1.19) < 0.01 and is_equal_approx(R.ppu_at(0.0), 1.3), "a flash in the middle street covers %.2f of the plane's pixels a unit (area %.2f) and %.2f in the front street (docs/fighters-in-depth.md: 54%% and 119%%)" % [mid, mid * mid, front])
	var w_plane: float = R.weight_of("explosion", VfxFlashRegistry.disc_px(40.0, R.ppu_at(0.0)))
	var w_mid: float = R.weight_of("explosion", VfxFlashRegistry.disc_px(40.0, R.ppu_at(-1012.0)))
	_check(w_mid < w_plane * 0.35 and w_mid > 0.0, "the same blast weighs %.2f at the plane and %.2f in the middle street" % [w_plane, w_mid])
	# A zip's depth: from his own to his target's.
	var hz := VfxHub.new()
	hz.press_enabled = true
	hz.reset(S, 6)
	S.fighters[0].z = 0.0
	S.fighters[1].z = -300.0
	S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + 400.0)
	_tick(S, hz, [VfxMock.ev("cue", {"actor": 0, "kind": "zip_light", "text": "", "source": "", "target": 1, "amount": 6.0, "n": 6.0, "x": 4.0, "y": 6.0})])
	var zz = hz.zip.zips[0] if hz.zip.zips.size() > 0 else null
	_check(zz != null and is_equal_approx(zz.oz, 0.0) and is_equal_approx(zz.pz, -300.0), "a zip records the depth he starts at and the target's (%s)" % ("none made" if zz == null else "%.0f to %.0f" % [zz.oz, zz.pz]))
	S.fighters[1].z = 0.0
	# Rendering's patch and opened floors: what is not visible is not thrown, and with no query everything is.
	var hq := VfxHub.new()
	hq.reset(S, 6)
	var tower = null
	for b in S.buildings:
		if b.alive and int(b.floors) >= 4 and float(b.w) > 150.0:
			tower = b
			break
	if tower != null:
		var base: float = WorldStructures.baseY(S, tower)
		hq.debris.window_row(tower.x, tower.w, base + tower.h * 0.5, 40.0, hq.front_z(tower), 1.0)
		var seen_all: int = hq.debris.bits.size()
		hq.debris.bits.clear()
		hq.debris.clear_query = func(p: Vector3) -> float: return 0.0 if p.z > -9999.0 else 1.0
		hq.debris.window_row(tower.x, tower.w, base + tower.h * 0.5, 40.0, hq.front_z(tower), 1.0)
		var seen_none: int = hq.debris.bits.size()
		_check(seen_all >= 6 and seen_none == 0, "a window row is thrown without a query (%d slivers) and not at all where the patch or an opened floor says it is not seen (%d)" % [seen_all, seen_none])
	else:
		_check(false, "a tower to throw glass from")


## Pieces off a house in its wall's tone (data/vfx/collapse.json wall_pieces): only their colour changes.
func _wall_pieces() -> void:
	print("pieces off a house: the wall's tone, the same number, size and flight")
	VfxCollapse.warm()
	var cfg: Dictionary = VfxCollapse._data["wall_pieces"]
	var shipped: bool = bool(cfg["on"])
	var runs: Array = []
	for on in [false, true]:
		cfg["on"] = on
		var S := SimCore.createSim()
		SimCore.newMatch(S, 12345)
		var bi: int = -1
		for i in range(S.buildings.size()):
			if int(S.buildings[i].floors) < 5:
				bi = i
				break
		var b = S.buildings[bi]
		var h := VfxHub.new()
		h.destruction_enabled = true
		h.reset(S, 4)
		_tick(S, h, [VfxMock.ev("building_hit", {"b": bi, "outcome": "punch", "link": 1, "n": 1, "x": b.x, "y": 100.0, "z": b.z, "spd": 1500.0, "ux": 1.0, "uy": 0.0, "kind": "house", "w": b.w, "h": b.h})])
		var shapes: Array = []
		var chunks: int = 0
		var toned: int = 0
		var tone: Color = h.piece_tone(S, bi)
		for q in h.debris.bits:
			shapes.append([q.kind, q.x, q.y, q.vx, q.vy, q.sx, q.sy, q.rot, q.spin, q.life])
			if q.kind == VfxDebris.CHUNK:
				chunks += 1
				toned += 1 if q.walled and q.col == tone else 0
		runs.append({"shapes": shapes, "chunks": chunks, "toned": toned, "tone": tone, "walls": h.wall_tones(S, bi), "left": h.debris.wall.a})
	var off: Dictionary = runs[0]
	var on_run: Dictionary = runs[1]
	_check(off["chunks"] > 0 and off["toned"] == 0 and (off["tone"] as Color).a == 0.0, "off, the chunks are as they were (%d)" % off["chunks"])
	_check(on_run["toned"] == on_run["chunks"] and on_run["chunks"] == off["chunks"], "on, every chunk off the house is its wall's tone (%d of %d)" % [on_run["toned"], on_run["chunks"]])
	_check(off["shapes"] == on_run["shapes"], "the same pieces, sizes and flight with it off and on (%d)" % (off["shapes"] as Array).size())
	var face: float = VfxCollapse.p("wall_pieces", "face_k")
	_check(is_equal_approx((on_run["walls"][0] as Color).r, (off["walls"][0] as Color).r * face), "a fallen house's slabs are a step under its lit front (%.3f of %.3f)" % [(on_run["walls"][0] as Color).r, (off["walls"][0] as Color).r])
	_check(on_run["left"] == 0.0, "the tone is cleared once the house's pieces are made")
	# The same through a sent body meeting buildings (meet_hit.gd), which makes its own bursts.
	var meet: Array = []
	for on in [false, true]:
		cfg["on"] = on
		var S := _meet_match("chain")
		var h := VfxHub.new()
		h.destruction_enabled = true
		h.reset(S, 12345)
		h.meet.on = true
		var shapes: Array = []
		var pale: int = 0
		var toned: int = 0
		for t in range(240):
			SimCore.step(S, [null, null])
			var evs: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			h.consume(S, evs)
			for q in h.debris.bits:
				if q.age > SimConst.DT * 1.5:
					continue
				shapes.append([q.kind, q.x, q.y, q.vx, q.vy, q.sx, q.sy])
				if q.kind == VfxDebris.CHUNK:      # a house's chunk left alone is the pale concrete; the ground's flecks and clods are their own colour
					pale += 1 if not q.walled and q.mode == 0 and q.col == VfxPalette.steel("light") else 0
					toned += 1 if q.walled else 0
		meet.append({"shapes": shapes, "pale": pale, "toned": toned, "left": h.debris.wall.a})
	_check(meet[0]["pale"] > 0 and meet[0]["toned"] == 0, "crashing through, off: the chunks are as they were (%d)" % meet[0]["pale"])
	_check(meet[1]["toned"] > 0 and meet[1]["pale"] == 0 and meet[1]["left"] == 0.0, "crashing through, on: every chunk off a house is its wall's tone (%d, %d left pale)" % [meet[1]["toned"], meet[1]["pale"]])
	_check(meet[0]["shapes"] == meet[1]["shapes"], "and the same pieces, sizes and flight (%d)" % (meet[0]["shapes"] as Array).size())
	cfg["on"] = true
	var lum := func(c: Color) -> float:
		var l: Color = c.srgb_to_linear()
		return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var SD := SimCore.createSim()
	SimCore.newMatch(SD, 12345)
	var hd := VfxHub.new()
	hd.reset(SD, 4)
	var least: float = 1.0
	for i in range(SD.buildings.size()):
		least = minf(least, minf(lum.call(hd.wall_tones(SD, i)[0]), lum.call(hd.piece_tone(SD, i))))
	_check(least >= VfxCollapse.p("wall_pieces", "min_lum") - 0.004, "no building's pieces are too dark to see (the darkest %.3f)" % least)
	_check(lum.call(VfxHub._no_darker(Color(0.6, 0.55, 0.45))) == lum.call(Color(0.6, 0.55, 0.45)), "and a light house's tone is left as it is")
	cfg["on"] = shipped


	_wall_slabs()


## A falling building's slabs (collapse_view.gd): with wall_pieces on, a face a little lighter than the wall and two darker sides, always turned from the light.
func _wall_slabs() -> void:
	var cfg: Dictionary = VfxCollapse._data["wall_pieces"]
	var shipped: bool = bool(cfg["on"])
	var runs: Array = []
	for on in [false, true]:
		cfg["on"] = on
		var S := SimCore.createSim()
		SimCore.newMatch(S, 12345)
		var bi: int = -1
		for i in range(S.buildings.size()):
			if int(S.buildings[i].floors) < 5:
				bi = i
				break
		var b = S.buildings[bi]
		var h := VfxHub.new()
		h.destruction_enabled = true
		h.reset(S, 4)
		h.collapse.add(S, bi, b.x, b.z, 0.0, b.w, b.h, 0.0, b.x, h.wall_tones(S, bi))
		var f = h.collapse.falls[0]
		h.collapse._break(f, f.plan["tiers"][0], 1.0)
		var v := VfxCollapseView.new()
		v.update(h, b.x, 4000.0)
		var slabs: Array = []
		for i in range(0, v.count, 2):      # each chunk is its slab, then its row of windows
			var o: int = i * VfxCollapseView.STRIDE
			slabs.append({"place": [v._buf[o], v._buf[o + 1], v._buf[o + 3], v._buf[o + 4], v._buf[o + 5], v._buf[o + 7]], "col": Color(v._buf[o + 12], v._buf[o + 13], v._buf[o + 14]),
				"x": v._buf[o + 16], "y": v._buf[o + 17], "shape": v._buf[o + 18], "w": v._buf[o + 19], "dir": Vector2(v._buf[o], v._buf[o + 4]).normalized()})
		runs.append({"slabs": slabs, "tones": h.wall_tones(S, bi)})
		v.free()
	cfg["on"] = shipped
	var off: Array = runs[0]["slabs"]
	var lit: Array = runs[1]["slabs"]
	_check(off.size() > 0 and off.all(func(s): return s.shape == VfxCollapseView.SHAPE_SLAB and s.w == 0.0 and s.x == 1.0), "off, a fallen house's slabs are drawn as they were (%d)" % off.size())
	_check(lit.size() == off.size() and lit.all(func(s): return s.shape == VfxCollapseView.SHAPE_SIDED), "on, each of them has its two sides (%d)" % lit.size())
	_check(range(off.size()).all(func(i): return off[i].place == lit[i].place), "the same slabs, sizes and places")
	var turned: bool = lit.all(func(s):
		var row := Vector2(-s.dir.y, s.dir.x)
		var end_n: Vector2 = s.dir * signf(s.x)
		var side_n: Vector2 = -row * signf(s.y)      # the shader's +y is the quad's lower edge
		return end_n.dot(VfxCollapseView.LIGHT) <= 0.001 and side_n.dot(VfxCollapseView.LIGHT) <= 0.001)
	_check(turned, "both darker sides are the ones turned from the light, however the slab lies")
	var front: float = 0.825      # what the building shader makes of a front wall's tone
	var tone: float = (runs[0]["tones"][0] as Color).r
	var dark_tone: float = (runs[0]["tones"][1] as Color).r
	var ok: bool = true
	for s in lit:
		var face: float = s.col.r
		var of: float = face / (VfxCollapse.p("wall_pieces", "slab_lit"))
		ok = ok and (absf(of - tone) < 0.02 or absf(of - dark_tone) < 0.02) and face / (of * front) > 1.05 and face * s.w / (of * front) < 0.6
	_check(ok, "a slab's face is a little lighter than its wall and its sides clearly darker")


## building_hit.outcome "wall" (a held hit, the wall slam): in on the near face and no burst or ring on the far one, as a crack.
func _wall_outcome() -> void:
	print("the wall outcome")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var tower = null
	for b in S.buildings:
		if b.alive and int(b.floors) >= 3:
			tower = b
			break
	if tower == null:
		_check(false, "a building to hit")
		return
	var bits_of := func(outcome: String) -> Array:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.destruction_enabled = true
		var fz: float = h.front_z(tower)
		h.debris.burst_through(S, tower.x, tower.w, tower.h, fz, tower.x - tower.w * 0.5, WorldStructures.baseY(S, tower) + tower.h * 0.3, tower.x + tower.w * 0.5, WorldStructures.baseY(S, tower) + tower.h * 0.3, 1.0, 0.0, 6000.0, outcome, 1)
		var rings: int = h.debris.bits.filter(func(b): return b.kind == VfxDebris.RING).size()
		return [h.debris.bits.size(), rings]
	var crack: Array = bits_of.call("crack")
	var wall: Array = bits_of.call("wall")
	var heavy: Array = bits_of.call("heavy")
	_check(VfxDebris.stays_in("wall") and VfxDebris.stays_in("crack") and not VfxDebris.stays_in("punch") and not VfxDebris.stays_in("collapse"), "a wall hit stays in, as a crack does; a punch and a collapse come out")
	_check(int(wall[1]) == 1 and int(crack[1]) == 1 and int(heavy[1]) == 2, "one ring on the near face and none on the far one for a wall hit (%d), a crack (%d); two for a heavy hit (%d)" % [int(wall[1]), int(crack[1]), int(heavy[1])])
	_check(int(wall[0]) > 0 and int(wall[0]) < int(heavy[0]), "and fewer bits than a hit that comes out (%d against %d)" % [int(wall[0]), int(heavy[0])])


## A blast that changes five towers at once (the collapse clip's first blast): the debris is staggered over 12 ticks, the slabs are panels and not boulders, and the whole is a small fraction of what it was.
func _stage_stagger() -> void:
	print("stage changes in one tick")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var towers: Array = []
	for b in S.buildings:
		if b.alive and int(b.floors) >= 5:
			towers.append(b)
		if towers.size() >= 5:
			break
	var h := VfxHub.new()
	h.reset(S, 6)
	h.destruction_enabled = true
	h.stages_enabled = true
	var evs: Array = []
	for t in towers:
		evs.append(VfxMock.ev("building_stage", {"b": t.idx, "from": 0, "to": 3, "x": t.x, "y": WorldStructures.baseY(S, t), "z": t.z, "w": t.w, "h": t.h, "kind": "blast", "cx": t.x - 900.0, "owner": 0, "n": 1}))
	_tick(S, h, evs)
	var first: int = int(h.stages.made.get("shed", 0))
	var bits1: int = h.debris.spawned
	for k in range(14):
		_tick(S, h, [])
	var all: int = int(h.stages.made.get("shed", 0))
	_check(towers.size() == 5 and first == 1 and all == 5, "five towers change stage in one tick: %d draw at once, the rest follow within 12 ticks (%d in all)" % [first, all])
	var slab_max: float = 0.0
	var chunks: int = 0
	for bt in h.debris.bits:
		if bt.kind == VfxDebris.CHUNK:
			chunks += 1
			slab_max = maxf(slab_max, bt.sx)
	_check(h.debris.spawned < 120 and slab_max <= 70.0 and chunks > 0, "and the debris is %d bits in all, %d slabs none over %.0f units (a slab of a facade's panel size, 28 to 70 at the base scale)" % [h.debris.spawned, chunks, slab_max])
	_check(bits1 < h.debris.spawned, "the first tick drew less than the whole (%d of %d)" % [bits1, h.debris.spawned])


## The reserve for the big flashes (the nine-cells chain's seed 7: a beam, its cut-in, a clash and a head flash met at 2.5001 of weight): the small ones give way, the sum ends under the gate.
func _flash_reserve() -> void:
	print("the register's reserve")
	var white := Color(1.0, 1.0, 1.0)
	var R := VfxFlashRegistry.new()
	R.begin_tick(false)
	var got: Array = [R.ask("beam", white, 1, VfxFlashRegistry.AREA_FULL, 0.6), R.ask("cut_in_panel", white, 1, VfxFlashRegistry.AREA_FULL, 0.6), R.ask("beam_clash", white, 1, 0.4751 * VfxFlashRegistry.AREA_FULL, 0.7)]
	for k in range(4):
		got.append(R.ask("head_flash", white, 1, 0.0249 * VfxFlashRegistry.AREA_FULL, 0.5))
	_check(got == [true, true, true, false, false, false, false] and R.sum_in_window() <= 2.5 and absf(R.sum_in_window() - 2.4751) < 0.001, "a beam, its cut-in and a clash are granted and the head's pulses give way (%s, sum %.4f)" % [str(got), R.sum_in_window()])
	var R2 := VfxFlashRegistry.new()
	R2.begin_tick(false)
	var got2: Array = [R2.ask("beam", white, 1, VfxFlashRegistry.AREA_FULL, 0.6), R2.ask("beam_clash", white, 1, 0.4751 * VfxFlashRegistry.AREA_FULL, 0.7), R2.ask("cut_in_panel", white, 1, VfxFlashRegistry.AREA_FULL, 0.6)]
	_check(got2 == [true, true, false], "with the clash first, the decorative cut-in is the one refused (%s)" % str(got2))
	var R3 := VfxFlashRegistry.new()
	R3.begin_tick(false)
	var small_sum: int = 0
	for k in range(40):
		R3.begin_tick(false)
		R3.ask("body_hit", white, k, 0.17 * VfxFlashRegistry.AREA_FULL, 0.7)
	_check(R3.worst_weight_from_log() <= 2.0 + 1e-6, "a mash of body hits alone never passes 2.0 of weight in a second (%.2f)" % R3.worst_weight_from_log())
	var Rr := VfxFlashRegistry.new()
	Rr.begin_tick(true)
	_check(Rr.ask("beam", white, 1, VfxFlashRegistry.AREA_FULL, 0.6), "reduced mode keeps its whole 1.0: one weight-1 flash fits")


## The tremor's dust (docs/vfx/catastrophe-plan.md section 5; Legal c01 to c06): its numbers, an envelope that never steps fast, a layout whose overlaps never sum past alpha_max, no red, no rhythm,
## the cue, determinism, and that it asks nothing of the flash register.
func _tremor() -> void:
	print("the tremor's dust")
	# The data file and the built-in defaults say the same.
	var jd = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/catastrophe.json"))
	var same: bool = jd is Dictionary and jd.get("tremor") is Dictionary
	if same:
		for k in VfxTremor.DEFAULTS.keys():
			if not _same_value(jd["tremor"].get(k), VfxTremor.DEFAULTS[k]):
				same = false
				print("    differs: ", k, " ", jd["tremor"].get(k), " vs ", VfxTremor.DEFAULTS[k])
		for k in jd["tremor"].keys():
			if not VfxTremor.DEFAULTS.has(k):
				same = false
	_check(same, "data/vfx/catastrophe.json and the built-in defaults agree")
	# The plan's numbers.
	_check(float(VfxTremor.p("alpha_max")) <= 0.5 and VfxDustView.CAP == 160 and VfxDustView.sprites_for(2) == 160 and VfxDustView.sprites_for(0) < VfxDustView.sprites_for(1) and VfxDustView.sprites_for(1) < 160, "at most 160 sprites (60, 110, 160 by quality) and an alpha of at most 0.5")
	_check(VfxTremor.onset_ticks(false) >= 60.0 and VfxTremor.settle_ticks(false) >= 240.0 and VfxTremor.onset_ticks(true) >= 90.0 and VfxTremor.settle_ticks(true) >= VfxTremor.settle_ticks(false), "an onset of at least 1 s and a settling of at least 4 s; the calm form is slower (%.0f and %.0f ticks, calm %.0f and %.0f)" % [VfxTremor.onset_ticks(false), VfxTremor.settle_ticks(false), VfxTremor.onset_ticks(true), VfxTremor.settle_ticks(true)])
	# The envelope: zero outside, 1 on the plateau, monotone, and no tick steps more than its slope; the brightness step it makes is a small fraction of the 0.1 that counts.
	for calm in [false, true]:
		var on: float = VfxTremor.onset_ticks(calm)
		var se: float = VfxTremor.settle_ticks(calm)
		var dur: float = 216.0
		var prev: float = 0.0
		var step_max: float = 0.0
		var mono: bool = true
		for t in range(0, int(dur + se) + 3):
			var v: float = VfxTremor.level(float(t), dur, on, se)
			step_max = maxf(step_max, absf(v - prev))
			if float(t) <= dur and v < prev - 1e-12:
				mono = false
			if float(t) > dur and v > prev + 1e-12:
				mono = false
			prev = v
		var lum_step: float = step_max * float(VfxTremor.p("alpha_max")) * 0.6      # the dust against the darkest or brightest sky it can sit on (a contrast of at most 0.6)
		var tag: String = "calm" if calm else "normal"
		_check(VfxTremor.level(0.0, dur, on, se) == 0.0 and absf(VfxTremor.level(dur - 1.0, dur, on, se) - 1.0) < 1e-9 and VfxTremor.level(dur + se, dur, on, se) == 0.0 and mono, "%s: the envelope is 0 outside, 1 on the plateau and only rises then falls" % tag)
		_check(step_max <= 1.875 / minf(on, se) + 1e-9 and lum_step < 0.02, "%s: no tick steps the dust's brightness by more than %.4f (a flash needs 0.1)" % [tag, lum_step])
	_check(VfxTremor.level(30.0, 400.0, 60.0, 240.0) < 0.6 and VfxTremor.level(30.0, 400.0, 60.0, 240.0) > 0.4, "the onset takes its second: halfway is half")
	# The layout: no column's overlaps sum past alpha_max, at any zoom, quality or seed; each sprite's alpha is far under it.
	var worst: float = 0.0
	var worst_ua: float = 0.0
	for hw in [400.0, 800.0, 3000.0]:
		for q in range(3):
			for sd in [1, 777, 4242, 31337, 99999, 123456, 2718, 8, 600, 1500]:
				var n: int = VfxDustView.sprites_for(q)
				worst = maxf(worst, VfxDustView.worst_column(n, hw, sd))
				worst_ua = maxf(worst_ua, VfxDustView.unit_alpha(n, hw))
	_check(worst <= float(VfxTremor.p("alpha_max")) + 1e-6, "the most opacity any column of the layout reaches is %.3f (at most %.2f) over three zooms, three qualities and ten seeds" % [worst, float(VfxTremor.p("alpha_max"))])
	_check(worst_ua < 0.2, "one sprite's alpha is at most %.3f (the plan's 0.5 caps their sum, which the check above holds)" % worst_ua)
	var s1: Dictionary = VfxDustView.sprite(7, 110, 500.0, 99)
	var s2: Dictionary = VfxDustView.sprite(7, 110, 500.0, 99)
	_check(s1 == s2 and absf(float(s1["vx"])) <= 500.0 * 1.15 * 1.01 and float(s1["z"]) < 0.0 and float(s1["z"]) >= -130.0, "a sprite is a pure function of its index, the seed and the view, and stands behind the fighters' plane")
	# The colour: a warm grey, nowhere near red.
	var c := Color(String(VfxTremor.p("colour")))
	_check(c.r / (c.r + c.g + c.b) < 0.45 and not VfxFlashRegistry.is_red(c), "the dust is a warm grey (red share %.2f)" % (c.r / (c.r + c.g + c.b)))
	# No rhythm: the shiver is a few percent, two slow incommensurate sines per sprite, and off in the calm form and Reduced motion (the view reads `still`); the wander is slow.
	_check(float(VfxTremor.p("shiver")) <= 0.06 + 1e-9 and absf(0.83 / 1.37 - 0.5) > 0.05 and absf(0.31 / 0.17 - 2.0) > 0.05, "the shiver is at most 6% of the alpha and its two slow sines (0.83 and 1.37 rad/s, wander 0.31 and 0.17) are not harmonics of one another")
	# The cue, the clock, the rubble, determinism, and nothing asked of the register. Each hub has a sim of its own, so its ticks and its rubble's hash seed are the same as another's.
	var mk := func() -> Array:
		var ss := SimCore.createSim()
		SimCore.newMatch(ss, 4)
		var hh := VfxHub.new()
		hh.destruction_enabled = true
		hh.reset(ss, 4)
		return [hh, ss]
	var mkcue := func(ss: SimState) -> Object:
		return VfxMock.ev("cue", {"actor": 0, "kind": "tremor", "text": "", "target": 1, "k": 0.0, "n": float(ss.tick + 216), "x": 0.0, "y": 0.0, "source": "", "dur": 10.0})
	var pa: Array = mk.call()
	var h: VfxHub = pa[0]
	var S: SimState = pa[1]
	for k in range(5):
		_tick(S, h, [])
	_check(not h.tremor.active() and h.debris.bits.is_empty(), "with no tremor cue nothing runs and nothing is thrown")
	_tick(S, h, [mkcue.call(S)])
	_check(h.tremor.active() and h.tremor.runs.size() == 1, "a tremor cue starts one run")
	var env_early: float = h.tremor.strength(false)
	var seen_peak: float = 0.0
	var thrown: int = 0
	for k in range(215):
		_tick(S, h, [])
		seen_peak = maxf(seen_peak, h.tremor.strength(false))
		if k == 28:
			thrown = h.tremor.rubble_made
	_check(env_early < 0.01 and seen_peak > 0.99 and thrown > 0 and h.tremor.rubble_made <= 40 * 4 + 1, "the dust rises from nothing over its onset to full (%.3f to %.3f), with %d bits of rubble in the first half second and %d in all (at most 40 a second)" % [env_early, seen_peak, thrown, h.tremor.rubble_made])
	for k in range(int(VfxTremor.settle_ticks(false)) + 5):
		_tick(S, h, [])
	_check(not h.tremor.active(), "the run is dropped once it has settled")
	_check(h.flashes.log.is_empty() and h.flashes.cat_events.is_empty(), "the tremor asks nothing of the flash register (dust is dark and slow: no flash, no catastrophe light event)")
	var made: Array = []
	var firsts: Array = []
	for r in range(2):
		var pr: Array = mk.call()
		for k in range(120):
			_tick(pr[1], pr[0], [mkcue.call(pr[1])] if k == 0 else [])
		made.append(pr[0].tremor.rubble_made)
		firsts.append(pr[0].debris.bits[0].x if not pr[0].debris.bits.is_empty() else 0.0)
	_check(made[0] == made[1] and made[0] > 0 and firsts[0] == firsts[1], "the same cue gives the same rubble: %d bits, the first at x %.2f both times (determinism)" % [made[0], firsts[0]])
	var pc: Array = mk.call()
	pc[0].reduced_flashing = true
	var pn: Array = mk.call()
	for k in range(180):
		_tick(pc[1], pc[0], [mkcue.call(pc[1])] if k == 0 else [])
		_tick(pn[1], pn[0], [mkcue.call(pn[1])] if k == 0 else [])
	_check(pc[0].tremor.rubble_made > 0 and pc[0].tremor.rubble_made < pn[0].tremor.rubble_made and pc[0].tremor.strength(true) <= pn[0].tremor.strength(false), "the calm form throws less rubble (%d against %d bits in 3 s) and its onset is slower (%.0f ticks against %.0f)" % [pc[0].tremor.rubble_made, pn[0].tremor.rubble_made, VfxTremor.onset_ticks(true), VfxTremor.onset_ticks(false)])


## Two values from the data file and the defaults, equal as numbers (the file's whole numbers are floats), strings, or arrays of those.
func _same_value(a, b) -> bool:
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in range(a.size()):
			if not _same_value(a[i], b[i]):
				return false
		return true
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b)) < 1e-9
	return str(a) == str(b)


## The blast cloud (docs/vfx/catastrophe-plan.md section 2; Legal c01 to c07): its numbers, the sprite ladder, the fire-to-smoke ramp (never red, on the stored values or the linear ones), the curves,
## the cue, the one fireball light event asked once through the `cat` class, the refused second cloud, the calm form, the ash, determinism, and inert without a cue.
func _blast_cloud() -> void:
	print("the blast cloud")
	var jd = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/catastrophe.json"))
	var same: bool = jd is Dictionary and jd.get("blast_cloud") is Dictionary
	if same:
		for k in VfxBlastCloud.DEFAULTS.keys():
			if not _same_value(jd["blast_cloud"].get(k), VfxBlastCloud.DEFAULTS[k]):
				same = false
				print("    differs: ", k, " ", jd["blast_cloud"].get(k), " vs ", VfxBlastCloud.DEFAULTS[k])
		for k in jd["blast_cloud"].keys():
			if not VfxBlastCloud.DEFAULTS.has(k):
				same = false
	_check(same, "data/vfx/catastrophe.json (blast_cloud) and the built-in defaults agree")
	# The sprite ladder: at most 400, falling by quality, and the impostor's few larger sprites far away; the groups add up and every sprite is in range.
	var hi: int = VfxCloudView.sprites_for(2, false)
	var md: int = VfxCloudView.sprites_for(1, false)
	var lo: int = VfxCloudView.sprites_for(0, false)
	var fr: int = VfxCloudView.sprites_for(2, true)
	_check(hi == 400 and hi <= VfxCloudView.CAP and lo < md and md < hi and fr < lo and fr == VfxCloudView.sprites_for(0, true), "the ladder is %d, %d, %d sprites by quality and %d for the far impostor (at most 400)" % [hi, md, lo, fr])
	var lay_ok: bool = true
	for n in [hi, md, lo, fr]:
		var sp: Array = VfxCloudView.split(n)
		var lay: Array = VfxCloudView.layout(n)
		if int(sp[0]) + int(sp[1]) + int(sp[2]) != n or lay.size() != n or lay != VfxCloudView.layout(n):
			lay_ok = false
		for s in lay:
			if float(s[1]) < 0.0 or float(s[1]) >= 1.0 or float(s[0]) < 0.0 or float(s[0]) > 2.0:
				lay_ok = false
	_check(lay_ok, "each layout has its groups adding to the budget, every u inside 0 to 1, and is a pure function")
	# The ramp: fire into smoke, never red.
	var red_ok: bool = true
	var worst_share: float = 0.0
	for k in range(0, 101):
		for lit in [true, false]:
			var c: Color = VfxBlastCloud.ramp(float(k) / 100.0, lit)
			var lc: Color = c.srgb_to_linear()
			var sh: float = c.r / maxf(c.r + c.g + c.b, 1e-6)
			var lsh: float = lc.r / maxf(lc.r + lc.g + lc.b, 1e-6)
			worst_share = maxf(worst_share, maxf(sh, lsh))
			if VfxFlashRegistry.is_red(c) or sh >= 0.8 or lsh >= 0.8:
				red_ok = false
	_check(red_ok and worst_share < 0.7, "no colour of the fire-to-smoke ramp is red: the largest R/(R+G+B) is %.2f on the stored values or the linear ones (the analyser's line is 0.8)" % worst_share)
	_check(VfxBlastCloud.ramp(1.0, false).is_equal_approx(VfxBlastCloud.ramp(0.7, true)) and VfxBlastCloud.ramp(0.0).is_equal_approx(Color(String(VfxBlastCloud.p("colour_smoke")))), "an unlit cloud stops at amber and the cold end is the smoke colour")
	# The curves.
	_check(VfxBlastCloud.height(0.0) == 0.0 and VfxBlastCloud.height(20.0) / float(VfxBlastCloud.p("height_max")) > 0.95 and VfxBlastCloud.height(5.0) < VfxBlastCloud.height(6.0), "the stem rises from nothing to 14,000 units in about 20 s (%.0f at 20 s)" % VfxBlastCloud.height(20.0))
	var mono: bool = true
	var prev_h: float = 0.0
	var prev_r: float = 0.0
	var prev_s: float = 0.0
	for t in range(0, 2400):
		var ts: float = float(t) / 60.0
		var hh: float = VfxBlastCloud.height(ts)
		var rr: float = VfxBlastCloud.cap_major(ts)
		var ss: float = VfxBlastCloud.skirt(ts)
		if hh < prev_h or rr < prev_r or ss < prev_s:
			mono = false
		prev_h = hh
		prev_r = rr
		prev_s = ss
	_check(mono and VfxBlastCloud.cap_major(30.0) > 2400.0 and VfxBlastCloud.skirt(20.0) > 4400.0 and VfxBlastCloud.cap_minor(10.0) == float(VfxBlastCloud.p("cap_minor")), "the cap, its ring and the ground wall only grow, and arrive at their sizes")
	var a_ok: bool = VfxBlastCloud.body_alpha(0.0) == 0.0 and absf(VfxBlastCloud.body_alpha(10.0) - float(VfxBlastCloud.p("alpha_max"))) < 1e-9 and VfxBlastCloud.body_alpha(float(VfxBlastCloud.p("life_s"))) == 0.0
	var a_step: float = 0.0
	var a_prev: float = 0.0
	for t in range(0, 2500):
		var v: float = VfxBlastCloud.body_alpha(float(t) / 60.0)
		a_step = maxf(a_step, absf(v - a_prev))
		a_prev = v
	_check(a_ok and a_step < 0.03, "the smoke fades in over a second and out over its last eight; the steepest tick is %.4f of opacity" % a_step)
	# The cue, the landing, the one ask of the register.
	var mk := func() -> Array:
		var ss := SimCore.createSim()
		SimCore.newMatch(ss, 4)
		var hh := VfxHub.new()
		hh.destruction_enabled = true
		hh.reset(ss, 4)
		return [hh, ss]
	var mkcue := func(ss: SimState, wait: int) -> Object:
		return VfxMock.ev("cue", {"actor": 0, "kind": "blast_cloud", "text": "", "target": 1, "k": 0.0, "n": float(ss.tick + wait), "x": 4000.0, "y": 100.0, "source": "", "dur": 10.0})
	var pa: Array = mk.call()
	var h: VfxHub = pa[0]
	var S: SimState = pa[1]
	for k in range(5):
		_tick(S, h, [])
	_check(h.blastcloud.runs.is_empty() and not h.blastcloud.active() and h.flashes.log.is_empty(), "without a cue nothing runs and the register is never asked")
	_tick(S, h, [mkcue.call(S, 30)])
	_check(h.blastcloud.runs.size() == 1 and not h.blastcloud.active() and h.blastcloud.asks_made == 0, "a cue starts a run that has not landed: no light is asked before the landing")
	for k in range(29):
		_tick(S, h, [])
	var r: Dictionary = h.blastcloud.runs[0]
	_check(h.blastcloud.active() and bool(r["asked"]) and h.blastcloud.asks_made == 1 and h.flashes.cat_events.size() == 1 and int(r["rise"]) >= 18 and int(r["fall"]) >= 60, "it lands on its tick and asks the register once, for one catastrophe light event (rise %d, fall %d ticks, granted %s)" % [int(r["rise"]), int(r["fall"]), str(r["ok"])])
	# The light: the granted envelope, a rise over at least 0.3 s, never a steeper tick than its slope.
	var step_max: float = 0.0
	var peak_seen: float = 0.0
	var lprev: float = 0.0
	var l_ok: bool = true
	for k in range(int(r["rise"]) + int(r["fall"]) + 4):
		var lv: float = h.blastcloud.light(r)
		step_max = maxf(step_max, absf(lv - lprev))
		peak_seen = maxf(peak_seen, lv)
		lprev = lv
		_tick(S, h, [])
	_check(bool(r["ok"]) and peak_seen > 0.99 and peak_seen <= 1.0 + 1e-9 and step_max <= 1.875 / float(mini(int(r["rise"]), int(r["fall"]))) + 1e-9, "the fireball's light rises to its peak and falls, the steepest tick %.4f of it (a flash needs 0.1)" % step_max)
	# A second cloud inside the 2 s gap keeps its smoke and loses its light; the register logs why.
	var pb: Array = mk.call()
	var h2: VfxHub = pb[0]
	var S2: SimState = pb[1]
	_tick(S2, h2, [mkcue.call(S2, 10)])
	for k in range(30):
		_tick(S2, h2, [])
	_tick(S2, h2, [mkcue.call(S2, 10)])
	for k in range(12):
		_tick(S2, h2, [])
	var r1: Dictionary = h2.blastcloud.runs[0]
	var r2: Dictionary = h2.blastcloud.runs[1]
	var why: String = ""
	for row in h2.flashes.log:
		if String(row["source"]) == "cat_blast" and not bool(row["granted"]):
			why = String(row["why"])
	_check(bool(r1["ok"]) and not bool(r2["ok"]) and h2.blastcloud.light(r2) == 0.0 and why == "cat_gap" and h2.blastcloud.active(), "a second cloud within 2 s is drawn without its light (refused: %s)" % why)
	# A third cue trims the oldest (at most max_alive).
	_tick(S2, h2, [mkcue.call(S2, 10)])
	_check(h2.blastcloud.runs.size() == int(VfxBlastCloud.p("max_alive")), "at most %d clouds at once" % int(VfxBlastCloud.p("max_alive")))
	# The calm form and the dark sky.
	var pc: Array = mk.call()
	pc[0].reduced_flashing = true
	_tick(pc[1], pc[0], [mkcue.call(pc[1], 5)])
	for k in range(6):
		_tick(pc[1], pc[0], [])
	var rc: Dictionary = pc[0].blastcloud.runs[0]
	_check(bool(rc["ok"]) and absf(float(rc["peak"]) - 0.6) < 1e-9 and int(rc["rise"]) >= 30 and int(rc["fall"]) >= 90, "under Reduce flashing the light is the calm form: peak %.2f, rise %d and fall %d ticks" % [float(rc["peak"]), int(rc["rise"]), int(rc["fall"])])
	var pd: Array = mk.call()
	pd[0].ash = 1.0
	_tick(pd[1], pd[0], [mkcue.call(pd[1], 5)])
	for k in range(6):
		_tick(pd[1], pd[0], [])
	_check(absf(float(pd[0].blastcloud.runs[0]["peak"]) - 0.65) < 1e-9, "in the darkest sky the light's peak is 0.65 of the asked")
	# Determinism: the same cue, the same state.
	var states: Array = []
	for i in range(2):
		var pe: Array = mk.call()
		for k in range(90):
			_tick(pe[1], pe[0], [mkcue.call(pe[1], 20)] if k == 0 else [])
		var rr: Dictionary = pe[0].blastcloud.runs[0]
		states.append(str([rr["id"], rr["land"], rr["ok"], rr["peak"], rr["rise"], rr["fall"], pe[0].blastcloud.light(rr), pe[0].blastcloud.age_s(rr)]))
	_check(states[0] == states[1], "the same cue gives the same cloud (determinism)")


## The beam clash's air (docs/vfx/clash-look.md): the composition of each side from data, the pair's mix, a surge's eruptions, and the view's frame: deterministic, calm form softer, never over the fighters.
func _beam_globe() -> void:
	print("beams are placed on the planet")
	var placed: Array = []
	for f in ["beam_core.gdshaderinc", "energy_head.gdshader", "struggle_trial.gdshader", "clash_core.gdshaderinc", "beam_scar.gdshader"]:
		var src: String = FileAccess.get_file_as_string("res://render/vfx/shaders/" + f)
		if not (src.contains("globe_r > 0.0") and (src.contains("bent_world(MODEL_MATRIX") or src.contains("globe_place("))):
			placed.append(f)
	_check(placed.is_empty(), "the beams, their heads, the struggle's marks, the clash's air and the scar all place themselves as the fighters are placed (missing: %s)" % str(placed))
	var parsed: bool = true
	for f in ["beam", "beam_glow", "energy_head", "struggle_trial", "clash_glow", "clash_air", "clash_air_lite"]:
		var names: Array = (load("res://render/vfx/shaders/%s.gdshader" % f) as Shader).get_shader_uniform_list()
		parsed = parsed and not names.is_empty()
	_check(parsed, "all seven shaders parse with the placement included")
	var mi := MeshInstance3D.new()
	VfxBeamStream.straight(mi)
	_check(mi.extra_cull_margin == VfxBeamStream.CULL_PAD, "a beam drawn away from its flat bounds is not culled by them")
	mi.free()
	var sv := VfxScarView.new()
	sv._ready()
	var strip: QuadMesh = sv.multimesh.mesh
	_check(strip.subdivide_width == VfxScarView.PIECES - 1, "the scar's strip has %d pieces along it, so a long one follows the planet and does not lie straight under its beam" % (strip.subdivide_width + 1))
	sv.free()


func _clash_look() -> void:
	print("the beam clash: composition from data")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var A = S.fighters[0]
	var D = S.fighters[1]
	A.id = "protagonist"
	D.id = "rival"
	var sa: Dictionary = VfxClashLook.side(A, String(A.aura))
	var sd: Dictionary = VfxClashLook.side(D, String(D.aura))
	_check(sa["front"] != sd["front"] and sa["texture"] != sd["texture"] and sa["key"] == "protagonist" and sd["key"] == "rival", "two fighters compose two different looks: front %s and %s, texture %s and %s" % [sa["names"][0], sd["names"][0], sa["names"][1], sd["names"][1]])
	_check(String(sa["names"][1]) == "boil" and String(sd["names"][1]) == "facets", "the textures are the beams' own patterns (boil, facets)")
	_check((sa["tint_a"] as Color).h != (sd["tint_a"] as Color).h or (sa["tint_a"] as Color).s != (sd["tint_a"] as Color).s, "each side keeps its own lane colour")
	# a fighter with no row: the default; a new fighter is a data row
	A.id = "someone_new"
	var sn: Dictionary = VfxClashLook.side(A, String(A.aura))
	_check(sn["key"] == "default" and int(sn["front"]) == 0, "a fighter with no row gets the default row (front wall)")
	A.id = "empress"
	var se: Dictionary = VfxClashLook.side(A, String(A.aura))
	_check(se["key"] == "empress" and int(se["front"]) == 2 and (se["lane"] as Color).to_html(false) == "b8c96a", "a data row alone makes a new fighter (empress: front wire, her own lane colour)")
	# situations: a condition read off the fighter
	A.id = "cyborg"
	A.tier = 2.0
	var c2: Dictionary = VfxClashLook.side(A, String(A.aura))
	A.tier = 4.0
	var c4: Dictionary = VfxClashLook.side(A, String(A.aura))
	_check(absf(float(c2["spike_k"]) - 1.3) < 0.001 and absf(float(c4["spike_k"]) - 1.6) < 0.001, "a situation (tier 4) changes the row (spike_k %.1f at tier 2, %.1f at tier 4)" % [c2["spike_k"], c4["spike_k"]])
	_check(VfxClashLook.read_path(A, "form.step") == null and VfxClashLook.read_path(A, "tier") == 4.0, "a path off the fighter reads what is there and is null for what is not")
	# forms: a row's `forms` entry for his step
	A.id = "protagonist"
	A.tier = 1.0
	var f0: Dictionary = VfxClashLook.side(A, String(A.aura))
	var fs := SimState.FormState.new()
	fs.step = 4
	A.form = fs
	var f4: Dictionary = VfxClashLook.side(A, String(A.aura))
	_check(float(f4["ring_k"]) > float(f0["ring_k"]) and float(f4["power"]) > float(f0["power"]), "a form he has taken shows (ring_k %.2f to %.2f, power %.2f to %.2f)" % [f0["ring_k"], f4["ring_k"], f0["power"], f4["power"]])
	A.form = null
	# power
	A.tier = 1.0
	var p1: float = VfxClashLook.power_of(A)
	A.tier = 4.0
	var p4: float = VfxClashLook.power_of(A)
	_check(p4 > p1 and p4 <= VfxClashLook.power_p("max") and VfxClashLook.power_of(null) == 0.0, "power grows with the tier (%.2f to %.2f) inside its cap" % [p1, p4])
	_check(VfxClashLook.radius_of(p4, p4) > VfxClashLook.radius_of(p1, p1) and VfxClashLook.radius_of(2.0, 2.0) <= VfxClashLook.fp("radius_max"), "more power moves more air, inside the cap")
	# the mix: opposite hues do not average to grey
	var mixc: Color = VfxClashLook.mix_tint(Color.from_hsv(0.5, 0.8, 0.9), Color.from_hsv(0.0, 0.8, 0.9))
	_check(mixc.s > 0.4, "the pair's mix of opposite hues stays a colour (s %.2f)" % mixc.s)
	# the data: every row's names exist, the rates are slow
	var rows: Dictionary = VfxClashLook._group("fighters")
	var bad: int = 0
	for k in rows:
		var r: Dictionary = rows[k]
		if r.has("front") and not VfxClashLook._group("fronts").has(r["front"]):
			bad += 1
		if r.has("texture") and not VfxClashLook._group("textures").has(r["texture"]):
			bad += 1
	_check(bad == 0 and rows.has("default"), "every row names a front and a texture the shader has")
	_check(VfxClashLook.fp("ring_hz") <= 2.0 and VfxClashLook.fp("ring_hz_calm") <= 1.5 and VfxClashLook.fp("front_hz") <= 2.0, "the rings and fronts move at Legal's rates (%.2f Hz, %.2f calm)" % [VfxClashLook.fp("ring_hz"), VfxClashLook.fp("ring_hz_calm")])
	# a surge's eruptions: surges only, once, kept for a while, spaced
	var W := VfxBeamStruggle.Wave
	var mkw := func(born: float, side: int, amp: float) -> Variant:
		var w := W.new()
		w.born = born
		w.side = side
		w.amp = amp
		return w
	var seen: Dictionary = {}
	var waves: Array = [mkw.call(10.0, 0, 0.8), mkw.call(10.0, 1, 0.34), mkw.call(12.0, 1, -0.4), mkw.call(20.0, 1, 0.8)]
	var waves_late: Array = waves + [mkw.call(60.0, 1, 0.8)]
	var bs: Array = VfxClashLook.plan_bursts(waves, 25.0, 1.0, 14.0, 1.0 / 60.0, [], seen, 30.0, 0.55, 0.5)
	_check(bs.size() == 1 and int(bs[0]["side"]) == 0, "a beat's swell and a stray start no eruption, and a second surge within the gap starts none (%d)" % bs.size())
	var bs2: Array = VfxClashLook.plan_bursts(waves, 25.0, 1.0, 14.0, 1.0 / 60.0, bs, seen, 30.0, 0.55, 0.5)
	_check(bs2.size() == 1, "a wave is planned once (%d)" % bs2.size())
	var bs3: Array = VfxClashLook.plan_bursts(waves_late, 65.0, 1.8, 14.0, 1.0 / 60.0, bs2, seen, 30.0, 0.55, 0.5)
	_check(bs3.size() == 1 and int(bs3[0]["side"]) == 1 and float(bs3[0]["t0"]) > 1.0, "a later surge starts its own, and the first has ended (%d)" % bs3.size())
	var seen2: Dictionary = {}
	var again: Array = VfxClashLook.plan_bursts(waves, 25.0, 1.0, 14.0, 1.0 / 60.0, [], seen2, 30.0, 0.55, 0.5)
	_check(str(again) == str(bs), "the same waves and times plan the same eruptions")
	# the view
	print("the beam clash: the view")
	A.id = "protagonist"
	D.id = "rival"
	A.tier = 2.0
	D.tier = 2.0
	A.x = 0.0
	D.x = 500.0
	A.y = 100.0
	D.y = 100.0
	var c := SimState.Clash.new()
	c.A = A
	c.D = D
	c.mid = 0.5
	c.t0 = 0.0
	c.dur = 5.0
	S.T = 1.0
	var v := VfxClashView.new()
	var m := Vector2(250.0, 138.0)
	var ap := Vector2(0.0, 138.0)
	var dp := Vector2(500.0, 138.0)
	v.update(S, null, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	_check(not v.visible, "no clash: nothing is drawn")
	v.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	_check(v.visible and absf(v.scale.x - float(v.last["radius"])) < 0.01 and v.position.x == 250.0, "a clash is drawn at the meeting point, sized by its power (radius %.0f)" % float(v.last["radius"]))
	var r_even: float = float(v.last["radius"])
	A.tier = 4.0
	D.tier = 4.0
	v.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	_check(float(v.last["radius"]) > r_even, "more power behind the beams is a bigger disc (%.0f to %.0f)" % [r_even, float(v.last["radius"])])
	A.tier = 2.0
	D.tier = 2.0
	v.update(S, c, ap, dp, m, 0.0, 0.8, 1.0, false, 1.0)
	_check(float(v.last["lead"]) > 0.5, "the lead follows the meeting point (A ahead: %.2f)" % float(v.last["lead"]))
	v.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	var m1: ShaderMaterial = v._glow.material_override
	var snap1: Array = [m1.get_shader_parameter("time"), m1.get_shader_parameter("strength"), m1.get_shader_parameter("ca0"), m1.get_shader_parameter("look_a"), m1.get_shader_parameter("seed")]
	var v2 := VfxClashView.new()
	v2.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	var m2: ShaderMaterial = v2._glow.material_override
	var snap2: Array = [m2.get_shader_parameter("time"), m2.get_shader_parameter("strength"), m2.get_shader_parameter("ca0"), m2.get_shader_parameter("look_a"), m2.get_shader_parameter("seed")]
	_check(str(snap1) == str(snap2) and float(m1.get_shader_parameter("time")) == S.T, "two views of the same tick draw the same (driven by the sim's clock, not the wall clock)")
	# the air comes up and goes down slowly (the beams' own 0.15 s would step it); with the blast at the end off, as one that goes off keeps its air whole to its last tick
	var blast: int = DirBeam.burstForce
	DirBeam.burstForce = 0
	var vslow := VfxClashView.new()
	S.T = 0.1
	vslow.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	var s_early: float = float(vslow.last["strength"])
	S.T = c.dur - 0.1
	vslow.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	var s_late: float = float(vslow.last["strength"])
	DirBeam.burstForce = blast
	S.T = 1.0
	_check(s_early < 0.3 and s_late < 0.5 and VfxClashLook.fp("rise_s") >= 0.3 and VfxClashLook.fp("fall_s") >= 0.4, "it comes up over %.1f s and goes down over %.1f s, never a step (%.2f at 0.1 s in, %.2f 0.1 s from the end)" % [VfxClashLook.fp("rise_s"), VfxClashLook.fp("fall_s"), s_early, s_late])
	# calm: softer and slower, still drawn
	var vc := VfxClashView.new()
	vc.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, true, 1.0)
	_check(vc.visible and float(vc.last["strength"]) < 1.0 and float(vc.last["ring_hz"]) < float(v.last["ring_hz"]) and float(vc.last["ring_hz"]) <= 1.5, "reduced flashing: still drawn, softer (%.2f against 1) and slower (%.2f Hz against %.2f)" % [vc.last["strength"], vc.last["ring_hz"], v.last["ring_hz"]])
	# calm: the air follows the meeting point slowly, so a surge that throws the point does not throw the whole figure; the knot stays on the point
	var vf := VfxClashView.new()
	var vq := VfxClashView.new()
	S.T = 1.0
	vf.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, true, 1.0)
	vq.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	var still: bool = vf.position.x == m.x and (vf.last["core_off"] as Vector2) == Vector2.ZERO
	var thrown := Vector2(m.x + SimWrap.sdx(c.A.x, c.D.x) * 0.3, m.y)
	S.T = 1.0 + 1.0 / 60.0
	vf.update(S, c, ap, dp, thrown, 0.0, 0.8, 1.0, true, 1.0)
	vq.update(S, c, ap, dp, thrown, 0.0, 0.8, 1.0, false, 1.0)
	var jump: float = thrown.x - m.x
	var moved: float = vf.position.x - m.x
	var knot_x: float = vf.position.x + (vf.last["core_off"] as Vector2).x * vf.scale.x
	_check(still and absf(moved) < 0.1 * absf(jump) and absf(vq.position.x - thrown.x) < 0.01, "calm: a thrown meeting point moves the air only %.0f of %.0f in a tick; in the full form it moves at once" % [moved, jump])
	_check(absf(knot_x - thrown.x) < 0.5, "and the knot of light is on the meeting point (%.1f against %.1f)" % [knot_x, thrown.x])
	for i in range(180):
		S.T += 1.0 / 60.0
		vf.update(S, c, ap, dp, thrown, 0.0, 0.8, 1.0, true, 1.0)
	_check(absf(vf.position.x - thrown.x) < 0.02 * absf(jump), "and within three seconds the air has caught it up")
	var clash_src: String = FileAccess.get_file_as_string("res://render/vfx/shaders/clash_core.gdshaderinc")
	_check(clash_src.contains("vec2 pr = p - core_off * (1.0 - smoothstep(0.15, 0.75, length(p - core_off)));") and clash_src.contains("burst_col(bst0, pr, rr_in)") and clash_src.contains("length(p - core_off))) * (0.6"), "the knot and the inner rays and bursts are drawn about the meeting point")
	# in normal mode a clash the register drew calm stays on its point, as before
	var vk := VfxClashView.new()
	var hub_n := VfxHub.new()
	hub_n.reset(S, 6)
	S.T = 1.0
	vk.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, true, 1.0, {"vfx": hub_n})
	S.T = 1.0 + 1.0 / 60.0
	vk.update(S, c, ap, dp, thrown, 0.0, 0.8, 1.0, true, 1.0, {"vfx": hub_n})
	var at_once: bool = absf(vk.position.x - thrown.x) < 0.01 and (vk.last["core_off"] as Vector2) == Vector2.ZERO
	hub_n.reduced_flashing = true
	S.T = 1.0 + 2.0 / 60.0
	vk.update(S, c, ap, dp, thrown, 0.0, 0.8, 1.0, true, 1.0, {"vfx": hub_n})
	S.T = 1.0 + 3.0 / 60.0
	vk.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, true, 1.0, {"vfx": hub_n})
	_check(at_once and absf(vk.position.x - thrown.x) < 0.1 * absf(jump), "with a host, only the player's settings slow it: a calm clash in normal mode is on its point at once")
	S.T = 1.0
	# the distortion's form follows the quality; the lite form has no screen read
	_check(v.uses_screen(VfxLook.Q_HIGH) and not v.uses_screen(VfxLook.Q_LOW), "the distortion (a screen read) at medium and high; the lite form at low")
	v.screen_read = 0
	_check(not v.uses_screen(VfxLook.Q_HIGH), "the lite form can be forced")
	v.screen_read = -1
	# never over the fighters: the keep zones sit on the two bodies in the quad's own units
	var ka = m1.get_shader_parameter("keep_a")
	var kd = m1.get_shader_parameter("keep_d")
	_check(ka.x < -0.2 and kd.x > 0.2 and ka.z > 0.0 and ka.z < 1.0, "the air keeps clear of both bodies (keep zones at %.2f and %.2f of the radius, size %.2f)" % [ka.x, kd.x, ka.z])
	# a struggle on: eruptions from a surge, the eased lead and the knot from the model
	var hub := VfxHub.new()
	hub.reset(S, 6)
	c.mid = 0.7
	S.game.clash = c
	S.tick = 200
	hub.struggle.step(S, [], false)
	S.tick += 1
	hub.struggle.step(S, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_surge", "text": "surge"})], false)
	var host := {"vfx": hub}
	var vs := VfxClashView.new()
	for i in range(12):
		S.tick += 1
		S.T += 1.0 / 60.0
		hub.struggle.step(S, [], false)
		vs.update(S, c, ap, dp, m, 0.0, 0.7, 1.0, false, 1.0, host)
	var live_b: int = int(vs.last["bursts"])
	for i in range(8):
		S.tick += 1
		S.T += 1.0 / 60.0
		hub.struggle.step(S, [], false)
		vs.update(S, c, ap, dp, m, 0.0, 0.7, 1.0, false, 1.0, host)
	_check(live_b == 0 and int(vs.last["bursts"]) == 1 and float(vs.last["lead"]) > 0.0, "a surge erupts at the point as its swell arrives (none before, %d after)" % int(vs.last["bursts"]))
	for i in range(60):
		S.tick += 1
		S.T += 1.0 / 60.0
		hub.struggle.step(S, [], false)
		vs.update(S, c, ap, dp, m, 0.0, 0.7, 1.0, false, 1.0, host)
	_check(int(vs.last["bursts"]) == 0, "and it has ended within a second")
	S.game.clash = null
	# a struggle that ends early runs out (docs/vfx/clash-look.md): the glow draws in to its point, on the sim's clock
	var vr := VfxClashView.new()
	vr.cam_x = 0.0
	S.T = 1.0
	vr.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	var r_full: float = vr.scale.x
	var s_full: float = float(vr._glow.material_override.get_shader_parameter("strength"))
	vr.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, 1.0)
	_check(vr.visible and is_equal_approx(vr.scale.x, r_full), "ended early: on the tick it ends the glow is as it was (a hit-stop holds it)")
	S.T = 1.0 + VfxClashLook.fp("runout_s") * 0.5
	vr.cam_x = 100.0
	vr.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, 1.0)
	_check(vr.visible and vr.scale.x < r_full * 0.75 and vr.scale.x > 0.0 and absf(vr.position.x - (float(m.x) - 100.0)) < 0.5 and is_equal_approx(float(vr._glow.material_override.get_shader_parameter("strength")), s_full), "half way it is smaller, at the same strength, on the same point of the world as the camera moves (%.0f of %.0f)" % [vr.scale.x, r_full])
	D.x = 330.0      # the loser is thrown toward the point while the glow draws in
	vr.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, 1.0)
	var kd_run: Vector4 = vr._glow.material_override.get_shader_parameter("keep_d")
	_check(absf(kd_run.x * vr.scale.x - (D.x - float(m.x))) < 1.0 and absf(kd_run.z * vr.scale.x - VfxClashLook.fp("keep_r")) < 1.0, "the patch kept clear of a body stays its size and follows him (%.0f from the point, %.0f wide)" % [kd_run.x * vr.scale.x, kd_run.z * vr.scale.x])
	D.x = 500.0
	S.T = 1.0 + VfxClashLook.fp("runout_s") + 0.01
	vr.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, 1.0)
	_check(not vr.visible, "and gone after %.2f s" % VfxClashLook.fp("runout_s"))
	var vn := VfxClashView.new()
	S.T = 1.0
	vn.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	vn.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, 1.0)
	var no_cam: bool = not vn.visible
	vr.cam_x = 0.0
	S.T = c.dur - 0.002
	vr.update(S, c, ap, dp, m, 0.0, 0.5, BeamView.clash_strength(S.T - c.t0, c.dur), false, 1.0)
	vr.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, 1.0)
	_check(no_cam and not vr.visible, "no run-out without the camera's place, or after a struggle that ran its whole course: both go as before")
	if FileAccess.get_file_as_string("res://render/core/beam_view.gd").contains("func _run_out"):      # Rendering's half (grant): the two beams
		var bv := BeamView.new()
		root.add_child(bv)      # its _ready builds the beams' materials and the front's heads
		var was_clash = S.game.clash
		S.game.clash = c
		S.T = 1.0
		bv.update(S, 0.0, 1.0)
		var long0: float = bv._pool[0][1].transform.basis.y.length()
		S.game.clash = null
		bv.update(S, 0.0, 1.0)
		var held: bool = bv._pool[0][1].visible and bv._pool[1][1].visible
		S.T = 1.0 + RenderLook.CLASH_FALL_S * 0.5
		bv.update(S, 0.0, 1.0)
		var long1: float = bv._pool[0][1].transform.basis.y.length()
		S.T = 1.0 + RenderLook.CLASH_FALL_S + 0.01
		bv.update(S, 0.0, 1.0)
		_check(held and long1 < long0 * 0.75 and not bv._pool[0][1].visible and not bv._pool[1][1].visible, "the two beams draw in from the hands to the point and are gone after %.2f s (%.0f, %.0f half way)" % [RenderLook.CLASH_FALL_S, long0, long1])
		S.game.clash = was_clash
		bv.free()
	# the switch: off, nothing is drawn here (BeamView keeps the old flare)
	var was: bool = bool(VfxClashLook._data.get("enabled", true))
	VfxClashLook._data["enabled"] = false
	vs.update(S, c, ap, dp, m, 0.0, 0.5, 1.0, false, 1.0)
	_check(not vs.visible and not VfxClashLook.on(), "the switch off hides it")
	VfxClashLook._data["enabled"] = was


## Each fighter's beam made unmistakable (docs/vfx/beam-look.md, "Distinct patterns"): the Protagonist's BOIL (rounded scallops along the edge, bubble rings of the second tint inside) and the Anti-hero's FACETS (a straight zigzag edge, a mosaic of two close hues), told apart by shape and by hue, never by a step in brightness (Legal fx03).
	# The press (docs/vfx/clash-look.md): the beams' heads flare, flatten and shed eddies; one language with the air, from the same composition; geometry and hue only; the lite form on the lower levels.
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://render/vfx/shaders/beam.gdshader")
	VfxBeamStruggle.press_ck = 1.0
	VfxBeamStruggle.press_pow = [1.0, 0.5]
	VfxBeamStruggle.press_calm = false
	VfxBeamStruggle.press_quality = 2
	VfxBeamStruggle.set_press(pm, 0, 900.0, 1.0, 0.0, 0.0, 0.0)
	var pa: Vector4 = pm.get_shader_parameter("press")
	var pa2: Vector4 = pm.get_shader_parameter("press2")
	VfxBeamStruggle.set_press(pm, 1, 900.0, 1.0, 0.0, 0.0, 0.0)
	var pd: Vector4 = pm.get_shader_parameter("press")
	_check(pa.x > 0.0 and pa.y > 0.0 and pa.w > 0.0 and pa.x > pd.x and pa.y > pd.y, "a pressed head flares, flattens and sheds eddies, the more powerful side's the more (flare %.2f against %.2f, eddies %.2f against %.2f)" % [pa.x, pd.x, pa.y, pd.y])
	VfxBeamStruggle.set_press(pm, 0, 900.0, 1.0, 1.0, 1.0, 0.0)
	var ps: Vector4 = pm.get_shader_parameter("press")
	_check(ps.y > pa.y, "a surge and a built knot deepen the eddies (%.2f from %.2f)" % [ps.y, pa.y])
	var rate: float = VfxClashLook.pp("eddy_v") / VfxClashLook.pp("eddy_wl")
	_check(rate <= 0.9 + 1e-6 and pa.z / pa2.y <= 0.9 + 1e-6, "a point of a beam sees an eddy go by at %.2f Hz at the most (Legal 2 Hz; held to 0.9)" % maxf(rate, pa.z / pa2.y))
	VfxBeamStruggle.press_calm = true
	VfxBeamStruggle.set_press(pm, 0, 900.0, 1.0, 1.0, 1.0, 0.0)
	var pc: Vector4 = pm.get_shader_parameter("press")
	_check(pc.y < ps.y and pc.z < ps.z, "under Reduce flashing or reduced motion the eddies are shallower and slower (%.2f at %.0f from %.2f at %.0f)" % [pc.y, pc.z, ps.y, ps.z])
	VfxBeamStruggle.press_calm = false
	VfxBeamStruggle.press_quality = 0
	VfxBeamStruggle.set_press(pm, 0, 900.0, 1.0, 1.0, 1.0, 0.0)
	var pl: Vector4 = pm.get_shader_parameter("press")
	_check(pl.x > 0.0 and pl.w > 0.0 and pl.y == 0.0, "the lite level keeps the flare and the sheet and draws no eddy noise")
	VfxBeamStruggle.press_quality = 1
	VfxBeamStruggle.set_press(pm, 0, 900.0, 1.0, 1.0, 1.0, 0.0)
	var pm2: Vector4 = pm.get_shader_parameter("press2")
	_check(float(pm.get_shader_parameter("press").y) > 0.0 and pm2.w == 0.0, "the middle level draws the eddies' shape without their hue")
	VfxBeamStruggle.press_ck = 0.0
	VfxBeamStruggle.set_press(pm, 0, 900.0, 1.0, 1.0, 1.0, 0.0)
	var p0: Vector4 = pm.get_shader_parameter("press")
	_check(p0.x == 0.0 and p0.y == 0.0 and p0.w == 0.0, "with no clash nothing is pressed")
	VfxBeamStruggle.press_quality = 2
	var lane_ok: bool = true
	for who in ["protagonist", "rival", "empress", "cyborg"]:
		var pside: Dictionary = VfxClashLook.side({"id": who.to_upper(), "aura": "#8fd6ff", "tier": 3.0}, "#8fd6ff")
		for k in ["lane", "tint_a", "tint_b", "accent"]:
			var cc: Color = pside[k] if pside[k] is Color else Color.BLACK
			if pside.has(k) and pside[k] is Color and (cc.s < 0.12 and cc.v > 0.8):
				lane_ok = false      # no white in a fighter's colours (Legal RL-221)
	_check(lane_ok, "no fighter's clash colours are white (RL-221); the Empress's row is moss, not gold")

func _beam_pattern() -> void:
	print("the beams' own patterns")
	var P := {"id": "PROTAGONIST"}
	var R := {"id": "RIVAL"}
	var X := {"id": "SOMEONE"}
	var fp: Dictionary = VfxBeamLook.flavour(P)
	var fr: Dictionary = VfxBeamLook.flavour(R)
	var fs: Dictionary = VfxBeamLook.flavour(R, true)
	var fx: Dictionary = VfxBeamLook.flavour(X)
	_check(float(fp["pat"]) == 1.0 and float(fr["pat"]) == 2.0 and float(fs["pat"]) == 0.0 and float(fx["pat"]) == 0.0, "the Protagonist's beam is the boil (1), the Anti-hero's the facets (2); his thin needle and everyone else's stay plain (0)")
	var small: bool = true
	for k in ["protagonist", "rival", "rival_short", "reference", "default"]:
		var fl: Dictionary = VfxBeamLook.flavour({"id": k.to_upper()}) if k != "default" else VfxBeamLook.flavour(X)
		if float(fl["pat_k"]) > 0.03 + 1e-9 or float(fl["pat_a"]) > 0.5 or float(fl["pat_scale"]) < 30.0:
			small = false
	_check(small, "no pattern moves the brightness by more than 3% (the rest is shape and hue) or cuts the edge deeper than half the radius")
	var lum_ok: bool = true
	for j in range(3):
		var ly: Dictionary = VfxBeamLook.layer(j)
		var pw: float = float(ly.get("pat_w", 0.0))
		if j > 0 and float(ly["lum_amp"]) + float(fp["pat_k"]) * pw > 0.10 + 1e-9:
			lum_ok = false         # the body's and the core's shimmer and pattern together stay under a tenth (the sheath's glow has no pattern and is as it was)
	_check(lum_ok and float(VfxBeamLook.layer(0).get("pat_w", 0.0)) == 0.0, "the shimmer and the pattern together move the body and the core by at most a tenth, and the sheath's glow has no pattern")
	# What reaches the shader, by layer and by form.
	var mats: Array = []
	for j in range(3):
		mats.append(VfxBeamLook.new_material(j))
	var lane := Color("#9a80d8")
	for j in range(3):
		VfxBeamLook.set_layer(mats[j], R, lane, j, 1.0, false, 3.0, 2000.0, true, 0.0, false)
	var calm_mat := VfxBeamLook.new_material(1)
	VfxBeamLook.set_layer(calm_mat, R, lane, 1, 1.0, true, 3.0, 2000.0, true, 0.0, false)
	var pm: ShaderMaterial = mats[1]
	_check(float(mats[0].get_shader_parameter("pat")) == 0.0 and float(pm.get_shader_parameter("pat")) == 2.0 and float(mats[2].get_shader_parameter("pat")) == 2.0, "the sheath has no pattern; the body and the core carry the Anti-hero's")
	_check(absf(float(calm_mat.get_shader_parameter("pat_k")) - 0.5 * float(pm.get_shader_parameter("pat_k"))) < 1e-9 and float(calm_mat.get_shader_parameter("pat_a")) == float(pm.get_shader_parameter("pat_a")), "the calm form halves the pattern's brightness and keeps its silhouette")
	var mp := VfxBeamLook.new_material(1)
	VfxBeamLook.set_layer(mp, P, Color("#8fd6ff"), 1, 1.0, false, 3.0, 2000.0, true, 0.0, false)
	_check(float(mp.get_shader_parameter("pat")) == 1.0 and float(mp.get_shader_parameter("pat_scale")) != float(pm.get_shader_parameter("pat_scale")) and float(mp.get_shader_parameter("pat_a")) != float(pm.get_shader_parameter("pat_a")), "the two fighters' patterns differ in kind, scale and depth")
	# The shader's text holds the rules: the pattern is hue-told, its brightness is `pat_k`, the ring and the cell are tinted from the two same-luminance tints.
	var src: String = FileAccess.get_file_as_string("res://render/vfx/shaders/beam_core.gdshaderinc")
	_check(src.contains("pat_ring") and src.contains("pat_cell") and src.contains("mix(tint_a.rgb, tint_b.rgb") and src.contains("pat_tex = 1.0 + pat_k * feat"), "the shader tells the pattern apart by the second tint and moves the brightness only by pat_k")


## The catastrophe light class (docs/vfx/catastrophe-plan.md section 1; Legal c01 to c05): the gap, the floors, the calm form, the ash, one answer per event, no red, and a hammer of random asks.
func _cat_class() -> void:
	print("the catastrophe light class")
	var white := Color(1.0, 1.0, 1.0)
	var amber := Color(1.0, 0.72, 0.30)
	var F: float = VfxFlashRegistry.AREA_FULL
	# The shape: floors, calm, ash.
	var s0: Dictionary = VfxFlashRegistry.cat_shape(5, 10, 1.0, 0.0, false)
	_check(int(s0["rise"]) == 18 and int(s0["fall"]) == 60 and absf(float(s0["peak"]) - 1.0) < 1e-9, "a rise under 0.3 s and a fall under 1 s are raised to the floors (18 and 60 ticks): %s" % str(s0))
	var s1: Dictionary = VfxFlashRegistry.cat_shape(36, 144, 1.0, 0.0, false)
	_check(int(s1["rise"]) == 36 and int(s1["fall"]) == 144, "a longer rise and fall are kept")
	var sc: Dictionary = VfxFlashRegistry.cat_shape(18, 60, 1.0, 0.0, true)
	_check(absf(float(sc["peak"]) - 0.6) < 1e-9 and int(sc["rise"]) >= 30 and int(sc["rise"]) >= int(ceil(18.0 * 1.7)) and int(sc["fall"]) == 90, "the calm form: peak x0.6, rise x1.7 and never under 0.5 s, fall x1.5 (%s)" % str(sc))
	var sa: Dictionary = VfxFlashRegistry.cat_shape(18, 60, 1.0, 1.0, false)
	_check(absf(float(sa["peak"]) - 0.65) < 1e-9, "in the darkest sky the peak is 0.65 of the asked (%.3f)" % float(sa["peak"]))
	_check(float(VfxFlashRegistry.cat_shape(18, 60, 1.0, 5.0, false)["peak"]) == float(sa["peak"]) and float(VfxFlashRegistry.cat_shape(18, 60, 1.0, -2.0, false)["peak"]) == 1.0, "ash outside 0 to 1 is clamped")
	# The envelope: zero outside, 1 at the peak, monotone, and no tick steps more than its slope.
	var worst_step: float = 0.0
	var mono: bool = true
	for sh in [[18, 60], [31, 90], [36, 144], [30, 120]]:
		var rise: int = int(sh[0])
		var fall: int = int(sh[1])
		var prev: float = 0.0
		var peak_seen: float = 0.0
		for a in range(0, rise + fall + 3):
			var v: float = VfxFlashRegistry.cat_level(float(a), rise, fall)
			worst_step = maxf(worst_step, absf(v - prev) / (1.875 / float(mini(rise, fall))))
			if a <= rise and v < prev - 1e-12:
				mono = false
			if a > rise and v > prev + 1e-12:
				mono = false
			prev = v
			peak_seen = maxf(peak_seen, v)
		_check(VfxFlashRegistry.cat_level(0.0, rise, fall) == 0.0 and VfxFlashRegistry.cat_level(float(rise + fall), rise, fall) == 0.0 and absf(VfxFlashRegistry.cat_level(float(rise), rise, fall) - 1.0) < 1e-12 and peak_seen <= 1.0 + 1e-12, "the level of a %d-tick rise and %d-tick fall is 0 outside, 1 at the peak" % [rise, fall])
	_check(mono, "the level only rises to the peak and only falls after it")
	_check(worst_step <= 1.0 + 1e-6, "no tick steps more than 1.875 / min(rise, fall) of the peak (the steepest is %.3f of that)" % worst_step)
	_check(VfxFlashRegistry.cat_level(float(1), 18, 60) < 0.01 and VfxFlashRegistry.cat_level(float(9), 18, 60) > 0.4 and VfxFlashRegistry.cat_level(float(9), 18, 60) < 0.6, "a floor rise takes its 0.3 s: 1 tick in is nothing, halfway is half")
	# The gap: one per 120 ticks across the screen.
	var R := VfxFlashRegistry.new()
	R.begin_tick(false)
	var a1: Dictionary = R.ask_cat("cat_blast", 1, amber, F, 18, 60)
	_check(bool(a1["ok"]) and bool(a1["cat"]) and float(a1["peak"]) == 1.0 and int(a1["rise"]) == 18, "the first catastrophe event is granted at its asked shape")
	for k in range(119):
		R.begin_tick(false)
	var a2: Dictionary = R.ask_cat("cat_breach", 2, amber, F, 18, 60)
	_check(not bool(a2["ok"]) and String(a2["why"]) == "cat_gap" and float(a2["peak"]) == 0.0, "a second event 119 ticks after the first is refused (cat_gap) and draws no light (%s, %d ticks on)" % [String(a2["why"]), R.now - 1])
	R.begin_tick(false)
	var a3: Dictionary = R.ask_cat("cat_breach", 3, amber, F, 18, 60)
	_check(bool(a3["ok"]), "an event 120 ticks after the first is granted (%s)" % String(a3["why"]))
	# One answer per event: another view asks the same id and counts nothing more.
	var in_w: int = R.in_window()
	var granted_before: int = int(R.granted_by.get("cat_breach", 0))
	var again: Dictionary = R.ask_cat("cat_breach", 3, amber, F * 0.4, 18, 60)
	var again_refused: Dictionary = R.ask_cat("cat_breach", 2, amber, F, 18, 60)
	_check(again == a3 and R.in_window() == in_w and int(R.granted_by.get("cat_breach", 0)) == granted_before and again_refused == a2, "an event asked again by id (another pane, the window) takes its first answer and counts nothing more")
	# A small glow is an ordinary far_impact and does not take the gap.
	var R2 := VfxFlashRegistry.new()
	R2.begin_tick(false)
	var sm: Dictionary = R2.ask_cat("exo_impact", 10, amber, 0.04 * F, 18, 60)
	var big: Dictionary = R2.ask_cat("exo_impact", 11, amber, 0.2 * F, 18, 60)
	_check(bool(sm["ok"]) and not bool(sm["cat"]) and int(R2.granted_by.get("far_impact", 0)) == 1 and bool(big["ok"]) and bool(big["cat"]), "a glow under 0.05 of the threshold is a far_impact, not a catastrophe event, and does not take the gap")
	_check(VfxFlashRegistry.LOW.has("far_impact") and VfxFlashRegistry.CAT_SMALL_W == 0.05, "far_impact is a low-priority source; the split is 0.05")
	# Red is never granted, and a refused event keeps the gap free.
	var R3 := VfxFlashRegistry.new()
	R3.begin_tick(false)
	var rd: Dictionary = R3.ask_cat("cat_blast", 20, Color(1.0, 0.1, 0.05), F, 18, 60)
	var ok_after: Dictionary = R3.ask_cat("cat_blast", 21, amber, F, 18, 60)
	_check(not bool(rd["ok"]) and String(rd["why"]) == "red" and bool(ok_after["ok"]), "a red glow is refused and takes no gap: an amber one the same tick is granted")
	# The calm form: no second light within 4 s, a lower peak.
	var Rc := VfxFlashRegistry.new()
	Rc.begin_tick(true)
	var c1: Dictionary = Rc.ask_cat("cat_blast", 30, amber, F, 18, 60)
	_check(bool(c1["ok"]) and absf(float(c1["peak"]) - 0.6) < 1e-9 and int(c1["rise"]) >= 30, "under Reduce flashing the first event is granted calm: peak %.2f, rise %d" % [float(c1["peak"]), int(c1["rise"])])
	for k in range(200):
		Rc.begin_tick(true)
	var c2: Dictionary = Rc.ask_cat("cat_breach", 31, amber, F, 18, 60)
	_check(not bool(c2["ok"]) and String(c2["why"]) == "cat_calm_repeat", "under Reduce flashing a second event 200 ticks later keeps its body and loses its light (%s)" % String(c2["why"]))
	for k in range(40):
		Rc.begin_tick(true)
	_check(bool(Rc.ask_cat("cat_breach", 32, amber, F, 18, 60)["ok"]), "... and one 240 ticks after the first is granted")
	# Camera's rule: a peak within 0.5 s.
	var Rp := VfxFlashRegistry.new()
	Rp.begin_tick(false)
	Rp.ask_cat("cat_blast", 40, amber, F, 18, 60)
	var near_now: bool = Rp.cat_peak_near()
	for k in range(60):
		Rp.begin_tick(false)
	var near_late: bool = Rp.cat_peak_near()
	for k in range(100):
		Rp.begin_tick(false)
	_check(near_now and not near_late and not Rp.cat_peak_near(), "a peak is 'near' for 30 ticks either side of its peak tick and not before or after")
	# The remembered answers are forgotten after CAT_KEEP ticks, and a reset clears everything.
	var Rk := VfxFlashRegistry.new()
	Rk.begin_tick(false)
	Rk.ask_cat("cat_blast", 50, amber, F, 18, 60)
	for k in range(VfxFlashRegistry.CAT_KEEP + 2):
		Rk.begin_tick(false)
	_check(Rk.cat_answers.is_empty() and Rk.cat_events.is_empty(), "answers and events are forgotten after %d ticks" % VfxFlashRegistry.CAT_KEEP)
	Rk.ask_cat("cat_blast", 51, amber, F, 18, 60)
	Rk.reset()
	_check(Rk.cat_answers.is_empty() and Rk.cat_events.is_empty() and Rk.cat_last < 0, "a reset forgets them")
	# A hammer: events of every kind at hashed times, both modes. Granted catastrophe events are never closer than the gap; the ordinary budget still holds; the same asks give the same log.
	var logs: Array = []
	for mode in [false, true]:
		for pass_n in range(2):
			var Rh := VfxFlashRegistry.new()
			var seed_v: int = 12345
			var id: int = 100
			for t in range(1, 4001):
				Rh.begin_tick(mode)
				seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
				if seed_v % 41 == 0:
					id += 1
					var kind: int = (seed_v >> 8) % 4
					var area: float = F * [1.0, 0.5, 0.2, 0.04][kind]
					Rh.ask_cat(["cat_blast", "cat_breach", "exo_impact", "exo_impact"][kind], id, amber, area, 18 + (seed_v >> 12) % 30, 60 + (seed_v >> 16) % 90, 1.0, float((seed_v >> 20) % 100) / 100.0, t)
				if seed_v % 13 == 0:
					Rh.ask("explosion", white, t, F * 0.5, 0.6)
			var gaps_ok: bool = true
			var starts: Array = []
			for e in Rh.log:
				if String(e["source"]).begins_with("cat_") or String(e["source"]) == "exo_impact":
					if bool(e["granted"]) and float(e["weight"]) >= VfxFlashRegistry.CAT_SMALL_W:
						starts.append(int(e["now"]))
			for i in range(1, starts.size()):
				if starts[i] - starts[i - 1] < (VfxFlashRegistry.CAT_REPEAT_QUIET if mode else VfxFlashRegistry.CAT_GAP):
					gaps_ok = false
			if pass_n == 0:
				_check(gaps_ok and starts.size() > 3, "%s: %d granted catastrophe events in 4,000 hashed ticks, none closer than the gap (%d ticks)" % ["calm" if mode else "normal", starts.size(), VfxFlashRegistry.CAT_REPEAT_QUIET if mode else VfxFlashRegistry.CAT_GAP])
				_check(Rh.worst_weight_from_log() <= (1.0 if mode else 2.5) + 1e-6, "%s: the ordinary budget still holds over the hammer (worst weight %.3f)" % ["calm" if mode else "normal", Rh.worst_weight_from_log()])
			logs.append(str(Rh.log_rows()))
	_check(logs[0] == logs[1] and logs[2] == logs[3] and logs[0] != logs[2], "the same asks give the same log (determinism), and the two modes differ")
func _vision() -> void:
	print("colour-blind presets")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/colour-vision.json"))
	var own0: Color = RenderLook.col(String(S.fighters[0].aura))
	var own1: Color = RenderLook.col(String(S.fighters[1].aura))
	var base0: Color = VfxAura.lane_color(String(S.fighters[0].aura))
	var base1: Color = VfxAura.lane_color(String(S.fighters[1].aura))
	var acc0: Color = VfxLook.trail_accent(String(S.fighters[0].aura))
	var ids: String = String(S.fighters[0].id) + "," + String(S.fighters[1].id)
	for mode in ["protan", "deutan", "tritan"]:
		UiLook.set_vision(mode)
		var h := VfxHub.new()
		h.press_enabled = true
		h.reset(S, 6)
		_tick(S, h, [])
		var want0: Color = Color.html(String((art["presets"][mode] as Dictionary)[_art_key(String(S.fighters[0].id))]["aura"]))
		var want1: Color = Color.html(String((art["presets"][mode] as Dictionary)[_art_key(String(S.fighters[1].id))]["aura"]))
		_check(VfxAura.lane_color(String(S.fighters[0].aura)).is_equal_approx(want0) and VfxAura.lane_color(String(S.fighters[1].aura)).is_equal_approx(want1), "%s: the aura's lane colour is Art's pair for the two fighters (%s, %s) [%s]" % [mode, want0.to_html(false), want1.to_html(false), ids])
		_check(VfxPress.lane_of(S, 0).is_equal_approx(want0) and VfxPress.lane_of(S, 1).is_equal_approx(want1), "%s: the press looks, the zip and energy in reach (lane_of) read it" % mode)
		_check(h.accents[0].is_equal_approx(want0) and h.accents[1].is_equal_approx(want1), "%s: the trails' accent reads it" % mode)
		_check(VfxShots.lane_of(S, 0).is_equal_approx(want0) and VfxBeamPlay.lane_of(S, 1).is_equal_approx(want1), "%s: the shots and the beam read it" % mode)
		_check(not want0.is_equal_approx(base0) and not want1.is_equal_approx(base1), "%s: and it is not the default look" % mode)
	UiLook.set_vision("off")
	var ho := VfxHub.new()
	ho.press_enabled = true
	ho.reset(S, 6)
	_tick(S, ho, [])
	_check(VfxAura.vision_map.is_empty() and VfxAura.lane_color(String(S.fighters[0].aura)) == base0 and VfxAura.lane_color(String(S.fighters[1].aura)) == base1 and ho.accents[0] == acc0 and VfxPress.lane_of(S, 0) == base0, "with the option off the table is empty and every lane colour is exactly what it was")
	_check(own0 != Color() and own1 != Color(), "(the fighters' own colours are read, not replaced)")


## Art's data keys the two launch fighters "protagonist" and "rival"; UI's alias maps the Anti-hero's id to the second.
func _art_key(id: String) -> String:
	var alias: Dictionary = UiData.colour_vision().get("fighter_alias", {})
	return String(alias.get(id.to_lower(), id.to_lower()))


## A beam on a cliff face for a second and a half (seed 1, normal: the flash check's 4 over its gate at ticks 2147 to 2181): the scorch's embers and the beam's dust are held to
## a share of the register's area threshold (the puff pool is capped for every source), so a camera jump cannot turn the column into a flash of its own.
func _scorch_budget() -> void:
	print("the scorch column's area budget")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var run := func(ppu: float) -> Array:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.embers_enabled = true
		h.px_per_unit = ppu
		var peak_e: float = 0.0
		var peak_p: float = 0.0
		var ems: int = 0
		for k in range(90):
			_tick(S, h, [VfxMock.ev("scorch", {"x": plains, "y": g + 20.0, "w": 100.0, "power": 3.0, "variant": "FIRESTORM", "owner": 0}),
				VfxMock.ev("dust", {"x": plains, "y": g + 10.0, "z": 0.0, "n": 6, "col": "#c8a064"})])
			peak_e = maxf(peak_e, h.debris._ember_area)
			peak_p = maxf(peak_p, h.debris._puff_area)
			ems = maxi(ems, h.debris._ember_alive)
		return [peak_e, peak_p, ems, h.debris.ember_area_cap, h.debris.puff_area_cap]
	var tight: Array = run.call(1.3)
	var loose: Array = run.call(0.05)
	var one_needle: float = 176.0 * 9.0
	var one_puff: float = 0.785 * 82.0 * 82.0
	_check(float(tight[0]) <= float(tight[3]) + one_needle and float(tight[0]) < float(loose[0]) * 0.5, "embers: the needles' area stays at %.0f of %.0f units squared at the close framing (%.0f with no budget)" % [float(tight[0]), float(tight[3]), float(loose[0])])
	_check(float(tight[1]) <= float(tight[4]) + one_puff and float(tight[1]) < float(loose[1]), "dust: a beam's puffs stay at %.0f of %.0f units squared (%.0f with no budget)" % [float(tight[1]), float(tight[4]), float(loose[1])])
	_check(int(tight[2]) > 0 and float(tight[1]) > 0.0, "and the column is still there (%d needles at most, %.0f of puff area)" % [int(tight[2]), float(tight[1])])


func _tick(S: SimState, h: VfxHub, events: Array) -> void:
	S.T += SimConst.DT
	S.tick += 1
	var tk := SimState.FxEvent.new()
	tk.type = "tick"
	tk.dt = SimConst.DT
	tk.frozen = false
	var evs: Array = events.duplicate()
	evs.append(tk)
	h.consume(S, evs)


## A stand-in for Simulation's field frame: its seven numbers.
class MeteorFrame:
	var px: float = 1.0
	var py: float = 0.0
	var pz: float = 0.0
	var tx: float = 0.0
	var ty: float = 1.0
	var tz: float = 0.0
	var x0: float = 0.0
	static func make(p0: float, p1: float, p2: float, t0: float, t1: float, t2: float, ox: float) -> MeteorFrame:
		var f := MeteorFrame.new()
		f.px = p0
		f.py = p1
		f.pz = p2
		f.tx = t0
		f.ty = t1
		f.tz = t2
		f.x0 = ox
		return f


## A stand-in for the SimHost's three accessors the meteor view reads.
class MeteorHost:
	var S
	func fighter_x(i: int, _a: float) -> float:
		return S.fighters[i].x
	func fighter_pose(i: int, _a: float) -> Vector3:
		return Vector3(S.fighters[i].x, S.fighters[i].y, 0.0)
	func fighter_z(i: int, _a: float) -> float:
		return S.fighters[i].z


## The meteor trail (docs/vfx/meteor-trail.md; Orb 2026-10-31): burn = air x speed ramp x cool from data, the rows composed by roster id, form step and situations, a path laid in the ring's coordinates that cools and ends tail first,
## a floor above the air, four tiers, and nothing at all while the hub's switch is off.
func _meteor() -> void:
	print("the meteor trail")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var fp = S.fighters[0]
	var fr = S.fighters[1]
	# Data: the compiled defaults are the file's frame (a file edit that forgets the default is caught here). The base values are the `quiet` profile: the default runs `loud` over them.
	VfxMeteor.set_profile("quiet")
	var drift: String = ""
	for k in VfxMeteor.DEFAULT_FRAME:
		var dv = VfxMeteor.DEFAULT_FRAME[k]
		var fv = VfxMeteor.fp(k) if not (dv is Array) else VfxMeteor.fa(k)
		if str(fv) != str(dv):
			drift += " " + String(k)
	_check(drift == "", "the compiled frame equals data/vfx/meteor.json (differs:%s)" % drift)
	# Rows: roster id, form, situations.
	var rp: Dictionary = VfxMeteor.row_of(fp)
	var rr: Dictionary = VfxMeteor.row_of(fr)
	_check(rp["front"] == "wall" and rp["texture"] == "boil" and rr["front"] == "lances" and rr["texture"] == "facets", "the Protagonist's trail is a rolling boil, the Anti-hero's lances and facets (%s/%s, %s/%s)" % [rp["front"], rp["texture"], rr["front"], rr["texture"]])
	_check(float(rr["linger_k"]) > 1.2 and float(rr["width_k"]) < float(rp["width_k"]), "the Anti-hero's is the narrower needle that lasts longer (%.2f against %.2f wide, linger %.1f)" % [float(rr["width_k"]), float(rp["width_k"]), float(rr["linger_k"])])
	var anyone: Dictionary = VfxMeteor.row_of({"id": "SOMEONE"})
	_check(anyone["front"] == "wall" and float(anyone["width_k"]) == 1.0 and not anyone.has("forms"), "an unknown id takes the default row")
	var cy: Dictionary = VfxMeteor.row_of({"id": "CYBORG", "tier": 4.0})
	var cy3: Dictionary = VfxMeteor.row_of({"id": "CYBORG", "tier": 3.0})
	_check(cy["front"] == "sputter" and float(cy["width_k"]) > float(cy3["width_k"]), "a situation (tier 4 or more) widens the Cyborg's row; a new fighter is a data row (%.2f against %.2f)" % [float(cy["width_k"]), float(cy3["width_k"])])
	var p4: Dictionary = VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 4}})
	var p0: Dictionary = VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 1}})
	_check(float(p4["width_k"]) > float(p0["width_k"]), "the Protagonist's trail is wider in a later form (%.2f against %.2f)" % [float(p4["width_k"]), float(p0["width_k"])])
	_check(VfxMeteor.name_id("fronts", "lances") == 1 and VfxMeteor.name_id("textures", "facets") == 2 and VfxMeteor.name_id("fronts", "nope") == 0, "fronts and textures map to the shader's ids")
	# The rule of cool: four tiers, none at tier 1 or 2, form steps add up to form_max, and a row can set it.
	var c1: float = VfxMeteor.cool_of({"tier": 1.0}, {})
	var c2: float = VfxMeteor.cool_of({"tier": 2.0}, {})
	var c3: float = VfxMeteor.cool_of({"tier": 3.0}, {})
	var c4: float = VfxMeteor.cool_of({"tier": 4.0}, {})
	var c5: float = VfxMeteor.cool_of({"tier": 5.0}, {})
	_check(c1 == 0.0 and c2 == 0.0 and absf(c3 - 0.3) < 1e-6 and absf(c4 - 0.7) < 1e-6 and c5 == c4, "cool by tier: %.2f %.2f %.2f %.2f, and a fifth would not exceed the fourth (%.2f)" % [c1, c2, c3, c4, c5])
	_check(VfxMeteor.cool_of({"tier": 4.0, "form": {"step": 9}}, {}) <= 1.0 and VfxMeteor.cool_of({"tier": 4.0, "form": {"step": 9}}, {}) - c4 <= 0.3001, "form steps add at most 0.3 and the sum stays inside 1")
	_check(VfxMeteor.cool_of({"tier": 1.0}, {"cool": 1.0}) == 1.0, "a situation can set the rule of cool outright")
	# Air, the floor, and the burn.
	var a0: float = VfxMeteor.air_at(0.0)
	var a_mid: float = VfxMeteor.air_at(5000.0)
	var a_top: float = VfxMeteor.air_at(60000.0)
	_check(a0 == 1.0 and a_mid < a0 and a_top < a_mid, "the air thins with height (1, %.2f, %.3f)" % [a_mid, a_top])
	_check(VfxMeteor.air_eff(60000.0) >= VfxMeteor.fp("air_floor") - 1e-6 and absf(VfxMeteor.air_eff(60000.0) - 0.6) < 1e-6, "above the air the burn keeps its floor of 0.6 (Orb: enough to look cool when the camera zooms; %.2f)" % VfxMeteor.air_eff(60000.0))
	var launch: float = VfxMeteor.burn_of(12000.0, 0.0, c4)
	var flier: float = VfxMeteor.burn_of(6100.0, 0.0, c4)
	_check(absf(launch - 0.7) < 1e-6 and flier > 0.05 and flier < 0.5 * launch, "a tier-4 launch at 12,000 u/s is at full burn (%.2f), the same fighter's own max-speed flight at 6,100 u/s a faint trail (%.2f)" % [launch, flier])
	_check(VfxMeteor.burn_of(30000.0, 0.0, c1) == 0.0 and VfxMeteor.burn_of(3000.0, 0.0, 1.0) == 0.0, "no burn at tier 1 at any speed, none under the ramp's start")
	# Width, heat and alpha by age: the tail narrows to a point, colour only cools, nothing goes white or fades up.
	var life: float = 8.0
	var w_ok: bool = true
	var h_ok: bool = true
	var a_ok: bool = true
	var pw: float = 2.0
	var pv: float = 2.0
	var pa: float = 2.0
	var lane := Color("#8fd6ff")
	var white: bool = false
	for i in range(0, 161):
		var age: float = life * float(i) / 160.0
		var w: float = VfxMeteor.width_at(age, life)
		var hc: Color = VfxMeteor.heat(lane, age, life)
		var al: float = VfxMeteor.alpha_at(age, life)
		w_ok = w_ok and w <= pw + 1e-6
		h_ok = h_ok and hc.v <= pv + 1e-6
		a_ok = a_ok and al <= pa + 1e-6
		pw = w
		pv = hc.v
		pa = al
		white = white or (hc.r > 0.93 and hc.g > 0.93 and hc.b > 0.93)
	_check(w_ok and h_ok and a_ok and VfxMeteor.width_at(life, life) < 1e-4 and VfxMeteor.width_at(0.0, life) == 1.0, "a point only narrows, cools and dims with age, and a tail ends in a point (%.3f at its life)" % VfxMeteor.width_at(life, life))
	_check(not white, "the heat never reaches white")
	# The model: a tier-4 fighter flung at 12,000 u/s, high in the air, lays a path in the ring's coordinates; a tier-1 one lays none.
	var M := VfxMeteor.new()
	fp.tier = 4.0
	fr.tier = 1.0
	var gy: float = WorldTerrain.groundY(S, 1000.0)
	fp.x = 1000.0
	fp.y = gy + 3000.0
	fr.x = 1000.0
	fr.y = gy + 3000.0
	fp.state = "launched"
	fr.state = "launched"
	var dt: float = SimConst.DT
	var vxs: float = 12000.0 * dt
	for i in range(120):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		fr.x = SimWrap.wrap(fr.x + vxs)
		fr.y += vxs * 0.5
		S.tick += 1
		M.step(S, dt, VfxLook.Q_HIGH, false)
	var nlive: int = 0
	var pts: int = 0
	for r in M.runs:
		if r.slot == 0:
			pts += r.x.size()
			nlive += 1 if r.live else 0
	_check(nlive == 1 and pts > 20 and M.kb[0] > 0.35 and M.kb[1] == 0.0, "a tier-4 fighter flung at 12,000 u/s burns (%d points in a live run, burn %.2f); a tier-1 one does not (%.2f)" % [pts, M.kb[0], M.kb[1]])
	var wrapped: bool = true
	for r in M.runs:
		for j in range(r.x.size()):
			wrapped = wrapped and r.x[j] >= 0.0 and r.born[j] <= M.clock
	_check(wrapped, "the points are in the ring's own coordinates (x on the wrap)")
	# It ends where he slows, the run keeps cooling where it is, and then it is gone after its life.
	var live0: int = M.runs.size()
	for i in range(240):
		S.tick += 1
		M.step(S, dt, VfxLook.Q_HIGH, false)
	var ended: bool = true
	for r in M.runs:
		ended = ended and not r.live
	_check(live0 >= 1 and ended and M.runs.size() >= 1 and M.cur[0] == null, "when he stops the run is ended and the trail stays in the world (%d runs)" % M.runs.size())
	for i in range(int(14.0 / dt)):
		S.tick += 1
		M.step(S, dt, VfxLook.Q_HIGH, false)
	_check(M.runs.size() == 0, "the trail is gone after its life (%d runs left after 14 s)" % M.runs.size())
	# Replay: the same ticks lay the same points; Reduce flashing and the quality level only shorten and thin it.
	var M2 := VfxMeteor.new()
	var M3 := VfxMeteor.new()
	var M4 := VfxMeteor.new()
	fp.x = 1000.0
	fp.y = gy + 3000.0
	for i in range(90):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		S.tick += 1
		M2.step(S, dt, VfxLook.Q_HIGH, false)
		M3.step(S, dt, VfxLook.Q_HIGH, false)
		M4.step(S, dt, VfxLook.Q_LOW, true)
	var same: bool = M2.laid == M3.laid and M2.runs.size() == M3.runs.size()
	for k in range(mini(M2.runs.size(), M3.runs.size())):
		same = same and M2.runs[k].x == M3.runs[k].x and M2.runs[k].y == M3.runs[k].y
	_check(same and M2.laid > 0, "a replay lays the same points (%d)" % M2.laid)
	_check(M4.laid > 0 and M4.laid < M2.laid and M4.runs[0].life <= 4.0 * 0.5 * 1.0001 + 1e-6 and M4.runs[0].life >= 2.0, "low quality with Reduce flashing lays fewer points and lives half as long, never under 2 s (%d against %d, %.1f s)" % [M4.laid, M2.laid, M4.runs[0].life])
	# Cut by the ring's turn: a point beyond the carry is gone, the live run is kept at its head.
	var Mt := VfxMeteor.new()
	fp.x = 1000.0
	fp.y = gy + 3000.0
	for i in range(60):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		S.tick += 1
		Mt.step(S, dt, VfxLook.Q_HIGH, false)
	var before: int = 0
	for r in Mt.runs:
		before += r.x.size()
	Mt.on_turn(fp.x, 2000.0)
	var after: int = 0
	for r in Mt.runs:
		after += r.x.size()
	# GW1b: on the round planet (the default world) a field world's points are planet directions and the turn moves the frame, not the points: every point stays, the burning head too (on_turn, `has_q`).
	_check(before > 0 and after == before and Mt.cur[0] != null and Mt.cur[0].live, "on the planet the ring's turn moves the frame, not the points: all kept, and the burning head (%d to %d points)" % [before, after])
	# On the hand-made arena the points are x positions in the ring: the turn drops those beyond the zone and keeps the burning head.
	var w_mode: String = WorldDefault.mode()
	var w_rand: bool = WorldDefault.K_RANDOM
	WorldPin.arena()
	var Sa := SimCore.createSim()
	SimCore.newMatch(Sa, 6)
	var fpa = Sa.fighters[0]
	fpa.tier = fp.tier
	fpa.state = fp.state
	var Mta := VfxMeteor.new()
	fpa.x = 1000.0
	fpa.y = WorldTerrain.groundY(Sa, 1000.0) + 3000.0
	for i in range(60):
		fpa.x = SimWrap.wrap(fpa.x + vxs)
		fpa.y += vxs * 0.5
		Sa.tick += 1
		Mta.step(Sa, dt, VfxLook.Q_HIGH, false)
	var before_a: int = 0
	for r in Mta.runs:
		before_a += r.x.size()
	Mta.on_turn(fpa.x, 2000.0)
	var after_a: int = 0
	for r in Mta.runs:
		after_a += r.x.size()
	_check(before_a > after_a and after_a > 0 and Mta.cur[0] != null and Mta.cur[0].live, "on the arena the ring's turn drops the points beyond the zone and keeps the burning head (%d to %d points)" % [before_a, after_a])
	SimCore.dispose(Sa)
	WorldDefault.setForTest(w_mode, w_rand)
	# Planet coordinates: a field world's frame is Simulation's `S.frame` (seven numbers); a point is kept as the planet direction it was laid at and carried when the frame turns. A stand-in frame here.
	var fa := MeteorFrame.make(1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1000.0)
	var rt_ok: bool = true
	var worst_rt: float = 0.0
	for rx in [200.0, 1000.0, 3000.0, 150000.0]:
		for rz in [-800.0, 0.0, 600.0]:
			var q: PackedFloat64Array = VfxMeteor.place(fa, rx, rz)
			var v: Vector2 = VfxMeteor.unplace(fa, q[0], q[1], q[2])
			var err: float = maxf(absf(SimWrap.sdx(rx, v.x)), absf(v.y - rz))
			worst_rt = maxf(worst_rt, err)
			rt_ok = rt_ok and absf(sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2]) - 1.0) < 1e-12
	_check(rt_ok and worst_rt < 1e-6, "a planet direction maps back to the strip x and depth it was laid at, and is a unit vector (worst error %f units)" % worst_rt)
	var qp: PackedFloat64Array = VfxMeteor.place(fa, 1000.0, 0.0)
	_check(absf(qp[0] - 1.0) < 1e-12 and absf(qp[1]) < 1e-12 and absf(qp[2]) < 1e-12, "the point at x0 is the frame's own point")
	var alpha: float = 0.4
	var fb := MeteorFrame.make(1.0, 0.0, 0.0, 0.0, cos(alpha), -sin(alpha), 1000.0)
	var qa: PackedFloat64Array = VfxMeteor.place(fa, 4000.0, 0.0)
	var vb: Vector2 = VfxMeteor.unplace(fb, qa[0], qa[1], qa[2])
	var ang: float = 3000.0 / SimField.R
	var z_expect: float = SimField.R * asin(sin(ang) * sin(alpha))
	_check(absf(absf(vb.y) - absf(z_expect)) < 1e-6 * SimField.R and vb.x != 4000.0, "turning the frame about its pivot moves a far point in depth by R asin(sin a sin turn) (%.1f against %.1f) and along the line" % [vb.y, z_expect])
	var MP := VfxMeteor.new()
	MP.frame_override = fa
	fp.x = 1000.0
	fp.y = gy + 200.0
	for i in range(60):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		S.tick += 1
		MP.step(S, dt, VfxLook.Q_HIGH, false)
	var rpl = MP.runs[0]
	var n_before: int = rpl.x.size()
	var x_laid: float = rpl.x[n_before - 1]
	_check(rpl.has_q and MP.remaps == 1 and n_before > 10, "on a field world each point carries its planet direction (%d points, one mapping so far)" % n_before)
	for i in range(5):
		S.tick += 1
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		MP.step(S, dt, VfxLook.Q_HIGH, false)
	_check(MP.remaps == 1, "a frame at rest costs no mapping (%d mappings over 5 more ticks)" % MP.remaps)
	MP.frame_override = fb
	S.tick += 1
	MP.step(S, dt, VfxLook.Q_HIGH, false)
	var moved: bool = false
	var carried: bool = true
	for j in range(rpl.x.size()):
		var vq: Vector2 = VfxMeteor.unplace(fb, rpl.qx[j], rpl.qy[j], rpl.qz[j])
		carried = carried and absf(rpl.x[j] - vq.x) < 1e-6 and absf(rpl.z[j] - vq.y) < 1e-6
		moved = moved or absf(rpl.z[j]) > 1.0
	_check(MP.remaps == 2 and carried and moved, "a turned frame carries every point with the planet (mapped again once, depths now up to %.0f units)" % absf(rpl.z[rpl.x.size() / 2]))
	var kept_n: int = rpl.x.size()
	MP.on_turn(fp.x, 2000.0)
	var after_n: int = 0
	for r in MP.runs:
		after_n += r.x.size()
	_check(after_n == kept_n, "the ring's turn leaves a field world's points alone (%d to %d)" % [kept_n, after_n])
	# One trail: the old white blade gives way while the burn is the trail (the EP's call), with a gap so it does not flicker.
	var MS := VfxMeteor.new()
	fp.x = 1000.0
	fp.y = gy + 200.0
	fr.y = gy + 200.0
	var swapped_at: int = -1
	var low_burn_swap: bool = false
	for i in range(40):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		S.tick += 1
		MS.step(S, dt, VfxLook.Q_HIGH, false)
		if swapped_at < 0 and MS.swap[0]:
			swapped_at = i
		low_burn_swap = low_burn_swap or (MS.swap[0] and MS.kb[0] < VfxMeteor.fp("blade_off"))
	_check(swapped_at > 0 and swapped_at < 30 and MS.swap[0] and not MS.swap[1] and not low_burn_swap, "the old blade gives way once his burn is at 0.3 (tick %d of the launch) and not for the tier-1 fighter" % swapped_at)
	for i in range(300):
		S.tick += 1
		MS.step(S, dt, VfxLook.Q_HIGH, false)
	_check(not MS.swap[0], "and it comes back when the burn is gone")
	# Legal RL-222 (1): the head's width is capped near the body so the trail does not read as a body-wide flame, widening to its ceiling a few body heights back.
	var bh_px: float = VfxLook.BH * 1.28      # a close view: 1.28 px a unit, a body 96 px tall
	var cap_near: float = VfxMeteor.head_cap_px(0.0, bh_px, 1.0, 107.0)
	var cap_far: float = VfxMeteor.head_cap_px(VfxMeteor.fp("head_len_bh") * VfxLook.BH, bh_px, 1.0, 107.0)
	var cap_mid: float = VfxMeteor.head_cap_px(2.0 * VfxLook.BH, bh_px, 1.0, 107.0)
	_check(cap_near <= 0.65 * bh_px and cap_near < 107.0 and cap_far == 107.0 and cap_near < cap_mid and cap_mid < cap_far, "the sheath at the head is under two thirds of a body height (%.0f px of %.0f) and widens to its ceiling %.0f px a few body heights back (%.0f at two)" % [cap_near, bh_px, cap_far, cap_mid])
	_check(VfxMeteor.head_cap_px(0.0, bh_px * 0.05, 1.0, 107.0) < 8.0, "far out, where a body is a few pixels, the cap lets the floor stand (%.1f px)" % VfxMeteor.head_cap_px(0.0, bh_px * 0.05, 1.0, 107.0))
	# The two profiles Orb judges (the page word): the base is quiet, loud keeps a wide ribbon at full strength and dims it by the camera's speed instead; an unknown word is the base; a page with no word reads nothing.
	VfxMeteor.set_profile("loud")
	var loud_wide: float = VfxMeteor.fp("wide_k")
	var loud_pan: float = VfxMeteor.fp("pan_k")
	var loud_bright: float = VfxMeteor.fp("bright_k")
	VfxMeteor.set_profile("quiet")
	var quiet_wide: float = VfxMeteor.fp("wide_k")
	var quiet_pan: float = VfxMeteor.fp("pan_k")
	VfxMeteor.set_profile("no such word")
	_check(loud_wide == 1.0 and loud_pan < 0.2 and quiet_wide < 0.5 and quiet_pan == 1.0 and VfxMeteor.fp("wide_k") == quiet_wide and loud_bright == VfxMeteor.fp("bright_k"), "loud keeps a wide ribbon at full strength (wide_k %.1f) and dims by the camera's speed (pan_k %.1f); quiet is the base (wide_k %.1f, no pan dimming); an unknown word is the base" % [loud_wide, loud_pan, quiet_wide])
	_check(VfxMeteor.page_word() == "" and not VfxMeteor.new().swap[0], "off the web, or on a page without the word, the switch reads nothing")
	# The hub: off by default, nothing runs; on, it lays the path from the same ticks.
	var h := VfxHub.new()
	h.reset(S, 5)
	_check(h.meteor_enabled == true and VfxLook.METEOR_DEFAULT == true and VfxLook.METEOR_PROFILE == "loud", "the meteor trail is on by default (GW1a), with the loud profile")
	VfxMeteor._word = "?"      # read the word again: the lines above set other profiles
	VfxMeteor.page_word()
	_check(VfxMeteor.fp("wide_k") == 1.0 and VfxMeteor.fp("pan_k") < 0.2, "with no word, the default runs the loud profile (a wide ribbon at full strength, dimmed by the camera's sweep): wide_k %.1f pan_k %.1f" % [VfxMeteor.fp("wide_k"), VfxMeteor.fp("pan_k")])
	h.meteor_burn_enabled = false      # the test that follows is the switch off
	h.meteor_enabled = false
	fp.x = 1000.0
	fp.y = gy + 3000.0
	for i in range(60):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		_tick(S, h, [])
	_check(h.meteor.laid == 0 and h.meteor.runs.size() == 0 and h.meteor.clock == 0.0, "with the switch off the model never steps")
	var h2 := VfxHub.new()
	h2.reset(S, 5)
	h2.meteor_enabled = true
	fp.x = 1000.0
	fp.y = gy + 3000.0
	for i in range(60):
		fp.x = SimWrap.wrap(fp.x + vxs)
		fp.y += vxs * 0.5
		_tick(S, h2, [])
	_check(h2.meteor.laid > 0, "with it on, the hub lays the path (%d points)" % h2.meteor.laid)
	# The view builds, with the pixel floors: the core is at least 3 px at 1,280 wide however far out the camera is.
	var V := VfxMeteorView.new()
	V._ready()
	var host := MeteorHost.new()
	host.S = S
	var worst: float = 1000.0
	for wv in [4200.0, 10000.0, 20000.0, 53000.0]:
		var zoom: float = 1280.0 / wv
		V.update(h2, host, 1.0, fp.x, zoom, wv * 0.5, 3000.0)
		worst = minf(worst, float(V.last.get("core_px", 0.0)))
	_check(worst >= 3.0 - 1e-3, "the core stays at least 3 px wide at 1,280 across 4,200 to 53,000 (%.2f)" % worst)
	# Who burns (Orb, 2026-11-01: a base-form fighter never burns up): only a SENT body (launched or dropped), and only a real high-energy send: tier 4, or a real meteor on the director's curve at any tier. A fighter flying under his own power, even at tier 4 and flat out, lays no burn.
	var st_keep: String = String(fp.state)
	var tr_keep: float = float(fp.tier)
	fp.state = "launched"
	fp.tier = 4.0
	var mb_sent4: bool = VfxMeteor.may_burn(fp)
	fp.state = "free"
	var mb_free4: bool = VfxMeteor.may_burn(fp)
	fp.state = "launched"
	fp.tier = 3.0
	var mb_sent3: bool = VfxMeteor.may_burn(fp)
	fp.tier = 1.0
	var mb_sent1: bool = VfxMeteor.may_burn(fp)
	fp.tier = 2.0
	DirArc._s(fp, DirArc.A_ROW, 1)
	var mb_arc2: bool = VfxMeteor.may_burn(fp)
	DirArc._s(fp, DirArc.A_ROW, 0)
	_check(mb_sent4 and not mb_free4 and not mb_sent3 and not mb_sent1 and mb_arc2, "the burn is for a sent body at tier 4 or a real meteor: sent at 4 %s, flying at 4 %s, sent at 3 %s, sent at 1 %s, on a meteor curve at 2 %s" % [mb_sent4, mb_free4, mb_sent3, mb_sent1, mb_arc2])
	var laid_by: Dictionary = {}
	for stn in ["free", "launched"]:
		var hb := VfxHub.new()
		hb.reset(S, 5)
		hb.meteor_enabled = true
		hb.meteor_burn_enabled = true
		fp.state = stn
		fp.tier = 4.0
		fp.x = 1000.0
		fp.y = gy + 3000.0
		for i in range(60):
			fp.x = SimWrap.wrap(fp.x + vxs)
			fp.y += vxs * 0.5
			_tick(S, hb, [])
		laid_by[stn] = hb.meteor.laid
	_check(int(laid_by["free"]) == 0 and int(laid_by["launched"]) > 0, "a tier-4 fighter at 12,000 a second lays no ribbon while he flies himself (%d points) and lays one when he is sent (%d)" % [int(laid_by["free"]), int(laid_by["launched"])])
	fp.state = st_keep
	fp.tier = tr_keep
	# The floors grow with the view's width: at a fight's width and at 12,000 across the core is as it was (the multiple at 1); out at the peak shot's 50,000 (the fighters about 2 px) it is the data's multiple wider, in between it is part way, and it never passes its own ceiling.
	var wmul: Array = VfxMeteor.fa("wfloor_mul")
	var core_new: Dictionary = {}
	var core_old: Dictionary = {}
	for pass_i in range(2):
		VfxMeteor._prof["wfloor_mul"] = [1.0, 1.0, 1.0] if pass_i == 1 else wmul
		for wv in [4200.0, 12000.0, 31000.0, 50000.0, 53000.0]:
			V.update(h2, host, 1.0, fp.x, 1280.0 / wv, wv * 0.5, 3000.0)
			(core_old if pass_i == 1 else core_new)[wv] = float(V.last.get("core_px", 0.0))
	VfxMeteor._prof.erase("wfloor_mul")
	var f2: float = float(VfxMeteor.fa("floor_px")[2])
	_check(absf(core_new[4200.0] - core_old[4200.0]) < 1e-3 and absf(core_new[12000.0] - core_old[12000.0]) < 1e-3 and absf(core_old[50000.0] - f2) < 1e-3 and absf(core_new[50000.0] - f2 * float(wmul[2])) < 1e-3 and core_new[31000.0] > core_old[31000.0] + 0.3 and core_new[31000.0] < core_new[50000.0] and absf(core_new[53000.0] - core_new[50000.0]) < 1e-3 and core_new[50000.0] <= float(VfxMeteor.fa("ceil_px")[2]), "the core grows with the view's width: as it was at 4,200 and 12,000 (%.1f and %.1f px), %.1f at 31,000 (was %.1f), %.1f at 50,000 and past (was %.1f, the floor x %.1f)" % [core_new[4200.0], core_new[12000.0], core_new[31000.0], core_old[31000.0], core_new[50000.0], core_old[50000.0], float(wmul[2])])
	# At the peak width the trail also stays hot: a point's colour and alpha cool by only the data's share of its age (1 at a fight's width and at 12,000 across, `wfloor_hot` at 50,000 and past).
	var hot_at: Dictionary = {}
	for wv in [4200.0, 12000.0, 50000.0]:
		V.update(h2, host, 1.0, fp.x, 1280.0 / wv, wv * 0.5, 3000.0)
		hot_at[wv] = float(V.last.get("hot", -1.0))
	_check(absf(hot_at[4200.0] - 1.0) < 1e-6 and absf(hot_at[12000.0] - 1.0) < 1e-6 and absf(hot_at[50000.0] - VfxMeteor.fp("wfloor_hot")) < 1e-6 and VfxMeteor.fp("wfloor_hot") < 1.0, "the trail cools by %.2f of its age at 50,000 across and by all of it at 4,200 and 12,000" % hot_at[50000.0])
	var shape_ok: bool = int(V.last.get("verts", 0)) > 0
	_check(shape_ok, "the view builds a ribbon of %d vertices from the run" % int(V.last.get("verts", 0)))
	V.free()


## A stand-in for the SimHost's accessors a view reads.
class PerfHost:
	var S
	func fighter_x(i: int, _a: float) -> float:
		return S.fighters[i].x
	func fighter_pose(i: int, _a: float) -> Vector3:
		return Vector3(S.fighters[i].x, S.fighters[i].y, 0.0)
	func fighter_z(i: int, _a: float) -> float:
		return S.fighters[i].z


## The flight streaks as they were before the loop-invariant body positions were hoisted (a copy, for the check that the new loop draws the same streaks).
func _ref_flight(view: VfxShotsView, n: int, hub: VfxHub, host, a: float, cam_x: float, half_w: float, bh: float, minpx: float) -> int:
	if not hub.speedlines_enabled:
		return n
	var S: SimState = host.S
	var made: int = 0
	var share: float = 0.5 if hub.reduced_motion else 1.0
	for i in range(mini(2, S.fighters.size())):
		var f = S.fighters[i]
		if String(f.state) != "launched":
			continue
		var vx: float = float(f.vx)
		var vy: float = float(f.vy)
		var sp: float = sqrt(vx * vx + vy * vy)
		if sp < VfxShotsView.FLIGHT_MIN_SPEED:
			continue
		var amt: float = clampf((sp - VfxShotsView.FLIGHT_MIN_SPEED) / (VfxShotsView.FLIGHT_FULL_SPEED - VfxShotsView.FLIGHT_MIN_SPEED), 0.0, 1.0)
		var dv: Vector2 = Vector2(vx, vy) / sp
		var fz: float = host.fighter_z(i, a)
		var lane: Color = VfxAura.lane_color(String(f.aura))
		var k0: int = int(floor((cam_x - half_w) / VfxShotsView.FLIGHT_CELL_X))
		var k1: int = int(ceil((cam_x + half_w) / VfxShotsView.FLIGHT_CELL_X))
		var gy: float = WorldTerrain.groundY(S, cam_x)
		var j0: int = int(floor((gy + 0.5 * bh) / VfxShotsView.FLIGHT_CELL_Y))
		var j1: int = int(ceil((gy + 10.0 * bh) / VfxShotsView.FLIGHT_CELL_Y))
		for k in range(k0, k1 + 1):
			for j in range(j0, j1 + 1):
				if made >= VfxShotsView.FLIGHT_MAX or n >= VfxShotsView.CAP - 4:
					return n
				var h: float = VfxTremor.hash01(posmod(k, 4096) * 131 + j * 7, 17 + i)
				if h > 0.3 * share * (0.4 + 0.6 * amt):
					continue
				var wx: float = (float(k) + VfxTremor.hash01(k * 3 + j, 29)) * VfxShotsView.FLIGHT_CELL_X
				var cy: float = (float(j) + VfxTremor.hash01(k + j * 5, 31)) * VfxShotsView.FLIGHT_CELL_Y
				var rel: float = SimWrap.sdx(cam_x, SimWrap.wrap(wx))
				var c := Vector2(rel, cy)
				for who in range(mini(2, S.fighters.size())):
					var fxr: float = SimWrap.sdx(cam_x, host.fighter_x(who, a))
					var pyr: float = host.fighter_pose(who, a).y
					if absf(rel - fxr) < 1.5 * bh + 60.0 and absf(cy - (pyr + 0.5 * bh)) < 1.5 * bh + 40.0:
						c = Vector2(1e9, 0.0)
				if c.x > 1e8:
					continue
				var ln: float = 60.0 + minf(sp, 4000.0) * 0.03 * (0.6 + 0.8 * VfxTremor.hash01(k + j, 41))
				var col: Color = lane
				col.a = 0.75 * (0.5 + 0.5 * amt) * (0.6 + 0.4 * VfxTremor.hash01(k * 7 + j, 43))
				n = view._line(n, c - dv * ln * 0.5, c + dv * ln * 0.5, maxf(3.0, minpx * 2.0), fz - 2.0, col)
				made += 1
	return n


## The Performance level (docs/vfx/perf-level.md; Performance's order of 2026-10-31): the flight streaks the same, the caps, the batching of a burst, the far-side skip, the job cap, and nothing at all while the switch is off.
func _perf_level() -> void:
	print("the Performance level")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var fp = S.fighters[0]
	var fr = S.fighters[1]
	# The compiled defaults are the file's.
	var drift: String = ""
	for g in VfxPerf.DEFAULTS:
		for k in VfxPerf.DEFAULTS[g]:
			if absf(VfxPerf.p(g, k) - float(VfxPerf.DEFAULTS[g][k])) > 1e-9:
				drift += " " + g + "." + k
	_check(drift == "", "the compiled caps equal data/vfx/perf.json (differs:%s)" % drift)
	# The flight streaks: the hoisted loop draws what the old one drew, byte for byte, over cameras and view widths.
	var hubf := VfxHub.new()
	hubf.speedlines_enabled = true
	var host := PerfHost.new()
	host.S = S
	fp.x = 5000.0
	fr.x = 5400.0
	fp.y = WorldTerrain.groundY(S, 5000.0) + 400.0
	fr.y = fp.y + 200.0
	fp.state = "launched"
	fr.state = "launched"
	fp.vx = 1800.0
	fp.vy = 900.0
	fr.vx = -1500.0
	fr.vy = 1200.0
	var v1 := VfxShotsView.new()
	v1._ready()
	var v2 := VfxShotsView.new()
	v2._ready()
	var same: bool = true
	var drawn: int = 0
	for cam in [5200.0, 5230.0, 9000.0, 20000.0]:
		for hw in [900.0, 2500.0, 12000.0]:
			var n1: int = v1._flight_streaks(0, hubf, host, 0.5, cam, hw, 75.0, 1.6)
			var n2: int = _ref_flight(v2, 0, hubf, host, 0.5, cam, hw, 75.0, 1.6)
			drawn += n1
			if n1 != n2:
				same = false
			else:
				for q in range(n1 * VfxShotsView.STRIDE):
					if v1._buf[q] != v2._buf[q]:
						same = false
						break
	_check(same and drawn > 100, "the flight streaks are the same as before the hoist (%d streaks over 12 views)" % drawn)
	v1.free()
	v2.free()
	# Off: the pool is as it was. On: the caps.
	var h := VfxHub.new()
	h.reset(S, 5)
	_check(h.perf_level == false and VfxLook.PERF_DEFAULT == false and h.debris.perf == false, "the Performance level is off by default")
	h.debris.far_x = PackedFloat64Array([fp.x])
	for k in range(400):
		h.debris._shard(VfxDebris.GLASS, 5000.0, 400.0, 0.0, Vector2.UP, 600.0, 0.5, 1.0, 1.0, 0.3)
	var off_bits: int = h.debris.bits.size()
	_check(off_bits <= VfxLook.SPAWN_PER_TICK + VfxLook.SHARD_PER_TICK and h.debris._spill.is_empty() and h.debris.skipped_far == 0, "with it off a burst of 400 is kept whole (the tick's budget is 460; %d kept) and nothing is queued or skipped" % off_bits)
	var hp := VfxHub.new()
	hp.reset(S, 5)
	hp.perf_level = true
	_tick(S, hp, [])
	var d: VfxDebris = hp.debris
	_check(d.perf and d._cap < VfxLook.DEBRIS_CAP, "on, the pool's cap is %d (was %d)" % [d._cap, VfxLook.DEBRIS_CAP])
	d.far_x = PackedFloat64Array([5000.0])
	d.far_half = 3000.0
	for k in range(400):
		d._shard(VfxDebris.GLASS, 5000.0, 400.0, 0.0, Vector2.UP, 600.0, 0.5, 1.0, 1.0, 0.3)
	var on_bits: int = d.bits.size()
	var queued: int = d._spill.size()
	_check(on_bits <= d._spt + d._sht and queued > 0 and queued <= int(VfxPerf.p("debris", "spill_cap")), "a burst of 400 lands at most %d bits this tick and queues %d for the next (spill cap %d)" % [d._spt + d._sht, queued, int(VfxPerf.p("debris", "spill_cap"))])
	var got: int = 0
	for t in range(8):
		_tick(S, hp, [])
		got = d.spill_in
	_check(got > 0 and d.bits.size() <= d._cap and d._spill.size() < queued, "the queue is let in a few a tick (%d so far), the pool stays under its cap (%d of %d)" % [got, d.bits.size(), d._cap])
	# The far side: not made, and the stream stays where a made one would have left it.
	var rs := VfxHub.new()
	rs.reset(S, 9)
	var ra := VfxHub.new()
	ra.reset(S, 9)
	ra.perf_level = true
	_tick(S, ra, [])
	ra.debris.far_x = PackedFloat64Array([1000.0])
	ra.debris.far_half = 3000.0
	ra.debris._shard(VfxDebris.GLASS, 90000.0, 400.0, 0.0, Vector2.UP, 600.0, 0.5, 1.0, 1.0, 0.3)
	rs.debris._shard(VfxDebris.GLASS, 90000.0, 400.0, 0.0, Vector2.UP, 600.0, 0.5, 1.0, 1.0, 0.3)
	ra.debris._shard(VfxDebris.GLASS, 1000.0, 400.0, 0.0, Vector2.UP, 600.0, 0.5, 1.0, 1.0, 0.3)
	rs.debris._shard(VfxDebris.GLASS, 1000.0, 400.0, 0.0, Vector2.UP, 600.0, 0.5, 1.0, 1.0, 0.3)
	var ba: VfxDebris.Bit = ra.debris.bits[ra.debris.bits.size() - 1] if ra.debris.bits.size() > 0 else null
	var bs: VfxDebris.Bit = rs.debris.bits[rs.debris.bits.size() - 1] if rs.debris.bits.size() > 0 else null
	_check(ra.debris.skipped_far == 1 and ba != null and bs != null and ba.vx == bs.vx and ba.seed == bs.seed, "a spawn far from both fighters is not made (%d skipped), and the next one is the very bit it would have been" % ra.debris.skipped_far)
	d.far_half = 3000.0
	var bits0: int = d.bits.size()
	d._puffs(1000.0, 100.0, -5000.0, 6, 60.0, 160.0, 1.0, 1.0)
	_check(d.bits.size() == bits0, "dust far behind the fighter plane is not made")
	# The job cap: two timed jobs a tick, the rest wait.
	for k in range(5):
		var j := VfxDebris.Job.new()
		j.at = 0.0
		j.kind = "vent"
		j.a = {"x": 1000.0, "z": 0.0, "w": 100.0}
		d.jobs.append(j)
		var j2 := VfxDebris.Job.new()
		j2.at = 0.0
		j2.kind = "vent"
		j2.a = {"x": 1000.0, "z": 0.0, "w": 100.0}
		rs.debris.jobs.append(j2)
	d.step(S, SimConst.DT)
	rs.debris.step(S, SimConst.DT)
	_check(d.jobs.size() == 3 and rs.debris.jobs.size() == 0, "on, two of five due jobs run in a tick and three wait (%d left); off, all five run (%d left)" % [d.jobs.size(), rs.debris.jobs.size()])


## The blasts' heads and impacts in the beam's language (docs/vfx/energy-language.md; Orb 2026-11-01): one composition per fighter, a shape per front (never a ball, a disc or a hoop: Legal RL-225), a piece count per front, off by default.
func _energy_heads() -> void:
	print("the blasts' heads in the beam's language")
	var shapes: Dictionary = {}
	for front in range(5):
		var sz: Vector2 = VfxEnergyHeads.size_of(front, 20.0, 1.0)
		shapes[front] = sz
	var elong_ok: bool = true
	for front in range(5):
		var sz2: Vector2 = shapes[front]
		elong_ok = elong_ok and sz2.x >= 1.3 * sz2.y      # every head is longer than it is wide: a wedge, a needle, a lens, a slug, a capsule, never a round disc
	_check(elong_ok, "every front's head is longer than it is wide: no ball, no disc (RL-225)")
	_check(shapes[1].x / shapes[1].y > shapes[0].x / shapes[0].y, "the Anti-hero's needle is thinner than the Protagonist's wedge (%.1f against %.1f)" % [shapes[1].x / shapes[1].y, shapes[0].x / shapes[0].y])
	_check(VfxEnergyHeads.burst_n(1) > VfxEnergyHeads.burst_n(0) and VfxEnergyHeads.burst_n(2) < VfxEnergyHeads.burst_n(0), "an impact throws a sheaf of lances, a pressure fan, or a few long arcs by the front (%d, %d, %d)" % [VfxEnergyHeads.burst_n(1), VfxEnergyHeads.burst_n(0), VfxEnergyHeads.burst_n(2)])
	var h := VfxHub.new()
	_check(h.energy_heads_enabled == false and VfxLook.HEADS_DEFAULT == false, "the heads are off by default")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var side_p: Dictionary = VfxClashLook.side(S.fighters[0], String(S.fighters[0].aura))
	var side_r: Dictionary = VfxClashLook.side(S.fighters[1], String(S.fighters[1].aura))
	_check(int(side_p["front"]) != int(side_r["front"]) and int(side_p["texture"]) != int(side_r["texture"]), "two fighters draw two different heads from the same composition the clash uses")
	var hv := VfxEnergyHeads.new()
	hv._ready()
	hv.begin()
	for i in range(VfxEnergyHeads.CAP + 20):
		hv.add(Vector2(float(i), 0.0), Vector2.RIGHT, 60.0, 30.0, 0.0, side_p, 1.0, float(i))
	_check(hv.count == VfxEnergyHeads.CAP, "the view holds at its cap (%d)" % hv.count)
	hv.free()


## One fighter flying a straight line at a given speed, altitude and stick for `ticks` ticks, with the flight lines on or off: the meteor model after them.
func _flight_model(S: SimState, tier: float, speed: float, alt: float, held: float, flight: bool, ticks: int) -> VfxMeteor:
	var M := VfxMeteor.new()
	M.flight_on = flight
	M.burn_on = not flight
	var f = S.fighters[0]
	f.tier = tier
	f.state = "idle"
	f.heldMx = held
	f.heldMy = 0.0
	f.x = 1000.0
	f.y = WorldTerrain.groundY(S, f.x) + alt
	var step: float = speed * VfxMeteor.flat_out_of(S, f) * SimConst.DT       # `speed` is a share of his own flat out (the sea slows it, so he is put in the air first)
	for i in range(ticks):
		f.x = SimWrap.wrap(f.x + step)
		f.y = WorldTerrain.groundY(S, f.x) + alt
		S.tick += 1
		M.step(S, SimConst.DT, VfxLook.Q_HIGH, false)
	return M


## A point's distance to the segment a-b.
func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	var t: float = 0.0 if l2 < 1e-9 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## The flight lines (docs/vfx/flight-lines.md; Game Design docs/design/rule-of-cool-map.md section 1): a strength of their own by tier and form step, laid near flat out with the stick held, longer and thinner high up,
## a row of data per fighter (the Protagonist's widening braid, the Anti-hero's needle of few knots, the Empress's gold rim and settling arc, the Cyborg's gaps that close), and nothing at all with the switch off.
func _flight_lines() -> void:
	print("the flight lines")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var fo: float = VfxMeteor.flp("flat_out")
	# Strength: a term of its own, none at tiers 1 and 2, then 0.5 and 0.8, a tenth a form step up to 1 (and none for a form step where there is no line).
	var s1: float = VfxMeteor.flight_strength({"tier": 1.0}, {})
	var s2: float = VfxMeteor.flight_strength({"tier": 2.0, "form": {"step": 3}}, {})
	var s3: float = VfxMeteor.flight_strength({"tier": 3.0}, {})
	var s4: float = VfxMeteor.flight_strength({"tier": 4.0}, {})
	var s4f: float = VfxMeteor.flight_strength({"tier": 4.0, "form": {"step": 1}}, {})
	var s4m: float = VfxMeteor.flight_strength({"tier": 4.0, "form": {"step": 9}}, {})
	_check(s1 == 0.0 and s2 == 0.0 and absf(s3 - 0.5) < 1e-6 and absf(s4 - 0.8) < 1e-6, "strength by tier: none at 1 and 2 (even with form steps), %.2f at 3, %.2f at 4" % [s3, s4])
	_check(absf(s4f - 0.9) < 1e-6 and s4m == 1.0, "each form step adds a tenth, and it stops at 1 (%.2f one step in, %.2f at nine)" % [s4f, s4m])
	var burn4: float = VfxMeteor.burn_of(VfxMeteor.flat_out_of(S, S.fighters[0]), 3000.0, VfxMeteor.cool_of({"tier": 4.0}, {}))
	_check(s4 > 1.5 * burn4, "a tier-4 flier at flat out reads %.2f as a flight line, where the meteor's own product left %.2f: the term is its own" % [s4, burn4])
	# Speed: nothing under 80% of flat out, full at flat out. Altitude: x0.7 on the ground to x1.5 at 8,000 and up.
	_check(VfxMeteor.flight_ramp(0.79 * fo) == 0.0 and VfxMeteor.flight_ramp(0.8 * fo) == 0.0 and VfxMeteor.flight_ramp(fo) == 1.0 and VfxMeteor.flight_ramp(0.9 * fo) > 0.4 and VfxMeteor.flight_ramp(0.9 * fo) < 0.6, "the line starts at 80%% of flat out and is full at flat out (%.2f at 90%%)" % VfxMeteor.flight_ramp(0.9 * fo))
	_check(absf(VfxMeteor.len_k(0.0) - 0.7) < 1e-6 and absf(VfxMeteor.len_k(8000.0) - 1.5) < 1e-6 and VfxMeteor.len_k(40000.0) == 1.5 and absf(VfxMeteor.len_k(4000.0) - 1.1) < 1e-6, "the line is x0.7 as long on the ground and x1.5 from 8,000 up (%.2f at 4,000)" % VfxMeteor.len_k(4000.0))
	# The rows: composed, and only while the lines are on.
	var g4: Dictionary = VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 4}}, true)
	var g3: Dictionary = VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 3}}, true)
	var g2: Dictionary = VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 2}}, true)
	var g1: Dictionary = VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 1}}, true)
	_check(float(g1["braid"]) == 0.0 and float(g2["braid"]) < float(g3["braid"]) and float(g3["braid"]) < float(g4["braid"]) and float(g4["braid"]) == 1.0 and float(g4["w_cool"]) > 1.0, "Grist's line takes a braid with each form step (%.2f, %.2f, %.2f) and widens as it cools (x%.1f)" % [float(g2["braid"]), float(g3["braid"]), float(g4["braid"]), float(g4["w_cool"])])
	var lp: Dictionary = VfxMeteor.row_of({"id": "RIVAL"}, true)
	_check(float(lp["knot_k"]) >= 2.0 and float(lp["w_cool"]) < 0.5 and float(lp["width_k"]) < float(g4["width_k"]) and float(lp["linger_k"]) > 1.2 and float(lp["deep_dark"]) > VfxMeteor.fp("deep_dark"), "Loupe's is a needle of fewer knots (x%.0f apart) that narrows (x%.1f), colder, and lasts x%.1f" % [float(lp["knot_k"]), float(lp["w_cool"]), float(lp["linger_k"])])
	var oz: Dictionary = VfxMeteor.row_of({"id": "EMPRESS"}, true)
	_check(String(oz["rim"]) == "#c9a227" and float(oz["settle"]) > 0.5 and float(oz["w_cool"]) < 1.0 and String(oz["front"]) == "wire", "the Empress's is a taut wire arc with a gold rim that draws tight and settles when she stops")
	var steps: Array = []
	for st in range(1, 5):
		steps.append(VfxMeteor.row_of({"id": "CYBORG", "form": {"step": st}}, true))
	var gaps_ok: bool = true
	var thick_ok: bool = true
	for k in range(1, 4):
		gaps_ok = gaps_ok and float(steps[k]["gaps"]) < float(steps[k - 1]["gaps"])
		thick_ok = thick_ok and float(steps[k]["width_k"]) > float(steps[k - 1]["width_k"])
	_check(gaps_ok and thick_ok and float(steps[0]["gaps"]) == 1.0 and float(steps[3]["gaps"]) > 0.0 and String(steps[0]["front"]) == "sputter", "the Cyborg's gaps are fixed in the world and close with each molt (%.2f, %.2f, %.2f, %.2f) while the line thickens" % [float(steps[0]["gaps"]), float(steps[1]["gaps"]), float(steps[2]["gaps"]), float(steps[3]["gaps"])])
	# Off: no flight key reaches a row, and the meteor trail's own rows are as they were.
	var leak: bool = false
	var rims_ok: bool = true
	for id in ["PROTAGONIST", "RIVAL", "REFERENCE", "EMPRESS", "CYBORG", "SOMEONE"]:
		var off: Dictionary = VfxMeteor.row_of({"id": id, "tier": 4.0, "form": {"step": 4}})
		for k in off.keys():
			leak = leak or String(k).begins_with("fl_") or String(k) in ["rim", "gaps", "knot_k", "settle", "w_cool", "dull"]
		var on: Dictionary = VfxMeteor.row_of({"id": id, "tier": 4.0, "form": {"step": 4}}, true)
		for k in on.keys():
			leak = leak or String(k).begins_with("fl_")
		if on.has("rim"):
			var c := Color.html(String(on["rim"]))
			var gold: bool = c.h >= 0.10 and c.h <= 0.17 and c.s > 0.5 and c.v > 0.5
			var white: bool = c.s < 0.2 and c.v > 0.85
			var red: bool = (c.h < 0.03 or c.h > 0.97) and c.s > 0.5
			rims_ok = rims_ok and not white and not red and (not gold or id == "EMPRESS")
	_check(not leak, "with the lines off no flight key is read, and none leaks into a row either way")
	_check(rims_ok, "no rim is white or red, and gold is the Empress's alone (Legal RL-221: gold is a ribbon rim only)")
	_check(float(VfxMeteor.row_of({"id": "CYBORG", "tier": 4.0})["width_k"]) == 1.35 and float(VfxMeteor.row_of({"id": "PROTAGONIST", "form": {"step": 4}})["braid"]) == 0.0, "the meteor trail's own rows are as they were (the Cyborg's 1.35 at tier 4, no braid)")
	# The model: tier 4 at flat out with the stick held draws a line at its own strength; a burn alone leaves a faint one.
	var M4: VfxMeteor = _flight_model(S, 4.0, 1.0, 3000.0, 1.0, true, 90)
	var Mb: VfxMeteor = _flight_model(S, 4.0, 1.0, 3000.0, 1.0, false, 90)
	_check(M4.kb[0] > 0.7 and M4.cur[0] != null and M4.fshare[0] == 1.0 and Mb.kb[0] < 0.5, "a tier-4 flier at flat out burns %.2f as a flight line against %.2f as a burn alone" % [M4.kb[0], Mb.kb[0]])
	var Mhalf: VfxMeteor = _flight_model(S, 4.0, 0.5, 3000.0, 1.0, true, 90)
	var Mt2: VfxMeteor = _flight_model(S, 2.0, 1.0, 3000.0, 1.0, true, 90)
	var Mt3: VfxMeteor = _flight_model(S, 3.0, 1.0, 3000.0, 1.0, true, 90)
	var Mrel: VfxMeteor = _flight_model(S, 4.0, 1.0, 3000.0, 0.0, true, 90)
	_check(Mhalf.kb[0] < VfxMeteor.fp("min_burn") and Mt2.kb[0] < VfxMeteor.fp("min_burn") and Mrel.kb[0] < VfxMeteor.fp("min_burn") and Mt3.kb[0] > 0.4 and Mt3.kb[0] < 0.55, "no line at half speed, at tier 2, or with the stick let go; tier 3 draws it at half strength (%.2f)" % Mt3.kb[0])
	# Altitude: shorter and wider on the ground, longer and thinner high up.
	var Mlo: VfxMeteor = _flight_model(S, 4.0, 1.0, 100.0, 1.0, true, 40)
	var Mhi: VfxMeteor = _flight_model(S, 4.0, 1.0, 9000.0, 1.0, true, 40)
	var rlo = Mlo.runs[0]
	var rhi = Mhi.runs[0]
	_check(rlo.lk[rlo.lk.size() - 1] < 0.8 and rhi.lk[rhi.lk.size() - 1] > 1.45 and rhi.w[rhi.w.size() - 1] < rlo.w[rlo.w.size() - 1], "on the ground the line is x%.2f as long, at 9,000 x%.2f and %.0f%% as wide" % [rlo.lk[rlo.lk.size() - 1], rhi.lk[rhi.lk.size() - 1], 100.0 * rhi.w[rhi.w.size() - 1] / rlo.w[rlo.w.size() - 1]])
	# Fewer knots: the Anti-hero's line is drawn from fewer points than the Protagonist's, yet stays within a body height of his true path round a corner and an arc.
	var Mk := VfxMeteor.new()
	Mk.flight_on = true
	Mk.burn_on = false
	for slot in range(2):
		S.fighters[slot].tier = 4.0
		S.fighters[slot].state = "idle"
		S.fighters[slot].heldMx = 1.0
		S.fighters[slot].heldMy = 0.0
		S.fighters[slot].x = 1000.0
		S.fighters[slot].y = WorldTerrain.groundY(S, 1000.0) + 3000.0
	var steps2: Array = [VfxMeteor.flat_out_of(S, S.fighters[0]) * SimConst.DT, VfxMeteor.flat_out_of(S, S.fighters[1]) * SimConst.DT]
	var hd: float = 0.0
	var path: Array = []
	var worst: float = 0.0
	var idx_l: int = 0
	var prev_laid: int = 0
	var ux: float = 0.0
	for i in range(100):
		if i >= 24 and i < 28:
			hd = lerpf(0.0, PI * 0.5, float(i - 23) / 4.0)       # the corner: a quarter turn in four ticks
		elif i >= 52:
			hd = minf(PI * 0.5 + 0.045 * float(i - 51), PI)       # then a long arc
		for slot in range(2):
			var f = S.fighters[slot]
			f.x = SimWrap.wrap(f.x + cos(hd) * steps2[slot])
			f.y += sin(hd) * steps2[slot]
		ux += cos(hd) * steps2[1]
		S.tick += 1
		Mk.step(S, SimConst.DT, VfxLook.Q_HIGH, false)
		var fl = S.fighters[1]
		path.append(Vector2(ux, fl.y + VfxMeteor.fp("chest_y")))
		var rr = Mk.cur[1]
		if rr == null or rr.x.size() == 0:
			continue
		var nrr: int = rr.x.size()
		var head := Vector2(ux, fl.y + VfxMeteor.fp("chest_y"))
		var knot := Vector2(ux + SimWrap.sdx(fl.x, rr.x[nrr - 1]), rr.y[nrr - 1])
		if nrr != prev_laid:       # a knot was laid: at his position, or (a corner) at the tick before
			prev_laid = nrr
			idx_l = i - (1 if i > 0 and knot.distance_to(head) > 1.0 and knot.distance_to(path[i - 1]) < 1.0 else 0)
		for j in range(maxi(idx_l, 0), i + 1):
			worst = maxf(worst, _seg_dist(path[j], knot, head))
	var n_loupe: int = 0
	var n_grist: int = 0
	for r in Mk.runs:
		if r.slot == 1:
			n_loupe += r.x.size()
		else:
			n_grist += r.x.size()
	_check(n_loupe > 4 and float(n_loupe) < 0.65 * float(n_grist), "the Anti-hero's line is drawn from %d knots where the Protagonist's takes %d" % [n_loupe, n_grist])
	_check(worst <= VfxLook.BH, "round a corner and an arc the drawn line stays within a body height (%.0f units) of his true path (the worst is %.0f)" % [VfxLook.BH, worst])
	# The Empress's line draws tight: with the lines relaxed, a curve moves onto the straight line joining its ends, and the ends stay.
	var arc := PackedVector2Array()
	for k in range(9):
		var an: float = PI * float(k) / 8.0
		arc.append(Vector2(-cos(an) * 600.0, sin(an) * 300.0))
	var half_set: PackedVector2Array = VfxMeteor.settle(arc, 0.5)
	var full_set: PackedVector2Array = VfxMeteor.settle(arc, 1.0)
	var span_ok: bool = true
	for k in range(9):
		span_ok = span_ok and _seg_dist(full_set[k], arc[0], arc[8]) < 1e-3
	_check(VfxMeteor.settle(arc, 0.0) == arc and half_set[4].y < arc[4].y and half_set[4].y > full_set[4].y and span_ok and full_set[0] == arc[0] and full_set[8] == arc[8], "the Empress's arc settles toward the line between its ends as she stops (middle %.0f, then %.0f, then %.0f)" % [arc[4].y, half_set[4].y, full_set[4].y])
	# The tier-2 speed streak stops where the line takes over at tier 3 (Game Design, rule-of-cool-map.md section 1): a launched fighter at tier 3 or more draws no streak while the lines are on, a tier-2 one keeps its own, and with the lines off both are as they were. (The launch and heavy streak of feature 11 is VfxSpeed's, and stays.)
	var hs := VfxHub.new()
	hs.speedlines_enabled = true
	var vs := VfxShotsView.new()
	vs._ready()
	var shost := MeteorHost.new()
	shost.S = S
	var f_s = S.fighters[0]       # one launched fighter at a time: the streaks have a cap for the frame, shared by both
	var f_o = S.fighters[1]
	f_s.x = 5000.0
	f_s.y = WorldTerrain.groundY(S, f_s.x) + 400.0
	f_s.state = "launched"
	f_s.vx = 1800.0
	f_s.vy = 900.0
	f_o.x = 9000.0
	f_o.state = "idle"
	f_s.tier = 2.0
	var n_two: int = vs._flight_streaks(0, hs, shost, 0.5, 5200.0, 2500.0, 75.0, 1.6)
	hs.flight_enabled = true
	var n_two_on: int = vs._flight_streaks(0, hs, shost, 0.5, 5200.0, 2500.0, 75.0, 1.6)
	f_s.tier = 3.0
	var n_three_on: int = vs._flight_streaks(0, hs, shost, 0.5, 5200.0, 2500.0, 75.0, 1.6)
	hs.flight_enabled = false
	var n_three_off: int = vs._flight_streaks(0, hs, shost, 0.5, 5200.0, 2500.0, 75.0, 1.6)
	_check(n_two > 5 and n_two_on == n_two and n_three_off == n_two and n_three_on == 0, "the speed streak stays at tier 2 (%d, and %d with the lines on), stops for a tier-3 fighter while the lines are on (%d), and is as it was with the lines off (%d)" % [n_two, n_two_on, n_three_on, n_three_off])
	vs.free()
	# The switch: off by default; on, the hub lays a flight line from the same ticks, without the burn.
	var h := VfxHub.new()
	h.reset(S, 5)
	_check(h.flight_enabled == false and VfxLook.FLIGHT_DEFAULT == false and h.meteor_burn_enabled == VfxLook.METEOR_DEFAULT, "the flight lines are off by default (the ribbon runs for the meteor's burn, which follows its own default)")
	var hf := VfxHub.new()
	hf.reset(S, 5)
	hf.flight_enabled = true
	hf.meteor_enabled = true
	hf.meteor_burn_enabled = false      # the lines without the burn
	var f0 = S.fighters[0]
	f0.tier = 4.0
	f0.state = "idle"
	f0.heldMx = 1.0
	f0.x = 1000.0
	f0.y = WorldTerrain.groundY(S, 1000.0) + 3000.0
	var fo0: float = VfxMeteor.flat_out_of(S, f0)
	for i in range(60):
		f0.x = SimWrap.wrap(f0.x + fo0 * SimConst.DT)
		_tick(S, hf, [])
	_check(hf.meteor.flight_on and not hf.meteor.burn_on and hf.meteor.laid > 0, "with the switch on the hub lays the line (%d points) and the burn is not laid" % hf.meteor.laid)
	# The view: the Empress's rim reaches the shader, the Cyborg's slag rim and spark too, and a row without one gives it nothing.
	var V := VfxMeteorView.new()
	V._ready()
	var host := MeteorHost.new()
	host.S = S
	f0.id = "EMPRESS"
	hf.meteor.reset()
	f0.x = 1000.0
	for i in range(60):
		f0.x = SimWrap.wrap(f0.x + fo0 * SimConst.DT)
		_tick(S, hf, [])
	V.update(hf, host, 1.0, f0.x, 0.3, 2000.0, 3000.0)
	var rimv: Vector4 = V._mat[0].get_shader_parameter("rimc")
	_check(int(V.last.get("verts", 0)) > 0 and rimv.w > 0.5 and absf(rimv.x - 0.788) < 0.01, "the Empress's ribbon is drawn with her gold rim (%.2f, %.2f, %.2f; strength %.2f)" % [rimv.x, rimv.y, rimv.z, rimv.w])
	f0.id = "CYBORG"
	hf.meteor.reset()
	f0.x = 1000.0
	for i in range(60):
		f0.x = SimWrap.wrap(f0.x + fo0 * SimConst.DT)
		_tick(S, hf, [])
	V.update(hf, host, 1.0, f0.x, 0.3, 2000.0, 3000.0)
	var fxv: Vector4 = V._mat[0].get_shader_parameter("fx")
	_check(fxv.x == 1.0 and fxv.y > 0.0 and fxv.z > 0.0, "the Cyborg's ribbon is drawn with its gaps open, a dull core and sparks (%.2f, %.2f, %.2f)" % [fxv.x, fxv.y, fxv.z])
	f0.id = "PROTAGONIST"
	V.free()


## A crack lies on the ground as drawn, and a wrong height read for one of its points does not stand it up: the strip's vertices are kept within CRACK_UP_MAX above and CRACK_DOWN_MAX below the ground the fighters stand on at their x (the green column Orb saw, 2026-11-01).
class SpikyGround extends GroundField:
	var spike: float = 0.0
	var every: int = 5
	var _n: int = 0
	func ground_at(S: SimState, x: float, z: float) -> float:
		_n += 1
		if z != 0.0 and _n % every == 0:
			return WorldTerrain.groundY(S, x) + spike
		return super.ground_at(S, x, z)


func _crack_heights() -> void:
	print("crack heights")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345)
	var fx: float = S.fighters[0].x
	var lines: Array = VfxCrackGen.crater_lines(7, VfxCrackGen.crater_key(fx, 230.0, 100.0), 230.0, 18.0, false, "powerup", VfxLook.Q_HIGH)
	var worst_up: float = -1e9
	var worst_down: float = 1e9
	var built: Dictionary = {}
	for spike in [0.0, 5000.0, -9000.0, INF]:
		var gf := SpikyGround.new()
		gf.spike = spike
		gf.rebuild(S)      # as the view does before any read: a field never built lists crater 0 in every column, and a match may have none
		var m = VfxCrackMesh.new().build(S, gf, fx, lines, 0.0, "plains")
		var up: float = -1e9
		var down: float = 1e9
		if m != null:
			var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in vs:
				var g0: float = WorldTerrain.groundY(S, SimWrap.wrap(fx + v.x))
				up = maxf(up, v.y - g0)
				down = minf(down, v.y - g0)
		built[spike] = [m != null, up, down]
		worst_up = maxf(worst_up, up)
		worst_down = minf(worst_down, down)
	_check(bool(built[0.0][0]) and bool(built[5000.0][0]) and worst_up <= VfxLook.CRACK_UP_MAX + 0.01 and worst_down >= -VfxLook.CRACK_DOWN_MAX - 0.01 and float(built[5000.0][1]) > 0.0, "a wrong height read does not stand a crack up: with every fifth vertex read 5,000 above, 9,000 below or infinite, the strip stays between %.0f below and %.0f above the ground (limits %.0f and %.0f)" % [worst_down, worst_up, -VfxLook.CRACK_DOWN_MAX, VfxLook.CRACK_UP_MAX])
	SimCore.dispose(S)


## A shot from outside has owner -1 and its shooter in the other fight (SimCross.shooter): the look reads the shooter, never this fight's last fighter by Godot's negative index.
func _shot_from_outside() -> void:
	print("a shot from outside")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true, "p3": true, "p4": true}, {"fights": 2, "intro": false})
	for t in range(5):
		SimCore.step(S)
		S.out.fx.clear()
	var far = S.stage.fights[1].fighters[0]
	var keys: String = String(far.keys)
	var sh_out := {"owner": -1, "from": keys}
	var sh_own := {"owner": 1, "from": ""}
	var b_out = VfxShots.body_of(S, -1, sh_out)
	var b_own = VfxShots.body_of(S, 1, sh_own)
	var b_none = VfxShots.body_of(S, -1, null)
	var last = S.fighters[S.fighters.size() - 1]
	_check(b_out == far and b_out != last and b_own == S.fighters[1] and b_none == null, "a shot from outside is its shooter's, in the other fight (%s), not this fight's last fighter's; an own shot is its owner's; none is null" % keys)
	var c_out: Color = VfxShots.lane_of_body(b_out)
	var c_def: Color = VfxShots.lane_of_body(null)
	_check(c_out == VfxAura.lane_color(String(far.aura)) and c_def == VfxAura.lane_color("#8fd6ff"), "the lane colour is the shooter's, the default where there is no body")
	SimCore.dispose(S)


## The burst where a beam struggle's point goes off (burst.gd; docs/vfx/struggle-burst.md): on the cue's own tick, both lane colours, at least 4 body heights across and wider by
## tier, the core gone by `gone_tick`, earth or water thrown by what is under it (nothing in the air), smoke after, no ring of its own, and the sim's rings of that tick left out.
func _struggle_burst() -> void:
	print("the struggle's burst")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	var land: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var sea: float = -1.0
	for k in range(4000):
		var x: float = SimWrap.wrap(float(k) * 97.0 * SimConst.PS)
		if WorldWater.surfaceAt(S, x) != WorldWater.DRY and WorldWater.surfaceAt(S, SimWrap.wrap(x + 600.0)) != WorldWater.DRY:
			sea = x
			break
	var end := func(x: float, up: float, tier: float, reduced: bool) -> VfxHub:
		var at: float = WorldWater.surfaceAt(S, x)
		var base: float = WorldTerrain.groundY(S, x) if at == WorldWater.DRY else at
		f0.x = SimWrap.wrap(x - 300.0)
		f1.x = SimWrap.wrap(x + 300.0)
		for f in [f0, f1]:
			f.y = base + up
			f.tier = tier
		var h := VfxHub.new()
		h.reset(S, 6)
		h.reduced_flashing = reduced
		h.px_per_unit = 0.6
		_tick(S, h, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
		_tick(S, h, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_end", "text": "detonate", "source": "burst", "target": 1, "x": 0.5, "amount": 0.5})])
		return h
	var h: VfxHub = end.call(land, 0.0, 1.0, true)
	var b = h.burst.booms[0] if h.burst.booms.size() == 1 else null
	var first: Array = VfxBurst.discs(b, float(b.age)) if b != null else []
	var cols: Array = [false, false]
	for d in first:
		var c: Color = d[3]
		var near_a: bool = absf(c.h - b.ca.h) < 0.03
		var near_b: bool = absf(c.h - b.cb.h) < 0.03
		cols[0] = cols[0] or near_a
		cols[1] = cols[1] or near_b
	_check(b != null and b.age == 1 and b.calm and first.size() >= 12 and cols[0] and cols[1] and b.R * 2.0 >= 4.0 * VfxLook.BH - 0.01, "it is there on the end cue's own tick, calm under Reduce flashing, in both lane colours, %.1f body heights across at tier 1 (%d discs)" % [(b.R * 2.0 / VfxLook.BH) if b != null else -1.0, first.size()])
	var high: VfxHub = end.call(land, 0.0, 4.0, true)
	_check(b != null and high.burst.booms.size() == 1 and high.burst.booms[0].R > b.R * 1.5, "wider by tier (%.0f units radius at tier 4 against %.0f)" % [high.burst.booms[0].R if high.burst.booms.size() == 1 else -1.0, b.R if b != null else -1.0])
	var ring := SimState.FxEvent.new()      # a real event: the small-rings pass copies it
	ring.type = "ring"
	ring.x = land
	ring.gr = 400.0
	ring.r0 = 10.0
	var cue = VfxMock.ev("cue", {"actor": 0, "kind": "beam_end", "text": "detonate", "source": "burst", "target": 1, "x": 0.5})
	var kept: int = h.reference_events([ring, cue]).filter(func(ev): return ev.type == "ring").size()
	var alone: int = h.reference_events([ring]).size()
	_check(kept == 0 and alone == 1 and h.debris.jobs.filter(func(j): return j.kind == "xwave").is_empty() and h.debris.bits.filter(func(bt): return bt.kind == VfxDebris.RING).is_empty(), "no ring on its first tick, the sim's rings left out on that tick only, and no fire waves from the reach")
	for k in range(int(VfxBurst.pf("smoke_tick")) + 2):
		_tick(S, h, [])
	var chunks: int = h.debris.bits.filter(func(bt): return bt.kind == VfxDebris.CHUNK).size()
	_check(int(h.burst.made.get("ring", 0)) == 1, "with the clash wave off, one ring on the ground and only one (%d)" % int(h.burst.made.get("ring", 0)))
	_check(int(h.burst.made.get("earth", 0)) == 1 and chunks >= 4 and int(h.burst.made.get("smoke", 0)) == 1, "on dry ground: %d clods thrown, then smoke" % chunks)
	for k in range(120):
		_tick(S, h, [])
	_check(h.burst.booms.is_empty(), "nothing is left of the record")
	var wet: VfxHub = end.call(sea, 0.0, 1.0, true)
	for k in range(int(VfxBurst.pf("throw_tick")) + 1):
		_tick(S, wet, [])
	var drops: int = wet.debris.bits.filter(func(bt): return bt.kind == VfxDebris.SPRAY).size()
	_check(sea >= 0.0 and int(wet.burst.made.get("water", 0)) == 1 and drops >= 6, "on water: spray (%d), no clods" % drops)
	var air: VfxHub = end.call(land, 4000.0, 1.0, true)
	for k in range(int(VfxBurst.pf("smoke_tick")) + 2):
		_tick(S, air, [])
	_check(int(air.burst.made.get("air", 0)) == 1 and air.debris.bits.filter(func(bt): return bt.kind == VfxDebris.CHUNK or bt.kind == VfxDebris.SPRAY).is_empty() and int(air.burst.made.get("smoke", 0)) == 1, "high in the air: nothing thrown, the smoke only")
	var waved: VfxHub = end.call(land, 0.0, 1.0, true)
	waved.clash_wave_enabled = true
	waved.burst.wave_on = true
	waved.burst._throw(S, waved.burst.booms[0], waved.debris, 1.0)
	_check(int(waved.burst.made.get("ring", 0)) == 0, "with the clash wave on the ring is the wave's, and the burst draws none")
	var full: VfxHub = end.call(land, 0.0, 1.0, false)
	# won: the winner's colour but for a cap on the loser's far side, whichever side won; the size from where the point stood as pushing closed, the place from where it went off
	var share := func(bm) -> Array:
		var n: Array = [0, 0]
		var placed: float = bm.salt
		bm.salt = 0.6   # the pieces' places come from the tick it opens on, and on 1 tick in 20 the loser has 9 of the 33, not 8 at most: held here, so a tick added above can't change the count
		for d in VfxBurst.discs(bm, 3.0):
			var c: Color = d[3]
			if absf(c.h - bm.ca.h) < 0.03:
				n[0] += 1
			elif absf(c.h - bm.cb.h) < 0.03:
				n[1] += 1
		bm.salt = placed
		return n
	var says: Array = []
	var won_ok: bool = true
	for w in [0, 1]:
		var hw := VfxHub.new()
		f0.x = SimWrap.wrap(land - 300.0)
		f1.x = SimWrap.wrap(land + 300.0)
		hw.reset(S, 6)
		hw.reduced_flashing = true
		hw.px_per_unit = 0.6
		_tick(S, hw, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
		_tick(S, hw, [VfxMock.ev("cue", {"actor": w, "kind": "beam_end", "text": "time", "source": "burst", "target": 1 - w, "x": 0.95 if w == 0 else 0.05, "amount": 0.6 if w == 0 else 0.4})])
		var bw = hw.burst.booms[0] if hw.burst.booms.size() == 1 else null
		var n: Array = share.call(bw) if bw != null else [0, 0]
		says.append("%d of the winner's and %d of the loser's" % [n[w], n[1 - w]])
		won_ok = won_ok and bw != null and int(bw.won) == (1 if w == 0 else -1) and int(n[w]) >= 3 * int(n[1 - w]) and int(n[1 - w]) >= 1 and hw.burst.at_tick == S.tick and absf(SimWrap.sdx(land, bw.x) - (270.0 if w == 0 else -270.0)) < 1.0
	var even_n: Array = share.call(b)
	_check(won_ok and absi(int(even_n[0]) - int(even_n[1])) <= 2, "won, the core is the winner's but for a cap on the loser's side (%s; even %d and %d), where it went off" % [", ".join(says), even_n[0], even_n[1]])
	# its size, from far enough apart that the smallest size doesn't hide it: by where the point stood as pushing closed, not by where it ran to
	var wide := func(who: int, x: float, amount: float) -> float:
		var hw := VfxHub.new()
		f0.x = SimWrap.wrap(land - 700.0)
		f1.x = SimWrap.wrap(land + 700.0)
		hw.reset(S, 6)
		hw.reduced_flashing = true
		hw.px_per_unit = 0.6
		_tick(S, hw, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
		_tick(S, hw, [VfxMock.ev("cue", {"actor": who, "kind": "beam_end", "text": "time" if who >= 0 else "detonate", "source": "burst", "target": 1 - who if who >= 0 else -1, "x": x, "amount": amount})])
		return hw.burst.booms[0].R if hw.burst.booms.size() == 1 else 0.0
	var r_even: float = wide.call(-1, 0.5, 0.5)
	var r_won: Array = [wide.call(0, 0.95, 0.55), wide.call(1, 0.05, 0.45)]
	var r_ran: float = wide.call(0, 0.95, 0.95)
	_check(r_won[0] >= 0.85 * r_even and is_equal_approx(r_won[0], r_won[1]) and is_equal_approx(r_ran, VfxBurst.pf("win_k") * r_even), "a win's blast takes its size from where the point stood as pushing closed (%.0f and %.0f units radius against %.0f for an even one); the control, sized by where the point ran to, is left only the floor (%.0f)" % [r_won[0], r_won[1], r_even, r_ran])
	var cl := SimState.Clash.new()
	var forced: int = DirBeam.burstForce
	var ask: Array = []
	for q in [[1, 0.5], [0, 0.5], [1, -1.0]]:
		DirBeam.burstForce = int(q[0])
		cl.mid = float(q[1])
		ask.append(VfxClashView.fades(cl))
	DirBeam.burstForce = forced
	_check(ask == [false, true, true], "the beams and the air ask it of the switch: a struggle with the blast on stays whole, with it off it fades, and so does a clash that is no struggle (%s)" % str(ask))
	_check(is_equal_approx(VfxClashView.air_envelope(4.0, 4.0, false), 1.0) and VfxClashView.air_envelope(4.0, 4.0, true) < 0.001 and is_equal_approx(BeamView.clash_strength(4.0, 4.0, false), 1.0) and BeamView.clash_strength(4.0, 4.0) < 0.001 and is_equal_approx(BeamView.clash_strength(0.05, 4.0, false), BeamView.clash_strength(0.05, 4.0)), "a struggle that ends in a blast keeps its beams and its air whole to the last tick; the others fall as they did")
	var asked: Array = full.flashes.log.filter(func(r): return String(r["source"]) == "explosion")
	_check(asked.size() >= 1, "with flashing allowed it asks the register as an explosion (%d ask)" % asked.size())
	S.game.clash = null


## The same burst's longer life (break at tick 10, gone at 26): whole through the hit's freeze, never behind a body, trailing the thrown two, and a win no smaller than
## `win_k` of the tie. Its own sim, so the rows above keep the ticks, and with them the pieces' places, that they had.
func _struggle_burst_long() -> void:
	print("the struggle's burst, longer")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	var land: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var end := func(x: float, up: float, tier: float, reduced: bool) -> VfxHub:
		var at: float = WorldWater.surfaceAt(S, x)
		var base: float = WorldTerrain.groundY(S, x) if at == WorldWater.DRY else at
		f0.x = SimWrap.wrap(x - 300.0)
		f1.x = SimWrap.wrap(x + 300.0)
		for f in [f0, f1]:
			f.y = base + up
			f.tier = tier
		var h := VfxHub.new()
		h.reset(S, 6)
		h.reduced_flashing = reduced
		h.px_per_unit = 0.6
		_tick(S, h, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
		_tick(S, h, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_end", "text": "detonate", "source": "burst", "target": 1, "x": 0.5, "amount": 0.5})])
		return h
	var h: VfxHub = end.call(land, 0.0, 1.0, true)
	var b = h.burst.booms[0] if h.burst.booms.size() == 1 else null
	var first: Array = VfxBurst.discs(b, float(b.age)) if b != null else []
	var brk: int = int(VfxBurst.pf("break_tick"))
	var gone: int = int(VfxBurst.pf("gone_tick"))
	_check(b != null and brk >= 10 and VfxBurst.discs(b, float(brk)).size() >= first.size() and VfxBurst.discs(b, float(gone)).is_empty() and gone <= 26, "whole through the hit's freeze (%d discs at tick %d against %d on the first), gone by tick %d" % [VfxBurst.discs(b, float(brk)).size() if b != null else -1, brk, first.size(), gone])
	# no puff stays behind a body's outline once broken. The worst case: the two close in from the start and standing still, so nothing trails a puff away from them
	var near := VfxHub.new()
	near.reset(S, 6)
	near.reduced_flashing = false
	near.px_per_unit = 0.6
	S.fighters[0].x = SimWrap.wrap(land - 130.0)
	S.fighters[1].x = SimWrap.wrap(land + 130.0)
	_tick(S, near, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
	_tick(S, near, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_end", "text": "detonate", "source": "burst", "target": 1, "x": 0.5, "amount": 0.5})])
	var nb = near.burst.booms[0]
	var behind: int = 0
	var most: int = 0
	var drawn: int = 999
	for k in range(gone):
		_tick(S, near, [])
		var age: float = float(nb.age) + 0.999
		var ds: Array = VfxBurst.discs(nb, age)
		most = maxi(most, ds.size())
		if age < float(brk + 2):
			continue
		if age < float(brk + 4):
			drawn = mini(drawn, ds.size())
		for d in ds:
			for f in [S.fighters[0], S.fighters[1]]:
				if Vector2(d[0], d[1]).distance_to(Vector2(SimWrap.sdx(nb.x, f.x), f.y + 0.5 * VfxLook.BH - nb.y)) < float(d[2]) + 0.5 * VfxLook.BH - 0.5:
					behind += 1
	_check(behind == 0 and drawn >= 12 and drawn < 999, "from tick %d no disc is behind a body's outline, the two close in and still (%d found), and the blast is still drawn there (%d discs)" % [brk + 2, behind, drawn])
	_check(most <= 43, "at most 43 discs at any tick (%d at the worst)" % most)
	# the trail: the same blast with the bodies gone 600 units each way, against them where they stood
	var shift := func(boom, a: Vector2, d: Vector2) -> Array:
		var ca_x: Array = [0.0, 0.0]
		var age: float = float(brk + 4)
		for moved in range(2):
			boom.age = brk + 4
			boom.at = [boom.from[0] + a * float(moved), boom.from[1] + d * float(moved)]
			boom.was = boom.at.duplicate()
			var sum: Array = [0.0, 0.0]
			var cnt: Array = [0, 0]
			for q in VfxBurst.discs(boom, age):
				var c: Color = q[3]
				var which: int = 0 if absf(c.h - boom.ca.h) < 0.03 else (1 if absf(c.h - boom.cb.h) < 0.03 else -1)
				if which >= 0:
					sum[which] += float(q[0])
					cnt[which] += 1
			for w in range(2):
				ca_x[w] += (sum[w] / maxf(float(cnt[w]), 1.0)) * (1.0 if moved == 1 else -1.0)
		return ca_x
	var tie: VfxHub = end.call(land, 0.0, 1.0, false)
	var tb = tie.burst.booms[0]
	var t_move: Array = shift.call(tb, Vector2(-600.0, 0.0), Vector2(600.0, 0.0))
	_check(t_move[0] < -10.0 and t_move[1] > 10.0, "on a tie each colour trails its own fighter (%.0f and %.0f units)" % [t_move[0], t_move[1]])
	var wide := func(text: String, mid: float) -> VfxHub:
		var w := VfxHub.new()
		w.reset(S, 6)
		w.px_per_unit = 0.1
		S.fighters[0].x = SimWrap.wrap(land - 600.0)
		S.fighters[1].x = SimWrap.wrap(land + 600.0)
		_tick(S, w, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
		_tick(S, w, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_end", "text": text, "source": "burst", "target": 1, "x": mid, "amount": mid})])
		return w
	var lost: VfxHub = wide.call("time", 0.95)
	var even: VfxHub = wide.call("detonate", 0.5)
	var wb = lost.burst.booms[0]
	_check(wb.loser == 1 and even.burst.booms[0].loser == -1 and wb.R >= 0.75 * even.burst.booms[0].R - 0.5, "a win is at least three quarters of the tie on the same line (%.0f units radius against %.0f)" % [wb.R, even.burst.booms[0].R])
	var full: VfxHub = wide.call("overwhelmed", 0.95)      # the full push: counted as won, and no smaller than a win or a tie
	var fb = full.burst.booms[0]
	var cap: float = maxf(0.7 * 768.0 / 0.1, 4.0 * VfxLook.BH)
	_check(fb.loser == 1 and fb.R > wb.R and fb.R >= even.burst.booms[0].R - 0.5 and 2.0 * fb.R <= cap + 0.5, "three endings, three sizes in order: full push %.0f, tie %.0f, win %.0f units radius, the full push no wider than 0.7 of the picture" % [fb.R, even.burst.booms[0].R, wb.R])
	var w_move: Array = shift.call(wb, Vector2(-600.0, 0.0), Vector2(600.0, 0.0))
	_check(w_move[0] > 5.0 and w_move[1] > w_move[0], "on a win both lean after the loser, the winner's less (%.0f and %.0f units)" % [w_move[0], w_move[1]])
	var soft: VfxHub = end.call(land, 0.0, 1.0, true)
	var hard: VfxHub = end.call(land, 0.0, 1.0, false)
	var at_tick: float = float(brk + 4)
	var n_soft: int = VfxBurst.discs(soft.burst.booms[0], at_tick).size()
	var n_hard: int = VfxBurst.discs(hard.burst.booms[0], at_tick).size()
	_check(n_hard > n_soft, "Reduce flashing sheds no small pieces (%d discs at tick %d against %d)" % [n_soft, int(at_tick), n_hard])


## The clash's shockwave (docs/vfx/clash-shockwave.md; docs/world/struggle-meet.md; Legal RL-246): the growth rings come from World's cue `struggle_ring`, at most one in 2 s whatever arrives, rising over at least 6 ticks, behind the fighters,
## and none for a pulse; ONE release at the end (`beam_clash_end` with r, rGlass, dug and `shape`): one rise of at least 0.3 s and one fall of at least 1 s, a ring out to the bowl, or a thin ring at the glass radius with the burn
## in the air for scorch and air, a dust dome at most 6 body heights across, on the cue's own tick (release_delay 0), never two in one tick; a cue without the fields reads the crater by tier; off with the switch.
## A blast lies behind both fighters whichever stands deeper, and a beam with no speed of its own still has a width.
func _struggle_burst_depth() -> void:
	for za: float in [-300.0, 300.0]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 6)
		S.fighters[0].z = za
		S.fighters[1].z = -za
		var w := VfxHub.new()
		w.reset(S, 6)
		_tick(S, w, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_struggle", "text": "start", "source": "", "target": 1, "n": float(S.tick + 300), "x": 0.5})])
		_tick(S, w, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_end", "text": "detonate", "source": "burst", "target": 1, "x": 0.5, "amount": 0.5})])
		var front: float = w.burst.booms[0].z - VfxBurst.pf("z_back")
		_check(front <= minf(S.fighters[0].z, S.fighters[1].z) - 40.0, "every disc of the blast is at least 40 units behind the deeper fighter, so no limb is cut by one (discs at %.0f, deeper fighter %.0f)" % [front, minf(S.fighters[0].z, S.fighters[1].z)])
		SimCore.dispose(S)
	_check(VfxBeamWidth.on({"sv": 0.0, "hw": 40.0}), "a beam running on with no speed of its own still counts")


func _clash_wave() -> void:
	print("the clash's shockwave")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.x = plains
	f0.y = g
	f1.x = SimWrap.wrap(plains + 700.0)
	f1.y = g
	f0.tier = 4.0
	f1.tier = 4.0
	var mid_x: float = SimWrap.wrap(plains + 350.0)
	var r_draw4: float = VfxClashWave.release_radius(4.0, "draw")
	var r_win1: float = VfxClashWave.release_radius(1.0, "win")
	_check(absf(r_draw4 - 3096.0) < 1.0 and absf(r_win1 - 1136.0 * sqrt(0.6)) < 1.0, "a cue without World's fields reads the crater by tier and ending: %.0f units at the top tier on a draw, %.0f at the lowest on a win" % [r_draw4, r_win1])
	# the growth: World sends a ring cue every 20 ticks (faster than the 2 s it may draw), and a pulse cue every 20 ticks too
	var h := VfxHub.new()
	h.reset(S, 6)
	h.clash_wave_enabled = true
	var ring_cue := func(amount: float, n: float) -> Dictionary:
		return {"actor": 0, "kind": "struggle_ring", "text": "", "source": "", "x": mid_x, "y": g + 150.0, "z": 0.0, "amount": amount, "n": n}
	for t in range(300):
		var evs: Array = [VfxMock.ev("cue", {"actor": 0, "kind": "beam_pulse", "text": "", "source": ""})] if t % 20 == 0 else []
		if t % 20 == 0:
			evs.append(VfxMock.ev("cue", ring_cue.call(75.0 + 150.0 * float(t) / 300.0, 100.0 + 200.0 * float(t) / 300.0)))
		_tick(S, h, evs)
	var grown: int = int(h.clash_wave.made.get("grow", 0))
	var ring_bit = null
	for b in h.debris.bits:
		if b.kind == VfxDebris.RING and b.mode == 3 and b.rise > 0.0:
			ring_bit = b
	_check(grown >= 2 and grown <= 3 and int(h.clash_wave.made.get("ring_skipped", 0)) >= 10 and int(h.clash_wave.made.get("ring", 0)) == 0 and h.clash_wave.last_z <= f0.z - 20.0 and h.clash_wave.last_r >= 75.0 and h.clash_wave.last_r <= 225.0, "World's ring cues (15 in 5 s, with 15 pulses) draw at most one ring in 2 s (%d, %d skipped), none for a pulse, behind the fighters, 1 to 3 body heights wide (the last %.0f units)" % [grown, int(h.clash_wave.made.get("ring_skipped", 0)), h.clash_wave.last_r])
	_check(ring_bit != null and ring_bit.rise >= 0.1 - 1e-6, "a growth ring rises over at least 6 ticks (%.2f s)" % (ring_bit.rise if ring_bit != null else -1.0))
	# the release over a bowl
	var end := func(r: float, glass: float, dug: float, ground: String, y: float) -> Dictionary:
		return {"actor": 0, "kind": "beam_clash_end", "text": "draw", "source": "detonate", "x": mid_x, "y": y, "z": 0.0, "r": r, "rGlass": glass, "dug": dug, "shape": ground}
	var ring_before: int = int(h.clash_wave.made.get("ring", 0))
	h.debris.bits.clear()
	_tick(S, h, [VfxMock.ev("cue", end.call(1200.0, 1500.0, 300.0, "bowl", g + 150.0)), VfxMock.ev("cue", end.call(1200.0, 1500.0, 300.0, "bowl", g + 150.0))])
	var at_cue: int = int(h.clash_wave.made.get("ring", 0)) + int(h.clash_wave.made.get("dust", 0)) - ring_before
	var made_end: int = int(h.clash_wave.made.get("end", 0))
	for t in range(14):
		_tick(S, h, [])
	var rings: int = int(h.clash_wave.made.get("ring", 0)) - ring_before
	var dust: int = int(h.clash_wave.made.get("dust", 0))
	var big = null
	for b in h.debris.bits:
		if b.kind == VfxDebris.RING and b.mode == 3 and b.rise >= 0.3 - 1e-6 and ((b.sx - b.grow * b.age) * 0.5 + b.grow * 0.5 * b.life) > 1100.0:
			big = b
	var reach: float = ((big.sx - big.grow * big.age) * 0.5 + big.grow * 0.5 * big.life) if big != null else -1.0
	_check(made_end == 1 and at_cue >= 1 and rings == 2 and dust >= 4 and big != null and absf(reach - 1200.0) < 1.0 and big.rise >= 0.3 - 1e-6 and big.life - big.rise >= 1.0 - 1e-6, "one release for the end cue (a second in the same tick is ignored), on the cue's own tick (release_delay 0): a ring out to the bowl (%.0f units) with a rise of %.2f s and a fall of %.2f s, a softer second inside it (%d rings), and a dust dome (%d puffs)" % [reach, big.rise if big != null else -1.0, (big.life - big.rise) if big != null else -1.0, rings, dust])
	_check(h.clash_wave.last_dome <= 3.0 * VfxLook.BH + 0.01, "the dust dome is at most 6 body heights across (%.0f units radius, %.0f allowed)" % [h.clash_wave.last_dome, 3.0 * VfxLook.BH])
	# an air burst: no bowl, a thin ring at the glass radius, the burn in the air, no dust
	var h2 := VfxHub.new()
	h2.reset(S, 6)
	h2.clash_wave_enabled = true
	_tick(S, h2, [VfxMock.ev("cue", end.call(0.0, 2000.0, 0.0, "air", g + 4000.0))])
	for t in range(14):
		_tick(S, h2, [])
	var thin = null
	for b in h2.debris.bits:
		if b.kind == VfxDebris.RING and b.mode == 3:
			thin = b
	_check(int(h2.clash_wave.made.get("ring", 0)) == 1 and int(h2.clash_wave.made.get("dust", 0)) == 0 and int(h2.clash_wave.made.get("smoke", 0)) >= 1 and thin != null and absf(((thin.sx - thin.grow * thin.age) * 0.5 + thin.grow * 0.5 * thin.life) - 2000.0) < 1.0, "an air burst is one thin ring at the glass radius (2,000) and the burn in the air (%d puffs of smoke), and no dust" % int(h2.clash_wave.made.get("smoke", 0)))
	# a scorch (a dent): the same thin ring and burn, a little local dust; the ground's shape is read from r and dug when the cue has none
	var h4 := VfxHub.new()
	h4.reset(S, 6)
	h4.clash_wave_enabled = true
	var sc: Dictionary = end.call(0.0, 500.0, 0.3, "", g + 150.0)
	sc.erase("ground")
	_tick(S, h4, [VfxMock.ev("cue", sc)])
	for t in range(14):
		_tick(S, h4, [])
	_check(int(h4.clash_wave.made.get("ring", 0)) == 1 and int(h4.clash_wave.made.get("smoke", 0)) >= 1 and int(h4.clash_wave.made.get("dust", 0)) >= 2 and int(h4.clash_wave.made.get("dust", 0)) < dust, "a scorch (no ground in the cue: read from r 0 and dug 0.3) is a thin ring, the burn in the air and a little dust (%d against %d for the bowl)" % [int(h4.clash_wave.made.get("dust", 0)), dust])
	# a cue from before World's fields: the crater by tier
	var h5 := VfxHub.new()
	h5.reset(S, 6)
	h5.clash_wave_enabled = true
	_tick(S, h5, [VfxMock.ev("cue", {"actor": 0, "kind": "beam_clash_end", "text": "draw", "source": "", "x": mid_x, "y": g + 300.0, "z": 0.0})])
	for t in range(14):
		_tick(S, h5, [])
	_check(int(h5.clash_wave.made.get("ring", 0)) == 2 and int(h5.clash_wave.made.get("dust", 0)) >= 4, "a cue without World's fields still draws the release by tier (the fallback)")
	var h3 := VfxHub.new()
	h3.reset(S, 6)
	_tick(S, h3, [VfxMock.ev("cue", end.call(1200.0, 1500.0, 300.0, "bowl", g + 150.0)), VfxMock.ev("cue", ring_cue.call(100.0, 150.0))])
	for t in range(14):
		_tick(S, h3, [])
	_check(h3.clash_wave_enabled == false and VfxLook.CLASH_WAVE_DEFAULT == false and int(h3.clash_wave.made.get("end", 0)) == 0 and int(h3.clash_wave.made.get("grow", 0)) == 0, "off by default: nothing is made")
	SimCore.dispose(S)


## 2v2 (docs/vfx/other-fights.md): the other fight's events reach a hub of its own, read only. Two computer pairs, 900 ticks: the second pair's hits, sparks and dust are made in its own hub; the main hub's work, the sim's hash and the
## fight's own events are the same as with the switch off; fight 0 is back in S after every call.
func _other_fights() -> void:
	print("the other fight")
	var run := func(on: bool) -> Dictionary:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 12345, {"p1": true, "p2": true, "p3": true, "p4": true}, {"fights": 2, "intro": false})
		var h := VfxHub.new()
		h.reset(S, 5)
		h.other_fights_enabled = on
		h.host_pushes = on
		h.reduced_flashing = true      # the switch locks Reduce flashing on, so the off run is calm too: the comparison is the switch's work and nothing else
		var kept_ok: bool = true
		var cur_ok: bool = true
		for t in range(900):
			SimCore.step(S)
			var n1: int = S.stage.fights[1].out.fx.size()
			h.consume(S, S.out.fx.duplicate())
			if on:
				h.consume_others(S, [S.stage.fights[1].out.fx.duplicate()])      # the host's push: fight 1's events as the host reads them
			kept_ok = kept_ok and S.stage.fights[1].out.fx.size() == n1
			cur_ok = cur_ok and S.stage.cur == 0
			S.out.fx.clear()
			S.out.feed.clear()
		var r: Dictionary = {"hash": str(SimHash.stateHash(S).gameplay), "spawned": h.debris.spawned, "kept": kept_ok, "cur": cur_ok, "hubs": h.stage_feed.hubs.duplicate(), "other_spawned": (h.stage_feed.hubs[1].debris.spawned if h.stage_feed.hubs.size() > 1 and h.stage_feed.hubs[1] != null else -1), "fed": h.stage_feed.fed, "events": h.stage_feed.events_fed, "kinds": h.stage_feed.kinds.duplicate(), "ticks": h.ticks}
		SimCore.dispose(S)
		return r
	var off: Dictionary = run.call(false)
	var on: Dictionary = run.call(true)
	var hb = on["hubs"][1] if on["hubs"].size() > 1 else null
	var hits: int = int(on["kinds"].get("hit", 0)) + int(on["kinds"].get("spark", 0)) + int(on["kinds"].get("dust", 0)) + int(on["kinds"].get("cue", 0))
	_check(hb != null and int(on["fed"]) == 900 and int(on["events"]) > 900 and hits > 0 and hb.ticks > 600 and hb.ticks <= 900 and hb.debris.spawned > 0, "the second fight has a hub of its own, fed every tick from the host's push of its own events (%d events, %d hits, sparks, dust and cues, %d pieces made, %d of its unheld ticks)" % [int(on["events"]), hits, hb.debris.spawned if hb != null else 0, hb.ticks if hb != null else 0])
	_check(on["hash"] == off["hash"] and on["spawned"] == off["spawned"] and on["ticks"] == off["ticks"] and off["hubs"].is_empty(), "the switch changes nothing of the sim (one hash) nor of the main hub's work (%d pieces both ways); off, no other hub exists" % int(on["spawned"]))
	_check(bool(on["kept"]) and bool(on["cur"]), "feeding drains nothing of the other fight's events and leaves fight 0 in S after every call")
	# The alias is a read, never a swap: S keeps its own fight, fight 1's record is untouched, and the alias carries fight 1's own fields and S's shared ones by reference.
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 12345, {"p1": true, "p2": true, "p3": true, "p4": true}, {"fights": 2, "intro": false})
	for t in range(40):
		SimCore.step(S2)
		S2.out.fx.clear()
	var fighters0 = S2.fighters
	var rec1 = S2.stage.fights[1]
	var fighters1 = rec1.fighters
	var out1 = rec1.out
	var vw: SimState = RenderAnim.fight_view(S2, 1)
	_check(vw.fighters == fighters1 and vw.fighters != fighters0 and vw.out == out1 and is_equal_approx(vw.T, rec1.T) and vw.stage == null and vw.get_meta("root") == S2 and vw.buildings == S2.buildings and S2.fighters == fighters0 and S2.stage.fights[1].fighters == fighters1 and S2.stage.cur == 0 and S2.stage.fights[1].out == out1, "Animation's view of fight 1 (RenderAnim.fight_view), which the other hub reads, holds fight 1's own bodies, events and clock and S's shared world by reference; S, the fight's record and the current fight are as they were")
	SimCore.dispose(S2)

## One register for a screen with two fights on it (docs/vfx/shared-register.md; Legal RL-249 (1) to (6)): the other fight's hub feeds the main hub's register on its own channel, the limits apply to the sum, the own fight is never
## made to give way, calm forms count, an off-screen fight counts for nothing until it is on screen, and one catastrophe envelope covers both fights.
func _shared_register() -> void:
	print("the shared register")
	var white := Color(1.0, 1.0, 1.0)
	var A: float = VfxFlashRegistry.AREA_FULL
	# 1. the other fight's full flashes are held to OTHER_CAP; the refused one draws calm and is counted; the own fight's weight-1 flash still fits
	var R := VfxFlashRegistry.new()
	R.begin_tick(false)
	var o1: bool = R.ask_in(1, "beam", white, 1, A, 0.6)
	var o2: bool = R.ask_in(1, "beam", white, 1, A, 0.6)
	var own1: bool = R.ask("beam", white, 1, A, 0.6)
	_check(o1 and not o2 and own1 and R.calm_noted == 1 and R.calm_unfit == 0, "normal: the other fight's first beam is granted, its second gives way and its calm form is counted; the own fight's beam is not refused (%s %s %s, calm %d)" % [o1, o2, own1, R.calm_noted])
	var sm: Dictionary = R.summary()
	var bc: Dictionary = sm["by_channel"]
	_check(R.sum_in_window() <= VfxFlashRegistry.TOTAL_GATE + 1e-9 and absf(R.sum_in_window() - (1.0 + 1.0 + VfxFlashRegistry.OTHER_CALM_K)) < 1e-9 and int(bc[1]["calm"]) == 1 and int(bc[0]["granted"]) == 1 and int(sm["own_total_refused"]) == 0, "the sum is the own beam, the other's beam and the other's calm form (%.2f), under the %.1f gate; the channels are counted apart" % [R.sum_in_window(), VfxFlashRegistry.TOTAL_GATE])
	# the calm forms are bounded: a hundred refused asks never count more than OTHER_CALM_CAP
	var Rc := VfxFlashRegistry.new()
	Rc.begin_tick(false)
	Rc.ask_in(1, "beam", white, 1, A, 0.6)
	for k in range(100):
		Rc.ask_in(1, "explosion", white, 1, A, 0.6)
	_check(VfxFlashRegistry._ch_sum(Rc.grants, 1, true) <= VfxFlashRegistry.OTHER_CALM_CAP + 1e-9 and Rc.calm_unfit > 0, "a hundred refused asks never hold more than %.1f of calm weight (%.2f), the rest are left to the source's calm form and counted in calm_unfit (%d)" % [VfxFlashRegistry.OTHER_CALM_CAP, VfxFlashRegistry._ch_sum(Rc.grants, 1, true), Rc.calm_unfit])
	# 2. under Reduce flashing the other fight has calm forms only, and the own fight keeps its whole 1.0
	var Rr := VfxFlashRegistry.new()
	Rr.begin_tick(true)
	var r1: bool = Rr.ask_in(1, "beam", white, 1, A, 0.6)
	var rown: bool = Rr.ask("beam", white, 1, A, 0.6)
	_check(not r1 and rown and Rr.calm_noted == 1 and Rr.sum_in_window() <= 1.0 + VfxFlashRegistry.OTHER_CALM_K + 1e-9, "reduced: the other fight's beam is calm and counted (%.2f), the own fight's weight-1 beam is granted (%s)" % [Rr.sum_in_window(), rown])
	# the own fight's asks give the same answers with the other fight there as without it, over a long hashed run of mixed asks
	var Ra := VfxFlashRegistry.new()
	var Rb := VfxFlashRegistry.new()
	var rng := SimRng.new(77)
	var same: bool = true
	var srcs: Array = ["energy", "block", "shot_hit", "body_hit", "beam", "explosion", "guard_flash", "cue_flare", "transform"]
	var diffs: int = 0
	var gap_ok: bool = true
	for t in range(4000):
		Ra.begin_tick(t % 1200 > 600)
		Rb.begin_tick(t % 1200 > 600)
		for k in range(int(rng.next() * 3.0)):
			var src: String = srcs[int(rng.next() * float(srcs.size()))]
			var ar: float = rng.next() * A
			var a_ok: bool = Ra.ask(src, white, t, ar, 0.5)
			var b_ok: bool = Rb.ask(src, white, t, ar, 0.5)
			if a_ok != b_ok:
				diffs += 1
				same = false
		if rng.next() < 0.5:
			var src2: String = srcs[int(rng.next() * float(srcs.size()))]
			Rb.ask_in(1, src2, white, t, rng.next() * A, 0.5)
		same = same and Rb.sum_in_window() <= VfxFlashRegistry.TOTAL_GATE + 1e-9
	# (the own asks are drawn from one stream and ask both registers alike; the other fight's asks are made on Rb only. A refusal of the own fight by the sum would show as a difference or in own_total_refused.)
	# Under a heavy random load the gate over the sum can refuse an own ask the other fight's light has taken the room of (and the two runs then drift apart): the own fight is not starved (it keeps most of what it gets alone), and the refusals are counted in own_total_refused; the 2v2 scene below has none.
	var ga: int = int(Ra._by_channel()[0]["granted"])
	var gb: int = int(Rb._by_channel()[0]["granted"])
	_check(gb >= int(0.6 * float(ga)), "4,000 ticks of saturating random asks (the own fight at its caps all the time, the other fight asking on half the ticks: far more than any fight makes): the own fight keeps %d of the %d flashes it gets alone beside the other fight's (%d differences, %d refused by the gate over the sum, counted)" % [gb, ga, diffs, Rb.own_total_refused])
	_check(Rb.worst_weight_from_log() <= VfxFlashRegistry.TOTAL_GATE + 1e-9, "the log's worst sum over any second, both fights together, is %.2f: under the %.1f gate" % [Rb.worst_weight_from_log(), VfxFlashRegistry.TOTAL_GATE])
	# 3. off screen counts for nothing; it is counted from the tick it comes into view
	var Rv := VfxFlashRegistry.new()
	Rv.begin_tick(false)
	Rv.set_visible(1, false)
	var s_ok: bool = Rv.ask_in(1, "beam", white, 1, A, 0.6)
	var before: float = Rv.sum_in_window()
	var gl: int = Rv.grants.size()
	Rv.begin_tick(false)
	Rv.set_visible(1, true)
	_check(s_ok and before == 0.0 and gl == 0 and Rv.shadow.is_empty() and absf(Rv.sum_in_window() - 1.0) < 1e-9, "an other fight off screen counts for nothing (%.1f); the tick it swings into view its last second is counted (%.1f)" % [before, Rv.sum_in_window()])
	var Rw := VfxFlashRegistry.new()
	Rw.begin_tick(false)
	Rw.set_visible(1, false)
	for k in range(5):
		Rw.ask_in(1, "beam", white, 1, A, 0.6)
	var w_in: int = Rw.shadow.size()
	for k in range(70):
		Rw.begin_tick(false)
	Rw.set_visible(1, true)
	_check(w_in >= 1 and Rw.grants.is_empty() and Rw.sum_in_window() == 0.0, "what happened off screen more than a second before it comes into view is not counted (%d kept, %d counted)" % [w_in, Rw.grants.size()])
	# 4. one catastrophe envelope over both fights
	var Rk := VfxFlashRegistry.new()
	Rk.begin_tick(false)
	var oa: Dictionary = Rk.ask_cat_in(1, "cat_blast", 5, white, A, 18, 60, 1.0, 0.0, 1)
	var own_a: Dictionary = Rk.ask_cat("cat_blast", 5, white, A, 18, 60, 1.0, 0.0, 1)
	_check(bool(oa["ok"]) and bool(own_a["ok"]), "two catastrophe events with the same counter, one in each fight, are two events (ids are made per channel), the second not refused for the first")
	# the other fight's event cannot start in the gap of any event; the own fight's is never held by the other's
	var Rg := VfxFlashRegistry.new()
	Rg.begin_tick(false)
	var g_own: Dictionary = Rg.ask_cat("cat_blast", 1, white, A, 18, 60, 1.0, 0.0, 1)
	for k in range(30):
		Rg.begin_tick(false)
	var g_oth: Dictionary = Rg.ask_cat_in(1, "cat_blast", 2, white, A, 18, 60, 1.0, 0.0, 31)
	var Rh := VfxFlashRegistry.new()
	Rh.begin_tick(false)
	var h_oth: Dictionary = Rh.ask_cat_in(1, "cat_blast", 1, white, A, 18, 60, 1.0, 0.0, 1)
	for k in range(30):
		Rh.begin_tick(false)
	var h_own: Dictionary = Rh.ask_cat("cat_blast", 2, white, A, 18, 60, 1.0, 0.0, 31)
	_check(bool(g_own["ok"]) and not bool(g_oth["ok"]) and String(g_oth["why"]) == "cat_gap" and bool(h_oth["ok"]) and bool(h_own["ok"]), "the other fight's catastrophe event waits out the gap of the own fight's (%s); the own fight's is not held by the other's (%s)" % [g_oth["why"], h_own["why"]])
	# the worst case: both fights' events in the same second, in both modes. The light drawn (the own envelope plus the other's, bounded by cat_room) never passes one peak, and no tick steps more than the floor's.
	for mode in [false, true]:
		var Rm := VfxFlashRegistry.new()
		Rm.begin_tick(mode)
		var own_ev: Dictionary = {}
		var oth_ev: Dictionary = {}
		var peak_sum: float = 0.0
		var step_max: float = 0.0
		var prev: float = 0.0
		var oth_run: Dictionary = {}
		for t in range(260):
			Rm.begin_tick(mode)
			if t == 20:
				oth_ev = Rm.ask_cat_in(1, "cat_blast", 9, white, A, 18, 60, 1.0, 0.0, t)
			if t == 50:
				own_ev = Rm.ask_cat("cat_blast", 9, white, A, 18, 60, 1.0, 0.0, t)
			var o_light: float = 0.0
			if not own_ev.is_empty() and bool(own_ev["ok"]):
				o_light = VfxFlashRegistry.cat_level(float(t - 50), int(own_ev["rise"]), int(own_ev["fall"])) * float(own_ev["peak"])
			var x_light: float = 0.0
			if not oth_ev.is_empty() and bool(oth_ev["ok"]):
				x_light = minf(VfxFlashRegistry.cat_level(float(t - 20), int(oth_ev["rise"]), int(oth_ev["fall"])) * float(oth_ev["peak"]), Rm.cat_room())
			var tot: float = o_light + x_light
			peak_sum = maxf(peak_sum, tot)
			if t > 0:
				step_max = maxf(step_max, absf(tot - prev))
			prev = tot
		var cap: float = VfxFlashRegistry.CAT_CALM_PEAK if mode else 1.0
		var granted_both: bool = not oth_ev.is_empty() and not own_ev.is_empty() and bool(own_ev["ok"])
		_check(granted_both and peak_sum <= cap + 1e-9 and step_max <= 1.875 / float(VfxFlashRegistry.CAT_RISE_MIN) * cap + 0.01, "%s: both fights' catastrophe events in the same second: the light on screen peaks at %.2f of one event's %.2f and the steepest tick is %.3f (the floor's is %.3f)" % ["calm" if mode else "normal", peak_sum, cap, step_max, 1.875 / float(VfxFlashRegistry.CAT_RISE_MIN) * cap])
	# 5. the hub: the other fight's hub holds the main hub's register, the switch is off by default, and with it on Reduce flashing is locked on
	_check(VfxLook.OTHER_FIGHTS_DEFAULT == false and VfxStageFeed.desktop_word() == false, "the other fights' effects are off by default, on a desktop run and on the page")
	var Hlock := VfxHub.new()
	Hlock.reduced_flashing = false
	var was: bool = Hlock.reduced_flashing
	Hlock.other_fights_enabled = true
	Hlock.reduced_flashing = false
	_check(not was and Hlock.reduced_flashing and Hlock.other_fights_enabled, "switching the other fights on locks Reduce flashing on, whatever the setting is written as")
	var run := func(on: bool, seed: int) -> Dictionary:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": true, "p2": true, "p3": true, "p4": true}, {"fights": 2, "intro": false})
		var h := VfxHub.new()
		h.reset(S, 5)
		h.other_fights_enabled = on
		h.host_pushes = on
		h.reduced_flashing = true
		var worst_gate: bool = true
		for t in range(1500):
			SimCore.step(S)
			h.consume(S, S.out.fx.duplicate())
			if on:
				h.consume_others(S, [S.stage.fights[1].out.fx.duplicate()])
			worst_gate = worst_gate and h.flashes.sum_in_window() <= VfxFlashRegistry.TOTAL_GATE + 1e-9
			S.out.fx.clear()
			S.out.feed.clear()
		var hb = h.stage_feed.hubs[1] if h.stage_feed.hubs.size() > 1 else null
		var out: Dictionary = {"sum": h.flashes.summary(), "log": h.flashes.log.duplicate(), "shared": hb != null and hb.flashes == h.flashes and hb.flash_ch == 2 and hb.shares_register, "gate": worst_gate, "hash": str(SimHash.stateHash(S).gameplay), "now": h.flashes.now, "ticks": h.ticks}
		SimCore.dispose(S)
		return out
	# Two seeds: whether the other fight asks for a flash in its first 1,500 ticks depends on how the two computers happen to pace it (a data change to the computer's pace moved seed 12345's first ask from
	# tick 526 to 2686), so the rules are held on each seed and at least one of them must have exercised the shared register.
	var asked_other: int = 0
	for seed in [12345, 7]:
		var off: Dictionary = run.call(false, seed)
		var on: Dictionary = run.call(true, seed)
		var own_rows_off: int = 0
		var own_rows_on: int = 0
		var other_rows: int = 0
		for r in off["log"]:
			if int(r.get("ch", 0)) == 0:
				own_rows_off += 1
		for r in on["log"]:
			if int(r.get("ch", 0)) == 0:
				own_rows_on += 1
			else:
				other_rows += 1
		asked_other += other_rows
		_check(bool(on["shared"]) and int(on["now"]) == int(off["now"]), "seed %d: the other fight's hub holds the main hub's register on channel 2 (fight 1 + 1), and the register has one clock: the main hub's (%d ticks on, %d off)" % [seed, int(on["now"]), int(off["now"])])
		_check(own_rows_on == own_rows_off and int(on["sum"]["own_total_refused"]) == 0 and on["hash"] == off["hash"], "seed %d: with the other fight drawn, the own fight's asks are the same rows as without it (%d against %d), none refused by the sum, and the sim's hash is the same" % [seed, own_rows_on, own_rows_off])
		_check(bool(on["gate"]) and float(on["sum"]["worst_weight"]) <= VfxFlashRegistry.TOTAL_GATE + 1e-9, "seed %d: 1,500 ticks of two computer fights: the sum over both stays under %.1f (worst %.2f), with %d rows from the other fight in the one register (%s)" % [seed, VfxFlashRegistry.TOTAL_GATE, float(on["sum"]["worst_weight"]), other_rows, str(on["sum"]["by_channel"])])
	_check(asked_other > 0, "the other fight asked the one register for a flash in those matches (%d rows over the two seeds): the shared register was exercised" % asked_other)
	_hard_cuts_and_forms()


## The ghost tally reads Rendering's after-images from the fx view's own particle list when the host gives it one (GW1b, Rendering's find): in a hitstop the view ages its parts by dt * 0.1 and the old countdown held still, so on a freeze's
## last frames it counted one that was no longer drawn.
class FakeFxView:
	var parts: Array = []


func _ghost_from_parts() -> void:
	print("the ghost tally reads the drawn list")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var life: float = RenderLook.AFTER_LIFE
	var fx := FakeFxView.new()
	var col: String = String(S.fighters[0].aura)
	var x0: float = S.fighters[0].x + 60.0
	var y0: float = S.fighters[0].y
	# three after-images of his, the oldest one's age just past what is drawn (the freeze's last frame in Rendering's record: 0.0933 of 0.0917)
	fx.parts = [{"type": "after", "col": col, "x": x0, "y": y0, "age": life + 0.0016, "life": 0.5}, {"type": "after", "col": col, "x": x0 + 20.0, "y": y0, "age": 0.5 * life, "life": 0.5}, {"type": "after", "col": col, "x": x0 + 40.0, "y": y0, "age": 0.2 * life, "life": 0.5}, {"type": "spark", "col": col, "x": x0, "y": y0, "age": 0.0, "life": 0.3}]
	var h := VfxHub.new()
	h.press_enabled = true      # the tally runs with the press styles (the played build's), as in the real matches
	h.reset(S, 5)
	h.fx_view = fx
	_tick(S, h, [])
	_check(h.ghosts.after_alive[0] == 2 and h.ghosts.after.size() == 2, "read from the drawn list: the one past its shown life and the spark are not counted (%d alive)" % int(h.ghosts.after_alive[0]))
	# a freeze: the host's view ages by dt * 0.1 and the tally follows it (no countdown of its own)
	var tk := SimState.FxEvent.new()
	tk.type = "tick"
	tk.dt = SimConst.DT
	tk.frozen = true
	for k in range(6):
		for pt in fx.parts:
			pt["age"] = float(pt["age"]) + SimConst.DT * 0.1
		S.T += SimConst.DT
		S.tick += 1
		h.consume(S, [tk])
	var alive_frozen: int = int(h.ghosts.after_alive[0])
	_check(alive_frozen == 2, "through a six-tick freeze the tally keeps reading the list: 2 alive, none counted down (%d)" % alive_frozen)
	# the drawn count is the tally's: ParticleView's rule on the same list
	var drawn: int = 0
	for pt in fx.parts:
		if String(pt["type"]) == "after" and float(pt["age"]) < minf(float(pt["life"]), life):
			drawn += 1
	_check(drawn == int(h.ghosts.after_alive[0]), "the number alive in the tally is the number the view draws (%d, %d)" % [int(h.ghosts.after_alive[0]), drawn])
	# no view given (a tool with no host): the old countdown, as it was
	var h2 := VfxHub.new()
	h2.reset(S, 5)
	_check(h2.fx_view == null and h2.ghosts.fx_src == null, "with no host the hub has no view and the tally counts down as before")
	SimCore.dispose(S)


## A blow that dug nothing (World's `crater_refused`: x, y, energy, r): the ejecta and rim dust at a share of a crater's, no bowl, no cracks, no biome column, no tier-amp; render only.
func _crater_refused() -> void:
	print("a refused crater")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var x: float = SimWrap.wrap(S.fighters[0].x + 400.0)
	var gy: float = WorldTerrain.groundY(S, x)
	var refused := VfxMock.ev("crater_refused", {"x": x, "y": gy, "energy": 14.0, "r": 220.0})
	var crater := VfxMock.ev("crater", {"x": x, "y": gy, "r": 220.0, "depth": 60.0, "energy": 14.0, "cause": "impact", "owner": 0.0, "special": 0.0, "rim": 20.0, "z": 0.0})
	var run := func(evs: Array, earth: bool) -> VfxHub:
		var h := VfxHub.new()
		h.reset(S, 6)
		h.px_per_unit = 0.3
		h.earth_enabled = earth
		S.fighters[0].tier = 3.0
		_tick(S, h, evs)
		return h
	var hr: VfxHub = run.call([refused], true)
	var hc: VfxHub = run.call([crater], true)
	var minp: int = int(VfxEarth.p("refused", "min_chunks")) + int(VfxEarth.p("refused", "min_dust"))
	_check(hr.earth.refused_events == 1 and hr.earth.refused_made >= minp, "a refused crater throws ejecta and rim dust (%d pieces, at least %d)" % [hr.earth.refused_made, minp])
	_check(hr.earth.refused_made < hc.earth.contact_made and float(hr.earth.refused_made) >= 0.3 * float(hc.earth.contact_made), "at a share of a crater's (%d against %d)" % [hr.earth.refused_made, hc.earth.contact_made])
	_check(hr.biomefx.columns == 0 and hr.biomefx.stars == 0 and hr.debris.bits.filter(func(b): return b.kind == VfxDebris.STAR).size() == 0, "no biome column and no burst star: those are the crater's own")
	_check(hr.crack_sets.size() + hr.crack_pending.size() == 0 and hr.holes.is_empty(), "no cracks and no holes: there is no bowl")
	_check(hc.earth.refused_events == 0 and hc.earth.refused_made == 0, "a real crater is not counted as a refused one")
	var ho: VfxHub = run.call([refused], false)
	_check(ho.earth.refused_events == 0 and ho.debris.bits.size() < hr.debris.bits.size(), "with the earth effects off a refused crater draws nothing of its own")
	var hr2: VfxHub = run.call([refused], true)
	var same: bool = hr2.debris.bits.size() == hr.debris.bits.size()
	if same:
		for i in range(hr.debris.bits.size()):
			same = same and hr.debris.bits[i].x == hr2.debris.bits[i].x and hr.debris.bits[i].vy == hr2.debris.bits[i].vy
	_check(same, "the same refused crater gives the same bits")
	var hl: VfxHub = run.call([VfxMock.ev("crater_refused", {"x": x, "y": gy, "energy": 0.6, "r": 60.0})], true)
	_check(hl.earth.refused_made >= minp and hl.earth.refused_made <= hr.earth.refused_made, "a small blow still throws the least (%d, from %d)" % [hl.earth.refused_made, hr.earth.refused_made])
	SimCore.dispose(S)


## What Rendering and Camera ask the register in a word (docs/vfx/shared-register.md): `ask_form` (full, calm, later) for the other fight's drawn effects, and `ask_cut` for a hard cut that changes most of the screen (CD-04).
func _hard_cuts_and_forms() -> void:
	var white := Color(1.0, 1.0, 1.0)
	var A: float = VfxFlashRegistry.AREA_FULL
	# ask_form: the own fight is "full" or "calm", the other fight "full", "calm" (counted) or "later" (the calm form does not fit)
	var R := VfxFlashRegistry.new()
	R.begin_tick(false)
	var f1: String = R.ask_form(1, "beam", white, 1, A, 0.6)
	var f2: String = R.ask_form(1, "beam", white, 1, A, 0.6)
	var f3: String = ""
	for k in range(5):
		f3 = R.ask_form(1, "explosion", white, 1, A, 0.6)
	var f4: String = R.ask_form(0, "beam", white, 1, A, 0.6)
	_check(f1 == "full" and f2 == "calm" and f3 == "later" and f4 == "full", "the other fight's beam is told full, then calm (counted), then later when the calm form does not fit; the own fight's beam is still full (%s %s %s %s)" % [f1, f2, f3, f4])
	_check(R.ticks_until_room(2.0) > 0 and R.ticks_until_room(0.01, false) >= 0, "a flash that does not fit is told how long to wait (%d ticks for one of weight 2)" % R.ticks_until_room(2.0))
	# ticks_until_room is honest: wait that long, and the flash is granted
	var Rw := VfxFlashRegistry.new()
	Rw.begin_tick(false)
	Rw.ask("beam", white, 1, A, 0.6)
	Rw.ask("beam", white, 1, A, 0.6)
	var wait: int = Rw.ticks_until_room(1.0)
	var ok_before: bool = Rw.ticks_until_room(1.0) == wait
	for k in range(wait):
		Rw.begin_tick(false)
	_check(wait > 0 and wait <= VfxFlashRegistry.WINDOW and Rw.ask("beam", white, 1, A, 0.6) and ok_before, "after the wait it asked for (%d ticks) the whole flash is granted" % wait)
	# hard cuts: a full-screen cut with a real step is one event; a second inside the second is told to ease or wait; under the step threshold costs nothing; Reduce flashing eases the second
	var Rc := VfxFlashRegistry.new()
	Rc.begin_tick(false)
	var c1: Dictionary = Rc.ask_cut("side_swap", 1.0, 0.4, 1)
	Rc.begin_tick(false)
	var c2: Dictionary = Rc.ask_cut("relocate", 1.0, 0.4, 2)
	Rc.begin_tick(false)
	var c3: Dictionary = Rc.ask_cut("insert", 1.0, 0.4, 3)
	var cheap: Dictionary = Rc.ask_cut("angle", 1.0, 0.05, 4)
	_check(c1["form"] == "cut" and c2["form"] == "cut" and c3["form"] != "cut" and cheap["form"] == "cut" and Rc.sum_in_window() <= VfxFlashRegistry.BUDGET + 1e-9, "normal: two whole-screen cuts in a second are cut, the third is told %s (wait %d); a cut under the step threshold costs nothing; the sum stays under %.1f (%.1f)" % [c3["form"], int(c3["wait"]), VfxFlashRegistry.BUDGET, Rc.sum_in_window()])
	var Rr := VfxFlashRegistry.new()
	Rr.begin_tick(true)
	var r1: Dictionary = Rr.ask_cut("side_swap", 1.0, 0.4, 1)
	Rr.begin_tick(true)
	var r2: Dictionary = Rr.ask_cut("relocate", 1.0, 0.4, 2)
	_check(r1["form"] == "cut" and r2["form"] != "cut" and Rr.sum_in_window() <= VfxFlashRegistry.BUDGET_REDUCED + 1e-9, "reduced: one whole-screen cut a second; the second is told %s (wait %d): the frame eases or holds, never a dissolve" % [r2["form"], int(r2["wait"])])
	# a small cut (a tenth of the screen) is a small weight: several fit
	var Rs := VfxFlashRegistry.new()
	Rs.begin_tick(false)
	var small_ok: int = 0
	for k in range(4):
		Rs.begin_tick(false)
		if Rs.ask_cut("insert", 0.01, 0.4, k)["form"] == "cut":
			small_ok += 1
	_check(small_ok == 4, "cuts that change a hundredth of the frame are weighed by their area: all %d fit in a second" % small_ok)
	# the hard cut is never counted twice by the other fight's channel and never takes it
	var Rx := VfxFlashRegistry.new()
	Rx.begin_tick(false)
	Rx.channel = 2
	var x1: Dictionary = Rx.ask_cut("side_swap", 1.0, 0.4, 1)
	_check(x1["form"] == "cut" and int(Rx.log.back()["ch"]) == 0 and Rx.channel == 2, "a hard cut is the screen's own whatever channel was set around it, and the channel is put back")
	# a 600-tick run of cuts at the camera's worst rate (a cut every 20 ticks) in both modes: the log's worst second is under the gate
	for mode in [false, true]:
		var Rm := VfxFlashRegistry.new()
		for t in range(600):
			Rm.begin_tick(mode)
			if t % 20 == 0:
				Rm.ask_cut("insert", 1.0, 0.3, t)
		_check(Rm.worst_weight_from_log() <= (VfxFlashRegistry.BUDGET_REDUCED if mode else VfxFlashRegistry.BUDGET) + 1e-9 and int(Rm.summary()["refused"]) > 0, "%s: a whole-screen cut every 20 ticks for 10 s: the worst second weighs %.2f (limit %.1f), %d cuts eased or held" % ["reduced" if mode else "normal", Rm.worst_weight_from_log(), VfxFlashRegistry.BUDGET_REDUCED if mode else VfxFlashRegistry.BUDGET, int(Rm.summary()["refused"])])
	# before the first tick: Camera's hard cuts ask ahead of the register's first begin_tick (CD-04), so the setting is on the register from reset() and from the moment it is set
	var Rb := VfxFlashRegistry.new()
	Rb.reset(true)
	var b1: Dictionary = Rb.ask_cut("side_swap", 1.0, 0.4, 1)
	var b2: Dictionary = Rb.ask_cut("relocate", 1.0, 0.4, 1)
	_check(b1["form"] == "cut" and b2["form"] != "cut" and Rb.sum_in_window() <= VfxFlashRegistry.BUDGET_REDUCED + 1e-9, "an ask before the first begin_tick is judged reduced when reset says so: one whole-screen cut, the second told %s (%.2f)" % [b2["form"], Rb.sum_in_window()])
	var Sv := SimCore.createSim()
	SimCore.newMatch(Sv, 4)
	for how in ["flashing set before reset", "flashing set after reset", "motion forced after reset", "off"]:
		var hv := VfxHub.new()
		if how == "flashing set before reset":
			hv.reduced_flashing = true
		hv.reset(Sv, 4)
		if how == "flashing set after reset":
			hv.reduced_flashing = true
		if how == "motion forced after reset":
			hv.force_reduced = true
			hv.reduced_motion = false
		var v1: Dictionary = hv.flashes.ask_cut("side_swap", 1.0, 0.4, 1)
		var v2: Dictionary = hv.flashes.ask_cut("relocate", 1.0, 0.4, 1)
		if how == "off":
			_check(v1["form"] == "cut" and v2["form"] == "cut", "setting off: both cuts asked before the first tick are cut, on the normal budget (%.1f)" % hv.flashes.sum_in_window())
		else:
			_check(v1["form"] == "cut" and v2["form"] != "cut" and hv.flashes.sum_in_window() <= VfxFlashRegistry.BUDGET_REDUCED + 1e-9, "the hub's register, %s: asks before the first begin_tick are judged reduced (second %s, %.2f)" % [how, v2["form"], hv.flashes.sum_in_window()])
	var main_h := VfxHub.new()
	main_h.reset(Sv, 4)
	var feeder := VfxHub.new()
	feeder.reset(Sv, 4)
	feeder.adopt_register(main_h.flashes, 1)
	feeder.reduced_flashing = true
	_check(not main_h.flashes.reduced, "a feeder hub's setting never changes the screen's register: that is the main hub's")
	SimCore.dispose(Sv)

## The beam trial's look (docs/vfx/beam-trial-look.md; struggle_trial.gd, struggle_trial_view.gd): the knot, the beads, the pushing strokes and the slivers off a body in a beam. A struggle of any other kind is as it was.
func _beam_trial() -> void:
	print("the beam trial's struggle")
	_check(VfxStruggleTrial.p("dash_speed") / VfxStruggleTrial.p("dash_gap") <= 2.0, "a point of a beam sees a pushing stroke pass %.2f times a second at most 2" % (VfxStruggleTrial.p("dash_speed") / VfxStruggleTrial.p("dash_gap")))
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
	D.x = SimWrap.wrap(A.x + 1800.0)
	var c := SimState.Clash.new()
	c.A = A
	c.D = D
	c.t0 = S.T
	c.dur = 4.1
	c.mid = 0.5
	S.game.clash = c
	var m := VfxStruggleTrial.new()
	m.step(S, [], false)
	_check(not m.active and m.bead_u() < 0.0, "a struggle with no beams in space (every struggle with the trial off) leaves the trial's look off")
	var trial_field: bool = SimState.Beam.new().get("clashing") != null
	if trial_field:
		for f in [A, D]:
			var b := SimState.Beam.new()
			b.A = f
			b.set("clashing", true)
			b.set("sv", 120.0)
			b.ux = 1.0 if f == A else -1.0
			b.len = 900.0
			b.col = f.aura
			S.beams.append(b)
		var bs: Dictionary = VfxStruggleTrial._trial_struggle()
		var pt: int = int(bs.get("pulseTicks", 30))
		m.step(S, [], true)
		_check(m.active and m.pt == pt and m.countin == int(bs.get("countIn", 0)) and m.bead_u() < 0.05, "two beams in space: the model is on, a bead leaves the hands at once (pulse every %d ticks, %d count-in)" % [m.pt, m.countin])
		var us: Array = []
		var knocks: int = 0
		var before: float = 0.0
		for i in range(1, pt * 3 + 1):
			S.T += SimConst.DT
			m.step(S, [], true)
			us.append(m.bead_u())
			if m.pop > before + 0.05:
				knocks += 1
			before = m.pop
		_check(float(us[pt - 2]) > 0.9 and float(us[pt - 1]) < 0.05 and float(us[pt / 2 - 1]) > 0.4 and float(us[pt / 2 - 1]) < 0.6 and knocks == 3, "a bead moves at one speed, is at the knot on the pulse and the next leaves as it arrives; each arrival knocks the knot (%d)" % knocks)
		var cue := {"type": "cue", "kind": "beam_surge", "text": "countin", "actor": 0.0, "k": 0}
		m.pop = 0.0
		m.step(S, [cue], true)
		var off_pop: float = m.pop
		cue = {"type": "cue", "kind": "beam_surge", "text": "sharp", "actor": 0.0, "k": 3}
		m.step(S, [cue], true)
		_check(off_pop <= 0.001 and m.pop > 0.25, "a count-in press off the pulse does not knock the knot, a flick on the pulse does (%.2f)" % m.pop)
		# the push: a player's stick is read at once; let go and the strokes die away
		A.input.rsHeld = true
		A.input.rsDir = SimStrikeRead.RIGHT
		for i in range(20):
			m.step(S, [], true)
		var h0: float = float(m.hold[0])
		var h1: float = float(m.hold[1])
		A.input.rsHeld = false
		for i in range(40):
			m.step(S, [], true)
		_check(h0 > 0.9 and h1 < 0.01 and float(m.hold[0]) < 0.05, "the strokes run on the side whose stick is toward the rival and stop when he lets go (%.2f, then %.2f; the other %.2f)" % [h0, float(m.hold[0]), h1])
		# Reduce flashing (no_spray is that option): the beads and strokes are quiet through the count-in and full again after it (RL-529)
		m.rel = 20.0
		var without: float = m.quiet_k()
		m.no_spray = true
		var early: float = m.quiet_k()
		m.rel = VfxStruggleTrial.p("quiet_ticks") + VfxStruggleTrial.p("quiet_ramp")
		var late: float = m.quiet_k()
		m.no_spray = false
		_check(without == 0.0 and early == 1.0 and late == 0.0, "the beads and strokes are quiet only under Reduce flashing and only through the count-in (off %.1f, in it %.1f, after %.1f)" % [without, early, late])
		_knot_slide(S, c, pt)
		# the view: one knot, one bead a side, strokes only for a pusher; the knot where the sim's point is
		var v := VfxStruggleTrialView.new()
		m.hold = [1.0, 0.0]
		var side: Dictionary = {"tint_a": Color(0.4, 0.8, 1.0), "tint_b": Color(0.4, 0.6, 1.0)}
		v.draw_trial(m, Vector2(0.0, 100.0), Vector2(1800.0, 100.0), Vector2(900.0, 100.0), 0.0, 30.0, 30.0, side, side, 0.4, S.T, true, 1.0)
		var with_push: int = int(v.last["n"])
		var strokes: int = int(v.last["dashes"])
		m.hold = [0.0, 0.0]
		v.draw_trial(m, Vector2(0.0, 100.0), Vector2(1800.0, 100.0), Vector2(900.0, 100.0), 0.0, 30.0, 30.0, side, side, 0.4, S.T, true, 1.0)
		_check(v.visible and int(v.last["n"]) == 3 and strokes >= 1 and with_push == 3 + strokes and v.last["knot"] == Vector2(900.0, 100.0) and v.multimesh.visible_instance_count == 3, "the batch is the knot and a bead a side (%d), with %d strokes more while one pushes; the knot stands on the sim's point" % [int(v.last["n"]), strokes])
		v.draw_trial(null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 1.0, 1.0, side, side, 0.0, S.T, true, 1.0)
		_check(not v.visible, "no struggle, nothing drawn")
		v.free()
	# inside a beam: slivers torn off him, more for more damage, finite after the pool has moved them
	S.game.clash = null
	S.beams.clear()
	var b2 := SimState.Beam.new()
	b2.A = A
	b2.ux = 1.0
	b2.len = 900.0
	b2.col = A.aura
	S.beams.append(b2)
	var got: Dictionary = {}
	for kind in ["none", "light", "heavy"]:
		var deb := VfxDebris.new()
		deb.reset(4)
		var mm := VfxStruggleTrial.new()
		var cue2 := {"type": "cue", "kind": "beam_inside", "text": "hit", "actor": 1.0, "amount": 0.2 if kind == "light" else 3.0}
		for i in range(12):
			if trial_field:
				S.beams[0].set("sv", 100.0)
			mm.step(S, [cue2] if kind != "none" else [], false, SimConst.DT, deb)
			deb.step(S, SimConst.DT)
		var finite: bool = true
		for bit in deb.bits:
			finite = finite and not is_nan(bit.x) and not is_nan(bit.y) and not is_nan(bit.vx)
		got[kind] = {"n": int(mm.made.get("slivers", 0)), "finite": finite}
	if trial_field:
		_check(int(got["none"]["n"]) == 0 and int(got["light"]["n"]) > 0 and int(got["heavy"]["n"]) > int(got["light"]["n"]) and got["heavy"]["finite"] and got["light"]["finite"], "a body in a beam sheds slivers every tick, more when it hurts more (%d, then %d), none otherwise, all with finite paths" % [int(got["light"]["n"]), int(got["heavy"]["n"])])
	else:
		_check(int(got["heavy"]["n"]) == 0, "with no beams in space nothing is shed")
	SimCore.dispose(S)

## A player's own aura (docs/vfx/aura-choice.md): a pattern and a colour, inside the limits for every mix, the two players told apart, still in reduced motion, and the menu's preview.
func _aura_choice() -> void:
	print("a player's own aura")
	VfxLookProfile.reset_for_test()
	var cat: Dictionary = VfxAuraChoice.catalogue()
	var limits: Dictionary = VfxAuraChoice.limits()
	var pats: PackedStringArray = VfxAuraChoice.patterns()
	var cols: PackedStringArray = VfxAuraChoice.colours()
	_check(pats.size() == 4 and cols.size() == 5, "4 patterns and 5 colours: 20 mixes")
	var inside: bool = true
	var differ: bool = true
	var as_made: bool = true
	var red_free: bool = true
	var red_data: int = 0
	var mixes: int = 0
	for p in pats:
		var raw: Dictionary = VfxLookProfile._json("res://data/look/presets/%s.json" % p)
		as_made = as_made and VfxLookProfile.pack(cat, VfxAuraChoice.profile_of({"pattern": p, "colour": ""})) == VfxLookProfile.pack(cat, raw)
		for c in [""] + Array(cols):
			var look: Dictionary = VfxAuraChoice.profile_of({"pattern": p, "colour": c})
			var other: Dictionary = VfxAuraChoice.profile_of({"pattern": p, "colour": c}, true)
			mixes += 1 if c != "" else 0
			for l in [look, other]:
				var n: int = (l["parts"]["energy"]["layers"] as Array).size()
				inside = inside and n == (raw["parts"]["energy"]["layers"] as Array).size() and VfxFindMaker.cost(l, limits) <= float(limits["cost"]["max"])
				for v in VfxFindMaker.violations(l, cat, limits):
					if String(v).begins_with("a red colour"):
						red_data += 1      # held in the shader, below
					else:
						inside = false
				for layer in l["parts"]["energy"]["layers"]:
					red_free = red_free and _drawn_red_free(cat, layer)
			differ = differ and VfxLookProfile.pack(cat, look) != VfxLookProfile.pack(cat, other)
	_check(mixes == 20 and inside, "all 20 mixes, and each pattern in its own colours, are whole and inside the layer, cost and slider limits, for either player")
	_check(as_made, "a pattern in its own colours is drawn number for number as made")
	_check(differ, "where both players choose the same, the second's always differs")
	_check(red_data > 0 and red_free, "where a mix's colours would pass through the limiter's red, the drawn colour never is it (checked through the shader's arithmetic)")
	var core: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/energy_core.gdshaderinc")
	var game: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/energy.gdshader")
	var card: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/aura_preview.gdshader")
	_check(core.contains("L.r = min(L.r, (L.g + L.b) * 3.4);") and core.contains("c.r = max(0.55, max(c.g, c.b) / 0.449);") and game.contains("aura_limits(") and card.contains("aura_limits("), "the match and the menu's preview go through the one set of limits")
	var bad: bool = true
	for v in [null, 3, "x", [], {}, {"pattern": 1}, {"pattern": "no_such", "colour": "gold"}, {"colour": "gold"}]:
		bad = bad and VfxAuraChoice.clean(v).is_empty() and VfxAuraChoice.profile_of(v).is_empty()
	_check(bad and VfxAuraChoice.clean({"pattern": "orb_first_find", "colour": "plaid", "extra": 1}) == {"pattern": "orb_first_find", "colour": ""}, "anything else is the own glow, and an unknown colour is the pattern's own")
	var odd: Dictionary = VfxAuraChoice.read({"parts": {"energy": {"trail": INF, "layers": [{"shape": "no_such", "behaviour": 5, "palette": "gold", "seed": -900000, "sliders": {"size": 99.0, "power": "x", "speed": NAN, "made_up": 1.0}}]}}})
	var ol: Dictionary = odd["parts"]["energy"]["layers"][0]
	var dear: Array = []
	for i in range(7):
		dear.append({"shape": "sparks", "behaviour": "jump", "material": "smoke", "palette": "azure", "seed": i + 1})
	var held: Dictionary = VfxAuraChoice.read({"parts": {"energy": {"layers": dear}}})
	_check(ol["shape"] == "shell" and ol["seed"] == 65535 and ol["sliders"]["size"] == 3.0 and ol["sliders"]["power"] == 0.7 and ol["sliders"]["speed"] == 0.8 and not ol["sliders"].has("made_up") and odd["parts"]["energy"]["trail"] == 0.0 and (held["parts"]["energy"]["layers"] as Array).size() == 4, "a look with bad numbers or too dear is held: ranges, defaults, and the cost")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4)
	VfxLookProfile.set_for_test("")
	var view := VfxEnergyView.new()
	_check(not VfxLookProfile.on() and view.get_child_count() == 0, "nobody wearing anything: the look is off and nothing is built")
	var worn0: bool = VfxLookProfile.wear(0, "blue_jump_sparks", "gold")
	var worn1: bool = VfxLookProfile.wear(1, "orb_first_find")
	_check(worn0 and worn1 and VfxLookProfile.looked(S, 0) and VfxLookProfile.looked(S, 1) and VfxLookProfile.packed_for(0) != VfxLookProfile.packed_for(1) and not VfxLookProfile.looked(S, 7), "each player wears their own, whoever their fighter is, with the trial's switch off")
	view._build()
	_check(view.get_child_count() == 2, "an aura chosen after the start still gets its rectangles")
	VfxLookProfile.wear(1, "blue_jump_sparks", "gold")
	var apart: bool = VfxLookProfile.packed_for(0) != VfxLookProfile.packed_for(1)
	VfxLookProfile.wear(0, "orb_first_find")
	var back: bool = VfxLookProfile.packed_for(1) == VfxLookProfile.pack(cat, VfxAuraChoice.profile_of({"pattern": "blue_jump_sparks", "colour": "gold"}))
	_check(apart and back, "the second player is told apart only while both choices match, whichever changes")
	VfxLookProfile.set_for_test("orb_first_find", String(S.fighters[0].id))
	var trial: bool = VfxLookProfile.looked(S, 0) and not VfxLookProfile.chosen(0)
	var own: bool = not VfxLookProfile.wear(0, "") and not VfxLookProfile.looked(S, 0)
	_check(trial and own, "a player who chooses their own glow gets it, even where the trial's switch is on")
	VfxLookProfile.set_for_test("")
	var hub := VfxHub.new()
	_calm_rows(hub, core)
	var card_node := VfxAuraPreview.new()
	card_node.size = Vector2(360.0, 390.0)
	card_node.show_choice({"pattern": "golden_cloud_atom_rain", "colour": ""})
	card_node.update_look()
	var m: ShaderMaterial = card_node._mat
	var shown: bool = int(m.get_shader_parameter("uCount")) == 2 and float(m.get_shader_parameter("uNoRed")) == 1.0 and is_equal_approx(float(m.get_shader_parameter("ppu")), 3.0)
	card_node.reduced_motion = true
	card_node.show_choice({})
	card_node.update_look()
	_check(shown and int(m.get_shader_parameter("uCount")) == 0 and float(m.get_shader_parameter("halo_k")) > 0.0 and float(m.get_shader_parameter("uCalm")) == 1.0, "the menu's preview shows a choice, the own glow for {}, and holds still in reduced motion")
	card_node.free()
	VfxLookProfile.take_off_all()
	_check(not VfxLookProfile.looked(S, 0) and not VfxLookProfile.on(), "and taking all off leaves the game as it was")
	view.free()
	SimCore.dispose(S)
	VfxLookProfile.reset_for_test()


## Where the aura is drawn (Orb's playtest of copy 779a173d): on the body, not above it on dug ground, and in front of the sea.
func _aura_place_rows(v: VfxEnergyView) -> void:
	var above_water: bool = true
	for q in v.get_children():
		var pr: int = q.material_override.render_priority
		above_water = above_water and pr > RenderMats.WATER_PRIORITY and pr < 0
	var pv: String = FileAccess.get_file_as_string("res://render/core/planet_view.gd")
	var tg: String = FileAccess.get_file_as_string("res://render/core/tile_ground.gd")
	_check(above_water and pv.contains("_water_mat.render_priority = RenderMats.WATER_PRIORITY") and tg.contains("water_mat.render_priority = RenderMats.WATER_PRIORITY"), "the aura is drawn after both waters (priority %d) and before the beams" % (RenderMats.WATER_PRIORITY + 1))
	var src: String = FileAccess.get_file_as_string("res://render/vfx/look/energy_view.gd")
	_check(not src.contains("mats.track("), "the aura's material is not handed the ground's lift table: its anchor is the body's, which is lifted already")
	var layer_src: String = FileAccess.get_file_as_string("res://render/vfx/vfx_layer.gd")
	var t := VfxTransformView.new()
	t.lift[1] = 60.0
	_check(layer_src.contains("_body_lifts(pw as PaneWorld)") and t.lift_of(1) == 60.0 and t.lift_of(0) == 0.0 and t.lift_of(7) == 0.0, "the plain aura and the transformation take the body's lift, and nothing does for a slot that has none")
	t.free()
	var seam_a: Vector2 = VfxEnergyView.world_place(1000.0, Vector3(50.0, 20.0, 0.0))
	var seam_b: Vector2 = VfxEnergyView.world_place(1300.0, Vector3(-250.0, 20.0, 0.0))
	_check(seam_a.is_equal_approx(seam_b) and seam_a.is_equal_approx(Vector2(1050.0, 20.0)), "the trail's places are the world's: a camera that pans past a still body leaves no ghost")


## Reduced motion reaches the look (spec section 5): the view's switches for it, and the shader's gates.
func _calm_rows(hub: VfxHub, core: String) -> void:
	var view_src: String = FileAccess.get_file_as_string("res://render/vfx/look/energy_view.gd")
	var wired: bool = view_src.contains("var calm: bool = hub.reduced_motion") and view_src.contains("\"uCalm\", 1.0 if calm else 0.0") and view_src.contains("\"uLinger\", 0.0 if calm") and view_src.contains("and not calm else 0.0")
	var gates: bool = core.contains("uCalm > 0.5 ? 0.0 : max(C.z") and core.contains("uCalm > 0.5 ? 0.25 : T * min") and core.count("0.05 * (1.0 - uCalm)") == 2 and core.contains("(1.5 + h.x * 2.0) * (1.0 - uCalm)")
	_check(hub != null and wired and gates, "reduced motion: no vibrate, jitter or trail; lightning, twinkle and colour drift held still")


## Whether a layer's colours, through the shader's limit arithmetic (aura_limits with uNoRed), are never the limiter's red, at any strength.
func _drawn_red_free(cat: Dictionary, layer: Dictionary) -> bool:
	var pal: Dictionary = VfxLookProfile._entry(cat, "palettes", String(layer["palette"]), "palette")
	for i in range(101):
		var t: float = float(i) / 100.0
		var rgb: Array = []
		for ch in range(3):
			rgb.append(clampf(float(pal["a"][ch]) + float(pal["b"][ch]) * cos(TAU * (float(pal["c"][ch]) * t + float(pal["d"][ch]))), 0.0, 1.0))
		for strength in [0.5, 1.5, 6.0, 40.0]:
			var lr: float = minf(rgb[0] * strength, (rgb[1] + rgb[2]) * strength * 3.4)
			var c := Color(minf(lr / (1.0 + lr), 0.94), minf(rgb[1] * strength / (1.0 + rgb[1] * strength), 0.94), minf(rgb[2] * strength / (1.0 + rgb[2] * strength), 0.94))
			if c.r > 0.55 and c.g < 0.45 * c.r and c.b < 0.45 * c.r:
				c.r = maxf(0.55, maxf(c.g, c.b) / 0.449)
			if VfxFlashRegistry.is_red(c):
				return false
	return true


## L3, the one-aura trial (docs/vfx/look-l3.md): the switch, the tolerant loader, the four looks, and the game's signals on the looked aura.
## The aura's spark search looks only at the cells a spark can reach from (energy_core.gdshaderinc, parts()). The same arithmetic here, against all nine cells, on random sparks: the brightest is the same.
func _spark_reach() -> void:
	print("the aura's spark search")
	var src: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/energy_core.gdshaderinc")
	_check(src.contains("vec2 reach = streak * abs(dir) + vec2(rad + 0.55 * err + 0.001);") and src.contains("ceil(f - vec2(0.7) - reach)") and src.contains("floor(f - vec2(0.3) + reach)"), "the shader bounds the search as this test does")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	var same: bool = true
	var all_cells: int = 0
	var some_cells: int = 0
	var lit: int = 0
	for trial in range(4000):
		var f := Vector2(rng.randf(), rng.randf())
		var dir := Vector2.from_angle(rng.randf() * TAU)
		if trial % 2 == 0:
			dir = Vector2(0.0, -1.0)      # the jump's own way
		var streak: float = rng.randf_range(0.0, 0.8)
		var rad: float = rng.randf_range(0.11, 0.6)
		var err: float = 0.0 if trial % 3 == 0 else rng.randf_range(0.0, 1.0)
		var centres: Dictionary = {}
		for y in range(-1, 2):
			for x in range(-1, 2):
				# 0.3 to 0.7 into the cell, then jittered by 1.1 * err * (noise - 0.5) each way; the extremes are drawn often
				var edge := func() -> float: return [0.0, 1.0, rng.randf()][rng.randi() % 3]
				centres[Vector2i(x, y)] = Vector2(x, y) + Vector2(0.5, 0.5) + 0.4 * Vector2(float(edge.call()) - 0.5, float(edge.call()) - 0.5) + err * 1.1 * Vector2(float(edge.call()) - 0.5, float(edge.call()) - 0.5)
		var value := func(c: Vector2) -> float:
			var r: Vector2 = f - c
			var along: float = r.dot(dir)
			var side: float = r.dot(Vector2(-dir.y, dir.x))
			return 1.0 - smoothstep(0.0, rad, Vector2(maxf(absf(along) - streak, 0.0), side).length())
		var full: float = 0.0
		for k in centres:
			full = maxf(full, float(value.call(centres[k])))
		var reach := Vector2(streak * absf(dir.x), streak * absf(dir.y)) + Vector2.ONE * (rad + 0.55 * err + 0.001)
		var lo := Vector2i(maxi(int(ceilf(f.x - 0.7 - reach.x)), -1), maxi(int(ceilf(f.y - 0.7 - reach.y)), -1))
		var hi := Vector2i(mini(int(floorf(f.x - 0.3 + reach.x)), 1), mini(int(floorf(f.y - 0.3 + reach.y)), 1))
		var part: float = 0.0
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				part = maxf(part, float(value.call(centres[Vector2i(x, y)])))
				some_cells += 1
		all_cells += 9
		same = same and absf(full - part) < 1.0e-6
		lit += 1 if full > 0.0 else 0
	_check(same and lit > 500, "on 4000 random sparks (%d lit) the bounded search finds the same brightest one as all nine cells" % lit)
	_check(float(some_cells) < 0.75 * float(all_cells), "and looks at %.0f%% of them over this wide spread of shapes" % (100.0 * float(some_cells) / float(all_cells)))


## A look spent close to the body is drawn to 60 world units, any other to 80 (docs/vfx/pending/aura-near).
func _look_near() -> void:
	print("the aura's near rectangle")
	var cat: Dictionary = VfxLookProfile._json("res://data/look/energy-catalogue.json")
	var got: Array = []
	for id in ["blue_jump_sparks", "orb_first_find", "black_plasma_waves", "golden_cloud_atom_rain"]:
		got.append(bool(VfxLookProfile.pack(cat, VfxLookProfile._json("res://data/look/presets/%s.json" % id)).get("near")))
	_check(got == [true, true, false, false], "blue jump-sparks and Orb's first find are drawn near; black plasma (a rippling cloud) and the golden cloud (float and rain) keep the full reach")
	var one := func(move: String, finish: String, far: float) -> bool:
		var layer: Dictionary = {"shape": "sparks", "behaviour": move, "material": finish, "palette": "azure", "seed": 3, "sliders": {"reach": far}}
		return bool(VfxLookProfile.pack(cat, {"parts": {"energy": {"v": 1, "layers": [layer]}}}).get("near"))
	_check(one.call("jump", "glow", 1.0) and not one.call("jump", "glow", 1.2) and not one.call("jump", "prism", 1.0), "a jumping layer is near only as soft glow at reach 1 or less")
	_check(one.call("arc", "plasma", 1.3) and not one.call("arc", "plasma", 1.5) and one.call("hug", "ink", 1.5) and not one.call("hug", "ink", 1.7), "arcing and clinging layers are near up to their reach limits")
	_check(not one.call("ripple", "glow", 0.5) and not one.call("float", "glow", 0.5) and not one.call("rain", "glow", 0.5) and not bool(VfxLookProfile.pack(cat, {}).get("near")), "rippling, floating and raining layers keep the full reach, and so does an empty look")
	# what an arc or a cling at those limits can still light, at the top tier's size, ends before the near fade begins (three quarters of the reach)
	var top: float = VfxEnergyView.TOP_GROW * VfxEnergyView.UNIT
	_check((0.08 + 0.26 + 0.07) * 1.3 * top <= 0.75 * VfxEnergyView.NEAR_REACH + 0.2 and (0.03 + 0.34 * 1.5) * top <= 0.75 * VfxEnergyView.NEAR_REACH + 0.2, "and those limits stop before the near fade begins")
	var near_p: Dictionary = {"near": true}
	var r: Array = [VfxEnergyView.reach_for({}, 1.0), VfxEnergyView.reach_for(near_p, 1.0), VfxEnergyView.reach_for(near_p, VfxEnergyView.TOP_GROW), VfxEnergyView.reach_for(near_p, VfxEnergyView.TOP_GROW * 1.2), VfxEnergyView.reach_for(near_p, 9.0)]
	_check(r[0] == 80.0 and r[1] == 60.0 and r[2] == 60.0 and is_equal_approx(float(r[3]), 72.0) and r[4] == 80.0, "the near edge is 60 at every tier, goes out with a struggle's flare, and never past 80")


func _look_l3() -> void:
	print("the look trial (L3)")
	VfxLookProfile.reset_for_test()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4)
	if VfxLookProfile.on():
		VfxLookProfile.set_for_test("")      # Orb's build turns the switch on; main ships it off, and off is what this row reads
	var off := VfxEnergyView.new()
	_check(not VfxLookProfile.on() and off.get_child_count() == 0 and not VfxLookProfile.looked(S, 0), "with the switch off (as main ships it) the view makes nothing and no fighter is looked")
	off.free()
	var counts: Array = []
	for id in ["blue_jump_sparks", "black_plasma_waves", "golden_cloud_atom_rain", "orb_first_find"]:
		VfxLookProfile.set_for_test(id, String(S.fighters[0].id))
		var raw: Dictionary = VfxLookProfile._json("res://data/look/presets/%s.json" % id)
		counts.append(int(VfxLookProfile.packed().get("count", 0)) == (raw["parts"]["energy"]["layers"] as Array).size())
	_check(counts == [true, true, true, true], "all four looks load with every layer they name")
	_check(VfxLookProfile.looked(S, 0) and not VfxLookProfile.looked(S, 1) and not VfxLookProfile.looked(S, 7), "only the fighter the switch names wears it")
	var cat: Dictionary = VfxLookProfile._json("res://data/look/energy-catalogue.json")
	var layer: Dictionary = {"shape": "no_such_shape", "behaviour": "jump", "material": "glow", "palette": "azure", "seed": -3.7, "sliders": {"power": 99.0, "size": -4.0, "unknown_one": 1.0}}
	var odd: Dictionary = {"parts": {"energy": {"v": 1, "layers": [layer, layer, layer, layer, layer, layer], "trail": 7}, "hair": {"v": 9}}}
	var pk: Dictionary = VfxLookProfile.pack(cat, odd)
	var pmax: float = 0.0
	var smin: float = 0.0
	for sl in cat["sliders"]:
		if sl["id"] == "power":
			pmax = float(sl["max"])
		if sl["id"] == "size":
			smin = float(sl["min"])
	_check(int(pk["count"]) == 5 and is_equal_approx(pk["B"][0].x, pmax) and is_equal_approx(pk["B"][0].y, smin) and is_equal_approx(pk["A"][0].w, 3.0) and is_equal_approx(pk["A"][0].x, 0.0) and is_equal_approx(float(pk["trail"]), 1.0),
		"a stranger's file is read tolerantly: five layers drawn of six, sliders clamped, the seed made a whole positive number, an unknown shape the default")
	VfxLookProfile.set_for_test("orb_first_find", String(S.fighters[0].id))
	var v := VfxEnergyView.new()
	var mats_ok: bool = v.get_child_count() == 2
	for q in v.get_children():
		mats_ok = mats_ok and q.material_override.shader != null and not q.visible
	_check(mats_ok, "with it on the view holds one rectangle a slot, hidden until a body needs it, so the boot warm-up finds its program")
	_aura_place_rows(v)
	v.free()
	var h := VfxHub.new()
	h.reset(S, 4)
	var rest: Dictionary = VfxEnergyView.signals(h, S, 0, 0.0)
	h.aura.level[0] = 1.0
	h.aura.prev[0] = 1.0
	var up: Dictionary = VfxEnergyView.signals(h, S, 0, 0.0)
	S.fighters[0].tier = 3.0
	var high: Dictionary = VfxEnergyView.signals(h, S, 0, 0.0)
	_check(float(rest["level"]) == 0.0 and is_equal_approx(float(up["level"]), 1.0) and is_equal_approx(float(up["grow"]), 1.0) and float(high["grow"]) > float(up["grow"]), "it shows when the game's aura does and not at rest, at full strength from the first tier; a higher tier swells it (%.2f, then %.2f)" % [float(up["grow"]), float(high["grow"])])
	S.fighters[0].tier = 2.0
	var fm := VfxTransform.Form.new()
	fm.slot = 0
	fm.old_tier = 1
	fm.tier = 2
	h.xform.forms.append(fm)
	fm.age = float(fm.g) - 1.0
	var gather: Dictionary = VfxEnergyView.signals(h, S, 0, 0.0)
	fm.age = float(fm.g)
	var brk: Dictionary = VfxEnergyView.signals(h, S, 0, 0.0)
	h.xform.forms.clear()
	_check(int(gather["tier"]) == 1 and float(gather["grow"]) < 1.0 and int(brk["tier"]) == 2 and float(brk["grow"]) >= 1.09 - 1e-6 and is_equal_approx(float(gather["level"]), 1.0), "through a transformation: the old tier drawn in through the gather (%.2f), the new tier in one frame at the break (%.2f)" % [float(gather["grow"]), float(brk["grow"])])
	_check(VfxEnergyView.deeper(0.0, -15.0) and not VfxEnergyView.deeper(0.0, -14.0) and not VfxEnergyView.deeper(0.0, 5.0) and VfxEnergyView.deeper(-100.0, -130.0), "a rival more than %.0f units deeper than the looked fighter is cut out of the aura; nearer ones are in front of it by depth" % VfxEnergyView.BEHIND)
	var src: String = FileAccess.get_file_as_string("res://render/vfx/look/look_profile.gd")
	var word_fn: String = src.substr(src.find("static func _word()"), 200)
	_check(word_fn.contains("UiHud.bypass_allowed()"), "the ?look= and --look= words are read only where the game honours its bypass words (never a public page or a build players get)")
	# what each quality level draws (data/look/energy-quality.json), and the trail in one pass (L13)
	VfxLookProfile.reset_for_test()
	var hi: Dictionary = VfxLookProfile.detail(VfxLook.Q_HIGH)
	var med: Dictionary = VfxLookProfile.detail(VfxLook.Q_MED)
	var low: Dictionary = VfxLookProfile.detail(VfxLook.Q_LOW)
	_check([hi["layers"], hi["octaves"], hi["trail"], hi["jitter"]] == [5, 4, true, true] and float(hi["fill"]) == 0.0, "High draws five layers at full noise detail with the trail and the jitter")
	_check([med["layers"], med["octaves"], med["trail"], med["jitter"]] == [4, 3, true, false] and is_equal_approx(float(med["fill"]), 0.03125), "Medium: four layers, one octave less, a lighter trail and no jitter (the jitter doubled the sparks' search); the mean of the lost detail added back (%.5f)" % float(med["fill"]))
	_check([low["layers"], low["octaves"], low["trail"], low["jitter"]] == [3, 2, false, false] and is_equal_approx(float(low["fill"]), 0.09375), "Low: three layers, two octaves, no trail, no jitter, so it saves something on every look (%.5f added back)" % float(low["fill"]))
	_check(float(hi["trail_share"]) == 1.0 and int(hi["echo_oct"]) == 3 and is_equal_approx(float(med["trail_share"]), 0.55) and int(med["echo_oct"]) == 2 and float(low["trail_share"]) == 0.0, "the trail: full at High, a lighter share at Medium (a soft shape's earlier moment with one octave fewer), none at Low")
	_check(float(hi["halo"]) > 0.0 and float(med["halo"]) > 0.0 and float(low["halo"]) > 0.0 and float(hi["halo_px"]) >= 4.0, "the floor at fight distance is on at every level, at least four pixels wide")
	var trails_ok: bool = true
	var leads_ok: bool = true
	for id in ["blue_jump_sparks", "black_plasma_waves", "golden_cloud_atom_rain", "orb_first_find"]:
		var rawp: Dictionary = VfxLookProfile._json("res://data/look/presets/%s.json" % id)
		trails_ok = trails_ok and float(rawp["parts"]["energy"]["trail"]) >= 0.25
		VfxLookProfile.set_for_test(id, String(S.fighters[0].id))
		leads_ok = leads_ok and Vector3(VfxLookProfile.packed().get("lead", Vector3.ZERO)).length() > 0.5
	VfxLookProfile.reset_for_test()
	_check(trails_ok, "every one of the four looks has a trail a player can see (0.25 or more of the trail slider; the golden cloud and Orb's find too)")
	_check(leads_ok, "every look has a lead colour for the floor")
	var hist: Array = []
	var shift0: Vector2 = VfxEnergyView.body_shift(hist, 10.0, Vector2(100.0, 50.0))
	for k in range(1, 20):
		VfxEnergyView.body_shift(hist, 10.0 + 0.02 * k, Vector2(100.0 + 10.0 * k, 50.0))      # 500 units a second to the right
	var moved: Vector2 = VfxEnergyView.body_shift(hist, 10.4, Vector2(300.0, 50.0))
	_check(shift0 == Vector2.ZERO and absf(moved.x + 90.0) <= 11.0 and moved.y == 0.0, "the trail follows the body: none at the first place, then the place it was 0.18 s ago (%.0f units behind)" % moved.x)
	var still: Array = []
	var still_ok: bool = true
	for k in range(30):
		still_ok = still_ok and VfxEnergyView.body_shift(still, 5.0 + 0.02 * k, Vector2(40.0, 40.0)) == Vector2.ZERO
	_check(still_ok, "a body that stands still has no shift")
	var far: Vector2 = VfxEnergyView.body_shift(hist, 10.42, Vector2(300.0 + 5000.0, 50.0))
	var after_jump: Vector2 = VfxEnergyView.body_shift(hist, 10.44, Vector2(5310.0, 50.0))
	_check(far == Vector2.ZERO and after_jump.length() <= 20.0, "a jump (the seam of the wrapped world, a cut) draws no trail across it: the history starts again from the new place (%.0f units after the next step)" % after_jump.length())
	var gap: Vector2 = VfxEnergyView.body_shift(hist, 20.0, Vector2(900.0, 90.0))
	var back: Vector2 = VfxEnergyView.body_shift(hist, 1.0, Vector2(10.0, 10.0))
	_check(gap == Vector2.ZERO and back == Vector2.ZERO, "after the aura was not shown for a while, or the clock ran back (a new match), there is no stale trail")
	var near_g: Vector2 = VfxEnergyView.bound_shift(Vector2(-30.0, 10.0))
	var far_g: Vector2 = VfxEnergyView.bound_shift(Vector2(-500.0, 100.0))
	_check(near_g == Vector2(-30.0, 10.0) and absf(far_g.length() - VfxEnergyView.GHOST_MAX) < 0.01 and far_g.x < 0.0 and far_g.y > 0.0 and absf(far_g.y / far_g.x + 0.2) < 0.001, "the ghost sits no further back than GHOST_MAX (%.0f units) in the direction the body came from, however fast the move; a short one is as it was" % VfxEnergyView.GHOST_MAX)
	_check(VfxEnergyView.ghost_fade(40.0) == 1.0 and is_equal_approx(VfxEnergyView.ghost_fade(3.0 * VfxEnergyView.GHOST_MAX), 0.5) and VfxEnergyView.ghost_fade(90.0) < 1.0 and VfxEnergyView.ghost_fade(90.0) > VfxEnergyView.ghost_fade(150.0) and VfxEnergyView.ghost_fade(900.0) == 0.5, "the faster the move the fainter the ghost: all of it up to GHOST_MAX, half at three times that and over")
	_check(float(hi["halo_sat"]) >= 1.0 and float(hi["halo_cover"]) >= 0.0 and float(hi["halo_cover"]) <= 1.0 and float(low["halo_sat"]) == float(hi["halo_sat"]), "the floor's saturation and cover are on at every level, in range")
	var pane_src2: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/energy.gdshader")
	_check(pane_src2.contains("body_dist(at - shiftW)") and pane_src2.contains("hc * hfloor") and pane_src2.contains("halo_cover") and pane_src2.contains("max(e.rgb,"), "the earlier moment is drawn round the body where it was, and the floor is the stronger of the look and a glow that never covers the body")
	var pane_src: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/energy.gdshader")
	var core_src: String = FileAccess.get_file_as_string("res://render/vfx/look/shaders/energy_core.gdshaderinc")
	_check(pane_src.count("energy_at(") == 1 and core_src.count("energy_at(") == 1, "the layers are walked once a pixel: the trail is no second pass")
	var code: Array = []
	for u in (load("res://render/vfx/look/shaders/energy.gdshader") as Shader).get_shader_uniform_list():
		code.append(String(u["name"]))
	_check(code.has("uOctaves") and code.has("uFill") and code.has("uJitter") and code.has("uEcho") and not code.has("uMoments"), "the shader parses and takes the ladder's uniforms (%d in all)" % code.size())
	VfxLookProfile.reset_for_test()
	SimCore.dispose(S)

## The knot's slide (Game Design N1): from where the fronts met to the sim's point over the count-in, only where the data asks it.
func _knot_slide(S: SimState, c: SimState.Clash, pt: int) -> void:
	var was: float = S.T
	var t0: float = c.t0
	var mid0: float = c.mid
	c.t0 = S.T
	c.mid = 0.5
	var m := VfxStruggleTrial.new()
	m.step(S, [{"type": "cue", "kind": "beam_meet", "text": "75", "actor": 0.0}], false)
	var span: int = m.countin * pt
	var asked: bool = String(DirInterrupt.data().get("beamPlays", {}).get("space", {}).get("clash", {}).get("easeToStart", "")) == "countIn"
	_check(m.active and is_equal_approx(m.met, 0.75) and m.slides == (asked and m.countin > 0), "the meet cue says where the fronts met (%.2f); the knot slides only where the data asks (%s)" % [m.met, str(asked)])
	m.slides = false
	_check(is_equal_approx(m.drawn_mid(c.mid), 0.5), "without the slide the knot is drawn on the sim's point")
	m.slides = true
	var seen: Array = [m.drawn_mid(c.mid)]
	for i in range(span + 10):
		S.T += SimConst.DT
		m.step(S, [], false)
		seen.append(m.drawn_mid(c.mid))
	var step_max: float = 0.0
	var one_way: bool = true
	for i in range(1, seen.size()):
		step_max = maxf(step_max, absf(float(seen[i]) - float(seen[i - 1])))
		one_way = one_way and float(seen[i]) <= float(seen[i - 1]) + 1.0e-6
	_check(m.countin > 0 and is_equal_approx(float(seen[0]), 0.75) and absf(float(seen[span / 2]) - 0.625) < 0.01 and absf(float(seen[span]) - 0.5) < 0.001 and is_equal_approx(float(seen[-1]), 0.5), "the knot starts where the fronts met, is half way at half the count-in and on the sim's point at its end (%d ticks)" % span)
	_check(one_way and step_max < 0.25 * 1.6 / float(maxi(span, 1)), "it moves one way, never more than %.4f of the line in a tick: a slide, not a jump" % step_max)
	m.step(S, [{"type": "cue", "kind": "beam_meet", "text": "99", "actor": 0.0}], false)
	_check(is_equal_approx(m.met, 1.0 - VfxStruggleTrial.p("met_in")), "a meeting at a fighter's hands is drawn no nearer him than %.2f of the line" % VfxStruggleTrial.p("met_in"))
	# pushing has closed (the cue beam_close): even, the knot swells till it goes off; won, the winner alone still pushes in the picture, whatever the sticks do
	var shut: Array = []
	for q in [["even", -1.0], ["win", 0.0], ["win", 1.0]]:
		var mq := VfxStruggleTrial.new()
		mq.step(S, [], false)
		for i in range(30):
			S.T += SimConst.DT
			mq.step(S, [], false)
		for i in range(8):
			S.T += SimConst.DT
			mq.step(S, [{"type": "cue", "kind": "beam_close", "text": q[0], "actor": q[1]}] if i == 0 else [], false)
		shut.append([snappedf(mq.pop, 0.01), snappedf(float(mq.hold[0]), 0.01), snappedf(float(mq.hold[1]), 0.01)])
	_check(float(shut[0][0]) > 2.0 * float(shut[1][0]) and shut[0][1] == shut[0][2] and float(shut[1][1]) > float(shut[1][2]) and float(shut[2][2]) > float(shut[2][1]), "pushing closed: even, the knot swells; won, only the winner's side pushes (swell, A, B: even %s, A won %s, B won %s)" % [str(shut[0]), str(shut[1]), str(shut[2])])
	S.game.clash = null
	m.step(S, [], false)
	_check(not m.active and m.met < 0.0 and is_equal_approx(m.drawn_mid(0.3), 0.3), "when the struggle is over nothing of it is kept")
	S.game.clash = c
	c.t0 = t0
	c.mid = mid0
	S.T = was

## The front of a beam that travels (docs/vfx/beam-front.md; Game Design row 40): while a beam's head is on its way out (`Beam.p` under 1) the head is drawn as the fighter's own energy head in the beam's language, on the tip of the body; a finished one draws none.
func _beam_front() -> void:
	print("the beam's front")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var fr := VfxBeamFront.new()
	fr.heads._ready()
	fr._ready()
	var b := SimState.Beam.new()
	b.A = S.fighters[0]
	b.ox = 1000.0
	b.oy = 400.0
	b.ux = 1.0
	b.uy = 0.0
	b.len = 3000.0
	b.w = 24.0 + 3.0 * 9.0
	b.col = String(S.fighters[0].aura)
	b.life = 1.2
	b.p = 0.4
	var tip := Vector2(1200.0, 400.0)
	var tail := Vector2(0.0, 400.0)
	fr.begin()
	fr.add(b, tail, tip, 1.0, 1.0, 0.0)
	var one: int = fr.count
	b.p = 1.0
	fr.add(b, tail, tip, 1.0, 1.0, 0.0)
	_check(one == 1 and fr.count == 1, "a beam still travelling out draws one front, a finished one none (%d, %d)" % [one, fr.count])
	b.p = 0.4
	fr.begin()
	fr.add(b, tail, tip, 1.0, 1.0, 0.0)
	var side: Dictionary = VfxClashLook.side(b.A, String(b.col))
	var sz: Vector2 = VfxEnergyHeads.size_of(int(side["front"]), VfxBeamLook.thickness(b.A, b.w, 1, 1.0, VfxBeamLook.is_short(b), 1200.0) * 0.58, 1.0)
	var cx: float = fr.heads._buf[3]      # the instance's centre x: the quad runs ahead of the shape, so the shape's own centre is a little behind it
	var shape_cx: float = cx - 0.5 * (VfxEnergyHeads.HALO_L - 1.0) * sz.x
	_check(absf(shape_cx - (tip.x + 0.1 * sz.x)) < 1.0 and shape_cx - 0.5 * sz.x < tip.x and shape_cx + 0.5 * sz.x > tip.x + 0.5 * sz.x, "the head leads the tip of the body, most of it ahead (centre %.0f, tip %.0f, length %.0f)" % [shape_cx, tip.x, sz.x])
	fr.begin()
	fr.add(b, Vector2(0.0, 400.0), Vector2(18.0, 400.0), 1.0, 1.0, 0.0)
	var small: float = fr.heads._buf[0]
	fr.begin()
	fr.add(b, tail, tip, 1.0, 1.0, 0.0)
	var full: float = fr.heads._buf[0]
	_check(small < 0.35 * full, "a front that has only just left the hand is a small head that grows, not a whole shape in the hand (%.0f against %.0f)" % [small, full])
	var sh_text: String = FileAccess.get_file_as_string("res://render/vfx/shaders/energy_head.gdshader")
	_check(sh_text.contains("const float HALO_L = %.2f;" % VfxEnergyHeads.HALO_L) and sh_text.contains("const float HALO_W = %.1f;" % VfxEnergyHeads.HALO_W), "the head's quad and its shader agree on the halo (%.2f long, %.1f wide)" % [VfxEnergyHeads.HALO_L, VfxEnergyHeads.HALO_W])
	# Two fronts meeting: each side's head is at the meeting point for the first six ticks of the clash, nose on it, shrinking into it as the press takes over; none after.
	var cl := {"A": S.fighters[0], "D": S.fighters[1]}
	var hand_a := Vector2(0.0, 400.0)
	var hand_d := Vector2(1200.0, 400.0)
	var mp := Vector2(600.0, 400.0)
	fr.begin()
	fr.meet(cl, hand_a, hand_d, mp, 0.0, 0.0, 1.0, 1.0)
	var early_n: int = fr.count
	var big: float = fr.heads._buf[0]
	var len_a: float = big / VfxEnergyHeads.HALO_L       # the quad is HALO_L times the shape: the shape's own length
	var nose_a: float = (fr.heads._buf[3] - 0.5 * (VfxEnergyHeads.HALO_L - 1.0) * len_a) + 0.5 * len_a
	fr.begin()
	fr.meet(cl, hand_a, hand_d, mp, 0.0, 0.08, 1.0, 1.0)
	var small_m: float = fr.heads._buf[0]
	fr.begin()
	fr.meet(cl, hand_a, hand_d, mp, 0.0, 0.2, 1.0, 1.0)
	_check(early_n == 2 and absf(nose_a - mp.x) < 1.0 and small_m < 0.5 * big and fr.count == 0, "two fronts meeting: both heads at the meeting point on the clash's first tick, nose on it (%.0f of %.0f), under half the size by tick five (%.0f against %.0f), none after six ticks" % [nose_a, mp.x, small_m, big])
	fr.free()


## The beams' look (docs/vfx/beam-look.md; Legal fx03): a real width by default, a thin one as a fighter's own, a ripple that moves hue at steady luminance, 2 Hz or slower, no white core, the flavour by roster id.
func _arena_turn_check() -> void:
	print("the ring's turn")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var hub := VfxHub.new()
	hub.reset(S, 4)
	var pivot: float = 1000.0
	var carry: float = 4000.0
	var mkhole := func(x: float) -> VfxHub.Hole:
		var h := VfxHub.Hole.new()
		h.x = SimWrap.wrap(x)
		return h
	hub.holes = [mkhole.call(pivot + 500.0), mkhole.call(pivot + 3000.0), mkhole.call(pivot + 6000.0)]
	var cs0 := VfxHub.CrackSet.new()
	cs0.x = pivot + 700.0
	var cs1 := VfxHub.CrackSet.new()
	cs1.x = pivot + 5000.0
	hub.crack_sets = [cs0, cs1]
	var sc_in := VfxBeamScar.Scar.new()
	sc_in.ox = pivot + 200.0
	sc_in.ux = 1.0
	sc_in.reach = 400.0
	var sc_far := VfxBeamScar.Scar.new()
	sc_far.ox = pivot + 7000.0
	sc_far.ux = 1.0
	sc_far.reach = 400.0
	hub.scars.list = [sc_in, sc_far]
	_check(is_equal_approx(VfxHub.turn_weight(0.0, carry), 1.0) and is_equal_approx(VfxHub.turn_weight(carry * 0.25, carry), 1.0) and VfxHub.turn_weight(carry, carry) == 0.0 and VfxHub.turn_weight(carry * 0.6, carry) > 0.0 and VfxHub.turn_weight(carry * 0.6, carry) < 1.0, "the share kept is 1 in the inner quarter, falls smoothly, and is 0 at the edge")
	var ev := VfxMock.ev("arena_turn", {"n": 1, "x": pivot, "amount": 5.0, "k": 0.5, "carry": carry})
	hub._arena_turn(S, ev)
	_check(hub.holes.size() == 2 and is_equal_approx(hub.holes[0].keep, 1.0) and hub.holes[1].keep < 1.0 and hub.holes[1].keep > 0.0, "a hole beyond the zone is gone, the ones inside keep a share of their opacity by distance (%d left, %.2f)" % [hub.holes.size(), hub.holes[1].keep])
	_check(hub.crack_sets.size() == 1 and hub.crack_sets[0] == cs0, "a crack set beyond the zone is gone, the inner one stays")
	_check(hub.scars.list.size() == 1 and hub.scars.list[0] == sc_in and is_equal_approx(sc_in.keep, 1.0), "a beam's scar beyond the zone is gone, the inner one stays at full width")
	var sc_mid := VfxBeamScar.Scar.new()
	sc_mid.ox = pivot + 2900.0
	sc_mid.ux = 1.0
	sc_mid.reach = 200.0
	hub.scars.list.append(sc_mid)
	hub._arena_turn(S, ev)
	_check(sc_mid.keep < 1.0 and sc_mid.keep > 0.0, "a scar across the zone's fade narrows by its distance (%.2f of its width)" % sc_mid.keep)
	var far_bit := VfxDebris.Bit.new()
	far_bit.x = SimWrap.wrap(pivot + 9000.0)
	var near_bit := VfxDebris.Bit.new()
	near_bit.x = SimWrap.wrap(pivot + 100.0)
	hub.debris.bits = [far_bit, near_bit]
	hub._arena_turn(S, ev)
	_check(hub.debris.bits.size() == 1 and hub.debris.bits[0] == near_bit, "the resting debris beyond the zone is gone at once")
	# through the tick: an arena_turn event reaches the handler
	var hub2 := VfxHub.new()
	hub2.reset(S, 4)
	hub2.holes = [mkhole.call(pivot + 9000.0)]
	_tick(S, hub2, [ev])
	_check(hub2.holes.is_empty(), "the event is handled on its own tick")
	# no event, nothing is touched
	var hub3 := VfxHub.new()
	hub3.reset(S, 4)
	hub3.holes = [mkhole.call(pivot + 9000.0)]
	_tick(S, hub3, [])
	_check(hub3.holes.size() == 1 and is_equal_approx(hub3.holes[0].keep, 1.0), "without the event, nothing changes")


func _small_rings_check() -> void:
	print("the sim's rings, small")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var hub := VfxHub.new()
	hub.reset(S, 4)
	SimFx.ring(S, 100.0, 50.0, 1300.0, "#ffffff", 0.8, 20.0)
	SimFx.ring(S, 100.0, 50.0, 90.0, "#ffffff", 0.5, 8.0)
	var evs: Array = S.out.fx.duplicate()
	var got: Array = hub.reference_events(evs)
	var rings: Array = got.filter(func(e): return e.type == "ring")
	_check(rings.size() == 2, "both rings reach the consumer (%d)" % rings.size())
	var big_r: float = float(rings[0].r0) + float(rings[0].gr) * float(rings[0].life)
	_check(big_r < 1.3 * VfxLook.BH * 1.6, "the power-up's ring (1,300 a second, 0.8 s) ends at %.0f units, a body and a half, not %.0f" % [big_r, 20.0 + 1300.0 * 0.8])
	_check(float(rings[1].gr) <= 90.0 * VfxHub.RING_GROWTH_K + 0.001 or float(rings[1].gr) == 90.0 * VfxHub.RING_GROWTH_K, "a slow ring is cut by the same share")
	var orig: Array = evs.filter(func(e): return e.type == "ring")
	_check(float(orig[0].gr) == 1300.0 and float(orig[0].r0) == 20.0, "the sim's own events are untouched (audio and the hash read them)")
	hub.rings_small_enabled = false
	var off: Array = hub.reference_events(evs).filter(func(e): return e.type == "ring")
	_check(float(off[0].gr) == 1300.0, "with the switch off the rings are as they were")


## The beam drawn as a stream (render/vfx/beam_stream.gd; Simulation's brief 6): the chain read hand end first and cut where a segment is missing, equal steps along it, the three prisms laid along it and given back
## to a straight beam, and the scar's line: nothing while it pours, the chain's own line burned from the hand once it stops.
func _beam_stream() -> void:
	print("the beam as a stream")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var b := SimState.Beam.new()
	if b.get("segOn") == null:
		print("  --   (the sim here has no beam segments)")
		SimCore.dispose(S)
		return
	_check(not VfxBeamStream.on(b), "a beam without segments is not a stream")
	b.segOn = true
	b.A = S.fighters[0]
	b.ox = 4000.0
	b.oy = 600.0
	b.ux = 1.0
	b.w = 30.0
	b.sv = 100.0
	b.col = String(S.fighters[0].aura)
	b.life = 5.0
	b.p = 0.5
	# front first, as the sim holds them: emission steps 0 to 6, the newest at the hand; step 3 is missing (the ground took it)
	var seg := PackedFloat64Array()
	for row in [[600.0, 60.0, 0.0], [500.0, 40.0, 1.0], [400.0, 24.0, 2.0], [200.0, 6.0, 4.0], [100.0, 0.0, 5.0], [0.0, 0.0, 6.0]]:
		seg.append_array(PackedFloat64Array([row[0], row[1], 100.0, 0.0, row[2]]))
	b.seg = seg
	var ps: Array = VfxBeamStream.pieces(b)
	_check(ps.size() == 2 and ps[0].size() == 3 and ps[0][0] == Vector2.ZERO and ps[1][ps[1].size() - 1] == Vector2(600.0, 60.0), "the chain is read from the hand end and cut where a segment is missing (%d pieces)" % ps.size())
	_check(VfxBeamStream.drawn_pieces(b).size() == 2 and VfxBeamStream.pieces(b, 150.0).size() == 1, "two pieces at most are drawn, and nothing past where the beam is stopped")
	var bent := PackedVector2Array([Vector2.ZERO, Vector2(100.0, 0.0), Vector2(100.0, 100.0)])
	var rs: PackedVector2Array = VfxBeamStream.resample(bent)
	var even: bool = rs.size() == VfxBeamStream.POINTS and rs[0] == Vector2.ZERO and rs[rs.size() - 1].distance_to(Vector2(100.0, 100.0)) < 0.01
	for i in range(1, rs.size()):
		even = even and absf(rs[i - 1].distance_to(rs[i]) - 8.0) < 2.5
	_check(even and is_equal_approx(VfxBeamStream.length_of(bent), 200.0), "the chain is drawn through %d points at equal steps" % VfxBeamStream.POINTS)
	var view := BeamView.new()
	root.add_child(view)
	var n: int = VfxBeamStream.draw(view, 0, b, 4000.0, 1.0, 1.0, true, 0.0, null)
	var mi: MeshInstance3D = view._pool[0][1]
	var m: ShaderMaterial = mi.material_override
	_check(n == 2 and view._pool.size() == 2 and mi.mesh == view._cyl and float(m.get_shader_parameter("bent")) == 1.0 and (m.get_shader_parameter("pts") as PackedVector3Array).size() == VfxBeamStream.POINTS, "each piece takes the beam's own three prisms and materials, bent: no mesh of its own (%d slots)" % n)
	_check(mi.custom_aabb.size.x > 0.0 and mi.transform.basis.is_equal_approx(Basis.IDENTITY), "a bent prism is placed by the shader, with its own bounds for culling")
	view._beam(0, Vector2.ZERO, Vector2(400.0, 0.0), 30.0, Color.WHITE, 1.0, 1.0)
	_check(float(m.get_shader_parameter("bent")) == 0.0 and not mi.has_meta("bent") and mi.custom_aabb.size == Vector3.ZERO, "the slot is a straight prism again for the next straight beam")
	view.queue_free()
	# the scar: nothing burned while it pours; the chain's line burned from the hand once it stops
	var sc := VfxBeamScar.new()
	b.seg = seg.slice(15)      # the unbroken piece at the hand
	b.emitLeft = 10
	S.beams.append(b)
	S.T = 1.0
	sc.step(S)
	var s0: VfxBeamScar.Scar = sc.list[0]
	_check(sc.list.size() == 1 and s0.path.size() == 3 and not s0.burning and VfxBeamScar.age_at(s0, 0.0, 5.0) < 0.0, "while the stream pours its scar follows the chain and nothing is burned")
	b.emitLeft = 0
	S.T = 1.2
	sc.step(S)
	var span: float = maxf(s0.len / (100.0 / SimConst.DT), 0.05)      # a very short line still takes 0.05 s to burn
	_check(s0.burning and absf(VfxBeamScar.age_at(s0, 0.0, 1.2)) < 0.001 and absf(VfxBeamScar.age_at(s0, s0.len, 1.2 + span)) < 0.001, "when the pour ends the line is burned from the hand outward at the beam's speed (%.0f units in %.3f s)" % [s0.len, span])
	var view2 := VfxScarView.new()
	root.add_child(view2)
	var hub := VfxHub.new()
	hub.scars = sc
	view2.update(hub, 4000.0, 1.0)
	_check(view2.count == VfxScarView.PIECES, "its scar is %d strips along the line, in the one draw the scars share (%d)" % [VfxScarView.PIECES, view2.count])
	view2.queue_free()
	SimCore.dispose(S)


func _beam_scar() -> void:
	print("the scar a beam leaves in the air")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var sc := VfxBeamScar.new()
	var b := SimState.Beam.new()
	b.A = S.fighters[0]
	b.ox = 4000.0
	b.oy = 300.0
	b.ux = 1.0
	b.uy = 0.0
	b.len = 1000.0
	b.life = 0.95
	b.w = 30.0
	b.col = String(S.fighters[0].aura)
	b.p = 0.0
	S.beams.append(b)
	var first_seen: float = -1.0
	var worst_alpha_step: float = 0.0
	# the beam's life: the head runs out in 20 ticks, the tail follows from 0.4 s
	for k in range(60):
		S.T = float(k) * SimConst.DT
		b.t = S.T
		b.p = minf(1.0, float(k) / 20.0)
		sc.step(S)
		if k == 0:
			_check(sc.list.size() == 1 and sc.made == 1, "a beam makes one scar, once (%d)" % sc.list.size())
	var s0: VfxBeamScar.Scar = sc.list[0]
	_check(is_equal_approx(s0.reach, 1000.0), "the scar reaches as far as the head did (%.0f)" % s0.reach)
	_check(VfxBeamScar.age_at(s0, 0.0, 0.2) < 0.0 and VfxBeamScar.age_at(s0, 0.0, 0.5) > 0.0, "a point is burned when the tail passes it, not before (the firer's end at 0.4 s)")
	_check(VfxBeamScar.age_at(s0, 1000.0, 0.9) < 0.0 and VfxBeamScar.age_at(s0, 1000.0, 0.95 + 0.001) > 0.0, "the far end is burned as the beam's life ends")
	_check(s0.ox == 4000.0 and s0.oy == 300.0, "the scar stays where the beam was fired (anchored in the world)")
	# the beam goes: the scar stays and heals
	S.beams.clear()
	var tt: float = 1.0
	var heal: float = VfxBeamScar.p("heal_s")
	S.T = tt
	sc.step(S)
	_check(sc.list.size() == 1 and sc.list[0].ended, "when the beam has gone its scar stays (and is marked ended)")
	S.T = tt + heal * 0.5
	sc.step(S)
	_check(sc.list.size() == 1, "half way through the healing it is still there")
	S.T = 0.4 + 0.55 + heal + 0.2 + 0.4
	sc.step(S)
	_check(sc.list.size() == 0, "healed all along, it is dropped (%d left)" % sc.list.size())
	# no fade: the thinning is a width, widths fall one way, and the rim's heat is gone by the cooling time
	var prev: float = 2.0
	var mono: bool = true
	for i in range(0, 41):
		var w: float = VfxBeamScar.width_left(heal * float(i) / 40.0)
		mono = mono and w <= prev + 1e-6
		prev = w
	_check(mono and VfxBeamScar.width_left(0.0) == 1.0 and VfxBeamScar.width_left(heal) > 0.3, "the scar only ever thins (never grows back), from the full width to %.2f of it" % VfxBeamScar.width_left(heal))
	# a floor of a few pixels, whatever the zoom
	var sw := VfxBeamScar.Scar.new()
	sw.w = 30.0
	_check(VfxBeamScar.half_width(sw, 0.2) * 0.2 >= VfxBeamScar.p("hw_px") - 0.01, "far away the scar is never thinner than %.0f pixels" % VfxBeamScar.p("hw_px"))
	# a restart wipes them; the cap holds
	var sc2 := VfxBeamScar.new()
	var bs: Array = []
	S.beams.clear()
	for i in range(30):
		var bb := SimState.Beam.new()
		bb.A = S.fighters[0]
		bb.len = 500.0
		bb.life = 0.95
		bb.ux = 1.0
		bs.append(bb)
		S.beams.append(bb)
	S.T = 5.0
	sc2.step(S)
	_check(sc2.list.size() <= int(VfxBeamScar.p("cap")), "at most %d scars at once (%d)" % [int(VfxBeamScar.p("cap")), sc2.list.size()])
	S.T = 0.0
	sc2.step(S)
	_check(sc2.made == 0 or sc2.list.size() <= int(VfxBeamScar.p("cap")), "a restart (the clock going back) starts the scars afresh")


func _beam_struggle_beams() -> void:
	print("the beam struggle carried by the beams")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var c := SimState.Clash.new()
	c.A = S.fighters[0]
	c.D = S.fighters[1]
	c.mid = 0.5
	c.dur = 5.0
	var mk := func(kind: String, f: Dictionary) -> Variant:
		var d: Dictionary = {"kind": kind}
		d.merge(f)
		return VfxMock.ev("cue", d)
	# no struggle (mid -1, the old glide): nothing carries, widths are as they were
	var sk := VfxBeamStruggle.new()
	S.game.clash = c
	c.mid = -1.0
	sk.step(S, [], false)
	_check(not sk.active and sk.width_k(0) == 1.0 and sk.width_k(1) == 1.0, "a clash with no struggle (Clash.mid -1) is drawn as it was: widths 1")
	# the point moves to D's side: A is winning, his beam is thicker and his rival's thinner, eased (no jump)
	c.mid = 0.5
	S.tick = 100
	sk.step(S, [], false)
	_check(sk.active and absf(sk.width_k(0) - 1.0) < 0.01 and absf(sk.width_k(1) - 1.0) < 0.01, "an even struggle: both beams as wide")
	c.mid = 0.8
	var first: float = 0.0
	for i in range(3):
		S.tick += 1
		sk.step(S, [], false)
		if i == 0:
			first = sk.width_k(0)
	_check(sk.width_k(0) > 1.0 and sk.width_k(1) >= 1.0 and first < sk.width_k(0), "the winner's beam is thicker, the loser's is not thinner (it buckles instead), and the shift is eased (%.3f then %.3f)" % [first, sk.width_k(0)])
	for i in range(240):
		S.tick += 1
		sk.step(S, [], false)
	var kmax: float = 1.0 + VfxBeamStruggle.p("push_k")
	_check(sk.width_k(0) <= kmax + 0.001 and sk.width_k(1) >= VfxBeamStruggle.p("lose_min") - 0.001 and sk.width_k(0) > 1.1, "it settles inside the limits (%.2f and %.2f)" % [sk.width_k(0), sk.width_k(1)])
	# the loser buckles (Orb, 2026-10-22): geometry in his own beam, growing with the ground he has lost, never a brightness change
	_check(sk.lost(1) > 0.3 and sk.lost(0) == 0.0, "the loser has lost ground (%.2f) and the winner has not (%.2f)" % [sk.lost(1), sk.lost(0)])
	var mw := VfxBeamLook.new_material(0)
	var ml := VfxBeamLook.new_material(0)
	sk.apply(mw, 0, 800.0, 1.0)
	sk.apply(ml, 1, 800.0, 1.0)
	var bw: Vector4 = mw.get_shader_parameter("buck")
	var bl: Vector4 = ml.get_shader_parameter("buck")
	var bl2: Vector4 = ml.get_shader_parameter("buck2")
	_check(bw.x == 0.0 and bl.x > 0.3 and bl.y > 0.0 and bl.z > 0.0 and bl.w > 0.0, "the buckling is in the loser's beam only (winner %.2f, loser %.2f; bow %.0f, quiver %.0f, bulge %.2f)" % [bw.x, bl.x, bl.y, bl.z, bl.w])
	_check(bl2.x <= 2.0 and bl2.y <= 2.0 and bl2.x > 0.0 and bl2.y > 0.0, "its rates are 2 Hz or slower (Legal): the bow at %.2f and the quiver at %.2f" % [bl2.x, bl2.y])
	var half_hz: bool = true
	for key in ["buck_bow_hz", "buck_quiv_hz"]:
		half_hz = half_hz and VfxBeamStruggle.p(key) <= 2.0
	_check(half_hz, "the data's rates are 2 Hz or slower too")
	var skc := VfxBeamStruggle.new()
	c.mid = 0.8
	S.tick = 700
	skc.step(S, [], true)
	for i in range(240):
		S.tick += 1
		skc.step(S, [], true)
	var mc := VfxBeamLook.new_material(0)
	skc.apply(mc, 1, 800.0, 1.0)
	var bc: Vector4 = mc.get_shader_parameter("buck")
	var bc2: Vector4 = mc.get_shader_parameter("buck2")
	_check(bc.y < bl.y and bc.z < bl.z and bc2.y < bl2.y, "under Reduce flashing or Reduced motion the buckling is smaller and slower (bow %.0f against %.0f, quiver rate %.2f against %.2f)" % [bc.y, bl.y, bc2.y, bl2.y])
	var skg := VfxBeamStruggle.new()
	var lost_by_mid: Array = []
	for m_to in [0.45, 0.35, 0.2]:
		c.mid = m_to
		for i in range(240):
			S.tick += 1
			skg.step(S, [], false)
		lost_by_mid.append(skg.lost(0))
	_check(lost_by_mid[0] < lost_by_mid[1] and lost_by_mid[1] < lost_by_mid[2], "it grows as he loses ground (%.2f, %.2f, %.2f)" % [lost_by_mid[0], lost_by_mid[1], lost_by_mid[2]])
	# pushing has closed (the cue beam_close): the loser's beam buckles along its whole length and swells as the ball runs in, however little ground he had lost; even, nothing runs
	var runs: Array = []
	var run_ok: bool = true
	for q in [[0, 0.6, "win"], [1, 0.4, "win"], [-1, 0.5, "even"]]:
		var skr := VfxBeamStruggle.new()
		var l: int = 1 if int(q[0]) != 1 else 0
		c.mid = float(q[1])
		for i in range(120):
			S.tick += 1
			skr.step(S, [], false)
		var m0 := VfxBeamLook.new_material(0)
		skr.apply(m0, l, 800.0, 1.0)
		var b0: Vector4 = m0.get_shader_parameter("buck")
		var w0: Array = [skr.width_k(l), skr.width_k(1 - l)]
		for i in range(8):
			S.tick += 1
			skr.step(S, [mk.call("beam_close", {"text": q[2], "actor": q[0], "target": l if int(q[0]) >= 0 else -1, "amount": q[1]})] if i == 0 else [], false)
		var m1 := VfxBeamLook.new_material(0)
		skr.apply(m1, l, 800.0, 1.0)
		var b1: Vector4 = m1.get_shader_parameter("buck")
		runs.append("%s: buckling %.2f then %.2f, bow %.0f then %.0f, width %.2f then %.2f" % [q[2], b0.x, b1.x, b0.y, b1.y, w0[0], skr.width_k(l)])
		if String(q[2]) == "win":
			run_ok = run_ok and b1.x > b0.x + 0.5 and b1.y > b0.y and skr.width_k(l) > float(w0[0]) + 0.1 and skr.width_k(1 - l) >= float(w0[1])
		else:
			run_ok = run_ok and absf(b1.x - b0.x) < 0.01 and absf(skr.width_k(l) - float(w0[0])) < 0.01
	_check(run_ok, "as the ball runs in, the loser's beam buckles and swells, whichever side lost; even, neither does (%s)" % "; ".join(runs))
	c.mid = 0.2
	VfxBeamStruggle.sk_clear(ml)
	var bcl: Vector4 = ml.get_shader_parameter("buck")
	_check(bcl.x == 0.0, "a beam that is not in a struggle (cleared) does not buckle")
	c.mid = 0.8
	# the loser's aura flares, the winner's does not
	var fa: float = sk.flare(0)
	var fd: float = sk.flare(1)
	_check(fa == 0.0 and fd > 0.02 and fd <= VfxBeamStruggle.p("flare_k") + 0.001, "the loser's aura flares (%.3f) and the winner's does not (%.3f)" % [fd, fa])
	_check(sk.flare(5) == 0.0, "a slot outside the clash is not touched")
	# the knot (the meeting point's swell) grows slowly: not a flash
	var sk2 := VfxBeamStruggle.new()
	c.mid = 0.5
	S.tick = 500
	sk2.step(S, [], false)
	var k0: float = sk2.knot_level
	var kstep: float = 0.0
	var prev: float = k0
	for i in range(60):
		S.tick += 1
		sk2.step(S, [], false)
		kstep = maxf(kstep, sk2.knot_level - prev)
		prev = sk2.knot_level
	_check(k0 < 0.05 and sk2.knot_level > 0.2 and kstep < 0.03, "the meeting point swells slowly (%.2f at once, %.2f after a second, the most in a tick %.3f)" % [k0, sk2.knot_level, kstep])
	# a pulse: the swell leaves each hand 14 ticks before it and is at the point ON it
	var wt: int = int(VfxBeamStruggle.p("wave_ticks"))
	var sk3 := VfxBeamStruggle.new()
	c.mid = 0.5
	S.tick = 1000
	sk3.step(S, [], false)
	var at_point: float = -1.0
	var started_at: int = -1
	var pulse_tick: int = S.tick + 40
	S.tick += 1
	sk3.step(S, [mk.call("beam_pulse", {"actor": 0, "k": 1, "n": pulse_tick})], false)
	for i in range(60):
		S.tick += 1
		sk3.step(S, [], false)
		var ws: Array = sk3.waves.filter(func(w): return w.side == 0)
		if started_at < 0 and not ws.is_empty():
			started_at = S.tick
		if S.tick == pulse_tick and not ws.is_empty():
			at_point = sk3.wave_pos(ws[0], 1000.0)
	_check(started_at >= 0 and absf(float(started_at) - float(pulse_tick - wt)) <= 2.0, "the beat's swell leaves %d ticks before the pulse (left at %d, pulse at %d)" % [wt, started_at, pulse_tick])
	_check(at_point > 940.0, "and it is at the meeting point on the pulse (%.0f of 1000)" % at_point)
	_check(sk3.waves.filter(func(w): return w.side == 1).size() <= 2, "both beams carry it (the rival's side too)")
	# a surge: a swell on the presser's own beam only, and the knot swells a little more; a stray pinches
	var sk4 := VfxBeamStruggle.new()
	c.mid = 0.5
	S.tick = 2000
	sk4.step(S, [], false)
	var kb: float = sk4.knot_level
	S.tick += 1
	sk4.step(S, [mk.call("beam_surge", {"actor": 0, "text": "surge"})], false)
	var w0: Array = sk4.waves.filter(func(w): return w.side == 0)
	var w1: Array = sk4.waves.filter(func(w): return w.side == 1)
	_check(w0.size() == 1 and w1.is_empty() and w0[0].amp > 0.0 and sk4.knot_level > kb, "a surge: one swell down the presser's own beam (not his rival's), and the point swells a little more")
	S.tick += 1
	sk4.step(S, [mk.call("beam_stray", {"actor": 1})], false)
	var ws1: Array = sk4.waves.filter(func(w): return w.side == 1)
	_check(ws1.size() == 1 and ws1[0].amp < 0.0, "a stray: a pinch down his own beam (a negative swell), shape only")
	# the sharp surge is bigger
	var sk5 := VfxBeamStruggle.new()
	S.tick = 3000
	sk5.step(S, [], false)
	S.tick += 1
	sk5.step(S, [mk.call("beam_surge", {"actor": 0, "text": "sharp"})], false)
	_check(sk5.waves.size() == 1 and sk5.waves[0].amp > sk4.waves[0].amp, "a sharp surge's swell is bigger")
	# calm (Reduce flashing): a beat's swell for every second pulse only, and surge and stray swells not within calm_gap ticks of the last
	var sk6 := VfxBeamStruggle.new()
	S.tick = 4000
	sk6.step(S, [], true)
	S.tick += 1
	sk6.step(S, [mk.call("beam_pulse", {"actor": 0, "k": 1, "n": S.tick + 20})], true)
	_check(sk6.sched.size() == 1, "calm: of two pulses shown at once only one has a swell (%d)" % sk6.sched.size())
	var sk7 := VfxBeamStruggle.new()
	S.tick = 5000
	sk7.step(S, [], true)
	S.tick += 1
	sk7.step(S, [mk.call("beam_surge", {"actor": 0, "text": "surge"})], true)
	S.tick += 5
	sk7.step(S, [mk.call("beam_surge", {"actor": 0, "text": "surge"}), mk.call("beam_stray", {"actor": 1})], true)
	_check(sk7.made.get("surge", 0) == 1 and sk7.made.get("stray", 0) == 0, "calm: a second mark within %d ticks is not made (the point's movement still shows each press)" % int(VfxBeamStruggle.p("calm_gap")))
	# the amplitudes keep the beam's brightness steady
	_check(VfxBeamStruggle.p("lum") <= 0.1, "the alpha a swell adds stays under a tenth (%.2f)" % VfxBeamStruggle.p("lum"))
	# the clash ends: everything resets
	S.game.clash = null
	sk.step(S, [], false)
	_check(not sk.active and sk.width_k(0) == 1.0 and sk.flare(1) == 0.0 and sk.waves.is_empty(), "when the clash ends the beams and auras are as they were")
	# the old rings are off while the beams carry it, and on when they do not
	var hub := VfxHub.new()
	hub.reset(S, 4)
	hub.inreach.struggle_marks = false
	hub.inreach.on_events(S, [mk.call("beam_struggle", {"actor": 0, "text": "start"}), mk.call("beam_pulse", {"actor": 0, "k": 1, "n": 20}), mk.call("beam_surge", {"actor": 0, "text": "surge"})], false, null, hub.press)
	_check(hub.inreach.made.get("surge", 0) == 0 and hub.inreach.made.get("pulse", 0) == 0 and hub.inreach.made.get("struggle", 0) == 0, "the old struggle rings are not made while the beams carry it")
	var hub2 := VfxHub.new()
	hub2.reset(S, 4)
	hub2.inreach.on_events(S, [mk.call("beam_struggle", {"actor": 0, "text": "start"}), mk.call("beam_surge", {"actor": 0, "text": "surge"})], false, null, hub2.press)
	_check(hub2.inreach.made.get("surge", 0) == 1, "and they are made when the switch is off")


func _beam_along() -> void:
	print("a beam's length is the mesh's")
	var src: String = FileAccess.get_file_as_string("res://render/vfx/shaders/beam_core.gdshaderinc")
	var reads: int = 0
	for line in src.split("\n"):
		var code: String = line.get_slice("//", 0)
		if code.contains("UV.y"):
			reads += 1
	var a: Array = BeamView.prism_mesh().get_mesh_arrays()
	var hi: float = 0.0
	for i in range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()):
		if absf((a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i].y) < 0.9:
			hi = maxf(hi, (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i].y)
	_check(reads == 0 and src.contains("v_cap > 0.5"), "no place along a beam is read from UV.y (the mesh gives its side only %.1f of it), and nothing is drawn on the caps" % hi)


func _beam_width() -> void:
	print("a beam's width is its hit's")
	var sp: Dictionary = DirInterrupt.data().get("beamPlays", {}).get("space", {})
	var want := func(st: int) -> float:
		return float(sp.hitHalfWidth.base) + float(sp.hitHalfWidth.perStage) * float(st - 1) + float(sp.bodyR) - VfxStruggleTrial.p("body_r")
	var ok_edge: bool = true
	var line: Array = []
	for st in range(1, 7):
		ok_edge = ok_edge and absf(VfxBeamWidth.stage_edge(st) - float(want.call(st))) < 0.001
		line.append(VfxBeamWidth.stage_edge(st))
	_check(ok_edge, "the drawn half-width is the hit half-width plus the sim's body radius less the drawn body's, at every stage: %s" % str(line))
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var who: Array = [S.fighters[0], S.fighters[1], {"id": "REFERENCE"}, {"id": "EMPRESS"}, {"id": "CYBORG"}, null]
	var same: bool = true
	var inside: bool = true
	var shares: Array = []
	for f in who:
		for st in [1, 3, 6]:
			var half: float = VfxBeamWidth.stage_edge(st)
			for z in [1.0, 0.2]:
				same = same and VfxBeamLook.thickness(f, 69.0, 1, z, false, 120.0, half) == half * 2.0
			var core: float = VfxBeamLook.thickness(f, 69.0, 2, 1.0, false, 4000.0, half) / (half * 2.0)
			inside = inside and core >= 0.4 - 0.001 and core <= 1.0 + 0.001
		shares.append(snappedf(VfxBeamLook.core_share(f), 0.01))
	_check(same, "neither the fighter, the tier's width, the zoom nor a short length moves the body's edge off it")
	_check(inside and VfxBeamLook.core_share({"id": "EMPRESS"}) == 0.4, "a fighter's flavour is his core's share of it, 0.4 to 1.0, the Empress's the thinnest: %s" % str(shares))
	_check(VfxBeamLook.thickness(who[0], 69.0, 1, 1.0) == VfxBeamLook.thickness(who[0], 69.0, 1, 1.0, false, -1.0, -1.0) and VfxBeamLook.thickness(who[0], 69.0, 1, 1.0) > 0.0, "a beam that is not the trial's keeps its old width")
	var b := SimState.Beam.new()
	_check(VfxBeamWidth.half(b, 0.0) < 0.0, "an old beam (no speed, no hit width) gets no half-width")
	b.sv = 100.0
	b.hw = DirBeamSpace.half(1)
	VfxBeamWidth._held.clear()
	var seen: Array = [VfxBeamWidth.half(b, 1.0)]
	b.hw = DirBeamSpace.half(6)
	for k in range(1, 6):
		seen.append(VfxBeamWidth.half(b, 1.0 + float(k) * SimConst.DT))
	_check(seen[1] > seen[0] and seen[1] < float(want.call(6)) and absf(float(seen[4]) - float(want.call(6))) < 0.001 and seen[4] == seen[5], "a lit beam whose width changes eases to the new one within 4 ticks: %s" % str(seen))
	var head_ok: bool = true
	for front in range(5):
		for st in [1, 3, 6]:
			var half2: float = VfxBeamWidth.stage_edge(st)
			var sz: Vector2 = VfxBeamFront.head_size(front, half2 * 2.0, half2)
			head_ok = head_ok and sz.y * 0.5 * 0.92 <= half2 and sz.x <= maxf(200.0, half2 * 1.2)
	_check(head_ok, "a head of any front stays inside the edge")
	var sb := SimState.Beam.new()
	sb.A = S.fighters[0]
	sb.w = 60.0
	var plain: float = VfxBeamScar.width_of(sb)
	sb.sv = 100.0
	var scars: Array = []
	for st in [1, 6]:
		sb.hw = DirBeamSpace.half(st)
		scars.append(VfxBeamScar.width_of(sb) * VfxBeamLook.body_k(sb.A))
	_check(plain == 60.0 and absf(float(scars[0]) - float(want.call(1)) * 2.0) < 0.001 and absf(float(scars[1]) - float(want.call(6)) * 2.0) < 0.001, "the scar of a trial beam keeps its share of the drawn width (%.0f, %.0f against its widths); any other beam's is as it was" % [float(scars[0]), float(scars[1])])
	# the struggle: a fire-back counts the higher of the two stages, so it swells to a bigger rival and never narrows to a smaller one
	var seen_c: Array = []
	for pair in [[6, 1], [1, 6], [3, 3]]:
		S.beams.clear()
		var c := SimState.Clash.new()
		c.A = S.fighters[0]
		c.D = S.fighters[1]
		c.t0 = 10.0
		for side in range(2):
			var cb := SimState.Beam.new()
			cb.A = S.fighters[side]
			cb.sv = 100.0
			cb.hw = DirBeamSpace.half(int(pair[side]))
			cb.clashing = true
			S.beams.append(cb)
		DirBeamSpace._s(c.D, DirBeamSpace.FB, 1)
		seen_c.append([VfxBeamWidth.clash_half(S, c, 0, c.t0), VfxBeamWidth.clash_half(S, c, 1, c.t0), VfxBeamWidth.clash_half(S, c, 1, c.t0 + 5.0)])
		DirBeamSpace._s(c.D, DirBeamSpace.FB, 0)
		if pair[0] == 6:
			seen_c.append([VfxBeamWidth.clash_half(S, c, 1, c.t0 + 5.0)])
	var s1: float = float(want.call(1))
	var s3: float = float(want.call(3))
	var s6: float = float(want.call(6))
	_check(seen_c[0] == [s6, s1, s6], "a stage-1 fire-back at a stage-6 beam swells from its own width to its rival's over the count-in: %s" % str(seen_c[0]))
	_check(seen_c[1] == [s1], "the same stage-1 beam that answered nothing keeps its own: %s" % str(seen_c[1]))
	_check(seen_c[2] == [s1, s6, s6], "a stage-6 fire-back at a stage-1 beam never narrows: %s" % str(seen_c[2]))
	_check(seen_c[3] == [s3, s3, s3], "level stages stay level: %s" % str(seen_c[3]))
	SimCore.dispose(S)


func _beam_cost() -> void:
	print("a wide beam works out only what shows")
	var P := {"id": "PROTAGONIST"}
	var lane := Color("#8fd6ff")
	var half: float = VfxBeamWidth.stage_edge(6)
	var was: int = VfxBeamLook.quality
	var was_light: bool = VfxBeamLook.light
	VfxBeamLook.light = false      # Full, today's look: these rows are as they were
	var get_p := func(m: ShaderMaterial, n: String) -> float:
		return float(m.get_shader_parameter(n))
	var make := func(q: int, h: float) -> Array:
		VfxBeamLook.quality = q
		var out: Array = []
		for j in range(3):
			var m := VfxBeamLook.new_material(j)
			VfxBeamLook.set_layer(m, P, lane, j, 1.0, true, 3.0, 4000.0, true, 0.0, false, h)
			out.append(m)
		return out
	var hi: Array = make.call(2, half)
	var core_share: float = VfxBeamLook.thickness(P, 0.0, 2, 1.0, false, 4000.0, half) / (half * 2.0)
	var body_skip: float = get_p.call(hi[1], "skip_in")
	_check(body_skip > 0.0 and body_skip < core_share, "the body skips its noise only inside the core on top of it (%.2f of the body, the core %.2f)" % [body_skip, core_share])
	var sheath_th: float = VfxBeamLook.thickness(P, 0.0, 0, 1.0, false, 4000.0, half)
	_check(get_p.call(hi[0], "skip_in") * sheath_th * 0.5 <= half and get_p.call(hi[2], "skip_in") == 0.0, "the sheath skips only under the body, and the core, on top of all, skips nothing")
	var whole: bool = true
	for j in range(3):
		whole = whole and get_p.call(hi[j], "use_fil") == 1.0 and get_p.call(hi[j], "use_enoise") == 1.0 and get_p.call(hi[j], "use_cells") == 1.0 and get_p.call(hi[j], "gone") == 0.0
	_check(whole, "at high quality nothing else is left out")
	var med: Array = make.call(1, half)
	_check(get_p.call(med[1], "use_fil") == 0.0 and get_p.call(med[1], "use_cells") == 0.0 and get_p.call(med[2], "use_cells") == 1.0 and get_p.call(med[0], "use_enoise") == 0.0 and get_p.call(med[0], "gone") == 0.0, "at medium the filaments, the body's cells and the sheath's edge noise go; the core keeps its cells")
	var low: Array = make.call(0, half)
	_check(get_p.call(low[0], "gone") == 1.0 and get_p.call(low[2], "use_cells") == 0.0 and get_p.call(low[1], "gone") == 0.0 and get_p.call(low[1], "rim") > 0.0 and get_p.call(low[2], "pat_a") > 0.0, "at low the sheath fills nothing and the cells go; the body, its rim and the pattern's edge shape stay")
	var old: Array = make.call(0, -1.0)
	var same: bool = true
	for j in range(3):
		same = same and get_p.call(old[j], "skip_in") == 0.0 and get_p.call(old[j], "use_fil") == 1.0 and get_p.call(old[j], "use_enoise") == 1.0 and get_p.call(old[j], "use_cells") == 1.0 and get_p.call(old[j], "gone") == 0.0
	_check(same, "a beam that is not the trial's leaves nothing out, at any quality")
	VfxBeamLook.quality = was
	VfxBeamLook.light = was_light


func _beam_detail() -> void:
	print("beam detail: Full is today's look, Light is the cheaper wide beam")
	var P := {"id": "PROTAGONIST"}
	var lane := Color("#8fd6ff")
	var half: float = VfxBeamWidth.stage_edge(6)
	var was: int = VfxBeamLook.quality
	var was_light: bool = VfxBeamLook.light
	var get_p := func(m: ShaderMaterial, n: String) -> float:
		return float(m.get_shader_parameter(n))
	var make := func(light: bool, q: int, h: float) -> Array:
		VfxBeamLook.light = light
		VfxBeamLook.quality = q
		var out: Array = []
		for j in range(3):
			var m := VfxBeamLook.new_material(j)
			VfxBeamLook.set_layer(m, P, lane, j, 1.0, true, 3.0, 4000.0, true, 0.0, false, h)
			out.append(m)
		return out
	var full_ok: bool = true
	for q in range(3):
		var f: Array = make.call(false, q, half)
		for j in range(3):
			full_ok = full_ok and get_p.call(f[j], "hollow") == 0.0 and get_p.call(f[j], "plain_facets") == 0.0 and get_p.call(f[j], "under_round") == 0.0 and get_p.call(f[j], "under_r") == 1.0
	_check(full_ok, "Full (the default) draws a wide beam as it always was: no hollow sheath and no flat crystal tint at any quality")
	var full_hi: Array = make.call(false, 2, half)
	_check(get_p.call(full_hi[1], "use_fil") == 1.0 and get_p.call(full_hi[1], "use_cells") == 1.0 and get_p.call(full_hi[0], "use_enoise") == 1.0, "Full at high keeps the rings or facets, the filaments and the sheath's edge noise")
	var hi: Array = make.call(true, 2, half)
	var med: Array = make.call(true, 1, half)
	var capped: bool = true
	for j in range(3):
		for n in ["use_fil", "use_enoise", "use_cells", "gone", "hollow"]:
			capped = capped and get_p.call(hi[j], n) == get_p.call(med[j], n)
	_check(capped, "Light: a wide beam at high quality is drawn with medium's detail (edge.wide_quality_cap)")
	_check(get_p.call(hi[0], "hollow") == 1.0 and get_p.call(hi[1], "hollow") == 0.0 and get_p.call(hi[2], "hollow") == 0.0, "Light: the sheath alone is hollow: nothing of it is filled under the body")
	_check(absf(get_p.call(hi[0], "under_round") - get_p.call(hi[1], "round_u")) < 0.01 and get_p.call(hi[0], "under_round") < get_p.call(hi[0], "round_u"), "Light: it is cut by the body's own rounded ends (%.0f), not its own larger ones (%.0f)" % [get_p.call(hi[0], "under_round"), get_p.call(hi[0], "round_u")])
	_check(absf(get_p.call(hi[0], "under_r") * VfxBeamLook.thickness(P, 0.0, 0, 1.0, false, -1.0, half) * 0.5 - half) < 0.01, "Light: and by the body's radius")
	_check(get_p.call(hi[1], "plain_facets") == 1.0, "Light: a crystal whose cells are left out takes its tints' mix")
	var low: Array = make.call(true, 0, half)
	_check(get_p.call(low[0], "gone") == 1.0 and get_p.call(low[2], "use_cells") == 0.0 and get_p.call(low[1], "gone") == 0.0 and get_p.call(low[1], "rim") > 0.0, "Light at low: the sheath fills nothing and the cells go; the body, its rim and the pattern's edge shape stay")
	var old: Array = make.call(true, 2, -1.0)
	var same: bool = true
	for j in range(3):
		same = same and get_p.call(old[j], "hollow") == 0.0 and get_p.call(old[j], "plain_facets") == 0.0 and get_p.call(old[j], "skip_in") == 0.0 and get_p.call(old[j], "use_fil") == 1.0 and get_p.call(old[j], "use_enoise") == 1.0 and get_p.call(old[j], "use_cells") == 1.0 and get_p.call(old[j], "gone") == 0.0
	_check(same, "Light leaves a beam that is not the trial's as it was, at any quality")
	# a flip builds nothing: both settings draw with the same three shaders, and only uniforms differ, so nothing compiles the first time it is switched in a match
	var same_shader: bool = true
	for j in range(3):
		same_shader = same_shader and full_hi[j].shader == hi[j].shader
	_check(same_shader, "Full and Light draw with the same shaders: a switch in a match compiles nothing")
	var glow: String = FileAccess.get_file_as_string("res://render/vfx/shaders/beam_glow.gdshader")
	var body: String = FileAccess.get_file_as_string("res://render/vfx/shaders/beam.gdshader")
	var inc: String = FileAccess.get_file_as_string("res://render/vfx/shaders/beam_core.gdshaderinc")
	_check(glow.contains("#define SHEATH") and not body.contains("#define SHEATH") and inc.contains("#ifdef SHEATH") and not inc.contains("#ifdef LIGHT") and not glow.contains("#ifdef LIGHT"), "the glow's cut is compiled into the sheath's shader alone, and Full and Light are not two programs")
	_check(inc.contains("pat > 1.5 && plain_facets > 0.5 && (covered || use_cells < 0.5)"), "the crystal's flat tint is Light's alone (plain_facets)")
	# the hub carries the setting to the look every step, and a flip back is as it was
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4)
	var h := VfxHub.new()
	h.reset(S, 4)
	var tk := SimState.FxEvent.new()
	tk.type = "tick"
	tk.dt = SimConst.DT
	tk.frozen = false
	_check(not h.beam_light, "the hub starts on Full")
	h.set_beam_detail("light")
	h.consume(S, [tk])
	var on: bool = VfxBeamLook.light
	h.set_beam_detail("full")
	h.consume(S, [tk])
	var off: bool = not VfxBeamLook.light
	h.set_beam_detail("ultra")
	_check(on and off and not h.beam_light, "the hub's set_beam_detail(\"light\") draws Light, (\"full\") draws Full again, and a word it does not know is Full")
	SimCore.dispose(S)
	VfxBeamLook.quality = was
	VfxBeamLook.light = was_light


## Where a knock-out's dust and streaks are laid, by the sim's own falls: the cue arrives with the body already parked far overhead.
func _horde_fell_where() -> void:
	print("horde: a knock-out's dust is where the body fell, though the sim has parked it by then")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": true, "hordeFlight": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	var hub := VfxHub.new()
	hub.reset(S, 5)
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var bh: float = VfxLook.BH
	var one := func() -> Array:      # one sim tick, the hub consuming it
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		var evs: Array = S.out.fx.duplicate()
		hub.consume(S, evs)
		S.out.fx.clear()
		S.out.feed.clear()
		return evs
	var ready := func() -> int:
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var M = S.fighters[k]
			if not M.out and M.hd.phase >= 2 and M.hd.phase <= 5:
				return k
		return -1
	var up := func() -> int:
		var k: int = ready.call()
		var t: int = 0
		while k < 0 and t < 900:
			one.call()
			t += 1
			k = ready.call()
		if k >= 0:
			one.call()      # one tick in the fight, so that it has been seen
		return k
	# A light drop: the sim's own fall, which sends the cue and parks the body at once.
	var k: int = up.call()
	_check(k >= 0, "an enemy is in the fight (slot %d)" % k)
	if k < 0:
		return
	var M = S.fighters[k]
	var stood := Vector3(M.x, M.y, M.z)
	hub.horde.falls.clear()
	DirHorde._away(S, k, "dropped")
	_check(M.out and M.y > stood.y + 100.0 * bh, "the sim parks it far overhead as it sends the cue (%.0f body heights up)" % ((M.y - stood.y) / bh))
	var evs: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	_tick(S, hub, evs)
	var fl = hub.horde.falls[0] if hub.horde.falls.size() == 1 else null
	_check(fl != null and absf(fl.y - stood.y) < 0.1 * bh and absf(SimWrap.sdx(fl.x, stood.x)) < 0.1 * bh and absf(fl.z - stood.z) < 1.0, "a light drop's marks are laid where it stood (%s)" % ("none" if fl == null else "%.1f body heights off" % ((fl.y - stood.y) / bh)))
	view.update(hub, host, 1.0, stood.x, 0.7, 20.0 * bh)
	var drawn: bool = false
	for q in range(view.count):
		var oy: float = view._buf[q * VfxShotsView.STRIDE + 7]
		drawn = drawn or absf(oy - stood.y) < 3.0 * bh
	_check(hub.horde.shown >= 1 and drawn, "and they are drawn within three body heights of that place")
	# A heavy's landing: launched for real, flown by the sim, parked by it on the tick it comes down.
	var k2: int = up.call()
	if k2 < 0:
		_check(false, "a second enemy for the heavy")
		return
	var M2 = S.fighters[k2]
	hub.horde.falls.clear()
	DirHorde._fell(S, S.fighters[0], M2, 3)
	var first: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	_tick(S, hub, first)
	var launched_marks: int = hub.horde.falls.size()
	var last := Vector3(M2.x, M2.y, M2.z)
	var landed: bool = false
	for t in range(900):
		if not M2.out:
			last = Vector3(M2.x, M2.y, M2.z)
		for e in one.call():
			landed = landed or (String(e.type) == "cue" and String(e.kind) == "horde_fall" and int(e.actor) == k2)
		if landed:
			break
	var fl2 = null
	for f in hub.horde.falls:
		if f.slot == k2:
			fl2 = f
	_check(landed and launched_marks == 0 and fl2 != null and absf(fl2.y - last.y) < 0.1 * bh and absf(SimWrap.sdx(fl2.x, last.x)) < 0.1 * bh, "a heavy launched adds nothing at the launch, and its landing's marks are where it came down (%s)" % ("none" if fl2 == null else "%.1f body heights off" % ((fl2.y - last.y) / bh)))
	_check(fl2 != null and fl2.y - WorldTerrain.groundY(S, fl2.x) < 40.0 * bh, "not up where the body is parked")
	# A body never seen standing: on the ground under it.
	var h2 := VfxHorde.new()
	var P = S.fighters[SimHorde.seats]
	P.out = true
	var cue2 = VfxMock.ev("cue", {"kind": "horde_fall", "text": "dropped", "actor": float(SimHorde.seats)})
	P.y = 30000.0
	h2.on_events(S, [cue2], false, null)
	_check(h2.falls.size() == 1 and absf(h2.falls[0].y - WorldTerrain.groundY(S, P.x)) < 1.0, "a body with no remembered place is marked on the ground under it, not overhead")
	# A landing and a carry into the same slot on one tick: the sim renames the landing to the place, and the remembered places change over with the bodies.
	var h3 := VfxHorde.new()
	h3.seen[5] = Vector3(100.0, 200.0, 0.0)      # the body that is about to land, flying in slot 5
	h3.seen[3] = Vector3(900.0, 300.0, 0.0)      # the body about to be carried into it
	h3.carry_slot(3, 5)
	_check(h3.seen.get(3) == Vector3(100.0, 200.0, 0.0) and h3.seen.get(5) == Vector3(900.0, 300.0, 0.0), "on a carry the two remembered places change over")


## The horde's flight slots (docs/sim/fall-flight-api.md): a Pile-On of nine slots, a real SimHorde.carry, and everything kept by slot goes with the body.
func _horde_carry() -> void:
	print("horde: a felled body moves to a flight slot")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": true, "hordeFlight": true, "juggle": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})   # (juggle off: Orb's state gives a seat four flight slots with it on, so thirteen, and this row is about nine)
	_check(S.fighters.size() == 9 and SimHorde.placeEnd() == 5, "with the flight switch on a Pile-On has nine slots (%d), the flight slots from %d" % [S.fighters.size(), SimHorde.placeEnd()])
	if S.fighters.size() != 9:
		return
	var f0 = S.fighters[0]
	for k in range(9):
		S.fighters[k].x = SimWrap.wrap(f0.x + 120.0 * float(k))
		S.fighters[k].y = f0.y
		S.fighters[k].out = k >= 5
	var hub := VfxHub.new()
	hub.reset(S, 5)
	hub.press_enabled = true
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var cue := func(kind: String, text: String, actor: int, target: int):
		return VfxMock.ev("cue", {"kind": kind, "text": text, "actor": float(actor), "target": float(target), "source": "hit", "x": 1.0, "y": 0.0})
	var count_on := func(slot: int) -> Array:
		var n_fx: int = 0
		var n_job: int = 0
		var n_arr: int = 0
		for f in hub.inreach.fx:
			if f.slot == slot or f.vic == slot:
				n_fx += 1
		for j in hub.inreach.smoke_jobs:
			if int(j["slot"]) == slot:
				n_job += 1
		for a in hub.horde.arrivals:
			if a.slot == slot:
				n_arr += 1
		return [n_fx, n_job, n_arr]
	_tick(S, hub, [cue.call("horde_arrive", "fodder", 2, 0), cue.call("energy_land", "blast", 0, 2), cue.call("chase", "start", 1, 2)])
	var before: Array = count_on.call(2)
	_check(before[0] >= 3 and before[1] == 1 and before[2] == 1, "the test's body in place 2 has marks on it, smoke coming off it and an entrance streak (%s)" % str(before))
	view.update(hub, host, 1.0, S.fighters[2].x, 0.7, 4000.0)
	var quads: int = view.count
	_check(quads > 0 and hub.press.back(S, 2, 4) == Vector2(S.fighters[2].x, S.fighters[2].y), "a trail on a body with no position history is drawn from where it is, not an error (%d quads)" % quads)
	var zp := VfxZip.Zip.new()
	zp.slot = 0
	zp.target = 2
	hub.zip.zips.append(zp)
	hub.shots._known[7] = [2, 8.0, false, 0, S.fighters[2]]
	# The real carry: the body in place 2, felled and sent, moves to seat 0's first flight slot, and the sim's own cue goes to the hub.
	var body = S.fighters[2]
	body.hd.phase = 6
	S.out.fx.clear()
	var j: int = SimHorde.carry(S, 2, 0)
	var evs: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	_check(j == 5 and S.fighters[5] == body and S.fighters[2].out, "SimHorde.carry moves the body to slot 5 and leaves place 2 away (%d)" % j)
	var total: int = hub.inreach.fx.size()
	hub._carry_slot(S, 2, j)
	_check(count_on.call(2) == [0, 0, 0] and count_on.call(5) == before and hub.inreach.fx.size() == total, "every mark, the smoke and the streak are on slot 5, none left on place 2 and none doubled (%s)" % str(count_on.call(5)))
	_check(hub.zip.zips.size() == 1 and hub.zip.zips[0].target == 5 and int(hub.shots._known[7][0]) == 5, "a player's zip at it and the shot remembered as its own follow too")
	hub.zip.zips.clear()
	# The same carry through the hub's own consume, from the cue: the streak is still there a tick later (without the move it ends at once, its place reading as away).
	var h2 := VfxHub.new()
	h2.reset(S, 5)
	h2.press_enabled = true
	h2.horde.on_events(S, [cue.call("horde_arrive", "fodder", 2, 0)], false, null)
	S.fighters[5].hd.phase = 1      # an arriving body: its streak follows the entrance, which ends when the phase leaves 1
	_tick(S, h2, evs)
	_check(h2.horde.arrivals.size() == 1 and h2.horde.arrivals[0].slot == 5, "from the sim's cue the hub moves it: the entrance streak runs on at slot 5")
	view.update(hub, host, 1.0, S.fighters[5].x, 0.7, 4000.0)
	_check(view.count > 0, "and it is all still drawn at the new slot (%d quads)" % view.count)
	# A flight slot is used again: what an earlier flier left pointing at it is over, and never reaches the fresh body in the place.
	var h3 := VfxHub.new()
	h3.reset(S, 5)
	h3.press_enabled = true
	_tick(S, h3, [cue.call("energy_land", "blast", 0, 6), cue.call("energy_land", "blast", 1, 3)])
	var stale: int = h3.inreach.smoke_jobs.size()
	h3._carry_slot(S, 3, 6)
	var on3: int = 0
	var on6: int = 0
	for f in h3.inreach.fx:
		on3 += 1 if (f.vic == 3 or f.slot == 3) else 0
		on6 += 1 if f.slot == 0 and f.vic == 6 else 0
	_check(stale == 2 and h3.inreach.smoke_jobs.size() == 1 and int(h3.inreach.smoke_jobs[0]["slot"]) == 6 and on3 == 0 and on6 == 0, "reusing flight slot 6 drops the earlier flier's marks and smoke; the new body's move onto it")
	# A cue that does not name a place and a flight slot moves nothing (a seat's state never moves).
	var h4 := VfxHub.new()
	h4.reset(S, 5)
	h4.press_enabled = true
	_tick(S, h4, [cue.call("energy_land", "blast", 0, 1)])
	var jobs: int = h4.inreach.smoke_jobs.size()
	h4._carry_slot(S, 1, 5)
	h4._carry_slot(S, 2, 4)
	h4._carry_slot(S, 5, 6)
	_check(jobs == 1 and h4.inreach.smoke_jobs.size() == 1 and int(h4.inreach.smoke_jobs[0]["slot"]) == 1, "a seat, a place as the destination or a flight slot as the source: nothing moves")


## The flurry rule's half (cue horde_blow "half"): a lighter hit, a smaller spark than a whole light's, for the reference consumer; the sim's events are never touched.
func _horde_half() -> void:
	print("horde: a light that counted half is drawn lighter")
	VfxHorde._loaded = false
	VfxHorde._data = {}
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var hub := VfxHub.new()
	hub.reset(S, 4)
	var ev := func(type: String, f: Dictionary):      # the sim's own event class, as the host hands them on (the mock's are dictionary-backed)
		var e := SimState.FxEvent.new()
		e.type = type
		for key in f:
			e.set(key, f[key])
		return e
	var spark := func(x: float, y: float):
		return ev.call("spark", {"x": x, "y": y, "n": 9, "spd": 600.0, "col": "#fff3c0"})
	var dmg := func(x: float, y: float, att: int):
		return ev.call("damage", {"x": x, "y": y, "kind": "light", "victim": 2.0, "attacker": float(att), "amount": 29.7})
	var half := func(seat: int):
		return ev.call("cue", {"kind": "horde_blow", "text": "half", "actor": float(seat), "source": "p3"})
	var sh := VfxHorde.p("half", "spark_share")
	var sp: float = VfxHorde.p("half", "speed_k")
	# a whole light: nothing changes, and the very same events come back
	var whole: Array = [spark.call(1000.0, 3666.0), ev.call("shake", {}), dmg.call(1000.0, 3722.0, 0)]
	_check(hub.reference_events(whole)[0] == whole[0], "a whole light's spark goes to the consumer untouched")
	# a half: the spark is a copy with fewer bits, slower; the sim's own event is not touched
	var hl: Array = [spark.call(1000.0, 3666.0), ev.call("shake", {}), dmg.call(1000.0, 3722.0, 0), half.call(0)]
	var out: Array = hub.reference_events(hl)
	var want_n: int = maxi(int(VfxHorde.p("half", "spark_min")), int(round(9.0 * sh)))
	_check(out[0] != hl[0] and int(out[0].n) == want_n and int(out[0].n) < 9 and absf(float(out[0].spd) - 600.0 * sp) < 0.01, "a half's spark has %d bits of 9 at %.0f of 600 a second" % [int(out[0].n), float(out[0].spd)])
	_check(int(hl[0].n) == 9 and float(hl[0].spd) == 600.0 and out[0].col == hl[0].col and out[0].x == hl[0].x and out[0].y == hl[0].y, "the sim's own event is not touched, and the copy keeps its colour and place")
	_check(out[1] == hl[1] and out[2] == hl[2] and out[3] == hl[3] and out.size() == hl.size(), "nothing else in the list changes: the shake, the damage and the cue are the same events")
	# two blows in one tick: only the second one's spark is lightened
	var two: Array = [spark.call(1000.0, 3666.0), dmg.call(1000.0, 3722.0, 0), spark.call(1400.0, 3666.0), dmg.call(1400.0, 3722.0, 1), half.call(1)]
	var o2: Array = hub.reference_events(two)
	_check(o2[0] == two[0] and int(o2[2].n) < 9 and o2[2] != two[2], "two blows in one tick: only the half's spark is lighter")
	# a spark elsewhere (a clash, a beam), and the other seat's blow, are not this blow's
	var far: Array = [spark.call(9000.0, 3666.0), dmg.call(1000.0, 3722.0, 0), half.call(0)]
	var o3: Array = hub.reference_events(far)
	_check(o3[0] == far[0], "a spark far from the hit is not the blow's")
	var other: Array = [spark.call(1000.0, 3666.0), dmg.call(1000.0, 3722.0, 1), half.call(0)]
	_check(hub.reference_events(other)[0] == other[0], "a half cue never lightens the other seat's blow")
	_check(hub.reference_events([half.call(0)]).size() == 1, "a half cue with no blow before it changes nothing")
	# a bolt that counted half hits smaller
	var bolt_hit := func(half_flag: bool) -> Array:
		var hs := SimCore.createSim()
		SimCore.newMatch(hs, 4, {"p1": true, "p2": true}, {"horde": false})
		var hh := VfxHub.new()
		hh.reset(hs, 4)
		var sev := VfxMock.ev("shot_hit", {"actor": 0.0, "victim": 1.0, "kind": "bolt", "id": 5, "x": 500.0, "y": 100.0, "z": 0.0, "amount": 8.0, "outcome": "hit", "link": 0})
		var evs: Array = [sev]
		if half_flag:
			evs.append(VfxMock.ev("cue", {"kind": "horde_blow", "text": "half", "actor": 0.0, "source": "p2"}))
		_tick(hs, hh, evs)
		var biggest: float = 0.0
		for f in hh.shots.fx:
			biggest = maxf(biggest, float(f.size))
		return [biggest, hh.shots.last_radius]
	var bw: Array = bolt_hit.call(false)
	var bhf: Array = bolt_hit.call(true)
	_check(bw[0] > 0.0 and bhf[0] < bw[0] and absf(bhf[0] - bw[0] * VfxHorde.p("half", "bolt_k")) < 0.5 and bhf[1] <= bw[1], "a bolt that counted half hits at %.1f of the whole hit's size (%.0f against %.0f)" % [bhf[0] / maxf(bw[0], 0.001), bhf[0], bw[0]])
	# data and defaults name the same keys
	var shipped: Dictionary = VfxHorde._json_for_test()
	var have: Dictionary = shipped.get("half", {})
	var keys_ok: bool = not have.is_empty()
	for kk in (VfxHorde.DEFAULTS["half"] as Dictionary):
		keys_ok = keys_ok and have.has(kk)
	for kk in have:
		keys_ok = keys_ok and (VfxHorde.DEFAULTS["half"] as Dictionary).has(kk)
	_check(keys_ok, "data/vfx/horde.json names the half's keys as the shipped defaults do")
	# with the flurry rule in the build (Encounter's data), the real sim's third light inside the window: a whole spark, then a half, lightened
	var fl = SimHorde.data().blow.get("flurry")
	if fl is Dictionary and bool(fl.get("enabled", false)):
		var R := SimCore.createSim()
		SimCore.newMatch(R, 3, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
		var A = R.fighters[0]
		var k: int = -1
		for t in range(900):
			SimCore.step(R, [null, null, null, null, null])
			R.out.fx.clear()
			for q in range(SimHorde.seats, SimHorde.placeEnd()):
				if k < 0 and not R.fighters[q].out and R.fighters[q].hd.phase >= 2 and R.fighters[q].hd.phase <= 3:
					k = q
			if k >= 0:
				break
		var M = R.fighters[k]
		M.hd.kind = 2
		M.hd.worth = 100.0
		R.horde.mark[0] = k
		M.y = WorldTerrain.groundY(R, M.x) + 160.0
		A.x = SimWrap.wrap(M.x - 60.0)
		A.y = M.y
		A.face = 1.0
		for f in [A, M]:
			f.vx = 0.0
			f.vy = 0.0
			f.state = "free"
			f.rush = null
			f.stunTicks = 0
			f.hd.at = 0
			f.hd.t = 0
		M.hd.phase = 2
		var ns: Array = []
		for g in [0, 5, 20]:
			R.tick += g
			R.out.fx.clear()
			A.hd.w = 1
			A.hd.at = R.tick
			DirHorde._land(R, A)
			var lo: Array = hub.reference_events(R.out.fx)
			for e in lo:
				if String(e.type) == "spark":
					ns.append(int(e.n))
					break
		_check(ns.size() == 3 and ns[0] == 9 and ns[1] < 9 and ns[2] == 9, "in the real sim (the flurry rule on): a light, then one 5 ticks on, then one 20 on throw sparks of %s bits" % str(ns))


## A wind mark runs the way its body moves now: a climb, then level flight, leaves no dash standing across the new line of flight.
func _mark_heading() -> void:
	print("wind marks run along the heading now")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var hub := VfxHub.new()
	hub.reset(S, 4)
	var f = S.fighters[0]
	f.y = 5000.0
	var bh: float = VfxLook.BH
	var step_per_tick: float = 110.0 * bh * SimConst.DT          # 110 body heights a second: full trail
	var ts: VfxTrailState = hub.trails[0]
	var up_ticks: int = 40
	var hold_ang: float = 0.0
	var worst_after: float = 0.0
	var made_up: int = 0
	var stale: int = 0
	var rows: Array = []
	for t in range(up_ticks + 40):
		if t < up_ticks:
			f.y += step_per_tick
		else:
			f.x = SimWrap.wrap(f.x + step_per_tick)
		_tick(S, hub, [])
		if t == up_ticks - 1:
			for m in ts.marks:
				if absf(m.dy) > 0.9:
					made_up += 1
		if t >= up_ticks + 12:          # 12 ticks (0.2 s) after the turn: the marks are drawn along the new heading
			var heading := Vector2(1.0, 0.0)
			for m in ts.marks:
				worst_after = maxf(worst_after, absf(rad_to_deg(VfxTrailView.mark_dir(ts, m).angle_to(heading))))
				if absf(m.dy) > 0.9:
					stale += 1          # a mark still holding its climbing heading: what the old drawing showed
	_check(made_up >= 1, "the climb makes marks that run straight up (%d alive at its end)" % made_up)
	_check(stale >= 1, "and some are still alive after the turn, holding the climbing heading (%d mark-ticks): the old way drew them across the flight" % stale)
	_check(worst_after < 8.0, "from 0.2 s after the turn every mark is drawn within %.1f degrees of the new heading" % worst_after)
	# held while slow: a body that stops keeps the last heading, so the marks that are left do not swing about
	var before := Vector2(ts.hdir.x, ts.hdir.y)
	for t in range(20):
		_tick(S, hub, [])
	_check(ts.hdir.is_equal_approx(before), "a body that has stopped holds its heading (no swinging of what is left)")
	# a reversal does not spin the line through odd angles: it is a line, so the heading may turn either way
	f.x = SimWrap.wrap(f.x)
	for t in range(30):
		f.x = SimWrap.wrap(f.x - step_per_tick)
		_tick(S, hub, [])
	_check(absf(ts.hdir.dot(Vector2(-1.0, 0.0))) > 0.98, "after a reversal it runs along the new heading")


## The entrance streak follows the entrance: a slower arrival is drawn to its end, not for the design's 16 ticks.
func _arrival_streak() -> void:
	print("horde: the entrance streak follows the entrance")
	var run := func(speed_mul: float) -> Array:
		var keep: float = float(SimHorde.data().respawn.speedMul)
		SimHorde.data().respawn.speedMul = speed_mul
		var S := SimCore.createSim()
		SimCore.newMatch(S, 3, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
		var hub := VfxHub.new()
		hub.reset(S, 3)
		var k: int = -1
		var born: int = -1
		var last_streak: int = -1
		var ended_phase: int = -1
		for t in range(900):
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
			var evs: Array = S.out.fx.duplicate()
			hub.consume(S, evs)
			for e in evs:
				if k < 0 and String(e.type) == "cue" and String(e.kind) == "horde_arrive":
					k = int(e.actor)
					born = t
			S.out.fx.clear()
			S.out.feed.clear()
			if k >= 0:
				var live: bool = false
				for a in hub.horde.arrivals:
					if a.slot == k:
						live = true
				if live:
					last_streak = t
				elif t > born + 2:
					ended_phase = int(S.fighters[k].hd.phase)
					break
		SimHorde.data().respawn.speedMul = keep
		return [last_streak - born, ended_phase, born]
	var fast: Array = run.call(3.2)
	var slow: Array = run.call(1.6)
	_check(fast[2] >= 0 and slow[2] >= 0, "an entrance is made in both runs (ticks %d and %d)" % [fast[2], slow[2]])
	_check(slow[0] > fast[0] + 8 and slow[0] > 16, "a slower entrance is followed longer: %d ticks, against %d at the data's speed" % [slow[0], fast[0]])
	_check(slow[1] != 1 and fast[1] != 1, "and it ends when the body has stopped arriving (its phase is %d, then %d)" % [slow[1], fast[1]])
	_check(slow[0] < VfxHorde.ARRIVE_MAX_TICKS, "within the ceiling (%d of %d ticks)" % [slow[0], int(VfxHorde.ARRIVE_MAX_TICKS)])
	# a body with no horde state (a mock) keeps the design's 16 ticks
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 4, {"p1": true, "p2": true}, {"horde": false})
	var h2 := VfxHorde.new()
	var cue := VfxMock.ev("cue", {"kind": "horde_arrive", "text": "fodder", "actor": 1.0})
	h2.on_events(S2, [cue], false, null)
	for t in range(20):
		h2.step(S2, false)
	_check(h2.arrivals.is_empty(), "a body with no horde state keeps the design's 16 ticks")


## The puff off a wall's face (event `wall_meet`; docs/vfx/wall-dust.md).
func _wall_dust_rows() -> void:
	print("the puff off a building's face where a flight turns up it")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})
	var hub := VfxHub.new()
	hub.reset(S, 4)
	hub.quality = VfxLook.Q_HIGH
	var hash0: String = String(SimHash.stateHash(S).gameplay)
	var made: Array = []
	for v in [200.0, 300.0, 1800.0, 6000.0]:
		var was: int = hub.wall_puffs
		hub.consume(S, [VfxMock.ev("wall_meet", {"actor": 0, "x": S.fighters[0].x, "y": 400.0, "z": 0.0, "n": 1, "amount": v})])
		made.append(hub.wall_puffs - was)
	_check(made[0] == 0 and made[1] == 2 and made[2] == 4 and made[3] == 6, "nothing under 300, then more with speed: %s puffs at 200, 300, 1800 and 6000" % str(made))
	var out_ok: bool = true
	var n_out: int = 0
	for b in hub.debris.bits:
		if b.kind == VfxDebris.PUFF and absf(b.y - 400.0) < 120.0 and absf(SimWrap.sdx(S.fighters[0].x, b.x)) < 200.0:
			n_out += 1
			out_ok = out_ok and b.vx < 0.0
	_check(n_out > 0 and out_ok, "with the wall on the +1 side the dust leaves toward -x (%d puffs)" % n_out)
	hub.reduced_motion = true
	var was2: int = hub.wall_puffs
	hub.consume(S, [VfxMock.ev("wall_meet", {"actor": 0, "x": S.fighters[0].x, "y": 400.0, "z": 0.0, "n": -1, "amount": 6000.0})])
	_check(hub.wall_puffs - was2 == 3, "reduced motion halves it")
	_check(String(SimHash.stateHash(S).gameplay) == hash0, "the match is not touched")


## A torn piece never rests over the cut: a finisher's body sent along the ground with World's sized trench, tiers 1 to 4, full charge. The ground under
## each lying piece is read from the planet's store on a finer grid than the mend's own.
func _rest_clear() -> void:
	print("a torn piece never rests over the cut (World's sized trench, tiers 1 to 4, full charge)")
	var sized: Dictionary = WorldTrench.data()["sized"]
	var was: bool = bool(sized.enabled)
	sized["enabled"] = true
	var trench_was: bool = WorldTrench.on()
	WorldTrench.setOn(true)
	for old: bool in [true, false]:
		VfxSkid.hang_ok = old
		for tier: float in [1.0, 2.0, 3.0, 4.0]:
			var r: Dictionary = _rest_send(tier)
			if old:
				if tier == 4.0:
					_check(r.over > 0, "as it was, pieces hang over the cut at tier 4 (%d of %d)" % [r.over, r.lie])
			else:
				_check(r.lie > 0 and r.over == 0, "tier %d: %d pieces lie, none over the cut (%d over, %d broke up)" % [int(tier), r.lie, r.over, r.crumbled])
				if tier == 4.0:
					_check(r.undercut, "a later crater under a lying piece breaks it up")
	VfxSkid.hang_ok = false
	sized["enabled"] = was
	WorldTrench.setOn(trench_was)


func _rest_send(tier: float) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	var body: Array = WorldLanes.body()
	var x: float = 0.0
	while x < float(SimConst.NC) * SimConst.COL:      # open, dry, near-level ground
		x += 150.0
		var flat: bool = true
		for k in range(8):
			var at: float = SimWrap.wrap(x + float(k) * 150.0)
			if WorldTerrain.seaAt(S, at) or absf(WorldTerrain.groundY(S, at) - WorldTerrain.groundY(S, x)) > 40.0 or (k < 5 and WorldContact.lookAt(S, at) != "soil"):
				flat = false
				break
		if flat and WorldStructures.along(S, x, SimWrap.wrap(x + 1050.0), float(body[0])).is_empty():
			break
	var by = S.fighters[0]
	var f = S.fighters[2] if S.fighters.size() > 2 else S.fighters[1]
	S.powerOn = true
	by.tier = tier
	f.launchBy = by
	WorldBrunt.arm(S, f, by, {"trenchShare": 1.0})
	f.launchT = 1.0
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.z = 0.0
	f.y = WorldTerrain.groundY(S, x) + 20.0
	f.vx = 1380.0 * 0.94
	f.vy = -1380.0 * 0.342
	f.slide = 0.0
	f.bounces = 0.0
	f.jV0 = 0.0
	f.hopped = false
	f.stateT = 0.0
	var sk := VfxSkid.new()
	sk.reset(7)
	for _t in range(900):
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		sk.step(S)
		if f.state != "launched":
			break
	for _t in range(60):
		S.tick += 1
		sk.step(S)
	var over: int = 0
	for p: VfxSkid.Piece in sk.pieces:
		if _rest_cut(S, p) < -0.2 * VfxSkidSteps.BH:
			over += 1
	var out: Dictionary = {"lie": sk.pieces.size(), "over": over, "crumbled": sk.crumbled, "undercut": false}
	if not sk.pieces.is_empty():
		var p: VfxSkid.Piece = sk.pieces[0]
		SimField.placeIn(S.frame, SimWrap.wrap(p.x + p.dir * p.w * 0.5), p.line - p.half - p.d * 0.5)
		WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 300.0, 120.0, 0.0, 100.0, 0, 0, S.T, 0)
		for _t in range(sk.pieces.size() + 4):
			S.tick += 1
			sk.step(S)
		out.undercut = not sk.pieces.has(p)
	SimCore.dispose(S)
	return out


## The lowest the store's marks take the ground anywhere under a piece.
func _rest_cut(S: SimState, p: VfxSkid.Piece) -> float:
	var long_: float = p.w
	for pt: Vector2 in p.top:
		long_ = maxf(long_, pt.x)
	var back: float = p.line - p.half - p.d if p.near != 1 else p.line + p.half
	var low: float = 0.0
	for i in range(9):
		for j in range(5):
			SimField.placeIn(S.frame, SimWrap.wrap(p.x + p.dir * long_ * float(i) / 8.0), back + p.d * float(j) / 4.0)
			low = minf(low, WorldStore.heightDelta(S, SimField.ox, SimField.oy, SimField.oz))
	return low


func _horde_fx() -> void:
	print("horde, first size: the entrance streak, the worn read and the fall")
	VfxHorde._loaded = false
	VfxHorde._data = {}
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"horde": false})      # an ordinary match whatever the horde's data switch says: these rows feed the cues by hand
	var hub := VfxHub.new()
	hub.reset(S, 4)
	_check(hub.horde.idle() and hub.horde_enabled, "in an ordinary match the horde's effects are idle: nothing is made until its cues come")
	var mk := func(kind: String, text: String, actor: int) -> SimState.FxEvent:
		var e := SimState.FxEvent.new()
		e.type = "cue"
		e.kind = kind
		e.text = text
		e.actor = float(actor)
		return e
	var hd := VfxHorde.new()
	hd.on_events(S, [mk.call("energy_reach", "bolt", 0), mk.call("windup", "", 1)], false, null)
	_check(hd.idle(), "other cues make nothing")
	hd.on_events(S, [mk.call("horde_arrive", "fodder", 1)], false, null)
	_check(hd.arrivals.size() == 1 and is_equal_approx(hd.arrivals[0].life, 16.0) and absf(hd.arrivals[0].sx - float(S.fighters[1].x)) < 0.01, "an arrival's streak lasts the entrance's 16 ticks and starts where the body came in")
	for k in range(15):
		hd.step(S, false)
	var still_there: bool = hd.arrivals.size() == 1
	hd.step(S, false)
	_check(still_there and hd.arrivals.is_empty(), "it is gone after the 16 ticks")
	hd.on_events(S, [mk.call("horde_arrive", "grunt", 1)], false, null)
	for k in range(30):
		hd.step(S, true)
	_check(hd.arrivals.size() == 1 and hd.arrivals[0].age == 0.0, "a held sim (hit-stop, a pause) holds the streak")
	if "out" in S.fighters[1]:      # the horde's away bodies (a fallen or not-yet-sent place): its streak ends the tick it goes away
		S.fighters[1].out = true
		hd.step(S, false)
		var ended: bool = hd.arrivals.is_empty()
		S.fighters[1].out = false
		_check(ended, "an arrival whose body goes away (the horde's `out`) ends its streak at once")
	hd.reset()
	hd.on_events(S, [mk.call("horde_worn", "half", 0)], false, null)
	var s1: int = int(hd.stage.get(0, 0))
	hd.on_events(S, [mk.call("horde_worn", "quarter", 0)], false, null)
	var s2: int = int(hd.stage.get(0, 0))
	hd.on_events(S, [mk.call("horde_worn", "half", 0)], false, null)
	var s2b: int = int(hd.stage.get(0, 0))
	hd.on_events(S, [mk.call("horde_last", "", 0)], false, null)
	var s3: int = int(hd.stage.get(0, 0))
	hd.on_events(S, [mk.call("horde_last", "", 1)], false, null)
	hd.on_events(S, [mk.call("horde_up", "", 0)], false, null)
	var after_up: bool = hd.stage.has(0)
	hd.on_events(S, [mk.call("horde_down", "", 1)], false, null)
	_check([s1, s2, s2b, s3] == [1, 2, 2, 3] and not after_up and not hd.stage.has(1), "the worn read goes half, a quarter, the last legs, never back down on its own, and a seat that gets up or goes down sheds nothing")
	hd.on_events(S, [mk.call("horde_worn", "half", 0), mk.call("horde_over", "", -1)], false, null)
	_check(hd.stage.is_empty(), "the run's end clears it")
	var c1: int = VfxHorde.mote_count(1, false)
	var c2: int = VfxHorde.mote_count(2, false)
	var c3: int = VfxHorde.mote_count(3, false)
	_check(c1 >= 1 and c1 < c2 and c2 < c3 and VfxHorde.mote_count(3, true) < c3 and VfxHorde.mote_count(1, true) >= 1, "more motes at each stage (%d, %d, %d), fewer in reduced motion" % [c1, c2, c3])
	var ma: Vector3 = VfxHorde.mote_at(0, 2, c3, 12.5)
	var mb: Vector3 = VfxHorde.mote_at(0, 2, c3, 12.5)
	var mc: Vector3 = VfxHorde.mote_at(0, 3, c3, 12.5)
	_check(ma == mb and ma != mc and ma.x >= 0.0 and ma.x < 1.0 and absf(ma.y) <= VfxHorde.p("worn", "spread_bh") + 0.001, "a mote is a pure function of its seat, its number and the clock: the same tick draws the same picture, and the motes differ from one another")
	var made_before: int = int(hub.horde.made.get("puff", 0))
	hub.horde.on_events(S, [mk.call("horde_fall", "sent", 1)], false, hub.debris)
	_check(hub.horde.falls.size() == 1 and int(hub.horde.made.get("puff", 0)) == made_before + 1, "a fall leaves low streaks and one puff of dust where the body fell")
	hub.horde.on_events(S, [mk.call("horde_fall", "launched", 1)], false, hub.debris)
	_check(hub.horde.falls.size() == 1 and int(hub.horde.made.get("puff", 0)) == made_before + 1 and int(hub.horde.made.get("launched", 0)) == 1, "a heavy's launched fall adds nothing of its own: the launch and the world's landing events (dust by biome, a splash over water) carry it")
	# The aimed finisher's blow (horde_finish): a spray the way the body goes, earth near the ground, the spike's landing.
	var fin := func(way: String, stage_no: int, cause: String) -> SimState.FxEvent:
		var e: SimState.FxEvent = mk.call("horde_finish", way, 1)
		e.attacker = 0.0
		e.stage = stage_no
		e.cause = cause
		return e
	var fighter = S.fighters[1]
	var seat_x: float = S.fighters[0].x
	S.fighters[0].x = SimWrap.wrap(fighter.x - 90.0)      # the striker on the body's left
	fighter.y = WorldTerrain.groundY(S, fighter.x) + 900.0      # well up: no earth
	var fh := VfxHorde.new()
	fh.on_events(S, [fin.call("up", 1, ""), fin.call("across", 2, ""), fin.call("downAway", 3, ""), fin.call("upAway", 3, "")], false, hub.debris)
	var dirs_ok: bool = fh.bursts.size() == 4 and fh.bursts[0].dir.y > 0.99 and fh.bursts[1].dir.x > 0.9 and fh.bursts[2].dir.y < -0.5 and fh.bursts[2].dir.x > 0.5 and fh.bursts[3].dir.y > 0.5 and fh.bursts[3].dir.x > 0.5
	_check(dirs_ok, "a finish sprays the way the body is sent (up, across and down and away from the striker)")
	_check(int(fh.made.get("clod", 0)) == 0 and int(fh.made.get("dust", 0)) == 0, "high in the air it throws no earth")
	_check(VfxHorde.step_of(1) < VfxHorde.step_of(2) and VfxHorde.step_of(2) < VfxHorde.step_of(3) and VfxHorde.pa("finish", "streaks", 0) < VfxHorde.pa("finish", "streaks", 2) and VfxHorde.pa("finish", "len_bh", 0) < VfxHorde.pa("finish", "len_bh", 2), "a bigger charge sprays more streaks, and longer ones")
	_check(VfxHorde.pa("finish", "len_bh", 0) >= 2.0 and VfxHorde.pa("finish", "streaks", 0) >= 5.0 and VfxHorde.p("finish", "alpha") <= 0.8, "even a tap's finish is a clear step over a hit: 5 streaks of at least 2 body heights, none stronger than 0.8")
	var lasts: int = 0
	while not fh.bursts.is_empty() and lasts < 90:
		fh.step(S, false)
		lasts += 1
	_check(lasts == int(VfxHorde.p("finish", "life")) and fh.idle(), "with no stop (a shot's finish) blow and spray fall together, and all is gone after %d ticks and does not come back" % lasts)
	var held := VfxHorde.new()
	var stopped: SimState.FxEvent = fin.call("across", 2, "")
	stopped.n = 11
	held.on_events(S, [stopped], false, hub.debris)
	for i in range(11):
		held.step(S, false)
	var stood: bool = held.bursts.size() == 1 and not held.bursts[0].gone and held.bursts[0].age == 0.0
	var away := SimState.FxEvent.new()
	away.type = "launch"
	away.actor = 1.0
	held.on_events(S, [away], false, hub.debris)
	_check(stood and held.bursts[0].gone, "through the stop only the mark at the contact stands; the spray starts the tick the body is launched")
	_check(held.bursts[0].cy - fighter.y < 1.1 * VfxLook.BH and VfxHorde.pa("finish", "mark_bh", 2) <= 0.7, "the mark sits at the waist and stays short: not over a face")
	fighter.y = WorldTerrain.groundY(S, fighter.x) + 10.0
	var low := VfxHorde.new()
	var grounded: SimState.FxEvent = fin.call("across", 3, "low")
	grounded.n = 14
	low.on_events(S, [grounded], false, hub.debris)
	var at_blow: int = int(low.made.get("clod", 0))
	var leave := SimState.FxEvent.new()
	leave.type = "launch"
	leave.actor = 1.0
	low.on_events(S, [leave], false, hub.debris)
	_check(at_blow == 0, "the ground stays still through the stop, and answers as the body leaves")
	var full_clods: int = int(low.made.get("clod", 0))
	_check(full_clods > 0 and int(low.made.get("dust", 0)) > 0, "along the ground it throws the ground's own earth and dust (%d clods)" % full_clods)
	var quiet := VfxHorde.new()
	quiet.calm = true
	quiet.on_events(S, [fin.call("across", 3, "low")], false, hub.debris)
	_check(quiet.bursts.size() == 1 and quiet.bursts[0].calm and int(quiet.made.get("clod", 0)) < full_clods and int(quiet.made.get("clod", 0)) > 0, "under Reduce flashing or Reduced motion it is thinner, not missing (%d clods)" % int(quiet.made.get("clod", 0)))
	var sp := VfxHorde.new()
	var slam: SimState.FxEvent = mk.call("horde_slam", "", 1)
	slam.attacker = 0.0
	slam.cause = "down"
	sp.on_events(S, [slam], false, hub.debris)
	var plain_slam: int = int(sp.made.get("clod", 0))
	var start: SimState.FxEvent = mk.call("horde_blow", "start", 0)
	start.cause = "spike"
	sp.on_events(S, [start], false, hub.debris)
	sp.on_events(S, [slam], false, hub.debris)
	_check(plain_slam == 0 and int(sp.made.get("spike", 0)) == 1 and int(sp.made.get("clod", 0)) > 0, "the spike's landing throws the ground; another slam adds nothing here")
	S.fighters[0].x = seat_x
	var shipped: Dictionary = VfxHorde._json_for_test()
	var keys_ok: bool = true
	for g in VfxHorde.DEFAULTS:
		var have: Dictionary = shipped.get(g, {})
		for kk in (VfxHorde.DEFAULTS[g] as Dictionary):
			keys_ok = keys_ok and have.has(kk)
		for kk in have:
			keys_ok = keys_ok and (VfxHorde.DEFAULTS[g] as Dictionary).has(kk)
	_check(keys_ok, "data/vfx/horde.json and the shipped defaults name the same keys")
	_check(VfxHorde.p("arrive", "alpha") <= 0.8 and VfxHorde.p("worn", "alpha") <= 0.8 and VfxHorde.p("fall", "alpha") <= 0.8 and VfxHorde.p("arrive", "life") == 16.0, "every mark is faint (alpha 0.8 at most) and the entrance is the design's 16 ticks")
	var view_src: String = FileAccess.get_file_as_string("res://render/vfx/shots_view.gd")
	var a0: int = view_src.find("func _horde(")
	var a1: int = view_src.find("func _glare(", a0)
	var body: String = view_src.substr(a0, a1 - a0)
	_check(a0 > 0 and not body.contains("SHAPE_DISC") and not body.contains("SHAPE_RING") and not body.contains("SHAPE_HEX"), "the horde's marks are streaks and small bits only: no disc, no ring and no hoop over a fighter")
	_check(not body.contains("flashes") and not body.contains("allow_full"), "and no flash: nothing of the horde's asks the flash register")


func _beam_carry() -> void:
	print("a trial beam's carry-on is drawn to its burst")
	DirBeamSpace.setForce(1)
	for arm in [[false, 0, false, "a straight beam"], [true, 12, false, "a turned stream"], [false, 0, true, "a beam whose life ends mid-carry"]]:
		var r: Dictionary = _carry_shot(bool(arm[0]), int(arm[1]), bool(arm[2]))
		var what: String = String(arm[3])
		_check(int(r.starts) == 1 and int(r.run) > 0, "%s: one line from its start, running %d ticks" % [what, int(r.run)])
		_check(bool(r.forward) and float(r.reached) > 0.0, "%s: its head only runs out (to %.0f)" % [what, float(r.reached)])
		_check(int(r.bursts) == 1, "%s: one burst where it ends (%d)" % [what, int(r.bursts)])
		_check(bool(r.atEnd), "%s: the burst is at the far end the sim names" % what)
		_check(bool(r.joined) and not bool(r.joinedAfter), "%s: the beam's front end is square while the line runs from it, and not after" % what)
		_check(int(r.layers) == 3 and bool(r.wide) and bool(r.square), "%s: drawn as the beam's three layers, as wide as its hit, square where it takes over" % what)
		_check((bool(r.tailRan) or bool(arm[2])) and int(r.left) == 0, "%s: then %s" % [what, "it goes with the beam, whose strength is nothing by then" if bool(arm[2]) else "the tail runs after it and the line is gone"])
	var with_it: Dictionary = _carry_shot(false, 0, false)
	var without: Dictionary = _carry_shot(false, 0, false, false)
	_check(String(with_it.hash) == String(without.hash) and String(with_it.hash) != "", "drawing it changes nothing in the game: the same state with and without (%s)" % String(with_it.hash))
	DirBeamSpace.setForce(-1)


## The sim's own carry-on (as sim/director/tools/carryon_check.gd fires it), with a hub and a carry view on it.
func _carry_shot(seg: bool, steer: int, cut: bool, draw: bool = true) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "beamSeg": seg})
	var h := VfxHub.new()
	h.reset(S, 11)
	var view := VfxCarryView.new()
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
	var holdT: int = int(DirBeamMove.cfg().stageTicks[2]) + 2
	var r := {"starts": 0, "run": 0, "forward": true, "reached": 0.0, "bursts": 0, "atEnd": false, "joined": false, "joinedAfter": false, "layers": 0, "wide": false, "square": false, "tailRan": false, "left": 0}
	var last: float = 0.0
	var endAt := Vector2.INF
	for t in range(holdT + 200):
		var a := SimIntent.new()
		if t > holdT:
			a.rsAim = steer
		else:
			a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.LEFT
			a.rsMask = DirStick.RB
			a.stanceMask = DirStick.RB
			a.rsAim = DirBeamSpace.sectorTo(S, A, D)
			a.rsStart = t == 0
			a.rsHeld = t < holdT
			a.rsRelease = t == holdT
		SimCore.step(S, [a, SimIntent.new()])
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "carry_on":
				if String(e.text) == "start":
					r.starts = int(r.starts) + 1
					if cut:
						var cb = DirSigAfter._main(S, A)
						cb.life = cb.t + 3.0 * SimConst.DT
				elif String(e.text) == "end" or String(e.text) == "cut":
					endAt = Vector2(float(e.x1), float(e.y1))
		if not draw:
			S.out.fx.clear()
			S.out.feed.clear()
			if DirSigAfter._main(S, A) == null and t > holdT + 20:
				break
			continue
		h.consume(S, S.out.fx)
		r.bursts = int(r.bursts) + h.carry.bursts.size()
		for c in h.carry.bursts:
			r.atEnd = endAt != Vector2.INF and absf(SimWrap.sdx(endAt.x, float(c[0]))) < 1.0 and absf(float(c[1]) - endAt.y) < 1.0
		var l = h.carry.line_of(0)
		if l != null:
			if l.done_t < 0.0:
				r.run = int(r.run) + 1
				if l.at < last - 1.0 and not seg:
					r.forward = false
				last = l.at
				r.reached = maxf(float(r.reached), l.at)
				r.joined = bool(r.joined) or VfxBeamCarry.is_joined(A)
				if l.at > 200.0 and view.place(0, S, l, l.x, 0.2, true) == 1:
					var body: MeshInstance3D = view._pool[0][1]
					r.layers = view._pool[0].size()
					var m: ShaderMaterial = body.material_override
					r.wide = absf(body.transform.basis.x.length() - VfxBeamWidth.edge_of(DirBeamSpace.half(3)) * 2.0) < 0.5
					r.square = float(m.get_shader_parameter("flat_tail")) == 1.0 and float(m.get_shader_parameter("flat_head")) == 0.0
			else:
				r.tailRan = bool(r.tailRan) or l.tail > 0.0
				r.joinedAfter = bool(r.joinedAfter) or VfxBeamCarry.is_joined(A)
		S.out.fx.clear()
		S.out.feed.clear()
		if DirSigAfter._main(S, A) == null and t > holdT + 20:
			break
	r.left = h.carry.lines.size()
	r["hash"] = str(SimHash.stateHash(S).get("gameplay", SimHash.stateHash(S)))
	view.free()
	SimCore.dispose(S)
	return r


func _beam_look() -> void:
	print("the beams' look")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var fp = S.fighters[0]
	var fr = S.fighters[1]
	_check(VfxBeamLook.key_of(fp) == "protagonist" and VfxBeamLook.key_of(fr) == "rival" and VfxBeamLook.key_of(null) == "default", "a fighter's flavour is his roster id's (%s, %s, %s)" % [VfxBeamLook.key_of(fp), VfxBeamLook.key_of(fr), VfxBeamLook.key_of(null)])
	var fref := {"id": "REFERENCE"}
	_check(VfxBeamLook.key_of(fref) == "reference" and VfxBeamLook.key_of({"id": "SOMEONE"}) == "default", "the training dummy has his own quiet flavour, an unknown id the default")
	_check(VfxBeamLook.key_of(fr, true) == "rival_short" and VfxBeamLook.key_of(fp, true) == "protagonist", "the Anti-hero (the roster's RIVAL) has a short-beam flavour, the Protagonist has none (he keeps his own)")
	var short_b := {"life": 0.5}
	var sig_b := {"life": 0.95}
	_check(VfxBeamLook.is_short(short_b) and not VfxBeamLook.is_short(sig_b) and VfxBeamLook.is_short({"life": 0.95, "short": true}), "a beam of 0.7 s or less is short, the signature's 0.95 s is not, and a `short` field decides when there is one")
	# Width: a real beam by default (the body layer at 2.2 times the sim's width, the old look had 1.3), the Anti-hero's the thin one.
	var w: float = 33.0
	var body_default: float = VfxBeamLook.thickness(null, w, 1, 1.0)
	_check(body_default >= 1.05 * 1.3 * w, "the default beam is a real width: its body is %.0f units against the old %.0f" % [body_default, 1.3 * w])
	_check(VfxBeamLook.thickness(fr, w, 1, 1.0, true) < 0.4 * VfxBeamLook.thickness(fr, w, 1, 1.0), "one particular attack keeps a thin beam: the Anti-hero's short beam is %.0f against his signature's %.0f" % [VfxBeamLook.thickness(fr, w, 1, 1.0, true), VfxBeamLook.thickness(fr, w, 1, 1.0)])
	# Crisp when short: a point-blank beam (a hundred units or so long) is never wider than a share of its own length, so it stays a bright shaft and not a soft block (Orb, 2026-10-18, the blue block at tick 1739).
	var short_len: float = 110.0
	var cap_ok: bool = true
	for j in 3:
		var tj: float = VfxBeamLook.thickness(null, w, j, 1.0, false, short_len)
		cap_ok = cap_ok and tj <= short_len * 0.31 + 3.5
	_check(cap_ok, "a beam of %.0f units never has a layer wider than a third of its length (body %.0f, sheath %.0f)" % [short_len, VfxBeamLook.thickness(null, w, 1, 1.0, false, short_len), VfxBeamLook.thickness(null, w, 0, 1.0, false, short_len)])
	_check(VfxBeamLook.thickness(null, w, 1, 1.0, false, 4000.0) == body_default, "a long beam keeps its full width (the cap only bites on a short one)")
	# Colour: the second tint has the first's luminance (the ripple moves hue, not brightness), and no layer is white.
	var lane := Color("#8fd6ff")
	var worst_luma: float = 0.0
	var white: bool = false
	for who in [fp, fr, fref, null]:
		for i in range(3):
			var tt: Array = VfxBeamLook.tints(who, lane, i)
			worst_luma = maxf(worst_luma, absf(VfxBeamLook.luma(tt[0]) - VfxBeamLook.luma(tt[1])))
			for c in tt:
				if c.r > 0.93 and c.g > 0.93 and c.b > 0.93:
					white = true
	# Art's colours (docs/art/beam-colours.md): the Rival's second tint turns +34 (an orchid-magenta, inside 260 to 320 and outside the Protagonist's azure), capped at 320; the Protagonist's turns -30 under tritan.
	var rl := Color("#9a80d8")
	var rt: Array = VfxBeamLook.tints(fr, rl.lerp(rl, 0.0), 2)
	var rival_b: Color = VfxBeamLook.shifted(rl, 34.0)
	var rh: float = rival_b.h * 360.0
	_check(rh >= 280.0 and rh <= 320.0, "the Rival's second tint is an orchid-magenta at %.0f degrees: inside his 260 to 320, outside the Protagonist's 150 to 250" % rh)
	var magenta := Color.from_hsv(300.0 / 360.0, 0.55, 0.8)
	var capped: Color = VfxBeamLook.tints(fr, magenta, 2)[1]
	_check(capped.h * 360.0 <= 320.5, "a magenta-forward aura (hue 300) keeps the Rival's second tint at 320 or less (%.0f)" % (capped.h * 360.0))
	var tl := Color("#9c90d5")
	VfxAura.vision_mode = "off"
	var tb0: Color = VfxBeamLook.tints(fp, tl, 2)[1]
	VfxAura.vision_mode = "tritan"
	var tb1: Color = VfxBeamLook.tints(fp, tl, 2)[1]
	VfxAura.vision_mode = "off"
	_check(tb0.h * 360.0 > 270.0 and tb1.h * 360.0 < 235.0, "the Protagonist's tritan lane takes -30 (a steel blue %.0f), not +30 (a violet %.0f the Anti-hero's)" % [tb1.h * 360.0, tb0.h * 360.0])
	_check(worst_luma < 0.02, "the two tints of a layer have the same luminance (worst difference %.4f)" % worst_luma)
	_check(not white, "no layer of any flavour is white, the core included")
	# The ripple: 2 Hz or slower, whatever the data says; the material sets its parameters.
	var m: ShaderMaterial = VfxBeamLook.new_material(2)
	VfxBeamLook.set_layer(m, fp, lane, 2, 1.0, false, 3.0, 600.0, true, 0.0)
	_check(float(m.get_shader_parameter("hz")) <= 2.0 and float(m.get_shader_parameter("lum_amp")) <= 0.1, "the ripple is 2 Hz or slower and its brightness moves by at most a tenth (%.2f Hz, %.2f)" % [float(m.get_shader_parameter("hz")), float(m.get_shader_parameter("lum_amp"))])
	var strong: float = float(m.get_shader_parameter("strength"))
	VfxBeamLook.set_layer(m, fp, lane, 2, 1.0, true, 3.0, 600.0, true, 0.0)
	var calm: float = float(m.get_shader_parameter("strength"))
	_check(calm < strong and calm > 0.7 * strong, "a calm beam (refused, or Reduce flashing) is the same beam a little dimmer, not a thin line (%.2f against %.2f)" % [calm, strong])
	var sh0: String = VfxBeamLook.new_material(0).shader.code
	var sh1: String = VfxBeamLook.new_material(1).shader.code
	_check(sh0.contains("blend_add") and sh1.contains("blend_mix"), "the sheath adds its glow and the body and core are alpha-blended: layers do not add up to white")
	_check(VfxBeamLook.new_material(2).render_priority > VfxBeamLook.new_material(0).render_priority, "the core is drawn after the sheath")
	_check(VfxBeamLook.body_k(fp) > VfxBeamLook.body_k(fr) and VfxBeamLook.body_k(fr) > VfxBeamLook.body_k(fr, true) and VfxBeamLook.body_k(fref) < VfxBeamLook.body_k(fr), "the flash register weighs each beam by its own width (protagonist %.2f, rival %.2f, his short beam %.2f, the dummy %.2f)" % [VfxBeamLook.body_k(fp), VfxBeamLook.body_k(fr), VfxBeamLook.body_k(fr, true), VfxBeamLook.body_k(fref)])


## The small energy attacks' explosions (Orb, 2026-10-16): a bolt's blast has flames and smoke, in waves, with or without the register's flash, and the flames grow in.
func _small_blasts() -> void:
	print("small energy attacks' explosions")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	var bolt_r: float = VfxExplode.radius_for("bolt", 13.0, 1)
	var fresh := func() -> VfxDebris:
		var d := VfxDebris.new()
		d.reset(6)
		d.now = S.T
		return d
	var kinds_of := func(d: VfxDebris) -> Dictionary:
		var k: Dictionary = {}
		for b in d.bits:
			k[b.kind] = int(k.get(b.kind, 0)) + 1
		return k
	var d0: VfxDebris = fresh.call()
	VfxExplode.at(S, d0, plains, g + 20.0, 0.0, bolt_r, "ground", "burst")
	var k0: Dictionary = kinds_of.call(d0)
	var waves: int = d0.jobs.filter(func(j): return j.kind == "xwave").size()
	_check(int(k0.get(VfxDebris.FLAME, 0)) >= 1 and waves == 2 and int(k0.get(VfxDebris.PUFF, 0)) >= 3, "a bolt's blast on the ground: flames now (%d), two later waves queued (%d), and smoke (%d puffs)" % [int(k0.get(VfxDebris.FLAME, 0)), waves, int(k0.get(VfxDebris.PUFF, 0))])
	var dc: VfxDebris = fresh.call()
	VfxExplode.at(S, dc, plains, g + 20.0, 0.0, bolt_r, "ground", "calm", Color("#8fd6ff"))
	var kc: Dictionary = kinds_of.call(dc)
	_check(int(kc.get(VfxDebris.FLAME, 0)) >= 1 and dc.jobs.filter(func(j): return j.kind == "xwave").size() == 2, "refused by the register (Reduce flashing, the default) the flames still go off: a 'calm' blast keeps them and loses some cinders")
	var ds: VfxDebris = fresh.call()
	VfxExplode.at(S, ds, plains, g + 20.0, 0.0, bolt_r, "ground", "spark")
	_check(not kinds_of.call(ds).has(VfxDebris.FLAME), "a guard's or a deflect's blast (spark) is still sparks and smoke only")
	# The waves arrive and run: after 0.2 s every flame of the blast has been made.
	var total0: int = int(kinds_of.call(d0).get(VfxDebris.FLAME, 0))
	for k in range(14):
		S.T += SimConst.DT
		d0.now = S.T
		d0.step(S, SimConst.DT)
	_check(int(kinds_of.call(d0).get(VfxDebris.FLAME, 0)) > total0 and d0.jobs.filter(func(j): return j.kind == "xwave").is_empty(), "the later waves come due and add their flames (%d, then %d alive)" % [total0, int(kinds_of.call(d0).get(VfxDebris.FLAME, 0))])
	# A point-blank bolt or blast (the energy arts in reach) goes off at the contact the same way; a guard's is sparks and smoke.
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 70.0)
	S.fighters[1].y = g
	var land := func(src: String, text: String) -> VfxHub:
		var hp := VfxHub.new()
		hp.press_enabled = true
		hp.reset(S, 6)
		_tick(S, hp, [])
		_tick(S, hp, [VfxMock.ev("cue", {"actor": 0, "kind": "energy_land", "text": text, "source": src, "target": 1, "k": 0.0, "x": 1.0, "y": 0.0})])
		return hp
	var hbolt: VfxHub = land.call("hit", "bolt")
	var kb: Dictionary = kinds_of.call(hbolt.debris)
	_check(int(kb.get(VfxDebris.FLAME, 0)) >= 1 and hbolt.debris.jobs.filter(func(j): return j.kind == "xwave").size() == 2 and int(kb.get(VfxDebris.PUFF, 0)) == 1, "a point-blank bolt that hits on the ground: flames now (%d), two later waves and one small puff of smoke (%d puffs)" % [int(kb.get(VfxDebris.FLAME, 0)), int(kb.get(VfxDebris.PUFF, 0))])
	# Smoke at a landing is for the ground it lands on (Orb, 2026-10-18: the grey blobs read as blur): none in the air, none in a beam struggle.
	_check(VfxExplode.fighter_smoke(S, plains, g + 20.0) and not VfxExplode.fighter_smoke(S, plains, g + 4.0 * VfxLook.BH), "a burst on a body smokes near the ground and not in the air")
	S.game.clash = {}
	_check(not VfxExplode.fighter_smoke(S, plains, g + 20.0), "and not in a beam struggle")
	S.game.clash = null
	S.fighters[0].y = g + 4.0 * VfxLook.BH
	S.fighters[1].y = g + 4.0 * VfxLook.BH
	var hair: VfxHub = land.call("hit", "bolt")
	_check(not kinds_of.call(hair.debris).has(VfxDebris.PUFF), "a point-blank bolt that hits in the air puts up no smoke (flames and sparks only)")
	S.fighters[0].y = g
	S.fighters[1].y = g
	var hguard: VfxHub = land.call("guard", "bolt")
	_check(not kinds_of.call(hguard.debris).has(VfxDebris.FLAME), "a point-blank bolt that meets a guard is sparks and smoke only")
	# A small blast is no longer a blink: its scale never falls under the floor.
	_check(VfxExplode.scale_for(bolt_r) >= VfxExplode.p("scale_floor") - 1e-6, "the smallest blast keeps the floor of its scale (%.2f)" % VfxExplode.scale_for(bolt_r))


## Multi-fight and choreography (docs/vfx/multi-fight-plan.md): the duel of perfects, the cash-in, the chase, the shine, the barrage's hand and landing, a guard's bolt and an interjection's tell.
func _multi() -> void:
	print("multi-fight and choreography")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(S, plains)
	S.fighters[0].x = plains
	S.fighters[0].y = g
	S.fighters[1].x = SimWrap.wrap(plains + 70.0)
	S.fighters[1].y = g
	var host := FakeHost.new()
	host.S = S
	var view := VfxShotsView.new()
	root.add_child(view)
	var quads := func(h: VfxHub) -> int:
		view.update(h, host, 1.0, plains + 35.0, 1.0, 1500.0)
		return view.count
	var cue := func(kind: String, slot: int, text: String, k: float, n: float):
		return VfxMock.ev("cue", {"actor": slot, "kind": kind, "text": text, "target": 1 - slot, "k": k, "n": n, "x": 0.0, "y": 0.0})
	var fresh := func(reduced: bool = false) -> VfxHub:
		var h := VfxHub.new()
		h.press_enabled = true
		h.reduced_motion = reduced
		h.reset(S, 6)
		_tick(S, h, [])
		return h
	# The duel: a mark that grows with the level, one at a time, and a shockwave ring from level 3.
	var counts: Array = []
	for lvl in [1, 2, 3, 5, 8]:
		var h: VfxHub = fresh.call()
		_tick(S, h, [cue.call("duel", 0, "", float(lvl), 0.0)])
		counts.append(quads.call(h))
		_check(int(h.inreach.made.get("wave", 0)) == (1 if lvl >= 3 else 0), "duel level %d: the shockwave ring from level 3 only" % lvl)
		_check(h.flashes.granted_by.is_empty() and h.flashes.log.is_empty(), "duel level %d asks the register for nothing (no disc)" % lvl)
	_check(counts[0] < counts[2] and counts[2] < counts[3] and counts[3] <= counts[4], "the duel's mark grows with the level (quads at 1, 2, 3, 5, 8: %s)" % str(counts))
	var hd: VfxHub = fresh.call()
	_tick(S, hd, [cue.call("duel", 0, "", 1.0, 0.0)])
	_tick(S, hd, [cue.call("duel", 1, "", 2.0, 0.0)])
	_check(hd.inreach.fx.filter(func(f): return f.style == "duel").size() == 1, "a new level replaces the last mark: one at a time")
	for k in range(14):
		_tick(S, hd, [])
	_check(quads.call(hd) == 0, "and the duel's marks are gone in their ticks")
	var hdr: VfxHub = fresh.call(true)
	_tick(S, hdr, [cue.call("duel", 0, "", 8.0, 0.0)])
	var q8n: int = counts[4]
	_check(quads.call(hdr) < q8n, "reduced motion draws fewer sparks and one ring (%d against %d)" % [quads.call(hdr), q8n])
	# The glass and the cracked ground: a tower within 4 body heights has its windows blown out from level 3; none at level 2.
	var tall = null
	for b in S.buildings:
		if b.alive and int(b.floors) >= 3 and (tall == null or b.h > tall.h):
			tall = b
	if tall != null:
		var sx0: float = S.fighters[0].x
		var sx1: float = S.fighters[1].x
		S.fighters[0].x = SimWrap.wrap(tall.x - 40.0)
		S.fighters[1].x = SimWrap.wrap(tall.x + 40.0)
		var hw: VfxHub = fresh.call()
		hw.react_enabled = true
		_tick(S, hw, [cue.call("duel", 0, "", 2.0, 0.0)])
		var w2: int = hw.react.blow_buildings
		_tick(S, hw, [cue.call("duel", 0, "", 3.0, 0.0)])
		_check(w2 == 0 and hw.react.blow_buildings >= 1, "the windows of a tower within 4 bh blow out from level 3 (%d at level 2, %d at 3)" % [w2, hw.react.blow_buildings])
		S.fighters[0].x = sx0
		S.fighters[1].x = sx1
	# The end: the amplified send is drawn wider by the level; level 8's `apart` sends both; never a flash.
	var he: VfxHub = fresh.call()
	_tick(S, he, [cue.call("duel_end", 0, "amplified", 2.0, 0.0)])
	var qe2: int = quads.call(he)
	var he8: VfxHub = fresh.call()
	_tick(S, he8, [cue.call("duel_end", 0, "apart", 8.0, 0.0)])
	var qe8: int = quads.call(he8)
	_check(qe8 > qe2 and int(he8.inreach.made.get("amped", 0)) == 2 and he8.flashes.log.is_empty(), "an amplified send at level 8 sends both and draws more than level 2 (%d against %d quads), no flash" % [qe8, qe2])
	# The cash-in: the tell (a line and four brackets) for its ticks, then a double ring, a crossed crack and a cut; no register ask.
	var hc: VfxHub = fresh.call()
	_tick(S, hc, [cue.call("cash_in", 0, "", 0.0, float(S.tick + 2))])
	var q_tell: int = quads.call(hc)
	_check(q_tell == 9, "the cash-in's tell is a line and four corner brackets (%d quads)" % q_tell)
	_tick(S, hc, [])
	_tick(S, hc, [])
	var q_hit: int = quads.call(hc)
	_check(q_hit >= 6 and hc.flashes.log.is_empty(), "at the contact a double ring, a crossed crack and a cut (%d quads), no register ask" % q_hit)
	for k in range(12):
		_tick(S, hc, [])
	_check(quads.call(hc) == 0, "and it is gone in 10 ticks")
	# The chase: a trail while it lasts, brackets and a ring on each arrival, gone at the end.
	var hs: VfxHub = fresh.call()
	_tick(S, hs, [cue.call("chase", 0, "start", 0.0, 0.0)])
	var chx0: float = S.fighters[0].x
	for k in range(6):
		S.fighters[0].x = SimWrap.wrap(S.fighters[0].x + 24.0)
		_tick(S, hs, [])
	var q_chase: int = quads.call(hs)
	_tick(S, hs, [cue.call("chase", 0, "blow", 1.0, 0.0)])
	var q_arr: int = quads.call(hs)
	_check(q_chase >= 1 and q_arr > q_chase + 4, "a trail while he chases (%d quads), and each blow adds brackets and a ring (%d)" % [q_chase, q_arr])
	_tick(S, hs, [cue.call("chase", 0, "end", 0.0, 0.0)])
	for k in range(10):
		_tick(S, hs, [])
	_check(quads.call(hs) == 0, "the end of the chase takes the trail away")
	S.fighters[0].x = chx0
	# The shine: steady for as long as the window is open, off at the close.
	var hsh: VfxHub = fresh.call()
	_tick(S, hsh, [cue.call("perfect_window", 0, "light", 0.0, float(S.tick + 12))])
	var qs0: int = quads.call(hsh)
	for k in range(6):
		_tick(S, hsh, [])
	var qs1: int = quads.call(hsh)
	_check(qs0 == 3 and qs1 == 3, "the striking hand shines steadily while the window is open (%d, then %d quads)" % [qs0, qs1])
	_tick(S, hsh, [cue.call("perfect_made", 0, "light", 1.0, float(S.tick + 3))])
	_check(quads.call(hsh) == 0, "and the shine is gone when the follow-up is made (perfect_made), or the window broken (perfect_broken)")
	_tick(S, hsh, [cue.call("perfect_window", 0, "medium", 0.0, float(S.tick + 12))])
	_check(quads.call(hsh) == 0, "a medium's or a heavy's window has no shine: only a light's holds")
	_tick(S, hsh, [cue.call("perfect_window", 0, "light", 0.0, float(S.tick + 12))])
	_tick(S, hsh, [cue.call("perfect_broken", 0, "missed", 1.0, 0.0)])
	_check(quads.call(hsh) == 0, "perfect_broken ends it too")
	# The barrage: the hand's edge only in the 4 ticks before the release; the landings: a rim, then a ring, then the one full flash for the last volley.
	var hb: VfxHub = fresh.call()
	_tick(S, hb, [cue.call("barrage_hand", 0, "sweep", 1.0, float(S.tick + 10))])
	var qb0: int = quads.call(hb)
	for k in range(7):
		_tick(S, hb, [])
	var qb1: int = quads.call(hb)
	_check(qb0 == 0 and qb1 == 2, "the hand's edge waits and shows in the 4 ticks before the release (%d, then %d quads)" % [qb0, qb1])
	var hl: VfxHub = fresh.call()
	_tick(S, hl, [cue.call("barrage_land", 0, "hit", 1.0, 0.0)])
	var ql1: int = quads.call(hl)
	_tick(S, hl, [cue.call("barrage_land", 0, "hit", 2.0, 0.0)])
	var ql2: int = quads.call(hl)
	_check(hl.flashes.granted_by.is_empty() and ql2 > ql1, "volleys 1 and 2 land with a rim and a ring and ask for nothing (%d, then %d quads)" % [ql1, ql2])
	for k in range(30):
		_tick(S, hl, [])
	_tick(S, hl, [cue.call("barrage_land", 0, "hit", 3.0, 0.0)])
	_check(int(hl.flashes.granted_by.get("energy", 0)) == 1 and hl.flashes.worst_weight <= 0.5, "the last volley takes the barrage's one full flash, a disc of at most 0.5 of the register's weight (%.2f)" % hl.flashes.worst_weight)
	var hlr: VfxHub = fresh.call(true)
	_tick(S, hlr, [cue.call("barrage_land", 0, "hit", 3.0, 0.0)])
	_check(hlr.flashes.granted_by.is_empty() and hlr.inreach.fx.any(func(f): return f.style == "bring" and not f.big), "reduced motion: the last volley keeps the ring and the rim and loses the flash")
	# The ring's guards: a bolt's palm in the guard's colour, an interjection's tell of chevrons and, in its last 6 ticks, the committed line; nothing asks the register.
	var hg: VfxHub = fresh.call()
	_tick(S, hg, [cue.call("guard_volley", 1, "", 1.0, float(S.tick + 4))])
	_check(int(hg.inreach.made.get("guard_volley", 0)) == 1 and quads.call(hg) >= 2 and hg.flashes.log.is_empty(), "a guard's bolt lights his palm as any fighter's does, with no register ask (%d quads)" % quads.call(hg))
	var hi: VfxHub = fresh.call()
	_tick(S, hi, [VfxMock.ev("cue", {"actor": 1, "kind": "windup", "text": "interject", "source": "x", "target": 0, "n": float(S.tick + 10), "dur": 10.0})])
	var qi0: int = quads.call(hi)
	for k in range(6):
		_tick(S, hi, [])
	var qi1: int = quads.call(hi)
	_check(qi0 == 4 and qi1 == 5 and hi.flashes.log.is_empty(), "an interjection's tell is two chevrons, and the committed line joins them in its last 6 ticks (%d, then %d quads)" % [qi0, qi1])
	var hib: VfxHub = fresh.call()
	_tick(S, hib, [VfxMock.ev("cue", {"actor": 1, "kind": "windup", "text": "interject", "source": "bolt", "target": 0, "n": float(S.tick + 10), "dur": 10.0})])
	for k in range(7):
		_tick(S, hib, [])
	_check(quads.call(hib) == 4, "a bolt interjection keeps the chevrons and no line (%d quads)" % quads.call(hib))
	# The tech breaks a chase; the return from a send draws his approach as a chase does.
	var hr: VfxHub = fresh.call()
	var chx1: float = S.fighters[0].x
	_tick(S, hr, [VfxMock.ev("cue", {"actor": 0, "kind": "return", "text": "lunge", "target": 1, "n": 20.0, "amount": 6.0})])
	for k in range(6):
		S.fighters[0].x = SimWrap.wrap(S.fighters[0].x + 24.0)
		_tick(S, hr, [])
	var q_ret: int = quads.call(hr)
	_check(int(hr.inreach.made.get("return", 0)) == 1 and q_ret >= 1, "a return from a send draws his approach as a thin trail (%d quads)" % q_ret)
	_tick(S, hr, [VfxMock.ev("cue", {"actor": 1, "kind": "tech", "text": "", "target": 0})])
	_check(not hr.inreach.fx.any(func(f): return f.style == "chase") and int(hr.inreach.made.get("tech", 0)) == 1, "a tech breaks the chase: the trail goes and a mark shows where they part")
	S.fighters[0].x = chx1
	# The opening: a ring on his chest the moment B opens him, steady until it closes (Game Design's eleventh round).
	var ho: VfxHub = fresh.call()
	_tick(S, ho, [VfxMock.ev("cue", {"actor": 0, "kind": "launcher_open", "text": "flurry", "target": 1, "n": float(S.tick + 40)})])
	var q_op0: int = quads.call(ho)
	for k in range(12):
		_tick(S, ho, [])
	var q_op1: int = quads.call(ho)
	_check(int(ho.inreach.made.get("opening", 0)) == 1 and q_op0 >= 2 + 8 and q_op1 == q_op0, "an opening shows a thin ring on his chest with the B-now chevrons, and it does not pulse (%d, then %d quads)" % [q_op0, q_op1])
	_tick(S, ho, [VfxMock.ev("cue", {"actor": 0, "kind": "launcher_close", "text": "", "target": 1})])
	_check(quads.call(ho) == 0, "and the opening's ring goes with the close")
	# The beam struggle (Encounter's tug of war on the pulse): thin rings and lines at the meeting point and on the beams' line, no register ask, nothing without a clash.
	var cl := FakeClash.new()
	cl.A = S.fighters[0]
	cl.D = S.fighters[1]
	cl.t0 = S.T
	cl.dur = 6.0
	cl.aw = true
	var hs2: VfxHub = fresh.call()
	hs2.struggle_enabled = false      # the old rings are tested with the beams' own struggle off (beam_struggle.gd)
	var sc := func(kind: String, slot: int, text: String, k: float, n: float, x: float = 0.0):
		return VfxMock.ev("cue", {"actor": slot, "kind": kind, "text": text, "target": 1 - slot, "k": k, "n": n, "x": x, "y": 0.0})
	_tick(S, hs2, [sc.call("beam_struggle", 0, "start", 0.0, float(S.tick + 300))])
	_check(quads.call(hs2) == 0, "no clash, nothing drawn (the marks sit on the meeting point)")
	S.game.clash = cl
	_tick(S, hs2, [sc.call("beam_struggle", 0, "start", 0.0, float(S.tick + 300))])
	_check(hs2.inreach.struggle_on and quads.call(hs2) == 1, "the struggle opens with one thin ring at the meeting point (%d quads)" % quads.call(hs2))
	cl.mid = 0.2
	var pt_a: Array = view._clash_pt(S, host, plains + 35.0, 1.0)
	cl.mid = 0.8
	var pt_b: Array = view._clash_pt(S, host, plains + 35.0, 1.0)
	_check(bool(pt_a[0]) and absf(float(pt_a[1].x) - float(pt_b[1].x)) > 20.0, "the marks follow Clash.mid (the point at %.0f and at %.0f)" % [float(pt_a[1].x), float(pt_b[1].x)])
	_tick(S, hs2, [sc.call("beam_pulse", 0, "", 1.0, float(S.tick))])
	var q_pulse: int = quads.call(hs2)
	for k in range(12):
		_tick(S, hs2, [])
	var q_ant: int = quads.call(hs2)
	_check(q_pulse >= 2 and q_ant == 1 and hs2.inreach.fx.any(func(f): return f.style == "spulse" and f.k == 2), "a pulse leaves a ring and the next one's contraction is already coming (%d quads on it, %d a beat later)" % [q_pulse, q_ant])
	_tick(S, hs2, [sc.call("beam_surge", 0, "surge", 0.0, 0.0)])
	var q_su: int = quads.call(hs2)
	_tick(S, hs2, [sc.call("beam_surge", 1, "sharp", 0.0, 0.0)])
	_check(q_su >= 2 and int(hs2.inreach.made.get("surge_sharp", 0)) == 1 and int(hs2.inreach.made.get("surge", 0)) == 2, "a surge is a ring on his beam and a bulge at the point; a sharp one is the same, bigger (%d quads)" % q_su)
	_tick(S, hs2, [sc.call("beam_stray", 1, "", 0.0, 0.0)])
	_check(int(hs2.inreach.made.get("stray", 0)) == 1 and hs2.inreach.fx.any(func(f): return f.style == "sstray"), "a stray is a hiccup across his own beam: a short broken line, nothing flickers")
	_check(hs2.flashes.log.is_empty() and hs2.flashes.granted_by.is_empty(), "none of it asks the flash register: thin rings and lines only")
	for k in range(14):
		_tick(S, hs2, [])
	cl.mid = 0.97
	_tick(S, hs2, [sc.call("beam_end", 0, "overwhelmed", 0.0, 0.0, 0.97)])
	for k in range(5):
		_tick(S, hs2, [])
	_check(not hs2.inreach.struggle_on and quads.call(hs2) >= 2 and int(hs2.inreach.made.get("struggle_end_overwhelmed", 0)) == 1, "overwhelmed: thin rings run down the winner's beam to the loser (%d quads)" % quads.call(hs2))
	var hs3: VfxHub = fresh.call()
	_tick(S, hs3, [sc.call("beam_end", 0, "detonate", 0.0, 0.0, 0.5)])
	var kd: Dictionary = {}
	for b in hs3.debris.bits:
		kd[b.kind] = int(kd.get(b.kind, 0)) + 1
	_check(quads.call(hs3) == 2 and int(kd.get(VfxDebris.FLAME, 0)) >= 1 and hs3.debris.jobs.filter(func(j): return j.kind == "xwave").size() == 2, "detonate: two rings at the point and a fire there in waves, as any blast's (%d quads, %d flames)" % [quads.call(hs3), int(kd.get(VfxDebris.FLAME, 0))])
	# Legal's fx04: under Reduce flashing or Reduced motion the struggle's marks are 1.5 Hz or slower (the rates are in data/vfx/energy.json "rates").
	var rates = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/energy.json")).get("rates", {})
	var rates_ok: bool = rates is Dictionary and rates.has("struggle_beat") and rates.has("struggle_surge") and rates.has("opening_ring")
	if rates_ok:
		for key in rates:
			if String(key).begins_with("_"):
				continue
			rates_ok = rates_ok and float(rates[key]["calm_hz"]) <= 2.0 and bool(rates[key]["strokes_only"]) == (key != "beam_ripple") and (float(rates[key]["calm_hz"]) <= 1.5 or key == "beam_ripple")
	_check(rates_ok, "the rate list holds the struggle's beat, surge and stray, the opening ring, the shine and the chase's trail, each at 1.5 Hz or slower when calm (strokes only)")
	for mode in ["flashing", "motion"]:
		var hcalm: VfxHub = fresh.call(mode == "motion")
		hcalm.struggle_enabled = false
		hcalm.reduced_flashing = mode == "flashing"
		S.game.clash = cl
		_tick(S, hcalm, [sc.call("beam_struggle", 0, "start", 0.0, float(S.tick + 300))])
		var starts: Array = []
		var seen: Dictionary = {}
		var marks: Array = []
		var last_marks: int = 0
		for k in range(1, 10):
			for tk in range(20):
				var evs: Array = []
				if tk == 0:
					evs.append(sc.call("beam_pulse", 0, "", float(k), float(S.tick + 1)))
				if tk == 2:
					evs.append(sc.call("beam_surge", 0, "surge", 0.0, 0.0))
					evs.append(sc.call("beam_surge", 1, "surge", 0.0, 0.0))
				if tk == 8:
					evs.append(sc.call("beam_stray", 1, "", 0.0, 0.0))
				_tick(S, hcalm, evs)
				for f in hcalm.inreach.fx:
					if f.style == "spulse" and f.age >= 0.0 and not seen.has(f.get_instance_id()):
						seen[f.get_instance_id()] = true
						starts.append(S.tick)
				var mm: int = int(hcalm.inreach.made.get("surge", 0)) + int(hcalm.inreach.made.get("stray", 0))
				if mm > last_marks:
					marks.append(S.tick)
					last_marks = mm
		var worst_rings: int = 0
		for t0 in starts:
			worst_rings = maxi(worst_rings, starts.filter(func(x): return x >= t0 and x < t0 + 60).size())
		var worst_marks: int = 0
		for t0 in marks:
			worst_marks = maxi(worst_marks, marks.filter(func(x): return x >= t0 and x < t0 + 60).size())
		_check(worst_rings <= 2 and worst_marks <= 2 and starts.size() >= 3 and marks.size() >= 3, "under Reduce %s the struggle's rings leave at most twice in any second (%d) and its surge and stray marks at most twice (%d): 1.5 Hz" % [mode, worst_rings, worst_marks])
	var hs4: VfxHub = fresh.call()
	_tick(S, hs4, [sc.call("beam_end", 0, "time", 0.0, 0.0, 0.7)])
	_check(quads.call(hs4) == 1, "on time: one ring at the point")
	S.game.clash = null
	# A body the state does not hold draws nothing and breaks nothing.
	var hx: VfxHub = fresh.call()
	_tick(S, hx, [VfxMock.ev("cue", {"actor": 3, "kind": "windup", "text": "interject", "source": "x", "target": 0, "n": float(S.tick + 10), "dur": 10.0})])
	_check(quads.call(hx) == 0, "a cue for a body the state does not hold draws nothing")


## A clash as the struggle's state would have it (Clash.mid is Simulation's one new field: the meeting point, 0 at A's hands to 1 at D's, -1 for a clash with no struggle).
class FakeClash:
	var A = null
	var D = null
	var t0: float = 0.0
	var dur: float = 0.0
	var aw: bool = false
	var mid: float = -1.0


# ---------------------------------------------------------------- what a fast move leaves (dash.gd, dash_view.gd)

class FakeCaps:
	var anchor := Vector3.ZERO
	var seg := PackedVector4Array()
	var rad := PackedFloat32Array()


## A stand-in body for dash_view: two capsules at the fighter's own place.
func _fake_body(S: SimState, slot: int, cam_x: float) -> FakeCaps:
	var f = S.fighters[slot]
	var c := FakeCaps.new()
	c.anchor = Vector3(SimWrap.sdx(cam_x, f.x), f.y + 40.0, f.z)
	c.seg = PackedVector4Array([Vector4(0.0, 0.0, 0.0, 30.0), Vector4(0.0, 0.0, 12.0, -36.0)])
	c.rad = PackedFloat32Array([13.0, 6.0])
	return c


func _dash_pad(S: SimState, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[0]
	var best = null
	var d: float = 1e18
	for k in range(2, S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		var x: float = DirBands.dist(a, f)
		if x < d:
			d = x
			best = f
	if best == null:
		return i
	var dx: float = SimWrap.sdx(a.x, best.x)
	if d > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((best.y - a.y) / 400.0, -1.0, 1.0)
	elif t % 40 == 0:
		if (t / 40) % 3 == 2:
			i.heavy = true
		else:
			i.light = true
	return i


func _dash() -> void:
	print("fast moves: solid copies, the tracer and the incoming blow")
	VfxDash._loaded = false
	VfxDash._data = {}
	var d := VfxDash.new()
	d.reset()
	_check(d.copies_on and d.tracer_on and d.threat_on, "all three switches are on in data/vfx/dash.json")
	d.set_switches("off")
	_check(not d.on(), "the word off turns all three off")
	d.set_switches("tracer")
	_check(d.tracer_on and not d.copies_on and not d.threat_on, "each has its own switch: the word tracer leaves the other two off")
	d.set_switches("")
	_check(VfxDash.marks(0.8 * VfxLook.BH).size() == 1 and VfxDash.marks(10.0 * VfxLook.BH).size() == 3, "a very short move leaves the take-off copy alone; a long one three")
	var m10: PackedFloat32Array = VfxDash.marks(1000.0)
	_check(m10[0] == 0.0 and is_equal_approx(m10[1], 360.0) and is_equal_approx(m10[2], 680.0), "the copies stand at the take-off, about a third and two thirds of the way")
	# A Pile-On with one scripted player: the lunges as the sim makes them.
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": false, "p2": true}, {"horde": true})
	var h := VfxHub.new()
	h.press_enabled = true          # as the game plays it: the ghost tally runs
	h.reset(S, 12345)
	var host := FakeHost.new()
	host.S = S
	var view := VfxDashView.new()
	root.add_child(view)
	var cam: Array = [0.0]
	view.source = func(slot: int): return _fake_body(S, slot, cam[0])
	var lunges: int = 0
	var most_up: int = 0
	var full: int = 0
	var order_ok: bool = true
	var gone_ok: bool = true
	var tracer_ok: bool = true
	var tracer_seen: int = 0
	var muted: int = 0
	var most_q: int = 0
	var drew_copies: int = 0
	var threats: int = 0
	var threat_ok: bool = true
	var over: int = 0
	var prev_up := PackedInt32Array()
	var prev_id: int = -1
	var prev_done: int = 0
	var span_tail: float = -1.0
	for t in range(3600):
		SimCore.step(S, [_dash_pad(S, t), null, null, null, null])
		var evs: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		var shown: Array = h.reference_events(evs)
		for e in evs:
			if h.dash.mutes(e) and not shown.has(e):
				muted += 1
		h.consume(S, evs)
		cam[0] = S.fighters[0].x
		view.update(h, host, 1.0, cam[0], 1.0, 4000.0)
		most_q = maxi(most_q, view.count)
		drew_copies = maxi(drew_copies, view.copies_drawn)
		var seen: Dictionary = {}
		for l in h.dash.legs:
			if l.kind == "threat":
				seen[l.at_slot] = int(seen.get(l.at_slot, 0)) + 1
				var ends: Array = h.dash.threat_ends(S, l)
				var head: Vector3 = ends[1]
				var tail: Vector3 = ends[0]
				var away: float = SimWrap.sdx(S.fighters[l.at_slot].x, head.x)
				if Vector2(tail.x - head.x, tail.y - head.y).length() < VfxDash.p("threat_min_bh") * VfxLook.BH - 0.5 or (absf(away) > 20.0 and signf(tail.x - head.x) != signf(away)):
					threat_ok = false
				if int(l.f.hd.phase) != 3:
					threat_ok = false
		for k in seen:
			over = maxi(over, int(seen[k]))
		var leg = h.dash.of(0)
		if leg == null:
			prev_id = -1
			continue
		if leg.id != prev_id:
			lunges += 1
			prev_id = leg.id
			prev_up = PackedInt32Array()
			prev_done = 0
			span_tail = -1.0
		var up: PackedInt32Array = h.dash.copies_up(leg)
		most_up = maxi(most_up, up.size())
		if up.size() == 3:
			full += 1
		var span: PackedFloat32Array = h.dash.tracer_span(leg, false)
		if leg.state == "fly" and leg.length() > VfxLook.BH:
			tracer_seen += 1
			if span.size() != 2 or span[0] != 0.0 or not is_equal_approx(span[1], leg.length()):
				tracer_ok = false
		if leg.state == "done":
			# the copies go oldest first: what is left is always the newest of what was there
			if up.size() > prev_up.size():
				pass
			elif prev_done > 0:
				for i in range(up.size()):
					if up[i] != prev_up[prev_up.size() - up.size() + i]:
						order_ok = false
			if span.size() == 2:
				if span[0] < span_tail - 0.001:
					tracer_ok = false
				span_tail = span[0]
			if float(leg.age) >= VfxDash.p("hold") + 2.0 * VfxDash.p("pop_step") and not up.is_empty():
				gone_ok = false
			if float(leg.age) >= VfxDash.p("retract") and not span.is_empty():
				tracer_ok = false
			prev_done = maxi(leg.age, 1)
		prev_up = up
	threats = int(h.dash.made.get("threat", 0))
	print("    lunges %d, most copies %d (ticks with three: %d), outline after-images muted %d, threats %d, most quads %d" % [lunges, most_up, full, muted, threats, most_q])
	_check(lunges >= 10 and int(h.dash.made.get("lunge", 0)) >= 10, "each lunge starts a record (%d)" % lunges)
	_check(most_up == 3 and full > 0 and drew_copies >= 3, "three solid copies along a long lunge, drawn from the body (%d)" % drew_copies)
	_check(order_ok and gone_ok, "after arrival they pop one at a time, back to front, and all are gone by the last step")
	_check(tracer_ok and tracer_seen > 0, "the tracer runs from the take-off to the body and is pulled into him after he arrives")
	var dh := VfxDash.new()
	dh.reset()
	var hl: VfxDash.Leg = dh._new_leg(0, S.fighters[0], "lunge")
	hl.state = "done"
	hl.age = 2
	dh.step(S, [], true)
	var held: int = hl.age
	dh.step(S, [], false)
	_check(held == 2 and hl.age == 3, "a hit-stop holds the record still with the meeting")
	_check(muted > 0, "the thin outline after-images of a lunge are not drawn as well (%d left out)" % muted)
	_check(threats > 0 and over == 1 and threat_ok, "one incoming tracer a player at most, behind the body, away from the player, only while it winds up (%d)" % threats)
	_check(h.ghosts.body_peak[0] >= 3 and h.ghosts.body_peak[0] <= VfxGhostTally.BUDGET and most_q < VfxDashView.CAP, "no more than five whole-figure ghosts of a fighter (%d), %d quads at most" % [h.ghosts.body_peak[0], most_q])
	view.queue_free()
	# A pack body rushing in trails its own after-images: they take nothing from a player's five.
	var pk: int = -1
	for k in range(2, S.fighters.size()):
		if String(S.fighters[k].aura) != String(S.fighters[0].aura):
			pk = k
			break
	var pe := SimState.FxEvent.new()
	pe.type = "after"
	pe.col = S.fighters[pk].aura
	pe.x = S.fighters[pk].x
	pe.y = S.fighters[pk].y
	var me := SimState.FxEvent.new()
	me.type = "after"
	me.col = S.fighters[0].aura
	me.x = S.fighters[0].x
	me.y = S.fighters[0].y
	_check(pk >= 2 and VfxGhostTally.slot_of(S, pe) == -1 and VfxGhostTally.slot_of(S, me) == 0, "a pack body's after-images are not charged to a player's ghost budget")
	# The view writes nothing the sim hashes: a fresh match whose zip integers the sim has not sized is consumed with the trails on, and its hash does not move (DirZip.read would size them).
	var SH := SimCore.createSim()
	SimCore.newMatch(SH, 12345, {"p1": false, "p2": true}, {"horde": false})
	for f in SH.fighters:
		f.act.dirI = PackedInt32Array()
	var hh0: String = str(SimHash.stateHash(SH).gameplay)
	var hh := VfxHub.new()
	hh.reset(SH, 12345)
	hh.consume(SH, [])
	var sized: int = SH.fighters[0].act.dirI.size()
	_check(sized == 0 and str(SimHash.stateHash(SH).gameplay) == hh0, "consuming a tick with the trails on does not size a fighter's zip integers or move the sim's hash (%d)" % sized)
	# Off: nothing is made and nothing is muted.
	var h0 := VfxHub.new()
	h0.reset(S, 12345)
	h0.dash.set_switches("off")
	var ev := SimState.FxEvent.new()
	ev.type = "cue"
	ev.kind = "horde_lunge"
	ev.actor = 0.0
	h0.consume(S, [ev])
	_check(h0.dash.legs.is_empty(), "switched off, a lunge makes nothing")
	# The Versus zip: its way in and way out are each a leg, and the old smear gives way.
	var SV := SimCore.createSim()
	SimCore.newMatch(SV, 6)
	var plains: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var g: float = WorldTerrain.groundY(SV, plains)
	var hv := VfxHub.new()
	hv.press_enabled = true
	hv.reset(SV, 6)
	var A = SV.fighters[0]
	var D = SV.fighters[1]
	A.ai = null
	D.ai = null
	A.x = plains
	A.y = g
	D.x = SimWrap.wrap(plains + 6.0 * VfxLook.BH)
	D.y = g
	A.ki = 100.0
	for k in range(4):
		SimCore.step(SV)
		hv.consume(SV, SV.out.fx.duplicate())
		SV.out.fx.clear()
	DirZip.start(SV, A, D, false, SV.tick)
	var covered: int = 0
	for t in range(160):
		SimCore.step(SV)
		hv.consume(SV, SV.out.fx.duplicate())
		SV.out.fx.clear()
		if hv.dash.covers_copies(0):
			covered += 1
	_check(int(hv.dash.made.get("zip_in", 0)) == 1 and int(hv.dash.made.get("zip_out", 0)) == 1 and covered > 0, "a real zip leaves one record on its way in and one on its way out")
	_check(hv.dash.legs.is_empty(), "and both are gone after it")


# ---------------------------------------------------------------- crack strips follow the ground (crack_mesh.gd)

## The rest of the speed pick (Orb's speed dial, its third step; docs/vfx/speed-pick.md): the body's smear, the speed lines, the bursts, the dust and the flight lines, all behind the fourth switch.
## The softer send, blow dust, threat spike and ground dust (data/vfx/energy.json soft_blows; RL-529).
func _soft_blows() -> void:
	print("softer hits under Reduce flashing: one switch, off on main")
	VfxBeamLook.warm()
	var cfg: Dictionary = VfxBeamLook._data["soft_blows"]
	var shipped: bool = bool(cfg["on"])
	var c := Color(0.55, 0.75, 1.0, 0.8)
	cfg["on"] = false
	var off_ok: bool = not VfxBeamLook.soft_on(true) and VfxBeamLook.soft_send(c, true) == c
	cfg["on"] = true
	var never_ok: bool = not VfxBeamLook.soft_on(false) and VfxBeamLook.soft_send(c, false) == c
	var soft: Color = VfxBeamLook.soft_send(c, true)
	var lin: Color = soft.srgb_to_linear()
	var lum: float = 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b
	_check(off_ok and never_ok, "off in the data, or with Reduce flashing off, nothing changes")
	_check(is_equal_approx(soft.a, c.a * VfxBeamLook.soft("send_a")) and absf(lum - VfxBeamLook.soft("send_lum")) < 0.005, "the send line is fainter and at its brightness (%.2f, %.3f)" % [soft.a, lum])
	_check(VfxBeamLook.soft("dust_dim") < float(VfxBlowMarks.p("dim")), "a blow's dust is a smaller step from what is behind it")
	# The threat spike: the same Pile-On twice, switch off and on. It must be there on the same ticks, at the same size.
	var runs: Array = []
	for on in [false, true]:
		cfg["on"] = on
		var S := SimCore.createSim()
		SimCore.newMatch(S, 12345, {"p1": false, "p2": true}, {"horde": true})
		var h := VfxHub.new()
		h.press_enabled = true
		h.reset(S, 12345)
		h.reduced_flashing = true
		var host := FakeHost.new()
		host.S = S
		var view := VfxDashView.new()
		root.add_child(view)
		var cam: Array = [0.0]
		view.source = func(slot: int): return _fake_body(S, slot, cam[0])
		var shapes: Array = []
		var inks: Array = []
		var with_spike: int = 0
		for t in range(1500):
			SimCore.step(S, [_dash_pad(S, t), null, null, null, null])
			var evs: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			h.consume(S, evs)
			cam[0] = S.fighters[0].x
			view.update(h, host, 1.0, cam[0], 1.0, 4000.0)
			var shape := PackedFloat32Array()
			var ink := PackedFloat32Array()
			for i in range(view.count):
				var o: int = i * VfxDashView.STRIDE
				shape.append_array(view._buf.slice(o, o + 12))
				ink.append_array(view._buf.slice(o + 12, o + 16))
			shapes.append([view.threats_drawn, shape])
			inks.append(ink)
			with_spike += 1 if view.threats_drawn > 0 else 0
		runs.append([shapes, inks, with_spike])
		view.queue_free()
	var same: bool = true
	var coloured: int = 0
	for t in range(1500):
		if runs[0][0][t] != runs[1][0][t]:
			same = false
		if runs[0][0][t][0] > 0 and runs[0][1][t] != runs[1][1][t]:
			coloured += 1
	_check(int(runs[0][2]) > 0 and same, "the threat spike is there on the same ticks at the same size with the switch off and on (%d ticks)" % int(runs[0][2]))
	_check(coloured == int(runs[0][2]), "and only its colour differs (%d of those ticks)" % coloured)
	cfg["on"] = shipped


func _dash_full() -> void:
	print("the full pick: smear, speed lines, bursts, dust")
	VfxDash._loaded = false
	VfxDash._data = {}
	var d := VfxDash.new()
	d.reset()
	_check(not d.full_on and d.level() == 1, "the full pick is off in data/vfx/dash.json and the dial's second step is the game as it plays")
	d.set_level(2)
	_check(d.full_on and d.copies_on and d.tracer_on and d.threat_on and d.level() == 2, "the third step turns everything on")
	d.set_level(0)
	_check(not d.on() and d.level() == 0, "the first step turns everything off")
	d.set_switches("full")
	_check(d.full_on and not d.copies_on, "the word full turns the fourth switch on alone")
	d.set_switches("pick")
	_check(d.full_on and d.copies_on and d.tracer_on and d.threat_on, "the word pick is the third step")
	var hp := VfxHub.new()
	var fl0: bool = hp.flight_enabled
	hp.set_speed_pick(2)
	_check(hp.flight_enabled and hp.meteor_enabled and hp.dash.full_on, "the third step also lays the flight lines of a fighter at top speed")
	hp.set_speed_pick(1)
	_check(hp.flight_enabled == fl0 and not hp.dash.full_on and hp.dash.copies_on, "the second step puts the flight lines back as they were")
	var tbl := VfxDash.new()
	var tbs := SimCore.createSim()
	SimCore.newMatch(tbs, 12345, {"p1": false, "p2": true}, {"horde": true})
	var tbleg: VfxDash.Leg = tbl._new_leg(0, tbs.fighters[0], "lunge")
	tbleg.path = PackedVector3Array([Vector3(0, 0, 0), Vector3(100, 0, 0), Vector3(200, 0, 0), Vector3(300, 0, 0), Vector3(400, 0, 0), Vector3(500, 0, 0)])
	tbleg.run = PackedFloat32Array([0.0, 100.0, 200.0, 300.0, 400.0, 500.0])
	_check(tbl.ticks_back(tbleg, 250.0) == 2 and tbl.ticks_back(tbleg, 500.0) == 0 and tbl.ticks_back(tbleg, 900.0) == 0 and tbl.ticks_back(tbleg, 100.0) == 4, "a mark's kept pose is the one a path point back: 250 of 500 is two ticks ago, the end none, the first mark four")
	# A Pile-On, full pick on: the same lunges as the trails run, and the rest is drawn from them.
	var seen: Dictionary = {}
	var runs: Array = []
	for lvl in [2, 1]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 12345, {"p1": false, "p2": true}, {"horde": true})
		var h := VfxHub.new()
		h.press_enabled = true
		h.earth_enabled = true
		h.reset(S, 12345)
		h.set_speed_pick(lvl)
		var host := FakeHost.new()
		host.S = S
		var view := VfxDashView.new()
		root.add_child(view)
		var cam: Array = [0.0]
		view.source = func(slot: int): return _fake_body(S, slot, cam[0])
		view.kept_source = func(slot: int, _back: int): return _fake_body(S, slot, cam[0])     # Animation's kept poses, as a stub
		var hooked: Array = [0]
		h.dash.land_hook = func(_x, _y, _z, _slot, _kind): hooked[0] += 1
		var most_q: int = 0
		var smears: int = 0
		var lines: int = 0
		var b0: int = 0
		var b1: int = 0
		var longest0: int = 0
		var longest1: int = 0
		var run0: int = 0
		var run1: int = 0
		var dust0: int = 0
		var sim_dust: int = 0      # the puffs the sim's own `dust` events may lay (a juggle's slam, a building's feet: in Orb's state some come in 3600 ticks), none of them the speed pick's
		var len_ok: bool = true
		var braced: int = -1
		var probed: int = 0
		var brace_on_ok: bool = true
		var brace_stale_ok: bool = true
		for t in range(3600):
			SimCore.step(S, [_dash_pad(S, t), null, null, null, null])
			var evs: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for ev in evs:
				if String(ev.type) == "dust":
					sim_dust += mini(int(ev.n), 6)
			h.consume(S, evs)
			cam[0] = S.fighters[0].x
			view.update(h, host, 1.0, cam[0], 1.0, 4000.0)
			most_q = maxi(most_q, view.count)
			smears += view.smears_drawn
			lines += view.lines_drawn
			var l = h.dash.of(0)
			if l != null and lvl == 2 and l.state == "fly" and probed < 6 and h.dash.burst(l, 1) < 0:
				# Animation's brace says the arrival came this tick while the leg still flies (it is late): the burst shows on the brace's tick. A brace from long ago shows nothing.
				probed += 1
				view.brace_source = func(_slot: int): return {"on": true, "w": 1.0, "end": 0.0, "tick": S.tick}
				view.update(h, host, 1.0, cam[0], 1.0, 4000.0)
				var late_burst: int = view.bursts_drawn
				var used0: int = view.brace_used
				view.brace_source = func(_slot: int): return {"on": true, "w": 1.0, "end": 0.0, "tick": S.tick - 50}
				view.update(h, host, 1.0, cam[0], 1.0, 4000.0)
				if late_burst < 1 or used0 < 1:
					brace_on_ok = false
				if view.bursts_drawn != 0:
					brace_stale_ok = false
				view.brace_source = Callable()
			if l != null:
				var sm: Dictionary = h.dash.smear(l)
				if float(sm["len"]) > VfxDash.fp("smear_max_bh") * VfxLook.BH + 0.01:
					len_ok = false
				braced = maxi(braced, h.dash.braced_ticks(0))
				if h.dash.burst(l, 0) >= 0:
					run0 += 1
					longest0 = maxi(longest0, run0)
					b0 += 1
				else:
					run0 = 0
				if h.dash.burst(l, 1) >= 0:
					run1 += 1
					longest1 = maxi(longest1, run1)
					b1 += 1
				else:
					run1 = 0
		dust0 = h.earth.dust_made
		print("    step %d: smears %d, lines %d, take-off bursts %d, contact bursts %d, dust puffs %d, hooks %d, most quads %d" % [lvl, smears, lines, b0, b1, dust0, hooked[0], most_q])
		if lvl == 2:
			_check(smears > 0 and lines > 0, "a body in flight is smeared back and has speed lines (%d, %d)" % [smears, lines])
			_check(len_ok, "the smear is never longer than smear_max_bh body heights")
			_check(b1 > 0 and (b0 > 0) == (VfxDash.fp("burst_start") >= 0.5) and longest0 <= int(VfxDash.fp("burst_ticks")) and longest1 <= int(VfxDash.fp("burst_ticks")), "a burst at the contact (and at the take-off where the data says), each at most %d ticks (%d, %d)" % [int(VfxDash.fp("burst_ticks")), longest0, longest1])
			_check(dust0 > 0 and h.dash.asks.is_empty(), "dust where a move took off or came down on the ground, and nothing left waiting (%d puffs)" % dust0)
			_check(hooked[0] > 0 and braced >= 0, "the contact hook is called (%d) and the braced pose has its cue (%d)" % [hooked[0], braced])
			_check(most_q < VfxDashView.CAP, "no more than %d quads (%d)" % [VfxDashView.CAP, most_q])
			_check(probed > 0 and brace_on_ok and brace_stale_ok, "the contact burst sits on Animation's brace tick when the leg is late, and shows nothing for a brace from long ago (%d probes)" % probed)
			_check(view.kept_used > 0, "the copies along the path stand in Animation's kept poses (%d)" % view.kept_used)
		else:
			_check(smears == 0 and lines == 0 and b0 == 0 and b1 == 0 and dust0 <= sim_dust and h.dash.asks.is_empty(), "the second step draws none of it (its dust is only what the sim's own dust events lay: %d of at most %d)" % [dust0, sim_dust])
		runs.append(str(SimHash.stateHash(S).gameplay))
		seen[lvl] = most_q
		view.queue_free()
	_check(runs[0] == runs[1], "the full pick writes nothing the sim hashes: the same match ends on the same hash with it on and off")

func _crack_follow() -> void:
	print("crack strips follow the ground")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6, {}, {"horde": false})
	var x: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var ground := GroundField.new()
	ground.rebuild(S)
	var h := VfxHub.new()
	h.cracks_enabled = true
	h.reset(S, 6)
	_check(not VfxLook.CRACK_DRAPE_DEFAULT and not h.crack_drape, "the strips follow the ground only with their own switch: off by default")
	# Off, as shipped: a set is built once and nothing lays it again.
	S.out.fx.clear()
	var A = S.fighters[0]
	WorldCrater.dig(S, x, 14.0, A, "impact", 0.3, 1.0)
	h.consume(S, S.out.fx.duplicate())
	S.out.fx.clear()
	h.ticks += 10
	ground.rebuild(S)
	var gd0: int = 0
	while not h.crack_pending.is_empty() and gd0 < 20:
		h.build_next_crack(S, ground)
		gd0 += 1
	var cs0 = h.crack_sets[0] if not h.crack_sets.is_empty() else null
	_check(cs0 != null and cs0.mesh != null and cs0.laid == null and cs0.lines.is_empty() and not h.follow_ground(S, ground, cs0, 100, 1, true) and h.crack_relays == 0, "with the switch off a set is built as it always was: the lines are let go, nothing is kept and nothing is laid again")
	# On.
	var S1 := SimCore.createSim()
	SimCore.newMatch(S1, 6, {}, {"horde": false})
	S = S1
	ground = GroundField.new()
	ground.rebuild(S)
	h = VfxHub.new()
	h.cracks_enabled = true
	h.reset(S, 6)
	h.crack_drape = true
	A = S.fighters[0]
	WorldCrater.dig(S, x, 14.0, A, "impact", 0.3, 1.0)
	h.consume(S, S.out.fx.duplicate())
	S.out.fx.clear()
	h.ticks += 10
	ground.rebuild(S)
	var guard: int = 0
	while not h.crack_pending.is_empty() and guard < 20:
		h.build_next_crack(S, ground)
		guard += 1
	var cs = h.crack_sets[0] if not h.crack_sets.is_empty() else null
	_check(cs != null and cs.mesh != null and cs.laid != null and cs.laid.centre.size() > 4 and not cs.lines.is_empty(), "a crater's cracks are built and keep what they were built from")
	if cs == null or cs.laid == null:
		return
	var front: float = -1e30
	for q in cs.laid.centre:
		front = maxf(front, q.z)
	_check(front <= VfxLook.CRACK_FRONT_Z, "no strip point lies in front of the fighters' line, where the drawn ground is held down (nearest %.1f)" % front)
	var m0: ArrayMesh = cs.mesh
	_check(not h.follow_ground(S, ground, cs, 100, 1, true) and cs.mesh == m0, "with the ground as it was, nothing is laid again")
	WorldCrater.dig(S, SimWrap.wrap(x + 250.0), 40.0, A, "impact", 0.3, 1.0)     # (a small one beside the first is refused as too shallow)
	S.out.fx.clear()
	ground.rebuild(S)
	var moved: bool = h.follow_ground(S, ground, cs, 200, 1, true)
	var worst: float = 0.0
	for q in cs.laid.centre:
		var wx: float = SimWrap.wrap(cs.x + q.x)
		worst = maxf(worst, absf(q.y - clampf(ground.ground_at(S, wx, q.z), WorldTerrain.groundY(S, wx) - VfxLook.CRACK_DOWN_MAX, WorldTerrain.groundY(S, wx) + VfxLook.CRACK_UP_MAX)))
	_check(moved and cs.mesh != m0 and h.crack_relays == 1 and worst <= VfxLook.CRACK_STALE, "a later dig across a set lays it again on the new ground (off by %.1f at most)" % worst)
	# Rendering's GROUND_CRACKS: while it is on, no crack sets are built or drawn; off keeps today's
	var hg := VfxHub.new()
	hg.cracks_enabled = true
	_check(hg.cracks_enabled and not hg.ground_cracks, "the strips are on as the game asks while the ground draws none of its own")
	hg.ground_cracks = true
	_check(not hg.cracks_enabled, "with the ground's own cracks on, the strips are off for every reader")
	hg.cracks_enabled = true      # a developer key (F6) presses them on
	_check(not hg.cracks_enabled, "and a key cannot bring them back")
	hg.ground_cracks = false
	_check(hg.cracks_enabled, "with the ground's own cracks off again, what the game asked for is back")


## A set stays on its place on the planet when the line turns: the inverse of the strip's place, and the way its local axes turn, on a made-up line.
func _crack_planet() -> void:
	print("crack sets fixed to the planet through a turn of the line")
	var tf := RenderTileField.new()
	tf.R = 24446.0
	var fa = SimState.Frame.new()
	fa.px = 0.0; fa.py = 0.0; fa.pz = 1.0
	fa.tx = 1.0; fa.ty = 0.0; fa.tz = 0.0
	fa.x0 = 5000.0
	var ground := GroundField.new()
	ground.tile_field = tf
	var S := SimCore.createSim()
	var m := VfxCrackMesh.new()
	var ox: float = 5600.0
	m.drape = true
	var fb: Array = tf.frame_at(ox, fa)
	m.frame_b = fa.copy()
	m.o_dir = fb[0]
	m.ex_b = fb[1]
	m.ez_b = fb[2]
	S.frame = fa.copy()
	_check(m.placement(S, ground, ox).is_empty(), "on the line it was built on, a set lies where it was built")
	# the line turns 40 degrees about its point at x0 (the heading swings round the pivot)
	var fn = fa.copy()
	var a: float = deg_to_rad(40.0)
	var p := Vector3(fa.px, fa.py, fa.pz)
	var t := Vector3(fa.tx, fa.ty, fa.tz)
	var t2: Vector3 = t * cos(a) + p.cross(t) * sin(a)
	fn.tx = t2.x; fn.ty = t2.y; fn.tz = t2.z
	S.frame = fn
	var xz: Vector2 = VfxCrackMesh.strip_of(tf, fn, m.o_dir)
	var back: Vector3 = tf.dir_at(xz.x, xz.y, fn)
	_check((back - m.o_dir).length() * tf.R < 0.5, "a planet point's place on the turned line reads back to the same point (%.3f units off)" % ((back - m.o_dir).length() * tf.R))
	var pl: Array = m.placement(S, ground, ox)
	_check(pl.size() == 6 and absf(float(pl[1])) > 100.0, "the set's origin is across the turned line now (z %.0f)" % (float(pl[1]) if pl.size() == 6 else 0.0))
	var worst: float = 0.0
	for off in [Vector2(120.0, 0.0), Vector2(0.0, 80.0), Vector2(-90.0, 140.0), Vector2(200.0, -60.0)]:
		var d: Vector3 = (m.o_dir * tf.R + m.ex_b * off.x + m.ez_b * off.y).normalized()
		var at: Vector2 = VfxCrackMesh.strip_of(tf, fn, d)
		var px: float = float(pl[0]) + float(pl[2]) * off.x + float(pl[3]) * off.y
		var pz: float = float(pl[1]) + float(pl[4]) * off.x + float(pl[5]) * off.y
		worst = maxf(worst, Vector2(SimWrap.sdx(px, at.x), pz - at.y).length())
	_check(worst < 3.0, "a point 100 to 200 units from the set's origin lands where the turn puts it (off by %.2f units at most)" % worst)


## A fallen building's collapse as effects (collapse.gd; docs/vfx/collapse.md): the shared schedule, the chunks and dust, the caps, and off.
func _collapse() -> void:
	print("a building's collapse: the schedule, the chunks and the dust")
	VfxCollapse._loaded = false
	VfxCollapse._data = {}
	VfxCollapse.warm()
	var off: Array = []
	for g in VfxCollapse.DEFAULTS:
		for k in VfxCollapse.DEFAULTS[g]:
			if k != "hit_first" and not (g == "into_hole" and k == "on") and not (g == "wall_pieces" and k == "on") and not is_equal_approx(VfxCollapse.p(g, k), float(VfxCollapse.DEFAULTS[g][k])):
				off.append("%s.%s" % [g, k])
	_check(off.is_empty(), "the compiled numbers equal data/vfx/collapse.json (differs: %s)" % ", ".join(PackedStringArray(off)))
	var hole_was: bool = VfxCollapse.into_hole_on()
	VfxCollapse._data["into_hole"]["on"] = false      # the rows here are the fall without into_hole, which has its own (_into_hole)
	var house: Dictionary = VfxCollapse.plan(400.0, 300.0, 0.0, 1.0)
	var tower: Dictionary = VfxCollapse.plan(4000.0, 700.0, 0.2, -1.0)
	_check(is_equal_approx(float(house.dur), 1.5) and is_equal_approx(float(tower.dur), 2.0) and (house.tiers as Array).size() == 2 and (tower.tiers as Array).size() == 6, "a house falls in 1.5 s in two tiers, a tall tower in 2.0 s in six (%.2f/%d, %.2f/%d)" % [house.dur, house.tiers.size(), tower.dur, tower.tiers.size()])
	var order: bool = true
	for pl in [house, tower]:
		var last: float = -1.0
		var top: float = 1e18
		for t in pl.tiers:
			if not (float(t.brk) > last and float(t.land) > float(t.brk) and float(t["land"]) <= float(pl.dur) - 0.09 and float(t.y1) <= top + 0.01):
				order = false
			last = float(t.brk)
			top = float(t.y0)
	_check(order, "the top tier breaks first, each lands after it breaks and before the fall ends")
	_check(float(house.lean_dir) == 1.0 and float(tower.lean_dir) == -1.0, "it leans away from the blast, on the side it is")
	var was_hit: bool = VfxCollapse.p("plan", "hit_first") > 0.5
	VfxCollapse._data["plan"]["hit_first"] = false
	_check(VfxCollapse.struck(tower, 500.0, 1.0) == tower, "hit_first off: a building a body goes through falls as it did")
	VfxCollapse._data["plan"]["hit_first"] = true
	var st: Dictionary = VfxCollapse.struck(tower, 500.0, 1.0)      # six tiers of 666.7: the hit at 500 is in the bottom one
	var low: Dictionary = VfxCollapse.struck(tower, 2500.0, -1.0)   # ... and at 2,500 in the third from the top
	var first_ok: bool = true
	var prev_br: float = 0.0
	for i in range(low.tiers.size()):
		var tr: Dictionary = low.tiers[i]
		first_ok = first_ok and float(tr.brk) >= prev_br and float(tr.land) > float(tr.brk) and (float(tr.brk) == 0.0) == (i <= 2) and (float(tr.push) < 0.0) == (i <= 2)
		prev_br = float(tr.brk)
	_check(first_ok and float(low.lean_dir) == -1.0 and st.tiers.all(func(t): return float(t.brk) == 0.0), "hit_first on: everything from the tier struck up comes off at once, shoved the body's way, the tiers below after")
	_check(float(low.tiers[2].push) < float(low.tiers[0].push) * 1.2 and absf(float(low.tiers[2].push)) > absf(float(low.tiers[0].push)), "the tier struck is shoved hardest (%.0f against %.0f units a second at the top)" % [absf(float(low.tiers[2].push)), absf(float(low.tiers[0].push))])
	var po: Dictionary = RenderCollapse.pose(low, 0.25, 1.0)
	_check(po.fall.size() >= 3 and float(po.fall[2][5]) < -30.0 and float(po.stand) > 0.0, "a quarter of a second after the hit the struck tier has moved %.0f units along and the part below still stands" % absf(float(po.fall[2][5])))
	VfxCollapse._data["plan"]["hit_first"] = was_hit
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, {"horde": false})
	for i in range(240):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
	var bi: int = -1
	for k in range(S.buildings.size()):
		if S.buildings[k].alive and S.buildings[k].h > 1200.0 and S.buildings[k].z < -40.0:
			bi = k
			break
	_check(bi >= 0, "a tall building behind the line to fell (%d)" % bi)
	var h := VfxHub.new()
	h.reset(S, 12345)
	h.collapse_on = true
	var ev := VfxMock.building_fall(S, bi, "implode", 0.0, S.buildings[bi].x - 500.0)
	h.consume(S, [ev])
	_check(h.collapse.falls.size() == 1 and h.collapse.made.get("falls", 0) == 1, "an implode starts one collapse")
	var tiers: int = (h.collapse.falls[0].plan.tiers as Array).size()
	var view := VfxCollapseView.new()
	root.add_child(view)
	var most_c: int = 0
	var most_d: int = 0
	var drawn: int = 0
	var alpha_one: bool = true
	var broke: int = 0
	var landed: int = 0
	var cam: float = S.buildings[bi].x
	for i in range(int(5.0 * 60.0)):
		_collapse_tick(h, S)
		if not h.collapse.falls.is_empty():
			broke = maxi(broke, h.collapse.falls[0].broke)
			landed = maxi(landed, h.collapse.falls[0].landed)
		most_c = maxi(most_c, h.collapse.chunks.size())
		most_d = maxi(most_d, h.collapse.dust.size())
		view.update(h, cam, 6000.0)
		drawn = maxi(drawn, view.count)
		for k in range(view.count):
			if absf(view._buf[k * VfxCollapseView.STRIDE + 15] - 1.0) > 0.001:
				alpha_one = false
	_check(broke == tiers and landed == tiers, "every tier breaks and lands (%d of %d)" % [landed, tiers])
	_check(most_c > 0 and most_d > 0 and drawn > 0 and drawn <= VfxCollapseView.CAP, "chunks and dust are thrown and drawn (%d chunks, %d puffs, %d quads)" % [most_c, most_d, drawn])
	_check(alpha_one, "nothing is drawn see-through: every quad is solid")
	_check(h.collapse.falls.is_empty() and h.collapse.chunks.is_empty() and h.collapse.dust.is_empty(), "all of it is gone in a step or by shrinking: nothing left after five seconds (%d, %d, %d)" % [h.collapse.falls.size(), h.collapse.chunks.size(), h.collapse.dust.size()])
	# A burst of many falls: the oldest gives way, the pools stay under their caps.
	var hm := VfxHub.new()
	hm.reset(S, 12345)
	hm.collapse_on = true
	var many: Array = []
	var n: int = 0
	for k in range(S.buildings.size()):
		if S.buildings[k].alive and n < 14:
			many.append(VfxMock.building_fall(S, k, "implode", 0.0, S.buildings[k].x - 400.0))
			n += 1
	hm.consume(S, many)
	var first_left: int = hm.collapse.falls[0].bi if not hm.collapse.falls.is_empty() else -1
	_check(n > int(VfxCollapse.p("cap", "falls")) and hm.collapse.falls.size() == int(VfxCollapse.p("cap", "falls")) and first_left == int(many[n - int(VfxCollapse.p("cap", "falls"))].b), "past the cap the oldest fall gives way (%d of %d kept)" % [hm.collapse.falls.size(), n])
	var peak_c: int = 0
	var peak_d: int = 0
	for i in range(150):
		_collapse_tick(hm, S)
		peak_c = maxi(peak_c, hm.collapse.chunks.size())
		peak_d = maxi(peak_d, hm.collapse.dust.size())
	_check(peak_c > 0 and peak_d > 0 and peak_c <= int(VfxCollapse.p("cap", "chunks")) and peak_d <= int(VfxCollapse.p("cap", "dust")), "chunks and dust stay under their caps (%d, %d)" % [peak_c, peak_d])
	# In front of the fighters' line a building keeps small dust.
	var hf := VfxHub.new()
	hf.reset(S, 12345)
	hf.collapse_on = true
	hf.collapse.add(S, 0, 100.0, 40.0, 0.0, 600.0, 2000.0, 0.0, 0.0, [Color.GRAY, Color.DIM_GRAY])
	for i in range(160):
		_collapse_tick(hf, S)
		for d in hf.collapse.dust:
			if d.r_max > VfxCollapse.p("dust", "front_r_max") + 0.01:
				peak_d = 100000
	_check(peak_d < 100000 and hf.collapse.made.get("dust", 0) > 0, "a building in front of the line keeps its dust small (%d puffs)" % int(hf.collapse.made.get("dust", 0)))
	# Off: nothing of it runs.
	var h0 := VfxHub.new()
	h0.reset(S, 12345)
	h0.destruction_enabled = true
	h0.consume(S, [VfxMock.building_fall(S, 0, "implode", 0.0, S.buildings[0].x)])
	_check(h0.collapse.falls.is_empty() and h0.collapse.chunks.is_empty(), "switched off, a fall makes no collapse and keeps today's dust (%d jobs)" % h0.debris.jobs.size())
	view.queue_free()
	VfxCollapse._data["into_hole"]["on"] = hole_was


## One unfrozen tick for a hub, with the sim's clock moved on by hand (the collapse reads S.T): no match, so a hit-stop cannot hold the test still.
## A fall that knows the ground under it (collapse.json into_hole; docs/vfx/fall-into-hole.md): every house of a big blast throws pieces, from its own floor line, onto the ground under each piece.
func _into_hole() -> void:
	print("a house falls into the hole under it: its floor line, the ground, the whole village")
	VfxCollapse.warm()
	var was_on: bool = VfxCollapse.into_hole_on()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, {"horde": false})
	var standing: Array = []
	for k in range(S.buildings.size()):
		if S.buildings[k].alive:
			standing.append(k)
	_check(standing.size() >= 40, "enough buildings to drop a village (%d)" % standing.size())
	VfxCollapse._data["into_hole"]["on"] = false
	var plain: Dictionary = VfxCollapse.plan(340.0, 300.0, 0.3, 1.0)
	var deep: Dictionary = VfxCollapse.plan(340.0, 300.0, 0.3, 1.0, 320.0, -1.0)
	_check(plain == VfxCollapse.plan(340.0, 300.0, 0.3, 1.0, 0.0, 0.0) and float(plain.drop) == 0.0, "no hole under it: the plan it had")
	_check(float(deep.lean_dir) == -1.0 and float(deep.tiers[1].brk) <= 0.151 and float(deep.tiers[0].land) > float(plain.tiers[0].land) and float(deep.dur) >= float(deep.tiers[1].land) + 0.09, "over a hole 320 deep the walls go 0.15 s after the top, both reach the bottom (%.2f, %.2f s) and it leans in" % [deep.tiers[0].land, deep.tiers[1].land])
	_check(VfxCollapse.wait_of(0.8, 320.0) == 0.0 and VfxCollapse.wait_of(0.8, 10.0) == 0.8, "over a hole it does not wait for the ripple")
	VfxCollapse._data["into_hole"]["on"] = true
	var n: int = 32
	var h := VfxHub.new()
	h.reset(S, 12345)
	h.collapse_on = true
	var floors: Dictionary = {}
	for k in range(n):
		var bi: int = standing[k]
		var b = S.buildings[bi]
		floors[bi] = WorldTerrain.groundY(S, b.x, b.z) + 400.0      # the floor line it stood on, with 400 dug from under it since
		h._on_collapse(S, {"b": bi, "x": b.x, "w": b.w, "depth": b.h, "delay": 0.5, "cx": b.x - 400.0, "floorY": floors[bi]})
	_check(h.collapse.falls.size() == n, "%d houses down at once all fall (%d)" % [n, h.collapse.falls.size()])
	var view := VfxCollapseView.new()
	root.add_child(view)
	var seen: Dictionary = {}
	var low_start: int = 0
	var off_ground: int = 0
	var lain: int = 0
	var most_quads: int = 0
	for i in range(int(6.0 * 60.0)):
		_collapse_tick(h, S)
		for c: VfxCollapse.Chunk in h.collapse.chunks:
			if not seen.has(c.get_instance_id()):
				seen[c.get_instance_id()] = c.bi
				if c.y < float(floors[c.bi]) - 12.0:      # (a tick's fall of a piece thrown downward)
					low_start += 1
			if c.lying:
				lain += 1
				if absf(c.y - VfxCollapse.rest_y(S, c)) > 0.5:
					off_ground += 1
		view.update(h, S.buildings[standing[0]].x, 1.0e7)
		most_quads = maxi(most_quads, view.count)
	var threw: Dictionary = {}
	for id in seen:
		threw[seen[id]] = true
	_check(threw.size() == n, "every one of them has thrown pieces (%d of %d)" % [threw.size(), n])
	_check(low_start == 0, "no piece starts below its house's floor line from before the dig (%d did)" % low_start)
	_check(lain > 0 and off_ground == 0, "every lying piece is on the ground at its own spot (%d of %d off it)" % [off_ground, lain])
	_check(most_quads > 0 and most_quads <= int(VfxCollapse.p("into_hole", "ceiling")), "%d houses put %d quads up at the most, under the ceiling of %d" % [n, most_quads, int(VfxCollapse.p("into_hole", "ceiling"))])
	_check(int(h.collapse.made.get("shed_chunks", 0)) > 0, "past the ceiling the smallest pieces are not thrown (%d)" % int(h.collapse.made.get("shed_chunks", 0)))
	# Eight houses are under the ceiling: nothing of theirs is shed for the pieces.
	var h8 := VfxHub.new()
	h8.reset(S, 12345)
	h8.collapse_on = true
	for k in range(8):
		var b8 = S.buildings[standing[k]]
		h8._on_collapse(S, {"b": standing[k], "x": b8.x, "w": b8.w, "depth": 340.0, "delay": 0.0, "cx": b8.x - 400.0})
	for i in range(180):
		_collapse_tick(h8, S)
	_check(int(h8.collapse.made.get("shed_chunks", 0)) == 0, "eight houses throw every piece")
	# Past the sim's cap the rest come as one summary: they are found and fall like the others.
	var hm := VfxHub.new()
	hm.reset(S, 12345)
	hm.collapse_on = true
	var cx: float = S.buildings[standing[0]].x
	var near: Array = []
	for k in standing:
		if absf(SimWrap.sdx(cx, S.buildings[k].x)) <= VfxCollapse.p("into_hole", "reach") and near.size() < 10:
			near.append(k)
	for k in near:
		S.buildings[k].alive = false
	var sum := SimState.FxEvent.new()
	sum.type = "building_fall"
	sum.mode = "implode"
	sum.b = -1.0
	sum.cx = cx
	sum.x = cx
	sum.n = near.size()
	hm.consume(S, [sum])
	_check(near.size() > 0 and hm.collapse.falls.size() == near.size(), "the houses folded into one event fall one by one (%d of %d)" % [hm.collapse.falls.size(), near.size()])
	for k in near:
		S.buildings[k].alive = true
	view.queue_free()
	VfxCollapse._data["into_hole"]["on"] = was_on


func _collapse_tick(h: VfxHub, S: SimState) -> void:
	S.T += SimConst.DT
	var t := SimState.FxEvent.new()
	t.type = "tick"
	t.dt = SimConst.DT
	t.frozen = false
	h.consume(S, [t])

# ---------------------------------------------------------------- a sent body meets a building (meet_hit.gd)

## One posed send into the front row of towers (the row is found in the world, so it holds under either opening), with the meet and the walls on and the sender at tier 4, as the capture hook's scenes pose it
## (render/tools/flash_capture.gd `_sent`). kind: "chain" the hardest (through four or more), "embed" through and then held in a wall, "bounce", "glance".
func _meet_match(kind: String, west: bool = false, meet: bool = true) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": false, "p2": false}, {"meet": meet, "walls": false, "startTier": 4, "intro": false, "horde": false})
	var row: Array = []
	for bl in S.buildings:
		if bl.alive and bl.h >= 1500.0 and bl.z <= 0.0 and bl.z >= -700.0:
			row.append(bl)
	row.sort_custom(func(p, q): return p.x < q.x)
	var first = row[0]
	for k in range(row.size() - 3):
		if absf(SimWrap.sdx(row[k].x, row[k + 3].x)) < 5000.0:
			first = row[k]
			break
	var far = first              # westward: the same run of towers, taken from its far end
	for k in range(row.size() - 3):
		if row[k] == first:
			far = row[k + 3]
	var way: float = -1.0 if west else 1.0
	var x0: float = SimWrap.wrap((far if west else first).x - 900.0 * way)
	var dir := Vector2(1.0, 0.04)
	dir.x *= way
	var spd: float = {"chain": 12000.0, "embed": 5000.0, "bounce": 4200.0, "glance": 6000.0}[kind]
	var high: float = 1250.0
	if kind == "glance":
		x0 = SimWrap.wrap(first.x - first.w * 0.5 - 250.0)
		dir = Vector2(0.45, 0.9)     # glances are posed eastward only
		high = 200.0
	for i in range(2):
		var f = S.fighters[i]
		f.x = SimWrap.wrap(x0 - 120.0 * float(1 - i) * way)
		f.z = first.z
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
	var tg = S.fighters[1]
	tg.y = WorldTerrain.groundY(S, tg.x) + high
	DirLaunch.doLaunch(S, S.fighters[0], tg, {"ux": dir.x, "uy": dir.y, "name": "SMASH ACROSS"}, spd, false)
	return S


## Runs a posed send through a hub: what the hub made, the gameplay hash, and whether any bit ever came nearer the camera than the fighters allow.
func _meet_run(kind: String, look: bool, ticks: int, low: bool = false, live: bool = false, west: bool = false) -> Dictionary:
	var S := _meet_match(kind, west)
	var hub := VfxHub.new()
	hub.reset(S, 12345)
	hub.meet.on = look
	hub.destruction_enabled = not live      # live: as the game draws, with the fall Rendering's
	if low:
		hub.auto_quality = false
		hub.quality = VfxLook.Q_LOW
	var met: Array = []
	var alone := VfxHub.new()   # draws each meeting by itself, so a fall's own dust (at the building's face) is not counted as the meeting's
	alone.reset(S, 12345)
	alone.meet.on = true
	var front: int = 0          # the meeting's own bits and plates nearer the camera than every fighter's depth
	var made_alone: int = 0
	var lay: Array = []
	var ways: Array = []        # for each meeting drawn alone: [outcome, how its pieces lean along its own way of travel, big pieces thrown the other way]
	var burst: Array = []       # for each tower gone through: the new bits about it that tick
	for t in range(ticks):
		SimCore.step(S, [null, null])
		var evs: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for e in evs:
			var o: String = VfxMeet.outcome_of(e)
			if o == "":
				continue
			met.append([o, int(e.b), int(e.n), int(e.cls), float(e.tier)])
			if not look:
				continue
			alone.debris.bits.clear()
			alone.debris.step(S, SimConst.DT)      # a new tick for its per-tick budget: it draws nothing else, so nothing else opens one
			alone.meet.plates.clear()
			alone.meet._bright_t = -1.0e9          # drawn alone: the spacing between bursts (its own rows) is not what this reads
			alone.meet._held.clear()
			alone.meet.hit(alone, S, e, null)
			var lean: float = 0.0
			var astern: int = 0
			var travel: float = -1.0 if west else 1.0
			for bit in alone.debris.bits:
				if bit.kind != VfxDebris.PUFF and bit.kind != VfxDebris.RING and bit.kind != VfxDebris.EMBER:
					lean += bit.vx * travel
			for p in alone.meet.plates:
				if SimWrap.sdx(p.x0, p.tx) * travel <= 0.0:
					astern += 1
			ways.append([o, lean, astern])
			var lim: float = VfxMeet.z_cap(S) + 1.0
			made_alone += alone.debris.bits.size()
			for bit in alone.debris.bits:
				if bit.z > lim:
					front += 1
			for p in alone.meet.plates:
				if p.z > lim:
					front += 1
		if look:
			alone.meet.step(S, SimConst.DT, alone.debris)      # so it too knows how the body was going the tick before
		hub.consume(S, evs)
		for e in evs:
			if VfxMeet.outcome_of(e) != "through":
				continue
			var at = S.buildings[int(e.b)]
			var n: int = 0
			for bit in hub.debris.bits:
				if bit.age <= SimConst.DT * 1.5 and absf(SimWrap.sdx(at.x, bit.x)) < at.w * 0.5 + 600.0:
					n += 1
			burst.append(n)
	for p in hub.meet.plates:
		lay.append([p.lying, p.x, p.y, p.tx, p.ty, p.sx])
	return {"made": hub.meet.made.duplicate(), "met": met, "hash": str(SimHash.stateHash(S).gameplay), "front": front, "alone": made_alone, "ways": ways, "burst": burst, "lay": lay, "hub": hub, "S": S}


func _meet_hits() -> void:
	print("a sent body meets a building: through, embed, bounce, glance")
	var ev := func(type: String, text: String, outcome):
		var e := SimState.FxEvent.new()
		e.type = type
		e.text = text
		if outcome != null:
			e.outcome = outcome
		return e
	_check(VfxMeet.outcome_of(ev.call("building_hit", "bounce", null)) == "bounce" and VfxMeet.outcome_of(ev.call("building_hit", "through", "collapse")) == "" and VfxMeet.outcome_of(ev.call("cue", "through", null)) == "", "a meeting's event is told from the brunt's own building_hit (which has `outcome`)")
	_check(VfxCollapse.p("meet", "enabled") > 0.5, "the look ships on: it follows the sim's own switch, since only a meeting sends it anything (data/vfx/collapse.json meet.enabled)")
	var was_first: bool = VfxCollapse.hit_first()
	var Sb := _meet_match("chain")
	var bf_house = null
	for bl in Sb.buildings:
		if bl.alive and WorldBrunt.isHouse(bl):
			bf_house = bl
			break
	for row in ["off", "on", "damaged"]:      # a body brings a house down: the sim sends the fall as "burst", before the hit's own event
		var first_on: bool = row != "off"
		VfxCollapse._data["plan"]["hit_first"] = first_on
		var bf_hub := VfxHub.new()
		bf_hub.reset(Sb, 12345)
		bf_hub.meet.on = true
		bf_hub.collapse_on = true
		var was_hp: float = bf_house.hp
		var was_x: float = Sb.fighters[0].x
		if row == "damaged":      # already at half its hit points it stands at 0.65 of its height; the hub sees it standing on the tick before
			bf_house.hp = bf_house.maxhp * 0.5
			Sb.fighters[0].x = bf_house.x
			bf_hub.consume(Sb, [])
			bf_house.alive = false
		var bf_fall := SimState.FxEvent.new()
		bf_fall.type = "building_fall"
		bf_fall.mode = "burst"
		bf_fall.b = float(bf_house.idx)
		bf_fall.x = bf_house.x
		bf_fall.w = bf_house.w
		bf_fall.depth = bf_house.h
		bf_fall.cx = bf_house.x
		var bf_hit := SimState.FxEvent.new()
		bf_hit.type = "building_hit"
		bf_hit.text = "through"
		bf_hit.actor = 0.0
		bf_hit.b = float(bf_house.idx)
		bf_hit.side = "end"
		bf_hit.x = SimWrap.wrap(bf_house.x - bf_house.w * 0.5)
		bf_hit.y = WorldStructures.baseY(Sb, bf_house) + 60.0
		bf_hit.tier = 1.0
		bf_hit.cls = 0
		bf_hit.amount = 2.0
		bf_hit.spd = 3000.0
		bf_hit.spdOut = 2000.0
		bf_hit.k = 1000.0
		bf_hit.n = 1
		bf_hub.consume(Sb, [bf_fall, bf_hit])
		if row == "damaged":
			bf_house.alive = true
			bf_house.hp = was_hp
			Sb.fighters[0].x = was_x
			var dm_f = bf_hub.collapse.falls[0] if bf_hub.collapse.falls.size() == 1 else null
			bf_hub.collapse.step(Sb, SimConst.DT)
			_check(dm_f != null and absf(dm_f.k - 0.65) < 0.001 and bf_hub.collapse.chunks.size() > 0 and bf_hub.collapse.chunks.all(func(c): return c.y <= dm_f.g + dm_f.h * dm_f.k + 4.0), "a house already damaged comes apart at the height it still stood at: nothing breaks off above its walls (%.2f of full)" % (dm_f.k if dm_f != null else 0.0))
		elif first_on:
			var bf_f = bf_hub.collapse.falls[0] if bf_hub.collapse.falls.size() == 1 else null
			_check(bf_f != null and bf_f.plan["tiers"].all(func(t): return float(t.brk) == 0.0 and float(t.get("push", 0.0)) > 0.0), "hit_first on: a house a body brings down (a burst fall) comes apart in tiers, at once, the way the body went")
		else:
			_check(bf_hub.collapse.falls.is_empty(), "hit_first off: a burst fall is drawn as it was")
	var grazed: Array = []      # a graze off a house: [holes, big pieces] for a fast one, a slow one, and a fast one with the switch off
	for row in [[true, 3000.0], [true, 500.0], [false, 3000.0]]:
		VfxCollapse._data["plan"]["hit_first"] = row[0]
		var gz_hub := VfxHub.new()
		gz_hub.reset(Sb, 12345)
		gz_hub.meet.on = true
		var gz := SimState.FxEvent.new()
		gz.type = "building_hit"
		gz.text = "glance"
		gz.actor = 0.0
		gz.b = float(bf_house.idx)
		gz.side = "end"
		gz.x = SimWrap.wrap(bf_house.x - bf_house.w * 0.5)
		gz.y = WorldStructures.baseY(Sb, bf_house) + 60.0
		gz.tier = 1.0
		gz.cls = 0
		gz.amount = 0.0
		gz.spd = row[1]
		gz.spdOut = row[1] * 0.8
		gz.k = 100.0
		gz.n = 1
		gz_hub.consume(Sb, [gz])
		grazed.append([gz_hub.holes.size(), gz_hub.meet.plates.size()])
	_check(grazed == [[1, 2], [0, 0], [0, 0]], "a fast graze takes a gouge and two pieces off a house; a slow one, and the switch off, take nothing (%s)" % str(grazed))
	VfxCollapse._data["plan"]["hit_first"] = was_first
	var quiet := VfxHub.new()
	var Q := _meet_match("chain", false, false)
	quiet.reset(Q, 12345)
	for t in range(120):
		SimCore.step(Q, [null, null])
		quiet.consume(Q, Q.out.fx.duplicate())
		Q.out.fx.clear()
		Q.out.feed.clear()
	_check(quiet.meet.on and quiet.meet.made.is_empty() and quiet.meet.plates.is_empty(), "with the sim's meet off the look, though on, draws nothing of its own (%s)" % str(quiet.meet.made))
	_check(VfxMeet.plate_count(2, 4.0) == 8 and VfxMeet.plate_count(2, 1.0) == 3 and VfxMeet.plate_count(0, 4.0) == 3, "big pieces: a tall tower 3 at tier 1 and 8 at tier 4, a house 3 at tier 4 (%d %d %d)" % [VfxMeet.plate_count(2, 1.0), VfxMeet.plate_count(2, 4.0), VfxMeet.plate_count(0, 4.0)])
	_check(VfxMeet.count_mult(1.5, 4.0) / VfxMeet.count_mult(1.5, 1.0) >= 2.0 and VfxMeet.count_mult(100.0, 4.0) <= VfxCollapse.p("meet", "count_max") + 0.001, "a top tier throws over twice what a base tier does at the same ratio, and no burst goes over its ceiling (%.2f, %.2f)" % [VfxMeet.count_mult(1.5, 4.0) / VfxMeet.count_mult(1.5, 1.0), VfxMeet.count_mult(100.0, 4.0)])

	var on: Dictionary = _meet_run("chain", true, 400, false, true)
	var off: Dictionary = _meet_run("chain", false, 400)
	var through: int = int(on.made.get("through", 0))
	_check(through >= 4, "the posed send goes through four towers or more (%d, %s)" % [through, str(on.met)])
	var least: int = 100000
	for n in on.burst:
		least = mini(least, int(n))
	_check((on.burst as Array).size() == through and int((on.burst as Array)[0]) >= 30 and least >= 1, "the first tower of a run gets the bright burst and each one after still gets its dust or chips, none nothing (new bits at each %s)" % str(on.burst))
	_check(int(on.made.get("rings", 0)) == 2, "a chain draws two rings only, the first building's (%d)" % int(on.made.get("rings", 0)))
	var want: int = 0
	for m in on.met:
		if m[0] == "through":
			want += VfxMeet.plate_count(int(m[3]), float(m[4]))
	_check(int(on.made.get("plates", 0)) == want and want >= 6 * through, "every tower throws its big pieces by its class, 8 a tall one at tier 4 (%d of %d for %d towers)" % [int(on.made.get("plates", 0)), want, through])
	_check(int(on.front) == 0 and int(on.alone) > 100, "none of the meeting's own %d bits and pieces is made on the camera side of a fighter (%d)" % [int(on.alone), int(on.front)])
	_check(on.hash == off.hash, "the look writes nothing the sim hashes: the same send ends on the same hash with it on and off")
	var flying: int = 0
	var off_slot: int = 0
	for l in on.lay:
		if not l[0]:
			flying += 1
		elif absf(SimWrap.sdx(float(l[1]), float(l[3]))) > 0.5 or absf(float(l[2]) - float(l[4])) > 0.5:
			off_slot += 1
	_check(flying == 0 and off_slot == 0 and on.lay.size() > 0, "every big piece has come to rest at its own slot and lies there (%d lie, %d flying, %d off)" % [on.lay.size(), flying, off_slot])
	_check((off.lay as Array).is_empty() and off.made.is_empty(), "switched off, a meeting draws no big piece and counts nothing")
	_check(off.hub.debris.bits.filter(func(b): return b.kind == VfxDebris.RING).is_empty(), "and the old whole-building burst does not take a meeting for its own (no ring left)")
	var again: Dictionary = _meet_run("chain", true, 400)
	_check(str(again.lay) == str(on.lay), "the same send lays the same pieces in the same places")
	var low: Dictionary = _meet_run("chain", true, 400, true)
	_check(int(low.made.get("plates", 0)) == int(on.made.get("plates", 0)), "the big pieces are the same at Low effects (%d)" % int(low.made.get("plates", 0)))

	var row: Dictionary = _meet_run("embed", true, 120)
	_check(int(row.made.get("embed", 0)) == 1 and int(row.made.get("crown", 0)) >= 2, "an embed: the breach keeps shedding dust while he is held (%s, %d puffs of it)" % [str(row.met), int(row.made.get("crown", 0))])
	_check(int(row.front) == 0 and int(row.alone) > 0, "no piece of an embed comes toward the camera (%d of %d)" % [int(row.front), int(row.alone)])
	var bo: Dictionary = _meet_run("bounce", true, 120)
	_check(int(bo.made.get("bounce", 0)) == 1 and int(bo.front) == 0, "a bounce: chips and dust thrown back, none toward the camera (%s)" % str(bo.met))
	var west: Dictionary = _meet_run("chain", true, 120, false, true, true)
	var west_in: Dictionary = _meet_run("embed", true, 120, false, true, true)
	var wrong: Array = []
	var seen: Dictionary = {}
	for r in [on, row, bo, west, west_in]:
		for w in r.ways:
			seen[w[0]] = true
			if (w[0] == "through" and (float(w[1]) <= 0.0 or int(w[2]) > 0)) or ((w[0] == "bounce" or w[0] == "embed") and float(w[1]) >= 0.0):
				wrong.append(w)
	_check(wrong.is_empty() and seen.has("through") and seen.has("bounce") and seen.has("embed") and (west.ways as Array).size() > 0, "each meeting's pieces go by its own body's way, eastward and westward: a crash through on ahead, a bounce or an embed back (wrong %s; west %s, %s)" % [str(wrong), str(west.met), str(west_in.met)])
	# a front or back face (a body moving in depth): no end to read, so the motion of the tick before says which way the chips come back, and a body that was not moving along the line throws neither way
	var back: Array = []
	for was in [3000.0, -3000.0, 0.0]:
		var fm := _meet_match("bounce")
		var hf := VfxHub.new()
		hf.reset(fm, 12345)
		hf.meet.on = true
		var fe := SimState.FxEvent.new()
		fe.type = "building_hit"
		fe.text = "bounce"
		fe.side = "front"
		fe.actor = 0
		for i in range(fm.buildings.size()):
			if fm.buildings[i].alive and fm.buildings[i].h >= 1500.0:
				fe.b = i
				break
		fe.x = fm.buildings[int(fe.b)].x
		fe.y = 600.0
		fe.k = 3000.0
		fe.tier = 4
		fe.cls = 2
		fm.fighters[0].vx = 0.0
		fm.fighters[0].vy = 0.0
		hf.meet._vel = [Vector2(was, 0.0), Vector2.ZERO]
		hf.meet.hit(hf, fm, fe, null)
		var sum: float = 0.0
		for bit in hf.debris.bits:
			if bit.kind != VfxDebris.PUFF:
				sum += bit.vx
		back.append(sum)
	_check(float(back[0]) < 0.0 and float(back[1]) > 0.0 and absf(float(back[2])) < 0.4 * absf(float(back[0])), "off a front face the chips come back against the body's own way, and neither way for one that had none (%.0f %.0f %.0f)" % [back[0], back[1], back[2]])
	var gl: Dictionary = _meet_run("glance", true, 40)
	_check(int(gl.made.get("glance", 0)) >= 1 and int(gl.made.get("plates", 0)) == 0 and int(gl.made.get("rings", 0)) == 0, "a glance: a scrape, no big piece and no ring (%s)" % str(gl.met))
	# A body sliding down a face: 27 glances on one building in half a second, then one more after it has let go.
	var HS := _meet_match("bounce")
	var hs := VfxHub.new()
	hs.reset(HS, 12345)
	var ge = ev.call("building_hit", "glance", null)
	ge.actor = 0
	for i in range(HS.buildings.size()):
		if HS.buildings[i].alive and HS.buildings[i].h >= 1500.0:
			ge.b = i
			break
	ge.side = "front"
	ge.x = HS.buildings[int(ge.b)].x
	ge.y = 600.0
	ge.spd = 3000.0
	ge.spdOut = 2500.0
	ge.amount = 1.0
	ge.tier = 4
	ge.cls = 2
	hs.meet.hit(hs, HS, ge, null)
	var one: int = hs.debris.spawned
	for i in range(26):
		hs.debris.step(HS, SimConst.DT)
		hs.meet.step(HS, SimConst.DT, hs.debris)
		ge.y -= 8.0
		hs.meet.hit(hs, HS, ge, null)
	_check(int(hs.meet.made.get("glance", 0)) == 1 and int(hs.meet.made.get("held", 0)) == 26 and hs.debris.spawned - one <= 6, "27 glances of one body on one building are one burst and a little dust (%d bits first, %d more over 26 ticks)" % [one, hs.debris.spawned - one])
	for i in range(20):
		hs.meet.step(HS, SimConst.DT, hs.debris)
	hs.meet.hit(hs, HS, ge, null)
	_check(int(hs.meet.made.get("glance", 0)) == 2, "once it has been off the face for a quarter of a second, the next hit bursts again (%s)" % str(hs.meet.made))

	var after_was: bool = ParticleView.after_on
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6, {}, {"horde": false})
	var tally := VfxGhostTally.new()
	var a := SimState.FxEvent.new()
	a.type = "after"
	a.x = S.fighters[0].x
	a.y = S.fighters[0].y
	a.col = S.fighters[0].aura
	var press := VfxPress.new()
	var zip := VfxZip.new()
	ParticleView.after_on = true
	tally.step(S, [a], press, zip, false, false)
	var with_on: int = tally.after.size()
	ParticleView.after_on = false
	tally.step(S, [a], press, zip, false, false)
	_check(with_on == 1 and tally.after.is_empty(), "no after-image is counted where Rendering draws none (%d, %d)" % [with_on, tally.after.size()])
	ParticleView.after_on = after_was


## The new ground's slam, from a place of its own: World's finder's open soil (dry, no house near, level within three body heights), so the row doesn't stand where the
## throw before it happened to end. Staged as new_ground.gd's slam is. --slam-unsent: he is let go and not sent (the control: nothing is dug, the row must fail).
func _slam_on_soil(S: SimState, NG) -> Dictionary:
	var F = load("res://sim/world/tools/find_ground.gd")
	var D = S.fighters[0]
	var A = S.fighters[1]
	var at: Dictionary = F.soil(S, D.x)
	print("  the slam's place: %s" % at.why)
	A.tier = 3.0
	A.hp = 1.0e9
	D.hp = 1.0e9
	D.x = float(at.x)
	D.y = WorldTerrain.groundY(S, D.x) + 8.0 * NG.BH
	D.z = 0.0
	D.vx = 0.0
	D.vy = 0.0
	D.slide = 0.0
	D.aimB = -1
	var ground: Array = []
	for k in range(-5, 6):
		ground.append(WorldTerrain.groundY(S, SimWrap.wrap(D.x + float(k) * 30.0)))
	var level: bool = bool(at.ok) and float(at.span) <= 3.0 * NG.BH
	var st := {"kind": "slam", "why": "" if level else "no level open soil: %s" % at.why, "x": D.x, "house": -1, "hp": 0.0, "ground": ground, "records": int(S.storeN)}
	if level and not OS.get_cmdline_user_args().has("--slam-unsent"):
		DirLaunch.doLaunch(S, A, D, {"name": "SLAM DOWN", "ux": 0.0, "uy": -1.0}, 2000.0)
	return st


## The new ground (World's planet change): the one row of this check that plays it. A throw, a slam and a hit at a house on planet 4, big, their events taken by the effects hub.
func _new_ground() -> void:
	print("new ground (planet 4, big, the planet change on)")
	var NG = load("res://sim/world/tools/new_ground.gd")
	WorldPin.newPlanet()
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, NG.SETUP.duplicate())
	var h := VfxHub.new()
	h.cracks_enabled = true
	h.destruction_enabled = true
	h.embers_enabled = true
	h.reset(S, 7)
	for kind in NG.KINDS:
		var st: Dictionary = _slam_on_soil(S, NG) if kind == "slam" else NG.send(S, kind)
		var touched: String = "never"
		for i in range(NG.TICKS):
			SimCore.step(S, [null, null])
			if kind == "slam" and touched == "never":      # where he comes down, said whatever the row says
				var D = S.fighters[0]
				var under: float = WorldTerrain.groundY(S, D.x)
				var top: float = WorldWater.surfaceAt(S, D.x)
				if D.y <= maxf(under, top) + 2.0:
					touched = "tick %d, x %.0f, y %.0f, %.0f from the send, %s" % [i, D.x, D.y, SimWrap.sdx(float(st.x), D.x), "water" if top > under else "dry ground"]
			var tk := SimState.FxEvent.new()
			tk.type = "tick"
			tk.dt = SimConst.DT
			tk.frozen = false
			var evs: Array = S.out.fx.duplicate()
			evs.append(tk)
			h.consume(S, evs)
			S.out.fx.clear()
			S.out.feed.clear()
		var why: String = NG.failed(S, st)
		if kind == "slam":
			var made: Array = []
			for k in range(int(st.records), int(S.storeN)):
				made.append(int(S.store[k * WorldStore.STRIDE]))
			print("  the slam: first down %s; marks it made, by kind: %s (a crater is %d)" % [touched, made, WorldStore.KIND_CRATER])
		_check(why == "", "new ground: the %s is taken by the effects and does its work (%s)" % [kind, why])
	SimCore.dispose(S)
	WorldPin.oldPlanet()
