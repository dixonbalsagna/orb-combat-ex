class_name SimFighter
## Fighter simulation: the twin of fighter.js (tierUp, impact, stepLaunched, stepRush, stepFighter).

## D1b: the meters' numbers (regen, decay) are f.md and the power ladder's are f.ld (data/fighters/<id>/meters.json and
## ladder.json).
## Water holds a launched fighter up (S3a gap fix): under water the launch's gravity is cancelled (neutral buoyancy), so
## the drag brings it below the free speed within about a second instead of holding it at a 430 u/s sink to the seabed.
const WATER_BUOY: float = 1000.0
const DROP_GRAV: float = 1000.0   # a dropped fighter's fall, units a second squared (a flight's own gravity)


## The floor f stands on at (x, z): the ground, or with the floor of a lake or the sea on (data/biomes/water.json floor) the surface less his feet (WorldWater.floorAt; docs/world/lake-floor.md). Never while he is dropped,
## and never while the water has him under after a drop (SimDir.waterUnder): the floor does not snap a body up, it applies once the surfacing ends (Game Design rulings 2026-10-30 row 3).
## A body below it rises toward it at most WorldWater.riseMax a tick (wade.below over the surfacing's riseTicks: 7.5), from `from` (the height his tick began at, his own when not given), whatever he presses: a drop's end or
## a get-up in water 37.5 to 75 deep lifts him over ticks, not in one (rulings 2026-10-30 row 9). His height is the state; nothing is kept.
## xo, zo: the place his tick began at (NAN: where he stands, f.x and f.z, which is today's rule bit for bit). The ease above is for the floor that changes in time at his own place (a fill window rising, a wave, a surfacing); a floor that
## only climbs along his path is continuous in space and needs none. So the rise is riseMax plus all the floor's climb between where he was and where he is: the floor at (x, z) less the floor at (xo, zo), when it climbs
## (docs/world/floor-rise-dash.md). At a dash's speed (25 to 83 units a tick) a floor under his next place can stand 12 above his old height: without the climb he sat 2.26 units inside it for a tick or two.
static func floorFor(S: SimState, f, x: float, z: float, from: float = NAN, xo: float = NAN, zo: float = NAN) -> float:
	var g: float = WorldTerrain.groundY(S, x, z)
	if WorldFill.floorOn() and f.state != "dropped" and f.state != "launched" and not SimDir.waterUnder(f):
		var fl: float = WorldWater.floorAt(S, x, z)
		var y0: float = f.y if is_nan(from) else from
		if y0 >= fl:
			return fl
		var climb: float = 0.0
		if not is_nan(xo):
			climb = maxf(0.0, fl - WorldWater.floorAt(S, xo, z if is_nan(zo) else zo))
		return maxf(g, minf(fl, y0 + WorldWater.riseMax(SimDir.waterRiseTicks()) + climb))
	return g


static func tierUp(S: SimState, f) -> void:
	S.world.maxTier = maxf(S.world.maxTier, f.tier)
	SimMood.onForm(S, f)   # a form step may raise the act, and it adds the mood's form impulse
	SimFx.banner(S, f.name + " POWERS UP  TIER " + SimMathx.jstr(f.tier), f.aura, 1.4, SimFx.slotOf(S, f))
	var g: float = WorldTerrain.groundY(S, f.x, f.z)   # at his depth (the plane's when depth is off)
	SimFx.ring(S, f.x, f.y + 34.0, 1300.0, f.aura, 0.8, 20.0, f.z, SimFx.slotOf(S, f))
	SimFx.spark(S, f.x, f.y + 34.0, 20, f.aura, 700.0, f.z, SimFx.slotOf(S, f))
	SimFx.shake(S, 14.0, f.x, f.z)
	if f.y < g + 140.0:
		WorldCrater.dig(S, f.x, WorldCrater.powerupEnergy(f.tier), f, "powerup")
		WorldStructures.damageArea(S, f.x, f.y, (f.ld.areaR + f.tier * f.ld.areaRPerTier) * SimConst.WS, f.ld.areaDmg + f.tier * f.ld.areaDmgPerTier, f)
		SimFx.debris(S, f.x, g + 10.0, 10, "#6d6a66", 600.0, f.z)
		SimFx.dust(S, f.x, g, 5, "", f.z)
	SimFx.tierUp(S, f, f.y < g + 140.0)
	SimEvents.feed(S, f.name + " reaches tier " + SimMathx.jstr(f.tier), "Ground-level power-up scarred the terrain." if f.y < g + 140.0 else "Airborne power-up, no ground damage.")


## A launched fighter meets the ground. sp is the actual speed; the damage and the energy use the unboosted speed (the
## horizontal traversal factor of the launch is divided out). A near-vertical slam digs one crater and stays down; anything
## shallower is a knockback slide (world/slide.gd), with at most one small hop first at very high energy. Nothing bounces
## more than once on ground, so a launch leaves at most one crater.
static func impact(S: SimState, f, g: float, sp: float) -> void:
	var by = f.launchBy if f.launchBy != null else SimRoster.opp(S, f)
	var tier: float = by.tier
	var WS: float = SimConst.WS
	var spN: float = SimDetMath.hypot(f.vx / f.launchT, f.vy)
	var vert: float = absf(f.vy) / SimMathx.jmax(sp, 0.000001)
	var sea: bool = WorldTerrain.seaAt(S, f.x)
	f.y = g
	if spN > WorldSlide.MIN_IMPACT:
		var r: float = (28.0 + spN * 0.05 + tier * 12.0) * WS
		var E: float = WorldCrater.impactEnergy(spN, tier)
		var slam: bool = sea or vert >= WorldSlide.SLAM_VERT
		# A very hard slam makes its mark on the first contact and then hops once; the hop's landing digs nothing more (the
		# hard hit makes the crater, never the lighter one after it). A slide never hops: it starts at the first contact.
		var hop: bool = slam and not sea and spN >= WorldSlide.HOP_SPEED and not f.hopped
		if slam and not f.hopped:
			WorldCrater.dig(S, f.x, E, by, "impact", f.vx / f.launchT / SimMathx.jmax(spN, 0.000001), vert, f.launchSpecial)
		if sea:
			SimFx.splash(S, f.x, g + 10.0, 14, f.z)
		else:
			SimFx.debris(S, f.x, g + 8.0, 12, "#6d6a66", 500.0, f.z)
			SimFx.dust(S, f.x, g, 4, "", f.z)
		SimFx.ring(S, f.x, g + 10.0, 700.0 + spN * 0.2, "#ffffff", 0.45, 10.0, f.z)
		var slideStart: bool = not slam
		var touch: float = WorldSlide.TOUCH_AREA if slideStart else 1.0
		WorldStructures.bodyArea(S, f.x, g + 5.0, r * 1.7, spN * (0.22 + 0.12 * tier) * touch, by, 0.0, f.z)
		SimFx.shake(S, SimMathx.jmin(30.0, spN * 0.01), f.x, f.z)
		SimClock.hold(S, 0.06, f, by)
		SimDamage.hurt(S, f, spN * 0.018 * (WorldSlide.TOUCH_DMG if slideStart else 1.0), by)
		if hop:
			f.hopped = true
			f.vy = absf(f.vy) * WorldSlide.HOP_LIFT
			return
		if slideStart:
			WorldSlide.begin(S, f, by, spN, E)
			return
	f.state = "down"
	f.stateT = 0.0
	f.vx = 0.0
	f.vy = 0.0
	f.bounces = 0.0
	f.launchBy = null
	f.launchT = 1.0
	f.launchSpecial = false
	f.launchPower = 1.0
	f.hopped = false
	WorldBrunt.endFlight(S, f)


## Launched flight: gravity, air drag, water (with the skip), the aimed building (B2), the ground (slam or slide) and the
## ceiling. A fighter that is sliding is handled by WorldSlide.step.
static func stepLaunched(S: SimState, f, dt: float) -> void:
	if SimDir.arcStep(S, f, dt):
		return   # one authored curve (docs/world/ring-any-angle/meteor-arc.md): this law bleeds his carry
	if S.flightOn:
		dt = SimFlight.pace(S, f, dt)   # the launch's curve: his first leg is paced along its path (sim/core/flight.gd)
	f.stateT += dt
	WorldBrunt.stepZ(S, f, dt)
	if S.contactOn:   # ground contact (world/contact.gd): leave, land, bounce, skid, tumble
		WorldContact.stepFighter(S, f, dt)
		return
	if f.slide > 0.0:
		WorldSlide.step(S, f, dt)
		return
	f.vy -= 1000.0 * dt
	f.vx *= SimDetMath.pow(0.55, dt)
	var ox: float = f.x
	var oy: float = f.y
	f.x = SimWrap.wrap(f.x + f.vx * dt)
	f.y += f.vy * dt
	spin(S, f, dt, SPIN_AIR)
	var wsurf: float = WorldWater.surfaceAt(S, f.x)
	var inW: bool = f.y < wsurf
	if inW and not f.wet:
		f.wet = true
		SimFx.splash(S, f.x, wsurf, 12, f.z)
		SimFx.ring(S, f.x, wsurf, 500.0, "#bfe6ff", 0.5, 10.0, f.z)
		var wsp: float = SimDetMath.hypot(f.vx, f.vy)
		# A fast, shallow entry skips off the surface like a stone; a steep or slow one goes in and is slowed as before.
		if f.vy < 0.0 and wsp > WorldWater.SKIM_MIN_SPEED and -f.vy < absf(f.vx) * WorldWater.SKIM_MAX_TAN and f.bounces < WorldWater.SKIM_MAX:
			f.bounces += 1.0
			f.y = wsurf
			f.vy = -f.vy * WorldWater.SKIM_LIFT
			f.vx *= WorldWater.SKIM_KEEP
			f.wet = false
			inW = false
			SimFx.splash(S, f.x, wsurf, 8, f.z)
			SimFx.skim(S, f.x, wsurf, wsp, int(f.bounces), f.z)
	if not inW and f.wet and f.y > wsurf:
		f.wet = false
	if inW:
		f.vy += WATER_BUOY * dt
		f.vx *= SimDetMath.pow(0.05, dt)
		f.vy *= SimDetMath.pow(0.1, dt)
		if SimDetMath.hypot(f.vx, f.vy) < 200.0 and f.stateT > SimForms.recoverAfter(S, f, 0.3):   # (forms: sooner by his steps)
			f.state = "free"
			spin(S, f, dt, SPIN_STOP)
			f.launchT = 1.0
			f.launchPower = 1.0   # the flight is over: no launcher's power carried
			WorldBrunt.endFlight(S, f)
			return
	var hitNow: bool = WorldBrunt.checkHit(S, f, ox, oy)   # B2: only the building the launch is aimed at can be hit
	var g: float = WorldTerrain.groundY(S, f.x)
	if f.y <= g and not (hitNow and f.aimB >= 0):   # a chain link gets its next tick first (chainPlan's order)
		impact(S, f, g, SimDetMath.hypot(f.vx, f.vy))
	if f.y > SimConst.CEILING:
		f.y = SimConst.CEILING
		f.vy = SimMathx.jmin(f.vy, 0.0)


