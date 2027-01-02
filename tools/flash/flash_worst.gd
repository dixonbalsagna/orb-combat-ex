extends SceneTree
## Half 1 of the photosensitivity check (docs/tools/flash-check.md): plays the worst cases Legal names through the real game scene and writes the flash register's whole
## log for each, in normal and in reduced-flashing mode, for tools/flash/check-log.js to recount. Headless, one process, no window.
##   mash        both fighters human, walking into reach and mashing light (every 4 ticks each, staggered) with a heavy now and then
##   mashcity    the same mash in the re-laid city: the fighters set down beside its tallest tower, the towers at their backs (Rendering, docs/rendering/lanes-camera-flash.md clip 1)
##   signaturecity  the signature scene started beside the tallest tower of the re-laid city (Legal's list, RL-128)
##   rushcity    P1 sprints along the front street past the towers and the crowd, turning every 150 ticks; the AI fights him (camera travel at speed over contrasty scenery)
##   clash       both human, ki kept full, both firing the signature together from range, again and again, so beams meet (_clash)
##   signature   P1 human firing the signature on a cycle against the AI
##   transform   AI against AI, the form made ready for both at fixed ticks three times (tier 1 to 4: the game never goes past 4), so the transformation plays through again and again
##   collapse    AI against AI, with building collapses staged in the sim's own way (WorldStructures.explode through a row of towers, again and again)
##   ai          the real AI matches of hash_check (seeds 12345, 4, 7), forms readied at 300 and 1500, a tier raised at 900
## The scenes are driven through the real input path (host.key_down) and the real scene (main.frame); the only direct writes into the sim are the ones hash_check
## already makes (formReady, tier), ki refills for the signature cases and the explosions of `collapse`. Nothing here reads a figure out of the register to decide a run:
## the rows are written out and the Node tool recounts them.
##
## Usage (from the repo root):
##   godot --headless --path . --script res://tools/flash/flash_worst.gd [-- --out=build/flash --only=mash,clash --ticks=1800 --seeds=12345,4 --budget --hold --merge-zoom]
## --negative-control adds four unrefusable flashes (the register's `note`) at ticks 100 to 130 of every run: check-log.js must then FAIL, which proves the chain from the register's log to the verdict can fail.
## Exit 0 when every run was played and written (the verdict is check-log.js's), 1 on a tool error. At most one Godot process; the scenes run one after another.

const DT: float = 1.0 / 60.0
const FORM_TICKS: Array = [300, 1500]
## The scenarios, their lengths and the AI-match set (seeds and pairings) are tools/flash/sources.json's, so the headless runs, check-log.js and run-pixels.mjs read one list.
const SOURCES: String = "res://tools/flash/sources.json"
## Which slots are AI (true) in each scenario.
const AI_SLOTS: Dictionary = {"mash": [false, false], "mashcity": [false, false], "clash": [false, false], "signature": [false, true], "signaturecity": [false, true], "rushcity": [false, true], "transform": [true, true], "collapse": [true, true], "ai": [true, true], "plumedesert": [false, false], "plumeice": [false, false], "plumevolc": [false, false], "mashdummy": [false, true], "ring": [false, true], "launchai": [false, true], "clashcity": [false, false], "signaturedummy": [false, true], "blastdummy": [false, true], "hithouse": [false, false], "hittower": [false, false], "sentchain": [false, false], "sentembed": [false, false], "sentbounce": [false, false], "sentglance": [false, false], "sentrow": [false, false], "sentknock": [false, false], "sentrowfast": [false, false]}
## VFX's posed sends into buildings (_sent; Legal RL-473), with the meeting on and the walls off as the next copy has them. Not in sources.json, so the standing gate does not play them: each runs only when --only names it.
const POSED: Array = ["hithouse", "hittower", "sentchain", "sentembed", "sentbounce", "sentglance", "sentrow", "sentknock", "sentrowfast"]
const POSED_TICKS: int = 300
const SENT_AT: int = 60          # the send leaves on this tick: the frames before it are the still picture it is measured from
## Where each send leaves from (steps of 773 units east of the pair's start) and how hard (times the sender's own launch speed). Found by trying them on 21 December: the run file's events say what one met, and a
## scene that meets no building is no reading.
const SENDS: Dictionary = {"hithouse": [19, 1.0], "hittower": [43, 0.6], "sentchain": [45, 1.8], "sentembed": [46, 1.0], "sentbounce": [47, 1.0], "sentglance": [51, 0.6]}
## The straight sends (no aim, as a knock or a throw flies): the speed. They play on touch-down 1 of the game's planet, where houses stand across the fighting line; on its default touch-down none does.
const STRAIGHT: Dictionary = {"sentrow": 4200.0, "sentknock": 2500.0, "sentrowfast": 9000.0}

## Named scenes that are not in sources.json (the standing gate does not play them; tools/flash/struggle-read.mjs does). Each plays one of the scenes above with the match's
## mode said outright: on Orb's switches a match that names no mode is a Pile-On, so `clash` and `signature` alone play as Pile-On there.
##   struggle    `signature` one on one: the computer fires back and two beams push against each other (from about tick 700 on Orb's switches)
##   single      `signature` one on one, cut off before the computer answers: its lone beams, which hit (ticks 61 and 361 on Orb's switches)
##   struggle2   `clash` one on one: two players, the same push from about tick 160
##   pilebeam    `signature` as a match that names no mode plays it: on Orb's switches the Pile-On, a horde round the pair
##   brawl       one on one, a plain brawl and no signature from player one: the light tapped, a heavy every 96 ticks, against the computer
##   pilebrawl   the same presses as a match that names no mode plays them: the Pile-On
const NAMED: Dictionary = {"struggle": ["signature", 1020, true], "struggle2": ["clash", 540, true], "single": ["signature", 460, true], "pilebeam": ["signature", 180, false], "brawl": ["brawl", 720, true], "pilebrawl": ["brawl", 720, false]}
## --hide=beam,effects,particles,heads,figures: the pieces left out of the captured picture (the sim runs as ever), to find what carries a count
const HIDEABLE: Array = ["beam", "effects", "particles", "heads", "figures"]

