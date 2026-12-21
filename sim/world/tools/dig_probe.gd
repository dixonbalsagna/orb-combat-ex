extends "res://sim/world/tools/check_base.gd"
# PROBE (scratch): the world's digest at tick 0 for setups, whole (newMatch), printed for a cross-tree compare.
const SETUPS: Array = [
	{"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "small"},
	{"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"},
	{"planet": 12, "touch": 1, "planetGen": 3, "planetSize": "medium"},
	{"planet": 3, "touch": 2, "planetGen": 3, "planetSize": "medium"},
	{"planet": 17, "touch": 4, "planetGen": 3, "planetSize": "medium"},
	{"planet": 13, "touch": 3, "planetGen": 3, "planetSize": "small"},
	{"planet": 5, "touch": 2, "planetGen": 3, "planetSize": "big"},
	{"planet": 9, "touch": 5, "planetGen": 3, "planetSize": "big"},
	{"planet": 3, "touch": 3, "planetGen": 2, "planetSize": "medium"},
	{"planet": 11, "touch": 3, "planetGen": 1},
]
func _init() -> void:
	for e in SETUPS:
		var su: Dictionary = {"intro": false, "horde": false, "v2": [true, true], "assists": [[], []]}
		su.merge(e, true)
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 11, {"p1": false, "p2": false}, su)
		var d: Dictionary = NetWorld.digest(S)
		var lk: int = 0
		var dg: int = 0
		for r in S.fieldRecs:
			if r is Dictionary and r.get("k", "") == "lake":
				lk += 1
				dg += int(r.get("dug", {}).size()) + int(r.nodes.size())
		var h := HashingContext.new()
		h.start(HashingContext.HASH_MD5)
		h.update(var_to_bytes(S.fieldRecs))
		print("DIG ", var_to_str(e).replace("\n", " "), " g=", d.g, " t=", d.t, " s=", d.s, " n=", d.n, " lakes=", lk, " lakenodes=", dg, " recs=", h.finish().hex_encode().substr(0, 12))
		SimCore.dispose(S)
	end_check(0)
