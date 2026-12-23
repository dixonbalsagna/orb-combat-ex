class_name DirLaunch
## Launch planner (Encounter Systems): scores launch candidates for a launch beat and picks the best (chooseLaunch),
## then applies it (doLaunch). Born as the twin of launch.js; since ADR 0006 it scores where the fight goes as well as
## how the hit looks (balance-targets.md section 10):
##  - a flight predictor estimates where each candidate lands and how far it carries the target;
##  - a distance term favours long hauls across the map and a new-biome term favours landing somewhere new, both only
##    when the landing is open ground (empty land, not a town); a water term steers away from launches that end in the
##    sea (a fighter who hits water stops dead and the fight sinks);
##  - DRIVE DOWN (SLAM DOWN until the landing mix) gets no bonus over the ocean or the city;
##  - SMASH ACROSS is the long haul or nothing: a rising arc whose force is raised (up to HAUL_FM_MAX) so the predicted
##    flight reaches HAUL_TARGET, and it drops out when it still cannot carry the target HAUL_MIN;
##  - the predictor stops a flight or a slide at the first standing building, so a throw into a town is scored as the
##    short crash it will be; MOUNTAINSIDE aims at the nearest slope ahead out to MOUNTAIN_REACH;
##  - BUILDING SMASH scores building height in fighter-scale terms (h / (32 x WS)) since the world scale;
##  - "NONE" competes too: when no launch beats it, the strike knocks the target back instead of launching it, which
##    keeps launches to a few a minute and makes each one count. Holding back is scored with the personality term at
##    the target's position, so the hero throws the villain out of a town rather than leaving the fight there.
##  - the landing mix (balance-targets.md section 19): DRIVE DOWN (the old SLAM DOWN) sends the target down and forward
##    at 25 to 50 degrees by its height, which ploughs in and slides; the straight-down slam is its own candidate, CRATER SLAM, offered
##    only for a rival directly below the launcher and as the tier-3 crater set piece (data/director/launch.json).
## Candidate order fixes the order of the noise draws.

const NOISE: float = 8.0            # uniform noise added to every candidate
const CARE_W: float = 34.0          # personality: -care x this x population near the landing point   # city-ai: read only behind plain_fight
const CARE_R: float = 700.0 * SimConst.WS   # city-ai: read only behind plain_fight
const REPEAT_1: float = 20.0        # variety: the previous launch
const REPEAT_2: float = 10.0        # variety: the one before
const DIST_W: float = 12.0          # per 1000 units of predicted horizontal travel
const DIST_UNIT: float = 1000.0 * SimConst.TRAV_LAUNCH   # a launch's horizontal reach is TRAV_LAUNCH times longer (world/slide.gd)
const DIST_CAP: float = 3.0 * DIST_UNIT
const HAUL_TARGET: float = 2.2 * DIST_UNIT   # SMASH ACROSS aims to carry the target this far (13,200 units, 176 bh)
const HAUL_FM_MAX: float = 3.0             # ... with at most this force multiplier
const HAUL_MIN: float = 1.6 * DIST_UNIT     # below this predicted travel SMASH ACROSS drops out (9,600 units, 128 bh)
const HAUL_SHORT: float = 100.0            # the score it loses then
const MOUNTAIN_STEP: float = 520.0 * SimConst.WS   # the mountainside probe: first step (the old single probe) ...
const MOUNTAIN_REACH: float = 1560.0 * SimConst.WS # ... and the farthest slope it looks for (12,480 units)
const OPEN_POP: float = 0.2         # livedNear(landing, CARE_R) at or below this is open ground
const NEW_BIOME_W: float = 10.0     # predicted landing in a different biome that is not ocean
const WATER_W: float = 45.0         # predicted landing in the sea
const NONE_BASE: float = 25.0       # "no launch" in the old profiles; the knock-back's score is data (launch.json knockBack.score)
const ACROSS_UY: float = 0.32       # SMASH ACROSS arc
const ACROSS_FORCE: float = 2.0     # SMASH ACROSS force multiplier
const KNOCKBACK: float = 700.0      # push when no launch is chosen
## BUILDING SMASH scoring (B2). The occupancy term saturates at BRUNT_POP_REF living people: at today's scale a building holds
## one to five, not the thirteen the first draft assumed.
const BRUNT_BASE: float = 14.0
const BRUNT_POP_REF: float = 8.0   # the old absolute cap: WorldStructures.buildingMassRef(S) (2% of the starting population) is what is read
const BRUNT_TALL_W: float = 12.0     # the fighter who feeds on collateral seeks tall buildings
const BRUNT_FRESH: float = 4.0       # an undamaged building
const BRUNT_ROW_W: float = 2.0       # ... and deeper rows (more dramatic)
const BRUNT_CHAIN_DRAMA: float = 5.0
const BRUNT_DRAMA_CAP: float = 14.0
const BRUNT_REPEAT: float = 12.0     # the same building twice running
const BRUNT_RAMP: float = 5.0        # per planner launch that had a building in reach and chose something else
const BRUNT_OVER_BUDGET: float = 40.0
const PREDICT_REACH: float = 40000.0  # buildings farther than this from the launch point are not checked
const PREDICT_STEPS: int = 240      # flight predictor horizon: 4 s at the fixed step
const BH: float = 75.0              # a body height, in units
const DATA_PATH: String = "res://data/director/launch.json"
static var _data = null
static var _dataText: String = ""
## Combat's data/combat/launch_biome.json (docs/combat/biomes.md section 3; biomes W3): the eight candidates that use the
## ground, the terms on the landing's surface and the two biome tables, all behind biome.enabled (off by default).
const BIOME_PATH: String = "res://data/combat/launch_biome.json"
static var _bio = null
static var _bioText: String = ""
static var forceBiome: int = -1   # tools only: 1 on, 0 off, -1 the file's biome.enabled
## Performance's second round (docs/perf/impact-stutter.md, the launch tick): two memos of reads that cannot change while
## they are kept, so every plan is the same to the bit.
## 1. The ground's far heights while chooseLaunch runs. Nothing in it writes the ground or moves the line, so a strip
##    column's height as WorldTerrain.groundY takes it in a far read (the column through SimField plus its marks) is read
##    once and kept until chooseLaunch returns. _gy is groundY at depth 0, the same arithmetic on the same numbers, for the
##    reads inside SimField.far(); outside chooseLaunch it is groundY itself.
static var _gOn: bool = false
static var _gStamp: int = 0
static var _gSeen := PackedInt32Array()
static var _gH := PackedFloat64Array()
## (planner-cost, 2026-12-12) With it, while chooseLaunch runs and no longer: the sea's top by column (_seaTop), the bounds SimField gives a stretch
## (_ceilP, _ceilG) and each building's lived mass (WorldStructures.livedNear's seen), so several candidates read each once.
static var _tSeen := PackedInt32Array()
static var _tH := PackedFloat64Array()
static var _cP: Dictionary = {}
static var _cG: Dictionary = {}
static var _cL: Dictionary = {}
static var _lv: Dictionary = {}
## 2. The props a span holds (_propsNear). WorldGround.propsIn lays each strip column's props from that column (its biomes
##    and ground) and the planet's seed and lakes, the same for any span that holds it, so a column is laid once and kept
##    while all of that is unchanged (compared on each call: an epoch or another match lays them again). A row World lays
##    by the ring's trees (a lone tree's gap) would make the trees an input too: while World lays one, the memo is off
##    (_treesMatter). It keeps no trees, so it holds nothing of a match that has ended.
static var _pmKey: Array = []
static var _pmBase := PackedFloat32Array()
static var _pmFine := PackedByteArray()
static var _pmPlanet := PackedByteArray()
static var _pmLakes: Array = []
static var _tmD: Dictionary = {}     # _treesMatter's memo: World's rows it read, the provisional switch, the answer
static var _tmProv: bool = false
static var _tmOn: bool = false
static var _pmCol: Array = []    # per strip column: its props as propsIn lays them, null before it is laid
static var memoOff: bool = false   # tools: both memos off, every read whole (launch_cost_check holds the two together)
static var memoTaint: float = 0.0  # tools: the check's negative control, added to each kept height
static var chooseN: int = 0        # tools: chooseLaunch calls
static var readLog = null          # tools: an Array gets each call's reads of the field world (SimField.asks; planner_reads_check)
static var _asks0: int = 0


## data/director/launch.json: the drive's angle rule and the CRATER SLAM's gates and score.
static func data() -> Dictionary:
	if _data == null:
		_dataText = FileAccess.get_file_as_string(DATA_PATH)
		_data = JSON.parse_string(_dataText)
		if _data == null:
			push_error("DirLaunch: could not parse " + DATA_PATH)
			_data = {}
	return _data


## The data file's text, for DirData.dataHash() (the replay header).
static func dataText() -> String:
	data()
	return _dataText


## The biome block of data/combat/launch_biome.json ({} when the file is missing).
static func biome() -> Dictionary:
	if _bio == null:
		_bioText = FileAccess.get_file_as_string(BIOME_PATH) if FileAccess.file_exists(BIOME_PATH) else ""
		var j = JSON.parse_string(_bioText) if _bioText != "" else null
		if _bioText != "" and not (j is Dictionary):
			push_error("DirLaunch: could not parse " + BIOME_PATH)
		_bio = j.get("biome", {}) if j is Dictionary else {}
	return _bio


## The biome file's text, for DirData.dataHash() (the replay header).
static func biomeText() -> String:
	biome()
	return _bioText


## Whether the biome block plays: its enabled, or a tool's forceBiome.
static func biomeOn() -> bool:
	return forceBiome == 1 if forceBiome >= 0 else bool(biome().get("enabled", false))


## DRIVE DOWN's direction for a target alt units above the ground: [along the facing, up]. No draw.
static func driveDir(alt: float) -> Array:
	var d: Dictionary = data().drive
	var t: float = SimMathx.jclamp((alt / BH - float(d.lowBh)) / (float(d.highBh) - float(d.lowBh)), 0.0, 1.0)
	var a: float = (float(d.lowDeg) + (float(d.highDeg) - float(d.lowDeg)) * t) * SimMathx.PI / 180.0
	return [SimDetMath.cos(a), -SimDetMath.sin(a)]


## The throw's direction: deg below the ground ahead of D toward f (1 or -1), its slope over stick.json fullSend.groundThrow.slopeBh. [along f, up]. No draw.
## Held between fromLevel's two angles below level: a throw up a steep bank still goes down into it, never up off its top, and one off a drop never points
## at the ground like a slam. `by` is the thrower: how deep a hole the throw goes through is by their strength (WorldContact.throwGround).
static func throwDir(S: SimState, D, f: float, deg: float, by) -> Array:
	var gt: Dictionary = DirStick.cfg().fullSend.groundThrow
	var run: float = float(gt.slopeBh) * BH
	var lo: float = (deg - float(gt.fromLevel[0])) * SimMathx.PI / 180.0   # the rise that leaves it at the first
	var hi: float = (float(gt.fromLevel[1]) - deg) * SimMathx.PI / 180.0   # ... and the fall that leaves it at the second
	var m: float = clampf((WorldContact.throwGround(S, D, SimWrap.wrap(D.x + f * run), by) - WorldContact.throwGround(S, D, D.x, by)) / run, -SimDetMath.sin(hi) / SimDetMath.cos(hi), SimDetMath.sin(lo) / SimDetMath.cos(lo))
	var q: float = sqrt(1.0 + m * m)
	var a: float = deg * SimMathx.PI / 180.0
	var co: float = SimDetMath.cos(a)
	var si: float = SimDetMath.sin(a)
	return [(co + si * m) / q, (co * m - si) / q]


## The throw a launch was asked for (args throwDeg and throwX, DirStick._fullSend): [the way, along it, up, where the thrower stood as the stick was let go], or [].
## Asked before DirSwing.atLaunch: from there to atPlanned the ground may be the line a swing ends on.
static func throwLine(S: SimState, A, D, tilt: int, args) -> Array:
	var deg: float = float(args.get("throwDeg", 0.0)) if args != null else 0.0
	if deg <= 0.0:
		return []
	var way: float = 1.0 if tilt == 3 else (-1.0 if tilt == 7 else (1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0))   # toward the rival, whichever way the sender faces
	var tv: Array = throwDir(S, D, way, deg, A)
	return [way, tv[0], tv[1], float(args.get("throwX", A.x))]


## How far the near wall of the building a brunt plan names stands from where the thrower let go (strip x `x`), the way of `way`: measured as the planner's cone
## is (_coneAt), on the blow's own line.
static func wallAhead(S: SimState, A, plan: Dictionary, x: float, way: float, slope: float, fr) -> float:
	var w: PackedFloat64Array = _coneAt(S, A, int(plan.brunt.b), way, slope, fr)
	return SimDetMath.hypot(w[0] + SimWrap.sdx(x, A.x) * way, w[1])


## S.dirS.craterT holds the match time of each slot's last CRATER SLAM; it is sized here on first use. With the town
## rules one more number follows them: the match time the planner last paid its new-biome bonus (0 never).
static func _sizeCraterT(S: SimState) -> void:
	if S.dirS.craterT.size() < S.fighters.size():
		S.dirS.craterT.resize(S.fighters.size())


## Whether the new-biome bonus may be paid now: once in town.newBiomeEveryS seconds of the match (always, with no
## such number). A read: it sizes nothing.
static func _newBiomeDue(S: SimState, town: Dictionary) -> bool:
	var every: float = float(town.get("newBiomeEveryS", 0.0))
	if every <= 0.0 or S.dirS.craterT.size() <= S.fighters.size():
		return true
	var paid: float = S.dirS.craterT[S.fighters.size()]
	return paid <= 0.0 or S.T - paid >= every


## sideFromBlowOnly (launch.json, off; Game Design's overnight ruling (a)): a launch goes the way of the blow, and only the stick picks the
## far side. On, the planner offers no candidate behind the rival's far side of the launcher, and the curve keeps the punch's way
## (DirArc.sideFor).
static func sideFromBlowOnly() -> bool:
	return bool(data().get("sideFromBlowOnly", false))


## Whether CRATER SLAM is offered: the rival is directly below the launcher, or the launcher is at the set piece's tier
## and has not thrown one in the last everySec seconds. (Break and finisher launches keep their authored vectors.)
static func craterOffered(S: SimState, A, D) -> bool:
	var cs: Dictionary = data().craterSlam
	if absf(SimWrap.sdx(A.x, D.x)) <= float(cs.below.sideBh) * BH and A.y - D.y >= float(cs.below.dropBh) * BH:
		return true
	_sizeCraterT(S)
	return A.tier >= float(cs.setPiece.minTier) and S.T - S.dirS.craterT[S.fighters.find(A)] >= float(cs.setPiece.everySec)


