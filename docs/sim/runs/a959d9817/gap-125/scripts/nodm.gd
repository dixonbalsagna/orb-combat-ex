extends "res://render/anim/tools/anim_check.gd"
# how much of the head's turn at tick 240 is the nod: the row's own number, and the gaze's dip under its target
func _run() -> void:
	await process_frame
	AnimData.load_every_wave()
	RenderAnim.debug_checks = true
	RenderAnim.horde_poses = true
	for body in [true, false]:
		var run: Dictionary = _tg_run(body, true, 260)
		var ix: Dictionary = {}
		for r in run.rec:
			ix[int(r.tick)] = r
		var head: float = 0.0
		var dip: float = 0.0
		for t in range(240, 248):
			head = maxf(head, float(ix[t].head.angle_to(ix[239].head)))
			dip = maxf(dip, ix[240].gaze.y - ix[t].gaze.y)
		print("NOD data nod %.2f, body cue %s: the row's head number %.3f rad, the gaze dips %.3f under its target" % [float(AnimData.horde.target.nod), body, head, dip])
	quit(0)
