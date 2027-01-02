extends SceneTree
## Hands off a skidding body that holds LT (interrupts.json handsOff, off; sim/director/hands.gd; docs/director/pending/hands-off; Game Design's the-skid.md section 3, SK-14). Bodies sent low along open
## ground, harder tier by tier from 1 to 4, both ways, and the real throw (the stick held toward to its top and let go, the throw's own switch on):
##   - LT held from the send: a chase started at once is there before the stop, and nothing lands until 12 ticks after control: not the chase, nor a mashed X, a mashed B, a grab, a zip or the right stick
##   - LT never held: the same whole state as with the switch off, chased with X, and no slot of its state is sized
##   - LT down part way: nothing from that tick. LT let go part way: the chaser beside them catches
##   - a guard turns the blow that waited; a dodge tapped as they come up makes it miss; an attack of theirs ends the 12 ticks
##   - what the chaser does meanwhile: beside the body all the way, never under the ground, no jump, and in striking distance as they come up
##   - `letGoGap`: LT let go to no effect isn't punished for that many ticks; LT down again within them is safe on; and a body that stops within them has only what's left of them. `fallGap` is the same
##     for a fall
##   - `ride.waitAtStop`: the chaser flies ahead and is waiting where the body stops, and catches all the same when LT comes up
##   - with the skid's ways out on (Simulation's, skid.json; the rows above run with them off): nothing lands on a real throw's body that digs to the stop or gets up, until 12 ticks after control, and one
##     that lets go too soon and falls is hit after 18
##   - leaving the ground (a take-off's, step 2): the chase ends there with no blow to follow, one already waiting at the landing goes too, and hands stay off for the same 12 ticks
##   - a real take-off (skid.json `takeOff`): the chase ends on the let-go tick with this switch on or off, a press in the ticks before they leave starts none, in two against two the other fight's
##     chase goes on, and nothing lands for 12 ticks after they leave
##   - energy isn't held: a bolt and a blast land in the skid, and neither sends it again
##   - left out: a finisher's send, Pile-On, the computer's LT, and a body that hasn't touched the ground yet, which a chase catches in the air. A knock-back's skid is in, until `knockBacks` is false
##   - `whileLT` false: LT or not, nothing before the stop
##   godot --headless --path . --script res://sim/director/tools/hands_off_check.gd [-- --ci]
## --ci: fewer sends. Ends on the verdict line.

