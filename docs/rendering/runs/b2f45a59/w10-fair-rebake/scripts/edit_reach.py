import sys
p = sys.argv[1]
s = open(p, encoding="utf-8", newline="").read()
assert "\r" not in s
def sub(old, new, count=1):
    global s
    n = s.count(old)
    assert n == count, (n, old[:80])
    s = s.replace(old, new)

# 1. vars: the job's marks that landed while it was baking a tile not yet stored
sub("var _cs: Array = []                 # layer -> its ids (PackedByteArray): a rebake of a part keeps the rest as stored\n",
    "var _cs: Array = []                 # layer -> its ids (PackedByteArray): a rebake of a part keeps the rest as stored\n"
    "var _job_dirty := PackedInt32Array()   # a new tile's nodes a mark reached while it was baking (it isn't stored, so it can't be asked yet): asked once it is\n"
    "var _job_dirty_at: int = 0          # ... the frame the first of them was asked\n")

# 2. _start: a new job has none
sub("\t_job_key = k\n\t_job_at = 0\n\t_job_any_wet = false\n\t_job_due = false\n",
    "\t_job_key = k\n\t_job_at = 0\n\t_job_any_wet = false\n\t_job_due = false\n\t_job_dirty = PackedInt32Array()\n")

# 3. _store: a part goes into the tile as stored now; a part whose tile was let go is dropped; a new tile's dirty nodes asked once stored
sub("func _store() -> void:\n\tvar slot: int = int(_layer.get(_job_key, -1))   # a rebake: the tile's own slot\n",
    "func _store() -> void:\n\tvar slot: int = int(_layer.get(_job_key, -1))   # a rebake: the tile's own slot\n"
    "\tif _job_n < TEX * TEX:\n"
    "\t\tif slot < 0:\n"
    "\t\t\t_job_key = -1   # a part whose tile was let go while it waited: the tile is baked whole when it's wanted again\n"
    "\t\t\t_job_due = false\n"
    "\t\t\treturn\n"
    "\t\t_part_into(slot)\n")
sub("\t_cs[slot] = _job_c.duplicate()\n\tif ((_job_key >> 3) & 7) > 0 and _job_on_line():\n\t\tstale_off()\n\t\t_restale = true\n\t_job_key = -1\n\t_job_due = false\n",
    "\t_cs[slot] = _job_c.duplicate()\n\tif ((_job_key >> 3) & 7) > 0 and _job_on_line():\n\t\tstale_off()\n\t\t_restale = true\n"
    "\tif not _job_dirty.is_empty():\n"
    "\t\t_ask_rebake(_job_key, _job_dirty, _job_dirty_at)   # the marks that reached it while it baked: its nodes there are read again\n"
    "\t\t_job_dirty = PackedInt32Array()\n"
    "\t_job_key = -1\n\t_job_due = false\n")

# 4. _part_into, before _marks_ask's comment
sub("\n\n## The store's new records: a groove (scorch, trench) or a crater asks again for every tile it reaches at level 1 and finer,\n",
    "\n\n## A part baked again goes into its tile as the tile is stored now: what was stored since the part began (another rebake's nodes)\n"
    "## stays, and only the part's own nodes are new.\n"
    "func _part_into(slot: int) -> void:\n"
    "\tvar hh: PackedFloat32Array = (_hs[slot] as PackedFloat32Array).duplicate()\n"
    "\tvar ws: PackedFloat32Array = _wets[slot]\n"
    "\tvar tt := PackedFloat32Array()\n"
    "\tif ws.is_empty():\n"
    "\t\ttt.resize(TEX * TEX)\n"
    "\telse:\n"
    "\t\ttt = ws.duplicate()\n"
    "\tvar cc: PackedByteArray = (_cs[slot] as PackedByteArray).duplicate()\n"
    "\tfor b in range(_job_rect[1], _job_rect[3] + 1):\n"
    "\t\tfor a in range(_job_rect[0], _job_rect[2] + 1):\n"
    "\t\t\tvar q: int = b * TEX + a\n"
    "\t\t\thh[q] = _job_h[q]\n"
    "\t\t\ttt[q] = _job_t[q]\n"
    "\t\t\tfor e in range(4):\n"
    "\t\t\t\tcc[q * 4 + e] = _job_c[q * 4 + e]\n"
    "\t_job_h = hh\n"
    "\t_job_t = tt\n"
    "\t_job_c = cc\n"
    "\t_job_was_wet = _wet_tile[slot] != 0\n"
    "\n\n## The store's new records: a groove (scorch, trench) or a crater asks again for every tile it reaches at level 1 and finer,\n")

