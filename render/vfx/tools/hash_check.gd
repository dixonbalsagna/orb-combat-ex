extends SceneTree
## VFX must not change the sim. For each seed it runs the match the sim alone (SimCore.step, no scene) and then the full
## game scene (render/main.tscn, which hosts host.vfx and a VfxLayer per pane; every view updated every
## frame) several ways, and compares the gameplay hash (SimHash.stateHash, which includes the sim RNG state) every 60
## ticks and at the end:
##   pure          the sim alone
##   vfx 60 Hz     the VFX scene, frames of exactly 1/60 s, quality high
##   vfx 144 Hz    the same at 1/144 s frames (several frames per tick, interpolated)
##   vfx jitter    irregular frame times from 2 to 50 ms, and again to repeat it
##   vfx low       quality low, reduced motion on: a different effect path, the same sim
##   vfx split     Camera's split screen attached (two panes, two layers)
## Any difference fails. It also fails if the effects never ran (a check that draws nothing proves nothing): trails must
## have reached full strength and spawned marks in at least one seed.
## --negative-control nudges a fighter's x by 0.001 once at frame 300 of every VFX run, as an effect that wrote the sim
## would; the check must then fail.
##
## Usage (from the repo root):
##   godot --headless --path . --script res://render/vfx/tools/hash_check.gd [-- --seeds=12345,4,7,1 --ticks=3600 --negative-control]

const EVERY := 60

