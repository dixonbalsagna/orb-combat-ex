class_name UiLanFlow
extends RefCounted
## Play over a network, the screens' side (docs/ui/lan-cards.md; Legal RL-337 to 339, RL-343). UI draws and decides nothing about the link: the host gives the HUD a link object (UiHud.lan_link) with these calls,
##   host(cfg), find(), join(code) -> bool, accept_warning(), cancel(), play_again(), leave(), save_report() -> String, local_slot() -> int
## and pushes each change of state to UiHud.net_state(d) (Netcode's NetLan.netState). No net class is named here: a build that packs no network never gets a link, and the row stays "Coming".
## This object holds which card is up, what the link last said and the code being typed, and says what each card shows. The code is held in memory and drawn, never written anywhere (Legal RL-338).

const CODE_LETTERS := "ACDEFHJKMNPRTVWX"   # Netcode's join-code letters (net/discovery.gd LETTERS; hud_check holds the two equal): only these can be typed
const CODE_LEN := 4
const FRIEND_BUILT := 75           # a friend's build seen this far and then no percent: built, and their notice is up
const ONLINE_CARDS: Array = ["onpaste", "onmaking", "onhost", "onreply", "onconnect"]   # play over the internet (docs/ui/online-cards.md)
const SAVE_REASONS: Array = ["version", "files", "world", "slow", "lost"]   # the "Couldn't start" cards carry Save a report (RL-343)
const MAY_START: Array = ["waiting", "ready", "getting", "calling", "starting", "warning", "onmaking", "onhost", "onreply", "onconnect"]   # the cards a match can begin from

## The card up: "" (none), "n0" (Host or Join), "waiting", "ready", "starting", "looking", "code", "calling", "getting", "failed", "out". The host's picks and the joining PC's warning are the setup page, not a card.
var card: String = "":
	set(v):
		if v != card:
			since = -1.0
			waited = 0.0
		card = v
var online: bool = false          # this attempt is over the internet
var paste_line: String = ""       # under the code or the paste button: why a paste was not taken, or that the code was copied
var code: String = ""            # the code to draw: the host's own, or the one this PC is calling
var games: Array = []            # J1: [{code, state}], in the order first heard
var typed: Array = [0, 0, 0, 0]  # the code being typed, as indexes into CODE_LETTERS
var slot: int = 0                # the lit slot of the code being typed
var match_info: Dictionary = {}  # J3: {planet_size, you, friend}
var reason: String = ""          # failed
var saved: bool = false          # out of step: whether the report saved by itself
const STILL_AFTER := 3.0         # seconds on "Getting your code" before the line says it is still looking
var waited: float = 0.0          # seconds on that card, on the HUD's clock (UiHud._lan_step); 0 on every other card
var since: float = -1.0          # the HUD clock when it came up (-1: not counted yet). Any change of card starts it again (see card)
var report_line: String = ""     # after Save a report: what happened
var building: bool = false
var progress: int = -1           # this PC's own build of the match so far, a percent (Netcode's "progress"), or -1: the waiting and building cards say it
var friend_building: int = -1    # the friend's PC's build so far, a percent (Netcode's "building" on host_ready), or -1: the friend-is-here card says it
var friend_far: int = -1         # the furthest it has been: past FRIEND_BUILT, a card with no percent means the friend is reading the notice
var in_match: bool = false       # a network match is on this screen (until leave)
var over: String = ""            # on the match-over card: "", "waiting" (this PC pressed Play again), "wants" (the friend did), "left"
var quiet: bool = false           # Play again pressed and nothing heard for a while (NetLan.CARD_QUIET_MS)
var gone: bool = false           # the friend is gone: the computer plays their side
var line: String = ""            # the one network line in a match: "silent", "paused", "gone" or ""
var aura_history: Array = []      # the auras worn before this one on the aura card, for Back one step
var aura_replace := false         # the slots are full and Keep this look was pressed: the next slot pressed is replaced


func reset() -> void:
	card = ""
	online = false
	paste_line = ""
	code = ""
	games = []
	typed = [0, 0, 0, 0]
	slot = 0
	match_info = {}
	reason = ""
	saved = false
	report_line = ""
	building = false
	progress = -1
	friend_building = -1
	friend_far = -1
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


## A code as it is drawn: groups of five, so two people can see it came over whole. What is copied is the code itself.
static func grouped(code_text: String) -> String:
	var out := PackedStringArray()
	var i := 0
	while i < code_text.length():
		out.append(code_text.substr(i, 5))
		i += 5
	return " ".join(out)


## The words for a paste that was not taken (Netcode's paste_why()); "" when it was. On the host's card the wrong kind is a friend who chose Host too.
static func refusal(why: String, on_host: bool = false) -> String:
	if why == "code_kind" and on_host:
		return word("online_why_host_code")
	return "" if why == "" else word("online_why_" + (why if ["code_kind", "version", "code_old"].has(why) else "code_bad"))


## Whether a pasted text is this code (spaces, dashes and line breaks aside): the host's own, still on the clipboard after Copy.
static func same_code(text: String, mine: String) -> bool:
	return mine != "" and _squash(text) == _squash(mine)