## A drop (melee-press-feel.md section 2c, the zip's knock-down): f falls from where he is and is out of control for
## ticks live ticks, as in a tumble. It is not a launch: he has no launcher and no ground-contact journey, and reaching the
## ground hurts nothing, wears nothing, digs nothing and scores nothing. His rush, if he has one, ends here. vx and vy are
## the speed he starts with (none: he falls straight down). When the ticks run out he is free where he is, in the air or
## on the ground. The director may end it sooner (a tech): dropEnd. Returns false, and does nothing, for a fighter who is
## launched, down or already dropped, or after a KO. For the view he is airborne as a launched fighter is: stateT counts
## up from 0, vx and vy are his speed, and his spin is 0 (his rot eases out as a free fighter's does).
static func drop(S: SimState, f, ticks: int, vx: float = 0.0, vy: float = 0.0, vz: float = 0.0) -> bool:
	if ticks <= 0 or S.game.ko != null or f.state == "launched" or f.state == "down" or f.state == "dropped":
		return false
	f.rush = null
	f.state = "dropped"
	f.dropT = ticks
	f.stateT = 0.0
	f.spin = 0.0
	f.vx = vx
	f.vy = vy
	if S.depthOn:   # a drop's depth part is one motion: the cap does not hold it
		f.vz = 0.0
		f.vzX = vz
	SimFx.dropStart(S, f, ticks)
	return true


## End f's drop now. how is the word on the drop_end event: "end" when its ticks ran out, or the caller's (a tech).
static func dropEnd(S: SimState, f, how: String = "end") -> void:
	if f.state != "dropped":
		return
	f.state = "free"
	f.dropT = 0
	f.vx = 0.0
	f.vy = 0.0
	f.vz = 0.0
	f.vzX = 0.0
	SimFx.dropEnd(S, f, how)


## Where f's rush puts him at u, from 0 (where it began) to 1 (its target): [x, y]. It is the straight line to the target
## as the target is now, plus the bow: Rush.arc x 4u(1 - u), square to that line, on the mover's left for an arc above 0
## (up when he travels toward +x, down toward -x). A bowed path is held by the ground and the ceiling. The step of a bowed
## rush is this function, so a view that wants the path's direction takes rushAt(u + a little) - rushAt(u) and cannot
## disagree with the sim. A straight rush steps as it always did (toward its target by the time left); that is the same
## line while the target stands still. Before the rush's first step it begins where he is. With no rush it is where he
## is. Read-only. (An array of two float64, not a Vector2: Godot's Vector2 is 32-bit.)
static func rushAt(S: SimState, f, u: float) -> PackedFloat64Array:
	var r = f.rush
	if r == null:
		return PackedFloat64Array([f.x, f.y])
	if r.loop != 0:
		return _loopAt(S, f, r, u)
	var tx: float = r.tgt.x + r.off if r.tgt != null else r.px
	var ty: float = r.tgt.y if r.tgt != null else r.py
	var sx: float = r.x0 if r.dur > 0.0 else f.x
	var sy: float = r.y0 if r.dur > 0.0 else f.y
	var uu: float = SimMathx.jclamp(u, 0.0, 1.0)
	var bx: float = SimWrap.sdx(sx, tx)
	var by: float = ty - sy
	var x: float = sx + bx * uu
	var y: float = sy + by * uu
	if r.arc != 0.0:
		var bl: float = SimDetMath.hypot(bx, by)
		var bow: float = r.arc * 4.0 * uu * (1.0 - uu)
		if bl > 0.0:
			x += -by / bl * bow
			y += bx / bl * bow
		else:
			y += bow
		x = SimWrap.wrap(x)
		y = SimMathx.jclamp(y, floorFor(S, f, x, f.z), SimConst.CEILING)
	return PackedFloat64Array([SimWrap.wrap(x), y])


## A loop's place at u, from 0 (where it began) to 1 (the circle's far side), round its target as he is now. The way in is
## straight, from where it began to the circle's near side at its centre's height; the rest is half the circle, over (loop 1)
## or under, at an even speed along the whole path. Held by the ground and the ceiling, so a loop under a fighter on the ground
## is a low sweep round him.
static var loopBlind: bool = false   # tests only: a loop with no half circle, straight through him (loop_check's negative control)


static func _loopAt(S: SimState, f, r, u: float) -> PackedFloat64Array:
	var uu: float = SimMathx.jclamp(u, 0.0, 1.0)
	if loopBlind:
		var bx: float = r.x0 if r.dur > 0.0 else f.x
		var by: float = r.y0 if r.dur > 0.0 else f.y
		var fx: float = r.tgt.x - r.ls * r.lr
		return PackedFloat64Array([SimWrap.wrap(bx + SimWrap.sdx(bx, fx) * uu), by + (r.tgt.y + r.lm - by) * uu])
	var cx: float = r.tgt.x
	var cy: float = r.tgt.y + r.lm
	var x: float
	var y: float
	if uu < r.lu:
		var sx: float = r.x0 if r.dur > 0.0 else f.x
		var sy: float = r.y0 if r.dur > 0.0 else f.y
		var ex: float = cx + r.ls * r.lr
		var k: float = uu / r.lu
		x = sx + SimWrap.sdx(sx, ex) * k
		y = sy + (cy - sy) * k
	else:
		var th: float = SimMathx.PI * (uu - r.lu) / maxf(1.0e-9, 1.0 - r.lu)
		x = cx + r.ls * r.lr * SimDetMath.cos(th)
		y = cy + float(r.loop) * r.lr * SimDetMath.sin(th)
	x = SimWrap.wrap(x)
	y = SimMathx.jclamp(y, floorFor(S, f, x, f.z), SimConst.CEILING)
	return PackedFloat64Array([x, y])


## The flight strike's arc (Game Design, docs/design/playable-build.md): f makes a loop round tgt, over (over true) or under,
## and ends at its far side, behind him. The circle's top (or bottom) is top over tgt's feet and its centre mid over them, so
## its radius is top - mid; it ends at mid. It follows tgt as he moves, as a fighter rush does. ticks is the whole path's,
## raised to Legal's floor (RL-076): at least minTicks, and the path's length now over maxStep a tick. Returns the ticks it
## takes; the director makes the blow at loopApex. Nothing in the sim asks for one until a director does.
static func loopRush(S: SimState, f, tgt, over: bool, top: float, mid: float, ticks: int, minTicks: int, maxStep: float) -> int:
	var r := SimState.Rush.new()
	r.tgt = tgt
	r.loop = 1 if over else -1
	r.lr = maxf(1.0, top - mid)
	r.lm = mid
	var dx: float = SimWrap.sdx(tgt.x, f.x)
	r.ls = 1.0 if dx > 0.0 or (dx == 0.0 and f.face < 0.0) else -1.0   # from his side, or the way the mover faces when on top of him
	var ex: float = SimWrap.sdx(f.x, SimWrap.wrap(tgt.x + r.ls * r.lr))
	var ey: float = tgt.y + mid - f.y
	var way: float = SimDetMath.hypot(ex, ey)
	var round_: float = SimMathx.PI * r.lr
	r.lu = way / (way + round_)
	var n: int = maxi(ticks, maxi(minTicks, int(ceil((way + round_) / maxf(maxStep, 1.0)))))
	r.x0 = f.x
	r.y0 = f.y
	r.dur = float(n) * SimConst.DT
	r.ly = f.y
	r.end = S.T + r.dur + 0.5 * SimConst.DT   # the nth step from now ends it, whichever stage of a tick it's made in
	r.pz = f.z
	f.rush = r
	return n


## When f's loop is at its top (or bottom), on his fight's clock: where the arc's blow lands. -1 with no loop.
static func loopApex(f) -> float:
	var r = f.rush
	if r == null or r.loop == 0:
		return -1.0
	return r.end - 0.5 * SimConst.DT - r.dur + r.dur * (r.lu + (1.0 - r.lu) * 0.5)


## How far along his rush f is now, from 0 to 1: after a tick's step it is where that step put him, so rushAt(S, f,
## rushU(S, f)) is his place on a bowed rush. 0 for a rush that has not taken a step; 1 with no rush.
static func rushU(S: SimState, f) -> float:
	var r = f.rush
	if r == null:
		return 1.0
	if r.dur <= 0.0:
		return 0.0
	if r.loop != 0:   # a loop's own clock: its end is half a tick past its last step
		return SimMathx.jclamp(1.0 - (r.end - S.T - 0.5 * SimConst.DT) / r.dur, 0.0, 1.0)
	return SimMathx.jclamp(1.0 - (r.end - S.T - SimConst.DT) / r.dur, 0.0, 1.0)


const OVER_CLEAR: float = 37.5   # how far over a roof the way goes (half a body height)


