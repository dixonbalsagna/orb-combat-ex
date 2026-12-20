extends SceneTree
## reduced-pan-cap (docs/camera/pending/reduced-pan-cap): with Reduce flashing on, a launched body's chase pans and zooms no faster than
## CamParams.PAN_CAP_REDUCED, eased, and never loses a fighter. chase_rush_check's sends and chases, by a real pad through the rig as Orb's
## build sets it, each run with Reduce flashing on twice, the cap off and on:
##   - while a fighter is launched the pane's travel a tick stays at the cap, except while the cap eases down to it or gives way for a fighter;
##   - the step never changes by more than the cap's own ease allows on top of what the rig did without it (no jolt in or out);
##   - nobody is off his picture for longer than without the cap, no cut is added, and the cap does hold something back.
## At its peak it moves a picture no faster than the rig without it (plus TRAVEL_CATCH: it catches up what it held back), on screen as
## chase_rush_check reads it too (the step at the drawn zoom, and its change a tick, as a vector). And with Reduce flashing off, the picture
## is the one without the cap, tick for tick. The rows are chase_rush_check's, the arc off and the one-view share among them.
##   godot --headless --path . --script res://render/camera/tests/reduced_pan_cap_check.gd
var checks: int = 0
var fails: int = 0
var power: bool = false
var top: bool = false
var share: float = 0.7
var arc_off: bool = false


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL ", what)


var hub: SimInputHub
var held: Dictionary = {}
var sent: bool = false
var rig: SplitRig
var rec: Dictionary = {}
var prev: SplitFrame = null
var last: Array = [Vector2.ZERO, Vector2.ZERO]
var trail: Array = []
const JOLT: float = 0.03   # the cap may change the travel by this much a tick in all (the energy model's jolt limit in chase_rush_check), or by what the rig does without it
const JOLT_OWN: float = 1.01   # ... where the rig itself jolts past JOLT, within 1% of its own (a picture the cap still holds a hair zoomed in draws the rig's own sharp move that much bigger)


func _make(sd: int, fr: bool, cap: bool) -> SimState:
	hub = SimInputHub.new()
	held = {}
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["planet"] = 7
	su["touch"] = 2
	su["planetGen"] = 3
	if power:
		su["power"] = true
	if top:
		su["startTier"] = 4
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su.merged({"horde": false}))   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
	S.dt = SplitRig.DT
	S.fighters[1].ai = null
	S.fighters[0].ki = 100.0
	S.fighters[1].ki = 100.0
	S.fighters[1].hp = 100000.0
	hub.set_pad_has_right_stick(0, true)
	sent = false
	rig = SplitRig.new()
	rig.swing_view = true
	rig.peak_launch = true
	rig.launch_director = true
	rig.close_brawl = true
	rig.flat_mode = "wide"
	rig.flight_reveal = true
	rig.follow_through = true
	rig.readable = true
	rig.split_share = share
	rig.test_human_slot = 0
	rig.flash_reduced = fr
	rig.reduced_pan_cap = cap
	rig.reset(S, 1280.0, 720.0)
	prev = null
	last = [Vector2.ZERO, Vector2.ZERO]
	trail = []
	rec = {"step_l": 0.0, "step_l_at": "", "jolt": 0.0, "jolt_at": "", "off": [0, 0], "run": [0, 0], "cuts": 0, "launched_ticks": 0}
	return S


func _btn(name: String, down: bool) -> void:
	if down == held.has(name):
		return
	if down:
		held[name] = true
	else:
		held.erase(name)
	hub.pad_button(0, name, down)


func _step(S: SimState, watch: bool = true) -> void:
	hub.set_humans(S.fighters[0].ai == null, S.fighters[1].ai == null)
	hub.set_struggle(0, SimDir.inStruggle(S, S.fighters[0]))
	var it: SimIntent = hub.intent(0)
	var pausing: bool = S.pause.left > 0
	if SimCore.step(S, [it, SimIntent.new()]):
		hub.consumed()
	elif pausing:
		if S.pause.left > 0:
			hub.drop_edges()
		else:
			hub.resume()
	var ev: Array = S.out.fx.duplicate()
	for e in S.out.fx:
		if e.type == "launch_plan" and not sent and S.fighters[1].state == "launched":
			sent = true
	hub.on_events(S.out.fx)
	S.out.fx.clear()
	S.out.feed.clear()
	rig.step(S, 1280.0, 720.0, ev)
	var f: SplitFrame = rig.current()
	if watch:
		_read(S, f)
	prev = f.duplicate()


