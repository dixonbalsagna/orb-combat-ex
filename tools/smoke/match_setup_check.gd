extends SceneTree
## A bench, --nointro or flashcap run plays the mode the menu picked (Tools, 2026-12-24; found by QA on eb0eedee8: _match_setup's early return named no "horde",
## so on a build with the Pile-On rows every such match was a Pile-On). It calls render/core/main.gd's own _match_setup, without the scene. With nothing
## picked the setup names no mode, as before, so old bench numbers stay comparable.
## The saved "Beam struggle push" setting rides with a picked mode (UI, 2026-12-28): the last two rows of each word give main a host whose hub has it saved. Take out
## the push_part line in _match_setup's early return and "the saved push setting goes in" fails. The rows before them run with no host, and main must not ask one there.
##   godot --headless --path . --script res://tools/smoke/match_setup_check.gd

var bad: int = 0


func _check(ok: bool, name: String, got: Variant = null) -> void:
	if not ok:
		bad += 1
	print("%s  %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else "  (got %s)" % str(got)])


func _initialize() -> void:
	var script: GDScript = load("res://render/core/main.gd")
	for word in ["nointro", "bench", "flashcap"]:
		var main: Node = script.new()
		main.args = {word: ""}
		var none: Dictionary = main._match_setup(4)
		_check(not (none.has("horde") or none.has("waves") or none.has("pace")), "%s, nothing picked: the setup names no mode, waves or speed" % word, none)
		_pick(main, {"mode": "versus", "waves": 3, "pace": "slower"})
		var one: Dictionary = main._match_setup(4)
		_check(one.get("horde") == false and not one.has("waves") and not one.has("pace"), "%s, one on one picked: the setup says horde false and nothing of the Pile-On" % word, one)
		_pick(main, {"mode": "horde", "waves": 3, "pace": "slower"})
		var pile: Dictionary = main._match_setup(4)
		_check(pile.get("horde") == true and pile.get("waves") == 3 and pile.get("pace") == "slower", "%s, Pile-On picked: horde, its waves and its speed go in" % word, pile)
		main._ai_level = "hard"
		var ai: Dictionary = main._match_setup(4)
		_check(not pile.has("aiLevel") and ai.get("aiLevel") == "hard", "%s, a computer level picked: it goes in, and none goes in before" % word, ai)
		main.free()
		var saved: Node = script.new()
		saved.args = {word: ""}
		saved.host = SimHost.new()
		saved.host.hub.set_push_mode("face")
		var unpicked: Dictionary = saved._match_setup(4)
		_check(not unpicked.has("pushMode"), "%s, the push setting saved and nothing picked: the setup names no push mode" % word, unpicked)
		_pick(saved, {"mode": "versus"})
		var picked: Dictionary = saved._match_setup(4)
		_check(picked.get("pushMode") == ["face", "face"], "%s, a mode picked: the saved push setting goes in" % word, picked)
		saved.free()
	print("MATCH SETUP CHECK: %d failed" % bad)
	quit(1 if bad > 0 else 0)


func _pick(main: Node, cfg: Dictionary) -> void:
	if main.has_method("_take_mode"):
		main._take_mode(cfg)
		return
	main._horde = str(cfg.get("mode", "")) == "horde"   # a main without _take_mode: the fields as Start set them
	main._waves = int(cfg.get("waves", 0))
	main._pace = str(cfg.get("pace", ""))
