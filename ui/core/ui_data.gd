class_name UiData
## Loads the HUD's content data (ui/data/*.json) once: the player-facing terms and the per-fighter readout profiles.
## Nothing here reads the sim. A missing key returns the key itself, so a data mistake is visible, not silent.

const TERMS_PATH := "res://ui/data/terms.json"
const PROFILES_PATH := "res://ui/data/readout_profiles.json"
const NAMES_PATH := "res://ui/data/fighter_names.json"

static var _terms: Dictionary = {}
static var _profiles: Dictionary = {}
static var _names: Dictionary = {}          # the roster name or id in upper case -> the name a player sees (the alias rows' `_name`)
static var _names_re: RegEx = null
static var _sig_re: RegEx = null
static var _titles: Dictionary = {}         # the roster id in upper case -> the fighter's title
static var _sigs: Dictionary = {}           # ... -> the name of its signature move
static var _names_built := false
static var _text_memo: Dictionary = {}     # display_text's answers (it is a pure function of the text and the tables above); cleared when they are built
const TEXT_MEMO_CAP := 512
static var _loaded := false


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_terms = _read(TERMS_PATH)
	_profiles = _read(PROFILES_PATH)


## The beam trial (Orb's trial build; docs/ui/beam-trial-hud.md): the same data key the sim reads (data/director/interrupts.json beamPlays.space.enabled), absent or false on main.
## Whether a person's own full-charge blow can end a match (Encounter's data/director/interrupts.json `ownEnding.enabled`; off on main). Read once; `own_ending_override` is for checks: null reads the file.
static var own_ending_override = null
static var _own_ending_read: int = -1


static func own_ending() -> bool:
	if own_ending_override != null:
		return bool(own_ending_override)
	if _own_ending_read < 0:
		var o = _read(BEAM_PLAYS).get("ownEnding", {})
		_own_ending_read = 1 if (o is Dictionary and bool((o as Dictionary).get("enabled", false))) else 0
	return _own_ending_read == 1


## Read once. `beam_trial_override` is for checks: null reads the file.
const BEAM_PLAYS := "res://data/director/interrupts.json"
static var beam_trial_override = null
static var _beam_trial_read: int = -1


## Whether Horde is switched on (Simulation's data/fight/horde.json `enabled`; off on main, on in Orb's build). Read once; `horde_override` is for checks: null reads the file. Only then does the mode list offer the mode.
const HORDE_DATA := "res://data/fight/horde.json"
static var horde_override = null
static var _horde_read: Dictionary = {}


static func _horde_file() -> Dictionary:
	if _horde_read.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(HORDE_DATA)) if FileAccess.file_exists(HORDE_DATA) else null
		_horde_read = j if j is Dictionary else {"_none": true}
	return _horde_read


static func horde_on() -> bool:
	if horde_override != null:
		return bool(horde_override)
	return bool(_horde_file().get("enabled", false))


const WAVES_MAX := 12       # the host's Waves row (GD rulings-2026-12-20 section 4): 1 to 12, 4 to begin with
const WAVES_DEFAULT := 4


## Any value as a count the Waves row can hold.
static func waves_of(v) -> int:
	if v is int or v is float or (v is String and (v as String).is_valid_int()):
		return clampi(int(v), 1, WAVES_MAX)
	return WAVES_DEFAULT


## Encounter's switch for the host's Waves row (data/fight/horde.json play.hostWaves). A check sets it with set_feature("host_waves", ...).
static func host_waves() -> bool:
	if _feature_override.has("host_waves"):
		return bool(_feature_override["host_waves"])
	var play = _horde_file().get("play", {})
	var v = (play as Dictionary).get("hostWaves") if play is Dictionary else null
	if v is Dictionary:
		return bool((v as Dictionary).get("enabled", false))
	return v is bool and v


## Combat's switch for the host's Enemy attacks row (data/fight/horde.json pace.offered; docs/combat/game-speed.md). A check sets it with set_feature("host_pace", ...).
static func host_pace() -> bool:
	if _feature_override.has("host_pace"):
		return bool(_feature_override["host_pace"])
	var p = _horde_file().get("pace", {})
	return p is Dictionary and bool((p as Dictionary).get("offered", false))


