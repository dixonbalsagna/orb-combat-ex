class_name UiLanFlow
extends RefCounted
## Play over a network, the screens' side (docs/ui/lan-cards.md; Legal RL-337 to 339, RL-343). UI draws and decides nothing about the link: the host gives the HUD a link object (UiHud.lan_link) with these calls,
##   host(cfg), find(), join(code) -> bool, accept_warning(), cancel(), play_again(), leave(), save_report() -> String, local_slot() -> int
## and pushes each change of state to UiHud.net_state(d) (Netcode's NetLan.netState). No net class is named here: a build that packs no network never gets a link, and the row stays "Coming".
## This object holds which card is up, what the link last said and the code being typed, and says what each card shows. The code is held in memory and drawn, never written anywhere (Legal RL-338).

const CODE_LETTERS := "ACDEFHJKMNPRTVWX"   # Netcode's join-code letters (net/discovery.gd LETTERS; hud_check holds the two equal): only these can be typed
const CODE_LEN := 4
const SAVE_REASONS: Array = ["version", "files", "world", "slow"]   # the "Couldn't start" cards carry Save a report (RL-343)
const MAY_START: Array = ["waiting", "ready", "getting", "calling", "starting", "warning"]   # the cards a match can begin from

## The card up: "" (none), "n0" (Host or Join), "waiting", "ready", "starting", "looking", "code", "calling", "getting", "failed", "out". The host's picks and the joining PC's warning are the setup page, not a card.
var card: String = ""
var code: String = ""            # the code to draw: the host's own, or the one this PC is calling
var games: Array = []            # J1: [{code, state}], in the order first heard
var typed: Array = [0, 0, 0, 0]  # the code being typed, as indexes into CODE_LETTERS
var slot: int = 0                # the lit slot of the code being typed
var match_info: Dictionary = {}  # J3: {planet_size, you, friend}
var reason: String = ""          # failed
var saved: bool = false          # out of step: whether the report saved by itself
var report_line: String = ""     # after Save a report: what happened
var building: bool = false
var in_match: bool = false       # a network match is on this screen (until leave)
var over: String = ""            # on the match-over card: "", "waiting" (this PC pressed Play again), "wants" (the friend did), "left"
var gone: bool = false           # the friend is gone: the computer plays their side
var line: String = ""            # the one network line in a match: "silent", "paused", "gone" or ""


func reset() -> void:
	card = ""
	code = ""
	games = []
	typed = [0, 0, 0, 0]
	slot = 0
	match_info = {}
	reason = ""
	saved = false
	report_line = ""
	building = false
	in_match = false
	over = ""
	gone = false
	line = ""


## A word of these screens (ui/data/terms.json prompt.lan_<key>).
static func word(key: String) -> String:
	return UiData.t("prompt.lan_" + key)


func typed_code() -> String:
	var s := ""
	for i in typed:
		s += CODE_LETTERS[int(i)]
	return s


func step_letter(d: int) -> void:
	typed[slot] = posmod(int(typed[slot]) + d, CODE_LETTERS.length())


## A letter from a keyboard: true if it is one of the code's (it fills the lit slot and moves on).
func type_letter(ch: String) -> bool:
	var i: int = CODE_LETTERS.find(ch.to_upper())
	if i < 0 or ch.length() != 1:
		return false
	typed[slot] = i
	slot = mini(slot + 1, CODE_LEN - 1)
	return true


