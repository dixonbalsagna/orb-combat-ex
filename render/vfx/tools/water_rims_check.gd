extends "res://render/vfx/tools/effects_check.gd"
## The fills' crater-rim lookup (render/vfx/water.gd _rims, which looks rims up by place): the old walk of every crater is kept here as the reference and both must make the same pieces in the same order from the
## same seeded draws, at the reach boundary, across a cell's edge, across the world seam and after every kind of change to the crater list; appends and drops at the cap must be followed without a full build.
## Then both are timed (printed, not judged). Headless is fine.
##   godot --headless --path . --script res://render/vfx/tools/water_rims_check.gd

const RIM_CRATERS := 400


## The water as it was: every crater on record, every call.
class FullWalk extends VfxWater:
	func _rims(S: SimState, f: VfxWater.Front, xf: float, side: float) -> void:
		var reach: float = p("fill", "rim_reach")
		for c in S.craters:
			if absf(SimWrap.sdx(f.x0, c.x)) > f.r + float(c.r) + 200.0:
				continue
			for rs in [-1.0, 1.0]:
				var rx: float = SimWrap.wrap(c.x + rs * float(c.r))
				var key: int = int(round(rx))
				if f.rims.has(key) or absf(SimWrap.sdx(xf, rx)) > reach:
					continue
				f.rims[key] = true
				rim_bursts += 1
				_burst(S, rx, side, int(p("fill", "rim_streaks")), int(p("fill", "rim_foams")))


