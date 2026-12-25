class_name RenderCollapse
extends RefCounted
## A fallen building comes down in pieces (docs/rendering/pending/collapse; Orb's playtest of 19 Dec, shots 6 and 17: a tower sank straight down in
## half a second and read as culled). The schedule is VFX's (VfxCollapse.plan, render/vfx/collapse.gd), so the building and its chunks and dust keep
## time: tiers top first, each breaking at its time, dropping under VfxCollapse.G and tipping toward the side away from the blast, gone as it lands on
## World's heap; the part under the tiers that have broken stands whole, cut off at the top of the highest one still standing (PlanetView._set_building,
## its falling tiers drawn from a pool of the building shader's instances). Read only: it reads the sim's building_fall event and writes nothing.

const PATH: String = "res://data/render/collapse.json"

static var on: bool = false   # the data's enabled, or VFX's word (?collapse=1 / --collapse=1; =0 off): main.gd sets it, and VfxHub.collapse_on with it
static var _data: Dictionary = {}


## The data, read once (an empty Dictionary when the file is missing or broken).
static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


## The plan a building_fall event gives: VFX's, from the same numbers VFX reads (its height, width, delay and the side away from the blast).
static func plan_of(e) -> Dictionary:
	var x: float = float(e.x)
	var cx = e.get("cx")
	return VfxCollapse.plan(float(e.depth), float(e.w), float(e.delay), SimWrap.sdx(x if cx == null else float(cx), x))


## The building t seconds into its fall (t from the plan's start: the event's tick plus its delay), its heights scaled by k (the height it was drawn
## at over the plan's): `stand`, the height the standing part is cut at (-1: none stands); `fall`, the tiers in the air, each [tier, bottom, top as they
## stood, how far it has dropped, its tip in radians]; `done` once the last has landed and the plan's time is out. Drops go by VfxCollapse.G times k, so
## a tier lands half into the heap whatever the drawn height. The tip grows as the square of its share of the drop (it starts slowly, as a tier
## that has just broken off).
static func pose(plan: Dictionary, t: float, k: float) -> Dictionary:
	var tiers: Array = plan.get("tiers", [])
	var n: int = tiers.size()
	var broke: int = 0
	while broke < n and t >= float(tiers[broke]["brk"]):
		broke += 1
	var fall: Array = []
	for i in range(broke):
		var tr: Dictionary = tiers[i]
		var brk: float = float(tr["brk"])
		var land: float = float(tr["land"])
		if t >= land:
			continue
		var s: float = maxf(t - brk, 0.0)
		var u: float = clampf(s / maxf(land - brk, 1.0e-3), 0.0, 1.0)
		fall.append([i, float(tr["y0"]) * k, float(tr["y1"]) * k, 0.5 * VfxCollapse.G * k * s * s, float(tr["lean"]) * u * u, float(tr.get("push", 0.0)) * k * s])   # the last: how far it has been shoved along the line (VfxCollapse.struck)
	var stand: float = float(tiers[broke]["y1"]) * k if broke < n else -1.0
	return {"stand": stand, "fall": fall, "done": broke >= n and fall.is_empty() and t >= float(plan.get("dur", 0.0))}
