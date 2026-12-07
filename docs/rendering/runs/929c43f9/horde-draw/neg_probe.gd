extends SceneTree
## Scratch negative control (Rendering, horde-draw): main's horde match on a tree without the park, the same pad as horde_draw_check. Counts the
## frames where an away body (S.fighters[i].out) or its shadow is drawn, and where a body is drawn above 10,000 (the parked height, or on its way).

var main: Node


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


func _run() -> void:
	await process_frame
	main.start_match(4, {"p1": false, "p2": true}, {"horde": true})
	var host = main.host
	var S: SimState = host.S
	var drawn_away: int = 0
	var shadow_away: int = 0
	var high: int = 0
	var between: int = 0
	var away_frames: int = 0
	for t in range(2400):
		host.film_in = [_pad(t), null]
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		for i in range(S.fighters.size()):
			var v = main.pane.fighter_views[i]
			if S.fighters[i].out:
				away_frames += 1
				if v.visible:
					drawn_away += 1
				if main.pane.shadows[i].visible:
					shadow_away += 1
			elif v.visible and v.position.y > 10000.0:
				between += 1
			if v.visible and v.position.y > 10000.0:
				high += 1
	print("NEG: ticks %d, away body-frames %d: drawn %d, shadow drawn %d; any body drawn above 10,000: %d frames, of them in the run (on the way): %d" % [host.ticks, away_frames, drawn_away, shadow_away, high, between])
	quit(0)