const BH: float = 75.0
const LONG: int = 9999
const RANGE: Array = [5, 9, 11, 8, 6, 10, 12]   # the practice thrower's planets (data/director/thrower.json): open ground beyond the first fight's start
const TB_END: int = DirHorde.T_HF   # the first of its slots
var fails: int = 0
var spots: Array = []   # [x, the way]
var none := SimIntent.new()
var range_: Dictionary = {}   # the range's set-ups by planet (_off)


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	var ci: bool = "--ci" in OS.get_cmdline_user_args()
	var each: int = 2 if ci else 6
	var wait: int = int(DirHands.cfg().fromControl)
	ok(wait == 12, "the data's wait is %d ticks" % wait)
	ok(_shared() == "", "its slots in the fighters' integers are its own (%s)" % (_shared() if _shared() != "" else "no other script of the director's has the same number"))
	DirStick.throwForce = 1
	DirBlast.skidForce = 0   # (its slot comes after these)
	var most: float = 0.0   # the rider's largest change of step
	for h in [1, 0]:
		DirHands.setForce(h)
		var n: int = 0
		var chased: int = 0
		var early: int = 0
		var soon: int = 0
		var beside: int = 0
		var first: Array = []
		var jump: float = 0.0
		var low: float = 0.0
		var far: float = 0.0
		var stood: int = 0
		for tier in range(1, 5):
			for k in range(each):
				var r: Dictionary = _send(k, tier, {"who": "chase", "lt": [-1, LONG]})
				if k == 0:
					print("      LT held, the switch %s, tier %d: touch %d, stop %d, control %d; hits %s; %.2f bh apart at the stop, %.2f as they come up, %.2f at most once there" % ["on" if h == 1 else "off", tier, r.touch, r.stop, r.ctrl, str(r.hits), r.gapStop, r.gapUp, r.far])
				n += 1 if r.touch >= 0 else 0
				chased += 1 if r.chased else 0
				early += r.early
				soon += 1 if r.early > 0 or (r.first > -1000 and r.first < wait) else 0
				beside += 1 if r.there else 0
				first.append(r.first)
				jump = maxf(jump, r.jump)
				low = maxf(low, r.low)
				far = maxf(far, r.far)
				stood += 1 if r.gapHit <= 1.6 else 0
		if h == 1:
			ok(n == 4 * each and chased == n and beside == n, "LT held, a chase after a body sent along the ground: %d sent, %d chased, %d with the chaser there before the stop" % [n, chased, beside])
			ok(early == 0, "... and from the first touch to the stop %d blows or catches land" % early)
			ok(first.min() >= wait and first.max() <= wait + 14, "... and the first blow lands %d to %d ticks after they have control (%d, and up to %d for a body that comes free in a hop, further off)" % [first.min(), first.max(), wait, wait + 14])
			ok(stood == n and far <= 5.0 and low <= 1.0, "... the chaser keeps within %.2f bh once there, %.1f units under the ground at most, and is within 1.6 bh of them when it may strike in %d of %d" % [far, low, stood, n])
			most = jump
		else:
			ok(n == 4 * each and chased == n and soon == n, "control, the switch off: caught before the stop, or hit before those ticks are up, in %d of %d (%d before the stop)" % [soon, n, early])
			ok(most <= jump, "... the rider's step changes by %.1f units at most from one tick to the next, and today's chase's by %.1f" % [most, jump])
	var same: int = 0
	var caught: int = 0
	var slots: int = 0
	for tier in range(1, 5):
		DirHands.setForce(1)
		var a: Dictionary = _send(tier % 2, tier, {"who": "chase"})
		DirHands.setForce(0)
		var b: Dictionary = _send(tier % 2, tier, {"who": "chase"})
		same += 1 if a.hash == b.hash and str(a.hits) == str(b.hits) else 0
		caught += 1 if a.early > 0 else 0
		slots += 1 if a.sized or b.sized else 0
	ok(same == 4 and caught == 4 and slots == 0, "LT never held, chased with X: caught before the stop in %d of 4, the whole state as with the switch off in %d, and no slot sized (%d)" % [caught, same, slots])
	DirHands.setForce(1)
	for tier in [1, 2, 3, 4]:
		var at: int = 0 if tier < 3 else 1   # (at the first place the harder two leave the ground, and are caught in the air)
		var w: Dictionary = _send(at, tier, {"who": "chase", "real": true, "lt": [-1, LONG]})
		var wn0: Dictionary = _send(at, tier, {"who": "chase", "real": true})
		ok(w.touch >= 0 and w.early == 0 and w.first >= wait, "the real throw at tier %d, X at once, LT held: touches %d, %d before the stop, first blow %d ticks after control" % [tier, w.touch, w.early, w.first])
		ok(wn0.early == 1 and wn0.earlyAt <= 16, "... LT never held: caught %d ticks after the send" % wn0.earlyAt)
	var dug: Array = [0, 0, 1000]      # with the skid's ways out on (Simulation's, skid.json): how many, caught before the stop, the first blow after control
	var stood2: Array = [0, 0, 1000]
	var fell: Array = [0, 1000, 0]     # let-gos that fall, the soonest catch after one and the latest
	for tier in [1, 2, 3, 4]:
		for let in ["", "up", "fall"]:
			var v: Dictionary = _send(1, tier, {"who": "chase", "real": true, "skid": true, "let": let})
			if let == "fall":
				if v.letAt >= 0 and v.hitAt >= 0:
					fell = [fell[0] + 1, mini(fell[1], v.hitAt - v.letAt - 1), maxi(fell[2], v.hitAt - v.letAt - 1)]
			elif v.touch >= 0 and (let == "" or v.letAt >= 0):
				var to: Array = dug if let == "" else stood2
				to[0] += 1
				to[1] += v.early
				to[2] = mini(to[2], v.first)
	var fg: int = int(DirHands.cfg().fallGap)
	ok(dug[0] == 4 and dug[1] == 0 and dug[2] >= wait, "the skid's ways out on, the real throws again: LT held to the stop, %d of %d caught, the first blow %d ticks after control at the soonest" % [dug[1], dug[0], dug[2]])
	ok(stood2[0] >= 1 and stood2[1] == 0 and stood2[2] >= wait, "... let go in time and up: %d of %d caught, the first blow %d ticks after control at the soonest" % [stood2[1], stood2[0], stood2[2]])
	ok(fell[0] >= 2 and fell[1] >= fg and fell[2] <= fg + 8, "... let go too soon: %d fall, and the first blow is %d to %d ticks after it (up to %d more if a wall has stopped them meanwhile)" % [fell[0], fell[1], fell[2], 8])
	var ld: Dictionary = _send(1, 4, {"who": "chase", "lt": [2, LONG]})
	ok(ld.touch >= 0 and ld.early == 0 and ld.first >= wait, "LT down 2 ticks into the skid: %d before the stop, first blow %d ticks after control" % [ld.early, ld.first])
	var lu: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, 8]})
	ok(lu.early == 1 and lu.earlyAt > lu.touch + 8 and lu.earlyAt <= lu.touch + 24, "LT let go 8 ticks into the skid: caught %d ticks after that" % (lu.earlyAt - lu.touch - 9))
	for who in ["mashx", "mashb", "grab", "zip", "stick"]:
		var got: Array = []
		for h in [1, 0]:
			DirHands.setForce(h)
			var early2: int = 0
			var least: int = 1000
			var landed: int = 0
			for k in range(2 if ci else 4):
				var r: Dictionary = _send(k, 2 + k % 3, {"who": who, "after": 100, "beside": who == "grab" or who == "stick", "lt": [-1, LONG]})
				early2 += r.early
				if r.first > -1000:
					landed += 1
					least = mini(least, r.first)
			got.append([early2, least, landed])
		ok(got[0][0] == 0 and got[0][1] >= wait and got[0][2] > 0, "%s from the send on, LT held: nothing before the stop, and the first lands %d ticks after they have control, %d of them landed (the switch off: %d before the stop, first %d)" % [who, got[0][1], got[0][2], got[1][0], got[1][1]])
	DirHands.setForce(1)
	var g: Dictionary = _send(0, 3, {"who": "chase", "body": "guard", "lt": [-1, LONG]})
	var o: Dictionary = _send(0, 3, {"who": "chase", "lt": [-1, LONG]})
	ok(g.first >= wait and g.dmgAfter < 0.6 * o.dmgAfter, "a guard held as they come up meets the blow that waited: %.1f through it, %.1f without" % [g.dmgAfter, o.dmgAfter])
	var dg: Dictionary = _send(0, 3, {"who": "chase", "body": "dodge", "lt": [-1, LONG]})
	ok(dg.dmgAfter == 0.0 and dg.missed == 1, "a dodge tapped on the tick after control: nothing lands (%.1f), and the blow is seen to miss (%d)" % [dg.dmgAfter, dg.missed])
	var bh: Dictionary = _send(0, 3, {"who": "none", "body": "hit", "after": 20, "lt": [-1, LONG]})
	ok(bh.upHeld >= 3 and bh.upHeld <= 5 and o.upHeld >= wait - 1, "they attack 4 ticks after control: hands are off them for %d ticks of control, and for %d when they don't" % [bh.upHeld, o.upHeld])
	var lf: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, 5], "leave": 5})
	ok(lf.leftAt >= 0 and lf.early == 0 and lf.first < -999 and lf.chaseLeft == 0 and lf.upHeld >= wait - 1, "leaving the ground %d ticks into the skid: the chase ends there (%d ticks more), no blow follows (%d), and hands stay off for %d ticks of control" % [lf.leftAt - lf.touch, lf.chaseLeft, lf.early, lf.upHeld])
	var k1: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, 5], "kept": 5, "leave": 5})
	var k0: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, LONG], "kept": 5})
	ok(k1.leftAt >= 0 and k1.early == 0 and k1.first < -999 and k0.early == 0 and k0.first >= wait, "... a blow already waiting at the landing goes with it (%d; left there, it lands %d ticks after control)" % [k1.first, k0.first])
	_takeOffs(wait, ci)
	var gap: int = int(DirHands.cfg().letGoGap)
	ok(gap == 6 and int(DirHands.cfg().fallGap) == 18, "the data's gaps after a let-go: %d ticks when nothing happens, %d for a fall" % [gap, int(DirHands.cfg().fallGap)])
	var seen: Array = []
	var held: int = 0
	for tier in range(1, 5):
		for at in [4, 12]:   # the let-go, ticks after the touch: the second with the chaser riding
			var g1: Dictionary = _send(1, tier, {"who": "chase", "lt": [-1, at]})
			if g1.early > 0:
				seen.append(g1.earlyAt - g1.touch - at - 1)
				held += 1 if g1.rideLt else 0
	ok(seen.size() >= 6 and seen.min() >= gap and seen.max() <= gap + 12, "a let-go that does nothing: caught %d times of 8, %d to %d ticks after it (never before %d); a chaser was riding in %d" % [seen.size(), seen.min(), seen.max(), gap, held])
	var g2: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, LONG], "blink": [8, 8 + gap]})
	var g5: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, LONG], "blink": [8, 8 + gap + 12]})
	var g3: Dictionary = _send(0, 3, {"who": "mashx", "lt": [-1, LONG], "upAtStop": 4})
	DirHands.cfg()["letGoGap"] = 0
	var g4: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, 8]})
	DirHands.cfg()["letGoGap"] = gap
	ok(g2.early == 0 and g2.first >= wait and g5.early == 1, "... LT up for those %d ticks and down again: %d caught before the stop, first blow %d ticks after control (up for %d: %d caught)" % [gap, g2.early, g2.first, gap + 12, g5.early])
	ok(g4.early == 1 and g4.earlyAt - g4.touch - 9 < gap, "... with the gap at 0 it's caught %d ticks after the let-go" % (g4.earlyAt - g4.touch - 9))
	ok(g3.early == 0 and g3.upAt >= 0 and g3.liedHeld > 0 and g3.liedHeld <= gap, "... LT let go as it stops: hands stay off for %d ticks of the %d, and no 12 after control (%d)" % [g3.liedHeld, gap, g3.upHeld])
	DirHands.cfg().ride["waitAtStop"] = true
	var wn: int = 0
	var wl: float = 0.0
	var wg: float = 0.0
	var wj: float = 0.0
	var wf: Array = []
	for tier in range(1, 5):
		var ws: Dictionary = _send(1, tier, {"who": "chase", "lt": [-1, LONG]})
		wn += 1 if ws.there and ws.early == 0 and ws.ahead > 0.5 else 0
		wl = maxf(wl, ws.ahead)
		wg = maxf(wg, ws.gapStop)
		wj = maxf(wj, ws.jump)
		wf.append(ws.first)
	var wu: Dictionary = _send(1, 4, {"who": "chase", "lt": [-1, 8]})
	DirHands.cfg().ride["waitAtStop"] = false
	ok(wn == 4 and wf.min() >= wait and wg <= 6.0, "`waitAtStop`: ahead of the body in %d of 4, by %.1f bh at most, and %.2f bh from it at most when it stops; first blow %d to %d ticks after control; its step changes by %.1f units at most" % [wn, wl, wg, wf.min(), wf.max(), wj])
	ok(wu.early == 1 and wu.earlyAt > wu.touch + 8, "... LT let go 8 ticks into the skid: caught %d ticks after that" % (wu.earlyAt - wu.touch - 9))
	for who in ["bolt", "blast"]:
		var e: Dictionary = _send(0, 3, {"who": who, "lt": [-1, LONG]})
		ok(e.shots > 0 and e.resent == 0, "%s in the skid, LT held: %d land, and %d send it again" % [who, e.shots, e.resent])
	var sp: Dictionary = _send(0, 3, {"who": "none", "special": true, "lt": [-1, LONG]})
	ok(sp.held == 0 and sp.touch >= 0, "a finisher's send, LT held: hands off on %d ticks" % sp.held)
	var ft: Dictionary = _send(0, 3, {"who": "none", "feet": true, "lt": [0, LONG]})
	DirHands.cfg()["knockBacks"] = false
	var f0: Dictionary = _send(0, 3, {"who": "none", "feet": true, "lt": [0, LONG]})
	DirHands.cfg()["knockBacks"] = true
	ok(ft.held > 0 and f0.held == 0, "a knock-back's skid on the feet, LT down from its touch (sooner is the air brake): hands off on %d ticks, and with `knockBacks` false on %d" % [ft.held, f0.held])
	var air: Dictionary = _send(0, 3, {"who": "chase", "up": true, "lt": [-1, LONG]})
	ok(air.touch < 0 and air.airHit > 0, "a body sent up is caught in the air, LT or not, before it has touched the ground (%d)" % air.airHit)
	DirHands.cfg()["whileLT"] = false
	var ev: Dictionary = _send(0, 3, {"who": "chase"})
	DirHands.cfg()["whileLT"] = true
	ok(ev.early == 0 and ev.first >= wait, "`whileLT` false, LT never held: %d before the stop, first blow %d ticks after control" % [ev.early, ev.first])
	ok(_computer(), "the computer's LT doesn't count, and a player's does")
	var pk: int = _pack()
	ok(pk == 0, "Pile-On: hands off on %d ticks, a fighter skidding there with LT held" % pk)
	DirHands.setForce(-1)
	DirStick.throwForce = -1
	print("HANDS OFF: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## The practice range's set-up on planet k, without its computer thrower; no "arena" in it: this build has none there.
func _range(k: int) -> Dictionary:
	if not range_.has(k):
		var stood: bool = bool(WorldStarts.data().get("enabled", false))
		WorldStarts.data()["enabled"] = true   # (what the range stands on, whatever the data says)
		range_[k] = DirThrower.setupFor(k)
		WorldStarts.data()["enabled"] = stood
		range_[k].erase("thrower")
		range_[k]["takeOff"] = true
	return range_[k]


## Real take-offs: the real throw on the practice range's ground, LT held until the skid says a take-off is open, and let go with the stick pushed up.
func _takeOffs(wait: int, ci: bool) -> void:
	var planets: Array = RANGE.slice(0, 3 if ci else 7)
	var none: Array = planets.filter(func(k): return not _range(k).has("arena"))
	if not none.is_empty():   # (its ground is World's prepared start: refused, there's no range, no skid's ways out and nothing to read)
		ok(false, "real take-offs: no practice ground on planets %s, so nothing here was read. Its prepared starts are missing or refused: data/biomes/starts-baked.json is older than the ground's data (World's), or the throw is off" % str(none))
		return
	for h in [0, 1]:
		DirHands.setForce(h)
		var on: int = 0     # a chase was on as they let go
		var ended: int = 0  # ... and was over on that tick
		var left: int = 0
		var blows: int = 0  # by a thrower who pressed nothing more
		var began: int = 0  # chases begun in the ticks before they leave
		var tried: int = 0
		var first: int = 1000
		var rode: int = 0
		for tier in ([3] if ci else [2, 3, 4]):
			for k in RANGE.slice(0, 3 if ci else 7):   # (where a rise takes the ground from under them first, nobody takes off: left out)
				var a: Dictionary = _off(k, tier, "early" if h == 1 else "before")
				if a.left:
					left += 1
					on += 1 if a.on else 0
					rode += 1 if a.rode else 0
					ended += 1 if a.on and a.ended else 0
					blows += a.blows
				var b: Dictionary = _off(k, tier, "during")
				tried += b.pressed
				began += b.began
				if h == 1 or not ci:
					var m: Dictionary = _off(k, tier, "mash")
					if m.left and m.first >= 0:
						first = mini(first, m.first)
		var n: int = 3 if ci else 6
		var sw: String = "on, the chaser riding with them in %d" % rode if h == 1 else "off"
		ok(left >= n and on == left and ended == left and blows == 0, "real take-offs, this switch %s: %d leave the ground, %d with a chase on them, it ends on the let-go in %d, and %d blows follow" % [sw, left, on, ended, blows])
		ok(tried >= n and began == 0, "... X in the ticks before they leave: %d presses, %d chases begun" % [tried, began])
		if h == 1:
			ok(first >= wait and first < 1000, "... X tapped all the while: the first blow lands %d ticks after they leave" % first)
		elif not ci:
			print("      (this switch off, X tapped all the while: the first blow lands %d ticks after they leave)" % first)
	DirHands.setForce(1)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "horde": false, "fights": 2, "slots": SimStage.slotsFor(), "v2": [true, true, true, true]})
	for i in range(2):
		SimStage.enter(S, i)
		DirLaunch.doLaunch(S, S.fighters[0], S.fighters[1], {"name": "SMASH ACROSS", "ux": 0.7, "uy": 0.7}, 2000.0)
		DirChase.startTap(S, S.fighters[0], S.fighters[1], 1, 0.0)
	SimStage.enter(S, 0)
	var was: bool = DirChase.chasing(S.fighters[0])
	DirHands.leaves(S, S.fighters[1])
	var mine: bool = DirChase.chasing(S.fighters[0])
	SimStage.enter(S, 1)
	var other: bool = DirChase.chasing(S.fighters[0])
	SimStage.enter(S, 0)
	SimCore.dispose(S)
	ok(was and not mine and other, "two against two: a take-off ends its own rival's chase (on before %s, after %s), and the other fight's goes on (%s)" % [str(was), str(mine), str(other)])


