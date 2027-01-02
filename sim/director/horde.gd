class_name DirHorde
extends RefCounted
## The horde's first size, the director's side (Game Design's page docs/design/horde-first-size.md; the mechanics docs/ep/proposals/horde-trial-design.md
## sections 3 and 6.4). Encounter's trial, ported to main by Simulation (2026-12-06) as a draft for Encounter's review.
## The run: the waves, the refills, the falls, the end. No exchange in a horde match: the pack is fought outside it.
## No draw from the match's stream: keyed draws only, each with its own key (the count of bodies sent, or the run's tick and the place).
## A fighter's mark is read through DirBrawl.rivalOf, never by the counted spelling.
## The kept target (interrupts.json target, off on main; the target spec's step 1): a seat keeps one target, or nobody, until it points at
## another, the target falls, it flies past the leash, or it escapes. Its target is its mark while its T_ON integer is 1 (both hashed).
## Hold to go (target.hold, off on main; the target spec's step 5): a face press that found nobody to hit, held, flies after the player's own
## target, or first takes whom the press turned them to face (_holdStep).

const WEIGHT: Array = ["", "light", "medium", "heavy"]


static func on(S: SimState) -> bool:
	return S.hordeOn


static func _c() -> Dictionary:
	return SimHorde.data()


static func capTicks() -> int:
	return int(round(float(_c().cap.seconds) / SimConst.DT))


# ---- Section 4 (rulings-2026-12-20.md): the host sets the waves (horde.json play.hostWaves; off on main) ---------------------------------------

static func hostWavesOn() -> bool:
	return SimHorde.hostWaves()


## The run's wave count: with the host's row on, the match's (S.horde.count: the setup's "waves", 1 to 12, or play.hostWavesDefault);
## off, the data's own waves, as today.
static func runCount(S: SimState) -> int:
	if not hostWavesOn():
		return _c().waves.size()
	return clampi(S.horde.count, 1, 12)


## Wave n's mix (n from 1) in a run of runCount waves. Off: the data's row n, as today. On: a run no longer than the data's rows takes rows spread
## evenly from the first to the last, rounding halves up, so its last wave is always the last row's mix (3 of 8 rows: 1, 5 and 8); a longer one plays the rows, then each
## wave past them has play.climb more of each kind (2 fodder fewer, 2 more bruisers, 1 more speedster), fodder never under none. Toughness rises by
## section 1 whatever the row.
static func waveRow(S: SimState, n: int) -> Dictionary:
	var rows: Array = _c().waves
	var m: int = rows.size()
	if not hostWavesOn():
		return rows[n - 1]
	var count: int = runCount(S)
	if count <= m:
		var i: int = m if count == 1 else int(floor(1.0 + float(n - 1) * float(m - 1) / float(count - 1) + 0.5))
		return rows[clampi(i, 1, m) - 1]
	if n <= m:
		return rows[n - 1]
	var last: Dictionary = rows[m - 1]
	var cl: Dictionary = _c().play.climb
	var past: int = n - m
	return {"fodder": maxi(0, int(last.fodder) + past * int(cl.fodder)), "bruiser": int(last.bruiser) + past * int(cl.bruiser), "speedster": int(last.speedster) + past * int(cl.speedster)}


## The run's backstop: with the host's row on, play.capPerWave seconds a wave of its count; off, cap.seconds, as today.
static func capTicksOf(S: SimState) -> int:
	if not hostWavesOn():
		return capTicks()
	return int(round(float(_c().play.capPerWave) * float(runCount(S)) / SimConst.DT))


## Seats with a pad on them (the computer flag off).
static func pads(S: SimState) -> int:
	var n: int = 0
	for k in range(SimHorde.seats):
		if S.fighters[k].ai == null:
			n += 1
	return n


## Played seats that are up: in the run, not away, not down.
static func ups(S: SimState) -> int:
	var n: int = 0
	for k in range(SimHorde.seats):
		var P = S.fighters[k]
		if P.ai == null and not P.out and P.hd.phase != 7:
			n += 1
	return n


## The pack plays two-player values: both seats played, and not one player left up this wave.
static func two(S: SimState) -> bool:
	return pads(S) >= 2 and S.horde.lone == 0


## One player left up (Game Design, docs/design/horde-trial.md, 2026-11-15): in a wave sized for two, or with two played, once fewer than two
## are up the pack plays one-player values at once and until the next wave. The lane gap goes back to the one-player value from this tick:
## a lane waiting out the two-player gap waits the difference too. A wave sized for two loses what a one-player wave would not have left
## (its remaining count x 1/countMul, taken from the bodies still to send, the largest kind first). The live bodies keep their toughness.
static func _lone(S: SimState) -> void:
	var R = S.horde
	if R.lone != 0 or R.wave <= 0 or R.rest > 0 or not bool(_c().two.get("lone", true)):
		return
	if ups(S) >= 2 or (R.size2 == 0 and pads(S) < 2):
		return
	var g0: int = gapTicks(S)
	R.lone = 1
	var dg: int = gapTicks(S) - g0
	if dg != 0:
		for i in range(R.lane.size()):
			if R.lane[i] > S.tick:
				R.lane[i] += dg
	var cut: int = 0
	if R.size2 == 1:
		var want: int = int(floor(float(R.up) / float(_c().two.countMul) + 0.5))
		cut = clampi(R.up - want - DirSwarmFour.owed(S), 0, _left(R))   # (one that flies off the field is one of them)
		for _n in range(cut):
			var big: int = 0
			for i in range(1, 3):
				if R.mix[i] > R.mix[big]:
					big = i
			R.mix[big] -= 1
		R.up -= cut
	SimFx.cue(S, null, "horde_lone", str(cut), str(R.up))
	if R.up <= 0:
		_cleared(S)


static func _left(R) -> int:
	return R.mix[0] + R.mix[1] + R.mix[2]


## Once a live tick, from DirExchange.dirUpdate, beside DirOutside.tick.
static func tick(S: SimState, dt: float) -> void:
	_retry.clear()   # (this tick's refused carries only: never one from another tick or another state)
	if dt <= 0.0 or not S.hordeOn or S.horde.over != 0:
		return
	_seats(S)
	if ups(S) == 0 and pads(S) > 0:
		_end(S, 2)   # whoever was still up has left, and who stays is down: nobody could clear the wave that gets them up (_down's rule, for a leave)
		return
	_lone(S)
	if S.horde.t == 0 and roofOn():
		_roofStart(S)   # the roof send's start town read (Game Design's rulings 2026-12-11 section 1c; Simulation's match setup has moved the seats there)
	_run(S)
	if S.horde.over != 0:
		return
	DirSwarmFour.tick(S)   # four places when two play: who comes over, who leaves (swarm.four; nothing at three)
	_marks(S)
	DirPileChase.ends(S)   # (chase)
	if roofOn():
		_roofRead(S)
	if DirSwarm.on():
		DirSwarm.tick(S)   # who holds which post and who attacks (swarm, off on main)
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		var h = f.hd
		if f.out or h.phase == 7:
			continue
		if h.phase == 8:
			_jugTick(S, k)   # a broken body (section 2): its landings, its window, down
			if S.horde.over != 0:
				return
			continue
		if h.kind == 0:
			DirOpenHand.seatTick(S, f)   # the grab: its reach, its hold and their ends, before a dodge is read (nothing without one)
			_worn(S, f)
			_graceRead(S, f)
			if f.act.dodgeTick != h.dg:   # a new dodge tap: clean when no other tap came in the again-time before it
				h.dgOk = 1 if f.act.dodgeTick - h.dg > int(_c().play.dodgeAgainTicks) or h.dgOk == 2 else 0   # (2, with spoils on: the tap before beat a blow, so this one is clean at once)
				h.dg = f.act.dodgeTick
			if holdOn():
				_holdStep(S, f, dt)   # hold to go (the target spec's step 5): the held press's count, its take, its flight
			if DirFinish.on(S):
				DirFinish.keepAim(f)   # section 2a: a kept strike's aim, as its stick is let go
				DirFinish.seatTick(S, f)   # ... and its hold at a finish's blow
				DirPileChase.seatTick(S, f)   # the stick since its last send, and the swing a chase owes (chase)
			if spoilsOn():
				_coverStep(S, f)   # what a clean dodge still covers ends with a blow, a charge, a shot, a beam or a grab of their own
				_guardStep(S, f)   # the guard is down while a blow or a charge of theirs is on its way (before the charge reads its stick: a guard press drops it, and nothing is thrown)
			if chargeOn() and _tg(f, T_CH) != 0:
				_chargeTick(S, f, dt)   # section 5: a held B or stick strike climbs the ladder, and goes at its release
			DirChargeAround.tick(S, f)   # chargeAround: a charge let go at nobody comes out at its time
			DirQuickTap.tick(S, f)   # quickTap: a B let go too early comes at its time
			if heldOn() and _tg(f, H_N) != 0:
				_heldStep(S, f)   # section 2b: X still down after its blow landed: the flurry's next blow, or its end
			if h.at != 0 and (h.t > 0 or f.rush != null or (spoilsOn() and f.input.guardPress)) and (f.input.dodge or f.input.guardPress):   # (spoils: a guard press drops any blow on its way)
				DirPileChase.off(S, f, "dodge" if f.input.dodge else "guard")   # (chase)
				h.at = 0   # the player's own lunge, called off by a dodge or a guard press: at once, at no cost
				h.buf = 0
				h.t = 0
				f.rush = null
				SimFx.cue(S, f, "horde_blow", "off", "")
				continue
			if h.at != 0 and h.t > 0 and S.tick >= h.t:
				_fly(S, f)   # the lunge's wind-up is over: the flight to the body
		else:
			f.power = 0.0   # a pack body's power stays at nothing: no tier, no form, no stronger blow
			if knockOn() and _tg(f, T_GROUND) != 0:
				_alongGround(S, f)   # a standing body knocked along the ground: its next step
			if h.phase == 1 and f.rush != null and DirWalls.packPaced(S, f):
				h.t = 0   # (a building on its way: the ease is planned once it's past)
			elif h.phase == 1 and f.rush != null and entryEase() > 0:
				_easeIn(S, f)   # the entrance's eased end
			if h.phase == 1 and f.rush == null:
				if entryEase() > 0:
					h.t = 0   # (the eased entrance's arrival tick)
				h.phase = 2   # arrived, 4 bh out: in the fight, free to wind up after the settle
				h.ready = S.tick + int(_c().play.settleTicks)
				if DirSwarm.on():
					DirSwarm.arrived(S, f)   # (swarm: no settling in)
			if h.phase == 5 and DirOffFeet.tick(S, f):
				continue   # knocked off its feet, and the landing broke it open
		if h.kind == 0 and h.at != 0:
			DirPileChase.stands(S, f)   # (chase) where the walls will have it, and inside its limit, before its next step is planned or its blow read
		if h.kind == 0 and h.at != 0 and h.t <= 0 and f.rush != null:   # (below 0: the run's count, _noNearer)
			_pace(S, f)   # the lunge in flight: paced by distance, never past its reach
		if h.at != 0 and S.tick >= h.at:
			if h.kind == 0:
				_land(S, f)   # a player's pack blow
			else:
				_strike(S, f)   # a pack body's
		elif h.kind != 0 and DirFinish.sent(f):
			DirFinish.tick(S, k)   # section 2a: a finished body in flight: down when it stops, or when its time is up
			if S.horde.over != 0:
				return
		elif h.kind != 0 and h.phase == 6 and f.state != "launched" and f.rush == null:
			DirSwing.tipLanded(S, k)   # a building tip waiting for this body turns now (section 2.1's note)
			_away(S, k, "sent")   # a sent body has landed: its place goes away
		elif h.kind != 0 and (h.phase == 4 or h.phase == 5) and S.tick >= h.t:
			h.phase = 2   # open or reeling, over: back to the crowd, free to wind up when a lane is
			h.ready = maxi(h.ready, S.tick) if DirSwarm.on() else S.tick   # (swarm: ... or once its own rest is over)
	_carryRetry(S)


## GB-023 (QA's re-read, 2026-12-11): a fall in this loop (a seat's blow lands before the flight slots are walked) can find both of its seat's
## flight slots busy while one of them lands later in the same loop. Each such refused carry is tried once more after the loop, so a slot freed
## that tick is used. A shot's fall comes after the loop (DirHorde.shots), with every landing of its tick already parked: it needs none.
## noCarryRetryForTests (tests only): the carry as it was, tried once at the fall.
static var _retry: Array = []   # [place, felling seat, the body] refused at their fall this tick
static var noCarryRetryForTests: bool = false
static func _carryRetry(S: SimState) -> void:
	if noCarryRetryForTests:
		_retry.clear()
		return
	for e in _retry:
		var k: int = int(e[0])
		var j: int = SimHorde.carry(S, k, int(e[1])) if S.fighters[k] == e[2] else -1
		if j >= 0:
			tipCarried(S, k, j)
			S.fighters[k].hd.t = S.tick + int(_c().respawn.ticks)   # its place refills, as at the fall
	_retry.clear()


## A seat's computer flag flipped by the host (a pad joined or left, SimCore.toggleAI). A pad taking a seat for the first time in the run gets a
## fresh body 40 bh from the other seat; one coming back gets the seat as it was left (its body and its phase: in the fight, or down), beside the
## other seat. It is the player's from that tick: nothing flies it in. A seat let go goes away, its phase and body kept.
static func _seats(S: SimState) -> void:
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		var h = P.hd
		if P.ai == null and P.out:
			var Q = null
			for q in range(SimHorde.seats):
				if q != s and not S.fighters[q].out:
					Q = S.fighters[q]
			var side: float = -1.0 if s < SimHorde.seats - 1 else 1.0
			var x: float = SimWrap.wrap(Q.x + side * float(_c().respawn.spawnBh) * DirBands.BH) if Q != null else P.x
			var y: float = Q.y if Q != null else maxf(60.0, SimFighter.floorFor(S, P, P.x, 0.0))
			if h.was == 0:
				SimHorde.fresh(S, s, String(P.id), x, y)
				h.phase = 2
				h.was = 1
			else:
				P.x = x
				P.y = maxf(y, SimFighter.floorFor(S, P, x, 0.0))   # never inside the ground at its new place (Simulation's G3, runs 814 and 934)
				P.vx = 0.0
				P.vy = 0.0
			P.out = false
			S.horde.mark[s] = _nearestPack(S, P)
			if targetOn():
				_ts(P, T_ON, 0)   # a seat joins with nobody: its mark is whom it faces until a press picks
			if holdOn() and _tg(P, T_HOLD) != 0:
				_holdEnd(S, P, "left", "he left", false)   # (a hold left behind when the seat went: never flown on its return)
			SimFx.cue(S, P, "horde_join", "fresh" if h.taken == 0 and h.downs == 0 else "back", "")
		elif P.ai != null and not P.out:
			DirOpenHand.cut(S, P, true)   # (whoever it held is let go before it's parked)
			P.out = true   # let go: away, its phase and body kept; every wind-up at it spoiled
			_heldEnd(S, P, "left")
			DirQuickTap.drop(P)
			h.at = 0
			h.buf = 0
			h.t = 0
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				if not f.out and S.horde.mark[k] == s and f.hd.phase == 3:
					_spoil(S, f)
			SimHorde.park(P)
			SimHorde.unaim(S, P)   # parked: an entrance flying at the seat would follow it up
			SimFx.cue(S, P, "horde_leave", "", "")


## The run's clock, the wave, the refills, the backstop.
static func _run(S: SimState) -> void:
	var R = S.horde
	R.t += 1
	if R.t >= capTicksOf(S):
		_end(S, 3)
		return
	if R.rest > 0:
		DirSwing.atRest(S, R.rest, int(_c().rest.ticks))   # the rest swing (horde.json rest.swing; off on main)
		R.rest -= 1
		if R.rest == 0:
			_wave(S)
		return
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out and f.hd.t > 0 and S.tick >= f.hd.t and _left(R) > 0 and not DirSwarmFour.shut(S, k):
			_refill(S, k)


## The next wave starts: its count (x the two-player count with both seats in), the three places staggered in.
static func _wave(S: SimState) -> void:
	var R = S.horde
	R.wave += 1
	var row: Dictionary = waveRow(S, R.wave)
	var m: float = float(_c().two.countMul) if pads(S) >= 2 else 1.0
	R.size2 = 1 if pads(S) >= 2 else 0
	R.lone = 0   # two-player values come back at the next wave (Game Design, 2026-11-15)
	R.mix = PackedInt32Array([int(floor(float(row.fodder) * m + 0.5)), int(floor(float(row.bruiser) * m + 0.5)), int(floor(float(row.speedster) * m + 0.5))])
	R.up = _left(R)
	if DirSwarm.on():
		DirSwarm.wave(S)
	for i in range(SimHorde.places):
		var f = S.fighters[SimHorde.seats + i]
		if f.out:
			f.hd.t = S.tick + i * SimHorde.staggerTicks
	SimFx.cue(S, null, "horde_wave", str(R.wave), str(R.up))


## An away place comes in: the kind by a keyed draw over what the wave has left, the side by another, made fresh 40 bh from its mark.
static func _refill(S: SimState, k: int) -> void:
	var R = S.horde
	var f = S.fighters[k]
	var r: float = SimRng.keyed(int(S.game.seed), "horde.kind", R.sent) * float(_left(R))
	var kind: int = 3
	var acc: float = 0.0
	for i in range(3):
		acc += float(R.mix[i])
		if r < acc:
			kind = i + 1
			break
	R.mix[kind - 1] -= 1
	var u: float = SimRng.keyed(int(S.game.seed), "horde.side", R.sent)
	var p: int = _markFor(S)
	var P = S.fighters[p]
	var back: float = DirSwarm.side(S, P, k) if DirSwarm.on() else 0.0   # (swarm, payback: from where the one it comes for flew)
	var fs: float = _foldSide(S, P, k) if back == 0.0 else back
	var side: float = (-1.0 if u < 0.5 else 1.0) if fs == 0.0 else fs   # the fold: a folded place arrives from the houses' side (its circle sits there)
	var c: Dictionary = SimHorde.packCfg(kind)
	SimHorde.fresh(S, k, String(c.fighter), SimWrap.wrap(P.x + side * float(_c().respawn.spawnBh) * DirBands.BH), P.y)
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = kind
	f.hd.phase = 1
	f.hd.worth = _arriveWorth(S, kind, c)   # with two players up the pack is tougher (Game Design, 2026-11-15); section 1's by wave with toughByWave on
	f.face = -side
	R.mark[k] = p
	R.sent += 1
	if back != 0.0:
		DirSwarm._s(f, DirSwarm.W_COMES, p + 1)   # (owed to that player alone)
	_enter(S, f, P)
	SimFx.cue(S, f, "horde_arrive", SimHorde.KINDS[kind], String(P.keys))


## A place's mark when it arrives: the seated player with fewer pack bodies on them; on a tie, the one whose latest pack blow was due longest ago
## (three places over two seats always leave one with two: a tie to the lower slot kept the pack 2 to 1 on seat 0 for the whole run), then the lower slot.
static func _markFor(S: SimState) -> int:
	if DirSwarmFour.on(S):
		return DirSwarmFour.markFor(S)
	var best: int = 0
	var bn: int = 1 << 20
	var bd: int = 1 << 30
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if P.out or P.hd.phase == 7:
			continue
		var n: int = 0
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			if not S.fighters[k].out and S.horde.mark[k] == s:
				n += 1
		if n < bn or (n == bn and P.hd.due < bd):
			bn = n
			bd = P.hd.due
			best = s
	return best


## Tests only (T2's stand-in for the blows): the body in slot k falls to a blow of weight w.
static func fell(S: SimState, k: int, w: int = 1) -> void:
	_fell(S, null, S.fighters[k], w)


static var noCarryForTests: bool = false   # tests only: a sent body stays in its place (Simulation's fall_flight_check drives SimHorde.carry itself)
## A pack body's toughness is spent: counted once. A light drops it where it stands (away at once); a medium sends it 1 bh; a heavy launches it
## for real, through buildings, by the launch that exists (_send). A sent body goes away when it lands, and is never picked or counted again.
static func _fell(S: SimState, A, M, w: int) -> void:
	var R = S.horde
	var k: int = S.fighters.find(M)
	if M.out or M.hd.phase == 6:
		return
	R.felled += 1
	R.up -= 1
	_spoil(S, M)
	SimHorde.unaim(S, M)   # felled: never picked again, so no lunge flies on after it (a sent body isn't away until it lands)
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if not Q.out and S.fighters.find(_blowBody(S, Q)) == k and Q.hd.at != 0 and Q.hd.t > 0:
			Q.hd.t = 0   # a lunge still winding up at it never flies: its mark moves to the nearest body, anywhere; the blow whiffs at its tick
	if targetOn():
		_fallen(S, k, A)   # a seat whose target it was takes the nearest in front within target.nearBh, or nobody, said
	if A != null and A.hd.kind == 0 and bool(_c().energyOnFall.enabled):   # energy for a knock-out (page section 4; off until Orb answers question 6)
		A.ki = SimMathx.jmin(100.0, A.ki + float(_c().energyOnFall.fodder if M.hd.kind == 1 else _c().energyOnFall.grunt))
	if w <= 1 or A == null:
		_away(S, k, "dropped")
	elif w == 2:
		M.hd.phase = 6
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(M.x + A.face * float(_c().blow.sendBh.medium) * DirBands.BH)
		r.py = M.y
		r.pz = M.z
		r.end = S.T + DirWalls.stopShort(S, M, r, 6.0) * SimConst.DT   # the walls: a send stops a skin short of a building's face (DirWalls.stopShort)
		M.rush = r
		SimFx.cue(S, M, "horde_fall", "sent", SimHorde.KINDS[M.hd.kind])
	else:
		M.hd.phase = 6
		M.rush = null
		var sent: Dictionary = _send(S, A, M)
		SimFx.cue(S, M, "horde_fall", "launched", SimHorde.KINDS[M.hd.kind])
		if A != null and A.hd != null and A.hd.kind == 0:
			DirSwing.atFell(S, A, M, sent)   # the tips (horde.json tip, off on main): a heavy that fells a body may tip the course at the impact
	if DirSwarm.on():
		DirSwarm.beat(S, A, k, M)   # (swarm, payback)
	if w >= 2 and A != null and not noCarryForTests and S.fallOn:
		var j: int = SimHorde.carry(S, k, S.fighters.find(A))
		if j >= 0:
			tipCarried(S, k, j)
			S.fighters[k].hd.t = S.tick + int(_c().respawn.ticks)   # GB-019: the sent body flies on in its seat's flight slot (horde.json flight); its place refills now
		else:
			_retry.append([k, S.fighters.find(A), M])   # both slots busy: tried once more after this tick's landings (GB-023)
	if R.up <= 0:
		_cleared(S)


## A heavy's fall (Game Design's page section 1: "through buildings, by the launch that exists"): the launch planner, as any launch in a fight.
## It offers what a fight's launch is offered, a building in the blow's cone among it (BUILDING SMASH: through it and on, by World's
## flight; the world's rule for who is inside), and never the knock-back: a fall is a send. The stick plays no part (no tilt). The force
## is the knock-out fallback's, as the draft's plain launch had it. Its draws are keyed on the run's falls, never the match's stream (G5).
static func _send(S: SimState, A, M, share: float = 1.0, lvl: int = -1) -> Dictionary:
	var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback") * share   # (share: a heavy break's, section 5; a fall's is whole)
	sendForceForTests = force
	var seat: bool = roofOn() and A != null and A.hd != null and A.hd.kind == 0
	var ready: bool = seat and _roofReady(S, A)
	var roof: bool = ready or (seat and roofWhyForTests)   # a seat's felling send may go down into a roof, one every roof.rationTicks (roofWhyForTests: a closed ration's fall reads its reason, offering nothing)
	var mul: float = float(_rc().forceMul) if roof else 1.0
	DirLaunch.roofDry = roof and not ready
	DirLaunch.roofWhy = ""
	DirLaunch.roofLast = []
	var r: Dictionary = DirLaunch.chooseLaunch(S, A, M, force, false, "", 0, true, false, false, S.horde.felled, roof, float(_rc().get("bonus", 0.0)) if roof else 0.0, mul)
	DirLaunch.roofDry = false
	if roofWhyForTests and seat:
		roofWhyLog.append([S.horde.t, S.fighters.find(A), S.fighters.find(M), ("ration closed" if DirLaunch.roofWhy == "offered" else DirLaunch.roofWhy) if not ready else DirLaunch.roofWhy, String(r.best.name), DirLaunch.roofLast.duplicate() if String(r.best.name) == "ROOF SMASH" else []])
	var all: PackedStringArray = []
	for k in r.all:
		all.append(k.name + ("#" + str(k.brunt.b) if k.has("brunt") else "") + " " + SimMathx.jstr(SimMathx.jround(k.s)))
	SimFx.launchPlan(S, A, M, "|".join(all), r.best.name)   # the debug feed's line, as a fight's launch gives it
	S.dirS.lastLaunch2 = S.dirS.lastLaunch
	S.dirS.lastLaunch = r.best.name   # the planner's repeat penalty reads the last two, as in a fight
	var sendF: float = force
	if roof and String(r.best.name) == "ROOF SMASH":
		_ts(A, T_ROOF, S.tick + 1)   # the ration: this seat's next roof send waits roof.rationTicks
		sendF = force * mul   # a roof send flies at the force it was aimed with (roof.forceMul; every other fall keeps the knock-out force)
	if String(r.best.name) == "UPPERCUT" and DirFinish.on(S) and A != null:
		sendF = DirFinish.forceFor(S, A, M, r.best, DirFinish.upSpeed(A, lvl))   # section 2a: a break's uppercut goes at the up finish's own speed, by its charge (a full hold at tier 4 went 119 bh up)
	DirLaunch.doLaunch(S, A, M, r.best, sendF, false, S.horde.felled)
	return r.best


## A place goes away: its wind-up spoiled, parked straight up, out; it refills after respawn.ticks while the wave has bodies to send.
static func _away(S: SimState, k: int, how: String) -> void:
	var f = S.fighters[k]
	_spoil(S, f)
	SimFx.cue(S, f, "horde_fall", how, SimHorde.KINDS[f.hd.kind])
	f.out = true
	f.hd.phase = 0
	f.hd.t = 0 if SimHorde.isFlight(k) else S.tick + int(_c().respawn.ticks)   # a flight slot that has landed is free again: no refill (GB-019)
	SimHorde.park(f)
	SimHorde.unaim(S, f)   # parked 30,000 up: a rush still homing on it would fly its mover there (Camera's find, 2026-12-06)


## One that left the fight (DirSwarmFour) is out of every picture: off the wave, not beaten, and nobody comes for it.
static func leaves(S: SimState, k: int) -> void:
	var f = S.fighters[k]
	S.horde.up -= 1
	SimFx.cue(S, f, "horde_gone", SimHorde.KINDS[f.hd.kind], "")
	f.out = true
	f.hd.phase = 0
	f.hd.t = 0
	SimHorde.park(f)
	SimHorde.unaim(S, f)


## A winding body's blow is over (it came due, or was spoiled): its lane is free again after the gap.
static func _spoil(S: SimState, f) -> void:
	DirOpenHand.freed(S, f)   # (one in somebody's hands is out of them: what struck it decides)
	DirOffFeet.up(S, f)   # (one lying, or on its way down: whatever struck it decides what it does next)
	if f.hd.ln >= 0:
		S.horde.lane[S.horde.mark[S.fighters.find(f)] * SimHorde.places + f.hd.ln] = S.tick + gapTicks(S)
		f.hd.ln = -1
	if f.hd.kind != 0 and DirSwarm.on():
		if f.hd.phase == 3:
			DirSwarm.over(S, f, 0)   # (swarm: no lanes, its own rest)
		else:
			DirSwarm.off(S, f)
	f.hd.at = 0
	if f.hd.phase == 3:
		f.hd.phase = 2   # (back to the crowd; a blow that spoiled it sets the reel after)


## The wave's last body is down: the last wave ends the run; any other starts the breather.
static func _cleared(S: SimState) -> void:
	var R = S.horde
	if R.wave >= runCount(S):
		_end(S, 1)
		return
	R.rest = int(_c().rest.ticks)
	var back: float = float(_c().rest.backBody)
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if P.out:
			continue
		if P.hd.phase == 7 and bool(_c().down.backAtWaveEnd):
			P.hd.phase = 2   # a downed partner gets up with down.backBody of the body
			P.hp = minf(P.maxhp, float(_c().down.backBody))
			P.hd.worn = _stage(P)
			SimFx.cue(S, P, "horde_up", "", "")
		elif back > 0.0:
			P.hp = minf(P.maxhp, P.hp + back)
	SimFx.cue(S, null, "horde_rest", str(R.wave), "")


## The run ends: 1 every wave cleared, 2 every player down, 3 the backstop.
## How worn a seat's body is: 0 more than half left, 1 half or less, 2 a quarter or less, 3 on its last legs (the body spent, or the core broken).
static func _stage(P) -> int:
	if P.hp <= 0.0 or P.brink:
		return 3
	var w: Dictionary = _c().get("worn", {})   # (rulings-2026-12-18.md section 8.1: the thresholds in data, unchanged)
	if P.hp <= float(w.get("quarter", 0.25)) * P.maxhp:
		return 2
	return 1 if P.hp <= float(w.get("half", 0.5)) * P.maxhp else 0


## UI's plate (Game Design, rulings-2026-12-18.md section 8.1): a Pile-On seat's stage now, 0 over half, 1 half or less, 2 a quarter or less (WEARING DOWN),
## 3 on its last legs, the body spent or the core broken (NEARLY BEATEN). The plate shows the stage it's in, so a rest's refill or a partner
## getting up takes the word down with it. A read: it writes nothing and sizes nothing.
static func stage(P) -> int:
	return _stage(P)


## ... and the grace's ticks left on the last legs (rulings-2026-12-18.md section 8.2): 0 with the grace off, off the last legs, or spent. A read.
static func graceLeft(S: SimState, P) -> int:
	if not graceOn():
		return 0
	var at: int = _tg(P, T_GRACE)
	return 0 if at == 0 else maxi(0, graceTicks() - (S.tick - (at - 1)))


