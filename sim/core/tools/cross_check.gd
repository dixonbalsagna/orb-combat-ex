extends SceneTree
## 2v2 across fights (sim/core/cross.gd): godot --headless --path . --script res://sim/core/tools/cross_check.gd
## - with the switch on and the fights apart, each fight is what it is with the switch off, tick by tick
## - a shot from outside lands exactly as the same shot from inside would, clean, guarded or dodged, on the next tick, and
##   meets a building or the ground as its shooter's own would: his tier, and he's the cause; and
##   passes a partner; one fired across can be perfect-blocked and comes back; a shot inside the other fight's beam is eaten
## - a beam stops at the first enemy of the other fight on its line and names him first; it passes a partner, a dodge, and
##   anyone past its own target; a mine's blast and a blow reach the other fight's enemy
## - a hit on someone held lands the first tick his fight is free; a hit follows its body through a trade, and a trade
##   between teams is refused
## - a rollback across hits on their way, the hash sees them, and the walks between ticks leave S holding its fight
## - a replay of two fights with players in slots 0 and 2 and a toggle; an AI match of four together, twice, one hash
## - the same shots with the ballistic model on (shots.json ballistic.enabled: off on main, on in Orb's builds), forced on here as the rows
##   above are forced off, whatever the data says: every kind fired across leaves at the speed its shooter's own shots have, by his level and the
##   match's flat-out base, from either fight, and lands as his own would; so does a shot that goes over; his press fires one across; a
##   rollback across one on its way; four computer fighters fire across at each other. (Until 2026-12-12 no shot fired across was made with it on.)
## --negative-control loses what's sent, lands it twice, and loses a shot going over, and the checks have to see each.

var fails: int = 0
var negative: bool = false
var notes: Array = []


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


func _new(seed: int, cross: bool, ai: bool = false, extra: Dictionary = {}) -> SimState:
	var su: Dictionary = {"intro": false, "fights": 2, "cross": cross, "horde": false}   # (two fights, whatever the data's Pile-On switch says)
	su.merge(extra, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": ai, "p2": ai, "p3": ai, "p4": ai}, su)
	return S


func _drain(S: SimState) -> void:
	S.out.fx.clear()
	S.out.feed.clear()


## f stands at x, at ref's height and depth, still.
func _put(f, x: float, ref) -> void:
	f.x = SimWrap.wrap(x)
	f.y = ref.y
	f.z = ref.z
	f.vx = 0.0
	f.vy = 0.0


## The four, by starting slot: [p1, p2, p3, p4]. p1 and p3 are a team, p2 and p4 the other.
func _four(S: SimState) -> Array:
	var b: Array = SimStage.bodies(S)
	var out: Array = []
	for k in ["p1", "p2", "p3", "p4"]:
		for f in b:
			if f.keys == k:
				out.append(f)
	return out


func _sentAt() -> int:
	var c: int = 0
	for k in SimCross.sent:
		c += int(SimCross.sent[k])
	return c


## A bolt from p1 at a target 600 in front of him: p4 in the other fight (across) or p2, his own opponent (inside), with
## the other one far behind. pressed: p1 has made a blast press, so the director's rules meet it. guard: the target holds
## guard; dodge: he's in his dodge as it arrives. kind: another kind's shot in its place, along the same line. Returns [drop, tick it went over
## or -1, tick it landed or -1, gone].
func _bolt(seed: int, across: bool, pressed: bool, guard: bool, dodge: bool, kind: String = "bolt") -> Array:
	var S := _new(seed, true)
	var q: Array = _four(S)
	var A = q[0]
	var T = q[3] if across else q[1]
	var other = q[1] if across else q[3]
	_put(T, A.x + 600.0 * A.face, A)
	_put(other, A.x - 4000.0 * A.face, A)
	_put(q[2], A.x - 6000.0 * A.face, A)
	if pressed:
		DirInterrupt.si(A, DirInterrupt.BLAST_AT, S.tick)
	var hp0: float = T.hp
	var sh = SimShots.fire(S, 0, kind, {"ux": A.face, "uy": 0.0})
	var over: int = -1
	var landed: int = -1
	for t in range(40):
		if guard:
			T.stance = 1.0
		if dodge:
			T.act.dodgeTick = S.tick
		var c0: int = _sentAt()
		SimCore.step(S)
		_drain(S)
		S.stage.fights[1].out.fx.clear()
		if over < 0 and _sentAt() > c0:
			over = S.tick
		if landed < 0 and T.hp < hp0:
			landed = S.tick
	var gone: bool = not S.shots.has(sh) and not S.stage.fights[1].shots.has(sh)
	var out: Array = [hp0 - T.hp, over, landed, gone]
	SimCore.dispose(S)
	return out


func _shot() -> void:
	var on: bool = DirBlast.on()
	notes.append("director's blast rules: %s" % ("on" if on else "off"))
	for c in [[false, false, false, "clean, no press: the plain rule"], [true, false, false, "clean"], [true, true, false, "guarded"], [true, false, true, "dodged"]]:
		var a: Array = _bolt(11, true, c[0], c[1], c[2])
		var b: Array = _bolt(11, false, c[0], c[1], c[2])
		ok(absf(float(a[0]) - float(b[0])) < 1e-9, "a shot from outside, %s, lands as from inside (%.3f against %.3f)" % [c[3], a[0], b[0]])
		ok(a[1] > 0, "... it went over (%s)" % c[3])
		if float(a[0]) > 0.0:
			ok(a[2] == a[1] + 1, "... and landed on that fight's next tick (over %d, landed %d)" % [a[1], a[2]])
			ok(a[3], "... and ended there")
		notes.append("bolt %s: across %.2f, inside %.2f" % [c[3], a[0], b[0]])
	if on:
		var clean: Array = _bolt(11, true, true, false, false)
		var guarded: Array = _bolt(11, true, true, true, false)
		var dodged: Array = _bolt(11, true, true, false, true)
		ok(float(guarded[0]) < float(clean[0]), "... his guard takes some of it (%.2f against %.2f)" % [guarded[0], clean[0]])
		if SimShots.dodgeWindowPasses():
			ok(float(dodged[0]) == 0.0, "... his dodge lets it pass (%.2f)" % dodged[0])
		else:   # ballistic (Game Design, section 10): a dodge beats a shot only by where it moves him, and he's held here
			ok(float(dodged[0]) > 0.0, "... his dodge, held in place, doesn't let it pass (%.2f)" % dodged[0])
	# a partner of p1's in the other fight on the line: it passes him and flies on
	var S := _new(11, true)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[1], A.x - 900.0 * A.face, A)
	_put(q[2], A.x + 600.0 * A.face, A)
	_put(q[3], A.x - 4000.0 * A.face, A)
	var hp0: float = q[2].hp
	var s0: int = _sentAt()
	var sh = SimShots.fire(S, 0, "bolt", {"ux": A.face, "uy": 0.0})
	for t in range(30):
		SimCore.step(S)
		_drain(S)
	ok(q[2].hp == hp0 and _sentAt() == s0 and S.shots.has(sh), "a shot passes a partner in the other fight and flies on")
	SimCore.dispose(S)


