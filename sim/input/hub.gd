class_name SimInputHub
extends RefCounted
## The host's whole input side in one object (I2c): which device drives which human slot, the layout for each, and the
## intent v2 for a slot on a tick. The host (render/core/sim_host.gd) feeds it key, pad and touch events as they arrive
## and asks intent(k) once per fixed tick for each human slot; it never builds an intent itself. Engine-agnostic, so a
## headless test drives it with scripted events and gets what the game would play.
##
## Local two-player (docs/controls/local-two-player.md). A device is a keyboard, one pad (by device id) or the touch
## screen. A device that drives no slot is assigned the first time it is used, in this order:
##   1. a human slot no device drives yet (a player the mouse or a T press made human), the lower slot first;
##   2. slot 0, if nobody is playing yet (the demo): the first input is player one;
##   3. slot 1, if it is the AI: the device joins as player two (join_pending / take_joins() ask the host to make the
##      slot human);
##   4. otherwise, when both players are driven, a pad or key goes to a slot on another kind of device (a player
##      changing device), and an extra pad is ignored. A second pad never takes slot 0 from a player using it.
## Player two can hand the slot back to the AI: leave(1), the pause menu's entry, or unplugging the pad that drives it.
## A network match (set_net_seat; switches.netSeat) is different: this PC has one seat, the other fighter is on the other PC. None
## of the order above applies there: whatever was last used drives the seat (a key, a button or trigger, or a stick going from
## rest past its line), the other fighter takes no device of this PC's, nothing joins or leaves, and a key doesn't take the seat
## from a pad with a button or trigger held. That player's settings are player one's, whichever slot the fighter is (_me).
## A solo keyboard player uses the solo layout; two keyboard players use the shared halves; one keyboard next to a pad is
## solo. Each slot has its own pad preset, so players choose Arena, Brawler or Simple for themselves.
## Every intent leaves here in its canonical form (SimIntent.canon), the grid a replay reproduces; nothing here is
## recorded, so replays are unaffected by who joined or how.

const NET_STICKS: Array = ["lx", "ly", "rx", "ry"]
const NET_ANALOG: Array = ["lx", "ly", "rx", "ry", "lt", "rt"]

var _net: bool = false        # a network match with its one seat (set_net_seat)
var _last: Dictionary = {}    # the device last used on this PC: {} none yet, {kind: "kb"} or {kind: "pad", dev}. Kept through menus and matches.
var push_pref: Array = ["stick", "stick"]   # per player, "Beam struggle push": "stick" or "face" (set_push_mode)
var _stick_word: Array = [null, null]   # per player, the "Controller has a second stick" option as the host last said it, null never
var _down: Dictionary = {}    # device id -> {control: true}: the buttons and triggers held and the stick axes past their line

var touch: SimTouch
var pad_preset: String = ""                  # the default pad layout
var pad_presets: Array = ["", ""]            # a slot's own pad layout; "" follows pad_preset
var touch_preset: String = "touch-simple"
var slot_device: Array = ["kb", "kb"]
var slot_pad: Array = [-1, -1]
var claimed: Array = [false, false]          # a device is driving this slot
var _pressed: Array = [false, false]         # a press has reached this slot's fighter since the match started (switches.lonePad)
var humans: Array = [false, false]
var layouts: Dictionary = {}      # "solo", "p1", "p2" -> SimLayout (keyboard)
var pads: Dictionary = {}         # device id -> SimLayout, built for the slot the pad drives
var notes: Array = []             # {kind: "joined" | "left", slot, device}, for UI's "P2 joined" line; take_notes() drains it
var _joins: Array = []
var _leaves: Array = []
## Each player's energy style: "hold" (momentary, the default), "toggle" (the old latch, the accessibility setting) or ""
## for the data default. Touch Full reads "toggle" as the toggle and anything else as its hybrid (a tap latches, a hold is
## momentary). The Simple layouts leave the mode to the director.
var mode_styles: Array = ["", ""]
## Each player's stance settings (the accessibility options): the one-shot arming ("" the device default: off, and on for touch Full;
## "on" or "off") and the trigger sensitivity (0 the data default, else the on threshold, 0.2 to 0.6).
var stance_oneshot_pref: Array = ["", ""]
var trigger_pref: Array = [0.0, 0.0]
## The two slow-button settings (Y, B, A; accessibility, layout only): a latched charge, and charges off. Per player, off by default.
var latch_charge_pref: Array = [false, false]
## Whether each slot's fighter is sent (launched), as the host says each tick (set_sent): a Simple slot's Guard held is then the air brake.
var sent_pref: Array = [false, false]
var send_pref: Array = [-2, -2]   # SimSkid.sendOf per slot (the host's word, each tick); -2 never told
var charges_off_pref: Array = [false, false]
var _was: Array = [false, false]
var _pad_used: Dictionary = {}    # device id -> true once that pad has pressed a button, pulled a trigger or pushed a stick past 0.5: the start menu's guess at player one's pad is only a guess until then
## A pad that dropped out comes back to the fighter it had (pad_disconnected, _home_of). Godot gives a plugged-in pad the lowest free number, so the number alone does not say which pad this is.
var finger_fn: Callable = SimInputNames.finger_on   # (pad id or -1, control id) -> the finger is on it now; a test sets its own
var _brake_keep: Array = [[], []]            # per slot, the brake holds a release_all took from a thrown fighter (_keep_brake)
var _brake_again: Array = [false, false]     # the game goes on: read them again at the next set_sent
var pad_identity: Callable = _joy_identity   # device id -> what tells this pad from another, "" when nothing does; a test sets its own
var _pad_key: Dictionary = {}                # device id -> its identity, read while it is plugged in (a pulled pad can't be asked)
var _away: Array = [null, null]              # per slot, the pad a person lost: {dev, key}, until a device takes the slot
var _came_back: bool = false                 # the last _pad_slot gave a lost pad its slot back: that press is spent on coming back
## Each player's hold styles (accessibility, layout only; docs/controls/hold-toggles.md): action ("guard", "dodge", "power", "transform") ->
## "hold" (the default) or "toggle". Energy has its own, `mode_styles`.
const HOLD_ACTIONS: Array = ["guard", "dodge", "power", "transform"]
var hold_style_pref: Array = [{}, {}]
## The right-hand attacks' settings (switches.rightStick, off; docs/controls/right-hand-attacks.md). Per player: the left-handed swap of a pad (SimSwap), the strike
## stick's style ("" the data default, "hold" or "toggle"), and the D-pad mirror ("auto": on for a pad the host says has no right stick; "on"; "off").
var hand_pref: Array = ["standard", "standard"]   # hand_layout: "standard" or "swapped" (Accessibility's rule 3): the swapped preset of the pad or the keyboard
var brace_style_pref: Array = ["", ""]            # the brace's assist: "" the data default (flick), "flick" or "press" (the button alone)
var strike_style_pref: Array = ["", ""]
var mirror_pref: Array = ["auto", "auto"]
var _hold_age: Array = [0, 0]               # the ticks each slot's right-stick hold has lasted (chargeLostCue: a hold let go of before stage 1 is told)
var _hold_lunged: Array = [false, false]     # the director started a lunge since this stick hold began (SimHaptics.take_heard)
var _hold_planted: Array = [false, false]    # and the charge in place planted (Encounter's charge_plant "stick")
var _plant_wait: Array = [-1, -1]            # the ticks left before a planted charge's pulse; -1 none
var _plant_kind: Array = ["", ""]            # "b" or "stick": which button has to be held still
var _ladder_prev: Array = [0, 0]             # the strike charge's rung each slot's pad last felt (take_haptics)
var _haptic_pending: Array = []
var _refusals: Array = []                  # every press the game let go of with no sign, for UI: [{slot, code, tick, button}] (take_refusals)
var _stick_wait: Array = [-1, -1]           # per slot: live ticks since a stick request began with no strike started, -1 when none is waiting             # the rumble the hub asked for since the host last took it
var struggle_pref: Array = [false, false]   # the host's word each tick that the slot's fighter is in a struggle (set_struggle)
var struggle_push_pref: Array = [false, false]   # ... and that the slot's push mode is the stick: the strike stick is read in the struggle as the push (set_struggle's second word)
var _pad_no_right_stick: Dictionary = {}   # device id -> true: the host says this pad has no right stick


