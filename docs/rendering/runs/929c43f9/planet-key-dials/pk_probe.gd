extends SceneTree
## Scratch probe (Rendering, planet-key-dials): SimHost.planet_key and the planet made ahead, with World's planet dials. Copied into a scratch tree as res://pkprobe/pk_probe.gd.

var fails: int = 0
var checks: int = 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	print(("ok    " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _with(setup: Dictionary, extra: Dictionary) -> Dictionary:
	var out: Dictionary = setup.duplicate()
	out.merge(extra, true)
	return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cold := {"intro": false, "planet": 4242, "planetGen": 2, "arena": {"cols": 2400}}
	var old_form: String = "%s/%d/%s/%s/%d" % [str(cold.planet), SimPlanetLoad.genOf(cold), str(cold.get("touch", 0)), var_to_str(cold.get("arena", {})), WorldPlanetSize.colsOf(cold)]
	var k0: String = SimHost.planet_key(cold)

	# the switch off (dials.json as World parks it)
	_ok(not WorldDials.enabled(), "off: dials.json enabled is false")
	_ok(k0 == old_form, "off: the key with no dials is the old key, byte for byte (%s)" % k0)
	_ok(SimHost.planet_key(_with(cold, {"dialCities": 2, "dialWater": -1})) == k0, "off: dials named in the setup do not move the key (the planet is the same)")

	# the switch on
	WorldDials.data()["enabled"] = true
	_ok(WorldDials.enabled(), "on: switched on for the probe")
	_ok(SimHost.planet_key(cold) == k0, "on: no dials named: the old key")
	_ok(SimHost.planet_key(_with(cold, {"dialCities": 0, "dialClimate": 0, "dialWater": 0})) == k0, "on: every dial at 0: the old key")
	var seen: Dictionary = {}
	for a in range(-2, 3):
		for b in range(-2, 3):
			for c in range(-2, 3):
				seen[SimHost.planet_key(_with(cold, {"dialCities": a, "dialClimate": b, "dialWater": c}))] = true
	_ok(seen.size() == 125, "on: 125 settings give 125 keys (got %d)" % seen.size())
	_ok(SimHost.planet_key(_with(cold, {"dialCities": 7})) == SimHost.planet_key(_with(cold, {"dialCities": 2})), "on: a step past the end is clamped as World clamps it (one planet, one key)")
	print("key with dials: ", SimHost.planet_key(_with(cold, {"dialCities": -2, "dialClimate": 1, "dialWater": 2})))

	# prefetch and start, as the game runs them (strict)
	var was: bool = SimPlanetLoad.strict
	SimPlanetLoad.strict = true
	var pre := SimHost.new()
	var sparse := _with(cold, {"dialCities": -2})
	var crowded := _with(cold, {"dialCities": 2})
	pre.prefetch(sparse)
	var a_job: SimPlanetLoad.Job = pre.pre_job
	_ok(a_job != null, "prefetch: Sparse starts making ahead")
	pre.prefetch_step()
	pre.prefetch(sparse)
	_ok(pre.pre_job == a_job, "prefetch: Sparse again leaves the work as it is")
	pre.prefetch(crowded)
	_ok(pre.pre_job != null and pre.pre_job != a_job, "prefetch: the dial moved to Crowded starts over")
	pre.prefetch(cold)
	_ok(pre.pre_job != null and pre.pre_job != a_job, "prefetch: and back to Normal starts over again")

	var c_host := SimHost.new()
	c_host.prefetch(_with(cold, {"dialWater": 2}))
	var made_ocean: SimPlanetLoad.Job = c_host.pre_job
	c_host.prefetch_step()
	c_host.new_match(7, {}, _with(cold, {"dialWater": -2}))
	_ok(c_host.loading() and c_host.load_job != null and c_host.load_job != made_ocean, "start: Start with Dry after Ocean was made ahead loads Dry, not Ocean's work")
	var d_host := SimHost.new()
	d_host.prefetch(_with(cold, {"dialWater": 2}))
	var made_ocean2: SimPlanetLoad.Job = d_host.pre_job
	d_host.prefetch_step()
	d_host.new_match(7, {}, _with(cold, {"dialWater": 2}))
	_ok(d_host.loading() and d_host.load_job == made_ocean2, "start: Start with Ocean after Ocean was made ahead takes up that work")
	SimPlanetLoad.strict = was

	print("PK PROBE: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
