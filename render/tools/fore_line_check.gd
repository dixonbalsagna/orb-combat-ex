extends SceneTree
## The foreground rule's sight line (RenderTileGround._profile) over the marks kept by column (RenderLineMarks), in a Pile-On with two players, headless. The fight moves
## the camera; the ground is marked as a brawl marks it, a crater, a burn or a groove near the line every MARK_EVERY ticks, so the rows don't hang on how this fight goes:
## 1. exact: every line read in play is the ground on screen at its 64 points (the tile there and WorldStore.bowlsAt, asked again here: the tiles carry every other mark), within ERR_WORST units at
##    the worst point and ERR_P99 at 99 in 100: between two columns the marks are taken as straight;
## 2. kept: over the brawl a read asks the store for at most COLUMNS_A_READ columns on average (asked at all 64 points, it was most of a brawl's frame);
## Then the camera stands still and the planet is edited:
## 3. still: no read while nothing changes;
## 4. far: marks on the far side of the planet and beside the line, and tiles stored far off, bring NO read (any edit anywhere used to), and the line forgets none of
##    the marks it keeps in view;
## 5. near: a crater in view is in the line at the next frame, and the line is the store's there;
## 6. again: a record that supersedes it gives its ground back, at the next frame;
## 7. rollback: other records put in the same places of the store are read, not the old ones' columns, and the line away from both is kept;
## 8. turning: a line at another heading is the store's own, point for point;
## 9. true: on the planet's ground as it was before the brawl, a groove GROOVE deep moves the line as it moves the match's own ground (World's field and every mark, no tile asked), within TRUE_WORST. With the groove counted twice, as
##    the line did until 2026-12-22 (WorldStore.marksLessCarried on tiles that hold it already), it'd go the groove's depth too low: the row prints that and it must be past the bar.
##   godot --headless --path . --script res://render/tools/fore_line_check.gd [-- --ticks=1500]

const ERR_WORST: float = 4.0      # units: a fighter is 75 tall
const ERR_P99: float = 0.75
const COLUMNS_A_READ: float = 24.0
const MARK_EVERY: int = 24        # two or three a second, the rate of a hard brawl
const GROOVE: float = 40.0
const TRUE_WORST: float = 8.0     # units: the groove's own round floor between the tile's points
const EXACT: float = 0.002        # float32 against float64 at these heights

var main: Node
var fails: int = 0
var ticks: int = 1500


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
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


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.mx = 1.0 if t % 240 < 60 else (-1.0 if t % 240 >= 120 and t % 240 < 180 else 0.0)
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


## The worst and every point's distance of the line as last read from the store's own ground.
func _errors(tg: RenderTileGround, S: SimState) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for k in range(64):
		var d: Vector3 = tg._prof_at[k]
		var h: float = tg.field.height_at(d)
		var ex: float = 0.0 if h < 0.0 else h + minf(WorldStore.bowlsAt(S, d.x, d.y, d.z), 0.0)
		if RenderTileGround.line_water:   # (over a lake the line is its water's top: line_water_check)
			tg.field.height_at(d)
			ex = maxf(ex, tg.field.top_there(d))
		out.append(absf(ex - float(tg._prof[k])))
	return out


func _worst(a: PackedFloat64Array) -> float:
	var w: float = 0.0
	for v in a:
		w = maxf(w, v)
	return w


## The columns kept within the line's reach.
func _kept(tg: RenderTileGround) -> int:
	var L: RenderLineMarks = tg.field.line
	var n: int = 0
	for k in range(int((tg._prof_u - tg._prof_half) / RenderLineMarks.STEP), int((tg._prof_u + tg._prof_half) / RenderLineMarks.STEP) + 1):
		n += 0 if is_nan(L._m[posmod(k, L._nc)]) else 1
	return n


