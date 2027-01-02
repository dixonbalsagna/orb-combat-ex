extends SceneTree
## A turn of the ring with any number of players on its line (sim/core/swing.gd; docs/architecture/turning-point-core.md): every seated player counts, the ones a turn names are
## held to its ground speed, and the order of the list changes nothing. The check fills the fighters itself; the game's own matches still hold five at most.
## ONE ALLOWED CASE, ruled 28 December: with exactly two players the middle between them is still summed in the list's order, as before, so the point (and which marks are laid
## first) may differ in the last bits. It is bounded here (TWO_BOUND); everywhere else the rows are exact. It goes when the recorded matches next move.
##   godot --headless --path . --script res://sim/core/tools/turn_any_number_check.gd [-- --negative-control]
## --negative-control: only the first two slots count, and no turn names anybody. The rows marked * must then fail and every other hold; it exits 0 when so.

const COUNTS: Array = [1, 2, 3, 5, 8]
const FAR: float = 1500.3    # each player this much further along the ring than the one before (not a round figure, so sums do round)
const HIGH: float = 3000.0   # well off the ground: in the air by the law
const CAP: float = 1000.0
const TWO_BOUND: float = 0.000001   # units: the most the allowed case may differ by

var bad: int = 0
var control: bool = false


## needs: the row holds only with the change, so the control must see it fail.
func row(c: bool, what: String, needs: bool = false) -> void:
	var good: bool = (c != needs) if control else c
	print("ok    " if good else "FAIL  ", "* " if needs else "  ", what)
	if not good:
		bad += 1


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	printerr("turn check: reading the data")
	SimInputData.load_and_apply()
	SimSwing.pairOnly = control
	for n in COUNTS:
		printerr("turn check: the law, %d" % n)
		_law(n)
	for n in COUNTS:
		if n > 1:
			printerr("turn check: a turn and the list reversed, %d" % n)
			_turn(n)
			_order(n)
	SimSwing.pairOnly = false
	print("TURN ANY NUMBER: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


## n players in, the first at x0 (the turn's point) and each next one FAR further on, all high in the air. With one in, the second seat is away.
func _seats(n: int) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"intro": false, "horde": false, "walls": false, "planet": 7, "planetGen": 3, "planetSize": "medium"})
	var id: String = String(FighterData.order()[0])
	var x0: float = S.fighters[0].x
	while S.fighters.size() < n:
		S.fighters.append(SimRoster.createFighter(FighterData.def(id), x0, "s%d" % (S.fighters.size() + 1), true))
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		f.out = k >= n
		f.x = SimWrap.wrap(x0 + (FAR * float(k) if k < n else 0.0))
		f.y = WorldTerrain.groundY(S, f.x) + HIGH
		f.vx = 0.0
		f.vy = 0.0
	return S


## Every player but the first.
func _others(S: SimState, n: int) -> PackedStringArray:
	var who: PackedStringArray = PackedStringArray()
	for k in range(1, n):
		who.append(S.fighters[k].keys)
	return who


## The most a turn about S's first player may run when the furthest one held is d units off, at `speed` along the ground.
func _rate(speed: float, d: float) -> float:
	return 1.0e9 if d <= 1.0 else speed / d * 180.0 / SimMathx.PI


func _law(n: int) -> void:
	var S: SimState = _seats(n)
	# the hash first, with the Pile-On flag off (its record is only there in a real one)
	var plain: int = SimHash.collect(S, "gameplay").size()
	S.swing.capWho = _others(S, n)
	S.swing.capSpeed = CAP
	var held: int = SimHash.collect(S, "gameplay").size()
	row(held == plain if n == 1 else held == plain + 2 + (n - 1), "%d in: the hold is hashed only when it names somebody (%d values more)" % [n, held - plain])
	S.swing.capWho = PackedStringArray()
	S.swing.capSpeed = 0.0
	S.hordeOn = true
	var px: float = S.fighters[0].x
	var far: float = FAR * float(n - 1)
	var air: float = float(SimSwing.data().airborneLimit)
	var counted: int = SimSwing._pair(S).size()
	row(counted == n, "%d in: %d player(s) counted" % [n, counted], n != 2)
	var lim: float = SimSwing._limit(S, px)
	row(absf(lim - minf(1.0e9, _rate(air, far))) < 0.001, "%d in: the furthest player sets the law (%.2f deg/s)" % [n, lim], n > 2)
	S.swing.capWho = PackedStringArray() if control else _others(S, n)
	S.swing.capSpeed = CAP
	lim = SimSwing._limit(S, px)
	row(absf(lim - _rate(CAP, far)) < 0.001, "%d in: everyone but the point is held to %.0f a second (%.2f deg/s)" % [n, CAP, lim], n > 1)
	# a computer's body far off is no player, and isn't named
	var pack = SimRoster.createFighter(FighterData.def(String(FighterData.order()[0])), SimWrap.wrap(px - SimConst.W * 0.4), "e1", true)
	pack.hd = SimState.HordeBody.new()
	pack.hd.kind = 1
	pack.y = WorldTerrain.groundY(S, pack.x) + HIGH
	S.fighters.append(pack)
	row(SimSwing._limit(S, px) == lim, "%d in: a pack body far off doesn't slow it" % n)
	S.fighters.pop_back()
	# the list's order: the law and the point, to the bit (two players: the point within TWO_BOUND)
	var T: SimState = _seats(n)
	T.hordeOn = true
	T.swing.capWho = S.swing.capWho
	T.swing.capSpeed = CAP
	T.fighters.reverse()
	var a: float = SimSwing._pivotFree(S)
	var b: float = SimSwing._pivotFree(T)
	var off: float = absf(SimWrap.sdx(a, b))
	var point: bool = off <= TWO_BOUND if n == 2 else a == b
	row(SimSwing._limit(T, px) == lim and point, "%d in: the list reversed: the same law, the point %.9f units off (%s)" % [n, off, "the allowed case, at most %.6f" % TWO_BOUND if n == 2 else "none allowed"], n > 2)
	if n < 2:
		return
	# the furthest one knocked out no longer counts
	if n > 2:
		S.fighters[n - 1].out = true
		lim = SimSwing._limit(S, px)
		row(absf(lim - _rate(CAP, FAR * float(n - 2))) < 0.001, "%d in: the furthest knocked out, the next one sets the hold (%.2f deg/s)" % [n, lim], true)
		S.fighters[n - 1].out = false
	# one stands: the point with none named is under them
	var last = S.fighters[n - 1]
	last.y = SimFighter.floorFor(S, last, last.x, last.z)
	var p: float = SimSwing._pivotFree(S)
	row(absf(SimWrap.sdx(p, last.x)) < 0.001, "%d in: only the last stands, and the point is under them" % n, n > 2)


