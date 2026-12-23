extends SceneTree
## Reads the throw out of a recorded match (a save from the game, or a bare replay): Game Design's count, rulings-2026-12-22.md section 9.
##   bash tools/godot-run.sh --path <tree> --headless --script res://qa/godot/throw_reader.gd -- <recording.json> [more.json ...]
## The tree is the copy's own commit with its settings on (tools/orb-state.mjs): the match is played again from its inputs, so another tree reads
## another match. A full hold = right stick toward held to its top stage by a person's fighter. For each: the tier, the rival's height at the release
## and at the landing, and whether it went along the ground, across or into a building. Holds with the rival over the sea at either moment are left out.
## "A throw that lands" is the game's own word for it (the cue's family "throw"): along the ground, or into a near building. One that bounces off steep
## ground is still a throw that landed, never one that went across. For the throws along the ground it also prints how many were on ground between 35
## degrees up and 35 down (the slope over the 2 bh ahead, as the blow lands) and how many of those never slid within a second (section 9). A steeper
## drop is counted on its own line; a steeper rise is the wall the bounce is meant for.

const SEND_WAIT: int = 240    # ticks after the release in which its blow must have sent, or it sent nothing
const SLIDE_WAIT: int = 60     # a second: a throw that hasn't slid on the ground by then failed to slide
const STEEP_DEG: float = 35.0
const NOSLIDE_N: int = 30       # section 9 reopens the bounce if more than 1 in 10 of at least this many fail
const MIN_HOLDS: int = 10     # fewer full holds than this, sea left out, is too few to judge (section 9)

var _rows: Array = []
var _mins: Dictionary = {}    # tier -> ticks of fight with a person's fighter at it (summed over people)


func _init() -> void:
	var paths: PackedStringArray = OS.get_cmdline_user_args()
	if paths.is_empty():
		print("THROWS: no recording given")
		quit(2)
		return
	SimInputData.load_and_apply()
	var n: int = 0
	for p in paths:
		n += 1
		if not _read(p, n):
			quit(2)
			return
	_report(n)
	quit(0)


func _up(S: SimState, o) -> float:
	return (o.y - WorldTerrain.groundY(S, o.x, o.z)) / DirInterrupt.BH


## In the air as the throw means it, whatever the height: sent, dropped, juggled, popped up in a brawl, or buried.
func _flying(S: SimState, o) -> bool:
	return o.state == "launched" or o.state == "dropped" or o.state == "juggled" or DirBrawl._lg(o, DirBrawl.LA_POP_UNTIL) > S.tick or DirBury.buried(o)


func _seen(S: SimState, o) -> Dictionary:
	return {"up": _up(S, o), "sea": WorldTerrain.seaAt(S, o.x), "flying": _flying(S, o), "x": o.x, "z": o.z}


## The ground over the next 2 bh the way of the throw, degrees, uphill up.
func _slope(S: SimState, at: Dictionary, way: float) -> float:
	var run: float = 2.0 * DirInterrupt.BH
	return rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(float(at.x) + way * run), at.z) - WorldTerrain.groundY(S, at.x, at.z)) / run))


