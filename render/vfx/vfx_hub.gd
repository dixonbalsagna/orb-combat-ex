class_name VfxHub
extends RefCounted
## VFX's per-match state, shared by every pane (docs/vfx/plan.md section 5). The host calls reset() at each match
## start and consume() once per sim tick with that tick's fx events, before they are cleared. Everything here is
## presentation: it reads the sim state and the events, keeps its own history, and draws its randomness from streams
## derived from the match seed (SimRng.deriveSeed(seed, "vfx.<class>")). It never writes the sim and never touches S.rng,
## so no VFX change can alter a match (render/vfx/tools/hash_check.gd proves it).
##
## It holds the motion-trail state and the crack sets. Crack sets come from the sim's own records (S.craters and
## S.slides), not from events, so they are rebuilt identically after a seek or a snapshot restore; the mesh of each is
## built lazily by the first pane to draw (it needs the ground as the renderer has uploaded it).

## One crater's or slide's set of cracks.
class CrackSet:
	var id: int = 0
	var kind: int = 0             # 0 crater, 1 slide, 2 standing (react.gd)
	var key: int = 0
	var x: float = 0.0            # origin, wrapped world x
	var born: float = 0.0         # sim time the record was made
	var lines: Array = []         # VfxCrackGen.Line, kept while the set lives (a full rebuild after a dig uses them again)
	var laid: VfxCrackMesh = null  # what the mesh was built from, to lay it again when the ground under it moves
	var laid_at: int = 0          # the frame it was last laid
	var dug_seen: int = 0         # the count of the sim's digs it was last checked against
	var mesh: ArrayMesh = null
	var reach: float = 1.0
	var tris: int = 0
	var fissures: int = 0
	var biome: String = "plains"
	var slot: int = -1            # kind 2 (a high-tier fighter's standing cracks, react.gd): the fighter's slot
	var made: int = 0             # the hub's unfrozen tick count when the set was queued (its mesh is built CRACK_BUILD_DELAY ticks later)

## A hole a fighter left in a facade.
class Hole:
	var b: int = -1
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var w: float = 100.0
	var h: float = 100.0
	var seed: float = 0.0
	var keep: float = 1.0       # the ring's turn: the share of its opacity kept (_arena_turn)

var enabled: bool = true
var quality: int = VfxLook.Q_HIGH
var max_quality: int = VfxLook.Q_HIGH
var beam_light: bool = false        # the player's "Beam detail" (Settings): false Full, today's look; true Light, a wide beam of the trial drawn cheaper (VfxBeamLook.light; docs/vfx/beam-look.md). Presentation only
var auto_quality: bool = true       # step down when frames run slow, and back up when they recover (presentation only)
var force_reduced: bool = false     # tools: reduced motion whatever the player's option says
var reduced_motion: bool = false:   # the player's option (main sets it every frame); force_reduced wins
	set(v):
		reduced_motion = v or force_reduced
		_tell_register()
var ground_cracks: bool = false   # Rendering's GROUND_CRACKS (docs/rendering/ground-b-plan.md): the ground draws its own cracks, so this hub's crack sets are not built and not drawn. Off keeps today's. Rendering sets it: `host.vfx.ground_cracks = RenderLook.GROUND_CRACKS`
var _cracks_asked: bool = VfxLook.CRACKS_DEFAULT
var cracks_enabled: bool:   # ground cracks: off in the live build until they are approved; never on while ground_cracks is (every reader, the F6 key included, sees it off)
	get:
		return _cracks_asked and not ground_cracks
	set(v):
		_cracks_asked = v
var destruction_enabled: bool = VfxLook.DESTRUCTION_DEFAULT   # shrapnel, collapse dust and holes: off in the live build until approved
var embers_enabled: bool = VfxLook.EMBERS_DEFAULT   # scorch embers by beam variant: off until Rendering stops drawing its own
var sheet_splash_enabled: bool = true               # with World's floor on a body meeting the water is drawn as a landing on the sheet (water.slap), not a plunge; with the floor off nothing changes
var water_enabled: bool = VfxLook.WATER_DEFAULT      # dramatic water: skip spray, plunge column, beam spray, wake
var transform_enabled: bool = VfxLook.TRANSFORM_DEFAULT   # the transformation: gather, break ring, aura swap, settle
var xform := VfxTransform.new()
var standing_aura_enabled: bool = VfxLook.STANDING_AURA_DEFAULT   # the aura while charging or attacking (needs transform_enabled)
var aura := VfxAura.new()
var react_enabled: bool = VfxLook.REACT_DEFAULT      # from tier 3 the world answers: rubble, standing cracks, windows blowing out (docs/vfx/react-plan.md)
var flicker_enabled: bool = VfxLook.FLICKER_DEFAULT  # the aura flickers when the fighter is worn
var react := VfxReact.new()
var speedlines_enabled: bool = VfxLook.SPEEDLINES_DEFAULT   # speed lines alone on every launch and landed heavy (impact treatment B)
var rings_small_enabled: bool = true                    # the sim's own expanding rings are shrunk to the contact point (Orb's ring rule): _small_rings, for the reference consumer
var speed := VfxSpeed.new()
var rocks_enabled: bool = VfxLook.ROCKS_DEFAULT   # prototype: rocks hang about a tier 3 or 4 fighter (rocks.gd)
var rocks := VfxRocks.new()
var skid: VfxSkid = VfxSkid.new() if VfxSkidSteps.on() else null   # what a trench-tearing slide leaves standing (data/vfx/skid.json)
var lips: VfxLips = VfxLips.new() if VfxLips.on() else null   # torn turf and clods along its lips (the same file's "lips")
var plough: VfxPlough = VfxPlough.new() if VfxPlough.on() else null   # earth thrown up all round a ploughing body (data/vfx/plough.json)
var vapour: VfxVapour = VfxVapour.new() if VfxVapour.on() else null   # dust behind a skidding body, steam off ice, snow and water (data/vfx/vapour.json)
var blast_enabled: bool = VfxLook.BLAST_DEFAULT   # craters are bigger to look at by the causer's tier: shock ring, rim chunks, dust dome, a second fall, settling dust (blast.gd)
var blast_powerup_enabled: bool = VfxLook.BLAST_POWERUP_DEFAULT   # ... also for ground-level power-up craters, at the transformation's break only (Legal, RL-059)
var blast := VfxBlast.new()
var pressure_enabled: bool = VfxLook.PRESSURE_DEFAULT   # a ring of shoved air at a dash, a hard stop or a hard turn, by tier (pressure.gd)
var pressure := VfxPressure.new()
var shots_enabled: bool = VfxLook.SHOTS_DEFAULT   # energy blasts: every shot in S.shots drawn, the charge on the hand, the hits by outcome (shots.gd, shots_view.gd)
var shots := VfxShots.new()
var clash_wave_enabled: bool = VfxLook.CLASH_WAVE_DEFAULT   # the clash's shockwave at the meeting point: growth rings while it runs, one release at its end (clash_wave.gd): off by default
var clash_wave := VfxClashWave.new()
var burst := VfxBurst.new()                        # the blast where a struggle's point goes off (burst.gd, burst_view.gd): only on a `beam_end` cue with source `burst`
var beamplay_enabled: bool = VfxLook.BEAMPLAY_DEFAULT   # the beam plays' effects, by cue (beamplay.gd, drawn by shots_view.gd)
var beamplay := VfxBeamPlay.new()
var glare_enabled: bool = VfxLook.GLARE_DEFAULT   # the rival's glasses glare (glare.gd, drawn by shots_view.gd)
var glare := VfxGlare.new()
var press_enabled: bool = VfxLook.PRESS_DEFAULT   # the melee press styles (press.gd, drawn by shots_view.gd)
var dash := VfxDash.new()      # what a fast move leaves behind (dash.gd, drawn by dash_view.gd); its three switches are data/vfx/dash.json
var stages_enabled: bool = VfxLook.STAGES_DEFAULT   # building stages (stages.gd)
var stages := VfxStages.new()
var press := VfxPress.new()
var beat_glint_enabled: bool = false          # the beat option (UI's beat ring for every blow, the rival's too): a glint on the striking limb at the beat (press.gd)
var flashes := VfxFlashRegistry.new()          # the shared flash register: every full flash asks it (flash_registry.gd, docs/vfx/flash-registry.md)
var clear_query: Callable = Callable()          # Rendering's read of what an opened floor and the see-through patch leave visible: (x, y, z) -> 0..1, set each frame with depth on (docs/vfx/depth.md). Invalid: all of it
var cam_dist: float = 0.0                       # the camera's distance to the fighters' plane (units), set by the host each frame; 0 = unknown: effects off the plane are sized as on it (depth off)
var px_per_unit: float = 1.3                    # pixels per world unit at 1024 by 768 on the fighters' plane (the host sets it from the camera): the size of a flash for the register's weights
var reduced_flashing: bool = false:             # UI's reduced-flashing setting: the register's cap drops to 1 a second and the low-priority flashes (energy, blocks, hit rings) are not drawn. LOCKED ON while the other fights' effects are (RL-249 (6))
	set(v):
		reduced_flashing = v or (other_fights_enabled and calm_lock)
		_tell_register()
var horde := VfxHorde.new()                      # the horde's cue effects (horde.gd): a pack body's entrance streak, a worn seat's motes, a fall's dust; nothing until its cues come
var horde_enabled: bool = true
var inreach := VfxReach.new()                   # energy arts in reach and the launcher's marks (reach.gd), behind the same flag
var tremor := VfxTremor.new()                  # the catastrophe tier's tremor: dust curtains and rubble (tremor.gd, dust_view.gd), on its cue
var blastcloud := VfxBlastCloud.new()          # the catastrophe tier's blast cloud: stem, cap, dust wall and the one fireball light (blast_cloud.gd, cloud_view.gd), on its cue
var struggle := VfxBeamStruggle.new()           # the beam struggle carried by the beams themselves: who pushes, the beat, the surges (beam_struggle.gd; BeamView draws it)
var struggle_enabled: bool = true
var struggle_trial := VfxStruggleTrial.new()      # the beam trial's look (struggle_trial.gd; docs/vfx/beam-trial-look.md): only with the sim's beam-in-space switch on, which is what raises its cues and marks its beams
var carry_enabled: bool = true                 # a trial beam's carry-on drawn running past where its front stopped, ending on a burst (beam_carry.gd, carry_view.gd)
var carry := VfxBeamCarry.new()
var scars := VfxBeamScar.new()                    # the scar each beam leaves in the air as its tail draws back (beam_scar.gd, scar_view.gd; Orb 2026-10-19), behind the same flags as the beams
var scar_enabled: bool = true
var energy_heads_enabled: bool = VfxLook.HEADS_DEFAULT or VfxEnergyHeads.page_on()   # the blasts' heads and impacts in the beam's language (energy_head.gd; docs/vfx/energy-language.md): off by default (a local preview page can turn it on with ?heads=1)
var meteor := VfxMeteor.new()                     # the meteor trail: a fighter's own burn, laid in the ring's coordinates (meteor.gd, meteor_view.gd; docs/vfx/meteor-trail.md; Orb 2026-10-31)
var other_fights_enabled: bool = VfxLook.OTHER_FIGHTS_DEFAULT or VfxStageFeed.page_word() or VfxStageFeed.desktop_word():   # 2v2: the other fight's hits, sparks, dust, beams and shots, each fight with a hub of its own (stage_feed.gd): off by default; on, Reduce flashing is locked on
	set(v):
		other_fights_enabled = v
		if v and calm_lock:
			reduced_flashing = true