## A shot fired across (SimCross.fireAt) seeks the other fight's enemy there: his fight sees it coming, his perfect block
## sends it back, and it comes over to the shooter.
func _deflect() -> void:
	if not DirBlast.on():
		notes.append("deflect: blasts off, not run")
		return
	var S := _new(19, true)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[1], A.x - 900.0 * A.face, A)
	_put(q[3], A.x + 700.0 * A.face, A)
	_put(q[2], A.x - 5000.0 * A.face, A)
	DirInterrupt.si(A, DirInterrupt.BLAST_AT, S.tick)
	var hpA: float = A.hp
	var hpD: float = q[3].hp
	var sh = SimCross.fireAt(S, A, "bolt", q[3])
	ok(sh != null and S.stage.fights[1].shots.has(sh) and sh.owner == -1 and sh.from == "p1", "a shot fired across is made in his fight, from outside")
	var seen: bool = false
	var marked: bool = false
	for t in range(80):
		SimStage.enter(S, 1)
		if DirBlast.incoming(S, q[3]):
			seen = true
		if not marked and DirBlast.windowShot(S, q[3]) != null:
			marked = DirBlast.mark(S, q[3])
		SimStage.enter(S, 0)
		SimCore.step(S)
		_drain(S)
		S.stage.fights[1].out.fx.clear()
	ok(seen, "... his fight sees it coming")
	ok(marked and q[3].hp == hpD, "... his perfect block takes nothing (marked %s, %.2f)" % [str(marked), hpD - q[3].hp])
	if SimShots.scatter:
		notes.append("deflect: the shot went wild (scatter on); p1 took %.2f" % (hpA - A.hp))
	else:
		ok(A.hp < hpA, "... and it came back over to the shooter (%.2f)" % (hpA - A.hp))
	SimCore.dispose(S)


## The same shot with the other fight held: it lands on the first tick that fight is live again.
func _held() -> void:
	var S := _new(12, true)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[1], A.x - 900.0 * A.face, A)
	_put(q[3], A.x + 600.0 * A.face, A)
	_put(q[2], A.x - 4000.0 * A.face, A)
	SimShots.fire(S, 0, "bolt", {"ux": A.face, "uy": 0.0})
	var hp0: float = q[3].hp
	var sentTick: int = -1
	var landTick: int = -1
	var live: Array = []
	for t in range(60):
		var c0: int = _sentAt()
		if sentTick < 0:
			S.stage.fights[1].dirS.stop = 0.3   # held until the shot's well past
		var t1: float = S.stage.fights[1].T
		SimCore.step(S)
		_drain(S)
		if sentTick < 0 and _sentAt() > c0:
			sentTick = S.tick
		if S.stage.fights[1].T != t1:
			live.append(S.tick)
		if landTick < 0 and q[3].hp < hp0:
			landTick = S.tick
	var firstLive: int = -1
	for t in live:
		if t > sentTick:
			firstLive = t
			break
	ok(sentTick > 0 and firstLive > sentTick + 1 and landTick == firstLive, "a shot on someone held lands the first tick his fight is live (over %d, live again %d, landed %d)" % [sentTick, firstLive, landTick])
	SimCore.dispose(S)


## A mine of p1's: the other fight's enemy sets it off and takes its blast; a partner on it doesn't set it off.
func _mine() -> void:
	for partner in [false, true]:
		var S := _new(13, true)
		var q: Array = _four(S)
		var A = q[0]
		var sh = SimShots.fire(S, 0, "mine", {})
		ok(sh != null, "a mine is laid")
		if sh == null:
			SimCore.dispose(S)
			return
		_put(A, A.x - 3000.0 * A.face, A)
		_put(q[1], A.x - 900.0 * A.face, A)
		var tgt = q[2] if partner else q[3]
		var other = q[3] if partner else q[2]
		_put(other, sh.x + 5000.0, A)
		for t in range(int(SimShots.kinds["mine"].mine.armTicks) + 2):
			SimCore.step(S)
			_drain(S)
		tgt.x = sh.x
		tgt.y = sh.y - SimShots.chest
		tgt.z = sh.z
		tgt.vx = 0.0
		tgt.vy = 0.0
		var hp0: float = tgt.hp
		for t in range(90):
			SimCore.step(S)
			_drain(S)
		if partner:
			ok(sh.fuse < 0 and tgt.hp == hp0, "a partner on the mine doesn't set it off (fuse %d)" % sh.fuse)
		else:
			ok(sh.dead and tgt.hp < hp0, "an enemy of the other fight sets the mine off and takes its blast (%.1f)" % (hp0 - tgt.hp))
		SimCore.dispose(S)


