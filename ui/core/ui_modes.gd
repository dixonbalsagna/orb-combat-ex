class_name UiModes
extends RefCounted
## The start menu's modes and fighters, read from data (docs/ui/menus-a1.md): ui/data/modes.json (the list, its states, whether a row is shown in the testers' package, whether two players may pick the same
## fighter) and data/fighters/roster.json (who can be picked; a fighter whose role is "reference", the practice dummy, cannot). No fighter and no mode is named in code: a row appears when its data does.

const PATH := "res://ui/data/modes.json"
const ROSTER := "res://data/fighters/roster.json"
const FIGHTERS := "res://data/fighters/"
static var _data: Dictionary = {}
static var _pick: Array = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = UiData._read(PATH)   # through the locale path, so the pseudo-locale build reads its own twin of the file
		if _data.is_empty():
			_data = {"modes": []}
	return _data


## The rows the list shows: every mode, except the ones the testers' package leaves out when features.json testers_package is on. In the testers' package the list is also only the rows that start a
## match (a friend who presses every row meets no "Coming"), with the mode modes.json `testers_first` names (Pile-On) at the top, where the focus starts. Without the package the list is as it was.
static func modes() -> Array:
	var out: Array = []
	var testers: bool = UiData.feature("testers_package")
	for m in data().get("modes", []):
		if m is Dictionary and str((m as Dictionary).get("id", "")) == "online" and not online_ready:
			continue   # a copy that cannot play online has no row for it, not even a "Coming" one
		if m is Dictionary and str((m as Dictionary).get("id", "")) == "skid_practice" and not skid_ready:
			continue   # the same for the practice thrower: off, the list is as it was
		if m is Dictionary and not (testers and not bool((m as Dictionary).get("testers", true))):
			if testers and not ready(str((m as Dictionary).get("id", ""))):
				continue
			out.append(m)
	var first: String = str(data().get("testers_first", ""))
	if testers and first != "":
		for i in range(out.size()):
			if str((out[i] as Dictionary).get("id", "")) == first:
				out.insert(0, out.pop_at(i))
				break
	return out


static func mode(id: String) -> Dictionary:
	for m in data().get("modes", []):
		if m is Dictionary and str((m as Dictionary).get("id", "")) == id:
			return m
	return {}


## Whether the host gave the HUD a network link (UiHud.lan_link): only a build that packs the network does, and only there can "Play over a network" be chosen.
static var lan_ready: bool = false
## Whether that link can also play over the internet (Netcode's online_available: the add-on is loaded). Only then is "Play online" listed.
static var online_ready: bool = false
## Set by the host when this copy can play Combat's practice thrower (features.json skid_practice, the throw along the ground and the skid's signals): only then is its row listed.
static var skid_ready: bool = false


## What the list reads for a mode: its row's own words, except Horde, which reads Narrative's words (prompt.horde_label and prompt.horde_detail) while it is switched on, so the list is as it was with the switch off.
static func label_of(m: Dictionary) -> String:
	if str(m.get("id", "")) == "horde" and UiData.horde_on():
		return UiData.t("prompt.horde_label")
	return str(m.get("label", m.get("id", "")))


static func detail_of(m: Dictionary) -> String:
	if str(m.get("id", "")) == "horde" and UiData.horde_on():
		return UiData.t("prompt.horde_detail")
	return str(m.get("detail", ""))


## Whether a mode can be started now.
static func ready(id: String) -> bool:
	if id == "horde":
		return UiData.horde_on()   # Simulation's switch: off, the row says Coming as it does today
	if id == "lan" and lan_ready:
		return true
	if id == "online":
		return online_ready
	if id == "skid_practice":
		return skid_ready
	return str(mode(id).get("state", "coming")) == "ready"


## The number of people who play a mode (1 or 2).
static func players(id: String) -> int:
	return clampi(int(mode(id).get("players", 1)), 1, 2)


## The first ready mode whose number of people is `players`, or "" (a saved choice from before the list).
static func mode_for_players(n: int) -> String:
	for m in data().get("modes", []):
		if m is Dictionary and str((m as Dictionary).get("state", "")) == "ready" and int((m as Dictionary).get("players", 1)) == n and str((m as Dictionary).get("id", "")) != "skid_practice":
			return str((m as Dictionary).get("id", ""))
	return ""


## Whether two players may pick the same fighter (data: mirror_pick).
static func mirror_ok() -> bool:
	return bool(data().get("mirror_pick", false))


