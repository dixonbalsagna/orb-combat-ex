extends SceneTree
## What the game was doing inside each stretch of a flash reading (Tools, 2026-11-28; the EP's ask): replays a saved match THROUGH THE REAL GAME SCENE, headless, and prints for each range of ticks the
## sim's events (a beam, a signature, a building falling, a tier up ...), Camera's hard cuts and split-screen changes, and what asked the flash register. Numbers and names only; reads, never draws a file.
##   bash tools/godot-run.sh --path . --script res://tools/flash/stretch_causes.gd -- --file=<match file> --ranges=100-160,900-955 [--margin=30]
##   bash tools/godot-run.sh --path . --script res://tools/flash/stretch_causes.gd -- --self-test
## The ranges are ticks (node tools/flash/events.mjs <report> --anchor F:T --ranges). Run it on a tree of the commit the file was made with. It first says whether the replay through the game ENDED ON THE SAME
## STATE as the plain replay of the file: if it did not, what it lists is of another match and the run fails (exit 2). What it cannot say: which pixels flashed. Events near a stretch are leads, not proof.

## Events that can light or move much of the picture are listed by tick; these are only counted (they come many a second).
const COUNT_ONLY: Array = ["damage", "dust", "debris", "particle", "trail", "step", "shake", "spark", "after"]
const LEFT_OUT: Array = ["tick"]   # the sim's own clock, every tick

var main: Node = null
var rp: Dictionary = {}
var want_final: String = ""
var ranges: Array = []          # [[from, to]] ticks
var margin: int = 30
var seen: Array = []            # [tick, group, name]
var self_test: bool = false


static func parse_ranges(text: String) -> Array:
	var out: Array = []
	for part in text.split(",", false):
		var ab: PackedStringArray = part.split("-", false)
		if ab.size() != 2 or not ab[0].is_valid_int() or not ab[1].is_valid_int() or int(ab[0]) > int(ab[1]):
			return []
		out.append([int(ab[0]), int(ab[1])])
	return out


## The name an event is listed under: its type, with its kind where it has one.
static func name_of(e) -> String:
	var kind: String = String(e.kind) if "kind" in e and e.kind != null else ""
	return "%s:%s" % [String(e.type), kind] if kind != "" else String(e.type)


## The match's record as one line of JSON, whole numbers written as whole numbers (a file read back gives every number as a fraction). Data only: no picture, nothing of a person's.
static func record_line(record: Dictionary) -> String:
	return JSON.stringify(_whole(record))


static func _whole(v):
	if v is float and v == floor(v) and absf(v) < 9.0e15:
		return int(v)
	if v is Array:
		return v.map(func(x): return _whole(x))
	if v is Dictionary:
		var out: Dictionary = {}
		for k in v:
			out[k] = _whole(v[k])
		return out
	return v


## The lines of one range: each group's names, how many, and the ticks of the first few. `rows` is [tick, group, name]. Pure.
static func lines_for(rows: Array, from: int, to: int, pad: int) -> Array:
	var by: Dictionary = {}
	for r in rows:
		if int(r[0]) < from - pad or int(r[0]) > to + pad:
			continue
		var key: String = "%s|%s" % [r[1], r[2]]
		if not by.has(key):
			by[key] = []
		by[key].append(int(r[0]))
	var out: Array = []
	for group in ["game", "camera", "asked the flash register"]:
		var parts: Array = []
		var keys: Array = by.keys()
		keys.sort_custom(func(a, b): return by[a][0] < by[b][0] or (by[a][0] == by[b][0] and String(a) < String(b)))
		for key in keys:
			var gn: PackedStringArray = String(key).split("|")
			if gn[0] != group:
				continue
			var at: Array = by[key]
			var base: String = gn[1].get_slice(":", 0)
			if group == "game" and COUNT_ONLY.has(base):
				parts.append("%s x%d" % [gn[1], at.size()])
			else:
				var shown: Array = at.slice(0, 8).map(func(t): return str(t))
				parts.append("%s%s at %s%s" % [gn[1], " x%d" % at.size() if at.size() > 1 else "", ", ".join(PackedStringArray(shown)), " ..." if at.size() > 8 else ""])
		out.append("    %s: %s" % [group, "; ".join(PackedStringArray(parts)) if not parts.is_empty() else "nothing"])
	return out