static var _graceForce: int = -1   # tools and the trial: -1 the data's switch, 0 off, 1 on


## The down's grace (Game Design, rulings-2026-12-18.md section 8.2): for down.lastGraceTicks from the tick a seat reaches its last legs, no blow can put it
## down; one that lands then is an ordinary hit. After that the next unguarded blow puts it down, as before. Each seat has its own.
static func graceOn() -> bool:
	return bool(_c().down.get("lastGrace", false)) if _graceForce < 0 else _graceForce == 1


# ---- Game Design's rulings-2026-12-20.md sections 1 and 3 (Orb's LAN Pile-On): tougher by wave, and every blow has a line ---------------------

static var _knockForce: int = -1   # tools: -1 the data's switch (horde.json knock.enabled), 0 off, 1 on
static var _toughForce: int = -1   # tools: -1 the data's switch (horde.json toughByWave.enabled), 0 off, 1 on


## Section 3: a blow that doesn't fell knocks its body along the blow's line (horde.json knock; off on main).
static func knockOn() -> bool:
	return bool(_c().get("knock", {}).get("enabled", false)) if _knockForce < 0 else _knockForce == 1


static func setKnockForce(v: int) -> void:
	_knockForce = v


## juggle.pressKeeps (both off on main): an enemy broken open who was open to you as you pressed stays open to that blow until it lands or ends: to that blow alone, and nothing holds the body, which flies or lies
## as it would. lying: on the ground, where it's open for ground.windowTicks (30) and a tapped B lands on its 31st. flying: in the air (windowTicks, 45). A last hit's press keeps its body by itself (T_JC).
static func keepsOpen(onGround: bool) -> bool:
	if _keepForce >= 0:
		return _keepForce & (1 if onGround else 2) != 0
	return bool(_jc().get("pressKeeps", {}).get("lying" if onGround else "flying", false)) or (not onGround and afterBeam())


static var _keepForce: int = -1   # tools: -1 the data's two switches, else 1 lying + 2 flying


static func setKeepForce(v: int) -> void:
	_keepForce = v


## Seat A's blow is on its way to M, pressed while M was open to it, and nobody else has finished M since.
static func _opens(S: SimState, A, M) -> bool:
	return A.hd != null and A.hd.at != 0 and _tg(A, T_OP) & 1 != 0 and not A.out and not M.out and broken(M) and _tg(M, T_JSB) == 0 and _blowBody(S, A) == M


static func _keptOpen(S: SimState, M) -> bool:
	for q in range(SimHorde.seats):
		if _opens(S, S.fighters[q], M):
			return true
	return false


## Section 1: toughness doubles and grows a tenth a wave, and bruisers guard from the third wave (horde.json toughByWave; off on main).
static func toughOn() -> bool:
	return bool(_c().get("toughByWave", {}).get("enabled", false)) if _toughForce < 0 else _toughForce == 1


static func setToughForce(v: int) -> void:
	_toughForce = v


static var _chargeForce: int = -1   # tools: -1 the data's switch (horde.json charge.enabled), 0 off, 1 on
static var sendForceForTests: float = 0.0   # tools: the last felling or breaking send's force (read only by horde_check T44)
static var _beamsForce: int = -1   # tools: -1 the data's switch (horde.json beams.enabled), 0 off, 1 on


## Section 5: the right stick's beam in Pile-On, as in a fight (RB and the stick: snap or hold, aimed where the stick points), which is the
## beam in space (DirBeamSpace, beam-physics.md A): with its trial off there's no such beam, and the refusal stays (horde.json beams; off on main).
static func beamsOn() -> bool:
	return DirBeamSpace.on() and (bool(_c().get("beams", {}).get("enabled", false)) if _beamsForce < 0 else _beamsForce == 1)


static func setBeamsForce(v: int) -> void:
	_beamsForce = v


static var _pushForce: int = -1   # tools: -1 the data's switch (beams.push.enabled), 0 off, 1 on


static func setPushForce(v: int) -> void:
	_pushForce = v


## beams.push (Orb, 1 January 2027: beams "undertuned against pile-on enemies", "more forceful beams, more power"; off on main): what a beam's touch is worth, and how hard it
## throws, by its stage and by the form of the fighter who fired it.
static func beamPushOn() -> bool:
	return bool(_c().beams.get("push", {}).get("enabled", false)) if _pushForce < 0 else _pushForce == 1


## A touch's worth: beams.worthPerStage a stage; with the push on, its stage's own worth x the form's.
static func beamWorth(A, st: int) -> float:
	if not beamPushOn():
		return float(_c().beams.worthPerStage) * float(st)
	var p: Dictionary = _c().beams.push
	return float(p.worth[clampi(st, 1, (p.worth as Array).size()) - 1]) * float(p.formMul[clampi(int(A.tier), 1, 4) - 1])


## The force a touch sends a body it breaks with: what a charged B aimed by the stick sends one with (DirFinish: all of the player's launch speed, at most push.most), x the stage's share. The
## shares are B's own by its flash (finish.share, 0.7, 0.85 and 1), and go on above it at the flashes B doesn't have. Never less than the same B let go with the stick at rest, which the planner
## sends with no such limit (_send by _launchShare: at forms 3 and 4 that's the harder one).
static func beamSpeed(A, st: int) -> float:
	var p: Dictionary = _c().beams.push
	var share: float = float(p.share[clampi(st, 1, (p.share as Array).size()) - 1])
	var plain: float = SimPower.speed(A, SimPower.share("koFallback")) * _launchShare(clampi(st, 1, 3)) * maxf(1.0, share)
	return maxf(share * minf(SimPower.fullSpeed(A), float(p.most)), plain)


## The way it goes: along the beam's line. A body standing on its floor is lifted off it, push.liftDeg at least over the ground as it rises in the next body height, so a level beam or one
## from above carries it instead of pressing it into the ground or a hill (a roof and the water are level, as for DirFinish's low send). [x, y], a unit long.
static func _beamWay(S: SimState, f, ux: float, uy: float) -> PackedFloat64Array:
	if f.y <= SimFighter.floorFor(S, f, f.x, f.z) + float(_c().knock.standBh) * DirBands.BH:
		var up: float = float(_c().beams.push.liftDeg) * SimMathx.PI / 180.0
		var hx: float = SimMathx.jsign(ux) if ux != 0.0 else 1.0
		var rise: float = 0.0
		if DirFinish.overGround(S, f):
			rise = clampf((WorldTerrain.groundY(S, SimWrap.wrap(f.x + hx * DirBands.BH), f.z) - WorldTerrain.groundY(S, f.x, f.z)) / DirBands.BH, 0.0, 3.0)
		var n: float = SimDetMath.hypot(1.0, rise)
		var wy: float = (SimDetMath.cos(up) * rise + SimDetMath.sin(up)) / n
		if uy < wy:
			return PackedFloat64Array([hx * (SimDetMath.cos(up) - SimDetMath.sin(up) * rise) / n, wy])
	return PackedFloat64Array([ux, uy])


## A body the beam breaks is launched as a B's is (DirLaunch.doLaunch: the same flight, the same walls, the same landing), along `way`. A launch stretches its level part (WorldSlide.launchTravel),
## so the plan is the line that comes out as `way`: with t the line's steepness, the plan's p solves p (1 + p) = t (p + trav). Its climb is at most what an aimed B's is (finish.fullMaxUp by upShare).
static func _beamLaunch(S: SimState, A, M, way: PackedFloat64Array, v: float, st: int) -> void:
	var p: Dictionary = _c().beams.push
	var t: float = absf(way[1]) / maxf(absf(way[0]), 1e-9)
	var q: float = ((t - 1.0) + sqrt((1.0 - t) * (1.0 - t) + 4.0 * SimPower.trav * t)) * 0.5
	var n: float = sqrt(1.0 + q * q)
	var ux: float = SimMathx.jsign(way[0]) / n
	var uy: float = SimMathx.jsign(way[1]) * q / n
	var climb: float = float(p.upShare[clampi(st, 1, (p.upShare as Array).size()) - 1]) * minf(SimPower.fullSpeed(A), float(p.upMost))
	var plan: Dictionary = {"name": "BEAM", "ux": ux, "uy": uy}
	DirLaunch.doLaunch(S, A, M, plan, DirFinish.forceFor(S, A, M, plan, climb / uy if uy * v > climb else v), false, (S.tick * 32 + S.fighters.find(M)) & 0x3fffffff)   # (each its own spin: several break on one tick)


static var _endForce: int = -1   # tools: -1 the data's switch (beams.endTouch), 0 off, 1 on


static func setEndForce(v: int) -> void:
	_endForce = v


## beams.endTouch (off on main): the way from the stream's front to where the ground ends it, [x0, y0, x1, y1] from the origin; empty when the front flies on. A segment the ground stops is gone within
## its tick (SimBeamSeg.step), and a touch is asked of those still flying: an enemy standing just before that place is passed by every one of them in the very tick it goes, and never touched. The
## front's next step is the way the last one flew. Empty while the first segment still flies.
static func _beamEnd(S: SimState, b) -> PackedFloat64Array:
	var none := PackedFloat64Array()
	if not b.segOn or not (bool(_c().beams.get("endTouch", false)) if _endForce < 0 else _endForce == 1) or SimBeamSeg.count(b) == 0 or b.seg[4] <= 0.0:
		return none
	var x0: float = b.seg[0]
	var y0: float = b.seg[1]
	var x1: float = x0 + b.seg[2]
	var y1: float = y0 + b.seg[3]
	if b.oy + y1 >= WorldTerrain.groundY(S, SimWrap.wrap(b.ox + x1)):
		return none
	var c: float = minf(SimBeamSeg._cut(S, b, x0, y0, x1, y1), maxf(0.0, (b.reachS - (float(b.segT) - b.seg[4]) * b.sv) / b.sv))   # (never past its reach)
	return PackedFloat64Array([x0, y0, x0 + (x1 - x0) * c, y0 + (y1 - y0) * c])


## The beam's column in Pile-On (DirBeamSpace.touch, with beamsOn): its front's pass touches each pack body on its line once, never a player
## (the friend rule: it never touches a partner): once each, when the front has passed it and it's inside the column. A speedster may step out by the computer's own draw (beam.space.stepOut, dashOut); fodder and
## bruisers don't. A touch is a pack blow of beams.worthPerStage x the beam's stage (2 to 12): it wears its toughness through any guard, or
## breaks it (the juggle on: sent along the beam's line, broken; off: the heavy fall). Bodies broken or away are passed. It carves and breaks
## the world as in a fight (DirBeam), and its price is the stage's ki, paid at its fire.
static func beamTouch(S: SimState, b, s0: float, s1: float) -> void:
	if b.clashing:
		return
	var A = b.A
	var lit: float = s1 if b.stopAt < 0.0 else minf(s1, b.stopAt)
	var r: float = b.hw + float(DirBeamSpace.cfg().bodyR)
	var end: PackedFloat64Array = _beamEnd(S, b)   # beams.endTouch
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd == null or f.hd.kind == 0:
			continue
		var bt: int = 1 << k
		if (b.touched & bt) != 0:
			continue
		var dx: float = SimWrap.sdx(b.ox, f.x)
		var dy: float = (f.y + DirBeamSpace.CHEST) - b.oy
		var s: float = dx * b.ux + dy * b.uy
		var inside: bool = s > 0.0 and s <= lit and absf(dx * b.uy - dy * b.ux) <= r
		var reached: bool = s > s0 and s <= s1
		if b.segOn:
			inside = SimBeamSeg.dist(b, dx, dy) <= r   # the stream's chain (Simulation's SimBeamSeg.dist counts a lone segment's flown stretch, so a crowd near the shooter is inside)
			reached = SimBeamSeg.reached(b, dx, dy)
			if end.size() == 4 and not (reached and inside):
				var him: float = dx * b.seg[2] + dy * b.seg[3]   # how far along the front's line (its own length a unit of it)
				if him > 0.0 and him <= end[2] * b.seg[2] + end[3] * b.seg[3] + float(DirBeamSpace.cfg().bodyR) * SimDetMath.hypot(b.seg[2], b.seg[3]) and SimBeamSeg._toPiece(dx, dy, end[0], end[1], end[2], end[3]) <= r:
					reached = true   # it stands where the ground ends the beam: in its column, and no farther past that place than a body is wide
					inside = true
		if not reached or not inside or f.hd.phase < 1 or f.hd.phase > 5:
			continue   # (a body the front passed before the stream's column filled in near it is touched once it's inside)
		b.touched |= bt   # one touch a body a beam
		if f.hd.kind == 3 and SimRng.keyed(int(S.game.seed), "beam.space.stepOut", S.tick * 32 + k) < float(DirAI.lv().get("dashOut", 0.0)):
			SimFx.beamOutcome(S, A, f, "DODGE")   # a speedster steps out of it
			continue
		var worth: float = beamWorth(A, int(b.stage))
		var way := PackedFloat64Array()   # beams.push: the way it goes
		if beamPushOn():
			way = _beamWay(S, f, b.ux, b.uy)
		SimDamage.hit(S, null, A, f, float(DirBrawl.cfg().light.damage) * (float(_c().beams.worthPerStage) * float(b.stage)), {"kind": "beam", "weight": "heavy", "region": "core", "big": true})
		b.hitAny = true
		SimFx.cue(S, f, "beam_touch", "hit", str(b.stage))
		DirOpenHand.touched(A)
		_spoil(S, f)
		f.hd.worth -= worth
		if f.hd.worth <= 0.0:
			if S.jugOn and way.size() == 2:
				_break(S, A, f, 2, 0, -1, way, "signature" if int(b.stage) >= DirBeamMove.stageCount(A) else "beam", int(b.stage), beamSpeed(A, int(b.stage)))
			elif S.jugOn:
				_break(S, A, f, 2, 0, -1, PackedFloat64Array([b.ux, b.uy]), "signature" if int(b.stage) >= DirBeamMove.stageCount(A) else "beam", int(b.stage))   # broken, and sent along the beam's line
			else:
				_fell(S, A, f, 3)
		else:
			f.hd.phase = 5   # it reels, as from a heavy
			f.hd.t = S.tick + int(_c().hold.heavy) + int(_c().play.reelTicks)
			if way.size() == 2:
				_beamDrive(S, f, way, int(b.stage))


## beams.push: a body the beam touched and didn't break is driven push.driveBh (by the stage; a bruiser bruiserMul of it) along its way in push.driveTicks, then reels where that took it.
static func _beamDrive(S: SimState, M, way: PackedFloat64Array, st: int) -> void:
	var p: Dictionary = _c().beams.push
	var n: int = int(p.driveTicks)
	_slideTo(S, M, way[0], way[1], float(p.driveBh[clampi(st, 1, (p.driveBh as Array).size()) - 1]) * DirBands.BH * (float(p.bruiserMul) if M.hd.kind == 2 else 1.0), float(n))
	if _tg(M, T_GROUND) != 0:
		_ts(M, T_GROUND, 0)   # (a knock along the ground it was still on)
	M.hd.t = S.tick + n + int(_c().play.reelTicks)
	SimFx.cue(S, M, "horde_knock", "heavy", SimHorde.KINDS[M.hd.kind])


## Section 5: a held B and a held right-stick strike climb the fight's one ladder in Pile-On (DirBeamMove's strike stages: its count, its
## flash, its prices), and the level sets the blow's worth and its send (horde.json charge; off on main). Off, a press throws at once, as today.
static func chargeOn() -> bool:
	return bool(_c().get("charge", {}).get("enabled", false)) if _chargeForce < 0 else _chargeForce == 1


static func setChargeForce(v: int) -> void:
	_chargeForce = v


## A press that holds (B, or the stick's strike, from a free seat with no blow in hand): its count is taken now, and nothing is thrown yet.
## Cue horde_charge "start", source "B" or "stick".
static func _chargeStart(S: SimState, A, big: bool) -> void:
	_ts(A, T_CH, DirBrawl._now(S) + 1)
	_ts(A, T_CK, 2 if big else 1)
	if _tg(A, T_CS) != 0:
		_ts(A, T_CS, 0)   # a new charge: none of its light hits shrugged off yet
	_ts(A, T_CD, _kdirNow(A) if not big and A.input != null else (int(A.input.rsDir) if A.input != null else 0) + 1)
	if big:
		DirBeamMove.strikeBegan(S, A)   # (the stick's own request took its count: DirStick._go)
		DirQuickTap.pressed(S, A)   # quickTap: a tap's strike is picked now, so its raise starts here
	SimFx.cue(S, A, "horde_charge", "start", "B" if big else "stick")


## Each tick of a hold: held, it climbs the ladder (DirBeamMove.strikeHolding: the stage cues, stick_stage, are the flash, as in a fight); let go,
## it's thrown (_chargeRelease). A seat that can't act any more (down, stunned, taken) loses it, at no cost.
static func _chargeTick(S: SimState, A, dt: float) -> void:
	var i = A.input
	if A.out or A.hd.phase == 7 or A.state != "free" or A.stunTicks > 0:
		_chargeSpoil(S, A)
		return
	var stick: bool = _tg(A, T_CK) == 1
	var held: bool = i != null and ((i.rsHeld and not i.rsRelease) if stick else i.sigHeld)
	if DirFinish.chargeWaits(A, held, stick):
		return   # section 2a: let go in a finish's hold, it's thrown as the hold ends
	if held:
		if DirBeamMove.strikeOn():
			DirBeamMove.strikeHolding(S, A, DirBrawl._now(S) - (_tg(A, T_CH) - 1), dt)
		return
	_chargeRelease(S, A)


## Section 12 (4) of rulings-2026-12-22.md: the hold is the wind-up. With charge.landsOnRelease on, the ticks from the release to a charged blow of level 1 or more, as
## in a fight (interrupts.json brawl.heavy.charge.landTicks), a lunge's flight on top; -1 for any other blow, which keeps its weight's own wind-up.
static func _chargeLands(A) -> int:
	if not chargeOn() or not bool(_c().charge.get("landsOnRelease", false)) or _tg(A, T_CL) < 2:
		return -1
	return int(DirBrawl.cfg().heavy.charge.landTicks)


## Section 12 (4) of rulings-2026-12-22.md, its second part (charge.shrugsLight, off on main): from a charge's first flash until its blow lands, the first hit from a fodder or a
## speedster doesn't spoil it. The hit hurts in full and the charge goes on. True when pack body f's blow on seat P is such a hit, and it is counted (T_CS). A hit before the first
## flash, one more hit than shrug.hits, and any body not in shrug.from (a bruiser) spoil it as ever.
static func _chargeShrugs(P, f) -> bool:
	if not chargeOn() or not bool(_c().charge.get("shrugsLight", false)):
		return false
	var c: Dictionary = _c().charge.shrug
	if not (SimHorde.KINDS[f.hd.kind] in c.from) or _tg(P, T_CS) >= int(c.hits):
		return false
	var flashed: bool = DirBeamMove.strikeOn() and DirBeamMove.strikeLevel(P) >= 1 if _tg(P, T_CH) != 0 else (P.hd.at != 0 and _tg(P, T_CL) >= 2)
	if flashed:
		_ts(P, T_CS, _tg(P, T_CS) + 1)
	return flashed


# ---- What a pack blow spoils (docs/design/swarm.md section 3, Game Design, 1 January 2027; horde.json spoils, off on main; Orb: fighters "don't immediately lose their charge from
# one small hit"). Small is a blow from a kind in spoils.small, big is any other's. A small blow ends nothing the player is doing: a tap, a held X, the hold that aims the last hit and a blow
# let go all go on, and a charge (a held B, a held strike, a beam's hold, from the first tick) is only set back. A big one ends them all, but for a charge, or a blow or beam let go, that
# has shown flash spoils.bigFrom: that charge drops a flash and goes on, and that blow comes. Every blow hurts in full. Two are as ever: a grab, and the blow that puts the player down.

static var _spoilsForce: int = -1   # tools: -1 the data's switch (spoils.enabled), 0 off, 1 on


static func setSpoilsForce(v: int) -> void:
	_spoilsForce = v


static func spoilsOn() -> bool:
	return bool(_c().get("spoils", {}).get("enabled", false)) if _spoilsForce < 0 else _spoilsForce == 1


## What seat P is holding to charge: a beam, and a B or a strike (one may be held while the other is), each [the live ticks held, the ladder's ticks, 1 a beam or 0]. One let go isn't held.
static func _holdsOf(S: SimState, P) -> Array:
	var out: Array = []
	if beamsOn() and DirStick.beamHeld(P) and not DirBeamMove.pending(P):
		out.append([DirStick.heldFor(S, P), DirBeamMove.cfg().stageTicks, 1])
	if chargeOn() and _tg(P, T_CH) != 0 and not _heldGo(P):
		out.append([DirBrawl._now(S) - (_tg(P, T_CH) - 1), DirBeamMove.strikeCfg().stageTicks, 0])
	return out


## True when seat P's charge was let go inside its last hit's hold, and waits for the hold's end (DirFinish.chargeWaits).
static func _heldGo(P) -> bool:
	return _tg(P, T_CH) != 0 and _tg(P, DirFinish.F_HK) & 2 != 0


## The flashes a hold's own clock has passed.
static func _passed(h: Array) -> int:
	var n: int = 0
	while n < (h[1] as Array).size() and int(h[0]) >= int(h[1][n]):
		n += 1
	return n


## ... that hold's clock set back to `to` live ticks.
static func _holdTo(S: SimState, P, h: Array, to: int) -> void:
	if int(h[2]) == 1:
		DirStick.beamTo(S, P, to)
	else:
		_ts(P, T_CH, DirBrawl._now(S) + 1 - to)


## The flash at which seat P let go the blow on its way (0: a tap, or none).
static func _letGo(P) -> int:
	return maxi(0, _tg(P, T_CL) - 1) if chargeOn() and P.hd.at != 0 else 0


## ... and the beam in its tell (0 none).
static func _beamGoes(P) -> int:
	return DirBeamMove._g(P, DirBeamMove.M_PEND) if beamsOn() and DirStick.beamHeld(P) else 0


## A small blow on seat P: what it's charging goes back spoils.backTicks, at most once in spoils.everyTicks, and never to before the last flash it has passed. True when it was charging, or a
## charged blow or a beam of its was on its way (the cue).
static func _smallBlow(S: SimState, P) -> bool:
	var hs: Array = _holdsOf(S, P)
	if hs.is_empty():
		return _letGo(P) > 0 or _beamGoes(P) > 0 or _heldGo(P)
	var now: int = DirBrawl._now(S)
	if _tg(P, T_CS) == 0 or now - (_tg(P, T_CS) - 1) >= int(_c().spoils.everyTicks):
		for h in hs:
			var n: int = _passed(h)
			_holdTo(S, P, h, maxi(int(h[1][n - 1]) if n > 0 else 0, int(h[0]) - int(_c().spoils.backTicks)))
		_ts(P, T_CS, now + 1)
	return true


## A big blow on seat P. What outlasts it, each by its own flash: [the beam, the charge, the blow on its way]. A hold that has shown flash spoils.bigFrom drops to the flash before and goes on;
## what was let go at that flash or a later one still comes.
static func _bigBlow(S: SimState, P) -> Array:
	var from: int = int(_c().spoils.bigFrom)
	var out: Array = [_beamGoes(P) >= from, _heldGo(P) and DirBeamMove.strikeLevel(P) >= from, _letGo(P) >= from]
	var hs: Array = _holdsOf(S, P)
	for h in hs:
		var st: int = mini(_passed(h), DirBeamMove.stage(P)) if hs.size() == 1 else _passed(h)   # (the flash shown: fewer than the clock's when they can't pay, or at their form's last; two holds share the one slot)
		if st >= from:
			_holdTo(S, P, h, int(h[1][st - 2]) if st > 1 else 0)
			DirBeamMove.stepDown(S, P, st - 1)
			out[0 if int(h[2]) == 1 else 1] = true
	return out


## The guard against the player's own blows (docs/design/swarm.md section 8; the same switch). A guard held or toggled on is down while a blow of theirs is on its way, while they charge, fire or
## hold an enemy, and for spoils.guardBackTicks after: then it's up again by itself, as an ordinary guard (never a fresh one, which would block its first blow perfectly). A fresh press of guard
## drops the blow or the charge and is up at once (the blow itself is dropped by tick, as a lunge always was); a beam that pours already goes on, and the guard waits for its end. Nothing else
## about a guard changes: one that is up takes every blow. Once a live tick for a seat, before its charge and its blow are read, and before the pack's blows come.
static func _guardStep(S: SimState, A) -> void:
	var i = A.input
	if i == null:
		return
	if i.guard and i.guardPress:
		if chargeOn():
			_chargeSpoil(S, A)
		if DirStick.beamHeld(A):
			DirStick._cancel(S, A)
		if DirInterrupt.gi(A, DirInterrupt.BLAST_LEFT) > 0:
			DirInterrupt.si(A, DirInterrupt.BLAST_LEFT, 0)
			SimFx.cue(S, A, "blast_cancel", "", "")
		if not SimBeamSeg.steers(S, A):
			if _tg(A, T_GB) != 0:
				_ts(A, T_GB, 0)
			return
	if _handsFull(S, A):
		_ts(A, T_GB, S.tick + int(_c().spoils.guardBackTicks) + 1)   # (counted with the button up too: RB takes the guard away while it's held, and gives it back with no press)
	if _tg(A, T_GB) == 0:
		if A.ai == null and i.guard and not i.guardPress and A.act.guardSince == S.tick:
			DirOpenHand._guardBack(S, A)   # (RB kept down past all of that gives a held guard back here: no press, so an ordinary one. The computer never says a press)
		return
	if S.tick < _tg(A, T_GB):
		if i.guard:
			DirOpenHand._guardOff(A)
		return
	_ts(A, T_GB, 0)
	if not (DirOpenHand.reaching(A) or DirOpenHand.holding(A) or DirOpenHand.opened(A)):   # (a grab gives it back itself)
		DirOpenHand._guardBack(S, A)


## One dodge beats one attack (docs/design/swarm.md section 8; the same switch). A clean dodge that beats a pack blow beats every pack blow that lands on them in the spoils.dodgeCoverTicks after
## that blow (T_DG; a blow beaten by the cover doesn't make it longer), and the next tap is clean at once (hd.dgOk 2: _strike). The cover, and not the tap's own 12 ticks, ends the moment they
## strike, charge, fire or grab. Once a live tick for a seat; _strike asks again, for what began on its own tick.
static func _coverStep(S: SimState, A) -> void:
	if _tg(A, T_DG) != 0 and (S.tick >= _tg(A, T_DG) or _striking(S, A)):
		_ts(A, T_DG, 0)


static func _striking(S: SimState, A) -> bool:
	return _handsFull(S, A) or DirOpenHand.reaching(A) or DirOpenHand.holding(A) or (holdOn() and _tg(A, T_GO) == 1)   # (1: a held press flies at its target)


## A blow, a charge, a shot or a beam of seat A's is on its way, or its last hit holds an enemy. (A grab sees to the guard itself: DirOpenHand.)
static func _handsFull(S: SimState, A) -> bool:
	return A.hd.at != 0 or (chargeOn() and _tg(A, T_CH) != 0) or (beamsOn() and DirStick.beamHeld(A)) or DirInterrupt.gi(A, DirInterrupt.BLAST_LEFT) > 0 \
			or SimBeamSeg.steers(S, A) or DirFinish.holding(A) or (DirDriver.on() and DirDriver._g(A, DirDriver.D_AT) != 0) \
			or DirChargeAround.coming(A)


## True while f's guard is down for a blow, a charge, a shot or a beam of their own, or just after it, whether the button asks for the guard now or not. For Controls: a press on a guard that's
## toggled on means "guard now" then, and not "guard off". False in every match but a Pile-On with spoils on, and for the pack. Reads only.
static func guardDown(S: SimState, f) -> bool:
	return S.hordeOn and f.hd != null and f.hd.kind == 0 and spoilsOn() and f.hd.phase != 7 and _tg(f, T_GB) != 0


static var _releasing: bool = false   # _chargeRelease, for one call: the blow being thrown is the charge's, and keeps its level
static var _heldFor: int = 0   # ... and the ticks since its press (a finishing B's clock starts there: DirFinish.quicken)


## The release: the level reached (DirBeamMove.strikeLevel, cut to what the seat can pay), the fight's price for it paid now (stick.json levels,
## over the quick's), and the blow thrown: B is a heavy at any level; the stick's quick strike a medium, a level from 1 a heavy (section 5's
## table). The level rides with the blow to its contact (T_CL): its worth (charge.worth) and its launch's share. Cue horde_charge "release",
## text the level.
static func _chargeRelease(S: SimState, A) -> void:
	var stick: bool = _tg(A, T_CK) == 1
	var dir: int = _tg(A, T_CD) - 1
	var l: int = DirBeamMove.strikeLevel(A) if DirBeamMove.strikeOn() else 0
	var lv: Array = DirStick.cfg().levels
	while l > 0 and A.ki < float(lv[l].ki) - float(lv[0].ki):
		l -= 1
	if l > 0:
		A.ki = maxf(0.0, A.ki - (float(lv[l].ki) - float(lv[0].ki)))
	DirBeamMove.lost(A)
	_heldFor = DirBrawl._now(S) - (_tg(A, T_CH) - 1)
	_ts(A, T_CH, 0)
	_ts(A, T_CL, l + 1)
	SimFx.cue(S, A, "horde_charge", "release", str(l))
	var was: bool = DirStick.asking
	DirStick.asking = stick
	if not stick:
		DirQuickTap.newer(A)   # quickTap: it takes the place of one that's kept
	_releasing = true
	_throw(S, A, 3 if (not stick or l >= 1) else 2, -1, -1, dir if stick else -1)
	_releasing = false
	_heldFor = 0
	DirStick.asking = was
	if A.hd.at == 0 and not (not stick and DirQuickTap.kept(A)):   # (quickTap: one that's kept still comes)
		DirChargeAround.swing(S, A, l)   # (chargeAround: it still hits everybody near)
		_ts(A, T_CL, 0)   # nobody to hit (a swing at the air, or a hold that flies): the level is spent


