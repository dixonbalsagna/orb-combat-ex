extends SceneTree
## The snap and its rules (Encounter, on Simulation's gravity well; docs/director/snap-rules-spec.md, Game Design's rulings in
## docs/design/gravity-well-reading.md):  bash tools/godot-run.sh --path . --script res://sim/director/tools/snap_rules_check.gd
## Two players, the well on with its draw off (so only the snap moves anyone), in the air on one line:
##  - the snap's speed (the faster of floorSpeed and flat out for the level) and maxStepBh a tick, at tier 1 and 4;
##  - capped homing: a rival drifting 1.0 bh in its flight is caught; at 2.5 bh it misses (no exchange, the feed's line, snap_miss);
##  - a slip commits it on its tick (his dodge; LT's press, the stance mask's edge) and it follows no more; LT held from before is none;
##  - with the stick held away inside the well a press is the far tap: no approach starts, against a taunting rival too;
##  - a taunt from such a press held into a charge waits where he stands while the stick stays away (grabCharge on and off), flies
##    in when the stick comes back, and ends for nothing when let go; with the stick at rest at the hold it flies in;
##  - the same press with the stick at rest snaps; with the well off it is today's lunge;
##  - the director's calls into the well: a knock-back's sent() and the held charge's charged();
##  - Game Design 2026-12-02 (the snap's miss rate): flying away flat out (over ai.json snapFlee times plain flight) or on a flee run marks
##    the snap, and its miss is "escape", not "drift"; flying away at plain speed is none; the computer doesn't snap at a rival flying
##    flat out: LT with its button when it can (the flight strike or the zip), else no press and it follows him flat out;
##  - Game Design 2026-12-03: an escape miss carries him on at the snap's speed, easing off, with no exchange; LT held or the stick away
##    takes over on his first tick (he flies on, or brakes); a drift miss keeps the brake.
## The last line is the verdict: "SNAP RULES: N check(s) failed".

const BH: float = 75.0
var failed: int = 0
var cues: Array = []
var feed: Array = []


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		failed += 1
		for l in feed.slice(maxi(0, feed.size() - 10)):
			print("      feed: " + l)


func _init() -> void:
	_speed()
	_drift()
	_slips()
	_away()
	_taunt()
	_held(1)
	_held(0)
	_rest()
	_off()
	_calls()
	_escape()
	_computer()
	_carry()
	_stickAway()
	_steerTidy()
	_bAway()
	_farOpening()
	DirInterrupt.setGrabChargeForce(-1)
	print("SNAP RULES: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


## Two players dBh apart (the defender on the attacker's +x side), in the air, still; the well on, its draw off.
func _pair(dBh: float, more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"v2": [true, true], "intro": false, "well": true, "wellDraw": "off"}
	su.merge(more, true)
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, su)
	for _k in range(5):
		_step(S, null, null)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var x0: float = A.x
	var x1: float = SimWrap.wrap(x0 + dBh * BH)
	A.y = maxf(WorldTerrain.groundY(S, x0), WorldTerrain.groundY(S, x1)) + 900.0
	D.y = A.y
	D.x = x1
	for f in [A, D]:
		f.vx = 0.0
		f.vy = 0.0
		f.ki = 100.0
		f.hp = 100000.0
		f.rush = null
		f.state = "free"
		f.stunTicks = 0
	_step(S, null, null)   # the zones are written from where they now stand
	cues.clear()
	feed.clear()
	return S


func _step(S: SimState, a, b) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), b if b != null else SimIntent.new()])
	for e in S.out.fx:
		if String(e.type) == "cue":
			cues.append({"kind": String(e.kind), "text": String(e.text), "source": String(e.source), "actor": int(e.actor), "amount": float(e.amount), "tick": S.tick})
	for l in S.out.feed:
		feed.append("%d %s: %s" % [S.tick, str(l.tag), str(l.sub)])
	S.out.fx.clear()
	S.out.feed.clear()


func _in(light: bool = false, mx: float = 0.0, held: bool = false, mask: int = 0, dodge: bool = false) -> SimIntent:
	var i := SimIntent.new()
	i.light = light
	i.lightHeld = held or light
	i.mx = mx
	i.stanceMask = mask
	i.dodge = dodge
	return i


func _cue(kind: String, actor: int) -> Dictionary:
	for c in cues:
		if c.kind == kind and c.actor == actor:
			return c
	return {}


func _fed(word: String) -> bool:
	for l in feed:
		if l.find(word) >= 0:
			return true
	return false


func _req(f) -> int:
	return DirInterrupt.gi(f, DirInterrupt.APPR_REQ)