var stage_feed := VfxStageFeed.new()
var fx_view = null                # the host's reference fx view (SimFxView, `fxv`): the ghost tally reads Rendering's after-images from its `parts`, the list ParticleView draws (ghost_tally.gd); null in a tool with no host
var host_pushes: bool = false     # the host calls consume_others each tick with the other fights' events (Rendering's host.other_events()): the only way the other fights' events reach their hubs
var calm_lock: bool = true       # Reduce flashing is locked on while the other fights' effects are (RL-249 (6)). Only Tools' measurement run lifts it, to read the normal-mode register for Legal's clips; never a player's setting
var flash_ch: int = 0            # the register's channel for this hub: 0 the screen's own fight, 1 and up an other fight (stage_feed.gd)
var shares_register: bool = false   # this hub is a feeder of the main hub's register (adopt_register): it never resets, clocks or sizes it
var is_other: bool = false      # an other fight's hub (stage_feed.gd): it reads Animation's view of that fight (RenderAnim.fight_view), and leaves the shared colour-blind table to the main hub
var meteor_burn_enabled: bool = VfxMeteor.page_word() != "" or VfxLook.METEOR_DEFAULT   # the meteor burn: off by default (a local preview page can turn it on with the word ?meteor=1, =quiet or =loud): with it off nothing here runs and nothing draws
var flight_enabled: bool = VfxLook.FLIGHT_DEFAULT or VfxMeteor.flight_word() != ""   # the flight lines (docs/vfx/flight-lines.md): off by default; a local preview page turns them on with ?flight=1, =quiet or =loud. They use the meteor trail's ribbon
var meteor_enabled: bool = meteor_burn_enabled or flight_enabled      # the ribbon runs and draws while either is on
var perf_level: bool = VfxLook.PERF_DEFAULT       # the Performance level (perf.gd): a smaller pool, a burst's overflow batched over a few ticks, spawns on the far side skipped, fewer timed jobs a tick; off by default and then not read at all
var ash: float = 0.0                              # the world's darkening, 0 to 1 (read-only from the sim when it exists): scales a catastrophe light's peak
var catastrophe_enabled: bool = true            # the catastrophe tier's effects (nothing draws until the cues exist)
var zip := VfxZip.new()                       # the LT zip's looks (zip.gd), behind the same flag
var ghosts := VfxGhostTally.new()               # the combined ghost count: limb ghosts (f01) and body ghosts (m05) of every source, Rendering's after-images too (ghost_tally.gd)
var _vision_sig: String = ""                    # the colour-blind preset and the fighters' lane colours last applied (see _sync_vision)
var explosions_enabled: bool = VfxLook.EXPLOSIONS_DEFAULT   # the blasts erupt in flame, sparks, smoke and a smouldering scorch; a knocked-loose shot tumbles and smokes (explode.gd)
var earth_enabled: bool = VfxLook.EARTH_DEFAULT   # material chunks for `debris`, cel flames for `fire`, and the ground-contact events (docs/vfx/earth-plan.md)
var earth := VfxEarth.new()
var biomefx := VfxBiome.new()                       # the biome's own material on top of earth's (biome.gd, data/vfx/biome.json)
var biomefx_enabled: bool = VfxLook.BIOMEFX_DEFAULT
var biome_ambient_enabled: bool = VfxLook.BIOME_AMBIENT_DEFAULT
var forestfire := VfxForestFire.new()                # a burning tree's flames, embers and smoke (forest_fire.gd)
var forest_fire_enabled: bool = VfxLook.FOREST_FIRE_DEFAULT
var afterfx := VfxAfter.new()                        # what a beam leaves in the ground, drawn (after.gd; World's aftermaths, nothing while its switch is off)
var after_enabled: bool = VfxLook.AFTER_DEFAULT
var variant_debris_enabled: bool = VfxLook.VARIANT_DEBRIS_DEFAULT   # the ten gen 2 signature variants' own debris by name (biome.gd `variant`; data/vfx/biome.json `variants`)
var debris := VfxDebris.new()
var collapse_on: bool = false                     # Rendering's collapse of a fallen building is on: it draws the fall, this hub its chunks and dust (collapse.gd; docs/vfx/collapse.md). Their code sets it beside their switch. Off: today's skirt of dust
var collapse := VfxCollapse.new()
var _down: Dictionary = {}                         # into_hole: buildings already known to be down, so the ones a summary fall folds in can be found (_folded)
var _stood: Dictionary = {}                       # building -> the height it last stood at, kept round the fighters (_keep_heights): a struck fall needs it (_struck_fall)
var _stood_x := PackedFloat64Array()              # ... and each fighter's x last tick, to tell which bodies are moving
var meet := VfxMeet.new()                         # a sent body meeting a building (meet_hit.gd); off until data/vfx/collapse.json `meet.enabled`
var _lane_table := PackedFloat32Array()           # the lane table of this match, for a building's wall tones (read once)
var water := VfxWater.new()
var holes: Array = []               # Hole
var trails: Array = [VfxTrailState.new(), VfxTrailState.new()]
var accents: Array = [Color.WHITE, Color.WHITE]
var seed: int = 1
var ticks: int = 0                  # unfrozen ticks consumed (for the tests)
var crack_sets: Array = []          # CrackSet, oldest first
var crack_pending: Array = []       # CrackSet waiting for a mesh
var crack_builds: int = 0           # meshes built (for the tests and the bench)
var crack_relays: int = 0           # ... and laid again because the ground under them had moved
var crack_drape: bool = VfxLook.CRACK_DRAPE_DEFAULT   # the strips follow the ground (crack_mesh.gd, crack-drape): off by default
var crack_build_usec: int = 0       # total time spent building them
var _rng_trail: SimRng
var _rng_hole: SimRng
var stat_consume_usec: int = 0     # time spent in consume(), for the bench and the budget table
var stat_consume_n: int = 0
var stat_consume_max: int = 0
var _slow: float = 0.0              # seconds spent below AUTO_DOWN_FPS
var _fast: float = 0.0              # seconds spent at or above AUTO_UP_FPS
var _hold: float = 0.0              # no step up for this long after a step down
var _duel_crack_tick: int = -1000000   # the unfrozen tick of the last duel crack web (one in 30)
var _last_crater = null             # the newest crater record already turned into a set
var _last_slide = null
var _next_id: int = 1
var _fell := [false, false]        # an `entrance_fall` was seen for the slot: the intro is being played (not skipped)
var _intro_seen: bool = false

const AUTO_DOWN_FPS: float = 42.0
const AUTO_DOWN_S: float = 2.0
const AUTO_UP_FPS: float = 57.0
const AUTO_UP_S: float = 8.0
const AUTO_HOLD_S: float = 20.0


## A flight comes to a building's side and turns up it (sim/core `wall_meet`; docs/vfx/wall-dust.md): a small puff off the face at the touch, out from the wall, larger with the speed. Nothing under `min_speed`:
## a walker's lean is not a landing. n: the side along the line the wall is on.
var wall_puffs: int = 0      # made this match, for the checks

func _on_wall_meet(S: SimState, e) -> void:
	var v: float = float(e.amount)
	var lo: float = VfxReact.p("wall", "min_speed")
	if v < lo:
		return
	var k: float = clampf((v - lo) / maxf(VfxReact.p("wall", "full_speed") - lo, 1.0), 0.0, 1.0)
	var q: float = VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)] * (0.5 if reduced_motion else 1.0)
	var n: int = maxi(int(round(lerpf(VfxReact.p("wall", "puffs_min"), VfxReact.p("wall", "puffs_max"), k) * q)), 1)
	var out: float = -signf(float(e.n))
	var spread: float = VfxReact.p("wall", "spread_bh") * VfxLook.BH
	var s1: float = lerpf(VfxReact.p("wall", "s1_min_bh"), VfxReact.p("wall", "s1_max_bh"), k) * VfxLook.BH
	var life: float = lerpf(VfxReact.p("wall", "life_min"), VfxReact.p("wall", "life_max"), k)
	var sp: float = lerpf(VfxReact.p("wall", "out_min"), VfxReact.p("wall", "out_max"), k)
	debris.z_shift = float(_g(e, "z", 0.0))
	for i in range(n):
		var u: float = (float(i) + 0.5) / float(n) * 2.0 - 1.0      # down the face from above the touch to below it
		var h: float = fposmod(sin(float(S.tick * 7 + i * 13 + int(e.actor) * 31) * 12.9898) * 43758.5453, 1.0)
		debris.dust_puff(VfxPalette.biome_key(float(e.x)), float(e.x) + out * 6.0, float(e.y) + u * spread, 0.0, out * sp * (0.6 + 0.8 * h), u * sp * 0.5 - 30.0,
			VfxReact.p("wall", "s0_bh") * VfxLook.BH, s1 * (0.8 + 0.4 * h), life * (0.85 + 0.3 * h), 0, Color(0.64, 0.61, 0.57))
	debris.z_shift = 0.0
	wall_puffs += n


