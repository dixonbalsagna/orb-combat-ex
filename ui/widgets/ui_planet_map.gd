class_name UiPlanetMap
extends RefCounted
## The planet map (docs/ui/planet-map.md; the stand-in's page docs/ep/proposals/pile-on-feel.md section 3): a globe at the foot of the screen with a red line where you have flown, the ring you are on as a faint
## loop, and the cities as specks. No enemies, labels, numbers or arrows. The planet's land under it is UiGlobeLand's.
##
## Where a body is on the planet is read from the sim's own line (S.frame: a great circle, the point at strip x0 and the heading there), the same sums SimField.placeIn does, done here so that nothing in the
## sim is called or written: the line turns when the ring swings, so the trail follows the real path. A world with no line (the hand-made arena, an older planet) has no map. Display only, in single floats.
##
## `feed` is what the sim says now: {"tick", "seed", "marks": [{"slot", "dir"}] (who is on the map), "paths": [{"slot", "dir", "out"}] (whose flight is drawn), "ring": [point, heading] (the line), "calls": [dir],
## "places": [{"dir", "city"}]}. `state` is the map's own memory
## (the trails and which way the globe faces). Nothing pulses or fades.

const SIZES: Dictionary = {"small": 1.0 / 7.0, "medium": 0.2, "large": 0.25}   # the disc's width as a share of the screen's height ...
const MOST_AREA := 0.027                    # ... and never more than this share of the screen's area (the turning globe stays under the 2.8% a flash needs): Large is trimmed below a quarter on most screens
const LAP := TAU                            # the newest lap's worth of flight is drawn full width, older flight thinner
const TURN_MOST := 2.1                      # the globe never turns faster than this, radians a second
const SAMPLE_TICKS := 8
const MAX_TRAIL := 700                      # points kept in one trail; when full the older half is thinned to every other point, so the whole match is always there
const STEP_COS := 0.999945                  # a new point once the body has moved 0.6 degrees
const BREAK_COS := 0.9063                   # a jump of more than 25 degrees between samples is not flight (a return from out, a new place): the line breaks there
const NEW_MATCH_TICKS := 120                # the tick running back further than this is a new match (a network rollback runs back less)
const EASE := 6.0                           # how quickly the globe turns to face the fight, per second
const REDUCED_STEP_COS := 0.819             # Reduce motion: the globe holds still until the fight is 35 degrees from its middle, then turns in one cut
const TRAIL := Color(0.96, 0.20, 0.16)
const TRAIL_SAFE := Color("#ffd23f")        # Color-blind mode protan or deutan: the red reads as plains, desert and forest there (Accessibility, planet-map-read.md)
const APART_COS := -0.17365                 # two marks: the globe faces the middle of the pair until they are 100 degrees apart,
const NEAR_COS := 0.17365                   # and goes back to the pair only under 80, so a pair swaying about a quarter turn never flips it
const UNDER := Color(0.0, 0.0, 0.0, 0.7)


## The flown line's colour: Orb's red, or the light yellow under the protan and deutan presets.
static func trail_color() -> Color:
	return TRAIL_SAFE if (UiLook.vision == "protan" or UiLook.vision == "deutan") else TRAIL


static func diameter(vp: Vector2, size_key: String) -> float:
	if not SIZES.has(size_key):
		return 0.0
	return floorf(minf(float(SIZES[size_key]) * vp.y, sqrt(MOST_AREA * 4.0 / PI * vp.x * vp.y)))


## The planet direction of strip (x, z) on the sim's line: SimField.placeIn's sums, read only.
static func dir_of(frame, x: float, z: float) -> Vector3:
	var a: float = SimWrap.sdx(float(frame.x0), x) / SimField.R
	var p := Vector3(frame.px, frame.py, frame.pz)
	var t := Vector3(frame.tx, frame.ty, frame.tz)
	var q: Vector3 = p * cos(a) + t * sin(a)
	if z != 0.0:
		var b: float = z / SimField.R
		q = q * cos(b) + t.cross(p) * sin(b)
	return q.normalized()