## Each shown pane's travel a tick, as the rig measures it (the step at its zoom plus half the zoom's change), and who is off his picture.
func _read(S: SimState, f: SplitFrame) -> void:
	var launched: bool = S.fighters[0].state == "launched" or S.fighters[1].state == "launched"
	if f.cut:
		rec.cuts = int(rec.cuts) + 1
	var row: Array = [S.tick, launched, rig.pan_cap_gave_now, f.cut]
	var ons: Array = [true, true]
	for i in range(2):
		var tr: float = -1.0
		var sv: Vector2 = Vector2.ZERO
		if prev != null and not f.cut and f.shows(i) and prev.shows(i):
			tr = rig._travel(Vector3(prev.cam_x[i], prev.cam_y[i], prev.cam_z[i]), Vector3(f.cam_x[i], f.cam_y[i], f.cam_z[i]))
			sv = Vector2(SimWrap.sdx(prev.cam_x[i], f.cam_x[i]) * f.cam_z[i] / 1280.0, (f.cam_y[i] - prev.cam_y[i]) * f.cam_z[i] / 1280.0)
		row.append(tr)
		row.append(sv)
		var F = S.fighters[i]
		var p: Vector2 = f.screen_pos(i, F.x, F.y + CamParams.CHEST, float(F.z))
		var on: bool = f.shows(i) and p.x >= 0.0 and p.x <= 1280.0 and p.y >= 0.0 and p.y <= 720.0
		if f.sep < 0.5:
			var p0: Vector2 = f.screen_pos(0, F.x, F.y + CamParams.CHEST, float(F.z))
			on = p0.x >= 0.0 and p0.x <= 1280.0 and p0.y >= 0.0 and p0.y <= 720.0
		ons[i] = on
		rec.run[i] = 0 if on else int(rec.run[i]) + 1
		rec.off[i] = maxi(int(rec.off[i]), int(rec.run[i]))
	row.append(ons[0])
	row.append(ons[1])
	trail.append(row)


func _toSend(S: SimState) -> bool:
	var A = S.fighters[0]
	var D = S.fighters[1]
	D.x = SimWrap.wrap(A.x + 58.0)
	D.y = A.y
	for k in range(5):
		_step(S, false)
	for tr in range(8):
		_btn("east", true)
		for k in range(70):
			_step(S, false)
			if DirBrawl._g(A, DirBrawl.CHG) == 2 or sent:
				break
		_btn("east", false)
		for k in range(40):
			_step(S, false)
			if sent:
				return D.state == "launched"
		D.x = SimWrap.wrap(A.x + 58.0)
		D.y = A.y
		D.state = "free"
	return false


## One run: the send, then `chain` chase taps `gap` apart after `wait`, then 180 ticks. Returns the run's record and its trail.
func _run(sd: int, wait: int, chain: int, gap: int, fr: bool, cap: bool) -> Dictionary:
	var S := _make(sd, fr, cap)
	if not _toSend(S):
		SimCore.dispose(S)
		return {}
	for k in range(wait):
		_step(S)
	for n in range(chain):
		_btn("west", true)
		_step(S)
		_btn("west", false)
		for k in range(gap):
			_step(S)
	for k in range(180):
		_step(S)
	var out: Dictionary = {"rec": rec.duplicate(true), "trail": trail.duplicate(true), "capped": rig.pan_cap_ticks, "gave": rig.pan_cap_gave}
	SimCore.dispose(S)
	return out


