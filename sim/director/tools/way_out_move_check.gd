extends SceneTree
## SK-20 (docs/design/the-skid.md section 2, "An attack from out of reach"): with the take-off on, a get-up or a take-off lifts the wait of data/director/interrupts.json brawl.firstMove. A press kept from
## the dig or the get-up flies in as they stand, from 20 body heights away; after a dig to the stop, or nothing pressed, it's refused, and says so. An energy press is kept too, and leaves whichever way they came up. Real throws on the practice range's ground, tiers 1 to 3.
## Ends on the verdict line.
##   godot --headless --path . --script res://sim/director/tools/way_out_move_check.gd [-- --long]
## --long: every tier, planet, way and press, printed.

const BH: float = 75.0
const LOCK: int = 45
const PRESS: Array = ["X", "Y", "B", "stick"]
var none := SimIntent.new()
var failed: int = 0
var long: bool = false


func _init() -> void:
	DirStick.throwForce = 1
	DirSwing.holdForce = 1
	DirHands.setForce(1)
	WorldStarts.data()["enabled"] = true
	long = "--long" in OS.get_cmdline_user_args()
	var spots: Array = []
	# The throws these rows were written on: made with grabCharge off, which changes the held stick's blow and so the skids (batch 2, January 2027: one get-up of six left). Played with the tree's own switch.
	DirInterrupt.setGrabChargeForce(0)
	for k in [9, 5, 11]:
		for tier in ([1, 2, 3, 4] if long else [1, 3]):
			spots.append([k, tier, _make(k, tier, 1), _make(k, tier, 0)])
	DirInterrupt.setGrabChargeForce(-1)
	_ownThrows(spots)
	for way in ["up", "takeoff"]:
		for press in PRESS:
			var r: Dictionary = _count(spots, way, press, 1, true)
			_expect(r.n >= 2 and r.flew == r.n and r.late <= 2, "%s, a %s kept from the skid: %d of %d fly in, at most %d ticks after control; %d refused" % [_says(way), press, r.flew, r.n, r.late, r.told])
	for way in ["dug", "none"]:
		for press in PRESS:
			var r: Dictionary = _count(spots, way, press, 1, true)
			_expect(r.n >= 2 and r.flew == 0 and r.told == r.n, "%s, a %s: %d of %d fly in, %d refused and told" % [_says(way), press, r.flew, r.n, r.told])
	for way in ["up", "takeoff"]:
		var r: Dictionary = _count(spots, way, "X", 1, false)
		_expect(r.n >= 2 and r.told == 0, "%s, an X 5 ticks after control: %d of %d refused" % [_says(way), r.told, r.n])
	var s: Dictionary = _count(spots, "dug", "X", 1, false)
	_expect(s.n >= 2 and s.told == s.n, "the stop, an X 5 ticks after control: %d of %d refused, as today" % [s.told, s.n])
	for way in ["up", "takeoff", "dug"]:
		for press in ["bolt", "shot"]:
			var e: Dictionary = _count(spots, way, press, 1, true)
			_expect(e.n >= 2 and e.fired == e.n and e.late <= 14, "%s, a %s kept from the skid: %d of %d leave, at most %d ticks after control" % [_says(way), "bolt" if press == "bolt" else "charged shot, let go early", e.fired, e.n, e.late])
	var g: Dictionary = _count(spots, "dug", "X", 1, true)
	_expect(g.n >= 2 and g.hands == g.n, "the stop, a kept X that's refused doesn't cost them the 12 ticks: %d of %d" % [g.hands, g.n])
	var b: Dictionary = _count(spots, "up", "bolt", 0, true)
	_expect(b.n >= 2 and b.fired == 0, "the control, the switch off: a get-up's kept bolt leaves in %d of %d" % [b.fired, b.n])
	var c: Dictionary = _count(spots, "up", "X", 0, true)
	_expect(c.n >= 2 and c.flew == 0 and c.told == c.n, "the control, the take-off's switch off: a get-up's kept X flies in %d of %d, refused %d" % [c.flew, c.n, c.told])
	for way in ["up", "takeoff"]:   # shots in a skid don't count toward a barrage (interrupts.json blast.barrage.notInSkid): with a way out too, the count starts at nothing as they have control
		var q: Array = [0, 0, 0, 0, 0]   # throws, bolts that landed in the skid, throws with one counted by control, barrages, the clean shots of the soonest
		q[4] = 99
		for sp in spots:
			var r: Dictionary = _shots(sp[2], way)
			if r.way != way:
				continue
			q[0] += 1
			q[1] += r.inSkid
			q[2] += 1 if r.counted else 0
			if r.closed >= 0:
				q[3] += 1
				q[4] = mini(q[4], r.closed)
		_expect(q[0] >= 2 and q[1] > 0 and q[2] == 0 and q[3] > 0 and q[4] >= int(DirBlast.data().barrage.enderAfter), "%s under fire: %d bolts land in the skid in %d throws, none is counted (%d throws with one), and the soonest of %d barrages closes on clean shot %d after control" % [_says(way), q[1], q[0], q[2], q[3], q[4]])
	print("WAY OUT MOVE: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _says(way: String) -> String:
	return {"up": "a get-up", "takeoff": "a take-off", "dug": "a dig to the stop", "none": "no LT"}[way]


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


## The same six throws made under the tree's own grabCharge, as it's played: however the skid ends, a button pressed in it comes out as they have control, or is refused and says so. Each one lost is named.
func _ownThrows(staged: Array) -> void:
	var on: bool = DirInterrupt.grabChargeOn()
	var n: int = 0
	var out: int = 0
	var told: int = 0
	var ways: Dictionary = {}
	var lost: Array = []
	var thrown: int = 0
	for sp in staged:
		var m: Dictionary = _make(sp[0], sp[1], 1)
		thrown += 1 if m.thrown != "" else 0
		print("  planet %d, tier %d: with grabCharge %s thrown %s; staged (off) %s" % [sp[0], sp[1], "on" if on else "off", m.thrown if m.thrown != "" else "NOT AT ALL", sp[2].thrown if sp[2].thrown != "" else "NOT AT ALL"])
		if m.thrown == "":
			continue
		for way in ["up", "takeoff", "dug"]:
			for press in (PRESS + ["bolt", "shot"]) if way != "dug" else ["X", "bolt", "shot"]:
				var r: Dictionary = _play(m, way, press, true)
				if r.ctrl < 0 or r.pressed < 0 or r.pressed > r.ctrl:
					continue   # (no press in the skid: it ended before the moment for one)
				n += 1
				ways[r.way] = int(ways.get(r.way, 0)) + 1
				var came: bool = (r.fired if press in ["bolt", "shot"] else r.flew) >= 0
				if came:
					out += 1
				elif r.told != "":
					told += 1
				if not came and (r.told == "" or r.way in ["up", "takeoff"]):
					lost.append("planet %d tier %d, asked %s, ended %s, %s: pressed %d ticks before control, %s" % [sp[0], sp[1], way, r.way, press, r.ctrl - r.pressed, "refused (%s)" % r.told if r.told != "" else "NOTHING came of it"])
	for l in lost:
		print("    LOST: " + l)
	_expect(thrown == staged.size(), "with grabCharge %s the held stick throws them in %d of %d" % ["on" if on else "off", thrown, staged.size()])
	_expect(n >= 20 and lost.is_empty(), "... and of %d buttons pressed in those skids (they end %s) %d come out and %d are refused and told; lost, or refused after a get-up or a take-off: %d (0)" % [n, str(ways), out, told, lost.size()])


func _count(spots: Array, way: String, press: String, on: int, kept: bool) -> Dictionary:
	var out: Dictionary = {"n": 0, "flew": 0, "late": 0, "told": 0, "fired": 0, "hands": 0}
	for sp in spots:
		var r: Dictionary = _play(sp[3 - on], way, press, kept)
		if long:
			print("LONG planet %d tier %d %-7s %-5s %s: %s" % [sp[0], sp[1], way, press, "kept" if kept else "after", str(r)])
		if r.ctrl < 0 or r.pressed < 0 or r.way != way:   # (some digs end before the let-go: another way out)
			continue
		out.n += 1
		out.told += 1 if r.told != "" else 0
		out.hands += 1 if r.hands else 0
		if r.fired >= 0:
			out.fired += 1
			out.late = maxi(out.late, r.fired - r.ctrl)
		if r.flew >= 0:
			out.flew += 1
			out.late = maxi(out.late, r.flew - r.ctrl)
	return out


## One throw at that tier, the take-off's switch on or off, saved as the body leaves.
func _make(k: int, tier: int, on: int) -> Dictionary:
	var S := SimCore.createSim()
	var su: Dictionary = DirThrower.setupFor(k, true, true)
	su.erase("thrower")
	su["horde"] = false
	su["startTier"] = tier
	su["takeOff"] = on == 1
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, su)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.maxhp = 100000.0
		f.power = [24.0, 60.0, 90.0, 100.0][tier - 1]
		f.tier = float(tier)
	var w: float = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0   # (the open ground is beyond the second)
	D.y = WorldTerrain.groundY(S, D.x)
	A.x = SimWrap.wrap(D.x - w * 10.0 * BH)
	A.y = WorldTerrain.groundY(S, A.x) + 2.0 * BH
	A.face = w
	for _t in range(3):
		SimCore.step(S, [none, none])
	var held: int = 0
	for _t in range(300):
		var a := SimIntent.new()
		a.rsLevel = int(DirStick._reader().level_at(held))
		a.rsDir = SimStrikeRead.RIGHT if w > 0.0 else SimStrikeRead.LEFT
		var top: int = DirBeamMove._g(A, DirBeamMove.M_COUNT)
		a.rsRelease = held > 8 and top > 0 and DirBeamMove.stage(A) >= top
		a.rsStart = held == 0
		a.rsHeld = not a.rsRelease
		held += 1
		SimCore.step(S, [a, none])
		S.out.fx.clear()
		S.out.feed.clear()
		if D.state == "launched":
			break
	var how: String = ""
	if D.state == "launched":
		how = "at %.1f bh a second, %.0f degrees up" % [SimDetMath.hypot(D.vx, D.vy) / BH, rad_to_deg(atan2(D.vy, absf(D.vx)))]
	return {"S": S, "snap": NetSnapshot.take(S), "w": w, "thrown": how}


