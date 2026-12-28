extends "res://sim/world/tools/check_base.gd"
# CHECK: no wall over 3 bh AND over 60 degrees that the deepening made or made taller (by more than 0.5 bh over the natural ground on the same reads). A wall is what a diver sees as a wall: a slope of 45 to
# 60 degrees under the water reads as a steep bank, and curing it would take depth from the open sea, so those are printed and not failed (EP, 28 December). Controls: the same reads with ocean.json's
# footSlope set to 0 (the fade, as before the sloped foot) must find such walls; a made-up step of 65 degrees must be counted and one of 55 must not. Also prints the walls in and at the sea, by HEIGHT and by maker. Out from the shores of big planets 7, 4, 5 and 9, on the field, the ground read every 16 units along 30 bh rays. A
# wall is an unbroken stretch of steps all over 45 degrees, all rising or all falling, that reaches below the sea's level. Counted over 1, 3 and 6 bh of height, and of those, the ones a fighter can
# meet (some of the stretch between the sea's level and 6 bh under it). The deep seas are set on here, whatever the data says; the natural ground is the same read with the deepening off.
#   godot --headless --path . --script res://sim/world/tools/sea_wall_count.gd
## The maker: the deep sea's deepening (the natural ground rises less than a quarter of the wall over the same reads); the natural ground (three quarters or more); both (between). Where the natural
## ground has a part in it, named: ice (the higher end is sea ice or the ice sheet), terraces or canyons (half of it gone with land.json's plateau mix and canyon depth at 0), mountains, other ground.
## One wall may be crossed by more than one ray: these are crossings, not walls.
const BH: float = 75.0
const STEP: float = 16.0
const TALL: float = 3.0    # bh: the walls the rows count
const WALL_DEG: float = 60.0   # ... and only when a part of them over TALL is steeper than this
const TALLER: float = 0.5  # bh over the natural ground: what counts as the deepening's doing

var madeFoot: int = 0      # walls over TALL and over WALL_DEG the deepening made or made taller, with the foot
var madeFade: int = 0      # ... and without it (the control)
var banks: int = 0         # walls over TALL it made that are nowhere over WALL_DEG for TALL: printed, not failed
var thin: int = 0          # planets whose median ocean depth is under FLOOR
const FLOOR: float = 8.0   # bh: Game Design's least median


func _init() -> void:
	var D = load("res://sim/world/tools/deep_check.gd")
	var nc0: int = SimConst.PLANET_NC
	WorldLand.dataHash()
	WorldClimate.useGen(3)
	WorldPlacesTable.ignore = true
	WorldRanges.setOn(true)
	WorldDeep.setOn(true)
	for size in ["big"]:
		for sd in [7, 4, 5, 9]:
			SimConst.setPlanet(WorldPlanetSize.colsOf({"planet": sd, "planetSize": size}))
			WorldPlanet.forget()
			_count(D, size, sd)
	SimConst.setPlanet(nc0)
	var steep: bool = _madeUp(65.0) == 1
	var gentle: bool = _madeUp(55.0) == 0
	var good: bool = madeFoot == 0 and madeFade > 0 and steep and gentle and thin == 0
	print("  %s no wall over %.0f bh and over %.0f degrees that the deepening made or made taller, along the rays: %d" % ["ok  " if madeFoot == 0 else "FAIL", TALL, WALL_DEG, madeFoot])
	print("  %s control, with the mend off the row above fails: %d such walls" % ["ok  " if madeFade > 0 else "FAIL", madeFade])
	print("  %s control, a made-up step of 65 degrees is counted" % ["ok  " if steep else "FAIL"])
	print("  %s control, a made-up step of 55 degrees is not" % ["ok  " if gentle else "FAIL"])
	print("  PROBE slopes over %.0f bh between 45 and %.0f degrees that the deepening made or made taller, with the foot (information, not failed): %d" % [TALL, WALL_DEG, banks])
	print("SEA WALL COUNT: done")
	end_check(0 if good else 1)


