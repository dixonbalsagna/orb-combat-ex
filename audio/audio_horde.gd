class_name AudioHorde
extends RefCounted
## The sounds of the horde, first size (docs/audio/horde-sounds.md; the cues are Encounter's, sim/director/horde.gd). Reads the sim's cue
## events and never writes the sim; created and called by AudioCues; every number is in data/horde_cues.json. With the horde off the sim sends
## no horde cue, so this does nothing. It names no horde class: the pack body's kind and the swing's weight are read off the body's own `hd`
## when the cue is for it (a build without the horde never gets that far).
##
## A rule is looked up by the cue's text, and by its source where the source says more (a wind-up from behind): "text/source", then "*/source",
## then "text", then "*". A rule is sounds (layers of existing recipes, each at its own level and pitch) or `silent` with its reason.

const PATH := "res://audio/data/horde_cues.json"
const KINDS: Array = ["", "fodder", "bruiser", "speedster"]

var cfg: Dictionary = {}
var cues                                   # AudioCues
var _fallen: Dictionary = {}               # slot -> true: a body that has fallen once, so its second word (away) is not a second fall
var _knocks: Dictionary = {}               # player slot -> the sim ticks its change knocks sounded on, the last window's worth
var _halves: Array = []                    # this batch's flurry halves, {actor, source}, each used up by the light hit it belongs to


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_fallen.clear()
	_knocks.clear()
	_halves.clear()


func enabled() -> bool:
	return bool(cfg.get("enabled", false))


## The fall flight (docs/sim/fall-flight-api.md; GB-019, behind horde.json flight): on cue horde_carry the felled body in place `text` and the
## away body in flight slot `actor` change slots, and the sim renames this tick's events to match. So whatever is held by slot changes with
## them, before any event of the tick is read: the flight is heard as if it had stayed in its place. With the switch off the cue never comes.
func begin(events: Array) -> void:
	_halves.clear()
	for e in events:
		if enabled() and String(e.type) == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
			_halves.append({"actor": int(e.actor), "source": String(e.source)})
		if String(e.type) == "cue" and String(e.kind) == "horde_carry":
			var a: int = int(e.actor)
			var b: int = int(String(e.text))
			swap_slots(_fallen, a, b)
			cues.world.carried(a, b)


## The flurry (GB-020; docs/design/rulings-2026-12-11.md section 7, behind horde.json blow.flurry): a light that counts half on a grunt says so on its
## cue (horde_blow "half", its actor the seat, its source the body's keys), and the light's hit sound is made lighter: the brawl asks here, for each
## light hit it makes, whether this one is a half, and if so plays the sound and level the rule `half` names in place of the plain light's. The cue makes
## no sound of its own. Each half is used once, by the hit of its seat on the body with those keys (this batch's damage events). Null: not a half.
func take_half(S: SimState, attacker: int, victim: int):
	if _halves.is_empty() or victim < 0 or victim >= S.fighters.size():
		return null
	var keys: String = String(S.fighters[victim].keys)
	for i in range(_halves.size()):
		if int(_halves[i].actor) == attacker and String(_halves[i].source) == keys:
			_halves.remove_at(i)
			var rule: Dictionary = rule_for("horde_blow", "half", "")
			return rule.layers[0] if rule.has("layers") else null
	return null


## A by-slot record after slots a and b change bodies.
static func swap_slots(D: Dictionary, a: int, b: int) -> void:
	var at_a = D.get(a)
	var at_b = D.get(b)
	D.erase(a)
	D.erase(b)
	if at_a != null:
		D[b] = at_a
	if at_b != null:
		D[a] = at_b


## Every horde cue, by its rule. Returns nothing for a kind it does not know.
func on_cue(S: SimState, e, out: Array) -> void:
	if not enabled():
		return
	var kind: String = String(e.kind)
	if not kind.begins_with("horde_") or not cfg.cues.has(kind):
		return
	var a: int = int(e.actor)
	var text: String = String(e.text)
	if kind == "horde_arrive":
		_fallen.erase(a)
	elif kind == "horde_fall":
		# A medium blow sends a body (its fall) and the body is away when it lands (the same word again); a heavy launches it (its fall)
		# and it is away when it lands (the word "sent"). Only the first is a fall.
		if text == "sent" and _fallen.has(a):
			_fallen.erase(a)
			return
		if text == "sent" or text == "launched":
			_fallen[a] = true
	if kind == "horde_blow" and text == "half":
		return      # the light's own hit is made lighter (take_half); the cue is not a sound
	var rule: Dictionary = rule_for(kind, text, String(e.source))
	if rule.is_empty() or rule.has("silent"):
		return
	var f = S.fighters[a] if a >= 0 and a < S.fighters.size() else S.fighters[0]
	if kind == "horde_target":
		_target(S, e, a, rule, out)
		return
	var db: float = 0.0
	var pitch: float = 1.0
	var who: String = ""
	match String(rule.get("kind", "")):
		"text":
			who = text
		"source":
			who = String(e.source)
		"actor":
			who = _kind_of(f)
	if who != "":
		pitch *= float(rule.get("kind_pitch", {}).get(who, 1.0))
		db += float(rule.get("kind_db", {}).get(who, 0.0))
	if rule.has("weight_pitch"):
		pitch *= float(rule.weight_pitch.get(str(_weight_of(f)), 1.0))
	_emit(S, rule, f.x, f.y, db, pitch, out)