## force is the template's launch force; the prediction uses it with the tier scaling doLaunch applies.
## longOnly (break and finisher launches, spec-wounds.md §1): only the long-haul candidates (SMASH ACROSS, BUILDING SMASH,
## MOUNTAINSIDE), SMASH ACROSS always offered, and no "no launch".
## crater (the stick's slam, stick.json fullSend.craterSlam): CRATER SLAM is offered whatever its gates say, and it is the only
## candidate: the slam digs a crater at every tier.
## thrown (the stick's throw, stick.json fullSend.groundThrow; throwLine's four): a building ahead that the send would arrive at and whose near wall is within
## groundThrow.buildingBh of where the thrower stood as the stick was let go, else DRIVE DOWN along the ground, and nothing else.
## drawKey (the horde's, docs/design/horde-first-size.md G5): 0 or more, each candidate's noise is a keyed draw on it, never the match's
## stream; -1, the stream, as ever.
## roof, roofBonus, roofMul (DirHorde._send only): ROOF SMASH is offered, scored with the bonus, aimed at roofMul of the force (the horde flies it so).
static func chooseLaunch(S: SimState, A, D, force: float, longOnly: bool = false, sends: String = "", tilt: int = 0, noKnock: bool = false, fresh: bool = false, crater: bool = false, drawKey: int = -1, roof: bool = false, roofBonus: float = 0.0, roofMul: float = 1.0, thrown: Array = []) -> Dictionary:
	_gBegin(S)
	chooseN += 1
	var g: float = WorldTerrain.groundY(S, D.x)
	var alt: float = D.y - g
	var bio: String = WorldBiomes.biomeAt(D.x)
	var f: float = A.face
	var town: Dictionary = data().get("town", {})   # buildings.md section 3: staying in town, and aiming for a building
	var inTown: bool = (town.get("biomes", []) as Array).has(bio)
	var bon: bool = biomeOn()   # biomes W3: the eight candidates that use the ground, and the surface terms
	var c: Array = []
	if not longOnly:
		var up: Dictionary = data().uppercut   # the slam lever: more forward carry, so the fall lands under 70 degrees
		c.append({"name": "UPPERCUT", "ux": float(up.ux) * f, "uy": float(up.uy), "s": 10.0 + (12.0 if alt < 120.0 else 0.0)})
	if not longOnly:
		var dv: Array = driveDir(alt)
		var dB: float = float(biome().get("downBonus", {}).get(WorldBiomes.fineNameAt(D.x), 0.0)) if bon else (8.0 if bio == "forest" else 0.0)   # biome on: the downBonus table (forest keeps its 8)
		c.append({"name": "DRIVE DOWN", "ux": dv[0] * f, "uy": dv[1], "s": (18.0 if alt > 140.0 else 0.0) + A.tier * 4.0 + dB})
		if crater or craterOffered(S, A, D):
			var cs: Dictionary = data().craterSlam
			c.append({"name": "CRATER SLAM", "ux": float(cs.ux) * f, "uy": float(cs.uy), "s": float(cs.score.base) + float(cs.score.perTier) * A.tier + (float(cs.score.high) if alt > float(cs.score.highAlt) else 0.0)})
	c.append({"name": "SMASH ACROSS", "ux": f, "uy": ACROSS_UY, "fm": ACROSS_FORCE, "s": 8.0})
	var tierF: float = SimForms.launchMul(S, A)   # D1b: ladder.json (forms: his own steps)
	DirVisit.offer(S, A, D, c, force, tierF, f, longOnly, fresh)   # a place on the line is a landing, the carry solved to reach it
	# BUILDING SMASH (B2, docs/world/b2-plan.md section 4): one candidate per building the launch can be aimed at, in any row,
	# scored by personality first and drama on top; a chain through several buildings is part of the candidate.
	var hadBrunt: bool = false
	# Contact (contact-spacing.md section 5.1): no launch goes back through the launcher. With a contact block only the
	# targets on the far side of the rival are offered.
	var fwdOnly: bool = not DirData.contact().is_empty() or sideFromBlowOnly()   # sideFromBlowOnly: the stick alone picks the far side, and a launch can't aim back through the launcher
	var cuts: bool = cutsOn()   # buildings.md section 8: at most aimMax buildings aimed, and one flight an arc for them
	var aimCone: float = float(data().knockBack.get("wall", {}).get("wallCone", 0.0))
	var coneFr = DirSwing.actualFrame(S)
	# The cone below never lets a building behind him through, so with the frame at rest (a building stands where the cone places it) only the side ahead is listed.
	var ahead: int = (1 if f > 0.0 else -1) if aimCone > 0.0 and not cuts and not memoOff and (S.frame == null or (is_same(coneFr, S.frame) and not S.swing.active)) else 0
	var all: Array = WorldBrunt.candidates(S, D, ahead)
	var cands: Array = all
	if cuts:
		cands = _capAimed(S, D, all)
	var walked: Array = DirWalk.wall(S, A, f) if (DirWalk.reachWalked() or cuts) else []   # the building he walked him to: B reaches for it too (walk.reachWalked, rule-of-cool-map row 2)
	if not walked.is_empty() and not cands.has(int(walked[0])) and (DirWalk.reachWalked() or all.has(int(walked[0]))):
		cands.append(int(walked[0]))   # (and the cap never drops it: with the cuts off it's in World's list, and aimed)
	var shared: Dictionary = _sharedAims(S, A, D, cands, force * (DirBrawl.freshMul(S, D, 4) if fresh or S.powerOn else 1.0), tierF, longOnly) if cuts else {}
	# The one cone (knockBack.wall.wallCone): Game Design's second ruling, every aimed send. It is measured from the blow's actual line at
	# contact, wherever a running swing has got to (Game Design, 2026-11-15): the plan may read a turned line (the swing's pick for this
	# launch, or the line a running swing ends on), so each building is placed in the frame as it is now. The pick's own turn is capped at
	# the cone (DirSwing._launchPick); the turn a running swing has still to make refuses nothing. No building in the cone: the launch
	# flies its own line.
	var coneSlope: float = _lineSlope(A, D)
	for bi in cands:
		if aimCone > 0.0 and not _inConeDeg(aimCone, _coneAt(S, D, bi, f, coneSlope, coneFr)):
			continue   # outside the blow's cone, in the ground plane: no smash into it and no send inside it (the background ricochet of Orb's ping-pong)
		var plan = shared[bi] if shared.has(bi) else WorldBrunt.aim(S, A, D, S.buildings[bi], force * (DirBrawl.freshMul(S, D, 4) if fresh or S.powerOn else 1.0), tierF, longOnly)   # fresh: the launcher's send into a building, x its freshness
		if plan != null and fwdOnly and float(plan.ux) * f < 0.0:
			plan = null
		var plan0 = plan   # (the inside aim reads the plan as aimed)
		plan = _byMeet(S, A, D, plan)   # rulings-2026-12-21 section 2: by what its arrival does (the meet on), or past another face (the walls on)
		if plan != null:
			hadBrunt = true
			plan.s = bruntScore(S, A, plan) + float(plan.get("meetW", 0.0))
			if tilt == 0 and not town.is_empty() and A.tier >= float(town.get("bruntFromTier", 99.0)):
				plan.s += float(town.get("bruntPrefer", 0.0))   # a building on the line, no stick held: preferred from this tier
			c.append(plan)
		var ip = _insideAim(S, A, D, S.buildings[bi], force * (DirBrawl.freshMul(S, D, 4) if fresh or S.powerOn else 1.0), tierF, longOnly, plan0)
		ip = _byMeet(S, A, D, ip)
		if ip != null and not (fwdOnly and float(ip.ux) * f < 0.0):
			hadBrunt = true
			ip.s = bruntScore(S, A, ip) + _insideScore(A) + float(ip.get("meetW", 0.0))
			if tilt == 0 and not town.is_empty() and A.tier >= float(town.get("bruntFromTier", 99.0)):
				ip.s += float(town.get("bruntPrefer", 0.0))
			c.append(ip)
	if roof and not longOnly and WorldBrunt.roofOn():
		_roofOffer(S, A, D, c, force * roofMul * (DirBrawl.freshMul(S, D, 4) if fresh or S.powerOn else 1.0), tierF, f, fwdOnly, aimCone, coneSlope, coneFr, roofBonus)   # a felled pack body only (DirHorde._send)
	for sign in [-1.0, 1.0]:
		if fwdOnly and sign * f < 0.0:
			continue
		# The nearest mountainside ahead, out to MOUNTAIN_REACH: near slopes give a short throw, far ones a long haul.
		var md: float = MOUNTAIN_STEP
		while md <= MOUNTAIN_REACH * SimPower.distScale():
			if WorldBiomes.biomeAt(D.x + sign * md) == "mountains":
				c.append({"name": "MOUNTAINSIDE", "ux": sign, "uy": 0.05, "s": 24.0, "land": D.x + sign * md})
				break
			md += MOUNTAIN_STEP
	if bon:
		_biomeCands(S, A, D, c, longOnly, fwdOnly, force * (DirBrawl.freshMul(S, D, 1) if fresh or S.powerOn else 1.0) * tierF, fresh)
	if not longOnly and not noKnock:
		c.append({"name": "KNOCK BACK", "ux": 0.0, "uy": 0.0, "s": float(data().knockBack.score)})   # "no launch": a scored outcome (it was NONE)
	if sends != "":
		# Combat's hook (alchemist-content.md): a piece that names where it sends the rival keeps only those candidates.
		var keep: Array = SENDS.get(sends, []) + ((biome().get("sends", {}).get(sends, []) as Array) if bon else [])   # biome on: its candidates join their kind
		c = c.filter(func(k): return k.name == "KNOCK BACK" or keep.has(k.name))
	if crater and not longOnly:
		c = c.filter(func(k): return k.name == "CRATER SLAM")   # the slam: the straight-down send, nothing else
	if tilt > 0:
		# The stick's tilt (1 up, then clockwise by eighths): only candidates within TILT_CONE of it compete. A tilt back
		# through the launcher is not a direction a launch can take (the turning throw is M0): it keeps its up or down part.
		var tx: float = [0.0, 0.7071, 1.0, 0.7071, 0.0, -0.7071, -1.0, -0.7071][tilt - 1]
		var ty: float = [1.0, 0.7071, 0.0, -0.7071, -1.0, -0.7071, 0.0, 0.7071][tilt - 1]
		if tx * f < 0.0:
			tx = 0.0
		if tx != 0.0 or ty != 0.0:
			var tl: float = SimDetMath.hypot(tx, ty)
			var cone: float = float(DirBrawl.la().get("aim", {}).get("bendCos", TILT_CONE)) if DirBrawl.anywhere() else TILT_CONE   # launch anywhere: the choreographer bends at most this inside the stick's kind
			var near: Array = c.filter(func(k): return k.name == "KNOCK BACK" or (k.ux * tx + k.uy * ty) / (tl * SimMathx.jmax(SimDetMath.hypot(k.ux, k.uy), 0.000001)) >= cone)
			if near.any(func(k): return k.name != "KNOCK BACK"):
				c = near
				for k in c:
					if k.has("brunt"):
						k.s += float(town.get("stickWins", 0.0))   # the player's stick is a vote that wins: a building on the side he leans to is taken when a plan to it exists
	if not thrown.is_empty() and not longOnly:
		var way: float = float(thrown[0])
		var wall: float = float(DirStick.cfg().fullSend.groundThrow.buildingBh) * BH
		c = c.filter(func(k): return k.has("brunt") and float(k.ux) * way > 0.0 and wallAhead(S, A, k, float(thrown[3]), way, coneSlope, coneFr) <= wall)   # a building close ahead that World's plan arrives at: into it, as without the throw
		if c.is_empty():
			c = [{"name": "DRIVE DOWN", "ux": float(thrown[1]) * way, "uy": float(thrown[2]), "s": 0.0, "throw": true}]
	var preferW: float = float(DirBrawl.la().get("fresh", {}).get("preferW", 0.0)) if DirBrawl.anywhere() else 0.0   # launch anywhere: a fresh kind is preferred
	var ci: int = 0
	var plain := DirPlainFight.on()   # the plain fight: no care or lived-in term, and no town gate (rulings-2026-12-18.md section 1)
	for k in c:
		if drawKey < 0:
			k.s += S.rng.range_(0.0, NOISE)
		else:
			k.s += NOISE * SimRng.keyed(int(S.game.seed), "launch.noise", drawKey * 4096 + ci)   # a keyed plan (the horde's): no draw from the match's stream
		ci += 1
		if preferW > 0.0 and k.name != "KNOCK BACK":
			k.s -= preferW * float(DirBrawl.freshMarks(S, D, DirBrawl.kindOfSend(k)))
		if k.name == "KNOCK BACK":
			# Holding back leaves the fight where it is: the same personality term, at the target's position.
			if not plain:
				k.s += (-A.care) * CARE_W * WorldStructures.livedNear(S, D.x, CARE_R, _lv if _gOn else null)
			continue
		if k.has("brunt"):
			# A brunt is scored by bruntScore; its flight is WorldBrunt's, so there is nothing to predict here.
			var br: Dictionary = k.brunt
			var lastb = S.buildings[br.chain[br.chain.size() - 1].b]
			k.land = lastb.x
			k.travel = absf(SimWrap.sdx(D.x, lastb.x))
			k.p = {"x": br.hit.x, "travel": k.travel, "water": false, "building": true, "t": br.hit.t}
			k.s += DirVisit.cost(S, D, br.hit.x)
			if k.name == S.dirS.lastLaunch:
				k.s -= REPEAT_1
			if k.name == S.dirS.lastLaunch2:
				k.s -= REPEAT_2
			continue
		var fm: float = (k.fm if k.has("fm") else 1.0) * (DirBrawl.freshMul(S, D, DirBrawl.kindOfSend(k)) if fresh else 1.0)   # fresh: each candidate x its own kind's freshness
		var fa: float = SimPower.fit(S, force, k.ux, k.uy)   # one energy model: what doLaunch will fly
		var fb: float = SimPower.fm(S, fm) * DirBrawl.planFresh(S, D, k)
		var p: Dictionary = predictFlight(S, D.x, D.y, WorldSlide.launchVX(k.ux, k.uy, fa * fb * tierF), k.uy * fa * fb * tierF, WorldSlide.launchTravel(k.ux, k.uy))
		var ds: float = SimPower.distScale()   # the plan's distances were written for x6 along the line
		var street: bool = false
		if k.name == "SMASH ACROSS" and inTown and not longOnly and float(town.get("haulTarget", 0.0)) > 0.0 and not k.has("arrive"):
			# A launch along a street stays in the street: the force is set (once, square-root rule) so the flight carries
			# him town.haulTarget and no further. It is kept while he still lands inside the settlement, town.haulMin on at
			# least; where the street does not run that far it is the long haul, below.
			var fmT: float = clampf(fm * sqrt(float(town.haulTarget) / SimMathx.jmax(p.travel, 1.0)), 0.05, HAUL_FM_MAX)
			var pT: Dictionary = p if S.powerOn else predictFlight(S, D.x, D.y, WorldSlide.launchVX(k.ux, k.uy, force * fmT * tierF), k.uy * force * fmT * tierF, WorldSlide.launchTravel(k.ux, k.uy))   # with the switch on no multiplier moves the flight: it's the one just read
			if pT.travel >= float(town.get("haulMin", 0.0)) * ds and not pT.water and (town.biomes as Array).has(WorldBiomes.biomeAt(pT.x)):
				street = true
				fm = fmT
				k.fm = fm
				k.street = true
				p = pT
		if k.name == "SMASH ACROSS" and not street and p.travel < HAUL_TARGET and not fresh and not k.has("arrive") and not S.powerOn:   # a launcher's length is its power's: no long-haul boost
			# The long haul: raise the force (once, square-root rule, capped) so the predicted flight reaches HAUL_TARGET.
			fm = SimMathx.jmin(HAUL_FM_MAX, fm * sqrt(HAUL_TARGET / SimMathx.jmax(p.travel, 1.0)))
			k.fm = fm
			p = predictFlight(S, D.x, D.y, WorldSlide.launchVX(k.ux, k.uy, force * fm * tierF), k.uy * force * fm * tierF, WorldSlide.launchTravel(k.ux, k.uy))
		if k.name == "SMASH ACROSS" and not street and p.travel < HAUL_MIN * ds and not longOnly and not k.has("arrive"):
			# SMASH ACROSS is the long haul or nothing: when it cannot carry the target HAUL_MIN, it is not offered.
			k.s -= HAUL_SHORT
		k.p = p
		var lx: float = k.land if k.has("land") else p.x
		k.travel = absf(SimWrap.sdx(D.x, lx)) if k.has("land") else p.travel
		var popL: float = 0.0 if plain else WorldStructures.livedNear(S, lx, CARE_R, _lv if _gOn else null)   # (plain: the predictor stops a flight at the first standing building, so distance and new ground need no town gate)
		if not plain:
			k.s += (-A.care) * CARE_W * popL
		k.s += DirVisit.cost(S, D, lx)
		# Distance and new ground only count when the landing is open ground: long hauls carry the fight to empty land.
		if popL <= OPEN_POP:
			k.s += DIST_W * SimMathx.jmin(k.travel, DIST_CAP * ds) / (DIST_UNIT * ds) * (float(town.get("distMul", 1.0)) if inTown else 1.0) * (float(biome().get("distMul", {}).get(WorldBiomes.fineNameAt(lx), 1.0)) if bon else 1.0)   # from a settlement the haul out is worth less; biome on: open country more, closed less
		var lb: String = WorldBiomes.biomeAt(lx)
		if lb != bio and lb != "ocean" and popL <= OPEN_POP and _newBiomeDue(S, town):
			k.s += NEW_BIOME_W
			k.newBiome = true
		if bon:
			k.s += _landTerms(S, k, lx, p)
		if p.water and not k.has("land") and not k.get("wetOk", false):
			k.s -= WATER_W
		if k.name == S.dirS.lastLaunch:
			k.s -= REPEAT_1
		if k.name == S.dirS.lastLaunch2:
			k.s -= REPEAT_2
		k.s += DirRally.variety(S, A, k)   # 23d 13: a rally's variety (0 outside one)
		k.s += DirOutside.joinScore(S, A, D, lx)   # 2v2: after a while apart, the way of the other fight scores
		k.s += DirSwing.landmarkFit(S, k)   # brief 3 (ring-any-angle section 16a): no target, and its flight fits a landmark's turn
	# Stable sort by score, highest first: an insertion sort keeps equal scores in candidate order.
	for i in range(1, c.size()):
		var key = c[i]
		var j: int = i - 1
		while j >= 0 and key.s - c[j].s > 0.0:
			c[j + 1] = c[j]
			j -= 1
		c[j + 1] = key
	if c[0].get("newBiome", false) and float(town.get("newBiomeEveryS", 0.0)) > 0.0:
		_sizeCraterT(S)
		if S.dirS.craterT.size() < S.fighters.size() + 1:
			S.dirS.craterT.resize(S.fighters.size() + 1)   # one more number after the slots' own: the match time the bonus was last paid
		S.dirS.craterT[S.fighters.size()] = S.T + 0.001   # the new-biome bonus was paid: not again for town.newBiomeEveryS
	# The pity counter: launches that had a building in reach and chose something else make the next brunt likelier.
	if hadBrunt:
		if c[0].name == "BUILDING SMASH":
			S.dirS.sinceBrunt = 0.0
			S.dirS.lastBrunt = float(c[0].brunt.b)
		else:
			S.dirS.sinceBrunt += 1.0
	_gEnd()
	return {"best": c[0], "top": c.slice(0, 3), "all": c}


