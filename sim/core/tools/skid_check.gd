extends "res://sim/world/tools/check_base.gd"
## The skid's ways out, steps 1 and 2 (sim/core/skid.gd, docs/architecture/skid-ways.md; behind data/fight/skid.json, off; Game Design,
## docs/design/the-skid.md, QA rows SK-1, 2, 3, 5 and 6 there, read as docs/qa/skid-rows-read.md says: each row also shows the
## opposite case happening). Simulation.
##   godot --headless --path . --script res://sim/core/tools/skid_check.gd [-- --negative-control]
## Two kinds of skid. A real throw (the right stick held to its top stage and let go, the trench as the data has it), for the
## speeds each tier has, at main's setting (the trench off: a skid hops over its own furrow). And a fighter put straight into a
## skid at a speed on ground made level, on rock and on soil, with World's trench on (Orb's state: one clean slide), so the row
## asks about the skid and not the hops.
## LT is what Controls sends: brakeHeld (the finger) and brakeLetGo (their own finger coming off), with the stance bit beside them.
## "The same" means: the gameplay hash (place, height, speed, state, hp, energy, the ground's deform), the fighter's own line and
## every event but the skid's, on every tick.
## Rows:
##   off      the switch off: no state, no event, and LT held changes nothing
##   SK-1     nothing pressed: the same as off, chased with X and not; LT held on the same spot differs
##   SK-2     the ploughing plays: never a bite, a let-go or an "open" before all three waits; with LT held the dig bites on the
##            first tick all three are true; a short wait where 5 bh comes last; under 5 bh nothing; a thrower still busy
##   SK-3     get up: on real throws and on rock and soil, let go on the first tick under the line (up within 12) and on the last
##            at or over it (the fall); tier 1's first counting tick is already under; a battered leg's line; over twice it
##   SK-5     LT tapped every 6 ticks from each of six starts: one fall when a tap lands in the falling speeds, none without
##   SK-7     on one unbroken slide, a dig and a get-up cost the health that pressing nothing does, within 1%; on real throws
##            with the trench on, every pair within 10% and the average over 72 pairs or more within 2% either way
##   SK-3 t1  a tier-1 throw is often rolling when LT starts to count: a let-go then does nothing, and one that works comes
##            within 12 ticks in 9 throws of 10
##   SK-16    a set piece's send: LT held or tapped changes nothing, where on an ordinary send it does
##   SK-6     only their own let-go: after RT, LB, a transformation, a stagger, a lost pad, the ground still slows 1.7 times and
##            their own let-go still gets them up; a hold from before the throw counts like any other; outside a skid the edge changes nothing
##   energy   with none, half the extra, and a get-up still works
##   tumble   over 600 the dig works and letting go does nothing; under 600 with LT they aren't shown rolling, and get up
##   open     at every tick of a dig, a let-go gets them up exactly when "open" said so; a dip closes it and it opens again
##   keep     keepLife's numbers: what the director's queue and stick read
##   dash     an LT still held after the skid doesn't dash until pressed again
##   hands    handsOff: true with LT down, getting up and just freed; false with LT up and flat after a fall
##   hop      the air brake in a skid's hop only slows until the skid has opened
##   same     the same match twice, and a rewind in the middle of a dig and of a get-up, hash the same
## Step 2, its two switches on by the setup:
##   SK-4     take off: let go with the stick pushed up on the first tick under 1,800 (off on the 4th tick, 2 bh up by the 12th,
##            the same way and ground speed for 15 ticks) and on the last at or over it (the fall); a stick up since before
##            the throw doesn't count until it has been let down
##   throws   the take-off on real throws after the entrance has played, World's trench on and off
##   cancel   no take-off knocked out or into a wall or the sea; a stagger ends the climb; a skid run out leaves no heap
##   climb    the stick bends the path 15 degrees at most; charge isn't read; hands off; its events; a rewind in it
##   SK-7 to  a take-off costs what had landed by the tick they left, and saves the rest
##   SK-8     the price, one drop on one tick; too little, enough for a get-up only, nothing left; the second fall free;
##            what is told as it opens; each switch alone, and with the flee rules on
##   SK-18    the meter rests at the design's rates, healthy, worn, with a broken leg and in a brawl; out of breath at 0
## --negative-control: the finger's edge is never sent (LT only stops being held), and LT is held on one of SK-1's runs: the rows
## that depend on either must see it.
## Ends on "SKID: N check(s) failed".

const BH: float = 75.0
const SETUP: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "brake": false}   # the air brake is the hop row's own
const LONG: int = 150   # a level stretch, in columns (64 body heights)
const SPAN: int = 90   # ... of which a one-surface spot has its surface (38 body heights: the planet's longest rock and soil are 129 and 131)
const UP: float = 1200.0   # the design's numbers, written here so the check doesn't take the data's word for them
const HURT_UP: float = 900.0
const PLOUGH: float = 5.0 * BH
const WAIT_MIN: int = 8
const WAIT_MAX: int = 20
const BUSY_MAX: int = 40   # a thrower tied up elsewhere counts as free from here

var bad: int = 0
var neg: bool = false
var flatX: float = 0.0
var flatCol: int = -1   # the stretch found (every match here is the same planet)


func ok(c: bool, what: String) -> void:
	print("ok    " if c else "FAIL  ", what)
	if not c:
		bad += 1


func _init() -> void:
	neg = OS.get_cmdline_user_args().has("--negative-control")
	ok(SimSkid.errors().is_empty() and not SimSkid.enabled(), "data/fight/skid.json loads clean and is off")
	ok(SimSkid.upLine == UP and SimSkid.hurtUpLine == HURT_UP and SimSkid.ploughBh * SimDepth.BH == PLOUGH and SimSkid.minTicks == WAIT_MIN and SimSkid.maxTicks == WAIT_MAX and SimSkid.throwerBlow and SimSkid.throwerMaxT == BUSY_MAX, "the data's lines and waits are the design's (1,200, 900, 5 bh, 8 to 20 ticks, a blow that could land, tick 40)")
	ok(SimSkid.tumbleTicks == 30 and SimSkid.tumbleHitTicks == [3, 16] and SimSkid.tumbleEveryTicks == 40 and SimSkid.tumbleMinSpeed == 900.0, "the tumble's numbers are the design's (30 ticks, the shoulders at 3 and the boots at 16, once in 40, none from under 900)")
	ok(not SimSkid.takeOffEnabled() and not SimSkid.staminaEnabled() and SimSkid.takeSpeed == TAKE, "step 2's two switches are off, and its line is the design's")
	if neg:
		_control()
	else:
		var trench: bool = WorldTrench.on()
		_nothingPressed()
		_throws()
		_taps()
		WorldTrench.setOn(true)   # the level skids: one clean slide (Orb's state). Off (main's data) a skid hops its own furrow: the throws above
		_off()
		_ploughing()
		_thirdWait()
		_getUp()
		_damage()
		_damageThrows()
		_tierOne()
		_setPieces()
		_ownFinger()
		_noEnergy()
		_tumbling()
		_openClose()
		_keepAndDash()
		_kept()
		_hands()
		_hop()
		_stray()
		_edges()
		_same()
		_takeOff()
		_takeOffThrows()
		_cancel()
		_climb()
		_takeOffDamage()
		_price()
		_short()
		_parts()
		_meter()
		WorldTrench.setOn(trench)
	print("SKID: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)


# ------------------------------------------------------------------ the match and the ground

func _mk(skid, extra: Dictionary = {}) -> SimState:
	var S: SimState = SimCore.createSim()
	var setup: Dictionary = SETUP.duplicate(true)
	if skid != null:
		setup["skid"] = skid
	setup.merge(extra, true)
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, setup)
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
	S.dirS.cool = 0.0   # (the match's opening pause: no send of this check's comes that early in a real one)
	return S


## Level the LONG columns from column s0 (the deform layer, as a crater would dig it): where a skid starts on them.
func _level(S: SimState, s0: int) -> float:
	var h: float = 1.0e9
	for k in range(-8, LONG + 2):
		h = minf(h, WorldTerrain.groundY(S, float(posmod(s0 + k, SimConst.NC)) * SimConst.COL))
	for k in range(-8, LONG + 2):
		var i: int = posmod(s0 + k, SimConst.NC)
		S.deform[i] += h - WorldTerrain.groundY(S, float(i) * SimConst.COL)
	return SimWrap.wrap(float(s0 + 4) * SimConst.COL)


func _bare(S: SimState, s0: int, span: int = LONG) -> bool:
	return WorldStructures.along(S, SimWrap.wrap(float(s0 - 8) * SimConst.COL), SimWrap.wrap(float(s0 + span) * SimConst.COL), 10.0).is_empty()


## The flattest dry stretch with nothing standing on it, made level.
func _stretch(S: SimState) -> float:
	if flatCol >= 0:
		return _level(S, flatCol)
	var H := PackedFloat64Array()
	H.resize(SimConst.NC)
	for i in range(SimConst.NC):
		H[i] = WorldTerrain.groundY(S, float(i) * SimConst.COL)
	var best: float = 1.0e9
	var at: int = -1
	for s0 in range(0, SimConst.NC, 8):
		var worst: float = 0.0
		for k in range(-8, LONG):
			var a: int = posmod(s0 + k, SimConst.NC)
			if WorldTerrain.seaAt(S, float(a) * SimConst.COL):
				worst = 1.0e9
				break
			worst = maxf(worst, absf(H[posmod(a + 1, SimConst.NC)] - H[a]))
			if worst >= best:
				break
		if worst < best and _bare(S, s0):
			best = worst
			at = s0
	if at < 0:
		ok(false, "a dry level stretch of %d columns" % LONG)
	flatCol = at
	return _level(S, at)


## `n` places on one surface, dry and bare, each made level (fewer distinct stretches than asked: further along the ones found).
func _spots(S: SimState, surf: String, n: int) -> Array:
	var starts: Array = []
	var s0: int = 0
	while s0 < SimConst.NC and starts.size() < n:
		var good: bool = true
		for k in range(-8, SPAN, 2):
			var x: float = float(posmod(s0 + k, SimConst.NC)) * SimConst.COL
			if WorldTerrain.seaAt(S, x) or WorldContact.surfaceAt(S, x) != surf:
				good = false
				break
		if good and _bare(S, s0, SPAN):
			starts.append(s0)
			s0 += SPAN + 16
		else:
			s0 += 8
	var out: Array = []
	for s in starts:
		out.append(_level(S, s))
	var found: int = out.size()
	var k2: int = 1
	while found > 0 and out.size() < n:
		out.append(SimWrap.wrap(float(out[(out.size() - found) % found]) + BH * float(k2)))
		if out.size() % found == 0:
			k2 += 1
	print("      %s: %d level stretch(es), %d places" % [surf, found, out.size()])
	return out


## Fighter 1 already skidding at `speed` from x, one touch behind them, sent by fighter 0.
func _skid(S: SimState, speed: float, tier: float = 3.0, x: float = NAN) -> void:
	var A = S.fighters[0]
	var f = S.fighters[1]
	var at: float = flatX if is_nan(x) else x
	A.tier = tier
	A.z = 0.0   # on the lane the stretch was levelled on
	A.zT = 0.0
	f.z = 0.0
	f.zT = 0.0
	A.x = SimWrap.wrap(at - 3.0 * BH)
	A.y = WorldTerrain.groundY(S, A.x)
	f.launchBy = A
	f.launchT = 1.0
	f.launchPower = 1.0   # 1.0: the send's power is its speed's (SimBrake.power)
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = at
	f.y = WorldTerrain.groundY(S, at)
	f.vx = speed
	f.vy = 0.0
	f.slide = speed
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 1
	f.jT = 0
	f.jV0 = speed
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	f.slideE = 0.0
	f.slideX0 = at
	f.slideD = 0.0
	f.slideAcc = 0.0
	f.slideEvt = 0.0
	f.slideDmg = 0.0
	f.launchN += 1


## A real throw along the ground: fighter 0 throws fighter 1 (the right stick toward, held to the top stage and let go). True
## once fighter 1 is sent. `held`: fighter 1's LT from the match's first tick.
func _send(S: SimState, tier: float = 3.0, held: bool = false, hashes = null) -> bool:
	DirStick.throwForce = 1
	var A = S.fighters[0]
	var D = S.fighters[1]
	A.tier = tier
	A.z = 0.0
	A.zT = 0.0
	D.z = 0.0
	D.zT = 0.0
	D.x = SimWrap.wrap(flatX + 200.0)
	A.x = SimWrap.wrap(D.x - 95.0)
	var at: float = D.x
	var letGo: int = -1
	var sent: bool = false
	for t in range(200):
		var g: float = WorldTerrain.groundY(S, at)
		D.x = at
		D.y = g
		D.vx = 0.0
		D.vy = 0.0
		A.ki = 100.0
		if t == 0:
			A.y = g
		if letGo < 0 and t > 2 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= 60):
			letGo = t
		var i := SimIntent.new()
		if letGo < 0 or t == letGo:
			i.rsDir = SimStrikeRead.RIGHT
			i.rsLevel = 3 if t >= 60 or letGo >= 0 else 0
			i.rsStart = t == 0
			i.rsHeld = letGo < 0
			i.rsRelease = t == letGo
		S.out.fx.clear()
		S.out.feed.clear()
		_live(S, i, _lt(held))
		if hashes != null:
			var was: bool = S.skidOn
			S.skidOn = false
			hashes.append(String(SimHash.stateHash(S).gameplay))
			S.skidOn = was
		if D.state == "launched":
			sent = true
			break
	DirStick.throwForce = -1
	return sent


func _lt(held: bool, letGo: bool = false, mask: int = -1) -> SimIntent:
	var i := SimIntent.new()
	i.stanceMask = (8 if held else 0) if mask < 0 else mask
	i.brakeHeld = held
	i.brakeLetGo = letGo and not neg
	return i


# ------------------------------------------------------------------ running

## One live tick. While a hit-stop freezes the sim the same intent goes in again, its presses with it, as the host keeps a
## press until a live tick takes it (SimInputHub.consumed). So a tick in these rows is always a live one.
func _live(S: SimState, a: SimIntent, i: SimIntent) -> void:
	for n in range(240):
		if SimCore.step(S, [a, i]):
			return
	ok(false, "the sim stayed frozen for 240 ticks")


## The third wait, as the data reads it: the thrower on their own, and (the "blow" reading) not held by the director's pause.
func _isFree(S: SimState) -> bool:
	var A = S.fighters[0]
	var D = S.fighters[1]
	if D.state == "launched" and D.jContacts > 0 and D.jT + 1 >= BUSY_MAX:
		return true
	return A.stunTicks <= 0 and (A.state == "free" or A.state == "charging") and not (SimSkid.throwerBlow and (S.dirS.ex != null or S.dirS.cool > 0.0))


