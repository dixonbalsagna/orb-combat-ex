extends SceneTree
## Game Design's bar for flying after the one you sent (docs/design/chase-in-pile-on.md section 4), in whole Pile-On runs from the places the game starts them: the same seeds with the
## chase off and on. Player one follows about half of what they send (lets the stick go, looks, pushes after it, presses 18 to 23 ticks after it left), mashes on with the stick as it was
## after a quarter, and turns to the next one after the rest; player two never follows anybody, so what two loses more is what the chases cost the partner. Both play the same way with the
## chase off. The body is filled again every tick, so nobody goes down. Needs Orb's state (tools/orb-state.mjs).
##   godot --headless --path . --script res://sim/director/tools/pile_chase_count.gd [-- --alone --hard --planets=7,9 --size=big --old --seeds=1,2 --waves=3]
## --forms=1,2,3,4: nothing but the speed limit (section 5): player one is held in each form at power 100 and plays until FORM_MIN chases have begun; it prints the fastest tick and how many
## presses began no chase because of the limit alone (without it, the same press would have flown). Game Design's line is 1 in 8; it's printed and never red.
## Rows are judged on two planets and eight seeds at least; a part prints "read".

const BH: float = 75.0
const JUMP: float = 60.0
const FAST: float = 100.0   # a flight whose longest step is over this many units is printed, for the film
const SEEDS: Array = [1017191, 2210477, 4400003, 5550123, 4400005, 6600007, 7700009, 8800011]
const FORM_MIN: int = 40   # chases a form
var _form: int = 0   # --forms: the form player one is held in, 0 as the match has it
var _alone: bool = false
var _old: bool = false
var _hard: bool = false   # --hard: the player's B is a tap or held to level 1, 2 or 3; else never past level 1
var _waves: int = 3
var _size: String = "big"
var _bad: int = 0
var _more: int = 0
var _jumps: bool = false   # --jumps: nothing but the players' steps of more than JUMP units up or down in a tick, the chase off
var _past: int = 0   # rows past their limit in a part that gives no verdict


func _init() -> void:
	var seeds: Array = SEEDS
	var planets: Array = [7, 9]
	var forms: Array = []
	for a in OS.get_cmdline_user_args():
		if a == "--hard":
			_hard = true
		elif a == "--jumps":
			_jumps = true
		elif a == "--alone":
			_alone = true
		elif a == "--old":
			_old = true
		elif a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(q): return int(q))
		elif a.begins_with("--planets="):
			planets = Array(a.substr(10).split(",")).map(func(q): return int(q))
		elif a.begins_with("--size="):
			_size = a.substr(7)
		elif a.begins_with("--forms="):
			forms = Array(a.substr(8).split(",")).map(func(q): return int(q))
		elif a.begins_with("--waves="):
			_waves = int(a.substr(8))
	var hd: Dictionary = SimHorde.data()
	if not bool(hd.play.hostWaves) or not bool(hd.toughByWave.enabled):
		print("PILE CHASE COUNT: the data isn't Orb's state, so nothing is counted")
		print("PILE CHASE COUNT: 1 row(s) failed")
		quit(1)
		return
	DirFinish.force = 1
	DirHorde.setChargeForce(1)
	DirBeamMove.setStrikeForce(1)
	DirInterrupt.data().target.enabled = true
	if not forms.is_empty():
		DirPileChase.force = 1
		for f in forms:
			_forms(int(f), planets, seeds)
		DirPileChase.force = -1
		print("PILE CHASE COUNT: %d row(s) failed" % _bad)
		quit(1 if _bad > 0 else 0)
		return
	if _jumps:
		DirPileChase.force = 0
		var J: Dictionary = _tally()
		for p in planets:
			for i in range(seeds.size()):
				_match(int(seeds[i]), int(p), 1 + i % 3, J)
		DirPileChase.force = -1
		for l in J.jumps:
			print(l)
		print("PILE CHASE JUMPS: %d steps of more than %.0f units up or down in a tick, in %.1f minutes of waves, %s; %d of them on a run's last tick, %d of those over a house, down %d; %d while climbing or flying a run, %d with no run before the step; chase off, planets %s" % [J.jumps.size(), JUMP, J.mins, "one player" if _alone else "two players", J.jlast, J.jroof, J.jdown, J.jrun, J.jfree, str(planets)])
		print("PILE CHASE COUNT: 0 row(s) failed")
		quit(0)
		return
	var sums: Array = [_tally(), _tally()]
	for on in [0, 1]:
		DirPileChase.force = on
		for p in planets:
			for i in range(seeds.size()):
				_match(int(seeds[i]), int(p), 1 + i % 3, sums[on])
	var ctl: Dictionary = _tally()   # the control: the chase on without its questions (is there anybody else, does it slide), the first two seeds of each planet
	DirPileChase.askForTests = false
	print("  the control's matches, the chase on without its questions:")
	for p in planets:
		for i in range(mini(2, seeds.size())):
			_match(int(seeds[i]), int(p), 1 + i % 3, ctl)
	DirPileChase.askForTests = true
	DirPileChase.force = -1
	_rows(sums[0], sums[1], ctl, planets.size() >= 2 and seeds.size() >= 8)
	print("PILE CHASE COUNT: %s; chase forced off, then on; finish, charge, strikes and the kept target forced on; every other switch as the data has it" % ("one player" if _alone else "two players"))
	if planets.size() < 2 or seeds.size() < 8:
		print("PILE CHASE COUNT: NO VERDICT, a part only (%d planet(s), %d seed(s)): %d row(s) are past their limit as they stand; the line below counts none of them" % [planets.size(), seeds.size(), _past])
	print("PILE CHASE COUNT: %d row(s) say nothing yet and need more seeds" % _more)
	print("PILE CHASE COUNT: %d row(s) failed" % _bad)
	quit(1 if _bad > 0 else 0)