## The row's choices: "" (the file's own speed, shown as Normal), then "slower" while the file has that set. A set with no words here is not offered.
static func paces() -> Array:
	var p = _horde_file().get("pace", {})
	var sets = (p as Dictionary).get("sets", {}) if p is Dictionary else {}
	return ["", "slower"] if (sets is Dictionary and (sets as Dictionary).has("slower")) else [""]


## Any value as a choice the row can hold: one it offers, else "" (also while the row is not offered, so a saved choice never applies unseen).
static func pace_of(v) -> String:
	return str(v) if (host_pace() and paces().has(str(v))) else ""


## How many waves a run has (the data's list), or 0 with no data. `horde_waves_override` is for checks (-1 reads the file).
static var horde_waves_override: int = -1


static func horde_waves() -> int:
	if horde_waves_override >= 0:
		return horde_waves_override
	var w = _horde_file().get("waves", [])
	return (w as Array).size() if w is Array else 0


static func beam_trial() -> bool:
	if beam_trial_override != null:
		return bool(beam_trial_override)
	if _beam_trial_read < 0:
		var space = ((_read(BEAM_PLAYS).get("beamPlays", {}) as Dictionary).get("space", {}))
		_beam_trial_read = 1 if (space is Dictionary and bool((space as Dictionary).get("enabled", false))) else 0
	return _beam_trial_read == 1


## Whether Narrative's live barks are on (data/narrative/live_barks.json `enabled`, the switch NarrativeBarks reads). Captions (the setting and the start menu's box) names the gesture on a
## spoken line, so it is listed only then. Read once; `barks_override` is for checks: null reads the file.
const BARKS_DATA := "res://data/narrative/live_barks.json"
static var barks_override = null
static var _barks_read: int = -1


static func barks_on() -> bool:
	if barks_override != null:
		return bool(barks_override)
	if _barks_read < 0:
		_barks_read = 1 if bool(_read(BARKS_DATA).get("enabled", false)) else 0
	return _barks_read == 1


## Whether the music system is switched on (Audio's audio/data/music.json `enabled`): its Settings row shows only then. `music_override` is for checks.
const MUSIC_DATA := "res://audio/data/music.json"
static var music_override = null
static var _music_read: int = -1


static func music_on() -> bool:
	if music_override != null:
		return bool(music_override)
	if _music_read < 0:
		_music_read = 1 if bool(_read(MUSIC_DATA).get("enabled", false)) else 0
	return _music_read == 1


## Which sounds get a caption, and how (ui/data/sound_captions.json; UiSoundCaptions).
const SOUND_CAPTIONS_PATH := "res://ui/data/sound_captions.json"
static var _sound_captions: Dictionary = {}


static func sound_captions() -> Dictionary:
	if _sound_captions.is_empty():
		_sound_captions = _read(SOUND_CAPTIONS_PATH)
	return _sound_captions


static func reload() -> void:
	_sound_captions = {}
	_music_read = -1
	_barks_read = -1
	_beam_trial_read = -1
	_feature_memo.clear()
	_loaded = false
	_names_built = false
	ensure()


## The pseudo-locale (tools/l10n/pseudo.mjs, docs/accessibility/l10n-plan.md): off unless the build is started with
## "-- --pseudo-locale". Then a ui/data file with a twin under res://localization/pseudo/ is read from there instead.
static var pseudo_locale: int = -1   # -1 not read yet, 0 off, 1 on

static func _locale_path(path: String) -> String:
	if pseudo_locale < 0:
		pseudo_locale = 1 if OS.get_cmdline_user_args().has("--pseudo-locale") else 0
	if pseudo_locale == 1 and path.begins_with("res://ui/data/"):
		var p: String = "res://localization/pseudo/" + path.trim_prefix("res://")
		if FileAccess.file_exists(p):
			return p
	return path


static func _read(path: String) -> Dictionary:
	path = _locale_path(path)
	if not FileAccess.file_exists(path):
		push_error("UiData: missing " + path)
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	if v is Dictionary:
		return v
	push_error("UiData: cannot parse " + path)
	return {}


## A term by dotted path, e.g. "stance.press" or "card.heat.2". Missing: the path itself.
## Whether `path` names a word (t() returns the path itself for one that is missing).
static func has_term(path: String) -> bool:
	return t(path) != path


