extends SceneTree
## Headless proof of the meteor scene (Performance and Platform, 2026-12-02): the web hook's own scene code on the game's main scene with no picture, in a tree made by prepare.mjs. Prints the ticks of the
## press, the meteor's send, the first trail and the crater, and the sim's gameplay hash (the same in a tree with and without a presentation patch).
##   bash tools/godot-run.sh --path <tree> --script <this file, copied into the tree>

var main: Node
var cap


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	await process_frame
	cap = FlashCapture.new(main)
	cap.begin("meteor", true, 12345)
	var guard: int = 0
	while not cap._pend.is_empty():
		if cap._loading():
			main.frame(SimConst.DT)
			guard += 1
			if guard > 20000:
				print("meteor: LOAD never finished")
				quit()
				return
			continue
		cap._finish_begin()
	var first: Dictionary = {}
	var trail_ticks: int = 0
	var verts_max: int = 0
	for k in range(600):
		cap.step()
		cap._shown_due = false
		var ev: String = cap._mt_take()
		for word in ev.split(" ", false):
			var key: String = word
			if not (key.begins_with("cue:arc") or key == "crater" or key == "launch" or key == "meteor_first" or key == "ko"):
				continue
			if not first.has(key):
				first[key] = cap.main.host.ticks
		if ev.contains("meteor_trail"):
			trail_ticks += 1
			verts_max = maxi(verts_max, cap.mt_verts())
		await process_frame
	var S: SimState = main.host.S
	print("meteor: press at tick %d; first of each: %s; ticks with a trail %d (most vertices %d); end tick %d tier %.0f/%.0f; hash %s" % [cap.MT_PRESS, str(first), trail_ticks, verts_max, main.host.ticks, S.fighters[0].tier, S.fighters[1].tier, SimHash.stateHash(S)])
	quit()