## A beam of p1's along his facing, with p2 (his own target) at own, p3 (a partner) at mate and p4 at foe, each ahead of him
## when positive and far behind when 0. Returns [p4's drop, how often he dropped, the beam, p3's drop, whether p4 was named
## first before it reached him, the shot of p4's fired back across it at tick 3, p4's fight's hold after the hit].
func _beamRun(own: float, mate: float, foe: float, guard: bool = false, dodge: bool = false) -> Array:
	var S := _new(14, true, false, {"well": false})   # (they stand where they're put: a gravity well would draw them a unit or two)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[1], A.x + (own if own > 0.0 else -9000.0) * A.face, A)
	_put(q[2], A.x + (mate if mate > 0.0 else -6000.0) * A.face, A)
	_put(q[3], A.x + foe * A.face, A)
	var b := SimState.Beam.new()
	b.A = A; b.ox = A.x; b.oy = A.y + SimShots.chest; b.ux = A.face; b.uy = 0.0; b.len = 2000.0
	b.p = 0.0; b.t = 0.0; b.life = 0.95; b.w = 24.0 + A.tier * 9.0; b.variant = "HORIZON CLEAVE"; b.col = A.aura
	b.sf = 1.0; b.cap = -1; b.pw = 1.0; b.oz = A.z
	S.beams.append(b)
	var hpMate: float = q[2].hp
	var hp0: float = q[3].hp
	var drops: int = 0
	var last: float = hp0
	var named: bool = false
	var stop1: float = 0.0
	var eat = null
	for t in range(60):
		if guard:
			q[3].stance = 1.0
		if dodge:
			q[3].act.dodgeTick = S.tick
		if t == 3:
			SimStage.enter(S, 1)
			eat = SimShots.fire(S, S.fighters.find(q[3]), "bolt", {"ux": -A.face, "uy": 0.0, "x": SimWrap.wrap(A.x + 300.0 * A.face), "y": b.oy, "z": A.z})
			SimStage.enter(S, 0)
		SimCore.step(S)
		_drain(S)
		S.stage.fights[1].out.fx.clear()
		if b.first == "p4" and q[3].hp == hp0:
			named = true
		if q[3].hp < last:
			drops += 1
			last = q[3].hp
			stop1 = S.stage.fights[1].dirS.stop
	var out: Array = [hp0 - q[3].hp, drops, b, hpMate - q[2].hp, named, eat, stop1]
	SimCore.dispose(S)
	return out


func _beam() -> void:
	var r: Array = _beamRun(0.0, 500.0, 800.0)
	var b = r[2]
	ok(r[1] == 1, "a beam hits the first enemy of the other fight on its line once (%d times, %.1f)" % [r[1], r[0]])
	ok(r[4], "... he's named first on it before it reaches him")
	ok(absf(b.stopAt - 800.0) < 1.0, "... and it stops at him (%.1f)" % b.stopAt)
	ok(r[6] > 0.0, "... his fight holds (%.3f s)" % r[6])
	ok(r[3] == 0.0, "... his partner on the line is passed")
	ok(r[5] != null and r[5].dead, "a shot of the other fight inside the beam is eaten")
	notes.append("beam: %.1f, stopped at %.1f" % [r[0], b.stopAt])
	var g: Array = _beamRun(0.0, 500.0, 800.0, true)
	ok(g[1] == 1 and float(g[0]) < float(r[0]), "... his guard takes some of it (%.1f against %.1f)" % [g[0], r[0]])
	var d: Array = _beamRun(0.0, 500.0, 800.0, false, true)
	ok(d[1] == 0 and d[2].stopAt < 0.0, "... in his dodge it passes him and goes on (%d hits, stop %.1f)" % [d[1], d[2].stopAt])
	var past: Array = _beamRun(600.0, 0.0, 800.0)
	ok(past[1] == 0 and past[2].first == "" and past[2].stopAt < 0.0, "an enemy past the beam's own target isn't first and isn't hit (%d)" % past[1])
	var near: Array = _beamRun(900.0, 0.0, 700.0)
	ok(near[1] == 1 and absf(near[2].stopAt - 700.0) < 1.0, "... one before it is (%d, %.1f)" % [near[1], near[2].stopAt])