## The ground's frame again with the camera where it is and no tick.
func _again(tg: RenderTileGround, n: int) -> int:
	var r0: int = tg.line_reads
	main.host._marks0 = int(main.host.S.storeN)   # the marks made here are a tick old: a groove is cut into the tiles from the tick after it came (RenderTileField._late_ask), and no tick runs
	for k in range(n):
		tg.apply(main.host, main.pane.view_cam_x, Vector2(1280, 720))
	return tg.line_reads - r0


## The tiles' work in hand run out with the camera still: none stored in 240 frames, and none waiting to be baked again.
func _settle(tg: RenderTileGround) -> bool:
	var quiet: int = 0
	for k in range(6000):
		var v: int = tg.field.version
		_again(tg, 1)
		quiet = quiet + 1 if tg.field.version == v and tg.field._rebake.is_empty() else 0
		if quiet >= 240:
			return true
	return false


func _crater(S: SimState, d: Vector3, r: float, depth: float, sup: int = -1) -> int:
	var q: Vector3 = d.normalized()
	return WorldStore.add(S, q.x, q.y, q.z, r, depth, 0.2, 1.0, 0, 0, S.T, 0, sup)


## One mark near the line in view, of the sizes brawls leave (Performance's brawl scenes: craters 60 to 260 across their radius, burns and slides as World cuts them).
func _mark(S: SimState, tg: RenderTileGround, rng: RandomNumberGenerator) -> void:
	var a: float = rng.randf_range(-1600.0, 1600.0) / tg.field.R
	var z: float = rng.randf_range(-160.0, 160.0) / tg.field.R
	var q: Vector3 = ((tg._pv * cos(a) + tg._hd * sin(a)) * cos(z) + tg._sd * sin(z)).normalized()
	var kind: int = rng.randi_range(0, 3)
	if kind <= 1:
		var r: float = rng.randf_range(60.0, 260.0)
		_crater(S, q, r, r * rng.randf_range(0.2, 0.5))
	elif kind == 2:
		WorldStore.addScorch(S, [q.x, q.y, q.z], rng.randf_range(20.0, 70.0), rng.randf_range(4.0, 20.0), 1.0, S.T, 0)
	else:
		var b: float = a + rng.randf_range(-400.0, 400.0) / tg.field.R
		var e: Vector3 = (tg._pv * cos(b) + tg._hd * sin(b)).normalized()
		WorldStore.addTrench(S, [q.x, q.y, q.z], [e.x, e.y, e.z], rng.randf_range(6.0, 30.0), SimConst.COL, S.T, 0)


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true   # the fill on its work clock: the same tiles whatever else the machine is doing
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	var tg: RenderTileGround = main.pane._tiles
	_ok(S.hordeOn and tg != null and tg.field.field_world, "a Pile-On on the planet's own ground")
	var bare: Array = [S.store.duplicate(), S.storeN, S.storeHash]
	var errs := PackedFloat64Array()
	var last: int = tg.line_reads
	var reads: int = 0
	var marked: int = 0
	var cols0: int = tg.field.line.reads
	for t in range(ticks):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		if t > 60 and t % MARK_EVERY == 0:
			_mark(S, tg, rng)
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		if tg.line_reads != last:
			reads += tg.line_reads - last
			last = tg.line_reads
			if int(S.storeN) > 0 and int(S.storeN) == tg._prof_n and tg.field.version == tg._prof_v:   # (a tile stored after the read is the next frame's)
				marked += 1
				errs.append_array(_errors(tg, S))
	errs.sort()
	var n: int = errs.size()
	var p99: float = errs[int(float(n) * 0.99)] if n > 0 else 0.0
	_ok(marked > 100 and int(S.storeN) > 20, "the brawl marked the ground and the line was read over it (%d marks; %d reads, %d over marks)" % [int(S.storeN), reads, marked])
	_ok(n > 0 and errs[n - 1] <= ERR_WORST and p99 <= ERR_P99, "exact: the line against the store at %d points, worst %.3f units (at most %.1f), 99 in 100 within %.3f (%.2f)" % [n, errs[n - 1] if n > 0 else -1.0, ERR_WORST, p99, ERR_P99])
	var per: float = float(tg.field.line.reads - cols0) / maxf(float(reads), 1.0)
	_ok(tg.field.line.reads > cols0 and per <= COLUMNS_A_READ, "kept: %.1f columns asked of the store a read (at most %.0f; a point each was 64)" % [per, COLUMNS_A_READ])
	# the camera still: the tiles' work in hand runs out first
	_ok(_settle(tg), "the ground in hand settles with the camera still")
	tg._prof_x += 64.0   # the line read where the camera stands: one that stopped within a step of the last read has it read again at the next edit, wherever that is (_line_edited)
	tg._prof_o = NAN   # the same forced read with RenderTileGround.planet_line, whose line is read again by its window, not by travel
	_again(tg, 1)
	_ok(_again(tg, 60) == 0, "still: no read while nothing changes")
	var pv: Vector3 = tg._pv
	var hd: Vector3 = tg._hd
	var sd: Vector3 = tg._sd
	var R: float = tg.field.R
	var kept: int = _kept(tg)
	_crater(S, -pv, 300.0, 120.0)
	_crater(S, pv * cos(1.2) + hd * sin(1.2), 300.0, 120.0)
	_crater(S, pv * cos(9000.0 / R) + sd * sin(9000.0 / R), 300.0, 120.0)
	var far_marks: int = _again(tg, 60)
	_ok(far_marks == 0, "far: marks round the planet and beside the line bring no read (%d)" % far_marks)
	tg.field.line.sync(S)
	_ok(kept > 64 and _kept(tg) == kept, "far: ... and the line keeps all %d columns it had in view (%d)" % [kept, _kept(tg)])
	var v0: int = tg.field.version
	tg.field.ask_around(SimWrap.wrap(main.pane.view_cam_x + SimConst.W * 0.5), S.frame)
	var far_tiles: int = _again(tg, 600)
	_ok(tg.field.version > v0 and far_tiles == 0, "far: %d tiles stored far off bring no read (%d)" % [tg.field.version - v0, far_tiles])
	var before: float = tg._prof[32]
	var at: Vector3 = tg._prof_at[32]
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	var ci: int = _crater(S, at, 160.0, 90.0)
	var got: int = _again(tg, 1)
	_ok(got == 1 and before - tg._prof[32] > 45.0, "near: a crater in view is in the line at the next frame (%d read, the line %.1f units lower at its middle)" % [got, before - tg._prof[32]])
	var e5: float = _worst(_errors(tg, S))
	_ok(e5 <= ERR_WORST, "near: ... and the line is the store's there (worst %.3f units)" % e5)
	_settle(tg)
	_crater(S, at, 161.0, 10.0, ci)
	got = _again(tg, 1)
	var e6: float = _worst(_errors(tg, S))
	_ok(got == 1 and e6 <= ERR_WORST, "again: the record that supersedes it gives the ground back at the next frame (%d read, worst %.3f units)" % [got, e6])
	_settle(tg)
	tg._prof_x += 64.0   # as the camera's next move would: the line read once more, so every column it stands on is kept
	tg._prof_o = NAN   # the same forced read with RenderTileGround.planet_line, whose line is read again by its window, not by travel
	_again(tg, 1)
	S.store = keep
	S.storeN = keep_n
	S.storeHash = keep_h
	_crater(S, tg._prof_at[20], 140.0, 70.0)
	_crater(S, tg._prof_at[44], 140.0, 70.0)
	var held: int = 0
	tg.field.line.sync(S)
	var npts: int = tg._prof.size()   # 64 about the camera; 128 fixed to the planet with RenderTileGround.planet_line, read where they lie
	for k in range(npts):
		var uk: float = (tg._prof_o + float(k) * tg._prof_d) if tg._prof_d > 0.0 else tg._prof_u + lerpf(-tg._prof_half, tg._prof_half, float(k) / 63.0)
		held += 0 if is_nan(tg.field.line._m[posmod(int(floor(uk / RenderLineMarks.STEP)), tg.field.line._nc)]) else 1
	tg._prof_x += 64.0
	tg._prof_o = NAN   # the same forced read with RenderTileGround.planet_line, whose line is read again by its window, not by travel
	got = _again(tg, 1)
	var e7: float = _worst(_errors(tg, S))
	_ok(got == 1 and e7 <= ERR_WORST, "rollback: other records in the same places are read (worst %.3f units)" % e7)
	_ok(held > 24 and held < npts, "rollback: ... and the line away from them is kept (%d of %d points)" % [held, npts])
	_settle(tg)
	var fr = S.frame
	var t2: Vector3 = (Vector3(fr.tx, fr.ty, fr.tz) * cos(0.3) + Vector3(fr.px, fr.py, fr.pz).cross(Vector3(fr.tx, fr.ty, fr.tz)) * sin(0.3)).normalized()
	RenderTileGround.shown = PackedFloat64Array([fr.px, fr.py, fr.pz, t2.x, t2.y, t2.z, fr.x0])
	got = _again(tg, 1)
	var e8: float = _worst(_errors(tg, S))
	_ok(got == 1 and tg._hd.dot(hd) < 0.999 and e8 <= EXACT, "turning: the line at another heading is the store's own (worst %.5f units)" % e8)
	RenderTileGround.shown = PackedFloat64Array()
	S.store = bare[0]   # on ground with no mark: over craters a groove adds, or only takes the deeper, point by point, and the triangles between two such points are neither
	S.storeN = bare[1]
	S.storeHash = bare[2]
	_true(S, tg)
	print("FORE LINE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## Row 9: what a groove along the line does to it, against what it does to the match's own ground there.
func _true(S: SimState, tg: RenderTileGround) -> void:
	_settle(tg)
	_reread(tg)
	var at0: Array = tg._prof_at.duplicate()
	var line0: Array = Array(tg._prof)
	var own0: Array = []
	for d in at0:
		own0.append(_own(S, tg, d))
	var a: Vector3 = tg._prof_at[24]
	var b: Vector3 = tg._prof_at[40]
	WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], GROOVE, 90.0, S.T, 0)
	_settle(tg)
	_reread(tg)
	var n: int = 0
	var worst: float = 0.0
	var twice: float = 0.0
	for k in range(tg._prof.size()):
		var d: Vector3 = tg._prof_at[k]
		var q: int = at0.find(d)
		var h: float = tg.field.height_at(d)
		if q < 0 or h < 0.0 or absf(WorldStore.trenchAt(S, d.x, d.y, d.z)) < GROOVE * 0.75 or (RenderTileGround.line_water and tg.field.water_top(d) > h):
			continue
		var went: float = _own(S, tg, d) - float(own0[q])
		n += 1
		worst = maxf(worst, absf(float(tg._prof[k]) - float(line0[q]) - went))
		twice = maxf(twice, absf(h + minf(WorldStore.marksLessCarried(S, d.x, d.y, d.z), 0.0) - float(line0[q]) - went))
	_ok(n >= 8 and worst <= TRUE_WORST and twice > TRUE_WORST * 2.0, "true: a groove %.0f deep moves the line as it moves the match's own ground, at %d points (worst %.2f units apart, at most %.1f; the groove counted twice: %.2f)" % [GROOVE, n, worst, TRUE_WORST, twice])


## The line read again where the camera stands (the forced read of the rows above).
func _reread(tg: RenderTileGround) -> void:
	tg._prof_x += 64.0
	tg._prof_o = NAN
	_again(tg, 1)


## The match's own ground at a planet direction: World's field and every mark, no tile asked.
func _own(S: SimState, tg: RenderTileGround, d: Vector3) -> float:
	WorldField.sample(tg.field._F, d.x, d.y, d.z, 1)
	return tg.field._F.oh + WorldStore.heightDelta(S, d.x, d.y, d.z)
