extends SceneTree
## Headless checks for D-pad Up on the ring (docs/controls/target-actions.md; rulings-2026-12-19 section 9.7; sim/core/rings.gd): with the data's rings on, Up's tap goes into the record as targetCmd 6 and its
## hold as 7, from a pad, a pad that strikes with the D-pad (Back and Up) and the keyboards, for either player; with them off the record is what it was. Then the real hub into a two-fight match with the rings on:
## a hold toggles that player's lock and no other's, the rings part with both unlocked and apart, and a tap with the partner locked starts the rejoin. From the repo root:
##   godot --headless --path . --script res://sim/input/test/ring_up_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.pin_switches_off()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	SimInputData.timing["switches"] = sw
	_rings(0)
	_off()
	_rings(1)
	_record()
	_match()
	_rings(-1)
	SimInputData.pin_switches_off()
	print("ring_up_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _rings(v: int) -> void:
	SimInputData.ringsForce = v
	SimInputData.clear_overrides()
	SimInputData.invalidate()


func _hold_ticks() -> int:
	return SimInputData.ti(["tapHold", "holdStart"], 12)


## A hub with the given seats' pads claimed (or the keyboards, `kb`), `no_rs`: pads with no right stick, so the D-pad strikes.
func _hub(two: bool, kb: bool, no_rs: bool = false) -> SimInputHub:
	var hub := SimInputHub.new()
	hub.set_humans(true, two)
	if not kb:
		for d in range(2 if two else 1):
			hub.pad_button(d, "back", true)
			hub.pad_button(d, "back", false)
			if no_rs:
				hub.set_pad_has_right_stick(d, false)
		for s in range(2):
			hub.intent(s)
		hub.consumed()
	return hub


## Presses the controls for `held` ticks in a stream of `ticks`, stepping the hub as a sim that takes every tick. Returns the non-zero commands by seat: [[tick, cmd], ...].
func _cmds(hub: SimInputHub, press: Callable, held: int, ticks: int = 40) -> Array:
	var out: Array = [[], []]
	for t in range(ticks):
		if t == 2:
			press.call(true)
		if t == 2 + held:
			press.call(false)
		for s in range(2):
			var i: SimIntent = hub.intent(s)
			if i.targetCmd != 0:
				out[s].append([t, i.targetCmd])
		hub.consumed()
	return out


func _just(got: Array, cmd: int) -> bool:
	return got.size() == 1 and int(got[0][1]) == cmd


func _pad(hub: SimInputHub, dev: int, name: String = "dpad_up") -> Callable:
	return func(d: bool): hub.pad_button(dev, name, d)


func _keys(hub: SimInputHub, code: String) -> Callable:
	return func(d: bool): hub.key(code, d)


## Off: Up's press writes nothing, and the two words are the ones of a run with no press at all.
func _off() -> void:
	for held in [3, 40]:
		var words: Array = []
		for press in [false, true]:
			var hub := _hub(false, false)
			var run: Array = []
			for t in range(60):
				if press and t == 2:
					hub.pad_button(0, "dpad_up", true)
				if press and t == 2 + held:
					hub.pad_button(0, "dpad_up", false)
				var i: SimIntent = hub.intent(0)
				run.append([SimIntent.pack(i), SimIntent.pack2(i)])
				hub.consumed()
			words.append(run)
		ok(words[0] == words[1], "off: D-pad Up %s writes nothing: the record is that of no press" % ("tapped" if held == 3 else "held"))


func _record() -> void:
	var hs: int = _hold_ticks()
	for dev in range(2):
		var hub := _hub(true, false)
		var tap: Array = _cmds(hub, _pad(hub, dev), 3)
		ok(_just(tap[dev], SimIntent.RING_TAP) and int(tap[dev][0][0]) == 5 and tap[1 - dev].is_empty(), "pad %d: a tap of Up is one tick of 6, on its release, for that player alone: %s" % [dev + 1, str(tap)])
		var hold: Array = _cmds(hub, _pad(hub, dev), 40, 60)
		ok(_just(hold[dev], SimIntent.RING_LOCK) and int(hold[dev][0][0]) >= 2 + hs - 1 and int(hold[dev][0][0]) <= 2 + hs + 1 and hold[1 - dev].is_empty(), "pad %d: a hold of Up is one tick of 7 at the hold line (%d), and its release is nothing: %s" % [dev + 1, hs, str(hold)])
	var short: SimInputHub = _hub(false, false)
	var edge: Array = _cmds(short, _pad(short, 0), hs - 2)
	ok(_just(edge[0], SimIntent.RING_TAP), "a press let go just short of the line is still a tap: %s" % str(edge[0]))
	var mirror: SimInputHub = _hub(false, false, true)
	var plain: Array = _cmds(mirror, _pad(mirror, 0), 3)
	ok(plain[0].is_empty(), "a pad that strikes with the D-pad: Up alone is a strike, not the ring: %s" % str(plain[0]))
	mirror.pad_button(0, "back", true)
	var chord: Array = _cmds(mirror, _pad(mirror, 0), 3)
	mirror.pad_button(0, "back", false)
	ok(_just(chord[0], SimIntent.RING_TAP), "a pad that strikes with the D-pad: Back and Up tapped is the ring's tap: %s" % str(chord[0]))
	for row in [["keyboard alone", false, 0, "Digit4"], ["shared keyboard, player one", true, 0, "KeyX"], ["shared keyboard, player two", true, 1, "ArrowUp"]]:
		var hub := _hub(row[1], true)
		var tap: Array = _cmds(hub, _keys(hub, row[3]), 3)
		var hold: Array = _cmds(hub, _keys(hub, row[3]), 40, 60)
		ok(_just(tap[row[2]], SimIntent.RING_TAP) and _just(hold[row[2]], SimIntent.RING_LOCK), "%s: %s tapped is 6, held is 7: %s %s" % [row[0], row[3], str(tap), str(hold)])
	# a command waits for a step that takes it, and goes once
	var frozen: SimInputHub = _hub(false, false)
	frozen.pad_button(0, "dpad_up", true)
	frozen.intent(0)
	frozen.pad_button(0, "dpad_up", false)
	var waiting: Array = [frozen.intent(0).targetCmd, frozen.intent(0).targetCmd]
	frozen.consumed()
	waiting.append(frozen.intent(0).targetCmd)
	ok(waiting == [SimIntent.RING_TAP, SimIntent.RING_TAP, 0], "a tap made while no step takes it waits, and goes once: %s" % str(waiting))
	# the record carries both, and a predicted tick carries neither
	for cmd in [SimIntent.RING_TAP, SimIntent.RING_LOCK]:
		var i := SimIntent.new()
		i.targetCmd = cmd
		var w: int = SimIntent.pack2(i)
		var j := SimIntent.new()
		SimIntent.unpack2(w, j)
		ok(j.targetCmd == cmd and (NetSession.predictWord(w) >> 27) & 7 == 0, "the record: %d survives the second word, and prediction does not repeat it" % cmd)
	# a target command wins the field
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["targetActions"] = true
	sw["targetClicks"] = true
	_rings(1)
	var both: SimInputHub = _hub(false, false)
	both.pad_button(0, "dpad_up", true)
	both.intent(0)
	both.consumed()
	both.pad_button(0, "dpad_up", false)
	both.pad_button(0, "r3", true)
	both.pad_button(0, "r3", false)
	var won: int = both.intent(0).targetCmd
	ok(won == SimIntent.TARGET_NEAREST, "a target command (R3, the nearest) on the same tick as Up wins the field (%d)" % won)
	sw["targetActions"] = false
	sw["targetClicks"] = false
	_rings(1)


func _tick(S: SimState, hub: SimInputHub) -> void:
	var a: SimIntent = hub.intent(0)
	var b: SimIntent = hub.intent(1)
	if SimCore.step(S, [a, null, b, null]):   # two fights: the players are slots 0 and 2
		hub.consumed()
	S.out.fx.clear()
	S.out.feed.clear()


func _press(S: SimState, hub: SimInputHub, dev: int, held: int) -> void:
	hub.pad_button(dev, "dpad_up", true)
	for t in range(held):
		_tick(S, hub)
	hub.pad_button(dev, "dpad_up", false)
	for t in range(3):
		_tick(S, hub)


func _match() -> void:
	var hub := _hub(true, false)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true, "p3": false, "p4": true}, {"intro": false, "fights": 2, "cross": true, "horde": false, "rings": true})
	if S.stage == null or not S.ringsOn:
		ok(false, "match: two fights with the rings on (stage %s, ringsOn %s)" % [str(S.stage != null), str(S.ringsOn)])
		return
	for t in range(10):
		_tick(S, hub)
	var st = S.stage
	ok(bool(st.locks[0]) and bool(st.locks[1]), "match: both locks on at the start")
	_press(S, hub, 0, 3)
	ok(bool(st.locks[0]) and bool(st.locks[1]) and not st.split, "match: a tap with one shared ring changes nothing")
	_press(S, hub, 1, 20)
	ok(bool(st.locks[0]) and not bool(st.locks[1]), "match: player two's hold turns their own lock off, and no other (%s %s)" % [str(st.locks[0]), str(st.locks[1])])
	_press(S, hub, 0, 20)
	ok(not bool(st.locks[0]) and not bool(st.locks[1]), "match: player one's hold turns theirs off")
	# the fights put apart, as rings_check does: the rings part
	var fs: Array = S.stage.fights[1].fighters
	var d: float = SimWrap.sdx(fs[0].x, SimWrap.wrap(S.fighters[0].x + SimConst.NC * SimConst.COL * 0.25))
	for f in fs:
		f.x = SimWrap.wrap(f.x + d)
	for t in range(5):
		_tick(S, hub)
	ok(st.split, "match: with both unlocked and apart, the rings part")
	_press(S, hub, 1, 20)
	ok(bool(st.locks[1]), "match: player two holds again and is locked again")
	var before: int = st.merged
	_press(S, hub, 0, 3)
	ok(st.rejoining == 0 or st.merged > before or not st.split, "match: player one's tap with the partner locked starts the rejoin (rejoining %d, split %s)" % [st.rejoining, str(st.split)])
	SimCore.dispose(S)