func reset(S: SimState, p_seed: int) -> void:
	beam_hold = 0
	blows.reset()
	if not is_other:
		ParticleView.beam_calm = false
		VfxBeamLook.calm_on = false
		FighterView.beam_calm = false
		ParticleView.calm_hits = 0.0
		FighterView.calm_outline = false
		FighterView.jolt_by = {}
		FighterView.deep_by = {}
	wall_puffs = 0
	seed = p_seed & 0xFFFFFFFF
	ticks = 0
	_rng_trail = SimRng.new(SimRng.deriveSeed(seed, "vfx.trail"))
	_rng_hole = SimRng.new(SimRng.deriveSeed(seed, "vfx.hole"))
	debris.reset(seed)
	stage_feed.reset()
	clash_wave.reset()
	burst.reset()
	xform.reset(seed)
	aura.reset()
	react.debris = debris
	react.reset()
	speed.reset(seed)
	rocks.reset(seed)
	if skid != null:
		skid.reset(seed)
	if lips != null:
		lips.reset(seed)
	if plough != null:
		plough.reset(seed)
	if vapour != null:
		vapour.reset(seed)
	blast.reset()
	pressure.reset()
	shots.reset()
	beamplay.reset()
	glare.reset()
	press.reset()
	stages.reset()
	stages.piece_tone = piece_tone
	zip.reset()
	dash.reset()
	_burst_at = []
	_burst_from = -1.0
	if not is_other:
		ParticleView.calm_burst = []
	collapse.reset(seed)
	_down.clear()
	if VfxCollapse.into_hole_on():
		for i in range(S.buildings.size()):
			if not S.buildings[i].alive:
				_down[i] = true
	_stood.clear()
	_stood_x.resize(0)
	meet.reset(seed)
	var collapse_w: String = VfxCollapse.word()
	if collapse_w != "":
		collapse_on = collapse_w != "0"
	_lane_table = PackedFloat32Array()
	if dash.full_on:      # the full pick (the data's switch or the word `--dash=pick`) lays the flight lines too, as the dial's third step does
		flight_enabled = true
		meteor_enabled = true
	inreach.reset()
	horde.reset()
	tremor.reset()
	blastcloud.reset()
	scars.reset()
	carry.reset()
	meteor.reset()
	struggle.reset()
	struggle_trial.reset()
	ghosts.reset()
	_vision_sig = ""
	if not shares_register:
		flashes.reset(reduced_motion or reduced_flashing)
	press.flash_sink = flashes
	inreach.registry = flashes
	zip.flashes = flashes
	shots.flashes = flashes
	earth.debris = debris
	earth.plough = plough
	earth.reset()
	biomefx.debris = debris
	biomefx.flashes = flashes
	biomefx.reset()
	forestfire.debris = debris
	forestfire.reset()
	afterfx.debris = debris
	afterfx.reset()
	water.debris = debris
	water.reset()
	debris.water = water
	VfxPalette.warm()
	holes.clear()
	for i in range(trails.size()):
		trails[i].reset()
		if i < S.fighters.size():
			accents[i] = VfxLook.trail_accent(String(S.fighters[i].aura))
	crack_sets.clear()
	crack_pending.clear()
	crack_builds = 0
	crack_relays = 0
	var drape_w: String = VfxCrackMesh.drape_word()
	if drape_w != "":
		crack_drape = drape_w != "0"
	crack_build_usec = 0
	_last_crater = null
	_last_slide = null
	_fell = [false, false]
	_intro_seen = false


## The register learns the reduced setting the moment it is set, not at its next tick: Camera's hard cuts ask it before the hub's consume (CD-04).
func _tell_register() -> void:
	if flashes != null and not shares_register:
		flashes.reduced = reduced_motion or reduced_flashing


## Once per displayed frame with its wall-clock time: the automatic quality step. Below 42 fps for 2 s drops a level;
## at or above 57 fps for 8 s (and 20 s after the last drop) climbs back. Never affects the sim.
func note_frame(delta: float) -> void:
	if not auto_quality or delta <= 0.0:
		return
	var fps: float = 1.0 / maxf(delta, 1e-4)
	_hold = maxf(0.0, _hold - delta)
	if fps < AUTO_DOWN_FPS:
		_slow += delta
		_fast = 0.0
	else:
		_slow = 0.0
		if fps >= AUTO_UP_FPS:
			_fast += delta
		elif fps < 52.0:
			_fast = 0.0
	if _slow >= AUTO_DOWN_S and quality > VfxLook.Q_LOW:
		quality -= 1
		_slow = 0.0
		_hold = AUTO_HOLD_S
	elif _fast >= AUTO_UP_S and _hold <= 0.0 and quality < max_quality:
		quality += 1
		_fast = 0.0


## One tick's fx events, in order, plus the state after the tick.
func consume(S: SimState, events: Array) -> void:
	if not enabled:
		return
	var t0: int = Time.get_ticks_usec()
	if shares_register:
		flashes.channel = flash_ch      # every flash this hub asks is the other fight's, in the one register
	_consume(S, events)
	if shares_register:
		flashes.channel = 0
	var dt_us: int = Time.get_ticks_usec() - t0
	stat_consume_usec += dt_us
	stat_consume_n += 1
	stat_consume_max = maxi(stat_consume_max, dt_us)


## The Settings screen's Beam detail (UI's row `beam_detail`, which the host passes here): "light" draws a wide beam of the trial cheaper, anything else is Full, today's look. Drawing only; flipping it
## builds no shader (docs/vfx/beam-look.md).
func set_beam_detail(mode: String) -> void:
	beam_light = mode == "light"


## An other fight's hub feeds the screen's register (RL-249 (1)): it holds the main hub's object in place of one of its own and asks it on channel `ch`. Called once, after reset, by stage_feed.gd.
func adopt_register(reg: VfxFlashRegistry, ch: int) -> void:
	flashes = reg
	flash_ch = ch
	shares_register = true
	press.flash_sink = flashes
	inreach.registry = flashes
	zip.flashes = flashes
	shots.flashes = flashes
	biomefx.flashes = flashes


## The host's push (2v2): one fx list for each fight past the first, as Rendering's host reads them (`host.other_events()`), into that fight's own hub, once a tick after `consume`. The only way in: `consume` never reads the other fights itself.
## Needs `host_pushes` (the host says it will) and `other_fights_enabled`.
func consume_others(S: SimState, lists: Array) -> void:
	if other_fights_enabled and host_pushes and S.stage != null:
		stage_feed.feed(S, self, lists)


## The colour-blind preset (UI's `colour_vision`, UiLook.vision): every effect that draws in a fighter's lane or aura colour (VfxAura.lane_color, VfxLook.trail_accent, so the press looks, the zip,
## energy in reach, the wind-up rings, the launcher's chevrons, the shots, the aura and the transformation) reads Art's preset colour for that fighter (UiLook.lane, by its roster id) in place of its
## own. Off, the table is empty and nothing changes by a pixel. The table is keyed by the fighter's own aura hex and rebuilt when the preset or the fighters change.
func _sync_vision(S: SimState) -> void:
	if is_other:
		return
	var mode: String = UiLook.vision
	var sig: String = mode
	var bodies: Array = SimStage.bodies(S) if S.stage != null else S.fighters      # every fight's bodies: the table is shared by every hub
	for f in bodies:
		sig += "|" + String(f.id) + String(f.aura)
	if sig == _vision_sig:
		return
	_vision_sig = sig
	var m: Dictionary = {}
	if mode != "off":
		for f in bodies:
			var own: Color = RenderLook.col(String(f.aura))
			var lane: Color = UiLook.lane(String(f.id).to_lower(), own)    # by roster id, lower case: the key Art's data and UI's alias use
			if not lane.is_equal_approx(own):
				m[String(f.aura).to_lower()] = lane
	VfxAura.vision_map = m
	VfxAura.vision_mode = mode
	for i in range(mini(accents.size(), S.fighters.size())):
		accents[i] = VfxLook.trail_accent(String(S.fighters[i].aura))


