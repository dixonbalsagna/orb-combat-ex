class_name SimHost
extends RefCounted
## The game-side host of one sim: the fixed-step accumulator loop of docs/architecture/overview.md section 2, the
## keyboard state that becomes intents, draining the feed and fx outputs after each tick, and the two snapshots the
## renderer interpolates between. It is the only render-side code that calls into the sim, and it only does what a
## host must: step, toggle AI, start matches and drain S.out. Nothing it does depends on frame timing except how
## many ticks run per frame, so the tick sequence (and every gameplay hash) is the same at any frame rate.

const FEED_KEEP := 40

## After every tick, with the tick count (render/tools/determinism.gd hashes on it).
signal ticked(n: int)
## Every tick, with that tick's fx events and new feed lines, just before S.out is cleared: the hook for other
## render-side readers (UI's HUD). Listeners only read.
signal drained(events: Array, lines: Array)
## Once a tick, after VFX has consumed the tick's events (and so after its own flashes have asked the shared flash
## register): the moment Rendering's flashes that start from an event ask (main: head flashes, guard, cues).
signal flashes_due(events: Array)
## A player joined or left: {kind: "joined" | "left", slot, device} (UI's "P2 joined" line), from the input hub.
signal input_note(note: Dictionary)

var S: SimState
var cam := SimCamera.new()      # reference camera (sim/core/view/camera.gd), stepped after every tick
var fxv := SimFxView.new(1)     # reference fx consumer (sim/core/view/fx.gd)
var impact := ImpactFx.new()    # render-side crater, scorch and water effects (render/core/impact_fx.gd)
var audio_cues := AudioCues.new()   # Audio's event reader (audio/audio_cues.gd); its own stream, seeded per match
var pending_cues: Array = []    # cues made this frame's ticks, for the scene to play
var sky := SkyDrive.new()       # the dynamic sky's shared drivers: the drift, the mood, the towns (render/core/sky_drive.gd)
var vfx := VfxHub.new()         # VFX's state (render/vfx/, docs/vfx/plan.md): trails and the rest, from each tick's events
var cam_rng: SimRng             # the 'camera' cosmetic stream: shake jitter
var seed: int = 1
var acc: float = 0.0
var ticks: int = 0
var paused: bool = false
var _was_paused: bool = false   # the last advance() found the sim paused
var hub := SimInputHub.new()    # every device's input and the intent v2 per human slot (sim/input/hub.gd)
var touch: SimTouch = hub.touch  # the hub's touch layer, for the host's hit tests and UI's button state
var feed: Array = []            # recent SimState.FeedLine, oldest first
var jitter := Vector2.ZERO      # screen shake offset in pixels for the current tick
var film_in: Array = [null, null]   # the capture hook's film scenes only (render/tools/flash_capture.gd): each slot's intent for the next tick, or null; null in play
var tick_usec: int = 0          # cost of the last SimCore.step
static var clash_sparks_at_knot: bool = RenderLook.CLASH_SPARKS_AT_KNOT   # the clash's sparks where the knot is drawn (_clash_sparks); --noclashsparks off
static var draw_others: bool = false   # 2v2: the other fights' bodies are captured and drawn (--others, ?others=1 on a local page)
const OTHER_JUMP: float = 2000.0   # a body that moved further than this in a tick changed places (a trade): drawn where it is, not crossing
var _others: Array = []          # the other fights' bodies at the last tick, fight by fight past the one in S
var _others_k: Array = []        # ... and the fight each is in (its index in S.stage.fights)
var _oprev := PackedFloat64Array()
var _ocur := PackedFloat64Array()
var _gprev := PackedFloat64Array()   # the match's ground under each body at the last two ticks (_under_capture)
var _gcur := PackedFloat64Array()
var plough := RenderPlough.new()       # the ground drawn open up to a sliding body (data/render/plough.json)
var _marks0: int = 0                   # the store's marks at the same two ticks (marks_before)
var _marks1: int = 0
var fx_usec: int = 0            # cost of the last fx consume and camera step
var _prev := PackedFloat64Array()
var _cur := PackedFloat64Array()
var _skip_intro: int = 0        # skip_intro(): 0 not asked, 1 for the next pre-clock tick, 2 until the intro ends
var recorder := MatchRecorder.new()   # the match as a replay, for the report and "Save this match" on a desktop build (render/core/match_recorder.gd): reads only
var setup_used: Dictionary = {} # the whole setup the last match started from (the hub's keys, then the caller's): a match input like the seed, so a reference sim or a replay starts from the same one
var _intro_mem: Dictionary = {} # the session's intro memory: a pair of roster ids -> {seed, n, avoid} (intro_record). Never saved, and never in the sim
const INTRO_AVOID: int = 5      # Narrative's rule: the last five scenarios a pair opened with
## Rendering's flashes under VFX's shared flash register (hub.flashes; docs/rendering/flash-sources.md): what the
## register granted, for the views.
var hit_flash_T: Array = [-INF, -INF]   # per slot: the hurtT of the last hit whose white body the register granted
var hit_quiet_T: Array = [-INF, -INF]   # per slot: the hurtT of a beam trial hold tick, which lights nothing (_ask_hits)
var beam_lit_T: Array = [-INF, -INF]    # per slot: the sim time of the beam trial's end-of-hold launch, lit as a hit (_ask_hits)
var beam_lit_white: Array = [false, false]   # ... and whether the register granted its tint
var clash_flash: bool = true         # the running beam clash's flare was granted
var _hit_T: Array = [NAN, NAN]       # per slot: the hurtT last asked for
var _hit_grants: Array = [[], []]    # per slot: the ticks of the body tints granted in the last second (Legal's ceilings)
var _beam_ok: Dictionary = {}        # a live beam's instance id -> whether its bright form was granted
var _clash_on: bool = false
var load_job: SimPlanetLoad.Job = null   # a gen 2 planet being made before a match (docs/architecture/planet-load.md): the match waits for it, the loading screen reads it
var _load_call: Array = []               # the new_match call that waits: [seed, ai, setup, remember]
var stepped_start: bool = false          # the game's: a match starts in pieces (SimCore.beginMatch), the loading screen between them (docs/architecture/match-start.md); a tool's host starts it whole
var match_job = null                     # a match starting in pieces (SimCore.MatchJob): load_step runs one a frame
var _start_args: Array = []              # what the host does when it has started: [setup, remember]
var pre_job: SimPlanetLoad.Job = null    # a planet being made ahead of any match, while the player is still choosing (prefetch)
var _pre_key: String = ""                # what it is making (planet_key); kept after it is done, so the same choice does not start it again
## The calm turn's rings read ahead in a frame's idle time (World's WorldEpoch.readAhead, docs/world/gen2-read-speed.md section 4). It changes no state: the ring counts as read, and the swap happens, on the same
## ticks whatever this does, so a replay with it off is the same match. Between a frame's ticks, never inside one.
const READ_AHEAD_CAP_US: int = 2000     # the most one frame spends on it
const READ_AHEAD_UNIT_US: int = 20      # one of World's units
const READ_AHEAD_FRAME_US: int = 16667  # the frame it is measured against (60 a second)
const READ_AHEAD_LATE_US: int = 22000    # a frame that took longer than this (under about 45 a second) reads nothing: the machine is behind
var read_ahead: bool = true             # a tool that wants no side work turns it off
var lan = null   # Play over a network: Netcode's NetLan while a network match is on (its link sets it, net/lan_link.gd): the match's ticks go through it. Never set in a build without the network
var read_ahead_cols: int = 0            # columns read ahead so far (for a tool)
var fallen: Array = []                  # the horde: pack bodies knocked out this match, [seq, slot, x, y, z, rot, face, how, vx, vy, vz] (its last tick's speed: item 15's arc), the last RenderLook.HORDE_FALLEN_MAX (_horde_events): each pane takes those past its own seq
var fallen_seq: int = 0
var carried: Array = []                 # the horde's fall flight (Simulation's SimHorde.carry, cue horde_carry): [seq, the place a felled body left, the flight slot it flies on in, the falls before it (fallen_seq)], the last RenderLook.HORDE_FALLEN_MAX; each pane takes those past its own seq
var carry_seq: int = 0
var horde_fresh := PackedInt32Array()   # the horde: per slot, the new bodies made in it this match (an arrival, a seat's first join): a pane drops the last body's marks when it moves


