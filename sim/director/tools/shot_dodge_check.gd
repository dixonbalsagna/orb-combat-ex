extends SceneTree
## The computer's timed sidestep against seekers (sim/director/shot_dodge.gd; Game Design, docs/design/ballistic-shots.md; the EP's brief
## of 2026-11-28), with ballistic shots forced on (SimShots.ballisticOverride; main's data has them off). A scripted shooter fires one shot
## at a computer in the air, from 2,400 and 1,200 units; the computer is otherwise left to its own plan. Rows:
##   - off (ballistic off): it never sidesteps;
##   - its dash-out forced to 1: it steps out of every bolt and every charged shot, starting inside its kind's window (flying fast, its
##     fastWindow, or at once when it first sees the shot later), and is hit by none;
##     forced to 0: it never steps, and the shots land (or meet its guard);
##   - at the data's levels (40 shots a level): it steps out at about its level's dashOut (within 0.2), more often the higher the level;
##   - a volley of three bolts is one arrival: one sidestep;
##   - a computer charging a beam (its stick held) as the shot comes: it doesn't step, its hold reaches the top stage and the beam it
##     fires is the top's (2026-12-22: the step let its stick go, which fired the beam at the stage it had). The control: the same shot
##     and nothing held, and it steps out.
##   godot --headless --path . --script res://sim/director/tools/shot_dodge_check.gd
## Ends on the verdict line "SHOT DODGE: N check(s) failed".

var fails: int = 0
var _ev: Array = []


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _step(S: SimState, a) -> void:
	SimCore.step(S, [a, null])
	for e in S.out.fx:
		_ev.append([S.tick, String(e.type), String(e.outcome) if "outcome" in e else "", int(e.victim) if "victim" in e else -1])
	for fl in S.out.feed:
		if String(fl.tag).ends_with("SIDESTEPS"):
			_ev.append([S.tick, "sidestep", String(fl.sub), 1])
	S.out.fx.clear()
	S.out.feed.clear()


## A shot of `kind` (or a volley of `count`) from the scripted fighter at the computer, `gap` units away in the air. {steps, at: the ticks
## out each step began, outcome: the computer's shot_hit outcomes, hits}.
func _shoot(seed: int, kind: String, gap: float, level: String, count: int = 1) -> Dictionary:
	DirAI.level = level
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false, "horde": false})   # (one-on-one, whatever the data's own match is: Orb's state plays Pile-On)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	A.y = WorldTerrain.groundY(S, A.x, A.z) + 900.0
	D.x = SimWrap.wrap(A.x + gap)
	D.y = A.y
	for f in S.fighters:
		f.vx = 0.0
		f.vy = 0.0
	for _k in range(30):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		A.y = WorldTerrain.groundY(S, A.x, A.z) + 900.0
		D.y = A.y
	S.out.fx.clear()
	S.out.feed.clear()
	D.ai = SimState.AiState.new()
	var grp: int = 0
	if count > 1:
		grp = 7000 + seed
	var shots: Array = []
	for n in range(count):
		var sh = SimShots.fire(S, 0, kind, {"target": 1, "group": grp, "y": A.y + 36.0 + 18.0 * float(n)})
		if sh != null:
			shots.append(sh)
	_ev.clear()
	var r := {"steps": 0, "at": [], "outcome": [], "hits": 0}
	for t in range(240):
		var live: bool = false
		for sh in shots:
			live = live or not sh.dead
		_step(S, SimIntent.new())
		A.y = WorldTerrain.groundY(S, A.x, A.z) + 900.0
		for e in _ev:
			if e[1] == "sidestep":
				r.steps += 1
				(r.at as Array).append(int(String(e[2]).split(" ")[2]))   # "a bolt N ticks out: ..."
				if not r.has("early"):
					r["early"] = []
				(r.early as Array).append(String(e[2]).contains("early"))
			elif e[1] == "shot_hit" and int(e[3]) == 1:
				(r.outcome as Array).append(e[2])
				r.hits += 1 if e[2] == "hit" else 0
		_ev.clear()
		if not live:
			break
	SimCore.dispose(S)
	return r


