extends "res://sim/world/tools/check_base.gd"
# The one shot of the 27 December report, staged (small houses break with their ground; no floors below the floor line): a fighter beside a group of small village houses
# holds the right stick to its top stage, aimed down at the middle of the group, and lets go. The beam is the game's own (the stick's hold through SimCore.step, the trial
# beam and its stream as Orb's build plays them); nothing here calls a dig. The group is found, not written down: the first planet and touch whose match line holds a town
# with at least GROUP_MIN small houses within GROUP_R of one of them. Every dig lies on the fight line (depth 0), and the houses stand behind it: only the hole's width
# reaches them. Run at two tiers, on today's planets and on the new ones (rows crater_cut_only and planet_change, with heap records).
# Each shot is played twice. Switch off (stages.json undermine): which houses the hole reaches, and the tick each one's ground dropped; some must be left standing over it,
# or the rows prove nothing. Switch on: each of those is down by that tick, and no small house is left standing over more than a body height of hole, read two ways (the
# rule's own drop, and the ground at its middle and sides against what it was before the shot).
# The group is one the hole does reach at the must tier, found by playing the shot with the switch off: where the houses stand too far back it is passed over, not
# tested (planets 7, 4, 5, 9 first, then the rest).
#   godot --headless --path . --script res://sim/world/tools/beam_house_check.gd -- [--planet=7] [--touch=3] [--tier=4]
const DROP: float = 75.0        # one body height
const GROUP_R: float = 600.0    # a group: small houses of one town within this of one of them, along the line
const GROUP_MIN: int = 4
const WATCH_R: float = 6000.0   # the houses watched: within this of the group's middle
const HIGH: float = 900.0       # the shooter's hand above the ground at the middle
const SECTOR: int = 27          # the stick's aim: down and toward +x, 56 degrees below level (0 is right, counter-clockwise, 11.25 degrees each)
const MUST_TIER: int = 4        # at this tier the shot must reach a house; at tier 1 reaching none is told, not failed
const MORE: Array = [1, 2, 3, 6, 8, 10, 11, 12]   # looked at when none of the four first has a group the hole reaches
const TRIES: int = 12           # shots spent looking, at most
const PTS: Array = [[0.0, 0.0], [-1.0, 0.0], [1.0, 0.0], [0.0, -1.0], [0.0, 1.0]]
var fails: int = 0
var planets: Array = [7, 4, 5, 9]
var touches: Array = [3, 1, 2]
var tiers: Array = [1, 4]


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _setup(planet: int, touch: int) -> Dictionary:
	var setup: Dictionary = {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": "big", "beamSeg": true}
	var spot: Dictionary = WorldStarts.baked(setup)   # where the game starts such a match, when the data says starts are on
	if spot.has("arena"):
		setup["arena"] = spot["arena"]
	return setup


func _match(planet: int, touch: int) -> SimState:
	WorldClimate.useGen(3)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, _setup(planet, touch))
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 100000.0
	for i in range(10):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	return S


func _small(b) -> bool:
	return b.kind == "house" and b.landmark == 0 and WorldBrunt.isHouse(b)


## The groups of standing small houses on this match's line, the largest of each town, the largest first: [members' indices, middle x] each; none under GROUP_MIN.
func _groups(S: SimState, planet: int) -> Array:
	var P: WorldPlanet.Planet = WorldPlanet.make(planet)
	var town: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		var pl: int = int(b.place)
		if b.alive and _small(b) and pl >= 0 and pl < P.kind.size() and int(P.kind[pl]) == WorldPlanet.KIND_TOWN:
			town.append(i)
	var best: Dictionary = {}   # place -> [members, middle x]
	for i in town:
		var c = S.buildings[i]
		var members: Array = []
		var sum: float = 0.0
		for j in town:
			var m = S.buildings[j]
			var d: float = SimWrap.sdx(c.x, m.x)
			if int(m.place) == int(c.place) and absf(d) <= GROUP_R:
				members.append(j)
				sum += d
		if members.size() >= GROUP_MIN and (not best.has(int(c.place)) or members.size() > (best[int(c.place)][0] as Array).size()):
			best[int(c.place)] = [members, SimWrap.wrap(float(c.x) + sum / float(members.size()))]
	var out: Array = best.values()
	out.sort_custom(func(x, y): return (x[0] as Array).size() > (y[0] as Array).size() or ((x[0] as Array).size() == (y[0] as Array).size() and (x[0] as Array)[0] < (y[0] as Array)[0]))
	return out