func _init() -> void:
	S = SimCore.createSim()


## A new match. ai is {"p1": bool, "p2": bool}; missing entries keep the current setting (both AI at first). setup adds
## to the match setup: the intro phase's "intro" (true plays it, "skip" starts from its state at the clock). remember:
## the match is the game's own, so the opening it composes is filed in the session's intro memory (intro_record).
func new_match(p_seed: int, ai: Dictionary = {}, setup: Dictionary = {}, remember: bool = false) -> void:
	seed = p_seed & 0xFFFFFFFF
	var su: Dictionary = hub.setup()   # both slots are v2; a Simple layout sets its assists
	su.merge(setup, true)
	su = WorldDefault.apply(su, seed, true)   # the world a match plays when its set-up names none (data/biomes/world.json; the sim applies the same default inside beginMatch): applied here first so the load gate below sees the planet it will play, and never lets a start through that makes it cold
	load_job = null
	_load_call = []
	var key: String = planet_key(su)
	var ahead: SimPlanetLoad.Job = pre_job if key == _pre_key else null   # the planet made ahead for this very choice (same planet, generation, arena and touch-down), whatever is left of it
	pre_job = null
	_pre_key = ""
	if SimPlanetLoad.strict and not SimPlanetLoad.mayStart(su):
		# A planet that is not made yet (a gen 2 one, cold) is never made inside a match's start: the match waits, and the loading screen shows the load (load_step a frame, below).
		load_job = ahead if ahead != null else SimPlanetLoad.beginFor(su)
		_load_call = [p_seed, ai, setup, remember]
		return
	_skip_intro = 0
	setup_used = su.duplicate(true)
	recorder.arm(seed, ai, su)
	if stepped_start:   # the match's start in pieces: the head now, the rest a piece a frame (load_step), the loading screen between them
		match_job = SimCore.beginMatch(S, seed, ai, su)
		_start_args = [su, remember]
		if not match_job.step():
			return
		match_job = null   # refused (a gen 2 planet not made): done at once, as newMatch is
	else:
		SimCore.newMatch(S, seed, ai, su)
	_started(su, remember)


## The host's part once the sim's match has started: the sky, the flashes, the camera, the effects and the first capture.
func _started(su: Dictionary, remember: bool) -> void:
	sky.reset(S)
	hit_flash_T = [-INF, -INF]
	hit_quiet_T = [-INF, -INF]
	beam_lit_T = [-INF, -INF]
	beam_lit_white = [false, false]
	_hit_T = [NAN, NAN]
	_hit_grants = [[], []]
	_beam_ok.clear()
	clash_flash = true
	_clash_on = false
	fallen.clear()
	carried.clear()
	horde_fresh.resize(S.fighters.size())
	horde_fresh.fill(0)
	if remember:
		_intro_file(su)
	cam.reset()
	fxv.reset(seed)
	vfx.fx_view = fxv      # VFX's ghost tally reads the after-images from the view's own particle list (render/vfx/ghost_tally.gd)
	impact.reset(seed)
	audio_cues.reset(seed)
	vfx.reset(S, seed)
	pending_cues.clear()
	cam_rng = SimRng.new(SimRng.deriveSeed(seed, "camera"))
	acc = 0.0
	ticks = 0
	feed.clear()
	hub.release_all()
	jitter = Vector2.ZERO
	plough.reset()
	_cur = _capture()
	_prev = _cur
	_ocur = _ocapture()
	_oprev = _ocur
	_gcur = _under_capture()
	_gprev = _gcur
	_marks1 = int(S.storeN)
	_marks0 = _marks1


## What a planet's making depends on, for telling a choice that changed from one that did not: the planet, its generation, the touch-down, the arena and the size. The size goes in as its columns
## (WorldPlanetSize.colsOf: the planet is made at them, and World's planet memo is keyed by them), so an unnamed size and "medium" are one key, and a menu's size changed is a choice that changed. "" when
## the setup names no planet. The planet dials too (WorldDials.stepsOf: the planet is made with them, and World's memo is keyed by them), so a menu's dial changed is a choice that changed; with
## every dial at 0, or the dials' switch off, they add nothing and the key is as before.
static func planet_key(setup: Dictionary) -> String:
	if not setup.has("planet"):
		return ""
	var key: String = "%s/%d/%s/%s/%d" % [str(setup.planet), SimPlanetLoad.genOf(setup), str(setup.get("touch", 0)), var_to_str(setup.get("arena", {})), WorldPlanetSize.colsOf(setup)]
	var dials: Array = WorldDials.stepsOf(setup)
	if dials != [0, 0, 0]:
		key += "/dials%d,%d,%d" % dials
	return key


## The planet's seed is known (the player has picked it in the menu) before the match starts: begin making it now, a slice a frame (prefetch_step), while they choose. Called again with what the menu
## now says: the same choice leaves the work as it is, another choice starts over, and no planet (or a gen 1 one, or one already made) drops it. Only in the game (strict); a tool never prefetches.
## Generation is pure from the seed, so nothing the match needs is touched. new_match takes up what is left of it.
func prefetch(setup: Dictionary) -> void:
	var key: String = planet_key(setup)
	if key == _pre_key:
		return
	pre_job = null
	_pre_key = ""
	if key == "" or not SimPlanetLoad.strict or SimPlanetLoad.mayStart(setup):
		return
	pre_job = SimPlanetLoad.beginFor(setup)
	_pre_key = key


## One frame's slice of the planet made ahead (the same units a load spends).
func prefetch_step() -> void:
	if pre_job != null and pre_job.step(SimRun.planetUnitsPerRead):
		pre_job = null   # made: the match will find it


var load_drops: int = 0   # builds cancel_load has dropped part-way: NetLanLink reads it, so a network match is never handed one


## Back from the loading screen: nothing kept. The load, the call it waited for and the planet made ahead are dropped (what World has already memoised stays: it is the planet's, not the match's).
func cancel_load() -> void:
	if loading():
		load_drops += 1
	load_job = null
	_load_call = []
	match_job = null   # a match half started is dropped too: the next new_match starts one whole
	_start_args = []
	pre_job = null
	_pre_key = ""


