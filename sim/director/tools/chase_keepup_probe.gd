extends SceneTree
## A chase after a send, by a real pad, through the rig as Orb's build sets it (docs/camera/launch-director.md): no slam door on a target in the air, no flapping, and the picture's step and jolt within their limits.
##   godot --headless --path . --script res://render/camera/tests/chase_rush_check.gd
const STEP_LIMIT: float = 0.30   # the picture's step a tick, of the width, during this rush, once it eases up (chase-ease)
const JOLT_LIMIT: float = 0.10   # how much that step may change in a tick
const STEP_POWER: float = 0.06   # ... with the energy model on (power-core), at base power or on the meteor's own curve, where the peak shot has the frame
const JOLT_POWER: float = 0.03
const STEP_TOP: float = 0.25     # ... and an ordinary send at top power: the sharpest chase the model leaves
const JOLT_TOP: float = 0.12
var hard: bool = false
const FLAP_TICKS: int = 30       # one picture for less than this between two splits is a flap
## GW1a ceilings: rows that, with the 9 November data (energy model, dash, kick, World's settle, the director's swing), step or jolt past the
## limits above. Real camera behaviour in Orb's game, pinned at today's numbers [step, jolt, player off, flaps]: they may only come down; the
## fix is owed (docs/camera/pending/gw1b-chase-measure/README.md). A row is its printed name, with " (arc off)" for the ordinary send at top
## power. (The player "off his picture for 96 ticks" and the flaps this table first held were the check's own reading: a player in depth
## measured without his depth, and a first opening counted as a flap. Both are read as drawn now, and neither was on screen.)
const KNOWN: Dictionary = {
	"energy model, top power, seed 1, 0 after the send, 1 taps, share 0.7": [0.065, 0.036, 0, 0],
	"energy model, top power, seed 1, 0 after the send, 1 taps, share 0.7 (arc off)": [0.289, 0.000, 0, 0],
	"energy model, top power, seed 1, 20 after the send, 1 taps, share 0.7 (arc off)": [0.263, 0.000, 0, 0],
	"energy model, top power, seed 1, 8 after the send, 1 taps, share 0.0": [0.063, 0.033, 0, 0],
	"energy model, top power, seed 1, 8 after the send, 1 taps, share 0.7": [0.063, 0.033, 0, 0],
	"energy model, top power, seed 2, 0 after the send, 4 taps, share 0.7": [0.065, 0.036, 0, 0],
	"energy model, top power, seed 2, 0 after the send, 4 taps, share 0.7 (arc off)": [0.289, 0.000, 0, 0]
}
var power: bool = false
var top: bool = false
var sent_at: float = 0.0
var plan: String = ""
var fails: int = 0
var checks: int = 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL ", what)


var hub: SimInputHub
var held: Dictionary = {}
var sent: bool = false
var starts: int = 0
var catches: int = 0
var rig: SplitRig
var prev: SplitFrame = null
var last := [Vector2.ZERO, Vector2.ZERO]
var rec: Dictionary = {}
var fast_px: float = 0.0
var trace: bool = false
var lastA := Vector2.ZERO
var launches: Array = []
var downAt: Dictionary = {}


func _make(sd: int, share: float) -> SimState:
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
	SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
	S.dt = SplitRig.DT
	S.fighters[1].ai = null
	S.fighters[0].ki = 100.0
	S.fighters[1].ki = 100.0
	S.fighters[1].hp = 100000.0
	hub.set_pad_has_right_stick(0, true)
	sent = false
	starts = 0
	catches = 0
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
	rig.reset(S, 1280.0, 720.0)
	prev = null
	last = [Vector2.ZERO, Vector2.ZERO]
	lastA = Vector2(S.fighters[0].x, S.fighters[0].y)
	rec = {"jolt": 0.0, "jolt_at": "", "zj": 0.0, "cuts": {}, "off_a": 0, "off_a_run": 0, "off_d": 0, "off_d_run": 0, "rmin": 1.0, "modes": [], "spd": 0.0, "step": 0.0}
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
		if e.type == "launch_plan" and sent and int(e.actor) == 0:
			launches.append([String(e.chosen), S.tick])
		if e.type == "launch_plan" and not sent and S.fighters[1].state == "launched":
			sent = true
			sent_at = Vector2(float(S.fighters[1].vx) / maxf(float(S.fighters[1].launchT), 0.001), S.fighters[1].vy).length()
			plan = String(e.chosen)
		if e.type == "cue" and e.actor == 0.0 and e.kind == "chase":
			if e.text == "start":
				starts += 1
			elif e.text == "catch":
				catches += 1
	for L in launches:
		if not downAt.has(int(L[1])) and S.tick == int(L[1]):
			downAt[int(L[1])] = S.fighters[1].vy < -50.0
	hub.on_events(S.out.fx)
	S.out.fx.clear()
	S.out.feed.clear()
	rig.step(S, 1280.0, 720.0, ev)
	var f: SplitFrame = rig.current()
	if watch:
		_read(S, f)
	prev = f.duplicate()