static func t(path: String) -> String:
	ensure()
	var cur = _terms
	var parts: PackedStringArray = path.split(".")
	var i := 0
	while i < parts.size():
		if not (cur is Dictionary):
			return path
		# Keys may themselves contain a dot ("heat.2", "rally.anti_hero"): try the longest join first.
		var found := false
		var j := parts.size()
		while j > i:
			var key: String = ".".join(parts.slice(i, j))
			if cur.has(key):
				cur = cur[key]
				i = j
				found = true
				break
			j -= 1
		if not found:
			return path
	return str(cur) if not (cur is Dictionary or cur is Array) else path


static func fmt(path: String, vars: Dictionary) -> String:
	var s: String = t(path)
	for k in vars:
		s = s.replace("{" + str(k) + "}", str(vars[k]))
	return s


static func tier_name(tier: int) -> String:
	ensure()
	var a: Array = _terms.get("tier", [])
	if a.is_empty():
		return "TIER"
	return str(a[clampi(tier - 1, 0, a.size() - 1)])


static func places() -> Array:
	ensure()
	return _terms.get("places", [])


static func place_at(x: float) -> String:
	for p in places():
		if x >= float(p.x0) and x < float(p.x1):
			return str(p.name)
	return ""


static func caption_for(gesture: String) -> String:
	ensure()
	var c: Dictionary = _terms.get("caption", {})
	return str(c.get(gesture, gesture))


## Rename a prototype banner to the glossary's wording ("NEED 45 KI" becomes "NEED 45 CHARGE"). Unknown text passes through.
static func banner(text: String) -> String:
	ensure()
	var m: Dictionary = _terms.get("banner_rename", {})
	if m.has(text):
		return str(m[text])
	return text.replace(" KI", " CHARGE")


static func _build_names() -> void:
	ensure()
	_names_built = true
	_text_memo = {}
	_names = {}
	_titles = {}
	_sigs = {}
	_names_re = null
	_sig_re = null
	var tbl: Dictionary = (_read(NAMES_PATH).get("names", {}) as Dictionary)
	for k in tbl:
		var row = tbl[k]
		var key: String = str(k).to_upper()
		if row is Dictionary:
			if str(row.get("name", "")) != "":
				_names[key] = str(row["name"])
			if str(row.get("title", "")) != "":
				_titles[key] = str(row["title"])
			if str(row.get("sigName", "")) != "":
				_sigs[key] = str(row["sigName"])
		elif str(row) != "":
			_names[key] = str(row)   # a bare string row is just the name
	if not _names.is_empty():
		var alt: String = "|".join(PackedStringArray(_names.keys()))
		_names_re = RegEx.new()
		_names_re.compile("\\b(" + alt + ")\\b")   # a bare roster id is in capitals in the sim's text: the English word "rival" is left alone
		_sig_re = RegEx.new()
		_sig_re.compile("(?i)\\b(" + alt + ")\\.SIG\\b")   # the signature's key (<ID>.SIG), in any case


## The name a player sees for a fighter's roster id or name (PROTAGONIST, protagonist): its display name from ui/data/fighter_names.json, or the name itself
## when there is none. The sim and the data keep the roster ids; only what is drawn changes, so the rename only changes the keys there.
static func display_name(name: String) -> String:
	if not _names_built:
		_build_names()
	var up: String = name.to_upper()
	if name_mode != "" and _names.has(up + "_" + name_mode.to_upper()):
		return str(_names[up + "_" + name_mode.to_upper()])   # a row keyed <id>_<mode> (reference_horde: the pack's fighter in Pile-On) wins over the id's own row in that mode
	return str(_names.get(up, name))


## The mode whose name rows apply (fighter_names.json rows keyed <id>_<mode>): "horde" in a Pile-On, else the start menu's chosen mode, else "". The HUD sets it each frame; a change clears display_text's memo.
static var name_mode: String = ""


const MODE_PAGES_PATH := "res://ui/data/mode_pages.json"
static var _mode_pages: Dictionary = {}