var main: Node
var hide: Array = []
var entrance: bool = false          # --entrance: a named scene opens as a player's match does (the brawls otherwise start with no entrance and no start of the game's own)
var motion_reduced: bool = false   # --motion=reduced: the player's Reduced motion option on. Off otherwise, as the game ships: a run's mode (--modes) is Reduce flashing alone (Legal RL-541)
var planet_size: String = ""       # --planet-size=big: the planet's size (World's sizes.json), as a player picks it on the setup page. The planet itself is the seed's, as it was. "" the game's own
var destruction_asked: bool = false   # --destruction=on: shrapnel, dust and holes in a named scene. Otherwise a named scene has them as the game ships them (RL-541); the gate's worst cases keep them on
var heldcam: int = -1            # --heldcam=T: from tick T the whole view stays: the camera and the planet frame the world is drawn in; the match and the ground go on
var held_live_place: bool = false   # --held-live-place: the held view takes the live planet frame, as it did until 2026-12-26 and a send turned the ground under it (tools/flash/held-check.mjs's control)
var _held_frame = null
var _held_at: Array = []         # [planet direction, the pixel it landed on as the view was held], far ground to near
var _held_worst: float = 0.0     # the furthest any of them has moved since, in pixels of the 1280-wide view
var _held_moved_at: int = -1     # the first tick one was more than a pixel off
var _hidden: Dictionary = {}
var out_dir: String = "build/flash"
var only: Array = []
var tick_override: int = 0
var defs: Dictionary = {}
var slots_override: Array = []
var seed_override: Array = []
var posed_meet: bool = true      # --meet=off: the posed sends with the meeting and its look off (the "before" of a side-by-side)
var posed_walls: bool = false    # --walls=on: the posed sends with the buildings solid to every body as well
var posed_look: bool = true      # --look=off: the meeting on, VFX's pieces for it off (the control that says what is theirs)
var _sent_gone: bool = false     # this run's posed send has left
var _sent_from: float = 0.0      # where the pair started, for SENDS
var held: Dictionary = {}        # key code -> true: what this tool has pressed, so a key is only sent when it changes
var events: Dictionary = {}      # event type (and beam_outcome:kind) -> count, for the run being played
var marks: Dictionary = {}       # the ticks of the events a nightly window is there to hold (tools/flash/window-check.mjs): "beam_outcome:<kind>", "building_fall", "shot_hit", "sig"
var body_on: Array = [false, false]
var body_starts: Array = [[], []]   # per fighter, the ticks at which the body hit flash began (by the rule Rendering uses)
var failed: bool = false
var trace: bool = false
var _clear_data: float = -1.0   # planet.json touchClear as the data has it (_stage_opening)
var negative: bool = false
var VARIANT: int = 0           # --variant=N: a different run of a fixed scene (the pair set down N x 450 units further along the world)
var capture_dir: String = ""        # --capture=<dir>: a picture of every tick after --skip, one PNG a tick, in <dir>/<scenario>-<normal|reduced>/ (a NATIVE capture, ADR 0016's spike: needs a display, never --headless)
var cap_size: Vector2i = Vector2i(960, 540)   # --size=WxH: the capture's picture size (the web nightly's 960x540)
var cap_skip: int = 0            # --skip=N: ticks played before the first picture (a window of a clip)
var cap_modes: Array = [false, true]   # --modes=normal|reduced: which mode(s) to play (a capture is usually one)
var vpn: SubViewport = null
var budget: bool = false         # --budget: Camera's travel budget on (SplitRig.travel_budget, off by default), as the web hook's `budget=1`
var merge_zoom: bool = false     # --merge-zoom: Camera's merge-zoom limit on (SplitRig.merge_zoom_limit, off by default), as the web hook's `mergezoom=1`
var hold: bool = false           # --hold: Camera's launch hold on (SplitRig.launch_hold, off by default), as the web hook's `hold=1`


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--heldcam="):
			heldcam = int(a.substr(10))
		elif a == "--held-live-place":
			held_live_place = true
		elif a.begins_with("--hide="):
			hide = Array(a.substr(7).split(",", false))
			for h in hide:
				if not HIDEABLE.has(h):
					push_error("--hide takes %s, not %s" % [", ".join(HIDEABLE), h])
					quit(2)
					return
		elif a == "--negative-control":
			negative = true
		elif a.begins_with("--variant="):
			VARIANT = int(a.substr(10))
		elif a == "--budget":
			budget = true
		elif a == "--hold":
			hold = true
		elif a == "--merge-zoom":
			merge_zoom = true
		elif a.begins_with("--meet="):
			posed_meet = a.substr(7) != "off"
		elif a.begins_with("--walls="):
			posed_walls = a.substr(8) == "on"
		elif a.begins_with("--look="):
			posed_look = a.substr(7) != "off"
		elif a == "--trace":
			trace = true
		elif a.begins_with("--ticks="):
			tick_override = int(a.substr(8))
		elif a.begins_with("--capture="):
			capture_dir = a.substr(10)
		elif a.begins_with("--size="):
			var wh: PackedStringArray = a.substr(7).split("x")
			if wh.size() == 2:
				cap_size = Vector2i(int(wh[0]), int(wh[1]))
		elif a.begins_with("--skip="):
			cap_skip = int(a.substr(7))
		elif a.begins_with("--modes="):
			cap_modes = [a.substr(8) == "reduced"] if a.substr(8) in ["normal", "reduced"] else [false, true]
		elif a.begins_with("--slots="):
			slots_override = Array(a.substr(8).split(","))
		elif a == "--entrance":
			entrance = true
		elif a.begins_with("--motion="):
			motion_reduced = a.substr(9) == "reduced"
		elif a.begins_with("--planet-size="):
			planet_size = a.substr(14)
		elif a.begins_with("--destruction="):
			destruction_asked = a.substr(14) == "on"
		elif a.begins_with("--seeds="):
			seed_override = Array(a.substr(8).split(",")).map(func(s): return int(s))
	if capture_dir != "" and DisplayServer.get_name() == "headless":
		push_error("--capture needs a real renderer (a display, with Mesa's software GL on a runner): a headless run draws nothing")
		quit(2)
		return
	if capture_dir != "":
		RenderTileField.steady_fill = true   # as the web capture hook does: the ground's fill runs by the work done, not by how long a frame took, so the pictures don't depend on the machine's speed; the figures run by the sim's clock
		UiHud.notice_auto = false   # as the web capture hook does (main.gd, --flashcap): a capture run starts on the scene, with no notice card in front of it. Nobody sees the picture's window (a hidden desktop, a virtual display); the pictures are read by the analyser
	var jf := FileAccess.open(SOURCES, FileAccess.READ)
	if jf == null:
		push_error("cannot read %s" % SOURCES)
		quit(1)
		return
	defs = JSON.parse_string(jf.get_as_text())
	jf.close()
	vpn = SubViewport.new()
	vpn.size = cap_size if capture_dir != "" else Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	# the compositor the game runs: Camera's cut-in strip, cut dip and transformation cuts ask the register themselves, and a tool's main has none unless the tool attaches it
	var sv := SplitView.new()
	main.split_view = sv
	main.add_child(sv)
	main._sync_split_options()
	sv.attach(main)
	if budget:
		sv.set_travel_budget(true)
	if hold:
		sv.set_launch_hold(true)
	if merge_zoom:
		sv.set_merge_zoom_limit(true)
	main.host.vfx.auto_quality = false
	main.host.vfx.destruction_enabled = true
	if not DirAccess.dir_exists_absolute(_abs(out_dir)):
		DirAccess.make_dir_recursive_absolute(_abs(out_dir))
	var written: int = 0
	var roster: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/fighters/roster.json"))
	var list: Array = (defs["scenarios"] as Array).duplicate()
	for posed in POSED:
		if only.has(posed):
			list.append({"id": posed, "ticks": POSED_TICKS})
	for named in NAMED:
		if only.has(named):
			list.append({"id": named, "ticks": NAMED[named][1]})
	for sd in list:
		var sc: String = str(sd["id"])
		if not only.is_empty() and not only.has(sc):
			continue
		# the runs of a scenario: `ai` is one per pairing of sources.json, the others the default pair with the one seed
		var runs: Array = []
		if sd.get("pairings", false):
			for pr in defs["pairings"]:
				runs.append({"slots": pr["slots"], "seeds": pr["seeds"]})
		elif sd.has("slotsList"):
			# one run for each of the scenario's own pairings or rings (a dummy scene per fighter, a ring of three to five bodies): sources.json's `slotsList`, one seed
			for sl in sd["slotsList"]:
				runs.append({"slots": sl, "seeds": [12345]})
		else:
			runs.append({"slots": [], "seeds": [12345]})
		if not slots_override.is_empty():
			runs = [{"slots": slots_override, "seeds": runs[0]["seeds"]}]
		for r in runs:
			var sl: Array = r["slots"]
			var default_pair: bool = sl.is_empty() or (sl.size() == 2 and str(sl[0]) == str(roster[0]) and str(sl[1]) == str(roster[1]))
			var label: String = "" if default_pair else "-" + "-".join(sl)
			var seeds: Array = seed_override if not seed_override.is_empty() else r["seeds"]
			for seed in seeds:
				for reduced in cap_modes:
					var run: Dictionary = await _play(sc, int(seed), reduced, int(sd["ticks"]), [] if default_pair else sl)
					var name: String = "flash-%s-%s%s%s.json" % [sc, "reduced" if reduced else "normal", label, "" if r["seeds"].size() == 1 else "-%d" % int(seed)]
					var f := FileAccess.open(_abs(out_dir).path_join(name), FileAccess.WRITE)
					if f == null:
						push_error("cannot write %s" % name)
						failed = true
						continue
					f.store_string(JSON.stringify(run))
					f.close()
					written += 1
					var s: Dictionary = run["summary"]
					print("%-10s %-8s seed %-6d %4d ticks: %3d asks, %3d granted, worst %d in 60 ticks (the register's own figure), events %s" % [sc, "reduced" if reduced else "normal", int(seed), run["ticks"], run["rows"].size(), s["granted"], s["worst_second"], _top(run["events"])])
	print("wrote %d run files to %s" % [written, _abs(out_dir)])
	quit(1 if failed or written == 0 else 0)


