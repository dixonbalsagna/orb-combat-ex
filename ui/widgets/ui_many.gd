class_name UiMany
## The many-body markers (docs/camera/one-v-many.md section 9; docs/ui/hud-spec.md section 61). With more than two bodies in a fight (the Empress and her guards)
## the camera cannot keep every body in the frame; `SplitFrame.many_off` lists the ones it left out as [slot, side] (-1 left, +1 right, 0 above), and in a split as
## [slot, side, pane]: pane (0 or 1) is the player whose half it belongs to and side is that half's side, so the marker stands at that half's own edge, which may be the divider.
## UI draws one steady marker for each, at the picture's edge on that side: a hollow triangle pointing out, with the body's number (a guard is
## 1, 2, 3 ... : slot minus one) in his ring colour when the hub knows him and the plain ink when it does not. Hollow, so it cannot be mistaken for the
## rival's filled pointer. Up to four. Steady: a marker never blinks or pulses, and one that has gone stays for HOLD seconds so a body hovering at the
## frame's edge cannot make it flicker (no more than about two changes a second for a marker, and each is a small shape, never a block).
## On a phone in landscape and in portrait the marker is the compact one (the triangle and the number) and keeps clear of the touch buttons.
## Nothing here when the record has no `many_off` (Camera's many-body framing is off, or only two bodies).

const MAX_MARKS := 4
const HOLD := 1.0   # seconds a marker stays after the camera stops listing it
const EASE := 0.3   # a marker eases in and out over this long


## The bodies the record says are off the frame: [{slot, side, pane}] (pane -1 in one view), at most four, in slot order, de-duplicated. The two principals are never marked here (the ordinary pointer is theirs).
static func listed(sp: Dictionary, skip: Dictionary = {}) -> Array:
	var out: Array = []
	var arr = sp.get("many_off")
	if not (arr is Array):
		return out
	var seen := {}
	for e in (arr as Array):
		if not (e is Array) or (e as Array).size() < 2:
			continue
		var slot: int = int((e as Array)[0])
		var side: int = clampi(int((e as Array)[1]), -1, 1)
		if slot < 2 or seen.has(slot) or skip.has(slot):   # `skip`: the slots with nobody in them (a horde match's away places)
			continue
		seen[slot] = true
		out.append({"slot": slot, "side": side, "pane": clampi(int((e as Array)[2]), 0, 1) if (e as Array).size() > 2 else -1})
	out.sort_custom(func(a, b): return int(a["slot"]) < int(b["slot"]))
	return out.slice(0, MAX_MARKS)


## A marker's size: the small one on a phone (a short landscape screen or portrait), else the usual.
static func compact(lay: UiLayout) -> bool:
	return lay.portrait or lay.vp.y < 500.0


static func mark_size(lay: UiLayout) -> Vector2:
	var k: float = 0.82 if compact(lay) else 1.0
	return Vector2(maxf(46.0 * lay.s, 40.0), maxf(36.0 * lay.s, 32.0)) * k