func _forms(form: int, planets: Array, seeds: Array) -> void:
	_form = form
	var T: Dictionary = _tally()
	for i in range(seeds.size()):
		for p in planets:
			if int(T.starts) < FORM_MIN:
				_match(int(seeds[i]), int(p), 1 + i % 3, T)
	_form = 0
	var none: int = int(T.get("limited", 0))
	var long_: int = int(T.ends.get("miss long", 0))
	var lost: float = float(none + long_) / float(maxi(1, int(T.starts) + none))
	var top: float = _at(T.step, 1.0) if not T.step.is_empty() else 0.0
	_ok_form(int(T.starts) >= FORM_MIN and top <= float(T.get("most", 0.0)) + 0.5, "form %d, power 100, its own flat out %.1f units a tick: %d chases begun (%d at least), %d landed, the fastest tick %.1f (%.1f at most); presses that began none because of the limit alone: %d, chases over at %d ticks: %d; together %d of %d, %.1f in 100 (Game Design's line: 12.5%s)" % [form,
		T.get("flat", 0.0), T.starts, FORM_MIN, T.catches, top, T.get("most", 0.0), none, int(DirPileChase.cfg().flight.heldTicks), long_, none + long_, int(T.starts) + none, 100.0 * lost, "; OVER IT, for Game Design" if lost > 0.125 else ""])


func _ok_form(good: bool, what: String) -> void:
	_bad += 0 if good else 1
	print(("ok    " if good else "FAIL  ") + what)


func _tally() -> Dictionary:
	return {"runs": 0, "over": 0, "mins": 0.0, "lost": [0.0, 0.0], "rate": [], "rate2": [], "waves": [], "sends": 0, "starts": 0, "catches": 0, "ends": {}, "gap": [], "fly": [], "jumps": [], "jlast": 0, "jroof": 0, "jdown": 0, "jrun": 0, "jfree": 0, "live": [], "froze": 0, "frozehit": 0, "step": [], "own": [],
		"breaks": 0, "bodies": 0, "soon": 0, "first": 0, "habit": 0, "cut": 0, "after": 0, "whose": [], "bump": [], "broke": [], "plain": [], "chased": [], "would": [], "two": [], "bounced": [], "lent": 0, "stays": 0, "asked": 0, "asked2": 0, "follow": 0, "swings": 0, "twice": 0, "begun": 0, "flips": 0, "felled": 0, "fast": [], "cuts": [], "house": 0, "househit": 0, "turned": 0, "turnedhit": 0, "past": 0, "held": 0, "heldhit": 0, "tops": [], "by": {}, "refused": 0, "plan": []}


