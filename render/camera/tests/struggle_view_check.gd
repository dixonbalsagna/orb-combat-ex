extends SceneTree
## One view through the beam trial's struggle (the EP, 2026-11-28; docs/camera/pending/a3-struggle-view): with interrupts.json
## beamPlays.space.enabled on, a beam struggle (S.game.clash) opens no split, and an open split joins, eased (the sep never steps and never
## goes back up), both fighters on the screen once it is one view; after the struggle the ordinary rules split a pair that far apart again.
## With the trial off, or SplitRig.struggle_one_view off, the split opens as before (the staging proves the rows). The fighters are posed,
## the sim is not stepped (the struggle is a stand-in, as split_sweep's: A, D and mid).
##   godot --headless --path . --script res://render/camera/tests/struggle_view_check.gd
## Ends with `struggle_view_check: N checks passed` or a line per failure.

var VW: float = 1280.0   # (--size=WxH)
var VH: float = 720.0

var fails: int = 0
var checks: int = 0


class FakeClash:
	var A = null
	var D = null
	var mid: float = 0.5


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


func _pose(S: SimState, gap: float) -> void:
	var x0: float = 60000.0
	for k in range(2):
		var f = S.fighters[k]
		f.x = SimWrap.wrap(x0 + (gap if k == 1 else 0.0))
		f.y = WorldTerrain.groundY(S, f.x) + 400.0
		f.vx = 0.0
		f.vy = 0.0


func _rig(S: SimState, gap: float, on: bool) -> SplitRig:
	_pose(S, gap)
	var rig := SplitRig.new()
	rig.flash_reduced = true
	rig.struggle_one_view = on
	rig.reset(S, VW, VH)
	for _i in range(240):
		rig.step(S, VW, VH, [])
	return rig


func _on_screen(rig: SplitRig, S: SimState) -> bool:
	var cur: SplitFrame = rig.current()
	for k in range(2):
		if k == rig._brink_win:
			continue   # (the struggle's winner at the brink is off the edge by design)
		var f = S.fighters[k]
		var sp: Vector2 = cur.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
		if sp.x < 0.0 or sp.x > VW or sp.y < 0.0 or sp.y > VH:
			return false
	return true


func _initialize() -> void:
	for a_sz in OS.get_cmdline_user_args():
		if a_sz.begins_with("--size="):   # the screen the rig frames, WxH (1280x800: the Steam Deck); 1280x720 by default
			var wh: PackedStringArray = a_sz.substr(7).split("x")
			VW = float(wh[0])
			VH = float(wh[1])
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 3, {"p1": true, "p2": true}, {"intro": false, "horde": false})   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
	S.dt = SplitRig.DT
	var bp: Dictionary = DirBeamPlay.data()
	var had = bp.get("space", null)
	bp["space"] = {"enabled": true}
	var probe := SplitRig.new()
	_ok(probe._beam_trial_on(), "staging: the trial's switch reads on")

	# 1. split, then a struggle: the split joins, eased, and no split opens while it lasts; after it, the pair splits again
	var rig: SplitRig = _rig(S, 7000.0, true)
	_ok(rig.current().sep > 0.99, "staging: a pair 7,000 apart is split before the struggle (sep %.2f)" % rig.current().sep)
	var fc := FakeClash.new()
	fc.A = S.fighters[0]
	fc.D = S.fighters[1]
	S.game.clash = fc
	var prev: float = rig.current().sep
	var up: int = 0
	var worst_step: float = 0.0
	var joined_at: int = -1
	var off_after: int = 0
	var off_late: int = 0
	var wanted: int = 0
	for k in range(300):
		rig.step(S, VW, VH, [])
		var sp: float = rig.current().sep
		if sp > prev + 1e-6:
			up += 1
		worst_step = maxf(worst_step, absf(sp - prev))
		prev = sp
		if rig.split_wanted and k >= 30:
			wanted += 1
		if sp <= 0.001 and joined_at < 0:
			joined_at = k
		if joined_at >= 0 and not _on_screen(rig, S):
			off_after += 1
			if k > joined_at + 15:
				off_late += 1
	_ok(wanted == 0, "split, then a struggle: the split still wanted on %d ticks after the first half second (none)" % wanted)
	_ok(joined_at >= 0 and joined_at <= 120, "split, then a struggle: one view within 2 s (tick %d)" % joined_at)
	_ok(joined_at >= 6, "split, then a struggle: the join is eased, not a cut (one view at tick %d)" % joined_at)
	_ok(up == 0, "split, then a struggle: the sep went back up on %d ticks" % up)
	_ok(worst_step <= 0.12, "split, then a struggle: the sep stepped %.3f in a tick (the eased close)" % worst_step)
	# the drawn zoom comes out at the comfort rate (4% a tick), so from fight size to a view 7,000 wide the far fighter comes in from the edge a few ticks after the divider has gone
	_ok(off_after <= 15, "split, then a struggle: a fighter off the one view on %d ticks after the join (the comfort rate's catch-up: at most 15)" % off_after)
	_ok(off_late == 0, "split, then a struggle: a fighter off the one view on %d ticks after the catch-up" % off_late)
	S.game.clash = null
	var resplit: int = -1
	for k in range(360):
		rig.step(S, VW, VH, [])
		if rig.current().sep > 0.5 and resplit < 0:
			resplit = k
	_ok(resplit >= 0, "after the struggle: the ordinary rules split a pair 7,000 apart again (sep %.2f)" % rig.current().sep)
	print("struggle_view_check: joined in %d ticks, worst sep step %.3f, far fighter in from the edge %d ticks after the join, split again %d ticks after the struggle" % [joined_at, worst_step, off_after, resplit])

	# 2. one view, a struggle, the pair driven apart to 7,000: no split while it lasts
	for row in [["trial on", true, true], ["trial off", false, true], ["struggle_one_view off", true, false]]:
		bp["space"] = {"enabled": bool(row[1])}
		var r2: SplitRig = _rig(S, 800.0, bool(row[2]))
		_ok(r2.current().sep < 0.001, "%s: staging: a pair 800 apart is one view (sep %.2f)" % [row[0], r2.current().sep])
		var fc2 := FakeClash.new()
		fc2.A = S.fighters[0]
		fc2.D = S.fighters[1]
		S.game.clash = fc2
		var max_sep: float = 0.0
		for k in range(300):
			var g: float = 800.0 + 6200.0 * smoothstep(0.0, 1.0, float(k) / 180.0)
			S.fighters[1].x = SimWrap.wrap(60000.0 + g)
			S.fighters[1].y = WorldTerrain.groundY(S, S.fighters[1].x) + 400.0
			r2.step(S, VW, VH, [])
			max_sep = maxf(max_sep, r2.current().sep)
		S.game.clash = null
		if String(row[0]) == "trial on":
			_ok(max_sep < 0.001, "%s: a struggle driven 7,000 apart opened a split (sep %.2f)" % [row[0], max_sep])
			_ok(_on_screen(r2, S), "%s: both fighters on the one view at 7,000 apart" % row[0])
		else:
			_ok(max_sep > 0.5, "%s: the split opens as before (sep %.2f; else the trial-on row proves nothing)" % [row[0], max_sep])
	if had == null:
		bp.erase("space")
	else:
		bp["space"] = had
	SimCore.dispose(S)
	if fails == 0:
		print("struggle_view_check: %d checks passed" % checks)
	else:
		print("struggle_view_check: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)
