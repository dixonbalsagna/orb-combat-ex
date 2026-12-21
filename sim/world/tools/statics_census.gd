extends RefCounted
## The statics census (World, step 0 of docs/world/planet-while-you-choose.md): every `static var` of the sim's scripts, read by name through the script resource
## (GDScript 4.7: load(path).get(name) reads a static; the script's property list does not list them), each reduced to a short digest, so two moments can be diffed.
## The names come from the source (a `static var NAME` line); the values from the live script. Read only: it changes nothing.

const ROOTS: Array = ["res://sim"]
const SKIP: Array = ["/tools/", "/test/", "/tests/"]

static var _names: Dictionary = {}   # path -> Array of names


static func _scan(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var f: String = d.get_next()
	while f != "":
		var p: String = dir + "/" + f
		if d.current_is_dir():
			var skip: bool = false
			for s in SKIP:
				if (p + "/").contains(s):
					skip = true
			if not skip and f != ".godot":
				_scan(p, out)
		elif f.ends_with(".gd"):
			out.append(p)
		f = d.get_next()
	d.list_dir_end()


## Every script under the roots that declares a static variable: path -> names.
static func names() -> Dictionary:
	if not _names.is_empty():
		return _names
	var files: Array = []
	for r in ROOTS:
		_scan(r, files)
	files.sort()
	var re := RegEx.new()
	re.compile("^static var (\\w+)")
	for p in files:
		var fa := FileAccess.open(p, FileAccess.READ)
		if fa == null:
			continue
		var list: Array = []
		for line in fa.get_as_text().split("\n"):
			var m := re.search(line)
			if m != null:
				list.append(m.get_string(1))
		if not list.is_empty():
			_names[p] = list
	return _names


static func _up(ctx: HashingContext, b: PackedByteArray) -> void:
	if b.size() > 0:
		ctx.update(b)


static func _feed(ctx: HashingContext, v, depth: int, seen: Dictionary) -> void:
	var t: int = typeof(v)
	if depth > 14:
		return
	match t:
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_COLOR, TYPE_RECT2:
			_up(ctx, var_to_bytes(v))
		TYPE_STRING, TYPE_STRING_NAME:
			_up(ctx, str(v).to_utf8_buffer())
		TYPE_PACKED_BYTE_ARRAY:
			_up(ctx, PackedInt32Array([typeof(v), v.size()]).to_byte_array())
			_up(ctx, v)
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			_up(ctx, PackedInt32Array([typeof(v), v.size()]).to_byte_array())
			_up(ctx, v.to_byte_array())
		TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY:
			_up(ctx, var_to_bytes(v))
		TYPE_ARRAY:
			_up(ctx, PackedInt32Array([91, (v as Array).size()]).to_byte_array())
			for e in v:
				_feed(ctx, e, depth + 1, seen)
		TYPE_DICTIONARY:
			var ks: Array = (v as Dictionary).keys()
			ks.sort_custom(func(a, b): return str(a) < str(b))
			_up(ctx, PackedInt32Array([123, ks.size()]).to_byte_array())
			for k in ks:
				_feed(ctx, k, depth + 1, seen)
				_feed(ctx, v[k], depth + 1, seen)
		TYPE_OBJECT:
			if v == null:
				_up(ctx, PackedByteArray([0]))
			else:
				var id: int = (v as Object).get_instance_id()
				if seen.has(id):
					return
				seen[id] = true
				_up(ctx, str(v.get_class()).to_utf8_buffer())
				for pr in v.get_property_list():
					if (int(pr.usage) & 4096) != 0:
						_up(ctx, str(pr.name).to_utf8_buffer())
						_feed(ctx, v.get(pr.name), depth + 1, seen)
		_:
			_up(ctx, PackedInt32Array([t]).to_byte_array())


static func digestOf(v) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	_feed(ctx, v, 0, {})
	return ctx.finish().hex_encode().substr(0, 10)


## Every static's digest: "path:name" -> digest.
static func snapshot() -> Dictionary:
	var out: Dictionary = {}
	var nm: Dictionary = names()
	for p in nm:
		var sc = load(p)
		if sc == null:
			continue
		for n in nm[p]:
			out[p.trim_prefix("res://sim/") + ":" + n] = digestOf(sc.get(n))
	return out


## The keys that differ between two snapshots (a key in only one counts), sorted.
static func diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in b:
		if not a.has(k) or a[k] != b[k]:
			out.append(k)
	out.sort()
	return out
