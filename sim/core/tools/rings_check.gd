extends SceneTree
## Two rings on one planet, step 1 (sim/core/rings.gd; docs/architecture/rings.md; Game Design's rulings-2026-12-19.md
## section 9.7): godot --headless --path . --script res://sim/core/tools/rings_check.gd
## On the 2v2 stage harness with the rings on (the setup's "rings", whatever data/fight/rings.json says), four computer
## fighters, both locks off:
## - the rings part with the fights apart, and a swing on one ring turns only that ring's line
## - a body of the other ring stands in this ring's line at his true place on the planet
## - the hash sees the second ring's line, and only that; a rollback mid-split replays the same ticks; the live state
##   shares no arrays
## - the rings rejoin when the fights come truly near, the ring of the player who unlocked last easing onto the other's,
##   and no fight keeps a line once joined; they part again, a locked ring follows its partner, and a tap with the partner
##   locked turns the tapper's ring onto him and joins them (the ring first turned 20 degrees off, so the tap has work to do)
## - the whole run twice gives one hash; a setup's "rings": false is the data's off
## - the partners' distance decides (step 2b): the rings part with the partners apart though the fights' nearest bodies are near; a rejoin
##   waits at a distance between the merge and the parting while the partners stand still, starts there once they close fast, and,
##   once started, finishes though they turn and fly apart; started and joined counts agree
## - with the juggle on (step 2), a join carries a juggled body of the moved fight across: the rings join with it in the air,
##   its place and its motion run on through the join without a jump, and it lands when its arc said it would
## - the cross pass, four idle players: a bolt on one ring goes over and hits an enemy of the other ring where the lines
##   cross, passes his partner there, and misses an enemy truly off its line; so does a beam
## --negative-control blinds the stand-ins (a body of the other ring read at his own line's numbers), and the checks have
## to see it (blind, a join also leaves a juggled body's arc in its old line's numbers). It runs only the rows blindness breaks
## (the main run once, the two off the line and the juggled join), to keep CI short.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


