extends SceneTree
## The frame a crater is dug does no work that can wait, and nothing it leaves out is ever missed (Rendering, 2026-12-25). In a town, craters are dug between two fighters who stand still, at
## several spacings and once in a run of ticks, through the game's own main. Four rows:
##   1. on the frame of a crater no house is set on the ground for its ground alone, and nobody is startled; both come on the next frame, never later;
##   2. a while after the last crater every house a pane can show stands where its own footing says;
##   3. the strip's rows are not sent for a crater World's store holds, and what the graphics card has is what sending them again would give (but the scorch and the heat, which the
##      shaders read from their own texture);
##   4. the shore levels near each crater are what the walk gives.
##   godot --headless --path . --script res://render/tools/blast_frame_check.gd [-- --as-before] [--planet=7] [--seed=12345]
## --as-before: nothing waits, as until 2026-12-25: row 1 must fail.

const GAPS: Array = [30, 30, 12, 5, 2, 2, 1, 1, 1, 1, 1, 1, 30]   # ticks between one crater and the next
const SETTLE: int = 90
const SHORE_SIDE: int = 160   # columns either side of a crater looked at for row 4


var main: Node
var opt := {"planet": "7", "seed": "12345"}
var has := {}
var bad: int = 0
var n_dug: int = 0
var n_wait: int = 0      # craters' frames that made what can wait wait
var n_set: int = 0       # houses set for their ground alone on such a frame
var n_blows: int = 0     # ... and frames on which somebody was startled
var n_owed: int = 0      # houses that waited, all told
var n_late: int = 0      # frames a blow was kept for longer than one
var n_rows: int = 0      # rows sent on a crater's frame with no reason to
var n_same: int = 0
var n_diff: int = 0
var n_shore: int = 0
var n_shore_bad: int = 0
var kept_for: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		else:
			has[kv[0]] = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _row(ok: bool, text: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", text])
	bad += int(not ok)


func _hold(x: float, x2: float) -> void:
	var S: SimState = main.host.S
	for i in range(2):
		var f = S.fighters[i]
		f.ai = null
		f.hp = 100000.0
		f.x = SimWrap.wrap(x if i == 0 else x2)
		f.z = 0.0
		f.y = WorldTerrain.groundY(S, f.x, f.z)
		f.vx = 0.0
		f.vy = 0.0


## The rows as the graphics card has them against the rows as sending them now would give, less the scorch and the heat.
func _rows_same(g: GroundField, S: SimState) -> bool:
	var have: PackedByteArray = g.img.get_data()
	var sent: int = g.rows_sent
	var gen: int = g.crater_gen
	g._upload(S, false, true)
	g.rows_sent = sent
	g.crater_gen = gen
	var want: PackedByteArray = g.img.get_data()
	if have == want:
		return true
	var w: int = SimConst.NC * 4
	for r in range(GroundField.ROWS):
		if r != GroundField.ROW_SCORCH and r != GroundField.ROW_HEAT and have.slice(r * w, (r + 1) * w) != want.slice(r * w, (r + 1) * w):
			print("     row %d differs at tick %d" % [r, main.host.ticks])
			return false
	return true


func _step(x: float, x2: float, at: float) -> void:
	var S: SimState = main.host.S
	var pl: PlanetView = main.pane.planet
	var g: GroundField = pl.ground
	_hold(x, x2)
	var had: Array = pl._foot.duplicate()
	var hp := PackedFloat64Array()
	for b in S.buildings:
		hp.append(b.hp if b.alive else -1.0)
	var startled: int = pl._startled.size()
	var owed: Dictionary = pl._later.duplicate()
	var how: Array = []
	for b in S.buildings:
		how.append([b.alive, b.fmask, int(b.popAlive)])
	var sent: int = g.rows_sent
	var deform: PackedFloat32Array = S.deform.duplicate()
	var water: PackedFloat32Array = S.water.duplicate()
	var crack: PackedFloat32Array = S.crack.duplicate()
	var slides: int = S.slides.size()
	if not is_nan(at):
		WorldCrater.dig(S, at, 9.0, S.fighters[0], "impact", 0.0, 1.0, true)
	main.frame(1.0 / 60.0)
	kept_for = kept_for + 1 if not pl._blows.is_empty() else 0
	n_late += int(kept_for > 1)
	if g.dug_now:
		n_dug += 1
		if S.deform == deform and S.water == water and S.crack == crack and S.slides.size() == slides:
			n_rows += g.rows_sent - sent
		var waits: bool = pl._blast_wait or has.has("as-before")
		n_wait += int(waits)
		if waits:
			n_blows += int(pl._startled.size() > startled)
			for bi in range(S.buildings.size()):
				var b = S.buildings[bi]
				if pl._foot[bi] != had[bi] and pl._view_at[bi] == pl._frame and b.hp == hp[bi] and [b.alive, b.fmask, int(b.popAlive)] == how[bi]:
					n_set += 1
					if n_set < 6:
						print("     tick %d: building %d set, foot %s from %s, falling %s, dropping %s, seen %s" % [main.host.ticks, bi, pl._foot[bi], had[bi], pl._falls.has(bi), pl._drops.has(bi), pl._bld_seen[bi]])
				n_owed += int(pl._later.has(bi) and not owed.has(bi))
		var c0: int = int(floor(SimWrap.wrap(S.craters[-1].x) / SimConst.COL))
		for k in range(-SHORE_SIDE, SHORE_SIDE + 1):
			var i: int = posmod(c0 + k, SimConst.NC)
			n_shore += 1
			n_shore_bad += int(absf(g.shore[i] - g._shore_at(S, i)) > 0.001)
	if _rows_same(g, S):
		n_same += 1
	else:
		n_diff += 1


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	PlanetView.blast_wait = not has.has("as-before")
	main.start_match(int(opt.seed), {"p1": true, "p2": true}, {"horde": false, "intro": false, "planet": int(opt.planet), "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var pl: PlanetView = main.pane.planet
	for k in range(20):
		main.frame(1.0 / 60.0)
	# the busiest stretch of town: most houses with people within 900 of one another
	var row: Array = S.buildings.filter(func(b) -> bool: return b.alive and absf(float(b.g.z)) < 3000.0)
	var best: float = 0.0
	var most: int = -1
	for b in row:
		var c: int = 0
		for o in row:
			c += int(absf(SimWrap.sdx(float(b.x), float(o.x))) < 900.0)
		if c > most:
			most = c
			best = float(b.x)
	print("town at x %.0f: %d houses within 900 of it" % [best, most])
	var x: float = best - 500.0
	var x2: float = best + 500.0
	for k in range(120):
		_step(x, x2, NAN)
	var k2: int = 0
	for gap in GAPS:
		for k in range(int(gap)):
			_step(x, x2, SimWrap.wrap(best + 340.0 * float((k2 * 5) % 13 - 6)) if k == 0 else NAN)
		k2 += 1
	for k in range(SETTLE):
		_step(x, x2, NAN)
	var off: int = 0
	var seen: int = 0
	var left: int = 0
	for bi in range(S.buildings.size()):
		if pl._view_at[bi] != pl._frame or not S.buildings[bi].alive:
			continue
		seen += 1
		left += int(pl._later.has(bi))
		off += int(pl._footing(S, S.buildings[bi], bi, RenderLook.TILE_FOOT_KEEP) != pl._foot[bi])
	_row(n_dug >= 10 and n_wait >= 4 and n_owed >= 20 and n_set == 0 and n_blows == 0 and n_late == 0,
			"%d frames took a crater, on %d of them what can wait had to: %d houses waited, %d set for their ground alone, %d of the frames startled somebody, %d frames kept a blow longer than one" % [
			n_dug, n_wait, n_owed, n_set, n_blows, n_late])
	_row(seen >= 20 and off == 0 and left == 0 and not pl._startled.is_empty(), "%d ticks later: %d houses in the picture, %d not on their footing, %d still waiting; %d people startled" % [SETTLE, seen, off, left, pl._startled.size()])
	_row(n_rows == 0 and n_diff == 0 and n_same > 100, "the strip's rows were sent %d times for a crater that writes none; %d ticks as sending them again gives, %d not" % [n_rows, n_same, n_diff])
	_row(n_shore > 1000 and n_shore_bad == 0, "%d shore levels beside the craters, %d not the walk's" % [n_shore, n_shore_bad])
	print("blast frame check %s" % ("passed" if bad == 0 else "FAILED"))
	quit(1 if bad > 0 else 0)