## What the sim says now. The people are on the map and their flights are drawn (two at most), never an enemy the computer drives; with nobody playing, the first two are on it and the first one's flight is drawn.
## `calls` are strip x places (a partner on his brink in the other fight). {} where there is no line.
static func feed(S, calls: Array = []) -> Dictionary:
	if S == null or S.frame == null or SimField.R <= 0.0:
		return {}
	var fr = S.frame
	var n: int = S.fighters.size()
	var people: Array = []
	for i in range(n):
		var f = S.fighters[i]
		if f.ai == null and (f.hd == null or f.hd.kind == 0) and people.size() < 2:
			people.append(i)
	var shown: Array = [0, 1] if people.is_empty() else people.duplicate()
	var paths: Array = people if not people.is_empty() else [0]
	var out := {"tick": int(S.tick), "seed": int(fr.seed), "marks": [], "paths": [], "calls": [], "ring": [Vector3(fr.px, fr.py, fr.pz), Vector3(fr.tx, fr.ty, fr.tz)]}
	for i in range(shown.size()):
		var k: int = int(shown[i])
		if k < n and not S.fighters[k].out:
			out["marks"].append({"slot": i, "dir": dir_of(fr, float(S.fighters[k].x), float(S.fighters[k].z))})
	for k2 in paths:
		if int(k2) < n:
			var g = S.fighters[int(k2)]
			out["paths"].append({"slot": int(k2), "dir": dir_of(fr, float(g.x), float(g.z)), "out": bool(g.out)})
	for cx in calls:
		out["calls"].append(dir_of(fr, float(cx), 0.0))
	return out


## Add the flights' places to their trails when a sample is due; returns true when a trail changed.
static func sample(state: Dictionary, feed_now: Dictionary) -> bool:
	if feed_now.is_empty():
		return false
	var tick: int = int(feed_now.get("tick", 0))
	var seed: int = int(feed_now.get("seed", 0))
	if state.has("tick") and (seed != int(state.get("seed", seed)) or tick < int(state["tick"]) - NEW_MATCH_TICKS):
		state.clear()
	state["seed"] = seed
	if state.has("tick") and tick - int(state["tick"]) < SAMPLE_TICKS:
		return false
	state["tick"] = tick
	var trails: Dictionary = state.get("trails", {})
	var gaps: Dictionary = state.get("gaps", {})
	var changed := false
	for p in feed_now.get("paths", []):
		var k: int = int((p as Dictionary)["slot"])
		if bool((p as Dictionary).get("out", false)):
			gaps[k] = true
			continue
		var d: Vector3 = (p as Dictionary)["dir"]
		var tr: PackedVector3Array = trails.get(k, PackedVector3Array())
		if tr.is_empty():
			tr.append(d)
		else:
			var along: float = tr[tr.size() - 1].dot(d)
			if bool(gaps.get(k, false)) or along < BREAK_COS:
				tr.append(Vector3.ZERO)   # the break
				tr.append(d)
			elif along < STEP_COS:
				tr.append(d)
			else:
				continue
		gaps[k] = false
		if tr.size() > MAX_TRAIL:
			tr = _thin(tr)
		trails[k] = tr
		changed = true
	state["trails"] = trails
	state["gaps"] = gaps
	if changed:
		var older: Dictionary = {}
		for k3 in trails:
			older[k3] = lap_start(trails[k3])
		state["older"] = older
	return changed


## The index where the newest lap's worth of a trail begins (0 while it has not flown a lap).
static func lap_start(tr: PackedVector3Array) -> int:
	var flown: float = 0.0
	var i: int = tr.size() - 1
	while i > 0:
		if tr[i] != Vector3.ZERO and tr[i - 1] != Vector3.ZERO:
			flown += acos(clampf(tr[i].dot(tr[i - 1]), -1.0, 1.0))
			if flown >= LAP:
				return i
		i -= 1
	return 0


