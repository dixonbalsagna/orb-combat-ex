extends SceneTree
## Changing fighter between matches, pressed on two pads (the alpha brief's match-over card; docs/ui/rematch-card.md).
## Every press is a real InputEventJoypadButton or InputEventJoypadMotion, device 0 (player one) or 1 (player two), through the engine's input
## road, so the game's own main.gd, its input hub and the HUD hear it as they would. No HUD method is called to press anything.
##   couch: one copy of the game, both pads through Input.parse_input_event: the menus, the first match, the match-over card, a rematch with
##          player two's fighter changed, and another with player one's;
##   network: two copies of the game in one process (each in its own SubViewport, its pad pushed into that viewport), as host and joiner over
##          the in-memory link and discovery. NOTHING OPENS A SOCKET: openFn and discoveryFn are set before any Host or Join, as in
##          net/tools/two_games_check.gd.
## A match is ended by SimDamage.ko (in a network match, on both PCs' sessions at one tick): the card is what is under test, not the finisher.
## The check says what headless can't: that two controllers are connected (the HUD's _pads_test; main.pad_list on a network PC).
##   godot --headless --path . --script res://ui/tools/two_pads_card_check.gd [-- --negative-control]
## --negative-control: player two's (the joiner's) press that changes the fighter is not sent. It passes only if the rows that say player two's
## change reached the card and the next match then fail, on the couch and on the network.

const PAD_A: int = 0
const PAD_B: int = 1
const HOST_AT := "192.168.1.20"   # stand-ins, as in lan_cards_check: nothing is sent to them
const JOIN_AT := "192.168.1.7"
const STUCK_MS: int = 240000

var negative: bool = false
var checks: int = 0
var fails: int = 0
var p2Rows: Array = []      # [name, passed] of the rows that need player two's change (the negative control reads them)
var clockMs: float = 1000.0
var bus
var wire: Array = []
var pcs: Array = []
var koAt: int = 1 << 30
var frameNo: int = 0
var beatMs: int = 0
var T0: int = 0


class PC:
	var name: String
	var vp: Viewport = null    # null: the one copy at the root, pressed through Input.parse_input_event
	var main
	var hud
	var link = null
	var states: Array = []
	var hooked = null


func ok(c: bool, s: String, needsP2: bool = false) -> void:
	checks += 1
	if not c:
		fails += 1
	if needsP2:
		p2Rows.append([s.get_slice(" (", 0), c])
	print("%s  %s" % ["ok  " if c else "FAIL", s])
	beatMs = Time.get_ticks_msec()


func say(s: String) -> void:
	print("      [%6.1f s, %d frames] %s" % [float(Time.get_ticks_msec() - T0) / 1000.0, frameNo, s])
	beatMs = Time.get_ticks_msec()


func _initialize() -> void:
	negative = OS.get_cmdline_user_args().has("--negative-control")
	T0 = Time.get_ticks_msec()
	beatMs = T0
	print("Orb Combat EX two pads card check   Godot %s%s" % [Engine.get_version_info().string, "   negative control" if negative else ""])
	_go.call_deferred()


## A script error leaves a waiting run behind: with no row and no note for this long, the run fails and ends.
func _process(_delta: float) -> bool:
	if beatMs > 0 and Time.get_ticks_msec() - beatMs > STUCK_MS:
		print("FAIL  stuck: nothing said for %d s" % (STUCK_MS / 1000))
		print("two_pads_card_check: %d checks, %d failed" % [checks + 1, fails + 1])
		quit(1)
	return false


