extends SceneTree
## A player who goes for the throw along the ground at every chance, against a computer that fights back (the EP's order of 22 December; Game
## Design's bar and what each try must say: docs/design/rulings-2026-12-22.md section 9). Combat's own count; docs/combat/the-throw.md section 7.
## NOT in CI. Copy it into a scratch tree's sim/director/tools and run it there:
##   godot --headless --path <tree> --script res://sim/director/tools/zz_seeker.gd -- [--n=6 --seed=101 --level=medium --tier=3 --low=1 --reach=4 --play=fight|only --wait=0 --cap=240]
## THE CHANCE: the rival is on the ground and not flying (at most --low body heights up; lying down, staggered or fighting all count; launched,
## dropped or buried don't) and within --reach body heights past striking distance, and the player can press. The hold starts on that tick, the
## right stick toward him, and is kept until its top stage (+ --wait ticks while he's too high to be thrown), then let go. It lets go early only when
## the game has already taken the hold away. The left stick follows him all the time.
## BETWEEN CHANCES: --play=fight flicks the right stick every 30 to 48 ticks and holds LB through his wind-ups (QA's orbs_player pad); --play=only
## just walks at him. Both fighters start at --tier. One line a try, TRY <json>; the totals at the end.
## THROWN is the throw itself (its cue's own word, docs/director/pending/ground-throw/), along the ground or into a near building. --throw=1 turns its switch
## on, 0 off; else the data's. LOST BLOW: the hold was let go full and the game made an ordinary planned hit of it. Counted apart by distance, because let
## go 2.7 to 3.5 bh from him it's a known fault (22 December); the rates are given with those tries and without them.
const BH: float = 75.0
const AFTER: int = 100     # ticks after the let-go that its blow is waited for (the approach is at most 12, the flight to him more)
const GONE: int = 3        # ticks with nothing of the hold left in the game, while the stick is still out, before it counts as taken

var hub: SimInputHub
var a = null               # the running try
var tries: Array = []
var low: float = 1.0
var reach: float = 4.0
var wait: int = 0
var fight: bool = true
var rng := RandomNumberGenerator.new()
var next_at: int = 30
var flick_to: int = -1
var aim: Vector2 = Vector2.ZERO
var lb: bool = false
var heights: Array = []    # his height, bh, every 6 ticks he is in reach and not launched
var was: bool = false
var gone_for: int = 999
var chances: int = 0


func _arg(name_: String, d: String) -> String:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--" + name_ + "="):
			return s.substr(name_.length() + 3)
	return d


func _up(S: SimState, f) -> float:
	return maxf(0.0, (f.y - WorldTerrain.groundY(S, f.x, f.z)) / BH)


func _gap(S: SimState) -> float:
	return (DirBands.dist(S.fighters[0], S.fighters[1]) - float(DirData.contact().offset)) / BH


## What the rival is doing, in one word.
func _doing(S: SimState, o) -> String:
	if o.embedT > 0:
		return "buried"
	if o.state == "launched" or o.state == "dropped":
		return "thrown"
	if o.state == "down":
		return "lying down"
	if o.stunTicks > 0:
		return "staggered"
	if o.beamCharge != null:
		return "charging a beam"
	if not DirBrawl.winding(S, o).is_empty():
		return "winding up a blow"
	if o.state == "charging":
		return "charging ki"
	if float(o.stance) == 1.0:
		return "guarding"
	return "free" if o.state == "free" else "in the exchange"


func _can(S: SimState, o) -> bool:
	return o.embedT <= 0 and o.state != "launched" and o.state != "dropped" and not o.hidden and _up(S, o) <= low


func _alive(S: SimState) -> bool:
	var me = S.fighters[0]
	return not DirBrawl.winding(S, me).is_empty() or DirBrawl.inPlace(me) or DirBands.pending(me) or DirStick.holding(me) or DirStick.pending(me)


func _top(me) -> bool:
	var n: int = DirBeamMove._g(me, DirBeamMove.M_COUNT)
	return n > 0 and DirBeamMove.stage(me) >= n


