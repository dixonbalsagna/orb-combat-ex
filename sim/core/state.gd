class_name SimState
extends RefCounted
## The whole simulation state: the GDScript twin of the JS object S (module-spec section 2). Field names match the
## JS ones, so the two cores read alike and hash.gd walks them in the same order as hash.js. Every number is a float,
## because JS numbers are float64 and the hash sees their bits. Object references (a fighter, a clash, a beam's owner)
## stay references, as in JS.

var opts: Dictionary = {"fxRng": "shared", "math": "det"}
var T: float = 0.0
var tick: int = 0               # steps since newMatch, hit-stop ticks included (stamps every fx event)
var dt: float = 0.0
var rng: SimRng = SimRng.new(7)
var game := Game.new()
var planetNC: int = 4800             # World: this match's planet size in columns round (SimConst.setPlanet), kept like arenaCols and set again by step. Not hashed: the setup's planetSize is in the match's key, and the planet's own numbers are in the state
var arenaCols: int = 4800            # World: this match's arena length in columns (SimConst.setArena; newMatch sets it, step sets the static again when another match has changed it). Not hashed
var planetCols := PackedByteArray()  # World: this match's planet world's biome by column (WorldBiomes.planetCols), kept for the same reason; empty for the hand-made world. Not hashed
var planetGen: int = 0               # World: the generation this match's planet is made by (WorldClimate.curGen: 0 is the data's, 1 or 2 a setup's), kept like planetCols and set again by step. Not hashed
var fineCols := PackedByteArray()    # World: this match's gen 2 fine biome by column (WorldBiomes.fineCols), kept for the same reason; empty on a gen 1 or hand-made world. Not hashed
var worldId: int = 0                 # World: which world this match built (WorldBiomes.claim); step compares it with the last built. Not hashed
var planetRing = {}                  # World: the ring this match's planet world plays on ({seed, c, t, cols}: the axis, the touch-down point and the columns, as WorldRingPick.ringFrom takes them), for a planet match with the calm-moment turn on or off, kept up to date at a turn; {} for the hand-made world. A renderer's far land reads it. Not hashed
var frame = null                      # a field world's line (setup.planetGen 3; sim/core/field.gd): a Frame, null on every other world. Hashed only while set
var frame0 = null                     # its first numbers: the plan the buildings' planet points were taken in (shared by snapshots: never written)
var swing = null                      # the turntable's state (sim/core/swing.gd): a Swing while frame is set. Hashed only while set
var fieldSeed: int = 0                # the planet a field world reads. Not hashed: the frame's own seed is
var fieldRecs: Array = []             # World's records on a field world: platforms and basins in planet terms (WorldField.applyRecords), constant for a match, shared by snapshots
var store := PackedFloat64Array()     # World's planet store on a field world: its flat records, append-only (sim/world/store.gd); a snapshot's copy is how a rollback truncates it
var storeN: int = 0                   # ... its records, and its running hash. Hashed only on a field world
var storeHash: int = 0
var epoch = null                      # World: the calm-moment turn's state (world/epoch.gd), a Dictionary while the arena may turn, else null. Hashed (hash.gd) only while set: the turns made (n), the last turn's time, the drift, the ring's slice hash, and for a decided turn its bearing, pivot column, how many of its rings are read, k and the fallback bearing
var contactOn: bool = false           # ground contact on (World, G2: a copy of data/biomes/contact.json enabled, taken by newMatch)
var dirS := DirS.new()
var fighters: Array = []
var world: World = null
var base := PackedFloat32Array()
var deform := PackedFloat32Array()
var water := PackedFloat32Array()     # water depth per terrain column (world/water.gd); the surface is ground + depth
var scorch := PackedFloat32Array()    # scorch intensity per terrain column, 0 to 1, permanent (world/crater.gd)
var aftermath := PackedByteArray()    # what a beam left in each terrain column (world/after.gd kind codes); sized to SimConst.NC only with data/biomes/after.json on, else empty; hashed (hash.gd) only when it exists
var aftermathT := PackedInt32Array()  # the waterTick (not S.tick: the water's clock stops with a hit-stop) the column's kind ends at, 0 for one that stays; sized with `aftermath`
var aftermathJobs: Array = []         # the timed kinds' work: each job an Array of plain numbers in a fixed order (world/after.gd); cleared where `aftermath` is sized
var craters: Array = []               # Crater records, oldest first, capped at WorldCrater.LIST_MAX (fx-events.md)
var deformZ: Array = []               # T: the depth rows' deform (a PackedFloat32Array each; the plane row's slot is an empty placeholder: S.deform is the plane row), only when depthOn
var rubbleZ: Array = []               # T: the same for the rubble heaps
var lanes := PackedFloat32Array()      # L1: the lane table (world/lanes.gd build), derived, not hashed: read by the ground shader and the props
var low := PackedFloat32Array()       # T: the lowest deform across the rows at each column (derived, not hashed): the ground water runs on when depthOn
var rubble := PackedFloat32Array()    # rubble heap height per terrain column (world/structures.gd): part of S.deform, kept apart for cover, tint and digging
var bFirst: int = 0                   # places everywhere (WorldPlan.layFree): how many of S.buildings are the first ring's, the rest being planet-fixed free places; 0 with none. A constant of the match
var bIdx: Array = []                  # spatial index of the buildings: PackedInt32Array per x bucket (world/structures.gd), never changes in a match
var popHist := PackedFloat32Array()   # living civilians per lure bucket (director/ai.gd LURE_STEP), kept up to date by WorldCollateral
var crack := PackedFloat32Array()     # pavement crack intensity per terrain column, 0 to 1, permanent (world/slide.gd)
var slides: Array = []                # Slide records, oldest first, capped at WorldSlide.LIST_MAX
var waterWin: Array = []              # active water-flow windows [centre column, half width, quiet steps, age steps]
var waterTick: float = 0.0            # unfrozen ticks since the match started; paces the water step
var buildings: Array = []           # Building records; once bound (bindStructures) their per-tick fields live in the arrays below
var trees: Array = []               # TreeState records, the same
# The buildings' and trees' per-tick fields, by index in S.buildings and S.trees (bindStructures; docs/architecture/packed-structures.md).
# A bound record reads and writes them through its Hold; a snapshot copies these arrays and shares the records. Not hashed
# as arrays: hash.gd reads them per record, in the records' order and field order, as before.
var bHp := PackedFloat64Array()
var bAlive := PackedByteArray()
var bFmask := PackedInt64Array()
var bFdmg: Array = []               # PackedFloat32Array per building: copied shallow, so one is written in place only in the tick that made it (World's floor writes copy it first)
var bMarks := PackedInt64Array()
var bFled := PackedFloat64Array()
var bPopAlive := PackedFloat64Array()
var bWear := PackedFloat64Array()
var bTaken := PackedFloat64Array()   # the projectile meeting (sim/core/meet.gd): what each building has absorbed, in energy units; 0 untouched
var bX := PackedFloat64Array()      # a field world's poses, by index (SimSwing): empty on every other world, where a building's x and z are its record's. Derived from the frame and the plan: not hashed
var bZ := PackedFloat64Array()
var bJ := PackedFloat64Array()      # ... and each one's footprint as drawn, four numbers: the first frame's strip axes at it, in the line as it is now (SimBox.footAt, set with the pose). Derived: not hashed
var bDir := PackedFloat64Array()    # ... and each building's planet point, three numbers: World's, where it was laid (shared by snapshots: never written once bound)
var bList := PackedInt32Array()     # ... and which of them a swing tick poses (SimSwing._poseList): in the state, so a rollback restores it. Derived: not hashed
var bListKey: int = -1
var bListN: int = -1
var bG: Array = []                  # each building's BuildingGen: copied shallow (the records are sealed, copy on write); the restore hook puts them back on the records
var tAlive := PackedByteArray()
var tBurn := PackedFloat64Array()
var tG: Array = []                  # each tree's TreeGen, as bG
var hold = null                     # the Hold the records are bound to (shared by snapshots), null before the first bind
var bBound: Array = []              # the S.buildings and S.trees arrays the hold was bound for (shared), so a replaced array is bound again
var tBound: Array = []
var beams: Array = []
var shots: Array = []                 # Shot records in flight, in the order they were fired (sim/core/shots.gd), at most SimShots.cap
var shotSeq: int = 0                  # the last shot id given this match
var mood := MoodState.new()           # M1 (sim/core/mood.gd): the fight's mood, the act and the outputs
var pause := PauseState.new()         # Q10 (sim/core/pause.gd): the pausing set pieces' bank and the running pause
var intro := IntroState.new()         # the intro phase (sim/core/intro.gd): the pre-clock ticks of a match that asks for it
var startAir: float = 0.0              # both start this high over the ground or the water, units (a setup's startHeight); 0 on the ground
var depthOn: bool = false             # fight lanes: depth is physical (the director's depth.json switch, or the setup's "depth"); off until L4
var ringsOn: bool = false             # two rings (sim/core/rings.gd): data/fight/rings.json's switch, or the setup's "rings", in a match of two fights on a field world
var wallsOn: bool = false             # ADR 0015, buildings collide: depth.json's "walls", or the setup's; the contact runs for every body, depth on or off
var wayOverOn: bool = false           # ... and a flight or a dash turns up a wall (SimFighter.wallTurn): depth.json's "wayOver", or the setup's
var rushOverOn: bool = false          # walls "rushOver" (data/combat/depth.json, or the setup's): a closing rush goes over the houses (Rush.over)
var dashThroughOn: bool = false      # a high form's dash goes through houses (depth.json dashThrough, or the setup's "dashThrough")
var startWet: float = 0.0   # water under the start taken (0: dry)
var startMoved: int = 0     # baked starts passed over for water
var fallDownOn: bool = false   # trial fall_when_down
var waterFollowsOn: bool = false   # trial water_follows: the water kept by column goes with the line's ground
var powerOn: bool = false             # one energy model (sim/core/power.gd): data/fight/power.json's switch or the setup's
var powerFlat: float = 5000.0         # ... flat-out flight's base for this match
var powerTravel: float = 2.0          # ... a send's factor along the line for this match: launchTravel, or the setup's "travel" (the page's slider)
var dashOn: bool = false              # ... LT held is fast at any range: power.json's dash, or the setup's "dash" (only with the model on)
var slipOn: bool = false              # ... the slip's brake: power.json's dash.slip, or the setup's "slip" (only with the dash on)
var pace: String = ""                # the pack's attack speed this match plays (SimHorde.paceOf): the setup's "pace", a set of horde.json pace.sets; "" the file's own numbers
var hordeOn: bool = false             # the horde (sim/core/horde.gd): data/fight/horde.json's switch, or the setup's "horde"
var horde = null                      # ... HordeRun while S.hordeOn, null otherwise
var hordePlaces: int = 3            # ... its enemy places in this match (setup "places", SimHorde.placesOf); 3 when absent, and hashed only when it isn't 3
var meetOn: bool = false              # the projectile meeting (sim/core/meet.gd): data/fight/meet.json's switch, or the setup's "meet"; off
var jugOn: bool = false               # the pack's juggle (sim/core/juggle.gd): data/fight/horde.json juggle.enabled, or the setup's "juggle", in a horde match only; off
var pairOn: bool = false             # two bodies held together (sim/core/pair.gd): data/fight/pair.json's switch, or the setup's "pair"; off, nothing is read and nothing is hashed
var bodyHitOn: bool = false          # bodies in flight hit bodies (sim/core/bodyhit.gd): data/fight/bodyhit.json's switch, or the setup's "bodyHit", in a horde match; off, nothing is read and nothing hashed
var fallOn: bool = false              # GB-019's flight slots (SimHorde.carry): data/fight/horde.json flight.enabled, or the setup's "hordeFlight", in a horde match only; off
var kickOn: bool = false              # the kick and the coin turn (sim/core/kick.gd): data/fight/kick.json's switch, or the setup's "kick"
var kickInstant: float = 0.8          # ... its share of top speed on the first tick: the data's, or the setup's "instant"
var kickClimb: int = 8                # ... and its ticks to top speed: the data's, or the setup's "climbTicks"
var walkOn: bool = false              # the walk's climb limit (sim/core/walk.gd): data/fight/walk.json's switch, or the setup's "walk"; off
var wellOn: bool = false              # the gravity well (sim/core/well.gd): data/fight/well.json's switch, or the setup's "well"
var wellDraw: int = 1                 # ... the draw's arm (SimWell.DRAW_*: 0 off, 1 rest, 2 capped): the data's draw.mode, or the setup's "wellDraw"
var brakeOn: bool = false             # the air brake (sim/core/brake.gd): data/fight/brake.json's switch, or the setup's "brake"; off
var skidOn: bool = false              # the skid's ways out (sim/core/skid.gd): data/fight/skid.json's switch, or the setup's "skid"; off
var takeOffOn: bool = false           # the skid's take-off (sim/core/skid.gd): data/fight/skid.json's takeOff.enabled, or the setup's "takeOff"; only with skidOn
var staminaOn: bool = false           # the skid's prices and their meter (sim/core/skid.gd, flee.gd): skid.json's stamina.enabled, or the setup's "stamina"; only with skidOn
var fleeOn: bool = false              # the flee rules and the wind (sim/core/flee.gd): data/fight/vitals.json's flee switch, or the setup's "flee"; off
var beamSegOn: bool = false           # the beam as a stream of segments (sim/core/beam_seg.gd): data/fight/beamseg.json's switch, or the setup's "beamSeg"; off
var formsOn: bool = false             # forms (sim/core/forms.gd): the Protagonist's five steps and the slingshot (data/fight/forms.json, or the setup's "forms"); off
var flightOn: bool = false            # the launch's curve (sim/core/flight.gd): data/fight/flight.json's switch, or the setup's "flight"; off
var hitstopOn: bool = false           # hit-stop by weight (sim/core/hitstop.gd): data/fight/hitstop.json's switch, or the setup's "hitstop"; off
var hsAny: bool = false               # the freeze budget on whichever table is live: hitstop.json's budgetAny, or the setup's "hitstopBudget"
var hs = null                         # ... the freeze budget: StopState while hitstopOn or hsAny, null otherwise
var ricOn: bool = false               # the ricochet's glance (sim/core/ricochet.gd): data/fight/ricochet.json's switch, or the setup's "ricochet"; off
var cata = null                       # the catastrophe's state (sim/core/cata.gd): CataState from the first blast cloud, null before
var out := Out.new()
var stage = null                      # a match of more than one fight (sim/core/stage.gd): a Stage, null in every other match

