import sys
p=sys.argv[1]; t=open(p,encoding="utf-8",newline="").read()
reps=[
("\t\t\t_brute(S)\n\t\t\t_rollback(S)\n\t\t\t_footIn(S)\n", "\t\t\t_brute(S)\n\t\t\t_edges(S)\n\t\t\t_rollback(S)\n\t\t\t_footIn(S)\n"),
("## 5. footIn reads a building's footprint in another frame",
 """## 6. edge and farEdge read where the body (SimDepth's half extents) meets a turned footprint: no jump at its extreme depth (WorldBrunt.faceZ's,
## where a bare line touches only a corner: Encounter's review), and the same as a body's box sampled along the line.
func _edges(S: SimState) -> void:
	SimDepth._ensure()
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var n: int = 0
	var jumps: int = 0
	var worstJump: float = 0.0
	var bare: int = 0
	var bareN: int = 0
	var bareGaps: Array = []
	var off: int = 0
	var worstOff: float = 0.0
	var sampled: int = 0
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if absf(b.z) > BAND or SimBox.square(b) or not b.alive:
			continue
		n += 1
		var hz: float = SimBox.halfZ(b)
		for side in [-1.0, 1.0]:
			var zx: float = b.z + side * hz   # an extreme depth: a corner of the footprint, no more
			for dir in [-1.0, 1.0]:
				var e0: float = SimBox.edge(b, zx, dir)
				for nudge in [-1.0e-7, 1.0e-7]:
					var j: float = absf(SimWrap.sdx(e0, SimBox.edge(b, zx + nudge * maxf(1.0, absf(zx)), dir)))
					worstJump = maxf(worstJump, j)
					if j > 0.01:
						jumps += 1
				var f0: float = SimBox.farEdge(b, zx, dir)
				if absf(SimWrap.sdx(f0, SimBox.farEdge(b, zx + 1.0e-7 * maxf(1.0, absf(zx)), dir))) > 0.01:
					jumps += 1
				bareN += 1
				var inMet: bool = SimBox.span(b, zx - side * 1.0e-6, 0.0, 0.0)   # a bare line just inside: the corner
				var inX: float = SimBox.lo if dir > 0.0 else SimBox.hi
				if not SimBox.span(b, zx, 0.0, 0.0):   # ... and at the extreme: met by rounding, or the bounding box
					bare += 1
					if inMet:
						bareGaps.append(absf((SimBox.lo if dir > 0.0 else SimBox.hi) - inX))
		if n % 3 == 0 and sampled < 150:   # against a body's box sampled every 0.25 along the line, at a random depth it can touch
			sampled += 1
			var poly: Array = _corners(b)
			var z: float = b.z + rng.randf_range(-(hz + rz) + 1.0, hz + rz - 1.0)
			var reach: float = SimBox.halfDiag(b.w, b.d) + rx + 10.0
			for dir in [-1.0, 1.0]:
				var first: float = INF
				var last: float = -INF
				var t: float = -reach
				while t <= reach:
					if _satBrute(poly, SimWrap.wrap(b.x + t), z, rx, rz, b):
						first = minf(first, t)
						last = maxf(last, t)
					t += 0.25
				if first > last:
					continue
				var want: float = (first + rx) if dir > 0.0 else (last - rx)   # its leading side where the box first touches
				var got: float = SimWrap.sdx(b.x, SimBox.edge(b, z, dir))
				var e: float = absf(got - want)
				worstOff = maxf(worstOff, e)
				if e > 0.3:
					off += 1
	bareGaps.sort()
	print("edges: %d turned buildings; a bare line at an extreme depth misses by rounding in %d of %d reads, its bounding-box answer then a median %.0f, at most %.0f from the corner (Encounter's finding); edge and farEdge, with the body: worst jump %.2e" % [n, bare, bareN, bareGaps[bareGaps.size() / 2] if bareGaps.size() > 0 else 0.0, bareGaps[bareGaps.size() - 1] if bareGaps.size() > 0 else 0.0, worstJump])
	ok(n > 0 and jumps == 0, "edge and farEdge don't jump at a turned footprint's extreme depth, where a bare line touches only a corner (%d reads; %d jump, worst %.2e)" % [bareN * 3, jumps, worstJump])
	ok(sampled > 0 and off == 0, "edge is where a body's box sampled along the line first meets it, its leading side (%d buildings, %d off, worst %.3f)" % [sampled, off, worstOff])


## 5. footIn reads a building's footprint in another frame"""),
("## 5. footIn, a footprint in another frame, reads what a pose there sets, to the bit.\n",
 "## 5. footIn, a footprint in another frame, reads what a pose there sets, to the bit.\n## 6. edge and farEdge, with the body's extents: no jump at a turned footprint's extreme depth, and where a sampled body's box meets it.\n"),
]
for a,b in reps:
    n=t.count(a); assert n==1,(n,a[:70]); t=t.replace(a,b)
open(p,"w",encoding="utf-8",newline="").write(t); print("ok")
