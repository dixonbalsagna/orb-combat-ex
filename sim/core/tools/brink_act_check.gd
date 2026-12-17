extends SceneTree
## The brink act beat (Game Design, docs/design/rulings-2026-12-03.md, "The Medium mood read", and rulings-2026-12-04.md item 2, the raise only;
## data/fight/mood.json actBeats.toTop;
## SimMood.onBrink, called by SimWounds.updateStages). Entering the brink raises the act to its top (act.max, 4), if it isn't there already:
## the climax plays in act 4, with act 4's aggression and mood floor from the brink's tick. Not here: the lift (a rise to act 4's floor and a brinkEnter
## impulse), Game Design's pre-set. Rows:
##   data     main's data lists the brink in actBeats.toTop
##   raise    on a quiet match in act 1, the rival's core broken through the wounds' own path (his wear past the last stage, then
##            SimWounds.updateStages): he enters the brink, and the act is 4 on the next tick, announced by act_change kind "brink",
##            with act 4's aggression
##   off      the same with toTop empty: the region break and the first core bruise give act 3, as before, and no "brink"
##   top      an act already at its top stays, and nothing is announced
##   matches  computer matches at Medium (the hub's setup), to each one's first brink: the brink plays in act 4, 100% (fails on none)
##   godot --headless --path . --script res://sim/core/tools/brink_act_check.gd [-- --matches=2]
## Ends on the verdict line "BRINK ACT: N check(s) failed" (tools/gate.mjs --verdict).

var fails: int = 0
var checks: int = 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	print(("ok    " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## Steps a quiet match (the arena, nobody touching a control) n ticks: the act_change events seen, [S.T, act, kind].
func _quietSteps(S: SimState, n: int) -> Array:
	var out: Array = []
	for _t in range(n):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		for e in S.out.fx:
			if e.type == "act_change":
				out.append([S.T, int(e.n), String(e.kind)])
		S.out.fx.clear()
		S.out.feed.clear()
	return out


## The rival's core broken through the wounds' own path: his wear past the last stage, then SimWounds.updateStages (which tells the
## brink and calls SimMood.onBrink). True when he entered the brink.
func _breakCore(S: SimState, f) -> bool:
	var was: bool = bool(f.brink)
	f.wear[SimWounds.CORE] = int(f.wd.stageAt[f.wd.stageAt.size() - 1]) + 1000
	SimWounds.updateStages(S, f)
	var entered: bool = false
	for e in S.out.fx:
		if e.type == "brink_enter":
			entered = true
	S.out.fx.clear()
	S.out.feed.clear()
	return entered and not was and bool(f.brink)


## A quiet match to 20 s, the rival's core broken, then 60 ticks. preTop: the act raised to its top first (three region-break beats).
func _scene(preTop: bool = false) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"world": "arena", "intro": false, "horde": false})
	_quietSteps(S, 1200)
	var before: Array = []
	if preTop:
		S.mood.beats += 3
		S.mood.breaks += 3
		before = _quietSteps(S, 2)
	var act0: int = int(S.mood.act)
	var f = S.fighters[1]
	var entered: bool = _breakCore(S, f)
	var after: Array = _quietSteps(S, 60)
	var out := {"act0": act0, "entered": entered, "before": before, "after": after, "act": int(S.mood.act), "agg": int(S.mood.aggression), "band": int(S.mood.band)}
	SimCore.dispose(S)
	return out


func _match(seed_: int) -> Dictionary:
	var hub := SimInputHub.new()
	var su: Dictionary = hub.setup().duplicate()
	su["intro"] = false
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	su["aiLevel"] = "medium"
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": true, "p2": true}, su)
	var r := {"brink": false, "T": 0.0, "act": 0, "kind": ""}
	var t: int = 0
	while S.T < 900.0 and S.game.ko == null and t < 200000:
		SimCore.step(S)
		t += 1
		var seen: bool = false
		var kind: String = ""
		for e in S.out.fx:
			if e.type == "brink_enter":
				seen = true
			elif e.type == "act_change":
				kind = String(e.kind)
		S.out.fx.clear()
		S.out.feed.clear()
		if seen:
			r.brink = true
			r.T = S.T
			r.act = int(S.mood.act)   # the act at the end of the brink's own tick
			r.kind = kind
			break
	SimCore.dispose(S)
	return r


func _run() -> void:
	var matches: int = 2
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--matches="):
			matches = int(String(a).substr(10))
	SimMood._ensure()
	var M = load("res://sim/core/mood.gd")   # its toTop list read through the script, so this check runs (and fails) on a tree without the beat
	var tops = M.get("beatsTop")
	_ok(tops is Array and (tops as Array).has("brink"), "data: main's data lists the brink in actBeats.toTop (%s)" % str(tops))
	var top: int = int(SimMood.mood.actMax)
	# raise
	var s1: Dictionary = _scene()
	var c: Array = s1.after[0] if not s1.after.is_empty() else []
	var aggTop: int = mini(int(SimMood.mood.agg_max), int(SimMood.mood.agg_base) + int(SimMood.mood.agg_perAct) * (top - 1) + int(SimMood.mood.bandBonus[int(s1.band)]))
	_ok(bool(s1.entered) and int(s1.act0) == 1 and s1.after.size() == 1 and int(c[1]) == top and String(c[2]) == "brink" and int(s1.act) == top and int(s1.agg) == aggTop,
		"raise: in act %d the rival enters the brink (%s) and the act is %d on the next tick, announced as \"%s\", with act %d's aggression (%d, the rule %d); %d act changes" % [int(s1.act0), str(s1.entered), int(s1.act), "none" if c.is_empty() else String(c[2]), top, int(s1.agg), aggTop, s1.after.size()])
	# off
	var keep = M.get("beatsTop")
	if keep is Array:
		M.set("beatsTop", [])
	var s2: Dictionary = _scene()
	if keep is Array:
		M.set("beatsTop", keep)
	var brinkKind: bool = false
	for x in s2.after:
		brinkKind = brinkKind or String(x[2]) == "brink"
	_ok(bool(s2.entered) and int(s2.act) == 3 and not brinkKind, "off: with toTop empty the same brink leaves the act at %d (the region break and the first core bruise, 3 as before), with no \"brink\"" % int(s2.act))
	# already at the top
	var s3: Dictionary = _scene(true)
	_ok(bool(s3.entered) and int(s3.act0) == top and s3.after.is_empty() and int(s3.act) == top, "top: an act already at %d stays when he enters the brink, and nothing is announced (%d act changes after)" % [int(s3.act0), s3.after.size()])
	# computer matches at Medium
	var brinks: int = 0
	var inTop: int = 0
	var lines: Array = []
	for sd in range(1, matches + 1):
		var r: Dictionary = _match(sd)
		if bool(r.brink):
			brinks += 1
			if int(r.act) == top:
				inTop += 1
			lines.append("seed %d at %.1f s in act %d%s" % [sd, float(r.T), int(r.act), (" (" + String(r.kind) + ")") if String(r.kind) != "" else ""])
		else:
			lines.append("seed %d: no brink" % sd)
	_ok(brinks > 0 and inTop == brinks, "matches: in computer matches at Medium the first brink plays in act %d: %d of %d (%s; fails on none)" % [top, inTop, brinks, "; ".join(lines)])
	print("\nbrink_act_check: %s (%d checks)" % ["passed" if fails == 0 else "%d failed" % fails, checks])
	print("BRINK ACT: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