## The way over (walls "rushOver", data/combat/depth.json; ADR 0015). The houses between him and where he is going are read each
## tick, and he goes along the taut line over their roofs by the share k of its length: never held at a face, never put back, there
## on the rush's own tick, every tick the same size. Where nothing is in the way the line is straight. Returns [x, y].
static func _overWay(S: SimState, f, tx: float, ty: float, k: float) -> PackedFloat64Array:
	var way: float = 1.0 if SimWrap.sdx(f.x, tx) >= 0.0 else -1.0
	var len_: float = absf(SimWrap.sdx(f.x, tx))
	var pts: Array = []   # [how far along, height] of each roof's two edges
	for bi in WorldStructures.along(S, f.x, tx, SimDepth.rx):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, f.z, SimDepth.rx, SimDepth.rz):
			continue
		var sa: float = SimWrap.sdx(f.x, b.x + SimBox.lo) * way
		var sb: float = SimWrap.sdx(f.x, b.x + SimBox.hi) * way
		var near_: float = minf(sa, sb)
		var far_: float = maxf(sa, sb)
		if far_ <= 0.0 or near_ >= len_:
			continue
		var roof: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		if near_ <= 0.0 and f.y < roof - SimDepth.SKIN:
			continue   # he is inside it already (he began there)
		pts.append([maxf(near_, 0.0), roof + OVER_CLEAR])
		pts.append([minf(far_, len_), roof + OVER_CLEAR])
	var path: Array = [[0.0, f.y]]
	var cs: float = 0.0
	var cy: float = f.y
	for p in pts:   # a roof's edge right over him: up first
		if p[0] <= 1.0 and p[1] > cy:
			cy = p[1]
	if cy > f.y:
		path.append([0.0, cy])
	while cs < len_ - 1.0:   # the next corner is the one seen steepest from here; each is further along than the last
		var bs: float = len_
		var by: float = ty
		var best: float = (ty - cy) / (len_ - cs)
		for p in pts:
			if p[0] > cs + 1.0:
				var m: float = (p[1] - cy) / (p[0] - cs)
				if m > best:
					best = m
					bs = p[0]
					by = p[1]
		cs = bs
		cy = by
		path.append([cs, cy])
	if cy != ty:
		path.append([len_, ty])
	var total: float = 0.0
	for i in range(1, path.size()):
		total += SimDetMath.hypot(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1])
	var go: float = total * k
	for i in range(1, path.size()):
		var seg: float = SimDetMath.hypot(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1])
		if go <= seg or i == path.size() - 1:
			var u: float = clampf(go / seg, 0.0, 1.0) if seg > 0.0 else 1.0
			return PackedFloat64Array([SimWrap.wrap(f.x + way * (path[i - 1][0] + (path[i][0] - path[i - 1][0]) * u)), path[i - 1][1] + (path[i][1] - path[i - 1][1]) * u])
		go -= seg
	return PackedFloat64Array([tx, ty])


static func stepRush(S: SimState, f, dt: float) -> void:
	var r = f.rush
	if r == null:
		return
	var xs0: float = f.x   # where the tick found him: the floor's climb to where this step puts him is not eased (floorFor's xo, zo)
	var zs0: float = f.z
	var ys0: float = f.y   # ... and his height: on a field world the floor may hold him above the rush's own height (Rush.ly), and then he drops no faster than its own step
	var tx: float = r.tgt.x + r.off if r.tgt != null else r.px
	var ty: float = r.tgt.y if r.tgt != null else r.py
	var rem: float = r.end - S.T
	var tz: float = (r.tgt.z + r.offZ) if r.tgt != null else r.pz   # L2: the rush's depth (used only when S.depthOn); offZ puts him a little to one side of his target
	if r.loop != 0 and rem <= dt:   # a loop ends at the circle's far side
		var fin: PackedFloat64Array = _loopAt(S, f, r, 1.0)
		tx = fin[0]
		ty = fin[1]
	if rem <= dt:
		f.x = SimWrap.wrap(tx)
		f.y = SimMathx.jmax(ty, floorFor(S, f, tx, 0.0, NAN, xs0, 0.0))
		if S.depthOn:
			f.z = clampf(tz, SimDepth.zBack, SimDepth.zFront)
			f.zT = f.z   # he stays where the rush took him
			f.vz = 0.0
			f.vzX = 0.0
			f.y = SimMathx.jmax(ty, floorFor(S, f, tx, f.z, NAN, xs0, zs0))   # on the ground at his depth
		if S.frame != null and r.dur > 0.0 and ys0 > r.ly:   # held up by the floor: no faster down than the rush's own last step, so he may end above its end
			f.y = maxf(f.y, ys0 - SimDetMath.hypot(SimWrap.sdx(xs0, tx), ty - r.ly))
		f.rush = null
		f.vx = 0.0
		f.vy = 0.0
		return
	var k: float = dt / rem
	SimFx.afterimage(S, f, 0.16)
	if r.dur <= 0.0:   # the rush's first step: where it began and how long it had (rushAt reads them)
		r.x0 = f.x
		r.y0 = f.y
		r.dur = rem
		r.ly = f.y
	var ly0: float = r.ly
	if r.loop != 0:
		# A loop (Rush.loop): its n steps each go 1/n of its path, worked out from its start (rushAt), so nothing drifts and
		# it arrives on its nth step (its end is half a tick past it).
		var lp: PackedFloat64Array = rushAt(S, f, 1.0 - (rem - 0.5 * dt) / r.dur)
		f.x = lp[0]
		f.y = lp[1]
		r.ly = f.y
	elif r.arc != 0.0:
		# A bowed rush (Rush.arc): each step is worked out from the rush's start (rushAt), so nothing drifts, and it
		# arrives with the straight rush, on the same tick.
		var at: PackedFloat64Array = rushAt(S, f, 1.0 - (rem - dt) / r.dur)
		f.x = at[0]
		f.y = at[1]
		r.ly = f.y
	elif r.over:   # a house may be in the way (walls "rushOver"): along the taut line over the roofs, the same share of it
		var ov: PackedFloat64Array = _overWay(S, f, tx, ty, k)
		f.x = ov[0]
		f.y = ov[1]
		r.ly = f.y
	else:
		f.x = SimWrap.wrap(f.x + SimWrap.sdx(f.x, tx) * k)
		f.y += (ty - f.y) * k
		r.ly += (ty - r.ly) * k
	if S.depthOn:
		f.z = clampf(f.z + (tz - f.z) * k, SimDepth.zBack, SimDepth.zFront)
	if S.frame != null:   # a field world: a rush's line rides up over what's between (its ground is rougher than a ring's, and pads stand proud): 107 fighter ticks under the ground against gen 2's 14, up to 150 units. No other world changes
		f.y = maxf(f.y, floorFor(S, f, f.x, f.z if S.depthOn else 0.0, NAN, xs0, zs0 if S.depthOn else 0.0))
		if ys0 > ly0:   # the floor held him above the rush's own height: past a ridge's edge he comes down no faster than its own step, not the whole gap in a tick
			f.y = maxf(f.y, ys0 - SimDetMath.hypot(SimWrap.sdx(xs0, f.x), r.ly - ly0))   # (window 9's G3, run 598: 539 units down in a tick)


## A fighter's depth, only when S.depthOn (docs/architecture/depth-core.md). No stick steers it.
##   a flight      World's waypoint moves z (WorldBrunt.stepZ), and he stays where it leaves him
##   a rush        homes in depth (stepRush), and he stays where it takes him
##   otherwise     the director's velocity moves him: vz, held to the cap (depth.json maxBhPerSec), and vzX, which the cap
##                 does not hold. The branches of stepFighter damp both as they damp vx.
##   a free fighter also eases to his home depth zT, at the cap at most. The director moves the home; a velocity carries
##                 it along, so a shove leaves him where it sent him. A locked fighter has no home of his own.
## The band (World's lane table: SimDepth.zBack to zFront) holds him and his home. The buildings are contact()'s.
static func stepDepth(S: SimState, f, dt: float) -> void:
	if f.state == "launched" or f.state == "juggled":   # (a juggle's arc moves z itself)
		f.z = clampf(f.z, SimDepth.zBack, SimDepth.zFront)
		f.zT = f.z
		f.vz = 0.0
		f.vzX = 0.0
		return
	if f.rush != null:
		f.zT = f.z
		return
	if f.state == "down":
		f.vz = 0.0
		f.vzX = 0.0
	var step: float = (clampf(f.vz, -SimDepth.cap, SimDepth.cap) + f.vzX) * dt
	f.z += step
	if f.state == "locked":
		f.zT = f.z
	else:
		f.zT = clampf(f.zT + step, SimDepth.zBack, SimDepth.zFront)
		var d: float = f.zT - f.z
		if d != 0.0:
			var m: float = SimDepth.cap * dt
			f.z += clampf(d, -m, m)
	if f.z > SimDepth.zFront:
		f.z = SimDepth.zFront
		f.vz = minf(f.vz, 0.0)
		f.vzX = minf(f.vzX, 0.0)
	elif f.z < SimDepth.zBack:
		f.z = SimDepth.zBack
		f.vz = maxf(f.vz, 0.0)
		f.vzX = maxf(f.vzX, 0.0)
	if f.state == "locked":
		f.zT = f.z


