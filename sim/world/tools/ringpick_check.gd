extends "res://sim/world/tools/check_base.gd"
# The ring picker (docs/world/shifting-arena-design.md window 4; data/biomes/rings.json; WorldRingPick) with Narrative's four claims (docs/narrative/pending/opponent_grounds.json):
#   godot --headless --path . --script res://sim/world/tools/ringpick_check.gd [-- --planets=12]
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func bitsEq(a: Array, b: Array) -> bool:
	for i in range(a.size()):
		if SimMathx.bits(a[i]) != SimMathx.bits(b[i]):
			return false
	return true


func _init() -> void:
	WorldPin.shipped(true)   # GW1a: the energy model and the dash stay on, as in Orb's build (this check passes with them on); the rest of the pin keeps the path main shipped before the data went on; docs/world/pins-and-the-model.md
	var planets: int = 12
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = int(a.substr(10))
	ok(WorldRingPick.dataErrors().is_empty(), "rings.json loads clean (%s)" % str(WorldRingPick.dataErrors()))
	ok(WorldRingPick.sizeCols("close") == 1200 and WorldRingPick.sizeCols("half") == 2400 and WorldRingPick.sizeCols("whole") == 4800, "the sizes are Game Design's: 1,200, 2,400 and 4,800 columns")
	var claims: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/narrative/pending/opponent_grounds.json")).claims
	ok(claims.keys() == ["RIVAL", "EMPRESS", "CYBORG", "PROTAGONIST"], "Narrative's four claims load (%s)" % str(claims.keys()))
	var P := WorldPlanet.make(7)
	# --- the ring geometry
	var geom: bool = true
	for cols in [4800, 2400, 1200]:
		var sp: Dictionary = WorldRingPick.roundSpec([0.0, 1.0, 0.0], cols, 0.7)
		var ring: Dictionary = WorldRingPick.ringFrom(sp.c, cols, sp.t)
		var p0: Array = WorldRingPick.ringPoint(ring, 0.0)
		for i in range(3):
			if absf(p0[i] - sp.t[i]) > 1e-9:
				geom = false
		var worst: float = 0.0
		for k in range(0, 360, 7):
			var q: Array = WorldRingPick.ringPoint(ring, float(k) * PI / 180.0)
			worst = maxf(worst, absf(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] - 1.0))
			worst = maxf(worst, absf(WorldPlanet.lateral(P, ring, q[0], q[1], q[2])) / P.R)
		if worst > 1e-9:
			geom = false
	ok(geom, "a ring round a point (1,200, 2,400 and 4,800 columns): the touch-down is its first point, every point is unit and on the ring")
	var thr: Dictionary = WorldRingPick.throughSpec(WorldPlanet.unitFromDraws(0.3, 0.6), 2400, 1.1)
	var rg2: Dictionary = WorldRingPick.ringFrom(thr.c, 2400, thr.t)
	var p00: Array = WorldRingPick.ringPoint(rg2, 0.0)
	ok(absf(p00[0] - thr.t[0]) < 1e-9 and absf(p00[1] - thr.t[1]) < 1e-9 and absf(p00[2] - thr.t[2]) < 1e-9 and absf(WorldPlanet.lateral(P, rg2, thr.t[0], thr.t[1], thr.t[2])) < 0.01, "a ring through a point has it as the touch-down, zero lateral on it")
	var spec1: Dictionary = WorldRingPick.roundSpec(WorldPlanet.unitFromDraws(0.31, 0.77), 1200, 2.3)
	var ar: Dictionary = WorldRingPick.arenaOf(spec1)
	var back: Dictionary = WorldRingPick.ringOfArena(JSON.parse_string(JSON.stringify(ar)))
	var direct: Dictionary = WorldRingPick.ringFrom(spec1.c, 1200, spec1.t)
	ok(back.has("u") and bitsEq(back.u, direct.u) and bitsEq(back.v, direct.v) and bitsEq(back.c, direct.c) and ar.cols == 1200, "an arena as a setup carries a ring exactly (the axis and touch-down as bit patterns, through JSON and back)")
	# --- the read agrees with the picker's own count on a great circle
	var pr: Dictionary = WorldPlanet.pick(P, 3)
	var ev0: Dictionary = WorldPlanet.evalCircle(P, pr.circle, PackedByteArray())
	var ev1: Dictionary = WorldRingPick.evalRing(P, {"c": pr.circle.n, "t": pr.circle.u, "cols": 4800, "kind": "through", "place": -1})
	var sum: float = 0.0
	for x in ev1.share:
		sum += x
	ok(ev1.cities == ev0.cities and ev1.towns == ev0.towns and absf(sum - 1.0) < 1e-9, "the ring read of the picker's own great circle holds the same cities (%d) and towns (%d) as evalCircle, and its shares sum to 1" % [ev1.cities, ev1.towns])
	# --- the candidates
	var c1: Array = WorldRingPick.candidates(P, "half", 5, [3])
	var c2: Array = WorldRingPick.candidates(P, "half", 5, [3])
	var c3: Array = WorldRingPick.candidates(P, "half", 6, [3])
	ok(c1.size() == 48 and c1[0].place == 3 and bitsEq(c1[7].c, c2[7].c) and not bitsEq(c1[7].c, c3[7].c), "48 candidates a Half, the pinned place first, the same from the same stream and different from another")
	# --- the picks across planets
	var stats := {"n": 0, "ok": 0, "must": 0, "both": 0, "tried": 0, "ms": 0}
	var detail: Dictionary = {}
	var homeOf: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	for sd in range(1, planets + 1):
		var PP := WorldPlanet.make(sd)
		# a stand-in home for each claim: the planet's most populous city (homes are placed when Orb names them)
		var city: int = -1
		for i in range(PP.n):
			if PP.kind[i] == WorldPlanet.KIND_CITY and (city < 0 or PP.people[i] > PP.people[city]):
				city = i
		for name in ["RIVAL", "EMPRESS", "CYBORG", "PROTAGONIST"]:
			for size in ["close", "half", "whole"]:
				var tt: int = Time.get_ticks_msec()
				var r: Dictionary = WorldRingPick.pick(PP, claims[name], size, sd * 10 + 1, {"home": -1})
				stats.ms += Time.get_ticks_msec() - tt
				stats.n += 1
				stats.tried += int(r.tried)
				if r.ok:
					stats.ok += 1
				if r.must:
					stats.must += 1
				if r.ok and r.must:
					stats.both += 1
				var key: String = "%s/%s" % [name, size]
				if not detail.has(key):
					detail[key] = [0, 0, 0]
				detail[key][0] += 1
				detail[key][1] += 1 if r.ok else 0
				detail[key][2] += 1 if (r.ok and r.must) else 0
				# a pick that says ok holds the size's minimum, whatever the claim
				if r.ok and not WorldRingPick.meets(r.ev, size):
					ok(false, "planet %d %s %s: ok without the minimum" % [sd, name, size])
	var total_ms: int = Time.get_ticks_msec() - t0
	for k in detail:
		print("    %s: %d picks, %d met the size's minimum, %d met it and the claim's must-cross" % [k, detail[k][0], detail[k][1], detail[k][2]])
	ok(stats.ok >= int(0.85 * float(stats.n)), "%d of %d picks (%d planets, 4 claims, 3 sizes) found a ring that meets its size's minimum" % [stats.ok, stats.n, planets])
	ok(stats.both >= int(0.6 * float(stats.n)), "%d of %d also meet the claim's must-cross" % [stats.both, stats.n])
	print("    mean candidates read a pick: %.1f; mean %.0f ms a pick on this PC (a shared machine: informational)" % [float(stats.tried) / float(stats.n), float(stats.ms) / float(stats.n)])
	# --- claims differ: on one planet at one size the four claims do not all choose the same ring
	var PP7 := WorldPlanet.make(7)
	var chosen: Dictionary = {}
	for name in ["RIVAL", "EMPRESS", "CYBORG", "PROTAGONIST"]:
		var r2: Dictionary = WorldRingPick.pick(PP7, claims[name], "half", 71, {"home": -1})
		chosen[name] = SimMathx.bits(r2.spec.c[0]) + SimMathx.bits(r2.spec.c[1])
	var distinct: Dictionary = {}
	for k in chosen:
		distinct[chosen[k]] = true
	ok(distinct.size() >= 3, "on planet 7 at Half, the four claims choose %d different rings" % distinct.size())
	# --- the claim's meaning: an Empress ring has more plains than a Rival ring, a Rival ring more mountains, a Protagonist ring more open water
	var plains: Dictionary = {"RIVAL": 0.0, "EMPRESS": 0.0}
	var mount: Dictionary = {"RIVAL": 0.0, "EMPRESS": 0.0}
	var water: Dictionary = {"PROTAGONIST": 0.0, "EMPRESS": 0.0}
	var cn: int = 0
	for sd in range(1, planets + 1):
		var PX := WorldPlanet.make(sd)
		for name in ["RIVAL", "EMPRESS", "PROTAGONIST"]:
			var rr: Dictionary = WorldRingPick.pick(PX, claims[name], "half", sd * 10 + 2, {"home": -1})
			if name in plains:
				plains[name] += rr.ev.share[1]
				mount[name] += rr.ev.share[4]
			if name in water:
				water[name] += rr.ev.share[0]
		cn += 1
	ok(plains.EMPRESS > plains.RIVAL and mount.RIVAL > mount.EMPRESS and water.PROTAGONIST > water.EMPRESS, "the claims show in the rings (mean over %d planets, Half): plains Empress %.2f against Rival %.2f; mountains Rival %.2f against Empress %.2f; open water Protagonist %.2f against Empress %.2f" % [cn, plains.EMPRESS / cn, plains.RIVAL / cn, mount.RIVAL / cn, mount.EMPRESS / cn, water.PROTAGONIST / cn, water.EMPRESS / cn])
	# --- a pick in steps is the pick in one call
	var jb: WorldRingPick.PickJob = WorldRingPick.beginPick(PP7, claims.CYBORG, "half", 99, {"home": -1})
	var steps: int = 0
	while not jb.step(3):
		steps += 1
	var rone: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1})
	ok(steps >= 10 and bitsEq(jb.result.spec.c, rone.spec.c) and jb.result.idx == rone.idx, "a pick stepped three candidates at a time (%d steps) is the pick in one call" % (steps + 1))
	# --- the same pick twice; the first and the boss rings
	var ra: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1})
	var rb: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1})
	ok(bitsEq(ra.spec.c, rb.spec.c) and bitsEq(ra.spec.t, rb.spec.t) and ra.idx == rb.idx, "the same claim, size and stream pick the same ring, to the bit")
	var home: int = 0
	var evh: Dictionary = {}
	var fr: Dictionary = WorldRingPick.firstRing(PP7, home, 3)
	var fe: Dictionary = WorldRingPick.evalRing(PP7, {"c": fr.c, "t": fr.t, "cols": fr.cols, "kind": "round", "place": home})
	var holdsHome: bool = false
	for h in fe.held:
		if h.id == home:
			holdsHome = true
	ok(fr.cols == 1200 and holdsHome, "the first ring is a Close ring round the player's home, which it holds as its centre")
	var boss = WorldRingPick.bossRing(PP7, home, PackedByteArray())
	var bring: Dictionary = WorldRingPick.ringFrom(boss.c, boss.cols, boss.t)
	var a: Array = WorldRingPick.placePoint(PP7, home)
	var b2: Array = WorldRingPick.placePoint(PP7, boss.other)
	ok(boss.cols == 4800 and absf(WorldPlanet.lateral(PP7, bring, a[0], a[1], a[2])) < 0.5 and absf(WorldPlanet.lateral(PP7, bring, b2[0], b2[1], b2[2])) < 0.5, "the boss's ring is the great circle through his home and the most populous other place (both within half a unit of it)")
	# --- a match on a picked ring plays and plays the same twice
	var res: Array = []
	var pick1: Dictionary = WorldRingPick.pick(PP7, claims.RIVAL, "close", 5, {"home": -1})
	for r in range(2):
		var S := SimCore.createSim()
		SimCore.newMatch(S, 1, {}, {"planet": 7, "arena": WorldRingPick.arenaOf(pick1.spec), "intro": false, "horde": false})   # planet-gen: the pinned generation 1: the ring picker serves the campaign and runs, which the game does not start
		for t in range(1200):
			SimCore.step(S)
		res.append("%d/%d/%s" % [S.base.size(), S.buildings.size(), str(SimHash.stateHash(S).gameplay)])
	ok(res[0] == res[1] and res[0].begins_with("1200/"), "a match on the Rival's Close ring (%s) builds from it, plays 1,200 ticks and plays the same twice" % res[0])
	# --- a run never fights the same ring twice (opts.used)
	var uStat := {"n": 0, "passed": 0, "repeat": 0, "ok": 0}
	var usedOk: bool = true
	for sd in range(1, 6):
		var PU := WorldPlanet.make(sd)
		for name in ["RIVAL", "EMPRESS", "CYBORG", "PROTAGONIST"]:
			for size in ["close", "half", "whole"]:
				var first: Dictionary = WorldRingPick.pick(PU, claims[name], size, sd * 10 + 1, {"home": -1})
				var again: Dictionary = WorldRingPick.pick(PU, claims[name], size, sd * 10 + 1, {"home": -1, "used": [first.spec]})
				uStat.n += 1
				if again.ok:
					uStat.ok += 1
				if again.repeat:
					uStat.repeat += 1
				var cand: Dictionary = {"c": again.spec.c, "cols": again.spec.cols, "kind": again.kind, "place": again.place}
				if not WorldRingPick.usedMatch(cand, WorldRingPick.usedList([first.spec])):
					uStat.passed += 1
	ok(uStat.passed >= int(0.9 * float(uStat.n)) and uStat.repeat == uStat.n - uStat.passed, "over 5 planets x 4 claims x 3 sizes (%d picks), the second pick with the first in opts.used is a ring the first is not %d times (%d of them still meet the size's minimum); the rest had nothing else and say so (repeat)" % [uStat.n, uStat.passed, uStat.ok])
	var base: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1})
	var noUsed: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1, "used": []})
	ok(noUsed.idx == base.idx and bitsEq(noUsed.spec.c, base.spec.c) and not noUsed.repeat, "an empty used list is no used list: the pick is the one it was")
	var skip: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1, "used": [base.spec]})
	var viaArena: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1, "used": [JSON.parse_string(JSON.stringify(WorldRingPick.arenaOf(base.spec)))]})
	var viaPlace: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1, "used": [{"place": base.place, "kind": base.kind, "cols": base.spec.cols}]})
	ok(skip.idx != base.idx and not skip.repeat and viaArena.idx == skip.idx and bitsEq(viaArena.spec.c, skip.spec.c), "a used ring is passed over (the pick moves on from candidate %d to %d), and a setup.arena that has been through JSON, exact bits, is the same entry as the spec" % [base.idx, skip.idx])
	ok(viaPlace.idx != base.idx and (base.place < 0 or viaPlace.place != base.place), "a used entry that names a place and a kind passes over every candidate round or through that place")
	# the same circle with another touch-down, and a Whole ring's axis the other way round, are the same ring
	var ring2: Dictionary = {"c": base.spec.c, "t": WorldRingPick.ringPoint(WorldRingPick.ringFrom(base.spec.c, int(base.spec.cols), base.spec.t), 1.0), "cols": base.spec.cols}
	ok(WorldRingPick.usedMatch({"c": base.spec.c, "cols": base.spec.cols, "kind": "round", "place": 1}, WorldRingPick.usedList([ring2])), "the same circle with another touch-down is the same ring")
	var wr: Dictionary = WorldRingPick.pick(PP7, claims.RIVAL, "whole", 7, {"home": -1})
	var neg: Array = [-wr.spec.c[0], -wr.spec.c[1], -wr.spec.c[2]]
	var longer: Dictionary = {"c": neg, "cols": wr.spec.cols}
	ok(WorldRingPick.usedMatch({"c": wr.spec.c, "cols": wr.spec.cols, "kind": "through", "place": -1}, WorldRingPick.usedList([longer])) and not WorldRingPick.usedMatch({"c": wr.spec.c, "cols": 1200, "kind": "round", "place": -1}, WorldRingPick.usedList([longer])), "a Whole ring's axis the other way round is the same circle, and a ring of another length is not the same ring")
	# nothing else: every candidate used, the pick still returns a ring, scored down, and says it repeats
	var allc: Array = WorldRingPick.candidates(PP7, "half", WorldRingPick.beginPick(PP7, claims.CYBORG, "half", 99, {"home": -1}).cands.size() * 0 + 99, [])
	var everything: Array = []
	for cc in allc:
		everything.append({"c": cc.c, "cols": cc.cols})
	var lastu: Dictionary = WorldRingPick.pick(PP7, claims.CYBORG, "half", 99, {"home": -1, "used": everything})
	ok(lastu.spec.cols == 2400 and lastu.repeat and lastu.score <= base.score + 1e-9 + float(WorldRingPick.cfg().homeBonus), "with every candidate already fought the pick still returns a ring, flagged as a repeat, its score taken down by %.2f" % float(WorldRingPick.cfg().usedPenalty))
	# stepped is the same as all at once with used
	var jbu: WorldRingPick.PickJob = WorldRingPick.beginPick(PP7, claims.CYBORG, "half", 99, {"home": -1, "used": [base.spec]})
	while not jbu.step(2):
		pass
	ok(jbu.result.idx == skip.idx and bitsEq(jbu.result.spec.c, skip.spec.c), "a stepped pick with a used list is the one made at once")
	# --- the first ring turns toward land when it is under Close's minimum (Game Design rulings-2026-10-23 section 6)
	var P3 := WorldPlanet.make(3)
	var coastal: int = 8   # planet 3's city 8: the ring round it is 26% land against Close's 40%
	var base3: Dictionary = WorldRingPick.roundSpec(WorldRingPick.placePoint(P3, coastal), 1200, 0.0)
	var ev3: Dictionary = WorldRingPick.evalRing(P3, {"c": base3.c, "t": base3.t, "cols": 1200, "kind": "round", "place": coastal})
	var fr3: Dictionary = WorldRingPick.firstRing(P3, coastal, 11)
	var evt: Dictionary = WorldRingPick.evalRing(P3, {"c": fr3.c, "t": fr3.t, "cols": fr3.cols, "kind": "through", "place": coastal})
	var ring3: Dictionary = WorldRingPick.ringFrom(fr3.c, fr3.cols, fr3.t)
	var hp: Array = WorldRingPick.placePoint(P3, coastal)
	ok(not WorldRingPick.meets(ev3, "close") and ev3.land < 0.4 and fr3.turned and fr3.kind == "through" and WorldRingPick.meets(evt, "close") and evt.land > ev3.land and absf(WorldPlanet.lateral(P3, ring3, hp[0], hp[1], hp[2])) < 0.5, "a coastal home (planet 3, city 8: the ring round it is %.0f%% land): the first ring turns to a ring through the home that meets Close's minimum with %.0f%% land, the home on it" % [100.0 * ev3.land, 100.0 * evt.land])
	var P7b := WorldPlanet.make(7)
	var keep: Dictionary = WorldRingPick.firstRing(P7b, 0, 3)
	var old: Dictionary = WorldRingPick.roundSpec(WorldRingPick.placePoint(P7b, 0), 1200, SimRng.new((3 * 7919 + 15485863) & 0xFFFFFFFF).next() * 2.0 * SimMathx.PI)
	ok(not keep.turned and keep.kind == "round" and bitsEq(keep.c, old.c) and bitsEq(keep.t, old.t), "a first ring that already meets the minimum is the ring it was, to the bit (planet 7, home 0)")
	var fallen := PackedByteArray()
	fallen.resize(P3.n)
	fallen.fill(0)
	var stands: Dictionary = WorldRingPick.firstRing(P3, coastal, 11, {"standing": fallen})
	var story: Dictionary = WorldRingPick.roundSpec(WorldRingPick.placePoint(P3, coastal), 1200, SimRng.new((11 * 7919 + 15485863) & 0xFFFFFFFF).next() * 2.0 * SimMathx.PI)
	ok(not stands.turned and stands.kind == "round" and bitsEq(stands.c, story.c) and bitsEq(stands.t, story.t), "when no bearing meets the minimum (every place fallen) the story's ring stands as it is")
	var fixedN: int = 0
	var failN: int = 0
	var allOk: bool = true
	for pl in range(1, 9):
		var PQ := WorldPlanet.make(pl)
		for h in range(PQ.n):
			if int(PQ.kind[h]) != WorldPlanet.KIND_CITY:
				continue
			var fb2: Dictionary = WorldRingPick.roundSpec(WorldRingPick.placePoint(PQ, h), 1200, 0.0)
			var fe2: Dictionary = WorldRingPick.evalRing(PQ, {"c": fb2.c, "t": fb2.t, "cols": 1200, "kind": "round", "place": h})
			if WorldRingPick.meets(fe2, "close"):
				continue
			failN += 1
			var turned: Dictionary = WorldRingPick.firstRing(PQ, h, 11)
			var te2: Dictionary = WorldRingPick.evalRing(PQ, {"c": turned.c, "t": turned.t, "cols": turned.cols, "kind": turned.kind, "place": h})
			if turned.turned and WorldRingPick.meets(te2, "close"):
				fixedN += 1
			else:
				allOk = false
	ok(failN >= 8 and allOk, "over 8 planets' cities, every first ring that missed the minimum (%d of them) was turned to one that meets it (%d)" % [failN, fixedN])
	var jf: WorldRingPick.FirstJob = WorldRingPick.beginFirstRing(P3, coastal, 11)
	var fsteps: int = 0
	while not jf.step(2):
		fsteps += 1
	ok(jf.spec.turned and bitsEq(jf.spec.c, fr3.c) and bitsEq(jf.spec.t, fr3.t) and fsteps >= 2 and jf.total == 13, "a stepped first ring (%d steps of 2, up to %d reads) is the one made at once, and the same twice" % [fsteps + 1, jf.total])
	var S3 := SimCore.createSim()
	SimCore.newMatch(S3, 1, {}, {"planet": 3, "touch": 3, "arena": WorldRingPick.arenaOf(fr3), "intro": false, "horde": false})   # planet-gen: the pinned generation 1: the ring picker serves the campaign and runs, which the game does not start
	for t in range(120):
		SimCore.step(S3)
	ok(S3.arenaCols == 1200 and S3.fighters.size() == 2, "the turned first ring plays: a match on its arena, 120 ticks")
	# --- a pick on players' generation (3): picked from that planet, played twice on it. Last, so that no row above reads a generation 3 planet
	WorldClimate.useGen(3)
	var p3: Dictionary = WorldRingPick.pick(WorldPlanet.make(7), claims.RIVAL, "close", 5, {"home": -1})
	var said: Array = []
	for r in range(2):
		var S := SimCore.createSim()
		SimCore.newMatch(S, 1, {}, {"planet": 7, "touch": 3, "planetGen": 3, "arena": WorldRingPick.arenaOf(p3.spec), "intro": false, "horde": false})
		for t in range(600):
			SimCore.step(S)
		said.append("%d/%d/%s" % [S.arenaCols, S.buildings.size(), str(SimHash.stateHash(S).gameplay)])
	ok(int(p3.spec.cols) == 1200 and said[0] == said[1] and said[0].begins_with("1200/"), "a ring picked on a generation 3 planet (%d columns) builds a match and plays the same twice (%s)" % [int(p3.spec.cols), said[0]])
	print("RINGPICK: %d check(s) failed" % fails)
	end_check()