## What the mode in `name_mode` adds to the teaching (ui/data/mode_pages.json), or {} while features.json pile_on_teaching is off or the mode has none.
static func mode_teaching() -> Dictionary:
	if name_mode == "" or not feature("pile_on_teaching"):
		return {}
	if _mode_pages.is_empty():
		_mode_pages = _read(MODE_PAGES_PATH)
	return ((_mode_pages.get("modes", {}) as Dictionary).get(name_mode, {}) as Dictionary)


## A Pile-On switch of GD's rulings-2026-12-20 (data/fight/horde.json `juggle`, `beams`, `charge`: {"enabled": true}; "finish", §2a's aimed finish, sits inside `juggle` and needs it). A check sets it with set_feature("horde_juggle", ...).
static func horde_switch(name: String) -> bool:
	if _feature_override.has("horde_" + name):
		return bool(_feature_override["horde_" + name])
	var v = _horde_file().get(name)
	if name == "finish":
		var j = _horde_file().get("juggle")
		v = (j as Dictionary).get("finish") if j is Dictionary and bool((j as Dictionary).get("enabled", false)) else null
	return v is Dictionary and bool((v as Dictionary).get("enabled", false))


## The how-to page the mode adds ({} when none). A line that `needs` a switch is there only while it is on, and a line with other words for a switch (`text_juggle`, `text_waves`, and `text_finish` with its keyboard `keys_finish`) says those.
static func mode_page() -> Dictionary:
	var page: Dictionary = mode_teaching().get("page", {})
	if page.is_empty():
		return page
	var items: Array = []
	for it in page.get("items", []):
		var need: String = str((it as Dictionary).get("needs", ""))
		if need != "" and not horde_switch(need):
			continue
		var line: Dictionary = (it as Dictionary).duplicate()
		if line.has("text_juggle") and horde_switch("juggle"):
			line["text"] = line["text_juggle"]
		if line.has("text_waves") and host_waves():
			line["text"] = line["text_waves"]
		if line.has("text_finish") and horde_switch("finish"):
			line["text"] = line["text_finish"]
			line["keys"] = line["keys_finish"]
		items.append(line)
	var out: Dictionary = page.duplicate()
	out["items"] = items
	return out


## What the mode refuses, as action ids (kind "actions") or icon names (kind "icons"): the legend and the Controls page leave them out. [] when none.
static func refused(kind: String) -> Array:
	var out: Array = mode_teaching().get("refused_" + kind, [])
	if kind == "icons" and out.has("rh_beam") and horde_switch("beams"):
		return out.filter(func(i): return i != "rh_beam")   # the pack is no longer proof against the beam (GD 2026-12-20 section 5)
	return out


static func set_name_mode(mode: String) -> void:
	if mode != name_mode:
		name_mode = mode
		_text_memo = {}


## A fighter's title for its roster id ("Martial Artist"), or "" when it has none.
static func display_title(id: String) -> String:
	if not _names_built:
		_build_names()
	return str(_titles.get(id.to_upper(), ""))


## The name of a fighter's signature move for its roster id ("Keeper's Lance"), or "" when it has none.
static func display_sig(id: String) -> String:
	if not _names_built:
		_build_names()
	return str(_sigs.get(id.to_upper(), ""))


## `text` with a roster id in it as what a player reads: a signature key (PROTAGONIST.SIG, any case) as the signature's name (the fighter's own
## name when it has none), then a bare roster id in capitals (K.O.  PROTAGONIST WINS) as the fighter's display name; whole words only.
static func display_text(text: String) -> String:
	if not _names_built:
		_build_names()
	if _names_re == null or text == "":
		return text
	if UiFast.on and _text_memo.has(text):
		return _text_memo[text]
	var source: String = text
	var out: String = ""
	var at := 0
	for mt in _sig_re.search_all(text):
		var id: String = mt.get_string(1).to_upper()
		out += text.substr(at, mt.get_start() - at) + str(_sigs.get(id, display_name(id) if _names.has(id) else mt.get_string(1)))
		at = mt.get_end()
	text = out + text.substr(at)
	out = ""
	at = 0
	var caps: bool = text.to_upper() == text   # a banner in capitals (K.O.  PROTAGONIST WINS) keeps its capitals; a sentence gets the name as written
	for mt in _names_re.search_all(text):
		var shown_name: String = display_name(mt.get_string(1))
		out += text.substr(at, mt.get_start() - at) + (shown_name.to_upper() if caps else shown_name)
		at = mt.get_end()
	var shown: String = out + text.substr(at)
	if UiFast.on:
		if _text_memo.size() >= TEXT_MEMO_CAP:
			_text_memo.clear()
		_text_memo[source] = shown
	return shown