## The first planet, touch and group where the shot's hole reaches a house the blast leaves standing on the dig's tick (switch off), at the must tier: [planet, touch, members, middle x]. With no must tier asked for, the first group.
## When the tries run out or none is reached: the first group, so the rows say so; [] when no line has one.
func _find() -> Array:
	var first: Array = []
	var tried: int = 0
	for p in planets:
		for t in touches:
			var S: SimState = _match(int(p), int(t))
			var groups: Array = _groups(S, int(p))
			SimCore.dispose(S)
			for g in groups.slice(0, 3):
				var found: Array = [int(p), int(t), g[0], g[1]]
				if not tiers.has(MUST_TIER):
					return found
				if first.is_empty():
					first = found
				if tried >= TRIES:
					return first
				tried += 1
				var off: Dictionary = _shot(found, MUST_TIER, false)
				if str(off["bad"]) == "" and (off["upThen"] as Dictionary).values().has(true):
					return found
				print("    passed over: planet %d touch %d, a group of %d at x %.0f: the hole reaches no house the shot itself leaves up" % [int(p), int(t), (g[0] as Array).size(), float(g[1])])
	return first


## The ground at house b's middle and four sides, as the game reads it at each depth.
func _ground5(S: SimState, b) -> Array:   # at the house's own depth: without depth rows groundY ignores z and reads the fight's line
	var out: Array = []
	for at in PTS:
		var px: float = SimWrap.wrap(float(b.x) + float(at[0]) * 0.5 * float(b.w))
		var pz: float = float(b.z) + float(at[1]) * 0.5 * float(b.d)
		if S.frame != null and (not S.depthOn or S.deformZ.is_empty()):
			out.append(SimField.atDepth(S, px, pz) + WorldStructures._digAt(S, px, pz, false))
		else:
			out.append(WorldTerrain.groundY(S, px, pz))
	return out


func _sunk(before: Array, after: Array) -> float:
	var most: float = 0.0
	for k in range(before.size()):
		most = maxf(most, float(before[k]) - float(after[k]))
	return most