func _consume(S: SimState, events: Array) -> void:
	if not enabled:
		return
	if not shares_register:
		flashes.ppu = px_per_unit
		flashes.cam_dist = cam_dist
	# The horde's flight carry (cue `horde_carry`: actor the flight slot, text the place the felled body left; docs/sim/fall-flight-api.md): what is kept by slot moves with the body, before anything reads it.
	for e in events:
		if e.type == "cue" and String(e.kind) == "horde_carry":
			_carry_slot(S, int(String(e.text)), int(e.actor))
	debris.keep_behind.clear()
	for f in S.fighters:
		if (f.state == "down" or f.state == "launched") and not (plough != null and plough.may_cover(S.fighters.find(f), S)):     # thrown, sliding, slamming in, or lying; a fast ploughing body may be covered for a moment (Orb, 22 December)
			debris.keep_behind.append(Vector3(f.x, f.y, f.z))
	debris.clear_query = clear_query
	if perf_level != debris.perf:
		debris.perf = perf_level
	if perf_level:
		var fxs := PackedFloat64Array()
		for f in S.fighters:
			fxs.append(f.x)
		debris.far_x = fxs
		debris.far_half = 512.0 / maxf(px_per_unit, 0.05) * VfxPerf.p("far", "reach_k") + VfxPerf.p("far", "margin")
	if not shares_register:
		flashes.begin_tick(reduced_motion or reduced_flashing)      # the screen's register has one clock: the main hub's
	if catastrophe_enabled:
		tremor.step(reduced_motion or reduced_flashing)
		tremor.on_events(S, events)
		tremor.rubble(S, debris, reduced_motion or reduced_flashing)
		blastcloud.step(S, flashes, ash)
		blastcloud.on_events(S, events)
	for e in events:
		if e.type == "arena_turn":
			_arena_turn(S, e)
	if scar_enabled and not reduced_flashing:      # under Reduce flashing no scar is left in the air: with the body it was over the limit on a lone beam (RL-529)
		scars.step(S)
	else:
		scars.reset()
	if not is_other:
		_beam_calm_step(S)
	debris.puff_area_cap = VfxLook.PUFF_AREA_SHARE * VfxFlashRegistry.AREA_FULL / maxf(px_per_unit * px_per_unit, 0.05)
	debris.ember_area_cap = VfxLook.EMBER_AREA_SHARE * VfxFlashRegistry.AREA_FULL / maxf(px_per_unit * px_per_unit, 0.05) * (0.5 if (reduced_motion or reduced_flashing) else 1.0)
	_sync_vision(S)
	var dt: float = SimConst.DT
	var frozen: bool = true
	for e in events:
		if e.type == "tick":
			dt = e.dt
			frozen = e.frozen
	if transform_enabled:
		xform.step(frozen)   # the clock runs through a pause: a full or short version is played during the sim's frozen ticks
		for e in events:
			if e.type == "transform":
				xform.begin(int(e.actor), float(e.tier), String(_g(e, "version", "live")), float(_g(e, "dur", 0.0)))
	if transform_enabled:
		# The break's flash asks the register once, when the break begins; transform_view draws it from VfxTransform.p, so the answer is the scale p applies.
		var gate: float = 1.0
		for f in xform.forms:
			var tb: float = f.age - float(f.g)
			if tb >= 0.0 and tb < VfxTransform.p("break", "flash_ticks"):
				if not f.flash_asked:
					f.flash_asked = true
					f.flash_ok = flashes.ask("transform", VfxPress.lane_of(S, f.slot), S.tick, VfxFlashRegistry.disc_px(VfxTransform.p("break", "flash_radius_bh") * VfxLook.BH, flashes.ppu_at(S.fighters[f.slot].z)), 0.2)
				if not f.flash_ok:
					gate = 0.0
		VfxTransform.flash_scale = gate
	if transform_enabled and standing_aura_enabled:
		aura.step(S, frozen, xform.forms)
	for e in events:
		if e.type == "land" or e.type == "bounce" or e.type == "journey_end":
			var ta: int = int(e.actor)
			if ta >= 0 and ta < trails.size():
				trails[ta].cut()
	if speedlines_enabled:
		speed.step()
		speed.observe(S)
		# One streak an exchange (VfxSpeed): the hits that get a panel first, then the launch, then the heavies.
		for e in events:
			var tp: String = e.type
			if tp == "limb_break" or tp == "ko" or tp == "finisher_start" or (tp == "decisive" and (e.kind == "clash" or e.kind == "beam" or e.kind == "beam_clash")):
				speed.panel()
		for e in events:
			if e.type == "launch":
				_speed_launch(S, e)
		for e in events:
			if e.type == "damage" and (e.kind == "heavy" or e.kind == "medium") and e.number:
				_speed_heavy(S, e)
	VfxBeamLook.quality = quality
	VfxBeamLook.light = beam_light
	debris.now = fx_now(S)
	earth.entrance_now = false
	earth.biomefx = biomefx if biomefx_enabled else null
	if transform_enabled and standing_aura_enabled:
		aura.step_mark(frozen)
		for e in events:
			if e.type == "last_stand_ready":
				aura.mark_ready(int(e.actor), float(e.dur))
			elif e.type == "last_stand_end":
				aura.mark_end(int(e.actor), String(e.kind))
	for e in events:
		if e.type == "entrance_fall":
			_intro_seen = true
			var fa: int = int(e.actor)
			if fa >= 0 and fa < 2:
				_fell[fa] = true
		elif e.type == "entrance_land":
			var la: int = int(e.actor)
			# mode "air" (World's hovering start): the arrival brakes and stops in the air, so there is nothing under the feet: no dust, no ring, no clods, no splash.
			if la >= 0 and la < 2 and _fell[la] and String(_g(e, "mode", "")) != "air":
				debris.quality = quality
				debris.reduced = reduced_motion
				if sheet_splash_enabled and water_enabled and WorldFill.floorOn() and float(_g(e, "r", 0.0)) < 1.0 and not WorldWater.burialOK(S, float(e.x)):   # he came down onto the sheet and dug nothing (rulings 2026-10-30 row 13): a splash, not clods and dust
					debris.z_shift = float(_g(e, "z", 0.0))
					water.slap(S, float(e.x), float(e.y), -1, maxf(float(e.y1) - float(e.y), 1.0))
					debris.z_shift = 0.0
				elif earth_enabled:
					earth.entrance_now = true
					earth.on_entrance_land(S, e)
	for e in events:
		if e.type == "cue" and String(e.kind) == "duel" and int(float(_g(e, "k", 0.0))) >= int(VfxReach.pm("wave_min_level")):
			_duel_wave(S, e)
	_sync_cracks(S)
	if shots_enabled:
		shots.half_ids = VfxHorde.half_shots(events) if horde_enabled else {}
		shots.explode_enabled = explosions_enabled
		shots.step(S, frozen, debris)
		debris.quality = quality
		debris.reduced = reduced_motion
		shots.on_events(S, events, debris, water if water_enabled else null, quality, reduced_motion)
	if carry_enabled:
		carry.step(S, events)
		if shots_enabled:
			debris.quality = quality
			debris.reduced = reduced_motion
			for c in carry.bursts:
				shots.carry_burst(S, debris, float(c[0]), float(c[1]), float(c[2]), float(c[3]), c[4])
	else:
		carry.reset()
	if not is_other:
		var booms: int = int(burst.made.get("boom", 0))
		burst.wave_on = clash_wave_enabled
		burst.on_events(S, events, reduced_motion or reduced_flashing, px_per_unit, flashes)
		if clash_wave_enabled and int(burst.made.get("boom", 0)) > booms:
			clash_wave.one_ring = true      # the burst has no ring of its own, and the wave's release draws one, not two (RL-565)
		debris.quality = quality
		debris.reduced = reduced_motion
		burst.step(S, debris, quality, reduced_motion)
	if clash_wave_enabled:
		clash_wave.on_events(S, events, debris, quality, reduced_motion)
		clash_wave.step(S, frozen, debris, quality, reduced_motion)
	if beamplay_enabled:
		beamplay.step(S, frozen, debris)
		debris.quality = quality
		debris.reduced = reduced_motion
		beamplay.on_events(S, events, debris)
	if glare_enabled:
		glare.step(S, frozen)
		glare.on_events(S, events, xform.forms, rocks.level)
	if stages_enabled:
		debris.quality = quality
		debris.reduced = reduced_motion
		stages.step(S, frozen, debris, Callable(self, "front_z"), quality, reduced_motion)
		stages.on_events(S, events, debris, Callable(self, "front_z"), quality, reduced_motion)
	if not is_other:
		_calm_burst(S)
	if horde_enabled:
		horde.step(S, frozen)
		horde.calm = reduced_motion or reduced_flashing
		horde.on_events(S, events, reduced_motion, debris)
	if not is_other:
		dash.step(S, events, frozen)     # on its own switches, not the press styles'
		_dash_dust()
	VfxGround.dug(events)
	if reduced_flashing or VfxBlowMarks.body_on():      # a body striking a body is marked with Reduce flashing off too
		blows.on_events(S, events if reduced_flashing else events.filter(func(ev): return ev.type == "body_hit"), debris.ground_of if debris.ground_of.is_valid() else func(x: float, z: float) -> float: return WorldTerrain.groundY(S, x, z))
		blows.step(S, SimConst.DT, frozen)
	elif not blows.chips.is_empty() or not blows.puffs.is_empty() or not blows.jolts.is_empty() or not blows.bursts.is_empty():
		blows.reset()
	if not is_other:
		FighterView.jolt_by = blows.jolt_offsets(SimConst.DT, FighterView.HEIGHT, reduced_motion)
		FighterView.deep_by = blows.deep_tones()
	if vapour != null and not is_other:
		vapour.calm = reduced_flashing or flashes.reduced
		vapour.still = reduced_motion
		vapour.share = VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)]
		vapour.step(S, events, dt * 0.1 if frozen else dt, frozen, debris)
	if press_enabled:
		press.beat_glint = beat_glint_enabled
		press.step(S, frozen)
		press.on_events(S, events, reduced_motion)
		zip.step(S, frozen)
		zip.on_events(S, events, reduced_motion)
		debris.quality = quality
		debris.reduced = reduced_motion
		inreach.step(S, frozen, debris, press)
		inreach.on_events(S, events, reduced_motion, debris, press)
		inreach.struggle_marks = not struggle_enabled          # the beams carry the struggle: the old rings are off while they do
		if struggle_enabled:
			struggle_trial.no_spray = reduced_flashing      # no splinters off a body in a beam under Reduce flashing (RL-529)
			struggle_trial.step(S, events, reduced_motion or reduced_flashing, dt, debris)
			struggle.trial = struggle_trial.active
			struggle.step(S, events, reduced_motion or reduced_flashing, dt)
		else:
			struggle.reset()
			struggle_trial.reset()
		press.regrant()
		ghosts.fx_src = fx_view
		ghosts.step(S, events, press, zip, frozen, reduced_motion, dash)
	if destruction_enabled or cracks_enabled or embers_enabled or water_enabled or react_enabled or earth_enabled or rocks_enabled or blast_enabled or shots_enabled or beamplay_enabled or stages_enabled or meet.on:
		debris.quality = quality
		debris.reduced = reduced_motion
		water.begin_tick()
		if rocks_enabled and not frozen:
			rocks.step(S, xform.forms, [trails[0].speed_bh, trails[1].speed_bh], VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)] * (0.5 if reduced_motion else 1.0))
		if skid != null:
			if frozen:
				skid.keep(S)      # the line may turn under what lies, moving or not
			else:
				skid.step(S)
		if lips != null:
			if frozen:
				lips.keep(S)      # the line may turn under what lies, moving or not
			else:
				lips.step(S)
		if plough != null:
			if frozen:
				plough.keep(S)      # the line may turn under what lies, moving or not
			else:
				plough.own_fight = not is_other
				plough.step(S, debris)
		if earth_enabled and not frozen:
			earth.step_skid(S)
		if forest_fire_enabled and not frozen:
			forestfire.step(S, dt, VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)], reduced_motion)
		if after_enabled and not frozen:
			afterfx.step(S, dt, VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)], reduced_motion)
		if biomefx_enabled and biome_ambient_enabled and not frozen:
			biomefx.ambient(S, dt, VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)], reduced_motion)
		if react_enabled and not frozen:
			react.step(S, self, xform.forms)
		if react_enabled:
			react.prune(fx_now(S))
		var fall_xs: Dictionary = {}          # the dust and debris of a building that fell in this tick are the fall's (building_fall), not the `debris` events'
		if (destruction_enabled or collapse_on) and earth_enabled:
			var any_fall: bool = false
			for e in events:
				if e.type == "building_fall":
					any_fall = true
					fall_xs[snappedf(float(e.x), 0.01)] = true
			if any_fall:
				for b in S.buildings:
					if not b.alive:
						fall_xs[snappedf(b.x, 0.01)] = true
		_keep_heights(S)
		var floored: Dictionary = {}          # buildings with a floor_hit this tick: the floor path draws their burst
		for e in events:
			if e.type == "floor_hit":
				floored[int(_g(e, "b", -1))] = true
		var met: Dictionary = {}              # buildings a sent body met this tick (sim/core/meet.gd): meet_hit.gd draws those, in place of the floor path and the meeting's loose chips
		var met_x: Array = []
		var met_fall: Dictionary = {}         # and their falls, so the big pieces land on the heap
		if meet.on:
			for e in events:
				if VfxMeet.outcome_of(e) != "":
					met[int(e.b)] = e
					met_x.append(float(e.x))
				elif e.type == "building_fall":
					met_fall[int(_g(e, "b", -1))] = e
		for e in events:
			match e.type:
				"building_hit":
					if VfxMeet.outcome_of(e) != "":      # a meeting is never the brunt's whole-building burst (a bounce would be drawn as a crash through)
						if meet.on:
							meet.hit(self, S, e, met_fall.get(int(e.b)))
					elif destruction_enabled:
						_on_building_hit(S, e, floored)
				"floor_hit":
					if destruction_enabled and not met.has(int(_g(e, "b", -1))):
						_on_floor_hit(S, e)
				"floors_fall":
					if destruction_enabled:
						_on_floors_fall(S, e)
				"chain_link":
					if destruction_enabled:
						_on_chain_link(S, e)
				"knockback":
					if plough != null:
						plough.knock(S, e)
				"building_fall":
					if VfxCollapse.into_hole_on():
						if int(_g(e, "b", -1)) >= 0:
							_down[int(_g(e, "b", -1))] = true
						elif collapse_on:
							_folded(S, e)
					if collapse_on and int(_g(e, "b", -1)) >= 0 and (String(_g(e, "mode", "implode")) == "implode" or (VfxCollapse.hit_first() and met.has(int(_g(e, "b", -1))))):
						_on_collapse(S, e)
						_struck_fall(S, e, met.get(int(_g(e, "b", -1))))
					elif destruction_enabled:
						_on_building_fall(S, e)
					elif meet.on:
						var gone: int = int(_g(e, "b", -1))
						holes = holes.filter(func(h): return h.b != gone)      # a house a body went through has since fallen
				"wall_meet":
					if earth_enabled or destruction_enabled:
						_on_wall_meet(S, e)
				"scorch":
					var own: bool = variant_debris_enabled and VfxBiome.has_variant(String(e.variant))   # a gen 2 row's own debris, in place of the scorch embers
					if embers_enabled and not own:
						debris.z_shift = float(_g(e, "z", 0.0))
						debris.embers(S, float(e.x), float(e.y), float(e.power), String(e.variant))
						debris.z_shift = 0.0
					if own:
						debris.z_shift = float(_g(e, "z", 0.0))
						biomefx.variant(S, String(e.variant), float(e.x), float(e.y) + 4.0, 0.0, float(e.power), VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)], reduced_motion)
						debris.z_shift = 0.0
					if biomefx_enabled:
						debris.z_shift = float(_g(e, "z", 0.0))
						biomefx.scorch(S, float(e.x), float(e.y) + 4.0, 0.0, float(e.power), VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)], reduced_motion)
						debris.z_shift = 0.0
				"splash":
					if water_enabled and int(e.n) >= 10:
						debris.z_shift = float(_g(e, "z", 0.0))
						if sheet_splash_enabled and WorldFill.floorOn():   # the floor on: he lands on the sheet, not under it
							water.slap(S, float(e.x), float(e.y), VfxWater.thrown_at(S, events, float(e.x)))
						else:
							water.plunge(S, float(e.x), float(e.y), int(e.n))
						debris.z_shift = 0.0
				"skim":
					if water_enabled:
						debris.z_shift = float(_g(e, "z", 0.0))
						water.skim(S, float(e.x), float(e.y), float(e.spd), int(e.n))
						debris.z_shift = 0.0
				"debris":
					if earth_enabled and not fall_xs.has(snappedf(float(e.x), 0.01)) and not _near_any(float(e.x), met_x):
						earth.on_debris(e)
				"dust":
					if earth_enabled and not fall_xs.has(snappedf(float(e.x), 0.01)) and not _near_any(float(e.x), met_x):
						earth.on_dust(e, 0.2 if (beamplay_enabled and beamplay.calm_at(float(e.x))) else 1.0)
				"fire":
					if earth_enabled:
						earth.on_fire(e)
				"land", "bounce", "left_ground", "tumble_end", "journey_end":
					if earth_enabled:
						earth.on_contact(S, e)
				"slide":
					if earth_enabled:
						earth.on_slide_end(S, e)
				"crater":
					if earth_enabled:
						earth.on_crater_ejecta(e, S)
					if react_enabled:
						react.on_crater(S, e, self)
					if blast_enabled:
						blast.on_crater(S, e, debris, fx_now(S), blast_powerup_enabled, xform.forms)
				"crater_refused":
					if earth_enabled:
						earth.on_crater_refused(e, S)      # the dig was refused (an earlier crater is there): its ejecta and rim dust at a share, nothing of the bowl
				"beamSplash":
					if water_enabled:
						debris.z_shift = float(_g(e, "z", 0.0))
						_on_beam_splash(S, float(e.x))
						debris.z_shift = 0.0
				"water_fill":
					if water_enabled:
						debris.z_shift = float(_g(e, "z", 0.0))
						water.on_fill(S, float(e.x), float(e.y), float(e.r), float(e.spd), float(e.dur), float(_g(e, "z", 0.0)))
						debris.z_shift = 0.0
				"water_wave":
					if water_enabled:
						debris.z_shift = float(_g(e, "z", 0.0))
						water.on_wave(S, float(e.x), float(e.y), float(e.r), int(e.n), float(e.dur), float(_g(e, "z", 0.0)))
						debris.z_shift = 0.0
				"water_douse":
					if water_enabled:
						debris.z_shift = float(_g(e, "z", 0.0))
						water.on_douse(S, float(e.x), float(e.w), int(e.n), float(_g(e, "z", 0.0)))
						debris.z_shift = 0.0
		if water_enabled and not frozen:
			water.wake(S)
			water.slide_in(S, events)
		if water_enabled and not frozen:
			water.step_fills(S)
		# Bits fly on sim time: a tenth of a step in hit-stop, like the reference consumer's particles.
		debris.step(S, dt * 0.1 if frozen else dt)
	if meet.on and not frozen:
		meet.step(S, dt, debris)
	if collapse_on and not frozen:
		collapse.step(S, dt, VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)] * (0.5 if reduced_motion else 1.0))
	if frozen:
		return
	ticks += 1
	for i in range(mini(trails.size(), S.fighters.size())):
		trails[i].step(S, S.fighters[i], dt, _rng_trail, quality, reduced_motion)
	if pressure_enabled:
		pressure.step(S, trails, xform.forms, quality, reduced_motion)
	if meteor_enabled:
		meteor.flight_on = flight_enabled
		meteor.burn_on = meteor_burn_enabled or not flight_enabled
		meteor.step(S, dt, quality, reduced_motion or reduced_flashing)


