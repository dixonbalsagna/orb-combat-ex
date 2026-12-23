extends RefCounted
## How a thrown body's trench is read, for first_throw.gd and late_throw.gd (Combat, 22 December 2026; docs/combat/the-throw.md section 11). One of these a throw: tick() after every step from the send until the body stops or
## is caught, then done(), which writes the readings into the throw's row. Everything is read at the planet points the body passed, never at strip x: the ring may turn during a throw.
## deep3, at3, look3, air3, need3: the depth 3 bh before the stop WHERE THE BODY WENT (the pass line), how far before the stop that reading is, the ground there, whether the body was in the air over it, and Game Design's end size there.
## seen3, seenBh: the same depth along the line as it is at the stop, and how far back along that line the trench goes on at half the end size or more. aside, asideBh, aside3: how far the two lie apart (see _aside).
## end3 and endS: the slope up to the body, the depth at 2.25, 1.5 and 0.75 bh before the stop, where the body went and along the line at the stop; even would be 0.75, 0.5 and 0.25 of need3.
## last: the last stretch after a hop, [how long, the deepest trench in it, how it began (tumbling or not)]; empty if the body never hopped. A body that comes down and lies still has one near 0 long.
## bare, thin, dug, dugDeep: stretches [from, to] along the slide, from 4 bh past the touch to 3 bh before the stop, leaving out half a bh either side of a take-off or a landing: ground the body touched with less than a fifth
## of the end size (thin: less than half), and ground it flew over with more than a fifth of it (dugDeep: more than half). bare1: the same as bare in the last 3 bh, against the even slope.
## Trenches and craters that were there before the throw count too: late in a fight, judge the two arms against each other.

const BH: float = 75.0
const EASE: int = 10   # ticks the ring takes to come to rest after the release
const STEP: float = 0.25   # bh between two readings of the trench along the slide
const END: Array = [0.5, 0.7, 0.9, 1.2]   # Game Design's end size, bh deep on rock and soil (ground-that-breaks.md section 1.9)

var ways: Array = []     # every tick from the first touch: [bh slid, planet point, ground, in the air, tumbling]
var behind: Array = []   # each tick on the ground: the spot 3 bh behind the body on the line as it is then
var tx: float = NAN
var lastX: float = NAN


## After each step while the body is on its way. d: the way it was thrown (1 or -1).
func tick(S: SimState, D, d: float) -> void:
	if S.frame == null:
		return
	if is_nan(tx):
		if D.slide <= 0.0:
			return
		tx = D.x
	lastX = D.x
	SimField.pointIn(S.frame, D.x)
	ways.append([absf(SimWrap.sdx(tx, D.x)) / BH, SimField.ox, SimField.oy, SimField.oz, WorldContact.lookAt(S, D.x), D.slide <= 0.0, D.slide > 0.0 and D.tumbleT >= 0])
	if D.slide > 0.0:
		SimField.pointIn(S.frame, SimWrap.wrap(D.x - d * 3.0 * BH))
		behind.append([ways[-1][0] - 3.0, SimField.ox, SimField.oy, SimField.oz])


## Where the body passed `at` bh along the slide: [planet point, ground, in the air].
func _where(at: float) -> Array:
	for i in range(1, ways.size()):
		var a: Array = ways[i - 1]
		var b: Array = ways[i]
		if b[0] < at and i < ways.size() - 1:
			continue
		var u: float = 0.0 if absf(b[0] - a[0]) < 1.0e-6 else clampf((at - a[0]) / (b[0] - a[0]), 0.0, 1.0)
		var q: Array = [lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u)]
		var w: float = sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2])
		return [q[0] / w, q[1] / w, q[2] / w, b[4], a[5] or b[5]]
	return []


## D: the body, where it stopped; null if a chase caught it (then the last tick before that is the end). n0: the marks in the store as it was sent.
func done(S: SimState, r: Dictionary, n0: int, d: float, tier: int, D) -> void:
	var long: float = 0.0 if ways.is_empty() else ways[-1][0]
	if D != null and not is_nan(tx):
		lastX = D.x
		long = absf(SimWrap.sdx(tx, D.x)) / BH
	r["len"] = snappedf(long, 0.1)
	_trench(S, r, n0, tier)
	_aside(S, r)
	var back: float = 3.0
	while S.frame != null and not is_nan(lastX) and back < r.len:
		var xb: float = SimWrap.wrap(lastX - d * back * BH)
		SimField.pointIn(S.frame, xb)
		if _depth(S, SimField.ox, SimField.oy, SimField.oz) < 0.5 * _need(WorldContact.lookAt(S, xb), tier):
			break
		back += STEP
	r["seenBh"] = snappedf(back - 3.0, 0.1)
	r["end3"] = []
	r["endS"] = []
	r["last"] = []
	r["bare1"] = []
	if ways.size() < 2 or r.len <= 3.0:
		return
	for b in [2.25, 1.5, 0.75]:
		var q: Array = _where(long - b)
		r.end3.append(snappedf(_depth(S, q[0], q[1], q[2]), 0.01))
		SimField.pointIn(S.frame, SimWrap.wrap(lastX - d * b * BH))
		r.endS.append(snappedf(_depth(S, SimField.ox, SimField.oy, SimField.oz), 0.01))
	var at: float = 3.0
	while at > 0.5:
		var q: Array = _where(long - at)
		if not q[4] and _depth(S, q[0], q[1], q[2]) < 0.2 * _need(q[3], tier) * at / 3.0:
			_span(r.bare1, long - at)
		at -= STEP
	if not r.hops.is_empty() and r.hops[-1][1] >= 0.0:
		var from: float = r.hops[-1][1]
		var most: float = 0.0
		for w in ways:
			if w[0] >= from and not w[5]:
				most = maxf(most, absf(WorldStore.parts(S, w[1], w[2], w[3])[1]) / BH)
		r.last = [snappedf(long - from, 0.01), snappedf(most, 0.01), r.hops[-1][2]]