## The markers to draw: [{slot, side, pos, size, dir, label}]. They stand at the picture's edge, inside the safe margin, never in among the fighters (Orb: nothing on, over or between them). Left and right
## markers stack down that edge from the height of the middle of the fighters' space, outward in turn (one above, one below, ...); an above marker sits along the top. Each is moved along its edge off the
## touch buttons, the planet map, the nameplates, the counters, the planet strip, the captions' places, `avoid` (what the HUD has in its side columns now, and a fighter at the edge) and every other
## marker; only where the whole edge is taken does one stand further in, and no further than the side column is wide.
## In a split a marker stays wholly in its player's half. Where that half's side is the divider, it stands just inside it, as far from the line as from the picture's edge, and moves along the line.
## An above marker there starts from the middle of its own half: along the top of the picture, or just under the divider where the other half lies over this one.
static func marks(lay: UiLayout, sp: Dictionary, skip: Dictionary = {}, avoid: Array = []) -> Array:
	var out: Array = []
	var cz: Rect2 = lay.clear_zone
	var room: Rect2 = lay.safe
	if cz.size.x <= 0.0 or cz.size.y <= 0.0 or room.size.x <= 0.0 or room.size.y <= 0.0:
		return out   # no fighters' space on this screen
	if UiFast.on and listed(sp, skip).is_empty():
		return out   # two bodies in the frame, the usual fight: nothing to place, and the boxes below are not worth building for it
	var sz: Vector2 = mark_size(lay)
	var gap: float = 6.0 * lay.s
	var boxes: Array = avoid.duplicate()
	for k in lay.touch_keys():
		if lay.touch_ctrl.has(k):
			boxes.append(UiTouchControls.rect_of(lay.touch_ctrl[k]).grow(2.0 * lay.s))
	for r in [lay.map, lay.plate[0], lay.plate[1], lay.damage_chip, lay.strip, lay.bark[0], lay.bark[1], lay.pause_btn]:
		if (r as Rect2).size.x > 0.0 and (r as Rect2).size.y > 0.0:
			boxes.append((r as Rect2).grow(gap * 0.5))
	var counts := {}
	var margin: float = maxf(lay.safe.position.x, gap)   # from the picture's edge; the same from the divider
	for e in listed(sp, skip):
		var side: int = int(e["side"])
		var pane: int = int(e["pane"]) if (sp.get("c") is Vector2 and sp.get("n") is Vector2) else -1
		var edge := Vector2i(pane, side)
		var n: int = int(counts.get(edge, 0))
		counts[edge] = n + 1
		var into := Vector2.ZERO   # across the divider into this marker's half (zero in one view)
		var c := Vector2.ZERO
		if pane >= 0:
			c = sp["c"]
			into = (sp["n"] as Vector2).normalized() * (1.0 if pane == 1 else -1.0)
		var along := Vector2.ZERO
		var pos: Vector2
		var dir: Vector2
		var inward: Vector2   # the way in from this marker's edge
		var deep: float      # and how far in it may go
		if side == 0:
			# Above: along the top, from the middle outward in turn.
			var off: float = (float((n + 1) / 2) * (sz.x + gap)) * (1.0 if n % 2 == 1 else -1.0)
			var mid_x: float = room.get_center().x
			var top: float = room.position.y + sz.y * 0.5
			var under_line := false   # the other half lies over this one: its top is the divider
			if pane >= 0 and absf(into.x) >= absf(into.y):
				# Side by side: halfway between the divider (where it crosses the top row) and this half's own edge of the picture.
				mid_x = (c.x - into.y * (top - c.y) / into.x + (room.end.x if into.x > 0.0 else room.position.x)) * 0.5
				along = Vector2(1.0, 0.0)
			elif pane >= 0 and into.y > 0.0:
				under_line = true
				along = Vector2(-into.y, into.x)
			pos = Vector2(mid_x + off, top)
			if under_line:
				pos.y = c.y + (margin + _reach_to_line(into, sz) - into.x * (pos.x - c.x)) / into.y
			dir = Vector2(0.0, -1.0)
			inward = Vector2(0.0, 1.0)
			deep = sz.y * 2.0 if under_line else maxf(cz.position.y - room.position.y, 0.0)
		else:
			var offy: float = (float((n + 1) / 2) * (sz.y + gap)) * (1.0 if n % 2 == 1 else -1.0)
			var ex: float = room.end.x - sz.x * 0.5 if side > 0 else room.position.x + sz.x * 0.5
			var mid: float = cz.get_center().y
			if absf(into.y) > absf(into.x):
				mid = (c.y + (room.end.y if into.y > 0.0 else room.position.y)) * 0.5   # one half over the other: its own middle
			pos = Vector2(ex, mid + offy)
			dir = Vector2(float(side), 0.0)
			inward = Vector2(float(-side), 0.0)
			deep = maxf((room.end.x - cz.end.x) if side > 0 else (cz.position.x - room.position.x), 0.0)
			if into.x * float(side) < -0.5:
				# This side of the half is the divider, not the picture's edge.
				pos.x = c.x + (margin + _reach_to_line(into, sz) - into.y * (pos.y - c.y)) / into.x
				along = Vector2(-into.y, into.x) * (1.0 if into.x > 0.0 else -1.0)
				deep = sz.x + gap
		pos = _free(pos, sz, room, boxes, out, gap, inward, deep, along, c, into, margin if along != Vector2.ZERO else 0.0)
		if pos.x < -1e8:
			continue
		out.append({"slot": int(e["slot"]), "side": side, "pane": pane, "pos": pos, "size": sz, "dir": dir, "label": str(int(e["slot"]) - 1)})
	return out


