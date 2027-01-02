extends SceneTree
## A burst of chunks over real ground, stepped with a read every frame (today), every 5th with the fall rule, and every
## 12th without it (the control, which must miss). godot --headless --path . --script res://render/vfx/tools/debris_ground_check.gd
var bad: int = 0


func _init() -> void:
	var S := SimCore.createSim()
	# horde-default: the bodies are placed by the check, so it runs in the data's own mode
	SimCore.newMatch(S, 6)
	for at: float in [2250.0, 6100.0]:
		var x: float = SimWrap.wrap(at * SimConst.PS)
		var today: Array = _run(S, x, 1, true)
		var kept: Array = _run(S, x, 5, true)
		var loose: Array = _run(S, x, 12, false)
		print("  at %.0f: reads %d today, %d kept; off by %.1f, under %d; control off %.1f, under %d" % [x, today[1], kept[1], _off(today, kept), kept[2], _off(today, loose), loose[2]])
		# every fifth frame plus the rim's extra reads; the time saved is measured on the PC, not by this row
		_row(kept[1] * 100 <= today[1] * 40, "reads at most 40 in 100 of today's")
		_row(_off(today, kept) <= 6.0, "no bit more than 6 units off")
		_row(kept[2] <= 1, "none under the ground for more than one frame")
		_row(_off(today, loose) > 6.0, "control: every 12th without the fall rule misses")
	# the rim of a beam's crater, dug as the sim digs one; the control here is every 5th frame without the fall rule
	var cx: float = SimWrap.wrap(2250.0 * SimConst.PS)
	WorldCrater.dig(S, cx, WorldCrater.beamStrikeEnergy(WorldCrater.beamPower(S.fighters[0])), S.fighters[0], "beam")
	var now: Array = _run(S, cx, 1, true)
	var keep: Array = _run(S, cx, 5, true)
	var bare: Array = _run(S, cx, 5, false)
	print("  crater rim at %.0f: ground %.0f; reads %d today, %d kept; off by %.1f, under %d; control off %.1f, under %d" % [cx, WorldTerrain.groundY(S, cx, 0.0), now[1], keep[1], _off(now, keep), keep[2], _off(now, bare), bare[2]])
	_row(_off(now, keep) <= 15.0 and keep[2] <= 1, "on a crater's rim no bit is more than 15 units off, or under for more than a frame")
	_row(_off(now, bare) > 15.0 or bare[2] > 1, "control: without the fall rule the rim is missed")
	print("DEBRIS GROUND CHECK: %d failed" % bad)
	quit(1 if bad > 0 else 0)


func _row(ok: bool, what: String) -> void:
	print(("  ok " if ok else "  FAIL ") + what)
	bad += 0 if ok else 1


## [bits, reads, the longest run of frames any bit spent under the ground]
func _run(S: SimState, x: float, every: int, rule: bool) -> Array:
	VfxDebris.every = every
	VfxDebris.fall_rule = rule
	var d := VfxDebris.new()
	d.reset(3)
	var all: Array = []
	for k in 120:
		var b := VfxDebris.Bit.new()
		b.kind = VfxDebris.CHUNK
		b.x = SimWrap.wrap(x + float(k - 60) * 9.0)
		b.y = WorldTerrain.groundY(S, b.x, 0.0) + 40.0 + float(k % 11) * 60.0
		b.vx = float((k % 7) - 3) * 140.0
		b.vy = float(k % 13) * 90.0
		b.grav = 1400.0
		b.life = 9.0
		all.append(b)
		d.bits.append(b)
	var run: Dictionary = {}
	var worst: int = 0
	for t in 240:
		d.step(S, 1.0 / 60.0)
		for b in all:
			run[b] = int(run.get(b, 0)) + 1 if b.y < WorldTerrain.groundY(S, b.x, b.z) - 1.0 else 0
			worst = maxi(worst, int(run[b]))
	VfxDebris.every = 1
	VfxDebris.fall_rule = true
	return [all, d.reads, worst]


func _off(a: Array, b: Array) -> float:
	var far: float = 0.0
	for k in a[0].size():
		var p = a[0][k]
		var q = b[0][k]
		far = maxf(far, maxf(absf(SimWrap.sdx(p.x, q.x)), absf(p.y - q.y)))
	return far