## A planet load is under way: new_match has not started the match yet.
func loading() -> bool:
	return load_job != null or match_job != null


## The friend's aura in a network match (NetLan.peerAura: their hello's look, cleaned on arrival by UiAura.clean), or null when their
## hello carried none or there is no network match. A look for VFX only: never the sim, never a hash (NP-02).
func peer_aura():
	return lan.peerAura() if lan != null and lan.has_method("peerAura") else null


## This PC's player's slot in the match (NetLan.localSlot: the host the first, a joining PC the second), or 0 with no network match.
func local_slot() -> int:
	return int(lan.localSlot()) if lan != null and lan.has_method("localSlot") else 0


func load_phase() -> String:
	return load_job.phase if load_job != null else ("match" if match_job != null else "done")


func load_progress() -> float:
	return load_job.progress() if load_job != null else (match_job.progress() if match_job != null else 1.0)


## One frame's slices of the load (SimRun.planetUnitsPerRead units, about 5 ms natively, until RenderLook.LOAD_STEP_MS has gone). When the planet is made the match starts, as new_match would have: the call it was waiting for runs now.
## Returns true when it has started.
func load_step() -> bool:
	if load_job == null and match_job != null:   # the match's own start: pieces until the frame's load time (RenderLook.LOAD_STEP_MS) is spent, as the planet's load does (a planet's world is many small pieces, a unit a piece)
		var tm: int = Time.get_ticks_usec()
		while not match_job.step():
			if Time.get_ticks_usec() - tm >= int(RenderLook.LOAD_STEP_MS * 1000.0):
				return false
		match_job = null
		_started(_start_args[0], _start_args[1])
		_start_args = []
		return true
	if load_job == null:
		return false
	var t0: int = Time.get_ticks_usec()
	while not load_job.step(SimRun.planetUnitsPerRead):
		if Time.get_ticks_usec() - t0 >= int(RenderLook.LOAD_STEP_MS * 1000.0):
			return false
	var call: Array = _load_call
	load_job = null
	_load_call = []
	var was: bool = SimPlanetLoad.strict
	SimPlanetLoad.strict = false   # made: the match's own start must not refuse (a planet that still reads as cold would be made there, not looped on here)
	new_match(call[0], call[1], call[2], call[3])
	SimPlanetLoad.strict = was
	return match_job == null   # with stepped_start the match's own pieces follow, a frame each


## Run as many fixed ticks as the frame time allows (overview.md: acc += min(0.1, frame)). Returns the tick count.
func advance(frame_dt: float, vw: float, vh: float) -> int:
	if paused:
		if lan != null:
			lan.idle()   # the link and the packets go on through a pause, so the other PC waits instead of losing the link
		_was_paused = true
		if _skip_intro == 1:
			_skip_intro = 0   # the press that opened the pause menu or an overlay is not a skip
		return 0
	if _was_paused:
		# The pause (P, or an overlay) ended: nothing pressed during it fires, and every hold is read as if it began now
		# (Controls' SimInputHub.resume).
		_was_paused = false
		hub.resume()
	acc += minf(0.1, maxf(0.0, frame_dt))
	var n: int = 0
	var t0: int = Time.get_ticks_usec()
	while acc >= SimConst.DT:
		tick(vw, vh)
		acc -= SimConst.DT
		n += 1
	_read_ahead(frame_dt, Time.get_ticks_usec() - t0)
	if lan != null:
		lan.view()   # the picture is of this PC's fight, whatever ran since the last tick
	return n


## After a frame's ticks: while a calm turn is warming (WorldEpoch.warmPlan non-empty), the frame's leftover time (a 60-a-second frame less the ticks' cost, at most READ_AHEAD_CAP_US) reads its rings ahead.
## A frame that was already late reads nothing. Returns the columns read.
func _read_ahead(frame_dt: float, spent_us: int) -> int:
	if not read_ahead or S == null or S.epoch == null or frame_dt * 1000000.0 > READ_AHEAD_LATE_US:
		return 0
	if WorldEpoch.warmPlan(S).is_empty():
		return 0
	var left_us: int = mini(READ_AHEAD_CAP_US, READ_AHEAD_FRAME_US - spent_us)
	if left_us < READ_AHEAD_UNIT_US:
		return 0
	var did: int = WorldEpoch.readAhead(S, left_us / READ_AHEAD_UNIT_US)
	read_ahead_cols += did
	return did


## Interpolation factor between the previous and the current tick, for the frame being drawn.
func alpha() -> float:
	return clampf(acc / SimConst.DT, 0.0, 1.0)


## Netcode's confirmed moments (net/moments.gd; the partner inset's, Game Design's rulings-2026-12-20 section 8): in a network match, the
## records of the ticks that became final since the last call, oldest first; [] off the network, where every tick is final and S is read as it is.
func net_moments() -> Array:
	return lan.moments() if lan != null else []


## The intro record for the game's own next match on this seed (docs/architecture/dynamic-intros.md sections 14 and
## 16): a composed opening, with what the session remembers of the pair that will fight (the setup's slots, or the
## roster's first two). `take` is how many matches the pair has already played on this seed (left out at 0): the sim
## uses it as the index of its keyed draws, so a rematch on one seed opens another way. `avoid` is the scenarios the
## pair opened with lately, the newest first, five at most (left out when empty): a scenario just played weighs
## less. A fresh session's record is {"play": true} and nothing else. The memory is the host's: the sim never reads
## it, it is not saved, and the record goes into the setup like the seed (setup_used).
func intro_record(p_seed: int, setup: Dictionary = {}) -> Dictionary:
	var rec: Dictionary = {"play": true}
	var m = _intro_mem.get(_pair_key(setup))
	if m != null:
		if int(m.seed) == (p_seed & 0xFFFFFFFF) and int(m.n) > 0:
			rec["take"] = mini(int(m.n), DirIntro.MAX_TAKE)
		if not (m.avoid as Array).is_empty():
			rec["avoid"] = (m.avoid as Array).duplicate()
	return rec


## Forget every pair's openings: a new session.
func intro_forget() -> void:
	_intro_mem.clear()


## File the opening the match just composed under its pair: one more match on this seed (another seed starts the
## count again), and its scenario at the head of the pair's last five. Only a composed record is filed.
func _intro_file(su: Dictionary) -> void:
	if not (su.get("intro") is Dictionary) or not ("intro" in S) or S.intro == null or int(S.intro.scenario) < 0:
		return
	var id: String = String(SimIntro.timeline(S).get("scenario", ""))
	if id == "":
		return
	var key: String = _pair_key(su)
	var m: Dictionary = _intro_mem.get(key, {"seed": seed, "n": 0, "avoid": []})
	if int(m.seed) != seed:
		m.seed = seed
		m.n = 0
	m.n = int(m.n) + 1
	(m.avoid as Array).push_front(id)
	if (m.avoid as Array).size() > INTRO_AVOID:
		(m.avoid as Array).resize(INTRO_AVOID)
	_intro_mem[key] = m


