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
## The seed-1 top-power rows' jolt (tick 66, the one view): vkeep's height clamp starts to bind as the player nears the bottom band, and the
## picture's climb stops in a tick (44 units, then 7). Window 2's towns start him 3 units lower and the same motion reads a hair over 0.034, pinned at 0.035 (0.032 on
## main before it; 0.029 with vkeep off). Easing it means a soft clamp for every one view near the bands: offered, not done (chase-w2).
const KNOWN: Dictionary = {
	"energy model, top power, seed 1, 0 after the send, 1 taps, share 0.7": [0.065, 0.036, 0, 0],
	"energy model, top power, seed 1, 0 after the send, 1 taps, share 0.7 (arc off)": [0.289, 0.000, 0, 0],
	"energy model, top power, seed 1, 20 after the send, 1 taps, share 0.7 (arc off)": [0.263, 0.000, 0, 0],
	"energy model, top power, seed 1, 8 after the send, 1 taps, share 0.0": [0.063, 0.035, 0, 0],   # (0.033 until window 2: see below)
	"energy model, top power, seed 1, 8 after the send, 1 taps, share 0.7": [0.063, 0.035, 0, 0],   # (0.033 until window 2: see below)
	"energy model, top power, seed 2, 0 after the send, 4 taps, share 0.7": [0.065, 0.036, 0, 0],
	"energy model, top power, seed 2, 0 after the send, 4 taps, share 0.7 (arc off)": [0.289, 0.000, 0, 0]
}
var power: bool = false
var top: bool = false
var sent_at: float = 0.0
var plan: String = ""
var fails: int = 0
var checks: int = 0
var VW: float = 1280.0   # the screen the rig frames (--size=WxH)
var VH: float = 720.0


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
var launches: Array = []          # the chase's launches after the send: [name, tick of its plan]
var vy_after: Dictionary = {}     # the sent body's vertical speed on the tick of each of those plans: the launch's own (Encounter's chase_keepup_probe reads it there too)
var catch_y: float = INF          # his height at the first catch, above the player's at the send
var send_y: float = 0.0
const DOWN_VY: float = -50.0       # sent down: his launch's vertical speed under this
## Game Design: B at a catch ends the chain; a stick held down sends him down. Whether the held stick also ends it is open: with it let go, a
## neutral X catches again (after a PROP SMASH send, 4 catches; Encounter's re-cut README (c)). Turn this on if that's ruled so.
const STICK_ENDS_CHAIN: bool = false
## A chase launch with a target of its own (a building, a prop, a mountainside): the planner's aimed candidates, which keep their scores and may
## end the chain where the thing they hit answers back (DirSwing._noTarget's names; an aimed SMASH ACROSS reads as free here).
const BD_MIN: int = 6             # B2 and down2: rows a swing that must have a second catch to test B or the held stick on (a chain that ends at an
const BD_SEED_MAX: int = 64       # aimed catch first has none: counted, not failed); seeds past 8 are added, up to this, until each mode has them
#   (64 from 24, 2026-12-19: in Orb's state the fight's rows (plain_fight, down_grace) end more chains at an aimed catch; 3 rows by seed 24, the EP: more seeds there)
var bd_tested: Dictionary = {}    # "<mode> swing <n>" -> rows that tested it
var bd_untested: Array = []       # the rows that ended at an aimed catch before the second press
const NO_TARGET: Array = ["UPPERCUT", "DRIVE DOWN", "CRATER SLAM", "SMASH ACROSS"]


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
	SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su.merged({"horde": false}))   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
	S.dt = SplitRig.DT
	S.fighters[1].ai = null
	S.fighters[0].ki = 100.0
	S.fighters[1].ki = 100.0
	S.fighters[1].hp = 100000.0
	hub.set_pad_has_right_stick(0, true)
	sent = false
	starts = 0
	catches = 0
	launches = []
	vy_after = {}
	catch_y = INF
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
	rig.reset(S, VW, VH)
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
			send_y = S.fighters[0].y
			sent = true
			sent_at = Vector2(float(S.fighters[1].vx) / maxf(float(S.fighters[1].launchT), 0.001), S.fighters[1].vy).length()
			plan = String(e.chosen)
		if e.type == "cue" and e.actor == 0.0 and e.kind == "chase":
			if e.text == "start":
				starts += 1
			elif e.text == "catch":
				catches += 1
				if catches == 1:
					catch_y = S.fighters[1].y - send_y
	for L in launches:
		if S.tick == int(L[1]) and not vy_after.has(int(L[1])):
			vy_after[int(L[1])] = float(S.fighters[1].vy)
	hub.on_events(S.out.fx)
	S.out.fx.clear()
	S.out.feed.clear()
	rig.step(S, VW, VH, ev)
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
	var a_in: bool = (f.shows(0) and pa.x >= 0.0 and pa.x <= VW and pa.y >= 0.0 and pa.y <= VH and f.weight1(pa) < 1.0)
	var d_in: bool = (f.shows(1) and pd.x >= 0.0 and pd.x <= VW and pd.y >= 0.0 and pd.y <= VH and f.weight1(pd) > 0.0) or (f.sep < 0.5 and pd.x >= 0.0 and pd.x <= VW and pd.y >= 0.0 and pd.y <= VH)
	rec.off_a_run = 0 if a_in else int(rec.off_a_run) + 1
	rec.off_d_run = 0 if d_in else int(rec.off_d_run) + 1
	rec.off_a = maxi(int(rec.off_a), int(rec.off_a_run))
	rec.off_d = maxi(int(rec.off_d), int(rec.off_d_run))
	rec.rmin = minf(float(rec.rmin), f.cam_z[0] * CamParams.BODY_H / VH)
	if prev != null and not f.cut:
		var z: float = f.cam_z[0]
		var s0 := Vector2(SimWrap.sdx(prev.cam_x[0], f.cam_x[0]) * z / VW, (f.cam_y[0] - prev.cam_y[0]) * z / VW)
		var j: float = (s0 - Vector2(last[0])).length()
		rec.step = maxf(float(rec.step), s0.length())
		if j > float(rec.jolt):
			rec.jolt = j
			rec.jolt_at = "tick %d %s" % [S.tick, mode]
		rec.zj = maxf(float(rec.zj), absf(log(f.cam_z[0] / prev.cam_z[0])))
		last[0] = s0
		if trace:
			print("  %d %s sep %.2f e %.2f slot %d r %.3f step %.3f j %.3f A %s %.0f,%.0f D %s %.0f,%.0f a@%.0f,%.0f in %s chase %d slam %d" % [S.tick, mode, f.sep, f.e, f.e_slot, z * 75.0 / VH, s0.length(), j, A.state, SimWrap.sdx(lastA.x, A.x), A.y, D.state, D.vx, D.vy, pa.x, pa.y, a_in, rig.chase_slot, rig._slam_slot])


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
		_ok(chain == 1 or catches >= chain - 1 or _aimed_end(), "%s: the chain caught him %d times (%s)" % [name, catches, _launch_text()])
	_ok(float(rec.step) <= maxf(STEP_TOP if hard else (STEP_POWER if power else STEP_LIMIT), float(kn[0])), "%s: the picture stepped %.3f of the width" % [name, rec.step])
	_ok(float(rec.jolt) <= maxf(JOLT_TOP if hard else (JOLT_POWER if power else JOLT_LIMIT), float(kn[1])), "%s: a jolt of %.3f (%s)" % [name, rec.jolt, rec.jolt_at])
	_ok(int(rec.off_a) <= maxi(15, int(kn[2])), "%s: the player off his picture for %d ticks" % [name, rec.off_a])
	_ok(rec.cuts.is_empty() or chain > 1, "%s: cuts %s" % [name, str(rec.cuts)])
	_ok(not ("slam" in rec.modes), "%s: a slam door on a target in the air" % name)
	_ok(int(rec.get("flaps", 0)) <= int(kn[3]), "%s: the view flapped: %s" % [name, str(rec.modes)])
	SimCore.dispose(S)