## The readout profile for a fighter id (its own entry over the default; aliases such as the stand-ins' stand_in_protagonist
## and rival map onto a base profile with overrides).
static func profile(id: String) -> Dictionary:
	ensure()
	var out: Dictionary = (_profiles.get("default", {}) as Dictionary).duplicate(true)
	var key: String = id
	var al: Dictionary = _profiles.get("aliases", {})
	if al.has(id):
		var a: Dictionary = al[id]
		var base: String = str(a.get("base", "default"))
		if base != "default" and _profiles.has(base):
			out.merge(_profiles[base], true)
		for k in a:
			if k != "base":
				out[k] = a[k]
		out["id"] = id
		return out
	if _profiles.has(key):
		out.merge(_profiles[key], true)
	out["id"] = id
	return out


const OPTIONS_PATH := "res://ui/data/options.json"
static var _options: Dictionary = {}


## The option definitions (ui/data/options.json): key -> {default, group, label, help, accessibility, choices}.
static func options() -> Dictionary:
	if _options.is_empty():
		_options = _read(OPTIONS_PATH).get("options", {})
	return _options


## The defaults of every option, key -> value.
static func option_defaults() -> Dictionary:
	var out := {}
	var o: Dictionary = options()
	for k in o:
		out[k] = o[k].get("default")
	return out


const COLOUR_VISION_PATH := "res://ui/data/colour_vision.json"
static var _colour_vision: Dictionary = {}


## The colour-blind presets (ui/data/colour_vision.json).
static func colour_vision() -> Dictionary:
	if _colour_vision.is_empty():
		_colour_vision = _read(COLOUR_VISION_PATH)
	return _colour_vision


const GLYPHS_PATH := "res://ui/data/glyphs.json"
static var _glyphs: Dictionary = {}


## The prompt glyph tables (ui/data/glyphs.json).
static func glyphs() -> Dictionary:
	if _glyphs.is_empty():
		_glyphs = _read(GLYPHS_PATH)
	return _glyphs


const READS_PATH := "res://ui/data/reads.json"
static var _reads: Dictionary = {}


## Finisher counters, tutorial beat ids and hint lines (ui/data/reads.json).
static func reads() -> Dictionary:
	if _reads.is_empty():
		_reads = _read(READS_PATH)
	return _reads


## A tutorial hint line by key ("b3.hint", "b3.nudge", "b3.done"); "" if unknown.
static func hint_text(key: String) -> String:
	return str((reads().get("hints", {}) as Dictionary).get(key, ""))


const FEEDBACK_PATH := "res://ui/data/feedback.json"
static var _feedback: Dictionary = {}


## The feedback panel's words (ui/data/feedback.json).
static func feedback() -> Dictionary:
	if _feedback.is_empty():
		_feedback = _read(FEEDBACK_PATH)
	return _feedback


const HINTS_PATH := "res://ui/data/hints.json"
static var _hints: Dictionary = {}


## The control hints' schemes and the YOU labels (ui/data/hints.json).
static func hints() -> Dictionary:
	if _hints.is_empty():
		_hints = _read(HINTS_PATH)
	return _hints


const SEND_PATH := "res://ui/data/send.json"
static var _send: Dictionary = {}