## The pair a setup's match is fought by, whichever side each is on: the two roster ids in order, joined.
static func _pair_key(su: Dictionary) -> String:
	var ids: Array = []
	for id in su.get("slots", FighterData.order().slice(0, 2)):
		ids.append(str(id))
	ids.sort()
	return "|".join(PackedStringArray(ids))


## Whether the intro phase is running (docs/architecture/intro-phase.md): the match's pre-clock ticks, in which the
## fighters fall in and stare. False on a sim without the phase.
func intro_running() -> bool:
	return "intro" in S and S.intro != null and int(S.intro.left) > 0


## Ask VFX's shared flash register whether a full flash of Rendering's may be drawn now (it takes its weight of the
## second's budget if so). col: the flash's colour (a red one is never granted). area_px: what it covers, in pixels at
## 1024 by 768 (flash_px, beam_px); step: its luminance change (RenderLook.FLASH_STEP). The register weighs it by the
## area and counts none under a tenth of a step; without them it is weighed by its source. Which sources are low
## priority (a share of the budget, none under reduced flashing) is the register's own list: the body's white, a head
## flash and a cue's flare are; a perfect block's guard flash, a beam and a clash are not. Every ask and every refusal
## is in the register's log. The caller draws its fallback when this is false.
func ask_flash(source: String, col: Color = Color.WHITE, area_px: float = -1.0, step: float = -1.0) -> bool:
	return vfx.flashes.ask(source, col, S.tick, area_px, step)


var flash_focus_z: float = 0.0   # the depth of the focus plane the register's scale is for (Camera's dolly; main sets it; 0: the fighter plane)


## An area in world units as pixels at 1024 by 768, at the camera's scale the register was last given
## (VfxHub.px_per_unit and cam_dist, which main sets every frame). z: the depth it is drawn at (its fighter's); off the
## fighters' plane it covers more or fewer pixels (VfxFlashRegistry.ppu_at). The plane's scale with depth off.
func flash_px(area_units: float, z: float = 0.0) -> float:
	var ppu: float = vfx.flashes.ppu_at(z - flash_focus_z)
	return area_units * ppu * ppu


## What a beam of length len and width w (world units; the sim's b.w) covers in one of the standard's windows: its body
## layer's width, along as much of its length as a window holds.
## z: the depth it is drawn at (the plane's scale with depth off).
func beam_px(len: float, w: float, z: float = 0.0, who = null, short: bool = false, half: float = -1.0) -> float:
	var ppu: float = vfx.flashes.ppu_at(z - flash_focus_z)
	var wide: float = half * 2.0 if half > 0.0 else w * VfxBeamLook.body_k(who, short)      # a beam of the trial is as wide as its hit (VfxBeamWidth)
	return minf(len * ppu, RenderLook.FLASH_WINDOW_DIAG) * wide * ppu


## A clash's flare and its two beams, each reaching half way between the fighters.
func clash_px(c) -> float:
	var z: float = 0.5 * (c.A.z + c.D.z)   # between the two fighters, in depth as along the street
	var ppu: float = vfx.flashes.ppu_at(z - flash_focus_z)
	var half: float = 0.5 * absf(SimWrap.sdx(c.A.x, c.D.x))
	var r: float = (RenderLook.FLASH_CLASH_R + 20.0 / maxf(ppu, 0.01)) * RenderLook.FLASH_GLOW_R
	# a struggle of two beams of the trial is weighed at the widest each will be drawn (its own width, or the one it counts)
	var wide: Array = [-1.0, -1.0]
	for side in range(2):
		wide[side] = maxf(VfxBeamWidth.clash_half(S, c, side, float(c.t0)), VfxBeamWidth.clash_half(S, c, side, float(c.t0) + 1000.0))
	return VfxFlashRegistry.disc_px(r, ppu) + beam_px(half, 26.0 + c.A.tier * 8.0, z, c.A, false, wide[0]) + beam_px(half, 26.0 + c.D.tier * 8.0, z, c.D, false, wide[1])


## Whether a beam's bright form (its white core, at full strength) was granted. One the host has not seen in a tick
## (a tool's posed state) is drawn as designed.
func beam_flash(b) -> bool:
	return bool(_beam_ok.get(b.get_instance_id(), true))


## A beam that appeared this tick asks once, for every pane; a clash asks once as it starts. Under reduced flashing
## (or reduced motion) neither asks: every beam and clash is drawn calm, and the second's one slot is left to others.
func _ask_beams() -> void:
	var live: Dictionary = {}
	for b in S.beams:
		var id: int = b.get_instance_id()
		live[id] = bool(_beam_ok[id]) if _beam_ok.has(id) else (not vfx.flashes.reduced and ask_flash("beam", RenderLook.col(b.col), beam_px(b.len, b.w, b.oz + 0.5 * b.zs * b.len, b.A, VfxBeamLook.is_short(b), VfxBeamWidth.edge_of(float(b.hw)) if VfxBeamWidth.on(b) else -1.0), RenderLook.FLASH_STEP.beam))
	_beam_ok = live
	var on: bool = S.game.clash != null
	if on and not _clash_on:
		clash_flash = not vfx.flashes.reduced and ask_flash("beam_clash", Color.WHITE, clash_px(S.game.clash), RenderLook.FLASH_STEP.beam_clash)
	_clash_on = on


## A hit that landed this tick asks once for the body's tint (FighterView lights the outline alone when refused).
## Beside the register's budget, Legal's ceilings (RL-122): one body is tinted at most RenderLook.HIT_TINT_BODY times
## in a second and the two together at most HIT_TINT_ALL. A hit past a ceiling does not ask.
func _ask_hits() -> void:
	for i in range(mini(2, S.fighters.size())):
		var ht: float = S.fighters[i].hurtT
		var bm: Vector3i = _beam_marks(i)
		if bm.z != 0:
			if bm.z == 1 and hit_quiet_T[i] > -INF:
				beam_lit_T[i] = S.T   # the hold ends in his launch: lit as a hit, though the launch moved no hurtT
				beam_lit_white[i] = _ask_body(i)
			hit_quiet_T[i] = -INF   # any outcome on him ends the hold
		if not is_equal_approx(ht, _hit_T[i]) or is_nan(_hit_T[i]):
			_hit_T[i] = ht
			if not (ht <= S.T and S.T - ht < RenderLook.HIT_FLASH_S):
				continue
			if bm.x == 1 and bm.y == 0:
				hit_quiet_T[i] = ht   # a beam trial hold tick: no tint, no outline (VFX's slivers, UI's chip and Audio's roar read the hold)
				continue
			var all: int = 0
			for g in _hit_grants:
				while not g.is_empty() and int(g[0]) <= ticks - 60:
					g.pop_front()
				all += g.size()
			if _hit_grants[i].size() >= RenderLook.HIT_TINT_BODY or all >= RenderLook.HIT_TINT_ALL:
				continue
			if ask_flash("body_hit", Color.WHITE, flash_px(RenderLook.FLASH_BODY_AREA * FighterView.HEIGHT * FighterView.HEIGHT, S.fighters[i].z), RenderLook.FLASH_STEP.body_hit):
				hit_flash_T[i] = ht
				_hit_grants[i].append(ticks)