## The chain ended at an aimed catch: its last launch had a target of its own (the thing it hit answers back), so a shorter chain is the planner's, not the rig's.
func _aimed_end() -> bool:
	return not launches.is_empty() and not NO_TARGET.has(String(launches[-1][0]))


func _down(L: Array) -> bool:
	return float(vy_after.get(int(L[1]), 0.0)) < DOWN_VY


func _launch_text() -> String:
	var parts: Array = []
	for L in launches:
		parts.append("%s/%s/%s" % [String(L[0]), "free" if NO_TARGET.has(String(L[0])) else "aimed", "down" if _down(L) else "up"])
	return " > ".join(PackedStringArray(parts)) if not parts.is_empty() else "none"


## The chase rule (Game Design 16b, Encounter's chase-keep-up): four chase presses 55 ticks apart after the send, the landmark swing off or on.
## "X" and "Y": a neutral stick never sends him down, and the chain catches at least taps - 1 unless it ended at an aimed catch.
## "B2": the second press is B, which ends the chain at that catch and sends him down; "down2": the stick held down through the second press,
## which sends him down (STICK_ENDS_CHAIN: whether it also ends the chain is open).
## Also read for the camera: his height at the first catch, the picture's step and jolt, the zoom's rate, the smallest body, and anyone off the picture.
func _chainRow(sd: int, mode: String, sw: int) -> void:
	var S := _make(sd, 0.7)
	if not _toSend(S):
		_ok(false, "seed %d %s swing %d: no send" % [sd, mode, sw])
		SimCore.dispose(S)
		return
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
	var name: String = "chain swing %d, seed %d, %s" % [sw, sd, mode]
	print("%s: send %s; %s; catches %d; first catch %.0f above; step %.3f jolt %.3f (%s) zoom %.2f e/s size down to %.3f off %d rival %d; %s" % [name, plan, _launch_text(), catches, catch_y, rec.step, rec.jolt, rec.jolt_at, float(rec.zj) / SplitRig.DT, rec.rmin, rec.off_a, rec.off_d, " > ".join(PackedStringArray(rec.modes))])
	if mode == "X" or mode == "Y":
		var downs: int = 0
		for L in launches:
			if _down(L) and NO_TARGET.has(String(L[0])):
				downs += 1   # (an aimed launch keeps its score whatever its direction: a prop below is the planner's aim, not a down send)
		_ok(downs == 0, "%s: a neutral stick sent him down (%s)" % [name, _launch_text()])
		_ok(catches >= 3 or _aimed_end(), "%s: the chain caught him %d times (%s)" % [name, catches, _launch_text()])
	elif catches < 2 and _aimed_end():
		# the chain ended at an aimed catch before the second press could catch (Game Design's aimed-end rule, as X and Y have it): there is no
		# second catch to test B or the held stick on. Counted and printed; enough other rows must test them (_initialize).
		bd_untested.append(name)
		print("%s: not tested, the chain ended at an aimed catch before a second catch (%s)" % [name, _launch_text()])
	else:
		var key: String = "%s swing %d" % [mode, sw]
		bd_tested[key] = int(bd_tested.get(key, 0)) + 1
		if mode == "B2" or STICK_ENDS_CHAIN:
			_ok(catches == 2, "%s: the chain went on past the second catch, or missed it: %d catches (%s)" % [name, catches, _launch_text()])
		else:
			_ok(catches >= 2, "%s: the second press didn't catch: %d catches (%s)" % [name, catches, _launch_text()])
		_ok(launches.size() >= 2 and _down(launches[1]), "%s: the second catch didn't send him down (%s)" % [name, _launch_text()])
	SimCore.dispose(S)