# 5. _marks_ask: per record, plus the one it supersedes; reach by kind
i0 = s.index("func _marks_ask() -> void:\n")
i1 = s.index("\n\n## The mark's reach on the sphere, for its rect on a tile:")
old_body = s[i0:i1]
assert "reach = float(_S.store[o + 8])" in old_body
new_body = '''func _marks_ask() -> void:
	var n: int = int(_S.storeN)
	var whole: bool = false
	if n < _marks_n:
		_marks_n = 0
		whole = true   # a rollback: the tiles the marks reach are read again whole, as they always were
	while _marks_n < n:
		var o: int = _marks_n * WorldStore.STRIDE
		_marks_n += 1
		_mark_ask(o, whole)
		var sk: int = int(_S.store[o + WorldStore.O_SUP])
		if sk >= 0 and sk < n:
			_mark_ask(sk * WorldStore.STRIDE, whole)   # the record it supersedes isn't read any more: the ground it held comes back


## One record's tiles asked again: every tile its reach crosses at level 1 and finer, for the nodes it reaches there (WorldStore._scan's
## reach by kind: a bowl's REACH_R radii, a heap's radius, a burn's half width, a groove's half width or, with a lip, the lip's outer edge).
## A tile still baking for the first time keeps them for when it's stored (it can't be asked before).
func _mark_ask(o: int, whole: bool) -> void:
	var kd: int = int(_S.store[o])
	var pts: Array = []
	var reach: float = 0.0
	if kd == WorldStore.KIND_SCORCH or kd == WorldStore.KIND_HEAP:
		pts = [Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3])]
		reach = float(_S.store[o + 4])
	elif kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE:
		pts = [Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3])]
		reach = WorldStore.REACH_R * float(_S.store[o + 4])
	elif kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
		var a := Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3])
		var b := Vector3(_S.store[o + 4], _S.store[o + 5], _S.store[o + 6])
		pts = [a, (a + b).normalized(), b]
		reach = float(_S.store[o + 8]) * (LIP_OUT if _S.store[o + WorldStore.O_LIP] > 0.0 else 1.0)
	else:
		return
	# its whole footprint, at each level: points every half tile along it (a disc's centre, a trench from end to end) and
	# across it to its reach, corners included, so no tile it crosses is missed
	var a0: Vector3 = (pts[0] as Vector3).normalized()
	var b0: Vector3 = (pts[pts.size() - 1] as Vector3).normalized()
	var run: float = acos(clampf(a0.dot(b0), -1.0, 1.0)) * R
	var ring: Array = [] if whole else _reach_ring(a0, b0, reach)
	var held_k: int = -1 if _held.is_empty() else int(_held["k"])
	var got: Dictionary = {}
	for L in range(1, LEVELS):
		var step: float = 0.5 * 38400.0 / float(level_n(L))
		var na: int = int(ceil(run / step))
		var nr: int = int(ceil(reach / step))
		for ia in range(na + 1):
			var c: Vector3 = a0.slerp(b0, float(ia) / float(na)) if na > 0 else a0
			var t1: Vector3 = c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
			var t2: Vector3 = c.cross(t1)
			for u in range(-nr, nr + 1):
				for v in range(-nr, nr + 1):
					var du: float = clampf(float(u) * step, -reach, reach)
					var dv: float = clampf(float(v) * step, -reach, reach)
					if du * du + dv * dv > (reach + step) * (reach + step):
						continue
					var k: int = key_at((c + (t1 * du + t2 * dv) / R).normalized(), L)
					if got.has(k):
						continue
					if _layer.has(k):
						got[k] = true
						_ask_rebake(k, _whole() if whole else _reach_rect(k, ring))
					elif k == _job_key or k == held_k:
						got[k] = true
						_dirty(k, _whole() if whole else _reach_rect(k, ring))'''