## Encounter's call: enemiesNear finds the other fight's enemy, not a partner; strike lands through SimDamage.hit there,
## holding that fight and not this one.
func _blow() -> void:
	var S := _new(15, true)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[1], A.x - 900.0 * A.face, A)
	_put(q[2], A.x + 150.0 * A.face, A)
	_put(q[3], A.x + 300.0 * A.face, A)
	var near: Array = SimCross.enemiesNear(S, A, 1000.0)
	ok(near.size() == 1 and near[0] == q[3], "enemiesNear lists the other fight's enemy and not a partner")
	ok(SimCross.enemiesNear(S, A, 200.0).is_empty(), "... within its reach only")
	var hp0: float = q[3].hp
	SimCross.strike(S, A, q[3], 40.0, {"weight": "light", "stop": 0.05})
	ok(S.stage.mail.size() == 1, "a blow sent across waits on the stage, once (%d)" % S.stage.mail.size())
	SimCore.step(S)
	_drain(S)
	var d: float = hp0 - q[3].hp
	ok(d > 0.0, "... and lands on the next tick (%.2f)" % d)
	ok(S.stage.fights[1].dirS.stop > 0.0 and S.dirS.stop == 0.0, "... holding his fight and not the striker's")
	for t in range(30):
		SimCore.step(S)
		_drain(S)
	ok(absf((hp0 - q[3].hp) - d) < 1e-9 and S.stage.mail.is_empty(), "... once")
	SimCross.strike(S, A, q[2], 40.0, {})
	ok(S.stage.mail.is_empty(), "a blow for a partner is refused")
	notes.append("blow: 40 sent, %.2f landed" % d)
	SimCore.dispose(S)


## A blow on its way follows its body through a trade; a trade between teams is refused with the switch on, and allowed off.
func _trade() -> void:
	var S := _new(16, true)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[3], A.x + 300.0 * A.face, A)
	var hp0: float = q[3].hp
	SimCross.strike(S, A, q[3], 40.0, {"weight": "light"})
	ok(not SimStage.trade(S, q[0], q[3]), "a trade between teams is refused")
	ok(SimStage.trade(S, q[3], q[1]), "a trade between partners is allowed")
	ok(SimStage.fightOf(S, q[3]) == 0, "... and p4 is in fight 0")
	SimCore.step(S)
	_drain(S)
	ok(q[3].hp < hp0 and S.stage.mail.is_empty(), "the blow lands on him in his new fight")
	SimCore.dispose(S)
	var O := _new(16, false)
	var r: Array = _four(O)
	ok(SimStage.trade(O, r[0], r[3]), "with the switch off a trade is as it was")
	SimCore.dispose(O)


## A rollback across hits on their way: the same ticks again, by hash and digest; the hash and digest see the mail.
func _rollback() -> void:
	var S := _new(17, true)
	var q: Array = _four(S)
	var A = q[0]
	_put(q[3], A.x + 300.0 * A.face, A)
	var h0: String = "%s %s" % [str(SimHash.stateHash(S).gameplay), NetDesync.digest(S)]
	SimCross.strike(S, A, q[3], 40.0, {"weight": "light"})
	var h1: String = "%s %s" % [str(SimHash.stateHash(S).gameplay), NetDesync.digest(S)]
	S.stage.fights[1].dirS.stop = 0.1
	if SimShots.ballistic():
		ok(SimCross.fireAt(S, A, "charged", q[3]) != null, "a shot fired across is on its way as the rollback's snapshot is taken")
	ok(h0.get_slice(" ", 0) != h1.get_slice(" ", 0), "the hash sees a hit on its way")
	ok(h0.get_slice(" ", 1) != h1.get_slice(" ", 1), "... and the digest")
	var snap: NetSnapshot = NetSnapshot.take(S)
	SimShots.fire(S, 0, "bolt", {"ux": A.face, "uy": 0.0})
	var hs: Array = []
	for t in range(40):
		SimCore.step(S)
		_drain(S)
		hs.append("%s %s" % [str(SimHash.stateHash(S).gameplay), NetDesync.digest(S)])
	NetSnapshot.restore(S, snap)
	SimShots.fire(S, 0, "bolt", {"ux": A.face, "uy": 0.0})
	var differ: int = 0
	for t in range(40):
		SimCore.step(S)
		_drain(S)
		if "%s %s" % [str(SimHash.stateHash(S).gameplay), NetDesync.digest(S)] != hs[t]:
			differ += 1
	ok(differ == 0, "a rollback across hits and a shot on their way: 40 ticks, %d differ" % differ)
	SimCore.dispose(S)


## Two of the same match, four together and fighting; one holds fight 1 between ticks as NetLan does, and reads the hash and
## the digest there. Every tick the same, and the reads leave fight 1 in S.
func _between() -> void:
	var X := _new(18, true, true)
	var Y := _new(18, true, true)
	for S in [X, Y]:
		var q: Array = _four(S)
		for k in range(1, 4):
			_put(q[k], q[0].x + 120.0 * k * q[0].face, q[0])
	var differ: int = 0
	var kept: bool = true
	for t in range(900):
		SimCore.step(X)
		SimCore.step(Y)
		SimStage.enter(X, 1)
		var hx: String = str(SimHash.stateHash(X).gameplay) + NetDesync.digest(X)
		kept = kept and X.stage.cur == 1
		var hy: String = str(SimHash.stateHash(Y).gameplay) + NetDesync.digest(Y)
		if hx != hy:
			differ += 1
		X.out.fx.clear(); X.out.feed.clear(); X.stage.fights[0].out.fx.clear(); X.stage.fights[0].out.feed.clear()
		_drain(Y)
		Y.stage.fights[1].out.fx.clear()
	ok(differ == 0, "holding fight 1 between ticks changes nothing: 900 ticks, %d differ" % differ)
	ok(kept, "... and the hash and the digest leave S holding it")
	SimCore.dispose(X)
	SimCore.dispose(Y)


