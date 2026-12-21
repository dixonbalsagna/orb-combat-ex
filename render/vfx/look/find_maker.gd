class_name VfxFindMaker
extends RefCounted
## A find (Game Design, rulings 2026-12-19 section 11.2; docs/vfx/finds.md): a whole glow made from a planet's seed, deterministic, always inside the limits, reaching further for a longer story. A find
## is a Look Profile (docs/ep/proposals/look-profile-spec.md: `look.profile/1`), made only of entries the catalogue has. The same seed and reach give the same find on every machine: the sim's own
## random numbers and cosine, no engine trigonometry, no clock. Data: data/look/find.json (the reach dial), data/look/energy-limits.json (what no glow may exceed), data/look/energy-catalogue.json.
## Pure: it reads dictionaries and returns one. Nothing here reads or writes the sim.

const DIR: String = "res://data/look/"
const KINDS: Dictionary = {"shape": "shapes", "behaviour": "behaviours", "material": "materials", "palette": "palettes"}
const TIERS: Array = ["common", "rare", "exotic", "mythic"]


static func load_json(name: String) -> Dictionary:
	var path: String = DIR + name
	if not FileAccess.file_exists(path):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## The find of a planet: `seed` the planet's, `reach` 0 (the shortest story) to 1 (the longest). A layer that would take the look outside the limits (a red colour, or past the cost) is rolled again on
## its own, so one bad layer does not cost the others; a layer that cannot be made inside after `tries` rolls is left out, and a find always has at least one.
static func make(seed: int, reach: float, cat: Dictionary, cfg: Dictionary, limits: Dictionary) -> Dictionary:
	var r: float = clampf(reach, 0.0, 1.0)
	var rng := SimRng.new(SimRng.deriveSeed(seed, "vfx.find"))
	var tries: int = maxi(int(cfg.get("tries", 40)), 1)
	var lc: Dictionary = cfg.get("layers", {})
	var lo: int = int(lc.get("minLow", 1)) if r < float(lc.get("minHighAt", 0.3)) else int(lc.get("minHigh", 2))
	var hi: int = clampi(int(floorf(lerpf(float(lc.get("maxLow", 2)), float(lc.get("maxHigh", 5)), r) + 0.5)), lo, int(limits.get("maxLayers", 5)))
	var n: int = lo + mini(int(rng.next() * float(hi - lo + 1)), hi - lo)
	var most: float = float(limits.get("cost", {}).get("max", 120))
	var layers: Array = []
	var spent: float = 0.0
	for i in range(n):
		for attempt in range(tries):
			var layer: Dictionary = _roll_layer(r, rng, cat, cfg)
			var c: float = layer_cost(layer, limits)
			if spent + c <= most and not layer_red(layer, cat, limits):
				layers.append(layer)
				spent += c
				break
	if layers.is_empty():
		var sliders: Dictionary = {}
		for sl in cat.get("sliders", []):
			sliders[String(sl["id"])] = float(sl["def"])
		var d: Dictionary = cat.get("defaults", {})
		layers.append({"shape": d.get("shape"), "behaviour": d.get("behaviour"), "material": d.get("material"), "palette": d.get("palette"), "seed": 1, "sliders": sliders})
	var trail: float = _round3(rng.range_(0.0, float(cfg.get("trailHigh", 0.8)) * r))
	return {"schema": "look.profile/1", "id": "lp_%08x" % (SimRng.deriveSeed(seed, "vfx.find.id") & 0xFFFFFFFF), "fighter": "*",
		"parts": {"energy": {"v": 1, "trail": trail, "layers": layers}}}


## The entries a reach may take from: its tiers, and the second batch once the reach allows it (catalogue entries marked `"batch": 2`).
static func open_entries(cat: Dictionary, kind: String, reach: float, cfg: Dictionary) -> Array:
	var at: Dictionary = cfg.get("tierAt", {})
	var batch_at: float = float(cfg.get("batch2At", 0.6))
	var out: Array = []
	for e in cat.get(kind, []):
		if reach + 1e-9 < float(at.get(String(e.get("tier", "common")), 0.0)):
			continue
		if int(e.get("batch", 1)) > 1 and reach + 1e-9 < batch_at:
			continue
		out.append(e)
	return out


## One entry, leaning toward the rarer ones the reach allows.
static func _pick(list: Array, rng: SimRng, lean: float) -> String:
	var total: float = 0.0
	for e in list:
		total += 1.0 + float(maxi(TIERS.find(String(e.get("tier", "common"))), 0)) * lean
	var x: float = rng.next() * total
	for e in list:
		x -= 1.0 + float(maxi(TIERS.find(String(e.get("tier", "common"))), 0)) * lean
		if x <= 0.0:
			return String(e["id"])
	return String(list[list.size() - 1]["id"])


## A slider's range at a reach: round its default, a share of the way to each end of the catalogue's range.
static func slider_span(s: Dictionary, reach: float, cfg: Dictionary) -> Array:
	var w: float = lerpf(float(cfg.get("widthLow", 0.3)), float(cfg.get("widthHigh", 1.0)), reach)
	var def: float = float(s["def"])
	return [def - (def - float(s["min"])) * w, def + (float(s["max"]) - def) * w]


static func _round3(v: float) -> float:
	return floorf(v * 1000.0 + 0.5) / 1000.0