## quickTap: a quick B that was kept is thrown as if let go now, at the flash it had.
static func _throwLetGo(S: SimState, A, l: int) -> void:
	_ts(A, T_CL, l + 1)
	_heldFor = 1000   # (long past its press)
	_releasing = true
	_throw(S, A, 3)
	_releasing = false
	_heldFor = 0
	if A.hd.at == 0:
		_ts(A, T_CL, 0)


## A pack blow that lands on the seat (its flinch), or the seat going down, spoils a hold: nothing is thrown and no ki is spent. Cue
## horde_charge "spoiled" (and "shrug", source the body's kind, for a hit the charge outlasts: _chargeShrugs).
static func _chargeSpoil(S: SimState, P) -> void:
	if not chargeOn() or _tg(P, T_CH) == 0:
		return
	_ts(P, T_CH, 0)
	DirBeamMove.lost(P)
	SimFx.cue(S, P, "horde_charge", "spoiled", "")


## A blow's worth: a charged blow's by its level (charge.worth: 6, 9, 12), any other by its weight (blow.worth).
static func _blowWorth(w: int, lvl: int) -> float:
	return float(_c().charge.worth[lvl - 1]) if lvl >= 1 and chargeOn() else _worth(w)


## A heavy break's launch at Combat's share (juggle.plannerShare): a heavy's (a B tap's) and level 1's half, level 2's 0.75, level 3's whole.
static func _launchShare(lvl: int) -> float:
	var ps: Dictionary = _jc().get("plannerShare", {})
	return float(ps.get("level%d" % lvl, 1.0)) if lvl >= 1 else float(ps.get("heavy", 1.0))


# ---- Section 2 (rulings-2026-12-20.md): the break, the juggle and the slam, on S.jugOn (horde.json juggle.enabled, or a setup's "juggle";
# Simulation's switch, read by the core and here alike; off on main). The flight, the hang, the landings, the rebounds and the slam's drive are
# the core's (SimJuggle); the rules are here: what breaks a body and how it's sent, the catches, the cap, the slam, the ground window, down.

static func _jc() -> Dictionary:
	return _c().juggle


## A broken body (Animation's read): a pack body whose toughness is spent and that isn't down yet, juggled or launched by its break.
static func broken(f) -> bool:
	return f != null and f.hd != null and f.hd.kind != 0 and not f.out and f.hd.phase == 8


## Public (Tools' flash clips read it; the name stays): whether a blow can reach broken body M now (_jugOk).
static func jugOk(M) -> bool:
	return _jugOk(M)


## A broken body a blow can reach now (kept each tick by _jugTick): in the air within the hit window (or past the cap, falling, when any catch
## slams it), or on the ground with its window open and blows left. Read only.
static func _jugOk(M) -> bool:
	return broken(M) and _tg(M, T_JOK) == 1


## The bodies a seat's press may go at: the places, and with the juggle on the flight slots too, where a broken body flies.
static func _bodyEnd(S: SimState) -> int:
	return S.fighters.size() if S.jugOn else SimHorde.placeEnd()


## Whether seat A's blow of weight w (kd its stick direction plus 1) at body M slams it: B, or the stick's down strike, on a body in the air,
## or any catch once its juggle is capped. False with the juggle off or M not hittable.
static func _slams(S: SimState, M, w: int, kd: int, s: int = -1, at: int = -1, lvl: int = -1) -> bool:
	if not S.jugOn or not _jugOk(M) or (_onGround(M) and not DirFinish.on(S)):
		return false
	if s >= 0 and _tg(M, T_JC) != 0 and _tg(M, T_JC) != s + 1:
		return false   # another seat's press has claimed its slam: this blow is an ordinary one
	if DirFinish.on(S):
		return DirFinish.ends(S, S.fighters[s] if s >= 0 else null, M, w, kd, lvl, at)   # section 2a: what ends a juggle, and a lying body sent along the ground
	return w >= 3 or kd - 1 == SimStrikeRead.DOWN or _capped(S, M, at)


## Whether seat A's press now would slam its body (Animation's read at the press, so its piece isn't a guess): the blow in hand's body.
static func willSlam(S: SimState, A) -> bool:
	if not S.jugOn or A == null or A.hd == null or A.hd.at == 0:
		return false
	var M = _blowBody(S, A)
	return M != null and _tg(M, T_JC) == S.fighters.find(A) + 1   # a press that said "slam" claimed it, and its contact slams it (_claimSlam)


## The piece seat A's blow in hand drew at its press (Animation's: the one to play, and the one the picker's record holds); "" for none (a blow at
## a body that isn't broken plays the brawl's own pieces).
static func pressPiece(S: SimState, A) -> String:
	return pieceBy(A, _tg(A, T_PP)) if S.jugOn else ""


## The piece a T_PP number names, for seat A's fighter; "" for none.
static func pieceBy(A, pp: int) -> String:
	if pp <= 0:
		return ""
	var v: int = pp - 1
	var list = DirRecipe.rec().get("pools", {}).get(DirRecipe.poolKey(A), {}).get(PIECE_POOLS[(v & 7) + 8 * (v >> 10)])
	var q: int = (v >> 3) & 127
	return String(list[q].id) if list is Array and q < (list as Array).size() else ""


## A broken body lying on the ground: the core's GROUND, or a launched break that landed before anyone caught it.
static func _onGround(M) -> bool:
	if M.jug != null:
		return int(M.jug.phase) == SimJuggle.GROUND
	return M.state != "launched" and M.rush == null


## The juggle's cap (section 2): capBlows catches, or capTicks since it began; then it falls, and a catch slams it.
static func _capped(S: SimState, M, at: int = -1) -> bool:
	var c: Dictionary = _jc()
	return _tg(M, T_JH) >= int(c.capBlows) or (S.tick if at < 0 else at) - (_tg(M, T_J0) - 1) >= int(c.capTicks)   # (at: a press's contact tick, forecast)


## A send's speed (Combat, docs/combat/pending/pile-sends): the distance rules; the speed is what flies bh body heights at a rise of `rise`
## degrees under the hang's gravity (so a plain send fills the core's 40-tick hang at real pace).
static func _sendSpeed(bh: float, rise: float) -> float:
	var g: float = SimFighter.DROP_GRAV * float(_jc().hangGrav)
	return sqrt(bh * DirBands.BH * g / maxf(0.05, SimDetMath.sin(2.0 * rise * SimMathx.PI / 180.0)))


## Section 2's ceiling (Camera's read: juggles carried the fight high): juggle.ceilingBh above where the body broke or last touched the ground.
## At or over it, a send keeps its speed and goes level along its line, an up strike's too. No ceilingBh in the data: none. With the aimed finish on
## it comes down as the fight goes up (DirFinish.ceiling).
static func _overCeiling(S: SimState, M) -> bool:
	var cb: float = float(_jc().get("ceilingBh", -1.0))
	return cb >= 0.0 and M.y >= float(_tg(M, T_JY)) + DirFinish.ceiling(S, M, cb) * DirBands.BH


## A send's velocity: speed v at a rise of `rise` degrees, away from A along the line (way hx).
static func _sendV(v: float, rise: float, hx: float) -> PackedFloat64Array:
	var a: float = rise * SimMathx.PI / 180.0
	return PackedFloat64Array([hx * v * SimDetMath.cos(a), v * SimDetMath.sin(a)])


## The break (section 2): the blow that spends M's toughness breaks it open, by its weight. A light on a standing body pops it popBh at popRiseDeg;
## a light or a medium sends it by the send table (the stick up at stickUpRiseDeg, down at stickDownRiseDeg); a heavy is the planner's launch (the
## wall slam and the ladder as a heavy fall's), and its juggle starts at its first catch. The first landing bounces bounceBh. It throws nothing,
## guards nothing and leaves the pack's count; its place refills (a flight slot takes it, as a sent body). It's counted felled only when down.
static func _break(S: SimState, A, M, w: int, kd: int, lvl: int = -1, along: PackedFloat64Array = PackedFloat64Array(), cause: String = "blow", stage: int = 0, speed: float = 0.0) -> void:
	var k: int = S.fighters.find(M)
	if M.out or M.hd.phase == 6 or M.hd.phase == 8:
		return
	var c: Dictionary = _jc()
	_spoil(S, M)
	SimHorde.unaim(S, M)
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if not Q.out and S.fighters.find(_blowBody(S, Q)) == k and Q.hd.at != 0 and Q.hd.t > 0:
			Q.hd.t = 0   # a lunge still winding up at it never flies, as at a fall
	for i in range(T_JP, T_JN):
		_ts(M, i, 0)
	var own: int = S.fighters.find(A) + 1 if afterBeam() and cause in ["beam", "signature"] else 0
	if own != _tg(M, T_BB):
		_ts(M, T_BB, own)
	for q in range(SimHorde.seats):
		if _tg(M, F_L0 + q) != 0:
			_fs(M, F_L0 + q, 0)   # the flurry stops at the break (Game Design, rulings-2026-12-20 section 2): its record clears
	var s: int = S.fighters.find(A)
	_ts(M, T_J0, S.tick + 1)
	_ts(M, T_JA, s + 1)
	_ts(M, T_JY, int(round(M.y)))   # the ceiling's base: where it broke
	_ts(M, T_JL, 0)
	var hx: float = SimMathx.jsign(SimWrap.sdx(A.x, M.x)) if SimWrap.sdx(A.x, M.x) != 0.0 else SimMathx.jsign(A.face)
	var rise: float = 0.0
	var rising: bool = kd - 1 == SimStrikeRead.UP   # a rising blow (s05): an up strike, or the planner's uppercut; a plain send's arc isn't one
	var asked: int = DirFinish.breakWay(S, A, lvl) if w >= 3 and cause == "blow" else 0   # where a charged blow's stick pointed (finish.breakAim); 0, the planner
	if asked == DirFinish.SPIKE:
		M.hd.phase = 6   # straight down: broken where it is, and slammed once it's in its flight slot (below)
		M.rush = null
		SimJuggle.send(S, M, 0.0, 0.0, 0.0, {"by": A})
	elif w >= 3:
		M.hd.phase = 6   # (as a heavy fall: the planner's launch)
		M.rush = null
		var sent: Dictionary = DirFinish.sendBroken(S, A, M, lvl) if asked != 0 else _send(S, A, M, _launchShare(lvl), lvl)   # Combat's plannerShare: a heavy's half, by level up to the whole
		if S.jugOn:
			var piece: bool = setPieces().has(String(sent.get("name", ""))) and not setPieceBlind   # rulings-2026-12-21 section 2: a set piece until it arrives
			_ts(M, T_JSP, (M.flightHits + 1) if piece else 0)
			_ts(M, T_JSR, (int(sent.brunt.b) + 1) if piece and bool(sent.get("roof", false)) and sent.has("brunt") else 0)
		if A.hd != null and A.hd.kind == 0:
			DirSwing.atFell(S, A, M, sent)   # the tips, as a heavy fall's
		rising = rising or String(sent.get("name", "")) == "UPPERCUT" or bool(sent.get("rising", false))
	else:
		var v: PackedFloat64Array
		if along.size() == 2:
			var hv: Dictionary = c.send.heavy   # a beam's break (section 5): along its line, at a heavy send's speed
			var asp: float = speed if speed > 0.0 else _sendSpeed(float(hv.bh), float(hv.riseDeg))   # (speed: another sent body's hit gives its own, DirBodyHits)
			v = PackedFloat64Array([asp * along[0], asp * along[1]])
			rise = 0.0
		elif w == 1 and M.y <= SimFighter.floorFor(S, M, M.x, M.z) + float(_c().knock.standBh) * DirBands.BH:
			rise = float(c.popRiseDeg)   # a light on a standing body: popped up and a little back
			v = _sendV(_sendSpeed(float(c.popBh), rise), rise, hx)
		else:
			var t: Dictionary = c.send[WEIGHT[w]]
			rise = float(t.riseDeg)
			var sp: float = _sendSpeed(float(t.bh), rise)   # (the stick up or down keeps it, and only turns it)
			if kd - 1 == SimStrikeRead.UP:
				rise = float(c.stickUpRiseDeg)
			elif kd - 1 == SimStrikeRead.DOWN:
				rise = float(c.stickDownRiseDeg)
			v = _sendV(sp, rise, hx)
		if speed > 0.0 and (cause == "beam" or cause == "signature"):   # beams.push: launched, as by a B
			M.hd.phase = 6
			M.rush = null
			_beamLaunch(S, A, M, along, speed, stage)
			_ts(M, T_JSP, 0)
			_ts(M, T_JSR, 0)
		else:
			SimJuggle.send(S, M, v[0], v[1], 0.0, {"bounce": float(c.bounceBh) * DirBands.BH, "by": A})
			M.hd.phase = 6
	_ts(M, T_JS, S.tick + 1)
	_ts(M, T_JR, 1 if rising else 0)
	var B = M
	if S.fallOn:
		var j: int = SimHorde.carry(S, k, s)
		if j >= 0:
			tipCarried(S, k, j)
			_carryRefs(S, k, j)
			S.fighters[k].hd.t = S.tick + int(_c().respawn.ticks)   # its place refills now; it flies on in its seat's flight slot
	B.hd.phase = 8
	if DirSwarm.on():
		DirSwarm.beat(S, A, k, B)   # (swarm, payback)
	_ts(B, T_JOK, 0 if _setPieceFlies(S, B) else 1)
	SimFx.cue(S, B, "horde_break", WEIGHT[w], SimHorde.KINDS[B.hd.kind])
	var be = S.out.fx[S.out.fx.size() - 1]
	be.attacker = float(s)   # the player whose blow broke it (UI's hint)
	be.cause = cause   # what broke it (Camera's partner inset): "blow", "beam", "signature" (a beam at its top stage) or "shot". A cue's own fields only: not hashed
	be.stage = maxi(0, lvl) if cause == "blow" else stage   # a blow's charge level (0 a tap, 1 to 3), a beam's stage
	if w >= 3 and cause == "blow" and asked != DirFinish.SPIKE:
		DirPileChase.sent(S, A, B, DirPileChase.BREAK, true)
	if asked == DirFinish.SPIKE:
		DirFinish.clear(A)
		_ts(A, DirFinish.F_ASK, 0)
		_claimSlam(S, A, B, w, lvl)   # the spike: a slam, final, and paid as one


## A seat's blow (or shot) lands on a broken body it can reach: on the ground, a hop into a fresh juggle (the ground window); in the air, the
## slam (_slams: a shot's, judged now; a seat's blow slams only by its press's claim, _claimSlam), or a catch that carries it on by the blow's
## send, its distance x rehitMul for each catch before it (the first whole), never a rising blow (an up strike) after a rising blow. drawn: the
## press drew its piece (pressPiece), so none is drawn now; pressed: a seat's blow, which does what its press said.
static func _jugHit(S: SimState, A, M, w: int, kd: int, drawn: bool = false, pressed: bool = false) -> void:
	var c: Dictionary = _jc()
	var s: int = S.fighters.find(A)
	var hx: float = SimMathx.jsign(SimWrap.sdx(A.x, M.x)) if SimWrap.sdx(A.x, M.x) != 0.0 else SimMathx.jsign(A.face)
	_ts(M, T_JA, s + 1)
	if _onGround(M):
		_ts(M, T_JGB, _tg(M, T_JGB) + 1)
		_ts(M, T_JH, 0)   # a fresh juggle (Combat: freshResetsCap)
		_ts(M, T_J0, S.tick + 1)
		SimJuggle.hop(S, M, float(c.ground.bounceBh) * DirBands.BH, hx)
		_ts(M, T_JG, 0)   # (in the air the window's clock waits: its next landing opens it again while it has blows left)
		_ts(M, T_JS, S.tick + 1)
		_ts(M, T_JR, 1 if kd - 1 == SimStrikeRead.UP else 0)   # a hop is a plain send; an up strike's is a rising blow
		if not drawn:
			jugPiece(S, A, M, "brawl.juggle.ground")
		SimFx.cue(S, M, "horde_bounce", WEIGHT[w], SimHorde.KINDS[M.hd.kind])
		S.out.fx[S.out.fx.size() - 1].attacker = float(s)
		return
	if not pressed and _slams(S, M, w, kd, s):   # (a seat's blow does what its press said: one that said "slam" was kept in _claimSlam, any other catches; a shot is judged now)
		var b: bool = w >= 3
		if DirFinish.on(S):
			DirFinish.shot(S, A, M)
			return
		if not drawn:
			jugPiece(S, A, M, "brawl.slam" if b else "brawl.slam.down")
		if M.jug == null or M.state != "juggled":
			SimJuggle.send(S, M, 0.0, 0.0, 0.0, {"by": A})   # a launched break caught by its slam: juggled first (SimJuggle.slam drives only a juggled body)
		SimJuggle.slam(S, M, A)
		_ts(M, T_JSB, (s + 1) | ((1 if b else 2) << 3))
		_ts(M, T_JOK, 0)
		return
	if pressed and _capped(S, M):
		return   # past its cap it falls (section 2): a blow whose press called a catch hits it, and sends it nowhere; the next press says "slam"
	var n: int = _tg(M, T_JH)
	var t: Dictionary = c.send[WEIGHT[w]]
	var sp: float = _sendSpeed(float(t.bh) * SimDetMath.pow(float(c.rehitMul), float(n)), float(t.riseDeg))   # catch n + 1 flies bh x rehitMul^n: the first x1, then 0.85, ... (Combat)
	var rise: float = float(t.riseDeg)
	var way: String = "along"
	if kd - 1 == SimStrikeRead.UP:
		rise = float(c.stickUpRiseDeg)
		way = "up"
	var v: PackedFloat64Array
	var rose: bool = way == "up"   # a rising blow is an up strike (or a rising piece: Combat's air pools hold none); a plain send's arc isn't one (GD s05)
	if rose and _tg(M, T_JR) == 1:   # no rising blow after a rising blow: along the attacker-to-body line instead (the pinball)
		var lx: float = SimWrap.sdx(A.x, M.x)
		var ly: float = M.y - A.y
		var l: float = maxf(1.0e-6, SimDetMath.hypot(lx, ly))
		v = PackedFloat64Array([sp * lx / l, sp * ly / l])
		rose = false
		way = "along"
	else:
		v = _sendV(sp, rise, hx)
	if _overCeiling(S, M):
		v = _sendV(sp, 0.0, SimMathx.jsign(v[0]) if v[0] != 0.0 else hx)   # over its ceiling: the speed kept, turned level along its line
	SimJuggle.send(S, M, v[0], v[1], 0.0, {"by": A})   # (by: the sender, whose tier a building it meets reads, the meeting on)
	_ts(M, T_JH, n + 1)
	_ts(M, T_JS, S.tick + 1)
	_ts(M, T_JR, 1 if rose else 0)
	if not drawn:
		jugPiece(S, A, M, "brawl.juggle.air")
	SimFx.cue(S, M, "horde_juggle", str(n + 1), WEIGHT[w] + "/" + way)
	S.out.fx[S.out.fx.size() - 1].attacker = float(s)


## A broken body's own tick (DirHorde.tick, after the fighters' step: its landings are this tick's): the slam's landing (horde_slam, then
## down); a landing that wasn't a slam opens its one ground window, and past it (or with no window left) it's down; and whether a blow can
## reach it now (T_JOK).
static func _jugTick(S: SimState, k: int) -> void:
	var f = S.fighters[k]
	var c: Dictionary = _jc()
	if _tg(f, T_JSP) != 0:
		if _setPieceFlies(S, f):
			_ts(f, T_JOK, 0)
			return   # a planned smash in flight: no catch window until it arrives (rulings-2026-12-21 section 2, point 1)
		_ts(f, T_JSP, 0)
		_ts(f, T_JS, S.tick + 1)   # the window opens where it ends: through and out, embedded, bounced, stopped or landed
		_ts(f, T_J0, S.tick + 1)   # ... and the juggle's catches and its clock start there
		_ts(f, T_JH, 0)
	if f.jug != null and int(f.jug.lands) != _tg(f, T_JL):
		_ts(f, T_JL, int(f.jug.lands))
		_ts(f, T_JY, int(round(f.y)))   # it touched the ground (a landing, a bounce, a hop's start): the ceiling's base moves there
	if _tg(f, T_BB) != 0 and _onGround(f):
		_ts(f, T_BB, 0)
	var sb: int = _tg(f, T_JSB)
	if sb != 0 and DirFinish.held(f):
		DirFinish.bodyTick(S, f)   # section 2a: a spike's body held at its blow
		return
	if sb != 0:
		if f.jug != null and int(f.jug.phase) == SimJuggle.SLAMMED:
			SimFx.cue(S, f, "horde_slam", "", "B" if ((sb >> 3) & 3) == 1 else "down")
			S.out.fx[S.out.fx.size() - 1].attacker = float((sb & 7) - 1)
			_jugDown(S, k, true)
		return
	if DirPileChase.waits(S, f):
		_ts(f, T_JOK, 1)
		return   # its sender is on the way to it (chase): it waits for that blow, in the air or where it lies
	var cl: int = _tg(f, T_JC)
	if cl != 0:
		var P = S.fighters[cl - 1]
		if S.tick - (_tg(f, T_JCT) - 1) > CLAIM_TICKS or P.out or P.hd == null or P.hd.at == 0 or _blowBody(S, P) != f:
			_ts(f, T_JC, 0)   # its blow was spoiled (a pack blow's flinch) or went elsewhere: the body goes on by the rules
		else:
			_ts(f, T_JOK, 1)
			return   # a press said "slam": it waits for its slam, in the air or where it lies (no window closes, it isn't down)
	if _onGround(f):
		var end: int = _tg(f, T_JG) - 1
		if end < 0:
			# Its one window (ground.windows a body): ground.blows blows in all. A hop's 0.5 bh hangs at least the core's hangTicks (40) in the air,
			# longer than windowTicks (30), so each landing between its hops opens windowTicks again while blows are left (Encounter's reading,
			# raised with Game Design); with none left, or the window had and spent, the next landing is down.
			var first: bool = _tg(f, T_JW) < int(c.ground.windows)
			if first or (_tg(f, T_JGB) > 0 and _tg(f, T_JGB) < int(c.ground.blows)):
				if first:
					_ts(f, T_JW, _tg(f, T_JW) + 1)
					_ts(f, T_JGB, 0)
				_ts(f, T_JG, S.tick + int(c.ground.windowTicks) + 1)
				SimFx.cue(S, f, "horde_bounce", "land", SimHorde.KINDS[f.hd.kind])   # it lies open to blows on its torso and limbs
			elif _keptOpen(S, f):
				_ts(f, T_JOK, 0)   # (as below: a blow pressed at it in the air is on its way)
				return
			else:
				_jugDown(S, k, false)
				return
		elif S.tick >= end:
			if not _keptOpen(S, f):
				_jugDown(S, k, false)
				return
			_ts(f, T_JOK, 0)   # its time is up for everybody but the one whose blow is on its way: it lies there until that blow lands or ends
			return
		_ts(f, T_JOK, 1)
		return
	var fresh: bool = S.tick - (_tg(f, T_JS) - 1) <= int(c.windowTicks)
	_ts(f, T_JOK, 1 if (fresh or _capped(S, f)) else 0)


## Down (section 2): final. Counted felled now, the knock-out's energy paid (a slam's with energyOnFall.slamBonus, section 5), the target moved
## on, and it goes away: the pane's fallen picture lies where it landed (horde_fall "down").
static func _jugDown(S: SimState, k: int, slam: bool) -> void:
	var R = S.horde
	var f = S.fighters[k]
	var a: int = _tg(f, T_JA) - 1
	var A = S.fighters[a] if a >= 0 and a < SimHorde.seats and not S.fighters[a].out else null
	R.felled += 1
	R.up -= 1
	if targetOn():
		_fallen(S, k, A)
	paid(A, f, slam)
	_away(S, k, "down")
	if R.up <= 0:
		_cleared(S)


## A beaten body's energy for seat A (section 5; energyOnFall, off until switched on), with the finish's extra. Once a body: a slam's as it lands, a finish's at
## its blow (DirFinish.go).
static func paid(A, f, slam: bool) -> void:
	if A != null and bool(_c().energyOnFall.enabled):
		A.ki = SimMathx.jmin(100.0, A.ki + float(_c().energyOnFall.fodder if f.hd.kind == 1 else _c().energyOnFall.grunt) + (float(_c().energyOnFall.get("slamBonus", 0.0)) if slam else 0.0))


## A finished body has stopped, or its time is up (DirFinish.tick): counted felled now. Its energy was paid and the targets moved on at the blow.
static func finished(S: SimState, k: int) -> void:
	var R = S.horde
	R.felled += 1
	R.up -= 1
	_away(S, k, "down")
	if R.up <= 0:
		_cleared(S)


## A press at a broken body (Animation's ask, 20 December: the pose and the sound never lie). The piece is drawn now, once: the picker's record
## takes it now, and pressPiece reads it. A press that would slam claims the slam, so its contact keeps it (_claimSlam): until then the body waits
## for it, hittable, and another seat's blows on it are ordinary. A spoiled blow lets the claim go (_jugTick). True: the press said "slam".
static func _pressJug(S: SimState, A, M, w: int) -> bool:
	if not S.jugOn or M == null or M.hd == null or M.hd.kind == 0 or not broken(M):
		if S.jugOn and _tg(A, T_PP) != 0:
			_ts(A, T_PP, 0)
		if S.jugOn and _tg(A, T_JB) != 0:
			_ts(A, T_JB, 0)
		if _tg(A, T_OP) != 0:
			_ts(A, T_OP, 0)
		return false
	var s: int = S.fighters.find(A)
	_ts(A, T_JB, S.fighters.find(M) + 1)
	var op: int = (1 if _jugOk(M) and keepsOpen(_onGround(M)) else 0) + (2 if _ownBeam(S, A, M) else 0)   # (juggle.pressKeeps: open to this blow until it arrives; beams.after: its leap is the long one)
	if op != _tg(A, T_OP):
		_ts(A, T_OP, op)
	var slam: bool = _slams(S, M, w, _tg(A, T_KDIR), s, A.hd.at, _tg(A, T_CL) - 1 if chargeOn() else -1)   # (the cap's clock read at the blow's contact)
	var code: int = (2 if w >= 3 else 3) if slam else (1 if _onGround(M) else 0)
	if DirFinish.on(S):
		if slam:
			DirFinish.press(S, A, M, w, _tg(A, T_CL) - 1 if chargeOn() else -1)   # section 2a: the way is settled now, with the strike that will be drawn
			code = DirFinish.pool(A, w)
		else:
			DirFinish.clear(A)
	if slam:
		_ts(M, T_JC, s + 1)
		_ts(M, T_JCT, S.tick + 1)
		_ts(M, T_JOK, 1)
	elif _tg(M, T_JC) == s + 1:
		_ts(M, T_JC, 0)   # this seat's old claim (its slam's blow was spoiled, and a kept press is thrown now): this press doesn't slam, so it goes
	var id: String = ""
	if slam and DirFinish.ownLast(S):   # section 2a: never the strike of this player's own last finish
		var lc: int = DirFinish.lastPool(S, A, M)
		id = DirFinish.lastStrike(S, A, PIECE_POOLS[lc])
		if id != "":
			code = lc
	if id == "":
		id = jugPiece(S, A, M, PIECE_POOLS[code], chargeOn() and _tg(A, T_CL) >= 2)   # (a charged blow, section 5: Animation's charged slam piece)
	_ts(A, T_PP, _pieceNo(A, code, id))
	return slam


## A press's piece as T_PP keeps it: the pool and the place in it, plus 1; 0 none.
static func _pieceNo(A, code: int, id: String) -> int:
	var list = DirRecipe.rec().get("pools", {}).get(DirRecipe.poolKey(A), {}).get(PIECE_POOLS[code])
	if list is Array:
		for q in range((list as Array).size()):
			if String(list[q].id) == id:
				return 1 + (code & 7) + 8 * q + 1024 * (code >> 3)
	return 0


## The strike of a chase's blow at a body already finished, drawn at its press from Combat's pool `code` (DirPileChase.takes).
static func notePiece(S: SimState, A, M, code: int) -> void:
	_ts(A, T_JB, S.fighters.find(M) + 1)
	_ts(A, T_PP, _pieceNo(A, code, jugPiece(S, A, M, PIECE_POOLS[code])))


## A claimed slam's contact: it's slammed, in the air or where it lies (a lying body is spiked: the core drives it down and it lands at once).
## The piece is the press's.
static func _claimSlam(S: SimState, A, M, w: int, lvl: int = -1) -> void:
	var s: int = S.fighters.find(A)
	_ts(M, T_JC, 0)
	_ts(M, T_JA, s + 1)
	if DirFinish.on(S) and DirFinish.land(S, A, M, w, lvl):
		return   # section 2a: sent the way its press settled; the spike goes on below
	if not (DirFinish.on(S) and DirFinish.holdSpike(S, A, M, w, lvl)):   # (section 2a: held first, and driven down as the hold ends)
		if M.jug == null or M.state != "juggled":
			SimJuggle.send(S, M, 0.0, 0.0, 0.0, {"by": A})   # a launched break caught by its slam: juggled first (SimJuggle.slam drives only a juggled body)
		SimJuggle.slam(S, M, A)
	_ts(M, T_JSB, (s + 1) | ((1 if w >= 3 else 2) << 3))
	_ts(M, T_JOK, 0)