## One of them. who: "early" X at once after the throw, till it takes; "before" X once, as a take-off opens, 2 ticks before the let-go; "during" X on each tick from the let-go until they leave; "mash" X every 4 ticks from then on.
func _off(k: int, tier: int, who: String) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, _range(k).duplicate(true))
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	A.tier = float(tier)
	var way: float = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0   # (the open ground is beyond the second)
	D.y = WorldTerrain.groundY(S, D.x)
	A.x = SimWrap.wrap(D.x - way * 10.0 * BH)   # (from where the practice thrower throws: it comes in, and the body lands flat)
	A.y = WorldTerrain.groundY(S, A.x) + 2.0 * BH
	A.face = way
	for _t in range(3):
		SimCore.step(S, [none, none])
	_throw(S, A, D, way)
	var r: Dictionary = {"left": false, "on": false, "ended": false, "blows": 0, "began": 0, "pressed": 0, "first": -1, "rode": false}
	var openAt: int = -1
	var letAt: int = -1
	var upAt: int = -1
	var live: int = 0
	for _t in range(500):
		A.ki = 100.0
		var a := SimIntent.new()
		var d := SimIntent.new()
		if letAt < 0:
			openAt = -1 if not D.skd.openOff else (live if openAt < 0 else openAt)
		if letAt < 0:
			d.dodgeHeld = true
			d.brakeHeld = true
			d.stanceMask = DirZip.LT
		var lets: bool = letAt < 0 and openAt >= 0 and live - openAt >= 2
		if lets:   # the finger comes up, the stick already up
			d.dodgeHeld = false
			d.brakeHeld = false
			d.brakeLetGo = true
			d.stanceMask = 0
			d.my = 1.0
			letAt = live
			r.on = DirChase.chasing(A)
			r.rode = DirHands.riding(A)
		if who == "before":
			a.light = letAt < 0 and openAt >= 0 and live == openAt
		elif who == "early":
			a.light = letAt < 0 and not DirChase.chasing(A) and live % 6 == 0
		elif who == "during":
			a.light = D.skd != null and D.skd.offT > 0
			r.pressed += 1 if a.light else 0
		elif letAt >= 0 and not lets:
			a.light = live % 4 == 0
		var tt: float = S.T
		SimCore.step(S, [a, d])
		if S.T > tt:
			live += 1
		var bl: int = 0
		for e in S.out.fx:
			if String(e.type) == "damage" and int(e.victim) == 1 and int(e.attacker) == 0 and String(e.kind) != "impact":
				bl += 1
			elif String(e.type) == "cue" and int(e.actor) == 0 and String(e.kind) == "chase" and String(e.text) == "start" and D.skd.offT > 0 and letAt >= 0 and not lets:
				r.began += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if lets:
			r.ended = not DirChase.chasing(A) and DirChaseTap._g(A, DirChaseTap.T_RISE) == 0
		if upAt < 0 and letAt >= 0 and D.state == "free":
			upAt = live
			r.left = D.skd.flyT > 0
			if not r.left:
				break
		if bl > 0 and letAt >= 0:
			r.blows += bl
			if r.first < 0 and upAt >= 0:
				r.first = live - upAt
		if upAt >= 0 and live - upAt >= 60:
			break
	SimCore.dispose(S)
	return r