## For net/snapshot.gd: the fields a rollback snapshot shares with the live state instead of copying. S.base (the
## ground as generated) and S.bIdx (WorldStructures.buildIndex) are constants of the world the match is on: built whole
## before the match starts, and replaced whole (never written in place) by the calm turn, so a snapshot's reference
## keeps its world's. A packed array is shared by reference, not copied on write: a write in place to either would be a
## desync, which rollback_check finds. A building's and a tree's generation fields are shared through their `g`.
## The records in S.buildings and S.trees are shared too (their classes' SNAPSHOT says so), with the arrays that hold them:
## a snapshot copies their per-tick fields as the packed arrays above (bFdmg, bG and tG shallow), and afterRestore()
## points the records at the restored arrays. Neither array is changed in place during play: the calm turn replaces both.
const SNAPSHOT: Dictionary = {"share": ["base", "bIdx", "buildings", "trees", "hold", "bBound", "tBound", "frame0", "bDir", "fieldRecs"], "shallow": ["bFdmg", "bG", "tG"]}

static var _b0: BuildingGen = _seal(BuildingGen.new())   # the generation fields of a building not yet written (sealed)
static var _t0: TreeGen = _seal(TreeGen.new())
static var _fresh: Array = []   # the generation records made since the last seal (not state: sealing never changes a value)


static func _seal(gen):
	gen.sealed = true
	return gen


## Seal the generation records made since the last call: from now on a write to one copies it first. SimCore.step and
## each piece of a match's start call it at their end, so a record is sealed before any snapshot can share it.
static func sealFresh() -> void:
	if _fresh.is_empty():
		return
	for gen in _fresh:
		gen.sealed = true
	_fresh.clear()


const TREE_PLACE: int = 16            # columns a tree bucket is wide
static var treeWalkAll: bool = false  # checks only: a lookup by place hands back every tree, the old walk
static var treeLooks: int = 0         # checks only: trees handed back by those lookups; never state
static var treeKeepIndex: bool = false  # checks only: a rollback that puts records back keeps the buckets (the fault)


## Every tree that can be within r of x, ascending: the caller keeps its own distance test, so it does what a walk of every
## tree did, in the same order. Records this state does not own (a tool's hand-built trees) are all handed back.
func treesNear(x: float, r: float) -> PackedInt32Array:
	var n: int = trees.size()
	var nc: int = SimConst.NC
	var col: float = SimConst.COL
	var out := PackedInt32Array()
	var own: bool = bound() and tBurn.size() == n and (n == 0 or (trees[0]._h == hold and trees[n - 1]._h == hold))
	if treeWalkAll or not own or r * 2.0 >= float(nc - 4 * TREE_PLACE) * col:
		for i in range(n):
			out.append(i)
	else:
		if hold.tPlace.is_empty():
			_placeTrees()
		var c: int = int(floor((SimWrap.wrap(x) - r) / col)) - 1
		var last: int = int(floor((SimWrap.wrap(x) + r) / col)) + 1
		while c <= last:
			var w: int = posmod(c, nc)
			var k: int = w / TREE_PLACE
			out.append_array(hold.tPlace[k])
			c += mini((k + 1) * TREE_PLACE, nc) - w
		out.sort()
	treeLooks += out.size()
	return out


## The trees by place, made at the first lookup after a bind: a tree's place does not change in a match (a moved one drops it).
func _placeTrees() -> void:
	var nc: int = SimConst.NC
	var by: Array = []
	for k in range((nc + TREE_PLACE - 1) / TREE_PLACE):
		by.append(PackedInt32Array())
	for i in range(trees.size()):
		var k: int = mini(int(SimWrap.wrap(trees[i].x) / SimConst.COL), nc - 1) / TREE_PLACE
		var a: PackedInt32Array = by[k]
		a.append(i)
		by[k] = a
	hold.tPlace = by


## Bind the records in S.buildings and S.trees to a new Hold: their per-tick fields move into this state's arrays, at
## their indices. A record bound to this state's hold is bound again in place (the calm turn's kept buildings stay the
## same objects), and its old hold is marked `moved`, so restoring an earlier snapshot binds it back (afterRestore). A
## record bound to another hold is copied first; with `fresh`, so is one not bound yet, so a record a cached plan holds
## (the calm turn's prepared buildings and trees) keeps its values for a replay. The arrays are new (S.buildings and
## S.trees too), so no snapshot's is changed. SimCore binds at the end of a match's start and of any tick that replaced
## the arrays (bindCheck); the calm turn binds with `fresh` once it has swapped them.
func bindStructures(fresh: bool = false) -> void:
	var h := Hold.new()
	h.owner = get_instance_id()
	var n: int = buildings.size()
	var bs: Array = []
	bs.resize(n)
	h.hp.resize(n); h.alive.resize(n); h.fmask.resize(n); h.fdmg.resize(n); h.marks.resize(n)
	h.fled.resize(n); h.popAlive.resize(n); h.wear.resize(n); h.taken.resize(n); h.g.resize(n)
	for i in range(n):
		var b: Building = buildings[i]
		var o: Building = b
		if b._h != null and b._h == hold:
			hold.moved = true
		elif fresh or b._h != null:
			o = Building.new()
			o.g = b.g
		h.hp[i] = b.hp; h.alive[i] = 1 if b.alive else 0; h.fmask[i] = b.fmask; h.fdmg[i] = b.fdmg; h.marks[i] = b.marks
		h.fled[i] = b.fled; h.popAlive[i] = b.popAlive; h.wear[i] = b.wear; h.taken[i] = b.taken; h.g[i] = b.g
		o._h = h
		o._i = i
		bs[i] = o
	var m: int = trees.size()
	var ts: Array = []
	ts.resize(m)
	h.tAlive.resize(m); h.tBurn.resize(m); h.tG.resize(m)
	if frame != null:
		_bindPoses(h, n)
	for i in range(m):
		var t: TreeState = trees[i]
		var o: TreeState = t
		if t._h != null and t._h == hold:
			hold.moved = true
		elif fresh or t._h != null:
			o = TreeState.new()
			o.g = t.g
		h.tAlive[i] = 1 if t.alive else 0; h.tBurn[i] = t.burn; h.tG[i] = t.g
		o._h = h
		o._i = i
		ts[i] = o
	buildings = bs
	trees = ts
	bBound = bs
	tBound = ts
	hold = h
	bHp = h.hp; bAlive = h.alive; bFmask = h.fmask; bFdmg = h.fdmg; bMarks = h.marks
	bFled = h.fled; bPopAlive = h.popAlive; bWear = h.wear; bTaken = h.taken; bG = h.g
	tAlive = h.tAlive; tBurn = h.tBurn; tG = h.tG


## A field world's poses: the plan's in the first frame, as planet points, and the poses from the frame as it is now.
func _bindPoses(h: Hold, n: int) -> void:
	if bX.size() != n:   # each building's planet point, World's (S.bDir, where it was laid), or from its record in the first frame for one World didn't lay; and its pose in the frame as it is now
		var laid: bool = bDir.size() == n * 3
		if not laid:
			bDir = PackedFloat64Array()
			bDir.resize(n * 3)
		bX = PackedFloat64Array()
		bZ = PackedFloat64Array()
		bJ = PackedFloat64Array()
		bX.resize(n)
		bZ.resize(n)
		bJ.resize(n * 4)
		SimBox.framePair(self)
		for i in range(n):
			if not laid:
				var g0: BuildingGen = buildings[i].g
				SimField.placeIn(frame0, g0.x, g0.z)
				bDir[i * 3] = SimField.ox; bDir[i * 3 + 1] = SimField.oy; bDir[i * 3 + 2] = SimField.oz
			SimField.strip(self, bDir[i * 3], bDir[i * 3 + 1], bDir[i * 3 + 2])
			bX[i] = SimField.sx
			bZ[i] = SimField.sz
			SimBox.footQ(self, i, bDir[i * 3], bDir[i * 3 + 1], bDir[i * 3 + 2])
	h.bX = bX
	h.bZ = bZ
	h.bJ = bJ


## Bind again when S.buildings or S.trees is not the array last bound (a match's start, a world's tool): cheap otherwise.
func bindCheck() -> void:
	if hold == null or not is_same(buildings, bBound) or not is_same(trees, tBound):
		bindStructures()


## True when hash.gd and the like read the per-tick fields from this state's arrays (a snapshot's records are bound to
## the live state's hold, so a snapshot is read this way); false for records not bound yet, read as records.
func bound() -> bool:
	return hold != null and is_same(buildings, bBound) and is_same(trees, tBound)


## The restore hook (net/snapshot.gd restore): point the shared records at this state's restored arrays, and put back
## the generation records of the restored tick when they differ from the ones the records hold. When a later bind moved
## some of its records to another hold (the calm turn), every record is bound back, and that hold is marked moved in
## turn (a snapshot taken after the turn binds them forward again). A hold another state owns
## (a snapshot restored into a state it was not taken from) is not moved: this state gets records of its own.
func afterRestore() -> void:
	if hold == null:
		return
	if hold.owner != get_instance_id():
		_rebuildRecords()
		return
	var h: Hold = hold
	var gSame: bool = h.g == bG and h.tG == tG   # the records' g are the hold's (an engine compare of references)
	if (h.moved or not gSame) and not treeKeepIndex:   # records go back to other places, so the trees' buckets go
		h.tPlace = []
	h.hp = bHp; h.alive = bAlive; h.fmask = bFmask; h.fdmg = bFdmg; h.marks = bMarks
	h.fled = bFled; h.popAlive = bPopAlive; h.wear = bWear; h.taken = bTaken; h.g = bG
	h.tAlive = tAlive; h.tBurn = tBurn; h.tG = tG
	h.bX = bX; h.bZ = bZ; h.bJ = bJ
	if h.moved:
		for i in range(buildings.size()):
			var b: Building = buildings[i]
			if b._h != h:
				b._h.moved = true
				b._h = h
				b._i = i
			b.g = bG[i]
		for i in range(trees.size()):
			var t: TreeState = trees[i]
			if t._h != h:
				t._h.moved = true
				t._h = h
				t._i = i
			t.g = tG[i]
		h.moved = false
	elif not gSame:
		for i in range(buildings.size()):
			buildings[i].g = bG[i]
		for i in range(trees.size()):
			trees[i].g = tG[i]


