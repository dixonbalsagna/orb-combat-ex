extends "res://render/anim/tools/anim_check.gd"
# gap-125's probe: only the named rows of anim_check, with the staging of tick 240 printed
func _run() -> void:
	await process_frame
	AnimData.load_all()
	RenderAnim.debug_checks = true
	var a := OS.get_cmdline_user_args()
	print("gap medium ", DirHorde._c().play.gapTicks["medium"])
	if a.has("nonod"):
		AnimData.horde.target.nod = 0.0
	if a.has("poses"):
		_test_horde_poses()
	if a.has("stage"):
		var on: Dictionary = _tg_run(true, true, 260)
		for r in on.rec:
			if int(r.tick) in [239, 240, 241, 244, 247, 248]:
				print("stage tick %d: to slot %d, gaze %.3f, wants %.3f" % [int(r.tick), int(r.ti), r.gaze.y, r.to.y])
		var S: SimState = main.host.S
		var P = S.fighters[0]
		for k in range(2, 5):
			print("stage end: slot %d dx %.0f dy %.0f phase %d" % [k, SimWrap.sdx(P.x, S.fighters[k].x), S.fighters[k].y - P.y, int(S.fighters[k].hd.phase)])
	if a.has("target"):
		_test_target_body()
	for w in fails:
		print("FAIL  ", w)
	print("anim part: %d checks, %d failed" % [checks, fails.size()])
	quit(0 if fails.is_empty() else 1)