## Presses A's light at the given stick and runs until his snap flies (its rush on); returns the ticks it took (0: it never flew).
func _toFlight(S: SimState, mx: float = 0.0, dmask: int = 0) -> int:
	var A = S.fighters[0]
	_step(S, _in(true, mx), _in(false, 0.0, false, dmask))
	for t in range(40):
		if A.rush != null and DirBands.pending(A):
			return t + 1
		_step(S, _in(false, mx, true), _in(false, 0.0, false, dmask))
	return 0


## Runs to the engage, moving D by dx a tick (by hand) while A's snap flies. Returns whether an exchange started.
func _toEngage(S: SimState, dx: float, dmask: int = 0) -> bool:
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _t in range(60):
		if not DirBands.pending(A):
			break
		_step(S, _in(false, 0.0, true), _in(false, 0.0, false, dmask))
		if DirBands.pending(A) and A.rush != null:
			D.x = SimWrap.wrap(D.x + dx)
	return DirBrawl.exOf(S) != null


func _speed() -> void:
	for tier in [1.0, 4.0]:
		var S := _pair(15.0)
		var A = S.fighters[0]
		var D = S.fighters[1]
		A.tier = tier
		D.tier = tier
		_step(S, null, null)
		var d: float = DirBands.dist(A, D)
		var sw: Dictionary = SimWell.cfg().snap
		var sp: float = maxf(float(sw.floorSpeed), SimPower.flatFor(S, A))
		var eng: float = float(DirBands.data().engageBh) * BH
		var want: int = maxi(int(DirBands.data().lunge.minTicks), int(ceil((d - eng) / sp * DirData.TICKS_PER_SEC)))
		want = maxi(want, int(ceil((d - eng) / (float(sw.maxStepBh) * BH))))
		var wind: int = int(DirBands.data().lunge.windupTicks.light)
		_step(S, _in(true), null)
		var left: int = DirInterrupt.gi(A, DirInterrupt.APPR_LEFT)
		ok((_req(A) & DirBands.SNAP) != 0 and left == wind + want - 1, "tier %d: a press at %.1f bh in his well snaps at %.0f a second (floor %.0f, flat out %.0f): %d ticks after its crouch (want %d)" % [int(tier), d / BH, sp, float(sw.floorSpeed), SimPower.flatFor(S, A), left - wind + 1, want])
		var big: float = 0.0
		var px: float = A.x
		for _t in range(40):
			if not DirBands.pending(A):
				break
			_step(S, _in(false, 0.0, true), null)
			big = maxf(big, absf(SimWrap.sdx(px, A.x)))
			px = A.x
		ok(big <= float(sw.maxStepBh) * BH + 0.001, "tier %d: never more than maxStepBh a tick (the most %.1f bh)" % [int(tier), big / BH])
		ok(DirBrawl.exOf(S) != null and _cue("snap_miss", 0).is_empty(), "tier %d: a still rival is caught: the exchange starts" % int(tier))
		SimCore.dispose(S)


func _drift() -> void:
	for drift in [1.0, 2.5]:
		var S := _pair(15.0)
		var A = S.fighters[0]
		ok(_toFlight(S) > 0, "%.1f bh: the snap flies" % drift)
		var n: int = DirInterrupt.gi(A, DirInterrupt.APPR_LEFT)
		var caught: bool = _toEngage(S, drift * BH / float(maxi(1, n)))
		var miss: Dictionary = _cue("snap_miss", 0)
		if drift < 1.5:
			ok(caught and miss.is_empty(), "a rival drifting %.1f bh in its flight is caught (trackMax %.1f)" % [drift, float(SimWell.cfg().snap.trackMax)])
		else:
			ok(not caught and not miss.is_empty() and miss.text == "drift" and _fed("the snap missed") and _fed("SNAP CAPPED"), "a rival drifting %.1f bh misses: no exchange, the feed's line, snap_miss \"drift\" on him (%.1f bh)" % [drift, float(miss.get("amount", 0.0))])
		SimCore.dispose(S)