static func _abs(p: String) -> String:
	return p if p.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(p)


static func _top(ev: Dictionary) -> String:
	var keys: Array = ["damage", "beam_outcome", "transform", "building_fall", "tier_up", "shot_hit", "shot_clash"]
	var parts: Array = []
	for k in keys:
		parts.append("%s %d" % [k, int(ev.get(k, 0))])
	return ", ".join(parts)


func _play(sc: String, seed: int, reduced: bool, ticks: int, slots: Array = []) -> Dictionary:
	VfxBiome.override_biome = ""      # the plume clips force a biome for their own run only (_plume)
	var base: String = NAMED[sc][0] if NAMED.has(sc) else sc     # the scene that drives it
	var ai: Array = [false, true] if base == "brawl" else AI_SLOTS[base]   # the brawl is only ever a named scene: Rendering's capture hook has no slot for it
	var ai_set: Dictionary = {"p1": ai[0], "p2": ai[1]}
	for i in range(2, slots.size()):
		ai_set["p%d" % (i + 1)] = sc == "ring"   # the ring's bodies past the pair fight; any other scene's stand
	_stage_opening(sc)
	var setup = null if slots.is_empty() else {"slots": slots}
	if POSED.has(sc):
		setup = {"startTier": 4, "intro": false, "horde": false, "meet": posed_meet, "walls": posed_walls}
	if STRAIGHT.has(sc):
		setup.merge({"planet": 7, "touch": 1, "planetGen": 3})
	_sent_gone = false
	main.host.vfx.destruction_enabled = not POSED.has(sc)      # posed: as the game draws it, with a fall Rendering's alone
	if NAMED.has(sc):   # what the copy is read on: a player's game
		main.host.vfx.destruction_enabled = VfxLook.DESTRUCTION_DEFAULT or destruction_asked
	var picked: bool = main._mode_picked
	if NAMED.has(sc) and NAMED[sc][2]:
		main._mode_picked = true      # one on one by name
	if planet_size != "":
		main._size_picked = planet_size   # (New match's own way to keep the size picked at Start: main.gd, _planet_setup)
	if entrance and setup == null:
		# as a player gets it: the game's own setup, with the entrance and its own start, which a tool's main leaves out
		if sc == "pilebrawl" or sc == "pilebeam":
			main._horde = true      # the start menu's Pile-On
		main.manual = false
		setup = main._match_setup(seed)
		main.manual = true
		print("entrance on: %s, pile-on: %s" % [str(setup.has("intro")), str(setup.get("horde", false))])
	# Reduced motion is the player's own option and stays as it ships (off) unless asked for by name. It is set before the match, so the fighters' views take it, and animation's switch with it (main sets that only when it is not manual)
	if motion_reduced:
		main.ui_hud.opts["reduced_motion"] = true
	RenderAnim.reduced_motion = bool(main.ui_hud.opts.get("reduced_motion", false))
	if planet_size != "" and setup != null:
		setup["planetSize"] = planet_size
	main.start_match(seed, ai_set, setup)
	if planet_size != "":   # say what is played, and end red when it isn't what was asked: a film of the wrong planet looks like the right one
		var plays: String = WorldPlanetSize.nameOf(main.host.setup_used)
		print("planet %d, %s asked, %s plays, %.0f units round" % [int(main.host.setup_used.get("planet", -1)), planet_size, plays, SimConst.W])
		if plays != planet_size:
			push_error("--planet-size=%s: this scene plays %s" % [planet_size, plays])
			failed = true
	var host: SimHost = main.host
	# the clip's mode is UI's Reduce flashing as well: main.frame copies the option into the register and the look (the calm ground), and the option defaults to ON, so without this a "normal" clip was the calm look too
	main.ui_hud.opts["reduce_flashing"] = reduced
	_release_all()
	_claim_pads(ai)
	_hidden.clear()
	events.clear()
	marks.clear()
	body_on = [false, false]
	body_starts = [[], []]
	var cb := func(evs: Array, _lines: Array):
		if NAMED.has(sc) and host.S.game.clash != null:      # when the two beams start and stop pushing: the reader counts the hold and the end apart
			if not marks.has("struggle:first"):
				marks["struggle:first"] = [host.ticks]
			marks["struggle:last"] = [host.ticks]
		for e in evs:
			events[e.type] = int(events.get(e.type, 0)) + 1
			var mark: String = "beam_outcome:%s" % str(e.kind) if e.type == "beam_outcome" else ("sig" if e.type == "attack" and str(e.kind) == "sig" else (str(e.type) if e.type in ["building_fall", "shot_hit"] else ""))
			if mark == "" and NAMED.has(sc) and e.type == "damage":      # what proves a plain brawl was one
				mark = "damage"
			if mark != "":
				if not marks.has(mark):
					marks[mark] = []
				marks[mark].append(host.ticks)
			if e.type == "cue" and str(e.kind) in ["beam_struggle", "beam_fire"]:      # what the reader proves a scene by and takes its stretches from
				var cue_mark: String = "cue:%s" % str(e.kind)
				if not marks.has(cue_mark):
					marks[cue_mark] = []
				marks[cue_mark].append(host.ticks)
			if e.type == "beam_outcome":
				var k: String = "beam_outcome:%s" % str(e.kind)
				events[k] = int(events.get(k, 0)) + 1
			elif e.type == "attack" and str(e.kind) == "sig":
				var k2: String = "sig:%s" % str(host.S.fighters[int(e.actor)].id)
				events[k2] = int(events.get(k2, 0)) + 1
	host.drained.connect(cb)
	_held_frame = null
	_held_at = []
	_held_worst = 0.0
	_held_moved_at = -1
	if heldcam >= 0:
		main.set("film_cam", _held_cam)
	var total: int = tick_override if tick_override > 0 else ticks
	var reduced_seen: bool = false
	var calm_seen: bool = false         # PaneWorld.flash_calm on the last tick: the look of the mode (the calm ground), which the register alone does not show
	var rf_seen: bool = false           # the register's reduced-flashing flag on the last tick: what main.frame copied from the option
	var motion_seen: bool = false       # the effects' reduced motion on any tick: what the film really played
	var guard: int = 0
	while host.ticks < total and guard < total * 4 + (6000 if capture_dir != "" else 0):   # a drawn run also waits out the match start and the boot, a frame at a time
		# with the entrance on, a beam scene gives no input before tick 20: a stick at tick 1 skipped the entrance before it was drawn (the brawls first press at 20)
		if not (entrance and base != "brawl" and host.ticks < 20):
			_drive(base, host.ticks, host.S)
		if negative and [100, 110, 120, 130].has(host.ticks):
			host.vfx.flashes.note("explosion", host.S.tick)   # four flashes the register cannot refuse in 30 ticks: the count must fail
		var before: int = host.ticks
		if capture_dir != "" and main.ui_hud._pm_open:
			main.ui_hud._pm_close("resume")   # a window that never has focus (a hidden desktop, a virtual display) is "focus lost" to the HUD, which pauses a match with a person playing (docs/ui/focus-pause.md): a capture goes on
		main.frame(DT)
		guard += 1
		if capture_dir != "" and host.ticks == before:
			await process_frame   # the match start and the boot (shader warm-up) need real frames to move on; the headless run has none to wait for
		if trace and host.ticks != before and host.ticks % 60 == 0:
			var S2: SimState = host.S
			print("  t%d dx %.0f  %s/%s  hp %.0f/%.0f  ki %.0f/%.0f  ai %s/%s  held %s" % [host.ticks, SimWrap.sdx(S2.fighters[0].x, S2.fighters[1].x), S2.fighters[0].state, S2.fighters[1].state, S2.fighters[0].hp, S2.fighters[1].hp, S2.fighters[0].ki, S2.fighters[1].ki, S2.fighters[0].ai != null, S2.fighters[1].ai != null, held.keys()])
		if capture_dir != "" and host.ticks != before and host.ticks > cap_skip:
			await _picture(sc, reduced, host.ticks - cap_skip)
		if heldcam >= 0 and host.ticks != before and _held_frame != null:
			_watch_held(host.ticks)
		if host.ticks != before:
			_watch_body(host.S, host.ticks)
			reduced_seen = reduced_seen or host.vfx.flashes.reduced
			motion_seen = motion_seen or host.vfx.reduced_motion
			calm_seen = PaneWorld.flash_calm
			rf_seen = host.vfx.reduced_flashing
	host.drained.disconnect(cb)
	if heldcam >= 0:
		_say_held()
	_release_all()
	main._mode_picked = picked
	if not hide.is_empty():
		events["hidden_nodes"] = _hidden.size()
	var fl = host.vfx.flashes
	var sm: Dictionary = fl.summary()
	return {
		"planet_size": String(host.setup_used.get("planetSize", "")), "planet": int(host.setup_used.get("planet", -1)),   # the world this run played: a native reading is set beside the web's only on the same one
		"scenario": sc, "seed": seed, "slots": [str(host.S.fighters[0].id), str(host.S.fighters[1].id)], "reduced": reduced, "reduced_seen": reduced_seen, "reduce_flashing": rf_seen, "reduced_motion": motion_seen, "destruction": bool(host.vfx.destruction_enabled), "flash_calm": calm_seen, "ticks": host.ticks, "cap": sm["cap"],
		"rows": fl.log_rows(), "asked": int(sm["granted"]) + int(sm["refused"]), "summary": sm, "events": events.duplicate(), "marks": marks.duplicate(true),
		"proxy": {"body_hit": {"seconds": RenderLook.HIT_FLASH_S, "worst_per_fighter": [_worst_starts(body_starts[0]), _worst_starts(body_starts[1])], "worst_flashes_per_second": maxi(_worst_starts(body_starts[0]), _worst_starts(body_starts[1])), "starts": [body_starts[0].size(), body_starts[1].size()]}},
	}