## New records for this state, from its arrays (afterRestore's rare case).
func _rebuildRecords() -> void:
	var bs: Array = []
	for i in range(buildings.size()):
		var o := Building.new()
		o.g = bG[i]
		o._hp = bHp[i]; o._alive = bAlive[i] != 0; o._fmask = bFmask[i]; o._fdmg = bFdmg[i]; o._marks = bMarks[i]
		o._fled = bFled[i]; o._popAlive = bPopAlive[i]; o._wear = bWear[i]; o._taken = bTaken[i]
		bs.append(o)
	var ts: Array = []
	for i in range(trees.size()):
		var o := TreeState.new()
		o.g = tG[i]
		o._alive = tAlive[i] != 0; o._burn = tBurn[i]
		ts.append(o)
	buildings = bs
	trees = ts
	bindStructures()


## A state's buildings' and trees' per-tick fields and generation records (bindStructures): the arrays of the state it
## was bound for, pointed at that state's restored arrays by afterRestore. Holds no record, so no reference cycle.
class Hold:
	const SNAPSHOT: Dictionary = {"shared": true}
	var bX := PackedFloat64Array()   # a field world's poses (empty on any other: the record's own x and z)
	var bZ := PackedFloat64Array()
	var bJ := PackedFloat64Array()   # ... and footprints, four numbers each (empty on any other: square)
	var tPlace: Array = []        # the trees by place (treesNear), made at its first use
	var owner: int = 0            # the instance id of the state it was bound for
	var moved: bool = false       # a later bind (or restore) bound some of its records to another hold
	var hp := PackedFloat64Array()
	var alive := PackedByteArray()
	var fmask := PackedInt64Array()
	var fdmg: Array = []
	var marks := PackedInt64Array()
	var fled := PackedFloat64Array()
	var popAlive := PackedFloat64Array()
	var wear := PackedFloat64Array()
	var taken := PackedFloat64Array()
	var g: Array = []
	var tAlive := PackedByteArray()
	var tBurn := PackedFloat64Array()
	var tG: Array = []


class Game:
	var ko = null            # the fighter that was KO'd, or null
	var koT: float = 0.0
	var ts: float = 1.0
	var clash = null         # Clash or null
	var seed: float = 1.0
	var timeCap: bool = false  # the brink chapter's override: the 11:00 time-cap event sets it, and every decisive exchange is a finisher


## I2a (intent v2): the action state derived from a fighter's intents (sim/core/act.gd). Integers and bools.
class ActState:
	var v2: bool = false          # the fighter's intents are v2: the stance and this state follow the held fields
	var queue: Array = []         # pending requests, oldest first: [weight, mode, entry, tick]
	var guardSince: int = -1      # S.tick when the guard went up, -1 while it is down
	var dodgeTick: int = -100000  # S.tick of the last dodge (SimAct.NEVER)
	var dodgeCool: int = 0        # ticks until the next dodge cancel
	var burstCool: int = 0        # ticks until the next burst
	var mode: int = 0             # 0 physical, 1 energy
	var assist: int = 0           # SimAct.ASSISTS bit flags, from the setup
	var formReady: bool = false   # a tier is ready and waits for the transform (ladder.json manualTierUp)
	var burstFired: bool = false  # the burst already fired on this power press
	var flow: int = 0             # the agency pass: the flow count that timed presses build (the director owns its rule; SimAct.setFlow)
	var breakIn: int = -1         # the break: ticks until a transformation's tier-up lands (SimPause gather), -1 for none
	var dirI: PackedInt32Array = PackedInt32Array()   # the director's per-fighter integers (DirInterrupt: lockouts, openings, staleness); it sizes and owns them


## The intro phase (sim/core/intro.gd). Integers.
class IntroState:
	var left: int = 0         # pre-clock ticks left (0: no intro, or it is over)
	var t: int = 0            # pre-clock ticks played
	var landed: int = 0       # a bit per slot: he has touched down
	var scenario: int = -1    # the composed intro: the template's index in data/fight/intro.json (-1: none is played) ...
	var first: int = 0        # ... the slot that arrives first ...
	var gap: int = 0          # ... the ticks between the first landing and the second fall ...
	var picks: int = 0        # ... and the part in each slot (SimIntro.flatten)
	var clock: int = 0        # ... and its length in ticks (the template's, bent by the facts)
	var dug: int = 0          # a bit per slot: his entrance crater is dug
	var notes: Array = []     # the composer's reasons, waiting for the first pre-clock tick's feed (output only, not hashed)
	var gestures: Array = []  # the facts' gestures, [tick, slot, intent, point] (events only: they touch no state; not hashed)
	var facts: Dictionary = {}   # the setup's facts as given (in the replay header): read for the events' tags only, not hashed


## Q10: pausing set pieces (sim/core/pause.gd). Integers; a tick is a real tick, frozen or live.
class PauseState:
	var left: int = 0         # frozen ticks left in the running pause (0: none)
	var kind: int = 0         # SimPause.KINDS index of the running or the last pause
	var version: int = 0      # SimPause.VERSIONS index of it
	var actor: int = -1       # its fighter's slot, -1 for the time cap
	var bank: int = 0         # the bank, in ticks
	var acc: int = 0          # the bank's accrual remainder (SimPause.liveTick)
	var sinceEnd: int = 0     # live ticks since the last pause ended (SimPause.LONG_AGO before the first)
	var seen: int = 0         # bit slot * 4 + kind: the slot has asked for a set piece of the kind (its first may play in full)
	var total: int = 0        # ticks paused so far this match (QA: at most 2.5 s per minute)
	var count: int = 0        # pauses so far


## M1: the fight's mood (sim/core/mood.gd). Integers only; the unit is 1/60 of a mood point.
class MoodState:
	var t: int = 0            # non-frozen ticks the component has run
	var sec: int = 0          # its seconds (the 1 Hz style steps)
	var v: int = 0            # the mood, 0 to range
	var band: int = 0         # 0 calm, 1 tense, 2 frenzied
	var cand: int = 0         # the band the mood is in, while it differs from band ...
	var candT: int = 0        # ... and the ticks it has stayed there (the dwell)
	var act: int = 1          # the act announced so far (act_change); SimMood.act() is the live value
	var beats: int = 0        # act beats so far (mood.json actBeats): act = 1 + beats, until actBeats.formSteps
	var breaks: int = 0       # Q10: the region breaks among them (the act's additive part under actBeats.formSteps)
	var onceMask: int = 0     # the once-per-match beats already counted (SimMood.ONCE bits)
	var cause: int = 0        # the last beat's cause (SimMood.CAUSES index)
	var aggression: int = 1000  # output, permille: the director's scale (Encounter's Q4)
	var crowd: int = 0        # output: 0 excited, 1 nervous, 2 fleeing
	var casGiven: int = 0     # casualty impulse given so far, in units
	var lastCombo: int = 0    # the running exchange's chain count last tick


## M1: one fighter's play style (sim/core/mood.gd): a 60 s window of one-second buckets of 11 counters, match totals and
## the label with its holds.
class StyleState:
	var cur := PackedInt64Array()       # this second's counters (packed: a snapshot copies each array in one block)
	var buckets := PackedInt64Array()   # 60 seconds x 11, a ring
	var bi: int = 0
	var filled: int = 0
	var win := PackedInt64Array()       # the window's sums
	var total := PackedInt64Array()     # match-long sums
	var label: int = -1       # the current label (SimMood.LABELS index), -1 none
	var leaveT: int = 0       # seconds the current label's leave condition has held
	var enterT := PackedInt64Array()    # per label: seconds its enter condition has held
	var leftAt := PackedInt64Array()    # per label: the second it last ended
	var shiftAt: int = 0      # the second the current label began (entry or shift): a shift waits minGapS from it
	var runKind: int = -1     # the current run of one attack kind ...
	var runLen: int = 0
	var runMax: int = 0       # ... and the match's longest
	var sigLanded: int = 0    # signatures that landed (match-long)


## A field world's line (sim/core/field.gd): a great circle, the point at strip x0 and the heading there. seed and gen name the field.
class Frame:
	const HASHED: Array = ["px", "py", "pz", "tx", "ty", "tz", "x0"]
	var px: float = 0.0
	var py: float = 0.0
	var pz: float = 0.0
	var tx: float = 0.0
	var ty: float = 0.0
	var tz: float = 0.0
	var x0: float = 0.0
	var seed: int = 0
	var gen: int = 3

	func copy():
		var c = get_script().new()
		c.px = px; c.py = py; c.pz = pz; c.tx = tx; c.ty = ty; c.tz = tz; c.x0 = x0; c.seed = seed; c.gen = gen
		return c


## The turntable's state (sim/core/swing.gd): rate deg/s now, left degrees to go (signed: above 0 the heading turns toward the camera), way its sign, n swings so far, restT the tick it must rest by or -1; the plan (kind, deg its size, ticks, the ramps, ptick degrees a tick at the peak, cruise) and its clock tau.
class Swing:
	var active: bool = false
	var rate: float = 0.0
	var left: float = 0.0
	var way: float = 1.0
	var cause: String = ""
	var n: int = 0
	var restT: int = -1
	var pivotHeld: bool = false
	var pivotX: float = 0.0
	var age: int = 0
	var clamps: int = 0
	var kind: int = 0
	var deg: float = 0.0
	var ticks: float = 0.0
	var rampIn: float = 0.0
	var rampOut: float = 0.0
	var ptick: float = 0.0
	var r0: float = 0.0
	var cruise: float = 0.0
	var tau: float = 0.0
	var motion: String = "full"
	var poseK: int = -1         # the far poses after a rest with places everywhere (SimSwing._posesFar): the next building, -1 none
	var layN: int = 0           # the marks near the pair in a swing (SimSwing._layNear): where the next share starts
	var layNearOn: bool = false # a crack or a scorch is near enough to lay
	var waterWarm: int = 0      # water's flow waits while this many more of its columns are read (SimSwing.waterHeld)
	var waterSeen: int = 0      # columns in the water windows when last looked, to see one open wide
	var layK: int = -1          # the marks' lay after a rest (SimSwing._layMarks): how far out from layC it has come, -1 none
	var layC: int = 0
	var nextDeg: float = 0.0
	var nextCause: String = ""
	var nextRate: float = 0.0
	var nextBlow: bool = false
	var nextHeld: bool = false
	var nextX: float = 0.0
	var nextRest: int = -1
	var nextMin: float = 0.0     # the walls (ADR 0015): the least angle the waiting swing may be cut to and still be taken (hashed only with S.wallsOn)
	var capWho: PackedStringArray = PackedStringArray()   # the players (Fighter.keys) whose ground this turn may not slide faster than capSpeed, any number of them (SimSwing.capLimit); hashed only while it holds any
	var capSpeed: float = 0.0


class Clash:
	var A = null
	var D = null
	var t0: float = 0.0
	var dur: float = 0.0
	var aw: bool = false
	var mid: float = -1.0     # the beam struggle's meeting point, 0 at A's hands to 1 at D's (Encounter writes it); -1 none


class DirS:
	var ex = null            # Exchange or null
	var cool: float = 0.0
	var stop: float = 0.0
	var lastLaunch: String = ""
	var lastLaunch2: String = ""
	var sinceBrunt: float = 0.0       # B2: planner launches with a building in reach that chose something else since the last brunt
	var lastBrunt: float = -1.0       # B2: the building index of the last brunt
	var exN: int = 0          # D1a: exchanges started this match (the exchange index for keyed draws, SimRng.keyed)
	var biomeT: PackedFloat64Array = PackedFloat64Array()   # location variety: seconds of fight per biome (DirLocation.BIOMES order), sized by the director
	var craterT: PackedFloat64Array = PackedFloat64Array()   # Encounter's slice (a) (granted line): the director owns it
	# D1, fighters in depth: the director's own, read and written only by it, hashed only with depth on (SimHash.collect)
	var lineSin: float = 0.0   # the sine of the angle of the brawl's line to the street
	var lineSide: int = 0      # which way the line is turned (+1 or -1; 0 none)
	var carryZ: float = 0.0    # the carry's depth part, units a second
	var homeWait: int = 0      # ticks with no stick held, before the ease home
	var sideT: int = 0         # ticks left of a sidestep
	var sideWay: int = 0       # the sidestep's way (+1 toward the camera, -1 away; 0 none)