## The piece for seat A's blow on body M from `pool`, one of Combat's four (data/combat/recipes.json: brawl.juggle.air, brawl.juggle.ground,
## brawl.slam, brawl.slam.down, by A's own fighter): never one of the last two pieces A threw at M (Combat's hard rule: the pools' creative-rulebook
## safety rests on it, as their screen checks each string of blows one body takes). A juggle pool: a keyed draw picks where the walk starts. A
## slam pool: Animation's pick first (the first piece, or with `charged` the second), then on in order. The pick is recorded on M (T_JP, per seat).
## "" when the pool is missing or holds nothing but those two; the pools make that impossible (each slam pool shares nothing with the juggle pools,
## and a juggle pool has three pieces at least: horde_check T39).
static func jugPiece(S: SimState, A, M, pool: String, charged: bool = false) -> String:
	var list = DirRecipe.rec().get("pools", {}).get(DirRecipe.poolKey(A), {}).get(pool)
	if not (list is Array) or (list as Array).is_empty():
		return ""
	var s: int = S.fighters.find(A)
	var last: int = _tg(M, T_JP + 2 * s)
	var prev: int = _tg(M, T_JP + 2 * s + 1)
	var n: int = list.size()
	var start: int = (1 if charged and n > 1 else 0) if pool.begins_with("brawl.slam") else int(SimRng.keyed(int(S.game.seed), "horde.piece", S.tick * 4 + s) * float(n)) % n
	for step in range(n):
		var id: String = String(list[(start + step) % n].id)
		var hh: int = (id.hash() & 0x7fffffff) + 1
		if hh == last or hh == prev:
			continue
		_ts(M, T_JP + 2 * s + 1, last)
		_ts(M, T_JP + 2 * s, hh)
		return id
	return ""


## Section 1's guard, as a state (Animation's pose): a bruiser up in the pack, toughByWave on, from guard.fromWave, not winding up. Read only.
static func guardUp(S: SimState, M) -> bool:
	if not toughOn() or M.out or M.hd.kind != 2 or M.hd.phase < 1 or M.hd.phase > 5 or M.hd.phase == 3:
		return false
	return S.horde.wave >= int(_c().toughByWave.guard.fromWave)


## A body's toughness as it arrives in this wave (section 1): toughByWave.worth by kind, x (1 + perWave a wave after the first), at most maxMul;
## with two players x twoMul (the count grows too, by two.countMul). Off: the kind's worth, x the two-player toughMul, as it was.
static func _arriveWorth(S: SimState, kind: int, c: Dictionary) -> float:
	if not toughOn():
		return float(c.worth) * (float(_c().pack.twoPlayers.toughMul) if two(S) else 1.0)
	var t: Dictionary = _c().toughByWave
	var mul: float = minf(1.0 + float(t.perWave) * float(maxi(0, S.horde.wave - 1)), float(t.maxMul))
	return float(t.worth[SimHorde.KINDS[kind]]) * mul * (float(t.twoMul) if two(S) else 1.0)


## Section 1's guard: from guard.fromWave a bruiser that isn't winding up (guardUp) takes a blow from in front (the attacker within frontDeg of its
## facing, Combat's 60, either side) at guard.share. A heavy (and, with section 5, a charged strike, a beam or a slam) and any blow from the side or
## behind go through whole. Off, or none of these: 1.
static func _guardShare(S: SimState, A, M, heavy: bool) -> float:
	if A == null or heavy or not guardUp(S, M):
		return 1.0
	var g: Dictionary = _c().toughByWave.guard
	var dx: float = SimWrap.sdx(M.x, A.x)
	var dy: float = absf(A.y - M.y)
	var fr: float = float(g.frontDeg) * SimMathx.PI / 180.0
	if dx == 0.0 or SimMathx.jsign(dx) != SimMathx.jsign(M.face) or dy * SimDetMath.cos(fr) > absf(dx) * SimDetMath.sin(fr):
		return 1.0   # from the side, from behind, or from too far above or below it: whole
	SimFx.cue(S, M, "horde_guard", "front", SimHorde.KINDS[M.hd.kind])   # shown as a fight's guard is (Animation)
	return float(g.share)


## Section 3's knock: body M, struck by A with a blow of weight w (1 light, 2 medium, 3 heavy) that didn't fell it, is sent along the blow's line,
## away from A (its bearing is the line's, so with depth off it is inside the ground plane's 20-degree cone), at a rise of its own: a face button
## riseDeg, a right-stick up strike stickDeg.up, a down strike stickDeg.down downward, toward (or away) level (kd: the stick's direction plus 1;
## 0 a face button); knock.bh by weight, over knock.ticks. A point rush: a sent body (with the walls in, their stop at a face, DirWalls.stopShort). Its
## reel is the caller's, as before; in the air it keeps its height through the reel (a free pack body holds where it is). No draw.
static func _knock(S: SimState, A, M, w: int, kd: int, shot: bool = false) -> void:
	var c: Dictionary = _c().knock
	var dx: float = SimWrap.sdx(A.x, M.x)
	var hx: float = SimMathx.jsign(dx) if dx != 0.0 else SimMathx.jsign(A.face)   # away from the attacker, along the line
	var rise: float = float(c.riseDeg)   # a face button: rising a little
	if kd - 1 == SimStrikeRead.UP:
		rise = float(c.stickDeg.up)
	elif kd - 1 == SimStrikeRead.DOWN:
		rise = -float(c.stickDeg.down)
	elif kd > 0:
		rise = 0.0   # toward (or away): level along the line
	var along: bool = bool(c.alongGround) and not shot and (rise <= 0.0 or kd == 0)   # knock.alongGround: a strike level or down (Combat), a face button (Game Design)
	if (rise < 0.0 or along) and M.y <= SimFighter.floorFor(S, M, M.x, M.z) + float(c.standBh) * DirBands.BH:
		rise = 0.0   # a standing body: the ground takes the down, and it slides along it the whole way (Combat)
	else:
		along = false   # in the air
	var a: float = rise * SimMathx.PI / 180.0
	var vx: float = hx * SimDetMath.cos(a)
	var vy: float = SimDetMath.sin(a)
	var d: float = float(c.bh[WEIGHT[w]]) * DirBands.BH
	_slideTo(S, M, vx, vy, d, float(c.ticks[WEIGHT[w]]))
	if along:
		_ts(M, T_GROUND, int(hx) * maxi(1, int(round(d / float(maxi(1, int(c.ticks[WEIGHT[w]]) - 1)) * 256.0))))   # (it moves from the next tick on: one step fewer than its ticks)
		_alongGround(S, M)
	elif _tg(M, T_GROUND) != 0:
		_ts(M, T_GROUND, 0)
	SimFx.cue(S, M, "horde_knock", WEIGHT[w], SimHorde.KINDS[M.hd.kind])


## knock.alongGround: a standing body struck level or down, or by a face button, follows the ground, downhill too (Combat's rule, 28 December). Its feet are on the floor on every tick, and
## knock.bh is its way along the ground. Where the ground half a body's width ahead lies more than knock.edgeBh lower it lets go, and falls for
## what's left of its reel. Asked once a tick, after the bodies have moved: it aims the slide so that its next step ends on the floor.
## T_GROUND holds the length of that step in 1/256 units, with the way's sign.
static func _alongGround(S: SimState, M) -> void:
	var v: int = _tg(M, T_GROUND)
	var r = M.rush
	if r == null or r.tgt != null or M.hd.phase != 5 or M.state != "free":
		_ts(M, T_GROUND, 0)   # over, or something else has it
		return
	var n: int = int(round((r.end - S.T) / SimConst.DT)) - 1   # its steps left
	if n <= 0:   # it has made them all: a rush whose clock ends a hair later gets one more step, and that one goes nowhere
		_ts(M, T_GROUND, 0)
		r.px = M.x
		r.py = M.y
		return
	var hx: float = 1.0 if v > 0 else -1.0
	var s: float = float(absi(v)) / 256.0
	var here: float = SimFighter.floorFor(S, M, M.x, M.z)
	if SimFighter.floorFor(S, M, SimWrap.wrap(M.x + hx * SimDepth.rx), M.z) < here - float(_c().knock.edgeBh) * DirBands.BH:
		_ts(M, T_GROUND, 0)
		SimFighter.drop(S, M, maxi(1, M.hd.t - S.tick), hx * s / SimConst.DT, 0.0)   # over an edge: it lets go of the ground (drop ends the slide)
		return
	var dx: float = s
	var fl: float = here
	for _i in range(4):   # how far along the line a step of s along the ground goes
		fl = SimFighter.floorFor(S, M, SimWrap.wrap(M.x + hx * dx), M.z)
		dx = s * dx / maxf(SimDetMath.hypot(dx, fl - here), 0.001)
	fl = SimFighter.floorFor(S, M, SimWrap.wrap(M.x + hx * dx), M.z)
	r.px = SimWrap.wrap(M.x + hx * dx * float(n))
	r.py = M.y + (fl - M.y) * float(n)


## M slides d units along the unit way (vx, vy) over `ticks`: a point rush, a send (the walls' stop at a face applies).
static func _slideTo(S: SimState, M, vx: float, vy: float, d: float, ticks: float) -> void:
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(M.x + vx * d)
	r.py = maxf(M.y + vy * d, SimFighter.floorFor(S, M, r.px, M.z))
	r.pz = M.z
	r.end = S.T + ticks * SimConst.DT   # (with the walls: a send, so DirWalls.stopShort here, once both are in)
	r.send = true
	M.rush = r
	M.vx = 0.0
	M.vy = 0.0


## The right stick's direction of the press being made, plus 1; 0 a face press.
static func _kdirNow(A) -> int:
	if not DirStick.asking or A.input == null:
		return 0
	var d: int = DirFinish.waitedDir(A)   # (section 2a: a strike that waited out a stun has the way it was made; -1 with the aimed finish off)
	return (d if d >= 0 else int(A.input.rsDir)) + 1


static func setGraceForce(v: int) -> void:
	_graceForce = v


static func graceTicks() -> int:
	return int(_c().down.get("lastGraceTicks", 120))


## Each live tick, a seat's grace follows its body: it starts the tick the seat is first seen on its last legs, and clears once it's off them.
static func _graceRead(S: SimState, P) -> void:
	if not graceOn():
		return
	var last: bool = _stage(P) == 3
	var at: int = _tg(P, T_GRACE)
	if last and at == 0:
		_ts(P, T_GRACE, S.tick + 1)
	elif not last and at != 0:
		_ts(P, T_GRACE, 0)


## A blow on the last legs: true while the seat's grace holds. A seat on its last legs before this tick's read (a blow earlier this tick)
## starts its grace now.
static func _inGrace(S: SimState, P) -> bool:
	if not graceOn():
		return false
	var at: int = _tg(P, T_GRACE)
	if at == 0:
		at = S.tick + 1
		_ts(P, T_GRACE, at)
	return S.tick - (at - 1) < graceTicks()


## A seat's body read (page section 4): the last legs said with a cue of their own (horde_last), and the two stages before it (horde_worn, half and
## quarter), each once on the way down; the body never refills in a run, so a stage is said at most once until a partner gets up.
static func _worn(S: SimState, P) -> void:
	var st: int = _stage(P)
	if st <= P.hd.worn:
		return
	P.hd.worn = st
	if st == 3:
		SimFx.cue(S, P, "horde_last", "", "")
	else:
		SimFx.cue(S, P, "horde_worn", "half" if st == 1 else "quarter", "")


## This tick's blasts on the pack (SimCore.step, after the shots): a blast that lands on a pack body in the fight counts as a pack blow of its
## weight (page section 1: a bolt 1, a charged shot 2.5, horde.json blow.shot). Read from the tick's shot events, as SimMood.tick reads its events
## (only this tick's: the list is the host's to drain). A bolt that fells drops the body; a charged shot sends it 1 bh. A blast spoils a wind-up.
static func shots(S: SimState) -> void:
	if not S.hordeOn or S.horde.over != 0:
		return
	var fx: Array = S.out.fx
	var i0: int = fx.size()
	while i0 > 0 and fx[i0 - 1].tick == S.tick:
		i0 -= 1
	for n in range(i0, fx.size()):
		var e = fx[n]
		if e.type != "shot_hit" or String(e.outcome) != "hit":
			continue   # a shot that met a body and landed (SimFx.shotHit: its kind, its owner, the outcome)
		var k: int = int(e.victim)
		if k < SimHorde.seats or k >= S.fighters.size():
			continue
		var M = S.fighters[k]
		if int(e.actor) >= 0 and int(e.actor) < SimHorde.seats:
			DirOpenHand.touched(S.fighters[int(e.actor)])   # (one blow, or shot, between grabs)
		if S.jugOn and _jugOk(M):
			var ja: int = int(e.actor)
			if ja >= 0 and ja < SimHorde.seats and not S.fighters[ja].out:
				_jugHit(S, S.fighters[ja], M, 2 if String(e.kind) == "charged" else 1, 0)   # section 2: a blast on a broken body carries it on as a blow of its weight
			continue
		if M.out or M.hd.kind == 0 or M.hd.phase < 1 or M.hd.phase > 5:
			continue   # away, a seat, or already sent: a blast on it counts for nothing
		var a: int = int(e.actor)
		var A = S.fighters[a] if a >= 0 and a < SimHorde.seats and not S.fighters[a].out else null   # (a shot of a seat that has left credits nobody)
		var big: bool = String(e.kind) == "charged"   # the charged shot counts 2.5; a bolt, an arc, a spread's pellet or a mine 1
		var share: float = 1.0 if big else _flurry(S, A, M, S.tick, S.tick)   # a bolt counts as a light in a flurry too, from when it lands
		if share < 1.0:
			SimFx.cue(S, A, "horde_blow", "half", String(M.keys))
		share *= _guardShare(S, A, M, big)   # section 1: a bruiser's guard takes a bolt from in front at half; a charged shot goes through
		M.hd.worth -= float(_c().blow.shot.heavy if big else _c().blow.shot.light) * share
		var shrug: bool = _shrugs(M, big)   # a shot counting as a light is shrugged by a winding grunt, as a light is (GB-020: "a bolt counts as a light")
		if not shrug:
			_spoil(S, M)
		if M.hd.worth <= 0.0:
			if S.jugOn and A != null:
				_break(S, A, M, 2 if big else 1, 0, -1, PackedFloat64Array(), "shot", 2 if big else 1)
			else:
				_fell(S, A, M, 2 if big else 1)
			if S.horde.over != 0:
				return
		elif shrug:
			SimFx.cue(S, M, "horde_shrug", "shot", SimHorde.KINDS[M.hd.kind])
		elif M.hd.phase != 1:
			M.hd.phase = 5   # struck and still up: it reels, as from a blow of its weight
			M.hd.t = S.tick + int(_c().hold.medium if big else _c().hold.light) + int(_c().play.reelTicks)
			if knockOn() and A != null:
				_knock(S, A, M, 2 if big else 1, 0, true)   # section 3: a shot knocks along its shooter's line, as a blow of its weight


## GB-020's flurry (Game Design's rulings 2026-12-11 sections 7 and 10; horde.json blow.flurry): a light, or a shot counting as one, on a bruiser or
## a speedster counts flurry.worth of itself when it was pressed within flurry.windowTicks of the same seat's last light on that body; the first
## light of a flurry counts whole, and each light restarts the window. The ticks are counted between the presses, never the landings: a lunge
## lands the first light late and the next right behind it, whatever the player's pace (section 10). A shot has no press here: it counts from when
## it lands, as ruled. Fodder are unchanged (flurry.fodder, Game Design's next lever, off); the other seat's lights never count: each body keeps
## each seat's last light on it apart (a pack body's own integers, F_L0 + the seat: that light's press tick plus 1; a refill is a fresh body, with
## none). Said on the blow's cue (horde_blow "half"); the toughness is all that changes. It stops at the break (rulings-2026-12-20 section 2): a
## broken body's lights count whole and show no lighter hit, and its record clears when it breaks.
## A blow can have more than one press: the kept press is one deep, and each press after it takes its place. So a blow has a first press and a
## last one, and the gap counted is from the last light's last press to this one's first: the pause the player really left. (By the first alone, a
## press that was replaced would open the gap after it and a masher's next light would count whole; by the last alone, the gap before it.)
## F_L0 sits past every seat integer (T_RN, the roof's last), so a seat's reads on any fighter (hasTarget's T_ON, _blowBody's T_BLOW, the views'
## loops over all bodies) never meet a flurry tick; only a pack body a flurry has touched is sized to F_N (Simulation's ruling, 2026-12-11).
## The shown list (T_SHOWN, T_LENS) sits past a seat's press ticks (P_N), so its keeper's light timing and its bits never share a slot.
const F_L0: int = 14
const F_N: int = 16
## A seat's light presses, past the pack bodies' own: the first and the last press tick of the light in hand, and of the light kept behind it, each
## plus 1 (0 none). Written only for a light and only with the flurry on; a seat that has pressed one is sized to P_N. A pack body never is.
const P_F: int = 16
const P_L: int = 17
const P_KF: int = 18
const P_KL: int = 19
const P_N: int = 20

static var flurryLandingForTests: bool = false   # tests only: the rule as it was (section 7), the ticks counted between the landings


static func _fs(M, k: int, v: int, n: int = F_N) -> void:
	DirPlane._size(M)
	if M.act.dirI.size() < _tb() + n:
		M.act.dirI.resize(_tb() + n)
	M.act.dirI[_tb() + k] = v


static func _flurryOn() -> bool:
	return bool(_c().blow.get("flurry", {}).get("enabled", false))


## Seat A's light in hand was pressed first on tick `first` and last on tick `last` (the same, but for a kept press that took another's place).
static func _pressed(A, first: int, last: int) -> void:
	if _flurryOn():
		_fs(A, P_F, first + 1, P_N)
		_fs(A, P_L, last + 1, P_N)


## Seat A's light is kept behind the blow in hand (h.buf still the one kept before it): in a kept light's place it keeps that one's first press's tick.
static func _keptLight(S: SimState, A) -> void:
	if _flurryOn():
		if A.hd.buf != 1:
			_fs(A, P_KF, S.tick + 1, P_N)
		_fs(A, P_KL, S.tick + 1, P_N)


## The share a light of A's counts on body M (1, or flurry.worth), pressed first and last on these ticks.
static func _flurry(S: SimState, A, M, first: int, last: int) -> float:
	if not _flurryOn() or A == null or A.hd == null or A.hd.kind != 0:
		return 1.0
	if broken(M):
		return 1.0   # the flurry's half is about spending toughness, so it counts only on a body that isn't broken: a juggle's hits spend none (rulings-2026-12-20 section 2)
	var fl: Dictionary = _c().blow.flurry
	if M.hd.kind == 1 and not bool(fl.fodder):
		return 1.0
	var s: int = S.fighters.find(A)
	if s < 0 or s >= SimHorde.seats:
		return 1.0
	if first < 0 or flurryLandingForTests:   # (no press known: a blow a check lands by hand)
		first = S.tick
		last = S.tick
	var was: int = _tg(M, F_L0 + s)
	_fs(M, F_L0 + s, last + 1)
	return float(fl.worth) if was != 0 and absi(first - (was - 1)) <= int(fl.windowTicks) else 1.0   # (absi: a shot can land between a light's press and its landing)


## GB-020 (Game Design's rulings 2026-12-11 section 2): a grunt (a bruiser or a speedster) winding up shrugs a light, or a shot that counts as one:
## its swing holds and its blow comes, while the hit still counts toward its toughness. A medium, a heavy or a charged shot spoils the wind-up, as
## any blow spoils a fodder's; a dodge, a strong block or a held guard still beats its blow when it comes. noShrugForTests (tests only): the rule as it was.
static var noShrugForTests: bool = false
static func _shrugs(M, heavier: bool) -> bool:
	return not heavier and not noShrugForTests and M.hd.kind != 1 and M.hd.phase == 3


static func _end(S: SimState, which: int) -> void:
	S.horde.over = which
	for s in range(SimHorde.seats):
		_heldEnd(S, S.fighters[s], "over")
	DirOpenHand.over(S)
	SimFx.cue(S, null, "horde_over", ["", "cleared", "down", "time"][which], "")


## The brawl's numbers, read where they live (interrupts.json brawl and bands.lunge; templates.json contact): no new number for the player's side.
static func _lead(w: int) -> int:
	var b: Dictionary = DirBrawl.cfg()
	return int(b.light.contactTicks) if w == 1 else (int(b.medium.windupTicks) if w == 2 else int(b.heavy.windupTicks))


static func _lungeCfg() -> Dictionary:
	return DirBands.data().lunge


static func _lungeWind(w: int) -> int:
	return int(_lungeCfg().windupTicks.light) if w == 1 else int(_lungeCfg().windupTicks.heavy)


static func _lungeSpeed(S: SimState) -> float:
	return maxf(float(_lungeCfg().speed), S.powerFlat if S.powerOn else 0.0)   # the faster of the lunge's and flat out (Game Design, 14 November ruling 1)


## The lunge's reach: its most ticks at its speed (1,333 units at base).
static func lungeReach(S: SimState) -> float:
	return _lungeSpeed(S) * float(_lungeCfg().maxTicks) * SimConst.DT


## beams.after (off on main): an enemy broken open by your own beam is in reach of your leap from reachBh away, as you press and all the way there, until it lies on the ground; and any enemy still flying open as
## you press stays open to that blow (keepsOpen). Everybody else is as far as lungeReach says. Units.
static func afterBeam() -> bool:
	return bool(_c().beams.get("after", {}).get("enabled", false)) if _afterForce < 0 else _afterForce == 1


static var _afterForce: int = -1   # tools: -1 the data's switch (beams.after.enabled), 0 off, 1 on


static func setAfterForce(v: int) -> void:
	_afterForce = v


static func _farReach(S: SimState) -> float:
	return maxf(lungeReach(S), float(_c().beams.after.reachBh) * DirBands.BH)


static func _ownBeam(S: SimState, A, M) -> bool:
	return afterBeam() and M != null and M.hd != null and broken(M) and _tg(M, T_BB) != 0 and _tg(M, T_BB) == S.fighters.find(A) + 1


## How far seat A's leap at M goes, units.
static func leapReach(S: SimState, A, M) -> float:
	return _farReach(S) if _ownBeam(S, A, M) else lungeReach(S)


## ... for a choice that looks as far as r: a short look (on you, near you) stays as short as it is.
static func _reachTo(S: SimState, A, M, r: float) -> float:
	return maxf(r, _farReach(S)) if r >= lungeReach(S) and _ownBeam(S, A, M) else r


static func _offset() -> float:
	return float(DirData.contact().offset)


static func _worth(w: int) -> float:
	return float(_c().blow.worth[WEIGHT[w]])


## DirExchange._request, after the Driver's line: a seat's press is a pack blow, never a request. True when the horde took it.
static func takes(S: SimState, A, kind: String) -> bool:
	if not S.hordeOn:
		return false
	var h = A.hd
	if h.kind != 0:
		return true   # a pack body never asks for an exchange
	if DirOpenHand.takes(S, A, kind):
		return true   # a grab reaches or holds: the press is its own
	if chargeOn() and _tg(A, T_CH) != 0 and not DirFinish.holding(A):
		_chargeRelease(S, A)   # another press during a hold lets the held one go now; this press is kept behind its blow
	if holdOn() and _tg(A, T_HOLD) != 0:
		if A.input != null and A.input.upgrade > 0 and not (A.input.light or A.input.heavy or A.input.sig):
			return true   # hold to go: the Simple layouts' hold edge inside a hold is that hold (its weight rises), never a press of its own
		_holdEnd(S, A, "press", "a new press: a new choice", _tg(A, T_GO) == 1)   # any other press ends the hold, so a mash restarts it from each press and never flies
	var big: bool = DirBrawl.isB(A, kind)   # B with no stance held is the heavy
	if heldOn():
		_heldPress(S, A, kind == "light" and not big and not DirStick.asking and A.act.mode != 1)   # section 2b: any press ends a flurry, and goes first; X itself may begin one
	if kind != "sig" and A.act.mode == 1:
		if DirFinish.holding(A):
			DirFinish.keepBlast(A, DirExchange.KIND.find(kind))   # section 2a: in a finish's hold, kept until it ends
		else:
			_blast(S, A, DirExchange.KIND.find(kind))
		return true
	if kind == "sig" and not big:
		DirExchange.refused(S, A, "horde_sig")   # the beam is refused in the first size, said (A3's beam in space replaces this)
		return true
	if A.state != "free":
		DirExchange.refused(S, A, DirExchange.cantWhy(S, A))
		return true
	var w: int = 3 if big else (2 if kind == "heavy" else 1)   # X light; Y (the request "heavy") the brawl's medium; B the heavy
	if DirFinish.on(S):
		DirFinish.newPress(A)
		if DirFinish.holding(A):
			DirFinish.keepPress(S, A, w, big)   # section 2a: in a finish's hold, kept until it ends
			return true
	if h.at != 0:
		if w == 1:
			_keptLight(S, A)
		h.buf = w   # a blow is on its way: this press is kept, one deep (a second replaces it)
		if targetOn():
			_ts(A, T_FLICK, _flickPick(S, A) + 1 if DirStick.asking and not (DirFinish.on(S) and DirFinish.keeps(S, A, w, _kdirNow(A), -1) >= 0) else 0)   # (section 2a: a flick that would finish the target points at nobody else) a kept flick picks its body as it is made (Game Design, 2026-12-09); a kept face press, nobody
		if knockOn() or S.jugOn:
			_ts(A, T_KBUF, _kdirNow(A))   # the knock's line, and the juggle's up and down: the kept press's own direction
		return true
	if knockOn() or S.jugOn:
		_ts(A, T_KDIR, _kdirNow(A))
	if chargeOn() and (big or DirStick.asking):
		_chargeStart(S, A, big)   # section 5: B and the stick's strike are held now, and thrown at their release
		return true
	_throw(S, A, w)
	return true


## RB with X or Y (kind: DirExchange.KIND's index): the blast's own press; it starts no exchange.
static func _blast(S: SimState, A, kind: int) -> void:
	if targetOn() and (A.state == "free" or A.state == "charging") and A.stunTicks <= 0 \
			and _choose(S, A, float(_tc().leashBh) * DirBands.BH, A.heldMx, A.heldMy, false) < 0 and not _live(S, A):
		DirExchange.refused(S, A, "horde_none")   # the kept target: a shot is chosen as a blow is, at its own press; with nobody it is refused, said
		return
	if not DirBlast.press(S, A, kind):
		DirExchange.refused(S, A, DirExchange.cantWhy(S, A))


## A press kept through a finish's hold (section 2a), thrown as if it were made now: its own direction, and whomever it would choose on this tick.
static func _throwKept(S: SimState, A, w: int) -> void:
	var pf: int = _tg(A, P_KF) - 1 if w == 1 else -1   # when it was pressed (the flurry's)
	var pl: int = _tg(A, P_KL) - 1 if w == 1 else -1
	var kd: int = _tg(A, T_KBUF)
	_ts(A, T_KDIR, kd)
	_ts(A, T_KBUF, 0)
	var was: bool = DirStick.asking
	DirStick.asking = kd > 0
	_throw(S, A, w, pf, pl, kd - 1)
	DirStick.asking = was


## A fresh press: the body it goes at (the kept target's order with the switch on, else the nearest), then the throw. pf and pl: a kept press's
## first and last tick (the flurry's); -1, pressed now.
static func _throw(S: SimState, A, w: int, pf: int = -1, pl: int = -1, dir: int = -1) -> void:
	var k: int = -1
	if targetOn():
		if not DirStick.asking and DirPileChase.takes(S, A, w):
			return   # after the one the seat's last hit sent (chase; docs/design/chase-in-pile-on.md)
		var right: bool = DirStick.asking   # a right-stick strike is aimed by the right stick (the spec's ruling for Pile-On's first size)
		var sx: float = A.heldMx
		var sy: float = A.heldMy
		if right:
			var d: int = dir if dir >= 0 else (int(A.input.rsDir) if A.input != null else 0)   # (a held strike: its press's direction)
			sx = -1.0 if d == SimStrikeRead.LEFT else (1.0 if d == SimStrikeRead.RIGHT else 0.0)
			sy = 1.0 if d == SimStrikeRead.UP else (-1.0 if d == SimStrikeRead.DOWN else 0.0)
		k = DirFinish.keeps(S, A, w, _tg(A, T_KDIR), _tg(A, T_CL) - 1 if chargeOn() and _releasing else -1) if DirFinish.on(S) else -1   # section 2a: aiming a finish never changes whom it hits
		if k < 0:
			k = _choose(S, A, lungeReach(S), sx, sy, right)
		if k < 0 and not right and holdOn() and (not hasTarget(A) or _live(S, A) or _keptBroken(S, A) or turnsForTests):   # (never after the seat's own smash on its way: the same ruling)
			_ts(A, T_HOLD, S.tick + 1)   # a face press that found nobody to hit: held on, it may fly (_holdStep); a right-stick strike's hold is its charge
			_ts(A, T_HT, S.horde.mark[S.fighters.find(A)] + 1 if hasTarget(A) else 0)
			_ts(A, T_GO, 0)
			_ts(A, T_HB, _breath(A))
	else:
		k = _pick(S, A)
		if k >= 0:
			S.horde.mark[S.fighters.find(A)] = k
	if k < 0:
		SimFx.cue(S, A, "horde_blow", "air", "")   # nobody inside the lunge's reach: a swing at the air, said
		return
	_throwAt(S, A, w, k, pf, pl)


