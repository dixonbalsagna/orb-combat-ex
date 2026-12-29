extends "res://ui/tools/two_pads_card_check.gd"
## Guards the path, not a reproduction of 27 December.
## The first match from fresh settings, every press a real pad event, entrance left on: one pad in versus and in Pile-On; then Join,
## with this PC's pad listed second or arriving late, switches.netSeat on (the stick must move the fighter) and off (the control: it
## must not). No socket, as in the check this extends.
##   godot --headless --path . --script res://sim/input/test/first_match_check.gd

const SPARE: int = 9   # a pad listed first that nobody presses
const LATE: int = 2    # a pad that is not listed when the match starts

var pairs: int = 0


func _go() -> void:
	print("first_match_check: guards the path, not a reproduction of 27 December")
	UiPrefs.path = "user://ui_prefs_first_match.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	for f in ["rematch_card", "menu_modes", "menus_rail", "versus_flow", "lan_play"]:
		UiData.set_feature(f, true)
	for i in range(3):
		await process_frame
	root.size = Vector2i(1280, 800)
	await _first("versus")
	for mode in ["solo", "horde"]:   # the one-on-one against the computer, and the Pile-On
		for c in [[true, false], [false, false], [false, true]]:   # [lone_pad, pad listed at Start]
			await _first(mode, c[0], c[1])
	UiData.horde_override = false
	for on in [true, false]:
		for late in [false, true]:
			await _joined(on, late)
	print("first_match_check: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)


## Tries the stick until the fighter answers: the entrance is on, so the first tries may fall inside it.
func _answers(p: PC, dev: int, slot: int, seen: PC = null) -> Array:
	await _press(p, dev, JOY_BUTTON_X)
	var got: Array = [false, []]
	for i in range(8):
		got = await _moves(p, dev, slot, seen)
		if got[0]:
			break
	return got


func _first(mode: String, lone: bool = false, listed: bool = false) -> void:
	var p: PC = await _boot(mode, null)
	pcs = [p]
	var m = p.main
	p.hud._pads_test = 1   # headless lists no controller
	if mode == "horde" and not UiModes.ready("horde"):
		print("horde: not in this build")
		m.queue_free()
		pcs = []
		await process_frame
		return
	print("switches as %s has them: %s" % [mode, str(SimInputData.timing.get("switches", {}))])
	if p.hud.is_howto_open():
		await _press(p, PAD_A, JOY_BUTTON_B)
	if not p.hud.is_start_menu_open():
		p.hud.show_start_menu(false)
	await _frames(5)
	var went: bool = await _menuChoose(p, PAD_A, mode)
	if await _menuTo(p, PAD_A, "p1") and str(p.hud.menu_config().get("p1", "")) != "pad":
		await _press(p, PAD_A, JOY_BUTTON_DPAD_RIGHT)
	var cfg: Dictionary = p.hud.menu_config()
	var chose: bool = await _menuChoose(p, PAD_A, "start")
	await _frames(3000, func() -> bool: return not p.hud.is_start_menu_open() and int(m.host.S.tick) > 30)
	var pack: bool = bool(m.host.S.hordeOn) and m.host.S.horde != null   # the pack lives in S.horde; S.fighters stays the two
	var started: bool = went and chose and not p.hud.is_start_menu_open() and (mode != "horde" or pack)
	ok(started, "%s: the first match starts from the menu on one pad (intros %s, pack %s)" % [mode, str(cfg.get("intros", true)), str(pack)])
	if started:
		if mode != "versus":
			SimInputData.timing["switches"]["lonePad"] = lone
			if listed:   # stands in for main dealing a listed pad at Start: a runner can list none
				m.host.hub.slot_device[0] = "pad"
				m.host.hub.slot_pad[0] = PAD_A
		var want: bool = mode == "versus" or lone or listed   # late pad with lone_pad off is the control
		var a: Array = await _answers(p, PAD_A, 0)
		ok(a[0] == want, "%s, lone_pad %s, pad %s: player one moves %s, wanted %s (layout %s, moved %s)" % [mode, str(lone), "listed" if listed else "late", str(a[0]), str(want), str(m.host.hub.layout_of(0)), str(a[1])])
	m.queue_free()
	pcs = []
	await process_frame


func _joined(on: bool, late: bool) -> void:
	pairs += 1
	SimInputData.netSeatForce = 1 if on else 0
	UiData.rf_net_lock = false
	var tag: String = "join, net_seat %s, pad %s" % ["on" if on else "off", "late" if late else "second"]
	bus = NetDiscovery.Bus.new()
	var prof: Dictionary = NetLoopback.PROFILES["lan"]
	wire = [NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21), NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)]
	pcs = []
	var h: PC = await _netPc("host%d" % pairs, HOST_AT, PAD_A)
	pcs = [h]
	var j: PC = await _netPc("joiner%d" % pairs, JOIN_AT, PAD_B)
	pcs = [h, j]
	var listed: Array = [] if late else [SPARE, PAD_B]
	j.main.pad_list = func() -> Array: return listed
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
	ok(went and _bothIn(), "%s: both PCs are in one match" % tag)
	if _bothIn():
		await _frames(120)
		var a: Array = await _answers(j, LATE if late else PAD_B, 1, h)
		var seat: String = str(j.main.host.hub.layout_of(1))
		if on:
			ok(a[0], "%s: the stick moves the joiner's fighter, seen on the host (layout %s, moved %s)" % [tag, seat, str(a[1])])
		else:
			ok(not a[0], "control, %s: the stick does not move the joiner's fighter (layout %s, moved %s)" % [tag, seat, str(a[1])])
	for p in pcs:
		var s: NetSession = _sess(p)
		if s != null:
			s.close()
		p.hud.lan_link = null
		p.vp.queue_free()
	pcs = []
	await process_frame
