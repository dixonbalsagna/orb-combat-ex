extends SceneTree
## The finisher's contest for a person on the brink (Game Design, docs/design/rulings-2026-12-13.md section 2; finishers.json contest.struggle.person):
##   godot --headless --path . --script res://sim/director/tools/brink_fair_check.gd
## - 200 staged contests each for a person who presses nothing, one who mashes and one who hits every beat: each holds on 28 to 42 times in 100, and the same ones every time, so a press neither adds nor costs
## - the same three under the rule before it (scored true): none of them is inside that band, so the rows can fail
## - the computer on the brink: the same 200 contests end the same under either rule, at about the same share
## - the tilts still come off a person's chance: the time, a Rally, the winner's flow, the time cap
## - over a network: two peers on a late line, the contest opened on the same tick of both and rolled back through, end as a straight run of the confirmed presses does, at the same chance; so does one whose player leaves in the
##   middle of it (the computer takes the slot over on an agreed tick); and two PCs that don't agree on the rule part (the control)
## A person is a fighter the sim's own computer isn't playing (Fighter.ai is null). Every setup is one-on-one. Ends on the verdict line.

const CONTESTS: int = 200   # a person's, each way. A change that moves the match's draws deals them again, and by luck alone 1 deal in 30 leaves the band: the chance in the row says which it is
const FEWER: int = 80       # ... the old rule's and the computer's
const LOW: int = 28
const HIGH: int = 42
const SETUP: Dictionary = {"horde": false, "intro": false, "v2": [true, true]}

var failed: int = 0
var start: SimState = null     # a finisher one tick before its contest opens, a person on the brink: each contest is played on from a copy of it
var startAi: SimState = null   # ... the computer on the brink
var begun: SimState = null     # the match before any finisher, for the tilts


func _init() -> void:
	SimInputData.load_and_apply()
	begun = _new(false)
	start = _ready(begun)
	startAi = _ready(_new(true))
	_expect(start != null and startAi != null, "staged: a finisher starts and its contest opens, with a person and with the computer on the brink")
	var person: Dictionary = DirData.struggle().person
	_expect(not bool(person.scored) and absf(float(person.chance) - 0.35) < 1.0e-9, "the data: a person's presses aren't scored, and the chance is 0.35")
	var now: Array = [_many(start, "nothing"), _many(start, "mash"), _many(start, "beats")]
	for r in now:
		_expect(int(r.n) == CONTESTS and 100 * int(r.held) >= LOW * CONTESTS and 100 * int(r.held) <= HIGH * CONTESTS and int(r.presses) == 0 and absf(float(r.chance) - 0.35) < 1.0e-9, "a person who %s holds on in %d of %d (%d to %d in 100), at %.2f, and no press is announced (%d)" % [String(r.what), int(r.held), int(r.n), LOW, HIGH, float(r.chance), int(r.presses)])
	_expect(now[0].which == now[1].which and now[0].which == now[2].which, "... and it's the same contests, whatever they press")
	person["scored"] = true   # the rule before it, in memory for these rows only
	var was: Array = [_many(start, "nothing", FEWER), _many(start, "mash", FEWER), _many(start, "beats", FEWER)]
	var out: int = 0
	for r in was:
		out += 1 if 100 * int(r.held) < LOW * FEWER or 100 * int(r.held) > HIGH * FEWER else 0
	_expect(out == 3, "the rule before it: %d, %d and %d of %d held on (nothing, mash, every beat): none is inside the band, so these rows can fail" % [int(was[0].held), int(was[1].held), int(was[2].held), FEWER])
	_expect(int(was[2].presses) >= 3 * FEWER - 6, "... and the presses that hit every beat did reach it (%d hits of %d)" % [int(was[2].presses), 3 * FEWER])
	var aiWas: Dictionary = _many(startAi, "nothing", FEWER)
	person["scored"] = false
	var aiNow: Dictionary = _many(startAi, "nothing", FEWER)
	_expect(aiNow.which == aiWas.which and aiNow.hashes == aiWas.hashes and int(aiNow.presses) > FEWER, "the computer on the brink ends each of %d the same under either rule, to the hash (%d held on, %d presses)" % [FEWER, int(aiNow.held), int(aiNow.presses)])
	_tilts()
	_network()
	print("BRINK FAIR: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _new(cpu: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": cpu}, SETUP)
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## The first fighter's finisher starts against the second, who is on the brink (the far one, DirExchange._shotFinisher: the same contest as after an exchange).
static func _open(S: SimState) -> void:
	var W = S.fighters[0]
	var L = S.fighters[1]
	L.brink = true
	L.brinkOpen = true
	W.hp = W.maxhp
	DirExchange._shotFinisher(S, W, L)