func _init() -> void:
	SimInputData.ensure()
	SimInputData.netSeatFn = Callable()
	touch = SimTouch.new()
	pad_preset = SimInputData.default_preset("pad")
	touch_preset = SimInputData.default_preset("touch")
	layouts["solo"] = SimLayout.new(SimInputData.preset("kb-solo", 0))
	layouts["solo2"] = SimLayout.new(SimInputData.preset("kb-solo", 1))   # the same layout under player two's own remap
	layouts["p1"] = SimLayout.new(SimInputData.preset("kb-shared-p1", 0))
	layouts["p2"] = SimLayout.new(SimInputData.preset("kb-shared-p2", 1))
	if not SimInputData.preset("kb-solo-swapped", 0).is_empty():   # the left-handed keyboard (hand_layout "swapped")
		layouts["solo_sw"] = SimLayout.new(SimInputData.preset("kb-solo-swapped", 0))
		layouts["solo2_sw"] = SimLayout.new(SimInputData.preset("kb-solo-swapped", 1))


## Who is human this tick (the host reads f.ai == null). A slot that stopped being human is no longer driven.
func set_humans(h0: bool, h1: bool) -> void:
	humans = [h0, h1]
	for s in range(2):
		if _was[s] and not humans[s] and not _joins.has(s) and not (_net and claimed[s]):   # a network match's seat stays through the moment a trade leaves its fighter to the computer, until the claim moves
			_free(s)
		_was[s] = humans[s]


func _free(s: int) -> void:
	_pressed[s] = false
	_claim_release(s)
	claimed[s] = false
	slot_pad[s] = -1
	slot_device[s] = "kb"


func _taken(s: int) -> bool:
	return humans[s] or claimed[s] or _joins.has(s)


func pad_preset_of(slot: int) -> String:
	var p: String = str(pad_presets[_me(slot)])
	return p if p != "" else pad_preset


## The preset id a pad plays: the chosen one, or its swapped twin (`<id>-swapped`, derived by SimInputData) under hand_layout "swapped".
func _hand_preset(id: String, slot: int) -> String:
	if str(hand_pref[_me(slot)]) == "swapped" and not SimSwap.is_swapped_id(id) and not SimInputData.preset(SimSwap.swapped_id(id), _me(slot)).is_empty():
		return SimSwap.swapped_id(id)
	return id


func _kb_shared() -> bool:
	return net_seat() < 0 and _taken(0) and _taken(1) and slot_device[0] == "kb" and slot_device[1] == "kb"


func _kb_layout(slot: int) -> SimLayout:
	if _kb_shared():
		return layouts["p1"] if slot == 0 else layouts["p2"]
	return layouts[_solo_id(slot)]


## The solo keyboard layout a slot plays: the standard one, or the swapped one when its hand_layout is swapped (and the preset exists).
func _solo_id(slot: int) -> String:
	var base: String = "solo" if _me(slot) == 0 else "solo2"
	if str(hand_pref[_me(slot)]) == "swapped" and layouts.has(base + "_sw"):
		return base + "_sw"
	return base


## Whatever the slot's previous device held is let go, so nothing sticks.
func _claim_release(slot: int) -> void:
	match slot_device[slot]:
		"kb":
			var other: int = 1 - slot
			if net_seat() >= 0 or not (_taken(other) and slot_device[other] == "kb"):   # the other player may still be on the keyboard (never in a network match)
				for l in layouts.values():
					l.release_all()
		"pad":
			if pads.has(slot_pad[slot]):
				pads[slot_pad[slot]].release_all()
		"touch":
			touch.release_all()


## A device took a slot.
func _claim(slot: int, device: String) -> void:
	_pressed[slot] = true   # only a press claims
	if slot_device[slot] != device:
		_claim_release(slot)
		slot_device[slot] = device
	claimed[slot] = true
	_away[slot] = null


## Which slot a device that drives none should take (the order in the header), or -1. May start a join.
func _assign(device: String) -> int:
	for s in range(2):
		if (humans[s] or _joins.has(s)) and not claimed[s]:
			return s
	if not _taken(0):
		return 0
	# One person against the computer (timing.json switches.lonePad, off): a pad takes their fighter over only while nothing has pressed it since
	# the match started (a pad that woke late). Once it has, the pad joins as player two, as always.
	if device == "pad" and not _taken(1) and not _pressed[0] and bool(SimInputData.t(["switches", "lonePad"], false)):
		return 0
	if not _taken(1):
		_joins.append(1)
		notes.append({"kind": "joined", "slot": 1, "device": device})
		return 1
	for s in range(2):
		if slot_device[s] != device:
			return s
	return -1


## Whether a device that drives no slot would join as player two now: player one is playing and slot 1 is the AI. UI shows
## "P2: press any button to join" while this is true.
func joinable() -> bool:
	return net_seat() < 0 and _taken(0) and not _taken(1)


## Whether a Start press on this pad should join instead of pausing: the pad drives no slot yet and a second player could join.
## A pad that is playing, or any pad when nobody could join (the demo, two players already), still pauses with Start.
func start_joins(dev: int) -> bool:
	for s in range(2):
		if slot_pad[s] == dev and claimed[s]:
			return false
	return joinable()


## Back on its own opens and closes the button page (pad_answers). The host hands every pad button here, a menu open or not,
## and shows the page when this says true: on the release of a Back that no chord used (Back with a direction is a target
## action, Back with RB is "report this"), and never for the Back that brings a second player in.
var _page_back: Dictionary = {}   # device -> Back is down: whether it is still its own
var _page_rb: Dictionary = {}     # device -> RB is down


func page_press(dev: int, name: String, down: bool) -> bool:
	if name == "back":
		if down:
			_page_back[dev] = SimInputData.pad_answers_on() and not start_joins(dev) and not bool(_page_rb.get(dev, false))
			return false
		var open: bool = bool(_page_back.get(dev, false))
		_page_back.erase(dev)
		return open
	if name == "rb":
		_page_rb[dev] = down
	if down and _page_back.has(dev):
		_page_back[dev] = false
	return false


## Slots to make human (the host toggles the AI off) and slots to hand back to the AI; each call drains its list.
func take_joins() -> Array:
	var j: Array = _joins.duplicate()
	_joins.clear()
	return j


func take_leaves() -> Array:
	var l: Array = _leaves.duplicate()
	_leaves.clear()
	return l


func take_notes() -> Array:
	var n: Array = notes.duplicate()
	notes.clear()
	return n


## Player two hands the slot back to the AI (the pause menu's entry). False for slot 0 or a slot that is not human.
func leave(slot: int) -> bool:
	if net_seat() >= 0 or slot != 1 or not (humans[1] or claimed[1]):
		return false
	var dev: String = str(slot_device[1])
	_away[1] = null
	_free(1)
	_leaves.append(1)
	notes.append({"kind": "left", "slot": 1, "device": dev})
	return true


## A key by its KeyboardEvent code ("KeyF", "Space", "Shift"). Returns true if a keyboard preset uses it. A key in a
## keyboard layout is what claims or joins; other keys do nothing here.
func key(code: String, down: bool) -> bool:
	var c: String = "kb:" + code
	var used: bool = false
	var live_solo: Array = [_solo_id(0), _solo_id(1)]
	for name in layouts:
		var l: SimLayout = layouts[name]
		if str(name).begins_with("solo") and not live_solo.has(name):
			if not down:
				l.release(c)   # a layout nobody plays still lets go of what it held
			continue
		if down:
			if l.press(c):
				used = true
		else:
			l.release(c)
	if down and used:
		_kb_input(c)
	return used


func _kb_input(c: String) -> void:
	if net_seat() >= 0:
		note_key()
		if str(_last.get("kind", "")) == "kb":
			_follow()
		return
	var kbs: Array = []
	for s in range(2):
		if _taken(s) and slot_device[s] == "kb":
			kbs.append(s)
	if kbs.size() == 2:
		for s in kbs:
			if _kb_layout(s).has_control(c):
				_claim(s, "kb")
		return
	if kbs.size() == 1 and (claimed[kbs[0]] or humans[kbs[0]]):
		_claim(kbs[0], "kb")
		return
	var s2: int = _assign("kb")
	if s2 >= 0:
		_claim(s2, "kb")


func _pad(dev: int, slot: int) -> SimLayout:
	if not _pad_key.has(dev):
		_pad_key[dev] = str(pad_identity.call(dev))
	if not pads.has(dev):
		pads[dev] = SimLayout.new(SimInputData.preset(_hand_preset(pad_preset_of(slot), slot), _me(slot)))
		_apply_hold_styles(pads[dev], slot)   # before the press that made it: a toggled guard toggles on a new pad's first press too
	return pads[dev]


## What tells one pad from another: its serial number where the system gives one, else its make and model. Held only in memory, as a digest: it is never written, sent or shown.
static func _joy_identity(dev: int) -> String:
	if not Input.get_connected_joypads().has(dev):
		return ""   # no such pad (a test, or one just pulled): asking the engine about it is an error
	var info: Dictionary = Input.get_joy_info(dev)
	var serial: String = str(info.get("serial_number", ""))
	if serial != "":
		return ("serial:" + serial).md5_text()
	var make: String = "%s:%s:%s" % [str(info.get("vendor_id", "")), str(info.get("product_id", "")), str(info.get("raw_name", ""))]
	return "" if make == "::" else ("model:" + make).md5_text()