## The contact rule for a fighter outside a flight, only when S.depthOn (Game Design, docs/design/depth.md section 2: a
## face stops the part of the motion that runs into it, and the rest slides on). His step this tick, from (x0, y0, z0)
## to where he now is, is swept against the standing buildings along it (World's sweep). At a face he is put there, the
## part of his velocity into it ends, and the rest of the step is swept again: three times at most, once an axis, so a
## corner stops him. In a street the depth part stops at a block's face and the part along the street goes on; at a
## crossing nothing is met; in an avenue the part along the street stops at a block's end and he slides down the avenue;
## on a roof he stands. A wreck is not a standing building. A body that starts inside one is put out by its nearest face.
## His centre keeps SimDepth.rx and rz (the body's half extents, and the data's margin at least) from a face. In a street
## lane, where World builds nothing, no sweep is made, while the line is the first frame's: once a swing has turned it, a
## turned building's drawn footprint can lie over a lane (the lanes are depth bands of the line; the towns turn with the
## planet), so the sweep runs there as anywhere (SimBox.lineTurned; World's BOXTURNWORLD walks, 2026-12-01).
static func contact(S: SimState, f, x0: float, y0: float, z0: float) -> void:
	if SimDepth.clearStreet(z0, f.z) and not SimBox.lineTurned(S):
		return
	var rx: float = SimDepth.rx
	var ry: float = SimDepth.ry
	var rz: float = SimDepth.rz
	var list: Array = WorldStructures.along(S, x0, f.x, rx)
	if list.is_empty():
		return
	list = _dashPass(S, f, list, x0, y0, z0, false)
	if list.is_empty():
		return
	var px: float = x0
	var py: float = y0
	var pz: float = z0
	var tx: float = f.x
	var ty: float = f.y
	var tz: float = f.z
	var clear: bool = false
	var hitZ: bool = false
	for pass_ in range(3):
		var h: Dictionary = WorldStructures.sweep(S, list, px, py, pz, tx, ty, tz, rx, ry, rz)   # the sweep's point is his feet, as f.y is
		if not h.hit:
			clear = true
			break
		var b = S.buildings[h.b]
		px = h.x
		py = h.y
		pz = h.z
		if h.face != "top" and h.face != "bottom" and not SimBox.square(b):
			# A turned footprint (SimBox): out through the face the sweep met, along its normal; the rest of the step and his velocity lose
			# only their part into it, so he slides along a slanted wall. The sweep names the face by the box's own axis (k, sg); one
			# that doesn't says it as a square box's (an end on x, a front or back on z).
			var kk: int = int(h.get("k", 0 if h.face == "end" else 1))
			var sgn: float = float(h.get("sg", h.nx if h.face == "end" else h.nz))
			SimBox.pushOut(b, kk, sgn, px, pz, rx, rz, SimDepth.SKIN)
			px = SimBox.x
			pz = SimBox.z
			SimBox.normal(b, kk, sgn)
			var nnx: float = SimBox.nx
			var nnz: float = SimBox.nz
			var rx_: float = SimWrap.sdx(px, tx)
			var rz_: float = tz - pz
			var rn: float = rx_ * nnx + rz_ * nnz
			if rn < 0.0:
				rx_ -= rn * nnx
				rz_ -= rn * nnz
			tx = SimWrap.wrap(px + rx_)
			tz = pz + rz_
			var vn: float = f.vx * nnx + f.vz * nnz
			if vn < 0.0:
				f.vx -= vn * nnx
				f.vz -= vn * nnz
			if f.vzX * nnz < 0.0:
				f.vzX = 0.0
			if absf(nnz) > 1.0e-9:
				hitZ = true
		elif h.face == "end":
			px = SimWrap.wrap(b.x + h.nx * (b.w * 0.5 + rx + SimDepth.SKIN))
			tx = px
			if f.vx * h.nx < 0.0:
				f.vx = 0.0
		elif h.face == "front" or h.face == "back":
			pz = b.z + h.nz * (b.d * 0.5 + rz + SimDepth.SKIN)
			tz = pz
			hitZ = true
			if f.vz * h.nz < 0.0:
				f.vz = 0.0
			if f.vzX * h.nz < 0.0:
				f.vzX = 0.0
		elif h.face == "top":
			py = WorldStructures.baseY(S, b) + WorldStructures.curH(b) + SimDepth.SKIN
			ty = py
			if f.vy < 0.0:
				f.vy = 0.0
		else:   # the underside: a building stands on the ground, so nothing comes up into it; he stays where they met
			tx = px
			ty = py
			tz = pz
	if not clear:
		tx = px
		ty = py
		tz = pz
	f.x = tx
	f.y = ty
	f.z = tz
	if hitZ or f.state == "locked":
		f.zT = f.z   # a face stopped him in depth: his home is where he is until the director moves it


## The walls (ADR 0015; Game Design's rulings-2026-12-19.md section 1), only when S.wallsOn with depth off: depth.md section 2's
## contact at the line's own depth (f.z, 0 with depth off). A building across the line is a wall; one beside it isn't met. His
## step this tick, from (x0, y0) to where he now is, is swept against the standing buildings along it (World's sweep). At a
## side face (an end, or a turned footprint's side where the line meets it) the part of his step along the line stops there,
## and the part up or down goes on, so he slides up or down the wall and over it by flying up; on a roof he stands; the
## underside holds him where they met. Three passes at most. His velocity loses only its part into the face. A building he
## starts inside is no wall to him: he walks or flies through it any way, and it is a wall again once he is clear; wayOut
## (below) sees that nobody stays in one. Depth never moves here. His own movement never breaks a building. True when it
## moved him: where it meets nothing, it leaves him to the bit as he was.
static var wallsBlind: int = 0   # tests only (walls_check --negative-control): 1, the line contact meets nothing


static func contactLine(S: SimState, f, x0: float, y0: float) -> bool:
	if wallsBlind == 1:
		return false
	var rx: float = SimDepth.rx
	var ry: float = SimDepth.ry
	var rz: float = SimDepth.rz
	var list: Array = WorldStructures.along(S, x0, f.x, rx)
	if list.is_empty():
		wallsForget(f)
		return false
	list = _dashPass(S, f, list, x0, y0, f.z, true)
	if list.is_empty():
		return false
	var z: float = f.z
	var px: float = x0
	var py: float = y0
	var tx: float = f.x
	var ty: float = f.y
	var clear: bool = false
	for pass_ in range(3):
		var h: Dictionary = WorldStructures.sweep(S, list, px, py, z, tx, ty, z, rx, ry, rz, true)   # the sweep's point is his feet, as f.y is; a building the pass starts inside is left out
		if not h.hit:
			clear = true
			break
		var b = S.buildings[h.b]
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b) + SimDepth.SKIN
		var dir: float = 1.0 if SimWrap.sdx(px, tx) >= 0.0 else -1.0   # this pass's way along the line
		px = h.x
		py = h.y
		if h.face == "top":
			py = top
			ty = py
			if f.vy < 0.0:
				f.vy = 0.0
		elif h.face == "bottom":   # the underside: a building stands on the ground, so nothing comes up into it; he stays where they met
			tx = px
			ty = py
		else:   # a side: the line stops at it, a skin short; the rest of the step goes on up or down
			px = SimWrap.wrap(px - dir * SimDepth.SKIN)
			tx = px
			if f.vx * dir > 0.0:
				f.vx = 0.0
	if not clear:
		tx = px
		ty = py
	var moved: bool = f.x != tx or f.y != ty
	f.x = tx
	f.y = ty
	return wayOut(S, f, x0, y0) or moved


## The way out of a building (ADR 0015; the EP's rule of 2026-12-25; data/combat/depth.json wayOut). A body inside one at
## the line may walk or fly out of it any way (contactLine). This is for a body that comes to inside one after a knock or a
## throw: stepFighter marks it (wallIn -1) while it is launched, down or juggled. A body put inside any other way (a spawn,
## an exchange's placement, a rush's end) keeps wallIn 0 and is put out on the same tick (DirWalls), as before. Once inside
## with its mark, wallIn is 1 and the live ticks it has been able to move: free or charging, not stunned, and no swing easing
## it out. For wayOut.afterTicks of them nothing more happens. After them, while
## he holds his way out (a side along the line, or up onto the roof) it is his own motion, never less than the walk-out's
## pace; he may turn back wayOut.turns times. Otherwise (no stick, a stick down, a turn too many, or a way that runs into
## another building or off an edge) he is walked the nearest open way at that pace. So nobody stays in a building, and a
## walk-out never takes a body through a second one or off an edge. Clear of every building, the count is forgotten.
## x0, y0: where the tick found him. True when it moved him.
static func wayOut(S: SimState, f, x0: float, y0: float) -> bool:
	if dashThrough(S, f):
		return false   # a passing dash is never walked out
	var z: float = f.z
	var near: Array = WorldStructures.near(S, f.x, SimDepth.rx + 400.0)
	if _lineIn(S, near, f.x, f.y, z) == null:
		wallsForget(f)
		return false
	if f.state != "free" and f.state != "charging":
		return false   # held in an exchange, or falling: the mark he has stays
	if f.wallIn == 0:
		return false   # not knocked or thrown in: a placement (a spawn, an exchange, a rush's end), which DirWalls puts out this tick
	if f.wallIn < 0:
		f.wallIn = 1   # he comes to inside one: the count starts
	if f.stunTicks > 0 or (S.hordeOn and f.hd != null and f.hd.kind != 0 and S.swing != null and S.swing.active):
		return false   # he can't move, or a swing is easing him out: the count waits
	f.wallIn += 1
	var late: bool = f.wallIn - 1 > SimDepth.outAfter
	var mx: float = f.input.mx
	var my: float = f.input.my
	var side: int = 1 if mx > SimDepth.outDead else (-1 if mx < -SimDepth.outDead else 0)
	var up: bool = my > SimDepth.outDead and my >= absf(mx)
	if side != 0:
		if late and f.wallSide != 0 and side != f.wallSide:
			f.wallTurns += 1
		f.wallSide = side
	if not late:
		return false
	near = WorldStructures.near(S, x0, SimDepth.rx + 400.0)
	var way: int = 0   # the way he is making for: -1 or 1 along the line, 0 up
	var held: bool = f.wallTurns <= SimDepth.outTurns and (up or (side != 0 and not is_nan(_sideOut(S, near, x0, y0, z, side))))
	if held:
		way = 0 if up else side
	else:   # the nearest open way
		var best: float = _roofOver(S, near, x0, y0, z) - y0
		for d in [-1, 1]:
			var ex: float = _sideOut(S, near, x0, y0, z, d)
			if not is_nan(ex) and absf(SimWrap.sdx(x0, ex)) < best:
				best = absf(SimWrap.sdx(x0, ex))
				way = d
		if way != 0:
			f.wallSide = way
	var pace: float = SimDepth.outSpeed
	var step: float = pace * SimConst.DT
	if way == 0:
		if f.y - y0 >= step:
			return false   # his own climb is as fast
		if not held:
			f.x = x0
			f.vx = 0.0
		f.y = y0 + step
		f.vy = maxf(f.vy, pace)
	else:
		if SimWrap.sdx(x0, f.x) * float(way) >= step:
			return false
		if not held:
			f.y = y0
			f.vy = 0.0
		f.x = SimWrap.wrap(x0 + float(way) * step)
		f.vx = float(way) * pace
	return true


## The turn up a wall (ADR 0015; the EP's rule of 2026-12-25; data/combat/depth.json wayOver; docs/architecture/walls.md),
## only with S.wayOverOn and depth off, for a body a player drives (the computer and the pack climb by their director's own
## steer). A flight or a dash that comes to a building's side is not stopped at it: its speed turns up the face, over the
## edge, and goes on level. A walk (feet within half a body of the floor, the dash not held) is
## left to contactLine, which stops it. It starts wayOver.leadTicks of travel before the face and comes round as the face
## nears, so nothing jerks; a low house is cleared short of its face, a tower is run up. The stick steers all the time: over
## 45 degrees below level runs him down to the foot (the one place a flight may end against a wall); away from the wall,
## a charge, a hit, a grab, a beam's hold or the building falling ends it where he is, with no speed kept. It only sets his
## velocity, before the step moves him: contactLine stays behind it, so nothing here can carry him through a face.
static var turnBlind: int = 0   # tests only (walls_check --negative-control): 1, nothing turns