## The full pick's dust: a puff of the ground's own colour where a move took off or came down on the ground (dash.gd `asks`), the ground's answer at the two ends only. Always emptied, so nothing waits when the earth effects are off.
func _dash_dust() -> void:
	if dash.asks.is_empty():
		return
	if earth_enabled:
		for k in dash.asks:
			earth.on_dust({"n": int(VfxDash.fp("dust_n")), "x": float(k.x), "y": float(k.y), "z": float(k.z), "col": "#888888"}, 1.0)
	dash.asks = []


## Orb's speed dial (render/core/dev_dials.gd): 0 nothing, 1 the copies and the tracers (as the game plays today), 2 the full pick, which also lays the flight lines of a fighter at top speed (docs/vfx/speed-pick.md).
func set_speed_pick(step: int) -> void:
	dash.set_level(step)
	flight_enabled = step >= 2 or VfxLook.FLIGHT_DEFAULT or VfxMeteor.flight_word() != ""
	meteor_enabled = meteor_burn_enabled or flight_enabled


## A felled pack body left place `from` for flight slot `to` and is the same body in mid-flight. Every effect that holds a slot number and follows that body takes the new one. `to` held an away body until this
## tick, so an effect still pointing at it belongs to an earlier flier and is over (it would otherwise jump to the fresh body that refills `from`). The motion trails, the aura, the rocks and the other slot-sized
## state are the two players' only, so a seat never moves and nothing of theirs is touched. Effects laid at a point in the world (the fall's dust, speed lines, landings) hold no slot and need nothing.
func _carry_slot(S: SimState, from: int, to: int) -> void:
	if from < SimHorde.seats or from >= SimHorde.placeEnd() or to < SimHorde.placeEnd() or to >= S.fighters.size():
		return
	press.carry_slot(from, to)
	inreach.carry_slot(from, to)
	zip.carry_slot(from, to)
	horde.carry_slot(from, to)
	shots.carry_slot(from, to)


# ------------------------------------------------------------------------------ buildings: hits, chains and falls

## The depth of a building's facade, where its shrapnel and holes sit: Rendering draws a building at the sim's own z
## (centre z, footprint depth d; z is positive toward the camera, buildings stand behind the plane), so the facade is
## z + d / 2. A building without depth data falls back to the old render-side place.
func front_z(b) -> float:
	if b != null and b.d > 0.0:
		return b.z + b.d * 0.5
	return RenderLook.Z_BUILDING_FRONT


## Is x within a body's length or two of one of these places? (The loose chips a meeting's own tick throws at the body would come out on the camera side of it.)
static func _near_any(x: float, xs: Array) -> bool:
	for m in xs:
		if absf(SimWrap.sdx(x, float(m))) < 300.0:
			return true
	return false


## A field of an event that may not carry it (the sim's FxEvent, or the mock's): the value, or dflt when absent.
static func _g(e, key: String, dflt = null):
	var v = e.get(key)
	return dflt if v == null else v


## The launched fighter's real speed from the event's normalised one: the horizontal share of a launch carries the
## traversal factor (TRAV_LAUNCH, up to 6), so a flat launch is several times faster than spd says.
static func _real_speed(spd: float, ux: float, uy: float) -> float:
	var h: float = absf(ux) / maxf(absf(ux) + absf(uy), 0.001)
	return spd * (1.0 + (SimPower.trav - 1.0) * h)


## A launched fighter went into a building (building_hit, docs/architecture/fx-events.md: b, x y z at the near face, outcome,
## link, spd, ux, uy, kind, w, h, victim). A skyscraper (5 floors or more) also sends floor_hit in the same tick; then
## the floor path draws the burst and this only adds nothing. A smaller building gets the whole-building burst here, and a
## hole decal if it stands (heavy, wreck, crack); Rendering cuts the tunnels of skyscrapers into their meshes.
func _on_building_hit(S: SimState, e, floored: Dictionary) -> void:
	var bi: int = int(_g(e, "b", -1))
	if bi < 0 or bi >= S.buildings.size() or floored.has(bi):
		return
	var b = S.buildings[bi]
	var ux: float = float(_g(e, "ux", 1.0))
	var uy: float = float(_g(e, "uy", 0.0))
	var dir := Vector2(ux, uy)
	if dir.length() < 0.01:
		dir = Vector2(1.0, 0.0)
	dir = dir.normalized()
	var sp: float = _real_speed(float(_g(e, "spd", 0.0)), dir.x, dir.y)
	if sp <= 1.0:
		sp = 4000.0
	var g: float = WorldStructures.baseY(S, b)
	var top: float = g + b.h
	var sgn: float = 1.0 if dir.x >= 0.0 else -1.0
	var yi: float = clampf(float(_g(e, "y", g + b.h * 0.4)), g + 40.0, top - 40.0)
	var xi: float = SimWrap.wrap(float(_g(e, "x", b.x - sgn * b.w * 0.5)) + sgn * minf(b.w * 0.15, 60.0))
	var xo: float = b.x + sgn * b.w * 0.5
	var yo: float = clampf(yi + (dir.y / maxf(absf(dir.x), 0.15)) * b.w * 0.6, g + 40.0, top - 40.0)
	var outcome: String = String(_g(e, "outcome", "collapse"))
	var link: int = int(_g(e, "link", 1))
	var fz: float = front_z(b)
	debris.wall = piece_tone(S, bi)
	debris.burst_through(S, b.x, b.w, b.h, fz, xi, yi, xo, yo, dir.x, dir.y, sp, outcome, link)
	debris.wall = Color(0.0, 0.0, 0.0, 0.0)
	var size: float = clampf(90.0 + 0.02 * b.h, 110.0, 260.0)
	if outcome != "collapse":
		_add_hole(bi, xi, yi, fz, size * 0.85, size * 1.1)
	if not VfxDebris.stays_in(outcome) and outcome != "collapse":
		_add_hole(bi, xo, yo, fz, size * 1.1, size * 1.4)