## The depth of the open sea over the planet's sample points (those under the sea in the natural ground), so nobody thins the oceans by accident: for today's (no deepening), the deepening as it was (the
## foot off) and with the foot, the median, the deepest and the share over 8, 11 and 17 bh; for all of the sea, and split in three: within 25 bh of a coast (a land node of the bake's), else within 25 bh
## of floating ice, else neither. The row: with the foot the median is FLOOR bh or more (Game Design, docs/design/the-plunge.md section 3).
func _depths(F, pts: Array, sd: int) -> void:
	var foot: float = float(WorldDeep._d.footSlope)
	var names: Array = ["all the sea", "within 25 bh of a coast", "else within 25 bh of ice", "neither"]
	var at: Array = []
	var cls: Array = []
	var nat: Array = []
	F.footCells.clear()
	WorldDeep._d["footSlope"] = 0.5   # the land cells reach further at a gentler slope: far enough to say "within 25 bh"
	for p in pts:
		F.P.deepSea = false
		WorldField.sample(F, p[0], p[1], p[2])
		if F.oh >= 0.0:
			continue
		nat.append(-F.oh / BH)
		F.P.deepSea = true
		var c: int = 3
		if WorldDeep.landWay(F, p[0], p[1], p[2], 25.0) < 24.99:
			c = 1
		elif WorldDeep.iceWay(F.P, p[0], p[1], p[2], 25.0) < 24.99:
			c = 2
		cls.append(c)
		at.append(p)
	F.footCells.clear()
	var runs: Array = []
	for c in range(4):
		runs.append([PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()])
	for i in range(at.size()):
		var p: Array = at[i]
		F.P.deepSea = true
		WorldDeep._d["footSlope"] = 0.0
		WorldField.sample(F, p[0], p[1], p[2])
		var was: float = -F.oh / BH
		WorldDeep._d["footSlope"] = foot
		WorldField.sample(F, p[0], p[1], p[2])
		var now: float = -F.oh / BH
		for c in [0, cls[i]]:
			runs[c][0].append(nat[i])
			runs[c][1].append(was)
			runs[c][2].append(now)
	var labels: Array = ["today's (no deepening)", "before (deepening, foot off)", "after (foot on)"]
	for c in range(4):
		for k in range(3):
			var v: PackedFloat64Array = runs[c][k]
			v.sort()
			if v.is_empty():
				continue
			var over: Array = [0, 0, 0]
			for h in v:
				for t in range(3):
					if h > [8.0, 11.0, 17.0][t]:
						over[t] += 1
			var n_: float = float(v.size())
			print("  PROBE planet %d ocean depth, %s, %s: median %.2f bh, greatest %.1f bh, over 8 / 11 / 17 bh: %.0f%% / %.0f%% / %.0f%% (%d points)" % [sd, names[c], labels[k], v[v.size() / 2], v[v.size() - 1], 100.0 * over[0] / n_, 100.0 * over[1] / n_, 100.0 * over[2] / n_, v.size()])
	var all: PackedFloat64Array = runs[0][2]
	all.sort()
	var median: float = all[all.size() / 2] if not all.is_empty() else 0.0
	if median < FLOOR:
		thin += 1
	print("  %s planet %d: the median ocean depth with the foot is %.0f bh or more: %.2f" % ["ok  " if median >= FLOOR else "FAIL", sd, FLOOR, median])


## The stretches over TALL along a ray (every step over 45 degrees, one way) that are at least TALLER higher than the natural ground on the same reads: those with a part over TALL that is steeper than
## WALL_DEG from end to end of the part are counted; the others are added to `bank` as [height in bh, degrees on the whole, the first step's index].
static func _made(n: PackedFloat64Array, m: PackedFloat64Array, bank: Array) -> int:
	var out: int = 0
	var i: int = 0
	var last: int = m.size() - 1
	var least: float = tan(deg_to_rad(WALL_DEG))
	while i < last:
		var d: float = (m[i + 1] - m[i]) / STEP
		if absf(d) <= 1.0:
			i += 1
			continue
		var j: int = i + 1
		while j < last and absf((m[j + 1] - m[j]) / STEP) > 1.0 and signf(m[j + 1] - m[j]) == signf(d):
			j += 1
		var tall: float = absf(m[j] - m[i]) / BH
		var own: float = maxf(0.0, (n[j] - n[i]) * signf(d)) / BH
		if tall > TALL and minf(m[i], m[j]) < 0.0 and tall - own > TALLER:
			var wall: bool = false
			for x in range(i, j):
				for y in range(x + 1, j + 1):
					var rise: float = absf(m[y] - m[x])
					if rise > TALL * BH and rise > least * float(y - x) * STEP:
						wall = true
			if wall:
				out += 1
			else:
				bank.append([tall, rad_to_deg(atan(tall * BH / (float(j - i) * STEP))), i])
		i = j
	return out


## A made-up sea floor with one step of `deg` degrees, about 4 bh tall, on flat natural ground: what _made counts on it.
static func _madeUp(deg: float) -> int:
	var n := PackedFloat64Array()
	var m := PackedFloat64Array()
	var fall: float = tan(deg_to_rad(deg)) * STEP
	var h: float = -BH
	for i in range(40):
		n.append(-BH)
		m.append(h)
		if i >= 5 and h > -5.0 * BH:
			h -= fall
	return _made(n, m, [])


