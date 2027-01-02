extends "res://net/tools/two_games_check.gd"
## What an evening of matches holds (docs/net/pending/pile-on-memory). Two real games over the loopback link (no socket): the host draws whole frames (a player's seat), the joiner runs the
## light frame. Long matches one after another, each through Play again, with memory, object and orphan counts at every step and, between matches, what each script variable holds.
##   godot --headless --path . --script res://net/tools/memory_check.gd -- [--mode=pile_on] [--long=3] [--mins=3] [--short=0] [--planets=new] [--negative-control]
## Needs Orb's state (lan_play and the match card: node tools/orb-state.mjs on a copy). After each match both press the card's "Rematch on fresh ground", which is the same
## ground made whole; with --planets=new they press "New match", and the planets are walked in the pool's order (not drawn), so that the run is the same each time.
## It fails if something piles up from match to match: between two matches' starts, static memory up more than GROW_MB, objects up more than GROW_OBJECTS, or any orphan node. Growth
## inside a match is given back at the next and is not judged here. On one planet the two are the second match and the last (the first fills the caches). With --planets=new they are
## the same planet twice, both after every planet of the pool has been up: the last match, and the first such one on its planet; so it plays at least two rounds of the pool.
## --negative-control holds LEAK_MB back at each rematch. Its last line is MEMORY CONTROL: caught (and it exits 0) only if the pile-up row saw it and no other row failed.

const GROW_MB: float = 20.0       # Play again on one planet read 5 MB and no objects between these two points (GitHub, 2026-12-28); a new planet adds about 2 MB of records, up to 17 planets
const GROW_OBJECTS: int = 2500
const LEAK_MB: int = 30

var _order: Array = []    # --planets=new: the pool's planets, in the data's order
var _starts: Array = []   # at each match's start: [static MB, objects, orphans, the planet]
var _held: Array = []     # the negative control's leak
var _leakRun: bool = false
var _caught: bool = false  # ... and the pile-up row saw it


func _mem(label: String) -> void:
	var f: int = -1
	if pc.size() > 0 and sess(pc[0]) != null:
		f = sess(pc[0]).frame
	print("MEM %s | %s | tick %d | static %.1f MB | peak %.1f | objects %d | nodes %d | resources %d | orphans %d" % [
		Time.get_time_string_from_system(), label, f,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])
	if pc.size() == 2 and label.ends_with("begins"):
		_starts.append([Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(pc[0].main.host.setup_used.get("planet", -1))])
	if pc.size() == 2 and (label.ends_with("begins") or label.ends_with("card up")):
		_holders(label)


## WHAT GROWS, between matches: the bytes each script variable holds, roughly (an array entry 24, a dictionary entry 64, packed arrays
## by element), summed by Class.variable over everything a seat's game reaches, then the static variables of every named class. Printed
## as the eight that grew most since the last match began, and the node classes whose count changed. Engine memory it cannot see.
var _prev: Dictionary = {}    # holder -> {key: bytes} at the last "begins"
var _prevN: Dictionary = {}   # holder -> {class: nodes}


func _bytes(v, depth: int, queue: Array) -> int:
	var t: int = typeof(v)
	if t == TYPE_OBJECT:
		if is_instance_valid(v):
			queue.append(v)
		return 0
	if t == TYPE_ARRAY:
		var n: int = 24 * v.size()
		if depth < 6:
			for e in v:
				n += _bytes(e, depth + 1, queue)
		return n
	if t == TYPE_DICTIONARY:
		var d: int = 64 * v.size()
		if depth < 6:
			for k in v:
				d += _bytes(k, depth + 1, queue) + _bytes(v[k], depth + 1, queue)
		return d
	match t:
		TYPE_STRING:
			return v.length() * 4
		TYPE_PACKED_BYTE_ARRAY:
			return v.size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY:
			return v.size() * 4
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			return v.size() * 8
		TYPE_PACKED_VECTOR3_ARRAY:
			return v.size() * 12
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			return v.size() * 16
		TYPE_PACKED_STRING_ARRAY:
			return v.size() * 32
	return 0


func _walk(queue: Array, seen: Dictionary, sum: Dictionary, nodes: Dictionary) -> void:
	var i: int = 0
	while i < queue.size():
		var o = queue[i]
		i += 1
		if not is_instance_valid(o) or seen.has(o.get_instance_id()):
			continue
		seen[o.get_instance_id()] = true
		var sc = o.get_script()
		var cls: String = o.get_class()
		if sc != null:
			cls = String(sc.get_global_name()) if String(sc.get_global_name()) != "" else sc.resource_path.get_file()
		if o is Node:
			queue.append_array(o.get_children(true))
			nodes[cls] = int(nodes.get(cls, 0)) + 1
		if sc == null:
			continue
		for p in o.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var b: int = _bytes(o.get(p.name), 0, queue)
				if b > 0:
					var key: String = cls + "." + str(p.name)
					sum[key] = int(sum.get(key, 0)) + b


