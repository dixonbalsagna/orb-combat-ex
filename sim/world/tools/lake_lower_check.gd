extends "res://sim/world/tools/check_base.gd"
## The bank rule lowers a lake's bed with its level (World, 28 December; EP). On the new planets at big, at the three touch-downs, each planet:
##   1. at most a quarter of the lakes there are without the rule are lost with it (each printed with why);
##   2. control: without the rule none is lost (and the two builds see the same lakes);
##   3. the rule moves no pad, lot or start place: each that is in both builds at the same spot is at the same height, within MOVED units. Spot, not number: a building that water or a cliff drops shifts every
##      later lot's number. Lots and pads in only one build are counted and printed, not failed (other water, other buildings).
##   4. a lot MAY change height (a lowered shore takes its ground with it): each that does stands on that ground (what it cuts or fills at its middle no more than a body height over the same
##      lot's without the rule) and not under water. A town's pad or a start that changes is a fault (row 3).
##      EP, 28 December, written before the baked run: a house on a platform up to 1.5 bh into a shore bank is no fault; FEW such lots over the body height pass on a planet. Under water never does.
## The shore itself (no lake over its bank) is lake_bank_count's row; holes at shores are rim_check's.
##   godot --headless --path . --script res://sim/world/tools/lake_lower_check.gd -- --planets=7 [--size=big]

const Lake = preload("res://sim/world/tools/lake_edge_check.gd")
const MOVED: float = 1.0
const FEW: int = 2            # lots on a planet whose platform may cut or fill over a body height more than without the rule
const DEEPEST: float = 112.5  # units (1.5 bh): and no platform of them deeper than this

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		bad += 1


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--" + name_ + "="):
			return str(a).substr(name_.length() + 3)
	return d


## One match: its lakes (seed point -> outcome), where they lie and how far they reach, and the heights of what stands (pads and lots by their spot, the ground under each start).
func _match(planet: int, touch: int, size: String, bank: int) -> Dictionary:
	WorldWaterRec.bankOverride = bank
	WorldWaterRec.goneLog.clear()
	WorldFill.setFlood(true)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, Lake.SEED, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": size})
	var lakes: Dictionary = {}
	var stands: Dictionary = {}
	var spots: Dictionary = {}   # key -> the spot, units
	var wide: Array = []         # the lowered lakes: [seed, reach]
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	for rec in S.fieldRecs:
		var k: String = str(rec.get("k", ""))
		if k == "lake":
			lakes["%.4f %.4f %.4f" % [rec.c[0], rec.c[1], rec.c[2]]] = str(rec.get("bank", ""))
			if str(rec.get("bank", "")) == "lowered":
				wide.append([rec.c, float(rec.r)])
		elif k == "pad" or k == "lot":
			var at: String = "%s %.0f %.0f %.0f" % [k, rec.c[0] * R, rec.c[1] * R, rec.c[2] * R]
			stands[at] = float(rec.h)
			spots[at] = rec.c
	for i in range(S.fighters.size()):
		var x: float = S.fighters[i].x
		stands["start %d at %.0f" % [i, x]] = WorldTerrain.groundY(S, x)
	var why: Array = WorldWaterRec.goneLog.duplicate(true)
	var fits: Dictionary = {}    # lot spot -> [cut or fill at its middle, water over it]
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	var recs: Array = S.fieldRecs
	var bare: Array = recs.duplicate()   # every record but the lots'
	for i in range(bare.size() - 1, -1, -1):
		if str(bare[i].get("k", "")) == "lot":
			bare.remove_at(i)
	for rec in recs:
		if str(rec.get("k", "")) != "lot":
			continue
		var c: Array = rec.c
		var natural: float = WorldField.heightBake(P, c[0], c[1], c[2])
		var g: float = WorldField.applyRecords(S, c[0], c[1], c[2], natural, P)
		var water: float = WorldField.recordWater(S, c[0], c[1], c[2], g, P)
		S.fieldRecs = bare
		var under: float = WorldField.applyRecords(S, c[0], c[1], c[2], natural, P)
		S.fieldRecs = recs
		fits["lot %.0f %.0f %.0f" % [c[0] * R, c[1] * R, c[2] * R]] = [absf(float(rec.h) - under), water]
	var steep: Array = [WorldWaterRec.steepStand, WorldWaterRec.steepGone]
	SimCore.dispose(S)
	WorldWaterRec.bankOverride = -1
	return {"lakes": lakes, "stands": stands, "why": why, "steep": steep, "spots": spots, "wide": wide, "R": R, "fits": fits}


