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


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_fallen.clear()
	_knocks.clear()


func enabled() -> bool:
	return bool(cfg.get("enabled", false))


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
