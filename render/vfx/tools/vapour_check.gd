extends "res://render/vfx/tools/effects_check.gd"
## Dust behind a skidding body and steam off ice, snow and water (rows of their own). Headless: godot --path . --script res://render/vfx/tools/vapour_check.gd


func _run() -> void:
	WorldPin.oldOpening()
	SimHorde.enabled()
	SimHorde.on_ = false
	_vapour_rows()
	print("\nrows passed" if fails == 0 else "\nrows FAILED (%d)" % fails)
	print("VAPOUR CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


func _vapour_rows() -> void:
	print("dust and steam")
	var c: Dictionary = VfxVapour.cfg()
	var shipped: Array = [bool(c["dust"]["enabled"]), bool(c["steam"]["enabled"])]
	_check(VfxVapour.on() == (VfxHub.new().vapour != null), "the hub holds them only when switched on (dust %s, steam %s here)" % [str(shipped[0]), str(shipped[1])])
	c["dust"]["enabled"] = true
	c["steam"]["enabled"] = true
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var bh: float = VfxSkidSteps.BH
	var x0: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var wrote: Array = [0]
	var ahead: Array = [0]
	# a slide from 3,000, braking to a stop
	var slide := func(look: String, calm: bool) -> VfxVapour:
		var v := VfxVapour.new()
		v.reset(3)
		v.look_over = look
		v.calm = calm
		var f = S.fighters[0]
		f.state = "launched"
		f.launchTier = 3.0
		var d: float = 0.0
		var sp: float = 3000.0
		for t in range(90):
			if sp <= 100.0:
				break
			d += sp / 60.0
			sp -= 35.0
			f.slide = sp
			f.x = SimWrap.wrap(x0 + d)
			f.y = WorldTerrain.groundY(S, f.x, f.z)
			f.vx = sp
			var had: String = str(SimHash.stateHash(S).gameplay)
			var before: Array = [v.made[0], v.made[1]]
			v.step(S, [], 1.0 / 60.0, false)
			if str(SimHash.stateHash(S).gameplay) != had:
				wrote[0] += 1
			if v.made[0] > before[0]:
				var p: VfxVapour.Puff = v.dust.bits[(v.dust.next - 1 + v.dust.bits.size()) % v.dust.bits.size()]
				if SimWrap.sdx(f.x, p.x) > 0.0:
					ahead[0] += 1
		f.slide = 0.0
		f.vx = 0.0
		f.state = "free"
		return v
	var soil: VfxVapour = slide.call("soil", true)
	_check(soil.made[0] >= 20 and soil.made[1] == 0 and ahead[0] == 0, "a slide on soil leaves dust behind the body and no steam (%d puffs, %d steam, %d made ahead of it)" % [soil.made[0], soil.made[1], ahead[0]])
	_check(wrote[0] == 0, "nothing the sim hashes is written")
	var last: VfxVapour.Puff = soil.dust.ordered()[-1]
	var at: float = last.x
	for t in range(30):
		soil.step(S, [], 1.0 / 60.0, false)
	_check(absf(SimWrap.sdx(at, last.x)) < 1.5 * bh, "a puff stays about where it was made (%.1f body heights on, half a second later)" % (absf(SimWrap.sdx(at, last.x)) / bh))
	for t in range(120):
		soil.step(S, [], 1.0 / 60.0, false)
	var alive: int = 0
	for p: VfxVapour.Puff in soil.dust.bits:
		if p.age < p.life:
			alive += 1
	_check(alive == 0, "and all are gone within their life (%d left after 2.5 seconds)" % alive)
	var water: VfxVapour = slide.call("water", true)
	_check(water.made[0] == 0, "no dust off water (%d)" % water.made[0])
	var ice: VfxVapour = slide.call("ice", true)
	_check(ice.made[0] > 0 and ice.made[1] > 0, "a slide on ice leaves powder and steam (%d, %d)" % [ice.made[0], ice.made[1]])

	# the colours: each ground its own, and near the ground's brightness with Reduce flashing on
	var id: int = RenderBiomeLook.id_of("plains")
	var ground_lum: float = VfxSkid.pal_of(id)["top"].get_luminance()
	var cols: Array = []
	var worst: float = 0.0
	var worst_full: float = 0.0
	for kind in ["soil", "sand", "rock", "chip"]:
		var t_calm: Array = VfxVapour.dust_tones(kind, id, true)
		var t_full: Array = VfxVapour.dust_tones(kind, id, false)
		cols.append((t_calm[0] as Color).to_html(false))
		worst = maxf(worst, (t_calm[0] as Color).get_luminance() - ground_lum)
		worst_full = maxf(worst_full, (t_full[0] as Color).get_luminance() - ground_lum)
	var seen: Dictionary = {}
	for h in cols:
		seen[h] = true
	_check(seen.size() >= 3, "the dust takes the ground's colour (%s)" % ", ".join(PackedStringArray(cols)))
	_check(worst <= float(c["dust"]["lift_calm"]) + float(c["dust"]["tone_calm"]) + 0.005 and worst < worst_full, "with Reduce flashing on its lit side is within %.2f of the ground's brightness (%.2f with it off)" % [worst, worst_full])
	var ice_id: int = RenderBiomeLook.id_of("ice_sheet")
	var ice_lum: float = VfxSkid.pal_of(ice_id)["top"].get_luminance()
	var st: Color = VfxVapour.steam_tones("ice", ice_id, true)[0]
	_check(st.get_luminance() - ice_lum <= 0.17, "and steam on ice within %.2f of the ice's" % (st.get_luminance() - ice_lum))

	# the caps
	var flood := VfxVapour.new()
	flood.reset(3)
	flood.look_over = "ice"
	var most: int = 0
	for t in range(240):
		var evs: Array = []
		for k in range(12):
			evs.append({"type": "crater", "x": x0 + k * 200.0, "z": 0.0, "r": 200.0})
		for f in S.fighters:
			f.state = "launched"
			f.slide = 9000.0
			f.vx = 9000.0
			f.x = SimWrap.wrap(x0 + t * 150.0)
			f.y = WorldTerrain.groundY(S, f.x, f.z)
		flood.step(S, evs, 1.0 / 60.0, false)
		most = maxi(most, flood.count())
	var cap: int = int(c["dust"]["cap"]) + int(c["steam"]["cap"])
	_check(flood.dust.bits.size() <= int(c["dust"]["cap"]) and flood.steam.bits.size() <= int(c["steam"]["cap"]), "a flood keeps to the caps (%d of %d puffs at most)" % [most, cap])
	for f in S.fighters:
		f.state = "free"
		f.slide = 0.0
		f.vx = 0.0

	# a body into water, and hit-stop
	var wv := VfxVapour.new()
	wv.reset(3)
	var f0 = S.fighters[0]
	wv.step(S, [{"type": "splash", "x": f0.x, "y": 0.0, "n": 14, "z": 0.0}], 1.0 / 60.0, false)
	_check(wv.made[1] >= 4 and wv.made[0] == 0, "a body into water throws up steam (%d puffs)" % wv.made[1])
	var held: int = wv.made[1]
	wv.step(S, [{"type": "splash", "x": f0.x, "y": 0.0, "n": 14, "z": 0.0}], 0.1 / 60.0, true)
	_check(wv.made[1] == held, "nothing new in hit-stop")

	# one draw, however many
	var view := VfxVapourView.new()
	root.add_child(view)
	if view.multimesh == null:
		view._ready()
	var hub := VfxHub.new()
	hub.vapour = flood
	view.update(hub, x0 + 240.0 * 150.0, 1.0e9)
	_check(view.multimesh.instance_count == cap and view.count <= cap and view.count > 0, "one draw holds them all (%d drawn, room for %d)" % [view.count, view.multimesh.instance_count])
	view.queue_free()
	c["dust"]["enabled"] = shipped[0]
	c["steam"]["enabled"] = shipped[1]