func _init() -> void:
	SimInputData.load_and_apply()
	var file: String = ""
	var text: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			file = a.substr(7)
		elif a.begins_with("--ranges="):
			text = a.substr(9)
		elif a.begins_with("--margin="):
			margin = int(a.substr(9))
		elif a == "--self-test":
			self_test = true
	if self_test:
		file = _make_match()
		text = "100-400,1500-1800"
	ranges = parse_ranges(text)
	if file == "" or ranges.is_empty():
		printerr("stretch_causes: --file=<match file> --ranges=a-b,c-d (ticks), or --self-test")
		quit(2)
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not (j is Dictionary):
		printerr("stretch_causes: not a match file")
		quit(2)
		return
	if j.get("replayExact", true) == false:
		printerr("stretch_causes: it was made with Orb's dev dials moved (replayExact false), so it does not play back on the data; settings: %s" % str(j.get("settings", "?")))
		quit(2)
		return
	rp = j.get("replay", j)
	var played: Dictionary = SimReplay.play(rp, str(rp.get("build", "")) if rp.has("build") else null)
	if not bool(played.get("ok", false)):
		printerr("stretch_causes: it does not replay here (%s): is this tree the commit it was made with?" % str(played.get("reason")))
		quit(2)
		return
	want_final = String(played.final)
	var view := SubViewport.new()
	view.size = Vector2i(1152, 648)   # the recording's size: Camera frames by it
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	view.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	# the compositor the game runs: Camera's cuts ask the register themselves, and a tool's main has none unless the tool attaches it (as tools/flash/flash_worst.gd)
	var sv := SplitView.new()
	main.split_view = sv
	main.add_child(sv)
	main._sync_split_options()
	sv.attach(main)
	main.host.vfx.auto_quality = false
	main.host.vfx.destruction_enabled = true
	main.start_match(int(rp.seed), rp.ai, rp.get("setup", {}))
	var host: SimHost = main.host
	host.vfx.force_reduced = true       # a testers' build, which a desktop reading is of, has Reduce flashing locked on
	main.ui_hud.opts["reduce_flashing"] = true
	var cb := func(events: Array, _lines: Array):
		for e in events:
			if not LEFT_OUT.has(String(e.type)):
				seen.append([host.ticks, "game", name_of(e)])
	host.drained.connect(cb)
	var total: int = int(rp.ticks)
	var cur: Array = [null, null]
	var ii: int = 0
	var ti: int = 0
	var still: int = 0
	var last_row = null
	var split_was: bool = false
	while host.ticks < total and still < 1800:
		var t: int = host.ticks
		var loading: bool = host.loading()
		if not loading:
			while ti < rp.toggles.size() and int(rp.toggles[ti][0]) <= t:
				host.toggle_ai(int(rp.toggles[ti][1]))
				ti += 1
			while ii < rp.inputs.size() and int(rp.inputs[ii][0]) <= t:
				var inp: Array = rp.inputs[ii]
				var p: int = SimReplay.join(inp[2], inp[3])
				var it = SimIntent.unpack(p) if p >= 0 else null
				if inp.size() == 5 and it != null:
					SimIntent.unpack2(int(inp[4]), it)
				cur[int(inp[1])] = it
				ii += 1
			for k in range(2):
				host.film_in[k] = cur[k] if host.S.fighters[k].ai == null else null
		if host.paused:
			host.paused = false   # a locked testers' tree opens on its notice, which holds the match: a replay has no person to press it
		main.frame(SimConst.DT)
		if host.ticks == t:
			still += 1
			if still % 8 == 0:
				await process_frame   # a load or a built-up queue needs real frames now and then
			continue
		still = 0
		var now: int = host.ticks - 1
		var f = main.split_rig.current()
		if f.cut:
			seen.append([now, "camera", "hard cut (%s)" % String(main.split_rig.cut_why)])
		var split_is: bool = f.sep >= 0.5
		if split_is != split_was:
			seen.append([now, "camera", "split screen opens" if split_is else "split screen closes"])
			split_was = split_is
		var log: Array = host.vfx.flashes.log
		var first: int = log.size()
		while first > 0 and not is_same(log[first - 1], last_row):
			first -= 1
		for r in range(first, log.size()):
			var row: Dictionary = log[r]
			seen.append([now, "asked the flash register", "%s (%s)" % [str(row["source"]), "granted" if bool(row["granted"]) else "refused"]])
		if not log.is_empty():
			last_row = log[log.size() - 1]
	var final: String = SimHash.stateHash(host.S).gameplay
	var same: bool = host.ticks >= total and final == want_final
	host.drained.disconnect(cb)
	# the match itself, one line, so that any stretch can be made again on another PC (the seed, the set-up, the hand-overs, the little a person's slot did, and the final state): put the text after "match record: " in a file and give it as --file
	print("match record: %s" % record_line(rp))
	print("stretch causes: seed %d, %d ticks; replayed through the game scene to tick %d, %s" % [int(rp.seed), total, host.ticks, "the same state as the plain replay" if same else "NOT the same state: what follows is of another match"])
	for n in range(ranges.size()):
		print("  stretch %d, ticks %d-%d (looked from %d to %d):" % [n + 1, ranges[n][0], ranges[n][1], ranges[n][0] - margin, ranges[n][1] + margin])
		for l in lines_for(seen, ranges[n][0], ranges[n][1], margin):
			print(l)
	if self_test:
		quit(_checks(same))
		return
	quit(0 if same else 2)