## A launch's turn under the first player, stepped to its end: how far it went, and the fastest the planet moved under anybody else.
func _turn(n: int) -> void:
	var S: SimState = _seats(n)
	var px: float = S.fighters[0].x
	var asked: bool = SimSwing.ask(S, {"deg": 90.0, "cause": "launch", "pivotX": px, "capWho": PackedStringArray() if control else _others(S, n), "capSpeed": CAP})
	S.hordeOn = true
	var turned: float = 0.0
	var worst: float = 0.0
	var before: PackedFloat64Array = PackedFloat64Array()
	before.resize(3 * n)
	for _t in range(1500):
		if not S.swing.active:
			break
		for k in range(1, n):
			SimField.pointAt(S, S.fighters[k].x)
			before[3 * k] = SimField.ox
			before[3 * k + 1] = SimField.oy
			before[3 * k + 2] = SimField.oz
		SimSwing.tick(S)
		S.tick += 1
		turned += S.swing.rate / 60.0
		for k in range(1, n):
			SimField.pointAt(S, S.fighters[k].x)
			var dx: float = SimField.ox - before[3 * k]
			var dy: float = SimField.oy - before[3 * k + 1]
			var dz: float = SimField.oz - before[3 * k + 2]
			worst = maxf(worst, sqrt(dx * dx + dy * dy + dz * dz) * SimField.R * 60.0)
	row(asked and turned > 1.0 and worst <= CAP + 0.5, "%d in: a turn under the first, %.0f degrees of it; the ground under the rest at most %.0f a second" % [n, turned, worst], true)


## The most two matches' turns differ by: the line's numbers (units) and the clock (ticks).
func _apart(S: SimState, T: SimState) -> float:
	var a = S.frame
	var b = T.frame
	var p: float = sqrt((a.px - b.px) * (a.px - b.px) + (a.py - b.py) * (a.py - b.py) + (a.pz - b.pz) * (a.pz - b.pz))
	var t: float = sqrt((a.tx - b.tx) * (a.tx - b.tx) + (a.ty - b.ty) * (a.ty - b.ty) + (a.tz - b.tz) * (a.tz - b.tz))
	return maxf(maxf(p, t) * SimField.R, maxf(absf(SimWrap.sdx(a.x0, b.x0)), absf(S.swing.tau - T.swing.tau)))


## A whole turn with no point named, so it goes round the players' own middle, played twice with the list reversed: the same line and clock on every tick.
func _order(n: int) -> void:
	var S: SimState = _seats(n)
	var T: SimState = _seats(n)
	T.fighters.reverse()
	for U in [S, T]:
		SimSwing.ask(U, {"deg": 90.0, "cause": "launch"})
		U.hordeOn = true
	var worst: float = 0.0
	var ticks: int = 0
	for _t in range(1500):
		if not S.swing.active and not T.swing.active:
			break
		SimSwing.tick(S)
		S.tick += 1
		SimSwing.tick(T)
		T.tick += 1
		ticks += 1
		worst = maxf(worst, _apart(S, T))
	var same: bool = worst <= TWO_BOUND if n == 2 else worst == 0.0
	row(ticks > 0 and same, "%d in: a whole turn with the list reversed, %d ticks, %.9f apart at most (%s)" % [n, ticks, worst, "the allowed case, at most %.6f" % TWO_BOUND if n == 2 else "none allowed"], n > 2)