static func _gBegin(S: SimState) -> void:
	if _gH.size() != SimConst.NC or _gStamp >= 1 << 30:
		_gH.resize(SimConst.NC)
		_gSeen.resize(SimConst.NC)
		_gSeen.fill(0)
		_tH.resize(SimConst.NC)
		_tSeen.resize(SimConst.NC)
		_tSeen.fill(0)
		_gStamp = 0
	_gStamp += 1
	_cP.clear()
	_cG.clear()
	_cL.clear()
	_lv.clear()
	_asks0 = SimField.asks
	_gOn = not memoOff
	if _gOn and S.frame != null:
		_low = int(SimField.data().get("farStride", 8))
		SimField.hold(S)   # nothing in the plan writes the frame, the records or the store


static func _gEnd() -> void:
	_gOn = false
	SimField.letGo()
	if readLog != null:
		readLog.append(SimField.asks - _asks0)


## WorldTerrain.groundY(S, x) at depth 0 in a far read: from the column memo while chooseLaunch runs, groundY itself otherwise.
static func _gy(S: SimState, x: float) -> float:
	if not _gOn:
		return WorldTerrain.groundY(S, x)
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var fi: float = floor(c)
	var f: float = c - fi
	var i: int = int(fi)
	if i < 0 or i >= SimConst.NC:
		return WorldTerrain.groundY(S, x)
	var j: int = (i + 1) % SimConst.NC
	if _gSeen[i] != _gStamp:
		_gH[i] = WorldTerrain.baseAt(S, i) + S.deform[i]
		if memoTaint != 0.0:
			_gH[i] += memoTaint
		_gSeen[i] = _gStamp
	if _gSeen[j] != _gStamp:
		_gH[j] = WorldTerrain.baseAt(S, j) + S.deform[j]
		if memoTaint != 0.0:
			_gH[j] += memoTaint
		_gSeen[j] = _gStamp
	var fa: float = _gH[i]
	return fa + (_gH[j] - fa) * f


## WorldWater.seaTop(S, x) in a far read: a column's one number, kept while chooseLaunch runs.
static func _seaTop(S: SimState, x: float) -> float:
	if not _gOn:
		return WorldWater.seaTop(S, x)
	var i: int = int(floor(SimWrap.wrap(x) / SimConst.COL)) % SimConst.NC
	if _tSeen[i] != _gStamp:
		_tH[i] = WorldWater.seaTop(S, x)
		_tSeen[i] = _gStamp
	return _tH[i]


## SimField's two bounds on a stretch's far ground and water (planetCeilAt: the planet's table, no read; groundCeilAt: read), each kept while chooseLaunch runs.
static func _ceilP(S: SimState, c: int) -> float:
	if not _gOn:
		return SimField.planetCeilAt(S, c)
	var v = _cP.get(c)
	if v == null:
		v = SimField.planetCeilAt(S, c)
		_cP[c] = v
	return v


static func _ceilG(S: SimState, c: int) -> float:
	if not _gOn:
		return SimField.groundCeilAt(S, c)
	var v = _cG.get(c)
	if v == null:
		v = SimField.groundCeilAt(S, c)
		_cG[c] = v
	return v


## The launch cuts (docs/design/buildings.md section 8; launch.json aimCuts, off), for one QA read of the city rows off and on:
##  - at most aimCuts.aimMax buildings aimed, the best by World's cheap score, at least one a side when each side has one;
##  - with oneFlight, one flight an arc a side for all of them (World's WorldBrunt.aimShared, when its grant is in).
## The cheap-score bound was dropped (Game Design, 2026-11-07): as a bound that can't change a pick it never fired.
static var _cutsForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on


static func setCutsForce(v: int) -> void:
	_cutsForce = v


static func cutsCfg() -> Dictionary:
	return data().get("aimCuts", {})


static func cutsOn() -> bool:
	return bool(cutsCfg().get("enabled", false)) if _cutsForce < 0 else _cutsForce == 1


## The buildings aimed: World's list cut to aimMax by the cheap score (World's own, WorldBrunt._cheap), ties by World's order, keeping
## at least one a side when each side has one. They're aimed in World's order. (A building he was walked to is added after the cap.)
static func _capAimed(S: SimState, D, cands: Array) -> Array:
	var n: int = int(cutsCfg().get("aimMax", 3))
	if cands.size() <= n:
		return cands
	var popRef: float = WorldStructures.buildingMassRef(S)
	var rows: Array = []
	for i in range(cands.size()):
		var b = S.buildings[cands[i]]
		rows.append([WorldBrunt._cheap(S, b, popRef), i, 0 if SimWrap.sdx(D.x, b.x) < 0.0 else 1])
	rows.sort_custom(func(p, q): return p[0] > q[0] or (p[0] == q[0] and p[1] < q[1]))
	var keep: Array = rows.slice(0, n)
	for sd in [0, 1]:
		if n >= 2 and not keep.any(func(r): return r[2] == sd):
			for r in rows:
				if r[2] == sd:
					keep[n - 1] = r   # the other side's best takes the last place
					break
	keep.sort_custom(func(p, q): return p[1] < q[1])
	var out: Array = []
	for r in keep:
		out.append(cands[r[1]])
	return out


## One flight an arc a side for all the buildings kept (World's aimShared, when its grant is in): {building: plan or null}. Empty
## without it, and each building is aimed alone as today.
static func _sharedAims(S: SimState, A, D, cands: Array, force: float, tierF: float, special: bool) -> Dictionary:
	if not bool(cutsCfg().get("oneFlight", true)):
		return {}
	var f := Callable(WorldBrunt, "aimShared")
	if not f.is_valid():
		return {}
	return f.call(S, A, D, cands, force, tierF, special)


## Biomes W3 (docs/combat/biomes.md section 3; data/combat/launch_biome.json): the eight candidates that use the ground,
## each offered only where its feature is, appended to c in a fixed order (the noise draws keep it). CLIFFSIDE is a long
## haul like MOUNTAINSIDE and is offered to a break or finisher launch too; the other seven are not. pf is the force the
## flight would get (the template's, the tier's and an across send's freshness), for SKIM ASHORE's skim prediction and
## PROP SMASH's aim; fresh marks a launch anywhere's send, which PROP SMASH does not aim.
static func _biomeCands(S: SimState, A, D, c: Array, longOnly: bool, fwdOnly: bool, pf: float, fresh: bool = false) -> void:
	SimField.far()
	_biomeCandsRead(S, A, D, c, longOnly, fwdOnly, pf, fresh)
	SimField.near()


