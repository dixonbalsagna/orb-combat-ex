extends SceneTree
## QA's scripted players for Game Design's charge ruling (docs/design/rulings-2026-12-13.md section 1): one pad against the computer that ONLY charges, on B or on the right stick.
##   bash tools/godot-run.sh --path <tree> --script res://qa/godot/charge_players.gd -- <matches> <baseSeed> --hand=b|stick --place=plain|room|close --level=easy|medium [--capsec=900] [--wall=300] [--budget=3600]
## --hand   b: holds B (pad east, the heavy). stick: holds the right stick toward the rival. Either way HOLD ticks, then lets go, then rests 40 to 60.
## --place  plain: walks at the rival all the time (the old charge-only pad, orbs_player.gd --mode=charge: the one the cost line was set on). room: begins only 4 to 12 bh from the rival, and stands still while holding.
##          close: begins only inside 1 bh, and stands still while holding. A gap is body heights past striking distance, as the grab's reach is measured.
## It presses nothing else: no guard, no dodge, no burst. Even seeds swap the two fighters' slots, so a fighter's edge cancels.
## A stick charge spent stopping a flight strike (rulings section 3) is its own line, "met a flight strike": landed, never stopped. It is read from the sim's feed line, with its blow's damage and whether the hold was
## at its top stage (where a release would have sent him).
## A blow already let go that the rival's signature drops (rulings section 4) is counted, in a brawl (the wind-up's end says "brawl signature") or on its way in (DirBands.drop, read from the feed). A cause of "let go" or "on the way"
## is a fault, counted apart.
## A hold answered at once by a planned exchange (the sim's feed line "<name> <KIND> vs <stance>" while the control is still down) is no charge: its own count, "spent", by kind: meeting a rival returning from a send (cue return_met),
## answering his taunt (cue challenge_answered alone), flying in at a downed rival ("FLIES IN"), a lunge, a queued press with nothing earlier to account for it, other.
## Two more are counted apart, not as spent (EP, 17 December): a full B charge that reached its own maxTicks and went by itself with the button still down (feed "LETS GO FULL": by design), and a snap the rival slipped with a dodge (a lunge whose exchange is the rival's DODGE one; rulings section 7, "A snap he slipped": the snap was the blow). Any other lunge stays spent.
## An exchange that an EARLIER press began is not this hold's: when the hold's press was queued (cue press_ack "queued") and an earlier press of the pad, already let go, is still on its way (AFTER ticks), the line is that press's,
## counted apart as "earlier" and never as spent (Game Design rulings section 7, the third kind; Encounter's finding on the 7 "queued" holds).
## One line a match, CHG <json>: the result for the pad (won, lost, draw, timeout) and, over its charges, how many began, reached full, were lost before the let-go (and to what, before and after full), and what the ones let go did.
## Read-only with respect to sim/: it presses on the input hub and calls the sim's read functions.
const QaPlanet = preload("res://qa/godot/qa_planet.gd")
const HOLD: int = 50       # past B's full (44) and the stick's second stage (28); B throws itself at 70
const GONE: int = 3        # ticks with no charge to be seen, while still held, before it counts as lost
const AFTER: int = 90      # ticks after the let-go that its blow is waited for

var hub: SimInputHub
var held: Dictionary = {}
var hand: String = "b"
var place: String = "plain"
var level: String = "medium"
var m: Dictionary = {}     # the running match's counts
var a = null               # the running charge
var prev = null            # the press before it, if it was let go and its blow may still be on its way
var next_at: int = 30
var met_until: int = -1    # the last tick a flight-strike counter's blow is waited for
var rest_rng := RandomNumberGenerator.new()