## The beam trial's hold (Encounter's DirBeamSpace, behind interrupts.json beamPlays.space.enabled), read from this tick's events: x 1 when
## player i has the trial's beam_inside cue, y 1 when he has its beam_touch cue, z 1 when a beam's outcome on him is HIT or GUARD (he is
## launched along it) and 2 for any other outcome on him. A tick with x and not y is a hold tick: every tick inside a beam moves his hurtT,
## and a hit's light on each read as a body lit white for the whole hold (VFX, 2026-11-28). The cue exists only under the trial.
func _beam_marks(i: int) -> Vector3i:
	var m := Vector3i.ZERO
	for e in S.out.fx:
		if e.type == "cue" and int(e.actor) == i:
			if e.kind == "beam_inside":
				m.x = 1
			elif e.kind == "beam_touch":
				m.y = 1
		elif e.type == "beam_outcome" and int(e.target) == i:
			m.z = 1 if (e.kind == "HIT" or e.kind == "GUARD") else maxi(m.z, 2)
	return m


## The body's tint for the beam trial's end-of-hold launch, under the same ceilings as a hit's (_ask_hits).
func _ask_body(i: int) -> bool:
	var all: int = 0
	for g in _hit_grants:
		while not g.is_empty() and int(g[0]) <= ticks - 60:
			g.pop_front()
		all += g.size()
	if _hit_grants[i].size() >= RenderLook.HIT_TINT_BODY or all >= RenderLook.HIT_TINT_ALL:
		return false
	if ask_flash("body_hit", Color.WHITE, flash_px(RenderLook.FLASH_BODY_AREA * FighterView.HEIGHT * FighterView.HEIGHT, S.fighters[i].z), RenderLook.FLASH_STEP.body_hit):
		_hit_grants[i].append(ticks)
		return true
	return false


## A pack body's speed over its last tick in the capture (x along the line, y up, z in depth; units a second), for its fallen picture's arc
## (item 15). None across a park or a fresh body (a jump of HORDE_JUMP_Y) or faster than HORDE_FALL_ARC_MAX.
func _fall_speed(o: int, oz: int) -> Vector3:
	if o + 1 >= _prev.size() or o + 1 >= _cur.size():
		return Vector3.ZERO
	var v := Vector3(SimWrap.sdx(_prev[o], _cur[o]), _cur[o + 1] - _prev[o + 1], (_cur[oz] - _prev[oz]) if oz < _prev.size() and oz < _cur.size() else 0.0) / SimConst.DT
	return v if v.length() <= RenderLook.HORDE_FALL_ARC_MAX else Vector3.ZERO


## The horde, from this tick's events (read only; Simulation's sim/core/horde.gd and Encounter's sim/director/horde.gd): a pack body that went away
## (its horde_fall cue with the body now out: dropped, or landed after it was sent) leaves its fallen picture where it was drawn last, before the
## sim parked it (_cur, the last tick's capture); the first cue of a send or a launch, the body still flying, leaves none. An arrival, or a seat's
## first join, is a new body in its slot.
func _horde_events() -> void:
	_horde_carries()   # first, as the sim asks: a fall this tick reads its body's place in the capture as the carry left it
	var n: int = S.fighters.size()
	for e in S.out.fx:
		if e.type != "cue":
			continue
		var k: int = int(e.actor)
		if k < 0 or k >= n:
			continue
		var f = S.fighters[k]
		if e.kind == "horde_fall" and f.out and f.hd != null and int(f.hd.kind) != 0:
			var o: int = k * 3
			var oz: int = n * 3 + 3 + k
			fallen_seq += 1
			var fvel: Vector3 = _fall_speed(o, oz)
			fallen.append([fallen_seq, k, _cur[o], _cur[o + 1], _cur[oz] if oz < _cur.size() else 0.0, _cur[o + 2], float(f.face), String(e.text), fvel.x, fvel.y, fvel.z])   # how: "dropped" (knocked out this tick) or "sent" (landed after its fall)
		elif (e.kind == "horde_arrive" or (e.kind == "horde_join" and e.text == "fresh")) and k < horde_fresh.size():
			horde_fresh[k] += 1
	while fallen.size() > RenderLook.HORDE_FALLEN_MAX:
		fallen.pop_front()
	while carried.size() > RenderLook.HORDE_FALLEN_MAX:
		carried.pop_front()


## The horde: slot i is away (parked straight up, out of the run until it refills or its player comes back), and is not drawn. False outside a horde
## match (a 2v2 body that is out is drawn as before).
func away(i: int) -> bool:
	return S.hordeOn and i >= 0 and i < S.fighters.size() and S.fighters[i].out


## The horde: slot i was parked or made fresh between the last two captures (it moved more than RenderLook.HORDE_JUMP_Y up or down in a tick), so
## it is drawn where it is now, never between the parked place and the fight. False outside a horde match.
func _jumped(i: int) -> bool:
	if not S.hordeOn:
		return false
	var o: int = i * 3 + 1
	return o < _prev.size() and o < _cur.size() and absf(_cur[o] - _prev[o]) > RenderLook.HORDE_JUMP_Y


## Whether fighter i has yet to start his fall in the running intro. The sim holds him high above his start spot
## until his fall beat, and the views keep him out of sight until then (PaneWorld.render). Read from the state every
## time (the timeline is the sim's own, which it keeps by template, gap and parts), so a skip or a seek needs nothing
## remembered. False when no intro runs.
func intro_held(i: int) -> bool:
	if not intro_running() or int(S.intro.scenario) < 0:
		return false
	var fall: Array = SimIntro.flatten(S.intro.scenario, S.intro.gap, S.intro.picks).fall   # by arrival: first, second
	return int(S.intro.t) <= int(fall[0 if i == int(S.intro.first) else 1])


## Ask for the intro to be skipped. The sim skips on a press from a human slot, so the next pre-clock tick carries one
## in the first human slot's intent. The sim ignores a press before its skipFrom tick (a button still held from the
## menu must not skip): a plain request shares that fate, and `hold` keeps asking until the intro ends (the demo's
## take-over: the player has just said they want to play). Outside the intro, and with no human slot, nothing happens.
func skip_intro(hold: bool = false) -> void:
	if intro_running():
		_skip_intro = maxi(_skip_intro, 2 if hold else 1)


