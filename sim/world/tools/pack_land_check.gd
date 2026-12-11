extends "res://sim/world/tools/check_base.gd"
# A felled pack body's landing by the sender's tier (docs/design/rulings-2026-12-11.md section 1c; WorldBrunt.packScope, data/biomes/packland.json). Ends on "PACKLAND: N check(s) failed".
#   godot --headless --path . --script res://sim/world/tools/pack_land_check.gd [-- --negative-control]
# The negative control leaves the rule off where the rows turn it on: the low tier rows must fail.

const PLAY: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "planet": 7, "touch": 3, "planetGen": 3, "intro": false}
const BH: float = 75.0

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _on(v: bool) -> void:
	WorldBrunt.setPackLand(v and not control)


## Spots over streets with houses close by, along the fight's plane.
func _spots(S: SimState) -> Array:
	var out: Array = []
	var last: float = -1.0e9
	for h in S.buildings:
		if h.floors >= WorldBrunt.FLOORS_MIN or not h.alive or absf(h.z) > 520.0 or absf(h.x - last) < 1500.0:
			continue
		last = h.x
		out.append(SimWrap.wrap(h.x + h.w * 0.5 + 90.0))
		if out.size() >= 6:
			break
	return out


## One fall: a body (slot `slot`: 2 is a pack body, 1 the second seat) sent straight down at x by slot 0 at the given tier and power. Returns what it did to the buildings and the crater's radius.
func _fall(x: float, tier: float, power: float, slot: int) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": slot != 1}, PLAY)
	var A = S.fighters[0]
	var M = S.fighters[slot]
	A.tier = tier
	A.power = power
	M.out = false
	if slot >= 2:
		M.hd.phase = 6
	M.x = x
	M.z = 0.0
	M.y = WorldTerrain.groundY(S, x) + 600.0
	A.x = SimWrap.wrap(x - 150.0)
	A.y = M.y
	A.face = 1.0
	var hp: Dictionary = {}
	for b in S.buildings:
		if b.alive and absf(SimWrap.sdx(x, b.x)) < 4000.0:
			hp[b.idx] = b.hp
	var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
	DirLaunch.doLaunch(S, A, M, {"name": "DRIVE DOWN", "ux": 0.12, "uy": -1.0}, force, false)
	var craters: Array = []
	for t in range(240):
		S.out.fx.clear()
		SimCore.step(S, [null, null, null, null, null])
		for e in S.out.fx:
			if String(e.type) == "crater" and String(e.cause) == "impact" and absf(SimWrap.sdx(x, e.x)) < 1500.0:
				craters.append([float(e.x), float(e.r)])
		if M.state != "launched" and t > 5:
			break
	var hurt: Array = []
	var outside: int = 0
	for bi in hp:
		var b = S.buildings[bi]
		if b.hp < hp[bi] - 0.001 or not b.alive:
			hurt.append(bi)
			var near: bool = false
			for c in craters:
				if SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(c[0], b.x)) - SimBox.halfX(b)), maxf(0.0, absf(b.z) - SimBox.halfZ(b))) <= c[1] + 1.0:
					near = true
			if not near:
				outside += 1
	hurt.sort()
	var out: Dictionary = {"hurt": hurt, "craters": craters, "outside": outside, "state": M.state, "tier": WorldBrunt.sendTier(S, A), "phase": M.hd.phase if slot >= 2 else -1}
	SimCore.dispose(S)
	return out


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")

	print("switch and tier")
	ok(not WorldBrunt.packLandOn(), "off in the data")
	var offHash: String = WorldBrunt.dataHash()
	WorldBrunt.setPackLand(true)
	ok(WorldBrunt.dataHash() != offHash and WorldBrunt.dataHash().begins_with(offHash), "on: the data's hash carries packland.json (off: as before)")
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, PLAY)
	var got: Array = []
	for tp in [[1, 0], [1, 100], [2, 0], [2, 100], [3, 0], [3, 100], [4, 0], [4, 100]]:
		S.fighters[0].tier = float(tp[0])
		S.fighters[0].power = float(tp[1])
		got.append(WorldBrunt.sendTier(S, S.fighters[0]))
	ok(got == [1, 2, 2, 2, 3, 3, 3, 4], "the sender's tier at tiers 1 to 4, power empty and full: %s" % str(got))
	var spots: Array = _spots(S)
	SimCore.dispose(S)
	WorldBrunt.setPackLand(false)

	print("landings (%d spots beside houses)" % spots.size())
	var offN: Array = [0, 0, 0]
	var lowN: int = 0
	var lowCraters: bool = true
	var midN: int = 0
	var midOutside: int = 0
	var midOffOutside: int = 0
	var topSame: bool = true
	var fighterSame: bool = true
	var allLanded: bool = true
	for x in spots:
		_on(false)
		var off1: Dictionary = _fall(x, 1.0, 0.0, 2)
		var off3: Dictionary = _fall(x, 3.0, 0.0, 2)
		var off4: Dictionary = _fall(x, 4.0, 100.0, 2)
		var offF: Dictionary = _fall(x, 1.0, 0.0, 1)
		_on(true)
		var on1: Dictionary = _fall(x, 1.0, 0.0, 2)
		var on3: Dictionary = _fall(x, 3.0, 0.0, 2)
		var on4: Dictionary = _fall(x, 4.0, 100.0, 2)
		var onF: Dictionary = _fall(x, 1.0, 0.0, 1)
		offN[0] += off1.hurt.size()
		offN[1] += off3.hurt.size()
		offN[2] += off4.hurt.size()
		lowN += on1.hurt.size()
		lowCraters = lowCraters and str(on1.craters) == str(off1.craters) and not on1.craters.is_empty()
		midN += on3.hurt.size()
		midOutside += on3.outside
		midOffOutside += off3.outside
		topSame = topSame and str(on4.hurt) == str(off4.hurt)
		fighterSame = fighterSame and str(onF.hurt) == str(offF.hurt)
		allLanded = allLanded and on1.state != "launched" and on1.phase != -1
	ok(allLanded and offN[0] > 0 and offN[1] > 0, "rule off, the same falls damage buildings: tier 1 %d, tier 3 %d, tier 4 %d" % [offN[0], offN[1], offN[2]])
	ok(lowN == 0, "tier 1: no building damaged by a pack landing: %d" % lowN)
	ok(lowCraters, "tier 1: the crater is as it was")
	ok(midOutside == 0 and midN < offN[1], "tier 3: none outside the bowl's reach: %d (%d damaged, %d with the rule off, %d of those outside it)" % [midOutside, midN, offN[1], midOffOutside])
	ok(topSame, "tier 4: the area damage is as it was")
	ok(fighterSame, "a fighter's own landing is as it was")

	print("PACKLAND: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
