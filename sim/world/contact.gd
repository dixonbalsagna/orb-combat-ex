class_name WorldContact
## How a launched body leaves and meets the ground (docs/world/ground-contact.md; balance-targets.md section 20): a skid or a
## tumble leaves the ground where the terrain curves away faster than gravity pulls (the ballistic step ends above the ground)
## and keeps its velocity; a landing is classed by its angle to the surface and its speed (skid, bounce, tumble, slam); a journey
## is bounded (8 contacts, 4 s) and pays one impact of wear. All decisions are by speed, angle and surface: no random draw, no
## trigonometry (an angle is a ratio), every x wrapped with SimWrap.
##
## The motion is one pure step (Body, moveAir, groundPhase, stepContact) shared by the runtime (stepFighter, which also does the
## side effects: craters, trenches, damage, events) and by the launch predictor (journey), so a predicted journey is the
## journey that is played. Numbers are data (data/biomes/contact.json); data.enabled switches the whole model (S.contactOn).

const PATH: String = "res://data/biomes/contact.json"
const SCHEMA: String = "biomes.contact/1"
const AIR: int = 0
const SKID: int = 1
const TUMBLE: int = 2
const CONTACT_MAX: int = 8            # contactT saturates here
const TICK_CAP: int = 900            # the journey predictor's step cap (15 s): a safety net, the caps end it first
const SURFACES: Array = ["paving", "rock", "soil", "sand", "rubble"]

static var _d: Dictionary = {}
static var _errors: Array = []
static var _loaded: bool = false
static var _parsed: Dictionary = {}
const SURF_NAMES: Array = ["soil", "sand", "rock", "paving"]
static var _colSurf := PackedByteArray()      # per terrain column: the biome's surface (0 soil, 1 sand, 2 rock) | 4 if the biome is paved
static var K_HALF: float = 0.5
static var K_SKIM_MIN: float = 500.0
static var K_SKIM_TAN: float = 0.6
static var K_SKIM_MAX: float = 6.0
static var K_SKIM_LIFT: float = 0.65
static var K_SKIM_KEEP: float = 0.85
static var K_SINK: float = 200.0
static var BED_ON: bool = false   # water.bed.enabled; sim/core/tools/bed_slide_check.gd turns it on for itself
static var K_BED_DRAG: float = 0.0
static var K_BED_IN: float = 0.0
static var K_BED_OUT: float = 0.0
static var K_BED_PRICE: float = 0.0
static var K_MAXC: int = 8
static var K_MAXC_POWER: int = 3   # contact.json power.maxContacts: the ground contacts a send may make under the power model (a skim keeps K_MAXC)
static var K_MAXT: int = 240
static var K_TUMT: int = 72
static var K_TAILT: int = 18
static var K_ENDBELOW: float = INF     # tumble.endBelow: a time limit ends a body only under this speed (nothing goes down fast without hitting something); 0 in data: off, it ends at any speed
static var K_HOLDT: int = 180          # tumble.holdSeconds past journey.maxSeconds: after that the limits end it at any speed (the bound on a long downhill)
static var K_TUMBRAKE: float = 2.0
static var K_WALL: float = 0.8
static var K_STOP: float = 60.0
static var K_LIFT: float = 1.0
static var K_CLEAR: float = 1.5
static var K_RIMLIFT: float = 1.0       # extra lift of a skid climbing a crater's lip (leave.rimLift)
static var K_SK2TU: float = 600.0
static var K_NOTHING: float = 350.0
static var K_SLAM2: float = 0.883
static var K_SKID2: float = 0.25
static var K_TUMBLEBELOW: float = 900.0
static var K_HOPSPEED: float = 2000.0
static var K_HOPLIFT: float = 0.25
static var K_TKEEP: float = 0.8
static var K_VKEEP: Array = [0.45, 0.35, 0.25]
static var K_PERTIER: Array = [1, 2, 3, 3]
static var K_CAPTURNS: Array = [1.5, 3.0, 3.0, 3.0]
static var K_BODYR: float = 60.0
static var K_WPS: float = 0.0126
static var K_WTOUCH: float = 0.3
static var K_WFEET: float = 1.0          # a knock-back skid pays this share of a launch's wear
static var K_WCAP: float = 1.0           # the most wear a journey pays, as a share of the single-impact budget
static var K_AREA_LATER: float = 0.5     # a later contact pays this share of the area damage of the speed it removes
static var K_REACH: float = 0.0          # area.reach: how far from the landing its blast can harm a house, units (0: no limit)
static var K_AREA_SLAM: float = 1.0      # the first contact pays this share of the impact's area damage when it is a slam ...
static var K_AREA_TOUCH: float = 0.5     # ... and this share when it is anything else (the old slide's touch-down)
static var K_AIRDRAG: float = 0.55      # the horizontal drag base per second after a journey's first contact (0.55 is the launch's own flight)
static var K_GAINCAP: float = 0.0        # a journey never goes faster than this times its first-contact speed, on the ground or after a contact (0 off)
static var K_FUR: Array = [1.0, 0.0, 1.0, 0.0, 1.0, 1.0]
static var buryRefused: bool = true   # tests only: false is the stack before the bury fix (a dig refused by the shaft cap buries nobody); the game never sets it
static var K_EMB_MIN: float = 1.75        # an impact digging a bowl this deep (body heights) embeds the fighter ...
static var K_EMB_SPECIAL: float = 1.5    # ... or this deep when it is a special blow
static var K_EMB_TICKS: int = 60         # ticks he stays driven in (Fighter.embedT)
static var K_EMB_COOL: float = 5.0       # seconds before the same fighter can be embedded again
static var K_WALLHALT: float = 0.0       # a skid meeting a wall under this speed just halts: no stop-impact (counted as halted)
static var K_GMUL: float = 1.0           # gravity after a journey's first contact, times 1000
static var K_RUBBLE_MIN: float = 8.0
static var K_PAVE_DUG: float = -3.0
static var K_BRAKE: Dictionary = {}
static var K_TUMBLEONLY: Dictionary = {}


class Body:
	var x: float = 0.0
	var y: float = 0.0
	var vx: float = 0.0           # raw horizontal velocity (the launch's traversal factor included)
	var vy: float = 0.0
	var launchT: float = 1.0
	var mode: int = 0
	var vN: float = 0.0           # in a skid or a tumble: the normalised horizontal speed
	var dir: float = 1.0
	var bounces: float = 0.0
	var contacts: int = 0
	var t: int = 0                # ticks since the journey's first contact
	var v0: float = 0.0           # the journey's first-contact normalised speed
	var tumbleT: int = -1           # ticks rolled in a tumble, -1 when not tumbling
	var age: float = 0.0          # seconds since the launch (water's sink rule)
	var spin: float = 0.0
	var rot: float = 0.0
	var wet: bool = false
	var wetT: int = 0            # ticks under the surface since the launch took him in (the surfacing rule: WorldFill.surfaceOn)
	var hopped: bool = false
	var tier: float = 1.0
	var capTier: float = 0.0       # the sender's tier at the launch (Fighter.launchTier), for settle's bounce cap; 0: the tier above
	var done: bool = false
	var end: String = ""
	var capped: bool = false
	var slideD: float = 0.0
	var E: float = 0.0            # the landing force of this journey (Fighter.slideE): the trench's depth is by it (trench.json stayDown)
	var vLost: float = 0.0        # speed removed this tick (the wear)
	var dxStep: float = 0.0       # signed x moved this tick in contact
	var lips: int = 0
	var special: bool = false     # the launch is a special blow (a signature, a finisher, a break launch)
	var thrown: bool = false      # a player's throw along the ground with trench.json plow on (WorldBrunt.MARK_THROWN): it plows through a crater's side
	var embedOK: bool = true      # the launched fighter is out of the embed cool-down
	var feet: bool = false        # the launch is a knock-back skid (a slide on the feet): a wall ends it with the bump, never the silent halt
	var z: float = 0.0            # depth (T: the row the ground is read on when depth is on)
	var rics: int = 0             # Simulation's ricochets in this send's row so far (SimRicochet.inRow): a glance's cap
	var sized: bool = false       # the send carries its own trench size (trench.json sized): it slides to a stop, no roll and no bounce
	var swallow: bool = false     # biomes W6: the launch is a MARSH SWALLOW (its first landing is a slam that embeds; the runtime's only)
	var grip: float = 1.0         # the ground's friction on him, as a multiple: LT digging (sim/core/skid.gd); 1 with no dig
	var deep: bool = false        # sliding in water deep enough to slow him (contact.json water.bed; kept as WorldBrunt.MARK_DEEP)
	var stopT: int = 0            # ticks left of a get-up's even stop (sim/core/skid.gd); 0: not getting up


# ===================================================================== data

static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func errors() -> Array:
	if not _loaded:
		_load()
	return _errors


## A match asks this once, right after it claims its world's id (sim.gd), so the surface table is built here, in the load, from the line as the match starts, and never at the first lookup in a tick: there it would
## read the line as it is then, which a predicted branch or a rollback has turned (docs/world/pending/contact-surf-derive).
static func enabled() -> bool:
	var on: bool = bool(data().get("enabled", false))
	if _colSurfKey != WorldBiomes.worldId:
		_buildSurf()
	return on


## water.json's flood keys that only holes which hold water read (the planet change): left out of the hash while nothing reads them.
const HOLE_KEYS: Array = ["wayStep", "wayTol", "riverStep", "groundWater", "seep", "lipBearings", "lipFine", "lipSpacing", "seaStands"]


## A hash of the data file's text, for the replay header's data hash.
static func dataHash() -> String:
	if not _loaded:
		_load()
	var h := SimHash.Hasher.new()
	h.text("biomes.contact")
	var c: Dictionary = _parsed
	if not bool(((c.get("area", {}) as Dictionary).get("reach", {}) as Dictionary).get("enabled", false)):   # off: left out, the hash as it was
		c = c.duplicate(true)
		(c.get("area", {}) as Dictionary).erase("reach")
	if not bool((c.get("leave", {}) as Dictionary).get("crestBack", false)):   # off: left out, the hash as it was
		c = c.duplicate(true)
		(c.get("leave", {}) as Dictionary).erase("crestBack")
	if not bool((c.get("leave", {}) as Dictionary).get("throwBefore", false)):
		(c.get("leave", {}) as Dictionary).erase("throwBefore")
	if not bool((c.get("bounce", {}) as Dictionary).get("faceCap", false)):
		(c.get("bounce", {}) as Dictionary).erase("faceCap")
	if c.has("houseFallNoCrater") and not bool(c.houseFallNoCrater):   # off: left out, so a replay's header is as it was before the key
		c = c.duplicate()
		c.erase("houseFallNoCrater")
	FighterData._canon(h, c)   # the parsed data without the "_" notes, like the other loaders: a changed note keeps old replays
	if WorldFill.on():
		h.text("biomes.water")
		var w: Dictionary = WorldFill.parsed()
		if not WorldFill.floodOn() and not WorldRivers.enabled() and w.has("flood"):   # nothing reads these then: they move no replay's header
			w = w.duplicate(true)
			for k in HOLE_KEYS:
				(w.flood as Dictionary).erase(k)
		FighterData._canon(h, w)   # water v2's switch, on: a replay must know
	if WorldFill.surfaceOn():
		h.text("biomes.surface")
		FighterData._canon(h, WorldFill.data().surface)   # the surfacing rule, on: a replay must know
	if WorldFill.floorOn():
		h.text("biomes.floor")
		var fl: Dictionary = (WorldFill.data().floor as Dictionary).duplicate()
		if not bool(fl.get("builtBed", false)):
			fl.erase("builtBed")   # off, it changes nothing a replay could see
		FighterData._canon(h, fl)   # the floor of a lake or the sea, on: a replay must know (and wade.below, which it reads)
		FighterData._canon(h, WorldFill.data().wade)
	if WorldFire.on():
		h.text("biomes.fire")
		FighterData._canon(h, WorldFire.data())   # the fires in the forests, on: a replay must know
	if skateOn():
		h.text("biomes.skate")
		FighterData._canon(h, _skateParsed)   # the parsed data without the "_" notes, like contact.json: a changed note keeps old replays
	if WorldTrench.on():
		h.text("biomes.trench")
		FighterData._canon(h, WorldTrench.data())   # the trench by force, on: a replay must know
	if WorldCraters.on():
		h.text("biomes.craters")
		var cr: Dictionary = WorldCraters.parsed()
		if cr.has("globe"):   # the held floor's two numbers are added below, on: off they move no replay's header
			cr = cr.duplicate(true)
			(cr.globe as Dictionary).erase("flattenHeld")
		if not bool((cr.get("globe", {}) as Dictionary).get("rimEase", false)):   # off: left out
			cr = cr.duplicate(true)
			(cr.globe as Dictionary).erase("rimEase")
			(cr.globe as Dictionary).erase("flattenSpare")
		FighterData._canon(h, cr)   # a slam's crater by material, on: a replay must know
	if WorldCraters.globeHeapRecords():
		h.text("craters.globe.heapRecords")   # heaps as records: as cutOnly below
	if WorldCraters.globeCutOnly():
		h.text("craters.globe.cutOnly")   # craters that only cut (read whether or not the module is on): a replay made with it can't play without it
	if WorldCraters.globeFlattenHeld():
		h.text("craters.globe.flattenHeld")   # the level floor held to the repose slope: a replay made with it can't play without it
		FighterData._canon(h, {"spare": WorldCraters.globeFlattenSpare()})
	return h.hex()


## Ruling 12 at runtime on or off (data/biomes/skate.json, off).
static func skateOn() -> bool:
	if not _skateLoaded:
		_skateLoaded = true
		var f := FileAccess.open(SKATE_PATH, FileAccess.READ)
		if f != null:
			var text: String = f.get_as_text()
			var j = JSON.parse_string(text)
			if j is Dictionary and j.get("schema", "") == "biomes.skate/1":
				K_SKATE = bool(j.get("enabled", false))
				K_SKATE_MIN = float(j.get("minSkate", 120.0))
				_skateParsed = j
	return K_SKATE


