class_name UiAura
extends RefCounted
## A player's own aura (docs/ui/aura-step.md): a pattern, which is one of the looks on main (data/look/presets), and a colour, which is a palette of data/look/energy-catalogue.json.
## {} is the fighter's own glow. {"pattern": id, "colour": id or ""} is a chosen one; "" keeps the pattern's own colours. It is a look on this player's screen and the friend's: never the sim,
## never a hash. Netcode sends it in the hello and VFX draws it; whatever arrives from outside goes through clean().

const CATALOGUE := "res://data/look/energy-catalogue.json"
const PRESETS := "res://data/look/presets/%s.json"
const PATTERNS: Array = ["blue_jump_sparks", "black_plasma_waves", "golden_cloud_atom_rain", "orb_first_find"]
const PREF := "aura"
const SLOTS_PREF := "aura_slots"
const SLOTS := 8
## Where a swatch and the sketch sample a palette. Rainbow is sampled lower, so that it shows pink, cyan and yellow and reads as one (Narrative, aura-card-words.md).
const SAMPLE := {"anomaly": [0.0, 0.2, 0.5]}

static var _catalogue: Dictionary = {}
static var _leads: Dictionary = {}   # a pattern's own first palette


static func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


## The patterns that can be picked: those whose look is there to draw.
static func patterns() -> Array:
	return PATTERNS.filter(func(id): return FileAccess.file_exists(PRESETS % id))


static func _palettes() -> Array:
	if _catalogue.is_empty():
		_catalogue = _read(CATALOGUE)
	return _catalogue.get("palettes", [])


static func colours() -> Array:
	return _palettes().map(func(p): return str((p as Dictionary).get("id", "")))


## Any value as an aura that can be worn: an unknown pattern is the fighter's own ({}), an unknown colour is the pattern's own.
static func clean(d) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var p: String = str((d as Dictionary).get("pattern", ""))
	if not patterns().has(p):
		return {}
	var c: String = str((d as Dictionary).get("colour", ""))
	return {"pattern": p, "colour": c if colours().has(c) else ""}


static func mine() -> Dictionary:
	return clean(UiPrefs.get_value(PREF, {}))


static func keep(d: Dictionary) -> void:
	UiPrefs.set_value(PREF, clean(d))


## The eight kept looks, {} for an empty slot. Numbers only: no names are typed.
static func slots() -> Array:
	var saved = UiPrefs.get_value(SLOTS_PREF, [])
	var out: Array = []
	for i in range(SLOTS):
		out.append(clean(saved[i] if saved is Array and i < (saved as Array).size() else {}))
	return out


static func keep_in(i: int, d: Dictionary) -> void:
	var all: Array = slots()
	if i < 0 or i >= SLOTS:
		return
	all[i] = clean(d)
	UiPrefs.set_value(SLOTS_PREF, all)


## A new aura from the patterns and colours that draw, never the one in `not_this`.
static func random(rng: RandomNumberGenerator, not_this: Dictionary) -> Dictionary:
	var all: Array = []
	for p in patterns():
		for c in [""] + colours():
			var d := {"pattern": p, "colour": c}
			if d != not_this:
				all.append(d)
	return all[rng.randi_range(0, all.size() - 1)] if not all.is_empty() else {}


static func pattern_name(id: String) -> String:
	return UiData.t("prompt.aura_pattern_" + (id if id != "" else "own"))


static func colour_name(id: String) -> String:
	return UiData.t("prompt.aura_colour_" + (id if id != "" else "made"))


## One line for the aura: "Fighter's own", "Jump sparks" or "Jump sparks, Gold".
static func label(d: Dictionary) -> String:
	var p: String = str(d.get("pattern", ""))
	var c: String = str(d.get("colour", ""))
	return pattern_name(p) + ("" if p == "" or c == "" else ", " + colour_name(c))


## Three colours across a palette (the shader's cosine gradient), for a sketch or a swatch.
static func shades(colour: String) -> Array:
	for p in _palettes():
		if str((p as Dictionary).get("id", "")) != colour:
			continue
		var out: Array = []
		for t in SAMPLE.get(colour, [0.2, 0.5, 0.8]):
			var v: Array = [0.0, 0.0, 0.0]
			for i in range(3):
				v[i] = clampf(float(p["a"][i]) + float(p["b"][i]) * cos(TAU * (float(p["c"][i]) * t + float(p["d"][i]))), 0.0, 1.0)
			out.append(Color(v[0], v[1], v[2]))
		return out
	return []