## A bolt from 2,400 at a computer that began to charge a beam `lead` ticks before the shot reaches it (0: it holds nothing). {steps, top:
## the stages its hold can reach, reached: the most its hold did, fired: the stage of the beam it fired, 0 none}.
func _charging(seed: int, lead: int) -> Dictionary:
	DirAI.level = "medium"
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false, "horde": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
	var up := func() -> void:
		for f in S.fighters:
			f.hp = f.maxhp
			f.ki = 100.0
			f.y = WorldTerrain.groundY(S, A.x, A.z) + 2400.0   # (clear of every hill between them)
	for t in range(35):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		if t == 4:
			D.x = SimWrap.wrap(A.x + 2400.0)
			for f in S.fighters:
				f.vx = 0.0
		up.call()
	var sh = SimShots.fire(S, 0, "bolt", {"target": 1, "y": A.y + 54.0})
	var r := {"steps": 0, "top": 0, "reached": 0, "fired": 0}
	var began: bool = false
	for _t in range(150):
		var hand: SimIntent = null
		if not began and (lead == 0 or DirShotDodge.eta(D, sh) <= lead):
			began = true
			D.ai = SimState.AiState.new()
			if lead > 0:   # its hold starts as DirBeamMove.aiStart starts one
				hand = SimIntent.new()
				DirBeamMove._s(D, DirBeamMove.M_AIT, DirBeamMove.stageCount(D))
				DirBeamMove._aiStick(S, D, hand)
				hand.rsStart = true
		elif not began:
			hand = SimIntent.new()
		var ai = D.ai
		if hand != null:
			D.ai = null   # (this tick's input is given)
		SimCore.step(S, [SimIntent.new(), hand])
		D.ai = ai
		for fl in S.out.feed:
			r.steps += 1 if String(fl.tag).ends_with("SIDESTEPS") else 0
		S.out.fx.clear()
		S.out.feed.clear()
		if DirStick._g(D, DirStick.ST_ON) == 3:
			r.top = DirBeamMove._g(D, DirBeamMove.M_COUNT)
			r.reached = maxi(int(r.reached), DirBeamMove.stage(D))
		r.fired = maxi(int(r.fired), DirBeamMove.fired(D))
		if int(r.fired) > 0 or (began and lead > 0 and DirStick._g(D, DirStick.ST_ON) != 3) or (lead == 0 and sh.dead):
			break
		up.call()
	SimCore.dispose(S)
	return r