func _slips() -> void:
	for how in ["dodge", "lt", "held"]:
		var S := _pair(15.0)
		var A = S.fighters[0]
		var D = S.fighters[1]
		var hold: int = 8 if how == "held" else 0
		ok(_toFlight(S, 0.0, hold) > 0, how + ": the snap flies")
		_step(S, _in(false, 0.0, true), _in(false, 0.0, false, hold))
		var t0: int = S.tick
		_step(S, _in(false, 0.0, true), _in(false, 0.0, false, 8 if how != "dodge" else 0, how == "dodge"))
		var committed: bool = (_req(A) & DirBands.COMMIT) != 0
		if not committed and how != "held":
			print("      %s: tick %d, D dodgeTick %d, D mask %d, req %d, left %d, wind %d, rush %s tgt %s, flags %d" % [how, S.tick, D.act.dodgeTick, int(D.input.stanceMask), _req(A), DirInterrupt.gi(A, DirInterrupt.APPR_LEFT), DirInterrupt.gi(A, DirInterrupt.APPR_WIND), str(A.rush != null), str(A.rush.tgt != null if A.rush != null else false), DirBands._sg(A, DirBands.SN_F)])
		if how == "held":
			ok(not committed and A.rush != null and A.rush.tgt == D, "LT held from before the snap is no slip: it still follows him")
		else:
			var px: float = A.rush.px if A.rush != null else -1.0
			ok(committed and A.rush != null and A.rush.tgt == null and _fed("SNAP COMMITTED"), "%s pressed mid-flight (tick %d) commits the snap on that tick" % [how, t0 + 1])
			D.x = SimWrap.wrap(D.x + 0.5 * BH)
			_step(S, _in(false, 0.0, true), null)
			ok(A.rush == null or A.rush.px == px, "%s: committed, it follows him no more (its point stays)" % how)
		SimCore.dispose(S)


