extends SceneTree
## A far beam struggle through the real game scene (the EP, 2026-11-29; docs/camera/pending/a3-struggle-view), headless, with the beam trial
## switched on for the run (interrupts.json beamPlays.space.enabled). P1 fires a stick beam at P2 from GAP apart; P2 fires back on the warning
## and lets go 15 ticks after it (as beam_trial_check's fire-back does); then both hold toward each other. Rows, for 3,000 and 1,500 apart:
##   - the struggle starts, and the split joins into one view, eased, within 45 ticks of its first tick
##   - from the first beam to the struggle's end no fighter is outside his own pane (or, in one view, the screen)
##   - from the join to the struggle's end the knot (VFX's drawn meeting point) is inside the one view on every tick
##   - the drawn zoom never changes faster than the transition's comfort rate
## Staging: with SplitRig.struggle_one_view off, 3,000 apart, the knot is in one view on under half the struggle (main's split, VFX's pictures).
##   godot --headless --path . --script res://render/camera/tests/struggle_far_check.gd
## Ends with `struggle_far_check: N checks passed` or a line per failure.
var VW: float = 1280.0   # the screen the rig frames (--size=WxH)
var VH: float = 720.0

const DT: float = 1.0 / 60.0
const T_FIRE: int = 60
const T_END: int = 460

var fails: int = 0
var checks: int = 0
var main: Node
var vpn: SubViewport
var warn_at: int = -1
var in_clash: bool = false


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	# The old opening (window 9b): World's opening band (planet.json touchClear 2400, touchReach 3100) moves where the fight starts, and
	# its 3,000-apart struggle was staged at the old place; at the new one a hill stands between the pair and P1's beam carves it before any fire-back,
	# so this check runs on the opening it was written on, as parity's rows do (touchClear 0, the planets made so far forgotten). This process only.
	WorldPin.oldOpening()
	for a_sz in OS.get_cmdline_user_args():
		if a_sz.begins_with("--size="):   # the screen the rig frames, WxH (1280x800: the Steam Deck); 1280x720 by default
			var wh: PackedStringArray = a_sz.substr(7).split("x")
			VW = float(wh[0])
			VH = float(wh[1])
	vpn = SubViewport.new()
	vpn.size = Vector2i(int(VW), int(VH))
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	_all.call_deferred()


func _beam(S: SimState, f, o, t: int, holdT: int) -> SimIntent:
	var a := SimIntent.new()
	a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
	a.rsMask = DirStick.RB
	a.stanceMask = DirStick.RB
	a.rsAim = DirBeamSpace.sectorTo(S, f, o)
	if t == 0:
		a.rsStart = true
		a.rsHeld = true
	elif t < holdT:
		a.rsHeld = true
	elif t == holdT:
		a.rsRelease = true
	else:
		a = SimIntent.new()
	return a


func _toward(f, o) -> SimIntent:
	var a := SimIntent.new()
	a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
	a.rsHeld = true
	return a


## Fighter k drawn inside the screen, in pane k's part of it while the screen is split.
func _in_pane(fr: SplitFrame, k: int, f) -> bool:
	var i: int = k if fr.sep > 0.001 else 0
	if fr.sep > 0.001 and not fr.shows(i):
		i = 1 - i
	var p: Vector2 = fr.screen_pos(i, f.x, f.y + CamParams.CHEST, float(f.z))
	if p.x < 0.0 or p.x > fr.vw or p.y < 0.0 or p.y > fr.vh:
		return false
	if fr.sep > 0.001 and fr.shows(0) and fr.shows(1):
		var side: float = (p - fr.c).dot(fr.n)
		return side <= 0.0 if i == 0 else side > 0.0
	return true