## The way out with the thrower over them, firing a bolt every 10 ticks, until a barrage closes or 100 ticks after control.
func _shots(m: Dictionary, way: String) -> Dictionary:
	var S: SimState = m.S
	NetSnapshot.restore(S, m.snap)
	DirBlast.skidForce = 1
	var A = S.fighters[0]
	var D = S.fighters[1]
	var r: Dictionary = {"way": "", "inSkid": 0, "counted": false, "closed": -1}
	var letGo: bool = false
	var touched: bool = false
	var ctrl: int = -1
	var clean: int = 0
	for t in range(700):
		var a := SimIntent.new()
		a.mode = 1
		a.stanceMask = 2
		a.light = t % 10 == 0
		var d := SimIntent.new()
		if D.state == "launched":
			if not letGo and ((way == "takeoff" and D.skd.openOff) or (way == "up" and D.skd.open)):
				letGo = true
				d.brakeLetGo = true
			elif not letGo:
				d.dodgeHeld = true
				d.brakeHeld = true
				d.stanceMask = DirZip.LT
			d.my = 1.0 if way == "takeoff" and (D.skd.dig or letGo) else 0.0
		A.ki = 100.0
		if t > 20 and A.state == "free":   # (out of the throw)
			A.x = SimWrap.wrap(D.x - m.w * 60.0)
			A.y = maxf(D.y, WorldTerrain.groundY(S, A.x, A.z)) + 225.0
			A.vy = 0.0
		SimCore.step(S, [a, d])
		touched = touched or (D.state == "launched" and D.slideEvt != 0.0)
		var hits: int = 0
		var ended: bool = false
		for e in S.out.fx:
			if String(e.type) == "damage" and int(e.victim) == 1 and int(e.attacker) == 0 and String(e.kind) == "blast":
				hits += 1
			ended = ended or (String(e.type) == "cue" and String(e.kind) == "barrage_ender")
		S.out.fx.clear()
		S.out.feed.clear()
		if ctrl < 0 and D.state == "free":
			ctrl = t
			r.way = "takeoff" if D.skd.flyT > 0 else ("up" if D.skd.keep > SimSkid.keepDigTicks else "dug")
		if ctrl < 0 and touched:
			r.inSkid += hits
			r.counted = r.counted or DirInterrupt.gi(A, DirInterrupt.BAR_1) != 0
		elif ctrl >= 0:
			clean += hits
		if ended:
			r.closed = clean
			break
		if ctrl >= 0 and t - ctrl > 100:
			break
	DirBlast.skidForce = -1
	return r


