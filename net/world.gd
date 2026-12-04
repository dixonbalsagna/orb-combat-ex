class_name NetWorld
extends RefCounted
## The world a match was built with, as the hello compares it (docs/net/rollback.md section 11; docs/net/world-digest-proposal.md).
## Each PC builds the world from the seed, the data and its own caches, and a cache that differs by what was played before builds
## another world (World's town-cache-key, 54bda7af). Compared once, before the first tick, that is a refusal at the start that
## names what differs, not OUT OF STEP later. Four parts:
##   g  the ground: the ring's base heights and water (SimHash hashes only the ground's changes) and the field records
##   t  the towns: every building's laid record (where, how big, what kind) and planet point, and every tree. SimHash leaves a far
##      building nothing has touched out (its plan is in the match key), so a far town laid another way would pass it
##   s  the match: SimHash at tick 0 (the people, the fighters, the director and the rest)
##   n  how many buildings stand, so the refusal can say how the towns differ
## About 95 ms at a Big planet 7 on a busy PC (49 at Medium), once a match, against a 13 s build; nothing a tick.

const TOWN: Array = ["x", "z", "w", "d", "h", "row", "floors", "kind", "district", "shape", "landmark", "maxhp", "pop", "seed"]


## The digest of S as built, before its first tick.
static func digest(S: SimState) -> Dictionary:
	var g := HashingContext.new()
	g.start(HashingContext.HASH_MD5)
	_put(g, S.base.to_byte_array())
	_put(g, S.water.to_byte_array())
	_put(g, var_to_bytes(S.fieldRecs))
	return {"g": g.finish().hex_encode(), "t": _towns(S), "s": str(SimHash.stateHash(S).gameplay), "n": S.buildings.size()}


static func _towns(S: SimState) -> String:
	var md := HashingContext.new()
	md.start(HashingContext.HASH_MD5)
	var v := PackedFloat64Array()
	var bound: bool = S.bound()
	v.append(S.buildings.size())
	for i in range(S.buildings.size()):
		var rec = S.bG[i] if bound else S.buildings[i]   # the laid record, as SimHash reads it
		for k in TOWN:
			var x = rec.get(k)
			match typeof(x):
				TYPE_FLOAT, TYPE_INT:
					v.append(x)
				TYPE_STRING:
					var b: PackedByteArray = String(x).to_utf8_buffer()
					b.append(0)
					_put(md, b)
				_:
					v.append(-1.0)
	v.append(S.trees.size())
	for t in S.trees:
		v.append(t.x)
		v.append(t.h)
	_put(md, v.to_byte_array())
	_put(md, S.bDir.to_byte_array())   # each far building's planet point, where World laid it
	return md.finish().hex_encode()


## Bytes into a digest. An empty part (a world with no water or no towns: the arena) adds nothing, as before, without the engine's error line.
static func _put(ctx: HashingContext, b: PackedByteArray) -> void:
	if not b.is_empty():
		ctx.update(b)


## "" when a and b are the same world (or neither PC sent one: the loopback checks), else which part differs, for the log.
static func differs(a: Dictionary, b: Dictionary) -> String:
	if a.is_empty() and b.is_empty():
		return ""
	if a.is_empty() or b.is_empty():
		return "one PC sent no world"
	if str(a.get("g", "")) != str(b.get("g", "")):
		return "the ground"
	if int(a.get("n", -1)) != int(b.get("n", -1)):
		return "the towns, %d buildings here and %d there" % [int(a.get("n", -1)), int(b.get("n", -1))]
	if str(a.get("t", "")) != str(b.get("t", "")):
		return "the towns, laid another way"
	if str(a.get("s", "")) != str(b.get("s", "")):
		return "the match at its first tick"
	return ""


## A world for the log: each part's first 12 hex digits and the count. Game numbers only (Legal, 2026-12-01): the other PC's parts
## come from its packet, so anything in them that isn't hex digits shows as "?", and no name, path or address can reach the log.
static func line(w: Dictionary) -> String:
	if w.is_empty():
		return "none"
	return "g %s t %s s %s n %d" % [_hex(w.get("g", "")), _hex(w.get("t", "")), _hex(w.get("s", "")), int(w.get("n", -1))]


static func _hex(v) -> String:
	var s: String = str(v).left(12)
	return s if s != "" and s.is_valid_hex_number(false) else "?"