## A brunt struck floors of a skyscraper (floor_hit: b, floor (the lowest), n (floors cleared, 0 for crack and dent), outcome
## punch, crack or dent, x y z, ux uy). The burst is confined to the floors hit and a row of windows along the facade blows
## out; Rendering draws the tunnel itself from fmask, so no decal is made here.
func _on_floor_hit(S: SimState, e) -> void:
	var bi: int = int(_g(e, "b", -1))
	if bi < 0 or bi >= S.buildings.size():
		return
	var b = S.buildings[bi]
	var F: int = maxi(int(b.floors), 1)
	var fh: float = b.h / float(F)
	var g: float = WorldStructures.baseY(S, b)
	var k: int = clampi(int(_g(e, "floor", 0)), 0, F - 1)
	var span: int = maxi(int(_g(e, "n", 0)), WorldBrunt.HIT_FLOORS)
	var y0: float = g + float(k) * fh
	var y1: float = y0 + float(span) * fh
	var ux: float = float(_g(e, "ux", 1.0))
	var uy: float = float(_g(e, "uy", 0.0))
	var dir := Vector2(ux, uy)
	if dir.length() < 0.01:
		dir = Vector2(1.0, 0.0)
	dir = dir.normalized()
	var sgn: float = 1.0 if dir.x >= 0.0 else -1.0
	var outcome: String = String(_g(e, "outcome", "punch"))
	var sp: float = _real_speed(float(_g(e, "spd", 0.0)), dir.x, dir.y)
	if sp <= 1.0:
		sp = 4000.0
	var xi: float = SimWrap.wrap(float(_g(e, "x", b.x - sgn * b.w * 0.5)) + sgn * minf(b.w * 0.15, 60.0))
	var xo: float = b.x + sgn * b.w * 0.5
	var ym: float = (y0 + y1) * 0.5
	debris.pane = VfxPanes.grid(S, b)
	debris.wall = piece_tone(S, bi)
	debris.floor_hit(S, b.x, b.w, front_z(b), xi, xo, ym, (y1 - y0) * 0.5, dir.x, dir.y, sp, outcome)
	debris.wall = Color(0.0, 0.0, 0.0, 0.0)
	debris.pane = {}


## The stack above a cleared span pancaked (floors_fall: b, from, to, n, x, z, w): floors from to to (inclusive) broke.
func _on_floors_fall(S: SimState, e) -> void:
	var bi: int = int(_g(e, "b", -1))
	if bi < 0 or bi >= S.buildings.size():
		return
	var b = S.buildings[bi]
	var F: int = maxi(int(b.floors), 1)
	debris.pancake(S, float(_g(e, "x", b.x)), float(_g(e, "w", b.w)), b.h / float(F), WorldStructures.baseY(S, b), int(_g(e, "from", 0)), int(_g(e, "to", 0)), front_z(b))


func _on_chain_link(S: SimState, e) -> void:
	var bi: int = int(_g(e, "to", -1))
	var z: float = RenderLook.Z_BUILDING_FRONT
	if bi >= 0 and bi < S.buildings.size():
		z = front_z(S.buildings[bi])
	debris.wall = piece_tone(S, bi)
	debris.chain_tunnel(float(_g(e, "x", _g(e, "x0", 0.0))), float(_g(e, "y", _g(e, "y0", 0.0))), float(_g(e, "x1", 0.0)), float(_g(e, "y1", 0.0)), z, int(_g(e, "link", 1)), 1.0)
	debris.wall = Color(0.0, 0.0, 0.0, 0.0)


## A building falls while Rendering draws it as a collapse (collapse.gd): its chunks and the dust at its base, on the schedule both share. Its holes go with it.
func _on_collapse(S: SimState, e) -> void:
	var bi: int = int(_g(e, "b", -1))
	holes = holes.filter(func(h): return h.b != bi)
	var x: float = float(_g(e, "x", 0.0))
	var w: float = float(_g(e, "w", 300.0))
	var h: float = float(_g(e, "depth", 800.0))
	var fz: float = front_z(null)
	if bi < S.buildings.size():
		fz = front_z(S.buildings[bi])
	var ground: float = WorldTerrain.groundY(S, x)
	var hole := Vector2.ZERO
	if VfxCollapse.into_hole_on() and bi >= 0 and bi < S.buildings.size():
		var b = S.buildings[bi]
		ground = VfxCollapse.floor_of(S, e, b)      # its pieces start from its own floor line, not from the ground on the fighters' line
		hole = VfxCollapse.hole_under(S, x, b.z, w, ground)
	collapse.add(S, bi, x, fz, ground, w, h, float(_g(e, "delay", 0.0)), float(_g(e, "cx", x)), wall_tones(S, bi), hole.x, hole.y)


## The buildings a blast brought down past the sim's cap of fall events come as one summary (b -1, n of them): each is found here (down, not yet known, nearest the blast first) and falls like the rest.
func _folded(S: SimState, e) -> void:
	var cx: float = float(_g(e, "cx", 0.0))
	var reach: float = VfxCollapse.p("into_hole", "reach")
	var found: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive:
			_down.erase(i)      # (a rollback can stand one up again)
		elif not _down.has(i) and absf(SimWrap.sdx(cx, b.x)) <= reach:
			found.append(Vector2(absf(SimWrap.sdx(cx, b.x)), i))
	found.sort()      # by distance, then index
	for k in range(mini(int(_g(e, "n", 0.0)), found.size())):
		var i: int = int(found[k].y)
		var b = S.buildings[i]
		_down[i] = true
		_on_collapse(S, {"b": i, "x": b.x, "w": b.w, "depth": b.h, "delay": clampf(found[k].x / WorldStructures.IMPLODE_SPEED, 0.0, WorldStructures.IMPLODE_MAX_DELAY), "cx": cx})


## The fall just added, when a body met that building on this tick: it breaks at the hit first (VfxCollapse.struck; off unless plan.hit_first).
func _struck_fall(S: SimState, e, hit) -> void:
	var bi: int = int(_g(e, "b", -1))
	if hit == null or bi < 0 or bi >= S.buildings.size() or collapse.falls.is_empty():
		return
	var f = collapse.falls[collapse.falls.size() - 1]
	if f.bi == bi:
		f.k = clampf(float(_stood.get(bi, f.h)) / maxf(f.h, 1.0), 0.05, 1.0)   # a house already damaged stands lower than the plan's full height (Rendering's fall does the same sum)
		f.plan = VfxCollapse.struck(f.plan, (float(hit.y) - (f.g if f.live else WorldStructures.baseY(S, S.buildings[bi]))) / f.k, VfxCollapse.way_of(hit, float(e.x)))


## The heights of the standing buildings a body could meet next (plan.hit_first): round the two seats, and round any other body that is moving. The building_fall event carries only the full height,
## and a building that has just fallen no longer says what it stood at; only standing ones are written here, so it keeps the last tick's.
const STOOD_REACH: float = 600.0

func _keep_heights(S: SimState) -> void:
	if not (collapse_on and VfxCollapse.hit_first()):
		return
	var n: int = S.fighters.size()
	if _stood_x.size() != n:
		_stood_x.resize(n)
		_stood_x.fill(1.0e12)
	for i in range(n):
		var x: float = S.fighters[i].x
		var moved: bool = _stood_x[i] > 1.0e11 or absf(SimWrap.sdx(_stood_x[i], x)) >= 6.0
		_stood_x[i] = x
		if i >= 2 and not moved:
			continue
		for bi in WorldStructures.along(S, x, x, STOOD_REACH):
			_stood[bi] = WorldStructures.curH(S.buildings[bi])


## Two tones of a building's wall, as Rendering builds it: the body's colour and a darker one.
func wall_tones(S: SimState, bi: int) -> Array:
	var wall := Color(0.55, 0.56, 0.58)
	if bi >= 0 and bi < S.buildings.size():
		if _lane_table.is_empty():
			_lane_table = RenderLanes.table(S)
		var b = S.buildings[bi]
		var ps: Array = RenderShapes.parts(b, RenderShapes.city_look(b, RenderShapes.look_of(_lane_table, b)), -1.0)
		if not ps.is_empty():
			wall = (ps[0][RenderShapes.COL] as Color) * PlanetView.house_calm   # a piece comes off as dark as its wall stands (run_calm in a Pile-On)
	if VfxCollapse.wall_pieces_on():
		var k: float = VfxCollapse.p("wall_pieces", "face_k")      # the front as the building shader lights it: a loose piece is drawn unlit
		wall = _no_darker(Color(wall.r * k, wall.g * k, wall.b * k))
	wall.a = 1.0
	return [wall, wall.darkened(0.3)]


## The tone the chunks off building bi are made in (debris.wall): its wall's, a little under it; alpha 0 with wall_pieces off.
func piece_tone(S: SimState, bi: int) -> Color:
	if not VfxCollapse.wall_pieces_on() or bi < 0 or bi >= S.buildings.size():
		return Color(0.0, 0.0, 0.0, 0.0)
	var c: Color = wall_tones(S, bi)[0]
	var k: float = VfxCollapse.p("wall_pieces", "piece_k")
	return _no_darker(Color(c.r * k, c.g * k, c.b * k, 1.0))


## A piece's tone is never under wall_pieces.min_lum: off a dark tower it reads lighter than the wall instead of vanishing into it.
static func _no_darker(c: Color) -> Color:
	var lin: Color = c.srgb_to_linear()
	var least: float = VfxCollapse.p("wall_pieces", "min_lum")
	if 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b >= least:
		return c
	return VfxBeamLook.at_lum(c, least)


## A building fell (the sim's building_fall: b, x, y = its depth z, w, depth = its height, mode, delay, cx, rubble, n).
## Its holes go with it. b -1 is a district of implodes folded into one event (n of them).
func _on_building_fall(S: SimState, e) -> void:
	var bi: int = int(_g(e, "b", -1))
	if bi < 0:
		debris.district(S, float(_g(e, "x", 0.0)), float(_g(e, "n", 1.0)))
		return
	holes = holes.filter(func(h): return h.b != bi)
	var w: float = float(_g(e, "w", 300.0))
	var h: float = float(_g(e, "depth", 800.0))
	var fz: float = front_z(null)
	if bi < S.buildings.size():
		fz = front_z(S.buildings[bi])
	debris.wall = piece_tone(S, bi)
	debris.building_fall(S, float(_g(e, "x", 0.0)), w, h, fz, String(_g(e, "mode", "implode")), float(_g(e, "delay", 0.0)), float(_g(e, "cx", 0.0)))
	debris.wall = Color(0.0, 0.0, 0.0, 0.0)