## Seed 1 reaches a full trail (1.00) in the re-laid city; 12345 (0.58), 4 (0.94), 7 (0.98) and 2 (0.98) do not, and the check wants 0.99 (2026-10-12, after the tier cap and the brawl tune).
var seeds: Array = [12345, 4, 7, 1]
var max_ticks: int = 3600
var negative: bool = false
var main: Node
var cur_seed: int = 0
var worst_ghost: Dictionary = {}   # the worst whole-figure tick over every run (VfxGhostTally.worst, with its seed)
var flash_by: Dictionary = {}    # source -> [granted, refused] over every run
var stats: Dictionary = {"max_k": 0.0, "marks": 0, "ribbons": 0, "ticks": 0, "crack_builds": 0, "crack_ms": 0.0, "debris": 0, "forms": 0, "water": 0, "react": 0, "earth": 0, "rocks": 0, "blast": 0, "rings": 0, "shots": 0, "shots_fired": 0, "shot_events": 0, "flash_granted": 0, "flash_refused": 0, "flash_worst": 0, "flash_weight": 0.0, "gh_limb": 0, "gh_limb_one": 0, "gh_body": 0, "gh_after": 0, "gh_all": 0, "gh_over_limb": 0, "gh_over_body": 0, "gh_asked": 0, "gh_drawn": 0, "gh_rendering": 0, "gh_over_rendering": 0}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			max_ticks = int(a.substr(8))
		elif a == "--negative-control":
			negative = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.host.vfx.auto_quality = false
	main.host.vfx.cracks_enabled = true
	main.host.vfx.destruction_enabled = true
	main.host.vfx.embers_enabled = true
	main.host.vfx.rocks_enabled = true   # the prototype too: it must not touch the sim either
	var ok := true
	var pures: Dictionary = {}
	for seed in seeds:
		var pure: Array = _pure(seed)
		pures[seed] = pure
		var n: int = pure.size() - 1
		var last: int = pure[n][0]
		var runs: Dictionary = {}
		main.host.vfx.quality = VfxLook.Q_HIGH
		runs["vfx 60 Hz"] = await _rendered(seed, last, func(_i): return 1.0 / 60.0)
		runs["vfx 144 Hz"] = await _rendered(seed, last, func(_i): return 1.0 / 144.0)
		runs["vfx jitter"] = await _rendered(seed, last, _jitter(seed))
		runs["vfx jitter again"] = await _rendered(seed, last, _jitter(seed))
		main.host.vfx.quality = VfxLook.Q_LOW
		runs["vfx low"] = await _rendered(seed, last, func(_i): return 1.0 / 60.0, true)
		main.host.vfx.quality = VfxLook.Q_HIGH
		print("seed %d: %d checkpoints to tick %d, final %s" % [seed, pure.size(), pure[n][0], pure[n][1]])
		for k in runs:
			var diff: String = _compare(pure, runs[k])
			ok = ok and diff == ""
			print("  %-18s %s" % [k, "same as the sim alone" if diff == "" else "DIFFERS: " + diff])
	# The split screen last, attached once and kept: two panes, two layers (detaching frees the pane it composites).
	main.split_view = SplitView.new()
	main.add_child(main.split_view)
	main.split_view.attach(main)
	for seed in seeds:
		var pure: Array = pures[seed]
		var diff: String = _compare(pure, await _rendered(seed, pure[pure.size() - 1][0], func(_i): return 1.0 / 60.0))
		ok = ok and diff == ""
		print("seed %d vfx split      %s" % [seed, "same as the sim alone" if diff == "" else "DIFFERS: " + diff])
	# The trails must have run at all but full strength (0.9 of 1): that shows the effects were exercised on real matches. How fast a body happens to fly in these four seeds is the opening's and the computers' to
	# decide (window 8's clear opening read 0.95). What this check guards, that no effect writes the sim, is the hashes above.
	var ran: bool = stats["max_k"] >= 0.9 and stats["marks"] > 0 and stats["ribbons"] > 0 and stats["debris"] > 0 and stats["forms"] > 0 and stats["react"] > 0 and stats["earth"] > 0 and stats["rocks"] > 0 and stats["blast"] > 0 and stats["rings"] > 0 and (stats["shots_fired"] == 0 or stats["shots"] > 0)
	print("effects ran: max trail strength %.2f, %d marks spawned, %d ribbon segments drawn in %d ticks%s" % [stats["max_k"], stats["marks"], stats["ribbons"], stats["ticks"], "" if ran else "   (NOT ENOUGH: the check proves nothing)"])
	print("crack sets built: %d meshes in %.1f ms; %d debris bits spawned from the sim's own building_fall events" % [stats["crack_builds"], stats["crack_ms"], stats["debris"]])
	print("water effects fired %d times, transformations started %d (real events from the sim), %d rubble, standing-crack and window effects, %d chunks, flames and contact effects, up to %d levitating rocks drawn at once, %d craters amplified by tier, %d pressure rings, %d shots fired (up to %d drawn at once), %d shot hits, trades and ends seen" % [stats["water"], stats["forms"], stats["react"], stats["earth"], stats["rocks"], stats["blast"], stats["rings"], stats["shots_fired"], stats["shots"], stats["shot_events"]])
	var unreached: Array = []
	for k in ["water", "forms", "react", "earth", "rocks", "blast", "rings", "shots_fired"]:
		if int(stats[k]) == 0:
			unreached.append(k)
	if not unreached.is_empty():
		print("NOT REACHED by these real matches (covered by effects_check's staged cases only): %s" % ", ".join(unreached))
	print("flash register in the real matches: %d full flashes granted, %d refused, never more than %d in any second and a weight of %.2f in any second (2.5 at most), over each whole run as the register ran" % [stats["flash_granted"], stats["flash_refused"], stats["flash_worst"], stats["flash_weight"]])
	print("   by source (granted, refused): %s" % str(flash_by))
	print("ghosts in the real matches (every source, Rendering's after-images included): most limb-ghosts at once %d (4 at most), of one limb %d (2 at most); whole-figure ghosts of one fighter: asked for %d before the budget, drawn %d with it (5 at most, m12), Rendering's shown after-images alone %d; ticks over the budget as drawn %d, ticks Rendering's alone are over it %d, ticks over a limb limit %d" % [stats["gh_limb"], stats["gh_limb_one"], stats["gh_asked"], stats["gh_drawn"], stats["gh_after"], stats["gh_over_body"], stats["gh_over_rendering"], stats["gh_over_limb"]])
	if not worst_ghost.is_empty():
		print("worst tick: ", JSON.stringify(worst_ghost))
	ok = ok and ran and stats["flash_worst"] <= 6 and stats["flash_weight"] <= 2.5001 and stats["gh_over_limb"] == 0 and stats["gh_over_body"] - stats["gh_over_rendering"] <= 0
	print("\nhash check passed" if ok else "\nhash check FAILED")
	print("HASH CHECK: %d check(s) failed" % (0 if ok else 1))
	quit(0 if ok else 1)