## Runs fighter 1 until they are no longer sent (or `most` ticks). `plan(t, S, D)` gives their intent for tick t; `chase`, when
## true, has fighter 0 press X on ticks 5 and 25.
## events: {t, text, kind, amount, dur, n, slideD, jT, free (as the tick began), slideD1, jT1 (after it)}
func _run(S: SimState, plan: Callable, most: int = 600, chase: bool = false, hashed: bool = false) -> Dictionary:
	var D = S.fighters[1]
	var r: Dictionary = {"events": [], "end": "", "ticks": 0, "dist": 0.0, "x": 0.0, "hashes": [], "lines": [], "others": [], "ki": D.ki, "bite": 0, "pre": []}
	var px: float = D.x
	var free: bool = false
	var slid: bool = false   # the third wait is read from the first tick on the ground
	for t in range(most):
		var i: SimIntent = plan.call(t, S, D)
		var A = S.fighters[0]
		slid = slid or D.slide > 0.0
		free = free or (slid and _isFree(S))
		var pre: Dictionary = {"slideD": D.slideD, "jT": D.jT, "slide": D.slide, "roll": _rolls(D), "dig": D.skd != null and D.skd.dig, "fallT": D.skd.fallT if D.skd != null else 0}
		r.pre.append(pre)
		var a := SimIntent.new()
		a.light = chase and (t == 5 or t == 25)
		S.out.fx.clear()
		S.out.feed.clear()
		_live(S, a, i)
		slid = slid or D.slide > 0.0
		free = free or (slid and _isFree(S))   # the core reads the thrower after they stepped
		pre["free"] = free
		for e in S.out.fx:
			if String(e.type) == "skid":
				r.events.append({"t": t, "text": String(e.text), "kind": String(e.kind), "amount": float(e.amount), "dur": float(e.dur), "n": int(e.n), "slideD": pre.slideD, "jT": pre.jT, "free": free, "slideD1": D.slideD, "jT1": D.jT})
			else:
				r.others.append("%d %s %.3f %.3f" % [t, String(e.type), float(e.x), float(e.amount)])
		if D.skd != null and D.skd.dig:
			r.bite += 1
		r.dist += absf(SimWrap.sdx(px, D.x))
		px = D.x
		r.ticks = t + 1
		if hashed:
			var was: bool = S.skidOn
			S.skidOn = false   # the same collection as an off run's: the skid's own state left out
			r.hashes.append(String(SimHash.stateHash(S).gameplay))
			S.skidOn = was
		r.lines.append("%.4f %.4f %.4f %s %.3f %.3f %.3f %.3f" % [D.x, D.y, D.slide, String(D.state), D.hp, D.ki, D.slideD, WorldTerrain.groundY(S, D.x)])
		if D.state != "launched":
			break
	r.end = String(D.state)
	r.x = D.x
	r.ki = D.ki
	S.out.fx.clear()
	return r


func _none(_t: int, _S: SimState, _D) -> SimIntent:
	return SimIntent.new()


## In a tumble too fast for a let-go to do anything.
static func _rolls(D) -> bool:
	return D.tumbleT >= 0 and D.slide >= 600.0


## LT from the tick after the first touch (a press made after the send), to the end.
func _hold(_t: int, _S: SimState, D) -> SimIntent:
	return _lt(D.jT >= 1)


## Holds, and lets go on the first tick they dig under v; then nothing. `got`: the speed the sim read there.
func _letUnder(v: float, got: Array = []) -> Callable:
	var st: Array = [false]
	return func(_t: int, _S: SimState, D) -> SimIntent:
		if st[0]:
			return SimIntent.new()
		if D.skd != null and D.skd.dig and D.slide > 0.0 and D.slide < v and not _rolls(D):
			st[0] = true
			got.append(D.slide)
			return _lt(false, true)
		return _lt(D.jT >= 1)


## Holds, and lets go on tick `at`; then nothing.
func _letOn(at: int) -> Callable:
	return func(t: int, _S: SimState, D) -> SimIntent:
		if t < at:
			return _lt(D.jT >= 1)
		return _lt(false, t == at)


## The first tick of a held run on which they dig under v (and a let-go counts): -1 if never.
static func _crossing(r: Dictionary, v: float) -> int:
	for t in range(r.pre.size()):
		if r.pre[t].dig and r.pre[t].slide > 0.0 and r.pre[t].slide < v and not r.pre[t].roll:
			return t
	return -1


## The last tick of a held run on which they dig at v or over (and a let-go counts): -1 if never.
static func _lastOver(r: Dictionary, v: float) -> int:
	for t in range(r.pre.size() - 1, -1, -1):
		if r.pre[t].dig and r.pre[t].slide >= v and not r.pre[t].roll:
			return t
	return -1


static func _count(r: Dictionary, text: String, kind: String = "") -> int:
	var n: int = 0
	for e in r.events:
		if e.text == text and (kind == "" or e.kind == kind):
			n += 1
	return n


static func _first(r: Dictionary, text: String, kind: String = "") -> Dictionary:
	for e in r.events:
		if e.text == text and (kind == "" or e.kind == kind):
			return e
	return {}


## A way out, or the offer of one, before all three waits.
func _early(r: Dictionary) -> int:
	var n: int = 0
	for e in r.events:
		if e.text in ["dig_on", "let_go"] and (e.slideD < PLOUGH or e.jT + 1 < WAIT_MIN or not e.free):
			n += 1
		if e.text == "open" and (e.slideD1 < PLOUGH or e.jT1 + 1 < WAIT_MIN):
			n += 1
	return n


## Ticks from get_up to stop, inclusive; 0 if they didn't get up free.
static func _upTicks(r: Dictionary) -> int:
	var g: Dictionary = _first(r, "get_up")
	var s: Dictionary = _first(r, "stop", "up")
	return int(s.t) - int(g.t) + 1 if not g.is_empty() and not s.is_empty() and r.end == "free" else 0


# ------------------------------------------------------------------ rows

func _off() -> void:
	var S := _mk(false)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 3000.0)
	var a: Dictionary = _run(S, _none)
	ok(S.fighters[1].skd == null and a.events.is_empty(), "off: no skid state and no skid event")
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var b: Dictionary = _run(S, _hold)
	ok(b.events.is_empty() and a.lines == b.lines and a.others == b.others and a.ticks > 5, "off: LT held changes nothing (%d ticks, %.1f bh, %s)" % [a.ticks, a.dist / BH, a.end])
	SimCore.dispose(S)


func _nothingPressed() -> void:
	for speed in [0.0, 900.0, 1800.0, 3000.0, 4800.0]:   # 0: a real throw
		for chase in [false, true]:
			var out: Array = []
			for on in [false, true]:
				var S := _mk(on)
				flatX = _stretch(S)
				var pre: Array = []
				if speed > 0.0:
					_skid(S, speed)
				else:
					_send(S, 3.0, false, pre)
				var r: Dictionary = _run(S, _none, 600, chase, true)
				pre.append_array(r.hashes)
				r.hashes = pre
				out.append(r)
				SimCore.dispose(S)
			var a: Dictionary = out[0]
			var b: Dictionary = out[1]
			var same: bool = a.hashes == b.hashes and a.lines == b.lines and a.others == b.others and a.ticks > 5
			ok(same, "SK-1 %s, nothing pressed, %s: on and off the same every tick (%d ticks, %.1f bh, ended %s)" % ["a throw" if speed == 0.0 else "%d u/s" % int(speed), "chased with X" if chase else "not chased", b.ticks, b.dist / BH, b.end])
	var held: Array = []
	for plan in [_none, _hold]:
		var S2 := _mk(true)
		flatX = _stretch(S2)
		_skid(S2, 3000.0)
		held.append(_run(S2, plan))
		SimCore.dispose(S2)
	ok(held[0].lines != held[1].lines and held[1].dist < held[0].dist, "SK-1 the other case: LT held on the same spot differs (%.1f bh against %.1f)" % [held[1].dist / BH, held[0].dist / BH])


## Real throws, tiers 1 to 4: what SK-3 and SK-2 ask, at the speeds a throw has.
func _throws() -> void:
	for tier in [1.0, 2.0, 3.0, 4.0]:
		var S := _mk(true)
		flatX = _stretch(S)
		if not _send(S, tier):
			ok(false, "a throw at tier %d sends" % int(tier))
			SimCore.dispose(S)
			continue
		var snap := NetSnapshot.take(S)
		var probe: Dictionary = _run(S, _hold)
		var bite: int = int(_first(probe, "dig_on").get("t", -1))
		var at: int = _crossing(probe, UP)
		var atBite: float = float(probe.pre[bite].slide) if bite >= 0 else 0.0
		var over: int = _lastOver(probe, UP)
		NetSnapshot.restore(S, snap)
		var up: Dictionary = _run(S, _letOn(at))
		var g: Dictionary = _first(up, "let_go")
		ok(_count(up, "get_up") == 1 and _upTicks(up) > 0 and _upTicks(up) <= 12 and _early(up) == 0, "SK-3 throw, tier %d: LT bites on tick %d at %d u/s; let go on the first tick under 1,200 (read %d): up and free in %d ticks (%.1f bh)" % [int(tier), bite, int(atBite), int(g.get("amount", 0.0)), _upTicks(up), up.dist / BH])
		if over >= 0:
			NetSnapshot.restore(S, snap)
			var fall: Dictionary = _run(S, _letOn(over))
			var g2: Dictionary = _first(fall, "let_go")
			ok(_count(fall, "fall") == 1 and _count(fall, "get_up") == 0 and float(g2.get("amount", 0.0)) >= UP, "SK-3 throw, tier %d: let go on the last digging tick at or over 1,200 (read %d): the fall (ended %s)" % [int(tier), int(g2.get("amount", 0.0)), fall.end])
		else:
			ok(tier == 1.0, "SK-3 throw, tier %d: already under the line when LT first bites, so there is no fall to show" % int(tier))
		NetSnapshot.restore(S, snap)
		S.fighters[0].stunTicks = 40   # the thrower, the real one, still busy
		var busy: Dictionary = _run(S, _hold)
		var d0: Dictionary = _first(busy, "dig_on")
		ok(d0.is_empty() and probe.pre.size() > 0 or (not d0.is_empty() and int(d0.t) >= 39 and bool(d0.free)), "SK-2 throw, tier %d, the thrower staggered 40 ticks: LT doesn't bite before they're free (%s)" % [int(tier), "never" if d0.is_empty() else "tick %d" % int(d0.t)])
		SimCore.dispose(S)


func _ploughing() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var scripts: Array = []
	for k in range(1, 41):
		scripts.append(_letOn(k))
	for every in [2, 6, 12]:
		var half: int = maxi(1, every / 2)
		scripts.append(func(t: int, _S: SimState, D) -> SimIntent: return _lt(D.jT >= 1 and t % every < half, t % every == half))
	for stick in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		scripts.append(func(_t: int, _S: SimState, D) -> SimIntent:
			var i: SimIntent = _lt(D.jT >= 1)
			i.mx = stick.x
			i.my = stick.y
			return i)
	var early: int = 0
	var bites: int = 0
	var bitBusy: int = 0   # of them with the thrower staggered
	var onTime: int = 0
	var offTime: int = 0
	var fiveLast: int = 0
	for speed in [1500.0, 3000.0, 5000.0, 5700.0]:
		for hold in [0, 40]:   # the thrower free at once, or staggered for 40 ticks
			for s in range(scripts.size() if speed == 3000.0 or speed == 5700.0 else 0):
				NetSnapshot.restore(S, snap)
				_skid(S, speed)
				S.fighters[0].stunTicks = hold
				var r: Dictionary = _run(S, scripts[s], 70)
				early += _early(r)
				bites += _count(r, "dig_on")
				bitBusy += _count(r, "dig_on") if hold > 0 else 0
			NetSnapshot.restore(S, snap)
			_skid(S, speed)
			S.fighters[0].stunTicks = hold
			var h: Dictionary = _run(S, _hold)
			var wait: int = WAIT_MAX if speed >= SimBrake.fullSpeed else WAIT_MIN
			var due: int = -1
			for t in range(h.pre.size()):
				var p: Dictionary = h.pre[t]
				if p.free and p.slideD >= PLOUGH and p.jT + 1 >= wait and p.slide > 0.0:
					due = t
					break
			var d: Dictionary = _first(h, "dig_on")
			# between the two ends the send's wait is its power's: the bite is then on the later of 5 bh and a wait from 8 to 20
			var exact: bool = speed <= 3000.0 or speed >= SimBrake.fullSpeed
			var fine: bool = due < 0 if d.is_empty() else ((absi(int(d.t) - due) <= 1) if exact else (int(d.t) >= due - 1 and int(d.jT) <= maxi(WAIT_MAX, _firstAt(h, PLOUGH)) + 1))
			onTime += 1 if fine else 0
			offTime += 0 if fine else 1
			if not d.is_empty() and hold == 0 and int(d.jT) + 1 > wait and d.slideD >= PLOUGH and d.slideD < PLOUGH + 1.0 * BH:
				fiveLast += 1
			if not fine:
				print("      off: %d u/s, stagger %d: bit on %s, due %d" % [int(speed), hold, str(d.get("t", "never")), due])
	ok(bites >= 60 and bitBusy > 0 and early == 0, "SK-2: %d bites over taps, every let-go tick 1 to 40 and three sticks (%d with the thrower busy); a bite, a let-go or an open before the three waits: %d" % [bites, bitBusy, early])
	ok(offTime == 0, "SK-2: with LT held the dig bites on the first tick all three are true, within 1 (%d of %d runs)" % [onTime, onTime + offTime])
	ok(fiveLast > 0, "SK-2: a short wait where 5 bh comes true last: the dig waits for the ground ploughed (%d run(s))" % fiveLast)
	NetSnapshot.restore(S, snap)
	_skid(S, 900.0)
	var s: Dictionary = _run(S, _hold)
	ok(s.events.is_empty() and s.dist < PLOUGH + 1.0 * BH, "SK-2: a skid under 5 bh (%.1f) never opens: no skid event" % [s.dist / BH])
	SimCore.dispose(S)