## The blow at body k: the step in, or the lunge's wind-up then its flight. pf and pl: the ticks of its first and last press (the flurry's); -1, now.
static func _throwAt(S: SimState, A, w: int, k: int, pf: int = -1, pl: int = -1) -> void:
	if not _releasing and _tg(A, T_CL) != 0:
		_ts(A, T_CL, 0)   # a charged blow dropped in its wind-up (a pack blow, the player's own dodge or guard): its level went with it, and this one has none
	if DirQuickTap.keeps(S, A, S.fighters[k], w, _tg(A, T_CL) - 1, _heldFor if _releasing else 0):
		return   # quickTap: a quick B too soon after the last one; it comes at its time
	if w == 1:
		_pressed(A, S.tick if pf < 0 else pf, S.tick if pl < 0 else pl)
	if targetOn():
		_ts(A, T_BLOW, k + 1)   # the blow keeps the body it started with (Controls: a strike keeps its target)
		_ts(A, T_MID, 0)
	var M = S.fighters[k]
	var d: float = DirBands.dist(A, M)
	var wind: int = _chargeLands(A)
	var lead: int = _lead(w) if wind < 0 else wind
	A.hd.t = S.tick   # in reach: the step in at once, following the body, timed to land on the weight's own tick (a circling body moves 560 units in a medium's 12)
	var gap: int = -1   # a lunge's gap in whole body heights (horde_lunge, below); -1, a step in
	var fl: int = 0
	var ch: int = DirPileChase.breakTicks(S, A, M)   # after a body the seat's own break sent: the flight's own ticks (chase); 0, any other blow
	if ch > 0:
		lead = maxi(ch, wind)
		A.hd.t = 0
		gap = int(d / DirBands.BH)
	elif d > _offset() * 1.5:
		var most: int = int(ceil(_farReach(S) / (_lungeSpeed(S) * SimConst.DT))) if _ownBeam(S, A, M) else 0
		fl = clampi(int(ceil(d / (_lungeSpeed(S) * SimConst.DT))), int(_lungeCfg().minTicks), maxi(int(_lungeCfg().maxTicks), most))
		wind = _lungeWind(w) if wind < 0 else wind
		A.hd.t = S.tick + wind   # the lunge's wind-up, then the flight (_fly)
		lead = wind + fl
		gap = int(d / DirBands.BH)
	A.hd.at = S.tick + lead
	A.hd.w = w
	var slam: bool = _pressJug(S, A, M, w)
	var fin: String = DirFinish.pressWay(S, A) if slam else ""
	DirFinish.pressBreak(S, A, M, w, _tg(A, T_CL) - 1 if chargeOn() else -1)   # section 2a: where a charged blow sends a body it breaks (finish.breakAim)
	if fin != "" and w >= 3 and _tg(A, T_KDIR) == 0 and ch == 0:
		DirFinish.quicken(S, A, _heldFor if _releasing else 0, fl)   # section 2a: a finishing B lands sooner
	DirQuickTap.thrown(S, A, M, w, _tg(A, T_CL) - 1, _heldFor if _releasing else 0, fl)   # quickTap: and so does any other tap of B
	SimFx.cue(S, A, "horde_blow", "start", "slam" if slam and fin in ["", "spike", "downAway"] else String(M.keys))   # (section 2: Animation's piece is the one drawn at the press, and a "slam" is kept)
	S.out.fx[S.out.fx.size() - 1].cause = fin   # section 2a: the finish's way (DirFinish.NAMES), "" for any other blow
	if ch > 0:
		DirPileChase.begin(S, A, M, DirPileChase.BREAK)
	if gap >= 0:
		SimFx.cue(S, A, "horde_lunge", str(gap), "")   # a lunge's close, said at the press as a Versus close is felt: Controls' pad surge (close_surge from haptics.hordeLunge.minBh). Not a "rush" event, which starts views and sounds a Pile-On lunge must not; the step in says nothing


## The lunge's flight: a rush to beside its mark, on the side it came from, timed to land on the blow's tick.
static func _fly(S: SimState, A) -> void:
	var h = A.hd
	h.t = 0
	var M = _blowBody(S, A)
	if M.out or M.hd.phase == 6:
		return
	var r := SimState.Rush.new()
	r.tgt = M
	r.off = _beside(S, A, M, SimDamage.jor(SimMathx.jsign(SimWrap.sdx(M.x, A.x)), -A.face))
	r.end = _rushEnd(S, h.at)
	A.rush = r
	A.vx = 0.0
	A.vy = 0.0
	_pace(S, A)


## Where a seat's blow at M is thrown from: a step beside it, on side `side` of it, the one the seat is on. With the walls on, never inside a building: the rush would climb to that roof
## (DirWalls._over) and hang there, its blow put off tick by tick, for as long as M stayed by the wall (walls_check W17, 28 December). Then a little nearer M on that side (play.besideParts), and
## if that's inside too, the same on M's other side. Every one of them closed: a step beside it, as it was, and _shutOff ends the run.
static var besideForTests: bool = true   # tests only: false, the step as it was, inside a house or not
static func _beside(S: SimState, A, M, side: float) -> float:
	var off: float = side * _offset()
	if S.wallsOn and besideForTests:
		for way in [1.0, -1.0]:
			for part in _c().play.besideParts:
				if _fits(S, A, M, way * float(part) * off):
					return way * float(part) * off
	return off


## Whether a seat's blow can be thrown from off beside M: clear of every building, and no higher over M than the blow reaches (_land). A step into a steep bank isn't: the ground holds the seat
## up there, 94 units over an enemy lying at its foot in the count of 28 December, and the blow was put off for 291 ticks.
static func _fits(S: SimState, A, M, off: float) -> bool:
	return _stands(S, M.x + off, M.y, A.z) and SimDetMath.hypot(off, _endY(S, A, M, off) - M.y) <= maxf(float(DirData.contact().reach), _offset() * 1.5)


## The height a seat's run ends at, off beside M: M's own, or the ground's there where that's higher. With the walls off M's, as it was.
static var bankForTests: bool = true   # tests only: false, M's own height, under the ground or not, as it was
static func _endY(S: SimState, A, M, off: float) -> float:
	return maxf(M.y, SimFighter.floorFor(S, A, SimWrap.wrap(M.x + off), A.z)) if S.wallsOn and bankForTests else M.y


## Whether a seat could be at that place clear of every building.
static func _stands(S: SimState, x: float, y: float, z: float) -> bool:
	return DirWalls.openAt(S, SimWrap.wrap(x), y, z)


## Whether the run r of a seat's blow ends inside a building and A has come to that building (within one tick of the lunge): it can get no nearer, and the rush would only carry A up the face
## and hold it over the roof (28 December, the Executive Producer: "give the rush an end"). Read afresh each live tick, so a run over a tall house to an open place is never cut short.
static func _shutOff(S: SimState, A, r) -> bool:
	var b = DirWalls.inside(S, SimWrap.wrap(r.tgt.x + r.off), r.tgt.y, A.z)
	if b == null:
		return false
	SimBox.span(b, A.z, SimDepth.rx, SimDepth.rz)
	var d: float = SimWrap.sdx(b.x, A.x)
	var step: float = _lungeSpeed(S) * SimConst.DT
	return d > SimBox.lo - step and d < SimBox.hi + step


## The climb of a seat's run at a tall house (DirWalls._over). Each tick the run's own step takes it down again, by its share of the height it has over its target, before the walls lift it by
## walls.riseBh. The two were equal long before the roof: 4 bh up at a house 11 bh high, and there it hung for as long as the body stayed (walls_check W17, 28 December). So the climb goes on
## from the height it had before that step: where it is, and what the step took. The step's share is one part in the ticks it has left (A.hd.at, as _pace left it), counted a hair short, so
## the climb is never faster than walls.riseBh a tick. Any other rush: where it is. Reads only.
static var climbForTests: bool = true   # tests only: false, the climb from where the run's step left it, as it was
static var dropForTests: bool = true    # ... and the way down as it was (ownHeight)
static func climbedTo(S: SimState, f, r) -> float:
	if not climbForTests or not _seatRun(S, f, r):
		return f.y
	return f.y + maxf(0.0, f.y - r.tgt.y) / float(maxi(1, f.hd.at - S.tick))


## A seat's run held over its own line, by a roof or a ridge, comes down at the run's speed: its own height is where it is. On a field world the core lets a held rush down only as fast as its
## own line sinks (SimFighter.stepRush), and that line has long come down to the body. So over a body that fell a few units a tick the player stayed 95 to 200 units up for as long as it fell,
## the blow put off tick by tick (28 December: 78, 128 and 145 ticks). _pace keeps the steps down as even as any other of the run's. With the walls off, as it was.
static func ownHeight(S: SimState, f, r) -> void:
	if S.frame != null and dropForTests and S.wallsOn and f.y > r.ly and _seatRun(S, f, r):
		r.ly = f.y


## A seat's run for a blow that's still to land. A grab's reach (DirOpenHand) is a run at a body too, with no blow in hand: A.hd.at is 0 there, and the ticks it has left aren't in it, so read
## as a blow's the climb would have gone to its full height at once (QA's reading, 28 December).
static func _seatRun(S: SimState, f, r) -> bool:
	return S.hordeOn and f.hd != null and f.hd.kind == 0 and f.hd.at > S.tick and r.tgt != null and r.loop == 0


## A seat's lunge in flight, paced by distance (Simulation's G3, 2026-12-06: a body that moved off during the wind-up was reached in the ticks
## the first distance allowed, up to 991 units in a tick). The blow's tick is never sooner than the remaining path allows at the lunge's speed
## plus the body's own move a tick (at most the lunge's again, so a lunge keeps up with a body circling at nearly its speed), so no step of the
## flight is longer than that. A body that has gone beyond the lunge's reach (an arrival's streak outruns it) ends the flight where it is,
## and the blow is spent at once as a whiff.
static func _pace(S: SimState, A) -> void:
	var r = A.rush
	if r == null or r.tgt == null:
		return
	if S.wallsOn and not _fits(S, A, r.tgt, r.off):
		r.off = _beside(S, A, r.tgt, SimMathx.jsign(r.off))   # it has come to a wall or a bank since
		if _shutOff(S, A, r):
			A.rush = null   # no way beside it: A stays at that house, and the blow comes on its tick from there (_land reads whether it reaches)
			if DirPileChase.flying(A) and DirPileChase.closeForTests:
				A.hd.at = S.tick   # (a chase: over now, and the stick steers again)
			return
	var path: float = SimDetMath.hypot(SimWrap.sdx(A.x, SimWrap.wrap(r.tgt.x + r.off)), _endY(S, A, r.tgt, r.off) - A.y)
	var off: bool = path > (_farReach(S) if afterBeam() and _tg(A, T_OP) & 2 != 0 else lungeReach(S))
	if DirPileChase.flying(A):
		off = DirPileChase.lost(S, A) or DirPileChase.spent(S, A)   # (a chase was in reach at its press, and follows its body while there is one)
	if off:
		A.rush = null
		A.hd.at = S.tick   # spent now, as a whiff (_land runs after this, on this tick)
		return
	ownHeight(S, A, r)
	if S.tick >= A.hd.at:
		return   # the blow is due: _land reads where he is (a rush the clock's rounding kept alive a hair past its last move ends there)
	var chase: float = minf(_lungeSpeed(S), SimDetMath.hypot(r.tgt.vx, r.tgt.vy)) * SimConst.DT   # the body's own move a tick, at most the lunge's: a lunge keeps up with a body in the fight
	var n: int = int(ceil(path / (_lungeSpeed(S) * SimConst.DT + chase) - 1.0e-9))   # the ticks he still needs (0: he's there)
	if DirPileChase.flying(A):
		n = maxi(n, DirPileChase.needs(S, A))   # (a chase held up on its way: later, never faster than its own limit)
	var put: bool = S.tick + n > A.hd.at
	if put:
		A.hd.at = S.tick + n
	if S.wallsOn and floorForTests and _noNearer(A, path, put, A.y > _endY(S, A, r.tgt, r.off)):
		SimEvents.feed(S, "BLOW ENDS", "seat " + str(S.fighters.find(A)) + ", no nearer to its body")
		A.rush = null
		A.hd.at = S.tick   # now, from where the seat is: it lands if it reaches, or it's a whiff (_land runs after this, on this tick)
		return
	r.end = DirPileChase.eased(S, A) if DirPileChase.flying(A) else _rushEnd(S, A.hd.at)


## The floor under every seat's run, whatever holds it up (the Executive Producer, 28 December): true when its blow has been put off for play.runTicks' first number of ticks in a row and the seat
## came no nearer, or its second in all. Nearer: the way left is 8 units or so shorter than at the last such tick, or longest since; or, over its body's height, the seat rose, as it does over a
## house. A blow that isn't put off gets nearer by itself. Counted on live ticks, with the walls on.
## Kept in A.hd.t, 0 while a blow flies until now and never read below 0: -(1 + the ticks flown + 128 x the ticks no nearer + 2^11 x the way left + 2^21 x the height), the last two in 4 units and
## the height round 1,024 of them. _land, a blow called off and the next press clear it.
static var floorForTests: bool = true   # tests only: false, no floor, as it was
static func _noNearer(A, path: float, put: bool, over: bool) -> bool:
	var was: int = -A.hd.t - 1 if A.hd.t < 0 else -1
	var left: int = mini(1023, int(ceil(path / 4.0)))
	var up: int = int(floor(A.y / 4.0)) & 1023
	var flown: int = 1
	var still: int = 0
	if was >= 0:
		flown = mini(127, (was & 127) + 1)
		var least: int = (was >> 11) & 1023
		var rose: int = (up - (was >> 21)) & 1023
		if put and left + 1 >= least and not (over and rose >= 2 and rose < 512):
			still = mini(15, ((was >> 7) & 15) + 1)
			left = maxi(left, least)
	A.hd.t = -(1 + flown + 128 * still + 2048 * left + 2097152 * up)
	var c: Array = _c().play.runTicks
	return still >= mini(15, int(c[0])) or (put and flown >= int(c[1]))


## The end of a seat's rush, made in the director, that arrives on tick `at`. A rush steps with the fighters, after the clock has moved, so it
## moves on the ticks after this one: ending it a tick past `at` makes it move on every tick up to `at`, in even steps, and arrive on it
## (Animation's stills, 2026-12-06: ending it on `at` moved it one tick short, so its last move took the rest, an X step-in 25 to 68 units in
## one tick, and it stood on the blow's tick).
static func _rushEnd(S: SimState, at: int) -> float:
	return S.T + float(maxi(1, at - S.tick) + 1) * SimConst.DT


## The nearest body of the pack inside the lunge's reach, on the stick's side when the stick is held.
static func _pick(S: SimState, A) -> int:
	var best: int = -1
	var bd: float = INF
	var r: float = lungeReach(S)
	for k in range(SimHorde.seats, _bodyEnd(S)):
		var M = S.fighters[k]
		if _gone(M):
			continue   # an away place, a body already sent flying, or a broken one out of reach
		var d: float = DirBands.dist(A, M)
		if d > r:
			continue
		if absf(A.heldMx) > 0.5 and SimWrap.sdx(A.x, M.x) * A.heldMx < 0.0:
			d += r   # behind the stick: only when nobody is on the stick's side
		if d < bd:
			bd = d
			best = k
	return best


# ---- the kept target (the target spec's step 1: docs/ep/proposals/target-and-partner-spec.md sections 3, 4 and 9; Game Design's rulings
# 2026-12-07, Target and partner; interrupts.json target, off on main) ----------------------------------------------------------------------
# A seat's target is its mark (S.horde.mark, hashed) while T_ON is 1. With T_ON 0 it has nobody, and its mark only says whom it faces. T_BLOW is
# the body its blow in hand was thrown at, plus 1; T_FLICK and T_MID serve the kept press. All four are the director's per-fighter integers (f.act.dirI, hashed), a block after the shot
# dodge's, the last of the chain; a seat's are sized only once the switch is on in a horde match, so no other match's hash moves.

const T_ON: int = 0
const T_BLOW: int = 1
const T_FLICK: int = 2   # the body a kept right-stick flick picked as it was made, plus 1; 0 for a kept face press, or a flick that picked the target or nobody
const T_MID: int = 3     # 1 while the target is one this player's own press chose during the blow in hand (a shot's point); 0 once the blow is thrown, or a fall, the leash or escape moved it
const T_N: int = 4
const T_HOLD: int = 4    # hold to go (the target spec's step 5; target.hold, off on main): the tick of the face press that found nobody to hit, plus 1, while it is held; 0 none
const T_HT: int = 5      # ... the body the hold goes after, plus 1: the target at the press; 0 for nobody, until the hold takes whom the fighter faces
const T_GO: int = 6      # ... 0 while it counts, 1 while it flies, 2 spent (its flight and its blow are over, the button still held: nothing more until it is let go)
const T_GAP: int = 7     # the gap to the target at the last live tick, whole units plus 1 (0 unknown): with the hold on, the leash drops a target only while it grows
const T_HB: int = 8      # the hold's hit mark: the fighter's last hit time (breathT) at the press, in 600ths of a second; a hit since changes it
const T_HN: int = 9      # the block's size with the hold on; with it off, T_N, so a kept-target match's hash is as it was
const T_ROOF: int = 9    # the roof send (World's data/biomes/roof.json, off on main): this seat's last roof send, its live tick plus 1; 0 none (the ration)
const T_RNEAR: int = 10  # each seat its own: its nearest house in roof reach, its building index plus 1, signed by the side of the seat it stands on (+ ahead in x, - behind); 0 none; read every roof.fold.everyTicks (the fold and its lean down)
const T_RPLACE: int = 11 # every seat alike: the start town's place id, plus 1; 0 no town, and the lean never acts
const T_RX: int = 12     # every seat alike: World's start spot by the town, whole units, plus 1
const T_RHOUSE: int = 13 # every seat alike: the start town's houses standing (within roof reach of the start spot), read every roof.fold.everyTicks (the town's ration)
const T_RN: int = 14     # the block's size with the roof send on (the hold's slots inside it stay 0 with the hold off)
const T_SHOWN: int = 20  # the shown list (Game Design, rulings-2026-12-15.md section 5.1; with the tips or the rest swing's lens on), seat 0 only: the landmarks
                         # this run has shown, one bit a landmark (WorldLandmarks' id), 31 to a slot, SHOWN_SLOTS slots. Past the flurry's press ticks
                         # (P_F to P_KL, P_N), which the same seat holds for its lights: at 14 the two shared slots 16 to 19, and a light pressed
                         # with the lens or the tips on read the list's bits as its press ticks
const T_LENS: int = 25   # ... the landmarks in the lens behind the fight at the last sample, the same way (two samples running mark one shown)
const SHOWN_SLOTS: int = 5
const T_TIPB: int = 30   # a building tip waiting for its sent body's flight to end (rulings-2026-12-15.md section 2.1's note, 17 December), seat 0's
                         # only, with the list: the building's index plus 1, 0 none
const T_TIPF: int = 31   # ... the sent body's slot plus 1 (it follows the body into a flight slot; 0 for none, as horde_check stages it)
const T_TIPS: int = 32   # ... the sending seat plus 1
const T_TN: int = 33     # the block's size with the shown list on (the roof's, the hold's and the press ticks' slots inside it stay 0 with theirs off)
const T_GRACE: int = 33  # the down's grace (Game Design, rulings-2026-12-18.md section 8.2; horde.json down.lastGrace, off on main), each seat its own: the tick its last
                         # legs began, plus 1; 0 while it isn't on them
const T_GN: int = 34     # the block's size with the grace on (every slot before it stays 0 with its own switch off)
const T_KDIR: int = 34   # the knock (rulings-2026-12-20.md section 3; horde.json knock, off on main), each seat its own: the blow in hand's right-stick direction plus 1, 0 a face press
const T_KBUF: int = 35   # ... and the kept press's, until it is thrown
const T_KN: int = 36     # the block's size with the knock on
const T_JP: int = 36     # the juggle (section 2; S.jugOn, off on main), on a pack body, sized only once written: seat s's last piece thrown at it at 36 + 2s, the one before at 37 + 2s (the piece's hash plus 1; 0 none)
const T_JS: int = 40     # ... its last send's tick plus 1
const T_JH: int = 41     # ... catches since its juggle began (or began again, at a ground hop)
const T_J0: int = 42     # ... the tick its juggle began plus 1 (the cap's clock)
const T_JR: int = 43     # ... 1 when its last send rose
const T_JG: int = 44     # ... its ground window's end, tick plus 1; 0 none open
const T_JGB: int = 45    # ... blows in the ground window
const T_JW: int = 46     # ... ground windows it has had
const T_JSB: int = 47    # ... its slam: the slamming seat plus 1, and 8 x (1 for B, 2 for the down strike); 0 none
const T_JOK: int = 48    # ... 1 while a blow can reach it (kept each tick)
const T_JA: int = 49     # ... the seat whose blow last met it, plus 1 (UI's hint; down's energy)
const T_JC: int = 50     # ... its slam's claim: the seat whose press said "slam", plus 1; 0 none (the press is kept: _claimTick)
const T_JCT: int = 51    # ... the claim's tick plus 1
const T_PP: int = 52     # on a seat: the piece its blow in hand drew at the press, 1 + pool's low three bits + 8 x its index + 1024 x the pool's rest (pieceBy); 0 none
const T_OP: int = 240    # on a seat, for its blow in hand (the body is T_JB's): 1, pressed at a body open to it then (juggle.pressKeeps); 2, at one its own beam broke open (beams.after)
const T_BB: int = 241    # on a pack body: the seat whose beam broke it open, plus 1, until it lies on the ground (beams.after); 0 none
const T_JB: int = 53     # on a seat: the broken body its blow in hand was pressed at, plus 1 (the blow keeps it, as a kept target's does); 0 none
const T_JN: int = 54
const T_CH: int = 54     # on a seat (section 5, charge.enabled): its hold's start, the live tick plus 1; 0 none
const T_CK: int = 55     # ... 1 the right stick's strike, 2 B
const T_CD: int = 56     # ... the stick's direction at the press, plus 1
const T_CL: int = 57     # ... the blow in hand's level plus 1: set at the release, read and cleared at its contact
const T_CS: int = 62     # ... the light hits its charge has shrugged off since the hold began (charge.shrugsLight), or with spoils on the live tick a small blow last set a hold back, plus 1; past the broken bodies' slots, so it is sized only once written
const T_GB: int = 230    # on a seat (spoils): its guard is down until this tick, asked for or not; 0 not. Past every other slot, with room left for DirSwarm's, which begin at 180, and sized only once written
const T_DG: int = 231    # ... and what its clean dodge still covers: every pack blow that lands before this tick; 0 nothing
const T_CN: int = 58
const T_JY: int = 58     # on a broken body (section 2's ceiling): where it broke or last touched the ground, its height in whole units
const T_JL: int = 59     # ... its landings seen so far (SimJuggle's lands), so a new one moves the ceiling's base
const T_JSP: int = 60    # ... a set piece in flight (rulings-2026-12-21 section 2): its launch's flightHits at the plan, plus 1; 0 none
const T_JSR: int = 61    # ... the building a ROOF SMASH was planned at, plus 1 (0: not a roof smash)
const T_YN: int = 62
const T_GROUND: int = 156  # on a pack body (knock): the step of a slide that follows the ground, 1/256 units with the way's sign; 0 none
const T_SIDE: int = 155  # on a pack body (play.clearCircle): the side of its player it circles on, (the next live tick) x 4 + 2 on the circle's way up + 1 on the side ahead in x; sized only once written
const T_TW: int = 80     # (a fight's, not the pack's: DirStick's throw) the tick a throw sent this fighter, plus 1, until the first tick up and in control again; 0 none. Sized only with the throw on
const T_UX: int = 81     # ... where that fighter stood as the stick was last let go: its strip x in whole units, plus 1; 0 none waiting to land. A full hold toward only (DirStick._throwLetGo)
const T_US: int = 82     # ... 1 when the rival was on the ground at that moment (DirStick._grounded)
const T_TL: int = 83     # ... the flight a throw sent this fighter on: its launchN, plus 1; 0 none yet; -1 over, another blow took it on its way (DirStick.lineHeld). Written only with swing.json throwHold on
const H_AT: int = 112    # on a seat (section 2b, blow.held; 84 to 111 are parked work's, 119 to 130 DirFinish's): the tick its flurry's last blow landed, plus 1; 0 while its press's own blow is still to land
const H_N: int = 113     # ... the blows it has thrown: 0 no flurry, 1 the press's own, 2 on the flurry's
const H_K: int = 114     # ... the body it stays on, plus 1 (it follows the body into a flight slot: _carryRefs). All three sized only once written: with the switch on
const T_HF: int = 96     # (84 to 95 are DirThrower's) (DirHands, a fight's) on a body that skids with LT down: its launchN plus 1, while no blow may land on it; below 0 the same, leaving the ground; 0 none. Sized only with handsOff on
const T_HC: int = 97     # ... the live tick control came back to it, plus 1; 0 not yet; below 0, the live tick LT came up, plus 1 (letGoGap, fallGap)
const T_HD: int = 98     # ... 1 from that tick to its next send, 2 once it has tapped a dodge since
const T_HR: int = 99     # ... on the chaser: 1 while it rides with the body, then one more each tick it comes down beside it; 0 neither; -1 closing in since they fell
const T_HX: int = 100     # ... on the chaser, with ride.waitAtStop: where the body will stop, its strip x in whole units, plus 1; 0 not read yet
const T_BS: int = 101    # (DirBlast, a fight's) on a body in a skid: its launchN plus 1, from the first touch until it has control; 0 none. Sized only with blast.barrage.notInSkid on
const PIECE_POOLS: Array = ["brawl.juggle.air", "brawl.juggle.ground", "brawl.slam", "brawl.slam.down", "brawl.finish.up", "brawl.finish.across", "brawl.finish.turned", "brawl.last.up", "brawl.last.across", "brawl.last.down", "brawl.last.past", "brawl.last.up.after"]   # (from the fifth: section 2a's, DirFinish.pool; the last five DirFinish.lastPool)
const CLAIM_TICKS: int = 300   # a claim's safety only: its blow's contact is fixed at the press (a lunge's wind-up and flight, under 200 ticks)

static var holdBlind: bool = false   # tests only: letting go doesn't end the flight (horde_check T16's negative control)


static func targetOn() -> bool:
	return bool(_tc().get("enabled", false))


## Auto-target off (Game Design, rulings-2026-12-19.md section 8.4): the player's own setting (SimIntent.targetManual, the stick clicks'
## layout). The game never picks a target for them: a fall leaves them nobody, said, and a press with no target takes only the enemy pointed at,
## or swings at the air and turns them (a hold of it then takes the enemy faced and flies). Pointing, the clicks and the hold's take still pick,
## each being the player's own act. Read with the kept target on; the computer never sets it.
static func manual(A) -> bool:
	return A != null and A.input != null and A.input.targetManual


static func _tc() -> Dictionary:
	return DirInterrupt.data().get("target", {})


## Hold to go's own switch (target.hold.enabled), under the kept target's.
static func holdOn() -> bool:
	return targetOn() and bool(_hc().get("enabled", false))


static func _hc() -> Dictionary:
	return _tc().get("hold", {})


## The roof send (Game Design's rulings 2026-12-11 sections 1, 1b, 4 and 5; World's WorldBrunt.roofCandidates, aimDown and roofStart): one switch, World's
## data/biomes/roof.json. The horde's side: a seat's felling send may go down into a roof (DirLaunch, ROOF SMASH), aimed and flown at roof.forceMul
## of the fall's force, one every roof.rationTicks a seat (roof.town.rationTicks while the start town is down to fewer than roof.town.minHouses before
## wave roof.town.beforeWave: the town comes first); the run's start town is read for that and for the feed (Simulation moves the seats there in match
## setup); and the fold: while a seat has a house in roof reach, roof.fold.places of every three pack places sit on the side of it facing the nearest
## house, arriving from there and circling there. The player is never moved, walled or pulled.
static func roofOn() -> bool:
	return WorldBrunt.roofOn()


static var roofWhyForTests: bool = false   # tests and reads only: a closed ration's fall still reads why it would have had no offer (DirLaunch.roofDry), and every seat's felling send is logged
static var roofWhyLog: Array = []          # [the run's tick, seat, body, the first reason it had no offer or "offered", the send chosen, a roof send's house (DirLaunch.roofLast)], with roofWhyForTests


static func _rc() -> Dictionary:
	return _c().get("roof", {"bonus": 0.0, "rationTicks": 180, "forceMul": 1.0, "town": {"minHouses": 3, "beforeWave": 6, "rationTicks": 180}, "fold": {"places": 0, "everyTicks": 10, "leanAboveBh": 6.0, "leanDownBh": 2.0, "floorBh": 3.0}})


static func _roofReady(S: SimState, A) -> bool:
	var t: int = _tg(A, T_ROOF)
	var tc: Dictionary = _rc().town
	var low: bool = _tg(A, T_RPLACE) != 0 and _tg(A, T_RHOUSE) < int(tc.minHouses) and S.horde.wave < int(tc.beforeWave)   # the town comes first: back to the longer ration
	return t == 0 or S.tick - (t - 1) >= int(tc.rationTicks if low else _rc().rationTicks)


## The seats in the fight (not away), in seat order.
static func _seatsIn(S: SimState) -> Array:
	var out: Array = []
	for s in range(SimHorde.seats):
		if not S.fighters[s].out:
			out.append(S.fighters[s])
	return out


## The roof's per-seat marks every seat keeps alike (the town, its spot, the houses standing): set on each seat.
static func _rsAll(S: SimState, k: int, v: int) -> void:
	for s in range(SimHorde.seats):
		_ts(S.fighters[s], k, v)


## The start (section 1c): World's pick of a spot by the town with the most houses in roof reach, from the first seat in the fight. Simulation's match
## setup has already moved the seats there (SimHorde.start), so the pick from the first seat is the spot it stands on. The town's place, World's spot
## and the town's houses standing are kept on every seat. Said in the feed.
static func _roofStart(S: SimState) -> void:
	var ins: Array = _seatsIn(S)
	if ins.is_empty():
		return
	var p: Dictionary = WorldBrunt.roofStart(S, ins[0].x)
	if not bool(p.ok) or int(p.place) < 0:
		SimEvents.feed(S, "PILE-ON START", "no town with roofs in reach")
		return
	_rsAll(S, T_RPLACE, int(p.place) + 1)
	_rsAll(S, T_RX, int(round(float(p.x))) + 1)
	var n: int = _townHouses(S, int(p.place), float(p.x))
	_rsAll(S, T_RHOUSE, n)
	SimEvents.feed(S, "PILE-ON START", "by a town: " + str(int(p.houses)) + " houses with a roof send in reach, " + str(n) + " standing near the spot, " + str(int(round(absf(SimWrap.sdx(ins[0].x, float(p.x)))))) + " units off")


## The start town's houses standing: roof targets within World's roof reach (roof.json reachBh) of the start spot, whatever their place (Game Design's
## rulings 2026-12-11 section 1c (4): the roof send's supply; the whole place would hide a town gone round the spot).
static func _townHouses(S: SimState, _place: int, x: float) -> int:
	var reach: float = float(WorldBrunt.roofCfg().reachBh) * DirBands.BH
	var n: int = 0
	for bi in WorldStructures.near(S, x, reach + 800.0):
		var b = S.buildings[bi]
		if WorldBrunt.roofTarget(b) and maxf(0.0, absf(SimWrap.sdx(x, b.x)) - WorldBrunt.widthX(b) * 0.5) <= reach:
			n += 1
	return n