## Open ground: 45 bh ahead of there, no step over 16 degrees, no sea and no building.
func _find(S: SimState) -> void:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for i in range(int(SimConst.W / 80.0)):
		if spots.size() >= 6:
			break
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var d: float = 1.0 if spots.size() % 2 == 0 else -1.0
		if not spots.is_empty() and absf(SimWrap.sdx(float(spots[-1][0]), x)) <= 1500.0:
			continue
		var fine: bool = true
		for q in range(-2, 14):
			var a: float = SimWrap.wrap(x + d * float(q) * 256.0)
			if WorldTerrain.seaAt(S, a) or absf(WorldTerrain.groundY(S, SimWrap.wrap(a + d * 256.0)) - WorldTerrain.groundY(S, a)) > steep:
				fine = false
				break
		if fine and WorldStructures.near(S, SimWrap.wrap(x + d * 1700.0), 2200.0).is_empty():
			spots.append([x, d])
	if spots.is_empty():
		print("FAIL  no open place on this planet: nothing can be sent")
		print("HANDS OFF: 1 check(s) failed")
		OS.kill(OS.get_process_id())   # (quit() waits for a frame, and this is still the first)


## One body thrown along the ground (`up`, `special`, `feet`: sent by hand, up, as a finisher's, or as a knock-back's skid), and read for `after` ticks from the tick it has control. first: the first blow of the other's to land, in ticks from control (-1000: none); early: how
## many landed from the first touch to the stop. Ticks are live ones.
func _send(k: int, tier: int, o: Dictionary) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11 + k, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "skid": bool(o.get("skid", false))})
	if spots.is_empty():
		_find(S)
	var sp: Array = spots[k % spots.size()]
	var way: float = sp[1]
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	A.tier = float(tier)
	D.x = sp[0]
	D.y = WorldTerrain.groundY(S, D.x)
	A.x = SimWrap.wrap(D.x - way * 95.0)
	A.y = WorldTerrain.groundY(S, A.x)
	A.face = way
	for _t in range(3):
		SimCore.step(S, [none, none])
	if o.has("feet"):
		DirLaunch.doLaunch(S, A, D, {"name": "KNOCK BACK", "ux": way, "uy": 0.05, "slide": "feet", "dist": 600.0}, 900.0)
	elif o.has("special") or o.has("up"):
		DirLaunch.doLaunch(S, A, D, {"name": "SMASH ACROSS", "ux": way * 0.94, "uy": 0.9 if o.has("up") else -0.1}, 2600.0, o.has("special"))
	elif o.has("real"):
		_throw(S, A, D, way)
	else:   # (low enough to skid from its first touch at every tier: a steeper one bounces first, and isn't a skid until it has come down again)
		DirLaunch.doLaunch(S, A, D, {"name": "SMASH ACROSS", "ux": way * 0.995, "uy": -0.1}, 2000.0 + 400.0 * float(tier))
	var r: Dictionary = {"touch": -1, "stop": -1, "ctrl": -1, "hits": [], "first": -1000, "early": 0, "earlyAt": -1, "chased": false, "there": false, "gapStop": 99.0, "gapUp": 99.0, "far": 0.0, "low": 0.0, "jump": 0.0, "sized": false,
		"dmgAfter": 0.0, "missed": 0, "upHeld": 0, "leftAt": -1, "letAt": -1, "hitAt": -1, "keptAt": -1, "chaseLeft": 0, "ahead": -99.0, "upAt": -1, "liedHeld": 0, "rideLt": false, "gapHit": 99.0, "hash": "", "shots": 0, "resent": 0, "held": 0, "airHit": 0}
	var ln: int = D.launchN
	var live: int = 0
	var after: int = int(o.get("after", 40))
	var ax: float = A.x
	var ay: float = A.y
	var last: float = 0.0   # the chaser's last step
	var near: float = 99.0   # how far apart they were a tick ago
	for t in range(900):
		A.ki = 100.0
		if bool(o.get("beside", false)) and A.state == "free" and S.dirS.ex == null and r.first < -999 and r.early == 0:   # kept beside the body, on its ground, so that only the rule can stop the press
			A.x = SimWrap.wrap(D.x - way * 68.0)
			A.y = maxf(D.y, WorldTerrain.groundY(S, A.x))
			A.vx = 0.0
			A.vy = 0.0
		var hp: float = D.hp
		var was: String = "air" if D.state == "launched" and r.touch < 0 else ("skid" if D.state == "launched" else ("down" if r.ctrl < 0 else "up"))
		var tt: float = S.T
		SimCore.step(S, [_who(S, A, D, String(o.who), live, way, r), _body(String(o.get("body", "")), o, r, live, D)])
		live += 1 if S.T > tt else 0
		var hit := ""
		for e in S.out.fx:
			var ty: String = String(e.type)
			if ty == "damage" and int(e.victim) == 1 and int(e.attacker) == 0 and String(e.kind) != "impact":
				hit = String(e.kind)
			elif ty == "cue" and int(e.actor) == 0 and String(e.kind) == "chase" and String(e.text) == "start":
				r.chased = true
			elif ty == "cue" and int(e.actor) == 0 and String(e.kind) == "miss" and r.ctrl >= 0:
				r.missed += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if String(DirGrapple.now(S, D).get("mode", "")) == "clinch" and o.who == "grab" and r.first < -999:
			hit = "grab"
			hp = D.hp + 1.0
		if hit != "" and hp > D.hp:
			if r.hitAt < 0 and not hit in ["blast", "beam"]:
				r.hitAt = live
			r.hits.append("%s, %s" % [hit, was if r.ctrl < 0 else "%d after control" % (live - r.ctrl)])
			if hit in ["blast", "beam"]:
				r.shots += 1 if was == "skid" else 0
			elif was == "air":
				r.airHit += 1
				if o.has("up"):
					break
			elif was == "skid":
				r.early += 1
				if r.earlyAt < 0:
					r.earlyAt = live
			elif r.first < -999:
				r.first = (live - r.ctrl) if r.ctrl >= 0 else -1   # (-1: before they had it)
				r.gapHit = near
			if r.ctrl >= 0:
				r.dmgAfter += hp - D.hp
		var offs: bool = DirHands.off(S, D)
		r.held += 1 if offs else 0
		r.sized = r.sized or D.act.dirI.size() > DirHorde._tb() + TB_END or A.act.dirI.size() > DirHorde._tb() + TB_END
		if D.launchN != ln:
			if was == "skid" and hit in ["blast", "beam"]:
				r.resent += 1
			if o.who == "chase":
				break   # (caught, and sent on)
			ln = D.launchN
			r.touch = -1
			r.stop = -1
			r.ctrl = -1
			continue
		if D.state == "launched" and D.slideEvt != 0.0 and r.touch < 0:
			r.touch = live
		if o.has("kept") and r.touch >= 0 and r.keptAt < 0 and live - r.touch >= int(o.kept):
			DirChaseTap.landed(S, A, D, false)   # (as a chaser that reached the landing before the body did)
			DirChase._end(S, A, D, "landing")
			r.keptAt = live
		if o.has("leave") and r.touch >= 0 and r.leftAt < 0 and live - r.touch >= int(o.leave):
			DirHands.leaves(S, D)   # (as the take-off will call it; the flight itself is step 2's, so this body skids on)
			r.leftAt = live
		elif r.leftAt >= 0:
			r.chaseLeft += 1 if DirChase.chasing(A) else 0
		r.upHeld += 1 if offs and r.ctrl >= 0 and S.T > tt else 0
		r.liedHeld += 1 if offs and r.upAt >= 0 and S.T > tt else 0
		var gap: float = DirBands.dist(A, D) / BH
		var step: float = SimDetMath.hypot(SimWrap.sdx(ax, A.x), A.y - ay)
		ax = A.x
		ay = A.y
		if r.chased and r.stop < 0 and S.T > tt:
			r.jump = maxf(r.jump, absf(step - last))
		if r.chased and r.touch >= 0 and r.stop < 0:
			if DirHands.riding(A):
				r.there = true
				r.rideLt = r.rideLt or (o.has("lt") and live - r.touch < int(o.lt[1]))
				r.ahead = maxf(r.ahead, SimWrap.sdx(D.x, A.x) * way / BH)
				r.far = maxf(r.far, gap)
				r.low = maxf(r.low, WorldTerrain.groundY(S, A.x, A.z) - A.y)
		last = step if S.T > tt else last
		near = gap
		if D.state != "launched" and r.stop < 0:
			r.stop = live
			r.gapStop = gap
		if r.ctrl < 0 and (D.state == "free" or D.state == "charging") and D.stunTicks <= 0:
			r.ctrl = live
			r.gapUp = gap
		if r.ctrl >= 0 and live - r.ctrl >= after:
			break
	r.hash = str(SimHash.stateHash(S)).sha256_text()
	SimCore.dispose(S)
	return r