class World:
	var pop0: float = 0.0
	var present: float = 0.0          # the people present at the stage's start: the budget and the ceiling are shares of it (pop0 in versus)
	var peopleLeft: float = -1.0      # the most people the run may still lose (-1: no limit, as in versus)
	var casualties: float = 0.0       # retired (CD-05): nobody dies, so it stays 0 until the counter leaves the state, the hash and its readers (bystanders.md section 2)
	var mass0: float = 0.0            # the arena's structure mass at the stage's start (WorldBrunt.massOf summed): what the meters' destruction gains are normalised by, and the budget and the ceiling are shares of
	var massLost: float = 0.0         # the structure mass brought down so far (the ceiling's running total)
	var structuresLost: float = 0.0
	var craters: float = 0.0
	var slides: float = 0.0           # knockback slides that have ended (the HUD's other mark counter)
	var evacuated: float = 0.0        # civilians who fled instead of dying (over budget or at the ceiling); they never return
	var cbBuckets := PackedFloat32Array()   # structure mass brought down per second of match time, 61 buckets (the rolling budget window)
	var cbSec: float = 0.0            # the last second index the window has advanced to
	var cbSum: float = 0.0            # sum of the window
	var maxTier: float = 1.0          # highest tier either fighter has reached this match (the cumulative ceiling)
	var evtKind: String = ""          # the open set piece ("slide", "chain", ...) or ""
	var evtLeft: float = 0.0          # what the open set piece may still borrow, in people
	var evtToken: float = 0.0         # its token; 0 when none is open
	var evtDead: float = 0.0          # casualties the open set piece has caused
	var evtEvac: float = 0.0          # civilians it has made flee
	var tokenSeq: float = 0.0         # token counter
	var heavyX: float = -1.0          # x of the latest heavy event (the district flight flees from it)
	var heavyT: float = -1.0e9        # its match time
	var lotAcc := PackedFloat32Array()      # per building: evacuees not yet reported in an evacuate event (district flight lots)
	var stateT: float = 0.0           # match time of the last collateral_state event
	var farMask: int = 0              # a bit for each far place posed (World's WorldCollateral.wakeFar; plans.farPeople), hashed only when set
	var fallTick: float = -1.0        # scratch for the implode event cap of one blast (not hashed)
	var fallN: float = 0.0
	var fallFold: float = 0.0


## One dug crater, kept for replay seek and snapshots (docs/architecture/fx-events.md). The renderer rebuilds a bowl
## in depth from these; the heightfield alone only holds the z = 0 slice.
## One knockback slide, kept for replay seek and snapshots (docs/world/knockback-slide.md).
class Slide:
	var pop: float = 0.0      # civilians killed by this slide
	var x0: float = 0.0       # where the fighter touched down
	var x1: float = 0.0       # where he stopped or left the ground
	var z0: float = 0.0       # L0: the furrow's depth at each end
	var z1: float = 0.0
	var hw: float = 0.0       # trench half width
	var depth: float = 0.0    # trench depth at the start
	var energy: float = 0.0   # the impact energy the slide came from
	var t: float = 0.0        # match time at the end
	var owner: float = -1.0   # slot of the fighter who launched him, or -1
	var surface: float = 0.0  # 1 when it started on pavement (city or village), else 0


class Crater:
	var special: float = 0.0  # 1 for a signature, finisher, break launch or beam clash (the big marks)
	var x: float = 0.0        # centre, world x
	var y: float = 0.0        # ground height at the centre before the dig
	var r: float = 0.0        # bowl radius (the rim crest is at r)
	var depth: float = 0.0    # applied bowl depth below y (already limited by the local relief cap)
	var rim: float = 0.0      # rim height above the surrounding ground
	var energy: float = 0.0   # the impact-energy scalar the size came from
	var cause: String = ""    # "impact", "beam" or "powerup"
	var owner: float = -1.0   # slot of the fighter that caused it, or -1
	var t: float = 0.0        # match time
	var skid: float = 0.0     # signed offset of the furrow's tail from x (0: no furrow); the furrow runs into the bowl
	var sdepth: float = 0.0   # furrow depth at the bowl end


## A building. Its generation fields (where it stands, its size and kind, its people at the start) are constants of the
## world it was built in, so they live apart in its BuildingGen `g`; a write to a sealed g (any g once the tick or match
## piece that made it is over) gives this building a fresh copy first, so a g a snapshot holds never changes (the calm
## turn's renumbering of districts and indices writes this way). Its per-tick fields, once SimState.bindStructures has
## bound it, live in its state's packed arrays at its index `_i` (through the Hold `_h`); before that, in its own `_`
## fields (a record a world's generation or a tool makes). Every field reads and writes as a field of the building, as
## before. The record itself is shared by every rollback snapshot of the state (net/snapshot.gd reads SNAPSHOT).
class Building:
	const TICK: Array = ["hp", "alive", "fmask", "fdmg", "marks", "fled", "popAlive", "wear", "taken"]
	const SNAPSHOT: Dictionary = {"shared": true}
	var g: BuildingGen = SimState._b0   # the generation fields (shared, copy on write)
	var _h: Hold = null       # the hold it is bound to (null: not bound, its fields are its own)
	var _i: int = 0           # its index in the hold's arrays
	var _hp: float = 0.0
	var _alive: bool = true
	var _fmask: int = 1
	var _fdmg := PackedFloat32Array()
	var _marks: int = 0
	var _fled: float = 0.0
	var _popAlive: float = 0.0
	var _wear: float = 0.0
	var _taken: float = 0.0
	var district: int:          # D1: the district it stands in (index over all settlements), set at generation
		get: return g.district
		set(v): _w().district = v
	var shape: String:          # D1: the render shape (settlements.json shapes)
		get: return g.shape
		set(v): _w().shape = v
	var landmark: int:          # D1: 1-based landmark index (0 none)
		get: return g.landmark
		set(v): _w().landmark = v
	var floors: int:            # floor count (world/brunt.gd floorCount), set at generation
		get: return g.floors
		set(v): _w().floors = v
	var fmask: int:           # one bit per standing floor, bit 0 the ground floor
		get: return _fmask if _h == null else _h.fmask[_i]
		set(v):
			if _h == null: _fmask = v
			else: _h.fmask[_i] = v
	var fdmg: PackedFloat32Array:   # damage per floor, allocated on the first local hit (empty before); bound, a snapshot shares it, so it is copied before a write in place (World's floor writes)
		get: return _fdmg if _h == null else _h.fdmg[_i]
		set(v):
			if _h == null: _fdmg = v
			else: _h.fdmg[_i] = v
	var idx: int:             # index in S.buildings (set at generation and by the calm turn; not hashed)
		get: return g.idx
		set(v): _w().idx = v
	var place: int:           # the place it stands in: its settlement index today, the planet's place id (set at generation; not hashed: the world hash covers it)
		get: return g.place
		set(v): _w().place = v
	var marks: int:           # World: sends that have struck it (repeats escalate: each mark is one tier higher for the next send, at most two); counted only with brunt.json repeatMarks above 0; hashed when not 0
		get: return _marks if _h == null else _h.marks[_i]
		set(v):
			if _h == null: _marks = v
			else: _h.marks[_i] = v
	var plan: int:            # its index in that place's plan (the plan is seeded, so the same building has the same index every time; not hashed)
		get: return g.plan
		set(v): _w().plan = v
	var fled: float:          # people who left in the district flight so far (capped at WorldCollateral.FLIGHT_MAX of pop)
		get: return _fled if _h == null else _h.fled[_i]
		set(v):
			if _h == null: _fled = v
			else: _h.fled[_i] = v
	var z: float:             # depth of the building's centre from the fighter plane (negative: behind), world units
		get: return g.z if _h == null or _h.bZ.is_empty() else _h.bZ[_i]
		set(v): _w().z = v
	var d: float:             # footprint depth
		get: return g.d
		set(v): _w().d = v
	var row: float:           # 0 foreground, 1 front street (the fighter plane's row for collisions), 2 mid, 3 back
		get: return g.row
		set(v): _w().row = v
	var x: float:
		get: return g.x if _h == null or _h.bX.is_empty() else _h.bX[_i]
		set(v): _w().x = v
	var fax: float:           # its footprint as drawn, in the line as it is now (SimBox): the first frame's strip x at it (fax, faz) and strip z (fbx, fbz); (1, 0) and (0, 1) off a field world and on the first frame's line. Derived: not hashed
		get: return 1.0 if _h == null or _h.bJ.is_empty() else _h.bJ[_i * 4]
	var faz: float:
		get: return 0.0 if _h == null or _h.bJ.is_empty() else _h.bJ[_i * 4 + 1]
	var fbx: float:
		get: return 0.0 if _h == null or _h.bJ.is_empty() else _h.bJ[_i * 4 + 2]
	var fbz: float:
		get: return 1.0 if _h == null or _h.bJ.is_empty() else _h.bJ[_i * 4 + 3]
	var w: float:
		get: return g.w
		set(v): _w().w = v
	var h: float:
		get: return g.h
		set(v): _w().h = v
	var maxhp: float:
		get: return g.maxhp
		set(v): _w().maxhp = v
	var hp: float:
		get: return _hp if _h == null else _h.hp[_i]
		set(v):
			if _h == null: _hp = v
			else: _h.hp[_i] = v
	var alive: bool:
		get: return _alive if _h == null else _h.alive[_i] != 0
		set(v):
			if _h == null: _alive = v
			else: _h.alive[_i] = 1 if v else 0
	var kind: String:
		get: return g.kind
		set(v): _w().kind = v
	var pop: float:
		get: return g.pop
		set(v): _w().pop = v
	var seed: float:
		get: return g.seed
		set(v): _w().seed = v
	var popAlive: float:
		get: return _popAlive if _h == null else _h.popAlive[_i]
		set(v):
			if _h == null: _popAlive = v
			else: _h.popAlive[_i] = v
	var wear: float:           # the unshown wear a building has taken from shots (WorldBlast.shotBuilding): 0 or more while it only scorches, -1 once it has shown
		get: return _wear if _h == null else _h.wear[_i]
		set(v):
			if _h == null: _wear = v
			else: _h.wear[_i] = v
	var taken: float:          # the projectile meeting (SimMeet adds what each meeting cost it; World's strength reads it): energy units, 0 untouched
		get: return _taken if _h == null else _h.taken[_i]
		set(v):
			if _h == null: _taken = v
			else: _h.taken[_i] = v

	func _w() -> BuildingGen:
		if g.sealed:
			g = g.copy()
			SimState._fresh.append(g)
			if _h != null:   # bound: the state's array holds it too, and a snapshot's restore puts back the one it had
				_h.g[_i] = g
		return g


## A building's generation fields (Building.g): constants of the world it stands in, shared by every snapshot. Sealed
## (SimState.sealFresh) at the end of the tick or match piece that made it; Building copies it before a write after that.
class BuildingGen:
	const SNAPSHOT: Dictionary = {"shared": true}
	const FIELDS: Array = ["district", "shape", "landmark", "floors", "idx", "place", "plan", "z", "d", "row", "x", "w", "h", "maxhp", "kind", "pop", "seed"]
	var sealed: bool = false
	var district: int = 0
	var shape: String = ""
	var landmark: int = 0
	var floors: int = 1
	var idx: int = 0
	var place: int = -1
	var plan: int = -1
	var z: float = 0.0
	var d: float = 0.0
	var row: float = 1.0
	var x: float = 0.0
	var w: float = 0.0
	var h: float = 0.0
	var maxhp: float = 0.0
	var kind: String = ""
	var pop: float = 0.0
	var seed: float = 0.0

	func copy() -> BuildingGen:
		var c := BuildingGen.new()
		c.district = district; c.shape = shape; c.landmark = landmark; c.floors = floors; c.idx = idx; c.place = place
		c.plan = plan; c.z = z; c.d = d; c.row = row; c.x = x; c.w = w; c.h = h; c.maxhp = maxhp; c.kind = kind
		c.pop = pop; c.seed = seed
		return c


## A tree: its place and height are constants of its world, in its TreeGen `g`, and its per-tick fields live in its
## state's arrays once bound, as a Building's.
class TreeState:
	const TICK: Array = ["alive", "burn"]
	const SNAPSHOT: Dictionary = {"shared": true}
	var g: TreeGen = SimState._t0
	var _h: Hold = null
	var _i: int = 0
	var _alive: bool = true
	var _burn: float = 0.0
	var x: float:
		get: return g.x
		set(v):
			_w().x = v
			if _h != null:
				_h.tPlace = []
	var h: float:
		get: return g.h
		set(v): _w().h = v
	var alive: bool:
		get: return _alive if _h == null else _h.tAlive[_i] != 0
		set(v):
			if _h == null: _alive = v
			else: _h.tAlive[_i] = 1 if v else 0
	var burn: float:
		get: return _burn if _h == null else _h.tBurn[_i]
		set(v):
			if _h == null: _burn = v
			else: _h.tBurn[_i] = v

	func _w() -> TreeGen:
		if g.sealed:
			g = g.copy()
			SimState._fresh.append(g)
			if _h != null:
				_h.tG[_i] = g
		return g