static func _squash(t: String) -> String:
	for c in [" ", "\n", "\r", "\t", "-"]:
		t = t.replace(c, "")
	return t.to_upper()


## A failure or end line in the words of this way of playing: online says "computer", since the friend may be on a Mac.
func said(key: String) -> String:
	if online:
		var alt: String = UiData.t("prompt.lan_" + key + "_online")
		if alt != "prompt.lan_" + key + "_online":
			return alt
	return word(key)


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
			rows = [{"id": "host", "label": word("host"), "enabled": true}, {"id": "join", "label": word("join"), "enabled": true}]
			if UiData.feature("aura_pick"):
				rows.append({"id": "aura", "label": UiData.fmt("prompt.aura_tile", {"look": UiAura.label(UiAura.mine())}), "enabled": true})
			rows.append(back)
		"aura":
			var worn: Dictionary = UiAura.mine()
			rows = [{"id": "aura_random", "label": UiData.t("prompt.aura_random"), "enabled": true},
				{"id": "aura_undo", "label": UiData.t("prompt.aura_undo"), "enabled": not aura_history.is_empty()},
				{"id": "aura_keep", "label": UiData.t("prompt.aura_cancel_keep" if aura_replace else "prompt.aura_keep"), "enabled": aura_replace or (not worn.is_empty() and not UiAura.slots().has(worn))},
				{"id": "back", "label": UiData.t("prompt.aura_done"), "enabled": true}]
			lines = [{"t": UiData.t("prompt.aura_replace" if aura_replace else "prompt.aura_title"), "dim": false}]
		"on0":
			# The privacy lines are read before anything is sent: Host and Join are under them (Legal RL-423).
			rows = [{"id": "host", "label": word("host"), "enabled": true}, {"id": "join", "label": word("join"), "enabled": true}]
			if UiData.feature("aura_pick"):
				rows.append({"id": "aura", "label": UiData.fmt("prompt.aura_tile", {"look": UiAura.label(UiAura.mine())}), "enabled": true})
			rows.append(back)
			lines = [{"t": word("online_privacy"), "dim": false}, {"t": word("online_roles"), "dim": false}]
		"onpaste":
			rows = [{"id": "paste", "label": word("online_paste"), "enabled": true}] + cancel
			lines = [{"t": word("online_paste_ask"), "dim": false}]
		"onmaking":
			rows = cancel
			lines = [{"t": word("online_still" if waited >= STILL_AFTER else "online_making"), "dim": false}]
		"onhost":
			rows = [{"id": "copy", "label": word("online_copy"), "enabled": true}, {"id": "paste", "label": word("online_paste_reply"), "enabled": true}] + cancel
			lines = [{"t": word("online_send_code"), "dim": false}, {"t": grouped(code), "dim": true}]
		"onreply":
			rows = [{"id": "copy", "label": word("online_copy_reply"), "enabled": true}] + cancel
			lines = [{"t": word("online_send_reply"), "dim": false}, {"t": grouped(code), "dim": true}]
		"onconnect":
			rows = cancel
			lines = [{"t": word("online_connecting"), "dim": false}]
		"waiting":
			rows = cancel
			lines = [{"t": word("waiting"), "dim": false}, {"t": word("your_code"), "dim": false}]
			if progress >= 0:
				lines.append({"t": word("building_p").replace("{p}", str(progress)), "dim": true})   # this PC's match, still being built behind the card
			big = code
			lines.append({"t": word("pick_hint"), "dim": true, "after": true})
		"ready":
			rows = cancel
			var there: String = word("friend_reading") if friend_far >= FRIEND_BUILT else word("here")
			lines = [{"t": there if friend_building < 0 else word("friend_building").replace("{p}", str(friend_building)), "dim": false}]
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
			lines = [{"t": (word("building") if progress < 0 else word("building_p").replace("{p}", str(progress))) if building else word("getting"), "dim": false}]
		"failed":
			if SAVE_REASONS.has(reason):
				rows.append({"id": "report", "label": word("save_report"), "enabled": true})
			rows.push_front(back)   # the lit button is Back (lan-cards section 7)
			var fail: String = said("fail_" + reason).replace("{code}", code)
			if reason == "no_route" and UiModes.mode("lan").size() > 0 and not UiData.feature("testers_package"):
				fail += " " + word("fail_no_route_lan")   # the home network is another way only where the copy offers it
			lines = [{"t": fail, "dim": false}]
		"out":
			rows = [{"id": "menu", "label": word("back_menu"), "enabled": true}]
			lines = [{"t": said("out") + (" " + word("out_saved") if saved else ""), "dim": false}]
	if paste_line != "" and ONLINE_CARDS.has(card):
		lines.append({"t": paste_line, "dim": false, "after": false})
	if report_line != "" and card == "failed":
		lines.append({"t": report_line, "dim": true})
	var out := {"rows": rows, "lines": lines, "code": big, "slots": slots}
	if online:
		out["title"] = word("online_title")
	if card == "onmaking":
		out["wait"] = waited
	if card == "n0" and UiData.feature("aura_pick"):
		out["aura"] = UiAura.mine()   # the look that will be worn, shown beside Host and Join
	if card == "aura":
		var mine: Dictionary = UiAura.mine()
		var tiles: Array = []
		for id in [""] + UiAura.patterns():
			tiles.append({"id": "pat:" + str(id), "label": UiAura.pattern_name(str(id)), "lit": str(mine.get("pattern", "")) == str(id)})
		var swatches: Array = []
		for c in [""] + UiAura.colours():
			swatches.append({"id": "col:" + str(c), "label": UiAura.colour_name(str(c)), "lit": not mine.is_empty() and str(mine.get("colour", "")) == str(c)})
		out["aura"] = mine
		out["tiles"] = tiles
		out["swatches"] = swatches
		var kept: Array = []
		var all: Array = UiAura.slots()
		for i in range(all.size()):
			kept.append({"id": "slot_aura:%d" % i, "label": str(i + 1), "look": all[i], "lit": not (all[i] as Dictionary).is_empty() and all[i] == mine})
		out["kept"] = kept
	return out


