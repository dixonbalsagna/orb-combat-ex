extends SceneTree
## Scratch probe (Simulation, never shipped): the well's latch (SimWell._latch, f.wel.own) through a snap that caps or commits, on the
## stacked tree (main + the well's three patches + Encounter's snap). Logs, a tick at a time: the approach, the rush and its target, the
## state, the exchange, both latches and the attacker's silence count; then 30 ticks with nobody touching a control.

const BH: float = 75.0
var cues: Array = []
var feed: Array = []


func _init() -> void:
	_case("tap: capped, missed (drift 2.5 bh)", 2.5, "", true)
	_case("tap: capped, caught (drift 1.9 bh)", 1.9, "", true)
	_case("tap: committed by a dodge, still rival", 0.0, "dodge", true)
	_case("tap: committed by a dodge, rival moves 1.0 bh", 1.0, "dodge", true)
	_case("tap: plain snap, still rival (no cap)", 0.0, "", true)
	_case("held: capped, missed (drift 2.5 bh)", 2.5, "", false)
	quit(0)


func _pair(dBh: float) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "well": true, "wellDraw": "off"})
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
	_step(S, null, null)
	return S


func _step(S: SimState, a, b) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), b if b != null else SimIntent.new()])
	for l in S.out.feed:
		feed.append("%d %s: %s" % [S.tick, str(l.tag), str(l.sub)])
	S.out.fx.clear()
	S.out.feed.clear()


func _in(light: bool = false, held: bool = false, dodge: bool = false) -> SimIntent:
	var i := SimIntent.new()
	i.light = light
	i.lightHeld = held or light
	i.dodge = dodge
	return i


func _line(S: SimState, tag: String) -> String:
	var A = S.fighters[0]
	var D = S.fighters[1]
	var r: String = "none" if A.rush == null else ("tgt" if A.rush.tgt != null else "POINT")
	return "  %-6s t%-5d pend %-5s left %-3d rush %-5s A %-8s D %-8s ex %-5s | own A %d D %d | quiet A %2d | req %d | d %.2f bh" % [tag, S.tick,
		str(DirBands.pending(A)), DirInterrupt.gi(A, DirInterrupt.APPR_LEFT), r, A.state, D.state, str(DirBrawl.exOf(S) != null), A.wel.own, D.wel.own,
		A.wel.quiet, DirInterrupt.gi(A, DirInterrupt.APPR_REQ), DirBands.dist(A, D) / BH]


func _case(name: String, drift: float, slip: String, tap: bool) -> void:
	feed.clear()
	var S := _pair(15.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	print("CASE %s" % name)
	_step(S, _in(true), null)
	print(_line(S, "press"))
	var flew: int = -1
	for t in range(40):
		if A.rush != null and DirBands.pending(A):
			flew = t
			break
		_step(S, _in(false, not tap), null)
	print(_line(S, "flies"))
	var n: int = maxi(1, DirInterrupt.gi(A, DirInterrupt.APPR_LEFT))
	var dx: float = drift * BH / float(n)
	var dropped: int = -1
	var slipped: bool = false
	for t in range(200):
		var pend: bool = DirBands.pending(A)
		var ex: bool = DirBrawl.exOf(S) != null
		if not pend and not ex and A.state == "free" and A.rush == null:
			break
		var b = null
		if slip == "dodge" and pend and A.rush != null and not slipped and t >= 1:
			b = _in(false, false, true)
			slipped = true
		_step(S, _in(false, pend and not tap), b)
		if DirBands.pending(A) and A.rush != null:
			D.x = SimWrap.wrap(D.x + dx)
		if A.wel.own == 0 and dropped < 0:
			dropped = S.tick
		print(_line(S, "fly" if DirBands.pending(A) else ("ex" if DirBrawl.exOf(S) != null else "after")))
	print("  own first dropped at tick %d" % dropped)
	for t in range(30):
		_step(S, null, null)
		if t == 0 or t == 11 or t == 29:
			print(_line(S, "rest%d" % (t + 1)))
	for l in feed:
		if l.find("SNAP") >= 0 or l.find("APPROACH ENDS") >= 0:
			print("  feed " + l)
	print("RESULT %s: own first dropped at tick %d; after 30 rest ticks own A %d D %d, quiet A %d D %d" % [name, dropped, A.wel.own, D.wel.own, A.wel.quiet, D.wel.quiet])
	SimCore.dispose(S)