## A replay of two fights: players in slots 0 and 2, the computer in 1 and 3, slot 2 handed to the computer half way.
func _replay() -> void:
	var setup: Dictionary = {"intro": false, "fights": 2, "cross": true, "horde": false}
	var S := SimCore.createSim()
	var rec := SimReplay.recorder(S, 21, {"p1": false, "p2": true, "p3": false, "p4": true}, setup)
	ok(rec.replay.ai.has("p3") and rec.replay.ai.has("p4"), "a two-fight replay's header names all four")
	var rng := SimRng.new(99)
	var two: int = 0
	for t in range(900):
		var ins: Array = [null, null, null, null]
		for k in [0, 2]:
			var i := SimIntent.new()
			i.mx = float(int(rng.next() * 255.0) - 127) / 127.0
			i.light = rng.next() < 0.08
			i.heavy = rng.next() < 0.03
			i.guard = rng.next() < 0.2
			ins[k] = i
		if t == 450:
			rec.toggle(2)
		rec.step(ins)
		S.out.fx.clear(); S.out.feed.clear()
	for e in rec.replay.inputs:
		if int(e[1]) == 2:
			two += 1
	var rp: Dictionary = rec.finish()
	ok(two > 0, "slot 2's inputs are recorded (%d entries)" % two)
	var r: Dictionary = SimReplay.play(rp)
	ok(r.ok, "the replay of two fights reproduces (%s at %d)" % [r.reason, r.firstBadTick])
	rp.inputs = rp.inputs.filter(func(e): return int(e[1]) != 2)
	var r2: Dictionary = SimReplay.play(rp)
	ok(not r2.ok, "... and without slot 2's entries it doesn't (%s at %d)" % [r2.reason, r2.firstBadTick])
	SimCore.dispose(S)


## Four computer fighters together: twice, one hash, and nothing to a partner. Then the same seed with the fights apart, on
## and off: each fight the same, tick by tick.
func _ai() -> void:
	var finals: Array = []
	for run in range(2):
		SimCross.sent = {}
		SimCross.landed = {}
		SimCross.partners = 0
		var S := _new(31, true, true)
		var q: Array = _four(S)
		for k in range(1, 4):
			_put(q[k], q[0].x + 200.0 * k * q[0].face, q[0])
		var close: int = 0
		for t in range(2400):
			SimCore.step(S)
			_drain(S)
			S.stage.fights[1].out.fx.clear()
			if SimStage.gap(S) < 2000.0:
				close += 1
		finals.append(str(SimHash.stateHash(S).gameplay) + NetDesync.digest(S))
		if run == 0:
			notes.append("ai together: within 2,000 for %d of 2,400 ticks; sent %s, landed %s" % [close, str(SimCross.sent), str(SimCross.landed)])
			ok(SimCross.partners == 0, "none sent to a partner")
		SimCore.dispose(S)
	ok(finals[0] == finals[1], "two runs one hash")
	for seed in [41, 42]:
		var On := _new(seed, true, true)
		var Off := _new(seed, false, true)
		var first: int = -1
		for t in range(1500):
			SimCore.step(On)
			SimCore.step(Off)
			_drain(On)
			_drain(Off)
			if first < 0 and _fightVals(On) != _fightVals(Off):
				first = t
		ok(first < 0, "seed %d apart: the switch on changes neither fight (first differs at %d)" % [seed, first])
		SimCore.dispose(On)
		SimCore.dispose(Off)


## A shot from outside that meets a building or the ground does there what the same shot of his would do in his own
## fight: his tier sets it and he's its cause ("the same rules as its own shots", cross-fights.md): the dead, his menace,
## his anguish and, with forms, his Witness (a building he brings down costs him, CD-05). A building used to read the fight's last body by Godot's negative index, and
## the ground blasted nothing.
## kind: the shot's (with the ballistic model on only the charged shot digs, so the rows take that one).
func _outsideWorld(kind: String = "bolt") -> void:
	var plain = load("res://sim/director/plain_fight.gd")
	for c in [["building", "menace"], ["ground", "menace"], ["building", "anguish"], ["building", "witness"]]:
		# a wreck feeds no Witness under data/director/plain_fight.json (ADR 0014): it is held off for that row
		plain._force = 0 if c[1] == "witness" else -1
		var a: Array = _worldHit(31, true, c[0], c[1], kind)
		var b: Array = _worldHit(31, false, c[0], c[1], kind)
		var w: String = "%s, the shooter's %s" % [c[0], c[1]]
		ok(float(a[0]) > 0.0 and a[0] == b[0], "a shot from outside meets the %s as its shooter's own shot would (%.4f against %.4f)" % [w, a[0], b[0]])
		if c[1] == "anguish":   # a fall near him, in his own fight, adds the failing to protect that a shooter from outside is not near enough to be charged: the same rows, and at least as much
			ok(float(a[1]) > 0.0 and float(b[1]) >= float(a[1]) and a[2] == b[2], "... his tier sets it and it's his (%s %.6f across, %.6f inside, casualties %.4f against %.4f)" % [c[1], a[1], b[1], a[2], b[2]])
		else:
			ok(a[1] == b[1] and a[2] == b[2], "... his tier sets it and it's his (%s %.6f against %.6f, casualties %.4f against %.4f)" % [c[1], a[1], b[1], a[2], b[2]])
		if c[1] == "menace":
			ok(float(a[3]) == 0.0, "... and nobody of the fight it met is its cause (menace %.6f)" % a[3])
		if c[0] == "building" and c[1] != "menace":
			ok(float(a[1]) != 0.0, "... and the row can tell: it moved his %s (%.6f)" % [c[1], a[1]])
		notes.append("a shot from outside at the %s: %.4f across, %.4f inside; his %s %.6f and %.6f; casualties %.4f and %.4f" % [c[0], a[0], b[0], c[1], a[1], b[1], a[2], b[2]])
	plain._force = -1