func _away() -> void:
	var S := _pair(10.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	ok(A.wel.zone == SimWell.IN, "10 bh is inside his well (zone %d, well %.1f bh)" % [A.wel.zone, float(D.wel.r) / BH])
	ok(DirBands.pressBand(S, A, D) == DirBands.MID, "with the stick at rest a press there reads the middle band")
	_step(S, _in(false, -1.0), null)
	ok(DirBands.heldAwayIn(S, A, D) and DirBands.pressBand(S, A, D) == DirBands.FAR, "held away, a press there reads the far band")
	_step(S, _in(true, -1.0), null)
	var started: bool = false
	for _t in range(30):
		started = started or DirBands.pending(A) or A.rush != null
		_step(S, _in(false, -1.0), null)
	ok(not started and _fed("HELD AWAY") and _fed("TAUNTS"), "held away, the press is the far tap: a taunt, no approach starts")
	SimCore.dispose(S)


func _taunt() -> void:
	var S := _pair(10.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	DirBands.farPress(S, D, A, SimAct.LIGHT, 0, S.tick)
	ok(DirBands.taunting(D), "the rival taunts")
	_step(S, _in(false, -1.0), null)
	_step(S, _in(true, -1.0), null)
	var started: bool = false
	for _t in range(20):
		started = started or DirBands.pending(A) or A.rush != null or D.rush != null
		_step(S, _in(false, -1.0), null)
	ok(not started and (_req(A) & DirBands.MEET) == 0, "against a taunting rival, held away: no meeting, the far kit")
	SimCore.dispose(S)


func _held(gc: int) -> void:
	DirInterrupt.setGrabChargeForce(gc)
	var hold: int = int(DirBands.data().charge.light.holdTicks)
	var tag: String = "grabCharge " + ("on" if gc == 1 else "off")
	# held away to the hold's tick: it waits where he stands, his well swells, and it flies in when the stick comes back
	var S := _pair(10.0)
	var A = S.fighters[0]
	_step(S, _in(false, -1.0), null)
	_step(S, _in(true, -1.0), null)
	var started: bool = false
	for _t in range(hold + 20):
		started = started or DirBands.pending(A)
		_step(S, _in(false, -1.0, true), null)
	ok(not started and (DirBands._sg(A, DirBands.SN_F) & DirBands.SNF_HOLD) != 0 and not _cue("charge_in_place", 0).is_empty(), tag + ": a taunt from a press held away, held into a charge with the stick away, waits where he stands")
	ok(A.wel.chg > 0, tag + ": his well swells while he holds it (charge %d)" % A.wel.chg)
	_step(S, _in(false, 0.0, true), null)
	ok(DirBands.pending(A) and (_req(A) & DirBands.CHARGE) != 0, tag + ": the stick back at rest, the button still down: it flies in")
	SimCore.dispose(S)
	# let go while the stick is still away: nothing
	S = _pair(10.0)
	A = S.fighters[0]
	_step(S, _in(false, -1.0), null)
	_step(S, _in(true, -1.0), null)
	for _t in range(hold + 5):
		_step(S, _in(false, -1.0, true), null)
	_step(S, _in(false, -1.0), null)
	var after: bool = false
	for _t in range(10):
		after = after or DirBands.pending(A)
		_step(S, _in(false, -1.0), null)
	ok(not after and (DirBands._sg(A, DirBands.SN_F) & DirBands.SNF_HOLD) == 0 and _fed("LETS THE CHARGE GO"), tag + ": let go with the stick still away, it ends for nothing")
	SimCore.dispose(S)
	# the stick at rest when the hold comes: it flies in then
	S = _pair(10.0)
	A = S.fighters[0]
	_step(S, _in(false, -1.0), null)
	_step(S, _in(true, -1.0), null)
	var went: int = -1
	for t in range(hold + 10):
		_step(S, _in(false, 0.0, true), null)
		if went < 0 and DirBands.pending(A):
			went = t
	ok(went >= 0 and (_req(A) & DirBands.CHARGE) != 0, tag + ": the stick at rest when the hold comes, it flies in (tick %d of the hold)" % went)
	SimCore.dispose(S)


func _rest() -> void:
	var S := _pair(10.0)
	var A = S.fighters[0]
	_step(S, _in(true), null)
	ok(DirBands.pending(A) and (_req(A) & DirBands.SNAP) != 0 and _fed("SNAP"), "the same press with the stick at rest snaps")
	SimCore.dispose(S)
	S = _pair(10.0)
	A = S.fighters[0]
	_step(S, _in(true, 1.0), null)
	ok(DirBands.pending(A) and (_req(A) & DirBands.SNAP) != 0, "... and with the stick toward him")
	SimCore.dispose(S)


func _off() -> void:
	var S := _pair(10.0, {"well": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	ok(A.wel == null and DirBands.wellBand(S, A, D) == DirBands.band(A, D) and DirBands.pressBand(S, A, D) == DirBands.band(A, D), "the well off: the press's band is the band")
	var n0: int = A.act.dirI.size()
	_step(S, _in(true, -1.0), null)
	ok(DirBands.pending(A) and (_req(A) & DirBands.SNAP) == 0 and not _fed("HELD AWAY"), "the well off: the press held away at 10 bh is today's lunge")
	ok(A.act.dirI.size() <= DirBands._sb(), "the well off: the snap's slots are never written (%d integers, the snap's start at %d)" % [A.act.dirI.size(), DirBands._sb()])
	SimCore.dispose(S)


func _calls() -> void:
	var S := _pair(6.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	ok(A.wel.own == 1, "the well's latch is his own before a knock-back")
	DirRecoil.knocked(S, D, A, 100.0, 2, S.tick + 10)
	ok(A.wel.own == 0, "a knock-back sent (DirRecoil.knocked): no draw for him until his own next input")
	D.wel.own = 1
	DirLaunch.knockBack(S, A, D)
	ok(D.wel.own == 0, "the old profiles' shove (DirLaunch.knockBack): the same")
	SimCore.dispose(S)


## A's snap flying from 15 bh while D flies away with the stick held (+x) and LT held from before it (dmask 8: no slip), the dash as
## given. Returns [whether D was over the flat-out line on any tick of it, whether the snap was marked].
func _flyAway(S: SimState, dmask: int, dash: bool) -> Array:
	var A = S.fighters[0]
	var D = S.fighters[1]
	var over: bool = false
	for _t in range(60):
		if not DirBands.pending(A):
			break
		var di := _in(false, 1.0, false, dmask)
		di.dash = dash
		_step(S, _in(false, 0.0, true), di)
		over = over or DirBands.fliesFlat(S, D)
	return [over, (DirBands._sg(A, DirBands.SN_F) & DirBands.SNF_ESC) != 0]


func _escape() -> void:
	var mul: float = float(DirAI.skill().snapFlee)
	var S := _pair(15.0)
	var A = S.fighters[0]
	ok(_toFlight(S, 0.0, 8) > 0, "flat out: the snap flies (his LT held from before it)")
	var r: Array = _flyAway(S, 8, true)
	var miss: Dictionary = _cue("snap_miss", 0)
	ok(r[0] and r[1], "flying away flat out (over %.1f times his plain flight) marks the snap as his escape" % mul)
	ok(not miss.is_empty() and miss.text == "escape" and _fed("he escaped it"), "... and its miss is \"escape\" with the feed's line, not \"drift\" (%s, %.1f bh)" % [str(miss.get("text", "none")), float(miss.get("amount", 0.0))])
	SimCore.dispose(S)
	S = _pair(15.0)
	A = S.fighters[0]
	ok(_toFlight(S) > 0, "plain: the snap flies")
	r = _flyAway(S, 0, false)
	miss = _cue("snap_miss", 0)
	ok(not r[0] and not r[1], "flying away at plain speed is no escape: never over the line, the snap unmarked")
	ok(miss.is_empty() or miss.text == "drift", "... it's caught, or a miss is a drift (%s)" % str(miss.get("text", "caught")))
	SimCore.dispose(S)
	S = _pair(15.0, {"flee": true})
	A = S.fighters[0]
	var D = S.fighters[1]
	ok(S.fleeOn and D.fle != null, "the flee rules on through the setup")
	var n: int = _toFlight(S)
	ok(n > 0, "flee run: the snap flies")
	D.fle.backLeft = 60   # his back turned for the flight: a flee run (the flee rules' RUNS WITH THE BACK TURNED)
	var caught: bool = _toEngage(S, 2.5 * BH / float(maxi(1, DirInterrupt.gi(A, DirInterrupt.APPR_LEFT) + 1)))
	miss = _cue("snap_miss", 0)
	ok(not caught and not miss.is_empty() and miss.text == "escape", "a rival on a flee run drifting 2.5 bh: the miss is his escape (%s)" % str(miss.get("text", "caught")))
	SimCore.dispose(S)


func _computer() -> void:
	var S := _pair(10.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var mul: float = float(DirAI.skill().snapFlee)
	var plain: float = DirBrawl._flySpeed(S, D)
	ok(mul == 1.5, "ai.json snapFlee is 1.5, every level (%s)" % str(mul))
	D.vx = 1.4 * plain
	var slow: bool = DirBands.fliesFlat(S, D)
	D.vx = 1.6 * plain
	ok(not slow and DirBands.fliesFlat(S, D), "flat out is faster than 1.5 times his plain flight (%.0f a second): 1.4 times isn't, 1.6 is" % plain)
	var i := _in(true)
	ok(DirBands.snapWould(S, A, D, i), "a plain press at 10 bh would snap (on %s, wel %s, mode %d, mask %d, hold %d, band %d)" % [str(DirBands.snapOn(S)), str(A.wel != null), i.mode, i.stanceMask, DirInterrupt.gi(A, DirInterrupt.AI_HOLD), DirBands.wellBand(S, A, D)])
	ok(not DirBands.snapWould(S, A, D, _in(true, 0.0, false, 8)), "... with LT it would not")
	DirBands.aiNoSnap(S, A, D, i)
	var fed: String = ""
	for l in S.out.feed:
		fed += str(l.tag) + ": " + str(l.sub) + " | "
	S.out.feed.clear()
	var flew: bool = (i.stanceMask & DirZip.LT) != 0 and (i.light or i.heavy or i.sig)
	if DirZip.on():
		ok(flew and fed.find("WON'T SNAP") >= 0 and fed.find("goes in with LT") >= 0, "the computer at a rival flying flat out, ki to pay: LT with its button in place of the snap (%s)" % fed)
	else:
		ok(not flew and i.dash and fed.find("follows him flat out") >= 0, "the computer, the zip off: no press, it follows him flat out (%s)" % fed)
	A.ki = 0.0
	i = _in(true)
	DirBands.aiNoSnap(S, A, D, i)
	fed = ""
	for l in S.out.feed:
		fed += str(l.tag) + ": " + str(l.sub) + " | "
	S.out.feed.clear()
	ok(not i.light and not i.heavy and (i.stanceMask & DirZip.LT) == 0 and i.dash and i.mx == 1.0 and fed.find("follows him flat out") >= 0, "... no ki for it: no press, and it follows him flat out (%s)" % fed)
	SimCore.dispose(S)


## Game Design 2026-12-03: an escape miss carries him on, as momentum. mode "none" (no input: the snap's button still held), "lt" (LT held
## and the stick toward him, flat out), "away" (the stick away from him). {started, ct1: the carry's end after his first tick, v: his speed
## along the line toward the rival for 8 ticks after the miss, sp: the snap's speed, ex: an exchange started, fed}.
func _carryRun(mode: String) -> Dictionary:
	var S := _pair(15.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var r: Dictionary = {"started": false, "ct1": -1, "v": [], "sp": maxf(float(SimWell.cfg().snap.floorSpeed), SimPower.flatFor(S, A)), "ex": false, "fed": ""}
	if _toFlight(S, 0.0, 8) <= 0:
		SimCore.dispose(S)
		return r
	for _t in range(60):
		if not DirBands.pending(A):
			break
		var di := _in(false, 1.0, false, 8)
		di.dash = true
		_step(S, _in(false, 0.0, true), di)
	r.started = DirBands._sg(A, DirBands.SN_CT) > 0
	for t in range(8):
		var ai := _in(false, 0.0, true)
		if mode == "lt":
			ai = _in(false, 1.0, true, 8)
			ai.dash = true
		elif mode == "away":
			ai = _in(false, -1.0, true)
		var di := _in(false, 1.0, false, 8)
		di.dash = true
		var x0: float = A.x
		_step(S, ai, di)
		(r.v as Array).append(SimWrap.sdx(x0, A.x) / SimConst.DT)
		if t == 0:
			r.ct1 = DirBands._sg(A, DirBands.SN_CT)
		r.ex = bool(r.ex) or DirBrawl.exOf(S) != null
	for l in feed:
		if l.find("CARRIES ON") >= 0 or l.find("TAKES OVER") >= 0:
			r.fed += l.substr(l.find(" ") + 1) + " | "
	SimCore.dispose(S)
	return r


func _carry() -> void:
	var n: int = int(DirBands.data().escapeCarry.ticks)
	var a: Dictionary = _carryRun("none")
	var v: Array = a.v
	ok(bool(a.started) and (a.fed as String).find("CARRIES ON") >= 0 and not bool(a.ex), "an escape miss carries him on (escapeCarry %d ticks): fed, no exchange (%s)" % [n, a.fed])
	ok(v.size() == 8 and float(v[0]) > 0.9 * float(a.sp) and float(v[0]) <= float(a.sp) + 1.0 and float(v[7]) < float(v[0]) and float(v[7]) > 0.6 * float(a.sp) and int(a.ct1) > 0, "... with no input it keeps the snap's speed after him and eases off: %.0f, then %.0f after 8 ticks (the snap's %.0f), still carrying" % [float(v[0]) if v.size() > 0 else -1.0, float(v[7]) if v.size() > 7 else -1.0, float(a.sp)])
	var b: Dictionary = _carryRun("lt")
	var vb: Array = b.v
	ok(bool(b.started) and int(b.ct1) == 0 and (b.fed as String).find("TAKES OVER") >= 0 and vb.size() == 8 and float(vb[7]) > float(vb[1]) and float(vb[7]) > 0.0, "LT held (the stick toward him) takes over on his first tick, and he flies on after him under his own flight: %.0f, then %.0f (%s)" % [float(vb[1]) if vb.size() > 1 else -1.0, float(vb[7]) if vb.size() > 7 else -1.0, b.fed])
	var c: Dictionary = _carryRun("away")
	var vc: Array = c.v
	ok(bool(c.started) and int(c.ct1) == 0 and (c.fed as String).find("TAKES OVER") >= 0 and vc.size() == 8 and float(vc[7]) < 0.0 and float(vc[7]) < float(v[7]), "the stick away takes over on his first tick and brakes: %.0f after 8 ticks, against %.0f carried" % [float(vc[7]) if vc.size() > 7 else 0.0, float(v[7]) if v.size() > 7 else 0.0])
	var S := _pair(15.0)
	var A = S.fighters[0]
	_toFlight(S)
	_toEngage(S, 2.5 * BH / float(maxi(1, DirInterrupt.gi(A, DirInterrupt.APPR_LEFT) + 1)))
	var miss: Dictionary = _cue("snap_miss", 0)
	ok(not miss.is_empty() and miss.text == "drift" and DirBands._sg(A, DirBands.SN_CT) == 0, "a drift miss keeps the brake: no carry (%s)" % str(miss.get("text", "caught")))
	SimCore.dispose(S)


## The right stick's intent: pushed out this tick (push), or nothing on it.
func _rs(mx: float, push: bool) -> SimIntent:
	var i := SimIntent.new()
	i.mx = mx
	i.rsStart = push
	i.rsHeld = push
	i.rsDir = SimStrikeRead.RIGHT
	return i


## press.padAnswers, the right stick with the left stick held away, inside the well and beyond it: a flick starts no flight
## (he is never flown back toward the rival), taunts nobody and says "Steering away"; a hold charges where he stands, is thrown there if let go still steering away, and flies in
## if let go with the stick back; in reach nothing changes (gravity-well-reading.md ruling 2). His facing is not read: a free
## fighter faces his rival every tick (SimFighter), pressed or not, so the flight is what these can catch.
func _stickAway() -> void:
	DirBlast.setPadForce(1)
	DirStick.setForce(1)
	DirInterrupt.setGrabChargeForce(1)
	for bh in [10.0, 25.0]:
		var S0 := _pair(bh)
		var A0 = S0.fighters[0]
		for _t in range(5):
			_step(S0, _in(false, -1.0), null)
		cues.clear()
		_step(S0, _rs(-1.0, true), null)
		var let_go := _rs(-1.0, false)
		let_go.rsRelease = true
		_step(S0, let_go, null)
		var went: bool = false
		var back0: bool = false
		var mark0: float = _apart(S0)
		for _t in range(30):
			went = went or DirBands.pending(A0) or A0.rush != null
			back0 = back0 or _cameBack(S0, mark0)
			_step(S0, _in(false, -1.0), null)
		ok(not went and not back0 and _cue("taunt_start", 0).is_empty(), "padAnswers, %d bh: a flick while steering away starts no flight and no taunt, and he isn't flown back (flew %s, came back %s)" % [int(bh), str(went), str(back0)])
		ok(String(_cue("stick_refused", 0).get("source", "")) == "steering", "... and says Steering away ('%s')" % String(_cue("stick_refused", 0).get("source", "")))
		SimCore.dispose(S0)
	var S := _pair(10.0)
	var A = S.fighters[0]
	for stays in [true, false]:
		if not stays:
			SimCore.dispose(S)
			S = _pair(10.0)
			A = S.fighters[0]
		for _t in range(5):
			_step(S, _in(false, -1.0), null)
		cues.clear()
		_step(S, _rs(-1.0, true), null)
		ok(DirBrawl.inPlace(A) and not DirBands.pending(A), "padAnswers: a push while steering away charges where he stands from the push")
		var out := _rs(-1.0, false)
		out.rsHeld = true
		var went: bool = false
		var mark: float = _apart(S)
		for _t in range(100):   # past the ticks a charge would go by itself at
			_step(S, out, null)
			went = went or DirBands.pending(A) or _cameBack(S, mark)
		ok(not went and DirBrawl.inPlace(A) and _cue("stick_refused", 0).is_empty(), "... and it stays there while the stick is kept out, however long")
		if stays:
			var up := _rs(-1.0, false)
			up.rsRelease = true
			_step(S, up, null)
			var flew: bool = false
			for _t in range(20):
				flew = flew or DirBands.pending(A) or A.rush != null or _cameBack(S, mark)
				_step(S, _in(false, -1.0), null)
			ok(not flew and String(_cue("charge_drop", 0).get("text", "")) == "reach", "... let go while still steering away, it's thrown where he stands, with no flight")
		else:
			var still := _rs(0.0, false)
			still.rsHeld = true
			_step(S, still, null)
			_step(S, still, null)
			ok(DirBands.pending(A), "... the left stick back with the right still out, it flies in, as a held Y does")
	SimCore.dispose(S)
	S = _pair(1.0)
	for _t in range(5):
		_step(S, _in(false, -1.0), null)
	cues.clear()
	_step(S, _rs(-1.0, true), null)
	var tap := _rs(-1.0, false)
	tap.rsRelease = true
	_step(S, tap, null)
	for _t in range(20):
		_step(S, _in(false, -1.0), null)
	ok(String(_cue("stick_refused", 0).get("source", "")) != "steering", "padAnswers: in reach a flick strikes while he gives ground")
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	DirStick.setForce(-1)
	DirBlast.setPadForce(-1)

## press.padAnswers, B held with the left stick held away inside the well: it waits where he stands, as a held Y does, and is
## not dropped on the tick it starts (the line reads B's button, not Y's).
func _bAway() -> void:
	DirBlast.setPadForce(1)
	DirInterrupt.setGrabChargeForce(1)
	var hold: int = int(DirBands.data().charge.heavy.holdTicks)
	var S := _pair(10.0)
	var A = S.fighters[0]
	_step(S, _in(false, -1.0), null)
	var down := _in(false, -1.0)
	down.sig = true
	down.sigHeld = true
	_step(S, down, null)
	var still := _in(false, -1.0)
	still.sigHeld = true
	for _t in range(hold + 20):
		_step(S, still, null)
	ok((DirBands._sg(A, DirBands.SN_F) & DirBands.SNF_HOLD) != 0 and _cue("charge_feint", 0).is_empty(), "padAnswers: B held, the stick held away inside the well, waits where he stands")
	var back := _in(false, 0.0)
	back.sigHeld = true
	_step(S, back, null)
	ok(DirBands.pending(A) and (_req(A) & DirBands.CHARGE) != 0, "... the stick back at rest, B still down: it flies in")
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	DirBlast.setPadForce(-1)


## press.padAnswers: a punish or a riposte the right stick sends from far gains no crouch (its opening is its own).
func _farOpening() -> void:
	DirBlast.setPadForce(1)
	var S := _pair(25.0)
	var A = S.fighters[0]
	DirStick.asking = true
	DirBands.begin(S, A, S.fighters[1], SimAct.HEAVY, 0, S.tick, DirInterrupt.OPEN_PLAIN)
	DirStick.asking = false
	ok(DirBands.pending(A) and DirInterrupt.gi(A, DirInterrupt.APPR_WIND) == 0, "padAnswers: a punish from far goes at once, no crouch (%d)" % DirInterrupt.gi(A, DirInterrupt.APPR_WIND))
	SimCore.dispose(S)
	DirBlast.setPadForce(-1)


## press.padAnswers, the planted push's finer points: a flick across a hit-stop is still a flick; a far X beside the charge is
## no taunt; and a rollback across the release throws the same.
func _steerTidy() -> void:
	DirBlast.setPadForce(1)
	DirStick.setForce(1)
	DirInterrupt.setGrabChargeForce(1)
	var S := _steerPush()
	S.dirS.stop = 0.5   # a hit-stop on the tick after the push, longer than the stick's dwell
	for _t in range(40):
		_step(S, _in(false, -1.0), null)
	ok(String(_cue("stick_refused", 0).get("source", "")) == "steering", "padAnswers: a flick across a hit-stop still says Steering away ('%s')" % String(_cue("stick_refused", 0).get("source", "")))
	SimCore.dispose(S)

	S = _steerPush()
	var A = S.fighters[0]
	var out := _rs(-1.0, false)
	out.rsHeld = true
	for _t in range(20):
		_step(S, out, null)
	_bring(S, 10.0)
	_step(S, out, null)
	var in_well: bool = DirBands.heldAwayIn(S, A, S.fighters[1])   # the tap must take the in-well way in, where a taunt's mark is set
	cues.clear()
	var tap := _rs(-1.0, false)
	tap.rsHeld = true
	tap.light = true
	tap.lightHeld = true
	_step(S, tap, null)
	ok(String(_cue("press_refused", 0).get("source", "")) == "charging" and _cue("taunt_start", 0).is_empty() and DirBrawl.inPlace(A), "padAnswers: X from far while the stick charges is no taunt, and says Charging")
	ok(in_well and (DirBands._sg(A, DirBands.SN_F) & DirBands.SNF_AWAY) == 0, "... and leaves no taunt's mark for a later hold (in the well %s)" % str(in_well))

	# a snapshot with the charge planted, its release, the restore and the same release again
	var snap: NetSnapshot = NetSnapshot.take(S)
	var first: Array = _steerRelease(S)
	NetSnapshot.restore(S, snap)
	var again: Array = _steerRelease(S)
	ok(first[0] == "reach" and again[0] == first[0] and again[1] == first[1], "padAnswers: a rollback across the release throws it the same ('%s' then '%s')" % [first[0], again[0]])
	SimCore.dispose(S)

	# the rival brought into reach after 80 ticks, the right stick still out and the left still away: it never goes by itself
	S = _steerPush()
	A = S.fighters[0]
	var kept := _rs(-1.0, false)
	kept.rsHeld = true
	for _t in range(80):
		_step(S, kept, null)
	for _t in range(10):
		_bring(S, 1.0)
		_step(S, kept, null)
	var near: bool = DirBands.band(A, S.fighters[1]) == DirBands.CLOSE
	ok(near and DirBrawl.inPlace(A) and not DirBands.pending(A) and _cue("charge_drop", 0).is_empty(), "padAnswers: the rival come into reach, the stick still out while steering away: nothing is thrown (in reach %s)" % str(near))
	_bring(S, 1.0)
	var lift := _rs(-1.0, false)
	lift.rsRelease = true
	_step(S, lift, null)
	ok(not DirBrawl.inPlace(A), "... until it's let go")
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	DirStick.setForce(-1)
	DirBlast.setPadForce(-1)


## Puts the rival bh body heights off A, level with him and still.
func _bring(S: SimState, bh: float) -> void:
	var A = S.fighters[0]
	var D = S.fighters[1]
	D.x = SimWrap.wrap(A.x + bh * BH)
	D.y = A.y
	D.vx = 0.0
	D.vy = 0.0


## How far apart along the ground A and the rival are. A scripted flight moves him without setting his speed, so whether
## he was flown back is read from this.
func _apart(S: SimState) -> float:
	return absf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x))


## Whether A is now over a body height nearer the rival than the mark.
func _cameBack(S: SimState, mark: float) -> bool:
	return _apart(S) < mark - BH


## A match with A ten body heights off, steering away, and the right stick just pushed.
func _steerPush() -> SimState:
	var S := _pair(10.0)
	for _t in range(5):
		_step(S, _in(false, -1.0), null)
	cues.clear()
	_step(S, _rs(-1.0, true), null)
	return S


## Lets the right stick go, the left still away, and runs on: what the charge said, and the state after.
func _steerRelease(S: SimState) -> Array:
	cues.clear()
	var up := _rs(-1.0, false)
	up.rsRelease = true
	_step(S, up, null)
	for _t in range(20):
		_step(S, _in(false, -1.0), null)
	return [String(_cue("charge_drop", 0).get("text", "")), SimHash.stateHash(S)]