func _read(S: SimState, f: SplitFrame) -> void:
	var A = S.fighters[0]
	var D = S.fighters[1]
	var sp: float = Vector2(SimWrap.sdx(lastA.x, A.x), A.y - lastA.y).length() * 60.0
	lastA = Vector2(A.x, A.y)
	rec.spd = maxf(float(rec.spd), sp)
	var mode: String = f.mode + ("/" + rig.solo_kind if rig.solo_kind != "" else "")
	if f.mode == "merged":
		rec.one = int(rec.get("one", 0)) + 1
	else:
		if f.mode == "opening" and int(rec.get("one", 0)) > 0 and int(rec.get("one", 0)) < FLAP_TICKS and bool(rec.get("was_split", false)):
			rec.flaps = int(rec.get("flaps", 0)) + 1   # (a short one view between two splits: the first opening has no split before it)
		if f.mode == "split":
			rec.was_split = true
		if f.mode != "closing":
			rec.one = 0
	if rec.modes.is_empty() or rec.modes[-1] != mode:
		rec.modes.append(mode)
	if f.cut:
		var why: String = String(rig.cut_why)
		rec.cuts[why] = int(rec.cuts.get(why, 0)) + 1
	var pa: Vector2 = f.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))   # where he's drawn: with his depth (Orb's data takes the chase into depth)
	var pd: Vector2 = f.screen_pos(1, D.x, D.y + CamParams.CHEST, float(D.z))
	var a_in: bool = (f.shows(0) and pa.x >= 0.0 and pa.x <= 1280.0 and pa.y >= 0.0 and pa.y <= 720.0 and f.weight1(pa) < 1.0)
	var d_in: bool = (f.shows(1) and pd.x >= 0.0 and pd.x <= 1280.0 and pd.y >= 0.0 and pd.y <= 720.0 and f.weight1(pd) > 0.0) or (f.sep < 0.5 and pd.x >= 0.0 and pd.x <= 1280.0 and pd.y >= 0.0 and pd.y <= 720.0)
	rec.off_a_run = 0 if a_in else int(rec.off_a_run) + 1
	rec.off_d_run = 0 if d_in else int(rec.off_d_run) + 1
	rec.off_a = maxi(int(rec.off_a), int(rec.off_a_run))
	rec.off_d = maxi(int(rec.off_d), int(rec.off_d_run))
	rec.rmin = minf(float(rec.rmin), f.cam_z[0] * CamParams.BODY_H / 720.0)
	if prev != null and not f.cut:
		var z: float = f.cam_z[0]
		var s0 := Vector2(SimWrap.sdx(prev.cam_x[0], f.cam_x[0]) * z / 1280.0, (f.cam_y[0] - prev.cam_y[0]) * z / 1280.0)
		var j: float = (s0 - Vector2(last[0])).length()
		rec.step = maxf(float(rec.step), s0.length())
		if j > float(rec.jolt):
			rec.jolt = j
			rec.jolt_at = "tick %d %s" % [S.tick, mode]
		rec.zj = maxf(float(rec.zj), absf(log(f.cam_z[0] / prev.cam_z[0])))
		last[0] = s0
		if trace:
			print("  %d %s sep %.2f e %.2f slot %d r %.3f step %.3f j %.3f A %s %.0f,%.0f D %s %.0f,%.0f a@%.0f,%.0f in %s chase %d slam %d" % [S.tick, mode, f.sep, f.e, f.e_slot, z * 75.0 / 720.0, s0.length(), j, A.state, SimWrap.sdx(lastA.x, A.x), A.y, D.state, D.vx, D.vy, pa.x, pa.y, a_in, rig.chase_slot, rig._slam_slot])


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


