extends "res://sim/world/tools/check_base.gd"
# Upper floors stay weaker under the energy model (Game Design, docs/design/buildings.md, 2026-11-28; World: sim/world/brunt.gd _upperMass, data brunt.json upperMass). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/upper_floor_check.gd -- [--negative-control]
# On the arena's tall tower, with the switch forced on (the data ships it off):
#   the ruling   at the same speed a send at its top floors goes through where one at its base is held
#   off          with the switch off both are held and read the same (today)
#   held         a held hit's damage is the same on and off
#   by floor     at several heights, just under the share of the mass from there up is held, just over goes through, and keeps the root of what is left
#   others       a house is the same on and off
#   the crown    a send of less than a house's mass is held at a top floor, on a whole tower and on a damaged one; a little more goes through; the floor weakens with the tower's marks (Game Design's crown's floor)
#   plan         aimed sends into the city fly their plan, with the director's own aim (the probe computes it an old way)
# --negative-control leaves the switch off in the rows that expect it on: they must fail. --negative-crown leaves the crown's floor off: the two "held" crown rows must fail.

var fails: int = 0
var on: int = 1


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(seed: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {}, {"intro": false, "horde": false})
	S.out.fx.clear()
	return S


func _hit(S: SimState, b, k: float, E: float, sw: int) -> Dictionary:
	WorldBrunt._upper = sw
	var gy: float = WorldStructures.baseY(S, b)
	return WorldBrunt.outcomeOf(S, b, gy + k * WorldBrunt.floorH(b), sqrt(E) * SimPower.speedUnit, 2.0)


func _share(b, k: float) -> float:
	var probe: Dictionary = WorldBrunt.outcomeDmg(_S, b, WorldStructures.baseY(_S, b) + k * WorldBrunt.floorH(b), 1.0)
	return float(b.floors - int(probe.hit.min())) / float(b.floors)


var _S: SimState = null


func _flights(sw: int) -> Array:
	WorldBrunt._upper = sw
	var rng := SimRng.new(77)
	var aimed: int = 0
	var mismatch: int = 0
	var stray: int = 0
	var through_high: int = 0
	for n in range(160):
		var S := _match(1 + n % 5)
		var A = S.fighters[1]
		var D = S.fighters[0]
		A.tier = float(1 + int(rng.next() * 4.0))
		D.hp = 1.0e9
		A.hp = 1.0e9
		var b = S.buildings[int(rng.next() * float(S.buildings.size()))]
		var side: float = -1.0 if rng.next() < 0.5 else 1.0
		D.x = SimWrap.wrap(b.x - side * rng.range_(1200.0, 7000.0))
		D.y = WorldTerrain.groundY(S, D.x) + rng.range_(40.0, 1500.0)
		var force: float = rng.range_(1500.0, 2600.0)
		var tierF: float = SimForms.launchMul(S, A)
		var plan = null
		for c in WorldBrunt.candidates(S, D):
			plan = WorldBrunt.aim(S, A, D, S.buildings[c], force, tierF, false)
			if plan != null:
				break
		if plan == null:
			SimCore.dispose(S)
			continue
		aimed += 1
		var want: Array = []
		for e in plan.brunt.chain:
			want.append(int(e.b))
		DirLaunch.doLaunch(S, A, D, plan, force)
		var got: Array = []
		var g: int = 0
		while D.state == "launched" and g < 900:
			SimFighter.stepLaunched(S, D, SimConst.DT)
			for e in S.out.fx:
				if e.type == "building_hit":
					got.append(int(e.b))
			S.out.fx.clear()
			g += 1
		if got != want:
			mismatch += 1
		for h in got:
			if not want.has(h):
				stray += 1
		SimCore.dispose(S)
	return [aimed, mismatch, stray]


