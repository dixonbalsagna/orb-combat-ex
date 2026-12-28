extends "res://sim/world/tools/check_base.gd"
# CHECK (with the planet rows on): no wall over 3 bh along the line that the deepening made or made taller; the control, ocean.json's footSlope set to 0, must find such walls. With the rows off it only
# prints. Also prints the steps steeper than 45 degrees along the fight's line, and what makes each, on big planets 7, 4, 5 and 9. The line is the baked start's, whole (every column, one circuit).
# It reads whatever rows are on: run it once with the planet rows on (the new planets) and once off (today's).
#   godot --headless --path . --script res://sim/world/tools/step_count.gd
## A step is a run of neighbouring columns, all rising or all falling over 45 degrees. It is named at its steepest column, by the first of these that already has it:
##   the generator (terraces and canyons: gone with land.json's plateau mix and canyon depth at 0; else mountains: over the mountain line; else other land), the deep sea's deepening,
##   a record (a town's lot or pad, a river, a lake, a platform), the strip (marks on the columns).
const BH: float = 75.0
const TALL: float = 3.0    # bh: the walls the rows count
const TALLER: float = 0.5  # bh over the natural ground: what counts as the deepening's doing

var madeFoot: int = 0      # walls over TALL the deepening made or made taller, with the foot
var madeFade: int = 0      # ... and without it (the control)
var deepSeen: bool = false


func _init() -> void:
	WorldLand.dataHash()
	for planet in [7, 4, 5, 9]:
		_count(planet)
	var good: bool = true
	if deepSeen:
		good = madeFoot == 0 and madeFade > 0
		print("  %s no wall over %.0f bh that the deepening made or made taller, along the lines: %d" % ["ok  " if madeFoot == 0 else "FAIL", TALL, madeFoot])
		print("  %s control, with the mend off the row above fails: %d such walls" % ["ok  " if madeFade > 0 else "FAIL", madeFade])
	else:
		print("  deep seas off: nothing for the rows to read")
	print("STEP COUNT: %d check(s) failed" % [int(deepSeen and madeFoot != 0) + int(deepSeen and madeFade == 0)])
	end_check(0 if good else 1)


## The walls over TALL along the line (h, with records) whose rise the deep ground makes: at least TALLER more than the natural ground's rise over the same columns, and half the wall or more.
static func _made(n: PackedFloat64Array, m: PackedFloat64Array, h: PackedFloat64Array) -> int:
	var out: int = 0
	var nc: int = h.size()
	var i0: int = 0
	while i0 < nc and absf(h[(i0 + 1) % nc] - h[i0]) / SimConst.COL > 1.0:
		i0 += 1
	var k: int = 0
	while k < nc:
		var i: int = (i0 + k) % nc
		var d: float = (h[(i + 1) % nc] - h[i]) / SimConst.COL
		if absf(d) <= 1.0:
			k += 1
			continue
		k += 1
		while k < nc:
			var j: int = (i0 + k) % nc
			var e: float = (h[(j + 1) % nc] - h[j]) / SimConst.COL
			if absf(e) <= 1.0 or signf(e) != signf(d):
				break
			k += 1
		var z: int = (i0 + k) % nc
		var tall: float = absf(h[z] - h[i]) / BH
		var deep: float = (m[z] - m[i]) * signf(d) / BH
		if tall > TALL and deep >= 0.5 * tall and deep - maxf(0.0, (n[z] - n[i]) * signf(d) / BH) > TALLER:
			out += 1
	return out


