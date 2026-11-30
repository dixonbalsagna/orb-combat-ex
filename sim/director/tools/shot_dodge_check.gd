extends SceneTree
## The computer's timed sidestep against seekers (sim/director/shot_dodge.gd; Game Design, docs/design/ballistic-shots.md; the EP's brief
## of 2026-11-28), with ballistic shots forced on (SimShots.ballisticOverride; main's data has them off). A scripted shooter fires one shot
## at a computer in the air, from 2,400 and 1,200 units; the computer is otherwise left to its own plan. Rows:
##   - off (ballistic off): it never sidesteps;
##   - its dash-out forced to 1: it steps out of every bolt and every charged shot, starting inside its kind's window (flying fast, its
##     fastWindow, or at once when it first sees the shot later), and is hit by none;
##     forced to 0: it never steps, and the shots land (or meet its guard);
##   - at the data's levels (40 shots a level): it steps out at about its level's dashOut (within 0.2), more often the higher the level;
##   - a volley of three bolts is one arrival: one sidestep.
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
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false})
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


func _init() -> void:
	SimInputData.load_and_apply()
	var was: int = SimShots.ballisticOverride
	ok(not SimShots.ballistic(), "ballistic shots are off on main (shots.json ballistic.enabled false)")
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
	DirShotDodge.setChance(-1.0)
	SimShots.ballisticOverride = was
	DirAI.level = ""
	print("SHOT DODGE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