## One picture of the tick just played (a native capture; ADR 0016's spike): the viewport after it has drawn, as a PNG. Needs a real renderer: a headless run draws nothing and says so.
func _picture(sc: String, reduced: bool, n: int) -> void:
	var dir: String = _abs(capture_dir).path_join("%s-%s" % [sc, "reduced" if reduced else "normal"])
	if n == 1:
		DirAccess.make_dir_recursive_absolute(dir)
		var cj := FileAccess.open(dir.path_join("clip.json"), FileAccess.WRITE)
		cj.store_string(JSON.stringify({"scenario": sc, "reduced": reduced, "reduce_flashing": reduced, "reduced_motion": bool(main.ui_hud.opts.get("reduced_motion", false)), "destruction": bool(main.host.vfx.destruction_enabled), "fps": 60, "native": true, "size": [cap_size.x, cap_size.y]}))
		cj.close()
	if not hide.is_empty():
		_hide(vpn)
	await RenderingServer.frame_post_draw
	var img: Image = vpn.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("no picture: the viewport drew nothing (a headless run, or no GL)")
		failed = true
		return
	img.save_png(dir.path_join("frame-%06d.png" % n))


func _held_cam(fr: SplitFrame, S: SimState, _a: float) -> void:
	if main.host.ticks < heldcam:
		return
	if _held_frame == null:
		_held_frame = fr.duplicate()
		_held_frame.cut = false
		_held_frame.place = fr.place.duplicate()
		if _held_frame.place.size() != 7 and S.frame != null:   # no heading of the rig's own: the world is drawn in the sim's frame, which a send turns
			var sf = S.frame
			_held_frame.place = PackedFloat64Array([sf.px, sf.py, sf.pz, sf.tx, sf.ty, sf.tz, sf.x0])
	var f: SplitFrame = _held_frame.duplicate()
	if held_live_place:
		f.place = fr.place
	main.split_frame = f