## The two readings of the third wait (data ways.waits.thrower), on real throws: "blow" waits for the pause after the launch
## as well, "free" does not. Both bite, neither before its own reading is true; a thrower held busy opens it at tick 40.
func _thirdWait() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var was: bool = SimSkid.throwerBlow
	var said: Array = []
	var fine: bool = was   # the data's default is "blow"
	var later: int = 0
	for tier in [2.0, 3.0, 4.0]:
		var at: Array = []
		for blow in [true, false]:
			NetSnapshot.restore(S, snap)
			SimSkid.throwerBlow = blow
			_send(S, tier)
			var r: Dictionary = _run(S, _hold)
			var d: Dictionary = _first(r, "dig_on")
			at.append(int(d.get("t", -1)))
			fine = fine and not d.is_empty() and d.free and _early(r) == 0
		fine = fine and at[0] >= at[1]
		later += 1 if at[0] > at[1] else 0
		said.append("tier %d: %d and %d" % [int(tier), at[0], at[1]])
	SimSkid.throwerBlow = was
	ok(fine and later > 0, "the third wait, LT bites on tick (a blow could land, on their own) %s; later on %d of 3" % ["; ".join(said), later])
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	S.fighters[0].stunTicks = 200
	var held: Dictionary = _run(S, _hold, 90)
	var h: Dictionary = _first(held, "dig_on")
	ok(not h.is_empty() and int(h.jT) + 1 == BUSY_MAX, "SK-2: the thrower held busy throughout: LT bites on tick 40 of the skid (%s)" % ("never" if h.is_empty() else str(int(h.jT) + 1)))
	SimCore.dispose(S)


## The first jT at which they had ploughed d.
static func _firstAt(r: Dictionary, d: float) -> int:
	for p in r.pre:
		if p.slideD >= d:
			return int(p.jT)
	return 1 << 20


## An entry speed whose dig has its first tick under the line on the ground between lo and hi.
func _between(S: SimState, snap: NetSnapshot, lo: float, hi: float) -> float:
	for k in range(30):
		var v: float = 1800.0 + 100.0 * float(k)
		NetSnapshot.restore(S, snap)
		_skid(S, v)
		var r: Dictionary = _run(S, _hold)
		var first: int = _crossing(r, UP)
		if first >= 0 and r.pre[first].slide >= lo and r.pre[first].slide < hi:
			return v
	ok(false, "an entry speed whose dig passes %d to %d on the ground" % [int(lo), int(hi)])
	return 3000.0


func _getUp() -> void:
	var S := _mk(true)
	var spots: Dictionary = {"rock": _spots(S, "rock", 10), "soil": _spots(S, "soil", 10)}
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	for tier in [2.0, 3.0, 4.0]:
		for surf in ["rock", "soil"]:
			var list: Array = spots[surf]
			var up: int = 0
			var fell: int = 0
			var slowest: int = 0
			var order: int = 0
			var low: Array = [1.0e9, 0.0]
			var high: Array = [1.0e9, 0.0]
			for k in range(list.size()):
				var speed: float = 2400.0 + 160.0 * float(k)
				NetSnapshot.restore(S, snap)
				_skid(S, speed, tier, float(list[k]))
				var probe: Dictionary = _run(S, _hold)
				var at: int = _crossing(probe, UP)
				if at <= 0:
					continue
				NetSnapshot.restore(S, snap)
				_skid(S, speed, tier, float(list[k]))
				var r: Dictionary = _run(S, _letOn(at))
				if _upTicks(r) > 0:
					up += 1
					slowest = maxi(slowest, _upTicks(r))
					var g: Dictionary = _first(r, "get_up")
					var names: Array = []
					for e in r.events:
						if e.t == g.t:
							names.append(e.text)
					order += 1 if names == ["dig_off", "let_go", "get_up", "close"] else 0
					var v: float = float(_first(r, "let_go").amount)
					low = [minf(low[0], v), maxf(low[1], v)]
				var over: int = _lastOver(probe, UP)
				if over < 0:
					continue
				NetSnapshot.restore(S, snap)
				_skid(S, speed, tier, float(list[k]))
				var a: Dictionary = _run(S, _letOn(over))
				var w: float = float(_first(a, "let_go").get("amount", 0.0))
				if _count(a, "fall") == 1 and _count(a, "let_go", "fall") == 1 and _count(a, "get_up") == 0 and w >= UP:
					fell += 1
					high = [minf(high[0], w), maxf(high[1], w)]
			ok(list.size() == 10 and up == 10 and slowest <= 12 and order == 10, "SK-3 %s, tier %d, first tick under 1,200 (read %d to %d): %d of 10 up, in control in %d ticks at most; dig_off, let_go, get_up, close on the tick in %d" % [surf, int(tier), int(low[0]), int(low[1]), up, slowest, order])
			ok(fell == 10, "SK-3 %s, tier %d, last tick at or over 1,200 (read %d to %d): %d of 10 fall" % [surf, int(tier), int(high[0]), int(high[1]), fell])
	var legs: Array = []
	var entry: float = _between(S, snap, HURT_UP + 20.0, UP - 20.0)
	for row in [[0, UP], [2, UP], [2, HURT_UP]]:   # [the legs' stage, let go on the first tick under]
		NetSnapshot.restore(S, snap)
		_skid(S, entry)
		var D = S.fighters[1]
		if int(row[0]) == 2:   # the wear as well: the stage is read from it (SimWounds.updateStages)
			D.wear[SimWounds.LEGS] = int((D.wd.stageAt[1] + D.wd.stageAt[2]) / 2)
			D.breathT = S.T + 100.0
		D.stage[SimWounds.LEGS] = int(row[0])
		var r: Dictionary = _run(S, _letUnder(float(row[1])))
		legs.append([_count(r, "get_up"), _count(r, "fall")])
	ok(legs == [[1, 0], [0, 1], [1, 0]], "SK-3 legs: under 1,200 a sound leg gets up and a battered one falls; under 900 the battered one gets up (%s)" % str(legs))
	var shipped: float = SimSkid.fallMul
	var hands: Array = []
	for lim in [0.0, 2.0]:
		SimSkid.fallMul = lim
		for row in [[0, 2400.0, 1.0e9], [0, 1200.0, 2400.0], [2, 1800.0, 2400.0]]:   # [the legs' stage, let go on the first dig tick at or over, and under]
			NetSnapshot.restore(S, snap)
			_skid(S, 5200.0)
			var D = S.fighters[1]
			if int(row[0]) == 2:
				D.wear[SimWounds.LEGS] = int((D.wd.stageAt[1] + D.wd.stageAt[2]) / 2)
				D.breathT = S.T + 100.0
				D.stage[SimWounds.LEGS] = 2
			var st: Array = [false]
			var r: Dictionary = _run(S, func(_t: int, _S: SimState, d) -> SimIntent:
				if st[0]:
					return SimIntent.new()
				if d.skd.dig and d.slide >= float(row[1]) and d.slide < float(row[2]):
					st[0] = true
					return _lt(false, true)
				return _lt(d.jT >= 1))
			hands.append([_count(r, "let_go", "hand"), _count(r, "fall")])
	SimSkid.fallMul = shipped
	ok(shipped == 0.0 and hands.slice(0, 3) == [[0, 1], [0, 1], [0, 1]], "SK-3 too fast, no limit as shipped: at the line or faster is the fall, however fast (2,400 and over; 1,800 with a battered leg) (%s)" % str(hands.slice(0, 3)))
	ok(hands.slice(3) == [[1, 0], [0, 1], [1, 0]], "SK-3 too fast, a limit of twice the line set: at it or over only the flung hand, under it the fall (%s)" % str(hands.slice(3)))
	NetSnapshot.restore(S, snap)
	_skid(S, 5200.0)
	var tries: Array = [0]
	var twice: Dictionary = _run(S, func(_t: int, _S: SimState, d) -> SimIntent:
		if tries[0] < 2 and d.skd.dig and d.slide >= UP:
			tries[0] += 1
			return _lt(false, true)
		return _lt(d.jT >= 1))
	ok(tries[0] == 2 and _count(twice, "fall") == 1 and _count(twice, "let_go", "spent") == 1 and _count(twice, "let_go", "hand") == 0, "SK-3 the fall is once a skid: too fast a second time is nothing but the flung hand (%d fall, %d spent)" % [_count(twice, "fall"), _count(twice, "let_go", "spent")])
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var none: Dictionary = _run(S, _none)
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var dug: Dictionary = _run(S, _hold)
	var drain: float = (100.0 - dug.ki) / maxf(1.0, float(dug.bite))
	ok(dug.dist < none.dist * 0.85 and dug.end == "free" and not _first(dug, "stop", "dug").is_empty() and none.end != "free", "dug to the stop: %.1f bh and %d ticks, free on the stop, against %.1f and %d ending %s with nothing pressed" % [dug.dist / BH, dug.ticks, none.dist / BH, none.ticks, none.end])
	ok(absf(drain - 20.0 / 60.0) < 0.02, "the dig drains %.3f energy a biting tick (20 a second)" % drain)
	SimCore.dispose(S)


## SK-5, on real throws: taps of 3 ticks every 6, from each of six starts.
func _taps() -> void:
	for tier in [1.0, 2.0, 3.0, 4.0]:
		var S := _mk(true)
		flatX = _stretch(S)
		_send(S, tier)
		var snap := NetSnapshot.take(S)
		var rows: Array = []
		var good: int = 0
		var withBand: int = 0
		var falls: int = 0
		for off in range(6):
			NetSnapshot.restore(S, snap)
			var band: Array = [0, -1]   # let-goes in the falling speeds; the first good one after them
			var r: Dictionary = _run(S, func(t: int, _S: SimState, D) -> SimIntent:
				var ph: int = posmod(t - off, 6)
				if ph == 3 and D.skd.dig and D.slide > 0.0 and D.skd.fallT == 0 and D.skd.stopT == 0:
					if D.slide >= UP:
						band[0] += 1
					elif D.slide < UP and band[1] < 0 and not _rolls(D):
						band[1] = t
				return _lt(D.jT >= 1 and ph < 3, ph == 3))
			var n: int = _count(r, "fall")
			var want: int = 1 if band[0] > 0 else 0
			var g: Dictionary = _first(r, "get_up")
			var fine: bool = n == want and (band[1] < 0 or (not g.is_empty() and int(g.t) == band[1] and r.end == "free"))
			good += 1 if fine else 0
			withBand += 1 if band[0] > 0 else 0
			falls += n
			rows.append("%d:%d/%d" % [off, n, want])
		var expect: bool = (withBand == 0) if tier == 1.0 else withBand > 0
		ok(good == 6 and expect, "SK-5 throw, tier %d, six starts: falls seen/due %s; one fall when a tap lands in the falling speeds, then the first good tap gets up (%d of 6; %d fall(s))" % [int(tier), " ".join(rows), good, falls])
		SimCore.dispose(S)


## The speed one tick takes off them with `i`, over what it takes with nothing pressed, as a multiple of the ground's own friction
## (1.7 while LT bites); -1 where the tick doesn't stay on the ground both ways. The state is put back.
func _grip(S: SimState, i: SimIntent) -> float:
	var here := NetSnapshot.take(S)
	var v0: float = S.fighters[1].slide
	var fric: float = (WorldSlide.MU * WorldContact._brake(S, S.fighters[1].x) + WorldSlide.KV * v0) / 60.0
	if S.fighters[1].tumbleT >= 0:
		fric *= WorldContact.K_TUMBRAKE   # a tumble brakes at its own rate, and LT bites 1.7 of that
	var got: Array = []
	for press in [i, SimIntent.new()]:
		_live(S, SimIntent.new(), press)
		var D = S.fighters[1]
		got.append(v0 - D.slide if D.slide > 0.0 and D.state == "launched" and S.dirS.stop <= 0.0 else -1.0e9)
		NetSnapshot.restore(S, here)
	if v0 <= 0.0 or got[0] < -1.0e8 or got[1] < -1.0e8:
		return -1.0
	return 1.0 + (got[0] - got[1]) / maxf(1.0e-6, fric)


func _ownFinger() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var whats: Array = [
		["RT, the finger still on LT", func(i: SimIntent, _D) -> void: i.stanceMask = 4],
		["LB, the finger still on LT", func(i: SimIntent, _D) -> void: i.stanceMask = 1],
		["a transformation", func(i: SimIntent, _D) -> void:
			i.stanceMask = 0
			i.transform = true],
		["a stagger", func(_i: SimIntent, D) -> void: D.stunTicks = maxi(D.stunTicks, 2)],
		["a lost pad (everything let go, no edge)", func(i: SimIntent, _D) -> void: SimIntent.clearIntent(i)],
	]
	for w in whats:
		var lost: bool = String(w[0]).begins_with("a lost")
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		var st: Array = [-1, 0.0, 0, 0]   # the first interrupted tick; the grip read on it; ticks interrupted on the ground; of them digging
		var done: Array = [false]
		var r: Dictionary = _run(S, func(t: int, st_: SimState, D) -> SimIntent:
			if done[0]:
				return SimIntent.new()
			var i: SimIntent = _lt(D.jT >= 1)
			if st[0] < 0 and D.skd.dig and D.slide > 0.0 and D.slide < 2200.0 and not _rolls(D):
				st[0] = t
			if st[0] >= 0 and t - st[0] < 6:
				w[1].call(i, D)
				if t > st[0] and st[1] <= 0.0 and D.slide > 0.0:
					st[1] = _grip(st_, i)
				if D.slide > 0.0 and t > st[0]:   # (what the fighter shows on the first interrupted tick is still the tick before)
					st[2] += 1
					st[3] += 1 if D.skd.dig else 0
				return i
			if D.skd.dig and D.slide > 0.0 and D.slide < UP and not _rolls(D):
				done[0] = true
				return _lt(false, true)
			return i)
		var held: bool = (st[3] == 0 and absf(st[1] - 1.0) < 0.05) if lost else (absf(st[1] - 1.7) < 0.05 and st[3] >= st[2] - 1)
		ok(st[0] >= 0 and held and _count(r, "let_go") == 1 and _count(r, "fall") == 0 and _count(r, "get_up") == 1 and r.end == "free", "SK-6 %s, mid-dig: %s (the ground slows %.2f times); nothing else happens, and their own let-go after it gets them up" % [w[0], "the dig stops with no try" if lost else "the dig holds", st[1]])
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var rt: Dictionary = _run(S, func(t: int, _S: SimState, D) -> SimIntent:
		if D.skd.dig and D.slide > 0.0 and D.slide < UP and not _rolls(D):
			return _lt(false, true, 4)
		return _lt(t >= 12, false, 4))
	ok(_count(rt, "dig_on") >= 1 and _count(rt, "get_up") == 1, "SK-6 RT held as they're thrown, then LT: it digs, and letting go gets them up")
	var dug: int = 0
	var got: int = 0
	var fell: int = 0
	var quiet: int = 0
	for k in range(10):
		var rows: Array = []
		for way in ["under", "over", "ploughing"]:   # where the finger that was there before the throw comes off
			NetSnapshot.restore(S, snap)
			_live(S, SimIntent.new(), _lt(true))   # LT down before the send
			_skid(S, 2600.0 + 220.0 * float(k))
			var let: Array = [false]
			var r: Dictionary = _run(S, func(t: int, _S: SimState, D) -> SimIntent:
				var now: bool = t == 3 if way == "ploughing" else (D.skd.dig and D.slide > 0.0 and ((D.slide < UP and not _rolls(D)) if way == "under" else D.slide >= UP))
				if not let[0] and now:
					let[0] = true
					return _lt(false, true)
				return _lt(not let[0]))
			rows.append(r if let[0] else {})
		if rows.has({}):
			continue
		dug += 1 if _count(rows[0], "dig_on") > 0 else 0
		got += 1 if _count(rows[0], "get_up") == 1 and _count(rows[0], "fall") == 0 else 0
		fell += 1 if _count(rows[1], "fall") == 1 and _count(rows[1], "get_up") == 0 else 0
		quiet += 1 if _count(rows[2], "dig_on") + _count(rows[2], "let_go") + _count(rows[2], "fall") + _count(rows[2], "get_up") == 0 else 0
	ok(dug == 10 and got == 10 and fell == 10 and quiet == 10, "SK-6 a hold from before the throw counts like any other: digs %d of 10; let go under the line they get up %d of 10; over it they fall %d of 10; let go while still ploughing, nothing %d of 10" % [dug, got, fell, quiet])
	SimCore.dispose(S)
	var T := _mk(true)
	flatX = _stretch(T)
	_send(T, 3.0, true)
	var lt: Array = [false]
	var th: Dictionary = _run(T, func(_t: int, _S: SimState, D) -> SimIntent:
		if not lt[0] and D.skd.dig and D.slide > 0.0 and D.slide < UP and not _rolls(D):
			lt[0] = true
			return _lt(false, true)
		return _lt(not lt[0]))
	ok(lt[0] and _count(th, "dig_on") >= 1 and _count(th, "let_go") == 1 and _count(th, "get_up") == 1, "SK-6 a real throw with LT held since before it: it digs, and letting go gets them up")
	SimCore.dispose(T)