## One fixed tick: intents for human slots, step, camera, then drain the feed and the fx events.
func tick(vw: float, vh: float) -> void:
	var inputs: Array = [null, null]
	take_players()
	hub.set_humans(S.fighters[0].ai == null, S.fighters[1].ai == null)
	for k in range(2):
		if S.fighters[k].ai == null:
			if SimInputData.right_stick_on():
				hub.set_struggle(k, SimDir.inStruggle(S, S.fighters[k]), DirBeam.pushModeOf(S, S.fighters[k]) == "stick")   # a beam clash or a finisher's contest: the stick does nothing there (Controls' K3), unless his push mode is the stick (struggle.pushMode; DirBeam.pushModeOf is "face" with it off): then it is read as the push
			hub.set_send(k, SimSkid.sendOf(S.fighters[k]))   # the skid: a let-go counts only for a press made in this send (docs/controls/brake-let-go.md)
			hub.set_sent(k, S.fighters[k].state == "launched")   # the air brake (docs/controls/brake-held.md): the layout puts the brake's button on the brake's bit while its fighter is thrown; reads sim state, the recorded intent carries the result
			inputs[k] = hub.intent(k)
	for k in range(2):
		if film_in[k] != null:
			inputs[k] = film_in[k]
	var pausing: bool = S.pause.left > 0   # Q10: this tick is one of a pausing set piece's frozen ticks
	var pre: bool = intro_running()        # the intro phase: this tick is a pre-clock tick
	if pre and _skip_intro > 0:
		for k in range(2):
			if inputs[k] != null:
				inputs[k].dash = true      # read only as "skip": nothing else runs on a pre-clock tick
				break
		if _skip_intro == 1:
			_skip_intro = 0
	elif not pre:
		_skip_intro = 0
	var t0: int = Time.get_ticks_usec()
	if lan == null:
		recorder.before_step(S, inputs)   # reads the tick's intents; SimCore.step below gets the very same inputs
	else:
		recorder.armed = false   # a network match is kept by its link, with both PCs' presses: here there is one side only, so nothing of it is recorded or saved, after the link drops either
	if (lan.tick(inputs[lan.hubSlot]) if lan != null else SimCore.step(S, inputs)):
		hub.consumed()
	elif pausing or pre:
		# A set piece runs for seconds: what is pressed during it is dropped, and on its last frozen tick every hold is
		# read as if it began now, so no pile of presses fires when the fight resumes (Controls' rule). A hit-stop is a
		# few frames: its presses are kept for the next live tick, as before. The intro's pre-clock ticks are the
		# same: a press is read on its own tick (it skips), and the press that skipped fires nothing at the clock.
		if S.pause.left > 0 or intro_running():
			hub.drop_edges()
		else:
			hub.resume()
	var t1: int = Time.get_ticks_usec()
	cam.camStep(S, S.dt, vw, vh)
	var lines: Array = S.out.feed.duplicate()
	for l in lines:
		feed.append(l)
	while feed.size() > FEED_KEEP:
		feed.pop_front()
	S.out.feed.clear()
	# VFX draws some of the reference consumer's effects itself; those events are kept from the consumer so nothing
	# is drawn twice: a fall's debris while its collapses are on, and debris, fire and dust while its earth effects
	# are on (VfxHub.reference_events).
	var fx: Array = _roof_depth(S, S.out.fx) if WorldBrunt.roofOn() else S.out.fx   # a roof send's debris and dust at the house's own depth
	fxv.consume(S, _clash_sparks(S, vfx.reference_events(_without_fall_debris(S, fx) if vfx.enabled and vfx.destruction_enabled else fx)))
	impact.scorch_sparks = not (vfx.enabled and vfx.embers_enabled)
	impact.water_marks = not (vfx.enabled and vfx.water_enabled)
	impact.ejecta_marks = not (vfx.enabled and vfx.earth_enabled)
	impact.consume(S, S.out.fx)
	pending_cues.append_array(audio_cues.consume(S, S.out.fx))
	if S.stage != null:
		pending_cues.append_array(audio_cues.consume_others(S, other_events()))   # 2v2: the brink's call from the other fights (Audio, parked behind coop_cues.json)
	drained.emit(S.out.fx, lines)
	vfx.consume(S, fx)
	_hear_rubble()
	if draw_others and S.stage != null and vfx.has_method("consume_others"):
		# 2v2: VFX draws the other fights' effects from their own events, pushed from here (its hub.consume_others)
		vfx.set("host_pushes", true)
		vfx.call("consume_others", S, other_events())
	# Rendering's flashes ask the shared register here, after VFX's of this tick: the ones that start from an event
	# (main), then a new beam and a clash, then a new hit's white body, the commonest and least needed, last.
	if not vfx.enabled:
		vfx.flashes.begin_tick(vfx.reduced_motion or vfx.reduced_flashing)   # the hub does not run its register with VFX off
	flashes_due.emit(S.out.fx)
	_ask_beams()
	_ask_hits()
	if S.hordeOn:
		_horde_events()
	hub.on_events(S.out.fx, S, lan == null or not SimCore.ended(S) or lan.overSure())   # a KO puts both players' toggled holds away once it stands (Game Design, 2026-10-28; over a network a late press can take it back, docs/net/own-ending.md); a launch keeps them
	S.out.fx.clear()
	if fxv.shake > 0.5:
		jitter = Vector2((cam_rng.next() - 0.5) * fxv.shake, (cam_rng.next() - 0.5) * fxv.shake)
	else:
		jitter = Vector2.ZERO
	fx_usec = Time.get_ticks_usec() - t1
	tick_usec = t1 - t0
	ticks += 1
	_prev = _cur
	_cur = _capture()
	_oprev = _ocur
	_ocur = _ocapture()
	_gprev = _gcur
	_gcur = _under_capture()
	_marks0 = _marks1
	_marks1 = int(S.storeN)
	plough.tick(S, S.fighters + _others, _marks0)
	ticked.emit(ticks)


## The clash's white sparks, which the sim throws 3 a tick at Clash.mid (sim/core/sim.gd), made where the knot is drawn: over a struggle's count-in
## VFX slides the knot from where the fronts met to the sim's point (struggle_trial.gd drawn_mid, as beam_view.gd asks it), and the sparks go with
## it, along the same line between the fighters. Copies: the sim's own events are never touched, and outside a slide the list goes through as it
## came. Positions only, so the spark stream draws the same numbers as before. The trial steps after the consumer (vfx.consume), so the sparks
## follow the knot a tick behind (at most 0.006 of the line), and a struggle's first tick, before the trial has taken it, keeps its three at the
## sim's point.
func _clash_sparks(S: SimState, events: Array) -> Array:
	var c = S.game.clash
	if not clash_sparks_at_knot or c == null or float(c.mid) < 0.0 or not vfx.struggle_enabled:
		return events
	var mid: float = float(c.mid)
	var d: float = vfx.struggle_trial.drawn_mid(mid) - mid
	if absf(d) < 1.0e-9:
		return events
	var dx: float = SimWrap.sdx(c.A.x, c.D.x)
	var sx: float = SimWrap.wrap(c.A.x + dx * mid)   # where the sim threw them (sim.gd's own sum)
	var sz: float = c.A.z + (c.D.z - c.A.z) * mid
	var out: Array = []
	for e in events:
		if e.type == "spark" and int(e.n) == 3 and e.col == "#ffffff" and e.spd == 700.0 and absf(SimWrap.sdx(sx, e.x)) < 0.5 and absf(e.z - sz) < 0.5:
			var m := SimState.FxEvent.new()
			for pr in e.get_property_list():
				if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					m.set(pr["name"], e.get(pr["name"]))
			m.x = SimWrap.wrap(e.x + dx * d)
			m.y = e.y + (c.D.y - c.A.y) * d
			m.z = e.z + (c.D.z - c.A.z) * d
			out.append(m)
		else:
			out.append(e)
	return out


