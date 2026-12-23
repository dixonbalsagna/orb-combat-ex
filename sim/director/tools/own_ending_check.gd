extends SceneTree
## The player picks how the match ends, its smallest first version (Game Design, docs/design/finisher-choice.md; interrupts.json ownEnding, off on main; DirExchange.ownEnding):
##   godot --headless --path . --script res://sim/director/tools/own_ending_check.gd
## Every row sets the switch it is about, and every setup is one-on-one.
## - against a rival who is open on the brink, B held to full, or the right stick held to his top stage, lands and sends him with no finisher: the blow, the launch, then the KO, or he holds on and the opening closes
## - 200 of each: he holds on 28 to 42 times in 100, every one at finishers.json's person chance, and none starts a finisher
## - held on, he comes down, gets up and the match goes on; the next full blow is a set-up again, not an ending
## - what still starts the finisher: B let go before full, the launcher, the computer's own full B, and every one of them with the switch off
## - a rival on the brink who isn't open isn't ended by it; past the time cap he is, every time
## - the state says whose K.O. was one (DirExchange.ownKo): through a save, a restore and the same ticks run again, gone with a K.O. a rollback takes back, and once the last two of a two-against-two match are paired; not for a finisher's K.O., one who held on, or the switch off, where nothing is written
## - an own ending's K.O. slows its fight for ownEnding.koSlowSec of fight time, a finisher's for 2.2, switch on or off; in two against two the other fight never slows
## - two against two: it puts that fighter out, and the match goes on
## - over a network (Netcode's rows): two peers on a late line end as a straight run of the confirmed presses does, with a rival who only moves, one who guards and one who dodges just before the blow; at least one K.O. a peer had
##   run is taken back, and at least one is only in a re-run. The winner leaving with the charge full: the computer has it from there, and both peers start its finisher
## Ends on the verdict line.

const CONTESTS: int = 200
const LOW: int = 28
const HIGH: int = 42
const SETUP: Dictionary = {"horde": false, "intro": false, "v2": [true, true]}
const FULL: int = 50        # ticks B is held: past heavy.charge.fullTicks (44), before maxTicks (70)

var failed: int = 0


func _init() -> void:
	SimInputData.load_and_apply()
	WorldPin.oldOpening()   # (the opening grab_charge_check's stagings were measured on: a pair level in reach)
	_expect(not bool(DirInterrupt.data().get("ownEnding", {}).get("enabled", true)) or OS.get_cmdline_user_args().has("--trial"), "the switch is off on main (interrupts.json ownEnding.enabled)")
	for hand in ["b", "stick"]:
		_hand(hand)
	_others()
	_slow()
	_two(0)
	_two(1)
	_network()
	_leaves()
	DirExchange.setOwnForce(-1)
	print("OWN ENDING: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


## Two people level and in reach, the second one on the brink and open to the first.
func _stage(open: bool = true) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, SETUP)
	var P = S.fighters[0]
	var C = S.fighters[1]
	P.ki = 100.0
	C.x = SimWrap.wrap(P.x + float(DirData.contact().offset))
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	_brink(S, open)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


static func _brink(S: SimState, open: bool) -> void:
	_open(S.fighters[1], open)


static func _open(C, open: bool) -> void:
	for r in range(C.wd.brinkRegion.size()):   # a brink region broken, as the wounds read it: every blow that lands asks SimWounds.updateStages again, and a brink set by hand alone was gone before the blow was decisive
		if C.wd.brinkRegion[r]:
			C.wear[r] = int(C.wd.stageAt[C.wd.stageAt.size() - 1]) + 1000
			C.stage[r] = 3
			break
	C.brink = true
	C.brinkOpen = open
	C.brinkSetups = 0
	C.brinkEx = -1


## The first player's hand on tick t of a hold let go at `rel`: B, or the right stick toward him.
static func _press(S: SimState, hand: String, t: int, rel: int) -> SimIntent:
	return _pressAt(S.fighters[0], S.fighters[1], hand, t, rel)


