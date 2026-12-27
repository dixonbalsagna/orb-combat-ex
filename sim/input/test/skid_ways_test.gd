extends SceneTree
## The skid's ways out from the button to the sim (docs/controls/brake-let-go.md): real pad and key events through the hub and the game's own
## host, Simulation's skid (sim/core/skid.gd) and Combat's computer thrower throwing player one. No physical controller: the events are the
## ones Godot's input hands the hub. The skid, the signals and the rumble are switched on for this test only. From the repo root:
##   godot --headless --path . --script res://sim/input/test/skid_ways_test.gd
## Exit 0 if every check passes.
##
## Rows:
##   hold     the brake's button held from before the throw digs, and letting it go gets the fighter up: LT, Space, and Guard on Simple; and
##            again on the next throw with a new hold
##   rumble   a let-go on the tick the rumble goes light gets them up; one tick sooner, with the rumble still heavy, takes their feet (tier 3)
##   waits    brakeLetGo arrives on every release, and Simulation's waits decide: during the ploughing and on their feet it does nothing
##   simple A A (dodge) on Simple never digs a skid, and on the ground the skid is the same as with nothing held (it is still the air brake, as docs/controls/brake-held.md has it)
##   hash     brakeLetGo, outside a dig, changes no hash: blows, guards and the air brake, with the skid on and off

const PLANETS: Array = [6, 5]   # of the thrower's list (data/director/thrower.json)

var fails: int = 0
var checks: int = 0
var events: Array = []   # [tick, text, kind, speed] of the thrown fighter's skid events
var rumbles: Array = []  # [tick, "heavy" / "light" / "stop"]
var brakes: int = 0      # air brakes started by the thrown fighter
var _pulse_ms: int = -100000


