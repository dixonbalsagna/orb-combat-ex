extends SceneTree
## The walk's climb limit (Game Design, docs/design/rulings-2026-12-22.md section 14; sim/core/walk.gd; docs/architecture/walk-climb.md):
##   godot --headless --path . --script res://sim/core/tools/walk_check.gd [-- --negative-control]
##   ... -- --lake              only the walk out of water and up its bank
##   ... -- --arrive=N          the section's third row instead: the blows that arrive, on against off, N matches an arm on the hilliest planet tried
##   ... -- --arrive=N --walkers [--pile]   ... with the players driven on foot (never dashing), pressing attacks; --pile: Pile-On
## Computer players don't attack in Pile-On, so Pile-On is measured with the driven players only.
## The section's seven rows, and: what is let through (a dash, the stick up, a body in the air, the pack's wind-up), two runs, and a walk out of a lake.
## --negative-control: the limit is left off where the first row has it on, and set far too strict where the crater row has it; each row's own reading must fail.

const SETUP: Dictionary = {"intro": false, "horde": false, "walls": false, "planet": 7, "planetGen": 3, "planetSize": "medium", "touch": 3, "v2": [true, true]}
const BH: float = 75.0
const COL0: int = 3000        # the test ramp's foot
const RAMP: int = 260         # ... and its length in columns
const FOOT: float = 3000.0    # ... its height at the foot: far over the water
const TICKS: int = 90
const CLIMB: float = 7.5      # the ruling's number, written here so the check doesn't take the data's word for it
const EPS: float = 1.0e-6
const TIERS: Array = [1.0, 2.0, 3.0, 4.0]
const STANCES: Array = [0.0, 1.0, 2.0, 3.0]
const BOWL_E: float = 40.0   # an energy that digs the largest bowl an ordinary blow leaves; the meteor's flag multiplies it
const CRATERS: Array = [{"name": "the largest ordinary crater", "meteor": false, "dashS": 1.0}, {"name": "the meteor's crater", "meteor": true, "dashS": 2.0}]

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("ok    " if c else "FAIL  ", what)
	if not c:
		bad += 1


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	ok(SimWalk.errors().is_empty() and SimWalk.maxClimb == CLIMB and SimWalk.freeSlope == 1.0, "data/fight/walk.json loads clean and holds the ruling's 7.5 a tick and freeSlope 1; here the limit is %s" % ("on" if SimWalk.enabled() else "off"))
	if args.has("arrive"):
		_arrive(int(args.arrive), args.has("pile"), args.has("walkers") or args.has("pile"))
	elif args.has("negative-control"):
		_control()
	elif args.has("lake"):
		_lake()
	else:
		_climb()
		_same()
		_letThrough()
		_twice()
		_craters()
		_stacked()
		_lake()
	print("WALK CHECK: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


# ------------------------------------------------------------------ the match and the ground

func _mk(walk: bool, more: Dictionary = {}) -> SimState:
	var S: SimState = SimCore.createSim()
	var su: Dictionary = SETUP.duplicate(true)
	su["walk"] = walk
	su.merge(more, true)
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	S.dirS.cool = 0.0
	return S


## A ramp of `slope` (rise over run) from column COL0 toward +x, level before it: written into the deform layer, as a crater would dig it.
func _ramp(S: SimState, slope: float) -> void:
	for k in range(-40, RAMP):
		var i: int = posmod(COL0 + k, SimConst.NC)
		var h: float = FOOT + slope * SimConst.COL * float(maxi(0, k))
		S.deform[i] += h - WorldTerrain.groundY(S, float(i) * SimConst.COL)


## One walker's run on match S: put at the ramp's foot at rest, then TICKS ticks with the stick as `how` says (k, mx, my, dash, tier, stance), the other fighter
## far away. Returns the largest rise in a tick and the sideways speed of the last 20 ticks (units a tick), and adds each tick's state hash to `states`.
func _runOn(S: SimState, how: Dictionary, states: Array) -> Dictionary:
	var k: int = int(how.get("k", 0))
	var f = S.fighters[k]
	var o = S.fighters[1 - k]
	f.x = SimWrap.wrap(float(COL0 + 2) * SimConst.COL)
	f.y = WorldTerrain.groundY(S, f.x)
	f.vx = 0.0
	f.vy = 0.0
	o.x = SimWrap.wrap(f.x + 30000.0)
	o.y = WorldTerrain.groundY(S, o.x) + 2000.0
	var i := SimIntent.new()
	i.mx = float(how.get("mx", 1.0))
	i.my = float(how.get("my", 0.0))
	i.dash = bool(how.get("dash", false))
	i.stance = float(how.get("stance", 0.0))
	var words: Array = [null, null]
	words[k] = i
	var rise: float = 0.0
	var speed: float = 0.0
	for t in range(TICKS):
		f.tier = float(how.get("tier", 1.0))
		var x0: float = f.x
		var y0: float = f.y
		SimCore.step(S, words)
		S.out.fx.clear()
		S.out.feed.clear()
		rise = maxf(rise, f.y - y0)
		if t >= TICKS - 20:
			speed += SimWrap.sdx(x0, f.x) / 20.0
		states.append(SimHash.stateHash(S).gameplay)
	return {"rise": rise, "speed": speed}


## A run of its own on a ramp of `slope`. The slots' stance follows the intent's here (v2 off), so a stance can be asked for.
func _walk(walk: bool, slope: float, how: Dictionary = {}) -> Dictionary:
	var S := _mk(walk, {"v2": [false, false]})
	_ramp(S, slope)
	var states: Array = []
	var got: Dictionary = _runOn(S, how, states)
	got["states"] = states
	SimCore.dispose(S)
	return got


# ------------------------------------------------------------------ rows

## Section 14, row 1: the climb in a tick on foot, slopes of 1 to 4, at most 7.5, or the walker's own stride if that is longer. Both seats, and the fastest.
func _climb() -> void:
	var walkers: Array = [["seat 1", {}], ["seat 2", {"k": 1}], ["tier 4, stance 3", {"tier": 4.0, "stance": 3.0}]]
	var strides: Array = []
	for w in walkers:
		strides.append(_walk(false, 0.0, w[1]).speed)
	for slope in [1.0, 2.0, 3.0, 4.0]:
		var words: Array = []
		var good: bool = true
		for n in range(walkers.size()):
			var off: Dictionary = _walk(false, slope, walkers[n][1])
			var on: Dictionary = _walk(true, slope, walkers[n][1])
			var most: float = maxf(CLIMB, strides[n]) + 2.0 * SimWalk.SLACK
			good = good and on.rise <= most
			words.append("%s: stride %.2f, climbs %.2f (off %.2f), %.2f sideways (off %.2f)" % [walkers[n][0], strides[n], on.rise, off.rise, on.speed, off.speed])
		ok(good, "slope %.0f: on foot climbs at most 7.5 a tick, or the stride if longer. %s" % [slope, "; ".join(PackedStringArray(words))])


## Section 14, row 2: at slopes up to 1 the walk is the same on and off, tick for tick, at every tier and stance (one after another on one match).
func _same() -> void:
	for slope in [0.0, 0.5, 1.0]:
		var states: Array = [[], []]
		var fastest: float = 0.0
		for arm in range(2):
			var S := _mk(arm == 1, {"v2": [false, false]})
			_ramp(S, slope)
			for tier in TIERS:
				for stance in STANCES:
					var got: Dictionary = _runOn(S, {"tier": tier, "stance": stance}, states[arm])
					fastest = maxf(fastest, got.speed)
			SimCore.dispose(S)
		ok(states[0] == states[1] and fastest > 12.0, "slope %.1f: every tier and stance the same on and off, every tick (%d ticks; the fastest %.2f a tick sideways)" % [slope, states[0].size(), fastest])


## Let through, on a slope of 3: a dash, the stick up, a body in the air, and the pack's step in to a blow. The pack circling on foot is not.
func _letThrough() -> void:
	for how in [{"dash": true}, {"my": 1.0}]:
		var off: Dictionary = _walk(false, 3.0, how)
		var on: Dictionary = _walk(true, 3.0, how)
		ok(off.states == on.states, "slope 3, %s: the same on and off" % ("a dash" if how.has("dash") else "the stick up"))
	var S := _mk(true)
	_ramp(S, 3.0)
	var f = S.fighters[0]
	f.x = SimWrap.wrap(float(COL0 + 40) * SimConst.COL)
	var g: float = WorldTerrain.groundY(S, f.x)
	f.y = g
	f.vx = 430.0
	var i := SimIntent.new()
	i.mx = 1.0
	ok(SimWalk.sideways(S, f, i, SimConst.DT) < f.vx, "on foot on a slope of 3 the step is cut")
	f.y = g + SimWalk.onFootWithin + 1.0
	ok(SimWalk.sideways(S, f, i, SimConst.DT) == f.vx, "half a body and more over the ground is flying: no cut")
	f.y = g
	f.vx = -430.0
	ok(SimWalk.sideways(S, f, i, SimConst.DT) == f.vx, "down the same slope: no cut")
	f.vx = 430.0
	f.hd = SimState.HordeBody.new()
	f.hd.kind = 1
	f.hd.phase = 2
	i.dash = true
	ok(SimWalk.sideways(S, f, i, SimConst.DT) < f.vx, "a pack body circling on foot is cut, its dash flag held")
	f.hd.phase = 3
	ok(SimWalk.sideways(S, f, i, SimConst.DT) == f.vx, "... and its step in to a blow is not")
	f.hd = null
	SimCore.dispose(S)


func _twice() -> void:
	ok(_walk(true, 2.5).states == _walk(true, 2.5).states, "two runs up a slope of 2.5 give the same states")


## Standing still for a while.
func _standStill(S: SimState, ticks: int) -> void:
	var still := SimIntent.new()
	for t in range(ticks):
		SimCore.step(S, [still, still])
		S.out.fx.clear()
		S.out.feed.clear()


## A match with a hole on level ground at column COL0: `digs` blows on the one spot (the energy, or a landing at `speed` where that is above 0), the ground
## settled after each. Returns the match, the bottom's x, the rim (where the ground stops rising on the way out), the depth and the steepest of the wall.
func _hole(walk: bool, energy: float, meteor: bool, digs: int, speed: float = 0.0) -> Dictionary:
	var S := _mk(walk)
	for k in range(-1100, 1100):   # level ground to dig in
		var c: int = posmod(COL0 + k, SimConst.NC)
		S.deform[c] += FOOT - WorldTerrain.groundY(S, float(c) * SimConst.COL)
	var f = S.fighters[0]
	var o = S.fighters[1]
	var x: float = SimWrap.wrap(float(COL0) * SimConst.COL)
	o.x = SimWrap.wrap(x + 30000.0)
	o.y = FOOT + 4000.0
	var e: float = energy
	if speed > 0.0:
		e = WorldCrater.impactEnergy(speed, 1.0, S)
	for n in range(digs):
		WorldCrater.dig(S, x, e, f, "impact", 0.0, 1.0, false, NAN, PackedFloat64Array(), meteor)
		_standStill(S, 120)
	var deep: float = FOOT - WorldTerrain.groundY(S, x)
	var rim: float = 0.0
	var top: float = FOOT - deep
	var steep: float = 0.0
	for k in range(0, 1000):
		var h: float = WorldTerrain.groundY(S, SimWrap.wrap(x + SimConst.COL * float(k)))
		if h > top + 0.5:   # (half a unit: the ground's 32-bit noise on level land is far under it)
			top = h
			rim = SimConst.COL * float(k)
		steep = maxf(steep, (WorldTerrain.groundY(S, SimWrap.wrap(x + SimConst.COL * float(k + 1))) - h) / SimConst.COL)
	return {"S": S, "x": x, "rim": rim, "deep": deep, "steep": steep}


## Out from the bottom: fighter 1 stands half a second, is put at x at rest, and holds the stick toward the rim (how: tier, dash, my) until the rim, or with
## how.lift until off the ground. Returns the ticks it took (-1: not in a minute) and, with the dash, each tick's state hash.
func _out(S: SimState, x: float, rim: float, how: Dictionary) -> Dictionary:
	_standStill(S, 30)
	var f = S.fighters[0]
	f.x = x
	f.y = WorldTerrain.groundY(S, x)
	f.vx = 0.0
	f.vy = 0.0
	f.z = 0.0
	f.state = "free"
	var i := SimIntent.new()
	i.mx = 1.0
	i.my = float(how.get("my", 0.0))
	i.dash = bool(how.get("dash", false))
	var states: Array = []
	var t: int = 0
	var done: bool = false
	while t < 3600 and not done:
		f.tier = float(how.get("tier", 1.0))
		SimCore.step(S, [i, null])
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
		if i.dash:
			states.append(SimHash.stateHash(S).gameplay)
		if how.has("lift"):
			done = f.y - WorldTerrain.groundY(S, f.x) > 1.0
		else:
			done = SimWrap.sdx(x, f.x) >= rim
	return {"ticks": t if done else -1, "states": states}


## Section 14, rows 4, 6 and 7, in the largest ordinary crater and the meteor's: on foot at most 0.25 s longer with the rule on, tiers 1 and 4; with the dash
## held the same on and off, at the rim within 1 s (the meteor's 2 s); with the stick up off the ground on the same tick. The dashes run first, on matches
## that are still the same.
func _craters() -> void:
	for kind in CRATERS:
		var got: Array = [{}, {}]
		var hole: Dictionary = {}
		for arm in range(2):
			hole = _hole(arm == 1, BOWL_E, kind.meteor, 1)
			var S: SimState = hole.S
			got[arm]["dash1"] = _out(S, hole.x, hole.rim, {"tier": 1.0, "dash": true})
			got[arm]["dash4"] = _out(S, hole.x, hole.rim, {"tier": 4.0, "dash": true})
			got[arm]["up"] = _out(S, hole.x, hole.rim, {"my": 1.0, "lift": true})
			got[arm]["walk1"] = _out(S, hole.x, hole.rim, {"tier": 1.0})
			got[arm]["walk4"] = _out(S, hole.x, hole.rim, {"tier": 4.0})
			SimCore.dispose(S)
		print("REPORT %s: %.1f bh deep, rim %.1f bh out, steepest %.2f" % [kind.name, hole.deep / BH, hole.rim / BH, hole.steep])
		for tier in ["1", "4"]:
			var off: int = got[0]["walk" + tier].ticks
			var on: int = got[1]["walk" + tier].ticks
			ok(hole.rim > 0.0 and off > 0 and on > 0 and on - off <= 15, "%s, tier %s on foot: %.2f s to the rim off, %.2f s on (at most 0.25 s longer)" % [kind.name, tier, off / 60.0, on / 60.0])
			var a: Dictionary = got[0]["dash" + tier]
			var b: Dictionary = got[1]["dash" + tier]
			var within: float = kind.dashS
			ok(a.states == b.states and b.ticks > 0 and b.ticks <= int(within * 60.0), "%s, tier %s with the dash held: the same on and off, at the rim in %.2f s (within %.0f s)" % [kind.name, tier, b.ticks / 60.0, within])
		var u0: int = got[0]["up"].ticks
		var u1: int = got[1]["up"].ticks
		ok(u0 > 0 and u1 == u0, "%s, stick up from the bottom: off the ground on tick %d off, %d on" % [kind.name, u0, u1])


## Section 14, row 5: out of the hole that three heavy blows on one spot leave, at most 1 s longer. A heavy blow's hole is the spike's (its speed in the
## data), with craters only ever cutting off and then on: the two ways holes stack. The craters' setting is put back.
func _stacked() -> void:
	var speed: float = float(DirBrawl.popCfg().get("spike", {}).get("speed", 1800.0))
	var was: bool = WorldCraters.globeCutOnly()
	var globe: Dictionary = WorldCraters.parsed()["globe"]
	for cut in [false, true]:
		globe["cutOnly"] = cut
		WorldCraters.setCutOnly(cut)
		var got: Array = [{}, {}]
		var hole: Dictionary = {}
		for arm in range(2):
			hole = _hole(arm == 1, 0.0, false, 3, speed)
			var S: SimState = hole.S
			got[arm]["walk1"] = _out(S, hole.x, hole.rim, {"tier": 1.0})
			got[arm]["walk4"] = _out(S, hole.x, hole.rim, {"tier": 4.0})
			SimCore.dispose(S)
		print("REPORT three heavy blows, craters only cutting %s: %.1f bh deep, rim %.1f bh out, steepest %.2f" % [str(cut), hole.deep / BH, hole.rim / BH, hole.steep])
		for tier in ["1", "4"]:
			var off: int = got[0]["walk" + tier].ticks
			var on: int = got[1]["walk" + tier].ticks
			ok(hole.rim > 0.0 and off > 0 and on > 0 and on - off <= 60, "three heavy blows on one spot (only cutting %s), tier %s on foot: %.2f s to the rim off, %.2f s on (at most 1 s longer)" % [str(cut), tier, off / 60.0, on / 60.0])
	globe["cutOnly"] = was
	WorldCraters.setCutOnly(was)


## Out of water and up a steep bank on foot, with the water's floor on: the deepest lake of the generation-2 ring of planet 7, touch 2 (World's test ring,
## sim/world/tools/floor_walk_probe.gd), its far end dug into a bank of slope 2 up to well over the water. The walker goes right and down from 24 columns
## before the lake. The limit slows the bank and never stops them. The water's switches are put back.
func _lake() -> void:
	var floorWas: bool = WorldFill.floorOn()
	var surfaceWas: bool = WorldFill.surfaceOn()
	var water: Dictionary = DirInterrupt.data()["water"]
	var enabledWas = water["enabled"]
	var ticks := [3600, 3600]
	var rise := [0.0, 0.0]   # the most the walker climbed in a tick on dry ground
	var deep: float = 0.0    # the deepest water crossed
	for arm in range(2):
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"planet": 7, "touch": 2, "arena": {"cols": 2400}, "planetGen": 2, "intro": false, "horde": false, "walk": arm == 1})
		WorldFill.setSurface(true)
		WorldFill.setFloor(true)
		water["enabled"] = true
		var lake: Array = []
		var most: float = 1.0
		for lk in S.planetRing.get("lakes", []):
			var d: float = 0.0
			for k in range(int(lk[3])):
				d = maxf(d, S.water[(int(lk[0]) + k) % SimConst.NC])
			if d > most:
				most = d
				lake = [int(lk[0]), int(lk[3]), float(lk[2])]
		if lake.is_empty():
			SimCore.dispose(S)
			break
		var b: int = lake[0] + lake[1] - 5   # the bank's foot, just inside the far end
		var h: float = WorldTerrain.groundY(S, float(b % SimConst.NC) * SimConst.COL)
		var top: float = lake[2] + 150.0
		for j in range(b, b + 60):
			var i: int = j % SimConst.NC
			var want: float = minf(top, h + 2.0 * SimConst.COL * float(j - b))
			S.deform[i] += want - WorldTerrain.groundY(S, float(i) * SimConst.COL)
		var f = S.fighters[0]
		f.x = SimWrap.wrap((float(lake[0] - 24) + 0.5) * SimConst.COL)
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
		f.state = "free"
		f.vx = 0.0
		f.vy = 0.0
		f.z = 0.0
		f.input.mx = 1.0
		f.input.my = -1.0
		var goal: float = SimWrap.wrap(float(b + 40) * SimConst.COL)
		var t: int = 0
		while t < 3600 and SimWrap.sdx(f.x, goal) > 0.0:
			var y0: float = f.y
			var dry: bool = WorldWater.floorDepth(S, f.x) <= 0.0
			SimFighter.stepFighter(S, f, SimConst.DT)
			S.tick += 1
			S.out.fx.clear()
			S.out.feed.clear()
			t += 1
			var d: float = WorldWater.floorDepth(S, f.x)
			deep = maxf(deep, d)
			if dry and d <= 0.0:
				rise[arm] = maxf(rise[arm], f.y - y0)
		ticks[arm] = t
		SimCore.dispose(S)
	WorldFill.setSurface(surfaceWas)
	WorldFill.setFloor(floorWas)
	water["enabled"] = enabledWas
	ok(deep > 1.0 and ticks[0] < 3600 and ticks[1] < 3600 and ticks[1] > ticks[0] and rise[1] <= CLIMB + EPS,
		"out of water (%.1f deep) and up a bank of slope 2 on foot: there in %d ticks off and %d on; the most climbed in a tick on the dry bank %.2f off, %.2f on" % [deep, ticks[0], ticks[1], rise[0], rise[1]])