class TreeGen:
	const SNAPSHOT: Dictionary = {"shared": true}
	const FIELDS: Array = ["x", "h"]
	var sealed: bool = false
	var x: float = 0.0
	var h: float = 0.0

	func copy() -> TreeGen:
		var c := TreeGen.new()
		c.x = x
		c.h = h
		return c


class Beam:
	var A = null
	var ox: float = 0.0
	var oy: float = 0.0
	var ux: float = 0.0
	var uy: float = 0.0
	var len: float = 0.0
	var p: float = 0.0
	var t: float = 0.0
	var life: float = 0.0
	var w: float = 0.0
	var variant: String = ""
	var col: String = ""
	var pw: float = 1.0          # beam-power scalar, fixed at fire time (WorldCrater.beamPower)
	var struck: bool = false     # has this beam already dug its ground-strike crater?
	var oz: float = 0.0          # L0: the depth at the beam's origin ...
	var zs: float = 0.0          # ... and its change per unit of length
	var sf: float = 1.0          # step 2, the tier gate (balance-targets.md §15): the structure-damage factor at fire time
	var cap: int = -1            # ... buildings this beam may level (-1: no cap); past it they are left at 25% hp
	var levelled: int = 0        # ... and how many it has levelled so far
	var cross: int = 0           # 2v2 (sim/core/cross.gd): the bodies of the other fight it has met, a bit each by starting slot
	var first: String = ""       # ... the keys of the other fight's enemy first on its line now: his warning
	var stopAt: float = -1.0     # ... how far along it stopped on one, -1 while it hasn't
	var sv: float = 0.0          # the beam in space (Encounter's brief 2 trial, DirBeamSpace): its front's speed, units a tick (0: today's beam)
	var hw: float = 0.0          # ... the half-width that hits
	var stage: int = 0           # ... its stage
	var touched: int = 0         # ... bodies its front has crossed, a bit each
	var dealt: float = 0.0       # ... damage given to its rival so far (the front's share and the hold's)
	var whole: float = 0.0       # ... the whole hit on him, as the front's blow scaled it (today's HIT for the pair)
	var holdT: int = 0           # ... the hold its holdShare is spread over, in ticks
	var hitAny: bool = false     # ... it touched someone (hit, guard, block)
	var passed: bool = false     # ... it passed through a body that couldn't act
	var clashing: bool = false   # ... its front met the rival's: the struggle has it
	var off: float = -1.0        # ... the target's distance from its line as the front passed him (-1: never passed)
	var reachS: float = 0.0      # ... its reach, before the ground stopped it
	var segOn: bool = false      # the beam stream (sim/core/beam_seg.gd, brief 6): this beam is a chain of segments
	var seg := PackedFloat64Array()   # ... its segments, oldest (the front) first: x, y from the origin, velocity a tick, emission step
	var segK: int = 0            # ... segments emitted so far
	var segT: int = 0            # ... steps taken
	var aimX: float = 0.0        # ... the aim now (a unit vector), turned at its stage's rate
	var aimY: float = 0.0
	var emitLeft: int = 0        # ... emissions to come (the hold)
	var segTop: bool = false     # ... the move's top stage (the slower turn)
	var fpx: float = 0.0         # ... the front where the last step found it (the meeting test's sweep)
	var fpy: float = 0.0
	var segCell: Dictionary = {}   # ... (stream-carve) the places it has carved, cells of SimBeamSeg.GRID: key -> the segment that carved it first, in the order carved
	var segCarved: int = 0       # ... how many places
	var segThru := PackedFloat64Array()   # ... its carry-on past the stop: the newest spent segment and when the carry-on began (SimBeamSeg.THRU)
	var touchX: float = -1.0     # beam_reach: where it first touched an enemy; -1 while it hasn't, and always with the switch off
	var touchZ: float = 0.0


## An energy blast in flight (sim/core/shots.gd). Timers are whole live ticks.
class Shot:
	var id: int = 0           # unique in the match, in firing order
	var owner: int = 0        # the slot whose shot it is (a deflect changes it)
	var kind: String = ""     # a kind in data/fight/shots.json
	var mode: int = 0         # SimShots.LINE, SEEK or LOB
	var x: float = 0.0        # wrapped
	var y: float = 0.0
	var z: float = 0.0        # depth; 0 until the depth switch-on
	var vx: float = 0.0       # units a second (a seeking or lobbed shot's is its last tick's movement, for the view)
	var vy: float = 0.0
	var tgt: int = -1         # SEEK: the slot it flies to
	var left: int = 0         # ticks left: to the arrival (SEEK, LOB) or of life (LINE)
	var total: int = 0        # ... of how many
	var x0: float = 0.0       # LOB: where it started ...
	var y0: float = 0.0
	var px: float = 0.0       # ... and the point it falls on
	var py: float = 0.0
	var power: float = 1.0    # what it trades with: opposing shots that meet each lose the other's power
	var dmg: float = 0.0      # what a plain hit does
	var group: int = 0        # shared by the shots of one volley (0: none), so a volley counts once
	var deflected: int = 0    # times it was sent back
	var passed: int = 0       # a bit per slot it has passed without stopping (a dodge): it is not offered to him again
	var ax: float = 0.0       # the spray: a seeking shot aims this far off its target's centre ...
	var ay: float = 0.0
	var arc: float = 0.0      # LOB: the height of its arc above the straight line
	var lastB: int = -1       # the building it last met and was let through (it is not offered to it again)
	var wild: bool = false    # deflected wild: it can hit any fighter, its owner too
	var safe: int = -1        # ... except this slot (who deflected it) ...
	var safeT: int = 0        # ... for this many ticks more
	var arm: int = 0          # MINE: ticks until it is armed
	var fuse: int = -1        # MINE: ticks until it blows, -1 while it is not set off
	var ground: bool = false  # MINE: it rests on the ground (else it hovers where it was laid)
	var life: int = 0         # ballistic (SimShots, shots.json "ballistic" enabled): live ticks left of a seeking or lobbed shot, whose `left` counts its arrival. 0 with the switch off; not in SimHash.SHOT until the switch's golden window
	var fresh: bool = true    # fired this tick: it moves from the next
	var dead: bool = false    # ended this tick: removed at the end of the shots' step
	var from: String = ""     # 2v2 (sim/core/cross.gd): a shot from outside, owner -1: its shooter's keys, in another fight
	var inT: int = -1         # ... the tick it came over: it starts on its new fight's next tick


class FeedLine:
	var t: float = 0.0
	var tag: String = ""
	var sub: String = ""


class Out:
	var feed: Array = []     # FeedLine
	var fx: Array = []       # FxEvent: this tick's cosmetic events; the host drains them


## A cosmetic event (fx.gd, docs/architecture/fx-events.md). Only the fields of its type are meaningful.
class FxEvent:
	var type: String = ""
	var x: float = 0.0
	var y: float = 0.0
	var n = 0                    # an int for most events, a float head count for evacuate and building_fall
	var col: String = ""
	var spd: float = 0.0
	var gr: float = 0.0
	var life: float = 0.0
	var r0: float = 0.0
	var face: float = 0.0
	var ground: float = 0.0
	var amount: float = 0.0
	var text: String = ""
	var dur: float = 0.0
	var k: float = 0.0
	var dt: float = 0.0
	var frozen: bool = false
	var r: float = 0.0           # crater: bowl radius
	var rGlass: float = 0.0      # beam_clash_end: the meeting wave's radius before the height cut (the towers' glass reaches this far), WorldStruggleMeet
	var dug: float = 0.0         # beam_clash_end: the energy the meeting crater dug (the wave's strength)
	var shape: String = ""       # beam_clash_end: what the ground took, "bowl", "scorch" or "air" ("ground" is the float above: a debris event's floor)
	var depth: float = 0.0       # crater: bowl depth
	var rim: float = 0.0         # crater: rim height
	var energy: float = 0.0      # crater: impact-energy scalar
	var skid: float = 0.0        # crater: signed furrow tail offset, 0 for none
	var cause: String = ""       # crater: "impact", "beam" or "powerup"
	var w: float = 0.0           # scorch: full width of the groove
	var power: float = 0.0       # scorch: beam-power scalar
	var variant: String = ""     # scorch: the beam's biome variant
	var tick: int = 0             # every event: S.tick when it was emitted
	var actor: float = -1.0      # wounds, tier_up, hide_start, found: the fighter's slot
	var attacker: float = -1.0   # damage: the hitter's slot, or -1
	var victim: float = -1.0     # damage: the hit fighter's slot
	var kind: String = ""        # damage: light, heavy, guard, beam or impact
	var number: bool = false     # damage: whether a damage number shows (hits do; landings and collisions do not)
	var tier: float = 0.0        # tier_up
	var onGround: bool = false   # tier_up: a ground-level power-up (it cratered the terrain)
	var cover: String = ""       # hide_start: submerged, canopy or ridge
	var winner: float = -1.0     # ko
	var winners: Array = []      # ko: the match's last, the winning team's starting slots (SimCross.winnersOf)
	var loser: float = -1.0      # ko
	var region: String = ""       # wounds: head, core, arms or legs
	var stage: int = 0            # wounds: 0 fresh, 1 bruised, 2 battered, 3 broken
	var owner: float = -1.0      # crater and scorch: firing fighter's slot, or -1; after, charge and the aura-coloured ring, spark and banner: the fighter whose aura it is (drawing only, outside FX_FIELDS: SimFx.slotOf)
	var special: bool = false    # crater: a special blow (the big marks)
	var x1: float = 0.0          # slide: where it ended
	var pop: float = 0.0         # slide: civilians it killed
	var b: float = -1.0          # evacuate, building_fall: the building's index
	var dest: float = -1.0       # evacuate: the building the people ran to (-1: out of the district for good)
	var spdOut: float = 0.0      # building_hit: the body's whole speed after the meeting (spd: before)
	var side: String = ""       # building_hit: the face met, "end", "front" or "back"
	var cls: int = -1           # building_hit: the building's strength class, 0 a house, 1 a low tower, 2 a tall tower
	var cx: float = 0.0          # evacuate, building_fall: the event's x (the crowd flees from it; the ripple starts there)
	var reason: String = ""      # evacuate: "budget", "ceiling" or "flight"
	var mode: String = ""        # building_fall: "implode" or "burst"
	var weight: String = ""      # damage: the blow's weight (light, medium, heavy), kept on a guarded blow; "" for a hit that is not a blow of an exchange
	var delay: float = 0.0       # building_fall: the ripple delay in seconds (cosmetic)
	var rubble: float = 0.0      # building_fall: the heap height left
	var rubbleR: float = 0.0     # building_fall: the radius on the ground of the heap record just laid (World, docs/world/heaps-as-records.md); 0 when it laid none. Unhashed
	var landmark: bool = false   # building_fall: the fallen building is a landmark (Game Design's mood reads it: landmarkFall)
	var room: float = 0.0        # collateral_state
	var budget: float = 0.0
	var left: float = 0.0
	var over: bool = false
	var ratio: float = 0.0       # building_hit, floor_hit: damage over the strength struck
	var keep: float = 0.0        # building_hit: the speed share the fighter keeps
	var link: int = 0            # building_hit, chain_link: 1 for the first building of a flight
	var ux: float = 0.0          # building_hit, floor_hit: the unit impact velocity
	var uy: float = 0.0
	var surface: String = ""     # bounce, land: the surface class (paving, rock, soil, sand, rubble, water)
	var vn: float = 0.0          # bounce, land: the speed into the surface (negative into the ground)
	var vt: float = 0.0          # bounce, land: the speed along the surface
	var sina: float = 0.0        # land, bounce: the sine of the contact angle to the surface
	var vx: float = 0.0          # left_ground: the velocity he leaves with
	var vy: float = 0.0
	var slope: float = 0.0       # left_ground, bounce, land: the ground slope (rise over run) at the contact
	var contacts: int = 0        # left_ground, land, bounce, tumble_end, journey_end: contacts so far
	var lips: int = 0            # journey_end: flights off a lip
	var nb: int = 0              # journey_end: bounces
	var z: float = 0.0           # launch_depth: the first hit's depth; building_hit, floor_hit, chain_link: the hit depth
	var z1: float = 0.0          # chain_link: the next building's hit depth
	var y1: float = 0.0          # launch_depth, chain_link: the next hit point's height
	var from: float = -1.0       # chain_link: the building left; floors_fall: the lowest floor that fell
	var to: float = -1.0         # chain_link: the building headed for; floors_fall: the highest
	var outcome: String = ""     # building_hit: punch, crack, dent, pancake, collapse, heavy, wreck; floor_hit: punch, crack, dent
	var floor: int = -1          # floor_hit: the lowest floor of the hit; evacuate: the floor the people left (-1 for a whole building)
	var h: float = 0.0           # building_hit: the building's standing height
	# Director events (Encounter, S2; docs/architecture/fx-events.md):
	var target: float = -1.0     # the other fighter's slot (finisher, attack, parry, ambush, lock_lost, launch_plan, clash_draw, searching)
	var chance: float = 0.0      # finisher_contest: the survival chance
	var survived: bool = false   # finisher_contest
	var defStance: String = ""   # attack: the defender's stance, or CHARGING
	var template: String = ""    # attack: the exchange's template tag
	var ambush: bool = false     # attack: an ambush attack
	var chosen: String = ""      # launch_plan: the chosen launch, NONE for a shove
	var id: int = 0              # shot_fire, shot_hit, shot_clash, shot_end: the shot's id (shot_clash: the first shot's; b is the other's)
	var version: String = ""     # pause_start, transform: full, short or live (SimPause.VERSIONS)
	var gather: float = 0.0      # transform: seconds from this event to the break, where the tier_up comes
	var stance: String = ""      # intro_line: the mood the facts ask for (Narrative's; the sim reads none of these four)
	var angle: String = ""       # intro_line: what the line is about
	var event: String = ""       # intro_line: the past event a `then` line refers to
	var p: float = 0.0           # intro_line: the chance the line is spoken (the line system's to use)
	var source: String = ""      # hazard_telegraph, danger: what is coming (brunt, windup, ambush; World adds collapse, landslide, lava)
	var eta: float = 0.0         # hazard_telegraph, danger: seconds until it lands, 0 when unknown
	var hold: float = 0.0        # lodge: the seconds the body is held in the building
	var run: int = 0             # cue blow (Encounter): the striker's run on the target as the blow is thrown, 0 to run_to. Not hashed
	var run_to: int = 0          # cue blow (Encounter): the run at which his next light closes (runToClose, 4 today); UI's gauge is full when run reaches it; 0 not set. Not hashed
	var nx: float = 0.0           # interior_contact: the surface's normal on the body's side
	var ny: float = 0.0
	var punch: bool = false       # interior_contact: the slab or face broke
	var end: String = ""          # interior_end: lodge, exit, fall_out or capped
	var t: float = 0.0            # interior_end: seconds from the face
	var stop: int = 0             # damage (a hit): the hit-stop ticks in force after it, as SimCore.step spends them (Animation). Not hashed; interior_contact: the ticks held at the face (hashed there)