## Every roof.fold.everyTicks: each seat in the fight, its nearest house in roof reach (World's roofCandidates from the seat: inside reach and below it;
## asked without a sender, so World's box doesn't hide a town deep below, which the lean down is there to come down to), or none; and the start town's
## houses standing.
static func _roofRead(S: SimState) -> void:
	if S.tick % int(_rc().fold.everyTicks) != 0:
		return
	for P in _seatsIn(S):
		var c: Array = WorldBrunt.roofCandidates(S, P)   # nearest first
		var bi: int = -1 if c.is_empty() else int(c[0])
		_ts(P, T_RNEAR, 0 if bi < 0 else (bi + 1) * (1 if SimWrap.sdx(P.x, S.buildings[bi].x) >= 0.0 else -1))
	var ins: Array = _seatsIn(S)
	if not ins.is_empty() and _tg(ins[0], T_RPLACE) != 0:
		_rsAll(S, T_RHOUSE, _townHouses(S, _tg(ins[0], T_RPLACE) - 1, float(_tg(ins[0], T_RX) - 1)))


## The fold's side for pack place k at seat P: +1 or -1 toward P's nearest house in roof reach, for roof.fold.places of every three places; 0 for the
## rest, and for every place when the fold is off (the switch, no house in reach). Read from P's own mark.
static func _foldSide(S: SimState, P, k: int) -> float:
	if not roofOn() or P == null or P.hd == null or P.hd.kind != 0 or (k - SimHorde.seats) % SimHorde.places >= int(_rc().fold.places):
		return 0.0
	return float(signi(_tg(P, T_RNEAR)))


## The fold's lean down (Game Design's rulings 2026-12-11 section 8b): while seat P has a house in roof reach and its chest is more than
## roof.fold.leanAboveBh above that house's roof, the roof's top (else NAN). Read from P's mark and the house as it stands now.
static func _leanRoof(S: SimState, P) -> float:
	var n: int = _tg(P, T_RNEAR)
	if not roofOn() or n == 0:
		return NAN
	var top: float = _roofTop(S, P)
	SimShots._ensure()
	return top if (P.y + SimShots.chest) - top > float(_rc().fold.leanAboveBh) * DirBands.BH else NAN


## The top of seat P's nearest house in roof reach (T_RNEAR, which isn't 0).
static func _roofTop(S: SimState, P) -> float:
	var b = S.buildings[absi(_tg(P, T_RNEAR)) - 1]
	return WorldStructures.baseY(S, b) + WorldStructures.curH(b)


## Where a folded place circling seat P sits up and down (its feet), at its circle's phase ph: with the lean down on, level with P (its chest with
## P's chest) down to roof.fold.leanDownBh below, never above, and never lower than roof.fold.floorBh over the roof; else the circle as it was,
## crowdY above and below P. High up with the aimed finish on (section 2a, "How high the fight sits"; DirFinish.sink) every place's circle sinks, a
## leaning one's too, but none sits under P lower than floorBh over that house's roof. The player is never moved: only where the place steers.
static func _circleY(S: SimState, P, folded: bool, ph: float) -> float:
	var top: float = _leanRoof(S, P) if folded else NAN
	if is_nan(top):
		var sunk: float = DirFinish.sink(S, P)
		var c: float = P.y + _crowdY() * SimDetMath.cos(ph) - sunk
		if sunk > 0.0 and c < P.y and roofOn() and _tg(P, T_RNEAR) != 0:
			c = minf(P.y, maxf(c, _roofTop(S, P) + float(_rc().fold.floorBh) * DirBands.BH))
		return c
	var fl: Dictionary = _rc().fold
	var down: float = maxf(float(fl.leanDownBh) * DirBands.BH, 2.0 * DirFinish.sink(S, P))
	var y: float = P.y - down * 0.5 * (1.0 - SimDetMath.cos(ph))
	return minf(P.y, maxf(y, top + float(fl.floorBh) * DirBands.BH))


static var _at_tb: int = -1
static func _tb() -> int:
	if _at_tb < 0:
		_at_tb = DirBands._sb() + DirBands.SN_N
	return _at_tb   # after the shot dodge's nine (DirBands), the chain's last block


static func _tg(f, k: int) -> int:
	var i: int = _tb() + k
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _ts(f, k: int, v: int) -> void:
	DirPlane._size(f)
	var n: int = (T_KN if knockOn() else (T_GN if graceOn() else (T_TN if DirSwing.showOn() else (T_RN if roofOn() else (T_HN if holdOn() else T_N)))))
	if f.act.dirI.size() < _tb() + maxi(n, k + 1):
		f.act.dirI.resize(_tb() + maxi(n, k + 1))   # (a slot past every switch's block, the juggle's, is sized when first written: only with its switch on)
	f.act.dirI[_tb() + k] = v


## The shown list (section 5.1): true once landmark `id` has been shown this run (its keeper's T_SHOWN bits; an id past the slots is never marked).
static func shown(S: SimState, id: int) -> bool:
	return _bit(S, T_SHOWN, id)


static func setShown(S: SimState, id: int) -> void:
	if not shown(S, id):
		_setBit(S, T_SHOWN, id, true)


## ... in the lens at the last sample.
static func lensLast(S: SimState, id: int) -> bool:
	return _bit(S, T_LENS, id)


## ... the lens's set for the next sample: `ids` in it, every other cleared.
static func setLensLast(S: SimState, ids: Array) -> void:
	for k in range(SHOWN_SLOTS):
		var w: int = 0
		for id in ids:
			if int(id) / 31 == k:
				w |= 1 << (int(id) % 31)
		if _tg(_keeper(S), T_LENS + k) != w:
			_ts(_keeper(S), T_LENS + k, w)


static func _bit(S: SimState, base: int, id: int) -> bool:
	return id >= 0 and id / 31 < SHOWN_SLOTS and (_tg(_keeper(S), base + id / 31) >> (id % 31)) & 1 == 1


static func _setBit(S: SimState, base: int, id: int, on: bool) -> void:
	if id < 0 or id / 31 >= SHOWN_SLOTS:
		return
	var K = _keeper(S)
	var w: int = _tg(K, base + id / 31)
	_ts(K, base + id / 31, (w | (1 << (id % 31))) if on else (w & ~(1 << (id % 31))))


## Whose slots keep the run's shown list: the run's first seat (KEEPER_SEAT), in the fight or away. It's the run's list, not a player's, so
## it stays with that seat whoever plays it and however many seats the run has.
const KEEPER_SEAT: int = 0


## The waiting building tip (section 2.1's note): [building, sent body's slot, sending seat], each -1 for none; [] when none waits.
static func tipWaiting(S: SimState) -> Array:
	var K = _keeper(S)
	var b: int = _tg(K, T_TIPB)
	return [] if b == 0 else [b - 1, _tg(K, T_TIPF) - 1, _tg(K, T_TIPS) - 1]


## A building tip waits (one at a time), or with b -1 none does.
static func setTipWait(S: SimState, b: int, body: int, seat: int) -> void:
	var K = _keeper(S)
	for kv in [[T_TIPB, b + 1], [T_TIPF, body + 1 if b >= 0 else 0], [T_TIPS, seat + 1 if b >= 0 else 0]]:
		if _tg(K, int(kv[0])) != int(kv[1]):
			_ts(K, int(kv[0]), int(kv[1]))


## A carry moved the sent body from place k to flight slot j: a building tip waiting for it follows it.
## A broken body carried into a flight slot (the juggle on): the seats' own slot numbers for it follow it, as SimHorde._swap moves the
## marks, the shots and the events. The hold's target (T_HT), the blow's body (T_BLOW, the juggle press's T_JB) and the kept flick (T_FLICK):
## a hold or a blow at it goes on at the same enemy, now juggled (the hold flies at it, and its blow joins the juggle). Before this, the hold
## read the carry as its target changing and stopped short: a hold that went nowhere (the trial rows, 20 December).
static func _carryRefs(S: SimState, k: int, j: int) -> void:
	if not S.jugOn:
		return
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		for slot in [T_HT, T_BLOW, T_FLICK, T_JB, DirFinish.F_HB, H_K, DirOpenHand.G_TO]:
			var v: int = _tg(Q, slot)
			if v == k + 1:
				_ts(Q, slot, j + 1)
			elif v == j + 1:
				_ts(Q, slot, k + 1)   # (a swap: whatever was in the flight slot takes the place's number)


static func tipCarried(S: SimState, k: int, j: int) -> void:
	var w: Array = tipWaiting(S)
	if not w.is_empty() and int(w[1]) == k:
		setTipWait(S, int(w[0]), j, int(w[2]))


static func _keeper(S: SimState):
	return S.fighters[KEEPER_SEAT]


## True while the seat has a target (its mark), not nobody.
static func hasTarget(f) -> bool:
	return _tg(f, T_ON) == 1


static func _gone(M) -> bool:
	return M.out or M.hd.phase == 6 or (M.hd.phase == 8 and _tg(M, T_JOK) == 0)


## Body B has gone down or is on its way (a kept press after its blow steps on from it, _next): away, sent, or a broken body being slammed. A
## broken body between its hit windows isn't: it's kept (_keptBroken), and the kept press goes at it.
static func _downward(B) -> bool:
	if not _gone(B):
		return false
	if not broken(B) or _tg(B, T_JSP) != 0:
		return true   # (a set piece in flight: the kept press steps on from it, as from a body that's down)
	return B.jug != null and (int(B.jug.phase) == SimJuggle.SLAM or int(B.jug.phase) == SimJuggle.SLAMMED or DirFinish.held(B))


## The seat's target is a broken body between its hit windows (_gone, not yet down): kept, by _hold and by a press's order (_choose), until
## it's down; a press in reach goes at it.
static func _keptBroken(S: SimState, A) -> bool:
	var M = S.fighters[S.horde.mark[S.fighters.find(A)]] if hasTarget(A) else null
	return M != null and _kept(M) and not (_tg(M, T_JSB) != 0 and DirFinish.on(S))   # (section 2a: a body being spiked takes no press: it goes to the next)


## Broken, and not a set piece in flight (rulings-2026-12-21 section 2, point 1): a body a press or a hold may stay with. While its smash flies,
## a press goes where it would with no body there.
static func _kept(M) -> bool:
	return broken(M) and _tg(M, T_JSP) == 0


## The planner's set pieces (rulings-2026-12-21 section 2, point 1; launch.json setPieces): sent by a break, no catch window until they arrive.
## UPPERCUT and DRIVE DOWN (the ruling's SLAM DOWN) keep the first catch.
static func setPieces() -> Array:
	return DirLaunch.data().get("setPieces", [])


static var turnsForTests: bool = false   # tests only: a press whose target is a smash on its way turns to the nearest body, as before 28 December (horde_check T13's control)
static var setPieceBlind: bool = false   # tests only: a smash is caught as any launch, as before the ruling (set_piece_check's negative control)


## Body M's set piece is still flying: its launch hasn't ended, and it has met no building and no ground yet, or it's still going into or through
## a building it broke into (a crash through opens the window out the far side, not at the near wall or the roof line). Held at a face or
## lodged (an embed), bounced off a face or the ground, skidding, stopped or landed, it has arrived.
static func _setPieceFlies(S: SimState, M) -> bool:
	var sp: int = _tg(M, T_JSP)
	if sp == 0 or M.out or M.state != "launched":
		return false
	if M.interior != null or (M.wallZ <= 0 and M.stunTicks <= 0 and (_insideBuilding(S, M) or _roofFalls(S, M))):
		return true
	return M.flightHits <= sp - 1 and M.jContacts == 0 and M.slide == 0.0


## A roof smash that has broken the roof is still on its way down into that house: over its footprint and falling (the punch lowers the
## house under it, so for some ticks it's above what still stands).
static func _roofFalls(S: SimState, M) -> bool:
	var k: int = _tg(M, T_JSR) - 1
	if k < 0 or not S.buildings[k].alive or M.vy >= 0.0:
		return false
	var b = S.buildings[k]
	var body: Array = WorldLanes.body()
	SimBox.local(b, M.x, M.z)
	return absf(SimBox.u) < b.w * 0.5 + float(body[0]) and absf(SimBox.v) < b.d * 0.5 + float(body[2]) and M.y >= WorldStructures.baseY(S, b) - 1.0


## f's body is in a standing building (its footprint as drawn, SimBox, widened by the body World's sweep flies), between its foot and its
## top, or on its way in: at the roof line and below it next tick, or at a face (where the meeting puts a body that goes through) and flying
## towards the middle. A body at a face and flying away, a bounce's, is out of it.
static func _insideBuilding(S: SimState, f) -> bool:
	var body: Array = WorldLanes.body()
	for bi in WorldStructures.along(S, f.x, f.x, float(body[0]) + 64.0):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, f.z, float(body[0]), float(body[2]) + 1.0):
			continue
		var at: float = SimWrap.sdx(b.x, f.x)
		var lo: float = SimBox.lo
		var hi: float = SimBox.hi
		if at < lo - 1.0 or at > hi + 1.0:
			continue
		var foot: float = WorldStructures.baseY(S, b)
		var top: float = foot + WorldStructures.curH(b)
		if f.y < foot - 1.0:
			continue
		if at > lo + 1.0 and at < hi - 1.0:
			if f.y < top or f.y + f.vy * SimConst.DT < top:
				return true
		elif f.y < top and f.vx * ((lo + hi) * 0.5 - at) > 0.0:
			return true
	return false


## The seat has a target and it is in the fight.
static func _live(S: SimState, A) -> bool:
	return hasTarget(A) and not _gone(S.fighters[S.horde.mark[S.fighters.find(A)]])


## The body the seat's blow in hand goes at: the one it was thrown at (the kept target), else the mark.
static func _blowBody(S: SimState, A):
	if S.jugOn and _tg(A, T_JB) > 0:
		return S.fighters[_tg(A, T_JB) - 1]   # a blow pressed at a broken body keeps it: its piece and its slam were drawn for that body
	if targetOn() and _tg(A, T_BLOW) > 0:
		return S.fighters[_tg(A, T_BLOW) - 1]
	return DirBrawl.rivalOf(S, A)


## The seat's target becomes body k, or nobody (k < 0), said once when it changes: cue horde_target, text why, source "keys|had|own": the new
## target's keys ("" for nobody); had, 1 when the seat had a target before (a change from nobody is the swing's to carry); own, 1 for a fall
## this player's own blow or shot made (the knock-out carries it). For sound and rumble (the stand-in's target-feel-spec.md); a view field.
## Nobody leaves the mark where it is (whom the fighter faces); _marks moves it on once that body has gone.
static func _setTarget(S: SimState, A, k: int, why: String, own: bool = false) -> void:
	var s: int = S.fighters.find(A)
	var was: int = S.horde.mark[s] if hasTarget(A) else -1
	if k >= 0:
		S.horde.mark[s] = k
	_ts(A, T_ON, 1 if k >= 0 else 0)
	_ts(A, T_MID, 1 if (why == "point" or why == "press") and A.hd.at != 0 else 0)   # chosen by the player's own press during a blow, or not
	if k != was and holdOn():
		_ts(A, T_GAP, 0)   # a new target's gap is unknown until the next live tick
	if k != was:
		SimFx.cue(S, A, "horde_target", why, (String(S.fighters[k].keys) if k >= 0 else "") + ("|1" if was >= 0 else "|0") + ("|1" if own else "|0"))


## Section 4's order at a press: (1) pointed, (2) kept, (3) near, (4) in front, (5) nobody. (sx, sy) is the stick's line (+y up): the left stick's
## for a face button or a shot, the right stick's for a right-stick strike (`right`). Returns the body the press goes at, or -1: a swing at the
## air. A target past the reach is kept, but an enemy within target.tradeBh comes first (Game Design, 2026-12-09); with nobody, the fighter
## turns to the nearest body anywhere, or, with hold to go on and the stick pushed, to the body it points at out to the leash.
static func _choose(S: SimState, A, reach: float, sx: float, sy: float, right: bool) -> int:
	var c: Dictionary = _tc()
	var s: int = S.fighters.find(A)
	var t: int = S.horde.mark[s] if _live(S, A) or _keptBroken(S, A) else -1   # (a broken target between its hit windows is kept, as _hold keeps it)
	var T = S.fighters[t] if t >= 0 else null
	var dT: float = DirBands.dist(A, T) if T != null else INF
	var p: int = _pointPick(S, A, reach, sx, sy, right)
	if p >= 0:
		_setTarget(S, A, p, "point")
		return p
	if T != null:
		if dT <= _reachTo(S, A, T, reach):
			return t   # (2) kept
		var e: int = -1 if manual(A) else _near(S, A, float(c.tradeBh) * DirBands.BH, true, t)   # past the reach: an enemy on you comes first, the one in front first, any side (auto-target off: not)
		if e >= 0:
			_setTarget(S, A, e, "press")
			return e
		return -1   # a swing at the air; the target is kept
	var n: int = -1
	if not manual(A):   # (auto-target off, section 8.4: neither; a swing at the air that turns the fighter, below)
		n = _near(S, A, float(c.nearBh) * DirBands.BH, true, -1)   # (3) near, the one in front first
		if n < 0:
			n = _near(S, A, reach, false, -1)   # (4) in front, within reach
	if n >= 0:
		_setTarget(S, A, n, "press")   # nobody to a target: the press took one
		return n
	if hasTarget(A) and not turnsForTests:
		return -1   # its target is a smash on its way, or fell this tick: a swing at the air, the target kept (rulings-2026-12-21 section 2, point 1). Turning to somebody here made them the target, unsaid
	var m: int = _nearestPack(S, A)
	if holdOn() and SimDetMath.hypot(sx, sy) > float(c.stickPast):
		var q: int = _pointed(S, A, float(c.leashBh) * DirBands.BH, sx, sy)[1]   # hold to go's far cone (Game Design, 2026-12-09): only a press that found nobody to hit; the hold then takes it
		if q >= 0:
			m = q
	if not _gone(S.fighters[m]):
		S.horde.mark[s] = m   # (5) nobody: a swing at the air, and the fighter turns to the nearest body anywhere (or the one pointed at, above)
	return -1


## Read only, for the view (Camera's w11-target-frame; the target spec's step 3): the body a face press (X, Y or B, the left stick as held now)
## would go at this tick, by _choose's order with no side effect; -1 for a swing at the air, the switch off, or the seat out. Never called by the
## sim, so nothing hashed reads it.
static func wouldPick(S: SimState, A) -> int:
	if not targetOn() or A == null or A.out:
		return -1
	var reach: float = lungeReach(S)
	var p: int = _pointPick(S, A, reach, A.heldMx, A.heldMy, false)
	if p >= 0:
		return p
	if _live(S, A) or _keptBroken(S, A):
		var t: int = S.horde.mark[S.fighters.find(A)]
		if DirBands.dist(A, S.fighters[t]) <= _reachTo(S, A, S.fighters[t], reach):
			return t
		return -1 if manual(A) else _near(S, A, float(_tc().tradeBh) * DirBands.BH, true, t)
	if manual(A):
		return -1
	var n: int = _near(S, A, float(_tc().nearBh) * DirBands.BH, true, -1)
	if n < 0:
		n = _near(S, A, reach, false, -1)
	return n


## A right-stick flick made while a blow is on its way: the body step 1 picks with its direction now (Game Design, 2026-12-09), or -1.
static func _flickPick(S: SimState, A) -> int:
	var d: int = int(A.input.rsDir) if A.input != null else 0
	var sx: float = -1.0 if d == SimStrikeRead.LEFT else (1.0 if d == SimStrikeRead.RIGHT else 0.0)
	var sy: float = 1.0 if d == SimStrikeRead.UP else (-1.0 if d == SimStrikeRead.DOWN else 0.0)
	return _pointPick(S, A, lungeReach(S), sx, sy, true)


## Step 1 alone, with no side effect: the body the stick picks other than the target (pushed past target.stickPast; the left stick not while
## trading; the near tie), or -1 (nothing pointed at, the cone empty, or the target kept).
static func _pointPick(S: SimState, A, reach: float, sx: float, sy: float, right: bool) -> int:
	var c: Dictionary = _tc()
	var t: int = S.horde.mark[S.fighters.find(A)] if _live(S, A) else -1
	var T = S.fighters[t] if t >= 0 else null
	var dT: float = DirBands.dist(A, T) if T != null else INF
	if SimDetMath.hypot(sx, sy) <= float(c.stickPast) or (not right and dT <= float(c.tradeBh) * DirBands.BH):
		return -1   # not pushed; or trading, where the left stick never re-picks
	var cone: Array = _pointed(S, A, reach, sx, sy)
	var p: int = cone[1]
	if p < 0 or p == t:
		return -1
	if dT > reach and DirBands.dist(A, S.fighters[p]) <= reach:
		return p   # (beams.after: one only the longer leap reaches never holds the stick back from one in reach of the ordinary leap)
	if T != null and dT <= _reachTo(S, A, T, reach) and _inCone(A, T, sx, sy) and _lineD(A, T, sx, sy) <= float(cone[0]) + float(c.tieBh) * DirBands.BH:
		return -1   # the target's near tie, first: a target in reach, in the cone, within tieBh of the best line is kept
	return p


## What the stick points at inside the cone (target.coneDeg either side), within reach, any direction. Among the bodies within target.tieBh of
## the best line (the line distance of the body nearest it), the nearest to the fighter: a farther body beats a nearer one only if it is more on
## the line by more than tieBh (Game Design, 2026-12-09). Returns [the best line distance, the body]; [INF, -1] when the cone is empty.
static func _pointed(S: SimState, A, reach: float, sx: float, sy: float) -> Array:
	var bd: float = INF
	for k in range(SimHorde.seats, _bodyEnd(S)):
		var M = S.fighters[k]
		if not _gone(M) and DirBands.dist(A, M) <= _reachTo(S, A, M, reach) and _inCone(A, M, sx, sy):
			bd = minf(bd, _lineD(A, M, sx, sy))
	if bd == INF:
		return [INF, -1]
	var band: float = bd + float(_tc().tieBh) * DirBands.BH
	var best: int = -1
	var bdist: float = INF
	for k in range(SimHorde.seats, _bodyEnd(S)):
		var M = S.fighters[k]
		var d: float = DirBands.dist(A, M)
		if _gone(M) or d > _reachTo(S, A, M, reach) or not _inCone(A, M, sx, sy) or _lineD(A, M, sx, sy) > band:
			continue
		if d < bdist:
			bdist = d
			best = k
	return [bd, best]


static func _inCone(A, M, sx: float, sy: float) -> bool:
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var dl: float = SimDetMath.hypot(dx, dy)
	var L: float = SimDetMath.hypot(sx, sy)
	if dl <= 1.0e-9 or L <= 1.0e-9:
		return false
	return dx * sx + dy * sy >= SimDetMath.cos(float(_tc().coneDeg) * SimMathx.PI / 180.0) * dl * L


## How far M is from the stick's line (INF behind the stick).
static func _lineD(A, M, sx: float, sy: float) -> float:
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var L: float = SimDetMath.hypot(sx, sy)
	if L <= 1.0e-9 or dx * sx + dy * sy <= 0.0:
		return INF
	return absf(dx * sy - dy * sx) / L


## The nearest body in the fight within r: with `any`, on either side, the one in front first; else in front only. Never body `skip`.
static func _near(S: SimState, A, r: float, any: bool, skip: int) -> int:
	var best: int = -1
	var bd: float = INF
	var bf: bool = false
	for k in range(SimHorde.seats, _bodyEnd(S)):
		var M = S.fighters[k]
		if k == skip or _gone(M):
			continue
		var d: float = DirBands.dist(A, M)
		var front: bool = SimWrap.sdx(A.x, M.x) * A.face >= 0.0
		if d > _reachTo(S, A, M, r) or (not any and not front):
			continue
		if (front and not bf) or (front == bf and d < bd):
			best = k
			bd = d
			bf = front
	return best


## Body k has fallen: each seat whose target it was takes the nearest body in front within target.nearBh, or nobody, said ("fall"). Never someone
## across the field. The seat whose blow felled it, with a press kept, is left to that press (_next: the string's 1.5 bh step).
static func _fallen(S: SimState, k: int, A) -> void:
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if Q.out or not hasTarget(Q) or S.horde.mark[q] != k or (Q == A and Q.hd.buf != 0):
			continue
		_setTarget(S, Q, -1 if manual(Q) else _near(S, Q, float(_tc().nearBh) * DirBands.BH, false, k), "fall", Q == A)   # (auto-target off: nobody, said)


## Once a live tick (_marks): past target.leashBh from its target, a seat has nobody; a target gone without a fall (a test's away) takes the fall's rule.
## With hold to go on, the leash drops a target only while the gap grows (Game Design, 2026-12-09): one taken past it is kept while the gap
## closes or holds.
static func _hold(S: SimState, P) -> void:
	if not hasTarget(P):
		return
	var k: int = S.horde.mark[S.fighters.find(P)]
	var M = S.fighters[k]
	if _gone(M) and not broken(M):   # (a broken body between its hit windows isn't gone: it stays the target until it's down, and its down's fall moves it on)
		_setTarget(S, P, -1 if manual(P) else _near(S, P, float(_tc().nearBh) * DirBands.BH, false, k), "fall")
		return
	var d: float = DirBands.dist(P, M)
	var grew: bool = true
	if holdOn():
		var g: int = int(d) + 1
		grew = _tg(P, T_GAP) > 0 and g > _tg(P, T_GAP)
		_ts(P, T_GAP, g)
	if d > float(_tc().leashBh) * DirBands.BH and grew:
		_setTarget(S, P, -1, "leash")


## Hold to go (the target spec's step 5; Game Design's rulings of 2026-12-07 and 2026-12-09; target.hold, off on main), once a live tick for a
## seat whose face press found nobody to hit (T_HOLD). Held hold.ticks from that press, it flies after the target the player had at the press;
## with nobody then, it first takes as the target the body the press turned the fighter to face, said (horde_target, "hold"). It starts only
## with nobody within target.tradeBh: an enemy on him takes the hold's blow instead. It eases in over hold.easeTicks to hold.speedMul of the
## fighter's flat-out flight (never more), one step a tick, made here in the director: the core steps fighters before the director, so a step
## made for the next tick would still move him on the tick he lets go. Between steps he is parked by a still rush, so no flight of his own adds
## to it. In reach the lunge of the held button, wind-up and all, takes over: one hold, one flight, one blow. Letting go, a dodge or a guard ends
## it at no cost, on its tick; so does a hit landing on him (hold.onHit "ends": Game Design, 2026-12-09), a change of target (a fall: he stops
## where he is, and it never moves to someone else), anything else taking him, a blow of his own, or a new press (a new choice: a mash never
## flies). Ended with the button still held, it is spent until let go. Each flight's start and stop is said with its cause (cue horde_hold,
## text go or stop, source the cause) and told in the debug feed.
static func _holdStep(S: SimState, A, dt: float) -> void:
	var p: int = _tg(A, T_HOLD) - 1
	if p < 0:
		return
	var i = A.input
	var held: bool = i != null and (i.lightHeld or i.heavyHeld or i.sigHeld)
	if _tg(A, T_GO) == 2:
		if not held:
			_holdClear(A)   # spent: over once the button is let go
		return
	var c: Dictionary = _hc()
	var go: bool = _tg(A, T_GO) == 1
	var k: int = _tg(A, T_HT) - 1
	var now: int = S.horde.mark[S.fighters.find(A)] if hasTarget(A) else -1
	var hit: bool = _breath(A) != _tg(A, T_HB)   # a blow or a shot landed on him since the press
	if not go and now < 0 and k >= 0 and (not _gone(S.fighters[k]) or broken(S.fighters[k])):   # (a juggled target between its hit windows let go by the leash is let go, not fallen)
		k = -1   # the leash let the target go while the hold counts: it carries on as a hold with nobody (it takes whom he faces), never one that goes nowhere
		_ts(A, T_HT, 0)
	var cause: String = ""
	var why: String = ""
	if not (held or holdBlind):
		cause = "letgo"
		why = "let go"
	elif i.dodge:
		cause = "dodge"
		why = "a dodge"
	elif i.guard or i.guardPress:
		cause = "guard"
		why = "a guard"
	elif hit and String(c.onHit) == "ends":
		cause = "hit"
		why = "a hit landed on him: it doesn't fly again until he lets go and presses again"
	elif A.state != "free" or A.stunTicks > 0:
		cause = "notfree"
		why = "he isn't free (" + String(A.state) + ")"
	elif A.hd.at != 0:
		cause = "blow"
		why = "a blow of his own started"
	elif now != k:
		cause = "fell" if k >= 0 and _gone(S.fighters[k]) else "target"
		why = (_who(S, k) + " fell: he stops where he is, and the flight never moves to someone else") if cause == "fell" else "his target changed"
	elif go and A.rush == null and not hit:
		cause = "taken"
		why = "something else took him"
	if cause != "":
		_holdEnd(S, A, cause, why, go)
		return
	if S.tick - p < int(c.ticks):
		return   # counting: until then it is the tap's swing at the air
	var reach: float = lungeReach(S)
	var w: int = 3 if i.sigHeld else (2 if i.heavyHeld else 1)   # the held button's weight now (a Simple layout's one button goes light, medium, heavy as it is held)
	if not go:
		var e: int = _near(S, A, float(_tc().tradeBh) * DirBands.BH, true, -1)
		if e >= 0:   # an enemy on him takes the hold's blow: the flight starts only with nobody within tradeBh
			if e != now:
				_setTarget(S, A, e, "press")
			_holdEnd(S, A, "onyou", _who(S, e) + " is on him (" + SimMathx.fixed(DirBands.dist(A, S.fighters[e]) / DirBands.BH, 1) + " bh): the hold's one blow goes to them, no flight", false)
			_throwAt(S, A, w, e, p, p)   # (pressed when the hold began)
			return
	var took: bool = false
	if k < 0:
		var m: int = S.horde.mark[S.fighters.find(A)]   # whom the press turned him to face (or, that body gone, whom he faces now)
		if m < SimHorde.seats or (_gone(S.fighters[m]) and not _kept(S.fighters[m])) or (broken(S.fighters[m]) and DirBands.dist(A, S.fighters[m]) > float(_tc().leashBh) * DirBands.BH):   # (a juggled body past the leash would be let go at once: the nearest in the fight instead)
			m = _nearestPack(S, A)   # ... gone with nobody on his facing side: the nearest body anywhere, as the press's own turn would take
		if _gone(S.fighters[m]) and not _kept(S.fighters[m]):
			_holdEnd(S, A, "nobody", "nobody in the fight to take", false)
			return
		_setTarget(S, A, m, "hold")
		k = m
		_ts(A, T_HT, k + 1)
		took = true
	var M = S.fighters[k]
	var d: float = DirBands.dist(A, M)
	reach = leapReach(S, A, M)
	if not go and d > reach:
		go = true
		_ts(A, T_GO, 1)
		SimFx.cue(S, A, "horde_hold", "go", "take" if took else "target")
		SimEvents.feed(S, A.name + " HOLDS TO GO", ("take" if took else "target") + ": after " + _who(S, k) + (", whom he turned to face, taken as his target" if took else ", his target") \
				+ ", " + SimMathx.fixed(d / DirBands.BH, 1) + " bh off, past the lunge's " + SimMathx.fixed(reach / DirBands.BH, 1) + ", held " + str(S.tick - p) \
				+ " ticks; easing to " + SimMathx.fixed(float(c.speedMul), 2) + " of his flat out over " + str(int(c.easeTicks)) + " ticks; letting go, a dodge, a guard or a hit stops it")
	if go and d > reach:
		_holdFly(S, A, M, dt, S.tick - p - int(c.ticks) + 1)
		d = DirBands.dist(A, M)
	if d <= reach:
		_holdEnd(S, A, "arrived", _who(S, k) + " in reach (" + SimMathx.fixed(d / DirBands.BH, 1) + " bh): the lunge of the held button takes over, wind-up and all; one hold, one blow", go)
		_throwAt(S, A, w, k, p, p)   # (pressed when the hold began)


