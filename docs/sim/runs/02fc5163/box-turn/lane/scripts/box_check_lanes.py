import sys
p=sys.argv[1]; t=open(p,encoding="utf-8",newline="").read()
reps=[
("\t_square()\n\t_turned()\n\tprint(\"BOX TURN: %d check(s) failed\" % fails)",
 "\t_square()\n\t_turned()\n\t_lanes()\n\tprint(\"BOX TURN: %d check(s) failed\" % fails)"),
("## 5. footIn reads a building's footprint in another frame",
 """## 7. A street lane after a swing (World's BOXTURNWORLD finding, 2026-12-01): a turned building's drawn footprint can lie over a lane, and the
## contact rule's lane shortcut (SimDepth.clearStreet) holds only while the line is the first frame's. A fighter set in a lane, at a depth
## where a turned footprint reaches into it, walks along x into it (stepFighter, depth on; World's sweep): never inside the drawn footprint,
## and he meets it. Needs World's box-turn-world park (its turned sweep).
func _lanes() -> void:
	SimDepth._ensure()
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var tried: int = 0
	var good: int = 0
	var inside: int = 0
	for deg in [30.0, 45.0]:
		var S := SimCore.createSim()
		var su: Dictionary = FIELD.duplicate()
		su["depth"] = true
		SimCore.newMatch(S, 77, {"p1": false, "p2": false}, su)
		var px: float = _pivot(S)
		SimSwing._applyTurn(S.frame, px, deg)
		SimSwing._poses(S, true)
		var f = S.fighters[0]
		var dt: float = SimConst.DT
		var walks: int = 0
		for bi in range(S.buildings.size()):
			if walks >= 4:
				break
			var b = S.buildings[bi]
			if not b.alive or SimBox.square(b) or absf(SimWrap.sdx(px, b.x)) > 20000.0:
				continue
			var lz: float = NAN   # a depth in a street lane where the drawn footprint reaches
			for l in SimDepth.lanes:
				var hi: float = float(l[0]) - rz - SimDepth.SKIN - 1.0
				var lo: float = float(l[1]) + rz + SimDepth.SKIN + 1.0
				var z: float = clampf(b.z, lo, hi)
				if lo <= hi and SimBox.span(b, z, 0.0, 0.0):
					lz = z
					break
			if is_nan(lz) or not SimDepth.clearStreet(lz, lz):
				continue
			var x: float = SimWrap.wrap(b.x - SimBox.halfX(b) - 200.0)
			var base: float = WorldStructures.baseY(S, b)
			var flat: bool = true
			for s in range(0, 11):   # (the ground to the wall within its height: he meets the wall, not its roof)
				var gx: float = WorldTerrain.groundY(S, SimWrap.wrap(x + float(s) * 30.0), lz)
				if gx < base - 60.0 or gx > base + 0.4 * WorldStructures.curH(b):
					flat = false
			if not flat:
				continue
			var y0: float = WorldTerrain.groundY(S, x, lz) + 20.0
			var h0: Dictionary = WorldStructures.sweep(S, WorldStructures.along(S, x, b.x, rx), x, y0, lz, b.x, y0, lz, rx, SimDepth.ry, rz, false)
			if not h0.hit or int(h0.b) != bi or float(h0.t) <= 0.0:   # his way to it is clear of other buildings
				continue
			walks += 1
			tried += 1
			var poly: Array = _corners(b)
			f.state = "locked"
			f.rush = null
			f.x = x
			f.y = y0
			f.z = lz
			f.zT = lz
			f.vx = 0.0
			f.vy = 0.0
			f.vz = 0.0
			f.vzX = 0.0
			f.stunTicks = 0
			var pen: int = 0
			var touched: bool = false
			var top: float = base + WorldStructures.curH(b)
			for k in range(500):
				f.vx = 150.0
				f.vz = 0.0
				SimFighter.stepFighter(S, f, dt)
				if f.y < base - 2.0 * SimDepth.ry or f.y > top:
					continue
				if _satBrute(poly, f.x, f.z, maxf(rx - 0.05, 0.0), maxf(rz - 0.05, 0.0), b):
					pen += 1
				elif _satBrute(poly, f.x, f.z, rx + 0.5, rz + 0.5, b) or absf(f.z - lz) > 0.5:
					touched = true
			inside += pen
			if pen == 0 and touched:
				good += 1
			print("lane walk, %.0f deg, B%d from depth %.0f (in a lane): %d ticks inside the drawn footprint, met it %s, ended %.1f along and %.1f in depth from its centre" % [deg, bi, lz, pen, str(touched), SimWrap.sdx(b.x, f.x), f.z - b.z])
		SimCore.dispose(S)
	ok(tried >= 2 and good == tried, "in a street lane after a swing, a fighter walking into a turned wall is stopped by the drawn wall: %d of %d never inside it and meeting it (%d ticks inside in all)" % [good, tried, inside])


## 5. footIn reads a building's footprint in another frame"""),
("## 6. edge and farEdge, with the body's extents: no jump at a turned footprint's extreme depth, and where a sampled body's box meets it.\n",
 "## 6. edge and farEdge, with the body's extents: no jump at a turned footprint's extreme depth, and where a sampled body's box meets it.\n## 7. In a street lane after a swing, a fighter walking into a turned wall stops at the drawn wall (with World's box-turn-world park).\n"),
]
for a,b in reps:
    n=t.count(a); assert n==1,(n,a[:70]); t=t.replace(a,b)
open(p,"w",encoding="utf-8",newline="").write(t); print("ok")