## Section 14, row 3: blows that arrive, on against off, on the hilliest planet of the first twelve. Each arm plays the same seeds. The players are the
## computer's, or with `walkers` driven on foot. Each match also says whether the limit changed anything at all (the two arms' states, every half second).
func _arrive(n: int, pile: bool, walkers: bool) -> void:
	var best: int = 1
	var rough: float = -1.0
	for p in range(1, 13):
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"intro": false, "planet": p, "planetGen": 3, "planetSize": "medium", "horde": false})
		var sum: float = 0.0
		var land: int = 0
		for c in range(SimConst.NC):
			var x: float = float(c) * SimConst.COL
			if not WorldTerrain.seaAt(S, x):
				sum += absf(WorldTerrain.groundY(S, x + SimConst.COL) - WorldTerrain.groundY(S, x)) / SimConst.COL
				land += 1
		var r: float = sum / maxf(1.0, float(land))
		if r > rough:
			rough = r
			best = p
		SimCore.dispose(S)
	print("REPORT the hilliest of planets 1 to 12: %d (mean slope on land %.3f)" % [best, rough])
	var got := [0, 0]
	var states: Array = []   # per seed: the off arm's state every 30 ticks
	var parted: int = 0
	var cuts: int = 0        # driven players only: the ticks their step was cut
	for arm in range(2):
		for m in range(n):
			var S: SimState = SimCore.createSim()
			var ai: Dictionary = {"p1": not walkers, "p2": not walkers}
			SimCore.newMatch(S, 1000 + m, ai, {"intro": false, "planet": best, "planetGen": 3, "planetSize": "medium", "horde": pile, "walk": arm == 1})
			var hits: int = 0
			var seen: Array = []
			for t in range(5400):
				var words: Array = [null, null]
				if walkers:
					for k in range(1 if pile else 2):   # (Pile-On: seat 1's player; seat 2 is left empty)
						words[k] = _foot(S, k, t, pile)
						if arm == 1 and words[k] != null and S.fighters[k].state == "free" and SimWalk.sideways(S, S.fighters[k], words[k], SimConst.DT) != S.fighters[k].vx:
							cuts += 1
				SimCore.step(S, words)
				for e in S.out.fx:
					if String(e.type) == "damage":
						hits += 1
				S.out.fx.clear()
				S.out.feed.clear()
				if t % 30 == 0:
					seen.append(SimHash.stateHash(S).gameplay)
				if S.game.ko != null:
					break
			got[arm] += hits
			if arm == 0:
				states.append(seen)
				print("REPORT off match %d: %d blows" % [m, hits])
			else:
				var at: int = -1
				for j in range(mini(seen.size(), states[m].size())):
					if seen[j] != states[m][j]:
						at = j * 30
						break
				if at >= 0 or seen.size() != states[m].size():
					parted += 1
				print("REPORT on  match %d: %d blows; %s" % [m, hits, "the same states as off throughout" if at < 0 and seen.size() == states[m].size() else "differs from off from about tick %d" % at])
			SimCore.dispose(S)
	var what: String = "%s matches, %s players" % ["Pile-On" if pile else "one-on-one", "driven-on-foot" if walkers else "computer"]
	print("REPORT the limit changed %d of %d matches%s" % [parted, n, "; the driven players' step was cut on %d ticks" % cuts if walkers else ""])
	if got[0] == 0:
		ok(false, "no blows at all with the limit off over %d %s: the row is not measured" % [n, what])
		return
	var ratio: float = float(got[1]) / float(got[0])
	ok(absf(ratio - 1.0) <= 0.02, "blows that arrive over %d %s an arm: off %d, on %d (%.3f of off; the row asks within 0.02)" % [n, what, got[0], got[1], ratio])


