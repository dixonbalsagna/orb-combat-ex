extends SceneTree
## The body ploughs (RenderPlough; Orb, 2026-12-22; docs/design/ground-that-breaks.md 1.9): every frame of Combat's throw (a full hold of the right stick, let go at the top stage) through the game's own
## main, read off the mesh the pane really draws (DrawnGround), on the line he slides along:
##   1. from the first frame drawn on the ground to the stop, the ground is open under his middle: as deep as he lies (the data's lie), or as the trench is there if that's less, and never deeper;
##   2. it's whole ahead of the edge, half a body height past his front (a point of the tiles is 32 units from the next, so one of those is allowed), which closes on him over the last three body heights;
##   ... and the edge is blunt: beside his middle, six tenths of the trench's half width out on both sides, it's as deep as he lies too;
##   3. a body height behind his back edge it has the depth the trench ends up with, in the match, at that place (one place a throw may be out by twice as much: nobody can tell that a skid will turn to a
##      tumble before World has cut its trench, just after a hop);
##   4. from there on it stays: no place on his line moves by more than STEP in a frame when World's own piece comes, or at the stop;
##   5. his feet are on the drawn ground, he sinks and rises by no more than SINK a tick beyond the match's own ground, and he's back level at the stop;
##   ... and the one who threw him, standing where the scoop will be, isn't let down into it before the match has cut it there;
##   6. in the air (a hop, a flight) nothing is drawn open that the match hasn't cut, once the ground has eased to it (the data's ease, six ticks, from a body height past the take-off: a shorter hop is ploughed through), and after the slide the tiles hold World's trench and nothing else;
##   ... and the stop RenderPlough guesses is right to GUESS over the last three body heights, where the slope up to it is (against World's own forecast, WorldContact.journey), and so is the place he
##      leaves the ground at for a hop longer than a body height; it foresees none that doesn't come;
##   8. with --busy (and --slow): the same rows while a crowd's work waits in the ground's queue (a great crater, two more bodies sliding), and no place behind him comes up again as he stops;
##   7. nothing in the match reads the ground drawn open, ahead of him or anywhere: it's the same with it on and off: the throw run again from the same tick without it ends in the same state, bit for bit.
##   godot --headless --path . --script res://render/tools/plough_check.gd [-- --tiers=1,2,3,4 --spots=2 --from=0 --hz=60 --split --slow --all --catch --off --late --deep]
## With World's trench off in the data (as main has it until Orb's copy) it checks only that nothing is drawn open and the match is the same.
## --catch (one spot a run): --after=12 ticks into the slide he's taken out of it (his launch ended, as a catch does): nothing drawn that the match hasn't cut, once the ground has eased. --off, --late (the opening drawn from
## the body's place a tick ago) and --deep (he isn't let lie in it: the trench at full depth under him) must fail.
## --dip=150 [--at=700]: a hole that deep on his way, its middle that far from the throw: he goes through it, or rides down into it and leaves the ground at its far side. Rows 3 and 4 are allowed 5 units more there: the depth hangs on the line World gives him out of it.
## --next: the match after a match (_next): nothing of a slide that was in progress is in the next one's first pictures, which come before its first tick. --next --keep: the slides kept, as until 2 January 2027: must fail.
## --redraw=12, --level=4: the data's two ways to save time, tried.
## --time [--runs=4]: no checks; the whole frame's time over the first spot's slide, with it and without, each frame at its best of the runs.

const DrawnGround = preload("res://render/tools/drawn_ground.gd")
const NEAR: float = 9.0    # how far a drawn depth may be from the one asked for: between two points the mesh is a straight line across a curved trench
const DEEP: float = 12.0   # ... and the full depth behind him, that much of it by the guess of where he stops
const POINT: float = 34.0
const CORNER: float = 48.0   # ... and corner to corner of the tiles' squares
const WHOLE: float = 6.0   # ... and whole ground reads up to 3 on the mesh: it's flat between the points
const STEP: float = 9.0
const SINK: float = 13.0
const BUSY_OFF: float = 1400.0
const BUSY_AFTER: int = 20
const STAGE_LONG: float = 6000.0   # how far a throw and its slide go at most, units; the ground looked over for them, a step at a time
const STAGE_STEP: float = 64.0
const STAGE_CLIMB: float = 0.25    # he doesn't slide up more than this, over four steps
const STAGE_SIDE: float = 400.0    # ... and no house stands nearer his line than this, to either side, when the whole ring has no place without any house at all
const STAGE_NEXT: float = 800.0    # how far on the next place is tried
const GUESS: float = 3.0   # ... and the guessed stop, over the last three body heights, and the guessed place he leaves the ground at for a real hop
const SPOTS: Array = [[23200.0, 1.0], [26400.0, -1.0], [87120.0, 1.0], [90320.0, -1.0], [98560.0, 1.0], [101600.0, -1.0]]   # slide_feet_check.gd's

var main: Node
var opt := {"tiers": "1,2,3,4", "spots": "2", "from": "0", "hz": "60", "after": "12", "runs": "4", "at": "700"}
var has := {}
var bad: int = 0
var rows: int = 0
var frame_us: int = 0        # the last frame's whole cost, and those of the slide's frames (--time)
var slide_us: Array = []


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
	UiHud.notice_auto = false   # on a screen the notice would hold the match
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


var hand: Array = [0, 0, 0.0, 0.0, 0]   # 10: wet copies seen, whole tiles that took one's place, the greatest jump of the ground and of the water's top, points where there's water on one side only
var ppu: float = 0.0                    # ... and pixels to a unit at the fighters' plane, the picture 1200 high, with the camera at its nearest in the slide


## The copies with water in them, as they stand: key -> [the ground less its grooves, the water's top (NAN: none)].
func _wet_now() -> Dictionary:
	var out: Dictionary = {}
	if main.pane == null or main.pane._tiles == null:
		return out
	var tf: RenderTileField = main.pane._tiles.field
	for k in tf._draft_tops:
		if tf._layer.has(k) and tf._drafts.has(k):
			out[k] = _stands(tf, int(tf._layer[k]))
	return out


func _stands(tf: RenderTileField, slot: int) -> Array:
	var hs: PackedFloat32Array = tf._hs[slot]
	var gs: PackedFloat32Array = tf._gs[slot]
	var y := PackedFloat32Array()
	var top := PackedFloat32Array()
	for q in range(hs.size()):
		var w: float = RenderTileField._wet_in(tf._cs[slot], q)
		y.append(hs[q] - (gs[q] if not gs.is_empty() else 0.0))
		top.append(hs[q] + w if w != 0.0 else (0.0 if hs[q] < 0.0 else NAN))
	return [y, top]