func _match(sd: int, planet: int, touch: int, T: Dictionary) -> void:
	# planet-gen: the old way on purpose with --old; the game's generation and size are merged in below
	var at: Dictionary = {"planet": planet}
	if not _old:
		at.merge({"planetGen": 3, "planetSize": _size})
	var b: Dictionary = WorldStarts.baked(at)
	at.merge({"arena": b.arena} if b.has("arena") else {"touch": touch})
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": _alone}, {"horde": true, "intro": false, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "waves": _waves, "aiLevel": "medium"}.merged(at))
	var pad: Array = [_newPad(), _newPad()]
	var lost: Array = [0.0, 0.0]
	var live: int = 0
	var wave0: int = S.tick
	var sent: Dictionary = {}   # a body player one broke with B, waiting for player one's next blow -> the tick it left
	var lent: Dictionary = {}   # a body lent to the partner -> its swings there
	var began: int = -1000
	var fly: Dictionary = {}    # the flight under way
	var c0: int = T.catches
	var low: Dictionary = {}    # an enemy whose finish said that it goes along the ground, or is meant to slide (its horde_finish event: cause, amount)
	var by: Dictionary = {}   # a body player one sent -> the blow and its level
	var road: Dictionary = {}   # an enemy finished and not down yet -> [whose, a chase has begun, would have been flown after, the others it bumped into]
	var bump: int = 0
	var broke: int = 0
	var marks: Array = []
	for t in range(90000):
		if S.horde.over != 0:
			break
		var A = S.fighters[0]
		var ins: Array = []
		for s in range(2):
			var P = S.fighters[s]
			if P.out:
				ins.append(null)
				continue
			if P.hp < P.maxhp:
				lost[s] += (P.maxhp - P.hp) / P.maxhp
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
			if _form > 0 and s == 0:
				P.tier = float(_form)
				P.power = 100.0
				T.most = maxf(float(T.get("most", 0.0)), DirPileChase.most(S, P))
				T.flat = maxf(float(T.get("flat", 0.0)), SimPower.flatFor(S, P) * SimConst.DT)
			ins.append(_pad(S, s, pad[s], t))
		var could: int = DirHorde.wouldPick(S, A)   # whom player one's press would hit, read before the step
		if ins[0] != null and (ins[0].light or ins[0].heavy or ins[0].sig):
			pad[0].press = S.tick
		live += 1 if S.horde.rest <= 0 else 0
		var B = pad[0].body
		var slid: bool = _slid(S, B, low)   # what player one sent last slides, before the step
		var high: float = DirFinish.height(S, B) / BH if B != null and not B.out and not slid and B.jContacts > 0 else -1.0   # it bounced up again, by itself
		marks = Array(S.horde.mark)
		var px: float = A.x
		var py: float = A.y
		var now: int = S.tick
		var pre: Dictionary = _look(S, A) if not fly.is_empty() else {}
		var lie: String = _lies(S, B)
		var lim: float = DirPileChase.limit(A)
		var on_: bool = DirPileChase.flying(A)   # (the tick a flight ends on is its own; the one after isn't)
		var after = DirPileChase.mine(S, A)   # whom a chase could go after, read before the step (chase off: nobody)
		var reach: bool = after != null and DirBands.dist(A, after) <= DirHorde.lungeReach(S)
		var cant: bool = reach and int(pad[0].press) == now and DirPileChase.on(S) and DirPileChase.ticks(S, A, after) <= 0
		if cant and _form > 0:
			DirPileChase.freeForTests = true
			T.limited = int(T.get("limited", 0)) + (1 if DirPileChase.ticks(S, A, after) > 0 else 0)
			DirPileChase.freeForTests = false
		var sentN: int = B.launchN if B != null else 0
		var clock: float = S.T
		var stood: Array = [_stand(S, 0), _stand(S, 1)] if _jumps else []
		SimCore.step(S, [ins[0], ins[1], null, null, null])
		for s in range(stood.size()):
			_jump(S, s, stood[s], T, "planet %d, seed %d, tick %d" % [planet, sd, now])
		var anew: bool = B != null and B.launchN != sentN   # the last hit sent it off on this step: a touch of the ground from before isn't one of this flight's
		if anew:
			slid = false
			high = -1.0
		T.refused += 1 if cant else 0
		pad[0].same = pad[0].same and _same(A, pad[0].bx, pad[0].by)
		if reach and pad[0].same and int(pad[0].press) == now and DirPileChase.points(A, after) >= 0:
			if could >= 0 and DirPileChase.points(A, after) == 1:
				T.asked += 1
			elif could < 0 and slid and after == B:
				T.asked2 += 1
		if not fly.is_empty():
			if fly.shut < 0 and A.rush == null and DirPileChase.flying(A):   # (its run is gone, and its blow still to come)
				fly.shut = now - began
				fly.due = A.hd.at - 1 - began
				fly.gone = DirPileChase.lost(S, A)
			fly.live += 1 if S.T > clock else 0   # (a standing picture's ticks aren't the flight's)
			var st: float = SimDetMath.hypot(SimWrap.sdx(px, A.x), A.y - py)
			var post: Dictionary = _look(S, A)
			if not pre.is_empty() and not post.is_empty():
				fly.house = fly.house or pre.house > -INF or post.house > -INF
				fly.turned = fly.turned or pre.off != post.off
			if on_ and st > lim + 0.05 and not fly.past:   # (0.05: its place is kept to a thousandth)
				fly.past = true
				T.tops.append("planet %d, seed %d, tick %d: %.0f units on tick %d, its limit %.0f; %s" % [planet, sd, began, st, now - began, lim, _why(S, pre, post, A, px, py)])
			if st > float(fly.step):
				fly.step = st
				fly.at = now - began
				fly.why = _why(S, pre, post, A, px, py) if st > FAST else ""
			fly.own = maxf(fly.own, SimDetMath.hypot(fly.body.vx, fly.body.vy) * SimConst.DT)
		var hits: Dictionary = {}   # the one bumped into on this step -> the sent one that did it, by the core's own event
		for e in S.out.fx:
			if e.type == "body_hit" and int(e.actor) >= SimHorde.seats and int(e.target) >= SimHorde.seats:
				bump += 1
				hits[S.fighters[int(e.target)]] = S.fighters[int(e.actor)]
			if e.type == "cue" and String(e.kind) == "horde_finish" and String(e.source) != "chase" and int(e.attacker) in [0, 1]:
				road[S.fighters[int(e.actor)]] = [int(e.attacker), false, false, {}]
				low.erase(S.fighters[int(e.actor)])
				if int(e.attacker) == 0:
					pad[0].bx = A.heldMx
					pad[0].by = A.heldMy
					pad[0].same = true
				if String(e.cause) == "low" or float(e.amount) > 0.0:
					low[S.fighters[int(e.actor)]] = true
		if anew:
			slid = _slid(S, B, low)   # (touches from the last hit on)
		for V in hits:
			if road.has(hits[V]):
				road[hits[V]][3][V] = true
		if pad[0].would != null and road.has(pad[0].would):
			road[pad[0].would][2] = true
		pad[0].would = null
		for e in S.out.fx:
			if e.type == "damage" and int(e.attacker) == 1 and int(e.victim) >= 0:
				sent.erase(S.fighters[int(e.victim)])   # (the partner's blow sends them now)
			if e.type == "damage" and int(e.attacker) == 0 and String(e.kind) in ["light", "medium", "heavy"] and int(e.victim) >= 0:
				var V = S.fighters[int(e.victim)]
				if sent.has(V):
					T.first += 1
					T.soon += 1 if now - int(sent[V]) < 12 else 0
					sent.erase(V)
			if e.type != "cue":
				continue
			var f = S.fighters[int(e.actor)] if int(e.actor) >= 0 and int(e.actor) < S.fighters.size() else null
			match String(e.kind):
				"horde_break":
					T.breaks += 1
					T.bodies += 1 if String(e.cause) == "body" else 0
					broke += 1 if String(e.cause) == "body" else 0
					if int(e.attacker) == 0 and String(e.cause) == "blow" and String(e.text) == "heavy" and DirHorde._tg(f, DirHorde.T_JSP) == 0:   # (a set piece keeps its own rule)
						sent[f] = now
						_sends(S, pad[0], f, now, T)
						by[f] = "a break, " + ("B tapped" if int(e.stage) <= 0 else "level %d" % int(e.stage))
				"horde_finish":
					sent.erase(f)
					if int(e.attacker) == 0 and String(e.source) != "chase":
						_sends(S, pad[0], f, now + int(e.n), T)
						by[f] = "a last hit, " + ["light", "B tapped or level 1", "level 2", "level 3"][clampi(int(e.stage), 0, 3)]
				"horde_wave":
					wave0 = now
				"horde_rest":
					T.waves.append(now - wave0)
				"horde_wind":
					if lent.has(f) and DirHorde._tg(f, DirPileChase.P_X) == 9:   # (lent by seat 0, its swing begun)
						lent[f] += 1
						T.swings += 1
						T.twice += 1 if int(lent[f]) > 1 else 0
				"horde_chase":
					match String(e.text):
						"start":
							if f == A:
								T.starts += 1
								if road.has(S.fighters[int(e.target)]):
									road[S.fighters[int(e.target)]][1] = true
								began = now
								T.plan.append(int(e.n))
								T.gap.append(float(e.amount))
								fly = {"body": S.fighters[int(e.target)], "step": 0.0, "own": 0.0, "at": 0, "from": float(e.amount), "how": String(e.source), "why": "", "house": false, "turned": false, "past": false, "live": 0, "shut": -1, "due": 0, "gone": false}
								if String(e.source) == "last" and pad[0].same and could >= 0 and now - int(pad[0].press) <= 2:
									T.habit += 1
									T.whose.append("planet %d, seed %d, tick %d: pressed %d ticks before it set off, the other %.1f bh off" % [planet, sd, now, now - int(pad[0].press), DirBands.dist(A, S.fighters[could]) / BH])
								if String(e.source) == "last" and slid:
									T.after += 1
									T.cut += 1 if pad[0].same else 0
									if pad[0].same:
										T.cuts.append("planet %d, seed %d, tick %d, script %s: pressed %d ticks before, somebody else to hit %s; it %s before the step, %s after; the game says it slides: %s, the stick was pushed since: %s; the stick at the blow (%.2f, %.2f) as the count has it, (%.2f, %.2f) as the game has it, now (%.2f, %.2f)" % [planet, sd, now, pad[0].mode, now - int(pad[0].press), could >= 0,
											lie, _lies(S, B), DirPileChase.slides(S, B), DirPileChase._g(A, DirPileChase.P_FR) == 1 or DirPileChase._turned(A), pad[0].bx, pad[0].by, DirPileChase._g(A, DirPileChase.P_SX) / 1000.0, DirPileChase._g(A, DirPileChase.P_SY) / 1000.0, A.heldMx, A.heldMy])
								if String(e.source) == "last" and high >= 0.0:
									T.bounced.append("planet %d, seed %d, tick %d, %.1f bh up, stick %s" % [planet, sd, now, high, "pushed" if pad[0].mode == "follow" else "held"])
						"owed":
							if String(e.source) == "partner":
								T.lent += 1
								T.begun += 1 if int(f.hd.phase) == 3 and int(f.hd.at) - now < 13 else 0
								lent[f] = 0
							else:
								T.follow += 1
						_:
							if f == A:
								var how: String = String(e.text) + (" " + String(e.source) if String(e.text) != "catch" else "")
								T.ends[how] = int(T.ends.get(how, 0)) + 1
								T.catches += 1 if String(e.text) == "catch" else 0
								if not fly.is_empty():
									T.fly.append(now - began)
									T.live.append(int(fly.live))
									T.froze += 1 if int(fly.live) < now - began else 0
									T.frozehit += 1 if int(fly.live) < now - began and String(how) == "catch" else 0
									if int(fly.live) > int(DirPileChase.cfg().flight.maxTicks):
										T.get_or_add("late", []).append([int(fly.live), "planet %d, seed %d, tick %d: %d live ticks, ended: %s; its run %s" % [planet, sd, began, fly.live, how, "there to the end" if fly.shut < 0 else "gone from tick %d on, the blow then due on tick %d, its body %s" % [fly.shut, fly.due, "gone as well" if fly.gone else "still there"]]])
									T.step.append(fly.step)
									T.own.append(fly.own)
									var twice: float = DirPileChase.most(S, A) + 1.0
									var line: Array = T.by.get(by.get(fly.body, "unknown"), [0, 0, 0.0])
									T.by[by.get(fly.body, "unknown")] = [int(line[0]) + 1, int(line[1]) + (1 if float(fly.step) > twice else 0), maxf(float(line[2]), float(fly.step))]
									if float(fly.step) > FAST:
										T.fast.append([fly.step, fly.from, "planet %d, seed %d, tick %d: %.0f units on tick %d of %d, from %.1f bh off, the enemy's own %.0f, after a %s, ended: %s; %s" % [planet, sd, began, fly.step, fly.at, now - began, fly.from, fly.own, "last hit" if fly.how == "last" else "break", how, fly.why]])
									T.past += 1 if fly.past else 0
									if int(fly.live) > int(DirPileChase.cfg().flight.maxTicks):
										T.held += 1
										T.heldhit += 1 if String(how) == "catch" else 0
									T.house += 1 if fly.house else 0
									T.househit += 1 if fly.house and float(fly.step) > FAST else 0
									T.turned += 1 if fly.turned else 0
									T.turnedhit += 1 if fly.turned and float(fly.step) > FAST else 0
								fly = {}
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			if lent.has(f) and (f.out or S.horde.mark[k] != 1 or DirHorde._tg(f, DirPileChase.P_X) == 0):
				T.stays += 1 if not f.out and S.horde.mark[k] == 1 else 0   # given back, and by today's own rule at the partner's again
				lent.erase(f)
			elif not f.out and marks[k] == 0 and S.horde.mark[k] == 1 and not lent.has(f) and now - began <= 150:
				T.flips += 1
		for V in road.keys():
			if V.out or not DirFinish.sent(V) and not DirFinish.held(V):
				_down(T, road[V])
				road.erase(V)
		S.out.fx.clear()
		S.out.feed.clear()
	for V in road:
		_down(T, road[V])
	T.bump.append(bump)
	T.broke.append(broke)
	if S.horde.over == 1:
		T.waves.append(S.tick - wave0)
		T.over += 1
	var mins: float = maxf(1.0, float(live)) / 3600.0
	T.runs += 1
	T.mins += mins
	T.felled += S.horde.felled
	for s in range(2):
		T.lost[s] += lost[s]
	T.rate.append(100.0 * (float(lost[0]) + float(lost[1])) / mins)
	T.rate2.append(100.0 * float(lost[1]) / mins)
	print("%s chase %s, planet %d%s, seed %d: %.1f min of waves, over %d; body lost a minute, in 100: %.1f and %.1f; %d felled; %d chases met" % ["  ok  " if S.horde.over == 1 else "  FAIL", "on" if DirPileChase.force == 1 else "off", planet,
		" (the first kind)" if _old else "", sd, mins, S.horde.over, 100.0 * float(lost[0]) / mins, 100.0 * float(lost[1]) / mins, S.horde.felled, int(T.catches) - c0])
	SimCore.dispose(S)