## A finisher played on from S to the tick before its contest opens, or null.
func _ready(S: SimState) -> SimState:
	var n: int = -1
	for pass_ in range(2):   # first to find the tick, then up to it
		var X: SimState = S0(S)
		_open(X)
		for t in range(400):
			if pass_ == 1 and t == n:
				return X
			SimCore.step(X, [SimIntent.new(), SimIntent.new()])
			for e in X.out.fx:
				if e.type == "window_open" and String(e.kind) == "contest" and n < 0:
					n = t
			X.out.fx.clear()
			X.out.feed.clear()
			if pass_ == 0 and n >= 0:
				break
	return null


static func S0(S: SimState) -> SimState:
	return NetSnapshot.take(S).root


## One contest from a copy of `from`, on its own random stream: [held on, his chance, the presses announced, the hash at its end].
func _one(from: SimState, k: int, what: String, before: Callable = Callable()) -> Array:
	var X: SimState = NetSnapshot.take(from).root
	X.rng = SimRng.new(1000 + k * 7919)
	if before.is_valid():   # (from the match's start, with a tilt set first)
		before.call(X)
		_open(X)
	var opened: int = -1
	var presses: int = 0
	var got: Array = []
	for t in range(400):
		var i := SimIntent.new()
		if what == "mash":
			i.light = t % 4 == 0
			i.heavy = t % 4 == 2
		elif what == "beats" and opened >= 0 and (t - opened == 18 or t - opened == 36 or t - opened == 54):
			i.light = true
		SimCore.step(X, [SimIntent.new(), i])
		for e in X.out.fx:
			if e.type == "window_open" and String(e.kind) == "contest" and int(e.actor) == 1:
				opened = t
			elif e.type == "struggle_press":
				presses += 1
			elif e.type == "finisher_contest":
				got = [bool(e.survived), float(e.chance), 0, ""]
		X.out.fx.clear()
		X.out.feed.clear()
		if not got.is_empty():
			break
	if got.is_empty():
		return []
	got[2] = presses
	got[3] = String(SimHash.stateHash(X).gameplay)
	return got


func _many(from: SimState, what: String, many: int = CONTESTS) -> Dictionary:
	var r := {"what": {"nothing": "presses nothing", "mash": "mashes", "beats": "hits every beat"}[what], "n": 0, "held": 0, "presses": 0, "chance": 0.0, "which": [], "hashes": []}
	for k in range(many):
		var g: Array = _one(from, k, what)
		if g.is_empty():
			continue
		r.n += 1
		r.held += 1 if bool(g[0]) else 0
		r.chance = float(g[1])
		r.presses += int(g[2])
		r.which.append(bool(g[0]))
		r.hashes.append(String(g[3]))
	return r


## A person's chance with each tilt, one contest each: the number in the finisher_contest event.
func _tilts() -> void:
	var cs: Dictionary = DirData.contest()
	var late: Array = _one(begun, 3, "nothing", func(X) -> void: X.T = float(cs.tiltAfter) + 60.0)
	var rally: Array = _one(begun, 3, "nothing", func(X) -> void: X.fighters[1].rallies = 1)
	var cap: Array = _one(begun, 3, "nothing", func(X) -> void: X.game.timeCap = true)
	var gone: float = 0.35 - float(cs.tiltPerMinute)
	_expect(float(late[1]) < gone + 1.0e-9 and float(late[1]) > gone - 0.02, "a minute past %d:00 takes %.2f off it (%.3f)" % [int(float(cs.tiltAfter) / 60.0), float(cs.tiltPerMinute), float(late[1])])
	_expect(absf(float(rally[1]) - (0.35 - float(cs.rallyPenalty))) < 1.0e-9, "a Rally takes %.2f off it (%.2f)" % [float(cs.rallyPenalty), float(rally[1])])
	_expect(float(cap[1]) == 0.0 and not bool(cap[0]), "past the time cap nobody holds on (%.2f)" % float(cap[1]))


## A player at a peer: from the tick after the finisher starts (both stand till then, so it can) the one on the brink mashes, a press on about one tick in five, from a stream of its own.
class Masher:
	extends RefCounted
	var r: SimRng
	var word: int = 0
	var n: int = 0
	var on: bool = true
	func _init(seed: int, on_: bool) -> void:
		r = SimRng.new(seed)
		on = on_
	func next() -> int:
		var i := SimIntent.new()
		n += 1
		if not on or n <= OPEN_AT + 2:
			return SimIntent.pack(i)
		var x: float = r.next()
		i.light = x < 0.1
		i.heavy = x >= 0.1 and x < 0.2
		return SimIntent.pack(i)


const OPEN_AT: int = 60    # the tick the finisher starts on, on every run of it
const TICKS: int = 330
const DELAY: int = 2