static func _load() -> void:
	_loaded = true
	_errors = []
	_d = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("contact.json: cannot open " + PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	_parsed = j if j is Dictionary else {}
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("contact.json: not a %s object" % SCHEMA)
		return
	for k in ["bands", "leave", "bounce", "tumble", "journey", "wear", "spin", "surfaces", "water", "biomeSurface", "paving"]:
		if not j.has(k):
			_errors.append("contact.json: missing " + k)
	if _errors.is_empty():
		_d = j
		_cache()


static var _slideWas: float = -1.0   # tumble.endBelow as the data had it before setSlideOut turned it on; -1: not turned on by it
static var _bedWas: int = -1   # water.bed.enabled as the data had it before setBed turned it on (0 or 1); -1: not turned on by it


## The sea bed's drag (water.bed.enabled) on or off in this process as in a build whose file says so (net/tools/trial.gd's
## bed_slide): the parsed data, and so the header's hash, and the switch the slide reads. Off gives the file's own value back.
static func setBed(on: bool) -> void:
	if not _loaded:
		_load()
	if not _errors.is_empty() or not _d.water.has("bed"):
		return
	var now: bool = bool(_d.water.bed.get("enabled", false))
	var v: bool = on
	if on:
		if _bedWas < 0:
			_bedWas = int(now)
	else:
		v = _bedWas == 1 if _bedWas >= 0 else now
		_bedWas = -1
	_d.water.bed.enabled = v
	BED_ON = v


## The slide-out switch (tumble.endBelow) on at `under` u/s in this process, as in a build whose file says so, or back to what the data had (the network checks'
## trial setup calls it): the data, which dataHash folds in, and the number the step reads.
static func setSlideOut(on: bool, under: float = 900.0) -> void:
	if not _loaded:
		_load()
	if not _errors.is_empty():
		return
	var now: float = float(_d.tumble.endBelow)
	var v: float = under
	if on:
		if _slideWas < 0.0:
			_slideWas = now
	else:
		v = _slideWas if _slideWas >= 0.0 else now
		_slideWas = -1.0
	_d.tumble.endBelow = v
	K_ENDBELOW = v if v > 0.0 else INF


## The numbers of the data file as typed statics, read each tick (a dictionary lookup per number is too slow in a hot step).
static func _cache() -> void:
	var D: Dictionary = _d
	K_HALF = float(D.spin.halfLife)
	var w: Dictionary = D.water
	K_SKIM_MIN = float(w.skimMinSpeed)
	K_SKIM_TAN = float(w.skimMaxTan)
	K_SKIM_MAX = float(w.skimMax)
	K_SKIM_LIFT = float(w.skimLift)
	K_SKIM_KEEP = float(w.skimKeep)
	K_SINK = float(w.sinkBelow)
	var bed: Dictionary = w.get("bed", {})
	BED_ON = bool(bed.get("enabled", false))
	K_BED_DRAG = float(bed.get("drag", 0.0))
	K_BED_IN = float(bed.get("in", 0.0))
	K_BED_OUT = float(bed.get("out", 0.0))
	K_BED_PRICE = float(bed.get("price", 0.0))
	K_MAXC = int(D.journey.maxContacts)
	K_MAXC_POWER = int(D.get("power", {}).get("maxContacts", 3))
	K_MAXT = _ticks(float(D.journey.maxSeconds))
	K_TUMT = _ticks(float(D.tumble.maxSeconds))
	K_TAILT = _ticks(float(D.tumble.cappedTail))
	K_ENDBELOW = float(D.tumble.endBelow) if float(D.tumble.endBelow) > 0.0 else INF
	K_HOLDT = _ticks(float(D.tumble.holdSeconds))
	K_TUMBRAKE = float(D.tumble.brakeMul)
	K_WALL = float(D.leave.wall)
	K_STOP = float(D.leave.stop)
	K_LIFT = float(D.leave.lipLift)
	K_CLEAR = float(D.leave.clear)
	K_CREST = bool(D.leave.get("crestBack", false))
	K_THROWBEFORE = bool(D.leave.get("throwBefore", false))
	K_RIMLIFT = float(D.leave.get("rimLift", 1.0))
	K_SK2TU = float(D.bands.skidToTumble)
	K_NOTHING = float(D.bands.nothingBelow)
	K_SLAM2 = float(D.bands.slamSin2)
	K_SKID2 = float(D.bands.skidSin2)
	K_TUMBLEBELOW = float(D.bands.tumbleBelow)
	K_HOPSPEED = float(D.bounce.hopSpeed)
	K_HOPLIFT = float(D.bounce.hopLift)
	K_FACECAP = bool(D.bounce.get("faceCap", false))
	K_TKEEP = float(D.bounce.tangentKeep)
	K_VKEEP = D.bounce.vertKeep
	K_PERTIER = D.bounce.perTier
	var st: Dictionary = D.get("settle", {})
	if bool(st.get("enabled", false)):   # (Orb, first play) a body on the ground digs or stops: no rattling off it
		K_PERTIER = st.perTier
		K_MAXC = int(st.maxContacts)
	K_CAPTURNS = D.spin.capTurns
	K_BODYR = float(D.spin.bodyR)
	K_WPS = float(D.wear.perSpeed)
	K_WTOUCH = float(D.wear.touch)
	K_WCAP = float(D.wear.get("cap", 1.0))
	K_WFEET = float(D.wear.get("feetShare", 1.0))
	K_AREA_LATER = float(D.get("area", {}).get("laterShare", 0.5))
	K_AREA_SLAM = float(D.get("area", {}).get("slam", 1.0))
	K_AREA_TOUCH = float(D.get("area", {}).get("touch", 0.5))
	var reach: Dictionary = D.get("area", {}).get("reach", {})
	K_REACH = float(reach.get("bh", 0.0)) * 75.0 if bool(reach.get("enabled", false)) else 0.0
	K_GMUL = float(D.bounce.get("gravityMul", 1.0))
	var em: Dictionary = D.get("embed", {})
	K_EMB_MIN = float(em.get("minDepthBh", 1.75))
	K_EMB_SPECIAL = float(em.get("specialMinDepthBh", 1.5))
	K_EMB_TICKS = int(em.get("ticks", 60))
	K_EMB_COOL = float(em.get("cooldown", 5.0))
	K_WALLHALT = float(D.leave.get("wallHaltBelow", 0.0))
	var fu: Dictionary = D.get("furrow", {})
	K_FUR = [float(fu.get("depthMul", 1.0)), float(fu.get("tumble", 0.0)), float(fu.get("dMaxMul", 1.0)), float(fu.get("tierMul", 0.0)), float(fu.get("bermMul", 1.0)), float(fu.get("pathMul", 1.0))]
	K_GAINCAP = float(D.get("slope", {}).get("speedCap", 0.0))
	K_AIRDRAG = float(D.bounce.get("airDrag", 0.55))
	K_RUBBLE_MIN = float(D.get("rubbleMin", 8.0))
	K_PAVE_DUG = float(D.paving.dugBelow)
	K_BRAKE = {}
	K_TUMBLEONLY = {}
	for k in D.surfaces:
		K_BRAKE[k] = float(D.surfaces[k].brake)
		K_TUMBLEONLY[k] = bool(D.surfaces[k].tumble)
	_buildSurf()   # the biome's surface per terrain column, for the world built now (and again for each world a match builds: surfaceAt)


static var _colSurfKey: int = -1
static var _gGrip := PackedFloat64Array()    # a gen 2 world's ground profile per column (world/ground.gd): the brake, the bounce's keep, the tumble band and the trench, each a multiplier; empty on any other world
static var _gAbs := PackedFloat64Array()
static var _gRough := PackedFloat64Array()
const SKATE_PATH: String = "res://data/biomes/skate.json"
const CTRL_NONE: int = 1000000                # ctrlT when a journey has no reference stop to hand over at (it tumbles)
static var K_SKATE: bool = false              # ruling 12 at runtime (data/biomes/skate.json): control returns at the reference stop and the body skates on
static var K_SKATE_MIN: float = 120.0         # ... only if it still has this much speed (a few ticks' difference between the two runs is not a skate)
static var _skateLoaded: bool = false
static var _skateParsed: Dictionary = {}
static var _refOn: bool = false               # journeyControl's reference run: the surface's own braking, grip and rough 1
static var _colLook := PackedByteArray()      # a gen 2 world's look class per column (WorldGround.LOOKS; 255: the surface is the look); empty on any other world
static var _gFur := PackedFloat64Array()


## The biome's surface per terrain column, for the world the current match built (WorldBiomes.worldId): the hand-made world's biome layout is fixed, a planet's is its slice's, and the
## columns are the arena's.
static func _buildSurf() -> void:
	var D: Dictionary = _d
	_colSurfKey = WorldBiomes.worldId
	_colSurf.resize(SimConst.NC)
	# A planet's columns, before any swing, name their biomes in planetCols (biomeAt reads the same, through the field on a gen 3 world), and a match has a dozen biomes: one lookup per name, not per column
	# (a rematch's first surface lookup built this with a biomeAt call a column: 56 to 92 ms, docs/perf/hitch-table-2026-10-31.md).
	var pc: PackedByteArray = WorldBiomes.planetCols
	var cols_known: bool = pc.size() == SimConst.NC and not SimField.swung()
	var memo: Dictionary = {}
	var by_index := PackedInt32Array()
	by_index.resize(256)
	by_index.fill(-1)
	for i in range(SimConst.NC):
		var idx: int = pc[i] if cols_known else -1
		var code: int = by_index[idx] if idx >= 0 else -1
		if code < 0:
			var biome: String = WorldPlanetWorld.BIOME_NAME[idx] if idx >= 0 else WorldBiomes.biomeAt(float(i) * SimConst.COL)
			code = memo.get(biome, -1)
			if code < 0:
				code = maxi(SURF_NAMES.find(String(D.biomeSurface.get(biome, "soil"))), 0) & 3
				if D.paving.biomes.has(biome):
					code |= 4
				memo[biome] = code
			if idx >= 0:
				by_index[idx] = code
		_colSurf[i] = code
	_gGrip = PackedFloat64Array()
	_gAbs = PackedFloat64Array()
	_gRough = PackedFloat64Array()
	_gFur = PackedFloat64Array()
	_colLook = PackedByteArray()
	var fc: PackedByteArray = WorldBiomes.fineCols
	if fc.size() == SimConst.NC and WorldBiomes.planetCols.size() == SimConst.NC:   # a gen 2 world: the fine biome's profile (a town's or a city's ground keeps the rule above)
		var gc: Dictionary = WorldGround.columns(fc, WorldBiomes.planetCols)
		_gGrip = gc.grip
		_gAbs = gc.absorb
		_gRough = gc.rough
		_gFur = gc.furrow
		_colLook = gc.look
		var sf: PackedByteArray = gc.surf
		for i in range(SimConst.NC):
			if sf[i] != 255:
				_colSurf[i] = sf[i]


## Seconds in data to whole ticks (the caps are integer tick counts: 240 for 4 s, 72 for 1.2 s).
static func _ticks(seconds: float) -> int:
	return int(round(seconds * 60.0))


static func _g(a: String, b: String) -> float:
	return float(data()[a][b])


# ===================================================================== the surface

## The rubble the store's heap records put on the line at strip x (heaps as records; 0 with the switch off, when S.rubble holds the heaps).
static func _recordRubble(S: SimState, x: float) -> float:
	if not WorldCraters.globeHeapRecords() or S.frame == null:
		return 0.0
	SimField.pointAt(S, x)
	return WorldStore.rubbleAt(S, SimField.ox, SimField.oy, SimField.oz)


## The surface class of the ground at x, by priority: rubble heap, paving (inside a paved biome and not dug), the biome's own.
static func surfaceAt(S: SimState, x: float) -> String:
	if _colSurfKey != WorldBiomes.worldId or _colSurf.size() != SimConst.NC:
		_buildSurf()
	var col: int = int(floor(SimWrap.wrap(x) / SimConst.COL)) % SimConst.NC
	if S.rubble[col] >= K_RUBBLE_MIN or _recordRubble(S, x) >= K_RUBBLE_MIN:
		return "rubble"
	if S.aftermath.size() > 0:   # a beam's strip (glaze, ember, crust) is rock (after.gd)
		var al: String = WorldAfter.surfaceAt(S, x)
		if al != "":
			return al
	var c: int = _surfCode(S, col)
	if (c & 4) != 0 and S.deform[col] > K_PAVE_DUG:
		return "paving"
	return SURF_NAMES[c & 3]


## Ruling 12's hand-over (one tick of a skid or tumble, after the step): when a skid begins its reference run is made once and ctrlT is the journey tick control returns at; at that tick the journey ends here if
## the body still has speed to skate. A tumble has no reference stop to hand over at.
static func _skateCheck(S: SimState, f, b: Body) -> void:
	if b.done or b.stopT > 0 or b.grip != 1.0:   # (a dig or a get-up is the fighter's own way out: the hand-over waits)
		return
	if int(f.ctrlT) == -1:
		if b.mode == SKID and b.vN > 0.0:
			f.ctrlT = int(f.jT) + _refRun(S, b)
		elif b.mode == TUMBLE:
			f.ctrlT = CTRL_NONE
		return
	if int(f.ctrlT) < CTRL_NONE and b.mode != AIR and b.vN > K_SKATE_MIN and int(f.jT) >= int(f.ctrlT):
		b.done = true
		b.end = "control"


## The reference run of a skid: a copy of the body stepped on reference ground to its end, the ticks it takes. It reads the state and writes nothing to it (the steps' events go to a throwaway list; no
## terrain, crater, fx or random draw): skate_check proves the state hash is the same with it and without.
static func _refRun(S: SimState, b: Body) -> int:
	var ref: Body = _cloneBody(b)
	_refOn = true
	var rt: int = 0
	while not ref.done and rt < TICK_CAP:
		stepBody(S, ref, SimConst.DT, [])
		rt += 1
	_refOn = false
	return rt


## The skate after control is back (called each tick from SimFighter.step while skateV is above 0): the body slides on with the real braking, as the skid did, and stops at a wall or at the stop speed.
static func stepSkate(S: SimState, f, dt: float) -> void:
	var vN: float = f.skateV
	var dir: float = f.skateDir
	var tv: float = f.skateTv
	var g0: float = WorldTerrain.groundY(S, f.x, f.z)
	var sl: float = (WorldTerrain.groundY(S, f.x + dir * SimConst.COL, f.z) - g0) / SimConst.COL
	var a: float = WorldSlide.MU * _brake(S, f.x) + WorldSlide.KV * vN + WorldSlide.GRAV * sl
	var vN2: float = maxf(0.0, vN - a * dt)
	var dx: float = dir * (vN + vN2) * 0.5 * tv * dt
	var x2: float = SimWrap.wrap(f.x + dx)
	var y2: float = WorldTerrain.groundY(S, x2, f.z)
	var rise: float = (y2 - g0) / maxf(absf(dx), 1.0e-6)
	if (rise > K_WALL and vN2 > K_STOP) or vN2 <= K_STOP:
		f.skateV = 0.0
		return
	f.x = x2
	f.y = y2
	f.skateV = vN2


## The look class of the ground at x, for the director, Animation and VFX: on a gen 2 world the fine biome's look (ice, snow, frost, mud, turf, litter, ash, crust, shingle or a built class); a heap of rubble, paving, and any
## other world read as the surface (surfaceAt).
static func lookAt(S: SimState, x: float) -> String:
	var surf: String = surfaceAt(S, x)
	if not _hasFine(S) or surf == "rubble" or surf == "paving":
		return surf
	if S.aftermath.size() > 0:   # a beam's strip (glaze, burnt grass, ember, crust) reads as its own
		var al: String = WorldAfter.lookAt(S, x)
		if al != "":
			return al
	var code: int = _lookCode(S, _colOf(x))
	return surf if code == 255 else String(WorldGround.LOOKS[code])


static func _brake(S: SimState, x: float) -> float:
	var surf: String = surfaceAt(S, x)
	var k: float = float(K_BRAKE[surf])
	if _refOn:
		return k
	if _hasFine(S) and surf != "rubble" and surf != "paving":
		var ci: int = _colOf(x)
		k *= _gv(S, 1, x) * _gv(S, 3, x)
		if S.aftermath.size() > 0 and S.aftermath[ci] == WorldAfter.GLAZE:
			k = float(K_BRAKE[surf]) * WorldAfter.glazeGrip()   # a glazed strip brakes as ice does
		# gen 2: mud grips, ice slides; stones and roots brake (rough is at least 1: a skid is shortened, never lengthened, and never a tumble: Game Design, rulings 2026-10-23b item 11)
	return k


static func _colOf(x: float) -> int:
	return int(floor(SimWrap.wrap(x) / SimConst.COL)) % SimConst.NC


## A field world (gen 3 on a whole ring) takes its ground's biome through the frame, a read at a time: the line turns, so a table made once for the match goes stale at the first swing, and a table that is one for the
## process is made from whichever state's line is current. `_fcol` is one column's numbers, memoised on SimField's serial (the frame, the swing and the store the memo is bound to): a pure function of the state's
## line and the column. Every other world has the table `_buildSurf` makes at match build, from its own columns, and no line to turn.
static var _fm: Dictionary = {}
static var _fserial: int = -1
static var _scodes: Dictionary = {}


## [surface code (as _colSurf: 0 soil, 1 sand, 2 rock, | 4 paved), grip, absorb, rough, furrow, look code (255: the surface is the look)] of terrain column `col` on a field world.
static func _fcol(S: SimState, col: int) -> Array:
	var sr: int = SimField.serialOf(S)
	if sr != _fserial:
		_fm.clear()
		_fserial = sr
	var hit = _fm.get(col)
	if hit != null:
		return hit
	var x: float = float(col) * SimConst.COL
	var stored: int = SimField.biomeAt(S, x)
	var town: int = _townAt(S, col)   # a place's ground (the field has none): village or city, from the platform records
	if town > 0:
		stored = town
	var biome: String = WorldPlanetWorld.BIOME_NAME[stored]
	var code: int = int(_scodes.get(biome, -1))
	if code < 0:
		code = maxi(SURF_NAMES.find(String(_d.biomeSurface.get(biome, "soil"))), 0) & 3
		if _d.paving.biomes.has(biome):
			code |= 4
		_scodes[biome] = code
	var out: Array = [code, 1.0, 1.0, 1.0, 1.0, 255]
	if S.planetGen >= 2:   # the fine biome's ground (world/ground.gd); a town's or a city's ground keeps the rule above
		var o: Array = WorldGround.one(SimField.fineAt(S, x), stored)
		out[1] = o[0]
		out[2] = o[1]
		out[3] = o[2]
		out[4] = o[3]
		out[5] = o[5]
		if int(o[4]) != 255:
			out[0] = int(o[4])
	_fm[col] = out
	return out


## Is x on built ground, a village's or a city's: the name, or "" for open ground. The one question for anyone after a street or a town underfoot: on a field world the line's biome (WorldBiomes.biomeAt) never says village or city,
## the places' platforms do, and the paving is read from the same (surfaceAt gives "paving" here until the ground is dug). Reads only.
static func townAt(S: SimState, x: float) -> String:
	if S.frame != null:
		var town: int = _townAt(S, _colOf(x))
		return "" if town == 0 else String(WorldPlanetWorld.BIOME_NAME[town])
	var b: String = WorldBiomes.biomeAt(x)
	return b if b == "village" or b == "city" else ""


## The stored biome of a place's ground at a column of a field world: 8 (city) or 7 (village) where the column's planet point is inside a place's platform (its disc, dry ground), 0 elsewhere. What
## WorldPlanetWorld.settleBiomes stamps over a first ring's chords, as a pure function of the point and the records, so it follows the line and covers every place (docs/world/pending/contact-paving).
static func _townAt(S: SimState, col: int) -> int:
	if S.fieldRecs.is_empty():
		return 0
	if WorldTerrain.baseAt(S, col) < WorldTerrain.TRIM_G:
		return 0
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	SimField.pointAt(S, float(col) * SimConst.COL)
	var qx: float = SimField.ox
	var qy: float = SimField.oy
	var qz: float = SimField.oz
	for rec in WorldWaterRec.near(S, qx, qy, qz):
		if rec.k != "platform":
			continue
		var dx: float = (qx - rec.px) * R
		var dy: float = (qy - rec.py) * R
		var dz: float = (qz - rec.pz) * R
		if sqrt(dx * dx + dy * dy + dz * dz) <= rec.r:
			return 8 if int(WorldPlanet.make(int(S.planetRing.seed)).kind[int(rec.id)]) == WorldPlanet.KIND_CITY else 7
	return 0


static func _surfCode(S: SimState, col: int) -> int:
	if S.frame != null:
		return int(_fcol(S, col)[0])
	return _colSurf[col]


static func _lookCode(S: SimState, col: int) -> int:
	if S.frame != null:
		return int(_fcol(S, col)[5])
	return _colLook[col]


## Does the match have fine ground (a gen 2 planet's columns, or a gen 3 planet's)?
static func _hasFine(S: SimState) -> bool:
	if S.frame != null:
		return S.planetGen >= 2
	return _colLook.size() > 0


## A gen 2 or 3 ground profile's multiplier at x: kind 1 grip, 2 absorb, 3 rough, 4 furrow (1 on every other world).
static func _gv(S: SimState, kind: int, x: float) -> float:
	var col: int = _colOf(x)
	if S.frame != null:
		return float(_fcol(S, col)[kind]) if S.planetGen >= 2 else 1.0
	var a: PackedFloat64Array = _gGrip if kind == 1 else (_gAbs if kind == 2 else (_gRough if kind == 3 else _gFur))
	return a[col] if a.size() > 0 else 1.0


static func _gslope(S: SimState, x: float, z: float = 0.0) -> float:
	var e: float = SimConst.COL
	return (WorldTerrain.groundY(S, x + e, z) - WorldTerrain.groundY(S, x - e, z)) / (2.0 * e)


# ===================================================================== the pure step

## The one place rot and spin change in a journey (never assigned, only integrated or eased): in the air and in a tumble the body
## rolls (rot grows by spin, spin halves every spin.halfLife seconds); in a skid it eases upright.
static func spinStep(b: Body, dt: float) -> void:
	if b.mode == SKID:
		b.rot *= SimDetMath.pow(0.001, dt)
		b.spin = 0.0
	else:
		b.rot += b.spin * dt
		b.spin *= SimDetMath.pow(0.5, dt / K_HALF)


## SimFighter.spin hands over here when contact is on (the fighter's rolling outside a journey: in the air, free, stopped). rot is
## only integrated or eased, never assigned.
static func spinFighter(f, dt: float, how: int) -> void:
	if how == 0:       # SimFighter.SPIN_AIR
		f.rot += f.spin * dt
		f.spin *= SimDetMath.pow(0.5, dt / K_HALF)
	elif how == 1:     # SPIN_FREE: ease upright
		f.rot = _wrapRot(f.rot) * SimDetMath.pow(0.001, dt)
	else:              # SPIN_STOP: a stop eases it out quickly
		f.rot = _wrapRot(f.rot) * SimDetMath.pow(0.000001, dt)
		f.spin = 0.0


## rot taken to the nearest whole turn of zero (not a jump, the same pose): the ease upright then goes the short way instead of
## unwinding every turn the body had made.
static func _wrapRot(r: float) -> float:
	return r - SimMathx.TAU * floorf(r / SimMathx.TAU + 0.5)


## The airborne part of a tick: gravity, drag, the move, the water (entry, skim, sink). Appends events {"k": ...}.
static func moveAir(S: SimState, b: Body, dt: float, ev: Array) -> void:
	if b.deep and not _underWater(S, b):
		b.deep = false   # out of the water: the next slide is slowed only from the full depth again
	b.age += dt
	if b.contacts > 0:
		b.t += 1
	var grav: float = 1000.0 * dt * (K_GMUL if b.contacts > 0 else 1.0)
	b.vy -= grav
	b.vx *= SimDetMath.pow(K_AIRDRAG if b.contacts > 0 else 0.55, dt)
	if K_GAINCAP > 0.0 and b.contacts > 0:   # the energy of the blow is the most a fall or a slope can turn it into (a cliff must not make a 1,500 of a 356)
		var spc: float = SimDetMath.hypot(b.vx / b.launchT, b.vy)
		var capv: float = K_GAINCAP * b.v0
		if spc > capv and spc > 0.0:
			b.vx *= capv / spc
			b.vy *= capv / spc
	var x0: float = b.x   # where this tick's move began
	var y0: float = b.y
	b.x = SimWrap.wrap(b.x + b.vx * dt)
	b.y += b.vy * dt
	spinStep(b, dt)
	var wsurf: float = WorldWater.surfaceAt(S, b.x)
	var inW: bool = b.y < wsurf
	if inW and not b.wet and y0 < WorldWater.surfaceAt(S, x0) and WorldWater.surfaceAt(S, x0) - WorldTerrain.groundY(S, x0) >= WorldFill.K_WADE:   # (in water he could wade, a launch splashes and skims; by the depth, as wading() reads only the dug water)
		b.wet = true   # already under before this move (it slid in along the bed, which marks nothing): no splash at the surface for it, and no skim from below
	if inW and not b.wet:
		b.wet = true
		ev.append({"k": "enter", "x": b.x, "y": wsurf})
		var wsp: float = SimDetMath.hypot(b.vx, b.vy)
		if b.vy < 0.0 and wsp > K_SKIM_MIN and -b.vy < absf(b.vx) * K_SKIM_TAN and b.bounces < K_SKIM_MAX and b.contacts < K_MAXC and b.t < K_MAXT:
			b.bounces += 1.0
			b.contacts += 1
			if b.contacts == 1:
				b.v0 = wsp / b.launchT
			b.y = wsurf
			b.vy = -b.vy * K_SKIM_LIFT
			b.vx *= K_SKIM_KEEP
			b.wet = false
			inW = false
			ev.append({"k": "skim", "x": b.x, "y": wsurf, "speed": wsp, "n": int(b.bounces)})
	if not inW and b.wet and b.y > wsurf:
		b.wet = false
	if inW and not WorldFill.wading(S, b.x):   # shallow water is waded: no drag, no sink (water v2; he still skimmed above)
		b.vy += grav   # water holds him up: it cancels the gravity of this tick, whatever it is
		b.vx *= SimDetMath.pow(0.05, dt)
		b.vy *= SimDetMath.pow(0.1, dt)
		if WorldFill.surfaceOn():   # Game Design 2026-10-23b item 7: he surfaces set within the data's ticks, with no down state, and counts as landed there
			b.wetT += 1
			var left: int = WorldFill.surfaceTicks() - b.wetT
			var rise: float = wsurf   # where he comes up to: the surface, or with the floor on, the floor of his column (never above him: it only moves him up, once the surfacing ends)
			if WorldFill.floorOn():
				rise = maxf(b.y, minf(wsurf, WorldWater.floorAt(S, b.x, b.z)))
			if left <= 0:
				b.y = rise
				b.vx = 0.0
				b.vy = 0.0
				b.wetT = 0
				b.done = true
				b.end = "water"
				ev.append({"k": "sink", "x": b.x, "y": b.y})
			else:
				b.vy = maxf(b.vy, (rise - b.y) / (float(left) * dt))   # rise so as to arrive on the last tick
		elif SimDetMath.hypot(b.vx, b.vy) < K_SINK and b.age > 0.3:
			b.done = true
			b.end = "water"
			ev.append({"k": "sink", "x": b.x, "y": b.y})
	else:
		b.wetT = 0


## moveAir's steps, the same to the bit, with nothing read, for a planner that knows no ground and no water stands over `clear` on the next `far` units of his way (DirLaunch._propFlight): runs until the step that would
## end at or under it, past `far`, or over the flight ceiling, and leaves that one to moveAir and groundPhase. Not in water. Returns the steps taken, `most` at the most.
static func glide(b: Body, dt: float, clear: float, far: float, most: int) -> int:
	var later: bool = b.contacts > 0
	var grav: float = 1000.0 * dt * (K_GMUL if later else 1.0)
	var keep: float = SimDetMath.pow(K_AIRDRAG if later else 0.55, dt)
	var turn: float = SimDetMath.pow(0.5, dt / K_HALF)
	var capv: float = K_GAINCAP * b.v0 if K_GAINCAP > 0.0 and later else INF
	var x: float = b.x
	var y: float = b.y
	var vx: float = b.vx
	var vy: float = b.vy
	var gone: float = 0.0
	var n: int = 0
	while n < most:
		var vy1: float = vy - grav
		var vx1: float = vx * keep
		if later:
			var spc: float = SimDetMath.hypot(vx1 / b.launchT, vy1)
			if spc > capv and spc > 0.0:
				vx1 *= capv / spc
				vy1 *= capv / spc
		var y1: float = y + vy1 * dt
		gone += absf(vx1 * dt)
		if y1 <= clear or gone > far or y1 > SimConst.CEILING:
			break
		vx = vx1
		vy = vy1
		x = SimWrap.wrap(x + vx * dt)
		y = y1
		b.age += dt
		b.rot += b.spin * dt
		b.spin *= turn
		n += 1
	if n > 0:
		b.x = x
		b.y = y
		b.vx = vx
		b.vy = vy
		b.wetT = 0
		if later:
			b.t += n
	return n


## The ground and the ceiling, after the move (and after the building collision, in the runtime).
static func groundPhase(S: SimState, b: Body, ev: Array) -> void:
	if b.done:
		return
	var g: float = WorldTerrain.groundY(S, b.x, b.z)
	if b.y <= g:
		_land(S, b, g, ev)
		if K_FACECAP and b.thrown and b.vy > 0.0:   # a heavy body rides up a face, it does not spring off it
			var face: float = _gslope(S, b.x, b.z) * signf(b.vx)
			if face > 0.0:
				b.vy = minf(b.vy, face * absf(b.vx))
	if b.y > SimConst.CEILING:
		b.y = SimConst.CEILING
		b.vy = SimMathx.jmin(b.vy, 0.0)


## The contacts after which a send tumbles to a stop on the ground: the journey's, or under the power model (S.powerOn) at most contact.json power.maxContacts, so a body does not rattle off bumps in the ground (Orb, first play): a hard landing digs,
## a shallow one skids and furrows, and what is left of the energy is spent in the slide. Water's skims keep the journey's.
static func _maxC(S: SimState) -> int:
	return mini(K_MAXC, K_MAXC_POWER) if S.powerOn else K_MAXC


static var _pwBounces: int = -1


## The most terrain bounces a send may take under the power model (data/fight/power.json contact.maxTerrainBounces, 1: Game Design, docs/design/power-scale.md; Orb: "I would have rather seen my fighter leave a crater or a trench").
## Read once; only a match with S.powerOn uses it.
static func _powerBounces() -> int:
	if _pwBounces < 0:
		_pwBounces = 1
		var f := FileAccess.open("res://data/fight/power.json", FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary and j.get("contact") is Dictionary and (j.contact.get("maxTerrainBounces") is float or j.contact.get("maxTerrainBounces") is int):
				_pwBounces = maxi(0, int(j.contact.maxTerrainBounces))
	return _pwBounces


static func _bounceCap(S: SimState, b: Body) -> int:
	var tierCap: int = int(K_PERTIER[clampi(int(b.capTier if b.capTier > 0.0 else b.tier), 1, 4) - 1])   # the launch's tier (Game Design, rulings-2026-12-06)   # contact.json settle.perTier when settle is on (0, 0, 1, 1), else bounce.perTier
	if S.powerOn:   # the power model's one bounce a send and settle's cap by tier stack: the lower of the two, then he digs in or skids (Game Design, wave1-balance-read section 7 item 7)
		return mini(_powerBounces(), tierCap)
	return tierCap


static func _spinFor(b: Body, vt: float) -> float:
	var cap: float = float(K_CAPTURNS[clampi(int(b.tier), 1, 4) - 1]) * 6.2831853
	var s: float = minf(absf(vt) / K_BODYR, cap)
	return (1.0 if vt >= 0.0 else -1.0) * s


## The landing: classify by the angle to the surface and the speed (section 20) and change the body.
static func _land(S: SimState, b: Body, g: float, ev: Array) -> void:
	var tv: float = b.launchT
	var vxn: float = b.vx / tv
	var vyn: float = b.vy
	var sp: float = SimDetMath.hypot(vxn, vyn)
	var s: float = _gslope(S, b.x, b.z)
	var holed: bool = false
	if b.thrown and plowOn():
		if b.contacts == 0:   # the landing force, set below as ever, is needed here for the trench's depth
			b.E = WorldCrater.impactEnergy(sp, b.tier, S)
		holed = _holeKind(S, b, sp, b.x, b.x) == 1
		if holed:   # trench.json plow: the hole's side is not steep ground to it
			var e_: float = 4.0 * SimConst.COL
			s = (aroundY(S, SimWrap.wrap(b.x + e_), b.z) - aroundY(S, SimWrap.wrap(b.x - e_), b.z)) / (2.0 * e_)
	var q: float = sqrt(1.0 + s * s)
	var vn: float = (vyn - s * vxn) / q
	var vt: float = (vxn + s * vyn) / q
	var sin2: float = vn * vn / maxf(sp * sp, 1.0e-9)
	var surface: String = surfaceAt(S, b.x)
	var sea: bool = WorldTerrain.seaAt(S, b.x)
	var y0: float = b.y
	b.y = g
	b.contacts += 1
	var first: bool = b.contacts == 1
	if first:
		b.v0 = sp
		b.t = 0
		b.E = WorldCrater.impactEnergy(sp, b.tier, S)   # as _contact keeps it (Fighter.slideE)
	var info := {"x": b.x, "y": g, "speed": sp, "vn": vn, "vt": vt, "sin2": sin2, "slope": s, "surface": surface, "first": first, "tier": b.tier}
	if sp <= K_NOTHING and not (b.sized and sp > K_STOP):
		info["k"] = "stop"
		ev.append(info)
		b.done = true
		b.end = "stop"
		return
	var wasHopped: bool = b.hopped
	var vertL: float = absf(b.vy) / maxf(SimDetMath.hypot(b.vx, b.vy), 0.000001)   # the vertical share of the landing, before a hop changes the velocity
	info["vert"] = vertL
	# a steep landing is a slam at the first contact, and the landing after a hard slam's hop; a later steep landing after a bounce or a
	# lip launch is a bounce or a skid by the usual rules (a journey makes one mark)
	var slam: bool = sea or (sin2 >= K_SLAM2 and (first or wasHopped)) or (b.swallow and first)   # biomes W6: the marsh swallows the slam whatever its angle
	var forceTumble: bool = b.contacts >= _maxC(S) or b.t >= K_MAXT
	if S.ricOn and not sea and not forceTumble and SimRicochet.steepGround(s):   # Simulation's ricochet (sim/core/ricochet.gd): fast and shallow on steep ground, a glance
		var gl: PackedFloat64Array = SimRicochet.rule(vn, vt, b.rics)
		if int(gl[0]) == SimRicochet.GLANCE:
			var vxg: float = (gl[2] - s * gl[1]) / q
			var vyg: float = (s * gl[2] + gl[1]) / q
			b.vx = vxg * tv
			b.vy = vyg
			b.rics += 1
			b.spin = _spinFor(b, vt)
			info["k"] = "bounce"   # paid and told as a bounce that keeps SimRicochet.keep
			info["glance"] = true
			info["n"] = int(b.bounces)
			info["keep"] = SimRicochet.keep
			ev.append(info)
			ev.append({"k": "left_ground", "cause": "glance", "x": b.x, "y": g, "vx": b.vx, "vy": b.vy, "speed": SimDetMath.hypot(vxg, vyg), "slope": s})
			return
	if slam:
		var hop: bool = (not sea) and sp >= K_HOPSPEED and not b.hopped and not b.swallow
		if hop and first and b.embedOK:   # a blow that will embed him digs in and stays there: no hop
			var Ee: float = WorldCrater.impactEnergy(sp, b.tier, S) * (WorldCrater.SPECIAL_E_MULT if b.special else 1.0)
			var dEst: float = WorldCrater.radiusOf(Ee, b.special) * WorldCrater.DEPTH_RATIO * (WorldCrater.GRAZE_MIN + (1.0 - WorldCrater.GRAZE_MIN) * vertL) / 75.0
			if dEst >= K_EMB_MIN or (b.special and dEst >= K_EMB_SPECIAL):
				hop = false
		info["k"] = "slam"
		info["hop"] = hop
		info["dig"] = not wasHopped
		ev.append(info)
		if hop:
			b.hopped = true
			b.vy = absf(b.vy) * K_HOPLIFT
			ev.append({"k": "left_ground", "cause": "bounce", "x": b.x, "y": g, "vx": b.vx, "vy": b.vy, "speed": sp, "slope": s})
		else:
			b.done = true
			b.end = "slam"
		return
	var tailNow: bool = forceTumble and (absf(vt) / q < K_ENDBELOW or b.t >= K_MAXT + K_HOLDT)   # past the caps a fast body slides on (no bounce); its tail starts once it is slow (stepContact)
	var tumbleOnly: bool = (bool(K_TUMBLEONLY[surface]) or sp < K_TUMBLEBELOW or tailNow) and not b.sized
	var dir: float = 1.0 if vt >= 0.0 else -1.0
	if absf(vt) < 1.0e-6:
		dir = 1.0 if b.vx >= 0.0 else -1.0
	if not tumbleOnly:
		var cap: int = _bounceCap(S, b)
		if sin2 >= K_SKID2 and int(b.bounces) < cap and not forceTumble and not b.sized:
			# a bounce: the normal part is reflected with the bounce's keep, the tangent part keeps its share
			var e: float = float(K_VKEEP[mini(int(b.bounces), K_VKEEP.size() - 1)]) * _gv(S, 2, b.x)
			var vn2: float = -e * vn
			var vt2: float = K_TKEEP * vt
			var vxn2: float = (vt2 - s * vn2) / q
			var vyn2: float = (s * vt2 + vn2) / q
			b.vx = vxn2 * tv
			b.vy = vyn2
			b.bounces += 1.0
			b.spin = _spinFor(b, vt)
			info["k"] = "bounce"
			info["n"] = int(b.bounces)
			info["keep"] = SimDetMath.hypot(vxn2, vyn2) / maxf(sp, 1.0e-9)
			ev.append(info)
			ev.append({"k": "left_ground", "cause": "bounce", "x": b.x, "y": g, "vx": b.vx, "vy": b.vy, "speed": SimDetMath.hypot(vxn2, vyn2), "slope": s})
			return
		# shallow, or no bounce left at skid speed: a skid
		b.mode = SKID
	else:
		b.mode = TUMBLE
		b.tumbleT = 0
		if tailNow:
			b.tumbleT = maxi(0, K_TUMT - K_TAILT)
			b.capped = true
	b.dir = dir
	b.vN = absf(vt) / q
	b.vx = dir * b.vN * tv
	b.vy = 0.0
	b.spin = 0.0 if b.mode == SKID else _spinFor(b, vt)
	info["k"] = "skid" if b.mode == SKID else "tumble"
	ev.append(info)
	if holed and b.mode == SKID:   # ... and it does not snap up onto the side: it keeps by the trench's floor
		var floor_: float = aroundY(S, b.x, b.z) - _trenchDeep(S, b, sp, b.x)
		b.y = clampf(y0, minf(g, floor_), maxf(g, floor_))


## trench.json stayDown: a skid whose hop would never carry it higher above the ground than its trench is deep there keeps to the ground, and the trench runs
## through (Game Design, rulings-2026-12-22.md section 8). The hop is walked as moveAir would fly it, reading only the ground, for up to STAY_TICKS.
const STAY_TICKS: int = 90


static var stayGap: float = 0.0    # for checks only, not state: what the last _staysDown saw when it let a body go
static var stayDeep: float = 0.0
static var stayWhy: String = ""
static var stayMode: int = 0


static func _staysDown(S: SimState, b: Body, dt: float, vN2: float, vyT: float) -> bool:
	if b.mode != SKID or b.E <= 0.0 or not WorldTrench.on() or not bool(WorldTrench.data().get("stayDown", false)):
		stayWhy = "not held"
		stayMode = b.mode
		return false
	var deep: float = WorldTrench.depth(b.E, b.vN / maxf(1.0, sqrt(b.E) * WorldTrench.SPEED_REF), lookAt(S, b.x))
	var x: float = b.x
	var y: float = b.y
	var vx: float = b.dir * vN2 * b.launchT
	var vy: float = vyT
	var drag: float = SimDetMath.pow(K_AIRDRAG, dt)
	for i in STAY_TICKS:
		vy -= 1000.0 * dt * K_GMUL
		vx *= drag
		if K_GAINCAP > 0.0:
			var spc: float = SimDetMath.hypot(vx / b.launchT, vy)
			var capv: float = K_GAINCAP * b.v0
			if spc > capv and spc > 0.0:
				vx *= capv / spc
				vy *= capv / spc
		x = SimWrap.wrap(x + vx * dt)
		y += vy * dt
		var gap: float = y - WorldTerrain.groundY(S, x, b.z)
		if gap <= 0.0:
			return true
		if gap > deep:
			stayGap = gap
			stayDeep = deep
			stayWhy = "over"
			return false
	stayWhy = "ticks out"
	return false


# ===================================================================== a throw and the holes in its way (trench.json plow)
## Game Design, rulings-2026-12-22.md, "Holes in the way of a throw". A player's throw along the ground goes through a crater no deeper than plow.holeShare times
## its own trench there: it keeps by the trench's floor under the ground around the hole, and a notch is cut in the side. A deeper one it rides up and out of,
## and flies on, not up. Every other skid meets a crater as it always did.
const UNDER: float = 6.0   # units under the ground at which a thrown body counts as in its own notch, still climbing out


static var PLOW: bool = true   # tools turn it off to judge the same throws with and without (Combat's late_throw.gd --try)


static func plowOn() -> bool:
	return PLOW and WorldTrench.on() and bool(WorldTrench.data().get("plow", {}).get("enabled", false))


## The ground at x with no hole in it: what the craters have moved, taken off.
static func aroundY(S: SimState, x: float, z: float = 0.0) -> float:
	var g: float = WorldTerrain.groundY(S, x, z)
	if S.planetGen < 3 or int(S.storeN) == 0:
		return g
	SimField.pointAt(S, x)
	return g - WorldStore.cratersAt(S, SimField.ox, SimField.oy, SimField.oz)


static var K_CREST: bool = false   # contact.json leave.crestBack
static var K_FACECAP: bool = false   # contact.json bounce.faceCap: a thrown body never leaves a rising face steeper than that face (off: the key left out)
## the ground as it was before any trench: the slide's own piece is laid behind him every tick, and read as it lies it is a rise everywhere.
static func _untrenched(S: SimState, x: float, z: float) -> float:
	var xw: float = SimWrap.wrap(x)
	var y: float = WorldTerrain.groundY(S, xw, z)
	if int(S.storeN) == 0:
		return y
	SimField.pointAt(S, xw)
	var qx: float = SimField.ox
	var qy: float = SimField.oy
	var qz: float = SimField.oz
	return y + WorldStore.heightDeltaX(S, qx, qy, qz, -1, true, true) - WorldStore.heightDelta(S, qx, qy, qz)


## leave.crestBack: the way up behind a break near x, 0 if there is none. A break keeps its change of slope looked at twice as wide;
## a rounded top's change grows with the width. Under 0.15, single uneven columns stay noise. L: two of his steps.
static func _breakUp(S, x: float, z: float, dir: float, L: float) -> float:
	var best: float = 0.15
	var at: float = 0.0
	var up: float = 0.0
	for k in range(-10, 13):   # every 8 units, a step behind him to a step and a half ahead
		var c: float = x + dir * 8.0 * float(k)
		var h: float = _untrenched(S, c, z)
		var u: float = (h - _untrenched(S, c - dir * L, z)) / L
		var ch: float = u - (_untrenched(S, c + dir * L, z) - h) / L
		if ch > best:
			best = ch
			at = c
			up = u
	if up <= 0.0:
		return 0.0
	var wide: float = (2.0 * _untrenched(S, at, z) - _untrenched(S, at - 2.0 * L, z) - _untrenched(S, at + 2.0 * L, z)) / (2.0 * L)
	return up if best > 0.8 * wide else 0.0


static func _holeAt(S: SimState, x: float) -> float:
	if S.planetGen < 3 or int(S.storeN) == 0:
		return 0.0
	SimField.pointAt(S, x)
	return WorldStore.holeAt(S, SimField.ox, SimField.oy, SimField.oz)


static var K_THROWBEFORE: bool = false   # contact.json leave.throwBefore: thrown from a hole the throw goes through, the aim reads the ground as it was at both its points (off: the key left out)

## The ground a throw's angle reads at x (DirLaunch.throwDir): where this throw would go through the hole there (by plow's table, at its full speed, as it
## touches down), the ground around the hole; in every other place, and for a hole too deep for it, the ground as it lies. D is the one thrown, `by` the thrower
## (DirLaunch.throwLine has them). Pure: nothing drawn, nothing kept.
static func throwGround(S: SimState, D, x: float, by) -> float:
	var g: float = WorldTerrain.groundY(S, x, D.z)
	if not plowOn():
		return g
	if K_THROWBEFORE:
		var h0: float = _holeAt(S, D.x)
		if h0 > 0.0 and h0 <= float(WorldTrench.data().plow.holeShare) * WorldTrench.depth(WorldCrater.impactEnergy(SimPower.fullSpeed(by), by.tier, S), 1.0, lookAt(S, D.x)):
			return aroundY(S, x, D.z)
	var h: float = _holeAt(S, x)
	if h <= 0.0:
		return g
	var td: float = WorldTrench.depth(WorldCrater.impactEnergy(SimPower.fullSpeed(by), by.tier, S), 1.0, lookAt(S, x))
	return aroundY(S, x, D.z) if h <= float(WorldTrench.data().plow.holeShare) * td else g


## The groove already cut at x, as a depth. With cutFromFloor the deepest groove at a spot wins and they don't add, so a cut meant to reach his line counts it.
static func _grooveAt(S: SimState, x: float) -> float:
	if int(S.storeN) == 0 or not WorldTrench.cutsFromFloor():
		return 0.0
	SimField.pointAt(S, x)
	return -WorldStore.parts(S, SimField.ox, SimField.oy, SimField.oz)[1]


static func _trenchDeep(S: SimState, b: Body, speed: float, x: float) -> float:
	return WorldTrench.depth(b.E, speed / maxf(1.0, sqrt(b.E) * WorldTrench.SPEED_REF), lookAt(S, x))


## For a thrown body at x or x1: 1 a hole it goes through, 2 one too deep for that, 0 no hole (or not a throw).
static func _holeKind(S: SimState, b: Body, speed: float, x: float, x1: float) -> int:
	if not b.thrown or b.feet or b.E <= 0.0 or not plowOn() or WorldTerrain.seaAt(S, b.x):
		return 0
	var h: float = maxf(_holeAt(S, x), _holeAt(S, x1))
	if h <= 0.0:
		return 0
	return 1 if h <= float(WorldTrench.data().plow.holeShare) * _trenchDeep(S, b, speed, b.x) else 2


## The height a thrown body's line takes at x, `run` on from where it is. Through a hole it makes for the ground, but no deeper than the trench's floor under the
## ground around; out of its own notch, past the hole, for the ground. Either way it climbs no more than plow.rise over what the ground around climbs, so a hill
## is still ridden and only a hole's own side is cut; and it drops no faster than half a run.
static func _lineY(S: SimState, b: Body, x: float, run: float, kind: int, speed: float) -> float:
	var g: float = WorldTerrain.groundY(S, x, b.z)
	var here: float = aroundY(S, x, b.z)
	if kind == 1:
		g = clampf(g, here - _trenchDeep(S, b, speed, x), here)   # ... and the loose rim on top goes
	return clampf(g, b.y - 0.5 * run, b.y + float(WorldTrench.data().plow.rise) * run + maxf(0.0, here - aroundY(S, b.x, b.z)))


## The depth of the water at x over the ground as built (0: none there). The ground has none of the match's craters and trenches in it (WorldWater.builtCol), so nothing a
## fight digs turns land into sea (docs/design/the-plunge.md §2). A hole made before the send isn't counted either: that is §6's reading, World's, which replaces this.
static func bedDepth(S: SimState, x: float) -> float:
	var L: float = WorldWater.floorLevel(S, x)
	if L == WorldWater.NO_LEVEL:
		return 0.0
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var fi: float = floor(c)
	var i: int = int(fi) % SimConst.NC
	var g: float = WorldWater.builtCol(S, i)
	return maxf(0.0, L - (g + (WorldWater.builtCol(S, (i + 1) % SimConst.NC) - g) * (c - fi)))


## Is the body under the water's surface?
static func _underWater(S: SimState, b: Body) -> bool:
	var L: float = WorldWater.floorLevel(S, b.x)
	return L != WorldWater.NO_LEVEL and b.y < L


## One tick of a skid or a tumble: braking by surface (times contact.json tumble.brakeMul in a tumble: under 1, so a roll carries further), the wall rule, the leave test, the end.
static func stepContact(S: SimState, b: Body, dt: float, ev: Array) -> void:
	b.age += dt
	b.t += 1
	b.vLost = 0.0
	b.dxStep = 0.0
	spinStep(b, dt)   # rot and spin stay smooth through a journey (a tumble rolls, a skid eases upright)
	var tv: float = b.launchT
	var dir: float = b.dir
	var vN: float = b.vN
	var kind: int = 0   # trench.json plow: a thrown body and the hole in its way
	var plowing: bool = false
	if b.thrown and plowOn():
		kind = _holeKind(S, b, vN, b.x, SimWrap.wrap(b.x + dir * maxf(SimConst.COL, vN * tv * dt)))
		plowing = kind == 1 or b.y < WorldTerrain.groundY(S, b.x, b.z) - UNDER
	var sl: float = (WorldTerrain.groundY(S, b.x + dir * SimConst.COL, b.z) - b.y) / SimConst.COL
	if plowing:
		sl = (_lineY(S, b, SimWrap.wrap(b.x + dir * SimConst.COL), SimConst.COL, kind, vN) - b.y) / SimConst.COL
	var fric: float = WorldSlide.MU * _brake(S, b.x) + WorldSlide.KV * vN
	if b.grip != 1.0:   # LT digging (sim/core/skid.gd): the ground's friction, not the slope's pull
		fric *= b.grip
	var a: float = fric + WorldSlide.GRAV * sl
	if b.mode == TUMBLE or (b.grip != 1.0 and vN < K_SK2TU):   # (a dig starts no roll, but multiplies what the ground would do: under a roll's speed, the roll's braking)
		a *= K_TUMBRAKE
	var vN2: float = maxf(0.0, vN - a * dt)
	if K_GAINCAP > 0.0:
		vN2 = minf(vN2, K_GAINCAP * b.v0)
	var wet: float = 0.0   # what the water takes off the speed this tick: drag units a second for every body height travelled
	if BED_ON:
		# from in body heights of water over the bed, until it is under out
		b.deep = _underWater(S, b) and bedDepth(S, b.x) >= (K_BED_OUT if b.deep else K_BED_IN) * SimDepth.BH
		if b.deep and b.stopT <= 0:
			wet = minf(vN2, K_BED_DRAG * vN * dt / SimDepth.BH)   # by the speed, as the design's sums (plunge.py): a flat launch's stretched travel is not counted
			vN2 -= wet
	var standing: bool = b.stopT > 0   # a get-up (sim/core/skid.gd): his speed falls evenly to nothing, boots on the ground
	if standing:
		if b.mode == TUMBLE:   # boots in: the roll is over (the runtime tells it: "stood")
			ev.append({"k": "stood", "ticks": b.tumbleT})
			b.mode = SKID
			b.tumbleT = -1
			b.spin = 0.0
		vN2 = vN * float(b.stopT - 1) / float(b.stopT)
		b.stopT -= 1
	var dx: float = dir * (vN + vN2) * 0.5 * tv * dt
	var x2: float = SimWrap.wrap(b.x + dx)
	var y2: float = _lineY(S, b, x2, absf(dx), kind, vN) if plowing else WorldTerrain.groundY(S, x2, b.z)
	var run: float = maxf(absf(dx), 1.0e-6)
	# The ground under it taken away by somebody else's record (the ground 150 to each side went too; its own trench is narrow):
	# it falls, keeping its speed along. A drop AHEAD stays the leave rule's.
	var under: float = WorldTerrain.groundY(S, b.x, b.z)
	if S.fallDownOn and not plowing and b.y - under > 0.5 and (b.vy < 0.0 or (b.y - under > SimDepth.fallDrop() and b.y - maxf(WorldTerrain.groundY(S, b.x, b.z - 150.0), WorldTerrain.groundY(S, b.x, b.z + 150.0)) > SimDepth.fallDrop())):
		b.vy = minf(b.vy, 0.0) - SimFighter.DROP_GRAV * dt
		if y2 <= b.y + SimDepth.fallDrop():
			b.x = x2
			under = WorldTerrain.groundY(S, b.x, b.z)
		b.y = maxf(under, b.y + b.vy * dt)
		if b.y <= under:
			b.vy = 0.0
		return
	var rise: float = (y2 - b.y) / run
	# ground that rises like a wall stops him with a stop-impact
	if rise > K_WALL and vN2 > K_STOP and not (standing and y2 - b.y <= SimDepth.BH and WorldTerrain.groundY(S, SimWrap.wrap(x2 + dir * SimDepth.BH), b.z) - b.y <= SimDepth.BH):   # (a get-up's boots step over a bump, his own furrow's end among them; ground still climbing a body height further on is a wall)
		b.done = true
		if standing and vN2 < K_WALLHALT:
			b.end = "up"   # (getting up against a slow wall: he's up)
			return
		if vN2 < K_WALLHALT and not b.feet:
			b.end = "stop"   # a slow skid against a wall just halts: no stop-impact
			return
		b.end = "wall"
		ev.append({"k": "wall", "x": b.x, "y": b.y, "speed": vN2})
		return
	# the leave test: would the next ballistic step end above the ground? he keeps his velocity along the ramp
	var sprev: float = sl   # the slope ahead only: the central difference read the trench the body had just cut behind him as an upslope (it launched itself off its own furrow)
	var vyT: float = sprev * vN2 * K_LIFT
	if sprev > 0.0 and K_RIMLIFT != 1.0 and not (b.thrown and plowOn()) and _nearRim(S, b.x):   # (a plowing throw takes no extra from a lip: the list it reads is by strip x)
		vyT *= K_RIMLIFT   # a crater's lip throws him further than the same slope on natural ground (Orb's ramp)
	if kind == 2:   # trench.json plow: out of a hole too deep for him he flies on, not up
		vyT = minf(vyT, sqrt(2.0 * 1000.0 * K_GMUL * float(WorldTrench.data().plow.liftBH) * WorldTrench.BH))
	var xa: float = SimWrap.wrap(b.x + dir * vN2 * tv * SimDetMath.pow(0.55, dt) * dt)
	var yb: float = b.y + (vyT - 1000.0 * dt) * dt
	# past the journey's caps (8 contacts or 4 s) he tumbles to a stop: no more leaving the ground
	var capNow: bool = b.contacts >= _maxC(S) or b.t >= K_MAXT
	# leave.crestBack: the crest fell inside this step, so the slope ahead is already down: try the leave along the slope he came UP,
	# taken over two steps (one uneven column is no ramp). Never for a hole or a ploughing body; no new cap.
	if K_CREST and kind == 0 and not plowing and sl < -0.1 and absf(dx) > 1.0:
		var up: float = _breakUp(S, b.x, b.z, dir, maxf(2.0 * absf(dx), 128.0))
		if up > 0.1:
			vyT = up * vN2 * K_LIFT
			yb = b.y + (vyT - 1000.0 * dt) * dt
	if (not standing or b.y - y2 > SimDepth.BH) and not capNow and not plowing and vN2 > 0.0 and yb - WorldTerrain.groundY(S, xa, b.z) > K_CLEAR and not _staysDown(S, b, dt, vN2, vyT):
		var cause: String = "crest"   # natural ground: a hill's or ridge's crest
		if S.rubble[int(floor(SimWrap.wrap(b.x) / SimConst.COL)) % SimConst.NC] > 0.0 or _recordRubble(S, b.x) > 0.0:
			cause = "heap"
		elif _nearRim(S, b.x):
			cause = "lip"             # a crater's lip
		elif -rise > 1.0:
			cause = "cliff"
		b.mode = AIR
		b.stopT = 0   # a get-up ends if the ground is taken from under them
		b.vx = dir * vN2 * tv
		b.vy = vyT
		b.vN = 0.0
		b.tumbleT = -1
		b.lips += 1
		b.vLost = maxf(0.0, vN - vN2 - wet * (1.0 - K_BED_PRICE))
		ev.append({"k": "left_ground", "cause": cause, "x": b.x, "y": b.y, "vx": b.vx, "vy": b.vy, "speed": SimDetMath.hypot(vN2, vyT), "slope": sprev})
		return
	b.vLost = maxf(0.0, vN - (maxf(vN2, K_STOP) if standing else vN2) - wet * (1.0 - K_BED_PRICE))   # the wear (the water's part at its own price); a get-up pays what a slide to its stop would: the last K_STOP is never paid
	b.dxStep = dx
	b.x = x2
	b.y = y2
	b.vN = vN2
	b.vx = dir * vN2 * tv
	b.vy = 0.0
	b.slideD += absf(dx)
	if standing:
		if b.stopT == 0:
			b.done = true
			b.end = "up"
		return
	if b.mode == SKID and vN2 < K_SK2TU and b.grip == 1.0 and not b.sized:   # (a digging body never rolls)
		b.mode = TUMBLE
		b.tumbleT = 0
		b.spin = _spinFor(b, dir * vN2)
	elif b.mode == TUMBLE and b.grip != 1.0 and vN2 < K_SK2TU and not b.capped:   # LT dug in under a roll's speed: not shown rolling (Game Design), the roll's braking kept
		ev.append({"k": "stood", "ticks": b.tumbleT})
		b.mode = SKID
		b.tumbleT = -1
		b.spin = 0.0
	var mayEnd: bool = vN2 < K_ENDBELOW or b.t >= K_MAXT + K_HOLDT
	if b.mode == TUMBLE:
		b.tumbleT += 1
		if b.tumbleT >= K_TUMT and mayEnd:
			b.done = true
			b.end = "tumble"
	if vN2 <= K_STOP and not b.done:
		b.done = true
		b.end = "stop"
	if not b.done and capNow and not b.capped and mayEnd and (b.grip == 1.0 or b.t >= K_MAXT + K_HOLDT):   # (a dig takes the caps' tail only past both: a long slope could hold it for ever)
		b.capped = true
		b.mode = TUMBLE
		b.tumbleT = maxi(maxi(b.tumbleT, 0), K_TUMT - K_TAILT)


## Is x within a crater's lip zone (from 0.5 R to 1.3 R of a crater's centre)? Only for naming a leave's cause.
static func _nearRim(S: SimState, x: float) -> bool:
	for c in S.craters:
		var d: float = absf(SimWrap.sdx(x, c.x))
		if d > 0.5 * c.r and d < 1.3 * c.r:
			return true
	return false


## The whole step for the predictor: the air, then the ground, or the contact.
static func stepBody(S: SimState, b: Body, dt: float, ev: Array) -> void:
	if b.mode == AIR:
		moveAir(S, b, dt, ev)
		groundPhase(S, b, ev)
	else:
		stepContact(S, b, dt, ev)


# ===================================================================== the journey (the planner's lookahead)

## The body a launch makes: from the launch position and velocity (vx carries the traversal factor launchT), by a launcher of
## the given tier; wet is true when the target starts under the sea (doLaunch sets it).
static func launchBody(x: float, y: float, vx: float, vy: float, launchT: float, tier: float, wet: bool = false, z: float = 0.0) -> Body:
	var b := Body.new()
	b.wet = wet
	b.x = x
	b.y = y
	b.vx = vx
	b.vy = vy
	b.launchT = launchT
	b.z = z
	b.tier = tier
	b.tumbleT = -1
	return b


## Run a body to the end of its journey (the stop, the 8 contacts or 4 s, then the tumble out; or the sea). Returns
## {"contacts": [{t, x, y, kind, speed}...], "end": {x, y, t, kind}, "n", "lips", "bounces", "tumble", "dist", "area": [{x, power}...],
## "ticks"}; pure, no draw, the same step as the runtime. The terrain is read as it is now: a crater or trench dug by the
## journey itself is not seen.
static func journey(S: SimState, b: Body) -> Dictionary:
	var dt: float = SimConst.DT
	var contacts: Array = []
	var area: Array = []
	var ticks: int = 0
	var x0: float = b.x
	var tumbled: bool = false
	while not b.done and ticks < TICK_CAP:
		var ev: Array = []
		stepBody(S, b, dt, ev)
		ticks += 1
		for e in ev:
			var k: String = String(e.k)
			if k in ["skid", "tumble", "bounce", "slam", "stop", "skim", "left_ground", "wall"]:
				contacts.append({"t": float(b.t) * dt, "x": float(e.get("x", b.x)), "y": float(e.get("y", b.y)), "kind": k, "speed": float(e.get("speed", 0.0))})
			if k in ["skid", "tumble", "bounce", "slam"]:
				area.append({"x": float(e.x), "power": float(e.speed)})
			if k == "tumble":
				tumbled = true
		if b.mode == SKID and b.dxStep != 0.0 and ticks % 3 == 0:
			area.append({"x": b.x, "power": b.vN})
	if b.mode == TUMBLE:
		tumbled = true
	return {"contacts": contacts, "end": {"x": b.x, "y": b.y, "t": float(b.t) * dt, "kind": "stop" if b.end == "up" else b.end}, "n": b.contacts, "lips": b.lips,
		"bounces": int(b.bounces), "tumble": tumbled, "dist": absf(SimWrap.sdx(x0, b.x)), "area": area, "ticks": ticks}


## A copy of a body (every script variable): the lookahead's reference run starts from the real one's skid.
static func _cloneBody(b: Body) -> Body:
	var nb := Body.new()
	for p in b.get_property_list():
		if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			nb.set(p.name, b.get(p.name))
	return nb


## Game Design's ruling 12: where control returns in a journey. Runs the journey like `journey` (the same step, no draw) and, from the tick the skid begins, a copy of the body on reference ground (the
## surface's own braking, grip and rough 1). Returns {"ticks": the real journey's ticks, "ctrl": the tick control returns (the reference stop's, or the real stop's when that is sooner), "refTicks": the
## reference skid's end (-1 when the journey has no skid), "skate": the distance the real body slides after control is back, "dist": the real journey's distance, "skidAt": the tick the skid began (-1 none)}.
static func journeyControl(S: SimState, b: Body) -> Dictionary:
	var dt: float = SimConst.DT
	var ticks: int = 0
	var x0: float = b.x
	var cum := PackedFloat64Array()   # distance moved by the end of each tick
	cum.append(0.0)
	var skidAt: int = -1
	var ref: Body = null
	var px: float = b.x
	while not b.done and ticks < TICK_CAP:
		var was: int = b.mode
		stepBody(S, b, dt, [])
		ticks += 1
		cum.append(cum[cum.size() - 1] + absf(SimWrap.sdx(px, b.x)))
		px = b.x
		if ref == null and b.mode == SKID and was != SKID:
			skidAt = ticks
			ref = _cloneBody(b)
	var out := {"ticks": ticks, "ctrl": ticks, "refTicks": -1, "skate": 0.0, "dist": cum[cum.size() - 1], "skidAt": skidAt}
	if ref == null:
		return out
	_refOn = true
	var rt: int = skidAt
	while not ref.done and rt < TICK_CAP:
		stepBody(S, ref, dt, [])
		rt += 1
	_refOn = false
	out.refTicks = rt
	if rt < ticks:
		out.ctrl = rt
		out.skate = cum[cum.size() - 1] - cum[mini(rt, cum.size() - 1)]
	return out


# ===================================================================== the runtime: one fighter, one tick

static var _tb := Body.new()   # reused each tick (the sim is single threaded): the runtime step allocates nothing
const _NO_HOOK: Dictionary = {}
const PROP_STOP: float = 30.0   # PROP SMASH stops him this far short of the prop (a body's radius, as the director's slide stops short of a wall)
static var _hk: Dictionary = _NO_HOOK   # biomes W6: the running tick's plan fields (DirLaunch.flightHook), {} outside stepFighter
static var hookLog: Array = []         # tools only: with hookLogOn, each hook that plays appends {"k", ...}; the sim never reads it
static var hookLogOn: bool = false
static var _ev: Array = []


static func toBody(S: SimState, f) -> Body:
	var b: Body = _tb
	b.done = false
	b.end = ""
	b.capped = false
	b.vLost = 0.0
	b.dxStep = 0.0
	b.x = f.x
	b.y = f.y
	b.z = f.z
	b.vx = f.vx
	b.vy = f.vy
	b.launchT = f.launchT
	b.vN = f.slide
	b.dir = 1.0 if f.vx >= 0.0 else -1.0
	b.thrown = f.splashed.has(WorldBrunt.MARK_THROWN)
	b.deep = f.splashed.has(WorldBrunt.MARK_DEEP)
	b.sized = trenchShare(f) > 0.0
	b.bounces = f.bounces
	b.contacts = f.jContacts
	b.t = f.jT
	b.v0 = f.jV0
	b.tumbleT = f.tumbleT
	b.age = f.stateT
	b.spin = f.spin
	b.rot = f.rot
	b.wet = f.wet
	b.wetT = f.wetT
	b.hopped = f.hopped
	b.special = f.launchSpecial
	b.embedOK = S.T - f.embedCool >= K_EMB_COOL
	b.feet = f.slideFeet
	var by = f.launchBy if f.launchBy != null else SimRoster.opp(S, f)
	b.tier = by.tier
	b.capTier = f.launchTier
	b.slideD = f.slideD
	b.E = f.slideE
	b.lips = f.jLips
	b.rics = SimRicochet.inRow(f)
	b.swallow = String(_hk.get("kind", "")) == "MARSH SWALLOW"
	b.grip = SimSkid.grip(f)
	b.stopT = f.skd.stopT if f.skd != null else 0
	b.mode = AIR
	if f.slide > 0.0:
		b.mode = TUMBLE if f.tumbleT >= 0 else SKID
	return b


static func fromBody(f, b: Body) -> void:
	var at: int = f.splashed.find(WorldBrunt.MARK_DEEP)
	if b.deep and at < 0:
		f.splashed.append(WorldBrunt.MARK_DEEP)
	elif not b.deep and at >= 0:
		f.splashed.remove_at(at)
	f.x = b.x
	f.y = b.y
	f.vx = b.vx
	f.vy = b.vy
	f.slide = b.vN if b.mode != AIR else 0.0
	f.bounces = b.bounces
	f.jContacts = b.contacts
	f.jT = b.t
	f.jV0 = b.v0
	f.tumbleT = b.tumbleT if b.mode == TUMBLE else -1
	f.spin = b.spin
	f.rot = b.rot
	f.wet = b.wet
	f.wetT = b.wetT
	f.hopped = b.hopped
	f.slideD = b.slideD
	f.jLips = b.lips
	if f.skd != null:
		f.skd.stopT = b.stopT


static var CARRY: bool = true   # tools turn it off: the negative control of sim/core/tools/slide_check.gd


## Called from SimFighter.stepLaunched when S.contactOn: one tick of a launched fighter's flight, skid or tumble, with every
## side effect (craters, trenches, damage, dust, events). Replaces the old slide step and impact.
static func stepFighter(S: SimState, f, dt: float) -> void:
	WorldStructures.holeKept = _keepsHouses(S, f)
	_stepFighter(S, f, dt)
	WorldStructures.holeKept = false


## A felled pack body's landing or roof send at tiers 1 and 2 breaks no house by the hole it digs (rulings-2026-12-22.md section 11, condition 1).
static func _keepsHouses(S: SimState, f) -> bool:
	if not S.hordeOn or f.hd == null or f.hd.kind == 0 or (f.hd.phase != 6 and f.hd.phase != 8):
		return false
	return WorldBrunt.sendTier(S, f.launchBy if f.launchBy != null else SimRoster.opp(S, f)) <= 2


static func _stepFighter(S: SimState, f, dt: float) -> void:
	if f.interior != null:
		WorldInterior.step(S, f, dt)   # the chain inside a tower (world/interior.gd): the ground's contact waits for it
		return
	_hk = hookOf(S, f)   # biomes W6: the plan's biome fields for this tick ({} for nearly every launch)
	var by = f.launchBy if f.launchBy != null else SimRoster.opp(S, f)
	var b: Body = toBody(S, f)
	var ev: Array = _ev
	ev.clear()
	f.contactT = mini(f.contactT + 1, CONTACT_MAX)   # saturating ticks since the last contact (the early-recovery window)
	var gx: float = f.x   # where the body is once it has moved, and the ground there before the move brings anything down
	var g0: float = 0.0
	if b.mode == AIR:
		var ox: float = b.x
		var oy: float = b.y
		moveAir(S, b, dt, ev)
		fromBody(f, b)
		var hitNow: bool = false
		if not b.done:
			hitNow = WorldBrunt.checkHit(S, f, ox, oy)   # B2: only the building the launch is aimed at can be hit
			if hitNow:
				b = toBody(S, f)   # a hit changed his position and speed
		if not b.done and not _hk.is_empty():
			_hookPath(S, f, by, b, ox, oy)
		if not b.done and not (hitNow and f.aimB >= 0):
			groundPhase(S, b, ev)
		fromBody(f, b)
		gx = f.x
		g0 = WorldTerrain.groundY(S, gx, f.z)
	else:
		var xa: float = b.x
		var ya: float = b.y
		stepContact(S, b, dt, ev)
		if S.meetOn and b.dxStep != 0.0:
			WorldBrunt.slideMeet(S, f, b, xa, ya, ev)   # walls: a slide meets a building as a flight does (before the trench is cut under it)
		if not _hk.is_empty() and b.dxStep != 0.0:
			_hookPath(S, f, by, b, xa, b.y)
		fromBody(f, b)
		gx = f.x
		g0 = WorldTerrain.groundY(S, gx, f.z)
		if b.dxStep != 0.0:
			_skidEffects(S, f, by, b, xa)
		if skateOn() or String(_hk.get("kind", "")) == "ICE SKID":   # ICE SKID: control at the rock stop, then the skate (biomes W6)
			_skateCheck(S, f, b)
	for e in ev:
		_apply(S, f, by, b, e)
	# What came down under the body in this tick (a house's rubble) carries it up with it, and it goes on along the top. Left under it, the leave
	# test reads the gap to the ground ahead as a steep ramp and throws the body off the heap. A throw in its own notch keeps its depth.
	var g1: float = WorldTerrain.groundY(S, gx, f.z)
	if CARRY and g1 > g0 and f.y < g1 and f.x == gx:
		f.y = minf(g1, f.y + g1 - g0)
	if b.done:
		_finish(S, f, by, b)
	_hk = _NO_HOOK


## The share of a full throw's trench this send carries (0: none, the trench goes by its speed; trench.json sized).
static func trenchShare(f) -> float:
	for v in f.splashed:
		if v < WorldBrunt.MARK_SIZED and v >= WorldBrunt.MARK_SIZED - 200:
			return float(WorldBrunt.MARK_SIZED - v) / 100.0
	return 0.0


## [half width, depth, landing force] of a sized slide's trench on ground of this look: the trench rule at the force of the sender's full throw (where a duel's touches), times the send's share; [] when the send
## carries none. VFX and Audio ask this for f, launched, with by = f.launchBy and look = lookAt(S, x).
static func sizedTrench(S: SimState, f, by, look: String) -> Array:
	var share: float = trenchShare(f)
	if share <= 0.0 or by == null:
		return []
	var E: float = WorldCrater.impactEnergy(SimPower.fullSpeed(by), by.tier, S)
	return [WorldTrench.halfWidth(E, 1.0, look) * share, WorldTrench.depth(E, 1.0, look) * share, E]


## The effects of one skid or tumble tick: the trench (skid only), cracks, dust, the path damage and the speed-lost wear.
static func _skidEffects(S: SimState, f, by, b: Body, xa: float) -> void:
	var E: float = f.slideE
	var hw: float = WorldSlide.HW0 + WorldSlide.HW_E * sqrt(E)
	var pav: bool = WorldSlide._paved(f.x)
	var tierF: float = 1.0 + K_FUR[3] * (by.tier - 1.0)
	var depth: float = minf(WorldSlide.D_MAX * K_FUR[2], (WorldSlide.D0 + WorldSlide.D_V * K_FUR[0] * b.vN) * tierF) * _gv(S, 4, f.x)
	var deepThrow: bool = b.thrown and not b.feet and WorldTrench.thrownOn()   # trench.json thrown: all the way to the body
	var sized: Array = sizedTrench(S, f, by, lookAt(S, f.x)) if b.sized else []
	if not sized.is_empty():   # trench.json sized: the blow's size, not the speed's, from the first touch to the stop
		WorldCrater.carveSegment(S, xa, f.x, sized[1], pav, WorldSlide.CRACK0 + WorldSlide.CRACK_E * sqrt(sized[2]), f.z, sized[0], f.slideX0)
	elif b.mode == SKID and WorldTrench.on():   # trench.json: the mark by the force it landed with, by the ground, and only a scuff under feet
		var look: String = lookAt(S, f.x)
		var tw: float = WorldTrench.feetHalfWidth(by.tier, look)
		var td: float = WorldTrench.feetDepth(by.tier, look)
		if not b.feet:
			var ratio: float = b.vN / maxf(1.0, sqrt(E) * WorldTrench.SPEED_REF)
			tw = WorldTrench.halfWidth(E, ratio, look)
			td = WorldTrench.depth(E, ratio, look)
			if f.slideD < float(WorldTrench.data().body.scoopLengths) * 2.0 * tw:   # the open scoop where the body touched
				tw *= float(WorldTrench.data().body.scoopWide)
		if td > 0.0 and b.thrown and plowOn():   # trench.json plow: through a hole the trench keeps its depth under the ground around it, and the side is notched
			var px: float = SimWrap.wrap(f.x - b.dir * (tw + SimConst.COL))
			var bury: float = WorldTerrain.groundY(S, f.x, f.z) - f.y   # how far under the ground at him his line runs: the floor behind is never left over him
			if _holeKind(S, b, b.vN, px, px) == 1:
				td = maxf(0.15 * td, td + WorldTerrain.groundY(S, px, f.z) - aroundY(S, px, f.z))
			if bury > UNDER:
				td = maxf(td, bury + _grooveAt(S, f.x))
		if td > 0.0 or pav:
			var from_: float = SimWrap.wrap(f.slideX0 + b.dir * _downAt(f)) if deepThrow else f.slideX0   # (a thrown body that hopped: nothing opens under where it flew)
			WorldCrater.carveSegment(S, xa, f.x, td, pav, WorldSlide.CRACK0 + WorldSlide.CRACK_E * sqrt(E), f.z, tw, from_)
	elif b.mode == SKID:
		WorldCrater.carveSegment(S, xa, f.x, depth, pav, WorldSlide.CRACK0 + WorldSlide.CRACK_E * sqrt(E), f.z)
	elif K_FUR[1] > 0.0 and (not deepThrow or _keepsFurrow(S, f, b, xa)):
		var fd: float = depth * K_FUR[1]
		if WorldTrench.on():   # one column wide, so only so deep: no side of it at 45 degrees either (trench.json maxSide)
			fd = WorldTrench.furrowDepth(fd, SimConst.COL)
		WorldCrater.carveSegment(S, xa, f.x, fd, pav, 0.0, f.z, SimConst.COL, f.slideX0 if WorldTrench.on() else NAN)   # trench.json: a tumble's furrow too opens behind him
	if deepThrow:
		_thrownCut(S, f, by, b, xa)
	f.slideAcc += K_WPS * b.vLost
	var idx: int = int(floor(f.slideD / WorldSlide.SAMPLE))
	if idx > int(floor((f.slideD - absf(b.dxStep)) / WorldSlide.SAMPLE)):
		if idx <= WorldSlide.SAMPLE_MAX:
			SimFx.slideDust(S, f.x, f.y, b.vN, hw * 2.0, "paved" if pav else "ground", idx, f.z)
		SimFx.debris(S, f.x, f.y + 4.0, 3 if pav else 2, "#8f8b84" if pav else "#6d6a66", 500.0, f.z)
		WorldStructures.packArea(S, f, by, f.x, f.y + 5.0, hw * 2.0, (0.22 + 0.12 * by.tier) * WorldSlide.PATH_AREA * K_FUR[5] * b.vN, hw, f.slideEvt)
		if f.slideAcc > 0.0:
			_pay(S, f, by, f.slideAcc)
			f.slideAcc = 0.0


## A thrown body's trench, kept deep all the way (trench.json thrown): its least depth and width by tier, a piece at a time, tailBH behind the body, so nothing under or ahead of it changes and the throw is the
## same throw. Distances are along the slide from where it first touched. A body that hops has a stretch for each time it is down: what it touched is cut, what it flew over is not.
static func _thrownCut(S: SimState, f, by, b: Body, xa: float) -> void:
	var t: Dictionary = WorldTrench.data().thrown
	var lag: float = float(t.tailBH) * WorldTrench.BH
	var step_: float = float(t.pieceBH) * WorldTrench.BH
	var start: float = _downAt(f)
	var now: int = int(floor((SimWrap.sdx(f.slideX0, f.x) * b.dir - lag - start) / step_))
	var was: int = maxi(0, int(floor((SimWrap.sdx(f.slideX0, xa) * b.dir - lag - start) / step_)))
	if now > was:
		_thrownPiece(S, f, by, b, start + float(was) * step_, start + float(now) * step_, 1.0, start)


## Where a thrown body's tumble keeps the old furrow as well (elsewhere the trench, which comes tailBH behind him, stands for it): in the first tailBH of a stretch, or one shorter than that would be left with no
## mark; and over a crater, where a landing takes the plowed slope from four columns behind him and must read what it read before.
static func _keepsFurrow(S: SimState, f, b: Body, xa: float) -> bool:
	if SimWrap.sdx(f.slideX0, f.x) * b.dir - _downAt(f) <= float(WorldTrench.data().thrown.tailBH) * WorldTrench.BH:
		return true
	return _holeAt(S, f.x) > 0.0 or _holeAt(S, xa) > 0.0


## ... and a stretch's end, where the body stops or leaves the ground (`end` units from the first touch): the last full piece to tailBH short of it, then an even slope up to level there, in short pieces.
static func _thrownTail(S: SimState, f, by, b: Body, end: float) -> void:
	var t: Dictionary = WorldTrench.data().thrown
	var lag: float = float(t.tailBH) * WorldTrench.BH
	var start: float = _downAt(f)
	var n: int = int(t.steps)
	_thrownPiece(S, f, by, b, maxf(start, end - lag - float(t.pieceBH) * WorldTrench.BH), maxf(start, end - lag), 1.0, start)
	for k in range(1, n):
		_thrownPiece(S, f, by, b, maxf(start, end - lag * (1.0 - float(k - 1) / float(n))), maxf(start, end - lag * (1.0 - float(k) / float(n))), 1.0 - float(k) / float(n), start)


## One piece from d0 to d1 along the slide. In a stretch that began with a landing after a hop, its round end reaches no further back than that landing: narrower and shallower next to it.
static func _thrownPiece(S: SimState, f, by, b: Body, d0: float, d1: float, share: float, start: float) -> void:
	if d1 - d0 < SimConst.COL:
		return
	var x0: float = SimWrap.wrap(f.slideX0 + b.dir * d0)
	var x1: float = SimWrap.wrap(f.slideX0 + b.dir * d1)
	var floor_: Array = WorldTrench.thrownFloor(by.tier, lookAt(S, x1))
	var td: float = float(floor_[1]) * share
	var hw: float = maxf(float(WorldTrench.data().body.minHalfWidth), float(floor_[0]) * share)
	if start > 0.0 and d0 - start < hw:
		hw = maxf(float(WorldTrench.data().body.minHalfWidth), d0 - start)
		td = minf(td, hw * WorldTrench.maxSide() / WorldTrench.SIDE)
	if _holeKind(S, b, b.vN, x1, x1) == 1:   # through a hole, as the skid's own cut: that deep under the ground around it, not under the hole
		td = maxf(0.15 * td, td + WorldTerrain.groundY(S, x1, f.z) - aroundY(S, x1, f.z))
	WorldCrater.carveSegment(S, x0, x1, td, WorldSlide._paved(x1), WorldSlide.CRACK0 + WorldSlide.CRACK_E * sqrt(f.slideE), f.z, hw)


## How far from its first touch a thrown body last came down (0: it has not hopped). Kept in splashed, as a distance, so it holds when the line turns.
static func _downAt(f) -> float:
	for i in range(f.splashed.size() - 1, -1, -1):
		var v: int = f.splashed[i]
		if v <= WorldBrunt.MARK_DOWN and v > WorldBrunt.MARK_UP:
			return float(WorldBrunt.MARK_DOWN - v)
	return 0.0


## A thrown body down again `off` units from its first touch. A hop no longer than hopBH is run straight through: the same stretch goes on, and what the take-off's slope took from the full depth is cut again as the
## body moves past it (here only the hop's own length, tailBH behind the body like every cut). A longer hop starts a new stretch here.
static func _thrownLands(S: SimState, f, by, b: Body, off: float) -> void:
	var t: Dictionary = WorldTrench.data().thrown
	var up: float = -1.0
	for i in range(f.splashed.size() - 1, -1, -1):
		var v: int = f.splashed[i]
		if v <= WorldBrunt.MARK_DOWN and v > WorldBrunt.MARK_PASS:
			up = float(WorldBrunt.MARK_UP - v) if v <= WorldBrunt.MARK_UP else -1.0
			break
	if up >= 0.0 and off - up <= float(t.hopBH) * WorldTrench.BH:
		var start: float = _downAt(f)
		var step_: float = float(t.pieceBH) * WorldTrench.BH
		var lag: float = float(t.tailBH) * WorldTrench.BH
		var at_: float = maxf(start, up - lag)
		while off - lag - at_ >= SimConst.COL:
			_thrownPiece(S, f, by, b, at_, minf(off - lag, at_ + step_), 1.0, start)
			at_ += step_
	else:
		f.splashed.append(WorldBrunt.MARK_DOWN - int(off))


## The thrown-body rule holds for this slide: on the ground it touched, not at sea.
static func _thrownCuts(S: SimState, f, b: Body) -> bool:
	return b.thrown and not f.slideFeet and f.slideEvt != 0.0 and WorldTrench.thrownOn() and not WorldTerrain.seaAt(S, f.x)


## Wear is paid through here: a journey takes at most K_WCAP of its single-impact budget (the first contact's speed times 0.018) in all.
static func _pay(S: SimState, f, by, amount: float) -> void:
	if amount <= 0.0:
		return
	if f.slideFeet:
		amount *= K_WFEET   # a knock-back skid hurts half as much as a launch's impact (agency-pass.md section 13, rule 4)
	var pay: float = SimDir.brawlPayMul(f)   # Game Design's 9a: a launcher's send pays x (1 + power), its cap with it (1 off launch anywhere)
	var soft: float = float(_hk.get("soft", 0.0))
	if soft > 0.0:
		pay *= soft   # biomes W6: a soft landing (the plan's surface row) hurts this much as much, its cap with it
	amount *= pay
	var a: float = minf(amount, maxf(f.jV0 * 0.018 * K_WCAP * pay - f.slideDmg, 0.0))
	if a > 0.0:
		f.slideDmg += a
		SimDamage.hurt(S, f, a, by)


static func _launchN(f) -> int:
	return int(f.launchN)


## One event of the pure step, made real: damage, craters, dust, the fx events QA, Camera and VFX read.
static func _apply(S: SimState, f, by, b: Body, e: Dictionary) -> void:
	var WS: float = SimConst.WS
	var k: String = String(e.k)
	if k == "enter":
		SimFx.splash(S, e.x, e.y, 12, f.z)
		SimFx.ring(S, e.x, e.y, 500.0, "#bfe6ff", 0.5, 10.0, f.z)
	elif k == "skim":
		SimFx.splash(S, e.x, e.y, 8, f.z)
		SimFx.skim(S, e.x, e.y, e.speed, e.n, f.z)
		var ev1 := SimFx.contactEvent(S, "bounce", f, e.x, e.y, e.speed)
		ev1.k = float(e.n)
		ev1.surface = "water"
		ev1.n = _launchN(f)
		var ev2 := SimFx.contactEvent(S, "left_ground", f, e.x, e.y, e.speed)
		ev2.cause = "bounce"
		ev2.contacts = f.jContacts
	elif k == "sink":
		f.state = "free"
		f.launchT = 1.0
		WorldBrunt.endFlight(S, f)
	elif k in ["skid", "tumble", "bounce", "slam"]:
		_contact(S, f, by, b, e)
		if not bool(e.first) and _thrownCuts(S, f, b):   # down again after a hop: the trench starts afresh here
			_thrownLands(S, f, by, b, maxf(0.0, SimWrap.sdx(f.slideX0, e.x) * b.dir))
		if e.get("glance", false):
			SimRicochet.told(S, f, "glance", String(e.surface), float(e.x), float(e.y))   # Simulation's: the row, the event
	elif k == "stop":
		pass
	elif k == "stood":   # a get-up (sim/core/skid.gd) ended a roll
		var te := SimFx.contactEvent(S, "tumble_end", f, f.x, f.y, b.vN)
		te.kind = "recover"
		te.contacts = f.jContacts
		te.dur = float(maxi(int(e.ticks), 0))
		te.n = _launchN(f)
	elif k == "left_ground":
		if _thrownCuts(S, f, b):   # the trench up to where it left the ground: the trailing cut had not reached there, and would find air later
			var at_: float = maxf(0.0, SimWrap.sdx(f.slideX0, e.x) * b.dir)
			_thrownTail(S, f, by, b, at_ - SimConst.COL)   # (a column short of the take-off: a short hop lands within one of it, and his ground is read from the columns either side of him)
			f.splashed.append(WorldBrunt.MARK_UP - int(at_))
		var lg := SimFx.contactEvent(S, "left_ground", f, e.x, e.y, e.speed)
		lg.cause = String(e.cause)
		lg.spd = float(e.speed)
		lg.vx = float(e.vx)
		lg.vy = float(e.vy)
		lg.slope = float(e.get("slope", 0.0))
		lg.contacts = f.jContacts
		lg.dur = float(f.jT) * SimConst.DT
	elif k == "wall":
		var E: float = f.slideE
		WorldCrater.dig(S, f.x, E * WorldSlide.STOP_E, by, "impact", 0.0, 1.0, false, f.z)
		_pay(S, f, by, absf(f.vx) / f.launchT * WorldSlide.STOP_DMG)
		SimFx.shake(S, 10.0, f.x, f.z)


## A contact that is not a leave: the area damage, the dust, the wear, the first-contact set-up, the event.
static func _contact(S: SimState, f, by, b: Body, e: Dictionary) -> void:
	var WS: float = SimConst.WS
	var tier: float = by.tier
	var k: String = String(e.k)
	var sp: float = float(e.speed)
	var first: bool = bool(e.first)
	f.contactT = 0
	var sea: bool = WorldTerrain.seaAt(S, f.x)
	var E: float = WorldCrater.impactEnergy(sp, tier, S)
	var landing: bool = first or (b.thrown and not f.splashed.has(WorldBrunt.MARK_LANDED))   # a throw that skipped off water first: the game counts the skip as its first contact, so the slide starts here
	if landing and b.thrown:
		f.splashed.append(WorldBrunt.MARK_LANDED)
	if landing:
		f.slideE = E
		f.slideX0 = f.x
		f.slideD = 0.0
		f.slideAcc = 0.0
		f.slideEvt = 0.0
		f.slideDmg = 0.0   # the wear this journey has paid (SimFighter.slideDmg is the old slide's and unused here)
	var r: float = (28.0 + sp * 0.05 + tier * 12.0) * WS
	var cArea: float = 0.22 + 0.12 * tier
	var area: float = 0.0
	var reached: float = WorldSlide.HW0 + WorldSlide.HW_E * sqrt(f.slideE)   # what this contact's mark reaches: the trench's half width, or the bowl's radius below
	if first:
		area = sp * cArea * (K_AREA_SLAM if k == "slam" else K_AREA_TOUCH)
	elif not f.hopped:   # after a hard slam's hop the slam has paid the whole budget; otherwise a later contact pays by the speed it removes
		var removed: float = sp
		if k == "bounce":
			removed = sp * (1.0 - float(e.get("keep", 0.0)))
		elif k == "skid" or k == "tumble":
			removed = maxf(0.0, sp - b.vN)
		area = K_AREA_LATER * cArea * removed
	if k == "slam":
		var vert: float = float(e.get("vert", absf(f.vy) / maxf(SimDetMath.hypot(f.vx, f.vy), 0.000001)))
		if bool(e.get("dig", true)):
			var sh: PackedFloat64Array = WorldCraters.shapeAt(S, f.x)   # the material's bowl (craters.json, off: empty, today's bowl); read before the dig changes the ground
			var buriable: bool = WorldWater.burialOK(S, f.x)   # rulings 2026-10-30 row 11: a burial needs water under half of wade.below at his column; deeper, no embed (this one's included) and he comes up by the surfacing. Read before the dig: the hole is not yet refilled, so the water there reads as if the ground had not moved
			# a last hit through a roof ends inside the house, at its depth: a bowl would open on the line, away from him, so none opens (and none buries him; contact.json houseFallNoCrater)
			var inHouse: bool = first and bool(_d.get("houseFallNoCrater", false)) and f.splashed.has(WorldBrunt.MARK_ROOF) and f.splashed.has(WorldBrunt.MARK_HOUSE)
			var rc = null if inHouse else WorldCrater.dig(S, f.x, E, by, "impact", f.vx / f.launchT / maxf(sp, 0.000001), vert, f.launchSpecial, f.z, sh)
			var bowl = rc if rc != null else (WorldCrater.refusalBowl(S) if buryRefused and not inHouse else null)
			if bowl != null:
				reached = bowl.r
			var sit: float = bowl.depth if bowl != null else 0.0   # how deep the bowl he sits in is: a dug crater's depth, or on a dented spot the whole bowl (WorldCrater.sitDepth), so a hard blow the cap left little to dig still buries
			if bowl != null and buryRefused:
				sit = maxf(sit, WorldCrater.sitDepth)   # a dig refused because the spot is already as dented as this blow can dig (the shaft cap, GW1c) still buries him, against the bowl that is there (vision.md: a hard impact buries): its depth is the relief, nothing is dug
			var broke: bool = WorldCraters.after(S, rc, sh, f.z) if sh.size() > 0 and not inHouse else false   # a floe broken through is water, not a bowl to sit in
			var swallow: float = float(_hk.get("embed", 0.0)) if String(_hk.get("kind", "")) == "MARSH SWALLOW" else 0.0
			if rc != null and first and not broke and buriable and swallow > 0.0:
				_swallow(S, f, rc, sh, swallow)   # biomes W6: the marsh always embeds, the body that much deeper
			elif bowl != null and first and not broke and buriable and S.T - f.embedCool >= K_EMB_COOL:
				var dbh: float = sit / 75.0
				var thr: float = WorldCraters.threshold(sh)   # the threshold scales with the material's depth: today's embed rate on every surface (ruling 3)
				if dbh >= K_EMB_MIN * thr or (f.launchSpecial and dbh >= K_EMB_SPECIAL * thr):
					f.embedT = K_EMB_TICKS   # driven into the bowl: the down state holds him for these ticks (the guard and the burst out are the director's)
					f.embedCool = S.T
					SimFx.embed(S, f, f.x, bowl.y - bowl.depth, sit * WorldCraters.sink(sh), bowl.r, bowl.energy, float(K_EMB_TICKS), _launchN(f))
	if sea:
		SimFx.splash(S, f.x, f.y + 10.0, 14, f.z)
	else:
		SimFx.debris(S, f.x, f.y + 8.0, 12 if k == "slam" else 6, "#6d6a66", 500.0, f.z)
		SimFx.dust(S, f.x, f.y, 4 if k == "slam" else 2, "", f.z)
	SimFx.ring(S, f.x, f.y + 10.0, 700.0 + sp * 0.2, "#ffffff", 0.45, 10.0, f.z)
	if area > 0.0:
		WorldStructures.capReach = K_REACH
		WorldStructures.capZ = f.z
		WorldStructures.packArea(S, f, by, f.x, f.y + 5.0, r * 1.7, area, reached)
	SimFx.shake(S, SimMathx.jmin(30.0, sp * 0.01), f.x, f.z)
	SimClock.hold(S, 0.06, f, by)
	# wear: one impact in all. A slam pays all of it; a first touch-down pays its share; each later contact pays by the speed it removes
	var j: float = f.jV0 * 0.018
	if k == "slam":
		_pay(S, f, by, sp * 0.018)
	elif first:
		_pay(S, f, by, j * K_WTOUCH)
	elif k == "bounce":
		_pay(S, f, by, K_WPS * maxf(0.0, sp * (1.0 - float(e.get("keep", 1.0)))))
	if k == "skid" or k == "tumble":
		# the speed the landing removes (the normal part and the slope's share) is paid like any speed lost: with the skid's own braking a
		# journey that halts pays the whole single-impact budget (first touch 30%, the rest by speed removed)
		f.slideAcc += K_WPS * maxf(0.0, sp - b.vN)
		if f.slideEvt == 0.0:
			f.slideEvt = WorldCollateral.beginEvent(S, "slide", by)
	# the events
	var ce := SimFx.contactEvent(S, "bounce" if k == "bounce" else "land", f, f.x, f.y, sp)
	ce.surface = String(e.surface)
	ce.vn = float(e.vn)
	ce.vt = float(e.vt)
	ce.sina = sqrt(float(e.sin2))
	ce.slope = float(e.slope)
	ce.contacts = f.jContacts
	ce.dur = float(f.jT) * SimConst.DT
	if k == "bounce":
		ce.k = float(e.n)
		ce.keep = float(e.keep)
	else:
		ce.kind = k
	ce.n = _launchN(f)
	if k == "slam":
		f.stateT = 0.0


## The end of a journey: the berm and the record, the fighter down, the events.
static func _finish(S: SimState, f, by, b: Body) -> void:
	if b.thrown and plowOn() and S.planetGen >= 3:   # trench.json plow: a throw that comes to rest in its own notch is in a cut, not inside the ground
		var left: float = WorldTerrain.groundY(S, f.x, f.z) - f.y
		if left > UNDER:
			SimField.pointAt(S, f.x)
			var at: Array = [SimField.ox, SimField.oy, SimField.oz]
			left += _grooveAt(S, f.x)
			SimField.pointAt(S, f.x)
			WorldStore.addTrench(S, at, at, left, maxf(75.0, left * 1.6), S.T, -1)
			WorldStructures.undermined(S, f.x, 2.0 * maxf(75.0, left * 1.6), by)
			f.y = WorldTerrain.groundY(S, f.x, f.z)
	if b.end == "control":   # ruling 12: control returns here, the body skates on (the journey ends as a stop)
		f.skateV = b.vN
		f.skateDir = b.dir
		f.skateTv = b.launchT
		b.end = "stop"
	var got: bool = b.end == "up"   # (sim/core/skid.gd: LT let go, the even stop run out)
	var free: bool = f.skd != null and SimSkid.ended(S, f, b.end, b.dir)   # got up, or dug all the way: up, not down
	if got:
		b.end = "stop"   # to the ground, the record and journey_end it is a stop
	var how: String = b.end
	var E: float = f.slideE
	if how != "water" and b.mode != AIR and _thrownCuts(S, f, b):
		_thrownTail(S, f, by, b, SimWrap.sdx(f.slideX0, f.x) * b.dir)
	if how == "wall" or (free and f.skd.flyT > 0):   # (a skid that ran out under a take-off leaves early: no heap, as a take-off leaves none)
		pass
	elif how in ["tumble", "stop"] and f.slideEvt != 0.0 and WorldTrench.on():
		if not f.slideFeet:   # trench.json: the body lies against a heap on the planet; feet leave none
			var sz: Array = sizedTrench(S, f, by, lookAt(S, f.x))
			var hp: Array = WorldTrench.heap(E if sz.is_empty() else float(sz[2]), lookAt(S, f.x))
			if not sz.is_empty():
				var share: float = trenchShare(f)
				hp = [hp[0] * share, hp[1] * share, hp[2] * share]
			WorldCrater.slideHeap(S, f.x, f.vx if f.vx != 0.0 else 1.0, hp[0], hp[1], hp[2])
	elif how in ["tumble", "stop"] and f.slideEvt != 0.0:
		var hw: float = WorldSlide.HW0 + WorldSlide.HW_E * sqrt(E)
		WorldCrater.berm(S, f.x, f.vx if f.vx != 0.0 else 1.0, hw, minf(WorldSlide.D_MAX * K_FUR[2], (WorldSlide.D0 + WorldSlide.D_V * K_FUR[0] * f.jV0 * 0.25) * (1.0 + K_FUR[3] * (by.tier - 1.0))) * WorldSlide.BERM * K_FUR[4] * _gv(S, 4, f.x), f.z)
	if f.slideAcc > 0.0:
		_pay(S, f, by, f.slideAcc)
		f.slideAcc = 0.0
	var slid: bool = f.slideEvt != 0.0
	if slid:
		_record(S, f, by)
	if b.mode == TUMBLE:
		var te := SimFx.contactEvent(S, "tumble_end", f, f.x, f.y, b.vN)
		te.kind = "recover" if how == "recover" else ("air" if how == "water" else "stop")
		te.contacts = f.jContacts
		te.dur = float(maxi(f.tumbleT, 0))   # ticks rolled in the tumble (journey_end.dur is the whole journey, in seconds)
		te.n = _launchN(f)
	var je := SimFx.contactEvent(S, "journey_end", f, f.x, f.y, b.vN)
	je.contacts = f.jContacts
	je.lips = f.jLips
	je.nb = int(f.bounces)
	je.dur = float(f.jT) * SimConst.DT
	je.kind = "feet" if f.slideFeet else ("capped" if (b.capped and how in ["tumble", "stop"]) else how)   # a knock-back skid is its own class: QA keeps it out of the landing mix
	je.n = _launchN(f)
	f.slide = 0.0
	f.vx = 0.0
	f.vy = 0.0
	f.tumbleT = -1
	f.ctrlT = -1
	if how == "water":
		return
	f.state = "free" if free else "down"
	f.stateT = 0.0 if free or not slid else 0.75 - WorldSlide.RECOVER
	f.bounces = 0.0
	f.launchBy = null
	f.launchT = 1.0
	f.launchSpecial = false
	f.launchPower = 1.0   # the flight is over: no launcher's power carried
	f.slideFeet = false
	f.hopped = false
	WorldBrunt.endFlight(S, f)


## The air brake gave him control back in the air (SimBrake; docs/architecture/brake-core.md): his journey ends where he
## is, as a recovery. journey_end says so (kind "brake"), the flight's aim and chain are released, and he is free, with
## the speed he has (SimBrake has divided the traversal factor out of it).
static func brakeEnd(S: SimState, f, kind: String = "brake") -> void:
	var je := SimFx.contactEvent(S, "journey_end", f, f.x, f.y, SimDetMath.hypot(f.vx, f.vy))
	je.contacts = f.jContacts
	je.lips = f.jLips
	je.nb = int(f.bounces)
	je.dur = float(f.jT) * SimConst.DT
	je.kind = kind
	je.n = _launchN(f)
	f.slide = 0.0
	f.tumbleT = -1
	f.ctrlT = -1
	f.state = "free"
	f.stateT = 0.0
	f.bounces = 0.0
	f.launchBy = null
	f.launchT = 1.0
	f.launchSpecial = false
	f.launchPower = 1.0   # the flight is over: no launcher's power carried
	f.slideFeet = false
	f.hopped = false
	WorldBrunt.endFlight(S, f)


## A recoil flip (sim/director/recoil.gd; Game Design's rulings-2026-10-19.md 2a) cuts a knock-back's skid short:
## the slide so far is paid and recorded as a skid's end would be, and the journey ends where he is, as the brake's
## does (journey_end kind "recoil"). He is free, at rest: the director carries him through his flip.
static func recoilEnd(S: SimState, f) -> void:
	var by = f.launchBy
	if by != null:
		if f.slideAcc > 0.0:
			_pay(S, f, by, f.slideAcc)
			f.slideAcc = 0.0
		if f.slideEvt != 0.0:
			_record(S, f, by)
	f.vx = 0.0
	f.vy = 0.0
	brakeEnd(S, f, "recoil")


## A take-off off a skid (sim/core/skid.gd, step 2; docs/design/the-skid.md section 2): the journey ends where the body
## leaves the ground, as the brake's does (journey_end kind "takeoff"). What the slide has done is cut, paid and recorded as at
## a skid's end; no heap is left, the earth going up with the body. SimSkid flies them from here at the speed it kept.
static func takeOffEnd(S: SimState, f) -> void:
	var by = f.launchBy
	if by != null:
		var b := toBody(S, f)
		if b.mode != AIR and _thrownCuts(S, f, b):
			_thrownTail(S, f, by, b, SimWrap.sdx(f.slideX0, f.x) * b.dir)
		if f.slideAcc > 0.0:
			_pay(S, f, by, f.slideAcc)
			f.slideAcc = 0.0
		if f.slideEvt != 0.0:
			_record(S, f, by)
	if f.tumbleT >= 0:   # a roll under the speed a let-go always works at: it ends as a recovery
		var te := SimFx.contactEvent(S, "tumble_end", f, f.x, f.y, f.slide)
		te.kind = "recover"
		te.contacts = f.jContacts
		te.dur = float(f.tumbleT)
		te.n = _launchN(f)
	brakeEnd(S, f, "takeoff")
	if f.hp <= 0.0:
		f.state = "down"


static func _record(S: SimState, f, by) -> void:
	var E: float = f.slideE
	var rec := SimState.Slide.new()
	rec.x0 = f.slideX0
	rec.x1 = f.x
	rec.hw = WorldSlide.HW0 + WorldSlide.HW_E * sqrt(E)
	rec.depth = minf(WorldSlide.D_MAX, WorldSlide.D0 + WorldSlide.D_V * f.jV0)
	rec.energy = E
	rec.t = S.T
	rec.owner = WorldCrater._slot(S, by)
	rec.surface = 1.0 if WorldSlide._paved(f.slideX0) else 0.0
	var er: Dictionary = WorldCollateral.endEvent(S, f.slideEvt)
	rec.pop = er.dead
	f.slideEvt = 0.0
	S.slides.append(rec)
	S.world.slides += 1.0
	if S.slides.size() > WorldSlide.LIST_MAX:
		S.slides.remove_at(0)
	SimFx.slideEvent(S, rec)


## The first obstacle a slide along the ground meets: ground that rises steeper than the wall rule (leave.wall) within dist of x, in
## direction dir at depth z. Returns {"hit": bool, "d": the distance to it (units), "x", "kind": "wall", "heap" (a rubble heap) or "rim"
## (a crater's edge), "rise"}; {"hit": false, "d": dist} when the way is clear. Pure: the director's slide plan stops short of it.
static func slideObstacle(S: SimState, x: float, z: float, dir: float, dist: float) -> Dictionary:
	var COL: float = SimConst.COL
	var n: int = int(ceil(dist / COL))
	var gprev: float = WorldTerrain.groundY(S, x, z)
	for k in range(1, n + 1):
		var xk: float = SimWrap.wrap(x + dir * float(k) * COL)
		var g: float = WorldTerrain.groundY(S, xk, z)
		var rise: float = (g - gprev) / COL
		if rise > K_WALL:
			var col: int = int(floor(xk / COL)) % SimConst.NC
			var kind: String = "heap" if S.rubble[col] > 0.0 or _recordRubble(S, xk) > 0.0 else ("rim" if _nearRim(S, xk) else "wall")
			return {"hit": true, "d": float(k) * COL, "x": xk, "kind": kind, "rise": rise}
		gprev = g
	return {"hit": false, "d": dist}


## A slide carried along the ground meets an obstacle (slideObstacle) and ends there: a light brunt, no rebound. The fighter takes the
## stop-impact's damage by his speed, a rim or a wall takes a small dent (a heap takes none), and the ground shakes a little. By is
## the striker (the dent's owner and tier); spN the slide's normalised speed at the obstacle. Returns the damage taken.
static func bump(S: SimState, f, by, kind: String, spN: float) -> float:
	var dmg: float = spN * WorldSlide.STOP_DMG
	if kind != "heap":
		WorldCrater.dig(S, f.x, WorldCrater.impactEnergy(spN, by.tier, S) * WorldSlide.STOP_E, by, "impact", 0.0, 1.0, false, f.z)
	SimDamage.hurt(S, f, dmg, by)
	SimFx.shake(S, minf(10.0, spN * 0.004), f.x, f.z)
	SimFx.debris(S, f.x, f.y + 8.0, 3, "#6d6a66", 400.0, f.z)
	return dmg


# ===================================================================== biomes W6: the flight hooks

## The director's record of f's launch plan (DirLaunch.flightHook; docs/world/flight-hooks-w6.md), reached by the
## director script's path as SimDir's calls are, so the world's load compiles none of the director: {} when his launch
## carries no biome field, which is every launch with Combat's biome.enabled off.
static func hookOf(S: SimState, f) -> Dictionary:
	if int(f.launchN) == 0:
		return _NO_HOOK
	return SimDir.flightHook(S, f)


## The hooks on the path a tick moved b, from x0 to b.x (in the air, or along a skid or tumble): TREE LINE's trunks snap,
## PROP SMASH's prop breaks. Changes b; the runtime's only (the planner's journey does not see them).
static func _hookPath(S: SimState, f, by, b: Body, x0: float, y0: float) -> void:
	var kind: String = String(_hk.get("kind", ""))
	var dir: float = (1.0 if b.vx >= 0.0 else -1.0) if b.mode == AIR else b.dir
	var run: float = SimWrap.sdx(x0, b.x) * dir
	if run <= 0.0:
		return
	if kind == "TREE LINE":
		_snapTrees(S, f, b, x0, y0, dir, run)
	elif kind == "PROP SMASH":
		_smashProp(S, f, by, b, x0, dir, run)


## TREE LINE (biomes.md section 3): each standing trunk he passes through (its column crossed this tick, he lower than its
## top) snaps, and each takes the plan's treeBrake off his speed, the way a building in BUILDING SMASH's chain does.
static func _snapTrees(S: SimState, f, b: Body, x0: float, y0: float, dir: float, run: float) -> void:
	var keep: float = 1.0 - float(_hk.get("treeBrake", 0.0))
	for t in S.trees:
		if not t.alive:
			continue
		var d: float = SimWrap.sdx(x0, t.x) * dir
		if d <= 0.0 or d > run:
			continue
		var g: float = WorldTerrain.groundY(S, t.x)
		var yAt: float = y0 + (b.y - y0) * d / run   # his height where he crosses it
		if yAt - g >= t.h:
			continue   # he flies over its top
		var sp0: float = SimDetMath.hypot(b.vx / b.launchT, b.vy) if b.mode == AIR else b.vN
		t.alive = false
		SimFx.debris(S, t.x, g + t.h * 0.8, 6, "#6b4f2a", 320.0, f.z)
		SimFx.dust(S, t.x, g, 2, "", f.z)
		b.vx *= keep
		if b.mode == AIR:
			b.vy *= keep
		else:
			b.vN *= keep
		if hookLogOn:
			hookLog.append({"k": "trunk", "n": f.launchN, "x": t.x, "h": t.h, "before": sp0, "after": sp0 * keep})


## PROP SMASH (biomes.md section 3): when he reaches the plan's prop and it still stands on his line (lower than its top),
## it breaks (the director keeps it broken: DirLaunch.propBroke) and he stops at it, a body's radius short, with the stop's
## light brunt (bump, a heap's: no dent). In the air he drops from there; on the ground the journey ends as a stop.
static func _smashProp(S: SimState, f, by, b: Body, x0: float, dir: float, run: float) -> void:
	var px: float = float(_hk.get("propX", 0.0))
	var d: float = SimWrap.sdx(x0, px) * dir
	if d < 0.0 or d > run + PROP_STOP:
		return
	var col: int = int(_hk.get("propCol", -1))
	var here: Array = []
	for p in WorldGround.matchProps(S, px - SimConst.COL, px + SimConst.COL, SimDir.brokenProps(S)):
		if int(p.col) == col:
			here.append(p)
	var pick: int = WorldGround.smashIn(here)   # the column's biggest smashable prop (a scrub or a snow drift beside it is not the target)
	if pick < 0:
		return
	var prop = here[pick]
	var g: float = WorldTerrain.groundY(S, px)
	if b.y - g >= float(prop.size) * WorldGround.BH:
		if hookLogOn:
			hookLog.append({"k": "prop_over", "n": f.launchN, "x": px, "kind": String(prop.kind), "over": b.y - g - float(prop.size) * WorldGround.BH})
		return   # over its top: it stands
	var sp: float = SimDetMath.hypot(b.vx / b.launchT, b.vy) if b.mode == AIR else b.vN
	SimDir.propBroke(S, f)
	b.x = SimWrap.wrap(px - dir * PROP_STOP)
	if b.mode == AIR:
		b.vx = 0.0
		b.vy = minf(b.vy, 0.0)
	else:
		b.y = WorldTerrain.groundY(S, b.x, b.z)
		b.vx = 0.0
		b.vN = 0.0
		b.dxStep = SimWrap.sdx(x0, b.x)
		b.done = true
		b.end = "stop"
	SimFx.debris(S, px, g + float(prop.size) * WorldGround.BH * 0.5, 10, "#7a7064", 520.0, f.z)
	SimFx.dust(S, px, g, 3, "", f.z)
	var dmg: float = bump(S, f, by, "heap", sp)
	if hookLogOn:
		hookLog.append({"k": "prop", "n": f.launchN, "x": px, "kind": String(prop.kind), "col": col, "speed": sp, "stopX": b.x, "dmg": dmg, "air": b.mode == AIR})


## MARSH SWALLOW (biomes.md section 3; Game Design 23b item 3): the first slam always embeds, whatever the bowl's depth or
## the embed's cool-down, and he sits mul times as deep as the bowl would hold him.
static func _swallow(S: SimState, f, rc, sh: PackedFloat64Array, mul: float) -> void:
	var sink: float = rc.depth * WorldCraters.sink(sh)
	f.embedT = K_EMB_TICKS
	f.embedCool = S.T
	SimFx.embed(S, f, f.x, rc.y - rc.depth * mul, sink * mul, rc.r, rc.energy, float(K_EMB_TICKS), _launchN(f))
	if hookLogOn:
		hookLog.append({"k": "embed", "n": f.launchN, "x": f.x, "plain": sink, "depth": sink * mul, "bowl": rc.depth})
