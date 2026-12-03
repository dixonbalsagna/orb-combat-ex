extends SceneTree
## Do the player's settings survive a real restart (X-20; UI & UX, 2026-11-28; docs/ui/restart-check.md)? Two runs of the real game on one data folder. The first changes settings through the
## game's own screens (Settings, Remap, the start menu), starts a match, and closes the game with the pause menu's Quit; the second is a new process that reads them back, and checks that the
## engine and the match setup got them too. Run both through the launcher (never on a player's folder), with the same ORB_RUN_DATA:
##   ORB_RUN_DATA=<folder> bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=save
##   ORB_RUN_DATA=<folder> bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=check
## Exits 0 when every line passed; 2 when it refuses to run (the data folder is not a run's own). Each run ends on a verdict line ("RESTART SAVE: 0 failed"), which tools/gate.mjs --verdict
## reads in CI. The checks are in ui/tools/restart_check_core.gd, which a built program runs too (tools/restart/restart-program-check.mjs; docs/ui/restart-check.md).


func _initialize() -> void:
	root.add_child(load("res://ui/tools/restart_check_core.gd").new())
