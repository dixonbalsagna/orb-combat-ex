extends SceneTree
## SCRATCH (Rendering, 2026-11-30): the pan-side note, aiR107 (ai seed 107, RIVAL against REFERENCE). At a still camera a large part of the lit
## hillside turns to sky at tick 3037 (the clip's frame 97) and comes back near 3053. Is it a crater carving the hill (the sim's ground) or the
## foreground rule's cap dropping (the view)? Headless through the game's own main and Tools' capture hook, Reduce flashing, 960x540. Each tick
## from 3020 to 3060: the fighters, the crater and fall events, the sim's ground under each fighter and at the pane's camera x, and each pane's
## eased fighter-plane low (fore_low) and camera. Reads only.
## Usage: godot --headless --path <tree> --script res://hill_probe.gd

var main: Node
var fc


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(960, 540)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.started = true
	fc = FlashCapture.new(main)
	fc.begin("ai", true, 107, 3019, 0, ["RIVAL", "REFERENCE"])
	var k: int = 0
	while fc._loading() and k < 20000:
		main.frame(1.0 / 60.0)
		k += 1
	if not fc._pend.is_empty():
		fc._finish_begin()
	var host: SimHost = main.host
	print("at tick ", host.ticks)
	while host.ticks < 3060:
		fc.step()
		var S: SimState = host.S
		var evs: Array = []
		for e in S.out.fx:
			if e.type in ["crater", "slide", "shake", "region_stage", "region_broken", "debris", "buildingFall", "fall"]:
				evs.append("%s@%.0f" % [e.type, float(e.x) if "x" in e else NAN])
		var fs: Array = []
		for f in S.fighters:
			fs.append("x%.0f y%.0f z%.0f g%.0f" % [f.x, f.y, f.z, WorldTerrain.groundY(S, f.x, f.z)])
		var ps: Array = []
		for p in main.panes:
			var cp: Vector3 = p.cam_rig.position
			ps.append("cam %s low %s g@camx %.0f" % [str(cp.snapped(Vector3.ONE)), str(p.fore_low.snapped(Vector2.ONE)), WorldTerrain.groundY(S, SimWrap.wrap(cp.x))])
		print("t%d | %s | %s | %s" % [host.ticks, " ; ".join(PackedStringArray(fs)), " ; ".join(PackedStringArray(ps)), " ".join(PackedStringArray(evs))])
	quit(0)