## A shot of A's (at tier 4; everyone else at tier 1) meets a plain building with people in it, or open ground, at the same
## point and speed: across, as a shot from outside in fight 1, fired at an enemy there; inside, as his own shot in fight 0.
## meter: menace (A is fight 0's first body with menace), anguish (the first with anguish), witness (the same, with forms
## on and his Witness at 50). Returns [what it did (hit points the building lost, or how far the ground went down), A's
## meter's change, casualties in the fight it met, menace gained by fight 1's bodies (across; 0 inside)].
## Every collateral feed to the meters is 0 in data since Game Design's addendum to Orb's decision 6 (2026-11-14). These
## rows read the shooter's meter from a building he brings down, so for their own runs he has the feeds main had before it
## (menace: destroyed 0.8, emptied 1 by size 1, 2, 3; anguish: destroyed 0.6, emptied 0.5, failed to protect 1),
## put back after.
var _keptFeeds: Array = []
func _worldHit(seed: int, across: bool, what: String, meter: String, kind: String) -> Array:
	var r: Array = _worldHit0(seed, across, what, meter, kind)
	if not _keptFeeds.is_empty():
		var md = _keptFeeds[0]
		md.menaceDestroyed = _keptFeeds[1]
		md.menaceEmptied = _keptFeeds[2]
		md.anguishDestroyedSelf = _keptFeeds[3]
		md.anguishEmptied = _keptFeeds[4]
		md.anguishFailed = _keptFeeds[5]
		_keptFeeds = []
	return r


func _feeds(A) -> void:
	var md = A.md
	_keptFeeds = [md, md.menaceDestroyed, md.menaceEmptied.duplicate(), md.anguishDestroyedSelf, md.anguishEmptied, md.anguishFailed]
	if A.hasMenace:
		md.menaceDestroyed = 0.8
		md.menaceEmptied = [1.0, 2.0, 3.0]
	if A.hasAnguish:
		md.anguishDestroyedSelf = 0.6
		md.anguishEmptied = 0.5
		md.anguishFailed = 1.0


func _worldHit0(seed: int, across: bool, what: String, meter: String, kind: String) -> Array:
	var S := _new(seed, true, false, {"forms": true} if meter == "witness" else {})
	var A = null
	for f in S.fighters:
		if A == null and (f.hasMenace if meter == "menace" else f.hasAnguish):
			A = f
	ok(A != null, "fight 0 has a body with %s" % meter)
	if A == null:
		SimCore.dispose(S)
		return [0.0, 0.0, 0.0, 0.0]
	_feeds(A)
	if meter == "witness":
		ok(SimForms.has(S, A), "... and forms for him")
		if not SimForms.has(S, A):
			SimCore.dispose(S)
			return [0.0, 0.0, 0.0, 0.0]
		A.form.witness = 50.0
	for f in SimStage.bodies(S):
		f.tier = 4.0 if f == A else 1.0
	var D = null
	for f in S.stage.fights[1].fighters:
		if D == null and SimCross.team(f) != SimCross.team(A):
			D = f
	var b = null
	if what == "building":
		for c in S.buildings:
			if c.alive and c.floors < WorldBrunt.FLOORS_MIN and c.popAlive > 0.0 and (b == null or c.maxhp > b.maxhp):
				b = c
		ok(b != null, "a plain building with people in it stands on the line")
		if b != null and meter == "anguish":
			A.x = SimWrap.wrap(b.x - 500.0)   # the hero a few body heights from it: within the reach his anguish reads
		if b == null:
			SimCore.dispose(S)
			return [0.0, 0.0, 0.0, 0.0]
	var sh = null
	if across:
		sh = SimCross.fireAt(S, A, kind, D)
		SimStage.enter(S, 1)
	else:
		sh = SimShots.fire(S, S.fighters.find(A), kind, {"ux": A.face, "uy": 0.0})
	ok(sh != null, "the %s is made (%s)" % [kind, "across" if across else "inside"])
	if sh == null:
		SimCore.dispose(S)
		return [0.0, 0.0, 0.0, 0.0]
	var x: float = b.x if b != null else SimWrap.wrap(A.x + 300.0 * A.face)
	var z: float = WorldBrunt.faceZ(b) if b != null else A.z
	var g: float = WorldTerrain.groundY(S, x, z)
	sh.x = x
	sh.y = g + (30.0 if b != null else 0.0)
	sh.z = z
	sh.vx = 900.0 * A.face
	sh.vy = 0.0 if b != null else -300.0
	var m0: float = _meter(A, meter)
	var c0: float = S.world.casualties
	var o0: float = 0.0
	for f in S.fighters:
		o0 += f.menace
	var did: float = 0.0
	if b != null:
		b.wear = -1.0   # it shows already: every hit counts at once
		if meter == "witness":
			b.hp = minf(b.hp, 1.0)   # Witness reads what falls (CD-05): this one falls to the bolt
		var hp0: float = b.hp
		SimShots.hitStructure(S, sh, b)
		did = hp0 - b.hp
		if meter == "witness":
			ok(not b.alive, "... the building falls to it, so his Witness reads its mass (%s)" % ("across" if across else "inside"))
		else:
			ok(b.alive, "... the building still stands, so its hit points tell the tier (%s)" % ("across" if across else "inside"))
	else:
		SimShots.hitWorld(S, sh, "ground")
		did = g - WorldTerrain.groundY(S, x, z)
	var o1: float = 0.0
	for f in S.fighters:
		o1 += f.menace
	var out: Array = [did, _meter(A, meter) - m0, S.world.casualties - c0, (o1 - o0) if across else 0.0]
	SimCore.dispose(S)
	return out