## A launched fighter's curve while S.flightOn (sim/core/flight.gd): the send it paces, and where it is on the curve.
class FlightState:
	var n: int = 0             # the launch number of the send it paces (Fighter.launchN): a new one starts the curve
	var t: int = 0             # live ticks of the send's first leg so far
	var peak: float = 0.0      # the send's speed at the send (world units a second)
	var on: bool = false       # the first leg is being paced (until a contact, a building, water or the brake)
	var arr: int = -1          # the live tick the arrival's ramp started, or -1
	var from: float = 0.0      # ... the curve's share it started from
	var k: float = 1.0         # this tick's pace: his physics steps by dt x k


## The hit-stop's freeze budget while S.hitstopOn or S.hsAny (sim/core/hitstop.gd): frozen ticks by live second, for the last minute.
class StopState:
	var sec: Array = []        # frozen ticks in each of the last windowS live seconds (a ring)
	var i: int = 0             # this second's bucket
	var n: int = 0             # live ticks into this second
	var sum: int = 0           # frozen ticks in the window


## The catastrophe's state (sim/core/cata.gd; docs/architecture/run-core.md section 6): the ash so far. The tier-5
## window adds the rest of the block (the phase, the tremor, the events' counts, the hazard wear, the magma).
class CataState:
	var ash: int = 0           # the ash over the planet, in thousandths: no rule reads it, the views do (SimCata.ash)
	var ashFrom: int = 0       # ... the level the last cloud found
	var ashTo: int = 0         # ... the level it rises to
	var ashLeft: int = 0       # ... and the live ticks of its rise left


## A match of more than one fight (sim/core/stage.gd; docs/architecture/fight-swap.md).
class Stage:
	var fights: Array = []     # a Fight each
	var cur: int = 0           # the fight in S's fields: 0 after a step (a host may hold another between ticks)
	var cross: bool = false    # 2v2: hits reach the other fight (sim/core/cross.gd): data/fight/cross.json's switch, or the setup's "cross"
	var mail: Array = []       # ... a Cross each, on its way to a body of another fight, in the order sent
	var over: int = -1         # ... the team with nobody standing: the match is over (SimCore.ended); -1 while both stand
	var rejoined: int = 0      # ... how often the two standing have been made one fight's pair (SimStage.rejoin)
	var outside: int = -1      # ... blows from outside (DirOutside) in this match: the setup's "outside" (1 on, 0 off), or -1 for interrupts.json's outside.enabled
	var clock: float = 0.0     # ... with hits across: the stage's clock as a tick starts, the longer of the fights' clocks (SimStage.clockTick), for 2v2's time cap and last event
	var split: bool = false    # two rings (sim/core/rings.gd): each fight on a line of its own (Fight.line), with S.ringsOn
	var parted: int = 0        # ... how often the rings have parted (SimRings.part)
	var merged: int = 0        # ... and joined again (SimRings.merge)
	var locks: Array = [true, true]     # ... each fight's lock: its ring runs through its partner too (SimRings.lock). Every lock on is one shared ring
	var unlockT: Array = [-1, -1]      # ... the tick each was last unlocked: the ring of the player who unlocked last eases onto the other's
	var tapping: Array = [false, false] # ... a tap's swing is out (SimRings.tap): the lines coinciding then join the rings
	var rejoining: int = -1    # ... the fight whose ring is easing onto the other's before the picture merges, -1 for none
	var partnersLast: float = -1.0   # ... the partners' true distance a tick ago (SimRings.tick): their closing speed; -1 before the first
	var rejoinStarts: int = 0  # ... rejoins started (rulings 9.7: each one finishes)
	var rejoinJoins: int = 0   # ... rejoins that joined
	var lateJoins: int = 0     # ... rejoins that joined with the partners already nearer than the merge distance (accepted online; QA reports them)


## A hit from one fight on a body of another (sim/core/cross.gd), waiting for his fight's next live tick.
class Cross:
	var tick: int = 0          # the tick it was sent on: it lands on a later one
	var kind: String = ""      # shot, beam or blow
	var from: String = ""      # the sender's keys ("p1" for slot 0), empty for none
	var to: String = ""        # ... and the body it's for: it follows him through a trade
	var dmg: float = 0.0
	var o: Dictionary = {}     # a beam's or a blow's options for SimDamage.hit


## One fight's fields, while another is in S's. The record of the fight in S holds blanks, so nothing is in two places.
class Fight:
	const SNAPSHOT: Dictionary = {"skip": ["out"]}   # output for the host, as S.out: cleared at its fight's tick
	var fighters: Array = []
	var dirS: DirS = null
	var T: float = 0.0
	var dt: float = 0.0
	var rng: SimRng = null
	var game: Game = null
	var world: World = null    # its people and its budget: the buildings are shared, what a fight has done isn't
	var beams: Array = []
	var shots: Array = []
	var shotSeq: int = 0
	var mood: MoodState = null
	var pause: PauseState = null
	var hs = null
	var cata = null
	var epoch = null           # the calm turn is the first fight's
	var popHist := PackedFloat32Array()
	var waterWin: Array = []   # the windows it opened and its water clock: the water itself is shared
	var waterTick: float = 0.0
	var aftermathJobs: Array = []
	var line = null            # two rings: the fight's own line while the rings are split (a Line; the fight in S holds the blanks), null while they're one
	var out := Out.new()


## Two rings (sim/core/rings.gd): the fields of S that belong to a line, a fight's own while the rings are split, swapped with
## S's as the fight is (SimStage._swap, SimRings.swapLine). The index is shared by a snapshot, as S's is: a bucket is copied
## before it's written.
class Line:
	const SNAPSHOT: Dictionary = {"share": ["bIdx"]}
	var frame = null
	var swing = null
	var bX := PackedFloat64Array()
	var bZ := PackedFloat64Array()
	var bJ := PackedFloat64Array()
	var bIdx: Array = []
	var bList := PackedInt32Array()
	var bListKey: int = -1
	var bListN: int = -1
	var deform := PackedFloat32Array()
	var water := PackedFloat32Array()
	var scorch := PackedFloat32Array()
	var crack := PackedFloat32Array()
	var rubble := PackedFloat32Array()
	var low := PackedFloat32Array()
	var aftermath := PackedByteArray()
	var aftermathT := PackedInt32Array()
	var deformZ: Array = []
	var rubbleZ: Array = []
	var craters: Array = []
	var slides: Array = []


## A fighter's forms while S.formsOn (sim/core/forms.gd): his steps, the coil and the release, and the hold's signal.
class FormState:
	var step: int = 0          # steps taken (0 his base; his forms.json's count at the top)
	var ready: int = 0         # steps his power has reached that he has not taken: banked while he waits
	var coil: float = 0.0      # the slingshot's coil, 0 to its max
	var coiling: bool = false  # the coil fills (from his first banked step until the release spends it)
	var holdT: int = 0         # live ticks a ready form has been held (every fighter's)
	var held: int = 0          # the ready steps the last form_hold told
	var pend: int = 0          # the steps a taken release raises at its break
	var pendCoil: float = 0.0  # ... and the coil it spends there
	var formMul: float = 1.0   # the coil's factor on his step gains in the form he is in (until his next step)
	var witness: float = 0.0   # the Witness fill: his opponent's kills near him; his own take from it (hero-forms.md section 3)
	var trial: float = 0.0     # the Trial fill: the opponent risen first, a deficit fought out, his commitments met, the coil
	var branch: String = ""    # the branch of the form he is in: "", witness or trial
	var crossed: bool = false  # his last branch step changed branch (a cross: Narrative voices the turn)


## A fighter's gravity well while S.wellOn (sim/core/well.gd). Whole numbers, so the hash reads them exactly.
class WellState:
	var zone: int = -1         # against the rival's well: 0 inside, 1 the edge band, 2 outside; -1 not written yet
	var r: int = 0             # his own well's radius, whole units
	var chg: int = 0           # the charge count, 0 to chargeRiseTicks
	var ext: int = 0           # 1: the director reported a charge of its own last tick (SimWell.charged)
	var quiet: int = 0         # ticks of silence, 0 to quietTicks
	var own: int = 1           # 1: his last movement was his own; 0: something else moved him and he hasn't acted since
	var dx: int = 0            # this tick's draw, 1/16 unit a second
	var dy: int = 0


## The horde's run, while S.hordeOn (sim/core/horde.gd).
class HordeRun:
	var wave: int = 0                 # the wave now, from 1; 0 before the first
	var up: int = 0                   # bodies of this wave not yet down (sent or still to come)
	var mix := PackedInt32Array()     # bodies of this wave still to send: fodder, bruiser, speedster
	var rest: int = 0                 # ticks left of the breather; 0 while a wave is on
	var t: int = 0                    # live ticks of the run
	var over: int = 0                 # 0 running, 1 every wave cleared, 2 every player down, 3 the backstop
	var sent: int = 0                 # bodies sent in so far: the keyed draws' counter
	var felled: int = 0               # for the result
	var mark := PackedInt32Array()    # for each slot, the slot it is fighting now
	var lane := PackedInt32Array()    # for each seat, `places` lanes: the tick the lane is free from; -1 while a wind-up holds it
	var size2: int = 0                # 1: this wave's count was sized for two (both seats played at its start)
	var lone: int = 0                 # 1: only one player has been up this wave: the pack plays one-player values until the next wave
	var count: int = 0                # the run's waves: the host's "waves" (1 to 12) with horde.json play.hostWaves on, else the data's list; hashed only while on