func _new(seed: int, rings: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": true, "p2": true, "p3": true, "p4": true}, {"intro": false, "fights": 2, "cross": true, "horde": false, "rings": rings})
	return S


func _h(S: SimState) -> String:
	return str(SimHash.stateHash(S).gameplay)


## Fight 1's bodies put half the ring on from fight 0's player, keeping their spacing, so the fights are apart (the
## harness starts them so already).
func _apart(S: SimState, part: float = 0.25) -> void:
	var fs: Array = S.stage.fights[1].fighters
	var d: float = SimWrap.sdx(fs[0].x, SimWrap.wrap(S.fighters[0].x + SimConst.NC * SimConst.COL * part))
	for f in fs:
		f.x = SimWrap.wrap(f.x + d)


## Planet point of a body of fight i (i's line), or of a stand-in in the line of the fight in S.
func _pt(fr, x: float, z: float) -> Vector3:
	SimField.placeIn(fr, x, z)
	return Vector3(SimField.ox, SimField.oy, SimField.oz)


func _run(seed: int, log_: Array) -> String:
	var S := _new(seed, true)
	if S.frame == null or not S.ringsOn:
		ok(false, "rings on: field world %s, ringsOn %s" % [S.frame != null, S.ringsOn])
		return ""
	SimRings.lock(S, 0, false)
	SimRings.lock(S, 1, false)
	_apart(S)
	SimCore.step(S)
	ok(S.stage.split and S.stage.parted == 1, "the rings part with both unlocked and the fights apart")
	ok(S.stage.cur == 0, "S holds fight 0 after the step")
	# fight 1's ring alone swings 40 degrees about its first body
	SimStage.enter(S, 1)
	var p1 = S.fighters[0]
	var okAsk: bool = SimSwing.ask(S, {"deg": 40.0, "cause": "launch", "pivotX": p1.x})
	SimStage.enter(S, 0)
	ok(okAsk, "a swing on fight 1's ring is taken")
	var f0 = S.frame.copy()
	for t in range(240):
		SimCore.step(S)
	ok(S.stage.split, "still split while apart")
	var fr1 = S.stage.fights[1].line.frame
	SimRings._normal(S.frame)
	var a := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	SimRings._normal(fr1)
	var b := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	var ang: float = rad_to_deg(acos(clampf(absf(a.dot(b)), 0.0, 1.0)))
	log_.append("after the swing: lines %.2f deg apart; fight 0's line moved %s" % [ang, not (S.frame.px == f0.px and S.frame.tx == f0.tx)])
	ok(ang > 5.0, "fight 1's line turned away from fight 0's (%.2f deg)" % ang)
	# stand-ins are the true planet points
	var worst: float = 0.0
	for g in S.stage.fights[1].fighters:
		SimRings.standIn(S, g)
		var p: Vector3 = _pt(fr1, g.x, g.z)
		var q: Vector3 = _pt(S.frame, SimRings.sx, SimRings.sz)
		worst = maxf(worst, (p - q).length() * SimField.R)
	ok(worst < 1.0e-6, "a stand-in is the body's true place (off by %s units)" % str(worst))
	# the hash sees fight 1's line
	var h0: String = _h(S)
	var keep = S.stage.fights[1].line.frame.tx
	S.stage.fights[1].line.frame.tx += 1.0e-9
	ok(_h(S) != h0, "the hash sees fight 1's own line")
	S.stage.fights[1].line.frame.tx = keep
	ok(_h(S) == h0, "and only that")
	# rollback mid-split
	var snap = NetSnapshot.take(S)
	var hs: Array = []
	for t in range(120):
		SimCore.step(S)
		hs.append(_h(S))
	NetSnapshot.restore(S, snap)
	var same: bool = true
	for t in range(120):
		SimCore.step(S)
		same = same and _h(S) == hs[t]
	ok(same, "a rollback mid-split replays the same 120 ticks")
	ok(NetSnapshot.aliasAudit(S).is_empty(), "no shared arrays in the live state: %s" % [NetSnapshot.aliasAudit(S)])
	# the rejoin: fight 1's bodies brought truly near fight 0's
	# both fights moved to where the two lines cross (with depth off a body stands on its own line): fight 0's pair there on
	# its line, fight 1's 400 units on along its own
	var c: Vector3 = a.cross(b).normalized()
	SimField.stripIn(S.frame, c.x, c.y, c.z)
	var xa: float = SimField.sx
	SimField.stripIn(S.stage.fights[1].line.frame, c.x, c.y, c.z)
	var xb: float = SimField.sx
	var k: int = 0
	for f in S.fighters:
		f.x = SimWrap.wrap(xa - 200.0 * k)
		f.vx = 0.0
		k += 1
	k = 0
	for g in S.stage.fights[1].fighters:
		g.x = SimWrap.wrap(xb + 400.0 + 200.0 * k)
		g.vx = 0.0
		k += 1
	var before: Array = []
	for g in S.stage.fights[1].fighters:
		before.append(_pt(S.stage.fights[1].line.frame, g.x, g.z))
	var joinedAt: int = -1
	var rj: int = -1
	for t in range(600):
		SimCore.step(S)
		if rj < 0 and S.stage.rejoining >= 0:
			rj = S.stage.rejoining
		if not S.stage.split:
			joinedAt = t
			break
	log_.append("rejoin: ring %d eased, joined after %d ticks" % [rj, joinedAt])
	ok(joinedAt >= 0 and S.stage.merged == 1, "the rings rejoin when the fights come near (joined at %d)" % joinedAt)
	ok(rj == 1, "the ring of the player who unlocked last eases (%d)" % rj)
	for i in range(2):
		ok(S.stage.fights[i].line == null, "no fight keeps a line once joined")
	ok(S.stage.cur == 0, "S holds fight 0 after the join")
	# part again, then a tap with the partner locked
	_apart(S)
	for t in range(3):
		SimCore.step(S)
	ok(S.stage.split and S.stage.parted == 2, "they part again")
	SimStage.enter(S, 1)
	SimSwing.ask(S, {"deg": -35.0, "cause": "launch", "pivotX": S.fighters[0].x})
	SimStage.enter(S, 0)
	for t in range(200):
		SimCore.step(S)
	SimRings.lock(S, 1, true)   # fight 1's ring follows its partner
	for t in range(400):
		SimCore.step(S)
	SimRings.standIn(S, S.stage.fights[1].fighters[0])
	log_.append("follow: fight 1's player %.1f off fight 0's line; split %s" % [SimRings.sz, S.stage.split])
	# give the tap work to do: fight 0's ring turns 20 degrees about its player, who stays on both lines (the follow has nothing
	# to answer), so fight 1's player is truly off it, whatever fight 0's own swings did meanwhile
	var okOff: bool = SimSwing.ask(S, {"deg": 20.0, "cause": "launch", "pivotX": S.fighters[0].x})
	for t in range(200):
		SimCore.step(S)
	var apart: float = _apartDeg(S)
	log_.append("before the tap: lines %.2f deg apart; split %s" % [apart, S.stage.split])
	ok(okOff and S.stage.split and apart > 5.0, "before the tap the rings are apart (%.2f deg)" % apart)
	SimRings.tap(S, 0)
	var tapAt: int = -1
	for t in range(600):
		SimCore.step(S)
		if not S.stage.split:
			tapAt = t
			break
	log_.append("tap: joined after %d ticks; merged %d" % [tapAt, S.stage.merged])
	ok(tapAt > 10 and S.stage.merged == 2, "a tap with the partner locked turns the ring onto him and joins the rings (%d)" % tapAt)
	for t in range(300):
		SimCore.step(S)
	return _h(S)


## Rings step 2: the rings part, fight 1's ring turns 40 degrees and fight 0's 25 the other way (each about its own player, so
## their strips differ), both fights are brought to the crossing (as _run's rejoin), and once the rejoin's ease has the
## lines within 6 degrees fight 1's second body is sent on a long arc (the juggle's switch set for this match: no two-fight
## match runs it yet; four idle players, so nothing but the rings and the arc moves it). Watched in planet terms each tick: its
## place and height, so a jump at the join shows.
func _jugJoin(seed: int, log_: Array) -> void:
	var S := SimCore.createSim()   # four idle players: the two-fight director knows nothing of the juggle and would take the body into an exchange
	SimCore.newMatch(S, seed, {"p1": false, "p2": false, "p3": false, "p4": false}, {"intro": false, "fights": 2, "cross": true, "horde": false, "rings": true})
	S.jugOn = true
	SimRings.lock(S, 0, false)
	SimRings.lock(S, 1, false)
	_apart(S)
	SimCore.step(S)
	if not S.stage.split:
		ok(false, "juggled join: the rings part")
		SimCore.dispose(S)
		return
	SimStage.enter(S, 1)
	SimSwing.ask(S, {"deg": 40.0, "cause": "launch", "pivotX": S.fighters[0].x})
	SimStage.enter(S, 0)
	SimSwing.ask(S, {"deg": -25.0, "cause": "launch", "pivotX": S.fighters[0].x})   # fight 0's ring turns too, about its own player: the two lines' strips then differ at the join
	for t in range(240):
		SimCore.step(S)
	SimRings._normal(S.frame)
	var a := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	SimRings._normal(S.stage.fights[1].line.frame)
	var b := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	var c: Vector3 = a.cross(b).normalized()
	SimField.stripIn(S.frame, c.x, c.y, c.z)
	var xa: float = SimField.sx
	SimField.stripIn(S.stage.fights[1].line.frame, c.x, c.y, c.z)
	var xb: float = SimField.sx
	var k: int = 0
	for f in S.fighters:
		f.x = SimWrap.wrap(xa - 200.0 * k)
		f.vx = 0.0
		k += 1
	k = 0
	for g in S.stage.fights[1].fighters:
		g.x = SimWrap.wrap(xb + 400.0 + 200.0 * k)
		g.vx = 0.0
		k += 1
	var J = S.stage.fights[1].fighters[1]
	var sent: bool = false
	var joinT: int = -1
	var airAtJoin: bool = false
	var due: int = -1
	var landT: int = -1
	var P: Array = []   # [planet point, height] after each tick
	for t in range(900):
		if not sent and S.stage.split and S.stage.rejoining >= 0 and _apartDeg(S) < 6.0:   # the rejoin's ease nearly done: the arc spans the join
			SimStage.enter(S, 1)
			sent = SimJuggle.send(S, J, 250.0 * signf(J.face if J.face != 0.0 else 1.0), 2000.0)
			SimStage.enter(S, 0)
		var was: bool = S.stage.split
		SimCore.step(S)
		var fr = S.stage.fights[1].line.frame if S.stage.split else S.frame
		if sent:
			P.append([_pt(fr, J.x, J.z), J.y])
		if was and not S.stage.split and joinT < 0:
			joinT = P.size() - 1
			airAtJoin = J.state == "juggled" and J.jug != null and J.jug.phase == SimJuggle.AIR
			due = joinT + (J.jug.left if J.jug != null else 0)
		if joinT >= 0 and landT < 0 and J.jug != null and J.jug.lands > 0:
			landT = P.size() - 1
		if landT >= 0 and P.size() > landT + 2:
			break
	var worst: float = -1.0
	if joinT >= 2 and P.size() > joinT + 1:
		var R: float = SimField.R
		var vb: Vector3 = (P[joinT - 1][0] - P[joinT - 2][0]) * R
		var vj: Vector3 = (P[joinT][0] - P[joinT - 1][0]) * R
		var hb: float = float(P[joinT - 1][1]) - float(P[joinT - 2][1])
		var hj: float = float(P[joinT][1]) - float(P[joinT - 1][1])
		worst = maxf((vj - vb).length(), absf(hj - hb))
	log_.append("juggled join: sent %s, joined at %d with it in the air %s; its motion across the join off by %.2f units a tick; landed at %d, due %d" % [sent, joinT, airAtJoin, worst, landT, due])
	ok(sent and joinT >= 0 and airAtJoin and S.stage.merged == 1, "with the juggle on, the rings join with a body of the moved fight in the air (sent %s, joined at %d, in the air %s)" % [sent, joinT, airAtJoin])
	ok(worst >= 0.0 and worst <= 3.0, "... its place and height run on through the join without a jump (its motion off by %.2f units a tick)" % worst)
	ok(landT >= 0 and absi(landT - due) <= 2, "... and it lands when its arc said it would (at %d, due %d)" % [landT, due])
	SimCore.dispose(S)


## Rings step 2b, four idle players on one line, fight 1 placed along it from fight 0's player: the partners' distance decides the parting, and
## a rejoin starts early only while they close, then finishes. Each partner of fight 1 is moved by hand (idle players don't).
func _partners(seed: int, log_: Array) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false, "p3": false, "p4": false}, {"intro": false, "fights": 2, "cross": true, "horde": false, "rings": true})
	var pg: float = SimRings.num("partGap", 4000.0)
	var rg: float = SimRings.num("rejoinGap", 3000.0)
	SimRings.lock(S, 0, false)
	SimRings.lock(S, 1, false)
	var P0 = S.fighters[0]
	var f1: Array = S.stage.fights[1].fighters
	# the partners far apart, the fights' nearest bodies near: fight 0's second body and fight 1's second stand 100 apart between them
	S.fighters[1].x = SimWrap.wrap(P0.x + 2500.0)
	f1[0].x = SimWrap.wrap(P0.x + pg + 500.0)
	f1[1].x = SimWrap.wrap(P0.x + 2600.0)
	for f in [S.fighters[0], S.fighters[1], f1[0], f1[1]]:
		f.vx = 0.0
		f.z = 0.0
		f.y = WorldTerrain.groundY(S, f.x) + 300.0   # in the air: the swing law slows a turn under standing bodies, and idle ones never fly
		f.vy = 0.0
	SimCore.step(S)
	var partedOk: bool = S.stage.split and S.stage.parted == 1
	log_.append("partners: parted %s with the partners %.0f apart and the nearest bodies 100" % [partedOk, pg + 500.0])
	ok(partedOk, "the partners' distance decides: the rings part with the partners past partGap though the fights' nearest bodies are near")
	if not partedOk:
		SimCore.dispose(S)
		return
	# fight 1's ring turns 30 degrees about its player, then its partner is set between the merge and the parting, still
	SimStage.enter(S, 1)
	SimSwing.ask(S, {"deg": 30.0, "cause": "launch", "pivotX": S.fighters[0].x})
	SimStage.enter(S, 0)
	for t in range(150):
		SimCore.step(S)
	var mid: float = (rg + pg) * 0.5
	var Q = f1[0]
	SimRings.standIn(S, Q)
	var way: float = signf(SimWrap.sdx(P0.x, SimRings.sx))
	var d0: float = SimRings._partnersTrue(S)
	Q.x = SimWrap.wrap(Q.x - way * (d0 - mid))   # (along his line, near fight 0's here: about the true distance)
	S.stage.partnersLast = -1.0   # (the hand's move isn't a closing speed)
	# the rings' tick alone (SimRings.tick, as SimCore runs it, fight 0 in S), so nothing but the hand moves the partners
	var still: int = 0
	for t in range(90):
		SimRings.tick(S)
		if S.stage.rejoining >= 0:
			break
		still += 1
	var dStill: float = SimRings._partnersTrue(S)
	ok(S.stage.rejoining < 0 and still == 90 and dStill > rg and dStill < pg, "a rejoin waits while the partners stand %.0f apart, between the merge (%.0f) and the parting (%.0f) (%d ticks)" % [dStill, rg, pg, still])
	# fight 1's partner closes at 1,200 units a second: the lead (closing x the ease) brings the start out to him
	var startT: int = -1
	var startD: float = -1.0
	for t in range(60):
		Q.x = SimWrap.wrap(Q.x - way * 20.0)
		SimRings.tick(S)
		if S.stage.rejoining >= 0:
			startT = t
			startD = SimRings._partnersTrue(S)
			break
	ok(startT >= 0 and startT <= 3 and startD > rg, "closing fast, the rejoin starts at once from farther than the merge distance (tick %d, %.0f apart)" % [startT, startD])
	# once started it finishes: fight 1's partner turns and flies away
	var joinT: int = -1
	for t in range(600):
		var x2: float = SimWrap.wrap(Q.x + way * 10.0)
		Q.vx = 0.0
		SimCore.step(S)   # (whole ticks now: the rejoin's ease is the rings' own swing)
		Q.x = x2
		if not S.stage.split:
			joinT = t
			break
		if S.stage.rejoining < 0:
			break
	log_.append("partners: waited %d ticks %.0f apart; closing, the rejoin started at tick %d %.0f apart; flying apart, joined after %d; starts %d, joins %d, late %d" % [still, dStill, startT, startD, joinT, S.stage.rejoinStarts, S.stage.rejoinJoins, S.stage.lateJoins])
	ok(joinT >= 0 and S.stage.rejoinStarts == 1 and S.stage.rejoinJoins == 1, "once started, a rejoin finishes though the partners fly apart (joined after %d; started %d, joined %d)" % [joinT, S.stage.rejoinStarts, S.stage.rejoinJoins])
	SimCore.dispose(S)