## Three minutes of the computer against itself with a hand-over at tick 12, as a Linux reading's match is made; returns the file.
func _make_match() -> String:
	var S := SimCore.createSim()
	var rec := SimReplay.recorder(S, 4242, {"p1": false, "p2": true}, {"intro": false})
	for t in range(3600):
		if t == 12:
			rec.toggle(0)
		rec.step([SimIntent.new(), null] if t < 12 else null)
		S.out.fx.clear()
		S.out.feed.clear()
	var data: Dictionary = rec.finish()
	SimCore.dispose(S)
	var path: String = "user://stretch_causes_selftest.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"kind": "orb-solo-match", "replay": data}))
	f.close()
	return path


## The final state of a printed record read back and replayed ("" when it does not replay).
func _reread(line: String) -> String:
	var j = JSON.parse_string(line)
	if not (j is Dictionary):
		return ""
	var played: Dictionary = SimReplay.play(j, str(j.get("build", "")) if j.has("build") else null)
	return String(played.final) if bool(played.get("ok", false)) else ""


func _checks(same: bool) -> int:
	var fails: int = 0
	var checks: Array = [
		["the replay through the game scene ends on the plain replay's state", same],
		["the game's events were collected", seen.any(func(r): return r[1] == "game")],
		["what asked the flash register was collected", seen.any(func(r): return r[1] == "asked the flash register")],
		["the printed match record replays to the same final state", _reread(record_line(rp)) == want_final],
		["ranges are read, and a backwards or odd one is refused", parse_ranges("1-2,5-9").size() == 2 and parse_ranges("9-5").is_empty() and parse_ranges("x").is_empty()],
		["a range lists only what is within its margin, in tick order, counting the frequent ones", "\n".join(PackedStringArray(lines_for([[50, "game", "damage:x"], [51, "game", "damage:x"], [60, "game", "tier_up"], [55, "game", "ko"], [99, "game", "ko"], [56, "camera", "split screen opens"]], 50, 60, 5))) == "    game: damage:x x2; ko at 55; tier_up at 60\n    camera: split screen opens at 56\n    asked the flash register: nothing"],
	]
	for c in checks:
		if not bool(c[1]):
			fails += 1
			print("FAIL %s" % c[0])
	print("stretch_causes self-test: %d checks, %d failed" % [checks.size(), fails])
	print("STRETCH CAUSES CHECK: %d check(s) failed" % fails)
	return 1 if fails > 0 else 0