func ok(c: bool, what: String) -> void:
	checks += 1
	print("ok    " if c else "FAIL  ", what)
	if not c:
		fails += 1


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["skidSignals"] = true
	sw["hapticSkid"] = true
	SimInputData.timing["switches"] = sw
	DirStick.throwForce = 1   # what the thrower stands on, on here whatever the data says (as sim/director/tools/thrower_check.gd)
	DirSwing.holdForce = 1
	WorldStarts.data()["enabled"] = true
	WorldTrench.setOn(true)   # one clean slide, as in Orb's build

	var t0: int = Time.get_ticks_msec()
	for part in [_hold_rows, _waits_rows, _simple_a_rows, _hash_rows]:
		part.call()
		print("      (%s: %.0f s so far)" % [part.get_method(), (Time.get_ticks_msec() - t0) / 1000.0])
	print("skid_ways_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ the match, the button, the tick

func _match(device: String, planet: int, brake: bool = true) -> SimHost:
	var su: Dictionary = DirThrower.setupFor(planet)
	su["brake"] = brake
	var h := SimHost.new()
	h.new_match(7, {"p1": false, "p2": false}, su)
	while h.loading():
		h.load_step()
	if device.begins_with("pad:"):
		h.hub.set_pad_preset(device.substr(4), 0)
	SimHaptics.reset_skid_state()
	events = []
	rumbles = []
	brakes = 0
	_pulse_ms = -100000
	h.drained.connect(_drained.bind(h))
	_tick(h, 2)
	return h


func _button(h: SimHost, device: String, on: bool) -> void:
	match device:
		"pad:arena":
			h.hub.pad_trigger(10, "lt", 1.0 if on else 0.0)
		"pad:simple-pad":
			h.hub.pad_button(10, "east", on)   # B: Guard
		"simple-A":
			h.hub.pad_button(10, "south", on)   # A: dodge
		"kb":
			h.hub.key("Space", on)


## As render/core/main.gd does with a tick's events: the one-off pulses first (a blow's holds the dig's buzz back), then the skid's.
func _drained(ev: Array, _lines: Array, h: SimHost) -> void:
	for e in ev:
		var type: String = String(e.type)
		if type == "skid" and int(e.actor) == 0:
			events.append([h.S.tick, String(e.text), String(e.kind), float(e.amount)])
		if type == "air_brake" and int(e.actor) == 0 and String(e.text) == "start":
			brakes += 1
		var name: String = String(e.kind) if type == "cue" else type
		if name in ["launcher_open", "transform_ready", "beam_struggle", "beam_window"]:
			continue
		var reqs: Array = SimHaptics.requests(name, int(e.actor), int(e.target), String(e.text), float(e.amount), -1, String(e.source))
		reqs.append_array(SimHaptics.event_requests(e))
		for r in reqs:
			if int(r["slot"]) == 0:
				_pulse_ms = h.S.tick * 1000 / 60


func _tick(h: SimHost, n: int = 1) -> void:
	for k in range(n):
		h.tick(1280.0, 720.0)
		var p: Dictionary = SimHaptics.skid_frame(0, h.S.tick, h.hub.rumble_target(0), true, h.S.tick * 1000 / 60, _pulse_ms, 1.0, h.S.fighters[0])
		if not p.is_empty():
			var s: Dictionary = p["steps"][0]
			var level: String = "heavy" if float(s.get("strong", 0.0)) > 0.0 else ("light" if float(s.get("weak", 0.0)) > 0.0 else "stop")
			rumbles.append([h.S.tick, level])


func _v(h: SimHost):
	return h.S.fighters[0]


func _find(text: String, kind: String = "", from: int = 0) -> Array:
	for e in events:
		if e[0] >= from and e[1] == text and (kind == "" or e[2] == kind):
			return e
	return []


func _rumble_first(level: String, from: int) -> int:
	for r in rumbles:
		if r[0] >= from and r[1] == level:
			return r[0]
	return -1


## Tick until player one is thrown. Returns the tick, or -1.
func _until_thrown(h: SimHost, most: int = 2400) -> int:
	for k in range(most):
		_tick(h)
		if _v(h).state == "launched":
			return h.S.tick
	return -1


## Tick until the get-up's window (`open`) is said, from tick `from`. Returns the tick, or -1 when the send ends first.
func _until_open(h: SimHost, from: int, most: int = 600) -> int:
	for k in range(most):
		if not _find("open", "", from).is_empty():
			return _find("open", "", from)[0]
		if _v(h).state != "launched":
			break
		_tick(h)
	return -1


func _until_free(h: SimHost, most: int = 900) -> void:
	for k in range(most):
		if _v(h).state != "launched":
			return
		_tick(h)


# ------------------------------------------------------------------ hold from before the throw, and the rumble

func _hold_rows() -> void:
	for device in ["pad:arena", "kb", "pad:simple-pad"]:
		var label: String = {"pad:arena": "pad, LT", "kb": "keyboard, Space", "pad:simple-pad": "Simple, Guard"}[device]
		var h: SimHost = _match(device, PLANETS[0])
		_button(h, device, true)   # held on their feet, long before the throw
		var lines: Array = []
		for n in [1, 2]:
			var sent: int = _until_thrown(h)
			var open: int = _until_open(h, sent)
			var dig: Array = _find("dig_on", "", sent)
			var at: float = _v(h).slide
			_button(h, device, false)
			_tick(h, 1)
			var up: Array = _find("let_go", "", sent)
			_tick(h, SimSkid.stopTicks + 2)
			var free: bool = _v(h).state != "launched" and _v(h).hp > 0.0
			ok(sent > 0 and open > 0 and not dig.is_empty() and dig[0] <= open, "%s, throw %d: held from before the throw, it digs (tick %d after the send)" % [label, n, dig[0] - sent if not dig.is_empty() else -1])
			ok(not up.is_empty() and up[2] == "up" and up[0] == open + 1 and not _find("get_up", "", sent).is_empty() and not _find("stop", "up", sent).is_empty() and free, "%s, throw %d: let go and they get up (%d u/s, %s)" % [label, n, int(at), "free" if free else "still down"])
			lines.append([sent, open])
			if n == 1:
				_tick(h, 30)
				_button(h, device, true)   # a new hold, still before the next throw
		SimCore.dispose(h.S)
		if device != "kb":
			_rumble_rows(device, label)


## A let-go on the tick the rumble goes light, and one tick sooner: the same match twice, on three planets.
func _rumble_rows(device: String, label: String) -> void:
	for planet in (PLANETS if device == "pad:arena" else [PLANETS[0]]):
		var h: SimHost = _match(device, planet)
		_button(h, device, true)
		var sent: int = _until_thrown(h)
		var open: int = _until_open(h, sent)
		var heavy: int = _rumble_first("heavy", sent)
		var light: int = _rumble_first("light", sent)
		var tier: float = h.S.fighters[1].tier
		_button(h, device, false)   # on the light tick
		_tick(h, 1)
		var good: Array = _find("let_go", "", sent)
		SimCore.dispose(h.S)
		ok(tier == 3.0 and heavy > sent and heavy < light and light == open, "%s, planet %d, tier 3: heavy from tick %d after the send, light on tick %d, the tick the sim says open (%d)" % [label, planet, heavy - sent, light - sent, open - sent])
		ok(not good.is_empty() and good[2] == "up", "%s, planet %d: let go as it goes light (%d u/s): up" % [label, planet, int(good[3]) if not good.is_empty() else -1])

		h = _match(device, planet)
		_button(h, device, true)
		var sent2: int = _until_thrown(h)
		while h.S.tick < light - 1:
			_tick(h)
		var still: int = _rumble_first("light", sent2)
		var was: String = rumbles[-1][1] if not rumbles.is_empty() else ""
		_button(h, device, false)   # one tick sooner
		_tick(h, 1)
		var bad: Array = _find("let_go", "", sent2)
		SimCore.dispose(h.S)
		ok(sent2 == sent and still < 0 and was == "heavy" and not bad.is_empty() and bad[2] == "fall", "%s, planet %d: one tick sooner, still heavy (%d u/s): the feet go (%s)" % [label, planet, int(bad[3]) if not bad.is_empty() else -1, bad[2] if not bad.is_empty() else "nothing read"])


# ------------------------------------------------------------------ the waits decide

## Ticks `n` and counts the ticks the thrown fighter's intent carried brakeLetGo while player one was sent.
func _count(h: SimHost, n: int) -> Array:
	var got: Array = [0, 0]   # [while sent, while not]
	for k in range(n):
		var sent: bool = _v(h).state == "launched"
		var was: bool = _v(h).input.brakeLetGo
		_tick(h)
		if _v(h).input.brakeLetGo and not was:
			got[0 if sent else 1] += 1
	return got


func _waits_rows() -> void:
	for device in ["pad:arena", "kb", "pad:simple-pad"]:
		var label: String = {"pad:arena": "pad, LT", "kb": "keyboard, Space", "pad:simple-pad": "Simple, Guard"}[device]
		# On their feet.
		var h: SimHost = _match(device, PLANETS[0])
		_button(h, device, true)
		_tick(h, 10)
		_button(h, device, false)
		var feet: Array = _count(h, 5)
		ok(feet == [0, 1] and events.is_empty(), "%s: let go on their feet: the signal arrives, nothing happens" % label)
		# A tap in the ploughing, and a hold from before the throw let go in the ploughing.
		for held_before in [false, true]:
			if held_before:
				_button(h, device, true)
			var sent: int = _until_thrown(h)
			if not held_before:
				_tick(h, 2)
				_button(h, device, true)
			while _v(h).state == "launched" and _v(h).slide <= 0.0:
				_tick(h)
			_tick(h, 2)
			var early: bool = _v(h).state == "launched" and not SimSkid.opened(_v(h))
			_button(h, device, false)
			var got: Array = _count(h, 3)
			var how: String = "a hold from before the throw" if held_before else "a press made after the throw"
			ok(early and got[0] == 1 and _find("let_go", "", sent).is_empty() and _find("dig_on", "", sent).is_empty() and _find("fall", "", sent).is_empty(), "%s: %s, let go while ploughing: the signal arrives, no dig, no get-up, no fall" % [label, how])
			# The same skid, pressed again once the waits are over.
			while _v(h).state == "launched" and not SimSkid.opened(_v(h)):
				_tick(h)
			_button(h, device, true)
			var open: int = _until_open(h, sent)
			_button(h, device, false)
			_tick(h, 1)
			var up: Array = _find("let_go", "", sent)
			ok(open > 0 and not up.is_empty() and up[2] == "up", "%s: and pressed again after the waits, the same let-go gets them up" % label)
			_until_free(h)
			_tick(h, 30)
		SimCore.dispose(h.S)


# ------------------------------------------------------------------ A on Simple

## One thrown skid with A held from before the throw, or with nothing: the fighter's path tick by tick while sent.
func _path(device: String, brake: bool) -> Dictionary:
	var h: SimHost = _match("pad:simple-pad", PLANETS[0], brake)
	_button(h, "pad:simple-pad", true)   # a wake press, so both runs have the pad in the seat
	_tick(h, 2)
	_button(h, "pad:simple-pad", false)
	_tick(h, 2)
	if device != "":
		_button(h, device, true)
	var sent: int = _until_thrown(h)
	var rows: Array = []
	for k in range(900):
		var f = _v(h)
		if f.state != "launched":
			break
		rows.append([f.x, f.y, f.vx, f.vy, f.slide])
		_tick(h)
	var out: Dictionary = {"sent": sent, "rows": rows, "digs": 0, "lets": 0, "stops": 0, "brakes": brakes}
	for e in events:
		out.digs += 1 if e[1] == "dig_on" else 0
		out.lets += 1 if e[1] == "let_go" else 0
		out.stops += 1 if e[1] == "stop" else 0
	SimCore.dispose(h.S)
	return out


func _simple_a_rows() -> void:
	for brake in [true]:
		var none: Dictionary = _path("", brake)
		var held: Dictionary = _path("simple-A", brake)
		var guard: Dictionary = _path("pad:simple-pad", brake)
		var first: int = -1
		for k in range(mini(none.rows.size(), held.rows.size())):
			if none.rows[k] != held.rows[k]:
				first = k
				break
		if first < 0 and none.rows.size() != held.rows.size():
			first = mini(none.rows.size(), held.rows.size())
		var label: String = "Simple, air brake %s" % ("on" if brake else "off")
		ok(held.sent == none.sent and held.digs == 0 and held.lets == 0 and held.stops == 0 and guard.digs > 0, "%s: A held never digs (Guard on the same throw digs %d time(s))" % [label, guard.digs])
		print("      %s: A held, air brakes started %d; the path %s; the skid lasted %d ticks against %d with nothing held (Guard %d)" % [label, held.brakes, "the same as with nothing held" if first < 0 else "differs from tick %d (%s then)" % [first, "on the ground" if float(none.rows[mini(first, none.rows.size() - 1)][4]) > 0.0 else "in the air"], held.rows.size(), none.rows.size(), guard.rows.size()])


# ------------------------------------------------------------------ the hash

## A match of blows and throws against the computer, driven as SimHost.tick drives it. `strip` takes brakeLetGo out of player one's intent on
## every tick their dig isn't on. Returns the events of each tick and, every 20th (hashing is the slow part), the state's hash with the signal
## itself left out of the hashed intent.
func _play(device: String, skid: bool, strip: bool) -> Dictionary:
	var h := SimHost.new()
	h.new_match(7, {"p1": false, "p2": true}, {"world": "arena", "intro": false, "horde": false, "brake": true, "skid": skid})
	while h.loading():
		h.load_step()
	if device.begins_with("pad:"):
		h.hub.set_pad_preset(device.substr(4), 0)
	var S: SimState = h.S
	var out: Dictionary = {"hashes": [], "free": 0, "brake": 0, "guard": 0, "plough": 0, "dig": 0, "brakes": 0}
	var braking: int = 0
	for t in range(1800):
		var f = S.fighters[0]
		var c: int = t % 240
		if c == 0 and f.state != "launched" and S.game.ko == null:
			f.y = WorldTerrain.groundY(S, f.x) + 900.0
			DirLaunch.doLaunch(S, S.fighters[1], f, {"ux": 0.6, "uy": 0.8}, 2400.0, false)
		braking = braking + 1 if f.brk != null and f.brk.on else 0
		if c == 2 or c == 8 or c == 100 or c == 150 or c == 175:
			_button(h, device, true)
		if c == 5 or c == 45 or c == 130 or c == 156 or c == 215 or braking == 3:
			_button(h, device, false)
		if c % 37 == 5:
			h.hub.pad_button(10, "west", true)
		if c % 37 == 9:
			h.hub.pad_button(10, "west", false)
		h.hub.set_humans(true, false)
		h.hub.set_struggle(0, SimDir.inStruggle(S, f), DirBeam.pushModeOf(S, f) == "stick")
		h.hub.set_send(0, SimSkid.sendOf(f))
		h.hub.set_sent(0, f.state == "launched")
		var i: SimIntent = h.hub.intent(0)
		var digging: bool = S.skidOn and f.skd != null and f.skd.dig
		if i.brakeLetGo:
			var where: String = "dig" if digging else ("brake" if f.brk != null and f.brk.on else ("guard" if (f.input.stanceMask & SimStance.DEFENSIVE) != 0 else ("plough" if f.state == "launched" else "free")))
			out[where] += 1
			if strip and not digging:
				i.brakeLetGo = false
		if SimCore.step(S, [i, null]):
			h.hub.consumed()
		var row: Array = []
		for e in S.out.fx:
			row.append(String(e.type) + ":" + str(e.actor))
			if String(e.type) == "air_brake" and String(e.text) == "start":
				out.brakes += 1
		h.hub.on_events(S.out.fx, S, true)
		S.out.fx.clear()
		S.out.feed.clear()
		var hashed: String = ""
		if t % 20 == 19:
			var sig: bool = f.input.brakeLetGo
			f.input.brakeLetGo = false
			hashed = str(SimHash.stateHash(S))
			f.input.brakeLetGo = sig
		out.hashes.append([hashed, row])
	SimCore.dispose(S)
	return out


func _hash_rows() -> void:
	for skid in [true]:
		for device in ["pad:arena", "pad:simple-pad"]:
			var a: Dictionary = _play(device, skid, false)
			var b: Dictionary = _play(device, skid, true)
			var first: int = -1
			for t in range(a.hashes.size()):
				if a.hashes[t] != b.hashes[t]:
					first = t
					break
			var label: String = "%s, skid %s" % ["pad, LT" if device == "pad:arena" else "Simple, Guard", "on" if skid else "off"]
			var total: int = a.free + a.brake + a.guard + a.plough
			ok(first < 0 and total > 0 and a.brake > 0, "%s: 30 s with %d let-goes outside a dig (%d on their feet, %d off the air brake, %d out of a guard, %d thrown and not braking), %d air brakes: with and without the signal, the same events on every tick and the same hash every 20th%s" % [label, total, a.free, a.brake, a.guard, a.plough, a.brakes, "" if first < 0 else " (differs at tick %d)" % first])