static func _pressAt(P, C, hand: String, t: int, rel: int) -> SimIntent:
	var i := SimIntent.new()
	if hand == "b":
		i.sig = t == 0
		i.sigHeld = t >= 0 and t < rel
	else:
		i.rsStart = t == 0
		i.rsHeld = t >= 0 and t < rel
		i.rsRelease = t == rel
		i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(P.x, C.x) >= 0.0 else SimStrikeRead.LEFT
		i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
	return i


## Plays S on from tick t0 of the hold for `ticks`, and says what came: [finishers started, contests [held on, chance], the order of what happened, the own_ending cues].
func _play(S: SimState, hand: String, t0: int, rel: int, ticks: int, stopAtContest: bool = false) -> Dictionary:
	var r := {"finishers": 0, "contests": [], "order": [], "cues": []}
	for t in range(t0, t0 + ticks):
		SimCore.step(S, [_press(S, hand, t, rel), SimIntent.new()])
		for e in S.out.fx:
			if e.type == "finisher_start":
				r.finishers += 1
				r.order.append("finisher")
			elif e.type == "finisher_contest":
				r.contests.append([bool(e.survived), float(e.chance)])
				r.order.append("contest")
			elif e.type == "damage" and int(e.attacker) == 0 and int(e.victim) == 1 and String(e.kind) != "impact":
				r.order.append("blow")
			elif e.type == "launch" and int(e.actor) == 1:
				r.order.append("launch")   # (a launch's actor is the body that's sent)
			elif e.type == "ko":
				r.order.append("ko")
			elif e.type == "cue" and String(e.kind) == "own_ending":
				r.cues.append(String(e.text))
		S.out.fx.clear()
		S.out.feed.clear()
		if stopAtContest and not (r.contests as Array).is_empty():
			break
	return r


func _hand(hand: String) -> void:
	var name_: String = "B held to full" if hand == "b" else "the right stick held to his top stage"
	DirExchange.setOwnForce(1)
	var S: SimState = _stage()
	var up: Dictionary = _play(S, hand, 0, FULL, FULL)   # held, to the tick before he lets go
	_expect((up.contests as Array).is_empty() and int(up.finishers) == 0 and S.fighters[1].brinkOpen, "%s: nothing ends while it's held, and he's still open" % name_)
	var held: int = 0
	var n: int = 0
	var fin: int = 0
	var odd: int = 0
	var ko: SimState = null
	var on: SimState = null
	var koR: Dictionary = {}
	var onR: Dictionary = {}
	for k in range(CONTESTS):
		var X: SimState = NetSnapshot.take(S).root
		X.rng = SimRng.new(5000 + k * 7919)
		var r: Dictionary = _play(X, hand, FULL, FULL, 40, true)
		fin += int(r.finishers)
		if (r.contests as Array).size() != 1:
			continue
		n += 1
		var c: Array = r.contests[0]
		held += 1 if bool(c[0]) else 0
		odd += 1 if absf(float(c[1]) - float(DirData.struggle().person.chance)) > 1.0e-9 else 0
		if bool(c[0]) and on == null:
			on = X
			onR = r
		elif not bool(c[0]) and ko == null:
			ko = X
			koR = r
	_expect(n == CONTESTS and fin == 0 and odd == 0 and 100 * held >= LOW * CONTESTS and 100 * held <= HIGH * CONTESTS, "%s: %d of %d end in one draw at %.2f with no finisher (%d started), and he holds on in %d (%d to %d in 100)" % [name_, n, CONTESTS, float(DirData.struggle().person.chance), fin, held, LOW, HIGH])
	_expect(ko != null and str(koR.order) == str(["blow", "launch", "contest", "ko"]) and koR.cues == ["ko"] and ko.game.ko == ko.fighters[1] and ko.fighters[1].state == "launched" and ko.dirS.ex == null, "... the blow, the launch, the KO, in that order, and he's flying (%s)" % str(koR.get("order", [])))
	_expect(on != null and str(onR.order) == str(["blow", "launch", "contest"]) and onR.cues == ["held"] and on.game.ko == null and not on.fighters[1].brinkOpen and on.fighters[1].brinkSetups == 0, "... or he's hit, he flies, and he holds on: the opening has closed (%s)" % str(onR.get("order", [])))
	if on != null:
		_play(on, "", -1000, -2000, 600)
		_expect(on.game.ko == null and on.fighters[1].state == "free" and on.fighters[1].stunTicks <= 0, "... he comes down and gets up, and the match goes on (%s)" % on.fighters[1].state)
		SimCore.dispose(on)
	_expect(ko != null and DirExchange.ownKo(ko, ko.fighters[1]) and not DirExchange.ownKo(ko, ko.fighters[0]) and on != null and not DirExchange.ownKo(on, on.fighters[1]), "... the state says so of the one knocked out, and of nobody who held on")
	if ko != null:
		_carried(S, hand)
		SimCore.dispose(ko)
	SimCore.dispose(S)
	# The switch off: the same hold starts his finisher.
	DirExchange.setOwnForce(0)
	var O: SimState = _stage()
	var off: Dictionary = _play(O, hand, 0, FULL, FULL + 60)
	_expect(DirHorde._tg(O.fighters[1], 0) == 0 and DirHorde._tg(O.fighters[0], 0) == 0 and not DirExchange.ownKo(O, O.fighters[1]), "... with the switch off nothing is written in its slot (another switch's slots may stand past it: the throw's)")
	_expect(int(off.finishers) == 1 and (off.cues as Array).is_empty(), "... with the switch off the same blow starts his finisher (%s)" % str(off.order))
	SimCore.dispose(O)
	# On the brink and not open: a set-up, as ever.
	DirExchange.setOwnForce(1)
	var N: SimState = _stage(false)
	var shut: Dictionary = _play(N, hand, 0, FULL, FULL + 40)
	_expect((shut.contests as Array).is_empty() and int(shut.finishers) == 0 and N.game.ko == null and (shut.order as Array).has("launch"), "... against one who's on the brink and not open it ends nothing (%s)" % str(shut.order))
	SimCore.dispose(N)
	# Past the time cap: every time.
	var T: SimState = _stage(false)
	T.game.timeCap = true
	var cap: Dictionary = _play(T, hand, 0, FULL, FULL + 40)
	_expect((cap.contests as Array).size() == 1 and float(cap.contests[0][1]) == 0.0 and T.game.ko == T.fighters[1] and int(cap.finishers) == 0, "... and past the time cap it's the end, opening or none (%s)" % str(cap.order))
	SimCore.dispose(T)