static func wallTurn(S: SimState, f, i: SimIntent, held: float, pvx: float, pvy: float, dt: float) -> void:
	if turnBlind == 1 or S.depthOn:
		return
	if f.ai != null or (S.hordeOn and f.hd != null and f.hd.kind != 0):   # the computer's and the pack's climb is their director's
		if f.turnDir != 0:
			wallTurnForget(f)   # a seat the computer took over mid-climb
		return
	if held < 1.0:   # a beam's hold, or a charge in place, pins him
		wallTurnDrop(f)
		return
	var down: bool = i.my < -SimDepth.outDead and -i.my > absf(i.mx)   # steeper than 45 degrees below level
	if f.turnDir == 0 and not _turnStart(S, f, i, down, dt):
		return
	var dir: float = 1.0 if f.turnDir > 0 else -1.0
	var b = S.buildings[f.turnB]
	if not b.alive:   # it fell
		wallTurnDrop(f)
		return
	var need: float = _roof(S, b) - f.y
	var away: bool = i.mx * dir < -SimDepth.outDead
	if need <= 0.0:
		if down or away:   # over the roof there's no wall left: the stick has him, onto the roof or off the way he asks
			wallTurnForget(f)
		else:
			_turnLevel(S, f, i, dir, pvx, pvy, dt)
		return
	if away:
		wallTurnDrop(f)
		return
	var lead: float = maxf(f.turnV * float(SimDepth.overLead) * dt, SimDepth.rx)
	var face: Dictionary = _dashFace(S, f, dir, maxf(lead, 2.0 * SimDepth.BH), 0.0)
	if face.is_empty():   # no longer before him
		wallTurnForget(f)
		return
	f.turnB = int(face.b)
	var d: float = absf(SimWrap.sdx(f.x, float(face.x)))
	var s: float = clampf(1.0 - d / lead, 0.0, 1.0)   # how far round he has come: none a lead away, all of it at the face
	var v: float = maxf(maxf(f.turnV * (1.0 - (1.0 - SimDepth.overKeep) * s), SimDepth.overLeast), SimDetMath.hypot(f.vx, f.vy) * SimDepth.overKeep)
	# where he wants to go: from his stick's way (level with the stick at rest) round to straight up, or down
	var sx: float = maxf(i.mx * dir, 0.0)
	var sy: float = i.my if down else maxf(i.my, 0.0)
	if sx <= SimDepth.outDead and absf(sy) <= SimDepth.outDead:
		sx = 1.0
		sy = 0.0
	var sl: float = SimDetMath.hypot(sx, sy)
	var ax: float = sx / sl * (1.0 - s)
	var ay: float = sy / sl * (1.0 - s) + (-s if down else s)
	var al: float = SimDetMath.hypot(ax, ay)
	if al < 0.000001:
		ax = 0.0
		ay = -1.0 if down else 1.0
	else:
		ax /= al
		ay /= al
	var px: float = maxf(pvx * dir, 0.0)   # ... eased from the way he was going
	var pl: float = SimDetMath.hypot(px, pvy)
	if pl > 1.0:
		ax = px / pl + (ax - px / pl) * SimDepth.overEase
		ay = pvy / pl + (ay - pvy / pl) * SimDepth.overEase
		al = SimDetMath.hypot(ax, ay)
		if al > 0.000001:
			ax /= al
			ay /= al
	var vx: float = ax * v
	var vy: float = ay * v
	if down:
		var above: float = f.y - _turnUnder(S, f)
		if above <= 1.0:   # at the foot: he stands against it
			wallTurnForget(f)
			f.vx = 0.0
			f.vy = 0.0
			return
		vy = maxf(vy, -above / dt)
	else:
		vy = minf(vy, maxf(need / (2.0 * dt), 0.5 * SimDepth.overLeast))   # the top: he eases over it
	f.vx = dir * vx
	f.vy = vy
	if absi(f.turnDir) == 1 and d <= SimDepth.overTouch:   # the touch, told once; a roof cleared short of the face tells nothing
		f.turnDir *= 2
		SimFx.wallMeet(S, f, SimWrap.wrap(float(face.x) + dir * SimDepth.rx), f.y + SimDepth.ry, int(dir), f.turnV)


## Over the roof: level again at the speed he came at (less the share kept), eased, not flung up. A taller building ahead
## takes the climb on.
static func _turnLevel(S: SimState, f, i: SimIntent, dir: float, pvx: float, pvy: float, dt: float) -> void:
	var vt: float = maxf(maxf(f.turnV * SimDepth.overKeep, SimDepth.overLeast), f.vx * dir)
	f.vx = pvx + (dir * vt - pvx) * SimDepth.overEase
	var up: bool = i.my > SimDepth.outDead
	if not up:
		f.vy = pvy * (1.0 - SimDepth.overEase)
	var further: Dictionary = _dashFace(S, f, dir, maxf(f.turnV * float(SimDepth.overLead) * dt, SimDepth.rx), 0.0)
	if not further.is_empty():
		f.turnB = int(further.b)
	elif (up or absf(f.vy) < 0.25 * SimDepth.overLeast) and f.vx * dir >= 0.9 * vt:
		wallTurnForget(f)


## Does this tick start a climb? Flying (the dash held, or clear of the floor), going at a face that is within the head
## start (or pushing at one he stands against), and the stick not leaving. Marks it and returns true.
static func _turnStart(S: SimState, f, i: SimIntent, down: bool, dt: float) -> bool:
	if f.y - _turnUnder(S, f) <= SimDepth.ry and (down or not i.dash):   # a walk stops; and with the stick down at the floor there's nothing to run down
		return false
	var way: float = 0.0
	if absf(f.vx) > SimDepth.overStart:
		way = 1.0 if f.vx > 0.0 else -1.0
	elif absf(i.mx) > SimDepth.outDead:
		way = 1.0 if i.mx > 0.0 else -1.0
	if way == 0.0 or i.mx * way < -SimDepth.outDead:
		return false
	var look: float = maxf(absf(f.vx) * float(SimDepth.overLead) * dt, SimDepth.rx)
	for o in S.fighters:   # never early past anyone who is ahead and level with him (the one he is flying at may be any of them)
		if o == f or o.out:
			continue
		var od: float = SimWrap.sdx(f.x, o.x) * way
		if od > 0.0 and od < look and absf(o.y - f.y) < 2.0 * SimDepth.BH:
			look = maxf(od, SimDepth.rx)
	var face: Dictionary = _dashFace(S, f, way, look, f.vy * float(SimDepth.overLead) * dt)
	if face.is_empty():
		return false
	f.turnDir = int(way)
	f.turnB = int(face.b)
	f.turnV = SimDetMath.hypot(f.vx, f.vy)
	return true


## The first building's side his way meets within look units along the line, rising rise units over them, with its roof
## still above his feet: the sweep's hit, or {} (a roof or an underside is not a wall, and a building he is inside is none).
static func _turnFace(S: SimState, f, way: float, look: float, rise: float) -> Dictionary:
	var tx: float = SimWrap.wrap(f.x + way * look)
	var list: Array = WorldStructures.along(S, f.x, tx, SimDepth.rx)
	if list.is_empty():
		return {}
	var h: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, f.z, tx, f.y + rise, f.z, SimDepth.rx, SimDepth.ry, SimDepth.rz, true)
	if not h.hit or h.face == "top" or h.face == "bottom":
		return {}
	if f.y >= _roof(S, S.buildings[h.b]):
		return {}
	return h


static func _roof(S: SimState, b) -> float:
	return WorldStructures.baseY(S, b) + WorldStructures.curH(b) + SimDepth.SKIN


## The surface under him for the turn: the floor, or the roof he is on or over, so a walk along a roof is a walk.
static func _turnUnder(S: SimState, f) -> float:
	var under: float = floorFor(S, f, f.x, f.z)
	var lie: Dictionary = WorldStructures.standingAt(S, f.x, f.y, f.z)
	return maxf(under, float(lie.y)) if lie.kind == "roof" else under


## End a climb where he is, keeping no speed. A launch or a rush has its own velocity and keeps it.
static func wallTurnDrop(f) -> void:
	if f.turnDir == 0:
		return
	wallTurnForget(f)
	if f.rush == null and f.state != "launched" and f.state != "juggled":
		f.vx = 0.0
		f.vy = 0.0


## Dash through a house (Orb, 28 December; data/combat/depth.json "dashThrough", off; only with the walls on). A dash by a body at
## fromTier or higher goes on through a standing building at its own speed and way, and the house breaks as a sent body breaks it
## (WorldBrunt.through). A barred landmark still stops it. Nothing of the dasher changes.
static func dashThrough(S: SimState, f) -> bool:
	if not S.dashThroughOn or not f.input.dash or f.tier < SimDepth.dashFromTier:
		return false
	if f.state != "free" and f.state != "charging":
		return false
	return SimDetMath.hypot(f.vx, f.vy) >= SimDepth.dashMinShare * flightSpeed(S, f, true, 1.0)


static func _in(S: SimState, b, x: float, y: float, z: float) -> bool:
	if not b.alive or not SimBox.meets(b, x, z, SimDepth.rx, SimDepth.rz):
		return false
	var gy: float = WorldStructures.baseY(S, b)
	return y >= gy - 2.0 * SimDepth.ry and y <= gy + WorldStructures.curH(b)


## Before the line contact's own sweeps: each house a passing dash comes to from outside is broken and taken out of the list, so nothing
## stops or turns it. Barred landmarks stay in the list, and nothing past one is met. A top-form body that lets go inside a house
## (wallIn below 0) finishes coming out. wallIn is -1 while the step ends inside one, so the director leaves him there.
static func _dashPass(S: SimState, f, list: Array, x0: float, y0: float, z0: float, line: bool) -> Array:
	if not S.dashThroughOn:
		return list
	var dash: bool = dashThrough(S, f)
	if not dash and not (f.wallIn < 0 and f.tier >= SimDepth.dashFromTier):
		return list
	var kept: Array = []
	var barred: Array = []
	var rest: Array = []
	for bi in list:
		if WorldSettle.noTarget(S.buildings[bi].landmark):
			barred.append(bi)
			kept.append(bi)
		else:
			rest.append(bi)
	var ex: float = f.x
	var ey: float = f.y
	var ez: float = f.z
	if not barred.is_empty():
		var hb: Dictionary = WorldStructures.sweep(S, barred, x0, y0, z0, ex, ey, ez, SimDepth.rx, SimDepth.ry, SimDepth.rz, line)
		if hb.hit:
			ex = hb.x
			ey = hb.y
			ez = hb.z
	for bi in rest:
		var b = S.buildings[bi]
		if _in(S, b, x0, y0, z0):
			continue   # inside already: it was broken as he came to it
		if dash:
			var h: Dictionary = WorldStructures.sweep(S, [bi], x0, y0, z0, ex, ey, ez, SimDepth.rx, SimDepth.ry, SimDepth.rz, line)
			if h.hit:
				var touching: bool = f.wallIn < 0 and absf(SimWrap.sdx(x0, h.x)) < 0.001 and absf(float(h.y) - y0) < 0.001
				if not touching:   # the face he ended the last step on is the same entry
					_dashBreak(S, f, b, float(h.y), x0)
				f.wallIn = -1
				continue
		kept.append(bi)
	var within: bool = false
	for bi in rest:
		if _in(S, S.buildings[bi], f.x, f.y, f.z):
			within = true
	f.wallIn = -1 if within else 0
	return kept