# ---- the roof send (docs/design/rulings-2026-12-11.md section 1; World's, behind data/biomes/roof.json): a felled body down through a house.
# Not a sim cue: AudioScene reads the building events and asks here, so these stand in for its plain hit and the holed house's crack.

## Is this building_hit a roof send's entry? False with World's switch off (nothing of the event is read then), with these sounds off, and for
## any other hit: the body must carry the roof send's mark and the building must be a house.
func roof_entry(S: SimState, e) -> bool:
	if not enabled() or not cfg.cues.has("horde_roof") or not WorldBrunt.roofOn():
		return false
	if e.get("actor") == null or e.get("b") == null:      # a staged event of a check, naming no body
		return false
	var a: int = int(e.actor)
	var b: int = int(e.b)
	return a >= 0 and a < S.fighters.size() and b >= 0 and b < S.buildings.size() and WorldBrunt.isHouse(S.buildings[b]) and S.fighters[a].splashed.has(WorldBrunt.MARK_ROOF)


## The crash at the roof, and the settling of a house the send only holed. Returns true for a holed house, which still stands: its crack is the
## settling. A house brought down is left to the buildings' own collapse.
func roof_crash(S: SimState, e, out: Array) -> bool:
	var b = S.buildings[int(e.b)]
	var R: Dictionary = cfg.cues.horde_roof
	_emit(S, R.crash, float(e.x), float(e.y), 0.0, 1.0, out)
	var holed: bool = b.alive and WorldBrunt.holed(b)
	if holed:
		_emit(S, R.settle, float(e.x), float(e.y), 0.0, 1.0, out)
	return holed


## A rule's layers as cues at a place.
func _emit(S: SimState, rule: Dictionary, x: float, y: float, db: float, pitch: float, out: Array, group: String = "") -> void:
	for L in rule.layers:
		var c = cues.make_cue(String(L.sound), x, y, float(L.gain_db) + db, float(L.pitch) * pitch, int(rule.priority), String(rule.get("bus", "Sfx")), String(rule.cls), int(rule.cap), String(rule.get("caption", "")), S)
		c.ambient = bool(rule.get("ambient", false))
		if rule.has("far"):
			c.far = rule.far
		if group != "":
			c.group = group
		out.append(c)


## A player's target changes (cue horde_target; its source is "keys|had|own", Encounter's w11-kept-target). The sound is only a back-up to the
## body's own turn, so it is rationed: see target_limit in the data. It comes from the new target's side (its place), the pan held to a rule's `far`.
func _target(S: SimState, e, a: int, rule: Dictionary, out: Array) -> void:
	if a < 0 or a >= S.fighters.size() or not _allowed(S, a, rule):
		return
	var f = S.fighters[a]
	var keys: String = String(e.source).split("|")[0]
	var at: Vector2 = Vector2(f.x, f.y)
	if keys != "":
		for g in S.fighters:
			if String(g.keys) == keys:
				at = Vector2(g.x, g.y)
	_emit(S, rule, at.x, at.y, 0.0, 1.0, out, "horde.target.%d" % a)


## May this player's knock sound now? At most one in gap_ticks, or (a change they did not cause) one in gap_uncaused_ticks; never more than
## most_in_window in window_ticks. Counted only when it sounds.
func _allowed(S: SimState, a: int, rule: Dictionary) -> bool:
	if not bool(rule.get("limit", false)):
		return true
	var L: Dictionary = cfg.target_limit
	var gap: int = int(L.gap_uncaused_ticks) if bool(rule.get("uncaused", false)) else int(L.gap_ticks)
	var keep: Array = []
	for t in _knocks.get(a, []):
		if S.tick - int(t) < int(L.window_ticks):
			keep.append(int(t))
	var last: int = int(keep.back()) if not keep.is_empty() else -1000000
	if S.tick - last < gap or keep.size() >= int(L.most_in_window):
		_knocks[a] = keep
		return false
	keep.append(S.tick)
	_knocks[a] = keep
	return true


## The rule for a cue: its text and source, then the source alone, then the text, then any. A target change names its rule by cause and by the
## two facts in its source (the player had a target; their own blow felled it).
func rule_for(kind: String, text: String, source: String) -> Dictionary:
	var R: Dictionary = cfg.cues.get(kind, {})
	if kind == "horde_target":
		var f: PackedStringArray = source.split("|")
		var had: bool = f.size() > 1 and f[1] == "1"
		var own: bool = f.size() > 2 and f[2] == "1"
		var key: String = text + ("/had" if had else "/none") if (text == "point" or text == "press") else (text + ("/own" if own else "/other") if text == "fall" else text)
		return R.get(key, {})
	for key in [text + "/" + source, "*/" + source, text, "*"]:
		if source == "" and (String(key).ends_with("/") or String(key) == "*/"):
			continue
		if R.has(key):
			return R[key]
	return {}


## The pack kind of a body, read off its own horde part ("" when it has none).
func _kind_of(f) -> String:
	var hd = f.get("hd")
	return KINDS[int(hd.kind)] if hd != null and int(hd.kind) >= 0 and int(hd.kind) < KINDS.size() else ""


func _weight_of(f) -> int:
	var hd = f.get("hd")
	return int(hd.w) if hd != null else 1
