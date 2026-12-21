extends RefCounted
## Netcode's two-sided capture, the one place the capture hook reaches into net/ (docs/net/plans/online-webrtc.md section 4; Tools' friend-copy-plan section 3, row 12).
## It is its own file so that NO desktop package carries it: the desktop presets' exclude_filter names it beside net/*, and render/tools/flash_capture.gd (which every build packs, because
## main.gd types it) names only THIS file's path, never res://net (Legal RL-374 (1): no packed script but main.gd's guarded line names res://net). A build without net/ or without this file says so in the error.


## With the page's net=host|join and ping=<profile> this match plays over a simulated network to a second game in this program (NetLan.capture). "" when it started, else why not.
static func start(host, side: int, profile: String, seed_: int) -> String:
	if not ResourceLoader.exists("res://net/lan.gd"):
		return "net= needs a build that packs net/"
	var lan_script = load("res://net/lan.gd")
	if lan_script.capture(host, side, profile, seed_) == null:
		return "net=: " + str(lan_script.captureWhy)
	return ""