## Player one's flight as it stands: where it is, the place it goes to and the body there, how far it still is, how far it lies behind its own clock (DirPileChase.eased), and the height a house
## under way holds it at (DirWalls.need; -INF, no house). Reads only, between two steps.
func _look(S: SimState, A) -> Dictionary:
	var r = A.rush
	if r == null or r.tgt == null or not DirPileChase.flying(A) or r.dur <= 0.0:
		return {}
	var tx: float = SimWrap.wrap(r.tgt.x + r.off)
	var ty: float = DirHorde._endY(S, A, r.tgt, r.off)
	var k: int = DirPileChase.flown(S, A)
	var all: int = maxi(1, k + A.hd.at - S.tick)
	var whole: float = SimDetMath.hypot(SimWrap.sdx(r.x0, tx), ty - r.y0)
	var still: float = SimDetMath.hypot(SimWrap.sdx(A.x, tx), ty - A.y)
	var was: float = DirPileChase._ease(clampf(float(k) / float(all), 0.0, 1.0))
	return {"tx": tx, "ty": ty, "bx": r.tgt.x, "by": r.tgt.y, "off": r.off, "at": A.hd.at, "behind": still - (1.0 - was) * whole, "plan": (DirPileChase._ease(clampf(float(k + 1) / float(all), 0.0, 1.0)) - was) * whole,
		"house": DirWalls.need(S, r.x0, r.y0, tx, ty, A.x, A.z) if S.wallsOn else -INF, "y": A.y}