## `pos` if its rectangle is inside `room` and clear of `boxes` and the markers already placed; else the nearest place along the edge that is; else the same a step further in, up to `deep`; else the
## off-screen sentinel. `along` is the edge's direction when it is not square to `inward` (the divider); with `into` set, the marker keeps `margin` from the line through `c`, on that side of it.
static func _free(pos: Vector2, sz: Vector2, room: Rect2, boxes: Array, placed: Array, gap: float, inward: Vector2, deep: float,
		along: Vector2 = Vector2.ZERO, c_line: Vector2 = Vector2.ZERO, into: Vector2 = Vector2.ZERO, margin: float = 0.0) -> Vector2:
	var step: float = maxf(sz.y * 0.5, 8.0)
	var ok := func(c: Vector2) -> bool:
		var r := Rect2(c - sz * 0.5, sz)
		if not room.grow(0.5).encloses(r):
			return false
		if into != Vector2.ZERO and (c - c_line).dot(into) - _reach_to_line(into, sz) < margin - 0.5:
			return false   # over the divider, in the other player's half
		for b in boxes:
			if r.intersects(b):
				return false
		for m in placed:
			if r.grow(gap * 0.5).intersects(Rect2((m["pos"] as Vector2) - (m["size"] as Vector2) * 0.5, m["size"])):
				return false
		return true
	var c0 := Vector2(clampf(pos.x, room.position.x + sz.x * 0.5, room.end.x - sz.x * 0.5), clampf(pos.y, room.position.y + sz.y * 0.5, room.end.y - sz.y * 0.5))
	if along == Vector2.ZERO:
		along = Vector2(absf(inward.y), absf(inward.x))
	var reach: float = room.size.y if along.y > 0.5 else room.size.x
	var j := 0
	while float(j) * step <= deep:
		var from: Vector2 = c0 + inward * (float(j) * step)
		if ok.call(from):
			return from
		var k := 1
		while float(k) * step <= reach:
			for sgn in [1.0, -1.0]:
				var c: Vector2 = from + along * (float(sgn) * float(k) * step)
				if ok.call(c):
					return c
			k += 1
		j += 1
	return Vector2(-1e9, -1e9)


## How far a marker's corner reaches from its centre toward a line whose normal is `into`.
static func _reach_to_line(into: Vector2, sz: Vector2) -> float:
	return (absf(into.x) * sz.x + absf(into.y) * sz.y) * 0.5


## The markers with the vanished ones held: `keep` maps slot to {m, t}. Returns the markers to draw; `keep` is updated in place.
static func held(ms: Array, keep: Dictionary, now: float) -> Array:
	if UiFast.on and ms.is_empty() and keep.is_empty():
		return []
	var out: Array = []
	# A marker that is new on an edge takes the place of one that has just gone from it: the arrow changed its number, and nothing is held beside it.
	for m in ms:
		if keep.has(int(m["slot"])):
			continue
		for k in keep.keys():
			var was: Dictionary = (keep[k] as Dictionary)["m"]
			if int(was.get("side", 9)) == int(m.get("side", 8)) and int(was.get("pane", -1)) == int(m.get("pane", -1)) and not ms.any(func(q): return int(q["slot"]) == int(k)):
				keep.erase(k)
				break
	var now_slots := {}
	for m in ms:
		keep[int(m["slot"])] = {"m": m, "t": now}
		now_slots[int(m["slot"])] = true
		out.append(m)
	for k in keep.keys():
		if now_slots.has(k):
			continue
		if now - float((keep[k] as Dictionary)["t"]) < HOLD:
			out.append((keep[k] as Dictionary)["m"])
		else:
			keep.erase(k)
	out.sort_custom(func(a, b): return int(a["slot"]) < int(b["slot"]))
	return out.slice(0, MAX_MARKS)