## A broken body's juggle (sim/core/juggle.gd), once it has been sent: its arc, its pace and its count. Hashed while S.jugOn.
class JugState:
	var phase: int = 0       # SimJuggle.AIR, GROUND, SLAM or SLAMMED
	var x0: float = 0.0      # the arc's start: where the send (or a rebound) found it ...
	var y0: float = 0.0
	var z0: float = 0.0
	var vx: float = 0.0      # ... its velocity there, real units a second ...
	var vy: float = 0.0
	var vz: float = 0.0
	var tau: float = 0.0     # ... real seconds of arc flown since ...
	var k: float = 1.0       # ... the pace (the hang: real seconds of arc a second, paceFloor to 1) ...
	var g: float = 0.0       # ... and its gravity
	var left: int = 0        # live ticks to the arc's landing, read at the send (a rebound changes the path, not this)
	var sends: int = 0       # sends and catches
	var lands: int = 0       # landings (a bounce's and a slam's too)
	var landT: int = -1      # the tick of the last
	var rebounds: int = 0    # in a row since the last send
	var bounce: float = 0.0  # units: the first landing's hop still to come, 0 for none
	var way: float = 1.0     # the way along the line it last flew
	var byKeys: String = ""  # a slam's slammer, the crater's cause
	var hold: int = 0        # the projectile meeting (S.meetOn): ticks an embedded body is still held at the face
	var passed := PackedInt32Array()   # ... the buildings this send has gone through, which its arc then passes


## Two bodies held together (sim/core/pair.gd), on each of the two while they are. Hashed while S.pairOn.
class PairState:
	var role: int = 0        # SimPair.HOLDER or HELD
	var other: int = -1      # the other's slot (a carry between slots moves it: SimHorde._swap)
	var t: int = 0           # the holder's, from here on: ticks flown
	var mx: float = 0.0      # the pair's one point ...
	var my: float = 0.0
	var dx: float = 0.0      # ... and the held one from the holder at the catch
	var dy: float = 0.0
	var dz: float = 0.0
	var keep: float = 0.0    # the speed the stick may not take away from a fast catch
	var met: int = 0         # what the last step met (SimPair.MET_*), and the velocity it met it with
	var metVx: float = 0.0
	var metVy: float = 0.0
	var skip: int = -1       # the front-row house it has been reported at, which it then passes
	var skim: int = 0        # 1: on the ground, following it


## A body's part in the horde's run, while S.hordeOn; null otherwise, as f.kik is.
class HordeBody:
	var kind: int = 0                 # 0 a seat, 1 fodder, 2 bruiser, 3 speedster
	var phase: int = 0                # 0 away, 1 arriving, 2 in the fight, 3 winding up, 4 open, 5 reeling, 6 sent, 7 down (a seat only)
	var t: int = 0                    # the tick this phase ends, or the tick a place refills; 0 none
	var worth: float = 0.0            # toughness left
	var at: int = 0                   # the tick this body's own pack blow lands; 0 none
	var w: int = 0                    # that blow's weight: 1 light, 2 medium, 3 heavy
	var buf: int = 0                  # a seat: one kept press's weight; 0 none
	var ready: int = 0                # a place: the tick from which it may wind up
	var ln: int = -1                  # a place: the lane it holds at its mark while it winds up; -1 none
	var due: int = -100000            # a seat: the latest tick a pack blow is due to land on them
	var dg: int = -100000             # a seat: the last dodge tap seen
	var dgOk: int = 0                 # a seat: 1 when that tap was clean
	var was: int = 0                  # a seat: 1 once a pad has taken it in this run
	var taken: int = 0                # a seat: pack blows that landed, for the result
	var downs: int = 0                # a seat: times down
	var worn: int = 0                 # a seat: the body's stage said so far: 0 none, 1 half left, 2 a quarter left, 3 on its last legs


## A fighter's kick and coin turn while S.kickOn (sim/core/kick.gd).
class KickState:
	var boost: float = 0.0     # the most the traversal has given this flight (SimKick._kept); 0 none
	var t: int = 0             # the kick's tick, from 1; 0 no kick
	var turn: int = 0          # ticks left of the coin turn's brake and plant; 0 none
	var off: int = 0           # ticks left with no overspeed away, after a zip or a vanish
	var t1: int = -1           # the tick of his last kick
	var t2: int = -1           # ... and of the one before: a kick inside repeatTicks of it is the third
	var no: bool = false       # this kick is that third: no overspeed


## A fighter's air brake while S.brakeOn (sim/core/brake.gd).
class BrakeState:
	var n: int = 0             # the launch number of his last send (Fighter.launchN): a new one is a new send
	var t: int = 0             # live ticks since that send
	var v0: float = 0.0        # the send's own speed (the traversal factor divided out)
	var at: int = 0            # the tick after the send from which he may brake (the start window)
	var no: bool = false       # a set piece's send: no brake
	var on: bool = false       # braking now
	var marks: int = 0         # the send kind's marks on him (air sense): the sender's to set; 0 until launch-anywhere
	var told: bool = false     # this send's "ready" was told (the first tick he could brake: Controls' brake_ready)


## A fighter's skid while S.skidOn (sim/core/skid.gd): the send it belongs to and where its ways out stand.
class SkidState:
	var n: int = 0             # the launch number of the send it belongs to (Fighter.launchN)
	var at: int = -1           # the send's own wait, in ticks after the first touch (Fighter.jT); -1: not touched yet
	var free: bool = false     # the thrower has been free to act since the send
	var down: bool = false     # LT is held, as the skid reads it (SimSkid.handsOff)
	var dig: bool = false      # LT is biting
	var digT: int = 0          # ticks this bite has lasted (fall.forgiveTicks reads it)
	var stopT: int = 0         # ticks left of the get-up's stop (WorldContact counts it down); 0: not getting up
	var fallT: int = 0         # ticks left flat after the fall
	var fell: bool = false     # this skid's one fall is used
	var open: bool = false     # a let-go would get them up, as things stood after the last tick (the "open" and "close" events)
	var noDash: bool = false   # LT has been held in a skid and not let up since: it doesn't dash
	var keep: int = 0          # on the tick a dig or a get-up gave control: how long a waiting press may be (SimSkid.keepLife); 0: none
	var no: bool = false       # a set piece's send: none of the ways
	var upTick: int = -1       # the match tick a dig, a get-up, a take-off or a brake in a hop freed them (Encounter's grace reads it); -1: none
	var armed: bool = false    # the stick has been seen not up since the send: a take-off needs a push after the throw
	var offT: int = 0          # ticks before a take-off leaves the ground; 0: not taking off
	var offVx: float = 0.0     # the speed that take-off keeps along the ground, world units a second, signed
	var flyT: int = 0          # ticks left of the take-off's climb (SimSkid.fly); 0: none
	var sink: float = 0.0      # how far the stick has bent that climb down, world units
	var openOff: bool = false  # a let-go with the stick up would take off, as after the last tick ("open" and "close" "takeoff")
	var tired: bool = false    # a way out is near and they haven't the stamina even to get up ("open" and "close" "tired")


## A fighter's wind and flee state while S.fleeOn (sim/core/flee.gd).
class FleeState:
	var wind: float = 100.0    # the wind (stamina's flight piece), 0 to stamina.max
	var winded: bool = false   # at 0 until it is back to recoverAt: flat-out flight is slower
	var openT: int = 0         # the count of opening the gap: +1 a tick opening, up to turnedBack.afterTicks; -drainPerTick a free tick not opening
	var backLeft: int = 0      # ticks his back stays turned after he stops
	var back: bool = false     # his back is turned: the guard doesn't hold (read at the next tick's intent gate)
	var opening: bool = false  # this tick: opening the gap by his own flight
	var far: bool = false      # this tick: beyond energy.beyondBh of the rival
	var spent: bool = false    # this tick: flight spent wind (flat out, or opening the gap: R2)
	var restWait: int = 0      # R3: ticks left before the wind may rest (stamina.restDelaySec from the last spend)
	var run: bool = false      # F7 (a): a running spell is on for him as this tick began (SimFlee.latch: openT above 0 or his back turned). Not hashed: it's derived from hashed fields at each live tick's start, before anything reads it