## The real press: the right stick toward, held to its top stage and let go, until it has sent the body.
func _throw(S: SimState, A, D, way: float) -> void:
	var letGo: int = -1
	for t in range(400):
		if letGo < 0 and t > 2 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= 60):
			letGo = t
		var i := SimIntent.new()
		if letGo < 0 or t == letGo:
			i.rsDir = SimStrikeRead.RIGHT if way > 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if t >= 60 or letGo >= 0 else 0
			i.rsStart = t == 0
			i.rsHeld = letGo < 0
			i.rsRelease = t == letGo
		A.ki = 100.0
		SimCore.step(S, [i, none])
		S.out.fx.clear()
		S.out.feed.clear()
		if D.state == "launched":
			return


## What the sender does on live tick t. (A press in a freeze is lost here, and a real match keeps it: by live ticks it's still down on the first one after the throw's.)
func _who(S: SimState, A, D, who: String, t: int, way: float, r: Dictionary) -> SimIntent:
	var i := SimIntent.new()
	var toward: float = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0
	match who:
		"chase":
			i.light = not r.chased and t % 12 == 0
		"mashx":
			i.light = t % 8 == 0
		"mashb":
			i.sig = t % 10 == 0
		"grab", "zip", "stick":
			i.mx = toward if DirBands.dist(A, D) > 1.2 * BH else 0.0
			i.sprint = r.stop < 0
			if who == "grab":
				i.context = t % 8 == 0
			elif who == "zip":
				i.stanceMask = DirZip.LT
				i.light = t % 8 == 0
			else:
				i.rsDir = SimStrikeRead.RIGHT if toward > 0.0 else SimStrikeRead.LEFT
				i.rsStart = t % 12 == 0
				i.rsHeld = t % 12 < 3
				i.rsRelease = t % 12 == 3
		"bolt", "blast":
			i.mode = 1
			i.stanceMask = 2
			i.light = who == "bolt" and t % 6 == 0
			i.heavy = who == "blast" and t % 14 == 0
	return i