## A player driven on foot: toward the other fighter (Pile-On: the nearest of the pack still in), never dashing or rising, a light every 17 ticks, a heavy every 61.
func _foot(S: SimState, k: int, t: int, pile: bool) -> SimIntent:
	var f = S.fighters[k]
	var near: float = 1.0e12
	var dir: float = 0.0
	for j in range(S.fighters.size()):
		var o = S.fighters[j]
		if j == k or o.out or (pile and j < 2):
			continue
		var d: float = SimWrap.sdx(f.x, o.x)
		if absf(d) < near:
			near = absf(d)
			dir = 1.0 if d > 0.0 else -1.0
	var i := SimIntent.new()
	i.mx = dir if near > 60.0 else 0.0
	i.light = t % 17 == 0
	i.heavy = t % 61 == 0
	return i


func _control() -> void:
	for slope in [2.0, 3.0, 4.0]:
		var left: Dictionary = _walk(false, slope)
		ok(left.rise > CLIMB + EPS, "control, slope %.0f: with the limit left off the walk climbs %.2f in a tick, so row 1 catches it" % [slope, left.rise])
	var a: Dictionary = _hole(false, BOWL_E, false, 1)
	var off: int = _out(a.S, a.x, a.rim, {"tier": 1.0}).ticks
	SimCore.dispose(a.S)
	var climbWas: float = SimWalk.maxClimb
	var freeWas: float = SimWalk.freeSlope
	SimWalk.maxClimb = 0.5
	SimWalk.freeSlope = 0.0
	var b: Dictionary = _hole(true, BOWL_E, false, 1)
	var on: int = _out(b.S, b.x, b.rim, {"tier": 1.0}).ticks
	SimCore.dispose(b.S)
	SimWalk.maxClimb = climbWas
	SimWalk.freeSlope = freeWas
	ok(off > 0 and on - off > 15, "control, a limit of half a unit a tick: the ordinary crater takes %d ticks on foot against %d, so row 4 catches it" % [on, off])