## The crown's floor on tall tower b (put back as it was after).
func _crown(S: SimState, b) -> void:
	var house: float = float(WorldBrunt._absorb().house)
	var n: int = b.floors
	var m: float = WorldBrunt.massOf(b)
	var mask = b.fmask
	var marks = b.marks
	var rows: Array = []
	for damaged in [false, true]:
		if damaged:   # every floor above the tenth gone
			for j in range(10, n):
				b.fmask &= ~(1 << j)
		var top: int = 9 if damaged else n - 1
		var k: float = float(top) + 0.75   # the upper half of the highest standing floor: the body covers that floor alone
		var bare: float = m / float(n)   # its share of the mass without the floor
		var under: Dictionary = _hit(S, b, k, house * 0.9, on)
		var over: Dictionary = _hit(S, b, k, house * 1.05, on)
		ok(bare < house * 0.9 and under.hit == [top] and not under.pass and over.pass, "the crown, %s tower: a send of %.2f is held at floor %d (%s; the floor's bare share %.2f), %.2f goes through" % ["a damaged" if damaged else "a whole", house * 0.9, top, under.outcome, bare, house * 1.05])
	b.fmask = mask
	var cfg: Dictionary = WorldBrunt.cfg()
	var was = cfg.repeatMarks
	cfg.repeatMarks = 2   # memory on for this row, whatever the data says (it changes this process only)
	b.marks = 1
	var mem: float = WorldBrunt._memory(b)
	var a: Dictionary = _hit(S, b, float(n - 1) + 0.75, house * mem * 0.95, on)
	var c: Dictionary = _hit(S, b, float(n - 1) + 0.75, house * mem * 1.05, on)
	ok(mem < 1.0 and not a.pass and c.pass, "the crown with a mark: the floor is %.2f of a house's mass: under it held, over it through" % mem)
	b.marks = marks
	cfg.repeatMarks = was


func _init() -> void:
	if Array(OS.get_cmdline_user_args()).has("--negative-control"):
		on = 0
	if Array(OS.get_cmdline_user_args()).has("--negative-crown"):
		WorldBrunt._noCrown = true
	WorldPin.arena()
	var S := _match(1)
	_S = S
	ok(S.powerOn, "the energy model is on")
	var tall = null
	var house = null
	for b in S.buildings:
		if tall == null and b.floors >= 12 and not WorldBrunt.isHouse(b):
			tall = b
		if house == null and WorldBrunt.isHouse(b):
			house = b
	ok(tall != null and house != null, "there is a tall tower and a house (%d floors)" % (tall.floors if tall != null else 0))
	var n: int = tall.floors
	var m: float = WorldBrunt.massOf(tall)
	var E: float = 0.34 * m
	var top: Dictionary = _hit(S, tall, float(n) - 2.5, E, on)
	var low: Dictionary = _hit(S, tall, 1.0, E, on)
	ok(top.pass and not low.pass, "at E %.1f against a mass of %.0f: the top is gone through (%s), the base holds (%s)" % [E, m, top.outcome, low.outcome])
	var top0: Dictionary = _hit(S, tall, float(n) - 2.5, E, 0)
	var low0: Dictionary = _hit(S, tall, 1.0, E, 0)
	ok(not top0.pass and not low0.pass and is_equal_approx(top0.ratio, low0.ratio), "switch off: both held, ratio %.2f and %.2f" % [top0.ratio, low0.ratio])
	var low1: Dictionary = _hit(S, tall, 1.0, E, 1)
	ok(low1.outcome == low0.outcome and is_equal_approx(low1.dmg, low0.dmg), "a held base hit does the same damage on and off (%.0f and %.0f)" % [low1.dmg, low0.dmg])
	var bad: int = 0
	var rows: Array = []
	for k in [1.0, float(n) * 0.25, float(n) * 0.5, float(n) * 0.75, float(n) - 1.5]:
		WorldBrunt._upper = on
		var sh: float = _share(tall, k)
		var under: Dictionary = _hit(S, tall, k, m * sh * 0.98, on)
		var over: Dictionary = _hit(S, tall, k, m * sh * 1.02, on)
		if under.pass or not over.pass or absf(float(over.keep) - WorldBrunt.keepAfter(m * sh * 1.02, m * sh)) > 1.0e-9:
			bad += 1
		rows.append("%.2f" % sh)
	ok(bad == 0, "the mass to beat is the share from the struck floors up (shares %s): %d heights wrong" % [", ".join(rows), bad])
	var h1: Dictionary = _hit(S, house, 0.5, 2.0, 1)
	var h0: Dictionary = _hit(S, house, 0.5, 2.0, 0)
	ok(h1.outcome == h0.outcome and is_equal_approx(h1.keep, h0.keep) and is_equal_approx(h1.dmg, h0.dmg), "a house is the same on and off (%s)" % h1.outcome)
	_crown(S, tall)
	for sw in [on, 0]:
		var f: Array = _flights(sw)
		ok(f[0] > 20 and f[1] == 0 and f[2] == 0, "switch %d: %d aimed sends, %d differ from their plan, %d hits off it" % [sw, f[0], f[1], f[2]])
	WorldBrunt._upper = -1
	ok(int(WorldBrunt.cfg().get("upperMass", 0)) == 0, "the switch ships off")
	print("UPPERFLOOR: %d check(s) failed%s" % [fails, " (negative control)" if on == 0 or WorldBrunt._noCrown else ""])
	end_check(0)
