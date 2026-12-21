class_name VfxAuraChoice
extends RefCounted
## A player's own aura (Orb, LAN playtest of 2026-12-20; docs/vfx/aura-choice.md): a pattern (a ready-made look's id) and a colour (a colour set's id), or {} for the fighter's own glow. clean() is the one
## door for what a saved file or the other player says; profile_of() makes the look it stands for, inside the limits. Drawing only: nothing here is read by the sim or enters a hash.

static var _cat: Dictionary = {}
static var _limits: Dictionary = {}
static var _switch: Dictionary = {}


static func catalogue() -> Dictionary:
	if _cat.is_empty():
		_cat = VfxFindMaker.load_json("energy-catalogue.json")
	return _cat


static func limits() -> Dictionary:
	if _limits.is_empty():
		_limits = VfxFindMaker.load_json("energy-limits.json")
	return _limits


static func _data() -> Dictionary:
	if _switch.is_empty():
		_switch = VfxFindMaker.load_json("look.json")
	return _switch


## The patterns a player may choose, in the order to list them.
static func patterns() -> PackedStringArray:
	return PackedStringArray(_data().get("patterns", []))


## The colours a player may choose, in the order to list them. "" (the pattern's own colours) is always allowed besides.
static func colours() -> PackedStringArray:
	var out := PackedStringArray()
	for e in catalogue().get("palettes", []):
		out.append(String(e["id"]))
	return out


## Anything in; {} (the fighter's own glow) or {"pattern", "colour"} with ids this game has out. An unknown pattern is the own glow, an unknown colour is the pattern's own colours. This is what is
## saved for the match and sent to the other player.
static func clean(choice) -> Dictionary:
	if not choice is Dictionary:
		return {}
	var pattern = choice.get("pattern")
	if not (pattern is String and patterns().has(pattern)):
		return {}
	var colour = choice.get("colour")
	return {"pattern": String(pattern), "colour": String(colour) if colour is String and colours().has(colour) else ""}


## The look a choice stands for, or {} for the own glow. `second`: the other player wears the same choice, so this one is told apart (Game Design, 2026-12-09): the look's first two colours change
## places; where it has only one, that colour gives way to its partner (look.json `partner`), so the two always differ.
static func profile_of(choice, second: bool = false) -> Dictionary:
	var c: Dictionary = clean(choice)
	if c.is_empty():
		return {}
	var look: Dictionary = VfxFindMaker.load_json("presets/%s.json" % c["pattern"])
	var layers: Array = look.get("parts", {}).get("energy", {}).get("layers", [])
	if layers.is_empty():
		return {}
	if c["colour"] != "":
		for layer in layers:
			layer["palette"] = c["colour"]
	if second:
		var first: String = String(layers[0].get("palette", ""))
		var other: String = String(layers[1].get("palette", "")) if layers.size() > 1 else first
		if other == first:
			other = String(_data().get("partner", {}).get(first, first))
		for layer in layers:
			var p: String = String(layer.get("palette", ""))
			if p == first:
				layer["palette"] = other
			elif p == other:
				layer["palette"] = first
	return read(look)


## A look held to the data limits (data/look/energy-limits.json), or {} when there is nothing to draw: at most `maxLayers` layers, catalogue ids (an unknown one draws the default), a seed of 1 to
## 65,535, every slider inside its range, and a layer past the cost left out. The red rule and the rest are the shader's (energy_core.gdshaderinc).
static func read(v) -> Dictionary:
	if not v is Dictionary:
		return {}
	var parts = v.get("parts")
	var energy = parts.get("energy") if parts is Dictionary else null
	var layers = energy.get("layers") if energy is Dictionary else null
	if not layers is Array:
		return {}
	var cat: Dictionary = catalogue()
	var most: float = float(limits().get("cost", {}).get("max", 120))
	var out: Array = []
	var spent: float = 0.0
	for raw in layers:
		if out.size() >= int(limits().get("maxLayers", 5)):
			break
		if not raw is Dictionary:
			continue
		var layer: Dictionary = {}
		for k in VfxFindMaker.KINDS:
			layer[k] = _id_of(cat, VfxFindMaker.KINDS[k], raw.get(k), String(cat.get("defaults", {}).get(k, "")))
		layer["seed"] = clampi(int(floor(minf(absf(_num(raw.get("seed"), 1.0)), 65535.0))), 1, 65535)
		var given = raw.get("sliders")
		var sliders: Dictionary = {}
		for s in cat.get("sliders", []):
			var x: float = _num(given.get(String(s["id"])) if given is Dictionary else null, float(s["def"]))
			sliders[String(s["id"])] = clampf(VfxFindMaker._round3(clampf(x, float(s["min"]), float(s["max"]))), float(s["min"]), float(s["max"]))
		layer["sliders"] = sliders
		var cost: float = VfxFindMaker.layer_cost(layer, limits())
		if spent + cost > most:
			continue
		spent += cost
		out.append(layer)
	if out.is_empty():
		return {}
	return {"schema": "look.profile/1", "id": "lp_00000000", "fighter": "*",
		"parts": {"energy": {"v": 1, "trail": VfxFindMaker._round3(clampf(_num(energy.get("trail"), 0.0), 0.0, 1.0)), "layers": out}}}


static func _num(x, other: float) -> float:
	if (x is float or x is int) and is_finite(float(x)):
		return float(x)
	return other


static func _id_of(cat: Dictionary, kind: String, id, other: String) -> String:
	if id is String:
		for e in cat.get(kind, []):
			if String(e.get("id", "")) == id:
				return id
	return other
