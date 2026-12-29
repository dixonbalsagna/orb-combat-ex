extends SceneTree
## Whether like_game.gd still builds the camera main.gd builds (docs/camera/pending/like-game).
##   tools/godot-run.sh --headless --path . --script res://render/camera/tests/like_game_check.gd

const LikeGame := preload("res://render/camera/tests/like_game.gd")
var failed := 0


func _init() -> void:
	var was: bool = RenderTileGround.on
	var text: String = FileAccess.get_file_as_string("res://render/core/main.gd")
	var odd: Array = LikeGame.strange(text)
	ok(text != "" and odd.is_empty(), "main.gd sets on its camera what like_game.gd sets: %s" % ("the same %d lines" % LikeGame.LINES.size() if odd.is_empty() else str(odd)))
	var at: int = text.find("\tRenderTileGround.on = ")
	ok(at >= 0 and at < text.find("\tsplit_rig.curve = "), "... and it turns the globe ground on before them")
	var more: Array = LikeGame.strange(text + "\n\tsplit_rig.new_thing = true\n")
	var less: Array = LikeGame.strange(text.replace("split_rig.curve = ", "other.curve = "))
	ok(more.size() == odd.size() + 1 and less.size() == odd.size() + 1, "(control) one more setting in main.gd is found, and so is one gone")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 907, {"p1": false, "p2": false}, {"horde": true, "intro": false, "v2": [true, true], "assists": [[], []], "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "big"})
	RenderTileGround.on = false   # (as a headless check starts)
	var r: SplitRig = LikeGame.rig(S, 1280.0, 720.0)
	ok(RenderTileGround.on and r.curve, "a camera built from it, headless, knows the planet's curve (the globe ground was %s as this check began)" % str(was))
	SimCore.dispose(S)
	print("like_game_check: %s" % ("4 checks passed" if failed == 0 else "%d of 4 FAILED" % failed))
	quit(1 if failed > 0 else 0)


func ok(c: bool, what: String) -> void:
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])