func _drive(S: SimState, t: int) -> void:
	var me = S.fighters[0]
	var foe = S.fighters[1]
	var dx: float = SimWrap.sdx(me.x, foe.x)
	var dy: float = foe.y - me.y
	var side: float = 1.0 if dx >= 0.0 else -1.0
	hub.pad_stick(0, signf(dx) if absf(dx) > 110.0 else 0.0, signf(dy) if absf(dy) > 40.0 else 0.0)
	var ex = DirBrawl.exOf(S)
	var ready: bool = me.stunTicks <= 0 and (me.state == "free" or me.state == "charging" or (me.state == "locked" and DirBrawl.isBrawl(ex)))
	var chance: bool = S.game.ko == null and _can(S, foe) and _gap(S) <= reach
	if chance and not was and gone_for >= 30:
		chances += 1   # a new one: at least half a second since the last
	gone_for = 0 if chance else gone_for + 1
	was = chance
	if a != null and int(a.up) < 0:   # holding
		if bool(a.taken):
			_let(S, t, "taken")
		elif bool(a.top) and (t >= int(a.topAt) + 3) and (_up(S, foe) <= low or t >= int(a.topAt) + 3 + wait):
			_let(S, t, "")
		elif t - int(a.t) > 420:
			_let(S, t, "never got to the top")
		else:
			hub.pad_stick_right(0, float(a.side), 0.0)   # it stays where it was pushed, even if they cross
		return
	if a != null:
		return   # let go: the blow is on its way, hands off
	if chance and ready and t >= next_at:
		_lb(false)
		a = {"t": t, "sec": snappedf(S.T, 0.1), "tier": int(me.tier), "power": int(me.power), "foe": _doing(S, foe), "foeUp": snappedf(_up(S, foe), 0.1), "gap": snappedf(_gap(S), 0.1), "side": side, "up": -1, "began": false, "top": false, "topAt": -1, "taken": false, "gone": 0,
			"hold": 0, "stage": 0, "of": 0, "rel": "", "relUp": -1.0, "relDist": -1.0, "end": "", "why": "", "plan": "", "landUp": -1.0, "skids": false, "blow": "", "blowAt": -99, "grabAt": -99, "ki": int(me.ki)}
		flick_to = -1
		hub.pad_stick_right(0, side, 0.0)
		return
	if not fight or S.game.ko != null:
		return
	if t < flick_to:
		hub.pad_stick_right(0, aim.x, aim.y)
	elif t == flick_to:
		hub.pad_stick_right(0, 0.0, 0.0)
	elif t >= next_at:
		aim = [Vector2(0.0, 1.0), Vector2(0.0, -1.0), Vector2(side, 0.0), Vector2(-side, 0.0)][rng.randi_range(0, 3)]
		flick_to = t + 3
		next_at = t + rng.randi_range(30, 48)
		hub.pad_stick_right(0, aim.x, aim.y)
	_lb(not DirBrawl.winding(S, foe).is_empty())


func _lb(on: bool) -> void:
	if on != lb:
		lb = on
		hub.pad_button(0, "lb", on)


func _let(S: SimState, t: int, why: String) -> void:
	var foe = S.fighters[1]
	a.up = t
	a.hold = t - int(a.t)
	a.rel = _doing(S, foe)
	a.relUp = snappedf(_up(S, foe), 0.1)
	a.relDist = snappedf(DirBands.dist(S.fighters[0], foe) / BH, 0.01)
	hub.pad_stick_right(0, 0.0, 0.0)
	if why == "taken":
		_done(S, t)
	elif why != "":
		_end(why, "")


func _end(how: String, why: String) -> void:
	if a != null and str(a.end) == "":
		a.end = how
		a.why = why


func _done(_S: SimState, t: int) -> void:
	next_at = t + rng.randi_range(20, 40)
	for k in ["t", "side", "up", "topAt", "taken", "gone", "blowAt", "grabAt", "blow"]:
		a.erase(k)
	tries.append(a)
	print("TRY " + JSON.stringify(a))
	a = null