## The older half with every other point (the breaks all kept), the newer half whole.
static func _thin(tr: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var half: int = tr.size() / 2
	var odd := false
	for i in range(half):
		if tr[i] == Vector3.ZERO or i == 0 or tr[i - 1] == Vector3.ZERO:
			out.append(tr[i])
			odd = false
			continue
		odd = not odd
		if not odd:
			out.append(tr[i])
	out.append_array(tr.slice(half))
	return out


## Which way the globe faces, as the basis (right, up, toward the player): the middle of the marks, or the first flight's own place once they are far apart (APART_COS, back under NEAR_COS). It turns there smoothly
## (in one cut under Reduce motion), and its "up" is carried along, so crossing a pole never spins the map.
static func view(state: Dictionary, feed_now: Dictionary, dt: float, reduced: bool) -> Basis:
	var marks: Array = feed_now.get("marks", [])
	var paths: Array = feed_now.get("paths", [])
	var target: Vector3 = state.get("c", Vector3(0.0, 0.0, 1.0))
	var mine: Vector3 = (paths[0] as Dictionary)["dir"] if not paths.is_empty() else target
	if not marks.is_empty():
		var sum := Vector3.ZERO
		var least := 1.0
		for m in marks:
			var d: Vector3 = (m as Dictionary)["dir"]
			least = minf(least, d.dot((marks[0] as Dictionary)["dir"]))
			sum += d
		var apart: bool = least < (NEAR_COS if bool(state.get("apart", false)) else APART_COS)
		state["apart"] = apart
		target = mine if apart else sum.normalized()
	elif not paths.is_empty():
		target = mine
	var c: Vector3 = state.get("c", target)
	if not state.has("c"):
		c = target
	elif reduced:
		if c.dot(target) < REDUCED_STEP_COS:
			c = target
	elif dt > 0.0 and c.dot(target) < 0.9999995:
		var angle: float = acos(clampf(c.dot(target), -1.0, 1.0))
		var axis: Vector3 = c.cross(target)
		if axis.length() < 0.0001:
			axis = state.get("up", Vector3.UP)   # straight behind: any way round, always the same one
			axis -= c * axis.dot(c)
		c = c.rotated(axis.normalized(), minf(angle * (1.0 - exp(-EASE * dt)), TURN_MOST * dt)).normalized()
	var up: Vector3 = state.get("up", Vector3.UP)
	up -= c * up.dot(c)
	if up.length() < 0.1:
		up = Vector3.RIGHT - c * c.x
	up = up.normalized()
	state["c"] = c
	state["up"] = up
	return Basis(up.cross(c).normalized(), up, c)


## A planet direction on the disc: x right and y down in -1..1, z above 0 on the near side.
static func project(d: Vector3, v: Basis) -> Vector3:
	return Vector3(d.dot(v.x), -d.dot(v.y), d.dot(v.z))


## Where a mark goes: on its place on the near side, pinned to the rim in its direction when it is round the back. {at, dir, far}.
static func call_point(d: Vector3, v: Basis, c: Vector2, r: float) -> Dictionary:
	var q: Vector3 = project(d, v)
	var flat := Vector2(q.x, q.y)
	var dir: Vector2 = flat.normalized() if flat.length() > 0.001 else Vector2(0.0, -1.0)
	if q.z <= 0.02:
		return {"at": c + dir * r, "dir": dir, "far": true}
	return {"at": c + flat * r, "dir": dir, "far": false}


## The call's mark: a steady triangle (a shape beside the circle and the diamond), pointing down at the place, or out from the rim when it is round the back.
static func _call_mark(ci: CanvasItem, cp: Dictionary, size: float) -> void:
	var pointing: Vector2 = cp["dir"] if bool(cp["far"]) else Vector2(0.0, 1.0)
	var nrm := Vector2(-pointing.y, pointing.x)
	var tip: Vector2 = cp["at"]
	var bc: Vector2 = tip - pointing * size * 1.7
	var tri := PackedVector2Array([tip, bc + nrm * size, bc - nrm * size])
	UiIcons.fill_poly(ci, tri, Color(UiLook.col(UiLook.INK)))
	ci.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.0, 0.0, 0.0, 0.85), 1.5, true)


