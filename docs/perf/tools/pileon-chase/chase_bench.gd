extends SceneTree
## The command-line start of chase_run.gd (the editor binary); an exported program starts it through chase_auto.gd.


func _init() -> void:
	quit(load("res://chase_run.gd").run(OS.get_cmdline_user_args()))