func _read(S: SimState, t: int, foeUp: float) -> void:
	var me = S.fighters[0]
	var foe = S.fighters[1]
	if S.tick % 6 == 0 and _gap(S) <= reach and foe.state != "launched" and foe.state != "dropped":
		heights.append(_up(S, foe))
	if a == null:
		return
	var holding: bool = int(a.up) < 0
	var ends: Array = []
	for e in S.out.fx:
		if e.type == "launch_plan" and int(e.target) == 1 and str(a.plan) == "":
			a.plan = str(e.chosen)
			a.landUp = snappedf(foeUp, 0.1)
		elif e.type == "damage" and int(e.victim) == 0 and int(e.attacker) == 1:
			a.blow = (str(e.weight) + " blow") if str(e.weight) != "" else str(e.kind)
			a.blowAt = t
		elif e.type == "damage" and int(e.victim) == 1 and int(e.attacker) == 0 and not holding and str(e.kind) == "guard":
			ends.append([5, "guarded"])
		elif e.type == "cue":
			var k: String = str(e.kind)
			var x: String = str(e.text)
			if int(e.actor) == 1:
				if (k == "grapple_catch" and x == "tell") or (k == "grapple_clinch" and x == "start"):
					a.grabAt = t
				continue
			if int(e.actor) != 0:
				continue
			if k == "stick_start" or k == "charge_plant":
				a.began = true
			elif k == "stick_full_send":
				ends.append([9, str(e.source)])
			elif k == "windup" and x == "end":
				ends.append([int(e.k), str(e.reason)])
			elif k == "charge_drop":
				ends.append([4 if x == "reach" else 3, x])
			elif k == "stick_refused":
				ends.append([3, "refused: " + str(e.source)])
			elif k == "stagger" and x == "perfect_block":
				ends.append([5, "perfect-blocked"])
	a.stage = maxi(int(a.stage), DirBeamMove.stage(me))
	a.of = maxi(int(a.of), DirBeamMove._g(me, DirBeamMove.M_COUNT))
	if holding and not bool(a.top) and _top(me):
		a.top = true
		a.topAt = t
	for en in ends:
		var how: int = en[0]
		if how == 9:
			_end("sent", str(en[1]))
		elif how == 5:
			_end(str(en[1]), "")
		elif how == 4:
			_end("dodged" if str(en[1]) == "dodged" else "out of reach", str(en[1]))
		elif how == 2 or how == 3:
			var by: String = "a grab" if t - int(a.grabAt) <= 60 else ("a " + str(a.blow) if t - int(a.blowAt) <= 3 else str(en[1]))
			_end("broken by a blow" if by.begins_with("a ") else "taken by the game", by)
	var pex = S.dirS.ex
	if not holding and str(a.end) == "" and pex != null and pex.A == me and not DirBrawl.isBrawl(pex) and t <= int(a.up) + 40:
		_end("lost blow", "let go 2.7 to 3.5 bh away" if float(a.relDist) >= 2.7 and float(a.relDist) <= 3.5 else "at another distance, " + str(a.rel))
	if holding:
		if bool(a.began) and str(a.end) == "":
			a.gone = 0 if _alive(S) else int(a.gone) + 1
			if int(a.gone) >= GONE:
				var by2: String = "a grab" if t - int(a.grabAt) <= 60 else ("a " + str(a.blow) if t - int(a.blowAt) <= 6 else ("stunned" if me.stunTicks > 0 else "no word from the game"))
				_end("broken by a blow" if by2.begins_with("a ") else "taken by the game", by2)
		elif not bool(a.began) and t - int(a.t) > 60:
			_end("never started", _doing(S, me))
		if str(a.end) != "":
			a.taken = true
	else:
		if foe.state == "launched" and foe.slide > 0.0 and str(a.plan) != "":
			a.skids = true
		if (str(a.end) != "" and str(a.end) != "sent") or t > int(a.up) + AFTER or S.game.ko != null:
			_end("nothing seen", "")
			_done(S, t)
		elif str(a.end) == "sent" and str(a.plan) != "" and (bool(a.skids) or (t > int(a.up) + 40 and foe.state != "launched")):
			_done(S, t)


func _step(S: SimState) -> void:
	hub.set_humans(true, false)
	hub.set_struggle(0, SimDir.inStruggle(S, S.fighters[0]))
	var its: Array = [hub.intent(0), null]
	var pausing: bool = S.pause.left > 0
	if SimCore.step(S, its):
		hub.consumed()
	elif pausing:
		if S.pause.left > 0:
			hub.drop_edges()
		else:
			hub.resume()
	hub.on_events(S.out.fx)


func _count(key: String, of: Array) -> String:
	var d := {}
	for x in of:
		d[str(x[key])] = int(d.get(str(x[key]), 0)) + 1
	var ks: Array = d.keys()
	ks.sort_custom(func(p, q): return int(d[p]) > int(d[q]))
	var out: PackedStringArray = []
	for k in ks:
		out.append("%s %d" % [k, d[k]])
	return ", ".join(out)


