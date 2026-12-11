extends SceneTree
## Accessibility's planet-map probe (planet-map-read.md, 2026-12-11). Reads UI's layout, legend and globe code; changes nothing.
##   bash tools/godot-run.sh --headless --path . --script res://docs/accessibility/tools/planet_map_probe.gd
## 1. At each screen, text size and map choice (Auto, the default, then a picked Small, Medium and Large): whether the left column still clears the map, and how many control-list rows fit.
## 2. Reduce motion with two marks about a quarter turn apart (two people, or a watched match): how often the globe cuts.

func _initialize() -> void:
	_run()


func _run() -> void:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.models[0].ai = false
	for vp in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1024, 576)]:
		for mult in [1.0, 1.25, 1.5]:
			UiText.size_mult = mult
			var base_rows := -1
			for key in ["", "auto", "small", "medium", "large"]:
				var l := UiLayout.new()
				l.map_size = key
				l.compute(vp)
				var plan: Dictionary = UiHints.plan(hud.hub.models[0], l.hints[0], l.s, hud._o())
				var rows: int = (plan["rows"] as Array).size()
				if key == "":
					base_rows = rows
				var clash: Array = []
				if key != "":
					for pair in [["plate", l.plate[0]], ["cards", l.cards[0]], ["prompts", l.prompts[0]], ["list", l.hints[0]], ["speech", l.bark[0]], ["fighters", l.clear_zone]]:
						var r: Rect2 = pair[1]
						if r.size.x > 0.0 and r.size.y > 0.0 and l.map.intersects(r):
							clash.append(pair[0])
					if l.prompts[0].size.y > 0.0 and l.prompts[0].intersects(l.bark[0]):
						clash.append("prompts-on-speech")
					if l.cards[0].size.y > 0.0 and l.cards[0].intersects(l.bark[0]):
						clash.append("cards-on-speech")
				print("LAYOUT %dx%d text %.2f map %-6s disc %3d  list box %3d px, rows %d (no map: %d)  clash %s" % [int(vp.x), int(vp.y), mult, key if key != "" else "off", int(l.map.size.x), int(l.hints[0].size.y), rows, base_rows, ",".join(clash) if not clash.is_empty() else "none"])
	UiText.size_mult = 1.0
	# Two marks swaying either side of a quarter turn apart, one degree peak to peak, a second of frames.
	for reduced in [true, false]:
		var state: Dictionary = {}
		var cuts := 0
		var turned := 0.0
		var prev := Vector3.ZERO
		for i in range(60):
			var apart: float = deg_to_rad(89.5 if (i / 6) % 2 == 0 else 90.5)
			var a := Vector3(0.0, 0.0, 1.0)
			var b := Vector3(sin(apart), 0.0, cos(apart))
			var feed := {"marks": [{"slot": 0, "dir": a}, {"slot": 1, "dir": b}], "paths": [{"slot": 0, "dir": a, "out": false}]}
			var v: Basis = UiPlanetMap.view(state, feed, 1.0 / 60.0, reduced)
			if i > 0:
				var d: float = rad_to_deg(acos(clampf(prev.dot(v.z), -1.0, 1.0)))
				turned += d
				if d > 20.0:
					cuts += 1
			prev = v.z
		print("QUARTER reduce_motion=%s: in one second %d cuts of more than 20 degrees, %.0f degrees of travel in all" % [str(reduced), cuts, turned])
	# 3 (the re-read): sways about the new edges; the line's colour in each Color-blind mode; what the HUD itself lays out.
	for centre in [90.0, 100.0, 80.0]:
		var st: Dictionary = {}
		var cuts2 := 0
		var travel := 0.0
		var last := Vector3.ZERO
		for i in range(120):
			var apart2: float = deg_to_rad(centre - 0.5 if (i / 6) % 2 == 0 else centre + 0.5)
			var a2 := Vector3(0.0, 0.0, 1.0)
			var b2 := Vector3(sin(apart2), 0.0, cos(apart2))
			var v2: Basis = UiPlanetMap.view(st, {"marks": [{"slot": 0, "dir": a2}, {"slot": 1, "dir": b2}], "paths": [{"slot": 0, "dir": a2, "out": false}]}, 1.0 / 60.0, true)
			if i > 0:
				var d2: float = rad_to_deg(acos(clampf(last.dot(v2.z), -1.0, 1.0)))
				travel += d2
				if d2 > 20.0:
					cuts2 += 1
			last = v2.z
		print("SWAY about %d degrees, Reduce motion, two seconds: %d cuts, %.0f degrees of travel" % [int(centre), cuts2, travel])
	if UiPlanetMap.new().has_method("trail_color"):
		for mode in ["off", "protan", "deutan", "tritan"]:
			hud.set_option("colour_vision", mode)
			print("COLOUR %-6s line #%s" % [mode, UiPlanetMap.trail_color().to_html(false)])
		hud.set_option("colour_vision", "off")
	UiData.set_feature("planet_map", true)
	hud.planet_map_fn = func(): return {"tick": 0, "seed": 1, "marks": [{"slot": 0, "dir": Vector3(0.0, 0.0, 1.0)}], "paths": [], "calls": []}
	for hints in ["auto", "off"]:
		for mult2 in [1.0, 1.5]:
			var line := "HUD control_hints=%s text %.2f:" % [hints, mult2]
			for key2 in ["auto", "small", "medium", "large"]:
				hud.set_option("control_hints", hints)
				hud.set_option("text_size", mult2)
				hud.set_option("planet_map", key2)
				await process_frame
				line += "  %s -> disc %d" % [key2, int(hud.layout.map.size.x)]
			print(line + "  (screen %dx%d)" % [int(hud.layout.vp.x), int(hud.layout.vp.y)])
	hud.set_option("text_size", 1.0)
	print("PROBE_DONE")
	quit()