## Is the held view held? Nine pieces of the planet, far ground to near, noted with the pixel each landed on as the view
## was held, then placed again each tick as the tile ground places them (render/shaders/bend.gdshaderinc globe_place). A
## turn of the planet, the drawn frame or the camera moves them; the ground being dug does not.
func _watch_held(tick: int) -> void:
	var tg = main.pane._tiles
	if tg == null or tg._reff <= 0.0:
		return
	var R: float = tg._reff
	var cam: Camera3D = main.pane.cam_rig
	if _held_at.is_empty():
		for x in [-900.0, 0.0, 900.0]:
			for z in [-2400.0, -800.0, 0.0]:
				var v := Vector3(cos(z / R) * sin(x / R), cos(z / R) * cos(x / R), sin(z / R))
				var d: Vector3 = tg._hd * v.x + tg._pv * v.y + tg._sd * v.z
				_held_at.append([d, cam.unproject_position(Vector3(R * v.x, R * v.y - R, R * v.z))])
		return
	for e in _held_at:
		var d: Vector3 = e[0]
		var off: float = cam.unproject_position(Vector3(R * d.dot(tg._hd), R * d.dot(tg._pv) - R, R * d.dot(tg._sd))).distance_to(e[1])
		_held_worst = maxf(_held_worst, off)
		if off > 1.0 and _held_moved_at < 0:
			_held_moved_at = tick


func _say_held() -> void:
	if _held_at.is_empty():
		print("HELD not checked: no round ground, or the run ended before tick %d" % (heldcam + 1))
	elif _held_moved_at < 0:
		print("HELD view kept from tick %d: far and near ground within %.1f px" % [heldcam, _held_worst])
	else:
		print("HELD view MOVED: %.0f px at the worst, first past a pixel at tick %d: not a held reading" % [_held_worst, _held_moved_at])
		failed = true


## The body hit flash is Rendering's (fighter_view.gd: white while T - hurtT < HIT_FLASH_S) and is not under the register, so it is counted here from the same
## sim field and the same constant: a start is the tick the white comes on after it was off.
func _watch_body(S: SimState, tick: int) -> void:
	for i in range(2):
		var f = S.fighters[i]
		var on: bool = S.T - f.hurtT < RenderLook.HIT_FLASH_S and S.T >= f.hurtT
		if on and not body_on[i]:
			body_starts[i].append(tick)
		body_on[i] = on


static func _worst_starts(ts: Array) -> int:
	var best: int = 0
	for i in range(ts.size()):
		var k: int = 0
		for j in range(i, ts.size()):
			if int(ts[j]) < int(ts[i]) + 60:
				k += 1
			else:
				break
		best = maxi(best, k)
	return best


# ------------------------------------------------------------------ input
## Humans play through pads (device 0 for slot 0, device 1 for slot 1) because that is the hub's two-human path: two players cannot both be on the keyboard until a
## second device has joined. A pad's first press claims the first free slot, so each is claimed by a harmless button in order. Buttons are the arena layout's:
## west light (X), north medium (Y), east heavy (B); the signature is RT held plus east; the stick walks.

func _btn(dev: int, name: String, down: bool) -> void:
	var k: String = "%d:%s" % [dev, name]
	if down == held.has(k):
		return
	if down:
		held[k] = true
	else:
		held.erase(k)
	main.host.hub.pad_button(dev, name, down)


func _stick(dev: int, x: float) -> void:
	var k: String = "%d:stick" % dev
	var v: float = signf(x)
	if held.get(k, 0.0) == v:
		return
	held[k] = v
	main.host.hub.pad_stick(dev, v, 0.0)


func _release_all() -> void:
	held.clear()
	main.host.release_all()


## Both human slots claimed in order (a pad that has not joined cannot move a stick).
func _claim_pads(ai: Array) -> void:
	for dev in range(2):
		if not ai[dev]:
			main.host.hub.pad_button(dev, "back", true)
			main.host.hub.pad_button(dev, "back", false)
			main.host.take_players()


## A tap: down for the first two ticks of every `gap`, shifted by `phase`.
static func _tap(t: int, gap: int, phase: int) -> bool:
	return ((t + phase) % gap) < 2


