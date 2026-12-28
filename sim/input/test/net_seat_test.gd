extends SceneTree
## Headless checks for a network match's one seat (switches.netSeat; SimInputHub.set_net_seat): the PC has one player, and whatever
## was last used on it drives that player, on the host (slot 0) and on the joining PC (slot 1). From the repo root:
##   godot --headless --path . --script res://sim/input/test/net_seat_test.gd
## With "-- --off" after it, the switch stays off: the rows that describe the new rules must then fail (the negative control).
## Exit 0 if every check passes.
##
## `_lanStart` is render/core/main.gd's lan_start as far as the hub sees it: its own choice (the first pad listed, else the
## keyboard), then set_net_seat. "A menu press" is what main does while a card is open: it only tells the hub (note_input), so a
## press there moves no fighter. (note_pad, note_key: what main's note_input turns an event into.)
##
## The settings rows set player one's one way and player two's another, then ask what the seat plays with. On the host the seat is
## slot 0, which is player one's anyway, so most of those rows pass with the switch off too: the joiner's are the negative control.
# horde-default: starts no match; it names NetLan only to move the hub's seat

var fails: int = 0
var checks: int = 0
var where: String = ""


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", where, what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.pin_switches_off()
	SimInputData.netSeatForce = 0 if OS.get_cmdline_user_args().has("--off") else 1
	for seat in [0, 1]:
		where = "host: " if seat == 0 else "joiner: "
		_padSecond(seat)
		_phantomFirst(seat)
		_noPadAtStart(seat)
		_keyboard(seat)
		_unplug(seat)
		_remoteSeat(seat)
		_leaveAndJoin(seat)
		_trade(seat)
		_silentPick(seat)
		_ownSettings(seat)
		_ownPadBuilt(seat)
		_ownRemap(seat)
		_ownRumble(seat)
		_ownClicks(seat)
	where = ""
	_localKeepsJoining()
	_localKeepsItsOwn()
	SimInputData.netSeatForce = -1
	print("net_seat_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## A PC just started: the demo behind the menu, nobody a person yet.
func _pc() -> SimInputHub:
	var hub := SimInputHub.new()
	hub.pad_identity = func(_d: int) -> String: return ""
	hub.set_humans(false, false)
	return hub


## A network match's start: both fighters are people, and this PC's is `seat`.
func _lanStart(hub: SimInputHub, seat: int, listed: Array) -> void:
	hub.set_net_seat(-1)   # main.start_match
	for s in range(2):
		var mine: bool = s == seat
		hub.slot_device[s] = "pad" if mine and not listed.is_empty() else "kb"
		hub.slot_pad[s] = int(listed[0]) if mine and not listed.is_empty() else -1
		hub.claimed[s] = mine
	hub.set_net_seat(seat, listed)
	hub.set_humans(true, true)
	hub.release_all()


func _menuPress(hub: SimInputHub, dev: int) -> void:
	hub.note_pad(dev, "south", 1.0)
	hub.note_pad(dev, "south", 0.0)


func _read(hub: SimInputHub, slot: int) -> SimIntent:
	var i: SimIntent = hub.intent(slot)
	hub.consumed()
	return i


## The left stick pushed on pad `dev`, as main does it (noted, then the hub): whether the fighter in `slot` is told to move.
func _stickMoves(hub: SimInputHub, slot: int, dev: int) -> bool:
	hub.note_pad(dev, "lx", 1.0)
	hub.pad_stick(dev, 1.0, 0.0)
	var moved: bool = _read(hub, slot).mx > 0.5
	hub.note_pad(dev, "lx", 0.0)
	hub.pad_stick(dev, 0.0, 0.0)
	_read(hub, slot)
	return moved


func _keyMoves(hub: SimInputHub, slot: int) -> bool:
	hub.note_key()
	hub.key("KeyD", true)
	var moved: bool = _read(hub, slot).mx > 0.5
	hub.key("KeyD", false)
	_read(hub, slot)
	return moved


func _tap(hub: SimInputHub, dev: int, name: String) -> void:
	hub.pad_button(dev, name, true)
	hub.pad_button(dev, name, false)


## The pad in the person's hands is the second one listed. Today: the seat goes to the first; on the joiner even a button
## press on the second goes to the other fighter, and on either PC its stick alone does nothing.
func _padSecond(seat: int) -> void:
	var hub := _pc()
	_menuPress(hub, 5)
	_lanStart(hub, seat, [3, 5])
	ok(hub.slot_device[seat] == "pad" and int(hub.slot_pad[seat]) == 5, "pad second in the list: the menu's pad has the seat at the start (%s %d)" % [str(hub.slot_device[seat]), int(hub.slot_pad[seat])])
	ok(_stickMoves(hub, seat, 5), "... and its stick alone moves this PC's fighter")
	hub = _pc()   # the menu worked with the mouse: nothing to go by at the start
	_lanStart(hub, seat, [3, 5])
	ok(_stickMoves(hub, seat, 5), "pad second in the list, no pad used in the menu: its stick takes the seat")
	_tap(hub, 3, "south")
	ok(int(hub.slot_pad[seat]) == 3 and _stickMoves(hub, seat, 3), "... and a button on the other pad takes it back: the last used has it")


## The first pad listed is a phantom (a virtual pad, a dongle), and it drifts.
func _phantomFirst(seat: int) -> void:
	var hub := _pc()
	hub.note_pad(0, "lx", 0.7)   # it drifts before anyone touches anything
	_menuPress(hub, 1)
	_lanStart(hub, seat, [0, 1])
	ok(int(hub.slot_pad[seat]) == 1 and _stickMoves(hub, seat, 1), "a phantom first pad: the person's pad has the seat and moves the fighter")
	hub.note_pad(0, "lx", 0.72)
	hub.pad_stick(0, 0.72, 0.0)
	ok(int(hub.slot_pad[seat]) == 1, "... a drifting stick that has had its turn doesn't take the seat again (%d)" % int(hub.slot_pad[seat]))
	hub.note_pad(0, "lx", 0.3)   # it jitters, never back to rest
	hub.pad_stick(0, 0.3, 0.0)
	hub.note_pad(0, "lx", 0.72)
	hub.pad_stick(0, 0.72, 0.0)
	ok(int(hub.slot_pad[seat]) == 1, "... nor after jittering above its rest line (%d)" % int(hub.slot_pad[seat]))


## No pad listed when the match starts; one is plugged in afterwards. Today: the seat is the keyboard's and the pad is handed
## the other fighter, on both PCs; and both seats being "keyboard", each PC plays one half of the shared keyboard.
func _noPadAtStart(seat: int) -> void:
	var hub := _pc()
	_lanStart(hub, seat, [])
	ok(hub.slot_device[seat] == "kb" and _keyMoves(hub, seat), "no pad at the start: the keyboard moves the fighter")
	ok(hub.layout_of(seat) == "kb-solo", "... the whole keyboard, not a shared half (%s)" % hub.layout_of(seat))
	ok(_stickMoves(hub, seat, 2), "... a pad plugged in later moves it with its stick alone")
	hub = _pc()
	_lanStart(hub, seat, [])
	_tap(hub, 2, "east")
	ok(hub.slot_device[seat] == "pad" and int(hub.slot_pad[seat]) == 2, "... or takes the seat with a button")


## A keyboard next to a pad. Today: with a pad listed, the keys go to the other PC's fighter on both PCs.
func _keyboard(seat: int) -> void:
	var hub := _pc()
	_lanStart(hub, seat, [3])
	ok(_keyMoves(hub, seat) and hub.slot_device[seat] == "kb", "a pad is listed and a key is pressed: the keyboard moves the fighter")
	ok(_stickMoves(hub, seat, 3) and hub.slot_device[seat] == "pad", "... bumped, the pad's stick takes it back")
	hub.note_pad(3, "south", 1.0)
	hub.pad_button(3, "south", true)
	hub.note_key()
	hub.key("KeyD", true)
	ok(hub.slot_device[seat] == "pad", "a key while a pad button is held doesn't take the seat")
	hub.key("KeyD", false)
	hub.note_pad(3, "south", 0.0)
	hub.pad_button(3, "south", false)
	hub.note_pad(3, "lt", 1.0)
	hub.pad_trigger(3, "lt", 1.0)
	hub.note_key()
	hub.key("KeyD", true)
	ok(hub.slot_device[seat] == "pad", "... nor while a trigger is held")
	hub.key("KeyD", false)
	hub.note_pad(3, "lt", 0.0)
	hub.pad_trigger(3, "lt", 0.0)
	hub.note_pad(3, "lx", 1.0)
	hub.pad_stick(3, 1.0, 0.0)
	ok(_keyMoves(hub, seat) and hub.slot_device[seat] == "kb", "... a stick held does not hold it: a drifting stick can't lock the keyboard out")


## The pad in use is unplugged, and comes back.
func _unplug(seat: int) -> void:
	var hub := _pc()
	_lanStart(hub, seat, [3])
	ok(_stickMoves(hub, seat, 3), "before the unplug the pad moves the fighter")
	hub.pad_disconnected(3)
	ok(hub.slot_device[seat] == "kb" and bool(hub.claimed[seat]) and hub.take_leaves().is_empty(), "unplugged: the seat stays this PC's, on the keyboard, and nobody leaves")
	ok(hub.layout_of(seat) == "kb-solo" and not hub.joinable(), "... one whole keyboard, and no second player asked for (%s)" % hub.layout_of(seat))
	ok(_keyMoves(hub, seat), "... the keyboard moves the fighter at once")
	_tap(hub, 7, "south")
	ok(int(hub.slot_pad[seat]) == 7 and _stickMoves(hub, seat, 7), "... another pad takes it with a press")
	_tap(hub, 3, "south")   # the first is plugged back in
	ok(int(hub.slot_pad[seat]) == 3 and _stickMoves(hub, seat, 3), "... and the first one too, once it's back")


## The other PC's fighter takes nothing from this PC.
func _remoteSeat(seat: int) -> void:
	var hub := _pc()
	var other: int = 1 - seat
	_lanStart(hub, seat, [3, 4])
	_tap(hub, 4, "south")
	_tap(hub, 3, "south")
	hub.key("KeyD", true)
	var i: SimIntent = _read(hub, other)
	hub.key("KeyD", false)
	ok(not bool(hub.claimed[other]) and int(hub.slot_pad[other]) == -1, "the other fighter takes no pad, however many are used")
	ok(i.mx == 0.0 and hub.take_joins().is_empty() and not hub.start_joins(9), "... reads no key, and nothing joins: Start on any pad pauses (%f)" % i.mx)


## The first match after a fresh start, then leave and join again: the pad used in the menus moves the fighter both times.
func _leaveAndJoin(seat: int) -> void:
	var hub := _pc()
	_menuPress(hub, 5)
	_lanStart(hub, seat, [3, 5])
	ok(_stickMoves(hub, seat, 5), "the first match after a start: the menu's pad moves the fighter")
	hub.set_net_seat(-1)
	hub.set_humans(false, false)   # back to the menu: the demo
	_menuPress(hub, 5)
	_lanStart(hub, seat, [3, 5])
	ok(_stickMoves(hub, seat, 5), "... left and joined again: the same")


## A trade moves this PC's player to the other place (NetLan.moveHub copies the slot's device and claim): the seat goes too, also
## past the ticks in which his old fighter is already the computer's and the claim hasn't moved yet.
func _trade(seat: int) -> void:
	var hub := _pc()
	var to: int = 1 - seat
	_lanStart(hub, seat, [3])
	hub.set_humans(seat != 0, seat != 1)   # his old fighter is the computer's for a moment
	NetLan.moveHub(hub, seat, to)
	hub.set_humans(true, true)
	ok(_stickMoves(hub, to, 3), "after a trade the pad moves this PC's player in his new place")
	ok(_keyMoves(hub, to) and hub.slot_device[to] == "kb", "... and the keyboard still takes it there")


## The pad the seat starts on says nothing, or none is listed, and the person presses Start on another in the menu (Orb 2's first match,
## 2026-12-27: that PC sent nothing for 1550 ticks while its own pause button worked). Whatever that pad does next is this PC's fighter's.
func _silentPick(seat: int) -> void:
	for listed in [[3], [3, 5], []]:
		var told: String = "a silent pad has the seat (listed %s), Start pressed on another in the menu" % str(listed)
		var hub := _pc()
		_lanStart(hub, seat, listed)
		_read(hub, seat)
		hub.note_pad(5, "start", 1.0)   # a menu press: main only tells the hub
		hub.note_pad(5, "start", 0.0)
		ok(_stickMoves(hub, seat, 5), told + ": its stick moves this PC's fighter")
		ok(hub.slot_device[seat] == "pad" and int(hub.slot_pad[seat]) == 5, "... and the seat is that pad's (%s %d)" % [str(hub.slot_device[seat]), int(hub.slot_pad[seat])])
		hub = _pc()
		_lanStart(hub, seat, listed)
		_read(hub, seat)
		hub.note_pad(5, "start", 1.0)
		hub.note_pad(5, "start", 0.0)
		_tap(hub, 5, "south")
		ok(hub.slot_device[seat] == "pad" and int(hub.slot_pad[seat]) == 5, "... or a button, with the stick still at rest (%s %d)" % [str(hub.slot_device[seat]), int(hub.slot_pad[seat])])


## A match on one PC keeps today's joining: a second pad's button is player two, also straight after a network match.
func _localKeepsJoining() -> void:
	var hub := _pc()
	_lanStart(hub, 1, [3])
	hub.set_net_seat(-1)   # main.start_match, for the next match
	hub.set_humans(false, false)
	hub.set_humans(true, false)
	_tap(hub, 3, "south")
	_tap(hub, 8, "south")
	ok(int(hub.slot_pad[0]) == 3 and int(hub.slot_pad[1]) == 8 and hub.take_joins() == [1], "a match on one PC: the second pad's button still makes player two (%d, %d)" % [int(hub.slot_pad[0]), int(hub.slot_pad[1])])


## Player one's settings one way, player two's the other.
func _twoSets(hub: SimInputHub) -> void:
	hub.set_pad_preset("arena", 0)
	hub.set_pad_preset("simple-pad", 1)
	for a in ["guard", "dodge", "power", "transform"]:
		hub.set_hold_style(a, "toggle", 0)
		hub.set_hold_style(a, "hold", 1)
	hub.set_latch_charge(true, 0)
	hub.set_latch_charge(false, 1)
	hub.set_charges_off(true, 0)
	hub.set_charges_off(false, 1)
	hub.set_strike_style("toggle", 0)
	hub.set_strike_style("hold", 1)
	hub.set_brace_style("press", 0)
	hub.set_brace_style("flick", 1)
	hub.set_mode_style("toggle", 0)
	hub.set_mode_style("hold", 1)
	hub.set_stance_oneshot("on", 0)
	hub.set_stance_oneshot("off", 1)
	hub.set_mirror("on", 0)
	hub.set_mirror("off", 1)
	hub.set_auto_target(false, 0)
	hub.set_auto_target(true, 1)


## What the seat plays with is what was set for the only player, player one.
func _ownSettings(seat: int) -> void:
	var hub := _pc()
	_twoSets(hub)
	_lanStart(hub, seat, [3])
	ok(hub.pad_preset_of(seat) == "arena", "the seat's layout is player one's (%s)" % hub.pad_preset_of(seat))
	ok(hub.hold_style_of("guard", seat) == "toggle" and hub.hold_style_of("transform", seat) == "toggle", "... and the hold-or-toggle choices")
	ok(hub.latch_charge_of(seat) and hub.charges_off_of(seat), "... and latched charge and charges off")
	ok(hub.strike_style_of(seat) == "toggle" and hub.brace_style_of(seat) == "press" and hub.mode_style_of(seat) == "toggle", "... and the strike, brace and energy styles")
	ok(hub.stance_oneshot_of(seat) and hub.mirror_on(seat) and not hub.auto_target_of(seat), "... and the stance tap, the D-pad mirror and auto-target")
	ok(SimInputData.pref_slot(seat) == 0 and SimInputData.pref_slot(1 - seat) == 1 - seat, "... and UI, asking whose settings a slot plays with, is told the same")
	hub.set_net_seat(-1)
	ok(SimInputData.pref_slot(seat) == seat, "after the match every slot reads its own again")
	hub = _pc()
	hub.set_mirror("auto", -1)
	hub.note_stick_option(0, false)   # "Controller has a second stick" turned off before any pad was in hand
	_lanStart(hub, seat, [3])
	ok(hub.mirror_on(seat), "the one player's own \"no second stick\" holds for whatever pad they use")


## The pad the seat plays is built from player one's settings, at the start and on a change from the pause menu.
func _ownPadBuilt(seat: int) -> void:
	var hub := _pc()
	hub.set_hand_layout("swapped", 0)
	hub.set_hand_layout("standard", 1)
	_lanStart(hub, seat, [3])
	ok(_stickIn(hub, seat, 3, "rx") and not _stickIn(hub, seat, 3, "lx"), "player one is left-handed: the right stick moves this PC's fighter, and the left doesn't")
	hub.set_hand_layout("standard", 0)   # changed in the pause menu
	ok(_stickIn(hub, seat, 3, "lx") and not _stickIn(hub, seat, 3, "rx"), "... changed back mid-match, the left stick moves again")
	hub.set_hand_layout("swapped", 0)
	ok(_stickIn(hub, seat, 3, "rx"), "... and swapped again mid-match")


func _stickIn(hub: SimInputHub, slot: int, dev: int, axis: String) -> bool:
	hub.note_pad(dev, axis, 1.0)
	hub.pad_stick(dev, 1.0 if axis == "lx" else 0.0, 0.0)
	hub.pad_stick_right(dev, 1.0 if axis == "rx" else 0.0, 0.0)
	var moved: bool = _read(hub, slot).mx > 0.5
	hub.note_pad(dev, axis, 0.0)
	hub.pad_stick(dev, 0.0, 0.0)
	hub.pad_stick_right(dev, 0.0, 0.0)
	_read(hub, slot)
	return moved


## The keyboard remap is the one saved for player one.
func _ownRemap(seat: int) -> void:
	var keys: Array = ["kb:KeyT", "kb:KeyF", "kb:KeyG", "kb:KeyV"]   # up, left, down, right: keys the layout doesn't use
	SimInputData.clear_overrides()
	var kb: Dictionary = SimInputData.preset("kb-solo")
	var res: Dictionary = SimInputRemap.rebind(kb, "move", null, 0, keys)
	ok(bool(res["ok"]), "(set-up: player one's movement can be put on T F G V: %s)" % str(res.get("reason", res.get("conflict", ""))))
	if not bool(res["ok"]):
		return
	SimInputData.set_overrides("kb-solo", SimInputRemap.diff(kb, res["preset"]), 0)
	var hub := _pc()
	_lanStart(hub, seat, [])
	hub.note_key()
	hub.key("KeyV", true)
	var moved: bool = _read(hub, seat).mx > 0.5
	hub.key("KeyV", false)
	_read(hub, seat)
	ok(moved, "player one's remapped movement keys move this PC's fighter")
	SimInputData.clear_overrides()


func _ownRumble(seat: int) -> void:
	SimHaptics.set_tap_level(0, "off")
	SimHaptics.set_tap_level(1, "strong")
	SimHaptics.set_skid_liked(0, "ticks")
	SimHaptics.set_skid_liked(1, "off")
	var hub := _pc()
	_lanStart(hub, seat, [3])
	ok(SimHaptics.tap_level(seat) == "off", "the Target tap rumble is player one's choice (%s)" % SimHaptics.tap_level(seat))
	ok(SimHaptics.skid_pick(seat) == "ticks", "... and the slide rumble (%s)" % SimHaptics.skid_pick(seat))
	hub.set_net_seat(-1)
	SimHaptics.set_tap_level(-1, "medium")
	SimHaptics.set_skid_liked(0, "")
	SimHaptics.set_skid_liked(1, "")


## Both stick clicks flip the one player's auto-target, the one the settings row shows.
func _ownClicks(seat: int) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	var was: Dictionary = sw.duplicate()
	sw["rightStick"] = true
	sw["targetClicks"] = true
	SimInputData.invalidate()
	var hub := _pc()
	_lanStart(hub, seat, [3])
	hub.set_target_clicks_live(true)
	_stickMoves(hub, seat, 3)
	for down in [true, false]:
		hub.pad_button(3, "l3", down)
		hub.pad_button(3, "r3", down)
		_read(hub, seat)
	ok(not hub.auto_target_of(seat), "both clicks turn auto-target off for this PC's player")
	hub.set_net_seat(-1)
	ok(not hub.auto_target_of(0) and (seat == 0 or hub.auto_target_of(1)), "... and it is player one's setting that changed, not player two's")
	SimInputData.timing["switches"] = was
	SimInputData.invalidate()


## A pad built under the network seat's settings is built afresh for a local player two.
func _localKeepsItsOwn() -> void:
	var hub := _pc()
	hub.set_hand_layout("swapped", 0)
	hub.set_hand_layout("standard", 1)
	_lanStart(hub, 1, [3])
	ok(_stickIn(hub, 1, 3, "rx"), "(set-up: the joiner plays player one's left-handed layout)")
	hub.set_net_seat(-1)
	hub.set_humans(false, false)
	hub.set_humans(true, false)
	_tap(hub, 8, "south")   # player one
	_tap(hub, 3, "south")   # player two, on the pad that was the network seat's
	hub.take_joins()
	hub.set_humans(true, true)
	hub.release_all()
	ok(int(hub.slot_pad[1]) == 3 and _stickIn(hub, 1, 3, "lx") and not _stickIn(hub, 1, 3, "rx"), "on one PC again, player two's pad has player two's layout (%d)" % int(hub.slot_pad[1]))