func _init() -> void:
	var pos: Array = []
	var capsec: float = 900.0
	var wall: float = 300.0
	var budget: float = 3600.0
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--hand="):
			hand = s.substr(7)
		elif s.begins_with("--place="):
			place = s.substr(8)
		elif s.begins_with("--level="):
			level = s.substr(8)
		elif s.begins_with("--capsec="):
			capsec = float(s.substr(9))
		elif s.begins_with("--wall="):
			wall = float(s.substr(7))
		elif s.begins_with("--budget="):
			budget = float(s.substr(9))
		else:
			pos.append(s)
	if not ["b", "stick"].has(hand) or not ["plain", "room", "close"].has(place) or not ["easy", "medium", "hard"].has(level):
		print("ERROR charge_players: bad --hand, --place or --level")
		quit(2)
		return
	var n: int = int(pos[0]) if pos.size() > 0 else 10
	var base: int = int(pos[1]) if pos.size() > 1 else 1
	SimInputData.load_and_apply()
	var t_all: int = Time.get_ticks_msec()
	for i in range(n):
		if float(Time.get_ticks_msec() - t_all) / 1000.0 > budget:
			print("ERROR charge_players: budget stopped the run at %d of %d" % [i, n])
			break
		var seed_: int = base + i
		var S := _make(seed_)
		if QaPlanet.fellBack(S, seed_):
			quit(3)
			return
		_fresh(seed_)
		var t0: int = Time.get_ticks_msec()
		var ko_at: int = -1
		var result: String = "timeout"
		var dend = load("res://sim/director/ending.gd") if ResourceLoader.exists("res://sim/director/ending.gd") else null
		for t in range(int(capsec * 60.0)):
			_drive(S, t)
			_step(S)
			_read(S, t)
			S.out.fx.clear()
			S.out.feed.clear()
			if S.game.ko != null and ko_at < 0:
				ko_at = t
			if ko_at >= 0 and S.game.koT > 3.0:
				result = "lost" if S.game.ko == S.fighters[0] else "won"   # game.ko is the fighter knocked out
				break
			if dend != null and bool(dend.noContest(S)):
				result = "draw"
				break
			if (Time.get_ticks_msec() - t0) / 1000.0 > wall:
				break
		_close("the match ended")
		m.result = result
		m.sec = snappedf(float(S.tick) / 60.0, 0.1)
		print("CHG " + JSON.stringify(m))
		for k in held.keys():
			hub.pad_button(0, k, false)
		SimCore.dispose(S)
	quit()


func _make(seed_: int) -> SimState:
	hub = SimInputHub.new()
	held = {}
	var su: Dictionary = QaPlanet.setup(seed_, hub.setup())
	su["intro"] = false
	su["horde"] = false   # one on one: in Orb's state a setup that names no mode plays a Pile-On
	su["aiLevel"] = level
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": false, "p2": true}, su)
	if S.hordeOn:
		print("ERROR charge_players: the match is a Pile-On")
	SimGolden.applyArm("swap" if seed_ % 2 == 0 else "default", S.fighters)
	hub.set_pad_has_right_stick(0, true)
	hub.pad_button(0, "west", true)    # one press, so pad 0 drives slot 0
	hub.pad_button(0, "west", false)
	return S


func _fresh(seed_: int) -> void:
	a = null
	prev = null
	next_at = 30
	met_until = -1
	rest_rng.seed = seed_ * 7919 + 13
	m = {"hand": hand, "place": place, "level": level, "seed": seed_, "tries": 0, "began": 0, "full": 0, "letGo": 0, "lost": 0, "lostAfterFull": 0,
		"causes": {}, "causesAfterFull": {}, "outcome": {}, "gapSum": 0.0, "waitTicks": 0, "met": 0, "metTop": 0, "metBeforeFull": 0, "metDmg": 0.0, "dmg": 0.0, "sigBrawl": 0, "sigFlying": 0, "faults": {}, "noCue": 0, "noCueWhat": {}, "spent": 0, "spentKinds": {}, "earlier": 0, "selfFull": 0, "slipped": 0, "chase": {}}


func _add(d: Dictionary, k: String) -> void:
	d[k] = int(d.get(k, 0)) + 1


func _gap(S: SimState) -> float:
	return (DirBands.dist(S.fighters[0], S.fighters[1]) - float(DirData.contact().offset)) / DirInterrupt.BH


## The charge as the sim holds it: in a brawl, in place, or on its way.
func _alive(S: SimState) -> bool:
	var me = S.fighters[0]
	return not DirBrawl.winding(S, me).is_empty() or DirBrawl.inPlace(me) or DirBands.pending(me) or (hand == "stick" and (DirStick.holding(me) or DirStick.pending(me)))


