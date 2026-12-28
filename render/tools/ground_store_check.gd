extends SceneTree
## Eight ground tiles to a layer (RenderTileStore; docs/rendering/pending/ground-store/README.md): every point of every tile is where the shaders read it, to the last digit, beside a tile a layer as
## the game was. Headless, where the graphics card's own pictures can't be read: what's compared is what the engine was given, read by the shader's own sums, taken from tile_read.gdshaderinc's text.
##   sums     the shader's three sums and the script's say the same for 2,048 places, no two tiles share a point, and all lie in 256 layers; the same sums one off are seen;
##   reads    the seven places the shaders read the two pictures all go through tile_at, which holds to the tile's own points first, and there is no eighth; nothing but RenderTileStore writes them,
##            and it's called from two places;
##   numbers  800 and 2,048 tiles, each point its own number, laid in any order, a third of them twice: every point is where it's read, the first and last place of a layer and of the picture too;
##   match    the game's own main, with a great crater and a trench: after every frame each tile that changed is as it was with a tile a layer, and at the end all are. Each changed layer goes to the
##            engine once a frame and none is left for the next, so a crater can't open in pieces;
##   off      with the switch off it's a tile a layer, as it was, but never for more than the 800; report: the match report's line is there when the card has been asked, and not when it hasn't.
##   godot --headless --path . --script res://render/tools/ground_store_check.gd [-- --slip]
## --slip: tiles are laid one place off: it must fail.

const SEED: int = 7
const READS: int = 7
const PLACES: int = 2048

var main: Node
var fails: int = 0
var ex: Array = []        # the shader's sums for a place: along, down, layer
var bad: int = 0
var asked: int = 0
var first: String = ""


func _initialize() -> void:
	RenderTileStore.slip = 1 if OS.get_cmdline_user_args().has("--slip") else 0
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


## The shader's text without its comments.
func _text(path: String) -> String:
	var out: PackedStringArray = []
	for l in FileAccess.get_file_as_string(path).split("\n"):
		out.append(l.get_slice("//", 0))
	return "\n".join(out)


## The three sums as they stand in a text, each worked out by the engine's own reader of sums; empty when one isn't there.
func _sums(t: String) -> Array:
	var out: Array = []
	for n in ["at_x", "at_y", "at_l"]:
		var re := RegEx.create_from_string("int %s = ([^;]+);" % n)
		var m: RegExMatch = re.search(t)
		var e := Expression.new()
		if m == null or e.parse(m.get_string(1), ["place"]) != OK:
			return []
		out.append(e)
	return out


func _at(e: Array, place: int) -> Vector3i:
	return Vector3i(int(e[0].execute([place])), int(e[1].execute([place])), int(e[2].execute([place])))


func _script_at(place: int) -> Vector3i:
	var c: Vector2i = RenderTileStore.corner_at(place)
	return Vector3i(c.x, c.y, RenderTileStore.layer_at(place))