## A press on the aura card: a pattern, a colour, Random or Back one step. What is worn is saved at once. True if the aura changed.
func aura_pick(row: String, rng: RandomNumberGenerator) -> bool:
	var was: Dictionary = UiAura.mine()
	var to: Dictionary = was
	if row.begins_with("pat:"):
		var p: String = row.substr(4)
		to = {} if p == "" else {"pattern": p, "colour": str(was.get("colour", ""))}
	elif row.begins_with("col:"):
		# A colour needs a pattern to wear it: on the fighter's own glow it takes the first one.
		to = {"pattern": str(was.get("pattern", UiAura.patterns()[0])), "colour": row.substr(4)}
	elif row == "aura_random":
		to = UiAura.random(rng, was)
	elif row == "aura_keep":
		if aura_replace:
			aura_replace = false
			return false
		if was.is_empty() or UiAura.slots().has(was):
			return false
		var free: int = UiAura.slots().find({})
		if free >= 0:
			UiAura.keep_in(free, was)
		else:
			aura_replace = true   # never overwritten quietly: the player picks which one goes
		return false
	elif row.begins_with("slot_aura:"):
		var i: int = int(row.trim_prefix("slot_aura:"))
		var there: Dictionary = UiAura.slots()[clampi(i, 0, UiAura.SLOTS - 1)]
		if aura_replace or there.is_empty():
			# A full set being replaced, or an empty slot pressed: what is worn goes there.
			aura_replace = false
			UiAura.keep_in(i, was)
			return false
		to = there
	elif row == "aura_undo":
		if aura_history.is_empty():
			return false
		UiAura.keep(aura_history.pop_back())
		return true
	else:
		return false
	to = UiAura.clean(to)
	if to == was:
		return false
	aura_history.append(was)
	if aura_history.size() > 30:
		aura_history.pop_front()
	UiAura.keep(to)
	return true


## The focusable ids of the card up, in order: the code's slots first, then the rail's buttons that can be pressed.
func row_ids() -> Array:
	var out: Array = []
	var v: Dictionary = view()
	for i in range((v["slots"] as Array).size()):
		out.append("slot%d" % i)
	for r in v["rows"]:
		if bool(r["enabled"]):
			out.append(str(r["id"]))
	for t in (v.get("tiles", []) as Array) + (v.get("swatches", []) as Array) + (v.get("kept", []) as Array):
		out.append(str(t["id"]))
	return out


## What the link said, taken into the cards. Returns true when a card should be on screen for it. Lines and the match-over card are the match's (see in_match).
func take(d: Dictionary) -> bool:
	var st: String = str(d.get("state", ""))
	quiet = bool(d.get("quiet", false))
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
		code = "" if online else str(d.get("code", code))   # an online code is an address: not kept once it is of no use
		paste_line = ""
		report_line = ""
		return true
	if card == "":
		return false   # the player is not on these screens (they cancelled): a late state opens nothing
	match st:
		"online_making":
			card = "onmaking"
			paste_line = ""
		"online_host_code":
			if card != "onhost":
				paste_line = ""
			card = "onhost"
			code = str(d.get("code", code))
		"online_join_reply":
			if card != "onreply":
				paste_line = ""
			card = "onreply"
			code = str(d.get("code", code))
		"online_connecting":
			card = "onconnect"
			code = ""
			paste_line = ""
		"host_waiting":
			friend_far = -1   # nobody is on the line: a new friend builds afresh
			if online:
				return true   # the online host's card stays as it is while its match builds
			card = "waiting"
			code = str(d.get("code", ""))
			progress = int(d.get("progress", -1))
		"host_ready":
			card = "ready"
			code = ""
			friend_building = int(d.get("building", -1))
			friend_far = maxi(friend_far, friend_building)
			if friend_building >= 0:
				friend_building = friend_far   # their load is several jobs: the percent shown only rises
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
			progress = -1
		"join_building":
			var was: int = progress if card == "getting" and building else -1
			card = "getting"
			building = true
			progress = maxi(was, int(d.get("progress", -1)))   # this PC's load is several jobs: the percent shown only rises
	return true