## The clash: both human, ki kept full, a signature and its answer from range, so beams meet more than once and inside the measured window.
## Since sig-off-face (rulings-2026-12-20 sections 5 and 7: RT + B is the plain B) the signature is the stick's beam held to its top: RB and the
## right stick toward the rival, held for the top stage's ticks (its ladder by its power, ownMove.stageTicks), then let go. Two beams let go
## together don't meet as an answer, so the second is the answer: 10 ticks after the first is let go, the other presses RB toward the shooter
## (the stick's fire-back while the beam's window is open; with the beam trial on, Orb's state, its own beam, held 20 ticks and let go,
## meeting the first in the air). The stick is the pad's, read on the screen: each fighter's push toward the rival starts as the world's way and turns over once if the
## game reads it as away (its hold not taken two ticks in), then holds. Nothing for the first 90 ticks (a clip's first 60 frames count no
## change); then every 250 ticks the shooter and the answer, the shooter taking turns; the last 70 of each they walk apart if near, so the
## next is from range. The same in render/tools/flash_capture.gd.
func _clash(t: int, S: SimState) -> void:
	for f in S.fighters:
		f.ki = 100.0
	var c: int = maxi(0, t - 90) / 250
	var u: int = (t - 90) % 250
	var on: bool = t >= 90 and u < 180
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	if t >= 90 and u >= 180 and absf(dx) < 900.0:
		_stick(0, -signf(dx))
		_stick(1, signf(dx))
	else:
		_walk(S, 1500.0)
	var a: int = c % 2   # the shooter, taking turns
	var A = S.fighters[a]
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[maxi(1, DirBeamMove.stageCount(A)) - 1]) + 2
	for d in range(2):
		var f = S.fighters[d]
		var o = S.fighters[1 - d]
		var h0: int = 0 if d == a else hold + 10   # the hold's first tick
		var h1: int = hold if d == a else hold + 30   # ... and its let-go
		var holding: bool = on and u >= h0 and u < h1
		var sk: String = "%d:sign" % d
		if not held.has(sk):
			held[sk] = 1.0
		if holding and u == h0 + 2 and (d == a or DirBeamSpace.on()) and DirStick._g(f, DirStick.ST_ON) == 0:   # (a hold is due: the shooter's, or the answer's own beam with the trial on; the trial off, the answer is the fire-back, no hold)
			held[sk] = -float(held[sk])   # read as away: the screen's right is the other way for this fighter
			holding = false   # (a tick let go, then pushed again)
		var ws: float = signf(SimWrap.sdx(f.x, o.x)) * float(held[sk])
		_btn(d, "rb", holding)
		_rstick(d, ws if holding else 0.0)


## The right stick, along x (the strike stick: its beam with RB held), sent only when it changes.
func _rstick(dev: int, x: float) -> void:
	var k: String = "%d:rstick" % dev
	var v: float = signf(x)
	if held.get(k, 0.0) == v:
		return
	held[k] = v
	main.host.hub.pad_stick_right(dev, v, 0.0)


func _walk(S: SimState, near: float) -> void:
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)   # b minus a: positive when fighter 1 is to the right
	var far: bool = absf(dx) > near
	_stick(0, signf(dx) if far else 0.0)
	_stick(1, -signf(dx) if far else 0.0)


func _drive(sc: String, t: int, S: SimState) -> void:
	match sc:
		"hithouse", "hittower", "sentchain", "sentembed", "sentbounce", "sentglance", "sentrow", "sentknock", "sentrowfast":
			_sent(sc, t, S)
		"mash":
			_mash(t, S)
		"mashcity":
			if t == 0:
				_to_the_city(S)
			_mash(t, S)
		"clash":
			_clash(t, S)
		"signature":
			_signature(t, S)
		"brawl":
			_brawl(t, S)
		"signaturecity":
			if t == 0:
				_to_the_city(S)
			_signature(t, S)
		"rushcity":
			if t == 0:
				_to_the_city(S)
			_rush(t, S)
		"transform":
			_ready_forms(S, t, [60, 500, 1000])
		"collapse":
			_stage_collapse(S, t)
		"clashcity":
			if t == 0:
				_to_the_city(S)
			_clash(t, S)   # the clash's own staging (the stick's beam held to its top and its answer; RT + B is the plain B since sig-off-face)
		"signaturedummy":
			if t == 0:
				_to_the_city(S)
			_signature(t, S)
		"blastdummy":
			_blast_dummy(t, S)
		"mashdummy":
			_mash_dummy(t, S)
		"ring":
			_ring(t, S)
		"launchai":
			_launch_ai(t, S)
		"plumedesert":    # a desert crater's plume, at the close framing (Legal's fx07)
			_plume(t, S, "desert")
		"plumeice":       # an ice-sheet impact's plume
			_plume(t, S, "ice_sheet")
		"plumevolc":      # a volcanic impact's plume, with its steady ember chips
			_plume(t, S, "volcanic")
		"ai":
			_ready_forms(S, t, FORM_TICKS)
			if t == 900:
				S.fighters[0].tier = 3.0
			if t == 1200:
				S.fighters[1].stage[1] = 2
	# a variant of a fixed scene is a different run of it (Legal RL-131): the pair set down 450 units further along the world for each step of the variant (another place, another
	# scenery, another camera phase); 0 is the scene as it was
	if t == 0 and VARIANT != 0:
		_apply_variant(S, VARIANT)


## P1 fires the signature on a cycle against the AI. Since sig-off-face (RT + B is the plain B) the signature is the stick's beam held to its top, as in
## _clash: RB and the right stick toward the rival, held for the top stage's ticks and a little more (the push turns over once if the game reads it as
## away, three ticks lost), then let go. From tick 20, every 150 ticks, so the first beam's outcome is inside the signature window (ticks 61 to 180);
## the light tapped in the rest of each. The same in render/tools/flash_capture.gd and tools/flash/flash_worst.gd.
func _signature(t: int, S: SimState) -> void:
	_walk(S, 1800.0)
	var f = S.fighters[0]
	f.ki = 100.0
	var u: int = (t - 20) % 150
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[maxi(1, DirBeamMove.stageCount(f)) - 1]) + 6
	var holding: bool = t >= 20 and u < hold
	if not held.has("0:sign"):
		held["0:sign"] = 1.0
	if holding and u == 2 and DirStick._g(f, DirStick.ST_ON) == 0:
		held["0:sign"] = -float(held["0:sign"])   # read as away: the screen's right is the other way for this fighter
		holding = false   # (a tick let go, then pushed again)
	_btn(0, "rb", holding)
	_rstick(0, signf(SimWrap.sdx(f.x, S.fighters[1].x)) * float(held["0:sign"]) if holding else 0.0)
	_btn(0, "west", t >= 20 and u >= hold + 40 and _tap(t, 6, 0))