func _files(dir: String, end: Array, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if end.has(f.get_extension()):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_files(dir + "/" + d, end, out)


func _check_sums() -> bool:
	var t: String = _text("res://render/shaders/tile_read.gdshaderinc")
	ex = _sums(t)
	_ok(ex.size() == 3, "the shader's three sums for a tile's place are there to read")
	if ex.size() != 3:
		return false
	var off: int = 0
	var out: int = 0
	var seen := {}
	for p in range(PLACES):
		var a: Vector3i = _at(ex, p)
		off += int(a != _script_at(p))
		out += int(a.x < 0 or a.x + 28 > 112 or a.y < 0 or a.y + 28 > 56 or a.x % 28 != 0 or a.y % 28 != 0 or a.z < 0 or a.z >= 256)
		seen[a] = true
	_ok(off == 0 and out == 0 and seen.size() == PLACES, "for %d places the shader's sums and the script's differ at %d; %d lie outside 256 layers of 112 by 56, or across two tiles; %d of them are their own" % [PLACES, off, out, seen.size()])
	var caught: int = 0
	for n in ["at_x", "at_y", "at_l"]:
		var e2: Array = _sums(RegEx.create_from_string("(int %s = [^;]*)\\bplace\\b" % n).sub(t, "$1(place + 1)"))
		var d: int = 0
		for p in range(PLACES):
			d += int(e2.size() == 3 and _at(e2, p) != _script_at(p))
		caught += int(d > 0)
	_ok(caught == 3, "... and the shader's sums with the place one off, one sum at a time, are seen: %d of 3" % caught)
	var i: int = t.find("ivec3 tile_at(ivec2 a, int place)")
	var body: String = t.substr(i, t.find("\n}", i) - i) if i >= 0 else ""
	var hold: int = body.find("a = clamp(a, ivec2(0), ivec2(27));")
	_ok(hold > 0 and hold < body.find("return") and body.contains("ivec3(a.x + at_x, a.y + at_y, at_l)") and body.contains("return ivec3(a, place);"), "tile_at holds to the tile's own 28 points before anything else, and gives a tile a layer as it was")
	_ok(RenderTileStore.TEX == RenderTileField.TEX and RenderTileStore.TEX == 28, "a tile is %d points across, as the shaders have it" % RenderTileField.TEX)
	return true


func _check_reads() -> void:
	var fs: Array = []
	_files("res://render", ["gdshader", "gdshaderinc"], fs)
	var reads: int = 0
	var other: PackedStringArray = []
	var name_re := RegEx.create_from_string("\\b(hts|ids)\\b")
	var read_re := RegEx.create_from_string("texelFetch\\((hts|ids), tile_at\\(")
	var own_re := RegEx.create_from_string("uniform sampler2DArray (hts|ids) ")
	for f in fs:
		var t: String = _text(f)
		var good: int = read_re.search_all(t).size()
		reads += good
		var rest: int = name_re.search_all(t).size() - good - own_re.search_all(t).size()
		if rest != 0:
			other.append("%s (%d)" % [String(f).get_file(), rest])
	_ok(reads == READS and other.is_empty(), "the shaders read the two pictures in %d places, all through tile_at (%d named in the README); any other way: %s" % [reads, READS, ", ".join(other) if not other.is_empty() else "none"])
	fs = []
	_files("res://render", ["gd"], fs)
	var writes: int = 0
	other = []
	for f in fs:
		if String(f).contains("/tools/"):
			continue
		var t: String = FileAccess.get_file_as_string(f)
		writes += t.count("store.put(")
		if t.contains(".update_layer(") and String(f).get_file() != "tile_store.gd":
			other.append(String(f).get_file())
	_ok(writes == 2 and other.is_empty(), "tiles are laid in the pictures from %d places (2), and no other script writes a layer: %s" % [writes, ", ".join(other) if not other.is_empty() else "none"])


## Place p's tile in what the engine was given, read where the shader reads it, beside the same tile a layer.
func _look(st: RenderTileStore, p: int) -> void:
	asked += 1
	var a: Vector3i = _at(ex, p)
	var got: Array = st.sent.get(a.z, [])
	var was: Array = st.twin.sent[p]
	var ok: bool = got.size() == 2
	for q in range(2):
		if not ok:
			break
		ok = (got[q] as Image).get_region(Rect2i(a.x, a.y, 28, 28)).get_data() == (was[q] as Image).get_data()
		for c in [Vector2i(0, 0), Vector2i(27, 0), Vector2i(0, 27), Vector2i(27, 27)]:
			ok = ok and (got[q] as Image).get_pixel(a.x + c.x, a.y + c.y) == (was[q] as Image).get_pixel(c.x, c.y)
	if not ok:
		bad += 1
		if first == "":
			first = ", the first at place %d" % p


## Every place that holds a tile. (One that never held any may still have the marks RenderTileStore._proof reads.)
func _look_all(tf: RenderTileField) -> void:
	for p in range(tf._keys.size()):
		if tf._keys[p] >= 0:
			_look(tf.store, p)


func _begin_look() -> void:
	bad = 0
	asked = 0
	first = ""


func _lay(st: RenderTileStore, p: int, from: int) -> void:
	var h := PackedFloat32Array()
	h.resize(784)
	var c := PackedInt32Array()
	c.resize(784)
	for i in range(784):
		h[i] = float(from + p * 784 + i)
		c[i] = from + p * 784 + i
	st.put(p, Image.create_from_data(28, 28, false, Image.FORMAT_RF, h.to_byte_array()), Image.create_from_data(28, 28, false, Image.FORMAT_RGBA8, c.to_byte_array()))


func _check_numbers(n: int) -> void:
	var st := RenderTileStore.new(n)
	_ok(st.each == 8 and st.layers == n / 8 and st.hts.get_layers() == n / 8 and st.hts.get_width() == 112 and st.hts.get_height() == 56, "%d places take %d layers of %d by %d" % [n, st.layers, st.hts.get_width(), st.hts.get_height()])
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var order: Array = range(n)
	for i in range(n - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var o: int = order[i]
		order[i] = order[j]
		order[j] = o
	for p in order:
		_lay(st, p, 1)
	st.send()
	var once: int = st.sends
	_begin_look()
	for p in range(n):
		_look(st, p)
	_ok(bad == 0 and asked == n and once == st.layers, "%d tiles, each point its own number: %d not where they're read%s; %d layers sent" % [asked, bad, first, once])
	for p in order:
		if p % 3 == 0:
			_lay(st, p, 4000000)
	st.send()
	_begin_look()
	for p in range(n):
		_look(st, p)
	_ok(bad == 0, "... a third of them changed: %d not where they're read%s, their neighbors among them" % [bad, first])
	_begin_look()
	for p in [0, 7, 8, n - 8, n - 1]:
		_look(st, p)
	_ok(bad == 0 and asked == 5, "... the first and last place of a layer and of the picture (0, 7, 8, %d, %d): %d wrong" % [n - 8, n - 1, bad])


var _most: Array = [0, 0]
var _left: int = 0
var _twice: int = 0


## A frame of the game, and what it sent.
func _frame(tf: RenderTileField, w: SimIntent = null) -> void:
	var st: RenderTileStore = tf.store
	st.laid.clear()
	var was: int = st.sends
	main.host.film_in = [w if w != null else SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)
	var on := {}
	var tiles := {}
	for p in st.laid:
		on[p >> 3] = true
		tiles[p] = true
	_twice += int(st.sends - was != on.size()) if RenderTileStore.slip == 0 else 0
	_left += st.waiting()
	if tiles.size() > int(_most[0]):
		_most = [tiles.size(), on.size()]
	for p in tiles:
		_look(st, p)


func _check_match() -> void:
	main.start_match(SEED, {"p1": false, "p2": false}, {"horde": false, "intro": "skip", "planet": SEED, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var tf: RenderTileField = main.pane.planet.tile_field
	var S: SimState = main.host.S
	_ok(tf != null and tf.store != null and tf.store.each == 8 and tf.store.layers == ceili(float(tf._keys.size()) / 8.0) and tf.store.twin != null, "a match has its %d places on %d layers" % [tf._keys.size(), tf.store.layers])
	main.render_view(1.0)
	_begin_look()
	_look_all(tf)
	_ok(bad == 0 and asked >= 54, "... after the load: %d of %d tiles not as with a tile a layer%s" % [bad, asked, first])
	_begin_look()
	var x: float = S.fighters[0].x
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	for k in range(240):
		_frame(tf)
	_most = [0, 0]
	var n0: int = tf.store.puts
	var q: Vector3 = tf.dir_at(SimWrap.wrap(x + 400.0), 0.0, S.frame)
	WorldStore.add(S, q.x, q.y, q.z, 1600.0, 420.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	var a: Vector3 = tf.dir_at(SimWrap.wrap(x - 2600.0), 0.0, S.frame)
	var b: Vector3 = tf.dir_at(SimWrap.wrap(x - 200.0), 0.0, S.frame)
	for k in range(420):
		if k == 200:
			WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 30.0, 60.0, S.T, 0)
		var w := SimIntent.new()   # ... and he flies on along the ring, so new ground is made beside it
		w.mx = 1.0 if k > 260 else 0.0
		w.dash = k > 260
		S.fighters[0].ki = 100.0
		_frame(tf, w)
	_ok(bad == 0 and asked > 100, "a great crater, a trench and a flight: %d changed tiles looked at in the frame they changed, %d not as with a tile a layer%s" % [asked, bad, first])
	_ok(_left == 0 and _twice == 0 and tf.store.puts - n0 > 20 and int(_most[0]) >= 5, "... each changed layer sent once a frame, none left for the next (%d left, %d frames sent otherwise); the most in a frame: %d tiles on %d layers, %d KB, where a tile a layer is %d KB" % [_left, _twice, _most[0], _most[1], int(_most[1]) * 49, int(_most[0]) * 6])
	_begin_look()
	_look_all(tf)
	_ok(bad == 0 and asked >= 54, "... and at the end %d of %d tiles not as with a tile a layer%s" % [bad, asked, first])


func _check_off() -> void:
	RenderTileStore.eight = false
	var st := RenderTileStore.new(800)
	_lay(st, 799, 1)
	_ok(st.each == 1 and st.layers == 800 and st.hts.get_width() == 28 and st.sends == 1 and st.waiting() == 0 and (st.sent[799][0] as Image).get_data() == (st.twin.sent[799][0] as Image).get_data(), "with the switch off: %d layers, a tile each, sent as it's laid" % st.layers)
	_ok(RenderTileStore.new(PLACES).layers == 256, "... but never for more tiles than the game had: %d still take 256 layers" % PLACES)


func _check_report() -> void:
	var lines: Array = []
	for w in ["", "right", "wrong"]:
		UiFeedback.ground_check = w
		var n: int = 0
		for l in UiFeedback.build_report({}, [], "Ground check: a player's own words", {}).split("\n"):
			n += int(l == "Ground check: " + w and w != "")
		lines.append(n)
	UiFeedback.ground_check = ""
	_ok(lines == [0, 1, 1] and RenderTileStore.told == "", "the match report says \"Ground check: right\" or \"wrong\" once the card has been asked, and nothing before; here, with no card, it wasn't")


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	RenderTileStore.eight = true
	RenderTileStore.twins = true
	if _check_sums():
		_check_reads()
		_check_numbers(800)
		_check_numbers(PLACES)
		_check_match()
	_check_off()
	_check_report()
	print("GROUND STORE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