func _count(D, size: String, sd: int) -> void:
	var P = WorldPlanet.make(sd)
	var F = WorldField.of(P)
	var kept: Dictionary = WorldField._fields.duplicate()
	WorldField.forget()
	var flat = WorldField.of(P)   # its own nodes, read with no terraces and no canyons
	WorldField.forget()
	for key in kept:
		WorldField._fields[key] = kept[key]
	var mix: float = WorldLand.K_P_MIX
	var cut: float = WorldLand.K_K_DEPTH
	var pts: Array = D.points(sd)
	P.deepSea = false
	var starts: Array = []
	for e in D._shores(P, pts, D.surf(P, pts)[0]):
		if e[1] < 0.0:
			starts.append(e[0])
	P.deepSea = true
	var use: Array = []
	for i in range(0, starts.size(), maxi(1, starts.size() / 100)):
		use.append(starts[i])
	_depths(F, pts, sd)
	var R: float = P.R
	var tally: Dictionary = {}   # maker -> [over 1, over 3, over 6, met over 1, met over 3, met over 6, the tallest in bh]
	var rays: int = 0
	var steps: int = int(30.0 * BH / STEP)
	for s in use:
		var c := Vector3(s[0], s[1], s[2]).normalized()
		var t1 := c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := c.cross(t1).normalized()
		for way in [t1, -t1, t2, -t2]:
			rays += 1
			var at: Array = []
			var n := PackedFloat64Array()
			var m := PackedFloat64Array()
			var o := PackedFloat64Array()
			var foot: float = float(WorldDeep._d.footSlope)
			for i in range(steps + 1):
				var a: float = float(i) * STEP / R
				var p: Vector3 = (c * cos(a) + way * sin(a)).normalized()
				at.append(p)
				F.P.deepSea = false
				WorldField.sample(F, p.x, p.y, p.z)
				n.append(F.oh)
				F.P.deepSea = true
				WorldField.sample(F, p.x, p.y, p.z)
				m.append(F.oh)
				WorldDeep._d["footSlope"] = 0.0
				WorldField.sample(F, p.x, p.y, p.z)
				o.append(F.oh)
				WorldDeep._d["footSlope"] = foot
			var gentle: Array = []
			madeFoot += _made(n, m, gentle)
			madeFade += _made(n, o, [])
			for g in gentle:
				banks += 1
				var q: Vector3 = at[g[2]]
				print("  PROBE   planet %d, a slope of %.1f bh at %.0f degrees, ray %d, %.0f units from the shore, sine of latitude %.3f" % [sd, g[0], g[1], rays, float(g[2]) * STEP, q.y])
			var i: int = 0
			while i < steps:
				var d: float = (m[i + 1] - m[i]) / STEP
				if absf(d) <= 1.0:
					i += 1
					continue
				var j: int = i + 1
				while j < steps and absf((m[j + 1] - m[j]) / STEP) > 1.0 and signf(m[j + 1] - m[j]) == signf(d):
					j += 1
				var tall: float = absf(m[j] - m[i]) / BH
				var low: float = minf(m[i], m[j])
				var high: float = maxf(m[i], m[j])
				if tall > 1.0 and low < 0.0:
					var own: float = maxf(0.0, (n[j] - n[i]) * signf(d)) / BH
					var who: String = "the deep sea's deepening"
					if own >= 0.25 * tall:
						var top: int = i if m[i] > m[j] else j
						var q: Vector3 = at[top]
						F.P.deepSea = false
						WorldField.sample(F, q.x, q.y, q.z)
						var bio: int = F.ob
						var ground_: String = "ice"
						if bio != WorldPlanet.BIO_ICE_SHEET and bio != WorldPlanet.BIO_SEA_ICE:
							WorldLand.K_P_MIX = 0.0
							WorldLand.K_K_DEPTH = 0.0
							flat.P.deepSea = false
							WorldField.sample(flat, at[i].x, at[i].y, at[i].z)
							var h0: float = flat.oh
							WorldField.sample(flat, at[j].x, at[j].y, at[j].z)
							var h1: float = flat.oh
							WorldLand.K_P_MIX = mix
							WorldLand.K_K_DEPTH = cut
							if absf(h1 - h0) / BH < 0.5 * own:
								ground_ = "terraces or canyons"
							elif n[top] > float(P.c.mountainAbove):
								ground_ = "mountains"
							else:
								ground_ = "other ground"
						F.P.deepSea = true
						who = ("the natural ground: " if own >= 0.75 * tall else "both, the natural part: ") + ground_
					var met: bool = low <= 0.0 and high >= -6.0 * BH
					var row: Array = tally.get(who, [0, 0, 0, 0, 0, 0, 0.0])
					for k in range(3):
						if tall > [1.0, 3.0, 6.0][k]:
							row[k] += 1
							row[3 + k] += 1 if met else 0
					row[6] = maxf(row[6], tall)
					tally[who] = row
				i = j
	print("  PROBE %s planet %d: %d rays from %d shore points, the ground read every %.0f units" % [size, sd, rays, use.size(), STEP])
	var names: Array = tally.keys()
	names.sort()
	for who in names:
		var v: Array = tally[who]
		print("  PROBE   %s: walls over 1 / 3 / 6 bh: %d / %d / %d; of those a fighter meets: %d / %d / %d; the tallest %.1f bh" % [who, v[0], v[1], v[2], v[3], v[4], v[5], v[6]])
	if names.is_empty():
		print("  PROBE   no wall over 1 bh reaching under the sea")