## The body sent: LT held from `lt`[0] ticks after its first touch (-1: from the send) to `lt`[1], or until it has control; and what it does then.
## `blink`: LT up between those two ticks after the touch. `upAtStop`: LT up once the slide is under that many units a tick.
func _body(how: String, o: Dictionary, r: Dictionary, live: int, D) -> SimIntent:
	var i := SimIntent.new()
	var lt: Array = o.get("lt", [])
	if r.ctrl < 0:
		var on: int = live - r.touch if r.touch >= 0 else -1
		if o.has("blink") and on >= int(o.blink[0]) and on < int(o.blink[1]):
			return i
		if o.has("upAtStop") and r.upAt < 0 and r.touch >= 0 and D.slide > 0.0 and absf(D.vx) * SimConst.DT < float(o.upAtStop):
			r.upAt = live
		if o.has("skid"):   # (LT from the send, as the layout sends it, and let go by the plan: "fall" as soon as the hands are in, "up" as soon as it gets them up)
			var kk = D.skd
			if kk != null and kk.dig and r.letAt < 0 and D.state == "launched" and ((o.get("let", "") == "fall" and D.slide > SimSkid.upSpeed(D)) or (o.get("let", "") == "up" and kk.open)):
				i.brakeLetGo = true
				r.letAt = live
			if r.letAt < 0:
				i.dodgeHeld = true
				i.brakeHeld = true
				i.stanceMask = DirZip.LT
			return i
		if not lt.is_empty() and on >= int(lt[0]) and on < int(lt[1]) and r.leftAt < 0 and r.upAt < 0:
			i.dodgeHeld = true
			i.stanceMask = DirZip.LT
		return i
	match how:
		"guard":
			i.guard = true
			i.stanceMask = 1
		"dodge":
			i.dodge = live == r.ctrl
		"hit":
			i.light = live - r.ctrl >= 3
	return i