func _wet_after(was: Dictionary) -> void:
	hand[0] = maxi(hand[0], was.size())
	for k in was:
		var tf: RenderTileField = main.pane._tiles.field
		if tf._drafts.has(k) or not tf._layer.has(k) or not tf._looked_at(k):   # (one no view looks at is made whole: nobody sees it)
			continue
		hand[1] += 1
		var now: Array = _stands(tf, int(tf._layer[k]))
		for b in range(1, RenderTileField.CELLS + 2):
			for a in range(1, RenderTileField.CELLS + 2):
				var q: int = b * RenderTileField.TEX + a
				hand[2] = maxf(hand[2], absf(now[0][q] - was[k][0][q]))
				if is_nan(now[1][q]) != is_nan(was[k][1][q]):
					hand[4] += 1
				elif not is_nan(now[1][q]):
					hand[3] = maxf(hand[3], absf(now[1][q] - was[k][1][q]))


## 11: a copy stands as long as a view looks at it (RenderTileField.fill), so nothing moves there. Watched for 120 frames more; if one is replaced in view all the same, by how much it jumps.
func _hand_over(what: String) -> void:
	for _k in range(120):
		if _wet_now().is_empty():
			break
		_frame(SimIntent.new())
	if hand[0] == 0:
		print("     %s: 11. no copy with water in it, so none to replace" % what)
	else:
		_row(hand[1] == 0 or (ppu > 0.0 and maxf(hand[2], hand[3]) * ppu <= 1.0), "%s: 11. of %d wet copies %d were replaced by whole tiles in view%s" % [what, hand[0], hand[1], ": they stand while they're looked at" if hand[1] == 0 else ", the ground jumps %.2f px, the water's top %.2f px (1 each), water on one side only at %d points" % [hand[2] * ppu, hand[3] * ppu, hand[4]]])
	hand = [0, 0, 0.0, 0.0, 0]
	ppu = 0.0


func _frame(w: SimIntent) -> void:
	var was: Dictionary = _wet_now()
	_frame_of(w)
	_wet_after(was)


func _frame_of(w: SimIntent) -> void:
	main.host.film_in = [w, SimIntent.new()]
	var t0: int = Time.get_ticks_usec()
	main.frame(1.0 / float(opt.hz))
	frame_us = Time.get_ticks_usec() - t0


func _row(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	rows += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])


## --busy: what a crowd leaves in the ground's work beside his slide, BUSY_OFF units off his line, where it digs nothing of his: a great crater as he starts, and each tick the pieces of two more bodies sliding.
func _others(S: SimState, x: float, d: float, first: bool) -> void:
	var tf = main.pane.planet.tile_field
	if first:
		var q: Vector3 = tf.dir_at(x, -BUSY_OFF - 900.0, S.frame)
		WorldStore.add(S, q.x, q.y, q.z, 600.0, 160.0, 0.0, 1.0, 0, 0, S.T, 0, -1)
	for z in [-BUSY_OFF, BUSY_OFF]:
		for k in range(2):
			var a: Vector3 = tf.dir_at(SimWrap.wrap(x + d * 20.0 * float(k)), z, S.frame)
			var b: Vector3 = tf.dir_at(SimWrap.wrap(x + d * 20.0 * float(k + 1)), z, S.frame)
			WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 40.0, 150.0, S.T, 0)


## Why a body thrown from x couldn't plough there, "" if it could: by the match's own ground along his way.
## side: how near his line a house may not stand; INF: none at any depth (WorldStructures.near asks along the line alone, so a town far in front or behind counts as well).
func _unfit(S: SimState, x: float, d: float, tier: int, side: float) -> String:
	for bi in WorldStructures.near(S, SimWrap.wrap(x + d * 0.5 * STAGE_LONG), 0.5 * STAGE_LONG):
		if side == INF:
			return "buildings on the way"
		var b = S.buildings[bi]
		var on: float = d * SimWrap.sdx(x, float(b.x))
		if absf(float(b.z)) - SimBox.halfZ(b) < side and on > -side - SimBox.halfX(b) and on < STAGE_LONG + side + SimBox.halfX(b):
			return "buildings beside the way, %.0f on, %.0f off the line" % [on, float(b.z)]
	var was: Array = []
	for k in range(int(STAGE_LONG / STAGE_STEP) + 1):
		var at: float = SimWrap.wrap(x + d * STAGE_STEP * float(k))
		var look: String = WorldContact.lookAt(S, at)
		if WorldTerrain.seaAt(S, at):
			return "the sea %.0f on" % (STAGE_STEP * float(k))
		if float(WorldTrench.thrownFloor(float(tier), look)[1]) <= 0.0:
			return "%s %.0f on, which nobody digs into" % [look, STAGE_STEP * float(k)]
		was.append(WorldTerrain.groundY(S, at))
		if k >= 4 and float(was[k]) - float(was[k - 4]) > 4.0 * STAGE_STEP * STAGE_CLIMB:
			return "a climb of %.0f in %.0f, %.0f on" % [float(was[k]) - float(was[k - 4]), 4.0 * STAGE_STEP, STAGE_STEP * float(k - 4)]
	return ""


## The first place where he can plough: x itself wherever that will do, else the next one round the whole ring the way he's thrown, else the same thrown the other way. [the place, the way]; empty: none.
func _stage(S: SimState, x: float, d: float, tier: int) -> Array:
	var first: String = ""
	for side in [INF, STAGE_SIDE]:
		var whys: Dictionary = {}
		for way in [d, -d]:
			for k in range(int(SimConst.W / STAGE_NEXT)):
				var at: float = SimWrap.wrap(x + way * STAGE_NEXT * float(k))
				var why: String = _unfit(S, at, way, tier, side)
				if why == "":
					print("stage: tier %d from x %.0f thrown %s, %s%s" % [tier, at, "right" if way > 0.0 else "left", "no house at any depth" if side == INF else "no house within %.0f of his line" % side,
						"" if first == "" else "; x %.0f %s wouldn't do: %s" % [x, "right" if d > 0.0 else "left", first]])
					return [at, way]
				first = why if first == "" else first
				var sort: String = " ".join(why.split(" ").slice(0, 2))
				whys[sort] = int(whys.get(sort, 0)) + 1
		print("stage: tier %d, none on the whole ring either way with %s: %s" % [tier, "no house at any depth" if side == INF else "no house within %.0f of his line" % side, whys])
	return []