func _stick(t: int, hold: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = t == 0
	i.rsHeld = t < hold
	i.rsRelease = t == hold
	if t <= hold:
		i.rsMask = DirStick.RB
		i.stanceMask = DirStick.RB
		i.rsDir = SimStrikeRead.RIGHT
		i.rsAim = SECTOR
	return i


## One shot at the group. Returns what was seen; "bad" names why nothing could be measured.
func _shot(found: Array, tier: int, on: bool) -> Dictionary:
	WorldStructures.setUndermine(on)
	WorldStructures.frontPasses = 0
	WorldStructures._frontKey = []
	var S: SimState = _match(int(found[0]), int(found[1]))
	var cx: float = float(found[3])
	var A = S.fighters[0]
	var D = S.fighters[1]
	A.tier = float(tier)
	A.power = float(A.ld.thresholds[tier - 2]) if tier >= 2 else 0.0   # as a match that stands at this tier (sim/core/boons.gd)
	A.ki = 100.0
	var gc: float = WorldTerrain.groundY(S, cx)
	var a: float = float(SECTOR) * 11.25 * PI / 180.0
	A.x = SimWrap.wrap(cx - HIGH * cos(a) / -sin(a))
	A.y = gc + HIGH - 38.0
	A.z = 0.0
	A.vx = 0.0
	A.vy = 0.0
	A.face = 1.0
	D.x = SimWrap.wrap(cx + 3500.0)   # beyond the village and high: far off the aim, so the beam goes where the stick points
	D.y = gc + 2400.0
	D.z = 0.0
	D.vx = 0.0
	D.vy = 0.0
	var watch: Array = []
	var before: Dictionary = {}
	var xs: Dictionary = {}
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and _small(b) and absf(SimWrap.sdx(cx, b.x)) < WATCH_R and WorldStructures.holeDrop(S, i, b) <= DROP:
			watch.append(i)
			before[i] = _ground5(S, b)
			xs[i] = float(b.x)
	var top: int = DirBeamMove.stageCount(A)
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[top - 1]) + 2
	var holeAt: Dictionary = {}    # house -> the tick its ground was first more than DROP down (read on standing and fallen alike)
	var upThen: Dictionary = {}    # house -> was it standing at the end of that tick
	var fellAt: Dictionary = {}
	var stage: int = 0
	var dug: int = 0
	var fired: int = -1
	var quiet: int = 0
	var t: int = 0
	while t < hold + 500 and quiet < 30:
		SimCore.step(S, [_stick(t, hold), SimIntent.new()])
		for e in S.out.fx:
			if e.type == "cue" and e.kind == "beam_stage":
				stage = int(e.text)
			if e.type == "cue" and e.kind == "beam_fire" and fired < 0:
				fired = t
			if e.type == "crater" and absf(SimWrap.sdx(cx, e.x)) < 3000.0:
				dug += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if fired >= 0:
			for i in watch:
				var b = S.buildings[i]
				if not fellAt.has(i) and not b.alive:
					fellAt[i] = t
				if not holeAt.has(i) and WorldStructures.holeDrop(S, i, b) > DROP:
					holeAt[i] = t
					upThen[i] = b.alive
			if S.beams.is_empty():
				quiet += 1
		t += 1
	var left: int = 0         # standing with more than a body height of hole, by the rule's own drop
	var leftGround: int = 0   # ... and by the ground at its middle and sides
	var seenGround: int = 0   # watched houses whose ground dropped by that second reading, standing or not: 0 everywhere would read nothing
	var moved: int = 0
	var worst: float = 0.0
	for i in watch:
		var b = S.buildings[i]
		if absf(SimWrap.sdx(float(xs[i]), b.x)) > 1.0:
			moved += 1
		var sunk: float = _sunk(before[i], _ground5(S, b))
		if sunk > DROP:
			seenGround += 1
		if b.alive:
			if WorldStructures.holeDrop(S, i, b) > DROP:
				left += 1
			var floor_: float = WorldStructures.baseY(S, b)
			var gap: float = 0.0
			for g in _ground5(S, b):
				gap = maxf(gap, floor_ - float(g))
			if gap > DROP and sunk > DROP:   # its floor line over ground that has gone: more than a body height of it in this shot (a house on a slope may stand that far over its low side before any)
				leftGround += 1
				worst = maxf(worst, gap)
				if leftGround <= 8:
					print("    floor over gone ground: house %d x %.0f z %.0f, floor %.0f, %.0f above its lowest point, which fell %.0f in the shot" % [i, b.x, b.z, floor_, gap, sunk])
	for i in watch:   # each house still over a hole: is it a call that never came, or one that was refused? (read last: it changes the match)
		var h = S.buildings[i]
		if on and h.alive and WorldStructures.holeDrop(S, i, h) > DROP:
			var said: float = WorldStructures.holeDrop(S, i, h)
			WorldStructures.undermined(S, h.x, 900.0, null)
			print("    left standing: house %d at x %.0f z %.0f, %.0f units of hole, its ground fell on tick %s; asked again now it %s" % [i, h.x, h.z, said, holeAt.get(i, "never"), "stays" if h.alive else "falls"])
	for i in watch:   # the first left standing with its floor line over gone ground: the two readings, point by point
		var w = S.buildings[i]
		if on and w.alive and _sunk(before[i], _ground5(S, w)) > DROP:
			var now: Array = _ground5(S, w)
			var store: bool = S.planetGen >= 3 and S.frame != null and S.bDir.size() == S.buildings.size() * 3 and int(S.storeN) > 0
			var rows: bool = S.depthOn and not S.deformZ.is_empty()
			print("    READS house %d x %.0f z %.0f w %.0f d %.0f; planetGen %d, store %s, depth rows %s; the rule says %.0f" % [i, w.x, w.z, w.w, w.d, S.planetGen, store, rows, WorldStructures.holeDrop(S, i, w)])
			for k in range(PTS.size()):
				var px: float = SimWrap.wrap(float(w.x) + float(PTS[k][0]) * 0.5 * float(w.w))
				var pz: float = float(w.z) + float(PTS[k][1]) * 0.5 * float(w.d)
				var st: float = 0.0
				if store:
					SimField.placeAt(S, px, pz)
					st = WorldStore.heightDelta(S, SimField.ox, SimField.oy, SimField.oz)
				print("      point %d: ground before %.0f, now %.0f; the rule's parts: store %.0f, columns or rows %.0f" % [k, float(before[i][k]), float(now[k]), st, WorldStructures._digAt(S, px, pz, rows)])
			break
	var lines: Array = []
	for i in holeAt:
		var b = S.buildings[i]
		lines.append("      house %d: %.0f from the middle along the line, %.0f deep, hole at tick %d, %s" % [i, SimWrap.sdx(cx, b.x), float(b.z), int(holeAt[i]) - fired,
				("down at tick %d" % (int(fellAt[i]) - fired)) if fellAt.has(i) else "STANDING"])
	var out: Dictionary = {"bad": "", "top": top, "stage": stage, "fired": fired, "dug": dug, "holeAt": holeAt, "upThen": upThen, "fellAt": fellAt, "left": left,
			"leftGround": leftGround, "seenGround": seenGround, "moved": moved, "worst": worst, "lines": lines, "watched": watch.size(), "tierAfter": int(A.tier),
			"down": watch.filter(func(i): return not S.buildings[i].alive), "passes": WorldStructures.frontPasses}
	if fired < 0:
		out["bad"] = "the stick fired no beam"
	elif stage != top:
		out["bad"] = "it fired at stage %d of %d, not fully charged" % [stage, top]
	SimCore.dispose(S)
	return out