static func _biomeCandsRead(S: SimState, A, D, c: Array, longOnly: bool, fwdOnly: bool, pf: float, fresh: bool = false) -> void:
	var cd: Dictionary = biome().get("candidates", {})
	var pers: String = _persOf(A)   # city-ai: "" with plain_fight on
	var f: float = A.face
	var g: float = _gy(S, D.x)
	var alt: float = D.y - g
	var q: Dictionary = cd.get("CLIFFSIDE", {})
	if not q.is_empty():
		for sign in [-1.0, 1.0]:
			if fwdOnly and sign * f < 0.0:
				continue
			var face = _cliff(S, D.x, sign, q.probe)
			if face != null and WorldBiomes.biomeAt(face.x) != "mountains":   # a face inside the mountains is MOUNTAINSIDE's
				c.append(_bc(q, "CLIFFSIDE", sign, float(q.uy), pers, minf(face.rise / BH * float(q.perRiseBh), float(q.riseCap)), {"land": face.x, "rise": face.rise}))
	if longOnly:
		return
	var sea: bool = WorldTerrain.seaAt(S, D.x)
	var look: String = WorldContact.lookAt(S, D.x)
	q = cd.get("ICE SKID", {})
	if not q.is_empty() and not sea and look == "ice" and alt <= float(q.onIceBh) * BH:
		c.append(_bc(q, "ICE SKID", f, float(q.uy), pers, 0.0, {"fm": float(q.force)}))
	q = cd.get("MARSH SWALLOW", {})
	if not q.is_empty() and not sea and look == "mud" and alt <= float(q.maxAltBh) * BH and WorldWater.burialOK(S, D.x):   # Game Design rulings 2026-10-30 row 12: not where he can't be swallowed
		c.append(_bc(q, "MARSH SWALLOW", float(q.ux) * f, float(q.uy), pers, 0.0, {"embed": float(q.embedMul)}))
	q = cd.get("TREE LINE", {})
	if not q.is_empty():
		var n: int = 0
		var reach: float = float(q.reachBh) * BH
		for t in S.trees:
			if not t.alive:
				continue
			var d: float = SimWrap.sdx(D.x, t.x) * f
			if d >= 0.0 and d <= reach and D.y - _gy(S, t.x) < t.h:   # a standing trunk the low line passes through
				n += 1
		if n >= int(q.minTrees):
			n = mini(n, int(q.maxTrees))
			c.append(_bc(q, "TREE LINE", f, float(q.uy), pers, float(q.perTree) * float(n), {"trees": n, "treeBrake": float(q.brakePerTree)}))
	q = cd.get("SKIM ASHORE", {})
	if not q.is_empty() and sea:
		var sk = _skimAshore(S, D.x, D.y, WorldSlide.launchVX(f, float(q.uy), pf), float(q.uy) * pf, int(q.maxSkims), float(q.landBh) * BH)
		if sk != null:
			c.append(_bc(q, "SKIM ASHORE", f, float(q.uy), pers, 0.0, {"land": sk.x, "skims": sk.n}))
	q = cd.get("DOWNHILL", {})
	if not q.is_empty() and not sea:
		var lowX: float = D.x
		var low: float = g
		var run: float = float(q.dropRunBh) * BH
		var d: float = SimConst.COL
		while d <= run:
			var gy: float = _gy(S, D.x + f * d)
			if gy < low:
				low = gy
				lowX = D.x + f * d
			d += SimConst.COL
		var drop: float = g - low
		if drop >= float(q.minDropBh) * BH and not WorldTerrain.seaAt(S, lowX) and (q.surfaces as Array).has(WorldContact.lookAt(S, D.x + f * 0.5 * absf(SimWrap.sdx(D.x, lowX)))):
			c.append(_bc(q, "DOWNHILL", f, float(q.uy), pers, minf(drop / BH * float(q.perDropBh), float(q.dropCap)), {"drop": drop}))
	var vq: Dictionary = cd.get("VENT LIFT", {})
	var pq: Dictionary = cd.get("PROP SMASH", {})
	if (vq.is_empty() and pq.is_empty()) or not WorldGround.live():
		return
	var preach: float = float(pq.get("reachBh", 0.0)) * BH
	var vent: float = float(vq.get("withinBh", 0.0)) * BH
	var near: Array = _propsNear(S, D.x - (vent if f > 0.0 else maxf(vent, preach)), D.x + (maxf(vent, preach) if f > 0.0 else vent))   # PROP SMASH looks only ahead
	if not vq.is_empty():
		for p in near:
			if String(p.kind) == "vent" and absf(SimWrap.sdx(D.x, p.x)) <= float(vq.withinBh) * BH:
				var up: Dictionary = data().uppercut
				var onUp: float = (10.0 + (12.0 if alt < 120.0 else 0.0)) if bool(vq.get("onUppercut", false)) else 0.0   # UPPERCUT's own score there, the vent's on top
				c.append(_bc(vq, "VENT LIFT", float(up.ux) * f, float(up.uy) * float(vq.liftMul), pers, onUp, {"vent": p.x}))

				break
	if not pq.is_empty():
		# PROP SMASH is aimed as BUILDING SMASH is (World's W6 finding: a plan whose flight stopped short of its prop, or
		# passed over a low one): the first force of the row's aimFm, the row's own first, whose flight breaks a prop on
		# the line ahead. A launch anywhere's send keeps its own force (its length is its power's, as with the long haul).
		var props: Array = _propTargets(S, D, near, pq.props, f, preach)
		if not props.is_empty():
			for fm in ([1.0] if fresh else pq.get("aimFm", [1.0])):
				var hit: int = _propFlight(S, A, D, f, float(pq.uy), pf * float(fm), props)
				if hit >= 0:
					c.append(_bc(pq, "PROP SMASH", f, float(pq.uy), pers, 0.0, {"land": props[hit].x, "prop": props[hit].kind, "fm": float(fm)}))
					break


## PROP SMASH's targets on the line ahead of D (direction f) within reach: [{"d", "x", "col", "kind", "top"}], nearest
## first, one a column. A column's target is the prop WorldContact._smashProp breaks there (WorldGround.smashIn of the
## column's props), and top is its height above the ground; a column whose props World does not smash has none.
static func _propTargets(S: SimState, D, near: Array, kinds: Array, f: float, reach: float) -> Array:
	var out: Array = []
	for p in near:
		var d: float = SimWrap.sdx(D.x, p.x) * f
		if not kinds.has(String(p.kind)) or d < 0.0 or d > reach or out.any(func(q): return int(q.col) == int(p.col)):
			continue
		var here: Array = []
		for q in near:   # near is cut at column edges, so it holds the whole column
			if int(q.col) == int(p.col):
				here.append(q)
		var pick: int = WorldGround.smashIn(here)
		if pick < 0:
			continue
		var t: Dictionary = {"d": d, "x": float(p.x), "col": int(p.col), "kind": String(p.kind), "top": float(here[pick].size) * WorldGround.BH}
		var i: int = out.size()
		while i > 0 and float(out[i - 1].d) > d:
			i -= 1
		out.insert(i, t)
	return out


## The prop a send of (ux, uy) at force F breaks, as World's flight would play it: an index into props
## (_propTargets), or -1 when the journey ends first. The body is the one doLaunch and WorldContact.toBody make, and
## each tick is the runtime's (WorldContact.stepFighter): moveAir, the path's prop test, groundPhase in the air;
## stepContact, then the test, in a skid or tumble. The test is _smashProp's: the prop within PROP_STOP of the tick's
## path ahead, and he lower than its top (over it, it stands, and a later tick may still meet it). Reads only. Like
## WorldContact.journey it reads the ground as it is now, not as the flight changes it (a landing's crater, a skid's
## trench, the rubble of what it breaks). rec (tools only): when an Array, it gets his [x, y] at the end of each tick.
static func _propFlight(S: SimState, A, D, ux: float, uy: float, F: float, props: Array, rec = null) -> int:
	var tv: float = WorldSlide.launchTravel(ux, uy)
	var b: WorldContact.Body = WorldContact.launchBody(D.x, D.y, ux * F * tv, uy * F, tv, A.tier, D.y < WorldWater.seaTop(S, D.x), D.z)
	b.dir = 1.0 if ux >= 0.0 else -1.0
	b.wetT = int(D.wetT)
	b.slideD = float(D.slideD)
	b.embedOK = S.T - D.embedCool >= WorldContact.K_EMB_COOL
	var ev: Array = []
	var bound: float = float(props[props.size() - 1].d) + WorldContact.PROP_STOP + 1.0 if not props.is_empty() else 0.0   # props are sorted nearest first (_propTargets); tools fly the whole journey
	var dt: float = SimConst.DT
	var f: float = b.dir   # the way the props are sorted along
	# High over the ground there's nothing to meet but the props: his steps are run in one go (WorldContact.glide) while he's above all the ground and water of this stretch
	# and the next (SimField's bound, as predictFlight asks it), up to the furthest prop or the next one's reach. Not where the bound can't say (depth, a flooded hole).
	var high: bool = rec == null and _gOn and S.frame != null and not S.depthOn and not (WorldFill.floodOn() and S.storeN > 0) and SimField._far > 0
	var t: int = 0
	while t < WorldContact.TICK_CAP:
		if rec == null and b.mode == WorldContact.AIR and SimWrap.sdx(D.x, b.x) * b.dir > bound:
			return -1   # in the air past the furthest prop: Performance's cut of the launch tick (docs/perf/swing-tick-recut-2026-10-31.md)
		if high and b.mode == WorldContact.AIR and not b.wet:
			var ran: int = WorldContact.glide(b, dt, _clearOver(S, b), _freeRun(b, D, props, bound), WorldContact.TICK_CAP - t)
			if ran > 0:
				t += ran
				continue
		t += 1
		var x0: float = b.x
		var hit: int = -1
		if b.mode == WorldContact.AIR:
			WorldContact.moveAir(S, b, dt, ev)
			if not b.done:
				hit = _propOnPath(S, b, x0, 1.0 if b.vx >= 0.0 else -1.0, props, f)
				if hit < 0 and (not high or b.y <= _gy(S, b.x) or b.y > SimConst.CEILING):   # (high: the ground as groundPhase reads it)
					WorldContact.groundPhase(S, b, ev)
		else:
			WorldContact.stepContact(S, b, dt, ev)
			if b.dxStep != 0.0:
				hit = _propOnPath(S, b, x0, b.dir, props, f)
		if rec != null:
			rec.append([b.x, b.y])
		if hit >= 0 or b.done:
			return hit
		ev.clear()
	return -1


static var _low: int = 8   # the stretch _clearOver bounds, in columns: SimField's stride (swing.json farStride), read as each plan begins


## No ground or water is higher than this from b to the far end of the next stretch on his way (a thousandth over SimField's bound).
static func _clearOver(S: SimState, b: WorldContact.Body) -> float:
	var q: int = int(b.x / SimConst.COL) / _low
	return maxf(_ceilLow(S, q), _ceilLow(S, q + (1 if b.vx >= 0.0 else -1))) + 0.001


## How far b may go before anything but the ground and the water can matter: to the far end of the next stretch (_clearOver's), the reach of the next prop on his way, or the furthest prop.
static func _freeRun(b: WorldContact.Body, D, props: Array, bound: float) -> float:
	var dir: float = 1.0 if b.vx >= 0.0 else -1.0
	var side: float = float(_low) * SimConst.COL
	var at: float = b.x - floor(b.x / side) * side
	var free: float = (2.0 * side - at if dir > 0.0 else side + at) - 1.0
	if dir == b.dir:
		free = minf(free, bound - SimWrap.sdx(D.x, b.x) * dir - 1.0)
	for p in props:
		var d: float = SimWrap.sdx(b.x, float(p.x)) * dir
		if d >= -1.0:
			free = minf(free, d - WorldContact.PROP_STOP - 1.0)
	return free


## SimField.groundCeilAt of stretch q of _low columns, kept while chooseLaunch runs.
static func _ceilLow(S: SimState, q: int) -> float:
	q = posmod(q, SimConst.NC / _low)
	var v = _cL.get(q)
	if v == null:
		v = SimField.groundCeilAt(S, q * _low, _low)
		_cL[q] = v
	return v


## The first of props on a tick's path from x0 to b.x (direction dir) that _smashProp would break: within PROP_STOP
## ahead of where the tick leaves him, and he lower than its top. -1 when none.
## f: the way props are sorted along (nearest first), 0 when not said: going that way, only those near the tick's path are asked.
static func _propOnPath(S: SimState, b: WorldContact.Body, x0: float, dir: float, props: Array, f: float = 0.0) -> int:
	SimField.far()
	var r: int = _propOnPathRead(S, b, x0, dir, props, f)
	SimField.near()
	return r


static func _propOnPathRead(S: SimState, b: WorldContact.Body, x0: float, dir: float, props: Array, f: float = 0.0) -> int:
	var run: float = SimWrap.sdx(x0, b.x) * dir
	if run <= 0.0 or props.is_empty():
		return -1
	var sorted: bool = f == dir and not memoOff
	var to0: float = SimWrap.sdx(x0, float(props[0].x)) * dir - float(props[0].d) if sorted else 0.0   # the others' way ahead is the first's and the gap between their places, to far under a unit
	for i in range(props.size()):
		if sorted:
			var near: float = to0 + float(props[i].d)
			if near < -1.0:
				continue
			if near > run + WorldContact.PROP_STOP + 1.0:
				break
		var d: float = SimWrap.sdx(x0, float(props[i].x)) * dir
		if d >= 0.0 and d <= run + WorldContact.PROP_STOP and b.y - _gy(S, float(props[i].x)) < float(props[i].top):
			return i
	return -1


## A biome candidate: its name, direction and score (the row's score, its personality's flavour and extra), plus fields.
static func _bc(q: Dictionary, nm: String, ux: float, uy: float, pers: String, extra: float, more: Dictionary) -> Dictionary:
	var k: Dictionary = {"name": nm, "ux": ux, "uy": uy, "s": float(q.score) + extra + (float(q.get(pers, 0.0)) if pers != "" else 0.0), "bio": true}
	k.merge(more, true)
	return k


## CLIFFSIDE's probe: walking from x0 along sign in strides of stepBh out to reachBh, the first stride whose ground rises
## minRiseBh is searched column by column for a face: a run of columns steeper than minTan rising minRiseBh or more in all.
## Returns {"x": the face's foot, "rise": its height} or null. Found from the heights, never from a biome name.
static func _cliff(S: SimState, x0: float, sign: float, pr: Dictionary):
	SimField.far()
	var r = _cliffRead(S, x0, sign, pr)
	SimField.near()
	return r


static func _cliffRead(S: SimState, x0: float, sign: float, pr: Dictionary):
	var step: float = float(pr.stepBh) * BH
	var reach: float = float(pr.reachBh) * BH
	var minRise: float = float(pr.minRiseBh) * BH
	var tn: float = float(pr.minTan) * SimConst.COL
	var d: float = 0.0
	var g0: float = _gy(S, x0)
	while d < reach:
		var d1: float = minf(d + step, reach)
		var g1: float = _gy(S, x0 + sign * d1)
		if g1 - g0 >= minRise:
			var e: float = d
			var gp: float = _gy(S, x0 + sign * e)
			var foot: float = -1.0
			var rise: float = 0.0
			while e < d1 + step:
				var gn: float = _gy(S, x0 + sign * (e + SimConst.COL))
				if gn - gp >= tn:
					if foot < 0.0:
						foot = e
					rise += gn - gp
				else:
					if foot >= 0.0 and rise >= minRise:
						break
					foot = -1.0
					rise = 0.0
				gp = gn
				e += SimConst.COL
			if foot >= 0.0 and rise >= minRise and not WorldTerrain.seaAt(S, x0 + sign * foot):
				return {"x": SimWrap.wrap(x0 + sign * foot), "rise": rise}
		g0 = g1
		d = d1
	return null


## SKIM ASHORE's prediction: the free flight of predictFlight with contact.json's water skim (WorldContact.moveAir's rule:
## a fast, flat entry bounces off the sea's top, lifted and slowed). Returns {"x": where he first touches dry ground,
## "n": the skims} when that is within reach of x0 after at most maxSk skims, else null (he goes in, or never lands).
static func _skimAshore(S: SimState, x0: float, y0: float, vx0: float, vy0: float, maxSk: int, reach: float):
	SimField.far()
	var r = _skimAshoreRead(S, x0, y0, vx0, vy0, maxSk, reach)
	SimField.near()
	return r


