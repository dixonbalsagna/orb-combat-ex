extends SceneTree
## Headless checks that a pad that dropped out comes back to the fighter it had (sim/input/hub.gd, _home_of; docs/controls/local-two-player.md). The hub is driven as the host drives it: pad_disconnected, then joins and
## leaves are applied and set_humans told. What tells one pad from another (pad_identity) is set by the test: a headless run has no pad to ask. From the repo root:
##   godot --headless --path . --script res://sim/input/test/pad_return_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0
var hub: SimInputHub
var human: Array = [false, false]
var makes: Dictionary = {}   # device id -> its identity now ("" unknown)


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	_both_dropped()
	_one_dropped()
	_return_press()
	_forgotten()
	_real_identity()
	print("pad_return_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _host() -> void:
	for s in hub.take_joins():
		human[s] = true
		hub._claim_release(s)
	for s in hub.take_leaves():
		human[s] = false
	hub.take_notes()
	hub.set_humans(bool(human[0]), bool(human[1]))


func _press(dev: int) -> void:
	hub.pad_button(dev, "south", true)
	hub.pad_button(dev, "south", false)
	_host()


## Pad 0 is player one's, pad 1 player two's.
func _two(a: String, b: String) -> void:
	hub = SimInputHub.new()
	makes = {0: a, 1: b}
	hub.pad_identity = func(d): return str(makes.get(d, ""))
	human = [true, false]
	hub.set_humans(true, false)
	_press(0)
	_press(1)


func _pull(dev: int) -> void:
	hub.pad_disconnected(dev)
	_host()
	makes.erase(dev)


func _slots() -> Array:
	return [int(hub.slot_pad[0]) if hub.claimed[0] else -1, int(hub.slot_pad[1]) if hub.claimed[1] else -1]


## Both pulled. `back` is {device id after the re-plug: identity}; `presses` the order the devices are pressed. Returns the slots' pads.
func _both(a: String, b: String, back: Dictionary, presses: Array, drop_first: int = 1) -> Array:
	_two(a, b)
	ok(_slots() == [0, 1] and human == [true, true], "footing: pad 0 is player one, pad 1 player two (%s)" % str(_slots()))
	_pull(drop_first)
	_pull(1 - drop_first)
	makes = back.duplicate()
	for d in presses:
		_press(int(d))
	return _slots()


func _both_dropped() -> void:
	# two of one make, no serial, plugged back in the same order (the numbers are kept)
	for drop_first in [0, 1]:
		var p2first: Array = _both("model:x", "model:x", {0: "model:x", 1: "model:x"}, [1, 0], drop_first)
		ok(p2first == [0, 1] and human == [true, true], "both: two alike, same numbers, player two presses first: each has its own (drop %d first): %s" % [drop_first, str(p2first)])
		var p1first: Array = _both("model:x", "model:x", {0: "model:x", 1: "model:x"}, [0, 1], drop_first)
		ok(p1first == [0, 1], "both: player one presses first: the same: %s" % str(p1first))
	# nothing known at all (the web, some drivers)
	ok(_both("", "", {}, [1, 0]) == [0, 1], "both: no identity at all, same numbers, player two first: each has its own")
	# two makes: the re-plug order swapped the numbers (player two's is 0 now), and neither the numbers nor the press order matters
	for presses in [[0, 1], [1, 0]]:
		var r: Array = _both("model:x", "model:y", {0: "model:y", 1: "model:x"}, presses)
		ok(r == [1, 0], "both: two makes, numbers swapped, pressed %s: player one's pad (now 1) and player two's (now 0) keep their fighters: %s" % [str(presses), str(r)])
	# serials tell two of a make apart
	var s: Array = _both("serial:a", "serial:b", {0: "serial:b", 1: "serial:a"}, [0, 1])
	ok(s == [1, 0], "both: two alike with serials, numbers swapped: still their own: %s" % str(s))
	# the limit, kept in view: two alike with no serial and the numbers swapped can't be told apart; they follow the number
	var lim: Array = _both("model:x", "model:x", {0: "model:x", 1: "model:x"}, [1, 0])
	ok(lim == [0, 1], "both (the limit): two alike with no serial follow the device number, whichever hand holds it: %s" % str(lim))
	# the first press only fills its own slot: player one's fighter waits for him, he is not given to the computer
	_two("model:x", "model:x")
	_pull(1)
	_pull(0)
	makes = {0: "model:x", 1: "model:x"}
	_press(1)
	ok(_slots() == [-1, 1] and human == [true, true], "both: after player two's press alone, player one is still a person waiting for his pad: %s %s" % [str(_slots()), str(human)])


func _one_dropped() -> void:
	_two("model:x", "model:x")
	_pull(1)
	ok(human == [true, false], "one: player two's slot is the computer's while the pad is away")
	makes[2] = "model:x"
	_press(2)
	ok(_slots() == [0, 2] and human == [true, true], "one: it returns under a new number and takes player two: %s" % str(_slots()))
	_two("model:x", "model:y")
	_pull(0)
	makes[5] = "model:x"
	_press(5)
	ok(_slots() == [5, 1] and human == [true, true], "one: player one's returns under a new number and takes player one: %s" % str(_slots()))
	# a spare pad stands in for a dead one
	_two("model:x", "model:x")
	_pull(1)
	makes[3] = "model:z"
	_press(3)
	ok(_slots() == [0, 3], "one: a spare pad of another make takes the empty seat: %s" % str(_slots()))
	# both away and a pad nobody knows: the usual rule, the lower seat
	_two("model:x", "model:y")
	_pull(1)
	_pull(0)
	makes[7] = "model:z"
	_press(7)
	ok(_slots() == [7, -1], "spare: both away, an unknown pad under a new number takes player one, as before: %s" % str(_slots()))
	# player one moved to the keyboard meanwhile: his pad is not forced back over him
	_two("model:x", "model:x")
	_pull(0)
	hub.key("KeyW", true)
	hub.key("KeyW", false)
	_host()
	ok(hub.claimed[0] and hub.slot_device[0] == "kb", "keyboard: player one carried on with the keyboard")
	makes[0] = "model:x"
	_press(0)
	ok(hub.slot_device[0] == "pad" and _slots() == [0, 1], "keyboard: and his pad takes him again, as before: %s" % str(_slots()))


## The press that brings a pad back is not a move, even when the match is already running (the other player pressed first); the next one is.
func _return_press() -> void:
	_two("model:x", "model:x")
	_pull(1)
	_pull(0)
	makes = {0: "model:x", 1: "model:x"}
	for k in range(2):
		hub.intent(k)
	hub.consumed()
	_press(1)
	var first: SimIntent = hub.intent(1)
	hub.consumed()
	hub.pad_button(0, "south", true)
	_host()
	var back: SimIntent = hub.intent(0)
	hub.consumed()
	hub.pad_button(0, "south", false)
	var after: SimIntent = hub.intent(0)
	hub.consumed()
	ok(_quiet(first) and _quiet(back) and _quiet(after), "return press: neither player's coming-back press is a move, held or let go: %s %s %s" % [str(_quiet(first)), str(_quiet(back)), str(_quiet(after))])
	var moved: bool = false
	hub.pad_button(0, "south", true)
	for k in range(30):
		if k == 4:
			hub.pad_button(0, "south", false)
		moved = moved or not _quiet(hub.intent(0))
		hub.consumed()
	ok(moved, "return press: the next press is (the control)")


func _quiet(i: SimIntent) -> bool:
	return not (i.context or i.contextHeld or i.light or i.lightHeld or i.heavy or i.heavyHeld or i.sig or i.sigHeld or i.dodge or i.guardPress)


func _forgotten() -> void:
	# "Hand player two back" is a choice: nobody is expected afterwards
	_two("model:x", "model:y")
	hub.leave(1)
	_host()
	_pull(0)
	makes[1] = "model:y"
	_press(1)
	ok(_slots() == [1, -1], "forgotten: after Hand player two back, the other pad takes the free seat as usual: %s" % str(_slots()))
	_two("model:x", "model:y")
	_pull(1)
	_pull(0)
	hub.reset_claims()
	human = [false, false]
	hub.set_humans(false, false)
	makes = {1: "model:y"}
	_press(1)
	ok(_slots() == [1, -1], "forgotten: reset_claims clears it: the first pad is player one: %s" % str(_slots()))


## The hub's own way of asking, on a device that isn't there: unknown, and no error.
func _real_identity() -> void:
	var h := SimInputHub.new()
	ok(str(h.pad_identity.call(31)) == "", "identity: a device with nothing to say is unknown")