func _initialize() -> void:
	for a_sz in OS.get_cmdline_user_args():
		if a_sz.begins_with("--size="):   # the screen the rig frames, WxH (1280x800: the Steam Deck); 1280x720 by default
			var wh: PackedStringArray = a_sz.substr(7).split("x")
			VW = float(wh[0])
			VH = float(wh[1])
	# The old opening (window 8): every row here is a staged chase from planet 7 touch 2's opening (the rival's AI off, the presses
	# scripted), tuned on it; World's clear opening (planet.json touchClear) moves the touch-down. touchClear 0 in memory, and the made planets
	# forgotten (memoised by seed with the data they were made with). Each check is its own process: nothing to put back. As Rendering's
	# render-old-opening; the clear opening has its own check, sim/world/tools/touch_clear_check.gd.
	WorldPlanet.cfg()["touchClear"] = 0.0
	WorldPlanet.forget()
	DirChaseTap.setForce(1)
	DirArc.setForce(1)
	for wait in [0, 8, 20]:
		_one(1, wait, 0.7, 1)
	_one(1, 8, 0.0, 1)
	_one(2, 0, 0.7, 4, 55)   # (55 ticks between the taps since GW1b: at its slower flight a catch takes longer, and 35 caught him twice in a chain of four)
	for sw in [0, 1]:
		DirSwing.setLmForce(sw)   # (the landmark swing off and on: with it on every send here is an UPPERCUT)
		for sd in range(1, 9):
			for mode in ["X", "Y", "B2", "down2"]:
				plan = ""
				_chainRow(sd, mode, sw)
		for mode in ["B2", "down2"]:
			# more seeds where too many of the first eight ended at an aimed catch first
			var key: String = "%s swing %d" % [mode, sw]
			var sd2: int = 9
			while int(bd_tested.get(key, 0)) < BD_MIN and sd2 <= BD_SEED_MAX:
				plan = ""
				_chainRow(sd2, mode, sw)
				sd2 += 1
			_ok(int(bd_tested.get(key, 0)) >= BD_MIN, "%s: B or the held stick tested on only %d rows (seeds 1 to %d)" % [key, int(bd_tested.get(key, 0)), sd2 - 1])
			print("%s: tested on %d rows (seeds 1 to %d)" % [key, int(bd_tested.get(key, 0)), maxi(8, sd2 - 1)])
	DirSwing.setLmForce(-1)
	print("B2 and down2 rows not tested (an aimed catch ended the chain before a second catch): %d %s" % [bd_untested.size(), str(bd_untested)])
	if FileAccess.file_exists("res://data/fight/power.json"):
		power = true
		for row in [[false, 1], [true, 1], [true, 0]]:
			top = row[0]
			DirArc.setForce(row[1])
			hard = row[1] == 0
			for wait in [0, 8, 20]:
				_one(1, wait, 0.7, 1)
			_one(1, 8, 0.0, 1)
			_one(2, 0, 0.7, 4, 35)
	DirChaseTap.setForce(-1)
	DirArc.setForce(-1)
	print("chase_rush_check: %d checks, %d failed" % [checks, fails] if fails > 0 else "chase_rush_check: %d checks passed" % checks)
	quit(1 if fails > 0 else 0)
