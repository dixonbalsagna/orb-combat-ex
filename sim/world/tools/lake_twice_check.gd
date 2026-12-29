extends "res://sim/world/tools/check_base.gd"
## Two things the new planets' lake records must hold (World, 28 December; QA's cold read).
##   THE SAME TWICE: a match built again after a match on a planet of another size has the same lakes, to the bit (what is read about the edges of the cube's faces is kept between lakes only while it is
##                   the same field's; kept longer, two PCs that played different matches before would build different worlds).
##   THE RING'S LIST: the column water (WorldLakes.refill, where the planet's own water is off), the director and the renderer read S.planetRing.lakes: it has one entry a lake that stands, at that lake's
##                   level, and none for a lake the bank rule removed.
##   godot --headless --path . --script res://sim/world/tools/lake_twice_check.gd
## Each planet's field is kept for the process, so two matches seldom ask the memo the same key: the memo has a row of its own, one edge node asked on one planet's field and then on an unbuilt planet's.
## Controls, which must FAIL: -- --keep-memo (the memo outlives its field: the memo's row), -- --stale-plan (the list is not told: the list's).

const SEED: int = 77
const FIRST: Array = [7, "medium"]
const OTHER: Array = [4, "big"]

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


## One match on a new planet: its lakes as text (one line a lake), and what the list and the records say of each standing lake's level.
func _lakes(one: Array) -> Dictionary:
	WorldFill.setFlood(true)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, SEED, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": one[0], "planetGen": 3, "planetSize": one[1]})
	var text := PackedStringArray()
	var stand: Array = []
	var list: Array = []
	var told: Dictionary = {}
	for rec in S.fieldRecs:
		if str(rec.k) != "lake":
			continue
		var nodes: Array = rec.nodes.keys()
		nodes.sort()
		var dug: Array = []
		for key in ["dug", "raised"]:
			var d: Dictionary = rec.get(key, {})
			var ks: Array = d.keys()
			ks.sort()
			for k in ks:
				dug.append([key, k, d[k]])
		text.append(var_to_str([rec.id, rec.level, rec.get("bank", ""), rec.face, rec.r, nodes, dug]))
		var b: String = str(rec.get("bank", ""))
		told[b] = int(told.get(b, 0)) + 1
		if b != "none":
			stand.append(float(rec.level))
	for lk in S.planetRing.get("lakes", []):
		if lk.size() == 4:
			list.append(float(lk[2]))
	stand.sort()
	list.sort()
	SimCore.dispose(S)
	return {"text": text, "stand": stand, "list": list, "told": told}


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if str(arg) == "--keep-memo":
			WorldWaterRec.twinMemoKept = true
		if str(arg) == "--stale-plan":
			WorldWaterRec.planStale = true
	WorldDeep.setOn(true)
	WorldRanges.setOn(true)
	WorldCraters.setCutOnly(true)
	WorldCraters.setFlattenHeld(true)
	var a: Dictionary = _lakes(FIRST)
	var between: Dictionary = _lakes(OTHER)
	var again: Dictionary = _lakes(FIRST)
	print("planet %s %d: %d lakes %s; then planet %s %d: %d lakes %s" % [FIRST[1], FIRST[0], a.text.size(), a.told, OTHER[1], OTHER[0], between.text.size(), between.told])
	var differ: int = absi(a.text.size() - again.text.size())
	for i in range(mini(a.text.size(), again.text.size())):
		if a.text[i] != again.text[i]:
			differ += 1
	ok(a.text.size() > 0 and between.text.size() > 0, "there are lakes to compare")
	ok(differ == 0, "built again after a match of another size, the same lakes to the bit (%d differ)" % differ)
	var changed: int = int(a.told.get("lowered", 0)) + int(a.told.get("none", 0)) + int(between.told.get("lowered", 0)) + int(between.told.get("none", 0))
	ok(changed > 0, "the bank rule lowered or removed a lake, so the list row can fail (%d)" % changed)
	ok(a.list == a.stand and between.list == between.stand, "the ring's list has each standing lake at its level and no other (%d and %d entries for %d and %d lakes)" % [a.list.size(), between.list.size(), a.stand.size(), between.stand.size()])
	var F1 = WorldField.of(WorldPlanet.make(int(FIRST[0])))
	var edge: int = (F1.N / 2) * F1.side   # face 0, i 0, j the middle: a node of two faces
	var twins: Array = WorldWaterRec._twinsOf(F1, edge)
	var F2 = WorldField.of(WorldPlanet.make(999))
	var unread: bool = F2.N == F1.N and not twins.is_empty()
	for tw in twins:
		unread = unread and F2.b[int(tw)] == WorldField.UNKNOWN
	var asked: Array = WorldWaterRec._twinsOf(F2, edge)
	var read: bool = not asked.is_empty()
	for tw in asked:
		read = read and F2.b[int(tw)] != WorldField.UNKNOWN
	ok(unread, "there is a twin to ask for, not yet read on the second planet (%d)" % twins.size())
	ok(read, "asked on another planet's field, the twin is read there")
	print("LAKE TWICE: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