## The slot a pad that was lost goes back to, or -1 for the usual rule. Among the slots still waiting: the one whose pad it matches (serial or model); where two match (two of a model, no serial) or nothing is known,
## the one that had this device number, which is right when player one's is plugged back first; and when only one is waiting, that one.
func _home_of(dev: int) -> int:
	var open: Array = []
	for s in range(2):
		if _away[s] != null and not claimed[s]:
			open.append(s)
	if open.is_empty():
		return -1
	var key: String = str(pad_identity.call(dev))
	var same: Array = open.filter(func(s): return key != "" and str(_away[s]["key"]) == key)
	if same.size() == 1:
		return int(same[0])
	var among: Array = open if same.is_empty() else same
	for s in among:
		if int(_away[s]["dev"]) == dev:
			return int(s)
	return int(among[0]) if among.size() == 1 else -1


## The slot a pad drives, or -1: the one it has, else the one it lost, else a new assignment.
func _pad_slot(dev: int) -> int:
	_came_back = false
	for s in range(2):
		if slot_pad[s] == dev and claimed[s]:
			return s
	var home: int = _home_of(dev)
	if home >= 0:
		if home == 1 and not humans[1] and not _joins.has(1):   # player two went to the computer at the drop: this is a join, as any other
			_joins.append(1)
			notes.append({"kind": "joined", "slot": 1, "device": "pad"})
		slot_pad[home] = dev
		_claim(home, "pad")
		_came_back = true
		return home
	# One person's first press takes player one. The start menu puts player one on "the first connected pad", which on a PC with a phantom or a second device (a virtual pad, a headset
	# dongle) is not the pad in the person's hands; if that pad has never been used, a different pad's first press is the person, not a second player, and takes the slot.
	if slot_device[0] == "pad" and claimed[0] and slot_pad[0] != dev and not _pad_used.get(slot_pad[0], false) and not (slot_device[1] == "pad" and slot_pad[1] == dev):
		if pads.has(slot_pad[0]):
			pads[slot_pad[0]].release_all()
			pads.erase(slot_pad[0])
		slot_pad[0] = dev
		_claim(0, "pad")
		return 0
	var s2: int = _assign("pad")
	if s2 < 0:
		return -1
	if slot_pad[s2] != -1 and slot_pad[s2] != dev:
		if pads.has(slot_pad[s2]):
			pads[slot_pad[s2]].release_all()
			pads.erase(slot_pad[s2])
	slot_pad[s2] = dev
	_claim(s2, "pad")
	return s2


## A pad was unplugged (Input.joy_connection_changed): its layout is dropped with every control it held, so a stick held at
## the moment of the disconnect does not keep flying. If it drove player two, the slot goes back to the AI; if it drove
## player one, the slot goes back to the keyboard.
func pad_disconnected(dev: int) -> void:
	_down.erase(dev)
	if str(_last.get("kind", "")) == "pad" and int(_last["dev"]) == dev:
		_last = {"kind": "kb"}
	for s in range(2):
		if slot_pad[s] == dev:
			_keep_brake(s)
	if pads.has(dev):
		pads[dev].release_all()
		pads.erase(dev)
	var seat: int = net_seat()
	if seat >= 0:   # a network match: the seat stays this PC's and the keyboard has it at once; nothing leaves and no keyboard is split
		if slot_pad[seat] == dev:
			slot_pad[seat] = -1
			slot_device[seat] = "kb"
		_pad_key.erase(dev)
		return
	for s in range(2):
		if slot_pad[s] == dev:
			var had: bool = claimed[s]
			var key: String = str(_pad_key.get(dev, ""))
			if s == 1:
				leave(1)
			else:
				_free(0)
			slot_pad[s] = -1
			if had:
				_away[s] = {"dev": dev, "key": key}
	_pad_key.erase(dev)


## The right stick, x right and y up (the strike stick; with the left-handed swap it is the one that moves). Like the left stick, it does not join on its own.
func pad_stick_right(dev: int, x: float, y: float) -> void:
	if net_seat() >= 0:
		_net_stick(dev, "pad:rs", "rx", "ry", x, y)
		return
	for s in range(2):
		if slot_pad[s] == dev and claimed[s]:
			_pad(dev, s).axis("pad:rs", x, y)
			if absf(x) > 0.5 or absf(y) > 0.5:
				_pad_used[dev] = true
				_claim(s, "pad")
			return


## THE SLIDE PRACTICE ROOM (docs/controls/skid-practice-room.md). UI says when it opens and closes. While it's open the D-pad is the room's and no move: left and right change the rumble (heard from the
## next slide), up keeps it, down does nothing yet. The room is player one's. UI reads skid_rumble() each frame, saves `liked`, and restores it at start with set_skid_liked.
var practice_room: bool = false


func set_practice_room(on: bool) -> void:
	practice_room = on
	SimHaptics.set_skid_room(0, on)


## {id, name: what to show, liked: the one showing is the kept one, liked_id: "" none kept}
func skid_rumble() -> Dictionary:
	var id: String = SimHaptics.skid_pick(0)
	var kept: String = SimHaptics.skid_liked(0)
	return {"id": id, "name": SimHaptics.SKID_NAMES[id], "liked": id == kept, "liked_id": kept}


func set_skid_liked(id: String) -> void:
	SimHaptics.set_skid_liked(0, id)


func _room_dpad(name: String) -> void:
	match name:
		"dpad_left":
			SimHaptics.skid_room_step(0, -1)
		"dpad_right":
			SimHaptics.skid_room_step(0, 1)
		"dpad_up":
			SimHaptics.set_skid_liked(0, SimHaptics.skid_pick(0))


## A pad button by position name: south, east, west, north, lb, rb, l3, r3, start, back, dpad_up, ... Any button joins.
func pad_button(dev: int, name: String, down: bool) -> void:
	if net_seat() >= 0:
		_net_button(dev, name, down)
		return
	if down:
		var s: int = _pad_slot(dev)
		if s < 0:
			return
		if _came_back:
			_pad_used[dev] = true
			return   # the press that brings a lost pad back is not a move (its release finds nothing held)
		if practice_room and name.begins_with("dpad_"):
			_room_dpad(name)   # (its release finds nothing held)
			_pad_used[dev] = true
			_claim(s, "pad")
			return
		_pad(dev, s).press("pad:" + name)
		_pad_used[dev] = true
		_claim(s, "pad")
	elif pads.has(dev):
		pads[dev].release("pad:" + name)


## An analog trigger ("lt", "rt"), 0 to 1.
func pad_trigger(dev: int, name: String, v: float) -> void:
	if net_seat() >= 0:
		_net_trigger(dev, name, v)
		return
	if v >= SimInputData.tf(["stick", "triggerOn"], 0.35):
		var s: int = _pad_slot(dev)
		if s < 0:
			return
		_pad(dev, s).analog("pad:" + name, v)
		_pad_used[dev] = true
		_claim(s, "pad")
	elif pads.has(dev):
		pads[dev].analog("pad:" + name, v)


## The left stick, x right and y up. A stick alone does not join; it moves a pad that already drives a slot.
func pad_stick(dev: int, x: float, y: float) -> void:
	if net_seat() >= 0:
		_net_stick(dev, "pad:ls", "lx", "ly", x, y)
		return
	for s in range(2):
		if slot_pad[s] == dev and claimed[s]:
			_pad(dev, s).axis("pad:ls", x, y)
			if absf(x) > 0.5 or absf(y) > 0.5:
				_pad_used[dev] = true
				_claim(s, "pad")
			return


## ---- A network match's one seat (switches.netSeat) ----

## The host's word at a network match's start: this PC plays the fighter in `slot`, and `listed` is Input.get_connected_joypads().
## The seat opens on the device last used (menus included); before anything has been used, or when that pad has gone, on the first
## pad listed, else the keyboard: a guess the first thing used takes over. slot -1 ends it (every match start). With the switch off
## it only ends it, so the host's own choice stands.
func set_net_seat(slot: int, listed: Array = []) -> void:
	_pressed = [false, false]   # every match start comes through here
	if _net:   # a pad built under the seat's settings doesn't outlive the seat
		for l in pads.values():
			l.release_all()
		pads.clear()
	_net = false
	SimInputData.netSeatFn = Callable()
	if slot < 0 or not SimInputData.net_seat_on():
		return
	var kind: String = str(_last.get("kind", ""))
	var dev: int = -1
	if kind == "pad" and listed.has(int(_last["dev"])):
		dev = int(_last["dev"])
	elif kind != "kb" and not listed.is_empty():
		dev = int(listed[0])
	_net = true
	SimInputData.netSeatFn = net_seat
	_joins.clear()
	_away = [null, null]
	var other: int = 1 - slot
	claimed[other] = false
	slot_pad[other] = -1
	slot_device[other] = "kb"
	claimed[slot] = true
	slot_pad[slot] = dev
	slot_device[slot] = "pad" if dev >= 0 else "kb"
	if dev >= 0:
		pads.erase(dev)   # built afresh under this seat's preset
		_pad(dev, slot)