s = s[:i0] + new_body + s[i1:]

# 6. LIP_OUT const near the top: after the class's first const block marker; put it before 'static var steady_slice'
sub("static var steady_slice: int = RenderLook.TILE_FILL_STEADY_US",
    "const LIP_OUT: float = 1.6          # a groove's lip reaches this many half widths from its line (WorldStore._lip's outer edge)\nstatic var steady_slice: int = RenderLook.TILE_FILL_STEADY_US")

# 7. _ask_rebake: an optional first-ask frame; _dirty after it
sub("func _ask_rebake(k: int, rc: PackedInt32Array) -> void:\n\tif _rebake.has(k):\n\t\tvar o: PackedInt32Array = _rebake_rect[k]\n\t\trc = PackedInt32Array([mini(o[0], rc[0]), mini(o[1], rc[1]), maxi(o[2], rc[2]), maxi(o[3], rc[3])])\n\telse:\n\t\t_rebake[k] = _frame\n",
    "func _ask_rebake(k: int, rc: PackedInt32Array, at: int = -1) -> void:\n\tif _rebake.has(k):\n\t\trc = _union(_rebake_rect[k], rc)\n\t\tif at >= 0:\n\t\t\t_rebake[k] = mini(int(_rebake[k]), at)\n\telse:\n\t\t_rebake[k] = _frame if at < 0 else at\n")
sub("\n\n## Each waiting rebake's leave, this frame:",
    "\n\n## A mark's nodes on a tile still baking for the first time (the job going, or the one set aside): asked once it's stored.\n"
    "func _dirty(k: int, rc: PackedInt32Array) -> void:\n"
    "\tif k == _job_key:\n"
    "\t\tif _job_dirty.is_empty():\n"
    "\t\t\t_job_dirty_at = _frame\n"
    "\t\t_job_dirty = rc if _job_dirty.is_empty() else _union(_job_dirty, rc)\n"
    "\telse:\n"
    "\t\tvar hd: PackedInt32Array = _held[\"dirty\"]\n"
    "\t\tif hd.is_empty():\n"
    "\t\t\t_held[\"dat\"] = _frame\n"
    "\t\t_held[\"dirty\"] = rc if hd.is_empty() else _union(hd, rc)\n"
    "\n\n"
    "func _union(p: PackedInt32Array, q: PackedInt32Array) -> PackedInt32Array:\n"
    "\treturn PackedInt32Array([mini(p[0], q[0]), mini(p[1], q[1]), maxi(p[2], q[2]), maxi(p[3], q[3])])\n"
    "\n\n## Each waiting rebake's leave, this frame:")

# 8. _begin_rebake: a job of the same tile set aside is folded in (its nodes may predate the marks that asked this one)
sub("func _begin_rebake(k: int, due: bool) -> void:\n\tvar rc: PackedInt32Array = _rebake_rect[k]\n",
    "func _begin_rebake(k: int, due: bool) -> void:\n\tvar rc: PackedInt32Array = _rebake_rect[k]\n"
    "\tif not _held.is_empty() and int(_held[\"k\"]) == k:\n"
    "\t\trc = _union(rc, _held[\"rect\"])   # the same tile's job set aside: its nodes may predate the marks that asked this, so this reads them all\n"
    "\t\t_held = {}\n")

# 9. _hold/_resume carry the dirty nodes
sub("\"recs\": _job_recs, \"jw\": _job_wet, \"band\": _job_band, \"marks\": _job_marks}\n",
    "\"recs\": _job_recs, \"jw\": _job_wet, \"band\": _job_band, \"marks\": _job_marks, \"dirty\": _job_dirty, \"dat\": _job_dirty_at}\n")
sub("\t_job_marks = bool(_held[\"marks\"])\n\t_job_due = false\n\t_held = {}\n",
    "\t_job_marks = bool(_held[\"marks\"])\n\t_job_dirty = _held[\"dirty\"]\n\t_job_dirty_at = int(_held[\"dat\"])\n\t_job_due = false\n\t_held = {}\n")

open(p, "w", encoding="utf-8", newline="").write(s)
print("ok")