## The groove at a planet direction as the mesh draws it, units down, NAN where no tile lies: the ground the finest tile there has with no groove in it, less the drawn ground with no foreground rule.
func _open(S: SimState, d: Vector3) -> float:
	var pw = main.pane
	var tf = pw.planet.tile_field
	var m: Array = DrawnGround.at(S, pw, pw._tiles, tf, d)
	if m.is_empty():
		return NAN
	var h: float = tf.height_at(d)
	return h + tf.dug_there() + DrawnGround.laid(S, pw, pw._tiles, d) - float(m[3])


## ... and in the match: its trenches there, less what a newer bowl took of them.
func _match_open(S: SimState, d: Vector3) -> float:
	return -float(WorldStore.parts(S, d.x, d.y, d.z)[1])


## --why, for a place d along the slide: the hole there and whether the match goes through it (WorldContact._holeKind: 1 through, 2 too deep), the depth the plough asks and the match has, and how the tile stands that should be open there.
func _why(S: SimState, c, d: float, at: Vector3) -> String:
	if not has.has("why"):
		return ""
	var x: float = SimWrap.wrap(c.x0 + c.dir * d)
	var b: WorldContact.Body = WorldContact.toBody(S, S.fighters[1])
	return "hole %.0f, kind %d; asked %.1f of a floor of %.1f, the match has %.1f; came down at %.0f, scoop %s; %s" % [WorldContact._holeAt(S, x), WorldContact._holeKind(S, b, b.vN, x, x), c.depth_at(d, 0.0), main.host.plough._floor_at(S, c, d)[1],
			_match_open(S, at), c.start, str(Array(c.scoop).map(func(v): return roundi(v))), _tile_why(at)]


## ... whether that tile is there, whole or a copy of a wider one, whether a view wants it, whether it waits to be made whole, and how many points of the wider tile under it are water (one of its own there and no copy can be made).
func _tile_why(at: Vector3) -> String:
	var tf: RenderTileField = main.pane._tiles.field
	var L: int = RenderPlough.shape().level
	var k: int = tf.key_at(at, L)
	var wk: int = -1
	for up in range(1, L + 1):
		wk = tf.key_of(k & 7, L - up, ((k >> 6) & 511) >> up, ((k >> 15) & 511) >> up)
		if tf._layer.has(wk):
			break
	var wet: int = Array(tf._wets[int(tf._layer[wk])]).filter(func(v): return v > 0.0).size() if tf._layer.has(wk) else -1
	return "tile %d: %s, %s, %s%s; the wider one, level %d, has %d points of water" % [k, ("a copy" if tf._drafts.has(k) else "whole") if tf._layer.has(k) else "NOT THERE", "wanted by a view" if tf._looked_at(k) else "wanted by no view",
			"waits to be made whole" if tf._whole_next.has(k) else "not in line", ", in the making" if tf._job_key == k else "", (wk >> 3) & 7, wet]


## The copies with water in them against the wider tile each was made from: the ground without its marks, and the water's top as the card draws it. Told where there are none.
func _wet_copies(what: String) -> void:
	var tf: RenderTileField = main.pane._tiles.field
	var many: int = 0
	var pts: int = 0
	var off: Array = [0.0, 0.0]
	for k in tf._drafts:
		var slot: int = int(tf._layer.get(k, -1))
		if slot < 0 or tf._wet_tile[slot] == 0:
			continue
		var L: int = (int(k) >> 3) & 7
		var up: int = L - int(tf._draft_of[k])
		var i: int = (int(k) >> 6) & 511
		var j: int = (int(k) >> 15) & 511
		var wide: int = int(tf._layer.get(tf.key_of(int(k) & 7, L - up, i >> up, j >> up), -1))
		if wide < 0 or tf._drafts.has(tf._keys[wide]):
			continue
		many += 1
		var T: int = RenderTileField.TEX
		var hs: PackedFloat32Array = tf._hs[wide]
		var tops := PackedFloat32Array()
		var wets := PackedFloat32Array()
		for q in range(T * T):
			var w: float = RenderTileField._wet_in(tf._cs[wide], q)
			wets.append(absf(w))
			tops.append(hs[q] + w if w != 0.0 else 0.0)
		var part: float = 1.0 / float(1 << up)
		for b in range(T):
			for a in range(T):
				var ga: float = float(i * RenderTileField.CELLS) * part - float((i >> up) * RenderTileField.CELLS) + 1.0 + float(a - 1) * part
				var gb: float = float(j * RenderTileField.CELLS) * part - float((j >> up) * RenderTileField.CELLS) + 1.0 + float(b - 1) * part
				if (tf._gs[wide] as PackedFloat32Array).is_empty() and tf._heaps_on(k).is_empty():
					off[0] = maxf(off[0], absf(float(tf._drafts[k][b * T + a]) - RenderTileField._on_lines(hs, ga, gb)))
				if RenderTileField._on_lines(wets, ga, gb) > 0.0:
					pts += 1
					off[1] = maxf(off[1], absf(float(tf._hs[slot][b * T + a]) + RenderTileField._wet_in(tf._cs[slot], b * T + a) - RenderTileField._on_lines(tops, ga, gb)))
	if many == 0:
		print("     %s: 10. no copy with water in it here" % what)
	else:
		_row(off[0] <= 0.01 and ppu > 0.0 and off[1] * ppu <= 1.0, "%s: 10. %d copies with water in them came, %d points of it: the ground %.3f units off the wider tile's (0.01), the water's top %.2f units, %.2f px (1; %.3f px to a unit, a step is %.1f)" % [what, many, pts, off[0], off[1], off[1] * ppu, ppu, RenderTileField.wet_step])


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