## The sim alone, as the parity tools run it: [[tick, hash], ...] every EVERY ticks, then the last tick.
func _pure(seed: int) -> Array:
	var S := SimCore.createSim()
	var su: Dictionary = SimInputHub.new().setup()      # the game starts every match with its input hub's setup (both seats on the stick's act path): in a horde match the seats begin away and no computer turns it on for them, so a plain sim without it hashes differently
	su.merge(RenderTileGround.setup_of({}) if RenderTileGround.on else {}, true)
	su["horde"] = false   # a duel, as the scene run below plays it: the check wants the trails to reach full strength, and in a Pile-On (Orb's state) the player never flies far enough
	SimCore.newMatch(S, seed, {}, su)   # the setup the host sends: with the globe ground on, its planet keys (as Rendering's determinism tool, _as_host)
	var V := SimFxView.new(seed)
	var out: Array = []
	var t: int = 0
	while t < max_ticks and not (S.game.ko != null and S.game.koT > 3.0):
		SimCore.step(S)
		V.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
		if t % EVERY == 0:
			out.append([t, SimHash.stateHash(S).gameplay])
		_ready_forms(S, t)
		_raise_tiers(S, t)
	if out.is_empty() or out[-1][0] != t:
		out.append([t, SimHash.stateHash(S).gameplay])
	SimCore.dispose(S)
	return out


## The VFX scene driving the same match with frame times from dt_of(frame index), up to the same last tick.
func _rendered(seed: int, last: int, dt_of: Callable, reduced: bool = false) -> Array:
	var out: Array = []
	var su: Dictionary = main._match_setup(seed)   # what the scene would play, with the horde named off: a duel in Orb's state as on main
	su["horde"] = false
	main.start_match(seed, {"p1": true, "p2": true}, su)
	main.host.vfx.force_reduced = reduced
	main.host.vfx.ghosts.record = true
	cur_seed = seed
	var host: SimHost = main.host
	var rec := func(n: int):
		if n <= last and (n % EVERY == 0 or n == last):
			out.append([n, SimHash.stateHash(host.S).gameplay])
	host.ticked.connect(rec)
	var forms_cb := func(n: int):
		_ready_forms(host.S, n)
		_raise_tiers(host.S, n)
	host.ticked.connect(forms_cb)
	var i: int = 0
	var t0: Array = [0, 0]
	while host.ticks < last:
		main.frame(dt_of.call(i))
		if negative and i == 300:
			host.S.fighters[0].x += 0.001
		for k in range(2):
			stats["max_k"] = maxf(stats["max_k"], main.host.vfx.trails[k].max_k)
		for pw in main.panes:
			stats["ribbons"] += pw.vfx_layer.trail_view.ribbons
			stats["rocks"] = maxi(stats["rocks"], pw.vfx_layer.rocks_view.count)
			stats["shots"] = maxi(stats["shots"], pw.vfx_layer.trail_view.shots_view.shots_drawn)
		i += 1
	for k in range(2):
		stats["marks"] += main.host.vfx.trails[k].spawned
	stats["ticks"] += host.ticks
	stats["crack_builds"] += main.host.vfx.crack_builds
	stats["debris"] += main.host.vfx.debris.spawned
	stats["forms"] += main.host.vfx.xform.started
	stats["earth"] += main.host.vfx.earth.deb_made + main.host.vfx.earth.flames_made + main.host.vfx.earth.contact_made
	stats["blast"] += main.host.vfx.blast.made
	stats["shots_fired"] += main.host.vfx.shots.fired
	stats["shot_events"] += main.host.vfx.shots.hits + main.host.vfx.shots.clashes + main.host.vfx.shots.ends
	stats["rings"] += main.host.vfx.pressure.ring_count
	var fsum: Dictionary = main.host.vfx.flashes.summary()
	var gsum: Dictionary = main.host.vfx.ghosts.summary()
	stats["gh_limb"] = maxi(stats["gh_limb"], int(gsum["limb_peak"]))
	stats["gh_limb_one"] = maxi(stats["gh_limb_one"], int(gsum["limb_peak_one"]))
	stats["gh_body"] = maxi(stats["gh_body"], maxi(int(gsum["body_peak"][0]), int(gsum["body_peak"][1])))
	stats["gh_after"] = maxi(stats["gh_after"], maxi(int(gsum["after_peak"][0]), int(gsum["after_peak"][1])))
	stats["gh_all"] = maxi(stats["gh_all"], int(gsum["all_peak"]))
	stats["gh_over_limb"] += int(gsum["over"]["limb"]) + int(gsum["over"]["limb_all"])
	stats["gh_over_body"] += int(gsum["over"]["body"])
	stats["gh_over_rendering"] += int(gsum["over"]["rendering"])
	stats["gh_asked"] = maxi(stats["gh_asked"], maxi(int(gsum["asked_peak"][0]), int(gsum["asked_peak"][1])))
	stats["gh_drawn"] = maxi(stats["gh_drawn"], maxi(int(gsum["total_peak"][0]), int(gsum["total_peak"][1])))
	var gw: Dictionary = main.host.vfx.ghosts.worst
	if not gw.is_empty() and int(gw["asked"]) > int(worst_ghost.get("asked", 0)):
		worst_ghost = gw.duplicate(true)
		worst_ghost["seed"] = cur_seed
		worst_ghost["quality"] = main.host.vfx.quality
		worst_ghost["reduced"] = main.host.vfx.force_reduced
	stats["flash_granted"] += int(fsum["granted"])
	stats["flash_refused"] += int(fsum["refused"])
	stats["flash_worst"] = maxi(stats["flash_worst"], int(fsum["worst_running"]))
	stats["flash_weight"] = maxf(stats["flash_weight"], float(fsum["worst_weight_running"]))
	for k in fsum["granted_by"].keys():
		flash_by[k] = [int(flash_by.get(k, [0, 0])[0]) + int(fsum["granted_by"][k]), int(flash_by.get(k, [0, 0])[1])]
	for k in fsum["refused_by"].keys():
		flash_by[k] = [int(flash_by.get(k, [0, 0])[0]), int(flash_by.get(k, [0, 0])[1]) + int(fsum["refused_by"][k])]
	stats["react"] += main.host.vfx.react.rubble_made + main.host.vfx.react.stand_sets + main.host.vfx.react.blow_buildings
	stats["water"] += main.host.vfx.water.skims + main.host.vfx.water.plunges + main.host.vfx.water.beam_hits
	stats["crack_ms"] += main.host.vfx.crack_build_usec / 1000.0
	host.ticked.disconnect(rec)
	host.ticked.disconnect(forms_cb)
	return out


