extends SceneTree
# How many rows the control guide shows against how many it has, in the real HUD, as shipped (checklist row U3).
# Copy into a scratch tree's root and run: bash tools/godot-run.sh --path . --script res://legend_rows_probe.gd
func _initialize() -> void:
	_run()


func _labels(plan: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for r in plan["rows"]:
		out.append(str(r["label"]))
	return out


func _measure(hud: UiHud, slot: int) -> Dictionary:
	var m: UiFighterModel = hud.hub.models[slot]
	var o: Dictionary = hud._o()
	o["legend_compact"] = hud._legend_compact(m)
	o["legend_columns"] = hud._legend_columns(slot)
	var rect: Rect2 = hud.layout.hints[slot]
	var p: Dictionary = UiHints.plan(m, rect, hud.layout.s, o)
	var all: Dictionary = UiHints.plan(m, Rect2(rect.position, Vector2(rect.size.x, 4000.0)), hud.layout.s, o)
	var shown := _labels(p)
	var lost: PackedStringArray = []
	for l in _labels(all):
		if not shown.has(l):
			lost.append(l)
	return {"shown": shown.size(), "total": _labels(all).size(), "lost": lost, "preset": UiHints.preset_id(m, o), "h": rect.size.y, "all": _labels(all)}


func _run() -> void:
	print("feature minimal_hud ", UiData.feature("minimal_hud"), " right_hand ", UiData.feature("right_hand"), " brace_live ", UiData.feature("brace_live"), " planet_map ", UiData.feature("planet_map"))
	var cases := [
		["keyboard alone", ["kbd", ""], "", false],
		["pad alone, arena (default)", ["pad0", ""], "", false],
		["pad alone, simple", ["pad0", ""], "simple-pad", false],
		["two on keyboard", ["kbd", "kbd"], "", false],
		["two on pads", ["pad0", "pad1"], "", false],
		["Pile-On two on pads", ["pad0", "pad1"], "", true],
	]
	var printed := {}
	for mapon in [false, true]:
		UiData.set_feature("planet_map", mapon)
		for hints in ["always", "auto"]:
			for vp in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1024, 576)]:
				for mult in [1.0, 1.25, 1.5]:
					for c in cases:
						if mapon and (hints != "always" or c[0] != "pad alone, arena (default)" and c[0] != "keyboard alone"):
							continue
						if hints == "auto" and mult != 1.0:
							continue
						root.size = Vector2i(vp)
						var hud := UiHud.new()
						hud.size = vp
						root.add_child(hud)
						await process_frame
						hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
						hud.planet_map_fn = (func(): return {"tick": 0, "seed": 1, "marks": [{"slot": 0, "dir": Vector3(0.0, 0.0, 1.0)}], "paths": [], "calls": []}) if mapon else Callable()
						for slot in 2:
							var dev: String = c[1][slot]
							hud.hub.models[slot].ai = dev == ""
							hud.hub.models[slot].device = dev if dev != "" else "kbd"
						hud.set_option("control_hints", hints)
						hud.set_option("text_size", mult)
						if c[2] != "":
							hud.set_option("pad_preset", c[2])
						else:
							hud.set_option("pad_preset", "arena")
						hud.hub.set_horde_in([c[3], c[3]])
						for i in range(10):
							hud.advance(1.0 / 60.0)
						await process_frame
						var n := 2 if c[1][1] != "" else 1
						for slot in n:
							var r: Dictionary = _measure(hud, slot)
							if r["shown"] == 0 and r["total"] == 0:
								print("NOTHING ", c[0], " p", slot + 1, " ", vp, " ", mult)
								continue
							print("H|%d|compact %s|" % [int(r["h"]), str(hud._legend_compact(hud.hub.models[slot]))], "ROW|map %s|%s|%dx%d|%.2f|%s|p%d|%s|%d of %d|lost: %s" % ["on" if mapon else "off", hints, int(vp.x), int(vp.y), mult, c[0], slot + 1, r["preset"], r["shown"], r["total"], ", ".join(r["lost"])])
							var key: String = "%s p%d %s" % [c[0], slot + 1, hints]
							if not printed.has(key):
								printed[key] = true
								print("LIST|", key, "|", ", ".join(r["all"]))
						hud.queue_free()
						await process_frame
	print("PROBE_DONE")
	quit()