## How deep the ground lies under the ground around it (bh): the trench, and a crater's bowl where the trench runs through one (there it is cut from the ground around, not from the bowl's floor).
func _depth(S: SimState, qx: float, qy: float, qz: float) -> float:
	var p: PackedFloat64Array = WorldStore.parts(S, qx, qy, qz)
	return (absf(p[1]) + maxf(0.0, -p[3] - p[4])) / BH


func _need(look: String, tier: int) -> float:
	var g: Array = WorldTrench.data().ground.get(look, [1.0, 1.0, 9.0])
	return minf(END[tier - 1] * float(g[1]), float(g[2]))


## Adds a reading to the last stretch, or starts a new one.
func _span(list: Array, at: float) -> void:
	if not list.is_empty() and absf(at - list[-1][1]) <= 1.5 * STEP:
		list[-1][1] = snappedf(at, 0.01)
	else:
		list.append([snappedf(at - STEP, 0.01), snappedf(at, 0.01)])


## A cut made 3 bh behind the body lies on the line as it is then. If the line has turned since the body passed, that is beside its track: aside, how far at most (bh); asideBh, along how much of the slide by more than 1 bh;
## aside3, at the stop; seen3, the depth 3 bh behind the body on the line as it is at the stop (deep3 is where the body really passed).
func _aside(S: SimState, r: Dictionary) -> void:
	var most: float = 0.0
	var long: float = 0.0
	var side: float = 0.0
	var was: float = 0.0
	var j: int = 0
	for b in behind:
		if b[0] < 0.0:
			continue
		while j + 1 < ways.size() and absf(ways[j + 1][0] - b[0]) <= absf(ways[j][0] - b[0]):
			j += 1
		var k: int = j   # between the two ticks round that distance
		if ways[j][0] < b[0] and j + 1 < ways.size():
			k = j + 1
		elif j > 0:
			k = j - 1
		var u: float = 0.0 if absf(ways[k][0] - ways[j][0]) < 1.0e-6 else clampf((b[0] - ways[j][0]) / (ways[k][0] - ways[j][0]), 0.0, 1.0)
		var dx: float = lerpf(ways[j][1], ways[k][1], u) - b[1]
		var dy: float = lerpf(ways[j][2], ways[k][2], u) - b[2]
		var dz: float = lerpf(ways[j][3], ways[k][3], u) - b[3]
		side = sqrt(dx * dx + dy * dy + dz * dz) * SimField.R / BH
		most = maxf(most, side)
		if side > 1.0:
			long += maxf(0.0, b[0] - was)
		was = b[0]
	r["aside"] = snappedf(most, 0.1)
	r["asideBh"] = snappedf(long, 0.1)
	r["aside3"] = snappedf(side, 0.1)
	if not behind.is_empty():
		r["seen3"] = snappedf(_depth(S, behind[-1][1], behind[-1][2], behind[-1][3]), 0.01)