## The colours an aura is drawn in: its chosen palette, else the pattern's own first one; `own` (the fighter's glow) when it has no pattern.
static func shades_of(d: Dictionary, own: Color) -> Array:
	var p: String = str(d.get("pattern", ""))
	var c: String = str(d.get("colour", ""))
	if p != "" and c == "":
		if not _leads.has(p):
			var layers: Array = ((_read(PRESETS % p).get("parts", {}) as Dictionary).get("energy", {}) as Dictionary).get("layers", [])
			_leads[p] = str((layers[0] as Dictionary).get("palette", "")) if not layers.is_empty() else ""
		c = str(_leads[p])
	var out: Array = shades(c) if p != "" else []
	return out if not out.is_empty() else [own.darkened(0.25), own, own.lightened(0.35)]


# --- The sketch --------------------------------------------------------------------------------------------------------------

## A still sketch of a fighter wearing an aura, inside `r`: the pattern's shapes in the aura's colours round a plain figure. Nothing moves or flashes. It is a sketch, not the game's drawing.
static func sketch(ci: CanvasItem, r: Rect2, d: Dictionary, own: Color, figure: bool = true) -> void:
	var sh: Array = shades_of(d, own)
	var c: Vector2 = r.get_center()
	var k: float = minf(r.size.x, r.size.y)
	var w: float = maxf(k * 0.014, 1.5)
	var at := func(a: float, rr: float) -> Vector2:
		return c + Vector2(cos(a) * rr * 0.72, sin(a) * rr)
	for i in range(3):
		_disc(ci, c, Vector2(0.30, 0.42) * k * (1.0 - 0.18 * float(i)), Color(sh[0], 0.10 + 0.05 * float(i)))
	match str(d.get("pattern", "")):
		"blue_jump_sparks":
			for i in range(14):
				var p: Vector2 = at.call(TAU * float(i) / 14.0 + (0.2 if i % 2 == 0 else 0.0), k * (0.36 if i % 2 == 0 else 0.45))
				var s: float = k * (0.026 if i % 3 == 0 else 0.018)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.6), p + Vector2(s, 0), p + Vector2(0, s * 1.6), p + Vector2(-s, 0)]), sh[1 + i % 2])
		"black_plasma_waves":
			for n in range(3):
				var pts := PackedVector2Array()
				for i in range(49):
					var a: float = TAU * float(i) / 48.0
					pts.append(at.call(a, k * (0.33 + 0.065 * float(n) + 0.018 * sin(a * 7.0 + float(n) * 1.7))))
				ci.draw_polyline(pts, Color(sh[n], 0.9), w * (1.8 - 0.4 * float(n)), true)
		"golden_cloud_atom_rain":
			for i in range(11):
				var a: float = TAU * float(i) / 11.0
				_disc(ci, at.call(a, k * 0.37), Vector2.ONE * k * (0.07 if i % 2 == 0 else 0.05), Color(sh[i % 3], 0.45))
			for i in range(9):
				var x: float = c.x + (float(i) - 4.0) * k * 0.075
				var y: float = c.y - k * (0.44 - 0.06 * float((i * 5) % 7))
				ci.draw_line(Vector2(x, y), Vector2(x, y + k * 0.07), Color(sh[2], 0.9), w, true)
		"orb_first_find":
			for i in range(9):
				var a: float = TAU * float(i) / 9.0 + 0.3
				var pts := PackedVector2Array()
				for j in range(9):
					var t: float = float(j) / 8.0
					pts.append(at.call(a + 0.75 * t, k * (0.24 + 0.23 * t)))
				ci.draw_polyline(pts, Color(sh[i % 3], 0.95), w, true)
		_:
			_ring(ci, at, k * 0.4, Color(sh[1], 0.85), w * 1.6)
	if not figure:
		return
	var body := Color(0.08, 0.09, 0.13, 1.0)
	var edge := Color(UiLook.col(UiLook.INK), 0.75)
	_disc(ci, c + Vector2(0.0, -k * 0.19), Vector2.ONE * k * 0.058, body)
	var torso := PackedVector2Array([c + Vector2(-0.085, -0.12) * k, c + Vector2(0.085, -0.12) * k, c + Vector2(0.055, 0.06) * k, c + Vector2(-0.055, 0.06) * k])
	ci.draw_colored_polygon(torso, body)
	for side in [-1.0, 1.0]:
		ci.draw_line(c + Vector2(side * 0.04, 0.05) * k, c + Vector2(side * 0.09, 0.27) * k, body, k * 0.055, true)
		ci.draw_line(c + Vector2(side * 0.085, -0.1) * k, c + Vector2(side * 0.14, 0.05) * k, body, k * 0.038, true)
	torso.append(torso[0])
	ci.draw_polyline(torso, edge, 1.0, true)


static func _disc(ci: CanvasItem, c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	ci.draw_colored_polygon(pts, col)


static func _ring(ci: CanvasItem, at: Callable, rr: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in range(41):
		pts.append(at.call(TAU * float(i) / 40.0, rr))
	ci.draw_polyline(pts, col, w, true)
