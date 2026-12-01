import sys
p=sys.argv[1]; t=open(p,encoding="utf-8",newline="").read()
a_start=t.index("## The strip x where a body moving along x the way of dir")
a_end=t.index("## The slab tests' axes:")
new='''## The face x a body moving along strip x the way of dir (its sign) meets at depth pz. Square: b.x - dir w/2, the square box's own sums.
## Turned: its leading side where its box (SimDepth's half extents) first touches the footprint at that depth. With the body's extents the line
## meets a turned footprint at every depth the body can touch it, its extreme depth included (WorldBrunt.faceZ's): a bare line there touches
## only a corner, and rounding would pick between that corner and the bounding box (Encounter's review, 2026-12-01). It's the square box's
## face at no turn, so it doesn't jump at the first swing; where World's sweep stops the body, so an aim and its contact agree. A depth the body
## can't touch at all reads the whole width along x (span's), as a square box's did at any depth.
static func edge(b, pz: float, dir: float) -> float:
	if square(b):
		return SimWrap.wrap(b.x - dir * b.w * 0.5)
	SimDepth._ensure()
	span(b, pz, SimDepth.rx, SimDepth.rz)
	return SimWrap.wrap(b.x + (lo if dir > 0.0 else hi) + dir * SimDepth.rx)


## ... and the face x where it leaves it: its trailing side where its box last touches the footprint at that depth.
static func farEdge(b, pz: float, dir: float) -> float:
	if square(b):
		return SimWrap.wrap(b.x + dir * b.w * 0.5)
	SimDepth._ensure()
	span(b, pz, SimDepth.rx, SimDepth.rz)
	return SimWrap.wrap(b.x + (hi if dir > 0.0 else lo) - dir * SimDepth.rx)


'''
t=t[:a_start]+new+t[a_end:]
open(p,"w",encoding="utf-8",newline="").write(t); print("ok")
