extends SceneTree
## What the animation levels cost in a Pile-On match (docs/animation/quality-setting.md): the same seeded match run with each configuration, rounds alternating, the microseconds of solving a frame
## (every body together) and a solve's mean. A configuration is a level of data/anim/quality.json.
##   godot --headless --path . --script res://render/anim/tools/level_bench.gd [-- --seed=4 --ticks=1800 --rounds=3 --cfgs=high,low]
## The solve's own clock is wall time, so the machine's other work is in it: the minimum of the rounds is the figure, and a quiet machine its own.

const DT := 1.0 / 60.0
var seed_: int = 4
var ticks: int = 1800
var rounds: int = 3
var only: Array = []
var main: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_ = int(a.substr(7))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--rounds="):
			rounds = int(a.substr(9))
		elif a.begins_with("--cfgs="):
			only = a.substr(7).split(",")
	DirData.templatesProfile = "dynamic"
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _one(cfg: String) -> Array:
	RenderAnim.enabled = true
	RenderAnim.ragdoll_enabled = true
	RenderAnim.layers_off.clear()
	var parts: PackedStringArray = cfg.split("/")
	RenderAnim.set_quality(parts[0])
	RenderAnim.solve_usec = 0
	RenderAnim.solve_count = 0
	main.start_match(seed_, {"p1": true, "p2": true}, {"horde": true})
	var bodies: int = 0
	var frames: int = 0
	while main.host.ticks < ticks:
		main.frame(DT)
		var S = main.host.S
		frames += 1
		for i in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[i]
			if not f.out and f.hd != null and f.hd.phase >= 1 and f.hd.phase <= 8:
				bodies += 1
	return [float(RenderAnim.solve_usec) / float(maxi(frames, 1)), float(RenderAnim.solve_usec) / maxf(1.0, RenderAnim.solve_count), float(bodies) / float(maxi(frames, 1))]


func _run() -> void:
	await process_frame
	AnimData.load_all()
	var cfgs: Array = ["high", "medium", "low", "minimal", "high/minimal", ]
	if not only.is_empty():
		cfgs = only
	var res: Array = []
	for c in cfgs:
		res.append([])
	for r in range(rounds):
		for i in range(cfgs.size()):
			res[i].append(_one(cfgs[i]))
	for i in range(cfgs.size()):
		var mn: float = 1.0e12
		var per: float = 0.0
		var bodies: float = 0.0
		for v in res[i]:
			if v[0] < mn:
				mn = v[0]
				per = v[1]
				bodies = v[2]
		print("%-16s a frame %.0f us of solving (a solve %.1f us; %.1f pack bodies on show)" % [cfgs[i], mn, per, bodies])
	RenderAnim.set_quality("high")
	quit(0)