func _add_hole(bi: int, x: float, y: float, z: float, w: float, h: float) -> void:
	var n_here: int = 0
	for hl in holes:
		if hl.b == bi:
			n_here += 1
	if n_here >= VfxLook.HOLES_PER_BUILDING:
		for i in range(holes.size()):
			if holes[i].b == bi:
				holes.remove_at(i)
				break
	var hl := Hole.new()
	hl.b = bi
	hl.x = SimWrap.wrap(x)
	hl.y = y
	hl.z = z + 2.5
	hl.w = w
	hl.h = h
	hl.seed = _rng_hole.next()
	holes.append(hl)
	while holes.size() > VfxLook.HOLES_MAX:
		holes.pop_front()


# ---------------------------------------------------------------------------------------------------- crack sets

## Turn the sim's new crater and slide records into crack sets (queued for a mesh). Records are the truth: a list that
## no longer holds the newest record we saw (a new match, a seek, a snapshot restore) is rebuilt from what it holds.
func _sync_cracks(S: SimState) -> void:
	if not cracks_enabled:
		return
	var nc: int = S.craters.size()
	var start: int = 0
	if _last_crater != null:
		var i: int = S.craters.rfind(_last_crater)
		if i >= 0:
			start = i + 1
		else:
			_drop_kind(0)
			start = maxi(0, nc - VfxLook.CRACK_SETS_MAX)
	elif nc > VfxLook.CRACK_SETS_MAX:
		start = nc - VfxLook.CRACK_SETS_MAX
	for j in range(start, nc):
		_queue_crater(S, S.craters[j])
	_last_crater = S.craters[nc - 1] if nc > 0 else null
	var ns: int = S.slides.size()
	start = 0
	if _last_slide != null:
		var i2: int = S.slides.rfind(_last_slide)
		if i2 >= 0:
			start = i2 + 1
		else:
			_drop_kind(1)
			start = maxi(0, ns - VfxLook.CRACK_SETS_MAX)
	elif ns > VfxLook.CRACK_SETS_MAX:
		start = ns - VfxLook.CRACK_SETS_MAX
	for j in range(start, ns):
		_queue_slide(S, S.slides[j])
	_last_slide = S.slides[ns - 1] if ns > 0 else null


## A duel of perfects from level 3 (cue `duel`): the windows of the buildings within 4 body heights go (react.on_wave), and at levels 3, 5, 7 and 8 the ground under the pair takes a
## crack web of the level's size (a crater-style set at the middle of the pair, on the cracks layer and its caps: at most one set in 30 ticks, dry ground that takes cracks only).
func _duel_wave(S: SimState, e) -> void:
	var slot: int = int(e.actor)
	var vic: int = int(_g(e, "target", 1 - slot))
	if slot < 0 or slot >= S.fighters.size() or vic < 0 or vic >= S.fighters.size() or vic == slot:
		return
	var lvl: int = int(float(_g(e, "k", 3.0)))
	var fa = S.fighters[slot]
	var mx: float = SimWrap.wrap(fa.x + SimWrap.sdx(fa.x, S.fighters[vic].x) * 0.5)
	if react_enabled:
		react.on_wave(S, mx, lvl, self)
	if not cracks_enabled or not (lvl == 3 or lvl == 5 or lvl == 7 or lvl >= 8):
		return
	if ticks - _duel_crack_tick < 30 and _duel_crack_tick >= 0:
		return
	var r: float = (1.2 + 0.15 * float(lvl)) * VfxLook.BH
	var key: int = VfxCrackGen.crater_key(mx, r, 0.0)
	var energy: float = 6.0 + 2.5 * float(lvl)
	var biome: String = VfxPalette.biome_key(mx)
	if WorldWater.surfaceAt(S, mx) != WorldWater.DRY or not VfxPalette.takes_cracks(biome):
		return
	var lines: Array = VfxCrackGen.crater_lines(seed, key, r, energy, false, "duel", quality)
	if lines.is_empty():
		return
	var cs := CrackSet.new()
	cs.kind = 0
	cs.key = key
	cs.x = mx
	cs.born = fx_now(S)
	cs.biome = biome
	cs.lines = lines
	_add(cs)
	_add_vents(S, cs)
	_duel_crack_tick = ticks


func _drop_kind(kind: int) -> void:
	crack_sets = crack_sets.filter(func(cs): return cs.kind != kind)
	crack_pending = crack_pending.filter(func(cs): return cs.kind != kind)


func _queue_crater(S: SimState, c) -> void:
	# The entrance craters (no owner, dug at clock zero: docs/architecture/intro-phase.md) get no crack set: at the side-on camera their fine
	# draped cracks read as dark dashes on the sand beside the bowl (the intro reel), and the bowl and its rim already mark them.
	if float(c.owner) < 0.0 and c.t == 0.0:
		return
	var sp = c.get("special")
	var special: bool = bool(sp) if sp != null else false
	var key: int = VfxCrackGen.crater_key(c.x, c.r, c.depth)
	var lines: Array = VfxCrackGen.crater_lines(seed, key, c.r, c.energy, special, String(c.cause), quality)
	var biome: String = VfxPalette.biome_key(c.x)
	if lines.is_empty() or WorldWater.surfaceAt(S, c.x) != WorldWater.DRY or not VfxPalette.takes_cracks(biome):
		return
	var cs := CrackSet.new()
	cs.kind = 0
	cs.key = key
	cs.x = SimWrap.wrap(c.x)
	cs.born = c.t + float(S.intro.t) * SimConst.DT   # on the effects clock (fx_now)
	# An entrance crater of a match that starts from the intro's end state (the default skip) is there from the first frame: drawn grown,
	# not spreading at the clock. A played intro digs it at the landing, and it spreads then.
	if float(c.owner) < 0.0 and c.t == 0.0 and not _intro_seen:
		cs.born -= 10.0
	cs.biome = biome
	cs.lines = lines
	_add(cs)
	_add_vents(S, cs)


func _queue_slide(S: SimState, sl) -> void:
	var dxt: float = SimWrap.sdx(sl.x0, sl.x1)
	var key: int = VfxCrackGen.slide_key(sl.x0, sl.x1, sl.hw)
	var lines: Array = VfxCrackGen.slide_lines(seed, key, dxt, sl.hw, sl.energy, sl.surface > 0.5, quality)
	if lines.is_empty():
		return
	var cs := CrackSet.new()
	cs.kind = 1
	cs.key = key
	cs.x = SimWrap.wrap(sl.x0)
	cs.born = sl.t
	cs.biome = VfxPalette.biome_key(sl.x0)
	cs.lines = lines
	if not VfxPalette.takes_cracks(cs.biome):
		return
	_add(cs)
	_add_vents(S, cs)


func _add(cs: CrackSet) -> void:
	cs.id = _next_id
	_next_id += 1
	cs.made = ticks
	crack_sets.append(cs)
	crack_pending.append(cs)
	while crack_sets.size() > VfxLook.CRACK_SETS_MAX:
		var old: CrackSet = crack_sets.pop_front()
		crack_pending.erase(old)


## Build the next queued set's mesh (the layer calls this, a couple a frame, once the ground is uploaded).
func build_next_crack(S: SimState, ground: GroundField) -> void:
	if crack_pending.is_empty():
		return
	# The crater's own tick carries the sim's dig, the ejecta, the blast and the ground's update; the crack's mesh (a GDScript strip build, about 0.7 ms natively, 5 ms or more on an old laptop) waits
	# for the ticks after it. The crack grows from its `born` time, so a set that appears two ticks late is a crack two ticks (a thirtieth of a second) into its growth.
	var first: CrackSet = crack_pending[0]
	if ticks >= first.made and ticks - first.made < VfxLook.CRACK_BUILD_DELAY:
		return
	var cs: CrackSet = crack_pending.pop_front()
	var t0: int = Time.get_ticks_usec()
	var b := VfxCrackMesh.new()
	b.drape = crack_drape
	cs.mesh = b.build(S, ground, cs.x, cs.lines, cs.born, cs.biome)
	cs.reach = b.reach
	cs.tris = b.tris
	for ln in cs.lines:
		if ln.fissure:
			cs.fissures += 1
	if crack_drape:
		cs.laid = b
		cs.dug_seen = dig_count(S)
	else:
		cs.lines = []        # (kept only to lay the set again)
	crack_builds += 1
	crack_build_usec += Time.get_ticks_usec() - t0
	if cs.mesh == null:
		crack_sets.erase(cs)


static func dig_count(S: SimState) -> int:
	return int(S.storeN) + S.craters.size() + S.slides.size()


## A set whose ground has moved is laid again. After a dig the ground is read in full at a few of its points and the set is built again if they disagree; otherwise only the tile is read (cheap).
## `from` and `step` pick which points are glanced at. True when the mesh changed.
func follow_ground(S: SimState, ground: GroundField, cs: CrackSet, frame: int, turn: int, check_dug: bool) -> bool:
	if not crack_drape or cs.mesh == null or cs.laid == null or frame - cs.laid_at < VfxLook.CRACK_RELAY_GAP:
		return false
	var t0: int = Time.get_ticks_usec()
	var m: ArrayMesh = null
	if check_dug and cs.dug_seen != dig_count(S):
		cs.dug_seen = dig_count(S)
		if cs.laid.dug(S, ground, cs.x):
			var b := VfxCrackMesh.new()
			b.drape = true
			m = b.build(S, ground, cs.x, cs.lines, cs.born, cs.biome)
			if m != null:
				cs.laid = b
	if m == null:
		var step: int = maxi(cs.laid.centre.size() / VfxLook.CRACK_GLANCES, 1)
		if cs.laid.tile_moved(S, ground, cs.x, turn % step, step):
			m = cs.laid.relay(S, ground, cs.x)
	if m == null:
		return false
	cs.mesh = m
	cs.laid_at = frame
	crack_relays += 1
	crack_build_usec += Time.get_ticks_usec() - t0
	return true


## Dust jets along a fresh fissure, one where the crack's front reaches each few points, so the split breathes as it opens.
## Only for a set that is fresh (a rebuild after a seek draws none), and only if the debris pool is running.
func _add_vents(S: SimState, cs: CrackSet) -> void:
	if fx_now(S) - cs.born > 0.5:
		return
	var reach: float = 1.0
	for ln in cs.lines:
		for p in ln.pts:
			reach = maxf(reach, p.length())
	for ln in cs.lines:
		if not ln.fissure:
			continue
		var i: int = 2
		while i < ln.pts.size():
			var p: Vector2 = ln.pts[i]
			debris.vent(cs.born + clampf(p.length() / reach, 0.0, 1.0) * VfxLook.CRACK_GROW_S / 1.15, SimWrap.wrap(cs.x + p.x), p.y, ln.w0)
			i += 3