## Steps a fight whose K.O. is in until its slow motion ends: the fight time that took (koT), or -1 after 1,200 ticks.
static func _slowFor(X: SimState, n: int) -> float:
	for _t in range(1200):
		var ins: Array = []
		for _k in range(n):
			ins.append(SimIntent.new())
		SimCore.step(X, ins)
		X.out.fx.clear()
		X.out.feed.clear()
		if X.game.ts == 1.0:
			return X.game.koT
	return -1.0


static func _near(got: float, want: float) -> bool:
	return got > want and got <= want + 2.0 * SimConst.DT


## A finisher's K.O., the switch at `force`: B let go short of full on an open rival, played to the K.O. (a few draws if he holds on).
func _finisherSlow(force: int) -> float:
	DirExchange.setOwnForce(force)
	for k in range(30):
		var S: SimState = _stage()
		S.rng = SimRng.new(9000 + k * 7919)
		_play(S, "b", 0, 38, 110)
		for _t in range(900):
			if S.game.ko != null:
				break
			_play(S, "", -1000, -2000, 1)
		var got: float = _slowFor(S, 2) if S.game.ko != null else -1.0
		SimCore.dispose(S)
		if got >= 0.0:
			return got
	return -1.0


func _slow() -> void:
	var want: float = float(DirInterrupt.data().ownEnding.koSlowSec)
	DirExchange.setOwnForce(1)
	var own: float = -1.0
	for k in range(30):
		var S: SimState = _stage()
		S.rng = SimRng.new(5000 + k * 7919)
		_play(S, "b", 0, FULL, FULL + 20)
		if S.game.ko != null:
			own = _slowFor(S, 2)
		SimCore.dispose(S)
		if own >= 0.0:
			break
	var on: float = _finisherSlow(1)
	var off: float = _finisherSlow(0)
	_expect(_near(own, want) and want < DirExchange.KO_SLOW, "an own ending's K.O. slows the fight for %.2f s of fight time (%.3f)" % [want, own])
	_expect(_near(on, 2.2) and _near(off, 2.2), "... and a finisher's for 2.2, with the switch on (%.3f) and off (%.3f)" % [on, off])