## The sim's own "top stage" (DirStick._atTop): the last stage of his count, or stage 3 where the stages are off.
func _atTop(me, seen: int) -> bool:
	if DirBeamMove.strikeOn():
		var n: int = DirBeamMove._g(me, DirBeamMove.M_COUNT)
		return n > 0 and DirBeamMove.stage(me) >= n
	return seen >= 3


func _down(on: bool, side: float) -> void:
	if hand == "b":
		if on != held.has("east"):
			if on:
				held["east"] = true
			else:
				held.erase("east")
			hub.pad_button(0, "east", on)
	else:
		hub.pad_stick_right(0, side if on else 0.0, 0.0)


func _drive(S: SimState, t: int) -> void:
	var me = S.fighters[0]
	var foe = S.fighters[1]
	var dx: float = SimWrap.sdx(me.x, foe.x)
	var dy: float = foe.y - me.y
	var side: float = 1.0 if dx >= 0.0 else -1.0
	var toward := Vector2(signf(dx) if absf(dx) > 110.0 else 0.0, signf(dy) if absf(dy) > 40.0 else 0.0)
	var holding: bool = a != null and int(a.upAt) < 0
	var walk: Vector2 = toward
	var ready: bool = true
	if place != "plain":
		var gap: float = _gap(S)
		if holding:
			walk = Vector2.ZERO
		elif place == "room":
			ready = gap >= 4.0 and gap <= 12.0
			if gap < 4.0:
				walk = Vector2(-side, 0.0)
			elif gap <= 12.0:
				walk = Vector2.ZERO
		else:
			ready = gap < 1.0
			walk = Vector2.ZERO if ready else Vector2(side if absf(dx) > 20.0 else 0.0, signf(dy) if absf(dy) > 20.0 else 0.0)
	hub.pad_stick(0, walk.x, walk.y)
	if holding:
		if t >= int(a.t0) + HOLD or bool(a.lost):
			a.upAt = t
			if not bool(a.lost):
				m.letGo += 1 if bool(a.began) and not bool(a.met) else 0
			_down(false, float(a.side))
			next_at = t + rest_rng.randi_range(40, 60)
		else:
			_down(true, float(a.side))   # the stick stays where it was pushed, even if they cross
	elif t >= next_at and S.game.ko == null:
		if ready and me.state == "free" and me.stunTicks <= 0:
			prev = a if a != null and int(a.upAt) >= 0 and not bool(a.spent) else null
			_close("")
			a = {"t0": t, "upAt": -1, "began": false, "full": false, "lost": false, "gone": 0, "side": side, "gap": _gap(S), "blow": "", "blowAt": -100, "grabAt": -100, "why": "", "stage": 0, "done": false, "met": false, "top": false, "thrown": false, "spent": false, "queued": false, "returner": false, "taunt": false, "flew": false, "lunge": false, "selfFull": false}
			m.tries += 1
			_down(true, side)
		else:
			m.waitTicks += 1


func _step(S: SimState) -> void:
	hub.set_humans(true, false)
	var hb: Object = hub
	hb.call("set_struggle", 0, SimDir.inStruggle(S, S.fighters[0]))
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


## What took it, by what the pad's fighter met just before: a grab, a blow's weight, or the sim's own word.
func _cause(t: int, word: String) -> String:
	if t - int(a.grabAt) <= 60:
		return "a grab"
	if t - int(a.blowAt) <= 3:
		return "a " + str(a.blow)
	return word


## noCue: the loss was seen only in the sim's state, no cue named it; counted on its own line whatever the cause works out to be.
func _lose(t: int, word: String, noCue: bool = false) -> void:
	if a == null or bool(a.lost) or bool(a.met) or int(a.upAt) >= 0 or not bool(a.began):
		return
	a.lost = true
	var c: String = _cause(t, word)
	m.lost += 1
	if noCue:
		m.noCue += 1
		_add(m.noCueWhat, str(a.why) if str(a.why) != "" else "no word from the sim either")
	_add(m.causes, c)
	if bool(a.full):
		m.lostAfterFull += 1
		_add(m.causesAfterFull, c)


func _outcome(k: String) -> void:
	if a == null or bool(a.done) or bool(a.lost) or int(a.upAt) < 0 or not bool(a.began):
		return
	a.done = true
	_add(m.outcome, k)
	if a.has("chased"):
		_add(m.chase, "%s / %s" % [str(a.chased), k])