## The fighter's last hit time (breathT: set by a blow or a shot that lands or is blocked) in 600ths of a second, for the hold's hit mark.
static func _breath(A) -> int:
	return int(round(A.breathT * 600.0))


## The flight's n-th step (from 1): straight at M, easing in over hold.easeTicks to hold.speedMul of flat out, held by the ground and the
## ceiling; then parked.
static func _holdFly(S: SimState, A, M, dt: float, n: int) -> void:
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var L: float = SimDetMath.hypot(dx, dy)
	if L > 0.0:
		var ease: int = int(_hc().easeTicks)
		var e: float = 1.0 if ease <= 1 else minf(1.0, float(n) / float(ease))
		var u: float = minf(SimShots.flatOut(S, A) * float(_hc().speedMul) * e * dt, L) / L
		var x: float = SimWrap.wrap(A.x + dx * u)
		A.x = x
		A.y = SimMathx.jclamp(A.y + dy * u, SimFighter.floorFor(S, A, x, A.z if S.depthOn else 0.0), SimConst.CEILING)
		A.face = SimDamage.jor(SimMathx.jsign(dx), A.face)
	A.vx = 0.0
	A.vy = 0.0
	var r := SimState.Rush.new()   # the park: a still rush where he is, so the next tick's own flight doesn't add to the hold's
	r.px = A.x
	r.py = A.y
	r.pz = A.z
	r.end = S.T + 3.0 * SimConst.DT
	A.rush = r


## The hold is over, at no cost: the park let go; a flight's stop said with its cause (cue horde_hold, "stop"); a flight's end, the arrival and
## an enemy on him told in the debug feed. With the button still held (and not a new press, or the seat gone), it is spent until let go.
static func _holdEnd(S: SimState, A, cause: String, why: String, flew: bool) -> void:
	if _tg(A, T_GO) == 1:
		if A.rush != null and A.rush.tgt == null:
			A.rush = null
		A.vx = 0.0
		A.vy = 0.0
	if flew:
		SimFx.cue(S, A, "horde_hold", "stop", cause)
	if flew or cause == "arrived" or cause == "onyou":
		SimEvents.feed(S, A.name + " HOLD ENDS", cause + ": " + why + ", " + str(maxi(0, S.tick - (_tg(A, T_HOLD) - 1) - int(_hc().ticks))) + " ticks after it could fly")
	var i = A.input
	if i != null and (i.lightHeld or i.heavyHeld or i.sigHeld) and not (cause in ["letgo", "press", "down", "left"]):
		_ts(A, T_GO, 2)
		return
	_holdClear(A)


static func _holdClear(A) -> void:
	_ts(A, T_HOLD, 0)
	_ts(A, T_HT, 0)
	_ts(A, T_GO, 0)
	_ts(A, T_HB, 0)


static func _who(S: SimState, k: int) -> String:
	return String(S.fighters[k].name) + " (" + String(S.fighters[k].keys) + ")"


# ---- Game Design's rulings-2026-12-20.md section 2b (26 December 2026): a held X is the flurry; horde.json blow.held, off on main -----------------
# Keep X down as its blow lands and more blows follow at that same enemy, at one on one's pace (interrupts.json brawl.burst, timing.json
# read.burstStart), each worth little: mashing always breaks an enemy sooner. They are the director's blows, not presses, and never a finish.

static var _heldForce: int = -1   # tools: -1 the data's switch (horde.json blow.held.enabled), 0 off, 1 on


static func heldOn() -> bool:
	return bool(_c().blow.get("held", {}).get("enabled", false)) if _heldForce < 0 else _heldForce == 1


static func setHeldForce(v: int) -> void:
	_heldForce = v


## The number of the flurry's blow seat A has on its way (2 on; the press's own was the first), 0 for any other blow or none. For the views: a
## flurry's blow has no horde_blow "start" (cue burst "start" and "end" say the run, as one on one).
static func heldBlow(A) -> int:
	var n: int = _tg(A, H_N)
	return n if n >= 2 and A.hd != null and A.hd.at != 0 else 0


## The ticks from the landing before it to the landing of the flurry's blow n (2 on): one on one's burst, then its floor pace; 0, no more blows.
static func heldGap(n: int) -> int:
	var b: Dictionary = DirBrawl.cfg()
	var lands: Array = b.burst.lands
	if n == 2:
		return maxi(int(lands[0]) - int(b.light.contactTicks), SimInputData.ti(["read", "burstStart"], 16))
	return int(lands[n - 2]) - int(lands[n - 3]) if n - 2 < lands.size() else int(b.burst.floorGap)


## What the flurry's blow n is worth, as a share of a tap: the first two whole, then held.rate for each tick of the gap before it.
static func heldWorth(n: int) -> float:
	return 1.0 if n <= 2 else float(_c().blow.held.rate) * float(heldGap(n))


## A press by seat A: a flurry stops for it, and its blow on the way with it ("that press goes first"). x: the press is a face X, so while it stays
## down it may begin one, once its own blow has landed (or the one a held fly-in arrives with).
static func _heldPress(S: SimState, A, x: bool) -> void:
	if _tg(A, H_N) != 0:
		_heldOff(A)
		_heldEnd(S, A, "press")
	if x and A.state == "free" and A.input != null and A.input.lightHeld:
		_ts(A, H_N, 1)


## The flurry's blow on its way is called off, at no cost: nothing lands.
static func _heldOff(A) -> void:
	if heldBlow(A) == 0:
		return
	A.hd.at = 0
	A.hd.t = 0
	A.rush = null
	for slot in [T_PP, T_JB, T_OP]:
		if _tg(A, slot) != 0:
			_ts(A, slot, 0)


## Something else than X pressed this tick, or RB or LB down: it goes first. (The attacks come through _heldPress, before this.)
static func _heldOther(A) -> bool:
	var i = A.input
	return A.act.mode == 1 or i.dodge or i.guard or i.guardPress or i.context or i.powerPress or i.rsStart or i.rsHeld or i.transform or i.special != 0 or i.taunt != 0


## Once a live tick for a seat with a flurry begun or waiting to (H_N): its end, or its next blow. Let go, the blow on its way still lands.
static func _heldStep(S: SimState, A) -> void:
	var n: int = _tg(A, H_N)
	var coming: bool = heldBlow(A) != 0
	if A.input == null or not A.input.lightHeld:
		if not coming:
			_heldEnd(S, A, "letgo")
		return
	if _heldOther(A) or A.state != "free" or A.stunTicks > 0:
		var why: String = "press" if _heldOther(A) else "notfree"
		_heldOff(A)
		_heldEnd(S, A, why)
		return
	if coming or _tg(A, H_AT) == 0:
		return   # its blow is on its way, or its press's own is still to land
	var k: int = _tg(A, H_K) - 1
	var M = S.fighters[k]
	var s: int = S.fighters.find(A)
	if _gone(M) or (targetOn() and S.horde.mark[s] != k):
		_heldEnd(S, A, "gone")   # it never moves on to someone else
		return
	var gap: int = heldGap(n + 1)
	if gap <= 0:
		_heldEnd(S, A, "spent")
		return
	var lead: int = _lead(1)
	if S.tick < _tg(A, H_AT) - 1 + gap - lead:
		return
	if broken(M) and (_slams(S, M, 1, 0, s, S.tick + lead) or (not _onGround(M) and _capped(S, M, S.tick + lead))):
		_heldEnd(S, A, "cap")   # a held X never throws the finish: the body falls, and the next press finishes it where it's aimed
		return
	if DirBands.dist(A, M) > float(_c().blow.held.reachBh) * DirBands.BH:
		_heldEnd(S, A, "reach")   # it steps in that far, and never lunges
		return
	_heldThrow(S, A, M, k, n + 1)


## The flurry's blow n at body k: a tap's step in and contact, with no press of its own (no horde_blow "start").
static func _heldThrow(S: SimState, A, M, k: int, n: int) -> void:
	var h = A.hd
	_ts(A, H_N, n)
	if n == 2:
		SimFx.cue(S, A, "burst", "start", "x")   # as one on one's: n, the tick its next blow lands
		S.out.fx[S.out.fx.size() - 1].n = S.tick + _lead(1)
		SimEvents.feed(S, A.name + " FLURRY", "X still down " + str(S.tick - (_tg(A, H_AT) - 1)) + " ticks after its blow landed: quick blows at " + _who(S, k) + " until they let go")
	if _tg(A, T_CL) != 0:
		_ts(A, T_CL, 0)
	_pressed(A, S.tick, S.tick)   # (a tap's: a grunt's half for quick lights counts from here)
	if targetOn():
		_ts(A, T_BLOW, k + 1)
		_ts(A, T_MID, 0)
	else:
		S.horde.mark[S.fighters.find(A)] = k
	if knockOn() or S.jugOn:
		_ts(A, T_KDIR, 0)
	h.t = S.tick
	h.at = S.tick + _lead(1)
	h.w = 1
	_pressJug(S, A, M, 1)   # at a broken body the picker draws its piece, as for a press; it never says "slam" (_heldStep stops at the cap)


## A blow of seat A's with a flurry begun or waiting to landed on M (met), or met nobody: the clock to the next starts here, while X is down.
static func _heldLanded(S: SimState, A, M, w: int, met: bool) -> void:
	if _tg(A, H_N) == 0:
		return   # its own blow ended it (the run is over, or the player is out): nothing goes on from here
	if not met or w != 1 or A.input == null or not A.input.lightHeld:
		_heldEnd(S, A, "letgo" if met and w == 1 else "whiff")
		return
	_ts(A, H_AT, S.tick + 1)
	_ts(A, H_K, S.fighters.find(M) + 1)


## Seat A's flurry is over, or never begins: X does nothing more until it's pressed again. Its end is said only if it began: k, the blows thrown.
static func _heldEnd(S: SimState, A, why: String) -> void:
	var n: int = _tg(A, H_N)
	if n == 0:
		return
	for slot in [H_AT, H_N, H_K]:
		if _tg(A, slot) != 0:
			_ts(A, slot, 0)
	if n < 2:
		return
	SimFx.cue(S, A, "burst", "end", "x")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.k = float(n)
	e.n = S.tick
	e.cause = why   # (for the feed and the checks: letgo, press, notfree, hit, gone, reach, cap, whiff, spent, down, left, over)
	SimEvents.feed(S, A.name + " FLURRY ENDS", str(n) + " blows: " + why)


## The kept press, once the blow before it is over (landed, whiffed, or spoiled by a pack blow); B is the body that blow was at. With the switch
## off, a fresh pick, as before. On (Game Design, 2026-12-09): a kept right-stick flick that picked a body other than the target as it was made
## (T_FLICK) goes to it while it stands and is in reach, whether or not B fell, and it becomes the target, said ("point"). Otherwise, as a kept
## face press: while B stands, at the target if it is B or one this player's own press chose during the blow (in reach; else a swing at the
## air; a target the fall's rule handed over meanwhile doesn't take it: edge (c)). Once B has fallen: at a live target this player's own press
## chose during the blow (a shot's point, T_MID); otherwise the nearest body within target.stringStepBh, which becomes the target, else the
## fall's rule and the press dropped, said (horde_blow air, "kept"). A target the fall's rule handed over (a partner felled B first) never
## takes it. It never takes a new body further off (Game Design's Pile-On page section 6: "the string steps to the next body only on a press,
## within 1.5 bh"). The change is made as the strike starts, never during one (Controls).
static func _next(S: SimState, A, w: int, B, own: bool = false) -> void:
	if DirQuickTap.first(S, A, w):
		return   # quickTap: a kept B was pressed before this one
	if knockOn() or S.jugOn:
		_ts(A, T_KDIR, _tg(A, T_KBUF))   # the kept press is the blow in hand now: its direction with it
		_ts(A, T_KBUF, 0)
	var pf: int = _tg(A, P_KF) - 1   # when it was pressed (read for a light alone: the flurry's)
	var pl: int = _tg(A, P_KL) - 1
	if not targetOn():
		_throw(S, A, w, pf, pl)
		return
	var fp: int = _tg(A, T_FLICK) - 1
	if fp >= 0:
		_ts(A, T_FLICK, 0)
		var F = S.fighters[fp]
		if not _gone(F) and DirBands.dist(A, F) <= leapReach(S, A, F):
			_setTarget(S, A, fp, "point")
			_throwAt(S, A, w, fp, pf, pl)
			return
	if B != null and _downward(B) and not (_live(S, A) and S.horde.mark[S.fighters.find(A)] != S.fighters.find(B) and _tg(A, T_MID) == 1):   # B fell: the 1.5 bh step, unless the player's own press chose another target during this blow (a shot's point); one the fall's rule handed over doesn't take it (the stand-in's reading of cut 2)
		if fp < 0 and _tg(A, T_KDIR) == 0 and DirPileChase.takes(S, A, w, B):
			return   # nobody else for this kept press: after the one that blow sent (chase)
		var b: int = S.fighters.find(B)
		var n: int = -1
		var bd: float = -1.0 if manual(A) else float(_tc().stringStepBh) * DirBands.BH   # (auto-target off: no step; the press is dropped, said)
		for k in range(SimHorde.seats, _bodyEnd(S)):
			var M = S.fighters[k]
			if k != b and not _gone(M) and DirBands.dist(A, M) <= bd:
				bd = DirBands.dist(A, M)
				n = k
		if n >= 0:
			_setTarget(S, A, n, "fall", own)
			_throwAt(S, A, w, n, pf, pl)
			return
		if hasTarget(A) and S.horde.mark[S.fighters.find(A)] == b:
			_setTarget(S, A, -1 if manual(A) else _near(S, A, float(_tc().nearBh) * DirBands.BH, false, b), "fall", own)   # (left to this press by _fallen)
		SimFx.cue(S, A, "horde_blow", "air", "kept")   # dropped, said
		return
	var tk: int = S.horde.mark[S.fighters.find(A)]
	if _live(S, A) and DirBands.dist(A, S.fighters[tk]) <= leapReach(S, A, S.fighters[tk]) and (B == null or tk == S.fighters.find(B) or _tg(A, T_MID) == 1):   # (a target the fall's rule handed over while B stands doesn't take it: edge (c))
		_throwAt(S, A, w, tk, pf, pl)
		return
	SimFx.cue(S, A, "horde_blow", "air", "kept")


## A player's pack blow lands.
## A seat's blow landed on body M (Camera's partner inset: a charged blow that lands): horde_blow "land", actor the seat, source the body's
## keys, stage the blow's charge level (0 a tap, 1 to 3), weight its weight, cause "guard" when a bruiser's guard took it. A cue: its
## own fields aren't hashed (net's tick digest and the golden recipes read a cue's actor, kind, text and source).
static func _landCue(S: SimState, A, M, w: int, lvl: int, guarded: bool) -> void:
	if DirSwarm.on():
		DirSwarm.struck(S, A, M)
	DirOpenHand.touched(A)   # (one blow between grabs)
	SimFx.cue(S, A, "horde_blow", "land", String(M.keys))
	var e = S.out.fx[S.out.fx.size() - 1]
	e.attacker = float(S.fighters.find(A))
	e.stage = maxi(0, lvl)
	e.weight = WEIGHT[w]
	e.cause = "guard" if guarded else ""


static func _land(S: SimState, A) -> void:
	var h = A.hd
	var M = _blowBody(S, A)   # the mark (with the kept target: the body this blow was thrown at)
	var w: int = h.w
	var mine: bool = M != null and _opens(S, A, M)   # (read before the blow is spent: juggle.pressKeeps)
	h.at = 0
	h.t = 0
	A.rush = null
	if _tg(A, T_OP) != 0:
		_ts(A, T_OP, 0)
	DirQuickTap.landed(S, A)
	var ride: PackedFloat64Array = DirPileChase.meets(A, M)   # a chase's blow: the body's speed as it's met
	var lvl: int = _tg(A, T_CL) - 1 if chargeOn() else -1   # section 5: the blow's level, read now and cleared (a press kept behind it is its own)
	if lvl >= 0:
		_ts(A, T_CL, 0)
	var pp: int = _tg(A, T_PP)
	if pp != 0:
		_ts(A, T_PP, 0)   # (the press's piece and body: this blow's, now spent)
	if S.jugOn and _tg(A, T_JB) != 0:
		_ts(A, T_JB, 0)
	if S.jugOn and M != null and M.hd != null and M.hd.kind != 0 and _tg(M, T_JC) == S.fighters.find(A) + 1 and (_gone(M) or DirBands.dist(A, M) > maxf(float(DirData.contact().reach), _offset() * 1.5) + SimDetMath.hypot(M.vx, M.vy) * SimConst.DT):
		_ts(M, T_JC, 0)   # a claim whose blow can't meet it (a safety: the claim keeps the body, and the lunge follows it) lets it go on
	var hn: int = _tg(A, H_N) if heldOn() else 0   # section 2b: the flurry's blow, by its number
	var hm: float = heldWorth(hn) if hn >= 2 else 1.0   # ... and its worth
	var met: bool = true
	var felled: bool = false   # (this blow felled its body: the kept press's fall is the player's own)
	var tol: float = maxf(float(DirData.contact().reach), _offset() * 1.5) + SimDetMath.hypot(M.vx, M.vy) * SimConst.DT   # (a seat steps before the pack: its step-in ends where the body was, and the body has moved one tick since)
	if DirPileChase.lands(S, A, M, w, lvl, tol):
		pass   # one more blow at a body already finished, sent where the stick points now (chase)
	elif (_gone(M) and not mine) or M.hd.kind == 0 or DirBands.dist(A, M) > tol:
		SimFx.cue(S, A, "horde_blow", "whiff", "")
		met = false
	elif broken(M):
		A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, M.x)), A.face)
		SimDamage.hit(S, null, A, M, float(DirBrawl.cfg().light.damage) * _blowWorth(w, lvl) * hm, {"kind": WEIGHT[w], "weight": WEIGHT[w], "region": "core"})   # (a hit doesn't end a juggle: the catch below does the rest)
		if hn >= 3:
			SimFx.cue(S, A, "horde_blow", "half", String(M.keys))   # section 2b: the flurry's lighter hit, from its third blow on
		_landCue(S, A, M, w, lvl, false)
		DirPileChase.breakLands(S, A, M, w, lvl)
		if _tg(M, T_JC) == S.fighters.find(A) + 1:
			if DirFinish.on(S):
				S.out.fx[S.out.fx.size() - 1].n = DirFinish.holdFor(DirFinish.row(w, _tg(A, T_KDIR), lvl))   # section 2a: the ticks both hold still at this blow
			DirFinish.struck(S, A, pieceBy(A, pp))   # (finish.ownLast: the player's own memory)
			_claimSlam(S, A, M, w, lvl)   # its press said "slam": it's kept, in the air or where it lies
		else:
			_jugHit(S, A, M, w, _tg(A, T_KDIR), pp != 0, true)
	else:
		A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, M.x)), A.face)
		var gs: float = _guardShare(S, A, M, w >= 3)   # section 1: a bruiser's guard takes a blow from in front at half (read before its wind-up is spoiled)
		SimDamage.hit(S, null, A, M, float(DirBrawl.cfg().light.damage) * _blowWorth(w, lvl) * hm, {"kind": "guard" if gs < 1.0 else WEIGHT[w], "weight": WEIGHT[w], "region": "core"})   # (Audio's: a guarded blow is a hit of kind guard)
		var shrug: bool = _shrugs(M, w > 1)
		if not shrug:
			_spoil(S, M)   # any blow spoils its wind-up, but a grunt's shrugs a light (GB-020)
		var share: float = _flurry(S, A, M, _tg(A, P_F) - 1, _tg(A, P_L) - 1) if w == 1 else 1.0
		if share < 1.0 or hn >= 3:
			SimFx.cue(S, A, "horde_blow", "half", String(M.keys))   # a flurry's light: the lighter hit (the views' picture); section 2b: and a held X's, from its third blow on
		share *= gs * hm
		M.hd.worth -= _blowWorth(w, lvl) * share
		_landCue(S, A, M, w, lvl, gs < 1.0)   # (after the half: the views' lighter hit reads back from its cue to the damage)
		if M.hd.worth <= 0.0:
			felled = true
			if S.jugOn:
				if DirFinish.breakWay(S, A, lvl) == DirFinish.SPIKE:
					S.out.fx[S.out.fx.size() - 1].n = DirFinish.holdFor(DirFinish.row(w, _tg(A, T_KDIR), lvl))   # (finish.breakAim: a break that's the spike holds both still, as the spike does)
				_break(S, A, M, w, _tg(A, T_KDIR), lvl)   # section 2: spent, it breaks open
			else:
				_fell(S, A, M, w)
		elif shrug:
			SimFx.cue(S, M, "horde_shrug", WEIGHT[w], SimHorde.KINDS[M.hd.kind])   # it doesn't flinch and its blow comes (Animation's shrug pose)
		else:
			M.hd.phase = 5
			M.hd.t = S.tick + int(_c().hold[WEIGHT[w]]) + int(_c().play.reelTicks)
			M.vx = 0.0
			M.vy = 0.0
			M.rush = null
			if knockOn():
				_knock(S, A, M, w, _tg(A, T_KDIR))   # section 3: knocked along the blow's line, and it reels where that takes it
	if lvl > 0:
		DirChargeAround.out(S, A, lvl, M if met else null)   # chargeAround: a long charge hits everybody else near the player, on this tick, met or not
	if hn != 0 and (hn >= 2 or h.buf == 0):   # (a press kept behind this blow has its own landing to come)
		_heldLanded(S, A, M, w, met)
	DirPileChase.after(S, A, M, ride, met)
	if h.buf != 0 and not DirFinish.holding(A):   # the kept press: the string's next (section 2a: after a finish's hold, DirFinish.after)
		var nw: int = h.buf
		h.buf = 0
		_next(S, A, nw, M, felled)


## Every mark names a body in the fight, or the first slot of the other side. A seat's moves to the nearest body in the fight only when its body
## falls; a place's when its player goes down or leaves, or flies past the leash, never during its own wind-up.
static func _marks(S: SimState) -> void:
	var R = S.horde
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		var M = S.fighters[R.mark[k]]
		if f.hd.kind == 0:
			if targetOn():
				_hold(S, f)   # the kept target: past the leash, nobody; gone some other way, the fall's rule
				M = S.fighters[R.mark[k]]
				if (M.out or M.hd.phase == 6) and not hasTarget(f):
					var n: int = _near(S, f, INF, false, -1)
					if n >= 0:
						R.mark[k] = n   # nobody: whom it faces is the nearest body on the side it faces; with none there it keeps facing where its body went (no turn the player didn't make: that is step 5's, on a swing at the air)
			elif M.out or M.hd.phase == 6:
				R.mark[k] = _nearestPack(S, f)
		elif f.hd.phase != 3 and (M.out or M.hd.phase == 7):
			if not DirSwarmFour.holds(S):
				R.mark[k] = _markFor(S)
		elif f.hd.phase != 3 and DirBands.dist(f, M) > float(_c().play.leashBh) * DirBands.BH:
			var to: int = _nearestSeat(S, f, R.mark[k])
			R.mark[k] = to if to == R.mark[k] or DirSwarmFour.mayTurn(S, f, R.mark[k], to) else R.mark[k]   # past the leash: the nearer seat that is up (by count it could pick the farther, and flip back the next tick: the body hung between two seats far apart)


## The nearest seat that is up to f, or `keep` when none is nearer than it.
static func _nearestSeat(S: SimState, f, keep: int) -> int:
	var best: int = keep
	var bd: float = DirBands.dist(f, S.fighters[keep]) if not S.fighters[keep].out and S.fighters[keep].hd.phase != 7 else INF
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if P.out or P.hd.phase == 7:
			continue
		var d: float = DirBands.dist(f, P)
		if d < bd:
			bd = d
			best = s
	return best


static func _nearestPack(S: SimState, f) -> int:
	var best: int = SimHorde.seats
	var bd: float = INF
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(f, M)
		if d < bd:
			bd = d
			best = k
	return best


## The match's one level (DirAI.level, else ai.json's), read for the lanes and the gap only. Tells never shorten with it.
static func level() -> String:
	var lv: String = DirAI.level if DirAI.level != "" else String(DirAI.skill().level)
	return lv if _c().play.perPlayer.has(lv) else "medium"


static func perPlayer() -> int:
	return int(_c().play.perPlayer[level()])


static func gapTicks(S: SimState) -> int:
	var g: int = int(_c().play.gapTicks[level()])
	return int(round(float(g) * float(_c().pack.twoPlayers.gapMul))) if two(S) else g   # with two players up the gap is shorter (Game Design, 2026-11-15): 100 at medium (125 x 0.8; 90 until GB-021 moved the gap from 113, 2026-12-12)


static func blockTicks() -> int:
	return int(DirInterrupt.data().perfectBlock.windows.blow)   # the game's window for a blow (8)


const CIRCLE_RATE: float = 1.5   # radians a second: never standing still (a turn in about four seconds)


## Game Design, rulings-2026-12-14.md sections 1 and 4 (the follow-up to the pack's calm circling): beyond play.farBh of its mark (19 bh,
## past the lunge's reach of about 18, so a player who flies off is out of every body's reach until the pack closes again) a circling body
## flies flat out (a full push), so it keeps up; inside it, at its own speedMul. Off (play.farFlatOut false, main's), the push is its
## speedMul at any distance, as it was.
static func farFlatOut() -> bool:
	return _c().play.get("farFlatOut", false) == true


## A circling body's push: its speedMul, or a full one beyond farBh while farFlatOut.
static func circlePush(f, P, sm: float) -> float:
	return 1.0 if farFlatOut() and DirBands.dist(f, P) > float(_c().play.get("farBh", 19.0)) * DirBands.BH else sm


## The walls: the nearest open place on a circling body's circle round P to its place at phase ph (fold side fs, as aiInput has it), at
## walls.placeStepDeg steps either way, up to walls.placeSteps each way, the nearer first and then the way the circle runs; with the fold's side closed
## all the way round, the same on its other side; then straight above or below P. None is nearer P than the circle's inner edge (_placeFree). [x, y], or
## [] when every one is inside a building (it then keeps its place, and the contact holds it at the face).
## With the circle kept clear (sd, the side it's on; clearOn) both sides are tried whether folded or not, its own first, each place pushed out as its own is.
static func _openPlace(S: SimState, P, fs: float, ph: float, z: float, sd: float = 0.0) -> Array:
	var own: float = sd if sd != 0.0 else fs
	var wc: Dictionary = DirWalls.cfg()
	var step: float = float(wc.get("placeStepDeg", 10.0)) * SimMathx.PI / 180.0
	for side in ([own, -own] if own != 0.0 else [0.0]):
		var ground: PackedFloat64Array = _sideGround(S, P, float(side), z) if sd != 0.0 else PackedFloat64Array()   # (once a side: a player between tall houses has every step looked at)
		for n in range(1, int(wc.get("placeSteps", 0)) + 1):
			for way in [1.0, -1.0]:
				var q: float = ph + way * float(n) * step
				var sx: float = SimDetMath.sin(q)
				if fs != 0.0:
					sx = float(side) * absf(sx)
				var y: float = _circleY(S, P, fs != 0.0, q)
				var x: float = SimWrap.wrap(P.x + _crowdR() * sx if sd == 0.0 else _sideX(P, float(side), y, q, ground))
				if _placeFree(S, P, x, y, z):
					return [x, y]
	for q in [0.0, SimMathx.PI]:   # a gap the steps pass over: straight above P, or straight below, on P's own line down
		var y: float = _circleY(S, P, fs != 0.0, q)
		if _placeFree(S, P, P.x, y, z):
			return [P.x, y]
	return []


## An open place that isn't P's own: the body, held at the ground, would be at least the circle's inner edge (play.crowdBh's first number) away.
## The leaning fold's circle starts at P's own place, and a body sent there stood inside the player for as long as the player stayed (28 December).
static func _placeFree(S: SimState, P, x: float, y: float, z: float) -> bool:
	var up: float = maxf(WorldTerrain.groundY(S, x, z), y) - P.y
	return SimDetMath.hypot(SimWrap.sdx(P.x, x), up) >= float(_c().play.crowdBh[0]) * DirBands.BH - 1.0 and _placeOpen(S, x, y, z)


