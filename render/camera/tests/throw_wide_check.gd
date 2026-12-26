extends SceneTree
## throw-wide (docs/camera/pending/throw-wide): when a beam struggle ends and its loser is thrown, one eased move takes the one view out from the pair with
## both of them in it and nothing pushes in first. A throw too long for a readable size opens the split while both are still in the picture, so nobody is
## outside at any tick; a shorter one never splits. Both flash settings, thrown either way.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/throw_wide_check.gd -- [--old]
## --old asks the same with the switch off: it must fail. The bodies are posed as a real throw had them (the `struggle` scene of flash_worst.gd: held ten
## ticks, then 2,924 units a second, a hundredth less each tick); the struggle is a stand-in, as in struggle_view_check.gd.
const VW := 1280.0
const VH := 720.0
const PACE := 2924.0
const SHORT := 1500.0  # a throw that stays in one view
const SMALL := 43.0    # px at 720p: a fighter is never drawn smaller (the rule is 45; the picture is still easing as the split opens)
const FAST := 0.03     # the fastest the picture goes, widths a tick (one view; 0.03 with it, 0.05 without)
const JOLT := 0.094    # the most its pace may change in a tick, widths (the EP's line for a throw)
var failed := 0
var rows := 0


class FakeClash:
	var A = null
	var D = null
	var mid: float = 0.5
	var t0: float = 0.0
	var dur: float = 1.6
	var aw: bool = false


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _init() -> void:
	var on: bool = not OS.get_cmdline_user_args().has("--old")
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 3, {"p1": true, "p2": true}, {"intro": false, "horde": false})
	S.dt = SplitRig.DT
	for reduced in [true, false]:
		for loser in [0, 1]:
			var n: Dictionary = _throw(S, on, reduced, loser, 58.0, true, "back")
			var who: String = "Reduce flashing %s, player %d thrown" % ["on" if reduced else "off", loser + 1]
			ok(n.ticks > 60 and n.out == 0, "%s far: head, chest and feet of both are in the picture on every tick of the flight (%d ticks, somebody not whole on %d)" % [who, n.ticks, n.out])
			ok(n.size >= SMALL, "%s far: a fighter is %.0f px tall at the smallest (at least %.0f)" % [who, n.size, SMALL])
			ok(n.split >= 1.0 and n.opened > 12 and n.whole_open, "%s far: the split opens, eased, from tick %d, and both are whole in the one view on the tick before" % [who, n.opened])
			ok(n.fast <= FAST and n.rises == 1, "%s far: the one view moves %.3f widths a tick at its fastest (at most %.3f), and speeds up %d time(s) (once)" % [who, n.fast, FAST, n.rises])
			ok(n.zin <= 0.001, "%s far: nothing pushes in at the release (%.1f%% closer at the most)" % [who, n.zin * 100.0])
			ok(n.jolt <= JOLT and n.cuts == 0, "%s far: the pace changes by %.4f widths a tick at most (line %.3f), with %d cuts" % [who, n.jolt, JOLT, n.cuts])
			var c: Dictionary = _throw(S, on, reduced, loser, 58.0, true, "back", SHORT)
			ok(c.out == 0 and c.split == 0.0 and c.size >= SMALL, "%s a short way: one view all the way (%.2f open), both whole in it (%d ticks not), %.0f px at the smallest" % [who, c.split, c.out, c.size])
	var far: Dictionary = _throw(S, on, true, 0, 58.0, true, "stay")
	ok(far.late > 0.5, "they stay where they are after it: the ordinary split comes, within four seconds (%.2f open)" % far.late)
	ok(far.jolt <= JOLT, "... eased (its pace changes by %.4f widths a tick at most)" % far.jolt)
	var none: Dictionary = _throw(S, on, true, 0, 58.0, false, "stay")
	ok(none.moved == 0, "a struggle that ends with nobody thrown: the same picture as without it, tick for tick (%d not)" % none.moved)
	print("throw_wide_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _rig(S: SimState, on: bool, reduced: bool) -> SplitRig:
	var r := SplitRig.new()
	r.flash_reduced = reduced
	r.throw_wide = on
	r.reset(S, VW, VH)
	return r


func _throw(S: SimState, on: bool, reduced: bool, loser: int, gap: float, thrown: bool, after: String, pace: float = PACE) -> Dictionary:
	var n := {"ticks": 0, "out": 0, "opened": -1, "whole_open": false, "cuts": 0, "split": 0.0, "fast": 0.0, "rises": 0, "zin": 0.0, "jolt": 0.0, "size": 9999.0, "late": 0.0, "moved": 0}
	var L = S.fighters[loser]
	var W = S.fighters[1 - loser]
	for k in range(2):
		var f = S.fighters[k]
		f.x = SimWrap.wrap(60000.0 + gap * k)
		f.y = WorldTerrain.groundY(S, 60000.0) + 900.0
		f.vx = 0.0
		f.vy = 0.0
		f.state = "locked"
	var r: SplitRig = _rig(S, on, reduced)
	var plain: SplitRig = _rig(S, false, reduced)
	var fc := FakeClash.new()
	fc.A = S.fighters[0]
	fc.D = S.fighters[1]
	var way: float = -1.0 if loser == 0 else 1.0
	var v: float = pace
	var whole := false
	var last = null
	var pan := 0.0
	var peak := 0.0
	var dip := 0.0
	var up := false
	var z0 := 0.0
	for t in range(-300, 330):
		if t < 0:
			S.game.clash = fc if t >= -96 else null
			fc.mid = clampf(0.5 + (0.45 if loser == 1 else -0.45) * float(t + 96) / 96.0, 0.0, 1.0)
		else:
			S.game.clash = null
			if thrown and t < 80:
				L.state = "launched"
				L.vx = way * v
				if t >= 10:
					L.x = SimWrap.wrap(L.x + L.vx * SplitRig.DT)
					v *= 0.99
			elif t < 110:
				L.state = "down" if thrown else "free"
				L.vx = 0.0
			else:
				L.state = "free"
				W.state = "free"
				if after == "back":
					var d: float = SimWrap.sdx(W.x, L.x)
					W.x = SimWrap.wrap(W.x + signf(d) * minf(absf(d) - 58.0, 50.0) * smoothstep(110.0, 125.0, float(t)))
		if t == 0 and thrown:
			for x in [r, plain]:
				x._blow(CamParams.BLOW_PUSH.keys()[-1], 10)   # (the struggle's last blow has a push in of its own)
		r.step(S, VW, VH, [])
		plain.step(S, VW, VH, [])
		if t < 0:
			last = null
			z0 = r.current().cam_z[0]
			continue
		var fr: SplitFrame = r.current()
		var q: SplitFrame = plain.current()
		n.moved += int(fr.cam_x != q.cam_x or fr.cam_y != q.cam_y or fr.cam_z != q.cam_z)
		n.split = maxf(n.split, fr.sep)
		if t >= 300:
			n.late = fr.sep
		if t < 20:
			n.zin = maxf(n.zin, fr.cam_z[0] / z0 - 1.0)
		if thrown and t < 80:
			n.ticks += 1
			var all := true
			for f in [L, W]:
				var most := 0
				var px := 0.0
				for i in range(2):
					if not fr.shows(i):
						continue
					var c := 0
					for lift in [2.0, CamParams.CHEST, 73.0]:
						c += int(DrawnPlace.shown(fr, i, DrawnPlace.at(fr, i, f.x, f.y, float(f.z), lift)))
					if c > most:
						most = c
						px = fr.apparent_height(i, f.x, f.y, f.z)
				all = all and most == 3
				if most > 0:
					n.size = minf(n.size, px)
			n.out += int(not all)
			if fr.sep > 0.0 and n.opened < 0:
				n.opened = t
				n.whole_open = whole
			whole = all
		n.cuts += int(fr.cut)
		var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
		if last != null and not fr.cut:
			var s: float = Vector2(SimWrap.sdx(last.x, now.x), now.y - last.y).length() * now.z / VW
			n.jolt = maxf(n.jolt, absf(s - pan))
			pan = s
			if t < 80 and fr.sep <= 0.0:
				n.fast = maxf(n.fast, s)
				# a rise in pace: up by a hundredth of the width from the last lull
				if not up and s > dip + 0.01:
					n.rises += 1
					up = true
					peak = s
				elif up:
					peak = maxf(peak, s)
					if s < peak - 0.01:
						up = false
						dip = s
				else:
					dip = minf(dip, s)
		last = now
	return n
