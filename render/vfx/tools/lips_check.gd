extends "res://render/vfx/tools/effects_check.gd"
const RealThrow := preload("res://render/vfx/tools/real_throw.gd")
## The turf and clods along a trench's lips (rows of their own). Headless: godot --path . --script res://render/vfx/tools/lips_check.gd


func _run() -> void:
	WorldPin.oldOpening()
	SimHorde.enabled()
	SimHorde.on_ = false
	_lips_rows()
	_turn_rows()
	print("\nrows passed" if fails == 0 else "\nrows FAILED (%d)" % fails)
	print("LIPS CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


func _lips_rows() -> void:
	print("torn turf and clods along a trench's lips")
	_check(VfxLips.on() == (VfxHub.new().lips != null), "the hub holds them only when switched on (%s here)" % ("on" if VfxLips.on() else "off, as they ship"))
	var forest: int = RenderBiomeLook.id_of("forest")
	var desert: int = RenderBiomeLook.id_of("desert")
	var says: Array = []
	for row: Array in [["turf", forest], ["sand", forest], ["turf", desert], ["ice", forest], ["snow", forest], ["paving", forest]]:
		says.append(VfxLips.kind_of(row[0], row[1]))
	_check(str(says) == str(["clod", "", "", "plate", "lump", "chip"]), "the ground gives: turf and clods, nothing off sand, plates off ice, lumps off snow, chips off a road: %s" % str(says))

	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var bh: float = VfxSkidSteps.BH
	var x0: float = SimWrap.wrap(2250.0 * SimConst.PS)
	var wrote: Array = [0]
	var ahead: Array = [0.0]
	# a slide from 3,000, braking to a stop, by a thrower of the given tier
	var slide := func(tier: int, look: String) -> VfxLips:
		var lp := VfxLips.new()
		lp.reset(3)
		lp.look_over = look
		var f = S.fighters[0]
		f.slideX0 = x0
		f.launchTier = float(tier)
		f.slideFeet = false
		var d: float = 0.0
		var v: float = 3000.0
		for t in range(200):
			if v <= 100.0:
				break
			d += v / 60.0
			v -= 35.0
			f.slide = v
			f.slideD = d
			f.x = SimWrap.wrap(x0 + d)
			f.vx = v
			var had: String = str(SimHash.stateHash(S).gameplay)
			lp.step(S)
			if str(SimHash.stateHash(S).gameplay) != had:
				wrote[0] += 1
			for p in lp.pieces:
				ahead[0] = maxf(ahead[0], SimWrap.sdx(f.x, p.x))
		f.slide = 0.0
		lp.step(S)
		return lp

	var by_tier: Array = []
	for tier: int in [1, 2, 3, 4]:
		by_tier.append(slide.call(tier, "turf"))
	var n: Array = by_tier.map(func(lp): return lp.pieces.size())
	_check(n[0] <= n[2] and n[1] >= 2 and n[1] <= 30 and n[1] * 3 <= n[3] and n[2] < n[3], "how many goes by the thrower's tier: %s" % str(n))
	var four: VfxLips = by_tier[3]
	var again: VfxLips = slide.call(4, "turf")
	var tag := func(p) -> String: return "%.2f %.2f %s %.2f" % [p.x, p.z, p.kind, p.rise[0]]
	_check(four.pieces.map(tag) == again.pieces.map(tag), "the same slide lays the same pieces twice")
	_check(wrote[0] == 0, "nothing the sim hashes is written")
	_check(ahead[0] <= bh, "none ahead of the body, so none on the heap (%.2f body heights at most)" % (ahead[0] / bh))
	var off_line: float = INF
	var high: float = 0.0
	var long_: float = 0.0
	for p in four.pieces:
		off_line = minf(off_line, (p.z - p.line) * p.side)
		for r in p.rise:
			high = maxf(high, r)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Vector2 in p.base:
			lo = lo.min(q)
			hi = hi.max(q)
		long_ = maxf(long_, (hi - lo).length())
	var c: Dictionary = VfxLips.cfg()
	_check(off_line >= 0.6 * bh - 0.1, "none on the fighters' line (%.2f body heights off it at least)" % (off_line / bh))
	_check(high <= float(c["high_bh"]) * bh + 0.1 and long_ <= 2.0 * bh, "low: none over %.2f body heights high, none over %.2f across" % [high / bh, long_ / bh])
	var near_hung: int = four.pieces.filter(func(p): return p.side > 0.0 and p.lay == 0.0).size()
	var far_hung: int = four.pieces.filter(func(p): return p.side < 0.0 and p.lay == 0.0).size()
	_check(near_hung >= 5 and far_hung == 0, "some hang over the near lip (%d), none over the far one" % near_hung)
	var f0 = S.fighters[0]
	var stop_x: float = f0.x
	var size_of := func(p) -> float:
		var far: float = 0.0
		for q: Vector2 in p.base:
			far = maxf(far, q.length())
		return far
	var mean := func(a: Array) -> float: return a.reduce(func(t, p): return t + size_of.call(p), 0.0) / maxf(a.size(), 1.0)
	var last: Array = four.pieces.filter(func(p): return SimWrap.sdx(p.x, stop_x) <= float(c["end_bh"]) * bh)
	var rest: Array = four.pieces.filter(func(p): return SimWrap.sdx(p.x, stop_x) > float(c["end_bh"]) * bh)
	_check(last.size() >= 4 and mean.call(last) > mean.call(rest) * 1.1, "the biggest lie short of the stop (%.2f against %.2f)" % [mean.call(last) / bh, mean.call(rest) / bh])
	var start: Array = four.pieces.filter(func(p): return SimWrap.sdx(x0, p.x) <= float(c["start_bh"]) * bh)
	_check(start.size() >= 6, "the start has its share (%d within %.0f body heights of it)" % [start.size(), float(c["start_bh"])])
	var near_stop: float = INF
	for p in four.pieces:
		near_stop = minf(near_stop, absf(SimWrap.sdx(p.x, stop_x)))
	_check(near_stop >= float(c["end_clear_bh"]) * bh, "nothing within %.1f body heights of the stop (the nearest %.2f)" % [float(c["end_clear_bh"]), near_stop / bh])
	_check(slide.call(4, "sand").pieces.is_empty(), "nothing off sand")

	# the pieces of an older slide go first
	var full := VfxLips.new()
	full.reset(3)
	full.look_over = "turf"
	var first = null
	for k in range(int(c["cap"]) + 20):
		var p := VfxLips.Piece.new()
		p.born = k
		full.pieces.append(p)
	var f = S.fighters[0]
	f.slideX0 = x0
	f.launchTier = 4.0
	f.slideD = 30.0 * bh
	f.x = SimWrap.wrap(x0 + f.slideD)
	f.vx = 2000.0
	f.slide = 2000.0
	full.step(S)
	if not _slabs(full.pieces, "lips_rows"):
		return
	first = full.pieces[0]
	_check(full.pieces.size() <= int(c["cap"]) and first.born > 0, "at most %d: the oldest go first" % int(c["cap"]))

	f.slide = 0.0
	var view := VfxLipsView.new()
	get_root().add_child(view)
	view.ground_over = func(_x, _z): return 0.0
	var frames: int = 0
	var most: int = 0
	while view.drawn < four.pieces.size() and frames < 200:
		var had: int = view.drawn
		view.update(four, S, x0 + 30.0 * bh, 8000.0)
		most = maxi(most, view.drawn - had)
		frames += 1
	var wanted: int = ceili(float(four.pieces.size()) / float(mini(view.new_limit, view.place_limit)))
	_check(view.drawn == four.pieces.size() and most <= view.new_limit and frames == wanted, "they appear %d a frame at most, all %d within %d frames" % [mini(view.new_limit, view.place_limit), view.drawn, frames])
	_check(view.meshes() <= ceili(float(four.pieces.size()) / float(view.CHUNK)) + 1 and view.points().size() > 0, "drawn in %d meshes of %d clods" % [view.meshes(), view.CHUNK])
	view.clear()
	_check(view.drawn == 0 and view.points().size() == 0, "a new match leaves none")
	view.queue_free()


## A real throw, then the line turns under what lies: every clod stays where it lies on the planet, along the trench.
func _turn_rows() -> void:
	var lips := VfxLips.new()
	lips.reset(3)
	var S: SimState = RealThrow.run(3.0, func(at): lips.step(at))
	for p in lips.pieces:
		p.placed = true      # as the view leaves them, set on their lips (there is no view here)
	var places := func() -> Array:      # each one's middle and a corner, as drawn: its shape turns about (x, z)
		var out: Array = []
		for p in lips.pieces:
			out.append(Vector2(p.x, p.z))
			out.append(VfxPin.turned(SimWrap.wrap(p.x + p.base[0].x), p.z + p.base[0].y, p.x, p.z, p.yaw))
		return out
	var had: Array = RealThrow.points(S, places.call())
	var n: int = lips.pieces.size()
	RealThrow.turn(S)
	var before: float = RealThrow.worst(S, places.call(), had)
	lips.keep(S)
	var after: float = RealThrow.worst(S, places.call(), had)
	_check(n >= 20 and after < 3.0 and before > 300.0, "a real throw, the line turned %.0f degrees: %d clods, each within %.2f units of its own spot (left where they were kept, %.0f off)" % [RealThrow.TURN_DEG, n, after, before])
	var view := VfxLipsView.new()
	get_root().add_child(view)
	_carry_rows(S, lips, view, func(v): return v.points(), func():
		var v := VfxLipsView.new()
		get_root().add_child(v)
		return v)
	SimCore.dispose(S)
	_every_row()
	_two_panes()
	_dropped_rows()


## While the line turns, the kept shapes are turned with it and the ground is not read; once it stops they are read again, a few a frame.
func _carry_rows(S: SimState, held, view, mesh_of: Callable, fresh_view: Callable) -> void:
	var reads := {"n": 0}
	view.ground_over = func(_x, _z):
		reads.n += 1
		return 0.0
	if not _slabs(held.pieces, "carry_rows"):
		return
	var cam: float = held.pieces[0].x
	view.new_limit = 100000      # all at once, to compare
	view.update(held, S, cam, 100000.0)
	var made: int = reads.n
	var worst: float = 0.0
	var during: int = 0
	for turn in range(3):      # a swing: the line turns on tick after tick
		S.tick += 1
		RealThrow.turn(S)
		held.keep(S)
		reads.n = 0
		view.update(held, S, cam, 100000.0)
		during += reads.n + int(view.made_again)
		cam = held.pieces[0].x
		view.update(held, S, cam, 100000.0)
		during += reads.n
	var fresh = fresh_view.call()
	held.shared = {}      # made afresh, not taken from the view under test
	fresh.new_limit = 100000
	fresh.ground_over = func(_x, _z): return 0.0
	fresh.update(held, S, cam, 100000.0)
	var a: PackedVector3Array = mesh_of.call(view)
	var b: PackedVector3Array = mesh_of.call(fresh)
	for k in range(mini(a.size(), b.size())):
		worst = maxf(worst, a[k].distance_to(b[k]))
	_check(made > 0 and during == 0 and a.size() == b.size() and a.size() > 0 and worst < 1.0, "while the line turns nothing reads the ground (%d reads, %d to make them), and each shape carried round is where a fresh one would be (%d points, %.2f units off at most)" % [during, made, a.size(), worst])
	var most: int = 0
	var frames: int = 0
	var total: int = 0
	for k in range(200):
		S.tick += 1
		view.update(held, S, cam, 100000.0)
		most = maxi(most, int(view.made_again))
		total += int(view.made_again)
		if total >= held.pieces.size() and frames == 0:
			frames = k + 1
	_check(most <= view.AGAIN_PER_FRAME and frames > 0 and frames <= 60, "once it stops the ground is read again for %d pieces at most in a frame, and all of the %d within %d frames" % [most, held.pieces.size(), frames])
	view.queue_free()
	fresh.queue_free()


## Two panes: the second takes the first one's shapes (one read each at the clod's middle), moved onto its own ground.
func _two_panes() -> void:
	var lips := VfxLips.new()
	lips.reset(3)
	var S: SimState = RealThrow.run(3.0, func(at): lips.step(at))
	for p in lips.pieces:
		p.placed = true
	if not _slabs(lips.pieces, "two_panes"):
		return
	for f in S.fighters:
		f.x = SimWrap.wrap(lips.pieces[0].x + 60000.0)
	var views: Array = []
	var reads: Array = [0, 0]
	for i in range(2):
		var v := VfxLipsView.new()
		get_root().add_child(v)
		v.new_limit = 100000
		var at: int = i
		v.ground_over = func(_x, _z):
			reads[at] += 1
			return 40.0 + 1.0 * float(at)      # the second pane draws this ground a unit higher
		views.append(v)
	var cam: float = lips.pieces[0].x
	views[0].update(lips, S, cam, 100000.0)
	views[1].update(lips, S, cam, 100000.0)
	var n: int = lips.pieces.size()
	var a: PackedVector3Array = views[0].points()
	var b: PackedVector3Array = views[1].points()
	var off: float = 0.0
	for k in range(mini(a.size(), b.size())):
		off = maxf(off, (b[k] - a[k] - Vector3(0.0, 1.0, 0.0)).length())
	_check(n > 0 and a.size() == b.size() and reads[1] == n and reads[0] > 2 * n and off < 0.01, "the second pane reads the ground once a clod (%d reads for %d; the first %d) and has them on its own (%.3f units off)" % [reads[1], n, reads[0], off])
	for v in views:
		v.queue_free()
	SimCore.dispose(S)


## The cap drops the oldest and a stop drops some out of the middle: the view holds the same ones as the list, in order.
func _dropped_rows() -> void:
	var lips := VfxLips.new()
	lips.reset(3)
	var S: SimState = RealThrow.run(3.0, func(at): lips.step(at))
	# the row needs more than 40 clods: more throws on soil World finds, into the same list, until there are
	for more in 6:
		if lips.pieces.size() > 40:
			break
		var soil: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(S, SimWrap.wrap(2250.0 * SimConst.PS + 4000.0 * float(more)))
		if not bool(soil.get("ok", false)):
			print("  no soil for another throw: %s" % str(soil.get("why", "")))
			continue
		S = RealThrow.run(3.0, func(at): lips.step(at), float(soil["x"]))
		print("  another throw on soil at x %.0f: %d clods" % [float(soil["x"]), lips.pieces.size()])
	for p in lips.pieces:
		p.placed = true
	if not _slabs(lips.pieces, "dropped_rows"):
		return
	for f in S.fighters:
		f.x = SimWrap.wrap(lips.pieces[0].x + 60000.0)
	var view := VfxLipsView.new()
	get_root().add_child(view)
	view.new_limit = 100000
	view.ground_over = func(_x, _z): return 0.0
	var cam: float = lips.pieces[0].x
	view.update(lips, S, cam, 100000.0)
	var right: Array = [true]
	var same := func() -> void:
		var want: int = 0
		for p in lips.pieces:
			want += 1 if view._built.has(p) else 0
		var held: int = 0
		for c in view._chunks.values():
			held += c.list.size()
		var points: int = 0
		for p in lips.pieces:
			points += (view._built[p][0] as PackedVector3Array).size() if view._built.has(p) else 0
		if want != lips.pieces.size() or held != want or view._built.size() != want or view.points().size() != points:
			right[0] = false
	var n: int = lips.pieces.size()
	for k in range(5):      # off the front, as the cap does
		lips.pieces.pop_front()
	view.update(lips, S, cam, 100000.0)
	same.call()
	for k in range(5):      # out of the middle, as a stop does
		lips.pieces.remove_at(lips.pieces.size() / 2)
	view.update(lips, S, cam, 100000.0)
	same.call()
	_check(n > 40 and right[0] and view.drawn == n - 10, "what the trench drops the view drops: %d drawn of %d, 10 gone" % [view.drawn, n])
	view.queue_free()
	SimCore.dispose(S)


## A long trench holds more clods than the limit gets round in the old 30 frames: each still has its turn.
func _every_row() -> void:
	var lips := VfxLips.new()
	lips.reset(3)
	var S: SimState = RealThrow.run(4.0, func(at): lips.step(at))
	# too few clods to say anything about their ages: more throws, each on soil World finds, into the same list
	var want: int = VfxLipsView.AGAIN_PER_FRAME * VfxLipsView.REREAD
	for k in 6:
		if lips.pieces.size() > want:
			break
		var at: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(S, SimWrap.wrap(2250.0 * SimConst.PS + 4000.0 * float(k)))
		if not bool(at.get("ok", false)):
			print("  no soil for another throw: %s" % str(at.get("why", "")))
			continue
		S = RealThrow.run(4.0, func(t): lips.step(t), float(at["x"]))
		print("  another throw on soil at x %.0f: %d clods" % [float(at["x"]), lips.pieces.size()])
	for p in lips.pieces:
		p.placed = true
	if not _slabs(lips.pieces, "every_row"):
		return
	for f in S.fighters:      # nobody stands over them
		f.x = SimWrap.wrap(lips.pieces[0].x + 60000.0)
	var view := VfxLipsView.new()
	get_root().add_child(view)
	view.ground_over = func(_x, _z): return 0.0
	for k in range(400):
		S.tick += 1
		lips.tick = S.tick
		view.update(lips, S, lips.pieces[0].x, 100000.0)
	var oldest: int = 0
	for e: Array in view._built.values():
		oldest = maxi(oldest, view._frame - int(e[2]))
	var n: int = lips.pieces.size()
	var round_: int = ceili(float(n) / float(view.AGAIN_PER_FRAME)) + view.REREAD
	var need: int = view.AGAIN_PER_FRAME * view.REREAD
	if n <= need:
		_check(false, "no stage: %d clods laid, needs more than %d to say anything" % [n, need])
	else:
		_check(view._built.size() == n and oldest <= round_, "no clod is left unread: of %d, the longest is %d frames old (%d at most)" % [n, oldest, round_])
	view.queue_free()
	SimCore.dispose(S)


## With no slabs the rows would index an empty list: say so in red instead. The count is printed either way.
func _slabs(list: Array, where: String) -> bool:
	print("  slabs for %s: %d" % [where, list.size()])
	if list.is_empty():
		_check(false, "saw nothing: 0 slabs for %s" % where)
		return false
	return true