static func _roll_layer(r: float, rng: SimRng, cat: Dictionary, cfg: Dictionary) -> Dictionary:
	var lean: float = float(cfg.get("rareLean", 1.2))
	var damp_chance: float = float(cfg.get("dampChance", 0.6))
	var damp: float = float(cfg.get("damp", 0.3))
	var layer: Dictionary = {}
	for k in KINDS:
		layer[k] = _pick(open_entries(cat, KINDS[k], r, cfg), rng, lean)
	layer["seed"] = 1 + int(rng.next() * 65535.0) % 65535
	var sliders: Dictionary = {}
	for s in cat.get("sliders", []):
		var span: Array = slider_span(s, r, cfg)
		sliders[String(s["id"])] = _round3(rng.range_(span[0], span[1]))
	# visible: a find is never faint; and the jitters are calmed most of the time
	sliders["power"] = _round3(rng.range_(float(cfg.get("powerMin", 0.55)), 1.0))
	for calm in ["erratic", "vibrate"]:
		if rng.next() < damp_chance:
			sliders[calm] = _round3(float(sliders.get(calm, 0.0)) * damp)
	layer["sliders"] = sliders
	return layer


## What a layer costs, in the spec's units (its shape and finish; "runs backward" doubles).
static func layer_cost(layer: Dictionary, limits: Dictionary) -> float:
	var c: Dictionary = limits.get("cost", {})
	var other: float = float(c.get("other", 1))
	var cost: float = 0.0
	for k in ["shape", "material", "behaviour"]:
		var table: Dictionary = c.get(k + "s", {})
		cost += float(table.get(String(layer.get(k, "")), other if k == "shape" else 0.0))
	if String(layer.get("behaviour", "")) == "rewind":
		cost *= float(c.get("rewindTimes", 2))
	return cost


static func cost(p: Dictionary, limits: Dictionary) -> float:
	var total: float = 0.0
	for layer in p.get("parts", {}).get("energy", {}).get("layers", []):
		total += layer_cost(layer, limits)
	return total


## Whether any colour the layer can draw from its palette is one the game's shared limiter calls red, or too red a share (the spec's red rule, on the colour as picked).
static func layer_red(layer: Dictionary, cat: Dictionary, limits: Dictionary) -> bool:
	var pal: Dictionary = {}
	for e in cat.get("palettes", []):
		if String(e.get("id", "")) == String(layer.get("palette", "")):
			pal = e
	if pal.is_empty():
		return false
	var rule: Dictionary = limits.get("colour", {})
	var sl: Dictionary = layer.get("sliders", {})
	var t0: float = float(sl.get("hue", 0.0))
	var t1: float = t0 + float(sl.get("spread", 0.0))
	if float(sl.get("cycle", 0.0)) > 0.0:
		t1 = t0 + 1.0                          # colour drift walks the whole palette over time
	var steps: int = maxi(8, int(ceilf((t1 - t0) * 100.0)))      # a red stretch can be narrow (two parts in a hundred of the anomaly palette)
	for i in range(steps + 1):
		var t: float = lerpf(t0, t1, float(i) / float(steps))
		var col: Array = [0.0, 0.0, 0.0]
		for ch in range(3):
			col[ch] = clampf(float(pal["a"][ch]) + float(pal["b"][ch]) * SimDetMath.cos(TAU * (float(pal["c"][ch]) * t + float(pal["d"][ch]))), 0.0, 1.0)
		var sum: float = col[0] + col[1] + col[2]
		if col[0] > float(rule.get("redAbove", 0.55)) and col[1] < float(rule.get("redRatio", 0.45)) * col[0] and col[2] < float(rule.get("redRatio", 0.45)) * col[0]:
			return true
		if sum > 0.05 and col[0] / sum > float(rule.get("redShare", 0.78)):
			return true
	return false


## Every way a find steps outside the limits, as words; empty when it is inside. The same test the maker rolls against and the check soaks.
static func violations(p: Dictionary, cat: Dictionary, limits: Dictionary) -> Array:
	var out: Array = []
	var energy: Dictionary = p.get("parts", {}).get("energy", {})
	var layers: Array = energy.get("layers", [])
	if layers.is_empty() or layers.size() > int(limits.get("maxLayers", 5)):
		out.append("layers %d" % layers.size())
	var trail: float = float(energy.get("trail", 0.0))
	if trail < 0.0 or trail > 1.0:
		out.append("trail %.3f" % trail)
	var sliders: Dictionary = {}
	for s in cat.get("sliders", []):
		sliders[String(s["id"])] = s
	for layer in layers:
		for k in KINDS:
			var found: bool = false
			for e in cat.get(KINDS[k], []):
				found = found or String(e.get("id", "")) == String(layer.get(k, ""))
			if not found:
				out.append("%s %s is not in the catalogue" % [k, str(layer.get(k))])
		var seed_v: int = int(layer.get("seed", 0))
		if seed_v < 1 or seed_v > 65535:
			out.append("seed %d" % seed_v)
		var sl: Dictionary = layer.get("sliders", {})
		for id in sl:
			if not sliders.has(id):
				out.append("slider %s is not in the catalogue" % id)
			elif float(sl[id]) < float(sliders[id]["min"]) - 0.0005 or float(sl[id]) > float(sliders[id]["max"]) + 0.0005:
				out.append("slider %s %.3f out of range" % [id, float(sl[id])])
		if layer_red(layer, cat, limits):
			out.append("a red colour in palette %s" % str(layer.get("palette")))
	var total: float = cost(p, limits)
	if total > float(limits.get("cost", {}).get("max", 120)):
		out.append("cost %.0f" % total)
	return out