## Degrees between the two fights' lines (fight 0 in S).
func _apartDeg(S: SimState) -> float:
	SimRings._normal(S.frame)
	var a := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	SimRings._normal(S.stage.fights[1].line.frame)
	var b := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	return rad_to_deg(acos(clampf(absf(a.dot(b)), 0.0, 1.0)))


## The cross pass across two rings: fight 1's ring turned 30 degrees, p1 600 units short of where the lines cross on his line,
## and `who` (3: p4, an enemy in fight 1; 2: p3, his partner) standing at the crossing on fight 1's line, or `off` units on
## along it (truly off p1's line). p1 fires a bolt along his line, or with `beam` a beam 2,000 long. Returns [the target's hp
## lost, went over (a bolt) or was named the beam's first (a beam)].
func _cross(who: int, off: float, beam: bool = false) -> Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false, "p3": false, "p4": false}, {"intro": false, "fights": 2, "cross": true, "horde": false, "rings": true, "well": false})
	SimRings.lock(S, 0, false)
	SimRings.lock(S, 1, false)
	SimCore.step(S)
	if not S.stage.split:
		return [-1.0, false]
	SimStage.enter(S, 1)
	SimSwing.ask(S, {"deg": 30.0, "cause": "launch", "pivotX": S.fighters[0].x})
	SimStage.enter(S, 0)
	for t in range(240):
		SimCore.step(S)
	SimRings._normal(S.frame)
	var a := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	SimRings._normal(S.stage.fights[1].line.frame)
	var b := Vector3(SimRings.nx, SimRings.ny, SimRings.nz)
	var c: Vector3 = a.cross(b).normalized()
	SimField.stripIn(S.frame, c.x, c.y, c.z)
	var xa: float = SimField.sx
	SimField.stripIn(S.stage.fights[1].line.frame, c.x, c.y, c.z)
	var xb: float = SimField.sx
	var A = S.fighters[0]
	var q: Array = [A, S.fighters[1], S.stage.fights[1].fighters[0], S.stage.fights[1].fighters[1]]
	var T = q[who]
	A.x = SimWrap.wrap(xa - 600.0 * A.face)
	A.vx = 0.0
	A.vy = 0.0
	q[1].x = SimWrap.wrap(xa - 5000.0 * A.face)
	for k in [2, 3]:
		var g = q[k]
		g.x = SimWrap.wrap(xb + off * A.face) if k == who else SimWrap.wrap(xb + 9000.0)   # (off: on along his line, the way the shot flies)
		g.y = A.y
		g.z = 0.0
		g.vx = 0.0
		g.vy = 0.0
	var hp0: float = T.hp
	var c0: int = int(SimCross.sent.get("shot", 0))
	var bm = null
	if beam:
		bm = SimState.Beam.new()
		bm.A = A; bm.ox = A.x; bm.oy = A.y + SimShots.chest; bm.ux = A.face; bm.uy = 0.0; bm.len = 2000.0
		bm.p = 0.0; bm.t = 0.0; bm.life = 0.95; bm.w = 24.0 + A.tier * 9.0; bm.variant = "HORIZON CLEAVE"; bm.col = A.aura
		bm.sf = 1.0; bm.cap = -1; bm.pw = 1.0; bm.oz = A.z
		S.beams.append(bm)
	else:
		SimShots.fire(S, 0, "bolt", {"ux": A.face, "uy": 0.0})
	var named: bool = false
	for t in range(60):
		SimCore.step(S)
		if bm != null and String(bm.first) == String(T.keys):
			named = true
	var out: Array = [hp0 - T.hp, named if beam else int(SimCross.sent.get("shot", 0)) > c0]
	SimCore.dispose(S)
	return out


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimRings.blind = 1
	var la: Array = []
	var a: String = _run(7, la)
	_jugJoin(7, la)
	if not neg:
		_partners(7, la)
	for l in la:
		print("  " + l)
	if not neg:   # (the negative control runs only the rows blind stand-ins break: the run once, and the two off the line)
		var lb: Array = []
		var b: String = _run(7, lb)
		ok(a != "" and a == b, "the whole run twice: one hash")
		# rings off: a setup's rings false is the same as no key
		var S1 := _new(11, false)
		var S2 := SimCore.createSim()
		SimCore.newMatch(S2, 11, {"p1": true, "p2": true, "p3": true, "p4": true}, {"intro": false, "fights": 2, "cross": true, "horde": false})
		for t in range(600):
			SimCore.step(S1)
			SimCore.step(S2)
		ok(not S2.ringsOn and _h(S1) == _h(S2), "rings off by the setup is the data's off")
		var e: Array = _cross(3, 0.0)
		print("  cross: enemy at the crossing lost %.1f, went over %s" % [e[0], e[1]])
		ok(e[0] > 0.0 and e[1], "a shot on one ring goes over and hits an enemy of the other ring where he truly stands")
		var p: Array = _cross(2, 0.0)
		ok(p[0] == 0.0 and not p[1], "... and passes his partner there (lost %.1f, over %s)" % [p[0], p[1]])
		var be: Array = _cross(3, 0.0, true)
		print("  cross: a beam's enemy at the crossing lost %.1f, named first %s" % [be[0], be[1]])
		ok(be[0] > 0.0 and be[1], "a beam on one ring stops at an enemy of the other ring where he truly stands")
		var bp: Array = _cross(2, 0.0, true)
		ok(bp[0] == 0.0, "... and passes his partner there (lost %.1f)" % bp[0])
	# an enemy 300 on along his own line from the crossing, the way the shot flies: truly 150 off the shooter's line (the lines
	# are 30 degrees apart), so a shot passes him; read at his own line's numbers he'd stand in its path
	var o: Array = _cross(3, 300.0)
	ok(o[0] == 0.0 and not o[1], "a shot misses an enemy truly off its line (lost %.1f, over %s)" % [o[0], o[1]])
	var bo: Array = _cross(3, 300.0, true)
	ok(bo[0] == 0.0 and not bo[1], "a beam misses an enemy truly off its line (lost %.1f, named %s)" % [bo[0], bo[1]])
	if neg:
		print("rings_check negative control %s: the blind stand-ins made %d checks fail" % ["PASS" if fails > 0 else "FAIL", fails])
		quit(0 if fails > 0 else 1)
		return
	print("rings_check %s" % ("PASS" if fails == 0 else "FAIL"))
	print("RINGS CHECK: %d failed" % fails)   # the verdict line (node tools/gate.mjs --verdict)
	quit(1 if fails > 0 else 0)