func _throw(x: float, d: float, tier: int) -> void:
	var S: SimState = main.host.S
	if opt.has("dip"):   # a hole on his way that nobody dug in this match, deeper than a throw goes through
		var q: Vector3 = main.pane.planet.tile_field.dir_at(SimWrap.wrap(x + d * float(opt.at)), 0.0, S.frame)
		WorldStore.add(S, q.x, q.y, q.z, 2.2 * float(opt.dip), float(opt.dip), 0.1 * float(opt.dip), 1.0, 0, 0, S.T, 0, -1)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(150):
		for f in S.fighters:
			f.ai = null
			f.ki = 100.0
			f.hp = 100000.0
		A.tier = tier
		A.power = 50.0
		A.x = x
		D.x = SimWrap.wrap(x + d * 58.0)
		A.y = WorldTerrain.groundY(S, A.x, A.z)
		D.y = WorldTerrain.groundY(S, D.x, D.z)
		_frame(SimIntent.new())
	var dir: int = SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT
	var held: int = 0
	var top: int = 0
	var last: int = -1
	var w: SimIntent = null
	var let_go := false
	var snap: NetSnapshot = null
	var word: SimIntent = null
	var n0: int = 0
	for _k in range(1200):
		if main.host.ticks != last:
			last = main.host.ticks
			var lvl: int = int(DirStick._reader().level_at(held))
			if let_go:
				w = SimIntent.new()
			elif top >= 6 or held >= 300:
				A.ki = 100.0
				snap = NetSnapshot.take(S)
				n0 = int(S.storeN)
				word = _word(dir, false, true, false, lvl)
				w = word
				let_go = true
			else:
				w = _word(dir, held == 0, false, true, lvl)
				held += 1
			if not let_go:
				A.ki = 100.0
				if DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
					top += 1
		_frame(w)
		if D.state == "launched":
			break
	var what: String = "tier %d at x %.0f %s" % [tier, x, "right" if d > 0.0 else "left"]
	if D.state != "launched":
		_row(false, "%s: never sent (%s)" % [what, D.state])
		return
	if not WorldTrench.on():
		_throw_whole(S, snap, word, what)
		return
	var sh: RenderPlough.Shape = RenderPlough.shape()
	var loose: float = 5.0 if opt.has("dip") else 0.0   # through a hole its depth hangs on the line World gives him out of it, which is a guess a few ticks ahead
	var pw = main.pane
	var tf = pw.planet.tile_field
	var n: Array = [0, 0, 0, 0, 0, 0, 0, 0]           # frames looked at, by row
	var over: Array = [0, 0, 0, 0, 0, 0, 0, 0]
	var most: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var said: Array = ["", "", "", "", "", "", "", ""]
	var fault := func(row: int, by: float, wrong: bool, s: String) -> void:
		n[row] += 1
		if absf(by) > absf(most[row]):
			most[row] = by
			said[row] = s
		over[row] += 1 if wrong else 0
	var places: Array = []       # row 3: [direction, the depth drawn, tick]; row 4: the places on his line behind that point: [direction, the depth a frame ago]
	var track: Array = []
	var sink0: Array = []        # [tick, how far his feet were under the ground with no groove in it]
	var us: Array = [0, 0, 0]    # frames of a slide, their cost all told, the most
	var after: int = 0
	var gone: bool = false
	var level: float = NAN       # how far under the match's ground he lies in the last frame of the slide, and how far from the stop that was
	var short: float = 0.0
	var slide_ticks: int = 0
	var was_tick: int = -1
	var guess_t: int = -1
	var last_c: int = -100       # the last tick he ploughed, and how deep the trench was there
	var deepest: float = 0.0
	var off_x: float = 0.0
	var line_dirs: Array = []    # --line=<tick>-<tick>: the depths along his line in those ticks, drawn, in the match and asked for, from 480 units behind him, every 32
	var bare_of: Array = [0, 0]  # frames of his slide, and those where the fine tile under him wasn't there though a view wanted it
	var coarse: int = 0          # frames on which the ground ahead of him had points 64 units apart
	var seen_hops: Array = []    # each tick of a slide: [the match's number of it and where he came down, how far along he is, where the plough thinks he'll leave the ground]
	var hops: Array = []         # each time he left it: [where, how far off the last three body heights' worth of those were, where he came down]
	var up_by: Array = [0.0, ""]  # the most a place behind him came up in one frame, whatever moved it, and when
	var his: Array = [0, 0]      # --busy: the most pieces of his own cut in one frame, and the most of those past the frame's time
	var wait: Array = [0, 0]     # --busy: the most pieces of trenches still waiting to be cut after a frame, while he slides and in the BUSY_AFTER frames from his stop on
	var stopped: int = -1        # ... frames since the stop
	var guess: Array = []        # each tick: [how far he still goes, how far off the plough's own guess of the stop is]
	for _k in range(1500):
		if has.has("catch") and slide_ticks >= int(opt.after) and not gone:
			gone = true
			D.slide = 0.0
			D.slideEvt = 0.0
			D.state = "idle"
			D.vx = 0.0
			D.y = WorldTerrain.groundY(S, D.x, D.z)
		_frame(SimIntent.new())
		if main.host.loading() or S != main.host.S:
			break
		if has.has("time"):
			if D.slide > 0.0:
				slide_us.append(frame_us)
			elif not slide_us.is_empty() and D.state != "launched":
				return
			continue
		if main.host.ticks != was_tick:
			was_tick = main.host.ticks
			slide_ticks += 1 if D.slide > 0.0 else 0
		if D.slide > 0.0:
			ppu = maxf(ppu, float(main.host.camera(1.0).z) * 1200.0 / 720.0)
			if has.has("busy") and D.slide > 0.0:
				_others(S, D.x, d, slide_ticks == 1)
		if has.has("busy") and slide_ticks > 0:
			stopped += 1 if D.slide <= 0.0 else 0
			his = [maxi(his[0], tf.own_cut), maxi(his[1], tf.own_over)]
			if stopped < BUSY_AFTER:
				wait[0 if stopped < 0 else 1] = maxi(wait[0 if stopped < 0 else 1], tf._cuts.size())
		var a: float = main.host.alpha()
		var wx: float = main.host.fighter_x(1, a)
		var z: float = main.host.fighter_z(1, a)
		var y: float = main.host.fighter_pose(1, a).y
		var g: float = main.host.ground_under(1, a)
		var c = main.host.plough.cuts[1] if main.host.plough.cuts.size() > 1 else null
		var on_ground: bool = c != null and D.slide > 0.0
		if on_ground and D.slide > 0.0 and guess_t != S.tick:   # his guessed stop against the one the match will come to (World's own forecast, which changes nothing)
			guess_t = S.tick
			if not seen_hops.is_empty() and seen_hops[-1][0] == c.evt and seen_hops[-1][1] != c.start:
				hops.append([seen_hops[-1][2], c.start, seen_hops.filter(func(e) -> bool: return e[1] == seen_hops[-1][1] and e[0] == c.evt)])
			seen_hops.append([c.evt, c.start, c.s, c.hop])
			var j: Dictionary = WorldContact.journey(S, WorldContact._cloneBody(WorldContact.toBody(S, D)))
			var hop: bool = (j.contacts as Array).any(func(e) -> bool: return e.kind == "left_ground")
			if not hop:
				var true_end: float = SimWrap.sdx(c.x0, j.end.x) * d
				guess.append([true_end - c.s, c.end - true_end])
		var line := func(by: float) -> Vector3: return tf.dir_at(SimWrap.wrap(wx + d * by), z, S.frame)
		if absf(SimWrap.sdx(pw.view_cam_x, wx)) > pw.cam_rig.half_width(1280.0):
			continue
		if c != null:
			last_c = S.tick
			off_x = D.x
			deepest = 0.0
			for q in range(3, c.segs.size(), 4):
				deepest = maxf(deepest, c.segs[q])
		if c != null and not gone:
			us[0] += 1
			us[1] += tf.plough_us
			us[2] = maxi(us[2], tf.plough_us)
			var s: float = SimWrap.sdx(c.x0, wx) * d
			var here: float = _open(S, line.call(0.0))
			var want: float = maxf(minf(c.lie_at(s, sh.lie), c.depth_at(s, 0.0)), minf(here, _match_open(S, line.call(0.0))))   # (he may be crossing an older trench)
			var least: float = minf(want, minf(c.depth_at(s - POINT, POINT), c.depth_at(s + POINT, POINT)))   # (the mesh is straight between the points around him)
			if s >= c.start and not is_nan(here) and (D.slide > 0.0 or D.state != "launched"):   # (the tick he takes off in, it eases already)
				fault.call(1, here - want if here > want else minf(0.0, here - least), here > want + NEAR or here < least - NEAR, "tick %d, %.0f along of %.0f: %.1f open under him, %.1f asked" % [S.tick, s, c.end, here, want])
			var edge: float = sh.edge_at(c.end - s)
			if D.slide > 0.0 and s > c.start + 2.0 * POINT and c.end - s > sh.over:   # as wide beside him as the trench is
				var p0: Vector3 = line.call(0.0)
				var p1: Vector3 = line.call(64.0)
				var side: Vector3 = p0.cross((p1 - p0 * p1.dot(p0)).normalized())
				var out_w: float = 0.6 * float(main.host.plough.edge(main.host, 1, a).half)
				for sg in [-1.0, 1.0]:
					var beside: float = _open(S, (p0 + side * (sg * out_w / tf.R)).normalized())
					var ask: float = minf(c.lie_at(s, sh.lie), minf(c.depth_at(s - POINT, out_w + POINT), c.depth_at(s + POINT, out_w + POINT)))
					if not is_nan(beside):
						fault.call(7, minf(0.0, beside - ask), beside < ask - NEAR, "tick %d: %.1f open %.0f to his side, %.1f asked" % [S.tick, beside, sg * out_w, ask])
			var lv: Array = DrawnGround.at(S, pw, pw._tiles, tf, line.call(edge + CORNER))
			var by_pt: float = edge + CORNER * (1.0 if not lv.is_empty() and int(lv[1]) == RenderTileField.LEVELS - 1 else 2.0)
			coarse += 1 if by_pt > edge + CORNER else 0
			var ah: float = _open(S, line.call(by_pt))
			if not is_nan(ah):
				var own: float = maxf(0.0, ah - _match_open(S, line.call(by_pt)))
				fault.call(2, own, own > WHOLE and D.slide > 0.0, "tick %d: %.1f open %.0f ahead of him" % [S.tick, own, by_pt])
			var bk: float = -sh.back - WorldTrench.BH
			if s + bk > c.start and D.slide > 0.0:   # (the tick he takes off or stops, World's own even slope is there)
				var bd: Vector3 = line.call(bk)
				var own_key: int = tf.key_at(line.call(0.0), sh.level)
				bare_of[0] += 1
				bare_of[1] += int(not tf._layer.has(own_key) and tf._looked_at(own_key))
				places.append([bd, _open(S, bd), S.tick, _why(S, c, s + bk, bd)])
				if s + bk - POINT > c.start:
					track.append([line.call(bk - POINT), NAN, 0.0, 0.0])
			var ax: float = main.host.fighter_x(0, a)   # the one who threw him
			if A.state != "launched" and main.host.fighter_pose(0, a).y - main.host.ground_under(0, a) < 2.0:
				var ad: Vector3 = tf.dir_at(ax, main.host.fighter_z(0, a), S.frame)
				var ao: float = _open(S, ad)
				if not is_nan(ao):
					fault.call(0, ao - _match_open(S, ad), ao - _match_open(S, ad) > NEAR, "tick %d: %.1f open under him, %.1f in the match" % [S.tick, ao, _match_open(S, ad)])
			var feet: float = DrawnGround.feet(pw, 1, wx, z)
			var m: Array = DrawnGround.at(S, pw, pw._tiles, tf, DrawnGround.under(pw, pw._tiles, wx, z))
			if on_ground and s >= c.start and not m.is_empty() and y - g < 2.0:
				fault.call(5, feet - float(m[0]), absf(feet - float(m[0])) > 5.0, "tick %d: feet %.1f off the drawn ground" % [S.tick, feet - float(m[0])])
				if not sink0.is_empty() and int(sink0[0]) == main.host.ticks - 1:
					var by: float = here - float(sink0[1])
					by = signf(by) * maxf(0.0, absf(by) - absf(_match_open(S, line.call(0.0)) - float(sink0[2])))   # (beyond the match's own: he may go through an older trench)
					fault.call(5, by, absf(by) > SINK, "tick %d: he %s %.1f in a tick" % [S.tick, "rose" if by < 0.0 else "sank", absf(by)])
				if has.has("why") and not sink0.is_empty() and here - float(sink0[1]) < -SINK:
					print("      tick %d: he rose %.1f; under him: %s" % [S.tick, float(sink0[1]) - here, _why(S, c, s, line.call(0.0))])
				if sink0.is_empty() or int(sink0[0]) != main.host.ticks:
					sink0 = [main.host.ticks, here, _match_open(S, line.call(0.0))]
				level = here - _match_open(S, line.call(0.0))
				short = maxf(0.0, c.end - s)
		elif c == null:   # in the air, stopped, or taken: only what the match has cut
			if D.state == "launched" and S.tick - last_c <= 1 and not gone and SimWrap.sdx(off_x, D.x) * d <= (float(WorldTrench.data().thrown.hopBH) + 1.0) * WorldTrench.BH:
				last_c = S.tick
			for by in [-300.0, -225.0, -150.0, -75.0, 0.0, 37.0]:
				var dd: Vector3 = line.call(by)
				var o: float = _open(S, dd)
				if is_nan(o):
					continue
				var ex: float = o - _match_open(S, dd) - deepest * clampf(1.0 - float(S.tick - last_c) / float(sh.ease_t), 0.0, 1.0)   # (it eases to that over the first few ticks)
				fault.call(6, ex, ex > NEAR, "tick %d, %s: %.1f open %.0f from him, %.1f in the match" % [S.tick, D.state, o, by, o - ex])
		for t in track:   # what's behind him stays as it is
			var o: float = _open(S, t[0])
			var mo: float = _match_open(S, t[0])
			if S.tick != t[3]:
				t[3] = S.tick
				t.append(mo)
			var own_cut: bool = t.size() > 5 and (absf(mo - float(t[maxi(4, t.size() - 3)])) > 0.5) and absf(o - mo) <= NEAR   # (World's own cut moved it: what he flew over in a short hop, cut in one go)
			if not is_nan(o) and not is_nan(t[1]) and float(t[1]) - o > float(up_by[0]):
				up_by = [float(t[1]) - o, "tick %d, %s" % [S.tick, D.state if D.slide <= 0.0 else "sliding"]]
			if not is_nan(o) and not is_nan(t[1]) and not own_cut:
				fault.call(4, o - float(t[1]), absf(o - float(t[1])) > STEP + loose, "tick %d: a finished place went from %.1f to %.1f in a frame (%.1f in the match, %.1f before)" % [S.tick, t[1], o, mo, t[maxi(4, t.size() - 3)]])
			t[1] = o
		if has.has("all"):
			print("    t%d %s x %.1f slide %.0f %s" % [S.tick, D.state, wx, D.slide, "" if c == null else "s %.0f end %.0f lo %.0f segs %s | open %s" % [SimWrap.sdx(c.x0, wx) * d, c.end, c.lo, str(c.segs), str([-225, -150, -112, -75, -37, 0, 37, 70].map(func(q): return snappedf(_open(S, line.call(float(q))), 0.1)))]])
		if opt.has("line") and c != null and S.tick >= int(str(opt.line).split("-")[0]) and S.tick <= int(str(opt.line).split("-")[1]):
			var at_s := func(q) -> Vector3: return tf.dir_at(SimWrap.wrap(c.x0 + d * float(q)), z, S.frame)
			var q0: int = int(c.s / 32.0) * 32 - 480
			var qs: Array = range(q0, q0 + 660, 32)
			print("      line t%d s %.0f from %d drawn %s\n      match %s\n      asked %s" % [S.tick, SimWrap.sdx(c.x0, wx) * d, q0, str(qs.map(func(q): return roundi(_open(S, at_s.call(q))))), str(qs.map(func(q): return roundi(_match_open(S, at_s.call(q))))), str(qs.map(func(q): return roundi(c.depth_at(float(q), 0.0))))])
			line_dirs = qs.map(func(q): return at_s.call(q))
		if D.state != "launched":
			after += 1
			if after > 50:
				break
	if not line_dirs.is_empty():
		print("      line at the end %s" % str(line_dirs.map(func(q): return roundi(_match_open(S, q)))))
	for p in places:
		var fin: float = _match_open(S, p[0])
		if has.has("why") and not is_nan(p[1]) and absf(float(p[1]) - fin) > DEEP + loose:
			print("      tick %d: %.1f open, %.1f in the end; %s" % [p[2], p[1], fin, p[3]])
		if not is_nan(p[1]) and not gone:
			fault.call(3, float(p[1]) - fin, absf(float(p[1]) - fin) > DEEP + loose, "tick %d: %.1f open a body height behind him, %.1f in the end" % [p[2], p[1], fin])
	for h in hops:
		var last3: Array = (h[2] as Array).filter(func(e) -> bool: return float(h[0]) - float(e[2]) <= 3.0 * WorldTrench.BH)
		var out_by: float = 0.0
		for e in last3:
			out_by = maxf(out_by, absf(float(e[3]) - float(h[0])))
		var long: bool = float(h[1]) - float(h[0]) > float(WorldTrench.data().thrown.hopBH) * WorldTrench.BH + SimConst.COL
		_row(not long or out_by <= GUESS, "%s: left the ground %.0f along, down again at %.0f: %s" % [what, h[0], h[1], ("foreseen on %d ticks before it, %.1f units out at worst" % [last3.size(), out_by]) if long else "short, World's trench goes on"])
	var wrong_hops: Array = seen_hops.filter(func(e) -> bool: return float(e[3]) < 1.0e8 and not hops.any(func(h) -> bool: return absf(float(h[0]) - float(e[3])) < 60.0))
	if gone and not seen_hops.is_empty():   # --catch takes him out of the slide: a hop still ahead of him then, or due from where he stood, can't come any more (at x 32000 the 12th tick is the one before the take-off)
		wrong_hops = wrong_hops.filter(func(e) -> bool: return float(e[3]) < float(seen_hops[-1][2]) - 1.0)
	_row(wrong_hops.is_empty(), "%s: foresaw a hop that never came on %d ticks %s" % [what, wrong_hops.size(), str(wrong_hops.slice(0, 6))])
	if not guess.is_empty() and not gone:
		var near: Array = guess.filter(func(e) -> bool: return float(e[0]) <= 3.0 * WorldTrench.BH)
		var off: float = 0.0
		for e in near:
			off = float(e[1]) if absf(e[1]) > absf(off) else off
		_row(near.is_empty() or absf(off) <= GUESS, "%s: the stop guessed %+.0f units off at the touch (%.0f to go), %+.1f where the slope up to it starts, %+.1f at worst from there on" % [what, guess[0][1], guess[0][0],
				near[0][1] if not near.is_empty() else NAN, off])
	if not gone:
		_row(over[0] == 0, "%s: the one who threw him keeps the match's ground under his feet, %d frames with him on it, %d wrong (%s)" % [what, n[0], over[0], said[0]])
		_row(n[1] > 0 and over[1] == 0, "%s: open under him as deep as he lies on %d frames, %d wrong, the worst %+.1f (%s)" % [what, n[1], over[1], most[1], said[1]])
		_row(n[2] > 0 and over[2] == 0, "%s: whole ground ahead of the front edge on %d (%d of them on the wider points), %d wrong (%s)" % [what, n[2], coarse, over[2], said[2]])
		_row(over[7] == 0, "%s: as wide beside him as the trench is on %d looks, %d wrong, the worst %+.1f (%s)" % [what, n[7], over[7], most[7], said[7]])
		_row(n[3] > 0 and over[3] <= 1 and absf(most[3]) <= 2.0 * (DEEP + loose), "%s: its full depth a body height behind his back edge at %d places, %d wrong, the worst %+.1f (%s)" % [what, n[3], over[3], most[3], said[3]])
		_row((n[4] > 0 or has.has("split")) and over[4] == 0, "%s: and there it stays, %d looks, %d wrong, the worst %+.1f (%s); it came up by %.1f in a frame at most (%s)" % [what, n[4], over[4], most[4], said[4], up_by[0], up_by[1]])
		if has.has("busy"):
			_row(wait[0] + wait[1] > 0, "%s: 8. a crowd's work about him: at most %d pieces of trenches wait after a frame of his slide, %d in the %d frames from his stop on (none at all, and this proves nothing)" % [what, wait[0], wait[1], BUSY_AFTER])
			_row((his[0] > 0) == RenderPlough.cut_first, "%s: 8. ... his own pieces first: %s; at most %d of them cut in a frame, %d of those past the frame's time" % [what, "on" if RenderPlough.cut_first else "off, so none is told apart", his[0], his[1]])
			_row(float(up_by[0]) <= STEP, "%s: 8. ... and no place behind him comes up by more than %.0f in a frame: %.1f at most (%s)" % [what, STEP, up_by[0], up_by[1]])
		var there: String = "%s: 9. the fine tile under him is there: missing on %d of %d frames (1)" % [what, bare_of[1], bare_of[0]]
		if RenderTileField.copies_wet or OS.get_cmdline_user_args().has("--nowetcopies"):
			_row(bare_of[1] <= 1, there)
		else:
			print("     told, wetCopies is off: %s" % there)
		_wet_copies(what)
		_row(n[5] > 0 and over[5] == 0 and (level < NEAR + 0.6 * short and short < 40.0 or has.has("split")), "%s: his feet on it and no jolt on %d, %d wrong, the worst %+.1f (%s); %.1f under level %.0f from the stop" % [what, n[5], over[5], most[5], said[5], level, short])
	_row(n[6] > 0 and over[6] == 0 and tf._pl.is_empty() and tf._pl_up.is_empty() and tf._pl_out.is_empty(), "%s: with no body ploughing, nothing open but World's own trench on %d looks, %d wrong (%s)" % [what, n[6], over[6], said[6]])
	if us[0] > 0:
		print("note %s: %.2f ms a frame for %d frames of it, the most %.2f ms (this machine, a debug build; as good as the machine is quiet)" % [what, float(us[1]) / float(us[0]) / 1000.0, us[0], float(us[2]) / 1000.0])
	if gone:
		return
	if not has.has("busy"):   # (the others' marks are this check's own: the match run again hasn't got them)
		_same(S, snap, word, n0 + 1, what)
	_hand_over(what)