func _report(label: String, who: String, sum: Dictionary, nodes: Dictionary, extra: String) -> void:
	var prev: Dictionary = _prev.get(who, {})
	var keys: Array = sum.keys()
	keys.sort_custom(func(a, b): return int(sum[a]) - int(prev.get(a, 0)) > int(sum[b]) - int(prev.get(b, 0)))
	var total: int = 0
	var was: int = 0
	for k in keys:
		total += int(sum[k])
	for k in prev:
		was += int(prev[k])
	print("HOLD %s | %s | %d KB in variables, %+d since the last match began%s" % [label, who, total / 1024, (total - was) / 1024 if was > 0 else 0, extra])
	for k in keys.slice(0, 8):
		print("HOLD %s | %s |    %s | %d KB | %+d" % [label, who, k, int(sum[k]) / 1024, (int(sum[k]) - int(prev.get(k, 0))) / 1024])
	var pn: Dictionary = _prevN.get(who, {})
	var moved: Array = []
	if not pn.is_empty():
		for c in nodes:
			if int(nodes[c]) != int(pn.get(c, 0)):
				moved.append("%s %+d" % [c, int(nodes[c]) - int(pn.get(c, 0))])
	if not moved.is_empty():
		print("HOLD %s | %s |    nodes changed: %s" % [label, who, ", ".join(moved.slice(0, 14))])
	if label.ends_with("begins"):
		_prev[who] = sum
		_prevN[who] = nodes


func _holders(label: String) -> void:
	var seen: Dictionary = {}
	for p in pc:
		var sum: Dictionary = {}
		var nodes: Dictionary = {}
		_walk([p.main, p.link], seen, sum, nodes)
		_report(label, p.name, sum, nodes, "")
	var ssum: Dictionary = {}
	var queue: Array = []
	var statics: int = 0
	for c in ProjectSettings.get_global_class_list():
		var sc = load(c.path)
		if sc == null:
			continue
		for p in sc.get_property_list():
			if str(p.name) in ["script/source", "source_code", "resource_path", "resource_name", "resource_local_to_scene", "resource_scene_unique_id", "script"] or int(p.type) == TYPE_NIL and int(p.usage) & PROPERTY_USAGE_CATEGORY:
				continue
			var b: int = _bytes(sc.get(p.name), 0, queue)
			statics += 1
			if b > 0:
				var key: String = str(c["class"]) + "." + str(p.name)
				ssum[key] = int(ssum.get(key, 0)) + b
	var snodes: Dictionary = {}
	_walk(queue, seen, ssum, snodes)
	_report(label, "shared", ssum, snodes, " (%d static variables read)" % statics)


## The base check's frames, but the host always draws.
func frames(n: int, until: Callable = Callable()) -> int:
	for i in range(n):
		clockMs += 1000.0 / 60.0
		frameNo += 1
		for p in pc:
			if p.silent or (p.half and frameNo % 2 == 1):
				continue
			_drive(p)
			if p.index == 0 or frameNo < fullUntil or not inMatch(p) or p.hud.is_pause_menu_open():
				p.main.frame(SimConst.DT)
			else:
				_light(p)
		if until.is_valid() and bool(until.call()):
			return i + 1
		if i % 20 == 0:
			await process_frame
	return n