## A beam sample low over the sea: the beam's power and direction come from the beam nearest to x (S.beams).
func _on_beam_splash(S: SimState, x: float) -> void:
	var best = null
	var bd: float = 1e30
	for b in S.beams:
		var d: float = absf(SimWrap.sdx(b.ox, x))
		if d < bd:
			bd = d
			best = b
	var power: float = best.pw if best != null else 1.0
	var dir: float = 1.0 if best == null or best.ux >= 0.0 else -1.0
	water.beam(S, x, power, dir, S.tick)


## A crack set made by the reactions (react.gd), queued for a mesh like any other. Returns it.
func make_set(kind: int, key: int, x: float, born: float, biome: String, lines: Array) -> CrackSet:
	var cs := CrackSet.new()
	cs.kind = kind
	cs.key = key
	cs.x = x
	cs.born = born
	cs.biome = biome
	cs.lines = lines
	_add(cs)
	return cs


## A launch (the sim's `launch`: actor was launched by target): a streak toward the launched fighter along his launch.
func _speed_launch(S: SimState, e) -> void:
	var a: int = int(e.actor)
	if a < 0 or a >= S.fighters.size():
		return
	var f = S.fighters[a]
	var dx: float = f.vx
	var dy: float = f.vy
	if absf(dx) + absf(dy) < 1.0:
		dx = float(_g(e, "face", 1.0))
		dy = 0.0
	speed.offer_launch(f.x, f.y + VfxLook.CHEST_Y, dx, dy, a, f.z)


## A heavy that landed (a `damage` event of kind heavy with a number): a streak from the attacker toward the hit.
func _speed_heavy(S: SimState, e) -> void:
	var v: int = int(e.victim)
	var at: int = int(e.attacker)
	var dx: float = 1.0
	var dy: float = 0.0
	if at >= 0 and at < S.fighters.size():
		dx = SimWrap.sdx(S.fighters[at].x, float(e.x))
		dy = float(e.y) - (S.fighters[at].y + VfxLook.CHEST_Y)
	var z: float = S.fighters[v].z if v >= 0 and v < S.fighters.size() else 0.0
	speed.offer_heavy(float(e.x), float(e.y), dx, dy, v, z)


## The events the reference particle consumer (render/core/particle_view.gd's source, `SimFxView`) should be given: the tick's
## The ring's turn (World's window 3, Rendering's 2026-10-22d, the EP's brief): at `arena_turn {n, x (the pivot), amount, k}` the sim drops its marks beyond the pivot's zone (12,000 units each way) and keeps the
## ones inside, faded out across it; Rendering fades its crater heat the same way. The ground and building marks of VFX follow on the same tick: the beams' scars, the ground cracks, the facade holes, the
## scorches the energy arts leave and the resting chunks, embers and puffs of the debris pool are GONE beyond the zone; inside it each keeps a share by its distance (1 in the inner quarter, a smooth fall to 0 at the
## edge): a hole its opacity, a scar its width, a crack set stays while the share is over a third and goes below it (a crack mesh has no opacity of its own). Presentation only: it reads the event and
## the lists it owns, and writes nothing of the sim. `carry` may be set on the event (a test's small zone); the default is World's 12,000.
const TURN_CARRY := 12000.0


static func turn_weight(d: float, carry: float = TURN_CARRY) -> float:
	var inner: float = carry * 0.25
	if d <= inner:
		return 1.0
	if d >= carry:
		return 0.0
	return 1.0 - smoothstep(inner, carry, d)


func _arena_turn(S: SimState, e) -> void:
	var px: float = float(e.x)
	var carry: float = float(_g(e, "carry", TURN_CARRY))
	var kept: Array = []
	for h in holes:
		h.keep = turn_weight(absf(SimWrap.sdx(px, h.x)), carry)
		if h.keep >= 0.05:
			kept.append(h)
	holes = kept
	var cs_kept: Array = []
	for cs in crack_sets:
		if turn_weight(absf(SimWrap.sdx(px, cs.x)), carry) >= 1.0 / 3.0:
			cs_kept.append(cs)
	crack_sets = cs_kept
	var cp_kept: Array = []
	for cs in crack_pending:
		if turn_weight(absf(SimWrap.sdx(px, cs.x)), carry) >= 1.0 / 3.0:
			cp_kept.append(cs)
	crack_pending = cp_kept
	var sc_kept: Array = []
	var gone: Array = []
	for sc in scars.list:
		var mid: float = SimWrap.wrap(sc.ox + sc.ux * sc.reach * 0.5)
		sc.keep = turn_weight(absf(SimWrap.sdx(px, mid)), carry)
		if sc.keep >= 0.1:
			sc_kept.append(sc)
		else:
			gone.append(sc)
	scars.list = sc_kept
	# the dropped scars stay in the model's id table (a beam still alive must not make a new scar): the model forgets them once their beam is gone
	inreach.fx = inreach.fx.filter(func(f): return not (f.style == "scorch" and absf(SimWrap.sdx(px, float(f.x))) > carry))
	debris.bits = debris.bits.filter(func(b): return absf(SimWrap.sdx(px, float(b.x))) <= carry)
	stages._next_puff.clear()       # the smoking shells are keyed by building index, and the buildings are laid again
	if meteor_enabled:
		meteor.on_turn(px, carry)


## Orb's rule for every ring round a fighter (2026-10-22): hug the contact point, small, or remove it. The sim's own `ring` events (the power-up's, a launch's, a landing's: growth 300 to 1,300 units a second,
## so a ring of two to ten body heights) go to the reference consumer with their growth cut to a share (`ring_growth_k`) and capped (`ring_growth_max`), and their start radius capped, so each is a small ring
## at the point it happened and no more. The events themselves are not touched (audio and the hash read the originals): the consumer gets copies.
const RING_GROWTH_K := 0.12
const RING_GROWTH_MAX := 80.0
const RING_R0_MAX := 12.0


func _small_rings(events: Array) -> Array:
	var any: bool = false
	for e in events:
		if e.type == "ring":
			any = true
			break
	if not any:
		return events
	var out: Array = []
	for e in events:
		if e.type != "ring":
			out.append(e)
			continue
		var c := SimState.FxEvent.new()
		for pr in e.get_property_list():
			if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				c.set(pr["name"], e.get(pr["name"]))
		c.gr = minf(float(e.gr) * RING_GROWTH_K, RING_GROWTH_MAX)
		c.r0 = minf(float(e.r0), RING_R0_MAX)
		out.append(c)
	return out


## events less the `debris`, `fire` and `dust` events this hub draws itself as material chunks, cel flames and dust puffs (VfxEarth). Rendering's
## host passes this to the reference consumer so a chunk or a flame is not drawn twice; with the effects off, or the hub disabled,
## it returns the events as they came.
func reference_events(events: Array) -> Array:
	if enabled and horde_enabled:
		events = VfxHorde.lighten(events)      # a flurry's half is drawn as a lighter hit (horde.gd `lighten`): copies, and only when the sim said "half"
	if enabled and dash.on():
		var quiet: bool = false
		for e in events:
			if dash.mutes(e):
				quiet = true
				break
		if quiet:
			events = events.filter(func(ev): return not dash.mutes(ev))   # a move that leaves solid copies sends no outline after-images as well
	if enabled and rings_small_enabled:
		events = _small_rings(events)
	if enabled and not is_other:
		for e in events:
			if VfxBurst.is_burst(e):
				events = events.filter(func(ev): return ev.type != "ring")   # the sim's own two rings on a struggle's burst: the burst and the wave's one ring say it (RL-565)
				break
	if not (enabled and earth_enabled):
		return events
	for e in events:
		if e.type == "debris" or e.type == "fire" or e.type == "dust":
			return events.filter(func(ev): return ev.type != "debris" and ev.type != "fire" and ev.type != "dust")
	return events


## The effects clock: the sim's time plus the pre-clock ticks of an intro (docs/architecture/intro-phase.md). The sim clock stands
## still through the intro, but effects run at full speed there (the `tick` mark says frozen: false), so jobs, crack growth and the
## blow-out list run on this instead. After the intro it is the sim's time plus a constant.
func fx_now(S: SimState) -> float:
	return S.T + float(S.intro.t) * SimConst.DT


## A struggle's end burst, drawn calmer under UI's Reduce flashing (ParticleView.calm_burst): where the point last stood, for a second after the struggle ends; empty at every other time, and with the option off.
var _burst_at: Array = []       # [x, y, z] of the point while the struggle holds
var _burst_from: float = -1.0   # the sim's time it ended

func _calm_burst(S: SimState) -> void:
	var c = S.game.clash
	if c != null:
		var mid: float = c.mid if c.mid >= 0.0 else 0.5 + (1.0 if c.aw else -1.0) * 0.35 * SimMathx.jclamp((S.T - c.t0) / c.dur, 0.0, 1.0)      # sim.gd's own sum
		_burst_at = [SimWrap.wrap(c.A.x + SimWrap.sdx(c.A.x, c.D.x) * mid), c.A.y + (c.D.y - c.A.y) * mid + 38.0, c.A.z + (c.D.z - c.A.z) * mid]
		_burst_from = -1.0
		ParticleView.calm_burst = []
		return
	if not _burst_at.is_empty() and _burst_from < 0.0:
		_burst_from = S.T
	if _burst_from >= 0.0 and reduced_flashing and S.T - _burst_from <= 1.0:
		ParticleView.calm_burst = [_burst_at[0], _burst_at[1], _burst_at[2], S.T - _burst_from]
		return
	if _burst_from >= 0.0 and S.T - _burst_from > 1.0:
		_burst_at = []
		_burst_from = -1.0
	ParticleView.calm_burst = []


## Under Reduce flashing, "a beam is on": while a beam or a beam struggle is in the sim, and calm_beam.hold_s after. Rings, sparks and after-images are drawn soft and a hit lights no body (ParticleView, FighterView).
var beam_hold: int = 0      # ticks the condition still holds
var blows := VfxBlowMarks.new()      # under Reduce flashing a blow is said by chips and grit, nothing that lights (blow_marks.gd, shard_view.gd)


func beam_calm() -> bool:
	return reduced_flashing and beam_hold > 0


func _beam_calm_step(S: SimState) -> void:
	if not S.beams.is_empty() or S.game.clash != null:
		beam_hold = int(round(VfxBeamLook.calm_beam("hold_s") / SimConst.DT))
	elif beam_hold > 0:
		beam_hold -= 1
	ParticleView.beam_calm = beam_calm()
	FighterView.beam_calm = beam_calm()
	VfxBeamLook.calm_on = beam_calm()
	# a blow is calm at all times under Reduce flashing, beam or none (RL-529: both plain brawls read over)
	var calm: float = VfxBeamLook.calm_hits("calm") if reduced_flashing else 0.0
	ParticleView.calm_hits = calm
	ParticleView.clock = S.T
	FighterView.calm_outline = reduced_flashing      # whatever the strength number: the outline is never half lit
