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
	where = ""
	_localKeepsJoining()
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
