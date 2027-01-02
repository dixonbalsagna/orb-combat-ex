class_name NetOffer
extends RefCounted
## The host's match as its hello offers it to a joiner (PROTO 10; docs/net/plans/lan-host-join.md, step 2): {seed, ai, setup}, the
## host's setup as its match started from it (SimHost.setup_used). A joiner that adopts builds its own match from it, so it is checked
## first, as every packet from the other PC is (CD-10): its kinds and sizes, and the keys that size a world. The match key and the
## world are then compared as before, so a joiner that built anything else is refused there.

const MAX_KEYS: int = 64       # a setup's keys (NetLan's have 13 or 14; the hub's and the world's defaults add a few)
const MAX_TEXT: int = 64       # a key's or a text value's length
const MAX_LIST: int = 16       # a list's or a nested dictionary's entries
const MAX_DEPTH: int = 3       # lists and dictionaries inside a value (assists: a list of lists of words)
const AI_SLOTS: Array = ["p1", "p2", "p3", "p4"]
const ARENA_MIN_COLS: int = 600   # the smallest ring a fight fits in (sim/core/sim.gd _arenaCols)
const STARTS := "res://sim/world/starts.gd"   # World's pick-a-kind (docs/world/pick-a-kind.md): its KINDS is the one list of kinds of ground
static var kindsOverride: Array = []   # tests only: stands for World's list
const WAVES_MAX: int = 12      # the host's wave count, "waves" (Game Design's rulings-2026-12-20 section 4): a whole number 1 to 12


## The offer of a match this PC started.
static func of(seed: int, ai: Dictionary, setup: Dictionary) -> Dictionary:
	return {"seed": seed & 0xFFFFFFFF, "ai": ai.duplicate(true), "setup": setup.duplicate(true)}


## "" when o is an offer this game can build, else which part is not, for the log.
static func check(o) -> String:
	if not (o is Dictionary):
		return "no offer"
	var s = o.get("seed")
	if not (s is int or (s is float and is_finite(s) and s == floorf(s))) or int(s) < 0 or int(s) > 0xFFFFFFFF:
		return "the seed"
	var ai = o.get("ai")
	if not (ai is Dictionary) or ai.size() > AI_SLOTS.size():
		return "the computer players"
	for k in ai:
		if not AI_SLOTS.has(k) or not (ai[k] is bool):
			return "the computer players"
	var su = o.get("setup")
	if not (su is Dictionary) or su.size() > MAX_KEYS:
		return "the setup"
	for k in su:
		if not (k is String) or String(k).length() > MAX_TEXT or not _value(su[k], 0):
			return "the setup's %s" % _name(k)
	if su.has("planetSize") and not WorldPlanetSize.names().has(str(su.planetSize)):
		return "the planet size"
	if su.has("arena") and not _arena(su):   # the ring the match is built on (a picked ground, a campaign's): after the size, which bounds it
		return "the ground"
	if su.has("startKind") and not (su.startKind is String and (su.startKind == "surprise" or startKinds().has(su.startKind))):   # a word for the joiner's card: one of the game's, never the other PC's own text
		return "the kind of ground"
	if su.has("startPicked") and not (su.startPicked is bool):   # the host picked that ground by hand: Pile-On leaves the seats on it (sim/core/horde.gd)
		return "the kind of ground"
	if su.has("waves"):   # the host's wave count: it sizes the run, so nothing but a whole number in range is built
		var w = su.waves
		if not ((w is int or (w is float and is_finite(w) and w == floorf(w))) and int(w) >= 1 and int(w) <= WAVES_MAX):
			return "the waves"
	if su.has("pace") and SimHorde.paceOf(su) == "":   # the host's attack speed: a set this game has (horde.json pace.sets), or none sent
		return "the attack speed"
	if su.has("horde") and not (su.horde is bool):   # which match, a Pile-On or a duel (the host's pick): the sim reads it as a switch
		return "the mode"
	if su.has("redraw") and not (su.redraw is bool):   # the host's planet was drawn: Play again draws another
		return "the planet's draw"
	for k in su:   # the planet's dials (WorldDials; data/biomes/dials.json): a key that begins "dial" is one of the game's own, its step one the data's table holds. WorldDials clamps and casts what it reads, so anything else is refused here, never built as another step
		if String(k).begins_with("dial") and not _step(String(k), su[k]):
			return "the planet's dials"
	if su.has("manyStarts") and not (su.manyStarts is bool):   # many starts for this match (SimIntro)
		return "the start"
	if su.has("startHeight"):   # both start this high (body heights): a number in data/fight/intro.json's range, or no match
		SimIntro._ensure()
		var h = su.startHeight
		if not ((h is int or h is float) and is_finite(float(h)) and float(h) >= 0.0 and float(h) <= SimIntro.manyMax):
			return "the start height"
	if su.has("places"):   # the enemies' places: each PC takes them from data/fight/horde.json, never from the other PC
		return "the places"
	if su.has("fights"):
		var f = su.fights
		if not ((f is int or f is float) and [1, 2].has(int(f))):
			return "the fights"
	return ""