func _noEnergy() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 3000.0)
	var full: float = -1.0
	var dry: float = -1.0
	var free_: float = -1.0
	for t in range(200):
		var D = S.fighters[1]
		if D.state != "launched":
			break
		if D.skd.dig and D.slide > 0.0:
			full = _grip(S, _lt(true))
			var ki: float = S.fighters[1].ki
			S.fighters[1].ki = 0.0
			dry = _grip(S, _lt(true))
			free_ = _grip(S, SimIntent.new())
			S.fighters[1].ki = ki
			if full > 0.0 and dry > 0.0 and free_ > 0.0:
				break
		_live(S, SimIntent.new(), _lt(D.jT >= 1))
	ok(absf(full - 1.7) < 0.05 and absf(dry - 1.35) < 0.05 and absf(free_ - 1.0) < 0.05, "the ground slows them %.2f times while LT bites, %.2f with no energy, %.2f with nothing pressed" % [full, dry, free_])
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var plan: Callable = _letUnder(550.0)
	var r: Dictionary = _run(S, func(t: int, st: SimState, D) -> SimIntent:
		D.ki = 0.0
		return plan.call(t, st, D))
	ok(_count(r, "get_up") == 1 and r.end == "free", "no energy: a let-go under 600 still stands them up")
	SimCore.dispose(S)


## A body already tumbling fast, and the roll at a slide's end.
func _tumbling() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 2400.0)
	S.fighters[1].tumbleT = 0
	var st: Array = [0, 0.0, 0, false]   # the step; the grip read; ticks "open" while rolling fast; hands off seen
	var r: Dictionary = _run(S, func(_t: int, st_: SimState, D) -> SimIntent:
		if D.skd.open and D.tumbleT >= 0 and D.slide >= 600.0:
			st[2] += 1
		if st[0] == 0:
			if D.skd.dig and D.tumbleT >= 0 and D.slide > 600.0:
				st[1] = _grip(st_, _lt(true))
				if st[1] > 0.0:
					st[3] = SimSkid.handsOff(st_, st_.fighters[1])
					st[0] = 1
					return _lt(false, true)
			return _lt(D.jT >= 1)
		if st[0] == 1:   # up for two ticks, then a new press
			st[0] = 2
			return SimIntent.new()
		if D.skd.dig and D.slide > 0.0 and D.slide < 590.0:
			st[0] = 3
			return _lt(false, true)
		return _lt(st[0] == 2))
	ok(st[0] == 3 and absf(st[1] - 1.7) < 0.05 and st[3] and st[2] == 0, "tumbling over 600 with LT down: the ground slows %.2f times, hands off, and never open" % st[1])
	ok(_count(r, "let_go", "tumble") == 1 and _count(r, "fall") == 0 and _count(r, "dig_on") == 2 and _count(r, "get_up") == 1 and r.end == "free", "a let-go in it does nothing (no fall), a new press digs again, and under 600 letting go gets them up (ended %s)" % r.end)
	var roll: Array = []
	for lt in [false, true]:
		NetSnapshot.restore(S, snap)
		_skid(S, 1500.0)
		var seen: Array = [0, 0]   # ticks under 600: rolling, not rolling
		_run(S, func(_t: int, _S: SimState, D) -> SimIntent:
			if D.slide > 0.0 and D.slide < 590.0 and (not lt or D.skd.dig):
				seen[0 if D.tumbleT >= 0 else 1] += 1
			return _lt(lt and D.jT >= 1))
		roll.append(seen)
	ok(roll[0][0] > 0 and roll[1][0] <= 1 and roll[1][1] > 0, "under 600: nothing pressed they roll (%d ticks); with LT biting they aren't shown rolling (%d of %d)" % [roll[0][0], roll[1][0], roll[1][0] + roll[1][1]])
	NetSnapshot.restore(S, snap)
	_skid(S, 1500.0)
	S.fighters[0].stunTicks = 28   # the thrower busy until after the roll has begun
	var late: Array = [false, false]
	var r2: Dictionary = _run(S, func(_t: int, _S: SimState, D) -> SimIntent:
		if D.skd.dig and late[0] and D.tumbleT < 0 and not late[1]:
			late[1] = true
			return _lt(false, true)
		if D.tumbleT >= 0 and not D.skd.dig:
			late[0] = true
		return _lt(D.jT >= 1 and not late[1]))
	ok(late[0] and late[1] and _count(r2, "get_up") == 1 and r2.end == "free", "already rolling when the dig bites: it stands them out of the roll, and letting go gets them up (%s)" % r2.end)
	SimCore.dispose(S)


## At every tick of a dig, what a let-go would do, against what `open` said after the tick before.
func _openClose() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 3200.0)
	var first: Dictionary = _run(S, _hold)
	var o: int = int(_first(first, "open").get("t", -1))
	var where: float = float(first.lines[o].split(" ")[0]) if o >= 0 else 0.0
	var tally: Array = [0, 0, 0]   # ticks open and a let-go gets up; shut and it doesn't; the two differ
	var opens: Array = []
	for way in ["level", "dip", "fall"]:
		var dip: bool = way == "dip"
		var speed: float = 2200.0 if way == "fall" else 3200.0
		var tried: Array = [false]   # the "fall" run's first let-go, made fast
		NetSnapshot.restore(S, snap)
		if dip:   # a step down in the ground ahead of where it first opened: they leave it, and land again
			var c0: int = int(floor(SimWrap.wrap(where + 1.5 * BH) / SimConst.COL))
			for k in range(10):
				S.deform[posmod(c0 + k, SimConst.NC)] -= 90.0
		_skid(S, speed)
		var said: Array = []
		for t in range(300):
			var D = S.fighters[1]
			if D.state != "launched":
				break
			if D.skd.down:
				var here := NetSnapshot.take(S)
				S.out.fx.clear()
				_live(S, SimIntent.new(), _lt(false, true))
				var got: bool = false
				for e in S.out.fx:
					got = got or (String(e.type) == "skid" and String(e.text) == "get_up")
				NetSnapshot.restore(S, here)
				D = S.fighters[1]
				tally[0 if got and D.skd.open else (1 if not got and not D.skd.open else 2)] += 1
			S.out.fx.clear()
			if way == "fall" and D.skd.dig and not tried[0]:
				tried[0] = true
				_live(S, SimIntent.new(), _lt(false, true))
			else:
				_live(S, SimIntent.new(), _lt(D.jT >= 1))
			for e in S.out.fx:
				if String(e.type) == "skid" and (String(e.text) == "open" or String(e.text) == "close"):
					said.append(String(e.text))
		opens.append(said)
	ok(tally[0] > 0 and tally[1] > 0 and tally[2] == 0, "open: of %d ticks with LT down (the waits ending, a hop landing and a fall ending among them) a let-go got them up exactly when open said so (%d open, %d shut, %d differing)" % [tally[0] + tally[1] + tally[2], tally[0], tally[1], tally[2]])
	var turns: bool = true
	for said in opens.slice(0, 2):
		turns = turns and said.size() >= 2 and said.size() % 2 == 0
		for n in range(said.size()):
			turns = turns and said[n] == ("open" if n % 2 == 0 else "close")
	ok(turns and opens[1].size() > opens[0].size(), "open and close take turns and end closed: %s on the level, %s over a step down" % [str(opens[0]), str(opens[1])])
	SimCore.dispose(S)


func _keepAndDash() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 3000.0)
	var seen: Dictionary = {"before": [], "dig": [], "up": [], "free": []}
	var st: Array = [false, -1]
	for t in range(300):
		var D = S.fighters[1]
		var i := SimIntent.new()
		if not st[0]:
			i = _lt(D.jT >= 1)
			if D.skd.dig and D.slide > 0.0 and D.slide < UP and not _rolls(D):
				st[0] = true
				i = _lt(false, true)
		_live(S, SimIntent.new(), i)
		var k: int = SimSkid.keepLife(S, D, 36)
		if D.state == "launched":
			seen["up" if D.skd.stopT > 0 else ("dig" if D.skd.dig else "before")].append(k)
		else:
			st[1] += 1
			seen["free"].append(k)
			if st[1] >= 2:
				break
	var climb: bool = seen.up.size() == 11 and seen.up[0] == 21 and seen.up[10] == 31
	ok(seen.before.size() > 0 and seen.before.count(36) == seen.before.size() and seen.dig.size() > 0 and seen.dig.count(20) == seen.dig.size() and climb and seen.free == [32, 32, 36], "keep: 36 (as it was) before the dig, 20 while it bites, 21 rising to 31 through the get-up, 32 on the tick of control, then as it was (%s ... %s)" % [str(seen.up.slice(0, 3)), str(seen.free)])
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var dug: Dictionary = _run(S, _hold)
	ok(dug.end == "free" and SimSkid.keepLife(S, S.fighters[1], 36) == 20, "keep: dug to the stop, 20 on the tick of control")
	# an LT still held: no dash until it is pressed again
	var go := func(held: bool) -> SimIntent:
		var i: SimIntent = _lt(held)
		i.mx = 1.0
		i.dash = true
		return i
	var speeds: Array = []
	var dashes: Array = []
	for again in [false, true]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		var r: Dictionary = _run(S, _letUnder(UP))
		var D = S.fighters[1]
		# pressed as they get up: the finger is back on LT before control
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		var at: int = int(_first(r, "let_go").get("t", 0))
		for t in range(at + 14):
			D = S.fighters[1]
			_live(S, SimIntent.new(), _lt(D.jT >= 1) if t < at else (_lt(false, true) if t == at else _lt(true)))
		if again:
			_live(S, SimIntent.new(), _lt(false))
		for t in range(20):
			_live(S, SimIntent.new(), go.call(true))
		D = S.fighters[1]
		speeds.append(SimDetMath.hypot(D.vx, D.vy))
		dashes.append(D.input.dash)
	ok(dashes == [false, true] and speeds[1] > speeds[0] * 1.2, "dash: held on from the skid it doesn't dash (%.0f u/s); let up and pressed again it does (%.0f u/s)" % [speeds[0], speeds[1]])
	SimCore.dispose(S)


## Presses made while they can't act: the rival held beside them (in reach), the first comes out on the tick of control.
## Needs the two director lines (exchange.gd's queue, stick.gd's held flick).
func _kept() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 3000.0)
	var probe: Dictionary = _run(S, _letUnder(UP))
	var at: int = int(_first(probe, "let_go").get("t", -1))
	var up: int = int(_first(probe, "stop").get("t", -1))
	var got: Dictionary = {}
	for row in [["nothing", 9999, false], ["X 10 ticks before the let-go", at - 10, false], ["X 3 ticks into the get-up", at + 3, false], ["X 22 ticks before the let-go", at - 22, false], ["a flick 10 ticks before the let-go", at - 10, true]]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		var press: int = int(row[1])
		var out: int = -1
		var freed: int = -1
		for t in range(up + 12):
			var A = S.fighters[0]
			var D = S.fighters[1]
			A.x = SimWrap.wrap(D.x - 1.0 * BH)   # the rival stays beside them, so the press is in reach
			A.y = WorldTerrain.groundY(S, A.x)
			A.hp = 100000.0
			var i: SimIntent = SimIntent.new()
			if t < at:
				i = _lt(D.jT >= 1)
			elif t == at:
				i = _lt(false, true)
			if not row[2]:
				i.light = t == press
			elif t == press or t == press + 1:
				i.rsDir = SimStrikeRead.LEFT
				i.rsStart = t == press
				i.rsHeld = t == press
				i.rsRelease = t != press
			_live(S, SimIntent.new(), i)
			D = S.fighters[1]
			if freed < 0 and D.state != "launched":
				freed = t
			if out < 0 and freed >= 0 and (D.state != "free" or (S.dirS.ex != null and S.dirS.ex.A == D)):
				out = t - freed
		got[row[0]] = out
	var fine: bool = got["nothing"] == -1 and got["X 22 ticks before the let-go"] == -1
	for k in ["X 10 ticks before the let-go", "X 3 ticks into the get-up", "a flick 10 ticks before the let-go"]:
		fine = fine and got[k] >= 0 and got[k] <= 1
	ok(at > 0 and up == at + 11 and fine, "kept: ticks from control to the blow (-1: none): %s" % str(got))
	SimCore.dispose(S)