func _init() -> void:
	WorldDeep.setOn(true)
	WorldRanges.setOn(true)
	WorldCraters.setCutOnly(true)
	WorldCraters.setFlattenHeld(true)
	var size: String = _arg("size", "big")
	for p in _arg("planets", "7").split(",", false):
		var all: Dictionary = {}
		var lost: Dictionary = {}
		var lowered: Dictionary = {}
		var moved: int = 0
		var stood: int = 0
		var worst: float = 0.0
		var controlLost: int = 0
		var onlyOne: int = 0
		var lotsMoved: int = 0
		var lotsBad: int = 0
		var lotsDeep: Dictionary = {}   # spot -> over the body height, but a platform a player would not call a fault
		var lotsFar: int = 0
		var others: Dictionary = {"pad": 0, "start": 0}
		var same: bool = true
		var reasons: Dictionary = {}
		var steepStand: float = 0.0
		var steepGone: float = 0.0
		for touch in Lake.TOUCHES:
			var off: Dictionary = _match(int(p), int(touch), size, 0)
			var on: Dictionary = _match(int(p), int(touch), size, -1)
			steepStand = maxf(steepStand, float(on.steep[0]))
			steepGone = maxf(steepGone, float(on.steep[1]))
			for c in off.lakes:
				same = same and on.lakes.has(c)
				controlLost += 1 if off.lakes[c] == "none" else 0
			for c in on.lakes:
				if on.lakes[c] == "":
					continue
				all[c] = true
				if on.lakes[c] == "none":
					lost[c] = true
				elif on.lakes[c] == "lowered":
					lowered[c] = true
			for d in on.why:
				var r: String = str(d.why).split(" along ")[0]
				reasons[r] = int(reasons.get(r, 0)) + 1
				print("LOST planet %s %s touch %d lake %d: %s; level before %.1f bh, after %.1f (down %.2f), %d nodes" % [size, p, touch, d.id, d.why, float(d.L0) / 75.0, float(d.level) / 75.0, (float(d.L0) - float(d.level)) / 75.0, d.nodes])
			for k in on.stands:
				onlyOne += 0 if off.stands.has(k) else 1
			for k in off.stands:
				if not on.stands.has(k):
					onlyOne += 1
					continue
				stood += 1
				var dy: float = float(on.stands[k]) - float(off.stands[k])
				if absf(dy) > MOVED:
					var kind: String = k.get_slice(" ", 0)
					if kind == "lot":
						lotsMoved += 1
						var now: Array = on.fits[k]
						var was: Array = off.fits[k]
						var over: bool = float(now[0]) > float(was[0]) + 75.0
						var fault: bool = float(now[1]) > 1.0 or (over and float(now[0]) > DEEPEST)
						if over and not fault:
							lotsDeep[k] = float(now[0])
							print("DEEP planet %s %s touch %d: %s cuts or fills %.0f units (%.0f without the rule)" % [size, p, touch, k, now[0], was[0]])
						lotsBad += 1 if fault else 0
						if fault and lotsBad <= 5:
							print("LOT planet %s %s touch %d: %s cuts or fills %.0f units (%.0f without the rule), %.0f of water over it" % [size, p, touch, k, now[0], was[0], now[1]])
					else:
						others[kind] += 1
					var q0: Array = on.spots.get(k, [])
					if not q0.is_empty():
						var inside: bool = false
						for one in on.wide:
							var c0: Array = one[0]
							inside = inside or sqrt((q0[0] - c0[0]) * (q0[0] - c0[0]) + (q0[1] - c0[1]) * (q0[1] - c0[1]) + (q0[2] - c0[2]) * (q0[2] - c0[2])) * float(on.R) <= float(one[1])
						lotsFar += 0 if inside else 1
					moved += 1
					worst = maxf(worst, absf(dy))
					if moved <= 5:
						var near: float = INF
						if on.spots.has(k):
							var q: Array = on.spots[k]
							for one in on.wide:
								var c: Array = one[0]
								var dd: float = sqrt((q[0] - c[0]) * (q[0] - c[0]) + (q[1] - c[1]) * (q[1] - c[1]) + (q[2] - c[2]) * (q[2] - c[2])) * float(on.R)
								near = minf(near, dd - float(one[1]))
						print("MOVED planet %s %s touch %d: %s by %.1f units, %.0f units outside the nearest lowered lake's reach (below 0: inside)" % [size, p, touch, k, dy, near])
		print("LAKES planet %s %s: %d lakes, %d lowered, %d lost %s" % [size, p, all.size(), lowered.size(), lost.size(), reasons])
		print("WALLS planet %s %s: the steepest shore the lowering made: %.0f degrees on a standing lake, %.0f on one let go (0: none made)" % [size, p, rad_to_deg(atan(steepStand)), rad_to_deg(atan(steepGone))])
		ok(all.size() > 0 and lost.size() * 4 <= all.size(), "planet %s %s: at most a quarter of the lakes lost (%d of %d)" % [size, p, lost.size(), all.size()])
		ok(same and controlLost == 0, "planet %s %s: control: without the rule none is lost, and the same lakes are seen" % [size, p])
		print("SPOTS planet %s %s: %d pads, lots and starts in both builds, %d in only one" % [size, p, stood, onlyOne])
		print("CHANGED planet %s %s: %d lots, %d town pads, %d starts of %d spots, the worst %.1f units; %d of the pads and lots lie outside every lowered lake's reach" % [size, p, lotsMoved, others.pad, others.start, stood, worst, lotsFar])
		ok(stood > 0 and others.pad == 0 and others.start == 0, "planet %s %s: no town pad or start at the same spot changed height (%d pads, %d starts)" % [size, p, others.pad, others.start])
		ok(lotsBad == 0 and lotsDeep.size() <= FEW, "planet %s %s: every lot that changed height stands on its ground and not under water (%d of %d do not; %d more on a platform over a body height and under 1.5 bh, %d may)" % [size, p, lotsBad, lotsMoved, lotsDeep.size(), FEW])
	print("LAKE LOWER CHECK: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