## The K.O.'s word in the state, over a save before the blow, the blow, a restore, and the same ticks again.
func _carried(S: SimState, hand: String) -> void:
	var start = NetSnapshot.take(S)   # S itself is rolled back, as a session rolls its own state: a copy's .root shares the buildings' columns with S, and a restore into it doesn't put their damage back (the stick's swing, toward a town in Orb's state, broke some)
	for k in range(60):
		NetSnapshot.restore(S, start)
		S.rng = SimRng.new(5000 + k * 7919)
		var X: SimState = S
		var before = NetSnapshot.take(X)
		_play(X, hand, FULL, FULL, 30)
		if X.game.ko == null:
			continue
		var h1: String = str(SimHash.stateHash(X).gameplay)
		var yes: bool = DirExchange.ownKo(X, X.fighters[1])
		var after = NetSnapshot.take(X)
		var saved: bool = DirExchange.ownKo(after.root, after.root.fighters[1])
		NetSnapshot.restore(X, before)
		var back: bool = DirExchange.ownKo(X, X.fighters[1])
		_play(X, hand, FULL, FULL, 30)
		_expect(yes and saved and not back and DirExchange.ownKo(X, X.fighters[1]) and str(SimHash.stateHash(X).gameplay) == h1, "... and it's in a save, gone after a restore to before the blow, and back, hash and all, when the same ticks run again")
		return
	_expect(false, "... no K.O. in 60 tries to save and restore")


## Every other win against an open rival starts the finisher, switch or no switch.
func _others() -> void:
	DirExchange.setOwnForce(1)
	var E: SimState = _stage()
	var early: Dictionary = _play(E, "b", 0, 38, 110)   # past the first flash (32), short of full
	_expect(int(early.finishers) == 1 and (early.cues as Array).is_empty(), "B let go between the first flash and full starts his finisher (%s)" % str(early.order))
	SimCore.dispose(E)
	for c in [["the launcher", false], ["a heavy charged to full", true]]:
		var S: SimState = _stage()
		_play(S, "b", 0, FULL, 20)   # a brawl is on
		var ex = DirBrawl.exOf(S)
		if bool(c[1]):
			S.fighters[0].ai = SimState.AiState.new()   # the computer's hand on the same blow
		if ex != null:
			DirBrawl._send(S, ex, S.fighters[0], S.fighters[1], 2, String(c[0]), 1.0)
		var planned: bool = S.dirS.ex != null and DirExchange.finisherPlanned(S.dirS.ex)
		_expect(ex != null and planned and S.game.ko == null, "%s starts his finisher" % ("the computer's own full B" if bool(c[1]) else "the launcher"))
		SimCore.dispose(S)


