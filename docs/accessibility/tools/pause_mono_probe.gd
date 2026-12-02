## Accessibility's headless probe for checklist rows P5 (pause during the intro and mid-match) and H5 (mono). The real main scene, a real key event. It writes nothing but its own output.
##   copy into a scratch tree, then:  bash tools/godot-run.sh --path . --script res://docs/accessibility/tools/pause_mono_probe.gd
extends SceneTree

var fails := 0
var main: Node
var hud: Node


func _initialize() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://render/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("%s  %s" % ["ok  " if cond else "FAIL", what])


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _paused_still(label: String) -> void:
	await _key(KEY_P)
	var t0: int = main.host.S.tick
	await _frames(90)
	var t1: int = main.host.S.tick
	_ok(hud.is_pause_menu_open() and main.host.paused and t1 == t0, "%s: P opens the pause menu and the fight does not move (tick %d then %d)" % [label, t0, t1])
	await _key(KEY_ENTER)
	await _frames(90)
	var t2: int = main.host.S.tick
	_ok(not hud.is_pause_menu_open() and not main.host.paused and t2 > t1, "%s: Resume carries on (tick %d)" % [label, t2])


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 800)
	for i in range(1200):
		await process_frame
		hud = main.get("ui_hud")
		if hud != null and not main.host.loading() and i > 30:
			break
	if hud.is_howto_open():
		await _key(KEY_ESCAPE)
	if hud.is_start_menu_open():
		hud.hide_photo_notice(false)
	await _frames(10)
	main.start_match(4)
	var seen := false
	for i in range(1200):
		await process_frame
		if hud.is_howto_open():
			await _key(KEY_ESCAPE)
		if not main.host.loading() and hud.hub.intro_active:
			seen = true
			break
	_ok(seen, "a match starts with an intro running")
	if seen:
		await _frames(5)
		await _paused_still("during the intro")
	for i in range(2400):
		await process_frame
		if not hud.hub.intro_active:
			break
	await _frames(120)
	await _paused_still("mid-match")

	# H5: the Mono sound row's wiring, from the option to the engine's master bus.
	var find := func() -> int:
		for i in range(AudioServer.get_bus_effect_count(0)):
			if AudioServer.get_bus_effect(0, i) is AudioEffectStereoEnhance:
				return i
		return -1
	hud.set_option("mono_audio", true)
	await _frames(2)
	var e: int = find.call()
	_ok(e >= 0 and AudioServer.is_bus_effect_enabled(0, e) and is_zero_approx((AudioServer.get_bus_effect(0, e) as AudioEffectStereoEnhance).pan_pullout),
		"mono on: the master bus carries an enabled stereo effect with pan_pullout 0 (both sides summed)")
	hud.set_option("mono_audio", false)
	await _frames(2)
	e = find.call()
	_ok(e == -1 or not AudioServer.is_bus_effect_enabled(0, e), "mono off: that effect is off again")
	print("a11y probe: %d failed" % fails)
	quit(1 if fails else 0)
