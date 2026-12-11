extends Node
## An autoload for an exported program (an override.cfg beside it names this file by its path): runs the chase and quits.


func _ready() -> void:
	get_tree().quit(load("res://chase_run.gd").run(OS.get_cmdline_user_args()))
