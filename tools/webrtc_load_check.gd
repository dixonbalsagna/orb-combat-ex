extends SceneTree
## The online add-on loads (Tools, 2026-12-20; tools/webrtc.mjs): after `node tools/webrtc.mjs unpack . --targets linux` and an import, Godot has the add-on's own connection
## class. It makes no connection and opens no socket. -- --expect=absent is the control: before the add-on is unpacked the class must not be there.
## godot --headless --path . --script res://tools/webrtc_load_check.gd [-- --expect=absent]


func _init() -> void:
	var absent: bool = OS.get_cmdline_user_args().has("--expect=absent")
	var there: bool = ClassDB.class_exists(&"WebRTCLibPeerConnection")
	var good: bool = there != absent
	print("%s  the add-on's connection class is %s (expected %s)" % ["ok  " if good else "FAIL", "there" if there else "absent", "absent" if absent else "there"])
	print("WEBRTC LOAD: %d failed" % (0 if good else 1))
	quit(0 if good else 1)