## Two against two (p1 and p3 against p2 and p4), all people: a full B on an open rival in fight `k` (p1's on p2, or p3's on p4). Then the winner's partner is put out in the other fight, and the two left are paired: that clears one fight's
## K.O. only, the first one's, so the two runs settle it both ways (the one lying there after an own ending in the second fight still has his K.O.).
func _two(k: int) -> void:
	DirExchange.setOwnForce(1)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false, "p3": false, "p4": false}, {"horde": false, "intro": false, "fights": 2, "cross": true})
	var four: Array = SimStage.bodies(S)
	for f in four:
		f.act.v2 = true
	_put(four[2 * k], four[2 * k + 1])
	for _t in range(5):
		_stepTwo(S, _none())
	_open(four[2 * k + 1], true)
	for t in range(FULL):
		var ins: Array = _none()
		ins[2 * k] = _pressAt(four[2 * k], four[2 * k + 1], "b", t, FULL)
		_stepTwo(S, ins)
	var where: String = "the first fight" if k == 0 else "the second fight"
	var done: bool = false
	for q in range(40):
		var X: SimState = NetSnapshot.take(S).root
		SimStage.enter(X, k)
		X.rng = SimRng.new(5000 + q * 7919)
		SimStage.enter(X, 0)
		var b: Array = SimStage.bodies(X)
		var P = b[2 * k]
		var C = b[2 * k + 1]
		var fin: int = 0
		for t in range(FULL, FULL + 40):
			var ins: Array = _none()
			ins[2 * k] = _pressAt(P, C, "b", t, FULL)
			fin += _stepTwo(X, ins)
		if not C.out:
			SimCore.dispose(X)
			continue
		done = true
		var only: bool = true
		for f in b:
			only = only and DirExchange.ownKo(X, f) == (f == C)
		_expect(fin == 0 and only and X.stage.over == -1 and not SimCore.ended(X), "two against two, %s: a full B puts an open rival out with no finisher (%d started), the state says so of him and no one else, and the match goes on for his partner" % [where, fin])
		var slow: float = -1.0
		var other: bool = true   # the partner's fight at full speed throughout
		for _t in range(600):
			if _gameOf(X, k).ts == 1.0:
				slow = _gameOf(X, k).koT
				break
			_stepTwo(X, _none())
			other = other and _gameOf(X, 1 - k).ts == 1.0
		_expect(_near(slow, float(DirInterrupt.data().ownEnding.koSlowSec)) and other, "two against two, %s: it slows that fight for as long (%.3f), and the partner's never" % [where, slow])
		SimStage.enter(X, 1 - k)
		SimDamage.ko(X, b[2 - 2 * k], b[3 - 2 * k])   # the winner's partner, out: one of each team is left standing, in different fights
		SimStage.enter(X, 0)
		var seen: bool = DirExchange.ownKo(X, C)
		var waited: int = 0
		while X.stage.rejoined == 0 and waited < 1800:
			_stepTwo(X, _none())
			waited += 1
		var nobody: bool = true
		for f in b:
			nobody = nobody and not DirExchange.ownKo(X, f)
		_expect(seen and X.stage.rejoined == 1 and nobody, "two against two, %s: once the last two standing are paired (after %d ticks) it's true of nobody, the one lying there included (his own K.O. %s)" % [where, waited, "still stands" if _gameOf(X, 0).ko == C or _gameOf(X, 1).ko == C else "cleared"])
		SimCore.dispose(X)
		break
	_expect(done, "two against two, %s: a K.O. came in 40 tries" % where)
	SimCore.dispose(S)


static func _none() -> Array:
	return [SimIntent.new(), SimIntent.new(), SimIntent.new(), SimIntent.new()]


static func _gameOf(S: SimState, k: int):
	return S.game if S.stage.cur == k else S.stage.fights[k].game


## One tick of both fights, its events dropped. Returns the finishers that started in it.
static func _stepTwo(S: SimState, ins: Array) -> int:
	SimCore.step(S, ins)
	var n: int = 0
	for o in [S.out, S.stage.fights[1].out]:
		for e in o.fx:
			n += 1 if e.type == "finisher_start" else 0
		o.fx.clear()
		o.feed.clear()
	return n


static func _put(P, C) -> void:
	P.ki = 100.0
	C.x = SimWrap.wrap(P.x + float(DirData.contact().offset))
	C.y = P.y


const OPEN_AT: int = 40   # the tick the two are put in reach and the second one is open, on every run of it
const TICKS: int = 260
const DELAY: int = 2
const PRESS: int = OPEN_AT + 1 + DELAY   # the tick the first player's B goes down on


