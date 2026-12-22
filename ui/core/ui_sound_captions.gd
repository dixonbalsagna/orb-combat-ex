class_name UiSoundCaptions
extends RefCounted
## The Captions setting (options.json `edge_captions`; docs/ui/sound-captions.md): Audio's cues become short lines at the bottom edge. Which sound says what, how urgently and for how
## long is data (ui/data/sound_captions.json); the words are terms.json `caption`. It reads cues and writes nothing but its own lines: a line is there or it is not, on a tick, never faded.

var enabled := false
var lines: Array = []          # one place per line, the foot first: {id, text, priority, left, age} or null. A line keeps its place until it goes.
var _t := 0.0
var _last: Dictionary = {}     # id -> when it was last asked for, for the beats that stay lit

static var override = null     # checks: the rules instead of the file's


static func data() -> Dictionary:
	return override if override != null else UiData.sound_captions()


func _init() -> void:
	reset()


func reset() -> void:
	lines = []
	lines.resize(maxi(int(data().get("max_lines", 2)), 1))
	_t = 0.0
	_last.clear()


func clear() -> void:
	lines.fill(null)
	_last.clear()


## The rule for a cue; {} when the cue has no caption. A voice cue's rule is built from Audio's own caption for the gesture.
static func rule_for(c) -> Dictionary:
	var D: Dictionary = data()
	if str(c.kind) == "voice":
		var word: String = str((D.get("voices", {}) as Dictionary).get(str(c.caption), ""))
		if word == "":
			return {}
		var v: Dictionary = D.get("voice", {})
		return {"id": word, "word": word, "priority": v.get("priority", 25), "secs": v.get("secs", 1.0), "who": true, "side": true}
	var cls: String = str(c.cls)
	var sound: String = str(c.sound)
	for r in D.get("rules", []):
		if str(r.get("cls", "")) == cls and (not r.has("sound") or str(r["sound"]) == sound):
			return r
	return {}


## A line read from a sim event instead of a sound (data `events`): "body_embed" or "body_hit"; {} when the data has none. Its id is its key.
static func event_rule(key: String) -> Dictionary:
	var r: Dictionary = (data().get("events", {}) as Dictionary).get(key, {})
	if r.is_empty():
		return {}
	var out: Dictionary = r.duplicate()
	out["id"] = key
	return out


static func rule_by_id(id: String) -> Dictionary:
	for r in data().get("rules", []):
		if str(r.get("id", "")) == id:
			return r
	return {}


## The words of a line: the rule's word with the fighter's name, and the side when that fighter is off the screen (-1 left, 1 right, 0 on it).
static func words(rule: Dictionary, name: String, side: int) -> String:
	var s: String = UiData.fmt("caption." + str(rule.get("word", "")), {"name": name})
	if side != 0:
		s = UiData.fmt("caption.snd_off_left" if side < 0 else "caption.snd_off_right", {"line": s})
	return s


## Ask for a line. The same line again is only held longer; with no place free it takes the least urgent one's, once that has been up long enough to read (or at once when it is urgent).
func offer(id: String, text: String, rule: Dictionary) -> void:
	if not enabled:
		return
	if rule.has("unless_line"):
		var said: String = str(rule["unless_line"]) + id.substr(id.rfind("."))   # the same fighter's line of that kind is up: the knock-out is not said twice
		for l in lines:
			if l != null and str(l["id"]) == said:
				return
	var secs: float = float(rule.get("secs", 1.0))
	if rule.has("near") and _last.has(id) and _t - float(_last[id]) < float(rule["near"]):
		secs = float(rule.get("near_secs", secs))
	_last[id] = _t
	if rule.has("replaces"):
		var gone: String = str(rule["replaces"]) + id.substr(id.rfind("."))
		for i in range(lines.size()):
			if lines[i] != null and str(lines[i]["id"]) == gone:
				lines[i] = null   # the beam has left the hand: it is no longer charging
	var pr: int = int(rule.get("priority", 0))
	var free := -1
	var low := -1
	for i in range(lines.size()):
		var l = lines[i]
		if l == null:
			if free < 0:
				free = i
			continue
		if str(l["id"]) == id:
			l["left"] = maxf(float(l["left"]), secs)
			l["text"] = text
			return
		if low < 0 or int(l["priority"]) < int(lines[low]["priority"]) or (int(l["priority"]) == int(lines[low]["priority"]) and float(l["age"]) > float(lines[low]["age"])):
			low = i
	var at: int = free
	if at < 0:
		var o: Dictionary = lines[low]
		var urgent: bool = pr >= int(data().get("urgent", 88)) and pr > int(o["priority"])
		if pr < int(o["priority"]) or (float(o["age"]) < float(data().get("rest_secs", 0.5)) and not urgent):
			return
		at = low
	lines[at] = {"id": id, "text": text, "priority": pr, "left": secs, "age": 0.0}


## The game's clock: 0 while the sim is held, so a line stays as it was.
func advance(sdt: float) -> void:
	_t += sdt
	for i in range(lines.size()):
		var l = lines[i]
		if l == null:
			continue
		l["age"] = float(l["age"]) + sdt
		l["left"] = float(l["left"]) - sdt
		if float(l["left"]) <= 0.0:
			lines[i] = null


## The lines up now, the foot first.
func texts() -> PackedStringArray:
	var out := PackedStringArray()
	for l in lines:
		if l != null:
			out.append(str(l["text"]))
	return out