## World's list of the kinds of ground a match can be asked for; [] while sim/world/starts.gd isn't there, when no build can pick one.
static func startKinds() -> Array:
	if not kindsOverride.is_empty() or not ResourceLoader.exists(STARTS):
		return kindsOverride
	var kinds = (load(STARTS) as Script).get_script_constant_map().get("KINDS")
	return [] if kinds == null else Array(kinds)


## A setup's arena (sim/core/sim.gd _arenaCols; sim/world/ringpick.gd arenaOf): the ring's columns on a named planet, and for a picked or a
## campaign's ring its centre and touch-down, each a point on the unit sphere as three float64 bit patterns. Entries it doesn't name pass.
static func _arena(su: Dictionary) -> bool:
	var a = su.arena
	if not (su.has("planet") and a is Dictionary):
		return false
	var n = a.get("cols")
	if not (_whole(n) and int(n) >= ARENA_MIN_COLS and int(n) <= WorldPlanetSize.colsOf(su) and int(n) % 8 == 0):
		return false
	var side = a.get("side", 1)
	if not (_whole(side) and absi(int(side)) == 1):
		return false
	if a.has("c") != a.has("t"):
		return false
	for k in ["c", "t"]:
		if a.has(k) and not _point(a[k]):
			return false
	return true


static func _point(v) -> bool:
	if not (v is Array and v.size() == 3):
		return false
	var square: float = 0.0
	for x in v:
		if not (x is String and x.length() == 16 and x.is_valid_hex_number() and x[0] != "-" and x[0] != "+"):
			return false
		var f: float = SimMathx.f64(x)
		square += f * f
	return absf(square - 1.0) < 0.01   # false too for an infinity or a not-a-number


static func _whole(v) -> bool:
	return v is int or (v is float and is_finite(v) and v == floorf(v))


## A planet dial's key and step: the key one of WorldDials.KEYS, the step a whole number either side of 0, as far as the data's table
## for that dial goes (dialClimate reads dials.json's "climate"; five numbers are steps -2 to +2). No table: step 0 only.
static func _step(k: String, v) -> bool:
	if not (WorldDials.KEYS.has(k) and _whole(v)):
		return false
	var table = WorldDials.data().get(k.trim_prefix("dial").to_lower())
	var most: int = (table as Array).size() >> 1 if table is Array else 0
	return absf(float(v)) <= most


## A key from the other PC is named in the log only if it is one of the game's setup keys: any other text it sends stays out (Legal's
## rule for the LAN log, game numbers only).
static func _name(k) -> String:
	if k is String and (NetLan.SETUP.has(k) or NetLan.SETUP2.has(k) or NetLan.SETUP2X.has(k) or WorldDials.KEYS.has(k) or ["planetSize", "arena", "startKind", "startPicked", "flee", "beamSeg", "cross", "outside", "waves", "pace", "manyStarts", "startHeight"].has(k)):
		return String(k)
	return "keys"


static func _value(v, depth: int) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(v)
		TYPE_STRING:
			return String(v).length() <= MAX_TEXT
		TYPE_ARRAY:
			if depth >= MAX_DEPTH or v.size() > MAX_LIST:
				return false
			for x in v:
				if not _value(x, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			if depth >= MAX_DEPTH or v.size() > MAX_LIST:
				return false
			for k in v:
				if not (k is String) or String(k).length() > MAX_TEXT or not _value(v[k], depth + 1):
					return false
			return true
	return false