## The roof send (World's roof.json on): a tick's events with the debris and dust of a house a body was sent down into this tick (a building_hit
## on a house by a launch aimed into a roof, WorldBrunt.MARK_ROOF) made at the house's own depth, for the consumers that draw them at an event's
## depth (VFX's earth; the reference consumer in a match with depth on): the 6 bits World throws from his entry and the bits it throws from the
## house itself (at its x) in its middle, its dust along its front. Copies, as the clash's sparks are: the sim's own events are never touched,
## and a tick with no roof hit is the same list.
static func _roof_depth(S: SimState, fx: Array) -> Array:
	var hits: Array = []
	for e in fx:
		if e.type == "building_hit" and int(e.b) >= 0 and int(e.b) < S.buildings.size() and int(e.actor) >= 0 and int(e.actor) < S.fighters.size():
			var b = S.buildings[int(e.b)]
			if WorldBrunt.isHouse(b) and S.fighters[int(e.actor)].splashed.has(WorldBrunt.MARK_ROOF):
				hits.append([b, float(e.y)])
	if hits.is_empty():
		return fx
	var out: Array = []
	for e in fx:
		var m = e
		if e.type == "debris" or e.type == "dust":
			for h in hits:
				var b = h[0]
				if absf(SimWrap.sdx(b.x, float(e.x))) < 0.005 or (e.type == "debris" and int(e.n) == 6 and absf(float(e.y) - float(h[1]) - 20.0) < 0.01):
					m = SimState.FxEvent.new()
					for pr in e.get_property_list():
						if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
							m.set(pr["name"], e.get(pr["name"]))
					m.z = b.z + (0.8 * SimBox.halfZ(b) if e.type == "dust" else 0.0)
					break
		out.append(m)
	return out


## A tick's events less the dust and debris of the buildings that fell in it, for the particle consumer while VFX
## draws the collapses itself (VfxHub.destruction_enabled), so a fall is not drawn twice. A fall's dust and debris sit
## at its building's x, and a fallen building takes no more damage, so any at a fallen building's x are the fall's;
## the dead buildings are read too, for the falls past the event cap that fold into one summary (b = -1).
static func _without_fall_debris(S: SimState, fx: Array) -> Array:
	var falls: bool = false
	for e in fx:
		if e.type == "building_fall":
			falls = true
			break
	if not falls:
		return fx
	var xs: Dictionary = {}
	for e in fx:
		if e.type == "building_fall":
			xs[snappedf(e.x, 0.01)] = true
	for b in S.buildings:
		if not b.alive:
			xs[snappedf(b.x, 0.01)] = true
	return fx.filter(func(e): return not ((e.type == "debris" or e.type == "dust") and xs.has(snappedf(e.x, 0.01))))


## Re-frame without stepping: the camera follows the current state for one tick and the snapshots shift, as after
## a tick. Only for tools that pose a state by hand (render/tools/seam_sweep.gd); the game never calls it.
func follow(vw: float, vh: float) -> void:
	cam.camStep(S, SimConst.DT, vw, vh)
	_prev = _cur
	_cur = _capture()
	_oprev = _ocur
	_ocur = _ocapture()
	_gprev = _gcur
	_gcur = _under_capture()
	_marks0 = _marks1
	_marks1 = int(S.storeN)
	plough.tick(S, S.fighters + _others, _marks0)


## VFX's big pieces that came down this tick are heard (Audio's rubble_land; presentation only, nothing in the sim). The tick test: a frozen
## tick leaves the last list in place. Length (60 to 140 units) gives the size class and the weight; the building's class gives the material.
func _hear_rubble() -> void:
	for p in vfx.meet.landed:
		if int(p.tick) != S.tick:
			continue
		var long: float = float(p.size)
		audio_cues.rubble_land(0 if long < 75.0 else (1 if long < 100.0 else 2), ["timber", "concrete", "steel"][clampi(int(p.cls), 0, 2)],
			clampf((long - 60.0) / 80.0, 0.0, 1.0), float(p.x), float(p.y))


func key_down(code: String) -> void:
	hub.key(code, true)


func key_up(code: String) -> void:
	hub.key(code, false)


func release_all() -> void:
	hub.release_all()


func toggle_ai(idx: int) -> void:
	if lan != null:
		return   # a pad leaving must not hand one PC's fighter to its AI: the PCs would part
	recorder.toggle(S, idx)
	SimCore.toggleAI(S, idx)


## Local two-player (docs/controls/local-two-player.md): the hub asks for a second player when a new device presses a
## button, and hands the slot back to the AI when the player leaves or unplugs. Every tick takes them before its
## intents; the main scene also calls this when the pause menu hands player two back, so it shows at once.
func take_players() -> void:
	for s in hub.take_joins():
		if S.fighters[s].ai != null:
			toggle_ai(s)
		hub._claim_release(s)   # the press that joined isn't a move: let it go, so the new player's first intent is empty (under the 9 November bands, A there was a taunt)
	for s in hub.take_leaves():
		if S.fighters[s].ai == null:
			toggle_ai(s)
	for n in hub.take_notes():
		input_note.emit(n)


## Interpolated fighter pose [x, y, rot]; x follows the shortest arc, so crossing the seam never lerps the long way. (The horde: a slot parked or
## made fresh this tick is where it is now, _jumped.)
func fighter_pose(i: int, a: float) -> Vector3:
	var o: int = i * 3
	if _jumped(i):
		a = 1.0
	return Vector3(_wlerp(_prev[o], _cur[o], a), lerpf(_prev[o + 1], _cur[o + 1], a), lerpf(_prev[o + 2], _cur[o + 2], a))


## Interpolated reference camera [x, y, zoom], x wrapped like a fighter's.
func camera(a: float) -> Vector3:
	var o: int = S.fighters.size() * 3
	return Vector3(_wlerp(_prev[o], _cur[o], a), lerpf(_prev[o + 1], _cur[o + 1], a), lerpf(_prev[o + 2], _cur[o + 2], a))


## Wrapped world x of the interpolated camera, at full float64 precision (Vector3 is float32).
func camera_x(a: float) -> float:
	var o: int = S.fighters.size() * 3
	return _wlerp(_prev[o], _cur[o], a)


func fighter_x(i: int, a: float) -> float:
	if _jumped(i):
		a = 1.0
	return _wlerp(_prev[i * 3], _cur[i * 3], a)


## Interpolated depth of a fighter (World's B2: a brunt launch carries him into the building rows; 0 on the plane,
## positive toward the camera).
func fighter_z(i: int, a: float) -> float:
	var o: int = S.fighters.size() * 3 + 3 + i
	if _jumped(i):
		a = 1.0
	return lerpf(_prev[o], _cur[o], a) if o < _prev.size() and o < _cur.size() else 0.0


## 2v2: the other fights' bodies, [x, y, rot, z] each, fight by fight past the one in S (between ticks S holds fight 0:
## SimStage). Empty with the switch off, or in a match of one fight.
func _ocapture() -> PackedFloat64Array:
	_others.clear()
	_others_k.clear()
	var v := PackedFloat64Array()
	if not draw_others or S.stage == null:
		return v
	var st = S.stage
	for k in range(st.fights.size()):
		if k == st.cur:
			continue
		var r = st.fights[k]
		for f in r.fighters:
			_others.append(f)
			_others_k.append(k)
			v.append(f.x)
			v.append(f.y)
			v.append(f.rot)
			v.append(f.z)
	return v