## 7: the throw's ticks again from the release, without it: the match ends in the same state (and had at least this many marks on the ground).
func _same(S: SimState, snap: NetSnapshot, word: SimIntent, marks: int, what: String) -> void:
	var end: String = JSON.stringify(SimHash.stateHash(S))
	var ticks: int = S.tick - snap.tick
	NetSnapshot.restore(S, snap)
	for k in range(ticks):
		SimCore.step(S, [word if k == 0 else SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	_row(JSON.stringify(SimHash.stateHash(S)) == end and int(S.storeN) >= marks, "%s: the match is the same without it, %d ticks run again from the release" % [what, ticks])


## The data as it's played without World's trench: there's nothing to plough, so nothing is drawn open, though it's on.
func _throw_whole(S: SimState, snap: NetSnapshot, word: SimIntent, what: String) -> void:
	var D = S.fighters[1]
	var tf = main.pane.planet.tile_field
	var looks: int = 0
	var wrong: int = 0
	for _k in range(1500):
		_frame(SimIntent.new())
		if D.state != "launched" and D.slide <= 0.0:
			break
		looks += 1
		wrong += 1 if not tf._pl.is_empty() or main.host.plough.cuts.any(func(c) -> bool: return c != null) else 0
	_row(looks > 0 and wrong == 0, "%s: no trench in the data, so nothing drawn open on the %d frames of the throw, %d wrong" % [what, looks, wrong])
	_same(S, snap, word, 0, what)


## As until 2 January 2027: a new match let go of nothing.
class Kept extends RenderPlough:
	func reset() -> void:
		pass


## --next: a match is stopped with a slide in progress and the next is started on the same planet, as a player does. Its first picture is made in the start itself, and a fast screen draws some more before its first tick; the slides were
## let go only in that tick. So until 2 January 2027 those pictures were handed the old slide, with the place the body has in the new match: its trench to open, and every tile from there to that place to mark as reached by a trench
## (RenderTileField._plough; such a tile comes as a copy of the wider one and stays so as long as it's in view). How much of that there was, --keep prints.
##   1. a Pile-On, then a duel: the sliding body's number is one the duel hasn't got, and the host's list was read past its end: a SCRIPT ERROR in the run, which tools/gate.mjs counts;
##   2. a duel, then the same duel again: the number is one of the two fighters', so nothing complained.
## The rows compare with the same duel played first in the process, with no match before it.
func _next() -> void:
	if not WorldTrench.on():
		_row(false, "World's trench is off in the data: no body ploughs, and this proves nothing")
		return
	var pad = load("res://render/camera/tests/slide_hold_check.gd")   # Camera's scripted player in a Pile-On
	DirInterrupt.data().target.enabled = true   # ... and its finishes along the ground, as its second_match_check.gd has them
	DirFinish.force = 1
	DirFinish.cfg().line.slide.enabled = true
	DirFinish.cfg().line.slide.set = "near"
	if has.has("keep"):
		main.host.plough = Kept.new()
	_next_start(1471, false)
	var fresh: Array = _next_pictures()
	print("     the duel with no match before it: %d tiles of land marked for a trench in its first pictures" % fresh[3])
	for pile in [true, false]:
		var what: String = "a Pile-On, then a duel" if pile else "a duel, then the same again"
		var body: int = -1
		var said: String = ""
		for sd in ([1470, 1472, 1474] if pile else [1471, 1473, 1475, 1477, 1479]):
			_next_start(sd, pile)
			body = _next_slide(pad if pile else null)
			if body >= 0:
				var c = main.host.plough.cuts[body]
				said = "seed %d, tick %d, body %d of %d%s, %.1f body heights into its slide at %.0f units a second, %d pieces" % [sd, main.host.S.tick, body, main.host.S.fighters.size(),
						", parked out of the fight by now" if main.host.away(body) else "", (c.s - c.start) / WorldTrench.BH, c.v, c.segs.size() / 4]
				break
		_row(body >= 0, "%s: the first was stopped with a body sliding: %s" % [what, said])
		if body < 0:
			continue
		_next_start(1471, false)
		var left: int = _next_left()
		_row(main.host.ticks == 0 and left == 0, "%s: the next has only begun (tick %d) and keeps %d slides of the one before (0)" % [what, main.host.ticks, left])
		var got: Array = _next_pictures()
		_row(main.host.ticks == 0 and got[0] == 0 and got[2] == 0, "%s: nothing of it in the pictures before the first tick (%d): %d tiles of land open (0), %.1f units deep at most, %d things taken out (0)" % [what, main.host.ticks, got[0], got[1], got[2]])
		_row(got[3] == fresh[3], "%s: ... and no land marked for a trench: %d tiles, with no match before it %d" % [what, got[3], fresh[3]])


func _next_start(sd: int, pile: bool) -> void:
	var su: Dictionary = {"horde": pile, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "big"}
	if pile:
		su.merge({"aiLevel": "medium", "v2": [true, true], "assists": [[], []]})
	main.start_match(sd, {"p1": not pile, "p2": true}, su)
	var g: int = 0
	while (main.host.loading() or not main._build_queue.is_empty()) and g < 100000:
		main.frame(1.0 / 60.0)
		g += 1


## The match played on until a body slides with ground open before it (in a Pile-On one past the two seats): which, or -1.
func _next_slide(pad) -> int:
	var p: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
	var S: SimState = main.host.S
	for _k in range(3600):
		if pad != null:
			main.host.film_in = [pad._pad(S, 0, p, main.host.ticks), null]
			S.fighters[0].hp = S.fighters[0].maxhp
			S.fighters[0].ki = maxf(S.fighters[0].ki, 60.0)
		else:
			main.host.film_in = [null, null]
		var was: int = main.host.ticks
		for _g in range(10):
			main.frame(1.0 / 60.0)
			if main.host.ticks != was:
				break
		for i in range(2 if pad != null else 0, main.host.plough.cuts.size()):
			if main.host.plough.cuts[i] != null and not main.host.plough.cuts[i].segs.is_empty():
				main.host.film_in = [null, null]
				return i
	main.host.film_in = [null, null]
	return -1


func _next_left() -> int:
	var p: RenderPlough = main.host.plough
	return p.cuts.filter(func(c) -> bool: return c != null).size() + p.closing.size() + p._lately.size()


## The first picture as it stands, and three more before the first tick, the most of each: [tiles of land open, how deep, things out of the picture, tiles marked for a trench or copied from a wider one].
func _next_pictures() -> Array:
	var most: Array = [0, 0.0, 0, 0]
	for k in range(4):
		if k > 0:
			main.frame(1.0 / 200.0)
		var tf = main.pane.planet.tile_field
		var deep: float = 0.0
		for key in tf._pl:
			var was: PackedFloat32Array = tf._pl[key][1]
			var now: PackedFloat32Array = tf._hs[int(tf._pl[key][0])]
			for q in range(was.size()):
				deep = maxf(deep, was[q] - now[q])
		var out: int = 0
		for mm in tf._pl_out:
			out += (tf._pl_out[mm] as Dictionary).size()
		most = [maxi(most[0], tf._pl.size()), maxf(most[1], deep), maxi(most[2], out), maxi(most[3], tf._dug.size() + tf._dug_seen.size() + tf._drafts.size())]
	return most


func _run() -> void:
	await process_frame
	main.started = true
	RenderPlough.on = not has.has("off")
	RenderPlough.late = has.has("late")
	if opt.has("redraw"):
		RenderPlough.shape().redraw = float(opt.redraw)
	if opt.has("level"):
		RenderPlough.shape().level = int(opt.level)
	if has.has("deep"):
		RenderPlough.shape().lie = 1000.0
	RenderTileField.steady_fill = true
	if has.has("slow"):
		RenderTileField.steady_slice = RenderLook.TILE_FILL_US
		RenderTileField.steady_room = false
	if has.has("split"):
		main.split_view = SplitView.new()
		main.add_child(main.split_view)
		main.split_view.attach(main)
	print("World's trench: %s; %s Hz" % ["on" if WorldTrench.on() else "off in the data, so there is nothing to plough and nothing may be drawn open", opt.hz])
	if has.has("next"):
		_next()
		print("plough check %s" % ("passed" if bad == 0 and rows > 0 else "FAILED (%d of %d rows)" % [bad, rows]))
		quit(0 if bad == 0 and rows > 0 else 1)
		return
	if has.has("time"):
		for t in str(opt.tiers).split(","):
			var got: Array = [[], []]
			for k in range(int(opt.runs) * 2):
				RenderPlough.on = k % 2 == 0
				main.start_match(7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
				while main.host.loading():
					main.frame(1.0 / 60.0)
				slide_us = []
				_throw(float(SPOTS[int(opt.from)][0]), float(SPOTS[int(opt.from)][1]), int(t))
				got[k % 2].append(slide_us)
			for w in range(2):
				# each of the slide's frames at its best over the runs: what else the machine does comes and goes, the work doesn't
				var best: Array = []
				for i in range((got[w][0] as Array).size()):
					var b: float = 1.0e9
					for run in got[w]:
						b = minf(b, float(run[i]) if i < run.size() else 1.0e9)
					best.append(b / 1000.0)
				var sum: float = 0.0
				for b in best:
					sum += b
				var by: Array = best.duplicate()
				by.sort()
				print("time tier %s %s: %d frames of the slide, mean %.2f ms, middle %.2f, the longest %s" % [t, ["with it   ", "without it"][w], best.size(), sum / maxf(1.0, best.size()), by[by.size() / 2] if not by.is_empty() else NAN,
						str(by.slice(-5).map(func(q): return snappedf(q, 0.01)))])
		quit(0)
		return
	for t in str(opt.tiers).split(","):
		main.start_match(7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
		while main.host.loading():
			main.frame(1.0 / 60.0)
		for k in range(int(opt.from), mini(int(opt.from) + int(opt.spots), SPOTS.size())):
			var at: Array = _stage(main.host.S, float(SPOTS[k][0]), float(SPOTS[k][1]), int(t)) if WorldTrench.on() else SPOTS[k]
			_row(not at.is_empty(), "tier %s from x %.0f: there's a place to plough" % [t, float(SPOTS[k][0])])
			if not at.is_empty():
				_throw(float(at[0]), float(at[1]), int(t))
	var least: int = str(opt.tiers).split(",").size() * mini(int(opt.spots), SPOTS.size() - int(opt.from))
	print("plough check %s" % ("passed" if bad == 0 and rows >= least and least > 0 else "FAILED (%d of %d rows)" % [bad, rows]))
	quit(0 if bad == 0 and rows >= least and least > 0 else 1)