## The way out, and the press: from the skid (kept), or 5 ticks after control. The thrower stands 20 body heights off.
func _play(m: Dictionary, way: String, press: String, kept: bool) -> Dictionary:
	var S: SimState = m.S
	NetSnapshot.restore(S, m.snap)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var w: float = m.w
	var r: Dictionary = {"way": "", "ctrl": -1, "pressed": -1, "flew": -1, "told": "", "bh": 0.0, "fired": -1, "hands": false}
	var letGo: bool = false
	var up: float = 1.0 if way == "takeoff" else 0.0
	var stick: int = -1   # ticks since the flick began
	var tick: int = 0
	while tick < 900 and (r.ctrl < 0 or tick - r.ctrl < 60):
		A.ki = 100.0
		D.ki = 100.0
		var d := SimIntent.new()
		var go: bool = false
		if D.state == "launched":
			if way != "none" and not letGo:
				if (way == "takeoff" and D.skd.openOff) or (way == "up" and D.skd.open):
					letGo = true
					d.brakeLetGo = true
				else:
					d.dodgeHeld = true
					d.brakeHeld = true
					d.stanceMask = DirZip.LT
			d.my = up if D.skd.dig or letGo else 0.0
			if kept and r.pressed < 0:
				go = D.skd.stopT > 0 or D.skd.offT > 0 if way == "up" or way == "takeoff" else (D.skd.dig and D.slide < 260.0 if way == "dug" else D.slide > 0.0 and D.slide < 200.0)
		elif not kept and r.ctrl >= 0 and tick - r.ctrl == 5:
			go = true
		if go:
			r.pressed = tick
			if press == "X":
				d.light = true
			elif press == "Y":
				d.heavy = true
			elif press == "B":
				d.sig = true
			elif press == "bolt":
				d.light = true
			elif press == "shot":
				d.heavy = true
			else:
				stick = 0
		if press in ["bolt", "shot"]:
			d.mode = 1
			d.stanceMask |= 2
		if stick >= 0 and stick < 5:
			d.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(D.x, A.x) > 0.0 else SimStrikeRead.LEFT
			d.rsLevel = int(DirStick._reader().level_at(stick))
			d.rsStart = stick == 0
			d.rsRelease = stick == 4
			d.rsHeld = stick < 4
			stick += 1
		if r.ctrl < 0 and D.slide > 0.0:   # the thrower has stayed 20 body heights behind
			A.x = SimWrap.wrap(D.x - w * 20.0 * BH)
			A.y = maxf(D.y, WorldTerrain.groundY(S, A.x)) + 0.5 * BH
			A.vx = 0.0
			A.vy = 0.0
		var t0: float = S.T
		SimCore.step(S, [none, d])
		if S.T > t0:
			tick += 1
		if r.ctrl < 0 and D.state != "launched" and D.state != "down":
			r.ctrl = tick
			r.way = "none" if D.skd.upTick < 0 else ("takeoff" if D.skd.flyT > 0 else ("up" if D.skd.keep > SimSkid.keepDigTicks else "dug"))
			r.bh = snappedf(DirBands.dist(D, A) / BH, 0.1)
		if r.ctrl >= 0 and tick - r.ctrl == 6:
			r.hands = DirHands.off(S, D)
		if r.pressed >= 0 and r.fired < 0:
			for sh in S.shots:
				if sh.owner == 1:
					r.fired = tick
		if r.pressed >= 0 and r.flew < 0 and DirBands.who(S) == 1:
			r.flew = tick
		for e in S.out.fx:
			if r.pressed >= 0 and r.told == "" and String(e.type) == "cue" and int(e.actor) == 1 and (String(e.kind) in ["stick_refused", "press_refused"] or (String(e.kind) == "press_ack" and String(e.text) == "refused")):
				r.told = "%s/%s at %d" % [e.kind, e.source if String(e.kind) != "press_ack" else e.text, tick - r.ctrl if r.ctrl >= 0 else -1]
		S.out.fx.clear()
		S.out.feed.clear()
	return r