## The redraw key: anything that would move by a pixel.
static func sig(state: Dictionary, feed_now: Dictionary, v: Basis, rect: Rect2) -> Array:
	var r: float = rect.size.x * 0.5
	var key: Array = [Vector2i(rect.position), int(rect.size.x), Vector3i((v.z * r).round()), Vector3i((v.y * r).round())]
	var trails: Dictionary = state.get("trails", {})
	for k in trails:
		var tr: PackedVector3Array = trails[k]
		key.append(tr.size())
		key.append(Vector3i((tr[tr.size() - 1] * r).round()))
	for m in feed_now.get("marks", []):
		key.append(Vector3i(((m as Dictionary)["dir"] * r).round()))
	for lv in feed_now.get("ring", []):
		key.append(Vector3i(((lv as Vector3) * r).round()))
	for cd in feed_now.get("calls", []):
		key.append(Vector3i((cd * r).round()))
	return key


## The ring you are on, as points round the great circle the sim's line is (empty with none).
static func ring_points(feed_now: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	var line: Array = feed_now.get("ring", [])
	if line.size() == 2:
		for i in range(97):
			var a: float = float(i) / 96.0 * TAU
			out.append((line[0] as Vector3) * cos(a) + (line[1] as Vector3) * sin(a))
	return out


# --- The whole flight, large, on the match-over card (features.json planet_map_over) -----------------------------------------

const OVER_LEAST := 96.0   # a globe smaller than this says nothing: the card keeps its facts and has no map

## Where it may go on the Rail's match-over card `p` (UiPause.plan), best first: a card holding two globes side by side (the side the flight ended on, and the far side), so the whole of it shows with nothing
## turning. First at the right under the match's facts; then the other places it can stand aside to when a body is under it (lower, then beside the rail); then the same four, smaller. `floor_y` is the lowest it
## may reach (the speech lanes' top). Each is {card, boxes: [Rect2, Rect2], title, fs, cs, offset}; none where it does not fit.
static func over_spots(vp: Vector2, p: Dictionary, floor_y: float) -> Array:
	if not p.has("rail") or bool(p.get("confirm", false)):
		return []
	var cs: float = float(p["cs"])
	var pad: float = float(p["pad"])
	var gap: float = float(p["gap"])
	var rail: Rect2 = p["card"]
	var facts: Rect2 = p["detail_card"]
	var top: float = facts.end.y + gap * 2.0 if bool(p["has_card"]) else facts.position.y
	var fs: int = int(p["fs_kicker"])
	var head: float = UiText.height(fs) * 1.5
	var between: float = maxf(16.0 * cs, 10.0)
	var most: float = floorf(minf(minf(floor_y - top - head - pad * 2.0, (vp.x * 0.42 - pad * 2.0 - between) * 0.5), vp.y * 0.30))
	if most < OVER_LEAST:
		return []
	var margin: float = maxf(vp.x * 0.03, 16.0)
	var title: String = UiData.t("prompt.over_map")
	var offset: float = (1.0 - float(p["slide"])) * (vp.x - rail.size.x)
	var out: Array = []
	for d in [most, floorf(most * 0.7)]:
		if d < OVER_LEAST:
			continue
		var w: float = maxf(d * 2.0 + between + pad * 2.0, UiText.width(title.to_upper(), fs) + pad * 2.0)
		var h: float = head + d + pad * 2.0
		for x0 in [vp.x - margin - w, rail.end.x + gap * 2.0]:
			for y0 in [top, floor_y - h]:
				var card := Rect2(x0, y0, w, h)
				if card.position.x < rail.end.x + gap or card.end.x > vp.x - margin + 0.5 or card.position.y < 0.0 or card.end.y > floor_y + 0.5 or (bool(p["has_card"]) and card.intersects(facts)):
					continue
				var x: float = card.position.x + (w - d * 2.0 - between) * 0.5
				var boxes: Array = [Rect2(x, card.position.y + pad + head, d, d), Rect2(x + d + between, card.position.y + pad + head, d, d)]
				out.append({"card": card, "boxes": boxes, "title": title, "fs": fs, "cs": cs, "offset": offset})
	return out


## The best place, or {} where it does not fit at all.
static func over_plan(vp: Vector2, p: Dictionary, floor_y: float) -> Dictionary:
	var spots: Array = over_spots(vp, p, floor_y)
	return spots[0] if not spots.is_empty() else {}


## The place to stand, given the bodies on the screen: `now` if nothing is under it, else the first with nothing under it, else -1 (not drawn).
static func over_pick(spots: Array, bodies: Array, now: int) -> int:
	var order: Array = [now] if (now >= 0 and now < spots.size()) else []
	order.append_array(range(spots.size()))
	for i in order:
		var card: Rect2 = spots[i]["card"]
		if not bodies.any(func(b): return (b as Rect2).size.x > 0.0 and card.intersects(b)):
			return i
	return -1


## What the two globes show: the same map's memory, a mark where each flight ended, and the two ways to face the planet. {} with no flight kept.
static func over_scene(state: Dictionary, places: Array) -> Dictionary:
	var trails: Dictionary = state.get("trails", {})
	var marks: Array = []
	for k in trails:
		var tr: PackedVector3Array = trails[k]
		if not tr.is_empty():
			marks.append({"slot": marks.size(), "dir": tr[tr.size() - 1]})
	if marks.is_empty():
		return {}
	var c: Vector3 = marks[0]["dir"]
	var up: Vector3 = state.get("up", Vector3.UP)
	up -= c * up.dot(c)
	if up.length() < 0.1:
		up = Vector3.RIGHT - c * c.x
	up = up.normalized()
	var right: Vector3 = up.cross(c).normalized()
	return {"feed": {"marks": marks, "paths": [], "calls": [], "places": places, "pin": false}, "views": [Basis(right, up, c), Basis(-right, up, -c)]}


## The near-side runs of a trail as screen polylines.
static func runs(tr: PackedVector3Array, v: Basis, c: Vector2, r: float) -> Array:
	var local: PackedVector3Array = tr * Transform3D(v, Vector3.ZERO)   # into the view's own axes, in one native pass
	var out: Array = []
	var cur := PackedVector2Array()
	for i in range(local.size()):
		var q: Vector3 = local[i]
		if q.z > 0.02 and tr[i] != Vector3.ZERO:
			cur.append(Vector2(c.x + q.x * r, c.y - q.y * r))
		elif not cur.is_empty():
			if cur.size() > 1:
				out.append(cur)
			cur = PackedVector2Array()
	if cur.size() > 1:
		out.append(cur)
	return out


## The marks one globe draws: [{pos, size, slot}]. One where two are together; a mark round the back is pinned to the rim, smaller, unless the feed says not to (`pin` false: the match-over card, where the other
## globe is showing that side).
static func marks_shown(feed_now: Dictionary, v: Basis, c: Vector2, r: float) -> Array:
	var tiny: float = maxf(r * 0.1, 3.0)
	var out: Array = []
	for m in feed_now.get("marks", []):
		var at: Dictionary = call_point((m as Dictionary)["dir"], v, c, r - tiny)
		if bool(at["far"]) and not bool(feed_now.get("pin", true)):
			continue
		var pos: Vector2 = at["at"]
		var together := false
		for o in out:
			together = together or pos.distance_to(o["pos"]) < tiny * 1.2
		if not together:
			out.append({"pos": pos, "size": tiny * (0.7 if bool(at["far"]) else 1.0), "slot": int((m as Dictionary)["slot"])})
	return out


## Draw the trails, the marks and the rim over the land.
static func draw(ci: CanvasItem, rect: Rect2, state: Dictionary, feed_now: Dictionary, v: Basis, s: float) -> void:
	if rect.size.x <= 0.0 or feed_now.is_empty():
		return
	var r: float = rect.size.x * 0.5
	var c: Vector2 = rect.get_center()
	var ink := Color(UiLook.col(UiLook.INK))
	var w: float = maxf(r * 0.04, 2.0)
	var trails: Dictionary = state.get("trails", {})
	# The cities, faint specks (standing or not: the map counts nothing), then the ring you are on.
	for pl in feed_now.get("places", []):
		var q: Vector3 = project((pl as Dictionary)["dir"], v)
		if q.z > 0.05:
			ci.draw_circle(c + Vector2(q.x, q.y) * (r - w), maxf(r * (0.022 if bool((pl as Dictionary).get("city", false)) else 0.012), 1.0), Color(ink, 0.4))
	for loop in runs(ring_points(feed_now), v, c, r - w):
		ci.draw_polyline(loop, Color(ink, 0.38), maxf(r * 0.016, 1.0), true)
	var live: Dictionary = {}   # where each flight is now: the line reaches its mark between samples
	for p in feed_now.get("paths", []):
		if not bool((p as Dictionary).get("out", false)):
			live[int((p as Dictionary)["slot"])] = (p as Dictionary)["dir"]
	for k in trails:
		var tr: PackedVector3Array = (trails[k] as PackedVector3Array).duplicate()
		if live.has(k) and not tr.is_empty() and tr[tr.size() - 1].dot(live[k]) > BREAK_COS:
			tr.append(live[k])
		var from: int = clampi(int((state.get("older", {}) as Dictionary).get(k, 0)), 0, maxi(tr.size() - 1, 0))
		var flown: Color = trail_color()
		if from > 0:
			var thin: float = maxf(w * 0.45, 1.0)
			var older: Array = runs(tr.slice(0, from + 1), v, c, r - w)
			for old in older:
				ci.draw_polyline(old, UNDER, thin + 2.0, true)   # older flight is dark-edged too, 1 px a side
			for old2 in older:
				ci.draw_polyline(old2, flown, thin, true)
		var lines: Array = runs(tr.slice(from), v, c, r - w)
		for line in lines:
			ci.draw_polyline(line, UNDER, w + maxf(r * 0.04, 2.0), true)
		for line2 in lines:
			ci.draw_polyline(line2, flown, w, true)
	# The marks: a circle for the first, a diamond for the second; one when they are together; smaller and on the rim when round the back.
	var tiny: float = maxf(r * 0.1, 3.0)
	for m in marks_shown(feed_now, v, c, r):
		var pos: Vector2 = m["pos"]
		var size: float = m["size"]
		if int(m["slot"]) == 0:
			ci.draw_circle(pos, size * 1.35, Color(0.0, 0.0, 0.0, 0.85))
			ci.draw_circle(pos, size, ink)
		else:
			var d: float = size * 1.3
			var dia := PackedVector2Array([pos + Vector2(0, -d), pos + Vector2(d, 0), pos + Vector2(0, d), pos + Vector2(-d, 0)])
			ci.draw_colored_polygon(dia, ink)
			ci.draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), Color(0.0, 0.0, 0.0, 0.85), 1.5, true)
	if UiData.feature("brink_mark"):
		for cd in feed_now.get("calls", []):
			_call_mark(ci, call_point(cd, v, c, r), tiny * 1.1)
	var rim: float = maxf(2.5 * s, 2.5)
	ci.draw_arc(c, r - rim * 0.5, 0.0, TAU, 64, Color(0.0, 0.0, 0.0, 0.8), rim, true)   # inside the box: the globe is no bigger than its size says
	ci.draw_arc(c, r - rim, 0.0, TAU, 64, Color(UiLook.col(UiLook.EDGE), 0.75), maxf(1.2 * s, 1.2), true)