## This PC's seat in a network match, or -1 when there is none. It is the claimed one, so it goes where Netcode moves the claim
## (a trade: NetLan.moveHub).
func net_seat() -> int:
	if _net:
		for s in range(2):
			if claimed[s]:
				return s
	return -1


## Every key, pad button and pad axis as the host gets it, menus and loading screens included. It records what was last used and
## moves no seat: that is set_net_seat's and the match's own input.
func note_input(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.pressed and not e.echo:
			note_key()
	elif e is InputEventJoypadButton:
		var name: String = str(SimInputNames.PAD_BUTTONS.get(e.button_index, ""))
		if name != "":
			note_pad(e.device, name, 1.0 if e.pressed else 0.0)
	elif e is InputEventJoypadMotion:
		var axis: String = str({JOY_AXIS_LEFT_X: "lx", JOY_AXIS_LEFT_Y: "ly", JOY_AXIS_RIGHT_X: "rx", JOY_AXIS_RIGHT_Y: "ry", JOY_AXIS_TRIGGER_LEFT: "lt", JOY_AXIS_TRIGGER_RIGHT: "rt"}.get(e.axis, ""))
		if axis != "":
			note_pad(e.device, axis, e.axis_value)


## The device last used on this PC: {} none yet, {kind: "kb"} or {kind: "pad", dev}. Read only (UI's help goes by it).
func last_used() -> Dictionary:
	return _last.duplicate()


## A key was pressed. Not the device last used while the pad that was has a button or trigger held (a bumped key).
func note_key() -> void:
	if str(_last.get("kind", "")) == "pad" and _holds(int(_last["dev"])):
		return
	_last = {"kind": "kb"}


## A pad control's value: a button by its position name (1 down, 0 up), "lt" or "rt" (0 to 1), or a stick axis "lx", "ly", "rx",
## "ry" (-1 to 1). Only going from off to on counts as use, so a stuck trigger or a drifting stick counts once.
func note_pad(dev: int, control: String, v: float) -> void:
	var on_at: float = 0.5
	var off_at: float = 0.5
	if NET_STICKS.has(control):
		on_at = SimInputData.tf(["netSeat", "stickTake"], 0.5)
		off_at = SimInputData.tf(["netSeat", "stickRest"], 0.25)
	elif control == "lt" or control == "rt":
		on_at = SimInputData.tf(["stick", "triggerOn"], 0.35)
		off_at = on_at * 0.5
	var held: Dictionary = _down.get(dev, {})
	if absf(v) >= on_at:
		if not held.has(control):
			held[control] = true
			_last = {"kind": "pad", "dev": dev}
	elif absf(v) < off_at:
		held.erase(control)
	_down[dev] = held


## A button or trigger held on dev (a stick doesn't count: it can drift).
func _holds(dev: int) -> bool:
	for c in _down.get(dev, {}):
		if not NET_STICKS.has(c):
			return true
	return false


## The seat goes to the device last used, letting go of what the old one held.
func _follow() -> void:
	var s: int = net_seat()
	if s < 0 or _last.is_empty():
		return
	var pad: bool = str(_last["kind"]) == "pad"
	var device: String = "pad" if pad else "kb"
	var dev: int = int(_last["dev"]) if pad else -1
	if slot_device[s] == device and slot_pad[s] == dev:
		return
	_claim_release(s)
	slot_device[s] = device
	slot_pad[s] = dev
	if pad:
		pads.erase(dev)
		_pad(dev, s)


## The seat, when it is this pad that drives it; else -1.
func _net_seat_of(dev: int) -> int:
	var s: int = net_seat()
	return s if s >= 0 and slot_device[s] == "pad" and slot_pad[s] == dev else -1


## ... and the seat goes to dev when dev is what was last used: a stick or trigger in use, never one resting.
func _follow_pad(dev: int) -> void:
	if str(_last.get("kind", "")) == "pad" and int(_last["dev"]) == dev:
		_follow()


func _net_button(dev: int, name: String, down: bool) -> void:
	note_pad(dev, name, 1.0 if down else 0.0)
	if not down:
		if pads.has(dev):
			pads[dev].release("pad:" + name)
		return
	_last = {"kind": "pad", "dev": dev}   # a press is a use, whatever was held before it
	_follow()
	var s: int = _net_seat_of(dev)
	if s < 0:
		return
	if practice_room and name.begins_with("dpad_"):
		_room_dpad(name)
		return
	_pad(dev, s).press("pad:" + name)
	_pad_used[dev] = true


func _net_trigger(dev: int, name: String, v: float) -> void:
	note_pad(dev, name, v)
	var on: bool = v >= SimInputData.tf(["stick", "triggerOn"], 0.35)
	if on:
		_follow_pad(dev)
		var s: int = _net_seat_of(dev)
		if s >= 0:
			_pad(dev, s).analog("pad:" + name, v)
			_pad_used[dev] = true
	elif pads.has(dev):
		pads[dev].analog("pad:" + name, v)


func _net_stick(dev: int, control: String, ax: String, ay: String, x: float, y: float) -> void:
	note_pad(dev, ax, x)
	note_pad(dev, ay, y)
	var take: float = SimInputData.tf(["netSeat", "stickTake"], 0.5)
	var used: bool = absf(x) >= take or absf(y) >= take
	if used:
		_follow_pad(dev)
	var s: int = _net_seat_of(dev)
	if s >= 0:
		_pad(dev, s).axis(control, x, y)
		if used:
			_pad_used[dev] = true


## A finger down on a touch control (the host names the widget: SimTouch.widget_at). The touch screen is one device: it
## takes a slot like any other (the demo's player one, else it joins as player two).
func touch_down(id: int, x: float, y: float, widget: String) -> void:
	var seat: int = net_seat()
	if widget != "" and seat >= 0:
		_claim(seat, "touch")
		slot_pad[seat] = -1
		touch.touch_down(id, x, y, widget)
		return
	if widget != "":
		var slot: int = -1
		for s in range(2):
			if slot_device[s] == "touch" and claimed[s]:
				slot = s
		if slot < 0:
			slot = _assign("touch")
			if slot >= 0:
				_claim(slot, "touch")
		if slot < 0:
			return
	touch.touch_down(id, x, y, widget)


func touch_move(id: int, x: float, y: float) -> void:
	touch.touch_move(id, x, y)


func touch_up(id: int) -> void:
	touch.touch_up(id)


## The intent v2 for a human slot this tick, canonical, from whichever device holds the slot. Call once per slot per tick.
func intent(slot: int) -> SimIntent:
	if net_seat() >= 0 and slot != net_seat():
		return SimIntent.canon(SimIntent.new())   # the other PC's fighter: no device of this PC's reaches it
	var drops: Array = []
	var tl: SimLayout = null   # the layout that built this slot's intent: its target actions (switches.targetActions)
	var i: SimIntent
	var style: String = mode_style_of(slot)
	match slot_device[slot]:
		"pad":
			var d: int = slot_pad[slot]
			if pads.has(d):
				pads[d].set_mode_style(style)
				pads[d].set_stance_oneshot(stance_oneshot_of(slot))
				pads[d].set_sent(bool(sent_pref[slot]))
				pads[d].guard_down = bool(_guard_down[slot])
				pads[d].set_send(int(send_pref[slot]))
				pads[d].set_latch_charge(latch_charge_of(slot))
				pads[d].set_charges_off(charges_off_of(slot))
				pads[d].set_strike_style(strike_style_of(slot))
				pads[d].set_struggle(bool(struggle_pref[slot]), bool(struggle_push_pref[slot]))
				pads[d].set_brace_flick(brace_style_of(slot) == "flick")
				pads[d].set_mirror_dpad(mirror_on(slot))
				_apply_hold_styles(pads[d], slot)
				if float(trigger_pref[_me(slot)]) > 0.0:
					pads[d].set_trigger_threshold(float(trigger_pref[_me(slot)]))
				i = pads[d].build()
				tl = pads[d]
				drops = pads[d].take_dropped()
			else:
				i = SimIntent.new()
		"touch":
			touch.set_mode_style(style)
			touch.set_stance_oneshot(stance_oneshot_of(slot))
			touch.set_sent(bool(sent_pref[slot]))
			touch.set_send(int(send_pref[slot]))
			touch.set_latch_charge(latch_charge_of(slot))
			touch.set_charges_off(charges_off_of(slot))
			i = touch.build()
		_:
			var kl: SimLayout = _kb_layout(slot)
			kl.set_mode_style(style)
			kl.set_stance_oneshot(stance_oneshot_of(slot))
			kl.set_sent(bool(sent_pref[slot]))
			kl.guard_down = bool(_guard_down[slot])
			kl.set_send(int(send_pref[slot]))
			kl.set_latch_charge(latch_charge_of(slot))
			kl.set_charges_off(charges_off_of(slot))
			kl.set_strike_style(strike_style_of(slot))
			kl.set_struggle(bool(struggle_pref[slot]), bool(struggle_push_pref[slot]))
			kl.set_brace_flick(brace_style_of(slot) == "flick")
			_apply_hold_styles(kl, slot)
			i = kl.build()
			tl = kl
			drops = kl.take_dropped()
	var out: SimIntent = SimIntent.canon(i)
	_target_actions[slot] = tl.target_edges.duplicate() if tl != null else []
	if SimInputData.target_clicks_on():
		if _target_actions[slot].has("target_auto") and _clicks_live:
			set_auto_target(not auto_target_of(slot), _me(slot))
			if SimHaptics.tap_level(slot) != "off":
				var kind: String = "target_auto_on" if auto_target_of(slot) else "target_auto_off"
				_haptic_pending.append({"slot": slot, "kind": kind, "scale": 1.0, "reason": kind})
		if SimInputData.right_stick_on():
			out.targetManual = not auto_target_of(slot)
	_target_mod_used[slot] = tl.target_mod_used if tl != null else false
	if tl != null:
		for k in tl.take_view():
			_view_events.append({"slot": slot, "kind": k})
	_note_ladder(slot, out)
	_note_plant(slot, out)
	_note_short_hold(slot, out)
	_note_refusal(slot, out)
	_note_drops(slot, drops)
	return out


## D-pad Up's presses since the last call, {slot, kind}: "tap" (let go before the hold line) and "hold" (reached it; a camera toggles its lock). The host drains them once a tick and hands
## them to the camera and the partner strip. Not in the record: nothing in the sim can read them, and a replay or the other machine never sees them.
func take_view_events() -> Array:
	var out: Array = _view_events
	_view_events = []
	return out


## A player's "Auto-target" (on unless set off; -1 both): the settings row's way in, and what both clicks flip. It is on the record while the right stick is (SimIntent.targetManual).
func set_auto_target(on: bool, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			_auto_target[s] = on


func auto_target_of(slot: int) -> bool:
	return bool(_auto_target[_me(slot)])


## The host's word that this match has more than one enemy to pick (false for a one-on-one, where the clicks do nothing, so both clicks must not flip a setting unseen).
func set_target_clicks_live(on: bool) -> void:
	_clicks_live = on


## The target actions this slot pressed, as of its last intent(): "target_prev", "target_next", "target_partner", "target_call", a subset in that order (docs/controls/target-actions.md; switches.targetActions, off: always []).
## Like every edge in the record they are there until a step takes the intent (consumed()), so a tick the sim did not step shows them again. Nothing reads them yet: Simulation's intent bits carry them into the record.
func target_actions_of(slot: int) -> Array:
	return _target_actions[slot]


## True while a target chord (Back held and a direction, on a pad that strikes on the D-pad) has fired since Back went down: the host's hints toggle on Back waits for this to be false when Back comes up, so a chord never pops the hints.
func target_mod_used_of(slot: int) -> bool:
	return bool(_target_mod_used[slot])


## SimCore.step took the intents: every device's edges are spent.
## Every press answered (docs/controls/refusals.md): the face presses the strike law let go of (one that waited behind the stick past its life, or the oldest of a full queue) knock the pad of their slot,
## once for the tick whatever number went, and are kept for UI with their reason code: take_refusals(). Needs switches.hapticRefused.
func _note_drops(slot: int, drops: Array) -> void:
	if drops.is_empty() or not SimInputData.refusal_cues_on():
		return
	for d in drops:
		_refusals.append({"slot": slot, "code": str(d["why"]), "tick": int(d["t"]), "button": str(d["k"])})
	_haptic_pending.append({"slot": slot, "kind": "stick_refused", "scale": 1.0, "reason": str(drops[0]["why"])})


## The presses the hub saw the game let go of since the last call, for UI to say why ("a word at the edge, the first few times"): [{slot, code, tick, button}]. Codes: see SimHaptics.REFUSALS.
func take_refusals() -> Array:
	var out: Array = _refusals
	_refusals = []
	return out


func consumed() -> void:
	var refuse: int = SimInputData.ti(["strike", "refuseTicksKept"], 120) if SimInputData.flick_kept_on() else SimInputData.ti(["strike", "refuseTicks"], 30)   # flickKept: the director holds a flick up to 90 ticks and says nothing while it does
	for s in range(2):
		if int(_stick_wait[s]) >= 0:
			_stick_wait[s] += 1
			if int(_stick_wait[s]) > refuse:
				_stick_wait[s] = -1
				_haptic_pending.append({"slot": s, "kind": "stick_refused", "scale": 1.0, "reason": "no_answer"})
				_refusals.append({"slot": s, "code": "no_answer", "tick": 0, "button": "stick"})
	for l in layouts.values():
		l.consumed()
	for l in pads.values():
		l.consumed()
	touch.consumed()


## Forget which device drives which slot (a fresh start, or a test): every layout is released and the next input from any
## device is assigned again. A new match does not call this: players keep their devices from one match to the next.
func reset_claims() -> void:
	release_all()
	claimed = [false, false]
	slot_device = ["kb", "kb"]
	slot_pad = [-1, -1]
	pads.clear()
	_pad_used.clear()
	_pad_key.clear()
	_away = [null, null]
	_joins.clear()
	_leaves.clear()
	notes.clear()
	_was = [false, false]


## Let everything go (focus lost, an overlay opened, a new match).
func release_all() -> void:
	for s in range(2):
		_keep_brake(s)
		_plant_wait[s] = -1
		_hold_lunged[s] = false
		_hold_planted[s] = false
		SimHaptics.take_heard(s)   # nothing heard before this carries over
	SimHaptics.reset_skid_state()
	for l in layouts.values():
		l.release_all()
	for l in pads.values():
		l.release_all()
	touch.release_all()
	for held in _down.values():   # a button whose release never came can't keep a key from the seat; sticks and triggers report where they are
		for c in held.keys():
			if not NET_ANALOG.has(c):
				held.erase(c)


## The match setup for the sim (SimCore.newMatch's `setup`): both slots are v2, and a slot on a Simple layout gets the
## assists that let the sim act where the input is absent. It reads the devices as they are at match start; a player who
## joins later or changes layout gets the assists from the next match.
func setup() -> Dictionary:
	var assists: Array = [[], []]
	for s in range(2):
		var flags: Dictionary = {}
		match slot_device[s]:
			"pad":
				flags = SimInputData.preset(pad_preset_of(s)).get("slot", {})
			"touch":
				flags = SimInputData.preset(touch_preset).get("slot", {})
		if flags.get("autoBurst", false):
			assists[s].append("autoBurst")
		if str(flags.get("specialPick", "chosen")) == "auto":
			assists[s].append("specialAuto")
	return {"v2": [true, true], "assists": assists}


## Read-only, for the HUD (nothing here touches the intent, the replay or the hash). `armed_stance(slot)` is the stance the slot has
## armed for its next blow, as the bit LB 1 (defensive), RB 2 (energy), RT 4 (charging) or LT 8 (manoeuvre), 0 when none; if more than
## one is armed it is the newest, which is the one the mask reports. `armed_share(slot)` is the share of the 90-tick window it has left,
## 1.0 when just armed down to 0.0 as it lapses (0.0 when none). `energy_latched(slot)` is true while energy is latched on (a tap
## on the toggle or hybrid style). All three read the slot's own device layout, so they are 0 / false on a slot with no device and
## on touch Simple, which has no arming.
func armed_stance(slot: int) -> int:
	var l: SimLayout = _stance_layout(slot)
	return l.armed_newest() if l != null else 0


func armed_share(slot: int) -> float:
	var l: SimLayout = _stance_layout(slot)
	return l.armed_share(l.armed_newest()) if l != null else 0.0


func energy_latched(slot: int) -> bool:
	var l: SimLayout = _stance_layout(slot)
	return l != null and l.energy_latched()


func _stance_layout(slot: int) -> SimLayout:
	match slot_device[slot]:
		"pad":
			return pads.get(slot_pad[slot], null)
		"touch":
			return touch._full
		"kb":
			return _kb_layout(slot)
	return null


## Whether a slot's stance buttons arm a stance with a tap (the one-shot): the player's choice, else the device's default (touch Full).
func stance_oneshot_of(slot: int) -> bool:
	var p: String = str(stance_oneshot_pref[_me(slot)])
	if p == "on":
		return true
	if p == "off":
		return false
	return slot_device[slot] == "touch" and touch.full_mode


## The accessibility setting "stance buttons arm a stance with a tap": "on", "off" or "" for the device default. -1 is both players.
func set_stance_oneshot(setting: String, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			stance_oneshot_pref[s] = setting


## Latched charge (accessibility): on a slow button (Y, B, A) a press starts the wind-up and the next press lets it go. -1 is both players.
## Not on the Simple layouts, whose attack hold is a weight.
func set_latch_charge(on: bool, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			latch_charge_pref[s] = on


## Charges off (accessibility): the slow buttons report held only on their press tick, so every press is a tap. -1 is both players.
func set_charges_off(on: bool, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			charges_off_pref[s] = on


## The host's word that slot's fighter is sent (launched) this tick, read from the sim before the intent is built (the air brake on a Simple
## slot: Guard held while sent is `stanceMask` bit 8). A recorded intent carries the result, so a replay needs no state. Off unless
## `switches.airBrakeGuard` is on.
func set_sent(slot: int, on: bool) -> void:
	sent_pref[slot] = on
	# After a pause: the thrown fighter's brake is read again from the finger, on the first tick the host says they're still thrown (not after a new match, or a landing).
	if _brake_again[slot]:
		_brake_again[slot] = false
		if on:
			_take_up_brake(slot)
		_brake_keep[slot] = []
	elif not on:
		_brake_keep[slot] = []


## The host's word, each tick before the intent: SimSkid.sendOf this slot's fighter (the send's number while sent, else -1). A new send switches the brake's toggle off (SimLayout.set_send).
func set_send(slot: int, n: int) -> void:
	send_pref[slot] = n


## The layout a slot plays now, or null (touch, or a pad slot with no layout). `make` builds a pad's if it has been dropped.
func _brake_layout(slot: int, make: bool = false) -> SimLayout:
	match slot_device[slot]:
		"pad":
			var d: int = slot_pad[slot]
			if d < 0:
				return null
			return _pad(d, slot) if make else pads.get(d)
		"touch":
			return null
		_:
			return _kb_layout(slot)


## Before a release_all (a pause, a lost window, an unplugged pad): a thrown fighter's brake holds are remembered. A second release finds nothing held and keeps what the first one noted.
func _keep_brake(slot: int) -> void:
	if not SimInputData.skid_signals_on() or not bool(sent_pref[slot]):
		return
	var l: SimLayout = _brake_layout(slot)
	if l != null:
		var held: Array = l.brake_holds()
		if not held.is_empty():
			_brake_keep[slot] = held


func _take_up_brake(slot: int) -> void:
	var held: Array = _brake_keep[slot]
	var l: SimLayout = _brake_layout(slot, true) if not held.is_empty() else null
	if l == null:
		return
	var d: int = slot_pad[slot] if slot_device[slot] == "pad" else -1
	_apply_hold_styles(l, slot)
	for k in held:
		l.take_up_brake(str(k["c"]), bool(finger_fn.call(d, str(k["c"]))), bool(k["toggled"]), int(k["send"]))


func latch_charge_of(slot: int) -> bool:
	return bool(latch_charge_pref[_me(slot)])


func charges_off_of(slot: int) -> bool:
	return bool(charges_off_pref[_me(slot)])


## The hold style of one action for a slot: "hold" or "toggle" (hold when the player has not chosen).
func hold_style_of(action: String, slot: int) -> String:
	return "toggle" if str((hold_style_pref[_me(slot)] as Dictionary).get(action, "hold")) == "toggle" else "hold"


## The player's choice of "hold or toggle" for Guard, Dodge (the manoeuvre stance), Power (the charging stance) or Transform (the accessibility
## settings, built the way the energy style is): "hold" or "toggle". -1 is both players. Takes effect on the next tick, mid-match; a toggled
## hold is let go when the style goes back to hold. Touch is not covered (a thumb on glass has its own one-shot).
func set_hold_style(action: String, style: String, slot: int = -1) -> void:
	if not HOLD_ACTIONS.has(action):
		return
	for s in range(2):
		if slot < 0 or s == slot:
			hold_style_pref[s][action] = "toggle" if style == "toggle" else "hold"


## The host's word of the tick, after it has stepped: the sim's events (S.out.fx, before it is cleared), the state, and whether the state's end can still be taken back. Game Design's ruling (2026-10-28): a KO puts both
## players' toggled holds away, and a launch keeps them (the sim already gates the held states while a fighter is sent).
## THE KO IS READ FROM THE STATE, never from the "ko" event (docs/net/own-ending.md). Over a network a KO shown on the first run of a tick can be taken back by a late press, and one that only appears in the re-run sends
## no event. So: `S.game.ko` says whether there is one (the same fighter's KO the event told of, on one PC and on the same tick; a Pile-On run has none, as before), and `end_sure` is false while a late press could
## still take it back (the host: `lan == null or not SimCore.ended(S) or lan.overSure()`). The holds go once, when a KO stands for sure; a guess lets nothing go, so there is nothing to put back.
## With no state (a tool or a test that only has the events) the "ko" event is read, as before. Nothing else here reads an event.
func on_events(events: Array, S: SimState = null, end_sure: bool = true) -> void:
	if S == null:
		for e in events:
			if str(e.type) == "ko":
				_let_go_both()
				return
		return
	for s in range(2):
		_guard_down[s] = DirHorde.guardDown(S, S.fighters[s]) or DirFinish.holding(S.fighters[s])
		# The layout hears it at once: a press is acted on as it arrives, before the next tick is built.
		if slot_device[s] == "pad":
			if pads.has(slot_pad[s]):
				pads[slot_pad[s]].guard_down = _guard_down[s]
		elif slot_device[s] != "touch":
			_kb_layout(s).guard_down = _guard_down[s]
	if S.game.ko == null:
		_ko_put = false
	elif end_sure and not _ko_put:
		_ko_put = true
		_let_go_both()


var _guard_down: Array = [false, false]   # per slot, read after each step: own blow has the guard down, or a last hit holds them (a toggled guard pressed then stays on)
var _ko_put: bool = false   # this KO has put the toggled holds away (once: a toggle pressed after it is the player's own)


func _let_go_both() -> void:
	for s in range(2):
		let_go_toggles(s)


## Let go of a slot's toggled holds and cancel a toggled transform that is counting. The input layer does not call it itself; on_events() does,
## for a KO (a launch leaves the toggles on, as it leaves a held finger down).
func let_go_toggles(slot: int) -> void:
	match slot_device[slot]:
		"pad":
			if pads.has(slot_pad[slot]):
				pads[slot_pad[slot]].let_go_toggles()
		"touch":
			pass
		_:
			_kb_layout(slot).let_go_toggles()


func _apply_hold_styles(l: SimLayout, slot: int) -> void:
	for a in HOLD_ACTIONS:
		l.set_hold_style(a, hold_style_of(a, slot))


## The strike stick's style for a slot, "hold" or "toggle" (the data default when the player has not chosen).
func strike_style_of(slot: int) -> String:
	var st: String = str(strike_style_pref[_me(slot)])
	if st == "":
		st = str(SimInputData.t(["strike", "style"], "hold"))
	return "toggle" if st == "toggle" else "hold"


## The player's choice for the strike stick, "hold" or "toggle" ("" for the default): a push starts the charge and the next push throws it (the
## accessibility form, as hold-toggles.md). -1 is both players. Takes effect on the next tick.
func set_strike_style(style: String, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			strike_style_pref[s] = style


## The D-pad mirror for a slot: "auto" (on only for a pad the host says has no right stick), "on" or "off". -1 is both players.
func set_mirror(setting: String, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			mirror_pref[s] = setting if (setting == "on" or setting == "off") else "auto"


## The host's word that a pad has no right stick (a handheld's half pad, a one-stick controller): the mirror is then on, unless the player turned it off.
func set_pad_has_right_stick(dev: int, has: bool) -> void:
	if has:
		_pad_no_right_stick.erase(dev)
	else:
		_pad_no_right_stick[dev] = true


## The host's word that a slot's fighter is in a struggle (a beam clash, the finisher's contest): the strike stick does nothing and the faces are free
## (Game Design's ruling, 2026-10-28). Call it each tick, like set_sent.
## `push`: this player's push mode is the stick (Encounter's DirBeam.pushModeOf(S, fighter) == "stick", struggle.pushMode; docs/controls/push-stick.md). Then the strike stick is read in the
## struggle (a flick toward is his surge, away his let-go) instead of being inert, and a flick is no stick request that could go unanswered, so it never raises a "no answer" refusal.
func set_struggle(slot: int, on: bool, push: bool = false) -> void:
	struggle_pref[slot] = on
	struggle_push_pref[slot] = on and push


func mirror_on(slot: int) -> bool:
	match str(mirror_pref[_me(slot)]):
		"on": return true
		"off": return false
	if _stick_word[_me(slot)] != null and (slot_pad[slot] >= 0 or (_net and slot == net_seat())):   # the player's own word, whatever pad they hold (a saved "off" is said before any pad is in hand)
		return not bool(_stick_word[_me(slot)])
	return bool(_pad_no_right_stick.get(slot_pad[slot], false))


## The left-handed swap (Orb, 2026-10-30): the pad's roles are mirrored as a whole (SimSwap), so the left stick strikes, the right moves, the shoulders and the
## face buttons / D-pad trade sides. Per player; -1 is both. The pad layout is rebuilt on its next input, with its holds let go (as a preset change).
func set_swap(on: bool, slot: int = -1) -> void:
	set_hand_layout("swapped" if on else "standard", slot)


## "Beam struggle push", per player (-1 both): "stick" (flick the right stick) or "face" (the buttons). Read when a match's setup is made (push_part).
func set_push_mode(mode: String, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			push_pref[s] = "face" if mode == "face" else "stick"


## How the player in `slot` pushes on `device` ("pad", "kb" or "touch"; "" the slot's own): their setting, but always "face" on a layout
## with no strike control (the Simple pad layout, both touch ones), which has nothing to flick (Combat's rule, docs/combat/beam-struggle-push.md).
func push_mode_of(slot: int, device: String = "") -> String:
	if str(push_pref[_me(slot)]) == "face":
		return "face"
	var id: String = str({"pad": pad_preset_of(slot), "touch": touch_preset}.get(device if device != "" else str(slot_device[slot]), ""))
	if id != "" and not _has_strike(id):
		return "face"
	return "stick"


## Whether a preset has a strike control. It is listed in `strikeBindings` with switches.rightStick off; with it on (as shipped) the loader
## folds that list into `bindings` and drops the key, so both are read.
static func _has_strike(id: String) -> bool:
	var p: Dictionary = SimInputData.preset(id)
	for key in ["bindings", "strikeBindings"]:
		for b in p.get(key, []):
			if str(b.get("action", "")) == "strike":
				return true
	return false


## The setup's "pushMode" by slot, for the next match: nothing when both push with the stick, the data's default, so such a setup hashes as
## it always did. `devices` names what each player is about to use where the slots aren't claimed yet. Not part of setup(): a joining PC
## merges the host's setup over its own, and a key only its own had would make the two differ.
func push_part(devices: Array = []) -> Dictionary:
	var modes: Array = []
	for s in range(2):
		modes.append(push_mode_of(s, str(devices[s]) if s < devices.size() else ""))
	return {"pushMode": modes} if modes.has("face") else {}


## The host's word of a player's "Controller has a second stick" option, pad or no pad at that moment. mirror_on reads it for whatever
## pad that player holds; with none said, it goes by the pad's own mark (set_pad_has_right_stick).
func note_stick_option(slot: int, has: bool) -> void:
	_stick_word[slot] = has


## hand_layout, per player (-1 both): "standard" or "swapped". The slot plays the swapped preset of its pad layout (`arena-swapped`) or of the solo keyboard
## (`kb-solo-swapped`); what it held is let go, as a preset change. The shared keyboard's halves have no swapped preset (remap them).
func set_hand_layout(layout: String, slot: int = -1) -> void:
	for s in range(2):
		if (slot < 0 or s == slot) and str(hand_pref[s]) != layout:
			hand_pref[s] = "swapped" if layout == "swapped" else "standard"
			_drop_pads_of(s)
			for l in layouts.values():
				l.release_all()


func hand_layout_of(slot: int) -> String:
	return str(hand_pref[_me(slot)])


func swap_of(slot: int) -> bool:
	return str(hand_pref[_me(slot)]) == "swapped"


## The brace's assist for a slot: "flick" (a flick from rest with LB down sets the read; the default) or "press" (only the brace button does). -1 is both.
func set_brace_style(style: String, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			brace_style_pref[s] = style


func brace_style_of(slot: int) -> String:
	var st: String = str(brace_style_pref[_me(slot)])
	if st == "":
		st = str(SimInputData.t(["leftHand", "braceStyle"], "flick"))
	return "press" if st == "press" else "flick"


## The trigger sensitivity (the on threshold, 0.2 to 0.6; 0 for the data default). -1 is both players.
func set_trigger_threshold(on: float, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			trigger_pref[s] = on
			for k in range(2):
				if _me(k) == s and on > 0.0 and slot_device[k] == "pad" and pads.has(slot_pad[k]):
					pads[slot_pad[k]].set_trigger_threshold(on)   # takes effect before the next event, not the next build


## The energy style a slot plays with ("hold" or "toggle"; the data default when the player has not chosen).
func mode_style_of(slot: int) -> String:
	var s: String = str(mode_styles[_me(slot)])
	return s if s != "" else str(SimInputData.t(["mode", "style"], "hold"))


## The player's choice of "Energy: hold or toggle" (the accessibility setting): "hold", "toggle" or "" for the default. With no
## slot (-1) it is both players'. Takes effect on the next tick, mid-match; a latched mode is let go when the style changes.
var _target_actions: Array = [[], []]   # per slot, the target actions of its last intent()
var _view_events: Array = []              # D-pad Up's presses, {slot, kind}, until take_view_events (switches.partnerView)
var _auto_target: Array = [true, true]   # per slot, auto-targeting (switches.targetClicks): kept across matches, a player's setting that both clicks also flip
var _clicks_live: bool = true            # false in a one-on-one (the host says): both clicks then flip nothing
var _target_mod_used: Array = [false, false]   # per slot, a target chord fired since Back went down (SimLayout.target_mod_used)


func set_mode_style(style: String, slot: int = -1) -> void:
	for s in range(2):
		if slot < 0 or s == slot:
			mode_styles[s] = style


## The player's "Target tap" (UI's options target_tap and target_tap_p2, the host applies them as it does the other per-player ones): "off", "soft", "medium" or "strong"; anything else is medium.
## Presentation only: the rumble's own state (SimHaptics.set_tap_level), nothing the sim reads and nothing in the hash.
func set_tap_level(level: String, slot: int = -1) -> void:
	SimHaptics.set_tap_level(slot, level)


func tap_level_of(slot: int) -> String:
	return SimHaptics.tap_level(slot)


## Change a pad layout in the middle of a match. With no slot (-1) it is the default and every slot follows it; with a slot
## it is that player's own. The cached pad layouts of the slots affected are dropped (their holds let go) and each pad
## takes the new preset on its next input. Slot claims are kept.
func set_pad_preset(id: String, slot: int = -1) -> void:
	id = SimInputData.migrate(id)   # a retired preset (the Brawler) becomes Arena
	if SimInputData.preset(id).is_empty():
		return
	if slot < 0:
		if id == pad_preset and pad_presets == ["", ""]:
			return
		pad_preset = id
		pad_presets = ["", ""]
	else:
		if pad_preset_of(slot) == id and str(pad_presets[slot]) == id:
			return
		pad_presets[slot] = id
	for s in range(2):
		if slot < 0 or s == slot:
			_drop_pads_of(s)
	if slot < 0:
		for l in pads.values():
			l.release_all()
		pads.clear()


## The pads of the fighters that read this player's settings are let go and built afresh on their next input.
func _drop_pads_of(player: int) -> void:
	for s in range(2):
		if _me(s) == player and pads.has(slot_pad[s]):
			pads[slot_pad[s]].release_all()
			pads.erase(slot_pad[s])


## Whose settings a slot plays with: its own, but player one's for a network match's one seat (SimInputData.pref_slot, for this hub).
func _me(slot: int) -> int:
	return 0 if _net and slot >= 0 and slot == net_seat() else slot


## The presets changed (the player remapped, or reset): every layout is rebuilt from SimInputData, with its holds let go.
## Safe in the middle of a match; slot claims are kept, so a pad stays on its slot.
func reload_layouts() -> void:
	release_all()
	layouts["solo"].set_preset(SimInputData.preset("kb-solo", 0))
	layouts["solo2"].set_preset(SimInputData.preset("kb-solo", 1))
	layouts["p1"].set_preset(SimInputData.preset("kb-shared-p1", 0))
	layouts["p2"].set_preset(SimInputData.preset("kb-shared-p2", 1))
	if layouts.has("solo_sw"):
		layouts["solo_sw"].set_preset(SimInputData.preset("kb-solo-swapped", 0))
		layouts["solo2_sw"].set_preset(SimInputData.preset("kb-solo-swapped", 1))
	pads.clear()
	touch.set_preset(touch_preset)


## Choose the touch layout ("touch-simple" or "touch-full"): what is held is let go, and the touch layer's buttons change.
func set_touch_preset(id: String) -> void:
	if id == touch_preset or SimInputData.preset(id).is_empty():
		return
	touch_preset = id
	touch.set_preset(id)


## A pausing set piece (Simulation's SimPause) froze the sim: call this each frozen tick to drop what was pressed, and
## resume() when it ends to read every hold again, so a pile of presses is not released at once.
func drop_edges() -> void:
	for l in layouts.values():
		l.drop_edges()
	for l in pads.values():
		l.drop_edges()
	touch.drop_edges()


func resume() -> void:
	for s in range(2):
		if not (_brake_keep[s] as Array).is_empty():
			_brake_again[s] = true
	for l in layouts.values():
		l.resume()
	for l in pads.values():
		l.resume()
	touch.resume()


## The transform hold's progress for a slot, 0 to 1, from whichever device holds it (UI's Transform ring).
func transform_hold(slot: int) -> float:
	match slot_device[slot]:
		"pad":
			var d: int = slot_pad[slot]
			return pads[d].transform_hold() if pads.has(d) else 0.0
		"touch":
			return touch.transform_hold()
		_:
			return _kb_layout(slot).transform_hold()


## Which device a slot is on, for UI's prompt glyphs and hints ("kb", "pad", "touch"); the layout it uses is
## layout_of(slot).
func device_of(slot: int) -> String:
	return str(slot_device[slot])


## Where a slot's rumble goes, for the host (read-only: nothing here touches the intent, the replay or the hash; the rumble setting
## itself is the player's, in UI's options). {kind, id}: "pad" with the joypad's device id (the one `pad_button` was given, which is
## Godot's joypad id for `Input.start_joy_vibration`), "touch" (a handheld's haptics, no id: -1), "kb" (a keyboard has none: -1) or
## "none" (a slot nobody holds, an AI slot, or a pad that has gone). The slot's device can change when a pad joins or is lost, so
## ask each time a pulse is sent and do not cache it. Whether the hardware can rumble is the host's to find out (the pad's own
## capability, the browser's support): the input layer does not know it.
func rumble_target(slot: int) -> Dictionary:
	if not _taken(slot):
		return {"kind": "none", "id": -1}
	match slot_device[slot]:
		"pad":
			var d: int = slot_pad[slot]
			return {"kind": "pad", "id": d} if pads.has(d) else {"kind": "none", "id": -1}
		"touch":
			return {"kind": "touch", "id": -1}
	return {"kind": "kb", "id": -1}


## The preset id a slot plays with now: "kb-solo", "kb-shared-p1" or "kb-shared-p2", its pad preset, or the touch preset.
## The strike stick's pre-read for a slot's pose (the quick read, timing.json switches.quickRead; render-only): {"dir", "depth"} or {}. See SimLayout.strike_pre.
func strike_pre(slot: int) -> Dictionary:
	match slot_device[slot]:
		"pad":
			var d: int = slot_pad[slot]
			return pads[d].strike_pre() if pads.has(d) else {}
		"touch":
			return {}
		_:
			return _kb_layout(slot).strike_pre()


## The rumble the hub itself asks for (switches.hapticLadder): the host calls this once a tick after the intents and plays each {slot, kind, scale} as it plays
## a cue's. Empty with the switch off. A pulse is never the only cue.
## The host's word that the director started a slot's stick strike (Encounter's `stick_start` cue): the request was answered, so no refusal. Call it from the cue loop.
func note_stick_started(slot: int) -> void:
	if slot >= 0 and slot <= 1:
		_stick_wait[slot] = -1


## The host's word that the director answered a slot's press either way: it started the strike (stick_start; in a Pile-On, SimHaptics.horde_answers), or told the player why it could not (stick_refused, press_refused). Either ends the hub's
## wait, so a refusal the director already knocked for is not knocked again 30 ticks later as "no answer" (the double knock). Call it from the cue loop for all three cues.
func note_press_answered(slot: int) -> void:
	note_stick_started(slot)


func take_haptics() -> Array:
	var out: Array = _haptic_pending
	_haptic_pending = []
	return out


## The ladder's rumble (pitch 1): one pulse as each rung of a held strike's charge is reached, once. Called with each slot's intent as it is built.
func _note_refusal(slot: int, i: SimIntent) -> void:
	if not SimInputData.haptic_refused_on() or bool(struggle_push_pref[slot]):   # a stick-push struggle's flick is the push, never a request the director could leave unanswered
		_stick_wait[slot] = -1
		return
	if i.rsCancel:
		_stick_wait[slot] = -1
	elif i.rsStart:
		_stick_wait[slot] = 0


## A right-stick hold let go of before its first stage (switches.chargeLostCue): a hold of at least strike.shortHoldTicks that ends at level 0 is a quick strike the player may have meant as a charge, and the pad taps once
## (hold_short) with a row for UI. A shorter push is a flick and says nothing; a struggle's push is never a hold. Reads only the intent the hub built.
func _note_short_hold(slot: int, i: SimIntent) -> void:
	if not SimInputData.charge_lost_cue_on() or bool(struggle_push_pref[slot]):
		_hold_age[slot] = 0
		return
	if i.rsHeld:
		_hold_age[slot] += 1
	if i.rsRelease:
		# the grab-and-charges trial: a stick let go from the middle band before it planted is a flick that lunges and hits, not a charge let go early: nothing to tell
		var lunged: bool = bool(_hold_lunged[slot]) and not bool(_hold_planted[slot]) and SimHaptics.grab_charge_on()
		if i.rsLevel == 0 and int(_hold_age[slot]) >= SimInputData.short_hold_ticks() and not lunged:
			_haptic_pending.append({"slot": slot, "kind": "hold_short", "scale": 1.0, "reason": "hold_short"})
			_refusals.append({"slot": slot, "code": "hold_short", "tick": 0, "button": "stick"})
		_hold_age[slot] = 0
	elif not i.rsHeld:
		_hold_age[slot] = 0


## What the director's cues said since this slot's last intent (SimHaptics.take_heard): whether this stick hold has lunged or planted, and the plant's pulse.
## The pulse comes with the charge's look, SimHaptics.PLANT_LOOK_TICKS after the plant, and only if its button is still held and nothing dropped it: a slow tap never buzzes a charge that vanishes.
func _note_plant(slot: int, i: SimIntent) -> void:
	var heard: Dictionary = SimHaptics.take_heard(slot)
	if i.rsStart:
		_hold_lunged[slot] = false   # what was heard is from before this press: its own cues come after this tick's step
		_hold_planted[slot] = false
	else:
		_hold_lunged[slot] = bool(_hold_lunged[slot]) or bool(heard["lunge"])
		_hold_planted[slot] = bool(_hold_planted[slot]) or String(heard["plant"]) == "stick"
	if String(heard["plant"]) != "":
		_plant_kind[slot] = String(heard["plant"])
		_plant_wait[slot] = SimHaptics.PLANT_LOOK_TICKS
	if int(_plant_wait[slot]) < 0:
		return
	var held: bool = i.sigHeld if String(_plant_kind[slot]) == "b" else i.rsHeld and not i.rsRelease and not i.rsCancel
	if not held or i.dodge or i.guardPress:
		_plant_wait[slot] = -1
		return
	_plant_wait[slot] -= 1
	if int(_plant_wait[slot]) == 0:
		_haptic_pending.append({"slot": slot, "kind": "charge_plant", "scale": 1.0, "reason": "charge_plant"})
		_plant_wait[slot] = -1


func _note_ladder(slot: int, i: SimIntent) -> void:
	if not SimInputData.haptic_ladder_on():
		_ladder_prev[slot] = 0
		return
	if i.rsRelease:
		for r in SimHaptics.release_requests(slot, i.rsLevel):
			_haptic_pending.append(r)
	var lv: int = i.rsLevel if i.rsHeld else 0
	if lv > int(_ladder_prev[slot]) and not SimInputData.haptic_stages_on():   # with hapticStages the director's stick_stage cues are the rungs (SimHaptics.stage_event_requests)
		for r in SimHaptics.ladder_requests(slot, int(_ladder_prev[slot]), lv):
			_haptic_pending.append(r)
	_ladder_prev[slot] = lv


func layout_of(slot: int) -> String:
	match slot_device[slot]:
		"pad":
			return pad_preset_of(slot)
		"touch":
			return touch_preset
		_:
			if _kb_shared():
				return "kb-shared-p1" if slot == 0 else "kb-shared-p2"
			return "kb-solo"