func _close(at_end: String) -> void:
	if a == null:
		return
	if bool(a.began) and bool(a.full):
		m.full += 1
	if bool(a.began) and not bool(a.lost) and not bool(a.done):
		_add(m.outcome, "still held: " + at_end if int(a.upAt) < 0 else "nothing seen")
	a = null


func _begin() -> void:
	if not bool(a.began) and not bool(a.spent):
		a.began = true
		m.began += 1
		m.gapSum += float(a.gap)


## Read every tick, a charge open or not: the pad's damage, and a flight strike met by the stick's charge.
## What the press that began this hold did, from the cues and the feed of every tick it is held: queued behind something, met a returner, answered a taunt, flew in, lunged.
func _marks(S: SimState) -> void:
	var me = S.fighters[0]
	if a == null:
		return
	for e in S.out.fx:
		if e.type == "cue" and int(e.actor) == 0:
			var k: String = str(e.kind)
			if k == "return_met":
				a.returner = true
			elif k == "challenge_answered":
				a.taunt = true
			elif k == "press_ack" and str(e.text) == "queued" and int(a.upAt) < 0:
				a.queued = true
	for l in S.out.feed:
		if str(l.tag).begins_with(str(me.name) + " ") and str(l.tag).contains(": FLIES IN"):
			a.flew = true
		if str(l.tag).begins_with(str(me.name) + " ") and str(l.tag).contains(": LUNGE"):
			a.lunge = true
		if a != null and str(l.tag) == str(me.name) + " LETS GO FULL":
			a.selfFull = true


func _tally(S: SimState, t: int) -> void:
	var me = S.fighters[0]
	_marks(S)
	for l in S.out.feed:
		# A planned exchange of ours while the control is still held: the hold was answered at once and is no charge. Counted apart, never as begun or stopped.
		if a != null and int(a.upAt) < 0 and not bool(a.spent) and not bool(a.met) and str(l.tag).begins_with(str(me.name) + " ") and str(l.tag).contains(" vs "):
			if bool(a.queued) and prev != null and t - int(prev.upAt) <= AFTER:
				m.earlier += 1   # the line of the press before this one, let go and still on its way: not a hold that was spent
				continue
			a.spent = true
			var apart: String = ""
			if bool(a.selfFull):
				apart = "selfFull"   # a full charge that went by itself at maxTicks: by design, not a spend
			elif bool(a.lunge) and not (bool(a.returner) or bool(a.taunt) or bool(a.flew)) and str(l.sub).begins_with("DODGE"):
				apart = "slipped"    # the rival slipped the snap with a dodge: his exchange wins, the snap was the blow
			if apart != "":
				m[apart] += 1
			else:
				m.spent += 1
			if apart == "":
				_add(m.spentKinds, "meeting a rival returning from a send" if bool(a.returner) else ("answering his taunt" if bool(a.taunt) else ("flying in at a downed rival" if bool(a.flew) else ("a lunge" if bool(a.lunge) else ("a queued press, nothing earlier to account for it" if bool(a.queued) else "other")))))
			if bool(a.began):
				a.began = false
				m.began -= 1
				m.gapSum -= float(a.gap)
		if a != null and str(l.tag) == str(me.name) + "'S CHARGE IS LOST":
			a.why = str(l.sub)   # the sim's word for a loss it sends no cue for
		if a != null and bool(a.began) and int(a.upAt) >= 0 and str(l.tag) == str(me.name) + " APPROACH ENDS" and str(l.sub) == str(S.fighters[1].name) + "'s signature stops it" and not bool(a.done) and not bool(a.lost):
			m.sigFlying += 1
			_outcome("dropped by his signature")
		# the blow goes after a rival who left (rulings section 6): why he left, kept for its outcome
		if a != null and str(l.tag) == str(me.name) + "'S BLOW GOES AFTER HIM":
			a.chased = str(l.sub).get_slice("(", 1).get_slice(")", 0)
		if hand == "stick" and str(l.tag) == str(me.name) + " COUNTERS THE FLIGHT STRIKE" and str(l.sub) == "with a charged stick strike":
			m.met += 1
			met_until = t + 30
			if a != null:
				_begin()
				a.met = true
				a.done = true
				if bool(a.top):
					m.metTop += 1
				if not bool(a.full):
					m.metBeforeFull += 1
				_add(m.outcome, "met a flight strike")
	for e in S.out.fx:
		if e.type == "damage" and int(e.attacker) == 0 and int(e.victim) == 1:
			m.dmg += float(e.amount)
			if met_until >= t:   # the counter's own blow: it is sure, and lands within a tick or a hit freeze
				m.metDmg += float(e.amount)
				met_until = -1