func _count(planet: int) -> void:
	var su: Dictionary = {"horde": false, "intro": "skip", "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "big"}
	# the prepared start's line, read straight from the baked file: the mend re-stamps the file's ground key and moves no spot (the bake reads the sea by its sign only), so the line is right before the rebake too
	WorldStarts.data()["enabled"] = true
	var sizes: Dictionary = WorldStarts.bakedData().get("sizes", {})
	var found: bool = false
	for e in sizes.get("big", {}).get("starts", []):
		if e is Dictionary and int(e.get("planet", -1)) == planet and e.has("arena"):
			su["arena"] = e.arena
			found = true
			break
	if not found:
		print("  PROBE planet %d: no prepared start in the file in force (today's planets have their own file): the default line" % planet)
	su["intro"] = false
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var seed_: int = int(S.planetRing.seed)
	var F = WorldField.of(WorldPlanet.make(seed_))
	var flat = null   # a second field of the same planet, its nodes read with no terraces and no canyons
	var deepOn: bool = F.P.deepSea
	var mix: float = WorldLand.K_P_MIX
	var cut: float = WorldLand.K_K_DEPTH
	var nc: int = SimConst.NC
	var g := PackedFloat64Array()
	g.resize(nc)
	for i in range(nc):
		g[i] = WorldTerrain.groundY(S, float(i) * SimConst.COL)
	if deepOn:
		deepSeen = true
		var foot: float = float(WorldDeep._d.footSlope)
		var hn := PackedFloat64Array()   # natural, deep with the foot, deep without; then the two deep ones with the records
		var hm := PackedFloat64Array()
		var ho := PackedFloat64Array()
		var rm := PackedFloat64Array()
		var ro := PackedFloat64Array()
		for i in range(nc):
			SimField.pointAt(S, float(i) * SimConst.COL)
			var px: float = SimField.ox
			var py: float = SimField.oy
			var pz: float = SimField.oz
			F.P.deepSea = false
			WorldField.sample(F, px, py, pz)
			hn.append(F.oh)
			F.P.deepSea = true
			WorldField.sample(F, px, py, pz)
			hm.append(F.oh)
			rm.append(WorldField.applyRecords(S, px, py, pz, hm[i]))
			WorldDeep._d["footSlope"] = 0.0
			WorldField.sample(F, px, py, pz)
			ho.append(F.oh)
			ro.append(WorldField.applyRecords(S, px, py, pz, ho[i]))
			WorldDeep._d["footSlope"] = foot
		var a: int = _made(hn, hm, rm)
		var b: int = _made(hn, ho, ro)
		madeFoot += a
		madeFade += b
		print("  PROBE planet %d: walls over %.0f bh the deepening made or made taller: %d with the foot, %d without" % [planet, TALL, a, b])
	var made: Dictionary = {}   # maker -> [steps, at 70 degrees or more, at a shore, rising or falling 1 bh or more, the tallest in bh, the steepest in degrees, its x]
	var i0: int = 0
	while i0 < nc and absf(g[(i0 + 1) % nc] - g[i0]) / SimConst.COL > 1.0:   # start the circuit between steps
		i0 += 1
	var k: int = 0
	while k < nc:
		var i: int = (i0 + k) % nc
		var d: float = (g[(i + 1) % nc] - g[i]) / SimConst.COL
		if absf(d) <= 1.0:
			k += 1
			continue
		var best: float = absf(d)
		var at: int = i
		var lo: float = minf(g[i], g[(i + 1) % nc])
		var hi: float = maxf(g[i], g[(i + 1) % nc])
		k += 1
		while k < nc:
			var j: int = (i0 + k) % nc
			var e: float = (g[(j + 1) % nc] - g[j]) / SimConst.COL
			if absf(e) <= 1.0 or signf(e) != signf(d):
				break
			lo = minf(lo, g[(j + 1) % nc])
			hi = maxf(hi, g[(j + 1) % nc])
			if absf(e) > best:
				best = absf(e)
				at = j
			k += 1
		# the two ends of the steepest column, layer by layer
		var xa: float = float(at) * SimConst.COL
		var xb: float = float((at + 1) % nc) * SimConst.COL
		var n := [0.0, 0.0]
		var m := [0.0, 0.0]
		var r := [0.0, 0.0]
		var q: Array = [null, null]
		for side in range(2):
			SimField.pointAt(S, xa if side == 0 else xb)
			q[side] = [SimField.ox, SimField.oy, SimField.oz]
			F.P.deepSea = false
			WorldField.sample(F, q[side][0], q[side][1], q[side][2])
			n[side] = F.oh
			F.P.deepSea = deepOn
			WorldField.sample(F, q[side][0], q[side][1], q[side][2])
			m[side] = F.oh
			r[side] = WorldField.applyRecords(S, q[side][0], q[side][1], q[side][2], m[side])
		var steep := func(v: Array) -> bool:
			return absf(float(v[1]) - float(v[0])) / SimConst.COL > 1.0
		var who: String = ""
		if steep.call(n):
			if flat == null:
				flat = _second(F)
			WorldLand.K_P_MIX = 0.0
			WorldLand.K_K_DEPTH = 0.0
			flat.P.deepSea = false
			var p := [0.0, 0.0]
			for side in range(2):
				WorldField.sample(flat, q[side][0], q[side][1], q[side][2])
				p[side] = flat.oh
			flat.P.deepSea = deepOn
			WorldLand.K_P_MIX = mix
			WorldLand.K_K_DEPTH = cut
			if not steep.call(p):
				who = "terraces and canyons"
			elif hi > float(F.P.c.mountainAbove):
				who = "mountains"
			else:
				who = "other land of the generator's"
		elif steep.call(m):
			who = "the deep sea's deepening"
		elif steep.call(r):
			var kinds: Array = []
			for side in range(2):
				for rec in WorldWaterRec.near(S, q[side][0], q[side][1], q[side][2]):
					var nm: String = "a town's flat" if str(rec.k) in ["lot", "pad"] else "a " + str(rec.k)
					if not kinds.has(nm):
						kinds.append(nm)
			kinds.sort()
			who = "a record: " + (", ".join(kinds) if not kinds.is_empty() else "none found near")
		else:
			who = "the strip (marks, or the column's own reading)"
		var tall: float = (hi - lo) / BH
		var shore: bool = lo < 40.0 and hi > -40.0
		var row: Array = made.get(who, [0, 0, 0, 0, 0.0, 0.0, 0.0])
		row[0] += 1
		row[1] += 1 if best >= tan(deg_to_rad(70.0)) else 0
		row[2] += 1 if shore else 0
		row[3] += 1 if tall >= 1.0 else 0
		if tall > row[4]:
			row[4] = tall
		if rad_to_deg(atan(best)) > row[5]:
			row[5] = rad_to_deg(atan(best))
			row[6] = xa
		made[who] = row
	var all: int = 0
	for who in made:
		all += made[who][0]
	print("  PROBE planet %d big, deep seas %s: %d steps over 45 degrees along the line (%d columns)" % [planet, "on" if deepOn else "off", all, nc])
	var names: Array = made.keys()
	names.sort()
	for who in names:
		var v: Array = made[who]
		print("  PROBE   %s: %d steps, %d at 70 degrees or more, %d at a shore, %d of 1 bh or more, the tallest %.1f bh, the steepest %.0f degrees at x %.0f" % [who, v[0], v[1], v[2], v[3], v[4], v[5], v[6]])
	SimCore.dispose(S)


## Another field of F's planet, with its own nodes: F's is put by, a fresh one made, and F's put back.
func _second(F):
	var kept: Dictionary = WorldField._fields.duplicate()
	WorldField.forget()
	var G = WorldField.of(F.P)
	WorldField.forget()
	for key in kept:
		WorldField._fields[key] = kept[key]
	return G
