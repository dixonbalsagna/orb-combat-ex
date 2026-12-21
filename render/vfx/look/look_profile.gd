class_name VfxLookProfile
extends RefCounted
## L3, the Look Profile's trial (docs/vfx/look-l3.md; docs/ep/proposals/look-profile-spec.md): the switch, the catalogue, one look, and the uniform arrays the energy shader reads. Drawing only: nothing here is read by the sim or enters a
## hash. A tolerant reader (LP7): an id it does not know draws the kind's default, a slider out of range is clamped, a sixth layer is not drawn. The switch is data/look/look.json `enabled` (off on main); `?look=<id>` in the web page's address
## or `--look=<id>` on the command line turns it on with that preset, for comparisons.

const DIR: String = "res://data/look/"
const MAX_LAYERS: int = 5
## Layer movement codes (data/look/energy-catalogue.json `behaviours`) and the plain glow finish's code, for near().
const MOVE_JUMP: int = 0
const MOVE_ARC: int = 1
const MOVE_RIPPLE: int = 2
const MOVE_FLOAT: int = 3
const MOVE_RAIN: int = 4
const FINISH_GLOW: int = 0
## Which slider fills which place: B (power, size, speed, amount), C (reach, erratic, vibrate, detail), D (form, spin, colour shift, colour range), E (colour drift, weight, twist, warp).
const IN_B: Array = ["power", "size", "speed", "density"]
const IN_C: Array = ["reach", "erratic", "vibrate", "detail"]
const IN_D: Array = ["form", "spin", "hue", "spread"]

static var _loaded: bool = false
static var _on: bool = false
static var _choice: bool = false      # players may wear their own aura (look.json `choice`): the look's program is warmed at boot for it
static var _by_slot: Dictionary = {}   # slot -> {profile, packed}: a player's own aura (wear())
static var _rev: int = 0               # rises whenever what a slot wears changes, so the view sets its shader again
static var _fighter: String = ""
static var _worn: String = ""
static var _packed: Dictionary = {}
static var _ladder: Array = []
## What each quality level draws when the data file does not say (or cannot be read): low, medium, high.
const LADDER: Array = [{"layers": 3, "octaves": 2, "trail": false, "trail_share": 0.0, "halo": 0.0, "halo_px": 6.0, "halo_sat": 1.0, "halo_cover": 0.0, "jitter": false}, {"layers": 4, "octaves": 3, "trail": true, "trail_share": 0.55, "halo": 0.0, "halo_px": 6.0, "halo_sat": 1.0, "halo_cover": 0.0, "jitter": false}, {"layers": 5, "octaves": 4, "trail": true, "trail_share": 1.0, "halo": 0.0, "halo_px": 6.0, "halo_sat": 1.0, "halo_cover": 0.0, "jitter": true}]


static func warm() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg: Dictionary = _json(DIR + "look.json")
	_on = bool(cfg.get("enabled", false))
	_choice = bool(cfg.get("choice", false))
	_fighter = String(cfg.get("fighter", "PROTAGONIST"))
	_worn = String(cfg.get("look", ""))
	var word: String = _word()
	if word != "":
		_on = true
		_worn = word
	if _on:
		_packed = pack(_json(DIR + "energy-catalogue.json"), _json(DIR + "presets/%s.json" % _worn))
		_on = int(_packed.get("count", 0)) > 0


## For the checks: forget what was read, or force a look (`id` "" turns it off).
static func set_for_test(id: String, fighter: String = "PROTAGONIST") -> void:
	_loaded = true
	_choice = false
	take_off_all()
	_fighter = fighter
	_worn = id
	_packed = pack(_json(DIR + "energy-catalogue.json"), _json(DIR + "presets/%s.json" % id)) if id != "" else {}
	_on = int(_packed.get("count", 0)) > 0


static func reset_for_test() -> void:
	_loaded = false
	_choice = false
	take_off_all()
	_ladder = []


## Whether the look's program is wanted at all: the trial's switch, players' own auras, or someone wearing one.
static func on() -> bool:
	warm()
	return _on or _choice or not _by_slot.is_empty()


## The player in `slot` wears a chosen aura: `pattern` a ready-made look's id, `colour` a colour set's id or "" for the pattern's own; a pattern of "" is the fighter's own glow. Held to the limits
## (VfxAuraChoice). When both players chose the same, the second (slot 1) is drawn told apart. True when the slot wears a look, false when it is the own glow. Call it for each player at each match
## start, and take_off_all() on leaving.
static func wear(slot: int, pattern: String, colour: String = "") -> bool:
	warm()
	_by_slot[slot] = {"choice": VfxAuraChoice.clean({"pattern": pattern, "colour": colour}), "packed": {}}
	_dress()
	return not (_by_slot[slot]["packed"] as Dictionary).is_empty()


## Each worn slot's look from its choice (again whenever one changes: the second player's depends on the first's).
static func _dress() -> void:
	for slot in _by_slot:
		var choice: Dictionary = _by_slot[slot]["choice"]
		var same: bool = slot == 1 and not choice.is_empty() and _by_slot.has(0) and _by_slot[0]["choice"] == choice
		var look: Dictionary = VfxAuraChoice.profile_of(choice, same)
		_by_slot[slot]["packed"] = pack(VfxAuraChoice.catalogue(), look) if not look.is_empty() else {}
	_rev += 1