## The feedback panel's Send step: the GitHub issue's address and limits and the review words (ui/data/send.json).
## An option's value held to its data: a number clamped to min..max and snapped to step. Keys without a range pass through.
static func clamp_option(key: String, value):
	var o: Dictionary = options().get(key, {})
	if o.has("min") and (value is int or value is float):
		var step: float = float(o.get("step", 1.0))
		var v: float = clampf(float(value), float(o["min"]), float(o["max"]))
		v = float(o["min"]) + roundf((v - float(o["min"])) / step) * step
		return v
	if (value is int or value is float) and not o.has("min") and o.has("choices") and not (o["choices"] as Array).is_empty() and (o["choices"] as Array)[0] is float:
		# A numeric choice (thickness, text size): a saved value the data does not list (an old file, a hand edit) is the nearest one it does.
		var best = (o["choices"] as Array)[0]
		for c in o["choices"]:
			if absf(float(c) - float(value)) < absf(float(best) - float(value)):
				best = c
		return best
	if value is String and o.has("choices") and not (o["choices"] as Array).has(value):
		# A choice the data no longer offers (a saved "brawler" layout, retired in favour of the stance layout): the nearest one it replaced, else the default.
		var legacy := {"brawler": "arena"}
		return legacy.get(value, o.get("default", value))
	return value


static func send() -> Dictionary:
	if _send.is_empty():
		_send = _read(SEND_PATH)
	return _send


const STANCES_PATH := "res://ui/data/stances.json"
static var _stances: Dictionary = {}


## The five stances and their words (ui/data/stances.json).
static func stances() -> Dictionary:
	if _stances.is_empty():
		_stances = _read(STANCES_PATH)
	return _stances


const HOWTO_PATH := "res://ui/data/howto.json"
static var _howto: Dictionary = {}


## The How to play card's words (ui/data/howto.json).
static func howto() -> Dictionary:
	if _howto.is_empty():
		_howto = _read(HOWTO_PATH)
	return _howto


const FACES_PATH := "res://ui/data/faces.json"
static var _faces: Dictionary = {}


## The face cut-in's rules and portrait slots (ui/data/faces.json).
static func faces() -> Dictionary:
	if _faces.is_empty():
		_faces = _read(FACES_PATH)
	return _faces


const SETTINGS_PATH := "res://ui/data/settings.json"
static var _settings: Dictionary = {}


## The Settings screen's layout and words (ui/data/settings.json).
static func settings() -> Dictionary:
	if _settings.is_empty():
		_settings = _read(SETTINGS_PATH)
	return _settings


const FEATURES_PATH := "res://ui/data/features.json"
static var _features: Dictionary = {}
static var _feature_memo: Dictionary = {}   # feature()'s answers: the HUD asks about thirty a frame; cleared when an override changes
static var _feature_override: Dictionary = {}


## A feature flag from ui/data/features.json (off when missing). Tests may override with set_feature. `right_hand` and `target_clicks` are not in the file: they are Controls' switches.
static func feature(key: String) -> bool:
	if key == "right_hand" and not _feature_override.has(key):
		return SimInputData.right_stick_on()   # the right-hand attacks' rows, legend and words follow Controls' switch (timing.json switches.rightStick); never memoed, the switch is data
	if key == "target_clicks" and not _feature_override.has(key):
		return SimInputData.target_clicks_on()   # the Auto-target rows follow Controls' switch (timing.json switches.targetClicks)
	if UiFast.on:
		var seen = _feature_memo.get(key)
		if seen != null:
			return seen
	var on: bool
	if _feature_override.has(key):
		on = bool(_feature_override[key])
	else:
		if _features.is_empty():
			_features = _read(FEATURES_PATH).get("features", {})
		on = bool(_features.get(key, false))
	if UiFast.on:
		_feature_memo[key] = on
	return on


## Whether Reduce flashing is locked on (Legal's addendum 10, RL-156): the toggle is shown nowhere, a saved Off is ignored, and the game plays the reduced look. Only the capture
## hook (render/tools/flash_capture.gd) sets the option by itself, to measure the other mode; no screen, key or saved file can.
static func rf_locked() -> bool:
	return rf_net_lock or feature("lock_reduce_flashing")


## Network play keeps it locked whatever the build (Legal RL-230, RL-253 (3), RL-362): the HUD sets this from Host or Join until the player leaves.
static var rf_net_lock: bool = false


## What a check forced a row of the button table to (the key "pad_<id>"), or null. Read only: no other file reaches into the store (the package check, RL-374, RL-508).
static func pad_override(id: String):
	return _feature_override.get("pad_" + id)


## Override a flag for this run (tests and demos); pass null to clear the override.
static func set_feature(key: String, value) -> void:
	_feature_memo.clear()
	if value == null:
		_feature_override.erase(key)
	else:
		_feature_override[key] = bool(value)