func other_count() -> int:
	return _others.size()


func other_fighter(j: int):
	return _others[j]


## The ground the match has under each body at this tick, S's fighters and then the other fights' bodies: what his height stood on THEN. A picture is up to a tick
## behind the match, and a skid cuts its trench in that tick, so the ground asked at the drawn place now is already lower than the ground he was on.
## Empty off a planet of World's field (nothing asks for it there). Read only: it fills the ground's own memo, as every read of the drawing does.
func _under_capture() -> PackedFloat64Array:
	var v := PackedFloat64Array()
	if S.frame == null or not RenderTileGround.on:
		return v
	for i in range(S.fighters.size()):
		v.append(RenderTileField.sim_under(S, S.fighters[i].x) if not away(i) else NAN)
	for f in _others:
		v.append(RenderTileField.sim_under(S, f.x))
	return v


## The ground fighter i's drawn height stands over at interpolation a, and the other fights' body j's: the match's under him at the two ticks he is drawn between. NAN: not read here.
func ground_under(i: int, a: float) -> float:
	if i >= _gcur.size() or _gcur.size() != S.fighters.size() + _others.size():
		return NAN
	var g0: float = _gprev[i] if i < _gprev.size() and not _jumped(i) else NAN
	return _gcur[i] if is_nan(g0) or is_nan(_gcur[i]) else lerpf(g0, _gcur[i], a)


func other_ground_under(j: int, a: float) -> float:
	var k: int = S.fighters.size() + j
	if k >= _gcur.size() or _gcur.size() != S.fighters.size() + _others.size():
		return NAN
	var still: bool = _gprev.size() == _gcur.size() and j * 4 + 3 < _oprev.size() and absf(SimWrap.sdx(_oprev[j * 4], _ocur[j * 4])) <= OTHER_JUMP   # as other_pose
	return lerpf(_gprev[k], _gcur[k], a) if still else _gcur[k]


## How many of the store's marks there were at the tick the picture starts from: a mark from there on came in the tick on show (RenderTileField.new_from).
func marks_before() -> int:
	return _marks0


## Every body as it is DRAWN at interpolation a, for the ground's lift under it (RenderTileField.bodies): [strip x, depth, the ground its drawn height stood on].
func bodies_drawn(a: float) -> Array:
	var out: Array = []
	var n: int = S.fighters.size()
	for i in range(n):
		var g: float = ground_under(i, a)
		if not away(i) and not is_nan(g):
			out.append([fighter_x(i, a), fighter_z(i, a), g])
	for j in range(_others.size()):
		var g: float = other_ground_under(j, a)
		if not is_nan(g):
			out.append([other_x(j, a), other_z(j, a), g])
	return out


## The fight the other fights' body j is in, its index in S.stage.fights: what Animation's view of it is asked by
## (RenderAnim.fight_view).
func other_k(j: int) -> int:
	return int(_others_k[j])


## Interpolated [x, y, rot] of the other fights' body j, as fighter_pose. One that changed places since the last tick is
## where it is now, not drawn crossing the planet.
func other_pose(j: int, a: float) -> Vector3:
	var o: int = j * 4
	if o + 3 >= _oprev.size() or absf(SimWrap.sdx(_oprev[o], _ocur[o])) > OTHER_JUMP:
		return Vector3(_ocur[o], _ocur[o + 1], _ocur[o + 2])
	return Vector3(_wlerp(_oprev[o], _ocur[o], a), lerpf(_oprev[o + 1], _ocur[o + 1], a), lerpf(_oprev[o + 2], _ocur[o + 2], a))


func other_x(j: int, a: float) -> float:
	var o: int = j * 4
	if o + 3 >= _oprev.size() or absf(SimWrap.sdx(_oprev[o], _ocur[o])) > OTHER_JUMP:
		return _ocur[o]
	return _wlerp(_oprev[o], _ocur[o], a)


func other_z(j: int, a: float) -> float:
	var o: int = j * 4 + 3
	if o >= _oprev.size() or absf(SimWrap.sdx(_oprev[o - 3], _ocur[o - 3])) > OTHER_JUMP:
		return _ocur[o]
	return lerpf(_oprev[o], _ocur[o], a)


## The other fights' events of the last tick, one list a fight past the one in S: each fight's own (out.fx), kept in its
## record from its tick until its next (SimCore._stepFights clears them there). For what draws them. Read only.
func other_events() -> Array:
	var out: Array = []
	if S.stage == null:
		return out
	for k in range(S.stage.fights.size()):
		if k != S.stage.cur:
			out.append(S.stage.fights[k].out.fx)
	return out


func _capture() -> PackedFloat64Array:
	var v := PackedFloat64Array()
	for f in S.fighters:
		v.append(f.x)
		v.append(f.y)
		v.append(f.rot)
	v.append(cam.x)
	v.append(cam.y)
	v.append(cam.z)
	for f in S.fighters:
		v.append(f.z)
	return v


## The horde's fall flight (Simulation's SimHorde.carry, cue horde_carry): the body in place `text` flies on in slot `actor`, the sim having
## swapped the two slots' bodies. Read before the tick's other events, as the sim asks (its _swap renames them all, and horde_carry comes after
## them): the capture before the tick has the two slots swapped as the bodies were, so a fall this tick reads where its body was and the flier is
## drawn on from where it was (not jumped from the parked place, a tick's travel at once). Each pane swaps its views (PaneWorld._horde_carry)
## after the falls of the ticks before (the entry's last field).
func _horde_carries() -> void:
	var n: int = S.fighters.size()
	var before: int = fallen_seq
	for e in S.out.fx:
		if e.type != "cue" or e.kind != "horde_carry" or not String(e.text).is_valid_int():
			continue
		var b: int = int(e.actor)
		var a: int = int(String(e.text))
		if a < 0 or a >= n or b < 0 or b >= n or a == b:
			continue
		if _cur.size() >= n * 4 + 3:
			for o in [a * 3, a * 3 + 1, a * 3 + 2, n * 3 + 3 + a]:
				var ob: int = o + (b - a) * (3 if o < n * 3 else 1)
				var t: float = _cur[o]
				_cur[o] = _cur[ob]
				_cur[ob] = t
		carry_seq += 1
		carried.append([carry_seq, a, b, before])


static func _wlerp(a: float, b: float, t: float) -> float:
	return SimWrap.wrap(a + SimWrap.sdx(a, b) * t)


## The match so far as a file (MatchRecorder.save): reason report, save, pause, over or quit; in `dir`, or user://reports/ with none; the file's name, or "" when there is nothing to save. Nothing leaves the PC.
func record_file(reason: String, tag: String = "", note: String = "", dir: String = "") -> String:
	return recorder.save(S, reason, tag, note, _record_build_info(), dir)


## res://build_info.json (the commit and its date, written before an export by tools/write-build-info.mjs), or {} when the build has none.
static func _record_build_info() -> Dictionary:
	if not FileAccess.file_exists("res://build_info.json"):
		return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json"))
	return j if j is Dictionary else {}
