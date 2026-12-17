extends "res://sim/world/tools/check_base.gd"
## The picture's sight (WorldLandmarks.sees and inSight; Game Design rulings-2026-12-15 section 4.3; Rendering's inview-check): does World's test agree with the picture on whether a landmark shows? Ends on "LANDMARKS SIGHT: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/landmarks_sight_check.gd [-- --negative-control]
## The truth is Rendering's 51 in-lens entries of the 128 replayed views (docs/rendering/runs/53208ba72/inview-check/tally.txt, with Encounter's views.csv), copied with their inputs into docs/world/runs/landmarks-sight/cases.csv:
## 19 show in the picture; 11 are hidden by the curve, 11 by the ground between and 10 by the frame's bottom edge. Rows: at least 90% agree with no false "shows"; every near landmark shows; raising a top never hides it
## and lowering a hidden one never shows it; a call writes nothing and answers the same twice; inSight is inView's list cut by sees.
## The negative control takes the ground test and the frame's edge out: the agreement row must fail.

const CASES: String = "res://docs/world/runs/landmarks-sight/cases.csv"

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _load() -> Array:
	var out: Array = []
	var lines: PackedStringArray = FileAccess.get_file_as_string(CASES).split("\n")
	var head: PackedStringArray = lines[0].split(",")
	for i in range(1, lines.size()):
		if lines[i].strip_edges() == "":
			continue
		var f: PackedStringArray = lines[i].split(",")
		var r: Dictionary = {}
		for k in range(head.size()):
			r[head[k]] = f[k]
		out.append(r)
	return out


func _ask(S: SimState, r: Dictionary, dTop: float = 0.0) -> Dictionary:
	return WorldLandmarks.sees(S, [float(r.Mx), float(r.My), float(r.Mz)], [float(r.Nx), float(r.Ny), float(r.Nz)], float(r.eye_alt), {"q": [float(r.qx), float(r.qy), float(r.qz)], "top": float(r.top) + dTop})


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var cases: Array = _load()
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "planetSize": "small"})
	if control:
		var c: Dictionary = WorldLandmarks.data().lens
		c.clear = -1.0e9
		c.bottomMarginDeg = -90.0
	var before: String = str(SimHash.stateHash(S).gameplay)

	print("the picture's 51 entries (%d read)" % cases.size())
	var agree: int = 0
	var falseShow: int = 0
	var nearN: int = 0
	var nearShown: int = 0
	var shows: int = 0
	var byWhy: Dictionary = {}
	var first: Array = []
	for r in cases:
		var got: Dictionary = _ask(S, r)
		first.append(got.shows)
		var truth: bool = r.truth == "shows"
		shows += 1 if truth else 0
		if got.shows == truth:
			agree += 1
		elif got.shows:
			falseShow += 1
			print("      FALSE SHOW: seed %s tick %s %s %s %s (the picture: %s), %.1f degrees" % [r.seed, r.tick, r.view, r.kind, r.id, r.why, got.elev])
		else:
			print("      hidden but shown in the picture: seed %s tick %s %s %s %s, %s (%.1f degrees)" % [r.seed, r.tick, r.view, r.kind, r.id, got.why, got.elev])
		if float(r.dM) < 3000.0:
			nearN += 1
			nearShown += 1 if got.shows else 0
		if not truth:
			byWhy[r.why] = int(byWhy.get(r.why, 0)) + (1 if not got.shows else 0)
	ok(cases.size() == 51 and agree * 10 >= cases.size() * 9 and falseShow == 0, "agrees with the picture on %d of %d entries (at least 90%%), %d false shows; the hidden ones caught by what the picture says hid them: %s" % [agree, cases.size(), falseShow, str(byWhy)])
	ok(nearN >= 10 and nearShown == nearN, "every landmark under 3,000 units from the player shows: %d of %d" % [nearShown, nearN])

	var up: int = 0
	var down: int = 0
	var shown: int = 0
	var hid: int = 0
	for i in range(cases.size()):
		var r: Dictionary = cases[i]
		if first[i]:
			shown += 1
			up += 1 if _ask(S, r, 600.0).shows else 0
		else:
			hid += 1
			down += 0 if _ask(S, r, -600.0).shows else 1
	ok(shown > 10 and hid > 10 and up == shown and down == hid, "monotone in the top: raising a shown landmark by 600 shows it still (%d of %d), lowering a hidden one by 600 hides it still (%d of %d)" % [up, shown, down, hid])

	var same: int = 0
	for i in range(cases.size()):
		same += 1 if _ask(S, cases[i]).shows == first[i] else 0
	ok(same == cases.size() and str(SimHash.stateHash(S).gameplay) == before, "pure: the same answers a second time (%d of %d) and the match's hash unmoved by %d asks" % [same, cases.size(), 2 * cases.size() + 2 * (shown + hid)])

	var r0: Dictionary = cases[1]
	var M: Array = [float(r0.Mx), float(r0.My), float(r0.Mz)]
	var N: Array = [float(r0.Nx), float(r0.Ny), float(r0.Nz)]
	var all: Array = WorldLandmarks.inView(S, M, float(r0.eye_alt))
	var cut: Array = WorldLandmarks.inSight(S, M, N, float(r0.eye_alt))
	var ids: Dictionary = {}
	var subset: bool = true
	var hasElev: bool = true
	for e in cut:
		ids[e.id] = true
		hasElev = hasElev and e.has("elev")
	var agreeCut: bool = true
	for e in all:
		agreeCut = agreeCut and (WorldLandmarks.sees(S, M, N, float(r0.eye_alt), e).shows == ids.has(e.id))
	for e in cut:
		var found: bool = false
		for f in all:
			found = found or f.id == e.id
		subset = subset and found
	ok(not all.is_empty() and subset and hasElev and agreeCut and cut.size() <= all.size(), "inSight is inView's list cut by sees (%d of %d kept, each with its elevation)" % [cut.size(), all.size()])
	SimCore.dispose(S)

	WorldPin.arena()   # the hand-made arena: data/biomes/world.json plays a planet by default now; WorldPin sets the mode in memory
	var H := SimCore.createSim()
	SimCore.newMatch(H, 1, {"p1": false, "p2": false}, {"horde": false, "intro": false})
	ok(not WorldLandmarks.sees(H, M, N, 500.0, {"q": [1.0, 0.0, 0.0], "top": 900.0}).shows and WorldLandmarks.inSight(H, M, N, 500.0).is_empty(), "the hand-made world has no planet to see over: nothing shows")
	SimCore.dispose(H)
	print("LANDMARKS SIGHT: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
