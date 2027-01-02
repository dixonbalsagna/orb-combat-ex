extends SceneTree
## A lunge over the houses (data/combat/depth.json "rushOver"; Camera's jump, 2027-01-02). The match Camera's print came from:
## seed 5, both by the computer, no horde, walls on. With the switch no long rush is stuck, put back or jumping. The control,
## without it, is. On the next copy's state this is that very match; on other data the control may find nothing, and is red.
##   godot --headless --path . --script res://sim/core/tools/rush_over_check.gd

const BH: float = 75.0
const TICKS: int = 18000

var fails: int = 0


func _ok(c: bool, what: String) -> void:
	if c:
		print("ok    " + what)
	else:
		fails += 1
		print("FAIL  " + what)


## Long rushes (40 bh or more at their first step): ticks stuck (x still, far from the mark), ticks back (away from a mark that
## hardly moved), jumps (a tick over 6 bh and 2.5 times the rush's first pace), and how many were sent over the roofs.
func _run(over: bool) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": true, "p2": true}, {"horde": false, "walls": true, "rushOver": over})
	var out: Dictionary = {"long": 0, "over": 0, "stuck": 0, "back": 0, "jumps": 0, "worst": 0.0, "first": "", "hash": ""}
	var seen: Array = [null, null]
	var pace: Array = [0.0, 0.0]
	for t in range(TICKS):
		var was: Array = []
		for k in range(2):
			var f = S.fighters[k]
			var r = f.rush
			var tx: float = f.x if r == null else (r.tgt.x + r.off if r.tgt != null else r.px)
			was.append([f.x, f.y, r, tx])
		var T0: float = S.T
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(2):
			var f = S.fighters[k]
			var r = was[k][2]
			if r == null or f.state == "launched" or f.state == "juggled" or f.state == "down" or (f.rush != null and f.rush != r):
				continue
			var x0: float = was[k][0]
			var tx: float = r.tgt.x + r.off if r.tgt != null else r.px
			var ty: float = r.tgt.y if r.tgt != null else r.py
			var left: float = Vector2(SimWrap.sdx(x0, was[k][3]), ty - float(was[k][1])).length()
			if seen[k] != r:
				seen[k] = r
				var n: float = maxf((r.end - T0) / SimConst.DT, 1.0)
				pace[k] = left / n if left >= 40.0 * BH else 0.0
				if pace[k] > 0.0:
					out.long += 1
					out.over += 1 if r.over else 0
				continue
			if pace[k] <= 0.0 or S.T <= T0:
				continue
			var dx: float = SimWrap.sdx(x0, f.x)
			var step: float = Vector2(dx, f.y - float(was[k][1])).length()
			var still: bool = absf(SimWrap.sdx(was[k][3], tx)) < BH
			var bad: String = ""
			if f.rush != null and absf(dx) < 1.0 and absf(SimWrap.sdx(f.x, tx)) > 5.0 * BH and absf(f.y - float(was[k][1])) < 2.0 * BH:
				out.stuck += 1
				bad = "stuck"
			if still and dx * signf(SimWrap.sdx(x0, tx)) < -1.0 and absf(SimWrap.sdx(x0, tx)) > 5.0 * BH:
				out.back += 1
				bad = "put back"
			if step > 6.0 * BH and step > 2.5 * float(pace[k]):
				out.jumps += 1
				bad = "jump of %.1f bh" % (step / BH)
			out.worst = maxf(float(out.worst), step / float(pace[k]))
			if bad != "" and out.first == "":
				out.first = "%s at tick %d, body %d, x %.0f, y %.0f" % [bad, S.tick, k, f.x, f.y]
	out.hash = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	return out


func _init() -> void:
	var a: Dictionary = _run(true)
	_ok(a.long > 0 and a.over > 0, "the match has long rushes and the switch takes them (%d long, %d over the roofs)" % [a.long, a.over])
	_ok(a.stuck == 0 and a.back == 0 and a.jumps == 0, "none is stuck, put back or jumps (stuck %d ticks, back %d, jumps %d; the fastest tick %.2f times its pace) %s" % [a.stuck, a.back, a.jumps, a.worst, a.first])
	var a2: Dictionary = _run(true)
	_ok(a2.hash == a.hash, "a second run with it is the same")
	var b: Dictionary = _run(false)
	_ok(b.stuck + b.back + b.jumps > 0, "CONTROL, without it: stuck %d ticks, back %d, jumps %d, the fastest %.2f times; first: %s" % [b.stuck, b.back, b.jumps, b.worst, b.first])
	print("rush_over_check: %s" % ("ok" if fails == 0 else "%d check(s) failed" % fails))
	quit(1 if fails > 0 else 0)