## What a long step is made of, in units: what the clock had planned, what it made up, how far the body and the place beside it moved, and whether a house is under way.
func _why(_S: SimState, a: Dictionary, b: Dictionary, A, px: float, py: float) -> String:
	var way: String = "it went %.0f across, %.0f up" % [SimWrap.sdx(px, A.x), A.y - py]
	if a.is_empty():
		return way + ", no flight before that step"
	var t: String = way + "; planned %.0f, behind its clock before it %.0f" % [a.plan, a.behind]
	if b.is_empty():
		return t + ", the flight over with it"
	t += "; the enemy moved %.0f, the place beside it %.0f, the side %.0f to %.0f, the blow's tick moved %d" % [SimDetMath.hypot(SimWrap.sdx(a.bx, b.bx), b.by - a.by), SimDetMath.hypot(SimWrap.sdx(a.tx, b.tx), b.ty - a.ty), a.off, b.off, int(b.at) - int(a.at)]
	return t + ("; a house under way (%s before, %s after)" % [_over(a), _over(b)] if a.house > -INF or b.house > -INF else "; no house under way")


func _over(a: Dictionary) -> String:
	return "%.0f units over the height it asks for" % (a.y - a.house) if a.house > -INF else "none"


## Where a player stands before a step, and the run they're on: how far it still has to go, to where, and whether a roof is under them.
func _stand(S: SimState, s: int) -> Dictionary:
	var A = S.fighters[s]
	if A.out:
		return {}
	var d: Dictionary = {"x": A.x, "y": A.y, "state": A.state, "run": A.rush, "left": -1.0, "over": 0.0, "at": A.hd.at - S.tick if A.hd.at != 0 else -1, "roof": String(WorldStructures.standingAt(S, A.x, A.y, A.z).get("kind", "")) == "roof", "way": false}
	var r = A.rush
	if r != null and r.tgt != null:
		var tx: float = SimWrap.wrap(r.tgt.x + r.off)
		var ty: float = DirHorde._endY(S, A, r.tgt, r.off)
		d.left = SimDetMath.hypot(SimWrap.sdx(A.x, tx), ty - A.y)
		d.over = A.y - ty
		d.way = S.wallsOn and r.dur > 0.0 and DirWalls.need(S, r.x0, r.y0, tx, ty, A.x, A.z) > -INF
	return d


func _jump(S: SimState, s: int, b: Dictionary, T: Dictionary, at: String) -> void:
	var A = S.fighters[s]
	if b.is_empty() or A.out or absf(A.y - float(b.y)) <= JUMP:
		return
	var last: bool = b.run != null and A.rush == null
	var house: bool = b.roof or b.way
	T.jlast += 1 if last else 0
	T.jroof += 1 if last and house else 0
	T.jdown += 1 if last and house and A.y < float(b.y) else 0
	T.jrun += 1 if b.run != null and not last else 0
	T.jfree += 1 if b.run == null else 0
	T.jumps.append("  JUMP %s, player %d: %.1f units up, %.1f across; %s before, %s after; %s; a roof under them before: %s, a house on the run's way: %s, after the step in a house: %s, over the ground %.0f" % [at, s + 1, A.y - float(b.y), SimWrap.sdx(b.x, A.x), b.state, A.state,
		"no run before" if b.run == null else "a run before the step (%s after), %.0f units of way left, %.0f over the place it goes to, the blow in %d ticks" % ["gone" if last else "still on", b.left, b.over, b.at], b.roof, b.way,
		DirWalls.inside(S, A.x, A.y, A.z) != null, A.y - SimFighter.floorFor(S, A, A.x, A.z)])


## Whether the body player one sent last slides: it's meant to and digs, or it has touched the ground since it was sent and is low over it.
func _slid(S: SimState, B, low: Dictionary) -> bool:
	return B != null and not B.out and ((WorldContact.trenchShare(B) > 0.0 and low.has(B)) or (B.jContacts > 0 and DirFinish.height(S, B) < float(DirFinish.cfg().line.low.underBh) * BH))