## What the card up shows: {rows: [{id, label, enabled}] (the rail's buttons, the lit one first), lines: [{t, dim}], code (drawn large), slots: [letters] or []}.
func view() -> Dictionary:
	var rows: Array = []
	var lines: Array = []
	var big := ""
	var slots: Array = []
	var cancel: Array = [{"id": "cancel", "label": word("cancel"), "enabled": true}]
	var back: Dictionary = {"id": "back", "label": UiData.t("prompt.rail_hint_back"), "enabled": true}
	match card:
		"n0":
			rows = [{"id": "host", "label": word("host"), "enabled": true}, {"id": "join", "label": word("join"), "enabled": true}, back]
		"waiting":
			rows = cancel
			lines = [{"t": word("waiting"), "dim": false}, {"t": word("your_code"), "dim": false}]
			big = code
			lines.append({"t": word("pick_hint"), "dim": true, "after": true})
		"ready":
			rows = cancel
			lines = [{"t": word("here"), "dim": false}]
		"starting":
			lines = [{"t": word("starting"), "dim": false}]
		"looking":
			for g in games:
				var here: bool = str(g.get("state", "waiting")) == "waiting"
				# A game that has stopped answering greys out and says so (the words carry it, not the shade alone).
				rows.append({"id": "game:" + str(g.get("code", "")), "label": word("game" if here else "game_quiet").replace("{code}", str(g.get("code", ""))), "enabled": here})
			rows.append({"id": "type", "label": word("type"), "enabled": true})
			rows.append(back)
			lines = [{"t": word("looking"), "dim": false}]
		"code":
			for i in range(CODE_LEN):
				slots.append(CODE_LETTERS[int(typed[i])])
			rows = [back]
			lines = [{"t": word("type"), "dim": false}]
		"calling":
			rows = cancel
			lines = [{"t": word("calling").replace("{code}", code), "dim": false}]
		"getting":
			rows = cancel
			lines = [{"t": word("building" if building else "getting"), "dim": false}]
		"failed":
			if SAVE_REASONS.has(reason):
				rows.append({"id": "report", "label": word("save_report"), "enabled": true})
			rows.push_front(back)   # the lit button is Back (lan-cards section 7)
			lines = [{"t": word("fail_" + reason).replace("{code}", code), "dim": false}]
		"out":
			rows = [{"id": "menu", "label": word("back_menu"), "enabled": true}]
			lines = [{"t": word("out") + (" " + word("out_saved") if saved else ""), "dim": false}]
	if report_line != "" and card == "failed":
		lines.append({"t": report_line, "dim": true})
	return {"rows": rows, "lines": lines, "code": big, "slots": slots}


## The focusable ids of the card up, in order: the code's slots first, then the rail's buttons that can be pressed.
func row_ids() -> Array:
	var out: Array = []
	var v: Dictionary = view()
	for i in range((v["slots"] as Array).size()):
		out.append("slot%d" % i)
	for r in v["rows"]:
		if bool(r["enabled"]):
			out.append(str(r["id"]))
	return out


## What the link said, taken into the cards. Returns true when a card should be on screen for it. Lines and the match-over card are the match's (see in_match).
func take(d: Dictionary) -> bool:
	var st: String = str(d.get("state", ""))
	if in_match:
		match st:
			"silent":
				line = "silent"
			"back":
				line = ""
			"off":
				line = "" if line != "gone" else line
				over = ""
			"gone":
				gone = true
				line = "gone"
			"paused_by_friend":
				line = "paused"
			"over_waiting":
				over = "waiting"
			"friend_wants_rematch":
				over = "wants"
			"friend_left":
				over = "left"
				gone = true
			"starting":
				over = ""
				line = ""
				gone = false
			"out_of_step":
				card = "out"
				saved = bool(d.get("saved", false))
				return true
		return false
	if st == "starting":
		if not MAY_START.has(card):
			return false   # after Cancel the link still says "starting" (Netcode's NetLan reports its "off" so); no match began
		card = ""
		code = ""
		games = []
		in_match = true
		over = ""
		gone = false
		line = ""
		return false
	if st == "failed":
		card = "failed"
		reason = str(d.get("reason", ""))
		code = str(d.get("code", code))
		report_line = ""
		return true
	if card == "":
		return false   # the player is not on these screens (they cancelled): a late state opens nothing
	match st:
		"host_waiting":
			card = "waiting"
			code = str(d.get("code", ""))
		"host_ready":
			card = "ready"
			code = ""
		"join_looking":
			games = (d.get("games", []) as Array).duplicate(true)
			if card != "code":
				card = "looking"
		"join_calling":
			card = "calling"
			code = str(d.get("code", code))
		"join_warning":
			card = "warning"
			match_info = (d.get("match", {}) as Dictionary).duplicate()
		"join_ready":
			card = "getting"
			building = false
		"join_building":
			card = "getting"
			building = true
	return true
