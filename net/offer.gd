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
	if su.has("waves"):   # the host's wave count: it sizes the run, so nothing but a whole number in range is built
		var w = su.waves
		if not ((w is int or (w is float and is_finite(w) and w == floorf(w))) and int(w) >= 1 and int(w) <= WAVES_MAX):
			return "the waves"
	if su.has("pace") and SimHorde.paceOf(su) == "":   # the host's attack speed: a set this game has (horde.json pace.sets), or none sent
		return "the attack speed"
	if su.has("fights"):
		var f = su.fights
		if not ((f is int or f is float) and [1, 2].has(int(f))):
			return "the fights"
	return ""


## A key from the other PC is named in the log only if it is one of the game's setup keys: any other text it sends stays out (Legal's
## rule for the LAN log, game numbers only).
static func _name(k) -> String:
	if k is String and (NetLan.SETUP.has(k) or NetLan.SETUP2.has(k) or NetLan.SETUP2X.has(k) or ["planetSize", "arena", "flee", "beamSeg", "cross", "outside", "waves", "pace"].has(k)):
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