static func take_off(slot: int) -> void:
	if _by_slot.erase(slot):
		_dress()


static func take_off_all() -> void:
	if not _by_slot.is_empty():
		_by_slot.clear()
		_rev += 1


## Whether a slot draws a player's chosen aura (not the trial's look, not the own glow).
static func chosen(slot: int) -> bool:
	return _by_slot.has(slot) and not (_by_slot[slot]["packed"] as Dictionary).is_empty()


static func rev() -> int:
	return _rev


## What a slot is drawn with: its own, or the trial's.
static func packed_for(slot: int) -> Dictionary:
	warm()
	return _by_slot[slot]["packed"] if chosen(slot) else _packed


static func worn() -> String:
	warm()
	return _worn


static func packed() -> Dictionary:
	warm()
	return _packed


## Whether the fighter in `slot` wears the look (so the old aura is not drawn for him and the energy view is).
static func looked(S: SimState, slot: int) -> bool:
	warm()
	if slot < 0 or slot >= S.fighters.size():
		return false
	if _by_slot.has(slot):
		return chosen(slot)      # a player who chose their own glow has it, whatever the trial's switch says
	return _on and String(S.fighters[slot].id) == _fighter


## The address word (?look=) or command-line word (--look=), only where the game honours its bypass words (UiHud.bypass_allowed, as the blast heads' word does): never on a public page or in a build players get.
static func _word() -> String:
	if not UiHud.bypass_allowed():
		return ""
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("new URLSearchParams(location.search).get('look') || ''", true)
		return _clean_id(str(v))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="):
			return _clean_id(a.substr(7))
	return ""


static func _clean_id(s: String) -> String:
	var out: String = ""
	for ch in s:
		if "abcdefghijklmnopqrstuvwxyz0123456789_".contains(ch):
			out += ch
	return out.substr(0, 40)


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## What a quality level (VfxLook.Q_LOW to Q_HIGH) draws: {layers, octaves, trail, trail_share, echo_oct, halo, halo_px, halo_sat, halo_cover, jitter, fill}. `fill` is the mean of the noise detail left out, which the shader adds back so a cloud covers as much with less detail.
static func detail(quality: int) -> Dictionary:
	if _ladder.is_empty():
		var levels = _json(DIR + "energy-quality.json").get("levels")
		for i in range(3):
			var d: Dictionary = (LADDER[i] as Dictionary).duplicate()
			var name: String = ["low", "medium", "high"][i]
			if levels is Dictionary and levels.get(name) is Dictionary:
				d.merge(levels[name], true)
			d["layers"] = clampi(int(d["layers"]), 1, MAX_LAYERS)
			d["octaves"] = clampi(int(d["octaves"]), 2, 4)
			d["trail_share"] = clampf(float(d.get("trail_share", 1.0 if bool(d["trail"]) else 0.0)), 0.0, 1.0)
			d["trail"] = bool(d["trail"]) and float(d["trail_share"]) > 0.0
			d["echo_oct"] = maxi(2, int(d["octaves"]) - 1)      # the earlier moment of a soft shape is worked out with one octave fewer (two at the least): the trail's cost
			d["jitter"] = bool(d["jitter"])
			d["halo"] = clampf(float(d["halo"]), 0.0, 1.0)
			d["halo_px"] = clampf(float(d["halo_px"]), 1.0, 20.0)
			d["halo_sat"] = clampf(float(d["halo_sat"]), 1.0, 3.0)
			d["halo_cover"] = clampf(float(d["halo_cover"]), 0.0, 1.0)
			d["fill"] = (pow(0.5, float(d["octaves"])) - 0.0625) * 0.5
			_ladder.append(d)
	return _ladder[clampi(quality, 0, 2)]