## The house through the sent body's own path (WorldBrunt.through: the ladder, floors, neighbours, debris, the event). The dasher's
## launch fields and every fighter's menace and anguish are put back: a dash is no launch, and nobody gains by the city.
static func _dashBreak(S: SimState, f, b, y: float, x0: float) -> void:
	var dir: float = 1.0 if SimWrap.sdx(x0, f.x) >= 0.0 else -1.0
	var keep: Array = [f.launchBy, f.launchT, f.launchSpecial, f.chainEvt, f.flightHits, f.splashed.duplicate()]
	var meters: Array = S.fighters.map(func(o): return [o.menace, o.anguish])
	f.launchBy = f
	f.launchT = 1.0
	f.launchSpecial = false
	f.chainEvt = 0.0
	f.flightHits = 0
	f.splashed = PackedInt32Array()
	WorldBrunt.through(S, f, b, y, SimWrap.wrap(b.x - dir * b.w * 0.5), dir, SimDepth.dashDamageShare)
	f.launchBy = keep[0]
	f.launchT = keep[1]
	f.launchSpecial = keep[2]
	f.chainEvt = keep[3]
	f.flightHits = keep[4]
	f.splashed = keep[5]
	for n in S.fighters.size():
		S.fighters[n].menace = meters[n][0]
		S.fighters[n].anguish = meters[n][1]


## The wall ahead for the turn up it (wallTurn): a passing dash sees only barred landmarks.
static func _dashFace(S: SimState, f, dir: float, lead: float, rise: float) -> Dictionary:
	var face: Dictionary = _turnFace(S, f, dir, lead, rise)
	if face.is_empty() or not dashThrough(S, f) or WorldSettle.noTarget(S.buildings[int(face.b)].landmark):
		return face
	return {}


static func wallTurnForget(f) -> void:
	f.turnDir = 0
	f.turnB = -1
	f.turnV = 0.0


## Forget the count of a way out (a body clear of every building, or sent or knocked: it counts again from nothing).
static func wallsForget(f) -> void:
	f.wallIn = 0
	f.wallSide = 0
	f.wallTurns = 0


## The first place past the buildings a body at strip (x, y), depth z, is inside, going way (-1 or 1) along the line; NAN
## when that way runs into a building it isn't in, or takes a body near the building's base off ground that falls more than
## wayOut.dropBh under it (read just past the face and a half width on). Reads only.
static func _sideOut(S: SimState, near: Array, x: float, y: float, z: float, way: int) -> float:
	var b0 = _lineIn(S, near, x, y, z)
	var px: float = x
	for k in range(8):
		var b = _lineIn(S, near, px, y, z)
		if b == null:
			break
		SimBox.span(b, z, SimDepth.rx, SimDepth.rz)
		px = SimWrap.wrap(b.x + (SimBox.hi + SimDepth.SKIN if way > 0 else SimBox.lo - SimDepth.SKIN))
	if _lineIn(S, near, px, y, z) != null or WorldStructures.sweep(S, near, x, y, z, px, y, z, SimDepth.rx, SimDepth.ry, SimDepth.rz, true).hit:
		return NAN
	if b0 != null and y - WorldStructures.baseY(S, b0) <= SimDepth.outDrop:   # near its base, not flying high in it
		var low: float = minf(WorldTerrain.groundY(S, px, z), WorldTerrain.groundY(S, SimWrap.wrap(px + float(way) * SimDepth.rx), z))
		if low < y - SimDepth.outDrop:
			return NAN
	return px


## The height a body at strip (x, y), depth z, would stand at on the highest roof over him; y when nothing is over him. Reads only.
static func _roofOver(S: SimState, near: Array, x: float, y: float, z: float) -> float:
	var py: float = y
	for k in range(8):
		var b = _lineIn(S, near, x, py, z)
		if b == null:
			break
		py = WorldStructures.baseY(S, b) + WorldStructures.curH(b) + SimDepth.SKIN
	return py


## The walls: the nearest clear place for a body at strip (x, y) and depth z inside a standing building, the line's depth kept:
## walking out along the line either way, or up onto the roof, each past every standing building that way (a gap narrower
## than the body holds none), the least distance of the three. Sets outX and outY (one of them moves). Reads only.
static var outX: float = 0.0
static var outY: float = 0.0
static func lineWayOut(S: SimState, x: float, y: float, z: float) -> void:
	var rx: float = SimDepth.rx
	var near: Array = WorldStructures.near(S, x, rx + 400.0)
	var best: float = INF
	outX = x
	outY = y
	for way in [-1.0, 1.0]:   # along the line: past each building in the way
		var px: float = x
		var ok: bool = false
		for k in range(8):
			var b = _lineIn(S, near, px, y, z)
			if b == null:
				ok = true
				break
			SimBox.span(b, z, rx, SimDepth.rz)
			px = SimWrap.wrap(b.x + (SimBox.hi + SimDepth.SKIN if way > 0.0 else SimBox.lo - SimDepth.SKIN))
		var d: float = absf(SimWrap.sdx(x, px))
		if ok and d < best:
			best = d
			outX = px
			outY = y
	var py: float = _roofOver(S, near, x, y, z)   # up: onto the highest roof over him
	if py - y < best:
		outX = x
		outY = py


## The first standing building of list a body at strip (x, y), depth z, is inside (World's sweep's own test: its footprint and,
## from 2 ry under its base to its roof, its height), or null.
static func _lineIn(S: SimState, list: Array, x: float, y: float, z: float):
	for bi in list:
		var b = S.buildings[bi]
		if not b.alive or not SimBox.meets(b, x, z, SimDepth.rx, SimDepth.rz):
			continue
		var gy: float = WorldStructures.baseY(S, b)
		if y >= gy - 2.0 * SimDepth.ry and y <= gy + WorldStructures.curH(b):
			return b
	return null


## The director's own step for a fighter this tick: a blow's closing step, a placement. He is moved from where he is to
## (x, y, z) through the contact rule, with no cap: it is an attack closing, as a rush is. He stays where it puts him.
## Returns true when no face stopped him short. With depth off it is the plain assignment the director made before
## (x wrapped, y as given), and z is left alone.
static func stepTo(S: SimState, f, x: float, y: float, z: float) -> bool:
	if not S.depthOn:
		f.x = SimWrap.wrap(x)
		f.y = y
		return true
	var x0: float = f.x
	var y0: float = f.y
	var z0: float = f.z
	var wx: float = SimWrap.wrap(x)
	var wz: float = clampf(z, SimDepth.zBack, SimDepth.zFront)
	f.x = wx
	f.z = wz
	f.y = SimMathx.jmax(y, floorFor(S, f, wx, wz))
	contact(S, f, x0, y0, z0)
	f.zT = f.z
	return f.x == wx and f.z == wz


## One cause's velocity in depth for f, units a second, added to the velocity the cap holds (vz) or, when the data lists
## the cause under capExempt, to the one it does not (vzX). The causes are SimDepth.CAUSES. The director may also write
## the two fields itself, where it writes vx and vy.
static func addDepth(f, cause: String, v: float) -> void:
	if not SimDepth.CAUSES.has(cause):
		push_error("SimFighter.addDepth: unknown cause " + cause)
	if SimDepth.isExempt(cause):
		f.vzX += v
	else:
		f.vz += v


## Body rotation, in one place (rot and spin are for Animation; nothing in gameplay reads them). how: SPIN_AIR, a launched
## body turns by its spin; SPIN_FREE, a free body eases upright; SPIN_STOP, a body that stops in water or gets up is
## upright at once. World's ground-contact model (G2) replaces these rules through this one function, so that rot is only
## integrated or eased and never jumps.
const SPIN_AIR: int = 0
const SPIN_FREE: int = 1
const SPIN_STOP: int = 2
static func spin(S: SimState, f, dt: float, how: int) -> void:
	if S.contactOn:   # the journey's own rolling (world/contact.gd): rot only integrated or eased
		WorldContact.spinFighter(f, dt, how)
		return
	if how == SPIN_AIR:
		f.rot += f.spin * dt
	elif how == SPIN_FREE:
		f.rot *= SimDetMath.pow(0.001, dt)
	else:
		f.rot = 0.0


## The last stand (spec-wounds.md section 1b, point 7; docs/architecture/last-stand.md). The first time a fighter reaches
## the brink in a match, one signature is free and off cooldown for his window (wounds.json lastStand.windowS). The window
## counts live ticks in which he is free or charging and not stunned, so it starts when he is next free; it closes when he
## fires (lastStandUse) or runs out. A second brink gives nothing. The director's signature gates read sigFree().
static func lastStandOpen(S: SimState, f) -> void:
	if f.lastStandUsed or f.wd.lastStandTicks <= 0:
		return
	f.lastStandUsed = true
	f.lastStandLeft = f.wd.lastStandTicks
	SimFx.lastStandReady(S, f, float(f.wd.lastStandTicks) / 60.0)


static func sigFree(f) -> bool:
	return f.lastStandLeft > 0


static func lastStandUse(S: SimState, f) -> void:
	if f.lastStandLeft > 0:
		f.lastStandLeft = 0
		SimFx.lastStandEnd(S, f, "used")


## The tier a fighter's power has earned: 1, plus one per threshold reached.
static func tierByPower(f) -> float:
	var nt: float = 1.0
	for th in f.ld.thresholds:
		if f.power >= th:
			nt += 1.0
	return nt