## The markers eased in and out. An arrow that changes its number or its place is the same arrow: it is matched by body first, then by edge, so only a new arrow on an edge eases in and only one fewer eases
## out. `fade` holds what was on the screen ([{m, a}], updated in place). `urgent` (slot to the clock time it lasts until) is a body swinging from behind: its arrow is there at once.
static func eased(ms: Array, fade: Array, dt: float, urgent: Dictionary = {}) -> Array:
	if ms.is_empty() and fade.is_empty():
		return []
	var old: Array = fade.duplicate()
	var from: Array = []
	for m in ms:
		var hit = null
		for e in old:
			if int((e["m"] as Dictionary)["slot"]) == int(m["slot"]):
				hit = e
				break
		if hit != null:
			old.erase(hit)
		from.append(hit)
	for i in ms.size():
		if from[i] != null:
			continue
		var near = null
		for e in old:
			var was: Dictionary = e["m"]
			if int(was["side"]) == int(ms[i]["side"]) and int(was["pane"]) == int(ms[i]["pane"]) and (near == null or (was["pos"] as Vector2).distance_to(ms[i]["pos"]) < ((near["m"] as Dictionary)["pos"] as Vector2).distance_to(ms[i]["pos"])):
				near = e
		if near != null:
			old.erase(near)
			from[i] = near
	fade.clear()
	var out: Array = []
	for i in ms.size():
		var a: float = float(from[i]["a"]) if from[i] != null else 0.0
		a = 1.0 if urgent.has(int(ms[i]["slot"])) else move_toward(a, 1.0, dt / EASE)
		var q: Dictionary = (ms[i] as Dictionary).duplicate()
		q["a"] = a
		fade.append({"m": ms[i], "a": a})
		out.append(q)
	for e in old:
		var a2: float = move_toward(float(e["a"]), 0.0, dt / EASE)
		if a2 > 0.0:
			var q2: Dictionary = (e["m"] as Dictionary).duplicate()
			q2["a"] = a2
			fade.append({"m": e["m"], "a": a2})
			out.append(q2)
	return out


## What the picture depends on: which bodies, on which side, and where (to a whole pixel), and each one's colour.
static func sig(ms: Array, hub: UiEventHub) -> Variant:
	if ms.is_empty():
		return null
	var out: Array = []
	for m in ms:
		var p: Vector2 = m["pos"]
		var mod: UiFighterModel = hub.model(int(m["slot"])) if hub != null else null
		out.append([int(m["slot"]), int(m["side"]), int(p.x), int(p.y), int(float(m.get("a", 1.0)) * 10.0), mod.aura.to_html(false) if mod != null else ""])
	return out


## The markers, drawn in a full-screen layer: a hollow triangle pointing out of the fighters' space, the number inside it.
static func draw(ci: CanvasItem, hub: UiEventHub, ms: Array, s: float, o: Dictionary) -> void:
	var base: float = float(o.get("plate_alpha", 1.0))
	UiText.no_outline = true
	for m in ms:
		var a: float = base * float(m.get("a", 1.0))
		var ink := Color(UiLook.col(UiLook.INK), 0.95 * a)
		var c: Vector2 = m["pos"]
		var sz: Vector2 = m["size"]
		var d: Vector2 = m["dir"]
		var perp := Vector2(-d.y, d.x)
		var mod: UiFighterModel = hub.model(int(m["slot"])) if hub != null else null
		var col: Color = Color(mod.aura, a) if mod != null else ink
		UiIcons.rrect(ci, Rect2(c - sz * 0.5, sz), sz.y * 0.4, Color(UiLook.col(UiLook.SCRIM), 0.7 * a), Color(UiLook.col(UiLook.EDGE), 0.4 * a), 1.2)
		# The triangle at the outward end, hollow, on a dark keyline.
		var hl: float = sz.y * 0.3
		var tc: Vector2 = c + d * (sz.x * 0.5 - sz.y * 0.5) if absf(d.x) > 0.5 else c + d * (sz.y * 0.5 - sz.y * 0.5)
		if absf(d.x) < 0.5:
			tc = c + Vector2(sz.x * 0.28, 0.0)   # above: the triangle points up, to the right of the number
		var tri := PackedVector2Array([tc + d * hl * 1.0, tc - d * hl * 0.6 + perp * hl * 0.9, tc - d * hl * 0.6 - perp * hl * 0.9, tc + d * hl * 1.0])
		ci.draw_polyline(tri, Color(0, 0, 0, 0.75 * a), maxf(3.4, sz.y * 0.1) + 1.6, true)
		ci.draw_polyline(tri, col, maxf(2.2, sz.y * 0.09), true)
		var fs: int = UiText.px(20.0 if sz.y >= 34.0 else 17.0, s)
		var lx: float = c.x - sz.x * 0.18 if absf(d.x) > 0.5 and d.x > 0.0 else (c.x + sz.x * 0.16 if absf(d.x) > 0.5 else c.x - sz.x * 0.2)
		UiText.draw(ci, str(m["label"]), Vector2(lx, c.y + float(fs) * 0.35), fs, ink, 0)
	UiText.no_outline = false