func _hands() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var tally: Dictionary = {}
	var note := func(k: String, v: bool) -> void:
		var a: Array = tally.get(k, [0, 0])
		a[0 if v else 1] += 1
		tally[k] = a
	# a fall, held again after it, then a get-up
	_skid(S, 3200.0)
	var step: Array = [0]
	var freed: Array = [-1]
	var D = S.fighters[1]
	var t: int = 0
	while t < 400 and (freed[0] < 0 or t < freed[0] + 30):
		var i := SimIntent.new()
		match step[0]:
			0:
				i = _lt(t >= 1)
				if D.skd.dig and D.slide > 0.0 and D.slide < 1900.0:
					step[0] = 1
					i = _lt(false, true)
			1:   # flat, LT up
				if D.skd.fallT <= 8:
					step[0] = 2
			2:
				i = _lt(true)
				if D.skd.fallT == 0 and D.skd.dig and D.slide > 0.0 and D.slide < HURT_UP:
					step[0] = 3
					i = _lt(false, true)
			3:
				pass
		var fallT: int = D.skd.fallT
		S.out.fx.clear()
		_live(S, SimIntent.new(), i)
		if D.state == "launched" and D.slide > 0.0:
			if D.skd.fallT > 0:
				note.call("flat", SimSkid.handsOff(S, D))
			elif D.skd.stopT > 0:
				note.call("getting up", SimSkid.handsOff(S, D))
			elif D.skd.down and fallT == 0:
				note.call("LT down", SimSkid.handsOff(S, D))
			elif fallT == 0:
				note.call("LT up", SimSkid.handsOff(S, D))
		elif D.state == "free" and D.skd.upTick >= 0:
			if freed[0] < 0:
				freed[0] = t
			note.call("just freed" if S.tick - D.skd.upTick < SimSkid.graceTicks else "later", SimSkid.handsOff(S, D))
		t += 1
	for k in ["LT down", "getting up", "just freed"]:
		var a: Array = tally.get(k, [0, 0])
		ok(a[0] > 0 and a[1] == 0, "hands off, %s: %d of %d ticks" % [k, a[0], a[0] + a[1]])
	for k in ["LT up", "flat", "later"]:
		var a: Array = tally.get(k, [0, 0])
		ok(a[1] > 0 and a[0] == 0, "hands on, %s: %d of %d ticks" % [k, a[1], a[0] + a[1]])
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	_live(S, SimIntent.new(), _lt(true))
	ok(SimSkid.handsOff(S, S.fighters[1]) and not SimSkid.opened(S.fighters[1]), "hands off from the touch, before the dig can bite")
	SimCore.dispose(S)


## A hop after the first touch, high and fast, LT held: the air brake slows them as far as where it would give control back, no
## further, and they fall on and land. Once the skid has opened it gives control back as today, with the grace.
func _hop() -> void:
	var out: Array = []
	for row in [[false, true], [true, true], [false, false], [true, false]]:   # [the switch, slid before leaving the ground]
		var S := _mk(row[0], {"brake": true})
		flatX = _stretch(S)
		_skid(S, 3000.0)
		if row[1]:
			for t in range(3):
				_live(S, SimIntent.new(), SimIntent.new())
		var D = S.fighters[1]
		D.y += 3000.0
		D.slide = 0.0
		var free: int = -1
		var low: int = -1
		var landed: int = -1
		for t in range(400):
			S.out.fx.clear()
			_live(S, SimIntent.new(), _lt(t >= 1))
			if low < 0 and D.state == "launched" and absf(D.vx) < 900.0:
				low = t
			if D.state != "launched":
				free = t
				break
			if D.slide > 0.0:
				landed = t
				break
		out.append([low, free, String(D.state), landed])
		SimCore.dispose(S)
	ok(out[0][2] == "free", "hop, the switch off: the air brake gives control back (tick %d)" % out[0][1])
	ok(out[1][1] < 0 and out[1][3] > 0, "hop, the switch on, before the skid has opened: it only slows them, no hanging in the air (slowed from tick %d, still sent, landed on tick %d)" % [out[1][0], out[1][3]])
	ok(out[3][2] == "free" and out[3][1] == out[2][1], "a skip or a bounce before any slide: the brake gives control back as with the switch off (tick %d, off %d)" % [out[3][1], out[2][1]])
	var S2 := _mk(true, {"brake": true})
	flatX = _stretch(S2)
	var F = S2.fighters[1]
	_skid(S2, 3000.0)
	for t in range(60):
		if SimSkid.opened(F) and F.slide > 0.0:
			break
		_live(S2, SimIntent.new(), SimIntent.new())
	F.y += 3000.0
	F.slide = 0.0
	for t in range(200):
		if F.state != "launched":
			break
		_live(S2, SimIntent.new(), _lt(true))
	ok(F.state == "free" and SimSkid.handsOff(S2, F) and F.skd.upTick >= 0, "hop, the skid open: the air brake gives control back, with the grace")
	SimCore.dispose(S2)


## The match with the skid's own parts left out of the hash, and the skid's fields of both.
func _digest(S: SimState) -> Array:
	var was: bool = S.skidOn
	S.skidOn = false
	var h: String = String(SimHash.stateHash(S).gameplay)
	S.skidOn = was
	var own: Array = []
	for f in S.fighters:
		for k in SimSkid.HASHED:
			own.append(f.skd.get(k))
	return [h, own]


## The brake's let-go comes on every release of its button, thrown or not: outside a skid it changes nothing. The same match
## with the edge and without it (the edge itself is read off the intent only on its own tick).
func _stray() -> void:
	for way in ["in ordinary play", "in the air brake", "in a guard"]:
		var runs: Array = [[], []]
		var off: Array = []   # per tick: the button came off
		var doing: int = 0    # ticks of the thing named
		var cut: int = 0      # releases that ended it
		var span: int = 24 if way == "in the air brake" else 40   # one press and release each span ticks
		var lift: int = 20 if way == "in the air brake" else 30
		for send in [0, 1]:
			var S := _mk(true, {"brake": true})
			flatX = _stretch(S)
			if way == "in the air brake":
				_skid(S, 5200.0)
				var up = S.fighters[1]
				up.jContacts = 0   # sent, high up, not yet down
				up.slide = 0.0
				up.y += 6000.0
			for t in range(240):
				var D = S.fighters[1]
				if way == "in the air brake" and (D.state != "launched" or D.jContacts > 0):
					break
				var held: bool = posmod(t, span) >= 2 and posmod(t, span) < lift
				var lifted: bool = posmod(t, span) == lift
				var was: bool = D.brk.on if way == "in the air brake" else (D.stance == 1.0 if way == "in a guard" else D.state == "free")
				var i: SimIntent = _lt(held, lifted and send == 1)
				if way == "in a guard":
					i.stanceMask = 1 if held else 0
					i.guard = held
				elif way == "in ordinary play":
					i.mx = 1.0 if posmod(t, 120) < 60 else -1.0
				S.out.fx.clear()
				S.out.feed.clear()
				_live(S, SimIntent.new(), i)
				D = S.fighters[1]
				if send == 0:
					off.append(lifted)
					var on: bool = D.brk.on if way == "in the air brake" else (D.stance == 1.0 if way == "in a guard" else D.state == "free")
					doing += 1 if on else 0
					cut += 1 if lifted and was else 0
				var row: Array = _digest(S)
				if not lifted:
					row.append(String(SimHash.stateHash(S).gameplay))
				runs[send].append(row)
			S.out.fx.clear()
			SimCore.dispose(S)
		var n: int = off.count(true)
		ok(cut >= 1 and doing > 10 and runs[0] == runs[1], "a let-go %s changes nothing: %d release(s), %d of them out of it, %d ticks of it, the same hash tick for tick with the edge and without" % [way, n, cut, doing])


## The ways they can go wrong: each row with its other case.
func _edges() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	# a get-up over a drop of more than a body height is over; on level ground it finishes (the rows above)
	_skid(S, 3000.0)
	var probe: Dictionary = _run(S, _letUnder(UP))
	var at: int = int(_first(probe, "let_go").get("t", -1))
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	var air: Array = [0, 0, 0]   # ticks in the air; of them still getting up; of them hands off
	var stops: int = 0
	for t in range(at + 120):
		var D = S.fighters[1]
		if D.state != "launched":
			break
		var i: SimIntent = _lt(D.jT >= 1) if t < at else (_lt(false, true) if t == at else SimIntent.new())
		if t == at + 2:
			var c0: int = int(floor(SimWrap.wrap(D.x) / SimConst.COL)) + 1
			for k in range(30):
				S.deform[posmod(c0 + k, SimConst.NC)] -= 400.0
		S.out.fx.clear()
		_live(S, SimIntent.new(), i)
		D = S.fighters[1]
		for e in S.out.fx:
			stops += 1 if String(e.type) == "skid" and String(e.text) == "stop" else 0
		if t > at + 2 and D.state == "launched" and D.slide <= 0.0:
			air[0] += 1
			air[1] += 1 if D.skd.stopT > 0 else 0
			air[2] += 1 if SimSkid.handsOff(S, D) else 0
	ok(at > 0 and air[0] > 5 and air[1] == 0 and air[2] == 0 and stops == 0, "a get-up over a drop: it ends as they leave the ground (%d ticks in the air, %d still getting up, %d hands off, %d free stops)" % [air[0], air[1], air[2], stops])
	# a get-up into a wall, or a bank steeper than a wall, halts there, up and free, no higher than a body height
	for bank in [[400.0, "a wall"], [64.0, "a bank of 2 in 1"]]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		var seen2: Array = [-1.0e9, -1.0e9]   # their height at the let-go, and the highest after
		var w: Dictionary = _run(S, func(_t: int, _S: SimState, D) -> SimIntent:
			if seen2[0] > -1.0e8:
				seen2[1] = maxf(seen2[1], D.y)
				return SimIntent.new()
			if D.skd.dig and D.slide > 0.0 and D.slide < 850.0 and not _rolls(D):
				seen2[0] = D.y
				var c0: int = int(floor(SimWrap.wrap(D.x) / SimConst.COL)) + 2
				for k in range(20):
					_S.deform[posmod(c0 + k, SimConst.NC)] += float(bank[0]) * (1.0 if bank[0] > 100.0 else float(k + 1))
				return _lt(false, true)
			return _lt(D.jT >= 1))
		ok(_count(w, "get_up") == 1 and _count(w, "stop", "up") == 1 and w.end == "free" and seen2[1] - seen2[0] <= BH, "a get-up into %s: it halts there, up, %.1f bh higher at most (ended %s)" % [bank[1], (seen2[1] - seen2[0]) / BH, w.end])
	var told: Array = []
	for hp in [100000.0, 0.0]:
		NetSnapshot.restore(S, snap)
		_skid(S, 900.0 * 2.0)
		S.fighters[1].hp = hp
		told.append(_count(_run(S, _none), "open"))
	ok(told[0] > 0 and told[1] == 0, "a knocked-out body is never told it can get up (opens: %d, knocked out %d)" % [told[0], told[1]])
	# a press made while the send's own hit-stop holds the sim counts, and so does a hold from before the send
	var got: Array = []
	for before in [false, true]:
		NetSnapshot.restore(S, snap)
		if before:
			_live(S, SimIntent.new(), _lt(true))
		_skid(S, 3000.0)
		S.dirS.stop = 0.1
		var seen: Array = [false]
		var r: Dictionary = _run(S, func(_t: int, _S: SimState, D) -> SimIntent:
			if not seen[0] and D.skd.dig and D.slide > 0.0 and D.slide < UP and not _rolls(D):
				seen[0] = true
				return _lt(false, true)
			return _lt(not seen[0]))
		var opens: int = 0
		for e in r.events:
			opens += 1 if e.text == "open" and int(e.t) < int(_first(r, "dig_off").get("t", 999)) else 0
		got.append([_count(r, "get_up"), opens])
	ok(got == [[1, 1], [1, 1]], "LT pressed during the send's freeze, or held from before the send, opens and gets them up ([get-ups, opens]: %s)" % str(got))
	# the grace is only for a dig, a get-up or the brake: another way back with LT down has none
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	for t in range(6):
		_live(S, SimIntent.new(), _lt(t >= 1))
	var F = S.fighters[1]
	SimBrake.controlBack(S, F)
	_live(S, SimIntent.new(), _lt(true))
	F = S.fighters[1]
	ok(F.state != "launched" and not SimSkid.handsOff(S, F) and F.skd.upTick < 0, "freed some other way with LT down: no grace")
	# ICE SKID's hand-over waits while they dig or get up
	NetSnapshot.restore(S, snap)
	_skid(S, 3000.0)
	F = S.fighters[1]
	var held_back: Array = []
	for row in [[1.0, 0], [1.7, 0], [1.0, 5]]:
		var b = WorldContact.toBody(S, F)
		b.grip = float(row[0])
		b.stopT = int(row[1])
		b.mode = WorldContact.SKID
		b.vN = 2000.0
		b.t = 30
		F.ctrlT = 10
		F.jT = 30
		WorldContact._skateCheck(S, F, b)
		held_back.append(b.done)
		F.ctrlT = -1
	ok(held_back == [true, false, false], "a ground that hands control back waits for a dig and for a get-up (handed over: %s)" % str(held_back))
	# past the journey's caps a dig still ends
	NetSnapshot.restore(S, snap)
	_skid(S, 5000.0)
	var capped: Array = [-1]
	var long: Dictionary = _run(S, func(t: int, _S: SimState, D) -> SimIntent:
		if D.skd.dig and capped[0] < 0:
			capped[0] = t
			D.jT = 100000
		return _lt(D.jT >= 1), 120)
	ok(capped[0] > 0 and long.end != "launched" and long.ticks - capped[0] <= 60, "past the time caps a dig still ends (%d ticks after, %s)" % [long.ticks - capped[0], long.end])
	# the netcode's own digest sees the skid's state
	NetSnapshot.restore(S, snap)
	var a: String = NetDesync.digest(S)
	S.fighters[1].skd.fell = true
	ok(NetDesync.digest(S) != a, "the netcode's digest reads the skid's state")
	SimCore.dispose(S)


func _same() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var plan := func(_t: int, _S: SimState, D) -> SimIntent:
		if D.skd.stopT > 0 or D.skd.fallT > 0:
			return SimIntent.new()
		if D.skd.dig and D.slide > 0.0 and D.slide < 1100.0:
			return _lt(false, true)
		return _lt(D.jT >= 1)
	var runs: Array = []
	for k in range(2):
		NetSnapshot.restore(S, snap)
		_skid(S, 3400.0)
		var got := PackedStringArray()
		var evs: Array = []
		for t in range(160):
			var D = S.fighters[1]
			S.out.fx.clear()
			_live(S, SimIntent.new(), plan.call(t, S, D))
			got.append(String(SimHash.stateHash(S).gameplay))
			for e in S.out.fx:
				if String(e.type) == "skid":
					evs.append([t, String(e.text)])
		runs.append([got, evs])
	var d: int = -1
	var g: int = -1
	for e in runs[0][1]:
		if e[1] == "dig_on" and d < 0:
			d = e[0]
		if e[1] == "get_up":
			g = e[0]
	ok(runs[0] == runs[1] and d >= 0 and g > d, "the same match twice: every tick and every skid event the same (a dig from tick %d, a get-up on %d)" % [d, g])
	for at in [d + 4, g + 4]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3400.0)
		var D = S.fighters[1]
		for t in range(at):
			_live(S, SimIntent.new(), plan.call(t, S, D))
		var mid: String = "a dig" if D.skd.dig else ("a get-up" if D.skd.stopT > 0 else "?")
		var here := NetSnapshot.take(S)
		var once := PackedStringArray()
		var t2: int = at
		for pass_ in range(2):
			var got := PackedStringArray()
			D = S.fighters[1]
			for t in range(at, at + 90):
				_live(S, SimIntent.new(), plan.call(t, S, D))
				got.append(String(SimHash.stateHash(S).gameplay))
			if pass_ == 0:
				once = got
				NetSnapshot.restore(S, here)
			else:
				t2 = 1 if got == once else 0
		ok(t2 == 1 and mid != "?", "a rewind in the middle of %s (tick %d) runs the same again" % [mid, at])
	SimCore.dispose(S)