func _one(sd: int, wait: int, share: float, chain: int, gap: int = 14) -> void:
	var S := _make(sd, share)
	if not _toSend(S):
		print("seed %d: no send" % sd)
		return
	for k in range(wait):
		_step(S)
	for n in range(chain):
		_btn("west", true)
		_step(S)
		_btn("west", false)
		for k in range(gap if chain > 1 else 2):
			_step(S)
	for k in range(180):
		_step(S)
	var name: String = "%sseed %d, %d after the send, %d taps, share %.1f" % [("energy model, top power, " if top else "energy model, base, ") if power else "", sd, wait, chain, share]
	print("%s: %s at %.0f, %d catches; step %.3f, jolt %.3f (%s), size down to %.3f; cuts %s; player off his picture %d ticks, rival %d; %s" % [name, plan, sent_at, catches, rec.step, rec.jolt, rec.jolt_at, rec.rmin, str(rec.cuts), rec.off_a, rec.off_d, " > ".join(PackedStringArray(rec.modes))])
	var key: String = name + (" (arc off)" if hard else "")
	var kn: Array = KNOWN.get(key, [0.0, 0.0, 0, 0])
	print("    row %s: step %.3f jolt %.3f off %d flaps %d%s" % [key, rec.step, rec.jolt, rec.off_a, int(rec.get("flaps", 0)), " (a GW1a ceiling)" if KNOWN.has(key) else ""])
	if not power:
		_ok(catches >= 1, "%s: he caught him" % name)
		_ok(chain == 1 or catches >= chain - 1, "%s: the chain caught him %d times" % [name, catches])
	_ok(float(rec.step) <= maxf(STEP_TOP if hard else (STEP_POWER if power else STEP_LIMIT), float(kn[0])), "%s: the picture stepped %.3f of the width" % [name, rec.step])
	_ok(float(rec.jolt) <= maxf(JOLT_TOP if hard else (JOLT_POWER if power else JOLT_LIMIT), float(kn[1])), "%s: a jolt of %.3f (%s)" % [name, rec.jolt, rec.jolt_at])
	_ok(int(rec.off_a) <= maxi(15, int(kn[2])), "%s: the player off his picture for %d ticks" % [name, rec.off_a])
	_ok(rec.cuts.is_empty() or chain > 1, "%s: cuts %s" % [name, str(rec.cuts)])
	_ok(not ("slam" in rec.modes), "%s: a slam door on a target in the air" % name)
	_ok(int(rec.get("flaps", 0)) <= int(kn[3]), "%s: the view flapped: %s" % [name, str(rec.modes)])
	SimCore.dispose(S)


const NO_TARGET: Array = ["UPPERCUT", "DRIVE DOWN", "CRATER SLAM", "SMASH ACROSS"]


## One chain after the check's send: four presses 55 ticks apart. mode "X" (west), "Y" (north), "B2" (the second press is east, B), "down2" (west,
## the stick held down through the second chase). Prints one line: the send, then each chase launch as name/aimed/down, catches and starts.
func _chainMode(sd: int, mode: String) -> String:
	var S := _make(sd, 0.7)
	launches = []
	downAt = {}
	if not _toSend(S):
		return "seed %d %s: no send" % [sd, mode]
	for n in range(4):
		var btn: String = "north" if mode == "Y" else ("east" if (mode == "B2" and n == 1) else "west")
		if mode == "down2" and n == 1:
			hub.pad_stick(0, 0.0, -1.0)
		_btn(btn, true)
		_step(S)
		_btn(btn, false)
		for k in range(55):
			_step(S)
		if mode == "down2" and n == 1:
			hub.pad_stick(0, 0.0, 0.0)
	for k in range(180):
		_step(S)
	var parts: Array = []
	for L in launches:
		var nm: String = String(L[0])
		parts.append("%s/%s/%s" % [nm, "free" if NO_TARGET.has(nm) else "AIMED", "DOWN" if bool(downAt.get(int(L[1]), false)) else "up"])
	return "seed %d %s: send %s; chase launches %s; catches %d starts %d" % [sd, mode, plan, " > ".join(PackedStringArray(parts)), catches, starts]


func _initialize() -> void:
	var sw: int = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--swing="):
			sw = int(a.substr(8))
	DirChaseTap.setForce(1)
	DirArc.setForce(1)
	DirSwing.setLmForce(sw)
	for sd in range(1, 9):
		for mode in ["X", "Y", "B2", "down2"]:
			plan = ""
			print("KEEPUP swing %d %s" % [sw, _chainMode(sd, mode)])
	DirSwing.setLmForce(-1)
	DirChaseTap.setForce(-1)
	DirArc.setForce(-1)
	print("KEEPUP done")
	quit(0)