static func _skimAshoreRead(S: SimState, x0: float, y0: float, vx0: float, vy0: float, maxSk: int, reach: float):
	var w: Dictionary = WorldContact.data().get("water", {})
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	var travel: float = 0.0
	var n: int = 0
	var wet: bool = y < WorldWater.seaTop(S, x)
	for i in range(PREDICT_STEPS):
		vy -= 1000.0 * dt
		vx *= kAir
		x = SimWrap.wrap(x + vx * dt)
		travel += absf(vx * dt)
		y += vy * dt
		if travel > reach:
			return null
		var top: float = WorldWater.seaTop(S, x)
		if y < top and not wet:
			var sp: float = SimDetMath.hypot(vx, vy)
			if vy < 0.0 and sp > float(w.get("skimMinSpeed", 500.0)) and -vy < absf(vx) * float(w.get("skimMaxTan", 0.6)) and n < maxSk:
				n += 1
				y = top
				vy = -vy * float(w.get("skimLift", 0.65))
				vx *= float(w.get("skimKeep", 0.85))
			else:
				return null   # he goes in
		wet = y < top
		if y <= _gy(S, x) and not WorldTerrain.seaAt(S, x):
			return {"x": x, "n": n}
	return null


## World's set dressing between x0 and x1 on a gen 2 planet: the match's props as the sim owns them (WorldGround.matchProps,
## keyed by the planet's seed, the same draw the renderer lays), less the props a launch has broken (brokenProps):
## [{"x", "kind", "size", "col"}]. Empty on any other world. It is matchProps to the prop, from the column memo (see _pmCol);
## director_check's props test holds the two together.
static func _propsNear(S: SimState, x0: float, x1: float) -> Array:
	if memoOff or _treesMatter():
		return WorldGround.matchProps(S, x0, x1, brokenProps(S))
	var fc: PackedByteArray = WorldBiomes.fineCols
	var n: int = fc.size()
	if n == 0 or S.base.size() != n or not S.planetRing.has("seed"):
		return []
	var pc: PackedByteArray = WorldBiomes.planetCols
	var lakes: Array = S.planetRing.get("lakes", [])
	var seed: int = int(S.planetRing.seed)
	var key: Array = [seed, n, WorldGround.K_PROVISIONAL]
	if key != _pmKey or S.base != _pmBase or fc != _pmFine or pc != _pmPlanet or lakes != _pmLakes:
		_pmKey = key
		_pmBase = S.base.duplicate()
		_pmFine = fc.duplicate()
		_pmPlanet = pc.duplicate()
		_pmLakes = lakes.duplicate(true)
		_pmCol = []
		_pmCol.resize(n)
	# matchProps' span: by columns, split at the seam, the whole ring once at most
	var i0: int = int(floor(x0 / SimConst.COL))
	var i1: int = int(floor(x1 / SimConst.COL)) + 1
	var parts: Array = [[0, n]]
	if i1 - i0 < n:
		var a: int = posmod(i0, n)
		var b: int = posmod(i1, n)
		parts = [[a, b]] if a < b else [[a, n], [0, b]]
	var laid: Array = []
	for part in parts:
		var c: int = maxi(int(part[0]), 0)
		var hi: int = mini(int(part[1]), n)
		while c < hi:
			if _pmCol[c] == null:   # lay the run of columns not laid yet, in one call, and file each prop under its column
				var e: int = c + 1
				while e < hi and _pmCol[e] == null:
					e += 1
				for k in range(c, e):
					_pmCol[k] = []
				for p in WorldGround.propsIn(fc, pc, S.base, seed, c, e, S.trees, lakes):
					(_pmCol[int(p.col)] as Array).append(p)
			laid.append_array(_pmCol[c])
			c += 1
	var broken: PackedInt32Array = brokenProps(S)
	if broken.is_empty():
		return laid
	var lost: Dictionary = {}   # matchProps' rule: a broken column loses its biggest smashable prop (smashIn), and only that one
	for bc in broken:
		var here: Array = []
		for q in range(laid.size()):
			if int(laid[q].col) == int(bc):
				here.append(q)
		var pick: int = WorldGround.smashIn(here.map(func(q): return laid[q]))
		if pick >= 0:
			lost[here[pick]] = true
	var out: Array = []
	for q in range(laid.size()):
		if not lost.has(q):
			out.append(laid[q])
	return out


## Whether World lays any prop by the ring's trees: a row with a gap (WorldGround._loneStands) that it lays, provisional rows
## only with provisionalProps on. Then _propsNear is matchProps itself. With World's rows today it never is: both gap rows (the
## lone trees) are provisional and provisionalProps is off.
static func _treesMatter() -> bool:
	WorldGround.smashIn([])   # World's rows are loaded
	var d: Dictionary = WorldGround._d
	if not is_same(d, _tmD) or WorldGround.K_PROVISIONAL != _tmProv:
		_tmD = d
		_tmProv = WorldGround.K_PROVISIONAL
		_tmOn = false
		for g in d.get("grounds", []):
			for p in (g as Dictionary).get("props", []):
				if (p as Dictionary).has("gap") and (_tmProv or not bool(p.get("provisional", false))):
					_tmOn = true
	return _tmOn


## The landing's biome terms on a candidate k landing at lx (p its predicted flight): the surface's row by the kind of
## send (sand and rubble only with touchBuilt), its soft factor on the plan, and ICE SKID's end bonus (a lead of water,
## where the water penalty is waived, or a berg).
static func _landTerms(S: SimState, k: Dictionary, lx: float, p: Dictionary) -> float:
	var b: Dictionary = biome()
	var s: float = 0.0
	var look: String = WorldContact.lookAt(S, lx)
	var row = b.get("surfaceLand", {}).get(look, null)
	if row is Dictionary and (bool(b.get("touchBuilt", false)) or (look != "sand" and look != "rubble")):
		s += float(row.get(sendKind(String(k.name)), 0.0))
		if row.has("soft"):
			k.soft = float(row.soft)
	if String(k.name) == "ICE SKID":
		var eb: Dictionary = b.candidates["ICE SKID"].get("endBonus", {})
		if bool(p.get("water", false)):
			s += float(eb.get("water", 0.0))
			k.wetOk = true
		elif WorldGround.live():
			for pr in _propsNear(S, float(p.x) - BH, float(p.x) + BH):
				if String(pr.kind) == "berg":
					s += float(eb.get("berg", 0.0))
					break
	return s


## Game Design's rulings-2026-12-21.md section 2, points 2 and 3: a building smash planned by what its arrival does. The flight is walked
## along its own arc (_smashFace) to the first building's face it meets, against the footprints as drawn. With the meet on (S.meetOn), it's
## planned only when SimMeet.decide, at that face and the speed it will really have there (the share it flies at), says through, embed or a
## bounce above the floor, whichever building that is; its score gets launch.json meetPlan's weight for that outcome (plan.meetW). A plain
## stop, a glance, or a flight that comes down on a roof or meets nothing is never planned. With the walls on and the meet off, a smash with
## another building in its way is skipped. Neither on, or a plan that isn't a brunt: as it was.
static func _byMeet(S: SimState, A, D, plan):
	if plan == null or not (S.meetOn or S.wallsOn) or not (plan is Dictionary) or not plan.has("brunt"):
		return plan
	var m: Dictionary = _smashFace(S, D, plan)
	if not S.meetOn:
		return null if not m.is_empty() and int(m.b) != int(plan.brunt.b) and bool(m.before) else plan
	if m.is_empty() or bool(m.roof):
		return null
	var d: Dictionary = SimMeet.decide(S, D, S.buildings[int(m.b)], float(m.y), float(m.vi), float(m.vp), A)
	var w: Dictionary = data().get("meetPlan", {})
	if not w.has(String(d.outcome)):
		return null
	plan.meetW = float(w[String(d.outcome)])
	plan.meet = String(d.outcome)
	return plan


const SMASH_STEPS: int = 8   # the arc to the plan's hit, in this many straight pieces (and two more past it: the hit is on the plan's own line, the footprint may be turned)


## The first building D's flight meets on this plan, by the launch's own law (1,000 of gravity, 0.55 of drag a second: SimFighter.stepLaunched)
## through the plan's hit: {"b", "y", "vi" (its speed into the face), "vp" (in the face's plane), "roof" (it comes down on a roof), "before"
## (short of the plan's hit)}, split as the flight splits it (WorldBrunt._checkMeet); {} when it meets none. A barred landmark is passed.
static func _smashFace(S: SimState, D, plan: Dictionary) -> Dictionary:
	var hit: Dictionary = plan.brunt.hit
	var T: float = maxf(float(hit.t), SimConst.DT)
	var trav: float = maxf(WorldSlide.launchTravel(float(plan.ux), float(plan.uy)), 1.0e-9)
	var span: float = SimWrap.sdx(D.x, float(hit.x))
	var vy0: float = float(hit.vy) + 1000.0 * T
	var off: float = float(hit.y) - (D.y + vy0 * T - 500.0 * T * T)   # (pinned to the hit: the step's own sums differ by a hair)
	var whole: float = maxf(1.0 - SimDetMath.pow(0.55, T), 1.0e-9)
	var body: Array = WorldLanes.body()
	var z0: float = D.z if S.depthOn else 0.0
	var z1: float = float(plan.brunt.z1)
	var aimD: float = maxf(float(plan.brunt.aimD), 1.0)
	var x: float = D.x
	var y: float = D.y
	var z: float = z0
	for q in range(1, SMASH_STEPS + 3):
		var t: float = T * float(q) / float(SMASH_STEPS)
		var nx: float = SimWrap.wrap(D.x + span * (1.0 - SimDetMath.pow(0.55, t)) / whole)
		var ny: float = D.y + vy0 * t - 500.0 * t * t + off * t / T
		var nz: float = WorldBrunt.zAt(D.x, z0, z1, aimD, nx)   # (an aimed flight drifts in depth to its building's near face)
		var list: Array = WorldStructures.along(S, x, nx, float(body[0]) + 64.0)
		list = list.filter(func(i): return not WorldSettle.noTarget(S.buildings[i].landmark))
		if not list.is_empty():
			var hr: Dictionary = WorldStructures.sweep(S, list, x, y, z, nx, ny, nz, float(body[0]), float(body[1]), float(body[2]), true)
			if hr.hit and String(hr.face) != "bottom":
				var at: float = T * (float(q - 1) + float(hr.t)) / float(SMASH_STEPS)
				var vx: float = absf(float(hit.vx)) / trav * SimDetMath.pow(0.55, at - T) * SimMathx.jsign(span)
				var vy: float = float(hit.vy) + 1000.0 * (T - at)
				var ax: float = float(hr.get("nx", 0.0))
				var az: float = float(hr.get("nz", 0.0))
				var al: float = sqrt(ax * ax + az * az)
				ax = ax / al if al > 0.0 else (-1.0 if vx > 0.0 else 1.0)
				az = az / al if al > 0.0 else 0.0
				var dn: float = vx * ax
				var px: float = vx - dn * ax
				var pz: float = -dn * az
				return {"b": int(hr.b), "y": float(hr.y), "vi": maxf(0.0, -dn), "vp": sqrt(px * px + vy * vy + pz * pz), "roof": String(hr.face) == "top", "before": q <= SMASH_STEPS}
		x = nx
		y = ny
		z = nz
	return {}


## The score of a BUILDING SMASH candidate (docs/world/b2-plan.md section 4): a base, the launcher's tier, personality (who
## is in the building and, for a fighter who feeds on collateral, how tall it is), drama on top (capped: personality decides
## which building, drama decides among near equals), the pity counter, a repeat penalty, and a penalty for a chain that would
## exceed the casualty budget the runtime will enforce.
## The interior aim (launch.json interiorAim; World's finding, camera-intent.md section 5): with it on and World's interior
## chain on, a send into b aimed inside the chain's gate (WorldBrunt.aimInside over interiorAim.uy), when the low aim
## (low, aim's plan or null) would not start the chain itself. Null otherwise, and always with it off.
static func _insideAim(S: SimState, A, D, b, force: float, tierF: float, special: bool, low):
	var ia: Dictionary = data().get("interiorAim", {})
	if not bool(ia.get("enabled", false)) or not WorldInterior.on(S):
		return null
	if low != null and bool(low.brunt.hit.get("ok", false)) and WorldInterior.fits(S, b, float(low.brunt.hit.vx) / WorldSlide.launchTravel(float(low.ux), float(low.uy)), float(low.brunt.hit.vy)):
		return null   # the low aim already starts it
	var ai := Callable(WorldBrunt, "aimInside")
	if not ai.is_valid():
		return null   # World's grant is not in
	return ai.call(S, A, D, b, force, tierF, special, ia.uy)


## What a send inside a tower is worth to him (interiorAim.score): by his care's sign, or his role at care 0 (hero;
## villain or rival), as the AI's launcher aim reads it. The Anti-hero seeks the chain; the hero avoids it.
static func _insideScore(A) -> float:
	var sc: Dictionary = data().get("interiorAim", {}).get("score", {})
	return float(sc.get(_persOf(A), 0.0))   # city-ai: _persOf is "" with plain_fight on


## His personality for a flavour score: by his care's sign, or his role at care 0 (hero; villain or rival); "" for none.
static func _persOf(A) -> String:   # city-ai: "" with plain_fight on (its first lines)
	if DirPlainFight.on():
		return ""   # the plain fight: no personality, so no flavour, inside score or lean share
	var pers: String = "hero" if A.care > 0.0 else ("villain" if A.care < 0.0 else "")
	if pers == "":
		var dd = FighterData.def(A.id)
		var role: String = String(dd.get("role", "")) if dd is Dictionary else ""
		pers = "hero" if role == "hero" else ("villain" if (role == "villain" or role == "rival") else "")
	return pers


## ROOF SMASH (Game Design's rulings 2026-12-11 section 1; World's WorldBrunt.roofCandidates and aimDown): a felled pack body sent down into a house
## roof below him. World's houses, each inside the blow's cone and never back through the launcher (as BUILDING SMASH), in care's order: a fighter
## who cares takes the least lived-in first, one who doesn't the most, else the nearest; the first with a plan is the one candidate, scored as a
## brunt plus the horde's roof bonus. Only DirHorde._send asks (roof true): a fight's launch never sees it.
## roofWhy says how far the best house got (Game Design's rulings 2026-12-11 section 4's breakdown, in the order a house is tried): "no house in reach",
## "no house ahead" (each behind the launcher), "outside the cone", "no arc plan" (World's aimDown found none), or "offered". With roofDry (the horde's
## read of a closed ration, tests and reads only) it reads the same and offers nothing.
static var roofWhy: String = ""
static var roofDry: bool = false
static var roofConeLogOn: bool = false   # tests and reads only: each house a roof send's cone turned away or let in by the row's allowance, and the offered one
static var roofConeLog: Array = []       # [its row, its centre's depth off the blow's line, off (to its footprint), along, let in by the allowance]
static var roofLast: Array = []          # the offered house's [row, centre depth, off, along], with roofConeLogOn