## The ladder's last tier: 1 plus its thresholds (four tiers today). No fighter goes past it. In a match the core readies
## a form only when his power's tier is above his own, so the three guards that read this (transform, formBreak and
## stepFighter) never act there. They hold the line for whatever sets act.formReady by hand, such as a test's staging.
static func topTier(f) -> float:
	return 1.0 + float(f.ld.thresholds.size())


## I2a: take a ready form (ladder.json manualTierUp): the tier rises one step with today's power-up. The director's
## placeholder transform calls it between exchanges (I2b). Returns false if nothing was ready, or if he is on the
## ladder's last tier: the form is dropped, with any gather asked for it.
static func transform(S: SimState, f) -> bool:
	if SimForms.has(S, f):   # forms: the release takes every banked step (sim/core/forms.gd)
		return SimForms.take(S, f)
	if not f.act.formReady:
		return false
	f.act.formReady = false
	if f.tier >= topTier(f):
		f.act.breakIn = -1
		return false
	if S.formsOn:   # forms: a one-step take is told too, for the waiting game
		SimForms.released(S, f, 1, 0.0, 0, f.tier + 1.0)
	if f.act.breakIn <= 0:   # no gather was asked for (SimPause.request sets it), or it is 0: the break is now
		formBreak(S, f)
	return true


## The break of a transformation (moveset-rules.md section 10.8): the tier rises with today's power-up (the burst, the
## crater and area damage near the ground, tier_up). It comes at the end of the version's gather: on a frozen tick inside
## a full or short pause (SimPause.frozenTick), on a live tick otherwise (stepFighter). A further step already earned is
## ready at once.
static func formBreak(S: SimState, f) -> void:
	f.act.breakIn = -1
	if SimForms.has(S, f):   # forms: his taken steps rise, with the coil's release
		SimForms.rise(S, f)
		return
	if f.tier >= topTier(f):   # the one line that raises a tier by a step never passes the ladder's last
		return
	f.tier += 1.0
	tierUp(S, f)
	if tierByPower(f) > f.tier:
		f.act.formReady = true
		SimFx.transformReady(S, f, f.tier + 1.0, SimDir.transformSource(f))
	SimDir.formBreak(S, f)   # the rival in reach is pushed back at the break


## A stance's factor on free flight: Dodge 1.25, Escape 1.35, Guard 0.8, else 1.
static func stanceMul(f) -> float:
	if f.stance == 2.0:
		return 1.25
	if f.stance == 3.0:
		return 1.35
	if f.stance == 1.0:
		return 0.8
	return 1.0


## The speed f flies at in free flight now, in units a second: his own speed and tier, his legs, his stance, the dash
## (dash: he holds it; far from the rival it is the traversal dash) and the sea. The free branch of stepFighter steers his
## velocity toward the stick times this (the vertical toward 0.85 of it). One read for the director and the view.
static func flightSpeed(S: SimState, f, dash: bool, held: float = NAN) -> float:
	var sp: float = 430.0 * f.spd * SimForms.speedMul(S, f)   # the tier's step (with forms: his own steps, by the coil's factor on his form)
	var hold: float = SimDir.holdMove(S, f) if is_nan(held) else held   # (held: a caller that has read it this tick, as stepFighter)
	if hold != 1.0:
		sp *= hold   # holding a beam: he barely moves, and has no dash
		dash = false
	if SimWounds.battered(f, SimWounds.LEGS):
		sp *= f.wd.legsSpeed
	var stanceMul: float = stanceMul(f)
	if stanceMul != 1.0:
		sp *= stanceMul
	if dash:
		sp *= 2.4
		# Traversal: flat out and far from the opponent, the dash is TRAV_FREE times faster (a lap of the planet in about
		# 15 s); close in, it is the melee dash it always was.
		var sep: float = absf(SimWrap.sdx(f.x, SimRoster.opp(S, f).x))
		var ramp: float = SimMathx.jclamp((sep - SimConst.BOOST_NEAR) / (SimConst.BOOST_FAR - SimConst.BOOST_NEAR), 0.0, 1.0)
		if SimPower.dashAnyRangeOn(S):
			ramp = 1.0   # LT held, the dash on: his level's flat out at any range (Game Design's overnight-2026-11-08.md (c))
		if S.powerOn:
			sp = SimPower.flatSpeed(S, f, sp, ramp, 1.0 if SimShots.stanceIntoFlatOut() else stanceMul)   # one energy model: the same closeness, the far end by his level (ballistic shots: by his level alone, section 10)
		else:
			sp *= 1.0 + (SimConst.TRAV_FREE - 1.0) * ramp
		if S.fleeOn:
			sp *= SimFlee.flightMul(f)   # the flee rules (F1): winded, flat-out flight is slower
		elif S.staminaOn and f.stm != null and f.stm.winded:
			sp *= SimFlee.windedFlight   # the skid's stamina (the-skid.md section 7): out of breath, the same
	if f.y < WorldWater.seaTop(S, f.x) and not WorldFill.floorOn():   # in the sea or a deep lake: below its surface (with the floor on a fighter under his own control is never below it: rulings 2026-10-30 row 2)
		sp *= 0.55
	return sp


## A locked fighter's speed dies away: over a second he keeps LOCKED_DAMP of it.
const LOCKED_DAMP: float = 0.03


## The share of his speed a locked fighter keeps over one step of dt seconds: about 0.943 a tick. The locked step damps
## first and moves after, and the director's update runs after the fighters' step. So a velocity the director sets on a
## locked fighter on one tick moves him on the next, by this share of it. Divide by it for the full step.
static func lockedKeep(dt: float) -> float:
	return SimDetMath.pow(LOCKED_DAMP, dt)


## A body on the floor. Where the floor has gone from under it (more than SimDepth.fallDrop in a tick) it falls, still down,
## by the gravity a body in the air has (1000, DROP_GRAV). No new state: vy under zero is a fall.
static func _lieOn(S: SimState, f, floorNow: float, dt: float) -> void:
	if S.fallDownOn and (f.vy < 0.0 or f.y - floorNow > SimDepth.fallDrop()):
		f.vy = minf(f.vy, 0.0) - DROP_GRAV * dt
		f.y = maxf(floorNow, f.y + f.vy * dt)
		if f.y <= floorNow:
			f.vy = 0.0
	else:
		f.y = floorNow