## Two peers over the loopback; the finisher starts before tick OPEN_AT on every run of it. leaveAt: the second player hands his slot to the computer at that tick (agreed in the protocol), or -1. part: the second PC has the old rule
## (the control). Returns the two peers' contests, whether both ended as the straight run did, the rollbacks and the ticks run again.
func _peers(seed: int, leaveAt: int, part: bool) -> Dictionary:
	var person: Dictionary = DirData.struggle().person
	var L := NetLoopback.make(seed, SETUP, NetLoopback.PROFILES["p160"], DELAY, seed, seed * 31, false, {"p1": false, "p2": false})
	var seen: Array = [[], []]
	var rolled: Array = [0, 0]   # rollbacks that ran a tick of the open contest again
	for k in range(2):
		L.peers[k].bot = Masher.new(seed * 10 + k, k == 1)
		var sess: NetSession = L.peers[k].session
		sess.verify = true
		var SS: SimState = sess.S
		var me: int = k
		sess.beforeTick = func(S: SimState, t: int) -> void:
			person["scored"] = part and me == 1   # (one process, two PCs: each sets its own rule before its tick)
			if t == OPEN_AT:
				_open(S)
		sess.onRollback = func(s: int, _f: int) -> void:
			if DirExchange._contestBeat(SS.dirS.ex) != null if SS.dirS.ex != null else false:
				rolled[me] += 1
		if leaveAt >= 0 and k == 1:
			L.peers[k].bot = Leaver.new(L.peers[k].bot, sess, leaveAt)
	var ran: bool = L.run(TICKS)
	person["scored"] = false
	var S2 := SimCore.createSim()   # the straight run of what the peers confirmed
	SimCore.newMatch(S2, seed, {"p1": false, "p2": false}, SETUP)
	var straight: Array = []
	var openAt: int = -1
	var a: NetSession = L.peers[0].session
	for t in range(TICKS):
		var ins: Array = []
		for slot in range(2):
			ins.append(NetSession.intentOf(a.confirmedInput(slot, t) if a.hasInput(slot, t) else NetSession.NEUTRAL, 0))
		if t == leaveAt:
			SimCore.toggleAI(S2, 1)
		if t == OPEN_AT:
			_open(S2)
		SimCore.step(S2, ins)
		for e in S2.out.fx:
			if e.type == "finisher_contest":
				straight = [bool(e.survived), float(e.chance)]
			elif e.type == "window_open" and String(e.kind) == "contest":
				openAt = t
		S2.out.fx.clear()
		S2.out.feed.clear()
	var end: String = String(SimHash.stateHash(S2).gameplay)
	var same: Array = []
	for k in range(2):
		same.append(String(SimHash.stateHash(L.peers[k].session.S).gameplay) == end)
	var res := {"openAt": openAt, "ran": ran, "same": same, "straight": straight, "rollbacks": L.peers[0].session.rollbacks + L.peers[1].session.rollbacks, "inside": rolled[0] + rolled[1], "desync": not L.peers[0].session.desync.is_empty() or not L.peers[1].session.desync.is_empty(), "ai": a.S.fighters[1].ai != null and L.peers[1].session.S.fighters[1].ai != null}
	SimCore.dispose(S2)
	L.close()
	return res


## A player who hands his slot to the computer at tick `at` (rollback_check's TakePlayer).
class Leaver:
	extends RefCounted
	var inner
	var sess: WeakRef
	var at: int
	var word: int = 0
	func _init(b, s: NetSession, t: int) -> void:
		inner = b
		sess = weakref(s)
		at = t
	func next() -> int:
		var s: NetSession = sess.get_ref()
		if s != null and s.frame >= at - s.delay and not s.aiFrom.has(1):
			s.proposeTakeover(1)
		return inner.next()


func _network() -> void:
	var held: int = 0
	var inside: int = 0
	var openAt: int = -1
	var ok: bool = true
	var chance: bool = true
	for seed in range(1, 5):
		var r: Dictionary = _peers(seed, -1, false)
		ok = ok and bool(r.ran) and bool(r.same[0]) and bool(r.same[1]) and not bool(r.desync) and not (r.straight as Array).is_empty()
		chance = chance and not (r.straight as Array).is_empty() and absf(float(r.straight[1]) - 0.35) < 1.0e-9
		held += 1 if not (r.straight as Array).is_empty() and bool(r.straight[0]) else 0
		inside += int(r.inside)
		openAt = int(r.openAt)
	_expect(ok and chance and inside > 0, "over a network, 4 contests between two PCs, the one on the brink mashing: both end as a straight run of the same presses does, at 0.35 (%d held on; %d rollbacks inside an open contest)" % [held, inside])
	var t: Dictionary = _peers(4, openAt + 20, false)   # (the fourth match again)
	_expect(bool(t.ran) and bool(t.same[0]) and bool(t.same[1]) and bool(t.ai) and not bool(t.desync) and not (t.straight as Array).is_empty() and absf(float(t.straight[1]) - 0.35) < 1.0e-9, "... and one whose player leaves in the middle of it: the computer has the slot on both, and the contest stays the person's (%s)" % str(t.straight))
	var parted: int = 0
	for seed in range(1, 5):
		var c: Dictionary = _peers(seed, -1, true)
		parted += 1 if not (bool(c.same[0]) and bool(c.same[1])) else 0
	_expect(parted > 0, "... the control: with the old rule on one PC only, %d of 4 part" % parted)