func _world(name: String) -> void:
	var found: Array = _find()
	if found.is_empty():
		ok(false, "%s: no town on any planet's line has %d small houses within %.0f of each other: nothing tested" % [name, GROUP_MIN, GROUP_R])
		return
	print("  %s: planet %d touch %d, a group of %d small houses" % [name, int(found[0]), int(found[1]), (found[2] as Array).size()])
	for tier in tiers:
		var tag: String = "%s, tier %d" % [name, int(tier)]
		var off: Dictionary = _shot(found, int(tier), false)
		if str(off["bad"]) != "":
			ok(false, "%s: %s" % [tag, str(off["bad"])])
			continue
		var reached: Dictionary = off["holeAt"]
		var inGroup: int = 0
		for i in found[2]:
			if reached.has(i):
				inGroup += 1
		print("    %s: fired fully charged (stage %d), %d craters; of %d small houses watched the hole reaches %d (%d of the group's %d)" % [tag, int(off["stage"]), int(off["dug"]),
				int(off["watched"]), reached.size(), inGroup, (found[2] as Array).size()])
		if reached.is_empty():
			if int(tier) >= MUST_TIER:
				ok(false, "%s: the shot's hole reaches no small house: nothing tested" % tag)
			else:
				print("    note %s: the hole reaches no house, no rows at this tier" % tag)
			continue
		var run: Dictionary = _shot(found, int(tier), true)
		WorldStructures.frontEach = true
		var each: Dictionary = _shot(found, int(tier), true)
		WorldStructures.frontEach = false
		ok(run.get("down") == each.get("down"), "tier %d: one list a tick fells the same houses as a pass at every call (%d and %d down; %d passes against %d)" % [int(tier), (run.get("down", []) as Array).size(), (each.get("down", []) as Array).size(), int(run.get("passes", 0)), int(each.get("passes", 0))])
		if str(run["bad"]) != "":
			ok(false, "%s: %s" % [tag, str(run["bad"])])
			continue
		for line in run["lines"]:
			print(line)
		ok(int(off["moved"]) == 0 and int(run["moved"]) == 0, "%s: the line did not turn under the measurement" % tag)
		ok(int(off["seenGround"]) > 0, "%s: the ground itself reads lower under %d houses (0 would mean the second reading sees nothing)" % [tag, int(off["seenGround"])])
		var late: int = 0
		var fell: Dictionary = run["fellAt"]
		for i in reached:
			if not fell.has(i) or int(fell[i]) > int(reached[i]):
				late += 1
		var own: Dictionary = run["holeAt"]
		for i in own:
			if not fell.has(i) or int(fell[i]) > int(own[i]):
				late += 1
		ok(late == 0, "%s: every house the hole reaches is down by the tick its ground dropped (%d not)" % [tag, late])
		ok(int(run["left"]) == 0, "%s: no small house is left standing over more than a body height of hole (%d)" % [tag, int(run["left"])])
		ok(int(run["leftGround"]) == 0, "%s: none stands with its floor line over ground that has gone (%d, the worst %.0f)" % [tag, int(run["leftGround"]), float(run["worst"])])
		# the control: the rows above, with the switch off, must not hold
		var stood: int = 0
		var up: Dictionary = off["upThen"]
		for i in reached:
			if up[i]:
				stood += 1
		var msg: String = "%s: switch off, the same shot leaves %d reached houses standing on the dig's tick and %d over the hole at the end" % [tag, stood, int(off["left"])]
		if int(tier) >= MUST_TIER:
			ok(stood > 0 and int(off["left"]) > 0, msg + " (none would mean the rows above do not test the switch)")
		else:
			print("    note ", msg)


func _init() -> void:
	var named: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planets = [int(a.substr(9))]
			named = true
		elif a.begins_with("--touch="):
			touches = [int(a.substr(8))]
		elif a.begins_with("--tier="):
			tiers = [int(a.substr(7))]
	if not named:
		planets = planets + MORE
	DirBeamPlay.setFrontForce(1)
	DirBeamMove.setForce(1)
	DirBeamAim.setForce(1)
	DirBeamSpace.setForce(1)
	WorldPin.oldPlanet()
	SimCore.dispose(SimCore.createSim())
	ok(DirBeamSpace.on(), "the beam plays as in Orb's build (the trial's stick beam)")
	_world("today's planets")
	WorldPin.newPlanet()
	WorldCraters.setHeapRecords(true)
	_world("the new planets")
	print("beam_house_check: %s" % ("ok" if fails == 0 else "%d check(s) failed" % fails))
	end_check(1 if fails > 0 else 0)