## The trench: its length over the planet from the pieces this throw cut (their own ends), and its depth where the body passed (the deepest groove of the store there).
func _trench(S: SimState, r: Dictionary, n0: int, tier: int) -> void:
	var path: Array = ways.filter(func(w): return not w[5])
	var long: float = 0.0
	var pieces: int = 0
	var most: float = 0.0
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) != WorldStore.KIND_TRENCH or S.store[o + 8] <= SimConst.COL + 0.5:   # a roll's furrow is one column wide: not the trench
			continue
		pieces += 1
		most = maxf(most, S.store[o + 7])
		var dx: float = S.store[o + 1] - S.store[o + 4]
		var dy: float = S.store[o + 2] - S.store[o + 5]
		var dz: float = S.store[o + 3] - S.store[o + 6]
		long += 2.0 * asin(minf(1.0, sqrt(dx * dx + dy * dy + dz * dz) * 0.5)) * SimField.R / BH
	r["pieces"] = pieces
	var gap: float = 0.0   # undug ground between the end of a piece and the nearest later piece's start, most (bh): over 0, the trench is in pieces
	var step: float = 0.0   # the same between their middles: how far the trench steps aside
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) != WorldStore.KIND_TRENCH or S.store[o + 8] <= SimConst.COL + 0.5:
			continue
		var clear: float = INF
		var mid: float = INF
		for j in range(k + 1, S.storeN):
			var q: int = j * WorldStore.STRIDE
			if int(S.store[q]) != WorldStore.KIND_TRENCH or S.store[q + 8] <= SimConst.COL + 0.5:
				continue
			var ex: float = S.store[o + 4] - S.store[q + 1]
			var ey: float = S.store[o + 5] - S.store[q + 2]
			var ez: float = S.store[o + 6] - S.store[q + 3]
			var apart: float = sqrt(ex * ex + ey * ey + ez * ez) * SimField.R
			mid = minf(mid, apart)
			clear = minf(clear, apart - S.store[o + 8] - S.store[q + 8])
		if clear < INF:
			gap = maxf(gap, clear / BH)
			step = maxf(step, mid / BH)
	r["gap3"] = snappedf(gap, 0.01)
	r["step3"] = snappedf(step, 0.01)
	r["trench"] = snappedf(long, 0.1)
	r["deepest"] = snappedf(most / BH, 0.01)
	var at: Array = []
	var looks: Array = []
	for q in path:
		if looks.is_empty() or looks[-1][0] != q[4]:
			looks.append([q[4], snappedf(q[0], 0.1)])
	for share in [0.1, 0.25, 0.5, 0.75, 0.95]:
		var best: Array = []
		for q in path:
			if best.is_empty() or absf(q[0] - share * r.len) < absf(best[0] - share * r.len):
				best = q
		if not best.is_empty():
			at.append(snappedf(absf(WorldStore.parts(S, best[1], best[2], best[3])[1]) / BH, 0.01))
	var three: Array = []   # Game Design's row 27b: 3 bh before the body, not where the trench ends
	for q in ways:
		if three.is_empty() or absf(r.len - 3.0 - q[0]) < absf(r.len - 3.0 - three[0]):
			three = q
	if r.len > 3.0 and not three.is_empty():
		r["deep3"] = snappedf(_depth(S, three[1], three[2], three[3]), 0.01)
		r["look3"] = three[4]
		r["at3"] = snappedf(r.len - three[0], 0.1)
		r["air3"] = three[5]
		r["need3"] = snappedf(_need(three[4], tier), 0.01)
	var hops: Array = []
	for i in range(1, ways.size()):
		if ways[i][5] and not ways[i - 1][5]:
			hops.append([snappedf(ways[i - 1][0], 0.01), -1.0, ways[i - 1][6]])
		elif ways[i - 1][5] and not ways[i][5] and not hops.is_empty():
			hops[-1][1] = snappedf(ways[i][0], 0.01)
	var bare: Array = []   # [from, to] along the slide
	var thin: Array = []
	var dug: Array = []
	var dugDeep: Array = []
	for i in range(1, ways.size()):   # between two ticks too: at full speed they are over a body height apart
		var a: Array = ways[i - 1]
		var b: Array = ways[i]
		var n: int = maxi(1, ceili(absf(b[0] - a[0]) / STEP))
		for k in range(1, n + 1):
			var u: float = float(k) / float(n)
			var at_: float = lerpf(a[0], b[0], u)
			if at_ < 4.0 or at_ > r.len - 3.0 or hops.any(func(h): return absf(at_ - h[0]) <= 0.5 or absf(at_ - h[1]) <= 0.5):
				continue
			var q: Array = [lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u)]
			var w: float = sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2])
			var part: float = (absf(WorldStore.parts(S, q[0] / w, q[1] / w, q[2] / w)[1]) / BH if a[5] or b[5] else _depth(S, q[0] / w, q[1] / w, q[2] / w)) / _need(b[4], tier)
			if a[5] or b[5]:
				if part > 0.2:
					_span(dug, at_)
				if part > 0.5:
					_span(dugDeep, at_)
			else:
				if part < 0.2:
					_span(bare, at_)
				if part < 0.5:
					_span(thin, at_)
	r["bare"] = bare
	r["thin"] = thin
	r["dug"] = dug
	r["dugDeep"] = dugDeep
	r["hops"] = hops
	if not ways.is_empty():
		r["under0"] = snappedf(absf(WorldStore.parts(S, ways[-1][1], ways[-1][2], ways[-1][3])[1]) / BH, 0.01)
	r["deep"] = at   # bh deep at a tenth, a quarter, half, three quarters and all but the end of the slide
	r["ground"] = looks