# ------------------------------------------------------------------ the negative control

## The finger's edge is never sent (LT only stops being held) and LT is held on an "on" run: a get-up and a fall must be
## missing, and the two runs must differ.
## SK-7, on one unbroken slide (levelled ground, World's trench on): getting out gives no damage back and takes none extra.
## On real ground a body that presses nothing leaves it more often, and speed lost in the air is not paid: not this row's.
func _damage() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var worst: float = 0.0
	var ended: bool = true
	var said: Array = []
	for speed in [1800.0, 3000.0, 4800.0]:
		var lost: Array = []
		var ends: Array = []
		for plan in [_none, _hold, _letUnder(UP)]:
			NetSnapshot.restore(S, snap)
			_skid(S, speed)
			var hp0: float = S.fighters[1].hp
			var r: Dictionary = _run(S, plan)
			lost.append(hp0 - S.fighters[1].hp)
			ends.append(r.end)
		ended = ended and ends == ["down", "free", "free"] and lost[0] > 0.0
		worst = maxf(worst, maxf(absf(lost[1] - lost[0]), absf(lost[2] - lost[0])) / maxf(1.0, lost[0]))
		said.append("%d: %.1f, %.1f, %.1f" % [int(speed), lost[0], lost[1], lost[2]])
	ok(ended and worst <= 0.01, "SK-7 health lost on one slide (nothing, dug to the stop, got up) %s: within %.1f%%" % ["; ".join(said), 100.0 * worst])
	SimCore.dispose(S)


## SK-7 on real throws with the trench on, as Orb plays: dug to the stop and got up, each against pressing nothing on the same
## throw. Speed lost in a hop isn't paid, so the three differ on broken ground: every pair within 10%, the average within 2%.
func _damageThrows() -> void:
	var S := _mk(true)
	var places: Array = _spots(S, "rock", 6) + _spots(S, "soil", 6)
	var start := NetSnapshot.take(S)
	var rel: Array = []
	var said: Array = []
	var dug: int = 0
	var got: int = 0
	for tier in [1.0, 2.0, 3.0, 4.0]:
		var mine: Array = []
		for x in places:
			NetSnapshot.restore(S, start)
			flatX = float(x)
			if not _send(S, tier):
				continue
			var snap := NetSnapshot.take(S)
			var lost: Array = []
			var runs: Array = []
			for plan in [_none, _hold, _letUnder(UP)]:
				NetSnapshot.restore(S, snap)
				var hp0: float = S.fighters[1].hp
				runs.append(_run(S, plan))
				lost.append(hp0 - S.fighters[1].hp)
			dug += 1 if _count(runs[1], "stop", "dug") > 0 else 0
			got += 1 if _count(runs[2], "get_up") > 0 else 0
			for j in [1, 2]:
				mine.append((lost[j] - lost[0]) / maxf(1.0, lost[0]))
		rel.append_array(mine)
		said.append("tier %d %+.2f%%, worst %.1f%%" % [int(tier), 100.0 * _mean(mine), 100.0 * _worst(mine)])
	ok(rel.size() >= 72 and _worst(rel) <= 0.10 and absf(_mean(rel)) <= 0.02, "SK-7 real throws, trench on: %d pairs (dug to the stop %d, got up %d), average %+.2f%%, worst %.1f%% (%s)" % [rel.size(), dug, got, 100.0 * _mean(rel), 100.0 * _worst(rel), "; ".join(said)])
	SimCore.dispose(S)


static func _mean(a: Array) -> float:
	var t: float = 0.0
	for v in a:
		t += v
	return t / maxf(1.0, float(a.size()))


static func _worst(a: Array) -> float:
	var t: float = 0.0
	for v in a:
		t = maxf(t, absf(v))
	return t


## SK-3 at tier 1, on real throws with LT held from the touch. A let-go while they roll at 600 or over does nothing (no fall, no
## price) and a new press digs; the first tick they're under 600, or under 1,200 and not rolling, gets them up within 12; and
## that tick comes within 12 of LT starting to count in at least 9 throws of 10 where it does (a skid under 5 bh just plays).
## Both settings of World's trench: on is Orb's state; only off do these throws roll, so the roll's half is shown there.
func _tierOne() -> void:
	var rolledAll: int = 0
	for trench in [true, false]:
		WorldTrench.setOn(trench)
		var S := _mk(true)
		var spots: Dictionary = {"rock": _spots(S, "rock", 10), "soil": _spots(S, "soil", 10)}
		var start := NetSnapshot.take(S)
		for surf in ["rock", "soil"]:
			var after: Array = []   # per throw where LT counts: the ticks to that let-go; -1: it never came
			var short: int = 0     # throws whose skid ended under 5 bh: LT never counts
			var came: int = 0
			var within: int = 0
			var up: int = 0
			var rolled: int = 0
			var quiet: int = 0
			for x in spots[surf]:
				NetSnapshot.restore(S, start)
				flatX = float(x)
				if not _send(S, 1.0):
					continue
				var snap := NetSnapshot.take(S)
				var good: Dictionary = _run(S, _letUnder(UP))   # "under 1,200 and not rolling", or under 600
				var bit: Dictionary = _first(good, "dig_on")
				var off: Dictionary = _first(good, "let_go", "up")
				if bit.is_empty() and float(good.pre[-1].slideD) < PLOUGH:
					short += 1
					continue
				var n: int = int(off.t) - int(bit.t) if not off.is_empty() and not bit.is_empty() else -1
				after.append(n)
				came += 1 if n >= 0 else 0
				within += 1 if n >= 0 and n <= 12 else 0
				up += 1 if _count(good, "get_up") == 1 and _count(good, "fall") == 0 and _upTicks(good) > 0 and _upTicks(good) <= 12 else 0
				NetSnapshot.restore(S, snap)
				var st: Array = [-1]   # the tick they let go in the roll
				var roll: Dictionary = _run(S, func(t: int, _S: SimState, D) -> SimIntent:
					if st[0] < 0 and D.skd.dig and D.slide > 0.0 and _rolls(D):
						st[0] = t
						return _lt(false, true)
					return _lt(D.jT >= 1))
				if st[0] >= 0:
					rolled += 1
					var again: bool = roll.events.any(func(e: Dictionary) -> bool: return e.text == "dig_on" and int(e.t) > st[0])
					quiet += 1 if _count(roll, "let_go") == 1 and _count(roll, "let_go", "tumble") == 1 and _count(roll, "fall") == 0 and _count(roll, "get_up") == 0 and again else 0
			rolledAll += rolled
			ok(after.size() + short == 10 and after.size() > 0 and within * 10 >= after.size() * 9 and up == came and quiet == rolled, "SK-3 tier 1, trench %s, %s: that let-go comes %s ticks after LT starts to count, within 12 in %d of %d (%d of 10 skids under 5 bh); then up within 12 in %d of %d; let go in the roll instead, nothing and a new press digs %d of %d" % ["on" if trench else "off", surf, str(after), within, after.size(), short, up, came, quiet, rolled])
		SimCore.dispose(S)
	ok(rolledAll > 0, "SK-3 tier 1: %d throws were rolling at 600 or over while LT counted, so the roll's half is shown" % rolledAll)
	WorldTrench.setOn(true)


## SK-16: a signature's, a finisher's and a crippling blow's send is a set piece (launchSpecial), and LT does nothing in it.
func _setPieces() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var taps: Callable = func(t: int, _S: SimState, D) -> SimIntent: return _lt(D.jT >= 1 and t % 6 < 3, t % 6 == 3)
	var got: Array = []
	for row in [[true, _none], [true, _hold], [true, taps], [false, _none], [false, _hold]]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		S.fighters[1].launchSpecial = row[0]
		got.append(_run(S, row[1]))
	var same: bool = true
	for k in [1, 2]:
		same = same and got[k].lines == got[0].lines and got[k].others == got[0].others and got[k].events.is_empty()
	ok(same and got[0].events.is_empty() and got[4].lines != got[3].lines and not got[4].events.is_empty(),
		"SK-16 a set piece's send: LT held and tapped, %d ticks the same as nothing and no skid event; an ordinary send differs" % got[0].ticks)
	SimCore.dispose(S)


func _control() -> void:
	var S := _mk(true)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var ups: int = 0
	var falls: int = 0
	for v in [2000.0, UP]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3000.0)
		var a: Dictionary = _run(S, _letUnder(v))
		ups += _count(a, "get_up")
		falls += _count(a, "fall")
	ok(ups == 0 and falls == 0, "control: with LT only going up, no get-up and no fall (%d, %d)" % [ups, falls])
	SimCore.dispose(S)
	var S3 := _mk(true, STEP2)
	flatX = _stretch(S3)
	_skid(S3, 3000.0)
	var g: Dictionary = _go(S3, 90, _letStick(TAKE))
	ok(_when(g, "take_off") < 0 and _when(g, "paid") < 0 and SimFlee.meterOf(S3.fighters[1]).wind == 100.0, "control: with LT only going up and the stick pushed, no take-off and nothing paid")
	SimCore.dispose(S3)
	var out: Array = []
	for on in [false, true]:
		var S2 := _mk(on)
		flatX = _stretch(S2)
		_skid(S2, 3000.0)
		out.append(_run(S2, _hold if on else _none, 600, false, true))
		SimCore.dispose(S2)
	ok(out[0].hashes != out[1].hashes and out[0].lines != out[1].lines, "control: LT held on the on run differs from nothing pressed (the comparison can tell)")


# ------------------------------------------------------------------ step 2: the take-off and stamina

const TAKE: float = 1800.0   # the design's numbers again, written here
const STEP2: Dictionary = {"takeOff": true, "stamina": true}


## A take-off's full price by the speed at the touch, and what a let-go at v costs (the-skid.md section 2), from the design.
static func _offPrice(touch: float, v: float) -> float:
	return lerpf(40.0, 70.0, clampf((touch - 2000.0) / 3600.0, 0.0, 1.0)) * lerpf(0.5, 1.0, clampf((v - 900.0) / 900.0, 0.0, 1.0))


static func _upPrice(touch: float, v: float) -> float:
	return lerpf(40.0, 70.0, clampf((touch - 2000.0) / 3600.0, 0.0, 1.0)) / 3.0 * lerpf(0.5, 1.0, clampf((v - 600.0) / 600.0, 0.0, 1.0))


static func _stick(i: SimIntent, y: float, x: float = 0.0) -> SimIntent:
	i.mx = x
	i.my = y
	return i


## Holds LT from the touch and lets go on the first tick they dig under v. The stick's y is `up` from that tick on, `before`
## until then, and 0 in the ticks of `low` ([from, to]).
func _letStick(v: float, up: float = 1.0, before: float = 0.0, low: Array = []) -> Callable:
	var st: Array = [-1]
	return func(t: int, _S: SimState, D) -> SimIntent:
		if st[0] >= 0:
			return _stick(SimIntent.new(), up)
		if D.skd != null and D.skd.dig and D.slide > 0.0 and D.slide < v and not _rolls(D):
			st[0] = t
			return _stick(_lt(false, true), up)
		var y: float = before
		if low.size() == 2 and t >= int(low[0]) and t <= int(low[1]):
			y = 0.0
		return _stick(_lt(D.jT >= 1), y)


## Holds, and lets go on tick `at` with the stick's y at `up`.
func _letAt(at: int, up: float) -> Callable:
	return func(t: int, _S: SimState, D) -> SimIntent:
		if t < at:
			return _lt(D.jT >= 1)
		return _stick(_lt(false, t == at), up)


## Fighter 1 for `ticks` live ticks whatever their state: a row a tick, and the skid's events with their tick.
func _go(S: SimState, ticks: int, plan: Callable) -> Dictionary:
	var rows: Array = []
	var ev: Array = []
	for t in range(ticks):
		var D = S.fighters[1]
		var i: SimIntent = plan.call(t, S, D)
		var x0: float = D.x
		var lt: float = D.launchT
		var mt = SimFlee.meterOf(D)   # (whichever pays: the flee rules' wind where they're on, as in Orb's state)
		var w0: float = mt.wind if mt != null else -1.0
		S.out.fx.clear()
		S.out.feed.clear()
		_live(S, SimIntent.new(), i)
		for e in S.out.fx:
			if String(e.type) == "skid":
				ev.append({"t": t, "text": String(e.text), "kind": String(e.kind), "amount": float(e.amount), "dur": float(e.dur)})
			elif String(e.type) == "journey_end":
				ev.append({"t": t, "text": "journey_end", "kind": String(e.kind), "amount": 0.0, "dur": 0.0})
		rows.append({"dx": SimWrap.sdx(x0, D.x), "y": D.y, "vx": D.vx, "vy": D.vy, "h": D.y - WorldTerrain.groundY(S, D.x), "state": String(D.state), "hands": SimSkid.handsOff(S, D), "hp": D.hp,
			"wind": mt.wind if mt != null else -1.0, "wind0": w0, "slide": D.slide, "lt": lt})
	S.out.fx.clear()
	return {"rows": rows, "ev": ev}


static func _when(g: Dictionary, text: String, kind: String = "") -> int:
	for e in g.ev:
		if e.text == text and (kind == "" or e.kind == kind):
			return e.t
	return -1


static func _ev(g: Dictionary, text: String, kind: String = "") -> Dictionary:
	for e in g.ev:
		if e.text == text and (kind == "" or e.kind == kind):
			return e
	return {}


static func _times(g: Dictionary, text: String, kind: String = "") -> int:
	var n: int = 0
	for e in g.ev:
		if e.text == text and (kind == "" or e.kind == kind):
			n += 1
	return n


