extends "res://render/vfx/tools/effects_check.gd"
const RealThrow := preload("res://render/vfx/tools/real_throw.gd")
## The skid steps and slabs (rows of their own). Headless: godot --path . --script res://render/vfx/tools/skid_check.gd


func _run() -> void:
	WorldPin.oldOpening()
	SimHorde.enabled()
	SimHorde.on_ = false
	_skid_rows()
	_turn_rows()
	print("\nrows passed" if fails == 0 else "\nrows FAILED (%d)" % fails)
	print("SKID CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


const SLIDE_E := 120.0      # a made-up skid's energy, as a real throw sets one: with the trench on, a slab is as thick as it is deep


func _skid_rows() -> void:
	print("a skid's steps and slabs")
	_check(VfxSkidSteps.on() == (VfxHub.new().skid != null), "the hub holds them only when switched on (%s here)" % ("on" if VfxSkidSteps.on() else "off, as they ship"))
	var run := func(speed0: float, ground: String) -> Array:
		var tr := VfxSkidSteps.new()
		tr.begin(1000.0, ground, 3)
		var d: float = 0.0
		var v: float = speed0
		var got: Array = []
		for t in range(200):
			d += v / 60.0
			v = maxf(v - 30.0, 0.0)
			for st in tr.advance(d, 1.0, v, t, ground):
				got.append([st.k, st.s, st.tick])
		return got
	var one: Array = run.call(3000.0, "rock")
	var two: Array = run.call(3000.0, "rock")
	var gaps_ok: bool = true
	for i in range(1, one.size()):
		gaps_ok = gaps_ok and int(one[i][2]) - int(one[i - 1][2]) >= 6 and float(one[i][1]) > float(one[i - 1][1])
	_check(one.size() >= 5 and str(one) == str(two) and gaps_ok, "a 3,000 slide steps %d times, the same twice, never closer than 6 ticks" % one.size())
	var gaps: Array = []
	for i in range(1, one.size()):
		gaps.append((float(one[i][1]) - float(one[i - 1][1])) / VfxSkidSteps.step_len("rock", 0.0))
	_check(gaps.max() > gaps.min() * 1.25, "and the gaps are uneven (%.2f to %.2f of the slowest usual one)" % [gaps.min(), gaps.max()])
	var says: Array = []
	for row: Array in [["rock", 1], ["rock", 2], ["paving", 1], ["turf", 4], ["soil", 2], ["frost", 2], ["crust", 2], ["sand", 4], ["shingle", 3], ["rubble", 3], ["snow", 3], ["mud", 3], ["ash", 3], ["ice", 2], ["ice", 3]]:
		says.append(VfxSkidSteps.stands_for(row[0], row[1]))
	_check(str(says) == str(["none", "slab", "slab", "sod", "sod", "slab", "slab", "none", "none", "none", "none", "none", "none", "none", "plate"]), "what stands goes by the ground and the tier: %s" % str(says))
	_check(VfxSkidSteps.step_len("rock", 1.0) == 300.0 and absf(VfxSkidSteps.step_len("rock", 0.0) - 165.0) < 0.1, "4 body heights at full speed, a little over half when slow")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 6)
	var sk := VfxSkid.new()
	sk.reset(3)
	sk.look_over = "rock"
	var f = S.fighters[0]
	var x0: float = SimWrap.wrap(2250.0 * SimConst.PS)
	f.slideX0 = x0
	f.launchTier = 3.0
	f.slideE = SLIDE_E
	var d: float = 0.0
	var v: float = 3000.0
	var wrote: int = 0
	var behind_most: float = 0.0
	for t in range(90):
		d += v / 60.0
		v = maxf(v - 35.0, 100.0)
		f.slide = v
		f.slideD = d
		f.x = SimWrap.wrap(x0 + d)
		f.vx = v
		var ha: String = str(SimHash.stateHash(S).gameplay)
		var had: int = sk.made
		sk.step(S)
		if sk.made > had and not sk.pieces.is_empty():
			var last = sk.pieces[-1]
			behind_most = maxf(behind_most, SimWrap.sdx(SimWrap.wrap(last.x + last.w), f.x))
		if str(SimHash.stateHash(S).gameplay) != ha:
			wrote += 1
	f.slide = 0.0
	sk.step(S)
	var far: Array = sk.pieces
	var behind: bool = far.all(func(p): return p.z + p.d * 0.5 <= f.z - VfxSkidSteps.BH + 0.1)
	var never_ahead: bool = far.all(func(p): return SimWrap.sdx(x0, p.x) + p.w <= d + 1.0)
	var fronts: Array = far.filter(func(p): return not p.back)
	_check(fronts.size() == sk.made and sk.made >= 5 and behind and never_ahead, "%d steps: a tipped block behind the line for each, none ahead of the body, nothing loose" % sk.made)
	# Art's brief (12-22) and Game Design's ruling: tipped 20 to 35 degrees or lying nearly flat, no two neighbours the same height
	var standing: Array = fronts.filter(func(p): return not p.flat)
	var flats: Array = fronts.filter(func(p): return p.flat)
	var tilted: bool = standing.all(func(p): return rad_to_deg(p.ang) >= VfxSkid.TILT_MIN - 0.01 and rad_to_deg(p.ang) <= VfxSkid.TILT_MAX + 0.01) and flats.all(func(p): return rad_to_deg(p.ang) < 10.0)
	var differ: float = 9.0
	var row: int = 0
	var longest: int = 0
	for i in range(fronts.size()):
		if i > 0:
			differ = minf(differ, absf(VfxSkid.top_of(fronts[i]) - VfxSkid.top_of(fronts[i - 1])) / VfxSkid.top_of(fronts[i - 1]))
		row = 0 if fronts[i].flat else row + 1
		longest = maxi(longest, row)
	_check(tilted and flats.size() >= 1 and longest <= VfxSkid.ROW_MAX, "%d stand at 20 to 35 degrees, %d lie nearly flat, never more than %d standing in a row" % [standing.size(), flats.size(), longest])
	var bh: float = VfxSkidSteps.BH
	_check(differ >= 0.12, "each differs from the one before in height (at least %.0f%%)" % (differ * 100.0))
	_check(far[0].w >= 1.8 * bh and fronts.all(func(p): return p.t <= p.w * 0.45), "the first is %.1f body heights long" % (far[0].w / bh))
	var steps_ok: bool = far.all(func(p): return p.top.size() >= 5 and p.top[p.top.size() - 1].y < p.top[p.top.size() - 2].y and p.top[p.top.size() - 2].x < p.w and p.bits.size() >= 2)
	var alike: Dictionary = {}
	for p in far:
		alike[str(p.top)] = true
	_check(steps_ok and alike.size() == far.size(), "no square corner at a raised end, chips at each mouth, no two tops alike")
	_check(wrote == 0, "nothing the sim hashes is written")
	_check(behind_most <= VfxSkidSteps.BH, "each comes up with its far end within %.1f body heights of the body" % (behind_most / VfxSkidSteps.BH))
	var view := VfxSkidView.new()
	get_root().add_child(view)
	view.update(sk, S, f.x, 4000.0)
	_check(view.blocks == sk.pieces.size() and (view.slabs.mesh as ArrayMesh).get_surface_count() == 1, "the view draws them all, the blocks as one mesh (%d)" % sk.pieces.size())
	_check(far.size() >= 4 and VfxSkid.top_of(far[0]) > VfxSkid.top_of(far[far.size() - 1]) * 1.5 and far.all(func(p): return p.dir > 0.0), "highest near the touch, lowest at the stop, all rising the way he went (%.0f to %.0f)" % [VfxSkid.top_of(far[0]), VfxSkid.top_of(far[far.size() - 1])])
	# off the ground over a bump, then down again: the journey keeps its count
	var before: int = sk.made
	for t in range(30):
		f.slide = 0.0 if t < 20 else 1.0
		sk.step(S)
	_check(sk.made <= before + 1, "a hop off a bump does not start the steps again (%d more)" % (sk.made - before))
	f.slide = 0.0
	view.queue_free()
	# the other grounds: the same slide on grass, sand and ice
	var by_ground := func(look: String, tier: float) -> Array:
		var k2 := VfxSkid.new()
		k2.reset(3)
		k2.look_over = look
		var g = S.fighters[1]
		g.slideX0 = x0
		g.launchTier = tier
		g.slideE = SLIDE_E
		var at: float = 0.0
		var vv: float = 3000.0
		for t in range(90):
			at += vv / 60.0
			vv = maxf(vv - 35.0, 100.0)
			g.slide = vv
			g.slideD = at
			g.x = SimWrap.wrap(x0 + at)
			g.vx = vv
			k2.step(S)
		g.slide = 0.0
		return k2.pieces
	for tier: int in [1, 3]:
		var sods: Array = by_ground.call("turf", float(tier))
		var most: float = 0.0
		for p in sods:
			most = maxf(most, VfxSkid.top_of(p))
		_check(sods.size() >= 3 and sods.all(func(p): return p.shape == "sod" and p.ang == 0.0) and most <= float(VfxSkid.SOD_HIGH_BH[tier - 1]) * VfxSkidSteps.BH + 0.1, "grass at tier %d: %d bent sods, none over %.2f body heights" % [tier, sods.size(), most / VfxSkidSteps.BH])
	# long strips at the tier's full height, and on the camera's side where the ground behind falls away
	var strips: Array = by_ground.call("turf", 3.0)
	var allowed: float = float(VfxSkid.SOD_HIGH_BH[2]) * VfxSkidSteps.BH
	_check(strips[0].w >= 2.8 * VfxSkidSteps.BH and VfxSkid.top_of(strips[0]) >= allowed * 0.85, "%d strips, the first %.1f body heights long and %.2f high" % [strips.size(), strips[0].w / VfxSkidSteps.BH, VfxSkid.top_of(strips[0]) / VfxSkidSteps.BH])
	for fall: float in [0.0, 1.0]:
		var k3 := VfxSkid.new()
		k3.reset(3)
		k3.pieces.assign(by_ground.call("turf", 3.0))
		k3.tick = 600
		var v3 := VfxSkidView.new()
		get_root().add_child(v3)
		if not _slabs(k3.pieces, "skid_rows"):
			return
		var z0: float = k3.pieces[0].line
		v3.ground_over = func(_x, z): return minf(z - z0, 0.0) * fall      # level, or falling behind the line
		v3.update(k3, S, k3.pieces[0].x, 8000.0)
		var verts: PackedVector3Array = (v3.slabs.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var front_of: int = 0
		var high_near: float = 0.0
		for vtx in verts:
			if vtx.z > z0:
				front_of += 1
				high_near = maxf(high_near, vtx.y - 1.5)
		if fall == 0.0:
			_check(front_of == 0, "level ground: every strip lies behind the line")
		else:
			_check(front_of == verts.size() and high_near <= VfxSkid.SOD_NEAR_BH * VfxSkidSteps.BH + 0.1, "ground falling away behind: they lie on the camera's side, at most %.2f body heights" % (high_near / VfxSkidSteps.BH))
		v3.queue_free()
	# a flame left on the ground takes the drawn ground's height and follows it down; one far above (a roof) is left alone
	var pool := VfxHub.new().debris
	pool.reset(3)
	var floor_at: Array = [-60.0]
	pool.ground_of = func(_x, _z): return floor_at[0]
	pool.flame(x0, 112.0, 4.0, 0.0, 0.0, 40.0, 5.0, 100.0)
	pool.flame(x0, 912.0, 4.0, 0.0, 0.0, 40.0, 5.0, 900.0)
	var low0: float = pool.bits[0].y
	var roof0: float = pool.bits[1].y
	floor_at[0] = -90.0
	var dt: float = 1.0 / 60.0
	for t in range(12):
		pool.step(S, dt)
	var low: float = INF
	var high: float = -INF
	for b in pool.bits:
		low = minf(low, b.y)
		high = maxf(high, b.y)
	_check(absf(low0 - (-48.0)) < 0.1 and absf(roof0 - 912.0) < 0.1 and low < -68.0 and low > -90.0 and high > 912.0, "a flame on the ground stands on the drawn one (%.0f, then %.0f); one on a roof stays (%.0f)" % [low0, low, high])
	# what is thrown up near a sliding or downed body goes behind it, as much of it and as long
	pool.reset(3)
	pool.ground_of = Callable()
	pool.keep_behind = [Vector3(x0, 100.0, 0.0)]
	pool.dust_puff("mountains", x0 + 40.0, 110.0, 22.0, 0.0, 0.0, 40.0, 90.0, 2.0)
	pool.chunk(x0 - 60.0, 106.0, 6.0, 0.0, 0.0, 12.0, 1.0, [Color.GRAY, Color.BLACK], 2)
	pool.dust_puff("mountains", x0 + 900.0, 110.0, 22.0, 0.0, 0.0, 40.0, 90.0, 2.0)
	var made: int = pool.bits.size()
	_check(made == 3 and pool.bits[0].z <= -VfxDebris.BEHIND and pool.bits[1].z <= -VfxDebris.BEHIND and absf(pool.bits[2].z - 22.0) < 0.1, "dust and clods by a thrown body lie behind it (%.0f, %.0f); 12 body heights off, where they were (%.0f)" % [pool.bits[0].z, pool.bits[1].z, pool.bits[2].z])
	pool.keep_behind = []
	pool.dust_puff("mountains", x0, 110.0, 22.0, 0.0, 0.0, 40.0, 90.0, 2.0)
	_check(absf(pool.bits[made].z - 22.0) < 0.1, "with no body down, nothing is moved (%.0f)" % pool.bits[made].z)
	# short of the stop a slab stands by the thrower's tier: more is left there by a harder throw
	var near_high: Array = []
	for tier: int in [2, 3, 4]:
		var best: float = 0.0
		for p in by_ground.call("rock", float(tier)):
			if p.close and not p.back:
				best = maxf(best, VfxSkid.top_of(p))
		near_high.append(best / VfxSkidSteps.BH)
	_check(absf(near_high[0] - 0.8) < 0.16 and absf(near_high[1] - 1.1) < 0.2 and absf(near_high[2] - 1.5) < 0.25, "short of the stop the slabs grow by tier (%.2f, %.2f, %.2f body heights at tiers 2, 3, 4)" % near_high)
	var turf := Color("6e9a58")
	var face: Color = VfxSkid.held(Color("2e2c33"), turf, VfxSkid.SIDE_OF_TOP)
	_check(face.get_luminance() >= turf.get_luminance() * VfxSkid.SIDE_OF_TOP - 0.01 and face.b >= face.g, "a near-black face is lifted and keeps its own colour, not the top's (%s under %s)" % [face.to_html(false), turf.to_html(false)])
	_check(by_ground.call("sand", 4.0).is_empty() and by_ground.call("shingle", 3.0).is_empty() and by_ground.call("ice", 2.0).is_empty() and by_ground.call("rock", 1.0).is_empty(), "nothing stands in sand, shingle, ice at tier 2 or rock at tier 1")
	var plates: Array = by_ground.call("ice", 3.0)
	var icy: float = 0.0
	for p in plates:
		icy = maxf(icy, VfxSkid.top_of(p))
	_check(plates.size() >= 4 and plates.all(func(p): return p.shape == "plate" and rad_to_deg(p.ang) <= 30.01) and icy <= VfxSkid.PLATE_HIGH_BH * VfxSkidSteps.BH + 0.1, "ice at tier 3: %d thin plates, none over %.2f body heights" % [plates.size(), icy / VfxSkidSteps.BH])
	var lay: Array = by_ground.call("paving", 1.0)
	_check(lay.size() >= 4 and lay.all(func(p): return p.flat and rad_to_deg(p.ang) < 10.0), "paving at tier 1 lies flat")


## A real throw, then the line turns under what it left standing: every block and strip stays where it lies on the planet, along the trench.
func _turn_rows() -> void:
	var sk := VfxSkid.new()
	sk.reset(3)
	var seen: Dictionary = {"ticks": 0, "sliding": 0, "not on feet": 0, "not rolling": 0, "all three": 0, "ground": {}, "fastest": 0.0}
	var P := SimCore.createSim()
	SimCore.newMatch(P, 6)
	var soil: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(P, SimWrap.wrap(2250.0 * SimConst.PS))
	SimCore.dispose(P)
	var S: SimState = RealThrow.run(3.0, func(at):
		sk.step(at)
		var body = at.fighters[1]      # what a slab asks of the thrown body, tick by tick
		seen["ticks"] += 1
		if body.slide > 0.0:
			seen["sliding"] += 1
			seen["not on feet"] += 0 if body.slideFeet else 1
			seen["not rolling"] += 0 if body.tumbleT >= 0 else 1
			seen["all three"] += 0 if (body.slideFeet or body.tumbleT >= 0) else 1
			seen["fastest"] = maxf(seen["fastest"], float(body.slide))
			seen["ground"][String(WorldContact.lookAt(at, body.x))] = true, float(soil.get("x", -1.0)))
	print("  a slab's conditions over that throw: %s" % str(seen))
	# the row needs 4 slabs to say anything: more throws on soil into the same list until there are (the bar stays)
	for more in 6:
		if sk.pieces.size() >= 4:
			break
		var P2 := SimCore.createSim()
		SimCore.newMatch(P2, 6)
		var at2: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(P2, SimWrap.wrap(2250.0 * SimConst.PS + 4000.0 * float(more + 1)))
		SimCore.dispose(P2)
		if bool(at2.get("ok", false)):
			S = RealThrow.run(3.0, func(at): sk.step(at), float(at2["x"]))
			print("  another throw on soil at x %.0f: %d slabs" % [float(at2["x"]), sk.pieces.size()])
	var met: float = S.fighters[1].x
	print("  that throw met: surface %s, biome %s, at x %.0f, ground %.0f" % [str(WorldContact.surfaceAt(S, met)), WorldBiomes.biomeAt(met), met, WorldTerrain.groundY(S, met, 0.0)])
	var places := func() -> Array:      # each one's two ends, as drawn: its shape turns about (x, z)
		var out: Array = []
		for p in sk.pieces:
			out.append(Vector2(p.x, p.z))
			out.append(VfxPin.turned(SimWrap.wrap(p.x + p.dir * p.w), p.z, p.x, p.z, p.yaw))
		return out
	var had: Array = RealThrow.points(S, places.call())
	var n: int = sk.pieces.size()
	RealThrow.turn(S)
	var before: float = RealThrow.worst(S, places.call(), had)
	sk.keep(S)
	var after: float = RealThrow.worst(S, places.call(), had)
	_check(n >= 4 and after < 3.0 and before > 300.0, "a real throw, the line turned %.0f degrees: %d slabs and strips, both ends within %.2f units of their own spots (left where they were kept, %.0f off)" % [RealThrow.TURN_DEG, n, after, before])
	sk.tick += 10      # every block has settled
	var view := VfxSkidView.new()
	get_root().add_child(view)
	_carry_rows(S, sk, view, func(v): return (v.slabs.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX], func():
		var v := VfxSkidView.new()
		get_root().add_child(v)
		return v)
	SimCore.dispose(S)


## While the line turns, the kept shapes are turned with it and the ground is not read; once it stops they are read again, a few a frame.
func _carry_rows(S: SimState, held, view, mesh_of: Callable, fresh_view: Callable) -> void:
	var reads := {"n": 0}
	view.ground_over = func(_x, _z):
		reads.n += 1
		return 0.0
	if not _slabs(held.pieces, "carry_rows"):
		return
	var cam: float = held.pieces[0].x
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
	fresh.ground_over = func(_x, _z): return 0.0
	fresh.update(held, S, cam, 100000.0)
	var a: PackedVector3Array = mesh_of.call(view)
	var b: PackedVector3Array = mesh_of.call(fresh)
	for k in range(mini(a.size(), b.size())):
		worst = maxf(worst, a[k].distance_to(b[k]))
	_check(made > 0 and during == 0 and a.size() == b.size() and a.size() > 0 and worst < 1.0, "as the line starts to turn nothing reads the ground (%d reads, %d to make them), and each shape carried round is where a fresh one would be (%d points, %.2f units off at most)" % [during, made, a.size(), worst])
	var each: int = 0
	var in_turn: int = 0
	var front: int = held.pieces.filter(func(p): return p.z > 0.0).size()
	for turn in range(40):      # a long swing: only what stands in front of the line is made again, each in its turn
		S.tick += 1
		RealThrow.turn(S)
		held.keep(S)
		view.update(held, S, held.pieces[0].x, 100000.0)
		each = maxi(each, int(view.made_again))
		in_turn += int(view.made_again)
		front = maxi(front, held.pieces.filter(func(p): return p.z > 0.0).size())
	_check(each <= view.AGAIN_PER_FRAME and (in_turn > 0) == (front > 0), "through a long turn at most %d blocks in front of the line are made again in a frame (%d in 40 frames, %d in front at most)" % [each, in_turn, front])
	cam = held.pieces[0].x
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


## With no slabs the rows would index an empty list: say so in red instead. The count is printed either way.
func _slabs(list: Array, where: String) -> bool:
	print("  slabs for %s: %d" % [where, list.size()])
	if list.is_empty():
		_check(false, "saw nothing: 0 slabs for %s" % where)
		return false
	return true