## The roster ids a player can pick, in the roster's order.
static func fighters() -> Array:
	if _pick.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(ROSTER))
		if j is Array:
			for id in j:
				var f = JSON.parse_string(FileAccess.get_file_as_string(FIGHTERS + str(id) + "/fighter.json"))
				var role: String = str(((f as Dictionary).get("identity", {}) as Dictionary).get("role", "")) if f is Dictionary else ""
				if role != "reference":
					_pick.append(str(id))
	return _pick


## A saved or sent fighter as one the roster has, else the roster's `slot`th pickable fighter (0 or 1).
static func fighter_of(v, slot: int) -> String:
	var fs: Array = fighters()
	if fs.is_empty():
		return ""
	return str(v) if fs.has(str(v)) else str(fs[mini(slot, fs.size() - 1)])


## The fighter after a step of d along the roster (held at the ends, or wrapping).
static func fighter_step(cur: String, d: int, wrap: bool) -> String:
	var fs: Array = fighters()
	if fs.is_empty():
		return cur
	var n: int = fs.size()
	var i: int = maxi(fs.find(cur), 0)
	return str(fs[posmod(i + d, n) if wrap else clampi(i + d, 0, n - 1)])


## A step of the pick of player `slot` (0 or 1) given the pair {a, b}: returns the new pair. Without mirror picks (data: mirror_pick) a step onto the fighter the other player holds gives that player the one just left, so the two
## always differ and a roster of two can still be picked from; with them the other keeps theirs.
static func pair_step(pair: Array, slot: int, d: int) -> Array:
	var out: Array = pair.duplicate()
	var old: String = str(out[slot])
	var nxt: String = fighter_step(old, d, true)
	out[slot] = nxt
	if not mirror_ok() and nxt == str(out[1 - slot]):
		out[1 - slot] = old
	return out


## The planet sizes a match can pick (A1, GW1c; World's data/biomes/sizes.json, the ones with `offered` true, in the file's order) and the one a menu starts on (`default`). With no file (World's park not landed) there are none and the
## setup has no size row. `sizes_override` is a test's stand-in; the game never sets it.
const SIZES_PATH := "res://data/biomes/sizes.json"
static var sizes_override: Array = []
static var _sizes: Array = []
static var _size_default: String = ""
static var _sizes_read: bool = false


static func _read_sizes() -> void:
	if _sizes_read:
		return
	_sizes_read = true
	if not FileAccess.file_exists(SIZES_PATH):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(SIZES_PATH))
	if not (j is Dictionary and (j as Dictionary).get("sizes") is Dictionary):
		return
	for k in ((j as Dictionary)["sizes"] as Dictionary).keys():
		if not str(k).begins_with("_") and bool((((j as Dictionary)["sizes"] as Dictionary)[k] as Dictionary).get("offered", false)):
			_sizes.append(str(k))
	_size_default = str((j as Dictionary).get("default", "")) if _sizes.has(str((j as Dictionary).get("default", ""))) else (str(_sizes[0]) if not _sizes.is_empty() else "")


static func sizes() -> Array:
	if not sizes_override.is_empty():
		return sizes_override
	_read_sizes()
	return _sizes


## Whether the setup shows the planet size row and the "This match" card its line: only when there is a choice, two sizes or more. With one offered size (GW1c lands with Medium alone) a cycle row would step
## to itself and look like a control that does nothing; the menu's cfg still carries `planet_size` (the one size), which the game plays the same as an unnamed one.
static func size_row() -> bool:
	return sizes().size() > 1


static func size_default() -> String:
	if not sizes_override.is_empty():
		return "medium" if sizes_override.has("medium") else str(sizes_override[0])
	_read_sizes()
	return _size_default


## A saved or sent size as one the data offers, else the default ("" when there are no sizes).
static func size_of(v) -> String:
	var ss: Array = sizes()
	if ss.is_empty():
		return ""
	return str(v) if ss.has(str(v)) else size_default()


## The size after a step of d along the list (wrapping).
static func size_step(cur: String, d: int) -> String:
	var ss: Array = sizes()
	if ss.is_empty():
		return cur
	return str(ss[posmod(maxi(ss.find(cur), 0) + d, ss.size())])


## What a player reads for a size: its word in terms.json (prompt.size_<id>), else the id with a capital.
static func size_label(id: String) -> String:
	var w: String = UiData.t("prompt.size_" + id)
	return w if w != "prompt.size_" + id else id.capitalize()


## The pair a first menu shows: the first two pickable fighters, or one twice when the roster has one.
static func default_pair() -> Array:
	var fs: Array = fighters()
	if fs.is_empty():
		return ["", ""]
	return [str(fs[0]), str(fs[mini(1, fs.size() - 1)])]