func _init() -> void:
	if _arg("throw", "") != "":
		DirStick.throwForce = int(_arg("throw", "1"))
	low = float(_arg("low", "1"))
	reach = float(_arg("reach", "4"))
	wait = int(_arg("wait", "0"))
	fight = _arg("play", "fight") == "fight"
	var level: String = _arg("level", "medium")
	var tier: int = int(_arg("tier", "3"))
	SimInputData.load_and_apply()
	var secs: float = 0.0
	var how := {"won": 0, "lost": 0, "time": 0}
	for m in range(int(_arg("n", "6"))):
		var seed_: int = int(_arg("seed", "101")) + m
		hub = SimInputHub.new()
		var su: Dictionary = hub.setup()
		for kv in [["horde", false], ["intro", false], ["planet", 7], ["touch", 3], ["planetGen", 3], ["planetSize", "medium"], ["aiLevel", level]]:
			su[kv[0]] = kv[1]
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, seed_, {"p1": false, "p2": true}, su)
		SimGolden.applyArm("swap" if seed_ % 2 == 0 else "default", S.fighters)
		hub.set_pad_has_right_stick(0, true)
		hub.pad_button(0, "west", true)   # one press, so pad 0 drives slot 0
		hub.pad_button(0, "west", false)
		for f in S.fighters:
			f.tier = tier
			f.power = 50.0
		a = null
		next_at = 30
		flick_to = -1
		lb = false
		was = false
		gone_for = 999
		rng.seed = seed_ * 7919 + 13
		var res: String = "time"
		var n0: int = tries.size()
		for t in range(int(float(_arg("cap", "240")) * 60.0)):
			_drive(S, t)
			var foeUp: float = _up(S, S.fighters[1])
			_step(S)
			_read(S, t, foeUp)
			S.out.fx.clear()
			S.out.feed.clear()
			if S.game.ko != null:
				res = "lost" if S.game.ko == S.fighters[0] else "won"
				break
		if a != null:
			_end("the match ended", "")
			_done(S, 0)
		how[res] += 1
		secs += S.T
		print("MATCH seed %d: %s in %.0f s, %d tries, tiers at the end %d and %d" % [seed_, res, S.T, tries.size() - n0, S.fighters[0].tier, S.fighters[1].tier])
		SimCore.dispose(S)
	var sent: Array = tries.filter(func(x): return str(x.end) == "sent")
	var along: Array = sent.filter(func(x): return str(x.why) == "throw")
	var fault: Array = tries.filter(func(x): return str(x.end) == "lost blow" and str(x.why).begins_with("let go 2.7"))
	var full: Array = tries.filter(func(x): return bool(x.top))
	var mins: float = maxf(0.01, secs / 60.0)
	print("SEEKER, computer %s, tier %d, %s between chances, low %.0f bh, reach %.0f bh, wait %d: %.1f minutes, matches %s" % [level, tier, "fights" if fight else "only walks", low, reach, wait, mins, str(how)])
	print("  chances %d, %.1f a minute; tries %d, %.1f a minute" % [chances, chances / mins, tries.size(), tries.size() / mins])
	print("  THROWN: %d of %d tries (%.0f%%), %.2f a minute; sent any way %d; the hold got to the top in %d" % [along.size(), tries.size(), 100.0 * along.size() / maxi(1, tries.size()), along.size() / mins, sent.size(), full.size()])
	print("  the known fault took %d; without those tries: %d of %d (%.0f%%)" % [fault.size(), along.size(), tries.size() - fault.size(), 100.0 * along.size() / maxi(1, tries.size() - fault.size())])
	print("  how they ended: %s" % _count("end", tries))
	print("  the word for each: %s" % _count("why", tries))
	print("  thrown, by what he met: %s; sent some other way: %s" % [_count("plan", along), _count("plan", sent.filter(func(x): return str(x.why) != "throw"))])
	print("  the rival at the push: %s" % _count("foe", tries))
	print("  the rival at the release: %s" % _count("rel", tries))
	heights.sort()
	var hs: PackedStringArray = []
	for lim in [0.25, 1.0, 2.0, 3.0, 5.0, 8.0]:
		var n: int = 0
		for h in heights:
			if float(h) <= lim:
				n += 1
		hs.append("%.2f bh %.0f%%" % [lim, 100.0 * n / maxi(1, heights.size())])
	print("  his height while in reach and not thrown, at or under: %s (%d reads)" % [", ".join(hs), heights.size()])
	print("SEEKER: done")
	quit(0)
