extends SceneTree
## Headless proof of the two beam scenes (Performance and Platform, 2026-11-30): the web hook's own scene code, run on the game's main scene with no picture, in a tree made by prepare.mjs.
## For each case it prints the frozen frame's tick, the switches the sim reports, each beam's stage and hit half-width, BeamView's drawn half-widths and the sim's gameplay hash (which must be the
## same in both arms: the park draws, it does not play).
##   bash tools/godot-run.sh --path <tree> --script <this file, copied into the tree> -- --stages=6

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
	var cases: Array = []
	for seg in [0, 1]:   # matrix.mjs's own distances: the struggle needs the room for the answer to get out before the first front arrives
		cases.append(["bwflight", {"bwgap": 3000, "bwseg": seg}])
		cases.append(["bwstruggle", {"bwgap": 6000, "bwseg": seg}])
	cases.append(["bwflight", {"bwgap": 3000, "bwseg": 0, "bwlayers": 5}])   # the prisms left out: the body (bit 2) not drawn
	cases.append(["bwflight", {"bwgap": 3000, "bwseg": 0, "bwt": 0.7}])   # the carry-on frame: the beam 0.7 s old
	cases.append(["bwflight", {"bwgap": 3000, "bwseg": 0, "bwground": 1, "bwcarry": 6}])   # the carry-on staging: P2 on the ground, frozen 6 ticks after the carry_on start
	cases.append(["bwflight", {"bwgap": 3000, "bwseg": 0, "bwhide": 1}])   # the hidden arm: BeamView must stay hidden through the frame (last: the hidden view stays hidden for the cases after it in one run)
	if OS.get_cmdline_user_args().has("--combined"):   # the combined reading's two frames: a wide beam, four blasts; run with --look=<id> for the aura
		cases = [["bwflight", {"bwgap": 3000, "bwseg": 0, "bwshots": 4}], ["bwstruggle", {"bwgap": 6000, "bwseg": 0, "bwshots": 4}]]
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for c in cases:
		var label: String = "%s gap %d %s%s%s%s" % [c[0], c[1].bwgap, "stream" if c[1].bwseg > 0 else "straight", " hidden" if c[1].has("bwhide") else "", " layers%d" % int(c[1].bwlayers) if c[1].has("bwlayers") else "", " t%.1f" % float(c[1].bwt) if c[1].has("bwt") else ""]
		if c[1].has("bwcarry"):
			label += " carry%d" % int(c[1].bwcarry)
		if c[1].has("bwshots"):
			label += " shots%d" % int(c[1].bwshots)
		if only != "" and not label.contains(only):
			continue
		_one(label, c[0], c[1])
		await process_frame
		await process_frame
		if c[1].has("bwshots"):
			var q: int = 0
			for n in main.find_children("*", "Node3D", true, false):
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("look/energy_view.gd"):
					for r in n._quads:
						if r.visible:
							q += 1
			print("    shots in the air %d, look rectangles drawing %d" % [main.host.S.shots.size(), q])
	quit()


func _one(label: String, sc: String, words: Dictionary) -> void:
	cap.bw_words = words
	cap.begin(sc, true, 12345)
	var guard: int = 0
	while not cap._pend.is_empty():
		if cap._loading():
			main.frame(SimConst.DT)
			guard += 1
			if guard > 20000:
				print("%s: LOAD never finished" % label)
				return
			continue
		cap._finish_begin()
	for k in range(600):
		cap.step()
		cap._shown_due = false
		if cap._bw_ready:
			break
	var st: Dictionary = cap.bw_state()
	if words.has("bwcarry"):
		print("%s: carry_on start at tick %d" % [label, int(st.get("carryAt", -1))])
	var far: float = absf(SimWrap.sdx(main.host.S.fighters[0].x, main.host.S.fighters[1].x))
	print("%s: apart=%.0f ready=%s tick=%d fired=%d space=%s stream=%s clash=%s beams=%s halves=%s views=%d drawn=%s hash=%s" % [
		label, far, str(cap._bw_ready), int(cap._bw_ready_tick), int(st.get("fired", -1)), str(st.get("space")), str(st.get("stream")), str(st.get("clash")), str(st.get("beams")), str(st.get("halves")),
		int(st.get("views", 0)), str(cap._bw_find().map(func(v): return v.is_visible_in_tree())), SimHash.stateHash(main.host.S)])
