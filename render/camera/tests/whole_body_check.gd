extends SceneTree
## whole-body (docs/camera/pending/whole-body): in a Pile-On the player's fighter is whole in the picture and stands over ground you can see.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/whole_body_check.gd -- [--quick] [--old]
## --old asks the same of the camera with the switch off: the rows that say what it is for must fail.
## Places are where the shaders draw a body (DrawnPlace), so the planet's curve and the picture's tilt are in them.
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const NEAR_MIN := 3000   # the ticks near the ground the bottom-third rows must stand on: over 488 of them, three short matches, they read 23% where eight full ones read 8.5
const LOW_MOST := 30     # ... and the longest he may stay there, ticks
const JOLT := 0.094   # the most the picture's pace may change in a tick, widths (the EP's line for a throw)
var passed := 0
var failed := 0


func ok(c: bool, what: String) -> void:
	passed += int(c)
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var quick: bool = args.has("--quick")
	var on: bool = not args.has("--old")
	var seeds: int = 3 if quick else 8
	var ticks: int = 1800 if quick else 3600
	var one: Array = _run("alone", 8, 3600, on)   # (all of it in the short form too: he is near the ground on one tick in five)
	var a: Dictionary = one[1]
	ok(a.n > 0 and a.cut == 0, "alone: head and feet in the picture on every one of %d ticks (cut on %d; switched off, %d)" % [a.n, a.cut, one[0].cut])
	ok(a.near >= NEAR_MIN and _pc(a.low, a.near) <= 15.0, "alone: within 2 body heights of the ground, in the bottom third on %.1f%% of %d ticks (at most 15, over at least %d; switched off, %.1f)" % [_pc(a.low, a.near), a.near, NEAR_MIN, _pc(one[0].low, one[0].near)])
	ok(a.most <= LOW_MOST, "alone: ... and never there for longer than %d ticks on end (at most %d; switched off, %d)" % [a.most, LOW_MOST, one[0].most])
	ok(a.near >= NEAR_MIN and _pc(a.ground, a.near) >= 95.0, "alone: ... with the ground under them in the picture on %.1f%% (at least 95; switched off, %.1f)" % [_pc(a.ground, a.near), _pc(one[0].ground, one[0].near)])
	ok(_mid(a.size) >= 0.99 * _mid(one[0].size), "alone: no smaller, %.4f of the height against %.4f switched off" % [_mid(a.size), _mid(one[0].size)])
	ok(a.jolt <= JOLT, "alone: the picture's pace changes by %.4f widths a tick at most (line %.3f; switched off, %.4f)" % [a.jolt, JOLT, one[0].jolt])
	var two: Array = _run("two", seeds, 2700 if quick else ticks, on)   # (longer: the first split that opened on another tick came after 1800)
	var b: Dictionary = two[1]
	ok(b.one > 0 and b.cutone == 0, "two: both whole on every one of %d ticks of one shared picture (cut on %d; switched off, %d)" % [b.one, b.cutone, two[0].cutone])
	ok(b.seps == two[0].seps, "two: the split opens and shuts on the same ticks as switched off (%d changes)" % b.seps.size())
	ok(b.jolt <= JOLT, "two: the picture's pace changes by %.4f widths a tick at most (line %.3f; switched off, %.4f)" % [b.jolt, JOLT, two[0].jolt])
	var duel: Array = _run("duel", 2 if quick else 4, ticks, on)
	ok(duel[1].cams == duel[0].cams and duel[1].n > 0, "one on one: the same picture as switched off, tick for tick (%d ticks)" % duel[1].n)
	print("whole_body_check: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


static func _pc(n: int, of: int) -> float:
	return 100.0 * float(n) / maxf(float(of), 1.0)


static func _mid(v: Array) -> float:
	v.sort()
	return 0.0 if v.is_empty() else float(v[v.size() / 2])


func _rig(S: SimState, on: bool) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.pile_calm = true
	r.whole_body = on
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


## The same matches seen by two cameras: [0] switched off, [1] as asked.
func _run(what: String, seeds: int, ticks: int, on: bool) -> Array:
	var tot: Array = []
	for k in range(2):
		tot.append({"n": 0, "cut": 0, "near": 0, "low": 0, "ground": 0, "size": [], "jolt": 0.0, "one": 0, "cutone": 0, "seps": [], "cams": [], "run": 0, "most": 0})
	for seed in range(1, seeds + 1):
		var S := SimCore.createSim()
		var setup: Dictionary = {"horde": what != "duel", "intro": false, "aiLevel": ["easy", "medium", "hard"][seed % 3]}
		if what != "duel":
			setup.merge({"v2": [true, true], "assists": [[], []]})
		SimCore.newMatch(S, seed, {"p1": what == "duel", "p2": what != "two"}, WorldDefault.apply(setup, seed, true))
		S.out.fx.clear()
		var pads: Array = []
		for s in range(2):
			var p = PC.Pad.new()
			p.seat = s
			p.seed = seed * 31 + s
			pads.append(p)
		var st: Dictionary = {}
		var rigs: Array = [_rig(S, false), _rig(S, on)]
		var last: Array = [null, null]
		var pan: Array = [Vector2.ZERO, Vector2.ZERO]
		for q0 in tot:
			q0.run = 0
		for t in range(ticks):
			var inp: Array = [null, null]
			if what == "two":
				inp = PC._roam(S, pads, st, t, seed)
			elif what == "alone":
				inp = [PC._intent(S, pads[0], t), null, null, null, null]
			SimCore.step(S, inp)
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for k in range(2):
				var r: SplitRig = rigs[k]
				var q: Dictionary = tot[k]
				var was: float = r.sep
				r.step(S, VW, VH, ev)
				if (was > 0.0) != (r.sep > 0.0):
					q.seps.append(seed * 100000 + t)
				var fr: SplitFrame = r.current()
				if what == "duel":
					q.n += 1
					q.cams.append(Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0]))
					continue
				var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
				var plain: bool = r.sep <= 0.0 and r.solo_kind == "" and not r.intro_active
				if last[k] != null and plain and was <= 0.0 and not fr.cut:
					var v := Vector2(SimWrap.sdx(last[k].x, now.x), now.y - last[k].y) * now.z / VW
					q.jolt = maxf(q.jolt, (v - pan[k]).length())
					pan[k] = v
				last[k] = now
				if not plain:
					q.run = 0
					continue
				var cut: bool = false
				var who: int = 2 if what == "two" else 1
				for s in range(who):
					var P = S.fighters[s]
					if P.out:
						continue
					var feet: Vector2 = DrawnPlace.at(fr, 0, P.x, P.y, P.z, 0.0)
					var head: Vector2 = DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.BODY_H)
					cut = cut or feet.y > VH or head.y < 0.0
					q.n += 1
					q.size.append((feet.y - head.y) / VH)
					var gy: float = WorldTerrain.groundY(S, P.x, P.z)
					if P.y - gy < 2.0 * CamParams.BODY_H:
						q.near += 1
						var low: bool = (feet.y + head.y) * 0.5 > VH * 2.0 / 3.0
						q.low += int(low)
						q.run = q.run + 1 if low else 0
						q.most = maxi(q.most, q.run)
						q.ground += int(DrawnPlace.at(fr, 0, P.x, gy, P.z).y <= VH)
					else:
						q.run = 0
				q.cut += int(cut)
				q.one += 1
				q.cutone += int(cut)
		SimCore.dispose(S)
	return tot