## The nearest row's allowance (Game Design's rulings 2026-12-11 section 6; launch.json roofRow): a roof send may take a house whose centre is
## within roofRow.depthMax of the blow's line in depth (row 1 stands about 440 to 490 off, row 2 about 1,450) and bent at most roofRow.coneDeg
## in plan, measured as the cone is. Every other send, and every house past it, keeps knockBack.wall.wallCone.
static func _roofRow(at: PackedFloat64Array) -> bool:
	var r: Dictionary = data().get("roofRow", {})
	return bool(r.get("enabled", false)) and at[3] <= float(r.depthMax) and _inConeDeg(float(r.coneDeg), at)
static func _roofOffer(S: SimState, A, D, c: Array, force: float, tierF: float, f: float, fwdOnly: bool, aimCone: float, coneSlope: float, coneFr, bonus: float) -> void:
	var keep: Array = []
	var i: int = 0
	var cands: Array = WorldBrunt.roofCandidates(S, D, A)   # with the sender: World's box (roof.json capBelowBh, capAsideBh; Game Design's rulings 2026-12-11 section 8a)
	var stage: int = 0 if cands.is_empty() else 1   # 1 no house ahead, 2 outside the cone, 3 no arc plan, 4 offered
	for bi in cands:
		var b = S.buildings[bi]
		if fwdOnly and SimWrap.sdx(D.x, b.x) * f < 0.0:
			continue
		stage = maxi(stage, 2)
		var at: PackedFloat64Array = _coneAt(S, D, bi, f, coneSlope, coneFr) if aimCone > 0.0 else PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
		if aimCone > 0.0 and not _inConeDeg(aimCone, at):
			var row: bool = _roofRow(at)   # Game Design's rulings 2026-12-11 section 6: the nearest row's allowance, a roof send only
			if roofConeLogOn:
				roofConeLog.append([float(b.row), at[3], at[1], at[0], row])
			if not row:
				continue
		stage = 3
		var key: float = 0.0   # the plain fight: World's order, whoever sends
		if not DirPlainFight.on():
			var lived: float = WorldCollateral.livedMass(S, b)
			key = lived if A.care > 0.0 else (-lived if A.care < 0.0 else 0.0)
		keep.append([key, i, bi, at])
		i += 1
	keep.sort_custom(func(p, q): return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
	for e in keep:
		var plan = WorldBrunt.aimDown(S, A, D, S.buildings[int(e[2])], force, tierF)
		if plan != null:
			roofWhy = "offered"
			if roofConeLogOn:
				var ea: PackedFloat64Array = e[3]
				roofLast = [float(S.buildings[int(e[2])].row), ea[3], ea[1], ea[0]]
			if roofDry:
				return
			plan.s = bruntScore(S, A, plan) + bonus
			c.append(plan)
			return
	roofWhy = ["no house in reach", "no house ahead", "outside the cone", "no arc plan"][stage]


static func bruntScore(S: SimState, A, plan: Dictionary) -> float:
	var chain: Array = plan.brunt.chain
	var pers: float = 0.0
	var drama: float = 0.0
	var first = S.buildings[chain[0].b]
	var plain := DirPlainFight.on()   # the plain fight: no lived mass by care, no tall or row bonus (rulings-2026-12-18.md section 1)
	if not plain:
		for i in range(chain.size()):
			var cb = S.buildings[chain[i].b]
			pers += (-A.care) * CARE_W * clampf(WorldCollateral.livedMass(S, cb) / WorldStructures.buildingMassRef(S), 0.0, 1.0)
			if A.care < 0.0:
				pers += (-A.care) * BRUNT_TALL_W * clampf(cb.h / SimConst.WS / 400.0, 0.0, 1.0)
	if not plain and A.care > 0.0:
		pers *= DirRelief.factor(S, A)   # RL-219: one factor, the same whoever's inside, and 1 with it off
	drama += first.h / SimConst.WS / 32.0 + (BRUNT_FRESH if first.hp >= first.maxhp else 0.0)
	if not plain and A.care < 0.0:
		drama += BRUNT_ROW_W * first.row
	drama += BRUNT_CHAIN_DRAMA * float(chain.size() - 1)
	var s: float = BRUNT_BASE + 3.0 * A.tier + pers + minf(drama, BRUNT_DRAMA_CAP) + BRUNT_RAMP * S.dirS.sinceBrunt
	if S.dirS.lastBrunt == float(chain[0].b):
		s -= BRUNT_REPEAT
	if chain.size() > 1:
		var allow: float = 0.0
		if A.tier >= 3.0:
			allow = WorldCollateral.eventAllow("chain", int(A.tier)) * S.world.mass0
		if plan.brunt.mass > WorldCollateral.room(S) + allow:
			s -= BRUNT_OVER_BUDGET
	return s


## Where a launched fighter would come to rest: the free-flight part of SimFighter.stepLaunched (gravity, air drag,
## water drag and the stop in water, ground impacts by the slam-or-slide rule of world/slide.gd), without buildings (a launch
## collides only with the building it is aimed at: WorldBrunt.aim and chainPlan predict that). It reads the terrain
## and never writes state. Returns {"x": landing x, "travel": horizontal distance, "water": ends in the sea}, with "t"
## the time to the first touchdown, "land" its x and "slide" what a knock-back slide adds after it (the camera-intent feed).
static func predictFlight(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float = 1.0) -> Dictionary:
	SimField.far()
	var r: Dictionary = _predictFlightRead(S, x0, y0, vx0, vy0, trav)
	SimField.near()
	return r


static func _predictFlightRead(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float = 1.0) -> Dictionary:
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var kWx: float = SimDetMath.pow(0.05, dt)
	var kWy: float = SimDetMath.pow(0.1, dt)
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	var travel: float = 0.0
	var t: float = 0.0
	var dir0: float = -1.0 if vx0 < 0.0 else 1.0
	var ceilOn: bool = S.frame != null and not S.depthOn   # a field world's far reads: SimField.groundCeilAt bounds them
	var ceilN: int = int(SimField.data().ceilCols) if ceilOn else 1
	var ceilAt: int = -1
	var ceilY: float = INF
	var ceilRead: bool = false
	var W: float = SimConst.W
	for n in range(PREDICT_STEPS):
		t += dt
		vy -= 1000.0 * dt
		vx *= kAir
		x = fmod(fmod(x + vx * dt, W) + W, W)   # SimWrap.wrap, in line
		travel += vx * dt
		y += vy * dt
		if ceilOn:
			var cs: int = int(x / SimConst.COL) / ceilN
			if cs != ceilAt:
				ceilAt = cs
				ceilY = _ceilP(S, cs * ceilN)   # the planet's table first, on any line, with no read
				ceilRead = false
			if y > ceilY:
				continue   # above any ground or water on this stretch: nothing to read
			if not ceilRead:
				ceilRead = true
				ceilY = _ceilG(S, cs * ceilN)
				if y > ceilY:
					continue
		if y < _seaTop(S, x):
			vx *= kWx
			vy *= kWy
			if SimDetMath.hypot(vx, vy) < 200.0 and t > 0.3:
				return {"x": x, "travel": absf(travel), "water": true, "t": t, "land": x}
		var g: float = _gy(S, x)
		if y <= g:
			# The same rule as SimFighter.impact: a slam (or the sea, or too slow) lands here; anything shallower is a
			# knockback slide that ends slideDistance() further on. The optional hop is ignored.
			y = g
			var spN: float = SimDetMath.hypot(vx / trav, vy)
			var sea: bool = WorldTerrain.seaAt(S, x)
			if sea or spN <= WorldSlide.MIN_IMPACT or WorldSlide.isSlam(vx, vy):
				return {"x": x, "travel": absf(travel), "water": sea, "t": t, "land": x}
			var dir: float = 1.0 if vx >= 0.0 else -1.0
			var d: float = minf(WorldSlide.slideDistance(spN, WorldSlide.slope(S, x, dir), trav), SimConst.W * 0.25)
			return {"x": SimWrap.wrap(x + dir * d), "travel": absf(travel) + d, "water": false, "t": t, "land": x, "slide": d}
	return {"x": x, "travel": absf(travel), "water": y < WorldWater.seaTop(S, x), "t": t, "land": x}


## special marks a signature, a finisher or a break launch: its ground impact may leave a big crater (world/crater.gd).
## drawKey: as chooseLaunch's (the spin a keyed draw on it; -1, the match's stream, as ever).
static func doLaunch(S: SimState, att, tgt, plan: Dictionary, force: float, special: bool = false, drawKey: int = -1) -> void:
	var fm: float = plan.fm if plan.has("fm") else 1.0
	var whole: bool = plan.has("dist")   # one energy model: a knock's length is ruled
	var f: float = SimPower.fit(S, force, 0.0 if whole else plan.ux, 0.0 if whole else plan.uy) * SimPower.fm(S, fm) * SimForms.launchMul(S, att) * (1.0 if whole else DirBrawl.planFresh(S, tgt, plan))   # D1b: ladder.json (forms: his own steps)
	if S.dirS.ex != null and String(plan.get("name", "")) != "KNOCK BACK":
		DirInterrupt.si(S.dirS.ex.A, DirInterrupt.LAST_END, DirInterrupt.END_LAUNCH)
	tgt.state = "launched"
	if String(plan.get("name", "")) != "KNOCK BACK":
		DirBrawl.launched(S, tgt)   # the brawl's launcher rests on him after any launch
	tgt.launchBy = att
	tgt.launchTier = att.tier   # the launch's tier: the journey keeps it if the sender tiers up in flight (settle's bounce cap; Game Design, rulings-2026-12-06)
	DirFollow.sent(S, att)   # row 42: for a while, his far press flies after him
	DirChaseTap.sent(S, att, plan)
	tgt.bounces = 0.0
	tgt.launchSpecial = special
	tgt.hopped = false
	tgt.stateT = 0.0
	tgt.rush = null
	if tgt.hidden:
		SimHiding.regainLock(S, tgt)   # a launch gives him away: the lock comes back announced (found, and no new break for a while)
	tgt.wet = tgt.y < WorldWater.seaTop(S, tgt.x)
	if "slideFeet" in tgt:
		tgt.slideFeet = String(plan.get("slide", "")) == "feet"   # World's flag for a slide on the feet (ground-contact.md section 24), once the field exists
	tgt.launchT = WorldSlide.launchTravel(plan.ux, plan.uy)
	tgt.slide = 0.0
	tgt.vx = plan.ux * f * tgt.launchT
	tgt.vy = plan.uy * f
	if drawKey < 0:
		tgt.spin = (1.0 if plan.ux >= 0.0 else -1.0) * S.rng.range_(8.0, 16.0)
	else:
		tgt.spin = (1.0 if plan.ux >= 0.0 else -1.0) * (8.0 + 8.0 * SimRng.keyed(int(S.game.seed), "launch.spin", drawKey))   # a keyed launch (the horde's)
	if plan.get("name", "") == "CRATER SLAM":
		_sizeCraterT(S)
		S.dirS.craterT[S.fighters.find(att)] = S.T
	SimFx.launch(S, tgt, att, SimDetMath.hypot(tgt.vx, tgt.vy), 1.0 if tgt.vx >= 0.0 else -1.0)
	WorldBrunt.arm(S, tgt, att, plan)   # B2: the aimed building, the depth waypoints and the chain's token
	if plan.has("brunt"):
		DirRelief.sent(att)
	if plan.has("brunt"):
		DirVisit.sent(S)
	_hookArm(S, tgt, plan)   # biomes W6: the plan's biome fields for World's flight (biome.enabled only)
	SimFx.ring(S, tgt.x, tgt.y + 34.0, 600.0, "#ffffff", 0.3, 20.0)
	SimFx.shake(S, 10.0, tgt.x)


## Biomes W6 (docs/world/flight-hooks-w6.md): the launched fighter's record of his plan's biome fields, which World's
## flight reads (WorldContact, through flightHook) so that each candidate plays as biomes.md section 3 says. It sits in
## his director integers after the rally's block and is sized only with biome.enabled on, so the hashed count never
## moves with it off. A record belongs to one launch (HK_LN, the launch number arm gave it); a launch whose plan carries
## no field writes none. Each broken prop's column is kept in its breaker's ring, so the prop query leaves it out.
const HK_LN: int = 0       # the launch number the record belongs to (Fighter.launchN); 0 none
const HK_KIND: int = 1     # HOOKS index plus 1; 0 a plan with only a soft landing
const HK_A: int = 2        # MARSH SWALLOW: embed x 1e6; TREE LINE: the brake a trunk x 1e6; PROP SMASH: the prop's x x 1000
const HK_B: int = 3        # PROP SMASH: the prop's column plus 1; TREE LINE: the trunks the planner counted
const HK_SOFT: int = 4     # the landing's soft factor x 1e6; 0 none
const HK_BRKI: int = 5     # the next slot of the broken props' ring
const HK_BRK: int = 6      # the ring: HK_BRK_N columns plus 1 (0 empty)
const HK_BRK_N: int = 4
const HK_N: int = 10
const HOOKS: Array = ["MARSH SWALLOW", "TREE LINE", "PROP SMASH", "ICE SKID"]


static var _at_hkBase: int = -1
static func _hkBase() -> int:
	if _at_hkBase < 0:
		_at_hkBase = DirRally._base() + DirRally.RL_N
	return _at_hkBase


static func _hkSize(f) -> void:
	DirGrapple._size(f)
	if f.act.dirI.size() < _hkBase() + HK_N:
		f.act.dirI.resize(_hkBase() + HK_N)


## doLaunch's: write tgt's record from the plan's fields (embed, treeBrake, land and prop, ICE SKID's name, soft).
static func _hookArm(S: SimState, tgt, plan: Dictionary) -> void:
	if not biomeOn():
		return
	var nm: String = String(plan.get("name", ""))
	var kind: int = HOOKS.find(nm) + 1
	if (kind == 1 and not plan.has("embed")) or (kind == 2 and not plan.has("treeBrake")) or (kind == 3 and not (plan.has("prop") and plan.has("land"))):
		kind = 0
	var soft: float = float(plan.get("soft", 0.0))
	if kind == 0 and soft <= 0.0:
		return
	_hkSize(tgt)
	var i: int = _hkBase()
	var a: int = 0
	var b: int = 0
	if kind == 1:
		a = int(round(float(plan.embed) * 1.0e6))
	elif kind == 2:
		a = int(round(float(plan.treeBrake) * 1.0e6))
		b = int(plan.get("trees", 0))
	elif kind == 3:
		a = int(round(float(plan.land) * 1000.0))
		b = int(floor(float(plan.land) / SimConst.COL)) % SimConst.NC + 1
	tgt.act.dirI[i + HK_LN] = int(tgt.launchN)
	tgt.act.dirI[i + HK_KIND] = kind
	tgt.act.dirI[i + HK_A] = a
	tgt.act.dirI[i + HK_B] = b
	tgt.act.dirI[i + HK_SOFT] = int(round(soft * 1.0e6))


## World's read of f's flight: {} when his launch carries no biome field, else {"kind": the candidate's name or "", and
## by kind "embed", "treeBrake" and "trees", or "propX" and "propCol"; "soft" (0 none)}.
static func flightHook(S: SimState, f) -> Dictionary:
	var i: int = _hkBase()
	if f.act.dirI.size() < i + HK_N or int(f.launchN) == 0 or f.act.dirI[i + HK_LN] != int(f.launchN):
		return {}
	var kind: int = f.act.dirI[i + HK_KIND]
	var h: Dictionary = {"kind": String(HOOKS[kind - 1]) if kind > 0 else "", "soft": float(f.act.dirI[i + HK_SOFT]) / 1.0e6}
	if kind == 1:
		h.embed = float(f.act.dirI[i + HK_A]) / 1.0e6
	elif kind == 2:
		h.treeBrake = float(f.act.dirI[i + HK_A]) / 1.0e6
		h.trees = f.act.dirI[i + HK_B]
	elif kind == 3:
		h.propX = float(f.act.dirI[i + HK_A]) / 1000.0
		h.propCol = f.act.dirI[i + HK_B] - 1
	return h


## World's flight broke f's PROP SMASH prop: it goes into his ring (the prop query leaves it out from now on) and the
## record's kind is spent, so it breaks once.
static func propBroke(S: SimState, f) -> void:
	var i: int = _hkBase()
	if f.act.dirI.size() < i + HK_N or f.act.dirI[i + HK_KIND] != 3:
		return
	var k: int = f.act.dirI[i + HK_BRKI]
	f.act.dirI[i + HK_BRK + k] = f.act.dirI[i + HK_B]
	f.act.dirI[i + HK_BRKI] = (k + 1) % HK_BRK_N
	f.act.dirI[i + HK_KIND] = 0


## The columns of the props broken in this match (the last HK_BRK_N each fighter broke), for the prop query.
static func brokenProps(S: SimState) -> PackedInt32Array:
	var out := PackedInt32Array()
	var i: int = _hkBase() + HK_BRK
	for f in S.fighters:
		if f.act.dirI.size() >= _hkBase() + HK_N:
			for k in range(HK_BRK_N):
				if f.act.dirI[i + k] > 0:
					out.append(f.act.dirI[i + k] - 1)
	return out


const TILT_CONE: float = 0.7071     # the cosine of 45 degrees: how near the stick's tilt a launch candidate must point


## Which launch candidates a piece's "sends" tag keeps (Combat: across, up, down; turned waits for the turning throw).
const SENDS: Dictionary = {
	"across": ["SMASH ACROSS", "MOUNTAINSIDE", "BUILDING SMASH"],
	"up": ["UPPERCUT"],
	"down": ["DRIVE DOWN", "CRATER SLAM", "ROOF SMASH"],
}   # with the biome block on, its sends lists join these (launch_biome.json biome.sends)


## A candidate's kind of send for the surface terms: up, down or across (the biome's sends lists, then SENDS; across else).
static func sendKind(nm: String) -> String:
	for kd in ["up", "down"]:
		if (SENDS[kd] as Array).has(nm) or (biome().get("sends", {}).get(kd, []) as Array).has(nm):
			return kd
	return "across"


## Whether att has earned a launch on tgt at this launch beat (agency-pass.md section 3; launch.json earned): Orb's four.
## Returns the reason, or "" when it has not.
static func earned(S: SimState, ex, att, tgt) -> String:
	var e: Dictionary = data().earned
	if ex.tag.begins_with("HEAVY CLASH"):
		return "a clash won"
	if ex.tag == "GUARD BREAK" or ex.tag == "RIPOSTE":
		return ""   # both end in a knock-back (Orb)
	var p: int = phrase(S, ex, att)
	if p < 0 or (p & 1) != SimAct.HEAVY:
		return ""
	if ((p >> 8) & 3) == DirAlchemy.HELD:
		return "a held heavy"
	if DirBrawl.oneRule():
		return ""   # one rule for B: nothing but the hold earns a send (press-decides.md section 1)
	var landed: int = DirInterrupt.gi(att, DirInterrupt.LANDED)
	var fl: Dictionary = DirRecipe.cfg().get("flow", {})   # data/director/alchemy.json
	if fl.get("enabled", false):
		# Section 18: flow governs the string's ender. A heavy that ends a string of stringAfter or more landed strikes
		# launches only at flow launchAt or more; below that it is a knock-back, and the stick only aims. The stick
		# earner below is for a heavy that is its own exchange.
		if landed - 1 >= int(fl.enderAfter):
			return ("the ender of a string at flow " + str(att.act.flow) + " (" + str(landed - 1) + " strikes landed before it)") if att.act.flow >= int(fl.launchAt) else ""
	elif landed - 1 >= int(e.enderAfter):
		return "the ender of a full string (" + str(landed - 1) + " strikes landed before it)"
	if (p & DirAlchemy.INTENT) != 0 and DirInterrupt.gi(att, DirInterrupt.TAKEN) <= int(e.cleanTaken):
		return "a heavy with the stick, landing clean"
	return ""


## Whether the AI's next link press is its ender, a heavy: the string is full, or (with the flow gate) it has landed
## enderAfter strikes and its flow would launch.
static func aiEnder(who) -> bool:
	var e: Dictionary = data().earned
	var landed: int = DirInterrupt.gi(who, DirInterrupt.LANDED)
	var fl: Dictionary = DirRecipe.cfg().get("flow", {})
	if fl.get("enabled", false):
		return landed >= int(fl.enderAfter) and who.act.flow >= int(fl.launchAt)
	return landed >= int(e.enderAfter)


## The press behind att's blow at this launch beat: the attacker's is the one that started his exchange or link; the
## defender's (a counter) is his newest press. Packed as the press log packs it; -1 when he pressed nothing.
static func phrase(S: SimState, ex, att) -> int:
	return DirInterrupt.gi(att, DirInterrupt.PHRASE_P) if (att == ex.A or DirBrawl.isBrawl(ex)) else DirAlchemy.last(S, att)   # in a brawl each blow notes its own press


## Whether the blow at this launch beat came from a heavy press (the knock-back) or a light one (the brawl goes on). A
## guard break and a launching riposte are heavy blows whatever was pressed.
static func heavyBlow(S: SimState, ex, att) -> bool:
	if ex.tag == "GUARD BREAK" or ex.tag == "RIPOSTE":
		return true
	var p: int = phrase(S, ex, att)
	return p >= 0 and (p & 1) == SimAct.HEAVY


## The knock-back (launch.json knockBack): a short send, not a launch across the map, distBh body heights by the
## striker's tier.
##  - On the ground, slideUnderBh and over: a low send with no travel boost that the ground-contact model skids (dust,
##    a scuff, a trench). Its plan carries slide "feet" and the distance, for World's slide on the feet.
##  - On the ground, under slideUnderBh: he slides back upright. The director carries him that far along the ground
##    over slideTicks. It is not a launch: no journey, no trench.
##  - In the air, over the sea, or with groundMode "shove": he is carried back that far, upright, over driftTicks.
## mul scales the distance (the plain blur's ender goes blur.enderDist of it). A knock-back the director carries pays
## its wear here (knockBack.wear of a launch's impact at the speed he is carried); a skid's wear is the journey's.
## upright: on the ground, the upright slide whatever its length, never the skid (guard-stop: the tundra guard's push, which
## World's slide obstacle stops dead at the guard's plates).
static func knock(S: SimState, att, tgt, mul: float = 1.0, ox: float = NAN, upright: bool = false) -> void:
	var kb: Dictionary = data().knockBack
	var ti: int = clampi(int(att.tier) - 1, 0, 3)
	var s: float = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(att.x if is_nan(ox) else ox, tgt.x)), att.face)   # ox: away from that point (a mine's blast), not from the attacker
	var g: float = WorldWater.floorAt(S, tgt.x)
	var dist: float = float(kb.distBh[ti]) * BH * mul
	var wall = _wall(S, att, tgt, s, dist) if is_nan(ox) else null
	if wall != null:
		_wallGo(S, att, tgt, wall, s, dist)
		return
	var ground: bool = String(kb.groundMode) == "skid" and tgt.y - g <= float(kb.groundWithinBh) * BH and not WorldTerrain.seaAt(S, tgt.x)
	if ground:
		SimFx.cue(S, tgt, "slide_brace", "", "")   # Combat's cue for the slide on the feet
	if ground and not upright and dist >= float(kb.get("slideUnderBh", 0.0)) * BH:
		var sp: float = float(kb.skidSpeed[ti]) * sqrt(mul)   # a skid's length goes with the square of its speed
		doLaunch(S, att, tgt, {"name": "KNOCK BACK", "ux": s, "uy": float(kb.skidUy), "slide": "feet", "dist": dist}, sp, false)
		tgt.launchT = 1.0          # no travel boost: a knock-back is a short slide, not a flight across the map
		tgt.vx = s * sp            # ... and its speed is the data's, whatever the tier scaling of a launch
		tgt.vy = float(kb.skidUy) * sp
		SimFx.knockback(S, tgt, att, "slideLong", dist, S.tick + int(ceil(2.0 * dist / sp * DirData.TICKS_PER_SEC)))   # the end is an estimate (a steady brake); World's journey decides
		DirRecoil.knocked(S, att, tgt, dist, 1, S.tick + int(ceil(2.0 * dist / sp * DirData.TICKS_PER_SEC)))   # recoil flips: his window out of the skid
		return
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(tgt.x + s * dist)
	var g2: float = SimFighter.floorFor(S, tgt, r.px, 0.0)
	var slide: bool = ground and not WorldTerrain.seaAt(S, r.px)   # the upright slide ends on the ground; a drift keeps its height
	r.py = g2 if slide else SimMathx.jmax(tgt.y, g2)
	var ticks: float = float(kb.slideTicks if slide else kb.driftTicks)
	if S.wallsOn and not S.depthOn:
		var sent: Dictionary = _wallsSend(S, att, tgt, s, dist, dist / (ticks * SimConst.DT))
		if sent.has("plan"):
			_wallGo(S, att, tgt, sent.plan, s, dist)   # the walls: at or over the line, World's brunt takes him at the building in his way
			return
	# The bump (World, ground-contact.md section 24): an obstacle inside an upright slide's length ends it early, a body
	# short of it. World's slideObstacle finds it and its bump pays the light brunt when the slide ends; until World has
	# both, the hook does nothing.
	var bumpKind: int = 0
	var so := Callable(WorldContact, "slideObstacle")
	if slide and so.is_valid() and Callable(WorldContact, "bump").is_valid():
		var ob = so.call(S, tgt.x, tgt.z, s, dist)
		if ob is Dictionary and ob.get("hit", false):
			var d2: float = maxf(0.0, float(ob.d) - BUMP_SHORT)
			ticks = maxf(1.0, round(ticks * d2 / maxf(dist, 1.0)))   # the same speed, a shorter way
			dist = d2
			r.px = SimWrap.wrap(tgt.x + s * dist)
			r.py = SimFighter.floorFor(S, tgt, r.px, 0.0)
			bumpKind = maxi(1, BUMP_KINDS.find(String(ob.get("kind", "wall"))))
			DirInterrupt.si(tgt, DirInterrupt.BUMP_AT, S.tick + int(ticks))
			DirInterrupt.si(tgt, DirInterrupt.BUMP_REQ, bumpKind | (int(dist / (ticks * SimConst.DT)) << 4))
	var px0: float = r.px
	ticks = DirWalls.stopShort(S, tgt, r, ticks)   # the walls: under the line, or no flight reaching the building (World's fallback), a skin short of its face
	if r.px != px0:
		dist = absf(SimWrap.sdx(tgt.x, r.px))   # ... and the knock-back's cue, its windows and its wear see the true way (Combat)
	r.py = DirWater.rushTop(S, tgt, r.py, ticks)   # under a lake's floor, up a rising bed: no faster than the floor brings him (floorlift_check)
	r.end = S.T + ticks * SimConst.DT
	tgt.rush = r
	SimFx.knockback(S, tgt, att, "bump" if bumpKind > 0 else ("slideShort" if slide else "drift"), dist, S.tick + int(ticks))
	DirRecoil.knocked(S, att, tgt, dist, 2 if slide else 3, S.tick + int(ticks))   # recoil flips: his window out of the slide or the drift
	tgt.vx = 0.0
	tgt.vy = 0.0
	SimFx.ring(S, tgt.x, tgt.y + 34.0, 300.0, "#ffffff", 0.25, 12.0)
	# A knock-back hurts (agency-pass.md section 13, rule 4): half of what a launch's impact costs at that speed.
	var wear: float = float(kb.get("wear", 0.0)) * float(kb.get("impactPerSpeed", 0.0)) * dist / (ticks * SimConst.DT)
	if wear > 0.0:
		SimDamage.hurt(S, tgt, wear, att)