## A player at a peer. The first holds B from PRESS to full and lets go; with leaveAt he leaves at that tick (his session proposes it, as a game does when a player quits), and the computer has his fighter.
## The second leans one way and the other, so the line is never quiet and no blow of his stops the charge; from `at` he answers: "guard" (a fresh guard, held) or "dodge".
class Hand:
	extends RefCounted
	var slot: int
	var r: SimRng
	var word: int = 0
	var n: int = DELAY   # the tick the next answer is for
	var answer: String = ""
	var at: int = -1
	var session: NetSession = null
	var leaveAt: int = -1
	func _init(seed: int, k: int) -> void:
		slot = k
		r = SimRng.new(seed * 10 + k)
	func next() -> int:
		if leaveAt >= 0 and session != null and session.aiFrom.is_empty() and session.frame >= leaveAt - session.delay:
			session.proposeTakeover(slot)
		var i := SimIntent.new()
		var t: int = n
		n += 1
		if slot == 0:
			i.sig = t == PRESS
			i.sigHeld = t >= PRESS and t < PRESS + FULL
		elif t > PRESS + 8:
			i.mx = 1.0 if r.next() < 0.5 else -1.0
			if answer == "guard" and t >= at and t < at + 20:
				i.mx = 0.0
				i.guard = true
				i.guardPress = t == at
			elif answer == "dodge" and t == at:
				i.dodge = true
		return SimIntent.pack(i)


static func _place(S: SimState) -> void:
	_put(S.fighters[0], S.fighters[1])
	_brink(S, true)


## One match over a line, then the same presses in one straight run. back: peers that had run a K.O. on a tick whose last run has none. late: peers whose K.O. is on a tick whose first run had none.
func _pair(seed: int, profile: String, answer: String, at: int, leaveAt: int) -> Dictionary:
	var L := NetLoopback.make(seed, SETUP, NetLoopback.PROFILES[profile], DELAY, seed, seed * 31, false, {"p1": false, "p2": false})
	var seen: Array = [[{}, {}, false], [{}, {}, false]]   # a peer: tick -> the K.O. is in, after its first run and after its last; one was taken back
	var astray: Array = [0]   # runs of a tick after which the state's word (DirExchange.ownKo) and the K.O. disagreed
	for k in range(2):
		var h := Hand.new(seed, k)
		var sess: NetSession = L.peers[k].session
		h.session = sess
		if k == 0:
			h.leaveAt = leaveAt
		else:
			h.answer = answer
			h.at = at
		L.peers[k].bot = h
		sess.verify = true
		sess.beforeTick = func(S: SimState, t: int) -> void:
			if t == OPEN_AT:
				_place(S)
		var mine: Array = seen[k]
		sess.perturb = func(S: SimState, t: int) -> void:   # (it runs after every run of a tick, and here it only reads)
			var ko: bool = S.game.ko != null
			if not mine[0].has(t):
				mine[0][t] = ko
			if bool(mine[1].get(t, false)) and not ko:
				mine[2] = true
			mine[1][t] = ko
			astray[0] += 0 if DirExchange.ownKo(S, S.fighters[1]) == (ko and leaveAt < 0) and not DirExchange.ownKo(S, S.fighters[0]) else 1
	var r := {"ok": L.run(TICKS), "draw": [], "at": -1, "finishers": 0, "own": [], "ko": false, "back": 0, "late": 0}
	var a: NetSession = L.peers[0].session
	r["ok"] = bool(r.ok) and (leaveAt < 0 or int(a.aiFrom.get(0, -1)) == leaveAt)
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, seed, {"p1": false, "p2": false}, SETUP)
	for t in range(TICKS):
		if t == leaveAt:
			SimCore.toggleAI(S2, 0)
		if t == OPEN_AT:
			_place(S2)
		SimCore.step(S2, [NetSession.intentOf(a.confirmedInput(0, t), 0), NetSession.intentOf(a.confirmedInput(1, t), 0)])
		for e in S2.out.fx:
			if e.type == "finisher_contest" and int(r.at) < 0:
				r["draw"] = [bool(e.survived), float(e.chance)]
				r["at"] = t
			elif e.type == "finisher_start":
				r["finishers"] = int(r.finishers) + 1
			elif e.type == "cue" and String(e.kind) == "own_ending" and String(e.text) != "open":
				(r.own as Array).append(String(e.text))
		S2.out.fx.clear()
		S2.out.feed.clear()
	r["ko"] = S2.game.ko != null
	var end: String = String(SimHash.stateHash(S2).gameplay)
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		r["ok"] = bool(r.ok) and String(SimHash.stateHash(sess.S).gameplay) == end and sess.desync.is_empty()
		r["back"] = int(r.back) + (1 if bool(seen[k][2]) else 0)
		for t in seen[k][1]:
			if bool(seen[k][1][t]) and not bool(seen[k][0][t]):
				r["late"] = int(r.late) + 1
				break
	r["ok"] = bool(r.ok) and int(astray[0]) == 0
	SimCore.dispose(S2)
	L.close()
	return r