class Fighter:
	## The sub-objects this fighter alone holds, by class: each is made for its body and never shared (docs/sim/snapshot-cost.md,
	## cut 2). Netcode's snapshot may copy them straight into a copy's own, with no identity map; a field that ever shares
	## its object with another must leave this list.
	const SNAPSHOT: Dictionary = {"owned": {"act": "SimState.ActState", "input": "SimIntent", "style": "SimState.StyleState", "kik": "SimState.KickState", "hd": "SimState.HordeBody", "jug": "SimState.JugState", "wel": "SimState.WellState", "brk": "SimState.BrakeState", "skd": "SimState.SkidState", "fle": "SimState.FleeState", "stm": "SimState.FleeState", "form": "SimState.FormState", "flt": "SimState.FlightState", "ai": "SimState.AiState", "lastSeen": "SimState.LastSeen"}}
	var name: String = ""
	var role: String = ""
	var col: String = ""
	var aura: String = ""
	var hair: String = ""
	var care: float = 0.0
	var dmgMul: float = 0.0
	var spd: float = 0.0
	var maxhp: float = 0.0
	var sigName: String = ""
	var hp: float = 0.0
	var x: float = 0.0
	var y: float = 90.0
	var vx: float = 0.0
	var vy: float = 0.0
	var face: float = 1.0
	var ki: float = 60.0
	var power: float = 0.0
	var tier: float = 1.0
	var stance: float = 0.0
	var state: String = "free"
	var stateT: float = 0.0
	var hidden: bool = false
	var hideT: float = 0.0
	var hiddenFor: float = 0.0
	var menace: float = 0.0
	var anguish: float = 0.0
	var hasAnguish: bool = false  # the fighter's profile has a pressured-by-collateral meter (roster data, not the role name)
	var hasMenace: bool = false   # the fighter's profile has a menace meter, fed by the collateral it causes (roster data)
	var menaceSeen: float = 0.0     # menace after the last stepFighter (S0: menace decays when not fed)
	var menaceQuiet: int = 0         # ticks since menace was last fed
	var wear: Array = [0, 0, 0, 0]   # Wounds (wounds.gd): head, core, arms, legs, in WEAR_SCALE units
	var stage: Array = [0, 0, 0, 0]  # per region: 0 fresh, 1 bruised, 2 battered, 3 broken
	var brink: bool = false
	var stunTicks: int = 0           # S3a: stagger or daze ticks left; input is gated while above 0 (wounds.gd)
	var rally: String = ""           # S4: the fighter's Rally rule (wounds.gd): second_wind, spite, reboot, encore or ""
	var rallied: int = 0             # S4: bit mask of the regions already rallied (each region once)
	var rallies: int = 0             # S4: Rallies so far
	var rallyCool: int = 0           # S4: ticks until the next Rally is allowed
	var breathWear: int = 0          # S4 (QA): wear units recovered by second breath so far
	var id: String = ""              # S4: stable roster id (the roster entry's key); arms may rename, never re-id
	var limbBreaks: int = 0          # pitch A: limbs broken in crippling moments this match
	var lastStandUsed: bool = false  # the last stand: this fighter has had his (the first brink of the match)
	var lastStandLeft: int = 0       # ... and the ticks left in its window, counted while he is free (0: closed)
	var brinkSetups: int = 0         # the brink chapter: set-up wins the rival has against this fighter while it is on the brink
	var brinkOpen: bool = false      # ... it is open: the rival's next decisive win, in a later exchange, is the finisher
	var brinkEx: int = -1            # ... the exchange index (ex.n) of the last set-up win: a set-up and a finisher never share one
	var flightHits: int = 0          # M1: buildings hit in the current launched flight (building_hit's n)
	var interior = null              # World: the chain inside a tower (world/interior.gd): a Dictionary while he is in it, else null. Hashed only while set
	var act := ActState.new()        # I2a: what the fighter's presses mean now (sim/core/act.gd)
	var style = null                 # M1: StyleState (sim/core/mood.gd)
	var kik = null                   # the kick: KickState while S.kickOn (sim/core/kick.gd), null otherwise
	var hd = null                    # the horde: HordeBody while S.hordeOn (sim/core/horde.gd), null otherwise
	var pr = null                    # the grab's pair: a PairState only as long as he holds or is held (sim/core/pair.gd; S.pairOn), null otherwise
	var jug = null                   # the pack's juggle: JugState once a body has been juggled (sim/core/juggle.gd), null otherwise
	var wel = null                   # the gravity well: WellState while S.wellOn (sim/core/well.gd), null otherwise
	var brk = null                   # the air brake: BrakeState while S.brakeOn (sim/core/brake.gd), null otherwise
	var skd = null                   # the skid's ways out: SkidState while S.skidOn (sim/core/skid.gd), null otherwise
	var fle = null                   # the flee rules and the wind: FleeState while S.fleeOn (sim/core/flee.gd), null otherwise
	var stm = null                   # the skid's stamina meter: FleeState while S.staminaOn (sim/core/flee.gd; where the flee rules run, their fle is used), null otherwise
	var form = null                  # forms: FormState while S.formsOn (sim/core/forms.gd), null otherwise
	var flt = null                   # the launch's curve: FlightState while S.flightOn (sim/core/flight.gd), null otherwise
	var rics: int = 0                # ricochets (glances and plants) in this send's row (sim/core/ricochet.gd); hashed only while S.ricOn
	var dashT: int = 0               # the slip's brake (SimPower.slip): ticks his dash has been held in free flight, up to slipUnder; hashed only while S.slipOn
	var slipT: int = 0               # ... ticks left of the brake's ease; 0 none
	var slipV: float = 0.0           # ... his speed on the tick he let go
	var ricN: int = 0                # ... the launch number the row belongs to (a new send starts a new row)
	var fd = null                    # forms: his FormsDef while S.formsOn, when his data has steps; not hashed (data)
	var wd = null                    # D1a: the fighter's FighterData.WoundsDef (data; covered by the data hash, not hashed here)
	var md = null                    # D1b: its FighterData.MetersDef (the same)
	var ld = null                    # D1b: its FighterData.LadderDef (the same)
	var finisher: String = ""        # D1a: fighter.json finishers.base (data; data.gd still selects by byFighter until F1)
	var sigCooldown: float = 0.0     # step 2: fighter.json sigCooldown, seconds (a copy of the data, not hashed)
	var sigReadyT: float = 0.0       # step 2: the match time from which the signature can fire again (the director sets it)
	var ambush: bool = false
	var rush = null          # Rush or null
	var rot: float = 0.0
	var spin: float = 0.0
	var bounces: float = 0.0
	var launchBy = null      # Fighter or null
	var launchTier: float = 0.0   # the sender's tier at the launch, for settle's bounce cap (Game Design, rulings-2026-12-06): stamped by the launch,
	                              # 0 while there is no sender (cleared at the start of the step after the journey ends: SimFighter.stepFighter)
	var lastAtkT: float = -99.0
	var hurtT: float = -99.0
	var keys: String = ""
	var out: bool = false    # 2v2 (sim/core/cross.gd): KO'd and out for the match, inert
	var ai = null            # AiState or null
	var beamCharge = null    # float or null
	var wet: bool = false
	var wetT: int = 0              # World: ticks under the surface since a launch took him in (the surfacing rule); 0 when dry; hashed when not 0
	var launchT: float = 1.0       # horizontal traversal factor of the current launch (WorldSlide.launchTravel)
	var slide: float = 0.0         # 0, or the normalised start speed while a knockback slide runs
	var slideX0: float = 0.0
	var slideD: float = 0.0        # distance slid so far
	var slideE: float = 0.0        # impact energy of the slide
	var slideDmg: float = 0.0      # damage still to take by speed lost
	var slideAcc: float = 0.0      # damage earned by speed lost, not yet taken
	var aimB: int = -1               # B2: the building this launch is aimed at, or -1 (world/brunt.gd)
	var wallZ: int = 0               # World (brunt.json wallDepthHold): ticks his depth is held at a wall's face after a slam; 0 when none (world/brunt.gd stepZ)
	var aimX0: float = 0.0           # x at the last waypoint (the launch, or the far face of the last building hit)
	var aimZ0: float = 0.0           # depth at that waypoint
	var aimZ1: float = 0.0           # depth of the aimed building's near face
	var aimD: float = 1.0            # x distance from the waypoint to the near face
	var chainEvt: float = 0.0        # the collateral set-piece token of a planned chain (0 for none)
	var z: float = 0.0               # the fighter's depth from the plane, positive toward the camera; a function of his aim
	var zT: float = 0.0              # L0: the home depth a free fighter eases to (where a flight left him, or the director's choice)
	var vz: float = 0.0              # D1: his velocity in depth that the cap holds (the director's drift: a push, the carry, the ease home), units a second. Hashed only with depth on
	var vzX: float = 0.0             # D1: his velocity in depth that the cap does not hold (depth.json capExempt: a shove, a sidestep; a drop). Hashed only with depth on
	var zWay: bool = false           # L0: a depth waypoint is armed for this flight whether or not it is aimed (aimX0, aimZ0, aimZ1, aimD)
	var meetRun: int = 0             # the projectile meeting (sim/core/meet.gd): this flight's run of buildings gone through (building_hit's n)
	var meetB: int = -1              # ... the building whose face this body met and has not left (-1: none): while it's on it, one contact is one meeting
	var meetFace: int = 0            # ... and which face (SimMeet.faceOf). Both hashed only with the meet on and a face held
	var splashed := PackedInt32Array()   # buildings already splashed by this launch (at most WorldBrunt.SPLASH_CAP)
	var launchSpecial: bool = false  # the current launch is a signature, finisher or break launch (its ground mark may be big)
	var boon: String = ""           # the run's rare boon (sim/core/boons.gd): born_ready, second_skin or borrowed; "" for none
	var launchPower: float = 1.0     # the current launch's power (Encounter's launcher, launch-anywhere.md section 4); 1 for any other
	var jContacts: int = 0           # ground contact (World, G2; world/contact.gd): contacts of this journey so far
	var jT: int = 0                  # ticks since the journey's first contact (cap 240)
	var jV0: float = 0.0             # the journey's first-contact normalised speed (the wear budget)
	var tumbleT: int = -1            # ticks rolled in a tumble, -1 when not tumbling (cap 72)
	var dropT: int = 0               # ticks left of a drop (state "dropped": SimFighter.drop)
	var heldMx: float = 0.0          # the stick as he holds it this tick, taken before any gate: a stun clears the intent's mx and my, not these. 0 for a launched or dropped fighter (nobody steers a knock-back). The director's nudge of a staggered fighter reads them
	var heldMy: float = 0.0
	var contactT: int = 0            # ticks since the last contact, saturating at 8 (the early-recovery window)
	var launchN: int = 0             # this fighter's launch number: every contact event carries it
	var hitBits: int = 0             # the slots this flight has struck or been struck by (sim/core/bodyhit.gd), bit k for slot k; 0 on the ground. Hashed with bodyHitOn
	var hitLaunch: int = 0           # the launch number those marks belong to: launched again, a body starts with none. Hashed with bodyHitOn
	var jLips: int = 0               # flights off a lip so far in this journey (journey_end carries it)
	var embedT: int = 0              # World's embed (ground-contact.md): ticks left driven into the ground
	var embedCool: float = -1.0e9    # ... and the match time of his last embed (the cooldown counts from it)
	var ctrlT: int = -1              # World (ruling 12, window 8): the journey tick control returns at on reference ground; -1 until a skid's reference run is made (WorldContact.CTRL_NONE: none). Hashed only when set
	var skateV: float = 0.0          # ... the normalised speed the body skates on once control is back (0: none), with its direction and the launch's traversal factor
	var skateDir: float = 1.0
	var skateTv: float = 1.0
	var slideFeet: bool = false      # the current launch is a knock-back skid, a slide on the feet (World: its wear is half, its wall is a bump, its journey_end kind is feet)
	var hopped: bool = false         # the launch has made its one hop
	var slideEvt: float = 0.0      # the collateral set-piece token of the running slide (world/collateral.gd)
	var lastSeen = null      # LastSeen or null
	var ambushUntil: float = 0.0
	var input := SimIntent.new()   # JS f.in (in is a GDScript keyword)
	var dPrev = null         # String or null
	var canHide: bool = false    # S2: the old hiding kit (recovery, ambush) is for a future stealth fighter only
	var lockBackT: float = -99.0 # S2 lock-break: when the opponent last regained lock on this fighter
	var exT: float = 0.0         # S2: when this fighter was last in an exchange (second breath counts from here)
	var breathT: float = 0.0     # ... and when he was last hit, or last attacked, outside one: a hit on him (landed or blocked, a blow or a shot), a shot he fired, a hit of his own. The second breath counts from the later of the two
	var wallIn: int = 0          # the way out of a building (SimFighter.wayOut, only with the walls on): 0 none; -1 knocked or thrown, not yet checked clear; inside one after that, 1 and the live ticks he has been able to move there
	var wallSide: int = 0        # ... the side along the line he is making for in it (-1 or 1; 0 none yet)
	var wallTurns: int = 0       # ... and the times he has turned back since the walk-out could start. All three hashed only while wallIn is above 0
	var turnDir: int = 0         # the turn up a wall (SimFighter.wallTurn, only with S.wayOverOn): 0 none; the way along the line he was going (-1 or 1), doubled once its touch is told
	var turnB: int = -1          # ... the building
	var turnV: float = 0.0       # ... the speed he met it with; under 0, a hit has ended it (SimDamage.hurt). All three hashed only while turnDir isn't 0


## A rush toward a fighter ({tgt, off, end}) or toward a point ({px, py, end}).
class Rush:
	var tgt = null
	var off: float = 0.0
	var px: float = 0.0
	var py: float = 0.0
	var pz: float = 0.0      # L0: a point rush's depth (a fighter rush homes to its target's z)
	var offZ: float = 0.0    # D1: a fighter rush ends this far in depth from its target, as off is along the street, so he arrives a little to one side. Hashed only with depth on
	var end: float = 0.0
	var arc: float = 0.0     # a bowed rush: how far it bows off the straight line at the middle (units; 0 is straight). Above 0 bows to the mover's left: up when he travels toward +x, down toward -x. The director sets it as it makes the rush
	var x0: float = 0.0      # where the rush began; the core takes these three on every rush's first step (SimFighter.rushAt reads them)
	var y0: float = 0.0
	var dur: float = 0.0     # ... and how long it had left then (0: it has not taken a step)
	var ly: float = 0.0      # its own height: where its steps put him with no floor under him, from its first step. On a field world the floor can hold him
	                         # above it, and then he comes down no faster than its own step (SimFighter.stepRush; docs/sim/pending/rush-drop-cap). Hashed on a field world only
	var loop: int = 0        # a loop round its target (SimFighter.loopRush): 1 over, -1 under; 0 for any other rush
	var over: bool = false   # set by the walls step (S.rushOverOn): this rush goes over the roofs (SimFighter._overWay)
	var lr: float = 0.0      # ... the circle's radius
	var lm: float = 0.0      # ... its centre's height over the target's feet, where it ends
	var lu: float = 0.0      # ... the share of the path that comes straight to the circle
	var ls: float = 0.0      # ... the target's side he started on: 1 on his +x, -1 on his -x
	var send: bool = false   # a blow's send (a knock-back, a pop, a spike, a throw apart, a recoil, a shove, the pack's fall and knock): with the
	                         # walls off only a send meets buildings (the meeting, sim/director/walls.gd). Hashed only with the meet on and the walls off


class AiState:
	var t: float = 0.5
	var atk: float = 1.2
	var sT: float = 0.0
	var sOff: float = 0.0
	var st: float = 0.0   # I2b: the AI's chosen stance (a v2 slot's f.stance is derived from its held states every tick)


class LastSeen:
	var x: float = 0.0
	var y: float = 0.0


class Exchange:
	var n: int = 0            # D1a: this exchange's index (S.dirS.exN when it started)
	var tpl: String = ""      # I2a: the template id the exchange was planned from (the director sets it, I2b) ...
	var branch: String = ""   # ... and the branch id, so an interrupt finds its branch's `interrupts` block
	var cripR: int = -1       # pitch A: a heavy-class blow landed on this battered limb (region), awaiting the decisive result
	var cripA: int = -1       # ... by this slot
	var cripV: int = -1       # ... on this slot
	var startBattered: int = 0  # pitch A: limbs at battered when the exchange started (bit slot * 4 + region)
	var startBrink: int = 0     # the brink chapter: fighters on the brink when the exchange started (bit per slot)
	var A = null
	var D = null
	var kind: String = ""
	var t: float = 0.0
	var beats: Array = []    # Beat
	var combo: float = 1.0
	var tag: String = ""
	var ext = null           # Ext or null
	var windowStart: float = -1.0
	var cancel: bool = false
	var z: float = 0.0           # L0: the depth the exchange is fought at (the director sets it at requestAttack)
	var sA: float = 0.0          # S3b (R8): the attacker's stance, frozen at requestAttack; hit() reads it in the exchange
	var sD: float = 0.0          # ... and the defender's
	var loser: int = -1          # S3b: the slot that lost the exchange (branch favours, a decisive result, a parry), -1 none


class Ext:
	var start: float = 0.0
	var until: float = 0.0


## An exchange beat: data, not a closure (module-spec section 4).
class Beat:
	var t: float = 0.0
	var op: String = ""
	var args = null          # Dictionary or null
	var done: bool = false
