extends SceneTree
## SCRATCH PROBE (not parked): how many horde fallen pictures stand in view at once over a whole run.
## Two players standing and pressing (horde_draw_check's pad: a light every 8 ticks, a heavy every 50th), both seats played throughout,
## the pool big enough never to fill (set HORDE_FALLEN_MAX in the scratch tree). Prints the peak, per wave, and frames over each pool size.
##   godot --headless --path . --script res://render/tools/horde_pile_probe.gd -- [--ticks=N] [--seed=N] [--no-poses] [--still]
## --still: no heavy (nothing launched far), the most that pile in one place.

var main: Node
var ticks_max: int = 30000
var seed_n: int = 4
var poses: bool = true
var still: bool = false
var split: bool = false   # --split: the split screen attached; each pane has its own pool, and the peak is the larger pane's
const SIZES: Array = [24, 32, 36, 40, 48, 64, 96, 128]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks_max = int(a.substr(8))
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		elif a == "--no-poses":
			poses = false
		elif a == "--still":
			still = true
		elif a == "--split":
			split = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	if t % 50 == 0 and not still:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


func _run() -> void:
	await process_frame
	RenderAnim.horde_poses = poses
	if split:
		main.split_view = SplitView.new()
		main.add_child(main.split_view)
		main.split_view.attach(main)
	var m0: int = OS.get_static_memory_usage()
	var sm0: int = Time.get_ticks_usec()
	main.start_match(seed_n, {"p1": false, "p2": false}, {"horde": true})
	print("start_match (manual: the whole build): %d ms, static memory +%.1f MB" % [(Time.get_ticks_usec() - sm0) / 1000, float(OS.get_static_memory_usage() - m0) / 1048576.0])
	var host: SimHost = main.host
	var S: SimState = host.S
	var pw: PaneWorld = main.pane
	print("probe: seed %d, poses %s, still %s, split %s (%d panes), pool %d, touchClear %s" % [seed_n, poses, still, split, main.panes.size(), pw.fallen_views.size(), str(WorldPlanet.cfg().get("touchClear", null))])
	# One picture's build, headless (no GPU upload): 16 more views built from the pack's body, then freed.
	var f = S.fighters[S.fighters.size() - 1]
	var extra: Array = []
	var mm0: int = OS.get_static_memory_usage()
	var t0: int = Time.get_ticks_usec()
	for j in range(16):
		var fv := FighterView.new()
		pw.fighters_root.add_child(fv)
		fv.markers = false
		fv.build(f)
		fv.visible = false
		extra.append(fv)
	var per_us: float = float(Time.get_ticks_usec() - t0) / 16.0
	print("one picture's static memory, headless: %.0f KB" % (float(OS.get_static_memory_usage() - mm0) / 16.0 / 1024.0))
	for fv in extra:
		fv.free()
	print("one picture's build, headless: %.0f us" % per_us)
	var falls0: int = host.fallen_seq
	var peak: int = 0
	var peak_tick: int = 0
	var peak_wave: int = 0
	var wave_peak: Dictionary = {}
	var wave_falls: Dictionary = {}
	var over: Dictionary = {}
	for n in SIZES:
		over[n] = 0
	var hist: PackedInt32Array = PackedInt32Array()
	hist.resize(8)
	var last_wave: int = -1
	var falls_at_wave: int = falls0
	var ended: String = "ticks"
	var wall0: int = Time.get_ticks_msec()
	for t in range(ticks_max):
		host.film_in = [_pad(t), _pad(t + 4)]
		main.frame(1.0 / 60.0)
		var w: int = int(S.horde.wave)
		if w != last_wave:
			if last_wave >= 0:
				wave_falls[last_wave] = host.fallen_seq - falls_at_wave
			falls_at_wave = host.fallen_seq
			last_wave = w
		var n_vis: int = 0
		for pi in range(main.panes.size() if split else 1):
			var pane: PaneWorld = main.panes[pi] if split else pw
			var nv: int = 0
			for fv in pane.fallen_views:
				if fv.visible:
					nv += 1
			n_vis = maxi(n_vis, nv)
		if n_vis > peak:
			peak = n_vis
			peak_tick = host.ticks
			peak_wave = w
		wave_peak[w] = maxi(int(wave_peak.get(w, 0)), n_vis)
		for n in SIZES:
			if n_vis > n:
				over[n] += 1
		hist[mini(n_vis / 8, 7)] += 1
		if S.horde.over != 0:
			ended = ["", "cleared", "down", "time"][S.horde.over]
			break
		if t % 3000 == 0:
			print("  tick %d wave %d: %d in view, peak %d, knock-outs %d (%d s)" % [host.ticks, w, n_vis, peak, host.fallen_seq - falls0, (Time.get_ticks_msec() - wall0) / 1000])
	wave_falls[last_wave] = host.fallen_seq - falls_at_wave
	print("run: %d ticks, ended by %s at wave %d, %d knock-outs, taken in view %d" % [host.ticks, ended, int(S.horde.wave), host.fallen_seq - falls0, pw.fallen_stolen])
	print("peak in view: %d at tick %d (wave %d)" % [peak, peak_tick, peak_wave])
	var ws: Array = wave_peak.keys()
	ws.sort()
	for w in ws:
		print("  wave %d: peak %d in view, %d knock-outs" % [w, int(wave_peak[w]), int(wave_falls.get(w, 0))])
	for n in SIZES:
		print("  frames with more than %d in view: %d" % [n, int(over[n])])
	var hs: Array = []
	for b in range(8):
		hs.append("%d-%d: %d" % [b * 8, b * 8 + 7, hist[b]])
	print("  frames by count in view: " + ", ".join(hs))
	print("PROBE DONE")
	quit(0)
