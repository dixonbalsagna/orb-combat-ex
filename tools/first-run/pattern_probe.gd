extends SceneTree
## Tools' pattern probe (2026-12-21): plays a KEYBOARD key timeline into the real game scene, headless and fast, and counts the Pile-On moments it reaches (the RL-463 list: juggle, charge to full,
## beam, slam, building hit, crater, the body kinds). It is how the Windows reading's key pattern (tools/first-run/runner-program-read.ps1) is tuned without an hour on a runner: the same
## keys, the same ticks (a frame is a tick in the program's movie recording). The tree must be in the state the program is read in (node tools/friend-state.mjs apply <scratch tree>).
##   godot --headless --path . --script res://tools/first-run/pattern_probe.gd -- --keys=<timeline.txt> [--ticks=3000] [--seed=12345] [--verbose]
## The timeline: one line a change, "<tick> down|up <KeyCode>" (KeyJ, KeyK, KeyE, KeyQ, KeyW, KeyA, KeyS, KeyD, Space, ArrowUp, ArrowDown, ArrowLeft, ArrowRight), lines starting # ignored.
## Prints each moment's first tick and its count, and the body kinds that arrived; exit 0 whatever was reached (the numbers are the answer).
const DT: float = 1.0 / 60.0

var main: Node
var keys: Array = []         # [tick, down, code]
var total: int = 3000
var seed_v: int = 12345
var verbose: bool = false
var counts: Dictionary = {}
var first: Dictionary = {}
var kinds: Dictionary = {}


func _initialize() -> void:
	var path: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--keys="):
			path = a.substr(7)
		elif a.begins_with("--ticks="):
			total = int(a.substr(8))
		elif a.begins_with("--seed="):
			seed_v = int(a.substr(7))
		elif a == "--verbose":
			verbose = true
	var txt: String = FileAccess.get_file_as_string(path)
	for ln in txt.split("\n"):
		var s: String = ln.strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		var p: PackedStringArray = s.split(" ")
		if p.size() >= 3:
			keys.append([int(p[0]), p[1] == "down", p[2]])
	keys.sort_custom(func(a, b): return a[0] < b[0])
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var sv := SplitView.new()
	main.split_view = sv
	main.add_child(sv)
	main._sync_split_options()
	sv.attach(main)
	main.host.vfx.auto_quality = false
	var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, seed_v, true)
	main.start_match(seed_v, {"p1": false, "p2": true}, su)
	var host: SimHost = main.host
	host.release_all()
	var cb := func(evs: Array, _lines: Array):
		for e in evs:
			var t: String = str(e.type)
			var tag: String = t
			if t == "cue":
				tag = "cue:%s" % str(e.kind)
			elif t == "beam_outcome":
				tag = "beam_outcome:%s" % str(e.kind)
			counts[tag] = int(counts.get(tag, 0)) + 1
			if not first.has(tag):
				first[tag] = host.ticks
			if verbose and (t == "cue" or t == "beam_outcome"):
				print("  t%d %s text=%s source=%s actor=%s" % [host.ticks, tag, str(e.text), str(e.source), str(e.actor)])
			if tag == "cue:horde_arrive":
				var k: String = str(e.text)
				kinds[k] = int(kinds.get(k, 0)) + 1
	host.drained.connect(cb)
	var ki: int = 0
	var guard: int = 0
	while host.ticks < total and guard < total * 4:
		while ki < keys.size() and keys[ki][0] <= host.ticks:
			if keys[ki][1]:
				host.key_down(keys[ki][2])
				host.take_players()   # the first key from the keyboard joins player one, as the program does
			else:
				host.key_up(keys[ki][2])
			ki += 1
		main.frame(DT)
		guard += 1
		if verbose and host.ticks % 120 == 0:
			var line: String = "  t%d:" % host.ticks
			for i in range(host.S.fighters.size()):
				var fz = host.S.fighters[i]
				line += "  [%d %s x%.0f y%.0f %s hp%.0f ki%.0f tier%s pw%.0f]" % [i, str(fz.id), fz.x, fz.y, str(fz.state), fz.hp, fz.ki, str(fz.tier), fz.power]
			print(line)
	var f0 = host.S.fighters[0]
	print("ticks %d, fighter 0 hp %.0f ki %.0f, x %.0f" % [host.ticks, f0.hp, f0.ki, f0.x])
	var names: Array = counts.keys()
	names.sort()
	for n in names:
		print("%-34s %5d  first at tick %d" % [n, int(counts[n]), int(first[n])])
	print("body kinds arrived: %s" % JSON.stringify(kinds))
	quit(0)