func _go() -> void:
	UiPrefs.path = "user://ui_prefs_two_pads.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	for f in ["rematch_card", "menu_modes", "menus_rail", "versus_flow", "lan_play"]:
		UiData.set_feature(f, true)
	UiData.horde_override = false   # a one-on-one on the network too, whatever the horde's data switch says
	for i in range(3):
		await process_frame   # the window's size can be set once it exists
	say("step: the couch part")
	await _couch()
	say("step: the network part")
	await _network()
	if negative:
		var missed: Array = p2Rows.filter(func(r) -> bool: return not bool(r[1]))
		var couch: bool = missed.any(func(r) -> bool: return String(r[0]).begins_with("couch"))
		var net: bool = missed.any(func(r) -> bool: return String(r[0]).begins_with("network"))
		print("%s  negative control: with player two's change not sent, %d of the %d rows that need it failed (couch %s, network %s)" % ["ok  " if couch and net else "FAIL", missed.size(), p2Rows.size(), couch, net])
		print("two_pads_card_check: %d checks, %d failed (negative control: failures are wanted)" % [checks, fails])
		quit(0 if couch and net else 1)
		return
	print("two_pads_card_check: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)


# --- the game, its frames and its pads ---------------------------------------------------------------------------------------------

func _boot(name: String, vp: Viewport) -> PC:
	var p := PC.new()
	p.name = name
	p.vp = vp
	say("%s: step: loading res://render/main.tscn" % name)
	var scene = load("res://render/main.tscn")
	say("%s: step: making the game" % name)
	var m = scene.instantiate()
	m.manual = true
	say("%s: step: adding it to the tree" % name)
	(vp if vp != null else root).add_child(m)
	await process_frame
	say("%s: step: in the tree; booting" % name)
	p.main = m
	var n: int = 0
	while (m.boot != null or m.host.loading() or not m._build_queue.is_empty()) and n < 6000:
		m.frame(SimConst.DT)
		n += 1
		if n % 300 == 0:
			say("%s: step: still booting after %d frames" % [name, n])
		if n % 10 == 0:
			await process_frame
	p.hud = m.ui_hud
	say("%s: booted" % name)
	return p


func _frames(n: int, until: Callable = Callable()) -> int:
	for i in range(n):
		clockMs += 1000.0 / 60.0
		frameNo += 1
		for p in pcs:
			_hookUp(p)
			if _picture(p):
				p.main.frame(SimConst.DT)
			else:
				_light(p)
		await process_frame
		if i % 300 == 299:
			say("frame %d of at most %d" % [i + 1, n])
		if until.is_valid() and bool(until.call()):
			return i + 1
	return n


## Whether this frame is the game's whole frame: with a menu or a card up, while a match is being built and in its first second.
func _picture(p: PC) -> bool:
	var m = p.main
	return p.hud.is_start_menu_open() or p.hud.is_pause_menu_open() or p.hud.is_howto_open() or m.host.loading() or not m._build_queue.is_empty() or int(m.host.S.tick) < 60


## main.frame without its picture and sound, as net/tools/two_games_check.gd's: the link, the ticks, the events to the HUD and the HUD's read of
## the state. The pads' road is untouched: main._input, its hub and the HUD hear them outside the frame.
func _light(p: PC) -> void:
	var m = p.main
	if m.lan_link != null:
		m.lan_link.poll()
	m.host.advance(SimConst.DT, 1280.0, 720.0)
	m._sync_players()
	m.ui_hud.refusals(m.host.hub.take_refusals())
	m._view_events()
	UiSimBridge.patch(m.ui_hud, m.host.S, m.host.hub)
	m.ui_hud.advance(0.0 if m.host.paused else SimConst.DT)
	m.host.pending_cues.clear()


func _send(p: PC, e: InputEvent) -> void:
	if p.vp == null:
		Input.parse_input_event(e)
	else:
		p.vp.push_input(e)


func _button(p: PC, dev: int, button: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = button
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	_send(p, e)


func _press(p: PC, dev: int, button: int) -> void:
	say("%s: step: pad %d presses button %d" % [p.name, dev, button])
	_button(p, dev, button, true)
	await _frames(3)
	_button(p, dev, button, false)
	await _frames(2)


func _stick(p: PC, dev: int, x: float) -> void:
	say("%s: step: pad %d left stick x %.1f" % [p.name, dev, x])
	var e := InputEventJoypadMotion.new()
	e.device = dev
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = x
	_send(p, e)


func _ids(p: PC) -> Array:
	return [str(p.main.host.S.fighters[0].id), str(p.main.host.S.fighters[1].id)]


## Whether this pad's stick moves fighter `slot` of the match on `p`: right, then left, each way by more than a drift. `seen`: the PC the
## movement is read on (the other PC of a network match).
func _moves(p: PC, dev: int, slot: int, seen: PC = null) -> Array:
	var r: PC = seen if seen != null else p
	var got: Array = []
	for x in [1.0, -1.0]:
		var x0: float = r.main.host.S.fighters[slot].x
		_stick(p, dev, x)
		await _frames(45)
		var dx: float = SimWrap.sdx(x0, r.main.host.S.fighters[slot].x)
		_stick(p, dev, 0.0)
		await _frames(45)
		got.append(snappedf(dx, 0.1))
	return [absf(got[0]) > 30.0 and absf(got[1]) > 30.0 and signf(got[0]) != signf(got[1]), got]


# --- the menus and the card, by pad ------------------------------------------------------------------------------------------------

func _menuLit(p: PC) -> String:
	var rows: Array = p.hud._menu_rows()
	return "" if rows.is_empty() else str(rows[clampi(p.hud._menu_focus, 0, rows.size() - 1)])


## D-pad Down (it wraps) to the start menu's row `id`.
func _menuTo(p: PC, dev: int, id: String) -> bool:
	for i in range(p.hud._menu_rows().size() + 2):
		if _menuLit(p) == id:
			return true
		await _press(p, dev, JOY_BUTTON_DPAD_DOWN)
	return _menuLit(p) == id


func _menuChoose(p: PC, dev: int, id: String) -> bool:
	if not await _menuTo(p, dev, id):
		say("%s: no row '%s' (page '%s', rows %s)" % [p.name, id.get_slice(":", 0), p.hud._menu_page, str(p.hud._menu_rows().size())])
		return false
	await _press(p, dev, JOY_BUTTON_A)
	return true


func _cardLit(p: PC) -> String:
	var ids: Array = p.hud._pm_ids()
	return "" if ids.is_empty() else str(ids[clampi(p.hud.pause_menu_focus(), 0, ids.size() - 1)])


## To the card's button `id` with the D-pad (on the pick, up and down only: left and right there change a fighter).
func _cardTo(p: PC, dev: int, id: String) -> bool:
	for dir in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
		if p.hud._pm_pick and (dir == JOY_BUTTON_DPAD_RIGHT or dir == JOY_BUTTON_DPAD_LEFT):
			continue
		for i in range(p.hud._pm_ids().size() + 1):
			if _cardLit(p) == id:
				return true
			await _press(p, dev, dir)
	return _cardLit(p) == id


func _cardChoose(p: PC, dev: int, id: String) -> bool:
	if not await _cardTo(p, dev, id):
		say("%s: the card has no button '%s' (%s)" % [p.name, id, str(p.hud._pm_ids())])
		return false
	await _press(p, dev, JOY_BUTTON_A)
	return true


## This pad's player changes fighter on the card: Change fighter, D-pad Right, B back to the card. `drop`: the Right is not sent.
## True if the card was on the pick and came back off it.
func _change(p: PC, dev: int, drop: bool) -> bool:
	if not await _cardChoose(p, dev, "fighter") or not p.hud._pm_pick:
		return false
	if not drop:
		await _press(p, dev, JOY_BUTTON_DPAD_RIGHT)
	await _press(p, dev, JOY_BUTTON_B)
	return p.hud.is_pause_menu_open() and not p.hud._pm_pick


func _cardsUp() -> bool:
	return pcs.all(func(p) -> bool: return p.hud.is_pause_menu_open() and p.hud._pm_over and SimCore.ended(p.main.host.S))


# --- the couch: one PC, two pads ---------------------------------------------------------------------------------------------------

func _couch() -> void:
	root.size = Vector2i(1280, 800)
	var p: PC = await _boot("couch", null)
	pcs = [p]
	var m = p.main
	p.hud._pads_test = 2   # headless lists no controller
	if p.hud.is_howto_open():
		await _press(p, PAD_A, JOY_BUTTON_B)
	if not p.hud.is_start_menu_open():
		p.hud.show_start_menu(false)   # a tool's main opens no menu by itself
	await _frames(5)
	var went: bool = await _menuChoose(p, PAD_A, UiModes.mode_for_players(2))
	for row in [["p1", PAD_A], ["p2", PAD_B]]:
		if await _menuTo(p, row[1], row[0]) and str(p.hud.menu_config().get(row[0], "")) != "pad":
			await _press(p, row[1], JOY_BUTTON_DPAD_RIGHT)
	if await _menuTo(p, PAD_A, "intros") and bool(p.hud.menu_config().get("intros", true)):
		await _press(p, PAD_A, JOY_BUTTON_A)
	var cfg: Dictionary = p.hud.menu_config()
	var picked: Array = [str(cfg.get("p1_fighter", "")), str(cfg.get("p2_fighter", ""))]
	went = went and await _menuChoose(p, PAD_A, "start")
	await _frames(3000, func() -> bool: return not p.hud.is_start_menu_open() and int(m.host.S.tick) > 30)
	var humans: bool = m.host.S.fighters[0].ai == null and m.host.S.fighters[1].ai == null
	ok(went and not p.hud.is_start_menu_open() and humans and _ids(p) == picked and picked[0] != picked[1],
		"couch: the menus' Two players, pressed on the pads, start a match of two people with the fighters shown (p1 %s, p2 %s; match %s; humans %s)" % [str(cfg.get("p1")), str(cfg.get("p2")), str(_ids(p)), humans])
	if p.hud.is_start_menu_open():
		await _endCouch(p)   # no match: the rounds would only wait out their limits
		return
	await _press(p, PAD_A, JOY_BUTTON_X)
	await _press(p, PAD_B, JOY_BUTTON_X)
	await _frames(90)
	var own: Array = [p.hud.pad_slot_fn.call(PAD_A), p.hud.pad_slot_fn.call(PAD_B)]
	var a: Array = await _moves(p, PAD_A, 0)
	var b: Array = await _moves(p, PAD_B, 1)
	ok(own == [0, 1] and a[0] and b[0], "couch: after a press each, pad 1 is player one's and pad 2 is player two's, and each stick moves its own fighter (slots %s; moved %s and %s)" % [str(own), str(a[1]), str(b[1])])

	await _couchRound(p, "player two changes fighter, then Rematch on fresh ground", PAD_B, "again", negative)
	await _couchRound(p, "player one changes fighter, then New match", PAD_A, "over_new", false)
	await _endCouch(p)


func _endCouch(p: PC) -> void:
	var m = p.main
	m.queue_free()
	pcs = []
	await process_frame
	await process_frame


func _couchRound(p: PC, label: String, dev: int, button: String, drop: bool) -> void:
	say("couch round: %s" % label)
	var m = p.main
	var slot: int = 0 if dev == PAD_A else 1
	var p2: bool = dev == PAD_B
	var was: Array = _ids(p)
	var want: Array = [was[1], was[0]]   # two fighters to pick from, never the same one twice: a change swaps them
	var seed0: int = m.host.seed
	await _frames(200)
	say("step: ending the match (SimDamage.ko)")
	SimDamage.ko(m.host.S, m.host.S.fighters[1], m.host.S.fighters[0])
	await _frames(1500, _cardsUp)
	var up: bool = _cardsUp()
	var at: int = int(m.host.S.tick)
	ok(up and p.hud._pm_ids().has("fighter"), "couch, %s: the match-over card comes up with Change fighter (%s)" % [label, str(p.hud._pm_ids())])
	if not up:
		return
	var back: bool = await _change(p, dev, drop)
	var card: Array = p.hud._card_pair.duplicate()
	ok(back and card == want, "couch, %s: pad %d's D-pad on the pick changes the card's pair, player %d's to %s (card %s, was %s)" % [label, dev + 1, slot + 1, want[slot], str(card), str(was)], p2)
	var pressed: bool = await _cardChoose(p, dev, button)
	await _frames(3000, func() -> bool: return not p.hud.is_pause_menu_open() and m.host.S.game.ko == null and int(m.host.S.tick) > 30 and int(m.host.S.tick) < at)
	var fresh: bool = not p.hud.is_pause_menu_open() and m.host.S.game.ko == null and int(m.host.S.tick) < at
	var slots: Array = Array(m.host.setup_used.get("slots", []))
	ok(pressed and fresh and slots == want and _ids(p) == want,
		"couch, %s: a new match starts, its setup and its fighters are %s (setup %s, fighters %s, new match %s, tick %d after %d)" % [label, str(want), str(slots), str(_ids(p)), fresh, int(m.host.S.tick), at], p2)
	if button == "again":
		ok(m.host.seed == seed0, "couch, %s: on the same ground (seed %d, was %d)" % [label, m.host.seed, seed0])
	await _frames(90)
	var own: Array = [p.hud.pad_slot_fn.call(PAD_A), p.hud.pad_slot_fn.call(PAD_B)]
	var a: Array = await _moves(p, PAD_A, 0)
	var b: Array = await _moves(p, PAD_B, 1)
	var humans: bool = m.host.S.fighters[0].ai == null and m.host.S.fighters[1].ai == null
	ok(humans and own == [0, 1] and a[0] and b[0], "couch, %s: in that match each pad still has its own player and moves their fighter (humans %s; slots %s; moved %s and %s)" % [label, humans, str(own), str(a[1]), str(b[1])])


# --- the network: host and joiner, one pad each ------------------------------------------------------------------------------------

## Runs after every run of a tick on each PC's session, re-runs too: both keep their fighters up until koAt, then one K.O. on both.
func _hook(S: SimState, t: int) -> void:
	if t < koAt:
		for k in range(2):
			S.fighters[k].hp = 100000.0
	if t == koAt and S.stage == null and S.game.ko == null:
		say("step: ending the match (SimDamage.ko)")
		SimDamage.ko(S, S.fighters[1], S.fighters[0])


func _sess(p: PC) -> NetSession:
	if p.link == null or p.link.lan == null or p.link.lan.net == null:
		return null
	return p.link.lan.net.session


func _hookUp(p: PC) -> void:
	var s: NetSession = _sess(p)
	if s != null and p.hooked != s:
		p.hooked = s
		s.perturb = _hook


func _netPc(name: String, addr: String, dev: int) -> PC:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 800)
	root.add_child(vp)
	var p: PC = await _boot(name, vp)
	var m = p.main
	if m.lan_link == null:   # main.gd makes it only when it runs itself: the same lines, as two_games_check
		m.lan_link = load("res://net/lan_link.gd").new(m)
		m.lan_link.lanOn = true
		m.lan_link.onState = m.ui_hud.net_state
		m.ui_hud.lan_link = m.lan_link
	p.link = m.lan_link
	var L = p.link
	L.me = addr
	L.discoveryFn = func(a: String): return bus.join(a)
	L.openFn = func(h: bool, _a: String) -> NetTransport: return NetLinkTransport.new(wire[0] if h else wire[1], wire[1] if h else wire[0], true)
	L.clock = func() -> float: return clockMs
	L.saveDir = ProjectSettings.globalize_path("user://two_pads_%s" % name)
	var st: Array = p.states
	var hud = p.hud
	L.onState = func(d: Dictionary) -> void:
		st.append(String(d.get("state", "")))
		hud.net_state(d)
	m.pad_list = func() -> Array: return [dev]
	p.hud._pads_test = 1
	return p


func _inMatch(p: PC) -> bool:
	return p.hud.lan.in_match and _sess(p) != null


func _bothIn() -> bool:
	return pcs.all(_inMatch)


func _network() -> void:
	SimInputData.netSeatForce = 1   # Controls' one seat, on in Orb's build (switches.netSeat): the pad used in the menus is this PC's
	UiData.rf_net_lock = false
	bus = NetDiscovery.Bus.new()
	var prof: Dictionary = NetLoopback.PROFILES["lan"]
	wire = [NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21), NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)]
	pcs = []
	var h: PC = await _netPc("host", HOST_AT, PAD_A)
	pcs = [h]
	var j: PC = await _netPc("joiner", JOIN_AT, PAD_B)
	pcs = [h, j]
	for q in [[h, PAD_A], [j, PAD_B]]:
		if q[0].hud.is_howto_open():
			await _press(q[0], q[1], JOY_BUTTON_B)
		if not q[0].hud.is_start_menu_open():
			q[0].hud.show_start_menu(false)
	await _frames(10)
	var went: bool = await _menuChoose(h, PAD_A, "lan")
	went = went and await _menuChoose(h, PAD_A, "host")
	went = went and await _menuChoose(h, PAD_A, "start")
	await _frames(3000, func() -> bool: return h.states.has("host_waiting") and not h.main.host.loading() and h.main.host.lan != null)
	went = went and await _menuChoose(j, PAD_B, "lan")
	went = went and await _menuChoose(j, PAD_B, "join")
	var game: String = "game:" + NetDiscovery.codeOf(HOST_AT)
	await _frames(900, func() -> bool: return j.hud._menu_rows().has(game))
	went = went and await _menuChoose(j, PAD_B, game)
	await _frames(3000, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP or j.hud.lan.card == "failed")
	went = went and await _menuChoose(j, PAD_B, "start")
	await _frames(3000, _bothIn)
	ok(went and _bothIn(), "network: Host and Join, each pressed on its PC's own pad, put both PCs in one match (host %s; joiner %s)" % [str(h.states.slice(-4)), str(j.states.slice(-4))])
	if not _bothIn():
		return
	await _frames(120)
	var a: Array = await _moves(h, PAD_A, 0, j)
	var b: Array = await _moves(j, PAD_B, 1, h)
	ok(a[0] and b[0], "network: the host's pad moves player one and the joiner's moves player two, each seen on the other PC (%s and %s)" % [str(a[1]), str(b[1])])

	await _netRound("the joiner changes fighter, then Rematch on fresh ground", false, true, "again", negative)
	await _netRound("the host changes fighter, then New match", true, false, "over_new", false)
	await _netRound("both change to the other's fighter, then Rematch on fresh ground", true, true, "again", false)

	for p in pcs:
		var s: NetSession = _sess(p)
		if s != null:
			s.close()
		p.hud.lan_link = null
		p.vp.queue_free()
	pcs = []
	SimInputData.netSeatForce = -1
	await process_frame
	await process_frame