func _go() -> void:
	T0 = Time.get_ticks_msec()
	profile = "lan"
	var mode: String = "pile_on"
	var longN: int = 3
	var mins: float = 3.0
	var shortN: int = 0
	var newPlanets: bool = false
	var leak: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.get_slice("=", 1)
		elif a.begins_with("--long="):
			longN = int(a.get_slice("=", 1))
		elif a.begins_with("--mins="):
			mins = float(a.get_slice("=", 1))
		elif a.begins_with("--short="):
			shortN = int(a.get_slice("=", 1))
		elif a == "--planets=new":
			newPlanets = true
		elif a == "--negative-control":
			leak = true
			_leakRun = true
	if not UiData.feature("lan_play"):
		ok(false, "lan_play is off in this tree: run it in Orb's state")
		_end("memory")
		return
	UiPrefs.path = "user://ui_prefs_mem.json"
	DirAccess.remove_absolute(UiPrefs.path)
	_newLink()
	_mem("before the games boot")
	pc = [await _make("host", 0, HOST_AT), await _make("joiner", 1, JOIN_AT)]
	_mem("both booted, no match")
	NetBot.brawler = mode == "pile_on"
	if not await connect_up("memory", mode):
		_end("memory")
		return
	pc[0].bot = NetBot.new(22, 0)
	pc[1].bot = NetBot.new(22, 1)
	if newPlanets:
		WorldDefault.randomOn()   # (the data is read, so the pool below is the file's)
		_order = WorldDefault.K_POOL.duplicate()
		WorldDefault.K_TOUCHES = [WorldDefault.K_TOUCHES[0]]
		longN = maxi(longN, 2 * _order.size())
		print("MEM the pool %s, walked in that order: %d long matches and their rematches" % [str(_order), longN])
	_mem("match 1 begins")
	var n: int = 0
	for m in range(longN):
		n += 1
		for s in range(int(mins * 2.0)):
			await frames(1800)
			_mem("match %d, %d s of play" % [n, (s + 1) * 30])
		await _finish(mode, "long match %d" % n)
		_mem("match %d over, card up" % n)
		if leak:
			var junk := PackedByteArray()
			junk.resize(LEAK_MB * 1048576)
			junk.fill(1)
			_held.append(junk)
		if newPlanets:
			_nextPlanet()
		await again("after long match %d" % n, n % 2, -1, "over_new" if newPlanets else "again")
		_mem("match %d begins" % (n + 1))
	for k in range(shortN):
		n += 1
		await frames(900)
		_mem("match %d, short, 15 s of play" % n)
		await _finish(mode, "short match %d" % n)
		if newPlanets:
			_nextPlanet()
		await again("after short match %d" % n, n % 2, -1, "over_new" if newPlanets else "again")
		_mem("match %d begins" % (n + 1))
	_rows(newPlanets, leak)
	# what each seat holds: let one go, then the other
	for p in [pc[1], pc[0]]:
		if p.link.lan != null:
			p.link.leave()
		for i in range(120):
			p.link.poll()
			clockMs += 1000.0 / 60.0
		p.main.get_parent().queue_free()
		p.main = null
		p.hud = null
		p.link = null
		p.bot = null
		p.hooked = null
		pc.erase(p)
		for i in range(10):
			await process_frame
		_mem("the %s's game freed" % p.name)
	_end("memory")


## The base check's last lines, and the control's own after them.
func _end(which: String) -> void:
	say("case %s: %d checks, %d s" % [which, ran, int(float(Time.get_ticks_msec() - T0) / 1000.0)])
	print("TWO GAMES: %d check(s) failed" % fails)
	var good: bool = fails == 0 and (not _leakRun or _caught)
	if _leakRun:
		print("MEMORY CONTROL: %s" % ("MISSED" if not _caught else ("caught" if fails == 0 else "caught, but %d other row(s) failed" % fails)))
	quit(0 if good else 1)


## --planets=new: the next rematch's draw has one planet to pick from, the pool's next after the one just played (NetLan.redraw draws from WorldDefault's pool,
## and both games are in this process, so both build it).
func _nextPlanet() -> void:
	var last: int = int(pc[0].main.host.setup_used.get("planet", -1))
	WorldDefault.K_POOL = [_order[(_order.find(last) + 1) % _order.size()]]


func _rows(newPlanets: bool, leak: bool) -> void:
	ok(_starts.size() >= 4, "memory: at least four matches began (%d)" % _starts.size())
	if _starts.size() < 4:
		return
	var planets: Array = _starts.map(func(x): return int(x[3]))
	var from: int = 1
	var to: int = _starts.size() - 1
	if newPlanets:
		var walked: bool = true
		for i in range(1, planets.size()):
			walked = walked and planets[i] == int(_order[(_order.find(planets[i - 1]) + 1) % _order.size()])
		ok(walked, "memory: each rematch built the pool's next planet (%s)" % str(planets))
		from = -1
		for i in range(_order.size(), to):
			if planets[i] == planets[to]:
				from = i
				break
		ok(from >= 0, "memory: the last match's planet was played before, after all %d had been up" % _order.size())
		if from < 0:
			return
	var a: Array = _starts[from]
	var b: Array = _starts[to]
	var mb: float = float(b[0]) - float(a[0])
	var objs: int = int(b[1]) - int(a[1])
	var clean: bool = mb <= GROW_MB and objs <= GROW_OBJECTS and int(b[2]) == 0
	print("MEM between match %d's start and match %d's (planet %d): %+.1f MB, %+d objects, %d orphans" % [from + 1, to + 1, planets[to], mb, objs, int(b[2])])
	if leak:
		_caught = not clean
		ok(not clean, "memory, negative control: with %d MB held back at each rematch, the pile-up row sees it (%+.1f MB)" % [LEAK_MB, mb])
	else:
		ok(clean, "memory: nothing piles up from match to match (%+.1f MB of %.0f allowed, %+d objects of %d, %d orphans)" % [mb, GROW_MB, objs, GROW_OBJECTS, int(b[2])])


func _finish(mode: String, label: String) -> void:
	if mode == "pile_on":
		await run_end(label)
	else:
		await ko_end(label)