func _row(sd: int, wait: int, chain: int, gap: int) -> void:
	var name: String = "%sseed %d, %d after the send, %d taps, share %.1f%s" % [("energy model, top power, " if top else "energy model, base, ") if power else "", sd, wait, chain, share, " (arc off)" if arc_off else ""]
	var off_n: Dictionary = _run(sd, wait, chain, gap, false, false)
	var off_n_cap: Dictionary = _run(sd, wait, chain, gap, false, true)
	var red: Dictionary = _run(sd, wait, chain, gap, true, false)
	var cap: Dictionary = _run(sd, wait, chain, gap, true, true)
	if red.is_empty() or cap.is_empty() or off_n.is_empty() or off_n_cap.is_empty():
		print("%s: no send" % name)
		return
	# Reduce flashing off: the cap changes nothing.
	var same: bool = off_n.trail.size() == off_n_cap.trail.size()
	if same:
		for k in range(off_n.trail.size()):
			for i in range(2):
				if absf(float(off_n.trail[k][4 + 2 * i]) - float(off_n_cap.trail[k][4 + 2 * i])) > 1.0e-9 or (off_n.trail[k][5 + 2 * i] as Vector2).distance_to(off_n_cap.trail[k][5 + 2 * i] as Vector2) > 1.0e-9:
					same = false
	_ok(same and int(off_n_cap.capped) == 0, "%s: with Reduce flashing off the switch changed the picture" % name)
	# Reduce flashing on: the cap's limits.
	var worst_l: float = 0.0
	var worst_l_at: String = ""
	var worst_red_l: float = 0.0
	var jolt_cap: float = 0.0
	var jolt_red: float = 0.0
	var jolt_at: String = ""
	var over: int = 0
	var faster_ticks: int = 0
	var faster_at: String = ""
	var lt: Array = [-1.0, -1.0]
	var lr: Array = [-1.0, -1.0]
	var sc_step: Array = [0.0, 0.0]   # on screen, with the cap and without: the largest step and the largest change of it
	var sc_jolt: Array = [0.0, 0.0]
	var sc_at: String = ""
	var lv: Array = [null, null, null, null]
	for k in range(cap.trail.size()):
		var r: Array = cap.trail[k]
		var q: Array = red.trail[k] if k < red.trail.size() else r
		for i in range(2):
			var tr: float = float(r[4 + 2 * i])
			var trr: float = float(q[4 + 2 * i])
			for w in range(2):
				var src: Array = r if w == 0 else q
				var ok_w: bool = float(src[4 + 2 * i]) >= 0.0
				var v: Vector2 = src[5 + 2 * i]
				if ok_w:
					sc_step[w] = maxf(float(sc_step[w]), v.length())
					if lv[2 * w + i] != null:
						var jv: float = v.distance_to(lv[2 * w + i] as Vector2)
						if jv > float(sc_jolt[w]):
							sc_jolt[w] = jv
							if w == 0:
								sc_at = "tick %d pane %d" % [int(r[0]), i]
				lv[2 * w + i] = v if ok_w else null
			if bool(r[1]) and tr >= 0.0:
				worst_l = maxf(worst_l, tr)
				if tr > CamParams.PAN_CAP_REDUCED + 1.0e-4 and not bool(r[2]):
					over += 1
					if worst_l_at == "":
						worst_l_at = "tick %d pane %d: %.3f" % [int(r[0]), i, tr]
			if bool(q[1]) and trr >= 0.0:
				worst_red_l = maxf(worst_red_l, trr)
			if tr >= 0.0 and trr >= 0.0 and not bool(r[2]) and tr > maxf(trr, CamParams.PAN_CAP_REDUCED) + CamParams.TRAVEL_CATCH + 1.0e-4:
				faster_ticks += 1
				if faster_at == "":
					faster_at = "tick %d pane %d: %.3f against %.3f" % [int(r[0]), i, tr, trr]
			if tr >= 0.0 and float(lt[i]) >= 0.0:
				var j: float = absf(tr - float(lt[i]))
				if j > jolt_cap:
					jolt_cap = j
					jolt_at = "tick %d pane %d" % [int(r[0]), i]
			if trr >= 0.0 and float(lr[i]) >= 0.0:
				jolt_red = maxf(jolt_red, absf(trr - float(lr[i])))
			lt[i] = tr
			lr[i] = trr
	print("    on screen: step %.3f without, %.3f with; its change %.3f without, %.3f with (%s)" % [float(sc_step[1]), float(sc_step[0]), float(sc_jolt[1]), float(sc_jolt[0]), sc_at])
	print("%s: reduced, launched travel max %.3f without the cap, %.3f with (%d pane-ticks held, %d gave way, %d over the cap while easing down); travel change max %.3f without, %.3f with (%s); off his picture %s without, %s with; cuts %d without, %d with" % [name, worst_red_l, worst_l, int(cap.capped), int(cap.gave), over, jolt_red, jolt_cap, jolt_at, str(red.rec.off), str(cap.rec.off), int(red.rec.cuts), int(cap.rec.cuts)])
	var off_only: Array = []
	for k in range(mini(cap.trail.size(), red.trail.size())):
		for fi in range(2):
			if not bool(cap.trail[k][8 + fi]) and bool(red.trail[k][8 + fi]):
				off_only.append("%d:%d" % [int(cap.trail[k][0]), fi])
	if not off_only.is_empty():
		print("    off his picture with the cap only (tick:fighter): %s" % " ".join(PackedStringArray(off_only)))
	_ok(int(cap.rec.off[0]) <= maxi(int(red.rec.off[0]), 0) and int(cap.rec.off[1]) <= maxi(int(red.rec.off[1]), 0), "%s: the cap lost a fighter: off %s with it, %s without" % [name, str(cap.rec.off), str(red.rec.off)])
	_ok(int(cap.rec.cuts) <= int(red.rec.cuts), "%s: the cap added a cut (%d against %d)" % [name, int(cap.rec.cuts), int(red.rec.cuts)])
	# ... or, where the rig's travel sum jolts more with the cap but the picture on the screen does not (the change of its step on screen with the cap
	# no larger than without, within JOLT_OWN): Orb's state 2026-12-19, energy model, top power, seed 2: travel 0.093 against 0.086, on screen 0.094 both
	var screen_ok: bool = float(sc_jolt[0]) <= float(sc_jolt[1]) * JOLT_OWN + 1.0e-4
	_ok(jolt_cap <= maxf(jolt_red * JOLT_OWN, JOLT) + 1.0e-4 or screen_ok, "%s: a travel change of %.3f with the cap (%s) against %.3f without (allowed %.3f), on screen %.3f against %.3f" % [name, jolt_cap, jolt_at, jolt_red, maxf(jolt_red * JOLT_OWN, JOLT), float(sc_jolt[0]), float(sc_jolt[1])])
	_ok(worst_l <= worst_red_l + CamParams.TRAVEL_CATCH + 1.0e-4, "%s: at its peak the cap moved the picture faster (%.3f) than the rig without it (%.3f)" % [name, worst_l, worst_red_l])
	_ok(float(sc_step[0]) <= maxf(float(sc_step[1]), CamParams.PAN_CAP_REDUCED) + CamParams.TRAVEL_CATCH + 1.0e-4, "%s: on screen the cap stepped the picture %.3f against %.3f without" % [name, float(sc_step[0]), float(sc_step[1])])
	_ok(float(sc_jolt[0]) <= maxf(float(sc_jolt[1]) * JOLT_OWN, JOLT) + 1.0e-4, "%s: on screen a jolt of %.3f with the cap (%s) against %.3f without" % [name, float(sc_jolt[0]), sc_at, float(sc_jolt[1])])
	rows.append([name, worst_red_l, worst_l, int(cap.capped)])