func _all() -> void:
	var sp: Dictionary = DirBeamSpace.cfg()
	var had: bool = bool(sp.get("enabled", false))
	sp["enabled"] = true
	var r3: Dictionary = await _run(3000.0, true)
	var r15: Dictionary = await _run(1500.0, true)
	var r3off: Dictionary = await _run(3000.0, false)
	sp["enabled"] = had
	for r in [r3, r15]:
		var g: String = "%d apart" % int(r.gap)
		_ok(int(r.cl) > 60, "%s: the fire-back starts a struggle (%d ticks)" % [g, int(r.cl)])
		_ok(int(r.join) >= 0 and int(r.join) <= 45, "%s: one view %d ticks after the struggle began (eased, at most 45)" % [g, int(r.join)])
		_ok(int(r.lost) == 0, "%s: a fighter outside his pane on %d ticks from the first beam to the struggle's end (none)" % [g, int(r.lost)])
		_ok(int(r.knot_out) == 0, "%s: the knot outside the one view on %d ticks from the join to the struggle's end (none)" % [g, int(r.knot_out)])
		_ok(float(r.zstep) <= CamParams.ZOOM_RATE_TRANS * DT + 1.0e-6, "%s: the drawn zoom stepped %.4f in a tick (comfort limit %.4f)" % [g, float(r.zstep), CamParams.ZOOM_RATE_TRANS * DT])
	_ok(int(r3off.cl) > 60 and int(r3off.knot_in) * 2 < int(r3off.cl), "staging, the park off at 3,000 apart: the knot in one view on %d of %d struggle ticks (under half: the far struggle the park is for)" % [int(r3off.knot_in), int(r3off.cl)])
	print("struggle_far_check: 3,000 apart one view %d ticks in, 1,500 apart %d; park off at 3,000: knot in one view %d of %d ticks, a fighter outside his pane on %d" % [int(r3.join), int(r15.join), int(r3off.knot_in), int(r3off.cl), int(r3off.lost)])
	if fails == 0:
		print("struggle_far_check: %d checks passed" % checks)
	else:
		print("struggle_far_check: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _run(gap: float, on: bool) -> Dictionary:
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	await process_frame
	var sv := SplitView.new()
	main.split_view = sv
	main.add_child(sv)
	main._sync_split_options()
	sv.attach(main)
	main.host.vfx.auto_quality = false
	main.start_match(12345, {"p1": false, "p2": false}, {"v2": [true, true], "horde": false})   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
	main.started = true
	var host: SimHost = main.host
	host.vfx.force_reduced = true
	main.ui_hud.opts["reduce_flashing"] = true
	host.release_all()
	var rig: SplitRig = main.split_rig
	rig.struggle_one_view = on
	var hold_a: int = int(DirBeamMove.cfg().stageTicks[1]) + 2
	warn_at = -1
	in_clash = false
	var cb := func(evs: Array, _lines: Array):
		for e in evs:
			if e.type == "cue" and str(e.kind) == "beam_coming" and int(e.actor) == 1 and warn_at < 0:
				warn_at = host.ticks
			elif e.type == "cue" and str(e.kind) == "beam_meet":
				in_clash = true
	host.drained.connect(cb)
	var r: Dictionary = {"gap": gap, "cl": 0, "join": -1, "lost": 0, "knot_out": 0, "knot_in": 0, "zstep": 0.0}
	var d_t0: int = -1
	var rel: int = -1
	var first_cl: int = -1
	var joined: bool = false
	var prev_z: float = -1.0
	var fired: bool = false
	var guard: int = 0
	while host.ticks <= T_END and guard < (T_END + 10) * 4:
		var S: SimState = host.S
		var A = S.fighters[0]
		var D = S.fighters[1]
		var t: int = host.ticks
		var ins: Array = [SimIntent.new(), SimIntent.new()]
		if t < T_FIRE:
			for f in S.fighters:
				f.ai = null
				f.act.v2 = true
				f.hp = 100000.0
				f.ki = 100.0
				f.vx = 0.0
				f.vy = 0.0
			if t >= 2:
				A.y = WorldTerrain.groundY(S, A.x, A.z) + 600.0
				D.x = SimWrap.wrap(A.x + gap)
				D.y = A.y
		else:
			ins[0] = _toward(A, D) if in_clash else _beam(S, A, D, t - T_FIRE, hold_a)
			if in_clash:
				ins[1] = _toward(D, A)
			elif warn_at >= 0:
				if d_t0 < 0:
					d_t0 = t
				if rel < 0 and t - d_t0 >= 15 and DirBeamMove.stage(D) >= 1:
					rel = t - d_t0
				ins[1] = _beam(S, D, A, t - d_t0, rel if rel >= 0 else 1 << 20)
		host.film_in = ins
		var before: int = host.ticks
		main.frame(DT)
		guard += 1
		if host.ticks == before:
			continue
		var fr: SplitFrame = rig.current()
		var c = host.S.game.clash
		if host.S.beams.size() > 0:
			fired = true
		if prev_z > 0.0 and not fr.cut and fr.sep < 0.999:
			r.zstep = maxf(float(r.zstep), absf(log(fr.cam_z[0] / prev_z)))
		prev_z = fr.cam_z[0]
		var struggle_over: bool = first_cl >= 0 and c == null
		if fired and not struggle_over:
			for k in range(2):
				if not _in_pane(fr, k, host.S.fighters[k]):
					r.lost = int(r.lost) + 1
					break
		if c != null and c.get("mid") != null:
			r.cl = int(r.cl) + 1
			if first_cl < 0:
				first_cl = host.ticks
			var dm: float = host.vfx.struggle_trial.drawn_mid(float(c.mid)) if host.vfx.struggle_enabled else float(c.mid)
			var kp: Vector2 = fr.screen_pos(0, c.A.x + SimWrap.sdx(c.A.x, c.D.x) * dm, c.A.y + 38.0 + (c.D.y - c.A.y) * dm, c.A.z + (c.D.z - c.A.z) * dm)
			var kin: bool = fr.sep < 0.001 and kp.x >= 0.0 and kp.x <= fr.vw and kp.y >= 0.0 and kp.y <= fr.vh
			if kin:
				r.knot_in = int(r.knot_in) + 1
			if fr.sep < 0.001 and not joined:
				joined = true
				r.join = host.ticks - first_cl
			if joined and not kin:
				r.knot_out = int(r.knot_out) + 1
	host.drained.disconnect(cb)
	vpn.remove_child(main)
	main.queue_free()
	await process_frame
	return r
