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


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_fallen.clear()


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
	for L in rule.layers:
		var c = cues.make_cue(String(L.sound), f.x, f.y, float(L.gain_db) + db, float(L.pitch) * pitch, int(rule.priority), String(rule.get("bus", "Sfx")), String(rule.cls), int(rule.cap), String(rule.get("caption", "")), S)
		c.ambient = bool(rule.get("ambient", false))
		out.append(c)


## The rule for a cue: its text and source, then the source alone, then the text, then any.
func rule_for(kind: String, text: String, source: String) -> Dictionary:
	var R: Dictionary = cfg.cues.get(kind, {})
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