## P1 fights the computer close in with no signature (Legal's item 5, 2026-12-25): from tick 20 the light tapped (one press in 6 ticks) and a heavy every 96, ki kept full as in `signature`.
func _brawl(t: int, S: SimState) -> void:
	_walk(S, 1800.0)
	S.fighters[0].ki = 100.0
	_btn(0, "east", t >= 20 and t % 96 < 2)
	_btn(0, "west", t >= 20 and t % 96 >= 12 and _tap(t, 6, 0))


## P1 sprints along the front street.
func _rush(t: int, S: SimState) -> void:
	# P1 sprints (stick held, dodge held: the sprint) along the front street, turning every 150 ticks so the run stays in the city; the AI fights him
	_stick(0, 1.0 if (t / 150) % 2 == 0 else -1.0)
	_btn(0, "lt", true)


## Player one against the idle training dummy (Legal RL-139: a mash-on-the-dummy scene for each fighter, in both modes), on a cycle of 600 ticks: the light mashed at the fastest tap
## (every 4 ticks), the medium mashed, the light held (the burst), the light mashed with energy held (RB: the energy mash in reach), the blast (energy held, the heavy), then a heavy
## to launch (the heavy tapped every 45 ticks from tick 480 of the cycle: with energy on one heavy is planned as a knock back as often as a launch, so a single tap no longer launched, GW1a) and the light after it (the launcher chain). Ki kept full; he walks to the dummy and stays in reach.
func _mash_dummy(t: int, S: SimState) -> void:
	_walk_in(S, 200.0)
	S.fighters[0].ki = 100.0
	var u: int = t % 600
	_btn(0, "rb", u >= 300 and u < 480)
	_btn(0, "west", (u < 120 and _tap(t, 4, 0)) or (u >= 240 and u < 300) or (u >= 300 and u < 420 and _tap(t, 4, 0)) or (u >= 500 and _tap(t, 6, 0)))
	_btn(0, "north", u >= 120 and u < 240 and _tap(t, 6, 0))
	_btn(0, "east", (u >= 420 and u < 480 and u % 30 < 12) or (u >= 480 and u % 45 < 8))


## Player one against the ring, the AI and his guards: the light mashed, the medium now and then, the signature once in a cycle of 300.
func _ring(t: int, S: SimState) -> void:
	_walk_in(S, 250.0)
	S.fighters[0].ki = 100.0
	var u: int = t % 300
	_btn(0, "rt", u >= 200 and u < 260)
	_btn(0, "east", u >= 203 and u < 215)
	_btn(0, "west", (u < 200 or u >= 260) and _tap(t, 4, 0))
	_btn(0, "north", t % 53 < 2)


## Player one launches the AI: a heavy every 45 ticks against the real AI (in the 1,800 ticks of the seed it launches the AI twice and is launched once; a launch is rare).
func _launch_ai(t: int, S: SimState) -> void:
	_walk_in(S, 250.0)
	S.fighters[0].ki = 100.0
	_btn(0, "east", t % 45 < 8)


## Player one goes to the other fighter and stops in reach (the other is the AI's or the dummy's): he walks, and sprints (dodge held) when a launch has sent them 900 units or more apart.
func _walk_in(S: SimState, near: float) -> void:
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	_stick(0, signf(dx) if absf(dx) > near else 0.0)
	_btn(0, "lt", absf(dx) > 900.0)


## Player one mashes the energy blast (energy held, the heavy tapped every 10 ticks) point-blank on the idle training dummy, ki kept full: the flames and the burn of a blast at close range,
## again and again (Legal RL-141: a mashed blast on the dummy).
func _blast_dummy(t: int, S: SimState) -> void:
	_walk_in(S, 120.0)
	S.fighters[0].ki = 100.0
	_btn(0, "rb", true)
	_btn(0, "east", _tap(t, 10, 0))


## The pair set down again `variant` x 450 units along the world from where the scene put them.
## A crater's plume in a biome at the close framing (Legal's fx07: a staged desert crater, an ice impact and a volcanic impact, in both modes): the pair stands 220 units apart on flat ground and the second
## is thrown down onto it every 150 ticks (a slam and the crater it digs), the biome forced for the run (World's fine ids are not in every match; VfxBiome.override_biome). The same in
## tools/flash/flash_worst.gd and render/tools/flash_capture.gd (the drift check).
func _plume(t: int, S: SimState, biome: String) -> void:
	if t == 0:
		VfxBiome.override_biome = biome
		for i in range(2):
			var f = S.fighters[i]
			f.x = SimWrap.wrap(2250.0 * SimConst.PS + (-110.0 if i == 0 else 110.0))
			f.y = WorldTerrain.groundY(S, f.x) + 10.0
			f.vx = 0.0
			f.vy = 0.0
			f.tier = 3.0
	if t % 150 == 30:
		var tg = S.fighters[1]
		tg.y = WorldTerrain.groundY(S, tg.x) + 300.0
		DirLaunch.doLaunch(S, S.fighters[0], tg, {"ux": 0.25, "uy": -0.97, "name": "SLAM DOWN"}, 2600.0, false)


func _apply_variant(S: SimState, variant: int) -> void:
	for f in S.fighters:
		f.x = SimWrap.wrap(f.x + 450.0 * float(variant))
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
		f.vx = 0.0
		f.vy = 0.0


## Both human, walking into reach and mashing light every 4 ticks each (staggered), with a heavy now and then.
func _mash(t: int, S: SimState) -> void:
	_walk(S, 250.0)
	_btn(0, "west", _tap(t, 4, 0))
	_btn(1, "west", _tap(t, 4, 2))
	_btn(0, "north", t % 37 < 2)
	_btn(1, "north", t % 41 < 2)