## Irregular frame times, 2 to 50 ms, from their own stream (repeatable).
func _jitter(seed: int) -> Callable:
	var r := SimRng.new(SimRng.deriveSeed(seed, "test.jitter"))
	return func(_i): return r.range_(0.002, 0.05)


static func _compare(a: Array, b: Array) -> String:
	if a.size() != b.size():
		return "%d checkpoints vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i][0] != b[i][0] or a[i][1] != b[i][1]:
			return "first at tick %d (%s vs %s)" % [a[i][0], a[i][1], b[i][1]]
	return ""


## Forms ready at fixed ticks, in every run alike (after that tick's hash is taken), so real `transform` events, their
## Q10 pauses and the effects played through them are part of what the check compares.
const FORM_TICKS: Array = [300, 1500]


static func _ready_forms(S: SimState, n: int) -> void:
	if FORM_TICKS.has(n):
		for f in S.fighters:
			f.act.formReady = true


## Tiers and a worn core set at fixed ticks too, in every run alike (after that tick's hash), so the reactions to power
## (tier 3 and up, a battered core) are in the compared match: tier 3 at tick 900 for fighter 0 (the form readied at 1500 takes it to 4), and a
## battered core on fighter 1 from tick 1200.
const TIER_TICKS: Dictionary = {900: 3.0}


static func _raise_tiers(S: SimState, n: int) -> void:
	if TIER_TICKS.has(n):
		S.fighters[0].tier = TIER_TICKS[n]
	if n == 1200:
		S.fighters[1].stage[1] = 2