## A take-off's measures from its let-go: the ticks to the leave (the let-go is 1), the height by the 12th, the worst miss of
## the speed along the ground (the slide's speed at the let-go times its travel factor) and whether it went the one way, over the
## ticks to the end of the climb's 15th. `climbOnly`: the climb's ticks only, those on the ground being the ground's. A skid that
## ran out under them leaves early, on the tick it ended, and climbs from the next.
func _measure(g: Dictionary, climbOnly: bool = false) -> Dictionary:
	var lg: Dictionary = _ev(g, "let_go", "takeoff")
	var left: int = _when(g, "take_off")
	if lg.is_empty() or left < 0:
		return {}
	var t0: int = lg.t
	var v: float = lg.amount
	var step: float = v * float(g.rows[t0].lt) * SimConst.DT
	var miss: float = 0.0
	var way: bool = true
	var climb: int = left if left - t0 + 1 >= SimSkid.leaveTick else left + 1
	var sign0: float = signf(g.rows[climb].dx)
	for j in range(climb if climbOnly else t0 + 1, mini(climb + 15, g.rows.size())):
		miss = maxf(miss, absf(absf(g.rows[j].dx) - step) / step)
		way = way and signf(g.rows[j].dx) == sign0
	var high: float = 0.0
	for j in range(t0, mini(t0 + 12, g.rows.size())):
		high = maxf(high, g.rows[j].h)
	return {"t0": t0, "v": v, "leave": left - t0 + 1, "high": high, "miss": miss, "way": way, "factor": float(g.rows[t0].lt)}


func _takeOff() -> void:
	var S := _mk(true, STEP2)
	var spots: Dictionary = {"rock": _spots(S, "rock", 10), "soil": _spots(S, "soil", 10)}
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	for tier in [3.0, 4.0]:
		for surf in ["rock", "soil"]:
			var list: Array = spots[surf]
			var took: int = 0
			var good: int = 0
			var low: float = 1.0e9
			var miss: float = 0.0
			var over: int = 0
			var fell: int = 0
			for k in range(list.size()):
				var speed: float = 2400.0 + 160.0 * float(k)
				NetSnapshot.restore(S, snap)
				_skid(S, speed, tier, float(list[k]))
				var m: Dictionary = _measure(_go(S, 70, _letStick(TAKE)))
				if not m.is_empty() and m.v < TAKE:
					took += 1
					low = minf(low, m.high / BH)
					miss = maxf(miss, m.miss)
					good += 1 if m.leave == 4 and m.high >= 2.0 * BH - 0.01 and m.miss <= 0.05 and m.way else 0
				NetSnapshot.restore(S, snap)
				_skid(S, speed, tier, float(list[k]))
				var at: int = _lastOver(_run(S, _hold), TAKE)
				if at < 0:
					continue
				over += 1
				NetSnapshot.restore(S, snap)
				_skid(S, speed, tier, float(list[k]))
				var a: Dictionary = _go(S, at + 6, _letAt(at, 1.0))
				var w: Dictionary = _ev(a, "let_go", "fall")
				fell += 1 if not w.is_empty() and w.amount >= TAKE and _when(a, "take_off") < 0 and _times(a, "fall") == 1 else 0
			ok(list.size() == 10 and took == 10 and good == 10, "SK-4 %s, tier %d, stick up, the first tick under 1,800: %d of 10 take off, %d off the ground on the 4th tick, 2 bh up by the 12th (%.2f bh at least) and the same way at the ground speed within 5%% for 15 ticks (worst %.1f%%)" % [surf, int(tier), took, good, low, 100.0 * miss])
			ok(over >= 8 and fell == over, "SK-4 %s, tier %d, stick up, the last tick at or over 1,800: %d of %d fall" % [surf, int(tier), fell, over])
	var said: Array = []
	var told: Array = []
	for plan in [_letStick(TAKE, 1.0, 1.0), _letStick(TAKE, 1.0, 1.0, [4, 6]), _letStick(TAKE, 0.0), _letStick(TAKE, 1.0)]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3400.0)
		var g: Dictionary = _go(S, 70, plan)
		said.append([_times(g, "take_off"), _times(g, "let_go", "fall"), _times(g, "get_up")])
		told.append(_times(g, "open", "takeoff") > 0)
	ok(said == [[0, 1, 0], [1, 0, 0], [0, 1, 0], [1, 0, 0]], "SK-4 the push: up since before the throw, no take-off; let down and pushed again, takes off; no stick, too fast to get up; pushed, takes off (took, fell, got up: %s)" % str(said))
	ok(told == [false, true, true, true], "a take-off is told only of a stick that would count: never of one held up since before the throw (%s)" % str(told))
	SimCore.dispose(S)


## From a real start: the entrance plays, then real throws at every tier, with World's trench on (Orb's state) and off.
func _takeOffThrows() -> void:
	for trench in [true, false]:
		WorldTrench.setOn(trench)
		var S := _mk(true, {"takeOff": true, "stamina": true, "intro": true})
		var played: int = 0
		while S.intro.left > 0 and played < 3000:   # (an entrance's ticks are not the fight's: step it, don't wait for a live tick)
			SimCore.step(S, [SimIntent.new(), SimIntent.new()])
			played += 1
		var places: Array = _spots(S, "rock", 4) + _spots(S, "soil", 4)
		var start := NetSnapshot.take(S)
		var sent: int = 0
		var took: int = 0
		var good: int = 0
		var miss: float = 0.0
		var low: float = 1.0e9
		var factor: Array = [1.0e9, 0.0]
		for tier in [1.0, 2.0, 3.0, 4.0]:
			for x in places:
				NetSnapshot.restore(S, start)
				flatX = float(x)
				if not _send(S, tier):
					continue
				sent += 1
				var g: Dictionary = _go(S, 260, _letStick(TAKE))
				var m: Dictionary = _measure(g, true)
				if m.is_empty():
					continue
				took += 1
				low = minf(low, m.high / BH)
				miss = maxf(miss, m.miss)
				factor = [minf(factor[0], m.factor), maxf(factor[1], m.factor)]
				good += 1 if m.leave <= 4 and m.high >= 2.0 * BH - 0.01 and m.miss <= 0.05 and m.way else 0
		ok(played > 0 and sent == 32 and took >= 24 and good == took, "real throws after the entrance (%d ticks), trench %s: %d of %d take off; %d off by the 4th tick, 2 bh up by the 12th and the ground speed kept within 5%% through the climb (travel factor %.2f to %.2f, lowest %.2f bh, worst %.1f%%)" % [played, "on" if trench else "off", took, sent, good, factor[0], factor[1], low, 100.0 * miss])
		SimCore.dispose(S)
	WorldTrench.setOn(true)


func _climb() -> void:
	var S := _mk(true, STEP2)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var bend: Array = []
	var highs: Array = []
	var tops: Array = []   # the most they rise in one tick of the climb
	for y in [1.0, 0.0, -1.0, 9.0]:   # 9.0: down for the climb's first 8 ticks, then level
		NetSnapshot.restore(S, snap)
		_skid(S, 3400.0)
		var st: Array = [false]
		var plan: Callable = func(_t: int, _S: SimState, D) -> SimIntent:
			if D.skd.flyT > 0 or D.skd.offT > 0 or st[0]:
				return _stick(SimIntent.new(), y if y < 2.0 else (-1.0 if D.skd.flyT > 7 or D.skd.offT > 0 else 0.0))
			if D.skd.dig and D.slide > 0.0 and D.slide < TAKE:
				st[0] = true
				return _stick(_lt(false, true), 1.0)
			return _lt(D.jT >= 1)
		var g: Dictionary = _go(S, 70, plan)
		var t0: int = _when(g, "let_go", "takeoff")
		var most: float = 0.0
		for j in range(t0 + 12, t0 + 18):   # the climb's ticks with the rise over: what is left of its path is the stick's
			var deg: float = rad_to_deg(atan2(g.rows[j].y - g.rows[j - 1].y, absf(g.rows[j].dx)))
			most = deg if absf(deg) > absf(most) else most
		var top: float = 0.0
		for j in range(t0 + 3, t0 + 18):
			top = maxf(top, g.rows[j].y - g.rows[j - 1].y)
		bend.append(snappedf(most, 0.1))
		highs.append([snappedf(g.rows[t0 + 11].h / BH, 0.01), snappedf(g.rows[t0 + 17].h / BH, 0.01)])
		tops.append(snappedf(top / BH, 0.01))
	ok(bend.slice(0, 3) == [15.0, 0.0, -15.0], "the climb: the stick up, level and down bends the path they fly %s degrees" % str(bend.slice(0, 3)))
	ok(highs[0][0] >= 2.0 and highs[1] == [2.0, 2.0] and highs[2][0] < highs[1][0] and highs[2][1] > 0.0 and highs[2][1] < highs[2][0], "the climb: 2 bh up with the stick level, higher with it up, lower with it down and still off the ground (bh over the ground at the rise's end and the climb's: %s)" % str(highs))
	ok(bend[3] == 0.0 and tops[3] <= tops[1] + 0.01 and highs[3][1] < 2.0, "the climb: the stick let level again bends no more, and nothing jumps (%s bh at most in a tick against %s; ends %s bh up)" % [str(tops[3]), str(tops[1]), str(highs[3][1])])
	NetSnapshot.restore(S, snap)
	_skid(S, 3400.0)
	var held: Array = [false]
	var charging: Callable = func(_t: int, _S: SimState, D) -> SimIntent:
		if held[0]:
			var i := SimIntent.new()
			i.charge = true
			return i
		if D.skd.dig and D.slide > 0.0 and D.slide < TAKE:
			held[0] = true
			return _stick(_lt(false, true), 1.0)
		return _lt(D.jT >= 1)
	var g2: Dictionary = _go(S, 70, charging)
	var t1: int = _when(g2, "let_go", "takeoff")
	var during: bool = true
	for j in range(t1 + 3, t1 + 18):
		during = during and g2.rows[j].state == "free"
	ok(during and g2.rows[t1 + 18].state == "charging", "the climb: a charge held through it waits for the 15th tick's end")
	NetSnapshot.restore(S, snap)
	_skid(S, 3400.0)
	var g3: Dictionary = _go(S, 70, _letStick(TAKE))
	var t2: int = _when(g3, "let_go", "takeoff")
	var order: Array = []
	for e in g3.ev:
		if e.t == t2 or e.t == t2 + 3:
			order.append("%s %s%s" % ["a" if e.t == t2 else "b", e.text, " " + e.kind if e.kind != "" else ""])
	var on: int = 0
	for j in range(t2, g3.rows.size()):
		if not g3.rows[j].hands:
			break
		on += 1
	ok(order == ["a dig_off released", "a let_go takeoff", "a paid takeoff", "a close takeoff", "b journey_end takeoff", "b stop takeoff", "b take_off"], "the take-off's events on the let-go's tick and on the leave's: %s" % str(order))
	ok(on == 3 + 12 and _ev(g3, "take_off").dur == 15.0 and _ev(g3, "let_go", "takeoff").dur == 3.0, "hands off for the 3 ticks on the ground and 12 from the leave (%d); 3 ticks to the leave, 15 of climb" % on)
	var mids: Array = [t2 + 1, t2 + 8]
	for at in mids:
		var runs: Array = []
		NetSnapshot.restore(S, snap)
		_skid(S, 3400.0)
		var plan2: Callable = _letStick(TAKE)
		_go(S, at, plan2)
		var k = S.fighters[1].skd
		var mid: String = "the ticks on the ground" if k.offT > 0 else ("the climb" if k.flyT > 0 else "?")
		var here := NetSnapshot.take(S)
		for pass_ in range(2):
			var got := PackedStringArray()
			for t in range(40):
				S.out.fx.clear()
				_live(S, SimIntent.new(), _stick(SimIntent.new(), 1.0))
				got.append(String(SimHash.stateHash(S).gameplay))
			runs.append(got)
			NetSnapshot.restore(S, here)
		ok(runs[0] == runs[1] and mid != "?", "a rewind in the middle of %s (tick %d) runs the same again" % [mid, at])
	SimCore.dispose(S)


## A take-off that never leaves: knocked out in the ticks on the ground, or into the sea or a wall (told as World tells an
## ended skid). A stagger ends the climb and its rise. A skid that runs out under the ticks on the ground leaves early, and no
## heap is laid for it.
func _cancel() -> void:
	var S := _mk(true, STEP2)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	_skid(S, 3400.0)
	var t0: int = _when(_go(S, 70, _letStick(TAKE)), "let_go", "takeoff")
	var got: Dictionary = {}
	for how in ["ko", "wall", "water", "stagger"]:
		NetSnapshot.restore(S, snap)
		_skid(S, 3400.0)
		var press: Callable = _letStick(TAKE)
		var back: Array = []
		var plan: Callable = func(t: int, S_: SimState, D) -> SimIntent:
			var i: SimIntent = press.call(t, S_, D)
			if t == t0 + 1:
				if how == "ko":
					D.hp = 0.0
				elif how == "wall" or how == "water":
					back.append(SimSkid.ended(S_, D, how, 1.0))
			if how == "stagger" and t >= t0 + 6:
				if t == t0 + 6:
					D.stunTicks = 30
				return SimIntent.new()
			return i
		var g: Dictionary = _go(S, 70, plan)
		var high: float = 0.0
		for j in range(t0 + 6, t0 + 40):
			high = maxf(high, g.rows[j].h)
		got[how] = {"left": _when(g, "take_off"), "offs": _times(g, "take_off") + _times(g, "stop", "takeoff"), "back": back,
			"rise": (high - g.rows[t0 + 5].h) / BH}
	ok(t0 > 0 and got.ko.offs == 0 and got.wall.offs == 0 and got.water.offs == 0 and got.wall.back == [false] and got.water.back == [false], "knocked out in the ticks on the ground, into a wall or into the sea: no take-off")
	ok(got.stagger.left == t0 + 3 and got.stagger.rise <= 0.05, "a stagger ends the climb, and the climb's rise with it (%.2f bh more after it)" % got.stagger.rise)
	SimCore.dispose(S)
	WorldClimate.useGen(3)   # a skid's heap is a mark of the newer planets'; a sent body's skid carries the damage that lays one
	var H := _mk(true, STEP2)
	var places: Array = _spots(H, "soil", 4)
	var here := NetSnapshot.take(H)
	var laid: Array = []
	var lefts: Array = []
	for x in places:
		var th: int = -1
		for how in ["find", "nothing pressed", "run out"]:
			NetSnapshot.restore(H, here)
			flatX = float(x)
			if not _send(H, 3.0):
				break
			var press: Callable = _letStick(TAKE)
			var plan: Callable = func(t: int, S_: SimState, D) -> SimIntent:
				if how == "nothing pressed":
					return SimIntent.new()
				var i: SimIntent = press.call(t, S_, D)
				if how == "run out" and t == th + 1:
					D.slide = 1.0   # the skid has nothing left
				return i
			var before: int = _heaps(H)
			var g: Dictionary = _go(H, 260, plan)
			if how == "find":
				th = _when(g, "let_go", "takeoff")
				if th < 0:
					break
				continue
			laid.append(_heaps(H) - before)
			if how == "run out":
				lefts.append([_when(g, "take_off") - th, String(_ev(g, "journey_end").get("kind", ""))])
	var alone: int = 0
	var after: int = 0
	for k in range(0, laid.size() - 1, 2):
		alone += 1 if laid[k] > 0 else 0
		after += laid[k + 1]
	ok(lefts.size() >= 3 and lefts.all(func(v): return v == [1, "stop"]) and alone == lefts.size() and after == 0, "a skid that runs out under a take-off leaves early, with no heap where one left alone lays one (%d throws: left alone %d laid one; run out, %d heaps; left and journey_end %s)" % [lefts.size(), alone, after, str(lefts)])
	SimCore.dispose(H)
	WorldClimate.useGen(0)