func _meter(f, meter: String) -> float:
	if meter == "menace":
		return f.menace
	if meter == "anguish":
		return f.anguish
	return f.form.witness


# ---------------------------------------------------------------- the ballistic model on

## f is held at (x, y), still, at ref's depth.
func _hold(f, x: float, y: float, ref) -> void:
	f.x = SimWrap.wrap(x)
	f.y = y
	f.z = ref.z
	f.vx = 0.0
	f.vy = 0.0


## One seeking shot of this kind at an enemy 600 in front of its shooter, both held still 400 up: across (SimCross.fireAt), at the enemy in the
## other fight, or inside (SimShots.fire), at his own rival, with the one it isn't for far behind. at: the shooter's fight (0: p1's, 1: p3's), in S
## as he fires, as in his own tick. The match's flat-out base is the setup's, not the data's. Its damage is just short of a full one's: a full charged
## shot of his own rival's knocks him back too, and one from outside never does (DirBlast.hit). Returns [its speed as it left (units a second; 0 when
## none was made), his own flat out, its life, the drop, the tick it landed or -1, whether it ended].
func _seek(kind: String, across: bool, at: int, tier: float, guard: bool) -> Array:
	var S := _new(23, true, false, {"power": true, "flatOut": 7000.0})
	var q: Array = _four(S)
	var A = q[at * 2]
	var own = q[at * 2 + 1]
	var other = q[3 - at * 2]
	var T = other if across else own
	A.tier = tier
	var x0: float = A.x
	var y0: float = A.y + 400.0
	var way: float = A.face   # (he turns to his own rival as he's stepped)
	_hold(A, x0, y0, A)
	_hold(T, x0 + 600.0 * way, y0, A)
	_hold(own if across else other, x0 - 6000.0 * way, y0, A)
	_hold(q[2 - at * 2], x0 - 9000.0 * way, y0, A)
	DirInterrupt.si(A, DirInterrupt.BLAST_AT, S.tick)
	SimStage.enter(S, at)
	var flat: float = SimShots.flatOut(S, A)
	var dmg: float = float(SimShots.kinds[kind].dmg) * SimDir.shotScale() * 0.9
	var sh = SimCross.fireAt(S, A, kind, T, {"dmg": dmg}) if across else SimShots.fire(S, S.fighters.find(A), kind, {"target": S.fighters.find(T), "dmg": dmg})
	SimStage.enter(S, 0)
	if sh == null:
		SimCore.dispose(S)
		return [0.0, flat, 0, 0.0, -1, false]
	sh.fresh = false   # (fired between ticks, here: his own would wait a tick that one fired across doesn't)
	var v: float = SimDetMath.hypot(sh.vx, sh.vy)
	var life: int = sh.life
	var hp0: float = T.hp
	var landed: int = -1
	for t in range(60):
		_hold(A, x0, y0, A)
		_hold(T, x0 + 600.0 * way, y0, A)
		if guard:
			T.stance = 1.0
		SimCore.step(S)
		_drain(S)
		S.stage.fights[1].out.fx.clear()
		if T.hp < hp0:
			landed = t
			break
	var out: Array = [v, flat, life, hp0 - T.hp, landed, sh.dead]
	SimCore.dispose(S)
	return out


## A blast press of p1's, through his pad's intent, with p4, the other fight's enemy, 1,500 in front of him and his own rival far off: a light, or a
## heavy held to its full charge. Returns [the kind of shot made in p4's fight ("" for none), ki spent, p4's drop].
func _press(heavy: bool) -> Array:
	var S := _new(24, true, false, {"outside": true})
	var q: Array = _four(S)
	var A = q[0]
	for f in q:
		f.ai = null
	var x0: float = A.x
	var y0: float = A.y + 400.0
	var way: float = A.face
	A.act.v2 = true   # (the pad's path: its intent's mode is read)
	A.ki = 100.0
	var hp0: float = q[3].hp
	var kind: String = ""
	var spent: float = 0.0
	for t in range(160):
		_hold(A, x0, y0, A)
		_hold(q[3], x0 + 1500.0 * way, y0, A)
		_hold(q[1], x0 - 6000.0 * way, y0, A)
		_hold(q[2], x0 - 9000.0 * way, y0, A)
		var i := SimIntent.new()
		i.mode = 1   # the energy family
		i.light = t == 0 and not heavy
		i.heavy = t == 0 and heavy
		i.heavyHeld = heavy and t < 60
		var ki0: float = A.ki
		SimCore.step(S, [i, SimIntent.new(), SimIntent.new(), SimIntent.new()])
		_drain(S)
		S.stage.fights[1].out.fx.clear()
		if kind == "" and not S.stage.fights[1].shots.is_empty():
			kind = S.stage.fights[1].shots[0].kind
			spent = ki0 - A.ki
		if q[3].hp < hp0:
			break
	var out: Array = [kind, spent, hp0 - q[3].hp]
	SimCore.dispose(S)
	return out


## Four computer fighters with shots from outside on, put back every second with each one's nearest enemy in the other fight and his own rival far
## off: how many shots they fired across. A SCRIPT ERROR line of theirs fails the gate, whatever the count says.
func _fourFire() -> void:
	var S := _new(33, true, true, {"outside": true})
	var q: Array = _four(S)
	var x0: float = q[0].x
	var y0: float = q[0].y
	var fired: int = 0
	for t in range(1800):
		if t % 60 == 0:
			for c in [[0, 0.0], [3, 1200.0], [1, 8000.0], [2, 9200.0]]:
				if q[c[0]].state == "free":
					_hold(q[c[0]], x0 + float(c[1]), y0, q[0])
		SimCore.step(S)
		for o in [S.out, S.stage.fights[1].out]:
			for e in o.feed:
				if String(e.tag).ends_with(" FIRES ACROSS"):
					fired += 1
			o.fx.clear()
			o.feed.clear()
	ok(fired > 0, "four computer fighters fire across at each other (%d shots in 1,800 ticks)" % fired)
	notes.append("ballistic, four computer fighters: %d shots fired across in 1,800 ticks" % fired)
	SimCore.dispose(S)