func _network() -> void:
	DirExchange.setOwnForce(1)
	var ok: bool = true
	var back: int = 0
	var late: int = 0
	var drawn: int = 0
	var lands: int = -1
	var missed: int = 0
	for seed in range(1, 9):   # up to 8 matches, for 4 whose blow lands: the rival leans at random, and in some it has leaned out of the blow's reach (a miss: no ending, nothing to agree on but the miss)
		if drawn == 4:
			break
		var r: Dictionary = _pair(seed, "p200", "", -1, -1)
		print("      a rival who only moves, match %d: %s at %d, taken back on %d peer(s), only in a re-run on %d" % [seed, str(r.own), int(r.at), int(r.back), int(r.late)])
		if bool(r.ok) and int(r.at) < 0 and (r.own as Array).is_empty() and int(r.finishers) == 0 and not bool(r.ko):
			missed += 1
			continue
		ok = ok and bool(r.ok) and int(r.at) >= 0 and int(r.finishers) == 0 and (r.own as Array).size() == 1
		lands = int(r.at)
		back += int(r.back)
		late += int(r.late)
		drawn += 1
	_expect(ok and drawn == 4, "over a network, 4 matches on a 200 ms line: both PCs end as a straight run of the same presses does, and no finisher starts (%d of up to 8 landed; %d missed: the rival had leaned out of reach, and both PCs agreed)" % [drawn, missed])
	ok = lands > 0
	var stopped: int = 0
	for seed in range(1, 13):
		var how: String = "guard" if seed % 2 == 0 else "dodge"
		var at: int = lands - 1 - (seed - 1) / 2   # one tick before the blow to six, either answer
		var r: Dictionary = _pair(seed, "p200", how, at, -1)
		ok = ok and bool(r.ok) and int(r.finishers) == 0
		stopped += 1 if (r.own as Array).is_empty() else 0
		back += int(r.back)
		late += int(r.late)
		print("      a %s %d tick(s) before the blow, match %d: %s, taken back on %d peer(s), only in a re-run on %d" % [how, lands - at, seed, str(r.own) if not (r.own as Array).is_empty() else "no ending", int(r.back), int(r.late)])
	_expect(ok and stopped > 0, "... and so do 12 with a rival who guards or dodges just before it (%d of them had no ending)" % stopped)
	_expect(ok and back > 0, "... and after every run of every tick the state said own ending of the one knocked out and only while the K.O. stood: taken back, it went with it (%d peer(s))" % back)
	_expect(back > 0 and late > 0, "... and the line did change endings: a K.O. already run was taken back on %d peer(s), and one came only in a re-run on %d (each at least once, or these rows prove nothing)" % [back, late])


## The winner leaves with his charge full and not let go: from that tick the computer has his fighter on both PCs, and the computer never ends a match with its own blow.
func _leaves() -> void:
	DirExchange.setOwnForce(1)
	var full: int = PRESS + int(DirBrawl.cfg().heavy.charge.fullTicks)
	var ok: bool = true
	var fin: int = 0
	var said: Array = []
	for seed in range(1, 5):
		var r: Dictionary = _pair(seed, "p200", "", -1, full + seed)
		ok = ok and bool(r.ok) and (r.own as Array).is_empty()
		fin += 1 if int(r.finishers) > 0 else 0
		said.append([full + seed, int(r.finishers), r.own])
	_expect(ok and fin == 4, "the winner leaves with the charge full, 4 times: both PCs agree to the end, no blow of its own ends it, and the computer's finisher starts in %d ([left at, finishers, own endings] %s)" % [fin, str(said)])