static func _heaps(S: SimState) -> int:
	var n: int = 0
	for k in range(int(S.storeN)):
		n += 1 if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_HEAP else 0
	return n


func _takeOffDamage() -> void:
	var S := _mk(true, STEP2)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var worst: float = 0.0
	var saved: bool = true
	var said: Array = []
	for speed in [1800.0, 3000.0, 4800.0]:
		NetSnapshot.restore(S, snap)
		_skid(S, speed)
		var hp0: float = S.fighters[1].hp
		_run(S, _none)
		var all: float = hp0 - S.fighters[1].hp
		NetSnapshot.restore(S, snap)
		_skid(S, speed)
		var g: Dictionary = _go(S, 120, _letStick(TAKE))
		var left: int = _when(g, "take_off")
		var atLeave: float = hp0 - g.rows[maxi(left, 0)].hp
		var end: float = hp0 - g.rows[g.rows.size() - 1].hp
		worst = maxf(worst, absf(end - atLeave) / maxf(1.0, atLeave))
		saved = saved and left >= 0 and atLeave > 0.0 and all - end > 0.0
		said.append("%d: %.1f against %.1f, %.1f saved" % [int(speed), end, all, all - end])
	ok(saved and worst <= 0.01, "SK-7 took off: what had landed on the tick they left, within %.1f%%, and less than pressing nothing (%s)" % [100.0 * worst, "; ".join(said)])
	SimCore.dispose(S)


## One let-go on a level skid at 3,000 with the touch's speed set to `touch` and the meter to `wind`, not resting.
func _priced(S: SimState, snap: NetSnapshot, plan: Callable, touch: float = 4520.0, wind: float = 100.0, speed: float = 3000.0) -> Dictionary:
	NetSnapshot.restore(S, snap)
	_skid(S, speed)
	var D = S.fighters[1]
	D.jV0 = touch
	SimFlee.meterOf(D).wind = wind
	SimFlee.meterOf(D).restWait = 1000000
	var g: Dictionary = _go(S, 80, plan)
	var drops: int = 0
	var paid: float = 0.0
	var drop: int = -1
	for j in range(g.rows.size()):
		if g.rows[j].wind < g.rows[j].wind0:
			drops += 1
			drop = j
			paid += g.rows[j].wind0 - g.rows[j].wind
	g["drops"] = drops
	g["paid"] = paid
	g["drop"] = drop
	return g


func _price() -> void:
	var S := _mk(true, STEP2)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	for way in ["takeoff", "up"]:
		var worst: float = 0.0
		var one: bool = true
		var n: int = 0
		var table: Array = []
		for touch in [2000.0, 3000.0, 4520.0, 6000.0]:
			var row: Array = []
			for v in ([TAKE, 1200.0, 950.0, 700.0] if way == "takeoff" else [UP, 950.0, 750.0, 550.0]):
				var g: Dictionary = _priced(S, snap, _letStick(v, 1.0 if way == "takeoff" else 0.0), touch)
				var lg: Dictionary = _ev(g, "let_go", way)
				if lg.is_empty():
					one = false
					continue
				var want: float = _offPrice(touch, lg.amount) if way == "takeoff" else _upPrice(touch, lg.amount)
				var p: Dictionary = _ev(g, "paid", way)
				var took: float = g.rows[lg.t].wind0 - g.rows[lg.t].wind   # the let-go's tick (after it the flee rules, where on, charge for flying)
				worst = maxf(worst, maxf(absf(took - want), absf(float(p.get("amount", -9.0)) - want)))
				for j in range(lg.t):
					one = one and g.rows[j].wind >= g.rows[j].wind0   # nothing before it: the dig leaves the meter alone
				row.append(int(round(took)))
				n += 1
			table.append("touch %d: %s" % [int(touch), str(row)])
		ok(one and n == 16 and worst <= 1.0, "SK-8 the price of a %s, 16 let-goes: §2's within %.2f, one drop on the let-go's tick, the dig taking nothing (%s)" % ["take-off" if way == "takeoff" else "get-up", worst, "; ".join(table)])
	SimCore.dispose(S)


## SK-8's short meters.
func _short() -> void:
	var S := _mk(true, STEP2)
	flatX = _stretch(S)
	var snap := NetSnapshot.take(S)
	var said: Array = []
	var fine: bool = true
	for wind in [50.0, 10.0]:   # not the take-off's price, too fast for a get-up: the fall, for half of it or what's left
		var g: Dictionary = _priced(S, snap, _letStick(TAKE, 1.0), 4520.0, wind)
		var lg: Dictionary = _ev(g, "let_go", "fall")
		var want: float = minf(wind, 0.5 * _offPrice(4520.0, float(lg.get("amount", 0.0))))
		fine = fine and not lg.is_empty() and lg.amount >= UP and _when(g, "take_off") < 0 and g.drops == 1 and absf(g.paid - want) <= 1.0
		said.append("%d left: fell for %.1f" % [int(wind), g.paid])
	ok(fine, "SK-8 too tired to take off, too fast to get up: the fall, for half the price or what's left (%s)" % "; ".join(said))
	var e: Dictionary = _priced(S, snap, _letStick(UP, 1.0), 4520.0, 25.0)
	var up: Dictionary = _ev(e, "let_go", "up")
	ok(not up.is_empty() and _when(e, "take_off") < 0 and _times(e, "fall") == 0 and absf(e.paid - _upPrice(4520.0, float(up.get("amount", 0.0)))) <= 1.0, "SK-8 enough to get up and not to take off, under 1,200 with the stick up: up, for %.1f" % e.paid)
	var half: Array = []
	var tired: bool = true
	for wind in [15.0, 5.0]:   # not even the get-up's price: the fall, for half of that price or what's left
		var f: Dictionary = _priced(S, snap, _letStick(UP, 0.0), 4520.0, wind)
		var fw: Dictionary = _ev(f, "let_go", "fall")
		var owed: float = minf(wind, 0.5 * _upPrice(4520.0, float(fw.get("amount", 0.0))))
		tired = tired and not fw.is_empty() and fw.amount >= 600.0 and _times(f, "get_up") == 0 and f.drops == 1 and absf(f.paid - owed) <= 1.0
		half.append("%d left: fell for %.1f" % [int(wind), f.paid])
	ok(tired, "SK-8 too tired even to get up, at 600 or over: the fall, for half the get-up's price or what's left (%s)" % "; ".join(half))
	var full: Dictionary = _priced(S, snap, _hold, 4520.0, 100.0)
	var empty: Dictionary = _priced(S, snap, _hold, 4520.0, 0.0)
	var same: bool = full.rows.size() == empty.rows.size()
	for j in range(full.rows.size()):
		same = same and full.rows[j].slide == empty.rows[j].slide
	var z: Dictionary = _priced(S, snap, _letStick(600.0, 0.0), 4520.0, 0.0)
	ok(same and _times(z, "get_up") == 1 and _times(z, "fall") == 0 and float(_ev(z, "paid", "up").get("amount", -1.0)) == 0.0, "SK-8 nothing left: the dig slows as ever, and a let-go under 600 stands (paid 0)")
	var twice: Array = [0]
	var again: Callable = func(_t: int, _S: SimState, D) -> SimIntent:
		if D.skd.dig and D.slide > UP and twice[0] < 2:
			twice[0] += 1
			return _lt(false, true)
		return _lt(D.jT >= 1 and D.skd.fallT == 0 and twice[0] < 2)
	var w: Dictionary = _priced(S, snap, again, 4520.0, 100.0, 5200.0)
	ok(_times(w, "let_go", "fall") == 1 and _times(w, "let_go", "spent") == 1 and _times(w, "paid") == 1 and w.drops == 1, "SK-8 a second try too soon in the same skid costs nothing (%d paid, %d drop)" % [_times(w, "paid"), w.drops])
	var told: Array = []
	for wind in [100.0, 25.0, 10.0]:
		var g: Dictionary = _priced(S, snap, _hold, 4520.0, wind)
		var row: Array = []
		for ev in g.ev:
			if ev.text in ["open", "close"]:
				row.append("%s %s %d" % [ev.text, ev.kind, int(ev.amount / 100.0) * 100])
		var opens: Array = []
		for ev in g.ev:
			if ev.text == "open":
				opens.append([ev.kind, ev.amount])
		var want: Array = [["takeoff", TAKE], ["up", UP]] if wind == 100.0 else ([["up", UP]] if wind == 25.0 else [["tired", TAKE], ["up", 600.0]])
		var right: bool = opens.size() == want.size()
		for j in range(mini(opens.size(), want.size())):
			right = right and opens[j][0] == want[j][0] and opens[j][1] < want[j][1]
		told.append([wind, right, row])
	ok(told[0][1] and told[1][1] and told[2][1], "what is told as it opens, with a full meter, enough for a get-up, and not even that: %s" % str(told))
	SimCore.dispose(S)


## Each part alone, both with the flee rules on.
func _parts() -> void:
	var out: Array = []
	for extra in [{"takeOff": true, "flee": false}, {"stamina": true, "flee": false}, {"takeOff": true, "stamina": true, "flee": true}]:
		var S := _mk(true, extra)
		flatX = _stretch(S)
		_skid(S, 3400.0)
		var D = S.fighters[1]
		var g: Dictionary = _go(S, 80, _letStick(UP, 1.0))
		out.append({"off": _times(g, "take_off"), "up": _times(g, "get_up"), "paid": _times(g, "paid"), "stm": D.stm.wind if D.stm != null else -1.0, "fle": D.fle.wind if D.fle != null else -1.0})
		SimCore.dispose(S)
	ok(out[0].off == 1 and out[0].paid == 0 and out[0].stm == -1.0, "the take-off alone: it takes off, pays nothing, and there is no meter (%s)" % str(out[0]))
	ok(out[1].off == 0 and out[1].up == 1 and out[1].paid == 1 and out[1].stm < 100.0, "stamina alone: the stick up is no take-off, and the get-up is paid for (%s)" % str(out[1]))
	ok(out[2].off == 1 and out[2].paid == 1 and out[2].stm == 100.0 and out[2].fle < 100.0, "with the flee rules on, the price comes out of their wind and the skid's own meter is idle (%s)" % str(out[2]))


func _meter() -> void:
	var S := _mk(true, {"takeOff": true, "stamina": true, "flee": false})   # the skid's own meter
	var snap := NetSnapshot.take(S)
	var said: Array = []
	var worst: float = 0.0
	for who in ["healthy", "worn", "a broken leg", "in a brawl"]:
		NetSnapshot.restore(S, snap)
		var D = S.fighters[1]
		D.hp = D.maxhp * (0.3 if who == "worn" else 1.0)
		if who == "a broken leg":
			D.wear[SimWounds.LEGS] = int((D.wd.stageAt[1] + D.wd.stageAt[2]) / 2)
			D.breathT = S.T + 1000.0
			D.stage[SimWounds.LEGS] = 2
		var paid: float = SimFlee.spend(S, D, 61.0)
		var rate: float = 12.0 * (0.6 + 0.6 * D.hp / D.maxhp) * (0.85 if who == "a broken leg" else 1.0) * (0.25 if who == "in a brawl" else 1.0)
		var want: float = 90.0 + 61.0 / rate * 60.0
		var ticks: int = 0
		while D.stm.wind < 100.0 and ticks < 3000:
			if who == "in a brawl":   # the meter's own tick, with an exchange running (the director would end a made-up one)
				var ex = SimState.Exchange.new()
				ex.A = D
				ex.D = S.fighters[0]
				S.dirS.ex = ex
				SimFlee.meterTick(S, D, SimConst.DT)
				S.dirS.ex = null
			else:
				_live(S, SimIntent.new(), SimIntent.new())
			ticks += 1
		worst = maxf(worst, absf(float(ticks) - want) / want)
		said.append("%s %.1f s (%.1f)" % [who, float(ticks) / 60.0, want / 60.0])
		ok(paid == 61.0 and D.stm.wind == 100.0, "SK-18 %s: from 39 back to 100" % who)
	ok(worst <= 0.05, "SK-18 at the design's rates within %.1f%%: %s" % [100.0 * worst, "; ".join(said)])
	var W := _mk(true, {"takeOff": true, "stamina": true, "flee": true})   # ... and the flee rules' wind comes back at the same rate
	var V = W.fighters[1]
	V.hp = V.maxhp
	var cost: float = SimFlee.spend(W, V, 61.0)
	var back: int = 0
	while V.fle.wind < 100.0 and back < 3000:
		_live(W, SimIntent.new(), SimIntent.new())
		back += 1
	var due: float = 90.0 + 61.0 / (12.0 * (0.6 + 0.6)) * 60.0   # (healthy)
	ok(cost == 61.0 and V.fle.wind == 100.0 and absf(float(back) - due) / due <= 0.05, "SK-18 with the flee rules on: from 39 back to 100 in %.1f s (%.1f)" % [float(back) / 60.0, due / 60.0])
	SimCore.dispose(W)
	NetSnapshot.restore(S, snap)
	var F = S.fighters[1]
	SimFlee.spend(S, F, 100.0)
	var on: bool = F.stm.winded and F.stm.wind == 0.0
	var slow: float = SimFighter.flightSpeed(S, F, true, 1.0)   # the same tick with and without the breath, so nothing else differs
	var walkW: float = SimFighter.flightSpeed(S, F, false, 1.0)
	F.stm.winded = false
	var fast: float = SimFighter.flightSpeed(S, F, true, 1.0)
	var walk: float = SimFighter.flightSpeed(S, F, false, 1.0)
	F.stm.winded = true
	var last: float = 0.0
	var ticks2: int = 0
	while F.stm.winded and ticks2 < 2000:
		last = F.stm.wind
		_live(S, SimIntent.new(), SimIntent.new())
		ticks2 += 1
	var freed: float = F.stm.wind
	ok(on and last < 15.0 and freed >= 15.0, "SK-18 at 0: out of breath until 15 (back at %.2f, %.1f s after)" % [freed, float(ticks2) / 60.0])
	ok(absf(slow / fast - 0.8) < 0.000001 and walkW == walk, "SK-18 out of breath: flat-out flight at %.2f, ordinary flight as ever" % (slow / fast))
	SimCore.dispose(S)