func _read(path: String, match_n: int) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		print("THROWS: cannot open recording %d" % match_n)
		return false
	var rp = JSON.parse_string(file.get_as_text())
	if rp is Dictionary and rp.has("replay"):
		rp = rp.replay
	if not (rp is Dictionary and rp.has("inputs")):
		print("THROWS: recording %d has no inputs" % match_n)
		return false
	var why: String = str(SimReplay.refusal(rp))
	if why != "":
		print("THROWS: recording %d is from another build or settings (%s). The numbers below may not be the match that was played." % [match_n, why])
	var packed: Array = []
	for inp in rp.inputs:
		var it = null
		var p: int = SimReplay.join(inp[2], inp[3])
		if p != -1:
			it = SimIntent.unpack(p)
			if inp.size() == 5 and it != null:
				SimIntent.unpack2(int(inp[4]), it)
		packed.append(it)
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var gt: Dictionary = DirStick.cfg().get("fullSend", {}).get("groundThrow", {})
	print("MATCH %d: seed %d, %.1f minutes, throw switch %s, height limit %s bh" % [match_n, int(rp.seed), int(rp.ticks) / 3600.0, str(gt.get("enabled", "absent from this tree")), str(gt.get("upBh", "-"))])
	var cur: Array = []
	cur.resize(SimStage.slotCount(S))
	var ii: int = 0
	var ti: int = 0
	var toggles: Array = rp.get("toggles", [])
	var open: Dictionary = {}     # seat -> the hold under way
	var waiting: Dictionary = {}  # seat -> the one let go, its blow not yet seen
	var t: int = 0
	var sliding: Array = []        # throws along the ground still inside their second: {h, body, sent}
	while t < int(rp.ticks):
		while ti < toggles.size() and int(toggles[ti][0]) == t:
			SimCore.toggleAI(S, int(toggles[ti][1]))
			ti += 1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			cur[int(rp.inputs[ii][1])] = packed[ii]
			ii += 1
		var before: Array = []
		for f in S.fighters:
			before.append(_seen(S, f))
		SimCore.step(S, cur)
		var sends: Dictionary = {}
		var refused: Dictionary = {}
		var plans: Dictionary = {}
		for e in S.out.fx:
			if e.type == "cue" and str(e.kind) == "stick_full_send" and str(e.text) == DirStick.NAMES[DirStick.TOWARD]:   # (text: the stick's way; source: the family it went by)
				sends[int(e.actor)] = e
			elif e.type == "cue" and str(e.kind) == "stick_refused":
				refused[int(e.actor)] = str(e.source)
			elif e.type == "launch_plan":
				plans[int(e.target)] = str(e.chosen)   # (launch_plan: actor the sender, target the body sent)
		for w in sliding.duplicate():
			if S.fighters[int(w.body)].slide > 0.0:
				w.h.slid = true
				sliding.erase(w)
			elif t - int(w.sent) >= SLIDE_WAIT or SimCore.ended(S):
				if not SimCore.ended(S):
					w.h.slid = false
					if absf(float(w.h.slope)) < STEEP_DEG and not w.h.sea:
						print("NOSLIDE match=%d tick=%d slope=%.0f" % [w.h.match, w.h.rel, w.h.slope])
				sliding.erase(w)
		for s in range(S.fighters.size()):
			var f = S.fighters[s]
			if f.ai != null:
				open.erase(s)
				continue
			if not SimCore.ended(S):
				_mins[int(f.tier)] = int(_mins.get(int(f.tier), 0)) + 1
			var o = DirBrawl.rivalOf(S, f)
			if o == null:
				continue
			var os: int = S.fighters.find(o)
			var pend: int = DirStick._g(f, DirStick.ST_PEND)
			var on: int = DirStick._g(f, DirStick.ST_ON)
			var dir: int = (pend & 7) if pend != 0 else (DirStick._g(f, DirStick.ST_DIR) if (on == 1 or on == 2) else 0)
			if not open.has(s) and dir == DirStick.TOWARD and f.input != null and (f.input.rsHeld or f.input.rsRelease):
				open[s] = {"match": match_n, "seat": s + 1, "top": false}
			# the hold under way: to its top or not, then let go (it waits for its blow) or lost
			if open.has(s):
				var h: Dictionary = open[s]
				var kept: int = DirStick._g(f, DirStick.ST_RL) & 15
				if dir == DirStick.TOWARD and (DirStick._atTop(f, DirStick._strikeLvl(S, f, f.input)) or (kept > 0 and DirStick._atTop(f, kept - 1))):
					h.top = true
				if f.input.rsRelease or dir != DirStick.TOWARD:
					_let_go(h, t, int(f.tier), before[os])
					open.erase(s)
					if waiting.has(s) and bool(h.top):
						if bool(waiting[s].top):
							_nothing(waiting[s], "another full hold was let go first")
						waiting.erase(s)
					if not f.input.rsRelease:
						if bool(h.top):
							_nothing(h, str(refused.get(s, "lost before it was let go")))
					elif not waiting.has(s):
						waiting[s] = h
			# the blow sent: the outcome (a throw is the game's own word; a plan that isn't the ground drive is a building)
			if sends.has(s):
				var h: Dictionary = waiting[s] if waiting.has(s) else open.get(s, {"match": match_n, "seat": s + 1})
				if not h.has("rel"):
					_let_go(h, t, int(f.tier), before[os])
				var fam: String = str(sends[s].source)
				var plan: String = str(plans.get(os, ""))
				h.top = true
				h.at_land = before[os]
				h.thrown = fam == "throw"
				h.plan = plan
				h.out = "building" if (plan.contains("BUILDING") or plan.contains("ROOF")) else ("along" if fam == "throw" else "across")
				if h.out == "along":
					h.slope = _slope(S, before[os], 1.0 if SimWrap.sdx(float(before[s].x), float(before[os].x)) >= 0.0 else -1.0)
				_close(h)
				if h.out == "along":
					sliding.append({"h": h, "body": os, "sent": t})
				waiting.erase(s)
				open.erase(s)
			elif waiting.has(s) and (refused.has(s) or t - int(waiting[s].rel) > SEND_WAIT):
				if bool(waiting[s].top):
					_nothing(waiting[s], str(refused.get(s, "no blow seen")))
				waiting.erase(s)
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
	for s in waiting:
		if bool(waiting[s].top):
			_nothing(waiting[s], "the recording ended")
	return true


func _let_go(h: Dictionary, t: int, tier: int, seen: Dictionary) -> void:
	h.rel = t
	h.tier = tier
	h.at_release = seen


## A full hold whose blow never sent.
func _nothing(h: Dictionary, why: String) -> void:
	h.at_land = {}
	h.thrown = false
	h.plan = ""
	h.out = "nothing"
	h.why = why
	_close(h)