func _run() -> void:
	WorldPin.oldOpening()
	SimHorde.enabled()
	SimHorde.on_ = false
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	_rim_sweep_rows(S)
	_rim_step_rows(S)
	_rim_edge_rows(S)
	_rim_change_rows(S)
	_rim_cap_rows(S)
	_rim_churn_rows(S)
	_rim_times(S)
	print("\nrows passed" if fails == 0 else "\nrows FAILED (%d)" % fails)
	print("WATER RIMS CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


# ------------------------------------------------------------------------------------------------------------ the pieces of a case

func _rim_water(full: bool) -> VfxWater:
	var w: VfxWater
	if full:
		w = FullWalk.new()
	else:
		w = VfxWater.new()
	var d := VfxDebris.new()
	d.reset(7)
	w.debris = d
	return w


func _rim_record(x: float, r: float) -> SimState.Crater:
	var c := SimState.Crater.new()
	c.x = SimWrap.wrap(x)
	c.r = r
	c.depth = r * 0.22
	c.cause = "impact"
	return c


## A record of radius 400 whose low rim is at x (its high rim is 800 further on, out of every case's reach).
func _rim_at(x: float) -> SimState.Crater:
	return _rim_record(x + 400.0, 400.0)


func _rim_front(x0: float, r: float) -> VfxWater.Front:
	var f := VfxWater.Front.new()
	f.x0 = SimWrap.wrap(x0)
	f.r = r
	f.ends = [f.x0, f.x0]
	return f


## Everything a water has made since the last take, and the state of its streams; the pool and the budgets are then emptied.
func _rim_take(w: VfxWater) -> Array:
	var out: Array = [w._tick_n, w.debris._rd.a, w.debris._rs.a, w.debris.bits.size()]
	for b in w.debris.bits:
		out.append([b.kind, b.x, b.y, b.z, b.vx, b.vy, b.sx, b.sy, b.grow, b.life, b.grav, b.ky, b.seed, b.rot, b.col, b.col2])
	w.debris.bits.clear()
	w.debris._spray_alive = 0
	w.debris._spawned_tick = 0
	w.debris._puff_area = 0.0
	w.begin_tick()
	return out


## One call at xf on a front of its own for each water. [they made the same, rims the full walk crossed, pieces it made].
func _rim_pair(S: SimState, full: VfxWater, near: VfxWater, x0: float, r: float, xf: float) -> Array:
	var fa: VfxWater.Front = _rim_front(x0, r)
	var fb: VfxWater.Front = _rim_front(x0, r)
	full._rims(S, fa, SimWrap.wrap(xf), 1.0)
	near._rims(S, fb, SimWrap.wrap(xf), 1.0)
	var a: Array = _rim_take(full)
	var b: Array = _rim_take(near)
	return [a == b and fa.rims.keys() == fb.rims.keys() and full.rim_bursts == near.rim_bursts, fa.rims.size(), int(a[3])]


## Six places the fight came back to; the first is on the seam.
func _rim_spot(k: int) -> float:
	return SimWrap.wrap(float(k) * floorf(SimConst.W / 6.0))


## A late match's list: most bowls heaped round the six places, the rest strewn round the planet; ordinary sizes, one in 25 large, two of the largest.
func _rim_late(S: SimState) -> void:
	S.craters.clear()
	var rng := SimRng.new(400)
	for i in range(RIM_CRATERS):
		var x: float = rng.range_(0.0, SimConst.W)
		if rng.next() < 0.7:
			x = _rim_spot(i % 6) + rng.range_(-5000.0, 5000.0)
		var r: float = rng.range_(80.0, WorldCrater.ORD_R_MAX)
		if i % 25 == 7:
			r = rng.range_(WorldCrater.ORD_R_MAX, 3000.0)
		if i == 150 or i == 390:
			r = WorldCrater.R_MAX
		S.craters.append(_rim_record(x, r))


# ------------------------------------------------------------------------------------------------------------ equality

## Fronts running out from each place and from both sides of the seam, their ends moved as step_fills moves them.
func _rim_sweep_rows(S: SimState) -> void:
	print("rim lookup against the full walk: 400 craters, running fronts")
	_rim_late(S)
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	var starts: Array = [3.0, SimConst.W - 3.0, 40000.0]
	for k in range(6):
		starts.append(_rim_spot(k) + 700.0)
	var diff: int = 0
	var rims: int = 0
	var made: int = 0
	for x0: float in starts:
		var fa: VfxWater.Front = _rim_front(x0, 6000.0)
		var fb: VfxWater.Front = _rim_front(x0, 6000.0)
		for t in range(1, 401):
			var ext: float = minf(15.0 * float(t), fa.r)
			for side: float in [-1.0, 1.0]:
				var xf: float = SimWrap.wrap(fa.x0 + side * ext)
				full._rims(S, fa, xf, side)
				near._rims(S, fb, xf, side)
				var a: Array = _rim_take(full)
				var b: Array = _rim_take(near)
				made += int(a[3])
				if a != b:
					diff += 1
		rims += fa.rims.size()
		if fa.rims.keys() != fb.rims.keys():
			diff += 1
	_check(rims > 50 and made > 500, "not zero: the fronts cross many rims and make pieces (%d rims, %d pieces)" % [rims, made])
	_check(diff == 0 and full.rim_bursts == near.rim_bursts, "the same pieces, draws and rims in the same order (%d differences, %d against %d bursts)" % [diff, near.rim_bursts, full.rim_bursts])


## The same through step_fills itself: four fills at once, lips and bores drawing from the same stream between the rims.
func _rim_step_rows(S: SimState) -> void:
	print("the same through step_fills")
	_rim_late(S)
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	for w: VfxWater in [full, near]:
		for x0: float in [_rim_spot(0) - 900.0, _rim_spot(0) + 900.0, _rim_spot(2), _rim_spot(3) + 300.0]:
			w.on_fill(S, SimWrap.wrap(x0), 0.0, 4000.0, 900.0, 6.0)
	var diff: int = 0
	if _rim_take(full) != _rim_take(near):
		diff += 1
	for t in range(300):
		full.step_fills(S)
		near.step_fills(S)
		if _rim_take(full) != _rim_take(near):
			diff += 1
	_check(full.rim_bursts > 20, "not zero: the fills cross rims (%d)" % full.rim_bursts)
	_check(diff == 0 and full.rim_bursts == near.rim_bursts and full.lips == near.lips and full.bores == near.bores, "every tick the same (%d ticks differ)" % diff)


## One record a case: exactly at the reach, half a unit past it, across a cell's edge, across the seam, and the order of the list.
func _rim_edge_rows(S: SimState) -> void:
	print("the reach, the cells' edges, the seam, the list's order")
	var W: float = SimConst.W
	var cell: float = W / float(maxi(int(W / VfxWater.RIM_CELL), 1))
	var reach: float = VfxWater.p("fill", "rim_reach")
	var e: float = 40.0 * cell          # a cell's edge
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	# [what, records, the front's end, rims it must cross]
	var cases: Array = [
		["at the reach, the rim in the cell below", [_rim_at(e + 1.0 - reach)], e + 1.0, 1],
		["half a unit past the reach below", [_rim_at(e + 1.0 - reach - 0.5)], e + 1.0, 0],
		["at the reach, the rim in the cell above", [_rim_record(e - 1.0 + reach - 400.0, 400.0)], e - 1.0, 1],
		["half a unit past the reach above", [_rim_record(e - 1.0 + reach + 0.5 - 400.0, 400.0)], e - 1.0, 0],
		["at the reach back across the seam", [_rim_at(W + 5.0 - reach)], 5.0, 1],
		["half a unit past it", [_rim_at(W + 5.0 - reach - 0.5)], 5.0, 0],
		["at the reach on across the seam", [_rim_record(reach - 5.0 - 400.0, 400.0)], W - 5.0, 1],
		["half a unit past it", [_rim_record(reach - 5.0 + 0.5 - 400.0, 400.0)], W - 5.0, 0],
		["a bowl astride the seam", [_rim_record(100.0, 200.0)], W - 90.0, 1],
		["the largest bowl, its centre many cells off", [_rim_record(e + WorldCrater.R_MAX, WorldCrater.R_MAX)], e + 20.0, 1],
		["both rims of one small bowl", [_rim_record(e, 30.0)], e, 2],
		["the earlier record in the higher cell", [_rim_at(e + 30.0), _rim_at(e - 30.0)], e, 2],
		["two rims that round to one, the first on the list wins", [_rim_at(e + 9.25), _rim_at(e + 8.75)], e, 1],
	]
	for row: Array in cases:
		S.craters.clear()
		for c in row[1]:
			S.craters.append(c)
		var xf: float = row[2]
		var got: Array = _rim_pair(S, full, near, xf, 2000.0, xf)
		var want: int = row[3]
		_check(got[0] and got[1] == want and (want == 0 or got[2] > 0), "%s: %d rims (want %d), %d pieces, %s" % [row[0], got[1], want, got[2], "the same" if got[0] else "DIFFERENT"])


## One pair of waters kept while the list changes under them, so an index that missed a change shows.
func _rim_change_rows(S: SimState) -> void:
	print("the list changes: the index is built again")
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	var x: float = 20000.0
	S.craters.clear()
	for c in [_rim_at(60000.0), _rim_at(x - 60.0), _rim_at(62000.0), _rim_at(64000.0)]:
		S.craters.append(c)
	_rim_change(S, full, near, x, 1, "the first build")
	var builds: int = near.rim_builds
	_rim_change(S, full, near, x, 1, "nothing changed")
	_check(near.rim_builds == builds, "an unchanged list is not indexed again (%d builds)" % near.rim_builds)
	S.craters.append(_rim_at(x + 20.0))
	_rim_change(S, full, near, x, 2, "a record appended")
	S.craters.remove_at(0)
	S.craters.append(_rim_at(x - 20.0))
	_rim_change(S, full, near, x, 3, "the oldest dropped and one appended, the size the same")
	S.craters[1] = _rim_at(x + 60.0)
	_rim_change(S, full, near, x, 4, "a middle record replaced, size, first and last the same")
	var held = S.craters[0]
	S.craters[0] = S.craters[1]
	S.craters[1] = held
	_rim_change(S, full, near, x, 4, "two records changed places")
	var other: Array = []
	for c in S.craters:
		other.append(_rim_record(c.x + 7.0, c.r))
	S.craters = other
	_rim_change(S, full, near, x, 4, "another list in its place")
	builds = near.rim_builds
	var updates: int = near.rim_updates
	S.craters[2] = _rim_at(x - 40.0)
	S.craters.append(_rim_at(x + 40.0))
	_rim_change(S, full, near, x, 6, "a middle record replaced and one appended together")
	_check(near.rim_builds == builds + 1 and near.rim_updates == updates, "that is a full build, not an update (%d builds, %d updates)" % [near.rim_builds - builds, near.rim_updates - updates])
	builds = near.rim_builds
	S.craters.remove_at(0)
	S.craters[2] = _rim_at(x + 50.0)
	S.craters.append(_rim_at(x - 50.0))
	_rim_change(S, full, near, x, 6, "the oldest dropped, a middle one replaced and one appended together")
	_check(near.rim_builds == builds + 1, "that is a full build (%d)" % (near.rim_builds - builds))
	builds = near.rim_builds
	S.craters.append(_rim_at(x + 5.0))
	_rim_change(S, full, near, x, 7, "one appended after a full build")
	_check(near.rim_builds == builds and near.rim_updates == updates + 1, "and it is followed in place (%d builds, %d updates)" % [near.rim_builds - builds, near.rim_updates - updates])
	S.craters.clear()
	_rim_change(S, full, near, x, 0, "the list cleared")


func _rim_change(S: SimState, full: VfxWater, near: VfxWater, x: float, want: int, what: String) -> void:
	var got: Array = _rim_pair(S, full, near, x, 2000.0, x)
	_check(got[0] and got[1] == want and (want == 0 or got[2] > 0), "%s: %d rims (want %d), %s" % [what, got[1], want, "the same" if got[0] else "DIFFERENT"])


## Codes held over all the cells: two a record when the dropped ones are taken out.
func _rim_held(w: VfxWater) -> int:
	var n: int = 0
	for a: Array in w._rim_cells.values():
		n += a.size()
	return n


## Append as the sim does: on the end, the oldest off the front past the cap.
func _rim_dig(S: SimState, c: SimState.Crater) -> void:
	S.craters.append(c)
	if S.craters.size() > WorldCrater.LIST_MAX:
		S.craters.remove_at(0)


## Appends under the cap, then far past it, one or five between two calls: every call the same as the full walk and no full build after the first.
func _rim_cap_rows(S: SimState) -> void:
	print("appends and drops at the cap are followed in place")
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	var x: float = 20000.0
	S.craters.clear()
	for i in range(WorldCrater.LIST_MAX - 20):
		_rim_dig(S, _rim_at(60000.0 + 30.0 * float(i)))
	_rim_dig(S, _rim_at(x - 60.0))
	_rim_change(S, full, near, x, 1, "the first build")
	_rim_dig(S, _rim_at(x + 20.0))
	_rim_change(S, full, near, x, 2, "one appended under the cap")
	for d: float in [-30.0, 0.0, 30.0]:
		_rim_dig(S, _rim_at(x + d))
	_rim_change(S, full, near, x, 5, "three appended between two calls")
	_check(near.rim_builds == 1 and near.rim_updates == 2, "both followed in place (%d builds, %d updates)" % [near.rim_builds, near.rim_updates])
	var diff: int = 0
	var rims: int = 0
	var calls: int = 0
	var serial: int = 0
	for step in range(600):
		var many: int = 5 if step % 7 == 0 else 1
		for m in range(many):
			serial += 1
			if serial % 5 == 0:
				_rim_dig(S, _rim_at(x - 60.0 + float(serial % 121) + 0.25 * float(serial % 3)))
			else:
				_rim_dig(S, _rim_at(60000.0 + 30.0 * float(serial % 300)))
		var got: Array = _rim_pair(S, full, near, x, 2000.0, x)
		calls += 1
		rims += int(got[1])
		if not got[0]:
			diff += 1
	_check(S.craters.size() == WorldCrater.LIST_MAX and serial > 2 * WorldCrater.LIST_MAX and rims > 1000, "not zero: the list stayed at its cap through %d new records, %d rims crossed" % [serial, rims])
	_check(diff == 0, "every call the same as the full walk (%d of %d differ)" % [diff, calls])
	_check(near.rim_builds == 1 and near.rim_updates == 2 + calls, "no full build after the first (%d builds, %d updates for %d calls)" % [near.rim_builds, near.rim_updates, calls])
	_check(_rim_held(near) == 2 * S.craters.size(), "the dropped records' rims are gone from the cells (%d held for %d records)" % [_rim_held(near), S.craters.size()])


## Running fills while craters are dug at the cap, through step_fills.
func _rim_churn_rows(S: SimState) -> void:
	print("running fills while craters are dug")
	_rim_late(S)
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	for w: VfxWater in [full, near]:
		for x0: float in [_rim_spot(0) - 900.0, _rim_spot(0) + 900.0, _rim_spot(2), _rim_spot(3) + 300.0]:
			w.on_fill(S, SimWrap.wrap(x0), 0.0, 4000.0, 900.0, 6.0)
	var rng := SimRng.new(11)
	var spots: Array = [0, 2, 3]
	var diff: int = 0
	if _rim_take(full) != _rim_take(near):
		diff += 1
	var dug: int = 0
	var seen: int = 0            # the digs a running fill looked after
	for t in range(240):
		if t % 3 == 1:
			var k: int = spots[dug % 3]
			_rim_dig(S, _rim_record(_rim_spot(k) + rng.range_(-4000.0, 4000.0), rng.range_(80.0, WorldCrater.ORD_R_MAX)))
			dug += 1
			if not near.fronts.is_empty():
				seen += 1
		full.step_fills(S)
		near.step_fills(S)
		if _rim_take(full) != _rim_take(near):
			diff += 1
	_check(full.rim_bursts > 20 and seen > 50, "not zero: the fills cross rims as %d craters are dug (%d bursts)" % [dug, full.rim_bursts])
	_check(diff == 0 and full.rim_bursts == near.rim_bursts, "every tick the same (%d ticks differ)" % diff)
	_check(near.rim_builds == 1 and near.rim_updates == seen, "one build, then one update a crater (%d builds, %d updates for %d)" % [near.rim_builds, near.rim_updates, seen])


# ------------------------------------------------------------------------------------------------------------ timing

## Microseconds a tick for the fills' calls, their rims already crossed, so the looking is timed and not the bursts. change, before each tick and not timed itself: 0 none, 1 a record appended under the cap,
## 2 the oldest dropped and one appended at the cap. The new record is a copy of one the list had, so it brings no new rim.
func _rim_tick_us(S: SimState, w: VfxWater, fronts_: Array, change: int, reps: int) -> float:
	var total: int = 0
	for n in range(reps):
		if change == 1:
			var last = S.craters.pop_back()
			w._rim_index(S)      # not timed: the index without it
			S.craters.append(_rim_record(last.x, last.r))
		elif change == 2:
			var first = S.craters[0]
			S.craters.remove_at(0)
			S.craters.append(_rim_record(first.x, first.r))
		var t0: int = Time.get_ticks_usec()
		for f: VfxWater.Front in fronts_:
			w._rims(S, f, f.ends[0], -1.0)
			w._rims(S, f, f.ends[1], 1.0)
		total += Time.get_ticks_usec() - t0
	return float(total) / float(reps)


func _rim_times(S: SimState) -> void:
	print("times, microseconds a tick: 400 craters, both ends of each fill")
	_rim_late(S)
	var full: VfxWater = _rim_water(true)
	var near: VfxWater = _rim_water(false)
	var sets: Array = []          # each water's own fronts
	for w: VfxWater in [full, near]:
		var fs: Array = []
		for k in range(4):
			var f: VfxWater.Front = _rim_front(_rim_spot(k), 4000.0)
			f.ends = [SimWrap.wrap(f.x0 - 1200.0), SimWrap.wrap(f.x0 + 1200.0)]
			fs.append(f)
		sets.append(fs)
		_rim_tick_us(S, w, fs, 0, 1)
		_rim_take(w)
	for fills_: int in [1, 4]:
		var a: Array = sets[0].slice(0, fills_)
		var b: Array = sets[1].slice(0, fills_)
		var old1: float = _rim_tick_us(S, full, a, 0, 400)
		near._rim_index(S)
		var steady: float = _rim_tick_us(S, near, b, 0, 400)
		var updates: int = near.rim_updates
		var appended: float = _rim_tick_us(S, near, b, 1, 400)
		var took: int = near.rim_updates - updates
		var builds: int = near.rim_builds
		updates = near.rim_updates
		var dropped: float = _rim_tick_us(S, near, b, 2, 400)
		_check(took == 400 and near.rim_updates - updates == 400 and near.rim_builds == builds, "the timed changes were followed in place (%d appends, %d drops with appends, %d builds)" % [took, near.rim_updates - updates, near.rim_builds - builds])
		var old2: float = _rim_tick_us(S, full, a, 0, 400)
		print("  %d fill(s): old walk %.1f then %.1f; new steady %.1f, new on an append tick %.1f, new on a drop-oldest and append tick %.1f" % [fills_, old1, old2, steady, appended, dropped])
	var t0: int = Time.get_ticks_usec()
	for n in range(400):
		near._rim_len = -1.0
		near._rim_index(S)
	print("  a full build alone (any other change to the list) %.1f" % (float(Time.get_ticks_usec() - t0) / 400.0))