func _init() -> void:
	SimInputData.load_and_apply()
	var was: int = SimShots.ballisticOverride
	var file: bool = bool(JSON.parse_string(FileAccess.get_file_as_string("res://data/fight/shots.json")).ballistic.enabled)
	ok(SimShots.ballistic() == file, "with nothing forced the file decides: ballistic shots are %s here (shots.json ballistic.enabled; off on main, on in Orb's state)" % ("on" if file else "off"))
	var sdc: Dictionary = DirShotDodge.cfg()
	ok(not sdc.is_empty() and sdc.window.has("bolt") and sdc.window.has("charged"), "ai.json seekerDodge: windows %s, hold %d ticks; dashOut by level %s" % [str(sdc.get("window", {})), int(sdc.get("holdTicks", 0)), str([float(DirAI.skill().levels.easy.get("dashOut", -1.0)), float(DirAI.skill().levels.medium.get("dashOut", -1.0)), float(DirAI.skill().levels.hard.get("dashOut", -1.0))])])
	# --- off
	SimShots.ballisticOverride = 0
	DirShotDodge.setChance(1.0)
	var off: Dictionary = _shoot(1, "bolt", 2400.0, "medium")
	ok(int(off.steps) == 0, "off (ballistic shots off): the computer never sidesteps (%d steps)" % int(off.steps))
	# --- forced
	SimShots.ballisticOverride = 1
	var rows: Array = []
	var allOk: bool = true
	for kind in ["bolt", "charged"]:
		var w: Array = sdc.window[kind]
		var fw: Array = sdc.get("fastWindow", {}).get(kind, w)
		for gap in [2400.0, 1200.0]:
			var st: int = 0
			var hit: int = 0
			var inWin: int = 0
			var outs: Dictionary = {}
			for sd in range(1, 11):
				DirShotDodge.setChance(1.0)
				var r: Dictionary = _shoot(sd, kind, gap, "medium")
				st += int(r.steps)
				hit += int(r.hits)
				for k in range((r.at as Array).size()):
					var a: int = int(r.at[k])
					var hi: int = int(fw[1]) if bool(r.early[k]) else int(w[1])
					inWin += 1 if a >= int(w[0]) and a <= hi else 0   # flying fast it starts in fastWindow, or at once if it first sees the shot later, never after the ruled window
				for o in r.outcome:
					outs[o] = int(outs.get(o, 0)) + 1
				if OS.get_cmdline_user_args().has("--each"):
					print("        %s %d seed %d: at %s %s, %s" % [kind, int(gap), sd, str(r.at), str(r.get("early", [])), str(r.outcome)])
			var st0: int = 0
			var hit0: int = 0
			for sd in range(1, 11):
				DirShotDodge.setChance(0.0)
				var r0: Dictionary = _shoot(sd, kind, gap, "medium")
				st0 += int(r0.steps)
				hit0 += int(r0.hits)
			rows.append("%s from %d: forced 1, %d steps (%d inside its windows, %s and flying fast %s), hit %d, outcomes %s; forced 0, %d steps, hit %d" % [kind, int(gap), st, inWin, str(w), str(fw), hit, str(outs), st0, hit0])
			allOk = allOk and st == 10 and inWin == 10 and hit == 0 and st0 == 0
	for rw in rows:
		print("      " + rw)
	ok(allOk, "dash-out forced to 1: it steps out of every bolt and charged shot from 2,400 and 1,200, each step starting inside its kind's window, and none hits; forced to 0 it never steps")
	# --- the levels
	DirShotDodge.setChance(-1.0)
	var lv: Array = []
	for level in ["easy", "medium", "hard"]:
		var st2: int = 0
		for sd in range(1, 41):
			st2 += int(_shoot(100 + sd, "bolt", 2400.0, level).steps)
		lv.append(st2)
	var want: Array = [float(DirAI.skill().levels.easy.dashOut), float(DirAI.skill().levels.medium.dashOut), float(DirAI.skill().levels.hard.dashOut)]
	print("      at the data's levels, 40 bolts each from 2,400: it steps out of Easy %d, Medium %d, Hard %d (dashOut %s)" % [lv[0], lv[1], lv[2], str(want)])
	var near: bool = true
	for k in range(3):
		near = near and absf(float(lv[k]) / 40.0 - want[k]) <= 0.2
	ok(near and int(lv[0]) < int(lv[1]) and int(lv[1]) < int(lv[2]), "at its level's rate: each within 0.2 of its dashOut, more often the higher the level")
	# --- a volley
	DirShotDodge.setChance(1.0)
	var vol: Dictionary = _shoot(5, "bolt", 2400.0, "medium", 3)
	print("      a volley of three bolts: %d steps, outcomes %s" % [int(vol.steps), str(vol.outcome)])
	ok(int(vol.steps) == 1, "a volley of three bolts is one arrival: one sidestep (%d)" % int(vol.steps))
	# --- charging a beam
	DirStick.setForce(1)
	DirBeamPlay.setFrontForce(1)
	DirBeamMove.setForce(1)
	DirBeamMove.setAiForce(1)
	DirBeamMove.setStickOnlyForce(1)
	DirBeamSpace.setForce(0)
	var ch: Array = [0, 0, 0, 0, 0]   # holds begun, steps, holds at the top, beams, beams below it
	var bare: int = 0
	for sd in range(1, 11):
		for lead in [26, 32, 38]:
			var h: Dictionary = _charging(sd, lead)
			ch[0] += 1 if int(h.top) > 0 else 0
			ch[1] += int(h.steps)
			ch[2] += 1 if int(h.top) > 0 and int(h.reached) >= int(h.top) else 0
			ch[3] += 1 if int(h.fired) > 0 else 0
			ch[4] += 1 if int(h.fired) > 0 and int(h.fired) < int(h.top) else 0
			if OS.get_cmdline_user_args().has("--each"):
				print("        charging, seed %d, the shot %d ticks out as it began: %s" % [sd, lead, str(h)])
		bare += 1 if int(_charging(sd, 0).steps) == 1 else 0
	ok(ch[0] == 30 and ch[1] == 0 and ch[2] == 30 and ch[3] == 30 and ch[4] == 0, "a bolt coming as it charges a beam: %d holds of 30, %d sidesteps, %d reach the top stage, %d beams fired, %d of them below the top" % ch)
	ok(bare == 10, "control, the same bolt and nothing held: it steps out %d times of 10" % bare)
	for c in [DirStick, DirBeamPlay, DirBeamMove, DirBeamSpace]:
		if c == DirBeamPlay:
			c.setFrontForce(-1)
		else:
			c.setForce(-1)
	DirBeamMove.setAiForce(-1)
	DirBeamMove.setStickOnlyForce(-1)
	DirShotDodge.setChance(-1.0)
	SimShots.ballisticOverride = was
	DirAI.level = ""
	print("SHOT DODGE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