static func stepFighter(S: SimState, f, dt: float) -> void:
	if f.jug != null and f.state != "juggled":
		SimJuggle.ended(f)   # another system took it out of the juggle: its phase isn't left stale (sim/core/juggle.gd)
	if f.launchBy == null:
		f.launchTier = 0.0   # the journey is over (every end clears the sender): the launch's tier goes with it
	var o = SimRoster.opp(S, f)
	var x0: float = f.x   # where the tick found him: with depth on, the contact rule sweeps his step from here
	var y0: float = f.y
	var z0: float = f.z
	var rushed: bool = f.rush != null
	if f.state != "launched":
		f.flightHits = 0
		if f.meetB >= 0 and f.state != "juggled":
			f.meetB = -1   # the projectile meeting: out of flight, no face held
			f.meetFace = 0
	var i: SimIntent = f.input
	if f.turnDir != 0 and (f.pr != null or f.turnV < 0.0 or f.state != "free" or f.rush != null or i.charge or f.stunTicks > 0):
		wallTurnDrop(f)   # a hit, a lock, a launch, a rush, a charge or a stun ends a climb up a wall
	if S.brakeOn:
		SimBrake.tick(S, f, dt)   # the air brake: a sent fighter who holds it slows, and has control back under a third of the send's speed
	if S.skidOn and f.skd != null:
		SimSkid.tick(S, f, dt)   # the skid's ways out: LT digs him in; letting go gets him up, or takes his feet
	if S.fleeOn:
		SimFlee.tick(S, f, dt)   # the flee rules: opening the gap, the turned back, the wind's spend and rest
	elif S.staminaOn and f.stm != null:
		SimFlee.meterTick(S, f, dt)   # the skid's stamina meter: rest and out of breath, none of the flee rules
	f.power = SimMathx.jmin(100.0, f.power + f.ld.fill * dt)
	var nt: float = tierByPower(f)
	var steps: bool = SimForms.has(S, f)   # forms: his own steps (sim/core/forms.gd) in place of the ladder's thresholds
	if f.act.formReady and not steps and f.tier >= topTier(f):   # a form readied with no tier above it is dropped, before the director can take it
		f.act.formReady = false
	if f.act.breakIn > 0 and S.game.ko == null:   # a live transformation's gather: the break lands here
		f.act.breakIn -= 1
		if f.act.breakIn == 0:
			formBreak(S, f)
	if steps:
		SimForms.readyTick(S, f, dt)   # his ready steps, banked while he waits; the coil
	elif nt > f.tier and f.act.breakIn < 0:   # (not while a taken step waits for its break)
		if f.ld.manualTierUp:
			if not f.act.formReady: SimFx.transformReady(S, f, f.tier + 1.0, SimDir.transformSource(f))   # I2b: the rising edge
			f.act.formReady = true   # I2a: the tier waits for the transform (transform())
		else:
			f.tier = nt
			tierUp(S, f)
	if S.formsOn:
		SimForms.holdTick(S, f)   # forms: how long a ready form is held, told for the waiting game (every fighter's)
	if f.lastStandLeft > 0 and (f.state == "free" or f.state == "charging") and f.stunTicks == 0 and S.game.ko == null:
		f.lastStandLeft -= 1   # the last stand's window
		if f.lastStandLeft == 0:
			SimFx.lastStandEnd(S, f, "expired")
	var regen: float = 5.0 + (25.0 if f.hidden and f.canHide else 0.0)
	if f.hasMenace:
		var bonus: float = f.menace * f.md.menaceRegen
		if f.md.menaceRegenCap >= 0.0:
			bonus = SimMathx.jmin(f.md.menaceRegenCap, bonus)
		regen += bonus
	else:
		var pen: float = f.anguish * f.md.anguishRegen
		if f.md.anguishRegenCap >= 0.0:
			pen = SimMathx.jmin(f.md.anguishRegenCap, pen)
		regen = SimMathx.jmax(1.0, regen - pen)
	if f.hasAnguish:
		f.anguish = SimMathx.jmax(0.0, f.anguish - f.md.anguishDecay * dt)
	# Menace decays when it is not fed (balance-targets.md section 9, S0): after f.md.menaceDelay ticks without a rise it
	# falls by f.md.menaceDecay per second, at the cap as anywhere else. Nothing the dead do holds it there (CD-05, Orb's
	# "no civilian deaths going forward"): a rise in world casualties no longer counts as fed at the cap.
	var fed: bool = f.menace > f.menaceSeen
	f.menaceQuiet = 0 if fed else f.menaceQuiet + 1
	if f.menaceQuiet > f.md.menaceDelay:
		f.menace = SimMathx.jmax(0.0, f.menace - f.md.menaceDecay * dt)
	f.menaceSeen = f.menace
	if SimWounds.battered(f, SimWounds.CORE):
		regen *= f.wd.coreKiRegen
	if steps:
		regen *= SimForms.regenMul(f)   # forms: his steps' regen gain
	if S.fleeOn:
		regen = SimFlee.regen(f, regen)   # the flee rules (F3): no free regen while he opens the gap beyond mid range
	if (f.state == "free" or f.state == "locked" or f.state == "down") and not SimDir.refillHeld(f):   # a held charge doesn't refill (the director's stick beam move)
		f.ki = SimMathx.jmin(100.0, f.ki + regen * dt)
	if f.skateV > 0.0:
		WorldContact.stepSkate(S, f, dt)   # ruling 12: the skate after control is back (World, window 8; off: skateV stays 0)
	if f.hidden and f.canHide:
		f.hp = SimMathx.jmin(f.maxhp, f.hp + 40.0 * dt)
	SimWounds.step(S, f)   # wound recovery (wounds.gd)
	if f.state != "launched" and f.state != "juggled":   # (a juggled body spins as a launched one: SimJuggle.step)
		spin(S, f, dt, SPIN_FREE)

	if S.kickOn:
		SimKick.note(S, f, f.rush == null and f.state == "free" and f.pr == null and not i.charge)
	if S.slipOn:
		SimPower.slipNote(f, f.rush == null and f.state == "free" and f.pr == null and not i.charge)
	if f.rush != null:
		stepRush(S, f, dt)
	elif f.pr != null and f.state == "free":
		pass   # held or holding: the pair places him, after everybody has moved (sim/core/pair.gd)
	elif f.state == "free" and S.takeOffOn and f.skd != null and f.skd.flyT > 0:
		SimSkid.fly(S, f, o, dt, x0, y0, z0)   # the take-off's climb, in place of the stick's flight
	elif f.state == "free":
		var dxo: float = SimWrap.sdx(f.x, o.x)
		if absf(dxo) > 20.0:
			f.face = 1.0 if dxo > 0.0 else -1.0
		if i.charge:
			f.state = "charging"
			if f.hidden:
				SimHiding.regainLock(S, f)   # charging gives him away: the lock comes back announced (found, and no new break for a while)
		else:
			var hm: float = SimDir.holdMove(S, f)   # read once a step: the speed and the kick's steer both ask (the dense-city tick, docs/sim/pileon-tick-profile.md)
			var sp: float = flightSpeed(S, f, i.dash, hm)
			var k: float = 1.0 - SimDetMath.pow(0.0008, dt)
			var pvx: float = f.vx   # the velocity he came into this step with (wallTurn eases from it)
			var pvy: float = f.vy
			if S.kickOn and hm == 1.0:
				SimKick.move(S, f, i, sp, k)
			else:
				f.vx += (i.mx * sp - f.vx) * k
				f.vy += (i.my * sp * 0.85 - f.vy) * k
			if S.depthOn:   # no stick steers depth: a velocity in depth dies away as his own does with the stick at rest
				f.vz += (0.0 - f.vz) * k
				f.vzX += (0.0 - f.vzX) * k
			if S.slipOn:
				SimPower.slip(f, i.dash)   # the slip's brake: a dash let go before tick 6 eases to the slip's speed (power.json dash.slip, off)
			SimDir.arrive(S, f, dt)   # Encounter's arrival: the dash eases into striking distance, never through it (bands.arrive, off)
			if S.wayOverOn:
				wallTurn(S, f, i, hm, pvx, pvy, dt)   # a flight or a dash that comes to a wall turns up it
			var wx: float = f.vx   # the sideways speed this step takes: his own, or what the walk's climb allows
			if S.walkOn:
				wx = SimWalk.sideways(S, f, i, dt)   # on foot, a steep hillside is walked no faster than it may be climbed (sim/core/walk.gd, off)
			if S.wellOn:   # the well's draw (sim/core/well.gd): its own movement, not his speed, so it leaves nothing behind on the tick his stick moves
				f.x = SimWrap.wrap(f.x + (wx + SimWell.drawX(S, f)) * dt)
				f.y += (f.vy + SimWell.drawY(S, f)) * dt
			else:
				f.x = SimWrap.wrap(f.x + wx * dt)
				f.y += f.vy * dt
			var g: float = floorFor(S, f, f.x, f.z, y0, x0, z0)   # at his depth (the plane's when depth is off); with the floor on, the floor of the water he is over
			if f.y < g:
				f.y = g
				if f.vy < 0.0:
					f.vy = 0.0
			if f.y > SimConst.CEILING:
				f.y = SimConst.CEILING
				f.vy = 0.0
	elif f.state == "charging":
		if not i.charge:
			f.state = "free"
		else:
			f.vx *= 0.85
			f.vy *= 0.85
			if S.depthOn:
				f.vz *= 0.85
				f.vzX *= 0.85
			f.ki = SimMathx.jmin(100.0, f.ki + 30.0 * dt)
			f.power = SimMathx.jmin(100.0, f.power + f.ld.charge * dt)   # Q10: ladder.json chargePerSec
			SimFx.chargeFx(S, f, WorldTerrain.groundY(S, f.x, f.z))   # the aura's sparks and dust are cosmetic: the consumer rolls them
	elif f.state == "down":
		if f.embedT > 0:   # embedded (World, ground-contact.md section 19): held down for these ticks; the guard from tick 20 and the burst out belong to the director
			f.embedT -= 1
			f.stateT = 0.4 if f.embedT == 0 else 0.0   # then the usual short get-up
		else:
			f.stateT += dt
		if S.depthOn:   # the surface under him at his depth: the ground there, or the roof he lies on
			_lieOn(S, f, WorldStructures.standingAt(S, f.x, f.y, f.z).y, dt)
		else:   # (the walls, ADR 0015: a body that lies on a roof stays on it; with no roof under him, the ground as ever)
			var lie: Dictionary = WorldStructures.standingAt(S, f.x, f.y, f.z) if S.wallsOn else {}
			_lieOn(S, f, float(lie.y) if lie.get("kind", "") == "roof" else WorldTerrain.groundY(S, f.x), dt)
		if f.stateT > 0.75 and (not S.fallDownOn or f.vy >= 0.0 or f.stateT > 1.75):   # it waits for the landing, a second past at most
			f.state = "free"
			spin(S, f, dt, SPIN_STOP)
	elif f.state == "juggled":
		SimJuggle.step(S, f, dt)   # the pack's juggle (sim/core/juggle.gd): only ever with S.jugOn
	elif f.state == "launched":
		stepLaunched(S, f, dt)
		if S.flightOn:
			SimFlight.settle(S, f)   # a contact this tick ends the curve's leg, told now
	elif f.state == "dropped":
		# a drop (SimFighter.drop): he reads no stick and falls; the ground only stops him
		var gd0: float = WorldTerrain.groundY(S, f.x, f.z)
		var above: bool = f.y > gd0
		f.stateT += dt
		f.vy -= DROP_GRAV * dt
		f.vx *= SimDetMath.pow(0.55, dt)
		if S.depthOn:
			var dk: float = SimDetMath.pow(0.55, dt)
			f.vz *= dk
			f.vzX *= dk
		f.x = SimWrap.wrap(f.x + f.vx * dt)
		f.y = SimMathx.jmin(f.y + f.vy * dt, SimConst.CEILING)
		var gd: float = WorldTerrain.groundY(S, f.x, f.z)
		if f.y <= gd:
			f.y = gd
			f.vx = 0.0
			f.vy = 0.0
			f.vz = 0.0
			f.vzX = 0.0
			if above:
				SimFx.dropLand(S, f)
		f.dropT -= 1
		if f.dropT <= 0:
			dropEnd(S, f, "end")
	elif f.state == "locked":
		var keep: float = lockedKeep(dt)
		f.vx *= keep
		f.vy *= keep
		if S.depthOn:   # the director's velocity in depth, damped as the other two are: a push along the line keeps its angle
			f.vz *= keep
			f.vzX *= keep
		f.x = SimWrap.wrap(f.x + f.vx * dt)
		f.y = SimMathx.jmax(floorFor(S, f, f.x, f.z, y0, x0, z0), f.y + f.vy * dt)
	if not S.depthOn and S.wallsOn and not rushed and f.pr == null and f.state != "launched" and f.state != "down" and f.state != "juggled":   # (a juggled body meets buildings by the juggle's own contact: SimJuggle._walls)
		if contactLine(S, f, x0, y0):   # the walls (ADR 0015): with depth off, the contact at the line's own depth; where it moved him, the floor there
			var gl: float = floorFor(S, f, f.x, f.z, y0, x0, z0)
			if f.y < gl:
				f.y = gl
	elif S.wallsOn and (f.state == "launched" or f.state == "down" or f.state == "juggled"):
		wallsForget(f)
		f.wallIn = -1   # knocked or thrown: if he comes to inside a building he walks out of it (wayOut), and the count starts then
	elif rushed and f.wallIn < 0:
		f.wallIn = 0   # a rush after it: where it ends is the director's, put out as any rush's end (DirWalls)
	if S.depthOn:
		stepDepth(S, f, dt)   # his depth: the director's velocity, his home, the band
		if not rushed and f.state != "launched" and f.state != "down" and f.state != "juggled":   # (a juggled body meets the buildings by its own sweep: SimJuggle)
			contact(S, f, x0, y0, z0)   # and the buildings: he stops at a face, and the rest of his step slides
			var gz: float = floorFor(S, f, f.x, f.z, y0, x0, z0)   # the floor at the depth he has come to
			if f.y < gz:
				f.y = gz
	if S.game.ko == null:
		SimHiding.updateHidden(S, f, dt)
	if S.skidOn and f.skd != null:
		SimSkid.show(S, f)   # the skid's `open`: whether a let-go would get them up, as things stand after the tick