## A profile and the catalogue to the shader's arrays: {count, A, B, C, D, E (PackedVector4Array), pa, pb, pc, pd (PackedVector3Array), trail}.
static func pack(cat: Dictionary, profile: Dictionary) -> Dictionary:
	var energy: Dictionary = {}
	var parts = profile.get("parts")
	if parts is Dictionary and parts.get("energy") is Dictionary:
		energy = parts["energy"]
	var layers: Array = energy.get("layers", []) if energy.get("layers") is Array else []
	var sliders: Dictionary = {}
	for s in cat.get("sliders", []):
		sliders[String(s["id"])] = s
	var out: Dictionary = {"count": 0, "A": PackedVector4Array(), "B": PackedVector4Array(), "C": PackedVector4Array(), "D": PackedVector4Array(), "E": PackedVector4Array(),
		"pa": PackedVector3Array(), "pb": PackedVector3Array(), "pc": PackedVector3Array(), "pd": PackedVector3Array(), "trail": clampf(float(energy.get("trail", 0.0)), 0.0, 1.0)}
	for k in ["A", "B", "C", "D", "E"]:
		out[k].resize(MAX_LAYERS)
	for k in ["pa", "pb", "pc", "pd"]:
		out[k].resize(MAX_LAYERS)
	var n: int = 0
	for layer in layers:
		if n >= MAX_LAYERS or not (layer is Dictionary):
			continue
		var sl: Dictionary = layer.get("sliders", {}) if layer.get("sliders") is Dictionary else {}
		var shape: Dictionary = _entry(cat, "shapes", String(layer.get("shape", "")), "shape")
		var move: Dictionary = _entry(cat, "behaviours", String(layer.get("behaviour", "")), "behaviour")
		var finish: Dictionary = _entry(cat, "materials", String(layer.get("material", "")), "material")
		var pal: Dictionary = _entry(cat, "palettes", String(layer.get("palette", "")), "palette")
		if shape.is_empty() or move.is_empty() or finish.is_empty() or pal.is_empty():
			continue
		var seed_v: int = clampi(int(floor(absf(float(layer.get("seed", 1))))), 1, 65535)
		out["A"][n] = Vector4(float(shape["code"]), float(move["code"]), float(finish["code"]), float(seed_v))
		out["B"][n] = _four(IN_B, sl, sliders)
		out["C"][n] = _four(IN_C, sl, sliders)
		out["D"][n] = _four(IN_D, sl, sliders)
		out["E"][n] = Vector4(_value("cycle", sl, sliders), 1.0, _value("twist", sl, sliders), _value("warp", sl, sliders))
		for pair in [["pa", "a"], ["pb", "b"], ["pc", "c"], ["pd", "d"]]:
			var v: Array = pal[pair[1]]
			out[pair[0]][n] = Vector3(float(v[0]), float(v[1]), float(v[2]))
		n += 1
	out["count"] = n
	out["near"] = near(out)
	out["lead"] = lead_color(out)
	return out


## The colour of the look's first layer, the middle of its colour range, brightened to a light colour (the floor's glow at fight distance takes it, so a look that is thin at 45 to 90 pixels still has its own colour round the body). A
## look with no layer has none (zero).
static func lead_color(p: Dictionary) -> Vector3:
	if int(p.get("count", 0)) < 1:
		return Vector3.ZERO
	var d: Vector4 = p["D"][0]
	var t: float = d.z + 0.5 * d.w
	var a: Vector3 = p["pa"][0]
	var b: Vector3 = p["pb"][0]
	var c: Vector3 = p["pc"][0]
	var e: Vector3 = p["pd"][0]
	var col := Vector3(a.x + b.x * cos(TAU * (c.x * t + e.x)), a.y + b.y * cos(TAU * (c.y * t + e.y)), a.z + b.z * cos(TAU * (c.z * t + e.z)))
	col = Vector3(clampf(col.x, 0.0, 1.0), clampf(col.y, 0.0, 1.0), clampf(col.z, 0.0, 1.0))
	var hi: float = maxf(col.x, maxf(col.y, col.z))
	if hi < 0.05:
		return Vector3.ZERO
	return col / hi * 0.9


## Whether every layer of a packed look is spent close to the body, so its rectangle may stop at VfxEnergyView.NEAR_REACH (60 world units) instead of REACH (80): docs/vfx/pending/aura-near. A layer that jumps off the body counts
## only as soft glow with its reach slider at 1 or less (the sparks of blue jump-sparks, the look pair taken); one that arcs or clings stops dead by 45 units, under where the fade begins, up to the reach sliders below, at the top
## tier's size. A layer that ripples, floats or rains goes further, so its look keeps 80. A player's own mix is read the same way, layer by layer.
static func near(p: Dictionary) -> bool:
	for i in range(int(p.get("count", 0))):
		var move: int = int(p["A"][i].y)
		var finish: int = int(p["A"][i].z)
		var far: float = p["C"][i].x      # the layer's reach slider
		if move == MOVE_JUMP:
			if finish != FINISH_GLOW or far > 1.0001:
				return false
		elif move == MOVE_ARC:
			if far > 1.3:                 # nothing past 0.41 * reach of a toy unit
				return false
		elif move == MOVE_RIPPLE or move == MOVE_FLOAT or move == MOVE_RAIN:
			return false
		elif far > 1.5:                   # clings: nothing past 0.03 + 0.34 * reach
			return false
	return int(p.get("count", 0)) > 0


static func _entry(cat: Dictionary, kind: String, id: String, default_key: String) -> Dictionary:
	var want: Array = [id, String(cat.get("defaults", {}).get(default_key, ""))]
	for w in want:
		for e in cat.get(kind, []):
			if String(e.get("id", "")) == w:
				return e
	return {}


static func _value(id: String, sl: Dictionary, sliders: Dictionary) -> float:
	var d: Dictionary = sliders.get(id, {})
	return clampf(float(sl.get(id, d.get("def", 0.0))), float(d.get("min", 0.0)), float(d.get("max", 0.0)))


static func _four(ids: Array, sl: Dictionary, sliders: Dictionary) -> Vector4:
	return Vector4(_value(ids[0], sl, sliders), _value(ids[1], sl, sliders), _value(ids[2], sl, sliders), _value(ids[3], sl, sliders))