var rows: Array = []


func _initialize() -> void:
	# The old opening (window 9b): World's opening band (planet.json touchClear 2400, touchReach 3100) moves where the fight starts, and
	# its sends and chases (planet 7, touch 2) were measured at the old place,
	# so this check runs on the opening it was written on, as parity's rows do (touchClear 0, the planets made so far forgotten). This process only.
	WorldPin.oldOpening()
	DirChaseTap.setForce(1)
	DirArc.setForce(1)
	for wait in [0, 8, 20]:
		_row(1, wait, 1, 2)
	share = 0.0
	_row(1, 8, 1, 2)
	share = 0.7
	_row(2, 0, 4, 55)
	if FileAccess.file_exists("res://data/fight/power.json"):
		power = true
		for blk in [[false, 1], [true, 1], [true, 0]]:   # (chase_rush_check's: base, top power, and top power with the arc off)
			top = blk[0]
			DirArc.setForce(blk[1])
			arc_off = blk[1] == 0
			for wait in [0, 8, 20]:
				_row(1, wait, 1, 2)
			share = 0.0
			_row(1, 8, 1, 2)
			share = 0.7
			_row(2, 0, 4, 35)
		arc_off = false
	DirChaseTap.setForce(-1)
	DirArc.setForce(-1)
	var held_any: int = 0
	var faster: int = 0
	for r in rows:
		held_any += int(r[3])
		if float(r[1]) > CamParams.PAN_CAP_REDUCED + 1.0e-4:
			faster += 1
	_ok(held_any > 0, "the cap never held a picture back in %d rows" % rows.size())
	print("rows %d: %d moved faster than the cap without it; the cap held %d pane-ticks back in all" % [rows.size(), faster, held_any])
	print("reduced_pan_cap_check: %d checks, %d failed" % [checks, fails] if fails > 0 else "reduced_pan_cap_check: %d checks passed" % checks)
	quit(1 if fails > 0 else 0)