## The blow's line in the ground plane, as a depth slope along x: the depth the stick gave the blow. No knock carries a depth of its own
## today (its flight is along x at the target's depth), so 0; with fighters in depth this is where the blow's depth is read.
static func _lineSlope(_att, _tgt) -> float:
	return 0.0


## A wall's place against the blow's line (Game Design, buildings.md section 10): [along, off, true distance]. along: its near side's
## distance along the line; off: the depth from the line to its footprint (0 when the line passes through it).
static func _wallAt(tgt, b, s: float, slope: float) -> PackedFloat64Array:
	var sq: bool = SimBox.square(b)   # turned (SimBox): its near edge on his line and its depth's reach, as drawn
	var along: float = SimWrap.sdx(tgt.x, b.x) * s - b.w * 0.5 if sq else SimWrap.sdx(tgt.x, SimBox.edge(b, float(tgt.z), s)) * s
	var zl: float = float(tgt.z) + slope * along
	var off: float = maxf(0.0, absf(float(b.z) - zl) - (float(b.d) * 0.5 if sq else SimBox.halfZ(b)))
	return PackedFloat64Array([along, off, SimDetMath.hypot(along, off)])


## Inside the knock's cone: off the line at most tan(wallCone) x along it. With wallCone 0 (or no key), every wall is (today's rule).
static func _inCone(w: Dictionary, at: PackedFloat64Array) -> bool:
	var cone: float = float(w.get("wallCone", 0.0))
	if cone <= 0.0:
		return true
	var a: float = cone * SimMathx.PI / 180.0
	return at[1] <= SimDetMath.sin(a) / SimDetMath.cos(a) * at[0] + 1e-9