## A body sent into buildings, posed for the flash reading, not reached by play (VFX; Legal RL-473): the pair is held beside a street at tier 4, and one is launched with the aim the director gives a building smash
## (WorldBrunt.aim, as sim/core/tools/power_check.gd poses it). "hithouse": through a row of houses. "hittower": into one tall tower, and held. "sentchain": through five towers. "sentembed": through two, held in the
## third. "sentbounce": through two, knocked back off the third. "sentglance": off a face, and off another later. "sentrow", "sentknock" and "sentrowfast" are straight sends through houses that stand on the line: hard, soft, and hardest (13 houses in half a second).
## The sky is the game's own word on the command line (--sky=noon, --sky=night).
func _sent(sc: String, t: int, S: SimState) -> void:
	main.host.vfx.meet.on = posed_meet and posed_look
	if _sent_gone:
		return
	var A = S.fighters[0]
	var D = S.fighters[1]
	if STRAIGHT.has(sc):
		_sent_straight(sc, t, S, A, D)
		return
	if t == 0:
		_sent_from = A.x
	# held until it leaves
	D.x = SimWrap.wrap(_sent_from + float(SENDS[sc][0]) * 773.0)
	D.y = WorldTerrain.groundY(S, D.x) + 200.0
	D.z = 0.0
	D.vx = 0.0
	D.vy = 0.0
	A.x = SimWrap.wrap(D.x - 150.0)
	A.y = D.y
	A.z = 0.0
	A.vx = 0.0
	A.vy = 0.0
	A.face = 1.0
	if t < SENT_AT:
		return
	_sent_gone = true
	var V: float = SimPower.speed(A, 1.0) * float(SENDS[sc][1])
	for bi in WorldBrunt.candidates(S, D):
		var plan = WorldBrunt.aim(S, A, D, S.buildings[bi], V, 1.0)
		if plan != null:
			DirLaunch.doLaunch(S, A, D, plan, V)
			return
	push_error("no building to aim at for %s" % sc)
	failed = true


## A straight send at the first house across the fighting line: from just west of it, at half its height.
func _sent_straight(sc: String, t: int, S: SimState, A, D) -> void:
	var b = null
	for o in S.buildings:
		if o.alive and o.h >= 100.0 and SimBox.span(o, 0.0, SimDepth.rx, SimDepth.rz):
			b = o
			break
	if t == 0:
		if b == null:
			push_error("no building stands across the line for %s" % sc)
			failed = true
			return
		SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz)
		_sent_from = SimWrap.wrap(b.x + SimBox.lo - 400.0)
	D.x = _sent_from
	D.y = WorldStructures.baseY(S, b) + b.h * 0.5 if b != null else D.y
	A.x = SimWrap.wrap(_sent_from - 120.0)
	A.y = WorldTerrain.groundY(S, A.x) + 10.0
	for f in [A, D]:
		f.z = 0.0
		f.vx = 0.0
		f.vy = 0.0
	if t < SENT_AT or b == null:
		return
	_sent_gone = true
	DirLaunch.doLaunch(S, A, D, {"ux": 1.0, "uy": 0.04, "name": "SMASH ACROSS"}, float(STRAIGHT[sc]), false)


## The transform scene keeps the opening it was written on (planet.json touchClear off, as WorldPin.oldOpening does; the web export leaves that class out). With window 9b's opening band the two lock in
## one brawl from tick 420 and take no further form, so the scene played 2 transforms of its 4. Memory only, before the match is made; every other scene has the data's own opening. The same in
## tools/flash/flash_worst.gd and render/tools/flash_capture.gd (the drift check).
func _stage_opening(sc: String) -> void:
	var cfg: Dictionary = WorldPlanet.cfg()
	if _clear_data < 0.0:
		_clear_data = float(cfg.get("touchClear", 0.0))
	var want: float = 0.0 if sc == "transform" else _clear_data
	if float(cfg.get("touchClear", 0.0)) != want:
		cfg["touchClear"] = want
		WorldPlanet.forget()


## Forms ready at fixed ticks (hash_check does the same), so real `transform` events play, and tiers raised so the power effects are in view.
func _ready_forms(S: SimState, t: int, ticks: Array) -> void:
	if ticks.has(t):
		for f in S.fighters:
			f.act.formReady = true


## Both fighters set down beside the tallest tower (900 and 840 units to its left, on the ground), so the blasts that follow are on screen: at the start the nearest
## building is 18,000 units away, off screen for a pixel capture. Staged on the first tick, before anything is drawn.
func _to_the_city(S: SimState) -> void:
	var tall = null
	for b in S.buildings:
		if b.alive and (tall == null or b.h > tall.h):
			tall = b
	if tall == null:
		return
	for i in range(2):
		var f = S.fighters[i]
		f.x = SimWrap.wrap(tall.x - 900.0 + 60.0 * float(i))
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
		f.vx = 0.0
		f.vy = 0.0


## Collapses staged the way the sim makes them (a blast levels the buildings it reaches, WorldStructures.explode), a row of towers every 150 ticks, from the fighters' own
## neighbourhood outwards, so a collapse is on screen again and again for the whole run.
func _stage_collapse(S: SimState, t: int) -> void:
	if t == 0:
		_to_the_city(S)
		return
	# A blast from tick 90 and every 150 after it, and its second 3 ticks later: a blast cannot finish a standing building (stages.json leaveFrac leaves a tenth
	# for the next), and the re-laid city's buildings are tall (thousands of hit points), so the blast is doubled, and aimed at the front row (the plane's row: a blast reaches only the buildings near it in depth).
	var u: int = t - 90
	if u < 0 or (u % 150 != 0 and u % 150 != 3):
		return
	var front: Array = []
	for b in S.buildings:
		if b.alive and b.row == WorldStructures.PLANE_ROW:
			front.append(b)
	if front.is_empty():
		return
	var cx: float = S.fighters[0].x
	front.sort_custom(func(a, b): return absf(SimWrap.sdx(cx, a.x)) < absf(SimWrap.sdx(cx, b.x)))
	var k: int = (u / 150) % maxi(1, front.size() / 3)
	var b0 = front[mini(front.size() - 1, k * 3)]
	events["staged_blast"] = int(events.get("staged_blast", 0)) + 1
	S.fighters[0].tier = 3.0
	WorldStructures.explode(S, b0.x, WorldTerrain.groundY(S, b0.x) + 40.0, 800.0, S.fighters[0])


func _hide(node: Node) -> void:
	if (hide.has("beam") and node is BeamView) or (hide.has("effects") and node is VfxLayer) or (hide.has("particles") and node is ParticleView) or (hide.has("heads") and node is FlashView) or (hide.has("figures") and node is FighterView):
		(node as Node3D).visible = false
		_hidden[node.get_instance_id()] = true
	for c in node.get_children():
		_hide(c)