## How the body player one sent last lies: its height, its touches of the ground, a slide's mark.
func _lies(S: SimState, B) -> String:
	if B == null or B.out:
		return "gone"
	return "%.2f bh up, %d touches, slide mark %s, %s" % [DirFinish.height(S, B) / BH, B.jContacts, DirPileChase._g(B, DirPileChase.P_LOW) == 1, B.state]


## A finished enemy is down: how many others it bumped into, kept by whose it was and whether it was flown after.
func _down(T: Dictionary, v: Array) -> void:
	(T.two if int(v[0]) == 1 else (T.chased if v[1] else T.plain)).append(v[3].size())
	if v[2]:
		T.would.append(v[3].size())


func _newPad() -> Dictionary:
	return {"n": 0, "want": 0, "hold": 0, "sx": 0.0, "sy": 0.0, "last": 0, "mode": "", "body": null, "left": 0, "due": 0, "btn": 0, "press": -100, "would": null, "bx": 0.0, "by": 0.0, "same": false, "keep": -100}


## Player one has sent a body away, which leaves at tick `left`: what they do about it.
func _sends(S: SimState, p: Dictionary, body, left: int, T: Dictionary) -> void:
	T.sends += 1
	var q: float = SimRng.keyed(int(S.game.seed), "chaser", left)
	p.keep = -100
	p.mode = "follow" if q < 0.5 else ("held" if q < 0.75 else "")
	p.body = body
	p.left = left
	p.due = 18 + int(q * 9973.0) % 6
	p.btn = int(q * 7919.0) % 3


## Whether A's stick still is where it was at the blow, (x, y): not let go and not turned past turnDeg since, or at rest as it was. Read here by itself, not asked of the game's own rule.
func _same(A, x: float, y: float) -> bool:
	var past: float = float(DirHorde._tc().stickPast)
	var L: float = SimDetMath.hypot(A.heldMx, A.heldMy)
	var L0: float = SimDetMath.hypot(x, y)
	if L0 <= past or L <= past:
		return L0 <= past and L <= past
	return x * A.heldMx + y * A.heldMy >= SimDetMath.cos(float(DirPileChase.cfg().turnDeg) * SimMathx.PI / 180.0) * L * L0


func _push(i: SimIntent, dx: float, dy: float) -> void:
	var d: float = maxf(1.0, SimDetMath.hypot(dx, dy))
	i.mx = clampf(dx / d, -1.0, 1.0)
	i.my = clampf(dy / d, -1.0, 1.0)


## A pad: at its target, X and Y until it breaks, one to four blows, then B with the stick at rest, toward, or up and toward (finish_count's, shorter). Player one's looks after what it sent.
func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.hd.phase == 7:
		return i
	if p.mode != "":
		var since: int = S.tick - int(p.left)
		var B = p.body
		if since > 45 and not DirPileChase.flying(A) or B.out or not (B.state in ["launched", "juggled"]):
			p.mode = ""
		elif p.mode == "held":
			i.mx = p.sx
			i.my = p.sy
			i.light = t % 7 == s
			return i
		else:
			if since >= 8:
				_push(i, SimWrap.sdx(A.x, B.x), B.y - A.y)
			if since == int(p.due):
				p.would = B
				i.light = p.btn == 0
				i.heavy = p.btn == 1
				i.sig = p.btn == 2
			return i
	var k: int = S.horde.mark[s]
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		i.light = S.horde.rest <= 0 and A.hd.at == 0 and t % 7 == s
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:
		p.hold -= 1
		p.keep = S.tick
		i.sigHeld = p.hold > 0
		i.mx = p.sx
		i.my = p.sy
		return i
	if int(p.keep) >= 0 and (A.hd.at != 0 or DirFinish.holding(A) or S.tick - int(p.keep) <= 2):   # its B is on the way: the stick stays where it was at the press, up to the blow and through its hold
		i.mx = p.sx
		i.my = p.sy
		return i
	p.keep = -100
	if d > 2.0 * BH:
		_push(i, dx, dy)
	if A.hd.at != 0 or t % 7 != s:
		return i
	if not DirHorde.broken(M):
		p.n = 0
		if d < 4.0 * BH:
			var heavy: bool = SimRng.keyed(int(S.game.seed), "breaker", t * 2 + s) < 0.2   # one in five with B, so some break by it
			i.sig = heavy
			i.light = not heavy and (t / 7) % 3 != 0
			i.heavy = not heavy and not i.light
			p.sx = i.mx
			p.sy = i.my
			p.keep = S.tick if heavy else -100
		return i
	if p.last != k * 100000 + S.horde.felled:
		p.last = k * 100000 + S.horde.felled
		p.n = 0
		p.want = int(SimRng.keyed(int(S.game.seed), "pad", t * 2 + s) * 4.0)
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	var way: int = (t / 7) % 3
	p.sx = 0.0 if way == 0 else (fw if way == 1 else 0.7 * fw)
	p.sy = 0.7 if way == 2 else 0.0
	i.sig = true
	i.sigHeld = true
	p.hold = ([2, 32, 56, 88] if _hard else [2, 2, 14, 32])[(t / 35) % 4]
	i.mx = p.sx
	i.my = p.sy
	return i


# ------------------------------------------------------------------------------------------------------------------------------ the rows

func _row(good: bool, whole: bool, what: String) -> void:
	print(("  read  " if not whole else ("  ok    " if good else "  FAIL  ")) + "PC| " + what + ("" if whole or good else "  <- PAST ITS LIMIT as it stands"))
	_past += 1 if not whole and not good else 0
	_bad += 1 if whole and not good else 0


## A row that chance alone could move further than its limit says nothing: it needs more seeds, whichever side it fell on.
func _judge(good: bool, whole: bool, by: float, limit: float, what: String) -> void:
	var says: String = what + ("; by chance alone not known, one seed" if by == INF else "; by chance alone +-%.1f" % by)
	if whole and by > limit:
		_more += 1
		print("  MORE  PC| " + says + ": more than the limit of %.0f, it says nothing yet" % limit)
	else:
		_row(good, whole, says)