func _read(S: SimState, t: int) -> void:
	_tally(S, t)
	if S.game.ko != null:
		_close("the match ended")   # a charge the KO took is not one the rules lost
		return
	if a == null:
		return
	var me = S.fighters[0]
	var holding: bool = int(a.upAt) < 0
	var ends: Array = []   # read after the tick's blows are all seen
	var late: Array = []   # the stick's refusal, read after any wind-up end: that one names the cause
	for e in S.out.fx:
		if e.type == "damage":
			if int(e.victim) == 0 and int(e.attacker) == 1:
				a.blow = (str(e.weight) + " blow") if str(e.weight) != "" else str(e.kind)
				a.blowAt = t
			elif int(e.attacker) == 0 and int(e.victim) == 1:
				_outcome("guarded" if str(e.kind) == "guard" else "hit")
		elif e.type == "cue":
			var who: int = int(e.actor)
			var k: String = str(e.kind)
			var x: String = str(e.text)
			if who == 1 and (k == "grapple_catch" and x == "tell" or k == "grapple_clinch" and x == "start"):
				a.grabAt = t
			if who != 0:
				continue
			if holding and ((hand == "b" and k == "windup" and (x == "charge" or x == "start" and str(e.source) == "b")) or (hand == "b" and k == "charge_plant") or (hand == "stick" and (k == "stick_start" or k == "charge_plant"))):
				_begin()
			if k == "charge_full":
				if holding:
					_begin()
					a.full = true
			elif k == "stick_stage" and x.is_valid_int():
				a.stage = maxi(int(a.stage), int(x))
			elif k == "windup" and x == "end":
				ends.append([int(e.k), str(e.reason)])
			elif k == "charge_drop":
				if x == "reach":
					_outcome("let go out of reach")
				else:
					ends.append([3, "dropped"])
			elif k == "stick_refused" and hand == "stick":
				late.append([3, "refused: " + str(e.source)])
			elif k == "stagger" and x == "perfect_block":
				_outcome("perfect-blocked")
	if a.began and holding and hand == "stick" and (DirBeamMove.fullNow(me) or (not DirBeamMove.strikeOn() and int(a.stage) >= 2)):
		a.full = true
	if a.began and holding and not bool(a.met) and hand == "stick" and _atTop(me, int(a.stage)):
		a.top = true   # latched: the counter clears the hold before it can be asked
	ends.append_array(late)
	for en in ends:
		var how: int = en[0]
		var why: String = en[1]
		if holding and (how == 1 or how == 4) and bool(a.began) and not bool(a.lost) and not bool(a.thrown):
			a.thrown = true   # the sim threw it while the control was still down: landed or missed, never stopped
			a.done = true
			_add(m.outcome, "thrown while still held" if how == 1 else "missed while still held")
		if why == "let go" or why == "on the way":
			_add(m.faults, why)
		if how == 2:
			_lose(t, why if why != "" else "a blow")
		elif how == 3:
			_lose(t, why if why != "" else "lost, no reason given")
		if not holding:
			if how == 4:
				_outcome("missed: " + why if why == "dodged" or why == "reach" else "missed")
			elif how == 3 and why == "brawl signature" and not bool(a.done) and not bool(a.lost) and bool(a.began):
				m.sigBrawl += 1
				_outcome("dropped by his signature")
			elif how == 2 or how == 3:
				_outcome("stopped after the let-go")
	if a.began and holding and not bool(a.lost) and not bool(a.met) and not bool(a.thrown):
		if _alive(S):
			a.gone = 0
		else:
			a.gone = int(a.gone) + 1
			if int(a.gone) >= GONE:
				_lose(t, str(a.why) if str(a.why) != "" else ("stunned" if me.stunTicks > 0 else "gone with no word from the sim"), true)
	if not holding and t > int(a.upAt) + AFTER:
		_close("")