## Inside a cone of deg degrees: the planner's test.
static func _inConeDeg(deg: float, at: PackedFloat64Array) -> bool:
	var a: float = deg * SimMathx.PI / 180.0
	return at[1] <= SimDetMath.sin(a) / SimDetMath.cos(a) * at[0] + 1e-9


## Building bi against the blow's line, as _wallAt, with the building placed in the frame fr (SimSwing's pose of it, read, not written):
## [along, off, true distance, its centre's depth off the line]. With no frame (the swing off) or no planet directions, the building as it stands.
static func _coneAt(S: SimState, tgt, bi: int, s: float, slope: float, fr) -> PackedFloat64Array:
	var b = S.buildings[bi]
	var bx: float = float(b.x)
	var bz: float = float(b.z)
	var q: PackedFloat64Array = S.bDir
	var placed: bool = fr != null and q.size() == S.bX.size() * 3 and bi * 3 + 2 < q.size()
	var sq: bool = SimBox.footIn(S, fr if placed else null, bi)   # its footprint in that frame, as drawn there (SimBox; loaded for spanLoaded below)
	var hz: float = SimBox.halfZLoaded()
	if placed:
		var nx: float = fr.ty * fr.pz - fr.tz * fr.py
		var ny: float = fr.tz * fr.px - fr.tx * fr.pz
		var nz: float = fr.tx * fr.py - fr.ty * fr.px
		var qx: float = q[bi * 3]
		var qy: float = q[bi * 3 + 1]
		var qz: float = q[bi * 3 + 2]
		bz = SimField.R * WorldPlanet.asinf(qx * nx + qy * ny + qz * nz)
		bx = SimWrap.wrap(fr.x0 + SimField.R * WorldPlanet.atan2f(qx * fr.tx + qy * fr.ty + qz * fr.tz, qx * fr.px + qy * fr.py + qz * fr.pz))
	var along: float
	if sq:
		along = SimWrap.sdx(tgt.x, bx) * s - b.w * 0.5
	else:
		SimBox.spanLoaded(b.w, b.d, float(tgt.z) - bz, 0.0, 0.0)
		along = SimWrap.sdx(tgt.x, SimWrap.wrap(bx + (SimBox.lo if s > 0.0 else SimBox.hi))) * s
	var zl: float = float(tgt.z) + slope * along
	var off: float = maxf(0.0, absf(bz - zl) - (float(b.d) * 0.5 if sq else hz))
	return PackedFloat64Array([along, off, SimDetMath.hypot(along, off), absf(bz - zl)])


## A knock-back that aims at a wall (game-design.md section 15): a standing building on the side he goes, inside the knock's own
## distance in plan. A plain send on buildings.md 6.1's ladder. It reads standing buildings only, and care as a flat weight, never
## who is inside. A player's stick held another way wins. Null when there's none, and always with it off.
static func _wall(S: SimState, att, tgt, s: float, dist: float):
	var w: Dictionary = data().knockBack.get("wall", {})
	var walked: Array = DirWalk.wall(S, att, s)
	if not (bool(w.get("enabled", false)) if _wallForce < 0 else _wallForce == 1) and walked.is_empty():
		return null
	var chance: float = float(w.base) if DirPlainFight.on() else float(w.base) - float(att.care) * float(w.care)   # (plain: the same roll for every fighter)
	if (walked.is_empty() or not DirWalk.reachWalked()) and chance < 1.0 and SimRng.keyed(int(S.game.seed), "knock.wall", S.dirS.exN * 64 + int(tgt.launchN)) >= chance:
		return null   # (with walk.reachWalked a player who walked him there chose it, so his always reaches; off, the care roll stands: it can read people, RL-247)
	if att.ai == null and S.dirS.ex != null:
		var pt: int = phrase(S, S.dirS.ex, att)
		var tilt: int = (pt >> 4) & 15 if pt >= 0 else 0
		if tilt > 0 and [0.0, 0.7071, 1.0, 0.7071, 0.0, -0.7071, -1.0, -0.7071][tilt - 1] * s <= 0.0:
			return null
	var reach: float = minf(float(w.reach), dist * float(w.distMul))   # so a short ender with a wall far off stays a short ender
	var best = null
	var bd: float = 1.0e18
	var walls: Array = []   # [distance, building], nearest first (the first found on a tie)
	var slope: float = _lineSlope(att, tgt)
	var byTrue: bool = String(w.get("wallBy", "line")) == "trueDistance"
	if not walked.is_empty():
		var wb = S.buildings[int(walked[0])]
		var wd: float = SimWrap.sdx(tgt.x, wb.x) * s - wb.w * 0.5 if SimBox.square(wb) else SimWrap.sdx(tgt.x, SimBox.edge(wb, float(tgt.z), s)) * s   # turned: its near edge on his line (SimBox)
		if wd > 0.0 and wd <= float(walked[1]) and _inCone(w, _wallAt(tgt, wb, s, slope)):   # (a walked wall too stays inside the cone)
			best = wb
			bd = wd
	for bi in (WorldStructures.near(S, tgt.x, reach) if best == null else []):
		var b = S.buildings[bi]
		if not b.alive or WorldSettle.noTarget(b.landmark):
			continue
		if S.frame == null and WorldSettle.enabled() and b.row != 1.0 and b.row != 2.0:
			continue
		var dx: float = SimWrap.sdx(tgt.x, b.x)
		if dx * s <= 0.0:
			continue
		var d: float = absf(dx) - b.w * 0.5 if SimBox.square(b) else SimWrap.sdx(tgt.x, SimBox.edge(b, float(tgt.z), s)) * s   # turned: its near edge on his line (SimBox)
		if d <= 0.0:
			continue
		var dz: float = float(b.z) - float(tgt.z)
		if d <= reach and dz <= WorldBrunt.BR_Z_FRONT and -dz <= WorldBrunt.BR_Z_BACK and tgt.y <= WorldStructures.baseY(S, b) + WorldStructures.curH(b):
			var wa: PackedFloat64Array = _wallAt(tgt, b, s, slope)
			if not _inCone(w, wa):
				continue   # outside the blow's cone: a wall deep in the background is not his way (the background ricochet of Orb's ping-pong)
			var key: float = wa[2] if byTrue else d   # the order: true distance (Game Design), or along the line (today's)
			var at: int = walls.size()
			while at > 0 and float(walls[at - 1][2]) > key:
				at -= 1
			walls.insert(at, [d, b, key])
	if best != null:
		walls = [[bd, best]]   # the building he walked him to
	if walls.is_empty():
		return null
	wallSeen += 1
	# The nearest wall first. One no flight reaches (far back in depth with buildings everywhere, or over the ground's rise) gives way to
	# the next, up to three (knock_wall_check).
	for wi in range(mini(walls.size(), 3)):
		bd = float(walls[wi][0])
		best = walls[wi][1]
		var plan = _wallPlan(S, att, tgt, s, w, best, bd)
		if plan != null:
			return plan
	return null


## A knock that meets a wall (its plan from _wall or _wallsSend): World's brunt takes him there, his flight planned to its face.
static func _wallGo(S: SimState, att, tgt, wall: Dictionary, s: float, dist: float) -> void:
	if "launchPower" in tgt:
		tgt.launchPower = 1.0
	var wsp: float = float(wall.sp)
	doLaunch(S, att, tgt, wall, wsp, false)
	tgt.launchT = 1.0          # a knock's own speed, as a skid's: no travel boost
	tgt.vx = s * wsp
	tgt.vy = float(wall.uy) * wsp
	var at: int = S.tick + int(ceil(float(wall.brunt.hit.t) * DirData.TICKS_PER_SEC))
	SimFx.cue(S, tgt, "knock_wall", "", "")
	SimFx.knockback(S, tgt, att, "slideLong", dist, at)
	DirRecoil.knocked(S, att, tgt, dist, 1, at)


## The walls (ADR 0015; Game Design's ruling on section 2, 19 December): a knock-back sent as a rush (a drift, or a short slide) as fast as
## walls.sendLine or faster, whose own way meets a standing building across the line under its roof, is not a rush through it: World's
## brunt takes him at that building (the knock's wall plan, _wallPlan: the flight to its face, then the glance, the ladder and the wall slam).
## The nearest of up to three inside its distance that a flight reaches, at the drift's own speed: {"plan": the wall plan}. {} when none
## does (World: too far for the speed, the ground in the way, a barred landmark), with no building in the way, or under the line: the rush
## then stops a skin short of the first face (DirWalls.stopShort, in knock). Not an aim: no care roll, no cone, no draw. Reads only.
static var wallsNoPlanForTests: bool = false   # tools: as if no flight reached any building (walls_check W9's fallback)


static func _wallsSend(S: SimState, att, tgt, s: float, dist: float, sp: float) -> Dictionary:
	if sp < float(DirWalls.cfg().get("sendLine", INF)):
		return {}
	var hits: Array = []   # [distance to its near face along the line, building], nearest first
	for bi in WorldStructures.along(S, tgt.x, SimWrap.wrap(tgt.x + s * dist), SimDepth.rx):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, tgt.z, SimDepth.rx, SimDepth.rz):
			continue
		var d: float = minf(SimWrap.sdx(tgt.x, b.x + SimBox.lo) * s, SimWrap.sdx(tgt.x, b.x + SimBox.hi) * s)
		if d <= 0.0 or d > dist or tgt.y > WorldStructures.baseY(S, b) + WorldStructures.curH(b):
			continue   # behind him, past the knock's end, or under him: not in his way
		var at: int = hits.size()
		while at > 0 and float(hits[at - 1][0]) > d:
			at -= 1
		hits.insert(at, [d, b])
	if hits.is_empty():
		return {}
	var w: Dictionary = data().knockBack.wall
	for k in range(mini(hits.size(), 3) if not wallsNoPlanForTests else 0):
		var plan = _wallPlan(S, att, tgt, s, w, hits[k][1], float(hits[k][0]), sp)
		if plan != null:
			return {"plan": plan}
	return {}


## The knock's flight to one wall: its speed all the way to it (or own, the walls' send's own speed), the first arc that meets its face clear
## of the ground. Null with none.
static func _wallPlan(S: SimState, att, tgt, s: float, w: Dictionary, best, bd: float, own: float = -1.0):
	var sp: float = own if own > 0.0 else maxf(float(w.speed[clampi(int(att.tier) - 1, 0, 3)]), bd * float(w.perUnit))   # all the way to it, whatever his tier (own: the walls' send, at its own speed)
	for uy in w.uy:
		var fr: Dictionary = WorldBrunt.flightTo(S, tgt.x, tgt.y, s * sp, float(uy) * sp, 1.0, best, tgt.z)
		if fr.ok and fr.spN >= WorldBrunt.AIM_MIN_SP and float(fr.y) >= WorldStructures.baseY(S, best) + float(w.clear) and _wallClear(S, tgt, s * sp, float(uy) * sp, float(fr.t), float(w.clear) * 0.25):
			var chain: Array = WorldBrunt.chainPlan(S, WorldBrunt.tierOf(att, tgt), false, best, fr, 1.0)
			var edge: float = SimWrap.wrap(best.x - s * best.w * 0.5) if SimBox.square(best) else SimBox.edge(best, WorldBrunt.faceZ(best), s)   # turned: the face as drawn, at the depth it's aimed at (SimBox)
			return {"name": "KNOCK BACK", "ux": s, "uy": float(uy), "fm": 1.0, "sp": sp,
				"brunt": {"b": best.idx, "hit": fr, "chain": chain, "mass": WorldBrunt.chainMass(S, chain), "z1": WorldBrunt.faceZ(best), "aimD": absf(SimWrap.sdx(tgt.x, edge))}}
	return null


## The plan's flight reads the far ground, and this close a coarse read decides it: the near ground along the way, with room.
static func _wallClear(S: SimState, tgt, vx: float, vy: float, t: float, room: float) -> bool:
	for k in range(1, 7):
		var tk: float = t * float(k) / 6.0
		if tgt.y + vy * tk - 500.0 * tk * tk < WorldTerrain.groundY(S, SimWrap.wrap(tgt.x + vx * tk)) + room:
			return false
	return true


static var _wallForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on
static var wallSeen: int = 0      # tools: knock-backs that had a wall in reach


static func setWallForce(v: int) -> void:
	_wallForce = v


const BUMP_SHORT: float = 30.0   # the slide stops this far short of the obstacle (a body's radius; World's figure)
const BUMP_KINDS: Array = ["", "wall", "heap", "rim"]   # World's obstacle kinds, as BUMP_REQ packs them


## Once a live tick: an upright slide that was cut short by an obstacle ends now, and World's bump pays its light brunt.
static func tick(S: SimState) -> void:
	for f in S.fighters:
		var at: int = DirInterrupt.gi(f, DirInterrupt.BUMP_AT)
		if at <= 0 or S.tick < at:
			continue
		DirInterrupt.si(f, DirInterrupt.BUMP_AT, 0)
		var req: int = DirInterrupt.gi(f, DirInterrupt.BUMP_REQ)
		var bump := Callable(WorldContact, "bump")
		if bump.is_valid() and S.game.ko == null and f.state != "launched":
			bump.call(S, f, SimRoster.opp(S, f), String(BUMP_KINDS[req & 15]), float(req >> 4))


## No launch in the old profiles: the strike shoves the (locked) target back along the attacker's facing.
static func knockBack(S: SimState, att, tgt) -> void:
	SimWell.sent(tgt)   # the gravity well: a shove with no rush; no draw until his own next input
	tgt.vx += att.face * KNOCKBACK
	SimFx.ring(S, tgt.x, tgt.y + 34.0, 300.0, "#ffffff", 0.25, 12.0)