## Another script of the director's with a slot of this one's number: DirHorde._tg and _ts take any (DirThrower's were the same once, and read the rule's as its own). "" when there is none.
func _shared() -> String:
	var mine: Array = [DirHorde.T_HF, DirHorde.T_HC, DirHorde.T_HD, DirHorde.T_HR, DirHorde.T_HX, DirHorde.T_BS]
	for file in DirAccess.get_files_at("res://sim/director"):
		if not file.ends_with(".gd"):
			continue
		var c: Dictionary = load("res://sim/director/" + file).get_script_constant_map()
		for k in c:
			if (String(k).begins_with("T_") or String(k).begins_with("P_")) and c[k] is int and c[k] in mine and not (file == "horde.gd" and String(k) in ["T_HF", "T_HC", "T_HD", "T_HR", "T_HX", "T_BS"]):
				return file + " " + String(k)
	return ""


## The computer's LT, and a player's, on the same skidding body.
func _computer() -> bool:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "skid": false})
	var D = S.fighters[1]
	D.state = "launched"
	D.slideEvt = 1.0
	D.input = SimIntent.new()
	D.input.dodgeHeld = true
	D.input.stanceMask = DirZip.LT
	D.ai = null
	var player: bool = DirHands.off(S, D)
	D.ai = S.fighters[0].ai if S.fighters[0].ai != null else {}
	var computer: bool = DirHands.off(S, D)
	SimCore.dispose(S)
	return player and not computer


## Pile-On, a seat's own fighter skidding with the pack about: how many ticks hands are off it.
func _pack() -> int:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": false}, {"intro": false, "horde": true, "planet": 7, "touch": 3, "planetGen": 3})
	for _t in range(5):
		SimCore.step(S, [null, null, null, null, null])
	var P = S.fighters[0]
	DirLaunch.doLaunch(S, DirBrawl.rivalOf(S, P), P, {"name": "SMASH ACROSS", "ux": 0.94, "uy": -0.342}, 2600.0)
	var n: int = 0
	var skid: int = 0
	P.ai = null
	var held := SimIntent.new()
	held.dodgeHeld = true
	held.stanceMask = DirZip.LT
	for _t in range(150):
		SimCore.step(S, [held, null, null, null, null])
		skid += 1 if P.state == "launched" and P.slideEvt != 0.0 else 0
		n += 1 if DirHands.off(S, P) else 0
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	return n if skid > 0 else -1