func _netRound(label: String, hostChanges: bool, joinerChanges: bool, hostButton: String, drop: bool) -> void:
	say("network round: %s" % label)
	var h: PC = pcs[0]
	var j: PC = pcs[1]
	if _sess(h) == null or _sess(j) == null:
		ok(false, "network, %s: there is no match to end" % label)
		return
	await _frames(200)
	var was: Array = _ids(h)
	var want: Array = [was[1], was[0]]
	koAt = _sess(h).frame + 90
	await _frames(1800, _cardsUp)
	koAt = 1 << 30
	var up: bool = _cardsUp()
	ok(up and h.hud._pm_ids().has("fighter") and j.hud._pm_ids().has("fighter"), "network, %s: both match-over cards come up with Change fighter (host %s; joiner %s)" % [label, str(h.hud._pm_ids()), str(j.hud._pm_ids())])
	if not up:
		return
	var back: bool = true
	if hostChanges:
		back = await _change(h, PAD_A, false) and back
	if joinerChanges:
		back = await _change(j, PAD_B, drop) and back
	await _frames(30)
	var mine: Array = [str(h.hud._card_pair[0]), str(j.hud._card_pair[1])]
	var expectMine: Array = [was[1] if hostChanges else was[0], was[0] if joinerChanges else was[1]]
	var heard: Array = [j.link.friend_fighter() == mine[0] if hostChanges else true, h.link.friend_fighter() == mine[1] if joinerChanges else true]
	var named: bool = true
	if joinerChanges:
		named = str(h.hud.pause_menu_plan()["facts_lines"]).contains(UiData.display_name(was[0]))
	ok(back and mine == expectMine and heard == [true, true] and named,
		"network, %s: each card holds its own player's pick and the other PC has read it (picks %s, wanted %s; friend read %s; host's card names it %s)" % [label, str(mine), str(expectMine), str(heard), named], joinerChanges)
	var old: Array = [h.link.lan.net, j.link.lan.net]
	var pressed: bool = await _cardChoose(h, PAD_A, hostButton)
	await _frames(20)
	var alone: bool = h.link.lan.net == old[0] and j.link.lan.net == old[1] and h.hud.lan.over == "waiting" and j.hud.lan.over == "wants"
	pressed = await _cardChoose(j, PAD_B, "again") and pressed
	await _frames(3000, func() -> bool: return h.link.lan.net != old[0] and j.link.lan.net != old[1] and _bothIn() and not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open())
	await _frames(240)
	var on: bool = h.link.lan.net != old[0] and j.link.lan.net != old[1] and _bothIn() and not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open() and h.main.host.S.game.ko == null and j.main.host.S.game.ko == null
	ok(pressed and alone and on, "network, %s: the host's press alone starts nothing; with the joiner's both start a new match and the cards close (%s %s %s)" % [label, pressed, alone, on])
	var slots: Array = [Array(h.main.host.setup_used.get("slots", [])), Array(j.main.host.setup_used.get("slots", []))]
	ok(on and slots == [want, want] and _ids(h) == want and _ids(j) == want,
		"network, %s: that match's setup and fighters on both PCs are %s (setups %s; fighters host %s, joiner %s)" % [label, str(want), str(slots), str(_ids(h)), str(_ids(j))], joinerChanges and not hostChanges)
	var sh: NetSession = _sess(h)
	var sj: NetSession = _sess(j)
	var agree: bool = sh != null and sj != null and sh.checksMatched > 0 and sj.checksMatched > 0 and sh.desync.is_empty() and sj.desync.is_empty()
	ok(on and agree, "network, %s: the two PCs agree in that match (%s checkpoints)" % [label, str([sh.checksMatched if sh != null else -1, sj.checksMatched if sj != null else -1])])
	var a: Array = await _moves(h, PAD_A, 0, j)
	var b: Array = await _moves(j, PAD_B, 1, h)
	ok(on and a[0] and b[0], "network, %s: each PC's pad still moves its own player's fighter (%s and %s)" % [label, str(a[1]), str(b[1])])