## The rows of a shot that crosses, again with the model on, and what only it has: the speed by the shooter's own flat out.
func _ballistic() -> void:
	SimShots.ballisticOverride = 1
	for kind in SimShots.kinds:
		if SimShots.kinds[kind].mine != null:
			continue   # a mine stays in its layer's fight: its blast crosses (_mine, below)
		var share: float = float(SimShots.bal[kind].overFlat)
		var speeds: Array = []
		for c in [[0, 1.0, false], [0, 4.0, false], [1, 4.0, false], [0, 1.0, true]]:
			var a: Array = _seek(kind, true, c[0], c[1], c[2])
			var b: Array = _seek(kind, false, c[0], c[1], c[2])
			var w: String = "%s, fired across from fight %d at tier %d%s" % [kind, c[0], int(c[1]), ", guarded" if c[2] else ""]
			var want: float = share * float(a[1]) if share > 0.0 else float(SimShots.kinds[kind].speed) * SimShots.TPS
			ok(float(a[0]) > 0.0, "%s: it's made, ballistic on" % w)
			ok(absf(float(a[0]) - want) < 1e-6 and absf(float(a[0]) - float(b[0])) < 1e-6, "... at the speed his own shots have (%.2f across, %.2f inside, %.2f by the rule)" % [a[0], b[0], want])
			ok(a[2] == b[2] and int(a[2]) > 0, "... with the life they have (%d and %d ticks)" % [a[2], b[2]])
			ok(float(a[3]) > 0.0 and absf(float(a[3]) - float(b[3])) < 1e-9 and a[4] == b[4] and a[5], "... and lands as they do (%.3f after %d ticks, against %.3f after %d)" % [a[3], a[4], b[3], b[4]])
			speeds.append(a[0])
			notes.append("ballistic, %s: %.0f units a second, %.2f after %d ticks; his own %.0f, %.2f after %d" % [w, a[0], a[3], a[4], b[0], b[3], b[4]])
		if share > 0.0:
			ok(float(speeds[1]) > float(speeds[0]), "%s, fired across: faster at tier 4 than at tier 1, by its shooter's own level (%.0f against %.0f)" % [kind, speeds[1], speeds[0]])
		for c in [[false, false, "clean, the plain rule"], [true, true, "guarded"]]:
			var over: Array = _bolt(11, true, c[0], c[1], false, kind)
			var stay: Array = _bolt(11, false, c[0], c[1], false, kind)
			ok(int(over[1]) > 0 and float(over[0]) > 0.0 and absf(float(over[0]) - float(stay[0])) < 1e-9, "%s, gone over: it lands as from inside, ballistic on, %s (%.3f against %.3f, over at %d)" % [kind, c[2], over[0], stay[0], over[1]])
	for heavy in [false, true]:
		var p: Array = _press(heavy)
		var kind2: String = "charged" if heavy else "bolt"
		var cost: float = float(DirBlast.data()["heavy" if heavy else "light"].ki)
		ok(p[0] == kind2 and float(p[2]) > 0.0, "a %s press with his focus across fires a %s into the other fight, and it lands, ballistic on (made \"%s\", %.2f)" % ["held heavy" if heavy else "light", kind2, p[0], p[2]])
		ok(absf(float(p[1]) - cost) < 0.5, "... and is paid for (%.2f ki of %.0f)" % [p[1], cost])
	_shot()
	_outsideWorld("charged")
	_deflect()
	_held()
	_mine()
	_rollback()
	_fourFire()
	SimShots.ballisticOverride = 0


func _fightVals(S: SimState) -> Array:
	var v: Array = []
	for i in range(S.stage.fights.size()):
		SimStage.enter(S, i)
		v.append_array(SimHash.collect(S, "gameplay"))
	SimStage.enter(S, 0)
	return v


func _run() -> void:
	if negative:
		for mode in [1, 2, 3]:
			SimCross.blind = mode
			var f0: int = fails
			print("-- planted: %s" % ["", "lost", "landed twice", "a shot lost going over"][mode])
			if mode == 3:
				_shot()
			else:
				_blow()
			var seen: int = fails - f0
			fails = f0
			ok(seen > 0, "the negative control's planted break %d is seen (%d checks)" % [mode, seen])
		SimCross.blind = 0
		print("CROSS negative control: %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	_shot()
	_outsideWorld()
	_deflect()
	_held()
	_mine()
	_beam()
	_blow()
	_trade()
	_rollback()
	_between()
	_replay()
	_ai()
	_ballistic()
	for n in notes:
		print("  " + n)
	print("CROSS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _init() -> void:
	WorldDefault.data()   # its data loaded first: a first load would set the mode back to the data's
	WorldDefault.K_MODE = "arena"   # this check's stages are written on the hand-made arena (GW1b review B-02: once the mode is planet, a match that names no world plays planet 7). A 2v2 on the planet is World's and Encounter's to cover
	negative = OS.get_cmdline_user_args().has("--negative-control")
	SimShots.ballisticOverride = 0   # the rows but _ballistic's are written on shots that travel as main's do
	_run()