## The circle kept clear (Game Design, rulings-2026-12-20.md section 2a, "However low they circle", 28 December; play.clearCircle, off on main): no place
## a body circles to is nearer its player than play.crowdBh's first, 2 bh, at any height, folded or not. Its height stays (_circleY); across, it's
## pushed out to that distance. An end of the circle nearer than that is never crossed: the body turns back there on the side it came up. So a
## lowered circle hangs under the player from one side to the other, and one round a player on the ground goes over the top.
static func clearOn() -> bool:
	return _c().play.get("clearCircle", false) == true


## The nearest a cleared circle's place comes: play.crowdBh's first, less half a unit, so that the top of a plain circle, exactly that far up, counts as clear of P.
static func _clearR() -> float:
	return float(_c().play.crowdBh[0]) * DirBands.BH - 0.5


## The ground at nine fixed points on side sd of P, from P's own line out to the inner edge.
static func _sideGround(S: SimState, P, sd: float, z: float) -> PackedFloat64Array:
	var step: float = float(_c().play.crowdBh[0]) * DirBands.BH / 8.0
	var a := PackedFloat64Array()
	for i in range(9):
		a.append(WorldTerrain.groundY(S, SimWrap.wrap(P.x + sd * step * float(i)), z))
	return a


## The least height between P and the places at circle height y over that ground, a body held at the ground there; 0 where they go from over P to under it.
## Points that stand still, so it changes evenly as the circle turns, the player climbs or the ground rises.
static func _sideUp(P, ground: PackedFloat64Array, y: float) -> float:
	var lo: float = INF
	var hi: float = -INF
	for g in ground:
		var up: float = maxf(g, y) - P.y
		lo = minf(lo, up)
		hi = maxf(hi, up)
	return 0.0 if lo < 0.0 and hi > 0.0 else minf(absf(lo), absf(hi))


## Whether the circle of P's pack may be crossed at its top (up_ 0) or its bottom (1): the places there are far enough over or under P on both sides.
static func _endOpen(S: SimState, P, up_: int, z: float) -> bool:
	var y: float = _circleY(S, P, false, float(up_) * SimMathx.PI)
	return minf(_sideUp(P, _sideGround(S, P, 1.0, z), y), _sideUp(P, _sideGround(S, P, -1.0, z), y)) >= _clearR()


## The way to its place, with the circle kept clear. The place can be on P's other side (the houses' side changed, or its own is all inside houses: _openPlace), and flown at straight it went
## through the player (QA's reading, 28 December). Where the straight way passes nearer than 0.7 of crowdBh's first (and it isn't on its way out from there already), it goes round: an eighth of a turn at a time, over the top to the other side, or along its own side. Straight is as aiInput flies: full across and full up until one of them is there, so a diagonal and then a line. [x, y]; nothing is
## kept, it's read afresh each tick.
static var roundForTests: bool = true   # tests only: false, straight there, as it was
static func _wayRound(P, f, tx: float, ty: float) -> Array:
	var ax: float = SimWrap.sdx(P.x, f.x)
	var ay: float = f.y - P.y
	var bx: float = SimWrap.sdx(P.x, tx)
	var by: float = ty - P.y
	var m: float = minf(absf(bx - ax), absf(by - ay))
	var kx: float = ax + SimMathx.jsign(bx - ax) * m
	var ky: float = ay + SimMathx.jsign(by - ay) * m
	var near_: float = float(_c().play.crowdBh[0]) * DirBands.BH
	var d: float = SimDetMath.hypot(ax, ay)
	if not roundForTests or minf(_offWay(ax, ay, kx, ky), _offWay(kx, ky, bx, by)) >= minf(near_ * 0.7, d - 1.0):
		return [tx, ty]
	var ux: float = ax / d if d > 1.0 else 0.0
	var uy: float = ay / d if d > 1.0 else 1.0
	var turn: float = (1.0 if ax > 0.0 else -1.0) if ax * bx < 0.0 else (1.0 if ax * by - ay * bx > 0.0 else -1.0)   # over the top; on its own side, the short way
	var r: float = clampf(d, near_, float(_c().play.crowdBh[1]) * DirBands.BH) * sqrt(0.5)
	return [SimWrap.wrap(P.x + (ux - turn * uy) * r), P.y + (turn * ux + uy) * r]


## How near the straight way from (ax, ay) to (bx, by) comes to (0, 0).
static func _offWay(ax: float, ay: float, bx: float, by: float) -> float:
	var ex: float = bx - ax
	var ey: float = by - ay
	var l: float = ex * ex + ey * ey
	var k: float = clampf(-(ax * ex + ay * ey) / l, 0.0, 1.0) if l > 0.0 else 0.0
	return SimDetMath.hypot(ax + ex * k, ay + ey * k)


## The side of P (+1 or -1) body f circles on at this tick, its phase ph, kept on the body from tick to tick: a folded body's is the houses'. One that
## joins the circle (arriving, back from a blow or a hit, or after a stop in which the pack didn't think) takes the side it's on. Past an open end it crosses; with both
## ends open it falls in with the circle's own turn there, where that is no jump. A body that finds itself over a body height past P (P went by it, or it turned to the other
## player) takes the side it's on: its place never calls it back through P.
static func _circleSide(S: SimState, P, f, fs: float, ph: float) -> float:
	var n: int = int(floor(ph / SimMathx.PI)) & 1   # 0 on the way down from the top, 1 on the way up
	var turn: float = 1.0 if n == 0 else -1.0       # the side a plain circle is on
	var was: int = _tg(f, T_SIDE)
	var sd: float = fs
	if fs == 0.0 and (was >> 2) != S.tick:
		sd = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(P.x, f.x)), turn)
	elif fs == 0.0:
		sd = 1.0 if (was & 1) != 0 else -1.0
		if ((was >> 1) & 1) != n and _endOpen(S, P, n, f.z):
			sd = turn if _endOpen(S, P, 1 - n, f.z) else -sd
		if sd * SimWrap.sdx(P.x, f.x) < -DirBands.BH:
			sd = -sd
	_ts(f, T_SIDE, (S.tick + 1) * 4 + n * 2 + (1 if sd > 0.0 else 0))
	return sd


## Where across a circling place sits on side sd of P at height y and phase ph (unwrapped, as aiInput has it): the circle's own width there, or as far
## out as keeps it crowdBh's first from P, the body held at the ground (ground: that side's, _sideGround).
static func _sideX(P, sd: float, y: float, ph: float, ground: PackedFloat64Array) -> float:
	var m: float = _crowdR() * absf(SimDetMath.sin(ph))
	var r: float = _clearR()
	var up: float = _sideUp(P, ground, y)
	if up < r:
		m = maxf(m, sqrt(r * r - up * up))
	return P.x + sd * m


## The walls: whether a circling body could be at strip (x, y), depth z. A place under the ground is judged at the ground, where the body would be held: the
## ground under a house is no open place (it would climb that house to get there).
static func _placeOpen(S: SimState, x: float, y: float, z: float) -> bool:
	return DirWalls.openAt(S, x, maxf(y, WorldTerrain.groundY(S, x, z)), z)


static func _crowdR() -> float:
	return 0.5 * (float(_c().play.crowdBh[0]) + float(_c().play.crowdBh[1])) * DirBands.BH   # across, the middle of 2 to 4 bh


static func _crowdY() -> float:
	return float(_c().play.crowdBh[0]) * DirBands.BH   # up and down, 2 bh


## A lane at seat P that is free now, or -1 (S.horde.lane holds, for each seat, `places` ticks: the tick a lane is free from, -1 while a wind-up holds it).
static func _lane(S: SimState, P) -> int:
	var b: int = S.fighters.find(P) * SimHorde.places
	for i in range(perPlayer()):
		if S.horde.lane[b + i] >= 0 and S.horde.lane[b + i] <= S.tick:
			return i
	return -1


## Game Design, rulings-2026-12-13.md section 5 (the EP's go of 15 December): blows from behind are rare, and every one is warned. The rear
## third is within play.rear.coneDeg of directly behind the way the mark faces, in the side view (above and below count as in front), and no
## further than play.rear.bh. A wind-up from there takes at least play.rear.windupTicks and is warned; the next from there at the same player
## waits for play.rear.gapTicks (by level) after it, kept on the seat's own `ready` tick, which a seat never used. A body held by it circles on
## and may swing once it's out of the rear third. A wind-up from anywhere else past the back keeps behindWindupMin and isn't warned. Off
## (play.rear.enabled false, main's): every wind-up past the back is warned and takes behindWindupMin, as before.
static func rearOn() -> bool:
	return _c().play.get("rear", {}).get("enabled", false) == true


static func _rearCfg() -> Dictionary:
	return _c().play.rear


## The gap between two rear-third blows at one player, by the match's level.
static func rearGap() -> int:
	return DirSwarm.rearGap() if DirSwarm.on() else int(_rearCfg().gapTicks[level()])


## Is body f in P's rear third?
static func inRear(f, P) -> bool:
	var beh: float = SimWrap.sdx(f.x, P.x) * float(P.face)   # how far past P's back, along the way P faces
	if beh <= 0.0:
		return false
	var dy: float = P.y - f.y
	var c: float = SimDetMath.cos(float(_rearCfg().coneDeg) * SimMathx.PI / 180.0)
	return beh * beh >= c * c * (beh * beh + dy * dy) and DirBands.dist(f, P) <= float(_rearCfg().bh) * DirBands.BH


## Whose turn it is from behind (Game Design, rulings-2026-12-13.md section 5, 28 December): of the bodies that could swing at P from its rear
## third on this tick, the one that has been ready longest, then the lower slot. So a body that has just swung or been hit goes to the back
## (its `ready` is new), and one out of the rear third is passed over and keeps its place. True when f is that one. A body asked too early is
## refused here, and the right one is asked in the same tick: the places are asked in slot order, all before anybody moves.
static var turnForTests: bool = true   # tests only: false, the first one asked, as it was


static func _turnBehind(S: SimState, f, P) -> bool:
	if not turnForTests:
		return true
	var k: int = S.fighters.find(f)
	for j in range(SimHorde.seats, S.fighters.size()):
		var g = S.fighters[j]
		if j == k or g.out or g.hd == null or g.hd.kind == 0 or g.hd.phase != 2 or S.horde.mark[j] != S.horde.mark[k]:
			continue
		if g.hd.ready > f.hd.ready or (g.hd.ready == f.hd.ready and j > k):
			continue
		if _mayWind(S, g, P, DirBands.dist(g, P)) and inRear(g, P):
			return false
	return true


## A read for checks and probes: would pack body f, free to wind up now, be held back by its mark's rear-third gap?
static func rearHeld(S: SimState, f) -> bool:
	if not rearOn() or not S.hordeOn or S.horde.over != 0 or f.out or f.hd == null or f.hd.kind == 0 or f.hd.phase != 2:
		return false
	var P = DirBrawl.rivalOf(S, f)
	return _mayWind(S, f, P, DirBands.dist(f, P)) and _lane(S, P) >= 0 and inRear(f, P) and S.tick < P.hd.ready


static func _mayWind(S: SimState, f, P, d: float) -> bool:
	return not P.out and P.hd.phase == 2 and S.tick >= f.hd.ready and d <= float(_c().play.seenBh) * DirBands.BH


## The streak in: its speed, units a second, and how far from its mark it ends.
static func entrySpeed(S: SimState, f) -> float:
	return float(_c().respawn.speedMul) * SimFighter.flightSpeed(S, f, true)


static func entryOut() -> float:
	return float(_c().play.crowdBh[1]) * DirBands.BH


## The entrance: a rush straight at its mark at respawn.speedMul of flat-out flight, ending 4 bh out on its own side (16 ticks from 40 bh at 3,500).
static func _enter(S: SimState, f, P) -> void:
	var outer: float = float(_c().play.crowdBh[1]) * DirBands.BH
	var d: float = maxf(0.0, DirBands.dist(f, P) - outer)
	var sp: float = float(_c().respawn.speedMul) * SimFighter.flightSpeed(S, f, true)
	var r := SimState.Rush.new()
	r.tgt = P
	r.off = SimMathx.jsign(SimWrap.sdx(P.x, f.x)) * outer
	r.end = S.T + float(maxi(1, int(ceil(d / (sp * SimConst.DT))))) * SimConst.DT
	f.rush = r


## Game Design, rulings-2026-12-14.md section 1 (the EP's go of 14 December): the entrance's end eases. Over its last play.entryEaseTicks
## ticks the streak slows evenly toward a stop 4 bh out, instead of stopping dead from full speed. 0 (main's): the straight rush, as before.
static func entryEase() -> int:
	return int(_c().play.get("entryEaseTicks", 0))


## Each tick of an entrance: once what's left is within the ease's reach (full speed v slowing evenly to nothing over E ticks covers
## v (E + 1) / 2), its arrival tick is fixed E ticks on (the body's hd.t, unused while it arrives), and each tick after it moves
## 2L / (m + 1) of the L still to go with m ticks left: steps falling evenly to its stop, whatever its mark does meanwhile. A rush moves
## after the clock: ending it at T + dt (1 + (m + 1) / 2) moves it 2L / (m + 1) this tick; on the last (m = 1) its end is already past, so
## the rush's own end step puts it on its place whatever the clock's rounding.
static func _easeIn(S: SimState, f) -> void:
	var r = f.rush
	var h = f.hd
	if r == null or r.tgt == null:
		return
	var E: int = entryEase()
	var L: float = SimDetMath.hypot(SimWrap.sdx(f.x, SimWrap.wrap(r.tgt.x + r.off)), r.tgt.y - f.y)
	if h.t == 0 or h.t - S.tick > E:   # (not started: an arrival's hd.t is 0, and an ease never plans past E ticks)
		var v: float = float(_c().respawn.speedMul) * SimFighter.flightSpeed(S, f, true) * SimConst.DT
		if v <= 0.0 or L > v * float(E + 1) * 0.5:
			return   # still at full speed
		h.t = S.tick + E
	var m: int = maxi(1, h.t - S.tick)
	if m <= 1:
		r.end = S.T + 0.5 * SimConst.DT   # its last tick: all that is left, the rush's own end step (an end worked out from the clock to the full step could land a rounding hair past it, and the body stood 4 bh out, still arriving, until the clock moved on)
		return
	r.end = S.T + SimConst.DT * (1.0 + 0.5 * float(m + 1))   # 2L / (m + 1) this tick


## A pack body's blow comes due.
static func _strike(S: SimState, f) -> void:
	var P = DirBrawl.rivalOf(S, f)   # its mark: a seat
	var warned: bool = rearOn() and P.hd != null and P.hd.ready == int(f.hd.at) + rearGap() - int(_rearCfg().windupTicks)   # (a warned swing set its mark's gap from this blow's tick, and none moves it before the blow lands: aiInput)
	_spoil(S, f)
	f.hd.phase = 4
	var open: int = DirSwarm.openTicks() if DirSwarm.on() else int(_c().play.openTicks)
	f.hd.t = S.tick + open
	if DirSwarm.on():
		DirSwarm.over(S, f, open)
	var c: Dictionary = SimHorde.packCfg(f.hd.kind)
	if P.out or P.hd.kind != 0 or P.hd.phase == 7:
		SimFx.cue(S, f, "horde_pack", "miss", String(P.keys))
		return
	var dodged: bool = S.tick - P.act.dodgeTick < SimAct.dodgeWindow and P.hd.dgOk != 0   # a clean tap only
	if spoilsOn():
		if dodged and P.hd.dgOk == 1 and not (rearOn() and not warned and inRear(f, P)):   # the first blow this tap beats (an unwarned one from behind misses by rule: nothing was beaten)
			P.hd.dgOk = 2
			if not _striking(S, P):
				_ts(P, T_DG, S.tick + int(_c().spoils.dodgeCoverTicks) + 1)
		dodged = dodged or (S.tick < _tg(P, T_DG) and not _striking(S, P))
	if DirBands.dist(f, P) > float(c.blow.reachBh) * DirBands.BH or dodged:
		SimFx.cue(S, f, "horde_pack", "dodged" if dodged else "miss", String(P.keys))
		return
	if rearOn() and not warned and inRear(f, P):
		SimFx.cue(S, f, "horde_pack", "miss", String(P.keys))   # judged on arrival (Game Design, rulings-2026-12-13.md section 5, 15 December): no unwarned blow lands from the rear third.
		S.out.fx[S.out.fx.size() - 1].reason = "rear"   # It's thrown and misses, touching nothing, and the body hangs open as after any miss
		return
	var flies: bool = spoilsOn() and _tg(P, T_HOLD) != 0 and _breath(P) == _tg(P, T_HB)   # (spoils) a held press on its way to its target, and no hit on it yet
	var guard: bool = P.act.guardSince >= 0
	if guard and S.tick - P.act.guardSince <= blockTicks() and S.tick >= DirInterrupt.gi(P, DirInterrupt.PB_LOCK):   # the game's window for a blow and its lockout
		SimFx.cue(S, P, "horde_pack", "blocked", String(f.keys))
		if f.hd.kind == 1:
			_fell(S, P, f, 1)   # the strong block: fodder falls
		else:
			f.hd.phase = 5   # a grunt reels
			f.hd.t = S.tick + int(_c().play.perfectReelTicks)
		return
	var last: bool = P.hp <= 0.0 or P.brink   # on their last legs before this blow
	var key: int = S.horde.t * SimHorde.places + (S.fighters.find(f) - SimHorde.seats)   # one blow a place a tick at most, so no two draws share a key
	var region: String = SimWounds.REGIONS[int(SimRng.keyed(int(S.game.seed), "horde.region", key) * 4.0) % 4]
	SimDamage.hit(S, null, f, P, DirSwarm.damage(S, f) if DirSwarm.on() else float(c.blow.damage) * blowMul(S), {"kind": "light", "weight": "light", "region": region})   # the ordinary hit, stance rule and all
	if guard:
		f.hd.t += int(c.guarded.reboundTicks)
		SimFx.cue(S, P, "horde_pack", "guarded", String(f.keys))
		return
	P.hd.taken += 1
	var downs: bool = last and bool(_c().down.onLastBlow) and not _inGrace(S, P)
	var spoils: bool = spoilsOn() and not downs and not DirOpenHand.reaching(P) and not DirOpenHand.holding(P) and not DirOpenHand.opened(P)   # (a grab, its opening after a miss, and the blow that puts them down, are as ever)
	if spoils and SimHorde.KINDS[f.hd.kind] in _c().spoils.small:
		var charging: bool = _smallBlow(S, P)
		if flies:
			_ts(P, T_HB, _breath(P))   # (a held press on its way to its target flies on: _holdStep)
		SimFx.cue(S, P, "horde_pack", "hit", String(f.keys))
		if charging:
			SimFx.cue(S, P, "horde_charge", "shrug", SimHorde.KINDS[f.hd.kind])
		return   # a small blow: what the player is doing goes on
	if spoilsOn() and _tg(P, T_HOLD) != 0:
		_ts(P, T_HB, -1)   # a big one ends it, whatever lands with it (the hit mark is the time of the last hit, so a small blow's on the same tick would hide it)
	var stays: Array = _bigBlow(S, P) if spoils else [false, false, false]   # a big one: what outlasts it
	_heldEnd(S, P, "hit")   # section 2b: a hit on them ends the flurry at once (its blow on the way is spoiled below)
	DirOpenHand.cut(S, P)   # ... and a grab's reach, or its hold: whoever they held falls
	var shrugged: bool = not downs and not spoils and _chargeShrugs(P, f)   # (the blow that puts the player down is never shrugged off)
	if not shrugged and not stays[1]:
		_chargeSpoil(S, P)   # section 5: a pack blow that lands spoils a hold
	if beamsOn() and not stays[0]:
		DirStick.holdHit(S, P)   # ... and a beam's charge, before it fires: its ki isn't spent
	var let = DirFinish.cut(S, P)   # section 2a: ... and ends a finish's hold at once: the body goes
	if shrugged or stays[2] or ((stays[0] or stays[1]) and P.hd.at == 0):
		SimFx.cue(S, P, "horde_pack", "hit", String(f.keys))   # the hit is a hit: its hurt, its count and its cue
		SimFx.cue(S, P, "horde_charge", "shrug", SimHorde.KINDS[f.hd.kind])   # ... and the charge, or its blow on the way, goes on
		if let != null:
			DirFinish.after(S, P, let)
		return
	var B = _blowBody(S, P) if P.hd.at != 0 else null   # (the body the spoiled blow was at)
	P.hd.at = 0   # the flinch: the blow the player was throwing is spoiled. No stun, no gate
	P.hd.t = 0
	P.rush = null
	var nb: int = P.hd.buf
	P.hd.buf = 0
	SimFx.cue(S, P, "horde_pack", "hit", String(f.keys))
	if last and bool(_c().down.onLastBlow) and not _inGrace(S, P):   # (rulings-2026-12-18.md section 8.2: within the grace it's an ordinary hit)
		_down(S, P)
	elif let != null:
		P.hd.buf = nb
		DirFinish.after(S, P, let)   # (what was pressed in the hold acts now)
	elif nb != 0:
		_next(S, P, nb, B)   # their next press is untouched: a press kept behind the spoiled blow is thrown now, never lost unsaid


## What a pack blow's damage is multiplied by (Game Design, rulings-2026-12-20.md section 2a, "Harder for two"): with two players, both of them up, by
## how many waves the run has (pack.twoPlayers.damageByWaves, the first for a run of one wave); a longer run, or one player, x 1. It counts who is up
## at the blow itself, so a second blow on the tick one goes down is x 1 already, before _lone has read it.
static func blowMul(S: SimState) -> float:
	var by: Array = _c().pack.twoPlayers.get("damageByWaves", [])
	var n: int = runCount(S)
	return float(by[n - 1]) if n <= by.size() and two(S) and ups(S) >= 2 else 1.0


## A seat goes down: not launched, not away; its blow and kept press dropped, every wind-up at it spoiled. With no pad's seat still up, the run ends.
static func _down(S: SimState, P) -> void:
	var h = P.hd
	_chargeSpoil(S, P)
	DirChargeAround.drop(P)
	DirQuickTap.drop(P)
	_heldEnd(S, P, "down")
	DirOpenHand.cut(S, P, true)
	if holdOn() and _tg(P, T_HOLD) != 0:
		_holdEnd(S, P, "down", "he went down", _tg(P, T_GO) == 1)
	if DirFinish.cut(S, P) != null or _tg(P, DirFinish.F_HK) != 0:
		_ts(P, DirFinish.F_HK, 0)
	h.phase = 7
	h.downs += 1
	h.at = 0
	h.buf = 0
	h.t = 0
	P.rush = null
	var p: int = S.fighters.find(P)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if not f.out and S.horde.mark[k] == p and f.hd.phase == 3:
			_spoil(S, f)
	SimFx.cue(S, P, "horde_down", "", "")
	for s in range(SimHorde.seats):
		var Q = S.fighters[s]
		if Q.ai == null and not Q.out and Q.hd.phase != 7:
			return
	_end(S, 2)


## play.standClear (28 December, the Executive Producer; off on main): an enemy that comes in to swing stops beside its mark. It flew at the mark flat out, let go 0.9 body heights off, coasted on into it and
## hung open there (walls_check W17: 42 ticks). When it swings, how far its blow reaches and how long it's open after it stay as they are.
const COAST: float = 0.0008   # the share of its speed a free body with the stick at rest keeps after a second: SimFighter.stepFighter's own number (walls_check W17 measures it on a body)
static func standClear() -> bool:
	return _c().play.get("standClear", false) == true


## The stick across of an enemy f coming in to swing at its mark P: it aims to come to rest play.standClearBh off P on the side it comes from, and lets go in time. A place inside a building: the
## other side; both inside: the stick stays as it was.
static func _stopBeside(S: SimState, f, P, i, sm: float) -> void:
	if f.state != "free" or f.rush != null or P.out:
		return
	var r: float = float(_c().play.standClearBh) * DirBands.BH
	var k: float = 1.0 - SimDetMath.pow(COAST, SimConst.DT)
	var coast: float = SimConst.DT * (1.0 - k) / k   # a speed let go carries it on for this many seconds' worth
	var x0: float = SimWrap.sdx(P.x, f.x)
	var x: float = x0 + (f.vx - P.vx) * coast   # where it would rest, from its mark, with the stick let go now
	var y: float = f.y - P.y + (f.vy - P.vy) * coast
	var side: float = SimDamage.jor(SimMathx.jsign(x0), -f.face)
	var want: float = side * sqrt(maxf(0.0, r * r - y * y))
	if S.wallsOn and not _placeOpen(S, SimWrap.wrap(P.x + want), P.y + y, f.z):
		want = -want
		if not _placeOpen(S, SimWrap.wrap(P.x + want), P.y + y, f.z):
			return
	var out: bool = (want - x) * side > 0.0   # ... it would rest too near: a step out, at its own flying speed (a dash turned round would plant and kick)
	if not out and i.mx == 0.0:
		return   # near enough to swing already: it comes no nearer than it did
	if out:
		i.dash = false
	i.mx = clampf((want - x) / maxf(1.0, SimFighter.flightSpeed(S, f, i.dash) * SimConst.DT), -1.0, 1.0) * sm


## DirAI.aiInput's first question: in a horde match the opponent's computer is never used. A pack body's own play; an empty seat presses nothing.
static func aiInput(S: SimState, f, i) -> bool:
	if not S.hordeOn:
		return false
	var h = f.hd
	if f.out or h.kind == 0 or h.phase == 1 or h.phase >= 4 or S.horde.over != 0:
		return true   # away, an empty seat, arriving (its entrance flies it), open, reeling or sent, or the run is over: nothing is pressed
	DirPileChase.home(S, f)   # (one lent to the partner whose swing is over goes back before it can begin another: chase)
	var P = DirBrawl.rivalOf(S, f)
	var c: Dictionary = SimHorde.packCfg(h.kind)
	var sm: float = float(c.speedMul)
	var dx: float = SimWrap.sdx(f.x, P.x)
	var dy: float = P.y - f.y
	var d: float = DirBands.dist(f, P)
	i.dash = true
	if DirSwarm.on():
		DirSwarm.play(S, f, P, i)   # a post of its own, and the way in (swarm, off on main): no circle, no lanes
		return true
	if h.phase == 3:   # winding up: the step in, straight at the mark, to inside its reach
		if d > float(c.blow.reachBh) * DirBands.BH * 0.6:
			i.mx = SimMathx.jsign(dx) * sm
			i.my = clampf(dy / 200.0, -1.0, 1.0) * sm
		if standClear():
			_stopBeside(S, f, P, i, sm)
		DirWalls.steer(S, f, i, absf(dx))   # the walls (ADR 0015): a building in the way is climbed and crossed; one past the mark isn't in the way
		return true
	# in the fight: circle the mark, a third of a turn apart by place, at its own flying speed
	var ph: float = S.T * CIRCLE_RATE + 2.0 * SimMathx.PI * float(S.fighters.find(f) - SimHorde.seats) / float(SimHorde.places)
	var sx: float = SimDetMath.sin(ph)
	var fs: float = _foldSide(S, P, S.fighters.find(f))
	if fs != 0.0:
		sx = fs * absf(sx)   # the fold: this place's circle on the side of the player facing the nearest houses (never the player moved)
	var tx: float = P.x + _crowdR() * sx   # (unwrapped, as it always was: sdx takes it so, and the walls off keep every bit)
	var ty: float = _circleY(S, P, fs != 0.0, ph)   # the lean down: a folded place over the town sits level with the player down to 2 bh below
	var sd: float = _circleSide(S, P, f, fs, ph) if clearOn() else 0.0
	if sd != 0.0:
		tx = _sideX(P, sd, ty, ph, _sideGround(S, P, sd, f.z))   # the circle kept clear: never nearer the player than 2 bh, and never through
	if S.wallsOn and not _placeOpen(S, SimWrap.wrap(tx), ty, f.z):   # the walls (ADR 0015; rulings-2026-12-19.md section 4): a place inside a standing building takes the nearest open place on its circle
		var op: Array = _openPlace(S, P, fs, ph, f.z, sd)
		if not op.is_empty():
			tx = float(op[0])
			ty = float(op[1])
	if sd != 0.0:
		var by: Array = _wayRound(P, f, tx, ty)
		tx = float(by[0])
		ty = float(by[1])
	var cx: float = SimWrap.sdx(f.x, tx)
	var cy: float = ty - f.y
	var push: float = circlePush(f, P, sm)
	i.mx = SimMathx.jsign(cx) * push if absf(cx) > 20.0 else 0.0
	i.my = SimMathx.jsign(cy) * push if absf(cy) > 20.0 else 0.0
	DirWalls.steer(S, f, i, absf(cx))
	var ln: int = _lane(S, P) if _mayWind(S, f, P, d) else -1
	var rear: bool = ln >= 0 and rearOn() and inRear(f, P)   # from its mark's rear third (play.rear; off on main)
	if rear and (S.tick < P.hd.ready or not _turnBehind(S, f, P)):
		ln = -1   # the mark's rear-third gap isn't over, or another there has waited longer: it circles on, and may swing once it's out of the rear third
	if ln >= 0:
		h.phase = 3
		h.ln = ln
		DirPileChase.swings(f)   # (one lent to the partner for this swing: chase)
		var p: int = S.fighters.find(P)
		S.horde.lane[p * SimHorde.places + ln] = -1   # the lane is taken until this blow is over
		var behind: bool = dx * P.face > 0.0   # the mark faces away from this body
		var wu: int = maxi(int(c.blow.windup), int(_rearCfg().windupTicks) if rear else (int(_c().play.behindWindupMin) if behind else 0))
		h.at = maxi(S.tick + wu, P.hd.due + int(_c().play.spacingTicks))   # never within the spacing of another pack blow on this player
		P.hd.due = h.at
		if rear:
			P.hd.ready = h.at + rearGap() - int(_rearCfg().windupTicks)   # the next from the rear third: warned a full gap after this one, landing a full gap after this one lands
		SimFx.cue(S, f, "horde_wind", String(P.keys), "behind" if (rear if rearOn() else behind) else "")   # the warning: with play.rear on, the rear third's only
	return true
