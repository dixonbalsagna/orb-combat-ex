extends SceneTree
## The real menu, with the random planet on (EP, 22 December): a ground picked by hand keeps its planet and its spot on New match and on Play again; on Surprise me each one draws a new planet.
## It boots the game, drives the start menu and the ground sheet with a pad, and ends a match to reach Play again. It writes match reports under user://, so it runs through tools/godot-run.sh:
##   bash tools/godot-run.sh --path . --headless --script res://sim/world/tools/ground_again_check.gd
## Exit 0 when every row holds.

const PREFS := "user://ground_again_check.json"
var main = null
var ui = null
var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _initialize() -> void:
	UiPrefs.path = PREFS   # a first run's settings, whatever this PC holds
	DirAccess.remove_absolute(PREFS)
	UiPrefs.forget()
	UiPrefs.background = false
	UiHud.notice_auto = false
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _tap(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3 if down else 9)


func _choose(want: String) -> bool:
	for i in range(40):
		var rows: Array = ui._menu_rows()
		var at: int = rows.find(want)
		if at < 0:
			print("  note: no row %s in %s (page %s)" % [want, str(rows), str(ui._menu_page)])
			return false
		if at == int(ui._menu_focus):
			await _tap(JOY_BUTTON_A)
			return true
		var fwd: int = (at - int(ui._menu_focus) + rows.size()) % rows.size()
		await _tap(JOY_BUTTON_DPAD_DOWN if fwd <= rows.size() - fwd else JOY_BUTTON_DPAD_UP)
	return false


func _ready_match() -> bool:
	var h = main.host
	return h != null and h.S != null and h.match_job == null and h.load_job == null and main._build_queue.is_empty()


## The match just played: the planet, the spot (the arena's own strings) and whether the ground was picked by hand.
func _spot() -> Dictionary:
	var su: Dictionary = main.host.setup_used
	return {"planet": int(WorldDefault.describe(main.host.S).planet), "arena": str(su.get("arena", {})), "picked": su.get("startPicked", false) == true}


## Waits for the match after `before` (its seed) to be built and stepping.
func _new_match_after(before: int) -> bool:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and (ui.is_start_menu_open() or main.host.seed == before or not _ready_match()):
		if bool(ui._howto_open):
			await _tap(JOY_BUTTON_B)
		await process_frame
	await _frames(30)
	return main.host.seed != before and _ready_match()


func _boot() -> void:
	ui = main.ui_hud
	await _frames(60)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not _ready_match():
		await process_frame
	for i in range(12):
		if bool(ui._howto_open):
			await _tap(JOY_BUTTON_B)
		if ui.is_start_menu_open():
			break
		ui.show_start_menu(false)
		await _frames(30)


## To the setup page, focus left on Start.
func _to_setup() -> bool:
	if ui._menu_rows().has("versus"):
		if not await _choose("versus"):
			return false
		await _frames(30)
	return ui._menu_rows().has("start")


## On the setup page: open the ground sheet and press the tile of `want` ("" takes the first ground the planet has). Returns the ground picked, "" on failure.
func _pick(want: String) -> String:
	if not await _choose("psize") or not ui.is_starts_open():
		return ""
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not ui.starts.done:
		await process_frame
	if want == "":
		want = str(ui.starts.kinds[0]) if not ui.starts.kinds.is_empty() else UiStarts.SURPRISE
	for i in range(30):
		var cards: Array = ui.starts_plan()["cards"]
		var at: int = int(ui._starts_focus)
		if at >= 1 and at <= cards.size() and str(cards[at - 1].get("id", "")) == want:
			break
		await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _tap(JOY_BUTTON_A)
	await _frames(20)
	if ui.is_starts_open():
		await _tap(JOY_BUTTON_B)
	return str(ui._menu_cfg.get("ground", ""))


func _start() -> bool:
	for i in range(40):
		if int(ui._menu_focus) == ui._menu_rows().find("start"):
			break
		await _tap(JOY_BUTTON_DPAD_DOWN)
	var before: int = main.host.seed
	await _tap(JOY_BUTTON_A)
	return await _new_match_after(before)


func _pause_card() -> bool:
	if not ui.is_pause_menu_open():
		ui.toggle_pause_menu()
		await _frames(20)
	return ui.is_pause_menu_open()


## The pause card's New match, confirmed.
func _new_match() -> bool:
	if not await _pause_card():
		return false
	var before: int = main.host.seed
	ui.pause_menu_choose("new")
	await _frames(10)
	if ui.is_pause_menu_open():
		ui.pause_menu_choose("new_yes")
	return await _new_match_after(before)


## Ends the match and takes Play again on the card it ends with.
func _play_again() -> bool:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and ((main.host.S.intro != null and main.host.S.intro.left > 0) or int(main.host.ticks) < 180 or ui.hub.match_over or ui.is_pause_menu_open() or bool(ui._howto_open)):
		if bool(ui._howto_open):
			await _tap(JOY_BUTTON_B)
		await process_frame
	var S = main.host.S
	S.fighters[1].hp = 0.0
	SimDamage.ko(S, S.fighters[1], S.fighters[0])
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not (ui.is_pause_menu_open() and bool(ui._pm_over)):
		await process_frame
	if not ui.is_pause_menu_open():
		return false
	await _frames(40)
	var before: int = main.host.seed
	ui.pause_menu_choose("again")
	return await _new_match_after(before)


func _rounds(want: String) -> void:
	var hand: bool = want != UiStarts.SURPRISE
	var got: String = await _pick(want)
	var said: String = "picked by hand (%s)" % got if hand else "on Surprise me"
	ok(got != "" and (got != UiStarts.SURPRISE) == hand, "the ground sheet takes the pick: %s" % (got if got != "" else "nothing"))
	ok(await _start(), "%s: Start plays a match" % said)
	var was: Dictionary = _spot()
	ok(was.picked == hand, "%s: the match %s the ground as picked by hand (planet %d)" % [said, "marks" if hand else "does not mark", was.planet])
	for step in ["New match", "New match", "Play again", "Play again"]:
		var ran: bool = false
		if step == "New match":
			ran = await _new_match()
		else:
			ran = await _play_again()
		var now: Dictionary = _spot()
		if hand:
			ok(ran and now.planet == was.planet and now.arena == was.arena and now.picked, "%s: %s keeps planet %d and its spot (planet %d, %s)" % [said, step, was.planet, now.planet, "same spot" if now.arena == was.arena else "another spot"])
		else:
			ok(ran and now.planet != was.planet and not now.picked, "%s: %s draws a new planet (%d after %d)" % [said, step, now.planet, was.planet])
		was = now


func _run() -> void:
	await process_frame
	UiStarts.on_override = 1
	WorldStarts.data()["enabled"] = true
	WorldTrench.setOn(true)
	WorldDefault.setForTest("planet", true)
	root.size = Vector2i(1280, 720)
	main = load("res://render/main.tscn").instantiate()
	root.add_child(main)
	await _boot()
	ui.mark_match_played()   # past the first match, which always plays the fixed planet
	ok(await _to_setup(), "the setup page opens (page %s)" % str(ui._menu_page))
	await _rounds("")
	await _pause_card()
	ui.pause_menu_choose("menu")
	await _frames(60)
	ok(await _to_setup(), "back to the setup page from the match (page %s)" % str(ui._menu_page))
	await _rounds(UiStarts.SURPRISE)
	DirAccess.remove_absolute(PREFS)
	print("GROUND AGAIN: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