func _close(h: Dictionary) -> void:
	if not bool(h.top):
		return
	var r: Dictionary = h.at_release
	var l: Dictionary = h.at_land
	h.sea = bool(r.sea) or (not l.is_empty() and bool(l.sea))
	_rows.append(h)
	var land: String = "-" if l.is_empty() else "%.2f" % float(l.up)
	print("HOLD match=%d seat=%d tick=%d tier=%d up_release=%.2f up_landing=%s flying=%s sea=%s went=%s%s%s" % [h.match, h.seat, h.rel, h.tier, float(r.up), land, str(bool(r.flying) or (not l.is_empty() and bool(l.flying))), str(h.sea), h.out, "" if h.plan == "" else (" plan=" + str(h.plan) + ("" if not h.has("slope") else " slope=%.0f" % float(h.slope))), "" if not h.has("why") or h.out != "nothing" else " why=" + str(h.why)])


## Would a 2 bh limit have thrown it: across, on foot at both moments, over 1 bh at both (never within today's limit) and within 2 at one of them.
func _one_to_two(h: Dictionary) -> bool:
	if h.out != "across" or h.at_land.is_empty():
		return false
	var r: Dictionary = h.at_release
	var l: Dictionary = h.at_land
	if bool(r.flying) or bool(l.flying):
		return false
	return float(r.up) > 1.0 and float(l.up) > 1.0 and minf(float(r.up), float(l.up)) <= 2.0


func _report(matches: int) -> void:
	var dry: Array = _rows.filter(func(h): return not h.sea)
	var by: Dictionary = {"along": 0, "building": 0, "across": 0, "nothing": 0}
	var thrown: Array = dry.filter(func(h): return h.thrown)
	for h in dry:
		by[h.out] += 1
	var mid: Array = dry.filter(func(h): return _one_to_two(h))
	print("")
	print("THROWS over %d recording%s. Full holds toward: %d, of which %d over the sea are left out; %d counted." % [matches, "" if matches == 1 else "s", _rows.size(), _rows.size() - dry.size(), dry.size()])
	print("  went along the ground %d, across %d, into a building %d, nothing %d; throws that landed %d" % [by.along, by.across, by.building, by.nothing, thrown.size()])
	var late: float = (int(_mins.get(3, 0)) + int(_mins.get(4, 0))) / 3600.0
	var landed_late: int = 0
	for tier in [1, 2, 3, 4]:
		var mins: float = int(_mins.get(tier, 0)) / 3600.0
		var n: int = thrown.filter(func(h): return h.tier == tier).size()
		landed_late += n if tier >= 3 else 0
		print("  tier %d: %d full holds, %d throws landed, %.2f minutes of fight%s" % [tier, dry.filter(func(h): return h.tier == tier).size(), n, mins, "" if mins <= 0.0 else ", %.2f a minute" % (n / mins)])
	var rate: float = landed_late / late if late > 0.0 else 0.0
	print("  tiers 3 and 4 together: %d landed in %.2f minutes%s" % [landed_late, late, "" if late <= 0.0 else " = %.2f a minute" % rate])
	print("  across with the rival 1 to 2 bh up: %d of %d counted holds%s" % [mid.size(), dry.size(), "" if dry.is_empty() else " (%.0f%%)" % (100.0 * mid.size() / dry.size())])
	var flat: Array = dry.filter(func(h): return h.out == "along" and h.has("slid") and absf(float(h.slope)) < STEEP_DEG)
	var stuck: int = flat.filter(func(h): return not h.slid).size()
	print("  throws on ground from %.0f degrees down to %.0f up: %d, of which %d failed to slide within a second%s" % [STEEP_DEG, STEEP_DEG, flat.size(), stuck, "" if flat.size() >= NOSLIDE_N else " (under %d throws: no verdict on the bounce)" % NOSLIDE_N])
	var drops: Array = dry.filter(func(h): return h.out == "along" and h.has("slid") and float(h.slope) <= -STEEP_DEG)
	print("  throws off a drop of %.0f degrees or more: %d, of which %d failed to slide within a second (counted apart)" % [STEEP_DEG, drops.size(), drops.filter(func(h): return not h.slid).size()])
	if flat.size() >= NOSLIDE_N:
		print("BOUNCE: %s" % ("more than 1 in 10 failed to slide: Game Design reopens the rule" if stuck * 10 > flat.size() else "1 in 10 or fewer failed to slide: the rule stands"))
	if dry.size() < MIN_HOLDS:
		print("VERDICT: too few full holds (%d, under %d). Wait for the next recording." % [dry.size(), MIN_HOLDS])
		return
	var first: bool = mid.size() >= 3 and mid.size() * 5 >= dry.size()
	var second: bool = late > 0.0 and rate < 2.2
	print("VERDICT: rule 1 (at least 3, and 1 in 5, went across at 1 to 2 bh): %s. Rule 2 (under 2.2 landed a minute at tiers 3 and 4): %s. 2 bh comes back: %s." % [
		"met" if first else "not met", "met" if second else ("no fight at tiers 3 or 4" if late <= 0.0 else "not met"), "yes" if first and second else "no (unless Orb says \"they were right there and it went over\", which counts as rule 1)"])