func _mean(a: Array) -> float:
	return a.reduce(func(x, y): return x + y, 0.0) / maxf(1.0, float(a.size()))


func _at(a: Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var c: Array = a.duplicate()
	c.sort()
	return float(c[mini(c.size() - 1, int(q * float(c.size())))])


## How far off a change of the mean could be by chance alone: the spread of the differences, seed by seed, in 100 of what it was.
func _chance(a: Array, b: Array) -> float:
	if mini(a.size(), b.size()) < 2:
		return INF
	var d: Array = []
	for i in range(mini(a.size(), b.size())):
		d.append(float(b[i]) - float(a[i]))
	var m: float = _mean(d)
	return 100.0 * sqrt(d.reduce(func(x, y): return x + (y - m) * (y - m), 0.0) / maxf(1.0, float(d.size() - 1)) / maxf(1.0, float(d.size()))) / maxf(0.001, _mean(a))


## The same for a mean of a against a mean of b, one by one and not in pairs, in 100 of b's.
func _apart(a: Array, b: Array) -> float:
	if mini(a.size(), b.size()) < 2 or _mean(b) <= 0.0:
		return INF
	var sum: float = 0.0
	for c in [[a, 1.0], [b, _mean(a) / _mean(b)]]:
		var m: float = _mean(c[0])
		sum += float(c[1]) * float(c[1]) * float(c[0].reduce(func(x, y): return x + (y - m) * (y - m), 0.0)) / float(c[0].size() - 1) / float(c[0].size())
	return 100.0 * sqrt(sum) / _mean(b)


func _rows(O: Dictionary, N: Dictionary, C: Dictionary, whole: bool) -> void:
	var up: Callable = func(a: float, b: float) -> float: return 100.0 * (b / maxf(0.001, a) - 1.0)
	_row(int(O.over) == int(O.runs) and int(N.over) == int(N.runs), true, "every run ended as a won one: off %d of %d, on %d of %d" % [O.over, O.runs, N.over, N.runs])
	_row(int(O.starts) == 0 and int(N.catches) >= 30, whole, "chases that landed: %d (30 at least), of %d begun and %d enemies sent; with the chase off %d. Ends: %s" % [N.catches, N.starts, N.sends, O.starts, N.ends])
	var lo: float = float(O.lost[0] + O.lost[1]) / float(O.mins)
	var ln: float = float(N.lost[0] + N.lost[1]) / float(N.mins)
	_judge(up.call(lo, ln) >= -5.0, whole, _chance(O.rate, N.rate), 5.0, "body lost a minute of waves, %s: %.1f to %.1f in 100 of a body, %+.1f in 100 (at most 5 lower)" % ["one player" if _alone else "both players together", 100.0 * lo, 100.0 * ln, up.call(lo, ln)])
	if not _alone:
		var po: float = float(O.lost[1]) / float(O.mins)
		var pn: float = float(N.lost[1]) / float(N.mins)
		_judge(up.call(po, pn) <= 20.0, whole, _chance(O.rate2, N.rate2), 20.0, "the partner's own loss a minute (player two, who never chases): %.1f to %.1f, %+.1f in 100 (at most 20 more)" % [100.0 * po, 100.0 * pn, up.call(po, pn)])
	var wo: float = _mean(O.waves)
	var wn: float = _mean(N.waves)
	_row(absf(up.call(wo, wn)) <= 10.0, whole, "a wave's length: %.0f to %.0f ticks, %+.1f in 100 (within 10), %d and %d waves" % [wo, wn, up.call(wo, wn), O.waves.size(), N.waves.size()])
	var so: float = 100.0 * float(O.bodies) / maxf(1.0, float(O.breaks))
	var sn: float = 100.0 * float(N.bodies) / maxf(1.0, float(N.breaks))
	_row(sn <= 20.0, whole, "enemies broken open by a flying body, of all broken: %.1f to %.1f in 100 (20 at most), %d of %d" % [so, sn, N.bodies, N.breaks])
	var each: float = 100.0 * _mean(N.chased) / maxf(0.001, _mean(N.plain))
	_judge(each >= 50.0, whole, _apart(N.chased, N.plain), 50.0, "others bumped into by a chased enemy, from the send until they're down: %.2f each (%d), one sent and not chased %.2f (%d): %.0f in 100 (at least 50)" % [_mean(N.chased), N.chased.size(), _mean(N.plain), N.plain.size(), each])
	var most: float = 25.0 if _alone else 15.0
	for b in [["others bumped into by any sent body", O.bump, N.bump], ["enemies broken open by a flying body", O.broke, N.broke]]:
		var u: float = up.call(_mean(b[1]), _mean(b[2]))
		_judge(u >= -most, whole, _chance(b[1], b[2]), most, "%s, a match: %.1f to %.1f, %+.1f in 100 (at most %.0f fewer)" % [b[0], _mean(b[1]), _mean(b[2]), u, most])
	if not _alone:
		_row(int(N.lent) <= int(N.starts) and int(N.twice) == 0 and int(N.begun) == 0, whole, "swings a chase brought the partner: %d enemies lent for %d chases, %d swings, %d with a second one, %d already begun; given back, and at the partner's again by today's own rule (30 bh): %d" % [N.lent, N.starts, N.swings, N.twice, N.begun, N.stays])
	_row(int(N.habit) == 0 and int(N.asked) > 0, whole, "chases after a last hit with the stick only still held, while the same press could have hit somebody: %d, of %d such presses" % [N.habit, N.asked])
	if int(N.cut) == 0 and int(N.asked2) == 0:
		_more += 1 if whole else 0
		print("  MORE  PC| chases of a sliding enemy with the stick only still held, or at rest: nothing yet, there was no such press with nobody else to hit; with a stick pushed after them: %d" % int(N.after))
	else:
		_row(int(N.cut) == 0, whole, "chases of a sliding enemy with the stick only still held, or at rest: %d, of %d such presses with nobody else to hit; with a stick pushed after them: %d" % [N.cut, N.asked2, int(N.after) - int(N.cut)])
	_row(int(C.habit) > 0 and int(C.cut) > 0, whole, "  control, the same stick without the game's questions, in %d matches: %d chases with somebody else to hit (of %d such presses), %d of a sliding enemy (of %d); both have to be more than 0" % [C.runs, C.habit, C.asked, C.cut, C.asked2])
	_row(int(N.soon) == 0 and int(O.soon) > 0, whole, "enemies player one sent off with a breaking B and hit again before 12 ticks: %d of %d; with the chase off, where it has to happen, %d of %d" % [N.soon, N.first, O.soon, O.first])
	print("  print PC| enemies marked at player one who went to player two within 150 ticks of a chase by today's own rules (30 bh, or the player gone): %d; enemies who flew after: %d" % [N.flips, N.follow])
	for w in N.whose:
		print("  print PC| the stick only held, and the press could have hit somebody: " + String(w))
	for r in [["off", O], ["on", N]]:
		var d: Dictionary = r[1]
		print("  print PC| chase %s, others bumped into by each enemy finished: player one's not flown after %.2f (%d), flown after %.2f (%d), of all those the pad went after in time, chase or not, %.2f (%d); player two's %.2f (%d)" % [r[0], _mean(d.plain), d.plain.size(), _mean(d.chased), d.chased.size(), _mean(d.would), d.would.size(), _mean(d.two), d.two.size()])
	print("PCS| " + JSON.stringify([O, N, C]))   # (for adding up the parts of a count)
	print("  print PC| chased after a real bounce, 1 bh or more over the ground: %d%s" % [N.bounced.size(), "; the first: " + String(N.bounced[0]) if not N.bounced.is_empty() else ""])
	print("  print PC| the flight: from %.1f bh off (one in ten over %.1f), %.0f ticks (one in ten over %.0f); its longest step %.0f units (one in ten over %.0f, the longest %.0f), the enemy's own %.0f (one in ten over %.0f)" % [_at(N.gap, 0.5), _at(N.gap, 0.9),
		_at(N.fly, 0.5), _at(N.fly, 0.9), _at(N.step, 0.5), _at(N.step, 0.9), _at(N.step, 1.0), _at(N.own, 0.5), _at(N.own, 0.9)])
	var f: Array = N.fast.duplicate()
	f.sort_custom(func(x, y): return x[0] > y[0] or (x[0] == y[0] and String(x[2]) < String(y[2])))
	var far: Array = f.map(func(x): return x[1])
	print("  print PC| flights with a step over %.0f units: %d of %d, from %.1f bh off (the nearest %.1f, the farthest %.1f)" % [FAST, f.size(), N.step.size(), _at(far, 0.5), _at(far, 0.0), _at(far, 1.0)])
	print("  print PC| ... with a house under way %d of the %d flights that had one, without %d of %d; with the side changed on the way %d of %d" % [N.househit, N.house, f.size() - int(N.househit), N.step.size() - int(N.house), N.turnedhit, N.turned])
	_row(_at(N.live, 1.0) <= float(DirPileChase.cfg().flight.heldTicks), true, "a flight's live ticks, the longest: %.0f (%d at most); with the ticks of a standing picture %.0f; %d of %d flights had a standing picture in them, %d of those met" % [_at(N.live, 1.0), int(DirPileChase.cfg().flight.heldTicks), _at(N.fly, 1.0), N.froze, N.fly.size(), N.frozehit])
	print("  print PC| flights longer than %d live ticks, held up on their way: %d of %d, the longest %.0f; %d of them landed, %d ended as a miss at the %d ticks a flight may take in all" % [int(DirPileChase.cfg().flight.maxTicks), N.held, N.fly.size(), _at(N.live, 1.0), N.heldhit, int(N.ends.get("miss long", 0)), int(DirPileChase.cfg().flight.heldTicks)])
	var late: Array = N.get("late", [])
	late.sort_custom(func(x, y): return x[0] > y[0])
	for x in late.slice(0, 12):
		print("  print PC|   " + String(x[1]))
	_row(int(N.past) == 0, true, "flights with a step past their own limit: %d of %d (0)" % [N.past, N.fly.size()])
	var over: int = 0
	for x in N.by:
		over += int(N.by[x][1])
		print("  print PC| flights after %s: %d, %.2f a minute; faster than the most of %.0f a tick %d, %.2f a minute; the longest step %.0f units" % [x, N.by[x][0], int(N.by[x][0]) / maxf(N.mins, 0.01), DirPileChase.most(), N.by[x][1], int(N.by[x][1]) / maxf(N.mins, 0.01), N.by[x][2]])
	_row(over == 0, true, "flights with a step over the most any chase may be, %.0f units a tick: %d of %d (0), the longest %.1f" % [DirPileChase.most(), over, N.fly.size(), _at(N.step, 1.0)])
	print("  print PC| planned for more than %d ticks: %d of %d, the longest plan %.0f (%d at most); presses that began no chase because it couldn't be met in time: %d; the player's B %s" % [int(DirPileChase.cfg().flight.maxTicks), N.plan.filter(func(n): return int(n) > int(DirPileChase.cfg().flight.maxTicks)).size(), N.plan.size(), _at(N.plan, 1.0), int(DirPileChase.cfg().flight.heldTicks), N.refused, "a tap or held to level 1, 2 or 3 (--hard)" if _hard else "never held past level 1"])
	for x in N.tops.slice(0, 10):
		print("  print PC|   " + String(x))
	for x in N.cuts:
		print("  print PC| a sliding enemy chased with the stick held: " + String(x))
	for x in f.slice(0, 10):
		print("  print PC|   " + String(x[2]))
